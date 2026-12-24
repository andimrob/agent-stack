#!/bin/bash
# Paste this into the Setup script box of a Claude Code cloud environment.
# It downloads the files in machine/ and runs machine/install.sh. No secrets go
# in here: anyone who uses the environment can read it.

# The commit of andimrob/agent-stack to use. A change there does nothing until
# you put its commit here and paste this again.
COMMIT=dcb36a14066914f01d0197bc374afa99566079f1

url="https://raw.githubusercontent.com/andimrob/agent-stack/$COMMIT/envs/anthropic/machine"
mkdir -p /opt/cloud-setup && cd /opt/cloud-setup || exit 1
for file in install.sh cloud-bootstrap mise-config.toml shell-profile.sh claude-note.md; do
  curl -fsSL --retry 3 --max-time 30 -O "$url/$file" || exit 1
done
echo "$COMMIT" >commit
bash install.sh
