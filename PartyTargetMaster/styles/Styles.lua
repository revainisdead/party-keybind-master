-- Party Target Master: styles app / registry.
-- The "styles" app owns how the target marker and the heal forecast look: this registry, the style files (Sample.lua,
-- Glow.lua) and the Designer window. Its public API lives in its own namespace, ns.styles:
--   ns.styles.Register(st)  add a style
--   ns.styles.list          every style, in Designer order
--   ns.styles.Current()     the picked style (PTM_DB.targetStyle), falling back to Arrow
--   ns.styles.Side()        "left" / "right": which side of the row it sits (TARGET ARROW)
--   ns.styles.Moving()      true when the marker pulses / nudges (Designer > Motion; default still)
--   ns.styles.window        the Designer window (set by Designer.lua)
-- A style draws the "this is your target" marker from simple shapes; see Row:ShapeTarget (frames app)
-- for the drawing kit (d).
--   { key, name, desc, place = "left" | "around", pulse = 0.35 (dim to, nil = steady), nudge = 4,
--     build = function(d) ... end, glow = function(d) ... end (optional: its "(glow)" twin's own glow) }
local _, ns = ...
local styles = {}
ns.styles = styles

local list, byKey = {}, {}
styles.list = list
function styles.Register(st)
  if type(st) ~= "table" or not st.key or byKey[st.key] or type(st.build) ~= "function" then return end
  list[#list + 1] = st
  byKey[st.key] = st
end
function styles.Current() return byKey[PTM_DB and PTM_DB.targetStyle or "arrow"] or list[1] end
-- TARGET ARROW: which side of the row the target marker sits on (default right)
function styles.Side() return PTM_DB and PTM_DB.targetSide == "left" and "left" or "right" end
-- Designer > Motion: the marker pulses and nudges only when switched on (default: still)
function styles.Moving() return PTM_DB ~= nil and PTM_DB.targetMotion == true end

-- built in: the big arrow (shaft + head, dark outline); pulses and nudges with Designer > Motion on
styles.Register({ key = "arrow", name = "Arrow", desc = "Big arrow left of the row, pointing at it.",
  place = "left", pulse = 0.35, nudge = 4,
  build = function(d)
    local H = d.H
    local head, shaftL = math.floor(H * 0.7 + 0.5), math.floor(H * 0.8 + 0.5)
    local shaftH = math.max(4, math.floor(H * 0.45 + 0.5))
    d:Size(shaftL + head + 2, H + 2)
    d:Rect(0, 0, shaftL + 3, shaftH + 2, d.DARK, "ARTWORK")
    d:Tri(shaftL, head + 1, H + 2, d.DARK, "ARTWORK")
    d:Rect(1, 0, shaftL + 1, shaftH, d.color)
    d:Tri(shaftL + 1, head, H, d.color)
  end })

-- ===== Heal styles: how the heal forecast after the health looks (Designer > HEALS) =====
-- Two parts, each with its own style and color: YOUR HOTS (healing still to tick: may not save
-- them if they get hit hard, so by default striped) and HEALS BEING CAST (solid).
--   ns.styles.RegisterHeal(st)  add a heal style: { key, name, desc, file, tile = true, alpha }
--   ns.styles.heals             every heal style, in Designer order
--   ns.styles.Heal(part)        the picked style for "hot" / "cast" (PTM_DB.hotStyle / castStyle)
--   ns.styles.PaintHeal(tex, part, color, st)  draws a texture in that part's style (or in style st)
local heals, healByKey = {}, {}
styles.heals = heals
function styles.RegisterHeal(st)
  if type(st) ~= "table" or not st.key or healByKey[st.key] or not st.file then return end
  heals[#heals + 1] = st
  healByKey[st.key] = st
end
local HEAL_DEFAULT = { hot = "stripes", cast = "solid" }
function styles.Heal(part)
  local key = PTM_DB and PTM_DB[part .. "Style"]
  return healByKey[key] or healByKey[HEAL_DEFAULT[part]] or heals[1]
end
function styles.PaintHeal(tex, part, c, st)
  st = st or styles.Heal(part)
  if st.tile then
    tex:SetTexture(st.file, "REPEAT", "REPEAT")
  else
    tex:SetTexture(st.file)
  end
  tex:SetHorizTile(st.tile and true or false)
  tex:SetVertTile(st.tile and true or false)
  tex:SetVertexColor(c[1], c[2], c[3], st.alpha or 0.55)
end
local MEDIA = "Interface\\AddOns\\PartyTargetMaster\\Media\\"
styles.RegisterHeal({ key = "solid", name = "Solid", desc = "One shaded see-through color, like the health bar.",
  file = "Interface\\TargetingFrame\\UI-StatusBar", alpha = 0.55 })
styles.RegisterHeal({ key = "stripes", name = "Diagonal stripes", desc = "Diagonal bands in two shades of the color: healing that isn't there yet.",
  file = MEDIA .. "stripes", tile = true, alpha = 0.75 })
styles.RegisterHeal({ key = "diamonds", name = "Diamond checker", desc = "A chessboard turned on its corner, in two shades of the color.",
  file = MEDIA .. "diamonds", tile = true, alpha = 0.75 })
