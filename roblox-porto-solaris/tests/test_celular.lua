dofile("rbxmock.lua")
local fails, n = 0, 0
local function check(c, m) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. m) end end
local Players, RS, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("Lighting")
local player = Instance.new("Player") player.UserId = 7 player.Name = "Teus" Players.LocalPlayer = player
local pg = Instance.new("PlayerGui", player) pg.Name = "PlayerGui"
local bp = Instance.new("Backpack", player) bp.Name = "Backpack"
local tool = Instance.new("Tool", bp) tool.Name = "Celular"
local cam = Instance.new("Camera", workspace) cam.ViewportSize = Vector2.new(844, 390) workspace.CurrentCamera = cam
local folder = Instance.new("Folder", RS) folder.Name = "Celular"
local chamar = Instance.new("RemoteFunction", folder) chamar.Name = "ChamarCarro"
local reboque = Instance.new("RemoteFunction", folder) reboque.Name = "Reboque"
local calls = {}
chamar.InvokeServer = function(_, nome) table.insert(calls, { "chamar", nome }) return true end
reboque.InvokeServer = function(_, acao) table.insert(calls, { "reboque", acao }) return false, "semcarro" end
local lugares = Instance.new("StringValue", RS) lugares.Name = "Lugares"
lugares.Value = "meet|Encontro Solaris|105|0|75;toquio|Tóquio Neon|850|1300|90;kyoto|Kyoto|400|1300|90"
local atmo = Instance.new("Atmosphere", Lighting) atmo.Density = 0.34 atmo.Haze = 1
local clouds = Instance.new("Clouds", workspace.Terrain) clouds.Cover = 0.55 clouds.Density = 0.6
Lighting.ClockTime = 14
local char = Instance.new("Model", workspace) char.Name = "Teus"
local hum = Instance.new("Humanoid", char) hum.Name = "Humanoid"
local equipped = nil
hum.EquipTool = function(_, t) equipped = t t.Parent = char end
hum.UnequipTools = function() if equipped then equipped.Parent = bp equipped = nil end end
local hrp = Instance.new("Part", char) hrp.Name = "HumanoidRootPart" hrp.CFrame = CFrame.new(100, 3, 10)
player.Character = char
player:SetAttribute("Carros", "|Superbo|Pontis G8|")

local ok, e = xpcall(function() dofile("Celular.lua") end, debug.traceback)
check(ok, "Celular.lua runs: " .. tostring(e))
local C = _G.CelularTeste
local gui = pg:FindFirstChild("Celular")
check(gui ~= nil and C ~= nil, "phone GUI built")
-- the 9 apps
local names = 0 for _ in pairs(C.apps) do names = names + 1 end
check(names == 9, "nine apps: " .. names)
-- landscape phone on a short phone screen, portrait on a tall one
check(C.landscape() == true and C.phone.Size.X.Offset > C.phone.Size.Y.Offset, "landscape phone on a 844x390 screen")
cam.ViewportSize = Vector2.new(1920, 1080) C.fit()
check(C.landscape() == false and C.phone.Size.Y.Offset > C.phone.Size.X.Offset, "portrait phone on a big screen")
cam.ViewportSize = Vector2.new(844, 390) C.fit()
-- open: visible and holding the phone; close: tool back in the backpack
C.open()
check(C.isOpen() and C.phone.Visible, "opens")
check(tool.Parent == char, "the character holds the phone (tool equipped)")
C.close()
check(not C.phone.Visible and tool.Parent == bp, "closes and puts the phone away")
-- not while driving
hum.SeatPart = Instance.new("VehicleSeat")
C.open()
check(tool.Parent == bp, "no phone in the hand while driving")
C.close()
hum.SeatPart = nil
-- keys: my cars, CHAMAR calls the server with the car name
C.open()
C.opens.Chaves()
check(C.pages.Chaves.Visible, "keys page")
local callBtns = {}
for _, d in ipairs(C.keysBody:GetDescendants()) do if d.ClassName == "TextButton" and d.Text == "CHAMAR" then table.insert(callBtns, d) end end
check(#callBtns == 2, "one CHAMAR per owned car: " .. #callBtns)
FIRE(callBtns[1].MouseButton1Click)
check(calls[1] and calls[1][1] == "chamar" and calls[1][2] == "Superbo", "calls the right car")
-- roadside help reports the server answer
C.open()
C.opens.Socorro()
for _, d in ipairs(C.pages.Socorro:GetDescendants()) do if d.ClassName == "TextButton" and d.Text:find("Desvirar") then FIRE(d.MouseButton1Click) end end
check(calls[2] and calls[2][2] == "desvirar", "desvirar asks the server")
-- camera settings change the camera and the local effects
C.opens.Camera()
check(C.camPanel.Visible and not C.phone.Visible, "camera panel replaces the phone")
C.sliders.fov.set(95)
check(cam.FieldOfView == 95, "FOV slider: " .. tostring(cam.FieldOfView))
C.sliders.blur.set(12)
check(C.fx.blur.Enabled and C.fx.blur.Size == 12, "blur slider")
C.sliders.focus.set(40)
check(C.fx.dof.Enabled and C.fx.dof.FocusDistance == 40, "focus distance")
C.sliders.sat.set(-100)
check(C.fx.cc.Enabled and math.abs(C.fx.cc.Saturation + 1) < 1e-9, "saturation (black and white)")
C.sliders.time.set(21.5)
FIRE(game:GetService("RunService").RenderStepped, 0.016)
check(C.cam.time == 21.5, "time of day slider")
C.reset()
check(cam.FieldOfView == 70 and not C.fx.blur.Enabled and not C.fx.dof.Enabled and not C.fx.cc.Enabled and C.cam.time == -1, "reset puts everything back")
-- hide UI: other ScreenGuis off, one tap brings them back
local hud = Instance.new("ScreenGui", pg) hud.Name = "PortoSolaris" hud.Enabled = true
FIRE(C.hideUi.MouseButton1Click)
check(hud.Enabled == false and gui.Enabled ~= false and C.backTap.Visible, "hide UI")
FIRE(C.backTap.MouseButton1Click)
check(hud.Enabled == true and not C.backTap.Visible, "tap brings the UI back")
-- weather: rain makes a rain emitter, sun brings back the original sky
C.setWeather("chuva")
check(C.rain() ~= nil and clouds.Cover > 0.9 and atmo.Density > 0.4, "rain")
C.setWeather("sol")
check(C.rain() == nil and math.abs(clouds.Cover - 0.55) < 1e-9 and math.abs(atmo.Density - 0.34) < 1e-9, "sun restores the sky")
-- GPS: places listed nearest first, a marker and a guide
check(#C.places == 3, "places from Lugares")
C.open()
C.opens.GPS()
local first = nil
for _, d in ipairs(C.gpsBody:GetChildren()) do if d.ClassName == "TextButton" and d.LayoutOrder == 1 then first = d end end
check(first and first.Text:find("Encontro"), "nearest place first: " .. tostring(first and first.Text))
C.startGps(C.places[2])
check(C.gps() and C.gps().marker and C.gps().marker.Parent == cam, "GPS marker")
C.stopGps()
check(C.gps() == nil, "GPS stops")
check(C.distanceText(5000) == "1.4 km" and C.distanceText(100) == "30 m", "distance text " .. C.distanceText(5000) .. " " .. C.distanceText(100))
print(string.format("celular: %d checks, %d failed", n, fails))
