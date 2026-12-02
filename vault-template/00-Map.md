# Vault Map

Index of this vault. Read this first, then open only the notes the task needs. Never read the whole vault.

Scope: LawnStarter work only.

| Folder | Holds | Read when | Write when |
|---|---|---|---|
| `Me/` | Who Leonardo is: role, goals, eval pillars, how he communicates | Writing as him, planning his priorities | He states a goal, role change or preference about himself |
| `How-I-Work/` | How he builds, ships, orchestrates, reviews. Tool choices. Autonomy rules and precedents. `Repo-Notes/<repo>.md`: gotchas per repo. `Jira.md`: PE field facts. | Before starting any task or choosing a tool or skill | He corrects an approach, changes a tool, or answers a question that will come again |
| `People/` | One note per person: role, team, what we work on together, how to talk to them | A task names a person | A new person or a change about a person is mentioned |
| `Teams/` | One note per team or stakeholder group: channels, owners, how to ask them for things | A task crosses teams | A team, channel or owner changes |
| `Projects/` | One note per project or product area (example: `customer-platform`): purpose, state, open epics, lasting decisions, links | Working on anything in that project | Project state changes, an epic starts or ships |
| `Tickets/` | Working notes per ticket or epic: task list, run state, links. Short-lived. Zelador deletes them once every ticket in the note is Done (Released alone is not enough) | Working on that ticket | Work starts, state changes. Lasting facts move to `Projects/` or `Decisions/` |
| `Decisions/` | Short dated decision notes, links to ADRs and tech designs | A past choice is questioned | He makes an architecture, rollout or data-model call |
| `Journal/` | One note per day, written by Escriba. Raw bullets during the day go to `Journal/day-log/YYYY-MM-DD.md`. | Morning brief, weekly prep | End of each work day |
| `Evidences/` | Eval evidence per pillar, weekly prep | Eval prep, 1:1 prep | Evidence-worthy event happens |
| `Handoffs/` | Open handoff for the next session. One per stream of work. | Start of day, picking up a stream | End of day. Delete the file after pickup. |
| `Inbox/` | Captures with no clear home yet | Never for tasks | Unsure where a fact goes. Escriba sorts it nightly. |
| `Share Ideas/` | Ideas and AI tips to share with the team | Drafting a share post | He says "save this to share" |
| `Quick Notes/` | Follow-ups and short lists | Morning brief | He asks for a follow-up |
| `Templates/` | Note templates | Creating a note of that type | Rarely |
| `Foundation/` | Why this vault exists, checkbox legend | Rarely | Rarely |
| `Secrets/` | Logins and tokens. Gitignored. | A task needs a login | He gives a credential. Never copy a value from here into any other note, memory, log or message. |

## Capture rules

- New fact about a person, team, project, decision or preference: update the right note now. Do not ask first.
- One fact lives in one note. Other notes link to it with `[[Note]]`.
- Keep notes short. Replace old lines, do not stack history. History belongs in `Journal/`.
- Date a line only when the date matters: `(2026-11-25)`.
- When a preference changes (example: "use Chrome MCP, not Firefox"), update `How-I-Work/`, then search personal skills, rules and bot files for the old term and fix every hit.
