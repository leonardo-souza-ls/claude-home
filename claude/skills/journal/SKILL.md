---
name: journal
description: Write today's end-of-day journal note into the Obsidian vault from Claude session transcripts and the evidence log
allowed-tools: Bash, Read, Write, Edit, Glob, Grep, Task, mcp__atlassian__get_my_recent_confluence_pages, mcp__atlassian__search_pages_by_user_involvement
---

# Journal

Create an end-of-day journal note in the Obsidian vault. Mine today's Claude session transcripts (one subagent per session, compressed output), pull today's evidence-log entries, and compose a single human-readable daily note. Personal skill — paths are Leonardo's.

**Paths (fixed):**

| What | Path |
|---|---|
| Vault journal folder | `~/Projetos/Lawnstarter/home/vault/Journal/` |
| Evidence log | `~/Projetos/Lawnstarter/home/vault/Evidences/evidence-log.md` |
| Day log (optional, may not exist) | `~/Projetos/Lawnstarter/home/vault/Journal/day-log/{date}.md` |
| Transcripts | `~/.claude/projects/*/*.jsonl` |
| Follow-ups note | `~/Projetos/Lawnstarter/home/vault/Quick Notes/Follow Ups.md` |

## Step 1 — Resolve the date

- No argument: use today (local time).
- `$ARGUMENTS` present (e.g. `2026-08-27` or `yesterday`): resolve to `YYYY-MM-DD` via `date -d "$ARGUMENTS" +%F`.

Set `DATE` (YYYY-MM-DD) and `NEXT` (the day after, for the find window).

## Step 2 — Find the day's sessions

```bash
find ~/.claude/projects/ -name '*.jsonl' -not -path '*/subagents/*' \
  -newermt {DATE} ! -newermt {NEXT} -printf '%s %p\n' | sort -rn
```

Rules:
- Skip `subagents/` transcripts — their work is visible in the parent session.
- Skip files smaller than ~20KB — they are usually aborted or trivial sessions. Note the count skipped.
- If more than 10 files remain, keep the 10 largest and list the rest by project name only.
- If zero files: say so and continue — the journal can still be built from the evidence log and day log. If those are empty too, stop and tell the user there is nothing to journal for {DATE}.

## Step 3 — Summarize each session (fan-out)

Spawn one subagent per session file, all in a single message so they run in parallel. Never read raw JSONL into the main context — files are 100KB-1MB+.

Each subagent prompt:

> Read the Claude Code session transcript at {FILE} (JSONL). Extract only user messages with this command, then summarize:
>
> ```bash
> python3 -c "
> import json
> for line in open('{FILE}'):
>     try:
>         obj = json.loads(line)
>         if obj.get('type') == 'user':
>             content = obj.get('message', {}).get('content', '')
>             if isinstance(content, list):
>                 for c in content:
>                     if isinstance(c, dict) and c.get('type') == 'text' and c['text'].strip():
>                         print('---')
>                         print(c['text'][:400])
>             elif isinstance(content, str) and content.strip():
>                 print('---')
>                 print(content[:400])
>     except (json.JSONDecodeError, ValueError):
>         pass
> " | head -120
> ```
>
> Return AT MOST 12 lines, terse:
> - **Project**: from the directory name (e.g. `brain`, `sales-platform`)
> - **Goal**: what the session was for, one line
> - **Outcome**: shipped / merged / investigated / blocked / abandoned — with the concrete artifact (PR number, ticket, doc path) if one appears
> - **Notable**: decisions made, bugs found, anything evidence-worthy (pillar-relevant), or "none"
>
> Do not paste transcript excerpts. Do not editorialize.

## Step 4 — Pull the day's logs

- **Evidence log**: `grep -A 20 "^## {DATE}" {evidence log path}` — collect every entry dated {DATE}. Missing file or no match: fine, note "no evidence entries".
- **Day log**: read `~/Projetos/Lawnstarter/home/vault/Journal/day-log/{DATE}.md` if it exists. This file may not exist yet (live-append rule not set up); silently skip when absent.

## Step 4.5 — External signals (soft sources — never block the journal)

Both sources here are best-effort. Any failure (proxy down, MCP unavailable, auth error): note "Slack/Confluence not checked" in one line at the bottom of the note and move on. Never diagnose, never retry more than once, never stop the journal for these.

**Slack — my messages today:**

Use the Anthropic Slack connector, NOT `scripts/slack/slack_api.py search`. Message search (`search.messages`) requires a user token; both the local `SLACK_BOT_TOKEN` and the Teleport Slack proxy carry bot tokens, so `slack_api.py search` always fails with `not_allowed_token_type` (verified 2026-09-01). The connector is OAuth'd as Leonardo and its own tool description states his user_id.

Load via ToolSearch, then call:

```
mcp__claude_ai_Slack__slack_search_public_and_private
  query: "from:<@{my_user_id_from_tool_description}> after:{DATE-1} before:{NEXT}"
  sort: timestamp, sort_dir: asc, limit: 20, include_context: false, response_format: concise
```

