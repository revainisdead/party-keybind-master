-- Test harness: loads the addon's files (in TOC order) outside the game, so plain code can be tested.
-- The game's API is replaced by "mocks": any global or method we don't define answers with a harmless
-- stand-in, so files load. Tests only check our own logic (settings, presets, lists, math), never UI.
local H = {}

-- ===== mocks =====
local Mock
local function result(name)
  -- what a mocked call gives back, guessed from its name: frames/objects for Create*/Get*Frame, else nothing
  if name:match("^Create") or name:match("^Get%u%w*Texture$") or name:match("Frame") or name == "GetParent"
    or name:match("Group$") or name:match("^New") or name:match("Animation") then
    return Mock(name)
  end
  if name:match("^Get%u%w*Width$") or name:match("^Get%u%w*Height$") or name == "GetWidth" or name == "GetHeight"
    or name:match("Scale$") or name:match("^GetNum") or name:match("Level$") then
    return 0
  end
  return nil
end
local mt = {}
function Mock(name)
  return setmetatable({ __name = name or "?" }, mt)
end
mt.__index = function(t, k)
  if type(k) ~= "string" then return nil end
  local child = Mock(k)
  rawset(t, k, child)
  return child
end
mt.__call = function(self, ...) return result(rawget(self, "__name")) end
mt.__add = function() return 0 end
mt.__sub = mt.__add
mt.__mul = mt.__add
mt.__div = mt.__add
mt.__unm = mt.__add
mt.__concat = function(a, b) return tostring(type(a) == "table" and "" or a) .. tostring(type(b) == "table" and "" or b) end
H.Mock = Mock

-- ===== the game world, as far as our code needs it at load time =====
local function World()
  local G = {}
  G.print = function() end
  G.GetBuildInfo = function() return "1.0", "1", "Dec 1 2026", 16001 end
  G.UnitClass = function() return "Druid", "DRUID" end
  G.UnitName = function() return "Tester" end
  G.InCombatLockdown = function() return false end
  G.issecretvalue = function() return false end
  G.GetTime = function() return 1000 end
  G.UISpecialFrames, G.ClickCastFrames, G.SlashCmdList = {}, {}, {}
  G.RAID_CLASS_COLORS = {}
  G.tinsert = table.insert
  G.hooksecurefunc = function() end
  return G
end

-- Each file is read and compiled once; every load runs it again from the top, in its own fresh globals
local compiled = {}
-- Load the addon: a fresh ns and fresh globals each time, every file from the TOC, in order
-- extra: more globals for this load (e.g. a fake spell-name lookup)
function H.Load(db, extra)
  local ROOT = H.root
  local env = World()
  setmetatable(env, { __index = function(_, k)
    if k == "PTM_DB" or k == "PTM_CharDB" then return nil end -- no saved settings means none, not a mock (H.Load(nil))
    local v = _G[k] -- Lua's own: string, math, pairs, ...
    if v ~= nil then return v end
    local m = Mock(k)
    rawset(env, k, m)
    return m
  end })
  env.PTM_DB = db
  for k, v in pairs(extra or {}) do env[k] = v end
  local ns = {}
  local toc = assert(io.open(ROOT .. "/PartyTargetMaster/PartyTargetMaster.toc"))
  local files = {}
  for line in toc:lines() do
    line = line:gsub("\r", "")
    if line ~= "" and not line:match("^#") then files[#files + 1] = (line:gsub("\\", "/")) end
  end
  toc:close()
  for _, f in ipairs(files) do
    local chunk, err = compiled[f], nil
    if not chunk then
      chunk, err = loadfile(ROOT .. "/PartyTargetMaster/" .. f)
      if not chunk then error("TOC file " .. f .. ": " .. tostring(err), 0) end
      compiled[f] = chunk
    end
    setfenv(chunk, env)
    local ok, e = pcall(chunk, "PartyTargetMaster", ns)
    if not ok then error("loading " .. f .. ": " .. tostring(e), 0) end
  end
  H.files = files
  return ns, env
end

-- ===== a tiny test runner =====
local tests, current = {}, nil
function H.test(name, f) tests[#tests + 1] = { name = (current and current .. ": " or "") .. name, f = f } end
function H.group(name) current = name end
function H.eq(a, b, msg)
  if a ~= b then error((msg and msg .. ": " or "") .. "expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end
function H.ok(v, msg) if not v then error(msg or "expected true", 2) end end
function H.run()
  local fails = 0
  for _, t in ipairs(tests) do
    local ok, e = pcall(t.f)
    if ok then print("  ok    " .. t.name) else fails = fails + 1; print("  FAIL  " .. t.name .. "\n        " .. tostring(e)) end
  end
  print(("%d tests, %d failed"):format(#tests, fails))
  return fails == 0
end
return H
