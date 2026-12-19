-- frames app: the group switch itself (the secure snippets in frames/Secure.lua), run as plain Lua
local H = require("harness")
local ns_AimWorks = H.Load().frames.AimWorks
-- The addon with real attributes on its frames; sizes = members per group; target = who you have targeted
local function World(sizes)
  local w = {}
  local ns = H.Load(nil, {
    CreateFrame = function()
      local f, at = H.Mock("CreateFrame"), {}
      rawset(f, "SetAttribute", function(_, k, v) at[k] = v end)
      rawset(f, "GetAttribute", function(_, k) return at[k] end)
      return f
    end,
    UnitIsUnit = function(a, b) return b == "target" and a == w.target end,
  })
  local cycle, control = ns.cycle, {}
  rawset(cycle, "GetFrameRef", function() return H.Mock("ref") end)
  function control.RunAttribute(_, name, ...)
    local f = assert(loadstring(cycle:GetAttribute(name), name))
    setfenv(f, setmetatable({ self = cycle, control = control, SecureCmdOptionParse = function(q)
        if q:find("party") then return (w.target or ""):find("^raid") and "1" or nil end
        return w.target and w.target ~= "boss1" and "1" or nil
      end,
      UnitPlayerOrPetInParty = function(u) return w.party and w.party[u] or false end,
      UnitExists = function(u) return u ~= nil end }, { __index = _G }))
    return f(...)
  end
  local n = 0
  for g = 1, 8 do
    for i = 1, sizes[g] or 0 do n = n + 1; cycle:SetAttribute("g" .. g .. "u" .. i, "raid" .. n) end
    cycle:SetAttribute("has" .. g, (sizes[g] or 0) > 0)
  end
  cycle:SetAttribute("group", 1)
  cycle:SetAttribute("scan", "") -- the group lists are filled by hand here
  cycle:SetAttribute("scanOn", true)
  cycle:SetAttribute("aimOk", true) -- a client whose "your party" answers are right (see AimWorks)
  w.cycle, w.control = cycle, control
  function w.group() return cycle:GetAttribute("group") end
  -- your own group is g; you are its member i. selfCounts: does the game say you're in your own party?
  function w.own(g, i, selfCounts)
    w.party = {}
    for k = 1, 5 do local u = w.unit(g, k); if u and (k ~= i or selfCounts) then w.party[u] = true end end
  end
  function w.macro(g, i) -- /target someone in combat: only the secure AIM sees it
    w.target = w.unit(g, i)
    control:RunAttribute("aim", w.party[w.target] and "mine" or "other")
  end
  function w.unit(g, i) return cycle:GetAttribute("g" .. g .. "u" .. i) end
  function w.pick(i) -- a PTM1-5 key
    control:RunAttribute("picked", i)
    w.target = w.unit(cycle:GetAttribute("group"), i)
    ns.frames.FollowTarget()
  end
  function w.switch(button, inCombat) -- a group key: the target moves when the switch names a unit
    local u = control:RunAttribute("switch", button or "LeftButton")
    if u then w.target = u; if not inCombat then ns.frames.FollowTarget() end end
  end
  return w