Do not use any local xoxp/user token (e.g. `SLACK_MCP_XOXP_TOKEN`) — connector first; xoxp only if the connector is gone from the session. `slack_api.py` stays fine for non-search calls (post, read channel).

Keep only messages actually dated {DATE}. Skip noise: staging-queue chatter, one-word replies, emoji-only. Worth the journal: announcements, unblocks, substantive thread answers, write-ups shared, decisions communicated. These often witness Pillar 5 — route them to "What happened" and, when strong, "Evidence candidates".

**Confluence — pages I touched today:**

Try `mcp__atlassian__get_my_recent_confluence_pages` first. If it errors ("Cannot read properties of undefined") or returns empty/`people/undefined` shapes, the MCP was spawned without `ATLASSIAN_EMAIL` (stale shell env) — do NOT use `search_pages_by_user_involvement` with a username (Atlassian Cloud has no usernames; always "User not found"). Fallback (verified 2026-09-01): run `bash scripts/ensure-atlassian-proxy.sh` from the brain repo, then CQL with the email injected inline:

```bash
cd /home/leonardo/Projetos/Lawnstarter/brain && export ATLASSIAN_EMAIL=leonardo.souza@lawnstarter.com && python3 - <<'EOF'
import sys, urllib.parse
sys.path.insert(0, 'scripts/confluence')
import confluence_api as c
h, base = c._auth()
cql = 'contributor = currentUser() and lastmodified >= "{DATE}" and lastmodified < "{NEXT}" and type = page'
url = f"{base}/wiki/rest/api/search?cql={urllib.parse.quote(cql)}&limit=15"
r = c._get(url, h)
for item in r.get("results", []):
    ct = item.get("content") or {}
    print(ct.get("id"), "|", item.get("title") or ct.get("title"), "|", item.get("lastModified", ""))
EOF
```

Keep pages created or updated on {DATE} by me. Each becomes a bullet: page title + link, what changed (created / edited), one line on why. Docs authored are evidence-grade (ADR, tech design, spike): flag those under "Evidence candidates".

## Step 5 — Compose the note

Target: `{vault}/Journal/{DATE}.md`.

**If the note already exists**: read it first. Preserve the `## Personal notes` section verbatim, regenerate everything else, and say the note was updated, not created.

Template:

```markdown
---
tags:
  - Journal
  - Daily
date: {DATE}
generated: true
---

## TLDR

{2-3 plain sentences: what kind of day it was, the one thing that mattered most.}

## What happened

### {Project}
- {goal → outcome, one bullet per session or thread of work}

## Shipped / verified

- [w] {only things that reached done: merged PRs, released tickets, verified-live checks. "Nothing shipped today" if empty.}

## Blocked / open

- [!] {things left hanging and what unblocks them. Omit section if empty.}

## Evidence candidates

- [*] {items worth promoting to the evidence log or vault Evidences, with pillar number. If an item is already in the evidence log, link it instead of repeating it. "None" if empty.}

## Follow-ups

- [ ] {concrete next actions surfaced today; use `- [<] YYYY-MM-DD ...` for date-bound ones}

## Personal notes

{Left for hand-writing: mood, energy, anything human. Never overwrite this section on regeneration.}
```

Writing rules:
- Checkbox vocabulary is the AnuPpuccin custom set, defined in the vault at `Foundation/Checkbox Legend.md`: `[w]` win/shipped, `[!]` blocker, `[*]` evidence candidate, `[ ]` action, `[<]` dated action, `[?]` open question. Use only these.
- Plain language, past tense, first person. This is a diary, not a report.
- Every claim traceable to a session summary, evidence entry, day log line, Slack message, or Confluence page. No invented detail.
- Keep it under ~60 lines. A journal nobody rereads is a journal too long.

## Step 6 — Close out

1. Write the note and print its path.
2. If any **Follow-ups** look multi-day, suggest (do not auto-apply) adding them to `Quick Notes/Follow Ups.md`.
3. If any **Evidence candidate** is not yet in the evidence log, flag it: "worth an evidence-log entry — want me to append it?"
4. Run `~/Projetos/Lawnstarter/home/brief/bin/render-journal` so the Morning Brief page shows the new note.

## Error handling

| Situation | Action |
|---|---|
| Vault Journal folder missing | `mkdir -p` it and continue |
| Zero sessions, empty logs | Stop: "nothing to journal for {DATE}" |
| A subagent fails on one file | Note the gap, continue with the rest |
| Slack connector missing / Atlassian MCP + CQL fallback both fail | Skip that source, one-line note in the journal, continue |
| Date argument unparseable | Ask for `YYYY-MM-DD` |

## Examples

```
/journal              → today's note
/journal yesterday    → backfill yesterday
/journal 2026-08-25   → backfill a specific day
```
