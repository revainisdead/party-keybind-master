local DEFAULTS = { up = "`", down = "SHIFT-`" }
local testing, picked = false, nil
local pickedG -- TEST mode "target": group pickedG, member picked. Kept when you cycle groups.
local lastErr
local function Report(e) -- show a copyable error in chat instead of silently breaking
  if e ~= lastErr then
    lastErr = e
    print("|cffff5555PKM error:|r " .. tostring(e))
  end
end

-- Which WoW client is this? Shown on the /pkm window and in probe output. Behaviour never
-- branches on this name: it branches on capabilities (aura containers, secret values).
-- See docs/PLAN-multi-client.md.
local TESTED = { Forever = true } -- clients that have had a full in-game test pass
local function DetectGame()
  local build = select(4, GetBuildInfo()) or 0
  if build >= 16000 and build < 20000 then return "Forever", build end -- same test as Grid2
  local P = WOW_PROJECT_ID
  if P == nil then return "Unknown", build end
  if P == WOW_PROJECT_MAINLINE then return "Retail", build end
  if P == WOW_PROJECT_CLASSIC then
    local S = Enum and Enum.SeasonID
    local season = C_Seasons and C_Seasons.HasActiveSeason and C_Seasons.HasActiveSeason()
      and C_Seasons.GetActiveSeason and C_Seasons.GetActiveSeason()
    if S and season then
      if season == S.SeasonOfDiscovery then return "SoD", build end
      if season == S.Hardcore then return "Hardcore", build end
      if season == S.Fresh or season == S.FreshHardcore then return "Anniversary", build end
    end
    return "Classic", build
  end
  local named = {
    { WOW_PROJECT_BURNING_CRUSADE_CLASSIC, "TBC" },
    { WOW_PROJECT_WRATH_CLASSIC, "Wrath" },
    { WOW_PROJECT_CATACLYSM_CLASSIC, "Cata" },
    { WOW_PROJECT_MISTS_CLASSIC, "Mists" },
  }
  for _, n in ipairs(named) do
    if n[1] ~= nil and P == n[1] then return n[2], build end
  end
  return "Unknown", build
end
local GAME, GAME_BUILD = DetectGame()
local GAME_TESTED = TESTED[GAME] == true
-- "WoW Forever (tested)" / "Retail (untested)", with color codes for chat and the window
local function GameLabel()
  local name = GAME == "Forever" and "WoW Forever" or GAME == "Unknown" and ("Unknown (build " .. GAME_BUILD .. ")") or GAME
  return GAME_TESTED and ("|cff55ff55" .. name .. "|r") or ("|cffffbb33" .. name .. " (untested)|r")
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
    if testing then picked, pickedG = i, cycle:GetAttribute("group") or 1; PKM_Show() end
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
    local u = self:GetAttribute("g" .. g .. "u" .. i)
    self:GetFrameRef("b" .. i):SetAttribute("unit", u)
    self:GetFrameRef("r" .. i):SetAttribute("unit", u) -- box rows follow, for mouseover
  end
  self:SetAttribute("group", g)
]])

local MINI_W = 126
local WIDTHS = { 0, 30, 60, 90, 120 } -- "BOX WIDTH" steps: extra pixels, mostly for the health bar / names
local function Extra() return PKM_DB and PKM_DB.width or 0 end
local NAME_W = 34 -- room for about 6 letters; HoT icons line up in a column right after it
local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(MINI_W, 118)
box:SetPoint("CENTER", -300, 0)
local bg = box:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.7)
local header = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
header:SetPoint("TOP", 0, -3)

-- Per row: threat strip, health bar (name on the left, HoT icons on the right), dispel square at the end
local DISPEL = { Curse = { 0.7, 0.3, 1 }, Magic = { 0.2, 0.5, 1 }, Disease = { 0.8, 0.45, 0.1 }, Poison = { 0.1, 0.6, 0.1 } }
local DISPEL_ORDER = { "Curse", "Magic", "Disease", "Poison" }
-- What each class can remove; used for the "MY CLASS" dispel preset
local CLASS_DISPELS = {
  DRUID = { Curse = true, Poison = true },
  MAGE = { Curse = true },
  PRIEST = { Magic = true, Disease = true },
  PALADIN = { Magic = true, Disease = true, Poison = true },
  SHAMAN = { Disease = true, Poison = true },
  WARLOCK = { Magic = true },
}
local MAX_ICON = 5
local ICON, ICON_STEP, TIMER_SIZE = 9, 10, 7 -- HoT icon size, spacing, countdown font (small: the bar stays visible)
local DOT_ROOM = 12 -- space after the bar for the dispel square, on the dark background
-- Threat strip, by threat % on the mob: under 50 gray, 50+ yellow, 75+ orange (it will turn
-- to you soon), 100+ red (it's on you, or more than on you)
local THREAT = { low = { 0.5, 0.5, 0.5 }, yellow = { 1, 0.9, 0.1 }, orange = { 1, 0.5, 0 }, red = { 1, 0, 0 } }
local function ThreatPctColor(p)
  if p >= 100 then return THREAT.red elseif p >= 75 then return THREAT.orange
  elseif p >= 50 then return THREAT.yellow end
  return THREAT.low
end
local OFF = { 0.15, 0.15, 0.15 }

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

local rows = {}
local cells, previewCells = {}, {} -- raid frame cells (secure) and the TEST preview grid
for i = 1, 5 do
  -- Each row is a real secure unit button: click targets, @mouseover macros and
  -- click-casting addons (Clique etc.) work on it, in combat too.
  local slot = CreateFrame("Button", "PKMRow" .. i, box, "SecureUnitButtonTemplate")
  slot:SetSize(MINI_W - 4, 20)
  slot:SetPoint("TOP", 0, -15 - (i - 1) * 20)
  slot:RegisterForClicks("AnyUp")
  slot:SetAttribute("type1", "target")
  SecureHandlerSetFrameRef(cycle, "r" .. i, slot)
  ClickCastFrames = ClickCastFrames or {}
  ClickCastFrames[slot] = true
  local row = MakeRow(slot)
  slot:HookScript("PostClick", function() -- TEST mode: click a row to select it
    if testing then picked, pickedG = i, cycle:GetAttribute("group") or 1; PKM_Show() end
  end)
  rows[i] = row
end
-- Background spans the rows' width (not just the box's), so BOX WIDTH always widens it too
bg:ClearAllPoints()
bg:SetPoint("TOP", box, "TOP")
bg:SetPoint("BOTTOM", box, "BOTTOM")
bg:SetPoint("LEFT", rows[1].slot, "LEFT", -2, 0)
bg:SetPoint("RIGHT", rows[1].slot, "RIGHT", 2, 0)

-- Settings are a few "modes", not a pile of toggles (see docs/DESIGN.md)
--   show:   box / pointer / both       detail: clean / healer / full
--   pointerMark: box (default, green outline) / arrow
local function Detail() return PKM_DB and PKM_DB.detail or "healer" end
local function IndicatorsOn() return Detail() ~= "clean" end
local function HotsMode() local d = Detail(); return d == "clean" and "off" or d == "full" and "all" or "mine" end
local function HotsMax() return Detail() == "full" and 5 or 3 end
local function ForecastOn() return not PKM_DB or PKM_DB.forecast ~= false end
local function TimerStyle() return PKM_DB and PKM_DB.timerStyle == "swipe" and "swipe" or "numbers" end
local function ShowBox() return not PKM_DB or (PKM_DB.show ~= "pointer" and PKM_DB.show ~= "raid") end
local function RaidOn() return PKM_DB and PKM_DB.show == "raid" or false end
local function ShowRows() return ShowBox() or RaidOn() end -- box rows or raid cells are on screen
local function MarkStyle() return PKM_DB and PKM_DB.pointerMark == "arrow" and "arrow" or "box" end
-- RAID LAYOUT: members always stack top to bottom inside a group (a 5-man stack). "vertical"
-- (default) = group stacks one under another; "horizontal" = group stacks side by side.
local function RaidVertical() return not PKM_DB or PKM_DB.raidLayout ~= "horizontal" end
local function PointerStyle()
  if PKM_DB and (PKM_DB.show == "pointer" or PKM_DB.show == "both") then return MarkStyle() end
  return "off"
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
local function ApplyLayout()
  local bw = MINI_W + Extra()
  -- the box holds secure rows: size/scale out of combat only. Each step is guarded and reports
  -- its error, so one failing call can't silently skip the rest (that hid size/width bugs).
  local function Do(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok then Report("layout (" .. what .. "): " .. tostring(e)) end
  end
  if not InCombatLockdown() then
    Do("scale", box.SetScale, box, PKM_DB and PKM_DB.scale or 1)
    Do("box width", box.SetWidth, box, bw)
    for _, row in ipairs(rows) do Do("row width", row.slot.SetWidth, row.slot, bw - 4) end
    for _, row in pairs(cells) do Do("cell width", row.slot.SetWidth, row.slot, bw - 4) end
  end
  for _, row in ipairs(previewCells) do row.slot:SetWidth(bw - 4) end
  for _, row in ipairs(rows) do LayoutRow(row) end
  for _, row in pairs(cells) do LayoutRow(row) end
  for _, row in ipairs(previewCells) do LayoutRow(row) end
  if PKM_LayoutRaid then Do("raid frames", PKM_LayoutRaid) end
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
-- Priority buffs: big defensives a healer must notice. Always shown first, with a gold frame,
-- whoever cast them and however long they last. Matched by name, so every rank and every
-- client language counts. IDs that don't exist in this client are simply skipped.
-- Every rank is listed: Blizzard's aura containers (used in combat) match exact spell IDs,
-- the same way Grid2's "add buff" works. Ranks from Grid2's WoW Forever spell table.
local PRIORITY_IDS = {
  1022, 5599, 10278,    -- Blessing of Protection
  642, 1020, 13874,     -- Divine Shield
  498, 5573, 13007,     -- Divine Protection
  19753,                -- Divine Intervention
  6940, 20729,          -- Blessing of Sacrifice
  11958,                -- Ice Block
  871, 15062, 29061,    -- Shield Wall
  12975, 12976,         -- Last Stand
  5277, 4086, 15087,    -- Evasion
  22812, 20655,         -- Barkskin
  19263,                -- Deterrence
  27827, 20711,         -- Spirit of Redemption
  3169,                 -- Invulnerability (Limited Invulnerability Potion)
  33206,                -- Pain Suppression
  31224,                -- Cloak of Shadows
}
-- HoTs and shields from every healing class (only these show on the bar).
local HOT_IDS = {
  -- Druid
  774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, -- Rejuvenation
  8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858,             -- Regrowth
  408120, 409810, 48438,                                             -- Wild Growth
  33763,  -- Lifebloom
  102351, -- Cenarion Ward
  155777, -- Rejuvenation (Germination)
  -- Priest
  139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315,    -- Renew
  17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901,       -- Power Word: Shield
  7001, 27873, 27874,                                                -- Lightwell Renew
  41635, 41637, 401859, 401863, 401877, 401880, 401882, 402832,      -- Prayer of Mending
  1240826, 1240827, 1240848, 1240849, 1240918, 1240919, 1313379, 1313381,
  47753,  -- Divine Aegis
  77489,  -- Echo of Light
  194384, -- Atonement
  -- Shaman
  974, 379, -- Earth Shield
  61295,    -- Riptide
  51945,    -- Earthliving
  -- Paladin
  53601,  -- Sacred Shield
  53563,  -- Beacon of Light
  114163, -- Eternal Flame
  86273,  -- Illuminated Healing
  -- Monk
  119611, -- Renewing Mist
  124682, -- Enveloping Mist
  115175, -- Soothing Mist
  -- Evoker
  364343, -- Echo
  366155, -- Reversion
  355941, -- Dream Breath
}
local function IDSet(ids)
  local t = {}
  for _, id in ipairs(ids) do t[id] = true end
  return t
end
local PRIORITY_SET, HOT_SET = IDSet(PRIORITY_IDS), IDSet(HOT_IDS)

-- Spell IDs -> set of spell names, built on first use. Names cover every rank and
-- every client language; IDs this client doesn't have are skipped.
local function NameSet(ids)
  local set
  return function(name)
    if not set then
      set = {}
      local getName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
      for _, id in ipairs(ids) do
        local ok, n = pcall(getName, id)
        if ok and n then set[n] = true end
      end
    end
    if name == nil or not Plain(name) then return nil end -- unknown (hidden name)
    return set[name] == true
  end
end
local inPriority, inHots = NameSet(PRIORITY_IDS), NameSet(HOT_IDS)
local function IsPriority(name) return inPriority(name) == true end

-- Buff i on unit (with an aura filter) -> found, name, icon, source, duration, auraInstanceID
local function BuffAt(unit, i, filter)
  local getAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if getAura then
    local a = getAura(unit, i, filter)
    if not a then return end
    return true, a.name, a.icon, a.sourceUnit, a.duration, a.auraInstanceID, a.expirationTime
  end
  local n, ic, _, _, d, exp, src = UnitBuff(unit, i, filter)
  if not n then return end
  return true, n, ic, src, d, nil, exp
end

local function IsShort(dur) -- HoTs and shields are short; 30-minute raid buffs are not
  return Check(function() return dur and dur > 0 and dur <= 60 end, true)
end
-- Long-lasting buffs that still belong on the bar (Earth Shield lasts minutes on WoW Forever)
local inLongOk = NameSet({ 974 }) -- Earth Shield
local function ShortOrExempt(name, dur)
  return Check(function() return inLongOk(name) == true end, false) or IsShort(dur)
end
local function IsPri(name)
  return PKM_DB and PKM_DB.priorityBuffs and Check(function() return IsPriority(name) end, false)
end

-- Two passes, so we never have to read who cast a buff (this client can hide that):
--  1) "HELPFUL|PLAYER|RAID": the game itself returns only buffs YOU cast that can go on
--     other players. HoTs and shields yes; racials and other self-only buffs no.
--  2) "HELPFUL": everything, for priority buffs from anyone and (Full detail) others' HoTs.
-- log(pass, index, name, source, dur, verdict) is only used by /pkm probe auras.
-- In combat the game can refuse to hand secret auras to addons (it raises an error).
-- Each pass runs on its own, so a refused pass doesn't take the others down, and a
-- refused pass isn't retried until combat ends (no error spam, no wasted work).
local blockedPass = {}
local function ResetBlockedPasses() wipe(blockedPass) end

