dofile("rbxmock.lua")
math.randomseed(7) -- the same draws every run (craques found, walker phases)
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
dofile("rig_r15.lua")
MONTAR_R15(ch, hrp)
p.Character = ch p.Parent = Players
table.insert(plist, p)
dofile("../src/Server.lua")
local T = _G.RoubeTeste
local RS = game:GetService("RunService")
FIRE(Players.PlayerAdded, p)
FIRE(RS.Heartbeat)
T.data[p].money = 1e9
-- give her an idol of each rarity on the base (incl. a rainbow one)
T.placeInSlot(T.bases[1], 1, "cosmica", "ArcoIris")
T.placeInSlot(T.bases[1], 2, "saci", "Dourada")
-- client
Players.LocalPlayer = p
local cam = Instance.new("Camera") cam.CFrame = CFrame.new(0, 20, 0) rawget(cam, "_p").ViewportSize = Vector2.new(800, 360)
workspace.CurrentCamera = cam
dofile("../src/Client.lua")
local gui = pg:FindFirstChild("HUDCraques")
check(gui ~= nil, "HUD created")
for i = 1, 30 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
check(true, "30 frames ran")
do
	-- the side buttons fit on a 360-point-tall phone (324 under the top bar) and stay above the thumbstick
	local lado = nil
	for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextButton" and tostring(d.Text):find("Álbum") then lado = d.Parent end end
	local P, S = lado.Position, lado.Size
	local fundo = P.Y.Scale * 324 + P.Y.Offset + S.Y.Scale * 324 + S.Y.Offset
	local n = 0
	for _, c in ipairs(lado:GetChildren()) do if c.ClassName == "TextButton" then n = n + 1 end end
	local grade = lado:FindFirstChildOfClass("UIGridLayout")
	local cabe = grade and (math.ceil(n / math.floor((S.X.Offset + 6) / (grade.CellSize.X.Offset + 6))) * (grade.CellSize.Y.Offset + 6) - 6 <= S.Y.Offset)
	check(fundo <= 220 and cabe, "the side buttons fit above the thumbstick area (bottom " .. fundo .. ")")
end
DUMP_HUD = DUMP_GUI and DUMP_GUI(gui)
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
do
	-- its legs swing while it walks (the hip joint turned away from the rest pose)
	local pe = m.PrimaryPart:FindFirstChild("PernaE")
	local c0 = pe and pe.C0
	MOCK_TIME = MOCK_TIME + 0.11
	FIRE(RS.RenderStepped, 0.1)
	local c1 = pe and pe.C0
	MOCK_TIME = MOCK_TIME + 0.11
	FIRE(RS.RenderStepped, 0.1)
	local c2 = pe and pe.C0
	local function ang(c) local _, _, _, _, _, _, _, r21, r22 = c:GetComponents() return math.atan2(r21, r22) end
	check(pe and math.abs(ang(c1) - ang(c2)) > 0.05, "a walking craque swings its legs")
	local _ = c0
	-- a craque carried over a head kicks its legs
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local cm = Cq.construir("saci", "")
	cm.Name = "Craque"
	cm:SetAttribute("Craque", "saci")
	cm.Parent = workspace
	local w = Instance.new("WeldConstraint")
	w.Name = "Carregando"
	w.Parent = cm.PrimaryPart
	FIRE(workspace.ChildAdded, cm)
	local bd = cm.PrimaryPart:FindFirstChild("BracoD") or cm.PrimaryPart:FindFirstChildOfClass("Motor6D")
	local a1 = ang(bd.C0)
	MOCK_TIME = MOCK_TIME + 0.07
	FIRE(RS.RenderStepped, 0.1)
	local a2 = ang(bd.C0)
	MOCK_TIME = MOCK_TIME + 0.07
	FIRE(RS.RenderStepped, 0.1)
	check(math.abs(a2 - ang(bd.C0)) > 0.05 or math.abs(a1 - a2) > 0.05, "a carried craque kicks in the air")
	cm:Destroy()
	FIRE(workspace.ChildRemoved, cm)
