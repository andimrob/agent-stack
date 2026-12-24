#!/bin/bash
# Puts the files in this folder in place, then sets up the repos already here.
# Runs once, when the cloud environment is built.
set -e
cd "$(dirname "$0")"

install -m 755 cloud-bootstrap /usr/local/bin/cloud-bootstrap
install -m 644 shell-profile.sh /etc/profile.d/zz-mise.sh
install -D -m 644 mise-config.toml /etc/mise/config.toml
# A repo can keep cloud-only settings in mise.cloud.toml.
echo 'env = ["cloud"]' >/etc/mise/miserc.toml

mkdir -p ~/.claude
touch ~/.bashrc ~/.claude/CLAUDE.md
[ -s ~/.claude/settings.json ] || echo '{}' >~/.claude/settings.json

# ~/.bashrc stops early in shells that aren't interactive, so this goes first.
if ! grep -q zz-mise.sh ~/.bashrc; then
  bashrc=$(cat ~/.bashrc)
  printf '. /etc/profile.d/zz-mise.sh\n%s\n' "$bashrc" >~/.bashrc
fi

# The hook that sets up the repos at the start of every session.
settings=$(jq --arg run "/usr/local/bin/cloud-bootstrap --session" '
  ((.hooks.SessionStart // []) | map(select(.hooks[0].command != $run))) as $others
  | .hooks.SessionStart = $others + [{
      matcher: "startup|resume",
      hooks: [{type: "command", command: $run, timeout: 600}]
    }]' ~/.claude/settings.json)
echo "$settings" >~/.claude/settings.json

# A backup, in case a session doesn't run the hook.
grep -qF "$(head -n 1 claude-note.md)" ~/.claude/CLAUDE.md || cat claude-note.md >>~/.claude/CLAUDE.md

# Exits 0 even if a repo fails, because the hook tries again in the session.
/usr/local/bin/cloud-bootstrap --setup
