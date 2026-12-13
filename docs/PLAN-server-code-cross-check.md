# Plan: Server code cross-check (buyer codes for packs)

**Status: parked (Dec 13 2026).** A good idea to keep, ignored for now. **Chosen direction: a signed pack,
licensed to the buyer's email** (sections below). Internal only: nothing about
paid packs or codes goes in the README, CurseForge text, changelog or in game. Background: the pack
ideas in [PLAN-post-launch.md](PLAN-post-launch.md) (look packs, Designer import, paid content as import strings).

## The idea

We run our own website. When someone buys a pack, the site gives them a **unique code**. The same code
is generated and stored on the server, so whenever the code is used we can check it: valid or not,
used too often or not.

## Where the check happens

The game itself can't reach the website (addons have no internet access), so the check sits where the
internet is, and the addon can add a simple one of its own:

1. **Website redeem page (the real gate).** The buyer enters the code; the server checks it, then hands
   out the pack string. The addon only imports it (Designer > Import).
2. **Stamped packs.** Each pack string carries the code it was redeemed with (inside the encoded data).
   A leaked string points back to its code, and that code can be blocked from further downloads.
3. **In-game check (a light lock, good enough).** The addon can also check the code inside the pack
   before importing (e.g. a signature from the server, verified with a public key in the addon, so codes
   can't simply be made up). Someone could read the Lua and remove the check. That's fine; see below.

## Why a lock that can be picked is still worth having

Same as a disabled button on a web page: anyone can open the browser's devtools, delete the
`disabled`, and send the form anyway. **Can** they? Yes. **Do** they? Almost never. Most people don't
know how, and the ones who could usually don't bother.

- The point of the lock isn't to make copying impossible. It's to make **paying the easy path**: buy it,
  import it, move on with your life. That's less friction than hunting for a cracked copy.
- **Motivated people will get around it, and that's okay.** They were never going to be customers.
  The goal is the 99% who just want the thing and are happy to pay for something good.
- **Proof: paid addon content already works this way.** It's often just a text string you paste in.
  Technically anyone could pass it around. Most people don't, and real businesses run on it.
- Like owning a huge house: you *could* leave the doors open and let anyone move in. You don't, and
  most people wouldn't walk in uninvited even if you did. A normal lock is enough for normal people.

So: website check + stamped packs + a light in-game check. Enough to keep honest people honest, without
spending effort on stopping the few who'll always find a way.

## Checksums (asked Dec 13)

- **On the addon's own files: not possible in WoW.** Addons can't read files (not even their own), and the
  game removes `string.dump`, so Lua can't see its own code to checksum it. And the list of checksums would
  sit in the same files as the check, so whoever edits one edits the other.
- There's no shipped binary either: addons are plain `.lua` text; the game compiles them in memory and
  gives the addon no way to read that compiled form. A file check against master is only possible
  **outside** the game (e.g. the helper app from PLAN-post-launch.md hashing the addon folder).
- **On the pack data: yes, that works.** The pack string carries a checksum or signature over its contents
  (and the buyer code). The addon checks it before importing: an edited or made-up pack is refused. Nothing
  hidden, no website call. This is the "light in-game check" above.

## Packs licensed to the buyer's email (chosen direction, Dec 13)

**No accounts: pay with an email, that's it.** The checkout (PayPal / Stripe) collects the email anyway;
nothing else is asked. No sign-up, no password, no login page, the least personal data on the server.

**Flow:**
1. Buy: checkout collects the email.
2. Delivery by email (attachment or download link, plus the buyer code). The server builds the pack string
   with `{ pack data, buyer email, buyer code, date }` and **signs** it with our private key.
3. Designer > Import: the addon checks the signature with the public key built into the addon. Edited or
   made-up pack -> refused ("This pack is damaged or not genuine"). Otherwise it imports into PTM_DB.
4. The pack shows **"Licensed to j•••@gmail.com"** in the Designer (masked, but recognizable to its owner).
5. Lost pack: enter the email on the site, get a one-time link that re-sends the packs. The email is the
   only key.

**Why this is enough:** sharing technically works, but the pack shows up in the friend's Designer as
licensed to someone else. It *feels wrong*, so most people won't use someone else's pack or pass theirs
around with their email on it. And a leaked pack traces straight back to its buyer code.

**Why a signature, not a plain checksum:** a plain checksum can be recomputed by anyone who reads our Lua,
so a made-up pack (or a changed "Licensed to") would pass. A signature can only be made with the private
key, which never leaves the server. The addon only holds the public key (fine to be public). Cost: a small,
readable signature verifier in Lua (Ed25519 in pure Lua exists; one check per import/login is fast enough).

**Privacy:** the full email is inside the buyer's own pack only; the Designer shows it masked. The addon
never sends anything anywhere (it can't).

**What it doesn't stop (accepted):** sharing by people who don't mind, and someone editing our Lua to skip
the check. That's the motivated 1%; see "Why a lock that can be picked is still worth having".

**Step up, if needed:** tie packs to the buyer's BattleTag so a shared pack is refused. Not now:
[ideas/battletag-signing-idea.md](ideas/battletag-signing-idea.md).

## Open questions (when this wakes up)

- Store and website: which shop/payment (PayPal is already the donation choice), where the redeem page lives.
- Code format: short and typeable (e.g. `PTM-XXXX-XXXX`), one per purchase, how many redeems allowed.
- Signature in Lua: a small verifier in pure Lua is doable but has to stay readable (Blizzard requires
  readable addon code; no obfuscation).
- Blizzard policy: the addon stays free; packs are content sold off-site. Recheck the
  policy when this starts.
