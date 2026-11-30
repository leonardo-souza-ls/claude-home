---
name: epic-prep
description: Prepare a PE epic so `/ls-eng:work <EPIC>` prints a clean plan and starts with no questions - one repo per child, AC inline, guidance comment per child, build order as "Builds on" lines, waves, human prerequisites on the epic, backlog off the epic. Hands-off: bots decide, one summary at the end. Use when grooming an epic before implementation, moving an epic's children to Ready for Dev, or when an epic run stopped on a start question.
---

# Epic prep

Gets an epic ready for the Epic playbook (Cookbook Path 2), so the run starts all children with no question. No code here: investigate, edit tickets, comment, move to Ready for Dev.

## Hands-off

Leonardo is never asked during prep. Precedent: vault `How-I-Work/Autonomy.md`.

- Every call is made by the worker or Maestro from the spike, tech design, epic text, code and vault precedents: scope gaps, product-shaped questions, splits, waves, backlog moves, AC fixes, test-strategy questions, e2e keep or Won't Do, keeping Test Strategy Stories out of the run, small copy, Sentry settings (from Sentry data), metric definitions. Unclear call: Juiz, never Leonardo.
- No analytics notice step, ever.
- New alerts and monitors route to Slack `#temp-funnel-monitoring`.
- Each decision is written where it applies: a ticket comment with the reason and what would change it.
- Pre-approved Jira writes: comments, fields, AC edits, moves, splits (new Stories), closing as Won't Do, unlinking from the epic.
- Still never without Leonardo: outbound messages (Slack, email, asking QA or product), production actions, the human list in check 11. Listed on the epic, never asked.

Sources (re-read when ls-eng changes): Cookbook Confluence 6391267333 ("Path 2", "EB-optional paths", "Trip-wires"). Playbook `brain/plugins/engineering/data/playbooks/epic.md` Steps 1-3.

## What the playbook does with the epic

- Children it works: Story, Task or Bug, not Done, Closed or Released, not a spike, no open or merged PR. A Story with slice sub-tasks is skipped (`has slices`).
- Repo per child: from its Component, via `component-repo-mapping.md`. Several repos or none = a start question.
- Order: `Blocks` links first, then description dependencies, then rank.
- A `Blocks` blocker stays open until Done or Closed. PE work sits in Released until the production check, so the link clears days late and the child waits. Never link siblings with `Blocks`.
- A description dependency starts the child once the sibling's session ends `done` (PR open, not merged). The child branches from master, so it lacks the sibling's change.

## Checks, per child

Run them all, then fix. Jira through the Atlassian plugin (`mcp__plugin_atlassian_atlassian__*`) or `brain/scripts/jira/jira_ticket.py`. Ticket moves: skill `jira-flow`.

1. **One repo.** Code in 2 repos: split into one ticket per repo (new Story), each with its own AC. Example: customer-platforms + ls-react-common = 2 tickets.
2. **Component maps to that repo.** Check `${CLAUDE_PLUGIN_DATA:-$HOME/.cache/ls-plugin}/references/component-repo-mapping.md`. Fix the Component, not the mapping file.
3. **AC inline** in the description, word for word. No "see spike" or "see doc" for AC.
4. **Guidance comment:** files to touch, approach, traps, test plan, open risks. One comment per child. Read vault `How-I-Work/Repo-Notes/<repo>.md` first: never ask for what it lists as broken (example: `datadog_apm_retention_filter` in system_metrics gets 403 on apply), and copy the matching gotchas into the traps. Monitor or alert child: every threshold or baseline number in the guidance shows its exact Datadog query (`env:production`), a window of 14+ days and the daily min and max (rule in `Repo-Notes/system-metrics.md`).
5. **Dependencies** as one description line per sibling: `Builds on PE-X (its change must merge first).` Remove any `Blocks` link between siblings.
6. **Not a slice Story.** If it has slice sub-tasks, it runs on its own (`/ls-eng:work <STORY>`): note it in the epic checklist.
7. **Status Ready for Dev**, fields filled.

## Checks, per epic

