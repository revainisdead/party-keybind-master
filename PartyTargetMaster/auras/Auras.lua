-- Party Target Master: auras app / Auras (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local DISPEL, DISPEL_ORDER, ICON, TIMER_SIZE, THREAT, ThreatPctColor = ns.DISPEL, ns.DISPEL_ORDER, ns.ICON, ns.TIMER_SIZE, ns.THREAT, ns.ThreatPctColor
local HotsMode, TimerStyle, Plain, Check, HOT_SET, inHots = ns.HotsMode, ns.TimerStyle, ns.Plain, ns.Check, ns.HOT_SET, ns.inHots
local BuffAt, ShortOrExempt, IsPri, inCC = ns.BuffAt, ns.ShortOrExempt, ns.IsPri, ns.inCC

-- Two passes, so we never have to read who cast a buff (this client can hide that):
--  1) "HELPFUL|PLAYER|RAID": the game itself returns only buffs YOU cast that can go on
--     other players. HoTs and shields yes; racials and other self-only buffs no.
--  2) "HELPFUL": everything, for priority buffs from anyone and (Full detail) others' HoTs.
-- log(pass, index, name, source, dur, verdict) is only used by /ptm probe auras.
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
function ns.ResetThreatCurve() threatCurve = nil end -- threat colors changed in the color key
-- Threat color for a group member, or nil (no threat to show). If the game hides the
-- percentage, a color curve still colors it without us reading the number.
local function ThreatColor(unit)
  local mob = Check(function() return ThreatMob(unit) end, nil)
  if mob and UnitDetailedThreatSituation then
    local ok, tanking, _, pct = pcall(UnitDetailedThreatSituation, unit, mob)
    if ok then
      -- Plain first: a hidden value must not even be compared with nil
      if Plain(tanking) and tanking then return THREAT.red end
      if Plain(pct) then
        if pct ~= nil then return ThreatPctColor(pct) end
      elseif C_CurveUtil then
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
  if not Plain(st) or st == nil then return nil end
  if st >= 2 then return THREAT.red elseif st == 1 then return THREAT.orange end
  return nil
end

