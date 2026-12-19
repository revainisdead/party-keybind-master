-- Party Target Master: frames app / Main (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local Report, cycle, buttons, box = ns.Report, ns.cycle, ns.buttons, ns.box
local CellW, CellH = ns.CellW, ns.CellH
local header, rows, cells, previewCells, TimerStyle, ShowBox = ns.header, ns.rows, ns.cells, ns.previewCells, ns.TimerStyle, ns.ShowBox
local names, Check, DetectContainers, DropContainer = ns.names, ns.Check, ns.DetectContainers, ns.DropContainer
local UpdateMarker, YouFirst, Plain, CcTimerStyle = ns.UpdateMarker, ns.YouFirst, ns.Plain, ns.CcTimerStyle
local petRows, PetsOn, PetUnit = ns.petRows, ns.PetsOn, ns.PetUnit
local function Pack() -- re-stack the pet rows (out of combat; in combat their show/hide does it)
  if not InCombatLockdown() then SecureHandlerExecute(cycle, [[ control:RunAttribute("pack") ]]) end
end
-- TEST: sample pets of the shown group (real pets show/hide themselves with their unit watch)
local function TestPets()
  if not S.testing or InCombatLockdown() then return end
  local g = cycle:GetAttribute("group") or 1
  local pets = PetsOn() and (PTM_TestGroups or {}).pets or {}
  for i, row in ipairs(petRows) do
    local want = pets[g] and pets[g][i] and true or false
    if row.slot:IsShown() ~= want then row.slot:SetShown(want) end
  end
end

local function ApplyLayout()
  local cw, ch = CellW(), CellH()
  -- the box holds secure rows: size/scale out of combat only. Each step is guarded and reports
  -- its error, so one failing call can't silently skip the rest (that hid size/width bugs).
  local function Do(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok then Report("layout (" .. what .. "): " .. tostring(e)) end
  end
  if not InCombatLockdown() then
    Do("box corner", ns.EnsurePos, box, "pos") -- before the scale/size change
    Do("scale", box.SetScale, box, ns.core.Scale())
    Do("box size", box.SetSize, box, cw + 4, 15 + 5 * ch + 3)
    Do("box spot", ns.PlacePos, box, PTM_DB and PTM_DB.pos) -- keeps its top-right corner across size changes
    for i, row in ipairs(rows) do
      Do("row size", row.slot.SetSize, row.slot, cw, ch)
      Do("row spot", function() row.slot:ClearAllPoints(); row.slot:SetPoint("TOP", 0, -15 - (i - 1) * ch) end)
    end
    for _, row in pairs(cells) do -- pets: smaller (Row:CellSize)
      local w, h = row:CellSize()
      Do("cell size", row.slot.SetSize, row.slot, w(), h())
    end
    local pw, ph = petRows[1]:CellSize()
    for _, row in ipairs(petRows) do Do("pet size", row.slot.SetSize, row.slot, pw(), ph()) end
    Do("pet spacing", cycle.SetAttribute, cycle, "rowH", ph() + 1)
    Do("pet pack", Pack)
  end
  for _, row in ipairs(previewCells) do local w, h = row:CellSize(); row.slot:SetSize(w(), h()) end
  for _, row in ipairs(rows) do row:Layout() end
  for _, row in ipairs(petRows) do row:Layout() end
  for _, row in pairs(cells) do row:Layout() end
  for _, row in ipairs(previewCells) do row:Layout() end
  if ns.LayoutRaid then Do("raid frames", ns.LayoutRaid) end
end
ApplyLayout()

-- (Re)build every row's containers for the current settings. Cheap; runs on settings changes.
local function BuildContainers()
  if not S.USE_CONTAINERS then return end
  -- only frames that are on screen; the others build when their mode is turned on (that's a settings change too)
  if ShowBox() then for _, row in ipairs(rows) do row:Build() end end
  if ShowBox() and PetsOn() then for _, row in ipairs(petRows) do row:Build() end end
  if ns.RaidOn() then for _, row in pairs(cells) do row:Build() end end
end

-- If the container API misbehaves, fall back to the manual drawing instead of breaking the box
local detected = false
function ns.Rebuild()
  if not detected then
    detected = true
    S.USE_CONTAINERS = DetectContainers()
    if not S.USE_CONTAINERS then
      print("|cffff5555PTM:|r Blizzard aura containers unavailable (" .. S.containerWhy
        .. "). HoT icons will vanish in combat.")
    end
  end
  local ok, e = pcall(BuildContainers)
  if not ok then
    S.containerWhy = "build failed: " .. tostring(e)
    Report("aura containers failed, using fallback icons: " .. tostring(e))
    S.USE_CONTAINERS = false
    local all = {} -- every row with containers: box rows, pet rows and raid cells
    for _, row in ipairs(rows) do all[#all + 1] = row end
    for _, row in ipairs(petRows) do all[#all + 1] = row end
    for _, row in pairs(cells) do all[#all + 1] = row end
    for _, row in ipairs(all) do
      pcall(DropContainer, row.iconC); pcall(DropContainer, row.dotC); pcall(DropContainer, row.ccC)
      row.iconC, row.dotC, row.ccC, row.builtSig = nil, nil, nil, nil
    end
  end
end

local function Draw()
  if box:IsShown() ~= ShowBox() and not InCombatLockdown() then box:SetShown(ShowBox()) end
  local g = cycle:GetAttribute("group") or 1
  header:SetText((S.testing and "|cffff4040TEST|r " or "") .. "Group " .. g)
  for i, row in ipairs(rows) do
    local ok, e = pcall(row.Draw, row, buttons[i]:GetAttribute("unit"), S.testing and names[g] and names[g][i] or nil, S.pickedG == g and S.picked == i, i)
    if not ok then Report("box row " .. i .. ": " .. tostring(e)) end -- one failing row never stops the rest
  end
  local ok, e = pcall(function() -- guarded: a pet problem must not stop the raid frames drawing
    TestPets()
    local tp = S.testing and PetsOn() and ((PTM_TestGroups or {}).pets or {})[g] or {}
    for i, row in ipairs(petRows) do
      local f = tp[i] and { tp[i][1], "PET", tp[i][2], [10] = tp[i][3] } or nil
      local unit = row.slot:GetAttribute("unit")
      row:Draw(row.slot:IsShown() and unit or nil, row.slot:IsShown() and f or nil, false, 5 + i)
    end
  end)
  if not ok then Report("pets: " .. tostring(e)) end
  if ns.DrawRaid then ns.DrawRaid() end
  UpdateMarker()
end
-- Drawing is coalesced: ns.Show() only asks for a draw, and the next frame draws ONCE, however many
-- things asked (a group switch changes 5 rows + pets + the group: that used to be a dozen full draws).
local drawing, soon = false, false
local function DrawNow()
  if drawing then return end
  drawing = true
  local ok, e = pcall(ns.Timed, "draw (everything)", Draw)
  drawing = false
  if not ok then Report(e) end
end
function ns.Show() soon = true end
ns.DrawNow = DrawNow
cycle:HookScript("OnAttributeChanged", function(_, name, value)
  if name ~= "group" then return end
  -- TEST: the picked party number follows to the new group, like the real target does (SWITCH)
  if S.testing and S.picked and value and S.pickedG ~= value then
    local fake = names[value] and names[value][S.picked]
    if fake then S.pickedG = value end
  end
  ns.Show()
end)

-- Countdown numbers on HoT icons. exp > 0: the aura's expiration time.
-- exp < 0: TEST mode, a looping fake timer of -exp seconds. Hidden values: no number.
local timerRows = {}
function ns.Timers()
  local now = GetTime()
  wipe(timerRows) -- only rows on screen (hidden TEST cells and empty slots cost nothing)
  for _, row in ipairs(rows) do if row.slot:IsVisible() then timerRows[#timerRows + 1] = row end end
  for _, row in ipairs(petRows) do if row.slot:IsVisible() then timerRows[#timerRows + 1] = row end end
  for _, row in pairs(cells) do if row.slot:IsVisible() then timerRows[#timerRows + 1] = row end end
  for _, row in ipairs(previewCells) do if row.slot:IsVisible() then timerRows[#timerRows + 1] = row end end
  for _, row in ipairs(timerRows) do
    if row.bar:IsShown() then row:UpdateForecast() end
    row:UpdatePower()
    pcall(row.UpdateCCSpot, row) -- name up / CC strip under it, following the game's CC icon
    pcall(row.CheckVis, row) -- aura icons only follow members the game can see (else: everyone's auras)
    pcall(row.UpdateRange, row) -- out of range (40 yd): gray and faded; no range event, so checked here
    local cc = row.cc -- drawn crowd control: swipe or number (TEST: a loop of -exp seconds)
    if cc:IsShown() and cc.exp then
      local exp, dur = cc.exp, cc.dur
      if CcTimerStyle() == "numbers" then
        cc.cd:Hide()
        local left = Check(function()
          if exp < 0 then return -exp - (now % -exp) end
          if exp == 0 then return nil end
          return exp - now
        end, nil)
        row.ccNum:SetShown(left ~= nil and left > 0)
        if left and left > 0 then
          row.ccNum:SetText(left >= 60 and (math.ceil(left / 60) .. "m") or math.ceil(left))
          if left <= 3 then row.ccNum:SetTextColor(1, 0.3, 0.3) else row.ccNum:SetTextColor(1, 1, 1) end
        end
      else
        row.ccNum:Hide()
        cc.cd:SetShown(pcall(function()
          if exp < 0 then cc.cd:SetCooldown(now - (now % -exp), -exp)
          elseif dur and dur > 0 then cc.cd:SetCooldown(exp - dur, dur)
          else error("no duration") end
        end))
      end
    end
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

-- Events: a change to ONE member (health, auras, heals, their threat) redraws only that member's rows,
-- matched by GUID (the same person can be "raid9", "party1" or "player"). Target changes draw on the very
-- next frame. Roster changes and anything unknown redraw everything, at most 5 times a second.
local watch = CreateFrame("Frame")
local PER_UNIT = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true, UNIT_AURA = true, UNIT_HEAL_PREDICTION = true,
  UNIT_THREAT_SITUATION_UPDATE = true, UNIT_CONNECTION = true }
local pending, allRows = {}, false
local function EachRow(f)
  for _, row in ipairs(rows) do f(row) end
  for _, row in ipairs(petRows) do f(row) end
  for _, row in pairs(cells) do f(row) end
end
local function DrawPending()
  EachRow(function(row)
    local g = row.curGUID
    if row.curUnit and (allRows or (g and pending[g])) and row.slot:IsVisible() then
      local ok, e = pcall(row.Draw, row, row.curUnit, nil, false, 1)
      if not ok then Report("row: " .. tostring(e)) end
    end
  end)
  wipe(pending)
  allRows = false
end
for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE", "UNIT_HEAL_PREDICTION", "PLAYER_ROLES_ASSIGNED", "GROUP_ROSTER_UPDATE", "UNIT_PET", "UNIT_NAME_UPDATE", "UNIT_CONNECTION" }) do
  pcall(watch.RegisterEvent, watch, ev)
end
local acc, dirty = 0, true
watch:SetScript("OnEvent", function(_, ev, unit)
  if ev == "PLAYER_TARGET_CHANGED" then ns.frames.FollowTarget(); soon = true; return end
  -- a pet came or went: re-stack PTM6-10 (in combat the box's pet rows do it, but only while the box shows)
  if ev == "UNIT_PET" and not InCombatLockdown() then Pack() end
  if S.testing then dirty = true; return end
  if PER_UNIT[ev] and type(unit) == "string" then
    local ok, g = pcall(UnitGUID, unit)
    if ok and g and Plain(g) then pending[g] = true; return end
  end
  -- a mob's threat list: every member's threat strip may change (threat is against your/their target)
  if ev == "UNIT_THREAT_LIST_UPDATE" then allRows = allRows or ns.ThreatOn(); return end
  dirty = true
end)
watch:SetScript("OnUpdate", function(_, elapsed)
  if soon then soon, dirty = false, false; wipe(pending); allRows = false; DrawNow() end
  acc = acc + elapsed
  if acc < 0.2 then return end
  acc = 0
  if dirty then dirty = false; wipe(pending); allRows = false; DrawNow()
  elseif allRows or next(pending) then ns.Timed("draw (changed members)", DrawPending); UpdateMarker()
  else UpdateMarker() end
  ns.Timed("timers", ns.Timers)
end)

local function RefreshInner()
  if InCombatLockdown() then return end
  local units = {}
  for g = 1, 8 do units[g] = {} end
  -- pets in RAID mode show under their group in raid order (the pet headers don't put you first), so
  -- PTM6-10 count them in that order there: rawOrder = each group's members in raid order
  local rawOrder = {}
  if S.testing then
    -- no real units: keys only move the on-screen highlight
  elseif IsInRaid() then
    local you, mine, rname = YouFirst(), nil, {}
    for r = 1, GetNumGroupMembers() do
      local u, nm, _, g = "raid" .. r, GetRaidRosterInfo(r)
      if g then
        rname[u] = nm
        rawOrder[g] = rawOrder[g] or {}
        table.insert(rawOrder[g], u)
        if you and UnitIsUnit(u, "player") then table.insert(units[g], 1, u); mine = g -- you first
        else table.insert(units[g], u) end
      end
    end
    -- raid frames: your group's header lists you first too (by name; only changes out of combat)
    local list = {}
    for _, u in ipairs(mine and units[mine] or {}) do
      local nm = rname[u]
      if not (nm and Plain(nm)) or nm == UNKNOWNOBJECT or nm == "Unknown" or S.noNameList then list = nil; break end
      list[#list + 1] = nm
    end
    if ns.SortRaid then ns.SortRaid(list and mine, list and table.concat(list, ",")) end
  else
    if ns.SortRaid then ns.SortRaid(nil) end
    units[1] = { "player" }
    for p = 1, GetNumSubgroupMembers() do table.insert(units[1], "party" .. p) end
  end
  local petsOn = PetsOn() and not S.testing
  cycle:SetAttribute("petsOn", petsOn)
  -- mid-fight roster changes: the secure SCAN keeps the group lists right (raid order only; see Secure.lua)
  cycle:SetAttribute("scanOn", not S.testing and not ns.core.MeFirst())
  -- how AIM sees yourself as a target ("none" = it can tell you from the others; see Secure.lua)
  cycle:SetAttribute("selfAim", IsInRaid() and SecureCmdOptionParse("[@player,party] mine; [@player,raid] other; none") or nil)
  -- and whether AIM can trust those answers at all on this client (see AimWorks in Secure.lua)
  local okAim, aimOk = pcall(ns.frames.AimWorks, units,
    function(u) return SecureCmdOptionParse("[@" .. u .. ",party] mine; [@" .. u .. ",raid] other; none") end,
    function(u) local v = UnitPlayerOrPetInParty(u); return Plain(v) and v and true or false end,
    function(u) local v = UnitIsUnit(u, "player"); return Plain(v) and v and true or false end)
  cycle:SetAttribute("aimOk", IsInRaid() and okAim and aimOk or nil)
  for g = 1, 8 do
    names[g] = {}
    local fake = S.testing and ((PTM_TestGroups or {})[g] or {})
    local filled = #(fake or units[g]) > 0
    cycle:SetAttribute("has" .. g, filled)
    for i = 1, 5 do
      local u = units[g][i]
      cycle:SetAttribute("g" .. g .. "u" .. i, u)
      local petOwner = (ns.RaidOn() and rawOrder[g] or units[g])[i]
      cycle:SetAttribute("g" .. g .. "p" .. i, PetUnit(petOwner))
      if fake then
        local e = fake[i]
        if e and e[1] == "Me" then -- TEST: "Me" is you, with your own name and class (every other field kept)
          local me = {}
          for k, v in pairs(e) do me[k] = v end
          me[1], me[2] = UnitName("player"), select(2, UnitClass("player"))
          e = me
        end
        names[g][i] = e
      else names[g][i] = u and UnitName(u) end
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
  -- the group keys first: nothing after this may leave you stuck on one group
  ClearOverrideBindings(cycle)
  if ns.core.KeysOn() then -- the green light in SWITCH GROUP KEYS; off: no group keys at all
    SetOverrideBindingClick(cycle, true, PTM_DB.up, "PTMSwitch", "LeftButton") -- switch, keeping the party number targeted
    SetOverrideBindingClick(cycle, true, PTM_DB.down, "PTMSwitch", "RightButton")
  end
  -- pet rows: a real pet shows/hides itself (unit watch); TEST shows sample pets by hand.
  -- Guarded: a pet problem reports itself and never stops the rest of the refresh.
  local ok, e = pcall(function()
    for i = 1, 5 do
      local ps = petRows[i].slot
      ps:SetAttribute("unit", petsOn and PetUnit(units[cur][i]) or nil)
      if petsOn then RegisterUnitWatch(ps) else UnregisterUnitWatch(ps); if not S.testing then ps:Hide() end end
    end
    TestPets()
    Pack()
  end)
  if not ok then Report("pets: " .. tostring(e)) end
  for i = 1, 5 do ns.BindRowAt(i) end -- TEST on/off doesn't always change the unit attribute
  for _, row in pairs(cells) do row:Bind() end
  ns.Show()
end

local function Refresh()
  local ok, e = pcall(RefreshInner)
  if not ok then Report(e) end
end

-- exports
ns.ApplyLayout = function() ns.Timed("layout (sizes, all rows)", ApplyLayout) end
-- Designer picks: restyle every row's pointer and heal forecast only (a full layout made clicks lag)
function ns.Restyle()
  ns.Timed("restyle (Designer)", function()
    for _, row in ipairs(rows) do row:Restyle() end
    for _, row in ipairs(petRows) do row:Restyle() end
    for _, row in pairs(cells) do row:Restyle() end
    for _, row in ipairs(previewCells) do row:Restyle() end
  end)
  ns.Show()
end
ns.Refresh = Refresh
