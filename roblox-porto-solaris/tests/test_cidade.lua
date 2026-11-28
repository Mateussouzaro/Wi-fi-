dofile("rbxmock.lua")
local fails, n = 0, 0
local function check(c, m) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. m) end end
local cam = Instance.new("Camera", workspace) cam.CFrame = CFrame.new(0, 50, 0) workspace.CurrentCamera = cam
_G = _G
local ok, e = xpcall(function() dofile("Cidade.lua") end, debug.traceback)
check(ok, tostring(e))
local C = _G.CidadeTeste
-- clockwise square: (-1000,-1200) -> (1000,-1200) -> (1000,270) -> (-1000,270)
local sq = { Vector3.new(-1000, 0, -1200), Vector3.new(1000, 0, -1200), Vector3.new(1000, 0, 270), Vector3.new(-1000, 0, 270) }
local off = C.offsetPath(sq, 7, true)
-- going +X along z=-1200 the LEFT side (Hong Kong) is -Z (north edge of the road)
check(math.abs(off[1].Z - (-1207)) < 1e-6 and math.abs(off[2].Z - (-1207)) < 1e-6, "keep left on the north road: " .. tostring(off[1]))
check(math.abs(off[2].X - 1007) < 1e-6, "corner miter on the east road: " .. tostring(off[2]))
local r = C.build(off, true, false)
check(math.abs(r.total - 2 * (2014 + 1484)) < 1e-6, "loop length " .. r.total)
check((C.pointAt(r, 0) - off[1]).Magnitude < 1e-6 and (C.pointAt(r, r.total) - off[1]).Magnitude < 1e-6, "loop wraps")
-- ping-pong for trams: comes back
local pp = C.build({ Vector3.new(-900, 0, -140), Vector3.new(900, 0, -140) }, false, true)
check(pp.total == 3600 and (C.pointAt(pp, 2700) - Vector3.new(0, 0, -140)).Magnitude < 1e-6, "tram goes back")
-- a vehicle registered from attributes moves along the road and faces its direction
local folder = Instance.new("Folder", workspace) folder.Name = "Transito"
local m = Instance.new("Model", folder) m.Name = "Taxi"
local root = Instance.new("Part", m) root.CFrame = CFrame.new(0, 2.2, 0) root.Size = Vector3.new(6, 2, 15)
root.PivotOffset = root.CFrame:Inverse()
m.PrimaryPart = root
m:SetAttribute("Rota", "-1000,-1200;1000,-1200;1000,270;-1000,270")
m:SetAttribute("Vel", 70) m:SetAttribute("Fase", 0) m:SetAttribute("Faixa", 7) m:SetAttribute("Y", 0)
C.register(m)
local mv = C.movers[m]
check(mv ~= nil, "registered")
local cf = C.placeAt(mv, 10) -- 700 studs along the north road
check(math.abs(cf.Position.X - (-1007 + 700 + 0)) < 8 and math.abs(cf.Position.Z + 1207) < 0.01, "position after 10 s: " .. tostring(cf.Position))
check(cf.LookVector.X > 0.99, "faces +X")
MOCK_TIME = 10
cam.CFrame = CFrame.new(-300, 10, -1200)
FIRE(game:GetService("RunService").RenderStepped)
check((m:GetPivot().Position - cf.Position).Magnitude < 0.01, "model moved by RenderStepped")
check(math.abs(root.Position.Y - (2.2 + 0.25)) < 0.01, "body stays above the road (pivot on the ground)")
-- turning smoothly at the corner (look-ahead)
local corner = (2014) / 70
local cfc = C.placeAt(mv, corner - 0.05)
check(cfc.LookVector.Z > 0.1 and cfc.LookVector.X > 0.1, "starts turning before the corner")
-- traffic lights never both green
local both = false
for t = 0, 48, 0.5 do if C.lightState("A", t) == "g" and C.lightState("B", t) == "g" then both = true end end
check(not both, "A and B are never green together")

-- 3D routes (Ponte Solaris): heights are read, the lane offset stays horizontal, vehicles pitch on the ramp
local pts = C.parse("-695,286,0;-695,466,18;-695,846,18")
check(#pts == 3 and pts[2].Y == 18 and pts[2].Z == 466, "3D route parsed: " .. tostring(pts[2]))
local flat = C.parse("10,20;30,40")
check(#flat == 2 and flat[1].Y == 0 and flat[2].X == 30 and flat[2].Z == 40, "2D routes still parse")
local o3 = C.offsetPath(pts, 5, false)
check(math.abs(o3[1].Y) < 1e-6 and math.abs(o3[2].Y - 18) < 1e-6 and math.abs(o3[1].X - (-690)) < 1e-6, "lane offset is horizontal: " .. tostring(o3[1]))
local mv3 = { route = C.build(pts, false, true), vel = 30, fase = 0, y = 0.25 }
local up = C.placeAt(mv3, 3) -- 90 studs up the ramp
check(up.Position.Y > 5 and up.Position.Y < 13 and up.LookVector.Y > 0.05, "climbs the ramp nose up: " .. tostring(up.Position) .. " look " .. tostring(up.LookVector))
-- walkers bounce, birds glide, both stay near their route
local mvw = { route = C.build({ Vector3.new(0, 0, 0), Vector3.new(0, 0, 100) }, false, true), vel = 5, fase = 0, y = 0.25, anda = true }
local maxB = 0
for t = 0, 2, 0.05 do maxB = math.max(maxB, C.placeAt(mvw, t).Position.Y - 0.25) end
check(maxB > 0.2 and maxB <= 0.31, "steps bounce " .. maxB)
-- elevator: stops at every floor, never leaves the shaft range, moves smoothly
local LV = { 0.3, 14, 28, 42 }
local seen, lo, hi, jump = {}, 1e9, -1e9, 0
local prev = C.elevatorY(LV, 0)
for t = 0, 80, 0.05 do
	local y = C.elevatorY(LV, t)
	lo, hi = math.min(lo, y), math.max(hi, y)
	jump = math.max(jump, math.abs(y - prev))
	prev = y
	for i, l in ipairs(LV) do if math.abs(y - l) < 1e-9 then seen[i] = true end end
end
check(seen[1] and seen[2] and seen[3] and seen[4], "elevator stops at every floor")
check(lo >= 0.3 - 1e-9 and hi <= 42 + 1e-9 and jump < 0.5, "elevator range and smooth: " .. lo .. " " .. hi .. " " .. jump)
-- barrier: closed horizontal, open raised, arm stays attached to its post
local g = { pivot = CFrame.new(10, 3.5, 4), dir = 1, len = 16, a = 0 }
local c0 = C.gateCFrame(g)
check(math.abs(c0.Position.X - 18) < 1e-6 and math.abs(c0.Position.Y - 3.5) < 1e-6, "closed arm across the lane")
g.a = 1
local c1 = C.gateCFrame(g)
check(c1.Position.Y > 10 and c1.Position.X > 10 and c1.Position.X < 11.5, "open arm points up: " .. tostring(c1.Position))
local gl = { pivot = CFrame.new(10, 3.5, 4), dir = -1, len = 16, a = 1 }
local c2 = C.gateCFrame(gl)
check(c2.Position.Y > 10 and c2.Position.X < 10 and c2.Position.X > 8.5, "left arm also goes up: " .. tostring(c2.Position))
print(string.format("%d checks, %d failed", n, fails))
