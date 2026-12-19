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
    H.eq(ns.ShowRows(), c[4], "ShowRows")
    H.eq(ns.YouFirst(), false, "default: the raid's own order in every mode")
    local lab = H.Load({ show = c[1], meFirst = true })
    lab.core.IsDev = function() return true end -- Lab "Me in spot 1" (dev builds): the modes our frames draw
    H.eq(lab.YouFirst(), c[5], "YouFirst with Me in spot 1")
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
H.test("Pets switch: on only in FULL (off by default: HEALER)", function()
  local ns = H.Load(nil)
  local want = { clean = false, tank = false, healer = false, full = true }
  for _, p in ipairs(ns.DETAIL_PRESETS) do H.eq(p.parts.pets, want[p.key], p.key) end
  H.eq(H.Load({ parts = { pets = true } }).PetsOn(), true)
  H.eq(H.Load({ parts = { pets = false } }).PetsOn(), false)
end)


H.group("core: parts switches")
H.test("each part accessor reads its own switch (true only when exactly true)", function()
  local map = { threat = "ThreatOn", mana = "ManaOn", roles = "RolesOn", cc = "CcOn", dispel = "DispelOn",
    forecast = "ForecastOn", bigDef = "BigDefOn", lowHp = "LowHpOn", pets = "PetsOn" }
  for part, fn in pairs(map) do
    H.eq(H.Load({ parts = { [part] = true } })[fn](), true, fn .. " on")
    H.eq(H.Load({ parts = { [part] = false } })[fn](), false, fn .. " off")
    H.eq(H.Load({ parts = {} })[fn](), false, fn .. " missing")
  end
end)
H.test("no saved parts: the HEALER preset's switches", function()
  local ns = H.Load({}) -- (H.Load(nil) leaves PTM_DB to the mocks)
  for k, v in pairs(presetParts(ns, "healer")) do H.eq(ns.Part(k), v, k) end
end)

H.group("core: pointer style")
H.test("a pointer only in GRID2 / BOTH, in the picked mark style", function()
  H.eq(H.Load({ show = "raid" }).PointerStyle(), "off")
  H.eq(H.Load({ show = "box" }).PointerStyle(), "off")
  H.eq(H.Load({ show = "pointer" }).PointerStyle(), "box")
  H.eq(H.Load({ show = "both", pointerMark = "arrow" }).PointerStyle(), "arrow")
end)

H.group("core: client detection")
H.test("which WoW client, from the build number and project ID", function()
  H.eq(H.Load(nil).GAME, "Forever") -- build 16001
  local function Game(build, extra)
    extra = extra or {}
    extra.GetBuildInfo = function() return "x", "1", "d", build end
    return H.Load(nil, extra).GAME
  end
  H.eq(Game(110000, { WOW_PROJECT_ID = 1, WOW_PROJECT_MAINLINE = 1 }), "Retail")
  H.eq(Game(11500, { WOW_PROJECT_ID = 2, WOW_PROJECT_MAINLINE = 1, WOW_PROJECT_CLASSIC = 2 }), "Classic")
  H.eq(Game(50500, { WOW_PROJECT_ID = 19, WOW_PROJECT_MAINLINE = 1, WOW_PROJECT_CLASSIC = 2, WOW_PROJECT_MISTS_CLASSIC = 19 }), "Mists")
  H.eq(Game(99999, { WOW_PROJECT_ID = 77, WOW_PROJECT_MAINLINE = 1, WOW_PROJECT_CLASSIC = 2 }), "Unknown")
end)

H.group("core: hidden values")
H.test("Plain: false for a value the game hides; Check: a default instead of an error", function()
  local secret = {}
  local ns = H.Load(nil, { issecretvalue = function(v) return v == secret end })
  H.eq(ns.Plain(5), true); H.eq(ns.Plain(secret), false)
  H.eq(ns.Check(function() return 7 end, 0), 7)
  H.eq(ns.Check(function() error("hidden") end, 0), 0)
end)

