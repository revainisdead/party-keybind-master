-- Raid layout math and the Designer's style list
local H = require("harness")

H.group("layout: raid groups")
local function pos(db, n, g, i)
  local ns = H.Load(db)
  ns.S.raidN = n
  local x, y = ns.RaidCellPos(g, i)
  return x, y, ns
end
H.test("one row of 8: groups in use pushed to the right edge, in order", function()
  local db = { raidPerRow = 8, parts = { cc = false } }
  local x1, _, ns = pos(db, 3, 1, 1)
  local x2 = pos(db, 3, 2, 1)
  local x3 = pos(db, 3, 3, 1)
  local step = x2 - x1
  H.ok(step > ns.CellW(), "group 2 right of group 1, with a gap")
  H.eq(x3 - x2, step, "group 3 right of group 2")
  H.eq(x3, 4 + 7 * step, "the last group in use holds the top-right spot")
end)
H.test("RAID pets: under the group's 5th slot, packed down; groups in the next row make room", function()
  local db = { raidPerRow = 4, parts = { pets = true } }
  local ns = H.Load(db)
  ns.S.raidN = 8
  local x1, y1 = ns.RaidCellPos(1, 1)
  local _, y5 = ns.RaidCellPos(1, 5)
  local px, py = ns.RaidPetPos(1, 1)
  local _, py2 = ns.RaidPetPos(1, 2)
  H.ok(py < y5 - ns.CellH(), "first pet below member 5")
  H.ok(py2 < py, "second pet under the first")
  H.ok(px >= x1, "pets sit inside the group's column")
  local _, below = ns.RaidCellPos(5, 1) -- group 5: next row
  local _, lastPet = ns.RaidPetPos(1, 5)
  H.ok(below < lastPet, "the next row of groups starts under the pets")
  local off = H.Load({ raidPerRow = 4, parts = { pets = false } })
  off.S.raidN = 8
  local _, belowOff = off.RaidCellPos(5, 1)
  H.ok(belowOff > below, "pets off: no room kept")
  H.eq(select(2, off.RaidCellPos(1, 1)), y1)
end)
H.test("a new group takes the corner, the others shift left", function()
  local db = { raidPerRow = 8, parts = { cc = false } }
  local before = pos(db, 2, 1, 1)
  local after = pos(db, 3, 1, 1)
  H.ok(after < before, "group 1 moved left")
end)
H.test("1 per row stacks groups, members top to bottom", function()
  local db = { raidPerRow = 1, parts = { cc = false } }
  local x1, y1 = pos(db, 2, 1, 1)
  local x2, y2 = pos(db, 2, 2, 1)
  H.eq(x1, x2, "same column")
  H.ok(y2 < y1, "group 2 below group 1")
  local _, m1 = pos(db, 2, 1, 1)
  local _, m2 = pos(db, 2, 1, 2)
  H.eq(m1 - m2, 21, "next member one cell + 1px down")
end)

H.group("layout: target marker styles")
H.test("Bracket (glow) is the default; unknown style falls back to it", function()
  H.eq(H.Load(nil).styles.Current().key, "bracket_glow")
  H.eq(H.Load({ targetStyle = "nope" }).styles.Current().key, "bracket_glow")
  H.eq(H.Load({ targetStyle = "chevrons" }).styles.Current().key, "chevrons")
end)
H.test("only (glow pulse) styles move; plain and (glow) are still", function()
  local ns = H.Load(nil)
  for _, st in ipairs(ns.styles.list) do
    H.eq(st.pulses and true or false, st.key:match("_pulse$") ~= nil, st.key)
  end
end)
H.test("every side style: (glow) and (glow pulse) right under it; around-styles none; orange arrow there", function()
  local ns = H.Load(nil)
  local list, keys = ns.styles.list, {}
  for i, st in ipairs(list) do
    H.ok(not keys[st.key], "unique key " .. st.key); keys[st.key] = true
    H.ok(type(st.build) == "function" and st.name, st.key .. " has a name and build")
    if not st.glowOf and st.place ~= "around" then
      H.eq(list[i + 1] and list[i + 1].key, st.key .. "_glow", st.key .. " glow twin")
      H.eq(list[i + 2] and list[i + 2].key, st.key .. "_pulse", st.key .. " pulse twin")
    end
  end
  H.eq(keys.brackets_glow, nil); H.eq(keys.glow, nil, "no Glow halo style")
  H.ok(keys.goldarrow and keys.goldarrow_glow and keys.goldarrow_pulse, "orange arrow + twins")
  H.ok(keys.bracket and keys.bracket_glow and keys.bracket_pulse, "bracket + twins")
end)
H.test("size and width sliders: saved values -> stops", function()
  H.eq(H.Load({ scale = 1 }).SizeIndex(), 2)
  H.eq(H.Load({ scale = 2 }).SizeIndex(), 5)
  H.eq(H.Load({}).SizeIndex(), 4, "no saved size: 150%")
  H.eq(H.Load({ width = "grid" }).WidthIndex(), 1)
  H.eq(H.Load({ width = 120 }).WidthIndex(), 6)
end)

