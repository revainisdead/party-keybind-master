-- A small pretend game for the feature tests (tests/test_features.lua): a group or raid, real buttons with
-- attributes, the game's group headers, key bindings, targeting, events and combat. The whole addon runs in it,
-- so a test can press a group key or a target macro and look at who is targeted and what the frames say.
-- The rules that matter are the game's: secure snippets run in combat, addon code may not touch protected
-- frames in combat (every try lands in w.blocked), headers re-sort by themselves, "/target" needs a unit.
-- It can't show how things look, or prove how the real game answers; docs/FEATURES.md lists what to check there.
local H = require("harness")
local World = {}

local PROTECTED = {} -- what addon code may not do to a protected frame in combat
for _, m in ipairs({ "SetAttribute", "Show", "Hide", "SetShown", "SetPoint", "ClearAllPoints", "SetSize", "SetWidth",
  "SetHeight", "SetScale", "SetParent", "EnableMouse", "SetFrameLevel", "SetFrameStrata" }) do PROTECTED[m] = true end

-- opt: db (saved settings), raid (groups of people) or party (people); you are the one with me = true.
-- known: the spells you have learned, { [spell id] = true } (left out: none). level: people's own.
-- A person: { name =, class =, hp =, max =, role =, offline =, far =, pet = "name", auras = {...}, threat =, incoming = }
function World.New(opt)
  local w = { blocked = {}, printed = {}, frames = {}, names = {}, bindings = {}, macros = {}, bar = {}, binds = {}, combat = false,
    secure = 0, known = opt.known, playerAnswer = "none", members = {}, inRaid = opt.raid ~= nil }

  -- ===== people =====
  local function Person(p, g)
    p.group, p.class, p.hp, p.max = g, p.class or "WARRIOR", p.hp or 100, p.max or 100
    if type(p.pet) == "string" then p.pet = { name = p.pet, class = "WARRIOR", hp = 100, max = 100, owner = p } end
    if p.me then w.me = p end
    return p
  end
  for g, list in pairs(opt.raid or { opt.party or { { name = "Me", class = "DRUID", me = true } } }) do
    for _, p in ipairs(list) do p._g = g end
  end
  for g = 1, 8 do
    for _, p in ipairs((opt.raid or { opt.party or { { name = "Me", class = "DRUID", me = true } } })[g] or {}) do
      w.members[#w.members + 1] = Person(p, g)
    end
  end
  function w.who(u) -- unit id -> person
    if type(u) ~= "string" then return nil end
    if u == "player" then return w.me end
    if u == "pet" then return w.me.pet end
    if u == "target" then return w.target end
    if u == "focus" then return w.focus end
    local kind, n = u:match("^(%a+)(%d+)$")
    n = tonumber(n)
    if kind == "raid" or kind == "raidpet" then
      local p = w.inRaid and w.members[n]
      if kind == "raidpet" then return p and p.pet or nil end
      return p or nil
    end
    if kind == "party" or kind == "partypet" then
      local k = 0
      for _, p in ipairs(w.members) do
        if p.group == w.me.group and p ~= w.me then
          k = k + 1
          if k == n then if kind == "partypet" then return p.pet end; return p end
        end
      end
    end
  end
  local who = w.who
  function w.person(name) for _, p in ipairs(w.members) do if p.name == name then return p end end end
  local function InMyParty(p) -- as the game answers it: not for yourself
    p = p and (p.owner or p)
    return p and p ~= w.me and p.group == w.me.group and not p.enemy
  end
  local function Grouped(p)
    p = p and (p.owner or p)
    for _, m in ipairs(w.members) do if m == p then return true end end
    return false
  end
  local function Conditions(list) -- the few macro conditions the addon uses
    local at, ok = "target", true
    for c in list:gmatch("[^,]+") do
      local p = who(at)
      if c:sub(1, 1) == "@" then at = c:sub(2)
      elseif c == "exists" then ok = ok and p ~= nil
      elseif c == "noexists" then ok = ok and p == nil
      elseif c == "help" then ok = ok and p ~= nil and not p.enemy
      elseif c == "party" then
        if p == w.me then ok = ok and w.playerAnswer == "mine" else ok = ok and InMyParty(p) and true or false end
      elseif c == "raid" then
        if p == w.me then ok = ok and w.playerAnswer ~= "none" else ok = ok and w.inRaid and Grouped(p) end
      else error("condition not in the pretend game: " .. c) end
    end
    return ok
  end
  local function Parse(q)
    for clause in (q .. ";"):gmatch("%s*(.-)%s*;") do
      local conds, value = clause:match("^%[(.-)%]%s*(.*)$")
      if not conds then if clause ~= "" then return clause end
      elseif Conditions(conds) then return value end
    end
  end

  -- ===== frames =====
  local M, Kinds = {}, {}
  local function Insecure(f, ...) -- addon code called from secure code is still addon code
    local was = w.secure
    w.secure = 0
    local ok, e = pcall(f, ...)
    w.secure = was
    if not ok then error(e, 0) end
  end
  local meta = {}
  meta.__index = function(t, k)
    local m = M[k]
    if m then
      if not PROTECTED[k] then return m end
      return function(self, ...)
        if self.protected and w.combat and w.secure == 0 then
          w.blocked[#w.blocked + 1] = (self.name or "a protected frame") .. ":" .. k .. "(" .. tostring((...)) .. ")"
          return
        end
        return m(self, ...)
      end
    end
    if type(k) == "string" and k:match("^%u") then -- any other method of the game: does nothing
      local any = H.Mock(k)
      rawset(t, k, any)
      return any
    end
  end
  local function New(kind, name, parent)
    local f = setmetatable({ kind = kind, name = name, parent = parent, shown = true, at = {}, scripts = {}, wraps = {},
      kids = {}, regions = {}, refs = {}, points = {}, alpha = 1, scale = 1, enabled = true, value = 0 }, meta)
    if name then w.names[name] = f; if w.env then rawset(w.env, name, f) end end
    return f
  end
  local function Run(snippet, header, self, args) -- a secure snippet
    local f = assert(loadstring(snippet))
    local env = { self = self, owner = header, newtable = function(...) return { ... } end, gsub = string.gsub,
      SecureCmdOptionParse = Parse, UnitExists = function(u) return who(u) ~= nil end,
      UnitPlayerOrPetInParty = function(u) return InMyParty(who(u)) and true or false end,
      control = { RunAttribute = function(_, k, ...) return Run(header.at[k], header, header, { ... }) end } }
    for k, v in pairs(args.named or {}) do env[k] = v end
    setfenv(f, setmetatable(env, { __index = _G }))
    w.secure = w.secure + 1
    local r = { pcall(f, unpack(args)) }
    w.secure = w.secure - 1
    if not r[1] then error("snippet: " .. tostring(r[2]), 0) end
    return r[2]
  end
  local function Fire(f, script, named, ...)
    for _, wr in ipairs(f.wraps[script] or {}) do Run(wr.pre, wr.header, f, { named = named }) end
    for _, s in ipairs(f.scripts[script] or {}) do Insecure(s, f, ...) end
  end
  w.Fire = Fire
  function M:SetScript(s, f) self.scripts[s] = f and { f } or nil end
  function M:HookScript(s, f) self.scripts[s] = self.scripts[s] or {}; table.insert(self.scripts[s], f) end
  function M:GetScript(s) return self.scripts[s] and self.scripts[s][1] end
  function M:RegisterEvent(e) self.events = self.events or {}; self.events[e] = true end
  function M:RegisterUnitEvent(e) self:RegisterEvent(e) end
  function M:UnregisterAllEvents() self.events = nil end
  function M:GetName() return self.name end
  function M:GetParent() return self.parent end
  function M:SetParent(p) self.parent = p end
  function M:GetChildren() return unpack(self.kids) end
  function M:GetRegions() return unpack(self.regions) end
  function M:IsShown() return self.shown end
  function M:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
  local function Visibility(f, script)
    Fire(f, script)
    if f.Arrange and script == "OnShow" then f.Arrange() end
    for _, k in ipairs(f.kids) do if k.shown then Visibility(k, script) end end
  end
  function M:Show()
    if self.shown then return end
    self.shown = true
    if self:IsVisible() then Visibility(self, "OnShow") end
  end
  function M:Hide()
    if not self.shown then return end
    local was = self:IsVisible()
    self.shown = false
    if was then Visibility(self, "OnHide") end
  end
  function M:SetShown(v) if v then M.Show(self) else M.Hide(self) end end
  function M:GetAttribute(k) return self.at[k] end
  function M:SetAttribute(k, v)
    self.at[k] = v
    Fire(self, "OnAttributeChanged", { name = k:lower(), value = v }, k:lower(), v)
    if self.Arrange then self.Arrange() end
  end
  function M:GetFrameRef(k) return self.refs[k] end
  function M:CallMethod(k, ...) Insecure(self[k], self, ...) end
  function M:ClearAllPoints() self.points = {} end
  function M:SetPoint(...) self.points[#self.points + 1] = { ... } end
  function M:SetSize(x, y) self.width, self.height = x, y end
  function M:SetWidth(x) self.width = x end
  function M:SetHeight(y) self.height = y end
  function M:GetWidth() return self.width or 0 end
  function M:GetHeight() return self.height or 0 end
  function M:GetLeft() return self.rect and self.rect[1] end
  function M:GetRight() return self.rect and self.rect[2] end
  function M:GetTop() return self.rect and self.rect[3] end
  function M:GetBottom() return self.rect and self.rect[4] end
  function M:SetScale(s) self.scale = s end
  function M:GetScale() return self.scale end
  function M:GetEffectiveScale() return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1) end
  function M:GetFrameLevel() return 1 end
  function M:SetFrameStrata(s) self.strata = s end
  function M:SetAlpha(a) self.alpha = a end
  function M:GetAlpha() return self.alpha end
  function M:EnableMouse(v) self.mouse = v end
  function M:SetEnabled(v) self.enabled = v and true or false end
  function M:IsEnabled() return self.enabled end
  function M:SetText(t) self.text = t end
  function M:SetFormattedText(fmt, ...) self.text = w.hidden[(...)] and "(hidden)" or fmt:format(...) end
  function M:GetText() return self.text end
  function M:GetStringWidth() return 5 * #tostring(self.text or "") end
  function M:SetTexture(t) self.texture = t; return true end
  function M:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
  M.SetVertexColor, M.SetTextColor, M.SetStatusBarColor = M.SetColorTexture, M.SetColorTexture, M.SetColorTexture
  function M:SetMinMaxValues(a, b) self.min, self.max = a, b end
  function M:SetValue(v) self.value = v end
  function M:GetValue() return self.value end
  function M:GetStatusBarTexture()
    self.barTexture = self.barTexture or New("Texture", nil, self)
    return self.barTexture
  end
  local function Region(kind) return function(self)
    local r = New(kind, nil, self)
    self.regions[#self.regions + 1] = r
    return r
  end end
  M.CreateTexture, M.CreateFontString = Region("Texture"), Region("FontString")

  -- The game's group headers (as in its SecureGroupHeaders.lua): hidden at first; once shown, one unit button per
  -- member of their group, in raid order, sorted again on every roster or attribute change, in combat too
  local function Header(h, pets)
    h.shown = false
    local cells = {}
    local function Cell(i)
      if cells[i] then return cells[i] end
      local c = w.CreateFrame("Button", h.name .. "UnitButton" .. i, h, h.at.template)
      c.shown = false
      cells[i] = c
      Run(h.at.initialConfigFunction, h, c, {})
      return c
    end
    h.Arrange = function()
      if h.busy or not h:IsVisible() or not h.at.initialConfigFunction then return end
      h.busy, w.secure = true, w.secure + 1
      if (h.at.startingIndex or 1) < 1 then for i = 1, 5 do Cell(i) end end
      local units = {}
      if w.inRaid then
        for n, p in ipairs(w.members) do
          if tostring(p.group) == h.at.groupFilter and (not pets or p.pet) then
            units[#units + 1] = (pets and "raidpet" or "raid") .. n
          end
        end
      elseif h.at.showParty then
        if not pets or w.me.pet then units[1] = pets and "pet" or "player" end
        for n = 1, 4 do
          local u = (pets and "partypet" or "party") .. n
          if who(u) then units[#units + 1] = u end
        end
      end
      Cell(1)
      for i = 1, math.max(#units, #cells) do
        local c = Cell(i)
        if units[i] then c:SetAttribute("unit", units[i]); c:Show() else c:Hide(); c:SetAttribute("unit", nil) end
      end
      h.busy, w.secure = false, w.secure - 1
    end
    w.headers[#w.headers + 1] = h
  end
  w.headers, w.hidden, w.watched = {}, {}, {}

  local UI = New("Frame", "UIParent")
  UI.width, UI.height = opt.width or 1920, 1080
  local function Rearrange() -- the roster changed
    for _, h in ipairs(w.headers) do h.Arrange() end
    for f in pairs(w.watched) do w.secure = w.secure + 1; f:SetShown(who(f.at.unit) ~= nil); w.secure = w.secure - 1 end
  end

  -- ===== hidden values: health and the like in combat. Any math or comparison is an error, as in the game =====
  function w.Secret()
    local no = function() error("math on a hidden value", 2) end
    local s = setmetatable({}, { __lt = no, __le = no, __add = no, __sub = no, __mul = no, __div = no, __unm = no,
      __concat = no, __eq = no })
    w.hidden[s] = true
    return s
  end
  local function Health(v) if w.hideHealth and w.combat then return w.Secret() end; return v end

  -- ===== the game's functions =====
  local driver -- the one attribute driver (AIM)
  local extra = {
    UIParent = UI, C_Secrets = false, C_Timer = false, debugprofilestop = false, Grid2Frame = false, _G = setmetatable({}, { __index = w.names }),
    print = function(s) w.printed[#w.printed + 1] = tostring(s) end,
    wipe = function(t) for k in pairs(t) do t[k] = nil end; return t end,
    issecretvalue = function(v) return w.hidden[v] and true or false end,
    CreateFrame = function(kind, name, parent, template)
      local f = New(kind, name, parent)
      if parent then parent.kids[#parent.kids + 1] = f end
      w.frames[#w.frames + 1] = f
      if template and template:find("Secure") then
        local p = f
        while p and p ~= UI do p.protected = true; p = p.parent end -- what holds a protected frame is protected too
        if template:find("GroupHeader") or template:find("GroupPetHeader") then Header(f, template:find("Pet") ~= nil) end
      end
      return f
    end,
    InCombatLockdown = function() return w.combat end,
    SecureCmdOptionParse = Parse,
    SecureHandlerSetFrameRef = function(f, k, ref) f.refs[k] = ref end,
    SecureHandlerExecute = function(f, snippet) if not w.combat then Run(snippet, f, f, {}) end end,
    SecureHandlerWrapScript = function(f, script, header, pre)
      if w.combat then w.blocked[#w.blocked + 1] = "wrap " .. script; return end
      f.wraps[script] = f.wraps[script] or {}
      table.insert(f.wraps[script], { header = header, pre = pre })
    end,
    RegisterAttributeDriver = function(f, k, q) driver = { f, k, q } end,
    RegisterUnitWatch = function(f) w.watched[f] = true; f:SetShown(who(f.at.unit) ~= nil) end,
    UnregisterUnitWatch = function(f) w.watched[f] = nil end,
    ClearOverrideBindings = function() if w.combat then w.blocked[#w.blocked + 1] = "bindings" else w.bindings = {} end end,
    SetOverrideBindingClick = function(_, _, key, frame, button)
      if w.combat then w.blocked[#w.blocked + 1] = "bindings" else w.bindings[key] = { frame, button } end
    end,
    IsInRaid = function() return w.inRaid end,
    IsInGroup = function() return #w.members > 1 end,
    GetNumGroupMembers = function() return #w.members end,
    GetNumSubgroupMembers = function() local n = 0; while who("party" .. n + 1) do n = n + 1 end; return n end,
    GetRaidRosterInfo = function(i)
      local p = w.members[i]
      if p then return p.name, 0, p.group, 60, p.class, p.class end
    end,
    UnitExists = function(u) return who(u) ~= nil end,
    UnitIsUnit = function(a, b) return who(a) ~= nil and who(a) == who(b) end,
    UnitGUID = function(u) return who(u) and "guid-" .. who(u).name end,
    UnitName = function(u) return who(u) and who(u).name end,
    UnitLevel = function(u) return who(u) and who(u).level or 60 end,
    C_SpellBook = { IsSpellKnown = function(id) return w.known ~= nil and w.known[id] == true end },
    UnitClass = function(u) local p = who(u); if p then return p.class, p.class end end,
    UnitHealth = function(u) return Health(who(u).hp) end,
    UnitHealthMax = function(u) return who(u).max end,
    UnitHealthPercent = function(u) return Health(100 * who(u).hp / who(u).max) end,
    UnitGetIncomingHeals = function(u) return who(u).incoming end,
    UnitPower = function(u) return who(u).mana or 100 end,
    UnitPowerMax = function() return 100 end,
    UnitIsDeadOrGhost = function(u) return who(u).hp == 0 end,
    UnitIsConnected = function(u) return not who(u).offline end,
    UnitIsVisible = function() return true end,
    UnitInRange = function(u) return not who(u).far, true end,
    UnitGroupRolesAssigned = function(u) return who(u).role or "NONE" end,
    UnitCanAttack = function(_, u) local p = who(u); return p ~= nil and p.enemy == true end,
    UnitDetailedThreatSituation = function(u) return nil, nil, who(u).threat end,
    UnitThreatSituation = function() return nil end,
    UnitPlayerOrPetInParty = function(u) return InMyParty(who(u)) and true or false end,
    AbbreviateNumbers = function(v) return w.hidden[v] and "(hidden)" or tostring(v) end,
    C_UnitAuras = { GetAuraDataByIndex = function(u, i, filter)
      local n = 0
      for _, a in ipairs((who(u) or {}).auras or {}) do
        local harmful = filter:find("HARMFUL") ~= nil
        if (a.harmful or false) == harmful and (a.mine or not filter:find("PLAYER")) then
          n = n + 1
          if n == i then
            return { name = a.name, icon = a.name, dispelName = a.kind, duration = a.duration or 12, auraInstanceID = a,
              expirationTime = 1000 + (a.duration or 12), sourceUnit = a.mine and "player" or "raid40", spellId = a.id or 1 }
          end
        end
      end
    end },
    -- macros: General (all characters) holds 120, a character 30 (w.macroRoom changes that); a full tab refuses.
    -- MAX_ACCOUNT_MACROS / MAX_CHARACTER_MACROS are left out: the game has them only once its macro window loaded.
    GetNumMacros = function()
      local a, c = 0, 0
      for _, m in ipairs(w.macros) do if m.perChar then c = c + 1 else a = a + 1 end end
      return a, c
    end,
    CreateMacro = function(name, icon, body, perChar)
      local room = w.macroRoom or { account = 120, character = 30 }
      local a, c = 0, 0
      for _, m in ipairs(w.macros) do if m.perChar then c = c + 1 else a = a + 1 end end
      if (perChar and c >= room.character) or (not perChar and a >= room.account) then error("too many macros") end
      table.insert(w.macros, { name = name, icon = icon, body = body, perChar = perChar and true or nil })
    end,
    DeleteMacro = function(i) table.remove(w.macros, i) end,
    EditMacro = function(i, name, icon, body)
      local m = w.macros[i]
      if m then m.name, m.icon, m.body = name or m.name, icon or m.icon, body or m.body end
    end,
    PickupMacro = function(i) w.cursor = w.macros[i] and w.macros[i].name end, -- on the cursor, to drop on a bar
    GetMacroIndexByName = function(name) for i, m in ipairs(w.macros) do if m.name == name then return i end end return 0 end,
    GetMacroInfo = function(i) local m = w.macros[i]; if m then return m.name, m.icon, m.body end end,
    -- action bars: w.bar[slot] = macro index; key bindings: w.binds[command] = key
    GetActionInfo = function(slot) if w.bar[slot] then return "macro", w.bar[slot] end end,
    GetBindingKey = function(cmd) return w.binds[cmd] end,
  }
  for k, v in pairs(opt.globals or {}) do extra[k] = v end
  if extra.C_Spell == nil then -- spell names: the aura lists match buffs by name
    extra.C_Spell = { GetSpellName = function(id) return (opt.spells or {})[id] or "spell " .. id end, IsSpellInRange = function() end }
  end
  w.CreateFrame = extra.CreateFrame
  extra.PTM_CharDB = opt.charDb -- this character's own saved settings (nil: a first login)
  w.ns, w.env = H.Load(opt.db, extra)
  for k, v in pairs(w.names) do rawset(w.env, k, v) end

  -- ===== playing =====
  function w.event(ev, ...)
    for i = 1, #w.frames do
      local f = w.frames[i]
      if f.events and f.events[ev] then Fire(f, "OnEvent", nil, ev, ...) end
    end
  end
  function w.tick(seconds) -- time passes: the attribute driver looks, the screen draws
    if driver then
      local v = Parse(driver[3])
      if driver[1].at[driver[2]] ~= v then w.secure = w.secure + 1; driver[1]:SetAttribute(driver[2], v); w.secure = w.secure - 1 end
    end
    for i = 1, #w.frames do
      local f = w.frames[i]
      if f.scripts.OnUpdate and f:IsVisible() then Fire(f, "OnUpdate", nil, seconds or 0.25) end
    end
  end
  local function Target(p)
    if p == w.target then return end
    w.target = p
    w.event("PLAYER_TARGET_CHANGED")
    w.tick()
  end
  function w.target_(name) Target(w.person(name)) end -- /target someone: a macro, focus, another frame
  function w.enemy() Target({ name = "Boss", class = "WARRIOR", enemy = true, hp = 100, max = 100 }) end
  function w.noTarget() Target(nil) end
  function w.click(frame, button) -- a click, or "/click NAME"
    local f = type(frame) == "string" and w.names[frame] or frame
    assert(f, "no such button: " .. tostring(frame))
    button = button or "LeftButton"
    for _, wr in ipairs(f.wraps.OnClick or {}) do Run(wr.pre, wr.header, f, { named = { button = button } }) end
    local kind = f.at.type or (button == "LeftButton" and (f.at.type1 or f.at["*type1"])) or nil
    if f.protected and kind == "target" and who(f.at.unit) then Target(who(f.at.unit)) end
    for _, s in ipairs(f.scripts.OnClick or {}) do s(f, button) end
    for _, s in ipairs(f.scripts.PostClick or {}) do s(f, button) end
    w.tick()
  end
  function w.levelUp(level, learned) -- learned: spell ids trained at that level
    w.me.level = level
    w.event("PLAYER_LEVEL_UP", level)
    for _, id in ipairs(learned or {}) do w.known = w.known or {}; w.known[id] = true end
    w.event("SPELLS_CHANGED"); w.tick()
  end
  function w.press(key) -- a key on the keyboard
    local b = w.bindings[key]
    if b then w.click(b[1], b[2]) end
    return b ~= nil
  end
  function w.fight() w.event("PLAYER_REGEN_DISABLED"); w.combat = true; w.tick() end
  function w.peace() w.combat = false; w.event("PLAYER_REGEN_ENABLED"); w.tick() end
  local function RosterChanged() Rearrange(); w.event("GROUP_ROSTER_UPDATE"); w.tick() end
  function w.join(g, p) table.insert(w.members, Person(p, g)); RosterChanged() end
  function w.leave(name) -- raid ids after theirs move down by one, as in the game
    for i, p in ipairs(w.members) do if p.name == name then table.remove(w.members, i); break end end
    RosterChanged()
  end
  function w.move(name, g) w.person(name).group = g; RosterChanged() end
  function w.setPet(name, pet)
    local p = w.person(name)
    p.pet = pet and { name = pet, class = "WARRIOR", hp = 100, max = 100, owner = p } or nil
    Rearrange(); w.event("UNIT_PET"); w.tick()
  end

  -- ===== looking =====
  function w.group() return w.ns.cycle:GetAttribute("group") end
  function w.now() return w.target and w.target.name or nil end
  function w.cell(name) -- the raid frame row showing this person
    for btn, row in pairs(w.ns.cells) do
      if btn:IsVisible() and btn.at.unit and (who(btn.at.unit) or {}).name == name then return row, btn end
    end
  end
  function w.button(text, nth) -- a settings tile by its label (nth: when several have the same one)
    local n = 0
    for _, f in ipairs(w.frames) do
      if f.label and f.label:GetText() == text then n = n + 1; if n == (nth or 1) then return f end end
    end
    error("no button says " .. text, 2)
  end
  function w.pick(text, nth) -- click a settings tile; a grayed-out one does nothing
    local b = w.button(text, nth)
    if b:IsEnabled() then w.click(b) end
    return b:IsEnabled()
  end
  function w.errors() -- anything that went wrong, in one line ("" = all good)
    local t = {}
    for _, s in ipairs(w.printed) do if s:find("error") then t[#t + 1] = s end end
    for _, s in ipairs(w.blocked) do t[#t + 1] = "blocked in combat: " .. s end
    return table.concat(t, "; ")
  end
  Rearrange()
  w.combat = opt.combat or false -- a /reload mid-fight: the files load first, then the game locks the frames
  w.event("PLAYER_LOGIN")
  w.event("PLAYER_ENTERING_WORLD")
  w.tick()
  return w
end

-- A raid with these many people per group: "A1".."A5" in group 1, "B1".. in group 2, ... You are A1.
function World.Raid(sizes, opt)
  opt = opt or {}
  opt.raid = {}
  for g, n in pairs(sizes) do
    opt.raid[g] = {}
    for i = 1, n do opt.raid[g][i] = { name = string.char(64 + g) .. i, class = i == 1 and "DRUID" or "WARRIOR" } end
  end
  opt.raid[opt.myGroup or 1][opt.mySpot or 1].me = true
  return World.New(opt)
end
return World
