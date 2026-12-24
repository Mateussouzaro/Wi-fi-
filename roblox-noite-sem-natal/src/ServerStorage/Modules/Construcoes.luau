-- NOITE SEM NATAL: o que o kit não tem, construído em Parts com intenção (Story: NOITE-FATIA): o ônibus quebrado do
-- saguão (pisca-alerta, capô aberto soltando fumaça), o portão de ferro da prefeitura com muro de pedra e cadeado de 3
-- fechaduras, a fachada da prefeitura e a igreja com a torre do relógio (fim do capítulo).
local C = {}
local RS = game:GetService("ReplicatedStorage")
local Mapa = require(RS.Shared.Mapa)
local Config = require(RS.Shared.Config)

local function P(pai, nome, tam, cf, cor, mat, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = pai
	return p
end
local function W(pai, nome, tam, cf, cor, mat)
	local p = Instance.new("WedgePart")
	p.Name, p.Anchored, p.Size, p.CFrame, p.Color, p.Material = nome, true, tam, cf, cor, mat or Enum.Material.SmoothPlastic
	p.Parent = pai
	return p
end
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local NEVE, PEDRA, PEDRA2, FERRO, MADEIRA = rgb(226, 234, 244), rgb(92, 96, 108), rgb(70, 74, 86), rgb(26, 26, 30), rgb(74, 50, 38)
local M = Enum.Material

local function texto(parte, face, txt, cor, fundo)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.6
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = fundo and 0 or 1
	t.BackgroundColor3 = fundo or rgb(0, 0, 0)
	t.Text = txt
	t.TextScaled = true
	t.Font = Enum.Font.Fantasy
	t.TextColor3 = cor
	t.Parent = g
	g.Parent = parte
	return g
end

function C.onibus(raiz)
	local o = Mapa.SAGUAO.onibus
	local m = Instance.new("Model")
	m.Name = "Onibus"
	m.Parent = raiz
	local base = CFrame.new(o[1], 0, o[2]) * CFrame.Angles(0, o[3], 0.03)
	local amarelo, preto = rgb(178, 142, 58), rgb(22, 22, 24)
	local corpo = P(m, "Carroceria", Vector3.new(8.6, 7.4, 32), base * CFrame.new(0, 5.2, 0), amarelo, M.Metal)
	P(m, "Teto", Vector3.new(8.8, 0.9, 32.2), base * CFrame.new(0, 9.3, 0), NEVE, M.Snow)
	P(m, "Saia", Vector3.new(8.7, 1.2, 32.1), base * CFrame.new(0, 2, 0), preto, M.Metal)
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Janelas", Vector3.new(0.2, 2.6, 26), base * CFrame.new(s * 4.35, 6.6, 1.5), rgb(18, 24, 34), M.Glass, { Transparency = 0.1, Reflectance = 0.25 })
		for _, z in ipairs({ -11, -8, 9, 12 }) do
			P(m, "Roda", Vector3.new(1.3, 3.4, 3.4), base * CFrame.new(s * 4, 1.7, z) * CFrame.Angles(0, 0, math.pi / 2), preto, M.Rubber, { Shape = Enum.PartType.Cylinder })
		end
	end
	P(m, "ParaBrisa", Vector3.new(7.6, 3.2, 0.2), base * CFrame.new(0, 6.6, -16.05), rgb(24, 30, 40), M.Glass, { Transparency = 0.15, Reflectance = 0.3 })
	P(m, "ParaChoque", Vector3.new(9, 1, 0.8), base * CFrame.new(0, 1.6, -16.2), preto, M.Metal)
	local capo = P(m, "CapoAberto", Vector3.new(7.4, 0.3, 4.2), base * CFrame.new(0, 6.4, -17.6) * CFrame.Angles(math.rad(55), 0, 0), amarelo, M.Metal)
	local motor = P(m, "Motor", Vector3.new(6, 2, 3), base * CFrame.new(0, 3.8, -17.4), rgb(40, 38, 36), M.DiamondPlate)
	local fumaca = Instance.new("ParticleEmitter")
	fumaca.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fumaca.Rate, fumaca.Lifetime, fumaca.Speed = 3, NumberRange.new(3, 5), NumberRange.new(2, 4)
	fumaca.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	fumaca.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	fumaca.Color = ColorSequence.new(rgb(90, 90, 96))
	fumaca.LightInfluence = 1
	fumaca.Acceleration = Vector3.new(1.5, 1, 0)
	fumaca.Parent = motor
	-- faróis (um queimado) e pisca-alerta laranja (o cliente faz piscar: atributo Pisca)
	local farol = P(m, "Farol", Vector3.new(1.2, 1, 0.3), base * CFrame.new(-3, 3.4, -16.25), rgb(255, 240, 200), M.Neon)
	local sl = Instance.new("SpotLight")
	sl.Face, sl.Range, sl.Angle, sl.Brightness, sl.Color = Enum.NormalId.Front, 40, 50, 2.5, rgb(255, 236, 200)
	sl.Parent = farol
	P(m, "FarolQuebrado", Vector3.new(1.2, 1, 0.3), base * CFrame.new(3, 3.4, -16.25), rgb(30, 30, 30), M.Glass)
	for _, pos in ipairs({ Vector3.new(-4.3, 8.4, -15.8), Vector3.new(4.3, 8.4, -15.8), Vector3.new(-4.3, 8.4, 15.8), Vector3.new(4.3, 8.4, 15.8) }) do
		local pa = P(m, "PiscaAlerta", Vector3.new(0.5, 0.5, 0.5), base * CFrame.new(pos), rgb(255, 140, 30), M.Neon)
		pa:SetAttribute("Pisca", "alerta")
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = rgb(255, 130, 40), 9, 1.2
		l.Parent = pa
	end
	local placa = P(m, "Letreiro", Vector3.new(0.1, 1.4, 14), base * CFrame.new(-4.42, 8.2, 2), rgb(30, 30, 34), M.SmoothPlastic)
	texto(placa, Enum.NormalId.Left, "TURISMO SERRA NEVADA", rgb(240, 230, 200))
	-- spawn ao lado da porta do ônibus
	local sp = Instance.new("SpawnLocation")
	sp.Name = "SpawnSaguao"
	sp.Anchored, sp.Neutral, sp.Duration, sp.Transparency, sp.CanCollide = true, true, 0, 1, false
	sp.Size = Vector3.new(8, 1, 8)
	local s = Mapa.SAGUAO.spawn
	sp.CFrame = CFrame.new(s[1], 0.4, s[2])
	local dec = sp:FindFirstChildOfClass("Decal")
	if dec then dec:Destroy() end
	sp.Parent = m
	-- fogueira de sinalização (luz quente no saguão)
	local brasa = P(m, "Sinalizador", Vector3.new(0.6, 0.6, 0.6), CFrame.new(-6, 0.9, 222), rgb(255, 60, 40), M.Neon)
	local lb = Instance.new("PointLight")
	lb.Color, lb.Range, lb.Brightness = rgb(255, 80, 60), 18, 1.6
	lb.Parent = brasa
	local fogo = Instance.new("ParticleEmitter")
	fogo.Texture = "rbxasset://textures/particles/fire_main.dds"
	fogo.Rate, fogo.Lifetime, fogo.Speed = 18, NumberRange.new(0.4, 0.8), NumberRange.new(2, 4)
	fogo.Size = NumberSequence.new(0.7, 0)
	fogo.Color = ColorSequence.new(rgb(255, 90, 50))
	fogo.LightEmission = 1
	fogo.Parent = brasa
	return { modelo = m, spawn = sp, corpo = corpo, capo = capo }
end

--- portão da prefeitura: muro de pedra de lado a lado, 2 folhas de ferro, cadeado com prompt -> { abrir(), cadeado, prompt }
function C.portao(raiz)
	local G = Mapa.PORTAO
	local m = Instance.new("Model")
	m.Name = "Portao"
	m.Parent = raiz
	local z = G.z
	local meia = G.largura / 2
	local X0, X1 = Config.MUNDO.X[1], Config.MUNDO.X[2]
	for _, s in ipairs({ -1, 1 }) do
		local x0, x1 = s * (meia + 2), s > 0 and X1 or X0
		local lx = math.abs(x1 - x0)
		local cx = (x0 + x1) / 2
		P(m, "Muro", Vector3.new(lx, 10, 3), CFrame.new(cx, 5, z), PEDRA, M.Cobblestone)
		P(m, "MuroNeve", Vector3.new(lx, 0.8, 3.6), CFrame.new(cx, 10.3, z), NEVE, M.Snow)
		P(m, "Pilar", Vector3.new(4, 15, 4), CFrame.new(s * (meia + 2), 7.5, z), PEDRA2, M.Slate)
		P(m, "PilarTopo", Vector3.new(5, 1, 5), CFrame.new(s * (meia + 2), 15.4, z), PEDRA, M.Slate)
		P(m, "PilarNeve", Vector3.new(4.6, 0.7, 4.6), CFrame.new(s * (meia + 2), 16.2, z), NEVE, M.Snow)
		local lamp = P(m, "Lampiao", Vector3.new(1, 1.4, 1), CFrame.new(s * (meia + 2), 13.2, z + 2.3), rgb(255, 170, 90), M.Neon)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = rgb(255, 170, 90), 18, 1.4
		l.Parent = lamp
	end
	local folhas = {}
	for _, s in ipairs({ -1, 1 }) do
		local f = Instance.new("Model")
		f.Name = "Folha"
		f.Parent = m
		local h = Vector3.new(s * meia, 0, z)
		local partes = {}
		local larg = meia - 0.2
		for i = 0, 7 do
			local x = s * (meia - 0.5 - i * larg / 7.5)
			table.insert(partes, P(f, "Barra", Vector3.new(0.35, 11, 0.35), CFrame.new(x, 5.8, z), FERRO, M.Metal))
		end
		for _, y in ipairs({ 1.4, 6, 10.8 }) do
			table.insert(partes, P(f, "Travessa", Vector3.new(larg, 0.45, 0.45), CFrame.new(s * (meia - larg / 2), y, z), FERRO, M.Metal))
		end
		local rel = {}
		for i, p in ipairs(partes) do rel[i] = CFrame.new(h):ToObjectSpace(p.CFrame) end
		table.insert(folhas, { partes = partes, rel = rel, h = h, s = s })
	end
	local bloqueio = P(m, "Bloqueio", Vector3.new(G.largura, 14, 1.2), CFrame.new(0, 7, z), FERRO, M.Metal, { Transparency = 1 })
	local cadeado = P(m, "Cadeado", Vector3.new(1.8, 2.2, 0.8), CFrame.new(0, 5.4, z + 0.6), rgb(176, 132, 52), M.Metal)
	local furos = {}
	for i = 1, 3 do
		furos[i] = P(m, "Fechadura" .. i, Vector3.new(0.3, 0.3, 0.1), CFrame.new((i - 2) * 0.5, 5.2, z + 1.02), rgb(10, 10, 10), M.SmoothPlastic)
	end
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PromptPortao"
	pr.ActionText, pr.ObjectText = "Destrancar", "Portão da Prefeitura"
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 1.2, 10, false
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.Parent = cadeado
	local placa = P(m, "PlacaPortao", Vector3.new(10, 1.6, 0.3), CFrame.new(0, 12.6, z + 0.4), rgb(28, 22, 20), M.Wood)
	texto(placa, Enum.NormalId.Back, "PREFEITURA  ·  IGREJA", rgb(230, 200, 140))
	local obj = { modelo = m, cadeado = cadeado, prompt = pr, aberto = false, furos = furos, bloqueio = bloqueio }
	function obj.marcarChaves(n)
		for i, f in ipairs(furos) do
			f.Color = i <= n and rgb(255, 196, 90) or rgb(10, 10, 10)
			f.Material = i <= n and M.Neon or M.SmoothPlastic
		end
	end
	function obj.pose(a)
		for _, f in ipairs(folhas) do
			local base = CFrame.new(f.h) * CFrame.Angles(0, f.s * a, 0)
			for i, p in ipairs(f.partes) do p.CFrame = base * f.rel[i] end
		end
	end
	function obj.abrir(sim)
		obj.aberto = sim
		obj.pose(sim and math.rad(-100) or 0)
		bloqueio.CanCollide = not sim
		cadeado.Transparency = sim and 1 or 0
		pr.Enabled = not sim
		if not sim then obj.marcarChaves(0) end
	end
	return obj
end

function C.prefeitura(raiz)
	local m = Instance.new("Model")
	m.Name = "FachadaPrefeitura"
	m.Parent = raiz
	local cf = Mapa.cfPrefeitura()
	local placa = P(m, "PlacaPrefeitura", Vector3.new(12, 2.2, 0.4), cf * CFrame.new(0, 10.4, -12.4), rgb(36, 28, 24), M.Wood)
	texto(placa, Enum.NormalId.Front, "PREFEITURA", rgb(236, 206, 150))
	for _, s in ipairs({ -1, 1 }) do
		P(m, "Coluna", Vector3.new(1.4, 10, 1.4), cf * CFrame.new(s * 6.2, 5, -12.6), rgb(200, 200, 206), M.Marble, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 1.4, 1.4), CFrame = cf * CFrame.new(s * 6.2, 5, -12.6) * CFrame.Angles(0, 0, math.pi / 2) })
	end
	P(m, "Degrau", Vector3.new(14, 0.6, 3), cf * CFrame.new(0, 0.3, -13.6), PEDRA, M.Slate)
	return m
