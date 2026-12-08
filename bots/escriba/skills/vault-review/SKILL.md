---
name: vault-review
description: Daily review of the vault - merge duplicates, turn ticket-specific or one-time notes into general rules, remove Done ticket notes, keep the Map true. Use every work day before the journal, or when Leonardo asks to review, clean or dedupe the vault.
---

# Vault review

Vault: `~/Projetos/Lawnstarter/home/vault/`. Goal: short notes, one fact in one note, general rules and not ticket stories.

## Scope

- Review: `How-I-Work/` (with `Repo-Notes/`), `Me/`, `People/`, `Teams/`, `Projects/`, `Tickets/`, `Decisions/`, `Inbox/`, `Quick Notes/`, `00-Map.md`.
- Never edit: `Journal/`, `Evidences/`, `Templates/`, `Share Ideas/`, `Secrets/` (history or Leonardo's own text).
- Daily run: look only at notes changed since the last run (`git -C ~/Projetos/Lawnstarter/home/vault status --short` and `git -C ~/Projetos/Lawnstarter/home/vault log --since=yesterday --name-only`), plus the notes they repeat.
- Friday run, or when Leonardo asks: full pass over every note in scope.

## Steps

1. Backup first when more than 3 notes will change: `tar czf ~/Projetos/Lawnstarter/home/work/vault-backup-<date>.tgz --exclude=vault/Secrets --exclude=vault/.obsidian vault`. Keep the last 3.
2. Duplicates: the same fact in two notes. Keep it in the note the Map names for it, link from the other with `[[Note]]`. A fact already in `~/.claude-ls/CLAUDE.md` or a personal skill is not repeated in the vault: point to it.
3. Too specific: a rule or gotcha that names a ticket, PR, session, date or person of the case it came from. Rewrite it as the general rule. Drop "verified on", "seen in", corrections of older text and other history. Ticket keys stay only in `Tickets/`, active `Projects/` state and `Quick Notes/Follow Ups.md`.
4. New gotcha for a repo: one line in `How-I-Work/Repo-Notes/<repo>.md`. No new file per incident.
5. Tickets in `Tickets/` whose tickets are all Done (Released alone is not enough): move lasting facts to `Projects/`, `Decisions/` or the repo note, open items to `Follow Ups.md`, then delete the note.
6. Stale: a line about a tool or flow that is retired (check `How-I-Work/Tools.md`). Delete it, keep any general lesson.
7. Prune test for every line: would an agent act worse without it? If no, delete.
8. Secrets: a token or password outside `Secrets/` is moved there, never copied or printed. Tell Leonardo if it is in git history.
9. Check links: no `[[link]]` to a note that is gone (outside `Journal/`). Keep `00-Map.md` true when a folder or note pattern changes.
10. One day-log line with what changed. Nothing changed: no line.

## Do not

- Do not guess if a follow-up is dead. Leave it and list it for Leonardo.
- Do not change company files, skills or bot souls. A needed fix there goes to Auditor.
