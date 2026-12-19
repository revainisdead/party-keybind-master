-- Party Target Master: settings app / Settings (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local Report, GAME, GAME_BUILD, GAME_TESTED, GameLabel, WIDTHS = ns.Report, ns.GAME, ns.GAME_BUILD, ns.GAME_TESTED, ns.GameLabel, ns.WIDTHS
local Extra, box, bg, DISPEL, DISPEL_ORDER, CLASS_DISPELS = ns.Extra, ns.box, ns.bg, ns.DISPEL, ns.DISPEL_ORDER, ns.CLASS_DISPELS
local THREAT, TimerStyle, ShowBox, RaidOn = ns.THREAT, ns.TimerStyle, ns.ShowBox, ns.RaidOn
local Part, DispelOn, CcOn, HotsMode, MatchingPreset = ns.Part, ns.DispelOn, ns.CcOn, ns.HotsMode, ns.MatchingPreset
local DETAIL_PRESETS = ns.DETAIL_PRESETS
local ShowRows, PointerStyle, ApplyLayout, raid, Refresh = ns.ShowRows, ns.PointerStyle, ns.ApplyLayout, ns.raid, ns.Refresh
local CcTimerStyle = ns.CcTimerStyle

-- ==================== Settings window (/ptm) ====================
-- Rule: a few clear choices, each one visibly changes the screen right away.
-- Every section has its own color and every choice is a little picture of what it does.
-- See docs/DESIGN.md before adding anything here.

local COLORS = {
  show    = { 0.30, 0.65, 1.00 }, -- blue
  detail  = { 0.35, 0.90, 0.45 }, -- green
  pointer = { 1.00, 0.75, 0.20 }, -- amber
  keys    = { 0.75, 0.50, 1.00 }, -- purple
  intro   = { 1.00, 0.82, 0.00 }, -- gold: how it works + target macros
  box     = { 0.25, 0.85, 0.80 }, -- teal
  dispel  = { 1.00, 0.40, 0.80 }, -- pink
  timing  = { 0.85, 0.85, 0.90 }, -- silver: timer style
  raid    = { 1.00, 0.55, 0.30 }, -- orange
  test    = { 1.00, 0.25, 0.25 }, -- red
  target  = { 0.20, 1.00, 0.30 }, -- green: the target arrow's own color
  blizz   = { 0.55, 0.75, 1.00 }, -- light blue: the game's own frames
  designer = { 1.00, 0.55, 0.85 }, -- pink-violet: looks
}
ns.settings = ns.settings or {}
local UI_W = 300
local ui = CreateFrame("Frame", "PTMWindow", UIParent, "BasicFrameTemplateWithInset")
ui:SetSize(UI_W * 2 - 12, 400) -- two columns, each UI_W wide (sections keep their size)
ui:SetPoint("CENTER")
ui:SetFrameStrata("DIALOG")
ui:SetMovable(true)
ui:SetClampedToScreen(true)
ui:EnableMouse(true)
ui:RegisterForDrag("LeftButton")
ui:SetScript("OnDragStart", function(self) self:StartMoving() end)
ui:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
ui:Hide()
tinsert(UISpecialFrames, "PTMWindow") -- Esc closes it
local title = ui:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
title:SetPoint("TOP", 0, -6)
title:SetText("Party Target Master")
-- Client badge, top-left of the title bar: green = tested here, amber = untested
local gameBadge = CreateFrame("Frame", nil, ui)
gameBadge:SetPoint("TOPLEFT", 6, -3)
gameBadge:SetSize(10, 16)
gameBadge.bg = gameBadge:CreateTexture(nil, "ARTWORK")
gameBadge.bg:SetAllPoints()
gameBadge.text = gameBadge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
gameBadge.text:SetPoint("CENTER")
gameBadge.text:SetText(GAME == "Forever" and "FOREVER" or GAME:upper())
local gc = GAME_TESTED and { 0.2, 0.75, 0.3 } or { 0.95, 0.65, 0.15 }
gameBadge.bg:SetColorTexture(gc[1] * 0.35, gc[2] * 0.35, gc[3] * 0.35, 0.95)
gameBadge.text:SetTextColor(gc[1], gc[2], gc[3])
gameBadge:SetWidth(math.min(gameBadge.text:GetStringWidth() + 10, 80))
gameBadge:EnableMouse(true)
gameBadge:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:AddLine("Game client: " .. GameLabel())
  GameTooltip:AddLine("Interface " .. GAME_BUILD, 0.7, 0.7, 0.7)
  if GAME_TESTED then
    GameTooltip:AddLine("Tested on this client.", 0.6, 1, 0.6, true)
  else
    GameTooltip:AddLine("Not tested on this client yet: please report anything odd (/ptm probe all).", 1, 0.8, 0.4, true)
  end
  GameTooltip:Show()
end)
gameBadge:SetScript("OnLeave", function() GameTooltip:Hide() end)
-- Build stamp: a dev deploy writes "dev <commit> <time>" here, so you can tell if /reload is needed
local BUILD = "@dev-build@" -- scripts/deploy-local.sh replaces this in the deployed copy
local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local version = BUILD:find("^@") and (getMeta and getMeta("PartyTargetMaster", "Version") or "?") or BUILD
local stamp = ui:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
stamp:SetPoint("BOTTOMRIGHT", -10, 6)
stamp:SetText(version)
local credit = ui:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
credit:SetPoint("BOTTOMLEFT", 10, 6) -- bottom-left; the version stamp is bottom-right
credit:SetText("made by Zrash Forever")
ns.StampText = function()
  stamp:SetText(version .. "  |  icons: " .. (S.USE_CONTAINERS and "|cff55ff55game|r" or "|cffff5555addon|r"))
end

-- Tiny drawing kit for the tile pictures --------------------------
local DARK = { 0.12, 0.12, 0.12 }
local CLASSY = { { 1, 0.49, 0.04 }, { 0.78, 0.61, 0.43 }, { 1, 0.96, 0.41 }, { 0.41, 0.8, 0.94 }, { 0.9, 0.9, 0.9 } }
local function Rect(f, x, y, w, h, c, a)
  local t = f:CreateTexture(nil, "ARTWORK")
  t:SetPoint("TOPLEFT", x, -y)
  t:SetSize(w, h)
  t:SetColorTexture(c[1], c[2], c[3], a or 1)
  return t
end
local function Outline(f, x, y, w, h, c)
  Rect(f, x, y, w, 2, c); Rect(f, x, y + h - 2, w, 2, c)
  Rect(f, x, y, 2, h, c); Rect(f, x + w - 2, y, 2, h, c)
end
local function MiniBox(f, x, w) -- our small group window
  Rect(f, x, 0, w, 32, { 0, 0, 0 }, 0.85)
  for i = 1, 5 do Rect(f, x + 2, 2 + (i - 1) * 6, (w - 4) * (1 - (i % 3) * 0.2), 4, CLASSY[i]) end
end
local function RaidGrid(f, x, cols, style, alpha) -- someone's raid frames, group 2 highlighted
  for r = 1, 3 do
    for c = 1, cols do Rect(f, x + (c - 1) * 9, 3 + (r - 1) * 9, 8, 8, CLASSY[(c + r) % 5 + 1], alpha or 0.6) end
  end
  if style == "arrow" then
    local a = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    a:SetPoint("LEFT", f, "TOPLEFT", x + cols * 9 + 1, -16)
    a:SetText("<")
    a:SetTextColor(1, 0.82, 0)
  else
    Outline(f, x - 2, 10, cols * 9 + 3, 12, { 1, 0.82, 0 }) -- gold: the selected group
  end
end
local function Row(f, extras, icons) -- one row of the box, zoomed in
  local bx = 4
  if extras then
    Rect(f, 4, 10, 3, 14, { 1, 0, 0 })     -- threat strip
    bx = 10
  end
  local ex = extras and 58 or 66 -- bar's right end; the dispel square sits after it
  Rect(f, bx, 10, ex - bx, 14, DARK)
  Rect(f, bx, 10, (ex - bx) * 0.7, 14, { 0.85, 0.6, 0.35 })
  if extras then Rect(f, 60, 14, 6, 6, DISPEL.Magic) end -- dispel square
  for k = 1, icons do
    Rect(f, ex - 2 - k * 10, 12, 9, 10, k <= 2 and { 0.3, 0.95, 0.4 } or { 1, 0.9, 0.5 })
  end
end
local function TargetArt(f, right) -- a little group, the green arrow on one side pointing at the middle row
  local x0 = right and 6 or 24
  for r = 1, 3 do Rect(f, x0, 2 + (r - 1) * 11, 34, 9, CLASSY[r + 1], 0.8) end
  for i = 0, 9 do -- 1px columns, tallest at the base, tip touching the row
    local h = math.max(1, math.floor(10 * (i + 1) / 10 + 0.5))
    Rect(f, right and (x0 + 36 + i) or (x0 - 2 - i - 1), 17 - math.floor(h / 2), 1, h, { 0.2, 1, 0.3 })
  end
end
local function BlizzArt(f, party, raids) -- the game's frames: party portraits left, raid grid right; red X = hidden
  for i = 0, 3 do Rect(f, 4, 1 + i * 8, 6, 6, { 0.85, 0.75, 0.4 }, 0.8); Rect(f, 11, 2 + i * 8, 14, 4, { 0.2, 0.8, 0.2 }, 0.8) end
  for r = 0, 3 do for c = 0, 2 do Rect(f, 34 + c * 9, 1 + r * 8, 8, 6, { 0.2, 0.75, 0.2 }, 0.7) end end
  local function X(x0)
    for i = 0, 15 do Rect(f, x0 + i, 8 + i, 2, 2, { 1, 0.2, 0.2 }); Rect(f, x0 + 15 - i, 8 + i, 2, 2, { 1, 0.2, 0.2 }) end
  end
  if party then X(7) end
  if raids then X(39) end
end
local ART = {
  box     = function(f) MiniBox(f, 19, 30) end,
  pointer = function(f) RaidGrid(f, 13, 5, "box") end,
  both    = function(f) MiniBox(f, 0, 22); RaidGrid(f, 30, 4, "box") end,
  clean   = function(f) Row(f, false, 0) end,
  healer  = function(f) Row(f, true, 2) end,
  full    = function(f) Row(f, true, 4) end,
  outline = function(f) RaidGrid(f, 13, 5, "box") end,
  arrow   = function(f) RaidGrid(f, 10, 5, "arrow") end,
  blizzKeep  = function(f) BlizzArt(f, false, false) end, -- BLIZZARD FRAMES
  blizzParty = function(f) BlizzArt(f, true, false) end,
  blizzBoth  = function(f) BlizzArt(f, true, true) end,
  sideLeft  = function(f) TargetArt(f, false) end, -- TARGET ARROW
  sideRight = function(f) TargetArt(f, true) end,
  raid    = function(f) RaidGrid(f, 7, 6, "box", 1) end, -- our own frames: full color, no dark backing (it muddied them)
  vertical = function(f) -- group stacks under each other
    for gi = 1, 2 do for r = 1, 5 do Rect(f, 22, 1 + (gi - 1) * 17 + (r - 1) * 3, 22, 2, CLASSY[(gi + r) % 5 + 1], 0.9) end end
    Outline(f, 20, 0, 26, 16, { 1, 0.82, 0 })
  end,
  horizontal = function(f) -- group stacks side by side
    for c = 1, 3 do for r = 1, 5 do Rect(f, 6 + (c - 1) * 19, 2 + (r - 1) * 6, 17, 5, CLASSY[(c + r) % 5 + 1], 0.8) end end
    Outline(f, 4 + 19, 0, 21, 33, { 1, 0.82, 0 })
  end,
}

