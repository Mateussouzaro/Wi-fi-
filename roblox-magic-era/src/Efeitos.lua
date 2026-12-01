-- Efeitos (ModuleScript under the client LocalScript): everything that is only seen.
--   * the spells of every attribute: projectiles with their own shapes, eruptions, pillars, falling
--     suns and boulders, lightning, tornados, domes, clocks, chains; impacts with light and shake
--   * enemy warnings (red marks on the ground), damage numbers, level-up / rank / death bursts
--   * the floating grimoires (bobbing, opening when casting), the creatures' legs and arms,
--     weather (rain, fog), camera shake, obelisk runes. Quality setting scales particles.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local IMG = require(game:GetService("ReplicatedStorage"):WaitForChild("AssetIds")) -- the visual pack's pictures
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local plr = Players.LocalPlayer

local M = {}
M.qualidade = 2 -- 1 low, 2 medium, 3 high
M.mostrarDano = true
local F = {} -- effect builders
local pasta = nil
local voando = {} -- live projectiles
local abrindo = {} -- [character] = time the grimoire stays open
local tremor = 0
local rng = Random.new()
local TEX = {
	fogo = "rbxasset://textures/particles/fire_main.dds",
	fumaca = "rbxasset://textures/particles/smoke_main.dds",
	brilho = "rbxasset://textures/particles/sparkles_main.dds",
}
local PART_TEX = { fogo = "fogo", fumaca = "fumaca", poeira = "fumaca", sombra = "fumaca", sangue = "fumaca" }

-- ------------------------------------------------------------------ building blocks
local function parte(tam, cor, mat, forma, cf)
	local p = Instance.new("Part")
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.Neon
	if forma then p.Shape = forma end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = cf or CF()
	p.Parent = pasta
	return p
end
M.parte = parte
local function tw(o, t, props, estilo, dir)
	local tw0 = TweenService:Create(o, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw0:Play()
	return tw0
end
local function sumir(o, t) Debris:AddItem(o, t) end
M.tw, M.sumir = tw, sumir
local function n(x) return math.max(1, math.floor(x * (M.qualidade == 1 and 0.4 or (M.qualidade == 3 and 1.4 or 1)))) end
local function emissor(pai, tipo, cor, tam, vel, vida)
	local e = Instance.new("ParticleEmitter")
	local tx = PART_TEX[tipo] or "brilho"
	e.Texture = TEX[tx]
	e.Color = ColorSequence.new(cor)
	e.LightEmission = (tipo == "sombra" or tipo == "poeira" or tipo == "sangue") and 0 or 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tam or 1), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new((vel or 10) * 0.5, vel or 10)
	e.Lifetime = NumberRange.new((vida or 0.6) * 0.6, vida or 0.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = pai
	return e
end
M.emissor = emissor
local function explodir(p, tipo, cor, qtd, tam, vel)
	local a = parte(V(0.2, 0.2, 0.2), cor, Enum.Material.Neon, nil, CF(p))
	a.Transparency = 1
	local e = emissor(a, tipo, cor, tam, vel, 0.7)
	e:Emit(n(qtd))
	sumir(a, 1.5)
end
-- one big particle with a picture of the visual pack (its dark board is transparent)
local function quadro(p, img, tam, t, girar)
	if not img or img == "" then return end
	local a = parte(V(0.2, 0.2, 0.2), Color3.new(0, 0, 0), Enum.Material.Neon, nil, CF(p))
	a.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = img
	e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tam * 0.45), NumberSequenceKeypoint.new(0.3, tam), NumberSequenceKeypoint.new(1, tam * 1.1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new(0)
	e.Lifetime = NumberRange.new(t)
	e.Rotation = NumberRange.new(-20, 20)
	e.RotSpeed = NumberRange.new(girar or 0)
	e.Rate = 0
	e.Parent = a
	e:Emit(1)
	sumir(a, t + 0.2)
end
M.quadro = quadro
M.explodir = explodir
-- which picture of the pack fits each attribute's impacts (the pictures are blue / violet)
local QUADRO = {
	agua = "ef_onda", gelo = "ef_gelo", cristal = "ef_gelo", espelhos = "ef_gelo", vento = "ef_vortice", espacial = "ef_vortice",
	luz = "ef_pilar", relampago = "ef_pilar", trevas = "ef_corte", gravidade = "ef_vortice", sangue = "ef_corte", antimagia = "ef_corte",
}
M.QUADRO = QUADRO
local function luz(p, cor, alcance, brilho, t)
	local a = parte(V(0.2, 0.2, 0.2), cor, Enum.Material.Neon, nil, CF(p))
	a.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color = cor
	l.Range = alcance
	l.Brightness = brilho
	l.Parent = a
	tw(l, t or 0.5, { Brightness = 0 })
	sumir(a, (t or 0.5) + 0.1)
end
local function som(id, p, vol, tom)
	if M.sons == false then return end
	local a = parte(V(0.2, 0.2, 0.2), Color3.new(0, 0, 0), Enum.Material.Neon, nil, CF(p))
	a.Transparency = 1
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.6
	s.PlaybackSpeed = tom or 1
	s.RollOffMaxDistance = 160
	s.Parent = a
	pcall(function() s:Play() end)
	sumir(a, 3)
end
M.som = som
local SOM = {
	corte = "rbxasset://sounds/swordslash.wav", estocada = "rbxasset://sounds/swordlunge.wav",
	lancar = "rbxasset://sounds/Rocket shot.wav", impacto = "rbxasset://sounds/collide.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
}
M.SOM = SOM
M.luz = luz

-- a sphere that grows and fades
local function onda(p, cor, de, ate, t, mat)
	local b = parte(V(de, de, de), cor, mat or Enum.Material.Neon, Enum.PartType.Ball, CF(p))
	b.Transparency = 0.25
	tw(b, t, { Size = V(ate, ate, ate), Transparency = 1 })
	sumir(b, t + 0.05)
	return b
end
-- a flat ring on the ground that grows and fades
local function anel(p, cor, de, ate, t, alt)
	local r = parte(V(alt or 0.3, de, de), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p) * ANG(0, 0, math.rad(90)))
	r.Transparency = 0.3
	tw(r, t, { Size = V(alt or 0.3, ate, ate), Transparency = 1 })
	sumir(r, t + 0.05)
	return r
end
M.onda, M.anel = onda, anel
function M.tremer(forca, perto)
	if perto then
		local cam = workspace.CurrentCamera
		local d = cam and (cam.CFrame.Position - perto).Magnitude or 0
		forca = forca * math.clamp(1 - d / 120, 0, 1)
	end
	tremor = math.max(tremor, forca)
end

-- a jagged lightning line between two points
local function raio(a, b, cor, larg, t)
	local seg = 7
	local ant = a
	for i = 1, seg do
		local p = a:Lerp(b, i / seg)
		if i < seg then p = p + V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * ((b - a).Magnitude / 14) end
		local d = (p - ant).Magnitude
		local s = parte(V(larg, larg, d), cor, Enum.Material.Neon, nil, CF(ant:Lerp(p, 0.5), p))
		tw(s, t, { Transparency = 1, Size = V(larg * 0.2, larg * 0.2, d) })
		sumir(s, t + 0.05)
		ant = p
	end
end
M.raio = raio

-- ------------------------------------------------------------------ the projectile bodies
local CORPO = {}
local function nucleo(a, tam, cor)
	local p = parte(V(tam, tam, tam), cor, Enum.Material.Neon, Enum.PartType.Ball)
	return p
