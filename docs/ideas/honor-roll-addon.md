# Plan: Honor Roll, the addon

**Status: plan (Dec 15 2026). Decided: its own addon, not part of Party Target Master.** The why, the
behaviors and the fairness rules are in [honor-roll.md](honor-roll.md). This file is
the build plan: folders, data, events, code, milestones.

## What it is, in one line

**When someone invites you, their record shows under the invite. BOOM.** Everything else (recording,
stats, settings) exists to feed that moment.

```
+-------------------------------------------+
|  Ada Brightwood invites you to a group.    |
|  ---------------------------------------   |
|  HONOR ROLL: Exalted                       |
|  "A most worthy companion. Finishes what   |
|   she begins: 21 of 22 runs."              |
|  Kept every member who did their duty.     |
|        [ Accept ]      [ Decline ]         |
+-------------------------------------------+
```

And for a leader with little honor, the same calm voice, facts in plain numbers:

```
|  Billy Stonefist invites you to a group.   |
|  HONOR ROLL: Unfriendly                    |
|  "Honor not yet earned. Of 40 who joined,  |
|   28 were sent away, 19 mid-duty."         |
```

No record yet: "**Not yet on the Honor Roll.** Your deeds together are yet to be written."

## Decisions (agreed)

- **Focus (Dec 15, after checking what already exists): behavior in groups and the group / dungeon
  finder.** Manual blacklists and ratings are everywhere, and world PvP already has a big shared addon;
  automatic, fair, honor-first judgment of group behavior is nearly empty, and on Retail empty. So the
  first versions do groups only; world PvP waits for a later phase (the section below stays as the plan for it).
  What sets Honor Roll apart: the standing **under the invite**, the **fair-kick** check, **kick and relist**,
  **behavior percentiles**, **honor first**, and **every version including Retail**.

- **Own addon**: everyone who joins pickup groups needs it, not only healers; it needs many installs
  (every install is a witness); its arguments stay away from Party Target Master; it ships on its own schedule.
- **Only the witness needs the addon.** The player being recorded never has to install or agree to anything:
  kicks, leaves and loot rolls show up for everyone in the group.
- **Not a grudge list.** No "add this player" button, no flags, no notes about others, ever: grudge lists,
  blacklists and WANTED posters record what *you* think of someone (revenge). Honor Roll records what
  *they did*, automatically, measured the same way for everyone. Nobody can put a player on it out of anger.
- **Facts from the game only**: system messages, loot rolls, the group roster, activity. No chat
  scanning, no free-text reports, no tracking people outside your groups, no skill rating.
- **Numbers, not labels**: "kicked 28 of 40", never "toxic".
- **Local first.** Everything is saved on your PC (saved variables). Sharing in game and a central server
  come later; the data format is ready for them from day one.
- Free, MIT, like Party Target Master. Same repo setup (lint, tests in Docker, `make dev`).

## Names

