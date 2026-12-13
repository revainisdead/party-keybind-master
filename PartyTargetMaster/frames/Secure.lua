-- Party Target Master: frames app / Secure (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)

local cycle = CreateFrame("Button", "PTMNext", UIParent, "SecureHandlerClickTemplate")
cycle:RegisterForClicks("AnyDown")

local buttons = {}
for i = 1, 5 do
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
  end
  self:SetAttribute("group", g)
]])

-- exports
ns.cycle, ns.buttons = cycle, buttons
