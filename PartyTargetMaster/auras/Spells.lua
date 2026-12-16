-- Party Target Master: auras app / Spells (part of the addon; files share the "ns" table)
local _, ns = ...
local Plain, Check = ns.Plain, ns.Check

-- Priority buffs: big defensives a healer must notice. Always shown first, with a gold frame,
-- whoever cast them and however long they last. Matched by name, so every rank and every
-- client language counts. IDs that don't exist in this client are simply skipped.
-- Every rank is listed: Blizzard's aura containers (used in combat) match exact spell IDs,
-- the same way Grid2's "add buff" works. Ranks from Grid2's WoW Forever spell table.
local PRIORITY_IDS = {
  1022, 5599, 10278,    -- Blessing of Protection
  642, 1020, 13874,     -- Divine Shield
  498, 5573, 13007,     -- Divine Protection
  19753,                -- Divine Intervention
  6940, 20729,          -- Blessing of Sacrifice
  11958,                -- Ice Block
  871, 15062, 29061,    -- Shield Wall
  12975, 12976,         -- Last Stand
  22842, 22895, 22896,  -- Frenzied Regeneration
  23725,                -- Lifegiving Gem
  5277, 4086, 15087,    -- Evasion
  22812, 20655,         -- Barkskin
  19263,                -- Deterrence
  27827, 20711,         -- Spirit of Redemption
  3169,                 -- Invulnerability (Limited Invulnerability Potion)
  33206,                -- Pain Suppression
  31224,                -- Cloak of Shadows
}
-- HoTs and shields from every healing class (only these show on the bar).
local HOT_IDS = {
  -- Druid
  774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, -- Rejuvenation
  417057, 417058, 417059, 417060, 417061, 417062, 417063, 417064, 417065, 417066, 417068,
  1236307, 1280564, 1299870, 1308568, 1310499, 1310502, 1317516,
  8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858,             -- Regrowth
  436937, 436938, 436939, 436940, 436942, 436943, 436944, 436945, 436946, 1300581,
  408120, 1238214, 1238215, 409810, 48438,                           -- Wild Growth (ranks 1-3, others)
  408124, 33763, -- Lifebloom
  102351, -- Cenarion Ward
  155777, -- Rejuvenation (Germination)
  -- Priest
  139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315,    -- Renew
  425268, 425269, 425270, 425271, 425272, 425273, 425274, 425275, 425276, 425277, 438341,
  1232734, 1236151, 1289450, 1300352,
  17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901,       -- Power Word: Shield
  437930, 1236154,
  7001, 27873, 27874,                                                -- Lightwell Renew
  41635, 41637, 401859, 401863, 401877, 401880, 401882, 402832,      -- Prayer of Mending
  1240826, 1240827, 1240848, 1240849, 1240918, 1240919, 1313379, 1313381,
  47753,  -- Divine Aegis
  77489,  -- Echo of Light
  194384, -- Atonement
  -- Shaman
  974, 379, 408514,                 -- Earth Shield
  408521, 1239242, 1239243, 61295,  -- Riptide (ranks 1-3)
  51945,    -- Earthliving
  -- Paladin
  53601, 58597, 412018, 412019, -- Sacred Shield
  53563,  -- Beacon of Light
  114163, -- Eternal Flame
  86273,  -- Illuminated Healing
  -- Monk
  119611, -- Renewing Mist
  124682, -- Enveloping Mist
  115175, -- Soothing Mist
  -- Evoker
  364343, -- Echo
  366155, -- Reversion
  355941, -- Dream Breath
}
-- Crowd control (stun, fear, polymorph, sleep, charm, sap...): shown as a big faded icon behind the
-- name. Only these; other debuffs never show. Roots and silences are left out on purpose.
local CC_IDS = {
  853, 5588, 5589, 10308,         -- Hammer of Justice
  20066, 20170,                   -- Repentance, Seal of Justice stun
  118, 12824, 12825, 12826, 28270, 28271, 28272, -- Polymorph (sheep, cow, turtle, pig)
  5782, 6213, 6215,               -- Fear
  5484, 17928,                    -- Howl of Terror
  6789, 17925, 17926,             -- Death Coil
  6358,                           -- Seduction
  710, 18647,                     -- Banish
  8122, 8124, 10888, 10890,       -- Psychic Scream
  605, 10911, 10912,              -- Mind Control
  15269,                          -- Blackout
  6770, 2070, 11297,              -- Sap
  1776, 1777, 8629, 11285, 11286, -- Gouge
  2094,                           -- Blind
  408, 8643,                      -- Kidney Shot
  1833,                           -- Cheap Shot
  5246,                           -- Intimidating Shout
  7922, 20253, 20614, 20615,      -- Charge / Intercept stun
  12809, 12798, 5530,             -- Concussion Blow, Revenge stun, Mace stun
  2637, 18657, 18658,             -- Hibernate
  5211, 6798, 8983,               -- Bash
  9005, 9823, 9827,               -- Pounce
  16922, 12355,                   -- Starfire stun, Impact
  19503,                          -- Scatter Shot
  3355, 14308, 14309,             -- Freezing Trap
  19386, 24132, 24133,            -- Wyvern Sting
  24394,                          -- Intimidation
  20549,                          -- War Stomp
  4068, 19769,                    -- Iron Grenade, Thorium Grenade
  19408, 18431, 22686,            -- Panic (Magmadar), Bellowing Roar (Onyxia, Nefarian)
}
local function IDSet(ids)
  local t = {}
  for _, id in ipairs(ids) do t[id] = true end
  return t
