-- Efeitos (Story: ROUBE-BONITO-FX): a biblioteca de "juice" do cliente. Só visual, só no cliente (fica em
-- StarterPlayerScripts; no servidor Efeitos.ativo() é false e nada é criado). Ajustes em Config.FX.
--   - Cada peça/emissor de efeito passa por Efeitos.registrar(obj, vida): teto Config.FX.MAX_ATIVOS (celular), some
--     sozinho (Debris + limpeza no passo, o que vier primeiro).
--   - Quantidade de partículas × Config.FX.QUALIDADE[nível gráfico do jogador] (Shared/Graficos).
--   - Tela: clarão, vinheta vermelha nas bordas, estouro "PERFEITO!" (raios), tremor e chute de campo de visão.
-- Contas puras (testes: tests/test_fx_regras.lua): corLaser, fovVoo, queda, balanco, tremor, corResultado, n.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Graficos = require(RS:WaitForChild("Shared"):WaitForChild("Graficos"))

local Efeitos = {}
local F = Config.FX

local ctxRef = nil
local vivos = {} -- { { o = Instance, ate = number } }
local pasta = nil
local OURO = Color3.fromRGB(255, 205, 50)

-- ===================================================================================================== contas puras
local function suave(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Efeitos.suave = suave

--- Cor do laser na carga k (0..1): amarelo (LASER_DE) -> vermelho (LASER_ATE).
function Efeitos.corLaser(k: number): Color3
	return F.LASER_DE:Lerp(F.LASER_ATE, math.clamp(k, 0, 1))
end

--- Campo de visão no voo em u (0..1): sobe até `alvo` até VOO_FOV_SOBE, segura, volta a `base` depois de VOO_FOV_DESCE.
function Efeitos.fovVoo(base: number, alvo: number, u: number?): number
	if not u or u <= 0 or u >= 1 then return base end
	local e = 1
	if u < F.VOO_FOV_SOBE then e = suave(u / F.VOO_FOV_SOBE)
	elseif u > F.VOO_FOV_DESCE then e = 1 - suave((u - F.VOO_FOV_DESCE) / (1 - F.VOO_FOV_DESCE)) end
	return base + (alvo - base) * e
end

--- Altura (fração de QUEDA_ALT) do carro caindo na vaga em u (0..1): cai até 0,55, quica 2 vezes, 0 no fim.
function Efeitos.queda(u: number): number
	if u <= 0 then return 1 end
	if u >= 1 then return 0 end
	if u < 0.55 then local x = u / 0.55 return 1 - x * x end
	if u < 0.8 then local x = (u - 0.55) / 0.25 return 0.2 * 4 * x * (1 - x) end
	if u < 0.95 then local x = (u - 0.8) / 0.15 return 0.06 * 4 * x * (1 - x) end
	return 0
end

--- Balanço do carro carregado no tempo t com velocidade vel (studs/s): -> sobe (studs), inclina (rad).
--- Parado balança pouco (25%); correndo, o balanço todo.
function Efeitos.balanco(t: number, vel: number)
	local f = math.clamp((vel or 0) / 16, 0.25, 1)
	local s = math.sin(t * F.BALANCO_FREQ)
	return math.abs(s) * F.BALANCO_AMP * f, math.sin(t * F.BALANCO_FREQ * 0.5) * F.BALANCO_INCLINA * f
end

--- Deslocamento da câmera do tremor no tempo t (s desde o início): forte no começo, zero em `dur`.
function Efeitos.tremor(t: number, forca: number, dur: number): Vector3
	if t < 0 or t >= dur then return Vector3.new() end
	local a = forca * (1 - t / dur)
	return Vector3.new(math.sin(t * 70) * a, math.cos(t * 55) * a, 0)
end

--- Cor do resultado do arremesso: ouro se PERFEITO, senão a cor da raridade r.
function Efeitos.corResultado(r: number, perfeita: boolean?): Color3
	if perfeita then return OURO end
	local rar = Config.RARIDADES[r] or Config.RARIDADES[1]
	return rar.cor2 or rar.cor
end

--- Multiplicador de partículas do nível gráfico ("alto" | "medio" | "baixo").
function Efeitos.mult(nivel: string?): number
	return F.QUALIDADE[Graficos.nivel(nivel)] or 1
end

--- Quantidade de partículas para `base` no nível do jogador local (mínimo 1).
function Efeitos.n(base: number): number
	local eu = ctxRef and ctxRef.jogador
	local nivel = eu and eu.GetAttribute and eu:GetAttribute("Graficos")
	return math.max(1, math.floor(base * Efeitos.mult(nivel) + 0.5))
end

-- ===================================================================================================== ciclo de vida
--- Só no cliente (no servidor nada de efeito é criado).
function Efeitos.ativo(): boolean
	local ok, c = pcall(function() return RunService:IsClient() end)
	return (not ok) or c == true
end

function Efeitos.agora(): number
	return ctxRef and ctxRef.agora() or os.clock()
end

local function podar()
	local agora = Efeitos.agora()
	for i = #vivos, 1, -1 do
		local v = vivos[i]
		if v.ate <= agora or not v.o.Parent then
			pcall(function() v.o:Destroy() end)
			table.remove(vivos, i)
		end
	end
end
Efeitos.passo = podar

--- Efeitos vivos agora (depois da limpeza).
function Efeitos.vivos(): number
	podar()
	return #vivos
end

--- Registra `o` para sumir em `vida` s. Acima do teto (ou no servidor) destrói na hora e devolve nil.
function Efeitos.registrar(o: Instance, vida: number)
	if not Efeitos.ativo() then o:Destroy() return nil end
	podar()
	if #vivos >= F.MAX_ATIVOS then o:Destroy() return nil end
	table.insert(vivos, { o = o, ate = Efeitos.agora() + vida })
	pcall(function() Debris:AddItem(o, vida + 0.25) end)
	return o
end

--- Pasta dos efeitos no mundo (workspace.EfeitosFX; os raios do servidor a ignoram pelo CanQuery = false).
function Efeitos.pasta(): Folder
	if pasta and pasta.Parent then return pasta end
	pasta = Instance.new("Folder")
	pasta.Name = "EfeitosFX"
	pasta.Parent = workspace
	return pasta
end

--- A posição está perto da câmera (efeito de outro jogador vale a pena)?
function Efeitos.perto(pos: Vector3): boolean
	local cam = workspace.CurrentCamera
	return not cam or (cam.CFrame.Position - pos).Magnitude <= F.DISTANCIA
end

local function animar(o, dur, props)
	if ctxRef and ctxRef.Tema then return ctxRef.Tema.animar(o, dur, props) end
	for k, v in pairs(props) do o[k] = v end
	return nil
end

-- ===================================================================================================== mundo
--- Peça de efeito: neon, ancorada, sem colisão/toque/raio/sombra. Ainda sem pai.
function Efeitos.peca(nome: string, tam: Vector3, cor: Color3, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if forma then p.Shape = forma end
	return p
end

--- Anel de impacto no chão em `pos` que abre até `raio` e some em `dur` s.
function Efeitos.anel(pos: Vector3, cor: Color3, raio: number?, dur: number?)
	raio, dur = raio or F.ANEL_RAIO, dur or F.ANEL_T
	local p = Efeitos.peca("Anel", Vector3.new(0.3, 2, 2), cor, Enum.PartType.Cylinder)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Transparency = 0.15
	if not Efeitos.registrar(p, dur) then return nil end
	p.Parent = Efeitos.pasta()
	animar(p, dur, { Size = Vector3.new(0.15, raio * 2, raio * 2), Transparency = 1 })
	return p
end

--- Bola de luz que cresce até `tam` e some.
function Efeitos.bola(pos: Vector3, cor: Color3, tam: number, dur: number)
	local p = Efeitos.peca("Bola", Vector3.new(1, 1, 1), cor, Enum.PartType.Ball)
	p.CFrame = CFrame.new(pos)
	p.Transparency = 0.25
	if not Efeitos.registrar(p, dur) then return nil end
	p.Parent = Efeitos.pasta()
	animar(p, dur, { Size = Vector3.new(tam, tam, tam), Transparency = 1 })
	return p
end

--- Nuvenzinha (fumaça branca/poeira) que incha e some.
function Efeitos.nuvem(pos: Vector3, tam: number?, dur: number?, cor: Color3?)
	tam, dur = tam or F.NUVEM_TAM, dur or F.NUVEM_T
	local p = Efeitos.peca("Nuvem", Vector3.new(tam * 0.5, tam * 0.5, tam * 0.5), cor or Color3.new(1, 1, 1), Enum.PartType.Ball)
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = CFrame.new(pos)
	p.Transparency = 0.3
	if not Efeitos.registrar(p, dur) then return nil end
	p.Parent = Efeitos.pasta()
	animar(p, dur, { Size = Vector3.new(tam, tam, tam), Transparency = 1, CFrame = CFrame.new(pos + Vector3.new(0, tam * 0.4, 0)) })
	return p
end

--- Estouro de partículas em `pos`. o = { cor (Color3|ColorSequence), n, vel = {min,max}, vida = {min,max}, tam,
--- gravidade, espalha (graus), nome, luz (LightEmission) }.
function Efeitos.estouro(pos: Vector3, o)
	o = o or {}
	local vida = o.vida or { 0.5, 0.9 }
	local p = Efeitos.peca(o.nome or "Estouro", Vector3.new(1, 1, 1), Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CFrame = CFrame.new(pos)
	if not Efeitos.registrar(p, vida[2] + 0.3) then return nil end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Particulas"
	e.Color = typeof(o.cor) == "ColorSequence" and o.cor or ColorSequence.new(o.cor or Color3.new(1, 1, 1))
	e.LightEmission = o.luz or 0.8
	e.Size = NumberSequence.new(o.tam or 0.6, 0)
	e.Speed = NumberRange.new((o.vel or { 12, 22 })[1], (o.vel or { 12, 22 })[2])
	e.Lifetime = NumberRange.new(vida[1], vida[2])
	e.SpreadAngle = Vector2.new(o.espalha or 180, o.espalha or 180)
	e.Acceleration = Vector3.new(0, o.gravidade or 0, 0)
	e.RotSpeed = NumberRange.new(-260, 260)
	e.Drag = o.arrasto or 1
	e.Rate = 0
	e.Enabled = false
	e.Parent = p
	p.Parent = Efeitos.pasta()
	pcall(function() e:Emit(Efeitos.n(o.n or 20)) end)
	return p
end

--- Moedas douradas pulando para cima e caindo.
function Efeitos.moedas(pos: Vector3, n: number?)
	return Efeitos.estouro(pos, { nome = "Moedas", cor = ColorSequence.new(OURO, Color3.fromRGB(255, 240, 140)), n = n or F.MOEDAS,
		vel = { 22, 34 }, vida = { 0.9, 1.4 }, tam = 0.8, gravidade = -55, espalha = 40, luz = 0.35 })
end

--- Confete colorido.
function Efeitos.confete(pos: Vector3, n: number?)
	local cs = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 90)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 220, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 255, 110)) })
	return Efeitos.estouro(pos, { nome = "Confete", cor = cs, n = n or F.CONFETE, vel = { 18, 30 }, vida = { 1.2, 1.8 }, tam = 0.4,
		gravidade = -30, espalha = 45, luz = 0.2, arrasto = 1.5 })
