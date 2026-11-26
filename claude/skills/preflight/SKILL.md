---
name: preflight
description: Check the machine and logins before the first Orca worker of the day, so blockers come in one list and not one at a time mid-run. Use before starting the first worker of a day, before a bug playbook run, or when a worker stops on MFA, Docker network, golden copy, Atlassian or RAM.
---

# Preflight

Run every check, then report once. Do not stop at the first failure. Pass: one line. Fail: one line per blocker with the fix command, and who runs it.

| Check | Command | Fix |
|---|---|---|
| AWS MFA (devbox) | `aws sts get-caller-identity --profile mfa` | Leonardo gives the code. Maestro runs `/home/leonardo/.local/bin/aws-mfa-credentials <code>`. |
| Docker network | `sysctl -n net.ipv4.ip_forward` is `1` | Leonardo: `sudo sysctl -w net.ipv4.ip_forward=1` |
| Backyard golden copy (bug playbook on `--env local` only) | `backyard/scripts/instance.sh list` shows the golden copy | Worker: fast-forward `~/working/lawn` checkouts, then `make golden s3=0` |
| Atlassian plugin signed in | `claude mcp list` shows `plugin:atlassian:atlassian` connected | Leonardo: `/mcp` in a Claude Code session |
| GitHub | `gh auth status` | Leonardo: `gh auth login` |
| RAM headroom | `free -g`, and no other api quality gate running (`docker ps`) | Wait, or stop the idle container |
| ls-eng current | `claude plugin list` version against the marketplace | `claude plugin marketplace update lawnstarter-plugins && claude plugin update ls-eng@lawnstarter-plugins` |

Skip a check the planned work does not need (no devbox, no MFA check). Research or Jira-only worker: still run Atlassian and GitHub.
