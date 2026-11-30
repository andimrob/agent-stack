#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script="$repo_root/skills/development/open-in-editor/scripts/open-in-editor.sh"
test_root=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$test_root"' EXIT

editor_log="$test_root/editor.log"
fake_editor="$test_root/fake-editor"
cat > "$fake_editor" <<FAKE
#!/usr/bin/env bash
printf '%s\n' "\$@" > "$editor_log"
FAKE
chmod +x "$fake_editor"
export AGENT_EDITOR="$fake_editor"

main_repo="$test_root/main"
worktree="$test_root/feature-tree"
git init -q -b main "$main_repo"
mkdir -p "$main_repo/src/nested"
printf 'hello\n' > "$main_repo/src/app.txt"
touch "$main_repo/src/nested/.keep"
git -C "$main_repo" add .
git -C "$main_repo" -c core.hooksPath=/dev/null -c user.name=t -c user.email=t@example.com commit -qm init
git -C "$main_repo" worktree add -q -b feature "$worktree"

failures=0
fail() { printf 'FAIL: %s\n' "$1"; failures=$((failures + 1)); }
expect_args() {
  local label=$1; shift
  local expected; expected=$(printf '%s\n' "$@")
  [[ -f $editor_log && $(cat "$editor_log") == "$expected" ]] || fail "$label: got $(cat "$editor_log" 2>/dev/null)"
}
run_in() { (cd "$1" && shift && bash "$script" "$@") > /dev/null; }

rm -f "$editor_log"
run_in "$worktree" || fail 'no argument exits zero'
expect_args 'no argument opens the worktree root' --reuse-window "$worktree"

rm -f "$editor_log"
run_in "$worktree" src/app.txt:12 || fail 'file with line exits zero'
expect_args 'relative file opens as the active tab' --reuse-window "$worktree" --goto "$worktree/src/app.txt:12"

rm -f "$editor_log"
run_in "$worktree/src/nested" src/app.txt || fail 'subdirectory exits zero'
expect_args 'subdirectory still uses the worktree root' --reuse-window "$worktree" --goto "$worktree/src/app.txt"

rm -f "$editor_log"
run_in "$worktree" "$worktree/src/app.txt:3:4" || fail 'absolute file exits zero'
expect_args 'absolute file inside the root is accepted' --reuse-window "$worktree" --goto "$worktree/src/app.txt:3:4"

rm -f "$editor_log"
if run_in "$worktree" src/missing.txt 2> /dev/null; then fail 'missing file exits non-zero'; fi
[[ ! -f $editor_log ]] || fail 'missing file does not call the editor'

rm -f "$editor_log"
if run_in "$worktree" "$main_repo/src/app.txt" 2> /dev/null; then fail 'file outside the root exits non-zero'; fi
[[ ! -f $editor_log ]] || fail 'file outside the root does not call the editor'

rm -f "$editor_log"
mkdir -p "$test_root/plain"
if run_in "$test_root/plain" 2> /dev/null; then fail 'directory outside git exits non-zero'; fi
[[ ! -f $editor_log ]] || fail 'directory outside git does not call the editor'

if (( failures > 0 )); then exit 1; fi
echo 'PASS: open-in-editor'
