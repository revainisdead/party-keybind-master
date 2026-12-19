# Idea: BattleTag signing (not now)

**Status: idea only (Dec 13 2026).** Not used: the user doesn't want packs tied to a BattleTag for now.
The chosen way is the "Licensed to" email stamp in
[../../plans/server-code-cross-check.md](../../plans/server-code-cross-check.md). This is the step up, if packs
get shared a lot in practice. Adding it later is a server change; packs already sold keep working.

## Packs bound to the buyer's BattleTag

**No accounts (user's preference, Dec 13): pay with an email, that's it.** The addon is free; buying needs
only the email the checkout collects anyway, plus the buyer's BattleTag. Each pack is signed for that
BattleTag. No sign-up, no password, no login page; the server keeps the least personal data.

**Which identity the addon can see (no website call):**

| In-game identity | API | Covers | Notes |
|---|---|---|---|
| **BattleTag** (Name#1234) | `BNGetInfo()` (2nd value) | every character on the account | **Best fit.** Rarely changes (paid name change) |
| Character + realm | `UnitName("player")`, `GetRealmName()` | one character | Too narrow: alts would be refused |

To check first: that `BNGetInfo()` gives a readable BattleTag on WoW Forever (add it to Debug > ALL).

**Flow:**
1. Buy: checkout (PayPal / Stripe) collects the email; one extra field asks for the BattleTag (`/ptm id`
   in game prints it so it can be copied exactly).
2. Delivery by email (attachment or download link, plus the buyer code): the server builds the pack string with `{ pack data, BattleTag hash, buyer code, date }` and
   **signs** it with our private key.
3. Designer > Import: the addon
   - checks the signature with the public key built into the addon: edited or made-up pack -> refused
     ("This pack is damaged or not genuine");
   - hashes the player's own BattleTag and compares it with the pack's: someone else's pack -> refused
     ("This pack belongs to another account");
   - imports into PTM_DB. Checked again at login, so a copied SavedVariables file doesn't carry it over.
4. Leaks point back to the buyer code inside the pack (block further downloads for that code).

**Why a signature, not a plain checksum:** a plain checksum can be recomputed by anyone who reads our Lua,
so a made-up pack would pass. A signature can only be made with the private key, which never leaves the
server. The addon only holds the public key (fine to be public). Cost: a small, readable signature verifier
in Lua (Ed25519 in pure Lua exists, one check per import/login is fast enough).

**Privacy:** the server stores only a hash of the BattleTag, never shows it; the addon never sends anything
anywhere (it can't).

**What it doesn't stop (accepted):** someone editing our Lua to skip the checks. That's the motivated 1%;
see "Why a lock that can be picked is still worth having".

**Lost pack / new BattleTag:** enter the email on the site, get a one-time link that re-sends the packs
(a new BattleTag gets a newly signed copy). The email is the only key; no login.

**Edge cases:** BattleTag change (re-send by email link, above), playing on a second account (allow a
few BattleTags per purchase), BattleTag unreadable on this client (fall back to a per-buyer code typed once).
