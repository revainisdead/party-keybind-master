-- Party Target Master: styles app / Designer window (part of the addon; files share the "ns" table)
-- A small window for how things look. First piece: the target marker style (styles/*.lua),
-- picked from a list, with a live preview row. See docs/PLAN-designer.md for where this goes.
local _, ns = ...

local W, H = 300, 270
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

-- MOTION: Still (default) or Pulse (the marker dims and nudges toward the row)
local motionTiles = {}
local MOTIONS = {
  { key = false, label = "Still", tip = "The marker stays put." },
  { key = true, label = "Pulse", tip = "The marker dims and nudges toward the row, to catch the eye." },
}
for i, mo in ipairs(MOTIONS) do
  local b = CreateFrame("Button", nil, win)
  b:SetSize(56, 18)
  b:SetPoint("TOPRIGHT", win, "TOPRIGHT", -14 - (2 - i) * 60, -31)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.bg:SetColorTexture(0.12, 0.12, 0.12, 1)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("CENTER", 0, 1)
  b.text:SetText(mo.label)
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
    GameTooltip:SetText("Motion: " .. mo.label)
    GameTooltip:AddLine(mo.tip, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnClick", function()
    PTM_DB.targetMotion = mo.key or nil
    ns.ApplyLayout() -- every marker starts or stops moving
    if ns.Show then ns.Show() end -- and the party pointer under the group (Lab)
    win.Update()
  end)
  b.key = mo.key
  motionTiles[i] = b
end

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
preview.isPreview = true -- always shows the pointer, whichever target it is on (Lab)
-- the preview is a picture: its parts never take the mouse, so dragging there moves the window
local function NoMouse(f)
  if f.EnableMouse then f:EnableMouse(false) end
  for _, c in ipairs({ f:GetChildren() }) do NoMouse(c) end
end
NoMouse(prevSlot)
local FAKE = { "Preview", "DRUID", 50, nil, nil, nil, nil, nil, nil } -- under 60%: a heal is being cast on it
local function DrawPreview()
  prevSlot:SetSize(ns.CellW(), ns.CellH())
  prevSlot:ClearAllPoints() -- room for the marker on its side (TARGET ARROW)
  if ns.styles.Side() == "right" then prevSlot:SetPoint("TOPLEFT", win, "TOPLEFT", 20, -118)
  else prevSlot:SetPoint("TOPLEFT", win, "TOPLEFT", 120, -118) end
  pcall(function()
    preview:Layout()
    preview:Draw(nil, FAKE, true, 1)
    preview.fakeHot = 18 -- and your HoTs: both heal forecast parts show
    preview:UpdateForecast()
  end)
end

local note = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Colors: click them in the COLOR KEY.")

-- HEAL FORECAST: a style for each part of the healing after the health (ns.styles.heals)
local healHead = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
healHead:SetPoint("BOTTOMLEFT", 14, 84)
healHead:SetText("HEAL FORECAST")
local healTiles = {}
local function HealLine(part, label, y)
  local fs = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("BOTTOMLEFT", 14, y + 5)
  fs:SetText(label)
  local n = #ns.styles.heals
  local x0, gap = 96, 4
  local w = math.floor((W - 14 - x0 - gap * (n - 1)) / n)
  for i, st in ipairs(ns.styles.heals) do
    local b = CreateFrame("Button", nil, win)
    b:SetSize(w, 20)
    b:SetPoint("BOTTOMLEFT", x0 + (i - 1) * (w + gap), y)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0.12, 0.12, 0.12, 1)
    b.swatch = b:CreateTexture(nil, "ARTWORK") -- a picture of the style, in that part's color
    b.swatch:SetPoint("TOPLEFT", 2, -2)
    b.swatch:SetPoint("BOTTOMRIGHT", -2, 2)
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
      GameTooltip:SetText(st.name)
      GameTooltip:AddLine(st.desc or "", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function()
      PTM_DB[part .. "Style"] = st.key
      ns.ApplyLayout() -- restyles every row's heal forecast
      win.Update()
    end)
    b.part, b.key, b.st = part, st.key, st
    healTiles[#healTiles + 1] = b
  end
end
HealLine("hot", "Your HoTs", 56)
HealLine("cast", "Heals being cast", 32)
local function UpdateHeals()
  for _, b in ipairs(healTiles) do
    local c = b.part == "hot" and ns.COLOR_SLOTS.hotForecast or ns.FORECAST_COLOR
    ns.styles.PaintHeal(b.swatch, b.part, c, b.st) -- each tile: a picture of its own style
    b.edge:SetShown(ns.styles.Heal(b.part).key == b.key)
  end
end

local buttons = {}
local function Update()
  local st = ns.styles.Current()
  pick:SetText(st.name .. "  |cffaaaaaa(" .. #ns.styles.list .. " styles)|r")
  desc:SetText(st.desc or "")
  for _, b in ipairs(buttons) do b.check:SetShown(b.key == st.key) end
  for _, b in ipairs(motionTiles) do b.edge:SetShown(b.key == ns.styles.Moving()) end
  UpdateHeals()
  DrawPreview()
end
win.Update = Update
local function Build()
  for i, st in ipairs(ns.styles.list) do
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
      if ns.Show then ns.Show() end -- and the party pointer under the group (Lab)
      Update()
      if ns.UpdateUI then ns.UpdateUI() end -- the DESIGNER tile names the style
    end)
  end
  list:SetHeight(#ns.styles.list * 18 + 4)
end
pick:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
win:SetScript("OnShow", function() Build(); Update() end)
win:SetScript("OnHide", function() list:Hide() end)

-- Opened from the DESIGNER section in the settings window; the tile there lights while this is open
win:HookScript("OnShow", function() if ns.UpdateUI then ns.UpdateUI() end end)
win:HookScript("OnHide", function() if ns.UpdateUI then ns.UpdateUI() end end)

ns.styles.window = win