end

--- Traço reto de `de` a `ate` (tiro), some em `dur` s.
function Efeitos.traco(de: Vector3, ate: Vector3, cor: Color3, largura: number?, dur: number?)
	dur = dur or F.TRACO_T
	local w = largura or 0.35
	local p = Efeitos.peca("Traco", Vector3.new(w, w, math.max(0.1, (ate - de).Magnitude)), cor)
	p.CFrame = CFrame.lookAt((de + ate) / 2, ate)
	if not Efeitos.registrar(p, dur) then return nil end
	p.Parent = Efeitos.pasta()
	animar(p, dur, { Transparency = 1, Size = Vector3.new(w * 0.2, w * 0.2, p.Size.Z) })
	return p
end

--- Peça que segue uma função de tempo enquanto vive: fn(u 0..1) -> CFrame. Uma conexão, desliga no fim.
local function seguir(p: BasePart, dur: number, fn)
	local inicio = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - inicio) / dur
		if u >= 1 or not p.Parent then con:Disconnect() return end
		p.CFrame = fn(u)
	end)
end

--- Feixes de luz girando para cima (Lendário ou mais) em volta de `cf`.
function Efeitos.feixesLuz(cf: CFrame, cor: Color3, dur: number)
	local criados = {}
	for i = 1, F.FEIXES do
		local p = Efeitos.peca("FeixeLuz", Vector3.new(F.FEIXE_ALT, 1.6, 1.6), cor, Enum.PartType.Cylinder)
		p.Transparency = 0.4
		if not Efeitos.registrar(p, dur) then break end
		local a0 = (i / F.FEIXES) * math.pi * 2
		local function pose(u)
			local a = a0 + u * F.FEIXE_GIRO * dur
			return cf * CFrame.Angles(0, a, 0) * CFrame.Angles(0.22, 0, 0) * CFrame.new(0, F.FEIXE_ALT / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		end
		p.CFrame = pose(0)
		p.Parent = Efeitos.pasta()
		seguir(p, dur, pose)
		animar(p, dur, { Transparency = 1 })
		table.insert(criados, p)
	end
	return criados
end

--- Vórtice: bolinhas em espiral que sobem e fecham no centro `pos`, depois um clarão.
function Efeitos.vortice(pos: Vector3, cor: Color3, dur: number?)
	dur = dur or F.VORTICE_T
	local criados = {}
	for i = 1, F.VORTICE_PECAS do
		local p = Efeitos.peca("Vortice", Vector3.new(0.8, 0.8, 0.8), cor, Enum.PartType.Ball)
		if not Efeitos.registrar(p, dur) then break end
		local a0 = (i / F.VORTICE_PECAS) * math.pi * 2
		local function pose(u)
			local r = 7 * (1 - u)
			local a = a0 + u * 9
			return CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.5 + u * 5 + math.sin(i) * 0.6, math.sin(a) * r))
		end
		p.CFrame = pose(0)
		p.Parent = Efeitos.pasta()
		seguir(p, dur, pose)
		table.insert(criados, p)
	end
	task.delay(dur, function() Efeitos.bola(pos + Vector3.new(0, 5, 0), cor, 12, 0.45) end)
	return criados
