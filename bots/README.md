# Bots

One folder per Orca bot. `SOUL.md` and `skills/` here are the source. `install.sh` links them into `~/.orca/bots/<name>/`.

## Automations

| Bot | When | Prompt |
|---|---|---|
| Maestro | weekdays 08:00 | Morning: pick up open handoffs, run skill morning (rebuilds the Morning Brief page), propose where to start. |
| Escriba | weekdays 18:30 | Write today's journal, sort Inbox, capture new facts into the vault. |
| Escriba | Friday 17:00 | Run skill week-prep for this week. |
| Zelador | weekdays 18:45 | Clean merged and clean worktrees, idle agents, old scratch. Commit leftovers in the home and vault repos. Log counts. |
| Vigia | every 10 min, precheck `bots/vigia/ram-check.sh` | Name the process and warn Maestro. |
| Auditor | daily 20:00 | Audit per SOUL.md. Pruning: weekly. |

Between schedules Maestro calls the bots on events: `vault/How-I-Work/Orchestration.md`, "When Maestro calls the other bots".

Timezone: America/Sao_Paulo. Juiz has no schedule: it answers when asked in a room.

## Rooms

One standing room "Casa" with all six for daily rituals. Ticket work runs in one Maestro chat per ticket.
