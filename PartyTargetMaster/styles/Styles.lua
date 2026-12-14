-- Party Target Master: styles app / registry.
-- The "styles" app owns how the target marker and the heal forecast look: this registry, the style files (Sample.lua,
-- Glow.lua) and the Designer window. Its public API lives in its own namespace, ns.styles:
--   ns.styles.Register(st)  add a style
--   ns.styles.list          every style, in Designer order
--   ns.styles.Current()     the picked style (PTM_DB.targetStyle), falling back to Arrow
--   ns.styles.Side()        "left" / "right": which side of the row it sits (TARGET ARROW)
--   ns.styles.window        the Designer window (set by Designer.lua)
-- A style draws the "this is your target" marker from simple shapes, with the shape kit below
-- (styles.Shape; d:Rect, d:Tri, ...). The pointer can sit beside a row or under a group (Lab).
--   { key, name, desc, place = "left" | "around", pulse = 0.35 (its "(glow)" twin dims to this), nudge = 4,
--     build = function(d) ... end }   (the "(glow)" twins pulse: Glow.lua)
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

-- built in: the big arrow (shaft + head, dark outline); its "(glow)" twin pulses and nudges
styles.Register({ key = "arrow", name = "Arrow", desc = "Big arrow, pointing at the row.",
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

-- ===== Drawing a marker: the shape kit =====
-- A style's build(d) draws with d:Rect / d:Tri / d:Fade / d:At / d:Tex in its own frame of reference:
-- x runs from the far end (0) TOWARD the thing it points at, y is up/down from the middle, d.H the size
-- across. The kit maps that onto the screen for where the marker sits:
--   "left"  : left of the target, pointing right (as drawn)      "right": right of it, mirrored
--   "below" : under the target, pointing up (turned 90 degrees)   ("around" styles wrap the target)
--   ns.styles.NewMarker(parent)                         a marker frame with its pulse / nudge animation
--   ns.styles.Shape(marker, st, H, color, side, target) (re)draws style st on it, placed at target
local FLIP = { LEFT = "RIGHT", RIGHT = "LEFT", TOPLEFT = "TOPRIGHT", TOPRIGHT = "TOPLEFT",
  BOTTOMLEFT = "BOTTOMRIGHT", BOTTOMRIGHT = "BOTTOMLEFT" }
-- turned a quarter left: the style's right (toward the target) is up, its top is left
local TURN = { LEFT = "BOTTOM", RIGHT = "TOP", TOP = "LEFT", BOTTOM = "RIGHT", TOPLEFT = "BOTTOMLEFT",
  TOPRIGHT = "TOPLEFT", BOTTOMLEFT = "BOTTOMRIGHT", BOTTOMRIGHT = "TOPRIGHT", CENTER = "CENTER" }
function styles.NewMarker(parent)
  local ring = CreateFrame("Frame", nil, parent)
  ring.pool = {}
  local alive = ring:CreateAnimationGroup()
  alive:SetLooping("BOUNCE")
  ring.dim = alive:CreateAnimation("Alpha")
  ring.dim:SetFromAlpha(1); ring.dim:SetToAlpha(0.35); ring.dim:SetDuration(0.45); ring.dim:SetSmoothing("IN_OUT")
  ring.nudge = alive:CreateAnimation("Translation")
  ring.nudge:SetOffset(4, 0); ring.nudge:SetDuration(0.45); ring.nudge:SetSmoothing("IN_OUT")
  ring.alive = alive
  ring:SetScript("OnShow", function() if ring.pulses then alive:Play() end end)
  ring:Hide()
  return ring
end
function styles.Shape(ring, st, H, color, side, target)
  local around = st.place == "around"
  local below = side == "below" and not around
  local m = not around and side == "right"
  local sx = m and -1 or 1
  local sig = st.key .. H .. color[1] .. color[2] .. color[3] .. (target:GetWidth() or 0) .. (target:GetHeight() or 0) .. tostring(side)
  if ring.sig ~= sig then
    ring.sig = sig
    for _, t in ipairs(ring.pool) do t:Hide() end
    ring.pool = {} -- fresh textures (gradients and masks don't reset cleanly); only on a style/size change
    local function New(layer)
      local t = ring:CreateTexture(nil, layer or "OVERLAY")
      t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0)
      ring.pool[#ring.pool + 1] = t
      return t
    end
    -- style coordinates -> a point on the marker frame, an offset and a size
    local function Place(t, point, x, y, w, h)
      if below then
        local p = TURN[point] or point
        t:SetPoint(p, ring, p, -y, x)
        t:SetSize(h, w)
      else
        local p = m and FLIP[point] or point
        t:SetPoint(p, ring, p, sx * x, y)
        t:SetSize(w, h)
      end
    end
    local d = { H = H, color = color, DARK = { 0, 0, 0, 0.9 } }
    function d.Size(_, w, h) if below then ring:SetSize(h, w) else ring:SetSize(w, h) end end
    function d.At(_, point, x, y, w, h, c, layer)
      local t = New(layer)
      Place(t, point, x, y, w, h)
      t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
      return t
    end
    function d.Rect(_, x, y, w, h, c, layer) return d:At("LEFT", x, y, w, h, c, layer) end
    function d.Tri(_, x, len, h, c, layer)
      for i = 0, len - 1 do -- 1px steps, overlapping by one so no gaps at odd scales
        d:Rect(x + i, 0, i < len - 1 and 2 or 1, math.max(1, math.floor(h * (1 - i / len) + 0.5)), c, layer)
      end
    end
    function d.Tex(_, path, x, y, w, h, c)
      local t = New()
      t:SetTexture(path)
      if m then t:SetTexCoord(1, 0, 0, 1) end
      if below then pcall(t.SetRotation, t, math.pi / 2) end
      Place(t, "LEFT", x, y, w, h)
      t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      return t
    end
    -- a picture of an arrow that points DOWN in its file, turned to point at the target
    function d.Pointer(_, path, x, y, w, h, c)
      local t = New()
      t:SetTexture(path)
      Place(t, "LEFT", x, y, w, h)
      pcall(t.SetRotation, t, below and math.pi or (m and -math.pi / 2 or math.pi / 2))
      t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      return t
    end
    function d.Fade(_, x, y, w, h, c, a1, a2, dir)
      local t = New()
      t:SetTexture("Interface\\Buttons\\WHITE8X8")
      Place(t, "LEFT", x, y, w, h)
      dir = dir or "HORIZONTAL"
      if below then -- far end at the bottom; the style's top is on the left
        if dir == "HORIZONTAL" then dir = "VERTICAL" else dir, a1, a2 = "HORIZONTAL", a2, a1 end
      elseif m and dir == "HORIZONTAL" then a1, a2 = a2, a1 end
      t:SetGradient(dir, CreateColor(c[1], c[2], c[3], a1), CreateColor(c[1], c[2], c[3], a2))
      return t
    end
    ring:ClearAllPoints()
    if around then
      local pad = st.pad or 2
      ring:SetPoint("TOPLEFT", target, "TOPLEFT", -pad, pad)
      ring:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", pad, -pad)
    elseif below then
      ring:SetPoint("TOP", target, "BOTTOM", 0, -1)
    elseif m then
      ring:SetPoint("LEFT", target, "RIGHT", 1, 0)
    else
      ring:SetPoint("RIGHT", target, "LEFT", -1, 0)
    end
    local ok, e = pcall(st.build, d)
    if not ok and ns.Report then ns.Report("target style " .. tostring(st.key) .. ": " .. tostring(e)) end
  end
  ring.alive:Stop()
  ring.pulses = st.pulses and true or false -- only the "(glow)" twins move
  ring.dim:SetToAlpha(st.pulse or 1)
  local n = st.nudge or 0
  if below then ring.nudge:SetOffset(0, n) else ring.nudge:SetOffset(sx * n, 0) end
  if ring:IsShown() and ring.pulses then ring.alive:Play() end
end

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
