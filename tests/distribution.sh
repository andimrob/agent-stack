#!/usr/bin/env bash
# Install the actual skill tree into a disposable project, never user directories.
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(mktemp -d)
trap 'rm -rf "$test_root"' EXIT
node_executable=$(node -p 'process.execPath')
export DISABLE_TELEMETRY=1

npm install --prefix "$test_root/tooling" --ignore-scripts --no-package-lock \
  --no-audit --no-fund skills@1.7.6
mkdir -p "$test_root/source" "$test_root/project"
cp -R "$repo_root/skills" "$test_root/source/skills"

# A future skill in another category must be included without an explicit list.
fixture="$test_root/source/skills/example/travel/distribution-fixture"
mkdir -p "$fixture/assets"
cat > "$fixture/SKILL.md" <<'EOF'
---
name: distribution-fixture
description: Synthetic skill used only by the distribution smoke test.
---
Read assets/checklist.txt when preparing the fictional trip.
EOF
printf 'A synthetic packing checklist.\n' > "$fixture/assets/checklist.txt"

cd "$test_root/project"
"$node_executable" "$test_root/tooling/node_modules/skills/bin/cli.mjs" \
  add "$test_root/source" --skill '*' \
  --agent claude-code codex opencode cursor gemini-cli --full-depth --yes

python3 - "$test_root/source/skills" <<'PY'
import sys
from pathlib import Path

source = Path(sys.argv[1])
skills = sorted(source.rglob('SKILL.md'))
assert len(skills) >= 2, 'Expected real skills plus the future-skill fixture'
names = [skill.parent.name for skill in skills]
assert len(names) == len(set(names)), 'Skill names must be unique across categories'

for skill in skills:
    name = skill.parent.name
    canonical = Path('.agents/skills') / name
    claude = Path('.claude/skills') / name
    assert canonical.is_dir(), f'{name} was not installed to the shared directory'
    assert claude.is_symlink(), f'Claude Code is missing its link for {name}'
    assert claude.resolve() == canonical.resolve(), f'{name} has divergent installs'
    for original in skill.parent.rglob('*'):
        if original.is_file():
            relative = original.relative_to(skill.parent)
            assert (canonical / relative).read_bytes() == original.read_bytes(), (
                f'{name}/{relative} missing or changed during installation'
            )

installed = {path.name for path in Path('.agents/skills').iterdir()}
assert installed == set(names), f'Unexpected installed skill directories: {installed}'
assert Path('skills-lock.json').is_file(), 'Project installation was not recorded'
print(f'PASS: {len(skills)} skills installed, with complete payloads and shared Claude links')
PY

# The documented install is global. Point HOME at a disposable directory and drop
# overrides that could redirect Claude Code or Codex to real user folders.
global_home="$test_root/home"
mkdir -p "$global_home"
env -u CLAUDE_CONFIG_DIR -u CODEX_HOME \
  HOME="$global_home" XDG_CONFIG_HOME="$global_home/.config" \
  "$node_executable" "$test_root/tooling/node_modules/skills/bin/cli.mjs" \
  add "$test_root/source" --global --skill '*' \
  --agent claude-code codex opencode --full-depth --yes

python3 - "$test_root/source/skills" "$global_home" <<'PY'
import sys
from pathlib import Path

source = Path(sys.argv[1])
home = Path(sys.argv[2])
names = sorted(skill.parent.name for skill in source.rglob('SKILL.md'))
canonical_root = home / '.agents/skills'
# OpenCode reads its own folder plus the Claude and .agents folders for compatibility.
opencode_roots = [home / '.config/opencode/skills', home / '.claude/skills', canonical_root]

for name in names:
    canonical = canonical_root / name
    claude = home / '.claude/skills' / name
    assert (canonical / 'SKILL.md').is_file(), f'Codex cannot find {name} globally'
    assert claude.is_symlink(), f'Claude Code is missing its global link for {name}'
    assert claude.resolve() == canonical.resolve(), f'{name} has divergent global installs'
    assert any((root / name / 'SKILL.md').is_file() for root in opencode_roots), (
        f'OpenCode cannot find {name} in any of its global skill folders'
    )

installed = {path.name for path in canonical_root.iterdir()}
assert installed == set(names), f'Unexpected global skill directories: {installed}'
print(f'PASS: {len(names)} skills installed globally for Claude Code, Codex, and OpenCode')
PY
