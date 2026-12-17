---
name: ship-pr
description: How to merge and ship a LawnStarter PR safely - merge method per repo, the api Staging queue, staging occupancy and release trains, rebasing shared branches. Use before any gh pr merge, before merging to master, when a PR is BEHIND or has conflicts, when asked to ship, deploy, merge, rebase or check if staging is free.
---

# Ship a PR

## Merge method

**NEVER use "Rebase and merge" on a GitHub PR** (`gh pr merge --rebase`). It is enabled on every repo except `brain`, so GitHub will happily offer it. Do not use it.

**Pick the merge method from the repo's own recent history, never from habit.** Only `brain` (squash only) and `messaging-api.lawnstarter.com` (no squash) are fixed by settings. The rest, `signup-api` included, allow all three and their history is mixed, so check before merging:

```bash
gh api repos/lawnstarter/<repo> --jq '{squash:.allow_squash_merge, merge:.allow_merge_commit}'
gh api "repos/lawnstarter/<repo>/commits?sha=master&per_page=6" \
  --jq '.[] | "\(.sha[0:8]) parents=\(.parents|length) | \(.commit.message | split("\n")[0][0:70])"'
```

`parents=2` + `Merge pull request #N from …` ⇒ merge commit. `parents=1` + `… (#N)` ⇒ squash.

Squash a PR whose title carries `env:staging` (or another tag): pass `--subject "<clean title> (#N)"` so the tag does not land in the master commit title.

Before any squash merge: the subject, ` (#N)` included, is at most 72 chars (commitlint repos fail master on more). Longer: pass a shorter `--subject`.

| repo | rule |
|---|---|
| `brain` | **squash** — the only method enabled |
| `customer-platforms` | squash (last 12 master commits, 2026-11-26). Pass `--subject "fix: <title> PE-XXXXX (#N)"` (or `feat:`): without a conventional type semantic-release cuts no `web-x.y.z` tag. Deploys still run through the train PR (master to `deployed`) |
| `sales-platform` | squash by convention |
| `messaging-api.lawnstarter.com` | **merge commit** (squash disabled). Train to `deployed` auto-merges in about 5 min: add `deploy-hold` at once if a staging check must come first |
| `api.lawnstarter.com`, `properties-api` | mixed history — check per PR |

`--force` on a push: never. `--force-with-lease` only, and if it's rejected, stop and investigate.

**Bring the branch up to date with the base before asking for (or waiting on) the final approval, and merge right after it.** In `brain` any push after approval dismisses it, even a plain merge of `main` (set by a rule the API does not show). In other repos `gh pr update-branch` may keep an approval while a rebase + force-push drops it under "dismiss stale approvals", but do not count on it: after any push to an approved PR, read `reviewDecision` and ask again if it is gone.

## Staging and release trains

Merging a feature branch to `master` puts it on **staging**. A bot then auto-opens a `master -> deployed` PR (the "train") within ~60s, which is what promotes to production. **Every train auto-merges** (bot `LawnStarterTeam` turns auto-merge on within ~1 min; verified on GitHub 2026-11-26), so merge to `master` = production in about 3 to 15 min unless you hold the train. Staging holds one change at a time. **How you get your turn differs per repo:**

| repo | staging lock | train to prod |
|---|---|---|
| `api.lawnstarter.com` | **Staging queue** (cloudops-agent), required check on `master`. `/ls_queue` retired. | auto-merges ~5 to 10 min after merge |
| `signup-api` | no queue yet; check open trains (git layer) | auto-merges (since 2026-10-29) |
| `customer-platforms` | `/ls_queue` in `#customer-platform-staging` (`C0B343MM3TK`), human holder (not re-checked 2026-11-26) | auto-merges ~9 to 12 min after it opens (since 2026-11-12). Extra required check `require-store-release-ack` |
| `sales-platform` | check open trains (git layer) | auto-merges ~8 to 11 min after it opens (since 2026-11-11) |
| `admin.lawnstarter.com` | check open trains (git layer) | auto-merges ~3 to 8 min after it opens (since 2026-11-11) |
| other repos | check open trains (git layer) | not checked: look at the last trains before you trust it |
| `com.lawnstarter.pros` | none: merge to `master` = production (OTA ~20 min, native via EAS). Validate on the PR devbox, not staging. | n/a |

