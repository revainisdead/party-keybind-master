-- Party Target Master: settings app / Lab: a small window for new settings while they're tried out.
-- Opened by the "Lab" button left of Debug in the settings window's title bar. Settings land here first so the
-- main window stays as it is; once one has proven itself it moves into the main window (or is dropped).
local _, ns = ...

local W, H = 320, 160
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

-- TARGET PARTY / TARGET MEMBER: one gets the POINTER (the Designer's style, color and motion), the other
-- the gold BOX. The two rows are opposite, so each column is one choice: pick a tile and its whole column lights.
--   column 1: party POINTER, member BOX   ("redesign", docs/PLAN-redesign.md)
--   column 2: party BOX,     member POINTER ("current", the default)
local head = lab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
head:SetPoint("TOPLEFT", 14, -54)
head:SetText("WHO GETS THE POINTER")
local ROWS = {
  { label = "Target party", cols = { "POINTER", "BOX" }, help = { "The group you're on (RAID mode).",
    "POINTER: the Designer's pointer under the group, pointing up at it (style, color and motion from the Designer).",
    "BOX: a gold box around the group (or a small arrow: POINTER STYLE in the main window)." } },
  { label = "Target member", cols = { "BOX", "POINTER" }, help = { "Your target's row.",
    "BOX: a gold box on the row's edge. Threat then shows only on the left strip.",
    "POINTER: the Designer's pointer beside the row (TARGET ARROW picks the side)." } },
}
local COL_KEY = { "redesign", "current" }
local tiles = {}
local LABEL_W, TW, GAP = 96, 74, 6
for r, rw in ipairs(ROWS) do
  local y = -74 - (r - 1) * 30
  local fs = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 14, y - 7)
  fs:SetText(rw.label .. ":")
  for c, word in ipairs(rw.cols) do
    local b = CreateFrame("Button", nil, lab)
    b:SetSize(TW, 24)
    b:SetPoint("TOPLEFT", 14 + LABEL_W + (c - 1) * (TW + GAP), y)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0.12, 0.12, 0.12, 1)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", 0, 1)
    b.text:SetText(word)
    b.edge = b:CreateTexture(nil, "OVERLAY")
    b.edge:SetPoint("BOTTOMLEFT", 0, 0)
    b.edge:SetPoint("BOTTOMRIGHT", 0, 0)
    b.edge:SetHeight(2)
    b.edge:SetColorTexture(0.3, 1, 0.3, 1)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    b:SetScript("OnEnter", function(self)
      local other = ROWS[3 - r]
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(rw.label .. ": " .. word)
      GameTooltip:AddLine(other.label .. " then gets the " .. other.cols[c] .. ".", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function()
      if not PTM_DB then return end
      PTM_DB.look = COL_KEY[c] ~= "current" and COL_KEY[c] or nil
      ns.Changed()
      lab.Update()
    end)
    b.col = c
    tiles[#tiles + 1] = b
  end
  -- "?": what each choice does on this row
  local q = CreateFrame("Button", nil, lab)
  q:SetSize(18, 18)
  q:SetPoint("TOPLEFT", 14 + LABEL_W + 2 * (TW + GAP), y - 3)
  local qt = q:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  qt:SetPoint("CENTER")
  qt:SetText("?")
  local qbg = q:CreateTexture(nil, "BACKGROUND")
  qbg:SetAllPoints()
  qbg:SetColorTexture(0.4, 0.85, 1, 0.25)
  q:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(rw.label)
    for _, l in ipairs(rw.help) do GameTooltip:AddLine(l, 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  q:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local note = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 14, 12)
note:SetText("Tip: turn on TEST RAID to see it right away.")

function lab.Update()
  local col = ns.Redesign() and 1 or 2
  for _, b in ipairs(tiles) do
    local on = b.col == col
    b.edge:SetShown(on)
    b.bg:SetColorTexture(on and 0.2 or 0.12, on and 0.22 or 0.12, on and 0.2 or 0.12, 1)
  end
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
