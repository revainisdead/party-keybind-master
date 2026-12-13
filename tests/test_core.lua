-- Settings accessors and presets (Core): what each saved value means
local H = require("harness")
local function presetParts(ns, key)
  for _, p in ipairs(ns.DETAIL_PRESETS) do if p.key == key then
    local t = {}; for k, v in pairs(p.parts) do t[k] = v end; return t
  end end
end

H.group("core: defaults")
H.test("no saved settings: raid frames shown, healer parts, sensible modes", function()
  local ns = H.Load(nil)
  H.eq(ns.ShowBox(), false); H.eq(ns.RaidOn(), true); H.eq(ns.ShowRows(), true); H.eq(ns.ShowMode(), "raid")
  H.eq(H.Load({ show = "banana" }).ShowMode(), "raid")
  H.eq(ns.HotsMode(), "mine"); H.eq(ns.HotsMax(), 3); H.eq(ns.HpTextMode(), "pct")
  H.eq(ns.TimerStyle(), "numbers"); H.eq(ns.CcTimerStyle(), "swipe")
  H.eq(ns.MarkStyle(), "box"); H.eq(ns.styles.Side(), "right"); H.eq(ns.BlizzHide(), "both")
  H.eq(ns.RaidPerRow(), 8); H.eq(ns.GridMode(), false); H.eq(ns.Extra(), 0)
end)

H.group("core: show modes")
for _, c in ipairs({
  { "box", true, false, true, true }, { "raid", false, true, true, true },
  { "pointer", false, false, false, false }, { "both", true, false, true, false },
}) do
  H.test("show=" .. c[1], function()
    local ns = H.Load({ show = c[1] })
    H.eq(ns.ShowBox(), c[2], "ShowBox"); H.eq(ns.RaidOn(), c[3], "RaidOn")
    H.eq(ns.ShowRows(), c[4], "ShowRows"); H.eq(ns.YouFirst(), c[5], "YouFirst")
  end)
end

H.group("core: clamps")
H.test("max HoTs is 1..5", function()
  H.eq(H.Load({ maxHots = 0 }).HotsMax(), 1)
  H.eq(H.Load({ maxHots = 9 }).HotsMax(), 5)
  H.eq(H.Load({ maxHots = "4" }).HotsMax(), 4)
end)
H.test("groups per row is a whole number 1..8", function()
  H.eq(H.Load({ raidPerRow = 0 }).RaidPerRow(), 1)
  H.eq(H.Load({ raidPerRow = 12 }).RaidPerRow(), 8)
  H.eq(H.Load({ raidPerRow = 3.7 }).RaidPerRow(), 3)
end)
H.test("unknown values fall back to the defaults", function()
  local ns = H.Load({ targetSide = "up", blizzHide = "maybe", pointerMark = "star", timerStyle = "x", ccTimer = "x" })
  H.eq(ns.styles.Side(), "right"); H.eq(ns.BlizzHide(), "both"); H.eq(ns.MarkStyle(), "box")
  H.eq(ns.TimerStyle(), "numbers"); H.eq(ns.CcTimerStyle(), "swipe")
end)

H.group("core: sizes")
H.test("cell size: normal, wider, GRID, taller with crowd control", function()
  local ns = H.Load({ parts = { cc = false } })
  H.eq(ns.CellW(), ns.MINI_W - 4); H.eq(ns.CellH(), 20)
  H.eq(H.Load({ width = 60, parts = { cc = false } }).CellW(), ns.MINI_W - 4 + 60)
  H.eq(H.Load({ parts = { cc = true } }).CellH(), 24)
  local g = H.Load({ width = "grid", parts = { cc = true } })
  H.eq(g.GridMode(), true); H.eq(g.CellW(), 56); H.eq(g.CellH(), 36); H.eq(g.Extra(), 0)
end)

H.group("core: presets")
for _, key in ipairs({ "clean", "tank", "healer", "full" }) do
  H.test(key .. " parts match the " .. key .. " preset", function()
    local ns0 = H.Load(nil)
    local ns = H.Load({ parts = presetParts(ns0, key) })
    H.eq((ns.MatchingPreset() or {}).key, key)
  end)
