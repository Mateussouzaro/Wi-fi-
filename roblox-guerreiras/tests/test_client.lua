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
for _, n in ipairs({ "Melhorar", "ResgatarMissao", "ResgatarDiaria", "ResgatarPrincipal", "Evoluir", "ComprarBau", "Aura", "Passe" }) do
	R[n].InvokeServer = function(_, ...) return R[n].OnServerInvoke(p, ...) end
end
R.Configurar.FireServer = function(_, ...) FIRE(R.Configurar.OnServerEvent, p, ...) end
R.Teleportar.FireServer = function(_, ...) FIRE(R.Teleportar.OnServerEvent, p, ...) end
dofile("../src/Client.lua")
local gui = pg:FindFirstChild("HUDGuerreiras")
check(gui ~= nil, "HUD created")
local titleF = gui:FindFirstChild("TelaInicial")
check(titleF ~= nil and titleF.Visible ~= false, "title screen shown first")
for i = 1, 20 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
local function find(name) for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextButton" and tostring(d.Text):find(name, 1, true) then return d end end end
local function findAbility(nome) for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextLabel" and d.Text == nome then return d.Parent end end end
-- title screen buttons, then JOGAR
for _, d in ipairs(gui:GetDescendants()) do
	if d.ClassName == "TextButton" and d:IsDescendantOf(titleF) and not tostring(d.Text):find("JOGAR", 1, true) then FIRE(d.MouseButton1Click) end
end
check(#WARNINGS == 0, "every title-screen button works")
FIRE(find("JOGAR").MouseButton1Click)
check(titleF.Visible == false, "JOGAR closes the title screen")
-- all effects
local efx = { "teleporte", "nivel", "evolucao", "recompensa", "dano", "luz", "estrela", "sombra", "dash", "escudo", "bloqueado", "transformar", "ultimate", "escolha", "surgir", "morte", "alerta", "explosao", "garras", "orbe", "ataqueDemonio", "chefeSurge", "chefeMorre" }
local V = Vector3.new
local data = { pos = V(0, 0, 0), dir = V(0, 0, -1), valor = 42, cor = Color3.fromRGB(255, 0, 0), cor2 = Color3.fromRGB(0, 0, 255), from = V(0, 3, 0), to = V(10, 3, 0), plr = p, dura = 1, raio = 10, tempo = 1, dur = 1, alvo = V(3, 0, 0), nome = "Forma de Luz" }
for _, k in ipairs(efx) do FIRE(R.Efeito.OnClientEvent, k, data) end
check(#WARNINGS == 0, "all " .. #efx .. " effects ran without errors")
-- abilities via the buttons
local luzBtn = findAbility("Ataque Luz")
check(luzBtn ~= nil, "Ataque Luz button")
T.spawnMinion("diabrete")
for m in pairs(T.getEnemies()) do m.PrimaryPart.CFrame = CFrame.new(0, 3, -6) end
hrp.CFrame = CFrame.new(0, 3, 0)
FIRE(luzBtn.MouseButton1Click)
local hit = false
for m, st in pairs(T.getEnemies()) do if st.hp < st.max then hit = true end end
check(hit, "luz button hits the demon")
for _, n in ipairs({ "Ataque Estrela", "Ataque Sombra", "Dash", "Bloqueio", "Ultimate" }) do FIRE(findAbility(n).MouseButton1Click) end
check(#WARNINGS == 0, "all ability buttons work")
-- transform from the button once energy is full
T.data[p].energia = 100
p:SetAttribute("Energia", 100)
local trBtn = nil
for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextButton" and d.Size and d:FindFirstChildOfClass("UIStroke") and d.Parent and d.Parent:FindFirstChild("UIScale") and d.Text == "" and not findAbility("x") then end end
FIRE(RS.RenderStepped, 0.1)
for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextLabel" and tostring(d.Text):find("TRANSFORMAR", 1, true) then trBtn = d.Parent end end
check(trBtn ~= nil, "TRANSFORMAR shows when energy is full")
FIRE(trBtn.MouseButton1Click)
check((p:GetAttribute("TransformadaAte") or 0) > MOCK_TIME, "transformed from the button")
FIRE(findAbility("Ultimate").MouseButton1Click)
check(T.data[p].ultUsada, "ultimate from the button")
-- forms & upgrades
for _, n in ipairs({ "Guerreiras", "Missões", "Prêmios", "Loja", "Passe", "Mapas", "Conquistas", "Ranking", "Config" }) do
	local b = find(n)
	check(b ~= nil, "menu button " .. n)
	if b then FIRE(b.MouseButton1Click) end
end
T.data[p].moedas = 5000
T.data[p].gemas = 100
T.data[p].transfAte = 0
FIRE(find("ESCOLHER").MouseButton1Click)
FIRE(find("ABRIR").MouseButton1Click)
FIRE(find("RESGATAR DIA").MouseButton1Click)
check(T.data[p].sequencia == 1, "daily prize from the panel")
FIRE(find("💎 20").MouseButton1Click)
check(T.data[p].auraEq == "gelo", "aura bought from the shop")
FIRE(find("LIGADO").MouseButton1Click)
check(p:GetAttribute("Cfg_musica") == false or p:GetAttribute("Cfg_sons") == false or p:GetAttribute("Cfg_tremor") == false, "a setting toggled")
check(#WARNINGS == 0, "panels work")
-- season pass from the panel
T.passePontos(T.data[p], 1000)
T.data[p].gemas = 400
FIRE(find("SER PREMIUM").MouseButton1Click)
check(T.data[p].passe.premium == true, "premium pass from the panel")
FIRE(find("Passe").MouseButton1Click)
if not find("PEGAR") then FIRE(find("Passe").MouseButton1Click) end
check(find("PEGAR") ~= nil, "claimable pass levels show PEGAR")
FIRE(find("PEGAR").MouseButton1Click)
check(T.data[p].passe.free[1] or T.data[p].passe.prem[1], "pass reward claimed from the panel")
-- maps: teleport to the city
MOCK_TIME = MOCK_TIME + 5
FIRE(find("Cidade Estelar").MouseButton1Click)
check((hrp.Position - T.DESTINOS.cidade.Position).Magnitude < 10, "teleported to the city from the maps panel")
FIRE(R.AbrirPainel.OnClientEvent, "loja")
FIRE(R.AbrirPainel.OnClientEvent, "dancar")
FIRE(R.Efeito.OnClientEvent, "teleporte", { plr = p, destino = "cidade" })
check(#WARNINGS == 0, "city panels and teleport effect work")
for i = 1, 10 do MOCK_TIME = MOCK_TIME + 0.3 FIRE(RS.RenderStepped, 0.1) end
-- boss wave HUD
T.startWave(5)
for i = 1, 5 do MOCK_TIME = MOCK_TIME + 0.3 FIRE(RS.RenderStepped, 0.1) end
FIRE(R.Fala.OnClientEvent, "Demônio Supremo", "teste")
check(#WARNINGS == 0, "no warnings")
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
