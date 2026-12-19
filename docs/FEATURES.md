# Main features

What Party Target Master promises, one line per promise. Each has an id, and each id has a test in
`tests/test_features.lua` (a test fails if a line here has none, or the other way around). `make test` runs them
all, and a release can't go out while one fails. So as features are added after 1.0.0, these keep working the same.

**How it's tested:** the whole addon runs in a small pretend game (`tests/world.lua`) with a raid, the game's group
headers, key bindings, targeting and combat. Tests press the keys and click the frames, then check who is
targeted and what shows. Most targeting tests run twice: out of combat and in combat.

**Adding a feature:** add a line here with a new id, and a test for it. **Changing a promise** is a decision: change the line
here, the test and the changelog together. Never bend a test just to make it pass.

## Switch groups

- **SWITCH-1** The next / previous keys step through the raid groups in use, and around the end. Empty groups are skipped.
- **SWITCH-2** Your target moves to the same party number of the new group: party 2 stays party 2.
- **SWITCH-3** A group too small for your number: its last member. Your number is back in the next group that has it.
- **SWITCH-4** With an enemy targeted, or nobody, the group switches and your target stays.
- **SWITCH-5** You pick the keys. Switched off (the check in the settings), your own binds on them work again.
- **SWITCH-6** Solo or in a party there is one group: you and your party.

## Target members

- **TARGET-1** `/click PTM1` to `PTM5` target members 1-5 of the group you're on, in the raid's own order.
- **TARGET-2** An empty spot's key does nothing: your target and party number stay.
- **TARGET-3** Box rows and raid cells are real unit buttons: click, `@mouseover` macros and click-casting work.
- **TARGET-4** One click makes the five macros. Macros of yours that already have the `/click` line count.
- **TARGET-5** `PTM6` to `PTM10` target the group's pets in the order they show, also when one dies mid-fight.
- **TARGET-6** The macros go to the General tab (all your characters); the character tab only when General is full.
- **TARGET-7** One square per macro, members 1-5 and pets 6-10: drag one to your bar; right-click deletes it (the square
  turns off); an off square makes just that macro. Your own macros with the `/click` line, and ours once you edit them, are never deleted.
- **TARGET-8** The Arrow Designer's MACRO ICONS picks the icons (party 1, party 2-5, pets): the macros the addon made
  change at once, new ones get them too; your own macros keep their icons. Its row of macros 1-5 works like the squares.

## The group follows your target

- **FOLLOW-1** Click anyone in the raid frames: their group is the one you're on, in combat too.
- **FOLLOW-2** Target someone any other way (a macro, focus) out of combat: the group follows at once.
- **FOLLOW-3** In combat, in a raid with two groups, it follows at once too.
- **FOLLOW-4** In combat with more groups: at the latest when the fight ends.
- **FOLLOW-5** An enemy never changes the group you're on.

## The raid changes mid-fight

- **ROSTER-1** Someone leaves (raid ids shift): every key targets the right person right away.
- **ROSTER-2** Someone joins or is moved: the keys and the frames have them.
- **ROSTER-3** Your selected group empties: you're on the first group left.

## What you see

- **SHOW-1** Raid shows every group at once; Box shows the group you're on.
- **SHOW-2** In Raid, the pointer marks your group and a gold box your target, or the two swapped.
- **SHOW-3** Grid2: a gold box or arrow around the selected group, on Grid2's own frames.
- **SHOW-4** Grid2 mode: none of our frames show, the game's frames are left alone, and every key works.
- **SHOW-5** Grid2 is optional: without it, or in another mode, there's no marker and no error.

## What a healer needs

Each part has an on / off switch.

- **MEMBER-1** Name and health: a bar, and a number (% or amount).
- **MEMBER-2** Heals being cast, after the health.
- **MEMBER-3** HoT icons: yours or everyone's, up to the number you pick. Big defensives first. Long buffs never show.
  Every rank counts, from the first one you train (`tests/test_classes.lua`).
- **MEMBER-4** A dispel box, for the kinds your class can cure. The same from level 1: before you have the spell it's
  information, and nothing changes when you learn it (every class: `tests/test_classes.lua`).
- **MEMBER-5** Crowd control. Other debuffs don't show.
- **MEMBER-6** Threat on the mob: gray, yellow (50%), orange (75%), red (100%).
- **MEMBER-7** Priority role: the tank shield and the healer cross before the name (on by default). Healers' mana.
- **MEMBER-8** A low-health glow under 25%. Not for the dead or offline.
- **MEMBER-9** Out of range: gray and faded. Offline: the same, and it says "offline".
- **MEMBER-10** Pets under their group, also when summoned mid-fight.

## Settings

- **SETTINGS-1** First start: raid frames, the Healer preset, group keys on ~ and Shift-~. Tab and your other targeting keys are left alone.
- **SETTINGS-2** A preset sets the parts. Your own mix is kept after a reload.
- **SETTINGS-3** Test Raid fills in sample groups, and the keys work on them. A fight ends it.
- **SETTINGS-4** The settings window keeps its size and every tile in every mode. What doesn't apply can't be clicked.
- **SETTINGS-5** In combat, whatever would move the frames is locked, and works again after.
- **SETTINGS-6** Colors are yours to change. Dispel kinds are kept per class.
- **SETTINGS-7** The game's own frames: hide all, hide only its party frames, or keep them.
- **SETTINGS-8** The Arrow Designer's button shows your pointer as it is now. In Test Raid, clicking the pointer on the
  frames opens the Designer; in play it never takes a click.
- **SETTINGS-9** The group keys (and their switch), PRESETS and OPTIONS are kept per character. A character without its
  own starts with your settings from before; the rest (look, size, colors, spot) is the same on every character.

## Fixes for the game's own frames

- **FIX-1** Hunters: the hawk timers the game hides after you move the pet frame in Edit Mode show again, under your
  player frame. On by default; off puts the frame back. Never moved in combat if the game protects it.

## Safe in a fight

- **SAFE-1** Nothing the game forbids in combat is ever tried, in any mode, whatever happens in the fight.
- **SAFE-2** Health the game hides from addons in combat still shows.
- **SAFE-3** A `/reload` mid-fight: everything is set when the fight ends.

## Only the real game can show these

The pretend game follows our rules for how the game works. Check these by hand before a release:

- How it looks: layout, text, glows, the pointer styles.
- HoT, dispel and crowd-control icons on real members. The game draws these itself there (aura containers); the tests
  cover the addon's own drawing and which member each list follows.
- Following your target in combat (FOLLOW-3): it depends on what the game answers about your target.
- Your HoTs' part of the heal forecast (the amounts come from the game's tooltips).
- Edit Mode with the game's own frames hidden.

## Next: every setting

The tests above cover the main features, not every setting. Not covered from click to screen yet:

- Options: HoT timer style, CC timer style.
- Size, width, the Move button and the saved spot (the math is tested, in `test_core.lua` and `test_layout.lua`).
- Groups per row on screen (the positions are tested, in `test_layout.lua`).
- Arrow Designer picks: pointer styles, forecast styles, the pointer's side (MACRO ICONS is covered: TARGET-8).
- Each color of the color key, and its Defaults button.
- Dispel presets and single kinds, clicked in the settings.
- The minimap button, and `/ptm reset`.
