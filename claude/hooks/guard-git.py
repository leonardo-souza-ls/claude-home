#!/usr/bin/env python3
"""PreToolUse(Bash) guard: block merge and push forms that are never allowed."""
import json, re, sys

try:
    cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "")
except Exception:
    sys.exit(0)

for part in re.split(r"&&|\|\||;|\n", cmd):
    if re.search(r"\bgh\s+pr\s+merge\b", part) and re.search(r"\s--rebase\b|\s-r\b", part):
        print("Blocked: never use 'Rebase and merge'. Pick --merge or --squash from the repo's history (skill: ship-pr).", file=sys.stderr)
        sys.exit(2)
    if re.search(r"\bgit\s+push\b", part) and re.search(r"\s(--force|-f)(\s|$)", part):
        print("Blocked: never 'git push --force'. Use --force-with-lease; if rejected, stop and investigate.", file=sys.stderr)
        sys.exit(2)
sys.exit(0)
