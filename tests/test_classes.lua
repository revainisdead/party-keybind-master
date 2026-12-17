-- Every class, from level 1: the dispel box and its settings are the same before and after you learn to cure
-- (information first, a job later), and the first ranks of heals and defensives work like the last ones.
-- Classes, kinds and ranks are the game's own (Forever 1.60.1 spell tables).
local H = require("harness")
local World = require("world")
local KINDS = { "Curse", "Magic", "Disease", "Poison" }
local CURES = { DRUID = "Curse Poison", MAGE = "Curse", PRIEST = "Magic Disease", PALADIN = "Magic Disease Poison",
  SHAMAN = "Disease Poison", WARLOCK = "Magic", -- (the Felhunter)
  WARRIOR = "Curse Magic Disease Poison", ROGUE = "Curse Magic Disease Poison", HUNTER = "Curse Magic Disease Poison" } -- no cure: all, to call it out
-- every rank a class can train and put on a player, in training order
local HOTS = {
  DRUID = { Rejuvenation = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 },
    Regrowth = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }, ["Wild Growth"] = { 408120, 1238214, 1238215 } },
  PRIEST = { Renew = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 },
    ["Power Word: Shield"] = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 },
    ["Prayer of Mending"] = { 401859, 401863, 1240826, 1240827 } },
  SHAMAN = { Riptide = { 408521, 1239242, 1239243 } },
}
local BIG = { DRUID = { Barkskin = { 22812 }, ["Frenzied Regeneration"] = { 22842 } }, MAGE = { ["Ice Block"] = { 11958 } },
  PALADIN = { ["Blessing of Protection"] = { 1022, 5599, 10278 }, ["Blessing of Sacrifice"] = { 6940, 20729 },
    ["Divine Protection"] = { 498, 5573 }, ["Divine Shield"] = { 642, 1020 } },
  ROGUE = { Evasion = { 5277 } }, WARRIOR = { ["Shield Wall"] = { 871 } } }
local SPELLS = {} -- id -> name, as the game gives it
for _, list in ipairs({ HOTS, BIG }) do
  for _, spells in pairs(list) do for name, ids in pairs(spells) do for _, id in ipairs(ids) do SPELLS[id] = name end end end
end

-- A first login: nothing saved, none of the cures learned
local function Login(class, level, opt)
  opt = opt or {}
  opt.spells = SPELLS
  opt.party = { { name = "Me", class = class, me = true, level = level }, { name = "Pal", class = "ROGUE" } }
  return World.New(opt)
