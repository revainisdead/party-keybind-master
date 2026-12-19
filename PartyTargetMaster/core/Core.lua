-- Party Target Master: core app / Core (part of the addon; files share the "ns" table)
local _, ns = ...
local S = {} -- shared state, changed by several files: TEST mode, picks, container status, ...
ns.S = S

-- ===== DEFAULTS: every setting's starting value, in one place =====
-- A setting that isn't saved in PTM_DB (or isn't a valid value) uses its value here. To change a default,
-- change it here only; tests/test_core.lua pins this table. Two kinds of default have their own tables:
-- the PRESETS switches (DETAIL_PRESETS, picked by `preset` below) and the colors (COLOR_SLOTS).
local DEFAULTS = {
  -- keys (cycle groups up / down), and whether they're on (the green check in SWITCH GROUP KEYS)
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
  -- Designer > MACRO ICONS: the icon set of the target macros (ns.styles.iconSets)
  iconSet = "party",
  -- minimap button: its angle on the map's edge (degrees, 0 = right, 90 = top)
  minimapAngle = 115,
  -- Lab (dev builds only): you in spot 1 of your own group. Off: groups keep the raid's / party's own order
  meFirst = false,
  -- Lab (dev builds only): reverse target order: PTM1 targets the group's bottom member, PTM5 the top
  reverseOrder = false,
  -- Lab (dev builds only): show the key each target macro is on, under its icon
  macroKeys = false,
  -- hunter frames (frames/GameFixes.lua). Hawk timers back on screen: on for every hunter, release builds too (the
  -- game hides them after the pet frame is moved in Edit Mode); TotemFrame under the player frame, offset from its
  -- bottom-left. Lab (dev builds only): the pet happiness icon above the pet frame (offset from its top-left)
  hawkFix = true, hawkX = 20, hawkY = -10,
  moveHappiness = false, happyX = 0, happyY = 4,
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

-- ===== Per character: settings each character keeps for itself =====
-- The group keys and their switch, PRESETS (the switches in PTM_DB.parts) and OPTIONS. They're saved in PTM_CharDB
-- (one per character); everything else stays account-wide in PTM_DB. The code keeps reading and writing
-- PTM_DB.<key>: CharSetup routes these keys to the character's table. A character's first login takes the
-- settings of the last character played (PTM_DB.newChar, saved at logout), so the update changes nothing you see.
local CHAR_KEYS = { up = true, down = true, keysOn = true, parts = true, hpStyle = true, maxHots = true,
  timerStyle = true, ccTimer = true }
ns.core.CHAR_KEYS = CHAR_KEYS
local function Copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = Copy(x) end
  return t
end
-- Route db's per-character keys to char (once; later calls do nothing). Returns db.
function ns.core.CharSetup(db, char)
  if getmetatable(db) then return db end
  local seed = rawget(db, "newChar")
  if type(seed) ~= "table" then -- the first login since the update: the account's settings so far
    seed = {}
    for k in pairs(CHAR_KEYS) do seed[k] = Copy(rawget(db, k)) end
    rawset(db, "newChar", seed)
  end
  for k in pairs(CHAR_KEYS) do
    if char[k] == nil then char[k] = Copy(seed[k]) end
    rawset(db, k, nil)
  end
  return setmetatable(db, {
    __index = function(_, k) if CHAR_KEYS[k] then return char[k] end end,
    __newindex = function(t, k, v) if CHAR_KEYS[k] then char[k] = v else rawset(t, k, v) end end,
  })
end
-- At logout: this character's settings become what the next new character starts with
function ns.core.CharSave(db, char)
  local seed = {}
  for k in pairs(CHAR_KEYS) do seed[k] = Copy(char[k]) end
  rawset(db, "newChar", seed)
end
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
-- Lab: "Reverse target order" (dev builds only, like Me in spot 1)
function ns.core.Reverse() return ns.core.IsDev() and Flag("reverseOrder") end
-- Lab: "Show macro keybinds" (dev builds only): the key each target macro is on, under its icon
function ns.core.MacroKeys() return ns.core.IsDev() and Flag("macroKeys") end
-- Fix hunter hawk frames: hunters only, on by default, in every build (its switch is in the Lab for now)
function ns.core.IsHunter() return select(2, UnitClass("player")) == "HUNTER" end
function ns.core.HawkFix() return ns.core.IsHunter() and Flag("hawkFix") end
-- Lab: "Move pet happiness icon" (dev builds only; frames/GameFixes.lua)
function ns.core.MoveHappiness() return ns.core.IsDev() and Flag("moveHappiness") end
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
local TESTED = { Forever = true, Retail = true } -- clients that have had a full in-game test pass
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

-- What each class can cure on others (checked against the game's own spell tables, Forever 1.60.1); used for the
-- "MY CLASS" dispel preset. The same from level 1, before you have the spell: until then the box is information, and
-- nothing changes when you learn it.
local CLASS_DISPELS = {
  DRUID = { Curse = true, Poison = true },
  MAGE = { Curse = true },
  PRIEST = { Magic = true, Disease = true },
  PALADIN = { Magic = true, Disease = true, Poison = true },
  SHAMAN = { Disease = true, Poison = true },
  WARLOCK = { Magic = true }, -- the Felhunter's Devour Magic
}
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
