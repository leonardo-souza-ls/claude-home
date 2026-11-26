#!/usr/bin/env python3
"""PreToolUse guard: block em dashes (U+2014) in outbound text (PRs, commits, Jira, Confluence).
Leonardo's rule: no em dashes, ever. ls-eng templates do not know it."""
import json, re, shlex, sys

EM = "—"
MSG = "Blocked: em dash (U+2014) in outbound text. Replace each with a comma, colon or period, then retry."

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
tool = data.get("tool_name", "")
inp = data.get("tool_input", {}) or {}

def block():
    print(MSG, file=sys.stderr)
    sys.exit(2)

if tool.startswith("mcp__"):
    if EM in json.dumps(inp, ensure_ascii=False):
        block()
    sys.exit(0)

if tool != "Bash":
    sys.exit(0)
cmd = inp.get("command", "")
outbound = re.compile(r"\bgh\s+(pr\s+(create|edit|comment|review)|issue\s+(create|edit|comment)|api)\b|\bgit\s+commit\b|jira_ticket\.py|\borca\s+(linear|bot\s+reply)\b")
for part in re.split(r"&&|\|\||;|\n", cmd):
    if not outbound.search(part):
        continue
    if EM in part:
        block()
    try:
        toks = shlex.split(part)
    except ValueError:
        continue
    for i, t in enumerate(toks):
        path = None
        if t in ("--body-file", "-F", "--file", "--text-file", "--comment-file") and i + 1 < len(toks):
            path = toks[i + 1]
        elif t.startswith(("--body-file=", "--file=", "--text-file=")):
            path = t.split("=", 1)[1]
        if path and path != "-":
            try:
                if EM in open(path, encoding="utf-8", errors="ignore").read():
                    block()
            except OSError:
                pass
sys.exit(0)
