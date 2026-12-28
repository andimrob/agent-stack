#!/usr/bin/env bash
# Install this repo's skills plus the ones in borrowed-skills.txt, for Claude Code, Codex, and OpenCode.
# Refuses name clashes before changing anything, and removes skills that it installed earlier and that are now gone.
# Usage: install/sync-skills.sh [--dry-run]
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(dirname "$here")
list="$here/borrowed-skills.txt"
read -r -a cli <<< "${SKILLS_CLI:-npx --yes skills@1.7.6}"
agents=(claude-code codex opencode)

shared="$HOME/.agents/skills"
claude="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
others=("${CODEX_HOME:-$HOME/.codex}/skills" "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/skills" "$HOME/.cursor/skills" "$HOME/.gemini/skills")
lock="${XDG_STATE_HOME:+$XDG_STATE_HOME/skills}"
lock="${lock:-$HOME/.agents}/.skill-lock.json"
state="${XDG_STATE_HOME:-$HOME/.local/state}/agent-stack/installed-skills"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
problems=0
problem() { printf 'problem: %s\n' "$1" >&2; problems=1; }

# Collect "name source" for everything that should be installed.
find "$repo_root/skills" -name SKILL.md | while read -r file; do
  printf '%s %s\n' "$(basename "$(dirname "$file")")" "$repo_root"
done > "$work/wanted"
while read -r source commit path extra; do
  case $source in '' | '#'*) continue ;; esac
  if [[ ! $source =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ || ! $commit =~ ^[0-9a-f]{40}$ || -z $path || -n $extra ]]; then
    problem "expected 'owner/repo full-commit-sha path', got: $source $commit $path $extra"
    continue
  fi
  printf '%s https://github.com/%s/tree/%s/%s\n' "$(basename "$path")" "$source" "$commit" "$path"
done < "$list" >> "$work/wanted"
cut -d ' ' -f 1 "$work/wanted" | sort > "$work/names"

while read -r name; do
  problem "$name is listed twice. To use your own version, delete its line from borrowed-skills.txt"
done < <(uniq -d "$work/names")

# The installer replaces same-named folders without asking, so look first.
touch "$work/before"
[[ ! -f $state ]] || sort -u "$state" > "$work/before"
while read -r name; do
  if [[ -e $shared/$name ]] && ! grep -qxF "$name" "$work/before" && ! grep -qsF "\"$name\": {" "$lock"; then
    problem "$shared/$name was not put there by the installer. Rename or move it"
  fi
  for folder in "$claude" "${others[@]}"; do
    if [[ -e $folder/$name && ! $folder/$name -ef $shared/$name ]]; then
      problem "$folder/$name is a different skill with the same name. Rename or move it"
    fi
  done
done < "$work/names"
((problems == 0)) || exit 1

comm -13 "$work/names" "$work/before" > "$work/stale"
printf 'install: %s\n' "$(paste -sd ' ' "$work/names")"
printf 'remove:  %s\n' "$([[ -s $work/stale ]] && paste -sd ' ' "$work/stale" || echo nothing)"
[[ ${1:-} != --dry-run ]] || exit 0

# The installer fails when ~/.agents links to a folder that does not exist yet.
if [[ -L $HOME/.agents && ! -e $HOME/.agents ]]; then
  (cd "$HOME" && mkdir -p "$(readlink .agents)")
fi

# Record the names first, so an interrupted run can still be cleaned up later.
mkdir -p "$(dirname "$state")"
sort -u "$work/names" "$work/before" > "$state"

add() {
  local source=$1 skill=$2
  "${cli[@]}" add "$source" --global --skill "$skill" --agent "${agents[@]}" --full-depth --yes \
    < /dev/null > "$work/log" 2>&1 || { cat "$work/log" >&2; exit 1; }
}
add "$repo_root" '*'
while read -r name source; do
  [[ $source == "$repo_root" ]] || add "$source" "$name"
  [[ -f $shared/$name/SKILL.md ]] || { cat "$work/log" >&2; echo "$name did not install" >&2; exit 1; }
done < "$work/wanted"

while read -r name; do
  [[ -n $name ]] || continue
  if [[ -L $claude/$name && $claude/$name -ef $shared/$name ]]; then rm "$claude/$name"; fi
  rm -rf "${shared:?}/$name"
  # Otherwise `skills update` would bring it back.
  [[ ! -f $lock ]] || node -e '
    const fs = require("fs"), [file, name] = process.argv.slice(1)
    const lock = JSON.parse(fs.readFileSync(file, "utf8"))
    delete lock.skills[name]
    fs.writeFileSync(file, JSON.stringify(lock, null, 2))' "$lock" "$name"
done < "$work/stale"
cp "$work/names" "$state"
