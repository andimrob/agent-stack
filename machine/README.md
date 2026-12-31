# Coding agents on a machine

Everything a machine needs for my coding agents. It works beside any other setup, such as chezmoi or the machine's own mise config, and never applies or changes those.

## Set it up

It needs Git and [mise](https://mise.jdx.dev/installing-mise.html) 2026.12.22 or later. On Linux, also install the tools Claude Code's sandbox uses, because it refuses to start without them: `sudo apt-get install bubblewrap socat`. Ubuntu also stops the sandbox through AppArmor until you allow it.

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
| `mise run agents:check` | Starts each agent and reports whether it sees the guidance, plugins, settings and permissions |
| `mise run agents:undo` | Removes what `apply` put in place |

Run `check` after every `apply`. It needs `python3` but no API key, and it doesn't change your settings. It starts the real programs with a stand-in for the model, so it shows what they load, not whether a model follows it.

`apply` stops if a file already exists and isn't its own. Add `--force-dotfiles` to move the old file to `~/.local/state/mise/dotfiles-backups` and take its place. `undo` doesn't bring that file back, so copy it from there.

Some harnesses write to their own settings files, so `apply` merges into those and leaves other settings alone. Lists are replaced whole: a command you allowed by hand on one machine is dropped at the next `apply`, so add it here instead. Every `apply` first copies the ones that exist to `~/.local/state/agent-stack`. `undo` leaves the merged settings and the installed tools in place. To go back completely, copy them back from the oldest folder there.

## Before the first apply on a machine with Codex

Delete `sandbox_mode` and `[sandbox_workspace_write]` from `~/.codex/config.toml` if they are there. They override the shared permissions, and mise can add settings but not take away ones it didn't write.

If you used the old dotfiles, also delete `~/.codex/rules/claude.rules`. `agent.rules` replaces it, and Codex reads every rules file it finds.

## How it works

- [`mise.agents.toml`](../mise.agents.toml) lists what goes where. mise reads it only when one of these tasks runs, so `mise bootstrap` in this repo still sets up only the tools for working on it.
- [`mise/conf.d/agent-stack.toml`](mise/conf.d/agent-stack.toml) holds the command-line tools and the tasks. Claude Code follows its latest release, a day behind, and the others stay at the version written there. The tasks run `mise bootstrap` without the machine's own mise config, so they never apply it.
- [`home/`](home) holds the files, at the paths they have in the home folder. They are linked, so an edit in the checkout takes effect at once.
- Each harness with a settings file here has its own copy of the permissions, because each writes them differently. If you change one, change the others. A test fails when they differ, apart from rules that a harness can't express.
- [`guidance/personal.md`](../guidance/personal.md) is linked as the global instructions of every harness set up here, so they all read the same text. It goes in their default folders, so a `CODEX_HOME` of your own is not covered.

Only what an agent needs belongs here: something it would miss when nobody is watching. Shell aliases, the status line, themes and notifications are for a person, so they belong in the machine's own setup. `apply` leaves them alone.

Skills are installed separately, with [`npx skills`](../docs/distribution.md).

This is a public repo. Anything personal to me goes in my private `bstack` repo, and work settings go in neither.
