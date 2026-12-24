-- Guerreiras Estelares: K-Pop vs Demônios — server (ServerScriptService).
-- Players are K-pop warriors: pick a form (Luz / Estrela / Sombra) in the hub, fight the
-- demon waves in the ruined neon city, fill the energy bar, TRANSFORM, use the Ultimate and
-- beat the Demônio Supremo on wave 5. Stars buy upgrades. Progress is saved.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")

local G = require(ReplicatedStorage:WaitForChild("Guerreiras"))
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local rng = Random.new()
local function now() return workspace:GetServerTimeNow() end

local store = nil
pcall(function() store = DataStoreService:GetDataStore("GuerreirasEstelares_v1") end)

-- ---------------------------------------------------------------- remotes
local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
Remotes.Parent = ReplicatedStorage
local function remote(cls, name)
	local r = Instance.new(cls)
	r.Name = name
	r.Parent = Remotes
	return r
end
local Habilidade = remote("RemoteEvent", "Habilidade") -- (name, lookVector, extra)
local Transformar = remote("RemoteEvent", "Transformar")
local EscolherForma = remote("RemoteEvent", "EscolherForma")
local Melhorar = remote("RemoteFunction", "Melhorar")
local Efeito = remote("RemoteEvent", "Efeito") -- to clients: (kind, data)
local Aviso = remote("RemoteEvent", "Aviso") -- to a client: (text, colour)
local Fala = remote("RemoteEvent", "Fala") -- boss lines: (who, text)
local ResgatarMissao = remote("RemoteFunction", "ResgatarMissao") -- (index)
local ResgatarDiaria = remote("RemoteFunction", "ResgatarDiaria")
local Evoluir = remote("RemoteFunction", "Evoluir") -- (form)
local Configurar = remote("RemoteEvent", "Configurar") -- (key, value)
local ResgatarPrincipal = remote("RemoteFunction", "ResgatarPrincipal")
local ComprarBau = remote("RemoteFunction", "ComprarBau")
local Aura = remote("RemoteFunction", "Aura") -- (id): buy or equip
local Passe = remote("RemoteFunction", "Passe") -- ("resgatar", level, "free"|"prem") / ("premium")
local Teleportar = remote("RemoteEvent", "Teleportar") -- (destination)
local AbrirPainel = remote("RemoteEvent", "AbrirPainel") -- to a client: (panel)
local MarketplaceService = game:GetService("MarketplaceService")
local rankingFolder = Instance.new("Folder")
rankingFolder.Name = "Ranking"
rankingFolder.Parent = ReplicatedStorage
local rankingValue = Instance.new("StringValue")
rankingValue.Name = "Global"
rankingValue.Parent = rankingFolder

local function fx(kind, data) Efeito:FireAllClients(kind, data) end
local function aviso(plr, msg, col) if plr and plr.Parent then Aviso:FireClient(plr, msg, col) end end
local function avisoTodos(msg, col) Aviso:FireAllClients(msg, col) end

-- ---------------------------------------------------------------- lighting: red moon night
Lighting.ClockTime = 0.2
Lighting.Brightness = 1.4
Lighting.Ambient = rgb(70, 40, 90)
Lighting.OutdoorAmbient = rgb(90, 60, 120)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.8
pcall(function() Lighting.Technology = Enum.Technology.Future end)
local function lfx(cls, props)
	local e = Instance.new(cls)
	for k, v in pairs(props) do e[k] = v end
	e.Parent = Lighting
	return e
end
lfx("Atmosphere", { Density = 0.32, Offset = 0.1, Color = rgb(170, 90, 170), Decay = rgb(90, 30, 90), Glare = 0.3, Haze = 1.8 })
lfx("BloomEffect", { Intensity = 1.1, Size = 32, Threshold = 0.85 })
lfx("ColorCorrectionEffect", { Saturation = 0.2, Contrast = 0.1, TintColor = rgb(255, 235, 255) })
do
	local sky = Instance.new("Sky")
	sky.StarCount = 3000
	sky.CelestialBodiesShown = false
	sky.Parent = Lighting
end

-- ---------------------------------------------------------------- map helpers
local map = Instance.new("Folder")
map.Name = "Mapa"
map.Parent = workspace
local NEON, SP, METAL, GLASS = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Glass
local SLATE, ROCK, WOOD = Enum.Material.Slate, Enum.Material.Rock, Enum.Material.Wood
local function part(p)
	local o = Instance.new(p.Wedge and "WedgePart" or "Part")
	o.Anchored = true
	o.TopSurface = Enum.SurfaceType.Smooth
	o.BottomSurface = Enum.SurfaceType.Smooth
	if p.Shape then o.Shape = p.Shape end
	for k, v in pairs(p) do
		if k ~= "Parent" and k ~= "Shape" and k ~= "Wedge" then o[k] = v end
	end
	o.Parent = p.Parent or map
	return o
end
local DECAL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local function box(size, cf, col, mat, extra)
	local t = { Size = size, CFrame = cf, Color = col, Material = mat or SLATE }
	if extra then for k, v in pairs(extra) do t[k] = v end end
	return part(t)
end
local function deco(size, cf, col, mat) return box(size, cf, col, mat, DECAL) end
local function ring(cf, dia, th, col, parent)
	-- a flat glowing ring on the ground (made of 24 short segments)
	local n = 24
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local seg = dia * math.pi / n * 1.08
		part({ Size = V(seg, 0.06, th), CFrame = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, dia / 2), Color = col, Material = NEON, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = parent })
	end
end
local function textOn(p, face, text, col, ppS)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppS or 20
	g.LightInfluence = 0
	g.Brightness = 2
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.RichText = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = col
	t.TextStrokeTransparency = 0.3
	t.Parent = g
	return t
end
local function light(p, col, range, bright)
	local l = Instance.new("PointLight")
	l.Color = col
	l.Range = range
	l.Brightness = bright
	l.Parent = p
	return l
end

-- ---------------------------------------------------------------- the ground
-- hub (south, safe): z from -300 to -140; arena (north): z from -140 to 220
local HUB_Z = -220
local ARENA_C = V(0, 0, 40)
local ARENA_R = 170
box(V(700, 2, 700), CFrame.new(0, -1, 0), rgb(44, 36, 56), SLATE)
-- arena floor: darker cracked stone with glowing cracks and magic circles
box(V(360, 0.2, 360), CFrame.new(ARENA_C.X, 0.1, ARENA_C.Z), rgb(32, 26, 42), SLATE)
for k = 1, 40 do
	local a = k * 2.399
	local r = 20 + (k * 37 % 140)
	local p = ARENA_C + V(math.cos(a) * r, 0, math.sin(a) * r)
	deco(V(0.5, 0.05, 6 + k % 9), CFrame.new(p.X, 0.22, p.Z) * CFrame.Angles(0, a * 1.7, 0), Color3.fromHSV(0.8 + (k % 5) * 0.02, 0.8, 1), NEON)
end
ring(CFrame.new(ARENA_C.X, 0.25, ARENA_C.Z), 120, 1, rgb(200, 90, 255))
ring(CFrame.new(ARENA_C.X, 0.25, ARENA_C.Z), 100, 0.6, rgb(255, 80, 180))
ring(CFrame.new(ARENA_C.X, 0.25, ARENA_C.Z), 40, 0.6, rgb(120, 90, 255))
for k = 0, 5 do
	local a = k / 6 * math.pi * 2
	deco(V(1, 0.05, 100), CFrame.new(ARENA_C.X, 0.24, ARENA_C.Z) * CFrame.Angles(0, a, 0), rgb(170, 80, 255), NEON)
end

-- ---------------------------------------------------------------- ruined city around the arena
local CITY_COLS = { rgb(40, 34, 54), rgb(52, 42, 66), rgb(34, 30, 46) }
for k = 0, 35 do
	local a = k / 36 * math.pi * 2
	local r = ARENA_R + 30 + (k % 3) * 18
	local p = ARENA_C + V(math.cos(a) * r, 0, math.sin(a) * r)
	if p.Z > -150 then
		local h = 40 + (k * 53 % 90)
		local w = 26 + (k % 4) * 5
		local cf = CFrame.lookAt(V(p.X, h / 2, p.Z), V(ARENA_C.X, h / 2, ARENA_C.Z))
		box(V(w, h, w), cf, CITY_COLS[k % 3 + 1], SLATE)
		-- broken top
		box(V(w * 0.6, 8, w * 0.5), cf * CFrame.new(-w * 0.15, h / 2 + 3, 0) * CFrame.Angles(0, 0, 0.3), CITY_COLS[(k + 1) % 3 + 1], SLATE)
		-- glowing windows and cracks facing the arena
		for y = 8, h - 6, 7 do
			for x = -w / 2 + 4, w / 2 - 4, 6 do
				if (x * 13 + y * 7 + k) % 5 ~= 0 then
					deco(V(2.4, 3, 0.2), cf * CFrame.new(x, y - h / 2, -w / 2 - 0.1), Color3.fromHSV(0.78 + ((x + y) % 4) * 0.03, 0.6, (x + y + k) % 3 == 0 and 1 or 0.45), NEON)
				end
			end
		end
		deco(V(0.6, h * 0.7, 0.3), cf * CFrame.new(w * 0.2, -h * 0.1, -w / 2 - 0.2) * CFrame.Angles(0, 0, 0.25), rgb(255, 60, 160), NEON)
	end
end
-- torii gates and stone lanterns inside the arena
local function torii(cf, s)
	local red = rgb(200, 30, 50)
	for _, x in ipairs({ -1, 1 }) do
		box(V(2.2, 26, 2.2) * s, cf * CFrame.new(x * 9 * s, 13 * s, 0), red, WOOD)
		box(V(3, 1.2, 3) * s, cf * CFrame.new(x * 9 * s, 0.6 * s, 0), rgb(30, 26, 30), ROCK)
	end
	box(V(26, 1.8, 3) * s, cf * CFrame.new(0, 26 * s, 0), rgb(30, 22, 26), WOOD)
	box(V(23, 1.4, 2.4) * s, cf * CFrame.new(0, 24.6 * s, 0), red, WOOD)
	box(V(22, 1.2, 1.6) * s, cf * CFrame.new(0, 20 * s, 0), red, WOOD)
	local plaque = box(V(3.4, 3.6, 0.5) * s, cf * CFrame.new(0, 22.2 * s, -0.4), rgb(20, 16, 24), WOOD)
	textOn(plaque, Enum.NormalId.Front, "鬼", rgb(255, 80, 120), 10)
