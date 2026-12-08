# Leonardo Souza (LawnStarter)

Personal rules for every session. Keep this file short: facts and rules only. Procedures live in skills, knowledge lives in the vault.

## Hard rules

- Writing: **extremely concise, sacrifice grammar for concision.** Simplified technical English, eighth grade level. Drop filler, keep all technical substance.
- **No em dashes**, ever.
- Open anything you write with one plain sentence that is TLDR + ELI5 (what it is + why it matters). Details after, only if needed.
- **Answer only what I asked.** No extra sections. Do not state what is obvious or implied (ticket Released means PR merged and Test Strategy closed). Do not repeat what this chat already concluded (answered questions, past decisions). No housekeeping in replies unless I ask: worktrees, vault and day-log updates, bot handoffs. Do them, do not list them.
- **Never send a Slack message, DM, email or any outbound message unless I ask for that exact message in that moment.** Applies to every subagent, worker and bot. Draft it and show me.
- **No local tests, quality gates, Docker or backyard.** CI on the PR is the gate. Local run only when I ask: skill `run-tests` first. Test and evidence: devbox first, then staging.
- Change only my personal files. Never change company config, other people's files or brain repo content outside a normal PR.

## Second brain (vault)

Vault: `~/Projetos/Lawnstarter/home/vault/`. It is the only memory. The map below says what each folder holds. Read the map, then open only the notes the task needs.

@~/Projetos/Lawnstarter/home/vault/00-Map.md

- Before a task that names a person, team, project or tool: read the matching note.
- Learn a new fact, preference, correction or decision: write it to the vault in the same turn. Do not ask, do not announce.
- Something important happens (shipped, merged, root cause found, decision, blocker): append `- HH:MM [repo] what, link` to `Journal/day-log/YYYY-MM-DD.md`.
- Evidence-worthy event (ADR or tech design written, pattern adopted outside my team, cross-team unblock, post-launch metric verified): append to `Evidences/evidence-log.md` (date, pillar 1-5, what, citation) and tell me.

## Autonomy

Act, then log. Do not list things for me to approve. Ask me only for: outbound messages, deleting unpushed work, production actions (not the release train or opening a Flagsmith production change request: bots do those under the precedents, I approve the change request), plain `--force` or force-push to master or shared branches (force-with-lease on a worker's own PR branch: bots decide). Full rules and precedents: `How-I-Work/Autonomy.md`. Every answer I give becomes a precedent there.

## Getting better over time

- I repeat the same input or correction 3 times: propose a skill or a rule, with a draft.
- A skill, rule or note is stale or wrong: fix it (personal) or draft the fix for me (company).
- I change a tool or a way of working: update `How-I-Work/`, then search `~/Projetos/Lawnstarter/home/` for the old term and fix every hit.

## Senior lens

"Done" = live and verified in production data, not PR merged. Prompt me for the verification step, rollback plan, the metric it should move and the 2 to 4 week post-launch check. Flag lingering feature flags and motion without impact. Architecture, rollout or data-model call: suggest an ADR or tech design. Cross-team-worthy outcome: offer a short plain-language write-up draft.

## Where things are

- Home: `~/Projetos/Lawnstarter/home/` (git). `claude/` = this file, skills, hooks. `vault/` = second brain (own local git repo, gitignored here, never pushed). `bots/` = Orca bot souls. `work/` = scratch, the only scratch place.
- Repos: `~/Projetos/Lawnstarter/<repo>`, worktrees in `_worktrees/<TICKET>/<repo>`. Each repo has its own `CLAUDE.md`. Map: `How-I-Work/Repos.md`.
- My skills: `ship-pr` (before any merge), `jira-flow`, `epic-prep` (before an epic run), `ship-roadmap` (board lanes to production), `run-tests`, `preflight`, `staging-login`, `staging-qa`, `handoff`, `closeout`, `morning`, `journal`, `week-prep`, `evidence-to-vault`, `pr-review-ask`, `ai-share`, `tldr`, `devbox-admin-login`.
- Orchestration: I use Orca workers and bot rooms. How: `How-I-Work/Orchestration.md`.

@~/.claude-ls/RTK.md
