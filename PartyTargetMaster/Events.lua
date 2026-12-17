-- Party Target Master: Events (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local DEFAULTS, GAME_TESTED, GameLabel, box, DISPEL_ORDER = ns.core.DEFAULTS, ns.GAME_TESTED, ns.GameLabel, ns.box, ns.DISPEL_ORDER
local ApplyLayout, ResetBlockedPasses, Refresh, ui, UpdateUI, SetUnlocked = ns.ApplyLayout, ns.ResetBlockedPasses, ns.Refresh, ns.ui, ns.UpdateUI, ns.SetUnlocked
local StopWaiting = ns.StopWaiting

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
-- ===== Blizzard's own party / raid frames: hidden while ours are on screen (BLIZZARD FRAMES) =====
-- Same way Grid2 does it: parent them to a hidden frame, stop their events, re-hide if shown.
-- Can't be undone without /reload (the game's frames don't come back cleanly), and only out of combat.
-- Except in Edit Mode: there they come back (it fills them with sample members itself), so their settings
-- can still be changed, and they hide again when it closes.
function ns.SetDispels(t) -- a new set for this class (DISPEL presets and kinds)
  t = ns.core.PickedDispels(t)
  local class = select(2, UnitClass("player")) or "?"
  PTM_DB.dispelByClass = PTM_DB.dispelByClass or {}
  PTM_DB.dispelByClass[class] = t
  PTM_DB.dispel = t
end

local hidden = CreateFrame("Frame")
hidden:Hide()
local done = {} -- frame -> the parent it had
local function Editing() -- true from the moment Edit Mode starts opening
  return EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive() and true or false
end
local function Rehide(f) if not InCombatLockdown() and not Editing() then f:Hide() end end
local function HideFrame(f)
  if not f or (done[f] and f:GetParent() == hidden) then return end
  local first = not done[f]
  if first then done[f] = f:GetParent() or UIParent end
  pcall(function()
    if UnregisterUnitWatch then UnregisterUnitWatch(f) end
    f:Hide()
    f:UnregisterAllEvents()
    f:SetParent(hidden)
    if first then f:HookScript("OnShow", Rehide) end
    for _, k in ipairs({ "healthbar", "manabar", "HealthBar", "ManaBar", "spellbar" }) do
      if f[k] and f[k].UnregisterAllEvents then f[k]:UnregisterAllEvents() end
    end
  end)
end
local function HideParty()
  if PartyFrame then
    HideFrame(PartyFrame)
    if PartyFrame.PartyMemberFramePool then
      pcall(function()
        for f in PartyFrame.PartyMemberFramePool:EnumerateActive() do HideFrame(f) end
        PartyFrame.PartyMemberFramePool:ReleaseAll()
      end)
    end
  end
  for i = 1, 4 do HideFrame(_G["PartyMemberFrame" .. i]) end -- older party frames
  HideFrame(CompactPartyFrame) -- "raid-style party frames"
end
local raidHooked = false
local raidScale = {} -- frame -> the scale it had
local function HideRaid()
  if not CompactRaidFrameManager then return end
  local function Off(f)
    if not f then return end
    raidScale[f] = raidScale[f] or f:GetScale()
    pcall(function()
      f:SetAlpha(0)
      if not InCombatLockdown() then f:SetScale(0.001); f:Hide() end
      f:UnregisterAllEvents()
    end)
  end
  local function Both()
    if Editing() then return end
    Off(CompactRaidFrameManager); Off(CompactRaidFrameContainer)
  end
  if not raidHooked then
    raidHooked = true
    if CompactRaidFrameManager_UpdateShown then hooksecurefunc("CompactRaidFrameManager_UpdateShown", Both) end
    CompactRaidFrameManager:HookScript("OnShow", Both)
    if CompactRaidFrameContainer then CompactRaidFrameContainer:HookScript("OnShow", Both) end
  end
  Both()
end
local pendingHide = false
ns.BlizzState = function() return done, raidHooked end -- for Debug: what we hid this session
function ns.HideBlizzard()
  local mode = ns.BlizzHide()
  if mode == "keep" or not (ns.ShowRows() or ns.RaidOn()) then return end -- GRID2 only: their frames, their call
  if Editing() then return end -- hidden when Edit Mode closes
  if InCombatLockdown() then pendingHide = true; return end
  pendingHide = false
  HideParty()
  if mode == "both" then HideRaid() end
end
-- Edit Mode closed: everything we hid this session hides again, whatever BLIZZARD FRAMES says now (those frames
-- no longer work until a /reload), then whatever it asks for now (it may have changed while Edit Mode was open)
local pendingEdit = false
local function AfterEditMode()
  if InCombatLockdown() then pendingEdit = true; return end
  pendingEdit = false
  if next(done) then HideParty() end
  if raidHooked then HideRaid() end
  ns.HideBlizzard()
end
-- Edit Mode opened: give back what we hid (nothing when nothing was hidden)
local function ShowForEditMode()
  if InCombatLockdown() then return end
  for f, parent in pairs(done) do
    if f ~= PartyFrame then pcall(f.SetParent, f, parent) end
  end
  if PartyFrame and done[PartyFrame] then -- last: showing it sets up its members
    pcall(function() PartyFrame:SetParent(done[PartyFrame]); PartyFrame:Show() end)
  end
  for f, scale in pairs(raidScale) do pcall(function() f:SetScale(scale); f:SetAlpha(1) end) end
end
if EventRegistry and EventRegistry.RegisterCallback then
  local owner = {}
  pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Enter", ShowForEditMode, owner)
  pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", AfterEditMode, owner)
end

events:SetScript("OnEvent", function(_, event)
  PTM_DB = PTM_DB or {}
  PTM_DB.up = PTM_DB.up or DEFAULTS.up
  PTM_DB.down = PTM_DB.down or DEFAULTS.down
  PTM_DB.scale = ns.core.Scale()
  PTM_DB.show = ns.ShowMode()
  PTM_DB.raidPos = nil -- the raid frames now share the box's spot (PTM_DB.pos)
  PTM_DB.raidPerRow, PTM_DB.raidLayout = ns.RaidPerRow(), nil -- groups per row replaced vertical/horizontal
  PTM_DB.detail, PTM_DB.forecast, PTM_DB.priorityBuffs = nil, nil, nil -- now in PTM_DB.parts (pre-release: no migration)
  if type(PTM_DB.parts) ~= "table" then
    PTM_DB.parts = {}
    for k, v in pairs(ns.core.DefaultPreset().parts) do PTM_DB.parts[k] = v end
  end
  -- a switch added later starts the way your preset has it (else the default preset's), so the preset still matches
  local from = ns.core.DefaultPreset()
  for _, p in ipairs(ns.DETAIL_PRESETS) do
    local same = true
    for _, k in ipairs(ns.DETAIL_PARTS) do
      local v = PTM_DB.parts[k]
      if v ~= nil and k ~= "hotsFrom" and v ~= p.parts[k] then same = false end
    end
    if same then from = p; break end
  end
  for _, k in ipairs(ns.DETAIL_PARTS) do
    if PTM_DB.parts[k] == nil then PTM_DB.parts[k] = from.parts[k] end
  end
  PTM_DB.collapsed = {} -- every section starts open; folding lasts for this session
  PTM_DB.colors = PTM_DB.colors or {}
  ns.ApplyColors()
  PTM_DB.pointerStyle = nil -- replaced by pointerMark (pre-release: no migration)
  PTM_DB.pointerMark = ns.core.Choice("pointerMark", "box", "arrow")
  PTM_DB.targetSide = ns.styles.Side()
  PTM_DB.blizzHide = ns.BlizzHide()
  -- dispels are picked per class: a priest gets priest kinds, the druid keeps druid kinds.
  -- First time on a class: what that class can remove (or everything if it can't remove any).
  local class = select(2, UnitClass("player")) or "?"
  if type(PTM_DB.dispelByClass) ~= "table" then PTM_DB.dispelByClass = {} end
  if type(PTM_DB.dispelByClass[class]) ~= "table" then
    PTM_DB.dispelByClass[class] = ns.ClassStartDispels(class, DISPEL_ORDER)
  end
  PTM_DB.dispel = PTM_DB.dispelByClass[class] -- the same table: edits save under this class
  ns.core.UpdateCures() -- which of those you have learned
  if event == "PLAYER_REGEN_ENABLED" then ResetBlockedPasses() end
  if event == "PLAYER_LOGIN" then
    pcall(events.RegisterEvent, events, "UI_SCALE_CHANGED") -- how many groups fit side by side may change
    pcall(events.RegisterEvent, events, "DISPLAY_SIZE_CHANGED")
    S.prepareLater = InCombatLockdown() -- a /reload mid-fight: both wait for the fight to end
    ns.frames.PrepareRoster() -- the hidden roster cells (mid-fight roster changes; see frames/Secure.lua)
    ns.PrepareRaid() -- create the raid cells first, so the aura containers get built for them
    ns.Rebuild()
    if not GAME_TESTED then
      print("|cff88ccffPTM:|r running on " .. GameLabel() .. ". Please report anything odd (/ptm probe).")
    end
  end
  if event == "PLAYER_REGEN_DISABLED" then
    -- fires just before lockdown: drop test mode so real targeting works
    if S.waiting then StopWaiting() end
    if S.unlocked then SetUnlocked(false) end -- the drag overlay would block row clicks in a fight
    S.testing = false
    S.inCombat = true -- (lockdown starts just after this event) MOVE and TEST gray out until it ends
  end
  if event == "PLAYER_REGEN_ENABLED" then
    S.inCombat = false
    if S.prepareLater then
      S.prepareLater = nil
      ns.frames.PrepareRoster(); ns.PrepareRaid(); ns.Rebuild()
    end
    if S.rebuildLater then S.rebuildLater = nil; ns.Rebuild() end -- a HoT rank learned during the fight
    if S.followLater then ns.frames.FollowTarget() end -- your target moved to another group during the fight
  end
  if event == "PLAYER_LOGIN" or (event == "PLAYER_REGEN_ENABLED" and pendingHide) then ns.HideBlizzard() end
  if event == "PLAYER_REGEN_ENABLED" and pendingEdit then AfterEditMode() end
  ApplyLayout()
  Refresh()
  -- TEST was on when the fight started: draw right now, while the frames can still be shown (a frame
  -- later the game locks them and the real raid frames would stay hidden until the fight ends)
  if event == "PLAYER_REGEN_DISABLED" and ns.DrawNow then ns.DrawNow() end
  if ui:IsShown() then UpdateUI() end
end)

-- A level or a newly trained spell: the dispel box starts showing what you can cure now
local learn = CreateFrame("Frame")
learn:RegisterEvent("PLAYER_LEVEL_UP")
learn:RegisterEvent("SPELLS_CHANGED")
learn:SetScript("OnEvent", function(_, event, level)
  if not PTM_DB or not ns.core.UpdateCures(event == "PLAYER_LEVEL_UP" and level or nil) then return end
  if InCombatLockdown() then S.rebuildLater = true else ns.Rebuild() end
  ns.Show()
  if ui:IsShown() then UpdateUI() end
end)

-- Minimap icon: left-click settings, right-click lock/unlock
local icon = CreateFrame("Button", "PTMMinimapButton", Minimap)
icon:SetSize(31, 31)
icon:SetFrameStrata("MEDIUM")
icon:SetFrameLevel(Minimap:GetFrameLevel() + 10) -- on top of the map (and its border), like other addons' buttons
icon:SetClampedToScreen(true)
icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
icon:RegisterForDrag("LeftButton")
-- Sits on the map's edge at a saved angle; drag it around the edge like other addons' buttons
local function PlaceIcon()
  local a = math.rad(PTM_DB and tonumber(PTM_DB.minimapAngle) or DEFAULTS.minimapAngle)
  local r = Minimap:GetWidth() / 2 + 10
  icon:ClearAllPoints()
  icon:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
PlaceIcon()
icon:SetScript("OnDragStart", function(self)
  self:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter()
    local s = Minimap:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    PTM_DB.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
    PlaceIcon()
  end)
end)
icon:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
icon:HookScript("OnShow", PlaceIcon)
local plate = icon:CreateTexture(nil, "BACKGROUND")
plate:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
plate:SetSize(20, 20)
plate:SetPoint("TOPLEFT", 7, -5)
local pic = icon:CreateTexture(nil, "ARTWORK")
-- the wise master, pre-cut round in the image itself (no frame, transparent corners), filling the ring's hole
pic:SetTexture("Interface\\AddOns\\PartyTargetMaster\\Media\\icon-round")
pic:SetSize(20, 20)
pic:SetPoint("TOPLEFT", 6, -5)
icon:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mmRing = icon:CreateTexture(nil, "OVERLAY")
mmRing:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmRing:SetSize(53, 53)
mmRing:SetPoint("TOPLEFT")
icon:SetScript("OnClick", function(_, button)
  if button == "RightButton" then
    if not ns.ShowRows() then return print("PTM: nothing to move in GRID2 mode (Grid2 moves its own frames).") end
    SetUnlocked(not S.unlocked)
  else SlashCmdList.PTM() end
end)
icon:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:SetText("Party Target Master")
  GameTooltip:AddLine("Left-click: settings", 1, 1, 1)
  GameTooltip:AddLine("Right-click: unlock / lock the frames", 1, 1, 1)
  GameTooltip:AddLine("Drag: move around the map", 0.7, 0.7, 0.7)
  GameTooltip:Show()
end)
icon:SetScript("OnLeave", function() GameTooltip:Hide() end)

local restore = CreateFrame("Frame")
restore:RegisterEvent("PLAYER_LOGIN")
restore:SetScript("OnEvent", function()
  PlaceIcon() -- saved angle is known now
  ns.PlacePos(box, PTM_DB and PTM_DB.pos)
end)

