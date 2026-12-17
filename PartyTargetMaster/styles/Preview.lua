-- Party Target Master: styles app / pictures of the pointer:
--   ns.styles.NewPreview(parent, width)  a clean sample group of 5 (names and class colors only: TEST RAID is for the
--                                        rest), drawn by the same Row class as the real frames and marked the way your
--                                        settings mark things. Member 2 is your target. Used by the Designer.
--       p.frame: place it yourself; p.Draw() -> its height: call it when a setting changed
--   ns.styles.NewPicture(parent)         just the pointer you have now, pointing the way it does on screen. Used by the
--                                        Designer's button in the settings.
--       p.frame: place and size it yourself; p.Draw()
local _, ns = ...

local POINTER_ROOM = 36 -- room above and below the group for a party pointer
local FAKE = { { "Tankbear", "WARRIOR", 100 }, { "Leafy", "DRUID", 100 }, { "Frosty", "MAGE", 100 },
  { "Holymoly", "PRIEST", 100 }, { "Sneaky", "ROGUE", 100 } }
-- it's a picture: its parts never take the mouse (dragging or clicking there goes to what's behind it)
local function NoMouse(f)
  if f.EnableMouse then f:EnableMouse(false) end
  for _, c in ipairs({ f:GetChildren() }) do NoMouse(c) end
end

function ns.styles.NewPreview(parent, width)
  local area = CreateFrame("Frame", nil, parent)
  area:SetWidth(width)
  local abg = area:CreateTexture(nil, "BACKGROUND")
  abg:SetAllPoints()
  abg:SetColorTexture(0, 0, 0, 0.35)
  local group = CreateFrame("Frame", nil, area) -- the 5 rows
  local rows = {}
  for i = 1, 5 do rows[i] = ns.Row.New(CreateFrame("Frame", nil, group)) end
  -- the group's marks: the party pointer (Designer style) or the gold box around the group
  local pointer = ns.styles.NewMarker(area)
  pointer:SetFrameLevel(area:GetFrameLevel() + 20)
  local edges = {}
  for k = 1, 4 do
    edges[k] = area:CreateTexture(nil, "OVERLAY")
    edges[k]:SetSnapToPixelGrid(false); edges[k]:SetTexelSnappingBias(0)
  end
  edges[1]:SetPoint("TOPLEFT", group, -2, 2); edges[1]:SetPoint("TOPRIGHT", group, 2, 2); edges[1]:SetHeight(2)
  edges[2]:SetPoint("BOTTOMLEFT", group, -2, -2); edges[2]:SetPoint("BOTTOMRIGHT", group, 2, -2); edges[2]:SetHeight(2)
  edges[3]:SetPoint("TOPLEFT", group, -2, 2); edges[3]:SetPoint("BOTTOMLEFT", group, -2, -2); edges[3]:SetWidth(2)
  edges[4]:SetPoint("TOPRIGHT", group, 2, 2); edges[4]:SetPoint("BOTTOMRIGHT", group, 2, -2); edges[4]:SetWidth(2)
  NoMouse(area)

  local p = { frame = area, pointer = pointer, rows = rows }
  function p.Draw()
    local cw, ch = ns.CellW(), ns.CellH()
    local gh = 5 * (ch + 1) - 1
    local party = ns.Redesign()
    local areaH = gh + 2 * POINTER_ROOM
    area:SetHeight(areaH)
    group:SetSize(cw, gh)
    group:ClearAllPoints()
    -- room for the row pointer on its side (TARGET ARROW), else centered
    local x = math.floor((width - cw) / 2)
    if not party then x = ns.styles.Side() == "right" and 12 or (width - cw - 12) end
    group:SetPoint("TOPLEFT", area, "TOPLEFT", x, -POINTER_ROOM)
    for i, row in ipairs(rows) do
      row.slot:SetSize(cw, ch)
      row.slot:ClearAllPoints()
      row.slot:SetPoint("TOPLEFT", group, "TOPLEFT", 0, -(i - 1) * (ch + 1))
      pcall(function()
        row:Layout()
        row:Draw(nil, FAKE[i], i == 2, i)
        for _, part in ipairs({ row.threat, row.dispel, row.hpText, row.low }) do part:Hide() end -- nothing to report
      end)
    end
    local bc = ns.BOX_COLOR
    for _, t in ipairs(edges) do t:SetColorTexture(bc[1], bc[2], bc[3], 1); t:SetShown(not party) end
    if party then
      pcall(ns.styles.Shape, pointer, ns.styles.Current(), math.min(ch, 28), ns.TARGET_COLOR, ns.styles.GroupSide(), group)
    end
    pointer:SetShown(party)
    NoMouse(area)
    return areaH
  end
  return p
end

function ns.styles.NewPicture(parent)
  local area = CreateFrame("Frame", nil, parent)
  local target = CreateFrame("Frame", nil, area) -- what it would point at (not drawn)
  target:SetPoint("CENTER")
  local pointer = ns.styles.NewMarker(area)
  NoMouse(area)
  local p = { frame = area, pointer = pointer }
  function p.Draw()
    local st, party = ns.styles.Current(), ns.Redesign()
    local cw, ch = ns.CellW(), ns.CellH()
    target:SetSize(cw, ch)
    pcall(ns.styles.Shape, pointer, st, math.min(ch, 28), ns.TARGET_COLOR, party and ns.styles.GroupSide() or ns.styles.Side(), target)
    local w, h = cw + 8, ch + 8
    if st.place ~= "around" then -- in the middle (an "around" style stays around its target, which is there)
      pointer:ClearAllPoints()
      pointer:SetPoint("CENTER", area)
      w, h = pointer:GetWidth(), pointer:GetHeight()
    end
    if w > 0 and h > 0 then -- as big as fits, up to 2.5 times
      local s = math.min(2.5, area:GetWidth() / w, area:GetHeight() / h)
      pointer:SetScale(st.place == "around" and 1 or math.max(0.1, s))
    end
    pointer:Show()
  end
  return p
end