-- Which mob to measure threat on: your target if it's hostile, else the member's own target
local function ThreatMob(unit)
  if UnitExists("target") and UnitCanAttack("player", "target") then return "target" end
  local t = unit .. "target"
  if UnitExists(t) and UnitCanAttack("player", t) then return t end
end
local threatCurve
-- Threat color for a group member, or nil (no threat to show). If the game hides the
-- percentage, a color curve still colors it without us reading the number.
local function ThreatColor(unit)
  local mob = Check(function() return ThreatMob(unit) end, nil)
  if mob and UnitDetailedThreatSituation then
    local ok, tanking, _, pct = pcall(UnitDetailedThreatSituation, unit, mob)
    if ok then
      if tanking ~= nil and Plain(tanking) and tanking then return THREAT.red end
      if pct ~= nil and Plain(pct) then return ThreatPctColor(pct) end
      if pct ~= nil and C_CurveUtil then
        local okc, r, g, b = pcall(function()
          if not threatCurve then
            threatCurve = C_CurveUtil.CreateColorCurve()
            threatCurve:SetType(Enum.LuaCurveType.Step)
            for _, pt in ipairs({ { 0, THREAT.low }, { 50, THREAT.yellow }, { 75, THREAT.orange }, { 100, THREAT.red } }) do
              threatCurve:AddPoint(pt[1], CreateColor(pt[2][1], pt[2][2], pt[2][3], 1))
            end
          end
          return threatCurve:Evaluate(pct):GetRGB()
        end)
        if okc then return { r, g, b } end
      end
    end
  end
  -- no mob to measure: the game's overall status (1 = above the tank, 2-3 = tanking)
  local st = UnitThreatSituation and UnitThreatSituation(unit)
  if st == nil or not Plain(st) then return nil end
  if st >= 2 then return THREAT.red elseif st == 1 then return THREAT.orange end
  return nil
end

