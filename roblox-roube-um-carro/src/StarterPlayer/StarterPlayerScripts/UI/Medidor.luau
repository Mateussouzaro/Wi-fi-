-- Medidor de força da chave (G4a, plan-v2 §2; design/brief-v2.md §1.1-§1.2 e §2; Story: ROUBE-V2-G2). Celular primeiro:
-- botão grande ARREMESSAR (segurar e soltar; tecla F / R2 no PC e no controle), barra com as 10 faixas na cor da
-- raridade, agulha na onda triangular de Shared/Arremesso.p (o MESMO cálculo do servidor, com o t0 e o ciclo que ele
-- devolve), "PERFEITO!" na janela ≥ PERFEITA_P. O voo da chave (evento Chave, todos veem) é um arco com rastro; a
-- câmera do arremessador segue a chave e volta. O ponto reservado ganha um farol "SUA CHAVE" com a contagem.
-- Só PEDE ao servidor (remoto Arremesso); tudo aqui é visual.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Medidor = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

--- Raridade "da placa" da faixa f (maior peso; empate -> a mais rara), a mesma regra do Corredor.
function Medidor.raridadeDaFaixa(Config, f: number): number
	local melhor, peso = 1, -1
	for r, w in pairs(Config.CORREDOR.BIOMAS[f].pesos) do
		if w > peso or (w == peso and r > melhor) then melhor, peso = r, w end
	end
	return melhor
end

--- Segmentos da barra: { { de, ate, faixa, r } } em fração 0..1 do medidor (início de cada faixa = Arremesso.pInicioFaixa).
function Medidor.segmentos(Config, Regras)
	local t = {}
	local n = Config.CORREDOR.FAIXAS
	for f = 1, n do
		local de = Regras.pInicioFaixa(f) / 100
		local ate = f < n and Regras.pInicioFaixa(f + 1) / 100 or 1
		table.insert(t, { de = de, ate = ate, faixa = f, r = Medidor.raridadeDaFaixa(Config, f) })
	end
	return t
end

--- Ponto do arco da chave em u (0..1): reta de -> ate + parábola de altura h.
function Medidor.arco(de: Vector3, ate: Vector3, h: number, u: number): Vector3
	return de:Lerp(ate, u) + Vector3.new(0, 4 * h * u * (1 - u), 0)
end

--- Duração do voo para a distância (Config.LOOP.VOO_VEL, entre VOO_MIN e VOO_MAX).
function Medidor.duracao(L, dist: number): number
	return math.clamp(dist / L.VOO_VEL, L.VOO_MIN, L.VOO_MAX)
end

