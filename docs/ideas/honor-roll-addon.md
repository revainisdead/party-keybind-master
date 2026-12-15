# Plan: Honor Roll, the addon

**Status: plan (Dec 15 2026). Decided: its own addon, not part of Party Target Master.** The why and the
fairness rules are in [honor-roll.md](honor-roll.md). This file is the build plan: rules, data, events,
code, milestones.

## What it is, in one line

**When someone invites you, how they have treated other players shows under the invite. BOOM.** Plain
facts, recorded automatically. No score: you decide.

```
+-------------------------------------------+
|  Ada Brightwood invites you to a group.    |
|  ---------------------------------------   |
|  HONOR ROLL                                |
|  22 groups led, and not a soul sent away.  |
|  On the road: crossed paths 15 times,      |
|    never once drew steel first. Huzzah!    |
|        [ Accept ]      [ Decline ]         |
+-------------------------------------------+

+-------------------------------------------+
|  Billy Stonefist invites you to a group.   |
|  ---------------------------------------   |
|  HONOR ROLL                                |
|  Sent away 28 of 40 who joined,            |
|    19 of them while they were playing.     |
|  Relisted the group right after 5 of them. |
|  On the road: drew steel first 14 times,   |
|    9 on travelers 10+ levels younger.      |
|        [ Accept ]      [ Decline ]         |
+-------------------------------------------+
```

No record yet: "**Not yet on the Honor Roll.** Your paths have not crossed in a group."

## The one question (the test for every feature)

**Did they wrong other players, and how consistently?** Shown when they invite you, so you can choose.