local function Scan(unit, log)
  local pri, mine, others, kinds = {}, {}, {}, {}
  local cc -- { icon, exp, dur } of the first crowd control on the unit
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
      local kind, name, icon, dur, exp
      if getAura then
        local a = getAura(unit, i, "HARMFUL")
        if not a then break end
        kind, name, icon, dur, exp = a.dispelName, a.name, a.icon, a.duration, a.expirationTime
      else
        local n, ic, _, k, d, ex = UnitDebuff(unit, i)
        if not n then break end
        kind, name, icon, dur, exp = k, n, ic, d, ex
      end
      if kind ~= nil and Plain(kind) and DISPEL[kind] then kinds[kind] = true end
      if not cc and icon ~= nil and Check(function() return inCC(name) == true end, false) then
        cc = { icon, exp, dur }
        Note("debuffs", i, name, nil, dur, "SHOWN as crowd control")
      end
      Note("debuffs", i, nil, nil, nil, "dispel type " .. ((kind == nil and "none") or (Plain(kind) and kind) or "SECRET"))
    end
  end)
  local npri = #pri
  for _, e in ipairs(mine) do pri[#pri + 1] = e end
  for _, e in ipairs(others) do pri[#pri + 1] = e end
  local icons, exps, durs = {}, {}, {}
  for k, e in ipairs(pri) do icons[k], exps[k], durs[k] = e[1], e[2], e[3] end
  return icons, kinds, npri, exps, durs, cc
end

-- One dot: the first kind you care about, in order Curse, Magic, Disease, Poison
local function DotKind(kinds)
  if not kinds then return nil end
  local care = PTM_DB and PTM_DB.dispel or {}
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
S.USE_CONTAINERS = false
S.containerWhy = "not checked yet"
local function DetectContainers()
  if not C_Secrets then S.containerWhy = "no C_Secrets on this client"; return false end
  local ok, e = pcall(function()
    local f = CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
    f:Hide()
    f:SetEnabled(false) -- an enabled container at "none" collects every unit's auras
  end)
  S.containerWhy = ok and "ok" or tostring(e)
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

-- Crowd control: the spell's icon as a strip under the name, faded to 65%. CC TIMER: the clock
-- swipe over it (clear, darkening as it runs out), or the icon a bit shorter with the seconds left
-- in a small dark box at its left end. coord = icon crop for the strip shape.
local function InitCC(b, w, h, coord, numbers, numW, square) -- square: GRID corner icon, number over it
  if square then numW = 0 end
  b:SetSize(w, h)
  b:SetAlpha(1)
  b:EnableMouse(false)
  b.icon = b.icon or b:CreateTexture(nil, "ARTWORK")
  b.icon:ClearAllPoints()
  b.icon:SetPoint("TOPLEFT", numbers and numW or 0, 0) -- number box on the left, icon after it
  b.icon:SetPoint("BOTTOMRIGHT")
  b.icon:SetAlpha(square and 1 or 0.65)
  b.icon:SetTexCoord(unpack(coord))
  b:SetIcon(b.icon)
  b.numBg = b.numBg or b:CreateTexture(nil, "BACKGROUND")
  b.numBg:ClearAllPoints()
  if square then
    b.numBg:SetAllPoints(b)
    b.numBg:SetDrawLayer("OVERLAY", -1) -- a dark veil over the icon so the number reads
    b.numBg:SetColorTexture(0, 0, 0, 0.45)
  else
    b.numBg:SetPoint("TOPLEFT")
    b.numBg:SetPoint("BOTTOMLEFT")
    b.numBg:SetWidth(numW)
    b.numBg:SetDrawLayer("BACKGROUND")
    b.numBg:SetColorTexture(0, 0, 0, 0.75)
  end
  b.numBg:SetShown(numbers)
  if not b.timer then
    b.timer = b:CreateFontString(nil, "OVERLAY")
    b.timer:SetFont(STANDARD_TEXT_FONT, TIMER_SIZE, "OUTLINE")
    b.timer:SetMaxLines(1)
  end
  b.timer:ClearAllPoints()
  b.timer:SetPoint("CENTER", b.numBg, "CENTER", 1, 0)
  if numbers then
    if b.cd then b.cd:Hide(); b:ClearDurationCooldown() end
    b.timer:Show()
    b:SetDurationText(b.timer, TimerOptions())
  else
    b.cd = b.cd or CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.cd:SetDrawEdge(false)
    b.cd:SetHideCountdownNumbers(true)
    b.cd:SetReverse(true)
    b.cd:Show()
    b:ClearDurationText()
    b.timer:Hide()
    b:SetDurationCooldown(b.cd)
  end
end

local BOX_TEX = "Interface\\AddOns\\PartyTargetMaster\\Media\\box"

-- The inner dispel box hangs on the dot's own button: shown exactly when the dot is, same color.
-- One texture (outline + corner squares), 9-sliced so lines stay 1px and corners 3px at any size. Drawn
-- twice, the second 1px further in: 2px lines that read clearly.
local function PlaceDotBox(b, inset)
  local bar = b.boxBar
  if not (b.box and bar) then return end
  for k, t in ipairs({ b.box, b.box2 }) do
    local i = inset + k - 1
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", bar, "TOPLEFT", i, -i)
    t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -i, i)
  end
  b.inset = inset
end

local function InitDot(b, colorMap, bar)
  b:SetSize(8, 8)
  b:EnableMouse(false)
  b.dot = b.dot or b:CreateTexture(nil, "ARTWORK")
  b.dot:SetAllPoints()
  b.dot:SetColorTexture(1, 1, 1, 1)
  b:ClearIcon()
  b:ClearDispelTypeTextures()
  local opts = {
    showIcon = false, showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = false,
    style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
    customDispelColorMap = colorMap,
  }
  b:AddDispelTypeTexture(b.dot, opts)
  if b.box then b.box:Hide(); b.box2:Hide() end
  if not bar then return end
  -- the box is extra: if anything about it fails, the dot must still work
  local ok, e = pcall(function()
    if not b.box then
      local function Sliced()
        local t = b:CreateTexture(nil, "OVERLAY")
        t:SetTexture(BOX_TEX)
        -- without slicing the 1px lines would stretch thick: then no box at all
        if not t.SetTextureSliceMargins then error("no SetTextureSliceMargins on this client") end
        t:SetTextureSliceMargins(3, 3, 3, 3)
        if t.SetTextureSliceMode and Enum.UITextureSliceMode then t:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched) end
        t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0)
        return t
      end
      b.box, b.box2 = Sliced(), Sliced()
    end
    b.boxBar = bar
    PlaceDotBox(b, b.inset or 0)
    b:AddDispelTypeTexture(b.box, opts)
    b:AddDispelTypeTexture(b.box2, opts)
  end)
  S.boxWhy = ok and "ok" or tostring(e)
  if not ok and b.box then
    for _, t in ipairs({ b.box, b.box2 }) do if t then t:Hide(); t:SetAlpha(0) end end
  end
end