end
-- steal/sell prompt visibility
for _, d in ipairs(workspace.Mapa:GetDescendants()) do FIRE(workspace.Mapa.DescendantAdded, d) end
local root = T.bases[1].idols[1].model.PrimaryPart
print("dbg", root.Vender.Enabled, root.Roubar.Enabled, root.Parent:GetAttribute("Base"), p:GetAttribute("Base"))
check(root.Vender.Enabled == true and root.Roubar.Enabled == false, "own base: sell on, steal off")
T.placeInSlot(T.bases[5], 1, "banana", "")
FIRE(workspace.Mapa.DescendantAdded, T.bases[5].idols[1].model.PrimaryPart.Roubar)
FIRE(workspace.Mapa.DescendantAdded, T.bases[5].idols[1].model.PrimaryPart.Vender)
check(T.bases[5].idols[1].model.PrimaryPart.Vender.Enabled == false and T.bases[5].idols[1].model.PrimaryPart.Roubar.Enabled == true, "other base: steal on, sell off")
-- buttons
local function find(name, root2) for _, d in ipairs((root2 or gui):GetDescendants()) do if d.ClassName == "TextButton" and tostring(d.Text):find(name) then return d end end end
FIRE(find("Álbum").MouseButton1Click)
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
p:SetAttribute("Carregando", "banana")
FIRE(p:GetAttributeChangedSignal("Carregando"))
workspace:SetAttribute("ShowAte", MOCK_TIME + 60)
for i = 1, 10 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
check(true, "show + carrying frames ran")
-- buy -> walking home animation
local key = T.spawnIdol()
local w = T.walking[key]
w.id = "banana" w.mut = ""
hrp.CFrame = CFrame.new(9, 3, T.runwayPos(w, MOCK_TIME).Z)
local CompS = game:GetService("ReplicatedStorage").Remotes.Comprar
FIRE(CompS.OnServerEvent, p, key)
local im = next(T.indo)
check(im ~= nil and im.Parent == workspace.Indo, "bought idol is in the Indo folder")
MOCK_TIME = MOCK_TIME + 3
FIRE(RS.RenderStepped, 0.1)
local z = im.PrimaryPart.CFrame.p
check(z.X < -5, "walking idol moved toward base 1 (x=" .. z.X .. ")")
FIRE(find("Melhorias").MouseButton1Click)
local Mel = game:GetService("ReplicatedStorage").Remotes.Melhorar
local pedidos = {}
Mel.InvokeServer = function(_, tipo) table.insert(pedidos, tipo) return true end
local function porNome(n) for _, d in ipairs(gui:GetDescendants()) do if d.Name == n then return d end end end
for _, t in ipairs({ "vel", "forca", "sorte" }) do FIRE(porNome("Comprar_" .. t).MouseButton1Click) end
check(pedidos[1] == "vel" and pedidos[2] == "forca" and pedidos[3] == "sorte", "upgrades window: speed, kick strength, luck")
check(porNome("Comprar_forca"):FindFirstChild("Fundo") and porNome("Comprar_forca").Fundo.Image:find("rbxassetid://"), "buttons drawn in the cartoon style")
DUMP_MELHORIAS = DUMP_GUI and DUMP_GUI(gui)
-- ---------------------------------------------------------------- the kick
-- the box of a GUI object on a phone held sideways (800 x 324 points under the top bar)
local function caixa(o)
	local P, S = o.Position, o.Size
	local x = P.X.Scale * 800 + P.X.Offset
	local y = P.Y.Scale * 324 + P.Y.Offset
	return { x, y, x + S.X.Scale * 800 + S.X.Offset, y + S.Y.Scale * 324 + S.Y.Offset }
end
local function cruzam(a, b) return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] end
-- evidence only: the pop-in tweens do not run in the mock, so settle the big texts at their final size
local function assentar()
	for _, n in ipairs({ "Nota", "Distancia", "Zona", "Achou" }) do
		local t = porNome(n)
		local e = t and t:FindFirstChildOfClass("UIScale")
		if e then e.Scale = 1 end
	end
