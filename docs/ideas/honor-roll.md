# Idea: Honor Roll

**Status: idea / plan (Dec 15 2026). Decided: its own addon, named Honor Roll, covering dungeon groups and world PvP, worded to celebrate honor (never to brand anyone). Build plan: [honor-roll-addon.md](honor-roll-addon.md).** Not part of Party Target Master yet. It could become its own addon,
a module of PTM, or a whole game built around the same idea. Internal plan only (like every `docs/ideas/`
file): nothing here goes into public text until it is decided.

Name: **Honor Roll** (it was "Group Criminal Record" while the idea took shape; the criminal framing was
dropped because people should feel recognized, not punished: see the tone rules in the build plan).

---

## 1. Why: people want safety, not just power

You log in, it's a fun game, you spend half an hour putting a group together, you walk to the dungeon,
and you're kicked. No reason, no word, nothing. The kicker loses nothing: one click, the next player
is a click away, and nobody will ever know.

That is the real problem: **acting badly is free because nobody sees it.** Anonymous groups take away the
mirror. The same person who kicks strangers without a thought would never do it in a small guild, where
everyone knows them, because there it costs them something: what people think of them.

The thought experiment, from small to extreme:

1. **Small:** show how a player treats their groups, built only from what they actually did.
2. **Medium:** a player doing their job can't be kicked for nothing.
3. **Extreme:** tie it to your real face and your real life. Nobody would trash-talk if it showed up at
   work the next morning.

The extreme isn't the proposal. It proves the point: **when the way you treat people is attached to *you*,
you treat people differently.** You don't need a real-world threat for that. A face and a history that
follow you are enough. That's identity.

And people would still play. They'd play *more*, because it would be the first place online that feels
safe. The bet behind Honor Roll: **people crave safety online, not just power.**

Freedom counts too: kicking someone takes away *their* freedom (their evening, their run). So Honor Roll
doesn't ban anything. It makes what you do visible, and lets everyone else choose who they play with.
Someone who kicks 70% of the people they invite will find nobody joins them. They change, or they play
alone. Their call.

---

## 2. What it records (only facts the game itself shows)

No free-text reports, no "this guy was rude" buttons: those get used as weapons. Only **events**
that the game reports, recorded by the people who were there.

### Events the addon can see

| Event | How (to verify on WoW Forever) | Recorded as |
|---|---|---|
| You were removed from a group | system message (`ERR_UNINVITE_YOU`-style text) + `GROUP_ROSTER_UPDATE` | **kick**: by the leader at that moment |
| Someone else was removed | system message "X has been removed from the group" | **kick** of X, witnessed |
| Someone left | system message "X leaves the party" | **leave** (and *when*: before the first pull, mid-run, after a wipe) |
| Group leader | `UnitIsGroupLeader`, `PARTY_LEADER_CHANGED` | who made the call |
| Run finished | last boss kill (`ENCOUNTER_END` success) / leaving the instance after it | **completed run** |
| Wipe | everyone dead in an encounter (`ENCOUNTER_END` fail) | context: was the kick right after a wipe? |

### "Doing your job": was the kick fair?

For each kick, the addon writes down what the kicked player was doing in the last few minutes. The point
is your line between freedom and abuse: **a player who is there and playing shouldn't be kicked for nothing.**

| Check | How | Fair kick if... |
|---|---|---|
| AFK | `UnitIsAFK`, no combat log activity for N minutes | they were AFK |
| Right place | same instance / zone as the group (`UnitPosition`, zone) | they were somewhere else |
| Doing their role | combat log: healing done (healer), damage done (dps), damage taken / threat (tank) | they did nothing in the fights |
| Online | `UnitIsConnected` | they were offline |

A kick of someone who was **present, in place and playing** counts as an **unfair kick**. Kicking an AFK
player is fine and doesn't count against anyone.

### The record people would want to see

For any player (character, later account):

