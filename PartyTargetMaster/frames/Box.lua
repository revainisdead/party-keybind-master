-- Party Target Master: frames app / Box (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local Row = ns.Row
local cycle, MINI_W = ns.cycle, ns.MINI_W

local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(MINI_W, 118)
box:SetPoint("CENTER", -300, 0)
local bg = box:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.7)
local header = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
header:SetPoint("TOP", 0, -3)

local rows = {}
local cells, previewCells = {}, {} -- raid frame cells (secure) and the TEST preview grid
for i = 1, 5 do
  -- Each row is a real secure unit button: click targets, @mouseover macros and
  -- click-casting addons (Clique etc.) work on it, in combat too.
  local slot = CreateFrame("Button", "PTMRow" .. i, box, "SecureUnitButtonTemplate")
  slot:SetSize(MINI_W - 4, 20)
  slot:SetPoint("TOP", 0, -15 - (i - 1) * 20)
  slot:RegisterForClicks("AnyUp")
  slot:SetAttribute("type1", "target")
  SecureHandlerSetFrameRef(cycle, "r" .. i, slot)
  ClickCastFrames = ClickCastFrames or {}
  ClickCastFrames[slot] = true
  local row = Row.New(slot)
  slot:HookScript("PostClick", function() -- TEST mode: click a row to select it
    if S.testing then S.picked, S.pickedG = i, cycle:GetAttribute("group") or 1; ns.Show() end
  end)
  rows[i] = row
end
-- Background spans the rows' width (not just the box's), so BOX WIDTH always widens it too
bg:ClearAllPoints()
bg:SetPoint("TOP", box, "TOP")
bg:SetPoint("BOTTOM", box, "BOTTOM")
bg:SetPoint("LEFT", rows[1].slot, "LEFT", -2, 0)
bg:SetPoint("RIGHT", rows[1].slot, "RIGHT", 2, 0)

-- Pet rows: under the members, green, packed in member order (see PACK in Secure.lua).
-- Each shows/hides itself with its unit (unit watch, combat-safe); showing or hiding re-packs.
local petRows = {}
local function FollowBg() -- the background reaches the lowest shown pet row (a texture: fine in combat)
  local low
  for _, r in ipairs(petRows) do
    if r.slot:IsShown() and (not low or (r.slot:GetBottom() or 0) < (low:GetBottom() or 0)) then low = r.slot end
  end
  bg:ClearAllPoints()
  bg:SetPoint("TOP", box, "TOP")
  if low then bg:SetPoint("BOTTOM", low, "BOTTOM", 0, -3) else bg:SetPoint("BOTTOM", box, "BOTTOM") end
  bg:SetPoint("LEFT", rows[1].slot, "LEFT", -2, 0)
  bg:SetPoint("RIGHT", rows[1].slot, "RIGHT", 2, 0)
end
for i = 1, 5 do
  local slot = CreateFrame("Button", "PTMPetRow" .. i, box, "SecureUnitButtonTemplate")
  slot:SetSize(MINI_W - 4, 20)
  slot:SetPoint("TOP", rows[5].slot, "BOTTOM", 0, -(i - 1) * 20)
  slot:RegisterForClicks("AnyUp")
  slot:SetAttribute("type1", "target")
  slot:Hide()
  SecureHandlerSetFrameRef(cycle, "p" .. i, slot)
  ClickCastFrames[slot] = true
  local row = Row.New(slot)
  row.isPet, row.petIndex = true, i
  for _, ev in ipairs({ "OnShow", "OnHide" }) do
    SecureHandlerWrapScript(slot, ev, cycle, [[ control:RunAttribute("pack") ]])
    slot:HookScript(ev, function() FollowBg(); if ns.Show then ns.Show() end end)
  end
  petRows[i] = row
end
SecureHandlerSetFrameRef(cycle, "r5", rows[5].slot)
ns.FollowPetBg = FollowBg

function ns.BindRowAt(i) if rows[i] then rows[i]:Bind() end end
for i, row in ipairs(rows) do
  row.slot:HookScript("OnAttributeChanged", function(_, name) if name == "unit" then ns.BindRowAt(i) end end)
end
for _, row in ipairs(petRows) do
  row.slot:HookScript("OnAttributeChanged", function(_, name) if name == "unit" then row:Bind() end end)
end

-- exports
ns.box, ns.bg, ns.header, ns.rows, ns.petRows = box, bg, header, rows, petRows
ns.cells, ns.previewCells = cells, previewCells
