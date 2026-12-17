-- The README is the CurseForge description plus a GitHub-only end, so the two pages never say different things
local H = require("harness")
local function Read(path)
  local f = assert(io.open(H.root .. "/" .. path))
  local s = f:read("*a"):gsub("\r", "")
  f:close()
  return s
end
local function Plain(s) return (s:gsub("%s*<!%-%-.-%-%->", ""):gsub("%s+$", "")) end -- without comments (the GIF spot)
H.group("docs")
H.test("README = docs/curseforge-description.md, then a GitHub-only end", function()
  local readme = Read("README.md")
  local cut = assert(readme:find("<!-- GitHub only", 1, true), "the 'GitHub only' comment is in the README")
  local a, b = Plain(readme:sub(1, cut - 1)), Plain(Read("docs/curseforge-description.md"))
  local i = 1
  while i <= #a and a:sub(i, i) == b:sub(i, i) do i = i + 1 end
  H.ok(a == b, "they differ at: " .. a:sub(i, i + 60) .. " / " .. b:sub(i, i + 60))
end)
H.test("every picture in the README and description is in the repo", function()
  for _, page in ipairs({ "README.md", "docs/curseforge-description.md" }) do
    for path in Plain(Read(page)):gmatch("%((%S-art/screenshots/[^)]+)%)") do
      path = path:match("art/screenshots/.+$")
      local f = io.open(H.root .. "/" .. path, "rb")
      H.ok(f, page .. ": " .. path .. " is missing"); f:close()
    end
  end
end)
