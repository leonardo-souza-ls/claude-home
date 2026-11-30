---
name: morning
description: Start-of-day triage for Leonardo: fan out parallel agents over Jira, GitHub PRs, Slack (read-only) and AI news, read the Obsidian vault and Orca bot items, then write the judgement JSON and rebuild the Morning Brief page (brief/data/data.json), ending with one chat line: the link plus the top 3 things. Use when the user asks "what needs my attention", "what should I work on today", "morning", "morning triage", or at the start of a workday.
---

# Morning

## What this does

Spawns 4 parallel background agents (Jira, GitHub, Slack, AI news), reads the vault and Auditor output, then writes the judgement JSON and runs the generator that fills the Morning Brief page (http://brief.localhost:8787, source `~/Projetos/Lawnstarter/home/brief/`). The chat answer is one short message. Read-only everywhere: never sends Slack, email or any outbound message, never merges, never transitions tickets, never posts.

## Constants (verified 2026-09-17: re-verify if a lookup fails)

- User: Leonardo Souza, leonardo.souza@lawnstarter.com, GitHub `leonardo-souza-ls`, Slack ID `U08JYG5RJUS`
- Org: `lawnstarter`. Repos to sweep: api.lawnstarter.com, signup-api, customer-platforms, sales-platform, admin.lawnstarter.com, ls-react-common, brain, lwns.co
- Slack channels: #api-staging `C09MNNK3737`, #customer-platform-staging `C0B343MM3TK`, #pe-release-checklist-notify `C019AJHBFV4`, #pe-releases-notify `C019AJJCHUN`, #delivery-service-pr-review-notify `C0BCR1K7FAM` (Lavender PR review asks live here; `#team-lavender-pr-review-notify` does NOT exist)
- Jira: PE project. Brain repo at `~/Projetos/Lawnstarter/brain`.
- Obsidian vault: `~/Projetos/Lawnstarter/home/vault` (checkbox glyphs per `Foundation/Checkbox Legend.md`: `[<]` dated action, `[ ]` open action, `[/]` in progress, `[!]` blocker, `[w]` done/win).

## Date handling

Compute from today's date in context. Lookback = through the previous business day; on Monday look back through Friday. Pass concrete dates into every agent prompt: agents have no date context of their own.

## Step 1: spawn all 4 agents in ONE message (parallel, background)

### Agent A: jira-scan

Prompt template (fill dates):

> Gather a work triage for Leonardo Souza in LawnStarter Jira (PE project). Today is {DATE}.
>
> TOOLING: use the Atlassian plugin (`mcp__plugin_atlassian_atlassian__*` or `mcp__atlassian__*`). Never `mcp__claude_ai_Atlassian__*`: dead v1 SSE endpoint. FALLBACK: brain's REST layer at `~/Projetos/Lawnstarter/brain/scripts/jira/jira_ticket.py`: drive it with small throwaway python helpers in the scratchpad for JQL search and comment reads. Try MCP first; fall back without burning time.
>
> Gather:
> 1. Open assigned tickets: JQL `assignee = currentUser() AND resolution IS EMPTY`. CRITICAL: in the PE workflow, Released tickets have resolution=None: EXCLUDE Released from "in-flight" and list them apart as "needs production check, then 271 Done". Report key | type | status | priority | updated | one-line summary.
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

### Agent D: ai-news-scan

Prompt template:

> AI news scan for a senior engineer who works all day in Claude Code with Orca multi-agent workers, Jira, GitHub and Slack. Today is {DATE}; look back through {LOOKBACK_START}. Sources, only these: Claude Code changelog (https://code.claude.com/docs/en/changelog and the GitHub CHANGELOG of anthropics/claude-code), Anthropic news (https://www.anthropic.com/news), Simon Willison's blog (https://simonwillison.net/), Hacker News front page (https://news.ycombinator.com/) AI items only.
>
> Return at most 5 items, newest and most useful first, only items from the lookback window that change how this person could work this week. For each: headline, source with date, exact link, what (one plain line), try (one line "try this in your workflow", concrete, under 15 minutes). Fewer items, or none, when nothing is relevant. Never pad. Read-only.

## Step 1.5: read the vault (main session, while agents run)

Small local files: read directly, no agent. All read-only; missing files are normal, skip silently.

1. **Follow Ups** (`Quick Notes/Follow Ups.md`): surface `[<]` items dated today or overdue, and `[ ]` actions still open. Ignore entries fully done (`[x]`/`[w]`).
2. **Yesterday's journal** (`Journal/{YESTERDAY}.md`): mine "Blocked / open" (`[!]`) and "Follow-ups" for items still relevant today. If the note doesn't exist, add a housekeeping item: "yesterday has no journal: run /journal {YESTERDAY}".
3. **Ideas queue** (`Share Ideas/Ideas to Share.md`): count entries at `[ ] not shared yet`. If 1+, add a quick win: "idea queue has {N}: drip one with /ai-share post". Skip if one was already shared today.
4. **Latest weekly note** (`Evidences/Weekly/`, newest file): pending `[/]` verifications and `[!]` gaps: these are eval evidence waiting on him. On Friday (or if no weekly note exists for the current week), add a housekeeping item: "run /week-prep before updating the spreadsheet".
5. **Orca items**: `orca bot item list --bot Maestro`: what is waiting, what needs him. The generator also pulls these; read them to rank focus and spot decisions.
6. **Auditor output**: `orca bot chats --bot Auditor --json` (last said of each chat active in the last 24 h) and `orca bot item list --bot Auditor`. Use only what the Auditor really said. If a chat row is cut off and the point is unclear, leave it out. No Auditor output in 24 h means an empty list.

## Step 2: collect

Agents idle-notify when done; if a notification arrives without the report, SendMessage asking for the final report. Wait for ALL four before writing. Never fabricate a pending agent's results. A source that is down (Slack MCP, Atlassian) is skipped: add one `headsUp` item `{type: "update", title: "Slack not read today: <reason>"}` and continue.

## Step 3: write the judgement JSON

Synthesize into `~/Projetos/Lawnstarter/home/brief/data/judgement.json`. Only the judgement parts go here. The generator fills journal, pillar counts, vault follow-ups, Orca items and GitHub PRs by itself and merges them after yours (your items come first; same link = one item).

```
{
  date: "YYYY-MM-DD",                       // today, the generator refuses any other day
  focus[]:     { what, why, link, tag? }    // max 3, ranked, the critical path
  needsYou[]:  { kind: review|decision|question|merge, title, link, note? }   // Jira and Slack asks, unanswered only
  headsUp[]:   { type: incident|decision|update|thread, title, when, link }
  opportunities[]: { title, pillar?, why, link, step }   // max 3, see Growth rules
  news[]:      { headline, source, link, what, try }     // max 5, from Agent D
  auditor[]:   { title, detail }                         // real Auditor output only
  followUps[]?, watches[]?, inFlight[]?                  // optional extras, same shape as brief/README.md
}
```

Ranking and merge rules (from the old synthesis, still true):
- Focus = do first: release-train blockers, hard deadlines, explicit asks with dates, ordered deploy chains (hold later merges when his own comments impose an order).
- Same ticket in several sources: one item, vault wording plus the live link.
- Slack "already-resolved" overrides Jira and GitHub staleness flags.
- A PR is not "ready to merge" when the Jira scan shows deploy-order constraints or staging is occupied (api: Staging queue board + auto-merge; customer-platforms: git layer AND /ls_queue holder).
- Housekeeping (missing journal, idea drip, /week-prep, Test Strategy subtasks) goes to `headsUp` as `update`, never to focus.

Content rules:
- **Growth**: max 3 `opportunities`. Each tied to a real ticket, thread or pillar gap (pillar with low evidence count in `Evidences/evidence-log.md`, last 14 days), with that link. Each `step` is a first step under 30 minutes. Nothing real means an empty list. Never generic advice.
- **AI news**: max 5, only from the 4 sources in Agent D, each with one `try` line for his workflow. Nothing relevant means fewer items or none.
- **Auditor**: real Auditor output only (Step 1.5 item 6), else an empty list.
- No SAMPLE content ever: no `sample` field, no placeholder text, no invented links. Links are `http(s)` URLs or empty.
- Plain short text, eighth grade English, no em dashes.

## Step 4: run the generator

```
~/Projetos/Lawnstarter/home/brief/bin/build-brief
```

It validates the whole file against the shape in `brief/README.md`. On failure it prints the reason, exits non-zero and leaves the old `data.json` (the page then shows the red stale light). Fix the judgement JSON and run it again. If it still fails, say so in the chat line.

## Step 5: answer

Exactly one short chat message, nothing else: the link `http://brief.localhost:8787` plus the top 3 things (the 3 focus items, a few words each). Example:

`Brief ready: http://brief.localhost:8787. Top 3: flag plan PE-90085, land PE-90700, read 15:00 UTC Metabase.`

No briefing in chat, no ASCII art, no offer list. Execute nothing more unless he asks.