-- Tiles: picture + label, lit up in the section color when chosen --
local function Tile(parent, w, h, label, art, tip)
  local t = CreateFrame("Button", nil, parent)
  t:SetSize(w, h)
  t:SetMotionScriptsWhileDisabled(true) -- grayed out: the tooltip still explains it
  t.bg = t:CreateTexture(nil, "BACKGROUND")
  t.bg:SetAllPoints()
  t.edges = {}
  local function E(p1, p2, ew, eh)
    local e = t:CreateTexture(nil, "BORDER")
    -- 1px lines: don't let pixel snapping round them away at odd UI scales (edges went missing)
    e:SetSnapToPixelGrid(false)
    e:SetTexelSnappingBias(0)
    e:SetPoint(p1); e:SetPoint(p2)
    if ew then e:SetWidth(ew) else e:SetHeight(eh) end
    t.edges[#t.edges + 1] = e
  end
  E("TOPLEFT", "TOPRIGHT", nil, 1); E("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
  E("TOPLEFT", "BOTTOMLEFT", 1); E("TOPRIGHT", "BOTTOMRIGHT", 1)
  t.art = CreateFrame("Frame", nil, t)
  t.art:SetSize(68, 32)
  t.art:SetPoint("TOP", 0, -5)
  if art then ART[art](t.art) end
  t.label = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  if art then t.label:SetPoint("BOTTOM", 0, 6) else t.label:SetPoint("CENTER") end
  t.label:SetText(label)
  local hl = t:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  t:SetScript("OnEnter", function(self)
    local text = self.tipText or tip -- tipText: a tile whose meaning changes (TARGET ARROW > Side)
    if not text then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.label:GetText())
    GameTooltip:AddLine(text, 1, 1, 1, true)
    if self.why then GameTooltip:AddLine(self.why, 1, 0.67, 0.2, true) end -- why it's grayed out
    GameTooltip:Show()
  end)
  t:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return t
end
local function Paint(t, c, on)
  local k = 0.35
  if on then t.bg:SetColorTexture(c[1] * k, c[2] * k, c[3] * k, 0.95) else t.bg:SetColorTexture(0.06, 0.06, 0.06, 0.95) end
  for _, e in ipairs(t.edges) do e:SetColorTexture(c[1], c[2], c[3], on and 1 or 0.3) end
  t.art:SetAlpha(on and 1 or 0.4)
  local v = on and 1 or 0.6
  t.label:SetTextColor(v, v, v)
end
-- A setting that doesn't apply right now: stays in place, grayed out and unclickable; its tooltip says why
local function SetOn(t, on, why)
  t.why = not on and why or nil
  t:SetEnabled(on and true or false)
  t:SetAlpha(on and 1 or 0.45)
end
local NOT_IN_COMBAT = "Not in combat: the game locks the frames until it ends."

-- Sections stack top to bottom (in COLUMNS, like settings together). Every section is always there, so the
-- window keeps its size and place; one that does nothing in this WHAT YOU SEE mode grays out as a whole.
-- ns.settings.WhyOff(key): why that section is off now, and a short note for its heading (nil: it applies).
local NEEDS_ROWS = { detail = true, timing = true, dispel = true, box = true, designer = true, target = true, blizz = true }
function ns.settings.WhyOff(key)
  if key == "raid" and not RaidOn() then return "Only in RAID mode: that's where all the groups show.", "RAID mode only" end
  if NEEDS_ROWS[key] and not ShowRows() then
    return "Not in GRID2 mode: it shows nothing of this addon's own but the marker.", "not in GRID2 mode"
  end
  if key == "pointer" and PointerStyle() == "off" then
    return "Only for Grid2's frames: pick GRID2 or BOTH above. (This addon's own frames: TARGET ARROW.)", "GRID2 and BOTH only"
  end
end
-- FOLDING is switched off (Dec 13 2026: the window is clean enough without it). The code stays: set
-- FOLDABLE = true to bring back "click a heading to fold a section away" (+/- arrow, TEST never folds).
local FOLDABLE = false
local function Folded(key) return FOLDABLE and PTM_DB.collapsed and PTM_DB.collapsed[key] or false end
local UpdateUI -- defined below
local sections = {}
local function Section(key, heading, height)
  local o = CreateFrame("Frame", nil, ui) -- outer: heading + body
  o:SetSize(UI_W - 24, height)
  local c = COLORS[key]
  local hb = CreateFrame("Button", nil, o)
  hb:SetPoint("TOPLEFT")
  hb:SetPoint("TOPRIGHT")
  hb:SetHeight(16)
  local hl = hb:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(c[1], c[2], c[3], 0.12)
  local arrow = hb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  arrow:SetPoint("LEFT", 0, 0)
  arrow:SetTextColor(c[1], c[2], c[3])
  local h = hb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h:SetPoint("LEFT", FOLDABLE and 12 or 0, 0)
  arrow:SetShown(FOLDABLE)
  hl:SetShown(FOLDABLE)
  hb:EnableMouse(FOLDABLE)
  h:SetText(heading)
  h:SetTextColor(c[1], c[2], c[3])
  local line = o:CreateTexture(nil, "ARTWORK")
  line:SetPoint("TOPLEFT", 0, -15)
  line:SetPoint("TOPRIGHT", 0, -15)
  line:SetHeight(1)
  line:SetColorTexture(c[1], c[2], c[3], 0.4)
  local s = CreateFrame("Frame", nil, o) -- body: everything below the heading (callers build into this)
  s:SetAllPoints(o)
  s.color, s.key, s.outer, s.openH, s.arrow = c, key, o, height, arrow
  s.title = h
  s.hint = hb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  s.hint:SetPoint("RIGHT", 0, 0)
  hb:SetScript("OnClick", function()
    if key == "test" or not FOLDABLE then return end
    PTM_DB.collapsed[key] = not PTM_DB.collapsed[key] or nil
    UpdateUI()
  end)
  sections[#sections + 1] = s
  return s
end
-- A "?" in a section's heading: hover it for a few lines of help (title, then lines)
local function HelpMark(s, head, lines)
  local q = CreateFrame("Button", nil, s.outer)
  q:SetSize(16, 16)
  q:SetPoint("LEFT", s.title, "RIGHT", 6, 0) -- right after the heading
  q:SetFrameLevel(s.outer:GetFrameLevel() + 5)
  q.ring = q:CreateTexture(nil, "ARTWORK")
  q.ring:SetAllPoints()
  q.ring:SetColorTexture(s.color[1], s.color[2], s.color[3], 0.25)
  local t = q:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  t:SetPoint("CENTER", 0, 0)
  t:SetText("?")
  t:SetTextColor(1, 1, 1)
  q:SetScript("OnEnter", function(self)
    self.ring:SetAlpha(2)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(head)
    for _, l in ipairs(lines) do -- "text", { head = "gold heading" }, or { "left", "right" } (two columns)
      if type(l) == "string" then GameTooltip:AddLine(l, 1, 1, 1, true)
      elseif l.head then GameTooltip:AddLine(l.head, 1, 0.82, 0)
      else GameTooltip:AddDoubleLine(l[1], l[2], 1, 1, 1, 1, 0.82, 0) end
    end
    GameTooltip:Show()
  end)
  q:SetScript("OnLeave", function(self) self.ring:SetAlpha(1); GameTooltip:Hide() end)
  return q
end
local function Choices(s, list, setting) -- one row of picture tiles, pick one
  local n, gap = #list, 8
  local w = math.floor((UI_W - 24 - gap * (n - 1)) / n)
  s.tiles = {}
  for i, ch in ipairs(list) do
    local t = Tile(s, w, 60, ch.label, ch.art or ch.value, ch.tip)
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -22)
    t.value = ch.value
    t:SetScript("OnClick", function() PTM_DB[setting] = ch.value; ns.Changed() end)
    s.tiles[i] = t
  end
  s.setting = setting
end


-- Test: big and first. Fills the box with a fake raid so you can try keys and settings solo.
-- Stays on until you click it off or enter combat.
local testSec = Section("test", "TEST", 84)
testSec.outer:SetWidth(UI_W * 2 - 36) -- TEST spans the whole window, above both columns
local MOVE_W = 150 -- MOVE sits right of TEST: the two most used buttons, side by side
local testBtn = Tile(testSec, UI_W * 2 - 36 - MOVE_W - 8, 60, "", nil,
  "Sample raid groups so you can cycle groups, click rows and try every setting while solo. Turns off by itself when combat starts.")
testBtn:SetPoint("TOPLEFT", 0, -22)
testBtn.art:ClearAllPoints()
testBtn.art:SetPoint("LEFT", 10, 0)
MiniBox(testBtn.art, 0, 18); MiniBox(testBtn.art, 23, 18); MiniBox(testBtn.art, 46, 18)
testBtn.label:ClearAllPoints()
testBtn.label:SetPoint("TOPLEFT", testBtn.art, "TOPRIGHT", 14, -1)
testBtn.label:SetFontObject("GameFontNormalLarge")
testBtn.sub = testBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
testBtn.sub:SetPoint("TOPLEFT", testBtn.label, "BOTTOMLEFT", 0, -4)
testBtn:SetScript("OnClick", function()
  if InCombatLockdown() then return print("PTM: leave combat first.") end
  S.testing, S.picked, S.pickedG = not S.testing, nil, nil
  Refresh()
  UpdateUI()
end)

local show = Section("show", "WHAT YOU SEE", 84)
Choices(show, {
  { value = "raid", label = "RAID", tip = "This addon's raid frames: every group, no Grid2 needed. The selected group gets the pointer or a gold box." },
  { value = "box", label = "BOX", tip = "A small window with your selected group: names, health and anything that needs attention." },
  { value = "pointer", label = "GRID2", tip = "No extra window: a gold marker on your Grid2 frames shows the selected group." },
  { value = "both", label = "BOTH", tip = "The small window plus the Grid2 marker." },
}, "show")

-- Detail: presets on top set the switches below, where you can see them (like the dispels).
-- Flip a switch yourself and no preset lights up any more: the heading says "custom".
local detail = Section("detail", "PRESETS", 230)
detail.presets = {}
do
  local gap, n = 6, #DETAIL_PRESETS
  local w = math.floor((UI_W - 24 - gap * (n - 1)) / n)
  for i, p in ipairs(DETAIL_PRESETS) do
    local t = Tile(detail, w, 26, p.label, nil, p.tip .. " Sets the switches below; change any of them to make it your own.")
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -22)
    t:SetScript("OnClick", function()
      for k, v in pairs(p.parts) do PTM_DB.parts[k] = v end
      ns.Changed()
    end)
    t.preset = p
    detail.presets[i] = t
  end
  local caption = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("TOPLEFT", 0, -54)
  caption:SetText("or pick exactly what shows:")
  caption:SetTextColor(0.8, 0.8, 0.8)
