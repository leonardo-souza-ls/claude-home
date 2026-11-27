---
name: preflight
description: Check the machine and logins before the first Orca worker of the day, so blockers come in one list and not one at a time mid-run. Use before starting the first worker of a day, before a bug playbook run, or when a worker stops on MFA, Atlassian, GitHub or RAM.
---

# Preflight

Run every check, then report once. Do not stop at the first failure. Pass: one line. Fail: one line per blocker with the fix command, and who runs it.

| Check | Command | Fix |
|---|---|---|
| AWS MFA (devbox) | `aws sts get-caller-identity --profile mfa` | Leonardo gives the code. Maestro runs `/home/leonardo/.local/bin/aws-mfa-credentials <code>`. |
| Atlassian plugin signed in | `claude mcp list` shows `plugin:atlassian:atlassian` connected | Leonardo: `/mcp` in a Claude Code session |
| GitHub | `gh auth status` | Leonardo: `gh auth login` |
| RAM headroom | `free -g`; at most 2 code workers running (`orca bot work list`) | Wait for a worker to finish |
| ls-eng current | `claude plugin list` version against the marketplace | `claude plugin marketplace update lawnstarter-plugins && claude plugin update ls-eng@lawnstarter-plugins` |

Skip a check the planned work does not need (no devbox, no MFA check). Research or Jira-only worker: still run Atlassian and GitHub.

No Docker network or golden copy checks: no local Docker or backyard (skill run-tests). Add them back only when Leonardo asks for a local run.
