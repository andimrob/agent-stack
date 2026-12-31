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
git -C "$checkout" remote add origin "$(awk '/^git clone/ { print $3 }' "$checkout/machine/README.md")"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1" >&2; [ ! -f "$test_root/out" ] || cat "$test_root/out" >&2; exit 1; }
first_run() { MISE_CONFIG_DIR="$checkout/machine/mise" task "$@"; }
task() { (cd / && mise run "agents:$1" "${@:2}") >"$test_root/out" 2>&1; }
snapshot() {
  (cd "$HOME" && find . \( -path ./.cache -o -path ./Library/Caches -o -path ./.local/state -o -path ./.local/share \
    -o -path './.claude.json*' -o -path './.claude/*' ! -name settings.json ! -name CLAUDE.md \) -prune \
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
echo '{"apiKeyHelper": "echo mine", "theme": "dark", "permissions": {"allow": ["Bash(mine)"]}, "sandbox": {"network": {"allowUnixSockets": ["/mine"]}}}' >"$HOME/.claude/settings.json"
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

jq -e '
  .apiKeyHelper == "echo mine" and .theme == "dark"
  and .model == "opus" and .permissions.defaultMode == "auto"
  and (.permissions.allow | index("Bash(git status)") != null and index("Bash(mine)") == null)
  and .sandbox.failIfUnavailable and .sandbox.network.allowUnixSockets == []
' "$HOME/.claude/settings.json" >/dev/null || fail "Claude's settings are merged"
grep -qF 'Bash(mine)' "$HOME"/.local/state/agent-stack/*/.claude/settings.json || fail "the old Claude settings are saved"
pass "Claude's settings are merged with what was there"

python3 - "$HOME" <<'PY' || fail "Codex's settings are merged"
import pathlib, sys, tomllib
home = pathlib.Path(sys.argv[1])
config = tomllib.loads((home / ".codex/config.toml").read_text())
assert config["model"] == "mine"
assert config["features"] == {"multi_agent": True, "network_proxy": True}
assert config["default_permissions"] == "agent"
assert "unix_sockets" not in config["permissions"]["agent"]["network"]
PY
grep -qx "# mine" "$HOME/.codex/config.toml" || fail "comments in Codex's settings are kept"
[ -e "$HOME/.codex/rules/agent.rules" ] || fail "Codex's command rules are in place"
pass "Codex's settings are merged with what was there"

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

  # shellcheck disable=SC2016
  echo 'eval "$(mise activate bash)"' >"$HOME/.bash_profile"
  export SHELL=/bin/bash
  task check || fail "every agent sees its setup"
  cat "$test_root/out"
  pass "every agent sees its setup"

  mkdir "$HOME/old"
  printf '#!/bin/sh\necho 0.1\n' >"$HOME/old/codex"
  chmod +x "$HOME/old/codex"
  # shellcheck disable=SC2016
  echo 'PATH="$HOME/old:$PATH"' >>"$HOME/.bash_profile"
  rm "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
  cp "$HOME/.claude/settings.json" "$HOME/.codex/config.toml" "$HOME/old"
  jq '.permissions.defaultMode = "acceptEdits" | .permissions.ask = [] | .enabledPlugins["ruby-lsp@claude-plugins-official"] = false' \
    "$HOME/old/settings.json" >"$HOME/.claude/settings.json"
  sed 's/^default_permissions = .*/default_permissions = ":workspace"/; s/^"\*\*.pypi.org" = .*//' "$HOME/old/config.toml" >"$HOME/.codex/config.toml"
  echo 'prefix_rule(pattern=["eslint"], decision="prompt")' >"$HOME/.codex/rules/claude.rules"
  ! task check || fail "the check fails when something is missing"
  for problem in "Codex starts: a new terminal uses" "Claude sees" "Codex sees" "OpenCode sees" "Claude has its plugins .*: missing ruby-lsp" \
    "Claude is in acceptEdits" "Claude .* must ask about: differs" "Codex uses the shared .*default_permissions, permissions.agent" "Codex can.t open .env" "Codex has the shared list .*: differs on eslint" "Codex has no old rules"; do
    grep -q "^FAIL  $problem" "$test_root/out" || fail "the check notices: $problem"
  done
  pass "the check names what is missing"
  rm "$HOME/.codex/rules/claude.rules"
  task apply || fail "apply repairs the setup"
fi

for file in machine-hook-ran machine-file; do
  [ ! -e "$HOME/$file" ] || fail "the machine's own setup is left alone"
done
pass "the machine's own mise setup is left alone"

cp "$HOME/.claude/settings.json" "$test_root/merged.json"
task undo || fail "undo works"
for file in .config/worktrunk/config.toml .config/mise/conf.d/agent-stack.toml; do
  [ ! -e "$HOME/$file" ] || fail "undo removes what apply added"
done
cmp -s "$test_root/merged.json" "$HOME/.claude/settings.json" || fail "undo leaves Claude's settings as they are"
pass "undo removes what apply added"
