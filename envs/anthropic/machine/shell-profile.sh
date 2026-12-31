# shellcheck shell=bash
# Puts the tools that mise installed first on PATH. Installed as
# /etc/profile.d/zz-mise.sh, and read by every command that Claude runs.

case ":$PATH:" in
  *":$HOME/.local/share/mise/shims:"*) ;;
  *) export PATH="$HOME/.local/share/mise/shims:$PATH" ;;
esac
export LANG="${LANG:-C.UTF-8}"