end
local function rastro(p, cor, larg, vida)
	local a0 = Instance.new("Attachment")
	a0.Position = V(0, larg / 2, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = V(0, -larg / 2, 0)
	a1.Parent = p
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = ColorSequence.new(cor)
	tr.LightEmission = 1
	tr.Lifetime = vida or 0.25
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	tr.FaceCamera = true
	tr.Parent = p
end
local function acoplar(base, p, rel)
	p.Anchored = false
	p.Massless = true
	p.CFrame = base.CFrame * rel
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = p
	w.Parent = p
end
function CORPO.esfera(a, g)
	local p = nucleo(a, 1.3 * g, a.cor2)
	local casca = parte(V(2.6, 2.6, 2.6) * g, a.cor, Enum.Material.Neon, Enum.PartType.Ball)
	casca.Transparency = 0.55
	acoplar(p, casca, CF())
	rastro(p, a.cor, 2 * g)
	return p
end
function CORPO.gota(a, g)
	local p = parte(V(2.2, 2.2, 2.6) * g, a.cor, Enum.Material.Glass, Enum.PartType.Ball)
	p.Transparency = 0.25
	local n0 = parte(V(1, 1, 1) * g, a.cor2, Enum.Material.Neon, Enum.PartType.Ball)
	acoplar(p, n0, CF())
	rastro(p, a.cor2, 1.6 * g, 0.3)
	return p
end
function CORPO.lamina(a, g)
	local p = parte(V(4.6, 0.25, 1) * g, a.cor, Enum.Material.Neon)
	p.Transparency = 0.15
	for _, s in ipairs({ -1, 1 }) do
		local asa = parte(V(1.8, 0.2, 0.7) * g, a.cor2, Enum.Material.Neon)
		acoplar(p, asa, CF(2.6 * s * g, 0, 0.6 * g) * ANG(0, -0.45 * s, 0))
	end
	rastro(p, a.cor, 3.5 * g, 0.2)
	return p
end
function CORPO.cubo(a, g)
	local p = parte(V(2.4, 2.2, 2.4) * g, a.cor, Enum.Material.Slate)
	p.CFrame = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
	rastro(p, a.cor2, 1.2 * g, 0.3)
	return p, "gira"
end
function CORPO.estilhaco(a, g)
	local p = parte(V(0.9, 0.9, 3.2) * g, a.cor, Enum.Material.Glass)
	p.Transparency = 0.2
	local fio = parte(V(0.3, 0.3, 3.4) * g, a.cor2, Enum.Material.Neon)
	acoplar(p, fio, CF())
	rastro(p, a.cor, 1 * g, 0.2)
	return p
end
function CORPO.raio(a, g)
	local p = nucleo(a, 1.1 * g, a.cor2)
	rastro(p, a.cor, 1.2 * g, 0.15)
	return p, "raio"
end
function CORPO.lanca(a, g)
	local p = parte(V(0.45, 0.45, 5.5) * g, a.cor2, Enum.Material.Neon)
	local ponta = parte(V(0.9, 0.9, 0.9) * g, a.cor, Enum.Material.Neon, Enum.PartType.Ball)
	acoplar(p, ponta, CF(0, 0, -2.8 * g))
	rastro(p, a.cor, 0.8 * g, 0.25)
	return p
end
function CORPO.corrente(a, g)
	local p = parte(V(0.8, 0.8, 2) * g, a.cor2, Enum.Material.Neon)
	return p, "corrente"
end
function CORPO.espelho(a, g)
	local p = parte(V(2.6, 2.6, 0.15) * g, a.cor, Enum.Material.Glass)
	p.Reflectance = 0.6
	p.Transparency = 0.15
	local borda = parte(V(2.8, 2.8, 0.08) * g, a.cor2, Enum.Material.Neon)
	borda.Transparency = 0.5
	acoplar(p, borda, CF())
	rastro(p, a.cor2, 1.5 * g, 0.2)
	return p, "gira"
end
function CORPO.petala(a, g)
	local p = nucleo(a, 1.2 * g, a.cor)
	for i = 1, 5 do
		local f = parte(V(0.25, 1.1, 0.6) * g, a.cor2, Enum.Material.Neon)
		acoplar(p, f, ANG(0, 0, i / 5 * math.pi * 2) * CF(0, 0.9 * g, 0))
	end
	return p, "gira"
end
function CORPO.relogio(a, g)
	local p = parte(V(0.2, 3, 3) * g, a.cor, Enum.Material.Neon, Enum.PartType.Cylinder)
	p.Transparency = 0.4
	for i, l in ipairs({ 1.2, 0.8 }) do
		local h = parte(V(0.25, l, 0.15) * g, a.cor2, Enum.Material.Neon)
		acoplar(p, h, ANG(i * 1.3, 0, 0) * CF(0, l / 2, 0))
	end
	return p, "gira"
end
function CORPO.espada(a, g)
	local p = parte(V(0.3, 1.2, 5) * g, a.cor, Enum.Material.Metal)
	local fio = parte(V(0.32, 0.3, 5.2) * g, a.cor2, Enum.Material.Neon)
	acoplar(p, fio, CF(0, 0.5, 0))
	rastro(p, a.cor2, 1.4 * g, 0.2)
	return p
end

-- ------------------------------------------------------------------ impacts (per attribute)
local function impacto(a, p, g)
	g = g or 1
	local id = a.id
	if QUADRO[id] and M.qualidade > 1 then quadro(p, IMG[QUADRO[id]], 7 * g, 0.45, id == "vento" and 200 or 0) end
	onda(p, a.cor, 1, 7 * g, 0.3)
	onda(p, a.cor2, 0.5, 4 * g, 0.2)
	explodir(p, a.particula, a.cor, 14 * g, 1.1 * g, 14 * g)
	luz(p, a.cor, 16 * g, 4, 0.4)
	if id == "fogo" then explodir(p, "fogo", a.cor2, 10 * g, 2 * g, 8)
	elseif id == "gelo" or id == "cristal" then
		for i = 1, n(4) do
			local w = parte(V(0.8, 2.6 * g, 0.8), a.cor, Enum.Material.Glass, nil, CF(p) * ANG(rng:NextNumber(-1, 1), rng:NextNumber(0, 6), rng:NextNumber(-1, 1)) * CF(0, 1, 0))
			w.Transparency = 0.2
			tw(w, 0.6, { Transparency = 1, Size = V(0.2, 0.6, 0.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			sumir(w, 0.7)
		end
	elseif id == "relampago" then raio(p + V(0, 30, 0), p, a.cor, 0.5, 0.25)
	elseif id == "terra" then explodir(p, "poeira", a.cor2, 12 * g, 2.5 * g, 10)
	elseif id == "trevas" or id == "gravidade" or id == "espacial" then
		local b = parte(V(6, 6, 6) * g, a.cor, Enum.Material.Neon, Enum.PartType.Ball, CF(p))
		b.Transparency = 0.3
		tw(b, 0.35, { Size = V(0.3, 0.3, 0.3), Transparency = 0.9 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		sumir(b, 0.4)
	end
	som(SOM.impacto, p, 0.4 * g, 0.8 + rng:NextNumber() * 0.4)
	M.tremer(0.1 * g, p)
end
M.impacto = impacto

-- ------------------------------------------------------------------ the casting pose
local function animar(ch, nome, vel)
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then return end
	local r6 = hum.RigType == Enum.HumanoidRigType.R6
	local ids = r6 and { point = "rbxassetid://128853357", slash = "rbxassetid://129967390", lunge = "rbxassetid://129967478", cheer = "rbxassetid://129423030" }
		or { point = "rbxassetid://507770453", slash = "rbxassetid://522635514", lunge = "rbxassetid://522638767", cheer = "rbxassetid://507770677" }
	local a = Instance.new("Animation")
	a.AnimationId = ids[nome]
	local ok, tr = pcall(function() return an:LoadAnimation(a) end)
	if ok and tr then
		pcall(function()
			tr.Priority = Enum.AnimationPriority.Action
			tr:Play(0.08, 1, vel or 1.6)
		end)
		task.delay(0.9, function() pcall(function() tr:Stop(0.2) end) end)
	end
end
M.animar = animar

-- ------------------------------------------------------------------ spells
local MAGIA = {}

function MAGIA.projetil(d, a, m)
	local suprema = d.s == 4
	local g = suprema and 1.6 or (d.s == 1 and 1 or 1.2)
	for i, alvo in ipairs(d.alvos or {}) do
		local corpo, modo = (CORPO[a.forma] or CORPO.esfera)(a, g)
		local fim = alvo.p
		local dir = (fim - d.o)
		local ori = dir.Magnitude > 0.1 and CF(d.o, fim) or CF(d.o)
		corpo.CFrame = ori
		local l = Instance.new("PointLight")
		l.Color = a.cor
		l.Range = 10 * g
		l.Brightness = 2
		l.Parent = corpo
		if M.qualidade > 1 then
			local e = emissor(corpo, a.particula, a.cor, 0.7 * g, 2, 0.4)
			e.Rate = 30 * g
			e.SpreadAngle = Vector2.new(25, 25)
		end
		table.insert(voando, { p = corpo, o = d.o, fim = fim, t0 = os.clock() + (i - 1) * 0.02, dur = math.max(0.05, alvo.t), a = a, modo = modo, g = g, ori = ori })
	end
	som(SOM.lancar, d.o, 0.35, 1.2 + rng:NextNumber() * 0.3)
end

-- generic big area effects by attribute
local AREA = {}
local function circuloMagico(p, raio0, dur)
	if not IMG.ef_circulo then return end
	local base = parte(V(raio0 * 2.3, 0.1, raio0 * 2.3), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, nil, CF(p + V(0, 0.35, 0)))
	base.Transparency = 1
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = IMG.ef_circulo
	d.Parent = base
	table.insert(voando, { p = base, gira = true, centro = p + V(0, 0.35, 0), t0 = os.clock(), dur = dur + 0.3, vel = 1.4, plano = true })
	tw(d, dur + 0.3, { Transparency = 0.3 })
	task.delay(dur, function() tw(d, 0.3, { Transparency = 1 }) end)
	sumir(base, dur + 0.35)
end
M.circuloMagico = circuloMagico
local function telegrafo(p, raio0, cor, dur)
	circuloMagico(p, raio0, dur)
	local disco = parte(V(0.2, raio0 * 2, raio0 * 2), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p + V(0, 0.15, 0)) * ANG(0, 0, math.rad(90)))
	disco.Transparency = 0.75
	local runa = parte(V(0.25, raio0 * 0.4, raio0 * 0.4), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p + V(0, 0.2, 0)) * ANG(0, 0, math.rad(90)))
	runa.Transparency = 0.4
	tw(runa, dur, { Size = V(0.25, raio0 * 2, raio0 * 2), Transparency = 0.8 }, Enum.EasingStyle.Linear)
	sumir(disco, dur + 0.1)
	sumir(runa, dur + 0.1)
end
function AREA.pilar(p, r, a, ticks)
	local col = parte(V(r * 1.1, 2, r * 1.1), a.cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p) * ANG(0, 0, math.rad(90)))
	col.Size = V(2, r * 1.1, r * 1.1)
	col.Transparency = 0.2
	tw(col, 0.25, { Size = V(r * 3.5, r * 1.1, r * 1.1), CFrame = CF(p + V(0, r * 1.75, 0)) * ANG(0, 0, math.rad(90)) })
	task.delay(0.25, function() tw(col, 0.5, { Transparency = 1, Size = V(r * 4, r * 0.3, r * 0.3) }) end)
	sumir(col, 0.8)
	explodir(p + V(0, 2, 0), a.particula, a.cor2, 30, 3, 20)
	anel(p + V(0, 0.3, 0), a.cor2, r * 0.5, r * 2.4, 0.5)
end
function AREA.espinhos(p, r, a)
	local mat = (a.id == "gelo" or a.id == "cristal") and Enum.Material.Glass or (a.id == "terra" and Enum.Material.Slate or Enum.Material.Neon)
	for i = 1, n(10) do
		local ang = i / 10 * math.pi * 2 + rng:NextNumber() * 0.4
		local d = rng:NextNumber(0.2, 1) * r
		local h = rng:NextNumber(4, 9) * (r / 12)
		local base = p + V(math.cos(ang) * d, 0, math.sin(ang) * d)
		local w = parte(V(1.6, 0.2, 1.6), a.cor, mat, nil, CF(base) * ANG(rng:NextNumber(-0.4, 0.4), ang, rng:NextNumber(-0.4, 0.4)))
		if mat == Enum.Material.Glass then w.Transparency = 0.25 end
		tw(w, 0.18, { Size = V(1.6, h, 1.6), CFrame = w.CFrame * CF(0, h / 2, 0) }, Enum.EasingStyle.Back)
		task.delay(0.9, function() tw(w, 0.4, { Transparency = 1, Size = V(0.4, h * 0.3, 0.4) }) end)
		sumir(w, 1.4)
	end
	explodir(p + V(0, 1, 0), a.particula, a.cor2, 24, 2.4, 16)
	anel(p + V(0, 0.3, 0), a.cor, r * 0.3, r * 2.2, 0.45)
end
function AREA.raios(p, r, a, ticks)
	for i = 1, n(3) do
		local q = p + V(rng:NextNumber(-r, r) * 0.6, 0, rng:NextNumber(-r, r) * 0.6)
		raio(q + V(rng:NextNumber(-6, 6), 60, rng:NextNumber(-6, 6)), q, a.cor, 0.7, 0.3)
		raio(q + V(0, 50, 0), q, a.cor2, 0.3, 0.2)
	end
	onda(p, a.cor2, 2, r * 1.6, 0.3)
	luz(p + V(0, 6, 0), a.cor, r * 2, 6, 0.35)
end
function AREA.redemoinho(p, r, a, ticks, intervalo)
	local dur = (ticks or 1) * (intervalo or 0.5) + 0.4
	for k = 1, 5 do
		local rr = r * (0.3 + k * 0.17)
		local ring = parte(V(0.6, rr * 2, rr * 2), k % 2 == 0 and a.cor or a.cor2, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p + V(0, k * r * 0.35, 0)) * ANG(0, 0, math.rad(90)))
		ring.Transparency = 0.6
		table.insert(voando, { p = ring, gira = true, centro = p + V(0, k * r * 0.35, 0), t0 = os.clock(), dur = dur, vel = 6 + k })
		task.delay(dur - 0.3, function() tw(ring, 0.3, { Transparency = 1 }) end)
		sumir(ring, dur)
	end
	explodir(p + V(0, r * 0.6, 0), a.particula, a.cor2, 30, 2.5, 12)
end
function AREA.cupula(p, r, a)
	local b = parte(V(2, 2, 2), a.cor, Enum.Material.ForceField, Enum.PartType.Ball, CF(p))
	tw(b, 0.3, { Size = V(r * 2.2, r * 2.2, r * 2.2) })
	task.delay(0.45, function() tw(b, 0.25, { Size = V(1, 1, 1), Transparency = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end)
	sumir(b, 0.8)
	local nucleo0 = parte(V(3, 3, 3), a.cor2, Enum.Material.Neon, Enum.PartType.Ball, CF(p + V(0, 2, 0)))
	tw(nucleo0, 0.7, { Size = V(0.2, 0.2, 0.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	sumir(nucleo0, 0.75)
	anel(p + V(0, 0.3, 0), a.cor2, r * 2.2, r * 0.4, 0.6)
	explodir(p, a.particula, a.cor, 26, 2, 14)
end
function AREA.chuva(p, r, a)
	for i = 1, n(7) do
		local alvo = p + V(rng:NextNumber(-r, r) * 0.7, 0, rng:NextNumber(-r, r) * 0.7)
		local corpo = (CORPO[a.forma] or CORPO.esfera)(a, 0.9)
		local o = alvo + V(rng:NextNumber(-8, 8), 45, rng:NextNumber(-8, 8))
		corpo.CFrame = CF(o, alvo)
		table.insert(voando, { p = corpo, o = o, fim = alvo, t0 = os.clock() + i * 0.03, dur = 0.35, a = a, g = 0.7, ori = CF(o, alvo), semImpacto = i % 2 == 0 })
	end
end
function AREA.vinhas(p, r, a)
	for i = 1, n(8) do
		local ang = i / 8 * math.pi * 2
		local base = p + V(math.cos(ang) * r * 0.8, 0, math.sin(ang) * r * 0.8)
		local h = r * 0.9
		local v = parte(V(0.9, 0.9, 0.2), a.cor, Enum.Material.Grass, nil, CF(base, p + V(0, h, 0)))
		tw(v, 0.3, { Size = V(0.9, 0.9, (p + V(0, h, 0) - base).Magnitude), CFrame = CF(base:Lerp(p + V(0, h, 0), 0.5), p + V(0, h, 0)) }, Enum.EasingStyle.Back)
		task.delay(1.2, function() tw(v, 0.4, { Transparency = 1 }) end)
		sumir(v, 1.7)
		local flor = parte(V(1.2, 1.2, 1.2), a.cor2, Enum.Material.Neon, Enum.PartType.Ball, CF(p + V(0, h, 0)))
		flor.Transparency = 0.2
		tw(flor, 1.2, { Transparency = 1 })
		sumir(flor, 1.3)
	end
	explodir(p, "petalas", a.cor2, 26, 1, 10)
end
function AREA.correntes(p, r, a)
	for i = 1, n(8) do
		local ang = i / 8 * math.pi * 2
		local base = p + V(math.cos(ang) * r, 0, math.sin(ang) * r)
		local topo = p + V(0, r * 0.8, 0)
		local L = (topo - base).Magnitude
		local elos = math.floor(L / 1.6)
		for k = 0, elos do
			local pos = base:Lerp(topo, k / elos)
			local elo = parte(V(0.35, 1.4, 0.9), a.cor, Enum.Material.Metal, nil, CF(pos, topo) * ANG(0, 0, k % 2 == 0 and 0 or math.rad(90)))
			elo.Transparency = 1
			task.delay(k * 0.015, function() elo.Transparency = 0 end)
			task.delay(1.4, function() tw(elo, 0.3, { Transparency = 1 }) end)
			sumir(elo, 1.8)
		end
	end
	anel(p + V(0, 0.3, 0), a.cor2, r * 2.2, r * 1.6, 0.6)
end
function AREA.relogio(p, r, a)
	local disco = parte(V(0.3, r * 2, r * 2), a.cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p + V(0, 0.4, 0)) * ANG(0, 0, math.rad(90)))
	disco.Transparency = 0.7
	for i = 1, 12 do
		local ang = i / 12 * math.pi * 2
		local mk = parte(V(0.4, 0.4, 1.6), a.cor2, Enum.Material.Neon, nil, CF(p + V(math.cos(ang) * r * 0.85, 0.6, math.sin(ang) * r * 0.85), p + V(0, 0.6, 0)))
		tw(mk, 1.2, { Transparency = 1 })
		sumir(mk, 1.3)
	end
	local ponteiro = parte(V(0.6, 0.5, r * 0.8), a.cor2, Enum.Material.Neon, nil, CF(p + V(0, 0.8, 0)) * CF(0, 0, -r * 0.4))
	table.insert(voando, { p = ponteiro, gira = true, centro = p + V(0, 0.8, 0), t0 = os.clock(), dur = 1.2, vel = -5, ponteiro = r * 0.4 })
	tw(disco, 1.3, { Transparency = 1 })
	sumir(disco, 1.4)
	sumir(ponteiro, 1.3)
	onda(p, a.cor2, 1, r * 2.4, 0.5)
end
-- a huge thing falls from the sky (sun, boulder, fist, sphere, sword)
function AREA.queda(p, r, a)
	local tam = r * 0.7
	local corpo
	if a.id == "terra" then
		corpo = parte(V(tam, tam * 1.2, tam), a.cor, Enum.Material.Slate)
	elseif a.id == "antimagia" or a.id == "luz" then
		corpo = parte(V(tam * 0.18, tam * 0.5, tam * 1.6), a.id == "luz" and a.cor or Color3.fromRGB(20, 20, 24), a.id == "luz" and Enum.Material.Neon or Enum.Material.Metal)
	else
		corpo = parte(V(tam, tam, tam), a.cor, Enum.Material.Neon, Enum.PartType.Ball)
		local casca = parte(V(tam * 1.4, tam * 1.4, tam * 1.4), a.cor2, Enum.Material.Neon, Enum.PartType.Ball)
		casca.Transparency = 0.6
		acoplar(corpo, casca, CF())
	end
	local o = p + V(-r * 0.6, r * 4 + 30, r * 0.3)
	corpo.CFrame = CF(o, p)
	local l = Instance.new("PointLight")
	l.Color = a.cor
	l.Range = 40
	l.Brightness = 3
	l.Parent = corpo
	if M.qualidade > 1 then
		local e = emissor(corpo, a.particula, a.cor2, tam * 0.4, 4, 0.8)
		e.Rate = 50
	end
	table.insert(voando, { p = corpo, o = o, fim = p, t0 = os.clock(), dur = 0.55, a = a, g = 2.2, ori = CF(o, p), grande = r })
end

-- the attribute decides the look of its area spells: { normal, suprema }
local ESTILO = {
	fogo = { "pilar", "queda" }, agua = { "pilar", "queda" }, vento = { "redemoinho", "redemoinho" },
	terra = { "espinhos", "queda" }, plantas = { "vinhas", "vinhas" }, relampago = { "raios", "raios" },
	gelo = { "espinhos", "espinhos" }, cristal = { "chuva", "espinhos" }, correntes = { "correntes", "correntes" },
	luz = { "raios", "queda" }, trevas = { "cupula", "queda" }, espelhos = { "chuva", "chuva" },
	mercurio = { "chuva", "chuva" }, espacial = { "cupula", "cupula" }, gravidade = { "cupula", "queda" },
	sangue = { "pilar", "pilar" }, tempo = { "relogio", "relogio" }, antimagia = { "queda", "queda" },
}
M.ESTILO = ESTILO

function MAGIA.area(d, a, m)
	local suprema = d.s == 4
	local estilo = ESTILO[a.id] or { "pilar", "queda" }
	local nome = estilo[suprema and 2 or 1]
	telegrafo(d.p, d.raio, a.cor, d.atraso)
	if suprema then
		local ch = d.c
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			onda(hrp.Position, a.cor, 2, 16, 0.6)
			explodir(hrp.Position, a.particula, a.cor2, 40, 2, 18)
		end
	end
	for k = 1, d.ticks or 1 do
		local quando = (d.atraso or 0.5) + (k - 1) * (d.intervalo or 0.5)
		if nome == "queda" then quando = math.max(0, quando - 0.55) end
		if nome == "redemoinho" and k > 1 then break end
		task.delay(quando, function()
			AREA[nome](d.p, d.raio, a, d.ticks, d.intervalo)
			if nome ~= "queda" then
				M.tremer(suprema and 0.6 or 0.25, d.p)
				som(SOM.impacto, d.p, suprema and 0.9 or 0.5, 0.6)
			end
		end)
	end
end

function MAGIA.aura(d, a, m)
	local ch = d.c
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	for k = 1, d.ticks or 1 do
		task.delay(0.25 + (k - 1) * (d.intervalo or 0.5), function()
			local p = hrp.Position - V(0, 2.5, 0)
			anel(p, a.cor, 4, d.raio * 2, 0.45, 0.5)
			anel(p + V(0, 1.5, 0), a.cor2, 2, d.raio * 1.6, 0.4, 0.3)
			onda(hrp.Position, a.cor, 3, d.raio * 0.9, 0.35, Enum.Material.ForceField)
			explodir(hrp.Position, a.particula, a.cor2, 22, 1.6, d.raio)
			if a.id == "tempo" then AREA.relogio(p, d.raio, a) end
			M.tremer(d.s == 4 and 0.5 or 0.2, p)
		end)
	end
end

function MAGIA.linha(d, a, m)
	local fim = d.o + d.d * d.comp
	local meio = d.o:Lerp(fim, 0.5)
	if a.id == "terra" or a.id == "gelo" or a.id == "cristal" then
		for i = 1, n(9) do
			local q = d.o + d.d * (d.comp * i / 9)
			local w = parte(V(2, 0.2, 2), a.cor, a.id == "terra" and Enum.Material.Slate or Enum.Material.Glass, nil, CF(q - V(0, 2, 0)) * ANG(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)))
			task.delay(i * 0.03, function()
				tw(w, 0.15, { Size = V(2, 5 + rng:NextNumber() * 3, 2) }, Enum.EasingStyle.Back)
				task.delay(0.8, function() tw(w, 0.3, { Transparency = 1 }) end)
			end)
			sumir(w, 1.4)
		end
	elseif a.id == "relampago" then
		raio(d.o, fim, a.cor, 0.8, 0.3)
		raio(d.o, fim, a.cor2, 0.4, 0.25)
	elseif a.id == "correntes" or a.id == "agua" then
		for i = 0, 16 do
			local q = d.o + d.d * (d.comp * i / 16) + V(0, math.sin(i / 16 * math.pi) * 3, 0)
			local s = parte(a.id == "agua" and V(1.6, 1.6, 1.6) or V(0.4, 1.3, 0.9), a.cor, a.id == "agua" and Enum.Material.Glass or Enum.Material.Metal, a.id == "agua" and Enum.PartType.Ball or nil, CF(q, q + d.d) * ANG(0, 0, i % 2 * math.rad(90)))
			s.Transparency = 1
			task.delay(i * 0.012, function() s.Transparency = a.id == "agua" and 0.3 or 0 end)
			task.delay(0.45, function() tw(s, 0.25, { Transparency = 1 }) end)
			sumir(s, 0.8)
		end
	else
		-- a crescent slash wave
		local corte = parte(V(d.larg, 0.4, 2.5), a.cor, Enum.Material.Neon, nil, CF(d.o, fim))
		corte.Transparency = 0.1
		local fio = parte(V(d.larg * 0.8, 0.3, 1.2), a.cor2, Enum.Material.Neon, nil, CF(d.o, fim) * CF(0, 0, -0.9))
		table.insert(voando, { p = corte, o = d.o, fim = fim, t0 = os.clock(), dur = 0.25, a = a, g = 1, ori = CF(d.o, fim), semImpacto = true })
		table.insert(voando, { p = fio, o = d.o + d.d * 0.9, fim = fim + d.d * 0.9, t0 = os.clock(), dur = 0.25, a = a, g = 1, ori = CF(d.o, fim), semImpacto = true })
	end
	local base = parte(V(d.larg, 0.25, d.comp), a.cor, Enum.Material.Neon, nil, CF(meio - V(0, 2.3, 0), fim - V(0, 2.3, 0)))
	base.Transparency = 0.55
	tw(base, 0.5, { Transparency = 1 })
	sumir(base, 0.55)
	explodir(meio, a.particula, a.cor2, 20, 1.5, 10)
	M.tremer(0.2, meio)
	som(SOM.estocada, d.o, 0.5, 0.9)
end

function MAGIA.investida(d, a, m)
	local fim = d.o + d.d * d.dist
	for i = 0, n(6) do
		local q = d.o:Lerp(fim, i / 6)
		local fant = parte(V(2, 5, 1.2), a.cor, Enum.Material.Neon, nil, CF(q, q + d.d))
		fant.Transparency = 0.5
		tw(fant, 0.4 + i * 0.03, { Transparency = 1, Size = V(0.5, 4, 0.5) })
		sumir(fant, 0.5 + i * 0.03)
	end
	if a.id == "relampago" then raio(d.o, fim, a.cor, 0.6, 0.3) end
	local rastro0 = parte(V(1.2, 1.2, d.dist), a.cor2, Enum.Material.Neon, nil, CF(d.o:Lerp(fim, 0.5), fim))
	rastro0.Transparency = 0.3
	tw(rastro0, 0.35, { Transparency = 1, Size = V(0.1, 0.1, d.dist) })
	sumir(rastro0, 0.4)
	explodir(fim, a.particula, a.cor, 20, 1.6, 14)
	som(SOM.estocada, d.o, 0.6, 1.1)
	if d.c == plr.Character and M.aoInvestida then M.aoInvestida(d.d, d.dist) end
end

local escudos = {}
function MAGIA.escudo(d, a, m)
	local ch = d.c
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	if escudos[ch] then escudos[ch]:Destroy() end
	local b = parte(V(1, 1, 1), a.cor, Enum.Material.ForceField, Enum.PartType.Ball, hrp.CFrame)
	b.Anchored = false
	b.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = hrp
	w.Part1 = b
	w.Parent = b
	tw(b, 0.25, { Size = V(9, 9, 9) }, Enum.EasingStyle.Back)
	escudos[ch] = b
	sumir(b, d.dur or 6)
	explodir(hrp.Position, a.particula, a.cor2, 24, 1.4, 10)
	som(SOM.ping, hrp.Position, 0.5, 0.6)
end

function MAGIA.cura(d, a, m)
	local ch = d.c
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local p = hrp.Position - V(0, 2.5, 0)
	local cor = Color3.fromRGB(120, 255, 150)
	anel(p, cor, 2, math.max(10, d.raio * 2), 0.6, 0.4)
	anel(p + V(0, 0.6, 0), a.cor2, 2, math.max(8, d.raio * 1.5), 0.5, 0.3)
	local col = parte(V(9, 1, 9), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(p) * ANG(0, 0, math.rad(90)))
	col.Size = V(1, 7, 7)
	col.Transparency = 0.5
	tw(col, 0.6, { Size = V(14, 4, 4), CFrame = CF(p + V(0, 7, 0)) * ANG(0, 0, math.rad(90)), Transparency = 1 })
	sumir(col, 0.65)
	explodir(hrp.Position, "brilho", cor, 30, 1.2, 8)
	som(SOM.ping, hrp.Position, 0.5, 1.3)
end

function MAGIA.teleporte(d, a, m)
	local b = parte(V(7, 7, 7), a.cor, Enum.Material.Neon, Enum.PartType.Ball, CF(d.o))
	b.Transparency = 0.3
	tw(b, 0.25, { Size = V(0.2, 0.2, 0.2) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	sumir(b, 0.3)
	local linha = parte(V(0.6, 0.6, (d.p - d.o).Magnitude), a.cor2, Enum.Material.Neon, nil, CF(d.o:Lerp(d.p, 0.5), d.p))
	tw(linha, 0.3, { Transparency = 1, Size = V(0.1, 0.1, (d.p - d.o).Magnitude) })
	sumir(linha, 0.35)
	task.delay(0.15, function()
		impacto(a, d.p - V(0, 2, 0), 1.4)
		anel(d.p - V(0, 3, 0), a.cor, 2, d.raio * 2.2, 0.4)
	end)
end

-- the grimoire flies to the front and glows while casting
local function abrirGrimorio(ch, t)
	if ch then abrindo[ch] = os.clock() + (t or 0.6) end
end
M.abrirGrimorio = abrirGrimorio

-- ------------------------------------------------------------------ the server's effect messages
local TOCAR = {}
function TOCAR.magia(d)
	local a = C.atributo(d.a)
	if not a then return end
	local m = a.magias[d.s]
	abrirGrimorio(d.c, d.s == 4 and 1.2 or 0.6)
	if d.c and d.c ~= plr.Character then animar(d.c, d.s == 4 and "cheer" or "point", 1.6) end
	if MAGIA[d.tipo] then MAGIA[d.tipo](d, a, m) end
end
-- a white flash on the enemy that was hit
local function piscar(m)
	if not m or not m.Parent then return end
	local h = m:FindFirstChild("Acerto")
	if not h then
		h = Instance.new("Highlight")
		h.Name = "Acerto"
		h.FillColor = Color3.fromRGB(255, 255, 255)
		h.OutlineTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = m
	end
	h.FillTransparency = 0.25
	tw(h, 0.18, { FillTransparency = 1 })
end
M.piscar = piscar
function TOCAR.dano(d)
	if d.m then piscar(d.m) end
	if d.guarda then d.texto = "🛡 " .. tostring(d.v) d.tipo = "bloqueio" end
	if not M.mostrarDano and d.tipo ~= "jogador" then return end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - d.p).Magnitude > 140 then return end
	local a = parte(V(0.2, 0.2, 0.2), Color3.new(0, 0, 0), Enum.Material.Neon, nil, CF(d.p + V(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))))
	a.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(0, d.crit and 120 or 90, 0, d.crit and 50 or 36)
	g.AlwaysOnTop = true
	g.Adornee = a
	g.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 0)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextStrokeTransparency = 0.2
	local cor = Color3.fromRGB(255, 255, 255)
	if d.crit then cor = Color3.fromRGB(255, 220, 60) end
	if d.tipo == "jogador" then cor = Color3.fromRGB(255, 80, 80) end
	if d.tipo == "cura" then cor = Color3.fromRGB(110, 255, 140) end
	if d.tipo == "esquiva" then cor = Color3.fromRGB(140, 230, 255) end
	if d.tipo == "bloqueio" then cor = Color3.fromRGB(255, 230, 120) end
	if d.tipo == "finalize" then cor = Color3.fromRGB(255, 70, 60) end
	t.TextColor3 = cor
	t.Text = d.texto or ((d.tipo == "cura" and "+" or "") .. tostring(d.v) .. (d.crit and "!" or ""))
	t.Parent = g
	tw(a, 0.9, { CFrame = a.CFrame * CF(0, 4, 0) })
	tw(t, 0.9, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	sumir(a, 1)
end
function TOCAR.aviso(d)
	local cor = Color3.fromRGB(255, 50, 40)
	local y = d.p + V(0, 0.25, 0)
	if d.forma == "linha" then
		local fim = d.p + d.d * d.comp
		local r = parte(V(d.larg, 0.2, d.comp), cor, Enum.Material.Neon, nil, CF(d.p:Lerp(fim, 0.5) + V(0, 0.3, 0), fim + V(0, 0.3, 0)))
		r.Transparency = 0.65
		local enche = parte(V(d.larg, 0.25, 0.2), cor, Enum.Material.Neon, nil, CF(d.p + V(0, 0.32, 0), fim + V(0, 0.32, 0)))
		enche.Transparency = 0.4
		tw(enche, d.dur, { Size = V(d.larg, 0.25, d.comp), CFrame = CF(d.p:Lerp(fim, 0.5) + V(0, 0.32, 0), fim + V(0, 0.32, 0)) }, Enum.EasingStyle.Linear)
		sumir(r, d.dur + 0.05)
		sumir(enche, d.dur + 0.05)
		return
	end
	local disco = parte(V(0.2, d.raio * 2, d.raio * 2), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(y) * ANG(0, 0, math.rad(90)))
	disco.Transparency = 0.7
	local borda = parte(V(0.22, d.raio * 2 + 0.6, d.raio * 2 + 0.6), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(y - V(0, 0.02, 0)) * ANG(0, 0, math.rad(90)))
	borda.Transparency = 0.45
	local enche = parte(V(0.25, 0.5, 0.5), cor, Enum.Material.Neon, Enum.PartType.Cylinder, CF(y + V(0, 0.03, 0)) * ANG(0, 0, math.rad(90)))
	enche.Transparency = 0.45
	tw(enche, d.dur, { Size = V(0.25, d.raio * 2, d.raio * 2) }, Enum.EasingStyle.Linear)
	local seguro
	if d.forma == "anel" then
		seguro = parte(V(0.3, d.dentro * 2, d.dentro * 2), Color3.fromRGB(80, 255, 140), Enum.Material.Neon, Enum.PartType.Cylinder, CF(y + V(0, 0.06, 0)) * ANG(0, 0, math.rad(90)))
		seguro.Transparency = 0.6
		sumir(seguro, d.dur + 0.05)
	end
	sumir(disco, d.dur + 0.05)
	sumir(borda, d.dur + 0.05)
	sumir(enche, d.dur + 0.05)
end
function TOCAR.combo(d)
	local ch = d.c
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	if ch ~= plr.Character then animar(ch, d.n == 3 and "lunge" or "slash", 1.5) end
	local cor = d.anti and Color3.fromRGB(200, 30, 40) or Color3.fromRGB(255, 250, 235)
	local frente = hrp.CFrame * CF(0, 0.3, -3.5)
	local arco = parte(V(d.n == 3 and 9 or 6.5, 0.25, 1.4), cor, Enum.Material.Neon, nil, frente * ANG(0, 0, (d.n == 2 and -0.6 or 0.6)))
	arco.Transparency = 0.15
	tw(arco, 0.22, { Transparency = 1, Size = V(d.n == 3 and 11 or 8, 0.05, 2.2), CFrame = frente * CF(0, 0, -1.5) * ANG(0, 0, (d.n == 2 and -0.6 or 0.6)) })
	sumir(arco, 0.25)
	if d.acertou then
		explodir(frente.Position, "brilho", cor, d.n == 3 and 18 or 8, 1, 14)
		if ch == plr.Character then M.tremer(d.n == 3 and 0.35 or 0.12) end
	end
	som(d.n == 3 and SOM.estocada or SOM.corte, hrp.Position, 0.5, 0.9 + d.n * 0.1)
end
-- the heavy attack: power gathers, then the ground breaks in front
function TOCAR.pesado(d)
	local ch = d.c
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local cor = Color3.fromRGB(255, 170, 70)
	if d.fase == "carga" then
		if hrp then
			anel(hrp.Position - V(0, 2.6, 0), cor, 14, 3, 0.35, 0.3)
			explodir(hrp.Position, "faisca", cor, 14, 0.8, 6)
		end
		if ch and ch ~= plr.Character then animar(ch, "lunge", 0.9) end
		return
	end
	local p = d.p - V(0, 2.4, 0)
	anel(p, cor, 4, 26, 0.45, 0.6)
	onda(p + V(0, 1, 0), Color3.fromRGB(255, 230, 180), 2, 14, 0.25)
	explodir(p, "poeira", Color3.fromRGB(150, 130, 100), 26, 2.6, 16)
	for i = 1, n(6) do
		local a = i / 6 * math.pi * 2
		local w = parte(V(1.4, 0.3, 1.4), Color3.fromRGB(120, 110, 95), Enum.Material.Slate, nil, CF(p + V(math.cos(a) * 4, 0, math.sin(a) * 4)) * ANG(rng:NextNumber(-0.5, 0.5), a, 0))
		tw(w, 0.15, { Size = V(1.4, 3.5, 1.4) }, Enum.EasingStyle.Back)
		task.delay(0.6, function() tw(w, 0.3, { Transparency = 1 }) end)
		sumir(w, 1)
	end
	luz(p, cor, 22, 4, 0.3)
	M.tremer(d.acertou and 0.6 or 0.35, p)
	som(SOM.impacto, p, 0.9, 0.55)
end
-- a corrupted knight raises his guard: a shield of red light in front of him
function TOCAR.guarda(d)
	local m = d.m
	local r = m and m:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local e = parte(V(4, 5, 0.3), Color3.fromRGB(255, 80, 70), Enum.Material.ForceField, nil, r.CFrame * CF(0, 0.5, -2))
	e.Anchored = false
	e.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = r
	w.Part1 = e
	w.Parent = e
	tw(e, d.dur or 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	sumir(e, (d.dur or 1.4) + 0.1)
end
function TOCAR.esquiva(d)
	local hrp = d.c and d.c:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local f = parte(V(2, 5, 1), Color3.fromRGB(180, 230, 255), Enum.Material.Neon, nil, hrp.CFrame)
	f.Transparency = 0.5
	tw(f, 0.35, { Transparency = 1, Size = V(0.5, 4, 0.2) })
	sumir(f, 0.4)
	explodir(hrp.Position - V(0, 2, 0), "fumaca", Color3.fromRGB(220, 230, 240), 10, 1.5, 6)
end
function TOCAR.bloqueio(d)
	local hrp = d.c and d.c:FindFirstChild("HumanoidRootPart")
	if hrp then explodir(hrp.Position + hrp.CFrame.LookVector * 2, "brilho", Color3.fromRGB(255, 230, 150), 10, 0.8, 12) end
end
function TOCAR.bloqueioPerfeito(d)
	onda(d.p, Color3.fromRGB(255, 255, 255), 2, 16, 0.3)
	luz(d.p, Color3.fromRGB(255, 240, 200), 30, 8, 0.3)
	explodir(d.p, "brilho", Color3.fromRGB(255, 230, 120), 30, 1.4, 22)
	if d.c == plr.Character then M.tremer(0.4) end
	som(SOM.ping, d.p, 0.8, 1.6)
end
function TOCAR.escudoFim(d)
	local ch = d.c
	if ch and escudos[ch] then
		local b = escudos[ch]
		escudos[ch] = nil
		tw(b, 0.2, { Size = V(12, 12, 12), Transparency = 1 })
		sumir(b, 0.25)
	end
end
function TOCAR.projetilInimigo(d)
	local p = parte(V(1.6, 1.6, 1.6), d.cor, Enum.Material.Neon, Enum.PartType.Ball, CF(d.o))
	rastro(p, d.cor, 1.2, 0.3)
	table.insert(voando, { p = p, o = d.o, fim = d.p, t0 = os.clock(), dur = d.t, a = { cor = d.cor, cor2 = d.cor, particula = "sombra", id = "inimigo" }, g = 0.8, ori = CF(d.o, d.p) })
end
function TOCAR.pedra(d)
	local p = parte(V(6, 5, 6), Color3.fromRGB(100, 100, 92), Enum.Material.Slate, nil, CF(d.o))
	table.insert(voando, { p = p, o = d.o, fim = d.p, t0 = os.clock(), dur = d.t, a = { cor = Color3.fromRGB(150, 130, 100), cor2 = Color3.fromRGB(120, 255, 170), particula = "poeira", id = "terra" }, g = 1.8, ori = CF(d.o, d.p), modo = "gira", arco = 14 })
end
function TOCAR.tremor(d)
	anel(d.p + V(0, 0.3, 0), Color3.fromRGB(160, 140, 110), 4, d.raio * 2.2, 0.5, 0.8)
	explodir(d.p, "poeira", Color3.fromRGB(150, 130, 100), 30, 3, 16)
	M.tremer(0.7, d.p)
	som(SOM.impacto, d.p, 1, 0.5)
end
function TOCAR.onda(d)
	anel(d.p + V(0, 0.5, 0), Color3.fromRGB(120, 255, 170), 20, d.raio * 2.1, 0.45, 1.5)
	M.tremer(0.5, d.p)
end
function TOCAR.morte(d)
	-- the body falls over and fades
	if d.m and d.m.Parent then
		local piv = d.m:GetPivot()
		local queda = piv * CF(0, -1.5, 0) * ANG(0, 0, math.rad(80))
		for _, p in ipairs(d.m:GetDescendants()) do
			if p:IsA("BasePart") then
				local rel = piv:ToObjectSpace(p.CFrame)
				tw(p, 0.9, { CFrame = queda * rel, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
	end
	onda(d.p, d.cor, 1, d.chefe and 30 or 8, d.chefe and 1 or 0.4)
	explodir(d.p, "brilho", d.cor, d.chefe and 80 or 20, d.chefe and 3 or 1.2, d.chefe and 30 or 12)
	explodir(d.p, "fumaca", Color3.fromRGB(60, 60, 70), 10, 3, 4)
	luz(d.p, d.cor, d.chefe and 60 or 14, 5, d.chefe and 1.2 or 0.5)
	if d.chefe then M.tremer(1, d.p) end
end
function TOCAR.nivel(d)
	local hrp = d.c and d.c:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local ouro = Color3.fromRGB(255, 215, 110)
	local col = parte(V(30, 5, 5), ouro, Enum.Material.Neon, Enum.PartType.Cylinder, CF(hrp.Position + V(0, 10, 0)) * ANG(0, 0, math.rad(90)))
	col.Transparency = 0.4
	tw(col, 1, { Transparency = 1, Size = V(40, 0.5, 0.5) })
	sumir(col, 1.05)
	for k = 0, 2 do task.delay(k * 0.15, function() anel(hrp.Position - V(0, 2.8, 0), ouro, 2, 18, 0.7, 0.3) end) end
	explodir(hrp.Position, "brilho", ouro, 50, 1.4, 16)
	quadro(hrp.Position + V(0, 3, 0), IMG.ef_pilar, 16, 1.1)
	som(SOM.ping, hrp.Position, 0.9, 1.5)
end
TOCAR.promocao = TOCAR.nivel
function TOCAR.chefeFase(d)
	M.tremer(0.8, d.p)
	onda(d.p, Color3.fromRGB(120, 255, 170), 6, 50, 0.8)
end
function TOCAR.obelisco(d)
	if d.plr ~= plr then return end
	local col = parte(V(200, 6, 6), Color3.fromRGB(120, 220, 255), Enum.Material.Neon, Enum.PartType.Cylinder, CF(d.p + V(0, 100, 0)) * ANG(0, 0, math.rad(90)))
	col.Transparency = 0.3
	tw(col, 1.5, { Transparency = 1, Size = V(200, 1, 1) })
	sumir(col, 1.6)
	explodir(d.p, "brilho", Color3.fromRGB(150, 230, 255), 40, 1.5, 14)
	if M.aoObelisco then M.aoObelisco(d.id) end
end
function TOCAR.teleObelisco(d)
	onda(d.p, Color3.fromRGB(120, 220, 255), 8, 1, 0.4)
	explodir(d.p, "brilho", Color3.fromRGB(150, 230, 255), 30, 1.2, 12)
end
function TOCAR.despertarAnti(d)
	local hrp = d.c and d.c:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	onda(hrp.Position, Color3.fromRGB(15, 15, 18), 2, 40, 1.2, Enum.Material.Neon)
	onda(hrp.Position, Color3.fromRGB(200, 20, 30), 1, 30, 0.9)
	explodir(hrp.Position, "sombra", Color3.fromRGB(20, 20, 24), 60, 4, 20)
	M.tremer(1, hrp.Position)
end
function TOCAR.postura(d)
	local hrp = d.c and d.c:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local cor = d.anti and Color3.fromRGB(200, 20, 30) or Color3.fromRGB(255, 230, 150)
	onda(hrp.Position, cor, 2, 14, 0.4)
	explodir(hrp.Position, d.anti and "sombra" or "brilho", cor, 30, 2, 14)
end

function M.tocar(nome, d)
	local f = TOCAR[nome]
	if not f then return end
	local ok, err = pcall(f, d or {})
	if not ok then warn("efeito " .. tostring(nome) .. ": " .. tostring(err)) end
end
M.TOCAR = TOCAR

-- ------------------------------------------------------------------ every frame
local function passoVoando(agora0)
	for i = #voando, 1, -1 do
		local v = voando[i]
		if not v.p.Parent then
			table.remove(voando, i)
		elseif v.gira then
			local k = agora0 - v.t0
			if k > v.dur then table.remove(voando, i) else
				local rot = ANG(0, k * v.vel, 0)
				if v.ponteiro then v.p.CFrame = CF(v.centro) * rot * CF(0, 0, -v.ponteiro)
				elseif v.plano then v.p.CFrame = CF(v.centro) * rot
				else v.p.CFrame = CF(v.centro) * rot * ANG(0, 0, math.rad(90)) end
			end
		elseif agora0 >= v.t0 then
			local k = math.clamp((agora0 - v.t0) / v.dur, 0, 1)
			local pos = v.o:Lerp(v.fim, k)
			if v.arco then pos = pos + V(0, math.sin(k * math.pi) * v.arco, 0) end
			local cf = CF(pos) * (v.ori - v.ori.Position)
			if v.modo == "gira" then cf = cf * ANG(k * 9, k * 6, 0) end
			if v.modo == "raio" and rng:NextNumber() < 0.6 then
				raio(pos, pos + V(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3)), v.a.cor, 0.25, 0.08)
			end
			if v.modo == "corrente" then
				local ultimo = v.ultimo or v.o
				if (pos - ultimo).Magnitude > 1.5 then
					local elo = parte(V(0.35, 1.2, 0.9), v.a.cor, Enum.Material.Metal, nil, CF(ultimo:Lerp(pos, 0.5), pos) * ANG(0, 0, (v.elos or 0) % 2 * math.rad(90)))
					v.elos = (v.elos or 0) + 1
					sumir(elo, 0.6)
					v.ultimo = pos
				end
			end
			v.p.CFrame = cf
			if k >= 1 then
				table.remove(voando, i)
				if v.grande then
					impacto(v.a, v.fim, 3)
					AREA.pilar(v.fim, v.grande, v.a)
					anel(v.fim + V(0, 0.4, 0), v.a.cor2, 4, v.grande * 2.6, 0.7, 0.8)
					M.tremer(0.9, v.fim)
					som(SOM.impacto, v.fim, 1, 0.4)
				elseif not v.semImpacto then
					impacto(v.a, v.fim, v.g)
				end
				v.p:Destroy()
			end
		end
	end
end

local function passoGrimorios(agora0)
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local j = hrp and hrp:FindFirstChild("GrimorioJunta")
		if j then
			local fase = (p.UserId % 7)
			local bob = CF(0, math.sin(agora0 * 2.2 + fase) * 0.22, 0) * ANG(math.sin(agora0 * 1.3 + fase) * 0.08, math.sin(agora0 * 0.9) * 0.15, 0)
			local ab = abrindo[ch]
			if ab and ab > agora0 then
				j.Transform = CF(-2.2, 0.1, -2.3) * ANG(0, math.rad(75), 0) * ANG(0, 0, math.sin(agora0 * 20) * 0.03)
			else
				abrindo[ch] = nil
				j.Transform = bob
			end
		end
	end
end

local function passoCriaturas(agora0)
	local pastaI = workspace:FindFirstChild("Inimigos")
	local cam = workspace.CurrentCamera
	if not pastaI or not cam then return end
	for _, m in ipairs(pastaI:GetChildren()) do
		local forma = m:GetAttribute("Forma")
		local root = (forma == "lobo" or forma == "javali" or forma == "golem") and m:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - cam.CFrame.Position).Magnitude < 160 then
			local v = root.AssemblyLinearVelocity
			local vel = V(v.X, 0, v.Z).Magnitude
			local amp = math.clamp(vel / 14, 0, 1) * (forma == "golem" and 0.45 or 0.75)
			local freq = forma == "golem" and 4 or 11
			local ataque = m:GetAttribute("Ataque")
			local desde = ataque and (workspace:GetServerTimeNow() - ataque) or 99
			for _, j in ipairs(root:GetChildren()) do
				if j:IsA("Motor6D") then
					local nome = j.Name
					if nome:sub(1, 1) == "P" then
						local fase = (nome == "P1" or nome == "P4") and 0 or math.pi
						j.Transform = ANG(math.sin(agora0 * freq + fase) * amp, 0, 0)
					elseif nome == "Cauda" then
						j.Transform = ANG(0.4 + math.sin(agora0 * 6) * 0.2, math.sin(agora0 * 8) * 0.4, 0)
					elseif nome == "BE" or nome == "BD" then
						local lado = nome == "BE" and 1 or -1
						local golpe = 0
						if desde < 1.5 then golpe = desde < 1.0 and -2.6 * math.min(1, desde / 0.6) or -2.6 * (1 - (desde - 1.0) / 0.5) end
						j.Transform = ANG(golpe + math.sin(agora0 * freq + (lado > 0 and math.pi or 0)) * amp, 0, 0)
					end
				end
			end
		end
	end
end

-- ------------------------------------------------------------------ weather
local chuva = nil
local function clima()
	local c = workspace:GetAttribute("Clima") or "limpo"
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local nuvens = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local alvo = { limpo = { 0.3, 1.0, 0.5 }, nublado = { 0.34, 1.8, 0.85 }, chuva = { 0.4, 2.4, 0.95 }, neblina = { 0.55, 3.6, 0.7 }, tempestade = { 0.45, 2.8, 1 } }
	local v = alvo[c] or alvo.limpo
	if atm then tw(atm, 6, { Density = v[1], Haze = v[2] }) end
	if nuvens then pcall(function() tw(nuvens, 6, { Cover = v[3], Density = c == "tempestade" and 0.85 or 0.45 }) end) end
	if chuva then
		chuva.Enabled = (c == "chuva" or c == "tempestade") and M.qualidade > 1
		chuva.Rate = c == "tempestade" and 900 or 500
	end
end

-- ------------------------------------------------------------------ the hour: light colours of dawn, day, dusk, night
-- { hour, ambient, outdoor ambient, brightness, colour tint, atmosphere colour, atmosphere decay }
local PALETA = {
	{ 0, { 70, 80, 112 }, { 78, 90, 128 }, 1.1, { 200, 215, 255 }, { 70, 85, 120 }, { 40, 50, 90 } },
	{ 5, { 82, 86, 118 }, { 92, 98, 135 }, 1.2, { 210, 215, 255 }, { 95, 105, 140 }, { 60, 60, 100 } },
	{ 6.5, { 150, 120, 108 }, { 175, 140, 125 }, 1.9, { 255, 214, 178 }, { 255, 190, 150 }, { 190, 110, 90 } },
	{ 8.5, { 130, 126, 130 }, { 152, 150, 156 }, 2.4, { 255, 248, 238 }, { 195, 212, 235 }, { 105, 115, 150 } },
	{ 16.5, { 130, 126, 130 }, { 152, 150, 156 }, 2.4, { 255, 248, 238 }, { 195, 212, 235 }, { 105, 115, 150 } },
	{ 18.5, { 152, 118, 104 }, { 178, 136, 118 }, 1.9, { 255, 205, 165 }, { 255, 170, 120 }, { 200, 100, 80 } },
	{ 20, { 88, 86, 120 }, { 98, 98, 138 }, 1.3, { 215, 210, 255 }, { 110, 100, 150 }, { 60, 55, 100 } },
	{ 24, { 70, 80, 112 }, { 78, 90, 128 }, 1.1, { 200, 215, 255 }, { 70, 85, 120 }, { 40, 50, 90 } },
}
local function rgb(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local function corDaHora(h)
	for i = 1, #PALETA - 1 do
		local a, b = PALETA[i], PALETA[i + 1]
		if h >= a[1] and h <= b[1] then
			local f = (h - a[1]) / math.max(0.001, b[1] - a[1])
			local r = {}
			for k = 2, 7 do
				if k == 4 then r[k] = a[k] + (b[k] - a[k]) * f else r[k] = rgb(a[k]):Lerp(rgb(b[k]), f) end
			end
			return r
		end
	end
	return nil
end
local proxRaio = 0
function M.ambiente()
	local t0 = workspace:GetAttribute("DiaInicio")
	if not t0 then return end
	local h = C.hora(workspace:GetServerTimeNow() - t0)
	Lighting.ClockTime = h
	local r = corDaHora(h)
	if not r then return end
	local c = workspace:GetAttribute("Clima") or "limpo"
	local escuro = (c == "tempestade" and 0.55) or ((c == "chuva" or c == "nublado") and 0.8) or 1
	Lighting.Ambient = r[2]
	Lighting.OutdoorAmbient = r[3]
	Lighting.Brightness = r[4] * escuro
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then cc.TintColor = escuro < 1 and r[5]:Lerp(Color3.fromRGB(190, 200, 215), 1 - escuro) or r[5] end
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		atm.Color = r[6]
		atm.Decay = r[7]
	end
	M.noite = h < 5.5 or h > 19.5
	-- storms: lightning far away, a flash and thunder
	if c == "tempestade" and os.clock() > proxRaio then
		proxRaio = os.clock() + rng:NextNumber(5, 13)
		local cam = workspace.CurrentCamera
		if cam then
			local a = rng:NextNumber() * math.pi * 2
			local p = cam.CFrame.Position + V(math.cos(a) * 220, 0, math.sin(a) * 220)
			raio(p + V(0, 260, 0), p, Color3.fromRGB(220, 230, 255), 3, 0.35)
			if cc then
				local b0 = cc.Brightness
				cc.Brightness = b0 + 0.35
				task.delay(0.12, function() cc.Brightness = b0 end)
			end
			task.delay(rng:NextNumber(0.6, 1.6), function() som(SOM.impacto, cam.CFrame.Position, 0.9, 0.25) end)
		end
	end
end

-- ------------------------------------------------------------------ wind: the plants near the camera sway
local balanco = {} -- [model] = { base, phase, amplitude }
local listaVento = {}
local function amplitude(nome)
	if nome:find("Grass") or nome:find("Plant") or nome:find("Flower") or nome:find("SweetFlag") or nome:find("Fern") then return 0.07 end
	if nome:find("Bush") then return 0.025 end
	if nome:find("Tree") then return 0.012 end
	return nil
end
function M.passoVento(t) return M._passoVento(t) end
function M.atualizarVento()
	listaVento = {}
	local mundo = workspace:FindFirstChild("Mundo")
	local cam = workspace.CurrentCamera
	if not mundo or not cam or M.qualidade == 1 then return end
	local limite = M.qualidade == 3 and 160 or 80
	local perto = {}
	for _, g in ipairs({ "Nature", "Plant" }) do
		local f = mundo:FindFirstChild(g)
		for _, m in ipairs(f and f:GetChildren() or {}) do
			if m:IsA("Model") then
				local info = balanco[m]
				if not info then
					local amp = amplitude(m.Name)
					if amp then
						info = { base = m:GetPivot(), fase = rng:NextNumber() * 6, amp = amp }
						balanco[m] = info
					end
				end
				if info then
					local d = (info.base.Position - cam.CFrame.Position).Magnitude
					if d < 110 then table.insert(perto, { m, d }) end
				end
			end
		end
	end
	table.sort(perto, function(a, b) return a[2] < b[2] end)
	for i = 1, math.min(limite, #perto) do listaVento[i] = perto[i][1] end
end
local function passoVento(t)
	M.ultimoVento = t
	for _, m in ipairs(listaVento) do
		local info = balanco[m]
		if info and m.Parent then
			local a = info.amp
			m:PivotTo(info.base * ANG(math.sin(t * 1.3 + info.fase) * a * 0.6, 0, math.sin(t * 1.7 + info.fase) * a))
		end
	end
end

function M.iniciar(opts)
	opts = opts or {}
	pasta = Instance.new("Folder")
	pasta.Name = "EfeitosLocais"
	pasta.Parent = workspace
	-- rain follows the camera
	local nuvem = parte(V(90, 1, 90), Color3.new(1, 1, 1), Enum.Material.Neon)
	nuvem.Transparency = 1
	chuva = Instance.new("ParticleEmitter")
	chuva.Texture = TEX.brilho
	chuva.Color = ColorSequence.new(Color3.fromRGB(200, 215, 235))
	chuva.LightEmission = 0.3
	chuva.Size = NumberSequence.new(0.18)
	chuva.Squash = NumberSequence.new(3)
	chuva.Transparency = NumberSequence.new(0.35)
	chuva.Speed = NumberRange.new(70, 80)
	chuva.Lifetime = NumberRange.new(0.6, 0.7)
	chuva.Rate = 500
	chuva.EmissionDirection = Enum.NormalId.Bottom
	chuva.Enabled = false
	chuva.Parent = nuvem
	workspace:GetAttributeChangedSignal("Clima"):Connect(clima)
	clima()
	-- pollen by day, fireflies at night (a few particles around the camera)
	local ar = parte(V(70, 30, 70), Color3.new(1, 1, 1), Enum.Material.Neon)
	ar.Transparency = 1
	M.ar = ar
	local function ambiente0(nome, cor, tam, vel)
		local e = Instance.new("ParticleEmitter")
		e.Name = nome
		e.Texture = TEX.brilho
		e.Color = ColorSequence.new(cor)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, tam), NumberSequenceKeypoint.new(0.8, tam), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(4, 7)
		e.Speed = NumberRange.new(0.5, vel)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = 0
		pcall(function() e.WindAffectsDrag = true e.Drag = 1 end)
		e.Parent = ar
		return e
	end
	M.polen = ambiente0("Polen", Color3.fromRGB(255, 245, 200), 0.25, 1.5)
	M.vagalumes = ambiente0("Vagalumes", Color3.fromRGB(200, 255, 120), 0.35, 1)
	local acumVento, acumLista, acumHora = 0, 99, 99
	RunService:BindToRenderStep("MagicEraEfeitos", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local agora0 = os.clock()
		passoVoando(agora0)
		passoGrimorios(agora0)
		passoCriaturas(agora0)
		acumHora = acumHora + dt
		if acumHora > 0.25 then
			acumHora = 0
			pcall(M.ambiente)
			local q = M.qualidade
			M.polen.Rate = (q > 1 and not M.noite) and (q == 3 and 10 or 5) or 0
			M.vagalumes.Rate = (q > 1 and M.noite) and (q == 3 and 14 or 7) or 0
		end
		acumLista = acumLista + dt
		if acumLista > 3 then
			acumLista = 0
			pcall(M.atualizarVento)
		end
		acumVento = acumVento + dt
		if acumVento > (M.qualidade == 3 and 1 / 30 or 1 / 15) then
			acumVento = 0
			passoVento(agora0)
		end
		local cam = workspace.CurrentCamera
		if cam then
			nuvem.CFrame = CF(cam.CFrame.Position + V(0, 35, 0))
			ar.CFrame = CF(cam.CFrame.Position + V(0, 4, 0))
			if tremor > 0.01 then
				local k = tremor
				cam.CFrame = cam.CFrame * ANG(rng:NextNumber(-1, 1) * 0.02 * k, rng:NextNumber(-1, 1) * 0.02 * k, rng:NextNumber(-1, 1) * 0.015 * k)
				tremor = tremor * math.max(0, 1 - dt * 7)
			end
		end
	end)
end

M._passoVento = passoVento
-- Low / Medium / High: shadows, wind, ambient particles, rain, effect particles
function M.definirQualidade(q)
	M.qualidade = q
	pcall(function()
		Lighting.GlobalShadows = q > 1
		Lighting.ShadowSoftness = q == 3 and 0.35 or 0.6
	end)
	clima()
	if q == 1 then listaVento = {} end
end

return M
