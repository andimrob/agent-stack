import json
import re
import shutil
import subprocess
import tomllib
import unittest
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent / "machine" / "home"
RULES = HOME / ".codex" / "rules" / "agent.rules"
CLAUDE = json.loads((HOME / ".claude" / "settings.json").read_text())
CODEX = tomllib.loads(re.sub(r"{%.*?%}", "", (HOME / ".codex" / "config.toml").read_text()))
PROFILE = CODEX["permissions"][CODEX["default_permissions"]]

# Codex rules match only the start of a command, so it can't express these.
CLAUDE_ONLY = {
    "Bash(git push * --force*)",
    "Bash(git push * -f*)",
    "Bash(git push *+*)",
    "Bash(git push * --delete*)",
    "Bash(git push * -d *)",
    "Bash(git push *:*)",
    "Bash(git push * main)",
    "Bash(git push * main *)",
    "Bash(git push * master)",
    "Bash(git push * master *)",
    "Bash(git push * --all*)",
    "Bash(git push * --mirror*)",
    "Bash(git -C * push *)",
}


# Claude's "--force*" covers these, but Codex matches whole words.
CODEX_ONLY = {"git push --force-with-lease", "git push --force-if-includes"}


def claude_commands(decision):
    return {
        entry.removeprefix("Bash(").removesuffix(")").removesuffix("*").strip()
        for entry in CLAUDE["permissions"][decision]
        if entry.startswith("Bash(") and entry not in CLAUDE_ONLY
    }


def codex_commands(decision):
    rules = re.findall(r'^prefix_rule\(pattern=(\[.*\]), decision="(\w+)"\)$', RULES.read_text(), re.M)
    return {" ".join(json.loads(pattern)) for pattern, found in rules if found == decision}


def codex_domains(domains):
    """The same websites in Codex's shorter form: "**.example.com" is a domain and its subdomains."""
    shorter = set()
    for domain in domains:
        if domain.startswith("*."):
            shorter.add(f"*{domain}" if domain[2:] in domains else domain)
        elif f"*.{domain}" not in domains and f"*.{domain.partition('.')[2]}" not in domains:
            shorter.add(domain)
    return shorter


class CodexMatchesClaudeTest(unittest.TestCase):
    def test_allows_the_same_commands(self):
        self.assertEqual(codex_commands("allow"), claude_commands("allow"))

    def test_asks_about_the_same_commands(self):
        self.assertEqual(codex_commands("prompt"), claude_commands("ask") | CODEX_ONLY)

    def test_hides_the_same_files(self):
        for tool in ("Read", "Edit"):
            paths = re.findall(rf"^{tool}\((.*)\)$", "\n".join(CLAUDE["permissions"]["deny"]), re.M)
            hidden = [path for path in paths if f"**/{path}" not in paths]
            with self.subTest(tool=tool):
                self.assertEqual(PROFILE["filesystem"][":workspace_roots"], dict.fromkeys(hidden, "deny"))

    def test_reaches_the_same_network(self):
        network = CLAUDE["sandbox"]["network"]
        self.assertEqual(PROFILE["network"]["domains"], dict.fromkeys(codex_domains(network["allowedDomains"]), "allow"))
        self.assertEqual(PROFILE["network"].get("unix_sockets", {}), dict.fromkeys(network["allowUnixSockets"], "allow"))

    def test_signs_no_commits(self):
        git = {name: value for name, value in CLAUDE["env"].items() if name.startswith("GIT_CONFIG_")}
        self.assertEqual(CODEX["shell_environment_policy"]["set"], git)


@unittest.skipUnless(shutil.which("codex"), "codex is not installed")
class CodexDecisionTest(unittest.TestCase):
    def decision(self, command):
        check = ["codex", "execpolicy", "check", "--rules", str(RULES), "--", *command.split()]
        return json.loads(subprocess.run(check, capture_output=True, text=True, check=True).stdout).get("decision")

    def test_decisions(self):
        for command, expected in {
            "npm run lint": "allow",
            "git diff HEAD": "allow",
            "git push --force origin main": "prompt",
            "git push --force-with-lease origin main": "prompt",
            "docker ps": "prompt",
            "rm -rf build": "prompt",
            "git commit -m example": None,
            "git reset --hard": None,
            "bash -c anything": None,
        }.items():
            with self.subTest(command=command):
                self.assertEqual(self.decision(command), expected)


if __name__ == "__main__":
    unittest.main()
