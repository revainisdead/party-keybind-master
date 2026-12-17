-- Party Target Master: core app / Core (part of the addon; files share the "ns" table)
local _, ns = ...
local S = {} -- shared state, changed by several files: TEST mode, picks, container status, ...
ns.S = S

-- ===== DEFAULTS: every setting's starting value, in one place =====
-- A setting that isn't saved in PTM_DB (or isn't a valid value) uses its value here. To change a default,
-- change it here only; tests/test_core.lua pins this table. Two kinds of default have their own tables:
-- the PRESETS switches (DETAIL_PRESETS, picked by `preset` below) and the colors (COLOR_SLOTS).
local DEFAULTS = {
  -- keys (cycle groups up / down), and whether they're on (the green light in SWITCH GROUP KEYS)
  up = "`", down = "SHIFT-`", keysOn = true,
  -- WHAT YOU SEE: raid / box / pointer (GRID2) / both
  show = "raid",
  -- PRESETS: the switches you start with (a DETAIL_PRESETS key: clean / tank / healer / full)
  preset = "healer",
  -- SIZE and BOX WIDTH (extra px on each row; "grid" = Grid2-sized cells)
  scale = 1.5, width = 0,
  -- where the frames start: their top-right corner, in screen units from the screen's center
  posFromCenter = { -134, 34 },
  -- GROUPS PER ROW (RAID): 1 = stacked .. 8 = one long row
  raidPerRow = 8,
  -- BLIZZARD FRAMES: hide the game's own both / party / keep
  blizzHide = "both",
  -- OPTIONS: health text pct / num; HoT icons per row; HoT timer numbers / swipe; CC timer swipe / numbers
  hpStyle = "pct", maxHots = 3, timerStyle = "numbers", ccTimer = "swipe",
  -- TARGET ARROW: who gets the pointer: party (party POINTER + member BOX) or current (party BOX + member POINTER)
  look = "party",
  -- TARGET ARROW > Side: the party pointer's side (top / bottom), the member pointer's side (left / right)
  groupSide = "bottom", targetSide = "right",
  -- GRID2 / BOTH: how Grid2's frames are marked: box / arrow
  pointerMark = "box",
  -- Designer: the pointer style; heal forecast styles for your HoTs and for heals being cast
  targetStyle = "bracket_glow", hotStyle = "stripes", castStyle = "stripes",
  -- minimap button: its angle on the map's edge (degrees, 0 = right, 90 = top)
  minimapAngle = 115,
  -- Lab (dev builds only): you in spot 1 of your own group. Off: groups keep the raid's / party's own order
  meFirst = false,
}
-- A saved choice if it's one of the allowed values, else its default
local function Choice(key, ...)
  local v = PTM_DB and PTM_DB[key]
  for i = 1, select("#", ...) do if v == select(i, ...) then return v end end
  return DEFAULTS[key]
end
-- A saved number, else its default
local function Num(key) return PTM_DB and tonumber(PTM_DB[key]) or DEFAULTS[key] end
-- A saved on/off switch, else its default
local function Flag(key)
  local v = PTM_DB and PTM_DB[key]
  if v == nil then return DEFAULTS[key] end
  return v == true
