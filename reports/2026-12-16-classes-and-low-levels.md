# Classes and low levels: bugs found and fixed

December 16, 2026. All of these are in **1.0.0**. Fixed in the repo, not released yet.

**In short:** one bug, on all 6 classes that can cure. The dispel box showed every kind the class can *ever* cure, from
level 1, whether or not you had the spell. At level 60 with everything trained, nothing was wrong, which is why it
wasn't noticed.

## The bugs, per class

Levels come from the game's own spell tables (Forever 1.60.1). "Wrong until" means: before that level, the box told you to
cure something you couldn't.

| # | Class | Kind shown | Wrong until | Spell that cures it |
|---|---|---|---|---|
| 1 | Paladin | Magic | **level 42** | Cleanse |
| 2 | Paladin | Disease, Poison | level 8 | Purify |
| 3 | Warlock | Magic | level 30 | Felhunter (Devour Magic) |
| 4 | Druid | Curse | level 24 | Remove Curse |
| 5 | Druid | Poison | level 14 | Cure Poison |
| 6 | Shaman | Disease | level 22 | Cure Disease |
| 7 | Shaman | Poison | level 16 | Cure Poison |
| 8 | Priest | Magic | level 18 | Dispel Magic |
| 9 | Priest | Disease | level 14 | Cure Disease |
| 10 | Mage | Curse | level 18 | Remove Lesser Curse |

**Bug 1 is the worst one:** a paladin healing dungeons from level 8 to 41 got a Magic box they could do nothing about.

**11. Trained late (all 6 classes).** The same happened at the right level if you hadn't been to the trainer yet.

## What happens now

- The box shows only the kinds you can cure. Each one turns on by itself when you learn its spell, in a fight too.
- In the settings, a kind you don't have yet is grayed out and says why, e.g. "You can't cure Magic yet (Cleanse, level 42)".
- **ALL** still shows everything. A mix you picked yourself is left alone.
- Settings saved by 1.0.0 follow the new rule too, if your class's own set was picked (the default).

## Checked, and fine

- **Warrior, Rogue, Hunter:** no cures, so they start with every kind, to call it out. On purpose, at every level.
- **Low ranks of HoTs, shields and big defensives:** every rank a class can train and put on other players is in our lists.
  No rank is missing, so low-level heals show.
- **Range:** it's measured with each healer's first heal, known from level 1.
- **All 9 classes at level 1:** the addon starts, targets and shows the frames without an error.

## Good to know

- **Warlocks:** the box counts as "can cure" once you can summon a Felhunter. It doesn't check that the Felhunter is out.
- **If the game doesn't say which spells you know,** your level decides. Then bug 11 can still happen; the others can't.
- **Not tried in the real game yet.** The tests use a pretend game. Worth one look: log in on any low-level healer, open
  `/ptm`, and check which kinds are grayed out under DISPELS YOU CARE ABOUT.

The tests are in `tests/test_classes.lua`. Before the fix, 12 of them failed (2 for each of the 6 classes).