end
H.test("flipping one switch = custom (no preset)", function()
  local ns0 = H.Load(nil)
  local parts = presetParts(ns0, "healer"); parts.mana = false
  H.eq(H.Load({ parts = parts }).MatchingPreset(), nil)
end)
H.test("whose HoTs doesn't matter while HoTs are off", function()
  local ns0 = H.Load(nil)
  local parts = presetParts(ns0, "tank"); parts.hotsFrom = "all"
  H.eq((H.Load({ parts = parts }).MatchingPreset() or {}).key, "tank")
end)
H.test("HoTs mode and health text follow the switches", function()
  H.eq(H.Load({ parts = { hots = false, hotsFrom = "all" } }).HotsMode(), "off")
  H.eq(H.Load({ parts = { hots = true, hotsFrom = "all" } }).HotsMode(), "all")
  H.eq(H.Load({ parts = { hpText = false }, hpStyle = "num" }).HpTextMode(), "off")
  H.eq(H.Load({ parts = { hpText = true }, hpStyle = "num" }).HpTextMode(), "num")
  H.eq(H.Load({ parts = { hpText = true } }).HpTextMode(), "pct")
end)
H.test("presets only use known parts, every part in every preset", function()
  local ns = H.Load(nil)
  for _, p in ipairs(ns.DETAIL_PRESETS) do
    for _, k in ipairs(ns.DETAIL_PARTS) do H.ok(p.parts[k] ~= nil, p.key .. " sets " .. k) end
  end
end)

H.group("core: colors")
H.test("threat % -> color steps at 50 / 75 / 100", function()
  local ns = H.Load(nil)
  H.eq(ns.ThreatPctColor(10), ns.THREAT.low); H.eq(ns.ThreatPctColor(50), ns.THREAT.yellow)
  H.eq(ns.ThreatPctColor(80), ns.THREAT.orange); H.eq(ns.ThreatPctColor(100), ns.THREAT.red)
end)
H.test("a color key change edits the shared color in place, and back", function()
  local db = { colors = { poison = { 1, 0, 1 } } }
  local ns = H.Load(db)
  local poison = ns.DISPEL.Poison
  ns.ApplyColors()
  H.eq(poison[1], 1); H.eq(poison[2], 0); H.eq(poison[3], 1)
  db.colors = {}
  ns.ApplyColors()
  H.eq(poison[1], 0.1); H.eq(poison[2], 0.6)
  H.ok(ns.DISPEL.Poison == poison, "same table: everything drawing with it updates")
end)
H.test("class dispels: druid cures curse + poison", function()
  local ns = H.Load(nil)
  H.eq(ns.CLASS_DISPELS.DRUID.Curse, true); H.eq(ns.CLASS_DISPELS.DRUID.Poison, true)
  H.eq(ns.CLASS_DISPELS.DRUID.Disease, nil); H.eq(#ns.DISPEL_ORDER, 4)
end)

H.group("core: pets")
H.test("a member's pet unit", function()
  local ns = H.Load(nil)
  H.eq(ns.PetUnit("player"), "pet"); H.eq(ns.PetUnit("party3"), "partypet3")
  H.eq(ns.PetUnit("raid17"), "raidpet17"); H.eq(ns.PetUnit("target"), nil); H.eq(ns.PetUnit(nil), nil)
end)
H.test("Pets switch: on in HEALER and FULL, off in CLEAN and TANK", function()
  local ns = H.Load(nil)
  local want = { clean = false, tank = false, healer = true, full = true }
  for _, p in ipairs(ns.DETAIL_PRESETS) do H.eq(p.parts.pets, want[p.key], p.key) end
  H.eq(H.Load({ parts = { pets = true } }).PetsOn(), true)
  H.eq(H.Load({ parts = { pets = false } }).PetsOn(), false)
end)

H.group("core: tank cooldowns")
H.test("Tank CDs option: tanks by default, off / all when set, junk falls back", function()
  H.eq(H.Load(nil).TankCdMode(), "tanks")
  H.eq(H.Load({ tankCd = "off" }).TankCdMode(), "off")
  H.eq(H.Load({ tankCd = "all" }).TankCdMode(), "all")
  H.eq(H.Load({ tankCd = "banana" }).TankCdMode(), "tanks")
end)
