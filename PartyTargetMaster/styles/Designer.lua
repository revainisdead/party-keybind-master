-- Party Target Master: styles app / Designer window (part of the addon; files share the "ns" table)
-- A small window for how things look. First piece: the target marker style (styles/*.lua),
-- picked from a list, with a live preview group. See docs/plans/designer.md for where this goes.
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

-- Preview: a sample group of 5, marked the way your settings mark things (styles/Preview.lua)
local PREV_TOP = 112 -- where the preview area starts (from the window top)
local preview = ns.styles.NewPreview(win, W - 28)
preview.frame:SetPoint("TOPLEFT", 14, -PREV_TOP)
local function DrawPreview()
  win:SetHeight(PREV_TOP + preview.Draw() + 226) -- + HEAL FORECAST, MACRO ICONS and the note below them
end

local note = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Other colors: click them in the COLOR KEY.")

-- HEAL FORECAST: a style for each part of the healing after the health (ns.styles.heals)
local healHead = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
healHead:SetPoint("BOTTOMLEFT", 14, 206)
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
HealLine("hot", "Your HoTs", 178)
HealLine("cast", "Heals being cast", 154)
local function UpdateHeals()
  for _, b in ipairs(healTiles) do
    local c = b.part == "hot" and ns.COLOR_SLOTS.hotForecast or ns.FORECAST_COLOR
    ns.styles.PaintHeal(b.swatch, b.part, c, b.st) -- each tile: a picture of its own style
    b.edge:SetShown(ns.styles.Heal(b.part).key == b.key)
  end
end

-- MACRO ICONS: an icon set for the target macros (ns.styles.iconSets). Each tile shows its three icons:
-- party 1, party 2-5, pets. Picking one re-icons the macros the addon made (yours keep their own icons).
local iconHead = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
iconHead:SetPoint("BOTTOMLEFT", 14, 126)
iconHead:SetText("MACRO ICONS")
local iconSub = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
iconSub:SetPoint("LEFT", iconHead, "RIGHT", 8, 0)
iconSub:SetText("party 1 / 2-5 / pets")
local iconTiles = {}
do
  local n = #ns.styles.iconSets
  local gap = 4
  local w = math.floor((W - 28 - gap * (n - 1)) / n)
  for i, set in ipairs(ns.styles.iconSets) do
    local b = CreateFrame("Button", nil, win)
    b:SetSize(w, 36)
    b:SetPoint("BOTTOMLEFT", 14 + (i - 1) * (w + gap), 84)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0.12, 0.12, 0.12, 1)
    for k, part in ipairs({ "first", "rest", "pets" }) do
      local ic = b:CreateTexture(nil, "ARTWORK")
      ic:SetSize(16, 16)
      ic:SetPoint("TOP", (k - 2) * 18, -4)
      ic:SetTexture(ns.styles.IconTexture(set[part]))
      ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    local name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("BOTTOM", 0, 3)
    name:SetText(set.name)
    b.edge = b:CreateTexture(nil, "OVERLAY")
    b.edge:SetPoint("BOTTOMLEFT"); b.edge:SetPoint("BOTTOMRIGHT")
    b.edge:SetHeight(2)
    b.edge:SetColorTexture(0.3, 1, 0.3, 1)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(set.name)
      GameTooltip:AddLine(set.desc or "", 1, 1, 1, true)
      GameTooltip:AddLine("Re-icons the macros the addon made (PTM 1 - PTM 10); your own keep theirs.", 0.7, 0.7, 0.7, true)
      if not self:IsEnabled() then GameTooltip:AddLine("Not in combat: macros can't change until it ends.", 1, 0.5, 0.5, true) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function()
      if not PTM_DB then return end
      if InCombatLockdown() then return print("PTM: leave combat first.") end
      PTM_DB.iconSet = set.key
      ns.settings.RefreshMacroIcons()
      win.Update()
      if ns.UpdateUI then ns.UpdateUI() end -- the target macro squares show the new icons
    end)
    b:SetMotionScriptsWhileDisabled(true) -- grayed in combat: the tooltip still says why
    b.key = set.key
    iconTiles[i] = b
  end
end
win.iconTiles = iconTiles
-- Your target macros 1-5 with the picked set's icons, like on an action bar. Same as the squares in the target
-- macros window: drag one to your bar, right-click deletes it (dimmed = off), click an off one to make it.
local macroRow = {}
do
  local size, gap = 26, 6
  local label = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  label:SetPoint("BOTTOMLEFT", 14, 53)
  label:SetText("Your macros:")
  for i = 1, 5 do
    local b = CreateFrame("Button", nil, win)
    b:SetSize(size, size)
    b:SetPoint("BOTTOMLEFT", 96 + (i - 1) * (size + gap), 46)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.num = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.num:SetPoint("BOTTOMRIGHT", -1, 1)
    b.num:SetText(i)
    b.key = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") -- Lab: the key it's on, under the icon
    b.key:SetPoint("TOP", b, "BOTTOM", 0, -2)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.15)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function() ns.settings.MacroClick(i, "LeftButton", true) end)
    b:SetScript("OnClick", function(_, button) ns.settings.MacroClick(i, button) end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText("PTM " .. i .. ": targets member " .. i .. " of the selected group")
      if self:IsEnabled() then
        GameTooltip:AddLine("Drag it to your action bar. Right-click deletes it.\nDimmed: click to make it.", 1, 1, 1, true)
      else GameTooltip:AddLine("Not in combat: macros can't change until it ends.", 1, 0.5, 0.5, true) end
      if ns.core.MacroKeys() then GameTooltip:AddLine(ns.settings.MacroKeyTip(i), 0.6, 0.9, 1, true) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetMotionScriptsWhileDisabled(true)
    macroRow[i] = b
  end
end
win.macroRow = macroRow

local buttons = {}
-- fight: true / false when combat starts / ends (the events come before the game's lockdown and our own combat
-- flag change); nil: ask the game
local function Update(fight)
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
  local set = ns.styles.Icons()
  if fight == nil then fight = ns.S.inCombat or InCombatLockdown() end -- macros can't change in combat: the sets and the row gray out
  for _, b in ipairs(iconTiles) do
    b.edge:SetShown(b.key == set.key)
    b:SetEnabled(not fight); b:SetAlpha(fight and 0.45 or 1)
  end
  for i, b in ipairs(macroRow) do
    local on = ns.settings.HaveMacro(i)
    b.icon:SetTexture(ns.styles.IconTexture(ns.styles.MacroIcon(i)))
    b.icon:SetDesaturated(not on)
    b:SetEnabled(not fight); b:SetAlpha((on and 1 or 0.4) * (fight and 0.6 or 1))
    b.key:SetText(ns.settings.MacroKeyText(i))
  end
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
do -- combat starts / ends: the macro parts gray out / come back
  local watch = CreateFrame("Frame")
  watch:RegisterEvent("PLAYER_REGEN_DISABLED")
  watch:RegisterEvent("PLAYER_REGEN_ENABLED")
  watch:SetScript("OnEvent", function(_, event) if win:IsShown() then Update(event == "PLAYER_REGEN_DISABLED") end end)
end
win:SetScript("OnHide", function() list:Hide(); ns.PickColor() end) -- the color picker never outlives its window

-- Opened from the DESIGNER section in the settings window; the tile there lights while this is open
win:HookScript("OnShow", function() if ns.UpdateUI then ns.UpdateUI() end end)
win:HookScript("OnHide", function() if ns.UpdateUI then ns.UpdateUI() end end)

ns.styles.window = win
