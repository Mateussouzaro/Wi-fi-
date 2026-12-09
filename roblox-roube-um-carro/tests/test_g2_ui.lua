-- G2/G4a (Story: ROUBE-V2-G2): a interface do loop no cliente completo (roda tests/test_ui_mobile.lua com os módulos
-- Poses, Medidor, Revelacao, Carga e Ameacas na pasta UI, então todas as conferências da etapa E valem para eles) e
-- confere: medidor só na linha, segurar/soltar chama o remoto com o tempo do servidor, agulha = Arremesso.p, PERFEITO!;
-- voo da chave em arco com a câmera seguindo e o farol "SUA CHAVE"; lona puxada com clarão; banner da revelação;
-- HUD de carga com feixe até a base e seta; laser do sniper e aviso; "!" do dono; empurrão do Pego; poses (C0).
-- Fotos (tests/shots_g2.lua): v2-g2-medidor, v2-g2-revelacao, v2-g2-carga.
local G2 = { "Poses", "Medidor", "Revelacao", "Carga", "Ameacas" }
local dofile0 = dofile
local FIM0
dofile = function(p)
	local r = dofile0(p)
	if p == "tests/comum.lua" then
		local MODULE0 = MODULE
		MODULE = function(parent, name, path)
			local m = MODULE0(parent, name, path)
			if name == "MenuPrincipal" and parent.Name == "UI" then
				for _, n in ipairs(G2) do MODULE0(parent, n, "tests/_lua/StarterPlayer/StarterPlayerScripts/UI/" .. n .. ".lua") end
			end
			return m
		end
		FIM0 = FIM
		FIM = function() end -- o FIM de verdade roda no fim deste arquivo
	end
	return r
end