8. **Test strategy.** Once the child set is final (after splits and backlog moves, before wave 1): `/ls-eng:epic-test-strategy <EPIC>`, in brain. It reads the epic, PRD, tech design, Figma and linked Confluence, and drafts a scenario coverage table.
   - Writes: the table into the epic's `... Test Strategy` child Story (never `... Test Strategy Execution`). Then one Task under the epic per scenario worth automating (`Web e2e - <journey>` / `Mobile e2e - <journey>`), plus an `API` Task for missing test data, linked as a `Blocks` blocker of its e2e Task. Labels `ts-row-<N>` make re-runs safe.
   - Its questions (create the Test Strategy child if missing; pick when several match; accept or reject universal edge-case rows; platform when inputs do not show it; overwrite when the destination has content): the running agent answers them itself and logs each in the end report.
   - Flag reach: for each epic flag in shared code (HTTP client, library, global setting), grep every caller it reaches outside the epic's screens. Add a table row per screen with no branch for the new behavior (example: client timeout ON hit order forms with no timeout copy).
   - After: its new tickets are epic children too. Run checks 1-7 on them: swap each API-to-e2e `Blocks` link for a `Builds on` line, and put e2e Tasks in the last wave. The Test Strategy Stories are QA work the epic run would still start: the worker picks how to keep them out and logs it.
9. **Review the e2e Tasks.** Worker, no human. Per e2e Task:
   - Scenario makes sense against the dev tickets' AC.
   - Not already covered by a spec in `qa-web-end-to-end` or by a lower-level test (unit, integration, API) in the dev repos.
   - Coverage is good: it tests the risky part, not only the happy path.
   - Worth the cost and flakiness of an e2e run.
   - Keep: verdict comment, trim the Task to uncovered rows, strip the "confirm with QA" note. This review is the confirmation.
   - Not worth it: close as `Won't Do` (Jira `Closed` transition through the Atlassian plugin; `jira_ticket.py` refuses `Closed`), comment why and name what covers it.
   - Close an `API` test-data Task the same way when no kept e2e Task needs it.
   - Then update the epic's last-wave list and the coverage table in the Test Strategy Story.
10. **Waves.** A child that builds on an unmerged sibling is wave 2 (or later). Write the waves in the epic description:
   - Wave 1: `/ls-eng:work <KEY>` per wave-1 child (one session each).
   - Wave 2+: once wave N merged, `/ls-eng:work <EPIC>`. Merged children skip, the rest start on a master that has their dependency.
11. **Prerequisites.**
   - Flagsmith flags: worker creates them through the Chrome MCP (`mcp__claude-in-chrome__*`, Leonardo's signed-in Chrome). Default off in every environment, never enable, never touch an existing flag. Open each environment and verify the flag is there and off.
   - Human list on the epic description: only what a bot truly cannot do. One checkbox each, in plain words: what it is, who does it, what happens without it.
   - Before listing a step as human-only, read the target repo: README, CLAUDE.md, `.github/workflows`, recent merged PRs of the same kind. List it only if they show a human is needed. Example: `system_metrics` applies Terraform on merge (`metrics-apply.yml`), so no human apply step.
   - Never list deploy-time release work (release-PR labels like `migrations-approved`, PR merges including library PRs). That is normal release work (skill `ship-pr`), not a prerequisite.
12. **Backlog off the epic.** PE has no Backlog status. Unlink backlog tickets from the epic, park in New, no sprint, label (example `post-signup-backlog`), one comment why.

## Done = epic ready for wave 1

Worker reads `epic.md` Steps 1-3 and does them by hand, without Step 4 (no session starts). Output: the Step 3 plan table, the waiting list, the skipped list.

Clean when:
- No child asks for a repo (each maps to exactly one).
- Waiting list empty (no `Blocks` between siblings).
- Every skip has an expected reason (backlog, spike, slice Story, merged PR).
- Test Strategy Stories kept out of the run.
- Wave-1 children have no "Builds on" an unmerged sibling.

Anything else: fix the ticket and dry run again. Post the plan table on the Tickets note.

Then one final summary to Leonardo, the only message he gets:
- Epic ready for wave 1: wave list, human prerequisites still open.
- Decisions made: one line each, ticket key, decision, reason. He reverses any after the fact.