end
-- which kinds get the dispel box, and the dot in its color, on a party member who has that debuff
local function Shows(w)
  local t = {}
  for _, k in ipairs(KINDS) do
    w.person("Pal").auras = { { name = "Bad " .. k, harmful = true, kind = k } }
    w.event("UNIT_AURA", "party1"); w.tick()
    local row, c = w.cell("Pal"), w.ns.DISPEL[k]
    local box = row.dispelBox[1]:IsShown()
    H.eq(row.dispel:IsShown() and row.dispel.color[1] == c[1] and row.dispel.color[2] == c[2], box, k .. ": dot and box together")
    if box then H.eq(row.dispelBox[1].color[1], c[1], k .. " color"); t[#t + 1] = k end
  end
  return table.concat(t, " ")
end
local function Settings(w) -- what the dispel settings look like: each tile's state
  w.ns.ui:Show()
  local t = {}
  for _, k in ipairs({ "ALL", "NONE", "CURSE", "MAGIC", "DISEASE", "POISON" }) do
    local b = w.button(k)
    t[#t + 1] = k .. (b:IsEnabled() and "+" or "-") .. tostring(b.edges[1].color[4])
  end
  return table.concat(t, " ")
end

H.group("classes")
for class, want in pairs(CURES) do
  H.test(class .. ": the dispel box, dot and settings are the same at every level, learned or not", function()
    local settings
    for _, level in ipairs({ 1, 10, 30, 60 }) do
      local w = Login(class, level)
      H.eq(Shows(w), want, "level " .. level)
      settings = settings or Settings(w)
      H.eq(Settings(w), settings, "settings at level " .. level)
      w.levelUp(level + 1, { 2782, 475, 527, 4987, 1152, 526, 2870, 691 }) -- every cure learned
      H.eq(Shows(w), want, "after learning"); H.eq(Settings(w), settings)
      H.eq(w.errors(), "")
    end
    H.eq(settings:find("%-"), nil, "every dispel tile can be clicked from level 1")
  end)
  H.test(class .. " at level 1: starts, targets and fights without an error", function()
    local w = Login(class, 1)
    w.ns.ui:Show()
    w.fight(); w.click("PTM2"); H.eq(w.now(), "Pal"); w.person("Pal").hp = 10; w.event("UNIT_HEALTH", "party1"); w.tick()
    w.peace(); H.eq(w.ns.frames.InRange("party1"), true); H.eq(w.errors(), "")
  end)
end

H.group("low ranks")
H.test("every rank is in the lists the game draws the icons from", function()
  local ns = H.Load(nil)
  for _, spells in pairs(HOTS) do for name, ids in pairs(spells) do
    for rank, id in ipairs(ids) do H.ok(ns.HOT_SET[id], name .. " rank " .. rank) end
  end end
  for _, spells in pairs(BIG) do for name, ids in pairs(spells) do
    for rank, id in ipairs(ids) do H.ok(ns.PRIORITY_SET[id], name .. " rank " .. rank) end
  end end
end)
H.test("the first rank shows as an icon with its time left, like the last one", function()
  for class, spells in pairs(HOTS) do for name, ids in pairs(spells) do
    local w = Login(class, 10)
    for _, id in ipairs({ ids[1], ids[#ids] }) do
      w.person("Pal").auras = { { name = name, id = id, mine = true, duration = 12 } }
      w.event("UNIT_AURA", "party1"); w.tick(); w.tick()
      local icon = w.cell("Pal").hots[1]
      H.ok(icon:IsShown(), name .. " " .. id); H.eq(icon.texture, name); H.eq(tostring(icon.timer:GetText()), "12")
    end
    H.eq(w.errors(), "")
  end end
end)
H.test("a defensive's first rank goes first, before your HoTs", function()
  for _, spells in pairs(BIG) do for name, ids in pairs(spells) do
    local w = Login("DRUID", 10)
    w.person("Pal").auras = { { name = "Rejuvenation", id = 774, mine = true }, { name = name, id = ids[1] } }
    w.event("UNIT_AURA", "party1"); w.tick()
    H.eq(w.cell("Pal").hots[1].texture, name); H.eq(w.cell("Pal").hots[2].texture, "Rejuvenation")
  end end
end)
-- You cast a HoT on Pal; its tooltip says this. Returns the healing still to come, as the bar shows it
local function Forecast(id, tooltip, level)
  local w = Login("DRUID", level or 4, { globals = { C_Spell = { GetSpellName = function(i) return SPELLS[i] or "spell " .. i end,
    IsSpellInRange = function() end, GetSpellDescription = function() return tooltip end } } })
  w.event("UNIT_SPELLCAST_SENT", "player", "Pal", "cast-1", id)
  w.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", id)
  w.tick()
  H.eq(w.errors(), "")
  local row = w.cell("Pal")
  return row.hotShade:IsShown() and row.hotFc:GetValue() or nil, w
end
H.test("the heal forecast reads a first rank's small numbers", function()
  H.eq(Forecast(774, "Heals the target for 32 over 12 sec."), 32)
  H.eq(Forecast(8936, "Heals a friendly target for 93 to 107 and another 98 over 21 sec."), 98)
  H.eq(Forecast(25299, "Heals the target for 1,349 over 12 sec.", 60), 1349)
end)
H.test("a rank we don't know, or a tooltip without numbers: no forecast, no error, the icon still works", function()
  H.eq(Forecast(774, ""), nil); H.eq(Forecast(774, nil), nil)
  SPELLS[999001] = "Rejuvenation" -- a new rank, same name
  local v, w = Forecast(999001, "Heals the target for 12 over 12 sec.")
  SPELLS[999001] = nil
  H.eq(v, 12); H.ok(w.ns.HOT_SET[999001], "learned: its icon shows in combat too")
end)
