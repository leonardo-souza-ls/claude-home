---
name: handoff
description: Write or pick up a handoff note in the vault so the next session continues without re-explaining. Use when Leonardo says handoff, done for the day, stopping work, wrap up, or at the start of a session when an open handoff exists for the work at hand.
argument-hint: "[write | pickup] [ticket or topic]"
---

# Handoff

Folder: `~/Projetos/Lawnstarter/home/vault/Handoffs/`. One file per stream of work: `YYYY-MM-DD-<ticket-or-topic>.md`.

## Write

1. One file per stream. If a file for the same stream exists, replace it. Do not stack.
2. Content, short:
   - **Goal**: one sentence.
   - **State**: done, in flight, blocked. PR and ticket links, branch, worktree path.
   - **Next step**: the first concrete action for the next session.
   - **Open questions** and decisions already made (so they are not asked again).
   - **Running things**: Orca workers, loops, monitors that were stopped or left on.
3. Durable facts (decisions, preferences, people) go to their vault notes, not only the handoff.
4. Add one line to today's day-log.

## From a room

A room chat cannot send itself to a new chat (`--chat new` and `--chat <home id>` refused, `--to bot:Maestro` loops back). So:
1. Write the note (Escriba, or Write above). It lists every automation id the room made.
2. From the room: `orca automations create --bot <you> --once --by <now+2m> --runs-in new --name "Pickup <stream>" --prompt "Skill handoff pickup <note path>. You own the run now. Recreate its wakes with --runs-in chat:<your chat id>, then remove the room's automations listed in the note."`
3. Room stops starting work. Workers keep running; the new chat re-links them from the note.

## Pickup

1. Read the handoff for the stream. Check that state still holds (PR status, branch, ticket).
2. Start from **Next step**.
3. Delete the handoff file once the work is picked up. Its content now lives in the session and in `Tickets/`.
