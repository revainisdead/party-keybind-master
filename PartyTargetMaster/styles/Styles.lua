-- Party Target Master: styles app / registry.
-- The "styles" app owns how the target marker and the heal forecast look: this registry, the style files (Sample.lua,
-- Glow.lua) and the Designer window. Its public API lives in its own namespace, ns.styles:
--   ns.styles.Register(st)  add a style
--   ns.styles.list          every style, in Designer order
--   ns.styles.Current()     the picked style (PTM_DB.targetStyle), falling back to the default (Bracket (glow))
--   ns.styles.Side()        "left" / "right": which side of the row it sits (TARGET ARROW)
--   ns.styles.window        the Designer window (set by Designer.lua)
-- A style draws the "this is your target" marker from simple shapes, with the shape kit below
-- (styles.Shape; d:Rect, d:Tri, ...). The pointer can sit beside a row or under a group (Lab).
--   { key, name, desc, place = "left" | "around", pulse = 0.25 (how far a "(glow pulse)" glow dims),
--     build = function(d) ... end, glow = function(d) ... end (optional: the glow its "(glow)" twins add) }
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
function styles.Current() return byKey[PTM_DB and PTM_DB.targetStyle] or byKey[ns.core.DEFAULTS.targetStyle] or list[1] end
-- TARGET ARROW: which side of the row the target marker sits on (default right)
function styles.Side() return ns.core.Choice("targetSide", "left", "right") end
-- TARGET ARROW > Side while the party gets the pointer: over or under the group (default under)
function styles.GroupSide() return ns.core.Choice("groupSide", "top", "bottom") == "top" and "above" or "below" end

