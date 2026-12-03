---
name: staging-qa
description: Dev-QA a PE ticket or PR on staging end to end, collect before/after evidence (curl headers, screenshots, console, network, Sentry/Datadog links, video), write a verification report and attach everything to the Jira ticket. Use when Leonardo says "QA this on staging", "test PE-XXXXX in staging", "verify this PR is working", "grab evidences for the ticket", or "follow the test strategy for PE-XXXXX". Personal local skill.
---

# Staging QA: verify a ticket or PR on staging and attach evidence to Jira

Input: a PE key (`PE-82783`), a PR URL, or both. Optional flag `test-strategy` = also walk the
Test Strategy subtask scenario table row by row. Output: a Jira comment (Markdown to ADF) plus
attachments: numbered screenshots, raw header files, `<KEY>-staging-verification.md`, optional GIF.

**Runbook first.** For a normal ticket or Epic QA (app screens, API calls), use the team runbook: skills `ls-eng:runbook-create` then `ls-eng:runbook-execute`, with the answers in vault `How-I-Work/Testing.md` ("QA runbook"). It writes the cases, runs them, attaches the evidence and moves Jira. Use the steps below only for what it does not cover: edge and infra checks (headers, cache, Cloudflare, bundle content), before/after proof against the old build, third-party consoles, Sentry or Datadog links, or a case the runbook left BLOCKED. Steps 1.4, 1.5 and 2 (train, merge state, deploy) apply to both paths.

Rules that never bend:
- Order: PR devbox first (pre-merge), staging after merge. Never a local backyard, Docker or test run.
- Evidence-based only. Never write "works" for a step you did not run this session.
- Say plainly what could NOT be tested and why. A finding that the fix cannot fire is a result, not a failure of the QA.
- Never change ticket status by hand unless asked (the runbook path moves it to In QA itself). Never press QA/Observability buttons in Slack.
- Never use Atlassian MCP `add_jira_comment` for the report. It posts markup as raw text. Use the brain CLI (step 8).
- Staging logins: `~/.claude/CLAUDE.md` has them. Never ask.
- Needs a logged-in third-party console (Cloudflare, Datadog, Sentry, GitHub, Flagsmith, Metabase) that no MCP covers, or where the MCP falls short? Use the Chrome MCP. Leonardo's Chrome is already signed in with his Google account. Read only: screenshot the evidence, never log out or change settings there.
- Brain root: `/home/leonardo/Projetos/Lawnstarter/brain`. Repos: `/home/leonardo/Projetos/Lawnstarter/<repo>`.

## Step 1. Read the contract

1. Ticket: `mcp__atlassian__read_jira_issue` on the key. Pull description, acceptance criteria, components, status.
   Also `python3 scripts/jira/jira_ticket.py verify-ticket --issue <KEY>` (from brain root) for `prod_verification`.
2. Test Strategy subtask key: `python3 scripts/jira/jira_ticket.py ts-subtask --parent <KEY> --dry-run` prints `ts_subtask`. Read it with `read_jira_issue`. In `test-strategy` mode every scenario row becomes one evidence item.
3. Fix PR (from ticket links or the given URL): `gh pr view <n> --repo lawnstarter/<repo> --json title,body,state,mergedAt,mergeCommit,files`. Extract **What changed**, **How to test**, **Behavioral Spec** scenarios. Each How-to-test step and each scenario becomes a checklist row.
4. Train: `gh pr list --repo lawnstarter/<repo> --state open --base deployed --json number,title,mergeStateStatus`. Note it in the report. Do not merge it. Every train auto-merges 3 to 15 min after it opens (api, signup-api, sales-platform, admin, customer-platforms), so staging QA before production is a race. Put `deploy-hold` on the train PR right after merge and remove it on pass (skill `ship-pr`, "Check staging before production"). On api, `staging-check` on the merged PR holds only the staging queue, not the train. `staging-hold` on an open PR gives a session without merging (2 h max).
5. If PR not merged to master yet: stop. Staging only shows master. Test on the PR devbox first (skill `ls-eng:devbox`; frontends: `env:devbox` in the PR title). PR preview against staging only when the repo has no devbox (see its vault Repo-Notes) or the devbox cannot run the scenario.

