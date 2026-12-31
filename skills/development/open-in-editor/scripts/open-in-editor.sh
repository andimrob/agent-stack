#!/usr/bin/env bash
set -euo pipefail

die() { printf 'open-in-editor: %s\n' "$1" >&2; exit 1; }

split_location() {
  local target=$1
  location_path=$target
  location_suffix=''
  if [[ $target =~ ^(.*[^:0-9]):([0-9]+(:[0-9]+)?)$ ]]; then
    location_path=${BASH_REMATCH[1]}
    location_suffix=":${BASH_REMATCH[2]}"
  fi
}

resolve_inside_root() {
  local root=$1 path=$2 absolute
  [[ $path == /* ]] || path="$root/$path"
  [[ -e $path ]] || die "no such file: $path"
  absolute="$(cd "$(dirname "$path")" && pwd -P)/$(basename "$path")"
  [[ $absolute == "$root" || $absolute == "$root"/* ]] || die "$absolute is outside $root"
  printf '%s' "$absolute"
}

root=$(git rev-parse --show-toplevel 2> /dev/null) || die 'the current directory is not in a git repository'
root=$(cd "$root" && pwd -P)
branch=$(git branch --show-current)
editor=${AGENT_EDITOR:-code}
editor_args=(--reuse-window "$root")

if (( $# > 0 )); then
  split_location "$1"
  file=$(resolve_inside_root "$root" "$location_path")
  editor_args+=(--goto "$file$location_suffix")
fi

"$editor" "${editor_args[@]}"
printf 'Opened %s (branch: %s)\n' "$root" "${branch:-detached HEAD}"
[[ -z ${file:-} ]] || printf 'Active file: %s%s\n' "$file" "$location_suffix"