local function minhas()
	local ctx, M = CTX, CTX.modulos
	local pasta = CTX_PASTA
	local Config = ctx.Config
	local Regras = require(SHARED.Arremesso)
	local eu = ctx.jogador
	local pg = eu.PlayerGui
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local function quadro() FIRE(RunService.RenderStepped, 1 / 60) end
	local function tique() FIRE(RunService.Heartbeat, 0.12) end
	local function no(g, nome, W, H)
		for _, n in ipairs(LAYOUT(g, W or 640, H or 360)) do if n.o.Name == nome then return n end end
	end
	local function sobrepoe(a, b) return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1 end
	local PULO, ANALOGICO = { x = 470, y = 210, w = 170, h = 150 }, { x = 0, y = 240, w = 200, h = 120 }
	for _, n in ipairs(G2) do check(M[n] ~= nil, "módulo do loop sobe: " .. n) end
	M.MenuPrincipal.fechar()
	ctx.fechar()
	-- estado limpo para as fotos (o teste da etapa E deixa a v1 do roubo e avisos na tela)
	if M.RouboUI then M.RouboUI.fixo = false M.RouboUI.alvo(nil) end
	local function semAvisos() for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end end
	semAvisos()
	for _, n in ipairs({ "BarraRoubo", "Seta" }) do local o = pg:FindFirstChild("RoubeRoubo") and pg.RoubeRoubo.Raiz:FindFirstChild(n) if o then o.Visible = false end end

	-- ------------------------------------------------------------- HUD v1 escondido
	local hud = M.HUD.tela
	check(hud.Raiz.Esquerda.Trancar.Visible == false and hud.Raiz.Direita.Loja.Visible == false, "TRANCAR e LOJA da v1 escondidos (RECURSOS)")
	check(hud.Raiz.Esquerda.Coletar.Position.Y.Offset == 54, "Coletar sobe para o lugar do Trancar")

	-- ------------------------------------------------------------- medidor
	local Med = M.Medidor
	Med.atualizar()
	check(not Med.caixa.Visible and Med.dica.Visible, "longe da linha: só a dica")
	local mapa = workspace:FindFirstChild("Mapa")
	local plat = Instance.new("Model")
	plat.Name = "Plataforma"
	local marca = Instance.new("Part")
	marca.Name = "Marca"
	marca.CFrame = eu.Character.HumanoidRootPart.CFrame
	marca.Parent = plat
	plat.Parent = mapa
	Med.atualizar()
	check(Med.caixa.Visible and not Med.dica.Visible, "na linha: o medidor aparece")
	local r = no(Med.tela, "Medidor")
	local b = no(Med.tela, "Arremessar")
	check(r and not sobrepoe(r, PULO) and not sobrepoe(r, ANALOGICO), "medidor fora do pulo e do analógico")
	check(b and math.min(b.w, b.h) >= 56, "botão ARREMESSAR grande (≥ 56 px)")
	for _, wh in ipairs({ { 640, 360 }, { 1280, 720 }, { 1920, 1080 } }) do
		local n = no(Med.tela, "Medidor", wh[1], wh[2])
		check(n and n.x >= 0 and n.y >= 0 and n.x + n.w <= wh[1] and n.y + n.h <= wh[2], "medidor cabe em " .. wh[1] .. "x" .. wh[2])
	end
	check(#Med.caixa.Barra:GetChildren() >= 12, "barra com 10 faixas + perfeita")
	local segs = Med.segmentos(Config, Regras)
	check(#segs == 10 and near(segs[5].de, Regras.pInicioFaixa(5) / 100) and segs[10].ate == 1, "segmentos = início de cada faixa")
	RESPOSTAS.Arremesso = function(acao)
		if acao == "iniciar" then return true, { t0 = MOCK_TIME, ciclo = Config.ARREMESSO.CICLO } end
		return true, { p = 96, d = 399, faixa = 10, perfeita = true, pontoId = 47 }
	end
	local toque = { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown }
	FIRE(Med.botao.InputBegan, toque)
	check(Med.estado.segurando and Med.estado.t0 == MOCK_TIME, "segurar: pede iniciar e recebe t0")
	local t0 = MOCK_TIME
	MOCK_TIME = t0 + 0.25 * Config.ARREMESSO.CICLO
	quadro()
	check(near(Med.agulha.Position.X.Scale, 0.5, 1e-6), "agulha = p(t) do servidor (50 em 1/4 do ciclo)")
	check(Med.rotulo.Text == ctx.t("arr_faixa", 5, Config.CORREDOR.BIOMAS[5].nome), "mostra a faixa sob a agulha")
	FIRE(UIS.InputEnded, toque)
	local ult = CHAMADAS[#CHAMADAS]
	check(ult[1] == "Arremesso" and ult[2] == "soltar" and ult[3] == MOCK_TIME, "soltar manda o tempo do servidor")
	check(not Med.estado.segurando and Med.perfeito.Visible, "PERFEITO! aparece")
	check(Med.rotulo.Text == ctx.t("arr_faixa", 10, Config.CORREDOR.BIOMAS[10].nome), "resultado: faixa 10")
	-- foto do medidor segurando, agulha perto da perfeita
	FIRE(Med.botao.InputBegan, toque)
	MOCK_TIME = MOCK_TIME + 0.48 * Config.ARREMESSO.CICLO
	quadro()
	if FOTO then FOTO("v2-g2-medidor") end
	FIRE(UIS.InputEnded, toque)
	Med.perfeito.Visible = false

	-- ------------------------------------------------------------- voo da chave e câmera
	local cam = workspace.CurrentCamera
	local de, ate = Vector3.new(0, 4, -5), Vector3.new(0, 0, 174)
	local tVoo = MOCK_TIME
	FIRE(pasta.Chave.OnClientEvent, { jogadorId = eu.UserId, de = de, ate = ate, faixa = 5, perfeita = false, pontoId = 26 })
	local fx = workspace:FindFirstChild("ChavesFX")
	local chave = fx and fx:FindFirstChild("Chave")
	check(chave and chave.PrimaryPart:FindFirstChild("Rastro") and chave.PrimaryPart.Rastro.ClassName == "Trail", "chave com rastro")
	check(cam.CameraType == Enum.CameraType.Scriptable, "câmera segue a chave")
	local dur = Med.duracao(Config.LOOP, (ate - de).Magnitude)
	MOCK_TIME = tVoo + dur / 2
	quadro()
	local meio = Med.arco(de, ate, (ate - de).Magnitude * Config.LOOP.VOO_ALTURA, 0.5)
	check((chave:GetPivot().Position - meio).Magnitude < 1e-3 and meio.Y > de.Y + 10, "arco: no meio a chave está no alto")
	check((cam.CFrame.Position - meio).Magnitude < 25, "a câmera vai junto")
	MOCK_TIME = tVoo + dur + 0.01
	quadro()
	check(fx:FindFirstChild("SuaChave") ~= nil and fx:FindFirstChild("Pouso") ~= nil, "pouso: clarão e farol SUA CHAVE")
	cam.CameraType = Enum.CameraType.Custom
	local outro = { jogadorId = 999, de = de, ate = ate, faixa = 2 }
	FIRE(pasta.Chave.OnClientEvent, outro)
	check(cam.CameraType == Enum.CameraType.Custom, "chave dos outros não mexe na câmera")
	MOCK_TIME = MOCK_TIME + 3
	quadro()

	-- ------------------------------------------------------------- lona puxada
	local lonas = Instance.new("Folder")
	lonas.Name = "Lonas"
	lonas.Parent = workspace
	FIRE(workspace.ChildAdded, lonas)
	local lona = Instance.new("Model")
	local corpo = Instance.new("Part")
	corpo.CFrame = CFrame.new(0, 1.5, 174)
	corpo.Parent = lona
	lona.PrimaryPart = corpo
	lona:SetAttribute("Raridade", 5)
	lona.Parent = lonas
	FIRE(lonas.ChildAdded, lona)
	local tLona = MOCK_TIME
	lona:SetAttribute("Revelando", true)
	check(workspace:FindFirstChild("Clarao") and workspace:FindFirstChild("Coluna"), "clarão e coluna de luz (Lendário)")
	MOCK_TIME = tLona + Config.LONA.REVELACAO * 0.45
	quadro()
	check(corpo.Position.Y > 1.5 + 2 and corpo.Transparency > 0, "a lona sobe e some")

	-- ------------------------------------------------------------- revelação + carga
	local Cat = require(SHARED.CarCatalog)
	local def = Cat.daRaridade[5][1]
	local d0 = task.delay
	task.delay = function(t, f, ...) if t == Config.LONA.REVELACAO then f(...) end end
	eu:SetAttribute("Carregando", def.id)
	task.delay = d0
	local Rev = M.Revelacao
	check(Rev.banner.Visible and Rev.banner.Nome.Text == def.nome, "banner: nome do carro depois da revelação")
	check(Rev.banner.Raridade.Texto.Text == ctx.Formato.maiusculas(Config.RARIDADES[5].nome), "banner: raridade")
	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	local base = Instance.new("Model")
	base:SetAttribute("DonoId", eu.UserId)
	local tap = Instance.new("Part")
	tap.Name = "TapeteEntrega"
	tap.CFrame = CFrame.new(-120, 0.2, -150)
	tap.Parent = base
	base.Parent = bases
	bases.Parent = mapa
	local Ca = M.Carga
	Ca.atualizar()
	quadro()
	check(Ca.caixa.Visible and not Med.caixa.Visible, "carregando: HUD de carga no lugar do medidor")
	local hrp = eu.Character.HumanoidRootPart
	check(hrp:FindFirstChild("FeixeBase") and hrp.FeixeBase.ClassName == "Beam" and tap:FindFirstChild("BrilhoEntrega"), "feixe até o tapete de entrega, que brilha")
	check(Ca.distancia.Text == ctx.t("carga_dist", math.floor((tap.Position - hrp.Position).Magnitude + 0.5)), "distância até a base")
	check(near(Ca.angulo(CFrame.new(), Vector3.new(), Vector3.new(10, 0, 0)), 90) and near(Ca.angulo(CFrame.new(), Vector3.new(), Vector3.new(0, 0, -5)), 0),
		"seta relativa à câmera")
	check(Ca.carro.Text:find(def.nome, 1, true) ~= nil, "nome do carro na carga")
	local rc = no(Ca.tela, "Carga")
	check(rc and not sobrepoe(rc, PULO) and not sobrepoe(rc, ANALOGICO), "HUD de carga fora do pulo e do analógico")
	semAvisos()
	if FOTO then FOTO("v2-g2-revelacao") end
	Rev.banner.Visible, Rev.flash.Visible = false, false

	-- ------------------------------------------------------------- ameaças
	local snipers = Instance.new("Folder")
	snipers.Name = "Snipers"
	local sn = Instance.new("Model")
	local rifle = Instance.new("Part")
	rifle.Name = "Rifle"
	rifle.CFrame = CFrame.new(35, 33, 220)
	rifle.Parent = sn
	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.WorldPosition = Vector3.new(35, 33, 218)
	cano.Parent = rifle
	sn.PrimaryPart = rifle
	sn.Parent = snipers
	snipers.Parent = workspace
	sn:SetAttribute("MiraEm", MOCK_TIME - 0.9)
	sn:SetAttribute("AlvoId", eu.UserId)
	quadro()
	local laser = workspace:FindFirstChild("Laser")
	check(laser and laser.Color.R > 0.9 and laser.Size.X > 0.08, "laser vermelho engrossa com a carga")
	local Am = M.Ameacas
	check(Am.aviso.Visible and Am.aviso.Texto.Text == ctx.t("amea_sniper") and Am.borda.Visible, "aviso SNIPER MIRANDO!")
	local ra = no(Am.tela, "Aviso")
	rc = no(Ca.tela, "Carga")
	check(ra and rc and not sobrepoe(ra, rc), "aviso não cobre a caixa de carga")
	local k1 = Am.laser(0, 0.3, 1.5)
	local k2 = Am.laser(0, 1.4, 1.5)
	check(k1 < k2 and k2 <= 1, "carga do laser cresce")
	semAvisos()
	if FOTO then FOTO("v2-g2-carga") end
	sn:SetAttribute("MiraEm", 0)
	quadro()
	check(workspace:FindFirstChild("Laser") == nil, "sem mira, sem laser")
	-- dono
	local donos = Instance.new("Folder")
	donos.Name = "Donos"
	donos.Parent = workspace
	FIRE(workspace.ChildAdded, donos)
	local Dono = require(MODS.DonoNPC)
	local rig = Dono.rig("Dono1", CFrame.new(0, 0, 160), 1)
	rig:SetAttribute("Estado", "parado")
	rig.Parent = donos
	FIRE(donos.ChildAdded, rig)
	rig:SetAttribute("AlvoId", eu.UserId)
	rig:SetAttribute("Estado", "susto")
	if Config.RECURSOS.donoNPC == false then -- v3 (ROUBE-V3-VOO): sem dono NPC, sem "!"
		check(rig.Head:FindFirstChild("Alerta") == nil, "v3: dono desligado, sem ! sobre a cabeça")
	else
		check(rig.Head:FindFirstChild("Alerta") and rig.Head.Alerta.Texto.Text == "!", "! sobre o dono assustado")
	end
	local J = M.Poses.juntas(rig)
	check(J.dir and J.esq and J.qdir and J.qesq, "rig do dono com 4 juntas")
	local c0 = J.qdir.C0
	rig:SetAttribute("Estado", "persegue")
	quadro()
	check(J.qdir.C0 ~= c0 or J.dir.C0 ~= CFrame.new(1, 0.5, 0), "dono corre (pernas e braços giram)")
	rig:SetAttribute("Estado", "parado")
	quadro()
	check(rig.Head:FindFirstChild("Alerta") == nil and J.qdir.C0.Position == c0.Position, "parado: sem alerta e pose base")
	-- pego
	FIRE(pasta.Pego.OnClientEvent, { por = "sniper", ate = MOCK_TIME + 1.2, empurrao = Vector3.new(-39, 21, 0) })
	check(hrp.AssemblyLinearVelocity == Vector3.new(-39, 21, 0), "o empurrão é aplicado no cliente")
	-- poses puras
	local P = M.Poses
	check(P.anguloArremesso(0) == 0 and near(P.anguloArremesso(P.AJUSTES.T_ARMAR), P.AJUSTES.ARMAR) and P.anguloArremesso(5) == nil, "arremesso: arma, chicoteia e acaba")
	local g = P.girar(CFrame.new(1, 0.5, 0), math.pi)
	check((g.Position - Vector3.new(1, 0.5, 0)).Magnitude < 1e-9 and near(g.UpVector.Y, -1, 1e-9), "girar mantém a junta e vira o braço para cima")

	-- limpa para as fotos da etapa E
	eu:SetAttribute("Carregando", "")
	plat:Destroy()
	snipers:Destroy()
	donos:Destroy()
	Am.aviso.Visible, Am.borda.Visible = false, false
	ctx.mudou("estado")
end

local FIM_E = FIM_FOTOS
FIM_FOTOS = function()
	minhas()
	if FIM_E then FIM_E() end
end
dofile("tests/test_ui_mobile.lua")
dofile = dofile0
FIM0()
