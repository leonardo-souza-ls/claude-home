---
name: ship-roadmap
description: Take the lanes of a Jira board from triage to production with Maestro and Orca workers, almost no human step - pull and filter, read-only triage, one plan file as the run state, waves of one worker per ticket to PR, devbox runbook, merge, staging, release, production signal, Done. Use when asked to ship, run, clear or work the roadmap or board lanes, "ship-roadmap", or to continue a run from its plan file.
---

# Ship roadmap

Maestro runs a board's lanes to production with workers. One plan file holds the whole run, so any new chat picks it up. Bots make the calls. Leonardo only types the AWS MFA code once a day and clicks approve on production flag change requests.

Rules of the run: vault `How-I-Work/Orchestration.md` (worker spec template, bot table), `Autonomy.md` (precedents, Done bar, "Roadmap or board runs"), `Testing.md`, `Jira.md`. This skill does not repeat them.

## Input

| Input | Default |
|---|---|
| Board | Board of the user running the skill. Leonardo: Lavender, PE board 72 |
| Lanes | That board's work lanes. Leonardo: Interrupt + Roadmap |
| STOP_AFTER | `ship`. Also `triage` (stop after step 2) or `plan` (stop after step 3) |

Resolve the user with `mcp__plugin_atlassian_atlassian__atlassianUserInfo` (Atlassian plugin; the claude.ai connector is dead). Never hard-code a board, user or team.

Resume: a plan file exists for this board (step 3 path)? Read it and start at the first row not Done. `Waiting` rows: skip until their date or blocking ticket passed. Do not redo earlier steps.

## 0. Preflight

Skill `preflight`. Run goes past plan (`STOP_AFTER=ship`): ask for the AWS MFA code now, in the one list, not mid-run. `triage` or `plan`: no MFA ask, nothing there needs a devbox.

## 1. Pull and filter

Lanes are board swimlanes: ordered JQL, first match wins. The team note (`Teams/<team>.md`) holds the lane rules; use them. Not there: the Atlassian MCP board config does not return swimlanes, so read `/rest/greenhopper/1.0/rapidviewconfig/editmodel.json?rapidViewId=<board>` in the logged-in Chrome, then have Escriba save the rules to the team note. One lane's JQL = board filter AND board sub-query AND lane query AND NOT each earlier lane.

