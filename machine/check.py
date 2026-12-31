#!/usr/bin/env python3
"""Start each coding agent and report whether it sees its shared setup.

Changes no settings and needs no API key. Claude and OpenCode talk to a stand-in for
the model server on this machine, so nothing is sent to a real one.
"""
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()
GUIDANCE = (ROOT / "guidance/personal.md").read_text().strip()
CLAUDE = json.loads((ROOT / "machine/home/.claude/settings.json").read_text())
CODEX_CONFIG = (ROOT / "machine/home/.codex/config.toml").read_text()
TOOLS = {"claude": "Claude", "codex": "Codex", "opencode": "OpenCode", "pi": "pi", "wt": "worktrunk"}

failures = 0


def report(passed, name, problem=""):
    global failures
    failures += not passed
    print(f"ok    {name}" if passed else f"FAIL  {name}" + (f": {problem}" if problem else ""), flush=True)


def run(command, env=None, cwd=None):
    """Return the exit code, output and errors. A program that is missing or hangs counts as a failure."""
    try:
        done = subprocess.run(
            command, env={**os.environ, **(env or {})}, cwd=cwd, timeout=90, stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, encoding="utf-8", errors="replace",
        )
        return done.returncode, done.stdout, done.stderr
    except (OSError, subprocess.TimeoutExpired) as error:
        return 1, "", str(error)


def last_line(*texts):
    return next((text.strip().splitlines()[-1] for text in texts if text.strip()), "it said nothing")


def strings(value):
    """Every piece of text in a JSON value."""
    if isinstance(value, str):
        yield value
    elif isinstance(value, (dict, list)):
        for item in value.values() if isinstance(value, dict) else value:
            yield from strings(item)


def has_guidance(messages):
    return any(GUIDANCE in text for text in strings(messages))


class ModelServer(ThreadingHTTPServer):
    """Keeps what an agent sends. It asks Claude to run `git status` once and answers everything else with an error."""

    def __init__(self):
        super().__init__(("127.0.0.1", 0), ModelHandler)
        self.requests = []
        self.url = f"http://127.0.0.1:{self.server_port}"
        threading.Thread(target=self.serve_forever, daemon=True).start()


class ModelHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers.get("content-length", 0))) or "{}")
        self.server.requests.append(body)
        tools = [tool.get("name") for tool in body.get("tools", [])]
        if self.path.startswith("/v1/messages") and "Bash" in tools and not list(tool_results([body])):
            self.answer(200, "text/event-stream", "".join(
                f"event: {event['type']}\ndata: {json.dumps(event)}\n\n" for event in run_git_status(body["model"])
            ))
        else:
            self.answer(400, "application/json", '{"error": {"type": "invalid_request_error", "message": "end of check"}}')

    def answer(self, status, kind, text):
        self.send_response(status)
        self.send_header("content-type", kind)
        self.send_header("content-length", str(len(text)))
        self.end_headers()
        self.wfile.write(text.encode())

    def log_message(self, *_):
        pass


def run_git_status(model):
    usage = {"input_tokens": 1, "output_tokens": 1}
    message = {"id": "msg_check", "type": "message", "role": "assistant", "model": model, "content": [], "usage": usage}
    call = {"type": "tool_use", "id": "toolu_check", "name": "Bash", "input": {}}
    command = json.dumps({"command": "git status", "description": "Show the status"})
    return [
        {"type": "message_start", "message": message},
        {"type": "content_block_start", "index": 0, "content_block": call},
        {"type": "content_block_delta", "index": 0, "delta": {"type": "input_json_delta", "partial_json": command}},
        {"type": "content_block_stop", "index": 0},
        {"type": "message_delta", "delta": {"stop_reason": "tool_use"}, "usage": usage},
        {"type": "message_stop"},
    ]


def tool_results(requests):
    for request in requests:
        for message in request.get("messages", []):
            for block in message["content"] if isinstance(message["content"], list) else []:
                if block.get("type") == "tool_result":
                    yield " ".join(strings(block.get("content", "")))


def shell_path():
    """The folders a new terminal looks for programs in, without the ones mise added for this task."""
    env = {name: value for name, value in os.environ.items() if not name.startswith(("MISE_", "__MISE_"))}
    env["PATH"] = os.pathsep.join(p for p in env["PATH"].split(os.pathsep) if "/mise/installs/" not in p)
    command = ["env", "-i", *(f"{name}={value}" for name, value in env.items()), env.get("SHELL", "/bin/sh"), "-lic", "env"]
    found = re.findall(r"^PATH=(.*)$", run(command)[1], re.M)
    return found[-1] if found else env["PATH"]


def check_tools():
    path = shell_path()
    for tool, name in TOOLS.items():
        ours, found = shutil.which(tool), shutil.which(tool, path=path)
        code, out, err = run([tool, "--version"])
        if code:
            report(False, f"{name} starts", last_line(err, out))
        elif not found:
            report(False, f"{name} starts", "a new terminal doesn't find it, so check that your shell activates mise")
        elif "/mise/shims/" not in found and os.path.realpath(found) != os.path.realpath(ours):
            report(False, f"{name} starts", f"a new terminal uses {found} instead of mise's copy")
        else:
            report(True, f"{name} starts ({re.search(r'[0-9][0-9.]*[0-9]', out + err).group()})")