**Name, decided Dec 15: Honor Roll.** A list of the honorable (a school's honor roll), the roll of
names a herald reads out, and WoW's loot roll (need-rolling is one of the deeds it records). And a wink at
the game's "honorable kills", which are rarely honorable. Earlier ideas, set aside: Group / Character /
Blizz / BattleTag / Global / Forever "Criminal Record" (the criminal framing punishes; see the tone rules),
DishonorableKills, RapSheet, Witness.

| Thing | Name |
|---|---|
| Addon | **Honor Roll** |
| Folder / TOC | `HonorRoll/`, `HonorRoll.toc` |
| Slash command | `/honor` (also `/hr`) |
| Saved variables | `HonorRoll_DB` (account-wide: the record is yours, across characters) |
| Addon message prefix (later) | `HONOR1` |
| Repo | `honor-roll` (new, same layout as `party-keybind-master`) |

## Tone: celebrate honor, never brand a criminal

The point is that bad behavior is **seen**, but nobody should **feel punished** opening it. Shame makes
people defensive, quit, or attack the addon; recognition makes them want more of it. So:

- **Lead with honor.** The headline is always a standing, worded as an achievement: "Exalted", "a most
  worthy companion". Good players (most players) get praise they'll want to show off.
- **Low honor is stated calmly, never as an accusation.** "Honor not yet earned", never "toxic", "criminal",
  "bad". The facts are always there (one line down) so anyone can check them.
- **The standings are WoW's own reputation ladder**, applied to a person: Exalted, Revered, Honored,
  Friendly, Neutral, Unfriendly, Hostile, Hated. Players already know what each means. A new or unknown
  player is **Neutral**, as in the game.
- **Your own standing is a goal**, like a reputation grind: `/honor me` shows yours, what lifts it (finish runs,
  keep members who do their duty, fight fair), and congratulates you when you rise.
- **The voice: a herald of Azeroth.** Mock-official, old-fashioned, a little sarcastic, warm. Lore-flavored
  (Azeroth, the Light, the realm), faction-neutral, never naming real lore characters.

### The herald's phrasebook (first draft)

| Moment | Text |
|---|---|
| Window title | *The Honor Roll of Azeroth* |
| Your standing rises | "Hear ye! By decree of the Honor Roll, **Ada Brightwood** is now **Revered**. Azeroth is better for it." |
| You reach Exalted | "Let it be known in every inn from Stormwind to Orgrimmar: a citizen of unimpeachable honor walks among us. Congratulations, you are a working member of Azerothian society." |
| Finished a run | "Another deed inscribed. The roll grows longer, and so does your legend." |
| Kept a member who was doing their duty | "Mercy noted. The Honor Roll remembers." |
| Fair fight in world PvP | "An honorable duel, fought as equals. The bards approve." |
| A player with low honor | "Honor not yet earned." / "The roll records some... irregularities." |
| Ganking | "Struck a foe of far lesser years: 9 times witnessed." |
| Kicked an active member | "Sent away 19 who were mid-duty." |
| Need-rolled unusable gear | "Rolled Need on plate as a mage. The Honor Roll has questions." |
| No record | "Not yet on the Honor Roll. Your deeds together are yet to be written." |
| Your own sheet, low | "Every legend begins somewhere. Finish a run, keep your companions, fight fair: the roll is watching, and it forgives." |
| Data fades (old events) | "Old deeds fade from the roll, as all things do. Only the recent past is judged." |

### How a standing is computed (record/Stats.lua)

The percentiles (below) decide it, so it's measured against everyone, not our gut: each behavior's
percentile is turned around into honor (few kicks = high honor), weighted, and mapped onto the ladder.
Unproven players (too little data) stay **Neutral**. Rough mapping to tune in M6: top 10% Exalted,
next 20% Revered, next 30% Honored, the middle Friendly / Neutral; only clear anomalies (worse than 90%
of players, with confidence) reach Unfriendly or below.

## Folder layout (apps, same doctrine as PTM)

```
honor-roll/
  Makefile                 make dev / test / check (copied from PTM)
  .luacheckrc
  scripts/deploy-local.sh
  tests/harness.lua        loads every TOC file with the game API mocked (copied from PTM)
  tests/test_record.lua    pure logic: parsing, fair/unfair, stats, summary lines
  HonorRoll/
    HonorRoll.toc
    core/Core.lua          ns.core: DEFAULTS, HonorRoll_DB setup, accessors, Key(name, realm)
    watch/Group.lua        ns.watch: the group you're in right now (members, leader, join times)
    watch/System.lua       system messages -> events (kick, leave, removed you)
    watch/Loot.lua         loot rolls -> events (need on unusable, loot and leave)
    watch/Finder.lua       group finder sightings -> events (kick and relist)
    watch/Votes.lua        vote-kicks started, and on whom
    watch/Activity.lua     who is active: last action time, AFK, offline, in place
    record/Record.lua      ns.record: store events, per-player stats (pure logic, tested)
    record/Stats.lua       rates, shrinkage, percentiles against everyone you've seen (pure, tested)
    record/Summary.lua     stats -> the lines shown to you (pure, tested)
    show/Invite.lua        lines under the party invite popup  <- THE feature
    show/Tooltip.lua       a line on player tooltips
    show/Finder.lua        group finder: leaders' and applicants' records
    settings/Settings.lua  /honor window: on/off per part, what to show, history length
    debug/Debug.lua        /honor debug: last events, raw messages, counts
    Events.lua             startup wiring
```

## Data (HonorRoll_DB)

**The key: who a character is, per version.** No BattleTag needed.

| Version | Key | Why |
|---|---|---|
| Forever | **"Firstname Lastname"** (+ ruleset if needed) | Forever names are first + last name; `UnitFullName` returns those two, not a realm (ForeverIRS reads them the same way). Names are unique except across the rulesets (Normal, PvP, Roleplay, Roleplay PvP): check in M1 whether the same name can exist on two rulesets and how to read the ruleset (`GetRealmName()`?) |
| Every other WoW | **"Name-Realm"** | names are unique per realm |

The GUID is kept too, to spot renames later. Below, keys are written "Billy-Stormrage" for short.

```lua
HonorRoll_DB = {
  v = 1,                          -- data format version
  settings = { invite = true, tooltip = true, finder = true, keepDays = 365 },
  people = {
    ["Billy-Stormrage"] = {
      guid = "Player-...", class = "WARRIOR",
      first = 1765800000, last = 1765900000,  -- first / last time seen in your group
      groups = 6,          -- groups you were in with them
      invited = 40,        -- players who joined a group they led (witnessed)
      kicks = 28,          -- players they removed while leader
      unfair = 19,         -- of those: the player was present, in place and active
      fastKicks = 7,       -- removed within 5 min of joining
      kicked = 1,          -- times THEY were removed (with fair / unfair below)
      kickedUnfair = 0,
      leaves = 9, midRunLeaves = 4, wipeLeaves = 2,
      runs = 22, finished = 3,
      needUnusable = 2, lootAndLeave = 1,
      kickRelist = 5,      -- kicked someone, then their group was listed again within 2 min
      votesStarted = 4, votesOnActive = 3,   -- vote-kicks started; of those, on an active player
      idleFights = 1,      -- fights the group fought where they did nothing
      fights = 30,         -- fights seen with them (the base for idleFights)
    },
  },
  events = {                      -- the raw log: the stats can always be rebuilt from it
    { t = 1765900000, k = "kick", who = "Anna-Stormrage", by = "Billy-Stormrage",
      zone = "The Deadmines", inInstance = true, sinceJoin = 140,
      active = true, inPlace = true, afk = false, online = true, fair = false, me = false },
  },
}
```

Event kinds: `kick`, `leave`, `removedMe`, `joined`, `wipe`, `finished`, `needUnusable`, `lootAndLeave`,
`kickRelist`, `voteStarted`, `idleFight`.

### The behaviors tracked (the full list)

Each one is a **count with its own base**, so it can become a rate and be compared with everyone else
(see "Measuring against others" below).

| # | Behavior | Counted | Base (out of) | Source |
|---|---|---|---|---|
| 1 | **Need on gear they can't use** | `needUnusable` | need rolls seen | loot roll messages + item type vs. their class |
| 2 | **Loot and leave** | `lootAndLeave` | items they won | won an item, left within 2 min, run not finished |
| 3 | **Kick and relist** | `kickRelist` | `kicks` | they kicked someone, their group is in the group finder again within 2 min |
| 4 | **Vote-kicks started**, on active players | `votesStarted`, `votesOnActive` | groups with them | vote-kick prompts + the Activity check on the target |
| 5 | **Rage-quit** (leave right after a wipe) | `wipeLeaves` | wipes seen with them | `ENCOUNTER_END` fail, then a leave within 2 min |
| 6 | **Standing around in fights** | `idleFights` | `fights` | the "doing your job" check, for everyone, every fight |
| 7 | **Finish rate** | `finished` | `runs` | last boss killed with them still in the group |
| + | Kicks, unfair kicks, fast kicks | `kicks`, `unfair`, `fastKicks` | `invited` | system messages + Activity |

**Kick and relist** is the clearest signal: a leader kicks someone, and their group pops right back up in the
group finder, looking for a replacement. It doesn't prove why (maybe the kick was fair), but it says what
happened, and over many groups the pattern shows: a leader who swaps players at will.
(Not tracked: a player who *leaves* and joins another group. Leaving is their own freedom; the harm of
leaving mid-run is already counted as `midRunLeaves` and `wipeLeaves`.) That's the point of every number here: **anomalies, not verdicts.**

## How it records (watch/)

### watch/Group.lua: the group right now

- Events: `GROUP_ROSTER_UPDATE`, `PARTY_LEADER_CHANGED`, `PLAYER_ENTERING_WORLD`.
- Keeps `current = { leader, members = { [key] = { joined = time, guid, class } }, started }`.
- New member seen -> `joined` (counts toward the leader's `invited`).
- Member gone without a "leaves" message -> was removed (backup for the system message).

### watch/System.lua: kicks and leaves

`CHAT_MSG_SYSTEM`. Patterns are **built from the game's own strings**, so they work in every language:

```lua
-- "%s leaves the party." -> "^(.+) leaves the party%.$"
local function Pattern(gs)
  return "^" .. gs:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%%%s", "(.+)") .. "$"
end
local RULES = {   -- GlobalStrings names: verify on WoW Forever first (/dump ERR_UNINVITE_YOU)
  { kind = "removedMe", gs = "ERR_UNINVITE_YOU" },        -- "You have been removed from the group."
  { kind = "leave",     gs = "ERR_LEFT_GROUP_S" },        -- "%s leaves the party."
  { kind = "leave",     gs = "ERR_RAID_MEMBER_REMOVED_S" },-- raid version
  { kind = "kick",      gs = "ERR_UNINVITE_PLAYER_S" },   -- "%s has been removed from the group." (name to find)
}
function ns.record.ParseSystem(msg)  -- pure: returns kind, name (tested with sample strings)
```

- A kick's `by` is the leader at that moment (`current.leader`).
- `removedMe`: you were kicked; `by` = leader, and you know your own activity exactly.

### watch/Activity.lua: was it a fair kick?

Per member, updated every second while in a group (cheap: 4 party members):

| Check | API | Notes |
|---|---|---|
| online | `UnitIsConnected(unit)` | |
| AFK | `UnitIsAFK(unit)` | |
| in place | same instance: `IsInInstance()` + `UnitPosition` / map id vs. yours; or `UnitInRange` / `CheckInteractDistance` | |
| active | last time they cast: `UNIT_SPELLCAST_SUCCEEDED` for party units; in combat: `UnitAffectingCombat(unit)` | **The combat log may be closed to addons on this client** (modern clients restrict it, like the secret values in PTM): check `COMBAT_LOG_EVENT_UNFILTERED` first, else use spell casts + combat state |

```lua
-- pure (tested): a kick is fair if the player wasn't really there
function ns.record.Fair(s)  -- s = { online, afk, inPlace, lastActive, now }
  if not s.online or s.afk or not s.inPlace then return true end
  return (s.now - (s.lastActive or 0)) > 180  -- did nothing for 3 minutes
end
```

### watch/Loot.lua: need rolls and loot-and-leave

- `CHAT_MSG_LOOT`: "%s has selected Need for: %s" (`LOOT_ROLL_NEED`, verify) and the won message.
- Unusable: the item's armor/weapon type vs. the roller's class (`C_Item.GetItemInfo` -> classID/subclassID,
  a small class -> armor table). Off-spec isn't counted: too often a judgment call.
- Loot and leave: they won an item, then a `leave` within 2 minutes, before the run finished.

### watch/Finder.lua: kick and relist

- For 2 minutes after a kick you witnessed (or got), remember `{ leader, when }` in a watch list.
- When you browse the group finder (`LFG_LIST_SEARCH_RESULTS_RECEIVED`): each result's leader
  (`C_LFGList.GetSearchResultInfo(id).leaderName`) is checked against the watch list.
- That leader listed again -> `kickRelist`. Seen only when you look at the finder: the base is
  "kicks where you looked", noted for fairness.
- Optional (setting, off by default): after you're kicked, one quiet search for the same activity to
  see if the leader relisted. Names and fields to verify on WoW Forever (M1).

### watch/Votes.lua: vote-kicks

- The group finder's vote-kick prompt (`LFG_BOOT_PROPOSAL_UPDATE`, `GetLFGBootProposal()`: in progress,
  target, reason; verify). Who started it isn't always shown: count it for the target's group only
  if the starter is known. The target's Activity state at that moment says active or not.

### Runs, wipes, finished

- `ENCOUNTER_END(id, name, difficulty, size, success)`: success on the instance's last boss -> `finished`
  for everyone still in the group; fail -> `wipe` (a leave within 2 min after = `wipeLeaves`).
- Last boss: `EJ_` data if available, else "left the instance after N boss kills" as an approximation.

## How it shows (show/)

### show/Invite.lua: THE feature

```lua
-- PARTY_INVITE_REQUEST: name, ..., inviterGUID (args to verify on this client)
f:RegisterEvent("PARTY_INVITE_REQUEST")
f:SetScript("OnEvent", function(_, _, name, ...)
  local lines = ns.record.Summary(ns.core.Key(name))   -- pure: stats -> 1-3 lines
  local popup = StaticPopup_FindVisible and StaticPopup_FindVisible("PARTY_INVITE")
  if popup then ns.show.Under(popup, lines) end          -- our own font strings under the popup text
end)
```

- Our own frame anchored under the popup, so we never change the game's popup (taint-free).
- Colors: white facts, red only for the unfair-kick line when it's high, green for a good finish rate.
- Group finder invites use a different popup (`LFGListInviteDialog`): same lines there.

### show/Tooltip.lua

`TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)` (or `GameTooltip:HookScript
("OnTooltipSetUnit")` on older clients): one line, "Honor Roll: Exalted" (the facts on a second line while Shift is held).

### show/Finder.lua (after the invite works)

- As applicant: the leader's line on each listed group.
- As leader: each applicant's line (leaves mid-run, need-rolls), so good leaders are protected too.

## World PvP: the other big pain point (later phase, after the group core)

Bad dungeon leaders and players who attack others unprovoked on the road: those are the two worst
experiences. Run past someone, type **`/honor`** (like ForeverIRS's `/irs`), and you know who you're dealing
with. Without it you know nothing.

### Source 1: the game's own statistics, for anyone you can inspect (no witness needed)

ForeverIRS shows how: the achievement **comparison** API reads the game's own counters for another player.

```lua
-- /honor on a target: nearby, out of combat, one request per 5 s (the game's inspect limits)
SetAchievementComparisonUnit("target")          -- then wait for INSPECT_ACHIEVEMENT_READY (guid)
local v = GetComparisonStatistic(381)            -- World honorable kills
ClearAchievementComparisonUnit()
```

Statistic ids ForeverIRS checked on Forever (build 1.60.1): honorable kills 588, **world HKs 381**,
**world killing blows 1488**, killing blows 1487, **killed by players 1501**, killed by the other faction 318,
BG HKs 382, duels won / lost 319 / 320. Other versions: same API on clients with achievements (Wrath and later,
Retail); Classic Era / TBC have no achievement statistics, so Source 2 only.

What it can show: how much world PvP someone does, compared with everyone else (percentiles, below):
"World killing blows: more than 96% of players you've checked". What it can't: *whom* they kill. Kills on
much lower-level players give no honorable kill, so **ganking is invisible in the statistics**. That's what
witnessing is for.

### Source 2: what you witness (attacked first, ganking, camping)

Recorded when another player attacks you or someone near you (combat log where the client allows it; else
your own damage taken + who targeted you, checked in M1):

| Behavior | Recorded when |
|---|---|
| **Attacked first** (unprovoked) | their first hostile action came before any from the victim |
| **Ganking** | the victim was far lower level (10+ levels, or a skull) |
| **Third-partying** | the victim was already fighting a mob, or under 50% health |
| **Corpse camping** | killed the same player 3+ times within 10 minutes |
| Fair fight | attacked back, same level range, a duel, or a battleground (not counted against anyone) |

On PvP rulesets world PvP is part of the game: the record doesn't say "PvP is bad", it shows **how**
someone plays it. Attacking an equal who's flagged is normal; camping a level 20 player is the anomaly.

### What /honor shows

```
THE HONOR ROLL OF AZEROTH                           <- your target, or /honor Name
Billy Stonefist, Warrior of level 60
Standing: Hostile.  "The roll records some... irregularities."
  In company:   of 40 who joined, 28 sent away, 19 mid-duty
  In the field: struck first in 14 of 15 fights witnessed; a foe of far lesser years 9 times; camped 2
  World deeds (the game's own ledger): killing blows above 96% of those examined
Witnessed by you: 6 groups, 15 fights since Nov 2
```

A short version of the same goes in the player tooltip (setting), so hovering someone on the road is enough.

## Measuring against others (record/Stats.lua)

A number alone means nothing: is a 90% finish rate good? Most players finish most runs, so 90 might be
low. Our gut shouldn't decide that. **Every rate is compared with everyone else's**, and only the unusual
ones are shown.

### 1. The population

- **Phase 1 (local):** everyone *you* have grouped with. After a few weeks that's hundreds of players:
  enough for a rough picture, biased toward your realm and the content you run.
- **Later (sharing / server):** everyone seen by all Honor Roll users, per region. Much better; the same math.
- Compare like with like: leaders' kick rates against other **leaders**; finish rates within the same
  **kind of content** (5-player dungeons vs. raids; harder content finishes less).

### 2. Small numbers don't count (shrinkage)

1 kick out of 1 is "100%" but means nothing. Every rate is pulled toward the population average until
there's enough data (empirical Bayes, a beta prior):

```lua
-- x events out of n chances; m = population average rate; k = how much data it takes to trust (e.g. 10)
function ns.stats.Shrunk(x, n, m, k)
  return (x + m * k) / (n + k)
end
-- 1 of 1 with m = 0.05: (1 + 0.5) / 11 = 14%, not 100%.  28 of 40: (28 + 0.5) / 50 = 57%.
```

### 3. Percentiles

```lua
-- where a player's shrunk rate sits among everyone's shrunk rates (0-100)
function ns.stats.Percentile(value, all)   -- all = sorted list of shrunk rates
  -- share of players with a lower rate (+ half of the ties)
end
```

"Kicks more than 98% of leaders" is something anyone can read, no need to know what a normal kick rate is.

### 4. When to show a line

| Rule | Value (to tune in M6) |
|---|---|
| Enough data on the player | n >= 5 for the rate (else "not enough data yet") |
| Enough people to compare with | population >= 50 players with n >= 5 |
| Unusual (bad side) | >= 90th percentile: shown; >= 97th: shown in red |
| Unusual (good side) | finish rate >= 75th percentile: a green "finishes more runs than most" |
| Otherwise | nothing, or a gray "normal" line: most players look normal, and that's the point |
| Confidence | a Wilson interval on the raw rate: only "unusual" if even its low end is past the 90th percentile line |

```lua
-- Wilson score interval: the range the true rate probably lies in (z = 1.96 for 95%)
function ns.stats.Wilson(x, n, z)
  local p = x / n
  local d = 1 + z * z / n
  local c = p + z * z / (2 * n)
  local e = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
  return (c - e) / d, (c + e) / d
end
```

### 5. What it shows

- The percentile line first ("Kicks more than 98% of leaders"), the raw count under it ("28 of 40, 19 while
  active"), so people can check the numbers themselves.
- How much data: "based on 40 groups, compared with 312 leaders you've seen".
- Your own record too (`/honor me`): where *you* stand. If you're in the 99th percentile for something, you're
  doing something different from almost everyone, and you can see it before anyone else does.

## Summary lines (pure, tested)

```lua
function ns.record.Summary(p)   -- p = a people[] entry, or nil
  if not p then return { "No record yet" } end
  local out = {}
  if p.invited >= 3 then
    out[#out+1] = ("Kicked %d of %d they grouped with (%d%%)"):format(p.kicks, p.invited, Pct(p.kicks, p.invited))
    if p.unfair > 0 then out[#out+1] = ("  %d of them while the player was active"):format(p.unfair) end
  end
  if p.runs > 0 then out[#out+1] = ("Finished %d of %d runs"):format(p.finished, p.runs) end
  out[#out+1] = ("Seen in %d of your groups since %s"):format(p.groups, date("%b %d", p.first))
  return out
end
```

Rules: no percentage under 3 samples (one kick isn't a pattern); "you" lines count first-hand events only.
With enough population (Stats rule 4), the percentile lines replace the raw-count lines, which move under them.

## Settings (/honor)

Same style as PTM (tiles, every choice visible, disable don't remove): Invite lines on/off, Tooltip on/off,
Group finder on/off, Keep history (90 days / 1 year / forever), Clear my data, Debug.

## Every WoW version (Retail, Forever, Classic, SoD, TBC, Mists...)

Goal: one addon for every WoW players play. **The language is the same everywhere (Lua 5.1); what differs
is the game's API**: which functions and events exist, and what they're allowed to return.

### Detecting the game (reuse PTM's `DetectGame()` from `core/Core.lua`)

```lua
-- core/Game.lua: decided once at load
ns.game = { name = "Forever", build = 16001 }  -- Forever / Retail / Classic / SoD / Hardcore /
                                                 -- Anniversary / TBC / Wrath / Cata / Mists / Unknown
ns.game.is = { [ns.game.name] = true }          -- if ns.game.is.TBC then ... end
```

How: build 16000-19999 = Forever (the same test other addons use); else `WOW_PROJECT_ID`
(Mainline, Classic, TBC/Wrath/Cata/Mists Classic); on Classic, `C_Seasons.GetActiveSeason()` tells SoD,
Hardcore, Anniversary. Every constant nil-guarded.

### Two kinds of branches, both in one place

Like browser sniffing, but done so a new patch doesn't break it:

1. **Capabilities first** (does the function exist / work?). They keep working when a version gets a new patch,
   or when a new version appears:
   ```lua
   ns.can = {
     combatLog  = ...,  -- COMBAT_LOG_EVENT_UNFILTERED readable (Classic family: yes; Retail / Forever: maybe not)
     finder     = C_LFGList and C_LFGList.GetSearchResultInfo ~= nil,   -- group finder listings
     voteKick   = GetLFGBootProposal ~= nil,                             -- dungeon finder vote-kicks
     tipProc    = TooltipDataProcessor ~= nil,                           -- new tooltip hooks
     secrets    = issecretvalue ~= nil,                                  -- values hidden in combat
   }
   ```
2. **Named exceptions** for known quirks of one version, all in **one file** (`core/Exceptions.lua`), never
   scattered through the code:
   ```lua
   local X = {}
   if ns.game.is.Forever then X.kickPattern = "..." end   -- e.g. a system message worded differently
   if ns.game.is.TBC then X.lastBoss = { ... } end         -- e.g. a table of last bosses
   ns.exceptions = X
   ```
   The rest of the code reads `ns.can.*` and `ns.exceptions.*`, never `ns.game.is.*` directly. One place to
   look when a version misbehaves; the version name shows on the window and in bug reports.

### What differs for this addon (all to verify in game, M1 per version)

| Feature | Retail | Forever | Classic Era / SoD / Hardcore | TBC / Wrath / Cata / Mists Classic |
|---|---|---|---|---|
| Kicks / leaves (system messages) | yes | yes | yes | yes |
| Invite popup lines | yes | yes | yes | yes |
| "Active" check | spell casts + combat state (combat log likely closed) | same as Retail (check) | combat log | combat log |
| Group finder (kick and relist) | yes | check | the simpler LFG tool (check fields) | yes (check fields) |
| Vote-kicks | dungeon finder | check | none (no dungeon finder) | Wrath and later |
| Need on unusable gear | rare (personal loot in most content) | check loot rules | **big one** (group loot) | yes |
| Tooltip hook | `TooltipDataProcessor` | check | `OnTooltipSetUnit` | either (check) |
| Item info | `C_Item.GetItemInfo` | check | `GetItemInfo` / `C_Item` | either |
| Hidden values in combat | yes | yes | no | no |

A row a version can't do stays in the settings, grayed out with "not on this version" (same UI rule as PTM).

### TOC files: one per version

The game picks the TOC file that matches it by suffix: `HonorRoll_Mainline.toc`, `_Vanilla.toc`
(Classic Era, SoD, Hardcore, Anniversary), `_TBC.toc`, `_Wrath.toc`, `_Cata.toc`, `_Mists.toc`, each with
that version's `## Interface:` number, all listing the same Lua files. Forever: the plain `.toc`
(PTM uses `## Interface: 16001`); check which suffix Forever reads. The CurseForge packager handles
several TOCs and uploads one file for every version.

## Later phases (data format is ready)

- **Sharing in game** (`C_ChatInfo.SendAddonMessage`, prefix `HONOR1`): swap first-hand events with other Honor Roll
  users in your group; an event counts on a record only from people who were in that group, and from 2+
  different witnesses. Small batches (message rate limits).
- **Companion app + server**: uploads new `events` from saved variables after logout, the server merges and
  de-duplicates witnesses, builds a data file per region, the app drops it into the addon folder
  (`HonorRoll/data/*.lua`), loaded at login. Could share the server that hosts packs.
- **Verified identity (opt-in)**: your own BattleTag (`BNGetInfo`), linked alts, a badge, a picture on the site.

## Milestones

| # | What | Done when |
|---|---|---|
| M0 | New repo: Makefile, lint, harness, TOC, empty apps, `/honor` prints "hello" | `make dev` green, loads in game |
| M1 | Check the strings in game: `/dump` each GlobalString above, invite event args, combat log access | the RULES table has the right names |
| M2 | Recorder: Group + System + Activity -> `events` and `people`; `/honor debug` lists the last 20 | a test kick (a friend kicks you, you kick a friend) records right, fair/unfair right |
| M3 | **Invite lines** under the party invite popup | a friend invites you, you see their lines |
| M4 | Tooltip line, Loot (need on unusable, loot and leave), runs / wipes / finished | |
| M4b | Finder (kick and relist), Votes, idle fights | a friend kicks you and relists: recorded |
| M4d (later) | `/honor` sheet: game statistics (comparison API, as ForeverIRS) + witnessed world PvP (attacked first, ganking, camping) | `/honor` on a target shows both |
| M4c | Stats: shrinkage, percentiles, Wilson; percentile lines under the invite once the population is big enough | tests green; `/honor me` shows your own percentiles |
| M5 | Settings window; history length; clear data | |
| M6 | A week of real pickup groups; tune the rules; then CurseForge (public name decided then) | |
| M7+ | Sharing in game, then companion app + server | |

## Tests to write first (tests/test_record.lua)

- `ParseSystem`: each sample message -> the right kind and name; unrelated messages -> nil.
- `Fair`: offline / AFK / elsewhere / idle 3 min -> fair; present and active -> unfair.
- `Add(event)`: a kick updates the leader's `kicks` (+ `unfair`, `fastKicks`) and the victim's `kicked`.
- `Summary`: nil -> "No record yet"; under 3 samples -> no percentage; the example above -> the exact lines.
- Rebuild: stats rebuilt from `events` equal the stored stats.
- `Shrunk`: 1 of 1 stays near the average; 28 of 40 stays high; n = 0 gives the average.
- `Percentile`: lowest -> 0, highest -> ~100, ties split; `Wilson`: known values (e.g. 28 of 40).
- Show rules: too few samples or too small a population -> no percentile line.