- **Kicks given:** "invited 40, kicked 28 (70%)", and **unfair kicks** on their own line
- **Kicked within 5 minutes of joining** (the "walk to the dungeon, get kicked" case)
- **Leaves mid-run:** how often they quit before the end, and after a wipe
- **Runs finished**, and runs as leader that finished
- **Times kicked** (others kicking *them*): shown carefully, with "fair / unfair" next to it, so a
  victim of kickers isn't marked as a problem
- **Groups together:** "you've done 3 runs with them, all finished"
- **Since:** how long the record goes back (a fresh character has no record, and it says so)

Numbers, not labels: no "toxic" badge. People read "kicked 28 of 40" and decide for themselves.

### Players without the addon

**Only the witness needs Honor Roll, never the player being recorded.** A kick shows up as a system message for
everyone in the group, so one Honor Roll user in a group records the leader's behavior whether the leader has the
addon or not. Coverage grows with the number of *witnesses*, and the people who kick the most are seen by
the most witnesses (every player they kick is one).

More facts a witness's client already sees about everyone around them:

| Behavior | Source | Recorded as |
|---|---|---|
| Need-rolling gear they can't use / off-spec | loot roll messages (`CHAT_MSG_LOOT`, roll results) + the item's armor type vs. their class | **need roll on unusable item** |
| Leaving right after their item dropped | loot message, then "X leaves the party" within minutes | **loot and leave** |
| Kick, then the group is listed again | group finder listings (`C_LFGList`): the same leader relists right after a kick | **kick and relist** (replacing players at will) |
| Starting vote-kicks | group finder vote-kick prompts | **vote-kicks started**, and on whom (active or AFK) |
| Leaving right after a wipe | `ENCOUNTER_END` fail, then a leave | **rage-quit** |
| Standing around in fights | combat log: no healing / damage / threat while the group fights | **inactive in fights** (the same "doing your job" check, for everyone) |
| Finishing what they start | runs completed vs. runs joined | **finish rate** (the good side: most players look good here) |

What Honor Roll does **not** collect, even though the client could see it:

- **Chat:** no reading or keeping public chat or whispers to judge people. Rude chat is real, but
  keyword-scanning gets it wrong and turns into a weapon. (Later maybe: the person *receiving* a whisper can
  attach that one message to an event, as their own evidence.)
- **Where people go outside your group:** no `/who` sweeps, no following anyone's location. Honor Roll records
  what happens *in groups you're in*, nothing else.
- **Skill:** being bad at the game, or very good, isn't behavior. Kind hardcore players should look great;
  only how players treat others counts.

---

## 3. Identity: what to attach the record to

| Identity | Can the addon see it for *other* players? | Use |
|---|---|---|
| Character + realm | yes (`UnitName`, `UnitGUID`) | **the key at first** |
| Character GUID | yes, stable while the character exists | de-duplicate renames on one realm |
| BattleTag | **no**, only your own (`BNGetInfo`) and your Battle.net friends' | **verified, opt-in**: link your own alts |
| Your face | no | **opt-in**, on the website |

**Starting point:** the character. Making a new character costs a lot of hours, so a record on a character
already "follows" the player.

**Step up: verified accounts (opt-in).** A player proves their own BattleTag (the addon reads it via
`BNGetInfo` and the companion app or website confirms it through a Battle.net login). That links their
characters into one record. Showing a **verified** badge (and, if they want, a **picture**) becomes a sign
of trust: "this person stands behind how they play." That's the face, as an opt-in. People with a good
record will *want* to show it.

What the plan can't do: link a stranger's alts without their consent. That's fine: a player hiding
behind a fresh character simply has no record, and "no record" is visible too.

---

## 4. Getting the stats to a central place

An addon can't talk to the internet: no web calls, no sockets. It can only:

- **write to disk:** its saved variables (a Lua file), written on logout and `/reload`;
- **read files that ship with it:** Lua data files in the addon folder, loaded at login;
- **talk to other players with the addon**, in game: addon messages (party, raid, guild, whisper, channel).

