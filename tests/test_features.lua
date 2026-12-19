-- The main features, as a player uses them: docs/FEATURES.md says what they are, each line there has an id,
-- and each id has at least one test here (the last test checks both ways). The whole addon runs in a pretend
-- game (tests/world.lua): press the keys, click the frames, look at who is targeted and what shows.
-- These are promises to players: a change that turns one red is a change in behavior, not a test to adjust.
local H = require("harness")
local World = require("world")
local eq, ok = H.eq, H.ok

local tested = {}
local function feature(id, name, f)
  tested[id] = true
  H.test(id .. " " .. name, f)
end
local NEXT, PREV = "`", "SHIFT-`"
local function clean(w) eq(w.errors(), "", "errors") end
local function inAndOutOfCombat(f) f(false); f(true) end

-- =====================================================================================================
H.group("features: switch groups")
feature("SWITCH-1", "the keys step through the groups in use, forward and back, around the end", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5, [4] = 3, [8] = 5 })
    if combat then w.fight() end
    local seen = {}
    for i = 1, 5 do w.press(NEXT); seen[i] = w.group() end
    eq(table.concat(seen, " "), "2 4 8 1 2")
    for i = 1, 5 do w.press(PREV); seen[i] = w.group() end
    eq(table.concat(seen, " "), "1 8 4 2 1")
    clean(w)
  end)
end)
feature("SWITCH-2", "your target moves to the same party number of the new group", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5, 5 })
    if combat then w.fight() end
    w.click("PTM2"); eq(w.now(), "A2")
    w.press(NEXT); eq(w.now(), "B2")
    w.press(NEXT); eq(w.now(), "C2")
    w.press(PREV); eq(w.now(), "B2")
    clean(w)
  end)
end)
feature("SWITCH-3", "a smaller group: its last member, then your number again in a group that has it", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 3, 5 })
    if combat then w.fight() end
    w.click("PTM5")
    w.press(NEXT); eq(w.now(), "B3")
    w.press(NEXT); eq(w.now(), "C5")
    clean(w)
  end)
end)
feature("SWITCH-4", "an enemy or no target: the group switches, your target stays", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5 })
    w.click("PTM2")
    if combat then w.fight() end
    w.enemy(); w.press(NEXT); eq(w.group(), 2); eq(w.now(), "Boss")
    w.noTarget(); w.press(NEXT); eq(w.group(), 1); eq(w.now(), nil)
    clean(w)
  end)
end)
feature("SWITCH-5", "your own keys, and the on / off switch", function()
  local w = World.Raid({ 5, 5 }, { db = { up = "TAB", down = "SHIFT-TAB" } })
  ok(w.press("TAB")); eq(w.group(), 2)
  ok(w.press("SHIFT-TAB")); eq(w.group(), 1)
  eq(w.press(NEXT), false, "the default key is free again")
  w.env.PTM_DB.keysOn = false; w.ns.Changed()
  eq(w.press("TAB"), false, "off: the game's own bind works")
  w.env.PTM_DB.keysOn = true; w.ns.Changed()
  ok(w.press("TAB")); eq(w.group(), 2)
  clean(w)
end)
feature("SWITCH-6", "solo or in a party there is one group: you and your party", function()
  local w = World.New({ party = { { name = "Me", class = "DRUID", me = true }, { name = "P1" }, { name = "P2" } } })
  w.click("PTM1"); eq(w.now(), "Me")
  w.click("PTM3"); eq(w.now(), "P2")
  w.press(NEXT); eq(w.group(), 1); eq(w.now(), "P2")
  local solo = World.New({})
  solo.click("PTM1"); eq(solo.now(), "Me"); solo.press(NEXT); eq(solo.group(), 1)
  clean(w); clean(solo)
end)

-- =====================================================================================================
H.group("features: target members")
feature("TARGET-1", "PTM1-5 target members 1-5 of the group you're on, in the raid's own order", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5 }, { mySpot = 3 }) -- you are third: not moved to the front
    if combat then w.fight() end
    for g, letter in ipairs({ "A", "B" }) do
      for i = 1, 5 do w.click("PTM" .. i); eq(w.now(), letter .. i, "group " .. g) end
      w.press(NEXT)
    end
    clean(w)
  end)
end)
feature("TARGET-2", "a member who isn't there: the key does nothing", function()
  local w = World.Raid({ 5, 2 })
  w.click("PTM2"); w.press(NEXT); eq(w.now(), "B2")
  w.click("PTM4"); eq(w.now(), "B2")
  w.press(NEXT); eq(w.now(), "A2", "and your party number is kept")
  clean(w)
end)
feature("TARGET-3", "the rows and raid cells are real unit buttons: click, @mouseover, click-casting", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5 }, { db = { show = "box" } })
    if combat then w.fight() end
    w.click("PTMRow4"); eq(w.now(), "A4", "box row")
    w.press(NEXT); eq(w.now(), "B4", "a clicked row counts as your party number")
    for i = 1, 5 do
      local row = w.names["PTMRow" .. i]
      eq(w.who(row.at.unit).name, "B" .. i, "@mouseover follows the group")
      ok(w.env.ClickCastFrames[row], "click-casting")
    end
    clean(w)
  end)
  local w = World.Raid({ 5, 5 })
  local _, cell = w.cell("B3")
  eq(w.who(cell.at.unit).name, "B3"); ok(w.env.ClickCastFrames[cell])
  w.click(cell, "RightButton"); eq(w.now(), nil, "right click is yours")
  w.click(cell); eq(w.now(), "B3")
  clean(w)