## Step 2. Locate staging and the deploy

Read `references/staging-map.md` for hosts, deploy workflow names and hints per repo.

```bash
gh run list --repo lawnstarter/<repo> --branch master --limit 15 \
  --json databaseId,workflowName,status,conclusion,headSha,createdAt \
  --jq '.[] | "\(.databaseId) \(.status) \(.conclusion) \(.headSha[0:8]) \(.workflowName)"'
```

Find the runs for the merge SHA. If the deploy run is still `in_progress`, go to Step 3 first (before evidence), then poll every 30 s (max ~10 min) until `completed success`. If it fails, report it and stop.

## Step 3. BEFORE evidence (only while the old build is still live)

Cheap and very convincing. Reproduce the bug on staging with the pre-fix build:
- curl headers / bodies for the exact URLs in How-to-test.
- One Chrome screenshot of the broken state (Chrome MCP, rule below).
- Save anything the after-test needs from the old build (old bundle, old chunk names, old response).
Skip if the deploy already finished. Say so in the report.

All artifacts go to `/tmp/<KEY>/`. Names: `01-before-<what>.png`, `02-after-<what>.png`, `before.txt`, `after.txt`.

## Step 4. AFTER evidence, one row per checklist item

For every How-to-test step, Behavioral Spec scenario, and Test Strategy row. Never close the Test Strategy subtask while a row has no live result with evidence: a row not run makes the check partial.

| Layer | Tool |
|---|---|
| HTTP headers, status, body, cache | `curl -sI` / `curl -s -D -`, tee into `/tmp/<KEY>/after.txt` with the command echoed above each result |
| Page rendering, console, network, storage | Chrome MCP (`mcp__claude-in-chrome__*`): `navigate`, `read_page`, `javascript_tool`, `read_console_messages`, `read_network_requests`, `computer` screenshot. Firefox DevTools MCP only for a step Chrome cannot do |
| Request blocking, redirects, cache clear (Chrome cannot: Firefox fallback) | `references/firefox-tricks.md` (about:config tab gives parent-process `Services`) |
| LawnStarter staging apps (Sales Tool, Admin, My) | Chrome with the dev-login flow (skill `staging-login`) |
| Third-party consoles: Cloudflare dashboard (Pages deployments, worker logs), Datadog UI, Sentry UI, GitHub Actions logs, Flagsmith, Metabase | Chrome MCP (`mcp__claude-in-chrome__*`), already logged in as Leonardo. Load tools in ONE `ToolSearch` call, `tabs_context_mcp` first, open a new tab, `computer` screenshot, `get_page_text` for values. Save the console URL in the report |
| Mobile app (iOS, Android) | BrowserStack in Google Chrome through the Chrome MCP, account `pe-team-lavender@lawnstarter.com`, login in vault `Secrets/Browserstack.md` (never copy its value anywhere). Never a local emulator |
| Multi-step flows worth showing | Chrome `gif_creator` or Chrome screenshot series |
| Bundle really contains the fix | curl the entry bundle, grep for a marker string from the PR (storage key, tag value, function name) |
| Backend (api, signup-api) | Runbook path, api lane (`--throwaway`). By hand: GraphQL/REST curl against `dev-api` / `dev-signup-api` |
| Errors / events | `mcp__sentry__search_events` with `environment:staging`; Datadog MCP logs/RUM for staging; save the Sentry/Datadog link in the report |

