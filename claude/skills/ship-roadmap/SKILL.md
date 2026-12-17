---
name: ship-roadmap
description: Take the lanes of a Jira board from triage to production with Maestro and Orca workers, almost no human step - pull and filter, read-only triage, one plan file as the run state, waves of one worker per ticket stage to PR, devbox runbook, merge, staging, release, production signal, Done. Use when asked to ship, run, clear or work the roadmap or board lanes, "ship-roadmap", or to continue a run from its plan file.
---

# Ship roadmap

Maestro runs a board's lanes to production with workers. One plan file holds the whole run, so any new chat picks it up. Bots make the calls. Leonardo only types the AWS MFA code once a day and clicks approve on production flag change requests.

Rules of the run: vault `How-I-Work/Orchestration.md` (worker spec template, bot table), `Autonomy.md` (precedents, Done bar, "Roadmap or board runs"), `Testing.md`, `Jira.md`. This skill does not repeat them. File shapes: `references/plan-template.md`. Why each step exists: `references/stuck-points.md`.

## Input

| Input | Default |
|---|---|
| Board | Board of the user running the skill. Leonardo: Lavender, PE board 72 |
| Lanes | That board's work lanes. Leonardo: Interrupt + Roadmap |
| STOP_AFTER | `ship`. Also `triage` (stop after step 2) or `plan` (stop after step 3) |
| ONLY | All Work tickets. `ONLY=<keys>`: just these go past the plan |
| MAX | No cap. `MAX=<n>`: the n smallest wave 1 tickets go past the plan |

Resolve the user with `mcp__plugin_atlassian_atlassian__atlassianUserInfo`. Never hard-code a board, user or team.

Resume: a plan file exists for this board? Read it. First read signals and clear held trains (stage D, then C), then start new builds at the first row not Done. Skip `Waiting` rows until their date or blocking ticket passed.

## 0. Preflight

Skill `preflight`. `STOP_AFTER=ship`: ask for the AWS MFA code now, in the one list. `triage` or `plan`: no MFA ask.

## 1. Pull and filter

Lanes are board swimlanes: ordered JQL, first match wins. The team note (`Teams/<team>.md`) holds the lane rules. Not there: read `/rest/greenhopper/1.0/rapidviewconfig/editmodel.json?rapidViewId=<board>` in the logged-in Chrome (the Atlassian MCP does not return swimlanes), then Escriba saves the rules to the team note. One lane = board filter AND board sub-query AND lane query AND NOT each earlier lane.

