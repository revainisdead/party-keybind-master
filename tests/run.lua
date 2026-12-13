-- Runs every tests/test_*.lua. Usage (Lua 5.1, from the repo root): lua5.1 tests/run.lua
package.path = "./tests/?.lua;" .. package.path
local H = require("harness")
H.root = "."
local p = io.popen("ls tests/test_*.lua")
for f in p:lines() do dofile(f) end
p:close()
os.exit(H.run() and 0 or 1)
