#!/usr/bin/env bash
# Apply the agent setup to a disposable home folder. Options are passed to every
# apply, for example --skip tools to run without downloading anything.
set -euo pipefail
trap 'echo "FAIL: line $LINENO" >&2' ERR

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
apply_options=("$@")
test_root=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$test_root"' EXIT

unset "${!MISE_@}" "${!XDG_@}"
export HOME="$test_root/home"
checkout="$HOME/.local/share/agent-stack"
agent_stack="$checkout/machine/bin/agent-stack"
mkdir -p "$checkout" "$HOME/.config/mise"
git -C "$repo_root" ls-files -z --cached --others --exclude-standard --deduplicate |
  (cd "$repo_root" && tar --null --files-from=- --create) | tar -xC "$checkout"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1" >&2; [ ! -f "$test_root/out" ] || cat "$test_root/out" >&2; exit 1; }
run() { "$agent_stack" "$@" >"$test_root/out" 2>&1 || fail "agent-stack $*"; }
apply() { run apply "$@" ${apply_options[@]+"${apply_options[@]}"}; }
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
snapshot >"$test_root/original"

run preview
grep -q 'config/worktrunk/config.toml' "$test_root/out" || fail "preview lists the files it would replace"
snapshot | diff "$test_root/original" - || fail "preview changes nothing"
pass "preview shows the changes and makes none"

if "$agent_stack" apply ${apply_options[@]+"${apply_options[@]}"} >"$test_root/out" 2>&1; then
  fail "apply stops at a file that isn't its own"
fi
grep -qx "# mine" "$HOME/.config/worktrunk/config.toml" || fail "the existing file is untouched"
pass "apply stops at a file that isn't its own"

apply --replace
[ "$HOME/.config/worktrunk/config.toml" -ef "$checkout/machine/home/.config/worktrunk/config.toml" ] || fail "worktrunk's config is in place"
grep -rqx "# mine" "$HOME/.local/state/mise/dotfiles-backups" || fail "the replaced file is saved"
pass "apply --replace saves the old file and takes its place"

snapshot >"$test_root/applied"
"$HOME/.local/bin/agent-stack" apply ${apply_options[@]+"${apply_options[@]}"} >"$test_root/out" 2>&1 || fail "the installed command works"
snapshot | diff "$test_root/applied" - || fail "applying again changes nothing"
pass "applying again changes nothing"

[ ! -e "$HOME/machine-hook-ran" ] && [ ! -e "$HOME/machine-file" ] || fail "the machine's own setup is left alone"
pass "the machine's own mise setup is left alone"

run undo
[ ! -e "$HOME/.config/worktrunk/config.toml" ] && [ ! -e "$HOME/.local/bin/agent-stack" ] || fail "undo removes what apply added"
pass "undo removes what apply added"
