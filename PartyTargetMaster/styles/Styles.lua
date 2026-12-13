-- Party Target Master: styles app / registry.
-- The "styles" app owns how the target marker looks: this registry, the style files (Sample.lua,
-- Glow.lua) and the Designer window. Its public API lives in its own namespace, ns.styles:
--   ns.styles.Register(st)  add a style
--   ns.styles.list          every style, in Designer order
--   ns.styles.Current()     the picked style (PTM_DB.targetStyle), falling back to Arrow
--   ns.styles.Side()        "left" / "right": which side of the row it sits (TARGET ARROW)
--   ns.styles.window        the Designer window (set by Designer.lua)
-- A style draws the "this is your target" marker from simple shapes; see Row:ShapeTarget (frames app)
-- for the drawing kit (d).
--   { key, name, desc, place = "left" | "around", pulse = 0.35 (dim to, nil = steady), nudge = 4,
--     build = function(d) ... end }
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

-- built in: the big arrow (shaft + head, dark outline), pulsing and nudging toward the row
styles.Register({ key = "arrow", name = "Arrow", desc = "Big arrow left of the row, pulsing and nudging toward it.",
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