end)
feature("TARGET-4", "one click makes the five macros; the ones you already have stay", function()
  local w = World.Raid({ 5, 5 })
  w.macros[1] = { name = "my heal", body = "/click PTM2\n/cast Rejuvenation" }
  w.ns.ui:Show()
  w.pick("CREATE ALL 5 MACROS")
  local made = {}
  for _, m in ipairs(w.macros) do made[#made + 1] = m.name .. "=" .. m.body:match("^[^\n]+") end
  eq(table.concat(made, ", "), "my heal=/click PTM2, PTM 1=/click PTM1, PTM 3=/click PTM3, PTM 4=/click PTM4, PTM 5=/click PTM5")
  clean(w)
end)
feature("TARGET-6", "the macros go to General (all your characters); the character tab only when General is full", function()
  local function Make(general, room)
    local w = World.Raid({ 5, 5 })
    for k = 1, general do w.macros[k] = { name = "mine " .. k, body = "/say hi" } end
    w.macroRoom = room
    w.ns.ui:Show()
    w.pick("CREATE ALL 5 MACROS")
    local where = {}
    for _, m in ipairs(w.macros) do if m.name:find("^PTM") then where[#where + 1] = m.perChar and "char" or "general" end end
    clean(w)
    return table.concat(where, ",")
  end
  eq(Make(0), "general,general,general,general,general")
  eq(Make(40), "general,general,general,general,general", "more than the old limit of 36: still General")
  eq(Make(118), "general,general,char,char,char", "General fills up first")
  eq(Make(120), "char,char,char,char,char", "General full")
  eq(Make(30, { account = 32, character = 30 }), "general,general,char,char,char", "a client with a smaller General tab")
end)
feature("TARGET-7", "a square per macro (pets too): drag, right-click deletes ours, an off square makes just that one", function()
  local w = World.Raid({ 5, 5 })
  w.macros[1] = { name = "my pet heal", body = "/click PTM7\n/cast Mend Pet" }
  w.ns.ui:Show()
  local tiles = w.ns.settings.macroTiles
  w.pick("CREATE ALL 5 MACROS")
  local names = {}
  for _, m in ipairs(w.macros) do names[#names + 1] = m.name end
  eq(table.concat(names, ","), "my pet heal,PTM 1,PTM 2,PTM 3,PTM 4,PTM 5", "the big button: members only")
  w.click(tiles[6]); eq(w.macros[#w.macros].name .. "=" .. w.macros[#w.macros].body, "PTM 6=/click PTM6", "off: click makes it")
  eq(w.macros[#w.macros].perChar, nil, "in General")
  eq(w.macros[2].icon, 4622457, "party 1's icon"); eq(w.macros[3].icon, 1394952, "2-5 share one")
  w.click(tiles[6]); eq(w.cursor, "PTM 6", "on: picked up for your bar")
  w.click(tiles[6], "RightButton")
  for _, m in ipairs(w.macros) do eq(m.name ~= "PTM 6", true, "right-click deleted it") end
  w.click(tiles[2], "RightButton")
  for _, m in ipairs(w.macros) do eq(m.name ~= "PTM 2", true, "members too") end
  w.click(tiles[7], "RightButton"); eq(w.macros[1].name, "my pet heal", "your own macro stays")
  for _, m in ipairs(w.macros) do if m.name == "PTM 1" then m.body = "/click PTM1\n/cast Rejuvenation" end end
  w.click(tiles[1], "RightButton")
  local kept = false
  for _, m in ipairs(w.macros) do kept = kept or m.name == "PTM 1" end
  eq(kept, true, "our PTM 1 that you edited is yours now: it stays")
  w.ns.ui:Hide(); w.ns.settings.setup:Show() -- only the target macros window open
  w.fight(); eq(tiles[3]:IsEnabled(), false, "in combat: grayed, unclickable"); w.peace()
  eq(tiles[3]:IsEnabled(), true, "after the fight")
  w.click(tiles[7]); eq(w.cursor, "my pet heal", "and it's the one the square picks up")
  clean(w)
end)
feature("TARGET-8", "the Designer's MACRO ICONS re-icons the macros the addon made, never yours", function()
  local w = World.Raid({ 5, 5 })
  w.macros[1] = { name = "my heal", icon = "Mine", body = "/click PTM3\n/cast Renew" }
  w.ns.ui:Show()
  w.pick("CREATE ALL 5 MACROS")
  w.ns.styles.window:Show()
  local holy
  for _, b in ipairs(w.ns.styles.window.iconTiles) do if b.key == "holy" then holy = b end end
  w.click(holy)
  local icons = {}
  for _, m in ipairs(w.macros) do icons[#icons + 1] = m.name .. "=" .. tostring(m.icon) end
  eq(table.concat(icons, ", "), "my heal=Mine, PTM 1=Spell_Holy_PowerWordShield, PTM 2=Spell_Holy_Renew, "
    .. "PTM 4=Spell_Holy_Renew, PTM 5=Spell_Holy_Renew")
  w.click(w.ns.settings.macroTiles[6])
  eq(w.macros[#w.macros].icon, "Ability_Hunter_MendPet", "a new macro gets the set's icon")
  local row = w.ns.styles.window.macroRow
  w.click(row[1]); eq(w.cursor, "PTM 1", "the Designer's row: picked up for your bar")
  w.click(row[2], "RightButton")
  for _, m in ipairs(w.macros) do eq(m.name ~= "PTM 2", true, "the Designer's row: right-click deletes") end
  w.click(row[2]); eq(w.macros[#w.macros].name .. "=" .. tostring(w.macros[#w.macros].icon), "PTM 2=Spell_Holy_Renew",
    "an off one: click makes it, with the set's icon")
  w.fight()
  eq(w.ns.styles.window.iconTiles[1]:IsEnabled(), false, "in combat the sets gray out")
  eq(row[1]:IsEnabled(), false, "and the row")
  w.click(w.ns.styles.window.iconTiles[1]); eq(w.env.PTM_DB.iconSet, "holy", "not in combat")
  w.peace(); eq(row[1]:IsEnabled(), true, "after the fight")
  clean(w)
end)
local function PetRaid(show)
  local db = { show = show }
  local w = World.Raid({ 5, 5 }, { db = db })
  w.env.PTM_DB.parts.pets = true
  w.setPet("A2", "Wolf"); w.setPet("A4", "Imp"); w.setPet("B5", "Cat")
  w.ns.Changed(); w.tick()
  return w
end
feature("TARGET-5", "PTM6-10 target the group's pets, in the order they show", function()
  for _, show in ipairs({ "raid", "box" }) do
    local w = PetRaid(show)
    w.fight()
    w.click("PTM6"); eq(w.now(), "Wolf", show)
    w.click("PTM7"); eq(w.now(), "Imp", show)
    w.click("PTM8"); eq(w.now(), "Imp", show .. ": no third pet")
    w.press(NEXT); w.click("PTM6"); eq(w.now(), "Cat", show)
    w.press(PREV); w.setPet("A2", nil); w.click("PTM6"); eq(w.now(), "Imp", show .. ": a pet died mid-fight")
    clean(w)
  end
end)

-- =====================================================================================================
H.group("features: the group follows your target")
feature("FOLLOW-1", "click anyone in the raid frames: their group is the one you're on", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5, 5 })
    if combat then w.fight() end
    local _, cell = w.cell("C4")
    w.click(cell); eq(w.now(), "C4"); eq(w.group(), 3)
    w.press(NEXT); eq(w.now(), "A4", "and the keys go on from there")
    clean(w)
  end)
end)
feature("FOLLOW-2", "target someone any other way, out of combat: the group follows at once", function()
  local w = World.Raid({ 5, 5, 5 })
  w.target_("C2"); eq(w.group(), 3)
  w.click("PTM5"); eq(w.now(), "C5")
  w.target_("A4"); eq(w.group(), 1); w.press(NEXT); eq(w.now(), "B4")
  clean(w)
end)
feature("FOLLOW-3", "in combat, with two groups, it follows at once too", function()
  -- what the game says about yourself as a target isn't known for sure: every answer must work
  for _, answer in ipairs({ "none", "other", "mine" }) do
    local w = World.Raid({ 5, 5 })
    w.playerAnswer = answer; w.ns.Refresh()
    w.fight()
    w.target_("B4"); w.tick(); eq(w.group(), 2, answer)
    w.click("PTM1"); eq(w.now(), "B1", answer)
    w.target_("A3"); w.tick(); eq(w.group(), 1, answer)
    clean(w)
  end
end)
feature("FOLLOW-4", "in combat, with more groups, at the latest when the fight ends", function()
  local w = World.Raid({ 5, 5, 5 })
  w.fight()
  w.target_("C2")
  w.peace(); eq(w.group(), 3); eq(w.now(), "C2")
  clean(w)
end)
feature("FOLLOW-5", "an enemy never changes the group you're on", function()
  inAndOutOfCombat(function(combat)
    local w = World.Raid({ 5, 5 })
    w.press(NEXT)
    if combat then w.fight() end
    w.enemy(); w.tick(); eq(w.group(), 2)
    clean(w)
  end)
end)

-- =====================================================================================================
H.group("features: the raid changes mid-fight")
feature("ROSTER-1", "someone leaves: every key targets the right person right away", function()
  local w = World.Raid({ 5, 5 })
  w.fight()
  w.leave("A2") -- every raid id after A2 is someone else now
  w.click("PTM2"); eq(w.now(), "A3")
  w.press(NEXT); eq(w.now(), "B2")
  w.click("PTM5"); eq(w.now(), "B5")
  clean(w)
end)
feature("ROSTER-2", "someone joins or is moved: the keys and frames have them", function()
  local w = World.Raid({ 5, 3 })
  w.fight()
  w.join(2, { name = "New" })
  w.press(NEXT); w.click("PTM4"); eq(w.now(), "New")
  w.move("A5", 2); w.click("PTM1"); eq(w.now(), "A5", "the raid's order: A5 comes before B1")
  w.click("PTM5"); eq(w.now(), "New")
  ok(w.cell("New"), "in the raid frames too")
  clean(w)
end)
feature("ROSTER-3", "your selected group empties: the first group left", function()
  local w = World.Raid({ 2, 5, 1 })
  w.press(PREV); eq(w.group(), 3)
  w.fight()
  w.leave("C1"); eq(w.group(), 1)
  w.click("PTM2"); eq(w.now(), "A2")
  clean(w)
end)

-- =====================================================================================================
H.group("features: what you see")
-- Grid2's frames for group 2 of the raid, side by side; returns the marker that goes around them
local function Grid2World(show, mark)
  local w = World.Raid({ 5, 5 }, { db = { show = show, pointerMark = mark } })
  local frames = {}
  for n = 1, 10 do
    local f = w.env.CreateFrame("Button", nil, w.env.UIParent)
    local col, row = (n - 1) % 5, math.floor((n - 1) / 5)
    f.rect = { 100 + col * 50, 148 + col * 50, 500 - row * 40, 462 - row * 40 } -- left, right, top, bottom
    frames[f] = "raid" .. n
  end
  w.env.Grid2Frame = { activatedFrames = frames }
  for _, f in ipairs(w.frames) do
    if f.strata == "HIGH" and #f.regions == 5 and f.parent == w.env.UIParent then w.marker = f end
  end
  return w
end
feature("SHOW-1", "Raid: every group at once; Box: only the group you're on", function()
  local w = World.Raid({ 5, 5, 2 })
  for _, n in ipairs({ "A1", "A5", "B3", "C2" }) do ok(w.cell(n), n .. " in the raid frames") end
  eq(w.ns.box:IsVisible(), false)
  w.env.PTM_DB.show = "box"; w.ns.Changed(); w.tick()
  eq(w.cell("A1"), nil); ok(w.ns.box:IsVisible())
  w.press(NEXT)
  for i = 1, 5 do eq(w.ns.rows[i].name:GetText(), "B" .. i) end
  eq(w.ns.header:GetText(), "Group 2")
  clean(w)
end)
feature("SHOW-2", "Raid: the pointer marks your group, the gold box your target (or swapped)", function()
  local w = World.Raid({ 5, 5 })
  local at
  local shape = w.ns.styles.Shape
  w.ns.styles.Shape = function(m, st, size, color, side, target) at = { m, side, target }; return shape(m, st, size, color, side, target) end
  w.click("PTM3"); w.press(NEXT)
  local x = w.ns.RaidCellPos(2, 1)
  ok(at[1]:IsVisible()); eq(at[2], "below"); eq(at[3].points[1][4], x, "under group 2")
  ok(w.cell("B3").threatBox[1]:IsShown(), "gold box"); eq(w.cell("B2").threatBox[1]:IsShown(), false)
  eq(w.cell("B3").ring:IsShown(), false)
  w.env.PTM_DB.look = "current"; w.ns.Changed(); w.tick()
  ok(w.cell("B3").ring:IsShown(), "pointer on your target"); eq(w.cell("B3").threatBox[1]:IsShown(), false)
  clean(w)
end)
feature("SHOW-3", "Grid2: a gold box or arrow on the selected group, right on Grid2's own frames", function()
  for _, show in ipairs({ "pointer", "both" }) do
    local w = Grid2World(show)
    w.fight(); w.press(NEXT)
    ok(w.marker:IsShown(), show)
    local p = w.marker.points[1]
    eq(p[4], 97); eq(p[5], 419); eq(w.marker:GetWidth(), 254); eq(w.marker:GetHeight(), 44) -- all of group 2, 3 px around
    ok(w.marker.regions[1]:IsShown(), "box"); eq(w.marker.regions[5]:IsShown(), false)
    w.press(NEXT); eq(w.marker.points[1][5], 459, "back around group 1")
    clean(w)
  end
  local w = Grid2World("pointer", "arrow"); w.tick()
  eq(w.marker.regions[1]:IsShown(), false); ok(w.marker.regions[5]:IsShown(), "arrow")
end)
feature("SHOW-4", "Grid2: none of our frames, Grid2's and the game's stay as they are; the keys all work", function()
  local w = Grid2World("pointer")
  eq(w.ns.box:IsVisible(), false); eq(w.ns.raid:IsVisible(), false)
  eq(next((w.ns.BlizzState())), nil, "nothing of the game's hidden")
  w.fight()
  w.click("PTM2"); w.press(NEXT); eq(w.now(), "B2"); w.click("PTM5"); eq(w.now(), "B5")
  w.leave("A1"); w.click("PTM1"); eq(w.now(), "B1")
  clean(w)
end)
feature("SHOW-5", "Grid2 isn't needed or touched: not installed, or not chosen, no marker and no errors", function()
  local w = World.Raid({ 5, 5 }, { db = { show = "pointer" } })
  w.press(NEXT); clean(w)
  w = Grid2World("raid"); w.press(NEXT); eq(w.marker:IsShown(), false); clean(w)
end)

-- =====================================================================================================
H.group("features: what a healer needs")
-- A raid where B2 is the one to look at
local SPELLS = { [774] = "Rejuvenation", [139] = "Renew", [871] = "Shield Wall", [118] = "Polymorph" }
local function Look(person, parts, db)
  db = db or {}
  local w = World.Raid({ 5, 5 }, { db = db, spells = SPELLS })
  for k, v in pairs(person) do w.person("B2")[k] = v end
  for k, v in pairs(parts or {}) do w.env.PTM_DB.parts[k] = v end
  w.ns.Changed(); w.tick()
  clean(w)
  return w.cell("B2"), w
end
local function Icons(row)
  local t = {}
  for _, tex in ipairs(row.hots) do if tex:IsShown() then t[#t + 1] = tex.texture end end
  return table.concat(t, ", ")
end
feature("MEMBER-1", "name and health, as a bar and a number (% or amount)", function()
  local row, w = Look({ hp = 1500, max = 2000 })
  eq(row.name:GetText(), "B2"); eq(row.bar:GetValue(), 1500); eq(row.bar.max, 2000)
  eq(row.hpText:GetText(), "75%"); ok(row.hpText:IsShown())
  w.env.PTM_DB.hpStyle = "num"; w.ns.Changed(); w.tick(); eq(row.hpText:GetText(), "1500")
  eq(Look({ hp = 50 }, { hpText = false }).hpText:IsShown(), false, "off")
end)
feature("MEMBER-2", "heals being cast show after the health", function()
  local row = Look({ hp = 40, incoming = 25 })
  ok(row.forecast:IsShown()); eq(row.forecast:GetValue(), 25); ok(row.castShade:IsShown())
  eq(Look({ hp = 40, incoming = 25 }, { forecast = false }).castShade:IsShown(), false, "off")
end)
local BUFFS = { { name = "Rejuvenation", mine = true }, { name = "Renew" }, { name = "Shield Wall" },
  { name = "Mark of the Wild", mine = true, duration = 1800 } }
feature("MEMBER-3", "HoT icons: yours, or every healer's; big defensives first; no long buffs", function()
  eq(Icons(Look({ auras = BUFFS })), "Shield Wall, Rejuvenation", "yours")
  eq(Icons(Look({ auras = BUFFS }, { hotsFrom = "all" })), "Shield Wall, Rejuvenation, Renew", "everyone's")
  eq(Icons(Look({ auras = BUFFS }, { hotsFrom = "all" }, { maxHots = 2 })), "Shield Wall, Rejuvenation", "Max HoTs 2")
  eq(Icons(Look({ auras = BUFFS }, { hots = false })), "", "off")
end)
feature("MEMBER-4", "a dispel box for the kinds you can cure", function()
  local row, w = Look({ auras = { { name = "Hex", harmful = true, kind = "Curse" } } }) -- you're a druid
  ok(row.dispelBox[1]:IsShown()); eq(row.dispelBox[1].color[1], w.ns.DISPEL.Curse[1])
  eq(Look({ auras = { { name = "Frost", harmful = true, kind = "Magic" } } }).dispelBox[1]:IsShown(), false, "not yours")
  eq(Look({ auras = { { name = "Hex", harmful = true, kind = "Curse" } } }, { dispel = false }).dispelBox[1]:IsShown(), false, "off")
end)
feature("MEMBER-5", "crowd control", function()
  local sheep = { auras = { { name = "Polymorph", harmful = true, kind = "Magic" } } }
  local row = Look(sheep)
  ok(row.cc:IsShown()); eq(row.cc.texture, "Polymorph")
  eq(Look({ auras = { { name = "Sunder", harmful = true } } }).cc:IsShown(), false, "other debuffs don't show")
  eq(Look(sheep, { cc = false }).cc:IsShown(), false, "off")
end)
feature("MEMBER-6", "threat on the mob, in steps", function()
  for pct, c in pairs({ [20] = "low", [60] = "yellow", [80] = "orange", [110] = "red" }) do
    local row, w = Look({ threat = pct })
    w.enemy()
    local want = w.ns.THREAT[c]
    eq(table.concat({ row.threat.color[1], row.threat.color[2], row.threat.color[3] }, " "), table.concat(want, " "), pct)
  end
  eq(Look({ threat = 80 }, { threat = false }).threat:IsShown(), false, "off")
end)
feature("MEMBER-7", "priority role: tank shield and healer cross; healers' mana", function()
  local row = Look({ role = "HEALER", mana = 35 })
  ok(row.mana:IsShown()); eq(row.mana:GetValue(), 35); ok(row.roleIcon:IsShown(), "the healer cross")
  eq(row.roleArt, "HEALER")
  row = Look({ role = "TANK" })
  ok(row.roleIcon:IsShown()); eq(row.roleArt, "TANK"); eq(row.mana:IsShown(), false)
  eq(Look({ role = "DAMAGER" }).roleIcon:IsShown(), false, "damage dealers: none")
  eq(Look({ role = "TANK" }, { roles = false }).roleIcon:IsShown(), false, "off")
  eq(Look({ role = "HEALER" }, { roles = false }).roleIcon:IsShown(), false, "off")
  eq(Look({ role = "HEALER" }, { mana = false }).mana:IsShown(), false, "off")
  local w = World.Raid({ 5, 5 }, { db = {} }) -- your target's gold box: the mana moves up inside it, still seen
  w.person("A2").role, w.person("A2").mana = "HEALER", 50
  w.ns.Changed(); w.tick()
  local function Bottom(r) local p = r.mana.points[1]; return p[1] .. " " .. p[2] .. " " .. p[3] end
  eq(Bottom(w.cell("A2")), "BOTTOMLEFT 0 0", "on the bottom edge")
  w.click("PTM2"); w.tick()
  ok(w.cell("A2").threatBox[1]:IsShown(), "the gold box"); ok(w.cell("A2").mana:IsShown())
  eq(Bottom(w.cell("A2")), "BOTTOMLEFT 2 2", "up and in, above the box's line")
  clean(w)
end)
feature("MEMBER-8", "low-health glow under 25%: not for the dead or offline", function()
  -- the game draws it: the glow's bar is full when 25% of their max health is at least what they have left
  local function Glows(row) return row.low:IsShown() and row.low:GetValue() >= row.low.max end
  ok(Glows(Look({ hp = 24 }))); eq(Glows(Look({ hp = 26 })), false)
  eq(Glows(Look({ hp = 0 })), false, "dead"); eq(Glows(Look({ hp = 10, offline = true })), false, "offline")
  eq(Glows(Look({ hp = 10 }, { lowHp = false })), false, "off")
end)
feature("MEMBER-9", "out of range: gray and faded; offline: the same, and it says so", function()
  local row, w = Look({})
  eq(row.rangeShade:IsShown(), false); eq(row.bar:GetAlpha(), 1)
  w.person("B2").far = true; w.tick()
  ok(row.rangeShade:IsShown()); ok(row.bar:GetAlpha() < 0.5)
  w.person("B2").far = nil; w.tick(); eq(row.rangeShade:IsShown(), false); eq(row.bar:GetAlpha(), 1)
  row = Look({ offline = true })
  ok(row.rangeShade:IsShown()); eq(row.hpText:GetText(), "offline")
end)
feature("MEMBER-10", "pets under their group, when Pets is on", function()
  local w = PetRaid("raid")
  ok(w.cell("Wolf")); ok(w.cell("Cat"))
  w.fight(); w.setPet("B1", "Owl"); ok(w.cell("Owl"), "summoned mid-fight"); w.peace()
  w.env.PTM_DB.parts.pets = false; w.ns.Changed(); w.tick(); eq(w.cell("Wolf"), nil)
  clean(w)
end)

-- =====================================================================================================
H.group("features: settings")
feature("SETTINGS-1", "first start: raid frames, the Healer preset, the group keys on ~ and Shift-~, Tab untouched", function()
  local w = World.Raid({ 5, 5 })
  ok(w.ns.raid:IsVisible()); eq(w.ns.MatchingPreset().key, "healer")
  eq(w.bindings[NEXT][1], "PTMSwitch"); eq(w.bindings[PREV][2], "RightButton")
  eq(w.bindings.TAB, nil, "normal enemy targeting is left alone")
  w.ns.ui:Show(); ok(w.button("~")); ok(w.button("SHIFT-~"))
  clean(w)
end)
feature("SETTINGS-2", "a preset sets the parts; your own mix stays yours after a reload", function()
  local w = World.Raid({ 5, 5 }); w.ns.ui:Show()
  for _, p in ipairs({ "CLEAN", "TANK", "HEALER", "FULL" }) do w.pick(p); eq(w.ns.MatchingPreset().label, p) end
  w.pick("CLEAN"); w.pick("Low health glow")
  eq(w.ns.MatchingPreset(), nil, "custom"); eq(w.ns.LowHpOn(), true); eq(w.ns.ThreatOn(), false)
  local again = World.Raid({ 5, 5 }, { db = w.env.PTM_DB })
  eq(again.ns.LowHpOn(), true); eq(again.ns.ThreatOn(), false); eq(again.ns.MatchingPreset(), nil)
  clean(w); clean(again)
end)
feature("SETTINGS-3", "Test Raid: sample groups to try the keys on; a fight ends it and the real raid is back", function()
  local w = World.New({}); w.ns.ui:Show()
  w.pick("TEST RAID: OFF")
  eq(w.ns.S.testing, true)
  w.click("PTM2"); w.press(NEXT); eq(w.group(), 2); eq(w.ns.S.picked, 2); eq(w.ns.S.pickedG, 2)
  eq(w.now(), nil, "nobody real is targeted")
  w.fight(); eq(w.ns.S.testing, false)
  w.click("PTM1"); eq(w.now(), "Me"); ok(w.cell("Me"))
  clean(w)
end)
feature("SETTINGS-4", "the settings window: same size and every tile in every mode, off ones can't be clicked", function()
  local w = World.Raid({ 5, 5 }); w.ns.ui:Show()
  local height = w.ns.ui:GetHeight()
  ok(height > 300)
  for _, mode in ipairs({ "GRID2", "BOTH", "RAID" }) do
    w.pick(mode); eq(w.ns.ui:GetHeight(), height, mode)
    for _, label in ipairs({ "HEALER", "HIDE ALL", "8", "Threat strip", "OPEN ARROW DESIGNER" }) do
      ok(w.button(label):IsVisible(), label .. " in " .. mode)
    end
    if mode == "GRID2" then
      local before = w.ns.MatchingPreset().key
      eq(w.pick("CLEAN"), false, "grayed out"); eq(w.ns.MatchingPreset().key, before)
    end
  end
  eq(w.pick("CLEAN"), true, "back in RAID it works")
  clean(w)
end)
feature("SETTINGS-5", "in combat what would move the frames is locked, and works again after", function()
  local w = World.Raid({ 5, 5 }); w.ns.ui:Show()
  w.fight()
  for _, label in ipairs({ "CLEAN", "GRID2", "MOVE", "TEST RAID: OFF", "4" }) do eq(w.pick(label), false, label) end
  w.peace()
  ok(w.pick("4")); eq(w.ns.RaidPerRow(), 4)
  clean(w)
end)
feature("SETTINGS-6", "colors from the color key, per class dispels", function()
  local w = World.Raid({ 5, 5 }, { db = { colors = { box = { 1, 0, 1 } } } })
  w.click("PTM2")
  eq(table.concat(w.cell("A2").threatBox[1].color, " "), "1 0 1 1")
  eq(w.env.PTM_DB.dispel.Curse, true); eq(w.env.PTM_DB.dispel.Magic, nil, "you're a druid")
  local db = w.env.PTM_DB
  local priest = World.New({ db = db, party = { { name = "Me", class = "PRIEST", me = true } } })
  eq(priest.env.PTM_DB.dispel.Magic, true); eq(priest.env.PTM_DB.dispel.Curse, nil)
  eq(db.dispelByClass.DRUID.Curse, true, "the druid's are kept")
  clean(w); clean(priest)
end)
feature("SETTINGS-9", "keys, PRESETS and OPTIONS per character; each keeps what it had before", function()
  local function SavedFile(db) local t = {} for k, v in pairs(db) do t[k] = v end return t end -- what a reload reads back
  local hunter = World.Raid({ 5, 5 }, { db = { up = "TAB", keysOn = false, maxHots = 5, scale = 2 } })
  eq(hunter.ns.core.KeysOn(), false, "your settings from before carry over"); eq(hunter.ns.HotsMax(), 5)
  local mine = hunter.env.PTM_CharDB
  eq(mine.up, "TAB", "saved with this character")
  hunter.env.PTM_DB.up, hunter.env.PTM_DB.keysOn, hunter.env.PTM_DB.maxHots = "`", true, 2
  hunter.event("PLAYER_LOGOUT")
  local druid = World.Raid({ 5, 5 }, { db = SavedFile(hunter.env.PTM_DB) }) -- first login since the update
  eq(druid.env.PTM_DB.up, "TAB", "keeps what it had: the hunter's new key stays on the hunter")
  eq(druid.ns.core.KeysOn(), false); eq(druid.ns.HotsMax(), 5)
  druid.env.PTM_DB.keysOn, druid.env.PTM_DB.scale = true, 1
  druid.event("PLAYER_LOGOUT")
  local back = World.Raid({ 5, 5 }, { db = SavedFile(druid.env.PTM_DB), charDb = mine })
  eq(back.env.PTM_DB.up, "`", "the hunter keeps its own"); eq(back.ns.HotsMax(), 2)
  eq(back.ns.core.Scale(), 1, "SIZE is the same on every character")
  clean(hunter); clean(druid); clean(back)
end)
feature("SETTINGS-8", "the Arrow Designer's button shows your pointer; in Test Raid, click the pointer itself to get there", function()
  local w = World.Raid({ 5, 5 }); w.ns.ui:Show()
  local designer, tile = w.names.PTMDesigner, w.button("OPEN ARROW DESIGNER")
  local preview, pointer
  for _, p in ipairs(tile.kids) do for _, k in ipairs(p.kids) do if k.pool then preview, pointer = p, k end end end
  ok(preview:IsVisible()); eq(#preview.kids, 2, "just the pointer, no group"); ok(pointer:IsVisible())
  ok(pointer.sig:find("^bracket_glow"), "the default")
  w.env.PTM_DB.targetStyle = "chevrons"; w.ns.Changed(); ok(pointer.sig:find("^chevrons"), "follows your pick")
  w.click(tile); ok(designer:IsVisible()); designer:Hide()
  local shape, mark = w.ns.styles.Shape, nil
  w.ns.styles.Shape = function(m, ...) if m.parent == w.ns.raid then mark = m end; return shape(m, ...) end
  w.ns.Show(); w.tick()
  ok(not mark.mouse, "in play the pointer takes no clicks")
  w.pick("TEST RAID: OFF"); w.tick(); ok(mark.mouse)
  w.Fire(mark, "OnMouseUp"); ok(designer:IsVisible(), "opened from the pointer")
  w.fight(); ok(not mark.mouse, "a fight: clicks go through again")
  clean(w)
end)
feature("SETTINGS-7", "the game's own frames: Hide all, Raid only, Keep", function()
  for mode, want in pairs({ both = { true, true }, party = { true, false }, keep = { false, false } }) do
    local party, raid = H.Mock("PartyFrame"), H.Mock("raid")
    local hid, faded = false, false
    rawset(party, "Hide", function() hid = true end); rawset(party, "PartyMemberFramePool", false)
    rawset(raid, "SetAlpha", function(_, a) faded = a == 0 end)
    local w = World.Raid({ 5, 5 }, { db = { blizzHide = mode }, globals = { PartyFrame = party, CompactRaidFrameManager = raid,
      CompactRaidFrameContainer = raid, CompactPartyFrame = false } })
    eq(hid, want[1], mode .. ": party"); eq(faded, want[2], mode .. ": raid")
    clean(w)
  end
end)

-- =====================================================================================================
H.group("features: safe in a fight")
feature("SAFE-1", "a whole fight with everything going on: nothing the game forbids, no errors", function()
  for _, show in ipairs({ "raid", "box", "both", "pointer" }) do
    local w = World.Raid({ 5, 4, 5 }, { db = { show = show } })
    w.env.PTM_DB.parts.pets = true; w.ns.Changed()
    w.ns.ui:Show()
    w.fight()
    for i = 1, 3 do
      w.click("PTM" .. i); w.press(NEXT); w.enemy(); w.press(PREV); w.target_("B2")
      w.setPet("A" .. i, "Pet" .. i); w.event("UNIT_HEALTH", "raid3"); w.event("UNIT_AURA", "raid7"); w.tick()
    end
    w.leave("A4"); w.join(2, { name = "New" }); w.move("C1", 1); w.press(NEXT); w.click("PTM5")
    w.ns.Changed() -- even a settings change that slips through
    w.peace(); w.press(NEXT)
    clean(w)
  end
end)
feature("SAFE-2", "health hidden by the game in combat: the bars still show it, nothing breaks", function()
  local w = World.Raid({ 5, 5 })
  w.hideHealth = true
  w.fight(); w.event("UNIT_HEALTH", "raid2"); w.click("PTM2"); w.tick()
  local row = w.cell("A2")
  ok(w.hidden[row.bar:GetValue()], "handed to the game as it is")
  eq(row.hpText:GetText(), "(hidden)", "the game prints the number"); ok(row.low:IsShown())
  clean(w)
end)
feature("SAFE-3", "a /reload in the middle of a fight: all set when it ends", function()
  local w = World.Raid({ 5, 5 }, { combat = true })
  w.peace()
  w.click("PTM3"); eq(w.now(), "A3"); w.press(NEXT); eq(w.now(), "B3"); ok(w.cell("B3"))
  clean(w)
end)

-- =====================================================================================================
H.group("features")
H.test("every feature in docs/FEATURES.md has a test, and every test is in the doc", function()
  local f = assert(io.open(H.root .. "/docs/FEATURES.md"))
  local doc, missing = {}, {}
  for id in f:read("*a"):gmatch("%*%*(%u+%-%d+)%*%*") do doc[id] = true end
  f:close()
  for id in pairs(doc) do if not tested[id] then missing[#missing + 1] = id .. " has no test" end end
  for id in pairs(tested) do if not doc[id] then missing[#missing + 1] = id .. " isn't in the doc" end end
  table.sort(missing)
  eq(table.concat(missing, ", "), "")
end)
H.group("Lab: reverse target order (in the pretend game)")
H.test("PTM1 targets the bottom member; the box rows keep their order; Tab keeps the key", function()
  local w = World.Raid({ 5, 4 }, { db = { reverseOrder = true } })
  w.ns.Changed(); w.tick()
  w.click("PTM1"); eq(w.now(), "A5", "key 1: the bottom member")
  w.click("PTM2"); eq(w.now(), "A4")
  w.press(NEXT); eq(w.now(), "B3", "key 2 in a group of 4")
  w.fight(); w.click("PTM1"); eq(w.now(), "B4", "in combat too")
  w.press(PREV); eq(w.now(), "A5")
  clean(w)
end)
H.group("Lab: show macro keybinds (in the pretend game)")
H.test("under each macro's icon: its key, no key, or not on a bar; off by default; works in combat", function()
  local w = World.Raid({ 5, 5 })
  w.ns.ui:Show()
  w.pick("CREATE ALL 5 MACROS")
  w.macros[6] = { name = "my heal", body = "/click PTM3\n/cast Renew" } -- your own macro counts
  w.bar[3], w.bar[62], w.bar[30] = 1, 2, 6 -- PTM 1 on the main bar, PTM 2 bottom left, my heal on the right bar
  w.binds.ACTIONBUTTON3, w.binds["MULTIACTIONBAR3BUTTON6"] = "SHIFT-1", "F3"
  w.binds["CLICK PTM5:LeftButton"] = "BUTTON4" -- bound straight to the button, no bar
  local win = w.ns.styles.window
  win:Show(); win.Update()
  eq(win.macroRow[1].key:GetText(), "", "off by default: nothing under the icons")
  w.env.PTM_DB.macroKeys = true
  win.Update()
  local function keys()
    local t = {}
    for i = 1, 5 do t[i] = (win.macroRow[i].key:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    return table.concat(t, ",")
  end
  eq(keys(), "S-1,no key,F3,-,M4")
  w.fight(); win.Update(); eq(keys(), "S-1,no key,F3,-,M4", "in combat too")
  w.ns.UpdateUI()
  eq((w.ns.settings.macroTiles[1].key:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), "S-1", "the squares too")
  clean(w)
end)
feature("FIX-1", "hunters' hawk timers under the player frame (on by default), back when off; never in combat", function()
  local function Fake(parent, ...)
    local f = { parent = parent, points = { { n = select("#", ...), ... } }, hooks = {} }
    function f:GetParent() return self.parent end
    function f:SetParent(p) self.parent = p end
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(...) self.points[#self.points + 1] = { n = select("#", ...), ... } end
    function f:GetNumPoints() return #self.points end
    function f:GetPoint(i) local p = self.points[i]; return unpack(p, 1, p.n) end
    function f:IsProtected() return self.protected end
    return f
  end
  local player, pet = { name = "PlayerFrame" }, { name = "PetFrame" }
  local totem = Fake("container", "TOP", "container", "BOTTOM", 0, 0)
  local happy = Fake(pet, "LEFT", pet, "RIGHT", 2, 0)
  local globals = { TotemFrame = totem, PlayerFrame = player, PetFrame = pet, PetFrameHappiness = happy }
  local druid = World.Raid({ 5, 5 }, { globals = globals })
  druid.ns.frames.ApplyGameFixes()
  eq(totem.parent, "container", "not a hunter: untouched")
  clean(druid)
  local w = World.New({ party = { { name = "Me", class = "HUNTER", me = true } }, globals = globals })
  local ns = w.ns
  local function At(f) local p = f.points[1]; return table.concat({ p[1], tostring(p[2] and p[2].name or p[2]), p[3], p[4], p[5] }, " ") end
  ns.frames.ApplyGameFixes()
  eq(totem.parent, w.env.UIParent, "a hunter: on by default, in a release too"); eq(At(totem), "TOPLEFT PlayerFrame BOTTOMLEFT 20 -10")
  w.env.PTM_DB.hawkY = -30; ns.frames.ApplyGameFixes(); eq(At(totem), "TOPLEFT PlayerFrame BOTTOMLEFT 20 -30", "offsets")
  w.env.PTM_DB.hawkFix = false; ns.frames.ApplyGameFixes()
  eq(totem.parent, "container", "off: back"); eq(At(totem), "TOP container BOTTOM 0 0")
  totem.protected = true; w.fight()
  w.env.PTM_DB.hawkFix = true; ns.frames.ApplyGameFixes()
  eq(totem.parent, "container", "a protected frame never moves in combat")
  w.peace(); eq(totem.parent, w.env.UIParent, "done when the fight ends")
  w.env.PTM_DB.moveHappiness = true; ns.frames.ApplyGameFixes()
  eq(happy.parent, pet, "same parent"); eq(At(happy), "BOTTOMLEFT PetFrame TOPLEFT 0 4")
  w.env.PTM_DB.moveHappiness = false; ns.frames.ApplyGameFixes(); eq(At(happy), "LEFT PetFrame RIGHT 2 0")
  clean(w)
end)
