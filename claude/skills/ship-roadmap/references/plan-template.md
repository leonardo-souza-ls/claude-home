# Run folder templates

Run folder: `~/Projetos/Lawnstarter/home/work/ship-roadmap/<board>-<YYYY-MM-DD>/`. Files: `plan.md`, `gaps.md`, one `<KEY>.md` per ticket. Copy the blocks below. No cell stays empty: write `n/a` and why.

## plan.md

```markdown
# ship-roadmap <board> <YYYY-MM-DD>

Run chat: <chat id>. Maestro item: <n>. Inputs: STOP_AFTER=<..> ONLY=<..> MAX=<..>.

## Tickets

| Key | Repo | Wave | Builds on | Points | Flag | Release path | QA | Hosts (B, C) | Signal | Status |
|---|---|---|---|---|---|---|---|---|---|---|

## Can it run (one row per Test Strategy row and per Signal)

| Key | Row or signal | Runs on | Proof it can run there | Names read from a real event | 30 day daily counts | Reach of the change | Verdict |
|---|---|---|---|---|---|---|---|

## Trains

| Repo | Train PR | Tickets on it | Held since | Staging check | Released |
|---|---|---|---|---|---|

## Timings

| Key | Stage | Start | End | Result | Link |
|---|---|---|---|---|---|

## Waiting (not shown to owner)

| Key | Can start on | Why |
|---|---|---|

## Drafted messages (owner sends)
```

Column rules:
- Jira gates and Test Strategy are done when Status leaves `Triage`: Story Points, Production verification steps, Component, Delivery Team, Bug Classification on Bugs (`Jira.md` field ids), move to Ready for Dev, then assignee = current user (the move clears it). Test Strategy through `/ls-eng:fill-test-strategy <KEY> --non-interactive`, then the auto template written back with the answers nested (`Orchestration.md` worker spec template).
- Repo: one per ticket. Two repos: split (skill `epic-prep` check 1).
- Builds on: `Builds on PE-X`, as in `epic-prep` check 5. Chart, config and env var changes first; code that reads them after; metrics and dashboards last.
- Flag: yes or no. Yes: bot creates it OFF in every environment (`epic-prep` check 11) and reads it back before the first PR that reads it merges. Same for a new config key or env var. A plan that says "behind a new flag" sets this to yes.
- Release path: from skill `ship-pr`: train, Staging queue, library release, merge method, commit type that cuts a version (`fix:` or `feat:`) and, when no release is wanted, a type the repo's commitlint allows (`Repo-Notes/<repo>.md`; some refuse `chore:`). Traps from `Repo-Notes/<repo>.md`.
- QA: runbook on the PR devbox, or the PR preview when the repo has no devbox (`Testing.md`). Marks: `web-guided` (slow, about 200k tokens), `mobile-not-run`, `sql-blocked` (pick seeded scenarios).
- Hosts: exact hosts for stage B and stage C (skill `staging-qa`, `references/staging-map.md`). PR preview hosts come from the PR's Cloudflare comment, never from a name pattern.
- Signal: the one production signal that means Done (`Autonomy.md` Done bar), from a source `Repo-Notes/<repo>.md` says the repo emits (Cust Web and signup-web send no Datadog RUM). Segment event or database signal: name the read path proven in step 0 (`preflight`, analytics row) and a fallback signal that needs no warehouse (flag state, sign-in or error level), since warehouse rows lag up to hours.
- Status: Triage, Waiting, Planned, PR, Merged, Staging, Released, Done, Owner.

Can it run, how to fill it:
- Runs on, Proof: the row can be done on that environment with what exists there. Needs an event staging cannot produce, or belongs to another ticket: rewrite it or move it there.
- Names: tool, tag, `client.name`, Sentry release format and host come from a current production or staging event, never from the ticket text.
- 30 day daily counts (error signals): fires on fewer than half the days = rare failure, so no "zero for N hours" signal.
- Reach (app signals): from `Repo-Notes/<repo>.md`, how the change reaches users (OTA or store) and the share of production traffic that takes it. Low share: Done bar "app version rollout" in `Autonomy.md`.
- "Equal to production" checks compare against the master build, not live (per-build hashes differ).
- Workflow change: a PR run uses master's copy of a workflow called `@master`. Proof is a temporary commit that points `uses:` at the local file (reverted), or the first run after merge.
- Verdict: `ok`, `rewritten`, `moved to <KEY>`, `rare failure`, `deploy proof`.

## <KEY>.md

Triage report first, then one block per stage, appended by that stage's worker. The same block is what Maestro sends to Escriba as the stage capture.

```markdown
## <KEY> stage <A|B|C|D> <start> to <end>
- Result:
- Link: <PR, train, evidence>
- Decisions: <who decided what, why>
- Stale in the ticket:
- New repo facts:
- New skill gaps:
```

## gaps.md

From the first gap on. Maestro's item comments are not the record.

```markdown
| # | Stage | Gap | Fix state |
|---|---|---|---|
```

## Close package (to Escriba, before any note is deleted)

Final state per ticket; precedents in general form; repo facts; follow-ups with dates; evidence numbers; `gaps.md` with fix state.
