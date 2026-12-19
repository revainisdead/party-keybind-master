# Plan: Designer (looks you pick) and style sets

**Status: built (Dec 13 2026): Designer window with the target marker style and the heal forecast styles (HoTs / casts).**
The rest is a plan.** Internal: "style sets" as future content is an idea only (see
PLAN-post-launch.md); public text (README, CurseForge, changelog, in game) talks about
"styles" and the Designer, not packs.

## The idea

Everyone has a preference for how "this is my target" (and other cues) should look: an arrow,
a dot, brackets, a glow... Colors are already customizable (COLOR KEY). The Designer adds
**shapes and motion**, picked from a list, with a live preview. Later, new styles can arrive as
small data files (a "style set"), free, the same way content was planned in PLAN-post-launch.md.

## Built now

- **Designer** button in the settings title bar (left of Debug) opens a separate small window.
- **TARGET MARKER** dropdown: every registered style, with a one-line description and a live
  preview row (the same Row class as the real frames, drawn as selected).
- Picking a style redraws every row's marker right away (layout only, no aura rebuild).
  Saved as `PTM_DB.targetStyle`; unknown keys fall back to the built-in Arrow.
- **Styles are data.** `ns.styles.Register({ key, name, desc, place, pulse, nudge, build })`.
  `build(d)` draws with a tiny kit (Row:ShapeTarget): `d:Rect`, `d:Tri`, `d:Fade`, `d:At`, `d:Tex`,
  `d.H` (row height), `d.color` (the color key's target color), `d.DARK`.
  `place = "left"` sits left of the row (pointing at it); `"around"` wraps the row.
- **Sample set** `PartyTargetMaster/styles/Sample.lua`: Chevrons, Triangle, Dot, Side bar,
  Brackets, Glow, Two-tone arrow. Built-in: Arrow. Default: Bracket (glow).
- A style that errors is reported once (PTM error line) and the row simply shows no marker.
- **MACRO ICONS** (Dec 18 2026): icon sets for the target macros, one icon for party 1, one for party 2-5,
  one for the pets. `ns.styles.RegisterIcons({ key, name, desc, first, rest, pets })` (an icon: a game file id or
  an icon name). Picking a set re-icons the macros the addon made (`EditMacro`, out of combat); the player's own
  macros keep theirs. Built in: Party (default), Nature, Holy, Tides, Cleanse. Saved as `PTM_DB.iconSet`.
  Why: scrolling the game's macro icon list to find a good icon is slow; ready-made sets fix that.

## Next steps

- **Keybinds under the macro icons: built, in the Lab** ("Show macro keybinds", off by default). Under the
  Designer's macro row and the target macros window's squares: the key (short, e.g. S-1), "no key" (on a bar,
  no key) or "-" (not on a bar). Reads the default action bars (`GetActionInfo`, `GetBindingKey` on
  ACTIONBUTTON / MULTIACTIONBAR*), form bars and a key bound straight to `CLICK PTMn:LeftButton`. Other bar
  addons' own buttons aren't looked up yet. Moves to the main window once it has proven itself.

1. **More cues in the Designer**, same pattern (a registry + a kit + a dropdown + preview):
   - group pointer (the gold box / arrow), so the target/pointer arrow conflict can be solved by
     picking different shapes;
   - dispel look (dot, inner box, corner squares on/off);
   - low health (glow, pulse speed, border);
   - crowd control (strip, square, corner).
2. **Motion controls** per style, kept small: pulse on/off, nudge on/off (two switches).
3. **Preview with the real settings**: show 2-3 fake rows (a cursed one, a low one, the target).
4. **Style sets as files**: one Lua file per set in `styles/` (each registers its styles). The
   Designer lists them grouped by set ("Sample", "Clean", "Bold"...), with credits.
   - In the addon: sets ship with releases (the TOC lists them; a new file needs a game restart).
   - Optional separate addon "Party Target Master: Styles" that registers more styles when loaded
     (`ns` isn't shared across addons, so it would call a global `PTM_RegisterStyle`).
5. **Import / share**: a style as a short text string (key + parameters for a parametric style,
   not code) that players can paste in the Designer. Code-free on purpose: pasted Lua is unsafe.
   This needs "parametric" styles first (shape + sizes + colors as data instead of a build function).

## Open questions

- Which cues matter most after the target marker? (Proposed: group pointer, then dispel.)
- Parametric styles (shareable strings) vs build functions (more freedom, files only)?
- Separate styles addon, or everything ships inside the main addon?
- Per-mode styles (box vs raid vs GRID), or one style everywhere?
