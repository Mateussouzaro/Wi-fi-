-- Ameaças (G4a, plan-v2 §2; design/brief-v2.md §1.5-§1.6; Story: ROUBE-V2-G2): o laser vermelho do sniper (atributos
-- MiraEm/AlvoId do Model em workspace.Snipers) engrossa e pisca cada vez mais rápido até o tiro (Config.SNIPER.LASER);
-- clarão do tiro (TiroEm). Dono: "!" vermelho sobre a cabeça no susto e na perseguição, "?" quando desiste. Para o
-- jogador local: aviso "SNIPER MIRANDO!" com a barra da carga do laser, "O DONO ESTÁ ATRÁS DE VOCÊ!" com a distância,
-- "ATORDOADO!" com a contagem; no evento Pego, o empurrão (o cliente é dono da física do próprio personagem) e tremor.
-- v3 (Story: ROUBE-V3-VOO): sem dono NPC (Config.RECURSOS.donoNPC = false: nada de "!" nem aviso do dono); mira perdida
-- atrás da cobertura (PerdidaEm do sniper): o laser apaga em Config.SNIPER.PERDE s e a carga zera; selo "ESCONDIDO"
-- quando o atributo Escondido do jogador local está ligado e ele carrega um carro.
-- ROUBE-BONITO-FX (com UI/Efeitos, Config.FX): o laser muda de amarelo para vermelho com a carga e ganha um brilho
-- (Beam) em volta do núcleo; tiro com clarão na boca, traço e faíscas no acerto; tela pisca vermelho e treme se o tiro
-- me acerta; vinheta vermelha nas bordas enquanto miram em mim; a cobertura mais próxima brilha verde quando escondido.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local Ameacas = {}

--- Carga do laser (0..1) e se o feixe está aceso neste instante (pisca mais rápido perto do tiro).
function Ameacas.laser(miraEm: number, agora: number, dur: number)
	local k = math.clamp((agora - miraEm) / dur, 0, 1)
	local freq = 3 + 15 * k
	local aceso = k > 0.85 or math.sin((agora - miraEm) * freq * math.pi * 2) > -0.3
	return k, aceso
end

--- Transparência do laser que perdeu a mira (0,35 -> 1 em `dur` s) e se ainda aparece.
function Ameacas.sumir(perdidaEm: number, agora: number, dur: number)
	local k = math.clamp((agora - perdidaEm) / dur, 0, 1)
	return 0.35 + 0.65 * k, k < 1
end