end

--- Texto 3D (BillboardGui) que aparece com "pop", sobe um pouco e some. `alvo` = Vector3 ou BasePart.
function Efeitos.texto3D(alvo, texto: string, cor: Color3, dur: number?, tam: number?)
	dur = dur or F.POPUP_T
	local ancora
	if typeof(alvo) == "Vector3" then
		ancora = Efeitos.peca("Texto3D", Vector3.new(0.2, 0.2, 0.2), cor)
		ancora.Transparency = 1
		ancora.CFrame = CFrame.new(alvo)
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Texto3D"
	bb.Size = UDim2.fromOffset(tam or 220, 54)
	bb.StudsOffset = Vector3.new(0, ancora and 0 or 3, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = F.DISTANCIA
	local dono = ancora or bb
	if not Efeitos.registrar(dono, dur) then if ancora then bb:Destroy() end return nil end
	local l = Instance.new("TextLabel")
	l.Name = "Rotulo"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.TextColor3 = cor
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.fromRGB(20, 20, 35)
	l.Text = texto
	l.Parent = bb
	local esc = Instance.new("UIScale")
	esc.Scale = 0.3
	esc.Parent = l
	if ancora then
		bb.Adornee = ancora
		bb.Parent = ancora
		ancora.Parent = Efeitos.pasta()
	else
		bb.Adornee = alvo
		bb.Parent = alvo
	end
	animar(esc, 0.16, { Scale = 1.25 })
	task.delay(0.16, function() if esc.Parent then animar(esc, 0.12, { Scale = 1 }) end end)
	animar(bb, dur, { StudsOffset = bb.StudsOffset + Vector3.new(0, 2.5, 0) })
	task.delay(dur * 0.7, function() if l.Parent then animar(l, dur * 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 }) end end)
	return bb
