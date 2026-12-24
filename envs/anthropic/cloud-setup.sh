#!/bin/bash
# Shared setup script for a Claude Code cloud environment.
#
# Installs mise and sets up each of your repos from its own mise.toml, so
# nothing about a language goes in here. Two tasks in a repo's mise.toml, both
# optional, say what to do beyond installing its [tools]:
#
#   bootstrap     Slow things that stay on the machine. Runs when the environment
#                 is built, before its network secrets are set, so it can't need one.
#   deps:install  The repo's own packages. Runs at the start of every session,
#                 because every session starts from a fresh clone.
#
# A repo with only a bootstrap task runs that in every session instead.
#
# Claude Code saves the disk after this script, and starts sessions from that
# copy for about two days without running the script again. So the script leaves
# behind a `cloud-bootstrap` command and a hook that runs it in each session.
#
# To update mise: pick a release more than 24 hours old at
# https://github.com/jdx/mise/releases, open its SHASUMS256.txt, and copy the
# version and the hash on the line that ends in "-linux-x64" into the two pins
# below. Anyone who uses the environment can read this script: no secrets.
#
# The README beside this script in andimrob/agent-stack has the rest.

cat > /usr/local/bin/cloud-bootstrap <<'HELPER'
#!/bin/bash
# Usage: cloud-bootstrap [folder ...]
# Sets up every repo in /home/user, or only the folders given. Safe to rerun.
# A folder you name is trusted, whoever owns it.

SCRIPT_VERSION="2026-12-24.1" # change it when you edit the script

MISE_VERSION="2026.12.15" # released 2026-12-21
MISE_SHA256="4c77424757584f22625ded67881298f1a7131da2284ad60aab6b765f24c96b2d"

# A repo's tasks run as root with nobody watching, so only repos of these GitHub
# owners are set up on their own.
TRUSTED_OWNERS="andimrob" # separate more with spaces

# What a repo may set up with `mise bootstrap`. The rest, like dotfiles, system
# files and services, belongs to a real machine and could break this shared one.
PARTS="plugins,packages,tools"

REPOS_DIR="${REPOS_DIR:-/home/user}"
LOGS=/var/log/cloud-bootstrap
DONE=/var/lib/cloud-bootstrap # which bootstrap tasks this disk has already run
MISE=/usr/local/bin/mise
PROFILE=/etc/profile.d/zz-mise.sh

# setup: building the environment. session: the hook. manual: run by hand.
mode=manual
case "${1:-}" in --setup | --session) mode=${1#--}; shift ;; esac

# A setup script over about five minutes isn't saved, and the hook gets ten.
budget=570
[ "$mode" = setup ] && budget=230

is_pinned_mise() { [ "$(sha256sum "$1" 2>/dev/null | cut -d' ' -f1)" = "$MISE_SHA256" ]; }

# GitHub and npm carry the same file, so one hash covers both.
install_mise() {
  is_pinned_mise "$MISE" && return
  local tmp source url path
  tmp=$(mktemp -d) || return 1
  for source in \
    "https://github.com/jdx/mise/releases/download/v$MISE_VERSION/mise-v$MISE_VERSION-linux-x64.tar.gz mise/bin/mise" \
    "https://registry.npmjs.org/@jdxcode/mise-linux-x64/-/mise-linux-x64-$MISE_VERSION.tgz package/bin/mise"; do
    read -r url path <<<"$source"
    curl -fsSL --retry 2 --max-time 60 "$url" | tar -xzO "$path" >"$tmp/mise" 2>/dev/null
    if is_pinned_mise "$tmp/mise"; then
      install -m 755 "$tmp/mise" "$MISE"
      rm -rf "$tmp"
      return
    fi
    echo "mise $MISE_VERSION from $(cut -d/ -f3 <<<"$url") is missing or doesn't match its hash."
  done
  rm -rf "$tmp"
  return 1
}

configure_mise() {
  mkdir -p /etc/mise || return
  # A repo can keep cloud-only settings in mise.cloud.toml.
  echo 'env = ["cloud"]' >/etc/mise/miserc.toml || return
  cat >/etc/mise/config.toml <<'TOML'
[settings]
# Skip tool releases less than a day old, against supply chain attacks.
minimum_release_age = "24h"
# In a repo that isn't trusted, use the machine's own tools instead of failing.
shims.untrusted_config = "skip"
# Report a Ruby with no ready-made build instead of compiling it for minutes.
ruby.compile = false
TOML
}

configure_shells() {
  cat >"$PROFILE" <<EOF || return
case ":\$PATH:" in *:$HOME/.local/share/mise/shims:*) ;; *) export PATH="$HOME/.local/share/mise/shims:\$PATH" ;; esac
export LANG="\${LANG:-C.UTF-8}"
EOF
  # ~/.bashrc stops early in shells that aren't interactive, so this goes first.
  local bashrc
  bashrc=$(cat "$HOME/.bashrc" 2>/dev/null)
  grep -qxF ". $PROFILE" <<<"$bashrc" || printf '. %s\n%s\n' "$PROFILE" "$bashrc" >"$HOME/.bashrc"
}