def check_claude(folder):
    server = ModelServer()
    log = folder / "claude.log"
    env = {"ANTHROPIC_BASE_URL": server.url, "ANTHROPIC_API_KEY": "not-a-key", "LC_ALL": "C"}
    code, out, err = run(
        ["claude", "-p", "hi", "--output-format", "stream-json", "--verbose", "--no-session-persistence",
         "--debug-file", str(log), "--settings", json.dumps({"env": env})],
        env=env, cwd=folder / "project",
    )
    events = [json.loads(line) for line in out.splitlines() if line.startswith("{")]
    start = next((event for event in events if event.get("subtype") == "init"), None)
    if not start:
        report(False, "Claude opens a session", last_line(err, out))
        return

    report(has_guidance(server.requests), "Claude sees the shared guidance")

    loaded = {plugin.get("source") for plugin in start["plugins"]}
    wanted = [plugin for plugin, on in CLAUDE["enabledPlugins"].items() if on]
    missing = [plugin for plugin in wanted if plugin not in loaded]
    report(not missing, f"Claude has its plugins ({', '.join(plugin.split('@')[0] for plugin in wanted)})",
           f"missing {', '.join(missing)}")

    model, mode = start["model"], start["permissionMode"]
    report(model.startswith("claude-opus-"), f"Claude uses the latest Opus ({model})")
    report(mode == CLAUDE["permissions"]["defaultMode"], f"Claude is in {mode} mode",
           f"it should be {CLAUDE['permissions']['defaultMode']}")

    text = log.read_text(errors="replace") if log.exists() else ""
    for kind, meaning in (("allow", "may run"), ("ask", "must ask about"), ("deny", "can't open")):
        found = re.search(rf"Adding \d+ {kind} rule\(s\) to destination 'userSettings': (\[.*\])$", text, re.M)
        rules = set(json.loads(found.group(1))) if found else set()
        wrong = sorted(rules ^ set(CLAUDE["permissions"][kind]))
        report(not wrong, f"Claude has the shared list of what it {meaning}", f"differs on {', '.join(wrong[:3])}")
    notes = re.findall(r"\[permissions\] (Permission .*)$", text, re.M)
    broken = [note for note in notes if "It already matches" not in note]
    report(not broken, "Claude understands every permission rule", " ".join(broken))

    results = list(tool_results(server.requests))
    report(any("No commits yet" in result for result in results), "Claude runs a command in its sandbox",
           last_line(*results))


def check_codex(folder):
    project = folder / "project"
    code, out, err = run(["codex", "debug", "prompt-input", "hi"], cwd=project)
    if code:
        report(False, "Codex opens a session", last_line(err, out))
        return
    messages = json.loads(out)
    report(has_guidance(messages), "Codex sees the shared guidance")
    print("--    Codex has no shared plugins to check")

    hidden = re.findall(r'^"(.+)" = "deny"$', CODEX_CONFIG, re.M)
    blocked = re.findall(r'<entry access="deny"[^>]*><glob>(.*?)</glob>', " ".join(strings(messages)))
    report(all(any(glob.endswith(f"/{path}") for glob in blocked) for path in hidden),
           "Codex uses the shared `agent` permissions",
           "check default_permissions in ~/.codex/config.toml")

    folder_of_rules = Path(os.environ.get("CODEX_HOME", HOME / ".codex")) / "rules"
    files = sorted(folder_of_rules.glob("*.rules"))
    wrong = []
    for command, expected in {"git diff HEAD": "allow", "npm run lint": "allow", "docker ps": "prompt",
                              "git push --force": "prompt", "rm -rf build": "prompt"}.items():
        options = [option for file in files for option in ("--rules", str(file))]
        code, out, err = run(["codex", "execpolicy", "check", *options, "--", *command.split()])
        if code or json.loads(out).get("decision") != expected:
            wrong.append(command)
    report(not wrong, "Codex has the shared list of what runs and what must ask", f"wrong for {', '.join(wrong)}")
    report("claude.rules" not in [file.name for file in files], "Codex has no old rules file",
           f"delete {folder_of_rules / 'claude.rules'}")

    code, out, err = run(["codex", "sandbox", "--", "sh", "-c", "echo started; cat .env"], cwd=project)
    report("started" in out, "Codex runs a command in its sandbox", last_line(err, out))
    report("started" in out and "fake-secret" not in out, "Codex can't open .env")


def check_opencode(folder):
    server = ModelServer()
    provider = {"npm": "@ai-sdk/openai-compatible", "options": {"baseURL": f"{server.url}/v1", "apiKey": "not-a-key"},
                "models": {"check": {}}}
    code, out, err = run(
        ["opencode", "run", "--standalone", "-m", "check/check", "hi"], cwd=folder / "project",
        env={"OPENCODE_CONFIG_CONTENT": json.dumps({"provider": {"check": provider}}),
             "XDG_DATA_HOME": str(folder / "data"), "XDG_STATE_HOME": str(folder / "state")},
    )
    report(has_guidance(server.requests), "OpenCode sees the shared guidance",
           "" if server.requests else last_line(err, out))
    print("--    OpenCode has no shared plugins, settings or permissions to check")


def main():
    for name in ("NO_PROXY", "no_proxy"):
        os.environ[name] = ",".join(filter(None, [os.environ.get(name), "127.0.0.1"]))
    with tempfile.TemporaryDirectory() as folder:
        folder = Path(folder).resolve()
        (folder / "project").mkdir()
        run(["git", "init", "-q"], cwd=folder / "project")
        (folder / "project/.env").write_text("fake-secret\n")
        check_tools()
        check_claude(folder)
        check_codex(folder)
        check_opencode(folder)
    print(f"\n{failures} of the checks failed." if failures else "\nEverything is in place.")
    raise SystemExit(bool(failures))


if __name__ == "__main__":
    main()