end

--- Brilho (Highlight) em volta de um modelo/personagem por `dur` s.
function Efeitos.brilho(alvo: Instance, cor: Color3, dur: number)
	local h = Instance.new("Highlight")
	h.Name = "BrilhoFX"
	h.FillColor = cor
	h.OutlineColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.35
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = alvo
	if not Efeitos.registrar(h, dur) then return nil end
	h.Parent = alvo
	animar(h, dur, { FillTransparency = 1, OutlineTransparency = 1 })
	return h
end

-- ===================================================================================================== câmera
local tremorInicio, tremorForca, tremorDur = nil, 0, 0
--- Tremor curto da câmera do jogador local (Humanoid.CameraOffset).
function Efeitos.tremer(forca: number?, dur: number?)
	tremorInicio, tremorForca, tremorDur = os.clock(), forca or F.TREMOR, dur or F.TREMOR_T
end

local fovBase = nil
--- Chute do campo de visão: +delta na hora e volta em `dur` s (ignorado durante o voo, que tem rampa própria).
function Efeitos.fovKick(delta: number?, dur: number?)
	local cam = workspace.CurrentCamera
	local eu = ctxRef and ctxRef.jogador
	if not cam or (eu and eu:GetAttribute("Voando") == true) then return end
	fovBase = fovBase or cam.FieldOfView or 70
	cam.FieldOfView = fovBase + (delta or F.PERFEITO_FOV)
	local tw = animar(cam, dur or F.PERFEITO_FOV_T, { FieldOfView = fovBase })
	local base = fovBase
	task.delay((dur or F.PERFEITO_FOV_T) + 0.05, function() if fovBase == base then fovBase = nil end end)
	return tw
