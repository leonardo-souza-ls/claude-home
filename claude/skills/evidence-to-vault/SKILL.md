---
name: evidence-to-vault
description: Promote evidence-log entries into the Obsidian vault as organized, human-readable evidence notes
disable-model-invocation: true
allowed-tools: Bash, Read, Write, Edit, Glob, Grep
---

# Evidence to Vault

One-way sync: `evidence-log.md` stays the single source of truth, this command promotes its entries into the Obsidian vault as curated, human-readable notes shaped by the vault's own templates. Personal skill — paths are Leonardo's.

**Paths (fixed):**

| What | Path |
|---|---|
| Evidence log (source of truth) | `~/Projetos/Lawnstarter/home/vault/Evidences/evidence-log.md` |
| Vault root | `~/Projetos/Lawnstarter/home/vault/` |
| Interrupts/bugs note | `{vault}/Evidences/Interrupts and Bugs.md` |
| Epic notes | `{vault}/Evidences/{Epic name}.md` |
| Templates | `{vault}/Templates/Interrupt-Bug Evidence Entry.md`, `{vault}/Templates/Epic Evidence Note.md` |
| Checkbox vocabulary | `{vault}/Foundation/Checkbox Legend.md` |
| Follow-ups note | `{vault}/Quick Notes/Follow Ups.md` |

## Step 1 — Collect unsynced entries

1. Read the evidence log. Entries are `## YYYY-MM-DD — title` blocks.
2. An entry is **already synced** when its block contains the marker `<!-- vault-synced: YYYY-MM-DD -->`. Skip those.
3. Arguments (`$ARGUMENTS`):
   - none — process all unsynced entries
   - a date (`2026-08-26`) — only entries with that date
   - `--redo` — re-promote even synced entries (updates the vault copy in place instead of duplicating)
4. Nothing unsynced: report "vault is up to date with the evidence log ({N} entries, all synced)" and stop.

## Step 2 — Load the vault's current shape

Read, fresh every run (the user edits these; never rely on remembered versions):

- both entry templates
- `Foundation/Checkbox Legend.md` — the only checkbox glyphs allowed in output

## Step 3 — Classify each entry

Decide the destination per entry:

- **Epic-related**: the entry's work belongs to an epic-scale initiative (references an Epic ticket, or is a feature milestone of one identifiable initiative, e.g. several entries about the same PE story chain). Destination: `Evidences/{Epic name}.md`.
- **Interrupt / bug / standalone**: bug fixes, incident response, one-off wins, knowledge sharing. Destination: `Evidences/Interrupts and Bugs.md`.

Rules:
- When in doubt, default to Interrupts and Bugs — moving a block later is cheap in Obsidian.
- Multiple entries about the same fix/re-land/verification arc (same root tickets) are **one story**: merge them into a single vault entry with a status ladder showing the arc, citing all of them.
- If the epic note does not exist, create it from the Epic Evidence Note template: fill `epic:` and "What this epic is" from the entries, leave ground-level metric lines as template placeholders for the user, and add the promoted entries under "Evidence entries".

## Step 4 — Rewrite for humans

Transform each log entry into the template's shape. The log is dense engineer shorthand; the vault copy is what gets read at eval time.

- Follow the target template's fields and its checkbox glyphs exactly as they are today.
- Plain language, past tense, 8th-grade readability. Expand shorthand ("root-caused" stays, "red-with/green-without" becomes a plain sentence).
- **Citations copied verbatim** — URLs, ticket keys, SHAs, file paths never get paraphrased.
- Map log status to the template's status ladder: shipped-and-verified gets `[x]` + `[w]` lines with the proof; pending checks get `[<] YYYY-MM-DD ...` with the date the log names (or +2 weeks from entry date if none).
- Pillar numbers from the log map to pillar names from `Foundation/Vault Objective.md` (1 Feature Delivery, 2 Quality of What Ships, 3 Customer & Pro Impact, 4 Technical Judgement, 5 Team Partnership).
- Insert **newest first**: new entries go directly under the note's frontmatter/objective block, above older entries.

## Step 5 — Write and mark

1. Append/insert the rewritten entries into their destination notes.
2. In the evidence log, add `<!-- vault-synced: {today} -->` as the last line of each promoted entry's block. This is the only write the command ever makes to the log.
3. `--redo` mode: find the existing vault block for the entry (match on date + title) and replace it instead of inserting a duplicate; refresh the marker date.

## Step 6 — Report

Output a card:

- entries promoted, per destination note (with the merged-arc note when Step 3 merged)
- epic notes created (flag placeholder fields the user must fill: metric, observability)
- pending `[<]` verifications found — for each, offer (do not auto-apply) a Follow Up entry in `Quick Notes/Follow Ups.md` using its template
- entries skipped as already synced

## Error handling

| Situation | Action |
|---|---|
| Evidence log missing/empty | Stop: "no evidence log at {path} — nothing to promote" |
| Template file missing | Warn, fall back to the closest existing vault entry as the shape; never invent a new format |
| Entry has no pillar | Promote anyway, add `[?]` line "pillar unassigned — classify" |
| Destination note has unsaved conflict (`.md.tmp`, sync conflict file) | Warn and skip that entry, do not overwrite |
| Ambiguous epic grouping | Default to Interrupts and Bugs, note the doubt in the report |

## Examples

```
/evidence-to-vault                → promote everything unsynced
/evidence-to-vault 2026-08-26    → only that day's entries
/evidence-to-vault --redo        → rebuild vault copies from the log
```
