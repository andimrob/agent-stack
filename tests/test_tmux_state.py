import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "machine" / "home" / ".claude" / "tmux-state.sh"
FAKE_TMUX = """#!/usr/bin/env bash
printf '%s\\n' "$*" >>"$TMUX_LOG"
[ -z "$TMUX_FAILS" ] || exit 1
case "$1" in
display-message) echo @3 ;;
list-panes) printf '%s\\n' $PANE_STATES ;;
esac
"""


class TmuxStateTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.log = Path(temp.name) / "log"
        tmux = Path(temp.name) / "tmux"
        tmux.write_text(FAKE_TMUX)
        tmux.chmod(0o755)
        self.env = {
            "PATH": f"{temp.name}:{os.environ['PATH']}",
            "TMUX_LOG": str(self.log),
            "TMUX_FAILS": "",
            "TMUX": "/tmp/tmux-501/default,1,0",
            "TMUX_PANE": "%7",
        }

    def report(self, state, panes="", **env):
        environment = {**self.env, "PANE_STATES": panes, **env}
        environment = {name: value for name, value in environment.items() if value is not None}
        self.assertEqual(subprocess.run([SCRIPT, state], env=environment).returncode, 0)
        return self.log.read_text().splitlines() if self.log.exists() else []

    def test_records_the_state_on_the_pane_claude_runs_in(self):
        self.assertIn("set-option -q -p -t %7 @claude_pane blocked", self.report("blocked", "blocked"))

    def test_the_window_shows_the_most_urgent_pane(self):
        for panes, shown in (("busy idle blocked", "blocked"), ("busy idle busy", "idle"), ("busy", "busy")):
            with self.subTest(panes=panes):
                self.assertIn(f"set-option -q -w -t @3 @claude {shown}", self.report("busy", panes))

    def test_off_clears_the_pane_and_an_empty_window(self):
        calls = self.report("off")
        self.assertIn("set-option -q -p -u -t %7 @claude_pane", calls)
        self.assertIn("set-option -q -w -u -t @3 @claude", calls)

    def test_off_keeps_the_window_flagged_while_another_pane_needs_you(self):
        self.assertIn("set-option -q -w -t @3 @claude blocked", self.report("off", "blocked"))

    def test_does_nothing_outside_tmux(self):
        for name in ("TMUX", "TMUX_PANE"):
            with self.subTest(missing=name):
                self.assertEqual(self.report("blocked", **{name: None}), [])

    def test_never_fails_a_claude_hook_when_tmux_errors(self):
        self.report("blocked", TMUX_FAILS="1")


if __name__ == "__main__":
    unittest.main()