end
local PRIORITY_SET, HOT_SET, CC_SET = IDSet(PRIORITY_IDS), IDSet(HOT_IDS), IDSet(CC_IDS)

-- Spell IDs -> set of spell names, built on first use. Names cover every rank and
-- every client language; IDs this client doesn't have are skipped.
local function NameSet(ids)
  local set
  return function(name)
    if not set then
      set = {}
      local getName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
      for _, id in ipairs(ids) do
        local ok, n = pcall(getName, id)
        if ok and n then set[n] = true end
      end
    end
    if name == nil or not Plain(name) then return nil end -- unknown (hidden name)
    return set[name] == true
  end
end
local inPriority, inHots, inCC = NameSet(PRIORITY_IDS), NameSet(HOT_IDS), NameSet(CC_IDS)
local function IsPriority(name) return inPriority(name) == true end

-- Buff i on unit (with an aura filter) -> found, name, icon, source, duration, auraInstanceID
local function BuffAt(unit, i, filter)
  local getAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if getAura then
    local a = getAura(unit, i, filter)
    if not a then return end
    return true, a.name, a.icon, a.sourceUnit, a.duration, a.auraInstanceID, a.expirationTime
  end
  local n, ic, _, _, d, exp, src = UnitBuff(unit, i, filter)
  if not n then return end
  return true, n, ic, src, d, nil, exp
end

local function IsShort(dur) -- HoTs and shields are short; 30-minute raid buffs are not
  return Check(function() return dur and dur > 0 and dur <= 60 end, true)
end
-- Long-lasting buffs that still belong on the bar (Earth Shield lasts minutes on WoW Forever)
local inLongOk = NameSet({ 974 }) -- Earth Shield
local function ShortOrExempt(name, dur)
  return Check(function() return inLongOk(name) == true end, false) or IsShort(dur)
end
local function IsPri(name)
  return ns.BigDefOn() and Check(function() return IsPriority(name) end, false)
end

-- exports
ns.HOT_IDS, ns.PRIORITY_SET, ns.HOT_SET, ns.inHots = HOT_IDS, PRIORITY_SET, HOT_SET, inHots
ns.BuffAt, ns.ShortOrExempt, ns.IsPri = BuffAt, ShortOrExempt, IsPri
ns.CC_SET, ns.inCC = CC_SET, inCC
