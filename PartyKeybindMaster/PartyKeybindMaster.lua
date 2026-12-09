local DEFAULTS = { up = "`", down = "SHIFT-`" }
local testing, picked = false, nil
local lastErr
local function Report(e) -- show a copyable error in chat instead of silently breaking
  if e ~= lastErr then
    lastErr = e
    print("|cffff5555PKM error:|r " .. tostring(e))
  end
end

local cycle = CreateFrame("Button", "PKMNext", UIParent, "SecureHandlerClickTemplate")
cycle:RegisterForClicks("AnyDown")

local buttons = {}
for i = 1, 5 do
  local b = CreateFrame("Button", "PKM" .. i, UIParent, "SecureActionButtonTemplate")
  b:RegisterForClicks("AnyUp", "AnyDown")
  b:SetAttribute("type", "target")
  b:SetAttribute("useOnKeyDown", false) -- lets a "/click PKM1" macro work
  SecureHandlerSetFrameRef(cycle, "b" .. i, b)
  b:HookScript("PostClick", function()
    if testing then picked = i; PKM_Show() end
  end)
  buttons[i] = b
end

-- Runs in the secure environment, so it works in combat
cycle:SetAttribute("_onclick", [[
  local g = self:GetAttribute("group") or 1
  local step = 1
  if button == "RightButton" then step = -1 end
  for n = 1, 8 do
    g = (g - 1 + step) % 8 + 1
    if self:GetAttribute("has" .. g) then break end
  end
  for i = 1, 5 do
    self:GetFrameRef("b" .. i):SetAttribute("unit", self:GetAttribute("g" .. g .. "u" .. i))
  end
  self:SetAttribute("group", g)
]])

local MINI_W = 126
local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(MINI_W, 118)
box:SetPoint("CENTER", -300, 0)
local bg = box:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.7)
local header = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
header:SetPoint("TOP", 0, -3)

-- Per row: threat strip, dispel dot, health bar (name on the left, HoT icons on the right)
local DISPEL = { Curse = { 0.7, 0.3, 1 }, Magic = { 0.2, 0.5, 1 }, Disease = { 0.8, 0.45, 0.1 } }
local DISPEL_ORDER = { "Curse", "Magic", "Disease" }
local MAX_ICON = 5
local THREAT = { [1] = { 1, 1, 0 }, [2] = { 1, 0.5, 0 }, [3] = { 1, 0, 0 } }
local OFF = { 0.15, 0.15, 0.15 }

