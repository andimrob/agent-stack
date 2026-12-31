#!/usr/bin/env bash
# Apply the agent setup to a disposable home folder. Options are passed to every
# apply, for example --skip tools to run without downloading anything. The test adds
# --force-dotfiles itself.
set -euo pipefail
shopt -s extglob
trap 'echo "FAIL: line $LINENO" >&2' ERR

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
apply_options=("$@")
with_tools=true
[[ " $* " != *" tools "* ]] || with_tools=false
test_root=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$test_root"' EXIT

unset "${!MISE_@}" "${!XDG_@}"
export HOME="$test_root/home"
checkout="$HOME/.local/share/agent-stack"
mkdir -p "$checkout" "$HOME/.config/mise"
git -C "$repo_root" ls-files -z --cached --others --exclude-standard --deduplicate |
  (cd "$repo_root" && tar --null --files-from=- --create) | tar -xC "$checkout"
config="$checkout/machine/mise/conf.d/agent-stack.toml"
$with_tools || { sed '/^\[tools\]/,/^$/d' "$config" >"$test_root/config" && cp "$test_root/config" "$config"; }
git -C "$checkout" init -q
git -C "$checkout" remote add origin https://github.com/andimrob/agent-stack.git

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1" >&2; [ ! -f "$test_root/out" ] || cat "$test_root/out" >&2; exit 1; }
first_run() { MISE_CONFIG_DIR="$checkout/machine/mise" task "$@"; }
task() { (cd / && mise run "agents:$1" "${@:2}") >"$test_root/out" 2>&1; }
snapshot() {
  (cd "$HOME" && find . \( -path ./.cache -o -path ./.local/state -o -path ./.local/share \) -prune \
    -o -type l -exec sh -c 'for f; do echo "$f -> $(readlink "$f")"; done' _ {} + \
    -o -type f -exec shasum {} + | sort)
}

cat >"$HOME/.config/mise/config.toml" <<'TOML'
[bootstrap.hooks]
final = "touch ~/machine-hook-ran"

[dotfiles]
"~/machine-file" = { content = "from the machine setup" }
TOML
mkdir -p "$HOME/.config/worktrunk"
echo "# mine" >"$HOME/.config/worktrunk/config.toml"
mkdir -p "$HOME/.claude"
echo '{"apiKeyHelper": "mine", "permissions": {"allow": ["Bash(mine)"]}}' >"$HOME/.claude/settings.json"
mkdir -p "$HOME/.codex"
printf '%s\n' '# mine' 'model = "mine"' '[features]' 'multi_agent = true' >"$HOME/.codex/config.toml"
snapshot >"$test_root/original"

MISE_TASK_RUN_AUTO_INSTALL=false first_run preview || fail "preview works"
grep -q 'config/worktrunk/config.toml' "$test_root/out" || fail "preview lists the files it would replace"
snapshot | diff "$test_root/original" - || fail "preview changes nothing"
[ -z "$(ls "$HOME/.local/share/mise/installs" 2>/dev/null)" ] || fail "preview installs nothing"
pass "preview shows the changes and makes none"

if first_run apply ${apply_options[@]+"${apply_options[@]}"}; then
  fail "apply stops at a file that isn't its own"
fi
grep -qx "# mine" "$HOME/.config/worktrunk/config.toml" || fail "the existing file is untouched"
pass "apply stops at a file that isn't its own"

first_run apply --force-dotfiles ${apply_options[@]+"${apply_options[@]}"} || fail "apply works"
[ "$HOME/.config/worktrunk/config.toml" -ef "$checkout/machine/home/.config/worktrunk/config.toml" ] || fail "worktrunk's config is in place"
grep -rqx "# mine" "$HOME/.local/state/mise/dotfiles-backups" || fail "the replaced file is saved"
pass "apply --force-dotfiles saves the old file and takes its place"

for file in .claude/CLAUDE.md .codex/AGENTS.md .config/opencode/AGENTS.md; do
  [ "$HOME/$file" -ef "$checkout/guidance/personal.md" ] || fail "$file is the shared guidance"
done
pass "every agent has the shared guidance"

jq -e --arg home "$HOME" '
  .apiKeyHelper == "mine"
  and .permissions.defaultMode == "acceptEdits"
  and (.permissions.allow | index("Bash(git status)") != null and index("Bash(mine)") == null)
  and .sandbox.network.allowUnixSockets == [$home + "/.gnupg/S.gpg-agent"]