So there are three ways to move the data, and they stack:

### Phase 1: your own record (addon only)

The addon logs every event it sees into its saved variables. You see *your* history: "Billy kicked you
from Deadmines 2 minutes in; you were healing." Hovering a player or getting an invite shows what *you*
know about them. Doable today, no server.

### Phase 2: players share (addon to addon, in game)

When two players with Honor Roll are in a group (or a shared channel), their addons swap what they've witnessed.
Each witnessed event carries: who, what, when, where, and the witness.

- **First-hand only:** an event counts only from people who were in that group (the addon knows who was).
- **More than one witness** before something shows on a record (2 or 3 different players).
- **Rate limits** on addon messages: share small summaries, a little at a time.

This spreads records through the people who use the addon, with no server. It's slow and patchy, but real.

### Phase 3: the companion app and central server

The common pattern for addons that show community-wide data:

1. A small **desktop companion app** watches the addon's saved-variables file.
2. After you log out (or `/reload`), it **uploads** the new events to the Honor Roll server.
3. The server **merges** events from all players (de-duplicates the same kick reported by 4 witnesses,
   checks they were really in that group, throws out impossible ones).
4. The server builds a **data file** (Lua tables: player -> record summary) per region / realm.
5. The companion app **downloads** it into the addon folder. On the next login, the addon loads it and
   shows everyone's record, offline, no web calls in game.

The website shows the same records, profiles, verified badges and pictures (opt-in).

### Phase 4: a game built on it

The restriction doesn't apply in our own game. There, the rules are part of the design from day one:

- **Kick protection:** a player who is present, in place and playing can't be kicked without a vote and a
  reason; no-reason kicks have a cooldown.
- **Records are part of the game:** every player has one, built only from what they did. You see it on
  every invite.
- **Identity you keep:** one persistent identity per player (expensive to throw away), verified by
  choice, with a face if you want one.
- **Matchmaking that rewards it:** good records get groups faster and with each other.

That game is the full test of the bet: that a safe place online is something people choose.

---

## 5. Making it fair (it can become a weapon too)

| Risk | Answer |
|---|---|
| Fake events (edited saved variables, a fake addon) | multiple independent witnesses; only events from people who were in the group; the server checks events against each other |
| Groups ganging up on one player | facts only (kicks, leaves, finishes), no free text, no "report" button |
| Kicking for good reasons (AFK, offline, wrong place) | the "doing your job" checks: those kicks are **fair** and don't count against the leader |
| A victim looks bad ("kicked 10 times") | "times kicked" always split into fair / unfair; kicks of *active* players count against the kicker, not the victim |
| Old mistakes forever | records fade: recent months count most; old events drop off |
| Right to reply | on the website a player can add a short note to their own record |
| Game rules on harassment / naming players | numbers only, no comments, nothing posted in public chat; check the game's terms before Phase 2 / 3 |
| Privacy | character names are already public in game; BattleTag and face only by the player's own choice; the server keeps events, not chat |

---

## 6. If it goes into Party Target Master

PTM already watches the roster (`GROUP_ROSTER_UPDATE`), the raid order and who's in which group, so
Phase 1 fits there as a new app folder (`record/`): event log, the "doing your job" checks, a tooltip line
on the raid frames ("kicked 28 of 40"), and a small window. It stays off by default, with its own switch.
It may also be better as its own addon, so people can use it without the raid frames.

## 7. First steps

1. **In game, check the messages:** the exact system texts for "you were removed", "X was removed", "X
   leaves" on WoW Forever (and the GlobalStrings names behind them).
2. **Phase 1 prototype:** log kicks and leaves with the leader, time since joining, and the "doing your job"
   checks into saved variables; a `/honor` window that lists them.
3. Use it for a week of pickup groups: how often do unfair kicks really happen, and does the data look right?
4. Then decide: own addon or a PTM app; then Phase 2 (sharing in game).
