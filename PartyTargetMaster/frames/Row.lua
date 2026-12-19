-- Party Target Master: frames app / Row (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local Report, Extra, NAME_W, DISPEL, MAX_ICON = ns.Report, ns.Extra, ns.NAME_W, ns.DISPEL, ns.MAX_ICON
local GridMode, CellW, CellH = ns.GridMode, ns.CellW, ns.CellH
local ICON, ICON_STEP, TIMER_SIZE, DOT_ROOM, ThreatPctColor, OFF = ns.ICON, ns.ICON_STEP, ns.TIMER_SIZE, ns.DOT_ROOM, ns.ThreatPctColor, ns.OFF
local HotsMode, HotsMax, ForecastOn, Plain, PRIORITY_SET = ns.HotsMode, ns.HotsMax, ns.ForecastOn, ns.Plain, ns.PRIORITY_SET
local ThreatOn, ManaOn, RolesOn, CcOn, DispelOn, BigDefOn = ns.ThreatOn, ns.ManaOn, ns.RolesOn, ns.CcOn, ns.DispelOn, ns.BigDefOn
local HOT_SET, ThreatColor, Scan, DotKind, InitIcon, InitDot = ns.HOT_SET, ns.ThreatColor, ns.Scan, ns.DotKind, ns.InitIcon, ns.InitDot
local NewContainer, Group, DropContainer, HotRemaining = ns.NewContainer, ns.Group, ns.DropContainer, ns.HotRemaining
local InitCC, CcTimerStyle, CC_NUM_W = ns.InitCC, ns.CcTimerStyle, ns.CC_NUM_W
local LowHpOn, HpTextMode, PlaceDotBox = ns.LowHpOn, ns.HpTextMode, ns.PlaceDotBox
local PlaceBox, NewBox = ns.PlaceBox, ns.NewBox

-- can the game show this unit's auras? (a secret answer counts as yes)
local function AuraVisible(unit)
  local ok, v = pcall(UnitIsVisible, unit)
  if not ok then return true end
  if issecretvalue and issecretvalue(v) then return true end
  return v and true or false
end
ns.AuraVisible = AuraVisible
local LOW_PCT, LOW_STRETCH = 0.25, 100
-- Health bars blend the class color 40% toward white. Druid orange and warrior brown wash out
-- to peach / beige that way, so they get (almost) their true color.
local LIGHTEN = { DRUID = 0.1, WARRIOR = 0, PALADIN = 0.15, SHAMAN = 0.05 } -- paladin: pinker, apart from priest white
-- class colors we set ourselves: shaman a deep blue, well apart from mage's light cyan
local CLASS_COLOR = { SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
local LOW_OUT = 3 -- low health glow: how far it reaches above and below the bar (the gap between rows)
local CC_H = 7 -- crowd control strip: lower half of the bar; the name moves up into the top half while it shows
local CC_SQ = 13 -- GRID: crowd control is a square icon in the bottom-right corner
local NAME_UP = 4 -- how far the name moves up while crowd-controlled
local MANA_H = 2 -- healers' mana: a thin strip over the bottom of the health bar
local ROLE_W = 11 -- room the role icon (tank shield, healer cross) takes before the name

-- A member's role: what they picked (tank / healer / damage), else the raid's Main Tank mark.
-- nil when unknown or hidden. The default UI doesn't show it on raid frames; we do.
local function Role(unit)
  local r
  if UnitGroupRolesAssigned then
    local ok, v = pcall(UnitGroupRolesAssigned, unit)
    if ok and Plain(v) and v ~= "NONE" then r = v end
  end
  local n = not r and IsInRaid() and tonumber(unit:match("^raid(%d+)$"))
  if n then
    local ok, _, _, _, _, _, _, _, _, _, mark, _, combat = pcall(GetRaidRosterInfo, n)
    if ok and Plain(combat) and combat and combat ~= "NONE" then r = combat
    elseif ok and Plain(mark) and mark == "MAINTANK" then r = "TANK" end
  end
  return r
end

-- Row class: one row's visuals on a unit button (the box rows and every raid frame cell are Rows):
-- threat strip, health bar with heal forecast, name, HoT icons, dispel square, target outline.
local Row = {}
Row.__index = Row

function Row.New(slot)
  local row = setmetatable({ slot = slot, hots = {} }, Row)
  local hover = slot:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(1, 1, 1, 0.12)
  slot:SetScript("OnEnter", function(self)
    local u = self:GetAttribute("unit")
    if u and UnitExists(u) then
      GameTooltip_SetDefaultAnchor(GameTooltip, self)
      GameTooltip:SetUnit(u)
      GameTooltip:Show()
    end
  end)
  slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row.threat = slot:CreateTexture(nil, "ARTWORK")
  row.threat:SetSize(4, 16)
  row.threat:SetPoint("LEFT", slot, "LEFT", 2, 0)
  local bar = CreateFrame("StatusBar", nil, slot)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  -- layers, bottom to top: dark back (slot) < heal forecast < health fill (bar) < crowd control
  -- icon over the name area (cc) < name and HoT icons (top) < target outline (ring)
  -- missing health: solid and just barely gray, so it reads apart from the see-through window
  -- background while the health fill stays high-contrast against it. No outline: the frame
  -- edge is kept free for a future "selected" outline.
  local back = slot:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints(bar)
  back:SetColorTexture(0.08, 0.08, 0.085, 1)
  local fcClip = CreateFrame("Frame", nil, slot)
  fcClip:SetAllPoints(bar)
  fcClip:SetClipsChildren(true) -- overhealing stops at the bar's end
  fcClip:SetFrameLevel(slot:GetFrameLevel() + 1)
  row.fcClip = fcClip
  bar:SetFrameLevel(slot:GetFrameLevel() + 2)
  local cc = CreateFrame("Frame", nil, bar) -- a strip through the middle of the name area (width in Layout)
  cc:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0) -- flush with the bar bottom (re-placed by Layout)
  cc:SetHeight(CC_H)
  cc:SetFrameLevel(slot:GetFrameLevel() + 3)
  local top = CreateFrame("Frame", nil, bar)
  top:SetAllPoints(bar)
  top:SetFrameLevel(slot:GetFrameLevel() + 4)
  cc:SetClipsChildren(true) -- the CC icon never spills past its strip
  row.ccFrame, row.top = cc, top
  -- drawn crowd control (TEST mode / clients without containers); in combat a container draws it
  row.cc = cc:CreateTexture(nil, "ARTWORK")
  row.cc:SetPoint("BOTTOMRIGHT") -- left end set in Layout (room for the number box, CC TIMER: NUMBERS)
  row.cc:SetAlpha(0.65)
  row.ccNumBg = cc:CreateTexture(nil, "BACKGROUND")
  row.ccNumBg:SetPoint("TOPLEFT")
  row.ccNumBg:SetPoint("BOTTOMLEFT")
  row.ccNumBg:SetWidth(CC_NUM_W)
  row.ccNumBg:SetColorTexture(0, 0, 0, 0.75)
  row.ccNumBg:Hide()
  row.ccNum = cc:CreateFontString(nil, "OVERLAY")
  row.ccNum:SetFont(STANDARD_TEXT_FONT, TIMER_SIZE, "OUTLINE")
  row.ccNum:SetPoint("CENTER", row.ccNumBg, "CENTER", 1, 0)
  row.ccNum:Hide()
  row.cc:Hide()
  row.cc.cd = CreateFrame("Cooldown", nil, cc, "CooldownFrameTemplate")
  row.cc.cd:SetAllPoints(row.cc)
  row.cc.cd:SetDrawEdge(false)
  row.cc.cd:SetHideCountdownNumbers(true)
  row.cc.cd:SetReverse(true)
  row.cc.cd:Hide()
  -- healers' mana: thin strip over the bottom of the health bar (no extra height)
  local mana = CreateFrame("StatusBar", nil, bar)
  mana:SetPoint("BOTTOMLEFT")
  mana:SetPoint("BOTTOMRIGHT")
  mana:SetHeight(MANA_H)
  mana:SetFrameLevel(slot:GetFrameLevel() + 4)
  mana:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
  mana:SetStatusBarColor(0.25, 0.55, 1)
  local manaBg = mana:CreateTexture(nil, "BACKGROUND")
  manaBg:SetAllPoints()
  manaBg:SetColorTexture(0, 0, 0, 0.85)
  mana:Hide()
  row.mana = mana
  -- Priority role: tanks and healers get the game's role icon (shield / cross) before the name (Row:SetRole)
  local roleIcon = top:CreateTexture(nil, "OVERLAY", nil, 2)
  roleIcon:SetSize(10, 10)
  roleIcon:SetPoint("LEFT", bar, "LEFT", 1, 0)
  roleIcon:Hide()
  row.roleIcon = roleIcon
  local name = top:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  name:SetPoint("LEFT", bar, "LEFT", 3, 0)
  name:SetJustifyH("LEFT")
  name:SetWordWrap(false)
  name:SetShadowOffset(1, -1)
  name:SetShadowColor(0, 0, 0, 1)
  row.bar, row.name = bar, name
  -- out of range (40 yd): the health fill turns gray (Row:UpdateRange); sits on the fill, under name and icons
  local rangeShade = bar:CreateTexture(nil, "ARTWORK", nil, 7)
  rangeShade:SetAllPoints(bar:GetStatusBarTexture())
  rangeShade:Hide()
  row.rangeShade = rangeShade
  -- Heal forecast, after current health: first the game's incoming heals being cast (may be hidden, the
  -- bar draws it), then YOUR HoTs' remaining healing (our own math). Each part has its own color and Designer style.
  local hf = CreateFrame("StatusBar", nil, fcClip)
  -- The two bars only MEASURE (invisible); a see-through layer over each draws it (hotShade, castShade).
  hf:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
  hf:SetStatusBarColor(0, 0, 0, 0)
  hf:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPRIGHT")
  hf:SetPoint("BOTTOMLEFT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
  hf:Hide()
  row.hotFc = hf
  local fc = CreateFrame("StatusBar", nil, fcClip)
  fc:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
  fc:SetStatusBarColor(0, 0, 0, 0)
  fc:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPRIGHT")
  fc:SetPoint("BOTTOMLEFT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
  fc:Hide()
  row.forecast = fc
  -- the visible parts: styled and colored in Layout (Designer > HEALS, color key)
  row.hotShade = fcClip:CreateTexture(nil, "ARTWORK")
  row.hotShade:Hide()
  row.castShade = fcClip:CreateTexture(nil, "ARTWORK")
  row.castShade:Hide()
  row.dispel = slot:CreateTexture(nil, "ARTWORK") -- dispel square, after the bar on the dark background
  row.dispel:SetSize(8, 8)
  row.dispel:SetPoint("RIGHT", slot, "RIGHT", -2, 0) -- (re-placed by Layout; GRID puts it in the corner)
  for k = 1, MAX_ICON do
    local t = top:CreateTexture(nil, "OVERLAY", nil, 1)
    t:SetSize(ICON, ICON)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t:Hide()
    t.gold = top:CreateTexture(nil, "OVERLAY", nil, 0) -- gold frame = priority buff
    t.gold:SetPoint("TOPLEFT", t, -1, 1)
    t.gold:SetPoint("BOTTOMRIGHT", t, 1, -1)
    t.gold:SetColorTexture(1, 0.82, 0, 1)
    t.gold:Hide()
    -- seconds left, drawn on the icon; yellow then red as it runs out (refresh soon!)
    t.timer = top:CreateFontString(nil, "OVERLAY")
    t.timer:SetFont(STANDARD_TEXT_FONT, TIMER_SIZE, "OUTLINE")
    t.timer:SetPoint("CENTER", t, "CENTER", 1, 0)
    t.timer:SetDrawLayer("OVERLAY", 7)
    t.cd = CreateFrame("Cooldown", nil, top, "CooldownFrameTemplate") -- clock swipe style
    t.cd:SetAllPoints(t)
    t.cd:SetDrawEdge(false)
    t.cd:SetHideCountdownNumbers(true)
    t.cd:SetReverse(true) -- starts clear, darkens clockwise as it runs out
    t.cd:Hide()
    row.hots[k] = t
  end
  -- Inner boxes, like the default raid frames: red on the bar edge = threat (it's on them);
  -- dispel color one pixel further in, with a small square in each corner = something to dispel
  -- on the slot, not the bar: out of range the bar fades, your target's gold box must not
  local cues = CreateFrame("Frame", nil, slot)
  cues:SetAllPoints(bar)
  cues:SetFrameLevel(slot:GetFrameLevel() + 5)
  row.threatBox, row.dispelBox = NewBox(cues, "OVERLAY"), NewBox(cues, "OVERLAY", 4)
  for _, t in ipairs(row.threatBox) do t:Hide() end
  for _, t in ipairs(row.dispelBox) do t:Hide() end
  row.cues = cues
  -- health number (setting): small and quiet at the right end of the bar
  local hpText = top:CreateFontString(nil, "OVERLAY")
  hpText:SetFont(STANDARD_TEXT_FONT, 8, "")
  hpText:SetShadowOffset(1, -1)
  hpText:SetShadowColor(0, 0, 0, 1)
  hpText:SetTextColor(0.9, 0.9, 0.9, 0.85)
  hpText:SetPoint("RIGHT", bar, "RIGHT", -2, 0)
  hpText:Hide()
  row.hpText = hpText
  -- selected = the target marker (DESIGNER style; default a big arrow; its "(glow)" twin pulses).
  -- Drawn in ShapeTarget (Layout) from simple shapes: crisp at any size, any color.
  local ring = ns.styles.NewMarker(slot)
  ring:SetFrameLevel(slot:GetFrameLevel() + 8)
  row.ring = ring
  -- Low health glow. Health is hidden from addons, so no "if hp < 25%" in Lua. Instead the game draws
  -- the answer: an invisible bar LOW_STRETCH times the health bar's width,
  -- right end on the health bar's right end, max = health (hidden), value = 25% of max health.
  -- Its fill only reaches the visible window (the health bar, clipped) when 25% >= health; the glow
  -- rides on the fill's end, so it slides in under 25% and sits off-window (clipped away) above.
  local lowClip = CreateFrame("Frame", nil, slot)
  -- LOW_OUT px taller above and below the bar: the glow lives in that thin space outside the bar (clipping
  -- only matters sideways, where the glow slides in)
  lowClip:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, LOW_OUT)
  lowClip:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, -LOW_OUT)
  lowClip:SetClipsChildren(true)
  lowClip:SetFrameLevel(slot:GetFrameLevel() + 7) -- over name and icons, under the target outline
  local low = CreateFrame("StatusBar", nil, lowClip)
  low:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
  low:GetStatusBarTexture():SetAlpha(0)
  low:SetPoint("TOPRIGHT"); low:SetPoint("BOTTOMRIGHT")
  local glow = CreateFrame("Frame", nil, low)
  glow:SetPoint("TOPRIGHT", low:GetStatusBarTexture(), "TOPRIGHT")
  glow:SetPoint("BOTTOMRIGHT", low:GetStatusBarTexture(), "BOTTOMRIGHT")
  row.lowTex = {}
  -- a soft glow just outside the bar, above and below it, fading away from the bar. No edge line (the
  -- bar's edge is your target's gold box).
  local function Glow(p1, p2, fade)
    local t = glow:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    t:SetPoint(p1); t:SetPoint(p2)
    t:SetHeight(LOW_OUT)
    t.fade = fade
    row.lowTex[#row.lowTex + 1] = t
  end
  Glow("TOPLEFT", "TOPRIGHT", "up"); Glow("BOTTOMLEFT", "BOTTOMRIGHT", "down")
  local pulse = glow:CreateAnimationGroup()
  pulse:SetLooping("BOUNCE")
  local a = pulse:CreateAnimation("Alpha")
  a:SetFromAlpha(1); a:SetToAlpha(0.45); a:SetDuration(0.6)
  pulse:Play()
  low:Hide()
  row.low, row.lowGlow = low, glow
  return row
end
-- The target marker, drawn by the chosen style (styles app: ns.styles.Register, styles/*.lua) with this kit:
--   d.H (row height), d.color (color key target color), d.DARK (outline black)
--   d:Size(w, h)                    marker size ("left" styles; it sits just left of the row)
--   d:Rect(x, y, w, h, c, layer)    filled box, x from the left, y up from the middle
--   d:Tri(x, len, h, c, layer)      solid triangle pointing right (toward the row)
--   d:Tex(path, x, y, w, h, c)      a game texture, tinted
--   d:Fade(x, y, w, h, c, a1, a2, dir)  soft gradient box (dir "HORIZONTAL"/"VERTICAL", a1 -> a2)
--   d:At(point, x, y, w, h, c, layer)   box anchored at a corner/side ("around" styles: TOPLEFT...)
-- Only the looks the Designer picks (pointer style, heal forecast styles): cheap, no relayout
function Row:Restyle()
  if not self.markerH then return end
  self:ShapeTarget(self.markerH, ns.TARGET_COLOR)
  ns.styles.PaintHeal(self.hotShade, "hot", ns.COLOR_SLOTS.hotForecast)
  ns.styles.PaintHeal(self.castShade, "cast", ns.FORECAST_COLOR)
end
function Row:ShapeTarget(H, color) -- the pointer beside this row (styles app's shape kit)
  ns.styles.Shape(self.ring, ns.styles.Current(), H, color, ns.styles.Side(), self.slot)
end

-- ===== Range: can you reach this member (40 yd: heals, most helpful spells)? =====
-- Public API of the frames app: ns.frames.InRange(unit) -> true / false, or a hidden value (combat):
-- never test that in Lua, hand it to the game (SetAlphaFromBoolean). Order:
--   1. UnitInRange: the game's own raid-frame check (~40 yd), when it could check
--   2. your class's main heal (IsSpellInRange), e.g. pets or members it can't check
--   3. visible (~100 yd) = in range, not visible = out
ns.frames = ns.frames or {}
local RANGE_SPELL = { DRUID = 5185, PRIEST = 2050, PALADIN = 635, SHAMAN = 331 } -- Healing Touch, Lesser Heal, Holy Light, Healing Wave
local function SpellRange(unit)
  local id = RANGE_SPELL[select(2, UnitClass("player")) or ""]
  if not id then return nil end
  local r
  if C_Spell and C_Spell.IsSpellInRange then r = C_Spell.IsSpellInRange(id, unit)
  elseif IsSpellInRange and GetSpellInfo then
    local n = GetSpellInfo(id)
    if n then r = IsSpellInRange(n, unit) end
  end
  if not Plain(r) then return r end
  if r == 1 or r == true then return true end
  if r == 0 or r == false then return false end
  return nil -- spell unknown, or the unit can't be checked
end
function ns.frames.InRange(unit)
  if not unit then return true end
  local ok, me = pcall(UnitIsUnit, unit, "player")
  if ok and Plain(me) and me then return true end
  -- on your own the game says your pet is out of range (it only answers for group members): skip that check
  if UnitInRange and not (unit == "pet" and not IsInGroup()) then
    local ok2, r, checked = pcall(UnitInRange, unit)
    if ok2 then
      if not Plain(r) then return r end -- hidden: the game draws the answer
      if not Plain(checked) or checked then return r and true or false end
    end
  end
  local ok3, s = pcall(SpellRange, unit)
  if ok3 and s ~= nil then return s end
  local ok4, v = pcall(UnitIsVisible, unit)
  if ok4 then if not Plain(v) then return v end; return v and true or false end
  return true
end
local RANGE_FADE = 0.45 -- out of range: the row's parts at 45%
-- Out of range: health fill gray, the row faded. The target marker and low-health glow stay full strength.
function Row:UpdateRange()
  local v = true
  if self.fakeFar ~= nil then v = not self.fakeFar
  elseif self.offline then v = false -- offline looks like out of range, with "offline" where the health number goes
  elseif self.curUnit and self.bar:IsShown() then v = ns.frames.InRange(self.curUnit) end
  local c = ns.COLOR_SLOTS.range
  -- nothing changed since last time (the usual case, 5 times a second): no work
  if Plain(v) and self.rangeV == v and self.rangeC1 == c[1] and self.rangeC2 == c[2] and self.rangeC3 == c[3] then return end
  self.rangeV = Plain(v) and v or nil
  self.rangeC1, self.rangeC2, self.rangeC3 = c[1], c[2], c[3]
  local parts = self.rangeParts -- made once (and again if the dispel area is made later): no table per tick
  if not parts or parts[5] ~= self.dotClip then
    parts = { self.bar, self.fcClip, self.threat, self.dispel, self.dotClip }
    self.rangeParts = parts
  end
  self.rangeShade:SetColorTexture(c[1], c[2], c[3], 1)
  if Plain(v) then
    local a = v and 1 or RANGE_FADE
    for _, f in pairs(parts) do f:SetAlpha(a) end
    self.rangeShade:SetAlpha(1) -- (a hidden answer earlier may have left its own alpha on these)
    self.rangeShade:SetShown(not v)
    self.name:SetAlpha(1)
    -- name: crisp full white in range, dark gray out of range (a stark difference)
    if v then self.name:SetTextColor(1, 1, 1, 1) else self.name:SetTextColor(0.35, 0.35, 0.35, 1) end
  else -- hidden in combat: the game picks the alpha
    self.rangeShade:Show()
    for _, f in pairs(parts) do
      if f.SetAlphaFromBoolean then pcall(f.SetAlphaFromBoolean, f, v, 1, RANGE_FADE) else f:SetAlpha(1) end
    end
    self.name:SetTextColor(1, 1, 1)
    self.name:SetAlpha(1) -- the name sits on the bar: it fades with it (no second fade on top)
    if self.rangeShade.SetAlphaFromBoolean then pcall(self.rangeShade.SetAlphaFromBoolean, self.rangeShade, v, 0, 1)
    else self.rangeShade:Hide() end
  end
end

-- Names are cut to fit the name area, no "...": "Firstname Lastname" -> "Firstn"
local UTF8_CHAR = "[%z\1-\127\194-\244][\128-\191]*"
function Row:FitName(name)
  local fs, maxw = self.name, (self.nameMax or NAME_W) - (self.hasRole and ROLE_W or 0)
  if issecretvalue and issecretvalue(name) then self.fitName = nil; fs:SetWidth(maxw); fs:SetText(name); return end -- hidden: let the game truncate
  if self.fitName == name and self.fitW == maxw then return end -- same name, same room: already cut
  self.fitName, self.fitW = name, maxw
  local chars = {}
  for ch in name:gmatch(UTF8_CHAR) do chars[#chars + 1] = ch end
  fs:SetWidth(0) -- measure without truncation
  local n = #chars
  fs:SetText(name)
  while n > 1 and fs:GetStringWidth() > maxw do
    n = n - 1
    fs:SetText(table.concat(chars, "", 1, n))
  end
  fs:SetWidth(maxw)
end
-- HoT icons sit in one column on every self, right after the name area
function Row:PlaceIcons()
  if GridMode() then -- along the bottom of the cell, as many as fit
    local fit = math.max(1, math.floor((self.bar:GetWidth() - 2) / ICON_STEP))
    self.iconFit = fit
    if self.iconClip then
      self.iconClip:ClearAllPoints()
      self.iconClip:SetPoint("BOTTOMLEFT", self.bar, "BOTTOMLEFT", 1, 3)
      self.iconClip:SetWidth(math.min(fit, HotsMax()) * ICON_STEP) -- never more than Max HoTs
    end
    for k, t in ipairs(self.hots) do
      t:ClearAllPoints()
      t:SetPoint("BOTTOMLEFT", self.bar, "BOTTOMLEFT", 1 + (k - 1) * ICON_STEP, 3)
    end
    return
  end
  self.iconFit = nil
  local x = 3 + (self.nameMax or NAME_W) + 3
  if self.iconClip then
    self.iconClip:ClearAllPoints()
    self.iconClip:SetPoint("LEFT", self.bar, "LEFT", x, 0)
  end
  for k, t in ipairs(self.hots) do
    t:ClearAllPoints()
    t:SetPoint("LEFT", self.bar, "LEFT", x + (k - 1) * ICON_STEP, 0)
  end
end
-- Inside one self (box self or raid cell): bar, name area, icon column. Width comes from BOX WIDTH.
-- This row's cell size: members use the shared cell; pets are smaller (narrower and shorter), so
-- they read as pets at a glance. Returns functions, like CellW / CellH.
local PET_W, PET_H = 0.8, 0.7
function Row:CellSize()
  if not self.isPet then return CellW, CellH end
  return function() return math.floor(CellW() * PET_W + 0.5) end,
    function() return math.max(12, math.floor(CellH() * PET_H + 0.5)) end
end
ns.PET_W, ns.PET_H = PET_W, PET_H

function Row:Layout()
  self.fitName, self.rangeV = nil, nil -- sizes or fonts may change: cut the name and fade again
  local ok, e = pcall(function()
    local thr, dot, grid = ThreatOn(), DispelOn() and not self.isPet, GridMode()
    local cellW, cellH = self:CellSize() -- pets: smaller than members
    local w, h
    self.bar:ClearAllPoints()
    self.threat:ClearAllPoints()
    self.dispel:ClearAllPoints()
    self.ccFrame:ClearAllPoints()
    if grid then
      -- GRID cell: threat down the left side; in the bar: name on top, HoT icons along the bottom,
      -- mana under them, dispel dot in the top-right corner, crowd control square bottom-right
      w, h = cellW() - 7, cellH() - 4
      self.bar:SetPoint("TOPLEFT", self.slot, "TOPLEFT", 5, -2)
      self.threat:SetSize(3, h)
      self.threat:SetPoint("LEFT", self.slot, "LEFT", 1, 0)
      self.dispel:SetParent(self.top)
      self.dispel:SetDrawLayer("OVERLAY", 3)
      self.dispel:SetSize(6, 6)
      self.dispel:SetPoint("TOPRIGHT", self.bar, "TOPRIGHT", -1, -1)
      self.ccW = CC_SQ
      self.ccFrame:SetPoint("BOTTOMRIGHT", self.bar, "BOTTOMRIGHT", -1, 3)
    else
      local bw = cellW() + 4
      w, h = bw - 8 - (thr and 6 or 0) - (dot and DOT_ROOM or 0), cellH() - 4 -- taller with crowd control on
      self.bar:SetPoint("LEFT", self.slot, "LEFT", thr and 8 or 2, 0)
      self.threat:SetSize(4, h)
      self.threat:SetPoint("LEFT", self.slot, "LEFT", 2, 0)
      self.dispel:SetParent(self.slot)
      self.dispel:SetDrawLayer("ARTWORK")
      self.dispel:SetSize(8, 8)
      self.dispel:SetPoint("RIGHT", self.slot, "RIGHT", -2, 0)
      -- crowd control icon: under the name (bar start to where the name ends)
      -- always the ~6-letter name area, even when HoTs are off and the name may run longer: a
      -- whole-bar strip stretched the icon into a thin zoomed sliver (TANK preset)
      local nameEnd = 3 + NAME_W + Extra() + 1
      self.ccW = math.min(nameEnd, w)
      self.ccFrame:SetPoint("BOTTOMLEFT", self.bar, "BOTTOMLEFT", 0, 0)
    end
    self.bar:SetSize(w, h)
    self.markerH = math.min(cellH(), 28)
    self:Restyle()
    self.low:SetWidth(w * LOW_STRETCH)
    self.lowGlow:SetWidth(w)
    local dc = ns.DANGER_COLOR
    for _, t in ipairs(self.lowTex) do
      if t.fade then
        local solid, clear = CreateColor(dc[1], dc[2], dc[3], 0.9), CreateColor(dc[1], dc[2], dc[3], 0)
        -- strongest against the bar, fading outward (VERTICAL: bottom color, top color)
        if t.fade == "up" then t:SetGradient("VERTICAL", solid, clear) else t:SetGradient("VERTICAL", clear, solid) end
      else
        t:SetVertexColor(dc[1], dc[2], dc[3], 1)
      end
    end
    self.forecast:SetWidth(w) -- same scale as the health bar
    self.hotFc:SetWidth(w)
    -- a band from the middle of the square icon, so it fills the strip unsquashed
    self.ccFrame:SetSize(self.ccW, grid and CC_SQ or CC_H)
    self.hpText:ClearAllPoints() -- GRID: a bit up, clear of the crowd control square
    self.hpText:SetPoint("RIGHT", self.bar, "RIGHT", -2, grid and 5 or 0)
    -- numbers: a box left of the strip; GRID: over the square icon, on a dark veil
    local numW = (CcTimerStyle() == "numbers" and not grid) and CC_NUM_W or 0
    self.cc:SetPoint("TOPLEFT", numW, 0)
    self.cc:SetAlpha(grid and 1 or 0.65)
    self.ccNumBg:ClearAllPoints()
    if grid then
      self.ccNumBg:SetAllPoints(self.ccFrame)
      self.ccNumBg:SetDrawLayer("OVERLAY", -1) -- veil over the icon, under the number
      self.ccNumBg:SetColorTexture(0, 0, 0, 0.45)
      self.ccCoord = { 0.08, 0.92, 0.08, 0.92 }
    else
      self.ccNumBg:SetPoint("TOPLEFT"); self.ccNumBg:SetPoint("BOTTOMLEFT")
      self.ccNumBg:SetWidth(CC_NUM_W)
      self.ccNumBg:SetDrawLayer("BACKGROUND")
      self.ccNumBg:SetColorTexture(0, 0, 0, 0.75)
      local band = math.min(0.84, 0.84 * CC_H / (self.ccW - numW))
      self.ccCoord = { 0.08, 0.92, 0.5 - band / 2, 0.5 + band / 2 }
    end
    self.cc:SetTexCoord(unpack(self.ccCoord))
    self.name:ClearAllPoints()
    self:PlaceName()
    -- name area: fixed (about 6 letters) when icons follow it, so icons line up; BOX WIDTH adds room.
    -- GRID: the bar's width (minus the dispel corner).
    if grid then self.nameMax = w - 4 - (dot and 7 or 0)
    else self.nameMax = HotsMode() == "off" and (w - 6) or (NAME_W + Extra()) end
    self.name:SetWidth(self.nameMax)
    self:PlaceIcons()
  end)
  if not ok then Report("layout (self): " .. tostring(e)) end
end

-- One self's aura containers (HoT icons + dispel square), for the current settings
function Row:Build()
  local maxn, mode = HotsMax(), HotsMode()
  local hl = BigDefOn()
  local care = PTM_DB and PTM_DB.dispel or {}
  -- Building containers is the expensive part of a settings change (new game frames each time):
  -- skip it when nothing they depend on changed (most settings: size spot, pointer, presets of other parts...)
  local sig = { mode, maxn, tostring(hl), tostring(DispelOn()), tostring(CcOn()), CcTimerStyle(), ns.TimerStyle(),
    tostring(GridMode()), tostring(S.hotsLearned), math.floor(self.ccW or 0), math.floor(self.bar:GetWidth() + 0.5), math.floor(self.bar:GetHeight() + 0.5) }
  for _, k in ipairs(ns.DISPEL_ORDER) do
    local c = DISPEL[k]
    sig[#sig + 1] = (care[k] and "1" or "0") .. string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3])
  end
  sig = table.concat(sig, "|")
  if sig == self.builtSig then return end
  self.builtSig = sig
  -- The game doesn't apply our includeDispelTypes filter (a Disease dot showed with only Curse + Poison
  -- picked), so kinds you didn't pick get a fully transparent color: their dot and box can't be seen.
  local colorMap = {}
  for k, c in pairs(DISPEL) do colorMap[k] = { r = c[1], g = c[2], b = c[3], a = care[k] and 1 or 0 } end
  for _, k in ipairs({ "None", "Enrage", "Bleed" }) do colorMap[k] = { r = 0, g = 0, b = 0, a = 0 } end
  DropContainer(self.iconC); DropContainer(self.dotC); DropContainer(self.ccC)
  self.iconC, self.dotC, self.ccC = nil, nil, nil
  self.boxButtons = {}
  self.ccButtons = {}
  self.iconClip = self.iconClip or CreateFrame("Frame", nil, self.top)
  self.iconClip:SetFrameLevel(self.top:GetFrameLevel() + 1)
  self.iconClip:SetClipsChildren(true) -- extra icons never spill onto the name
  self.iconClip:SetSize(maxn * ICON_STEP, ICON)
  self:PlaceIcons()
  if mode ~= "off" then
    local c = NewContainer(self.iconClip, "TOPLEFT", 1)
    -- Explicit spell-ID lists, not Blizzard's RAID/RAID_IN_COMBAT categories: those don't
    -- know Classic HoTs, so the icons vanished as soon as combat started.
    if hl then
      Group(c, "1pri", "HELPFUL", 1, { includeSpellIDs = PRIORITY_SET }, function(b) InitIcon(b, true) end) -- gold frame
    end
    Group(c, "2mine", "HELPFUL|PLAYER", maxn, { includeSpellIDs = HOT_SET }, function(b) InitIcon(b, false) end)
    if mode == "all" then
      Group(c, "3others", "HELPFUL|!PLAYER", maxn, { includeSpellIDs = HOT_SET }, function(b) InitIcon(b, false) end)
    end
    self.iconC = c
  end
  if DispelOn() and next(care) and not self.isPet then -- pets: no dispel (not part of normal healing)
    self.dotClip = self.dotClip or CreateFrame("Frame", nil, self.slot)
    self.dotClip:SetAllPoints(self.dispel)
    self.dotClip:SetFrameLevel(self.bar:GetFrameLevel() + 2)
    local c = NewContainer(self.dotClip, "TOPLEFT", 1)
    local types = {}
    for k in pairs(care) do types[k] = true end
    -- the dot's button also draws the inner dispel box on the bar (the game colors both)
    self.boxButtons = {}
    Group(c, "dispel", "HARMFUL", 1, { includeDispelTypes = types }, function(b)
      InitDot(b, colorMap, self.bar)
      self.boxButtons[b] = true
    end)
    self.dotC = c
  end
  if CcOn() then -- crowd control: the faded icon strip under the name
    local grid = GridMode()
    local w, h, coord = self.ccW or self.bar:GetWidth(), grid and CC_SQ or CC_H, self.ccCoord or { 0.08, 0.92, 0.08, 0.92 }
    local c = NewContainer(self.ccFrame, "TOPLEFT", 1)
    -- the game's own crowd control category: it refuses spell-ID lists for debuffs on friendly players
    Group(c, "cc", "HARMFUL|CROWD_CONTROL", 1, nil, function(b)
      InitCC(b, w, h, coord, CcTimerStyle() == "numbers", CC_NUM_W, grid)
      -- the game shows/hides this icon itself and won't let us hook it: ns.Timers checks it each tick
      self.ccButtons = self.ccButtons or {}
      self.ccButtons[b] = true
    end)
    self.ccC = c
  end
  self:Bind()
end

-- Point a self's containers at its unit (or nothing, in TEST mode / empty slot)
-- Two stacked boxes while crowd-controlled: name in the top half, CC strip under it.
-- Otherwise the name sits in the middle as usual.
-- Self-check: a CC icon of ours must sit on its own row. If not, reported once per row to Debug's error
-- list, with where it was and whose it was.
local function CheckCCSpot(row, b)
  if row.ccStray then return end
  local ok, l, t, sl, sr, st, sb = pcall(function()
    return b:GetLeft(), b:GetTop(), row.slot:GetLeft(), row.slot:GetRight(), row.slot:GetTop(), row.slot:GetBottom()
  end)
  if not ok or not (l and t and sl and sr and st and sb) then return end
  local s1, s2 = b:GetEffectiveScale(), row.slot:GetEffectiveScale()
  local x, y = l * s1, t * s1
  if x < sl * s2 - 8 or x > sr * s2 + 8 or y > st * s2 + 8 or y < sb * s2 - 8 then
    row.ccStray = true
    Report(("CC icon away from its row: icon at %d,%d (screen px), row %s at %d,%d; parent %s, shown %s"):format(
      x, y, tostring(row.curUnit or (row.isCell and "raid cell" or "box row")), sl * s2, st * s2,
      tostring(b:GetParent() and (b:GetParent():GetName() or "unnamed")), tostring(b:IsShown())))
  end
end
function Row:UpdateCCSpot()
  local on = self.cc:IsShown()
  for b in pairs(self.ccButtons or {}) do
    local ok, v = pcall(b.IsVisible, b)
    if ok and Plain(v) and v then on = true; pcall(CheckCCSpot, self, b) end
  end
  if on == self.ccShown then return end
  self.ccShown = on
  self:PlaceName()
end

-- The role icon's picture: the game's tiny role atlas, else the old role sheet (clients without that atlas)
local ROLE_ART = {
  TANK = { "roleicon-tiny-tank", 0, 19 / 64, 22 / 64, 41 / 64 },
  HEALER = { "roleicon-tiny-healer", 20 / 64, 39 / 64, 1 / 64, 20 / 64 },
}
function Row:SetRole(role)
  local art = ROLE_ART[role]
  if art and role ~= self.roleArt then
    self.roleArt = role
    local t = self.roleIcon
    if not (t.SetAtlas and t:SetAtlas(art[1])) then
      t:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
      t:SetTexCoord(art[2], art[3], art[4], art[5])
    end
  end
  local on = art ~= nil
  if on ~= self.hasRole then self.hasRole = on; self:PlaceName() end
  self.roleIcon:SetShown(on)
end

-- Name spot: after the role icon (tanks, healers), and up in the top half while crowd-controlled
function Row:PlaceName()
  if GridMode() then -- GRID: name along the top of the cell (the CC strip has its own row)
    local x = 2 + (self.hasRole and ROLE_W or 0)
    self.name:ClearAllPoints()
    self.name:SetPoint("TOPLEFT", self.bar, "TOPLEFT", x, -2)
    self.roleIcon:ClearAllPoints()
    self.roleIcon:SetPoint("TOPLEFT", self.bar, "TOPLEFT", 1, -1)
    return
  end
  local x, y = 3 + (self.hasRole and ROLE_W or 0), self.ccShown and NAME_UP or 0
  self.name:ClearAllPoints()
  self.name:SetPoint("LEFT", self.bar, "LEFT", x, y)
  self.roleIcon:ClearAllPoints()
  self.roleIcon:SetPoint("LEFT", self.bar, "LEFT", 1, y)
end

-- Healers' mana, redrawn every tick like the heal forecast (may be hidden: passed straight to the bar)
function Row:UpdatePower()
  if not (self.manaOn and self.bar:IsShown()) then self.mana:Hide(); return end
  local ok = true
  if self.fakeMana then
    self.mana:SetMinMaxValues(0, 100)
    self.mana:SetValue(self.fakeMana)
  elseif self.curUnit then
    ok = pcall(function()
      self.mana:SetMinMaxValues(0, UnitPowerMax(self.curUnit, 0))
      self.mana:SetValue(UnitPower(self.curUnit, 0))
    end)
  else ok = false end
  self.mana:SetShown(ok)
end

-- who a unit is right now, or nil when the game hides it
local function PlainGUID(unit)
  local ok, g = pcall(UnitGUID, unit)
  return ok and Plain(g) and g or nil
end
function Row:Bind()
  if not self or not S.USE_CONTAINERS then return end
  local unit = self.slot:GetAttribute("unit")
  if S.testing or not unit then unit = "none" end
  -- Grid2's rule (its "non-visible units displaying all auras" fix): a container tied to a unit the
  -- game can't see (other part of the dungeon, too far, loading) shows EVERY unit's auras, enemies too.
  -- So a container only follows its unit while UnitIsVisible says yes; otherwise it's off and at "none".
  -- Row:CheckVis (each timer tick) re-binds when that changes. Same order as Grid2.
  local vis = unit ~= "none" and AuraVisible(unit)
  self.auraUnit, self.auraVis, self.auraGUID = unit, vis, unit ~= "none" and PlainGUID(unit) or nil
  for _, k in ipairs({ "iconC", "dotC", "ccC" }) do -- keys, not a list of frames: a nil must not end the loop
    local c = self[k]
    if c then
      if vis then
        if c:GetUnit() ~= unit then c:SetUnit(unit) else c:UpdateAllAuras() end
        c:SetShown(true)
        c:SetEnabled(true)
      else
        c:SetEnabled(false)
        c:SetShown(false)
        c:SetUnit("none")
      end
    end
  end
end

-- each tick: did the unit come into / go out of sight for auras? (cheap; re-binds only on a change)
function Row:CheckVis()
  if not S.USE_CONTAINERS or not (self.iconC or self.dotC or self.ccC) then return end
  local unit = self.slot:GetAttribute("unit")
  if S.testing or not unit then unit = "none" end
  local vis = unit ~= "none" and AuraVisible(unit)
  if unit ~= self.auraUnit or vis ~= self.auraVis then self:Bind() end
end

-- Own-HoT segment, redrawn every tick so it shrinks smoothly. The incoming-heals segment starts
-- where it ends (or at the health's end when there's none).
function Row:UpdateForecast()
  -- order after the health: heals being cast first (they land soon), then your HoTs (still to tick)
  local v
  if self.bar:IsShown() and ForecastOn() then
    if self.fakeHot then v = self.fakeHot elseif self.curUnit then v = HotRemaining(self.curUnit) end
  end
  local healthEnd = self.bar:GetStatusBarTexture()
  if not self.fcPlaced then -- the cast part always starts at the end of the health
    self.fcPlaced = true
    self.forecast:ClearAllPoints()
    self.forecast:SetPoint("TOPLEFT", healthEnd, "TOPRIGHT")
    self.forecast:SetPoint("BOTTOMLEFT", healthEnd, "BOTTOMRIGHT")
  end
  local castTo = self.forecast:IsShown() and self.forecast:GetStatusBarTexture() or nil
  if self.castTo ~= castTo then
    self.castTo = castTo
    self.castShade:ClearAllPoints()
    if castTo then
      self.castShade:SetPoint("TOPLEFT", healthEnd, "TOPRIGHT")
      self.castShade:SetPoint("BOTTOMRIGHT", castTo, "BOTTOMRIGHT")
    end
  end
  self.castShade:SetShown(castTo ~= nil)
  -- your HoTs: from the end of the cast heals (or of the health)
  local from = castTo or healthEnd
  if self.hotFrom ~= from then
    self.hotFrom = from
    self.hotFc:ClearAllPoints()
    self.hotFc:SetPoint("TOPLEFT", from, "TOPRIGHT")
    self.hotFc:SetPoint("BOTTOMLEFT", from, "BOTTOMRIGHT")
  end
  local on = v and v > 0 and pcall(function()
    self.hotFc:SetMinMaxValues(0, self.curMax)
    self.hotFc:SetValue(v)
  end)
  self.hotFc:SetShown(on and true or false)
  local hotTo = on and self.hotFc:GetStatusBarTexture() or nil
  if self.hotTo ~= hotTo or self.hotShadeFrom ~= from then
    self.hotTo, self.hotShadeFrom = hotTo, from
    self.hotShade:ClearAllPoints()
    if hotTo then
      self.hotShade:SetPoint("TOPLEFT", from, "TOPRIGHT")
      self.hotShade:SetPoint("BOTTOMRIGHT", hotTo, "BOTTOMRIGHT")
    end
  end
  self.hotShade:SetShown(hotTo ~= nil)
end

-- A member who is offline (pets and TEST samples never are; a hidden answer counts as online)
local function Offline(unit, fake, isPet)
  if fake or isPet or not unit then return false end
  local ok, on = pcall(UnitIsConnected, unit)
  return ok and Plain(on) and on == false
end
ns.frames.Offline = Offline
-- Draw one self (box self, raid cell or TEST preview cell). unit: a real unit or nil.
-- fake: a TEST entry {name, CLASS, hp%, icons, dispel, threat%} or nil. seed varies test timers.
function Row:Draw(unit, fake, pickSel, seed)
  local mode, maxn = HotsMode(), HotsMax()
  local thr, dot, ccOnSet = ThreatOn(), DispelOn() and not self.isPet, CcOn()
  local name, class, hp, max, selected, hots, kinds, threat, npri, exps, durs, incoming, cc, role, fakeMana
  if fake then
    name, class, hp, max = fake[1], fake[2], fake[3], 100
    threat = fake[6] and ThreatPctColor(fake[6])
    -- test icons: "path" or { "path", true } for a priority buff
    hots, npri = {}, 0
    local hl = BigDefOn()
    -- HoTs: MINE shows only the ones your class casts (big defensives first, from anyone, still show)
    local owner, me = PTM_TestGroups.hotClass or {}, select(2, UnitClass("player"))
    local nMine = 0
    for _, h in ipairs(fake[4] or {}) do if hl and type(h) == "table" then npri = npri + 1; hots[npri] = h[1] end end
    for _, h in ipairs(fake[4] or {}) do
      if not (hl and type(h) == "table") then
        local path = type(h) == "table" and h[1] or h
        local mine = owner[path] == me
        if mine then nMine = nMine + 1 end
        if mode ~= "mine" or mine then hots[#hots + 1] = path end
      end
    end
    exps = {}
    for k in ipairs(hots) do exps[k] = -(5 + (seed * 3 + k * 4) % 13) end -- negative = looping test timer
    kinds = type(fake[5]) == "string" and { [fake[5]] = true } or {}
    if type(fake[5]) == "table" then for _, k in ipairs(fake[5]) do kinds[k] = true end end
    selected = pickSel
    self.fakeHot = nMine > 0 and math.min(100 - hp, 9 * nMine) or nil -- fake forecast: YOUR HoTs only
    incoming = hp < 60 and 10 or nil -- fake incoming cast
    if fake[7] then cc = { fake[7], -(8 + seed % 5) } end -- looping test crowd control
    role, fakeMana = fake[8], fake[9] or 70
    self.fakeFar = fake[10] and true or false -- TEST: this sample member is out of range
  elseif not S.testing and unit and UnitExists(unit) then
    self.fakeHot, self.fakeFar = nil, nil
    name, class = UnitName(unit), select(2, UnitClass(unit))
    -- health can be hidden from addons: pass it straight to the bar, no math
    hp, max = UnitHealth(unit), UnitHealthMax(unit)
    selected = UnitIsUnit(unit, "target")
    if not Plain(selected) then selected = false end
    if (dot or ccOnSet or mode ~= "off") and not S.USE_CONTAINERS then
      local ok, h, k, _, ex, du, c = pcall(Scan, unit)
      if ok then hots, kinds, exps, durs, cc = h, k, ex, du, c end
    end
    if thr then threat = ThreatColor(unit) end
    if UnitGetIncomingHeals then incoming = UnitGetIncomingHeals(unit) end -- may be hidden: no math
    role = Role(unit)
  end
  local shown = type(name) ~= "nil" -- type(): safe even for a value the game hides
  self:SetRole(shown and RolesOn() and (role == "TANK" or role == "HEALER") and role or nil) -- Priority role
  self.manaOn = shown and ManaOn() and role == "HEALER" or false
  self.fakeMana = fake and fakeMana or nil
  self.bar:SetShown(shown)
  if not shown then self.hpText:Hide(); for _, t in ipairs(self.dispelBox) do t:Hide() end; for _, t in ipairs(self.threatBox) do t:Hide() end; self.low:Hide(); self.forecast:Hide(); self.hotFc:Hide(); self.hotShade:Hide(); self.castShade:Hide(); self.curUnit, self.curGUID, self.fakeHot, self.fakeFar, self.offline = nil, nil, nil, nil, nil end
  self.threat:SetShown(shown and thr)
  self.dispel:SetShown(shown and dot and (not GridMode() or DotKind(kinds) ~= nil)) -- GRID: no gray corner square
  -- Lab: target member = BOX puts the gold edge box here instead (the Designer preview always shows the pointer)
  self.ring:SetShown(shown and selected and (self.isPreview or not ns.Redesign()) and true or false)
  ns.styles.TestClick(self.ring, S.testing)
  if shown then
    local c = CLASS_COLOR[class] or RAID_CLASS_COLORS[class] or { r = 0.7, g = 0.7, b = 0.7 }
    if self.isPet then local pc = ns.PET_COLOR; c = { r = pc[1], g = pc[2], b = pc[3] } end -- pets: green
    self.bar:SetMinMaxValues(0, max)
    self.bar:SetValue(hp)
    local fcOn = ForecastOn() and type(incoming) ~= "nil" -- may be hidden: type() never compares it
    if fcOn then
      fcOn = pcall(function()
        self.forecast:SetMinMaxValues(0, max)
        self.forecast:SetValue(incoming)
      end)
    end
    self.forecast:SetShown(fcOn)
    self.curUnit, self.curMax = (not fake) and unit or nil, max
    self.curGUID = not fake and unit and PlainGUID(unit) or nil -- to redraw just this member (Main.lua)
    -- someone else took this spot under the same unit id (a leaver mid-fight): show their auras, not the old ones
    if self.curGUID and self.auraUnit == unit and self.auraGUID ~= self.curGUID then self:Bind() end
    self:UpdateForecast()
    self:UpdatePower()
    -- inner boxes: dispel (drawn here in TEST / without containers) and threat
    local dk = dot and DotKind(kinds)
    local dc = dk and DISPEL[dk]
    for _, t in ipairs(self.dispelBox) do
      if dc then t:SetVertexColor(dc[1], dc[2], dc[3], 1) end
      t:SetShown(dc and true or false)
    end
    -- the edge box is only ever your target (gold, when TARGET ARROW gives the member the BOX). Threat shows
    -- only on the strip at the front of the row, never on the bar's edge.
    local tbox = ns.Redesign() and selected and not self.isPreview and true or false
    -- dispel box: just inside the gold box while that's on the edge (lines are 2px), else out on the edge
    local inset = tbox and 2 or 0
    if self.dispelInset ~= inset then self.dispelInset = inset; PlaceBox(self.dispelBox, inset) end
    -- healers' mana: up and in by the same 2px, so the gold box's bottom line (drawn over it) doesn't hide it
    if self.manaInset ~= inset then
      self.manaInset = inset
      self.mana:ClearAllPoints()
      self.mana:SetPoint("BOTTOMLEFT", inset, inset)
      self.mana:SetPoint("BOTTOMRIGHT", -inset, inset)
    end
    for b in pairs(self.boxButtons or {}) do
      if b.box and b.inset ~= inset then pcall(PlaceDotBox, b, inset) end
    end
    for _, t in ipairs(self.threatBox) do -- (the textures keep their old name: they were the threat box)
      local bc = ns.BOX_COLOR -- color key "box" (gold), the same as the selected-group box
      t:SetVertexColor(bc[1], bc[2], bc[3], 1)
      t:SetShown(tbox)
    end
    -- health number: the game prints it (it may be hidden from us)
    local hm = HpTextMode()
    local hpOn = hm ~= "off" and pcall(function()
      if fake then
        if hm == "pct" then self.hpText:SetFormattedText("%d%%", hp)
        else self.hpText:SetText(AbbreviateNumbers(hp * 42)) end -- fake max health 4200
      elseif hm == "pct" then
        self.hpText:SetFormattedText("%.0f%%", UnitHealthPercent(unit, false, CurveConstants.ScaleTo100))
      else
        self.hpText:SetText(AbbreviateNumbers(hp))
      end
    end)
    self.offline = Offline(unit, fake, self.isPet)
    if self.offline then self.hpText:SetText(GridMode() and "off" or "offline"); hpOn = true end
    self.hpText:SetShown(hpOn and true or false)
    local dead = not fake and UnitIsDeadOrGhost(unit)
    if not Plain(dead) then dead = false end
    local lowOn = LowHpOn() and not dead and not self.offline and pcall(function()
      self.low:SetMinMaxValues(0, hp) -- hp may be hidden: the bar takes it, Lua never compares it
      self.low:SetValue(max * LOW_PCT)
    end)
    self.low:SetShown(lowOn and true or false)
    local w = LIGHTEN[class] or 0.4 -- class color blended toward white: soft, modern look
    self.bar:SetStatusBarColor(c.r + (1 - c.r) * w, c.g + (1 - c.g) * w, c.b + (1 - c.b) * w)
    self.name:SetTextColor(1, 1, 1) -- white, with a dark shadow so it reads on bright bars and CC icons
    if Plain(name) then name = name:gsub("%-.*", "") end -- drop "-Realm"
    self:FitName(name)
    local tc = threat or OFF
    if not pcall(self.threat.SetColorTexture, self.threat, tc[1], tc[2], tc[3]) then
      self.threat:SetColorTexture(unpack(OFF))
    end
    self.dispel:SetColorTexture(unpack(DISPEL[DotKind(kinds) or ""] or OFF)) -- gray = nothing to dispel
  end
  -- drawn crowd control (containers draw their own); the swipe is set in ns.Timers
  local ccOn = shown and ccOnSet and cc ~= nil and pcall(self.cc.SetTexture, self.cc, cc[1])
  self.cc:SetShown(ccOn and true or false)
  self.cc.exp, self.cc.dur = ccOn and cc[2] or nil, ccOn and cc[3] or nil
  if not ccOn then self.cc.cd:Hide(); self.ccNum:Hide() end
  self.ccNumBg:SetShown(ccOn and CcTimerStyle() == "numbers" or false)
  self:UpdateCCSpot()
  for k, tex in ipairs(self.hots) do
    if shown and mode ~= "off" and k <= math.min(maxn, self.iconFit or maxn) and hots and hots[k] ~= nil and pcall(tex.SetTexture, tex, hots[k]) then
      tex:Show()
      tex.exp = exps and exps[k]
      tex.dur = durs and durs[k]
    else
      tex:Hide()
      tex.gold:Hide()
      tex.exp = nil
      tex.cd:Hide()
    end
  end
  self.rangeV = nil -- the draw reset the name color: apply the range look again
  self:UpdateRange()
end

-- exports
ns.Row = Row
