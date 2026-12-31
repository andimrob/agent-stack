# agent-stack

The skills, settings and tools that every coding agent I use should have. Skills for my own everyday life are in a private repo. Previously named `agent-dev-stack`.

## Personal guidance

[`guidance/personal.md`](guidance/personal.md) is the portable source for my personal preferences. Keep harness-specific adapters separate from this baseline. Skills remain under `skills/`; future lifecycle hooks and supporting scripts belong in this same repository, with harness-specific behavior isolated.

See [guidance delivery](docs/guidance-delivery.md) for the current manual native-file route, the approved reconciliation decisions, and the remaining one-day delivery and verification plan. The skills installer below distributes skills; it does not install personal guidance.

## Skills

- [`skills/development/create-pr`](skills/development/create-pr/SKILL.md): prepare, create, or update a pull request in my writing style, with consistent formatting and accurate validation notes.
- [`skills/development/council-review`](skills/development/council-review/SKILL.md): review a pull request with a council of eight expert reviewers who deliberate and vote; only findings every member agrees on are accepted, ranked by severity, with pre-existing problems kept apart from those the PR caused.
- [`skills/development/open-in-editor`](skills/development/open-in-editor/SKILL.md): open VS Code on the worktree and branch the agent works in, optionally with one file as the active tab.

Each skill lives in `skills/<category>/<skill-name>/` and has its own `SKILL.md`. Category directories are organizational; they are not skills themselves.

## Environments

- [`envs/anthropic`](envs/anthropic/README.md): the setup script for my Claude Code cloud environment, which sets up any repo from its own `mise.toml`.

## Machine setup

- [`machine`](machine/README.md): one command that sets up the coding agents on a machine.

## Install skills in multiple coding agents

With Node.js 22.20.0+ and Git installed:

```bash
npx --yes skills@1.7.6 add andimrob/agent-stack --global \
  --skill '*' --agent claude-code codex opencode --full-depth
```

Add `cursor gemini-cli` after `opencode` to target those agents too. This installs the same skills into each selected harness; no separate skill versions are needed. Inspect destinations and any same-name replacements before installing. The CLI can run non-interactively when it detects a coding agent.

Merge skill changes to `main` to publish them, then rerun the command on each machine to refresh existing skills and discover new ones. Updates are explicit, not pushed automatically into running harnesses.

See [distribution](docs/distribution.md) for project installs, updates, removal, fixed revisions, supported paths, and the distinction between Agent Skills and native plugins.

Keep skill names unique across categories. Bundle references and helpers with the skill that needs them, using relative paths so a skill can be used on its own. Add further categories only when actual skills need them.

This is a public repository. Examples are synthetic; private work artifacts, personal records, and credentials belong outside it.

## Contributing

Run `mise bootstrap` to install ShellCheck, the one tool here that a cloud session lacks. See [AGENTS.md](AGENTS.md) for conventions and [the create-pr scenarios](tests/create-pr.md) for behavioral checks. Run `bash tests/open-in-editor.sh` for the open-in-editor helper, `bash tests/cloud-setup.sh` for the cloud setup script, and `bash tests/machine-setup.sh` for the machine setup. Run `bash tests/distribution.sh` to verify multi-agent installation and `shellcheck tests/distribution.sh` to lint the test. There is no application build step.
