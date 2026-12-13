-- Party Target Master: Designer (part of the addon; files share the "ns" table)
-- A small window for how things look. First piece: the target marker style (Styles/*.lua),
-- picked from a list, with a live preview row. See docs/PLAN-designer.md for where this goes.
local _, ns = ...

-- "(glow)" twins: every style that sits beside the row gets a copy with a soft glow behind it,
-- listed right under the original (Arrow, Arrow (glow), Chevrons, Chevrons (glow)...).
-- The glow: a few faint ovals in the target color, stacked and growing, added on top of the colors behind.
do
  local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask" -- a white disc (used as a picture, not a mask)
  local function Glow(d, w, h)
    local c = d.color
    for i = 4, 1, -1 do
      local t = d:At("CENTER", 0, 0, w + i * 6, h + i * 4, { c[1], c[2], c[3], 0.09 }, "BACKGROUND")
      if pcall(t.SetTexture, t, ROUND) then t:SetVertexColor(c[1], c[2], c[3], 0.09) end
      pcall(t.SetBlendMode, t, "ADD")
    end
  end
  local list, byKey, originals = {}, {}, {}
  for i, st in ipairs(ns.TARGET_STYLES) do byKey[st.key] = true; originals[i] = st end
  for _, st in ipairs(originals) do -- a copy: registering twins below appends to TARGET_STYLES
    list[#list + 1] = st
    local key = st.key .. "_glow"
    if st.place ~= "around" and not st.glowOf and not byKey[key] then
      local base = st
      local twin = { key = key, glowOf = base.key, name = base.name .. " (glow)",
        desc = (base.desc or "") .. " With a soft glow behind it.",
        place = base.place, pad = base.pad, pulse = base.pulse, nudge = base.nudge,
        build = function(d)
          local w, h
          local size = d.Size
          function d.Size(_, sw, sh) w, h = sw, sh; size(_, sw, sh) end
          base.build(d)
          if w and h then Glow(d, w, h) end
        end }
      ns.RegisterTargetStyle(twin) -- adds it to the end and to the key lookup...
      list[#list + 1] = twin -- ...and here it goes right under its original
    end
  end
  for i = #ns.TARGET_STYLES, 1, -1 do ns.TARGET_STYLES[i] = nil end
  for i, st in ipairs(list) do ns.TARGET_STYLES[i] = st end
end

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
      if ns.UpdateUI then ns.UpdateUI() end -- the DESIGNER tile names the style
    end)
  end
  list:SetHeight(#ns.TARGET_STYLES * 18 + 4)
end
pick:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
win:SetScript("OnShow", function() Build(); Update() end)
win:SetScript("OnHide", function() list:Hide() end)

-- Opened from the DESIGNER section in the settings window; the tile there lights while this is open
win:HookScript("OnShow", function() if ns.UpdateUI then ns.UpdateUI() end end)
win:HookScript("OnHide", function() if ns.UpdateUI then ns.UpdateUI() end end)

ns.designer = win