' "$HOME/.claude/settings.json" >/dev/null || fail "Claude's settings are merged"
for hook in $(jq -r '.statusLine.command, .hooks[][].hooks[].command | split(" ")[0]' "$HOME/.claude/settings.json" | sort -u); do
  [ -x "${hook/#@(\$HOME|\~)/$HOME}" ] || fail "$hook is in place"
done
grep -rqF 'Bash(mine)' "$HOME/.local/state/agent-stack" || fail "the old Claude settings are saved"
pass "Claude's settings are merged with what was there"

python3 - "$HOME" <<'PY' || fail "Codex's settings are merged"
import pathlib, sys, tomllib
home = pathlib.Path(sys.argv[1])
config = tomllib.loads((home / ".codex/config.toml").read_text())
assert config["model"] == "mine"
assert config["features"] == {"multi_agent": True, "network_proxy": True}
assert config["default_permissions"] == "claude"
assert f"{home}/.gnupg/S.gpg-agent" in config["permissions"]["claude"]["network"]["unix_sockets"]
PY
grep -qx "# mine" "$HOME/.codex/config.toml" || fail "comments in Codex's settings are kept"
[ -e "$HOME/.codex/rules/claude.rules" ] || fail "Codex's command rules are in place"
pass "Codex's settings are merged with what was there"

mkdir -p "$test_root/bin"
printf '%s\n' '#!/bin/sh' 'echo synthetic-key' >"$test_root/bin/op"
printf '%s\n' '#!/bin/sh' 'echo "wt() { :; }"' >"$test_root/bin/wt"
chmod +x "$test_root/bin/"*
# shellcheck disable=SC2016
env -u ANTHROPIC_API_KEY PATH="$test_root/bin:$PATH" zsh -fc '
  source ~/.config/zsh/90-agents.zsh
  [[ $aliases[wts] == "wt switch" && $aliases[cl] == "claude --ide" ]] || exit 1
  [[ $(whence -w wt) == "wt: function" ]] || exit 2
  [[ -z ${ANTHROPIC_API_KEY-} ]] || exit 3
  anthropic-key && [[ $(printenv ANTHROPIC_API_KEY) == synthetic-key ]] || exit 4
' >"$test_root/out" 2>&1 || fail "the shell shortcuts work"
pass "the shell has the shortcuts, and the API key only on request"

tmux() { env -u TMUX TMUX_TMPDIR="$test_root" tmux -u "$@"; }
tmux -f "$HOME/.config/tmux/agents.conf" new-session -d
for state in "blocked colour160" "idle colour214" "busy colour240"; do
  tmux set -w @claude "${state% *}"
  tmux display -p '#{E:@claude_dot}' | grep -q "${state#* }.*●" || { tmux kill-server; fail "tmux shows a dot for ${state% *}"; }
done
tmux set -wu @claude
[ -z "$(tmux display -p '#{E:@claude_dot}')" ] || { tmux kill-server; fail "tmux shows no dot without Claude"; }
tmux kill-server
pass "tmux shows Claude's state"

snapshot >"$test_root/applied"
task apply ${apply_options[@]+"${apply_options[@]}"} || fail "the installed task works"
snapshot | diff "$test_root/applied" - || fail "applying again changes nothing"
pass "applying again changes nothing"

if $with_tools; then
  for tool in claude codex opencode pi wt; do
    (cd / && mise exec -- "$tool" --version) >"$test_root/out" 2>&1 || fail "$tool runs"
  done
  (cd / && mise upgrade claude) >"$test_root/out" 2>&1 || fail "Claude Code upgrades"
  pass "every agent runs from any folder"
fi

[ ! -e "$HOME/machine-hook-ran" ] && [ ! -e "$HOME/machine-file" ] || fail "the machine's own setup is left alone"
pass "the machine's own mise setup is left alone"

task undo || fail "undo works"
[ ! -e "$HOME/.config/worktrunk/config.toml" ] && [ ! -e "$HOME/.config/mise/conf.d/agent-stack.toml" ] || fail "undo removes what apply added"
jq -e '.apiKeyHelper == "mine"' "$HOME/.claude/settings.json" >/dev/null || fail "undo keeps the machine's own Claude settings"
pass "undo removes what apply added"
