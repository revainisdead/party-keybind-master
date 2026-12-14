-- Party Target Master: frames app / Marker (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)
local buttons, PointerStyle = ns.buttons, ns.PointerStyle

-- Green box / arrow around the selected group's Grid2 frames
local marker = CreateFrame("Frame", nil, UIParent)
marker:SetFrameStrata("HIGH")
marker:Hide()
local edges = {}
for k = 1, 4 do
  edges[k] = marker:CreateTexture(nil, "OVERLAY")
  edges[k]:SetColorTexture(1, 0.82, 0, 1) -- gold: green means "your target" in this addon
end
edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(2)
edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(2)
edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(2)
edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(2)
-- Arrow (ARROW style): small, just right of the group, pointing left at it (Blizzard's green
-- down-arrow, turned). Placed in UpdateMarker.
local arrow = marker:CreateTexture(nil, "OVERLAY")
arrow:SetTexture("Interface\\BUTTONS\\UI-MicroStream-Yellow")
arrow:SetSize(14, 14) -- small: it sits in the gap next to the group

local function SameUnit(a, b)
  if a == b then return true end
  local ok, r = pcall(function() return UnitIsUnit(a, b) == true end)
  return ok and r
end

local function UpdateMarker()
  local mode = PointerStyle()
  local frames = Grid2Frame and Grid2Frame.activatedFrames
  if mode == "off" or not frames then return marker:Hide() end
  local units = {}
  if S.testing then
    units = { "player", "party1", "party2", "party3", "party4" } -- fake groups have no real units
  else
    for i = 1, 5 do units[#units + 1] = buttons[i]:GetAttribute("unit") end
  end
  local l, r, t, b
  local ps = UIParent:GetEffectiveScale()
  for frame, fu in pairs(frames) do
    if fu and frame:IsVisible() and frame:GetLeft() then
      for _, u in ipairs(units) do
        if SameUnit(fu, u) then
          local k = frame:GetEffectiveScale() / ps
          local fl, fr, ft, fb = frame:GetLeft() * k, frame:GetRight() * k, frame:GetTop() * k, frame:GetBottom() * k
          l = l and math.min(l, fl) or fl
          r = r and math.max(r, fr) or fr
          t = t and math.max(t, ft) or ft
          b = b and math.min(b, fb) or fb
          break
        end
      end
    end
  end
  if not l then return marker:Hide() end
  marker:ClearAllPoints()
  marker:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 3, b - 3)
  marker:SetSize(r - l + 6, t - b + 6)
  local bc = ns.BOX_COLOR -- color key "box"
  for _, e in ipairs(edges) do e:SetColorTexture(bc[1], bc[2], bc[3], 1); e:SetShown(mode == "box") end
  -- arrow: small, in the gap just right of this group, pointing left at it
  arrow:ClearAllPoints()
  arrow:SetRotation(-math.pi / 2)
  arrow:SetPoint("LEFT", marker, "RIGHT", -3, 0) -- touching the group's right edge
  arrow:SetShown(mode == "arrow")
  marker:Show()
end

-- exports
ns.UpdateMarker = UpdateMarker
