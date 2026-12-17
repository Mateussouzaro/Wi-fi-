-- Client test: the server and the client on the same mock, remotes wired both ways.
-- Menu → ceremony → HUD → every button, every panel, every effect, movement.
dofile("rbxmock.lua")
dofile("rbxmock_jogo.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
local V = Vector3.new
Random = { new = function() return {
	NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + math.random() * (b - a) end,
	NextInteger = function(_, a, b) return math.random(a, b) end,
} end }
math.randomseed(11)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
rawget(UIS, "_p").TouchEnabled = true
local plist = {}
function Players.GetPlayers() return plist end
HEARTBEAT = function(dt) FIRE(RunService.Heartbeat, dt) end
local MD = require(script.MapaDados)
local byId = {}
for i, o in ipairs(MD.OBJETOS) do
	if o.id == "" then o.id = tostring(900000 + i) end
	byId[tonumber(o.id)] = o
end
function INST.LoadAsset(_, id)
	if not byId[id] then return CRANIO_MOCK() end
	local o = byId[id]
	local asset = Instance.new("Model")
	local mp = Instance.new("MeshPart")
	mp.Size = V(o.max[1] - o.min[1], o.max[2] - o.min[2], o.max[3] - o.min[3])
	mp.Parent = asset
	return asset
end
local p = NOVO_JOGADOR("Ana", 101, V(-150, 4, 30))
table.insert(plist, p)
Players.LocalPlayer = p
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(-150, 20, 50)
rawget(cam, "_p").ViewportSize = Vector2.new(800, 360)
rawget(cam, "_p").FieldOfView = 70
workspace.CurrentCamera = cam
-- remotes both ways
local enviados = {}
INST.FireClient = function(r, plr, ...) if plr == p then FIRE(r.OnClientEvent, ...) end end
INST.FireAllClients = function(r, ...) FIRE(r.OnClientEvent, ...) end
INST.FireServer = function(r, ...) table.insert(enviados, (...)) local a = { ... } if a[1] == "magia" then ULTIMO_ALVO = a[3] end FIRE(r.OnServerEvent, p, ...) end
INST.InvokeServer = function(r, ...) return r.OnServerInvoke(p, ...) end

dofile("../src/Server.lua")
local T = _G.MagicEraTeste
function INST.Raycast(w, o, d)
	if math.abs(d.X) + math.abs(d.Z) > 0.01 then return nil end
	return { Position = V(o.X, T.chao(o.X, o.Z), o.Z) }
end
local Jogo = T.Jogo
local InimigosS = require(script.Inimigos)
local S = Jogo.S[p]
local C = require(game:GetService("ReplicatedStorage").Config)

script = SCRIPT_CLIENTE()
dofile("../src/Client.lua")
local K = _G.MagicEraCliente
local Interface, Efeitos, Movimento = K.Interface, K.Efeitos, K.Movimento
local pg = p.PlayerGui
local function frames(n) for _ = 1, n or 10 do FIRE(RunService.RenderStepped, 1 / 60) end end
local function botao(raiz, texto, nome)
	for _, d in ipairs(raiz:GetDescendants()) do
		if d.ClassName == "TextButton" and ((nome and d.Name == nome) or (texto and tostring(d.Text):find(texto, 1, true))) then return d end
	end
end
local function clicar(b) if b then FIRE(b.MouseButton1Click) FIRE(b.MouseButton1Down) FIRE(b.MouseButton1Up) end return b ~= nil end

-- ---------------------------------------------------------------- loading and menu
check(Interface.E ~= nil and Interface.E.nivel == 1, "the client got its state")
local menu = pg:FindFirstChild("MenuPrincipal")
check(menu ~= nil, "main menu shown after loading")
check(pg.Carregando ~= nil, "loading screen exists")
frames(5)
check(cam.CameraType == "CameraType.Scriptable", "the camera circles the town behind the menu")
local A = require(game:GetService("ReplicatedStorage").AssetIds)
check(menu.Fundo.Quadro.Imagem.Image == A.menu and A.menu:find("^rbxassetid://%d+$"), "the menu is the pack's picture (" .. tostring(A.menu) .. ")")
for _, t in ipairs({ "NovoJogo", "Atualizacoes", "Creditos", "Sair", "Configuracoes" }) do
	check(clicar(botao(menu, nil, "Menu_" .. t)) and menu.Fundo.Quadro.Lado.Visible, "menu button drawn on the picture works: " .. t)
end
check(pg.Carregando:FindFirstChild("Logo", true) and pg.Carregando:FindFirstChild("Logo", true).Image == A.logo, "the loading screen shows the pack's logo")
for _, t in ipairs({ "Baixo", "Alto", "Médio", "Desligada", "Ligada", "Desligados", "Ligados" }) do clicar(botao(menu, t)) end
check(#WARNINGS == 0, "menu buttons work")
-- the background music: the title theme under the main menu
AVANCAR(1.2)
local AUm = require(game:GetService("ReplicatedStorage").AudioIds)
local mm = game:GetService("SoundService"):FindFirstChild("Musica_mus_menu")
check(K.Musica.atual == "mus_menu" and mm and mm.SoundId == AUm.ids.mus_menu and mm.Looped, "the main menu plays its music (" .. tostring(AUm.ids.mus_menu) .. ")")
GUI_MENU = menu
DUMP_MENU = DUMP_GUI and DUMP_GUI(menu)

-- ---------------------------------------------------------------- JOGAR → the golden arrow → the temple → the ceremony
clicar(botao(menu, nil, "Menu_Continuar"))
-- a new knight first sees the narrated prologue
do
	local Historia = K.Historia
	local AU = require(game:GetService("ReplicatedStorage").AudioIds)
	AVANCAR(0.5)
	local h = pg:FindFirstChild("Historia")
	check(h ~= nil and Historia.ativa and pg.HUD.Enabled == false and cam.CameraType == "CameraType.Scriptable", "JOGAR: a new knight sees the prologue (cinematic camera, no HUD)")
	check(h and h.Legenda.Text == C.PROLOGO[1].texto and Historia.cenaAtual == "prologo1", "scene 1 with its subtitle")
	AVANCAR(1.1)
	check(K.Musica.atual == "mus_aurelia" and K.Musica.abafar() == true, "in the game: Aurélia's music, quiet under the narrator")
	local voz = game:GetService("SoundService"):FindFirstChild("Narracao")
	check(voz ~= nil and voz.SoundId == AU.ids.prologo1 and AU.ids.prologo1:find("^rbxassetid://%d+$"), "the narrator speaks (Brazilian Portuguese, " .. tostring(AU.ids.prologo1) .. ")")
	-- (the mock does not play tweens: the picture shows the settled scene)
	h.Veu.BackgroundTransparency, h.Legenda.TextTransparency, h.Titulo.TextTransparency = 1, 0, 0
	h.BarraCima.Position, h.BarraBaixo.Position = UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 0.8, 0)
	DUMP_PROLOGO = DUMP_GUI and DUMP_GUI(h)
	AVANCAR(AU.dur.prologo1 + 1.6)
	check(Historia.cenaAtual == "prologo2" and h.Legenda.Text == C.PROLOGO[2].texto, "then scene 2 (the plaza and the temple)")
	check(game:GetService("SoundService").Narracao.SoundId == AU.ids.prologo2, "each scene its own narration")
	clicar(botao(h, nil, "Pular"))
	AVANCAR(1)
	check(pg:FindFirstChild("Historia") == nil and not Historia.ativa and cam.CameraType == "CameraType.Custom", "Pular » ends it: camera back to the knight")
	check(game:GetService("SoundService"):FindFirstChild("Narracao") == nil, "the narration stops")
end
check(pg:FindFirstChild("Cerimonia") == nil, "JOGAR does not start the ceremony by itself (there is a temple)")
check(pg.HUD.Enabled == true and Interface.E.atributo == nil, "HUD on, still no grimoire")
local templo = workspace.Cenario:FindFirstChild("TemploDoGrimorio")
check(templo ~= nil and workspace:GetAttribute("TemploPos") ~= nil, "the Temple of the Grimoire stands in the village")
for _ = 1, 3 do frames(12) AVANCAR(0.2) end
local guiaB = pg.HUD.Raiz.Guia
check(guiaB.Visible and tostring(guiaB.Text):find("Templo do Grimório", 1, true), "guide line: " .. tostring(guiaB.Text))
local setaG = workspace.Guia:FindFirstChild("SetaGuia")
check(setaG ~= nil and workspace.Guia:FindFirstChild("FarolGuia") ~= nil, "the golden arrow and the light column are shown")
do
	-- the arrow points at the temple
	local hrp0 = p.Character.HumanoidRootPart
	local haste = setaG.Haste
	local para = (workspace:GetAttribute("TemploPos") - hrp0.Position)
	para = Vector3.new(para.X, 0, para.Z).Unit
	check(haste.CFrame.LookVector:Dot(para) > 0.95, "the arrow points to the temple")
end
do
	-- an NPC before the grimoire: a hint, nothing else
	local Rr = game:GetService("ReplicatedStorage").Remotes
	FIRE(Rr.Abrir.OnClientEvent, "dialogo", { nome = "Capitã Liora", texto = "Olá" })
	check(S.d.atributo == nil and Interface.aberto == nil, "NPCs ask you to go to the temple first")
end
-- the temple's pedestal starts the ceremony
local pedestal = templo.Pedestal
FIRE(pedestal.ProximityPrompt.Triggered, p)
local cer = pg:FindFirstChild("Cerimonia")
check(cer ~= nil and workspace:FindFirstChild("TorreDoGrimorio") ~= nil, "the temple's pedestal starts the grimoire ceremony (tower of books)")
frames(20)
DUMP_CER1 = DUMP_GUI and DUMP_GUI(cer)
clicar(botao(cer, nil, "Receber"))
check(S.d.atributo ~= nil, "the server rolled the grimoire: " .. tostring(S.d.folhas) .. " folhas, " .. tostring(S.d.atributo))
local carta = cer:FindFirstChild("Revelacao")
check(carta ~= nil, "the reveal card shows")
DUMP_CER2 = DUMP_GUI and DUMP_GUI(cer)
clicar(botao(cer, nil, "Comecar"))
check(cer.Parent == nil and workspace:FindFirstChild("TorreDoGrimorio") == nil, "the ceremony cleans up")
check(cam.CameraType == "CameraType.Custom", "camera back to the player")
local hud = pg.HUD
check(hud.Enabled == true, "HUD on")
AVANCAR(0.5)
check(Interface.E.atributo == S.d.atributo, "HUD knows the attribute")
-- the story: with the grimoire comes the title card of chapter 1 (narrated); a new chapter, a new card
do
	local Historia = K.Historia
	AVANCAR(1.5)
	local cap = pg:FindFirstChild("Capitulo")
	check(cap ~= nil and cap.Nome.Text == "O Despertar do Grimório" and Historia.cenaAtual == "cap1", "after the grimoire: the narrated card of Chapter 1")
	cap.Veu.BackgroundTransparency, cap.Legenda.TextTransparency = 0.45, 0
	cap.BarraCima.Position, cap.BarraBaixo.Position = UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 0.8, 0)
	DUMP_CAPITULO = DUMP_GUI and DUMP_GUI(cap)
	clicar(botao(cap, nil, "Pular"))
	AVANCAR(1)
	check(pg:FindFirstChild("Capitulo") == nil, "the card can be skipped")
	S.d.missao = { i = C.missaoIndice("bandidos"), prog = 0 }
	Jogo.enviar(S)
	AVANCAR(0.5)
	check(pg:FindFirstChild("Capitulo") and pg.Capitulo.Nome.Text == "Sombras na Fronteira", "a new chapter shows its card")
	AVANCAR(20)
	check(pg:FindFirstChild("Capitulo") == nil and not Historia.ativa, "and it ends by itself after the narration")
	Jogo.enviar(S)
	AVANCAR(0.5)
	check(pg:FindFirstChild("Capitulo") == nil, "the same chapter does not show again")
	S.d.missao = { i = 1, prog = 0 }
	Jogo.enviar(S)
	AVANCAR(0.5)
	if pg:FindFirstChild("Capitulo") then clicar(botao(pg.Capitulo, nil, "Pular")) AVANCAR(1) end
