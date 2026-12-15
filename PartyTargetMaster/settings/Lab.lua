-- Party Target Master: settings app / Lab: a small window for new settings while they're tried out.
-- Opened by the "Lab" button left of Debug in the settings window's title bar. Settings land here first so the
-- main window stays as it is; once one has proven itself it moves into the main window (or is dropped).
local _, ns = ...

local W, H = 320, 120
local lab = CreateFrame("Frame", "PTMLab", UIParent, "BasicFrameTemplateWithInset")
lab:SetSize(W, H)
lab:SetPoint("CENTER", 0, 160)
lab:SetFrameStrata("FULLSCREEN") -- above the settings window, like the Designer
lab:SetToplevel(true)
lab:SetMovable(true)
lab:EnableMouse(true)
lab:RegisterForDrag("LeftButton")
lab:SetScript("OnDragStart", lab.StartMoving)
lab:SetScript("OnDragStop", lab.StopMovingOrSizing)
lab:SetClampedToScreen(true)
lab:Hide()
tinsert(UISpecialFrames, "PTMLab") -- Esc closes it
local title = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
title:SetPoint("TOP", 0, -6)
title:SetText("Lab")
local sub = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sub:SetPoint("TOPLEFT", 14, -30)
sub:SetWidth(W - 28)
sub:SetJustifyH("LEFT")
sub:SetText("New settings being tried out. They may move into the main window later.")

-- (empty for now: "who gets the pointer" was tried here and moved to TARGET ARROW in the main window)
local empty = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
empty:SetPoint("TOPLEFT", 14, -60)
empty:SetWidth(W - 28)
empty:SetJustifyH("LEFT")
empty:SetText("Nothing being tried right now.")
local note = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Tip: TEST RAID shows changes right away.")


-- the Lab button: in the settings window's title bar, left of Debug
local ui = ns.ui
local btn = CreateFrame("Button", nil, ui, "UIPanelButtonTemplate")
btn:SetSize(40, 18)
btn:SetPoint("TOPRIGHT", -82, -2)
btn:SetText("|cff66ddffLab|r")
btn:SetNormalFontObject("GameFontNormalSmall")
btn:SetHighlightFontObject("GameFontHighlightSmall")
btn:SetScript("OnClick", function() lab:SetShown(not lab:IsShown()) end)
btn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Lab")
  GameTooltip:AddLine("New settings being tried out, in their own window.", 1, 1, 1, true)
  GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
-- Hidden while the Lab is empty (1.0): set to true when something is being tried here again
local LAB_IN_USE = false
btn:SetShown(LAB_IN_USE)

ns.lab = lab
