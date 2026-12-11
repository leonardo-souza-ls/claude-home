---
name: preflight
description: Check the machine and logins before the first Orca worker of the day, so blockers come in one list and not one at a time mid-run. Use before starting the first worker of a day, before a bug playbook run, or when a worker stops on MFA, Atlassian, GitHub or RAM.
---

# Preflight

Run every check, then report once. Do not stop at the first failure. Pass: one line. Fail: one line per blocker with the fix command, and who runs it.

Run every check from an LS folder (`~/Projetos/Lawnstarter/...`): outside one, `gh`, `aws` and `claude` use the personal setup.

| Check | Command | Fix |
|---|---|---|
| AWS MFA (devbox) | `aws sts get-caller-identity --profile mfa --query Arn`: must be the delivery team IAM user (`:user/`), not an assumed role (`:assumed-role/`, production role sessions are refused by delivery-team-eks). Or run skill `ls-eng:devbox` `preflight.sh` (ends with `kubectl auth can-i get pods` on delivery-team-eks-cluster) | Leonardo gives the code. Maestro runs `~/Projetos/Lawnstarter/home/bin/aws-mfa-credentials <code>` (any folder; writes the LS state dir). |
| Atlassian plugin signed in | `claude mcp list` shows `plugin:atlassian:atlassian` connected | Leonardo: `/mcp` in a Claude Code session |
| GitHub (LS account) | `gh auth status` run from an LS folder shows `leonardo-souza-ls` | Wrong account: run from an LS folder (vault `How-I-Work/Machine-Separation.md`). Logged out: Leonardo runs `gh auth login` in an LS folder |
| Chrome paints (any browser row, BrowserStack) | One Chrome MCP screenshot of a new tab returns an image | Window minimized or hidden: workers use the headless Chrome fallback (`Orchestration.md` worker spec template, Browser). Leonardo restores the window only if a row needs his signed-in Chrome |
| RAM headroom | `free -g`: available above 6 GB | Wait until it is, then start the worker |
| Production analytics read (plan has a Segment event or database signal) | One `select 1` through brain `run_query_metric` (needs VPN); else Metabase open and signed in in Chrome (vault `How-I-Work/Analytics-Read-Path.md`) | Leonardo: VPN up, or sign Metabase in (bots never click a Google sign-in) |
| ls-eng current | `claude plugin list` version against the marketplace | `claude plugin marketplace update lawnstarter-plugins && claude plugin update ls-eng@lawnstarter-plugins` |

Skip a check the planned work does not need (no devbox, no MFA check). Research or Jira-only worker: still run Atlassian and GitHub.

No Docker network or golden copy checks: no local Docker or backyard (skill run-tests). Add them back only when Leonardo asks for a local run.
