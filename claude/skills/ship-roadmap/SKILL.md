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
| ONLY | All Work tickets. `ONLY=<keys>`: just these go past the plan |
| MAX | No cap. `MAX=<n>`: the n smallest wave 1 tickets go past the plan. First full run of a board: `MAX=3` as proof |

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

`STOP_AFTER=triage`: send the verdict table, stop. Nothing is moved in Jira: "Done now" moves happen only when the run goes past triage.

## 3. Plan file

Path: `~/Projetos/Lawnstarter/home/work/ship-roadmap/<board>-<YYYY-MM-DD>/plan.md`, plus `<KEY>.md` per ticket (triage report, then worker reports appended). Triage workers create the folder. One plan worker on brain main writes `plan.md`, sets the Jira gates and fills the Test Strategy for every row. After that, each stage worker of step 4 sets the Status cell of its own row as its last act and touches no other row. Maestro writes no files. `plan.md` is the only state of the run.

One row per Work ticket. Every column is filled before any code starts:

| Column | What |
|---|---|
| Jira gates | Story Points, Production verification steps, Component, Delivery Team, Bug Classification on Bugs. Set now (`Jira.md` field ids), move to Ready for Dev, then set assignee = current user (the move clears it) |
| Test Strategy | Filled now with `/ls-eng:fill-test-strategy <KEY> --non-interactive`, not by hand. Rows name the devbox and staging checks. Every row passes "Can it run" below |
| Repo | One repo per ticket. Two repos: split (skill `epic-prep` check 1) |
| Builds on | Cross-repo order as `Builds on PE-X` lines, as in `epic-prep` check 5. Chart, config and env var changes first; code that reads them after; metrics and dashboards last. Gives the wave number |
| Flag | Yes or no. Yes: bot creates it OFF in every environment via Chrome MCP (`epic-prep` check 11) before wave 1 |
| Release path | Per repo, from skill `ship-pr`: train, Staging queue, library release, merge method, and the commit type that cuts a version (`fix:`/`feat:`; `chore:` cuts none). Note repo traps from `Repo-Notes/<repo>.md` (web build memory, `require-store-release-ack`) |
| QA | Runbook on the PR devbox, or the PR preview when the repo has no devbox (`Testing.md`). Mark `web-guided` (slow, about 200k tokens), `mobile-not-run`, `sql-blocked` (pick seeded scenarios instead). Name the exact hosts for stage B and stage C (skill `staging-qa`, `references/staging-map.md`) |
| Signal | The one production signal that means Done (`Autonomy.md` Done bar). Rare failure: "clean watch + staging evidence". Passes "Can it run" below |
| Status | Triage, Waiting, Planned, PR, Merged, Staging, Released, Done, Owner |

Can it run (plan worker checks each Test Strategy row and each Signal against real data, before any code):
- Row: it can be done on the named environment with what exists there. A row that needs an event staging cannot produce, or that belongs to another ticket: rewrite it or move it to that ticket.
- Names in the row or signal (tool, tag, `client.name`, Sentry release format, host) are read from a current production or staging event, never guessed from the ticket.
- Error signal: read the daily counts of the last 30 days. Fires on fewer than half the days: rare failure, so no "zero for N hours" signal.
- App signal: read `Repo-Notes/<repo>.md` for how the change reaches users (OTA or store) and what share of production traffic takes it. Low share: pick a signal on that share, or the rare-failure bar.
- "Equal to production" checks compare against the master build, not live (per-build hashes differ).

