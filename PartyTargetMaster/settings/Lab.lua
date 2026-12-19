-- Party Target Master: settings app / Lab: a small window for new settings while they're tried out.
-- Opened by the "Lab" button left of Debug in the settings window's title bar. Settings land here first so the
-- main window stays as it is; once one has proven itself it moves into the main window (or is dropped).
local _, ns = ...

local W, H = 320, 424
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
-- Reverse target order: PTM1 targets the group's bottom member, PTM5 the top (the game's own frames and most
-- addons go top down; some players want it the other way). The rows keep the group's order; only the keys flip.
-- The group keys keep your key number: key 2 stays key 2 in the next group.
local rev = CreateFrame("CheckButton", nil, lab, "UICheckButtonTemplate")
rev:SetSize(24, 24)
rev:SetPoint("TOPLEFT", 10, -110)
local revText = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
revText:SetPoint("LEFT", rev, "RIGHT", 2, 1)
revText:SetText("Reverse target order")
local revNote = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
revNote:SetPoint("TOPLEFT", 14, -136)
revNote:SetWidth(W - 28)
revNote:SetJustifyH("LEFT")
revNote:SetText("PTM1 targets the group's bottom member, PTM5 the top. Off: top down, like the game's frames.")
rev:SetScript("OnClick", function(self)
  if InCombatLockdown() then self:SetChecked(ns.core.Reverse()); return print("PTM: leave combat first.") end
  PTM_DB.reverseOrder = self:GetChecked() and true or false
  ns.Changed()
end)
-- Show macro keybinds: under the target macros' icons (Designer's MACRO ICONS row, the target macros window), the key
-- each one is on. Read from the default action bars and Key Bindings; works in combat (it only reads).
local keys = CreateFrame("CheckButton", nil, lab, "UICheckButtonTemplate")
keys:SetSize(24, 24)
keys:SetPoint("TOPLEFT", 10, -166)
local keysText = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
keysText:SetPoint("LEFT", keys, "RIGHT", 2, 1)
keysText:SetText("Show macro keybinds")
local keysNote = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
keysNote:SetPoint("TOPLEFT", 14, -192)
keysNote:SetWidth(W - 28)
keysNote:SetJustifyH("LEFT")
keysNote:SetText("Under each target macro's icon: the key it's on. \"no key\": on a bar, no key. \"-\": not on a bar.")
keys:SetScript("OnClick", function(self)
  PTM_DB.macroKeys = self:GetChecked() and true or false
  ns.Changed()
  if ns.styles.window:IsShown() then ns.styles.window.Update() end
end)
-- The game's hunter frames (frames/GameFixes.lua): a checkbox, a note and X / Y offset boxes. Grayed out when this
-- client doesn't have the frame. Turning one off puts the frame back where the game had it.
local fixes = {}
local function Offset(parent, x, key, label)
  local cap = lab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  cap:SetPoint("LEFT", parent, "LEFT", x, 0)
  cap:SetText(label)
  local box = CreateFrame("EditBox", nil, lab, "InputBoxTemplate")
  box:SetSize(34, 18)
  box:SetPoint("LEFT", cap, "RIGHT", 6, 0)
  box:SetAutoFocus(false)
  box:SetJustifyH("CENTER")
  local function Show() box:SetText(tostring(ns.core.Num(key))) end
  local function Save()
    local n = tonumber(box:GetText())
    if n then PTM_DB[key] = math.floor(n + 0.5); ns.frames.ApplyGameFixes() end
    Show(); box:ClearFocus()
  end
  box:SetScript("OnEnterPressed", Save)
  box:SetScript("OnEditFocusLost", Show) -- clicked away without Enter: the saved number again
  box:SetScript("OnEscapePressed", function() Show(); box:ClearFocus() end)
  box.Show, box.cap = Show, cap
  return box
end
local function Fix(y, key, label, note, xKey, yKey, has, missing)
  local cb = CreateFrame("CheckButton", nil, lab, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", 10, y)
  local text = lab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  text:SetText(label)
  local n = lab:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  n:SetPoint("TOPLEFT", 14, y - 26)
  n:SetWidth(W - 28)
  n:SetJustifyH("LEFT")
  local row = CreateFrame("Frame", nil, lab)
  row:SetSize(W - 28, 20)
  row:SetPoint("TOPLEFT", 14, y - 52)
  local bx, by = Offset(row, 0, xKey, "X"), Offset(row, 64, yKey, "Y")
  cb:SetScript("OnClick", function(self)
    PTM_DB[key] = self:GetChecked() and true or false
    ns.frames.ApplyGameFixes()
    if not self:GetChecked() then print("PTM: put back where the game had it. /reload if it still looks off.") end
  end)
  fixes[#fixes + 1] = function()
    local ok = has()
    cb:SetChecked(ns.core.Flag(key))
    cb:SetEnabled(ok); text:SetFontObject(ok and "GameFontHighlight" or "GameFontDisable")
    n:SetText(ok and note or missing)
    for _, b in ipairs({ bx, by }) do
      b.Show(); b:SetEnabled(ok); b:SetAlpha(ok and 1 or 0.45); b.cap:SetAlpha(ok and 1 or 0.45)
    end
  end
end
Fix(-222, "hawkFix", "Fix hunter hawk frame",
  "Hawk timers gone after moving the pet frame in Edit Mode: shows them under your player frame.",
  "hawkX", "hawkY", function() return ns.core.IsHunter() and (ns.frames.GameFixFrames()) end,
  ns.core.IsHunter() and "Not on this client (no TotemFrame)." or "Hunters only. On by default for hunters.")
Fix(-300, "moveHappiness", "Move pet happiness icon",
  "The pet's happiness face above the pet frame, so the pet frame can stay clear of target debuffs.",
  "happyX", "happyY", function() return select(2, ns.frames.GameFixFrames()) end, "Not on this client (no PetFrameHappiness).")
lab:SetScript("OnShow", function()
  me:SetChecked(ns.core.MeFirst()); rev:SetChecked(ns.core.Reverse()); keys:SetChecked(ns.core.MacroKeys())
  for _, f in ipairs(fixes) do f() end
end)
local warn = lab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") -- yellow: these are experiments
warn:SetPoint("BOTTOMLEFT", 14, 30)
warn:SetWidth(W - 28)
warn:SetJustifyH("LEFT")
warn:SetText("Experimental features: they may change or go away. Found a bug? Report it on GitHub or CurseForge.")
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
-- The Lab is open to everyone: experimental settings to try, labeled as such (the yellow note), bugs welcome

ns.lab = lab
