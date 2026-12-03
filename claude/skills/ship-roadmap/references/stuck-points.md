# Stuck points the skill prevents

History, for whoever edits the skill. Not needed to run it.

| Past run | Step that prevents it |
|---|---|
| Every phase needed an owner push | Plan file drives the run; bots decide; Owner list is the only human queue |
| 11 of 12 tickets could not go In Progress (no Story Points) | Step 3 Jira gates set before code |
| Test Strategy filled at the end | Step 3 Test Strategy column |
| Work left uncommitted, PRs late and draft | Step 4.1 ready PR rule |
| Review blockers after PR open; env var missing in chart repos | Step 4.1 worker owns PR to green; step 3 Builds on order |
| deploy-hold on a train, frozen queue, chore commit cut no release, web build OOM | Step 3 Release path; step 4 release path stuck list |
| Product copy not approved | Step 5 calls |
| Agents killed by RAM | No local runs (worker spec), start a worker only when free RAM is above 6 GB |
| Long tail of production checks, unsent messages | Step 3 Signal + Done bar; step 7 |
| Coordinator context overflow | Plan file as state, one worker per stage, Context section |
| Run stalls between merge, train and production | Step 4 wakes and daily restart |
| Test Strategy row or Signal that could not be run or read (no staging event, OTA reach 0.39%, 48 h zero on a rare error) | Step 3 "Can it run" |
| Worker stopped before typing test credentials | Step 4 hosts line in the spec |
| Wakes fired in Home Chat; tickets closed without a signal that came the next morning; tickets of one repo queued behind each other's trains | Step 4 `--runs-in chat:<id>`; stage D next-morning read; step 3 waves across repos |
