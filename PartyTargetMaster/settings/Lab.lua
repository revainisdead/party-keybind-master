-- Party Target Master: settings app / Lab: a small window for new settings while they're tried out.
-- Opened by the "Lab" button left of Debug in the settings window's title bar. Settings land here first so the
-- main window stays as it is; once one has proven itself it moves into the main window (or is dropped).
local _, ns = ...

local W, H = 320, 140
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

-- Me in spot 1: in a raid, you are member 1 of your own group (box, raid frames, PTM1). Off (default):
-- every group keeps the raid's own order, the same as the game's frames. Trying it out: it needs a name
-- list for your group, which can't change in combat (someone moved into your group mid-fight shows
-- after the fight), and it blocks fixing target macros after mid-fight roster changes.
local me = CreateFrame("CheckButton", nil, lab, "UICheckButtonTemplate")
me:SetSize(24, 24)
me:SetPoint("TOPLEFT", 10, -54)
local meText = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
meText:SetPoint("LEFT", me, "RIGHT", 2, 1)
meText:SetText("Me in spot 1")
local meNote = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
meNote:SetPoint("TOPLEFT", 14, -80)
meNote:SetWidth(W - 28)
meNote:SetJustifyH("LEFT")
meNote:SetText("In a raid, you are member 1 of your own group (PTM1 = you). Off: groups keep the raid's own order.")
me:SetScript("OnClick", function(self)
  if InCombatLockdown() then self:SetChecked(ns.core.MeFirst()); return print("PTM: leave combat first.") end
  PTM_DB.meFirst = self:GetChecked() and true or false
  ns.Changed()
end)
lab:SetScript("OnShow", function() me:SetChecked(ns.core.MeFirst()) end)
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
-- The Lab is for development: its button shows only in dev builds (make dev), never in a release
btn:SetShown(ns.core.IsDev())

ns.lab = lab