local function Scan(unit, log)
  local pri, mine, others, kinds = {}, {}, {}, {}
  local function Add(list, icon, exp, dur) list[#list + 1] = { icon, exp, dur } end
  local getAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  local wantOthers = HotsMode() == "all"
  local seen = {}
  local function Note(...) if log then log(...) end end
  local side = Check(function() return UnitCanAttack("player", unit) and "enemy" or "friend" end, "friend")
  local function Pass(name, f)
    local key = name .. ":" .. side
    if blockedPass[key] then return Note(name, 0, nil, nil, nil, "blocked by the game in combat; retried after combat") end
    local ok, e = pcall(f)
    if not ok then
      if InCombatLockdown() and not log then blockedPass[key] = true end -- probes never block the box
      Note(name, 0, nil, nil, nil, "blocked: " .. tostring(e))
    end
  end
  Pass("mine", function()
    for i = 1, 40 do
      local found, name, icon, source, dur, id, exp = BuffAt(unit, i, "HELPFUL|PLAYER|RAID")
      if not found then break end
      if id ~= nil and Plain(id) then seen[id] = true end
      if icon == nil then Note("mine", i, name, source, dur, "skipped: no icon")
      elseif IsPri(name) then Add(pri, icon, exp, dur); Note("mine", i, name, source, dur, "SHOWN as priority")
      elseif ShortOrExempt(name, dur) then Add(mine, icon, exp, dur); Note("mine", i, name, source, dur, "SHOWN as yours")
      else Note("mine", i, name, source, dur, "skipped: longer than 60s") end
    end
  end)
  Pass("all", function()
    for i = 1, 40 do
      local found, name, icon, source, dur, id, exp = BuffAt(unit, i, "HELPFUL")
      if not found then break end
      local castByMe = Check(function() return source == "player" end, false)
      local dup = id ~= nil and Plain(id) and seen[id]
      local hot = Check(function() return inHots(name) end, nil) -- true / false / nil = name hidden
      if dup or castByMe then
        Note("all", i, name, source, dur, dup and "already counted above" or "skipped: yours, self-only")
      elseif icon == nil then Note("all", i, name, source, dur, "skipped: no icon")
      elseif IsPri(name) then Add(pri, icon, exp, dur); Note("all", i, name, source, dur, "SHOWN as priority")
      elseif not wantOthers then Note("all", i, name, source, dur, "skipped: not yours (Full detail shows others)")
      elseif hot == false then Note("all", i, name, source, dur, "skipped: not a HoT or shield")
      elseif ShortOrExempt(name, dur) then Add(others, icon, exp, dur); Note("all", i, name, source, dur, "SHOWN as someone else's")
      else Note("all", i, name, source, dur, "skipped: longer than 60s") end
    end
  end)
  Pass("debuffs", function()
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
      Note("debuffs", i, nil, nil, nil, "dispel type " .. ((kind == nil and "none") or (Plain(kind) and kind) or "SECRET"))
    end
  end)
  local npri = #pri
  for _, e in ipairs(mine) do pri[#pri + 1] = e end
  for _, e in ipairs(others) do pri[#pri + 1] = e end
  local icons, exps, durs = {}, {}, {}
  for k, e in ipairs(pri) do icons[k], exps[k], durs[k] = e[1], e[2], e[3] end
  return icons, kinds, npri, exps, durs
end

-- One dot: the first kind you care about, in order Curse, Magic, Disease, Poison
local function DotKind(kinds)
  if not kinds then return nil end
  local care = PKM_DB and PKM_DB.dispel or {}
  for _, k in ipairs(DISPEL_ORDER) do
    if care[k] and kinds[k] then return k end
  end
end

-- ===== Blizzard aura containers =====
-- On this client the game can hide aura data from addons in combat. Instead of reading
-- auras, we hand the game a unit + filters and it draws the icons, countdown text and
-- dispel color itself, secret or not (same approach as Grid2). The filters do the work:
--   priority list (gold frame) / your HoTs (PLAYER) / others' HoTs (!PLAYER, Full detail),
--   each matched against an explicit spell-ID list with every rank
--   HARMFUL + includeDispelTypes        the dispel dot, for the kinds you care about
-- TEST mode and clients without containers use the manual drawing below instead.
-- Decided at login (like Grid2, which also creates containers after login), not at load time.
local USE_CONTAINERS = false
local containerWhy = "not checked yet"
local function DetectContainers()
  if not C_Secrets then containerWhy = "no C_Secrets on this client"; return false end
  local ok, e = pcall(function()
    local f = CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
    f:SetUnit("none")
    f:Hide()
  end)
  containerWhy = ok and "ok" or tostring(e)
  return ok
end

local timerOptions
local function TimerOptions() -- countdown text: white, yellow at 6s, red at 3s
  if not timerOptions then
    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, CreateColor(1, 0.3, 0.3, 1))
    curve:AddPoint(3, CreateColor(1, 0.9, 0.2, 1))
    curve:AddPoint(6, CreateColor(1, 1, 1, 1))
    timerOptions = { textColor = { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration } }
    -- plain "12", "3", "2m": the game's default format adds an "s" (Grid2 sets a formatter too)
    if C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
      local ok, f = pcall(function()
        local fmt = C_StringUtil.CreateNumericRuleFormatter()
        fmt:SetBreakpoints({
          { threshold = 0, format = "%.0f", step = 1 },
          { threshold = 60, format = "%.0fm", step = 1, components = { { div = 60 } } },
        })
        return fmt
      end)
      if ok then timerOptions.textFormatter = f end
    end
  end
  return timerOptions
end

local GROUP_LAYOUT = { elementSpacing = 1, lineSpacing = 1, gapX = 0, gapY = 0, forceNewRow = false }

local function InitIcon(b, gold)
  b:SetSize(ICON, ICON)
  b:SetAlpha(1)
  b:EnableMouse(false) -- let mouseover reach the row underneath
  b.goldTex = b.goldTex or b:CreateTexture(nil, "BACKGROUND")
  b.goldTex:SetAllPoints()
  b.goldTex:SetColorTexture(1, 0.82, 0, 1)
  b.goldTex:SetShown(gold)
  b.icon = b.icon or b:CreateTexture(nil, "ARTWORK")
  b.icon:ClearAllPoints()
  local inset = gold and 1 or 0
  b.icon:SetPoint("TOPLEFT", inset, -inset)
  b.icon:SetPoint("BOTTOMRIGHT", -inset, inset)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b:SetIcon(b.icon)
  if not b.timer then
    b.timer = b:CreateFontString(nil, "OVERLAY")
    b.timer:SetFont(STANDARD_TEXT_FONT, TIMER_SIZE, "OUTLINE")
    b.timer:SetPoint("CENTER", 1, 0)
    b.timer:SetMaxLines(1)
  end
  -- countdown: numbers on the icon, or the default UI's clock swipe (dark, clearing clockwise)
  if TimerStyle() == "swipe" then
    b.cd = b.cd or CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.cd:SetDrawEdge(false)
    b.cd:SetHideCountdownNumbers(true)
    b.cd:SetReverse(true) -- starts clear, darkens clockwise as it runs out
    b.cd:Show()
    b:ClearDurationText()
    b.timer:Hide()
    b:SetDurationCooldown(b.cd)
  else
    if b.cd then b.cd:Hide(); b:ClearDurationCooldown() end
    b.timer:Show()
    b:SetDurationText(b.timer, TimerOptions())
  end
end

local function InitDot(b, colorMap)
  b:SetSize(8, 8)
  b:EnableMouse(false)
  b.dot = b.dot or b:CreateTexture(nil, "ARTWORK")
  b.dot:SetAllPoints()
  b.dot:SetColorTexture(1, 1, 1, 1)
  b:ClearIcon()
  b:ClearDispelTypeTextures()
  b:AddDispelTypeTexture(b.dot, {
    showIcon = false, showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = false,
    style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
    customDispelColorMap = colorMap,
  })
end

local function NewContainer(parent, anchor, hdir)
  local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
  c:SetAllPoints(parent)
  c:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Horizontal)
  c:SetFlowLayoutMaximumLineSize(parent:GetWidth())
  c:SetFlowLayoutAnchorPoint(anchor)
  c:SetFlowLayoutGrowthDirection(hdir, -1)
  c:SetFlowLayoutPadding(0, 0, 0, 0)
  return c
end
local function Group(c, key, filter, max, candidates, init)
  c:AddAuraGroup(key, filter, { maxFrameCount = max, sortMethod = 0, sortDirection = 0,
    candidateFilters = candidates, initializeFrame = init })
  c:SetAuraGroupLayout(key, GROUP_LAYOUT)
end
local function DropContainer(c)
  if not c then return end
  c:SetEnabled(false)
  c:SetShown(false)
  c:SetUnit("none")
  c:SetParent(nil)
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

-- (Re)build every row's containers for the current settings. Cheap; runs on settings changes.
local function BuildContainers()
  if not USE_CONTAINERS then return end
  for _, row in ipairs(rows) do BuildRow(row) end
  for _, row in pairs(cells) do BuildRow(row) end
end

-- If the container API misbehaves, fall back to the manual drawing instead of breaking the box
local detected = false
function PKM_Rebuild()
  if not detected then
    detected = true
    USE_CONTAINERS = DetectContainers()
    if not USE_CONTAINERS then
      print("|cffff5555PKM:|r Blizzard aura containers unavailable (" .. containerWhy
        .. "). HoT icons will vanish in combat.")
    end
  end
  local ok, e = pcall(BuildContainers)
  if not ok then
    containerWhy = "build failed: " .. tostring(e)
    Report("aura containers failed, using fallback icons: " .. tostring(e))
    USE_CONTAINERS = false
    for _, row in ipairs(rows) do
      pcall(DropContainer, row.iconC); pcall(DropContainer, row.dotC)
      row.iconC, row.dotC = nil, nil
    end
  end
end

-- Point a row's containers at its unit (or nothing, in TEST mode / empty slot)
BindRow = function(row)
  if not row or not USE_CONTAINERS then return end
  local unit = row.slot:GetAttribute("unit")
  if testing or not unit then unit = "none" end
  for _, c in ipairs({ row.iconC, row.dotC }) do
    if c then
      if c:GetUnit() ~= unit then c:SetUnit(unit) else c:UpdateAllAuras() end
      c:SetShown(unit ~= "none")
      c:SetEnabled(unit ~= "none")
    end
  end
end
function PKM_BindRow(i) BindRow(rows[i]) end
for i, row in ipairs(rows) do
  row.slot:HookScript("OnAttributeChanged", function(_, name) if name == "unit" then PKM_BindRow(i) end end)
end

-- Green box / arrow around the selected group's Grid2 frames
local marker = CreateFrame("Frame", nil, UIParent)
marker:SetFrameStrata("HIGH")
marker:Hide()
local edges = {}
for k = 1, 4 do
  edges[k] = marker:CreateTexture(nil, "OVERLAY")
  edges[k]:SetColorTexture(1, 0.82, 0, 1) -- gold: green means "your target" in this addon
end
edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(2)
edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(2)
edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(2)
edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(2)
-- Arrow (ARROW style): small, just right of the group, pointing left at it (Blizzard's green
-- down-arrow, turned). Placed in UpdateMarker.
local arrow = marker:CreateTexture(nil, "OVERLAY")
arrow:SetTexture("Interface\\BUTTONS\\UI-MicroStream-Yellow")
arrow:SetSize(14, 14) -- small: it sits in the gap next to the group

local function SameUnit(a, b)
  if a == b then return true end
  local ok, r = pcall(function() return UnitIsUnit(a, b) == true end)
  return ok and r
end

local function UpdateMarker()
  local mode = PointerStyle()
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
  -- arrow: small, in the gap just right of this group, pointing left at it
  arrow:ClearAllPoints()
  arrow:SetRotation(-math.pi / 2)
  arrow:SetPoint("LEFT", marker, "RIGHT", -3, 0) -- touching the group's right edge
  arrow:SetShown(mode == "arrow")
  marker:Show()
end

-- ===== Your HoTs' remaining healing (HEAL FORECAST) =====
-- Your own casts are readable even in combat: when a HoT lands, read its total from the
-- tooltip ("Heals ... for 1349 over 12 sec", healing power included) and count it down.
-- The game won't say if it's dispelled early; it then just runs out on its own timer.
local HotRemaining -- (unit) -> remaining healing from your HoTs on that unit, or 0
do
  local mine = {} -- [guid] = { [spell name] = { total, dur, exp } }
  local sentTo = {} -- [castGUID] = target name (from UNIT_SPELLCAST_SENT)
  local getDesc = (C_Spell and C_Spell.GetSpellDescription) or GetSpellDescription
  local getName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
  local function Amount(spellID) -- total and seconds of the HoT part, from the tooltip
    local ok, d = pcall(getDesc, spellID)
    if not ok or type(d) ~= "string" or not Plain(d) then return end
    local amt, sec = d:match("([%d,]+) over ([%d%.]+) sec")
    amt, sec = amt and tonumber((amt:gsub(",", ""))), tonumber(sec)
    if amt and sec and sec > 0 then return amt, sec end
  end
  local function UnitByName(name) -- a group unit with this name
    if not name or name == "" or not Plain(name) then return end
    name = name:gsub("%-.*", "")
    local list = { "player" }
    for i = 1, 4 do list[#list + 1] = "party" .. i end
    for i = 1, 40 do list[#list + 1] = "raid" .. i end
    for _, u in ipairs(list) do
      if UnitExists(u) then
        local n = UnitName(u)
        if n and Plain(n) and n == name then return u end
      end
    end
  end
  local f = CreateFrame("Frame")
  pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SENT", "player")
  pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", "player")
  f:SetScript("OnEvent", function(_, event, _, a, b)
    pcall(function()
      if event == "UNIT_SPELLCAST_SENT" then -- (unit, target, castGUID, spellID)
        if b and Plain(b) then sentTo[b] = a end
        return
      end
      local castGUID, spellID = a, b -- (unit, castGUID, spellID)
      if not (spellID and Plain(spellID) and HOT_SET[spellID]) then return end
      local unit = UnitByName(castGUID and sentTo[castGUID])
      if castGUID then sentTo[castGUID] = nil end
      if not unit then
        unit = (UnitExists("target") and not UnitCanAttack("player", "target")) and "target" or "player"
      end
      local guid = UnitGUID(unit)
      local total, dur = Amount(spellID)
      if not (guid and Plain(guid) and total) then return end
      mine[guid] = mine[guid] or {}
      mine[guid][getName(spellID) or spellID] = { total = total, dur = dur, exp = GetTime() + dur }
    end)
  end)
  HotRemaining = function(unit)
    local ok, v = pcall(function()
      local guid = UnitGUID(unit)
      local list = guid and Plain(guid) and mine[guid]
      if not list then return 0 end
      local dead = UnitIsDeadOrGhost(unit)
      if dead and Plain(dead) then mine[guid] = nil; return 0 end
      local now, sum = GetTime(), 0
      for k, h in pairs(list) do
        if h.exp <= now then list[k] = nil
        else sum = sum + h.total * (h.exp - now) / h.dur end
      end
      return sum
    end)
    return ok and v or 0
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
  elseif not testing and unit and UnitExists(unit) then
    row.fakeHot = nil
    name, class = UnitName(unit), select(2, UnitClass(unit))
    -- health can be hidden from addons: pass it straight to the bar, no math
    hp, max = UnitHealth(unit), UnitHealthMax(unit)
    selected = UnitIsUnit(unit, "target")
    if not Plain(selected) then selected = false end
    if (ind or mode ~= "off") and not USE_CONTAINERS then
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

-- ==================== Raid frames (WHAT YOU SEE -> RAID: no Grid2 needed) ====================
-- One secure group header per raid group spawns secure unit-button cells (Blizzard's own way:
-- roster changes re-sort them even in combat; clicks, @mouseover and Clique work). Every cell is
-- built and drawn with the same MakeRow / LayoutRow / BuildRow / DrawRow as the box rows.
-- See docs/PLAN-raid-frames.md.
local raid -- the raid frames container (used by MOVE below)
do
  local RAID_GAP, CELL_H = 6, 20
  raid = CreateFrame("Frame", "PKMRaid", UIParent)
  raid:SetSize(100, 100)
  raid:SetPoint("CENTER", 0, -120)
  raid:SetMovable(true)
  raid:SetClampedToScreen(true)
  raid:Hide()
  local raidBg = raid:CreateTexture(nil, "BACKGROUND")
  raidBg:SetPoint("TOPLEFT")
  raidBg:SetColorTexture(0, 0, 0, 0.7)
  local raidTitle = raid:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  raidTitle:SetPoint("BOTTOMLEFT", raid, "TOPLEFT", 2, 1)

  local headers = {}
  local function InitCell(btn)
    if not btn or cells[btn] then return end
    local row = MakeRow(btn)
    row.isCell = true
    cells[btn] = row
    ClickCastFrames = ClickCastFrames or {}
    ClickCastFrames[btn] = true
    if not InCombatLockdown() then btn:RegisterForClicks("AnyUp") end
    btn:HookScript("OnAttributeChanged", function(_, n)
      if n == "unit" then BindRow(row); if PKM_Show then PKM_Show() end end
    end)
    LayoutRow(row)
    if USE_CONTAINERS then pcall(BuildRow, row) end
  end
  for g = 1, 8 do
    local h = CreateFrame("Frame", "PKMRaidGroup" .. g, raid, "SecureGroupHeaderTemplate")
    h:SetAttribute("template", "SecureUnitButtonTemplate")
    h:SetAttribute("groupFilter", tostring(g))
    h:SetAttribute("showRaid", true)
    if g == 1 then -- not in a raid: group 1 is you and your party (or just you)
      h:SetAttribute("showParty", true)
      h:SetAttribute("showPlayer", true)
      h:SetAttribute("showSolo", true)
    end
    h:SetAttribute("sortMethod", "INDEX")
    h:SetAttribute("point", "TOP")
    h:SetAttribute("yOffset", -1)
    h:SetAttribute("cellW", MINI_W - 4)
    -- runs in the secure environment when a cell is created (even in combat)
    h:SetAttribute("initialConfigFunction", [[
      self:SetWidth(self:GetParent():GetAttribute("cellW") or 122)
      self:SetHeight(20)
      self:SetAttribute("*type1", "target")
      self:GetParent():CallMethod("PKMInitCell", self:GetName())
    ]])
    h.PKMInitCell = function(_, name) InitCell(_G[name]) end
    h:Show()
    headers[g] = h
  end

  -- TEST mode: headers can only show real units, so a plain (non-secure) grid shows the fake raid
  local preview = CreateFrame("Frame", nil, raid)
  preview:SetAllPoints()
  preview:SetFrameLevel(raid:GetFrameLevel() + 10)
  preview:Hide()
  for k = 1, 40 do
    local gg, i = math.floor((k - 1) / 5) + 1, (k - 1) % 5 + 1
    local btn = CreateFrame("Button", nil, preview)
    btn:SetSize(MINI_W - 4, CELL_H)
    local row = MakeRow(btn)
    row.group, row.index = gg, i
    btn:SetScript("OnClick", function() -- click a fake cell: select its group and member
      if InCombatLockdown() then return end
      cycle:SetAttribute("group", gg)
      picked, pickedG = i, gg
      PKM_Show()
    end)
    previewCells[k] = row
  end

  -- Gold box / arrow on the selected group (green is your target, so this is gold)
  local raidMark = CreateFrame("Frame", nil, raid)
  raidMark:SetFrameLevel(raid:GetFrameLevel() + 20)
  raidMark:Hide()
  local rEdges = {}
  for k = 1, 4 do
    rEdges[k] = raidMark:CreateTexture(nil, "OVERLAY")
    rEdges[k]:SetColorTexture(1, 0.82, 0, 1)
  end
  rEdges[1]:SetPoint("TOPLEFT"); rEdges[1]:SetPoint("TOPRIGHT"); rEdges[1]:SetHeight(2)
  rEdges[2]:SetPoint("BOTTOMLEFT"); rEdges[2]:SetPoint("BOTTOMRIGHT"); rEdges[2]:SetHeight(2)
  rEdges[3]:SetPoint("TOPLEFT"); rEdges[3]:SetPoint("BOTTOMLEFT"); rEdges[3]:SetWidth(2)
  rEdges[4]:SetPoint("TOPRIGHT"); rEdges[4]:SetPoint("BOTTOMRIGHT"); rEdges[4]:SetWidth(2)
  local rArrow = raidMark:CreateTexture(nil, "OVERLAY")
  rArrow:SetTexture("Interface\\BUTTONS\\UI-MicroStream-Yellow")
  rArrow:SetSize(14, 14)
  rArrow:SetRotation(-math.pi / 2)
  rArrow:SetPoint("LEFT", raidMark, "RIGHT", -3, 0)

  -- Where a group's cell goes (raid-local offsets); same grid for real and TEST cells
  local function CellPos(g, i)
    local cw = MINI_W - 4 + Extra()
    local my = -4 - (i - 1) * (CELL_H + 1) -- members: always top to bottom
    if RaidVertical() then return 4, my - (g - 1) * (5 * (CELL_H + 1) + RAID_GAP) end -- groups under each other
    return 4 + (g - 1) * (cw + RAID_GAP), my -- groups side by side
  end

  function PKM_LayoutRaid()
    local cw = MINI_W - 4 + Extra()
    for _, row in ipairs(previewCells) do
      local x, y = CellPos(row.group, row.index)
      row.slot:ClearAllPoints()
      row.slot:SetPoint("TOPLEFT", raid, "TOPLEFT", x, y)
    end
    if InCombatLockdown() then return end
    raid:SetScale(PKM_DB and PKM_DB.scale or 1)
    local vert = RaidVertical()
    for g, h in ipairs(headers) do
      h:SetAttribute("cellW", cw)
      h:SetAttribute("point", "TOP") -- members always stack downward
      h:SetAttribute("xOffset", 0)
      h:SetAttribute("yOffset", -1)
      local x, y = CellPos(g, 1)
      h:ClearAllPoints()
      h:SetPoint("TOPLEFT", raid, "TOPLEFT", x, y)
    end
    local stackH = 5 * (CELL_H + 1)
    if vert then raid:SetSize(cw + 8, 8 * stackH + 7 * RAID_GAP + 8)
    else raid:SetSize(8 * cw + 7 * RAID_GAP + 8, stackH + 8) end
  end

  -- Pre-create every cell out of combat (5 per group), so nothing is built mid-fight
  function PKM_PrepareRaid()
    if InCombatLockdown() then return end
    local was = raid:IsShown()
    raid:Show()
    for _, h in ipairs(headers) do
      h:SetAttribute("startingIndex", -4)
      h:SetAttribute("startingIndex", 1)
    end
    raid:SetShown(was)
    local pos = PKM_DB and PKM_DB.raidPos
    if pos then
      raid:ClearAllPoints()
      raid:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    PKM_LayoutRaid()
  end

  function PKM_DrawRaid()
    local on = RaidOn()
    if not InCombatLockdown() then
      if raid:IsShown() ~= on then raid:SetShown(on) end
      for _, h in ipairs(headers) do
        local want = on and not testing
        if h:IsShown() ~= want then h:SetShown(want) end
      end
    end
    preview:SetShown(on and testing)
    if not on then return end
    local g = cycle:GetAttribute("group") or 1
    raidTitle:SetText((testing and "|cffff4040TEST|r " or "") .. "Group " .. g)
    -- draw cells; note the highest group in use: the background covers full 5-slot groups up to it
    local lastG = 1
    local function Note(gg) if gg > lastG then lastG = gg end end
    if testing then
      for k, row in ipairs(previewCells) do
        local fake = names[row.group] and names[row.group][row.index] or nil
        row.slot:SetShown(fake ~= nil)
        if fake then
          DrawRow(row, nil, fake, row.group == pickedG and picked == row.index, k)
          Note(row.group)
        end
      end
    else
      for btn, row in pairs(cells) do
        if btn:IsVisible() then
          DrawRow(row, btn:GetAttribute("unit"), nil, false, 1)
          for gg, h in ipairs(headers) do if btn:GetParent() == h then Note(gg) end end
        end
      end
    end
    local cw = MINI_W - 4 + Extra()
    local function GroupRect(gg) -- left, right, top, bottom of a full 5-slot group (raid-local)
      local x, y = CellPos(gg, 1)
      local _, y5 = CellPos(gg, 5)
      return x, x + cw, y, y5 - CELL_H
    end
    local _, r1, _, b1 = GroupRect(lastG)
    local _, rL, _, bL = GroupRect(1)
    raidBg:SetSize(math.max(r1, rL) + 4, -math.min(b1, bL) + 4)
    local l, r, t, b = GroupRect(g)
    raidMark:ClearAllPoints()
    raidMark:SetPoint("TOPLEFT", raid, "TOPLEFT", l - 2, t + 2)
    raidMark:SetSize(r - l + 4, t - b + 4)
    local style = MarkStyle()
    for _, e in ipairs(rEdges) do e:SetShown(style == "box") end
    rArrow:SetShown(style == "arrow")
    raidMark:Show()
  end
end

local function Draw()
  if box:IsShown() ~= ShowBox() and not InCombatLockdown() then box:SetShown(ShowBox()) end
  local g = cycle:GetAttribute("group") or 1
  header:SetText((testing and "|cffff4040TEST|r " or "") .. "Group " .. g)
  for i, row in ipairs(rows) do
    DrawRow(row, buttons[i]:GetAttribute("unit"), testing and names[g] and names[g][i] or nil, pickedG == g and picked == i, i)
  end
  if PKM_DrawRaid then PKM_DrawRaid() end
  UpdateMarker()
end
function PKM_Show()
  local ok, e = pcall(Draw)
  if not ok then Report(e) end
end
cycle:HookScript("OnAttributeChanged", function(_, name)
  if name == "group" then PKM_Show() end -- the target (and its outline) stays when groups change
end)

-- Countdown numbers on HoT icons. exp > 0: the aura's expiration time.
-- exp < 0: TEST mode, a looping fake timer of -exp seconds. Hidden values: no number.
function PKM_Timers()
  local now = GetTime()
  local all = {}
  for _, row in ipairs(rows) do all[#all + 1] = row end
  for _, row in pairs(cells) do all[#all + 1] = row end
  for _, row in ipairs(previewCells) do all[#all + 1] = row end
  for _, row in ipairs(all) do
    if row.bar:IsShown() then UpdateHotForecast(row) end
    for _, tex in ipairs(row.hots) do
      local left
      if tex.exp and tex:IsShown() then
        local exp = tex.exp
        left = Check(function()
          if exp < 0 then return -exp - (now % -exp) end
          if exp == 0 then return nil end -- no expiry
          return exp - now
        end, nil)
      end
      local swipe = TimerStyle() == "swipe"
      if swipe and left and left > 0 then
        tex.timer:Hide()
        local exp, dur = tex.exp, tex.dur
        local ok = pcall(function()
          if exp < 0 then -- TEST loop of -exp seconds
            tex.cd:SetCooldown(now - (now % -exp), -exp)
          elseif dur and dur > 0 then
            tex.cd:SetCooldown(exp - dur, dur)
          else error("no duration") end
        end)
        tex.cd:SetShown(ok)
      elseif left and left > 0 then
        tex.cd:Hide()
        if left >= 60 then tex.timer:SetText(math.ceil(left / 60) .. "m")
        else tex.timer:SetText(left < 10 and math.ceil(left) or math.floor(left + 0.5)) end
        if left <= 3 then tex.timer:SetTextColor(1, 0.3, 0.3)
        elseif left <= 6 then tex.timer:SetTextColor(1, 0.9, 0.2)
        else tex.timer:SetTextColor(1, 1, 1) end
        tex.timer:Show()
      else
        tex.timer:Hide()
        tex.cd:Hide()
      end
    end
  end
end

local watch = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE", "UNIT_HEAL_PREDICTION" }) do
  pcall(watch.RegisterEvent, watch, ev)
end
local acc, dirty = 0, true
watch:SetScript("OnEvent", function() dirty = true end)
watch:SetScript("OnUpdate", function(_, elapsed)
  acc = acc + elapsed
  if acc < 0.2 then return end
  acc = 0
  if dirty then dirty = false; PKM_Show() else UpdateMarker() end
  PKM_Timers()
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
  for i = 1, 5 do
    buttons[i]:SetAttribute("unit", units[cur][i])
    rows[i].slot:SetAttribute("unit", units[cur][i])
  end
  cycle:SetAttribute("group", cur)
  for i = 1, 5 do PKM_BindRow(i) end -- TEST on/off doesn't always change the unit attribute
  for _, row in pairs(cells) do BindRow(row) end
  PKM_Show()
  ClearOverrideBindings(cycle)
  SetOverrideBindingClick(cycle, true, PKM_DB.up, "PKMNext", "LeftButton")
  SetOverrideBindingClick(cycle, true, PKM_DB.down, "PKMNext", "RightButton")
end

local function Refresh()
  local ok, e = pcall(RefreshInner)
  if not ok then Report(e) end
end



-- ==================== Settings window (/pkm) ====================
-- Rule: a few clear choices, each one visibly changes the screen right away.
-- Every section has its own color and every choice is a little picture of what it does.
-- See docs/DESIGN.md before adding anything here.

local COLORS = {
  show    = { 0.30, 0.65, 1.00 }, -- blue
  detail  = { 0.35, 0.90, 0.45 }, -- green
  pointer = { 1.00, 0.75, 0.20 }, -- amber
  keys    = { 0.75, 0.50, 1.00 }, -- purple
  macros  = { 0.85, 0.85, 0.90 }, -- silver
  box     = { 0.25, 0.85, 0.80 }, -- teal
  dispel  = { 1.00, 0.40, 0.80 }, -- pink
  raid    = { 1.00, 0.55, 0.30 }, -- orange
  test    = { 1.00, 0.25, 0.25 }, -- red
}
local UI_W = 300
local ui = CreateFrame("Frame", "PKMWindow", UIParent, "BasicFrameTemplateWithInset")
ui:SetSize(UI_W, 400)
ui:SetPoint("CENTER")
ui:SetFrameStrata("DIALOG")
ui:SetMovable(true)
ui:SetClampedToScreen(true)
ui:EnableMouse(true)
ui:RegisterForDrag("LeftButton")
ui:SetScript("OnDragStart", function(self) self:StartMoving() end)
ui:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
ui:Hide()
tinsert(UISpecialFrames, "PKMWindow") -- Esc closes it
local title = ui:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
title:SetPoint("TOP", 0, -6)
title:SetText("Party Keybind Master")
-- Client badge, top-left of the title bar: green = tested here, amber = untested
local gameBadge = CreateFrame("Frame", nil, ui)
gameBadge:SetPoint("TOPLEFT", 6, -3)
gameBadge:SetSize(10, 16)
gameBadge.bg = gameBadge:CreateTexture(nil, "ARTWORK")
gameBadge.bg:SetAllPoints()
gameBadge.text = gameBadge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
gameBadge.text:SetPoint("CENTER")
gameBadge.text:SetText(GAME == "Forever" and "FOREVER" or GAME:upper())
local gc = GAME_TESTED and { 0.2, 0.75, 0.3 } or { 0.95, 0.65, 0.15 }
gameBadge.bg:SetColorTexture(gc[1] * 0.35, gc[2] * 0.35, gc[3] * 0.35, 0.95)
gameBadge.text:SetTextColor(gc[1], gc[2], gc[3])
gameBadge:SetWidth(math.min(gameBadge.text:GetStringWidth() + 10, 80))
gameBadge:EnableMouse(true)
gameBadge:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:AddLine("Game client: " .. GameLabel())
  GameTooltip:AddLine("Interface " .. GAME_BUILD, 0.7, 0.7, 0.7)
  if GAME_TESTED then
    GameTooltip:AddLine("Tested on this client.", 0.6, 1, 0.6, true)
  else
    GameTooltip:AddLine("Not tested on this client yet. It should mostly work; please report anything odd with /pkm probe.", 1, 0.8, 0.4, true)
  end
  GameTooltip:Show()
end)
gameBadge:SetScript("OnLeave", function() GameTooltip:Hide() end)
-- Build stamp: a dev deploy writes "dev <commit> <time>" here, so you can tell if /reload is needed
local BUILD = "@dev-build@" -- scripts/deploy-local.sh replaces this in the deployed copy
local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local version = BUILD:find("^@") and (getMeta and getMeta("PartyKeybindMaster", "Version") or "?") or BUILD
local stamp = ui:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
stamp:SetPoint("BOTTOMRIGHT", -10, 6)
stamp:SetText(version)
PKM_StampText = function()
  stamp:SetText(version .. "  |  icons: " .. (USE_CONTAINERS and "|cff55ff55game|r" or "|cffff5555addon|r"))
end

-- Tiny drawing kit for the tile pictures --------------------------
local DARK = { 0.12, 0.12, 0.12 }
local CLASSY = { { 1, 0.49, 0.04 }, { 0.78, 0.61, 0.43 }, { 1, 0.96, 0.41 }, { 0.41, 0.8, 0.94 }, { 0.9, 0.9, 0.9 } }
local function Rect(f, x, y, w, h, c, a)
  local t = f:CreateTexture(nil, "ARTWORK")
  t:SetPoint("TOPLEFT", x, -y)
  t:SetSize(w, h)
  t:SetColorTexture(c[1], c[2], c[3], a or 1)
  return t
end
local function Outline(f, x, y, w, h, c)
  Rect(f, x, y, w, 2, c); Rect(f, x, y + h - 2, w, 2, c)
  Rect(f, x, y, 2, h, c); Rect(f, x + w - 2, y, 2, h, c)
end
local function MiniBox(f, x, w) -- our small group window
  Rect(f, x, 0, w, 32, { 0, 0, 0 }, 0.85)
  for i = 1, 5 do Rect(f, x + 2, 2 + (i - 1) * 6, (w - 4) * (1 - (i % 3) * 0.2), 4, CLASSY[i]) end
end
local function RaidGrid(f, x, cols, style) -- someone's raid frames, group 2 highlighted
  for r = 1, 3 do
    for c = 1, cols do Rect(f, x + (c - 1) * 9, 3 + (r - 1) * 9, 8, 8, CLASSY[(c + r) % 5 + 1], 0.6) end
  end
  if style == "arrow" then
    local a = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    a:SetPoint("LEFT", f, "TOPLEFT", x + cols * 9 + 1, -16)
    a:SetText("<")
    a:SetTextColor(1, 0.82, 0)
  else
    Outline(f, x - 2, 10, cols * 9 + 3, 12, { 1, 0.82, 0 }) -- gold: the selected group
  end
end
local function Row(f, extras, icons) -- one row of the box, zoomed in
  local bx = 4
  if extras then
    Rect(f, 4, 10, 3, 14, { 1, 0, 0 })     -- threat strip
    bx = 10
  end
  local ex = extras and 58 or 66 -- bar's right end; the dispel square sits after it
  Rect(f, bx, 10, ex - bx, 14, DARK)
  Rect(f, bx, 10, (ex - bx) * 0.7, 14, { 0.85, 0.6, 0.35 })
  if extras then Rect(f, 60, 14, 6, 6, DISPEL.Magic) end -- dispel square
  for k = 1, icons do
    Rect(f, ex - 2 - k * 10, 12, 9, 10, k <= 2 and { 0.3, 0.95, 0.4 } or { 1, 0.9, 0.5 })
  end
end
local ART = {
  box     = function(f) MiniBox(f, 19, 30) end,
  pointer = function(f) RaidGrid(f, 13, 5, "box") end,
  both    = function(f) MiniBox(f, 0, 22); RaidGrid(f, 30, 4, "box") end,
  clean   = function(f) Row(f, false, 0) end,
  healer  = function(f) Row(f, true, 2) end,
  full    = function(f) Row(f, true, 4) end,
  outline = function(f) RaidGrid(f, 13, 5, "box") end,
  arrow   = function(f) RaidGrid(f, 10, 5, "arrow") end,
  raid    = function(f) Rect(f, 2, 0, 60, 32, { 0, 0, 0 }, 0.85); RaidGrid(f, 8, 5, "box") end,
  vertical = function(f) -- group stacks under each other
    for gi = 1, 2 do for r = 1, 5 do Rect(f, 22, 1 + (gi - 1) * 17 + (r - 1) * 3, 22, 2, CLASSY[(gi + r) % 5 + 1], 0.9) end end
    Outline(f, 20, 0, 26, 16, { 1, 0.82, 0 })
  end,
  horizontal = function(f) -- group stacks side by side
    for c = 1, 3 do for r = 1, 5 do Rect(f, 6 + (c - 1) * 19, 2 + (r - 1) * 6, 17, 5, CLASSY[(c + r) % 5 + 1], 0.8) end end
    Outline(f, 4 + 19, 0, 21, 33, { 1, 0.82, 0 })
  end,
}

-- Tiles: picture + label, lit up in the section color when chosen --
local function Tile(parent, w, h, label, art, tip)
  local t = CreateFrame("Button", nil, parent)
  t:SetSize(w, h)
  t.bg = t:CreateTexture(nil, "BACKGROUND")
  t.bg:SetAllPoints()
  t.edges = {}
  local function E(p1, p2, ew, eh)
    local e = t:CreateTexture(nil, "BORDER")
    e:SetPoint(p1); e:SetPoint(p2)
    if ew then e:SetWidth(ew) else e:SetHeight(eh) end
    t.edges[#t.edges + 1] = e
  end
  E("TOPLEFT", "TOPRIGHT", nil, 1); E("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
  E("TOPLEFT", "BOTTOMLEFT", 1); E("TOPRIGHT", "BOTTOMRIGHT", 1)
  t.art = CreateFrame("Frame", nil, t)
  t.art:SetSize(68, 32)
  t.art:SetPoint("TOP", 0, -5)
  if art then ART[art](t.art) end
  t.label = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  if art then t.label:SetPoint("BOTTOM", 0, 6) else t.label:SetPoint("CENTER") end
  t.label:SetText(label)
  local hl = t:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  t:SetScript("OnEnter", function(self)
    if not tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.label:GetText())
    GameTooltip:AddLine(tip, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  t:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return t
end
local function Paint(t, c, on)
  local k = 0.35
  if on then t.bg:SetColorTexture(c[1] * k, c[2] * k, c[3] * k, 0.95) else t.bg:SetColorTexture(0.06, 0.06, 0.06, 0.95) end
  for _, e in ipairs(t.edges) do e:SetColorTexture(c[1], c[2], c[3], on and 1 or 0.3) end
  t.art:SetAlpha(on and 1 or 0.4)
  local v = on and 1 or 0.6
  t.label:SetTextColor(v, v, v)
end

-- Sections stack top to bottom; ones that don't apply right now are hidden
local sections = {}
local function Section(key, heading, height, visible)
  local s = CreateFrame("Frame", nil, ui)
  s:SetSize(UI_W - 24, height)
  local c = COLORS[key]
  s.color, s.visible = c, visible
  local h = s:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h:SetPoint("TOPLEFT", 0, 0)
  h:SetText(heading)
  h:SetTextColor(c[1], c[2], c[3])
  local line = s:CreateTexture(nil, "ARTWORK")
  line:SetPoint("TOPLEFT", 0, -15)
  line:SetPoint("TOPRIGHT", 0, -15)
  line:SetHeight(1)
  line:SetColorTexture(c[1], c[2], c[3], 0.4)
  s.hint = s:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s.hint:SetPoint("TOPRIGHT", 0, -1)
  sections[#sections + 1] = s
  return s
end
local function Choices(s, list, setting) -- one row of picture tiles, pick one
  local n, gap = #list, 8
  local w = (UI_W - 24 - gap * (n - 1)) / n
  s.tiles = {}
  for i, ch in ipairs(list) do
    local t = Tile(s, w, 60, ch.label, ch.art or ch.value, ch.tip)
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -22)
    t.value = ch.value
    t:SetScript("OnClick", function() PKM_DB[setting] = ch.value; PKM_Changed() end)
    s.tiles[i] = t
  end
  s.setting = setting
end

local UpdateUI -- defined below

-- Test: big and first. Fills the box with a fake raid so you can try keys and settings solo.
-- Stays on until you click it off or enter combat.
local testSec = Section("test", "TEST", 84, function() return true end)
local testBtn = Tile(testSec, UI_W - 24, 60, "", nil,
  "Fake raid groups so you can cycle groups, click rows and try every setting while solo. Turns off by itself when combat starts.")
testBtn:SetPoint("TOPLEFT", 0, -22)
testBtn.art:ClearAllPoints()
testBtn.art:SetPoint("LEFT", 10, 0)
MiniBox(testBtn.art, 0, 18); MiniBox(testBtn.art, 23, 18); MiniBox(testBtn.art, 46, 18)
testBtn.label:ClearAllPoints()
testBtn.label:SetPoint("TOPLEFT", testBtn.art, "TOPRIGHT", 14, -1)
testBtn.label:SetFontObject("GameFontNormalLarge")
testBtn.sub = testBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
testBtn.sub:SetPoint("TOPLEFT", testBtn.label, "BOTTOMLEFT", 0, -4)
testBtn:SetScript("OnClick", function()
  if InCombatLockdown() then return print("PKM: leave combat first.") end
  testing, picked, pickedG = not testing, nil, nil
  Refresh()
  UpdateUI()
end)

local show = Section("show", "WHAT YOU SEE", 84, function() return true end)
Choices(show, {
  { value = "both", label = "BOTH", tip = "The small window plus the Grid2 marker." },
  { value = "box", label = "BOX", tip = "A small window with your selected group: names, health, and anything that needs attention." },
  { value = "pointer", label = "GRID2", tip = "No extra window. A gold marker shows the selected group right on your Grid2 raid frames." },
  { value = "raid", label = "RAID", tip = "This addon's own raid frames: everyone, every group, no Grid2 needed. The selected group gets a gold box or arrow." },
}, "show")

local detail = Section("detail", "HOW MUCH DETAIL", 84, ShowRows)
Choices(detail, {
  { value = "clean", label = "CLEAN", tip = "Names and health. Nothing else." },
  { value = "healer", label = "HEALER", tip = "Adds a threat strip, a dispel dot, and up to 3 of YOUR HoTs and shields." },
  { value = "full", label = "FULL", tip = "Like Healer, plus HoTs and shields from other healers (Renew, Riptide, Lifebloom...). Up to 5." },
}, "detail")
-- Sub-toggle, only when the box shows icons: big defensives take the first icon slot
local priBtn = Tile(detail, UI_W - 24, 30, "", nil,
  "Big defensives (BoP, Divine Shield, Ice Block, Shield Wall...) always take the first icon slot, from anyone, any duration.")
priBtn:SetPoint("TOPLEFT", 0, -88)
priBtn.art:ClearAllPoints()
priBtn.art:SetPoint("LEFT", 8, 0)
priBtn.art:SetSize(40, 16)
Rect(priBtn.art, 0, 2, 26, 12, { 0.85, 0.6, 0.35 })
Rect(priBtn.art, 28, 2, 12, 12, { 0.55, 0.75, 1 })
priBtn.label:ClearAllPoints()
priBtn.label:SetPoint("LEFT", priBtn.art, "RIGHT", 10, 0)
priBtn:SetScript("OnClick", function() PKM_DB.priorityBuffs = not PKM_DB.priorityBuffs; PKM_Changed() end)
-- Sub-toggle: how a HoT shows its time left. Picture = an icon with "8" or a half swipe.
local timerBtn = Tile(detail, UI_W - 24, 30, "", nil,
  "How HoT icons show time left: a number, or the default UI's clock swipe (dark, clearing clockwise).")
timerBtn:SetPoint("TOPLEFT", 0, -122)
timerBtn.art:ClearAllPoints()
timerBtn.art:SetPoint("LEFT", 8, 0)
timerBtn.art:SetSize(40, 16)
Rect(timerBtn.art, 12, 1, 14, 14, { 0.55, 0.75, 1 })
timerBtn.num = timerBtn.art:CreateFontString(nil, "OVERLAY")
timerBtn.num:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
timerBtn.num:SetPoint("TOPLEFT", 12, -1)
timerBtn.num:SetSize(14, 14)
timerBtn.num:SetText("8")
timerBtn.swipe = {
  Rect(timerBtn.art, 12, 1, 7, 14, { 0, 0, 0 }, 0.7),  -- left half dark
  Rect(timerBtn.art, 19, 8, 7, 7, { 0, 0, 0 }, 0.7),   -- bottom-right quarter dark
}
timerBtn.label:ClearAllPoints()
timerBtn.label:SetPoint("LEFT", timerBtn.art, "RIGHT", 10, 0)
timerBtn:SetScript("OnClick", function()
  PKM_DB.timerStyle = TimerStyle() == "swipe" and "numbers" or "swipe"
  PKM_Changed()
end)
-- Sub-toggle: HoT forecast. Picture = a health bar with a green "still to come" part after it.
local fcBtn = Tile(detail, UI_W - 24, 30, "", nil,
  "After the health: bright green = what your HoTs will still heal, pale green = heals being cast on them. Reaches the end = they'll be topped off.")
fcBtn:SetPoint("TOPLEFT", 0, -156)
fcBtn.art:ClearAllPoints()
fcBtn.art:SetPoint("LEFT", 8, 0)
fcBtn.art:SetSize(40, 16)
Rect(fcBtn.art, 0, 2, 40, 12, { 0.12, 0.12, 0.12 })
Rect(fcBtn.art, 0, 2, 22, 12, { 0.85, 0.6, 0.35 })
Rect(fcBtn.art, 22, 2, 12, 12, { 0.3, 1, 0.4 }, 0.6)
fcBtn.label:ClearAllPoints()
fcBtn.label:SetPoint("LEFT", fcBtn.art, "RIGHT", 10, 0)
fcBtn:SetScript("OnClick", function() PKM_DB.forecast = not ForecastOn(); PKM_Changed() end)

-- Raid frames: how the group stacks are arranged (RAID mode only)
local raidSec = Section("raid", "RAID LAYOUT", 84, RaidOn)
Choices(raidSec, {
  { value = "vertical", label = "VERTICAL", tip = "Group stacks one under another." },
  { value = "horizontal", label = "HORIZONTAL", tip = "Group stacks side by side." },
}, "raidLayout")

local pointer = Section("pointer", "POINTER STYLE", 84, function() return PointerStyle() ~= "off" or RaidOn() end)
Choices(pointer, {
  { value = "box", art = "outline", label = "BOX", tip = "Gold box around the selected group." },
  { value = "arrow", label = "ARROW", tip = "Small gold arrow just right of the selected group, pointing at it." },
}, "pointerMark")

-- Dispels: presets on top set the four kind toggles below, so you always see what a preset did.
-- Click a kind to flip it on its own; the preset that matches (if any) lights up.
local dispelSec = Section("dispel", "DISPELS YOU CARE ABOUT", 136, function() return ShowRows() and IndicatorsOn() end)
local myClassName, myClass = UnitClass("player")
local function Set(list) local t = {}; for _, k in ipairs(list) do t[k] = true end; return t end
local function ClassSet()
  local s = CLASS_DISPELS[myClass] or {}
  local t = {}
  for _, k in ipairs(DISPEL_ORDER) do if s[k] then t[k] = true end end
  return t
end
local PRESETS = {
  { label = "ALL", set = function() return Set(DISPEL_ORDER) end, tip = "Dot shows any Curse, Magic, Disease or Poison." },
  { label = (myClassName or "MY CLASS"):upper(), set = ClassSet, tip = "Only what your class can remove." },
  { label = "NONE", set = function() return {} end, tip = "No dispel dot at all." },
}
if not CLASS_DISPELS[myClass] then table.remove(PRESETS, 2) end -- class can't dispel: no class preset
local function Dots(f, set) -- little row of colored dots, one per kind in the set
  local n = 0
  for _, k in ipairs(DISPEL_ORDER) do if set[k] then n = n + 1 end end
  local x = 34 - (n * 12 - 4) / 2
  for _, k in ipairs(DISPEL_ORDER) do
    if set[k] then
      Rect(f, x, 6, 8, 8, DISPEL[k]); x = x + 12
    end
  end
  if n == 0 then Outline(f, 30, 6, 8, 8, { 0.4, 0.4, 0.4 }) end
end
local function SameSet(a, b)
  for _, k in ipairs(DISPEL_ORDER) do if (a[k] or false) ~= (b[k] or false) then return false end end
  return true
end
dispelSec.presets = {}
do
  local gap = 8
  local w = (UI_W - 24 - gap * (#PRESETS - 1)) / #PRESETS
  for i, p in ipairs(PRESETS) do
    local t = Tile(dispelSec, w, 44, p.label, nil, p.tip)
    t.label:ClearAllPoints()
    t.label:SetPoint("BOTTOM", 0, 5)
    t.art:SetHeight(20)
    Dots(t.art, p.set())
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -22)
    t:SetScript("OnClick", function() PKM_DB.dispel = p.set(); PKM_Changed() end)
    t.preset = p
    dispelSec.presets[i] = t
  end
  local caption = dispelSec:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("TOPLEFT", 0, -72)
  caption:SetText("or pick exactly which ones:")
  caption:SetTextColor(0.8, 0.8, 0.8)
  dispelSec.kinds = {}
  w = (UI_W - 24 - gap * 3) / 4
  for i, k in ipairs(DISPEL_ORDER) do
    local t = Tile(dispelSec, w, 40, k:upper(), nil, "Show the dot for " .. k .. ". Click to flip.")
    t.label:ClearAllPoints()
    t.label:SetPoint("BOTTOM", 0, 5)
    t.art:SetHeight(18)
    Rect(t.art, 29, 6, 10, 10, DISPEL[k])
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -90)
    t:SetScript("OnClick", function() PKM_DB.dispel[k] = not PKM_DB.dispel[k] or nil; PKM_Changed() end)
    t.kind = k
    dispelSec.kinds[i] = t
  end
end

-- Keys: look like keycaps, click one then press the new key
local keys = Section("keys", "SWITCH GROUP KEYS", 62, function() return true end)
local waiting
local keycaps = {}
for i, which in ipairs({ "up", "down" }) do
  local w = (UI_W - 24 - 8) / 2
  local cap = Tile(keys, w, 26, "", nil,
    "Click, then press the key you want. Esc cancels. Can't be changed in combat.")
  cap:SetPoint("TOPLEFT", (i - 1) * (w + 8), -36)
  cap.label:SetFontObject("GameFontHighlight")
  local caption = keys:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("BOTTOM", cap, "TOP", 0, 3)
  caption:SetText(which == "up" and "Next group" or "Previous group")
  caption:SetTextColor(0.8, 0.8, 0.8)
  cap.which = which
  keycaps[which] = cap
end

-- Target macros: one click creates "/click PKM1".."PKM5" macros, then drag them from here to your bar
local MACRO_ICON = "Spell_Nature_Rejuvenation"
local function MacroName(i) return "PKM " .. i end
local function HaveMacro(i) return (GetMacroIndexByName(MacroName(i)) or 0) > 0 end
local function CreateTargetMacros()
  if InCombatLockdown() then return print("PKM: leave combat first.") end
  local need = 0
  for i = 1, 5 do if not HaveMacro(i) then need = need + 1 end end
  if need == 0 then return end
  local account, character = GetNumMacros()
  local perChar
  if account + need <= (MAX_ACCOUNT_MACROS or 36) then perChar = nil
  elseif character + need <= (MAX_CHARACTER_MACROS or 18) then perChar = 1
  else return print("PKM: no room for " .. need .. " more macros. Delete a few in /macro and try again.") end
  for i = 1, 5 do
    if not HaveMacro(i) then
      local ok, e = pcall(CreateMacro, MacroName(i), MACRO_ICON, "/click PKM" .. i, perChar)
      if not ok then Report(e) end
    end
  end
  print("PKM: target macros ready. Drag them from the settings window onto your bar.")
end

local macroSec = Section("macros", "TARGET GROUP MEMBERS 1-5", 74, function() return true end)
local makeBtn = Tile(macroSec, UI_W - 24, 40, "CREATE TARGET MACROS", nil,
  "Makes 5 macros (PKM 1 - PKM 5). Each targets that member of your selected group. Then drag them onto your action bar and bind 1-5 to them.")
makeBtn:SetPoint("TOPLEFT", 0, -22)
makeBtn:SetScript("OnClick", function() CreateTargetMacros(); UpdateUI() end)
local macroTiles = {}
do
  local gap = 6
  local w = (UI_W - 24 - gap * 4) / 5
  for i = 1, 5 do
    local t = Tile(macroSec, w, 40, "", nil, "Drag onto your action bar. Targets member " .. i .. " of the selected group.")
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -22)
    local ic = t:CreateTexture(nil, "ARTWORK")
    ic:SetSize(28, 28)
    ic:SetPoint("CENTER")
    ic:SetTexture("Interface\\Icons\\" .. MACRO_ICON)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t.label:SetFontObject("GameFontNormalLarge")
    t.label:SetText(i)
    t.label:SetTextColor(1, 1, 1)
    t.label:SetShadowOffset(1, -1)
    t:RegisterForDrag("LeftButton")
    local function Pick()
      if InCombatLockdown() then return print("PKM: leave combat first.") end
      PickupMacro(MacroName(i))
    end
    t:SetScript("OnDragStart", Pick)
    t:SetScript("OnClick", Pick)
    macroTiles[i] = t
  end
  macroSec.hint:SetText("|cff999999drag to your bar|r")
end

-- Box: size and position, both change the box live
local boxSec = Section("box", "SIZE & PLACE", 88, ShowRows)
local minus = Tile(boxSec, 30, 26, "-", nil, "Smaller")
minus:SetPoint("TOPLEFT", 0, -24)
local sizeText = boxSec:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
sizeText:SetPoint("LEFT", minus, "RIGHT", 0, 0)
sizeText:SetWidth(56)
local plus = Tile(boxSec, 30, 26, "+", nil, "Bigger")
plus:SetPoint("LEFT", minus, "RIGHT", 56, 0)
local moveBtn = Tile(boxSec, 130, 26, "", nil, "Unlock the box and drag it anywhere. Click again to lock. (Also: right-click the minimap icon.)")
moveBtn:SetPoint("TOPRIGHT", 0, -24)
-- Width: stretches the box, mostly the health bar, so longer names fit
local wMinus = Tile(boxSec, 30, 26, "-", nil, "Narrower")
wMinus:SetPoint("TOPLEFT", 0, -58)
local widthText = boxSec:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
widthText:SetPoint("LEFT", wMinus, "RIGHT", 0, 0)
widthText:SetWidth(56)
local wPlus = Tile(boxSec, 30, 26, "+", nil, "Wider: longer names, longer health bars")
wPlus:SetPoint("LEFT", wMinus, "RIGHT", 56, 0)
local widthHint = boxSec:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
widthHint:SetPoint("LEFT", wPlus, "RIGHT", 10, 0)
widthHint:SetText("width: wider = longer names")

local function Layout()
  local y = -30
  for _, s in ipairs(sections) do
    if s.visible() then
      s:ClearAllPoints()
      s:SetPoint("TOPLEFT", ui, "TOPLEFT", 12, y)
      s:Show()
      y = y - s:GetHeight() - 10
    else
      s:Hide()
    end
  end
  ui:SetHeight(-y + 4)
end

-- Color key, attached to the right; only shown when the box has colors to explain
local legend = CreateFrame("Frame", nil, ui)
legend:SetSize(200, 318)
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
  { head = "Thin strip on left: threat on the mob" },
  { c = THREAT.low, t = "Gray: under 50%" },
  { c = THREAT.yellow, t = "Yellow: 50-75%" },
  { c = THREAT.orange, t = "Orange: 75-99%, it'll turn soon" },
  { c = THREAT.red, t = "Red: 100%+, it's on them" },
  { head = "Green after the health: heal forecast" },
  { c = { 0.2, 1, 0.3 }, t = "Bright: your HoTs, still to heal" },
  { c = { 0.7, 1, 0.7 }, t = "Pale: heals being cast on them" },
  { head = "Dot: something to dispel" },
  { c = DISPEL.Curse, t = "Purple: Curse" },
  { c = DISPEL.Magic, t = "Blue: Magic" },
  { c = DISPEL.Disease, t = "Brown-orange: Disease" },
  { c = DISPEL.Poison, t = "Green: Poison" },
}
local ly = -28
for _, e in ipairs(KEY) do
  local fs = legend:CreateFontString(nil, "OVERLAY", e.head and "GameFontNormalSmall" or "GameFontHighlightSmall")
  if e.head then
    ly = ly - 4
    fs:SetPoint("TOPLEFT", 10, ly)
    fs:SetTextColor(1, 0.82, 0)
    fs:SetText(e.head)
  else
    local sw = legend:CreateTexture(nil, "ARTWORK")
    sw:SetSize(12, 12)
    sw:SetPoint("TOPLEFT", 10, ly)
    sw:SetColorTexture(unpack(e.c))
    fs:SetPoint("LEFT", sw, "RIGHT", 6, 0)
    fs:SetText(e.t)
  end
  ly = ly - 16
end

local unlocked = false
local SetUnlocked
UpdateUI = function()
  if not PKM_DB then return end
  for _, s in ipairs(sections) do
    if s.tiles then
      for _, t in ipairs(s.tiles) do Paint(t, s.color, PKM_DB[s.setting] == t.value) end
    end
  end
  local needGrid = PKM_DB.show ~= "box" and not Grid2Frame
  show.hint:SetText(needGrid and "|cffff5555Grid2 not found|r" or "")
  for which, cap in pairs(keycaps) do
    Paint(cap, COLORS.keys, waiting == which)
    cap.label:SetText(waiting == which and "press a key..." or PKM_DB[which])
  end
  for _, t in ipairs(dispelSec.presets) do Paint(t, COLORS.dispel, SameSet(PKM_DB.dispel, t.preset.set())) end
  for _, t in ipairs(dispelSec.kinds) do Paint(t, DISPEL[t.kind], PKM_DB.dispel[t.kind] == true) end
  Paint(testBtn, COLORS.test, testing)
  priBtn:SetShown(IndicatorsOn())
  timerBtn:SetShown(IndicatorsOn())
  fcBtn:SetShown(IndicatorsOn())
  Paint(fcBtn, COLORS.detail, ForecastOn())
  fcBtn.label:SetText("HEAL FORECAST: " .. (ForecastOn() and "ON" or "OFF"))
  detail:SetHeight(IndicatorsOn() and 188 or 84)
  Paint(timerBtn, COLORS.detail, true)
  local sw = TimerStyle() == "swipe"
  timerBtn.label:SetText("HoT TIMERS: " .. (sw and "CLOCK SWIPE" or "NUMBERS"))
  timerBtn.num:SetShown(not sw)
  for _, t in ipairs(timerBtn.swipe) do t:SetShown(sw) end
  Paint(priBtn, COLORS.detail, PKM_DB.priorityBuffs)
  priBtn.label:SetText("BIG DEFENSIVES FIRST: " .. (PKM_DB.priorityBuffs and "ON" or "OFF"))
  testBtn.label:SetText(testing and "TEST RAID: ON" or "TEST RAID: OFF")
  testBtn.sub:SetText(testing and "Fake groups loaded." or "Click to load fake raid groups.")
  local have = true
  for i = 1, 5 do have = have and HaveMacro(i) end
  makeBtn:SetShown(not have)
  Paint(makeBtn, COLORS.macros, true)
  macroSec.hint:SetShown(have)
  for _, t in ipairs(macroTiles) do t:SetShown(have); Paint(t, COLORS.macros, true); t.art:SetAlpha(1) end
  sizeText:SetText(math.floor((PKM_DB.scale or 1) * 100 + 0.5) .. "%")
  Paint(minus, COLORS.box, false)
  Paint(plus, COLORS.box, false)
  Paint(wMinus, COLORS.box, false)
  Paint(wPlus, COLORS.box, false)
  widthText:SetText(Extra() == 0 and "normal" or ("+" .. Extra()))
  Paint(moveBtn, COLORS.box, unlocked)
  moveBtn.label:SetText(unlocked and "DONE MOVING" or "MOVE")
  legend:SetShown(ShowRows() and IndicatorsOn())
  Layout()
end
function PKM_Changed() ApplyLayout(); PKM_Rebuild(); UpdateUI(); PKM_Show() end

local function StopWaiting()
  waiting = nil
  if not InCombatLockdown() then ui:EnableKeyboard(false) end
  UpdateUI()
end
for which, cap in pairs(keycaps) do
  cap:SetScript("OnClick", function()
    if InCombatLockdown() then return print("PKM: leave combat first.") end
    waiting = which
    ui:EnableKeyboard(true)
    UpdateUI()
  end)
end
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
ui:EnableKeyboard(false)

local SIZES = { 0.8, 1, 1.25, 1.5, 2 }
local function Step(d)
  local cur = PKM_DB.scale or 1
  local idx = 2
  for i, v in ipairs(SIZES) do if v == cur then idx = i end end
  PKM_DB.scale = SIZES[math.max(1, math.min(#SIZES, idx + d))]
  PKM_Changed()
end
local function WidthStep(d)
  local idx = 1
  for i, v in ipairs(WIDTHS) do if v == Extra() then idx = i end end
  PKM_DB.width = WIDTHS[math.max(1, math.min(#WIDTHS, idx + d))]
  PKM_Changed()
end
wMinus:SetScript("OnClick", function() WidthStep(-1) end)
wPlus:SetScript("OnClick", function() WidthStep(1) end)
minus:SetScript("OnClick", function() Step(-1) end)
plus:SetScript("OnClick", function() Step(1) end)

ui:SetScript("OnShow", function() PKM_StampText(); UpdateUI() end)
ui:SetScript("OnHide", function() if waiting then StopWaiting() end end)

SLASH_PKM1 = "/pkm"
-- Probes + slash command, scoped so their locals don't count toward Lua's 200-local limit
do
  -- Copy window: chat can't be copied, so probe output also goes here, pre-selected for Ctrl+C
  local copyLines
  local function Out(line)
    print(line)
    if copyLines then copyLines[#copyLines + 1] = (line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  end
  local copyFrame
  local function ShowCopy(text)
    if not copyFrame then
      copyFrame = CreateFrame("Frame", "PKMCopyFrame", UIParent, "BasicFrameTemplateWithInset")
      copyFrame:SetSize(560, 320)
      copyFrame:SetPoint("CENTER")
      copyFrame:SetFrameStrata("DIALOG")
      copyFrame:SetMovable(true)
      copyFrame:EnableMouse(true)
      copyFrame:RegisterForDrag("LeftButton")
      copyFrame:SetScript("OnDragStart", copyFrame.StartMoving)
      copyFrame:SetScript("OnDragStop", copyFrame.StopMovingOrSizing)
      tinsert(UISpecialFrames, "PKMCopyFrame")
      local t = copyFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      t:SetPoint("TOP", 0, -6)
      t:SetText("PKM probe  -  Ctrl+C to copy, Esc to close")
      local sf = CreateFrame("ScrollFrame", nil, copyFrame, "UIPanelScrollFrameTemplate")
      sf:SetPoint("TOPLEFT", 12, -30)
      sf:SetPoint("BOTTOMRIGHT", -32, 10)
      local eb = CreateFrame("EditBox", nil, sf)
      eb:SetMultiLine(true)
      eb:SetFontObject(ChatFontNormal)
      eb:SetWidth(510)
      eb:SetAutoFocus(false)
      eb:SetScript("OnEscapePressed", function() copyFrame:Hide() end)
      eb:SetScript("OnMouseUp", function(self) self:HighlightText() end) -- click = select all again
      sf:SetScrollChild(eb)
      copyFrame.edit = eb
    end
    copyFrame:Show()
    copyFrame.edit:SetText(text)
    copyFrame.edit:SetFocus()
    copyFrame.edit:HighlightText()
  end
  local function Copyable(f, ...)
    copyLines = {}
    f(...)
    local text = table.concat(copyLines, "\n")
    copyLines = nil
    ShowCopy(text)
  end

  -- /pkm probe: which values this client hides from addons ("secret"), so we know
  -- which features can work on real players. Prints one line per check.
  local function Probe(unit)
    unit = (unit and unit ~= "") and unit or (UnitExists("target") and "target" or "player")
    local function Say(label, ok, v)
      local state
      if not ok then state = "|cffff5555error|r"
      elseif v == nil then state = "|cff999999nil (nothing to check)|r"
      elseif issecretvalue and issecretvalue(v) then state = "|cffff5555SECRET|r"
      else state = "|cff55ff55readable|r (" .. tostring(v) .. ")" end
      Out("  " .. label .. ": " .. state)
    end
    local function Try(label, f) local ok, v = pcall(f); Say(label, ok, v) end
    local function Has(label, v) Out("  " .. label .. ": " .. (v and "|cff55ff55yes|r" or "|cffff5555no|r")) end
    Out("|cff88ccffPKM probe|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. ")" .. (InCombatLockdown() and " IN COMBAT" or ""))
    Out("  client: " .. GameLabel() .. ", interface " .. GAME_BUILD .. ", addon " .. version)
    Has("issecretvalue exists", issecretvalue)
    Try("UnitHealth", function() return UnitHealth(unit) end)
    Try("UnitHealthMax", function() return UnitHealthMax(unit) end)
    Try("UnitIsUnit(target)", function() return UnitIsUnit(unit, "target") end)
    Try("UnitThreatSituation", function() return UnitThreatSituation(unit) end)
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    Has("C_UnitAuras.GetAuraDataByIndex", get)
    if get then
      local okB, b = pcall(get, unit, 1, "HELPFUL")
      if okB and b then
        Try("buff name", function() return b.name end)
        Try("buff duration", function() return b.duration end)
        Try("buff sourceUnit", function() return b.sourceUnit end)
        Try("buff icon", function() return b.icon end)
      else Out("  buff: |cff999999none on unit (put a buff on it to test)|r") end
      local okD, d = pcall(get, unit, 1, "HARMFUL")
      if okD and d then
        Try("debuff name", function() return d.name end)
        Try("debuff dispelName", function() return d.dispelName end)
      else Out("  debuff: |cff999999none on unit|r") end
    end
    Has("UnitHealthPercent", UnitHealthPercent)
    Has("UnitHealthMissing", UnitHealthMissing)
    Has("C_CurveUtil (color by secret value)", C_CurveUtil)
    Has("Blizzard aura containers (box uses them)", USE_CONTAINERS)
    Out("  containers status: " .. containerWhy)
    Try("box width / row width", function()
      return math.floor(box:GetWidth()) .. " / " .. math.floor(rows[1].slot:GetWidth()) .. " (extra " .. Extra() .. ")"
    end)
    if UnitHealthPercent then Try("UnitHealthPercent", function() return UnitHealthPercent(unit) end) end
  end

  -- /pkm probe heals [unit]: what a "HoT forecast" could use on this client (docs/PLAN-hot-forecast.md).
  -- Run it IN COMBAT, a few seconds after putting a HoT on the unit.
  local healLog = { casts = 0 }
  local healWatch = CreateFrame("Frame")
  pcall(healWatch.RegisterUnitEvent, healWatch, "UNIT_SPELLCAST_SUCCEEDED", "player")
  healWatch:SetScript("OnEvent", function(_, _, ...)
    local _, castGUID, spellID = ...
    healLog.casts = healLog.casts + 1
    healLog.castSpell, healLog.castGUID, healLog.castTime = spellID, castGUID, GetTime()
    healLog.castCombat = InCombatLockdown()
    healLog.castTarget = UnitGUID and UnitGUID("target")
  end)

  local function ProbeHeals(unit)
    unit = (unit and unit ~= "") and unit or (UnitExists("target") and "target" or "player")
    local function Say(label, ok, v)
      local state
      if not ok then state = "|cffff5555error|r " .. tostring(v):sub(1, 90)
      elseif v == nil then state = "|cff999999nil|r"
      elseif issecretvalue and issecretvalue(v) then state = "|cffff5555SECRET|r"
      else state = "|cff55ff55readable|r (" .. tostring(v) .. ")" end
      Out("  " .. label .. ": " .. state)
    end
    local function Try(label, f, ...) local ok, v = pcall(f, ...); Say(label, ok, v) end
    local function Has(label, v) Out("  " .. label .. ": " .. (v and "|cff55ff55yes|r" or "|cffff5555no|r")) end
    Out("|cff88ccffPKM heals probe|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. ")"
      .. (InCombatLockdown() and " IN COMBAT" or " (out of combat: run again in combat too)"))
    Out("  client: " .. GameLabel() .. ", interface " .. GAME_BUILD .. ", addon " .. version)

    Out(" Your casts (UNIT_SPELLCAST_SUCCEEDED):")
    Out("  casts seen since login: " .. healLog.casts)
    if healLog.casts > 0 then
      Say("last spellID", true, healLog.castSpell)
      Say("last castGUID", true, healLog.castGUID)
      Say("target GUID at cast", true, healLog.castTarget)
      Out("  last cast was " .. (healLog.castCombat and "IN combat" or "out of combat")
        .. ", " .. math.floor(GetTime() - healLog.castTime) .. "s ago")
    end

    Out(" Your healing power and spells:")
    Has("GetSpellBonusHealing", GetSpellBonusHealing)
    if GetSpellBonusHealing then Try("GetSpellBonusHealing()", GetSpellBonusHealing) end
    local known = {}
    local isKnown = IsPlayerSpell or IsSpellKnown
    if isKnown then
      for _, id in ipairs(HOT_IDS) do
        local ok, k = pcall(isKnown, id)
        if ok and k then known[#known + 1] = id end
      end
    end
    local getName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
    local knownNames = {}
    for _, id in ipairs(known) do knownNames[#knownNames + 1] = tostring(getName(id)) .. " " .. id end
    Out("  HoT ranks you know: " .. (#knownNames > 0 and table.concat(knownNames, ", ") or "none found"))
    local top = known[#known]
    if top then
      local desc = C_Spell and C_Spell.GetSpellDescription or GetSpellDescription
      if desc then Try("description of " .. top, function() return (desc(top)):sub(1, 200) end) end
      local prev = known[#known - 1]
      if desc and prev then Try("description of " .. prev, function() return (desc(prev)):sub(1, 200) end) end
    end

    Out(" HoT aura on " .. unit .. " (your own):")
    if UnitCanAttack("player", unit) then
      Out("  |cffffbb33" .. unit .. " is an enemy: target yourself or a friend with your HoT on them|r")
    end
    local byName = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    Has("C_UnitAuras.GetAuraDataBySpellName", byName)
    local seenName = {}
    for _, id in ipairs(known) do
      local n = getName(id)
      if n and not seenName[n] and byName then
        seenName[n] = true
        local ok, a = pcall(byName, unit, n, "HELPFUL|PLAYER")
        if not ok then Say(n .. " by name", false, a)
        elseif a then
          Out("  " .. n .. ": found")
          Try("   duration", function() return a.duration end)
          Try("   expirationTime", function() return a.expirationTime end)
          Try("   points[1] (tick amount?)", function() return a.points and a.points[1] end)
          Try("   points[2]", function() return a.points and a.points[2] end)
          Try("   timeMod", function() return a.timeMod end)
        end
      end
    end
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if get then
      local ok, a = pcall(get, unit, 1, "HELPFUL|PLAYER")
      if not ok then Say("first own buff by index", false, a)
      elseif a then
        Try("first own buff: name", function() return a.name end)
        Try("first own buff: points[1]", function() return a.points and a.points[1] end)
      else Out("  first own buff by index: |cff999999none|r") end
    end

    Out(" Built-in heal prediction:")
    Has("UnitGetIncomingHeals", UnitGetIncomingHeals)
    if UnitGetIncomingHeals then
      Try("UnitGetIncomingHeals(unit)", UnitGetIncomingHeals, unit)
      Try("UnitGetIncomingHeals(unit, player)", UnitGetIncomingHeals, unit, "player")
    end
    Has("UnitGetTotalAbsorbs", UnitGetTotalAbsorbs)
    if UnitGetTotalAbsorbs then Try("UnitGetTotalAbsorbs", UnitGetTotalAbsorbs, unit) end
    Has("CreateUnitHealPredictionCalculator", CreateUnitHealPredictionCalculator)
    Has("UnitGetDetailedHealPrediction", UnitGetDetailedHealPrediction)
    if CreateUnitHealPredictionCalculator then
      local ok, calc = pcall(CreateUnitHealPredictionCalculator)
      if ok and calc then
        if UnitGetDetailedHealPrediction then
          Try("UnitGetDetailedHealPrediction(unit, player, calc)", function()
            UnitGetDetailedHealPrediction(unit, "player", calc); return "called"
          end)
        end
        local mt = getmetatable(calc)
        local idx = mt and type(mt.__index) == "table" and mt.__index or (type(calc) == "table" and calc) or {}
        local methods = {}
        for k, v in pairs(idx) do if type(v) == "function" then methods[#methods + 1] = k end end
        table.sort(methods)
        Out("  calculator methods: " .. (#methods > 0 and table.concat(methods, ", ") or "(none listed, trying likely names)"))
        if #methods == 0 then
          for _, m in ipairs({ "GetIncomingHeals", "GetIncomingHealsFromHealer", "GetIncomingHealsFromOthers",
            "GetPredictedValues", "GetHealAbsorbs", "GetTotalDamageAbsorbs", "GetDamageAbsorbs",
            "GetHealth", "GetMaxHealth", "GetMissingHealth", "GetIncomingHealsClamped" }) do
            local ok2, f = pcall(function() return calc[m] end)
            if ok2 and f then methods[#methods + 1] = m end
          end
          Out("  found by name: " .. (#methods > 0 and table.concat(methods, ", ") or "none"))
        end
        for _, m in ipairs(methods) do
          if m:match("^Get") then Try("  calc:" .. m .. "()", function() return calc[m](calc) end) end
          if m == "GetPredictedValues" then
            local okp, tbl = pcall(calc[m], calc)
            if okp and type(tbl) == "table" then
              for k2, v2 in pairs(tbl) do Say("    ." .. tostring(k2), true, v2) end
            end
          end
        end
      else
        Say("CreateUnitHealPredictionCalculator()", false, calc)
      end
    end
  end

  -- /pkm probe auras [unit]: runs the real buff scan and prints what it did with each buff
  local function ProbeAuras(unit)
    unit = (unit and unit ~= "") and unit or (UnitExists("target") and "target" or "player")
    local function Show(v)
      if v == nil then return "nil" end
      if issecretvalue and issecretvalue(v) then return "|cffff5555SECRET|r" end
      return tostring(v)
    end
    Out("|cff88ccffPKM buffs|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. "), detail=" .. Detail()
      .. ", max icons=" .. HotsMax() .. (InCombatLockdown() and ", IN COMBAT" or ""))
    Out("  client: " .. GameLabel() .. ", interface " .. GAME_BUILD .. ", addon " .. version)
    local printed = {}
    local ok, e = pcall(Scan, unit, function(pass, i, name, source, dur, verdict)
      if not printed[pass] then
        printed[pass] = true
        Out(({ mine = " Yours (game-filtered):", all = " All buffs:", debuffs = " Debuffs:" })[pass] or pass)
      end
      if i == 0 then return Out("  |cffff5555" .. verdict .. "|r") end
      local color = verdict:find("^SHOWN") and "|cff55ff55" or "|cff999999"
      Out(("  #%d %s  src=%s dur=%s -> %s%s|r"):format(i, Show(name), Show(source), Show(dur), color, verdict))
    end)
    if not ok then Out("  |cffff5555scan error:|r " .. tostring(e)) end
    if not printed.mine then Out(" Yours (game-filtered): none") end
  end

  SlashCmdList.PKM = function(msg)
    msg = (msg or ""):lower()
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")
    if cmd == "probe" and arg:match("^heals") then return Copyable(ProbeHeals, arg:match("^heals%s*(.*)$")) end
    if cmd == "probe" and arg:match("^auras") then return Copyable(ProbeAuras, arg:match("^auras%s*(.*)$")) end
    if cmd == "probe" then return Copyable(Probe, arg) end
    if cmd ~= "" then -- unknown word: say so instead of silently opening the window
      print("|cff88ccffPKM|r unknown command '" .. cmd .. "'. Commands:")
      print("  /pkm  - open / close settings")
      print("  /pkm probe [unit]  - check which values this client hides from addons")
      print("  /pkm probe auras [unit]  - list buffs and why each is shown or skipped on the box")
      print("  /pkm probe heals [unit]  - HoT forecast check: run in combat with your HoT on the unit")
      return
    end
    if not PKM_DB then return end
    ui:SetShown(not ui:IsShown())
  end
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
  PKM_DB.scale = PKM_DB.scale or 1
  PKM_DB.show = PKM_DB.show or "box"
  PKM_DB.detail = PKM_DB.detail or "healer"
  PKM_DB.pointerStyle = nil -- replaced by pointerMark (pre-release: no migration)
  PKM_DB.pointerMark = PKM_DB.pointerMark == "arrow" and "arrow" or "box"
  if PKM_DB.priorityBuffs == nil then PKM_DB.priorityBuffs = true end
  if not PKM_DB.dispel then -- first run: what your class can remove, or everything
    local mine = CLASS_DISPELS[select(2, UnitClass("player"))]
    PKM_DB.dispel = {}
    for _, k in ipairs(DISPEL_ORDER) do PKM_DB.dispel[k] = mine == nil or mine[k] == true end
  end
  if event == "PLAYER_REGEN_ENABLED" then ResetBlockedPasses() end
  if event == "PLAYER_LOGIN" then
    PKM_PrepareRaid() -- create the raid cells first, so the aura containers get built for them
    PKM_Rebuild()
    if not GAME_TESTED then
      print("|cff88ccffPKM:|r running on " .. GameLabel() .. ". Please report anything odd (/pkm probe).")
    end
  end
  if event == "PLAYER_REGEN_DISABLED" then
    -- fires just before lockdown: drop test mode so real targeting works
    if waiting then StopWaiting() end
    if unlocked then SetUnlocked(false) end -- the drag overlay would block row clicks in a fight
    testing = false
  end
  ApplyLayout()
  Refresh()
  if ui:IsShown() then UpdateUI() end
end)

-- Unlock / move / relock (always starts locked)
-- Moving is started/stopped in one place, with a safety net: if the mouse button is up
-- but we still think we're moving (a missed drag-stop), stop. The box can never stay stuck.
local moving, moveTarget = false, nil
local mover = CreateFrame("Frame")
mover:Hide()
function PKM_BoxMove(start, target) -- target: the box (default) or the raid frames
  if start then
    if moving or not unlocked or InCombatLockdown() then return end
    moving, moveTarget = true, target or box
    moveTarget:StartMoving()
    mover:Show()
  elseif moving then
    moving = false
    mover:Hide()
    moveTarget:StopMovingOrSizing()
    local point, _, rel, x, y = moveTarget:GetPoint()
    if moveTarget == box then PKM_DB.pos = { point, rel, x, y } else PKM_DB.raidPos = { point, rel, x, y } end
  end
end
mover:SetScript("OnUpdate", function()
  if not IsMouseButtonDown("LeftButton") or InCombatLockdown() then PKM_BoxMove(false) end
end)

-- While unlocked, one plain overlay covers the whole box and takes every click, so it
-- doesn't matter what's underneath (rows, icons, gaps). Moving starts on mouse-down.
local function MakeHandle(parent, area, target)
  local handle = CreateFrame("Frame", nil, parent)
  handle:SetAllPoints(area)
  handle:SetFrameLevel(parent:GetFrameLevel() + 50)
  handle:EnableMouse(true)
  handle:Hide()
  local tint = handle:CreateTexture(nil, "OVERLAY")
  tint:SetAllPoints()
  tint:SetColorTexture(0.1, 0.8, 0.1, 0.3)
  local text = handle:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("CENTER")
  text:SetText("DRAG TO MOVE\n|cffaaaaaaright-click: done|r")
  handle:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then PKM_BoxMove(true, target) end
  end)
  handle:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then SetUnlocked(false) else PKM_BoxMove(false) end
  end)
  return handle
end
local handle = MakeHandle(box, bg, box)
local raidHandle = MakeHandle(raid, raid, raid)

function SetUnlocked(on)
  if on and InCombatLockdown() then return end
  if not on then PKM_BoxMove(false) end
  unlocked = on
  handle:SetShown(on and ShowBox())
  raidHandle:SetShown(on and RaidOn())
  if ui:IsShown() then UpdateUI() end
end
box:SetMovable(true)
box:SetClampedToScreen(true)
moveBtn:SetScript("OnClick", function() SetUnlocked(not unlocked) end)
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
local mmRing = icon:CreateTexture(nil, "OVERLAY")
mmRing:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmRing:SetSize(53, 53)
mmRing:SetPoint("TOPLEFT")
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
