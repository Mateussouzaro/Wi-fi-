dofile("test_cinema.lua")
local Catalogo = require(game:GetService("ReplicatedStorage").Catalogo)
local C = _G.CinemaTeste
local V = Vector3.new
local k = { c = V(18, 0, 0), f = V(0, 0, -1), r = V(1, 0, 0), u = V(0, 1, 0), L = 16, W = 7, H = 3 }
local out = {}
for i = 0, 65 do
	local t = 1.75 + i / 30
	local cf, fov = C.shotAt(t, k)
	local dy = Catalogo.pulsoOffset("pulse", t, 4.5).Position.Y -- a 4.5-stud tall car
	local m = { cf:GetComponents() }
	table.insert(out, string.format('{"t":%.3f,"p":[%.3f,%.3f,%.3f],"r":[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f],"fov":%.1f,"dim":1,"dy":%.4f}', t, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12], fov, dy))
end
_CAMS = "[" .. table.concat(out, ",") .. "]"