end
ns.core = { DEFAULTS = DEFAULTS, Choice = Choice, Num = Num, Flag = Flag }
-- SWITCH GROUP KEYS on (the keys switch groups) or off (they do nothing for PTM: your own binds work again)
function ns.core.KeysOn() return Flag("keysOn") end
-- The frames' scale (SIZE); a broken saved value can't make them vanish
function ns.core.Scale() return math.max(0.5, math.min(3, Num("scale"))) end
-- Dev build: `make dev` (scripts/deploy-local.sh) stamps this; a release zip keeps the placeholder
local BUILD = "@dev-build@"
function ns.core.IsDev() return not BUILD:find("^@") end
-- Lab: "Me in spot 1". Only in dev builds (the Lab is hidden in releases), so a release always keeps the
-- raid's own order, whatever was saved while trying it.
function ns.core.MeFirst() return ns.core.IsDev() and Flag("meFirst") end
S.testing, S.picked = false, nil
-- (shared state: ns.S) -- TEST mode "target": group pickedG, member picked. Kept when you cycle groups.
local lastErr
local errors = {} -- the last few errors this session, for Debug ALL
local function Report(e) -- show a copyable error in chat instead of silently breaking
  errors[#errors + 1] = tostring(e)
  if #errors > 10 then table.remove(errors, 1) end
  if e ~= lastErr then
    lastErr = e
    print("|cffff5555PTM error:|r " .. tostring(e))
  end
end

-- Which WoW client is this? Shown on the /ptm window and in probe output. Behaviour never
-- branches on this name: it branches on capabilities (aura containers, secret values).
-- See docs/PLAN-multi-client.md.
local TESTED = { Forever = true } -- clients that have had a full in-game test pass
local function DetectGame()
  local build = select(4, GetBuildInfo()) or 0
  if build >= 16000 and build < 20000 then return "Forever", build end -- same test as Grid2
  local P = WOW_PROJECT_ID
  if P == nil then return "Unknown", build end
  if P == WOW_PROJECT_MAINLINE then return "Retail", build end
  if P == WOW_PROJECT_CLASSIC then
    local SEASON = Enum and Enum.SeasonID
    local season = C_Seasons and C_Seasons.HasActiveSeason and C_Seasons.HasActiveSeason()
      and C_Seasons.GetActiveSeason and C_Seasons.GetActiveSeason()
    if SEASON and season then
      if season == SEASON.SeasonOfDiscovery then return "SoD", build end
      if season == SEASON.Hardcore then return "Hardcore", build end
      if season == SEASON.Fresh or season == SEASON.FreshHardcore then return "Anniversary", build end
    end
    return "Classic", build
  end
  local named = {
    { WOW_PROJECT_BURNING_CRUSADE_CLASSIC, "TBC" },
    { WOW_PROJECT_WRATH_CLASSIC, "Wrath" },
    { WOW_PROJECT_CATACLYSM_CLASSIC, "Cata" },
    { WOW_PROJECT_MISTS_CLASSIC, "Mists" },
  }
  for _, n in ipairs(named) do
    if n[1] ~= nil and P == n[1] then return n[2], build end
  end
  return "Unknown", build
end
local GAME, GAME_BUILD = DetectGame()
local GAME_TESTED = TESTED[GAME] == true
-- "WoW Forever (tested)" / "Retail (untested)", with color codes for chat and the window
local function GameLabel()
  local name = GAME == "Forever" and "WoW Forever" or GAME == "Unknown" and ("Unknown (build " .. GAME_BUILD .. ")") or GAME
  return GAME_TESTED and ("|cff55ff55" .. name .. "|r") or ("|cffffbb33" .. name .. " (untested)|r")
end
local MINI_W = 126
local WIDTHS = { "grid", 0, 30, 60, 90, 120 } -- "BOX WIDTH" steps: GRID cells, or extra pixels for the bar / names
-- GRID: the smallest step. Each member is a near-square cell (Grid-style), every feature rearranged inside.
local function GridMode() return (PTM_DB and PTM_DB.width or DEFAULTS.width) == "grid" end
local function Extra() local w = PTM_DB and PTM_DB.width or DEFAULTS.width; return type(w) == "number" and w or 0 end
local GRID_W, GRID_H = 56, 36
local function CellW() return GridMode() and GRID_W or MINI_W - 4 + Extra() end -- one member's cell / row
local function CellH() return GridMode() and GRID_H or (ns.CcOn and ns.CcOn() and 24 or 20) end -- crowd control on: a bit taller
local NAME_W = 34 -- room for about 6 letters; HoT icons line up in a column right after it
-- Per row: threat strip, health bar (name on the left, HoT icons on the right), dispel square at the end
local DISPEL = { Curse = { 0.7, 0.3, 1 }, Magic = { 0.2, 0.5, 1 }, Disease = { 1, 0.65, 0.35 }, Poison = { 0.1, 0.6, 0.1 } }
local DISPEL_ORDER = { "Curse", "Magic", "Disease", "Poison" }

-- What each class can cure: kind -> the level you can learn it, the spells that do it (any one is enough), and the
-- first one's name. From the game's own spell tables (Forever 1.60.1). Self-only and enemy-only ones don't count.
local CURES = {
  DRUID = { Curse = { 24, { 2782 }, "Remove Curse" }, Poison = { 14, { 8946, 2893 }, "Cure Poison" } },
  MAGE = { Curse = { 18, { 475 }, "Remove Lesser Curse" } },
  PRIEST = { Magic = { 18, { 527, 988 }, "Dispel Magic" }, Disease = { 14, { 528, 552 }, "Cure Disease" } },
  PALADIN = { Magic = { 42, { 4987 }, "Cleanse" }, Disease = { 8, { 1152, 4987 }, "Purify" }, Poison = { 8, { 1152, 4987 }, "Purify" } },
  SHAMAN = { Disease = { 22, { 2870 }, "Cure Disease" }, Poison = { 16, { 526 }, "Cure Poison" } },
  WARLOCK = { Magic = { 30, { 691 }, "Summon Felhunter" } }, -- its Devour Magic
}
local FIRST_SPELL = { DRUID = 5185, MAGE = 133, PRIEST = 2050, PALADIN = 635, SHAMAN = 331, WARLOCK = 686 } -- known at level 1
-- The kinds of each class; used for the "MY CLASS" dispel preset
local CLASS_DISPELS = {}
for class, kinds in pairs(CURES) do
  CLASS_DISPELS[class] = {}
  for k in pairs(kinds) do CLASS_DISPELS[class][k] = true end
end
local function SameKinds(a, b)
  for _, k in ipairs(DISPEL_ORDER) do if (a[k] or false) ~= (b[k] or false) then return false end end
  return true
end
-- "MY CLASS" follows what you have learned: a saved set with all of your class's kinds means "what I can cure", so a
-- level 20 paladin gets no box for Magic, and gets it by itself with Cleanse. Any other set is your own pick, as it is.
local cureNow -- (nil: not looked yet, then your whole class counts) of your class's kinds, the ones you can cure now (UpdateCures)
local function Knows(id)
  local f = C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown
  local ok, v = pcall(f, id)
  return ok and not (issecretvalue and issecretvalue(v)) and v == true
end
-- Look again (login, a level, a spell learned). level: the new one, when the game just said so. Returns true on a change.
function ns.core.UpdateCures(level)
  local class = select(2, UnitClass("player")) or ""
  level = level or UnitLevel("player")
  local answers = Knows(FIRST_SPELL[class] or 0) -- does the game answer at all? If not, your level decides
  local changed = false
  cureNow = cureNow or {}
  for k in pairs(CLASS_DISPELS[class] or {}) do
    local need, spells = CURES[class][k][1], CURES[class][k][2]
    local can = false
    for _, id in ipairs(spells) do can = can or Knows(id) end
    if not can and not answers then can = type(level) ~= "number" or level <= 0 or level >= need end
    if (cureNow[k] or false) ~= can then changed = true end
    cureNow[k] = can or nil
  end
  return changed
end
local function FollowsClass()
  local mine = CLASS_DISPELS[select(2, UnitClass("player")) or ""]
  return mine and cureNow and PTM_DB and PTM_DB.dispel and SameKinds(PTM_DB.dispel, mine) or false
end
-- The kinds that get a dispel box right now
function ns.core.Dispels()
  if FollowsClass() then return cureNow end
  return PTM_DB and PTM_DB.dispel or {}
end
-- A kind that waits for its spell: the level and the spell's name (nil: it isn't waiting)
function ns.core.CureWaits(kind)
  if not FollowsClass() or cureNow[kind] then return nil end
  local c = CURES[select(2, UnitClass("player"))][kind]
  if c then return c[1], c[3] end
