-- ROUBE-BONITO-FX: os efeitos no cliente completo (roda tests/test_ui_mobile.lua com os módulos do loop + UI/Efeitos e
-- UI/Juice na pasta UI). Confere cada efeito do pedido e que tudo some (limpeza pela vida) dentro do teto.
-- Fotos (tests/shots_fx.lua): fx-perfeito, fx-sniper, fx-voo.
local MODS_UI = { "Efeitos", "Poses", "Medidor", "Revelacao", "Carga", "Ameacas", "Voo", "Juice" }
local dofile0 = dofile
local FIM0
dofile = function(p)
	local r = dofile0(p)
	if p == "tests/comum.lua" then
		local MODULE0 = MODULE
		MODULE = function(parent, name, path)
			local m = MODULE0(parent, name, path)
			if name == "MenuPrincipal" and parent.Name == "UI" then
				for _, n in ipairs(MODS_UI) do MODULE0(parent, n, "tests/_lua/StarterPlayer/StarterPlayerScripts/UI/" .. n .. ".lua") end
			end
			return m
		end
		FIM0 = FIM
		FIM = function() end
	end
	return r
end

local function minhas()
	local ctx, M = CTX, CTX.modulos
	local Config = ctx.Config
	local F = Config.FX
	local eu = ctx.jogador
	local RunService = game:GetService("RunService")
	local Players = game:GetService("Players")
	local function quadro() FIRE(RunService.RenderStepped, 1 / 60) FIRE(RunService.Heartbeat, 1 / 60) end
	local function limparToasts() for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end end
	for _, n in ipairs(MODS_UI) do check(M[n] ~= nil, "módulo sobe: " .. n) end
	M.MenuPrincipal.fechar()
	ctx.fechar()
	if M.RouboUI then M.RouboUI.fixo = false M.RouboUI.alvo(nil) end
	limparToasts()
	local FX = M.Efeitos
	local function pastaFX() return workspace:FindFirstChild("EfeitosFX") end
	local function contar(nome)
		local n, p = 0, pastaFX()
		for _, c in ipairs(p and p:GetChildren() or {}) do if c.Name == nome then n = n + 1 end end
		return n
	end
	local function esvaziar()
		MOCK_TIME = MOCK_TIME + 30
		FX.passo()
		return FX.vivos() == 0 and #(pastaFX() and pastaFX():GetChildren() or {}) == 0
	end
	local ch = eu.Character
	local hrp = ch.HumanoidRootPart
	local cabeca = Instance.new("Part")
	cabeca.Name = "Head"
	cabeca.CFrame = hrp.CFrame * CFrame.new(0, 1.5, 0)
	cabeca.Parent = ch
	local hum = Instance.new("Humanoid")
	hum.Parent = ch
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70

	-- ------------------------------------------------------------- teto e limpeza
	for _ = 1, F.MAX_ATIVOS * 3 do FX.nuvem(Vector3.new(0, 5, 0)) end
	check(FX.vivos() == F.MAX_ATIVOS and #pastaFX():GetChildren() == F.MAX_ATIVOS, "teto: nunca mais que MAX_ATIVOS efeitos vivos")
	check(esvaziar(), "tudo some depois da vida (Debris + passo)")

	-- ------------------------------------------------------------- arremesso: rastro, brilho, giro, anel, PERFEITO!
	local de, ate = Vector3.new(0, 5, 0), Vector3.new(-7.5, 0, 150)
	M.Medidor.voar({ jogadorId = 99, de = de, ate = ate, faixa = 6, perfeita = true, pontoId = nil })
	local chave = workspace.ChavesFX:FindFirstChild("Chave")
	check(chave and chave.Argola:FindFirstChild("Brilho") and chave.Argola.Brilho.ClassName == "ParticleEmitter", "chave com brilho na argola")
	check(chave and chave.Haste.Rastro.WidthScale ~= nil, "rastro da chave afina no fim")
	MOCK_TIME = MOCK_TIME + 0.3
	quadro()
	local giro = chave and chave.PrimaryPart.CFrame
	check(giro and math.abs(giro.LookVector.Y) > 0.01, "a chave gira no ar")
	MOCK_TIME = MOCK_TIME + 3
	quadro()
	check(contar("Anel") >= 1 and contar("FaiscasChave") == 1, "pouso da chave: anel de impacto e faíscas")
	local fov0 = cam.FieldOfView or 70
	local animar0 = ctx.Tema.animar
	ctx.Tema.animar = function() end -- congela os tweens: o chute fica visível antes de voltar
	FX.perfeito()
	ctx.Tema.animar = animar0
	check(FX.estrela.Visible and FX.flashFrame.Visible, "PERFEITO!: raios e clarão na tela")
	check(near(cam.FieldOfView, fov0 + F.PERFEITO_FOV), "PERFEITO!: chute do campo de visão")
	if FOTO then FOTO("fx-perfeito") end
	cam.FieldOfView = fov0
	FX.estrela.Visible, FX.flashFrame.Visible = false, false
	check(esvaziar(), "efeitos do arremesso somem")

	-- ------------------------------------------------------------- voo liso de OUTRO jogador, nuvens, choque
	local Voo = require(SHARED.Voo)
	local outro = NOVO_JOGADOR(2, "Outro")
	local och = Instance.new("Model")
	local ohrp = Instance.new("Part")
	ohrp.Name = "HumanoidRootPart"
	ohrp.CFrame = CFrame.new(0, 3, 10)
	ohrp.Parent = och
	och.PrimaryPart = ohrp
	och.Parent = workspace
	outro.Character = och
	local vde, vate = Vector3.new(0, 3, 10), Vector3.new(0, 3, 130)
	outro:SetAttribute("Voando", true)
	outro:SetAttribute("VooDe", vde)
	outro:SetAttribute("VooAte", vate)
	outro:SetAttribute("VooInicio", MOCK_TIME)
	outro:SetAttribute("VooFim", MOCK_TIME + Voo.duracao(120))
	MOCK_TIME = MOCK_TIME + Voo.duracao(120) * 0.4
	quadro()
	local esperado = Voo.cframe(vde, vate, Voo.altura(120), 0.4)
	check((ohrp.Position - esperado.Position).Magnitude < 1e-3, "voo de outro jogador redesenhado no arco do servidor (liso)")
	check(contar("Nuvem") >= 1, "nuvenzinhas atrás de quem voa")
	MOCK_TIME = MOCK_TIME + Voo.duracao(120)
	outro:SetAttribute("VooPousoEm", MOCK_TIME)
	outro:SetAttribute("Voando", false)
	outro:SetAttribute("VooFim", 0)
	check(contar("Anel") >= 2 and contar("Bola") >= 1, "pouso: onda de choque")
	-- voo do jogador local: rampa do FOV
	eu:SetAttribute("Voando", true)
	eu:SetAttribute("VooDe", hrp.Position)
	eu:SetAttribute("VooAte", hrp.Position + Vector3.new(0, 0, 200))
	eu:SetAttribute("VooInicio", MOCK_TIME)
	eu:SetAttribute("VooFim", MOCK_TIME + 1.6)
	MOCK_TIME = MOCK_TIME + 0.8
	quadro()
	check(near(cam.FieldOfView, Config.VOO.FOV, 1e-3), "voo: campo de visão no alvo no meio do voo")
	limparToasts()
	M.Medidor.atualizar() -- (10 Hz no jogo) voando: sem a dica da linha
	check(not M.Medidor.dica.Visible, "voando: sem dica da linha na foto")
	if FOTO then FOTO("fx-voo") end
	MOCK_TIME = MOCK_TIME + 0.8
	eu:SetAttribute("VooPousoEm", MOCK_TIME)
	eu:SetAttribute("Voando", false)
	eu:SetAttribute("VooFim", 0)
	eu:SetAttribute("VooInicio", 0)
	quadro()
	check(hum.CameraOffset ~= nil and hum.CameraOffset.Magnitude > 0, "pouso do jogador local: a câmera treme")
	hrp.CFrame = CFrame.new(0, 3, 0)
	cam.FieldOfView = fov0
	hum.CameraOffset = Vector3.new()
	check(esvaziar(), "efeitos do voo somem")

	-- ------------------------------------------------------------- carregar: balanço, brilhos, suor, poeira, nome 3D
	local carro = Instance.new("Model")
	carro.Name = "CarroCarregado"
	local base = Instance.new("Part")
	base.Name = "Base"
	base.CFrame = hrp.CFrame * CFrame.new(0, 6, 0)
	base.Parent = carro
	carro.PrimaryPart = base
	local solda = Instance.new("WeldConstraint")
	solda.Name = "SoldaCarga"
	solda.Part0, solda.Part1 = hrp, base
	solda.Parent = base
	carro.Parent = ch
	eu:SetAttribute("Carregando", "cometa_azul")
	hrp.AssemblyLinearVelocity = Vector3.new(14, 0, 0)
	quadro()
	check(solda.Enabled == false and base.Anchored == true, "carro solto da solda SÓ no cliente (balança)")
	check(base:FindFirstChild("BrilhoRaridade") and cabeca:FindFirstChild("Suor"), "brilhos da raridade no carro e suor na cabeça")
	local y = hrp.CFrame:ToObjectSpace(base.CFrame).Position.Y
	check(y >= 6 - 0.05 and y <= 6 + F.BALANCO_AMP + 1e-6, "carro balança sobre a cabeça")
	check(contar("Nuvem") >= 1, "poeira dos passos correndo")
	M.Juice.revelou(eu)
	check(cabeca:FindFirstChild("Texto3D") and cabeca.Texto3D.Rotulo.Text == "Cometa Azul", "nome do carro em 3D sobre a cabeça")
	quadro()
	check(M.Juice.segurando() and cam.CameraType == Enum.CameraType.Scriptable, "câmera segura no carro revelado")
	MOCK_TIME = MOCK_TIME + F.CAMERA_SEGURA + 0.05
	quadro()
	check(not M.Juice.segurando() and cam.CameraType == Enum.CameraType.Custom, "câmera volta ao jogador")

	-- ------------------------------------------------------------- sniper: laser com brilho, cor, tiro, vinheta
	local Am = M.Ameacas
	local snipers = Instance.new("Folder")
	snipers.Name = "Snipers"
	local sn = Instance.new("Model")
	local rifle = Instance.new("Part")
	rifle.Name = "Rifle"
	rifle.CFrame = CFrame.new(0, 29, 401)
	rifle.Parent = sn
	sn.PrimaryPart = rifle
	sn.Parent = snipers
	snipers.Parent = workspace
	sn:SetAttribute("AlvoId", eu.UserId)
	sn:SetAttribute("MiraEm", MOCK_TIME - Config.SNIPER.LASER * 0.2)
	quadro()
	local laser = workspace:FindFirstChild("Laser")
	local k1 = Am.cargaMinha
	local c1 = laser and laser.Color
	check(laser and laser:FindFirstChild("Brilho") and laser.Brilho.ClassName == "Beam", "laser nítido com brilho (Beam)")
	check(FX.vinhetaFrame.Visible, "vinheta vermelha enquanto miram em mim")
	local t1 = FX.vinhetaFrame.Esq1.BackgroundTransparency
	sn:SetAttribute("MiraEm", MOCK_TIME - Config.SNIPER.LASER * 0.95)
	quadro()
	local c2 = laser.Color
	check(Am.cargaMinha > k1 and c2.G < c1.G, "carga: o laser vai do amarelo ao vermelho")
	check(FX.vinhetaFrame.Esq1.BackgroundTransparency < t1, "vinheta mais forte com a carga")
	limparToasts()
	if FOTO then FOTO("fx-sniper") end
	sn:SetAttribute("Acertou", true)
	sn:SetAttribute("TiroEm", MOCK_TIME)
	Am.tiro(sn) -- (o mock não dispara ChildAdded: chama o handler do TiroEm direto)
	check(contar("Traco") == 1 and contar("Acerto") == 1 and contar("Bola") >= 1, "tiro: clarão na boca, traço e faíscas no acerto")
	check(FX.flashFrame.Visible, "acerto em mim: tela pisca")
	sn:SetAttribute("MiraEm", 0)
	sn:SetAttribute("AlvoId", 0)
	quadro()
	check(not FX.vinhetaFrame.Visible, "sem mira: sem vinheta")
	-- escondido: cobertura brilha verde
	local cob = Instance.new("Part")
	cob.Name = "Muro"
	cob.CFrame = hrp.CFrame * CFrame.new(0, 0, 6)
	cob.Parent = workspace
	cob:AddTag("Cobertura")
	local CS = game:GetService("CollectionService")
	CS.GetTagged = function(_, tag)
		local t = {}
		for _, d in ipairs(workspace:GetDescendants()) do if d:HasTag(tag) then table.insert(t, d) end end
		return t
	end
	eu:SetAttribute("Escondido", true)
	quadro()
	check(Am.escondido.Visible and Am.cobertura() and Am.cobertura().Adornee == cob, "escondido: a cobertura brilha verde")
	eu:SetAttribute("Escondido", false)
	quadro()
	check(Am.cobertura() == nil, "visível: brilho da cobertura some")
	snipers:Destroy()
	cob:Destroy()
	eu:SetAttribute("Carregando", "")
	carro:Destroy()
	FX.flashFrame.Visible = false
	check(esvaziar(), "efeitos do carregar e do sniper somem")

	-- ------------------------------------------------------------- entrega: queda com quique, moedas, +$/s, comemora
	local Ch = M.Chegada
	local vaga = Instance.new("Model")
	local vp = Instance.new("Part")
	vp.CFrame = CFrame.new(50, 1, 50)
	vp.Parent = vaga
	vaga.PrimaryPart = vp
	vaga.Parent = workspace
	vaga:SetAttribute("ChegadaTipo", "entrega")
	vaga:SetAttribute("ChegadaDe", Vector3.new(40, 3, 40))
	vaga:SetAttribute("ChegadaPortao", Vector3.new(45, 1, 45))
	vaga:SetAttribute("ChegadaEm", MOCK_TIME)
	vaga:SetAttribute("CarroId", "cometa_azul")
	vaga:SetAttribute("Raridade", 4)
	vaga:SetAttribute("DonoId", eu.UserId)
	check(Ch.observar(vaga) and near(vp.Position.Y, 1 + F.QUEDA_ALT, 1e-6), "entrega: o carro começa no alto")
	Ch.passo(F.QUEDA_T * 0.6)
	check(vp.Position.Y > 1 and contar("Anel") == 1, "quica depois do impacto (poeira no chão)")
	Ch.passo(F.QUEDA_T)
	check(near(vp.Position.Y, 1, 1e-6) and Ch.ativos() == 0, "termina exatamente na vaga do servidor")
	local popup = nil
	for _, c in ipairs(pastaFX():GetChildren()) do if c.Name == "Texto3D" then popup = c end end
	check(contar("Moedas") == 1 and contar("Confete") == 1, "moedas e confete na base")
	check(popup and popup.Texto3D.Rotulo.Text:sub(1, 2) == "+$", "popup +$/s em 3D")
	check(M.Poses.comemorando(eu.UserId), "o dono comemora")
	check(M.Poses.anguloComemora(0.1, F.COMEMORA_T) ~= nil and M.Poses.anguloComemora(F.COMEMORA_T, F.COMEMORA_T) == nil, "aceno acaba")
	vaga:Destroy()

	-- ------------------------------------------------------------- barracas
	M.BarracasUI.efeito("venda", 1500)
	check(contar("Moedas") == 2 and contar("Texto3D") == 2, "venda: chuva de dinheiro e +$")
	M.BarracasUI.efeito("fusao", 5)
	check(contar("Vortice") == math.min(F.VORTICE_PECAS, F.MAX_ATIVOS), "fusão: vórtice")
	MOCK_TIME = MOCK_TIME + 5
	eu:SetAttribute("Rastro", "fogo")
	check(ch:FindFirstChild("BrilhoFX") and contar("RastroNovo") == 1, "rastro comprado: brilho no personagem")
	FX.flashFrame.Visible = false
	check(esvaziar(), "efeitos da entrega e das barracas somem")
	check(ch:FindFirstChild("BrilhoFX") == nil, "o brilho do rastro também some")
	eu:SetAttribute("Rastro", "")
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