Read the tickets with a view that returns parent and components (the compact view drops both). Skip sub-tasks (they ride with the parent) and tickets already Closed or Released. Drop:
- tickets of an epic on hold (parent epic status = On Hold);
- tickets we cannot work (no access, other team's system, blocked by a date or data we do not have);
- tickets assigned to someone other than the current user. Unassigned and assigned-to-me stay.

Dropped tickets never appear again: not in the plan, status, reports or messages.

## 2. Triage (read only)

Group tickets by repo (Component field, else a guess from the summary). A wrong group is fine: the worker reports the true repo. One worker per group on brain main, at most 2 at a time. More groups than slots: Maestro keeps the queued specs on its item. No code, no Jira writes in the worker. One verdict per ticket:

| Verdict | When | Then |
|---|---|---|
| Done now | Already shipped; bug no longer happens (a number and a date from Datadog, Sentry, production data or master code); no longer makes sense; covered by another ticket or PR | One Jira worker on brain main attaches the evidence and moves these tickets to Done per skill `jira-flow`. Maestro only checks the result. No code |
| Work | Real change needed | Size (points), confidence, repo, files |
| Out | Fits a step 1 drop rule after a closer look | Drop it as in step 1. It can start on a known date or after another ticket: plan row with Status `Waiting` and that date or key, so the next run skips triage for it. Still not shown to Leonardo |

Each worker runs `mkdir -p` on the run folder (step 3 path), writes one short `<KEY>.md` per ticket of its own group there and touches no other file. Each file has a line "Stale in the ticket" (wrong file names, counts, flag state against master and production), fixed at plan time. The worker reports the verdict table plus at most 10 lines; this replaces the 15-line bound of the spec template. Overlaps (two tickets, one fix; a ticket fixed by an open PR) are "Done now" or merged into one Work row.

`STOP_AFTER=triage`: send the verdict table, stop.

## 3. Plan file

Path: `~/Projetos/Lawnstarter/home/work/ship-roadmap/<board>-<YYYY-MM-DD>/plan.md`, plus `<KEY>.md` per ticket (triage report, then worker reports appended). Triage workers create the folder. Maestro writes `plan.md` through a worker or Escriba (Maestro writes no files). It is the only state of the run.

One row per Work ticket. Every column is filled before any code starts:

| Column | What |
|---|---|
| Jira gates | Story Points, Production verification steps, Component, Delivery Team, Bug Classification on Bugs, assignee = current user. Set now (`Jira.md` field ids), then move to Ready for Dev |
| Test Strategy | Filled now: `/ls-eng:fill-test-strategy <KEY> --non-interactive`. Rows name the devbox and staging checks |
| Repo | One repo per ticket. Two repos: split (skill `epic-prep` check 1) |
| Builds on | Cross-repo order as `Builds on PE-X` lines, as in `epic-prep` check 5. Chart, config and env var changes first; code that reads them after; metrics and dashboards last. Gives the wave number |
| Flag | Yes or no. Yes: bot creates it OFF in every environment via Chrome MCP (`epic-prep` check 11) before wave 1 |
| Release path | Per repo, from skill `ship-pr`: train, Staging queue, library release, merge method, and the commit type that cuts a version (`fix:`/`feat:`; `chore:` cuts none). Note repo traps from `Repo-Notes/<repo>.md` (web build memory, `require-store-release-ack`) |
| QA | Runbook on the PR devbox (`Testing.md`). Mark `web-guided` (slow, about 200k tokens), `mobile-not-run`, `sql-blocked` (pick seeded scenarios instead) |
| Signal | The one production signal that means Done (`Autonomy.md` Done bar). Rare failure: "clean watch + staging evidence" |
| Status | Triage, Waiting, Planned, PR, Merged, Staging, Released, Done, Owner |

Waves: wave 1 = rows with no open "Builds on". Max 2 code workers at a time.

`STOP_AFTER=plan`: send the plan path and wave list, stop.

## 4. Run in waves

One worker per ticket, each in its own worktree and chat (`Orchestration.md` "Where chats and workers start"), spec from the worker spec template. The worker owns the ticket until Done or Owner:

1. `/ls-eng:work <KEY>` to a ready PR (not draft): committed, pushed, CI green, review threads resolved. A worker never reports "done" with uncommitted work or a draft PR.
2. QA: `ls-eng:runbook-create` then `ls-eng:runbook-execute` on the PR devbox, fixed answers from `Testing.md`. Evidence files on the ticket. Gaps: skill `staging-qa`.
3. Merge to master: skill `ship-pr` (merge method, queue, staging free). Bots merge under the merge precedent.
4. Train: `deploy-hold` right after merge, staging check (runbook with `Use Staging`), Juiz yes, remove hold. Bots add or remove `deploy-fix` when the release gate needs it.
5. Jira to Released (`jira-flow`) once the train merged.
6. Production signal from the plan row. Fits the Done bar: Done (`jira-flow`). Done comment names the signal with a number and date.

Maestro updates the plan Status column at each step and calls the bots per the `Orchestration.md` table. Next wave starts when its "Builds on" rows merged.

Release path stuck (check before merge, not after):
- Train on `deploy-hold` set by someone else, or a red train check: not ours to clear. Ticket waits, Owner list.
- `/ls_queue` holder but no open train (customer-platforms): merge, per precedent.
- Commit type that cuts no release (`chore:` or none): fix the PR title or `--subject` before merge. Already merged: a small `fix:` commit cuts it, or the library release step in `Repo-Notes`.
- Deploy job of an already merged train died on infra (web build out of memory): the bot reruns the failed job once. Second failure: Owner list with the run link. Never merge the next train on top.

## 5. Calls

- Maestro and Juiz decide: copy (placeholder copy too), size, scope, splits, Won't Do. Never wait on product for copy.
- A problem found mid-run is fixed in the same ticket and PR.
- New ticket only for a different repo or a real risk (security, data). Minimum follow-ups and quick wins. Batch Jira create still follows the `Autonomy.md` precedent: one list to Leonardo at the end.

## 6. Flags in Production

Bot opens the Flagsmith change request (`Autonomy.md` Flagsmith precedent). Batch all requests of a wave into one list for Leonardo: flag, environment, CR link. He only clicks approve with the other account.

## 7. Messages to other people

None by default. Only when the run cannot move without that person and no bot call replaces it. Draft it into the plan file; Leonardo sends.

## 8. Close

- Tickets share an epic: end-of-run Epic runbook on staging (`ls-eng:runbook-create` then `-execute` with the epic key). Staging check, not a per-PR gate.
- One final report to Leonardo, the only one of the run:
  - Shipped: key, PR, signal.
  - Closed without work: key, one-line reason.
  - Waiting on owner: flag CR approvals, permission refusals with the exact command, drafted messages.
  - Decisions made: key, decision, reason. He reverses any after the fact.
- Auditor retro (`Orchestration.md` bot table).

## Owner list

The only human items. Each line: key, what, exact command or link.
- AWS MFA code (once a day).
- Production flag change request approve click.
- Permission classifier refused a merge or label: the exact command it refused.
- Deploy job that failed twice after the bot rerun: the run link.
- Anything the precedents keep for Leonardo (failed or partial staging check, revert in production).

## Context

- Maestro keeps only worker summaries (15 lines max; triage: table plus 10 lines) and the plan file. No file dumps.
- Each ticket runs in its own worker chat. Worker sessions stay under about 100k tokens; resume with `/ls-eng:work <KEY>`.
- Maestro chat near its limit: hand off to a new chat that reads the plan file (skill `handoff`). Never one chat for the whole board.

## Stuck points this prevents

| Past run | Step that prevents it |
|---|---|
| Every phase needed an owner push | Plan file drives the run; bots decide; Owner list is the only human queue |
| 11 of 12 tickets could not go In Progress (no Story Points) | Step 3 Jira gates set before code |
| Test Strategy filled at the end | Step 3 Test Strategy column |
| Work left uncommitted, PRs late and draft | Step 4.1 ready PR rule |
| Review blockers after PR open; env var missing in chart repos | Step 4.1 worker owns PR to green; step 3 Builds on order |
| deploy-hold on a train, frozen queue, chore commit cut no release, web build OOM | Step 3 Release path; step 4 release path stuck list |
| Product copy not approved | Step 5 calls |
| Agents killed by RAM | No local runs (worker spec), max 2 code workers |
| Long tail of production checks, unsent messages | Step 3 Signal + Done bar; step 7 |
| Coordinator context overflow | Plan file as state, one chat per ticket, Context section |
