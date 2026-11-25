---
name: pr-review-ask
description: Write a tiny TLDR+ELI5 paragraph for a PR, put it on top of the PR body, and ask for review in Slack with the @lavender-eng tag
disable-model-invocation: true
argument-hint: <pr-url | owner/repo#123 | 123> [--channel C0XXXXXXX] [--yes]
allowed-tools: Bash, Read, Write, mcp__claude_ai_Slack__slack_send_message, mcp__claude_ai_Slack__slack_read_channel
---

# pr-review-ask

Turn a PR into a review request in three moves: write one small paragraph that combines a TLDR and an ELI5, prepend it to the PR body, then post the PR to the review channel as a thread (parent = PR title link, reply = team tag + paragraph). Personal local skill.

## Input

`$ARGUMENTS`:

- A PR URL (`https://github.com/lawnstarter/signup-api/pull/3931`), `owner/repo#123`, or a bare number. Bare number means the repo of the current directory (`gh repo view --json nameWithOwner`).
- `--channel C0XXXXXXX` overrides the Slack channel. Default `C0BCR1K7FAM` (`#delivery-service-pr-review-notify`).
- `--yes` skips the paragraph confirmation.
- Empty: ask for a PR link and stop.

Defaults:

| Thing | Value |
|---|---|
| Slack channel | `C0BCR1K7FAM` |
| Team tag | `<!subteam^S08F5NM9QHH>` (`@lavender-eng`) |
| Day log | `~/Projetos/Lawnstarter/home/vault/Journal/day-log/{YYYY-MM-DD}.md` |

## Steps

### 1. Fetch the PR

```bash
gh pr view <num> --repo <owner/repo> --json title,body,url,files,additions,deletions
gh pr diff <num> --repo <owner/repo> | head -400
```

Read the body's "What was changed" or equivalent section plus the diff head. Enough context to say what changed and why it matters. Do not read the whole diff on big PRs.

### 2. Write the paragraph

Rules, all hard:

- 3 to 4 short sentences, about 50 to 70 words total. One paragraph.
- Sentence 1: what the change does in plain words (the ELI5). Sentence 2: what was wrong before. Sentence 3: what happens now. Optional sentence 4: what stays the same or the user-facing safety net.
- Never start with "PR 1234" or "This PR". Start with the verb or the system name (`Makes signup-api notice when...`).
- Eighth grade reading level. Plain words over jargon. At most two code spans (metric names, flags, functions) and only when the reader needs them.
- No em dashes. No bullet points. No headers.
- Keep the user's language (Portuguese in, Portuguese out).

Reference shape (from PE-77198):

> Makes signup-api notice when Segment silently drops a customer profile update. Before, failed sends returned `false` but never threw, so retries never fired and drops went unlogged. Now it throws, logs, bumps a `segment.identify.failed` counter, and caps the Segment timeout at 5s instead of forever. Payment links still send even if the profile update fails.

### 3. Confirm (skip with `--yes`)

Show the paragraph alone. Ask: `ok / smaller / edit`. On `smaller`, cut to 2 to 3 sentences and show again. On free-text edits, apply and show again. Proceed only on `ok` or `--yes`.

### 4. Prepend to the PR body

Idempotent. Wrap the paragraph in invisible markers so a re-run replaces instead of stacking:

```bash
gh pr view <num> --repo <owner/repo> --json body --jq .body > /tmp/pr-body.md
```

- If `/tmp/pr-body.md` contains `<!-- tldr:start -->`, replace everything between `<!-- tldr:start -->` and `<!-- tldr:end -->` (inclusive) with the new block.
- Else write the new block, a blank line, then the old body.

Block format:

```
<!-- tldr:start -->
<paragraph>
<!-- tldr:end -->
```

Then:

```bash
gh pr edit <num> --repo <owner/repo> --body-file /tmp/pr-body-new.md
```

Verify with `gh pr view ... --json body --jq .body | head -4`. The paragraph must be the first non-marker line.

### 5. Post to Slack

Check for an existing thread first: `slack_read_channel` on the channel, last 50 messages. If a message already contains the PR URL, reuse its `ts` as `thread_ts` and skip the parent post.

Otherwise send the parent. Message body is exactly the PR title as a link, nothing else:

```
[<PR title>](<PR url>)
```

Then reply in the thread (`thread_ts` = parent `ts`). Message body:

```
<!subteam^S08F5NM9QHH>

<paragraph>
```

Do not add extra text, greetings, or "please review". The tag plus paragraph is the whole message. Do not set `reply_broadcast`.

### 6. Day log

Append one line to `~/Projetos/Lawnstarter/home/vault/Journal/day-log/$(date +%F).md` (create dir and file if missing):

```
- HH:MM [<repo>] PR #<num> (<ticket>, <3-6 word summary>) got TLDR on body top; review ask posted in <#channel> <slack parent link>
```

### 7. Report

One card:

```
┌────────────────────────────────────────
│ 󰗠 DONE
├────────────────────────────────────────
│ 󰊤 PR      : <url> (TLDR on top)
│ 󰋼 Slack   : <parent link>
│ 󰈙 Day log : appended
└────────────────────────────────────────
```

If the thread already existed, say `reused existing thread` on the Slack line.

## Error handling

- `gh` not authenticated or PR not found: stop, print the `gh` error line, do not touch Slack.
- PR body edit fails: stop before Slack. Never post a review ask for a PR whose body was not updated.
- Parent post succeeds but reply fails: retry the reply once with the same `thread_ts`. If it fails again, print the parent link and the paragraph so the user can paste the reply by hand.
- `slack_read_channel` unavailable: skip the duplicate check, post a new parent, and note it in the report.
- Channel is Slack Connect (send rejected): report the error, print the two messages as text for manual posting.
