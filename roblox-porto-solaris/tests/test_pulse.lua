dofile("rbxmock.lua")
local fails, n = 0, 0
local function check(c, m) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. m) end end
local RS = game:GetService("ReplicatedStorage")
local Catalogo = require(RS.Catalogo)
-- 1) the waveform matches the reference measurement (1.5 Hz sine, ~2 % of the height)
local H = 6
local ys = {}
for i = 0, 89 do ys[i] = Catalogo.pulsoOffset("pulse", i / 30, H).Position.Y end -- 3 s at 30 fps
local crossings = 0
for i = 1, 89 do if (ys[i - 1] < 0) ~= (ys[i] < 0) then crossings = crossings + 1 end end
check(math.abs(crossings / 2 / 3 - 1.5) < 0.2, "1.5 bounces per second (" .. crossings / 2 / 3 .. ")")
local mx = 0 for i = 0, 89 do mx = math.max(mx, math.abs(ys[i])) end
check(math.abs(mx / H - 0.022) < 0.003, "amplitude 2.2 % of the car height (" .. mx / H .. ")")
check(Catalogo.pulsoOffset(nil, 1, H).Position.Magnitude == 0, "off = no movement")
local d = Catalogo.pulsoOffset("dance", 0.5, H)
check(math.abs(d.RightVector.Y) > 0.01 or math.abs(d.LookVector.Y) > 0.01, "dance rocks the car")
-- 2) the client moves the car body (seat) and the posed player on it
local Players = game:GetService("Players")
Players.LocalPlayer = Instance.new("Player")
local cam = Instance.new("Camera", workspace) cam.CFrame = CFrame.new(0, 10, 30) workspace.CurrentCamera = cam
local V = Vector3.new
local car = Instance.new("Model", workspace) car.Name = "Superbo"
local seat = Instance.new("VehicleSeat", car) seat.Name = "DriveSeat" seat.Size = V(2, 1, 2) seat.CFrame = CFrame.new(0, 2.5, 0) seat.Anchored = true
local body = Instance.new("Part", car) body.Size = V(7, 5, 16) body.CFrame = CFrame.new(0, 2.5, 0) body.Anchored = false
car:SetAttribute("Pulse", "pulse") car:SetAttribute("PulseT0", 0) car:SetAttribute("PulseBase", seat.CFrame)
local plr = Instance.new("Player") local char = Instance.new("Model", workspace) plr.Character = char
local anchor = Instance.new("Part", char) anchor.Name = "PoseAncora" anchor.CFrame = CFrame.new(0, 6, -4) anchor.Anchored = true
local link = Instance.new("ObjectValue", anchor) link.Name = "Carro" link.Value = car
Players.GetPlayers = function() return { plr } end
local ok, e = xpcall(function() dofile("Cidade.lua") end, debug.traceback)
check(ok, tostring(e))
local C = _G.CidadeTeste
C.scanPulse()
check(C.pulsing[car] ~= nil, "pulsing car found")
MOCK_TIME = 1 / 6 -- a quarter period: top of the bounce
FIRE(game:GetService("RunService").RenderStepped)
local top = seat.Position.Y - 2.5
check(math.abs(top - 0.022 * 5) < 0.02, "seat (body) raised by the bounce: " .. top)
check(math.abs(anchor.Position.Y - (6 + top)) < 1e-6, "the posed player rides with the car")
car:SetAttribute("Pulse", nil)
C.scanPulse()
check(math.abs(seat.Position.Y - 2.5) < 1e-6 and math.abs(anchor.Position.Y - 6) < 1e-6, "back to rest when the pulse stops")
-- a display car (every part anchored) is welded to its seat on this device while it pulses
local show = Instance.new("Model", workspace) show.Name = "Vitrine"
local sseat = Instance.new("VehicleSeat", show) sseat.Name = "DriveSeat" sseat.CFrame = CFrame.new(50, 2.5, 0) sseat.Anchored = true sseat.Size = V(2, 1, 2)
local panels = {}
for i = 1, 5 do local p = Instance.new("Part", show) p.Anchored = true p.Size = V(1, 1, 1) p.CFrame = CFrame.new(50, 2, i) table.insert(panels, p) end
show:SetAttribute("Pulse", "dance") show:SetAttribute("PulseT0", 0) show:SetAttribute("PulseBase", sseat.CFrame)
C.scanPulse()
local allFree = true
for _, p in ipairs(panels) do if p.Anchored then allFree = false end end
local welds = 0 for _, c in ipairs(sseat:GetChildren()) do if c.ClassName == "WeldConstraint" then welds = welds + 1 end end
check(allFree and welds == 5, "display car: parts welded to the seat and released locally (one part moves)")
show:SetAttribute("Pulse", nil)
C.scanPulse()
local allBack = true
for _, p in ipairs(panels) do if not p.Anchored then allBack = false end end
welds = 0 for _, c in ipairs(sseat:GetChildren()) do if c.ClassName == "WeldConstraint" then welds = welds + 1 end end
check(allBack and welds == 0, "display car restored (anchored again, welds removed)")
print(string.format("pulse: %d checks, %d failed", n, fails))