end
torii(CFrame.new(0, 0, -120), 1.2)
torii(CFrame.new(-110, 0, 60) * CFrame.Angles(0, math.rad(70), 0), 1)
torii(CFrame.new(110, 0, 60) * CFrame.Angles(0, math.rad(-70), 0), 1)
for _, p in ipairs({ V(-40, 0, -100), V(40, 0, -100), V(-130, 0, -20), V(130, 0, -20), V(-90, 0, 150), V(90, 0, 150) }) do
	box(V(3, 1, 3), CFrame.new(p.X, 0.5, p.Z), rgb(70, 66, 76), ROCK)
	box(V(1.4, 4, 1.4), CFrame.new(p.X, 3, p.Z), rgb(70, 66, 76), ROCK)
	local lamp = box(V(2.6, 2.2, 2.6), CFrame.new(p.X, 6.1, p.Z), rgb(255, 120, 200), NEON)
	light(lamp, rgb(255, 110, 200), 26, 2)
	box(V(3.6, 0.8, 3.6), CFrame.new(p.X, 7.6, p.Z), rgb(60, 56, 66), ROCK)
end
-- rubble
for k = 1, 30 do
	local a = k * 1.93
	local r = 40 + (k * 29 % 120)
	local p = ARENA_C + V(math.cos(a) * r, 0, math.sin(a) * r)
	local s = 1.5 + (k % 4)
	box(V(s * 1.6, s, s * 1.2), CFrame.new(p.X, s / 2, p.Z) * CFrame.Angles(0.2 * (k % 3), a, 0.15 * (k % 2)), rgb(60, 54, 70), ROCK)
