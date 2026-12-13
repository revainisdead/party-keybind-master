# Changelog

## [Unreleased]
- SIZE starts at 150%.
- The minimap button starts at the upper right of the map (most addons crowd the bottom left).
- The frames start in a fixed spot (a bit left of and above the screen's center) instead of wherever they were created.
- New `/ptm reset`: every setting back to the defaults (keys, colors, position), then the UI reloads.
- BLIZZARD FRAMES: "HIDE PARTY" is now called "RAID ONLY" (keeps only the game's raid frames).
- WHAT YOU SEE starts on RAID (the addon's own raid frames) for new setups.
- The box and the raid frames share one spot: switching between them (or moving either) keeps your
  group in the same place.
- Pets look like pets: smaller bars (narrower and shorter), a small gap under the group, their own
  background (the group's background ends at member 5), and no dispel dot.
- BLIZZARD FRAMES: after switching to KEEP, the heading says "/reload to bring them back".
- TEST: group 1 now has a hunter with a pet, so the sample pets show right away.

## [0.9.0-beta1] - 2026-12-13
- SWITCH GROUP KEYS has a "?" next to its heading: hover it for ideas on binding the group keys and the
  target macros: a key / macro / member table (1 or Alt-1 = /click PTM1 = party 1 ...), or no keys at all.
- New one-line description (addon list, README): "Switch party groups in a raid with one key, then target that group's members your way: keybinds, clicks, or mouseover."
- Designer: "Side bar" is now just the bar; "Side bar (glow)" has its soft fade (the old Side bar look)
  instead of the generic glow.
- Settings sections no longer fold (headings aren't clickable); the window shows everything at once.
- In combat, TEST RAID and MOVE are grayed out (the game locks frames that target until the fight ends).
- Heal forecast order: heals being cast come first after the health (they land soon), then your HoTs.
- Heal forecast: your HoTs and heals being cast now have their own colors (HoTs sky blue, casts mint),
  since HoTs still to tick don't make anyone safe. Designer > HEAL FORECAST picks a style for each:
  Solid, Diagonal stripes or Diamond checker (HoTs default to stripes). Both colors are in the COLOR KEY.
- DEBUG ALL: new GROUPS + PETS section (groups the key stops at, pet rows, and errors this session).
- OPTIONS: new "Tank CDs" tile (tanks / all / off, default tanks): a gold-framed icon by the health
  number while a tank's big cooldown is up (Shield Wall, Last Stand, Divine Shield, Divine Protection,
  Barkskin, Frenzied Regeneration, Lifegiving Gem). TEST shows it on the sample tanks.
- COLOR KEY is wider so every line fits, and explains the tank cooldown icon.
- Fixed: a problem with pets can no longer stop the rest of the refresh (group keys, raid frames).
- Pets: each member's pet shows under the group in the box, with a green bar, in member order and with no
  gaps (the warlock's pet in spot 2 is spot 6 if it's the only pet). Works in combat (summoned / dying
  pets). New target macros `/click PTM6` .. `/click PTM10` target the pets in that order. New PRESETS
  switch "Pets" (on in HEALER and FULL). TEST shows sample pets. RAID mode: coming next.
- DEBUG ALL: new BLIZZARD FRAMES section (which frames are hidden, and by whom).
- Dev: the addon's files are organized in app folders (core, styles, auras, frames, settings, debug), and
  the target marker styles have their own namespace (`ns.styles`). Restart the game once (moved files).
- Fixed: the Designer listed every "(glow)" style twice.
- Dev: unit tests for the plain code (settings, presets, colors, dispel kinds, spell lists, HoT tooltip
  reading, raid layout math, styles): `make test`, and `make dev` runs them before deploying.
- DISPELS YOU CARE ABOUT no longer disappears with the TANK (or CLEAN) preset: it stays in place, shows
  NONE, and is grayed out while the Dispel dot is off. Your picks come back when the dot is on again.
- Designer: every target marker style that sits beside the row also comes as a "(glow)" version, listed
  right under it (Arrow (glow), Chevrons (glow)...): the same shape with a soft glow behind it.
- Settings: Size and Width are step sliders now (click a stop, drag along the line, or - / +), in a SIZE
  section. MOVE sits right of TEST at the top: the two most used buttons, side by side (grayed out when
  none of this addon's frames are on screen).
- Settings: new DESIGNER section (left column, above TARGET ARROW) opens the Designer and names the current
  marker style; it replaces the Designer button in the title bar. It also fills the left column's slack,
  so both columns end level with no gap. POINTER STYLE moved to the right column.
- Fixed: the dispel dot / box showed kinds you didn't pick (a Disease dot with only Curse + Poison on). Kinds
  you don't care about are now invisible.
- DISPELS YOU CARE ABOUT is saved per class: a priest starts with priest kinds, your druid keeps druid kinds.
- Disease is now sickly yellow (was brown-orange, too close to the druid class color).
- New BLIZZARD FRAMES section: the game's own party frames and raid frames (and its raid manager tab) are
  hidden while this addon's frames are on screen. HIDE ALL (default), HIDE PARTY, or KEEP (needs a /reload
  to bring them back). Not touched in GRID2 mode. Changes wait until combat ends.
- New TARGET ARROW section (left column): the green target arrow sits LEFT or RIGHT of the row (default
  right). Every Designer style follows the side, mirrored. The settings columns now end level at the bottom.
- Designer window sits above the settings window and can be dragged from anywhere.
- Fixed: debuffs, crowd control and HoTs of one unit (even enemies, e.g. a warrior's Charge stun) showed on
  every row. The game's icon lists collect every unit's auras until they're tied to a unit; they now start
  switched off and are tied to their member properly. New DEBUG item: Containers (which unit each row follows).
- Fixed: the inner dispel box showed on every row (blue / green / purple) with nothing to dispel, and was wider
  than the bar. It now hangs on the dispel dot itself: it shows only when the dot does, in the same color, and
  always fits the bar. New image Media/box.tga (restart the game once, not just /reload).
- Minimap icon: a pre-cut round picture (the round mask drew stripes on this client).
- Renamed: **Party Target Master** (PTM). Target macros are now `/click PTM1` ... `/click PTM5`, settings `/ptm`.
  Saved settings start fresh (pre-release). Old `/click PKM` macros need recreating (HOW IT WORKS > SET UP
  TARGET MACROS > CREATE ALL 5 MACROS).
- New original icon: an old wise master with a green target medallion (source in art/icon.svg), in the addon list and on the minimap button.
- Minimap button sits on top of the map's edge and can be dragged around it (position remembered).
- Designer: a new small window (button in the settings title bar) to pick how things look. First up, the
  TARGET MARKER style, with a live preview: Arrow (default), Chevrons, Triangle, Dot, Side bar, Brackets,
  Glow, Two-tone arrow. New files: Designer.lua, Styles/Sample.lua (restart the game once, not just /reload).
- RAID groups back in normal order (1, 2, 3... left to right), pushed against the right edge: the top-right
  spot holds the last group in use; when a new group joins it takes that spot and the others shift one left.
  (Replaces the right-to-left order.) Shifts happen out of combat.
- Settings changes are much lighter: aura containers (new game frames) are only rebuilt when something they
  depend on changed, and only for frames on screen (before: all 40 raid cells + 5 rows got new ones on every
  click, even unseen, which froze the game and piled up).
- Every section starts open each session (folding lasts until /reload). SWITCH GROUP KEYS sits in the left column, right under HOW IT WORKS.
- Fixed: box / raid frames still moved on SIZE, BOX WIDTH or GRID changes when their spot was saved before the
  corner fix (or never saved). The spot is converted to the top-right corner automatically now, and the
  game's own layout cache no longer re-places them.
- RAID LAYOUT is now GROUPS PER ROW, 1 to 8 (a row of number tiles): 1 = stacked, 8 = one long row, 4 = two
  rows of 4, and so on. Groups run right to left, group 1 always top-right. Replaces vertical / horizontal.
- Box and raid frames keep their top-right corner when you change SIZE, BOX WIDTH or GRID, so they grow in
  place instead of jumping around (raid group 1 sits in that corner). Re-save your spot once with MOVE.
- Fixed: the raid MOVE overlay covered all 8 group slots (huge green area) and the empty slots kept the frame
  from going near the screen edge. It now covers only the groups in use, and empty slots may go off screen.
- POINTER STYLE moved to the left settings column.
- Settings: TEST is one wide button across the top; below it, HOW IT WORKS starts the left column and the
  settings fill the right.
- Settings window has two columns (each as wide as before): left = how it works and how it looks, right =
  pointer, presets, options and dispels. Credit and version share the bottom line again.
- RAID, groups side by side: now right to left, group 1 on the right end (stays put however many groups).
  Your saved raid position may need one move.
- PRESETS switches are on/off only. The multi-choice settings moved to OPTIONS (was TIMER STYLE): HoTs from
  (mine / all), Max HoTs (1-5, new; default 3), HoT timers, CC timer, Health (% / number). Each is grayed out
  while its part is off. HEALER vs FULL still differ by whose HoTs.
- Fixed: "made by Zrash Forever" overlapped the version stamp; it now sits on its own line above it.
- GRID: crowd control is a square icon in the bottom-right corner of the cell (full color; CC TIMER numbers
  sit on the icon). The health number moved up a little to clear it.
- Health number on by default: % in Tank, Healer and Full (off in Clean).
- Dispel inner box goes out to the bar edge when there is no threat box; with the red threat box it sits one
  pixel inside it, as before.
- TEST RAID follows the HoTs switch: on MINE it shows only the HoTs your class casts (druid: Rejuvenation,
  Regrowth, Lifebloom; priest: Renew, Shield), ALL shows everyone's. The test heal forecast counts only yours.
- Fixed: settings tiles sometimes missing one side of their outline (1px edges rounded away at some UI
  scales). Tile widths are whole pixels now and thin lines are never snapped away (also the inner boxes).
- Target arrow is big now: as tall as the row, about 30px long, with a dark outline, pulsing bright to dim
  and nudging toward your target so it is obvious mid-fight.
- Missing health is darker: solid, just barely gray (was a lighter gray), so health stands out more while
  the bar still reads apart from the window background. No outline around the bar.
- Raid-frame cues, our own flavor (plan: docs/PLAN-raid-cues.md):
  - Your target gets a green arrow left of its row, pointing at it, instead of the green outline.
  - Inner boxes inside the health bar: dispel color (purple Curse, blue Magic, brown Disease, green Poison)
    with a small square in each corner; red on the bar edge when the mob is on them (Threat strip on).
  - Crowd control on: rows a little taller (20 to 24), more room for the CC strip.
  - New PRESETS switch "Health: off / % / number": small health text at the right end of the bar
    (% in FULL). The game prints it; the addon never reads the hidden number.
- "made by Zrash Forever" in the bottom-left of the settings window; addon list author is Zrash Forever.
- Low health glow (new switch in PRESETS, on in Tank / Healer / Full): a pulsing red glow around anyone
  under 25% health. Works with the health the game hides from addons: the game itself draws the answer,
  no number is read. Color changeable in the COLOR KEY (TEST RAID: Dreg, Sneaky, Leafy show it).
- New small TIMER STYLE section (foldable) under PRESETS: "HoT timers" and "CC timer" moved there. They are a
  matter of taste, not part of what a preset shows. Both tiles always show (the label says swipe or numbers); a tile is grayed out and unclickable while its
  feature (HoTs / crowd control) is off.
- Custom colors: click any color in the COLOR KEY (target outline, threat stages, heal forecast, dispel kinds)
  and pick from a palette; it changes everywhere right away and is remembered. DEFAULTS puts them all back.
- HOW IT WORKS section first in the window (gold, foldable): "Tab through raid groups" in one line, plus
  SET UP TARGET MACROS 1-5, a popup that explains /click PTM1-5, makes all 5 macros in one click, and has the
  drag-to-bar tiles and keybind steps. The heading says whether target macros are ready. The old TARGET MACROS
  section moved into that popup. SWITCH GROUP KEYS now sits right under TEST, above the look and size settings.
- Probe is now DEBUG (orange): the title-bar button opens "DEBUG testing tools" (Client values, Auras, Heals,
  Low health); output headers and the copy window say PTM DEBUG. `/ptm debug` works like `/ptm probe`.
- Settings window reworked: sections fold away (click a heading; remembered) and like settings sit together
  (test, how it looks, what it shows, keys). HOW MUCH DETAIL (now PRESETS) is presets CLEAN / TANK / HEALER / FULL on top
  of half-height switches (threat, healer mana, tank shield, crowd control, dispel dot, heal forecast, HoTs
  off/mine/all, big defensives, HoT and CC timers). A preset lights while the switches match it; change one
  and the heading says "custom". New TANK preset: threat, healers' mana, tank shields, crowd control, no HoTs.
- GRID size: BOX WIDTH's new smallest step. Each member becomes a near-square cell (56x36, Grid-style) in the
  box and the raid frames, with every feature inside: name and tank shield on top, dispel dot in the corner,
  CC strip through the middle, HoT icons along the bottom, mana under them, threat down the left side.
- Roles: tanks get Blizzard's tank shield before their name; healers get a thin blue mana strip over the
  bottom of their health bar (live, like health). Role = what they picked (tank / healer / damage), else the
  raid's Main Tank mark. Follows the Detail indicators. TEST RAID has tanks and healers to show it.
- HEAL FORECAST is one see-through mint-green section (your HoTs + incoming heals, "are they safe?"), drawn
  as a single shaded layer so there is no seam; mint keeps it apart from hunter green.
- Own-HoT forecast fixes: reads Forever tooltips worded "830 damage over 15 sec"; tracks members by their
  group unit instead of GUID (GUIDs can be hidden); Probe Heals now shows what's tracked and each tooltip match.
- CC TIMER setting (Detail section, under HoT TIMERS): CLOCK SWIPE over the crowd-control strip (default),
  or NUMBERS: the strip a bit shorter with the seconds left in a small dark box at its left end.
- TEST RAID: the "Me" slot shows your own name and class.
- PROBE button in the /ptm window's title bar: a small menu runs Probe, Probe Auras, Probe Heals and the new
  Probe Low Health (also `/ptm probe health`), no macros needed. Output opens in the copy window.
- Names are white with a dark shadow (reads better on the bars and over crowd-control icons).
- Health bars: druid, warrior and paladin keep (almost) their true class color (orange, brown, pink); other
  classes stay lightened 40% toward white.
- In a raid you are always member 1 of your own group (PTM1, the box and the RAID frames), like in a party.
  With Grid2 on screen (GRID2 / BOTH) the raid's order is kept so the keys match Grid2's rows.
- Crowd control: when a member is stunned, feared, sheeped, sapped, slept or charmed, the spell's icon
  is a strip in the lower half of the name area at 65%; the name moves up above it (two stacked boxes) and back when it ends, with the clock swipe counting it down.
  Only crowd control (explicit list, every rank); other debuffs never show. Follows the Detail indicators.
- Code: split into files that share the addon namespace (Core, Spells, Auras, Secure, Row, Box, Marker,
  Raid, Main, Settings, Probe, Events); the only globals left are the saved variables and the slash command.
  Box rows and raid cells are `Row` objects (`Row.New`, `row:Layout/Build/Bind/Draw`).
- HEAL FORECAST now shows your HoTs' remaining healing (bright green, from the tooltip amount at cast,
  counting down), then the game's incoming heals (pale green).
- RAID LAYOUT: members always stack inside a group; VERTICAL (default) = group stacks under each other, HORIZONTAL = side by side.
- RAID mode (WHAT YOU SEE -> RAID): the addon's own full raid frames, no Grid2 needed. Same rows as
  the box (health, threat, dispel, HoTs, forecast), secure cells (click / @mouseover / Clique),
  RAID LAYOUT, gold box or arrow on the selected group, TEST preview, MOVE.
- Selected-group marker is gold everywhere (green means "your target"). POINTER tile renamed GRID2.
- HEAL FORECAST (experimental, Detail section): green after the health bar = healing on its way, from
  the game's incoming-heals value. `/ptm probe heals` checks what this client exposes.
- HoT icons line up in one column: names are cut to about 6 letters (no "..."). New BOX WIDTH -/+
  (Box size & place) stretches the box and health bars so longer names fit.
- No gold frame on icons; the priority toggle is now BIG DEFENSIVES FIRST (first slot only).
- HoT TIMERS setting (Detail section): NUMBERS or CLOCK SWIPE (the default UI's dark sweep).
  Numbers are plain again ("12", not "12s").
- Threat strip by threat % on the mob: gray under 50, yellow 50+, orange 75+ (about to turn), red 100+.
- Game client detection: the /ptm window shows a badge (WoW Forever, Retail, Classic, SoD, Hardcore,
  Anniversary, TBC, Wrath, Cata, Mists). Green = tested there, amber = untested; probe output names it too.
- HoT and priority icons in combat: matched by explicit all-rank spell IDs (as Grid2 does) instead of
  Blizzard's RAID_IN_COMBAT category, which dropped Classic HoTs as soon as combat started.
- HoT icons are smaller and start right after the name; long names end in "..." and drop "-Realm".
- Dispel indicator: a square after the health bar, on the dark background (gray = nothing to dispel).
- MOVE: a full-box drag overlay (grab anywhere; right-click = done); the box locks itself in combat.
- Initial project setup (repo layout, dev deploy script, plans).
- Settings redesign: picture tiles in color-coded sections, few modes instead of many toggles
  (What you see: Box/Pointer/Both · Detail: Clean/Healer/Full · Pointer style · Keys · Box size & place).
- Box rows are secure unit buttons: click to target, @mouseover macros and Clique work (in combat too),
  hover shows the unit tooltip.
- Priority buffs (BoP, Divine Shield, Ice Block, Shield Wall, Pain Suppression, ...) show in the first
  icon slot with a gold frame, from anyone, any duration. Toggle: Detail → HIGHLIGHT PRIORITY BUFFS
  (shown for Healer/Full, on by default). Own list, matched by name.
- Target macros: CREATE TARGET MACROS makes "PTM 1"-"PTM 5" (/click PTM1-5) in one click (account
  macros, or per-character if full); then drag the 1-5 tiles from settings onto your bar.
- HoT icons: "yours" now comes from the game's own HELPFUL|PLAYER|RAID filter, so they show even when
  the client hides who cast a buff; self-only buffs (racials) no longer take icon slots.
- HoT/shield list for every healing class (druid, priest, shaman, paladin, monk, evoker): Full detail
  shows other healers' HoTs and shields only, not random short buffs.
- Countdown seconds on every HoT icon; turns yellow at 6s and red at 3s. Test raid icons tick too.
- Earth Shield shows even though it lasts minutes; long timers read as "9m".
- /ptm probe and /ptm probe auras open a copy window (Ctrl+C), since chat can't be copied.
- Described as a WoW Forever addon (TOC notes, README).
- Icons, countdowns and the dispel dot are drawn by Blizzard aura containers (like Grid2), so they
  keep working in combat when the client hides aura data. Game filters pick the buffs:
  BIG/EXTERNAL_DEFENSIVE (gold), PLAYER+RAID_IN_COMBAT (yours), !PLAYER (Full). TEST mode and
  clients without containers keep the manual drawing.
- /ptm probe auras: shows each buff and why the box shows or skips it.
- "What you see" order: Both, Box, Pointer.
- TEST RAID: big red full-width button at the top of settings; box header shows TEST while on.
- Dispels you care about: ALL / MY CLASS / NONE presets that visibly set four kind toggles
  (Curse, Magic, Disease, Poison); click any kind to flip it. Poison added.
- Removed dispel priority and HoT count settings. No saved-variable migration before 1.0.

## 0.1.0 – pre-release (local only)
- Cycle raid groups up/down with secure keybinds (default `` ` `` / `` SHIFT-` ``).
- `PTM1`–`PTM5` secure buttons target the current group's members (`/click PTM1`).
- Mini box: class-colored health, threat strip, dispel dot, HoT icons.
- Optional Grid2 box/arrow marker on the selected group.
- TEST mode with sample raid data, settings window (`/ptm`), minimap button.
