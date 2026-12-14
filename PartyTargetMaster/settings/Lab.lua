-- Party Target Master: settings app / Lab: a small window for new settings while they're tried out.
-- Opened by the "Lab" button left of Debug in the settings window's title bar. Settings land here first so the
-- main window stays as it is; once one has proven itself it moves into the main window (or is dropped).
local _, ns = ...

local W, H = 320, 150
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

-- LOOK: the current look, or the possible redesign (docs/PLAN-redesign.md)
local head = lab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
head:SetPoint("TOPLEFT", 14, -58)
head:SetText("LOOK")
local LOOKS = {
  { key = "current", label = "Current", tip = { "How it is now:", "Threat: the strip on the left, plus a red box on the bar's edge at 100%.",
    "Your target: the Designer marker (arrow) by its row.", "Selected group: the gold box (or arrow, POINTER STYLE)." } },
  { key = "redesign", label = "Possible redesign", tip = { "Being tried out:", "Threat: only the strip on the left (no red box on the bar).",
    "Your target: a gold box on its row's edge.", "Selected group: no box; a gold arrow under it, pointing up at it." } },
}
local tiles = {}
local tw = math.floor((W - 28 - 6) / 2)
for i, lk in ipairs(LOOKS) do
  local b = CreateFrame("Button", nil, lab)
  b:SetSize(tw, 26)
  b:SetPoint("TOPLEFT", 14 + (i - 1) * (tw + 6), -78)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.bg:SetColorTexture(0.12, 0.12, 0.12, 1)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("CENTER", 0, 1)
  b.text:SetText(lk.label)
  b.edge = b:CreateTexture(nil, "OVERLAY")
  b.edge:SetPoint("BOTTOMLEFT", 0, 0)
  b.edge:SetPoint("BOTTOMRIGHT", 0, 0)
  b.edge:SetHeight(2)
  b.edge:SetColorTexture(0.3, 1, 0.3, 1)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.12)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(lk.label)
    for _, l in ipairs(lk.tip) do GameTooltip:AddLine(l, 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnClick", function()
    if not PTM_DB then return end
    PTM_DB.look = lk.key ~= "current" and lk.key or nil
    ns.Changed()
    lab.Update()
  end)
  b.key = lk.key
  tiles[i] = b
end
local note = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Tip: turn on TEST RAID to see it right away.")

function lab.Update()
  local cur = ns.Redesign() and "redesign" or "current"
  for _, b in ipairs(tiles) do b.edge:SetShown(b.key == cur) end
end
lab:SetScript("OnShow", lab.Update)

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

ns.lab = lab