-- Inner box pieces: top, bottom, left, right edge (BOX_LINE px), then 4 corner squares; inset px from the bar
-- edge. The dispel box sits just inside your target's gold box while that's on the edge, else on the edge.
local function PlaceBox(list, i)
  local P = {
    { "TOPLEFT", i, -i, "TOPRIGHT", -i, -i }, { "BOTTOMLEFT", i, i, "BOTTOMRIGHT", -i, i },
    { "TOPLEFT", i, -i, "BOTTOMLEFT", i, i }, { "TOPRIGHT", -i, -i, "BOTTOMRIGHT", -i, i },
    { "TOPLEFT", i, -i }, { "TOPRIGHT", -i, -i }, { "BOTTOMLEFT", i, i }, { "BOTTOMRIGHT", -i, i },
  }
  for k, t in ipairs(list) do
    local p = P[k]
    t:ClearAllPoints()
    t:SetPoint(p[1], p[2], p[3])
    if p[4] then t:SetPoint(p[4], p[5], p[6]) end
  end
end
local BOX_LINE = 2 -- line thickness of the inner boxes (target, dispel): thick enough to read at a glance
local function NewBox(parent, layer, corner) -- the pieces, sized; placed with PlaceBox
  local list = {}
  for k = 1, corner and 8 or 4 do
    local t = parent:CreateTexture(nil, layer)
    t:SetColorTexture(1, 1, 1, 1)
    t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0) -- thin lines must never vanish
    if k <= 2 then t:SetHeight(BOX_LINE) elseif k <= 4 then t:SetWidth(BOX_LINE) else t:SetSize(corner, corner) end
    list[k] = t
  end
  PlaceBox(list, 0)
  return list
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