function Ameacas.criar(ctx)
	local Tema, Config = ctx.Tema, ctx.Config
	local C, S = Tema.COR, Config.SNIPER
	local eu = ctx.jogador
	local tela = ctx.tela("RoubeAmeacas", 7)
	local raiz = ctx.raiz(tela)
	Ameacas.tela = tela

	-- moldura vermelha (perigo) e o aviso acima da caixa de carga
	local borda = Tema.novo("Frame", { Name = "Perigo", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, tela)
	Tema.borda(borda, C.vermelho, 10, nil, 0.2)
	local aviso = Tema.novo("Frame", { Name = "Aviso", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 15, 1, -84),
		Size = UDim2.fromOffset(270, 40), BackgroundColor3 = C.vermelho, BorderSizePixel = 0, Visible = false }, raiz)
	Tema.canto(aviso, 10)
	Tema.borda(aviso, C.escuro, 2.5)
	local lAviso = Tema.rotulo(aviso, { nome = "Texto", texto = "", tam = 15, peso = "pesado", italico = true, contorno = 2,
		size = UDim2.new(1, -12, 0, 26), pos = UDim2.fromOffset(6, 2) })
	local _, setCarga = Tema.barra(aviso, { nome = "Carga", size = UDim2.new(1, -20, 0, 7), pos = UDim2.fromOffset(10, 29), cor = C.ouro })
	Ameacas.aviso, Ameacas.borda = aviso, borda
	-- selo ESCONDIDO (v3): acima do aviso, verde, com o olho fechado
	local selo = Tema.novo("Frame", { Name = "Escondido", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 15, 1, -130),
		Size = UDim2.fromOffset(196, 42), BackgroundColor3 = C.verde, BorderSizePixel = 0, Visible = false }, raiz)
	Tema.canto(selo, 12)
	Tema.borda(selo, C.escuro, 2.5)
	Tema.rotulo(selo, { nome = "Texto", texto = "🙈 " .. ctx.t("escondido"), tam = 17, peso = "pesado", italico = true, contorno = 2,
		size = UDim2.new(1, -12, 0, 24), pos = UDim2.fromOffset(6, 1) })
	Tema.rotulo(selo, { nome = "Sub", texto = ctx.t("escondido_sub"), tam = 11, peso = "pesado", italico = true, contorno = 1.5,
		size = UDim2.new(1, -12, 0, 14), pos = UDim2.fromOffset(6, 25) })
	Ameacas.escondido = selo
	local comDono = not (Config.RECURSOS and Config.RECURSOS.donoNPC == false)

	-- ------------------------------------------------------------- mundo: laser e tiro
	local lasers = {} -- [sniper Model] = { feixe, ponto }
	local function parte(nome, cor, forma)
		local p = Instance.new("Part")
		p.Name = nome
		p.Material = Enum.Material.Neon
		p.Color = cor
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if forma then p.Shape = forma end
		p.Parent = workspace
		return p
	end
	local VERMELHO = Color3.fromRGB(255, 30, 40)
	local function apagar(s)
		local l = lasers[s]
		if l then l.feixe:Destroy() l.ponto:Destroy() lasers[s] = nil end
	end
	local function efeitos() return ctx.modulos.Efeitos end
	--- Brilho do laser: Beam largo e suave preso às pontas do núcleo (some com ele).
	local function brilhoLaser(l)
		if l.brilho or not efeitos() then return l.brilho end
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "Ponta0", "Ponta1"
		a0.Parent, a1.Parent = l.feixe, l.feixe
		local b = Instance.new("Beam")
		b.Name = "Brilho"
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.LightEmission = 1
		b.Segments = 1
		b.Parent = l.feixe
		l.brilho, l.a0, l.a1 = b, a0, a1
		return b
	end
	local function desenharBrilho(l, k, comprimento, aceso)
		local b = brilhoLaser(l)
		if not b then return end
		l.a0.Position, l.a1.Position = Vector3.new(0, 0, -comprimento / 2), Vector3.new(0, 0, comprimento / 2)
		local cor = efeitos().corLaser(k)
		local w = Config.FX.LASER_BRILHO * (0.3 + 0.7 * k)
		b.Width0, b.Width1 = w, w
		b.Color = ColorSequence.new(cor)
		b.Transparency = NumberSequence.new(aceso and (0.75 - 0.35 * k) or 0.95)
		l.feixe.Color, l.ponto.Color = cor, cor
	end
	local function hrpDe(uid)
		local p = Players:GetPlayerByUserId(uid)
		local ch = p and p.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	local function cano(s)
		local rifle = s:FindFirstChild("Rifle")
		local a = rifle and rifle:FindFirstChild("Cano")
		return (a and a.WorldPosition) or s:GetPivot().Position + Vector3.new(0, 3, 0)
	end
	local function tiro(s)
		local de = cano(s)
		local alvo = hrpDe(s:GetAttribute("AlvoId") or 0)
		local clarao = parte("Tiro", Color3.fromRGB(255, 240, 160), Enum.PartType.Ball)
		clarao.Size = Vector3.new(2, 2, 2)
		clarao.CFrame = CFrame.new(de)
		Tema.animar(clarao, 0.2, { Size = Vector3.new(6, 6, 6), Transparency = 1 })
		task.delay(0.25, function() clarao:Destroy() end)
		ctx.som("erro")
		local FX = efeitos()
		if FX then
			FX.bola(de, Color3.fromRGB(255, 200, 80), 8, 0.18) -- clarão da boca
			local ate = alvo and alvo.Position
			if ate then
				FX.traco(de, ate, Color3.fromRGB(255, 240, 180), 0.4)
				if s:GetAttribute("Acertou") then
					FX.estouro(ate, { nome = "Acerto", cor = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 80, 30)),
						n = Config.FX.FAISCAS, vel = { 14, 26 }, vida = { 0.25, 0.5 }, tam = 0.5, gravidade = -40 })
					if (s:GetAttribute("AlvoId") or 0) == eu.UserId then
						FX.flash(C.vermelho, Config.FX.FLASH_ACERTO, 0.4)
						FX.tremer(0.9, 0.3)
					end
				end
			end
		end
	end

	Ameacas.tiro = tiro
	local function passoSnipers(agora)
		local pasta = workspace:FindFirstChild("Snipers")
		if not pasta then return false end
		local mirandoEm = false
		for _, s in ipairs(pasta:GetChildren()) do
			local mira, alvoId = s:GetAttribute("MiraEm") or 0, s:GetAttribute("AlvoId") or 0
			local perdida = s:GetAttribute("PerdidaEm") or 0
			local hrp = (mira > 0 or perdida > 0) and alvoId ~= 0 and hrpDe(alvoId)
			local tSumir, aparece = 0, true
			if perdida > 0 then tSumir, aparece = Ameacas.sumir(perdida, agora, S.PERDE) end
			if hrp and perdida > 0 and not aparece then hrp = nil end
			if hrp and perdida > 0 then -- mira perdida: o feixe fino apaga e a carga zera
				local l = lasers[s]
				if l then
					local de, ate = cano(s), hrp.Position
					l.feixe.Size = Vector3.new(0.08, 0.08, (ate - de).Magnitude)
					l.feixe.CFrame = CFrame.lookAt((de + ate) / 2, ate)
					l.feixe.Transparency = tSumir
					l.ponto.Transparency = tSumir
				end
				local luz = s:FindFirstChild("Luz", true)
				if luz then luz.Brightness = 0 end
				if alvoId == eu.UserId then setCarga(0) end
			elseif hrp then
				local l = lasers[s]
				if not l then
					l = { feixe = parte("Laser", VERMELHO), ponto = parte("Mira", VERMELHO, Enum.PartType.Ball) }
					lasers[s] = l
				end
				local k, aceso = Ameacas.laser(mira, agora, S.LASER)
				local de, ate = cano(s), hrp.Position
				local w = 0.08 + 0.3 * k
				l.feixe.Size = Vector3.new(w, w, (ate - de).Magnitude)
				l.feixe.CFrame = CFrame.lookAt((de + ate) / 2, ate)
				l.feixe.Transparency = aceso and (0.35 - 0.3 * k) or 0.85
				l.ponto.Size = Vector3.new(0.6 + k, 0.6 + k, 0.6 + k)
				l.ponto.CFrame = CFrame.new(ate)
				l.ponto.Transparency = aceso and 0.1 or 0.6
				desenharBrilho(l, k, (ate - de).Magnitude, aceso)
				local luz = s:FindFirstChild("Luz", true)
				if luz then luz.Brightness = 3 * k end
				if alvoId == eu.UserId then
					mirandoEm = true
					setCarga(k)
					Ameacas.cargaMinha = k
				end
			else
				apagar(s)
			end
		end
		return mirandoEm
	end

	-- donos: "!" / "?"
	local marcas = {} -- [dono Model] = BillboardGui
	local function marca(d, texto, cor)
		local bb = marcas[d]
		local cabeca = d:FindFirstChild("Head")
		if not cabeca then return end
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = "Alerta"
			bb.Size = UDim2.fromOffset(56, 56)
			bb.StudsOffset = Vector3.new(0, 3, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = cabeca
			bb.Parent = cabeca
			local t = Instance.new("TextLabel")
			t.Name = "Texto"
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.TextScaled = true
			t.Font = Enum.Font.GothamBlack
			t.TextStrokeTransparency = 0
			t.Parent = bb
			marcas[d] = bb
		end
		bb.Texto.Text = texto
		bb.Texto.TextColor3 = cor
	end
	local function tirarMarca(d) if marcas[d] then marcas[d]:Destroy() marcas[d] = nil end end
	local function estadoDono(d)
		local e = d:GetAttribute("Estado")
		if e == "susto" or e == "persegue" then
			marca(d, "!", VERMELHO)
			if e == "susto" and marcas[d] then
				marcas[d].Size = UDim2.fromOffset(20, 20)
				Tema.animar(marcas[d], 0.18, { Size = UDim2.fromOffset(64, 64) })
			end
		elseif e == "volta" then
			marca(d, "?", Color3.fromRGB(200, 200, 210))
			task.delay(1.5, function() if d:GetAttribute("Estado") == "volta" then tirarMarca(d) end end)
		else
			tirarMarca(d)
		end
	end
	Ameacas.estadoDono = estadoDono
	local ligados = setmetatable({}, { __mode = "k" })
	local function ligarDono(d)
		if ligados[d] then return end
		ligados[d] = true
		d:GetAttributeChangedSignal("Estado"):Connect(function() estadoDono(d) end)
	end
	local function ligarPasta(nome, fn)
		local function liga(f)
			for _, c in ipairs(f:GetChildren()) do fn(c) end
			f.ChildAdded:Connect(fn)
		end
		local f = workspace:FindFirstChild(nome)
		if f then liga(f) end
		workspace.ChildAdded:Connect(function(c) if c.Name == nome then liga(c) end end)
	end
	if comDono then ligarPasta("Donos", ligarDono) end
	ligarPasta("Snipers", function(s)
		s:GetAttributeChangedSignal("TiroEm"):Connect(function() tiro(s) end)
	end)

	local function donoAtras()
		if not comDono then return nil end
		local pasta = workspace:FindFirstChild("Donos")
		if not pasta then return nil end
		local ch = eu.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		for d in pairs(marcas) do
			if d.Parent == pasta and d:GetAttribute("Estado") == "persegue" and d:GetAttribute("AlvoId") == eu.UserId and hrp and d.PrimaryPart then
				return (d.PrimaryPart.Position - hrp.Position).Magnitude
			end
		end
		return nil
	end

	-- ------------------------------------------------------------- avisos do jogador local
	-- cobertura com brilho verde (escondido)
	local brilhoCob = nil
	local function cobertura(sim)
		local FX = efeitos()
		if not FX then return end
		local ch = eu.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local melhor, dm = nil, Config.FX.COBERTURA_RAIO
		if sim and hrp then
			local ok, lista = pcall(function() return CollectionService:GetTagged(S.COBERTURA_TAG or "Cobertura") end)
			for _, p in ipairs(ok and lista or {}) do
				if p:IsA("BasePart") then
					local d = (p.Position - hrp.Position).Magnitude
					if d < dm then melhor, dm = p, d end
				end
			end
		end
		if not melhor then
			if brilhoCob then brilhoCob:Destroy() brilhoCob = nil end
			return
		end
		if not brilhoCob or brilhoCob.Adornee ~= melhor then
			if brilhoCob then brilhoCob:Destroy() end
			brilhoCob = Instance.new("Highlight")
			brilhoCob.Name = "CoberturaBrilho"
			brilhoCob.FillColor = C.verde
			brilhoCob.OutlineColor = Color3.fromRGB(170, 255, 170)
			brilhoCob.DepthMode = Enum.HighlightDepthMode.Occluded
			brilhoCob.Adornee = melhor
			brilhoCob.Parent = melhor
		end
		brilhoCob.FillTransparency = 0.72 + 0.12 * math.sin(os.clock() * 4)
	end
	Ameacas.cobertura = function() return brilhoCob end

	local function atualizarAviso()
		local agora = ctx.agora()
		Ameacas.cargaMinha = 0
		local sniper = passoSnipers(agora)
		local atordoadoAte = eu:GetAttribute("AtordoadoAte") or 0
		local dd = donoAtras()
		local texto, mostrarCarga = nil, false
		if atordoadoAte > agora then
			texto = ctx.t("atordoado") .. string.format(" %.1f", atordoadoAte - agora)
		elseif sniper then
			texto, mostrarCarga = ctx.t("amea_sniper"), true
		elseif dd then
			texto = ctx.t("amea_dono") .. " " .. ctx.t("carga_dist", math.floor(dd + 0.5))
		end
		aviso.Visible = texto ~= nil and not ctx.menuAberto
		borda.Visible = sniper or (dd ~= nil and dd < 12)
		if texto then lAviso.Text = texto end
		aviso.Carga.Visible = mostrarCarga
		local carregando = (eu:GetAttribute("Carregando") or "") ~= ""
		selo.Visible = carregando and eu:GetAttribute("Escondido") == true and not sniper and not ctx.menuAberto
		local FX = efeitos()
		if FX then
			FX.vinheta(sniper and (0.35 + 0.65 * Ameacas.cargaMinha) or 0)
			cobertura(selo.Visible)
		end
	end
	Ameacas.atualizar = atualizarAviso
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(atualizarAviso)
		if not ok and not Ameacas.erro then Ameacas.erro = err warn("[Ameacas] " .. tostring(err)) end
	end)

	-- ------------------------------------------------------------- Pego: empurrão e tremor
	ctx.on("Pego", function(p)
		if type(p) ~= "table" then return end
		ctx.notificar(ctx.t(p.por == "sniper" and "pego_sniper" or "pego_dono"), "erro")
		ctx.som("erro")
		local ch = eu.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hrp and typeof(p.empurrao) == "Vector3" then pcall(function() hrp.AssemblyLinearVelocity = p.empurrao end) end
		if hum then
			local inicio = os.clock()
			local con
			con = RunService.RenderStepped:Connect(function()
				local t = os.clock() - inicio
				if t > 0.45 then con:Disconnect() hum.CameraOffset = Vector3.new() return end
				local a = 0.6 * (1 - t / 0.45)
				hum.CameraOffset = Vector3.new(math.sin(t * 70) * a, math.cos(t * 55) * a, 0)
			end)
		end
	end)
end

return Ameacas
