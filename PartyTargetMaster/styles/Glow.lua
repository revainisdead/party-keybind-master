-- Party Target Master: styles app / glow twins: "(glow)" and "(glow pulse)" of every side style.
-- Listed in the TOC after every other style file, so each style there gets its twin.
local _, ns = ...
local styles = ns.styles

-- Every style that sits beside its target gets two twins, listed right under it:
--   "<name> (glow)"        the style plus a soft glow behind it, still
--   "<name> (glow pulse)"  the same, and only the glow breathes (the shape stays solid and still)
-- The glow: the style's own (glow = function(d)), else a few faint ovals in its color.
-- (Designer rule: a new look is a new style here, never a setting in the Designer.)
do
  local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask" -- a white disc (used as a picture, not a mask)
  local function Ovals(d, w, h)
    local c = d.color
    for i = 4, 1, -1 do
      local t = d:At("CENTER", 0, 0, w + i * 6, h + i * 4, { c[1], c[2], c[3], 0.09 }, "BACKGROUND")
      if pcall(t.SetTexture, t, ROUND) then t:SetVertexColor(c[1], c[2], c[3], 0.09) end
      pcall(t.SetBlendMode, t, "ADD")
    end
  end
  local function Twin(base, key, name, pulses)
    return { key = key, glowOf = base.key, name = name, pulses = pulses,
      desc = (base.desc or "") .. (pulses and " A soft glow behind it, breathing." or " A soft glow behind it."),
      place = base.place, pad = base.pad, pulse = base.pulse,
      build = function(d)
        local w, h
        local size = d.Size
        function d.Size(_, sw, sh) w, h = sw, sh; size(_, sw, sh) end
        base.build(d)
        d.glowing = true -- what's drawn now goes on the glow layer
        if base.glow then base.glow(d) elseif w and h then Ovals(d, w, h) end
        d.glowing = false
      end }
  end
  local list, byKey, originals = {}, {}, {}
  for i, st in ipairs(styles.list) do byKey[st.key] = true; originals[i] = st end
  table.sort(originals, function(x, y) return x.name < y.name end) -- the Designer lists them A to Z
  for _, st in ipairs(originals) do -- a copy: registering twins below appends to the list
    list[#list + 1] = st
    if st.place ~= "around" and not st.glowOf and not byKey[st.key .. "_glow"] then
      for _, tw in ipairs({ Twin(st, st.key .. "_glow", st.name .. " (glow)", false),
        Twin(st, st.key .. "_pulse", st.name .. " (glow pulse)", true) }) do
        styles.Register(tw) -- adds it to the end and to the key lookup...
        list[#list + 1] = tw -- ...and here it goes right under its original
      end
    end
  end
  for i = #styles.list, 1, -1 do styles.list[i] = nil end
  for i, st in ipairs(list) do styles.list[i] = st end
end