end

-- ===================================================================================================== tela
function Efeitos.criar(ctx)
	ctxRef = ctx
	vivos = {}
	local Tema = ctx.Tema
	local tela = ctx.tela("RoubeEfeitos", 8)
	Efeitos.tela = tela
	-- clarão de tela inteira
	local flash = Tema.novo("Frame", { Name = "Flash", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Visible = false }, tela)
	-- vinheta vermelha: 4 camadas por borda, cada uma mais funda e bem transparente (somadas = degradê para dentro;
	-- sem depender de UIGradient de transparência)
	local vinheta = Tema.novo("Frame", { Name = "Vinheta", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, tela)
	local bordas = {}
	local CAMADAS, LADO, TOPO = 4, 0.11, 0.13
	for i = 1, CAMADAS do
		local f = i / CAMADAS
		local lados = {
			{ "Esq" .. i, UDim2.fromScale(0, 0), UDim2.fromScale(LADO * f, 1) }, { "Dir" .. i, UDim2.fromScale(1 - LADO * f, 0), UDim2.fromScale(LADO * f, 1) },
			{ "Cima" .. i, UDim2.fromScale(0, 0), UDim2.fromScale(1, TOPO * f) }, { "Baixo" .. i, UDim2.fromScale(0, 1 - TOPO * f), UDim2.fromScale(1, TOPO * f) },
		}
		for _, l in ipairs(lados) do
			table.insert(bordas, Tema.novo("Frame", { Name = l[1], Position = l[2], Size = l[3], BackgroundColor3 = F.LASER_ATE, BorderSizePixel = 0,
				BackgroundTransparency = 1 }, vinheta))
		end
	end
	-- estouro PERFEITO! (raios dourados girando no centro)
	local estrela = Tema.novo("Frame", { Name = "Estrela", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, Visible = false }, tela)
	local raios = {}
	for i = 1, F.PERFEITO_RAIOS do
		local r = Tema.novo("Frame", { Name = "Raio" .. i, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(10, 60), BackgroundColor3 = (i % 2 == 0) and Color3.new(1, 1, 1) or OURO, BorderSizePixel = 0,
			Rotation = (i - 1) * 360 / F.PERFEITO_RAIOS, BackgroundTransparency = 0.1 }, estrela)
		Tema.canto(r, 5)
		table.insert(raios, r)
	end
	Efeitos.flashFrame, Efeitos.vinhetaFrame, Efeitos.estrela = flash, vinheta, estrela

	local seqFlash = 0
	--- Clarão de tela inteira na cor `cor`, de `transp` a 1 em `dur` s.
	function Efeitos.flash(cor: Color3, transp: number?, dur: number?)
		seqFlash += 1
		local minha = seqFlash
		flash.BackgroundColor3, flash.BackgroundTransparency, flash.Visible = cor, transp or 0.4, true
		animar(flash, dur or 0.35, { BackgroundTransparency = 1 })
		task.delay((dur or 0.35) + 0.05, function() if seqFlash == minha then flash.Visible = false end end)
	end

	--- Vinheta vermelha com intensidade k (0 = some, 1 = máxima; Config.FX.VINHETA_MAX).
	function Efeitos.vinheta(k: number)
		k = math.clamp(k or 0, 0, 1)
		vinheta.Visible = k > 0.01 and not ctx.menuAberto
		-- cada camada: opacidade (1 - VINHETA_MAX) × k / CAMADAS; na borda as 4 se somam
		local t = 1 - (1 - F.VINHETA_MAX) * k / 2.2
		for _, b in ipairs(bordas) do b.BackgroundTransparency = t end
	end

	local seqPerf = 0
	--- Estouro "PERFEITO!": raios dourados, clarão de tela e chute de campo de visão.
	function Efeitos.perfeito()
		seqPerf += 1
		local minha = seqPerf
		estrela.Visible = true
		estrela.Rotation = 0
		for _, r in ipairs(raios) do
			r.Size = UDim2.fromOffset(10, 40)
			r.BackgroundTransparency = 0.05
			animar(r, F.PERFEITO_T, { Size = UDim2.fromOffset(4, 260), BackgroundTransparency = 1 })
		end
		animar(estrela, F.PERFEITO_T, { Rotation = 40 })
		Efeitos.flash(OURO, 1 - F.PERFEITO_PULSO, 0.3)
		Efeitos.fovKick(F.PERFEITO_FOV, F.PERFEITO_FOV_T)
		task.delay(F.PERFEITO_T + 0.05, function() if seqPerf == minha then estrela.Visible = false end end)
	end

	-- passo: limpeza e tremor
	RunService.Heartbeat:Connect(function() pcall(podar) end)
	RunService.RenderStepped:Connect(function()
		if not tremorInicio then return end
		local ch = ctx.jogador.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local t = os.clock() - tremorInicio
		if t >= tremorDur then tremorInicio = nil end
		if hum then pcall(function() hum.CameraOffset = Efeitos.tremor(t, tremorForca, tremorDur) end) end
	end)
end

return Efeitos
