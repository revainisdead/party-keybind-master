# Design rules

## Settings: few, visible, felt

Lots of addons give the user every setting imaginable, and maybe 1 in 10 is one they'd
actually use. That is bad design and **PTM never does it.**

1. **Modes, not toggles.** Offer a few clearly different ways to use the addon
   ("Raid", "Box", "Grid2", "Both"; "Clean", "Tank", "Healer", "Full") instead of a dozen switches that
   combine into states nobody can picture.
2. **Every choice changes the screen right away.** If clicking it doesn't visibly change
   something the user can see and feel, it doesn't belong in the window. A big TEST RAID
   button at the top loads sample raid groups, so every click shows its effect even when solo.
3. **Each choice is a picture of itself.** Tiles show a tiny drawing of the result (the box,
   the outlined raid frames, the row with its strip/dot/icons), so you think about what the
   setting *does*, not what a word means.
4. **Each section has its own color.** Red = test, gold = how it works, purple = keys, blue = what you
   see, green = presets, silver = options, teal = size, orange = groups per row, pink-violet = arrow designer,
   green = target arrow, amber = pointer style, pink = dispels, light blue = Blizzard frames. The color helps you tell sections apart at a
   glance; it is not a legend you need to learn (the color key panel is a separate thing).
5. **Hide what doesn't apply.** PRESETS, OPTIONS, SIZE, DESIGNER, DISPELS and the like disappear in
   GRID2 mode (nothing of ours to style); POINTER STYLE shows in GRID2 / BOTH / RAID; GROUPS PER ROW only in
   RAID; the color key only appears when the frames have colors.
   That's for whole sections. A single setting inside a shown section is **grayed out and
   unclickable** when it doesn't apply (e.g. "CC timer" while Crowd control is off), never removed;
   its tooltip says why. In combat that goes for everything that moves or resizes the frames.
   Presets never add or remove sections: a section tied to a switch (DISPELS YOU CARE ABOUT and the
   Dispel dot) stays where it is and grays out, showing NONE, while the switch is off.
6. **Presets drive the individual switches, visibly.** When a few related on/off choices are
   worth keeping (dispel kinds), put presets on top and the individual switches right below.
   Clicking a preset flips the switches where you can see it; flipping a switch lights whichever
   preset now matches. Nothing is hidden behind the preset.
7. **Group like with like.** Like settings sit together (test, how it looks, what it shows, keys).
   Folding sections (click a heading to fold it away) is switched off for now, since the window is
   clean without it; the code stays behind `FOLDABLE` in settings/Settings.lua if the window grows.
   Detail follows rule 6: presets (Clean / Tank / Healer / Full) over half-height switches; when
   the switches match no preset, the heading says "custom" and nothing is lit.
8. **PRESETS switches are on/off only.** Anything with more than two states, or a matter of taste
   (whose HoTs, how many, timer style, % or number), lives in OPTIONS, grayed out while its part is off.
9. **No migrations before 1.0.** Until release, old saved settings are simply ignored.
10. **Before adding a setting, ask:** can this be a sensible default instead? Can it fold into an
   existing mode? Would most players ever touch it? If the answer is default / yes / no, don't add it.

## Settings removed in the redesign (and where they went)

| Old setting | Now |
|---|---|
| Mini box on/off, Grid2 marker off/box/arrow | **What you see**: Box / Pointer / Both + Pointer style |
| Extra icons on/off, HoT icons off/mine/all, max HoTs 1–5 | **PRESETS**: Clean / Tank / Healer / Full switches; whose HoTs and Max HoTs (1–5, default 3) in **OPTIONS** |
| Curse/Magic/Disease toggles, dispel priority | **Dispels you care about**: presets (All / My class / None) + Curse, Magic, Disease, Poison toggles. Priority removed; dot order is Curse → Magic → Disease → Poison |
| TEST mode button | Kept, big and first: red **TEST RAID** button with a picture of sample groups, MOVE beside it |
