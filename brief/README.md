# Morning Brief

Local pixel-art page with Leonardo's daily brief. Static files, no build. Every word on the page comes from `data/data.json`.

- `index.html`: page shell. `assets/`: `brief.css`, `brief.js` (render + tiny Markdown), `sprites.js` (pixel icons as inline SVG), `brief-pixel.ttf` (own 5x7 pixel font, headings/labels/chips only).
- Serve: systemd user units `morning-brief` (127.0.0.1:8787) and `morning-brief-lan` (home LAN), both run `bin/serve`. Never 0.0.0.0. `morning-brief-lan` runs `bin/serve lan`: every 30 s it looks for an IPv4 the laptop holds in 192.168.68.0/24. None: no listener, no log noise. Found: binds exactly that address on 8787. Address gone or changed: stops listening and looks again, so no stale bind. Status: `systemctl --user status morning-brief morning-brief-lan`. Stop: `systemctl --user stop morning-brief morning-brief-lan`.
- `data/` is gitignored: the morning run overwrites it each day.

## Commands

- `bin/build-brief [--judgement PATH] [--date YYYY-MM-DD] [--out PATH]`: rebuilds `data/data.json`. Deterministic parts: journal (vault `Journal/*.md`, last 10), pillar counts (`Evidences/evidence-log.md`, last 14 days, target 4), follow-ups (`Quick Notes/Follow Ups.md` dated `[<]` items, max 10, plus `Handoffs/*.md`), Orca items of every bot (`orca bot item list`: needs you, in flight by chat, Vigia = watches, Auditor = auditor), PRs via `gh` (review asks, own open PRs). Judgement parts come from `data/judgement.json` (written by skill `morning`, shape in that skill; `date` must be today). Agent items come first, live items merge after, same link = one item.
- `bin/render-journal`: refreshes only `journal.days`, keeps `updatedAt`. Run by skill `journal` and the 8:00 and 18:30 automations.
- Both validate the full shape below and write atomically. Any failure: exit 1, old `data.json` untouched, light turns red once it is 24 h old. Daily data must have no `sample` items and no em dashes.

## data/data.json

```
{
  updatedAt: ISO time with offset        // status light red when older than 24 h
  date: "YYYY-MM-DD"                     // day shown in the HUD
  today: {
    focus[]:     { what, why, link, tag? }                 // max 3 quests
    needsYou[]:  { kind: review|decision|question|merge, title, link, note? }
    inFlight[]:  { epic, link, items[]: { key, title, status, label?, link } }
    headsUp[]:   { type: incident|decision|update|thread, title, when, link }
    followUps[]: { title, due?, link }
    watches[]:   { title, status, when, link }
  },
  growth: {
    pillars[]:       { n: 1-5, name, count, target }       // count = evidence, last 2 weeks
    opportunities[]: { title, pillar?, why, link, step }   // max 3, step under 30 min
  },
  ai: {
    news[]:    { headline, source, link, what, try }       // max 5
    auditor[]: { title, detail }
  },
  journal: { days[]: { date, title, markdown | html } }   // newest first or any order
}
```

`status`: `live` (green), `waiting` (amber), `blocked` (red), `needs` (blue, needs you). Any item may carry `sample: true`: the page then shows a SAMPLE tag. Links must be `http(s)` URLs or empty.
