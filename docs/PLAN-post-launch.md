# Plan: After launch (support, rewards, content)

**Status: planned.** Donations: PayPal. Content packs: an idea for the future, not public. Starts once the addon is live on CurseForge (see
[instructions/curseforge-release.md](instructions/curseforge-release.md)). License: **MIT** (`LICENSE`).

Ground rules, from Blizzard's UI Add-On Development Policy (applies to WoW Forever):

- **The addon is free.** No paid version, no paid unlocks, no charging for services tied to it (rule 1).
- **No donation requests in the game** (rule 5). Not in the settings window, chat, tooltips or load messages.
- **The code stays public and readable** (it's MIT on GitHub anyway).

Everything below stays inside those rules.

---

## 1. Donations: on CurseForge only, never in the game

- Platform: **PayPal** (decided). A PayPal.Me link or a PayPal donate button link; CurseForge's
  donation field accepts PayPal directly.
- Put the link in the **CurseForge project settings** (the donation field shows a button on the project page)
  and one line at the **end** of the CurseForge description: *"Free forever. If it saves your raid, you can
  donate via PayPal: <link>"*.
- **Never** in the addon itself: no button, no message, no "/ptm donate". A test before each release:
  `grep -ri "donat\|paypal" PartyTargetMaster/` must find nothing.
- Optional: the same line in the GitHub README. A repo page isn't in the game, so it's within the rules; skip it
  if you'd rather keep it to CurseForge only.

## 2. Downloads rewards program

- CurseForge has paid authors based on downloads and usage. Once the project exists, check the author
  portal for the current program and its terms (eligibility, minimum payout, how points turn into money).
  Don't assume details before seeing them there.
- What makes the numbers grow (all free):
  - **Regular releases.** Each tagged version is a fresh file and keeps the project near the top of "Recently updated".
    The release pipeline makes this one `git tag` per release.
  - **Categories:** Raid Frames (main), Unit Frames, Healer.
  - **Screenshots and a short GIF** of tabbing through groups, which is the one idea nobody else has.
  - **The CurseForge app's auto-update**: most players install through it, so a good first impression
    of the page (summary + pictures) matters more than anything else.
- Later: the same workflow can also publish to Wago and WoWInterface (more reach, one secret each).

## 3. Content infusion: a reason to come back

**Internal idea only.** Not mentioned anywhere public (README, CurseForge page, changelog, in game)
until it is actually built and shipped. No promises of future packs.

**The model:** the addon is free and the *content* loading into it is sold separately. Other addons do
this; Blizzard tolerates it but has never formally approved it. For us:

| Model | Within the rules? | Verdict |
|---|---|---|
| Free addon + **free** content packs, released regularly | Yes, clearly | **Do this** |
| Content made with the community (shared setups, votes on the next pack) | Yes | **Do this** |
| Donors get **credit** (name in the pack notes, vote on what's next), not features | Yes: nothing is locked | Fine |
| Content packs sold (addon free, content sold off-site) | Done in practice: addon free, content sold off-site. Not formally approved by Blizzard | **Open option** (user, Dec 13): precedent exists; the risk is a policy change |

### What "content" means for a healer addon

The addon already runs on data lists: crowd control, big defensives, HoTs. That's the hook. **Content
packs** are curated data sets that make the frames smarter for a specific place or role:

1. **Raid and dungeon packs.** Per instance: the boss debuffs a healer must react to (shown like the CC strip,
   but for "dispel this now" / "heal this player now" mechanics), plus the dangerous trash casts.
   *"Molten Core pack: Magmadar's Panic, Lucifron's Curse, Gehennas' Curse..."*
2. **Class packs.** Per healing class: the right HoT and shield lists, the macro setup for target macros 1-5
   (`/click PTM1` + that class's heals), and recommended presets.
3. **Role packs.** Tank (the TANK preset plus what tanks should watch), raid leader (main tank marks,
   whole-raid overview).
4. **Season or event packs** when WoW Forever adds content: a new pack the week new content lands is the
   reason to come back.

### How packs would work (build later)

- A pack is a small Lua data file in the addon (free, ships in every release), or a separate optional
  CurseForge project "Party Target Master: Raids" for anyone who wants it.
- The settings window gets a **PACKS** section (foldable, of course): pick which packs are active; each shows
  what it adds. Following DESIGN.md: a few clear choices, each one visibly changes the frames in TEST RAID.
- **Community loop:** players send in debuffs they think should be in a pack (GitHub issue form or the
  CurseForge comments), each pack credits its contributors, and the changelog thanks them.

### Order

1. Launch the addon on its own (parts 1-2).
2. First content pack: the raid you're playing now, built from what you see while healing it.
3. Ask for contributions; release packs on a steady schedule (e.g. one each content phase).
4. Revisit monetization only if Blizzard ever spells out the rules for paid content. Until then, everything stays free.

## Open decisions

- Packs inside the main addon vs a separate optional project.
- First pack: which raid or dungeon.

### Look packs (styles + colors): the art angle (idea, Dec 13 2026)

Art is what makes it personal, so **look packs** are a second kind of content: target marker shapes
(Designer styles) plus curated color sets for their parts ("Neon", "Frost", "Fel", "Gold & Black"...).

- **Per-part colors were built and then shelved** so they can arrive as pack content instead of a bare
  setting: branch `stash/designer-part-colors` (commit d076e29). It adds `d:Part(key, label, default)` to
  the style kit, click-to-recolor on the Designer preview, a PARTS row and per-style saved colors. Bring it
  back with `git cherry-pick d076e29` (resolve conflicts in Row.lua / Designer.lua if those moved on).
- Heal forecast styles are look-pack content too: `ns.styles.RegisterHeal({ key, name, desc, file, tile, alpha })`
  (a tiling texture tinted with the part's color; built in: Solid, Diagonal stripes, Diamond checker).
- A look pack = one Lua file: `ns.styles.Register` calls + preset part colors (`colors = { shaft = ..., head = ... }`).

**Macro icon sets as pack content (idea, Dec 18 2026).** The Designer's MACRO ICONS section (built, see
PLAN-designer.md) takes icon sets via `ns.styles.RegisterIcons`. Each set is a natural pack item:
- **Faction sets**: Horde and Alliance looks (crests, faction spells).
- **Per healer class**: druid, priest, shaman, paladin, each with its own spells.
- **Decursers**: mages, druids and others who use the frames to cure, with cure / remove icons.
- **"Just for the party frames"**: players who don't heal but like party-style frames in a raid.
- Why it's worth it: anyone who has scrolled the macro icon list hunting for a good icon knows that
  hand-picked sets save real time and make the setup feel finished. The game has lots of good icons, and
  there's art beyond the game too.
- **Custom art caveat (to check):** a macro icon most likely has to be a game file (a file id), so art shipped
  in the addon may not be usable as a macro icon. Custom art can still go in our own frames (the macro squares,
  the Designer tiles); for macros, packs pick from the game's icons. Test before promising custom macro art.

**Where packs live / how they're served.** A WoW addon can't download anything at runtime (no HTTP in the
game's Lua), so there's no server or CDN of our own, and none is needed:
- **In the addon:** pack files ship in each release (`Styles/*.lua`, listed in the TOC). CurseForge hosts
  and delivers the files (their CDN, free); the CurseForge app auto-updates players.
- **As separate optional addons:** "Party Target Master: <Pack>" projects on CurseForge/Wago, each a tiny
  addon that calls a global `PTM_RegisterStyle` (the `ns` table isn't shared across addons). Same free hosting.
- **As share strings (later):** a pack as a text string (data only, never code) pasted into the Designer;
  strings can live anywhere (Wago.io, Discord, CurseForge comments). Needs parametric styles first.
- Paid packs: an **open option**, see "How paid content is delivered" below.

**Preferred delivery (user, Dec 13): download, then import in the Designer.** No extra addons, no public
share strings. The pack is downloaded (CurseForge, or a store if paid) and imported in the Designer.
What the game allows: addons **can't read files** (no Downloads folder, no zips), only (a) files in
AddOns listed in a TOC, read at startup, (b) SavedVariables files, read at login, (c) pasted text. So:
- **Import box (simplest, works today):** the downloaded pack is a text file holding one encoded pack
  string. Open it, copy, paste into Designer > Import. Saved in PTM_DB, survives updates.
- **Drop-in file (no pasting):** a fixed file the addon reads at login, e.g. a reserved
  `PartyTargetMaster/Packs/Pack1.lua` .. `Pack10.lua` listed in the TOC. Catch: the CurseForge app replaces
  the addon folder on update, which would delete dropped packs, so an import step still has to copy them
  into PTM_DB on first load.
- **Helper app (later):** a small desktop tool writes the pack into the SavedVariables file
  while the game is closed. Most automatic, most work.

**How paid content is delivered:** the addon stays free. Content is bought on a website and delivered
as an **encoded import string**, pasted into the addon (or written by a companion app). Nothing in the game
checks a payment: the "lock" is that the string is only given to buyers. Copying it can't be prevented, only discouraged (encoding, per-buyer strings).
For us that means: pack = encoded string (data only, never code), Designer > Import, and free or paid is
just a question of where the string is handed out (CurseForge extra file vs. a store page).


**Code check:** parked in its own plan, [PLAN-server-code-cross-check.md](PLAN-server-code-cross-check.md).

## What makes it special (keep track, Dec 18 2026)

The top of the CurseForge description / README lists these. Add to it as the addon grows:
- Target the actual group, not just a party member.
- The same 5 keys reach the whole raid.
- Tank / healer roles right on the raid frames.
- Mix and match: target arrow, targeting style, colors.
- Next candidates: options the game's own frames don't give (reverse target order, Lab), macro icon sets.