end

frames(12)
check(tostring(guiaB.Text):find("magia", 1, true), "after the grimoire the guide explains the first mission: " .. tostring(guiaB.Text))
S.d.missao = { i = 2, prog = 0 }
Jogo.enviar(S)
for _ = 1, 3 do frames(12) AVANCAR(0.2) end
check(tostring(guiaB.Text):find("Lobo da Névoa", 1, true), "the guide leads to the wolves: " .. tostring(guiaB.Text))
FIRE(guiaB.MouseButton1Click)
frames(12)
check(K.Guia.ligado == false and workspace.Guia:FindFirstChild("SetaGuia") == nil, "tap the guide line: arrow off")
FIRE(guiaB.MouseButton1Click)
S.d.missao = { i = 1, prog = 0 }
Jogo.enviar(S)
-- the temple's small grimoires circle the book
local l1 = templo:FindFirstChild("LivroOrbita")
local p1 = l1.Position
frames(5)
check((l1.Position - p1).Magnitude > 0, "the temple's grimoires circle the giant book")

-- ---------------------------------------------------------------- HUD buttons
S.d.nivel = 12
Jogo.recalcular(S)
S.mana = 1000
Jogo.enviar(S)
AVANCAR(0.6)
local raiz = hud.Raiz
local atr = C.atributo(S.d.atributo)
Interface.tick()
local ic1 = raiz.Acoes.Magia1.Icone.Image
check(ic1 ~= "" and (ic1 == A.magia1 or ic1 == A.magia1_cinza), "spell button 1 shows the pack's spell picture (" .. ic1 .. ")")
check(raiz.Status.Retrato.Image == A.retrato and raiz.Status.IconeMoeda.Image == A.moeda, "HUD: the pack's portrait and coin")
local inimigo = require(game:GetService("ServerScriptService").MagicEra.Inimigos)
local w = inimigo.criar("lobo", -150, 10, { centro = { -150, 10 }, raio = 1 })
w.hum.MaxHealth, w.hum.Health = 1e6, 1e6
w.model:PivotTo(CFrame.new(-150, 4, 12))
cam.CFrame = CFrame.new(V(-150, 12, 44), V(-150, 4, 12)) -- the player looks at the wolf
local magias0 = S.d.stats.magias
for i = 1, 4 do
	S.mana = 1000
	FIRE(raiz.Acoes["Magia" .. i].MouseButton1Down)
	frames(30)
	AVANCAR(0.4)
