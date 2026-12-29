dofile("test_cinema.lua")
local C = _G.CinemaTeste
local V = Vector3.new
local k = { c = V(18, 0, 0), f = V(0, 0, -1), r = V(1, 0, 0), u = V(0, 1, 0), L = 16, W = 7, H = 3, m = math.sqrt((9 / 16) / (1600 / 720)) }
local out = {}
for _, t in ipairs({ 0.85, 2.83, 5.1, 7.4, 9.75, 12.15, 15.4 }) do
	local cf, fov, dim = C.shotAt(t, k)
	local m = { cf:GetComponents() }
	table.insert(out, string.format('{"t":%.2f,"p":[%.3f,%.3f,%.3f],"r":[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f],"fov":%.1f,"dim":%.2f}', t, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12], fov, dim))
end
_CAMS = "[" .. table.concat(out, ",") .. "]"
