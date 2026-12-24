-- Finalizacoes (ModuleScript under the client Script): the finishing blows of MAGIC ERA.
--   * "finalizavel": a stunned enemy at 1 HP gets a pulsing "FINALIZE!" mark (every phone sees it)
--   * "finalizacao": the show of its kind (C.FINALIZACOES[tipo].estilo), seen by everyone near; for the
--     knight who finished it, also a cinematic camera, black bars, the announcer and the big title.
-- Every show is cartoon magic (stone, mist, light, dust): no blood.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Config"))
local A = require(RS:WaitForChild("AssetIds"))
local okAU, AU = pcall(function() return require(RS:WaitForChild("AudioIds", 5)) end)
if not okAU or type(AU) ~= "table" then AU = { ids = {}, dur = {} } end

local plr = Players.LocalPlayer
-- (the game clock, also driven by the test mock)
local function relogio() return workspace:GetServerTimeNow() end
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rng = Random.new()

local M = {}
local E = nil -- Efeitos (its building blocks)
M.ultima = nil -- the last show played (for the tests)

local function tw(o, t, props, estilo, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function sumir(o, t) Debris:AddItem(o, t) end
local function partesDe(m)
	local t = {}
	if not m then return t end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then table.insert(t, d) end
	end
	return t
end
local function esconder(partes, t)
	for _, p in ipairs(partes) do
		if t and t > 0 then
			tw(p, t, { Transparency = 1 })
			task.delay(t, function() p.Transparency = 1 end) -- (and surely gone at the end)
		else
			p.Transparency = 1
		end
		for _, x in ipairs(p:GetChildren()) do
			if x:IsA("Decal") or x:IsA("Texture") then x.Transparency = 1 end
		end
	end
end
-- a sound: 2D for this phone (p = nil) or placed in the world
local function audio(chave, p, vol)
	if E and E.sons == false then return end
	local id = AU.ids[chave]
	if not id then return end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.9
	if p then
		local a = E.parte(V(0.2, 0.2, 0.2), Color3.new(0, 0, 0), Enum.Material.Neon, nil, CF(p))
		a.Transparency = 1
		s.RollOffMaxDistance = 220
		s.Parent = a
		sumir(a, 6)
	else
		s.Parent = SoundService
		sumir(s, 6)
	end
	pcall(function() s:Play() end)
	return s
end
M.audio = audio
-- moves the whole body each frame: f(t 0..1) -> the pivot's new CFrame (parts keep their places on it)
local function mover(partes, piv0, dur, f, depois)
	local rel = {}
	for i, p in ipairs(partes) do
		p.Anchored = true
		p.CanCollide = false
		rel[i] = piv0:ToObjectSpace(p.CFrame)
	end
	local t0 = relogio()
	local con
	con = RunService.RenderStepped:Connect(function()
		local k = math.clamp((relogio() - t0) / dur, 0, 1)
		local piv = f(k)
		for i, p in ipairs(partes) do
			if p.Parent then p.CFrame = piv * rel[i] end
		end
		if k >= 1 then
			con:Disconnect()
			if depois then depois() end
		end
	end)
	return con
end
-- copies of the parts flying apart under physics (only on this phone), gone after `vida`
local function estilhacar(partes, centro, forca, cor, mat, vida)
	local pedacos = {}
	for _, p in ipairs(partes) do
		if p.Transparency < 1 and p.Parent then
			local c = E.parte(p.Size, cor or p.Color, mat or p.Material, nil, p.CFrame)
			if p:IsA("Part") then c.Shape = p.Shape end
			c.Anchored = false
			c.CanCollide = true
			local dir = p.Position - centro
			dir = (dir.Magnitude > 0.1 and dir.Unit or V(0, 1, 0)) + V(rng:NextNumber(-0.4, 0.4), 0.8, rng:NextNumber(-0.4, 0.4))
			c.AssemblyLinearVelocity = dir * forca
			c.AssemblyAngularVelocity = V(rng:NextNumber(-10, 10), rng:NextNumber(-10, 10), rng:NextNumber(-10, 10))
			table.insert(pedacos, c)
			task.delay(vida * 0.6, function() if c.Parent then tw(c, vida * 0.4, { Transparency = 1 }) end end)
			sumir(c, vida)
		end
	end
	return pedacos
end
-- a translucent copy of the body (a spirit)
local function espectro(partes, cor)
	local m = Instance.new("Model")
	m.Name = "Espirito"
	for _, p in ipairs(partes) do
		if p.Transparency < 1 then
			local c = E.parte(p.Size, cor, Enum.Material.ForceField, nil, p.CFrame)
			if p:IsA("Part") then c.Shape = p.Shape end
			c.Transparency = 0.1
			c.Parent = m
		end
	end
	m.Parent = workspace:FindFirstChild("EfeitosLocais") or workspace
	return m
end
local function feixe(a, b, cor, larg, t)
	local d = (b - a).Magnitude
	local s = E.parte(V(larg, larg, d), cor, Enum.Material.Neon, nil, CF(a:Lerp(b, 0.5), b))
	s.Transparency = 0.2
	tw(s, t, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	sumir(s, t + 0.05)
	return s
end
local function nuvem(p, tipo, cor, taxa, tam, vel, vida, dur)
	local a = E.parte(V(0.2, 0.2, 0.2), cor, Enum.Material.Neon, nil, CF(p))
	a.Transparency = 1
	local e = E.emissor(a, tipo, cor, tam, vel, vida)
	e.Rate = taxa
	task.delay(dur, function() e.Enabled = false end)
	sumir(a, dur + (vida or 1) + 0.2)
	return a, e
end

-- ------------------------------------------------------------------ the shows
local ESTILOS = {}

-- Lobo da Névoa: a whirlwind of mist lifts it spinning; its spirit howls up to the sky
function ESTILOS.uivo(d, partes, piv, centro)
	local azul = Color3.fromRGB(150, 220, 255)
	E.anel(centro - V(0, 2, 0), azul, 4, 26, 1.2)
	nuvem(centro - V(0, 1, 0), "fumaca", Color3.fromRGB(200, 230, 255), 40, 5, 6, 1.2, 1.6)
	mover(partes, piv, 1.6, function(k) return piv * CF(0, 10 * k * k, 0) * ANG(0, math.rad(900) * k, 0) end, function()
		local alma = espectro(partes, azul)
		esconder(partes)
		local p0 = alma:GetPivot()
		for _, c in ipairs(alma:GetChildren()) do
			tw(c, 1.4, { CFrame = c.CFrame + V(0, 45, 0), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		end
		E.quadro(p0.Position, A.ef_vortice, 18, 1.2, 60)
		E.explodir(p0.Position, "brilho", azul, 40, 1.6, 18)
		sumir(alma, 1.6)
	end)
	audio("sfx_uivo", centro, 1)
end

-- Javali de Pedra: turns to stone, glowing cracks, then breaks into pieces
function ESTILOS.pedra(d, partes, piv, centro)
	local cinza = Color3.fromRGB(128, 124, 118)
	for _, p in ipairs(partes) do
		p.Material = Enum.Material.Slate
		tw(p, 0.5, { Color = cinza })
	end
	task.delay(0.5, function()
		for i = 1, 7 do
			local p = partes[rng:NextInteger(1, math.max(1, #partes))]
			if p and p.Parent then
				local r = E.parte(V(0.25, rng:NextNumber(1.5, 3.5), 0.25), Color3.fromRGB(255, 140, 40), Enum.Material.Neon, nil,
					p.CFrame * CF(rng:NextNumber(-0.4, 0.4) * p.Size.X, 0, -p.Size.Z / 2) * ANG(0, 0, rng:NextNumber(-1, 1)))
				sumir(r, 1.1)
			end
		end
		E.luz(centro, Color3.fromRGB(255, 140, 40), 18, 3, 0.9)
	end)
	mover(partes, piv, 1.3, function(k) return piv * CF(rng:NextNumber(-0.25, 0.25) * k, 0, rng:NextNumber(-0.25, 0.25) * k) end, function()
		estilhacar(partes, centro, 26, cinza, Enum.Material.Slate, 2.4)
		esconder(partes)
		E.explodir(centro, "poeira", Color3.fromRGB(150, 140, 125), 40, 4, 12)
		E.anel(centro - V(0, 2, 0), cinza, 4, 22, 0.8)
		E.tremer(0.6, centro)
	end)
	audio("sfx_pedra", centro, 1)
end

-- Mago Bandido: magic chains hold him and a giant grimoire slams shut on him; its pages fly away
function ESTILOS.livro(d, partes, piv, centro)
	local cor = d.cor or Color3.fromRGB(200, 120, 255)
	for i = 1, 4 do
		local a = math.rad(i * 90 + 45)
		feixe(centro + V(math.cos(a) * 9, -2, math.sin(a) * 9), centro, Color3.fromRGB(255, 215, 120), 0.35, 1.3)
	end
	local alto = centro + V(0, 14, 0)
	local livro = Instance.new("Model")
	livro.Name = "GrimorioFinal"
	local capaA = E.parte(V(7, 0.6, 9), cor, Enum.Material.SmoothPlastic, nil, CF(alto))
	local capaB = E.parte(V(7, 0.6, 9), cor, Enum.Material.SmoothPlastic, nil, CF(alto))
	local miolo = E.parte(V(6.4, 0.5, 8.4), Color3.fromRGB(245, 235, 210), Enum.Material.SmoothPlastic, nil, CF(alto))
	for _, x in ipairs({ capaA, capaB, miolo }) do x.Parent = livro end
	livro.Parent = workspace:FindFirstChild("EfeitosLocais") or workspace
	local function abrir(k, y)
		local base = CF(centro + V(0, y, 0))
		capaA.CFrame = base * ANG(0, 0, math.rad(75 * k)) * CF(3.5, 0, 0)
		capaB.CFrame = base * ANG(0, 0, -math.rad(75 * k)) * CF(-3.5, 0, 0)
		miolo.CFrame = base * CF(0, -0.4, 0)
	end
	abrir(1, 14)
	local t0 = relogio()
	local con
	con = RunService.RenderStepped:Connect(function()
		local k = math.clamp((relogio() - t0) / 1.2, 0, 1)
		abrir(1 - k * k, 14 - 12 * k)
		if k >= 1 then
			con:Disconnect()
			esconder(partes)
			E.onda(centro, Color3.new(1, 1, 1), 2, 20, 0.5)
			E.tremer(0.4, centro)
			for i = 1, 16 do
				local pg = E.parte(V(1.2, 0.08, 1.6), Color3.fromRGB(250, 245, 230), Enum.Material.SmoothPlastic, nil, CF(centro + V(0, 2, 0)) * ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0))
				tw(pg, 1.6, { CFrame = CF(centro + V(rng:NextNumber(-14, 14), rng:NextNumber(6, 18), rng:NextNumber(-14, 14))) * ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)), Transparency = 1 }, Enum.EasingStyle.Sine)
				sumir(pg, 1.7)
			end
			for _, x in ipairs({ capaA, capaB, miolo }) do tw(x, 0.9, { CFrame = x.CFrame + V(0, 16, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
			sumir(livro, 1)
		end
	end)
	audio("sfx_livro", centro, 1)
end

-- Cavaleiro Corrompido: a pillar of light, the armour bursts apart, the dark spirit is purified
function ESTILOS.armadura(d, partes, piv, centro)
	local ouro = Color3.fromRGB(255, 225, 140)
	local pilar = E.parte(V(90, 7, 7), ouro, Enum.Material.Neon, Enum.PartType.Cylinder, CF(centro + V(0, 40, 0)) * ANG(0, 0, math.rad(90)))
	pilar.Transparency = 1
	tw(pilar, 0.35, { Transparency = 0.35 })
	task.delay(1.8, function() tw(pilar, 0.8, { Transparency = 1, Size = V(90, 0.5, 0.5) }) end)
	sumir(pilar, 2.7)
	task.delay(0.4, function()
		estilhacar(partes, centro, 30, nil, nil, 2.6)
		esconder(partes)
		local alma = E.parte(V(3, 3, 3), Color3.fromRGB(40, 0, 10), Enum.Material.Neon, Enum.PartType.Ball, CF(centro))
		nuvem(centro, "sombra", Color3.fromRGB(30, 0, 10), 30, 3, 3, 1, 1.2)
		tw(alma, 1.6, { CFrame = CF(centro + V(0, 16, 0)), Color = Color3.new(1, 1, 1) }, Enum.EasingStyle.Sine)
		task.delay(1.6, function()
			E.explodir(alma.Position, "brilho", ouro, 50, 1.6, 20)
			tw(alma, 0.3, { Transparency = 1, Size = V(8, 8, 8) })
		end)
		sumir(alma, 2.1)
	end)
	audio("sfx_armadura", centro, 1)
end

-- Golem Ancestral: the green core swells and bursts; the stone body collapses into a heap
function ESTILOS.colapso(d, partes, piv, centro)
	local verde = Color3.fromRGB(120, 255, 170)
	local nucleo = E.parte(V(2, 2, 2), verde, Enum.Material.Neon, Enum.PartType.Ball, CF(centro))
	local l = Instance.new("PointLight")
	l.Color = verde
	l.Range = 50
	l.Brightness = 1
	l.Parent = nucleo
	tw(nucleo, 1.2, { Size = V(16, 16, 16), Transparency = 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tw(l, 1.2, { Brightness = 8 })
	mover(partes, piv, 1.2, function(k) return piv * CF(rng:NextNumber(-1, 1) * k, 0, rng:NextNumber(-1, 1) * k) end, function()
		E.onda(centro, verde, 6, 90, 0.9)
		E.anel(centro - V(0, (d.raio or 8) * 0.8, 0), verde, 10, 120, 1.2, 1)
		E.tremer(1.4, centro)
		estilhacar(partes, centro, 14, Color3.fromRGB(95, 100, 90), Enum.Material.Slate, 3.2)
		esconder(partes)
		E.explodir(centro, "poeira", Color3.fromRGB(140, 140, 130), 80, 8, 20)
		tw(nucleo, 0.4, { Transparency = 1, Size = V(40, 40, 40) })
		sumir(nucleo, 0.5)
	end)
	audio("sfx_colapso", centro, 1)
end

-- Lobo Sombrio: a black hole opens above it, swallows it and implodes in a purple flash
function ESTILOS.eclipse(d, partes, piv, centro)
	local roxo = Color3.fromRGB(170, 70, 255)
	local alvo = centro + V(0, 7, 0)
	local buraco = E.parte(V(0.5, 0.5, 0.5), Color3.new(0, 0, 0), Enum.Material.Neon, Enum.PartType.Ball, CF(alvo))
	local aro = E.parte(V(0.3, 1, 1), roxo, Enum.Material.Neon, Enum.PartType.Cylinder, CF(alvo) * ANG(0, 0, math.rad(90)))
	aro.Transparency = 0.2
	tw(buraco, 0.5, { Size = V(7, 7, 7) })
	tw(aro, 0.5, { Size = V(0.3, 12, 12) })
	nuvem(alvo, "brilho", roxo, 50, 1, -14, 0.6, 1.4)
	local tam = {}
	for i, p in ipairs(partes) do tam[i] = p.Size end
	mover(partes, piv, 1.5, function(k)
		for i, p in ipairs(partes) do p.Size = tam[i] * (1 - 0.9 * k) end
		return piv:Lerp(CF(alvo), k * k) * ANG(0, math.rad(1080) * k, math.rad(200) * k)
	end, function()
		esconder(partes)
		tw(buraco, 0.25, { Size = V(0.2, 0.2, 0.2) })
		tw(aro, 0.25, { Size = V(0.3, 0.2, 0.2) })
		task.delay(0.25, function()
			E.onda(alvo, roxo, 1, 26, 0.6)
			E.explodir(alvo, "brilho", roxo, 60, 1.6, 26)
			E.tremer(0.5, alvo)
		end)
		sumir(buraco, 0.3)
		sumir(aro, 0.3)
	end)
	audio("sfx_eclipse", centro, 1)
end

-- Cultista do Crânio: a spectral skull rises from the ground, closes on him and sinks back
function ESTILOS.cranio(d, partes, piv, centro)
	local roxo = Color3.fromRGB(170, 80, 255)
	local cranio
	local modelo = workspace:FindFirstChild("Mundo") and workspace.Mundo:FindFirstChild("CranioAncestral")
	local corpo = modelo and modelo:FindFirstChild("Corpo")
	if corpo and corpo:IsA("MeshPart") then
		cranio = corpo:Clone()
		for _, x in ipairs(cranio:GetChildren()) do x:Destroy() end
		local k = 13 / math.max(1, corpo.Size.Y)
		cranio.Size = corpo.Size * k
		cranio.TextureID = ""
		cranio.Anchored = true
		cranio.CanCollide = false
		cranio.CanQuery = false
		cranio.Parent = workspace:FindFirstChild("EfeitosLocais") or workspace
	else
		-- (the Giant Skull is not streamed here): a ghostly ball of a skull
		cranio = E.parte(V(11, 12, 11), roxo, Enum.Material.ForceField, Enum.PartType.Ball, CF())
	end
	cranio.Material = Enum.Material.ForceField
	cranio.Color = roxo
	local cam = workspace.CurrentCamera
	local olhar = cam and V(cam.CFrame.Position.X, centro.Y, cam.CFrame.Position.Z) or centro + V(0, 0, 10)
	local frente = CF(centro, olhar)
	local baixo = frente * CF(0, -16, 0)
	cranio.CFrame = baixo
	nuvem(centro - V(0, 2, 0), "fogo", roxo, 45, 4, 8, 0.8, 2.4)
	tw(cranio, 0.8, { CFrame = frente * CF(0, 1, 0) }, Enum.EasingStyle.Back)
	task.delay(0.75, function()
		esconder(partes, 0.3)
		E.onda(centro, roxo, 2, 16, 0.4)
		tw(cranio, 1.1, { CFrame = baixo, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		sumir(cranio, 1.2)
	end)
	audio("sfx_cranio", centro, 1)
end

-- Cavaleiro de Osso: the bones fall into a heap and the wind blows them away as dust
function ESTILOS.ossos(d, partes, piv, centro)
	local osso = Color3.fromRGB(232, 224, 200)
	for _, p in ipairs(partes) do tw(p, 0.3, { Color = osso }) end
	task.delay(0.3, function()
		local pedacos = estilhacar(partes, centro, 6, osso, Enum.Material.SmoothPlastic, 3)
		esconder(partes)
		task.delay(1.4, function()
			local vento = V(1, 0.15, 0.3).Unit
			for _, c in ipairs(pedacos) do
				if c.Parent then c.AssemblyLinearVelocity = vento * rng:NextNumber(18, 30) end
			end
			local a = nuvem(centro, "poeira", Color3.fromRGB(225, 215, 190), 60, 3, 10, 1.2, 0.8)
			for _, x in ipairs(a:GetChildren()) do if x:IsA("ParticleEmitter") then x.Acceleration = vento * 30 end end
		end)
	end)
	audio("sfx_ossos", centro, 1)
end
M.ESTILOS = ESTILOS

-- ------------------------------------------------------------------ the knight who finished it: the cinematic
function M.cinematica(d, centro)
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	local cam = workspace.CurrentCamera
	if not pg or not cam then return end
	local velho = pg:FindFirstChild("Finalizacao")
	if velho then velho:Destroy() end
	local g = Instance.new("ScreenGui")
	g.Name = "Finalizacao"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 40
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = pg
	local function barra(y)
		local b = Instance.new("Frame")
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.BorderSizePixel = 0
		b.Size = UDim2.new(1, 0, 0.12, 0)
		b.Position = UDim2.new(0, 0, y == 0 and -0.12 or 1, 0)
		b.Parent = g
		tw(b, 0.25, { Position = UDim2.new(0, 0, y == 0 and 0 or 0.88, 0) })
		return b
	end
	barra(0)
	barra(1)
	local flash = Instance.new("Frame")
	flash.Name = "Clarao"
	flash.BackgroundColor3 = Color3.fromRGB(200, 20, 30)
	flash.BackgroundTransparency = 0.35
	flash.Size = UDim2.new(1, 0, 1, 0)
	flash.BorderSizePixel = 0
	flash.Parent = g
	tw(flash, 0.5, { BackgroundTransparency = 1 })
	local titulo = Instance.new("TextLabel")
	titulo.Name = "Titulo"
	titulo.BackgroundTransparency = 1
	titulo.AnchorPoint = Vector2.new(0.5, 0.5)
	titulo.Position = UDim2.new(0.5, 0, 0.3, 0)
	titulo.Size = UDim2.new(0.8, 0, 0.17, 0)
	titulo.Font = Enum.Font.FredokaOne
	titulo.TextScaled = true
	titulo.Text = "FINALIZAÇÃO!"
	titulo.TextColor3 = Color3.new(1, 1, 1)
	titulo.Parent = g
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(220, 30, 40))
	grad.Parent = titulo
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(20, 0, 0)
	st.Thickness = 4
	st.Parent = titulo
	local esc = Instance.new("UIScale")
	esc.Scale = 2.2
	esc.Parent = titulo
	tw(esc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	local sub = Instance.new("TextLabel")
	sub.Name = "Estilo"
	sub.BackgroundTransparency = 1
	sub.AnchorPoint = Vector2.new(0.5, 0.5)
	sub.Position = UDim2.new(0.5, 0, 0.44, 0)
	sub.Size = UDim2.new(0.6, 0, 0.08, 0)
	sub.Font = Enum.Font.FredokaOne
	sub.TextScaled = true
	sub.Text = "— " .. (d.nome or "") .. " —"
	sub.TextColor3 = Color3.fromRGB(255, 235, 200)
	sub.TextTransparency = 1
	sub.Parent = g
	local st2 = st:Clone()
	st2.Thickness = 2
	st2.Parent = sub
	tw(sub, 0.4, { TextTransparency = 0 })
	audio("voz_finalizacao", nil, 1)
	audio("sfx_finalizar", nil, 0.8)
	-- the camera circles the enemy, closing in a little
	local tipoAntes, fovAntes = cam.CameraType, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	local raio = d.chefe and 42 or 17
	local alto = d.chefe and 16 or 6
	local de = cam.CFrame.Position - centro
	local a0 = math.atan2(de.Z, de.X)
	local t0 = relogio()
	local dur = C.FINALIZACAO.duracao - 0.4
	tw(cam, dur, { FieldOfView = 55 })
	local con
	con = RunService.RenderStepped:Connect(function()
		local k = math.clamp((relogio() - t0) / dur, 0, 1)
		local a = a0 + math.rad(110) * k
		local r = raio * (1 - 0.15 * k)
		cam.CFrame = CF(centro + V(math.cos(a) * r, alto, math.sin(a) * r), centro + V(0, 2, 0))
		if k >= 1 then
			con:Disconnect()
			cam.CameraType = tipoAntes == Enum.CameraType.Scriptable and Enum.CameraType.Custom or tipoAntes
			cam.FieldOfView = fovAntes
			tw(titulo, 0.3, { TextTransparency = 1 })
			tw(sub, 0.3, { TextTransparency = 1 })
			task.delay(0.35, function() g:Destroy() end)
		end
	end)
end

-- ------------------------------------------------------------------ entry points (Efeitos.TOCAR)
function M.marcar(d)
	local m = d.m
	if not m or not m.Parent then return end
	local raiz = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not raiz then return end
	local h = Instance.new("Highlight")
	h.Name = "Finalizar"
	h.FillColor = Color3.fromRGB(220, 30, 40)
	h.OutlineColor = Color3.fromRGB(255, 220, 120)
	h.FillTransparency = 0.6
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = m
	local g = Instance.new("BillboardGui")
	g.Name = "MarcaFinalizar"
	g.Size = UDim2.new(0, 170, 0, 54)
	g.StudsOffset = V(0, 6, 0)
	g.AlwaysOnTop = true
	g.Adornee = raiz
	g.Parent = m
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 0)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "💀 FINALIZE!"
	t.TextColor3 = Color3.fromRGB(255, 220, 90)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(90, 0, 0)
	t.Parent = g
	local esc = Instance.new("UIScale")
	esc.Parent = t
	local fim = relogio() + (d.dur or 4) + 0.5
	task.spawn(function()
		while m.Parent and m:GetAttribute("Finalizavel") and relogio() < fim do
			tw(esc, 0.25, { Scale = 1.15 })
			tw(h, 0.25, { FillTransparency = 0.3 })
			task.wait(0.27)
			tw(esc, 0.25, { Scale = 1 })
			tw(h, 0.25, { FillTransparency = 0.65 })
			task.wait(0.27)
		end
		if g.Parent then g:Destroy() end
		if h.Parent then h:Destroy() end
	end)
end

function M.finalizar(d)
	local m = d.m
	local partes = partesDe(m)
	local piv = (m and m.Parent) and m:GetPivot() or CF(d.p)
	local centro = d.p or piv.Position
	for _, x in ipairs(m and m:GetDescendants() or {}) do
		if x.Name == "MarcaFinalizar" or x.Name == "Finalizar" then x:Destroy() end
	end
	M.ultima = d.estilo
	local f = ESTILOS[d.estilo] or ESTILOS.pedra
	local ok, err = pcall(f, d, partes, piv, centro)
	if not ok then
		warn("finalizacao " .. tostring(d.estilo) .. ": " .. tostring(err))
		esconder(partes, 0.5)
	end
	if d.por == plr then M.cinematica(d, centro) end
end

function M.iniciar(efeitos)
	E = efeitos
	E.TOCAR.finalizavel = M.marcar
	E.TOCAR.finalizacao = M.finalizar
end

return M
