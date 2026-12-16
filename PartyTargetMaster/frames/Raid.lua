-- Party Target Master: frames app / Raid (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local Row = ns.Row
local cycle, MINI_W, cells, previewCells = ns.cycle, ns.MINI_W, ns.cells, ns.previewCells
local CellW, CellH = ns.CellW, ns.CellH
local RaidOn, MarkStyle, RaidPerRow, names = ns.RaidOn, ns.MarkStyle, ns.RaidPerRow, ns.names

-- ==================== Raid frames (WHAT YOU SEE -> RAID: no Grid2 needed) ====================
-- One secure group header per raid group spawns secure unit-button cells (Blizzard's own way:
-- roster changes re-sort them even in combat; clicks, @mouseover and Clique work). Every cell is
-- built and drawn by the same Row class (Row.New, row:Layout/Build/Draw) as the box rows.
-- See docs/PLAN-raid-frames.md.
local raid -- the raid frames container (used by MOVE below)
local FitBg -- background + screen clamp for the groups in use (set below)
do
  local RAID_GAP = 6 -- between rows of groups
  local RAID_GAP_X = 16 -- between groups side by side: room for the selected-group box and the target arrow
  local PET_TOP = 3 -- gap between a group's 5th member slot and its first pet
  local function PetSize() -- pets: smaller than members (same math as Row:CellSize)
    return math.floor(CellW() * ns.PET_W + 0.5), math.max(12, math.floor(CellH() * ns.PET_H + 0.5))
  end
  local function PetRoom() -- height kept under each group for up to 5 pets (Pets on)
    if not ns.PetsOn() then return 0 end
    local _, ph = PetSize()
    return PET_TOP + 5 * (ph + 1)
  end
  -- pets have their own small dark background (the group's background ends at member 5), as in the box
  local function PetBack(slot)
    local back = slot:CreateTexture(nil, "BACKGROUND", nil, -8)
    back:SetPoint("TOPLEFT", -2, 2)
    back:SetPoint("BOTTOMRIGHT", 2, -2)
    back:SetColorTexture(0, 0, 0, 0.7)
  end
  raid = CreateFrame("Frame", "PTMRaid", UIParent)
  raid:SetSize(100, 100)
  raid:SetPoint("CENTER", 0, -120)
  raid:SetMovable(true)
  raid:SetClampedToScreen(true)
  raid:Hide()
  local raidBg = raid:CreateTexture(nil, "BACKGROUND")
  ns.raidBg = raidBg -- the move handle covers this (the groups in use), not the whole 8-group frame
  raidBg:SetColorTexture(0, 0, 0, 0.7)
  local raidTitle = raid:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  raidTitle:SetPoint("BOTTOMLEFT", raidBg, "TOPLEFT", 2, 1)

  local headers = {}
  local function InitCell(btn, pet, g)
    if not btn or cells[btn] then return end
    local row = Row.New(btn)
    row.isCell = true
    if pet then row.isPet, row.group = true, g; PetBack(btn) end
    cells[btn] = row
    ClickCastFrames = ClickCastFrames or {}
    ClickCastFrames[btn] = true
    if not pet and not InCombatLockdown() then
      btn:RegisterForClicks("AnyUp")
      -- a left click (target) on a member also selects its group: secure, so it works in combat
      SecureHandlerWrapScript(btn, "OnClick", cycle, [[
        if button == "LeftButton" then control:RunAttribute("follow", self:GetAttribute("unit")) end
      ]])
    elseif not InCombatLockdown() then btn:RegisterForClicks("AnyUp") end
    btn:HookScript("OnAttributeChanged", function(_, n)
      if n == "unit" then row:Bind(); if ns.Show then ns.Show() end end
    end)
    row:Layout()
    if S.USE_CONTAINERS then pcall(row.Build, row) end
  end
  for g = 1, 8 do
    local h = CreateFrame("Frame", "PTMRaidGroup" .. g, raid, "SecureGroupHeaderTemplate")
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
      self:SetHeight(self:GetParent():GetAttribute("cellH") or 20)
      self:SetAttribute("*type1", "target")
      self:GetParent():CallMethod("PTMInitCell", self:GetName())
    ]])
    h.PTMInitCell = function(_, name) InitCell(_G[name]) end
    h:Show()
    headers[g] = h
  end
  -- Pets: the game's own pet header per group, under the group's 5 member slots. It lists the group's
  -- pets in member order and shows/hides them itself when they're summoned or die, in combat too.
  local petHeaders = {}
  for g = 1, 8 do
    local ok, h = pcall(CreateFrame, "Frame", "PTMRaidPets" .. g, raid, "SecureGroupPetHeaderTemplate")
    if ok and h then
      h:SetAttribute("template", "SecureUnitButtonTemplate")
      h:SetAttribute("groupFilter", tostring(g))
      h:SetAttribute("showRaid", true)
      if g == 1 then
        h:SetAttribute("showParty", true)
        h:SetAttribute("showPlayer", true)
        h:SetAttribute("showSolo", true)
      end
      h:SetAttribute("sortMethod", "INDEX")
      h:SetAttribute("point", "TOP")
      h:SetAttribute("yOffset", -1)
      h:SetAttribute("initialConfigFunction", [[
        self:SetWidth(self:GetParent():GetAttribute("cellW") or 98)
        self:SetHeight(self:GetParent():GetAttribute("cellH") or 14)
        self:SetAttribute("*type1", "target")
        self:GetParent():CallMethod("PTMInitPet", self:GetName())
      ]])
      h.PTMInitPet = function(_, name) InitCell(_G[name], true, g) end
      petHeaders[g] = h
    elseif g == 1 then
      ns.Report("raid pets: no pet header on this client (" .. tostring(h) .. ")")
    end
  end

  -- TEST mode: headers can only show real units, so a plain (non-secure) grid shows the fake raid
  local preview = CreateFrame("Frame", nil, raid)
  preview:SetAllPoints()
  preview:SetFrameLevel(raid:GetFrameLevel() + 10)
  preview:Hide()
  for k = 1, 40 do
    local gg, i = math.floor((k - 1) / 5) + 1, (k - 1) % 5 + 1
    local btn = CreateFrame("Button", nil, preview)
    btn:SetSize(MINI_W - 4, 20) -- resized by ApplyLayout
    local row = Row.New(btn)
    row.group, row.index = gg, i
    btn:SetScript("OnClick", function() -- click a fake cell: select its group and member
      if InCombatLockdown() then return end
      cycle:SetAttribute("group", gg)
      S.picked, S.pickedG = i, gg
      ns.Show()
    end)
    previewCells[k] = row
  end
  -- TEST pets: 5 per group, packed under the group like real ones
  local previewPets = {}
  for gg = 1, 8 do
    previewPets[gg] = {}
    for k = 1, 5 do
      local btn = CreateFrame("Button", nil, preview)
      btn:SetSize(98, 14) -- resized by ApplyLayout
      local row = Row.New(btn)
      row.isPet, row.group, row.index = true, gg, k
      PetBack(btn)
      btn:Hide()
      previewPets[gg][k] = row
      previewCells[#previewCells + 1] = row
    end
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
  -- Lab: target party = POINTER: the Designer's pointer under the selected group (and its pets), pointing up;
  -- "around" styles wrap the group. gArea is the group's shape it points at.
  local gArea = CreateFrame("Frame", nil, raid)
  local gPointer = ns.styles.NewMarker(raid)
  gPointer:SetFrameLevel(raid:GetFrameLevel() + 20)

  -- GROUPS PER ROW, at most what fits on the screen at this size (the rest wraps to the next row)
  function ns.frames.FitPerRow(per, cellW, scale, screenW)
    if not screenW or screenW <= 0 then return per end -- not known yet
    local fit = math.floor((screenW / scale - 8 + RAID_GAP_X) / (cellW + RAID_GAP_X))
    return math.max(1, math.min(per, fit))
  end
  local fitPer -- set by LayoutRaid, out of combat only: the groups never move mid-fight
  local function PerRow() return fitPer or RaidPerRow() end
  ns.frames.PerRow = PerRow
  -- Where a group's cell goes (raid-local offsets); same grid for real and TEST cells
  local function CellPos(g, i)
    local cw, ch = CellW(), CellH()
    local my = -4 - (i - 1) * (ch + 1) -- members: always top to bottom
    -- Groups in normal order (1, 2, 3... left to right, GROUPS PER ROW per row, then the next row),
    -- pushed against the right edge: the frame's top-right corner holds the last group in use.
    -- A new group takes that spot and the others shift one to the left (1 per row = stacked).
    local per, n = PerRow(), math.max(1, S.raidN or 8)
    local step = cw + RAID_GAP_X
    if g > n then return 4 + (per - 1 + g - n) * step, my end -- not in use (only seen mid-fight, fixed after)
    local row = math.floor((g - 1) / per)
    local inRow = math.min(per, n - row * per) -- groups in this row
    local col = (g - 1) % per
    return 4 + (per - inRow + col) * step, my - row * (5 * (ch + 1) + PetRoom() + RAID_GAP)
  end
  -- Where a group's k-th pet goes: centered under its 5th member slot, packed top to bottom
  local function PetPos(g, k)
    local x, y = CellPos(g, 1)
    local pw, ph = PetSize()
    return x + math.floor((CellW() - pw) / 2), y - 5 * (CellH() + 1) - PET_TOP - (k - 1) * (ph + 1)
  end

  ns.raidPetHeaders = petHeaders
  local function GroupRect(gg) -- left, right, top, bottom of a full 5-slot group (raid-local)
    local x, y = CellPos(gg, 1)
    local _, y5 = CellPos(gg, 5)
    return x, x + CellW(), y, y5 - CellH()
  end
  -- Background around groups 1 to the highest in use (right to left, maybe over several rows), and the
  -- screen clamp: the empty slots (groups not in use) may go off screen, only the groups must stay on it.
  -- The clamp margins must match the frame's CURRENT size: LayoutRaid calls this right after resizing and
  -- before placing the frame, else the game shoves the frame to fit stale margins (it jumped around when
  -- GROUPS PER ROW changed, and stayed there).
  function FitBg(lastG)
    local left, right, bottom = math.huge, -math.huge, 0
    for gg = 1, math.max(1, lastG or 1) do
      local gl, gr, _, gb = GroupRect(gg)
      left, right, bottom = math.min(left, gl), math.max(right, gr), math.min(bottom, gb)
    end
    left = left - 4
    raidBg:ClearAllPoints()
    raidBg:SetPoint("TOPLEFT", raid, "TOPLEFT", left, 0)
    raidBg:SetSize(right + 4 - left, -bottom + 4)
    if not InCombatLockdown() then
      pcall(raid.SetClampRectInsets, raid, left, 0, 0, math.max(0, raid:GetHeight() - raidBg:GetHeight()))
    end
  end
  ns.RaidCellPos, ns.RaidPetPos = CellPos, PetPos -- pure math (also used by the unit tests)

  function ns.LayoutRaid()
    local cw = CellW()
    if not InCombatLockdown() then
      fitPer = ns.frames.FitPerRow(RaidPerRow(), cw, ns.core.Scale(), UIParent:GetWidth())
    end
    for _, row in ipairs(previewCells) do
      local x, y
      if row.isPet then x, y = PetPos(row.group, row.index) else x, y = CellPos(row.group, row.index) end
      row.slot:ClearAllPoints()
      row.slot:SetPoint("TOPLEFT", raid, "TOPLEFT", x, y)
    end
    if InCombatLockdown() then return end
    ns.EnsurePos(raid, "pos") -- before the scale/size change (one spot for box and raid frames)
    raid:SetScale(ns.core.Scale())
    for g, h in ipairs(headers) do
      h:SetAttribute("cellW", cw)
      h:SetAttribute("cellH", CellH())
      h:SetAttribute("point", "TOP") -- members always stack downward
      h:SetAttribute("xOffset", 0)
      h:SetAttribute("yOffset", -1)
      local x, y = CellPos(g, 1)
      h:ClearAllPoints()
      h:SetPoint("TOPLEFT", raid, "TOPLEFT", x, y)
    end
    local pw, ph = PetSize()
    for g, h in pairs(petHeaders) do
      h:SetAttribute("cellW", pw)
      h:SetAttribute("cellH", ph)
      local x, y = PetPos(g, 1)
      h:ClearAllPoints()
      h:SetPoint("TOPLEFT", raid, "TOPLEFT", x, y)
    end
    local stackH = 5 * (CellH() + 1) + PetRoom()
    local per = PerRow()
    local rows = math.ceil(8 / per)
    raid:SetSize(per * cw + (per - 1) * RAID_GAP_X + 8, rows * stackH + (rows - 1) * RAID_GAP + 8)
    FitBg(S.raidN or 8) -- clamp margins for the new size first...
    ns.PlacePos(raid, PTM_DB and PTM_DB.pos) -- ...then the saved top-right corner
  end

  -- Your own group lists you first (by name list) when the addon draws the frames; every other
  -- group (or all of them, with Grid2 on screen) keeps the raid's order. Out of combat only.
  -- Attribute order matters: each change re-sorts, and no filter at all would show the whole raid.
  function ns.SortRaid(ownG, nameList)
    if InCombatLockdown() then return end
    local function Set(h, k, v) if h:GetAttribute(k) ~= v then h:SetAttribute(k, v) end end
    for g, h in ipairs(headers) do
      if g == ownG and nameList then
        Set(h, "nameList", nameList)
        Set(h, "sortMethod", "NAMELIST")
        Set(h, "groupFilter", nil)
      else
        Set(h, "groupFilter", tostring(g))
        Set(h, "sortMethod", "INDEX")
        Set(h, "nameList", nil)
      end
    end
  end

  -- How many members each group has (roster) and how many cells each group's header shows. A group showing
  -- fewer than it has means members are missing from the frames (Debug prints both).
  function ns.RaidCounts()
    local roster, shown = {}, {}
    for g = 1, 8 do roster[g], shown[g] = 0, 0 end
    if IsInRaid() then
      for r = 1, GetNumGroupMembers() do
        local g = select(3, GetRaidRosterInfo(r))
        if g and roster[g] then roster[g] = roster[g] + 1 end
      end
    end
    for btn in pairs(cells) do
      if btn:IsVisible() then
        for g, h in ipairs(headers) do if btn:GetParent() == h then shown[g] = shown[g] + 1 end end
      end
    end
    return roster, shown
  end
  -- Safety net: your group lists you first by a list of names. If it ever shows fewer members than the roster
  -- has (a name that didn't match), drop the name list for this session: the raid's own order, nobody missing.
  local function CheckNameList()
    if S.noNameList or InCombatLockdown() or not IsInRaid() then return end
    local roster, shown = ns.RaidCounts()
    for g, h in ipairs(headers) do
      if h:GetAttribute("nameList") and h:IsVisible() and shown[g] < roster[g] then
        S.noNameList = true
        ns.SortRaid(nil)
        ns.Report(("raid frames: your group (%d) showed %d of %d members by name; now in raid order (you not first)")
          :format(g, shown[g], roster[g]))
        return
      end
    end
  end

  -- Pre-create every cell out of combat (5 per group), so nothing is built mid-fight
  function ns.PrepareRaid()
    if InCombatLockdown() then return end
    local was = raid:IsShown()
    raid:Show()
    for _, h in ipairs(headers) do
      h:SetAttribute("startingIndex", -4)
      h:SetAttribute("startingIndex", 1)
    end
    for _, h in pairs(petHeaders) do
      local shown = h:IsShown()
      h:Show()
      h:SetAttribute("startingIndex", -4)
      h:SetAttribute("startingIndex", 1)
      h:SetShown(shown)
    end
    raid:SetShown(was)
    ns.LayoutRaid()
  end

  function ns.DrawRaid()
    local on = RaidOn()
    if not InCombatLockdown() then
      if raid:IsShown() ~= on then raid:SetShown(on) end
      for _, h in ipairs(headers) do
        local want = on and not S.testing
        if h:IsShown() ~= want then h:SetShown(want) end
      end
      for _, h in pairs(petHeaders) do
        local want = on and not S.testing and ns.PetsOn()
        if h:IsShown() ~= want then h:SetShown(want) end
      end
    end
    preview:SetShown(on and S.testing)
    if not on then return end
    local g = cycle:GetAttribute("group") or 1
    raidTitle:SetText((S.testing and "|cffff4040TEST|r " or "") .. "Group " .. g)
    -- draw cells; note the highest group in use: the background covers full 5-slot groups up to it
    local lastG = 1
    local function Note(gg) if gg > lastG then lastG = gg end end
    -- Which groups are in use comes first and the layout follows it BEFORE any cell draws: groups past the
    -- remembered count sit off to the side, so a stale count (or one failing cell) must never leave them there.
    if S.testing then
      for gg = 1, 8 do if names[gg] and next(names[gg]) then Note(gg) end end
    else
      for btn in pairs(cells) do
        if btn:IsVisible() then
          for gg, h in ipairs(headers) do if btn:GetParent() == h then Note(gg) end end
        end
      end
    end
    -- groups in use changed: shift the groups (positions only change out of combat; LayoutRaid knows)
    if lastG ~= S.raidN and not InCombatLockdown() then S.raidN = lastG; ns.LayoutRaid() end
    -- each cell draws on its own: one failing cell reports itself and the others still draw
    local function DrawCell(row, ...)
      local ok, e = pcall(row.Draw, row, ...)
      if not ok then ns.Report("raid cell: " .. tostring(e)) end
    end
    if S.testing then
      for k, row in ipairs(previewCells) do
        if not row.isPet then
          local fake = names[row.group] and names[row.group][row.index] or nil
          row.slot:SetShown(fake ~= nil)
          if fake then DrawCell(row, nil, fake, row.group == S.pickedG and S.picked == row.index, k) end
        end
      end
      -- sample pets, packed in member order under their group
      local pets = ns.PetsOn() and (PTM_TestGroups or {}).pets or {}
      for gg = 1, 8 do
        local list = {}
        for i = 1, 5 do local p = pets[gg] and pets[gg][i]; if p and names[gg] and names[gg][i] then list[#list + 1] = p end end
        for k, row in ipairs(previewPets[gg]) do
          local p = list[k]
          row.slot:SetShown(p ~= nil)
          if p then DrawCell(row, nil, { p[1], "PET", p[2], [10] = p[3] }, false, 5 + k) end
        end
      end
    else
      for btn, row in pairs(cells) do
        if btn:IsVisible() then DrawCell(row, btn:GetAttribute("unit"), nil, false, 1) end
      end
      if C_Timer and not S.nameCheckSoon then -- once, half a second on: after the header has re-sorted
        S.nameCheckSoon = true
        C_Timer.After(0.5, function() S.nameCheckSoon = false; CheckNameList() end)
      elseif not C_Timer then CheckNameList() end
    end
    FitBg(lastG)
    local l, r, t, b = GroupRect(g)
    raidMark:ClearAllPoints()
    raidMark:SetPoint("TOPLEFT", raid, "TOPLEFT", l - 2, t + 2)
    raidMark:SetSize(r - l + 4, t - b + 4)
    local style = MarkStyle()
    rArrow:ClearAllPoints()
    if ns.Redesign() then -- Lab: target party = POINTER (the Designer's pointer, under the group, pointing up)
      local np = 0 -- the group's shown pets: the pointer goes under them
      if S.testing then
        for _, row in ipairs(previewPets[g]) do if row.slot:IsShown() then np = np + 1 end end
      else
        for btn, row in pairs(cells) do if row.isPet and row.group == g and btn:IsVisible() then np = np + 1 end end
      end
      local _, ph = PetSize()
      local drop = np > 0 and (PET_TOP + np * (ph + 1)) or 0
      for _, e in ipairs(rEdges) do e:Hide() end
      rArrow:Hide()
      gArea:ClearAllPoints()
      gArea:SetPoint("TOPLEFT", raid, "TOPLEFT", l, t)
      gArea:SetSize(r - l, t - b + drop)
      ns.styles.Shape(gPointer, ns.styles.Current(), math.min(CellH(), 28), ns.TARGET_COLOR, ns.styles.GroupSide(), gArea)
      gPointer:Show()
    else
      local bc = ns.BOX_COLOR -- color key "box"
      for _, e in ipairs(rEdges) do e:SetColorTexture(bc[1], bc[2], bc[3], 1); e:SetShown(style == "box") end
      rArrow:SetSize(14, 14)
      rArrow:SetRotation(-math.pi / 2)
      rArrow:SetPoint("LEFT", raidMark, "RIGHT", -3, 0)
      rArrow:SetShown(style == "arrow")
      gPointer:Hide()
    end
    raidMark:Show()
  end
end

-- exports
ns.raid = raid
