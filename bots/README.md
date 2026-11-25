# Bots

One folder per Orca bot. `SOUL.md` here is the source. `install.sh` links it into `~/.orca/bots/<name>/`.

## Automations to create once the bots exist

| Bot | When | Prompt |
|---|---|---|
| Maestro | weekdays 09:30 | Morning: pick up open handoffs, run skill morning, propose where to start. |
| Escriba | weekdays 18:30 | Write today's journal, sort Inbox, capture new facts into the vault. |
| Escriba | Friday 17:00 | Run skill week-prep for this week. |
| Zelador | weekdays 18:45 | Clean merged and clean worktrees, idle agents, old scratch. Log counts. |
| Vigia | every 10 min, precheck on RAM | Precheck: used memory above 85 percent. Then name the process and warn Maestro. |
| Auditor | Monday 10:00 | Weekly audit per SOUL.md. |

Timezone: America/Sao_Paulo. Juiz has no schedule: it answers when asked in a room.

## Rooms

One room per task or epic: Maestro + Juiz + Vigia. One standing room "Casa" with all six for daily rituals.