end
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local ChR = game:GetService("ReplicatedStorage").Remotes.Chute
	ChR.InvokeServer = function(_, ...) return ChR.OnServerInvoke(p, ...) end
	-- (a player cannot kick while carrying: put the earlier carried craque down)
	p:SetAttribute("Carregando", nil)
	FIRE(p:GetAttributeChangedSignal("Carregando"))
	hrp.CFrame = CFrame.new(Cq.PENALTI + Vector3.new(0, 3.8, -5)) -- (the feet on the grass)
	FIRE(RS.RenderStepped, 0.1)
	-- record the sounds played during the kick
	local SS = game:GetService("SoundService")
	local AudioIds = require(game:GetService("ReplicatedStorage").AudioIds)
	check(SS.MusicaCraques.SoundId == "rbxassetid://" .. AudioIds.ids.mus_estadio and SS.Som_chute.SoundId == "rbxassetid://" .. AudioIds.ids.sfx_chute, "our stadium music and kick sound are loaded")
	local tocados = {}
	for _, snd in ipairs(SS:GetChildren()) do
		if snd.ClassName == "Sound" then snd.Play = function(self) table.insert(tocados, (self.Name:gsub("^Som_", ""))) end end
	end
	local function tocou(nome) for _, n in ipairs(tocados) do if n == nome then return true end end return false end
	local kb = porNome("Chutar")
	check(kb and kb.Visible, "near the penalty spot the CHUTAR button shows")
	check(porNome("Comprar_forca").Parent.Visible, "(the upgrades window is still open)")
	FIRE(kb.MouseButton1Click)
	check(porNome("BarraForca").Visible and kb.Text == "PARAR!", "first tap: the power bar runs")
	local pp = hrp.CFrame.p
	local olha = hrp.CFrame.LookVector
	check(math.abs(pp.X - (Cq.PENALTI.X + 1)) < 1e-6 and math.abs(pp.Z - (Cq.PENALTI.Z - 3)) < 1e-6 and olha.Z > 0.99 and hum.WalkSpeed == 0 and hum.AutoRotate == false,
		"the avatar stands behind the ball, facing the lane, and holds still")
	local quadril = ch.RightUpperLeg.RightHip
	local joelho = ch.RightLowerLeg.RightKnee
	local baseQ, baseJ = quadril.C0, joelho.C0
	check(tocou("apito"), "the referee whistles when the bar starts")
	check(not porNome("Comprar_forca").Parent.Visible, "the kick closes the open windows so they do not cover the bar")
	do
		local bar = caixa(porNome("BarraForca"))
		local livre = true
		for _, d in ipairs(gui:GetChildren()) do
			-- the event banner (top) and the toasts must stay clear of the bar
			if d ~= porNome("BarraForca") and d.ClassName == "Frame" and d.Position.Y.Scale == 0 and d.Position.Y.Offset < 60 and d.Size.X.Offset >= 300 then
				if cruzam(bar, caixa(d)) then livre = false print("  a barra cruza", d.Name, d.Position.Y.Offset) end
			end
		end
		check(livre, "the power bar does not cover the event banner or the toasts")
	end
	check(porNome("Comprar_forca").Texto.Text ~= "", "the buy buttons show their price")
	MOCK_TIME = MOCK_TIME + Cq.BARRA_PERIODO / 2
	FIRE(RS.RenderStepped, 0.1)
	check(math.abs(porNome("Agulha").Position.Y.Scale) < 0.02, "the needle reaches the top of the bar")
	DUMP_BARRA = DUMP_GUI and DUMP_GUI(gui)
	FIRE(kb.MouseButton1Click)
	check(workspace:FindFirstChild("BolaChutada") == nil and cam.CameraType == "CameraType.Scriptable", "second tap: the camera turns to the avatar, the ball still waits")
	MOCK_TIME = MOCK_TIME + 0.2
	FIRE(RS.RenderStepped, 0.2)
	local aQ, aJ = ANGULO_JUNTA(quadril, baseQ), ANGULO_JUNTA(joelho, baseJ)
	check(aQ < -0.6 and aJ < -0.9 and workspace:FindFirstChild("BolaChutada") == nil, string.format("wind-up: the right leg goes back (%.2f) with the knee bent (%.2f)", aQ, aJ))
	if DUMP3D then RESOLVER_R15(ch) DUMP3D_PUXA = DUMP() end
	MOCK_TIME = MOCK_TIME + 0.12
	FIRE(RS.RenderStepped, 0.12)
	local aQ2 = ANGULO_JUNTA(quadril, baseQ)
	check(aQ2 > 1.0, string.format("the strike: the leg whips forward (%.2f)", aQ2))
	if DUMP3D then RESOLVER_R15(ch) DUMP3D_CHUTA = DUMP() end
	check(porNome("Nota").Visible and porNome("Nota").Text == "PERFEITO!" and workspace:FindFirstChild("BolaChutada"), "when the foot meets it: PERFEITO! and the ball flies")
	local fixa = workspace.Mapa:FindFirstChild("BolaDoPenalti", true)
	check(fixa and fixa.Transparency == 1, "the ball on the spot is hidden while the kicked one flies (one ball on screen)")
	check((workspace.BolaChutada.CFrame.p - (Cq.PENALTI + Vector3.new(0, 1.1, 0))).Magnitude < 0.01, "the kicked ball starts on the penalty spot")
	check(cam.CameraType == "CameraType.Scriptable", "the camera follows the ball")
	check(tocou("chute") and tocou("voo") and tocou("perfeito"), "the kick: a thump, a whoosh and the PERFEITO chime")
	local function contar(nome) local n = 0 for _, d in ipairs(workspace:GetChildren()) do if d.Name == nome then n = n + 1 end end return n end
	check(contar("OndaChute") == 16, "the kick sends a ring of light over the grass")
	if DUMP3D then
		-- evidence only: let the ring run out a little, then take the 3D scene
		local t0e = MOCK_TIME
		MOCK_TIME = MOCK_TIME + 0.18
		FIRE(RS.RenderStepped, 0.18)
		DUMP3D_ONDA = DUMP()
		MOCK_TIME = t0e
	end
	assentar()
	DUMP_NOTA = DUMP_GUI and DUMP_GUI(gui)
	check(not kb.Visible, "while the ball flies the kick button is hidden")
	-- the big kick texts must not cover each other nor the event banner on a phone held sideways (800 x 324)
	local nomes = { "Distancia", "Zona", "Nota", "Achou" }
	local limpo = true
	for i = 1, #nomes do
		local ci = caixa(porNome(nomes[i]))
		if ci[2] < 46 or ci[4] > 324 then limpo = false print("  fora do lugar:", nomes[i]) end
		for j = i + 1, #nomes do if cruzam(ci, caixa(porNome(nomes[j]))) then limpo = false print("  cruzam:", nomes[i], nomes[j]) end end
	end
	check(limpo, "the kick texts do not overlap each other or the event banner")
	local zonas = {}
	for _ = 1, 80 do
		MOCK_TIME = MOCK_TIME + 0.05
		FIRE(RS.RenderStepped, 0.05)
		if porNome("Zona").Visible then zonas[porNome("Zona").Text] = true end
		if porNome("Achou").Visible then break end
	end
	check(porNome("Achou").Visible and porNome("Achou").Text:find("ACHOU", 1, true) and next(zonas) ~= nil, "the ball lands: the craque found is shown (" .. porNome("Achou").Text:sub(1, 40) .. ")")
	assentar()
	DUMP_ACHOU = DUMP_GUI and DUMP_GUI(gui)
	check(tocou("torcida"), "the crowd cheers when the ball lands")
	for _ = 1, 30 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
	check(workspace:FindFirstChild("BolaChutada") == nil and not porNome("Achou").Visible and kb.Text == "CHUTAR", "then everything goes back to normal")
	check(kb.Visible, "the kick button comes back after the kick")
	check(workspace.Mapa:FindFirstChild("BolaDoPenalti", true).Transparency == 0, "the ball is back on the penalty spot")
	check(quadril.C0 == baseQ and joelho.C0 == baseJ and hum.WalkSpeed == Cq.velocidade(p:GetAttribute("Velocidade") or 0) and hum.AutoRotate == true,
		"the leg is back at rest and the avatar can walk again")
	check(cam.CameraType == "CameraType.Custom", "camera back to the player")
	check(contar("OndaChute") == 0, "the ring is gone after the kick")
	-- a long kick that finds an Épico or better (the server's answer is made up here): a flash at each new zone,
	-- a column of light where it lands, everything cleaned up after
	local raro
	for _, d in ipairs(Cq.LISTA) do if Cq.RARIDADE[d.rar].ordem >= 5 and not raro then raro = d end end
	ChR.InvokeServer = function(_, acao)
		if acao == "iniciar" then return MOCK_TIME end
		return { v = 1, nota = "ÓTIMO!", dist = 600, zona = "neve", sorte = 4, id = raro.id, mut = "", destino = "base" }
	end
	FIRE(kb.MouseButton1Click)
	MOCK_TIME = MOCK_TIME + 0.3
	FIRE(RS.RenderStepped, 0.1)
	FIRE(kb.MouseButton1Click)
	local flashes, feixe = {}, false
	for _ = 1, 120 do
		MOCK_TIME = MOCK_TIME + 0.05
		FIRE(RS.RenderStepped, 0.05)
		local f = porNome("FlashZona")
		if f.Visible then flashes[tostring(f.BackgroundColor3)] = true end
		if contar("FeixeRaridade") > 0 then
			if DUMP3D and not feixe then DUMP3D_FEIXE = DUMP() end
			feixe = true
		end
		if porNome("Achou").Visible then break end
	end
	local nf = 0
	for _ in pairs(flashes) do nf = nf + 1 end
	check(nf >= 3, "a flash of colour at each new zone (" .. nf .. " zones crossed after the first)")
	check(feixe and contar("FeixeRaridade") == 1, "a column of light where a " .. raro.rar .. " lands")
	for _ = 1, 40 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
	check(contar("FeixeRaridade") == 0 and not porNome("FlashZona").Visible and kb.Text == "CHUTAR", "the column and the flash go away")
	-- with a 3D craque loaded, the kicked ball is the textured 3D ball
	do
		local dd = Cq.MODELOS3D.banana
		local a = Instance.new("Model")
		for nome, c in pairs(dd.caixas) do
			local mp = Instance.new("MeshPart")
			mp.Name = nome
			mp.Size = Vector3.new(c.max[1] - c.min[1], c.max[2] - c.min[2], c.max[3] - c.min[3])
			mp.CFrame = CFrame.new((c.min[1] + c.max[1]) / 2, (c.min[2] + c.max[2]) / 2, (c.min[3] + c.max[3]) / 2)
			mp.Parent = a
		end
		local tpl = Cq.preparar3D("banana", a)
		tpl.Parent = game:GetService("ReplicatedStorage").Craques3D
		ChR.InvokeServer = function(_, acao)
			if acao == "iniciar" then return MOCK_TIME end
			return { v = 1, nota = "BOM", dist = 120, zona = "varzea", sorte = 1, id = "banana", mut = "", destino = "base" }
		end
		FIRE(kb.MouseButton1Click)
		MOCK_TIME = MOCK_TIME + 0.3
		FIRE(RS.RenderStepped, 0.1)
		FIRE(kb.MouseButton1Click)
		for _ = 1, 4 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
		local bc = workspace:FindFirstChild("BolaChutada")
		check(bc and bc.ClassName == "MeshPart" and math.abs(bc.Size.Y - 2.2) < 1e-6 and bc.TextureID == dd.texturas.Bola, "the kicked ball is the textured 3D ball, 2.2 studs")
		for _ = 1, 60 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
		tpl:Destroy()
	end
	ChR.InvokeServer = function(_, ...) return ChR.OnServerInvoke(p, ...) end
	-- collecting money: coins burst out; someone stealing: the screen pulses red
	local Av = game:GetService("ReplicatedStorage").Remotes.Aviso
	FIRE(Av.OnClientEvent, "💵 +$100", Color3.fromRGB(120, 255, 160), "moedas")
	check(contar("ChuvaMoedas") == 1, "collecting money: a burst of coins")
	FIRE(Av.OnClientEvent, "🚨 Fulano está roubando!", Color3.fromRGB(255, 90, 90), "alarme")
	MOCK_TIME = MOCK_TIME + 0.15
	FIRE(RS.RenderStepped, 0.1)
	local al = porNome("AlarmeRoubo")
	check(al.Visible and al.BackgroundTransparency == 1 and al.BordaH.BackgroundTransparency < 0.95 and al.BordaV.BackgroundTransparency < 0.95,
		"a steal alarm: the edges of the screen pulse red (" .. string.format("%.2f", al.BordaH.BackgroundTransparency) .. ")")
	if DUMP_GUI then
		for _ = 1, 2 do MOCK_TIME = MOCK_TIME + 0.15 FIRE(RS.RenderStepped, 0.15) end
		DUMP_ALARME = DUMP_GUI(gui)
	end
	for _ = 1, 30 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
	check(contar("ChuvaMoedas") == 0 and not al.Visible, "the coins and the red go away")
end
-- ---------------------------------------------------------------- another player's kick, seen here
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local outro = Instance.new("Player")
	outro.Name = "Beto"
	local och = Instance.new("Model") och.Name = "Beto" och.Parent = workspace
	local ohrp = Instance.new("Part") ohrp.Name = "HumanoidRootPart" ohrp.CFrame = CFrame.new(Cq.PENALTI + Vector3.new(1, 3, -3)) ohrp.Parent = och
	MONTAR_R15(och, ohrp)
	outro.Character = och
	local oq = och.RightUpperLeg.RightHip
	local ob = oq.C0
	cam.CFrame = CFrame.new(Cq.PENALTI + Vector3.new(0, 10, -30)) -- (our camera is back on our avatar, near the penalty spot)
	FIRE(game:GetService("ReplicatedStorage").Remotes.ChuteAnim.OnClientEvent, outro)
	MOCK_TIME = MOCK_TIME + 0.2
	FIRE(RS.RenderStepped, 0.2)
	check(ANGULO_JUNTA(oq, ob) < -0.6, "another player's kick plays on their avatar here too")
	for _ = 1, 8 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
	check(oq.C0 == ob, "and their leg goes back to rest")
	-- far away (out of sight): not animated
	cam.CFrame = CFrame.new(Cq.PENALTI + Vector3.new(0, 10, 900))
	FIRE(game:GetService("ReplicatedStorage").Remotes.ChuteAnim.OnClientEvent, outro)
	MOCK_TIME = MOCK_TIME + 0.2
	FIRE(RS.RenderStepped, 0.2)
	check(oq.C0 == ob, "a kick far out of sight is skipped")
end
-- ---------------------------------------------------------------- daily missions window
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local MiR = game:GetService("ReplicatedStorage").Remotes.Missao
	MiR.InvokeServer = function(_, ...) return MiR.OnServerInvoke(p, ...) end
	local function atualizar()
		FIRE(p:GetAttributeChangedSignal("Missoes"))
		FIRE(p:GetAttributeChangedSignal("SorteBoost"))
	end
	atualizar()
	local botao = porNome("BotaoMissoes")
	check(botao and botao.Texto.Text:find("Missões", 1, true), "a Missões button among the side buttons")
	FIRE(botao.MouseButton1Click)
	local win = porNome("JanelaMissoes")
	check(win.Visible and porNome("TextoMissao_1").Text ~= "" and porNome("TextoMissao_3").Text ~= "", "the window lists today's 3 missions")
	check(porNome("RodapeMissoes").Text:find("novas em", 1, true), "it says when new missions come (" .. porNome("RodapeMissoes").Text .. ")")
	-- finish the first one on the server: the button turns into the prize and the "!" shows
	local lista = Cq.missoesDoDia(Cq.diaDe(MOCK_TIME))
	local ms = lista[1]
	T.avancarMissao(p, ms.id, Cq.MISSAO[ms.id].tipo == "max" and ms.meta or ms.meta)
	p:SetAttribute("Missoes", Cq.codificarMissoes(T.data[p].missoes))
	atualizar()
	check(porNome("PegarMissao_1").Texto.Text:find("🎁", 1, true) and porNome("SeloMissoes").Visible, "a finished mission shows its prize and a red ! on the button")
	DUMP_MISSOES = DUMP_GUI and DUMP_GUI(gui)
	local antes = T.data[p].money
	FIRE(porNome("PegarMissao_1").MouseButton1Click)
	atualizar()
	-- (the red ! stays only if another mission is also finished and waiting)
	local outra = false
	local mm = T.data[p].missoes
	for i = 2, 3 do if not mm.pego[i] and Cq.fracaoMissao(lista[i].id, lista[i].meta, mm.prog[i]) >= 1 then outra = true end end
	check(T.data[p].money > antes and porNome("PegarMissao_1").Texto.Text:find("PEGO", 1, true) and porNome("SeloMissoes").Visible == outra, "tapping it pays the prize")
	-- the other windows and the kick close it
	FIRE(find("Melhorias").MouseButton1Click)
	check(not win.Visible, "opening another window closes the missions")
	FIRE(find("Melhorias").MouseButton1Click)
	-- the luck bonus shows on the money panel
	p:SetAttribute("SorteBoost", MOCK_TIME + 300)
	FIRE(RS.RenderStepped, 1)
	MOCK_TIME = MOCK_TIME + 1
	FIRE(RS.RenderStepped, 1)
	local renda
	for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextLabel" and tostring(d.Text):find("/s   •", 1, true) then renda = d.Text end end
	check(renda and renda:find("🍀", 1, true), "the luck bonus and its time show under the money (" .. tostring(renda) .. ")")
end
p:SetAttribute("Colecao", "banana,saci")
FIRE(p:GetAttributeChangedSignal("Colecao"))
-- the final at sunset: the sun goes down, the floodlights turn on, the big screen calls the final; then back
do
	local Lighting = game:GetService("Lighting")
	local tarde = 14.5 -- the server's afternoon
	local focos, linha = {}, nil
	for _, d in ipairs(workspace.Mapa:GetDescendants()) do
		if d.ClassName == "SpotLight" and d.Name == "Foco" then table.insert(focos, d) end
		if d.Name == "Linha" and d.ClassName == "TextLabel" then linha = d end
	end
	-- (a slow phone: 10 frames a second; the change takes 3 s by the clock)
	workspace:SetAttribute("ShowAte", MOCK_TIME + 30)
	for _ = 1, 32 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
	local acesos = 0
	for _, f in ipairs(focos) do if f.Enabled then acesos = acesos + 1 end end
	check(math.abs(Lighting.ClockTime - 17.6) < 0.01 and #focos == 4 and acesos == 4, "the final: sunset (" .. Lighting.ClockTime .. "h) and the 4 floodlights on")
	check(linha and (linha.Text == "FINAL DO CAMPEONATO!" or linha.Text == "CRAQUES RAROS NO TÚNEL!"), "the big screen calls the final")
	workspace:SetAttribute("ShowAte", MOCK_TIME - 1)
	for _ = 1, 32 do MOCK_TIME = MOCK_TIME + 0.1 FIRE(RS.RenderStepped, 0.1) end
	acesos = 0
	for _, f in ipairs(focos) do if f.Enabled then acesos = acesos + 1 end end
	check(math.abs(Lighting.ClockTime - tarde) < 0.01 and acesos == 0 and linha.Text == "CRAQUES BRAINROT", "after the final: the afternoon comes back, floodlights off, the screen shows the game")
end
check(#WARNINGS == 0, "no warnings")
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