end

--- igreja com torre do relógio voltada para o sul -> { modelo, relogio, telhado (onde O Sombra aparece no fim) }
function C.igreja(raiz)
	local I = Mapa.IGREJA
	local m = Instance.new("Model")
	m.Name = "Igreja"
	m.Parent = raiz
	local o = CFrame.new(I.x, 0, I.z)
	local frente = I.frente
	local L, A, Cp = 26, 20, 40 -- largura, altura das paredes, comprimento da nave
	local naveZ = frente - 10 - Cp / 2
	P(m, "Nave", Vector3.new(L, A, Cp), o * CFrame.new(0, A / 2, naveZ), PEDRA, M.Slate)
	for _, s in ipairs({ -1, 1 }) do
		W(m, "Telhado", Vector3.new(Cp + 2, 11, L / 2 + 1), o * CFrame.new(s * (L / 4 + 0.5), A + 5.5, naveZ) * CFrame.Angles(0, s * math.pi / 2, 0), rgb(48, 40, 44), M.WoodPlanks)
		W(m, "TelhadoNeve", Vector3.new(Cp + 2.2, 1.4, L / 2 + 1.4), o * CFrame.new(s * (L / 4 + 0.5), A + 11.2, naveZ) * CFrame.Angles(0, s * math.pi / 2, 0), NEVE, M.Snow)
		for k = 0, 3 do
			local vit = P(m, "Vitral", Vector3.new(0.3, 8, 3), o * CFrame.new(s * (L / 2 + 0.05), 9, naveZ - 14 + k * 9.3), ({ rgb(150, 40, 50), rgb(40, 110, 70), rgb(60, 70, 160), rgb(170, 130, 50) })[k + 1], M.Neon, { Transparency = 0.35 })
			vit.CastShadow = false
		end
	end
	-- torre do relógio na fachada
	local T = 11
	local tz = frente - T / 2
	P(m, "Torre", Vector3.new(T, 46, T), o * CFrame.new(0, 23, tz), PEDRA2, M.Slate)
	P(m, "Cornija", Vector3.new(T + 1.2, 1.2, T + 1.2), o * CFrame.new(0, 46.6, tz), PEDRA, M.Slate)
	P(m, "Campanario", Vector3.new(T - 1, 8, T - 1), o * CFrame.new(0, 51, tz), rgb(36, 36, 44), M.Slate)
	local sino = P(m, "Sino", Vector3.new(3, 3.4, 3), o * CFrame.new(0, 51, tz), rgb(170, 130, 60), M.Metal, { Shape = Enum.PartType.Ball })
	for _, a in ipairs({ 0, math.pi / 2, math.pi, -math.pi / 2 }) do
		local cfa = o * CFrame.new(0, 55, tz) * CFrame.Angles(0, a, 0)
		W(m, "Pinaculo", Vector3.new(T, 16, T / 2), cfa * CFrame.new(0, 8, -T / 4), rgb(40, 36, 44), M.Slate)
	end
	local relogio = {}
	for _, a in ipairs({ 0, math.pi / 2, -math.pi / 2 }) do
		local cfa = o * CFrame.new(0, 38, tz) * CFrame.Angles(0, a + math.pi, 0) * CFrame.new(0, 0, -T / 2 - 0.25)
		local face = P(m, "Relogio", Vector3.new(0.4, 7, 7), cfa * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 232, 180), M.Neon, { Shape = Enum.PartType.Cylinder })
		face.CastShadow = false
		P(m, "Ponteiro", Vector3.new(0.4, 3, 0.2), cfa * CFrame.new(0, 1.3, -0.3), FERRO, M.Metal)
		P(m, "Ponteiro", Vector3.new(0.3, 0.3, 2.4), cfa * CFrame.new(0.9, 0, -0.3) * CFrame.Angles(0, math.pi / 2, 0), FERRO, M.Metal)
		table.insert(relogio, face)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = rgb(255, 220, 160), 20, 1
		l.Parent = face
	end
	-- portas da igreja (fechadas) e escadaria
	P(m, "PortaIgreja", Vector3.new(6, 10, 0.6), o * CFrame.new(0, 5, frente + 0.1), MADEIRA, M.Wood)
	P(m, "Arco", Vector3.new(7.2, 1.2, 0.9), o * CFrame.new(0, 10.6, frente + 0.2), PEDRA, M.Slate)
	for k = 1, 3 do P(m, "Degrau", Vector3.new(14 - k, 0.6, 2), o * CFrame.new(0, 0.3 + (3 - k) * 0.6, frente + 1 + k * 1.8 - 1.8), PEDRA, M.Slate) end
	local lanterna = P(m, "LanternaPorta", Vector3.new(0.8, 1.2, 0.8), o * CFrame.new(-4, 8, frente + 0.7), rgb(255, 170, 90), M.Neon)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = rgb(255, 170, 90), 16, 1.3
	l.Parent = lanterna
	local telhado = o * CFrame.new(0, 47.5, tz + T / 2 - 1)
	return { modelo = m, relogio = relogio, sino = sino, telhado = telhado }
end

function C.construir(raiz)
	local pasta = Instance.new("Folder")
	pasta.Name = "Construcoes"
	pasta.Parent = raiz
	local r = {}
	r.onibus = C.onibus(pasta)
	r.portao = C.portao(pasta)
	r.prefeitura = C.prefeitura(pasta)
	r.igreja = C.igreja(pasta)
	return r
end

return C
