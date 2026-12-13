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
- **Never** in the addon itself: no button, no message, no "/pkm donate". A test before each release:
  `grep -ri "donat\|paypal" PartyKeybindMaster/` must find nothing.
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

## 3. Content infusion: a reason to come back (the RestedXP / Zygor idea, done safely)

**Internal idea only.** Not mentioned anywhere public (README, CurseForge page, changelog, in game)
until it is actually built and shipped. No promises of future packs.

**How they do it:** the addon is free and the *content* loading into it (leveling routes) is sold separately.
Blizzard tolerates it but has never formally approved it, and it's debated again since the WoW Forever launch.
For us:

| Model | Within the rules? | Verdict |
|---|---|---|
| Free addon + **free** content packs, released regularly | Yes, clearly | **Do this** |
| Content made with the community (shared setups, votes on the next pack) | Yes | **Do this** |
| Donors get **credit** (name in the pack notes, vote on what's next), not features | Yes: nothing is locked | Fine |
| Content packs sold, or early access for donors | Grey area (the RestedXP debate) | **Don't**: one policy change and the addon is at risk |

### What "content" means for a healer addon

The addon already runs on data lists: crowd control, big defensives, HoTs. That's the hook. **Content
packs** are curated data sets that make the frames smarter for a specific place or role:

1. **Raid and dungeon packs.** Per instance: the boss debuffs a healer must react to (shown like the CC strip,
   but for "dispel this now" / "heal this player now" mechanics), plus the dangerous trash casts.
   *"Molten Core pack: Magmadar's Panic, Lucifron's Curse, Gehennas' Curse..."*
2. **Class packs.** Per healing class: the right HoT and shield lists, the macro setup for target macros 1-5
   (`/click PKM1` + that class's heals), and recommended presets.
3. **Role packs.** Tank (the TANK preset plus what tanks should watch), raid leader (main tank marks,
   whole-raid overview).
4. **Season or event packs** when WoW Forever adds content: a new pack the week new content lands is the
   reason to come back.

### How packs would work (build later)

- A pack is a small Lua data file in the addon (free, ships in every release), or a separate optional
  CurseForge project "Party Keybind Master: Raids" for anyone who wants it.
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