end
-- A set picked kind by kind that's exactly what you can cure now is "MY CLASS" again, so it keeps following
function ns.core.PickedDispels(t)
  local mine = CLASS_DISPELS[select(2, UnitClass("player")) or ""]
  if mine and cureNow and next(t) and SameKinds(t, cureNow) then
    t = {}
    for k in pairs(mine) do t[k] = true end
  end
  return t
end
-- First time on a class: the dispel kinds it can remove (everything if it can't remove any)
local function ClassStartDispels(class, order)
  local mine = CLASS_DISPELS[class]
  local t = {}
  for _, k in ipairs(order) do t[k] = (mine == nil or mine[k] == true) or nil end
  return t
end
local MAX_ICON = 5
local ICON, ICON_STEP, TIMER_SIZE = 9, 10, 7 -- HoT icon size, spacing, countdown font (small: the bar stays visible)
local DOT_ROOM = 12 -- space after the bar for the dispel square, on the dark background
-- Threat strip, by threat % on the mob: under 50 gray, 50+ yellow, 75+ orange (it will turn
-- to you soon), 100+ red (it's on you, or more than on you)
local THREAT = { low = { 0.5, 0.5, 0.5 }, yellow = { 1, 0.9, 0.1 }, orange = { 1, 0.5, 0 }, red = { 1, 0, 0 } }
local function ThreatPctColor(p)
  if p >= 100 then return THREAT.red elseif p >= 75 then return THREAT.orange
  elseif p >= 50 then return THREAT.yellow end
  return THREAT.low
end
local OFF = { 0.15, 0.15, 0.15 }
local TARGET_COLOR = { 0, 1, 0 } -- outline on your target
local FORECAST_COLOR = { 0.55, 1, 0.8 } -- heal forecast: heals being cast (mint)
local HOT_FC_COLOR = { 0.4, 0.75, 1 } -- heal forecast: your HoTs still to tick (sky blue: not as sure as a cast)
local DANGER_COLOR = { 1, 0.15, 0.15 } -- low health glow
local PET_COLOR = { 0.3, 0.8, 0.3 } -- pets' health bars (raid-style frames: green)
local BOX_COLOR = { 1, 0.82, 0 } -- the gold box on whichever target has the box (party or member)
local RANGE_COLOR = { 0.45, 0.45, 0.45 } -- out of range (40 yd): the health fill goes this gray
-- Colors you can change from the color key (click a swatch). The tables above are edited in place,
-- so everything that draws with them picks the new color up; PTM_DB.colors holds only your changes.
local COLOR_SLOTS = {
  target = TARGET_COLOR, forecast = FORECAST_COLOR, hotForecast = HOT_FC_COLOR, danger = DANGER_COLOR, pet = PET_COLOR, range = RANGE_COLOR, box = BOX_COLOR,
  threatLow = THREAT.low, threatYellow = THREAT.yellow, threatOrange = THREAT.orange, threatRed = THREAT.red,
  curse = DISPEL.Curse, magic = DISPEL.Magic, disease = DISPEL.Disease, poison = DISPEL.Poison,
}
local COLOR_DEFAULTS = {}
for k, t in pairs(COLOR_SLOTS) do COLOR_DEFAULTS[k] = { t[1], t[2], t[3] } end
local function ApplyColors()
  for k, t in pairs(COLOR_SLOTS) do
    local c = PTM_DB and PTM_DB.colors and PTM_DB.colors[k] or COLOR_DEFAULTS[k]
    t[1], t[2], t[3] = c[1], c[2], c[3]
  end
  if ns.ResetThreatCurve then ns.ResetThreatCurve() end
end

-- Settings are a few "modes", not a pile of toggles (see docs/DESIGN.md)
--   show:   box / pointer / both / raid
--   pointerMark: box (default) / arrow
--   targetSide: right (default) / left: the green target marker's side of the row
-- DETAIL: presets (CLEAN / TANK / HEALER / FULL) set the parts below, where you can see them;
-- flip a part yourself and no preset matches ("custom"). PTM_DB.parts holds the switches.
-- On/off parts (the PRESETS switches), plus hotsFrom ("mine"/"all", shown in OPTIONS) which FULL vs HEALER sets
local DETAIL_PARTS = { "threat", "mana", "roles", "cc", "dispel", "forecast", "hots", "bigDef", "lowHp", "hpText", "pets", "hotsFrom" }
local DETAIL_PRESETS = {
  { key = "clean", label = "CLEAN", tip = "Names and health. Nothing else.",
    parts = { threat = false, mana = false, roles = false, cc = false, dispel = false, forecast = false, hots = false, bigDef = false, lowHp = false, hpText = false, pets = false, hotsFrom = "mine" } },
  { key = "tank", label = "TANK", tip = "For tanks: threat, the healers' mana, tank shields and crowd control. No HoTs.",
    parts = { threat = true, mana = true, roles = true, cc = true, dispel = false, forecast = false, hots = false, bigDef = false, lowHp = true, hpText = true, pets = false, hotsFrom = "mine" } },
  { key = "healer", label = "HEALER", tip = "Everything a healer needs, with YOUR HoTs and shields. No pets.",
    parts = { threat = true, mana = true, roles = true, cc = true, dispel = true, forecast = true, hots = true, bigDef = true, lowHp = true, hpText = true, pets = false, hotsFrom = "mine" } },
  { key = "full", label = "FULL", tip = "Like Healer, plus HoTs and shields from other healers, and pets.",
    parts = { threat = true, mana = true, roles = true, cc = true, dispel = true, forecast = true, hots = true, bigDef = true, lowHp = true, hpText = true, pets = true, hotsFrom = "all" } },
}
local function DefaultPreset()
  for _, p in ipairs(DETAIL_PRESETS) do if p.key == DEFAULTS.preset then return p end end
  return DETAIL_PRESETS[1]
end
ns.core.DefaultPreset = DefaultPreset
local function Parts() return PTM_DB and PTM_DB.parts or DefaultPreset().parts end
local function Part(k) return Parts()[k] end
local function ThreatOn() return Part("threat") == true end
local function ManaOn() return Part("mana") == true end
local function RolesOn() return Part("roles") == true end
local function CcOn() return Part("cc") == true end
local function DispelOn() return Part("dispel") == true end
local function ForecastOn() return Part("forecast") == true end
local function BigDefOn() return Part("bigDef") == true end
local function LowHpOn() return Part("lowHp") == true end
local function PetsOn() return Part("pets") == true end
-- a member's pet: player -> pet, partyN -> partypetN, raidN -> raidpetN (nil for anything else)
local function PetUnit(u)
  if u == "player" then return "pet" end
  if type(u) ~= "string" then return nil end
  local n = u:match("^party(%d+)$")
  if n then return "partypet" .. n end
  n = u:match("^raid(%d+)$")
  if n then return "raidpet" .. n end
end
-- multi-choice options (OPTIONS section): health text style, whose HoTs, how many icons
local function HpTextMode() if not Part("hpText") then return "off" end return Choice("hpStyle", "pct", "num") end
local function HotsMode() if not Part("hots") then return "off" end return Part("hotsFrom") == "all" and "all" or "mine" end
local function HotsMax() return math.max(1, math.min(MAX_ICON, Num("maxHots"))) end
local function MatchingPreset() -- the preset whose parts are exactly the current ones, or nil (custom)
  for _, p in ipairs(DETAIL_PRESETS) do
    local same = true
    local function N(v) if v == nil or v == "off" then return false end return v end -- unset = off
    for _, k in ipairs(DETAIL_PARTS) do
      if k == "hotsFrom" and not Part("hots") then -- whose HoTs doesn't matter while HoTs are off
      elseif N(p.parts[k]) ~= N(Part(k)) then same = false end
    end
    if same then return p end
  end
end
local function TimerStyle() return Choice("timerStyle", "numbers", "swipe") end
-- CC TIMER: the clock swipe over the CC strip, or a number in a small box at its left end
local function CcTimerStyle() return Choice("ccTimer", "swipe", "numbers") end
local CC_NUM_W = 11 -- width of that number box
-- Saved spots for the box and the raid frames: the TOP-RIGHT corner, in screen units, so changing
-- SIZE, BOX WIDTH or GRID grows the frame away from that corner instead of moving it around.
-- (Raid groups run left to right, pushed right: the last group in use sits in that corner.) Out of combat only.
-- The box and the raid frames share ONE spot (PTM_DB.pos): switching between them keeps your group in place.
local function SavePos(frame)
  local s = frame:GetEffectiveScale()
  return { "TOPRIGHT", "BOTTOMLEFT", frame:GetRight() * s, frame:GetTop() * s, "screen" }
end
local function PlacePos(frame, pos)
  if not pos then return end
  frame:ClearAllPoints()
  if pos[5] == "screen" then
    local s = frame:GetEffectiveScale()
    frame:SetPoint(pos[1], UIParent, pos[2], pos[3] / s, pos[4] / s)
  else
    frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) -- older saves
  end
end
-- Before a size/scale change: make sure the spot is saved as a screen-unit top-right corner. Older saves
-- (any anchor, frame units) and never-moved frames are converted from where the frame is right now,
-- so the change grows from that corner instead of moving the frame (it moved once, or on every SIZE step).
-- Where the frames start (no saved spot yet): top-right corner a little left of and above the screen's
-- center, so the group sits left of your character. Measured from the author's own setup (1080p).
local function DefaultPos()
  local s = UIParent:GetEffectiveScale()
  local cx, cy = UIParent:GetWidth() * s / 2, UIParent:GetHeight() * s / 2
  return { "TOPRIGHT", "BOTTOMLEFT", cx + DEFAULTS.posFromCenter[1], cy + DEFAULTS.posFromCenter[2], "screen" }
end
local function EnsurePos(frame, key)
  if not PTM_DB then return end
  local pos = PTM_DB[key]
  if pos and pos[5] == "screen" then return end
  if not pos then -- first time: the default spot (not wherever the frame happened to be created)
    PTM_DB[key] = DefaultPos()
    PlacePos(frame, PTM_DB[key])
    return
  end
  if pos then PlacePos(frame, pos) end
  if frame:GetRight() and frame:GetTop() then PTM_DB[key] = SavePos(frame) end
end
ns.SavePos, ns.PlacePos, ns.EnsurePos, ns.DefaultPos = SavePos, PlacePos, EnsurePos, DefaultPos
-- Performance: how long the addon's main jobs take, in ms (Debug > ALL prints it). Plain bookkeeping.
local perf = {}
ns.perf = perf
function ns.Timed(name, f, ...)
  if not debugprofilestop then return f(...) end
  local t0 = debugprofilestop()
  local a, b = f(...)
  local ms = debugprofilestop() - t0
  local p = perf[name]
  if not p then p = { n = 0, total = 0, max = 0 }; perf[name] = p end
  p.n, p.total, p.last = p.n + 1, p.total + ms, ms
  if ms > p.max then p.max = ms end
  return a, b
end
-- WHAT YOU SEE: raid / box / pointer (GRID2) / both
local function ShowMode() return Choice("show", "raid", "box", "pointer", "both") end
local function ShowBox() local m = ShowMode(); return m == "box" or m == "both" end
local function RaidOn() return ShowMode() == "raid" end
-- In a raid, you are member 1 of your own group when the addon draws the frames (BOX / RAID).
-- With Grid2 on screen (GRID2 / BOTH) the raid's own order is kept, so PTM1-5 match Grid2's rows.
local function YouFirst() -- Lab only (MeFirst); and never with Grid2 on screen (its rows keep the raid order)
  if not ns.core.MeFirst() then return false end
  local m = ShowMode(); return m == "box" or m == "raid"
end
local function ShowRows() return ShowBox() or RaidOn() end -- box rows or raid cells are on screen
-- TARGET ARROW > Party / Member: by default the party (selected group) gets the Designer's pointer and your
-- target the gold box on its row's edge; PTM_DB.look = "current" swaps them (docs/PLAN-redesign.md)
local function Redesign() return Choice("look", "party", "current") == "party" end -- party POINTER, member BOX
local function MarkStyle() return Choice("pointerMark", "box", "arrow") end
-- GROUPS PER ROW: members always stack top to bottom inside a group; groups go side by side in order
-- (1, 2, 3... left to right), this many per row, then the next row (1 = stacked, 8 = one long row);
-- the last group in use sits in the top-right corner
local function RaidPerRow() return math.max(1, math.min(8, math.floor(Num("raidPerRow")))) end
-- BLIZZARD FRAMES: hide the game's own frames while ours show. both / party / keep
local function BlizzHide() return Choice("blizzHide", "both", "party", "keep") end
ns.BlizzHide = BlizzHide


local function PointerStyle()
  local m = ShowMode()
  if m == "pointer" or m == "both" then return MarkStyle() end
  return "off"
end
local names = {}
local function Plain(v) return not (issecretvalue and issecretvalue(v)) end

-- Short buffs on the unit (mine first, then others if mode is "all") and the dispel kinds present
local function Check(f, default)
  local ok, r = pcall(f)
  if ok then return r end
  return default
end


-- exports
ns.errors = errors
ns.Report, ns.GAME, ns.GAME_BUILD = Report, GAME, GAME_BUILD
ns.GAME_TESTED, ns.GameLabel, ns.MINI_W, ns.WIDTHS = GAME_TESTED, GameLabel, MINI_W, WIDTHS
ns.Extra, ns.NAME_W, ns.DISPEL, ns.DISPEL_ORDER = Extra, NAME_W, DISPEL, DISPEL_ORDER
ns.GridMode, ns.CellW, ns.CellH = GridMode, CellW, CellH
ns.ClassStartDispels, ns.CLASS_DISPELS, ns.MAX_ICON, ns.ICON, ns.ICON_STEP = ClassStartDispels, CLASS_DISPELS, MAX_ICON, ICON, ICON_STEP
ns.TIMER_SIZE, ns.DOT_ROOM, ns.THREAT, ns.ThreatPctColor = TIMER_SIZE, DOT_ROOM, THREAT, ThreatPctColor
ns.OFF, ns.HotsMode = OFF, HotsMode
ns.LowHpOn, ns.DANGER_COLOR, ns.HpTextMode = LowHpOn, DANGER_COLOR, HpTextMode
ns.PetsOn, ns.PetUnit, ns.PET_COLOR = PetsOn, PetUnit, PET_COLOR
ns.TARGET_COLOR, ns.FORECAST_COLOR, ns.COLOR_SLOTS, ns.ApplyColors, ns.BOX_COLOR = TARGET_COLOR, FORECAST_COLOR, COLOR_SLOTS, ApplyColors, BOX_COLOR
ns.DETAIL_PARTS, ns.DETAIL_PRESETS, ns.Part, ns.ThreatOn, ns.ManaOn, ns.RolesOn = DETAIL_PARTS, DETAIL_PRESETS, Part, ThreatOn, ManaOn, RolesOn
ns.CcOn, ns.DispelOn, ns.BigDefOn, ns.MatchingPreset = CcOn, DispelOn, BigDefOn, MatchingPreset
ns.HotsMax, ns.ForecastOn, ns.TimerStyle, ns.ShowBox, ns.ShowMode = HotsMax, ForecastOn, TimerStyle, ShowBox, ShowMode
ns.CcTimerStyle, ns.CC_NUM_W = CcTimerStyle, CC_NUM_W
ns.RaidOn, ns.ShowRows, ns.MarkStyle, ns.RaidPerRow, ns.Redesign = RaidOn, ShowRows, MarkStyle, RaidPerRow, Redesign
ns.YouFirst = YouFirst
ns.PointerStyle, ns.names, ns.Plain, ns.Check = PointerStyle, names, Plain, Check
