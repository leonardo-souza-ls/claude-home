---
name: closeout
description: >
  Resume the current status of a ticket, epic, or task: what was done, what is
  in flight, what is left, and the concrete actions needed to close it out.
  Use when the user asks "where are we", "what's the status", "resume status",
  "what's left", "what do I need to close this", or after orchestrator /
  background-agent runs to consolidate the state of the work. Accepts a Jira
  key (PE-XXXXX), epic key, PR URL, or nothing (infer from session context).
---

# Closeout — task status resume

Produce a single consolidated status snapshot. Evidence-based only — never guess a state you didn't verify this turn.

## 1. Resolve the anchor

Priority order:
1. Explicit argument (Jira key, epic key, PR URL, branch name).
2. Ticket key in the current git branch name (`git branch --show-current`).
3. Ticket/epic being discussed in the current session.
4. If still ambiguous: ask ONE question listing the candidates found.

If the anchor is an **epic**, expand: fetch child issues and run the same analysis per child, then aggregate.

## 2. Gather evidence (parallelize where possible)

- **Jira** — fetch the ticket: status, assignee, subtasks (list them explicitly — QA/Test Strategy subtasks are easy to miss), acceptance criteria, open blockers/links. Use the Atlassian plugin (`mcp__plugin_atlassian_atlassian__*` or `mcp__atlassian__*`), never `mcp__claude_ai_Atlassian__*` (dead v1 SSE endpoint); tool grants must match the exact server prefix.
- **Git** — current branch, uncommitted changes, unpushed commits, branch vs origin state.
- **GitHub** — PRs referencing the ticket/branch (`gh pr list --search`), each PR's review state, unresolved review threads, CI checks (`statusCheckRollup`: filter `(.conclusion // .state)` — StatusContext nodes have `state` only).
- **Session/background work** — running or completed background tasks and agents (TaskList / task notifications), workflows still in flight. Never report a pending agent's result as done.
- **Feature flags** (when relevant) — if the work is flag-gated, note the flag name and whether flipping/removing it is part of closeout.

## 3. Output format

Extremely concise. Fragments fine. All substance, zero filler.

- Answer the question asked. "What is left" gets only what is left.
- Leave out what the Jira status already implies. Released = PR merged, train merged, Test Strategy subtask closed: do not list them.
- Leave out what this chat already concluded (answered questions, past decisions) and housekeeping nobody asked for (worktrees, vault notes, bot handoffs).
- Omit an empty section. Ticket Released: left = production check (Done bar in vault `How-I-Work/Autonomy.md`: one fitting signal, or rare failure closes on clean watch), then 271 Done (`jira-flow`). Ticket Closed (Done) with nothing left: one line, no template.

```
## <KEY> — <title> [<Jira status>]

✅ Done
- <only what the status does not imply, with evidence: production check passed, metric moved>

🔄 In flight
- <open PR + review/CI state, running agent, pending human action + WHO>

⬜ Remaining
- <unmet AC, open subtask, unstarted work>

🎯 To close
1. <concrete ordered action — merge X, resolve N threads, fill Test Strategy subtask, transition to In Review, post PR to #team-lavender-pr-review-notify, flip/remove flag, close subtasks, set resolution>
```

Rules for the 🎯 list:
- Every item actionable and ordered — someone could execute top-to-bottom to reach Closed.
- Mark items the agent can do vs items requiring a human (approvals, Slack `/kickoff`, CODEOWNERS-gated merges).
- Include ticket hygiene only when still open: unclosed subtask, missing transition field (story points, production verification steps, resolution). Follow the workflow chain, no status-jumping.
- If acceptance is NOT actually met, target state is In Review, not Closed — say so.

## 4. Offer follow-up

If the 🎯 list has agent-doable items, end with one line offering to run them. No list, no offer.