H.group("layout: heal forecast styles")
H.test("HoTs default to solid, casts to stripes; picks and junk", function()
  local ns = H.Load(nil)
  H.eq(ns.styles.Heal("hot").key, "solid"); H.eq(ns.styles.Heal("cast").key, "stripes")
  ns = H.Load({ hotStyle = "diamonds", castStyle = "stripes" })
  H.eq(ns.styles.Heal("hot").key, "diamonds"); H.eq(ns.styles.Heal("cast").key, "stripes")
  H.eq(H.Load({ hotStyle = "banana" }).styles.Heal("hot").key, "solid")
end)
H.test("built-in heal styles: at least two, unique keys, each with a texture", function()
  local ns = H.Load(nil)
  H.ok(#ns.styles.heals >= 2)
  local seen = {}
  for _, st in ipairs(ns.styles.heals) do H.ok(not seen[st.key], st.key); seen[st.key] = true; H.ok(st.file, st.key) end
  ns.styles.RegisterHeal({ key = "solid", name = "dup", file = "x" })
  H.eq(#ns.styles.heals, 3, "a duplicate key is ignored")
end)

H.group("layout: default spot")
H.test("frames start left of and above the screen's center (top-right corner, screen units)", function()
  local UIP = { GetEffectiveScale = function() return 1 end, GetWidth = function() return 1365 end,
    GetHeight = function() return 768 end }
  local ns = H.Load(nil, { UIParent = UIP })
  local p = ns.DefaultPos()
  H.eq(p[1], "TOPRIGHT"); H.eq(p[5], "screen")
  H.eq(p[3], 1365 / 2 - 134); H.eq(p[4], 768 / 2 + 34)
end)

H.group("layout: style registry")
H.test("a style needs a key and a build; duplicates are ignored", function()
  local ns = H.Load(nil)
  local n = #ns.styles.list
  ns.styles.Register({ key = "nobuild" }); ns.styles.Register({ build = function() end })
  ns.styles.Register({ key = "arrow", build = function() end })
  H.eq(#ns.styles.list, n)
  ns.styles.Register({ key = "new", build = function() end })
  H.eq(#ns.styles.list, n + 1)
end)
H.test("the Designer lists styles A to Z, each twin right under its original", function()
  local ns = H.Load(nil)
  local last
  for _, st in ipairs(ns.styles.list) do
    if st.glowOf then
      H.eq(st.glowOf, last.key, st.key)
    else
      if last then H.ok(last.name < st.name, st.name) end
      last = st
    end
  end
end)
H.test("Side bar is just the bar; (glow) and (glow pulse) add its fade on the glow layer", function()
  local ns = H.Load(nil)
  local byKey = {}; for _, st in ipairs(ns.styles.list) do byKey[st.key] = st end
  local function Draw(st)
    local calls, glowing = {}, {}
    local d = { H = 20, color = { 1, 1, 1 }, DARK = { 0, 0, 0 } }
    for _, m in ipairs({ "Size", "Rect", "Fade", "At", "Tri" }) do
      d[m] = function(self) calls[m] = (calls[m] or 0) + 1; if self.glowing then glowing[m] = true end end
    end
    st.build(d)
    return calls, glowing
  end
  H.eq(Draw(byKey.bar).Fade, nil, "plain bar: no fade")
  local c, g = Draw(byKey.bar_glow)
  H.eq(c.Fade, 1); H.ok(g.Fade, "the fade is on the glow layer"); H.ok(not g.Rect, "the bar is not")
  H.eq(Draw(byKey.bar_pulse).Fade, 1)
  -- Bracket's glow stays inside the bracket, as long as what it marks (not the big default oval)
  local fades = {}
  local d = { H = 20, span = 200, color = { 1, 1, 1 }, DARK = { 0, 0, 0 } }
  for _, m in ipairs({ "Size", "Rect", "At", "Tri" }) do
    d[m] = function(self) H.ok(not self.glowing, "only a fade on the glow layer: " .. m) end
  end
  d.Fade = function(self, x, y, w, h) H.ok(self.glowing); fades[#fades + 1] = { w, h } end
  byKey.bracket_glow.build(d)
  H.eq(#fades, 1); H.ok(fades[1][1] <= 10, "no wider than the bracket's arms"); H.ok(fades[1][2] <= 200)
end)
H.test("TARGET ARROW side: pointer under the group by default, over it on TOP", function()
  H.eq(H.Load(nil).styles.GroupSide(), "below")
  H.eq(H.Load({ groupSide = "top" }).styles.GroupSide(), "above")
  H.eq(H.Load({ groupSide = "bottom" }).styles.GroupSide(), "below")
end)
H.test("heal styles paint: tiling texture for patterns, plain for solid, tinted in the part's color", function()
  local ns = H.Load(nil)
  local function Paint(key)
    local got = {}
    local tex = { SetTexture = function(_, f, h) got.file, got.wrap = f, h end,
      SetHorizTile = function(_, v) got.tile = v end, SetVertTile = function() end,
      SetVertexColor = function(_, r, g, b, a) got.c = { r, g, b, a } end }
    local st; for _, s in ipairs(ns.styles.heals) do if s.key == key then st = s end end
    ns.styles.PaintHeal(tex, "hot", { 0.1, 0.2, 0.3 }, st)
    return got
  end
  local solid, stripes = Paint("solid"), Paint("stripes")
  H.eq(solid.tile, false); H.eq(solid.wrap, nil); H.eq(solid.c[3], 0.3)
  H.eq(stripes.tile, true); H.eq(stripes.wrap, "REPEAT"); H.ok(stripes.file:find("stripes"))
end)

H.group("layout: TEST sample data")
H.test("groups 1-4 full, every sample pet sits on a member, group 1 has a pet", function()
  local _, env = H.Load(nil)
  local T = env.PTM_TestGroups
  for g = 1, 4 do H.eq(#T[g], 5, "group " .. g) end
  for g, pets in pairs(T.pets) do
    for i, p in pairs(pets) do H.ok(T[g][i], ("pet %s on group %d spot %d"):format(p[1], g, i)) end
  end
  H.ok(T.pets[1] and next(T.pets[1]), "group 1 (where TEST starts) has a pet")
end)

H.group("layout: out of range (40 yd)")
local function RangeLoad(t)
  local g = {
    UnitIsUnit = function(u, o) return u == o end,
    UnitInRange = t.uir,
    C_Spell = { IsSpellInRange = t.spell or function() return nil end },
    UnitIsVisible = t.vis or function() return true end,
  }
  if t.class then g.UnitClass = function() return t.class, t.class end end
  if t.secret then g.issecretvalue = function(v) return v == t.secret end end
  return H.Load({}, g).frames.InRange
end
H.test("you are always in range; no unit counts as in range", function()
  local InRange = RangeLoad({ uir = function() return false, true end })
  H.eq(InRange("player"), true)
  H.eq(InRange(nil), true)
end)
H.test("the game's raid range check decides when it could check", function()
  H.eq(RangeLoad({ uir = function() return false, true end })("raid3"), false)
  H.eq(RangeLoad({ uir = function() return true, true end })("raid3"), true)
end)
H.test("can't check (pets, not grouped): your main heal's range, then visible", function()
  local no = function() return false, false end
  H.eq(RangeLoad({ uir = no, spell = function() return false end })("raidpet2"), false)
  H.eq(RangeLoad({ uir = no, spell = function() return true end })("raidpet2"), true)
  -- a class without a heal: visible = in range
  H.eq(RangeLoad({ uir = no, class = "WARRIOR", vis = function() return false end })("raidpet2"), false)
  H.eq(RangeLoad({ uir = no, class = "WARRIOR", vis = function() return true end })("raidpet2"), true)
end)
H.test("a hidden answer (combat) is passed on untouched, for the game to draw", function()
  local SECRET = {}
  H.eq(RangeLoad({ uir = function() return SECRET, true end, secret = SECRET })("raid3"), SECRET)
end)
H.test("TEST RAID: sample members out of range in groups 1 and 3, and one pet", function()
  local _, env = H.Load(nil)
  local T = env.PTM_TestGroups
  local function far(g) for _, m in ipairs(T[g]) do if m[10] then return true end end return false end
  H.ok(far(1), "group 1"); H.ok(far(3), "group 3")
  H.ok(T.pets[3][4][3], "a pet")
end)

H.group("layout: selected group follows your target")
H.test("FindMember: the group and party number of a unit, or nil", function()
  local ns = H.Load(nil)
  local grid = { [1] = { "raid5", "raid1", "raid2" }, [3] = { "raid9", "raid7" } }
  local function At(g, i) return grid[g] and grid[g][i] end
  local function Is(want) return function(u) return u == want end end
  local g, i = ns.frames.FindMember(At, Is("raid7"))
  H.eq(g, 3); H.eq(i, 2)
  g, i = ns.frames.FindMember(At, Is("raid5"))
  H.eq(g, 1); H.eq(i, 1)
  H.eq(ns.frames.FindMember(At, Is("raid30")), nil, "not in the raid (or not a member): nothing changes")
end)

H.group("layout: what fits")
H.test("GROUPS PER ROW: at most what fits on the screen at this size", function()
  local Fit = H.Load(nil).frames.FitPerRow
  H.eq(Fit(8, 100, 1, 1000), 8, "room for all")
  H.eq(Fit(8, 100, 2, 1000), 4, "twice the size: four")
  H.eq(Fit(3, 100, 2, 1000), 3, "your own pick when it fits")
  H.eq(Fit(8, 100, 2, 50), 1, "never less than one")
  H.eq(Fit(8, 100, 1, 0), 8, "screen size unknown: no limit")
end)
H.test("on a narrow screen group 5 wraps to the next row", function()
  local UI = H.Mock("UIParent")
  rawset(UI, "GetWidth", function() return 500 end)
  local ns = H.Load({ raidPerRow = 8, scale = 1 }, { UIParent = UI })
  ns.S.raidN = 8
  ns.LayoutRaid()
  local per = ns.frames.PerRow()
  H.ok(per < 8, "fewer per row")
  local _, y1 = ns.RaidCellPos(1, 1)
  local _, y2 = ns.RaidCellPos(per + 1, 1)
  H.ok(y2 < y1, "the first group that doesn't fit is a row down")
end)
H.test("settings window: shrinks only when the screen is too short", function()
  local Fit = H.Load(nil).settings.FitScale
  H.eq(Fit(700, 1000), 1); H.eq(Fit(1000, 520), 0.5); H.eq(Fit(700, 0), 1)
end)
H.test("a broken saved size never hides the frames", function()
  H.eq(H.Load({ scale = "x" }).core.Scale(), 1.5); H.eq(H.Load({ scale = 0 }).core.Scale(), 0.5)
  H.eq(H.Load({ scale = 2 }).core.Scale(), 2)
end)
H.test("settings sections: which are grayed out in each WHAT YOU SEE mode", function()
  local KEYS = { "detail", "timing", "dispel", "box", "designer", "target", "blizz", "raid", "pointer",
    "test", "show", "keys", "intro" }
  local function Off(db)
    local ns = H.Load(db)
    local t = {}
    for _, k in ipairs(KEYS) do
      local why, note = ns.settings.WhyOff(k)
      if why then H.eq(type(note), "string", k .. " note"); t[#t + 1] = k end
    end
    return table.concat(t, " ")
  end
  H.eq(Off({ show = "raid", look = "party" }), "pointer")
  H.eq(Off({ show = "raid", look = "current" }), "pointer", "GRID2 MARKER is for Grid2 only")
  H.eq(Off({ show = "box", look = "party" }), "raid pointer")
  H.eq(Off({ show = "box", look = "current" }), "raid pointer")
  H.eq(Off({ show = "both" }), "raid")
  H.eq(Off({ show = "pointer" }), "detail timing dispel box designer target blizz raid")
end)
H.test("target macros: account slots first, then the character's, or no room", function()
  local Slots = H.Load(nil).settings.MacroSlots
  H.eq(table.concat(Slots(5, 10, 10), ","), "account,account,account,account,account")
  H.eq(table.concat(Slots(5, 2, 10), ","), "account,account,character,character,character")
  H.eq(table.concat(Slots(2, 0, 2), ","), "character,character")
  H.eq(Slots(5, 2, 2), nil)
end)

H.group("layout: macro keybinds (Lab)")
H.test("action bar slots answer to their buttons' keys; keys print short", function()
  local ns = H.Load({})
  local B, K = ns.settings.SlotBinding, ns.settings.ShortKey
  H.eq(B(1), "ACTIONBUTTON1"); H.eq(B(12), "ACTIONBUTTON12")
  H.eq(B(13), nil, "main bar page 2: no key of its own"); H.eq(B(24), nil)
  H.eq(B(25), "MULTIACTIONBAR3BUTTON1"); H.eq(B(48), "MULTIACTIONBAR4BUTTON12")
  H.eq(B(49), "MULTIACTIONBAR2BUTTON1"); H.eq(B(61), "MULTIACTIONBAR1BUTTON1"); H.eq(B(72), "MULTIACTIONBAR1BUTTON12")
  H.eq(B(73), "ACTIONBUTTON1", "form bars swap into the main bar"); H.eq(B(98), "ACTIONBUTTON2"); H.eq(B(120), "ACTIONBUTTON12")
  H.eq(B(121), nil); H.eq(B(145), "MULTIACTIONBAR5BUTTON1"); H.eq(B(180), "MULTIACTIONBAR7BUTTON12")
  H.eq(K("SHIFT-1"), "S-1"); H.eq(K("CTRL-ALT-F"), "C-A-F"); H.eq(K("BUTTON4"), "M4"); H.eq(K("NUMPAD2"), "N2")
  H.eq(K("MOUSEWHEELUP"), "WU"); H.eq(K("`"), "~"); H.eq(K("f1"), "F1")
end)

H.group("layout: macro icon sets")
H.test("built-in sets: unique keys, three icons each; macro 1 / 2-5 / pets get theirs", function()
  local ns = H.Load({})
  H.ok(#ns.styles.iconSets >= 2)
  local seen = {}
  for _, set in ipairs(ns.styles.iconSets) do
    H.ok(not seen[set.key], set.key); seen[set.key] = true
    H.ok(set.first and set.rest and set.pets, set.key)
  end
  local party = ns.styles.Icons()
  H.eq(party.key, "party", "the default")
  H.eq(ns.styles.MacroIcon(1), 4622457); H.eq(ns.styles.MacroIcon(2), 1394952); H.eq(ns.styles.MacroIcon(5), 1394952)
  H.eq(ns.styles.MacroIcon(6), "Ability_Hunter_MendPet"); H.eq(ns.styles.MacroIcon(10), "Ability_Hunter_MendPet")
  H.eq(ns.styles.IconTexture(4622457), 4622457, "a file id stays a file id")
  H.eq(ns.styles.IconTexture("Spell_Holy_Renew"), "Interface\\Icons\\Spell_Holy_Renew", "a name gets its folder")
end)
H.test("macro icon sets: a saved pick, an unknown pick, duplicates and broken sets", function()
  local ns = H.Load({ iconSet = "holy" })
  H.eq(ns.styles.Icons().key, "holy")
  H.eq(H.Load({ iconSet = "gone" }).styles.Icons().key, "party", "an unknown set: the default")
  local n = #ns.styles.iconSets
  ns.styles.RegisterIcons({ key = "holy", name = "dup", first = 1, rest = 2, pets = 3 })
  ns.styles.RegisterIcons({ key = "half", name = "missing pets", first = 1, rest = 2 })
  H.eq(#ns.styles.iconSets, n, "neither is added")
end)

H.group("layout: members")
H.test("solo, your pet is not out of range", function()
  local g = { UnitIsUnit = function() return false end, UnitInRange = function() return false, true end,
    C_Spell = { IsSpellInRange = function() return nil end }, UnitIsVisible = function() return true end }
  g.IsInGroup = function() return false end
  H.eq(H.Load({}, g).frames.InRange("pet"), true)
  g.IsInGroup = function() return true end
  H.eq(H.Load({}, g).frames.InRange("pet"), false, "in a group the game's answer counts")
end)
H.test("offline members, not pets, samples or hidden answers", function()
  local SECRET = {}
  local on = { raid1 = true, raid2 = false, raid3 = SECRET }
  local Off = H.Load({}, { UnitIsConnected = function(u) return on[u] end,
    issecretvalue = function(v) return v == SECRET end }).frames.Offline
  H.eq(Off("raid1"), false); H.eq(Off("raid2"), true); H.eq(Off("raid3"), false)
  H.eq(Off("raid2", {}), false, "TEST sample"); H.eq(Off("raid2", nil, true), false, "pet"); H.eq(Off(nil), false)
end)
H.test("the pointer builds new pictures only when the length it follows changes", function()
  local ns = H.Load(nil)
  local ring = ns.styles.NewMarker(H.Mock("parent"))
  local w, h = 100, 50
  local t = H.Mock("group")
  rawset(t, "GetWidth", function() return w end); rawset(t, "GetHeight", function() return h end)
  local function Shape() ns.styles.Shape(ring, ns.styles.Current(), 20, { 0, 1, 0 }, "above", t); return ring.pool end
  local first = Shape()
  h = 80; H.eq(Shape(), first, "a pet joined: only the height changed")
  w = 120; H.ok(Shape() ~= first, "width changed")
end)

H.group("auras: threat")
H.test("a hidden threat answer is never compared", function()
  local SECRET = {}
  local pct, tank = 60, false
  local ns = H.Load({}, { UnitExists = function() return true end, UnitCanAttack = function() return true end,
    issecretvalue = function(v) return v == SECRET end, UnitThreatSituation = function() return nil end,
    UnitDetailedThreatSituation = function() return tank, nil, pct end, C_CurveUtil = false })
  H.eq(ns.ThreatColor("raid1"), ns.THREAT.yellow)
  tank = true; H.eq(ns.ThreatColor("raid1"), ns.THREAT.red)
  tank, pct = SECRET, SECRET; H.eq(ns.ThreatColor("raid1"), nil)
end)

H.group("layout: Designer preview")
H.test("a clean group of 5: names and class colors, your target's mark, nothing else", function()
  local w = require("world").Raid({ 5 })
  w.env.PTM_DB.parts = w.ns.DETAIL_PRESETS[4].parts -- FULL: everything on
  local p = w.ns.styles.NewPreview(w.env.UIParent, 300)
  p.Draw()
  for i, row in ipairs(p.rows) do
    H.ok(row.name:IsShown() and row.name:GetText() ~= ""); H.eq(row.bar:GetValue(), 100)
    for _, part in ipairs({ "threat", "dispel", "hpText", "low", "cc", "mana", "roleIcon", "forecast", "castShade", "hotShade" }) do
      H.eq(row[part]:IsShown(), false, part)
    end
    H.eq(row.dispelBox[1]:IsShown(), false); H.eq(row.hots[1]:IsShown(), false)
    H.eq(row.threatBox[1]:IsShown(), i == 2, "gold box on your target")
  end
  H.ok(p.pointer:IsShown()); H.eq(w.errors(), "")
end)
