-- Events.lua: the game's party / raid frames are hidden while ours show, and come back only in Edit Mode
local H = require("harness")
local function World(mode)
  local w = { calls = {}, editing = false, combat = false }
  local UI = H.Mock("UIParent")
  local function Frame(parent)
    local f = H.Mock("frame")
    local st = { parent = parent, shown = true, scale = 1, alpha = 1 }
    rawset(f, "st", st)
    rawset(f, "GetParent", function() return st.parent end)
    rawset(f, "SetParent", function(_, p) st.parent = p end)
    rawset(f, "Show", function() st.shown = true end)
    rawset(f, "Hide", function() st.shown = false end)
    rawset(f, "GetScale", function() return st.scale end)
    rawset(f, "SetScale", function(_, v) st.scale = v end)
    rawset(f, "SetAlpha", function(_, v) st.alpha = v end)
    rawset(f, "PartyMemberFramePool", false)
    return f
  end
  w.party = Frame(UI)
  w.compact = Frame(w.party)
  w.container, w.manager = Frame(UI), Frame(UI)
  w.ui = UI
  w.ns, w.env = H.Load({ blizzHide = mode }, {
    UIParent = UI, PartyFrame = w.party, CompactPartyFrame = w.compact,
    CompactRaidFrameManager = w.manager, CompactRaidFrameContainer = w.container,
    PartyMemberFrame1 = false, PartyMemberFrame2 = false, PartyMemberFrame3 = false, PartyMemberFrame4 = false,
    InCombatLockdown = function() return w.combat end,
    EditModeManagerFrame = { IsEditModeActive = function() return w.editing end },
    EventRegistry = { RegisterCallback = function(_, event, f) w.calls[event] = f end },
  })
  function w.enter() w.editing = true; w.calls["EditMode.Enter"]() end
  function w.exit() w.editing = false; w.calls["EditMode.Exit"]() end
  function w.hiddenParty() return w.party.st.parent ~= UI and not w.party.st.shown end
  return w
end
H.group("Blizzard frames")
H.test("hidden in play, back in Edit Mode, hidden again after (more than once)", function()
  local w = World("both")
  w.ns.HideBlizzard()
  H.ok(w.hiddenParty(), "party hidden"); H.eq(w.container.st.alpha, 0)
  for _ = 1, 2 do
    w.enter()
    H.eq(w.party.st.parent, w.ui); H.ok(w.party.st.shown); H.eq(w.compact.st.parent, w.party)
    H.eq(w.container.st.alpha, 1); H.eq(w.container.st.scale, 1)
    w.ns.HideBlizzard() -- something asks to hide while Edit Mode is open
    H.eq(w.party.st.parent, w.ui, "stays while editing")
    w.exit()
    H.ok(w.hiddenParty(), "hidden again"); H.eq(w.container.st.alpha, 0); H.eq(w.container.st.scale, 0.001)
  end
end)
H.test("a fight when Edit Mode closes: secure frames are left alone until it ends", function()
  local w = World("both")
  w.ns.HideBlizzard(); w.enter()
  w.combat = true; w.exit(); H.eq(w.party.st.parent, w.ui)
  w.combat = false; w.ns.HideBlizzard(); H.ok(w.hiddenParty())
end)
H.test("KEEP: Edit Mode changes nothing", function()
  local w = World("keep")
  w.ns.HideBlizzard(); w.enter(); w.exit()
  H.eq(w.party.st.parent, w.ui); H.ok(w.party.st.shown); H.eq(w.container.st.alpha, 1)
end)
H.test("HIDE ALL, then KEEP while Edit Mode is open: what we hid hides again (it needs a /reload)", function()
  local w = World("both")
  w.ns.HideBlizzard(); w.enter()
  w.env.PTM_DB.blizzHide = "keep"; w.exit()
  H.ok(w.hiddenParty(), "party"); H.eq(w.container.st.alpha, 0, "raid")
end)
H.test("KEEP, then HIDE ALL while Edit Mode is open: hidden when it closes", function()
  local w = World("keep")
  w.ns.HideBlizzard(); w.enter()
  w.env.PTM_DB.blizzHide = "both"; w.exit()
  H.ok(w.hiddenParty(), "party"); H.eq(w.container.st.alpha, 0, "raid")
end)
