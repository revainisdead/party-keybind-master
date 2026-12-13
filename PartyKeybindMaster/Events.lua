-- Party Keybind Master: Events (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local DEFAULTS, GAME_TESTED, GameLabel, box, DISPEL_ORDER, CLASS_DISPELS = ns.DEFAULTS, ns.GAME_TESTED, ns.GameLabel, ns.box, ns.DISPEL_ORDER, ns.CLASS_DISPELS
local ApplyLayout, ResetBlockedPasses, Refresh, ui, UpdateUI, SetUnlocked = ns.ApplyLayout, ns.ResetBlockedPasses, ns.Refresh, ns.ui, ns.UpdateUI, ns.SetUnlocked
local StopWaiting = ns.StopWaiting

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
  PKM_DB.raidPerRow, PKM_DB.raidLayout = ns.RaidPerRow(), nil -- groups per row replaced vertical/horizontal
  PKM_DB.detail, PKM_DB.forecast, PKM_DB.priorityBuffs = nil, nil, nil -- now in PKM_DB.parts (pre-release: no migration)
  if type(PKM_DB.parts) ~= "table" then
    PKM_DB.parts = {}
    for k, v in pairs(ns.DETAIL_PRESETS[3].parts) do PKM_DB.parts[k] = v end -- HEALER
  end
  PKM_DB.collapsed = {} -- every section starts open; folding lasts for this session
  PKM_DB.colors = PKM_DB.colors or {}
  ns.ApplyColors()
  PKM_DB.pointerStyle = nil -- replaced by pointerMark (pre-release: no migration)
  PKM_DB.pointerMark = PKM_DB.pointerMark == "arrow" and "arrow" or "box"
  if not PKM_DB.dispel then -- first run: what your class can remove, or everything
    local mine = CLASS_DISPELS[select(2, UnitClass("player"))]
    PKM_DB.dispel = {}
    for _, k in ipairs(DISPEL_ORDER) do PKM_DB.dispel[k] = mine == nil or mine[k] == true end
  end
  if event == "PLAYER_REGEN_ENABLED" then ResetBlockedPasses() end
  if event == "PLAYER_LOGIN" then
    ns.PrepareRaid() -- create the raid cells first, so the aura containers get built for them
    ns.Rebuild()
    if not GAME_TESTED then
      print("|cff88ccffPKM:|r running on " .. GameLabel() .. ". Please report anything odd (/pkm probe).")
    end
  end
  if event == "PLAYER_REGEN_DISABLED" then
    -- fires just before lockdown: drop test mode so real targeting works
    if S.waiting then StopWaiting() end
    if S.unlocked then SetUnlocked(false) end -- the drag overlay would block row clicks in a fight
    S.testing = false
  end
  ApplyLayout()
  Refresh()
  if ui:IsShown() then UpdateUI() end
end)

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
  if button == "RightButton" then SetUnlocked(not S.unlocked) else SlashCmdList.PKM() end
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
  ns.PlacePos(box, PKM_DB and PKM_DB.pos)
end)