### api.lawnstarter.com: the Staging queue (live 2026-11-09, Confluence 6866534405)

Never click **Merge** on an api feature PR. Join the line instead:

```bash
gh pr ready <n>                     # drafts are never queued
gh pr merge <n> --auto --merge      # GitHub merges when it is your turn + checks green
```

- **The queue merges without re-running CI on fresh master.** A PR that changes a constructor or method signature: before `--auto`, `git fetch origin && git merge origin/master`, grep `app/` and `tests/` for every `new <Class>(` and call of what changed, fix hits in the PR, and wait for green CI on that head. Other PRs merged after your CI can turn master red otherwise.
- **No human approval needed** (verified 2026-11-24): `master` ruleset has `required_approving_review_count: 0`, no required reviewers. Still required: all review threads resolved, required CI checks, "Production rollout gate", "Staging queue". An empty `reviewDecision` is not a blocker; don't stop to ask for a reviewer. All checks green, `mergeStateStatus` BLOCKED and no "Staging queue" check on the PR: it is not queued yet, turn auto-merge on. Check: `gh api repos/lawnstarter/api.lawnstarter.com/rules/branches/master`.

- The PR's **"Staging queue"** check shows your place in line. Board: `#api-staging` (`C09MNNK3737`), CloudOps Bot post `Now: … · Line: …`.
- Leave the line: turn auto-merge off or convert to draft. Drafts are never queued. If the head PR does not merge within 30 min of its turn (checks still red), the queue requeues it and moves on.
- Labels on api PRs (cloudops-agent reads them; they may not exist as repo labels yet, create on first use if GitHub asks):
  - `staging-check` on your **merged** PR: holds the staging queue on your change up to 60 min (next PR waits). It does **not** hold the train: the train can still reach production minutes after merge.
  - `staging-hold` on any **open** PR: takes staging without merging (QA, testing another service). Ping at 90 min, released at 2 h.
  - `staging-priority`: P1/P2 fixes jump the line, even while master is red. Real P1/P2 only.
- Master red ⇒ queue pauses and pings whoever merged. E2E failures go to `@pe-qa`, the rest to CloudOps.
- PR stacks: each PR waits its own turn. Squash the stack or ping CloudOps first.
- Release-PR labels (train, `master -> deployed`): `deploy-hold`, `migration-hold` / `migrations-approved` (required when the release has migrations), `deploy-fix` (revert allowed while prod rollout degraded), `skip-staging-gate` / `promote-staging-full` (hotfix escape hatches). Prod is still canary + "Production rollout gate".
- Staging dropped Argo Rollouts on 2026-11-09 (plain rolling deploys). Prod unchanged.

### Check staging before production (any repo with an auto-merge train)

The train merges when its required checks pass: `Staging release completed`, `Deploy hold`, `Production rollout gate` (same three on api, signup-api, sales-platform, admin, customer-platforms). Label `deploy-hold` on the **train PR** fails the `Deploy hold` check on purpose (expected, never report it as a failure), so production waits. Remove the label and the train merges on its own in 1 to 10 min; `mergeStateStatus` reads BLOCKED with all checks green until it does. Seen working: api train 32869 (2026-11-25), sales-platform train 1676 (2026-11-24, held 44 min).

```bash
R=lawnstarter/<repo>
# right after your PR merges: the train opens within ~60 s, poll until it exists
T=$(gh pr list --repo $R --state open --base deployed --json number --jq '.[0].number')
gh pr edit $T --repo $R --add-label deploy-hold            # production waits
gh pr checks $T --repo $R | grep 'Deploy hold'               # must read fail; success = labeled run cancelled by concurrency: rerun it (gh run rerun <id>) and check again
# wait for the staging deploy of your merge SHA (gh run list --branch master), then run the staging check
gh pr edit $T --repo $R --remove-label deploy-hold         # on pass, and only when every check but Deploy hold is success (none pending): train goes on its own
```

