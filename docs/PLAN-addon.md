# Plan: Finish the addon (→ 1.0)

Goal from README: *"Target group, then target party member."* Left hand picks the raid group,
1–5 (or any keys) target that group's members. Must work in combat.

## Where it is today (0.1.0, single file ~650 lines)

Working:
- Secure group cycling (`PKMNext`, left = forward, right = back), skips empty groups, works in combat.
- `PKM1`–`PKM5` secure target buttons, driven by `/click PKM1` macros.
- Mini box (health, threat strip, dispel dot, HoT icons), movable, scalable.
- Grid2 outline/arrow pointer, picture-tile settings, big TEST RAID button, color key, minimap button.

Design rules for any UI work: [DESIGN.md](DESIGN.md). Settings redesign (modes + picture tiles) is done.

## Milestone 1 — Core feature complete

1. **Direct group keybinds** (README: "Keybind specific groups to your liking").
   Add `PKMGroup1`–`PKMGroup8` secure buttons (or one handler keyed by `button`) that jump straight
   to group N. Same secure snippet as the cycle, minus the step loop.
2. **Bindings.xml** so everything shows up in Esc → Options → Keybindings under
   "Party Keybind Master": Next group, Previous group, Group 1–8, Target member 1–5
   (`CLICK PKM1:LeftButton`). This removes the need for `/click` macros entirely — the macro
   approach stays documented as an alternative.
3. **Unbinding**: allow clearing the up/down keys (currently you can only replace them).
4. **First-run help**: once Bindings.xml exists, a "Target macros" section in the settings window
   showing keycaps for members 1–5 (same purple keycap style), replacing the macro advice.

## Milestone 2 — Robustness

1. **Roster changes in combat**: `RefreshInner` bails in lockdown, so a mid-fight join/swap
   leaves stale units until combat ends. Queue a refresh on `PLAYER_REGEN_ENABLED` (already
   registered) and show a "roster changed — updates after combat" hint in the box header.
2. **Group not in raid / solo**: hide the box when not grouped (a default, not a new setting), and make sure the
   party-mode mapping (`player`, `party1..4`) is what users expect.
3. **API compatibility pass** for Interface 16001: confirm `C_UnitAuras`, `issecretvalue`,
   `UnitThreatSituation`, `SetMask` behavior; drop dead fallbacks or keep them guarded.
4. **Error reporting**: `Report` only prints the first repeated error; add `/pkm debug` toggle.
5. **Saved-variable migration**: add `PKM_DB.version` so future setting changes can migrate.

## Milestone 3 — Polish

1. Minimap button: draggable around the minimap and hideable (or LibDBIcon / addon compartment).
2. Register a panel in the Blizzard Settings (`Settings.RegisterCanvasLayoutCategory`) that opens `/pkm`.
3. Marker support beyond Grid2: Blizzard raid frames (`CompactRaidFrame*`), maybe ElvUI/VuhDo later.
4. "Reset position" button; remember box lock state.
5. Code split (only if it helps): `Core.lua` (secure buttons/roster), `Box.lua`, `Marker.lua`,
   `Options.lua`. TestData.lua stays (TEST mode is a user feature).

## Milestone 4 — Release prep (feeds the CurseForge plan)

- Pick a license (needed for CurseForge; MIT or All Rights Reserved are the common picks).
- Screenshots: mini box, TEST mode, Grid2 marker, settings window.
- Short CurseForge description + the keybind recommendation from README.
- Bump CHANGELOG, tag `v1.0.0`.

## Testing checklist (manual, in game)

- [ ] `/reload` clean, no PKM errors in chat (BugSack recommended).
- [ ] Solo, 5-man party, 10/20/40 raid with gaps (empty groups skipped both directions).
- [ ] Cycle + target **in combat**; roster change in combat recovers after combat.
- [ ] Rebinding keys, duplicate-key rejection, Esc cancels capture.
- [ ] TEST RAID button: fake groups load solo, keys cycle them, stays on with window closed, turns off on entering combat.
- [ ] Every tile visibly changes the box/marker the moment it's clicked.
- [ ] Grid2 marker box/arrow follows group; no Grid2 installed → no errors.
- [ ] Box rows: click targets, @mouseover heal macro hits the hovered row, Clique binds work, in combat.
- [ ] Changing size / What you see in combat: no ADDON_ACTION_BLOCKED; applies when combat ends.
- [ ] CREATE TARGET MACROS: 5 macros appear in /macro, tiles drag onto the bar, each targets the right member; deleting one brings the button back.
- [ ] MOVE: drag box by header and by rows; releasing always drops it; DONE MOVING relocks; position survives /reload.
- [ ] Settings persist across relog.