configure_claude() {
  local settings="$HOME/.claude/settings.json" note="$HOME/.claude/CLAUDE.md" updated
  mkdir -p "$HOME/.claude" || return

  [ -s "$settings" ] || echo '{}' >"$settings"
  updated=$(jq --arg run "/usr/local/bin/cloud-bootstrap --session" '
    ((.hooks.SessionStart // []) | map(select(.hooks[0].command != $run))) as $others
    | .hooks.SessionStart = $others + [{
        matcher: "startup|resume",
        hooks: [{type: "command", command: $run, timeout: 600}]
      }]' "$settings") || return
  echo "$updated" >"$settings" || return

  # A backup, in case a session doesn't run the hook.
  touch "$note"
  sed -i '/<!-- cloud-setup -->/,/<!-- \/cloud-setup -->/d' "$note"
  cat >>"$note" <<'MD'
<!-- cloud-setup -->
## This cloud machine

- A startup hook runs `cloud-bootstrap`, which installs each repo's tools and
  packages through mise and prints a summary that starts with "cloud-bootstrap".
  If you have no such summary, run `cloud-bootstrap` yourself, with a 10 minute
  timeout, before you build, test or run code.
- Run it again when a tool or package is missing, or after you add a repo.
- If it skips a repo because of its owner, ask before you set that repo up.
- If a tool has the wrong version, put `mise exec --` in front of the command.
- Never install a package or tool release that is less than 24 hours old, and
  never add an exception to a repo's minimum release age. Ask first.
<!-- /cloud-setup -->
MD
}

has_mise_config() {
  local file
  for file in mise.toml .mise.toml mise/config.toml .mise/config.toml \
    .config/mise.toml .config/mise/config.toml .tool-versions; do
    [ -f "$1/$file" ] && return
  done
  return 1
}

has_trusted_owner() {
  local url owner
  url=$(git config --file "$1/.git/config" remote.origin.url 2>/dev/null) || return 1
  owner=$(sed -E 's#/+$##; s#^.*[/:]([^/:]+)/[^/]+$#\1#' <<<"$url")
  [[ " ${TRUSTED_OWNERS,,} " == *" ${owner,,} "* ]]
}

# Runs in the repo's folder, in a shell of its own.
set_up_repo() {
  local done_file="$DONE/$1" parts="$PARTS" deps=false locked=()
  # Untrusted, mise ignores the repo's settings, lockfile and tasks.
  "$MISE" trust --yes . || return
  [ -f mise.lock ] && locked=(--locked)
  "$MISE" tasks ls --name-only 2>/dev/null | grep -qx deps:install && deps=true

  # With a deps:install task, the bootstrap task runs once per saved disk.
  [ "$mode" = session ] && [ "$deps" = true ] && [ -e "$done_file" ] || parts+=",task"
  "$MISE" bootstrap --yes --only "$parts" "${locked[@]}" || return
  touch "$done_file"

  if [ "$deps" = true ] && [ "$mode" != setup ]; then "$MISE" run deps:install; fi
}

ready=0 skipped=0 failed=0 summary="" tails=""
skip() { summary+="  skipped  $1"$'\n'; skipped=$((skipped + 1)); }

bootstrap() {
  local repo=$1 name log left started=$SECONDS status took
  name=$(basename "$repo")
  log="$LOGS/$name.log"
  has_mise_config "$repo" || { skip "$name: no mise config"; return; }
  if [ "$named" = false ] && ! has_trusted_owner "$repo"; then
    skip "$name: its owner isn't in TRUSTED_OWNERS. To set it up anyway: cloud-bootstrap $repo"; return
  fi
  left=$((budget - SECONDS))
  [ "$left" -ge 10 ] || { skip "$name: out of time, run cloud-bootstrap again"; return; }

  # 9 is the lock below: a service that a task starts must not hold on to it.
  (cd "$repo" && timeout -k 5 "$left" bash -c 'set_up_repo "$1"' _ "$name") </dev/null >"$log" 2>&1 9>&-
  status=$?
  took="$((SECONDS - started))s"
  if [ "$status" -eq 0 ]; then
    summary+="  ready    $name ($took)"$'\n'; ready=$((ready + 1)); return
  fi
  [ "$status" -ge 124 ] && status="$status, likely out of time"
  summary+="  FAILED   $name ($took): exit $status, full log in $log"$'\n'; failed=$((failed + 1))
  tails+="--- end of $log"$'\n'"$(tail -n 15 "$log")"$'\n'
}
export -f set_up_repo
export mode PARTS DONE MISE

exec 9>/tmp/cloud-bootstrap.lock
flock -w 300 9

mkdir -p "$LOGS" "$DONE"
if [ "$mode" = setup ]; then
  if ! { configure_mise && configure_shells && configure_claude; }; then
    echo "cloud-bootstrap $SCRIPT_VERSION: could not write its settings, so sessions wouldn't be set up."
    exit 2
  fi
fi

# The hook's way to put mise's tools on PATH in every command Claude runs.
[ -n "${CLAUDE_ENV_FILE:-}" ] && echo ". $PROFILE" >>"$CLAUDE_ENV_FILE"
# shellcheck source=/dev/null
. "$PROFILE"

if ! install_mise; then
  echo "cloud-bootstrap $SCRIPT_VERSION: could not install mise, so no repo was set up. Run cloud-bootstrap to retry."
  [ "$mode" = manual ] && exit 1
  exit 0
fi

named=false
if [ $# -gt 0 ]; then
  named=true
  for dir in "$@"; do bootstrap "$(realpath "$dir")"; done
else
  for dir in "$REPOS_DIR"/*/; do
    [ -e "$dir.git" ] && bootstrap "${dir%/}"
  done
fi
"$MISE" reshim >/dev/null 2>&1

echo "cloud-bootstrap $SCRIPT_VERSION: $ready ready, $skipped skipped, $failed failed, ${SECONDS}s"
printf '%s' "$summary" "$tails"

# Claude reads what a hook prints only if the hook exits 0.
[ "$mode" != manual ] || [ "$failed" -eq 0 ]
HELPER
chmod 755 /usr/local/bin/cloud-bootstrap

# Exits 0 when a repo or a download fails, because the hook tries again in the
# session and an error can stop the session from starting. It fails only when the
# command or the hook itself could not be put in place.
/usr/local/bin/cloud-bootstrap --setup
