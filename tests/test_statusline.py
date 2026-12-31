import json
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "machine" / "home" / ".claude" / "statusline.sh"


def status_line(session):
    return subprocess.run([SCRIPT], input=json.dumps(session), capture_output=True, text=True, check=True).stdout


class StatusLineTest(unittest.TestCase):
    def test_shows_model_context_cost_and_time(self):
        line = status_line(
            {
                "model": {"display_name": "Opus"},
                "context_window": {"used_percentage": 45.7, "context_window_size": 200000},
                "cost": {"total_cost_usd": 1.5, "total_duration_ms": 125000},
            }
        )
        for part in ("Opus", "🌓 45% 90K", "$1.50", "2m5s"):
            self.assertIn(part, line)

    def test_shows_the_branch(self):
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run(["git", "init", "-q", "-b", "rob/example", folder], check=True)
            self.assertIn("rob/example", status_line({"workspace": {"current_dir": folder}}))

    def test_names_only_linked_worktrees(self):
        with tempfile.TemporaryDirectory() as folder:
            main, linked = Path(folder).resolve() / "my repo", Path(folder).resolve() / "linked"
            git = ["git", "-C", main, "-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false"]
            subprocess.run(["git", "init", "-q", "-b", "trunk", main], check=True)
            subprocess.run([*git, "commit", "-q", "--allow-empty", "-m", "x"], check=True)
            subprocess.run([*git, "worktree", "add", "-q", "-b", "side", linked], check=True)
            self.assertNotIn("[my repo]", status_line({"workspace": {"current_dir": str(main)}}))
            self.assertIn("[linked]", status_line({"workspace": {"current_dir": str(linked)}}))

    def test_works_with_nothing_to_show(self):
        self.assertIn("Unknown", status_line({}))


if __name__ == "__main__":
    unittest.main()