end
H.group("group switch")
H.test("the party number is kept, both ways", function()
  local w = World({ 5, 5 })
  w.pick(2); w.switch(); H.eq(w.target, w.unit(2, 2))
  w.switch("RightButton"); H.eq(w.target, w.unit(1, 2))
end)
H.test("5 people, then 4: party 5 moves to the last member, and is party 5 again in a full group", function()
  for _, combat in ipairs({ false, true }) do
    local w = World({ 5, 4 })
    w.pick(5)
    w.switch(nil, combat); H.eq(w.target, w.unit(2, 4), "last member")
    w.switch("RightButton", combat); H.eq(w.target, w.unit(1, 5), "party 5 again")
  end
end)
H.test("picking someone yourself in the small group replaces the remembered number", function()
  local w = World({ 5, 4 })
  w.pick(5); w.switch(); w.pick(4)
  w.switch(); H.eq(w.target, w.unit(1, 4))
end)
H.test("a target you didn't pick from the group stays", function()
  local w = World({ 5, 4 })
  w.target = "boss1"; w.switch(); H.eq(w.target, "boss1")
end)
H.test("in combat, a target macro moves the selected group too (two groups), both ways", function()
  for _, selfCounts in ipairs({ true, false }) do
    for own = 1, 2 do
      local w = World({ 5, 5 })
      w.own(own, 1, selfCounts)
      w.pick(2)
      w.macro(2, 4); H.eq(w.group(), 2, "to group 2")
      w.macro(1, 3); H.eq(w.group(), 1, "back to group 1")
      w.switch(nil, true); H.eq(w.target, w.unit(2, 2), "the group key still moves your target")
    end
  end
end)
H.test("in combat, picking yourself with a target key never jumps to the other group", function()
  local w = World({ 5, 5 })
  w.own(1, 3, false)
  w.pick(3); w.macro(1, 3); H.eq(w.group(), 1)
end)
H.test("in combat with three groups: back to your own group, no guessing between the others", function()
  local w = World({ 5, 5, 5 })
  w.own(1, 1, true)
  w.macro(2, 4); H.eq(w.group(), 1)
  w.switch(nil, true); H.eq(w.group(), 2)
  w.macro(1, 2); H.eq(w.group(), 1)
end)
H.test("in combat: yourself, then a focus macro in the other group; and the key moves a macro target", function()
  local w = World({ 5, 5 })
  w.own(2, 3, false) -- the game says "other" for group 1 and nothing for yourself
  w.cycle:SetAttribute("selfAim", "none")
  w.macro(1, 4); H.eq(w.group(), 1)
  w.cycle:SetAttribute("group", 2)
  H.eq(w.control:RunAttribute("aim", "other"), true, "asked again"); H.eq(w.group(), 1, "same answer still follows")
  w.switch(nil, true); H.eq(w.target, w.unit(2, 1), "no number known: party 1")
end)
H.test("an empty spot's key doesn't change the remembered number", function()
  local w = World({ 4, 5 })
  w.pick(2); w.control:RunAttribute("picked", 5); w.switch(); H.eq(w.target, w.unit(2, 2))
end)
H.test("your group looks empty for a moment (raid ids shifting): back to it", function()
  local w = World({ 5, 5, 1 })
  w.cycle:SetAttribute("group", 3)
  w.cycle:SetAttribute("has3", false); w.control:RunAttribute("rescan"); H.eq(w.group(), 1)
  w.cycle:SetAttribute("has3", true); w.control:RunAttribute("rescan"); H.eq(w.group(), 3)
  w.cycle:SetAttribute("has3", false); w.control:RunAttribute("rescan"); w.pick(2)
  w.cycle:SetAttribute("has3", true); w.control:RunAttribute("rescan"); H.eq(w.group(), 1, "you moved on yourself")
end)
H.test("the game counts the whole raid as your party: a target never pulls the group back (keys and 1-5 stay put)", function()
  local w = World({ 5, 5 })
  w.cycle:SetAttribute("aimOk", nil) -- AimWorks said no (checked out of combat, in Refresh)
  w.cycle:SetAttribute("selfAim", "none")
  w.party = {}; for g = 1, 2 do for i = 1, 5 do w.party[w.unit(g, i)] = true end end
  w.cycle:SetAttribute("group", 2)
  w.switch(nil, true); H.eq(w.group(), 1, "the key moved you to group 1")
  H.eq(w.control:RunAttribute("aim", "mine"), nil, "not asked again"); H.eq(w.group(), 1, "still group 1")
  w.control:RunAttribute("picked", 1); w.control:RunAttribute("aim", "mine"); H.eq(w.group(), 1, "key 1 targets group 1")
end)
H.group("AimWorks: can AIM trust the game's party answers")
local G = { { "raid1", "raid2", "raid3" }, { "raid4", "raid5" } }
local function me(u) return u == "raid1" end
local function In(set) return function(u) return set[u] or false end end
local function Cond(set) return function(u) return set[u] and "mine" or "other" end end
H.test("right answers: yes (you yourself may count either way)", function()
  local own = { raid2 = true, raid3 = true }
  H.eq(ns_AimWorks(G, Cond(own), In(own), me), true)
  local own2 = { raid1 = true, raid2 = true, raid3 = true }
  H.eq(ns_AimWorks(G, Cond(own2), In({ raid2 = true, raid3 = true }), me), true)
end)
H.test("the whole raid counted as your party: no", function()
  local all = { raid1 = true, raid2 = true, raid3 = true, raid4 = true, raid5 = true }
  H.eq(ns_AimWorks(G, Cond(all), In(all), me), false)
end)
H.test("the conditional and the unit check disagree: no", function()
  local own = { raid2 = true, raid3 = true }
  H.eq(ns_AimWorks(G, Cond({ raid2 = true, raid3 = true, raid4 = true }), In(own), me), false)
  H.eq(ns_AimWorks(G, function() return "none" end, In(own), me), false)
end)
H.test("nobody counted as your party: no", function()
  H.eq(ns_AimWorks(G, Cond({}), In({}), me), false)
end)
