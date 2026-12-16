# Changelog

## [Unreleased]
- Fix: crowd control icons show on real group members now (any stun, fear, sheep, root... the game counts as crowd control).
- Fix: every rank of Wild Growth, Lifebloom, Riptide, Earth Shield and Sacred Shield shows; a HoT rank the addon
  doesn't know is learned when you cast it. Wild Growth's heal forecast covers the whole party it lands on.
- Fix: a HoT on someone outside your group no longer shows as healing on yourself.
- Fix: target and group keys work while the UI is hidden (Alt-Z); someone leaving the raid no longer moves you to
  another group; a click on a box row in combat is remembered like the target keys.
- The selected group follows your target in combat too when a macro (like `/target focus`) or another frame changes
  it, in raids of two groups. With three or more groups it follows back to your own group right away, and to the
  others when the fight ends.
- Edit Mode shows the game's party and raid frames again while it's open, so you can change their settings even
  though the addon hides them. They hide again when you close it.
- Fix: with party 5 targeted, switching to a group of 4 left your target behind in the old group. The group key now
  targets the new group's last member, and goes back to party 5 in the next group that has one.
- Groups keep the raid's (or party's) own order: you are no longer moved to spot 1 of your group. This avoids
  members missing from your group and order mix-ups. ("Me in spot 1" is being tried out in development builds.)
- Someone joins, leaves or is moved mid-fight: target keys 1-5, the group keys, the box and the pet targets now
  follow the new roster right away (before, they kept the old roster until the fight ended).
- Fixes from the pre-1.0 review:
  - TEST RAID on when a fight starts: the real raid frames now show right away (they stayed hidden until the fight ended).
  - Out of range: your target's gold box stays full strength; in combat the name no longer fades twice (it was barely readable).
  - "Grid2 not found" only shows in the GRID2 modes (it showed in RAID, which doesn't need Grid2).
  - POINTER STYLE grays out while it does nothing (RAID with the pointer on the party).
  - The group keys' on/off light grays out in combat, like TEST and MOVE.
  - BLIZZARD FRAMES: RAID ONLY after HIDE ALL says "/reload to bring them back" too.
  - The Arrow Designer follows changes made in the main window (pointer toggle, side, size, colors) while open.
  - Pets: PTM6-10 follow pets summoned or dismissed out of combat in every mode, and in RAID mode count your
    group's pets in the order they show.
  - The group key keeps your party number through a group too small to have it.
  - Names that load late ("Unknown") update as soon as the game knows them.
  - Lighter: the heal forecast and range checks no longer do extra work every tick; one failing row can't stop the others drawing.
- SWITCH GROUP KEYS: a green light switch left of the keys. Off = the group keys are unbound (your own binds on those keys work again); the keycaps gray out.
- The crowd control icon can no longer spill outside its strip on the row.
- The selected group follows your target: click a member of another group in the raid frames and that group
  is selected too (works in combat). Target someone another way (a macro, focus, another frame) and their group
  is selected out of combat, or as soon as the fight ends. The group keys then keep their party number.
- Fix: raid frames could show only some of your own group (e.g. 2 of 5). If your group ever shows fewer members than it has, it switches to the raid's own order so nobody is missing (you may not be listed first then). Debug shows members shown / in roster per group.
- Bracket (glow): the glow is a soft light inside the bracket now, not a big green oval over the group.
- The Designer is called the **Arrow Designer** now (window title, its section and button in /ptm).
- Pets are off by default (the HEALER preset leaves them off; FULL turns them on, or flip the Pets switch).
- Heals being cast are drawn as diagonal stripes by default (was solid), like your HoTs, each in its own color.
- Minimap button starts at the upper left of the map now (drag it anywhere on the edge, as before).
- Designer: styles listed A to Z. The preview is a sample group of 5 now, marked the way your settings mark
  it (pointer on the group and gold box on your target, or the other way round), and a "Pointer on:
  PARTY / MEMBER" toggle switches between the two (the same setting as TARGET ARROW).
- New Designer style: **Bracket**, the whole length of what it marks: a "[" beside your target's row, or
  a bracket under (or over) the whole selected group. With (glow) and (glow pulse) versions.
- Disease is light orange now (was a sickly yellow).
- Color key: "Gold box" and "Green pointer" lines for whichever target (party or member) has each; the box
  color can be changed now too. The Designer has a "Pointer color" swatch: the same color as the key's.
- Thicker boxes on the bar: your target's gold box and the dispel box inside it are 2px lines now, easier to
  read at a glance.
- Low health glow: a soft red glow in the thin space just above and below the bar, no line around it
  (the bar's edge belongs to your target's gold box).
- Threat shows only on the strip at the front of each row: the red box on the health bar's edge is gone
  (the edge box is now only ever your target, in gold).
- Faster: your target shows on the next frame (it waited up to 0.2 s); a group switch draws once instead
  of a dozen times; a change to one member redraws only that member, not the whole raid; hidden and
  unchanged rows cost nothing each tick; Designer clicks no longer redo the whole layout. Debug > ALL has a
  PERFORMANCE section with timings.
- New **Lab** window (button left of Debug in /ptm) for settings being tried out (empty right now).
- TARGET ARROW, compact: who gets the pointer. Party POINTER + Member BOX (the default) puts the Designer's
  pointer at the selected group and a gold box on your target's row; Party BOX + Member POINTER is the
  look so far. Side follows it: LEFT / RIGHT of the row, or TOP / BOTTOM of the group.
- Designer: every style beside the row comes three ways: plain, "(glow)" with a still glow behind it, and
  "(glow pulse)" where only the glow breathes (the shape itself stays still). The Motion setting is gone,
  and the Glow halo style. New style: the game's plain orange arrow.
- Fixed: changing GROUPS PER ROW could shove the raid frames across the screen (the screen clamp used the
  old size). They now stay anchored at their top-right corner.
- Switching groups keeps your party number: if you targeted party 2 (with the target macros), the group
  key targets party 2 of the new group. Any other target (an enemy, someone you clicked) stays as it was.
- Pets in RAID mode: each group's pets show under its 5 member slots (green, smaller, their own dark
  background), appearing and disappearing by themselves in combat too. TEST RAID shows sample pets there.
