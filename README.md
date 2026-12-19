# Party Target Master

**Use a keybind to target your raid's individual party groups, then target that group's members your way: keybinds, clicks, or mouseover.**

**Top features**

- **Target the actual group**, not just a party member: one key steps through the raid's groups.
- **The same 5 keys reach the whole raid.** Keys 1-5 always target members 1-5 of the group you're on.
- **HoT Projected Healing:** see the healing your HoTs still have to tick, right after the health. Few addons show this.
- **Incoming Direct Heals:** heals being cast on someone show too, in their own pattern and color.
- **See tank and healer roles** right on the raid frames: the tank shield, the healer cross, the healers' mana.
- **Mix and match:** customize your target arrow, how you target, and the colors.
- **Fix Hunter Hawk Frames:** moved your pet frame in Edit Mode and your hawk timers vanished? A game bug: they're back, under your player frame.

Party Target Master turns any raid back into the 5-player party you already know how to heal, with raid frames that show health, incoming heals, HoTs, dispels and range at a glance.

Made for **WoW Forever**. Also runs on **Retail** (Midnight): new there, so please report anything odd.

![Raid frames with TEST RAID on: four groups, the pointer under the selected one, your target in a gold box](https://raw.githubusercontent.com/revainisdead/party-target-master/main/art/screenshots/raid-frames-test.png)

---

## The idea

In a 5-player group, healing is easy: party members 1 to 5, five keys, done. In a raid, that stops working. Party Target Master brings it back.

- **One key switches the group.** Step through raid groups 1 to 8, forward and back. Had party 2 targeted? Switching targets party 2 of the new group (a smaller group: its last member).
- **Five keys target its members.** Party 1 to 5 always means the group you're on, so the binds you already know from dungeons work in every raid. They count in the raid's own order, top to bottom as you see them.
- **The group follows your target.** Click someone in another group in the raid frames (in combat too) and that group becomes the one you're on. Target them any other way (a macro, focus) and it follows too, at the latest when the fight ends.

Target a group, then target a party member. That's it.

<!-- GIF SPOT: party targeting, the main feature. Save it as art/screenshots/party-targeting.gif, then replace this
     comment with the line below, here and (at the same place) in docs/curseforge-description.md:
![Switching raid groups with one key, then targeting party 1 to 5](https://raw.githubusercontent.com/revainisdead/party-target-master/main/art/screenshots/party-targeting.gif)
-->

## Target your way

| Key | Targets |
|---|---|
| 1 or Alt-1 | party 1 |
| 2 or Alt-2 | party 2 |
| 3 or Alt-3 | party 3 |
| 4 or Alt-4 | party 4 |
| 5 or Alt-5 | party 5 |

Use your 1-5 keys if they're free, or Alt-1 to Alt-5 if your spells sit there. Prefer no keys at all? Click a member, or use your mouseover macros: the frames work with those too. One click in the settings makes the five target macros for you, named PTM 1 to PTM 5 so you can tell them apart on your bar. Drag them there and bind your keys.

![The five target macros on an action bar, bound to keys 1-5](https://raw.githubusercontent.com/revainisdead/party-target-master/main/art/screenshots/target-macros-bar.png)

Pets have their own five targets, in the same order they show under their group. Pets are off at first: one switch in the settings turns them on.

The group keys have an on/off switch in the settings (a green check when on): switch it off and your own binds on those keys work again.

## See what a healer needs

Pick how the group shows on screen:

- **Raid:** the addon's own raid frames, every group at once. A pointer marks the group you're on and a gold box marks your target (or swap them: pointer on your target, box around the group).
- **Box:** a small window with the group you're on.
- **Grid2:** a marker for the selected group on your Grid2 raid frames.
- **Both:** the box plus that marker.

Each member shows, at a glance:

- **Health,** with an optional number (% or amount)
- **Heal forecast:** heals being cast, then your HoTs still to tick, each in its own color and style
- **HoT and shield icons,** with timers; big defensives and tank cooldowns (Shield Wall, Barkskin...) first, gold-framed
- **A dispel box** for the kinds *you* can cure (your class is picked for you)
- **Crowd control:** stuns, fears and sheep, with a timer
- **Threat** on the mob, from safe to "it's on them"
- **Priority role**: a **tank shield** and a **healer cross** before the name, and **healer mana**
- **A low-health glow** just above and below the bar when someone drops under 25%
- **Out of range** (past 40 yards): the whole row goes gray and faded, so you know who you can't heal right now. Offline members look the same and say "offline"
- **Pets** under their group, if you want them (one switch)

## Already use Grid2? Keep it

Party Target Master works with **Grid2**. Your Grid2 frames stay exactly as you set them up, and a gold box (or an arrow, if you like that better) shows which group you're on, right on top of them.

![A gold box around the selected group on Grid2's own frames](https://raw.githubusercontent.com/revainisdead/party-target-master/main/art/screenshots/grid2-marker.png)

- The group keys, the target macros and the pet targets all work the same.
- Pick **Grid2** in the settings and nothing else shows: no extra frames, and Blizzard's own frames are left alone. Pick **Both** to add the small box with your group.
- Use a Grid2 layout that keeps each raid group together, like *By Group*.
- Don't use Grid2? You don't need it. The raid frames are built in.

## Hunters: your hawk timers are back

Moved your pet frame in Edit Mode and your hawk timers vanished? That's a bug in the game. Party Target Master shows them again, under your player frame. On by default for hunters.

![The hawk timers back under the player frame, with the pet frame moved](https://raw.githubusercontent.com/revainisdead/party-target-master/main/art/screenshots/hunter-hawk-fix.png)

## Simple settings

Type **/ptm**.

- **Presets:** Clean, Tank, Healer or Full. Or switch on exactly the parts you want.
- **Test Raid** fills the frames with sample groups, so every change shows right away, even solo.
- **Arrow Designer:** pick the pointer's look (arrows, bars, brackets, most also with a glow or a soft pulse) and the heal forecast's style, with a live sample group, plus the icons of your target macros. Its button shows the pointer you have now, and in Test Raid you can click the pointer itself to get there.
- **Colors:** click any color in the color key to change it.
- **Size, width and position:** a slider and a Move button.
- **Blizzard frames:** hide the game's party and raid frames while these show, keep only its raid frames, or keep them all.
- **Per character:** each character keeps its own group keys, presets and options. The look is the same on all of them.

## Free

Free and open source (MIT).

## Found a bug?

Report it on [GitHub](https://github.com/revainisdead/party-target-master/issues) or in the comments on CurseForge. The source code is [on GitHub](https://github.com/revainisdead/party-target-master) too.

<!-- GitHub only, from here on. Everything above is docs/curseforge-description.md (tests/test_docs.lua checks it). -->

## Install

Get it on [CurseForge](https://www.curseforge.com/wow/addons/partytargetmaster), or search for **PartyTargetMaster** in the CurseForge app (World of Warcraft, Forever or Retail).

![Party Target Master 1.0.0 in the CurseForge app](art/screenshots/curseforge-1.0.0.png)

*December 15, 2026: version 1.0.0, the first full release.*

## Development

Building, testing and releasing: [docs/github-dev.md](docs/github-dev.md). What the addon promises, and the tests that check it: [docs/FEATURES.md](docs/FEATURES.md). License: [MIT](LICENSE).
