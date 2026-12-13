-- Party Target Master: styles app / glow twins.
-- Listed in the TOC after every other style file, so each style there gets its twin.
local _, ns = ...
local styles = ns.styles

-- "(glow)" twins: every style that sits beside the row gets a copy with a soft glow behind it,
-- listed right under the original (Arrow, Arrow (glow), Chevrons, Chevrons (glow)...).
-- The glow: a few faint ovals in the target color, stacked and growing, added on top of the colors behind.
-- A style can bring its own instead: glow = function(d) ... end (drawn after its build).
do
  local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask" -- a white disc (used as a picture, not a mask)
  local function Glow(d, w, h)
    local c = d.color
    for i = 4, 1, -1 do
      local t = d:At("CENTER", 0, 0, w + i * 6, h + i * 4, { c[1], c[2], c[3], 0.09 }, "BACKGROUND")
      if pcall(t.SetTexture, t, ROUND) then t:SetVertexColor(c[1], c[2], c[3], 0.09) end
      pcall(t.SetBlendMode, t, "ADD")
    end
  end
  local list, byKey, originals = {}, {}, {}
  for i, st in ipairs(styles.list) do byKey[st.key] = true; originals[i] = st end
  for _, st in ipairs(originals) do -- a copy: registering twins below appends to the list
    list[#list + 1] = st
    local key = st.key .. "_glow"
    if st.place ~= "around" and not st.glowOf and not byKey[key] then
      local base = st
      local twin = { key = key, glowOf = base.key, name = base.name .. " (glow)",
        desc = (base.desc or "") .. " With a soft glow behind it.",
        place = base.place, pad = base.pad, pulse = base.pulse, nudge = base.nudge,
        build = function(d)
          local w, h
          local size = d.Size
          function d.Size(_, sw, sh) w, h = sw, sh; size(_, sw, sh) end
          base.build(d)
          if base.glow then base.glow(d) elseif w and h then Glow(d, w, h) end
        end }
      styles.Register(twin) -- adds it to the end and to the key lookup...
      list[#list + 1] = twin -- ...and here it goes right under its original
    end
  end
  for i = #styles.list, 1, -1 do styles.list[i] = nil end
  for i, st in ipairs(list) do styles.list[i] = st end
end
