---
name: week-prep
description: Compile one week of work into a per-pillar evidence note in the vault (Evidences/Weekly), then on request fill the EM eval spreadsheet column for that week
disable-model-invocation: true
---

# Week Prep

Compile one week of work into a per-pillar evidence note at `Evidences/Weekly/`, shaped by the Week Eval Prep template, then (on request) fill the EM eval spreadsheet column for that week. Personal skill — paths are Leonardo's.

**Paths (fixed):**

| What | Path |
|---|---|
| Vault root | `~/Projetos/Lawnstarter/home/vault/` |
| Output folder | `{vault}/Evidences/Weekly/` |
| Template | `{vault}/Templates/Week Eval Prep.md` |
| Checkbox vocabulary | `{vault}/Foundation/Checkbox Legend.md` |
| Pillar definitions | `{vault}/Foundation/Vault Objective.md` |
| Evidence log | `~/Projetos/Lawnstarter/home/vault/Evidences/evidence-log.md` |
| Journal notes | `{vault}/Journal/YYYY-MM-DD.md` |
| Day logs (fallback) | `~/Projetos/Lawnstarter/home/vault/Journal/day-log/YYYY-MM-DD.md` |
| Follow-ups | `{vault}/Quick Notes/Follow Ups.md` |
| Eval spreadsheet | `https://docs.google.com/spreadsheets/d/1PZhwk0HPXZCzei7pDGWg1SbtvyzsqHwet9ZYaFAgdU0` (tab `Evaluation`) |
| Sheet cell sources | `/home/leonardo/Projetos/Lawnstarter/brain/local/eval-sheet/{YYYY}-W{NN}-cells.md` |
| Sheet push script | `/home/leonardo/Projetos/Lawnstarter/brain/local/eval-sheet/push_rich_links.py` |

## Step 1 — Resolve the week

- No argument: current week, Monday through today.
- `last`: previous full week (Monday-Sunday).
- A date (`2026-08-20`): the Monday-Sunday week containing it.
- A custom start ("start this one on 28", "from 2026-08-28"): range runs from that day through today (or Sunday if the week is over). The note is still filed under the ISO week of the range's END date; the `Week:` field states the real range.
- `sheet` (alone or after a range): skip to Step 6 for an already-written note.

Compute `MONDAY`/`SUNDAY` (or the custom start/end) with `date -d ... +%F`. Output file: `{vault}/Evidences/Weekly/{YYYY}-W{ISO week number}.md` (e.g. `2026-W36.md`). Frontmatter `Week:` in the template's human form, e.g. `24 to 30 of August 2026`, or `28 of August to 4 of September 2026` when it crosses a month.

## Step 2 — Load the vault's current shape

Read fresh every run (user edits these): the Week Eval Prep template, the Checkbox Legend, and the pillar questions in Vault Objective.

## Step 3 — Gather the week's material

Priority order (higher sources win on conflict; do not double-count the same event):

1. **Evidence log** — entries dated within the week. The strongest material: already pillar-tagged and cited.
2. **Journal notes** — `Journal/{date}.md` for each day in range. Mine "Shipped / verified", "Evidence candidates", "Blocked / open".
3. **Day logs** — only for days with no journal note.
4. **Evidences notes** — epic notes and Interrupts and Bugs entries dated in the week (they carry the vault-polished wording; prefer it).
5. **Follow Ups** — `[<]` items dated within or before this week that are still open (these feed "Gaps").

If all sources are empty for the week: stop and say so; suggest running `/journal` for missing days or `/work-summary` for a Slack/Jira sweep.

## Step 4 — Compose

Fill the template exactly as it is on disk:

- **Summary**: the week's story, 3-5 plain sentences.
- **Per pillar**: `[*]` bullets, each with a citation link (PR, Jira, Slack permalink, dashboard). An event may witness two pillars, but put its full bullet under the strongest one and only a short cross-reference under the other. Pillar with nothing: write `- [i] no evidence this week` — visible gap beats fake bullet.
- **Gaps and next week**: `[!]` the weakest pillar and one concrete way to feed it; `[/]` every pending verification found (post-launch checks, adoption pings), with dates.
- **Spreadsheet**: leave the `[ ]` unchecked until Step 6 actually runs.
- Checkbox glyphs only from the Legend. Plain language, 8th-grade readability, citations verbatim.
- A journal "evidence candidate" not yet in the evidence log: verify it (Slack search for the permalink, `gh` for the PR) and, if real, append it to the evidence log before citing it. Never cite from memory.

## Step 5 — Write and report

