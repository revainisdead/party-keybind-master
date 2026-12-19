-- Party Target Master: debug app / Probe (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local GAME_BUILD, GameLabel, Extra, box, rows = ns.GAME_BUILD, ns.GameLabel, ns.Extra, ns.box, ns.rows
local HotsMax, HOT_IDS, Scan, ui, version = ns.HotsMax, ns.HOT_IDS, ns.Scan, ns.ui, ns.version

SLASH_PTM1 = "/ptm"
ns.debug = ns.debug or {}
-- About square and the size of an icon (screen px)
function ns.debug.IconSized(w, h) return w >= 12 and w <= 90 and h >= 12 and h <= 90 and math.abs(w - h) <= 4 end
-- Who a frame belongs to: the name of the nearest named frame at or above it (UIParent / WorldFrame say nothing)
function ns.debug.Owner(f)
  for _ = 1, 30 do
    if not f then break end
    local n = f:GetName()
    if n == "UIParent" or n == "WorldFrame" then break end
    if n then return n end
    f = f:GetParent()
  end
  return "unnamed"
end
-- Probes + slash command, scoped so their locals don't count toward Lua's 200-local limit
do
  -- Copy window: chat can't be copied, so probe output also goes here, pre-selected for Ctrl+C
  local copyLines
  local quiet -- ALL: copy window only, no chat flood
  local function Out(line)
    if not quiet then print(line) end
    if copyLines then copyLines[#copyLines + 1] = (line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  end
  local copyFrame
  local function ShowCopy(text)
    if not copyFrame then
      copyFrame = CreateFrame("Frame", "PTMCopyFrame", UIParent, "BasicFrameTemplateWithInset")
      copyFrame:SetSize(560, 320)
      copyFrame:SetPoint("CENTER")
      copyFrame:SetFrameStrata("FULLSCREEN_DIALOG") -- above the settings window
      copyFrame:SetMovable(true)
      copyFrame:EnableMouse(true)
      copyFrame:RegisterForDrag("LeftButton")
      copyFrame:SetScript("OnDragStart", copyFrame.StartMoving)
      copyFrame:SetScript("OnDragStop", copyFrame.StopMovingOrSizing)
      tinsert(UISpecialFrames, "PTMCopyFrame")
      local t = copyFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      t:SetPoint("TOP", 0, -6)
      t:SetText("PTM DEBUG output (testing / bug reports)  -  Ctrl+C to copy, Esc to close")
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

  -- /ptm probe: which values this client hides from addons ("secret"), so we know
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
    Out("|cffff9933PTM DEBUG|r |cff88ccffclient values|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. ")" .. (InCombatLockdown() and " IN COMBAT" or ""))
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
    Has("Blizzard aura containers (box uses them)", S.USE_CONTAINERS)
    Out("  containers status: " .. S.containerWhy)
    Try("box width / row width", function()
      return math.floor(box:GetWidth()) .. " / " .. math.floor(rows[1].slot:GetWidth()) .. " (extra " .. Extra() .. ")"
    end)
    if UnitHealthPercent then Try("UnitHealthPercent", function() return UnitHealthPercent(unit) end) end
  end

  -- /ptm probe heals [unit]: what a "HoT forecast" could use on this client (docs/PLAN-hot-forecast.md).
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
    Out("|cffff9933PTM DEBUG|r |cff88ccffheals|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. ")"
      .. (InCombatLockdown() and " IN COMBAT" or " (out of combat: run again in combat too)"))
    Out("  client: " .. GameLabel() .. ", interface " .. GAME_BUILD .. ", addon " .. version)

    Out(" Own-HoT forecast (bright green):")
    for _, line in ipairs(ns.HotDebug()) do Out("  " .. line) end
    Try("forecast on " .. unit .. " now", function() return math.floor(ns.HotRemaining(unit)) end)
    for _, id in ipairs({ 774, 25299, 139, 25315, 8936, 9858 }) do
      local nm = ((C_Spell and C_Spell.GetSpellName) or GetSpellInfo)(id)
      if nm then
        local t, d = ns.HotAmount(id)
        Out("  tooltip " .. nm .. " (" .. id .. "): " .. (t and (t .. " over " .. d .. " sec") or "|cffff5555no match|r"))
      end
    end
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

  -- /ptm probe auras [unit]: runs the real buff scan and prints what it did with each buff
  local function ProbeAuras(unit)
    unit = (unit and unit ~= "") and unit or (UnitExists("target") and "target" or "player")
    local function Show(v)
      if v == nil then return "nil" end
      if issecretvalue and issecretvalue(v) then return "|cffff5555SECRET|r" end
      return tostring(v)
    end
    Out("|cffff9933PTM DEBUG|r |cff88ccffauras|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. "), detail=" .. ((ns.MatchingPreset() or {}).key or "custom")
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

  -- /ptm probe health [unit]: can a low-health color work in combat? Health is hidden from addons
  -- in combat, but the game may still turn it into a color through a curve (like the threat strip).
  local testBar
  local function ProbeHealth(unit)
    unit = (unit and unit ~= "") and unit or (UnitExists("target") and "target" or "player")
    local function Say(label, ok, v)
      local state
      if not ok then state = "|cffff5555error|r " .. tostring(v):sub(1, 90)
      elseif v == nil then state = "|cff999999nil|r"
      elseif issecretvalue and issecretvalue(v) then state = "|cffffaa33SECRET|r (fine if a bar accepts it)"
      else state = "|cff55ff55readable|r (" .. tostring(v) .. ")" end
      Out("  " .. label .. ": " .. state)
    end
    local function Try(label, f) local ok, v = pcall(f); Say(label, ok, v) end
    local function Has(label, v) Out("  " .. label .. ": " .. (v and "|cff55ff55yes|r" or "|cffff5555no|r")) end
    Out("|cffff9933PTM DEBUG|r |cff88ccfflow health|r on " .. unit .. " (" .. tostring(UnitName(unit)) .. ")"
      .. (InCombatLockdown() and " IN COMBAT" or " (out of combat: run again in combat too)"))
    Out("  client: " .. GameLabel() .. ", interface " .. GAME_BUILD .. ", addon " .. version)
    Has("UnitHealthPercent", UnitHealthPercent)
    Has("C_CurveUtil.CreateColorCurve", C_CurveUtil and C_CurveUtil.CreateColorCurve)
    Has("CurveConstants", CurveConstants)
    Try("UnitHealth", function() return UnitHealth(unit) end)
    Try("UnitHealthMax", function() return UnitHealthMax(unit) end)
    if not UnitHealthPercent then return Out("  -> no UnitHealthPercent: a low-health color can't work in combat here.") end
    Try("UnitHealthPercent(unit)  [0-1 or 0-100?]", function() return UnitHealthPercent(unit) end)
    Try("UnitHealthPercent(unit, true)  [with incoming heals]", function() return UnitHealthPercent(unit, true) end)
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve) then return end
    -- red under 25%, orange under 50%, white above; one curve for each possible scale
    local function Curve(scale)
      local c = C_CurveUtil.CreateColorCurve()
      c:SetType(Enum.LuaCurveType.Step)
      c:AddPoint(0, CreateColor(1, 0.1, 0.1, 1))
      c:AddPoint(0.25 * scale, CreateColor(1, 0.6, 0.1, 1))
      c:AddPoint(0.5 * scale, CreateColor(1, 1, 1, 1))
      return c
    end
    local c1, c100 = Curve(1), Curve(100)
    Try("UnitHealthPercent(unit, false, curve 0-1):GetRGB red", function() return (UnitHealthPercent(unit, false, c1):GetRGB()) end)
    Try("UnitHealthPercent(unit, false, curve 0-100):GetRGB red", function() return (UnitHealthPercent(unit, false, c100):GetRGB()) end)
    Try("curve 0-1:Evaluate(UnitHealthPercent) red", function() return (c1:Evaluate(UnitHealthPercent(unit)):GetRGB()) end)
    Try("curve 0-100:Evaluate(UnitHealthPercent) red", function() return (c100:Evaluate(UnitHealthPercent(unit)):GetRGB()) end)
    -- where could a hidden color (or a hidden alpha) go? Each sink is tried on its own.
    if not testBar then
      testBar = CreateFrame("StatusBar", nil, UIParent)
      testBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
      testBar.tex = testBar:CreateTexture(nil, "ARTWORK")
      testBar.fs = testBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      testBar:Hide()
    end
    local function Sink(label, f)
      local ok, e = pcall(function()
        local col = UnitHealthPercent(unit, false, c1)
        f(col)
      end)
      Out("  " .. label .. ": " .. (ok and "|cff55ff55ACCEPTED|r" or ("|cffff5555refused|r " .. tostring(e):sub(1, 70))))
    end
    Out(" Where a hidden color can go:")
    Sink("bar:SetStatusBarColor(r,g,b)", function(col) testBar:SetStatusBarColor(col:GetRGB()) end)
    Sink("bar:GetStatusBarTexture():SetVertexColor", function(col) testBar:GetStatusBarTexture():SetVertexColor(col:GetRGB()) end)
    Sink("texture:SetVertexColor", function(col) testBar.tex:SetVertexColor(col:GetRGB()) end)
    Sink("texture:SetColorTexture", function(col) testBar.tex:SetColorTexture(col:GetRGB()) end)
    Sink("fontString:SetTextColor", function(col) testBar.fs:SetTextColor(col:GetRGB()) end)
    Sink("texture:SetVertexColor(colorObject)", function(col) testBar.tex:SetVertexColor(col) end)
    Sink("bar:SetStatusBarColor(colorObject)", function(col) testBar:SetStatusBarColor(col) end)
    -- or a red overlay whose ALPHA comes from a curve (1 under 25%, 0 above)
    if C_CurveUtil.CreateCurve then
      local ok, e = pcall(function()
        local ac = C_CurveUtil.CreateCurve()
        ac:SetType(Enum.LuaCurveType.Step)
        ac:AddPoint(0, 1); ac:AddPoint(0.25, 0)
        local a = UnitHealthPercent(unit, false, ac)
        Say("UnitHealthPercent(unit, false, alpha curve)", true, a)
        testBar.tex:SetAlpha(a)
      end)
      Out("  texture:SetAlpha(hidden alpha): " .. (ok and "|cff55ff55ACCEPTED|r" or ("|cffff5555refused|r " .. tostring(e):sub(1, 70))))
    else Has("C_CurveUtil.CreateCurve", false) end
    Out("  -> Any ACCEPTED line means a low-health color can work. Paste this back.")
  end

  -- Containers: which unit each row's aura containers follow (wrong unit = auras shown on the wrong row)
  local function ProbeContainers()
    Out("|cffff9933PTM DEBUG|r |cff88ccffcontainers|r" .. (InCombatLockdown() and ", IN COMBAT" or ""))
    Out("  client: " .. GameLabel() .. ", interface " .. GAME_BUILD .. ", addon " .. version)
    Out("  in use: " .. tostring(S.USE_CONTAINERS) .. (S.containerWhy and (" (" .. S.containerWhy .. ")") or ""))
    local function One(label, row)
      local u = row.slot:GetAttribute("unit")
      local parts = {}
      for _, k in ipairs({ "iconC", "dotC", "ccC" }) do
        local c = row[k]
        if c then
          local okU, gu = pcall(c.GetUnit, c)
          local okE, en = pcall(c.IsEnabled, c)
          parts[#parts + 1] = ("%s=%s/game:%s %s %s"):format(k:sub(1, -2), tostring(row.auraVis and row.auraUnit or "off"),
            okU and tostring(gu) or "?", c:IsShown() and "shown" or "hidden", okE and (en and "on" or "off") or "?")
        end
      end
      Out(("  %s unit=%s (%s): %s"):format(label, tostring(u), tostring(u and UnitName(u)),
        #parts > 0 and table.concat(parts, ", ") or "no containers"))
    end
    Out("  dispel box: " .. tostring(S.boxWhy or "not built yet"))
    for i, row in ipairs(ns.rows or {}) do
      One("row " .. i, row)
      local n, vis = 0, 0
      for b in pairs(row.boxButtons or {}) do
        n = n + 1
        local okV, v = pcall(b.IsVisible, b)
        if okV and issecretvalue and issecretvalue(v) then vis = "hidden from addons"
        elseif okV and v and type(vis) == "number" then vis = vis + 1 end
      end
      Out(("      dot buttons: %d made, %s visible; dot area %s"):format(n, tostring(vis), row.dotClip and (row.dotClip:IsVisible() and "visible" or "hidden") or "none"))
    end
    local n = 0
    for _, row in pairs(ns.cells or {}) do if row.iconC or row.dotC or row.ccC then n = n + 1 end end
    Out("  raid cells with containers: " .. n)
    -- Self-check: everything showing inside our aura containers should be an icon we set up
    local stray, seen, unknown = 0, 0, 0
    local function ScanStray(row, label)
      for _, kind in ipairs({ "iconC", "dotC", "ccC" }) do
        local c = row[kind]
        if c then
          for _, b in ipairs({ c:GetChildren() }) do
            local ok, vis = pcall(b.IsVisible, b)
            if not ok or not ns.Plain(vis) then unknown = unknown + 1
            elseif vis then
              seen = seen + 1
              local ours = b.icon or b.dot
              if not ours or (kind == "dotC" and b.icon) then
                stray = stray + 1
                if stray <= 8 then
                  local okI, info = pcall(function()
                    return ("%dx%d obj=%s name=%s"):format(b:GetWidth(), b:GetHeight(), b:GetObjectType(), tostring(b:GetName()))
                  end)
                  Out(("  not set up by us, in %s's %s: %s"):format(label, kind, okI and info or tostring(info)))
                end
              end
            end
          end
        end
      end
    end
    for i, row in ipairs(ns.rows or {}) do ScanStray(row, "box row " .. i) end
    for _, row in pairs(ns.cells or {}) do ScanStray(row, tostring(row.curUnit or "raid cell")) end
    Out(("  aura icons we can see: %d, not set up by us: %d, hidden from addons: %d"):format(seen, stray, unknown))
    if seen == 0 then Out("  (0 does not prove there are none: the game may not show them to addons; see ICONS)") end
  end

  -- ICONS: every aura container on screen, ours or another addon's, with its owner, unit and place: to find out
  -- which addon draws an icon. The icons themselves may be hidden from addons, the containers
  -- that hold them are not. Also what's under the mouse. (Boss "private" auras can't be listed at all.)
  local function ProbeIcons()
    Out("|cffff9933PTM DEBUG|r |cff88ccfficons|r: who can draw aura icons right now" .. (InCombatLockdown() and ", IN COMBAT" or ""))
    local function Show(v)
      if not ns.Plain(v) then return "SECRET" end
      if type(v) == "number" then return tostring(math.floor(v + 0.5)) end
      return tostring(v)
    end
    local function Get(f, method)
      local ok, v = pcall(function() return f[method](f) end)
      if not ok then return "?" end
      return v
    end
    local function Owner(f) local ok, n = pcall(ns.debug.Owner, f); return ok and n or "?" end
    local function Place(f) -- in UIParent units, like the raid frame's numbers
      local ok, text = pcall(function()
        local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        return ("left=%d bottom=%d %dx%d"):format(f:GetLeft() * k, f:GetBottom() * k, f:GetWidth() * k, f:GetHeight() * k)
      end)
      return ok and text or "place unknown"
    end
    local ours = {} -- container -> its row
    local function Own(row) for _, k in ipairs({ "iconC", "dotC", "ccC" }) do if row[k] then ours[row[k]] = row end end end
    for _, list in ipairs({ ns.rows or {}, ns.petRows or {}, ns.cells or {} }) do for _, row in pairs(list) do Own(row) end end
    -- PTM's own: from the rows themselves (the frame walk below may not hand them out)
    local mine, off, secret = 0, 0, 0
    for c, row in pairs(ours) do
      local vis = Get(c, "IsVisible")
      if not ns.Plain(vis) then secret = secret + 1 end
      if not ns.Plain(vis) or vis == true then
        mine = mine + 1
        local cu, ru = Show(Get(c, "GetUnit")), Show(row.slot:GetAttribute("unit"))
        if cu ~= ru then
          off = off + 1
          if off <= 20 then Out(("  PTM, WRONG UNIT: follows %s, its row is %s; %s"):format(cu, ru, Place(c))) end
        end
      end
    end
    Out(("  PTM's own on screen: %d (%d of them can't be checked), on the wrong unit: %d"):format(mine, secret, off))
    -- Everyone else's: aura containers, and any icon-sized frame on or near our raid frames
    local near -- left, right, bottom, top of the raid frames plus a margin, in screen px
    pcall(function()
      local bgf, k = ns.raidBg, ns.raid:GetEffectiveScale()
      near = { bgf:GetLeft() * k - 80, bgf:GetRight() * k + 80, bgf:GetBottom() * k - 80, bgf:GetTop() * k + 120 }
    end)
    local function IconNear(f)
      local ok, yes = pcall(function()
        local k = f:GetEffectiveScale()
        local l, bt, w, h = f:GetLeft() * k, f:GetBottom() * k, f:GetWidth() * k, f:GetHeight() * k
        return ns.debug.IconSized(w, h) and l + w > near[1] and l < near[2] and bt + h > near[3] and bt < near[4]
      end)
      return ok and yes
    end
    local okF, e = pcall(function()
      local walked, forbidden, others, icons = 0, 0, 0, 0
      local f = EnumerateFrames()
      while f do
        walked = walked + 1
        if f:IsForbidden() then forbidden = forbidden + 1
        elseif not ours[f] then
          local vis = Get(f, "IsVisible")
          if not ns.Plain(vis) or vis == true then
            if type(f.AddAuraGroup) == "function" then
              others = others + 1
              if others <= 40 then
                Out(("  OTHER icon holder: %s  unit=%s on=%s  %s"):format(Owner(f), Show(Get(f, "GetUnit")), Show(Get(f, "IsEnabled")), Place(f)))
              end
            elseif near and IconNear(f) then
              local who = Owner(f)
              if not who:find("^PTM") then
                icons = icons + 1
                if icons <= 40 then Out(("  ICON-SIZED near the raid frames: %s (%s)  %s"):format(who, f:GetObjectType(), Place(f))) end
              end
            end
          end
        end
        f = EnumerateFrames(f)
      end
      Out(("  not PTM's: %d icon holders, %d icon-sized frames near the raid frames (%d frames looked at, %d off limits to addons)"):format(
        others, icons, walked, forbidden))
    end)
    if not okF then Out("  list error: " .. tostring(e)) end
    local okM, err = pcall(function()
      local under = GetMouseFoci and GetMouseFoci() or {}
      for _, f in ipairs(under) do
        if not f:IsForbidden() then Out("  under the mouse: " .. Owner(f) .. " (" .. f:GetObjectType() .. ") " .. Place(f)) end
      end
      if #under == 0 then Out("  under the mouse: nothing that takes the mouse") end
    end)
    if not okM then Out("  mouse error: " .. tostring(err)) end
  end

  -- Debuffs on each row's member: name and dispel type, as this client hands them to addons
  local function ProbeDebuffs()
    Out("|cffff9933PTM DEBUG|r |cff88ccffdebuffs|r on the box rows" .. (InCombatLockdown() and ", IN COMBAT" or ""))
    local care = {}
    for k, on in pairs(PTM_DB and PTM_DB.dispel or {}) do if on then care[#care + 1] = k end end
    table.sort(care)
    Out("  DISPEL ticked: " .. (#care > 0 and table.concat(care, ", ") or "none"))
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    local function Show(v)
      if v == nil then return "nil" end
      if issecretvalue and issecretvalue(v) then return "SECRET" end
      return tostring(v)
    end
    for i, row in ipairs(ns.rows or {}) do
      local u = row.slot:GetAttribute("unit")
      if u and UnitExists(u) then
        local okV, vis = pcall(UnitIsVisible, u)
        Out(("  row %d %s (%s) visible=%s"):format(i, u, Show(UnitName(u)), okV and Show(vis) or "?"))
        local any = false
        for k = 1, 40 do
          local ok, a = pcall(get, u, k, "HARMFUL")
          if not ok then Out("    blocked: " .. tostring(a)); break end
          if not a then break end
          any = true
          Out(("    #%d %s  type=%s  id=%s"):format(k, Show(a.name), Show(a.dispelName), Show(a.spellId)))
        end
        if not any then Out("    no debuffs") end
      end
    end
  end

  -- Blizzard frames: who is hiding the game's party / raid frames (KEEP should leave them alone)
  local function ProbeBlizz()
    Out("|cffff9933PTM DEBUG|r |cff88ccffBlizzard frames|r")
    local done, hooked = ns.BlizzState()
    local n = 0; for _ in pairs(done or {}) do n = n + 1 end
    Out("  setting: " .. tostring(ns.BlizzHide()) .. ", our frames on screen: " .. tostring(ns.ShowRows()))
    Out("  hidden by PTM this session: " .. n .. " frames, raid hook: " .. tostring(hooked))
    local function F(label, f)
      if not f then return Out("  " .. label .. ": none") end
      local ok, txt = pcall(function()
        local par = f:GetParent()
        return ("shown=%s visible=%s alpha=%.2f scale=%.3f parent=%s"):format(tostring(f:IsShown()), tostring(f:IsVisible()),
          f:GetAlpha(), f:GetScale(), par and (par:GetName() or "unnamed") or "nil")
      end)
      Out("  " .. label .. ": " .. (ok and txt or ("error " .. tostring(txt))))
    end
    F("PartyFrame", _G.PartyFrame)
    F("PartyMemberFrame1", _G.PartyMemberFrame1)
    F("CompactPartyFrame", _G.CompactPartyFrame)
    F("CompactRaidFrameManager", _G.CompactRaidFrameManager)
    F("CompactRaidFrameContainer", _G.CompactRaidFrameContainer)
    local getCVar = (C_CVar and C_CVar.GetCVar) or _G.GetCVar
    for _, cv in ipairs({ "useCompactPartyFrames", "raidOptionShowBorders" }) do
      local ok, v = pcall(getCVar, cv)
      Out("  cvar " .. cv .. ": " .. (ok and tostring(v) or "?"))
    end
    local g2 = _G.Grid2
    local hb = g2 and g2.db and g2.db.profile and g2.db.profile.hideBlizzard
    if g2 then
      local parts = {}
      for k, v in pairs(type(hb) == "table" and hb or {}) do if v then parts[#parts + 1] = k end end
      table.sort(parts)
      Out("  Grid2 loaded, its 'hide Blizzard frames': " .. (#parts > 0 and table.concat(parts, ", ") or "none"))
    else
      Out("  Grid2 not loaded")
    end
  end

  -- Groups + pets: what the box / raid frames hold right now (TEST groups, group keys, pet rows), and errors
  local function ProbeGroups()
    Out("|cffff9933PTM DEBUG|r |cff88ccffGroups + pets|r")
    local cycle = ns.cycle
    Out(("  mode=%s testing=%s raid=%s petsOn=%s inCombat=%s"):format(tostring(PTM_DB.show), tostring(ns.S.testing),
      tostring(IsInRaid()), tostring(ns.PetsOn()), tostring(InCombatLockdown())))
    Out(("  shown group=%s  keys up=%s down=%s"):format(tostring(cycle:GetAttribute("group")), tostring(PTM_DB.up), tostring(PTM_DB.down)))
    Out(("  target's group (secure): %s; you as a target: %s; last party number=%s in group %s, stand-in=%s"):format(
      tostring(SecureCmdOptionParse("[@target,noexists] none; [@target,party] mine; [@target,raid] other; none")),
      tostring(SecureCmdOptionParse("[@player,party] mine; [@player,raid] other; none")),
      tostring(cycle:GetAttribute("lastIdx")), tostring(cycle:GetAttribute("lastG")), tostring(cycle:GetAttribute("standIn"))))
    Out("  in combat, the box follows a target picked another way: " .. (cycle:GetAttribute("aimOk") and "yes"
      or "no (needs a raid where the game tells your group apart; the group keys and 1-5 work either way)"))
    local line = {}
    for g = 1, 8 do
      local n = 0; for _ in pairs(ns.names[g] or {}) do n = n + 1 end
      line[#line + 1] = ("g%d:%d%s"):format(g, n, cycle:GetAttribute("has" .. g) and "+" or "")
    end
    Out("  members per group (+ = the key stops there): " .. table.concat(line, " "))
    local shownCells = 0
    for _, row in ipairs(ns.previewCells or {}) do if row.slot:IsShown() then shownCells = shownCells + 1 end end
    Out(("  raid: frame shown=%s, TEST cells shown=%d, groups in use=%s, groups per row=%s"):format(tostring(ns.raid and ns.raid:IsShown()),
      shownCells, tostring(ns.S.raidN), tostring(ns.RaidPerRow and ns.RaidPerRow())))
    if ns.RaidCounts and IsInRaid() then
      local roster, shown = ns.RaidCounts()
      local pl = {}
      for g = 1, 8 do
        if roster[g] > 0 or shown[g] > 0 then
          pl[#pl + 1] = ("g%d %d/%d%s"):format(g, shown[g], roster[g], shown[g] < roster[g] and "|cffff4040 MISSING|r" or "")
        end
      end
      Out("  raid members shown/in roster: " .. table.concat(pl, "  ") .. (ns.S.noNameList and " (name list off)" or ""))
    end
    if ns.raid then
      local ok, txt = pcall(function()
        return ("frame left=%d bottom=%d w=%d h=%d scale=%.2f, screen w=%d"):format(ns.raid:GetLeft() or -1, ns.raid:GetBottom() or -1,
          ns.raid:GetWidth(), ns.raid:GetHeight(), ns.raid:GetEffectiveScale(), UIParent:GetWidth())
      end)
      Out("  raid " .. (ok and txt or ("error " .. tostring(txt))))
    end
    for g = 1, 8 do -- each group's TEST cells: how many are drawn, where the first one is, and if it's on screen
      local n, first = 0, nil
      for _, row in ipairs(ns.previewCells or {}) do
        if row.group == g and not row.isPet and row.slot:IsShown() then n = n + 1; first = first or row end
      end
      if first then
        local ok, txt = pcall(function()
          return ("visible=%s left=%s top=%s alpha=%.2f name=%s"):format(tostring(first.slot:IsVisible()), tostring(math.floor(first.slot:GetLeft() or -1)),
            tostring(math.floor(first.slot:GetTop() or -1)), first.slot:GetEffectiveAlpha(), tostring(first.name:GetText()))
        end)
        Out(("  raid TEST group %d: %d cells, first %s"):format(g, n, ok and txt or ("error " .. tostring(txt))))
      end
    end
    do -- RAID mode pets: the game's pet header per group, and TEST sample pets
      local pl = {}
      for g = 1, 8 do
        local h = ns.raidPetHeaders and ns.raidPetHeaders[g]
        local real, test = 0, 0
        for btn, row in pairs(ns.cells or {}) do if row.isPet and row.group == g and btn:IsVisible() then real = real + 1 end end
        for _, row in ipairs(ns.previewCells or {}) do if row.isPet and row.group == g and row.slot:IsShown() then test = test + 1 end end
        pl[#pl + 1] = ("g%d:%s %d/%d"):format(g, h and (h:IsShown() and "on" or "off") or "none", real, test)
      end
      Out("  raid pets (header, real/TEST shown): " .. table.concat(pl, " "))
    end
    for i, row in ipairs(ns.petRows or {}) do
      local sl = row.slot
      local ok, txt = pcall(function()
        local _, _, _, x, y = sl:GetPoint(1)
        return ("unit=%s shown=%s visible=%s at %s,%s bar=%s"):format(tostring(sl:GetAttribute("unit")), tostring(sl:IsShown()),
          tostring(sl:IsVisible()), tostring(x), tostring(y), tostring(row.bar:IsShown()))
      end)
      Out("  pet row " .. i .. ": " .. (ok and txt or ("error " .. tostring(txt))))
    end
    Out("  pets packed: " .. tostring(cycle:GetAttribute("npets")) .. ", row height: " .. tostring(cycle:GetAttribute("rowH")))
    Out("  errors this session: " .. (#ns.errors == 0 and "none" or ""))
    for _, e in ipairs(ns.errors) do Out("    " .. e) end
  end

  -- ALL: every probe in one copy window, with markers between them
  -- How long the main jobs took this session, in ms (ns.Timed). "last" is the most recent run.
  local function ProbePerf()
    Out("PTM DEBUG performance (ms; avg / max / last, how many times)")
    local names = {}
    for k in pairs(ns.perf or {}) do names[#names + 1] = k end
    table.sort(names)
    if #names == 0 then Out("  nothing timed yet (or no debugprofilestop on this client)") end
    for _, k in ipairs(names) do
      local p = ns.perf[k]
      Out(("  %-26s %6.2f / %6.2f / %6.2f  x%d"):format(k, p.total / math.max(1, p.n), p.max, p.last or 0, p.n))
    end
    local n = 0
    for _ in pairs(ns.cells or {}) do n = n + 1 end
    Out(("  rows: box 5, pets 5, raid cells %d, TEST cells %d; in combat=%s"):format(n, #(ns.previewCells or {}), tostring(InCombatLockdown())))
  end
  local function ProbeAll()
    quiet = true
    local parts = {
      { "ICONS", ProbeIcons }, { "CLIENT VALUES", Probe }, { "CONTAINERS", ProbeContainers }, { "DEBUFFS", ProbeDebuffs },
      { "GROUPS + PETS", ProbeGroups }, { "BLIZZARD FRAMES", ProbeBlizz },
      { "AURAS", ProbeAuras }, { "HEALS", ProbeHeals }, { "LOW HEALTH", ProbeHealth }, { "PERFORMANCE", ProbePerf },
    }
    for k, p in ipairs(parts) do
      Out(("===== PTM [%d/%d] %s ====="):format(k, #parts, p[1]))
      local ok, e = pcall(p[2], "")
      if not ok then Out("  probe error: " .. tostring(e)) end
    end
    Out("===== PTM END =====")
    quiet = nil
    print("|cff88ccffPTM:|r debug output is in the copy window (Ctrl+C).")
  end

  -- DEBUG button in the settings window's title bar: testing tools (the probes), no macros needed.
  -- Clearly labeled as debug so their chat/copy-window output is never mistaken for normal messages.
  do
    local items = {
      { "|cff55ff55ALL (copy once)|r", ProbeAll, "Every check below in one copy window, for bug reports" },
      { "Icons", ProbeIcons, "Which addon draws an icon: PTM or another one. Run it while the icon shows" },
      { "Client values", Probe, "Which values this client hides from addons" },
      { "Auras", ProbeAuras, "Buffs on your target and why each is shown or skipped" },
      { "Heals", ProbeHeals, "HoT forecast check: in combat, with your HoT on the target" },
      { "Low health", ProbeHealth, "Can a low-health color work in combat? Try a hurt target" },
      { "Containers", ProbeContainers, "Which unit each row's debuff/HoT icons follow" },
      { "Debuffs", ProbeDebuffs, "Debuffs on each row's member, with their dispel type" },
    }
    local btn = CreateFrame("Button", nil, ui, "UIPanelButtonTemplate")
    btn:SetSize(52, 18)
    btn:SetPoint("TOPRIGHT", -26, -2)
    btn:SetText("|cffff9933Debug|r")
    btn:SetNormalFontObject("GameFontNormalSmall")
    btn:SetHighlightFontObject("GameFontHighlightSmall")
    local menu = CreateFrame("Frame", nil, btn)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", 0, -2)
    menu:SetSize(150, #items * 20 + 6 + 30)
    menu:EnableMouse(true)
    menu:Hide()
    local mbg = menu:CreateTexture(nil, "BACKGROUND")
    mbg:SetAllPoints()
    mbg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
    local head = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    head:SetPoint("TOPLEFT", 8, -6)
    head:SetText("|cffff9933DEBUG|r  testing tools")
    local sub = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
    sub:SetText("copy into bug reports")
    for k, it in ipairs(items) do
      local b = CreateFrame("Button", nil, menu)
      b:SetSize(144, 20)
      b:SetPoint("TOPLEFT", 3, -33 - (k - 1) * 20)
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.15)
      local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      fs:SetPoint("LEFT", 6, 0)
      fs:SetText(it[1])
      b:SetScript("OnClick", function() menu:Hide(); Copyable(it[2], "") end)
      b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(it[3], 1, 1, 1, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    btn:SetScript("OnClick", function() menu:SetShown(not menu:IsShown()) end)
  end

  SlashCmdList.PTM = function(msg)
    msg = (msg or ""):lower()
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")
    if cmd == "debug" then cmd = "probe" end -- /ptm debug ... = /ptm probe ...
    if cmd == "probe" and arg:match("^heals") then return Copyable(ProbeHeals, arg:match("^heals%s*(.*)$")) end
    if cmd == "probe" and arg:match("^health") then return Copyable(ProbeHealth, arg:match("^health%s*(.*)$")) end
    if cmd == "probe" and arg:match("^all") then return Copyable(ProbeAll) end
    if cmd == "probe" and arg:match("^icons") then return Copyable(ProbeIcons) end
    if cmd == "probe" and arg:match("^containers") then return Copyable(ProbeContainers, "") end
    if cmd == "probe" and arg:match("^auras") then return Copyable(ProbeAuras, arg:match("^auras%s*(.*)$")) end
    if cmd == "probe" then return Copyable(Probe, arg) end
    if cmd == "reset" then -- every setting back to the defaults (keys, colors, position too), then reload
      PTM_DB = nil
      return ReloadUI()
    end
    if cmd ~= "" then -- unknown word: say so instead of silently opening the window
      print("|cff88ccffPTM|r unknown command '" .. cmd .. "'. Commands:")
      print("  /ptm  - open / close settings")
      print("  /ptm reset  - every setting back to the defaults (reloads the UI)")
      print("  /ptm debug (or probe) [unit]  - testing: which values this client hides from addons")
      print("  /ptm probe auras [unit]  - list buffs and why each is shown or skipped on the box")
      print("  /ptm probe heals [unit]  - HoT forecast check: run in combat with your HoT on the unit")
      print("  /ptm probe health [unit]  - can a low-health color work in combat")
      print("  /ptm probe icons  - which addon draws an icon (run it while the icon shows)")
      print("  /ptm probe all  - every check in one copy window (for bug reports)")
      print("  (or use the Debug menu in the /ptm window)")
      return
    end
    if not PTM_DB then return end
    ui:SetShown(not ui:IsShown())
  end
end