-- ===== Your HoTs' remaining healing (HEAL FORECAST) =====
-- Your own casts are readable even in combat: when a HoT lands, read its total from the
-- tooltip (healing power included) and count it down. Tooltips on Forever read either
-- "Heals the target for 1349 over 12 sec" or "Heals the target of 830 damage over 15 sec".
-- Members are keyed by their group unit (raidN in a raid, player/partyN in a party: the same
-- tokens the rows use), not by GUID: GUIDs can be hidden on Forever. A roster change re-maps
-- the tokens, so tracking is dropped then. The game won't say if a HoT is dispelled early.
local HotRemaining -- (unit) -> remaining healing from your HoTs on that unit, or 0
local HotAmount -- (spellID) -> total, seconds of its HoT part, from the tooltip
local HotDebug -- () -> lines describing what's tracked (for /ptm probe heals)
do
  local mine = {} -- [group unit] = { [spell name] = { total, dur, exp } }
  local sentTo = {} -- [castGUID] = target name (from UNIT_SPELLCAST_SENT)
  local last = "nothing yet" -- what happened to your last HoT cast, for the probe
  local getDesc = (C_Spell and C_Spell.GetSpellDescription) or GetSpellDescription
  local getName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
  local function Amount(spellID)
    local ok, d = pcall(getDesc, spellID)
    if not ok or type(d) ~= "string" or not Plain(d) then return end
    local amt, sec = d:match("([%d,]+)[%a ]-over ([%d%.]+) sec")
    amt, sec = amt and tonumber((amt:gsub(",", ""))), tonumber(sec)
    if amt and sec and sec > 0 then return amt, sec end
  end
  HotAmount = Amount
  local function Same(a, b)
    local ok, v = pcall(UnitIsUnit, a, b)
    return ok and Plain(v) and v == true
  end
  -- the group unit the rows use for this unit (raidN in a raid; player / partyN in a party)
  local function Canon(u)
    if not u or not UnitExists(u) then return end
    if IsInRaid() then
      for i = 1, 40 do if Same(u, "raid" .. i) then return "raid" .. i end end
      return
    end
    if Same(u, "player") then return "player" end
    for i = 1, 4 do if Same(u, "party" .. i) then return "party" .. i end end
  end
  -- HoTs that land on the target's whole party (Wild Growth): everyone in that unit's group the game can see
  local PARTY_HOT = { [408120] = true, [1238214] = true, [1238215] = true, [409810] = true }
  local function GroupOf(unit)
    local list = {}
    local function Add(u) if UnitExists(u) and (u == unit or ns.AuraVisible(u)) then list[#list + 1] = u end end
    local r = tonumber(unit:match("^raid(%d+)$"))
    if r then
      local _, _, group = GetRaidRosterInfo(r)
      for i = 1, GetNumGroupMembers() do
        local _, _, g = GetRaidRosterInfo(i)
        if g == group then Add("raid" .. i) end
      end
    else
      Add("player")
      for i = 1, 4 do Add("party" .. i) end
    end
    return list
  end
  ns.auras = ns.auras or {}
  ns.auras.GroupOf = GroupOf
  local function UnitByName(name)
    if not name or name == "" or not Plain(name) then return end
    name = name:gsub("%-.*", "")
    for _, u in ipairs({ "target", "mouseover", "focus" }) do
      if UnitExists(u) then
        local n = UnitName(u)
        if n and Plain(n) and n == name then return Canon(u) end
      end
    end
    local list = IsInRaid() and {} or { "player", "party1", "party2", "party3", "party4" }
    if IsInRaid() then for i = 1, 40 do list[#list + 1] = "raid" .. i end end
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
  f:RegisterEvent("GROUP_ROSTER_UPDATE")
  f:SetScript("OnEvent", function(_, event, _, a, b)
    if event == "GROUP_ROSTER_UPDATE" then wipe(mine); return end
    local ok, e = pcall(function()
      if event == "UNIT_SPELLCAST_SENT" then -- (unit, target, castGUID, spellID)
        if b and Plain(b) then sentTo[b] = a end
        return
      end
      local castGUID, spellID = a, b -- (unit, castGUID, spellID)
      if not (spellID and Plain(spellID)) then return end
      if not HOT_SET[spellID] and inHots(getName(spellID)) then -- a rank our list doesn't have: learn it
        HOT_SET[spellID] = true
        S.hotsLearned = (S.hotsLearned or 0) + 1 -- the icon containers hold a copy of the list: build them again
        if InCombatLockdown() then S.rebuildLater = true elseif ns.Rebuild then ns.Rebuild() end
      end
      if not HOT_SET[spellID] then return end
      local sent = castGUID and Plain(castGUID) and sentTo[castGUID]
      if castGUID and Plain(castGUID) then sentTo[castGUID] = nil end
      local unit = UnitByName(sent)
      if not unit then -- no name: your friendly target, else yourself (self-cast)
        if UnitExists("target") and not UnitCanAttack("player", "target") then unit = Canon("target")
        else unit = Canon("player") end
      end
      local total, dur = Amount(spellID)
      local nm = getName(spellID) or tostring(spellID)
      if not unit then last = nm .. ": couldn't tell who it landed on (sent to " .. tostring(sent) .. ")"; return end
      if not total then last = nm .. ": no 'N over M sec' in its tooltip"; return end
      for _, u in ipairs(PARTY_HOT[spellID] and GroupOf(unit) or { unit }) do
        mine[u] = mine[u] or {}
        mine[u][nm] = { total = total, dur = dur, exp = GetTime() + dur }
      end
      last = nm .. " on " .. unit .. ": " .. total .. " over " .. dur .. " sec"
    end)
    if not ok then last = "error: " .. tostring(e) end
  end)
  HotRemaining = function(unit)
    if not next(mine) then return 0 end -- none of your HoTs tracked: nothing to look up (the usual case)
    local ok, v = pcall(function()
      local key = mine[unit] and unit
      -- other unit names (target, mouseover...) map to their group unit; group units already are one
      if not key and not (unit == "player" or unit:match("^raid%d+$") or unit:match("^party%d$")) then key = Canon(unit) end
      local list = key and mine[key]
      if not list then return 0 end
      local dead = UnitIsDeadOrGhost(unit)
      if Plain(dead) and dead then mine[key] = nil; return 0 end
      local now, sum = GetTime(), 0
      for k, h in pairs(list) do
        if h.exp <= now then list[k] = nil
        else sum = sum + h.total * (h.exp - now) / h.dur end
      end
      return sum
    end)
    return ok and v or 0
  end
  HotDebug = function()
    local out = { "last HoT cast: " .. last }
    local now = GetTime()
    for u, list in pairs(mine) do
      for nm, h in pairs(list) do
        out[#out + 1] = string.format("tracking %s on %s: %d left of %d (%.0fs left)",
          nm, u, h.total * math.max(0, h.exp - now) / h.dur, h.total, math.max(0, h.exp - now))
      end
    end
    return out
  end
end

-- exports
ns.ResetBlockedPasses, ns.ThreatColor, ns.Scan, ns.DotKind = ResetBlockedPasses, ThreatColor, Scan, DotKind
ns.DetectContainers, ns.InitIcon, ns.InitDot, ns.NewContainer = DetectContainers, InitIcon, InitDot, NewContainer
ns.Group, ns.DropContainer, ns.HotRemaining, ns.InitCC = Group, DropContainer, HotRemaining, InitCC
ns.HotAmount, ns.HotDebug, ns.PlaceDotBox, ns.PlaceBox, ns.NewBox = HotAmount, HotDebug, PlaceDotBox, PlaceBox, NewBox
