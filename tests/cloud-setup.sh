#!/usr/bin/env bash
# Run the cloud setup script with its system paths moved into a disposable directory.
set -euo pipefail
trap 'echo "FAIL: line $LINENO" >&2' ERR

if [ "$(uname -sm)" != "Linux x86_64" ]; then
  echo "SKIP: the script installs the Linux x86_64 build of mise"
  exit 0
fi

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(mktemp -d)
trap 'rm -rf "$test_root"' EXIT

export HOME="$test_root/home" REPOS_DIR="$test_root/repos" MISE_SYSTEM_CONFIG_DIR="$test_root/etc/mise"
export MISE_DATA_DIR="$HOME/.local/share/mise"
unset CLAUDE_ENV_FILE
mkdir -p "$HOME/.claude" "$REPOS_DIR" "$test_root"/{bin,etc/profile.d,opt,var,source}

# "Download" this checkout instead of the pinned commit.
cp -R "$repo_root/envs/anthropic/." "$test_root/source"
sed -i -e "s#/usr/local/bin#$test_root/bin#g" -e "s#/etc/#$test_root/etc/#g" \
  -e "s#/var/#$test_root/var/#g" -e "s#/opt/#$test_root/opt/#g" \
  -e "s#/tmp/cloud-bootstrap.lock#$test_root/lock#g" \
  -e "s#^url=.*#url=file://$test_root/source/machine#" \
  "$test_root/source/cloud-setup.sh" "$test_root/source/machine"/*
setup="$test_root/source/cloud-setup.sh"

add_repo() { # name, owner, mise.toml
  git init -q "$REPOS_DIR/$1"
  git -C "$REPOS_DIR/$1" remote add origin "https://github.com/$2/$1.git"
  if [ -n "$3" ]; then printf '%s\n' "$3" > "$REPOS_DIR/$1/mise.toml"; fi
}
task() { printf '[tasks."%s"]\nrun = "echo %s >> %s/ran"\n' "$1" "$2" "$test_root"; }
expect() { grep -qF -- "$1" "$test_root/out" || { cat "$test_root/out"; echo "FAIL: no \"$1\""; exit 1; }; }
expect_ran() {
  [ "$(sort "$test_root/ran" | xargs)" = "$1" ] || { cat "$test_root/ran"; echo "FAIL: expected $1"; exit 1; }
  : > "$test_root/ran"
}

echo '{"theme": "dark"}' > "$HOME/.claude/settings.json"
add_repo one-task andimrob "$(task bootstrap one-task)"
add_repo two-tasks AndiMRob "$(task bootstrap slow)
$(task deps:install deps)"
add_repo fails andimrob $'[tasks.bootstrap]\nrun = "exit 3"'
add_repo plain andimrob ""
add_repo stranger someone-else "$(task bootstrap stranger)"

bash "$setup" > "$test_root/out" # exits 0 although a repo fails
expect "2 ready, 2 skipped, 1 failed"
expect "exit 3, full log"
expect "plain: no mise config"
expect "stranger: its owner isn't in TRUSTED_OWNERS"
expect_ran "one-task slow"

# A repo added after the disk was saved still gets its bootstrap task, once.
add_repo late andimrob "$(task bootstrap late-slow)
$(task deps:install late-deps)"
hook=$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$HOME/.claude/settings.json")
bash -c "$hook" > "$test_root/out"
expect "3 ready, 2 skipped, 1 failed"
expect_ran "deps late-deps late-slow one-task"
bash -c "$hook" > "$test_root/out"
expect_ran "deps late-deps one-task"

# Run by hand, it does everything and reports failure.
if "$test_root/bin/cloud-bootstrap" > "$test_root/out"; then echo "FAIL: expected an error"; exit 1; fi
"$test_root/bin/cloud-bootstrap" "$REPOS_DIR/stranger" > "$test_root/out"
expect "1 ready, 0 skipped, 0 failed"

# A second setup adds nothing twice and keeps other settings.
bash "$setup" > "$test_root/out"
[ "$(jq -c '[.theme, (.hooks.SessionStart | length)]' "$HOME/.claude/settings.json")" = '["dark",1]' ]
[ "$(grep -c 'This cloud machine' "$HOME/.claude/CLAUDE.md")" = 1 ]
[ "$(grep -c zz-mise "$HOME/.bashrc")" = 1 ]
shim=$(env PATH=/usr/bin:/bin bash -c ". '$HOME/.bashrc'; echo \"\$PATH\"")
[[ "$shim" == "$HOME/.local/share/mise/shims:"* ]]

# A mise that doesn't match its hash is refused.
sed -i 's/^MISE_SHA256="./MISE_SHA256="x/' "$test_root/source/machine/cloud-bootstrap"
rm "$test_root/bin/mise"
bash "$setup" > "$test_root/out"
expect "could not install mise"
[ ! -e "$test_root/bin/mise" ]

# A file that can't be downloaded stops the setup.
rm "$test_root/source/machine/claude-note.md"
if bash "$setup" > "$test_root/out" 2>&1; then echo "FAIL: expected an error"; exit 1; fi

echo "PASS: setup, session hook, manual run, owner check, hash check and failed download"
