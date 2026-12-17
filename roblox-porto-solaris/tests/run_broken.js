const fengari = require('/tmp/luacheck/node_modules/fengari');
const {lua, lauxlib, lualib, to_luastring} = fengari;
const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
lauxlib.luaL_dostring(L, to_luastring(`
dofile("rbxmock_broken.lua")
local ok, e = xpcall(function() dofile("prep_vehicles.lua") dofile("Server.lua") end, debug.traceback)
print("server ok:", ok, ok and "" or e)
local RS = game:GetService("ReplicatedStorage")
print("HUD values:", RS:FindFirstChild("Lugares") ~= nil, RS:FindFirstChild("Pulsar") ~= nil, RS:FindFirstChild("EntrarCarro") ~= nil)
local bases = 0
for _, d in ipairs(workspace:FindFirstChild("Mapa"):GetDescendants()) do if d.Name == "Base" then bases = bases + 1 end end
print("asphalt protected (bases):", bases)
`));
