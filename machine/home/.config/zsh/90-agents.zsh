alias wts='wt switch'
alias wtsc='wt switch --create'
alias wtl='wt list'
alias wtr='wt remove'
alias wtm='wt merge'

alias cl='claude --ide'
alias plans='glow ~/.claude/plans/'
alias editplans='${EDITOR:-vi} ~/.claude/plans/'

# Lets wt change the shell's folder.
if command -v wt >/dev/null; then eval "$(command wt config shell init zsh)"; fi

# Loads the key into this shell only. Claude Code would otherwise bill the API
# instead of the subscription.
anthropic-key() {
  local key
  key=$(op read "op://Developer/Anthropic Test Key/credential") && export ANTHROPIC_API_KEY=$key
}
