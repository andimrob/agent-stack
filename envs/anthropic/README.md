# Claude Code cloud environment

The setup for one Claude Code [cloud environment](https://code.claude.com/docs/en/cloud-environments) that works for any of my repos. It installs [mise](https://mise.jdx.dev), then sets up each repo from that repo's own `mise.toml`. Nothing about a language or a project goes in here.

| File | What it is |
| --- | --- |
| [`cloud-setup.sh`](cloud-setup.sh) | The only part to paste. Downloads `machine/` at a pinned commit and runs `install.sh`. |
| [`machine/install.sh`](machine/install.sh) | Puts the files below in place and adds the session hook. |
| [`machine/cloud-bootstrap`](machine/cloud-bootstrap) | Installs mise and sets up each repo. |
| [`machine/mise-config.toml`](machine/mise-config.toml) | mise's settings for the machine, with the 24-hour rule. |
| [`machine/shell-profile.sh`](machine/shell-profile.sh) | Puts mise's tools on `PATH`. |
| [`machine/claude-note.md`](machine/claude-note.md) | What Claude is told about the machine. |

## Set it up

1. At [claude.ai/code](https://claude.ai/code), open the environment picker under the message box and add or edit an environment.
2. Under **Setup script**, choose `cloud-setup.sh` or paste it in.
3. Under **Network access**, stay on **Limited**, keep **Allow package managers** checked, and allow these two domains:

   | Domain | Why |
   | --- | --- |
   | `mise-versions.jdx.dev` | Tool versions, release data and signatures. mise can't install Ruby, Python and many other tools without it. |
   | `tuf-repo-cdn.sigstore.dev` | The keys that mise checks those signatures with. |

4. Start a session on a repo and send: "Show me the cloud-bootstrap summary. Then run `mise x python@3.13 -- python -V` and `mise x ruby@3.4 -- ruby -v`." You should see your repo marked `ready` and two version numbers.

## Change it

The environment runs the commit pinned in `cloud-setup.sh`, so a push to this repo can't change what runs as root in every session. To move it to a newer version:

1. Merge the change to `machine/`.
2. Put that commit's full hash in `COMMIT` in `cloud-setup.sh`.
3. Paste `cloud-setup.sh` into the environment again. New sessions then rebuild the saved disk.

The summary starts with the commit that a session runs.

To update mise, pick a [release](https://github.com/jdx/mise/releases) more than 24 hours old and open its `SHASUMS256.txt`. Copy the version and the hash on the line that ends in `-linux-x64` into `MISE_VERSION` and `MISE_SHA256` in `machine/cloud-bootstrap`.

## How it works

Claude Code runs a setup script once, saves the disk, and starts sessions from that copy for about two days. Every session gets a fresh clone of its repos. So there are two phases:

| Phase | When | What it does in each repo |
| --- | --- | --- |
| Setup | When the environment is built or its saved disk expires | Installs the tools and runs the `bootstrap` task |
| Session | At the start of every session, through a `SessionStart` hook | Installs tools the disk lacks, then runs `deps:install`, or `bootstrap` if there is no `deps:install` |

- The hook runs `cloud-bootstrap`, which prints a summary for Claude. Claude can also run it by hand. A note in the machine's `~/.claude/CLAUDE.md` asks Claude to do that if the hook didn't run.
- Tasks run as root with nobody watching, so only repos whose GitHub owner is in `TRUSTED_OWNERS` are set up on their own.
- Only packages, tools and tasks are applied. A repo's `[bootstrap]` dotfiles, system files and services are skipped, because repos share the machine.
- A failing repo doesn't stop the others or the session. The setup script fails only if it can't download its files or put them in place. A disk without them would be saved and reused, so an error is better there.

## Prepare a repo

One `bootstrap` task is enough for most repos. The same `mise bootstrap` then works on a laptop.

JavaScript, with `"packageManager": "pnpm@11.29.1"` in `package.json` and `minimumReleaseAge: 1440` in `pnpm-workspace.yaml`:

```toml
[tools]
node = "24"

[tasks.bootstrap]
run = ["corepack enable pnpm", "pnpm install --frozen-lockfile"]
```

Python, with `exclude-newer = "24 hours"` under `[tool.uv]` in `pyproject.toml`:

```toml
[tools]
python = "3.13"

[tasks.bootstrap]
run = "uv sync --locked"
```

Ruby, with `source "https://rubygems.org", cooldown: 1` in the `Gemfile`:

```toml
[tools]
ruby = "3.4"

[tasks.bootstrap]
run = "bundle install"
```

Split the work when part of it is slow or needs a secret:

```toml
# Slow, and stays on the machine. Runs before the environment's secrets are set.
[tasks.bootstrap]
run = "./script/build-test-database-image"

# Goes in the clone, so it runs in every session.
[tasks."deps:install"]
run = "bundle install"
```

- **`mise.cloud.toml`** holds settings for the cloud only, such as apt packages under `[bootstrap.packages]`.
- **`mise.lock`** is enforced when it exists. Lock the cloud's platform too: `mise lock --platform linux-x64,macos-arm64`.

## The 24-hour rule

Nothing should be installed within 24 hours of its release, against supply chain attacks. The script can enforce only part of that:

| What | Covered? |
| --- | --- |
| mise itself | Pinned by version and hash. Pick a release that is old enough. |
| Tools that mise installs | Yes, when mise picks the version. An exact version in `mise.toml` or `mise.lock` gets through. |
| A repo's packages | Only by the repo's own setting, as above. pnpm 11 also checks the lockfile. uv and Bundler check only new picks, and Bundler needs 4.0.13 or later: older ones ignore `cooldown`. |
| apt packages | No |
