-- Party Target Master: Designer (part of the addon; files share the "ns" table)
-- A small window for how things look. First piece: the target marker style (Styles/*.lua),
-- picked from a list, with a live preview row. See docs/PLAN-designer.md for where this goes.
local _, ns = ...
local ui = ns.ui

local W, H = 300, 252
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
note:SetText("Default color: the target color in the COLOR KEY.")

-- ===== Part colors: click a piece of the marker (on the preview, or its swatch below) =====
local function Colors(create)
  local key = ns.TargetStyle().key
  if create then
    PTM_DB.styleColors = PTM_DB.styleColors or {}
    PTM_DB.styleColors[key] = PTM_DB.styleColors[key] or {}
  end
  return PTM_DB.styleColors and PTM_DB.styleColors[key]
end
local Update -- below
local function SetPart(part, c) -- c = { r, g, b } or nil = back to the default
  local t = Colors(true)
  t[part] = c and { c[1], c[2], c[3] } or nil
  if not next(t) then PTM_DB.styleColors[ns.TargetStyle().key] = nil end
  ns.ApplyLayout() -- every row's marker, then the preview
  Update()
end

local pal = CreateFrame("Frame", nil, win)
pal:SetFrameStrata("FULLSCREEN_DIALOG")
pal:SetSize(6 * 20 + 10, 4 * 20 + 48)
pal:EnableMouse(true)
pal:Hide()
do
  local bg = pal:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.05, 0.05, 0.05, 0.97)
  pal.title = pal:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  pal.title:SetPoint("TOPLEFT", 6, -5)
  for n, c in ipairs(ns.PALETTE or {}) do
    local b = CreateFrame("Button", nil, pal)
    b:SetSize(18, 18)
    b:SetPoint("TOPLEFT", 5 + ((n - 1) % 6) * 20, -20 - math.floor((n - 1) / 6) * 20)
    local sw = b:CreateTexture(nil, "ARTWORK")
    sw:SetPoint("TOPLEFT", 1, -1)
    sw:SetPoint("BOTTOMRIGHT", -1, 1)
    sw:SetColorTexture(c[1], c[2], c[3], 1)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.5)
    b:SetScript("OnClick", function() pal:Hide(); SetPart(pal.part, c) end)
  end
  local def = CreateFrame("Button", nil, pal, "UIPanelButtonTemplate")
  def:SetSize(6 * 20 - 2, 18)
  def:SetPoint("BOTTOMLEFT", 5, 5)
  def:SetText("Default")
  def:SetNormalFontObject("GameFontNormalSmall")
  def:SetScript("OnClick", function() pal:Hide(); SetPart(pal.part, nil) end)
end
local function OpenPalette(part, anchor)
  if pal:IsShown() and pal.part == part.key then return pal:Hide() end
  pal.part = part.key
  pal.title:SetText(part.label)
  pal:ClearAllPoints()
  pal:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  pal:Show()
end

-- flash a part's pieces while the mouse is over it, so you see what you're about to recolor
local function Flash(part, on)
  for _, t in ipairs(part.tex) do t:SetAlpha(on and 0.35 or 1) end
end
local function PartTip(owner, part)
  GameTooltip:SetOwner(owner, "ANCHOR_TOP")
  GameTooltip:SetText(part.label)
  GameTooltip:AddLine("Click to recolor", 1, 1, 1)
  GameTooltip:Show()
end

local partsHead = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
partsHead:SetText("PARTS  |cffaaaaaaclick one to recolor (here or on the preview)|r")
local swatches, hits = {}, {}
local function Swatch(i)
  local b = swatches[i]
  if b then return b end
  b = CreateFrame("Button", nil, win)
  b:SetHeight(18)
  b.sw = b:CreateTexture(nil, "ARTWORK")
  b.sw:SetSize(12, 12)
  b.sw:SetPoint("LEFT", 2, 0)
  b.edge = b:CreateTexture(nil, "BORDER")
  b.edge:SetPoint("TOPLEFT", b.sw, -1, 1)
  b.edge:SetPoint("BOTTOMRIGHT", b.sw, 1, -1)
  b.edge:SetColorTexture(0.6, 0.6, 0.6, 1)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b.sw, "RIGHT", 4, 0)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.1)
  b:SetScript("OnClick", function(self) OpenPalette(self.part, self) end)
  b:SetScript("OnEnter", function(self) Flash(self.part, true); PartTip(self, self.part) end)
  b:SetScript("OnLeave", function(self) Flash(self.part, false); GameTooltip:Hide() end)
  swatches[i] = b
  return b
end
local reset = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
reset:SetSize(56, 18)
reset:SetText("Reset")
reset:SetNormalFontObject("GameFontNormalSmall")
reset:SetScript("OnClick", function()
  pal:Hide()
  if PTM_DB.styleColors then PTM_DB.styleColors[ns.TargetStyle().key] = nil end
  ns.ApplyLayout()
  Update()
end)

-- click targets over the preview: one per part, over its pieces (smaller parts on top)
local function PlaceHits()
  for _, h in ipairs(hits) do h:Hide() end
  local parts = preview.ring and preview.ring.parts or {}
  local wl, wt = win:GetLeft(), win:GetTop()
  if not wl then return end
  local order = {}
  for _, part in ipairs(parts) do
    local l, r, t, b
    for _, tx in ipairs(part.tex) do
      local tl, tr, tt, tb = tx:GetLeft(), tx:GetRight(), tx:GetTop(), tx:GetBottom()
      if tl and tr and tt and tb then
        l, r = math.min(l or tl, tl), math.max(r or tr, tr)
        t, b = math.max(t or tt, tt), math.min(b or tb, tb)
      end
    end
    if l then order[#order + 1] = { part = part, l = l, r = r, t = t, b = b, area = (r - l) * (t - b) } end
  end
  table.sort(order, function(a, b2) return a.area > b2.area end)
  for i, o in ipairs(order) do
    local h = hits[i]
    if not h then
      h = CreateFrame("Button", nil, win)
      h:SetScript("OnClick", function(self) OpenPalette(self.part, self) end)
      h:SetScript("OnEnter", function(self) Flash(self.part, true); PartTip(self, self.part) end)
      h:SetScript("OnLeave", function(self) Flash(self.part, false); GameTooltip:Hide() end)
      hits[i] = h
    end
    h.part = o.part
    h:SetFrameLevel(prevSlot:GetFrameLevel() + 20 + i) -- bigger first, smaller on top
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", win, "TOPLEFT", o.l - wl, o.t - wt)
    h:SetSize(math.max(4, o.r - o.l), math.max(4, o.t - o.b))
    h:Show()
  end
end

local function DrawParts()
  local parts = preview.ring and preview.ring.parts or {}
  local over = Colors() or {}
  local y = -118 - ns.CellH() - 12
  partsHead:ClearAllPoints()
  partsHead:SetPoint("TOPLEFT", win, "TOPLEFT", 14, y)
  local x, row = 14, 0
  for i, part in ipairs(parts) do
    local b = Swatch(i)
    b.part = part
    b.text:SetText(part.label .. (over[part.key] and "" or " |cff888888(default)|r"))
    b:SetWidth(b.text:GetStringWidth() + 22)
    if x + b:GetWidth() > W - 14 then x, row = 14, row + 1 end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", win, "TOPLEFT", x, y - 16 - row * 18)
    x = x + b:GetWidth() + 6
    -- the color it's drawn with (color textures read back as white, so the kit remembers it)
    local c = over[part.key] or (part.tex[1] and part.tex[1].ptmColor) or { 1, 1, 1 }
    b.sw:SetColorTexture(c[1], c[2], c[3], 1)
    b:Show()
  end
  for i = #parts + 1, #swatches do swatches[i]:Hide() end
  reset:ClearAllPoints()
  reset:SetPoint("TOPRIGHT", win, "TOPRIGHT", -14, y + 2)
  reset:SetShown(next(over) ~= nil)
  partsHead:SetShown(#parts > 0)
  win:SetHeight(math.max(H, -(y - 16 - row * 18 - 18) + 30))
  C_Timer.After(0, PlaceHits) -- positions are known after this frame's layout
end

local buttons = {}
function Update()
  local st = ns.TargetStyle()
  pick:SetText(st.name .. "  |cffaaaaaa(" .. #ns.TARGET_STYLES .. " styles)|r")
  desc:SetText(st.desc or "")
  for _, b in ipairs(buttons) do b.check:SetShown(b.key == st.key) end
  DrawPreview()
  DrawParts()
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
      pal:Hide()
      ns.ApplyLayout() -- redraws every row's marker; no aura rebuild needed
      Update()
    end)
  end
  list:SetHeight(#ns.TARGET_STYLES * 18 + 4)
end
pick:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
win:SetScript("OnShow", function() Build(); Update() end)
win:SetScript("OnHide", function() list:Hide(); pal:Hide() end)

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