1. **If the output file exists**: preserve the Spreadsheet section's checkbox state and any line the user marked `[x]`/`[w]` by hand; regenerate the rest. Say "updated", not "created".
2. Write the note, print its path.
3. Report card: bullets per pillar, weakest pillar, pending verifications count, sources used (which days had journals vs day-log fallback vs nothing).
4. If days in the range had no journal and no day-log, list them: transcript history for those days may hold unmined work — offer `/journal {date}` backfills.
5. Offer Step 6 ("fill the spreadsheet?") but do not run it unasked.

### Validate mode (on "do the pendings" / "validate")

For every `[/]` and `[!]` line: check the live state (`gh pr view` for PRs, Jira MCP for tickets, `/query-metric` for data checks that are due, Slack search for adoption pings) and rewrite the line with today's state and date. Items dated in the future are "not due", say so, do not fake them. Fix drift in Follow Ups (closed PRs still listed, renamed PRs) while there. Merge a brain PR only if its checks are green and it is the user's own; never merge product repos from here.

## Step 6 — Fill the eval spreadsheet (only when asked)

The sheet is the EM's artifact. Rows 4-8 are the five pillars in template order (Feature Delivery, Quality of What Ships, Customer & Pro Impact, Technical Judgement, Team Partnership). Columns A-E belong to the EM (evaluation, thoughts, plans): **never write there**. Weekly columns start at F and move right.

1. **Find the column.** Read `Evaluation!A3:AA3` with the Drive MCP. Headers name the week by its first and last day plus the START month: `31-4 August 2026` means Aug 31 to Sep 4. Match the week's Monday-Friday to a header. **Never create a column**; if no header matches, stop and ask which one.
2. **Write the cell source file** `local/eval-sheet/{YYYY}-W{NN}-cells.md`, one section per pillar headed `## F4 Feature Delivery` … `## F8 Team Partnership` (swap the column letter). Cell shape:
   - Line 1: a really small TLDR + ELI5 of how the week went on that pillar, 1-2 sentences, capitalized, **no `TLDR:` prefix**. It is the reader's introduction.
   - Blank line.
   - Bullets with `•`. Every item ends with its evidence as markdown links `[label](url)`. No bare ticket ids or PR numbers without a link.
   - Link priority: the Jira comment that holds the evidence (`https://lawnstarter.atlassian.net/browse/PE-XXXXX?focusedCommentId=NNNNNN`) > the Slack permalink of the post > PR / Datadog monitor (`https://app.datadoghq.com/monitors/ID`) / Confluence page. Find Slack permalinks with the Anthropic Slack connector search (`in:#channel from:<@U08JYG5RJUS> on:YYYY-MM-DD`).
   - Verify each claim before it goes in (a "reviewed their PR" bullet needs `gh pr view --json reviews` showing the review was posted).
   - Answer the EM's written ask in column C for that pillar (verified-live, where post-launch tracking lives, work outside Lavender).
3. **Push as rich text**: `python3 /home/leonardo/Projetos/Lawnstarter/brain/local/eval-sheet/push_rich_links.py <cells file>`. It turns each markdown link into a clickable run (the Drive MCP cannot). Token cached at `~/.config/google-drive-mcp/sheets-rw-token.json`; first run needs browser consent, so if the sandbox blocks it, ask the user to run the command with the `!` prefix. `TextFormatRun.startIndex` must stay below the string length (the script drops the trailing run).
4. **Re-push rule**: the push overwrites the cell. Before re-pushing a week, read the cells back and copy any manual edits (wording, capitalization) into the source file first.
5. **Verify** by reading one cell back (`getGoogleSheetContent`): labels present, bare URLs gone.
6. Tick the note's Spreadsheet checkbox `[x]` with the date and column letter, and append a day-log bullet.

## Error handling

| Situation | Action |
|---|---|
| Weekly folder missing | `mkdir -p` and continue |
| Template missing | Stop: name the expected path — never invent the format |
| Week entirely empty | Stop with the suggestion in Step 3 |
| Date argument unparseable | Ask for `YYYY-MM-DD`, `last`, or a custom start |
| No sheet header matches the week | Stop and ask; never add a column |
| Push script fails on auth | Ask the user to run it with `!` in the session |

## Examples

```
/week-prep                          → current week (Monday to today)
/week-prep last                     → previous full week
/week-prep 2026-08-20               → the week containing that date
/week-prep start this one on 28     → Aug 28 through today, filed under the end date's ISO week
/week-prep sheet                    → fill the spreadsheet column from the existing weekly note
```
