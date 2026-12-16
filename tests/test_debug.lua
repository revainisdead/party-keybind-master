-- debug app: plain logic behind the checks
local H = require("harness")
local function Frame(name, parent)
  return { GetName = function() return name end, GetParent = function() return parent end }
end
H.group("debug")
H.test("Owner: the nearest named frame at or above, never UIParent", function()
  local ns = H.Load(nil)
  local ui = Frame("UIParent")
  local holder = Frame("SomeAddon_party1", ui)
  H.eq(ns.debug.Owner(Frame(nil, Frame(nil, holder))), "SomeAddon_party1")
  H.eq(ns.debug.Owner(holder), "SomeAddon_party1")
  H.eq(ns.debug.Owner(Frame(nil, ui)), "unnamed")
  H.eq(ns.debug.Owner(Frame(nil, nil)), "unnamed")
end)
