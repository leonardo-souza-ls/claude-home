---
name: ai-share
description: Capture an AI tip into the vault's Ideas to Share note; post mode ships a stored idea to #team-lavender
disable-model-invocation: true
allowed-tools: Read, Edit, Write, Bash, WebSearch, WebFetch, mcp__claude_ai_Slack__slack_read_channel, mcp__claude_ai_Slack__slack_send_message, mcp__claude_ai_Slack__slack_search_channels
---

# ai-share

Capture AI tips, tools, and workflow ideas into the Obsidian vault so they queue up instead of flooding the team in one day. Posting to Slack is a separate, explicit mode. Default is **capture** — nothing leaves the machine.

**Paths:**

| What | Path |
|---|---|
| Ideas note | `~/Projetos/Lawnstarter/home/vault/Share Ideas/Ideas to Share.md` |
| Entry template | `~/Projetos/Lawnstarter/home/vault/Templates/Idea to Share Entry.md` |

## Channels (post mode only)

| Channel | ID | Role |
|---|---|---|
| #team-lavender | `C08F7U4Q0EQ` | Destination |
| #ai-evangelists | `C0BCPFHSRUH` | Candidate source |
| #claude-eng-test-group | `C0B1PP1MB6H` | Candidate source |

## Mode detection

- `$ARGUMENTS` starts with `post` → **Post mode** (share a stored idea).
- `$ARGUMENTS` has a topic (e.g. "caveman + herdr") → **Capture** that topic.
- `$ARGUMENTS` empty → **Hunt**, then capture the pick.

## Hunt (no topic given)

Priority order:

1. **Current session** — anything notable the user just did, set up, or discussed (new tool, workflow, config, skill).
2. **Source channels** (only if Slack MCP is available; skip silently otherwise) — read last ~2 weeks of #ai-evangelists and #claude-eng-test-group (`slack_read_channel`, concise format). Collect share-worthy nuggets: tools, workflows, prompts, practices, findings.
3. **Dedupe** — read the Ideas note first: drop candidates already captured there (any status).

Present the top 2-3 candidates as a short list (one line each). User picks one. Nothing share-worthy: say so and ask for a topic — never force a weak tip.

## Capture (default)

1. Read the entry template fresh (user edits it; its fields and checkbox glyphs win over anything remembered).
2. Fill it: idea in 1-2 plain sentences, audience, why share, source with link. **Links real only** — take them from the session or channel message; if missing, WebSearch the official URL and verify it resolves (WebFetch). No trustworthy link: write "no link yet" — never invent one.
3. Status starts at `- [ ] not shared yet` (keep the template's full status ladder lines).
4. Insert the entry into the Ideas note, **newest first** (directly under the frontmatter), keeping the template's closing `---` divider.
5. Confirm with the entry title and a count: "{N} ideas queued, {M} not shared yet."

No Slack call happens in capture mode. Slack MCP down changes nothing here.

## Post mode (`/ai-share post [name]`)

1. Read the Ideas note. List entries still at `[ ] not shared yet` (title + one-liner). With `[name]` given, match it; otherwise user picks.
2. Draft from the stored entry, format (English, Slack markdown):

```
🤖 *.:: AI tip of the day ::.*
<one plain sentence combining TLDR + ELI5: what it is + why it matters, no jargon>
<2-4 short lines: what it does, how to try it, concrete example or command>
Links: <name> (<url>) · <name> (<url>)
```

Rules: extreme concision, plain language for a non-engineer audience, one tip per post, links mandatory and verified.

3. Show the draft. Ask: **post / edit / cancel**. Loop on edit. Never auto-post.
4. On `post` → `slack_send_message` to #team-lavender, confirm with the message link.
5. **Update the vault entry**: flip status to `- [x] shared: {message link}` (replace the `[ ]` line). Remind: when someone adopts it, flip to `[w]` and log Pillar 5 evidence.

## Error handling

- Ideas note missing → create it with the known frontmatter (tags AI/FollowUp + Objective line), then capture.
- Template missing → mirror the newest existing entry's shape; never invent a new format.
- Post mode with zero unshared ideas → say the queue is empty, offer capture instead.
- Slack MCP unavailable in post mode → output the draft as copy-paste text and leave status untouched (flip it only after the user confirms they posted manually).
- Send fails after approval → report the error verbatim, retry once, then fall back to copy-paste text, status untouched.
