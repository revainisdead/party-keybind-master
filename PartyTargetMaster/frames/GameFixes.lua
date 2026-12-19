-- Party Target Master: frames app / fixes for the game's own hunter frames: the hawk timers (TotemFrame) back on
-- screen (a game bug; on for hunters by default), and the pet happiness icon moved above the pet frame (Lab, off).
local _, ns = ...

-- Hawk timers: the game draws Beast Mastery's hawk circles in TotemFrame, inside the player frame's managed layout
-- container (PlayerBottomManagedFrameContainer). After the pet frame is moved in Edit Mode they vanish, though
-- TotemFrame is shown with a normal size and spot; the cause inside the container is unknown. Parenting TotemFrame
-- to UIParent, under the player frame, brings them back. The game undoes it, so it's put back on entering the world,
-- when totems change, on leaving Edit Mode, and whenever the game moves the frame.
-- Pet happiness: PetFrameHappiness (the face beside the pet frame) anchored above the pet frame instead, so the pet
-- frame can stay where it is without covering the target's debuffs.
local orig = {} -- frame -> how the game had it (parent, points): put back when the fix is turned off
local busy = {} -- frame -> true while we move it ourselves (our own SetPoint fires the hook too)
local waiting -- a move asked for in combat on a protected frame: done when the fight ends

-- Never move a protected frame in combat (that's the game's to do; forcing it causes errors): wait for the fight's end
local function Locked(f) return InCombatLockdown() and f.IsProtected and f:IsProtected() end
local function Remember(f)
  if orig[f] then return end
  local o = { parent = f:GetParent(), points = {} }
  for i = 1, f:GetNumPoints() do
    local p, rel, rp, x, y = f:GetPoint(i)
    o.points[i] = { p, rel, rp, x, y }
  end
  orig[f] = o
end
local function Place(f, parent, point, rel, relPoint, x, y)
  if Locked(f) then waiting = true; return end
  Remember(f)
  busy[f] = true
  if parent and f:GetParent() ~= parent then f:SetParent(parent) end
  f:ClearAllPoints()
  f:SetPoint(point, rel, relPoint, x, y)
  busy[f] = nil
end
local function Restore(f)
  local o = orig[f]
  if not o then return end -- never moved
  if Locked(f) then waiting = true; return end
  busy[f] = true
  f:SetParent(o.parent)
  f:ClearAllPoints()
  for _, p in ipairs(o.points) do f:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
  busy[f] = nil
  orig[f] = nil
end

-- Which fixes this client can do: the frames exist (else the Lab grays the checkbox out)
function ns.frames.GameFixFrames()
  return (TotemFrame and PlayerFrame) and true or false, (PetFrameHappiness and PetFrame) and true or false
end
local function Hawk()
  local f = TotemFrame
  if not f or not PlayerFrame then return end
  if ns.core.HawkFix() then
    Place(f, UIParent, "TOPLEFT", PlayerFrame, "BOTTOMLEFT", ns.core.Num("hawkX"), ns.core.Num("hawkY"))
  else Restore(f) end
end
local function Happy()
  local f = PetFrameHappiness
  if not f or not PetFrame then return end
  if ns.core.MoveHappiness() then
    Place(f, nil, "BOTTOMLEFT", PetFrame, "TOPLEFT", ns.core.Num("happyX"), ns.core.Num("happyY"))
  else Restore(f) end
end
-- Both fixes as the settings say: on = moved (again), off = back where the game had them
function ns.frames.ApplyGameFixes()
  local ok, e = pcall(Hawk)
  if not ok then busy = {}; print("PTM: the hawk timer fix failed: " .. tostring(e)) end
  ok, e = pcall(Happy)
  if not ok then busy = {}; print("PTM: moving the pet happiness icon failed: " .. tostring(e)) end
end
-- After the game's own code has run (it may move the frame again in the same frame)
local function Soon()
  if C_Timer and C_Timer.After then C_Timer.After(0, ns.frames.ApplyGameFixes) else ns.frames.ApplyGameFixes() end
end
local function Used() return ns.core.HawkFix() or ns.core.MoveHappiness() or next(orig) ~= nil end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_TOTEM_UPDATE") -- hawks come and go
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_ENABLED" then
    if not waiting then return end
    waiting = nil
  end
  if Used() then Soon() end
end)
-- The game moved the frame again (its layout code): put ours back. Hooks run after the game's call and never taint it.
local function Watch(f, on)
  if f and f.SetPoint then
    hooksecurefunc(f, "SetPoint", function(self) if not busy[self] and on() then Soon() end end)
  end
end
Watch(TotemFrame, function() return ns.core.HawkFix() end)
Watch(PetFrameHappiness, function() return ns.core.MoveHappiness() end)
if EditModeManagerFrame and EditModeManagerFrame.ExitEditMode then
  hooksecurefunc(EditModeManagerFrame, "ExitEditMode", function() if Used() then Soon() end end)
end