end
check(S.d.stats.magias - magias0 == 4, "the 4 spell buttons cast (" .. (S.d.stats.magias - magias0) .. ")")
check(w.hum.Health < 1e6, "auto-aim found the wolf in front (" .. math.floor(1e6 - w.hum.Health) .. " dano)")
FIRE(raiz.Acoes.Magia1.MouseButton1Down)
Interface.tick()
check(raiz.Acoes.Magia1.Recarga.Size.Y.Scale > 0, "cooldown overlay on the button")
for i = 1, 3 do FIRE(raiz.Acoes.Ataque.MouseButton1Down) AVANCAR(0.4) end
local combos = 0
for _, e in ipairs(enviados) do if e == "ataque" then combos = combos + 1 end end
check(combos == 3, "attack button sends the combo")
-- Etapa 2: heavy attack and target lock
FIRE(raiz.Acoes.Pesado.MouseButton1Down)
check(enviados[#enviados] == "pesado", "heavy attack button")
w.model:PivotTo(CFrame.new(-150, 4, 12))
FIRE(raiz.Acoes.Travar.MouseButton1Down)
check(K.Cliente.travado() and w.model:FindFirstChild("MarcaAlvo") ~= nil, "target lock: the wolf is marked")
local mirado = K.Cliente.mira(30)
check(mirado and (mirado - w.root.Position).Magnitude < 0.01, "spells and attacks aim at the locked target")
FIRE(raiz.Acoes.Travar.MouseButton1Down)
check(not K.Cliente.travado() and w.model:FindFirstChild("MarcaAlvo") == nil, "tap again: unlocked")
Efeitos.tocar("dano", { p = w.root.Position, v = 10, m = w.model })
check(w.model:FindFirstChild("Acerto") ~= nil, "a hit flashes the enemy")
Efeitos.tocar("pesado", { c = p.Character, fase = "carga", p = Vector3.new(0, 3, 0), d = Vector3.new(0, 0, -1) })
Efeitos.tocar("pesado", { c = p.Character, fase = "golpe", p = Vector3.new(0, 3, 0), d = Vector3.new(0, 0, -1), acertou = true })
Efeitos.tocar("guarda", { m = w.model, dur = 1 })
FIRE(raiz.Acoes.Esquiva.MouseButton1Down)
check(S.invulAte and S.invulAte > MOCK_TIME, "dodge button: invulnerable on the server")
FIRE(raiz.Acoes.Bloqueio.MouseButton1Down)
check(S.bloqueioDesde ~= nil, "block button held")
FIRE(raiz.Acoes.Bloqueio.MouseButton1Up)
check(S.bloqueioDesde == nil, "block released")
clicar(botao(raiz, "Correr"))
check(Movimento.correndo and p.Character.Humanoid.WalkSpeed == C.MOVIMENTO.correr, "sprint toggle")
clicar(botao(raiz, "Correr"))
S.d.nivel = C.MOVIMENTO.vooNivel
Jogo.enviar(S)
S.mana = 500
clicar(botao(raiz, "Voar"))
check(Movimento.voando and S.voando and p.Character.HumanoidRootPart:FindFirstChildOfClass("LinearVelocity") ~= nil, "flight toggle (both sides)")
local vas = p.Character:FindFirstChild("Vassoura")
check(vas and vas:FindFirstChild("Cabo") and vas:FindFirstChild("Cerdas") and vas.Cerdas:FindFirstChildOfClass("Trail") and p.Character:FindFirstChild("Asas") == nil, "flying on a magic broom (handle, bristles, trail), no wings")
check(vas and vas.Ponta.Color == (C.atributo(S.d.atributo).cor2 or C.atributo(S.d.atributo).cor), "the broom's glowing tip has the grimoire's colour")
AVANCAR(0.3)
clicar(botao(raiz, "Voar"))
check(not Movimento.voando and not S.voando and p.Character:FindFirstChild("Vassoura") == nil, "flight off: the broom is put away")
-- double jump and glide
local hum, hrp = p.Character.Humanoid, p.Character.HumanoidRootPart
rawget(hum, "_p").Estado = "HumanoidStateType.Freefall"
AVANCAR(0.3)
FIRE(UIS.JumpRequest)
check(hrp.AssemblyLinearVelocity.Y > 40, "double jump in the air")
hrp.AssemblyLinearVelocity = V(0, -40, 0)
hum.Jump = true
FIRE(hum.StateChanged, "HumanoidStateType.Jumping", "HumanoidStateType.Freefall")
AVANCAR(0.4)
check(Movimento.planando and hrp.AssemblyLinearVelocity.Y >= -C.MOVIMENTO.planarQueda and p.Character:FindFirstChild("Vassoura") ~= nil, "glide: slow fall riding the broom")
hum.Jump = false
FIRE(hum.StateChanged, "HumanoidStateType.Freefall", "HumanoidStateType.Landed")
rawget(hum, "_p").Estado = "HumanoidStateType.Running"
AVANCAR(0.2)
check(not Movimento.planando and p.Character:FindFirstChild("Vassoura") == nil, "landing puts the broom away")

-- ---------------------------------------------------------------- every panel and its buttons
DUMP_HUD = DUMP_GUI and DUMP_GUI(hud)
S.d.moedas = 2000
S.d.livres = 5
Jogo.enviar(S)
local paineis = { "inventario", "grimorio", "status", "missoes", "mapa", "esquadroes", "config" }
for _, nome in ipairs(paineis) do
	clicar(botao(raiz, nil, "BotaoMenu"))
	check(Interface.aberto == "menu", "menu panel")
	clicar(botao(raiz, nil, "Abrir_" .. nome))
	check(Interface.aberto == nome, "panel " .. nome)
	if nome == "status" then
		clicar(botao(raiz, nil, "Ponto_vit"))
		check(S.d.pontos.vit == 1, "status: + point")
	end
	if nome == "esquadroes" then
		clicar(botao(raiz, nil, "Esquadrao_grifos"))
		check(S.d.esquadrao == "grifos", "squad panel: join")
	end
	if nome == "mapa" then
		check(raiz.Painel.Conteudo.Quadro.Mundo.Imagem.Image == A.mapa, "the map panel is the pack's map of Aurélia")
		DUMP_MAPA = DUMP_GUI and DUMP_GUI(hud)
		clicar(botao(raiz, nil, "Zoom_mais"))
		check(Interface.zoomMapa > 1 and raiz.Painel.Conteudo.Quadro.Mundo.Size.X.Scale > 1, "the + drawn on the map zooms in")
		clicar(botao(raiz, nil, "Zoom_menos"))
		check(Interface.zoomMapa == 1, "the - zooms out")
		clicar(botao(raiz, nil, "Obelisco_vila"))
	end
	if nome == "esquadroes" then check(botao(raiz, nil, "Esquadrao_fenix").Parent.Lider.Image == A.lider4, "squad cards show the pack's characters") end
	if nome == "grimorio" then DUMP_GRIM = DUMP_GUI and DUMP_GUI(hud) end
end
Interface.fechar()
-- the Robux shop: nothing fake while there are no ids; real buttons that prompt Roblox's purchase
do
	local IDS = require(game:GetService("ReplicatedStorage").RobuxIds)
	local reais = {}
	for k, v in pairs(IDS) do reais[k] = v end
	local faltam = {}
	for _, k in ipairs(C.ROBUX.ordem) do if not (type(IDS[k]) == "number" and IDS[k] > 0) then table.insert(faltam, k) end end
	check(#faltam == 0, "every Robux item exists on Roblox (real ids from tools/criar_robux.py)" .. (#faltam > 0 and (": falta " .. table.concat(faltam, ", ")) or ""))
	for k in pairs(IDS) do IDS[k] = 0 end -- first: how the shop looks before they exist
	clicar(botao(raiz, nil, "BotaoLoja"))
	local bv = botao(raiz, nil, "Robux_vip")
	check(Interface.aberto == "robux" and bv ~= nil and string.find(bv.Text, "em breve", 1, true) ~= nil, "Robux shop without ids: every item shown as 'em breve'")
	clicar(bv)
	check(#PROMPTS == 0, "an item not created yet opens no purchase window")
	check(botao(raiz, nil, "Robux_item_lamina") ~= nil and botao(raiz, nil, "Robux_trocagrimorio") ~= nil, "exclusive items and the grimoire change are in the shop")
	IDS.vip, IDS.bau = 11, 22
	Interface.abrir("robux", {}, true)
	check(botao(raiz, nil, "Robux_vip").Text == "R$ " .. C.ROBUX.passes.vip.preco and string.find(botao(raiz, nil, "Robux_asas").Text, "em breve", 1, true) ~= nil, "items with an id show their price, the others 'em breve'")
	clicar(botao(raiz, nil, "Robux_vip"))
	clicar(botao(raiz, nil, "Robux_bau"))
	check(#PROMPTS == 2 and PROMPTS[1][1] == "passe" and PROMPTS[1][2] == 11 and PROMPTS[2][1] == "produto" and PROMPTS[2][2] == 22, "buttons open Roblox's purchase window")
	for k, v in pairs(reais) do IDS[k] = v end -- the real ids again
	Interface.abrir("robux", {}, true)
	local todos = true
	for _, k in ipairs(C.ROBUX.ordem) do
		local b = botao(raiz, nil, "Robux_" .. k)
		if not b or string.find(b.Text, "em breve", 1, true) then todos = false end
	end
	check(todos, "with the real ids every item shows its price")
	clicar(botao(raiz, nil, "Robux_item_lamina"))
	check(PROMPTS[#PROMPTS][1] == "produto" and PROMPTS[#PROMPTS][2] == reais.item_lamina, "buying the Lâmina opens Roblox's window for its real product (" .. tostring(reais.item_lamina) .. ")")
	Interface.fechar()
end
-- shop → inventory → equip → sell
Interface.abrir("loja", {})
clicar(botao(raiz, nil, "Comprar_espada_treino"))
check(#S.d.inv >= 1, "shop panel: buy")
DUMP_LOJA = DUMP_GUI and DUMP_GUI(hud)
local u = S.d.inv[#S.d.inv].u
Interface.abrir("inventario", { sel = u }, true)
clicar(botao(raiz, nil, "Equipar"))
check(S.d.equip.arma == u, "inventory: equip")
DUMP_INV = DUMP_GUI and DUMP_GUI(hud)
Interface.abrir("inventario", { sel = u }, true)
clicar(botao(raiz, nil, "Vender"))
check(S.d.equip.arma == nil, "inventory: sell")
Interface.abrir("dialogo", { nome = "Capitã Liora", texto = "Teste", missao = "X" }, true)
clicar(botao(raiz, nil, "Entendido"))
check(Interface.aberto == nil, "dialogue closes")
clicar(botao(raiz, nil, "Missao"))
check(Interface.aberto == "missoes", "mission tracker opens the missions")
clicar(botao(raiz, nil, "Fechar"))
check(Interface.aberto == nil, "close button")

-- ---------------------------------------------------------------- every effect of every attribute
local atributos = {}
for _, a in ipairs(C.ATRIBUTOS) do table.insert(atributos, a.id) end
S.d.antimagia = true
for _, id in ipairs(atributos) do
	S.d.atributo = id
	for slot = 1, 4 do
		S.cds, S.mana = {}, 1000
		T.Combate.lancar(S, slot, hrp.Position + V(0, 0, -20))
		frames(8)
		AVANCAR(0.3)
	end
end
S.postura = "antimagia"
for slot = 1, 4 do
	S.cds = {}
	T.Combate.lancar(S, slot, hrp.Position + V(0, 0, -20))
	frames(8)
	AVANCAR(0.3)
end
S.postura = "atributo"
for _ = 1, 30 do frames(10) AVANCAR(0.2) end
local pasta = workspace.EfeitosLocais
check(#WARNINGS == 0, "72 + 4 spell effects play without errors")
local d = { p = V(0, 3, 0), c = p.Character, raio = 10, dentro = 4, dur = 0.5, forma = "circulo", d = V(0, 0, -1), comp = 20, larg = 6, o = V(0, 6, 0), t = 0.5, cor = Color3.fromRGB(255, 0, 0), v = 12, n = 3, acertou = true, fase = 2, nome = "Golem", id = "vila", plr = p, anti = true, nivel = 5 }
local n = 0
for nome in pairs(Efeitos.TOCAR) do
	Efeitos.tocar(nome, d)
	n = n + 1
end
d.forma = "anel"
Efeitos.tocar("aviso", d)
d.forma = "linha"
Efeitos.tocar("aviso", d)
frames(60)
check(#WARNINGS == 0, "all " .. n .. " other effects play without errors")
do
	local lobo2 = require(game:GetService("ServerScriptService").MagicEra.Inimigos).criar("lobo", -140, 10, { centro = { -140, 10 }, raio = 1 })
	Efeitos.tocar("morte", { p = lobo2.root.Position, cor = Color3.fromRGB(255, 0, 0), m = lobo2.model })
	check(#WARNINGS == 0, "a defeated enemy falls and fades")
end
-- weather
for _, c in ipairs({ "chuva", "neblina", "nublado", "limpo" }) do
	workspace:SetAttribute("Clima", c)
	for _, f in ipairs(rawget(workspace, "_p")["_ac_Clima"].handlers) do f() end
end
check(#WARNINGS == 0, "weather changes")
-- ---------------------------------------------------------------- Etapa 1: light by the hour, storm, wind, quality
do
	local L = game:GetService("Lighting")
	local t0 = workspace:GetAttribute("DiaInicio")
	check(t0 ~= nil, "the server publishes the day's start (the hour is computed on each phone)")
	local function aHora(h)
		-- find the game time that gives hour h
		for s = 0, C.DIA_MINUTOS * 60, 2 do
			if math.abs(C.hora(s) - h) < 0.05 then workspace:SetAttribute("DiaInicio", MOCK_TIME - s) return end
		end
	end
	aHora(12)
	Efeitos.ambiente()
	local meioDia, brilhoDia = L.Ambient, L.Brightness
	check(math.abs(L.ClockTime - 12) < 0.1, "noon on the phone (" .. string.format("%.2f", L.ClockTime) .. ")")
	aHora(0.5)
	Efeitos.ambiente()
	check(L.Brightness < brilhoDia and L.Ambient.B > L.Ambient.R and L.Ambient.R > 0.2, "night is bluish and still visible (ambient " .. string.format("%.2f", L.Ambient.R) .. ")")
	aHora(18.6)
	Efeitos.ambiente()
	local cc = L:FindFirstChildOfClass("ColorCorrectionEffect")
	check(cc and cc.TintColor.R > cc.TintColor.B, "sunset tint is warm")
	check(C.hora(0) == 8, "the first players see the morning")
	local horas, ok = {}, true
	for s = 0, C.DIA_MINUTOS * 60, 10 do local h = C.hora(s) if h < 0 or h >= 24 then ok = false end horas[math.floor(h)] = true end
	local todas = 0
	for _ in pairs(horas) do todas = todas + 1 end
	check(ok and todas == 24, "the cycle goes through all 24 hours")
	workspace:SetAttribute("Clima", "tempestade")
	for _, f in ipairs(rawget(workspace, "_p")["_ac_Clima"].handlers) do f() end
	for _ = 1, 3 do Efeitos.ambiente() end
	check(#WARNINGS == 0, "storm with lightning runs")
	workspace:SetAttribute("Clima", "limpo")
	workspace:SetAttribute("DiaInicio", t0)
	-- wind: a tree near the camera sways
	local mundo = workspace.Mundo
	local arv = mundo:FindFirstChild("Nature") and mundo.Nature:GetChildren()[1]
	if arv then
		local base = arv:GetPivot()
		cam.CFrame = CFrame.new(base.Position + Vector3.new(0, 10, 30))
		Efeitos.definirQualidade(3)
		Efeitos.atualizarVento()
		Efeitos.passoVento(0.4)
		local c1 = arv:GetPivot()
		Efeitos.passoVento(2.1)
		local c2 = arv:GetPivot()
		local mudou = c1.LookVector:Dot(c2.LookVector) < 0.99999 or c1.RightVector:Dot(c2.RightVector) < 0.99999
		check((c2.Position - base.Position).Magnitude < 1e-6 and mudou, "plants near the camera sway in the wind, rooted in place (" .. arv.Name .. ")")
		Efeitos.definirQualidade(1)
		Efeitos.atualizarVento()
		check(L.GlobalShadows == false, "Low quality turns shadows and wind off")
		Efeitos.definirQualidade(2)
	else
		check(false, "a Nature model to test the wind")
	end
	check(game:GetService("Workspace").Terrain["Cor_Material.Grass"] ~= nil, "terrain colours set")
end
-- creatures animate near the camera
cam.CFrame = CFrame.new(w.root.Position + V(0, 10, 20))
w.root.AssemblyLinearVelocity = V(10, 0, 0)
frames(3)
local mexeu = false
for _, j in ipairs(w.root:GetChildren()) do if j.ClassName == "Motor6D" and j.Name == "P1" and j.Transform then mexeu = true end end
check(mexeu, "the wolf's legs move (procedural animation)")
local jg = p.Character.HumanoidRootPart:FindFirstChild("GrimorioJunta")
check(jg and jg.Transform ~= nil, "the grimoire bobs beside the player")
-- keyboard
FIRE(UIS.InputBegan, { KeyCode = "KeyCode.Q", UserInputType = "UserInputType.Keyboard" }, false)
FIRE(UIS.InputBegan, { KeyCode = "KeyCode.M", UserInputType = "UserInputType.Keyboard" }, false)
check(Interface.aberto == "mapa", "keyboard shortcuts (M opens the map)")
Interface.fechar()
-- the Roblox jump button of a phone covers the ultimate's button: the buttons slide left
do
	local tg = Instance.new("ScreenGui")
	tg.Name = "TouchGui"
	tg.Parent = pg
	local jb = Instance.new("ImageButton")
	jb.Name = "JumpButton"
	jb.Parent = tg
	rawget(jb, "_p").AbsolutePosition = Vector2.new(662, 235)
	rawget(jb, "_p").AbsoluteSize = Vector2.new(70, 70)
	for _, b in ipairs(raiz.Acoes:GetChildren()) do
		rawget(b, "_p").AbsolutePosition = Vector2.new(100, 300)
		rawget(b, "_p").AbsoluteSize = Vector2.new(50, 50)
	end
	rawget(raiz.Acoes.Magia4, "_p").AbsolutePosition = Vector2.new(661, 216)
	rawget(raiz.Acoes.Magia4, "_p").AbsoluteSize = Vector2.new(58, 58)
	local moveu = Interface.evitarPulo()
	check(moveu > 0 and raiz.Acoes.Position.X.Offset < 0, "buttons under the jump button slide left (" .. tostring(moveu) .. " px)")
	tg:Destroy()
end
-- no HUD button overlaps another or the Roblox jump button, on four phone screens (points, sideways)
do
	if not CAIXAS then dofile("dump_gui.lua") end
	Interface.fechar()
	raiz.Acoes.Position = UDim2.new(0, 0, 0, 0) -- (the jump-button test above slid them; check the designed layout)
	Interface.mostrarFinalizar("Uivo da Névoa") -- (the FINALIZAR button must fit too, when it shows)
	local ruins = {}
	for _, tela in ipairs({ { 800, 360 }, { 740, 360 }, { 915, 412 }, { 667, 375 } }) do
		rawget(cam, "_p").ViewportSize = Vector2.new(tela[1], tela[2])
		Interface.ajustarEscala()
		local bs = {}
		for _, b in ipairs(CAIXAS(hud, tela[1], tela[2])) do
			if b.c == "TextButton" and b.w > 1 and b.h > 1 then table.insert(bs, b) end
		end
		-- the jump button of Roblox's touch controls (as seen on a phone)
		table.insert(bs, { x = tela[1] - 140, y = tela[2] - 127, w = 72, h = 72, n = "PuloDoRoblox" })
		for i = 1, #bs do
			for j = i + 1, #bs do
				local a, b = bs[i], bs[j]
				local ox = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
				local oy = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
				if ox > 1 and oy > 1 then table.insert(ruins, tela[1] .. "x" .. tela[2] .. ": " .. a.n .. " x " .. b.n) end
			end
		end
		for _, b in ipairs(bs) do
			if b.x < -1 or b.y < -1 or b.x + b.w > tela[1] + 1 or b.y + b.h > tela[2] + 1 then table.insert(ruins, tela[1] .. "x" .. tela[2] .. ": " .. b.n .. " cut off the screen") end
		end
	end
	rawget(cam, "_p").ViewportSize = Vector2.new(800, 360)
	Interface.ajustarEscala()
	Interface.mostrarFinalizar(nil)
	check(#ruins == 0, "no HUD button overlaps or is cut, on 4 phone sizes (with FINALIZAR showing)" .. (#ruins > 0 and (": " .. table.concat(ruins, "; ")) or ""))
end
-- ---------------------------------------------------------------- the Vale do Crânio: map tabs, the land's name
do
	Interface.abrir("mapa", {}, true)
	check(Interface.aberto == "mapa" and botao(raiz, nil, "Aba_vale") ~= nil and botao(raiz, nil, "Aba_aurelia") ~= nil, "the map has a tab for each map")
	check(raiz.Painel.Conteudo.Quadro.Mundo:FindFirstChild("MarcaPortao") ~= nil, "Aurélia's map shows the gate to the Vale")
	clicar(botao(raiz, nil, "Aba_vale"))
	local q = raiz.Painel.Conteudo.Quadro
	check(q.Mundo.Imagem.Image == A.mapa_vale and q.Mundo:FindFirstChild("MarcaCranio") ~= nil, "the Vale tab shows the Vale's picture with the Giant Skull")
	check(q.Mundo.Voce.Visible == false, "the 'you' pin only on the map the knight is in")
	DUMP_MAPAVALE = DUMP_GUI and DUMP_GUI(hud)
	Interface.fechar()
	local hrp = p.Character.HumanoidRootPart
	local volta = hrp.CFrame
	hrp.CFrame = CFrame.new(640, 8, 150)
	AVANCAR(1.2)
	local reg = raiz:FindFirstChild("Regiao")
	check(reg ~= nil and reg.Nome.Text == "Vale do Crânio", "walking into the Vale shows its name")
	check(K.Musica.atual == "mus_vale", "and its own music plays")
	Interface.abrir("mapa", {}, true)
	check(raiz.Painel.Conteudo.Quadro.Mundo.Imagem.Image == A.mapa_vale and raiz.Painel.Conteudo.Quadro.Mundo.Voce.Visible == true, "in the Vale the map opens on the Vale, with you on it")
	Interface.fechar()
	hrp.CFrame = volta
	AVANCAR(1.2)
	check(raiz:FindFirstChild("Regiao") and raiz.Regiao.Nome.Text == "Reino de Aurélia", "and back: Reino de Aurélia")
	check(K.Musica.atual == "mus_aurelia" or K.Musica.atual == "mus_noite", "back to Aurélia's music")
	-- a boss close by: the battle music; at night in Aurélia: the night theme; Configurações can turn it off
	local chefe = Instance.new("Model")
	chefe:SetAttribute("Chefe", true)
	local cr = Instance.new("Part")
	cr.Name = "HumanoidRootPart"
	cr.CFrame = hrp.CFrame * CFrame.new(0, 0, -30)
	cr.Parent = chefe
	chefe.Parent = workspace.Inimigos
	AVANCAR(1.1)
	check(K.Musica.atual == "mus_chefe", "a boss nearby: the battle music")
	chefe:Destroy()
	local dia0 = workspace:GetAttribute("DiaInicio")
	local DIA = C.DIA_MINUTOS * 60
	workspace:SetAttribute("DiaInicio", workspace:GetServerTimeNow() - (13 / 24 * DIA + 1)) -- just after 19h
	AVANCAR(1.1)
	check(K.Musica.atual == "mus_noite", "night in Aurélia: the night theme (" .. tostring(K.Musica.atual) .. ")")
	workspace:SetAttribute("DiaInicio", dia0)
	Interface.abrir("config", {}, true)
	clicar(botao(raiz, nil, "Opcao_5_2"))
	check(K.Musica.ligada == false and Interface.config.musica == false, "Configurações: Música desligada")
	clicar(botao(raiz, nil, "Opcao_5_1"))
	check(K.Musica.ligada == true, "and on again")
	Interface.fechar()
	AVANCAR(5)
	check(raiz:FindFirstChild("Regiao") == nil, "the name fades away")
end
-- ---------------------------------------------------------------- the temple: change the grimoire (coins or Robux)
do
	local Rr = game:GetService("ReplicatedStorage").Remotes
	local antigo = S.d.atributo
	S.ultimoDano = -99
	S.d.moedas = 100
	Jogo.enviar(S)
	AVANCAR(0.2)
	FIRE(templo.Pedestal.ProximityPrompt.Triggered, p)
	check(Interface.aberto == "templo" and botao(raiz, nil, "TrocarMoedas") ~= nil and botao(raiz, nil, "TrocarRobux") ~= nil, "a knight with a grimoire: the temple offers to change it (coins or Robux)")
	DUMP_TEMPLO = DUMP_GUI and DUMP_GUI(hud)
	clicar(botao(raiz, nil, "TrocarMoedas"))
	check(Interface.aberto == "templo" and botao(raiz, nil, "Sim") == nil and S.d.atributo == antigo, "not enough coins: nothing happens")
	local IDS = require(game:GetService("ReplicatedStorage").RobuxIds)
	clicar(botao(raiz, nil, "TrocarRobux"))
	check(PROMPTS[#PROMPTS][1] == "produto" and PROMPTS[#PROMPTS][2] == IDS.trocagrimorio and IDS.trocagrimorio > 0, "the Robux change opens Roblox's purchase window (real product)")
	S.d.moedas = C.TROCA_GRIMORIO.moedas + 50
	Jogo.enviar(S)
	AVANCAR(0.2)
	clicar(botao(raiz, nil, "TrocarMoedas"))
	check(botao(raiz, nil, "Sim") ~= nil and raiz.Painel.Conteudo:FindFirstChild("Confirmar") ~= nil, "with the coins: it asks to confirm first")
	DUMP_TEMPLO2 = DUMP_GUI and DUMP_GUI(hud)
	clicar(botao(raiz, nil, "Sim"))
	AVANCAR(0.3)
	local cer2 = pg:FindFirstChild("Cerimonia")
	check(S.d.atributo ~= antigo and S.d.moedas == 50 and cer2 ~= nil, "the coins pay, the attribute changes (" .. antigo .. " -> " .. tostring(S.d.atributo) .. ") and the ceremony shows it")
	if cer2 then
		frames(20)
		clicar(botao(cer2, nil, "Receber"))
		clicar(botao(cer2, nil, "Comecar"))
		AVANCAR(0.5)
	end
	check(pg:FindFirstChild("Cerimonia") == nil and hud.Enabled == true and Interface.E.atributo == S.d.atributo, "back to the game with the new grimoire")
	-- a Robux "troca" (bought) is used from the temple too
	S.d.trocas = 1
	Jogo.enviar(S)
	AVANCAR(0.2)
	FIRE(templo.Pedestal.ProximityPrompt.Triggered, p)
	check(botao(raiz, nil, "UsarTroca") ~= nil, "a bought change shows 'usar troca'")
	local antes = S.d.atributo
	clicar(botao(raiz, nil, "UsarTroca"))
	clicar(botao(raiz, nil, "Sim"))
	AVANCAR(0.3)
	check(S.d.trocas == 0 and S.d.atributo ~= antes, "the bought change is used")
	local cer3 = pg:FindFirstChild("Cerimonia")
	if cer3 then
		frames(20)
		clicar(botao(cer3, nil, "Receber"))
		clicar(botao(cer3, nil, "Comecar"))
		AVANCAR(0.5)
	end
	check(pg:FindFirstChild("Cerimonia") == nil, "ceremony closed")
	-- the server refuses without coins or a change, and in combat
	S.d.moedas = 0
	check(Jogo.trocarGrimorio(S, "moedas").erro ~= nil and Jogo.trocarGrimorio(S, "troca").erro ~= nil, "no coins, no change: refused")
end
-- the buttons: the panel pops in, highlighted buttons gleam and tilt
do
	Interface.abrir("menu", {}, true)
	Interface.fechar()
	Interface.abrir("menu")
	local pop = raiz.Painel:FindFirstChild("Pop")
	check(pop ~= nil and pop.Scale < 1, "the panel pops in from smaller (the tween itself is checked on screen)")
	Interface.fechar()
end
-- ---------------------------------------------------------------- finishing blows (FINALIZAR)
do
	local F = K.Finalizacoes
	local hrp = p.Character.HumanoidRootPart
	S.finalVistos = {}
	S.ultimoDano = -99
	InimigosS.lista = {}
	local lobo = InimigosS.criar("lobo", hrp.Position.X + 6, hrp.Position.Z, { centro = { hrp.Position.X + 6, hrp.Position.Z }, raio = 1 })
	T.Combate.ferirInimigo(lobo, 1e5, S)
	AVANCAR(0.4)
	frames(2)
	check(lobo.model:FindFirstChild("MarcaFinalizar") ~= nil and lobo.model:FindFirstChild("Finalizar") ~= nil, "a stunned enemy shows 💀 FINALIZE! and glows red")
	local bf = botao(raiz, nil, "Finalizar")
	check(bf and bf.Visible and string.find(bf.Text, C.FINALIZACOES.lobo.nome, 1, true) ~= nil, "the FINALIZAR button appears near it: " .. tostring(bf and bf.Text))
	DUMP_FINALIZAR = DUMP_GUI and DUMP_GUI(hud)
	clicar(bf)
	AVANCAR(0.2)
	frames(3)
	local g = pg:FindFirstChild("Finalizacao")
	check(not lobo.vivo and F.ultima == "uivo" and g ~= nil and g.Titulo.Text == "FINALIZAÇÃO!" and g.Estilo.Text:find(C.FINALIZACOES.lobo.nome, 1, true), "FINALIZAR: the wolf's 'Uivo da Névoa' with the big title")
	check(cam.CameraType == "CameraType.Scriptable", "the camera circles the finisher")
	g.Clarao.BackgroundTransparency, g.Estilo.TextTransparency = 1, 0
	DUMP_FINAL = DUMP_GUI and DUMP_GUI(g)
	for _ = 1, 40 do AVANCAR(0.1) frames(1) end
	check(pg:FindFirstChild("Finalizacao") == nil and cam.CameraType == "CameraType.Custom", "the camera comes back after the show")
	check(not botao(raiz, nil, "Finalizar").Visible, "no stunned enemy: the button hides")
	-- every kind's show runs to the end on a body made of parts (no errors)
	local w0 = #WARNINGS
	for tipo, def in pairs(C.FINALIZACOES) do
		local m = Instance.new("Model")
		m.Name = "Boneco_" .. tipo
		local r = Instance.new("Part")
		r.Name = "HumanoidRootPart"
		r.CFrame = CFrame.new(hrp.Position + V(8, 0, 0))
		r.Parent = m
		for i = 1, 3 do
			local x = Instance.new("Part")
			x.Size = V(2, 2, 2)
			x.CFrame = CFrame.new(hrp.Position + V(8, i * 2, 0))
			x.Parent = m
		end
		m.Parent = workspace
		F.finalizar({ m = m, estilo = def.estilo, nome = def.nome, p = r.Position, tipo = tipo, cor = Color3.fromRGB(200, 100, 255), raio = 2 })
		for _ = 1, 45 do AVANCAR(0.1) frames(1) end
		local escondido = true
		for _, x in ipairs(m:GetChildren()) do if x.Name ~= "HumanoidRootPart" and x.Transparency < 1 then escondido = false end end
		check(F.ultima == def.estilo and escondido, "the " .. tipo .. " show '" .. def.nome .. "' plays to the end (body gone)")
		m:Destroy()
	end
	check(#WARNINGS == w0, "the shows raise no errors")
	InimigosS.lista = {}
end
-- the story from the missions panel: replay the prologue
do
	Interface.abrir("missoes", {}, true)
	check(botao(raiz, nil, "VerPrologo") ~= nil and botao(raiz, nil, "OuvirCapitulo") ~= nil, "the missions panel can replay the story")
	clicar(botao(raiz, nil, "VerPrologo"))
	AVANCAR(0.6)
	check(pg:FindFirstChild("Historia") ~= nil and K.Historia.cenaAtual == "prologo1", "🎬 Prólogo replays it")
	clicar(botao(pg.Historia, nil, "Pular"))
	AVANCAR(1)
	check(pg:FindFirstChild("Historia") == nil and pg.HUD.Enabled == true, "and back to the game")
end
-- every screen draws children over their parents (in Global mode a panel's background covers its own buttons)
for _, g in ipairs(pg:GetChildren()) do
	if g.ClassName == "ScreenGui" then check(g.ZIndexBehavior == "ZIndexBehavior.Sibling", "screen " .. g.Name .. " draws children over parents (Sibling)") end
end
-- every character of every text exists in Roblox's fonts (other symbols show as an empty box)
do
	local EMOJI_ANTIGO = { [0x2694] = 1, [0x2699] = 1, [0x26A0] = 1, [0x2728] = 1, [0x26AA] = 1, [0x2B50] = 1, [0x2705] = 1, [0x26A1] = 1, [0x2744] = 1, [0x2764] = 1 }
	local function ok(cp) return cp < 0x2000 or cp == 0x2014 or cp == 0x2022 or cp == 0x2026 or (cp >= 0x1F300 and cp <= 0x1F6FF) or EMOJI_ANTIGO[cp] ~= nil end
	local ruins = {}
	-- open every panel so all their texts exist
	for _, it in ipairs({ { "inventario" }, { "grimorio" }, { "status" }, { "missoes" }, { "mapa" }, { "mapa", { aba = "vale" } }, { "esquadroes" }, { "loja" }, { "config" }, { "menu" }, { "robux" }, { "templo" }, { "templo", { confirmar = "moedas" } } }) do
		local nome = it[1]
		Interface.abrir(nome, it[2] or {}, true)
		for _, raiz0 in ipairs({ pg, workspace }) do
			for _, d in ipairs(raiz0:GetDescendants()) do
				if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and type(d.Text) == "string" then
					for _, cp in utf8.codes(d.Text) do
						if not ok(cp) then ruins[utf8.char(cp) .. string.format(" U+%04X", cp)] = d.Text end
					end
				end
			end
		end
	end
	Interface.fechar()
	local lista0 = {}
	for k, v in pairs(ruins) do table.insert(lista0, k .. " in '" .. v .. "'") end
	table.sort(lista0)
	check(#lista0 == 0, "every symbol exists in Roblox's fonts" .. (#lista0 > 0 and (": " .. table.concat(lista0, "; ")) or ""))
end
check(#WARNINGS == 0, "no warnings")
for _, x in ipairs(WARNINGS) do print("  warn: " .. x) end
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
