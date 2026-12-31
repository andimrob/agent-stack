# Coding agents on a machine

Everything a machine needs for my coding agents. It works beside any other setup, such as chezmoi or the machine's own mise config, and never applies or changes those.

## Set it up

It needs Git and [mise](https://mise.jdx.dev/installing-mise.html) 2026.12.22 or later.

```bash
git clone https://github.com/andimrob/agent-stack ~/.local/share/agent-stack
~/.local/share/agent-stack/machine/bin/agent-stack preview
~/.local/share/agent-stack/machine/bin/agent-stack apply
```

After that, `agent-stack` is a command of its own, in `~/.local/bin`:

| Command | What it does |
| --- | --- |
| `agent-stack preview` | Shows what `apply` would change |
| `agent-stack apply` | Puts everything in place |
| `agent-stack update` | Gets the latest version, then applies it |
| `agent-stack undo` | Removes what `apply` put in place |

`apply` stops if a file already exists and isn't its own. `apply --replace` moves the old file to `~/.local/state/mise/dotfiles-backups` and takes its place. `undo` doesn't bring that file back, so copy it from there.

## How it works

- [`mise.agents.toml`](../mise.agents.toml) lists what goes where. mise reads it only when `agent-stack` asks for it, so `mise bootstrap` in this repo still sets up only the tools for working on it.
- [`home/`](home) holds the files, at the paths they have in the home folder. They are linked, so an edit in the checkout takes effect at once.

Skills are installed separately, with [`npx skills`](../docs/distribution.md).

This is a public repo. Anything personal to me goes in my private `bstack` repo, and work settings go in neither.
