dofile("test_poses.lua") -- builds the 4 posed dummies (C4 lies on a 7x3x16 slab at x=18)
local fails, n = 0, 0
local function check(c, m) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. m) end end
local Players = game:GetService("Players")
local pg = Instance.new("PlayerGui", Players.LocalPlayer) pg.Name = "PlayerGui"
local cam = Instance.new("Camera", workspace) cam.ViewportSize = Vector2.new(844, 390) workspace.CurrentCamera = cam
local ok, e = xpcall(function() dofile("Cinema.lua") end, debug.traceback)
check(ok, tostring(e))
local C = _G.CinemaTeste
-- the cuts measured on the reference (ffmpeg scdet) and its end
local REF = { 1.70, 3.96667, 6.26667, 8.60, 10.90, 13.43333 }
for i, t in ipairs(REF) do
	check(math.abs(C.CUTS[i + 1] - t) <= 0.08, string.format("cut %d at %.3f (ref %.3f)", i, C.CUTS[i + 1], t))
end
check(math.abs(C.CUTS[#C.CUTS] - 17.467) < 0.05, "same length as the reference")
check(math.abs(C.DIM - 39 / 160) < 0.03, "dim: overlay transparency = remaining brightness (160 -> 39)")
-- the car frame of the slab (front = -Z)
local V = Vector3.new
local k = { c = V(18, 0, 0), f = V(0, 0, -1), r = V(1, 0, 0), u = V(0, 1, 0), L = 16, W = 7, H = 3 }
local function rel(cf) local p = cf.Position - k.c return p:Dot(k.f), p:Dot(k.r), p:Dot(k.u) end
local expect = { -- shot: in front?, right side?, above?
	{ function(f, r, u) return f > 16 and r < -8 and u < 3 end, "1 low, far, front-left" },
	{ function(f, r, u) return f > 8 and r < -5 and u > 3 end, "2 front-left 3/4, eye level" },
	{ function(f, r, u) return u > 10 end, "3 overhead on the hood" },
	{ function(f, r, u) return f < -20 and math.abs(r) < 1 and u < 3 end, "4 straight behind, low" },
	{ function(f, r, u) return r < -15 and u < 2 end, "5 side, ground level" },
	{ function(f, r, u) return f < -10 and r > 8 and u < 1.5 end, "6 low rear-right 3/4" },
	{ function(f, r, u) return f < -10 and r > 8 and u < 1.5 end, "7 same framing, dimmed" },
}
local mids = { 0.85, 2.83, 5.1, 7.4, 9.75, 12.15, 15.4 }
for i, t in ipairs(mids) do
	local cf, fov, dim, shot = C.shotAt(t, k)
	check(shot == i, "shot index at " .. t)
	check(expect[i][1](rel(cf)), "shot " .. expect[i][2])
	check((i == 7) == (dim < 1), "dim only on the last shot")
end
-- shot 3: windscreen up on screen, i.e. camera up vector points to the back of the car
local cf3 = C.shotAt(5.1, k)
check(cf3.UpVector:Dot(k.f) < -0.5, "overhead: windscreen at the top of the screen")
-- shot 6 is tilted
local cf6 = C.shotAt(12.15, k)
check(math.abs(cf6.RightVector.Y) > 0.15, "dutch angle on the low rear shot")
-- landscape screens: the camera comes closer (k.m), the overhead shot does not change
local k2 = {} for kk, v in pairs(k) do k2[kk] = v end
k2.m = 0.5
local look1 = k.c + k.u * (k.H * 0.45)
local d1 = (C.shotAt(0.85, k).Position - look1).Magnitude
local d2 = (C.shotAt(0.85, k2).Position - look1).Magnitude
check(d2 < d1 * 0.75, "landscape: shot 1 closer")
check((C.shotAt(5.1, k).Position - C.shotAt(5.1, k2).Position).Magnitude < 1e-6, "overhead unchanged")
print(string.format("cinema: %d checks, %d failed", n, fails))
-- camera list for the renderer, 2 frames per second like the reference sheets
local out = {}
for i = 0, 34 do
	local t = i * 0.5 + 0.05
	local cf, fov, dim = C.shotAt(t, k)
	local m = { cf:GetComponents() }
	table.insert(out, string.format('{"t":%.2f,"p":[%.3f,%.3f,%.3f],"r":[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f],"fov":%.1f,"dim":%.2f}', t, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12], fov, dim))
end
_CAMS = "[" .. table.concat(out, ",") .. "]"