H.group("core: saved spot")
H.test("saved as the top-right corner in screen units, placed back the same", function()
  local ns = H.Load({})
  local f = { GetEffectiveScale = function() return 2 end, GetRight = function() return 100 end, GetTop = function() return 50 end }
  local pos = ns.SavePos(f)
  H.eq(pos[1], "TOPRIGHT"); H.eq(pos[3], 200); H.eq(pos[4], 100); H.eq(pos[5], "screen")
  local at
  f.ClearAllPoints = function() end
  f.SetPoint = function(_, p, _, rp, x, y) at = { p, rp, x, y } end
  ns.PlacePos(f, pos)
  H.eq(at[1], "TOPRIGHT"); H.eq(at[2], "BOTTOMLEFT"); H.eq(at[3], 100); H.eq(at[4], 50)
end)
H.test("SIZE starts at 150%", function() H.eq(H.Load(nil).core.DEFAULTS.scale, 1.5) end)
H.test("DEFAULTS: every setting's starting value, in one table", function()
  local D = H.Load(nil).core.DEFAULTS
  local want = { up = "`", down = "SHIFT-`", keysOn = true, show = "raid", preset = "healer", scale = 1.5, width = 0,
    raidPerRow = 8, blizzHide = "both", hpStyle = "pct", maxHots = 3, timerStyle = "numbers", ccTimer = "swipe",
    look = "party", groupSide = "bottom", targetSide = "right", pointerMark = "box",
    targetStyle = "bracket_glow", hotStyle = "stripes", castStyle = "stripes", iconSet = "party", minimapAngle = 115, meFirst = false, reverseOrder = false, macroKeys = false,
    hawkFix = true, hawkX = 20, hawkY = -10, moveHappiness = false, happyX = 0, happyY = 4 }
  for k, v in pairs(want) do H.eq(D[k], v, k) end
  for k in pairs(D) do H.ok(want[k] ~= nil or k == "posFromCenter", "pinned: " .. k) end
  H.eq(D.posFromCenter[1], -134); H.eq(D.posFromCenter[2], 34)
end)
H.test("DEFAULTS: unset or junk settings read their default", function()
  local ns = H.Load(nil)
  H.eq(ns.ShowMode(), "raid"); H.eq(ns.HpTextMode(), "pct"); H.eq(ns.HotsMax(), 3); H.eq(ns.TimerStyle(), "numbers")
  H.eq(ns.RaidPerRow(), 8); H.eq(ns.BlizzHide(), "both"); H.eq(ns.Redesign(), true)
  H.eq(ns.styles.Side(), "right"); H.eq(ns.styles.GroupSide(), "below"); H.eq(ns.styles.Current().key, "bracket_glow")
  H.eq(ns.core.DefaultPreset().key, "healer")
  ns = H.Load({ show = "junk", hpStyle = 7, maxHots = "x", timerStyle = "?", raidPerRow = "y", blizzHide = 1,
    look = "?", targetSide = "up", groupSide = "left", targetStyle = "nope" })
  H.eq(ns.ShowMode(), "raid"); H.eq(ns.HpTextMode(), "pct"); H.eq(ns.HotsMax(), 3); H.eq(ns.TimerStyle(), "numbers")
  H.eq(ns.RaidPerRow(), 8); H.eq(ns.BlizzHide(), "both"); H.eq(ns.Redesign(), true)
  H.eq(ns.styles.Side(), "right"); H.eq(ns.styles.GroupSide(), "below"); H.eq(ns.styles.Current().key, "bracket_glow")
  ns = H.Load({ show = "box", look = "current", targetSide = "left", groupSide = "top", raidPerRow = 3 })
  H.eq(ns.ShowMode(), "box"); H.eq(ns.Redesign(), false); H.eq(ns.styles.Side(), "left")
  H.eq(ns.styles.GroupSide(), "above"); H.eq(ns.RaidPerRow(), 3)
  H.eq(H.Load({ look = "party" }).Redesign(), true)
  H.eq(ns.core.KeysOn(), true, "group keys on by default")
  H.eq(ns.core.IsDev(), false, "the source (and a release zip) is not a dev build")
  H.eq(ns.YouFirst(), false, "groups keep the raid's own order by default")
  H.eq(H.Load({ meFirst = true, show = "raid" }).YouFirst(), false, "Me in spot 1 is Lab only: never in a release")
  H.eq(H.Load({ keysOn = false }).core.KeysOn(), false); H.eq(H.Load({ keysOn = "x" }).core.KeysOn(), false)
end)

