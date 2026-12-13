-- Party Target Master: Designer (part of the addon; files share the "ns" table)
-- A small window for how things look. First piece: the target marker style (Styles/*.lua),
-- picked from a list, with a live preview row. See docs/PLAN-designer.md for where this goes.
local _, ns = ...
local ui = ns.ui

local W, H = 300, 196
local win = CreateFrame("Frame", "PTMDesigner", UIParent, "BasicFrameTemplateWithInset")
win:SetSize(W, H)
win:SetPoint("CENTER", 0, 120)
-- one layer above the settings window (DIALOG), so none of its parts poke through or catch the mouse;
-- the style list opens above this (FULLSCREEN_DIALOG)
win:SetFrameStrata("FULLSCREEN")
win:SetToplevel(true)
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", win.StartMoving)
win:SetScript("OnDragStop", win.StopMovingOrSizing)
win:SetClampedToScreen(true)
win:Hide()
tinsert(UISpecialFrames, "PTMDesigner") -- Esc closes it
local title = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
title:SetPoint("TOP", 0, -6)
title:SetText("Designer")

local head = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
head:SetPoint("TOPLEFT", 14, -34)
head:SetText("TARGET MARKER")

-- Dropdown: a button showing the current style; click opens the list below it
local pick = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
pick:SetSize(W - 28, 22)
pick:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -6)
local list = CreateFrame("Frame", nil, pick)
list:SetFrameStrata("FULLSCREEN_DIALOG")
list:SetPoint("TOPLEFT", pick, "BOTTOMLEFT", 0, -2)
list:SetWidth(W - 28)
list:EnableMouse(true)
list:Hide()
local lbg = list:CreateTexture(nil, "BACKGROUND")
lbg:SetAllPoints()
lbg:SetColorTexture(0.05, 0.05, 0.05, 0.97)

local desc = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
desc:SetPoint("TOPLEFT", pick, "BOTTOMLEFT", 2, -6)
desc:SetWidth(W - 32)
desc:SetJustifyH("LEFT")

-- Preview: one fake row, selected, drawn by the same Row class as the real frames
local prevSlot = CreateFrame("Frame", nil, win)
prevSlot:SetPoint("TOPLEFT", win, "TOPLEFT", 120, -118)
local preview = ns.Row.New(prevSlot)
-- the preview is a picture: its parts never take the mouse, so dragging there moves the window
local function NoMouse(f)
  if f.EnableMouse then f:EnableMouse(false) end
  for _, c in ipairs({ f:GetChildren() }) do NoMouse(c) end
end
NoMouse(prevSlot)
local FAKE = { "Preview", "DRUID", 70, nil, nil, nil, nil, nil, nil }
local function DrawPreview()
  prevSlot:SetSize(ns.CellW(), ns.CellH())
  prevSlot:ClearAllPoints() -- room for the marker on its side (TARGET ARROW)
  if ns.TargetSide() == "right" then prevSlot:SetPoint("TOPLEFT", win, "TOPLEFT", 20, -118)
  else prevSlot:SetPoint("TOPLEFT", win, "TOPLEFT", 120, -118) end
  pcall(function()
    preview:Layout()
    preview:Draw(nil, FAKE, true, 1)
  end)
end

local note = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Color: the target color in the COLOR KEY.")

local buttons = {}
local function Update()
  local st = ns.TargetStyle()
  pick:SetText(st.name .. "  |cffaaaaaa(" .. #ns.TARGET_STYLES .. " styles)|r")
  desc:SetText(st.desc or "")
  for _, b in ipairs(buttons) do b.check:SetShown(b.key == st.key) end
  DrawPreview()
end
local function Build()
  for i, st in ipairs(ns.TARGET_STYLES) do
    local b = buttons[i] or CreateFrame("Button", nil, list)
    buttons[i] = b
    b:SetSize(W - 32, 18)
    b:SetPoint("TOPLEFT", 2, -2 - (i - 1) * 18)
    if not b.text then
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.12)
      b.check = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      b.check:SetPoint("LEFT", 4, 0)
      b.check:SetText("|cff55ff55>|r")
      b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      b.text:SetPoint("LEFT", 16, 0)
    end
    b.key = st.key
    b.text:SetText(st.name)
    b:SetScript("OnClick", function()
      PTM_DB.targetStyle = st.key
      list:Hide()
      ns.ApplyLayout() -- redraws every row's marker; no aura rebuild needed
      Update()
    end)
  end
  list:SetHeight(#ns.TARGET_STYLES * 18 + 4)
end
pick:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
win:SetScript("OnShow", function() Build(); Update() end)
win:SetScript("OnHide", function() list:Hide() end)

-- Button in the settings title bar, left of Debug
local open = CreateFrame("Button", nil, ui, "UIPanelButtonTemplate")
open:SetSize(64, 18)
open:SetPoint("TOPRIGHT", -82, -2)
open:SetText("Designer")
open:SetNormalFontObject("GameFontNormalSmall")
open:SetHighlightFontObject("GameFontHighlightSmall")
open:SetScript("OnClick", function() win:SetShown(not win:IsShown()) end)
open:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText("Designer")
  GameTooltip:AddLine("Pick how things look, like the target marker.", 1, 1, 1, true)
  GameTooltip:Show()
end)
open:SetScript("OnLeave", function() GameTooltip:Hide() end)

ns.designer = win
