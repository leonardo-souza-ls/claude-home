#!/usr/bin/env python3
"""PreToolUse(Bash) guard: block merge and push forms that are never allowed."""
import glob, json, os, re, subprocess, sys

try:
    data = json.load(sys.stdin)
    cmd = data.get("tool_input", {}).get("command", "")
    cwd = data.get("cwd") or os.getcwd()
except Exception:
    sys.exit(0)


def long_headers(path):
    """Commit headers over 72 chars on this branch, only in repos that use commitlint (CI lints every PR commit)."""
    try:
        top = subprocess.run(["git", "-C", path, "rev-parse", "--show-toplevel"], capture_output=True, text=True, timeout=5).stdout.strip()
        if not top or not glob.glob(os.path.join(top, "commitlint.config.*")) + glob.glob(os.path.join(top, ".commitlintrc*")):
            return []
        out = subprocess.run(["git", "-C", top, "log", "--format=%h %s", "origin/master..HEAD"], capture_output=True, text=True, timeout=5).stdout
        return [l for l in out.splitlines() if len(l.split(" ", 1)[-1]) > 72]
    except Exception:
        return []

# Credential check reads the raw command. The other checks ignore quoted text,
# so a worker spec or commit message that only quotes a rule is not blocked.
if re.search(r"\b(git|gh)\b", cmd) and re.search(r"https?://[^/\s@'\"]+@", cmd):
    print("Blocked: credential inside a git URL. Clone with 'gh repo clone <owner>/<repo>' and use plain https remotes; gh supplies the login.", file=sys.stderr)
    sys.exit(2)
bare = re.sub(r"\"(?:\\.|[^\"\\])*\"|'[^']*'", '""', cmd)
for part in re.split(r"&&|\|\||;|\n", bare):
    if re.search(r"\bgh\s+pr\s+merge\b", part) and re.search(r"\s--rebase\b|\s-r\b", part):
        print("Blocked: never use 'Rebase and merge'. Pick --merge or --squash from the repo's history (skill: ship-pr).", file=sys.stderr)
        sys.exit(2)
    if re.search(r"\bgit\s+push\b", part) and re.search(r"\s(--force|-f)(\s|$)", part):
        print("Blocked: never 'git push --force'. Use --force-with-lease; if rejected, stop and investigate.", file=sys.stderr)
        sys.exit(2)
    if re.search(r"\bgit\s+push\b", part):
        bad = long_headers(cwd)
        if bad:
            print("Blocked: commit header over 72 chars, CI commitlint will fail. Reword before push:\n" + "\n".join(bad), file=sys.stderr)
            sys.exit(2)
sys.exit(0)