- RAID mode: more room between groups side by side, so the target arrow and the selected-group box
  don't sit on the next group's dispel squares.
- Out of range (40 yd, heal range): the whole row goes gray and faded (the name too), so you can see who you can't heal
  right now. Your target marker and the low-health glow stay bright. Box, raid frames and pets; TEST RAID
  shows a few sample members out of range. The gray can be changed in the color key.
- Tank cooldowns no longer show twice (Barkskin appeared both first in the HoT icons and as a separate
  gold icon). They now count as big defensives: one gold-framed icon, first in line. The separate Tank CDs
  icon and its OPTIONS tile are gone.
- Shaman bars are a deeper blue, easier to tell apart from mage.
- The target marker no longer flashes by default. Designer > Motion: Still (default) or Pulse.
- The "?" by SWITCH GROUP KEYS also covers pets (/click PTM6 .. PTM10 = pets in the order they show) and
  says why the game's own "target party member" keys don't work across a raid.
- Fixed: RAID mode could show only group 1 (TEST or a raid that grew): the other groups were laid out
  after drawing, so a stale group count left them off to the side. Now the layout comes first, and one
  failing cell can't stop the rest.
- Fixed: pet targets PTM6-10 could point at the wrong pet after switching groups in RAID mode (the pet
  order followed rows that only update while the box is on screen); they now follow which pets exist.
- SIZE starts at 150%.
- The minimap button starts at the upper right of the map (most addons crowd the bottom left).
- The frames start in a fixed spot (a bit left of and above the screen's center) instead of wherever they were created.
- New `/ptm reset`: every setting back to the defaults (keys, colors, position), then the UI reloads.
- BLIZZARD FRAMES: "HIDE PARTY" is now called "RAID ONLY" (keeps only the game's raid frames).
- WHAT YOU SEE starts on RAID (the addon's own raid frames) for new setups.
- The box and the raid frames share one spot (their top-right corner): switching between them, or moving
  either, keeps them in the same place.
- Pets look like pets (box; pets in the raid frames come next): smaller bars (narrower and shorter), a small gap under the group, their own
  background (the group's background ends at member 5), and no dispel dot.
- BLIZZARD FRAMES: after switching to KEEP, the heading says "/reload to bring them back".
- TEST: group 1 now has a hunter with a pet, so the sample pets show right away.

## [0.9.0-beta1] - 2026-12-13
First public beta. What's in it:

- **Switch groups, target members.** Two group keys step through raid groups 1-8; target macros
  `/click PTM1` .. `/click PTM5` always target party 1-5 of the group you're on (in a raid you are party 1
  of your own group). `/click PTM6` .. `PTM10` target their pets. HOW IT WORKS makes the five macros in one
  click; the "?" by SWITCH GROUP KEYS has binding ideas (1-5, or Alt-1 to Alt-5). The rows are real unit
  buttons: click, @mouseover macros and Clique work, in combat too.
- **What you see:** RAID (the addon's own raid frames, every group, the selected one outlined in gold),
  BOX (a small window with the selected group), GRID2 (a gold marker on Grid2's frames) or BOTH.
- **For healers, per member:** class-colored health with an optional % or number; heal forecast (heals
  being cast, then your HoTs still to tick, each in its own color); HoT and shield icons with timers, big
  defensives first; a dispel dot and inner box for the kinds you pick (saved per class); crowd control
  shown as the spell's icon under the name, with a timer; threat on the mob; healer mana; a tank shield;
  tank cooldowns (Shield Wall, Divine Shield, Barkskin...); a pulsing glow under 25% health; and pets, in
  green under their group in the box.
- **Settings (`/ptm`):** presets CLEAN / TANK / HEALER / FULL over on/off switches; OPTIONS for whose HoTs,
  how many, timer styles, health text and tank cooldowns; DISPELS YOU CARE ABOUT; SIZE and width sliders,
  GRID cells; GROUPS PER ROW; TARGET ARROW left or right; BLIZZARD FRAMES (hide the game's party and raid
  frames, raid only, or keep). TEST RAID loads sample groups so every change shows right away, even solo.
- **Designer:** the target marker's look (Arrow, Chevrons, Triangle, Dot, Side bar, Brackets, Glow,
  Two-tone arrow, most with a "(glow)" version) and the heal forecast's look (Solid, Diagonal stripes,
  Diamond checker), with a live preview. Every color in the COLOR KEY can be changed.
- Works with the values WoW Forever hides from addons in combat: the game draws health, auras and heal
  amounts itself; the addon never reads the hidden numbers.
- DEBUG menu (title bar) with checks you can copy into a bug report.

## 0.1.0 – pre-release (local only)
- Cycle raid groups up/down with secure keybinds (default `` ` `` / `` SHIFT-` ``).
- `PTM1`–`PTM5` secure buttons target the current group's members (`/click PTM1`).
- Mini box: class-colored health, threat strip, dispel dot, HoT icons.
- Optional Grid2 box/arrow marker on the selected group.
- TEST mode with sample raid data, settings window (`/ptm`), minimap button.
