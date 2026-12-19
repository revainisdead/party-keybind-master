# Changelog

## [Unreleased]

## [1.0.5] - 2026-12-19

- The Lab is open to everyone: experimental settings to try, in their own window (the Lab button at the top of the settings window). Found a bug? Report it on GitHub or CurseForge.
- Per-character settings: a character's first login keeps your settings from before, not the last character's (a new key on your hunter showed up on your druid).
- Healers' mana stays visible on your target: it moves up inside the gold box instead of hiding under it.
- The description's Top features list HoT Projected Healing and Incoming Direct Heals.
- The description mentions per-character settings and the target macros' icons.
- Your HoTs now show solid by default, in their lighter color, so they look different from heals being cast (still striped). Pick any style in the Arrow Designer.
- In the Lab: Me in spot 1, Reverse target order (key 1 targets the group's bottom member), Show macro keybinds (the key each target macro is on), Fix hunter hawk frame (on/off and where), and Move pet happiness icon.

## [1.0.4] - 2026-12-19

- The description starts with what makes the addon different.
- Priority role (was Tank shield): healers now get the healer cross before their name too, next to the tank shield. On by default; the switch sits next to Pets.
- Fix Hunter Hawk Frames: the hawk timers the game hides after you move the pet frame in Edit Mode show again, under your player frame. On by default for hunters.
- WHAT YOU SEE: the RAID picture is no longer dark and hard to see.
- Each character keeps its own group keys (and their on/off switch), PRESETS and OPTIONS. Your current settings carry over, and a new character starts with the last one's.

## [1.0.3] - 2026-12-18

- Shorter, clearer descriptions in the settings, the target macros window and the Arrow Designer.
- The group keys' on/off switch shows a green check when on and a dim gray X when off (was a green light).
- Target macros window: a second row of squares for the pet macros (PTM6-10). Each square is on (drag it to your
  bar) or off (click to make just that macro); right-click deletes a macro the addon made. CREATE ALL 5 MACROS still
  makes only the member macros 1-5. New icons: party 1 has its own, 2-5 share one, pets show Mend Pet.
- Arrow Designer: new MACRO ICONS section. Pick an icon set (Party, Nature, Holy, Tides, Cleanse) and the target
  macros the addon made change their icons at once; your own macros keep theirs. Under the sets, your macros 1-5
  with their icons: drag one to your bar, right-click deletes it, click a dimmed one to make it.
- CREATE ALL 5 MACROS puts them in the General macros, shared by all your characters (it used to put them on the
  character tab once you had 36 general macros). The character tab only when General is full.
- Retail (Midnight) can install and load the addon now (tested in game). It's new there, so please report anything odd.
- Fixed: a group key (e.g. Tab) now also moves your target to the same party number in the other group when your
  target is out of range (it used to switch the group but leave the target where it was).

## [1.0.2] - 2026-12-18

- Fixed: in a raid, after a group key (e.g. Tab) the box could jump back to the other group a moment later, so the
  target keys 1-5 picked people in the wrong group. Happened when the game counted the whole raid as your party
  (members far away, e.g. outside an instance). Following your target to its group still works when they're close.

## [1.0.1] - 2026-12-16

- The default pointer style is now Bracket (glow), was Arrow. A style you picked yourself in the Arrow Designer stays.
- The settings window keeps its size and place in every WHAT YOU SEE mode. Settings that do nothing in the mode you
  picked stay where they are, grayed out, and their tooltip says why (they used to disappear). Same for the color key.
- POINTER STYLE is now GRID2 MARKER, right under WHAT YOU SEE: it only marks Grid2's frames (GRID2 and BOTH). In RAID
  the group's mark is set in TARGET ARROW, and its box is always a box.
- The Arrow Designer's button shows your pointer as it looks now. In Test Raid you can also click the pointer on the
  frames to open the Designer.
- The Arrow Designer's preview is a clean group of 5 with class colors. Test Raid is there for everything else.
- Settings window: BLIZZARD FRAMES moved to the left column, the Arrow Designer to the end of the right one.
- The group keys' help (the "?") says they start on ~ and Shift-~, that Tab and Shift-Tab are a good idea too, and that
  the green light turns them off. The settings show the key as ~ (it was a tiny `).

## [1.0.0] - 2026-12-15

**Switching groups and targeting**
- The group key keeps your party number: with party 2 targeted, it targets party 2 of the new group. If that group
  is smaller, it takes its last member, and goes back to your number in the next group that has it. Any other
  target (an enemy, someone you clicked) stays as it was.
- The selected group follows your target. Click someone in another group in the raid frames and that group is
  selected, in combat too. Target them another way (a macro like `/target focus`, another frame) and it follows
  too, at the latest when the fight ends.
- Someone joins, leaves or is moved mid-fight: the target keys, the group keys, the box and the pet targets follow
  the new roster right away.
- Groups keep the raid's own order: party 1 is the first member of the group, not always you.
- Pet targets PTM6-10 follow the pets in the order they show under the group.
- An on/off light next to the group keys: off, and your own binds on those keys work again. Picking a key that
  already does something in the game tells you what it was.
- The keys work while the UI is hidden (Alt-Z).

**Frames**
- Out of range (40 yards): the whole row goes gray and faded. Offline members look the same and say "offline".
- Each group's pets show under it in the raid frames too: green, smaller, coming and going in combat. Pets are off by
  default; one switch turns them on.
- The group you're on gets the pointer and your target a gold box on its row, or the other way round (TARGET ARROW).
- Crowd control shows on real group members, for everything the game counts as crowd control.
- Every rank of Wild Growth, Lifebloom, Riptide, Earth Shield and Sacred Shield shows, and a rank the addon doesn't
  know is learned when you cast it. Wild Growth's heal forecast covers the whole party it lands on.
- Tank cooldowns count as big defensives: one gold-framed icon, first in line.
- Heals being cast are drawn as stripes, like your HoTs, each in its own color.
- Threat shows only on the strip at the front of the row. The low-health glow sits just above and below the bar.
- Clearer lines and colors: thicker boxes, a deeper blue for shamans, light orange for disease.
- Groups that don't fit side by side on your screen wrap to the next row.

**Settings**
- New setups start on the addon's own raid frames, at 150% size, a bit left of and above the center of the screen.
- The box and the raid frames share one spot, so switching between them keeps them in place.
- The Arrow Designer (was: Designer) previews a sample group of 5. New styles: Bracket, which runs the whole length of
  what it marks, and the game's orange arrow. Most styles also come with a still glow or a soft pulse.
- The gold box, the pointer and the out-of-range gray can be recolored in the color key.
- What doesn't apply right now is grayed out, and its tooltip says why. In combat that includes everything that would
  move or resize the frames.
- The settings window shrinks to fit a small screen. The target macros can be split over account and character slots.
- BLIZZARD FRAMES: "HIDE PARTY" is called "RAID ONLY" now. Edit Mode shows the game's party and raid frames while it's
  open, so you can change their settings, and they hide again when you close it.
- The minimap button starts at the upper left of the map.
- `/ptm reset` puts every setting back to its default.

**Fixes and speed**
- Raid frames could show only some of your group, or only group 1.
- TEST RAID on when a fight started kept the real raid frames hidden until it ended.
- After someone left mid-fight, a row could keep showing the icons of who was there before.
- A HoT on someone outside your group showed as healing on yourself.
- Your pet looked out of range when you were on your own.
- Changing GROUPS PER ROW could shove the frames across the screen.
- The crowd control icon could spill outside its row.
- A color picker could stay on screen after Esc; moving the frames while changing WHAT YOU SEE left the green overlay behind.
- A /reload in the middle of a fight sets the frames up as soon as the fight ends.
- Names that load late ("Unknown") update as soon as the game knows them.
- Faster: your target shows on the next frame, and a change to one member redraws only that member.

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
