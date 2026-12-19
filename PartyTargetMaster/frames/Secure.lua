-- Party Target Master: frames app / Secure (part of the addon; files share the "ns" table)
local _, ns = ...
local S = ns.S -- shared state (TEST mode, picks, container status, ...)

ns.frames = ns.frames or {}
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
    if S.testing then
      local g = cycle:GetAttribute("group") or 1
      S.picked, S.pickedG = ns.frames.Flip(#(ns.names[g] or {}), i, cycle:GetAttribute("reverse")), g -- the member key i targets
      ns.Show()
    end
  end)
  if i <= 5 then -- remember which party number you targeted (the group key keeps it; see SWITCH)
    b:SetAttribute("idx", i)
    -- re-read the roster first (someone may have joined or left mid-fight; see ROSTER), so the click
    -- targets whoever is member i of the group right now
    SecureHandlerWrapScript(b, "OnClick", cycle, [[
      control:RunAttribute("rescan")
      control:RunAttribute("picked", self:GetAttribute("idx"))
    ]])
  else -- pets: one may have been summoned or died since
    SecureHandlerWrapScript(b, "OnClick", cycle, [[ control:RunAttribute("rescan"); control:RunAttribute("pack") ]])
  end
  buttons[i] = b
end
-- FLIP: key k <-> member of group g. Normally the same number; with the Lab's reverse order (attribute
-- "reverse") key 1 is the bottom member of the group, key 2 the one above, and so on. Works both ways.
cycle:SetAttribute("flip", [[
  local g, i = ...
  if not self:GetAttribute("reverse") then return i end
  local n = 0
  for k = 1, 5 do if self:GetAttribute("g" .. g .. "u" .. k) then n = k end end
  return n + 1 - i
]])
-- PICKED: target key i was used: remember the key (the party number the group keys keep)
cycle:SetAttribute("picked", [[
  local i = ...
  self:SetAttribute("want", nil)
  local g = self:GetAttribute("group") or 1
  if not self:GetAttribute("g" .. g .. "u" .. control:RunAttribute("flip", g, i)) then return end -- an empty spot
  self:SetAttribute("lastIdx", i)
  self:SetAttribute("lastG", self:GetAttribute("group") or 1)
  self:SetAttribute("standIn", nil)
]])

