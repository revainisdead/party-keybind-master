# Classes and low levels: what was checked

December 16, 2026. Checked against the game's own spell tables (Forever 1.60.1).

**In short:** no bugs found. Every class has the right dispel kinds, and low-rank spells show like high-rank ones.

## The dispel box, per class

| Class | Shows | You can cure it from |
|---|---|---|
| Druid | Curse, Poison | Curse level 24, Poison level 14 |
| Mage | Curse | level 18 |
| Paladin | Magic, Disease, Poison | Magic level 42 (Cleanse), Disease and Poison level 8 |
| Priest | Magic, Disease | Magic level 18, Disease level 14 |
| Shaman | Disease, Poison | Disease level 22, Poison level 16 |
| Warlock | Magic | level 30 (Felhunter) |
| Warrior, Rogue, Hunter | every kind | never: shown so you can call it out |

**The box shows before you can cure, on purpose.** The colored outline, the dot and the settings are the same from level 1.
Until you have the spell it's information. You get used to it, and nothing changes when you learn to dispel.

(An earlier version of this report called that a bug, and a change hid the kinds you hadn't learned yet. That change was
taken out the same day. It was never released.)

## Low-rank spells

- **HoTs, shields and big defensives:** every rank a class can train and put on a player is in the addon's lists.
- **Icons:** the first rank shows with its time left, like the last rank. Big defensives still go first.
- **Heal forecast:** it reads small first-rank numbers ("32 over 12 sec") correctly.
- **A rank the addon doesn't know:** it learns it when you cast it. A tooltip without numbers means no forecast, and no error.

## Every class at level 1

All 9 start, target, fight and open the settings without an error.

## Not checked in the real game

The tests use a pretend game. In combat the real game draws the HoT and dispel icons itself, so it's worth a look on one
low-level healer: your first HoT on a party member, and a debuff from your class's kinds.

Tests: `tests/test_classes.lua`.