- Add the label fast: the shortest trains merge in under 3 min (admin).
- The label alone does not hold: `Deploy hold` can stay success when the labeled gate run is cancelled by concurrency. Confirm it reads fail before you rely on the hold.
- Train that carries other authors' commits: once our staging check passed, remove our hold (and api `staging-check`) and leave the train free, even when their checks are pending or red; it merges when they fix their part (Leonardo, 2026-12-14). Never add a hold to such a train. So a shared train can reach production before our staging check runs: the pre-merge devbox pass is the gate, and the staging check becomes a post-deploy watch (a failure there means a revert PR, not a held train).
- Train with only our commits: a pending required check when the hold comes off lets a foreign merge join the train and restart its CI: put the hold back.
- A train already on a `deploy-hold` you did not set (another run sets it under the same account): do not merge into it and never remove that hold. Wait for it to merge.
- api only: also `staging-check` on your merged PR, so the Staging queue keeps staging on your commit. Remove it with the hold.
- On fail of our own staging check: keep `deploy-hold`, tell Leonardo. The train carries every commit merged since the last one, so do not hold it longer than the check needs.
- Check a repo yourself: `gh api repos/lawnstarter/<repo>/issues/<train>/timeline --jq '.[] | select(.event|test("auto_merge|merged|labeled")) | "\(.created_at) \(.event) \(.label.name // "") \(.actor.login)"'`.

### Staging occupancy on repos with no Staging queue (customer-platforms, sales-platform, admin, signup-api, others)

Before merging a feature PR to `master`, staging must be free on BOTH layers:

1. **Git layer** — an open `master -> deployed` PR means a train is in flight:
   ```bash
   gh pr list --repo lawnstarter/<repo> --state open --base deployed \
     --json number,title,createdAt,mergeStateStatus,reviewDecision
   ```
   Non-empty ⇒ **wait** (it clears itself in minutes now that trains auto-merge; an older open train is held or red). Empty ⇒ free.
2. **Human layer** (`customer-platforms` only) — someone may hold the env via the `/ls_queue` bot (`Lawnstarter SlackBot v2`) in `#customer-platform-staging`. Check for a **Holder**; the channel topic also shows it. Claim is `/ls_queue ack` within 5 min of being next up; releasing hands off to **Next up**. Other repos may join the queue later; re-check `#pe` announcements before trusting this row. No `master -> deployed` train open: skip the `/ls_queue` turn and merge the PR once green and verified (no ask to Leonardo).

After `update-branch`, `mergeStateStatus` can read BLOCKED with every check success and no review needed: `gh pr merge` goes through, do not stop on it.

Also confirm no CI is mid-flight on the PR itself (`gh pr checks <n>` ⇒ zero `pending`). Merging a train to `deployed` re-triggers `Build and Deploy` across every open PR branch, so a wave of running jobs right after someone else's train lands is normal — wait it out.

**Do not trust `pr-status-bot` comments.** They read `❌ Blocked by #NNNN` / `✅ Ready for review`, but **drafts never get a refreshed verdict**, so a draft PR can carry a stale "Blocked by" pointing at a train that merged days ago. Always determine occupancy from the live `--base deployed` query above.

Notification channels (informational, not the lock):
- `#pe-release-checklist-notify` (`C019AJHBFV4`) — new PR opened, incl. trains; carries the **QA Verification** buttons
- `#pe-releases-notify` (`C019AJJCHUN`) — train merged/released; carries the **Observability Verification** buttons

Those buttons are human sign-offs (the observability one attests to ~15 min of Datadog/Sentry watching). **Never press them on the user's behalf, and never remind me to press them** (no "press the QA/Observability button", "click the sign-off button" or similar in to-do lists, next steps or recaps). I handle them myself.

## Rebasing a shared branch

Before rebasing a shared feature branch, check divergence: `git status -sb` showing `[ahead N, behind M]` with both non-zero means local and remote each hold unique commits. Reconcile by **patch content** (`git range-diff`, `git log --cherry-mark --left-right`), never by commit hash — a rebase rewrites hashes, so "remote-only" commits are usually just the pre-rebase versions of your own work.

A green test suite does **not** prove a rebase lost nothing: a deleted test still passes everything that remains. After rebasing a deletion-heavy branch, diff the set of `it(...)` / test names between the old remote tip and the new HEAD.

Never `git worktree add <path> <branch>` for a branch already checked out elsewhere — git refuses, and that silently kills scripted/agent work. Check `git worktree list` first; branch worktrees live under `~/Projetos/Lawnstarter/_worktrees/<TICKET>/<repo>`.
