#!/usr/bin/env bash
# Run the real installer against a disposable home, never user directories.
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$test_root"' EXIT
export DISABLE_TELEMETRY=1
unset CLAUDE_CONFIG_DIR CODEX_HOME XDG_CONFIG_HOME XDG_STATE_HOME

npm install --prefix "$test_root/tooling" --ignore-scripts --no-package-lock \
  --no-audit --no-fund skills@1.7.6 >/dev/null
export SKILLS_CLI="$test_root/tooling/node_modules/.bin/skills"

# A checkout with one skill of its own.
stack="$test_root/stack"
mkdir -p "$stack/install"
cp "$repo_root/install/sync-skills.sh" "$stack/install/"
write_skill() {
  mkdir -p "$1"
  printf -- '---\nname: %s\ndescription: %s\n---\n%s\n' "$(basename "$1")" "$2" "$2" > "$1/SKILL.md"
}
write_skill "$stack/skills/life/own-skill" mine

list="$stack/install/borrowed-skills.txt"
sha=c00d7366b32ef2322bdf338c32962d7599c189d9
new_home() { HOME=$(mktemp -d "$test_root/home.XXXXXX"); export HOME; shared="$HOME/.agents/skills"; }
sync() { /bin/bash "$stack/install/sync-skills.sh" "$@" > "$test_root/out" 2>&1; }

failures=0
fail() { printf 'FAIL: %s\n' "$1"; sed 's/^/    /' "$test_root/out"; failures=$((failures + 1)); }
said() { grep -qF -- "$1" "$test_root/out"; }

# A new machine whose ~/.agents links to a folder that does not exist yet.
new_home
ln -s .config/agents "$HOME/.agents"
write_skill "$HOME/.claude/skills/claude-only" bespoke
printf '# a comment\n\nmattpocock/skills %s skills/productivity/grilling\n' "$sha" > "$list"
sync || fail 'first sync exits zero'
for name in own-skill grilling; do
  [[ -f $HOME/.config/agents/skills/$name/SKILL.md ]] || fail "$name lands in the linked folder"
  [[ $HOME/.claude/skills/$name -ef $shared/$name ]] || fail "Claude Code gets a link to $name"
done
[[ -L $HOME/.agents ]] || fail 'the ~/.agents link survives'
grep -q bespoke "$HOME/.claude/skills/claude-only/SKILL.md" || fail 'a Claude-only skill is untouched'
sync || fail 'a second sync exits zero'
said 'remove:  nothing' || fail 'a second sync removes nothing'

# Dropping a line removes that skill and nothing else.
: > "$list"
sync --dry-run || fail 'dry run exits zero'
said 'remove:  grilling' || fail 'dry run names what it would remove'
[[ -d $shared/grilling ]] || fail 'dry run changes nothing'
sync || fail 'sync after dropping a line exits zero'
[[ ! -e $shared/grilling && ! -L $HOME/.claude/skills/grilling ]] || fail 'a dropped skill is removed'
! grep -q '"grilling"' "$HOME/.agents/.skill-lock.json" || fail 'the installer forgets a dropped skill'
[[ -d $shared/own-skill && -d $HOME/.claude/skills/claude-only ]] || fail 'other skills stay'

# Clashes stop the run before anything changes.
for folder in .claude/skills .codex/skills .config/opencode/skills .cursor/skills .gemini/skills .agents/skills; do
  new_home
  write_skill "$HOME/$folder/own-skill" bespoke
  if sync; then fail "a clash in $folder exits non-zero"; fi
  said "$HOME/$folder/own-skill" || fail "a clash in $folder is named"
  grep -q bespoke "$HOME/$folder/own-skill/SKILL.md" || fail "a clash in $folder is left alone"
done
new_home
write_skill "$stack/skills/life/grilling" fork
printf 'mattpocock/skills %s skills/productivity/grilling\n' "$sha" > "$list"
if sync; then fail 'a name used twice exits non-zero'; fi
said 'grilling' || fail 'a name used twice is named'
[[ ! -e $shared ]] || fail 'a name used twice installs nothing'

# Removing the borrowed line lets the fork take over.
: > "$list"
sync || fail 'a fork installs once its borrowed line is gone'
grep -q fork "$shared/grilling/SKILL.md" || fail 'the fork is what gets installed'
rm -rf "$stack/skills/life/grilling"

# Only full commits are accepted, because a branch can change under us.
for line in 'mattpocock/skills main skills/productivity/grilling' \
  'mattpocock/skills c00d736 skills/productivity/grilling' "mattpocock/skills $sha"; do
  new_home
  printf '%s\n' "$line" > "$list"
  if sync; then fail "refuses: $line"; fi
  [[ ! -e $shared ]] || fail "installs nothing for: $line"
done

# A machine already set up with the README's command carries on.
new_home
: > "$list"
"$SKILLS_CLI" add "$stack" --global --skill '*' --agent claude-code codex opencode --full-depth --yes > /dev/null
sync || fail 'adopts skills the installer already put there'

# Every line in the real list works, suggestions included.
new_home
sed -E 's/^#: //' "$repo_root/install/borrowed-skills.txt" > "$list"
sync || fail 'every listed and suggested skill installs'
while read -r source _ path; do
  case $source in '' | '#'*) continue ;; esac
  [[ -f $shared/$(basename "$path")/SKILL.md ]] || fail "$path is installed"
done < "$list"

((failures == 0)) || { printf '%s check(s) failed\n' "$failures"; exit 1; }
echo 'PASS: borrowed skills install, clash checks hold, and dropped skills go away'
