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
H.test("Arrow is built in and the default; unknown style falls back", function()
  H.eq(H.Load(nil).styles.Current().key, "arrow")
  H.eq(H.Load({ targetStyle = "nope" }).styles.Current().key, "arrow")
  H.eq(H.Load({ targetStyle = "chevrons" }).styles.Current().key, "chevrons")
end)
H.test("every side style has a (glow) twin right under it; around-styles don't", function()
  local ns = H.Load(nil)
  local list, keys = ns.styles.list, {}
  for i, st in ipairs(list) do
    H.ok(not keys[st.key], "unique key " .. st.key); keys[st.key] = true
    H.ok(type(st.build) == "function" and st.name, st.key .. " has a name and build")
    if st.place ~= "around" and not st.glowOf then
      H.eq(list[i + 1] and list[i + 1].key, st.key .. "_glow", st.key .. " twin")
    end
  end
  H.eq(keys.brackets_glow, nil); H.eq(keys.glow_glow, nil)
end)
H.test("size and width sliders: saved values -> stops", function()
  H.eq(H.Load({ scale = 1 }).SizeIndex(), 2)
  H.eq(H.Load({ scale = 2 }).SizeIndex(), 5)
  H.eq(H.Load({}).SizeIndex(), 4, "no saved size: 150%")
  H.eq(H.Load({ width = "grid" }).WidthIndex(), 1)
  H.eq(H.Load({ width = 120 }).WidthIndex(), 6)
end)

H.group("layout: heal forecast styles")
H.test("HoTs default to stripes, casts to solid; picks and junk", function()
  local ns = H.Load(nil)
  H.eq(ns.styles.Heal("hot").key, "stripes"); H.eq(ns.styles.Heal("cast").key, "solid")
  ns = H.Load({ hotStyle = "diamonds", castStyle = "stripes" })
  H.eq(ns.styles.Heal("hot").key, "diamonds"); H.eq(ns.styles.Heal("cast").key, "stripes")
  H.eq(H.Load({ hotStyle = "banana" }).styles.Heal("hot").key, "stripes")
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
