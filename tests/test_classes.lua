-- A first login on every class, from level 1 up: what you can't do yet must not show as if you could.
-- The levels are the game's own (Forever 1.60.1 spell tables: which class trains which cure, and when).
local H = require("harness")
local World = require("world")
local KINDS = { "Curse", "Magic", "Disease", "Poison" }
-- class -> kind -> { level, the spells that cure it, in the order you learn them }
local CURES = {
  DRUID = { Curse = { 24, 2782 }, Poison = { 14, 8946, 2893 } },
  MAGE = { Curse = { 18, 475 } },
  PRIEST = { Magic = { 18, 527, 988 }, Disease = { 14, 528, 552 } },
  PALADIN = { Magic = { 42, 4987 }, Disease = { 8, 1152, 4987 }, Poison = { 8, 1152, 4987 } },
  SHAMAN = { Disease = { 22, 2870 }, Poison = { 16, 526 } },
  WARLOCK = { Magic = { 30, 691 } }, -- the Felhunter's Devour Magic
}
local NONE = { "WARRIOR", "ROGUE", "HUNTER" } -- no cures: they start with every kind (to call it out)
local FIRST = { DRUID = 5185, MAGE = 133, PRIEST = 2050, PALADIN = 635, SHAMAN = 331, WARLOCK = 686 } -- known at level 1

local function Login(class, level, known, db)
  return World.New({ db = db, known = known, party = { { name = "Me", class = class, me = true, level = level }, { name = "Pal", class = "ROGUE" } } })
end
-- which kinds get a dispel box on a party member who has that debuff
local function Shows(w)
  local t = {}
  for _, k in ipairs(KINDS) do
    w.person("Pal").auras = { { name = "Bad " .. k, harmful = true, kind = k } }
    w.event("UNIT_AURA", "party1"); w.tick()
    if w.cell("Pal").dispelBox[1]:IsShown() then t[#t + 1] = k end
  end
  return table.concat(t, " ")
end
local function Curable(class, level)
  local t = {}
  for _, k in ipairs(KINDS) do local c = CURES[class][k]; if c and level >= c[1] then t[#t + 1] = k end end
  return table.concat(t, " ")
end

H.group("classes")
for class, cures in pairs(CURES) do
  H.test(class .. ": a first login at any level shows only what you can cure at that level", function()
    local levels, wrong = { 1, 60 }, {}
    for _, c in pairs(cures) do levels[#levels + 1] = c[1] - 1; levels[#levels + 1] = c[1] end
    table.sort(levels)
    for i, level in ipairs(levels) do
      if level ~= levels[i - 1] then
        local w = Login(class, level)
        local got, want = Shows(w), Curable(class, level)
        if got ~= want then wrong[#wrong + 1] = ("level %d: shows [%s], can cure [%s]"):format(level, got, want) end
        H.eq(w.errors(), "")
      end
    end
    H.eq(table.concat(wrong, "; "), "")
  end)
  H.test(class .. ": the level but not the spell (not trained yet): not shown, until you train it", function()
    for k, c in pairs(cures) do
      local known = { [FIRST[class]] = true }
      local w = Login(class, c[1], known)
      H.eq(Shows(w):find(k), nil, k .. " before training")
      known[c[2]] = true; w.event("SPELLS_CHANGED"); w.tick()
      H.ok(Shows(w):find(k), k .. " after training")
      known[c[2]] = nil; known[c[#c]] = true -- only the highest rank counts as known
      w.event("SPELLS_CHANGED"); w.tick(); H.ok(Shows(w):find(k), k .. " with the last rank")
    end
  end)
end
H.test("classes without a cure start with every kind, at any level", function()
  for _, class in ipairs(NONE) do for _, level in ipairs({ 1, 60 }) do
    H.eq(Shows(Login(class, level)), "Curse Magic Disease Poison", class .. " " .. level)
  end end
end)
H.test("every class and level 1: no errors, targeting works, your first heal measures range", function()
  for _, class in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
    local w = Login(class, 1)
    w.ns.ui:Show()
    w.fight(); w.click("PTM2"); H.eq(w.now(), "Pal", class); w.peace()
    H.eq(w.ns.frames.InRange("party1"), true); H.eq(w.errors(), "", class)
  end
end)
H.test("level up: the box starts showing a kind when you learn its spell, in a fight too", function()
  local w = Login("PALADIN", 41, { [635] = true, [1152] = true })
  H.eq(Shows(w), "Disease Poison")
  w.fight(); w.levelUp(42); H.eq(Shows(w), "Disease Poison", "not trained yet")
  w.levelUp(42, { 4987 }); H.eq(Shows(w), "Magic Disease Poison"); w.peace()
  H.eq(w.errors(), "")
end)
H.test("the settings: a kind you can't cure yet is grayed out, the rest is yours to pick", function()
  local w = Login("PALADIN", 20)
  w.ns.ui:Show()
  H.eq(w.pick("MAGIC"), false, "waits for Cleanse"); H.ok(w.button("MAGIC").why:find("level 42"))
  w.pick("ALL"); H.eq(Shows(w), "Curse Magic Disease Poison", "ALL means all"); H.ok(w.button("MAGIC"):IsEnabled())
  w.pick("PALADIN"); H.eq(Shows(w), "Disease Poison")
  w.pick("POISON"); H.eq(Shows(w), "Disease"); w.pick("POISON"); H.eq(Shows(w), "Disease Poison")
  w.levelUp(42); H.eq(Shows(w), "Magic Disease Poison", "picked back to what you can cure: it follows again")
  w.pick("NONE"); H.eq(Shows(w), ""); w.levelUp(43); H.eq(Shows(w), "", "NONE stays none")
  H.eq(w.errors(), "")
end)
H.test("settings saved by 1.0.0: your class's kinds follow your level too; your own pick stays", function()
  local w = Login("DRUID", 14, nil, { dispelByClass = { DRUID = { Curse = true, Poison = true } } })
  H.eq(Shows(w), "Poison")
  w = Login("DRUID", 14, nil, { dispelByClass = { DRUID = { Curse = true } } })
  H.eq(Shows(w), "Curse", "you picked it")
end)
