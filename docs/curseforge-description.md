# Party Target Master

**One key picks your raid group. Five keys target its members. Raid frames that show a healer what matters.**

Party Target Master turns any raid back into the 5-player party you already know how to heal: switch groups
with one key, target party 1 to 5 of that group with the same binds you use in dungeons, and see health,
incoming heals, HoTs, dispels and range at a glance.

Made for **WoW Forever**.

![Raid frames with TEST RAID on: four groups, the pointer under the selected one](https://raw.githubusercontent.com/revainisdead/party-keybind-master/main/art/screenshots/raid-frames-test.png)

---

## The idea

In a 5-player group, healing is easy: party members 1 to 5, five keys, done. In a raid, that stops working.
Party Target Master brings it back.

- **One key switches the group.** Step through raid groups 1 to 8, forward and back. Had party 2
  targeted? Switching targets party 2 of the new group (a smaller group: its last member).
- **Five keys target its members.** Party 1 to 5 always means the group you're on, so the binds you
  already know from dungeons work in every raid. They count in the raid's own order, top to bottom as you see them.
- **The group follows your target.** Click someone in another group in the raid frames (in combat too) and that
  group becomes the one you're on. Target them any other way (a macro, focus) and it follows out of combat. In
  combat it follows in raids of two groups; with three or more, back to your own group right away and to the
  others when the fight ends.

Target a group, then target a party member. That's it.

## Target your way

| Key | Targets |
|---|---|
| 1 or Alt-1 | party 1 |
| 2 or Alt-2 | party 2 |
| 3 or Alt-3 | party 3 |
| 4 or Alt-4 | party 4 |
| 5 or Alt-5 | party 5 |

Use your 1-5 keys if they're free, or Alt-1 to Alt-5 if your spells sit there. Prefer no keys at all?
Click a member, or use your mouseover macros: the frames work with those too. One click in the settings
makes the five target macros for you; drag them onto your bar and bind.

![The five target macros on an action bar, bound to keys 1-5](https://raw.githubusercontent.com/revainisdead/party-keybind-master/main/art/screenshots/target-macros-bar.png)

Pets have their own five targets, in the same order they show under their group. Pets are off at first: one switch
in the settings turns them on.

The group keys have an on/off light in the settings: switch it off and your own binds on those keys work again.

## See what a healer needs

Pick how the group shows on screen:

- **Raid:** the addon's own raid frames, every group at once. A pointer marks the group you're on and a
  gold box marks your target (or swap them: pointer on your target, box around the group).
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
- **Healer mana** and a **tank shield**
- **A low-health glow** just above and below the bar when someone drops under 25%
- **Out of range** (past 40 yards): the whole row goes gray and faded, so you know who you can't heal right now.
  Offline members look the same and say "offline"
- **Pets** under their group, if you want them (one switch)

## Simple settings

Type **/ptm**.

- **Presets:** Clean, Tank, Healer or Full. Or switch on exactly the parts you want.
- **Test Raid** fills the frames with sample groups, so every change shows right away, even solo.
- **Every change shows right away.** Click a setting and see the result on screen.
- **Arrow Designer:** pick the pointer's look (arrows, bars, brackets, most also with a glow or a soft pulse)
  and the heal forecast's style, with a live sample group.
- **Colors:** click any color in the color key to change it.
- **Size, width and position:** a slider and a Move button.
- **Blizzard frames:** hide the game's party and raid frames while these show, keep only its raid
  frames, or keep them all.

## Free

Free and open source (MIT).
