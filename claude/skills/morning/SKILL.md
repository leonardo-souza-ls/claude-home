---
name: morning
description: Start-of-day triage for Leonardo: fan out parallel agents over Jira, GitHub PRs, and Slack, read the Obsidian vault (follow-ups, yesterday's journal, ideas queue), then synthesize what needs attention today and what to focus on, closing with a cowsay-style TLDR of the day. Use when the user asks "what needs my attention", "what should I work on today", "morning", "morning triage", or at the start of a workday.
---

# Morning

## What this does

Spawns 3 parallel background agents (Jira, GitHub, Slack), waits for all three reports, then synthesizes a single prioritized briefing: critical path, blocked-on-me, blocked-on-others (nudges), housekeeping, not-urgent, and closes with a cowsay-style TLDR bubble summing up the day. Read-only: never sends Slack messages, never merges, never transitions tickets. Offer follow-up actions at the end; execute only on explicit ask.

## Constants (verified 2026-09-17: re-verify if a lookup fails)

- User: Leonardo Souza, leonardo.souza@lawnstarter.com, GitHub `leonardo-souza-ls`, Slack ID `U08JYG5RJUS`
- Org: `lawnstarter`. Repos to sweep: api.lawnstarter.com, signup-api, customer-platforms, sales-platform, admin.lawnstarter.com, ls-react-common, brain, lwns.co
- Slack channels: #api-staging `C09MNNK3737`, #customer-platform-staging `C0B343MM3TK`, #pe-release-checklist-notify `C019AJHBFV4`, #pe-releases-notify `C019AJJCHUN`, #delivery-service-pr-review-notify `C0BCR1K7FAM` (Lavender PR review asks live here; `#team-lavender-pr-review-notify` does NOT exist)
- Jira: PE project. Brain repo at `~/Projetos/Lawnstarter/brain`.
- Obsidian vault: `~/Projetos/Lawnstarter/home/vault` (checkbox glyphs per `Foundation/Checkbox Legend.md`: `[<]` dated action, `[ ]` open action, `[/]` in progress, `[!]` blocker, `[w]` done/win).

## Date handling

Compute from today's date in context. Lookback = through the previous business day; on Monday look back through Friday. Pass concrete dates into every agent prompt: agents have no date context of their own.

## Step 1: spawn all 3 agents in ONE message (parallel, background)

### Agent A: jira-scan

Prompt template (fill dates):

> Gather a work triage for Leonardo Souza in LawnStarter Jira (PE project). Today is {DATE}.
>
> TOOLING (learned 2026-08-10): `mcp__atlassian__*` server may be broken ("Cannot read properties of undefined (reading 'map')"). `mcp__claude_ai_Atlassian__searchJiraIssuesUsingJql` works but silently truncates results (~5 rows, no cursor). PREFERRED PATH: brain's REST layer at `~/Projetos/Lawnstarter/brain/scripts/jira/jira_ticket.py`: drive it with small throwaway python helpers in the scratchpad for JQL search and comment reads. Try MCP first; fall back without burning time.
>
> Gather:
> 1. Open assigned tickets: JQL `assignee = currentUser() AND resolution IS EMPTY`. CRITICAL: in the PE workflow, Released and Closed tickets land with resolution=None: check status and EXCLUDE Released/Closed from "in-flight". Report key | type | status | priority | updated | one-line summary.
> 2. Current sprint issues assigned to him.
> 3. Comments/mentions in last {N} days directed at him without his reply (check his in-flight tickets' comments; JQL `comment ~ "leonardo.souza" AND updated >= -5d`).
> 4. Tickets gated by open "Bug/Story Test Strategy" subtasks (subtask status New/In Progress blocks all forward transitions on the parent). Note assignee: only flag if it's his to fill.
> 5. Stuck: In Review/In QA/Ready-for-* not updated >2 days.
> 6. Unowned dependencies inside his epics (New/Ready for Dev, no assignee) and loose ends (work listed in epic updates with no child ticket).
>
> Return compact structured report: (a) in-flight table, (b) needs-action-today with reasons, (c) gated by Test Strategy, (d) stuck/unowned. Distinguish "waiting on him" vs "his ask waiting on others". Raw data, no prose padding. Read-only: no transitions, no comments.

### Agent B: github-scan

Prompt template:

> GitHub triage for `leonardo-souza-ls`, org lawnstarter. Today is {DATE}. Use `gh` CLI.
>
> 1. Open PRs authored: `gh search prs --author @me --state open`. For each: repo, number, title, draft?, reviewDecision, mergeStateStatus, behind-by, CI (`gh pr checks`), requested reviewers (zero requested reviewers = likely why it's stalled: flag it), unresolved threads, new comments since {YESTERDAY}.
> 2. Review requests of him: `gh search prs --review-requested @me --state open`.
> 3. Release trains per repo: `gh pr list --repo lawnstarter/{repo} --state open --base deployed --json number,title,createdAt,author,mergeStateStatus`. Flag any train that is his, CONFLICTING/DIRTY, or blocks his merges. Sweep repos: {REPO LIST}. For api.lawnstarter.com also report the **Staging queue** check state on his open PRs (`gh pr checks <n>` row named "Staging queue") and whether auto-merge is enabled (`gh pr view <n> --json autoMergeRequest`): since 2026-11-09 api merges only through `gh pr merge <n> --auto --merge`, never the Merge button.
>
> Classify: (a) ready to merge (approved + green + staging free; note merge method: signup-api = merge commit only, brain/sales-platform = squash, NEVER rebase-merge; api = `gh pr merge <n> --auto --merge` only (Staging queue decides the turn); BEHIND + approved = `gh pr update-branch`, never rebase: force-push dismisses approvals), (b) blocked on Leonardo (changes requested / failing or CANCELLED checks / conflicts / unanswered comments), (c) blocked on others (awaiting review: note reviewer-request gaps), (d) review requested of him.
>
> Compact tables with URLs. Read-only: no merges, no branch updates.

### Agent C: slack-scan

Prompt template:

> Slack triage for Leonardo Souza (`U08JYG5RJUS`). Today is {DATE}; look back through {LOOKBACK_START}. Load Slack MCP tools via ToolSearch (mcp__claude_ai_Slack__slack_search_public_and_private, slack_read_thread, slack_read_channel). READ-ONLY: never send anything.
>
> 1. Messages mentioning him or DMs to him since {LOOKBACK_START}: direct asks, questions, review requests. For each thread, verify whether he already replied: surface ONLY unanswered items. Also surface promises HE made that look unfulfilled (e.g. "vou mandar uma PR").
> 2. Staging queues: #api-staging (C09MNNK3737) is the cloudops-agent **Staging queue** board since 2026-11-09 (CloudOps Bot post `Now: … · Line: …`; `/ls_queue` retired there): read Now + Line, is any of his PRs on staging or in line. #customer-platform-staging (C0B343MM3TK) still uses `/ls_queue`: current holder, is he holding or queued.
> 3. #pe-release-checklist-notify (C019AJHBFV4) + #pe-releases-notify (C019AJJCHUN): trains/QA-verification tied to his PRs. NEVER press verification buttons.
> 4. #delivery-service-pr-review-notify (C0BCR1K7FAM): his review asks with zero response.
>
> Report: (a) unanswered asks (channel, who, what, permalink, when), (b) staging/release items, (c) time-sensitive today, (d) already-resolved (so main agent doesn't re-raise). Portuguese messages stay in Portuguese.

## Step 1.5: read the vault (main session, while agents run)

Small local files — read directly, no agent. All read-only; missing files are normal, skip silently.

1. **Follow Ups** (`Quick Notes/Follow Ups.md`): surface `[<]` items dated today or overdue, and `[ ]` actions still open. Ignore entries fully done (`[x]`/`[w]`).
2. **Yesterday's journal** (`Journal/{YESTERDAY}.md`): mine "Blocked / open" (`[!]`) and "Follow-ups" for items still relevant today. If the note doesn't exist, add a housekeeping item: "yesterday has no journal — run /journal {YESTERDAY}".
3. **Ideas queue** (`Share Ideas/Ideas to Share.md`): count entries at `[ ] not shared yet`. If 1+, add a quick win: "idea queue has {N} — drip one with /ai-share post". Skip if one was already shared today.
4. **Latest weekly note** (`Evidences/Weekly/`, newest file): pending `[/]` verifications and `[!]` gaps — these are eval evidence waiting on him. On Friday (or if no weekly note exists for the current week), add a housekeeping item: "run /week-prep before updating the spreadsheet".

## Step 2: collect

Agents idle-notify when done; if a notification arrives without the report, SendMessage asking for the final report. Wait for ALL three before synthesizing. Never fabricate a pending agent's results.

## Step 3: synthesize

One briefing, this structure:

1. **Do first (critical path)**: release-train blockers, hard deadlines, explicit asks with dates.
2. **Ordered chains**: cross-reference Jira+GitHub: if his own comments/tickets impose deploy order between PRs, state it and hold later merges.
3. **Blocked on him**: PRs/threads needing his action, with the concrete command or reply needed.
4. **Housekeeping quick wins**: Test Strategy subtasks, closable tickets, stale asks to re-raise.
5. **Not urgent, note**: informational; include tooling breakage seen by agents.
6. **Suggested sequence** + offer to execute (nudges as drafts, update-branch, subtask walks). Execute nothing without explicit ask.

Vault folding rules:
- Due/overdue `[<]` follow-ups land in **Do first** (if dated today or a deadline) or **Blocked on him**; the rest go to housekeeping.
- Journal `[!]` blocked items merge with Jira/GitHub blocked items — same underlying thing appears once, vault wording plus the live link.
- Idea drip, missing journal, and /week-prep reminders are always **Housekeeping quick wins**, never critical path.
- Pending eval verifications (`[/]` in the weekly note) go to housekeeping with their dates; overdue ones get flagged.

Cross-check rules:
- Same ticket in multiple sources → merge into one item, don't repeat.
- Slack "already-resolved" list overrides Jira/GitHub staleness flags.
- A PR "ready to merge" is NOT ready if the Jira scan shows deploy-order constraints or an open train occupying staging (api: Staging queue board + auto-merge state; customer-platforms: git layer AND human /ls_queue holder; others: git layer).

## Step 4: close with the TLDR bubble

Last thing in the reply, after the briefing and the offer to execute. Nothing comes after it.

Summarize **the day**, not the skill run: the single most important thing plus the overall shape of the day (busy / light / one blocker / waiting on others). 1-2 short sentences, max ~45 words, plain language a non-engineer gets. Ticket keys and PR numbers are allowed; jargon is not.

Render it in the `/tldr` cowsay format (`~/.claude/commands/tldr.md` holds the canonical spec). Inline copy so this skill stands alone:

- Wrap the text to max 54 chars per line, word boundaries only.
- Bubble width = longest wrapped line. Pad every content line with spaces to that width so the right border lines up. Count characters, do not eyeball.
- Top rule: one space + `_` repeated (width + 2). Bottom rule: one space + `-` repeated (width + 2).
- One line of text: `< text >`. Two or more: `/ \` first, `| |` middle, `\ /` last.
- Then the tail (`\` indented 8, `\` indented 9) and the mascot art, copied byte for byte, never redrawn.
- No backticks inside the bubble: they break the frame.
- Keep the user's language (Portuguese in, Portuguese out).
- Put the whole block in a plain fenced code block.

Shape:

```
 _____________________
/ first wrapped line  \
| middle wrapped line |
\ last wrapped line   /
 ---------------------
        \
         \
     _-----_
    |       |
    |--(o)--|
   `---------´
    ( _´U`_ )
    /___A___\
     |  ~  |
   __'.___.'__
 ´   `  |° ´ Y `
```
