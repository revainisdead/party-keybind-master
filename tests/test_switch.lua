-- frames app: the group switch itself (the secure snippets in frames/Secure.lua), run as plain Lua
local H = require("harness")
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
        local u = q:match("^%[@(raid%d+),party%]") -- AIM's trust check: what the game says about each member
        if u then
          if w.said then return w.said(u) end
          if u == w.me then return cycle:GetAttribute("selfAim") == "none" and "none" or "other" end
          return w.party and w.party[u] and "mine" or "other"
        end
        -- the target's conditions; w.far: raid members out of range, which the game doesn't call friendly
        local t = w.target
        for clause in (q .. ";"):gmatch("%s*(.-)%s*;") do
          local conds, value = clause:match("^%[(.-)%]%s*(.*)$")
          if conds then
            local ok = true
            for c in conds:gmatch("[^,]+") do
              if c == "exists" then ok = ok and t ~= nil
              elseif c == "help" then ok = ok and t ~= nil and t ~= "boss1" and not (w.far and w.far[t])
              elseif c == "party" or c == "raid" then ok = ok and (t or ""):find("^raid") ~= nil
              elseif c ~= "@target" then error("condition not in this test: " .. c) end
            end
            if ok then return value end
          end
        end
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
  w.cycle, w.control = cycle, control
  function w.group() return cycle:GetAttribute("group") end
  -- your own group is g; you are its member i. selfCounts: does the game say you're in your own party?
  function w.own(g, i, selfCounts)
    w.party, w.me = {}, not selfCounts and w.unit(g, i) or nil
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
H.test("the game counts the whole raid as your party (members far away): a target never pulls the group back", function()
  local w = World({ 5, 5 })
  w.own(2, 1, true)
  w.cycle:SetAttribute("selfAim", "none")
  w.party = {}; for g = 1, 2 do for i = 1, 5 do w.party[w.unit(g, i)] = true end end
  w.switch(nil, true); H.eq(w.group(), 2, "the key moved you to group 2")
  w.switch(nil, true); H.eq(w.group(), 1, "and back to group 1")
  w.control:RunAttribute("aim", "mine"); H.eq(w.group(), 1, "still group 1")
  w.control:RunAttribute("picked", 1); w.control:RunAttribute("aim", "mine"); H.eq(w.group(), 1, "key 1 targets group 1")
  w.own(2, 1, true) -- everyone close again: right answers, the follow works again
  w.macro(2, 3); H.eq(w.group(), 2, "follows again")
end)
H.test("the target conditional and the party check disagree: the group stays", function()
  local w = World({ 5, 5 })
  w.own(1, 1, true)
  w.said = function(u) return "mine" end -- the conditional calls everyone your party, the party check doesn't
  w.macro(2, 3); H.eq(w.group(), 1)
  w.said = nil
  w.macro(2, 3); H.eq(w.group(), 2, "right answers again: follows")
end)
H.group("target follow: trusting the game's party answers (checked live, member by member)")
H.test("small groups (3 and 2): right answers, it follows both ways", function()
  local w = World({ 3, 2 })
  w.own(1, 1, true)
  w.macro(2, 2); H.eq(w.group(), 2, "to group 2")
  w.macro(1, 3); H.eq(w.group(), 1, "back to group 1")
end)
H.test("one wrong member is enough to stay put; yourself is the one exception, and only once", function()
  local w = World({ 5, 5 })
  w.own(1, 2, false) -- you are member 2 of group 1; the game doesn't count you
  w.cycle:SetAttribute("selfAim", "none")
  w.said = function(u)
    if u == w.unit(1, 2) then return "none" end -- you: answers like selfAim, allowed
    return w.party[u] and "mine" or "other"
  end
  w.macro(2, 3); H.eq(w.group(), 2, "your own odd answer is fine")
  local said = w.said
  w.said = function(u) if u == w.unit(2, 4) then return "none" end return said(u) end -- a second odd answer
  w.macro(1, 4); H.eq(w.group(), 2, "two odd answers: stays")
  w.said = function(u) if u == w.unit(2, 4) then return "mine" end return said(u) end -- someone else odd
  w.macro(1, 4); H.eq(w.group(), 2, "another member counted wrong: stays")
end)
H.test("an odd answer that isn't what you'd answer is not taken for you", function()
  local w = World({ 5, 5 })
  w.own(1, 1, true)
  w.cycle:SetAttribute("selfAim", "mine")
  w.said = function(u) if u == w.unit(2, 1) then return "none" end return w.party[u] and "mine" or "other" end
  w.macro(2, 3); H.eq(w.group(), 1)
end)
H.test("bad answers in a live check: it keeps asking, and follows once they're right, with no new target", function()
  local w = World({ 5, 5 })
  w.own(1, 1, true)
  w.cycle:SetAttribute("selfAim", "none")
  w.target = w.unit(2, 3)
  w.said = function() return "mine" end
  H.eq(w.control:RunAttribute("aim", "other"), true, "asked again"); H.eq(w.group(), 1, "stays")
  w.said = nil
  H.eq(w.control:RunAttribute("aim", "other"), true, "asked again"); H.eq(w.group(), 2, "now follows")
end)
H.test("only your group in the raid: nothing to follow to", function()
  local w = World({ 4 })
  w.own(1, 1, true)
  w.control:RunAttribute("aim", "other"); H.eq(w.group(), 1)
end)
H.test("nobody counted as your party: stays (every key still works)", function()
  local w = World({ 5, 5 })
  w.party = {}
  w.cycle:SetAttribute("group", 2)
  w.control:RunAttribute("aim", "mine"); H.eq(w.group(), 2)
  w.switch(nil, true); H.eq(w.group(), 1, "the group key still moves")
end)
H.test("out of range (the game doesn't call them friendly): the group key still keeps the party number", function()
  for _, combat in ipairs({ false, true }) do
    local w = World({ 5, 5 })
    w.far = {}; for g = 1, 2 do for i = 1, 5 do w.far[w.unit(g, i)] = true end end
    w.pick(3)
    w.switch(nil, combat); H.eq(w.target, w.unit(2, 3), "party 3 in group 2")
    w.switch("RightButton", combat); H.eq(w.target, w.unit(1, 3), "and back")
  end
end)
H.test("an enemy target still stays when you switch groups", function()
  local w = World({ 5, 5 })
  w.pick(2); w.target = "boss1"
  w.switch(); H.eq(w.target, "boss1"); H.eq(w.group(), 2)
end)
H.group("Lab: reverse target order")
H.test("key 1 is the bottom member; the group key keeps the key number (smaller groups too)", function()
  local w = World({ 5, 4 })
  w.cycle:SetAttribute("reverse", true)
  local function Pick(i) -- a target key: the unit it targets
    w.control:RunAttribute("picked", i)
    local g = w.cycle:GetAttribute("group")
    return w.unit(g, w.control:RunAttribute("flip", g, i))
  end
  H.eq(Pick(1), w.unit(1, 5), "key 1: the bottom member")
  H.eq(Pick(5), w.unit(1, 1), "key 5: the top")
  w.target = Pick(2) -- member 4 of group 1
  w.switch(); H.eq(w.target, w.unit(2, 3), "key 2 in a group of 4: member 3")
  w.switch("RightButton"); H.eq(w.target, w.unit(1, 4), "and back")
  w.target = Pick(5)
  w.switch(); H.eq(w.target, w.unit(2, 1), "key 5 in a group of 4: its stand-in, key 4 (the top member)")
end)
H.test("off: the same numbers as always", function()
  local w = World({ 5, 4 })
  H.eq(w.control:RunAttribute("flip", 1, 2), 2)
  local ns = H.Load(nil)
  H.eq(ns.frames.Flip(4, 1, true), 4); H.eq(ns.frames.Flip(4, 1, false), 1); H.eq(ns.frames.Flip(5, 5, true), 1)
end)
