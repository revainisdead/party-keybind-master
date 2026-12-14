# Performance review (Dec 14 2026)

Debug > ALL now ends with a **PERFORMANCE** section: how long each main job took this session (ms: average,
max, last, count). Paste it after a raid to see real numbers.

## What was slow, and what changed

| Where | Before | Now |
|---|---|---|
| Target change | waited for the next 0.2 s tick, then redrew everything | draws on the very next frame |
| Group switch | each of the 5 rows, the pets and the group change asked for a **full draw right away** (a dozen per switch) | `ns.Show()` only asks; the next frame draws **once** |
| One member's health / auras / heals / threat | any of these, for anyone, redrew **every** row (constantly in a raid) | only that member's rows redraw (matched by GUID, as "raid9", "party1" and "player" are one person) |
| Every 0.2 s (timers, range, CC spot) | every row incl. 80 hidden TEST cells; range redrawn each time | only rows on screen; range work only when it changes |
| Names | cut to fit letter by letter on every draw | only when the name or the room changes |
| Designer clicks (style, heal style) | full layout of every row (~130) | restyle only (pointer + heal forecast) |
| Pulse click lag | Motion setting did a full layout | Motion setting is gone ((glow) styles pulse) |

## Still full redraws

- Roster changes, settings changes, TEST mode: everything (rare).
- A mob's threat list changing redraws every member row (threat is against your or their target),
  at most 5 times a second. If PERFORMANCE shows "draw (changed members)" high in combat, threat is the
  next thing to split out (`Row:UpdateThreat`).