Waves: wave 1 = rows with no open "Builds on". Trains cost more time than build or QA (one train at a time per repo, holds, other teams' red trains), so spread a wave across repos. Two tickets of one repo in a wave: merge both before the staging check and ship them in one train, when Juiz agrees; else the second waits in the next wave. Max 2 code workers at a time.

`STOP_AFTER=plan`: send the plan path and wave list, stop.

## 4. Run in waves

One ticket = four stages, each a fresh worker in the ticket's worktree (`Orchestration.md` "Where chats and workers start"), spec from the worker spec template. Each reads `<KEY>.md` first, appends its report to it, sets its plan row Status, reports and ends. A worker never sits in a wait: it ends, Maestro creates the wake.

| Stage | Worker does | Ends when | Wake for the next stage |
|---|---|---|---|
| A. Build | `/ls-eng:work <KEY>` to a ready PR (not draft): committed, pushed, CI green, review threads resolved. Never "done" with uncommitted work or a draft PR | PR ready | Worker report |
| B. QA | `ls-eng:runbook-create` then `ls-eng:runbook-execute` on the PR devbox, fixed answers from `Testing.md`. Evidence files on the ticket. Gaps: skill `staging-qa` | Evidence attached | Worker report |
| C. Merge and train | Skill `ship-pr`: merge to master (merge precedent), `deploy-hold` on the train right after, staging check (runbook with `Use Staging`), then report with the hold still on. Maestro asks Juiz and sends the yes to the same worker (`orchestration send --to dispatch:<id>`): it removes the hold, watches the train up to 15 min and reports. `deploy-fix` label when the release gate needs it | Train merged, or 15 min passed | Worker report, else a train wake |
| D. Signal | Jira to Released once the train merged (`jira-flow`). Read the production signal of the plan row. Fits the Done bar: Done, comment names the signal with a number and date. Not yet: report "check again at <time>", default next morning. No one is asked to waive a signal before that read. Reach (share of traffic on the new build) is reported as a trend over the reads, not one number | Done, or a re-check time | Timed wait |

Wakes, made by Maestro and named on its item. Every automation gets `--runs-in chat:<run chat id>` (id from `orca bot chats`); plain `--runs-in chat` fires in Home Chat:
- PR or train: the worker watches it itself up to 15 min (`gh pr checks <n> --watch`, `gh pr view`). Longer, such as a train blocked by another team: `orca automations watch-pr <owner/repo#n>` when the Orca GitHub app reaches the repo (`Orchestration.md` machine notes list the repos it does not), else a `--once --by` automation every 15 min that reads the PR with `gh`.
- Production signal or a train that merges later: `orca automations create --once --by <time>`.
- Vigia watches (`Orchestration.md` bot table): the ask says "report to this chat", with the run chat id, not Home Chat.

`mobile-not-run` ticket, or a shared-module change that reaches the app by OTA: stage B is the Jira walk plus CI evidence, nothing live exists before merge. The gate moves to stage C: after the staging OTA is out (`Repo-Notes/<repo>.md` says where to read its time), re-run the train's app e2e shards that cover the touched flow, add one staging data read that shows the change, then Juiz.

Every stage B and C spec names the exact hosts and says: "typing the e2e test customer credentials on these hosts is approved (`Autonomy.md` precedent)". Without it the worker stops to ask. A worker starts by checking `/ls-eng:work` is in its skill list; missing: report and end, Maestro starts a new one.

Days: the run takes several days. When wave 1 starts, Maestro creates one daily automation in the run chat ("resume ship-roadmap from <plan path>"), removed at step 8. Each day starts with step 0 (MFA once), then the first row not Done.

Next wave starts when its "Builds on" rows merged.

Release path stuck (check before merge, not after):
- Train on `deploy-hold` set by someone else, or a red train check: not ours to clear. Ticket waits, Owner list.
- `/ls_queue` holder but no open train (customer-platforms): merge, per precedent.
- Commit type that cuts no release (`chore:` or none): fix the PR title or `--subject` before merge. Already merged: a small `fix:` commit cuts it, or the library release step in `Repo-Notes`.
- Deploy job of an already merged train died on infra (web build out of memory): the bot reruns the failed job once. Second failure: Owner list with the run link. Never merge the next train on top.

## 5. Calls

- Maestro and Juiz decide: copy (placeholder copy too), size, scope, splits, Won't Do. Never wait on product for copy. An ask to Juiz about an AC or Test Strategy row quotes the line word for word.
- A problem found mid-run is fixed in the same ticket and PR.
- New ticket only for a different repo or a real risk (security, data). Juiz decides, the bot creates it, the final report names it under Decisions. Minimum follow-ups and quick wins (`Autonomy.md` "Roadmap or board runs"). More than 3 new tickets at once is a batch: `Autonomy.md` batch precedent.

## 6. Flags in Production

Bot opens the Flagsmith change request (`Autonomy.md` Flagsmith precedent; projects, accounts and the two approve steps: `Tools.md`). A worker does it through the Chrome MCP in Leonardo's signed-in session:
1. Open the project, environment Production, the flag. Confirm it is the flag of the plan row and it is off.
2. Turn it on. Flagsmith asks for a change request, it does not save. Title `<KEY> <flag> on`, assign it to the other team's user, create.
3. Never click Approve or Publish. Never type a login. Session signed out: stop, Owner list.
4. Report: flag, environment, CR link. First time this runs, also report the exact clicks so `Tools.md` gets them.

Batch all requests of a wave into one list for Leonardo. He only clicks approve with the other account.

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
- Permission classifier refused a merge or label (seen: agent merge with 0 human reviews, `deploy-fix` label): the exact command it refused. The worker does not retry or work around it.
- Deploy job that failed twice after the bot rerun: the run link.
- Anything the precedents keep for Leonardo (failed or partial staging check, revert in production).

## Context

- Maestro keeps only worker summaries (15 lines max; triage: table plus 10 lines) and the plan file. No file dumps.
- One fresh worker per stage of a ticket (step 4), so sessions stay under about 100k tokens. Stage A resumes with `/ls-eng:work <KEY>`.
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
| Coordinator context overflow | Plan file as state, one worker per stage, Context section |
| Run stalls between merge, train and production | Step 4 wakes and daily restart |
| Test Strategy row or Signal that could not be run or read (no staging event, OTA reach 0.39%, 48 h zero on a rare error) | Step 3 "Can it run" |
| Worker stopped before typing test credentials | Step 4 hosts line in the spec |
| Wakes fired in Home Chat; tickets closed without a signal that came the next morning; tickets of one repo queued behind each other's trains | Step 4 `--runs-in chat:<id>`; stage D next-morning read; step 3 waves across repos |
