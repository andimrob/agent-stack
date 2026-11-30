---
name: open-in-editor
description: Use when Rob asks to open, show, or inspect the current work in his editor — "open this in VS Code", "show me the worktree", "open <file> in my editor". Opens VS Code on the root of the worktree and branch this session works in, optionally with one file as the active tab.
---

# Open in editor

Rob drives work from agent UIs and wants to check the agent's changes in VS Code. Open the worktree that this session edits, not the main checkout or another worktree.

Run [the helper](scripts/open-in-editor.sh) from this session's working directory:

```bash
bash <skill-dir>/scripts/open-in-editor.sh [path[:line[:column]]]
```

- With no argument, it opens or focuses the VS Code window for the worktree root.
- With a path, it also opens that file as the active tab. Pass a path relative to the worktree root, or an absolute path inside it. Add `:line` or `:line:column` to jump to a location.
- When Rob names a file loosely ("the test you just changed"), resolve it to a real path in the worktree first.
- It fails without opening anything when the directory is not in a git repository, the file does not exist, or the path is outside the worktree. Report the error; do not guess another file.
- `AGENT_EDITOR` overrides the `code` command, for example `cursor`.

Tell Rob the worktree root, the branch, and the active file that the helper printed.

The `code` CLI talks to the running VS Code app. A sandboxed agent shell can block that. If the command fails for that reason, rerun it outside the sandbox when the harness allows it; otherwise give Rob the exact command to run.