end
-- purple cherry trees around the arena edge
local function tree(x, z, sc)
	part({ Shape = Enum.PartType.Cylinder, Size = V(10 * sc, 1.5 * sc, 1.5 * sc), CFrame = CFrame.new(x, 5 * sc, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(50, 32, 40), Material = WOOD })
	for k = 1, 6 do
		local a = k * 1.05
		local r = (k % 2 == 0) and 3.2 or 2.3
		part({ Shape = Enum.PartType.Ball, Size = V(6.5, 6.5, 6.5) * sc * (0.8 + (k % 3) * 0.15), Position = V(x + math.cos(a) * r * sc, (10.5 + (k % 3) * 1.2) * sc, z + math.sin(a) * r * sc), Color = ({ rgb(220, 110, 255), rgb(255, 120, 210), rgb(190, 120, 255) })[k % 3 + 1], Material = SP, CanCollide = false, CastShadow = false })
	end
end
for k = 0, 13 do
	local a = k / 14 * math.pi * 2
	local p = ARENA_C + V(math.cos(a) * (ARENA_R + 6), 0, math.sin(a) * (ARENA_R + 6))
	if p.Z > -130 then tree(p.X, p.Z, 1.1) end
end
-- the red moon
do
	local moon = part({ Shape = Enum.PartType.Ball, Size = V(260, 260, 260), Position = V(160, 330, 820), Color = rgb(255, 60, 70), Material = NEON, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local _ = moon
	part({ Shape = Enum.PartType.Ball, Size = V(300, 300, 300), Position = V(160, 330, 830), Color = rgb(255, 60, 120), Material = NEON, Transparency = 0.85, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
end
-- floating embers over the arena, falling petals in the hub, fire braziers by the throne
local function emissor(size, cf, props)
	local p = part({ Size = size, CFrame = cf, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Name = "Emissor" })
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = p
	return p, pe
end
emissor(V(340, 1, 340), CFrame.new(ARENA_C.X, 1, ARENA_C.Z), {
	Texture = G.TEX.brilho, Color = ColorSequence.new(rgb(255, 120, 80), rgb(255, 60, 200)), LightEmission = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	Speed = NumberRange.new(2, 6), Lifetime = NumberRange.new(5, 9), Rate = 45, Acceleration = V(0.6, 1.2, 0.3),
	EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30),
})
emissor(V(150, 1, 120), CFrame.new(0, 45, HUB_Z), {
	Texture = G.TEX.brilho, Color = ColorSequence.new(rgb(255, 170, 230), rgb(220, 140, 255)), LightEmission = 0.6,
	Size = NumberSequence.new(0.35), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	Speed = NumberRange.new(2, 4), Lifetime = NumberRange.new(10, 14), Rate = 22, Acceleration = V(1.5, -1.6, 0.5),
	EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(40, 40), RotSpeed = NumberRange.new(-90, 90),
})
for _, x in ipairs({ -40, -24, 24, 40 }) do
	local z = 150
	box(V(5, 14, 5), CFrame.new(x, 7, z), rgb(40, 30, 46), ROCK)
	box(V(7, 2, 7), CFrame.new(x, 15, z), rgb(30, 22, 34), METAL)
	local fire, _ = emissor(V(4, 1, 4), CFrame.new(x, 16.5, z), {
		Texture = G.TEX.fogo, Color = ColorSequence.new(rgb(255, 80, 200), rgb(140, 40, 255)), LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 0.5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		Speed = NumberRange.new(6, 10), Lifetime = NumberRange.new(0.6, 1.1), Rate = 40, EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(15, 15), RotSpeed = NumberRange.new(-120, 120),
	})
	local l = light(fire, rgb(255, 80, 220), 30, 3)
	l.Name = "Chama"
end

-- demon portals (where the minions come from)
local PORTAIS = {}
for k, a in ipairs({ 20, 70, 110, 160 }) do
	local ang = math.rad(a)
	local p = ARENA_C + V(math.cos(ang) * (ARENA_R - 15), 0, math.sin(ang) * (ARENA_R - 15))
	local cf = CFrame.lookAt(V(p.X, 9, p.Z), V(ARENA_C.X, 9, ARENA_C.Z))
	local disc = part({ Shape = Enum.PartType.Cylinder, Size = V(0.6, 16, 16), CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = rgb(60, 0, 80), Material = NEON, Transparency = 0.25, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Name = "Portal" })
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.4, 18, 18), CFrame = cf * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, math.rad(90), 0), Color = rgb(255, 40, 120), Material = NEON, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	box(V(20, 1.5, 4), cf * CFrame.new(0, -8.6, 0), rgb(50, 44, 60), ROCK)
	light(disc, rgb(255, 50, 150), 30, 3)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = G.TEX.fumaca
	pe.Color = ColorSequence.new(rgb(140, 0, 160), rgb(40, 0, 60))
	pe.LightEmission = 0.6
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new(1, 3)
	pe.Lifetime = NumberRange.new(1.5, 2.5)
	pe.Rate = 12
	pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Parent = disc
	PORTAIS[k] = (cf * CFrame.new(0, 0, -6)).Position * V(1, 0, 1)
end

-- ---------------------------------------------------------------- the hub (safe): form pedestals and the transformation stage
local FORM_PEDESTAIS = {}
do
	box(V(150, 1, 120), CFrame.new(0, 0.5, HUB_Z), rgb(40, 32, 56), Enum.Material.Marble)
	ring(CFrame.new(0, 1.05, HUB_Z), 110, 1, rgb(200, 100, 255))
	-- entrance arch to the arena
	for _, x in ipairs({ -1, 1 }) do
		box(V(4, 34, 4), CFrame.new(x * 26, 17, -150), rgb(30, 26, 40), METAL)
		deco(V(4.2, 34, 0.4), CFrame.new(x * 26, 17, -152.1), rgb(255, 90, 220), NEON)
	end
	local sign = box(V(56, 9, 2), CFrame.new(0, 34, -150), rgb(16, 10, 28), SP)
	textOn(sign, Enum.NormalId.Back, "⭐ GUERREIRAS ESTELARES ⭐", rgb(255, 150, 240), 12)
	textOn(sign, Enum.NormalId.Front, "⚔️ ARENA DOS DEMÔNIOS ⚔️", rgb(255, 90, 110), 12)
	-- magic barrier: demons cannot pass, players can
	local barrier = box(V(52, 30, 1), CFrame.new(0, 15, -150), rgb(200, 120, 255), Enum.Material.ForceField, { Transparency = 0.6, CanCollide = false, Name = "Barreira" })
	local _ = barrier
	-- side walls of the hub
	for _, x in ipairs({ -1, 1 }) do
		box(V(2, 10, 120), CFrame.new(x * 75, 5, HUB_Z), rgb(30, 26, 40), METAL)
		deco(V(2.2, 0.6, 120), CFrame.new(x * 75, 10.2, HUB_Z), rgb(255, 90, 220), NEON)
	end
	box(V(150, 10, 2), CFrame.new(0, 5, HUB_Z - 60), rgb(30, 26, 40), METAL)
	-- the big transformation stage
	local SC = CFrame.new(0, 1, HUB_Z - 30)
	part({ Shape = Enum.PartType.Cylinder, Size = V(2, 34, 34), CFrame = SC * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(30, 24, 44), Material = METAL })
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.3, 35, 35), CFrame = SC * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(200, 100, 255), Material = NEON, CanCollide = false })
	part({ Shape = Enum.PartType.Cylinder, Size = V(2.2, 26, 26), CFrame = SC * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(40, 30, 60), Material = METAL })
	ring(SC * CFrame.new(0, 3.35, 0), 22, 0.6, rgb(255, 200, 90))
	local screen = box(V(60, 26, 1), SC * CFrame.new(0, 20, -20), rgb(16, 10, 30), SP)
	textOn(screen, Enum.NormalId.Back, '<font color="#ff8ae6">✨ TRANSFORMAÇÃO MÁGICA ✨</font>\n<font size="40" color="#ffffff">Acerte os demônios para encher a energia\ne aperte TRANSFORMAR!</font>', rgb(255, 255, 255), 8)
	-- three form pedestals with a hologram warrior sign each
	local xs = { -45, 0, 45 }
	for i, id in ipairs(G.ORDEM_FORMAS) do
		local f = G.FORMAS[id]
		local c = CFrame.new(xs[i], 1, HUB_Z + 10)
		part({ Shape = Enum.PartType.Cylinder, Size = V(2.4, 16, 16), CFrame = c * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(34, 28, 48), Material = METAL })
		local glow = part({ Shape = Enum.PartType.Cylinder, Size = V(0.3, 16.6, 16.6), CFrame = c * CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = f.cor, Material = NEON, CanCollide = false, Name = "PedestalForma" })
		light(glow, f.cor, 24, 2)
		local col = part({ Shape = Enum.PartType.Cylinder, Size = V(14, 7, 7), CFrame = c * CFrame.new(0, 9.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = f.cor, Material = NEON, Transparency = 0.75, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		local _ = col
		local plate = box(V(14, 4, 0.6), c * CFrame.new(0, 19, 0), rgb(16, 10, 30), SP, { CanCollide = false })
		textOn(plate, Enum.NormalId.Back, f.icone .. " " .. string.upper(f.nome), f.cor, 14)
		textOn(plate, Enum.NormalId.Front, f.icone .. " " .. string.upper(f.nome), f.cor, 14)
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Escolher"
		pp.ActionText = "Escolher " .. f.nome
		pp.ObjectText = f.desc
		pp.HoldDuration = 0.4
		pp.MaxActivationDistance = 14
		pp.RequiresLineOfSight = false
		pp.Parent = glow
		FORM_PEDESTAIS[id] = { prompt = pp, pos = c.Position }
	end
	local sp = Instance.new("SpawnLocation")
	sp.Anchored = true
	sp.Size = V(14, 1, 14)
	sp.Position = V(0, 1.1, HUB_Z + 34)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Duration = 0
	sp.Parent = workspace
end
-- ---------------------------------------------------------------- the new map: Cidade Estelar (east)
local CIDADE_C = V(700, 0, -60)
local Cidade = require(script:WaitForChild("MapaCidade")).build({
	V = V, rgb = rgb, part = part, box = box, deco = deco, textOn = textOn, light = light, ring = ring, tree = tree,
	tex = G.TEX, map = map, centro = CIDADE_C,
})
-- a portal to the city inside the hub (east side)
local hubPortal
do
	local f = CFrame.new(62, 9, HUB_Z + 5) * CFrame.Angles(0, math.rad(-90), 0)
	for _, sx in ipairs({ -1, 1 }) do box(V(2, 18, 2), f * CFrame.new(sx * 7, 0, 0), rgb(30, 26, 40), METAL) end
	box(V(16, 2, 2), f * CFrame.new(0, 10, 0), rgb(30, 26, 40), METAL)
	hubPortal = part({ Shape = Enum.PartType.Cylinder, Size = V(0.6, 13, 13), CFrame = f * CFrame.Angles(0, math.rad(90), 0), Color = rgb(120, 200, 255), Material = NEON, Transparency = 0.35, CanCollide = false, Name = "Portal" })
	light(hubPortal, rgb(120, 200, 255), 24, 3)
	local sgn = box(V(16, 3, 0.4), f * CFrame.new(0, 13, 0), rgb(14, 8, 26), SP, { CanCollide = false })
	textOn(sgn, Enum.NormalId.Front, "🏙️ CIDADE ESTELAR", rgb(120, 220, 255), 14)
	textOn(sgn, Enum.NormalId.Back, "🏙️ CIDADE ESTELAR", rgb(120, 220, 255), 14)
end
local DESTINOS = {
	saguao = CFrame.new(0, 5, HUB_Z + 34),
	arena = CFrame.new(0, 5, -128),
	cidade = CFrame.new(Cidade.spawn.Position + V(0, 1, 0)) * CFrame.Angles(0, math.rad(-90), 0),
}

local function inHub(pos) return pos.Z < -150 and math.abs(pos.X) < 200 end
local function inArena(pos) return pos.Z > -152 and (V(pos.X, 0, pos.Z) - ARENA_C).Magnitude < ARENA_R + 40 end

-- ---------------------------------------------------------------- player data
local data = {}
local missionEvent, giveXP, nameTag, setAura -- (defined further down)
local function passePontos(d, n)
	if not d or not n then return end
	local max = G.PASSE.niveis * G.PASSE.pontosPorNivel
	d.passe.pts = math.min(max, d.passe.pts + n)
end
local function load(plr)
	local saved, ok = nil, true
	if store then ok = pcall(function() saved = store:GetAsync("p" .. plr.UserId) end) end
	local d = { moedas = 0, gemas = 0, forca = 0, vida = 0, abates = 0, vitorias = 0, forma = "luz", noSave = not ok,
		evo = {}, missoes = {}, diaUltimo = 0, sequencia = 0, principal = 1, auras = {}, auraEq = "",
		passe = { t = G.PASSE.temporada, pts = 0, premium = false, free = {}, prem = {} },
		stats = { dano = 0, maiorCombo = 0, transformacoes = 0 },
		config = { musica = true, sons = true, tremor = true, qualidade = "alta" } }
	for _, id in ipairs(G.ORDEM_FORMAS) do d.evo[id] = { nivel = 1, xp = 0, estagio = 0 } end
	if type(saved) == "table" then
		d.moedas = tonumber(saved.moedas) or tonumber(saved.estrelas) or 0
		d.gemas = tonumber(saved.gemas) or 0
		if type(saved.evo) == "table" then
			for _, id in ipairs(G.ORDEM_FORMAS) do
				local e = saved.evo[id]
				if type(e) == "table" then
					d.evo[id] = { nivel = math.clamp(math.floor(tonumber(e.nivel) or 1), 1, G.NIVEL_MAX), xp = tonumber(e.xp) or 0, estagio = math.clamp(math.floor(tonumber(e.estagio) or 0), 0, #G.ESTAGIOS - 1) }
				end
			end
		end
		if type(saved.missoes) == "table" then
			for _, m in ipairs(saved.missoes) do
				if type(m) == "table" and G.MISSAO[m.tipo] and tonumber(m.meta) then
					table.insert(d.missoes, { tipo = m.tipo, meta = tonumber(m.meta), prog = tonumber(m.prog) or 0 })
				end
			end
		end
		d.principal = math.clamp(math.floor(tonumber(saved.principal) or 1), 1, #G.PRINCIPAL + 1)
		local sp = saved.passe
		if type(sp) == "table" and tonumber(sp.t) == G.PASSE.temporada then
			d.passe.pts = tonumber(sp.pts) or 0
			d.passe.premium = sp.premium == true
			for _, track in ipairs({ "free", "prem" }) do
				if type(sp[track]) == "table" then for _, n in ipairs(sp[track]) do if tonumber(n) then d.passe[track][tonumber(n)] = true end end end
			end
		end
		if type(saved.auras) == "table" then for _, id in ipairs(saved.auras) do if G.AURA[id] then d.auras[id] = true end end end
		if G.AURA[saved.auraEq] and (saved.auraEq == "" or d.auras[saved.auraEq]) then d.auraEq = saved.auraEq end
		d.diaUltimo = tonumber(saved.diaUltimo) or 0
		d.sequencia = tonumber(saved.sequencia) or 0
		if type(saved.stats) == "table" then
			for k in pairs(d.stats) do d.stats[k] = tonumber(saved.stats[k]) or 0 end
		end
		if type(saved.config) == "table" then
			for k, v in pairs(d.config) do
				if type(saved.config[k]) == type(v) then d.config[k] = saved.config[k] end
			end
		end
		d.forca = math.clamp(math.floor(tonumber(saved.forca) or 0), 0, G.MELHORIAS.forca.max)
		d.vida = math.clamp(math.floor(tonumber(saved.vida) or 0), 0, G.MELHORIAS.vida.max)
		d.abates = tonumber(saved.abates) or 0
		d.vitorias = tonumber(saved.vitorias) or 0
		if G.FORMAS[saved.forma] then d.forma = saved.forma end
	end
	-- runtime state
	d.energia = 0
	d.transfAte = 0
	d.ultUsada = false
	d.cd = {}
	d.bloqueioAte = 0
	d.invulAte = 0
	d.combo = 0
	d.comboT = 0
	return d
end
local function save(plr)
	local d = data[plr]
	if not d or d.noSave or not store then return end
	pcall(function()
		store:SetAsync("p" .. plr.UserId, { moedas = math.floor(d.moedas), gemas = math.floor(d.gemas), forca = d.forca, vida = d.vida, abates = d.abates, vitorias = d.vitorias, forma = d.forma,
			evo = d.evo, missoes = d.missoes, diaUltimo = d.diaUltimo, sequencia = d.sequencia, stats = d.stats, config = d.config,
			passe = { t = d.passe.t, pts = d.passe.pts, premium = d.passe.premium,
				free = (function() local t = {} for n in pairs(d.passe.free) do table.insert(t, n) end return t end)(),
				prem = (function() local t = {} for n in pairs(d.passe.prem) do table.insert(t, n) end return t end)() },
			principal = d.principal, auras = (function() local t = {} for id in pairs(d.auras) do table.insert(t, id) end return t end)(), auraEq = d.auraEq })
	end)
end
local function publish(plr)
	local d = data[plr]
	if not d then return end
	plr:SetAttribute("Forma", d.forma)
	plr:SetAttribute("Energia", d.energia)
	plr:SetAttribute("TransformadaAte", d.transfAte)
	plr:SetAttribute("UltimateUsada", d.ultUsada)
	plr:SetAttribute("Moedas", math.floor(d.moedas))
	plr:SetAttribute("Gemas", math.floor(d.gemas))
	for id, e in pairs(d.evo) do
		plr:SetAttribute("Nivel_" .. id, e.nivel)
		plr:SetAttribute("XP_" .. id, math.floor(e.xp))
		plr:SetAttribute("Estagio_" .. id, e.estagio)
	end
	for i = 1, G.MISSOES_ATIVAS do
		local m = d.missoes[i]
		plr:SetAttribute("Missao" .. i, m and (m.tipo .. "|" .. m.meta .. "|" .. math.floor(math.min(m.prog, m.meta))) or nil)
	end
	plr:SetAttribute("DiariaPronta", d.diariaPronta and (d.sequencia % #G.DIARIAS + 1) or 0)
	plr:SetAttribute("DiariaDia", d.sequencia % #G.DIARIAS + (d.diariaPronta and 1 or 0))
	plr:SetAttribute("Principal", d.principal)
	plr:SetAttribute("PassePts", d.passe.pts)
	plr:SetAttribute("PassePremium", d.passe.premium)
	for _, track in ipairs({ "free", "prem" }) do
		local t = {}
		for n in pairs(d.passe[track]) do table.insert(t, n) end
		table.sort(t)
		plr:SetAttribute("Passe_" .. track, table.concat(t, ","))
	end
	plr:SetAttribute("AuraEq", d.auraEq)
	local own = {}
	for id in pairs(d.auras) do table.insert(own, id) end
	table.sort(own)
	plr:SetAttribute("Auras", table.concat(own, ","))
	plr:SetAttribute("StatDano", math.floor(d.stats.dano))
	plr:SetAttribute("StatCombo", d.stats.maiorCombo)
	plr:SetAttribute("StatTransf", d.stats.transformacoes)
	plr:SetAttribute("StatAbates", d.abates)
	plr:SetAttribute("StatVitorias", d.vitorias)
	for k, v in pairs(d.config) do plr:SetAttribute("Cfg_" .. k, v) end
	if nameTag then pcall(nameTag, plr) end
	plr:SetAttribute("Forca", d.forca)
	plr:SetAttribute("Vida", d.vida)
	plr:SetAttribute("Combo", d.combo)
	if d.vMoedas then d.vMoedas.Value = math.floor(d.moedas) d.vAbates.Value = d.abates d.vVit.Value = d.vitorias end
end
local function transformada(d) return d and now() < d.transfAte end

-- missions: 3 active ones, a new one replaces each claimed one
local function newMission(d)
	local tier = math.clamp(1 + math.floor(d.vitorias / 3), 1, 3)
	local have = {}
	for _, m in ipairs(d.missoes) do have[m.tipo] = true end
	local pool = {}
	for _, def in ipairs(G.MISSOES) do if not have[def.tipo] then table.insert(pool, def) end end
	local def = pool[rng:NextInteger(1, #pool)]
	return { tipo = def.tipo, meta = def.metas[math.min(tier, #def.metas)], prog = 0 }
end
local function fillMissions(d)
	while #d.missoes < G.MISSOES_ATIVAS do table.insert(d.missoes, newMission(d)) end
end
function missionEvent(plr, tipo, amount)
	local d = data[plr]
	if not d then return end
	local changed = false
	for _, m in ipairs(d.missoes) do
		if m.tipo == tipo and m.prog < m.meta then
			local before = m.prog
			if G.MISSAO[tipo].maximo then m.prog = math.max(m.prog, amount) else m.prog = m.prog + amount end
			if before < m.meta and m.prog >= m.meta then
				aviso(plr, "📜 Missão completa! Resgate a recompensa", rgb(255, 220, 90))
			end
			changed = true
		end
	end
	return changed
end
ResgatarMissao.OnServerInvoke = function(plr, i)
	local d = data[plr]
	i = tonumber(i)
	local m = d and i and d.missoes[i]
	if not m or m.prog < m.meta then return false end
	local moedas, gemas = G.recompensaMissao(m.tipo, m.meta)
	d.moedas = d.moedas + moedas
	d.gemas = d.gemas + gemas
	table.remove(d.missoes, i)
	fillMissions(d)
	passePontos(d, G.PASSE_PONTOS.missao)
	aviso(plr, "🎉 +" .. G.formatar(moedas) .. " 🪙  +" .. gemas .. " 💎", rgb(120, 255, 170))
	fx("recompensa", { plr = plr })
	publish(plr)
	return true
end

-- XP and levels of the current warrior
function giveXP(plr, xp)
	local d = data[plr]
	if not d or xp <= 0 then return end
	local e = d.evo[d.forma]
	if e.nivel >= G.NIVEL_MAX then return end
	e.xp = e.xp + xp
	local up = false
	while e.nivel < G.NIVEL_MAX and e.xp >= G.xpParaNivel(e.nivel) do
		e.xp = e.xp - G.xpParaNivel(e.nivel)
		e.nivel = e.nivel + 1
		up = true
	end
	if up then
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		fx("nivel", { plr = plr, nivel = e.nivel, pos = hrp and hrp.Position or V(), cor = G.FORMAS[d.forma].cor })
		local nextStage = G.ESTAGIOS[e.estagio + 2]
		if nextStage and e.nivel == nextStage.nivel then
			aviso(plr, "🌟 " .. G.GUERREIRAS[d.forma].nome .. " pode EVOLUIR para " .. nextStage.nome .. "!", rgb(255, 220, 90))
		end
	end
end
Evoluir.OnServerInvoke = function(plr, id)
	local d = data[plr]
	local e = d and G.FORMAS[id] and d.evo[id]
	if not e then return false, "erro" end
	local nxt = G.ESTAGIOS[e.estagio + 2]
	if not nxt then return false, "max" end
	if e.nivel < nxt.nivel then return false, "nivel" end
	if d.moedas < nxt.moedas then return false, "moedas" end
	if d.gemas < nxt.gemas then return false, "gemas" end
	d.moedas = d.moedas - nxt.moedas
	d.gemas = d.gemas - nxt.gemas
	e.estagio = e.estagio + 1
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	fx("evolucao", { plr = plr, pos = hrp and hrp.Position or V(), cor = G.FORMAS[id].cor, cor2 = G.FORMAS[id].cor2, nome = G.GUERREIRAS[id].nome, estagio = nxt.nome })
	avisoTodos("👑 " .. plr.DisplayName .. " evoluiu a " .. G.GUERREIRAS[id].nome .. " para " .. nxt.nome .. "!", G.FORMAS[id].cor)
	publish(plr)
	save(plr)
	return true
end

-- daily login reward
local function today() return math.floor(os.time() / 86400) end
local function checkDaily(d)
	local t = today()
	if d.diaUltimo == t then
		d.diariaPronta = false
	else
		if d.diaUltimo ~= t - 1 then d.sequencia = 0 end
		d.diariaPronta = true
	end
end
ResgatarDiaria.OnServerInvoke = function(plr)
	local d = data[plr]
	if not d then return false end
	checkDaily(d)
	if not d.diariaPronta then return false end
	local r = G.DIARIAS[d.sequencia % #G.DIARIAS + 1]
	d.moedas = d.moedas + r.moedas
	d.gemas = d.gemas + r.gemas
	d.sequencia = d.sequencia + 1
	d.diaUltimo = today()
	d.diariaPronta = false
	passePontos(d, G.PASSE_PONTOS.diaria)
	aviso(plr, "🎁 Recompensa do dia: +" .. G.formatar(r.moedas) .. " 🪙" .. (r.gemas > 0 and ("  +" .. r.gemas .. " 💎") or ""), rgb(255, 220, 90))
	fx("recompensa", { plr = plr })
	publish(plr)
	save(plr)
	return true
end

-- the main mission chain
ResgatarPrincipal.OnServerInvoke = function(plr)
	local d = data[plr]
	local m = d and G.PRINCIPAL[d.principal]
	if not m or d.vitorias < m.meta then return false end
	d.moedas = d.moedas + m.moedas
	d.gemas = d.gemas + m.gemas
	d.principal = d.principal + 1
	giveXP(plr, m.xp)
	passePontos(d, G.PASSE_PONTOS.principal)
	aviso(plr, "👑 Missão Principal completa! +" .. G.formatar(m.moedas) .. " 🪙 +" .. m.gemas .. " 💎 +" .. m.xp .. " XP", rgb(255, 220, 90))
	fx("recompensa", { plr = plr })
	publish(plr)
	save(plr)
	return true
end

-- the shop: star chest and aura colours
ComprarBau.OnServerInvoke = function(plr)
	local d = data[plr]
	if not d then return false end
	if d.moedas < G.BAU.preco then return false, "moedas" end
	d.moedas = d.moedas - G.BAU.preco
	local roll = rng:NextNumber()
	local premio
	if roll < 0.5 then
		local n = rng:NextInteger(300, 1200)
		d.moedas = d.moedas + n
		premio = "🪙 " .. G.formatar(n) .. " moedas"
	elseif roll < 0.8 then
		local n = rng:NextInteger(200, 600)
		giveXP(plr, n)
		premio = "⭐ " .. n .. " XP"
	else
		local n = rng:NextInteger(2, 12)
		d.gemas = d.gemas + n
		premio = "💎 " .. n .. " gemas"
	end
	fx("recompensa", { plr = plr })
	publish(plr)
	return true, premio
end
Aura.OnServerInvoke = function(plr, id)
	local d = data[plr]
	local a = d and G.AURA[id]
	if not a then return false end
	if id ~= "" and not d.auras[id] then
		if a.passe then return false, "passe" end
		if d.gemas < a.preco then return false, "gemas" end
		d.gemas = d.gemas - a.preco
		d.auras[id] = true
	end
	d.auraEq = id
	if transformada(d) then setAura(plr, true) end
	publish(plr)
	return true
end

-- the season pass
local function darRecompensa(plr, d, r)
	if r.moedas then d.moedas = d.moedas + r.moedas end
	if r.gemas then d.gemas = d.gemas + r.gemas end
	if r.xp then giveXP(plr, r.xp) end
	if r.aura then d.auras[r.aura] = true end
	if r.bau then
		for _ = 1, r.bau do
			local n = rng:NextInteger(300, 1200)
			d.moedas = d.moedas + n
		end
	end
end
Passe.OnServerInvoke = function(plr, acao, nivel, trilha)
	local d = data[plr]
	if not d then return false end
	if acao == "premium" then
		if d.passe.premium then return false, "ja" end
		if d.gemas < G.PASSE.precoGemas then return false, "gemas" end
		d.gemas = d.gemas - G.PASSE.precoGemas
		d.passe.premium = true
		aviso(plr, "👑 PASSE PREMIUM ATIVADO! Pegue as recompensas douradas!", rgb(255, 215, 80))
		fx("recompensa", { plr = plr })
		publish(plr)
		save(plr)
		return true
	elseif acao == "resgatar" then
		nivel = tonumber(nivel)
		local def = nivel and G.PASSE_NIVEIS[nivel]
		if not def or (trilha ~= "free" and trilha ~= "prem") then return false end
		if G.nivelPasse(d.passe.pts) < nivel then return false, "nivel" end
		if trilha == "prem" and not d.passe.premium then return false, "premium" end
		if d.passe[trilha][nivel] then return false, "ja" end
		d.passe[trilha][nivel] = true
		local r = trilha == "free" and def.free or def.prem
		darRecompensa(plr, d, r)
		aviso(plr, "🎫 Passe nível " .. nivel .. ": " .. G.textoRecompensa(r), trilha == "prem" and rgb(255, 215, 80) or rgb(200, 160, 255))
		fx("recompensa", { plr = plr })
		publish(plr)
		return true
	end
	return false
end
local function checkGamePass(plr)
	local id = G.PASSE.gamepassId
	if not id or id <= 0 then return end
	local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, id) end)
	local d = data[plr]
	if ok and owns and d and not d.passe.premium then
		d.passe.premium = true
		publish(plr)
	end
end
pcall(function()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
		if bought and id == G.PASSE.gamepassId then
			local d = data[plr]
			if d then
				d.passe.premium = true
				aviso(plr, "👑 PASSE PREMIUM ATIVADO! Obrigada pelo apoio!", rgb(255, 215, 80))
				publish(plr)
				save(plr)
			end
		end
	end)
end)

-- teleports: menu, hub portal, city portals, the station
local lastTp = {}
local function teleport(plr, dest)
	local cf = DESTINOS[dest]
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not cf or not char or not hum or hum.Health <= 0 then return end
	local t = now()
	if lastTp[plr] and t - lastTp[plr] < 2 then return end
	lastTp[plr] = t
	char:PivotTo(cf * CFrame.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4)))
	fx("teleporte", { plr = plr, destino = dest })
end
Teleportar.OnServerEvent:Connect(function(plr, dest) if type(dest) == "string" then teleport(plr, dest) end end)
local function portalTouch(p, dest)
	p.CanTouch = true
	p.Touched:Connect(function(hitPart)
		local plr = Players:GetPlayerFromCharacter(hitPart.Parent)
		if plr then teleport(plr, dest) end
	end)
end
portalTouch(hubPortal, "cidade")
for _, pt in ipairs(Cidade.portais) do portalTouch(pt.part, pt.destino) end
Cidade.prompts.loja.Triggered:Connect(function(plr) AbrirPainel:FireClient(plr, "loja") end)
Cidade.prompts.camarim.Triggered:Connect(function(plr) AbrirPainel:FireClient(plr, "guerreiras") end)
Cidade.prompts.estacao.Triggered:Connect(function(plr) teleport(plr, "arena") end)
local lastEnsaio = {}
Cidade.prompts.estudio.Triggered:Connect(function(plr)
	local d = data[plr]
	if not d then return end
	local t = now()
	AbrirPainel:FireClient(plr, "dancar")
	if lastEnsaio[plr] and t - lastEnsaio[plr] < 120 then
		aviso(plr, "🎵 Você já ensaiou! Volte em " .. math.ceil(120 - (t - lastEnsaio[plr])) .. "s para ganhar XP de novo", rgb(200, 180, 255))
		return
	end
	lastEnsaio[plr] = t
	giveXP(plr, 40)
	passePontos(d, 10)
	aviso(plr, "🎵 Ensaio no estúdio! +40 XP  +10 pontos do Passe", rgb(120, 220, 255))
	publish(plr)
end)

-- the global ranking (boss victories), refreshed every minute
local rankStore = nil
pcall(function() rankStore = DataStoreService:GetOrderedDataStore("RankingVitorias_v1") end)
local nameCache = {}
local function refreshRanking()
	if not rankStore then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		local d = data[plr]
		if d and d.vitorias > 0 then pcall(function() rankStore:SetAsync(tostring(plr.UserId), d.vitorias) end) end
	end
	local ok, pages = pcall(function() return rankStore:GetSortedAsync(false, 10) end)
	if not ok or not pages then return end
	local list = {}
	for _, e in ipairs(pages:GetCurrentPage()) do
		local uid = tonumber(e.key)
		local name = uid and nameCache[uid]
		if uid and not name then
			pcall(function() name = Players:GetNameFromUserIdAsync(uid) end)
			nameCache[uid] = name
		end
		table.insert(list, (name or "?") .. "|" .. tostring(e.value))
	end
	rankingValue.Value = table.concat(list, ";")
end
task.spawn(function()
	task.wait(5)
	while true do
		pcall(refreshRanking)
		task.wait(60)
	end
end)

-- settings
Configurar.OnServerEvent:Connect(function(plr, key, value)
	local d = data[plr]
	if not d or type(key) ~= "string" or d.config[key] == nil or type(value) ~= type(d.config[key]) then return end
	if key == "qualidade" and value ~= "alta" and value ~= "baixa" then return end
	d.config[key] = value
	publish(plr)
end)

-- the character: health from the upgrades, speed when transformed, the aura
local function hrpOf(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
local function humOf(plr) return plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") end
nameTag = function(plr)
	local d = data[plr]
	local head = plr.Character and plr.Character:FindFirstChild("Head")
	if not d or not head then return end
	local bb = head:FindFirstChild("PlacaGuerreira")
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name = "PlacaGuerreira"
		bb.Size = UDim2.new(0, 200, 0, 40)
		bb.StudsOffset = V(0, 2.6, 0)
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		bb.Parent = head
		local t = Instance.new("TextLabel")
		t.Name = "Texto"
		t.Size = UDim2.new(1, 0, 1, 0)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.RichText = true
		t.Font = Enum.Font.GothamBlack
		t.TextStrokeTransparency = 0.2
		t.Parent = bb
	end
	local e = d.evo[d.forma]
	local f = G.FORMAS[d.forma]
	local t = bb:FindFirstChild("Texto")
	t.TextColor3 = f.cor2
	t.Text = f.icone .. " Nv " .. e.nivel .. " • " .. G.ESTAGIOS[e.estagio + 1].nome .. "\n<font size=\"14\">" .. plr.DisplayName .. "</font>"
end
local function applyStats(plr)
	local d = data[plr]
	local hum = humOf(plr)
	if not d or not hum then return end
	local maxH = G.vidaMax(d.vida)
	if hum.MaxHealth ~= maxH then
		local frac = hum.Health / math.max(1, hum.MaxHealth)
		hum.MaxHealth = maxH
		hum.Health = math.min(maxH, math.max(1, frac * maxH))
	end
	hum.WalkSpeed = transformada(d) and 24 or 18
	nameTag(plr)
end
setAura = function(plr, on)
	local char = plr.Character
	local hrp = hrpOf(plr)
	local d = data[plr]
	if not char or not hrp or not d then return end
	local f = G.FORMAS[d.forma]
	if d.auraEq ~= "" and G.AURA[d.auraEq] then f = { cor = G.AURA[d.auraEq].cor, cor2 = G.AURA[d.auraEq].cor2 } end
	local old = char:FindFirstChild("AuraGuerreira")
	if old then old:Destroy() end
	local oldW = char:FindFirstChild("AsasGuerreira")
	if oldW then oldW:Destroy() end
	local oldA = hrp:FindFirstChild("AuraAtt")
	if oldA then oldA:Destroy() end
	if not on then return end
	local h = Instance.new("Highlight")
	h.Name = "AuraGuerreira"
	h.FillColor = f.cor
	h.FillTransparency = 0.75
	h.OutlineColor = f.cor2
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = char
	local att = Instance.new("Attachment")
	att.Name = "AuraAtt"
	att.Parent = hrp
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(f.cor, f.cor2)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = V(0, 6, 0)
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	local estagio = d.evo[d.forma].estagio
	pe.Rate = 40 + estagio * 25
	pe.Parent = att
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if torso and estagio >= 2 then
		-- wings of light
		local wings = Instance.new("Model")
		wings.Name = "AsasGuerreira"
		wings.Parent = char
		for _, sx in ipairs({ -1, 1 }) do
			for k = 0, (estagio >= 3 and 2 or 1) do
				local w = Instance.new("Part")
				w.Name = "AsaDeLuz"
				w.Size = V(0.2, 3.2 - k * 0.6, 1.6 - k * 0.2)
				w.Material = NEON
				w.Color = k % 2 == 0 and f.cor2 or f.cor
				w.Transparency = 0.25
				w.CanCollide = false
				w.CanQuery = false
				w.CanTouch = false
				w.Massless = true
				w.CastShadow = false
				w.CFrame = torso.CFrame * CFrame.new(sx * (0.9 + k * 0.5), 0.6 + k * 0.4, 0.8) * CFrame.Angles(0, sx * 0.7, sx * (0.5 + k * 0.25))
				w.Parent = wings
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = torso
				wc.Part1 = w
				wc.Parent = w
			end
		end
	end
	local l = Instance.new("PointLight")
	l.Color = f.cor
	l.Range = 16
	l.Brightness = 2
	l.Parent = att
end

-- ---------------------------------------------------------------- enemies
local enemiesFolder = Instance.new("Folder")
enemiesFolder.Name = "Demonios"
enemiesFolder.Parent = workspace
local enemies = {} -- model -> state
local boss = nil

local function buildMinion(kind, pos)
	local def = G.INIMIGOS[kind]
	local big = kind == "bruto"
	local s = big and 1.7 or 1
	local m = Instance.new("Model")
	m.Name = def.nome
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = V(2.4, 2.4, 1.6) * s
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = CFrame.new(pos + V(0, 3 * s, 0))
	root.Parent = m
	m.PrimaryPart = root
	local skin = big and rgb(70, 20, 40) or rgb(46, 22, 66)
	local glow = big and rgb(255, 70, 60) or rgb(255, 60, 200)
	local function add(size, off, col, mat, shape)
		local p = Instance.new("Part")
		p.Size = size * s
		p.CFrame = root.CFrame * CFrame.new(off * s)
		p.Color = col
		p.Material = mat or SP
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		if shape then p.Shape = shape end
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end
	local BALL = Enum.PartType.Ball
	add(V(3.2, 3.2, 3), V(0, 0.3, 0), skin, SP, BALL) -- body
	add(V(2.4, 2.2, 2.2), V(0, 2.2, -0.4), skin, SP, BALL) -- head
	for _, x in ipairs({ -1, 1 }) do
		add(V(0.55, 1.3, 0.55), V(0, 0, 0), skin).CFrame = root.CFrame * CFrame.new(V(x * 1.0, 3.25, -0.3) * s) * CFrame.Angles(0, 0, -x * 1.0)
		add(V(0.4, 1.2, 0.4), V(0, 0, 0), glow, NEON).CFrame = root.CFrame * CFrame.new(V(x * 1.75, 3.75, -0.3) * s) * CFrame.Angles(0, 0, -x * 0.25)
		add(V(0.55, 0.4, 0.2), V(x * 0.5, 2.4, -1.45), glow, NEON) -- eye
		add(V(0.9, 2.6, 0.9), V(x * 1.9, -0.3, -0.3), skin) -- arm
		for k = -1, 1 do add(V(0.2, 0.8, 0.2), V(x * 1.9 + k * 0.25, -1.9, -0.6), rgb(240, 230, 255), NEON) end -- claws
		add(V(1, 1.4, 1), V(x * 0.8, -1.8, 0), skin) -- leg
	end
	add(V(1.2, 0.25, 0.2), V(0, 1.6, -1.4), rgb(255, 255, 255), NEON) -- teeth
	for k = 1, 4 do add(V(0.15, 1.2, 0.1), V(-1 + k * 0.45, 0.4 + (k % 2) * 0.4, -1.52), glow, NEON) end -- cracks
	local hum = Instance.new("Humanoid")
	hum.HipHeight = 1.3 * s
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.MaxHealth = def.vida
	hum.Health = def.vida
	hum.WalkSpeed = def.vel
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = m
	m:SetAttribute("Inimigo", kind)
	m:SetAttribute("Vida", def.vida)
	m:SetAttribute("VidaMax", def.vida)
	m.Parent = enemiesFolder
	pcall(function() root:SetNetworkOwner(nil) end)
	return m
end

local function buildBoss()
	local m = Instance.new("Model")
	m.Name = "DemonioSupremo"
	local base = CFrame.new(0, 0, 175) * CFrame.Angles(0, math.pi, 0) -- faces south (-Z)
	local core = Instance.new("Part")
	core.Name = "Nucleo"
	core.Anchored = true
	core.CanCollide = false
	core.Transparency = 1
	core.Size = V(20, 40, 14)
	core.CFrame = base * CFrame.new(0, 22, 0)
	core.Parent = m
	m.PrimaryPart = core
	local skin, dark, glow = rgb(40, 16, 46), rgb(20, 10, 26), rgb(255, 40, 140)
	local function add(size, cf, col, mat, shape, extra)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = base * cf
		p.Color = col
		p.Material = mat or SP
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		if shape then p.Shape = shape end
		if extra then for k, v in pairs(extra) do p[k] = v end end
		p.Parent = m
		return p
	end
	local BALL = Enum.PartType.Ball
	-- throne rock
	add(V(60, 6, 34), CFrame.new(0, 3, 6), rgb(50, 40, 58), ROCK, nil, { CanCollide = true, Name = "Trono" })
	-- legs, body, chest plate, shoulders
	for _, x in ipairs({ -1, 1 }) do
		add(V(6, 14, 6), CFrame.new(x * 6, 13, 2), skin)
		add(V(8, 3, 9), CFrame.new(x * 6, 7.5, 0), dark)
		add(V(10, 6, 10), CFrame.new(x * 13, 36, 0) * CFrame.Angles(0, 0, x * 0.25), dark, METAL)
		for k = 0, 2 do add(V(1.2, 5, 1.2), CFrame.new(x * (11 + k * 3), 41, 0) * CFrame.Angles(0, 0, -x * (0.3 + k * 0.15)), glow, NEON) end
		-- huge arms with claws reaching forward
		add(V(5, 16, 5), CFrame.new(x * 16, 26, -4) * CFrame.Angles(0.5, 0, x * 0.2), skin)
		add(V(6, 6, 6), CFrame.new(x * 18, 18, -11), skin, SP, BALL)
		for k = -2, 2 do add(V(0.9, 6, 0.9), CFrame.new(x * 18 + k * 1.2, 15, -14) * CFrame.Angles(-0.8, 0, k * 0.1), rgb(240, 220, 255), NEON) end
	end
	add(V(20, 22, 13), CFrame.new(0, 28, 0), skin)
	add(V(16, 12, 1), CFrame.new(0, 30, -6.6), dark, METAL)
	for k = 1, 7 do add(V(0.4, 6 + k % 3 * 2, 0.3), CFrame.new(-7 + k * 1.8, 26 + (k % 2) * 3, -7.2) * CFrame.Angles(0, 0, (k - 4) * 0.2), glow, NEON) end
	-- head with horns, glowing eyes and mouth
	add(V(11, 10, 10), CFrame.new(0, 43, -1), skin)
	for _, x in ipairs({ -1, 1 }) do
		add(V(2.4, 12, 2.4), CFrame.new(x * 6.5, 51, 0) * CFrame.Angles(0, 0, -x * 0.5), dark)
		add(V(1.6, 6, 1.6), CFrame.new(x * 10.5, 57, 0) * CFrame.Angles(0, 0, -x * 1.0), glow, NEON)
		add(V(3, 1.2, 0.4), CFrame.new(x * 2.6, 45, -6.1) * CFrame.Angles(0, 0, x * 0.25), rgb(255, 60, 200), NEON)
	end
	add(V(7, 1.6, 0.4), CFrame.new(0, 40, -6.1), rgb(255, 60, 120), NEON)
	for k = -3, 3 do add(V(0.5, 1.4, 0.3), CFrame.new(k * 0.9, 40.4, -6.3), rgb(255, 255, 255), NEON) end
	-- a crown of spikes
	for k = -2, 2 do add(V(1, 4 + (2 - math.abs(k)), 1), CFrame.new(k * 2.2, 49.5, -2), glow, NEON) end
	local l = Instance.new("PointLight")
	l.Color = glow
	l.Range = 60
	l.Brightness = 3
	l.Parent = core
	m:SetAttribute("Inimigo", "chefe")
	m.Parent = enemiesFolder
	return m
end

-- ---------------------------------------------------------------- damage
local function enemyPos(m)
	local p = m.PrimaryPart
	return p and p.Position or V()
end
local function addEnergy(plr, n)
	local d = data[plr]
	if not d or transformada(d) then return end
	local before = d.energia
	d.energia = math.min(G.ENERGIA_MAX, d.energia + n)
	if before < G.ENERGIA_MAX and d.energia >= G.ENERGIA_MAX then
		aviso(plr, "✨ ENERGIA CHEIA! Aperte TRANSFORMAR!", rgb(255, 210, 90))
	end
end
local killEnemy -- forward
local function damageEnemy(m, dmg, plr, col, opts)
	local st = enemies[m]
	if not st or st.dead then return end
	opts = opts or {}
	local crit = not opts.semCritico and rng:NextNumber() < G.CRITICO_CHANCE
	if crit then dmg = dmg * G.CRITICO_MULT end
	dmg = math.floor(dmg)
	st.hp = st.hp - dmg
	st.hitters[plr] = true
	m:SetAttribute("Vida", math.max(0, st.hp))
	local pos = enemyPos(m)
	if st.kind == "chefe" then
		workspace:SetAttribute("ChefeVida", math.max(0, st.hp))
		pos = pos + V(rng:NextNumber(-8, 8), rng:NextNumber(-6, 10), -8)
	else
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = math.max(1, hum.MaxHealth * st.hp / st.max) end
		-- hit-stun and knockback
		st.nextAtk = math.max(st.nextAtk or 0, now() + 0.35)
		local root = m.PrimaryPart
		if opts.empurrao and root and st.hp > 0 then
			local k = st.kind == "bruto" and 0.45 or 1
			pcall(function() root.AssemblyLinearVelocity = opts.empurrao * 38 * k + V(0, 22 * k, 0) end)
		end
	end
	fx("dano", { pos = pos + V(0, 3, 0), valor = dmg, cor = col, critico = crit, alvo = m })
	local d = data[plr]
	if d then
		if now() - d.comboT > 3 then d.combo = 0 end
		d.combo = d.combo + 1
		d.comboT = now()
		d.stats.dano = d.stats.dano + dmg
		if d.combo > d.stats.maiorCombo then d.stats.maiorCombo = d.combo end
		missionEvent(plr, "dano", dmg)
		missionEvent(plr, "combo", d.combo)
		addEnergy(plr, G.ENERGIA_POR_ACERTO)
		publish(plr)
	end
	if st.hp <= 0 then killEnemy(m) end
end
local function hurtPlayer(plr, dmg, from)
	local d = data[plr]
	local hum = humOf(plr)
	if not d or not hum or hum.Health <= 0 then return end
	local t = now()
	if t < d.invulAte then return end
	if t < d.bloqueioAte then
		dmg = dmg * 0.2
		fx("bloqueado", { pos = hrpOf(plr) and hrpOf(plr).Position or V() })
	end
	if transformada(d) then dmg = dmg * 0.7 end
	hum:TakeDamage(dmg)
	local _ = from
end

-- what the abilities hit: enemies in a sphere / a cone / along a line
local function forEachEnemy(fn)
	for m, st in pairs(enemies) do
		if not st.dead and m.Parent then fn(m, st) end
	end
end
local function hitRadius(st) return st.kind == "chefe" and 18 or (st.kind == "bruto" and 4 or 2.5) end
local function bossCenter(m) return enemyPos(m) end

-- ---------------------------------------------------------------- abilities
local function multiplier(d, hab)
	local m = G.multForca(d.forca) * G.multEvolucao(d.evo[d.forma].estagio)
	if d.forma == hab then m = m * G.BONUS_FORMA end
	if transformada(d) then m = m * G.BONUS_TRANSFORMADA end
	return m
end
local function flatDir(v)
	if typeof(v) ~= "Vector3" then return nil end
	local f = V(v.X, 0, v.Z)
	if f.Magnitude < 0.1 then return nil end
	return f.Unit
end

local ABIL = {}
ABIL.luz = function(plr, d, hrp, dir)
	local h = G.HAB.luz
	local o = hrp.Position
	if now() - (d.luzT or 0) > 1.4 then d.luzN = 0 end
	d.luzN = (d.luzN or 0) % 3 + 1
	d.luzT = now()
	local fin = d.luzN == 3
	local dmg = h.dano * multiplier(d, "luz") * (fin and h.finalizador or 1)
	local alcance = h.alcance + (fin and 5 or 0)
	forEachEnemy(function(m, st)
		local p = enemyPos(m)
		local rel = V(p.X - o.X, 0, p.Z - o.Z)
		local reach = alcance + hitRadius(st)
		if rel.Magnitude < reach and (rel.Magnitude < 3 + hitRadius(st) or rel.Unit:Dot(dir) > (fin and 0.1 or 0.35)) then
			damageEnemy(m, dmg, plr, G.FORMAS.luz.cor, { empurrao = fin and (rel.Magnitude > 0.1 and rel.Unit or dir) or nil })
		end
	end)
	fx("luz", { pos = o, dir = dir, transf = transformada(d), golpe = d.luzN, plr = plr })
end
ABIL.estrela = function(plr, d, hrp, dir)
	local h = G.HAB.estrela
	local center = hrp.Position + dir * h.alcance
	local dmg = h.dano * multiplier(d, "estrela")
	forEachEnemy(function(m, st)
		local p = enemyPos(m)
		local rel = V(p.X, 0, p.Z) - V(center.X, 0, center.Z)
		if rel.Magnitude < h.raio + hitRadius(st) then damageEnemy(m, dmg, plr, G.FORMAS.estrela.cor, { empurrao = rel.Magnitude > 0.1 and rel.Unit or dir }) end
	end)
	fx("estrela", { pos = center * V(1, 0, 1), from = hrp.Position, transf = transformada(d) })
end
ABIL.sombra = function(plr, d, hrp, dir, extra)
	-- the client dashes forward; the server hits everything along the line it ran through
	local h = G.HAB.sombra
	local from = typeof(extra) == "Vector3" and extra or hrp.Position
	if (from - hrp.Position).Magnitude > h.alcance + 10 then from = hrp.Position end
	local to = hrp.Position + dir * 4
	local seg = to - from
	local dmg = h.dano * multiplier(d, "sombra")
	forEachEnemy(function(m, st)
		local p = enemyPos(m)
		local t = seg.Magnitude > 0 and math.clamp((p - from):Dot(seg) / seg.Magnitude ^ 2, 0, 1) or 0
		local closest = from + seg * t
		if (V(p.X, 0, p.Z) - V(closest.X, 0, closest.Z)).Magnitude < 5 + hitRadius(st) then
			damageEnemy(m, dmg, plr, G.FORMAS.sombra.cor)
			-- shadow burn: two more ticks
			task.delay(0.6, function() damageEnemy(m, dmg * 0.3, plr, G.FORMAS.sombra.cor2, { semCritico = true }) end)
			task.delay(1.2, function() damageEnemy(m, dmg * 0.3, plr, G.FORMAS.sombra.cor2, { semCritico = true }) end)
		end
	end)
	fx("sombra", { from = from, to = to, transf = transformada(d) })
	d.invulAte = now() + 0.35
end
ABIL.dash = function(plr, d, hrp, dir)
	d.invulAte = now() + 0.4
	fx("dash", { pos = hrp.Position, dir = dir, cor = G.FORMAS[d.forma].cor })
end
ABIL.bloqueio = function(plr, d, hrp)
	d.bloqueioAte = now() + G.HAB.bloqueio.duracao
	fx("escudo", { plr = plr, cor = G.FORMAS[d.forma].cor, dura = G.HAB.bloqueio.duracao })
end
ABIL.ultimate = function(plr, d, hrp)
	if not transformada(d) or d.ultUsada then return false end
	d.ultUsada = true
	local h = G.HAB.ultimate
	local o = hrp.Position
	local dmg = h.dano * G.multForca(d.forca) * G.multEvolucao(d.evo[d.forma].estagio) * G.BONUS_TRANSFORMADA
	missionEvent(plr, "ultimate", 1)
	fx("ultimate", { pos = o * V(1, 0, 1), cor = G.FORMAS[d.forma].cor, cor2 = G.FORMAS[d.forma].cor2, nome = plr.DisplayName })
	task.delay(0.9, function()
		forEachEnemy(function(m, st)
			local p = enemyPos(m)
			local rel = V(p.X, 0, p.Z) - V(o.X, 0, o.Z)
			if rel.Magnitude < h.raio + hitRadius(st) then damageEnemy(m, dmg, plr, rgb(255, 230, 120), { empurrao = rel.Magnitude > 0.1 and rel.Unit or V(0, 0, 1) }) end
		end)
	end)
	d.invulAte = now() + 1.2
	return true
end

Habilidade.OnServerEvent:Connect(function(plr, name, look, extra)
	local d = data[plr]
	local h = type(name) == "string" and G.HAB[name]
	local fn = h and ABIL[name]
	local hrp = hrpOf(plr)
	local hum = humOf(plr)
	if not d or not fn or not hrp or not hum or hum.Health <= 0 then return end
	local t = now()
	if d.cd[name] and t < d.cd[name] then return end
	local dir = flatDir(look) or flatDir(hrp.CFrame.LookVector) or V(0, 0, -1)
	local ok = fn(plr, d, hrp, dir, extra)
	if ok == false then return end
	d.cd[name] = t + h.cd * (transformada(d) and 0.7 or 1)
	publish(plr)
end)

Transformar.OnServerEvent:Connect(function(plr)
	local d = data[plr]
	local hrp = hrpOf(plr)
	if not d or not hrp or transformada(d) then return end
	if d.energia < G.ENERGIA_MAX then aviso(plr, "⚡ Energia ainda não está cheia!", rgb(255, 160, 120)) return end
	d.energia = 0
	d.transfAte = now() + G.TRANSFORMACAO_DURA
	d.stats.transformacoes = d.stats.transformacoes + 1
	missionEvent(plr, "transformar", 1)
	d.ultUsada = false
	d.invulAte = now() + 1.5
	local f = G.FORMAS[d.forma]
	fx("transformar", { plr = plr, pos = hrp.Position, cor = f.cor, cor2 = f.cor2, nome = f.nome })
	setAura(plr, true)
	applyStats(plr)
	local hum = humOf(plr)
	if hum then hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.3) end
	aviso(plr, f.icone .. " " .. string.upper(f.nome) .. " ATIVADA! Use o ULTIMATE 👑", f.cor)
	publish(plr)
end)

EscolherForma.OnServerEvent:Connect(function(plr, id)
	local d = data[plr]
	if not d or not G.FORMAS[id] or transformada(d) then return end
	d.forma = id
	aviso(plr, G.FORMAS[id].icone .. " Você escolheu a " .. G.FORMAS[id].nome .. "!", G.FORMAS[id].cor)
	publish(plr)
end)
for id, ped in pairs(FORM_PEDESTAIS) do
	ped.prompt.Triggered:Connect(function(plr)
		local d = data[plr]
		if not d or transformada(d) then return end
		d.forma = id
		aviso(plr, G.FORMAS[id].icone .. " Você escolheu a " .. G.FORMAS[id].nome .. "!", G.FORMAS[id].cor)
		fx("escolha", { pos = ped.pos, cor = G.FORMAS[id].cor })
		publish(plr)
	end)
end

Melhorar.OnServerInvoke = function(plr, kind)
	local d = data[plr]
	local def = type(kind) == "string" and G.MELHORIAS[kind]
	if not d or not def then return false, "erro" end
	if d[kind] >= def.max then return false, "max" end
	local cost = G.custoMelhoria(d[kind])
	if d.moedas < cost then return false, "moedas" end
	d.moedas = d.moedas - cost
	d[kind] = d[kind] + 1
	applyStats(plr)
	aviso(plr, def.icone .. " " .. def.nome .. " nível " .. d[kind] .. "!", rgb(120, 255, 170))
	publish(plr)
	return true
end

-- ---------------------------------------------------------------- join / leave
local function onPlayerAdded(plr)
	if data[plr] then return end
	local d = load(plr)
	fillMissions(d)
	checkDaily(d)
	data[plr] = d
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = plr
	local function stat(cls, name)
		local v = Instance.new(cls)
		v.Name = name
		v.Parent = ls
		return v
	end
	d.vMoedas = stat("IntValue", "Moedas")
	d.vAbates = stat("IntValue", "Abates")
	d.vVit = stat("IntValue", "Vitórias")
	plr.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 10)
		task.wait(0.2)
		applyStats(plr)
		if hum then hum.Health = hum.MaxHealth end
		if transformada(d) then setAura(plr, true) end
	end)
	if plr.Character then applyStats(plr) end
	publish(plr)
	task.spawn(checkGamePass, plr)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, plr in ipairs(Players:GetPlayers()) do onPlayerAdded(plr) end
Players.PlayerRemoving:Connect(function(plr)
	save(plr)
	data[plr] = nil
	for _, st in pairs(enemies) do st.hitters[plr] = nil end
end)
game:BindToClose(function() for _, plr in ipairs(Players:GetPlayers()) do save(plr) end end)
task.spawn(function()
	while true do
		task.wait(120)
		for _, plr in ipairs(Players:GetPlayers()) do save(plr) end
	end
end)

-- ---------------------------------------------------------------- waves
local wave = { n = 0, estado = "pausa", ate = 0, faltam = 0, ciclo = 0 }
local function setStatus()
	workspace:SetAttribute("Onda", wave.n)
	workspace:SetAttribute("OndaEstado", wave.estado)
	workspace:SetAttribute("OndaAte", wave.ate)
	local vivos = 0
	for _, st in pairs(enemies) do if not st.dead and st.kind ~= "chefe" then vivos = vivos + 1 end end
	workspace:SetAttribute("Inimigos", vivos + wave.faltam)
	workspace:SetAttribute("Ciclo", wave.ciclo)
end
local function playersInArena()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local hrp, hum = hrpOf(plr), humOf(plr)
		if hrp and hum and hum.Health > 0 and inArena(hrp.Position) then table.insert(list, plr) end
	end
	return list
end
local function spawnMinion(kind)
	local p = PORTAIS[rng:NextInteger(1, #PORTAIS)] + V(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
	local m = buildMinion(kind, p)
	local def = G.INIMIGOS[kind]
	local hp = math.floor(def.vida * (1 + 0.35 * wave.ciclo))
	m:SetAttribute("Vida", hp)
	m:SetAttribute("VidaMax", hp)
	enemies[m] = { kind = kind, hp = hp, max = hp, def = def, hitters = {}, nextAtk = 0, dead = false }
	fx("surgir", { pos = p })
end
local fila = {}
local function startWave(k)
	wave.n = k
	local def = G.ONDAS[k]
	fila = {}
	if def.chefe then
		wave.estado = "chefe"
		local m = buildBoss()
		local np = math.max(1, #Players:GetPlayers())
		local hp = math.floor(G.CHEFE.vida * (1 + 0.5 * (np - 1)) * (1 + 0.35 * wave.ciclo))
		enemies[m] = { kind = "chefe", hp = hp, max = hp, hitters = {}, nextAtk = now() + 4, dead = false, falou = {} }
		boss = m
		workspace:SetAttribute("ChefeNome", G.CHEFE.nome)
		workspace:SetAttribute("ChefeVida", hp)
		workspace:SetAttribute("ChefeVidaMax", hp)
		fx("chefeSurge", { pos = enemyPos(m) })
		Fala:FireAllClients(G.CHEFE.nome, "Vocês são apenas garotas cantando... Não podem me vencer!")
		avisoTodos("👹 O DEMÔNIO SUPREMO APARECEU!", rgb(255, 70, 90))
	else
		wave.estado = "luta"
		local np = math.max(1, #Players:GetPlayers())
		for _ = 1, def.diabretes + (np - 1) * 2 do table.insert(fila, "diabrete") end
		for _ = 1, def.brutos + math.floor((np - 1) / 2) do table.insert(fila, "bruto") end
		avisoTodos("⚔️ ONDA " .. k .. "! Derrote os demônios!", rgb(255, 120, 200))
	end
	wave.faltam = #fila
	setStatus()
end

function killEnemy(m)
	local st = enemies[m]
	if not st or st.dead then return end
	st.dead = true
	local pos = enemyPos(m)
	local reward = st.kind == "chefe" and G.CHEFE.recompensa or st.def.recompensa
	reward = math.floor(reward * (1 + 0.5 * wave.ciclo) * (G.eventoAtivo(os.time()) and 2 or 1))
	for plr in pairs(st.hitters) do
		local d = data[plr]
		if d and plr.Parent then
			d.moedas = d.moedas + reward
			d.abates = d.abates + 1
			if st.kind == "chefe" then d.vitorias = d.vitorias + 1 end
			missionEvent(plr, st.kind, 1)
			giveXP(plr, G.XP[st.kind] or 0)
			passePontos(d, G.PASSE_PONTOS[st.kind])
			publish(plr)
		end
	end
	if st.kind == "chefe" then
		Fala:FireAllClients(G.CHEFE.nome, "Impossível... a luz de vocês... é forte demais...")
		fx("chefeMorre", { pos = pos })
		workspace:SetAttribute("ChefeVida", 0)
		task.delay(2.5, function() m:Destroy() enemies[m] = nil end)
		boss = nil
		wave.estado = "vitoria"
		wave.ate = now() + 12
		avisoTodos("🏆 VITÓRIA! O Demônio Supremo foi derrotado! +" .. reward .. " ⭐", rgb(255, 220, 90))
	else
		fx("morte", { pos = pos, bruto = st.kind == "bruto" })
		task.delay(0.1, function() m:Destroy() enemies[m] = nil end)
	end
	setStatus()
end

-- boss attacks: slam on a player, claw sweep in front, fire orbs
local function bossAttack(m, st)
	local targets = playersInArena()
	if #targets == 0 then return end
	local c = bossCenter(m)
	local pick = rng:NextInteger(1, 3)
	if st.hp < st.max * 0.5 and rng:NextNumber() < 0.3 then pick = 4 end
	if pick == 1 then
		-- seismic slam under 1-2 players
		for i = 1, math.min(2, #targets) do
			local plr = targets[rng:NextInteger(1, #targets)]
			local hrp = hrpOf(plr)
			if hrp then
				local at = hrp.Position * V(1, 0, 1)
				fx("alerta", { pos = at, raio = 12, tempo = 1.3 })
				task.delay(1.3, function()
					fx("explosao", { pos = at, raio = 12, cor = rgb(255, 60, 120) })
					for _, p2 in ipairs(Players:GetPlayers()) do
						local h2 = hrpOf(p2)
						if h2 and (h2.Position * V(1, 0, 1) - at).Magnitude < 12 then hurtPlayer(p2, 28, m) end
					end
				end)
			end
			local _ = i
		end
	elseif pick == 2 then
		-- claw sweep: a wide area in front of the boss
		local at = V(c.X, 0, c.Z - 30)
		fx("alerta", { pos = at, raio = 26, tempo = 1.4 })
		task.delay(1.4, function()
			fx("garras", { pos = at })
			for _, p2 in ipairs(Players:GetPlayers()) do
				local h2 = hrpOf(p2)
				if h2 and (h2.Position * V(1, 0, 1) - at).Magnitude < 26 then hurtPlayer(p2, 24, m) end
			end
		end)
	elseif pick == 3 then
		-- fire orbs at every player in the arena
		for _, plr in ipairs(targets) do
			local hrp = hrpOf(plr)
			if hrp then
				local from = c + V(0, 18, -8)
				local to = hrp.Position
				local dur = (to - from).Magnitude / 45
				fx("orbe", { from = from, to = to, dur = dur })
				task.delay(dur, function()
					fx("explosao", { pos = to * V(1, 0, 1), raio = 6, cor = rgb(255, 120, 60) })
					for _, p2 in ipairs(Players:GetPlayers()) do
						local h2 = hrpOf(p2)
						if h2 and (h2.Position - to).Magnitude < 7 then hurtPlayer(p2, 16, m) end
					end
				end)
			end
		end
	else
		-- rage: summons minions
		Fala:FireAllClients(G.CHEFE.nome, "Venham, meus servos!")
		for _ = 1, 3 do spawnMinion("diabrete") end
	end
end

-- ---------------------------------------------------------------- the main loop
local lastAI = 0
local lastSpawn = 0
RunService.Heartbeat:Connect(function()
	local t = now()
	-- transformations ending
	for plr, d in pairs(data) do
		if d.transfAte > 0 and t >= d.transfAte then
			d.transfAte = 0
			setAura(plr, false)
			applyStats(plr)
			aviso(plr, "A transformação acabou. Encha a energia de novo!", rgb(200, 180, 255))
			publish(plr)
		end
		if d.combo > 0 and t - d.comboT > 3 then d.combo = 0 publish(plr) end
	end
	-- waves
	local anyone = #Players:GetPlayers() > 0
	if wave.estado == "pausa" then
		if anyone then
			wave.estado = "intervalo"
			wave.ate = t + 10
			setStatus()
		end
	elseif wave.estado == "intervalo" then
		if t >= wave.ate then startWave(wave.n + 1) end
	elseif wave.estado == "luta" then
		local alive = 0
		for _, st in pairs(enemies) do if not st.dead then alive = alive + 1 end end
		if #fila > 0 and alive < 10 and t - lastSpawn > 1.2 then
			lastSpawn = t
			spawnMinion(table.remove(fila, 1))
			wave.faltam = #fila
			setStatus()
		end
		if #fila == 0 and alive == 0 then
			wave.estado = "intervalo"
			wave.ate = t + 8
			avisoTodos("✅ Onda " .. wave.n .. " completa! Prepare-se...", rgb(120, 255, 170))
			for _, p2 in ipairs(Players:GetPlayers()) do
				missionEvent(p2, "onda", 1)
				passePontos(data[p2], G.PASSE_PONTOS.onda)
				publish(p2)
			end
			setStatus()
		end
	elseif wave.estado == "vitoria" then
		if t >= wave.ate then
			wave.ciclo = wave.ciclo + 1
			wave.n = 0
			wave.estado = "intervalo"
			wave.ate = t + 6
			avisoTodos("🔥 Os demônios voltaram mais fortes! (Nível " .. (wave.ciclo + 1) .. ")", rgb(255, 120, 90))
			setStatus()
		end
	end
	if not anyone and wave.estado ~= "pausa" then
		-- nobody here: clear everything and wait
		for m in pairs(enemies) do m:Destroy() end
		enemies = {}
		boss = nil
		fila = {}
		wave = { n = 0, estado = "pausa", ate = 0, faltam = 0, ciclo = 0 }
		workspace:SetAttribute("ChefeVida", 0)
		setStatus()
	end
	-- enemy AI, 5 times per second
	if t - lastAI < 0.2 then return end
	lastAI = t
	local targets = playersInArena()
	for m, st in pairs(enemies) do
		if not st.dead and m.Parent then
			if st.kind == "chefe" then
				-- lines at 50% and 20%
				if st.hp < st.max * 0.5 and not st.falou.meio then
					st.falou.meio = true
					Fala:FireAllClients(G.CHEFE.nome, "Grrr... Vocês vão pagar por isso!")
				end
				if st.hp < st.max * 0.2 and not st.falou.fim then
					st.falou.fim = true
					Fala:FireAllClients(G.CHEFE.nome, "NÃO! Eu sou o Demônio Supremo!")
				end
				if t >= st.nextAtk then
					st.nextAtk = t + (st.hp < st.max * 0.5 and 2.6 or 3.4)
					bossAttack(m, st)
				end
			else
				local root = m.PrimaryPart
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum then
					local best, bestD = nil, 1e9
					for _, plr in ipairs(targets) do
						local hrp = hrpOf(plr)
						local dd = hrp and (hrp.Position - root.Position).Magnitude
						if dd and dd < bestD then best, bestD = plr, dd end
					end
					if best then
						local hrp = hrpOf(best)
						if bestD > st.def.alcance then
							hum:MoveTo(hrp.Position)
						elseif t >= st.nextAtk then
							st.nextAtk = t + (st.kind == "bruto" and 1.8 or 1.2)
							fx("ataqueDemonio", { pos = root.Position, alvo = hrp.Position, bruto = st.kind == "bruto" })
							hurtPlayer(best, st.def.dano * (1 + 0.25 * wave.ciclo), m)
						end
					else
						-- nobody in the arena: walk back to the middle
						hum:MoveTo(ARENA_C + V(rng:NextNumber(-30, 30), 0, rng:NextNumber(-30, 30)))
					end
					-- never into the hub
					if root.Position.Z < -140 then root.CFrame = root.CFrame + V(0, 0, 6) end
				end
			end
		end
	end
	setStatus()
end)

-- exposed for the offline tests
_G.GuerreirasTeste = { teleport = teleport, Cidade = Cidade, DESTINOS = DESTINOS, passePontos = passePontos, missionEvent = missionEvent, giveXP = giveXP, data = data, enemies = enemies, wave = wave, startWave = startWave, damageEnemy = damageEnemy, killEnemy = killEnemy, hurtPlayer = hurtPlayer, ABIL = ABIL, spawnMinion = spawnMinion, inArena = inArena, inHub = inHub, PORTAIS = PORTAIS, getEnemies = function() return enemies end }
