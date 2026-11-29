dofile("rbxmock.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
Random = { new = function() return { NextNumber = function() return math.random() end } end }
local CLOCK = 1000
os.clock = function() return CLOCK end
MOCK_TIME = 5000
local Players = game:GetService("Players")
local plist = {}
function Players.GetPlayers() return plist end
function Players.GetPlayerFromCharacter(_, ch) for _, p in ipairs(plist) do if p.Character == ch then return p end end end
local p = Instance.new("Player")
p.Name = "Ana" p.DisplayName = "Ana" p.UserId = 1
local pg = Instance.new("PlayerGui") pg.Name = "PlayerGui" pg.Parent = p
local bp = Instance.new("Backpack") bp.Parent = p
local ch = Instance.new("Model") ch.Name = "Ana" ch.Parent = workspace
local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Parent = ch
local hum = Instance.new("Humanoid") hum.Health = 100 hum.Parent = ch
p.Character = ch p.Parent = Players
table.insert(plist, p)
dofile("../src/Server.lua")
local T = _G.RoubeTeste
local RS = game:GetService("RunService")
FIRE(Players.PlayerAdded, p)
FIRE(RS.Heartbeat)
T.data[p].money = 1e9
-- give her an idol of each rarity on the base (incl. a rainbow one)
T.placeInSlot(T.bases[1], 1, "celestial", "ArcoIris")
T.placeInSlot(T.bases[1], 2, "rainha", "Dourada")
-- client
Players.LocalPlayer = p
local cam = Instance.new("Camera") cam.CFrame = CFrame.new(0, 20, 0) rawget(cam, "_p").ViewportSize = Vector2.new(800, 360)
workspace.CurrentCamera = cam
dofile("../src/Client.lua")
local gui = pg:FindFirstChild("HUDIdols")
check(gui ~= nil, "HUD created")
for i = 1, 30 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
check(true, "30 frames ran")
-- runway walker got a buy prompt
local pas = workspace.Passarela
local m = pas:GetChildren()[1]
FIRE(pas.ChildAdded, m)
local prompt = m.PrimaryPart:FindFirstChild("Comprar")
check(prompt ~= nil, "buy prompt on walking idol")
local sent = nil
local Comprar = game:GetService("ReplicatedStorage").Remotes.Comprar
Comprar.FireServer = function(_, k) sent = k end
p:SetAttribute("Dinheiro", 1e9)
FIRE(prompt.Triggered)
check(sent == m.Name, "Comprar fired with the key")
FIRE(RS.RenderStepped, 0.1)
check(m.PrimaryPart.CFrame.p.Z > -200, "walker moved along the runway: z=" .. m.PrimaryPart.CFrame.p.Z)
-- steal/sell prompt visibility
for _, d in ipairs(workspace.Mapa:GetDescendants()) do FIRE(workspace.Mapa.DescendantAdded, d) end
local root = T.bases[1].idols[1].model.PrimaryPart
print("dbg", root.Vender.Enabled, root.Roubar.Enabled, root.Parent:GetAttribute("Base"), p:GetAttribute("Base"))
check(root.Vender.Enabled == true and root.Roubar.Enabled == false, "own base: sell on, steal off")
T.placeInSlot(T.bases[5], 1, "mina", "")
FIRE(workspace.Mapa.DescendantAdded, T.bases[5].idols[1].model.PrimaryPart.Roubar)
FIRE(workspace.Mapa.DescendantAdded, T.bases[5].idols[1].model.PrimaryPart.Vender)
check(T.bases[5].idols[1].model.PrimaryPart.Vender.Enabled == false and T.bases[5].idols[1].model.PrimaryPart.Roubar.Enabled == true, "other base: steal on, sell off")
-- buttons
local function find(name, root2) for _, d in ipairs((root2 or gui):GetDescendants()) do if d.ClassName == "TextButton" and tostring(d.Text):find(name) then return d end end end
FIRE(find("Coleção").MouseButton1Click)
FIRE(find("Renascer").MouseButton1Click)
local Ren = game:GetService("ReplicatedStorage").Remotes.Renascer
Ren.InvokeServer = function() return false, "dinheiro" end
FIRE(find("RENASCER").MouseButton1Click)
local Ir = game:GetService("ReplicatedStorage").Remotes.IrBase
local went = false
Ir.FireServer = function() went = true end
FIRE(find("Base").MouseButton1Click)
check(went, "home button fires IrBase")
-- toasts, carry, show
local Aviso = game:GetService("ReplicatedStorage").Remotes.Aviso
for i = 1, 5 do FIRE(Aviso.OnClientEvent, "teste " .. i, Color3.fromRGB(255, 0, 0)) end
p:SetAttribute("Carregando", "mina")
FIRE(p:GetAttributeChangedSignal("Carregando"))
workspace:SetAttribute("ShowAte", MOCK_TIME + 60)
for i = 1, 10 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
check(true, "show + carrying frames ran")
-- buy -> walking home animation
local key = T.spawnIdol()
local w = T.walking[key]
w.id = "mina" w.mut = ""
hrp.CFrame = CFrame.new(9, 3, T.runwayPos(w, MOCK_TIME).Z)
local CompS = game:GetService("ReplicatedStorage").Remotes.Comprar
FIRE(CompS.OnServerEvent, p, key)
local im = next(T.indo)
check(im ~= nil and im.Parent == workspace.Indo, "bought idol is in the Indo folder")
MOCK_TIME = MOCK_TIME + 3
FIRE(RS.RenderStepped, 0.1)
local z = im.PrimaryPart.CFrame.p
check(z.X < -5, "walking idol moved toward base 1 (x=" .. z.X .. ")")
local M = p:GetAttribute("Velocidade")
FIRE(find("Velocidade").MouseButton1Click)
local Mel = game:GetService("ReplicatedStorage").Remotes.Melhorar
Mel.InvokeServer = function() return true end
FIRE(find("COMPRAR").MouseButton1Click)
check(true, "speed shop opened and bought")
p:SetAttribute("Colecao", "mina,rainha")
FIRE(p:GetAttributeChangedSignal("Colecao"))
check(#WARNINGS == 0, "no warnings")
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
