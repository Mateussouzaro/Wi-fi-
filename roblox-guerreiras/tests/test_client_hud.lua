dofile("rbxmock.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + math.random() * (b - a) end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
MOCK_TIME = 1000
local Players = game:GetService("Players")
local plist = {}
function Players.GetPlayers() return plist end
function Players.GetPlayerFromCharacter(_, ch) for _, p in ipairs(plist) do if p.Character == ch then return p end end end
local p = Instance.new("Player")
p.Name = "Ana" p.DisplayName = "Ana" p.UserId = 1
local pg = Instance.new("PlayerGui") pg.Name = "PlayerGui" pg.Parent = p
local ch = Instance.new("Model") ch.Name = "Ana" ch.Parent = workspace
local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Parent = ch
local hum = Instance.new("Humanoid") hum.Health = 100 hum.MaxHealth = 100 hum.Parent = ch
hum.MoveDirection = Vector3.new(0, 0, 0)
hum.RigType = Enum.HumanoidRigType.R15
local animator = Instance.new("Animator") animator.Parent = hum
p.Character = ch p.Parent = Players
table.insert(plist, p)
dofile("../src/Server.lua")
local T = _G.GuerreirasTeste
local RS = game:GetService("RunService")
FIRE(Players.PlayerAdded, p)
Players.LocalPlayer = p
local cam = Instance.new("Camera") cam.CFrame = CFrame.new(0, 20, 10) rawget(cam, "_p").ViewportSize = Vector2.new(800, 360)
workspace.CurrentCamera = cam
-- remotes fired by the client go to the server handlers directly
local R = game:GetService("ReplicatedStorage").Remotes
R.Habilidade.FireServer = function(_, ...) FIRE(R.Habilidade.OnServerEvent, p, ...) end
R.Transformar.FireServer = function(_, ...) FIRE(R.Transformar.OnServerEvent, p, ...) end
R.EscolherForma.FireServer = function(_, ...) FIRE(R.EscolherForma.OnServerEvent, p, ...) end
for _, n in ipairs({ "Melhorar", "ResgatarMissao", "ResgatarDiaria", "ResgatarPrincipal", "Evoluir", "ComprarBau", "Aura" }) do
	R[n].InvokeServer = function(_, ...) return R[n].OnServerInvoke(p, ...) end
end
R.Configurar.FireServer = function(_, ...) FIRE(R.Configurar.OnServerEvent, p, ...) end
dofile("../src/Client.lua")
for i = 1, 3 do MOCK_TIME = MOCK_TIME + 0.4 FIRE(game:GetService("RunService").RenderStepped, 0.1) end
local gui = p.PlayerGui.HUDGuerreiras
for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextButton" and tostring(d.Text):find("JOGAR", 1, true) then FIRE(d.MouseButton1Click) end end
local T = _G.GuerreirasTeste
T.data[p].combo = 12 p:SetAttribute("Combo", 12)
T.startWave(5)
for i = 1, 3 do MOCK_TIME = MOCK_TIME + 0.4 FIRE(game:GetService("RunService").RenderStepped, 0.1) end
for _, d in ipairs(gui:GetChildren()) do if (d.ClassName == "Frame" or d.ClassName == "TextLabel") and d.ZIndex and d.ZIndex >= 20 and d.ZIndex < 40 then d:Destroy() end end