Read tickets with a view that returns parent and components. Skip sub-tasks and tickets already Closed or Released. Drop:
- tickets of an epic on hold (parent epic status = On Hold);
- tickets we cannot work (no access, other team's system, blocked by a date or data we do not have);
- tickets assigned to someone other than the current user. Unassigned and assigned-to-me stay.

Dropped tickets never appear again: not in the plan, status, reports or messages.

## 2. Triage (read only)

Group tickets by repo (Component field, else a guess from the summary; a wrong group is fine, the worker reports the true repo). One worker per group on brain main, all at once. No code, no Jira writes. Each worker first reads `Repo-Notes/<repo>.md`: service names, what the repo emits and its proof traps come from there, not from the ticket. One verdict per ticket:

| Verdict | When | Then |
|---|---|---|
| Done now | Already shipped; bug no longer happens (a number and a date from Datadog, Sentry, production data or master code); no longer makes sense; covered by another ticket or PR | When the run goes past triage: one Jira worker on brain main attaches the evidence and moves these to Done (`jira-flow`). Maestro only checks the result |
| Work | Real change needed | Size (points), confidence, repo, files |
| Out | Fits a step 1 drop rule after a closer look | Drop it. It can start on a known date or after another ticket: `Waiting` row in the plan |

Each worker runs `mkdir -p` on the run folder, writes one `<KEY>.md` per ticket of its own group and touches no other file. It reports the verdict table plus at most 10 lines. Overlaps (two tickets, one fix; a ticket fixed by an open PR) are "Done now" or one Work row.

`STOP_AFTER=triage`: send the verdict table, stop. Nothing is moved in Jira.

## 3. Plan

Two kinds of worker on brain main, before any code starts (one worker cannot hold every ticket's gates under 100k tokens):
- One plan worker copies `references/plan-template.md` into the run folder and fills the tables only: Tickets, Can it run, Waiting. Rows it cannot read in budget: `todo: gate worker`.
- One gate worker per repo group (same groups as step 2): sets the Jira gates, fills the Test Strategy of its rows (rules in the template) and the `todo` cells of its rows.
- Research, config or Jira-only Work tickets (no PR): one worker each runs it end to end (plan rows, work, evidence, Done); no stages in step 4.
 After that, each stage worker writes only its own rows; Maestro writes no files. `plan.md` is the only state of the run: per-ticket state and timings live there. The `Tickets/` note of the run (Escriba) holds only goal, bounds, decisions, blockers and a pointer to `plan.md`.

Waves: wave 1 = rows with no open "Builds on". No cap on code workers (`Orchestration.md` RAM rule). Trains cost more time than build or QA, so spread a wave across repos. Trains are limited only by the staging queue.

`STOP_AFTER=plan`: send the plan path and wave list, stop.

## 4. Run in waves

One ticket = four stages, each a fresh worker (`Orchestration.md` "Where chats and workers start"), spec from the worker spec template. Each first reads `<KEY>.md`, appends its stage block, fills its plan rows, reports and ends. A worker never sits in a wait longer than 15 min.

| Stage | Worker does | Ends when |
|---|---|---|
| A. Build | Lean path by default (`Orchestration.md` worker spec template) to a ready PR (not draft): committed, pushed, CI green, review threads resolved. `/ls-eng:work <KEY>` by path only once ls-eng ships a worker mode | PR ready |
| B. QA | Lean path by default: skill `staging-qa` on the PR devbox (else PR preview), scenarios from the Test Strategy rows, evidence files on the ticket. Runbook skills only once they fit a worker | Evidence attached |
| C. Train (one per repo per wave) | Below | Train merged, or 15 min passed |
| D. Released | Jira to Released once the train merged (`jira-flow`). The ticket leaves the run here: not in progress, not in the wave count | Released |

Stage C, one train for all of a repo's ready PRs in the wave:
1. Skill `ship-pr`: release path not stuck (list below), then merge the first PR, put `deploy-hold` on the train at once (never on a train that already carries other authors' commits: it ships on its own checks, the devbox pass is the gate and step 2 becomes a post-deploy watch, `ship-pr`), confirm `Deploy hold` reads failure (not: rerun its run, `ship-pr`) and write the train in the plan Trains table. Merge the repo's other ready PRs; the open train takes them. `api.lawnstarter.com`: each PR takes its own Staging queue turn, the held train collects them (not yet proven: confirm the train lists every merge). `com.lawnstarter.pros`: no train, merge is production, one PR at a time.
2. One staging check that covers every written Test Strategy row of every ticket on the train (runbook with `Use Staging`).
3. Full pass (every written row passed, every train check but `Deploy hold` reads success with none pending, the train holds only this run's commits): the worker removes the hold itself, watches the train up to 15 min and says in its report that it released (`Autonomy.md` release precedent). Full pass on a train with other authors' commits: remove the hold anyway and leave the train free, even with their checks pending or red (`ship-pr`). Failed or partial row: the hold stays, the worker reports, Maestro asks Juiz and sends the answer to the same worker (`orchestration send --to dispatch:<id>`). Releasing on a partial check is Leonardo's call: Owner list. `deploy-fix` label when the release gate needs it.

`mobile-not-run` ticket, or a shared-module change that reaches the app by OTA: stage B is the Jira walk plus CI evidence. The gate is stage C: after the staging OTA is out (`Repo-Notes/<repo>.md`), re-run the train's app e2e shards that cover the touched flow, plus one staging data read that shows the change.

Every stage B and C spec names the browser fallback (`Orchestration.md` worker spec template, Browser) and the exact hosts, and says: "typing the e2e test customer credentials on these hosts is approved (`Autonomy.md` precedent)".

Wakes: Maestro creates each one with `--runs-in chat:<run chat id>` (id from `orca bot chats`; plain `chat` fires in Home Chat) and names it on its item.
- Train blocked longer than the worker's 15 min: `orca automations watch-pr` where the Orca GitHub app reaches the repo (`Orchestration.md` machine notes), else a `--once --by` automation every 15 min that reads the PR with `gh`.
- Production validation re-check: `--once --by <time>`.
- Daily resume: one automation, made when wave 1 starts, removed at step 8. Its prompt names only the `plan.md` path, never a handoff note (those are deleted on pickup). Each day starts with step 0, then "Resume" above.
- Vigia watches: the ask names the run chat id to report to.

After each stage report, Maestro sends Escriba that stage block as one capture.

`deploy-hold` turns the train's `Deploy hold` check red on purpose. It is not a failure: never report it as one.

Release path stuck (check before merge):
- Train on a `deploy-hold` this run did not set (no row in the plan Trains table; another Maestro stream sets it under Leonardo's account too), or a red train check: not ours to clear, and no merge into it. Wait for that train to merge, then merge. Still held after a day: Owner list.
- `/ls_queue` holder but no open train (customer-platforms): merge, per precedent.
- Commit type that cuts no release: pass `--subject` at merge (skill `ship-pr`); the PR title stays as the repo asks. Already merged: a small `fix:` commit, or the library release step in `Repo-Notes`.
- Deploy job of a merged train died on infra: rerun the failed job once. Second failure: Owner list with the run link. Never merge the next train on top.

Production validation is not a stage. It starts only after every Work ticket is Released or parked (step 8), so it never holds a wave, a train or a deploy.

## 5. Calls

- Smallest change that meets the AC. Nothing outside the ticket or epic. No new tokens, access, services or company process changes for one ticket: that is an external dependency (below).
- External dependency (another person, team, access, outside change): park it, keep the rest of the run moving, take it up after everything else. Then one fresh deep look: still needed? If yes, plan the ask with full context (who, why, what exactly, by when) and draft it in the plan file.

- Maestro and Juiz decide: copy (placeholder copy too), size, scope, splits, Won't Do. An ask to Juiz about an AC or Test Strategy row quotes the line word for word.
- A problem found mid-run is fixed in the same ticket and PR.
- New ticket only for a different repo or a real risk (security, data): Juiz decides, the bot creates it, the final report names it. More than 3 at once: `Autonomy.md` batch precedent.
- A gap in this skill: one row in `gaps.md`, when it happens.

## 6. Flags in Production

A worker opens the Flagsmith change request through the Chrome MCP (`Autonomy.md` Flagsmith precedent; steps in `Tools.md`) and reports flag, environment and CR link. One list per wave for Leonardo: he only clicks approve with the other account.

## 7. Messages to other people

None by default. Only when the run cannot move without that person and no bot call replaces it. Draft it into the plan file; Leonardo sends.

## 8. Close

- Production validation, after all tickets are Released: one worker per repo reads the Done bar signal (`Autonomy.md`: signal seen, rare failure, gain not measurable, low season, app version rollout) and moves each met ticket to Done, comment names the number and date. Not met, decide at once:
  - Signal will exist by tomorrow (the plan's daily counts say so): one read next morning, then Done under the fitting Done bar line whatever it reads. No second re-check.
  - Signal cannot be read (no read path today, rare, low reach): Done now under the fitting Done bar line. The comment says what was read and what was not.
  - Flag ticket whose events cannot be read: closes on the flag state in production (change request published, flag reads ON) plus the plan's fallback signal. Event counts become a post-launch follow-up.
  Longer checks are post-launch follow-ups. Reach is a trend over the reads.

- Tickets share an epic: end-of-run Epic runbook on staging (`ls-eng:runbook-create` then `-execute` with the epic key).
- Close package to Escriba (shape in the template), before any note is deleted.
- One final report to Leonardo, the only one of the run:
  - Shipped: key, PR, signal.
  - Closed without work: key, one-line reason.
  - Waiting on owner: flag CR approvals, permission refusals with the exact command, drafted messages.
  - Decisions made: key, decision, reason. He reverses any after the fact.
- Auditor retro with `gaps.md` (`Orchestration.md` bot table).

## Owner list

The only human items. Each line: key, what, exact command or link.
- AWS MFA code (once a day).
- Production flag change request approve click.
- Permission classifier refused a merge or label: the exact command. The worker does not retry or work around it.
- Deploy job that failed twice after the bot rerun: the run link.
- Anything the precedents keep for Leonardo (failed or partial staging check, revert in production).

## Context

- Maestro keeps only worker summaries (15 lines max; triage: table plus 10 lines) and the plan file. No file dumps.
- Worker sessions stay under about 100k tokens. A new stage worker resumes from the stage blocks in `<KEY>.md`.
- A board run lives in its own Maestro chat (`--chat new`). Invoked in a room (`--chat new` refused): run it in the room; wakes use `--runs-in chat:<room chat id>`, and the room creates its own waits (`Orchestration.md` room notes). At about 300k tokens, hand off to a new chat that reads the plan file (skill `handoff`; from a room, its "From a room" recipe).
