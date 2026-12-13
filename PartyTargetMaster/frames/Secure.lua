-- Party Target Master: frames app / Secure (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)

local cycle = CreateFrame("Button", "PTMNext", UIParent, "SecureHandlerClickTemplate")
cycle:RegisterForClicks("AnyDown")

local buttons = {}
-- PTM1-5 target the group's members; PTM6-10 the pets shown under them, in that order (see PACK)
for i = 1, 10 do
  local b = CreateFrame("Button", "PTM" .. i, UIParent, "SecureActionButtonTemplate")
  b:RegisterForClicks("AnyUp", "AnyDown")
  b:SetAttribute("type", "target")
  b:SetAttribute("useOnKeyDown", false) -- lets a "/click PTM1" macro work
  SecureHandlerSetFrameRef(cycle, "b" .. i, b)
  b:HookScript("PostClick", function()
    if S.testing then S.picked, S.pickedG = i, cycle:GetAttribute("group") or 1; ns.Show() end
  end)
  buttons[i] = b
end

-- Runs in the secure environment, so it works in combat
cycle:SetAttribute("_onclick", [[
  local g = self:GetAttribute("group") or 1
  local step = 1
  if button == "RightButton" then step = -1 end
  for n = 1, 8 do
    g = (g - 1 + step) % 8 + 1
    if self:GetAttribute("has" .. g) then break end
  end
  for i = 1, 5 do
    local u = self:GetAttribute("g" .. g .. "u" .. i)
    self:GetFrameRef("b" .. i):SetAttribute("unit", u)
    self:GetFrameRef("r" .. i):SetAttribute("unit", u) -- box rows follow, for mouseover
    local p = self:GetFrameRef("p" .. i) -- pet rows: their unit watch shows/hides them
    if p then p:SetAttribute("unit", self:GetAttribute("petsOn") and self:GetAttribute("g" .. g .. "p" .. i) or nil) end
  end
  self:SetAttribute("group", g)
  control:RunAttribute("pack")
]])

-- PACK: stack the shown pet rows under member 5, in member order, no gaps, and point PTM6-10 at
-- them in that order. Secure, so it runs in combat: on every group switch and whenever a pet row
-- shows or hides (a pet summoned or dying mid-fight; see Box.lua).
cycle:SetAttribute("pack", [[
  local h = self:GetAttribute("rowH") or 20
  local anchor = self:GetFrameRef("r5")
  local k = 0
  for i = 1, 5 do
    local p = self:GetFrameRef("p" .. i)
    -- a pet counts when its unit exists (the unit watch shows its row a moment later, and not at all
    -- while the box is hidden); TEST rows have no unit and are shown by hand
    local u = p and p:GetAttribute("unit")
    if p and ((u and UnitExists(u)) or (not u and p:IsShown())) then
      k = k + 1
      p:ClearAllPoints()
      p:SetPoint("TOP", anchor, "BOTTOM", 0, -4 - (k - 1) * h) -- a gap: pets sit apart from the group
      self:GetFrameRef("b" .. (5 + k)):SetAttribute("unit", p:GetAttribute("unit"))
    end
  end
  for j = k + 1, 5 do self:GetFrameRef("b" .. (5 + j)):SetAttribute("unit", nil) end
  self:SetAttribute("npets", k)
]])

-- exports
ns.cycle, ns.buttons = cycle, buttons
