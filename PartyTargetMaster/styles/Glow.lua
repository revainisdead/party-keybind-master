-- Party Target Master: styles app / glow twins (the pulsing versions).
-- Listed in the TOC after every other style file, so each style there gets its twin.
local _, ns = ...
local styles = ns.styles

-- "(glow)" twins: every style gets a copy that pulses (dims and brightens) and nudges toward what it points
-- at, listed right under the original (Arrow, Arrow (glow), Chevrons, Chevrons (glow)...). The originals
-- stay still. How strong: the style's pulse (dim to) and nudge (pixels).
do
  local list, byKey, originals = {}, {}, {}
  for i, st in ipairs(styles.list) do byKey[st.key] = true; originals[i] = st end
  for _, st in ipairs(originals) do -- a copy: registering twins below appends to the list
    list[#list + 1] = st
    local key = st.key .. "_glow"
    if not st.glowOf and not byKey[key] then
      local base = st
      local twin = { key = key, glowOf = base.key, name = base.name .. " (glow)",
        desc = (base.desc or "") .. " Pulses.", pulses = true,
        place = base.place, pad = base.pad, pulse = base.pulse or 0.4, nudge = base.nudge, build = base.build }
      styles.Register(twin) -- adds it to the end and to the key lookup...
      list[#list + 1] = twin -- ...and here it goes right under its original
    end
  end
  for i = #styles.list, 1, -1 do styles.list[i] = nil end
  for i, st in ipairs(list) do styles.list[i] = st end
end
