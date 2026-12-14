-- Party Target Master: styles app / sample target marker styles (pick one in the DESIGNER).
-- A style is a small table: a name, where it sits ("left" of the row, or "around" it), and a build
-- function that draws it from simple shapes with the kit in styles.Shape (d:Rect, d:Tri, d:Fade, d:At,
-- d:Tex, d:Pointer; d.H = size across, d.color = target color). Its "(glow)" / "(glow pulse)" twins: Glow.lua.
-- Adding a style = one more ns.styles.Register call (in this file or a new one in this folder).
local _, ns = ...
local Register = ns.styles.Register

-- Three small triangles, fading in toward the row: ">>>"
Register({ key = "chevrons", name = "Chevrons", desc = "Three triangles, brightest next to the row, nudging in.",
  place = "left",
  build = function(d)
    local h = d.H
    local len = math.floor(h * 0.45 + 0.5)
    local step = len + 2
    d:Size(step * 3 + 1, h)
    for i = 0, 2 do
      local c = d.color
      d:Tri(i * step, len + 1, h, d.DARK, "ARTWORK")
      d:Tri(i * step + 1, len, h - 2, { c[1], c[2], c[3], 0.4 + 0.3 * i })
    end
  end })

-- Just the arrowhead: compact, sharp
Register({ key = "triangle", name = "Triangle", desc = "A solid arrowhead, no shaft. Compact.",
  place = "left",
  build = function(d)
    local h = d.H
    local len = math.floor(h * 0.8 + 0.5)
    d:Size(len + 2, h + 2)
    d:Tri(0, len + 2, h + 2, d.DARK, "ARTWORK")
    d:Tri(1, len, h, d.color)
  end })

-- Round dot (the game's round mask over a plain square)
Register({ key = "dot", name = "Dot", desc = "A round dot left of the row, breathing slowly.",
  place = "left",
  build = function(d)
    local s = math.max(6, math.floor(d.H * 0.6 + 0.5))
    d:Size(s + 4, s + 4)
    local back = d:Rect(0, 0, s + 2, s + 2, d.DARK, "ARTWORK")
    local dot = d:Rect(1, 0, s, s, d.color)
    for _, t in ipairs({ back, dot }) do
      pcall(t.SetMask, t, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") -- square if masks aren't there
    end
  end })

-- A bright bar along the row's side. Its glow (for the "(glow)" twins): a soft fade leading into the bar
Register({ key = "bar", name = "Side bar", desc = "A bright bar down the row's side.",
  place = "left",
  build = function(d)
    local h = d.H
    d:Size(14, h + 2)
    d:Rect(10, 0, 4, h + 2, d.color)
  end,
  glow = function(d)
    d:Fade(0, 0, 10, d.H, d.color, 0, 0.7)
  end })

-- Corner brackets around the whole row: [ ]
Register({ key = "brackets", name = "Brackets", desc = "Corner brackets around the whole row.",
  place = "around", pad = 3,
  build = function(d)
    local c, L, T = d.color, 7, 2
    for _, p in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }) do
      d:At(p[1], 0, 0, L, T, c)
      d:At(p[1], 0, 0, T, L, c)
    end
  end })

-- A bracket the full length of what it marks: "[" beside a row, and under (or over) a group it runs the
-- whole width of the group, arms toward it
Register({ key = "bracket", name = "Bracket", desc = "A bracket the whole length of what it marks: beside a row, or under a whole group.",
  place = "left",
  build = function(d)
    local L = math.max(d.H, d.span or d.H)
    local T, arm = 2, math.max(5, math.floor(d.H * 0.35 + 0.5))
    d:Size(arm + 2, L + 2)
    d:Rect(0, 0, T + 2, L + 2, d.DARK, "ARTWORK") -- dark outline behind, so it reads on any background
    d:At("TOPLEFT", 0, 0, arm + 2, T + 2, d.DARK, "ARTWORK")
    d:At("BOTTOMLEFT", 0, 0, arm + 2, T + 2, d.DARK, "ARTWORK")
    d:Rect(1, 0, T, L, d.color)
    d:At("TOPLEFT", 1, -1, arm, T, d.color)
    d:At("BOTTOMLEFT", 1, 1, arm, T, d.color)
  end,
  -- its glow stays inside the bracket: bright at the spine, fading out toward what it marks (the default
  -- ovals were sized to the whole group under a group: a huge blob)
  glow = function(d)
    local L = math.max(d.H, d.span or d.H)
    local arm = math.max(5, math.floor(d.H * 0.35 + 0.5))
    d:Fade(3, 0, arm, L - 2, d.color, 0.6, 0)
  end })

-- Two-tone arrow: the big arrow with a white core line
Register({ key = "duo", name = "Two-tone arrow", desc = "The big arrow with a white core, extra visible.",
  place = "left",
  build = function(d)
    local H = d.H
    local head, shaftL = math.floor(H * 0.7 + 0.5), math.floor(H * 0.8 + 0.5)
    local shaftH = math.max(4, math.floor(H * 0.45 + 0.5))
    d:Size(shaftL + head + 2, H + 2)
    d:Rect(0, 0, shaftL + 3, shaftH + 2, d.DARK, "ARTWORK")
    d:Tri(shaftL, head + 1, H + 2, d.DARK, "ARTWORK")
    d:Rect(1, 0, shaftL + 1, shaftH, d.color)
    d:Tri(shaftL + 1, head, H, d.color)
    d:Rect(2, 0, shaftL + math.floor(head / 2), 2, { 1, 1, 1, 0.9 }, "OVERLAY")
  end })

-- The game's plain orange arrow (its own colors, not the target color): the first party pointer
Register({ key = "goldarrow", name = "Orange arrow", desc = "The game's small orange arrow, in its own colors.",
  place = "left",
  build = function(d)
    local s = math.max(12, math.floor(d.H * 0.8 + 0.5))
    d:Size(s + 2, s)
    d:Pointer("Interface\\BUTTONS\\UI-MicroStream-Yellow", 0, 0, s, s, { 1, 1, 1 })
  end })