That's the whole addon. A feature goes in only if it helps answer that question at that moment. "It
could also track professions / notes / damage / ..." is a no, however easy it would be: apps that do
everything lose their identity, hide bugs, and nobody knows how to use them. Small, clear and with
flavor (the herald's voice) beats big. When in doubt, leave it out.

## The destination: the master record (a community effort)

Decided Dec 15. Honor Roll's real goal is **one master record built from every user's witnessing**, so an
invite from a total stranger still shows how they've treated players, as seen by the whole community. One
user in a group is enough to put that group's facts on the record. The community protects the community.

```
 in game (any user)          your PC                    master server              everyone
+------------------+   +-----------------------+   +----------------------+   +------------------------+
| addon records    |-->| saved file: compact   |-->| merge all uploads:   |-->| master file per region |
| the acts only    |   | acts, no logs         |   | 1 act per kick, from |   | -> companion -> addon  |
| (no logs)        |   | companion uploads     |   | 2+ witnesses, checks |   |    (loaded at login)   |
+------------------+   | after logout/reload   |   | they were in group   |   | -> website (live: any  |
                       +-----------------------+   +----------------------+   |    name, any time)     |
                                                                              +------------------------+
```

- **An addon can't reach the internet**: it reads the master file at login (fresh each login), it never
  queries live. The **website** is the live view.
- **Stored and uploaded: only the extracted acts** (who did what, when, the base counts, the group it happened
  in, which user witnessed it). No logs, no chat, no positions, nothing else.
- **Merging (the server's job):** the same act from several witnesses counts once; an act counts only when
  its witnesses were in that group; one witness alone is held until a second confirms it (or shown as
  "seen by 1"); uploads per user are rate-limited; impossible acts (a player in two groups at once) are dropped.
- **Fake uploads** (someone editing their file to frame a player): the 2+ independent witness rule, plus a
  witness's acts weigh less if they're often contradicted by others in the same groups.
- **The master file stays small:** counts per player per region (the same fields as `people` below), not acts.
- **The website:** search any name, see the same plain facts as under the invite, and the same rules: no score,
  no notes, no comments. A player can read their own record and add one short reply to it.
- **Before going public:** read the game's terms on collecting and publishing data about other players;
  privacy of the witnesses (never shown who reported); hosting cost (it could share the server that hosts packs).

Order: the addon alone first (M0-M7, works with no server), then the companion + master server + website.
The data format is designed for upload from day one.

## The core rule: record mistreatment, never judge

Decided Dec 15, after looking at what other addons do. A score is the addon passing judgment, and to feed
a score an addon has to watch everything: damage, healing, deaths, time, AFK. Then it isn't keeping
players safe, it's watching them. Honor Roll does the opposite:

- **It records only how a player treated *other players*,** the specific acts in the list below, exactly
  as they happened. Nothing about how well anyone plays.
- **No score, no rating, no standing, no percentile, no ranking, no color grades.** Facts with their base
  ("28 of 40 who joined"), in one calm color. **The players decide** what they think of it.
- **Never recorded, ever:** damage or healing done, deaths, wipes caused, time played or time together,
  gear, professions, achievements, chat, where anyone goes (no locations, no following anyone: a road skirmish is recorded only as the act itself, when you or a user nearby witnesses it).
- **The kicked player is never marked.** Being removed from a group is something done *to* you: it goes on
  the kicker's record, never on the victim's.
- **The "were they playing?" check exists only to describe a kick or a vote-kick** (was the player
  removed while present and playing, or while AFK / offline / elsewhere?). It looks at the moment of the
  kick, stores one yes/no inside that kick, and keeps nothing else about anyone's activity.
- **No notes, ratings or tags, ever.** Notes get out of hand, need tidying by hand, are frozen in the mood
  you wrote them in (you feel differently later), and are judgment again. The facts update themselves and
  tell the story; nobody has to write or keep anything.
- **Not a grudge list.** No "add this player" button, no flags, no notes about others, ever. Grudge lists,
  blacklists and WANTED posters hold what *you* think of someone. Honor Roll holds what *they did*,
  automatically, the same way for everyone. Nobody can put a player on it out of anger.

## The acts it records (the full list)

Each is a count with its base, so a reader sees "how often", not just "ever":

| # | Act | Shown as | Source |
|---|---|---|---|
| 1 | **Removed players from their group** | "Sent away 28 of 40 who joined" | system messages + roster, while they lead |
| 1a | ...while those players were present and playing | "19 of them while they were playing" | the "were they playing?" check at the moment of the kick |
| 1b | ...within 5 minutes of joining | "7 within minutes of joining" (the walk-to-the-dungeon kick) | join time vs. kick time |
| 2 | **Kick and relist** | "Relisted the group right after 5 of them" | group finder: the leader's group is listed again within 2 min of a kick |
| 3 | **Started vote-kicks on players who were playing** | "Started 3 vote-kicks against players who were playing" | dungeon finder vote-kick prompt + the check |
| 4 | **Need on gear they can't use** | "Rolled Need on gear they can't use: 2 times" | loot roll messages + item type vs. their class |
| 5 | **Loot and leave** | "Left right after winning loot: 1 time" | won an item, left within 2 min, before the end |
| 6 | **Left right after a wipe** | "Left right after a wipe: 2 times" (of N wipes seen with them) | `ENCOUNTER_END` fail, then a leave within 2 min |

**On the road (world PvP)**: always the **last** part of a record. Same rules: what happened to other
players, counted with its base, no judgment. World PvP is part of the game on PvP rulesets; the record
doesn't say it's wrong, it shows **how** someone plays it, and you decide.

| # | Act | Shown as | Recorded when |
|---|---|---|---|
| 7 | **Drew steel first** | "Drew steel first 14 times (of 15 skirmishes seen)" | their first hostile act came before any from the other player |
| 8 | ...on far younger travelers | "9 on travelers 10+ levels younger" | the other player was 10+ levels lower (or a skull) |
| 9 | ...on someone already in a fight | "4 while they battled a beast" | the other player was fighting a mob, or under half health |
| 10 | **Kept a graveside vigil** | "Waited by the same grave: 2 times" | killed the same player 3+ times within 10 minutes |

Not recorded on the road: fair fights (both swung, similar levels), duels, battlegrounds and arenas, kill
counts, honor, ranks. The game's PvP statistics (killing blows etc.) are **not** used: a kill count isn't
mistreatment, and it would turn into a score.

Witnessed by you or anyone near (combat log where the client allows it, else your own combat events and
who targeted whom; checked in M1).

And the clean side, also a fact, also no judgment: "22 groups led: no one sent away", "Seen in 6 of
your groups". Most players' records are short and clean, and that's what most invites will show.

Not recorded, on purpose: ordinary leaving (people have lives; only leaving *right after loot* or *right after
a wipe* is listed), finishing or not finishing runs, being kicked, anything about skill.

**Kick and relist** is the clearest signal: a leader kicks someone and their group pops right back up in
the group finder, looking for a replacement. It doesn't prove why, but it shows what happened, and over many
groups the pattern is plain to see. That's the idea behind every line: **what happened, not a verdict.**

## Tone: fun, cozy, honorable (and never a judge)

- **The flavor is the identity.** Playful, cozy, a bit of old English, a dash of pirate, a lot of honor:
  a tavern ledger kept by a cheerful herald, not a police file. Less serious than the problem it solves,
  so it's fun to open.
- **No shame, no labels, no verdict.** Never "toxic", "bad", "criminal", "warning", "ganker". The fun is in
  the *wording*, never at someone's expense: the numbers stay exact, the player decides.
- **Clean records get the warmest lines.** Most players are decent; the addon should make them smile.
- Lore-flavored (Azeroth, taverns, roads, the realm), faction-neutral, no real lore characters. Short: it
  sits under an invite.

| Moment | Text |
|---|---|
| Window title | *The Honor Roll of Azeroth* |
| No record | "Not yet on the Honor Roll. Thy paths have not crossed... yet." |
| Clean group record | "22 groups led, and not a soul sent away." / "A fair captain, by all accounts." |
| Kicks | "Sent away 28 of 40 who joined, 19 of them while they were playing." |
| Kicked within minutes | "7 sent off before the dungeon door." |
| Kick and relist | "Relisted the group right after 5 of them." |
| Need on unusable gear | "Rolled Need on plate as a mage: 2 times. Fashion, perhaps." |
| Loot and leave | "Took the treasure and sailed off: 1 time." |
| Left right after a wipe | "Abandoned ship after a wipe: 2 of 8." |
| Clean on the road | "Crossed paths 15 times on the road, never once drew steel first. Huzzah!" |
| Drew steel first | "Drew steel first 14 times (of 15 skirmishes seen)." |
| Far younger travelers | "9 on travelers 10+ levels younger." |
| Already in a fight | "4 while they battled a beast." |
| Graveside vigil | "Waited by the same grave: 2 times." |
| Old events fading | "Old deeds fade from the roll, like ink in the rain." |
| Your own record (`/honor me`) | "Thine own ledger, as the realm sees it:" then the same facts |
| Footer, sometimes | "Ye be the judge." / "The ledger tells; thou decidest." |

## Names

**Name, decided Dec 15: Honor Roll.** A list of the honorable (a school's honor roll), the roll of names a
herald reads out, and WoW's loot roll (need-rolling is one of the acts it records). And a wink at the game's
"honorable kills". Earlier ideas, set aside: Group / Character / Blizz / BattleTag / Global / Forever
"Criminal Record" (the criminal framing punishes), DishonorableKills, RapSheet, Witness.

| Thing | Name |
|---|---|
| Addon | **Honor Roll** |
| Folder / TOC | `HonorRoll/`, `HonorRoll.toc` |
| Slash command | `/honor` (also `/hr`) |
| Saved variables | `HonorRoll_DB` (account-wide) |
| Addon message prefix (later) | `HONOR1` |
| Repo | `honor-roll` (new, same layout as `party-keybind-master`) |

## Other decisions (agreed)

- **Focus: behavior in groups and the group / dungeon finder.** Manual blacklists are everywhere, world PvP
  has a big shared addon already, and the one addon that records groups automatically scores people
  (performance, deaths, time). Automatic, judgment-free records of mistreatment are empty ground, on
  Retail too. **World PvP is in, as the last part of the record** ("On the road"), in the same style:
  the facts of how someone treats players they meet, never kill counts; built after the group core.
- **Own addon:** everyone who joins pickup groups needs it; it needs many installs (every install is a
  witness); it ships on its own schedule.
- **Only the witness needs the addon.** The player recorded never installs or agrees to anything: kicks,
  leaves and loot rolls show up for everyone in the group.
- **Local first.** Saved on your PC (saved variables); sharing in game and a central server later, the data
  format ready from day one.
- **The invite moment is ours.** Checked Dec 15: the one addon that records groups automatically shows its
  history in tooltips, its own windows and the group finder, but nothing when someone invites you. The
  lines under the invite are what Honor Roll is built around.
- **Every WoW version** (section below).
- Free, MIT. Same repo setup as PTM (lint, tests in Docker, `make dev`).

## Folder layout (apps, same doctrine as PTM)

```
honor-roll/
  Makefile                 make dev / test / check (copied from PTM)
  .luacheckrc
  scripts/deploy-local.sh
  tests/harness.lua        loads every TOC file with the game API mocked (copied from PTM)
  tests/test_record.lua    pure logic: parsing, the "were they playing" rule, counts, lines
  HonorRoll/
    HonorRoll.toc
    core/Core.lua          ns.core: DEFAULTS, HonorRoll_DB setup, Key(name, realm)
    core/Game.lua          ns.game / ns.can / ns.exceptions (every-version support)
    watch/Group.lua        ns.watch: the group right now (members, leader, join times)
    watch/System.lua       system messages -> kicks and leaves
    watch/Playing.lua      the "were they playing?" check, read only at the moment of a kick / vote-kick
    watch/Loot.lua         loot rolls -> need on unusable gear, loot and leave
    watch/Finder.lua       group finder -> kick and relist
    watch/Votes.lua        vote-kicks started, and on whom
    watch/Wipes.lua        encounter ends -> "left right after a wipe"
    watch/Road.lua         world PvP: who drew steel first, levels, already fighting, graveside vigil
    record/Record.lua      ns.record: store acts, counts per player (pure, tested)
    record/Lines.lua       counts -> the lines shown (pure, tested)
    show/Invite.lua        lines under the invite popup  <- THE feature
    show/Tooltip.lua       a line on player tooltips
    show/Finder.lua        group finder: leaders' and applicants' lines
    settings/Settings.lua  /honor window
    debug/Debug.lua        /honor debug: last acts, raw messages
    Events.lua             startup wiring
```

## Data (HonorRoll_DB)

**The key: who a character is, per version.** No BattleTag needed.

| Version | Key | Why |
|---|---|---|
| Forever | **"Firstname Lastname"** (+ ruleset if needed) | Forever names are first + last name; `UnitFullName` returns those two, not a realm. Unique except across the rulesets (Normal, PvP, Roleplay, Roleplay PvP): check in M1 whether one name can exist on two rulesets and how to read the ruleset |
| Every other WoW | **"Name-Realm"** | names are unique per realm |

The GUID is kept too, to spot renames.

```lua
HonorRoll_DB = {
  v = 1,
  settings = { invite = true, tooltip = true, finder = true, keepDays = 365 },
  people = {                  -- counts only for the acts in the list; nothing else about anyone
    ["Billy-Stormrage"] = {
      guid = "Player-...", class = "WARRIOR",
      first = 1765800000, last = 1765900000,  -- first / last time in a group with you
      groups = 6,             -- groups with you (the "seen in" line)
      led = 40,               -- players who joined a group they led
      sentAway = 28,          -- of those, removed by them
      sentAwayPlaying = 19,   -- ...while present and playing
      sentAwayFast = 7,       -- ...within 5 min of joining
      relisted = 5,           -- kicks followed by their group in the finder within 2 min
      relistLooked = 9,       -- kicks where the finder was looked at (the fair base for relisted)
      votesOnPlaying = 3, votesStarted = 4,
      needRolls = 30, needUnusable = 2,
      itemsWon = 6, lootAndLeave = 1,
      wipesSeen = 8, wipeLeaves = 2,
      skirmishes = 15, steelFirst = 14, steelFirstYounger = 9, steelFirstBusy = 4, vigils = 2,
    },
  },
  acts = {                    -- the raw log: the counts can always be rebuilt from it
    { t = 1765900000, k = "sentAway", by = "Billy-Stormrage", zone = "The Deadmines",
      sinceJoin = 140, playing = true },   -- the victim's name is not needed and not kept
  },
}
```

Act kinds: `joined` (a player joined a group someone led), `sentAway`, `relisted`, `voteStarted`,
`needUnusable` (and `needRoll` for the base), `won`, `lootAndLeave`, `wipe`, `wipeLeave`.

## How it records (watch/)

### watch/Group.lua: the group right now

- Events: `GROUP_ROSTER_UPDATE`, `PARTY_LEADER_CHANGED`, `PLAYER_ENTERING_WORLD`.
- Keeps `current = { leader, members = { [key] = { joined = time, guid, class } } }`.
- A member joins -> `joined` for the leader (the base: "of 40 who joined").
- A member gone without a "leaves" message -> removed (backup for the system message).

### watch/System.lua: kicks and leaves

`CHAT_MSG_SYSTEM`. Patterns **built from the game's own strings**, so every language works:

```lua
-- "%s leaves the party." -> "^(.+) leaves the party%.$"
local function Pattern(gs)
  return "^" .. gs:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%%%s", "(.+)") .. "$"
end
local RULES = {   -- GlobalStrings names: verify per version first (/dump ERR_UNINVITE_YOU)
  { kind = "removedMe", gs = "ERR_UNINVITE_YOU" },         -- "You have been removed from the group."
  { kind = "leave",     gs = "ERR_LEFT_GROUP_S" },         -- "%s leaves the party."
  { kind = "leave",     gs = "ERR_RAID_MEMBER_REMOVED_S" },-- raid version
  { kind = "removed",   gs = "ERR_UNINVITE_PLAYER_S" },    -- "%s has been removed from the group." (name to find)
}
function ns.record.ParseSystem(msg)  -- pure: returns kind, name (tested with sample strings)
```

- A removal is credited to the leader at that moment (`current.leader`): `sentAway` for the leader.
- `removedMe`: you were removed; the same act on the leader's record, and you know your own state exactly.

### watch/Playing.lua: were they playing? (only at the moment of a kick or vote-kick)

Read once, when a removal or vote-kick happens, for the player it happens to. Nothing is tracked over time
for anyone; the answer is one yes/no stored inside that act.

| Check | API |
|---|---|
| online | `UnitIsConnected(unit)` |
| not AFK | `UnitIsAFK(unit)` |
| in the same place | same instance / map as the group (`IsInInstance`, `UnitPosition` or map id) |
| took part lately | cast a spell in the last 3 minutes (`UNIT_SPELLCAST_SUCCEEDED`, only a timestamp of the last cast, kept in memory, never saved) or in combat now (`UnitAffectingCombat`) |

```lua
-- pure (tested): present and playing = online, not AFK, in place, and did something in the last 3 minutes
function ns.record.Playing(s)  -- s = { online, afk, inPlace, lastCast, now }
  return s.online and not s.afk and s.inPlace and (s.now - (s.lastCast or 0)) <= 180
end
```

### watch/Loot.lua: need on unusable gear, loot and leave

- `CHAT_MSG_LOOT`: "%s has selected Need for: %s" (`LOOT_ROLL_NEED`, verify) and the "won" message.
- Unusable: the item's armor / weapon type vs. the roller's class (`C_Item.GetItemInfo` -> class and
  subclass ids, a small class -> armor table). Off-spec is **not** counted: that's a judgment call.
- Loot and leave: won an item, then left within 2 minutes, before the run ended.

### watch/Finder.lua: kick and relist

- For 2 minutes after a removal you saw (or got), remember `{ leader, when }`.
- When you browse the group finder (`LFG_LIST_SEARCH_RESULTS_RECEIVED`), each result's leader
  (`C_LFGList.GetSearchResultInfo(id).leaderName`) is checked against that list -> `relisted`.
- Counted against `relistLooked` (kicks where the finder was looked at), so the base is fair.
- Optional (setting, off by default): after you're removed, one quiet search of the same activity.

### watch/Votes.lua: vote-kicks

- The dungeon finder's vote-kick prompt (`LFG_BOOT_PROPOSAL_UPDATE`, `GetLFGBootProposal()`; verify).
  Counted for the starter only when the game shows who started it; the target's Playing check at that moment.

### watch/Wipes.lua: left right after a wipe

- `ENCOUNTER_END(id, name, difficulty, size, success)`: a fail -> `wipe` (the base for everyone in the group);
  a leave within 2 minutes after -> `wipeLeave`.

## How it shows (show/)

### show/Invite.lua: THE feature

```lua
-- PARTY_INVITE_REQUEST: name, ..., inviterGUID (args to verify per version)
f:RegisterEvent("PARTY_INVITE_REQUEST")
f:SetScript("OnEvent", function(_, _, name, ...)
  local lines = ns.record.Lines(HonorRoll_DB.people[ns.core.Key(name)])  -- pure: counts -> lines
  local popup = StaticPopup_FindVisible and StaticPopup_FindVisible("PARTY_INVITE")
  if popup then ns.show.Under(popup, lines) end          -- our own font strings under the popup
end)
```

- Our own frame under the popup: the game's popup is never changed (taint-free).
- One calm color for everything. No red, no green: no grades.
- Group finder invites use another popup (`LFGListInviteDialog`): same lines there.

### show/Tooltip.lua

`TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)` (or `OnTooltipSetUnit` on older
clients): the shortest line ("Honor Roll: sent away 28 of 40 who joined", or "Honor Roll: 22 groups led,
no one sent away"); the rest while Shift is held.

### show/Finder.lua (after the invite works)

- As applicant: the leader's line on each listed group.
- As leader: each applicant's line (loot and leave, need on unusable gear), so good leaders are protected too.

## Lines (pure, tested)

```lua
function ns.record.Lines(p)   -- p = a people[] entry, or nil
  if not p then return { "Not yet on the Honor Roll." } end
  local out = {}
  if p.led > 0 then
    if p.sentAway == 0 then out[#out+1] = ("%d joined their groups: no one sent away."):format(p.led)
    else
      out[#out+1] = ("Sent away %d of %d who joined"):format(p.sentAway, p.led)
      if p.sentAwayPlaying > 0 then out[#out+1] = ("  %d of them while they were playing"):format(p.sentAwayPlaying) end
      if p.relisted > 0 then out[#out+1] = ("  relisted the group right after %d of them"):format(p.relisted) end
    end
  end
  if p.needUnusable > 0 then out[#out+1] = ("Rolled Need on gear they can't use: %d of %d rolls"):format(p.needUnusable, p.needRolls) end
  -- ... loot and leave, left right after a wipe, vote-kicks on players who were playing: same pattern
  out[#out+1] = ("Seen in %d of your groups since %s"):format(p.groups, date("%b %d", p.first))
  return out
end
```

Always the count **and** its base, so one event never looks like a habit ("1 of 1" reads as one time).

## Settings (/honor)

Same style as PTM (every choice visible, disable don't remove): invite lines on/off, tooltip on/off, group
finder on/off, keep history (90 days / 1 year / forever), clear my data, `/honor me` (your own record), debug.

## Every WoW version (Retail, Forever, Classic, SoD, TBC, Mists...)

**The language is the same everywhere (Lua 5.1); what differs is the game's API.**

### Detecting the game (reuse PTM's `DetectGame()` from `core/Core.lua`)

```lua
-- core/Game.lua: decided once at load
ns.game = { name = "Forever", build = 16001 }  -- Forever / Retail / Classic / SoD / Hardcore /
                                                 -- Anniversary / TBC / Wrath / Cata / Mists / Unknown
ns.game.is = { [ns.game.name] = true }
```

Build 16000-19999 = Forever; else `WOW_PROJECT_ID`; on Classic, `C_Seasons.GetActiveSeason()` tells SoD,
Hardcore, Anniversary. Every constant nil-guarded.

### Two kinds of branches, both in one place

1. **Capabilities first** (does the function exist?): they survive new patches and new versions.
   ```lua
   ns.can = {
     finder   = C_LFGList and C_LFGList.GetSearchResultInfo ~= nil,   -- kick and relist
     voteKick = GetLFGBootProposal ~= nil,                             -- dungeon finder vote-kicks
     tipProc  = TooltipDataProcessor ~= nil,                           -- new tooltip hooks
   }
   ```
2. **Named exceptions** for one version's quirks, all in `core/Exceptions.lua`:
   ```lua
   local X = {}
   if ns.game.is.Forever then X.removedPattern = "..." end   -- a message worded differently
   ns.exceptions = X
   ```
   The rest of the code reads `ns.can.*` and `ns.exceptions.*`, never `ns.game.is.*` directly.

### What differs (verify in game, M1 per version)

| Feature | Retail | Forever | Classic Era / SoD / Hardcore | TBC / Wrath / Cata / Mists Classic |
|---|---|---|---|---|
| Removals / leaves (system messages) | yes | yes | yes | yes |
| Invite popup lines | yes | yes | yes | yes |
| Kick and relist (group finder) | yes | check | the simpler LFG tool (check fields) | yes (check fields) |
| Vote-kicks | dungeon finder | check | none | Wrath and later |
| Need on unusable gear | rare (personal loot) | check loot rules | **big one** (group loot) | yes |
| Tooltip hook | `TooltipDataProcessor` | check | `OnTooltipSetUnit` | either (check) |

A row a version can't do stays in the settings, grayed out with "not on this version".

### TOC files: one per version

`HonorRoll_Mainline.toc`, `_Vanilla.toc` (Classic Era, SoD, Hardcore, Anniversary), `_TBC.toc`, `_Wrath.toc`,
`_Cata.toc`, `_Mists.toc`, each with its `## Interface:` number, all listing the same Lua files. Forever: the
plain `.toc` (`## Interface: 16001`); check which suffix Forever reads.

## Later phases

- **Sharing in game** (`C_ChatInfo.SendAddonMessage`, prefix `HONOR1`): swap first-hand acts with other users
  who were in that group; an act counts from 2+ different witnesses. Note: Forever's server quietly blocks
  some addon messages and all of them inside instances (other addons had to pass data by whisper).
- **The master record** (companion app + master server + website): see "The destination" above.

## Milestones

| # | What | Done when |
|---|---|---|
| M0 | New repo: Makefile, lint, harness, TOC, empty apps, `/honor` prints "hello" | `make dev` green, loads in game |
| M1 | Check in game: each GlobalString, the invite event args, loot messages, the finder fields | the RULES table has the right names |
| M2 | Recorder: Group + System + Playing -> `acts` and counts; `/honor debug` lists the last 20 | a friend removes you while you play: recorded as "while playing" |
| M3 | **Invite lines** under the invite popup | a friend invites you, you see their lines |
| M4 | Tooltip line; Loot (need on unusable gear, loot and leave); Wipes | |
| M5 | Finder (kick and relist), Votes | a friend removes you and relists: recorded |
| M5b | On the road: drew steel first, far younger travelers, already in a fight, graveside vigil (`watch/Road.lua`); last lines of the record | a friend on the other faction attacks you first: recorded |
| M6 | Settings window; history length; clear data; `/honor me` | |
| M7 | A week of real pickup groups; tune wording; then CurseForge | |
| M8 | Companion app: watches the saved file, uploads new acts, downloads the master file | a second PC's witnessing shows on your invite after a login |
| M9 | Master server: merge, 2+ witnesses, rate limits; master file per region | |
| M10 | Website: search any name; your own record and reply | |
| later | Sharing in game (where the server allows addon messages) | |

## Tests to write first (tests/test_record.lua)

- `ParseSystem`: each sample message -> the right kind and name; unrelated messages -> nil.
- `Playing`: offline / AFK / elsewhere / no cast for 3 min -> not playing; present and casting -> playing.
- `Add(act)`: a removal raises the leader's `sentAway` (+ `sentAwayPlaying`, `sentAwayFast`); **nothing**
  changes on the removed player's entry.
- `Lines`: nil -> "Not yet on the Honor Roll."; a clean leader -> the "no one sent away" line; the example
  above -> the exact lines; every line has its base.
- Rebuild: counts rebuilt from `acts` equal the stored counts.
