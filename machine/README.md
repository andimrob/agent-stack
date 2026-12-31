# Coding agents on a machine

Everything a machine needs for my coding agents. It works beside any other setup, such as chezmoi or the machine's own mise config, and never applies or changes those.

## Set it up

It needs Git, jq and [mise](https://mise.jdx.dev/installing-mise.html) 2026.12.22 or later.

```bash
git clone https://github.com/andimrob/agent-stack ~/.local/share/agent-stack
export MISE_CONFIG_DIR=~/.local/share/agent-stack/machine/mise
mise run --skip-tools agents:preview
mise run agents:apply
unset MISE_CONFIG_DIR
```

After that, these work in every folder:

| Command | What it does |
| --- | --- |
| `mise run agents:preview` | Shows what `apply` would change |
| `mise run agents:apply` | Puts everything in place |
| `mise run agents:update` | Gets the latest version, then applies it |
| `mise run agents:undo` | Removes what `apply` put in place |

`apply` stops if a file already exists and isn't its own. Add `--force-dotfiles` to move the old file to `~/.local/state/mise/dotfiles-backups` and take its place. `undo` doesn't bring that file back, so copy it from there.

Claude Code and Codex write to their own settings files, so `apply` merges into those and leaves other settings alone. Lists are replaced whole: a command you allowed by hand on one machine is dropped at the next `apply`, so add it here instead. Every `apply` first copies both files to `~/.local/state/agent-stack`. `undo` leaves the merged settings and the installed tools in place. To go back completely, copy both files back from the oldest folder there.

## Before the first apply on a machine with Codex

Delete `sandbox_mode` and `[sandbox_workspace_write]` from `~/.codex/config.toml` if they are there. They override the shared permissions, and mise can add settings but not take away ones it didn't write.

## Shell and tmux

- zsh needs to read `~/.config/zsh/*.zsh`, after mise is on. That loads the worktrunk and Claude shortcuts. `plans` also needs [glow](https://github.com/charmbracelet/glow). `anthropic-key` loads the API key from 1Password into one shell.
- tmux needs `source-file -q ~/.config/tmux/agents.conf`, and `#{E:@claude_dot}` in the window format, to show Claude's state.
- Git reads one global ignore file and can't include another, so the lines for agents' files stay in the machine's own.

## How it works

- [`mise.agents.toml`](../mise.agents.toml) lists what goes where. mise reads it only when one of these tasks runs, so `mise bootstrap` in this repo still sets up only the tools for working on it.
- [`mise/conf.d/agent-stack.toml`](mise/conf.d/agent-stack.toml) holds the command-line tools and the tasks. Claude Code follows its latest release, a day behind, and the others stay at the version written there. The tasks run `mise bootstrap` without the machine's own mise config, so they never apply it. On a Mac, `apply` also installs the Claude app.
- [`home/`](home) holds the files, at the paths they have in the home folder. They are linked, so an edit in the checkout takes effect at once.
- Codex has its own copy of the permissions in Claude's settings, because it can express only part of them. A test compares the two, so a change to one without the other fails.
- [`guidance/personal.md`](../guidance/personal.md) is linked as the global instructions of Claude Code, Codex and OpenCode, so all three read the same text. It goes in their default folders, so a `CODEX_HOME` of your own is not covered.

Skills are installed separately, with [`npx skills`](../docs/distribution.md).

This is a public repo. Anything personal to me goes in my private `bstack` repo, and work settings go in neither.
