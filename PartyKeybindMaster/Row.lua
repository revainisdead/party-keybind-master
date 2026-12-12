-- Party Keybind Master: Row (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local Report, MINI_W, Extra, NAME_W, DISPEL, MAX_ICON = ns.Report, ns.MINI_W, ns.Extra, ns.NAME_W, ns.DISPEL, ns.MAX_ICON
local ICON, ICON_STEP, TIMER_SIZE, DOT_ROOM, ThreatPctColor, OFF = ns.ICON, ns.ICON_STEP, ns.TIMER_SIZE, ns.DOT_ROOM, ns.ThreatPctColor, ns.OFF
local IndicatorsOn, HotsMode, HotsMax, ForecastOn, Plain, PRIORITY_SET = ns.IndicatorsOn, ns.HotsMode, ns.HotsMax, ns.ForecastOn, ns.Plain, ns.PRIORITY_SET
local HOT_SET, ThreatColor, Scan, DotKind, InitIcon, InitDot = ns.HOT_SET, ns.ThreatColor, ns.Scan, ns.DotKind, ns.InitIcon, ns.InitDot
local NewContainer, Group, DropContainer, HotRemaining = ns.NewContainer, ns.Group, ns.DropContainer, ns.HotRemaining

-- One row's visuals on a unit button (the box rows and every raid frame cell use this):
-- threat strip, health bar with heal forecast, name, HoT icons, dispel square, target outline.
local function MakeRow(slot)
  local row = { slot = slot, hots = {} }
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
  -- layers, bottom to top: dark back (slot) < heal forecast < health fill, name, icons (bar)
  local back = slot:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints(bar)
  back:SetColorTexture(0.12, 0.12, 0.12, 1)
  local fcClip = CreateFrame("Frame", nil, slot)
  fcClip:SetAllPoints(bar)
  fcClip:SetClipsChildren(true) -- overhealing stops at the bar's end
  fcClip:SetFrameLevel(slot:GetFrameLevel() + 1)
  bar:SetFrameLevel(slot:GetFrameLevel() + 2)
  local name = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  name:SetPoint("LEFT", bar, "LEFT", 3, 0)
  name:SetJustifyH("LEFT")
  name:SetWordWrap(false)
  name:SetShadowOffset(0, 0)
  row.bar, row.name = bar, name
  -- Heal forecast, after current health: first YOUR HoTs' remaining healing (bright green, our
  -- own math), then the game's incoming heals (pale green; may be hidden, the bar draws it).
  local hf = CreateFrame("StatusBar", nil, fcClip)
  hf:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  hf:SetStatusBarColor(0.2, 1, 0.3, 0.75)
  hf:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPRIGHT")
  hf:SetPoint("BOTTOMLEFT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
  hf:Hide()
  row.hotFc = hf
  local fc = CreateFrame("StatusBar", nil, fcClip)
  fc:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  fc:SetStatusBarColor(0.7, 1, 0.7, 0.4)
  fc:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPRIGHT")
  fc:SetPoint("BOTTOMLEFT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
  fc:Hide()
  row.forecast = fc
  row.dispel = slot:CreateTexture(nil, "ARTWORK") -- dispel square, after the bar on the dark background
  row.dispel:SetSize(8, 8)
  row.dispel:SetPoint("RIGHT", slot, "RIGHT", -2, 0)
  for k = 1, MAX_ICON do
    local t = bar:CreateTexture(nil, "OVERLAY", nil, 1)
    t:SetSize(ICON, ICON)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t:Hide()
    t.gold = bar:CreateTexture(nil, "OVERLAY", nil, 0) -- gold frame = priority buff
    t.gold:SetPoint("TOPLEFT", t, -1, 1)
    t.gold:SetPoint("BOTTOMRIGHT", t, 1, -1)
    t.gold:SetColorTexture(1, 0.82, 0, 1)
    t.gold:Hide()
    -- seconds left, drawn on the icon; yellow then red as it runs out (refresh soon!)
    t.timer = bar:CreateFontString(nil, "OVERLAY")
    t.timer:SetFont(STANDARD_TEXT_FONT, TIMER_SIZE, "OUTLINE")
    t.timer:SetPoint("CENTER", t, "CENTER", 1, 0)
    t.timer:SetDrawLayer("OVERLAY", 7)
    t.cd = CreateFrame("Cooldown", nil, bar, "CooldownFrameTemplate") -- clock swipe style
    t.cd:SetAllPoints(t)
    t.cd:SetDrawEdge(false)
    t.cd:SetHideCountdownNumbers(true)
    t.cd:SetReverse(true) -- starts clear, darkens clockwise as it runs out
    t.cd:Hide()
    row.hots[k] = t
  end
  -- selected = green outline drawn on top of everything in the row
  local ring = CreateFrame("Frame", nil, slot)
  ring:SetAllPoints(slot)
  ring:SetFrameLevel(slot:GetFrameLevel() + 5)
  local function Edge(p1, p2, w, h)
    local t = ring:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(0, 1, 0, 1)
    t:SetPoint(p1); t:SetPoint(p2)
    if w then t:SetWidth(w) else t:SetHeight(h) end
  end
  Edge("TOPLEFT", "TOPRIGHT", nil, 2); Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
  Edge("TOPLEFT", "BOTTOMLEFT", 2); Edge("TOPRIGHT", "BOTTOMRIGHT", 2)
  ring:Hide()
  row.ring = ring
  return row
end
-- Names are cut to fit the name area, no "...": "Firstname Lastname" -> "Firstn"
local UTF8_CHAR = "[%z\1-\127\194-\244][\128-\191]*"
local function FitName(row, name)
  local fs, maxw = row.name, row.nameMax or NAME_W
  if issecretvalue and issecretvalue(name) then fs:SetWidth(maxw); fs:SetText(name); return end -- hidden: let the game truncate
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
-- HoT icons sit in one column on every row, right after the name area
local function PlaceIcons(row)
  local x = 3 + (row.nameMax or NAME_W) + 3
  if row.iconClip then
    row.iconClip:ClearAllPoints()
    row.iconClip:SetPoint("LEFT", row.bar, "LEFT", x, 0)
  end
  for k, t in ipairs(row.hots) do
    t:ClearAllPoints()
    t:SetPoint("LEFT", row.bar, "LEFT", x + (k - 1) * ICON_STEP, 0)
  end
end
-- Inside one row (box row or raid cell): bar, name area, icon column. Width comes from BOX WIDTH.
local function LayoutRow(row)
  local ok, e = pcall(function()
    local on, bw = IndicatorsOn(), MINI_W + Extra()
    local w = on and (bw - 8 - 6 - DOT_ROOM) or bw - 8
    row.bar:ClearAllPoints()
    row.bar:SetSize(w, 16)
    row.forecast:SetWidth(w) -- same scale as the health bar
    row.hotFc:SetWidth(w)
    row.bar:SetPoint("LEFT", row.slot, "LEFT", on and 8 or 2, 0)
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", row.bar, "LEFT", 3, 0)
    -- name area: fixed (about 6 letters) when icons follow it, so icons line up; BOX WIDTH adds room
    row.nameMax = HotsMode() == "off" and (w - 6) or (NAME_W + Extra())
    row.name:SetWidth(row.nameMax)
    PlaceIcons(row)
  end)
  if not ok then Report("layout (row): " .. tostring(e)) end
end

-- (Re)build every row's containers for the current settings. Cheap; runs on settings changes.
local BindRow -- below
-- One row's aura containers (HoT icons + dispel square), for the current settings
local function BuildRow(row)
  local maxn, mode = HotsMax(), HotsMode()
  local hl = PKM_DB and PKM_DB.priorityBuffs
  local care = PKM_DB and PKM_DB.dispel or {}
  local colorMap = {}
  for k, c in pairs(DISPEL) do colorMap[k] = { r = c[1], g = c[2], b = c[3], a = 1 } end
  DropContainer(row.iconC); DropContainer(row.dotC)
  row.iconC, row.dotC = nil, nil
  row.iconClip = row.iconClip or CreateFrame("Frame", nil, row.bar)
  row.iconClip:SetClipsChildren(true) -- extra icons never spill onto the name
  row.iconClip:SetSize(maxn * ICON_STEP, ICON)
  PlaceIcons(row)
  if mode ~= "off" then
    local c = NewContainer(row.iconClip, "TOPLEFT", 1)
    -- Explicit spell-ID lists, not Blizzard's RAID/RAID_IN_COMBAT categories: those don't
    -- know Classic HoTs, so the icons vanished as soon as combat started.
    if hl then
      Group(c, "1pri", "HELPFUL", 1, { includeSpellIDs = PRIORITY_SET }, function(b) InitIcon(b, false) end)
    end
    Group(c, "2mine", "HELPFUL|PLAYER", maxn, { includeSpellIDs = HOT_SET }, function(b) InitIcon(b, false) end)
    if mode == "all" then
      Group(c, "3others", "HELPFUL|!PLAYER", maxn, { includeSpellIDs = HOT_SET }, function(b) InitIcon(b, false) end)
    end
    row.iconC = c
  end
  if IndicatorsOn() and next(care) then
    row.dotClip = row.dotClip or CreateFrame("Frame", nil, row.slot)
    row.dotClip:SetAllPoints(row.dispel)
    row.dotClip:SetFrameLevel(row.bar:GetFrameLevel() + 2)
    local c = NewContainer(row.dotClip, "TOPLEFT", 1)
    local types = {}
    for k in pairs(care) do types[k] = true end
    Group(c, "dispel", "HARMFUL", 1, { includeDispelTypes = types }, function(b) InitDot(b, colorMap) end)
    row.dotC = c
  end
  BindRow(row)
end

-- Point a row's containers at its unit (or nothing, in TEST mode / empty slot)
BindRow = function(row)
  if not row or not S.USE_CONTAINERS then return end
  local unit = row.slot:GetAttribute("unit")
  if S.testing or not unit then unit = "none" end
  for _, c in ipairs({ row.iconC, row.dotC }) do
    if c then
      if c:GetUnit() ~= unit then c:SetUnit(unit) else c:UpdateAllAuras() end
      c:SetShown(unit ~= "none")
      c:SetEnabled(unit ~= "none")
    end
  end
end

-- Own-HoT segment, redrawn every tick so it shrinks smoothly. The incoming-heals segment starts
-- where it ends (or at the health's end when there's none).
local function UpdateHotForecast(row)
  local v
  if row.bar:IsShown() and IndicatorsOn() and ForecastOn() then
    if row.fakeHot then v = row.fakeHot elseif row.curUnit then v = HotRemaining(row.curUnit) end
  end
  local on = v and v > 0 and pcall(function()
    row.hotFc:SetMinMaxValues(0, row.curMax)
    row.hotFc:SetValue(v)
  end)
  row.hotFc:SetShown(on and true or false)
  local from = on and row.hotFc:GetStatusBarTexture() or row.bar:GetStatusBarTexture()
  if row.fcFrom ~= from then
    row.fcFrom = from
    row.forecast:ClearAllPoints()
    row.forecast:SetPoint("TOPLEFT", from, "TOPRIGHT")
    row.forecast:SetPoint("BOTTOMLEFT", from, "BOTTOMRIGHT")
  end
end

-- Draw one row (box row, raid cell or TEST preview cell). unit: a real unit or nil.
-- fake: a TEST entry {name, CLASS, hp%, icons, dispel, threat%} or nil. seed varies test timers.
local function DrawRow(row, unit, fake, pickSel, seed)
  local mode, maxn, ind = HotsMode(), HotsMax(), IndicatorsOn()
  local name, class, hp, max, selected, hots, kinds, threat, npri, exps, durs, incoming
  if fake then
    name, class, hp, max = fake[1], fake[2], fake[3], 100
    threat = fake[6] and ThreatPctColor(fake[6])
    -- test icons: "path" or { "path", true } for a priority buff
    hots, npri = {}, 0
    local hl = PKM_DB and PKM_DB.priorityBuffs
    for _, h in ipairs(fake[4] or {}) do if hl and type(h) == "table" then npri = npri + 1; hots[npri] = h[1] end end
    for _, h in ipairs(fake[4] or {}) do
      if not (hl and type(h) == "table") then hots[#hots + 1] = type(h) == "table" and h[1] or h end
    end
    exps = {}
    for k in ipairs(hots) do exps[k] = -(5 + (seed * 3 + k * 4) % 13) end -- negative = looping test timer
    kinds = type(fake[5]) == "string" and { [fake[5]] = true } or {}
    if type(fake[5]) == "table" then for _, k in ipairs(fake[5]) do kinds[k] = true end end
    selected = pickSel
    row.fakeHot = fake[4] and #fake[4] > 0 and math.min(100 - hp, 9 * #fake[4]) or nil -- fake HoT forecast
    incoming = hp < 60 and 10 or nil -- fake incoming cast
  elseif not S.testing and unit and UnitExists(unit) then
    row.fakeHot = nil
    name, class = UnitName(unit), select(2, UnitClass(unit))
    -- health can be hidden from addons: pass it straight to the bar, no math
    hp, max = UnitHealth(unit), UnitHealthMax(unit)
    selected = UnitIsUnit(unit, "target")
    if not Plain(selected) then selected = false end
    if (ind or mode ~= "off") and not S.USE_CONTAINERS then
      local ok, h, k, _, ex, du = pcall(Scan, unit)
      if ok then hots, kinds, exps, durs = h, k, ex, du end
    end
    if ind then threat = ThreatColor(unit) end
    if UnitGetIncomingHeals then incoming = UnitGetIncomingHeals(unit) end -- may be hidden: no math
  end
  local shown = name ~= nil
  row.bar:SetShown(shown)
  if not shown then row.forecast:Hide(); row.hotFc:Hide(); row.curUnit, row.fakeHot = nil, nil end
  row.threat:SetShown(shown and ind)
  row.dispel:SetShown(shown and ind)
  row.ring:SetShown(shown and selected and true or false)
  if shown then
    local c = RAID_CLASS_COLORS[class] or { r = 0.7, g = 0.7, b = 0.7 }
    row.bar:SetMinMaxValues(0, max)
    row.bar:SetValue(hp)
    local fcOn = ind and ForecastOn() and incoming ~= nil
    if fcOn then
      fcOn = pcall(function()
        row.forecast:SetMinMaxValues(0, max)
        row.forecast:SetValue(incoming)
      end)
    end
    row.forecast:SetShown(fcOn)
    row.curUnit, row.curMax = (not fake) and unit or nil, max
    UpdateHotForecast(row)
    row.bar:SetStatusBarColor(c.r * 0.6 + 0.4, c.g * 0.6 + 0.4, c.b * 0.6 + 0.4)
    row.name:SetTextColor(c.r * 0.3, c.g * 0.3, c.b * 0.3)
    if Plain(name) then name = name:gsub("%-.*", "") end -- drop "-Realm"
    FitName(row, name)
    local tc = threat or OFF
    if not pcall(row.threat.SetColorTexture, row.threat, tc[1], tc[2], tc[3]) then
      row.threat:SetColorTexture(unpack(OFF))
    end
    row.dispel:SetColorTexture(unpack(DISPEL[DotKind(kinds) or ""] or OFF)) -- gray = nothing to dispel
  end
  for k, tex in ipairs(row.hots) do
    if shown and mode ~= "off" and k <= maxn and hots and hots[k] ~= nil and pcall(tex.SetTexture, tex, hots[k]) then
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
end

-- exports
ns.MakeRow, ns.LayoutRow, ns.BindRow, ns.BuildRow = MakeRow, LayoutRow, BindRow, BuildRow
ns.UpdateHotForecast, ns.DrawRow = UpdateHotForecast, DrawRow
