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

function ns.BindRowAt(i) if rows[i] then rows[i]:Bind() end end
for i, row in ipairs(rows) do
  row.slot:HookScript("OnAttributeChanged", function(_, name) if name == "unit" then ns.BindRowAt(i) end end)
end

-- exports
ns.box, ns.bg, ns.header, ns.rows = box, bg, header, rows
ns.cells, ns.previewCells = cells, previewCells