function Medidor.criar(ctx)
	local Tema, Config = ctx.Tema, ctx.Config
	local C, L = Tema.COR, Config.LOOP
	local Regras = require(RS:WaitForChild("Shared"):WaitForChild("Arremesso"))
	local eu = ctx.jogador
	local tela = ctx.tela("RoubeMedidor", 3)
	local raiz = ctx.raiz(tela)
	Medidor.tela = tela

	-- caixa do medidor (embaixo, entre o analógico e o pulo)
	local caixa = Tema.novo("Frame", { Name = "Medidor", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 15, 1, -8), Size = UDim2.fromOffset(250, 122), Visible = false }, raiz)
	local rot = Tema.rotulo(caixa, { nome = "Rotulo", texto = ctx.t("arr_segure"), tam = 15, peso = "pesado", italico = true, contorno = 2,
		size = UDim2.new(1, 0, 0, 20), pos = UDim2.fromOffset(0, 0) })
	local barra = Tema.novo("Frame", { Name = "Barra", BackgroundColor3 = C.escuro, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 30), ClipsDescendants = true }, caixa)
	Tema.canto(barra, 8)
	Tema.borda(barra, C.escuro, 2.5)
	local segs = Medidor.segmentos(Config, Regras)
	for _, s in ipairs(segs) do
		local cor = Config.RARIDADES[s.r].cor2 or Config.RARIDADES[s.r].cor
		Tema.novo("Frame", { Name = "Faixa" .. s.faixa, BackgroundColor3 = cor, BorderSizePixel = 0, Position = UDim2.new(s.de, 0, 0, 0),
			Size = UDim2.new(s.ate - s.de, 0, 1, 0), BackgroundTransparency = 0.05 }, barra)
	end
	local pp = Config.ARREMESSO.PERFEITA_P / 100
	local perf = Tema.novo("Frame", { Name = "Perfeita", BackgroundColor3 = C.ouro, BorderSizePixel = 0, Position = UDim2.new(pp, 0, 0, 0),
		Size = UDim2.new(1 - pp, 0, 1, 0), ZIndex = 2 }, barra)
	Tema.borda(perf, Color3.new(1, 1, 1), 1.5)
	Tema.novo("Frame", { Name = "Brilho", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0.35, 0), ZIndex = 3 }, barra)
	local agulha = Tema.novo("Frame", { Name = "Agulha", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(0, 6, 1, 6), ZIndex = 4 }, barra)
	Tema.borda(agulha, C.escuro, 2)
	local botao
	botao = Tema.botao(caixa, { nome = "Arremessar", icone = "🔑", texto = ctx.t("arr_botao"), cor = C.laranja, tamTexto = 18, tamIcone = 24,
		size = UDim2.fromOffset(176, 60), pos = UDim2.new(0.5, 0, 1, 0), ancora = Vector2.new(0.5, 1),
		aoClicar = function() Medidor.toque() end })
	-- dica: vá até a linha
	local dica = Tema.novo("Frame", { Name = "Dica", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 10, 1, -14),
		Size = UDim2.fromOffset(250, 34), BackgroundColor3 = C.painel, BorderSizePixel = 0, Visible = false }, raiz)
	Tema.canto(dica, 17)
	Tema.borda(dica, C.ouro, 2)
	Tema.rotulo(dica, { nome = "Texto", texto = ctx.t("arr_va_linha"), tam = 13, peso = "pesado", italico = true })
	-- PERFEITO! (centro)
	local perfeito = Tema.rotulo(raiz, { nome = "Perfeito", texto = ctx.t("arr_perfeito"), tam = 40, peso = "pesado", italico = true, cor = C.ouro,
		contorno = 3, size = UDim2.fromOffset(320, 56), pos = UDim2.new(0.5, 0, 0.42, 0), ancora = Vector2.new(0.5, 0.5) })
	perfeito.Visible = false
	Medidor.caixa, Medidor.dica, Medidor.perfeito, Medidor.agulha, Medidor.rotulo, Medidor.botao = caixa, dica, perfeito, agulha, rot, botao

	-- ------------------------------------------------------------- estado do medidor
	local est = { segurando = false, esperando = false, soltarPendente = false, t0 = nil, ciclo = Config.ARREMESSO.CICLO }
	Medidor.estado = est
	local function poses() return ctx.modulos.Poses end

	local function mostrarResultado(r)
		if type(r) ~= "table" then return end
		local b = Config.CORREDOR.BIOMAS[r.faixa]
		rot.Text = ctx.t("arr_faixa", r.faixa, b and b.nome or "")
		if r.perfeita then
			if ctx.modulos.Efeitos then ctx.modulos.Efeitos.perfeito() end -- ROUBE-BONITO-FX: raios, clarão, FOV
			perfeito.Visible = true
			local esc = perfeito:FindFirstChild("Escala") or Tema.novo("UIScale", { Name = "Escala" }, perfeito)
			esc.Scale = 0.4
			Tema.animar(esc, 0.18, { Scale = 1.15 })
			ctx.som("uau")
			task.delay(1.1, function() perfeito.Visible = false end)
		end
	end

	function Medidor.soltar()
		if not est.segurando then return end
		if est.esperando then est.soltarPendente = true return end
		est.segurando, est.soltarPendente = false, false
		local t0 = est.t0
		est.t0 = nil
		if poses() then poses().preparar(false) end
		if not t0 then return end
		local t = ctx.agora()
		ctx.chamar("Arremesso", { "soltar", t }, function(ok, r) if ok then mostrarResultado(r) end end)
	end

	function Medidor.apertar()
		if est.segurando or est.esperando then return end
		est.segurando, est.esperando, est.t0 = true, true, nil
		rot.Text = ctx.t("arr_segure")
		if poses() then poses().preparar(true) end
		ctx.chamar("Arremesso", { "iniciar" }, function(ok, r)
			est.esperando = false
			if not ok or type(r) ~= "table" or type(r.t0) ~= "number" then
				est.segurando, est.soltarPendente = false, false
				if poses() then poses().preparar(false) end
				return
			end
			est.t0, est.ciclo = r.t0, r.ciclo or Config.ARREMESSO.CICLO
			if est.soltarPendente then Medidor.soltar() end
		end)
	end

	--- Toque rápido (Activated sem segurar): começa e solta assim que o servidor responder.
	local ultimoInput = -math.huge
	function Medidor.toque()
		if os.clock() - ultimoInput < 0.6 then return end
		Medidor.apertar()
		Medidor.soltar()
	end

	local function eTocar(i)
		return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
	end
	local toqueAtual = nil
	botao.InputBegan:Connect(function(i)
		if eTocar(i) then
			ultimoInput = os.clock()
			toqueAtual = i
			Medidor.apertar()
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if (toqueAtual and i == toqueAtual) or (eTocar(i) and est.segurando and toqueAtual == nil) then
			toqueAtual = nil
			ultimoInput = os.clock()
			Medidor.soltar()
		elseif i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonR2 then
			Medidor.soltar()
		end
	end)
	UserInputService.InputBegan:Connect(function(i, processado)
		if processado or not caixa.Visible then return end
		if i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonR2 then Medidor.apertar() end
	end)

	-- agulha a cada quadro (mesma conta do servidor)
	RunService.RenderStepped:Connect(function()
		if not est.t0 then return end
		local p = Regras.p(math.max(0, ctx.agora() - est.t0), est.ciclo)
		agulha.Position = UDim2.new(p / 100, 0, 0.5, 0)
		local f = Regras.faixa(Regras.distancia(p))
		local b = Config.CORREDOR.BIOMAS[f]
		rot.Text = Regras.perfeita(p) and ctx.t("arr_perfeito") or ctx.t("arr_faixa", f, b.nome)
		rot.TextColor3 = Regras.perfeita(p) and C.ouro or C.texto
	end)

	-- ------------------------------------------------------------- visível só na linha de arremesso
	local marca = nil
	local function acharMarca()
		if marca and marca.Parent then return marca end
		local mapa = workspace:FindFirstChild("Mapa")
		local pl = mapa and mapa:FindFirstChild("Plataforma")
		marca = pl and pl:FindFirstChild("Marca")
		return marca
	end
	function Medidor.pertoDaLinha(): boolean
		local ch = eu.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local m = acharMarca()
		return hrp ~= nil and m ~= nil and (hrp.Position - m.Position).Magnitude <= L.LINHA_RAIO
	end
	local farol = nil
	local function atualizar()
		local carregando = (eu:GetAttribute("Carregando") or "") ~= ""
		local livre = not ctx.menuAberto and ctx.painel == nil and not carregando and eu:GetAttribute("Voando") ~= true -- v3: voando
		local perto = Medidor.pertoDaLinha()
		caixa.Visible = livre and (perto or est.segurando)
		dica.Visible = livre and not perto and not est.segurando and farol == nil
		if not caixa.Visible and est.segurando then Medidor.soltar() end
	end
	Medidor.atualizar = atualizar
	ctx.aCada(atualizar)
	ctx.aoMudar(atualizar)
	eu:GetAttributeChangedSignal("Carregando"):Connect(atualizar)

	-- ------------------------------------------------------------- voo da chave (evento Chave)
	local pastaFx = nil
	local function fx()
		if pastaFx and pastaFx.Parent then return pastaFx end
		pastaFx = Instance.new("Folder")
		pastaFx.Name = "ChavesFX"
		pastaFx.Parent = workspace
		return pastaFx
	end
	local OURO = rgb(255, 205, 50)
	local function peca(pai, nome, tam, cor, forma)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if forma then p.Shape = forma end
		p.Parent = pai
		return p
	end
	--- Monta a chave dourada (argola, haste, dentes) com rastro e luz. `cor` (ROUBE-BONITO-FX) = cor do resultado do
	--- medidor no rastro (raridade da faixa; ouro no PERFEITO). -> Model, haste
	function Medidor.chave(cor)
		local m = Instance.new("Model")
		m.Name = "Chave"
		local haste = peca(m, "Haste", Vector3.new(0.35, 0.35, 2.2), OURO)
		m.PrimaryPart = haste
		local argola = peca(m, "Argola", Vector3.new(1.3, 1.3, 1.3), OURO, Enum.PartType.Ball)
		local dente = peca(m, "Dente", Vector3.new(0.3, 0.7, 0.5), OURO)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "Rastro0", "Rastro1"
		a0.Position, a1.Position = Vector3.new(0, 0.5, 0), Vector3.new(0, -0.5, 0)
		a0.Parent, a1.Parent = haste, haste
		local tr = Instance.new("Trail")
		tr.Name = "Rastro"
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(cor or OURO, Color3.new(1, 1, 1))
		tr.Transparency = NumberSequence.new(0.1, 1)
		tr.Lifetime = 0.45
		tr.WidthScale = NumberSequence.new(1, 0.2)
		-- brilho na argola (ROUBE-BONITO-FX): estrelinhas brancas/douradas que ficam para trás
		local brilho = Instance.new("ParticleEmitter")
		brilho.Name = "Brilho"
		brilho.Color = ColorSequence.new(Color3.new(1, 1, 1), cor or OURO)
		brilho.LightEmission = 1
		brilho.Size = NumberSequence.new(0.7, 0)
		brilho.Speed = NumberRange.new(1, 3)
		brilho.Lifetime = NumberRange.new(0.25, 0.45)
		brilho.Rate = Config.FX.CHAVE_BRILHO
		brilho.Parent = argola
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Parent = haste
		local luz = Instance.new("PointLight")
		luz.Color, luz.Range, luz.Brightness = cor or OURO, 12, 2
		luz.Parent = haste
		return m, haste, argola, dente
	end
	local function pousar(c, cor)
		local burst = peca(fx(), "Pouso", Vector3.new(1, 1, 1), cor, Enum.PartType.Ball)
		burst.CFrame = CFrame.new(c.ate + Vector3.new(0, 1, 0))
		burst.Transparency = 0.2
		Tema.animar(burst, 0.45, { Size = Vector3.new(14, 14, 14), Transparency = 1 })
		task.delay(0.5, function() burst:Destroy() end)
		local FX = ctx.modulos.Efeitos -- ROUBE-BONITO-FX: anel de impacto e faíscas no ponto
		if FX then
			FX.anel(c.ate, cor)
			FX.estouro(c.ate + Vector3.new(0, 1, 0), { nome = "FaiscasChave", cor = ColorSequence.new(cor, Color3.new(1, 1, 1)), n = 18, vel = { 10, 20 }, espalha = 70, gravidade = -30 })
		end
	end
	local function marcarReserva(c)
		if farol then farol:Destroy() farol = nil end
		if not c.pontoId then return end
		local col = peca(fx(), "SuaChave", Vector3.new(60, 2.2, 2.2), OURO, Enum.PartType.Cylinder)
		col.CFrame = CFrame.new(c.ate + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		col.Transparency = 0.55
		local bb = Instance.new("BillboardGui")
		bb.Name = "Texto"
		bb.Size = UDim2.fromOffset(150, 46)
		bb.StudsOffset = Vector3.new(0, 0, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = col
		bb.Parent = col
		local t = Instance.new("TextLabel")
		t.Name = "Rotulo"
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = OURO
		t.TextStrokeTransparency = 0
		t.Text = ctx.t("arr_sua_chave")
		t.Parent = bb
		bb.StudsOffsetWorldSpace = Vector3.new(0, -24, 0)
		farol = col
		local fim = ctx.agora() + Config.CORREDOR.RESERVA
		local con
		con = RunService.Heartbeat:Connect(function()
			local resta = fim - ctx.agora()
			if resta <= 0 or (eu:GetAttribute("Carregando") or "") ~= "" or farol ~= col then
				con:Disconnect()
				if farol == col then farol = nil end
				col:Destroy()
				return
			end
			t.Text = ctx.t("arr_pegue", math.ceil(resta))
		end)
	end

	--- Voo da chave de c.de a c.ate (evento Chave). Câmera segue se for minha.
	function Medidor.voar(c)
		if type(c) ~= "table" or typeof(c.de) ~= "Vector3" or typeof(c.ate) ~= "Vector3" then return end
		local minha = c.jogadorId == eu.UserId
		if ctx.modulos.Poses then ctx.modulos.Poses.arremessar(c.jogadorId) end
		local r = c.faixa and Medidor.raridadeDaFaixa(Config, c.faixa) or 1
		local cor = Config.RARIDADES[r].cor2 or Config.RARIDADES[r].cor
		if c.perfeita then cor = OURO end
		local m, haste = Medidor.chave(cor)
		m.Parent = fx()
		local dist = (c.ate - c.de).Magnitude
		local dur = Medidor.duracao(L, dist)
		local h = dist * L.VOO_ALTURA
		local inicio = ctx.agora()
		local cam = workspace.CurrentCamera
		local camAntes = cam and cam.CameraType
		if minha and cam then pcall(function() cam.CameraType = Enum.CameraType.Scriptable end) end
		local con
		con = RunService.RenderStepped:Connect(function()
			local u = math.clamp((ctx.agora() - inicio) / dur, 0, 1)
			local pos = Medidor.arco(c.de, c.ate, h, u)
			local giro = (ctx.agora() - inicio) * Config.FX.CHAVE_GIRO -- ROUBE-BONITO-FX: gira no ar e brilha
			m:PivotTo(CFrame.new(pos) * CFrame.Angles(giro, giro * 0.35, math.sin(giro) * 0.4))
			if minha and cam then
				local atras = Vector3.new(0, 7, -16)
				cam.CFrame = CFrame.lookAt(pos + atras, pos + Vector3.new(0, 0, 6))
			end
			if u >= 1 then
				con:Disconnect()
				pousar(c, cor)
				if minha then marcarReserva(c) end
				task.delay(0.35, function() m:Destroy() end)
				if minha and cam then
					task.delay(L.CAMERA_SEGURA, function()
						pcall(function()
							cam.CameraType = (camAntes == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or (camAntes or Enum.CameraType.Custom)
							local hum = eu.Character and eu.Character:FindFirstChildOfClass("Humanoid")
							if hum then cam.CameraSubject = hum end
						end)
					end)
				end
			end
		end)
		local _ = haste
	end
	ctx.on("Chave", Medidor.voar)
end

return Medidor