end
-- The switches: half-height tiles, two per line, each with a little swatch of what it draws
local SWITCHES = {
  { key = "threat", label = "Threat strip", c = THREAT.orange, tip = "Thin strip on the left: their threat on the mob (yellow, orange, red)." },
  { key = "mana", label = "Healer mana", c = { 0.25, 0.55, 1 }, tip = "Thin blue mana strip on the bottom of healers' health bars." },
  { key = "cc", label = "Crowd control", c = { 1, 0.85, 0.3 }, tip = "Stun, fear, sheep...: the spell's icon as a strip under the name." },
  { key = "dispel", label = "Dispel dot", c = DISPEL.Magic, tip = "A colored dot when they have something you can dispel (pick which kinds below)." },
  { key = "forecast", label = "Heal forecast", c = { 0.55, 1, 0.8 }, tip = "After the health: heals being cast, then your HoTs still to tick. Reaching the end means they're safe." },
  { key = "hots", label = "HoTs", c = { 0.35, 0.9, 0.45 }, tip = "HoT and shield icons after the name. Whose and how many: OPTIONS below." },
  { key = "bigDef", label = "Big defensives first", c = { 1, 0.82, 0 }, tip = "Big defensives and tank cooldowns from anyone (BoP, Ice Block, Shield Wall...) take the first icon, gold-framed. Needs HoTs on." },
  { key = "hpText", label = "Health number", c = { 0.9, 0.9, 0.9 }, tip = "Health left, small at the bar's right end. % or number: OPTIONS below." },
  { key = "lowHp", label = "Low health glow", c = { 1, 0.15, 0.15 }, tip = "A pulsing red glow around anyone under 25% health." },
  -- the last line: Priority role (on in most presets) left, Pets (off) right; the spot right of Low health glow stays empty
  { key = "roles", label = "Priority role", c = { 0.75, 0.75, 0.8 }, slot = 11, tip = "Tanks and healers get their role icon before the name: the shield and the cross." },
  { key = "pets", label = "Pets", slot = 12, c = { 0.3, 0.8, 0.3 }, tip = "Pets under their group, in green. /click PTM6 to PTM10 target them, top to bottom." },
}
-- OPTIONS: the multi-choice settings (PRESETS holds only on/off switches). Click a tile to switch;
-- grayed out while the part it belongs to is off.
local TIMER_SWITCHES = {
  { key = "hotsFrom", label = "HoTs from", c = { 0.35, 0.9, 0.45 }, tip = "Whose HoTs and shields show: only yours, or all healers'. Click to switch." },
  { key = "maxHots", label = "Max HoTs", c = { 0.35, 0.9, 0.45 }, tip = "How many HoT icons at most: 1 to 5. Click to count up." },
  { key = "hotTimer", label = "HoT timers", c = { 1, 1, 1 }, tip = "Time left on HoT icons: a number, or the clock swipe. Click to switch. Grayed out while HoTs are off." },
  { key = "ccTimer", label = "CC timer", c = { 1, 1, 1 }, tip = "Time left on the crowd-control strip: the clock swipe, or a number. Click to switch. Grayed out while Crowd control is off." },
  { key = "hpStyle", label = "Health", c = { 0.9, 0.9, 0.9 }, tip = "Health as % or as a number (12.3k). Click to switch." },
}
local function BuildSwitches(sec, list, y0) -- half-height tiles, two per line
  local tiles = {}
  local gap = 6
  local w = math.floor((UI_W - 24 - gap) / 2)
  for i, sw in ipairs(list) do
    local t = Tile(sec, w, 22, sw.label, nil, sw.tip)
    local at = sw.slot or i -- slot: a fixed spot (left = odd), else in list order
    t:SetPoint("TOPLEFT", ((at - 1) % 2) * (w + gap), y0 - math.floor((at - 1) / 2) * 26)
    local mark = t:CreateTexture(nil, "ARTWORK")
    mark:SetSize(6, 10)
    mark:SetPoint("LEFT", 6, 0)
    mark:SetColorTexture(sw.c[1], sw.c[2], sw.c[3], 1)
    t.mark = mark
    t.label:ClearAllPoints()
    t.label:SetPoint("LEFT", 18, 0)
    t:SetScript("OnClick", function()
      if sw.key == "hotsFrom" then PTM_DB.parts.hotsFrom = HotsMode() == "all" and "mine" or "all"
      elseif sw.key == "maxHots" then PTM_DB.maxHots = ns.HotsMax() % ns.MAX_ICON + 1
      elseif sw.key == "hpStyle" then PTM_DB.hpStyle = ns.HpTextMode() == "num" and "pct" or "num"
      elseif sw.key == "hotTimer" then PTM_DB.timerStyle = TimerStyle() == "swipe" and "numbers" or "swipe"
      elseif sw.key == "ccTimer" then PTM_DB.ccTimer = CcTimerStyle() == "numbers" and "swipe" or "numbers"
      else PTM_DB.parts[sw.key] = not Part(sw.key) end
      ns.Changed()
    end)
    t.sw = sw
    tiles[i] = t
  end
  return tiles
end
detail.switches = BuildSwitches(detail, SWITCHES, -70)
local timing = Section("timing", "OPTIONS", 102)
timing.switches = BuildSwitches(timing, TIMER_SWITCHES, -22)
local function SwitchState(key) -- lit?, label
  if key == "hotsFrom" then return HotsMode() ~= "off", "HoTs from: " .. (Part("hotsFrom") == "all" and "all" or "mine") end
  if key == "maxHots" then return HotsMode() ~= "off", "Max HoTs: " .. ns.HotsMax() end
  if key == "hpStyle" then return Part("hpText") and true or false, "Health: " .. ((PTM_DB and PTM_DB.hpStyle == "num") and "number" or "%") end
  if key == "hotTimer" then return HotsMode() ~= "off", "HoT timers: " .. (TimerStyle() == "swipe" and "swipe" or "numbers") end
  if key == "ccTimer" then return CcOn(), "CC timer: " .. (CcTimerStyle() == "numbers" and "numbers" or "swipe") end
  return Part(key) and true or false, nil
end

-- Raid frames: how many groups side by side before the next row (RAID mode only).
-- One row of number tiles works like a slider: 1 = stacked, 8 = one long row. Group 1 top-right.
local raidSec = Section("raid", "GROUPS PER ROW", 72)
do
  local gap = 4
  local w = math.floor((UI_W - 24 - gap * 7) / 8)
  raidSec.tiles, raidSec.setting = {}, "raidPerRow"
  for n = 1, 8 do
    local tip = n == 1 and "One group per row: groups stacked top to bottom."
      or n == 8 and "All 8 groups side by side in one row."
      or (n .. " groups side by side, then the next row below.")
    local t = Tile(raidSec, w, 28, tostring(n), nil, tip .. " Groups in order, left to right; the last group in use sits in the top-right corner.")
    t:SetPoint("TOPLEFT", (n - 1) * (w + gap), -22)
    t.value = n
    t:SetScript("OnClick", function() PTM_DB.raidPerRow = n; ns.Changed() end)
    raidSec.tiles[n] = t
  end
  local cap = raidSec:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  cap:SetPoint("TOPLEFT", 0, -55)
  cap:SetText("1 = stacked, 8 = one long row. Too many to fit? They wrap.")
end

-- How the selected group is marked on Grid2's own frames (GRID2 and BOTH modes only; right under WHAT YOU SEE)
Choices(Section("pointer", "GRID2 MARKER", 84), {
  { value = "box", art = "outline", label = "BOX", tip = "Gold box around the selected group on your Grid2 frames." },
  { value = "arrow", label = "ARROW", tip = "Small gold arrow just right of the selected group on your Grid2 frames, pointing at it." },
}, "pointerMark")

-- Designer: opens the Designer window (looks: the target marker style). It also takes up the
-- slack at the bottom of its column (flex), so both columns end level with no gap.
local designerSec = Section("designer", "ARROW DESIGNER", 62)
designerSec.flex = true
local designerBtn = Tile(designerSec, UI_W - 24, 38, "", nil,
  "This is the pointer you have now. Click to change its look and color, and the heal forecast's. "
  .. "(In TEST RAID you can also click the pointer on the frames.)")
designerBtn:SetPoint("TOPLEFT", 0, -22)
designerBtn:SetPoint("BOTTOMRIGHT", 0, 0) -- grows with the section
designerBtn.label:ClearAllPoints()
designerBtn.label:SetPoint("TOP", 0, -6)
designerBtn.label:SetFontObject("GameFontNormal")
designerBtn.label:SetText("OPEN ARROW DESIGNER")
designerBtn.sub = designerBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
designerBtn.sub:SetPoint("TOP", designerBtn.label, "BOTTOM", 0, -3)
-- the tile shows the pointer you have now, under its two lines of text
local designerPic = ns.styles.NewPicture(designerBtn)
local function DrawDesignerTile()
  local room = designerSec.outer:GetHeight() - 22 - 38 - 20 -- under the heading and the text, 10 px around it
  designerPic.frame:SetShown(room >= 16)
  if room < 16 then return end
  designerPic.frame:SetSize(UI_W - 24 - 40, room)
  designerPic.frame:ClearAllPoints()
  designerPic.frame:SetPoint("BOTTOM", 0, 10)
  designerPic.Draw()
end
designerBtn:SetScript("OnClick", function() local w = ns.styles.window; if w then w:SetShown(not w:IsShown()) end end)