-- built in: the big arrow (shaft + head, dark outline)
styles.Register({ key = "arrow", name = "Arrow", desc = "Big arrow, pointing at the row.",
  place = "left",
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
-- A style's build(d) draws with d:Rect / d:Tri / d:Fade / d:At / d:Tex / d:Pointer in its own frame of
-- reference: x runs from the far end (0) TOWARD the thing it points at, y is up/down from the middle, d.H
-- the size across, d.span the full length of the target across (row height, or group width). The kit maps that onto the screen for where the marker sits ("side"):
--   "left"  : left of the target, pointing right (as drawn)   "right": right of it, mirrored
--   "below" : under the target, pointing up                    "above": over it, pointing down
--   ("around" styles wrap the target whatever the side)
-- Two layers: the body (the shape) and the glow (what a "(glow)" twin adds, behind the body). Only the
-- glow ever animates, and only in "(glow pulse)" twins (Glow.lua). The marker itself never moves.
--   ns.styles.NewMarker(parent)                         a marker frame (body + glow layers)
--   ns.styles.Shape(marker, st, H, color, side, target) (re)draws style st on it, placed at target
local FLIP = { LEFT = "RIGHT", RIGHT = "LEFT", TOPLEFT = "TOPRIGHT", TOPRIGHT = "TOPLEFT",
  BOTTOMLEFT = "BOTTOMRIGHT", BOTTOMRIGHT = "BOTTOMLEFT" }
-- turned a quarter left: the style's right (toward the target) is up, its top is left
local UP = { LEFT = "BOTTOM", RIGHT = "TOP", TOP = "LEFT", BOTTOM = "RIGHT", TOPLEFT = "BOTTOMLEFT",
  TOPRIGHT = "TOPLEFT", BOTTOMLEFT = "BOTTOMRIGHT", BOTTOMRIGHT = "TOPRIGHT", CENTER = "CENTER" }
-- turned a quarter right: the style's right (toward the target) is down, its top is right
local DOWN = { LEFT = "TOP", RIGHT = "BOTTOM", TOP = "RIGHT", BOTTOM = "LEFT", TOPLEFT = "TOPRIGHT",
  TOPRIGHT = "BOTTOMRIGHT", BOTTOMLEFT = "TOPLEFT", BOTTOMRIGHT = "BOTTOMLEFT", CENTER = "CENTER" }
local PI = math.pi
-- per side: point map, offset, sizes swapped?, rotation of a picture pointing DOWN / pointing RIGHT
local SIDES = {
  left = { pts = {}, off = function(x, y) return x, y end, rotDown = PI / 2, rotRight = 0 },
  right = { pts = FLIP, off = function(x, y) return -x, y end, rotDown = -PI / 2, rotRight = 0, mirror = true },
  below = { pts = UP, off = function(x, y) return -y, x end, swap = true, rotDown = PI, rotRight = PI / 2 },
  above = { pts = DOWN, off = function(x, y) return y, -x end, swap = true, rotDown = 0, rotRight = -PI / 2 },
}
function styles.NewMarker(parent)
  local ring = CreateFrame("Frame", nil, parent)
  ring.pool = {}
  ring.glow = CreateFrame("Frame", nil, ring) -- behind the body
  ring.glow:SetAllPoints()
  ring.body = CreateFrame("Frame", nil, ring)
  ring.body:SetAllPoints()
  local breathe = ring.glow:CreateAnimationGroup()
  breathe:SetLooping("BOUNCE")
  ring.dim = breathe:CreateAnimation("Alpha")
  ring.dim:SetFromAlpha(1); ring.dim:SetToAlpha(0.25); ring.dim:SetDuration(0.6); ring.dim:SetSmoothing("IN_OUT")
  ring.breathe = breathe
  ring:SetScript("OnShow", function() if ring.pulses then breathe:Play() end end)
  ring:Hide()
  return ring
end
function styles.Shape(ring, st, H, color, side, target)
  local around = st.place == "around"
  local S = SIDES[around and "left" or side] or SIDES.left
  ring.glow:SetFrameLevel(ring:GetFrameLevel() + 1)
  ring.body:SetFrameLevel(ring:GetFrameLevel() + 2)
  -- span: how long the target is across the marker's size (a row's height beside it; a group's width under or
  -- over it), for styles that run the full length (Bracket). Only that length counts: the other one changing
  -- (a group gaining a pet) must not build new textures, the game never frees the old ones.
  local span = math.floor(((S.swap and target:GetWidth() or target:GetHeight()) or H) + 0.5)
  local sig = st.key .. H .. color[1] .. color[2] .. color[3] .. span .. tostring(side)
  if ring.sig ~= sig then
    ring.sig = sig
    for _, t in ipairs(ring.pool) do t:Hide() end
    ring.pool = {} -- fresh textures (gradients and masks don't reset cleanly); only on a style/size change
    local d = { H = H, color = color, DARK = { 0, 0, 0, 0.9 }, span = span }
    local function New(layer)
      local t = (d.glowing and ring.glow or ring.body):CreateTexture(nil, layer or "OVERLAY")
      t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0)
      ring.pool[#ring.pool + 1] = t
      return t
    end
    -- style coordinates -> a point on the marker frame, an offset and a size
    local function Place(t, point, x, y, w, h)
      local p = S.pts[point] or point
      local ox, oy = S.off(x, y)
      t:SetPoint(p, ring, p, ox, oy)
      if S.swap then t:SetSize(h, w) else t:SetSize(w, h) end
    end
    function d.Size(_, w, h) if S.swap then ring:SetSize(h, w) else ring:SetSize(w, h) end end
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
    function d.Tex(_, path, x, y, w, h, c) -- a picture as drawn (pointing right)
      local t = New()
      t:SetTexture(path)
      if S.mirror then t:SetTexCoord(1, 0, 0, 1) end
      if S.rotRight ~= 0 then pcall(t.SetRotation, t, S.rotRight) end
      Place(t, "LEFT", x, y, w, h)
      t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      return t
    end
    function d.Pointer(_, path, x, y, w, h, c) -- a picture of an arrow pointing DOWN in its file
      local t = New()
      t:SetTexture(path)
      Place(t, "LEFT", x, y, w, h)
      pcall(t.SetRotation, t, S.rotDown)
      t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      return t
    end
    function d.Fade(_, x, y, w, h, c, a1, a2, dir) -- a1 at the far end / bottom, a2 toward the target / top
      local t = New()
      t:SetTexture("Interface\\Buttons\\WHITE8X8")
      Place(t, "LEFT", x, y, w, h)
      dir = dir or "HORIZONTAL"
      if side == "below" and not around then
        if dir == "HORIZONTAL" then dir = "VERTICAL" else dir, a1, a2 = "HORIZONTAL", a2, a1 end
      elseif side == "above" and not around then
        if dir == "HORIZONTAL" then dir, a1, a2 = "VERTICAL", a2, a1 else dir = "HORIZONTAL" end
      elseif S.mirror and dir == "HORIZONTAL" then a1, a2 = a2, a1 end
      t:SetGradient(dir, CreateColor(c[1], c[2], c[3], a1), CreateColor(c[1], c[2], c[3], a2))
      return t
    end
    ring:ClearAllPoints()
    if around then
      local pad = st.pad or 2
      ring:SetPoint("TOPLEFT", target, "TOPLEFT", -pad, pad)
      ring:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", pad, -pad)
    elseif side == "below" then ring:SetPoint("TOP", target, "BOTTOM", 0, -1)
    elseif side == "above" then ring:SetPoint("BOTTOM", target, "TOP", 0, 1)
    elseif side == "right" then ring:SetPoint("LEFT", target, "RIGHT", 1, 0)
    else ring:SetPoint("RIGHT", target, "LEFT", -1, 0) end
    local ok, e = pcall(st.build, d)
    if not ok and ns.Report then ns.Report("target style " .. tostring(st.key) .. ": " .. tostring(e)) end
  end
  ring.breathe:Stop()
  ring.glow:SetAlpha(1)
  ring.pulses = st.pulses and true or false -- only "(glow pulse)" styles: their glow breathes
  ring.dim:SetToAlpha(st.pulse or 0.25)
  if ring:IsShown() and ring.pulses then ring.breathe:Play() end
end

-- TEST RAID: click a pointer on screen to open the Arrow Designer. Only then: in play a pointer never takes a click.
-- (Not the styles drawn around their target: those cover the row or group you want to click.)
function styles.TestClick(ring, on)
  on = on and styles.Current().place ~= "around" or false
  if (ring.clickable or false) == on then return end
  ring.clickable = on
  if on and not ring.hasClick then
    ring.hasClick = true
    ring:SetScript("OnMouseUp", function() if styles.window then styles.window:Show() end end)
    ring:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("Pointer")
      GameTooltip:AddLine("Click to change how it looks (Arrow Designer).", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    ring:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  ring:EnableMouse(on)
end

-- ===== Heal styles: how the heal forecast after the health looks (Designer > HEALS) =====
-- Two parts, each with its own style and color: YOUR HOTS (healing still to tick: may not save
-- them if they get hit hard: by default solid, in a lighter color) and HEALS BEING CAST (striped, in its own color).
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
function styles.Heal(part)
  local key = PTM_DB and PTM_DB[part .. "Style"]
  return healByKey[key] or healByKey[ns.core.DEFAULTS[part .. "Style"]] or heals[1]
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
-- ===== Macro icon sets: the icons of the target macros (Designer > MACRO ICONS) =====
-- A set gives one icon to party 1, one shared by party 2-5, one shared by the pets (PTM6-10). An icon is the
-- game's file id (a number) or an icon's name from Interface\Icons (a string): both work for macros.
--   ns.styles.RegisterIcons(set)  add a set: { key, name, desc, first, rest, pets }
--   ns.styles.iconSets            every set, in Designer order
--   ns.styles.Icons()             the picked set (PTM_DB.iconSet), else the default
--   ns.styles.MacroIcon(i, set)   the icon for macro i (1-10) in the picked set (or in set)
--   ns.styles.IconTexture(icon)   that icon as a texture for our own frames
local iconSets, iconByKey = {}, {}
styles.iconSets = iconSets
function styles.RegisterIcons(set)
  if type(set) ~= "table" or not set.key or iconByKey[set.key] or not (set.first and set.rest and set.pets) then return end
  iconSets[#iconSets + 1] = set
  iconByKey[set.key] = set
end
function styles.Icons()
  return iconByKey[PTM_DB and PTM_DB.iconSet] or iconByKey[ns.core.DEFAULTS.iconSet] or iconSets[1]
end
function styles.MacroIcon(i, set)
  set = set or styles.Icons()
  if i == 1 then return set.first elseif i <= 5 then return set.rest end
  return set.pets
end
function styles.IconTexture(icon) return type(icon) == "number" and icon or "Interface\\Icons\\" .. tostring(icon) end
styles.RegisterIcons({ key = "party", name = "Party", desc = "Party 1 stands out, 2-5 match.",
  first = 4622457, rest = 1394952, pets = "Ability_Hunter_MendPet" })
styles.RegisterIcons({ key = "nature", name = "Nature", desc = "Druid greens: Rejuvenation and Healing Touch.",
  first = "Spell_Nature_Rejuvenation", rest = "Spell_Nature_HealingTouch", pets = "Ability_Hunter_MendPet" })
styles.RegisterIcons({ key = "holy", name = "Holy", desc = "Priest light: Power Word: Shield and Renew.",
  first = "Spell_Holy_PowerWordShield", rest = "Spell_Holy_Renew", pets = "Ability_Hunter_MendPet" })
styles.RegisterIcons({ key = "tides", name = "Tides", desc = "Shaman water: the healing waves.",
  first = "Spell_Nature_HealingWaveGreater", rest = "Spell_Nature_HealingWaveLesser", pets = "Ability_Hunter_MendPet" })
styles.RegisterIcons({ key = "cleanse", name = "Cleanse", desc = "For curing: Dispel Magic and Remove Curse.",
  first = "Spell_Holy_DispelMagic", rest = "Spell_Nature_RemoveCurse", pets = "Ability_Hunter_MendPet" })

local MEDIA = "Interface\\AddOns\\PartyTargetMaster\\Media\\"
styles.RegisterHeal({ key = "solid", name = "Solid", desc = "One shaded see-through color, like the health bar.",
  file = "Interface\\TargetingFrame\\UI-StatusBar", alpha = 0.55 })
styles.RegisterHeal({ key = "stripes", name = "Diagonal stripes", desc = "Diagonal bands in two shades of the color: healing that isn't there yet.",
  file = MEDIA .. "stripes", tile = true, alpha = 0.75 })
styles.RegisterHeal({ key = "diamonds", name = "Diamond checker", desc = "A chessboard turned on its corner, in two shades of the color.",
  file = MEDIA .. "diamonds", tile = true, alpha = 0.75 })