Every screenshot: PNG at viewport 1440x900 or larger with device scale factor 2, taken in Chrome (Chrome DevTools `Page.captureScreenshot` format png after `Emulation.setDeviceMetricsOverride`, or Chrome MCP `computer` screenshot with no `scale`). Never JPG, never downscaled. Every screenshot: numbered, descriptive filename, taken after the state settled (wait 3-6 s). Read each screenshot back once to confirm it shows what the name says.

Test on every brand host the PR touches (LawnStarter, LawnLove, HomeGnome) when the change is per-host (edge, build, config). One brand is enough for pure UI logic; say which.

## Step 5. Dig when a scenario cannot be triggered

If a scenario cannot be made to happen in staging, find out why before writing "not testable":
- read the deployed bundle or the running code path, not the PR description
- check whether the code path is reachable (in-chunk imports, flag off, data missing, env-only)
- one paragraph in the report: what blocks it, the evidence, and the suggested follow-up
This is often the most valuable line of the whole QA.

## Step 6. Write the report

`/tmp/<KEY>/<KEY>-staging-verification.md`, sections in this order:
1. Header: fix PR, merge SHA, train PR, deploy run link, hosts checked, timestamps (UTC).
2. Before (bug reproduced) with raw headers or screenshot refs.
3. After: table with one row per check (request or action, expected, observed, evidence file).
4. Scenario results: Behavioral Spec / Test Strategy rows, pass / fail / not observable.
5. Findings and surprises.
6. Not tested and why. What is left (prod check after the train, AC follow-ups, `prod_verification` line).

Then `/tmp/<KEY>/comment.md`: same content, shorter, Markdown only (headings, bold, tables, fenced code, bullet lists all convert to ADF). Reference attachments by their prefixed filename (`PE-XXXXX-02-after-....png`). Template: `references/comment-template.md`.

## Step 7. Attach

```bash
cd /home/leonardo/Projetos/Lawnstarter/brain
python3 scripts/jira/jira_ticket.py attach --issue <KEY> --name-prefix <KEY> \
  --file "/tmp/<KEY>/0*.png" --file "/tmp/<KEY>/*.gif" \
  --file /tmp/<KEY>/<KEY>-staging-verification.md \
  --file /tmp/<KEY>/before.txt --file /tmp/<KEY>/after.txt
```
Globs with no match are skipped, not fatal. Check the JSON `uploaded` list matches what you meant to send.

## Step 8. Comment

```bash
python3 scripts/jira/jira_ticket.py comment --issue <KEY> --body-file /tmp/<KEY>/comment.md
```
Verify: `GET /rest/api/3/issue/<KEY>/comment/<id>` body has `heading`/`table`/`bulletList` nodes, not one giant paragraph. If a bad comment was posted, delete it via `jt._api("DELETE", "/rest/api/3/issue/<KEY>/comment/<id>")` and repost.

## Step 9. Close out

- Day log: append 1-2 bullets to `~/Projetos/Lawnstarter/home/vault/Journal/day-log/YYYY-MM-DD.md` (`- HH:MM [repo] ...`).
- Firefox fallback used: remove any observers you installed (close the about:config tab or `removeObserver`). No prefs were changed, say so.
- Final message: card with verdict per layer, findings, attached files, what is left (prod curl after train, Sentry watch window, ticket status untouched).

## Error handling

- Ticket has no PR link and none given: ask for the PR. Do not guess from branch names.
- PR merged but no master run for the SHA after 5 min: check `gh run list --workflow` names in `references/staging-map.md`; report the gap.
- Staging host down or 5xx: record the failure with timestamp and cf-ray, do not retry more than twice, report.
- Chrome MCP not connected: fall back to curl for HTTP layers; say the browser layer was reduced.
- Chrome MCP tab lands on a sign-in page for a third-party console: stop and tell Leonardo which service needs a fresh login. Never type credentials.
- Sentry query builder rejects the query: use natural language ("individual error events in environment staging in the last hour, return timestamp, title, url") instead of tag syntax.
- Jira attach rejects a file (size > 10 MB): compress or split the GIF, note it in the comment.