local rows = {}
for i = 1, 5 do
  local slot = CreateFrame("Frame", nil, box)
  slot:SetSize(MINI_W - 4, 20)
  slot:SetPoint("TOP", 0, -15 - (i - 1) * 20)
  local row = { slot = slot, hots = {} }
  slot:SetScript("OnMouseDown", function() -- TEST mode: click a row to select it
    if testing then picked = i; PKM_Show() end
  end)
  row.threat = slot:CreateTexture(nil, "ARTWORK")
  row.threat:SetSize(4, 16)
  row.threat:SetPoint("LEFT", slot, "LEFT", 2, 0)
  row.dispel = slot:CreateTexture(nil, "ARTWORK") -- single dispel dot
  row.dispel:SetSize(8, 8)
  row.dispel:SetPoint("LEFT", slot, "LEFT", 7, 0)
  pcall(row.dispel.SetMask, row.dispel, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
  local bar = CreateFrame("StatusBar", nil, slot)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  local back = bar:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints()
  back:SetColorTexture(0.12, 0.12, 0.12, 1)
  local name = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  name:SetPoint("LEFT", bar, "LEFT", 3, 0)
  name:SetJustifyH("LEFT")
  name:SetWordWrap(false)
  name:SetShadowOffset(0, 0)
  row.bar, row.name = bar, name
  for k = 1, MAX_ICON do
    local t = bar:CreateTexture(nil, "OVERLAY")
    t:SetSize(12, 12)
    t:SetPoint("RIGHT", bar, "RIGHT", -2 - (k - 1) * 13, 0)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t:Hide()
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
  rows[i] = row
end

local function IndicatorsOn() return not PKM_DB or PKM_DB.indicators ~= false end
local function HotsMode() return PKM_DB and PKM_DB.hots or "mine" end -- off / mine / all
local function HotsMax() return PKM_DB and PKM_DB.maxHots or 3 end
local function ApplyLayout()
  local on = IndicatorsOn()
  for _, row in ipairs(rows) do
    local w = on and 104 or MINI_W - 8
    row.bar:ClearAllPoints()
    row.bar:SetSize(w, 16)
    row.bar:SetPoint("LEFT", row.slot, "LEFT", on and 16 or 2, 0)
    row.name:SetWidth(w - 6 - (HotsMode() == "off" and 0 or HotsMax() * 13))
  end
  box:SetScale(PKM_DB and PKM_DB.scale or 1)
end
ApplyLayout()

local names = {}
local function Plain(v) return not (issecretvalue and issecretvalue(v)) end

-- Short buffs on the unit (mine first, then others if mode is "all") and the dispel kinds present
local function Check(f, default)
  local ok, r = pcall(f)
  if ok then return r end
  return default
end
local function Scan(unit)
  local mine, others, kinds = {}, {}, {}
  local getAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  local wantOthers = HotsMode() == "all"
  for i = 1, 40 do
    local icon, source, dur
    if getAura then
      local a = getAura(unit, i, "HELPFUL")
      if not a then break end
      icon, source, dur = a.icon, a.sourceUnit, a.duration
    else
      local n, ic, _, _, d, _, src = UnitBuff(unit, i)
      if not n then break end
      icon, source, dur = ic, src, d
    end
    -- HoTs and shields are short; my 30-minute raid buffs are not
    local short = Check(function() return dur and dur > 0 and dur <= 60 end, true)
    if icon ~= nil and short then
      if Check(function() return source == "player" end, false) then
        mine[#mine + 1] = icon
      elseif wantOthers then
        others[#others + 1] = icon
      end
    end
  end
  for i = 1, 40 do
    local kind
    if getAura then
      local a = getAura(unit, i, "HARMFUL")
      if not a then break end
      kind = a.dispelName
    else
      local n, _, _, k = UnitDebuff(unit, i)
      if not n then break end
      kind = k
    end
    if kind ~= nil and Plain(kind) and DISPEL[kind] then kinds[kind] = true end
  end
  for _, ic in ipairs(others) do mine[#mine + 1] = ic end
  return mine, kinds
end

-- One dot: the priority kind wins if present, otherwise Curse, Magic, Disease in that order
local function DotKind(kinds)
  if not kinds then return nil end
  local on = PKM_DB and PKM_DB.dispel or {}
  local pri = PKM_DB and PKM_DB.priority
  if pri and on[pri] ~= false and kinds[pri] then return pri end
  for _, k in ipairs(DISPEL_ORDER) do
    if on[k] ~= false and kinds[k] then return k end
  end
end

-- Green box / arrow around the selected group's Grid2 frames
local marker = CreateFrame("Frame", nil, UIParent)
marker:SetFrameStrata("HIGH")
marker:Hide()
local edges = {}
for k = 1, 4 do
  edges[k] = marker:CreateTexture(nil, "OVERLAY")
  edges[k]:SetColorTexture(0, 1, 0, 1)
end
edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(2)
edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(2)
edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(2)
edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(2)
local arrow = marker:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
arrow:SetText(">")
arrow:SetTextColor(0, 1, 0)
arrow:SetScale(1.8)
arrow:SetPoint("RIGHT", marker, "LEFT", -2, 0)

local function SameUnit(a, b)
  if a == b then return true end
  local ok, r = pcall(function() return UnitIsUnit(a, b) == true end)
  return ok and r
end

local function UpdateMarker()
  local mode = PKM_DB and PKM_DB.marker or "off"
  local frames = Grid2Frame and Grid2Frame.activatedFrames
  if mode == "off" or not frames then return marker:Hide() end
  local units = {}
  if testing then
    units = { "player", "party1", "party2", "party3", "party4" } -- fake groups have no real units
  else
    for i = 1, 5 do units[#units + 1] = buttons[i]:GetAttribute("unit") end
  end
  local l, r, t, b
  local ps = UIParent:GetEffectiveScale()
  for frame, fu in pairs(frames) do
    if fu and frame:IsVisible() and frame:GetLeft() then
      for _, u in ipairs(units) do
        if SameUnit(fu, u) then
          local k = frame:GetEffectiveScale() / ps
          local fl, fr, ft, fb = frame:GetLeft() * k, frame:GetRight() * k, frame:GetTop() * k, frame:GetBottom() * k
          l = l and math.min(l, fl) or fl
          r = r and math.max(r, fr) or fr
          t = t and math.max(t, ft) or ft
          b = b and math.min(b, fb) or fb
          break
        end
      end
    end
  end
  if not l then return marker:Hide() end
  marker:ClearAllPoints()
  marker:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 3, b - 3)
  marker:SetSize(r - l + 6, t - b + 6)
  for _, e in ipairs(edges) do e:SetShown(mode == "box") end
  arrow:SetShown(mode == "arrow")
  marker:Show()
end

local function Draw()
  box:SetShown(not PKM_DB or PKM_DB.mini ~= false)
  local g = cycle:GetAttribute("group") or 1
  header:SetText((testing and "TEST " or "") .. "Group " .. g)
  local mode, maxn, ind = HotsMode(), HotsMax(), IndicatorsOn()
  for i, row in ipairs(rows) do
    local unit = buttons[i]:GetAttribute("unit")
    local fake = testing and names[g] and names[g][i]
    local name, class, hp, max, selected, hots, kinds, threat
    if fake then
      name, class, hp, max = fake[1], fake[2], fake[3], 100
      hots, threat = fake[4], fake[6]
      kinds = type(fake[5]) == "string" and { [fake[5]] = true } or {}
      if type(fake[5]) == "table" then for _, k in ipairs(fake[5]) do kinds[k] = true end end
      selected = picked == i
    elseif not testing and unit and UnitExists(unit) then
      name, class = UnitName(unit), select(2, UnitClass(unit))
      -- health can be hidden from addons: pass it straight to the bar, no math
      hp, max = UnitHealth(unit), UnitHealthMax(unit)
      selected = UnitIsUnit(unit, "target")
      if not Plain(selected) then selected = false end
      if ind or mode ~= "off" then
        local ok, h, k = pcall(Scan, unit)
        if ok then hots, kinds = h, k end
      end
      local th = ind and UnitThreatSituation and UnitThreatSituation(unit)
      if th and Plain(th) then threat = th end
    end
    local shown = name ~= nil
    row.slot:EnableMouse(testing)
    row.bar:SetShown(shown)
    row.threat:SetShown(shown and ind)
    row.dispel:SetShown(shown and ind)
    row.ring:SetShown(shown and selected and true or false)
    if shown then
      local c = RAID_CLASS_COLORS[class] or { r = 0.7, g = 0.7, b = 0.7 }
      row.bar:SetMinMaxValues(0, max)
      row.bar:SetValue(hp)
      row.bar:SetStatusBarColor(c.r * 0.6 + 0.4, c.g * 0.6 + 0.4, c.b * 0.6 + 0.4)
      row.name:SetTextColor(c.r * 0.3, c.g * 0.3, c.b * 0.3)
      row.name:SetText(name)
      row.threat:SetColorTexture(unpack(THREAT[threat or 0] or OFF))
      row.dispel:SetColorTexture(unpack(DISPEL[DotKind(kinds) or ""] or OFF))
    end
    for k, tex in ipairs(row.hots) do
      if shown and mode ~= "off" and k <= maxn and hots and hots[k] ~= nil and pcall(tex.SetTexture, tex, hots[k]) then
        tex:Show()
      else
        tex:Hide()
      end
    end
  end
  UpdateMarker()
end
function PKM_Show()
  local ok, e = pcall(Draw)
  if not ok then Report(e) end
end
cycle:HookScript("OnAttributeChanged", function(_, name)
  if name == "group" then picked = nil; PKM_Show() end
end)

local watch = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE" }) do
  pcall(watch.RegisterEvent, watch, ev)
end
local acc, dirty = 0, true
watch:SetScript("OnEvent", function() dirty = true end)
watch:SetScript("OnUpdate", function(_, elapsed)
  acc = acc + elapsed
  if acc < 0.2 then return end
  acc = 0
  if dirty then dirty = false; PKM_Show() else UpdateMarker() end
end)

local function RefreshInner()
  if InCombatLockdown() then return end
  local units = {}
  for g = 1, 8 do units[g] = {} end
  if testing then
    -- no real units: keys only move the on-screen highlight
  elseif IsInRaid() then
    for r = 1, GetNumGroupMembers() do
      local _, _, g = GetRaidRosterInfo(r)
      if g then table.insert(units[g], "raid" .. r) end
    end
  else
    units[1] = { "player" }
    for p = 1, GetNumSubgroupMembers() do table.insert(units[1], "party" .. p) end
  end
  for g = 1, 8 do
    names[g] = {}
    local fake = testing and ((PKM_TestGroups or {})[g] or {})
    local filled = #(fake or units[g]) > 0
    cycle:SetAttribute("has" .. g, filled)
    for i = 1, 5 do
      local u = units[g][i]
      cycle:SetAttribute("g" .. g .. "u" .. i, u)
      if fake then names[g][i] = fake[i] else names[g][i] = u and UnitName(u) end
    end
  end
  local cur = cycle:GetAttribute("group") or 1
  if not next(names[cur]) then
    for g = 8, 1, -1 do if next(names[g]) then cur = g end end
  end
  for i = 1, 5 do buttons[i]:SetAttribute("unit", units[cur][i]) end
  cycle:SetAttribute("group", cur)
  PKM_Show()
  ClearOverrideBindings(cycle)
  SetOverrideBindingClick(cycle, true, PKM_DB.up, "PKMNext", "LeftButton")
  SetOverrideBindingClick(cycle, true, PKM_DB.down, "PKMNext", "RightButton")
end

local function Refresh()
  local ok, e = pcall(RefreshInner)
  if not ok then Report(e) end
end


-- Settings window (/pkm)
local ui = CreateFrame("Frame", "PKMWindow", UIParent, "BasicFrameTemplateWithInset")
ui:SetSize(260, 282)
ui:SetPoint("CENTER")
ui:Hide()
local title = ui:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
title:SetPoint("TOP", 0, -6)
title:SetText("Party Keybind Master")

local function MakeButton(y)
  local b = CreateFrame("Button", nil, ui, "UIPanelButtonTemplate")
  b:SetSize(220, 26)
  b:SetPoint("TOP", 0, y)
  return b
end
local testBtn, upBtn, downBtn = MakeButton(-34), MakeButton(-178), MakeButton(-208)
local markerBtn, miniBtn, indBtn = MakeButton(-64), MakeButton(-94), MakeButton(-124)
local label = ui:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("TOP", 0, -158)
label:SetText("CHANGE KEYBIND")

local waiting
local function UpdateUI()
  testBtn:SetText(testing and "TEST: ON" or "TEST: OFF")
  local m = PKM_DB.marker
  markerBtn:SetText("GRID2 MARKER: " .. (m == "box" and "BOX" or m == "arrow" and "ARROW" or "OFF"))
  miniBtn:SetText("MINI BOX: " .. (PKM_DB.mini ~= false and "ON" or "OFF"))
  indBtn:SetText("EXTRA ICONS: " .. (PKM_DB.indicators ~= false and "ON" or "OFF"))
  upBtn:SetText("Up: " .. (waiting == "up" and "press a key..." or PKM_DB.up))
  downBtn:SetText("Down: " .. (waiting == "down" and "press a key..." or PKM_DB.down))
end
local function StopWaiting()
  waiting = nil
  if not InCombatLockdown() then ui:EnableKeyboard(false) end
  UpdateUI()
end

testBtn:SetScript("OnClick", function()
  if InCombatLockdown() then return print("PKM: leave combat first.") end
  testing, picked = not testing, nil
  Refresh()
  UpdateUI()
end)
local function Capture(which)
  if InCombatLockdown() then return print("PKM: leave combat first.") end
  waiting = which
  ui:EnableKeyboard(true)
  UpdateUI()
end
upBtn:SetScript("OnClick", function() Capture("up") end)
downBtn:SetScript("OnClick", function() Capture("down") end)

ui:SetScript("OnKeyDown", function(_, key)
  if not waiting or key:find("SHIFT") or key:find("CTRL") or key:find("ALT") then return end
  if key == "ESCAPE" then return StopWaiting() end
  if IsShiftKeyDown() then key = "SHIFT-" .. key end
  if IsControlKeyDown() then key = "CTRL-" .. key end
  if IsAltKeyDown() then key = "ALT-" .. key end
  local other = waiting == "up" and "down" or "up"
  if key == PKM_DB[other] then
    return print("PKM: " .. key .. " is already used.")
  end
  PKM_DB[waiting] = key
  StopWaiting()
  Refresh()
end)
ui:SetScript("OnHide", function() if waiting then StopWaiting() end end)
ui:EnableKeyboard(false)

SLASH_PKM1 = "/pkm"
SlashCmdList.PKM = function()
  if not PKM_DB then return end
  UpdateUI()
  ui:SetShown(not ui:IsShown())
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function(_, event)
  PKM_DB = PKM_DB or {}
  PKM_DB.up = PKM_DB.up or DEFAULTS.up
  PKM_DB.down = PKM_DB.down or DEFAULTS.down
  PKM_DB.marker = PKM_DB.marker or "off"
  PKM_DB.hots = PKM_DB.hots or "mine"
  PKM_DB.maxHots = PKM_DB.maxHots or 3
  PKM_DB.scale = PKM_DB.scale or 1
  PKM_DB.dispel = PKM_DB.dispel or {}
  if event == "PLAYER_REGEN_DISABLED" then
    -- fires just before lockdown: drop test mode so real targeting works
    if waiting then StopWaiting() end
    testing = false
    UpdateUI()
  end
  ApplyLayout()
  Refresh()
end)

-- Unlock / move / relock (always starts locked)
local unlocked = false
local lockBtn = MakeButton(-242)
local function SetUnlocked(on)
  unlocked = on
  box:EnableMouse(on)
  bg:SetColorTexture(0, on and 0.35 or 0, 0, 0.7) -- green tint = movable
  lockBtn:SetText(on and "LOCK box (drag it now)" or "UNLOCK box")
end
box:SetMovable(true)
box:SetClampedToScreen(true)
box:RegisterForDrag("LeftButton")
box:SetScript("OnDragStart", function(self) if unlocked then self:StartMoving() end end)
box:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  local point, _, rel, x, y = self:GetPoint()
  PKM_DB.pos = { point, rel, x, y }
end)
lockBtn:SetScript("OnClick", function() SetUnlocked(not unlocked) end)
SetUnlocked(false)

-- Minimap icon: left-click settings, right-click lock/unlock
local icon = CreateFrame("Button", "PKMMinimapButton", Minimap)
icon:SetSize(31, 31)
icon:SetFrameStrata("MEDIUM")
icon:SetFrameLevel(8)
icon:SetPoint("CENTER", Minimap, "BOTTOMLEFT", 10, 30)
icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
local plate = icon:CreateTexture(nil, "BACKGROUND")
plate:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
plate:SetSize(20, 20)
plate:SetPoint("TOPLEFT", 7, -5)
local pic = icon:CreateTexture(nil, "ARTWORK")
pic:SetTexture("Interface\\Icons\\Spell_Nature_Rejuvenation")
pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
pic:SetSize(17, 17)
pic:SetPoint("TOPLEFT", 7, -6)
icon:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local ring = icon:CreateTexture(nil, "OVERLAY")
ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
ring:SetSize(53, 53)
ring:SetPoint("TOPLEFT")
icon:SetScript("OnClick", function(_, button)
  if button == "RightButton" then SetUnlocked(not unlocked) else SlashCmdList.PKM() end
end)
icon:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:SetText("Party Keybind Master")
  GameTooltip:AddLine("Left-click: settings", 1, 1, 1)
  GameTooltip:AddLine("Right-click: unlock / lock box", 1, 1, 1)
  GameTooltip:Show()
end)
icon:SetScript("OnLeave", function() GameTooltip:Hide() end)

local restore = CreateFrame("Frame")
restore:RegisterEvent("PLAYER_LOGIN")
restore:SetScript("OnEvent", function()
  local pos = PKM_DB and PKM_DB.pos
  if pos then
    box:ClearAllPoints()
    box:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  end
end)

markerBtn:SetScript("OnClick", function()
  local nextMode = { off = "box", box = "arrow", arrow = "off" }
  PKM_DB.marker = nextMode[PKM_DB.marker or "off"]
  if PKM_DB.marker ~= "off" and not Grid2Frame then print("PKM: Grid2 not found.") end
  UpdateUI()
  PKM_Show()
end)
miniBtn:SetScript("OnClick", function()
  PKM_DB.mini = not (PKM_DB.mini ~= false)
  UpdateUI()
  PKM_Show()
end)

indBtn:SetScript("OnClick", function()
  PKM_DB.indicators = not (PKM_DB.indicators ~= false)
  ApplyLayout()
  UpdateUI()
  PKM_Show()
end)

-- Color key, attached to the right of the settings window
local legend = CreateFrame("Frame", nil, ui)
legend:SetSize(200, 260)
legend:SetPoint("TOPLEFT", ui, "TOPRIGHT", 2, 0)
local lbg = legend:CreateTexture(nil, "BACKGROUND")
lbg:SetAllPoints()
lbg:SetColorTexture(0, 0, 0, 0.85)
local ltitle = legend:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ltitle:SetPoint("TOP", 0, -8)
ltitle:SetText("COLOR KEY")
local KEY = {
  { head = "Selected" },
  { c = { 0, 1, 0 }, t = "Green outline = targeted" },
  { head = "Thin strip on left: threat" },
  { c = THREAT[1], t = "Yellow: pulling ahead of tank" },
  { c = THREAT[2], t = "Orange: tanking, shaky" },
  { c = THREAT[3], t = "Red: tanking, solid" },
  { head = "Dot: something to dispel" },
  { c = DISPEL.Curse, t = "Purple: Curse" },
  { c = DISPEL.Magic, t = "Blue: Magic" },
  { c = DISPEL.Disease, t = "Brown-orange: Disease" },
  { c = OFF, t = "Dark gray: nothing / off" },
  { head = "Icons on the bar (right side)" },
  { t = "Your short buffs: HoTs, shields" },
}
local y = -28
for _, e in ipairs(KEY) do
  local fs = legend:CreateFontString(nil, "OVERLAY", e.head and "GameFontNormalSmall" or "GameFontHighlightSmall")
  if e.head then
    y = y - 4
    fs:SetPoint("TOPLEFT", 10, y)
    fs:SetTextColor(1, 0.82, 0)
    fs:SetText(e.head)
  else
    if e.c then
      local sw = legend:CreateTexture(nil, "ARTWORK")
      sw:SetSize(12, 12)
      sw:SetPoint("TOPLEFT", 10, y)
      sw:SetColorTexture(unpack(e.c))
      fs:SetPoint("LEFT", sw, "RIGHT", 6, 0)
    else
      fs:SetPoint("TOPLEFT", 10, y)
    end
    fs:SetText(e.t)
  end
  y = y - 16
end

-- Icon settings panel, under the settings window
local ip = CreateFrame("Frame", nil, ui)
ip:SetSize(260, 256)
ip:SetPoint("TOPLEFT", ui, "BOTTOMLEFT", 0, -2)
local ibg = ip:CreateTexture(nil, "BACKGROUND")
ibg:SetAllPoints()
ibg:SetColorTexture(0, 0, 0, 0.85)
local ititle = ip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ititle:SetPoint("TOP", 0, -8)
ititle:SetText("ICONS & SIZE")
local function IPButton(y)
  local b = CreateFrame("Button", nil, ip, "UIPanelButtonTemplate")
  b:SetSize(220, 26)
  b:SetPoint("TOP", 0, y)
  return b
end
local hotBtn, maxBtn, sizeBtn = IPButton(-28), IPButton(-58), IPButton(-88)
local kindBtn = { Curse = IPButton(-128), Magic = IPButton(-158), Disease = IPButton(-188) }
local prioBtn = IPButton(-222)

local baseUpdateUI = UpdateUI
UpdateUI = function()
  baseUpdateUI()
  hotBtn:SetText("HOT ICONS: " .. HotsMode():upper())
  maxBtn:SetText("MAX HOT ICONS: " .. HotsMax())
  sizeBtn:SetText("SIZE: " .. math.floor((PKM_DB.scale or 1) * 100 + 0.5) .. "%")
  for i, k in ipairs(DISPEL_ORDER) do
    kindBtn[k]:SetText(i .. ") " .. k:upper() .. ": " .. (PKM_DB.dispel[k] ~= false and "ON" or "OFF"))
  end
  prioBtn:SetText("PRIORITY: " .. (PKM_DB.priority and PKM_DB.priority:upper() or "AUTO (1-2-3)"))
end
local function Changed() ApplyLayout(); UpdateUI(); PKM_Show() end
local function Cycle(list, cur)
  for i, v in ipairs(list) do if v == cur then return list[i % #list + 1] end end
  return list[1]
end
hotBtn:SetScript("OnClick", function()
  PKM_DB.hots = Cycle({ "off", "mine", "all" }, HotsMode()); Changed()
end)
maxBtn:SetScript("OnClick", function()
  PKM_DB.maxHots = Cycle({ 1, 2, 3, 4, 5 }, HotsMax()); Changed()
end)
sizeBtn:SetScript("OnClick", function()
  PKM_DB.scale = Cycle({ 0.8, 1, 1.25, 1.5, 2 }, PKM_DB.scale or 1); Changed()
end)
for k, b in pairs(kindBtn) do
  b:SetScript("OnClick", function() PKM_DB.dispel[k] = not (PKM_DB.dispel[k] ~= false); Changed() end)
end
prioBtn:SetScript("OnClick", function()
  local nxt = Cycle({ "none", "Curse", "Magic", "Disease" }, PKM_DB.priority or "none")
  PKM_DB.priority = nxt ~= "none" and nxt or nil
  Changed()
end)