-- Target arrow, compact: who gets the pointer (the Designer's style) and who the gold box, and the pointer's
-- side on a row. Party and Member are opposite rows: each column is one choice (pointer and box never on both).
--   column 1: party POINTER, member BOX (default)   column 2: party BOX, member POINTER (PTM_DB.look = "current")
local targetSec = Section("target", "TARGET ARROW", 98)
do
  local LW, gap = 58, 6
  local tw = math.floor((UI_W - 24 - LW - gap) / 2)
  local function Label(text, r)
    local fs = targetSec:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", 0, -22 - (r - 1) * 25 - 5)
    fs:SetText(text)
  end
  local function Small(label, tip, r, c)
    local t = Tile(targetSec, tw, 21, label, nil, tip)
    t:SetPoint("TOPLEFT", LW + (c - 1) * (tw + gap), -22 - (r - 1) * 25)
    return t
  end
  Label("Party", 1); Label("Member", 2); Label("Side", 3)
  local LOOK = { "party", "current" }
  targetSec.look = {}
  local function Look(label, tip, r, c)
    local t = Small(label, tip, r, c)
    t.col = c
    t:SetScript("OnClick", function() PTM_DB.look = LOOK[c]; ns.Changed() end)
    targetSec.look[#targetSec.look + 1] = t
  end
  Look("POINTER", "The group you're on gets the Arrow Designer's pointer, above or below it (Side). RAID mode only. Your target then gets the gold box.", 1, 1)
  Look("BOX", "The group you're on gets a gold box. Your target then gets the pointer.", 1, 2)
  Look("BOX", "Your target gets a gold box on its row's edge. The group gets the pointer.", 2, 1)
  Look("POINTER", "Your target gets the Arrow Designer's pointer beside its row. The group gets the gold box.", 2, 2)
  -- Side: where the pointer sits. Member has it: LEFT / RIGHT of the row. Party has it: TOP / BOTTOM of the group.
  targetSec.side = {
    Small("LEFT", "The pointer sits left of your target's row, pointing right at it.", 3, 1),
    Small("RIGHT", "The pointer sits right of your target's row, pointing left at it.", 3, 2),
  }
  local SIDE = { { "left", "top" }, { "right", "bottom" } }
  for i, t in ipairs(targetSec.side) do
    t:SetScript("OnClick", function()
      if ns.Redesign() then PTM_DB.groupSide = SIDE[i][2] else PTM_DB.targetSide = SIDE[i][1] end
      ns.Changed()
    end)
  end
  HelpMark(targetSec, "Pointer or box", {
    "One of the two gets the pointer (the Arrow Designer's style and color), the other a gold box.",
    { head = "Party POINTER, Member BOX" }, "Pointer under the group you're on; gold box on your target's row.",
    { head = "Party BOX, Member POINTER" }, "Gold box around the group; pointer beside your target's row.",
    "Side: where the pointer sits. On your target: LEFT or RIGHT of the row. On the party: TOP or BOTTOM of the group.",
  })
end

-- Blizzard frames: the game's own party / raid frames, hidden while ours are on screen
local blizzSec = Section("blizz", "BLIZZARD FRAMES", 84)
Choices(blizzSec, {
  { value = "both", art = "blizzBoth", label = "HIDE ALL", tip = "Hide the game's party and raid frames (and its raid manager) while ours show." },
  { value = "party", art = "blizzParty", label = "RAID ONLY", tip = "Keep only the game's raid frames: its party frames are hidden." },
  { value = "keep", art = "blizzKeep", label = "KEEP", tip = "Keep the game's frames. Coming back to KEEP needs a /reload." },
}, "blizzHide")

-- Dispels: presets on top set the four kind toggles below, so you always see what a preset did.
-- Click a kind to flip it on its own; the preset that matches (if any) lights up.
-- With the Dispel dot off (e.g. TANK preset) it shows NONE, grayed out.
local dispelSec = Section("dispel", "DISPELS YOU CARE ABOUT", 136)
local myClassName, myClass = UnitClass("player")
local function Set(list) local t = {}; for _, k in ipairs(list) do t[k] = true end; return t end
local function ClassSet()
  local s = CLASS_DISPELS[myClass] or {}
  local t = {}
  for _, k in ipairs(DISPEL_ORDER) do if s[k] then t[k] = true end end
  return t
end
local PRESETS = {
  { label = "ALL", set = function() return Set(DISPEL_ORDER) end, tip = "Dot shows any Curse, Magic, Disease or Poison." },
  { label = (myClassName or "MY CLASS"):upper(), set = ClassSet, tip = "Only what your class can remove." },
  { label = "NONE", set = function() return {} end, tip = "No dispel dot at all." },
}
if not CLASS_DISPELS[myClass] then table.remove(PRESETS, 2) end -- class can't dispel: no class preset
local function Dots(f, set) -- little row of colored dots, one per kind in the set
  local n = 0
  for _, k in ipairs(DISPEL_ORDER) do if set[k] then n = n + 1 end end
  local x = 34 - (n * 12 - 4) / 2
  for _, k in ipairs(DISPEL_ORDER) do
    if set[k] then
      Rect(f, x, 6, 8, 8, DISPEL[k]); x = x + 12
    end
  end
  if n == 0 then Outline(f, 30, 6, 8, 8, { 0.4, 0.4, 0.4 }) end
end
local function SameSet(a, b)
  for _, k in ipairs(DISPEL_ORDER) do if (a[k] or false) ~= (b[k] or false) then return false end end
  return true
end
dispelSec.presets = {}
do
  local gap = 8
  local w = math.floor((UI_W - 24 - gap * (#PRESETS - 1)) / #PRESETS)
  for i, p in ipairs(PRESETS) do
    local t = Tile(dispelSec, w, 44, p.label, nil, p.tip)
    t.label:ClearAllPoints()
    t.label:SetPoint("BOTTOM", 0, 5)
    t.art:SetHeight(20)
    Dots(t.art, p.set())
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -22)
    t:SetScript("OnClick", function() ns.SetDispels(p.set()); ns.Changed() end)
    t.preset = p
    dispelSec.presets[i] = t
  end
  local caption = dispelSec:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("TOPLEFT", 0, -72)
  caption:SetText("or pick exactly which ones:")
  caption:SetTextColor(0.8, 0.8, 0.8)
  dispelSec.kinds = {}
  w = math.floor((UI_W - 24 - gap * 3) / 4)
  for i, k in ipairs(DISPEL_ORDER) do
    local t = Tile(dispelSec, w, 40, k:upper(), nil, "Show the dot for " .. k .. ". Click to flip.")
    t.label:ClearAllPoints()
    t.label:SetPoint("BOTTOM", 0, 5)
    t.art:SetHeight(18)
    Rect(t.art, 29, 6, 10, 10, DISPEL[k])
    t:SetPoint("TOPLEFT", (i - 1) * (w + gap), -90)
    t:SetScript("OnClick", function() PTM_DB.dispel[k] = not PTM_DB.dispel[k] or nil; ns.Changed() end)
    t.kind = k
    dispelSec.kinds[i] = t
  end
end

-- Keys: look like keycaps, click one then press the new key
local keys = Section("keys", "SWITCH GROUP KEYS", 62)
do -- "?" after the heading: ideas for binding the group keys and the target macros
  local lines = {
    { head = "1. Switch groups (the two keys below)" },
    "They start on ~ and Shift-~ (left of 1), so your usual targeting keys stay.",
    "Tab and Shift-Tab work well too (they then switch groups instead of targeting enemies).",
    "The check left of the keys turns them off; your own binds on them work again.",
    " ",
    { head = "2. Target the group's members (target macros)" },
    "Put each macro on your action bar and bind a key. It targets that member of the group you're on:",
    { "|cff999999Key|r", "|cff999999Macro            Targets|r" },
  }
  for i = 1, 5 do
    lines[#lines + 1] = { i .. "   or   Alt-" .. i, "/click PTM" .. i .. "     party " .. i }
  end
  lines[#lines + 1] = "1-5 if they're free; Alt-1 to Alt-5 if your spells are on 1-5."
  lines[#lines + 1] = "Use these, not the game's \"target party member\" keys: those only know your own party."
  lines[#lines + 1] = " "
  lines[#lines + 1] = { head = "Pets (turn on Pets in PRESETS first)" }
  lines[#lines + 1] = { "e.g. Shift-1 .. Shift-5", "/click PTM6 .. PTM10     pet 1 .. 5" }
  lines[#lines + 1] = "PTM6 is the first pet shown under the group, PTM7 the second, and so on."
  lines[#lines + 1] = " "
  lines[#lines + 1] = { head = "3. Or no keys at all" }
  lines[#lines + 1] = "Click a row, or use @mouseover macros or Clique on the rows."
  local q = HelpMark(keys, "Ideas for your keys", lines)
  keys.help = q
end
-- (shared state: ns.S)
-- On/off: a switch left of the keycaps with an "enabled" icon: a green check when on, a dim gray X when off
-- (the game's own ready-check icons). Off = the group keys do nothing (unbound).
local KEYS_SW = 22
local ICON_ON, ICON_OFF = "Interface\\RaidFrame\\ReadyCheck-Ready", "Interface\\RaidFrame\\ReadyCheck-NotReady"
local keysSw = CreateFrame("Button", nil, keys)
keysSw:SetSize(KEYS_SW, 26)
keysSw:SetPoint("TOPLEFT", 0, -36)
keysSw:SetMotionScriptsWhileDisabled(true)
do
  local swBg = keysSw:CreateTexture(nil, "BACKGROUND")
  swBg:SetAllPoints()
  swBg:SetColorTexture(0.06, 0.06, 0.06, 0.95)
  keysSw.edge = keysSw:CreateTexture(nil, "BORDER")
  keysSw.edge:SetPoint("TOPLEFT", -1, 1)
  keysSw.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  keysSw.edge:SetColorTexture(0.35, 0.35, 0.35, 1)
  swBg:SetDrawLayer("ARTWORK", -1)
  keysSw.light = keysSw:CreateTexture(nil, "ARTWORK")
  keysSw.light:SetSize(16, 16)
  keysSw.light:SetPoint("CENTER")
  local hl = keysSw:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.12)
  keysSw:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Group keys: " .. (ns.core.KeysOn() and "|cff33ff33ON|r" or "|cffff5555OFF|r"))
    GameTooltip:AddLine("Green check: the keys switch groups. Off: they do nothing for PTM, and your own binds on " ..
      "them work again. Click to flip (not in combat).", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  keysSw:SetScript("OnLeave", function() GameTooltip:Hide() end)
  keysSw:SetScript("OnClick", function(self)
    if InCombatLockdown() then return print("PTM: leave combat first.") end
    if S.waiting then ns.StopWaiting() end -- was waiting for a new key: not any more
    PTM_DB.keysOn = not ns.core.KeysOn()
    ns.Changed()
    if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
  end)
end
local keycaps = {}
for i, which in ipairs({ "up", "down" }) do
  local w = math.floor((UI_W - 24 - KEYS_SW - 6 - 8) / 2)
  local cap = Tile(keys, w, 26, "", nil,
    "Click, then press the key you want. Esc cancels. Can't be changed in combat.")
  cap:SetPoint("TOPLEFT", KEYS_SW + 6 + (i - 1) * (w + 8), -36)
  cap.label:SetFontObject("GameFontHighlight")
  local caption = keys:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("BOTTOM", cap, "TOP", 0, 3)
  caption:SetText(which == "up" and "Next group" or "Previous group")
  caption:SetTextColor(0.8, 0.8, 0.8)
  cap.which = which
  keycaps[which] = cap
end

-- A key as people call it: the game's name for the ~ key is "`", which is hard to see on a keycap
function ns.settings.KeyName(key) return (tostring(key):gsub("`", "~")) end

-- Target macros: one click creates "/click PTM1".."PTM5" macros, then drag them from here to your bar
-- Macro icons: from the icon set picked in the Designer (ns.styles.iconSets)
local function MacroIcon(i) return ns.styles.MacroIcon(i) end
local function IconTexture(i) return ns.styles.IconTexture(MacroIcon(i)) end
local function MacroName(i) return "PTM " .. i end -- 1-5 members, 6-10 pets
-- A macro for member i: ours ("PTM i"), or any macro of yours whose text has /click PTMi (your own
-- names and extra lines count, e.g. "/click PTM1" then "/cast Rejuvenation"). Returns its index or nil.
local function FindMacro(i)
  local own = GetMacroIndexByName(MacroName(i)) or 0
  if own > 0 then return own end
  local want = "/click%s+ptm" .. i .. "%f[^%w]"
  for idx = 1, 150 do
    local ok, name, _, body = pcall(GetMacroInfo, idx)
    if ok and name and type(body) == "string" and body:lower():find(want) then return idx end
  end
end
local function HaveMacro(i) return FindMacro(i) ~= nil end
-- The key binding name of the action bar button that shows `slot` (nil: none, e.g. the main bar's pages 2-6).
-- Form / stance bars (73-120) swap into the main bar, so they answer to its keys. Retail's extra bars: 145-180.
local BARS = { [25] = "MULTIACTIONBAR3BUTTON", [37] = "MULTIACTIONBAR4BUTTON", [49] = "MULTIACTIONBAR2BUTTON",
  [61] = "MULTIACTIONBAR1BUTTON", [145] = "MULTIACTIONBAR5BUTTON", [157] = "MULTIACTIONBAR6BUTTON", [169] = "MULTIACTIONBAR7BUTTON" }
function ns.settings.SlotBinding(slot)
  if slot >= 1 and slot <= 12 then return "ACTIONBUTTON" .. slot end
  if slot >= 73 and slot <= 120 then return "ACTIONBUTTON" .. ((slot - 73) % 12 + 1) end
  local first = slot - (slot - 1) % 12
  if BARS[first] then return BARS[first] .. (slot - first + 1) end
end
-- A key the way action bars print it: SHIFT-1 is S-1, mouse BUTTON4 is M4, NUMPAD2 is N2
function ns.settings.ShortKey(key)
  local k = ns.settings.KeyName(key):upper():gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-")
    :gsub("META%-", "M-"):gsub("NUMPAD", "N"):gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD"):gsub("BUTTON", "M")
  return k
end
-- What fires macro i: its key (short), false (on an action bar, but that button has no key) or nil (not on a bar).
-- Any of your macros with /click PTMi counts, and so does a key bound straight to the button (Key Bindings).
-- Default action bars only: other bar addons' own buttons aren't looked up. Reads only, so it works in combat.
function ns.settings.MacroKey(i)
  local direct = GetBindingKey("CLICK PTM" .. i .. ":LeftButton")
  if direct then return ns.settings.ShortKey(direct) end
  local mine, want = {}, "/click%s+ptm" .. i .. "%f[^%w]"
  for idx = 1, 150 do
    local ok, name, _, body = pcall(GetMacroInfo, idx)
    if ok and name and (name == MacroName(i) or (type(body) == "string" and body:lower():find(want))) then mine[idx] = true end
  end
  local onBar
  for slot = 1, 180 do
    local ok, kind, id = pcall(GetActionInfo, slot)
    if ok and kind == "macro" and mine[id] then
      onBar = false
      local bind = ns.settings.SlotBinding(slot)
      local key = bind and GetBindingKey(bind)
      if key then return ns.settings.ShortKey(key) end
    end
  end
  return onBar
end
-- The label under a macro's icon: its key, "no key" (on a bar, no key) or "-" (not on a bar); "" with the Lab setting off
function ns.settings.MacroKeyText(i)
  if not ns.core.MacroKeys() then return "" end
  local key = ns.settings.MacroKey(i)
  return key and ("|cffffffff" .. key .. "|r") or key == false and "|cff999999no key|r" or "|cff999999-|r"
end
function ns.settings.MacroKeyTip(i)
  local key = ns.settings.MacroKey(i)
  return key and ("Key: " .. key) or key == false and "On your action bar, but that button has no key."
    or "Not on your action bars."
end
-- Only the macros we made may be deleted or re-iconed here: named "PTM i" and still just "/click PTMi". One you
-- edited (e.g. /click PTM1 then /cast Rejuvenation) or your own macro with that name is yours now.
local function OwnMacro(i)
  local idx = GetMacroIndexByName(MacroName(i)) or 0
  if idx <= 0 then return nil end
  local _, _, body = GetMacroInfo(idx)
  local text = type(body) == "string" and (body:lower():gsub("^%s+", ""):gsub("%s+$", "")) or nil
  if text == "/click ptm" .. i then return idx end
end
-- Where to make `need` macros: account slots first, then this character's. Returns one entry per macro
-- ("account" / "character"), or nil when there isn't room for all of them.
function ns.settings.MacroSlots(need, account, character)
  account, character = math.max(0, account), math.max(0, character)
  if need > account + character then return nil end
  local t = {}
  for i = 1, need do t[i] = i <= account and "account" or "character" end
  return t
end
-- Room left in General (all characters) and on this character's tab. The limits only exist once the game's macro
-- window has loaded (Blizzard_MacroUI): until then, today's 120 / 30. Old fallbacks of 36 sent everything to the
-- character tab.
local function MacroRoom()
  local account, character = GetNumMacros()
  return (tonumber(MAX_ACCOUNT_MACROS) or 120) - account, (tonumber(MAX_CHARACTER_MACROS) or 30) - character
end
-- Make macro i where planned ("account" = General, or "character"); General refusing it after all (a client with
-- a smaller limit) puts it on the character tab
local function MakeMacro(i, where)
  local name, body, icon = MacroName(i), "/click PTM" .. i, MacroIcon(i)
  local ok, e = false, nil
  if where == "account" then ok, e = pcall(CreateMacro, name, icon, body, nil) end
  if not (ok and HaveMacro(i)) then ok, e = pcall(CreateMacro, name, icon, body, 1) end
  if ok and HaveMacro(i) then return end
  local account, character = MacroRoom()
  if account <= 0 and character <= 0 then print("PTM: no room for " .. name .. ". Delete a macro in /macro and try again.")
  else Report("making " .. name .. " (full macro tabs? see /macro): " .. tostring(e or "the game made no macro")) end
end
-- A new icon set: our own macros ("PTM i") take its icons; yours keep theirs. Out of combat only.
function ns.settings.RefreshMacroIcons()
  if InCombatLockdown() then return false end
  for i = 1, 10 do
    local own = OwnMacro(i)
    if own then
      local ok, e = pcall(EditMacro, own, nil, MacroIcon(i))
      if not ok then Report(e) end
    end
  end
  return true
end
local function CreateTargetMacros()
  if InCombatLockdown() then return print("PTM: leave combat first.") end
  local need = 0
  for i = 1, 5 do if not HaveMacro(i) then need = need + 1 end end
  if need == 0 then return end
  local slots = ns.settings.MacroSlots(need, MacroRoom())
  if not slots then return print("PTM: no room for " .. need .. " more macros. Delete a few in /macro and try again.") end
  for i = 1, 5 do
    if not HaveMacro(i) then MakeMacro(i, table.remove(slots, 1)) end
  end
  print("PTM: target macros ready. Drag them onto your action bar.")
end

-- Target macros setup: a popup that explains the /click PTM1-5 macros and makes them in one click
local setup = CreateFrame("Frame", "PTMSetup", UIParent, "BasicFrameTemplateWithInset")
setup:SetSize(UI_W + 40, 420)
setup:SetPoint("CENTER")
setup:SetFrameStrata("DIALOG")
setup:SetToplevel(true)
setup:SetMovable(true)
setup:SetClampedToScreen(true)
setup:EnableMouse(true)
setup:RegisterForDrag("LeftButton")
setup:SetScript("OnDragStart", setup.StartMoving)
setup:SetScript("OnDragStop", setup.StopMovingOrSizing)
setup:Hide()
tinsert(UISpecialFrames, "PTMSetup")
do
  local t = setup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t:SetPoint("TOP", 0, -6)
  t:SetText("Target macros")
end
local SETUP_W = UI_W + 40 - 28
local function Para(anchor, text, font, gap)
  local fs = setup:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", anchor, anchor == setup and "TOPLEFT" or "BOTTOMLEFT", anchor == setup and 14 or 0, -(gap or 8))
  fs:SetWidth(SETUP_W)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(true)
  fs:SetText(text)
  return fs
end
local p1 = Para(setup, "Put these macros on your action bar. Each one targets that member of the group you're on: "
  .. "macro 1 is member 1, and so on. Your group keys switch the group, so the same five keys reach the whole raid.",
  nil, 32)
local s1 = Para(p1, "|cffffd1001.|r Make the five macros (PTM 1 - PTM 5):", "GameFontNormal", 12)
local makeBtn = Tile(setup, SETUP_W, 30, "CREATE ALL 5 MACROS", nil,
  "Makes PTM 1 - PTM 5 (/click PTM1 ... PTM5) in your General macros, for all your characters. The character tab only when General is full.")
makeBtn:SetPoint("TOPLEFT", s1, "BOTTOMLEFT", 0, -6)
makeBtn:SetScript("OnClick", function() CreateTargetMacros(); UpdateUI() end)
local madeText = setup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
madeText:SetPoint("LEFT", makeBtn, "LEFT", 8, 0)
madeText:SetText("|cff55ff55All 5 macros are ready.|r")
local s2 = Para(makeBtn, "|cffffd1002.|r Drag each one onto your action bar:", "GameFontNormal", 12)
-- One square per macro: on (the macro exists: drag it to your bar) or off (dimmed: click to make it). Right-click
-- deletes a macro we made, and the square turns off. 1-5 members, 6-10 pets (the Nth pet shown under the group).
local macroTiles = {}
local ORDINAL = { "first", "second", "third", "fourth", "fifth" }
local function MacroClick(i, button, drag) -- drag: only pick up a macro that exists
  if InCombatLockdown() then return print("PTM: leave combat first.") end
  if drag then if HaveMacro(i) then PickupMacro(FindMacro(i)) end return end
  if button == "RightButton" then
    local own = OwnMacro(i)
    if own then DeleteMacro(own)
    elseif HaveMacro(i) then
      print("PTM: '" .. tostring(GetMacroInfo(FindMacro(i))) .. "' is your own macro: change or delete it in /macro.")
    end
  elseif HaveMacro(i) then PickupMacro(FindMacro(i))
  else
    local slots = ns.settings.MacroSlots(1, MacroRoom())
    if not slots then return print("PTM: no room for another macro. Delete one in /macro and try again.") end
    MakeMacro(i, slots[1])
  end
  UpdateUI()
  if ns.styles.window:IsShown() then ns.styles.window.Update() end
end
ns.settings.MacroClick = MacroClick -- the Designer's MACRO ICONS row does the same
ns.settings.HaveMacro = HaveMacro
local function MacroRow(anchor, first)
  local gap = 6
  local w = (SETUP_W - gap * 4) / 5
  for k = 1, 5 do
    local i = first + k - 1
    local what = i <= 5 and ("member " .. i .. " of the selected group") or ("the " .. ORDINAL[i - 5] .. " pet shown under the group")
    local t = Tile(setup, w, 36, "", nil, "PTM " .. i .. " targets " .. what .. ".\n\nDrag it to your action bar. "
      .. "Right-click deletes it.\nDimmed: click to make it (General macros).")
    t:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", (k - 1) * (w + gap), -6)
    t.icon = t:CreateTexture(nil, "ARTWORK")
    t.icon:SetSize(26, 26)
    t.icon:SetPoint("CENTER")
    t.icon:SetTexture(IconTexture(i))
    t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t.label:SetFontObject("GameFontNormalLarge")
    t.label:SetText(i)
    t.label:SetTextColor(1, 1, 1)
    t.label:SetShadowOffset(1, -1)
    t.key = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") -- Lab: the key it's on
    t.key:SetPoint("BOTTOM", 0, 2)
    t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    t:RegisterForDrag("LeftButton")
    t:SetScript("OnDragStart", function()
      if not InCombatLockdown() and HaveMacro(i) then PickupMacro(FindMacro(i)) end
    end)
    t:SetScript("OnClick", function(_, button) MacroClick(i, button) end)
    macroTiles[i] = t
  end
end
MacroRow(s2, 1)
local sPets = Para(macroTiles[1], "|cffffd100Pets|r (optional, turn on Pets in PRESETS): 6 is the first pet shown.",
  "GameFontNormal", 12)
MacroRow(sPets, 6)
ns.settings.macroTiles = macroTiles
ns.settings.setup = setup -- combat start / end refreshes it too (Events.lua), even with the settings window closed
-- Macros made or deleted in the game's /macro window, or moved on your bars / rebound: the squares (and the
-- Designer's row) follow
do
  local watch = CreateFrame("Frame")
  watch:RegisterEvent("UPDATE_MACROS")
  watch:RegisterEvent("ACTIONBAR_SLOT_CHANGED") -- the Lab's macro keybinds follow your bars and keys
  watch:RegisterEvent("UPDATE_BINDINGS")
  watch:SetScript("OnEvent", function()
    if setup:IsShown() then UpdateUI() end
    if ns.styles.window:IsShown() then ns.styles.window.Update() end
  end)
end
local s3 = Para(macroTiles[6], "|cffffd1003.|r Bind keys to them (Esc > Options > Keybindings), e.g. 1-5 or F1-F5.",
  "GameFontNormal", 12)
Para(s3, "|cff999999Tip: |cffffd100/click PTM1|r|cff999999 can start any macro, e.g. |cffffd100/click PTM1|r "
  .. "|cff999999then|r |cffffd100/cast Rejuvenation|r|cff999999. The rows take clicks, @mouseover macros and Clique too.|r",
  nil, 10)

-- How it works: the addon's big idea, first thing in the window. Folds away once you know it.
local intro = Section("intro", "HOW IT WORKS", 112)
do
  local big = intro:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  big:SetPoint("TOPLEFT", 0, -22)
  big:SetText("Tab through raid groups")
  big:SetTextColor(1, 1, 1)
  local txt = intro:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  txt:SetPoint("TOPLEFT", big, "BOTTOMLEFT", 0, -4)
  txt:SetWidth(UI_W - 24)
  txt:SetJustifyH("LEFT")
  txt:SetWordWrap(true)
  txt:SetText("Your group keys step through the raid's groups. Target macros 1-5 hit members 1-5 of the group "
    .. "you're on: party binds that work in any raid.")
  intro.setupBtn = Tile(intro, UI_W - 24, 26, "SET UP TARGET MACROS 1-5", nil,
    "How the target macros work, and one click to make all five.")
  intro.setupBtn:SetPoint("TOPLEFT", 0, -82)
  intro.setupBtn:SetScript("OnClick", function() setup:SetShown(not setup:IsShown()) end)
end

-- Box: size and position, both change the box live
local boxSec = Section("box", "SIZE", 82)
-- Step sliders: "Size  [-] o--o--O--o--o [+]  100%". Click a stop, drag along the line, or use - / +.
local function StepSlider(parent, y, name, n, tip)
  local sl = { n = n }
  sl.title = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  sl.title:SetPoint("TOPLEFT", 0, y - 7)
  sl.title:SetWidth(36)
  sl.title:SetJustifyH("LEFT")
  sl.title:SetText(name)
  sl.minus = Tile(parent, 22, 22, "-", nil, tip)
  sl.minus:SetPoint("TOPLEFT", 38, y)
  local TRACK = 118
  sl.track = CreateFrame("Button", nil, parent)
  sl.track:SetSize(TRACK, 22)
  sl.track:SetMotionScriptsWhileDisabled(true)
  sl.track:SetPoint("LEFT", sl.minus, "RIGHT", 6, 0)
  local line = sl.track:CreateTexture(nil, "ARTWORK")
  line:SetPoint("LEFT", 5, 0)
  line:SetPoint("RIGHT", -5, 0)
  line:SetHeight(2)
  line:SetColorTexture(0.45, 0.45, 0.45, 1)
  sl.stops = {}
  for i = 1, n do
    local d = sl.track:CreateTexture(nil, "OVERLAY")
    d:SetSize(6, 6)
    d:SetPoint("CENTER", sl.track, "LEFT", 5 + (i - 1) * (TRACK - 10) / math.max(1, n - 1), 0)
    sl.stops[i] = d
  end
  sl.knob = sl.track:CreateTexture(nil, "OVERLAY", nil, 2)
  sl.knob:SetSize(10, 14)
  sl.plus = Tile(parent, 22, 22, "+", nil, tip)
  sl.plus:SetPoint("LEFT", sl.track, "RIGHT", 6, 0)
  sl.value = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sl.value:SetPoint("LEFT", sl.plus, "RIGHT", 6, 0)
  -- the stop under the mouse (1..n)
  local function At()
    local x = GetCursorPosition() / sl.track:GetEffectiveScale() - sl.track:GetLeft() - 5
    return math.max(1, math.min(n, math.floor(x / ((TRACK - 10) / math.max(1, n - 1)) + 1.5)))
  end
  sl.track:SetScript("OnMouseDown", function(self)
    if not self:IsEnabled() then return end
    local last
    self:SetScript("OnUpdate", function()
      local i = At()
      if i ~= last then last = i; if sl.OnPick then sl.OnPick(i) end end
    end)
  end)
  sl.track:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
  sl.track:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
  sl.track:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(name)
    GameTooltip:AddLine(tip, 1, 1, 1, true)
    if self.why then GameTooltip:AddLine(self.why, 1, 0.67, 0.2, true) end
    GameTooltip:Show()
  end)
  sl.track:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- cur = 1..n, c = section color
  function sl.Paint(cur, c, text)
    for i, d in ipairs(sl.stops) do
      if i <= cur then d:SetColorTexture(c[1], c[2], c[3], 1) else d:SetColorTexture(0.5, 0.5, 0.5, 1) end
    end
    sl.knob:ClearAllPoints()
    sl.knob:SetPoint("CENTER", sl.stops[cur], "CENTER")
    sl.knob:SetColorTexture(c[1], c[2], c[3], 1)
    sl.value:SetText(text)
    Paint(sl.minus, c, false)
    Paint(sl.plus, c, false)
  end
  function sl.SetOn(on, why)
    SetOn(sl.minus, on, why); SetOn(sl.plus, on, why); SetOn(sl.track, on, why)
    if not on then sl.track:SetScript("OnUpdate", nil) end -- combat started mid-drag
  end
  return sl
end
local moveBtn = Tile(testSec, MOVE_W, 60, "", nil, "Unlock the frames and drag them anywhere. Click again to lock. (Also: right-click the minimap icon.) Not in combat: the game locks frames that target.")
moveBtn:SetPoint("TOPRIGHT", 0, -22)
moveBtn.label:SetFontObject("GameFontNormalLarge")
local sizeSl = StepSlider(boxSec, -24, "Size", 5, "How big the frames are.")
-- Width: stretches the box, mostly the health bar, so longer names fit
local widthSl = StepSlider(boxSec, -54, "Width", #WIDTHS, "Narrowest = GRID cells; wider = longer names and health bars.")

-- Like settings together: the big idea and its keys first, then try it, how it looks, what it shows
-- TEST across the top, then two columns: left = how it works, keys and how it looks;
-- right = what the rows show
local COLUMNS = {
  { "intro", "keys", "show", "pointer", "box", "raid", "target", "blizz" },
  { "detail", "timing", "dispel", "designer" },
}
-- The window's scale: 1, or smaller when the screen is too short for it
function ns.settings.FitScale(h, screenH)
  if not screenH or screenH <= 0 or h <= 0 then return 1 end
  return math.min(1, (screenH - 20) / h)
end
local function Layout()
  local byKey = {}
  for _, s in ipairs(sections) do byKey[s.key] = s end
  local test = byKey.test
  test.outer:ClearAllPoints()
  test.outer:SetPoint("TOPLEFT", ui, "TOPLEFT", 12, -30)
  test.outer:SetHeight(test.openH)
  local top = -30 - test.openH - 8
  -- pass 1: each column's natural height, and which open section takes the slack (a flex one, else the last)
  local cols = {}
  for c, order in ipairs(COLUMNS) do
    local h, grow, last = 0, nil, nil
    for _, key in ipairs(order) do
      local s = byKey[key]
      if s then
        local folded = Folded(key)
        h = h + (folded and 18 or s.openH) + 8
        if not folded then last = s; if s.flex then grow = s end end
      end
    end
    cols[c] = { h = h, grow = grow or last }
  end
  local tallest = 0
  for _, col in ipairs(cols) do tallest = math.max(tallest, col.h) end
  -- pass 2: place them; the shorter column's grow section gets the difference, so both end level
  local lowest = top - tallest
  for c, order in ipairs(COLUMNS) do
    local y = top
    for _, key in ipairs(order) do
      local s = byKey[key]
      if s then
        local folded = Folded(key)
        local h = folded and 18 or s.openH
        if s == cols[c].grow then h = h + (tallest - cols[c].h) end
        s.outer:SetHeight(h)
        s:SetShown(not folded)
        s.arrow:SetText(folded and "+" or "-")
        s.outer:ClearAllPoints()
        s.outer:SetPoint("TOPLEFT", ui, "TOPLEFT", 12 + (c - 1) * (UI_W - 12), y)
        s.outer:Show()
        y = y - h - 8
      end
    end
  end
  local h = -lowest + 22 -- room under the taller column for the credit / version stamp line
  ui:SetHeight(h)
  ui:SetScale(ns.settings.FitScale(h, UIParent:GetHeight())) -- a small screen / big UI scale: shrink to fit
end

-- Color key, attached to the right. Always there; in GRID2 mode only the gold box's color is used, the rest grays out
local legend = CreateFrame("Frame", nil, ui)
legend:SetSize(250, 318)
legend:SetPoint("TOPLEFT", ui, "TOPRIGHT", 2, 0)
local lbg = legend:CreateTexture(nil, "BACKGROUND")
lbg:SetAllPoints()
lbg:SetColorTexture(0, 0, 0, 0.85)
local ltitle = legend:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ltitle:SetPoint("TOP", 0, -8)
ltitle:SetText("COLOR KEY")
local SLOTS = ns.COLOR_SLOTS
local KEY = { -- slot: a color you can change (click its swatch)
  { head = "Selected" },
  { slot = "box", t = "Gold box: party or member target" },
  { slot = "target", t = "Green pointer: party or member target" },
  { slot = "danger", t = "Red glow above and below = under 25% health" },
  { slot = "pet", t = "Green bars under the group = pets" },
  { slot = "range", t = "Gray, faded row = out of range (40 yd)" },
  { head = "Thin strip on left: threat on the mob" },
  { slot = "threatLow", t = "Gray: under 50%" },
  { slot = "threatYellow", t = "Yellow: 50-75%" },
  { slot = "threatOrange", t = "Orange: 75-99%, it'll turn soon" },
  { slot = "threatRed", t = "Red: 100%+, it's on them" },
  { head = "After the health: heal forecast" },
  { slot = "hotForecast", t = "Your HoTs still to tick" },
  { slot = "forecast", t = "Heals being cast" },
  { slot = "forecast", t = "Cast heals reach the end: safe" },
  { head = "Dot + inner box: something to dispel" },
  { slot = "curse", t = "Purple: Curse" },
  { slot = "magic", t = "Blue: Magic" },
  { slot = "disease", t = "Light orange: Disease" },
  { slot = "poison", t = "Green: Poison" },
  { head = "Faded spell icon behind the name" },
  { c = { 0.6, 0.6, 0.6 }, t = "Crowd control: stun, fear, sheep..." },
  { head = "First HoT icon, gold-framed" },
  { c = { 1, 0.82, 0 }, t = "Big defensive or tank cooldown up" },
}
-- Palette: click a swatch in the key, pick a color here
local PALETTE = {
  { 1, 0.2, 0.2 }, { 1, 0.45, 0.1 }, { 1, 0.6, 0 }, { 1, 0.82, 0 }, { 1, 1, 0.3 }, { 0.9, 0.9, 0.6 },
  { 0, 1, 0 }, { 0.2, 1, 0.2 }, { 0.3, 0.9, 0.5 }, { 0.55, 1, 0.8 }, { 0, 0.8, 0.6 }, { 0.1, 0.6, 0.1 },
  { 0.2, 0.8, 1 }, { 0.2, 0.5, 1 }, { 0.2, 0.3, 1 }, { 0.6, 0.4, 1 }, { 0.7, 0.3, 1 }, { 1, 0.4, 0.8 },
  { 1, 0.2, 0.6 }, { 0.8, 0.45, 0.1 }, { 0.6, 0.4, 0.2 }, { 1, 1, 1 }, { 0.5, 0.5, 0.5 }, { 0.25, 0.25, 0.25 },
}
-- one picker for every color slot, opened from the color key or the Designer (ns.PickColor): the same
-- saved color either way
local palette = CreateFrame("Frame", nil, UIParent)
palette:SetFrameStrata("FULLSCREEN_DIALOG")
palette:SetClampedToScreen(true)
palette:SetSize(6 * 20 + 10, 4 * 20 + 28)
palette:EnableMouse(true)
palette:Hide()
do
  local pbg = palette:CreateTexture(nil, "BACKGROUND")
  pbg:SetAllPoints()
  pbg:SetColorTexture(0.05, 0.05, 0.05, 0.97)
  palette.title = palette:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  palette.title:SetPoint("TOPLEFT", 6, -5)
  for n, c in ipairs(PALETTE) do
    local b = CreateFrame("Button", nil, palette)
    b:SetSize(18, 18)
    b:SetPoint("TOPLEFT", 5 + ((n - 1) % 6) * 20, -20 - math.floor((n - 1) / 6) * 20)
    local sw = b:CreateTexture(nil, "ARTWORK")
    sw:SetPoint("TOPLEFT", 1, -1)
    sw:SetPoint("BOTTOMRIGHT", -1, 1)
    sw:SetColorTexture(c[1], c[2], c[3], 1)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.5)
    b:SetScript("OnClick", function()
      PTM_DB.colors[palette.slot] = { c[1], c[2], c[3] }
      palette:Hide()
      ns.ApplyColors()
      ns.Changed()
      local w = ns.styles.window -- the Designer shows the pointer color too
      if w and w:IsShown() and w.Update then w.Update() end
    end)
  end
end
-- open the picker for a color slot next to a frame (click again: close)
function ns.PickColor(slot, label, anchor) -- no slot: just close it
  if not slot then return palette:Hide() end
  if palette:IsShown() and palette.slot == slot then return palette:Hide() end
  palette.slot = slot
  palette.title:SetText(label)
  palette:ClearAllPoints()
  palette:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 6, 4)
  palette:Show()
end
legend:HookScript("OnHide", function() if palette:GetParent() == UIParent and not (ns.styles.window and ns.styles.window:IsShown()) then palette:Hide() end end)
local keySwatches, keyLines = {}, {} -- keyLines: every line's parts, to gray them out
local keyHint
local ly = -40
do
  local hint = legend:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOP", 0, -24)
  hint:SetText("click a color to change it")
  keyHint = hint
end
for _, e in ipairs(KEY) do
  local line = { slot = e.slot }
  keyLines[#keyLines + 1] = line
  local fs = legend:CreateFontString(nil, "OVERLAY", e.head and "GameFontNormalSmall" or "GameFontHighlightSmall")
  if e.head then
    ly = ly - 4
    fs:SetPoint("TOPLEFT", 10, ly)
    fs:SetTextColor(1, 0.82, 0)
    fs:SetText(e.head)
    line[1] = fs
  else
    local sw = legend:CreateTexture(nil, "ARTWORK")
    sw:SetSize(12, 12)
    sw:SetPoint("TOPLEFT", 10, ly)
    sw:SetColorTexture(unpack(e.c or SLOTS[e.slot]))
    fs:SetPoint("LEFT", sw, "RIGHT", 6, 0)
    fs:SetText(e.t)
    line[1], line[2] = fs, sw
    if e.slot then
      keySwatches[#keySwatches + 1] = { tex = sw, slot = e.slot }
      local b = CreateFrame("Button", nil, legend) -- the whole line is the click target
      b:SetPoint("TOPLEFT", sw, "TOPLEFT", -2, 2)
      b:SetPoint("RIGHT", legend, "RIGHT", -6, 0)
      b:SetHeight(16)
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.08)
      b:SetScript("OnClick", function() ns.PickColor(e.slot, (e.t:gsub(":.*", "")), b) end)
      line.button = b
    end
  end
  ly = ly - 16
end
local defaultsBtn = Tile(legend, 120, 20, "DEFAULTS", nil, "Put every color in the key back to the addon's colors.")
defaultsBtn:SetPoint("TOP", legend, "TOP", 0, ly - 6)
defaultsBtn:SetScript("OnClick", function()
  wipe(PTM_DB.colors)
  palette:Hide()
  ns.ApplyColors()
  ns.Changed()
end)
ly = ly - 32
legend:SetHeight(-ly + 10) -- fits the key

S.unlocked = false
local SetUnlocked
UpdateUI = function()
  local fight = S.inCombat or InCombatLockdown() -- the game locks our frames (secure targeting) until it ends
  local hintFight = fight and "|cff888888not in combat|r" or nil
  Paint(designerBtn, COLORS.designer, ns.styles.window and ns.styles.window:IsShown())
  designerBtn.sub:SetText("Target marker: " .. ((ns.styles.Current() or {}).name or "Arrow"))
  if not PTM_DB then return end
  for _, s in ipairs(sections) do
    s.off, s.offNote = ns.settings.WhyOff(s.key)
    s.title:SetAlpha(s.off and 0.45 or 1)
    for _, text in ipairs({ s:GetRegions() }) do text:SetAlpha(s.off and 0.45 or 1) end -- captions, row labels
    s.hint:SetText(s.off and "|cff888888" .. s.offNote .. "|r" or "") -- (a section that applies: set below)
    for _, t in ipairs(s.tiles or {}) do
      Paint(t, s.color, not s.off and PTM_DB[s.setting] == t.value)
      SetOn(t, not s.off, s.off)
    end
  end
  SetOn(designerBtn, not designerSec.off, designerSec.off)
  do -- TARGET ARROW: the lit column, and Side grayed while the member gets the box
    local col = ns.Redesign() and 1 or 2
    for _, t in ipairs(targetSec.look) do
      Paint(t, COLORS.target, not targetSec.off and t.col == col)
      SetOn(t, not targetSec.off, targetSec.off)
    end
    -- Side follows who has the pointer: LEFT / RIGHT on the member, TOP / BOTTOM on the party
    local party = col == 1
    local lit = party and (ns.styles.GroupSide() == "above" and 1 or 2) or (ns.styles.Side() == "left" and 1 or 2)
    local words = party and { "TOP", "BOTTOM" } or { "LEFT", "RIGHT" }
    local tips = party and { "The pointer sits over the group you're on, pointing down at it.", "The pointer sits under the group you're on (under its pets), pointing up at it." }
      or { "The pointer sits left of your target's row, pointing right at it.", "The pointer sits right of your target's row, pointing left at it." }
    for i, t in ipairs(targetSec.side) do
      t.label:SetText(words[i])
      t.tipText = tips[i]
      local shows = not targetSec.off and (not party or RaidOn()) -- the pointer on the party is drawn by the raid frames only
      Paint(t, COLORS.target, shows and i == lit)
      SetOn(t, shows, targetSec.off or "The pointer on your party shows in RAID mode only.")
    end
    if not targetSec.off then targetSec.hint:SetText(party and not RaidOn() and "|cff888888party pointer: RAID only|r" or "") end
  end
  local needGrid = (PTM_DB.show == "pointer" or PTM_DB.show == "both") and not Grid2Frame -- only GRID2 modes use Grid2
  local kOn = ns.core.KeysOn()
  SetOn(keysSw, not fight) -- the switch changes key bindings: out of combat only
  keysSw.light:SetTexture(kOn and ICON_ON or ICON_OFF)
  keysSw.light:SetDesaturated(not kOn)
  keysSw.light:SetAlpha(kOn and 1 or 0.45)
  keysSw.edge:SetColorTexture(kOn and 0.2 or 0.35, kOn and 0.7 or 0.35, kOn and 0.2 or 0.35, 1)
  for which, cap in pairs(keycaps) do -- keys off: the keycaps stay, grayed and unclickable
    Paint(cap, COLORS.keys, kOn and S.waiting == which)
    cap.label:SetText(S.waiting == which and "press a key..." or ns.settings.KeyName(PTM_DB[which]))
    SetOn(cap, kOn and not fight, fight and NOT_IN_COMBAT or "The group keys are off (the switch on the left).")
  end
  -- Dispel dot off in PRESETS (TANK, CLEAN): the section stays, showing NONE, grayed and unclickable
  local dOn = DispelOn() and not dispelSec.off
  local dWhy = dispelSec.off or "Dispel dot is off in PRESETS."
  for _, t in ipairs(dispelSec.presets) do
    Paint(t, COLORS.dispel, dOn and SameSet(PTM_DB.dispel, t.preset.set()) or (not dOn and not next(t.preset.set())))
    SetOn(t, dOn, dWhy)
  end
  for _, t in ipairs(dispelSec.kinds) do
    Paint(t, DISPEL[t.kind], dOn and PTM_DB.dispel[t.kind] == true)
    SetOn(t, dOn, dWhy)
  end
  if not dispelSec.off then dispelSec.hint:SetText(dOn and "" or "|cff888888Dispel dot is off (PRESETS)|r") end
  -- KEEP after hiding: the game's frames come back only after a /reload (hidden ones stay hidden)
  local hidN = 0
  if ns.BlizzState then for _ in pairs((ns.BlizzState()) or {}) do hidN = hidN + 1 end end
  -- (RAID ONLY after HIDE ALL: the raid frames were hidden this session, so they need the /reload too)
  local raidHid = false
  if ns.BlizzState then raidHid = select(2, ns.BlizzState()) and true or false end
  local bMode = ns.BlizzHide()
  local back = (bMode == "keep" and hidN > 0) or (bMode == "party" and raidHid)
  back = back or (blizzSec.off and (hidN > 0 or raidHid)) -- GRID2 mode hides nothing, but earlier hiding lasts
  if back then blizzSec.hint:SetText("|cffffaa33/reload to bring them back|r") end
  show.hint:SetText(hintFight or (needGrid and "|cffff5555Grid2 not found|r") or "")
  -- in combat everything that moves or resizes the frames grays out; TEST and MOVE also in GRID2 mode (nothing of ours)
  for _, t in ipairs(show.tiles) do SetOn(t, not fight, NOT_IN_COMBAT) end
  for _, t in ipairs(raidSec.tiles) do SetOn(t, not raidSec.off and not fight, raidSec.off or NOT_IN_COMBAT) end
  local fits = ns.frames.PerRow()
  if not raidSec.off then raidSec.hint:SetText(hintFight or (fits < ns.RaidPerRow() and "|cffffaa33" .. fits .. " fit at this size|r") or "") end
  sizeSl.SetOn(not boxSec.off and not fight, boxSec.off or NOT_IN_COMBAT)
  widthSl.SetOn(not boxSec.off and not fight, boxSec.off or NOT_IN_COMBAT)
  if not boxSec.off then boxSec.hint:SetText(hintFight or "") end
  local noRows = "GRID2 mode shows nothing of this addon's own but the marker."
  Paint(testBtn, COLORS.test, S.testing)
  SetOn(testBtn, not fight and ShowRows(), fight and NOT_IN_COMBAT or noRows)
  local match = MatchingPreset()
  for _, t in ipairs(detail.presets) do
    Paint(t, COLORS.detail, not detail.off and match == t.preset)
    SetOn(t, not detail.off and not fight, detail.off or NOT_IN_COMBAT)
  end
  if not detail.off then detail.hint:SetText(hintFight or (match and "" or "|cffbbbbbbcustom|r")) end
  for _, t in ipairs(detail.switches) do
    local on, label = SwitchState(t.sw.key)
    local applies = t.sw.key ~= "bigDef" or HotsMode() ~= "off" -- big defensives sit in the HoT icons
    on = on and applies and not detail.off
    Paint(t, COLORS.detail, on)
    SetOn(t, applies and not fight and not detail.off, detail.off or fight and NOT_IN_COMBAT or "HoTs are off.")
    t.mark:SetAlpha(on and 1 or 0.3)
    if label then t.label:SetText(label) end
  end
  -- Timer tiles always have a value (swipe or numbers), so they are always lit; the label says which.
  -- Always shown; grayed out and unclickable while its feature (HoTs / crowd control) is off in PRESETS.
  for _, t in ipairs(timing.switches) do
    local applies, label = SwitchState(t.sw.key)
    applies = applies and not timing.off
    Paint(t, COLORS.timing, applies)
    SetOn(t, applies, timing.off or "Its part is off in PRESETS.")
    t.mark:SetAlpha(applies and 1 or 0.3)
    t.label:SetText(label)
  end
  testBtn.label:SetText(S.testing and "TEST RAID: ON" or "TEST RAID: OFF")
  testBtn.sub:SetText(fight and "Not in combat." or not ShowRows() and "Not in GRID2 mode." or (S.testing and "Sample groups loaded." or "Click to load sample raid groups."))
  local have = true
  for i = 1, 5 do have = have and HaveMacro(i) end
  Paint(makeBtn, COLORS.intro, not have)
  makeBtn.label:SetShown(not have)
  makeBtn:EnableMouse(not have)
  madeText:SetShown(have)
  for i, t in ipairs(macroTiles) do -- on: the macro exists; off: dimmed, click to make it
    local on = HaveMacro(i)
    t.icon:SetTexture(IconTexture(i)) -- the Designer's icon set may have changed
    Paint(t, COLORS.intro, true); t.art:SetAlpha(1)
    SetOn(t, not fight, NOT_IN_COMBAT) -- macros can't change in combat: grayed, unclickable
    t:SetAlpha((on and 1 or 0.4) * (fight and 0.6 or 1)); t.icon:SetDesaturated(not on)
    t.key:SetText(ns.settings.MacroKeyText(i))
  end
  Paint(intro.setupBtn, COLORS.intro, not have)
  intro.hint:SetText(have and "|cff55ff55target macros ready|r" or "|cffffaa33target macros not set up|r")
  sizeSl.Paint(ns.SizeIndex(), COLORS.box, math.floor(ns.core.Scale() * 100 + 0.5) .. "%")
  widthSl.Paint(ns.WidthIndex(), COLORS.box, ns.GridMode() and "GRID" or (Extra() == 0 and "normal" or ("+" .. Extra())))
  local canMove = ShowRows() and not fight
  Paint(moveBtn, COLORS.box, S.unlocked)
  SetOn(moveBtn, canMove, fight and NOT_IN_COMBAT or noRows)
  moveBtn.label:SetText(S.unlocked and "DONE MOVING" or "MOVE")
  local rows = ShowRows()
  keyHint:SetText(rows and "click a color to change it" or "GRID2 mode uses only the gold box")
  for _, line in ipairs(keyLines) do
    local on = rows or line.slot == "box" -- the Grid2 marker has the gold box's color
    for _, part in ipairs(line) do part:SetAlpha(on and 1 or 0.35) end
    if line.button then line.button:SetEnabled(on); line.button:EnableMouse(on) end
  end
  for _, k in ipairs(keySwatches) do local c = SLOTS[k.slot]; k.tex:SetColorTexture(c[1], c[2], c[3], 1) end
  Paint(defaultsBtn, { 0.8, 0.8, 0.8 }, next(PTM_DB.colors) ~= nil)
  Layout()
  DrawDesignerTile() -- after Layout: it fills the room its section got
end
local function ChangedInner()
  if not ShowRows() then S.testing, S.picked, S.pickedG = false, nil, nil end -- GRID2 mode: nothing to test on
  if S.unlocked then SetUnlocked(ShowRows()) end -- moving while the mode changed: the overlay goes with it
  ApplyLayout(); ns.Timed("rebuild icons", ns.Rebuild); Refresh(); UpdateUI(); ns.Show()
  if ns.HideBlizzard then ns.HideBlizzard() end
  local w = ns.styles.window -- the Arrow Designer's toggle and preview follow changes made here
  if w and w:IsShown() then
    if not ShowRows() then w:Hide() elseif w.Update then w.Update() end -- GRID2 mode: its button is grayed out
  end
end
function ns.Changed() ns.Timed("settings change", ChangedInner) end

local function StopWaiting()
  S.waiting = nil
  if not InCombatLockdown() then ui:EnableKeyboard(false) end
  UpdateUI()
end
for which, cap in pairs(keycaps) do
  cap:SetScript("OnClick", function()
    if InCombatLockdown() then return print("PTM: leave combat first.") end
    S.waiting = which
    ui:EnableKeyboard(true)
    UpdateUI()
  end)
end
ui:SetScript("OnKeyDown", function(_, key)
  if not S.waiting or key:find("SHIFT") or key:find("CTRL") or key:find("ALT") then return end
  if key == "ESCAPE" then return StopWaiting() end
  if IsShiftKeyDown() then key = "SHIFT-" .. key end
  if IsControlKeyDown() then key = "CTRL-" .. key end
  if IsAltKeyDown() then key = "ALT-" .. key end
  local other = S.waiting == "up" and "down" or "up"
  if key == PTM_DB[other] then
    return print("PTM: " .. key .. " is already used.")
  end
  -- the key already does something in the game: say so (it still switches groups; the switch off gives it back)
  local old = GetBindingAction and GetBindingAction(key)
  if type(old) == "string" and old ~= "" then
    print("PTM: " .. key .. " was \"" .. ((GetBindingName and GetBindingName(old)) or old) .. "\". It switches groups now, while the group keys are on.")
  end
  PTM_DB[S.waiting] = key
  StopWaiting()
  Refresh()
end)
ui:EnableKeyboard(false)

local SIZES = { 0.8, 1, 1.25, 1.5, 2 }
function ns.SizeIndex()
  local idx = 2
  for i, v in ipairs(SIZES) do if v == ns.core.Scale() then idx = i end end
  return idx
end
function ns.WidthIndex()
  local idx = 2
  for i, v in ipairs(WIDTHS) do if v == (PTM_DB.width or ns.core.DEFAULTS.width) then idx = i end end
  return idx
end
local function SetSize(i) PTM_DB.scale = SIZES[math.max(1, math.min(#SIZES, i))]; ns.Changed() end
local function SetWidth(i) PTM_DB.width = WIDTHS[math.max(1, math.min(#WIDTHS, i))]; ns.Changed() end
sizeSl.OnPick = SetSize
widthSl.OnPick = SetWidth
sizeSl.minus:SetScript("OnClick", function() SetSize(ns.SizeIndex() - 1) end)
sizeSl.plus:SetScript("OnClick", function() SetSize(ns.SizeIndex() + 1) end)
widthSl.minus:SetScript("OnClick", function() SetWidth(ns.WidthIndex() - 1) end)
widthSl.plus:SetScript("OnClick", function() SetWidth(ns.WidthIndex() + 1) end)

ui:SetScript("OnShow", function() ns.StampText(); UpdateUI() end)
ui:SetScript("OnHide", function() if S.waiting then StopWaiting() end end)

-- Unlock / move / relock (always starts locked)
-- Moving is started/stopped in one place, with a safety net: if the mouse button is up
-- but we still think we're moving (a missed drag-stop), stop. The box can never stay stuck.
local moving, moveTarget = false, nil
local mover = CreateFrame("Frame")
mover:Hide()
function ns.BoxMove(start, target) -- target: the box (default) or the raid frames
  if start then
    if moving or not S.unlocked or InCombatLockdown() then return end
    moving, moveTarget = true, target or box
    moveTarget:StartMoving()
    mover:Show()
  elseif moving then
    moving = false
    mover:Hide()
    moveTarget:StopMovingOrSizing()
    moveTarget:SetUserPlaced(false) -- we save the spot ourselves; the game's layout cache must not move it
    local pos = ns.SavePos(moveTarget)
    PTM_DB.pos = pos -- one spot for both: the box and the raid frames follow each other
    ns.PlacePos(box, pos)
    ns.PlacePos(raid, pos)
  end
end
mover:SetScript("OnUpdate", function()
  if not IsMouseButtonDown("LeftButton") or InCombatLockdown() then ns.BoxMove(false) end
end)

-- While unlocked, one plain overlay covers the whole box and takes every click, so it
-- doesn't matter what's underneath (rows, icons, gaps). Moving starts on mouse-down.
local function MakeHandle(parent, area, target)
  local handle = CreateFrame("Frame", nil, parent)
  handle:SetAllPoints(area)
  handle:SetFrameLevel(parent:GetFrameLevel() + 50)
  handle:EnableMouse(true)
  handle:Hide()
  local tint = handle:CreateTexture(nil, "OVERLAY")
  tint:SetAllPoints()
  tint:SetColorTexture(0.1, 0.8, 0.1, 0.3)
  local text = handle:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("CENTER")
  text:SetText("DRAG TO MOVE\n|cffaaaaaaright-click: done|r")
  handle:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then ns.BoxMove(true, target) end
  end)
  handle:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then SetUnlocked(false) else ns.BoxMove(false) end
  end)
  return handle
end
local handle = MakeHandle(box, bg, box)
local raidHandle = MakeHandle(raid, ns.raidBg, raid) -- only the groups in use, not the empty slots

function SetUnlocked(on)
  if on and (InCombatLockdown() or not ShowRows()) then return end
  if not on then ns.BoxMove(false) end
  S.unlocked = on
  handle:SetShown(on and ShowBox())
  raidHandle:SetShown(on and RaidOn())
  if ui:IsShown() then UpdateUI() end
end
box:SetMovable(true)
box:SetClampedToScreen(true)
moveBtn:SetScript("OnClick", function() SetUnlocked(not S.unlocked) end)
SetUnlocked(false)

-- exports
ns.ui, ns.version, ns.UpdateUI, ns.SetUnlocked = ui, version, UpdateUI, SetUnlocked
ns.StopWaiting = StopWaiting
