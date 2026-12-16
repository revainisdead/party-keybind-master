-- Dispel kinds, spell lists and the HoT tooltip reader (Spells, Auras)
local H = require("harness")

H.group("auras: dispel kind")
H.test("the first kind you care about, in Curse, Magic, Disease, Poison order", function()
  local ns = H.Load({ dispel = { Curse = true, Poison = true } })
  H.eq(ns.DotKind({ Poison = true, Curse = true }), "Curse")
  H.eq(ns.DotKind({ Poison = true }), "Poison")
  H.eq(ns.DotKind({ Disease = true }), nil, "a kind you don't care about")
  H.eq(ns.DotKind(nil), nil)
end)

H.group("auras: spell lists")
H.test("HoT and CC lists hold spell IDs", function()
  local ns = H.Load(nil)
  H.eq(ns.HOT_SET[774], true, "Rejuvenation rank 1")
  H.eq(ns.HOT_SET[139], true, "Renew rank 1")
  H.ok(#ns.HOT_IDS > 10, "every rank listed")
  local n = 0; for _ in pairs(ns.CC_SET) do n = n + 1 end
  H.ok(n > 10, "crowd control list")
end)
H.test("names come from the game's spell names", function()
  local names = { [774] = "Rejuvenation", [118] = "Polymorph" }
  local ns = H.Load(nil, { C_Spell = { GetSpellName = function(id) return names[id] end } })
  H.eq(ns.inHots("Rejuvenation"), true); H.eq(ns.inHots("Polymorph"), false)
  H.eq(ns.inHots(nil), nil, "unknown name")
end)
H.test("big defensives go first only with the switch on", function()
  local names = { [1022] = "Blessing of Protection" }
  local get = { C_Spell = { GetSpellName = function(id) return names[id] end } }
  H.eq(H.Load({ parts = { bigDef = false } }, get).IsPri("Blessing of Protection"), false)
end)

H.group("auras: HoT tooltip")
H.test("reads both tooltip wordings, with thousands commas", function()
  local desc = {
    [1] = "Heals the target for 1349 over 12 sec.",
    [2] = "Heals the target of 830 damage over 15 sec.",
    [3] = "Heals a friendly target for 1,179 to 1,303 and another 1,428 over 21 sec.",
    [4] = "Increases armor.",
  }
  local ns = H.Load(nil, { C_Spell = { GetSpellDescription = function(id) return desc[id] end } })
  local a, s = ns.HotAmount(1); H.eq(a, 1349); H.eq(s, 12)
  a, s = ns.HotAmount(2); H.eq(a, 830); H.eq(s, 15)
  a, s = ns.HotAmount(3); H.eq(a, 1428); H.eq(s, 21)
  H.eq(ns.HotAmount(4), nil)
end)
H.test("tank cooldowns are big defensives (one gold icon, first in line, never twice)", function()
  local ns = H.Load(nil)
  for _, id in ipairs({ 871, 12975, 498, 642, 22812, 22842 }) do H.ok(ns.PRIORITY_SET[id], "missing " .. id) end
  H.eq(ns.PRIORITY_SET[774], nil, "Rejuvenation is not a big defensive")
  H.eq(ns.TANK_CD_SET, nil, "no separate tank cooldown list")
end)
H.test("short buffs (HoTs, shields) count; long raid buffs don't; hidden durations count", function()
  local ns = H.Load(nil)
  H.eq(ns.ShortOrExempt("x", 12), true)
  H.eq(ns.ShortOrExempt("x", 1800), false)
  H.eq(ns.ShortOrExempt("x", 0), false)
  H.eq(ns.ShortOrExempt("x", setmetatable({}, { __lt = function() error("secret") end, __le = function() error("secret") end })), true)
end)

H.group("auras: each row only its own member")
-- The game's aura lists (HoTs, dispel dot, crowd control, tank cooldowns) show EVERY unit's auras (enemies
-- too) unless tied to one unit the game can see. Row:Bind must tie each list to its own member only.
local function FakeContainer()
  local c = { unit = "none", enabled = nil }
  function c:GetUnit() return self.unit end
  function c:SetUnit(u) self.unit = u end
  function c:SetEnabled(v) self.enabled = v end
  function c:SetShown(v) self.shown = v end
  function c:UpdateAllAuras() end
  return c
end
local function BoundRow(visible, unit, testing)
  local ns = H.Load({}, { UnitIsVisible = function() return visible end })
  ns.S.USE_CONTAINERS, ns.S.testing = true, testing or false
  local row = setmetatable({ slot = { GetAttribute = function() return unit end } }, { __index = ns.Row })
  for _, k in ipairs({ "iconC", "dotC", "ccC" }) do row[k] = FakeContainer() end
  row:Bind()
  return row
end
H.test("a member the game can see: every list follows that member only", function()
  local row = BoundRow(true, "raid7")
  for _, k in ipairs({ "iconC", "dotC", "ccC" }) do
    H.eq(row[k].unit, "raid7", k); H.eq(row[k].enabled, true, k)
  end
end)
H.test("a member out of sight: every list off and on no unit (never everyone's auras)", function()
  local row = BoundRow(false, "raid7")
  for _, k in ipairs({ "iconC", "dotC", "ccC" }) do
    H.eq(row[k].unit, "none", k); H.eq(row[k].enabled, false, k); H.eq(row[k].shown, false, k)
  end
end)
H.test("empty slot or TEST mode: lists off", function()
  for _, row in ipairs({ BoundRow(true, nil), BoundRow(true, "raid7", true) }) do
    H.eq(row.ccC.unit, "none"); H.eq(row.ccC.enabled, false)
  end
end)

H.group("auras: Forever's ranks")
H.test("every trainable rank of Wild Growth and Riptide, and Lifebloom, is in the HoT list", function()
  local ns = H.Load(nil)
  for _, id in ipairs({ 408120, 1238214, 1238215, 408521, 1239242, 1239243, 408124, 408514, 412018 }) do H.ok(ns.HOT_SET[id], id) end
end)
H.test("a party-wide HoT counts for the target's own raid group only", function()
  local groups = { 1, 2, 2, 1, 2 }
  local ns = H.Load(nil, { IsInRaid = function() return true end, GetNumGroupMembers = function() return #groups end,
    GetRaidRosterInfo = function(i) return "n" .. i, 0, groups[i] end, UnitExists = function() return true end,
    UnitIsVisible = function(u) return u ~= "raid5" end })
  H.eq(table.concat(ns.auras.GroupOf("raid2"), ","), "raid2,raid3", "raid5 is out of sight")
end)
