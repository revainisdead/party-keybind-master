-- Party Target Master: sample target marker styles (pick one in the DESIGNER).
-- A style is a small table: a name, where it sits ("left" of the row, or "around" it), how it
-- pulses / nudges, and a build function that draws it from simple shapes with the kit in
-- Row:ShapeTarget (d:Rect, d:Tri, d:Fade, d:At, d:Tex; d.H = row height, d.color = target color).
-- d:Part(key, label, default) names the pieces drawn next and returns their color: the Designer lets
-- players click a part and recolor it.
-- Adding a style = one more RegisterTargetStyle call (in this file or a new one in this folder).
local _, ns = ...
local Register = ns.RegisterTargetStyle

-- Three small triangles, fading in toward the row: ">>>"
Register({ key = "chevrons", name = "Chevrons", desc = "Three triangles, brightest next to the row, nudging in.",
  place = "left", pulse = 0.5, nudge = 3,
  build = function(d)
    local h = d.H
    local len = math.floor(h * 0.45 + 0.5)
    local step = len + 2
    d:Size(step * 3 + 1, h)
    local dark = d:Part("outline", "Outline", d.DARK)
    for i = 0, 2 do
      d:Tri(i * step, len + 1, h, dark, "ARTWORK")
    end
    for i = 0, 2 do -- counted from the row: 1 is the brightest, next to it
      local n = 3 - i
      local c = d:Part("chevron" .. n, "Chevron " .. n, d.color)
      d:Tri(i * step + 1, len, h - 2, { c[1], c[2], c[3], 0.4 + 0.3 * i })
    end
  end })

-- Just the arrowhead: compact, sharp
Register({ key = "triangle", name = "Triangle", desc = "A solid arrowhead, no shaft. Compact.",
  place = "left", pulse = 0.4, nudge = 3,
  build = function(d)
    local h = d.H
    local len = math.floor(h * 0.8 + 0.5)
    d:Size(len + 2, h + 2)
    d:Tri(0, len + 2, h + 2, d:Part("outline", "Outline", d.DARK), "ARTWORK")
    d:Tri(1, len, h, d:Part("head", "Triangle", d.color))
  end })

-- Round dot (the game's round mask over a plain square)
Register({ key = "dot", name = "Dot", desc = "A round dot left of the row, breathing slowly.",
  place = "left", pulse = 0.25, nudge = 0,
  build = function(d)
    local s = math.max(6, math.floor(d.H * 0.6 + 0.5))
    d:Size(s + 4, s + 4)
    local back = d:Rect(0, 0, s + 2, s + 2, d:Part("outline", "Outline", d.DARK), "ARTWORK")
    local dot = d:Rect(1, 0, s, s, d:Part("dot", "Dot", d.color))
    for _, t in ipairs({ back, dot }) do
      pcall(t.SetMask, t, "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask") -- square if masks aren't there
    end
  end })

-- A glowing bar along the row's left side
Register({ key = "bar", name = "Side bar", desc = "A bright bar down the row's left side with a soft glow.",
  place = "left", pulse = 0.4, nudge = 0,
  build = function(d)
    local h = d.H
    d:Size(14, h + 2)
    d:Fade(0, 0, 10, h, d:Part("glow", "Glow", d.color), 0, 0.7)
    d:Rect(10, 0, 4, h + 2, d:Part("bar", "Bar", d.color))
  end })

-- Corner brackets around the whole row: [ ]
Register({ key = "brackets", name = "Brackets", desc = "Corner brackets around the whole row.",
  place = "around", pad = 3, pulse = 0.45, nudge = 0,
  build = function(d)
    local L, T = 7, 2
    local names = { TOPLEFT = "Top left", TOPRIGHT = "Top right", BOTTOMLEFT = "Bottom left", BOTTOMRIGHT = "Bottom right" }
    for _, p in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }) do
      local c = d:Part(p[1]:lower(), names[p[1]], d.color)
      d:At(p[1], 0, 0, L, T, c)
      d:At(p[1], 0, 0, T, L, c)
    end
  end })

-- Soft glow around the row's edges
Register({ key = "glow", name = "Glow", desc = "A soft glow around the row, pulsing.",
  place = "around", pad = 4, pulse = 0.3, nudge = 0,
  build = function(d)
    local c, g = d:Part("glow", "Glow", d.color), 4
    local top = d:At("TOPLEFT", 0, 0, 1, g, c); top:SetPoint("TOPRIGHT")
    top:SetTexture("Interface\\Buttons\\WHITE8X8")
    top:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], 0), CreateColor(c[1], c[2], c[3], 0.8))
    local bot = d:At("BOTTOMLEFT", 0, 0, 1, g, c); bot:SetPoint("BOTTOMRIGHT")
    bot:SetTexture("Interface\\Buttons\\WHITE8X8")
    bot:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], 0.8), CreateColor(c[1], c[2], c[3], 0))
    local left = d:At("TOPLEFT", 0, 0, g, 1, c); left:SetPoint("BOTTOMLEFT")
    left:SetTexture("Interface\\Buttons\\WHITE8X8")
    left:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], 0.8), CreateColor(c[1], c[2], c[3], 0))
    local right = d:At("TOPRIGHT", 0, 0, g, 1, c); right:SetPoint("BOTTOMRIGHT")
    right:SetTexture("Interface\\Buttons\\WHITE8X8")
    right:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], 0), CreateColor(c[1], c[2], c[3], 0.8))
  end })

-- Two-tone arrow: the big arrow with a white core line
Register({ key = "duo", name = "Two-tone arrow", desc = "The big arrow with a white core, extra visible.",
  place = "left", pulse = 0.35, nudge = 4,
  build = function(d)
    local H = d.H
    local head, shaftL = math.floor(H * 0.7 + 0.5), math.floor(H * 0.8 + 0.5)
    local shaftH = math.max(4, math.floor(H * 0.45 + 0.5))
    d:Size(shaftL + head + 2, H + 2)
    local dark = d:Part("outline", "Outline", d.DARK)
    d:Rect(0, 0, shaftL + 3, shaftH + 2, dark, "ARTWORK")
    d:Tri(shaftL, head + 1, H + 2, dark, "ARTWORK")
    d:Rect(1, 0, shaftL + 1, shaftH, d:Part("shaft", "Shaft", d.color))
    d:Tri(shaftL + 1, head, H, d:Part("head", "Head", d.color))
    d:Rect(2, 0, shaftL + math.floor(head / 2), 2, d:Part("core", "Core line", { 1, 1, 1, 0.9 }), "OVERLAY")
  end })
