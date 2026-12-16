-- Party Target Master: styles app / Designer window (part of the addon; files share the "ns" table)
-- A small window for how things look. First piece: the target marker style (styles/*.lua),
-- picked from a list, with a live preview group. See docs/PLAN-designer.md for where this goes.
local _, ns = ...

local W, H = 340, 270 -- height grows with the preview group (DrawPreview)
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
title:SetText("Arrow Designer")

local head = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
head:SetPoint("TOPLEFT", 14, -34)
head:SetText("TARGET MARKER")

-- Pointer color: the same saved color as the color key's "pointer" line (either one changes it)
local colorBtn = CreateFrame("Button", nil, win)
colorBtn:SetSize(110, 18)
colorBtn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -14, -31)
local colorSw = colorBtn:CreateTexture(nil, "ARTWORK")
colorSw:SetSize(14, 14)
colorSw:SetPoint("RIGHT", 0, 0)
local colorTx = colorBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
colorTx:SetPoint("RIGHT", colorSw, "LEFT", -5, 0)
colorTx:SetText("Pointer color")
local colorHl = colorBtn:CreateTexture(nil, "HIGHLIGHT")
colorHl:SetAllPoints()
colorHl:SetColorTexture(1, 1, 1, 0.1)
colorBtn:SetScript("OnClick", function(self) if ns.PickColor then ns.PickColor("target", "Pointer", self) end end)
colorBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:SetText("Pointer color")
  GameTooltip:AddLine("The same color as the COLOR KEY's pointer line: change it here or there.", 1, 1, 1, true)
  GameTooltip:Show()
end)
colorBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Pointer on: PARTY or MEMBER (the other gets the gold box). The same setting as TARGET ARROW's
-- Party / Member rows in the main window, as one toggle.
local onLabel = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
onLabel:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -11)
onLabel:SetText("Pointer on:")
local onTiles = {}
for i, o in ipairs({ { look = "party", label = "PARTY", tip = "The pointer marks the group you're on; your target gets the gold box." },
  { look = "current", label = "MEMBER", tip = "The pointer marks your target's row; the group gets the gold box." } }) do
  local b = CreateFrame("Button", nil, win)
  b:SetSize(80, 20)
  b:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 70 + (i - 1) * 86, -6)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("CENTER", 0, 1)
  b.text:SetText(o.label)
  b.edge = b:CreateTexture(nil, "OVERLAY")
  b.edge:SetPoint("BOTTOMLEFT"); b.edge:SetPoint("BOTTOMRIGHT")
  b.edge:SetHeight(2)
  b.edge:SetColorTexture(0.3, 1, 0.3, 1)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.12)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Pointer on " .. o.label:lower())
    GameTooltip:AddLine(o.tip, 1, 1, 1, true)
    GameTooltip:AddLine("Same setting as TARGET ARROW in the main window.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnClick", function()
    if not PTM_DB then return end
    PTM_DB.look = o.look
    ns.Changed()
    win.Update()
  end)
  b.party = i == 1
  onTiles[i] = b
end

-- Dropdown: a button showing the current style; click opens the list below it
local pick = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
pick:SetSize(W - 28, 22)
pick:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -32)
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

-- Preview: a sample group of 5, drawn by the same Row class as the real frames, marked the way your
-- settings mark things: pointer on the party (under / over the group) or on your target's row, and the gold
-- box on the other. Member 2 is your target.
local PREV_TOP = 112 -- where the preview area starts (from the window top)
local POINTER_ROOM = 36 -- room above and below the group for a party pointer
local area = CreateFrame("Frame", nil, win)
area:SetPoint("TOPLEFT", 14, -PREV_TOP)
area:SetPoint("RIGHT", -14, 0)
local abg = area:CreateTexture(nil, "BACKGROUND")
abg:SetAllPoints()
abg:SetColorTexture(0, 0, 0, 0.35)
local group = CreateFrame("Frame", nil, area) -- the 5 rows
local FAKE = { -- under 60%: a heal is being cast on it
  { "Tankbear", "WARRIOR", 85, nil, nil, 60, nil, "TANK" },
  { "Preview", "DRUID", 50 },
  { "Frosty", "MAGE", 90 },
  { "Holymoly", "PRIEST", 70, nil, nil, nil, nil, "HEALER", 60 },
  { "Sneaky", "ROGUE", 35, nil, "Poison" },
}
local prevRows = {}
for i = 1, 5 do
  local slot = CreateFrame("Frame", nil, group)
  prevRows[i] = ns.Row.New(slot)
end
-- the group's marks: the party pointer (Designer style) or the gold box around the group
local gPointer = ns.styles.NewMarker(area)
gPointer:SetFrameLevel(area:GetFrameLevel() + 20)
local gBox = {}
for k = 1, 4 do
  gBox[k] = area:CreateTexture(nil, "OVERLAY")
  gBox[k]:SetSnapToPixelGrid(false); gBox[k]:SetTexelSnappingBias(0)
end
gBox[1]:SetPoint("TOPLEFT", group, -2, 2); gBox[1]:SetPoint("TOPRIGHT", group, 2, 2); gBox[1]:SetHeight(2)
gBox[2]:SetPoint("BOTTOMLEFT", group, -2, -2); gBox[2]:SetPoint("BOTTOMRIGHT", group, 2, -2); gBox[2]:SetHeight(2)
gBox[3]:SetPoint("TOPLEFT", group, -2, 2); gBox[3]:SetPoint("BOTTOMLEFT", group, -2, -2); gBox[3]:SetWidth(2)
gBox[4]:SetPoint("TOPRIGHT", group, 2, 2); gBox[4]:SetPoint("BOTTOMRIGHT", group, 2, -2); gBox[4]:SetWidth(2)
-- the preview is a picture: its parts never take the mouse, so dragging there moves the window
local function NoMouse(f)
  if f.EnableMouse then f:EnableMouse(false) end
  for _, c in ipairs({ f:GetChildren() }) do NoMouse(c) end
end
NoMouse(area)
local function DrawPreview()
  local cw, ch = ns.CellW(), ns.CellH()
  local gh = 5 * (ch + 1) - 1
  local party = ns.Redesign()
  local areaH = gh + 2 * POINTER_ROOM
  area:SetHeight(areaH)
  win:SetHeight(PREV_TOP + areaH + 104) -- + HEAL FORECAST and the note below it
  group:SetSize(cw, gh)
  group:ClearAllPoints()
  -- room for the row pointer on its side (TARGET ARROW), else centered
  local aw = W - 28
  local x = math.floor((aw - cw) / 2)
  if not party then x = ns.styles.Side() == "right" and 12 or (aw - cw - 12) end
  group:SetPoint("TOPLEFT", area, "TOPLEFT", x, -POINTER_ROOM)
  for i, row in ipairs(prevRows) do
    row.slot:SetSize(cw, ch)
    row.slot:ClearAllPoints()
    row.slot:SetPoint("TOPLEFT", group, "TOPLEFT", 0, -(i - 1) * (ch + 1))
    pcall(function()
      row:Layout()
      row:Draw(nil, FAKE[i], i == 2, i)
      if i == 2 then row.fakeHot = 18; row:UpdateForecast() end -- and your HoTs: both heal forecast parts show
    end)
  end
  local bc = ns.BOX_COLOR
  for _, t in ipairs(gBox) do t:SetColorTexture(bc[1], bc[2], bc[3], 1); t:SetShown(not party) end
  if party then
    pcall(ns.styles.Shape, gPointer, ns.styles.Current(), math.min(ch, 28), ns.TARGET_COLOR, ns.styles.GroupSide(), group)
    gPointer:Show()
  else
    gPointer:Hide()
  end
  NoMouse(area)
end

local note = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Other colors: click them in the COLOR KEY.")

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
      ns.Restyle() -- restyles every row's heal forecast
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
  local tc = ns.TARGET_COLOR
  colorSw:SetColorTexture(tc[1], tc[2], tc[3], 1)
  desc:SetText(st.desc or "")
  for _, b in ipairs(buttons) do b.check:SetShown(b.key == st.key) end
  local party = ns.Redesign()
  for _, b in ipairs(onTiles) do
    local on = b.party == party
    b.edge:SetShown(on)
    b.bg:SetColorTexture(on and 0.2 or 0.12, on and 0.22 or 0.12, on and 0.2 or 0.12, 1)
  end
  -- pointer on the party shows in RAID mode only: in BOX / BOTH the style list grays out and says so
  local used = not party or ns.RaidOn()
  if not used then list:Hide() end
  pick:SetEnabled(used)
  pick:SetAlpha(used and 1 or 0.45)
  if not used then desc:SetText("The pointer on your party shows in RAID mode only. Pick MEMBER above to use it here.") end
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
      ns.Restyle() -- every row's pointer (and the party pointer under the group, on the next draw)
      Update()
      if ns.UpdateUI then ns.UpdateUI() end -- the DESIGNER tile names the style
    end)
  end
  list:SetHeight(#ns.styles.list * 18 + 4)
end
pick:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
win:SetScript("OnShow", function() Build(); Update() end)
win:SetScript("OnHide", function() list:Hide(); ns.PickColor() end) -- the color picker never outlives its window

-- Opened from the DESIGNER section in the settings window; the tile there lights while this is open
win:HookScript("OnShow", function() if ns.UpdateUI then ns.UpdateUI() end end)
win:HookScript("OnHide", function() if ns.UpdateUI then ns.UpdateUI() end end)

ns.styles.window = win