H.group("core: every class")
H.test("first dispel kinds per class (what each class can remove; everything if none)", function()
  local ns = H.Load(nil)
  local ALL = { Curse = true, Magic = true, Disease = true, Poison = true }
  local want = {
    DRUID = { Curse = true, Poison = true },
    PRIEST = { Magic = true, Disease = true },
    PALADIN = { Magic = true, Disease = true, Poison = true },
    SHAMAN = { Disease = true, Poison = true },
    MAGE = { Curse = true },
    WARLOCK = { Magic = true },
    WARRIOR = ALL, ROGUE = ALL, HUNTER = ALL,
  }
  for class, kinds in pairs(want) do
    local t = ns.ClassStartDispels(class, ns.DISPEL_ORDER)
    for _, k in ipairs(ns.DISPEL_ORDER) do H.eq(t[k], kinds[k], class .. " " .. k) end
  end
end)

H.group("core: per character settings")
H.test("CharSetup: per-character keys go to the character's table; the rest stays in PTM_DB", function()
  local ns = H.Load({})
  local db, char = { up = "F", parts = { hots = true }, scale = 2 }, {}
  ns.core.CharSetup(db, char)
  H.eq(char.up, "F", "the account's settings so far"); H.eq(db.up, "F"); H.eq(rawget(db, "up"), nil, "not in PTM_DB any more")
  H.eq(db.parts, char.parts); H.ok(db.parts ~= rawget(db, "newChar").parts, "a copy, not shared")
  db.keysOn = false; H.eq(char.keysOn, false); H.eq(rawget(db, "keysOn"), nil)
  db.scale = 3; H.eq(rawget(db, "scale"), 3, "account-wide"); H.eq(char.scale, nil)
  ns.core.CharSetup(db, {}); H.eq(db.up, "F", "a second call changes nothing")
  ns.core.CharSave(db, char); H.eq(rawget(db, "newChar").keysOn, false, "at logout: what a new character gets")
  for k in pairs(ns.core.CHAR_KEYS) do H.ok(ns.core.DEFAULTS[k] ~= nil or k == "parts", k .. " is a setting") end
end)

H.group("core: Lab look")
H.test("TARGET ARROW: party POINTER + member BOX by default; the old look when picked", function()
  H.eq(H.Load(nil).Redesign(), true, "default: party POINTER, member BOX")
  H.eq(H.Load({}).Redesign(), true)
  H.eq(H.Load({ look = "current" }).Redesign(), false, "party BOX, member POINTER")
  H.eq(H.Load({ look = "banana" }).Redesign(), true)
end)

H.group("core: performance timing")
H.test("Timed passes results through and keeps count / max / last per job", function()
  local clock = 0
  local ns = H.Load(nil, { debugprofilestop = function() return clock end })
  local function Job(ms, v) clock = clock + ms; return v, v * 2 end
  local a, b = ns.Timed("job", Job, 5, 7)
  H.eq(a, 7); H.eq(b, 14)
  ns.Timed("job", Job, 1, 1)
  local p = ns.perf.job
  H.eq(p.n, 2); H.eq(p.max, 5); H.eq(p.last, 1); H.eq(p.total, 6)
end)

H.group("core: colors")
H.test("Disease is light orange; the box is gold; one pointer color slot shared by key and Designer", function()
  local ns = H.Load({})
  local d = ns.COLOR_SLOTS.disease
  H.eq(d[1], 1); H.ok(d[2] > 0.5 and d[2] < 0.8 and d[3] < d[2], "light orange")
  H.eq(ns.COLOR_SLOTS.box, ns.BOX_COLOR); H.eq(ns.BOX_COLOR[1], 1); H.eq(ns.BOX_COLOR[2], 0.82)
  H.eq(ns.COLOR_SLOTS.target, ns.TARGET_COLOR)
  local ns2 = H.Load({ colors = { target = { 0.1, 0.2, 0.3 } } })
  ns2.ApplyColors()
  H.eq(ns2.TARGET_COLOR[1], 0.1, "a picked pointer color reaches the one table everything draws with")
end)