-- SWITCH: the next / previous group (secure, so it works in combat). Returns the unit to target:
-- if your target is the party member you picked with PTM1-5 (still a friendly target), the member
-- with the same party number in the new group, so "party 2" stays "party 2" across groups. A group member
-- targeted another way in combat (number unknown here): the last number used, else 1.
cycle:SetAttribute("switch", [[
  local button = ...
  control:RunAttribute("scan")
  local g = self:GetAttribute("group") or 1
  local k = self:GetAttribute("lastIdx")
  -- still one of ours: friendly, or in your party / raid (out of range the game may not call a raid member
  -- friendly; enemies are never party or raid)
  if not SecureCmdOptionParse("[@target,exists,help] 1; [@target,party] 1; [@target,raid] 1") then k = nil
  elseif not (k and self:GetAttribute("lastG") == g) then
    if SecureCmdOptionParse("[@target,party] 1; [@target,raid] 1") then k = k or 1 else k = nil end
  end
  self:SetAttribute("want", nil)
  local step = 1
  if button == "RightButton" then step = -1 end
  for n = 1, 8 do
    g = (g - 1 + step) % 8 + 1
    if self:GetAttribute("has" .. g) then break end
  end
  control:RunAttribute("go", g)
  self:SetAttribute("standIn", nil)
  if not k then return end
  -- keep the party number with the group you're on now, even when this group is too small to have it: then
  -- its last member is the stand-in (party 5 picked, a 4-person group: party 4, then a full group: party 5 again)
  self:SetAttribute("lastG", g)
  for i = k, 1, -1 do
    local u = self:GetAttribute("g" .. g .. "u" .. control:RunAttribute("flip", g, i))
    if u then
      if i < k then self:SetAttribute("standIn", i) end
      return u
    end
  end
]])
-- GO: make group g the selected one (PTM1-5, the box rows and the pet rows point at its members)
cycle:SetAttribute("go", [[
  local g = ...
  for i = 1, 5 do
    local u = self:GetAttribute("g" .. g .. "u" .. i)
    -- target key i: member i, or the reverse-order member (FLIP); the box rows keep the group's own order
    self:GetFrameRef("b" .. i):SetAttribute("unit", self:GetAttribute("g" .. g .. "u" .. control:RunAttribute("flip", g, i)))
    self:GetFrameRef("r" .. i):SetAttribute("unit", u) -- box rows follow, for mouseover
    local p = self:GetFrameRef("p" .. i) -- pet rows: their unit watch shows/hides them
    if p then p:SetAttribute("unit", self:GetAttribute("petsOn") and self:GetAttribute("g" .. g .. "p" .. i) or nil) end
  end
  self:SetAttribute("group", g)
  control:RunAttribute("pack")
]])
-- FOLLOW: you clicked a raid cell (unit u): its group becomes the selected one, and the member is "picked"
-- (the group keys keep its party number). Secure, so clicking another group's member works in combat.
cycle:SetAttribute("follow", [[
  local u = ...
  if not u then return end
  control:RunAttribute("scan")
  for g = 1, 8 do
    for i = 1, 5 do
      if self:GetAttribute("g" .. g .. "u" .. i) == u then
        if g ~= (self:GetAttribute("group") or 1) then control:RunAttribute("go", g) end
        self:SetAttribute("lastIdx", control:RunAttribute("flip", g, i)) -- the key that targets them
        self:SetAttribute("lastG", g)
        self:SetAttribute("standIn", nil)
        self:SetAttribute("want", nil)
        return
      end
    end
  end
]])
-- ==================== ROSTER: who is in which group, kept right in combat ====================
-- The group lists (g<g>u<i>, has<g>) are written out of combat by Refresh. Mid-fight someone may join, leave
-- or be moved, and raid unit ids shift ("raid7" is someone else now). The game's own group headers re-sort
-- in combat, so a hidden copy of them (one per group, raid order, no mouse, never drawn) is the live roster:
-- SCAN reads it in the secure environment. It runs before every target key, group key and cell click, and
-- whenever a hidden cell's unit changes or it shows / hides, so the box rows follow too.
-- Off in TEST and with the Lab's "Me in spot 1" (that order is a name list fixed out of combat).
local roster = CreateFrame("Frame", "PTMRoster") -- no parent: it must stay "visible" while the UI is hidden (Alt-Z)
roster:SetSize(1, 1)
roster:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -50, 50)
roster:SetAlpha(0)
-- SCAN: rebuild g<g>u<i>, g<g>p<i> (the member's pet) and has<g> from the hidden headers
cycle:SetAttribute("scan", [[
  if not self:GetAttribute("scanOn") then return end
  for g = 1, 8 do
    local h = self:GetFrameRef("d" .. g)
    local n = 0
    if h and h:IsVisible() then
      local kids = newtable(h:GetChildren())
      for k = 1, 10 do
        local c = kids[k]
        if not c then break end
        local u = c:IsShown() and c:GetAttribute("unit")
        if u and n < 5 and UnitExists(u) then
          n = n + 1
          local p = "pet"
          if u ~= "player" then p = gsub(u, "^(%a+)(%d+)$", "%1pet%2") end
          self:SetAttribute("g" .. g .. "u" .. n, u)
          self:SetAttribute("g" .. g .. "p" .. n, p)
        end
      end
    end
    for i = n + 1, 5 do
      self:SetAttribute("g" .. g .. "u" .. i, nil)
      self:SetAttribute("g" .. g .. "p" .. i, nil)
    end
    self:SetAttribute("has" .. g, n > 0)
  end
]])
-- RESCAN: scan, then point PTM1-5 and the rows at the selected group again (or the first group left,
-- if yours emptied). Headers update one by one, so your group can look empty for a moment while raid ids
-- shift: "want" remembers it, and the next RESCAN goes back if it has members after all.
cycle:SetAttribute("rescan", [[
  if not self:GetAttribute("scanOn") then return end
  control:RunAttribute("scan")
  local g = self:GetAttribute("group") or 1
  local want = self:GetAttribute("want")
  if want and self:GetAttribute("has" .. want) then
    g = want
    self:SetAttribute("want", nil)
  elseif not self:GetAttribute("has" .. g) then
    if not want then self:SetAttribute("want", g) end
    for gg = 1, 8 do
      if self:GetAttribute("has" .. gg) then g = gg; break end
    end
  end
  control:RunAttribute("go", g)
]])

-- AIM: your target changed some other way (a macro like /target focus, another frame), in combat too. Secure
-- code can't ask who the target is, but it can ask whether it's in your own group ("mine") or elsewhere in
-- the raid ("other"). With two groups that names the group; with more, "other" could be any of them, so it
-- waits for the end of the fight (FollowTarget, which knows exactly who it is). The party number isn't known
-- here either: the group keys go on with the last one.
-- Returns true to be asked again (a few times a second, while a group member is targeted): the answer can stay
-- the same while the target changes ("other" for you and for the other group). Only when the game doesn't count
-- you as "other" (selfAim); else targeting yourself would keep pulling you to the other group.
cycle:SetAttribute("aim", [[
  local where = ...
  if (where ~= "mine" and where ~= "other") or not self:GetAttribute("scanOn") then return end
  local selfAim = self:GetAttribute("selfAim")
  local live = selfAim == "none" -- checked out of combat, in a raid (Refresh)
  local cur = self:GetAttribute("group") or 1
  -- TRUST: the game's "your party" answers are checked right now, member by member: the target conditional must
  -- agree with UnitPlayerOrPetInParty for everyone (one exception allowed: you, answering like selfAim), and the
  -- party must be one group. Sometimes (members far away, it seems) the game counts the whole raid as your party:
  -- following that would pull every group key back to one group, so then this does nothing, just this time.
  local mine, other, others, me, odd = nil, nil, 0, nil, false
  for g = 1, 8 do
    if self:GetAttribute("has" .. g) then
      local party, out = false, nil
      for i = 1, 5 do
        local u = self:GetAttribute("g" .. g .. "u" .. i)
        if u then
          local inParty = UnitPlayerOrPetInParty(u)
          local said = SecureCmdOptionParse("[@" .. u .. ",party] mine; [@" .. u .. ",raid] other; none")
          local want = "other"
          if inParty then want = "mine" end
          if said ~= want then
            if odd or said ~= selfAim then return live end
            odd = true
          end
          if inParty then party = true else out = i end
        end
      end
      if party then
        if mine then return live end -- your party in two groups: not a real answer
        mine, me = g, out
      else other, others = g, others + 1 end
    end
  end
  if not mine then return live end
  -- me: the game may not count you as in your own party. You just picked yourself: that's no other group
  if not live and where == "other" and me and cur == mine and self:GetAttribute("lastG") == mine and self:GetAttribute("lastIdx") == control:RunAttribute("flip", mine, me) then return end
  local g = mine
  if where == "other" then g = others == 1 and other or nil end
  if not g or g == cur then return live end
  control:RunAttribute("go", g)
  self:SetAttribute("lastG", g)
  self:SetAttribute("standIn", nil)
  self:SetAttribute("want", nil)
  return live
]])
local aim = CreateFrame("Frame", "PTMAim", UIParent, "SecureHandlerBaseTemplate")
SecureHandlerWrapScript(aim, "OnAttributeChanged", cycle, [[
  if name == "aim" and value and value ~= "again" and control:RunAttribute("aim", value) then
    self:SetAttribute("aim", "again") -- the driver writes the answer again at its next look
  end
]])
RegisterAttributeDriver(aim, "aim", "[@target,noexists] none; [@target,party] mine; [@target,raid] other; none")

-- The hidden headers come after SCAN / RESCAN: showing one fills its cells at once, and their wraps run RESCAN
local rosterHeaders = {}
for g = 1, 8 do
  local h = CreateFrame("Frame", "PTMRoster" .. g, roster, "SecureGroupHeaderTemplate")
  h:SetAttribute("template", "SecureUnitButtonTemplate")
  h:SetAttribute("groupFilter", tostring(g))
  h:SetAttribute("showRaid", true)
  if g == 1 then -- not in a raid: group 1 is you and your party (or just you)
    h:SetAttribute("showParty", true)
    h:SetAttribute("showPlayer", true)
    h:SetAttribute("showSolo", true)
  end
  h:SetAttribute("sortMethod", "INDEX")
  h:SetAttribute("point", "TOP")
  h:SetAttribute("initialConfigFunction", [[
    self:SetWidth(1)
    self:SetHeight(1)
    self:GetParent():CallMethod("PTMInitRoster", self:GetName())
  ]])
  h.PTMInitRoster = function(_, name)
    local c = _G[name]
    if not c or InCombatLockdown() then return end -- made mid-fight: the key clicks still re-read the roster
    c:EnableMouse(false)
    SecureHandlerWrapScript(c, "OnShow", cycle, [[ control:RunAttribute("rescan") ]])
    SecureHandlerWrapScript(c, "OnHide", cycle, [[ control:RunAttribute("rescan") ]])
    pcall(SecureHandlerWrapScript, c, "OnAttributeChanged", cycle,
      [[ if name == "unit" then control:RunAttribute("rescan") end ]])
  end
  SecureHandlerSetFrameRef(cycle, "d" .. g, h)
  h:Show()
  rosterHeaders[g] = h
end
-- Pre-create every hidden cell out of combat (5 per group), so their scripts are wrapped
function ns.frames.PrepareRoster()
  if InCombatLockdown() then return end
  for _, h in ipairs(rosterHeaders) do
    h:SetAttribute("startingIndex", -4)
    h:SetAttribute("startingIndex", 1)
  end
end
-- /click PTMNext (and the old binding target): switches only
cycle:SetAttribute("_onclick", [[ control:RunAttribute("switch", button) ]])

-- The group keys click this button: it switches the group, then targets the same party number there
-- (a secure action button; the wrap sets its unit right before the click's action runs).
local switch = CreateFrame("Button", "PTMSwitch", UIParent, "SecureActionButtonTemplate")
switch:RegisterForClicks("AnyDown")
switch:SetAttribute("useOnKeyDown", true)
SecureHandlerWrapScript(switch, "OnClick", cycle, [[
  local u = control:RunAttribute("switch", button)
  if u then
    self:SetAttribute("type", "target")
    self:SetAttribute("unit", u)
  else
    self:SetAttribute("type", nil)
  end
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

-- Key i <-> member in a group of n: the same number, or reversed (Lab: key 1 = the bottom member). Plain logic.
function ns.frames.Flip(n, i, reverse) if reverse then return n + 1 - i end return i end
-- Members in group g, as the secure lists hold them
local function Count(g)
  local n = 0
  for k = 1, 5 do if cycle:GetAttribute("g" .. g .. "u" .. k) then n = k end end
  return n
end
-- Where a unit sits in the groups: group g, party number i (or nil). unitAt(g, i) gives the unit there,
-- same(u) says whether u is the one we look for. Plain logic (unit tested).
ns.frames = ns.frames or {}
function ns.frames.FindMember(unitAt, same)
  for g = 1, 8 do
    for i = 1, 5 do
      local u = unitAt(g, i)
      if u and same(u) then return g, i end
    end
  end
end
-- Your target changed some other way (a macro, focus, another frame): out of combat, select its group too
-- and pick it, like a click on its cell. In combat addon code can't change the secure buttons: AIM does what it
-- can right away, and this runs when the fight ends.
function ns.frames.FollowTarget()
  if S.testing then return end
  if InCombatLockdown() then S.followLater = true; return end
  S.followLater = false
  local ok, g, i = pcall(ns.frames.FindMember, function(gg, ii) return cycle:GetAttribute("g" .. gg .. "u" .. ii) end,
    function(u) local same = UnitIsUnit(u, "target"); return ns.Plain(same) and same end)
  if not (ok and g) then
    if ok and UnitExists("target") then cycle:SetAttribute("lastG", nil) end -- someone outside the group
    return
  end
  i = ns.frames.Flip(Count(g), i, cycle:GetAttribute("reverse")) -- the key that targets them (as FLIP sees it)
  -- the group key just put you on a stand-in (group too small for your party number): keep the number
  if g == cycle:GetAttribute("lastG") and i == cycle:GetAttribute("standIn") then return end
  cycle:SetAttribute("standIn", nil)
  cycle:SetAttribute("lastIdx", i)
  cycle:SetAttribute("lastG", g)
  if g ~= (cycle:GetAttribute("group") or 1) then
    cycle:SetAttribute("group", g)
    ns.Refresh() -- points PTM1-5 and the rows at the new group
  end
end

-- exports
ns.cycle, ns.buttons, ns.switch, ns.frames.aim = cycle, buttons, switch, aim
