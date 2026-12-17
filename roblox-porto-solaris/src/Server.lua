-- Porto Solaris — car meet open world (server)
-- Builds the map (meet lot, gas station, showroom, downtown, beach), the car
-- catalogue and spawner, credits, places to discover and the day/night cycle.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")

local store = nil
pcall(function() store = DataStoreService:GetDataStore("PortoSolaris_v1") end)

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = ReplicatedStorage
	return r
end
-- (the FORTUNE spawner owns the name "SpawnCar"; this is the old block-car spawner)
local SpawnCar = remote("SpawnCarBloco")
local Notify = remote("Notify")
local Progress = remote("Progress")

local map = Instance.new("Folder")
map.Name = "Mapa"
map.Parent = workspace
local carsFolder = Instance.new("Folder")
carsFolder.Name = "Carros"
carsFolder.Parent = workspace

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local V = Vector3.new
-- ------------------------------------------------------------------ lighting (realistic look: Future lighting, humid Hong Kong haze)
Lighting.ClockTime = 15.5
Lighting.GeographicLatitude = 22.3 -- Hong Kong
Lighting.Brightness = 3
Lighting.Ambient = rgb(38, 38, 44)
Lighting.OutdoorAmbient = rgb(128, 128, 138)
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1 -- glossy car paint, glass and wet-looking stone reflect the sky
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.12
Lighting.ExposureCompensation = 0.15
pcall(function() Lighting.LightingStyle = Enum.LightingStyle.Realistic end)
pcall(function() Lighting.PrioritizeLightingQuality = true end)
local atmo = Instance.new("Atmosphere")
atmo.Density = 0.34
atmo.Offset = 0.22
atmo.Color = rgb(205, 196, 182)
atmo.Decay = rgb(96, 108, 124)
atmo.Glare = 0.5
atmo.Haze = 2.2
atmo.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.55
bloom.Size = 26
bloom.Threshold = 1.4
bloom.Parent = Lighting
local rays = Instance.new("SunRaysEffect")
rays.Intensity = 0.06
rays.Spread = 0.7
rays.Parent = Lighting
local cc = Instance.new("ColorCorrectionEffect")
cc.Contrast = 0.16
cc.Saturation = 0.1
cc.TintColor = rgb(255, 248, 240)
cc.Parent = Lighting
-- a soft focus far away, like a camera lens (the city keeps its scale)
local dof = Instance.new("DepthOfFieldEffect")
dof.FarIntensity = 0.12
dof.FocusDistance = 80
dof.InFocusRadius = 140
dof.NearIntensity = 0
dof.Parent = Lighting
local sky = Instance.new("Sky")
sky.SunAngularSize = 12
sky.MoonAngularSize = 9
sky.StarCount = 1500
sky.Parent = Lighting
workspace.GlobalWind = V(5, 0, 2) -- grass, smoke and particles move with the wind

-- ------------------------------------------------------------------ helpers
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
local function light(parent, color, range, brightness, kind)
	local l = Instance.new(kind or "PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
	return l
end
local nightLights = {} -- turned on at night
local function sign(p, text, color, size)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Parent = sg
	-- the same text on the back face too, so a sign reads right from either side
	local back = sg:Clone()
	back.Face = Enum.NormalId.Back
	back.Parent = p
	return sg
end

-- ------------------------------------------------------------------ terrain: land, beach, sea
local T = workspace.Terrain
T.WaterColor = rgb(28, 92, 110) -- harbour green-blue
T.WaterReflectance = 0.75
T.WaterTransparency = 0.45
T.WaterWaveSize = 0.2
T.WaterWaveSpeed = 8
local function fill(cx, cy, cz, sx, sy, sz, mat)
	-- split into chunks so each terrain call stays small
	local step = 400
	local x0 = cx - sx / 2
	local z0 = cz - sz / 2
	local nx = math.ceil(sx / step)
	local nz = math.ceil(sz / step)
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local w = math.min(step, sx - i * step)
			local d = math.min(step, sz - j * step)
			T:FillBlock(CFrame.new(x0 + i * step + w / 2, cy, z0 + j * step + d / 2), V(w, sy, d), mat)
		end
	end
end
fill(0, -5.2, -600, 3000, 8, 1800, Enum.Material.Grass) -- land (top about y=-1.2, under every road), x -1500..1500, z -1500..300
fill(0, -5.6, 330, 3000, 8, 60, Enum.Material.Sand) -- beach
fill(0, -22, 700, 3000, 20, 680, Enum.Material.Sand) -- sea floor
fill(0, -7, 700, 3000, 12, 680, Enum.Material.Water) -- sea (surface at y=-1)

-- ------------------------------------------------------------------ roads
local asphalt = rgb(52, 54, 58)
local roadN = 0
local ROADS
ROADS = {} -- every road segment {x1, z1, x2, z2, width}, used to keep hills off them
local function road(x1, z1, x2, z2, w)
	table.insert(ROADS, { x1, z1, x2, z2, w })
	roadN = roadN + 1
	local y = 0.1 + roadN * 0.004
	local a, b = V(x1, y, z1), V(x2, y, z2)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b)
	local r = part({ Size = V(w, 0.2, len + w), CFrame = cf, Color = asphalt, Material = Enum.Material.Asphalt })
	-- dashed centre line
	local n = math.floor(len / 14)
	for i = 0, n - 1 do
		part({ Size = V(0.5, 0.22, 6), CFrame = cf * CFrame.new(0, 0.01, -len / 2 + 7 + i * 14), Color = rgb(245, 210, 80), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	-- kerbs and solid white edge lines
	for _, s in ipairs({ -1, 1 }) do
		part({ Size = V(1.2, 0.3, len), CFrame = cf * CFrame.new(s * (w / 2 + 0.6), 0.05, 0), Color = rgb(200, 200, 195), Material = Enum.Material.Concrete, CanCollide = false })
		part({ Size = V(0.45, 0.22, len), CFrame = cf * CFrame.new(s * (w / 2 - 1.3), 0.01, 0), Color = rgb(236, 236, 230), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
	end
	return r
end
-- ring road + avenues
road(-420, -520, 420, -520, 26)
road(420, -520, 420, 270, 26)
road(420, 270, -420, 270, 26) -- beach boulevard
road(-420, 270, -420, -520, 26)
road(0, -520, 0, 270, 24) -- central avenue
road(-420, -140, 420, -140, 24) -- cross avenue
road(-420, 90, 420, 90, 22)

-- street lamps along the roads
local function lamp(x, z, ry)
	local pole = part({ Size = V(0.6, 16, 0.6), Position = V(x, 8, z), Color = rgb(40, 42, 46), Material = Enum.Material.Metal })
	local arm = part({ Size = V(0.4, 0.4, 5), CFrame = CFrame.new(x, 15.8, z) * CFrame.Angles(0, ry, 0) * CFrame.new(0, 0, -2.4), Color = rgb(40, 42, 46), Material = Enum.Material.Metal })
	local head = part({ Size = V(1.6, 0.5, 2.4), CFrame = arm.CFrame * CFrame.new(0, -0.3, -2.4), Color = rgb(255, 240, 200), Material = Enum.Material.Neon })
	local l = light(head, rgb(255, 214, 160), 40, 2.2, "SpotLight")
	l.Face = Enum.NormalId.Bottom
	l.Angle = 110
	table.insert(nightLights, { l = l, p = head })
	return pole
end
for z = -500, 250, 50 do
	lamp(14, z, math.rad(90))
	lamp(-14, z, math.rad(-90))
end
for x = -400, 400, 60 do
	if math.abs(x) > 20 then
		lamp(x, 284, 0)
		lamp(x, -154, math.rad(180))
	end
end

-- palms: curved ringed trunk, two-piece drooping fronds, coconuts
local function palm(x, z, h)
	h = h or (14 + math.random() * 8)
	local lean = math.rad(math.random(4, 14))
	local dir = math.random() * math.pi * 2
	local segs = 7
	local seg = h / segs
	local p = V(x, 0, z)
	for i = 1, segs do
		local a = lean * (i / segs) ^ 1.6
		local nxt = p + V(math.sin(a) * math.cos(dir), math.cos(a), math.sin(a) * math.sin(dir)) * seg
		local w = 1.45 - i * 0.07
		part({ Size = V(w, seg + 0.25, w), CFrame = CFrame.lookAt((p + nxt) / 2, nxt) * CFrame.Angles(math.rad(-90), 0, 0), Color = i % 2 == 0 and rgb(132, 104, 76) or rgb(150, 120, 88), Material = Enum.Material.Wood })
		p = nxt
	end
	local top = p
	part({ Shape = Enum.PartType.Ball, Size = V(1.8, 1.8, 1.8), Position = top, Color = rgb(96, 120, 56), Material = Enum.Material.Grass, CanCollide = false })
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		part({ Shape = Enum.PartType.Ball, Size = V(1.1, 1.1, 1.1), Position = top + V(math.cos(a) * 0.9, -0.9, math.sin(a) * 0.9), Color = rgb(110, 84, 40), Material = Enum.Material.Wood, CanCollide = false })
	end
	local n = 9
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.3
		local g = 120 + math.random(0, 40)
		local base = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(10 + math.random(0, 12)), 0, 0)
		part({ Size = V(1.9, 0.22, 5.2), CFrame = base * CFrame.new(0, 0, -2.5), Color = rgb(58, g, 46), Material = Enum.Material.Grass, CanCollide = false, CastShadow = true })
		part({ Size = V(1.5, 0.2, 5), CFrame = base * CFrame.new(0, 0, -4.9) * CFrame.Angles(math.rad(-48), 0, 0) * CFrame.new(0, 0, -2.3), Color = rgb(70, g + 10, 52), Material = Enum.Material.Grass, CanCollide = false })
	end
end

-- trees: "copa" (broadleaf), flowering "ipe" (yellow), "jacaranda" (purple), "sakura" (pink), "pinheiro" (pine)
local TREE_LEAVES = {
	copa = { rgb(58, 112, 44), rgb(74, 128, 52), rgb(46, 96, 40), rgb(90, 140, 62) },
	ipe = { rgb(250, 205, 40), rgb(242, 182, 28), rgb(255, 224, 86) },
	jacaranda = { rgb(152, 112, 222), rgb(128, 90, 200), rgb(176, 136, 232) },
	sakura = { rgb(250, 190, 212), rgb(244, 168, 198), rgb(255, 216, 230) },
}
local function arvore(x, z, kind, s, y0)
	kind = kind or "copa"
	s = s or (0.9 + math.random() * 0.45)
	y0 = y0 or 0
	local bark = kind == "sakura" and rgb(80, 52, 46) or rgb(94, 68, 48)
	if kind == "pinheiro" then
		local h = 18 * s
		part({ Size = V(1.1 * s, h, 1.1 * s), Position = V(x, y0 + h / 2, z), Color = bark, Material = Enum.Material.Wood })
		for i = 0, 4 do
			local r = (8.5 - i * 1.6) * s
			part({ Size = V(r, 2.8 * s, r), CFrame = CFrame.new(x, y0 + (4.5 + i * 2.7) * s, z) * CFrame.Angles(0, math.rad(i * 27), 0), Color = rgb(34, 78 + i * 7, 46), Material = Enum.Material.Grass, CanCollide = false })
		end
		part({ Size = V(1.4 * s, 2.4 * s, 1.4 * s), Position = V(x, y0 + 18.2 * s, z), Color = rgb(40, 110, 56), Material = Enum.Material.Grass, CanCollide = false })
		return
	end
	local h = (kind == "copa" and 9.5 or 8) * s
	local leaves = TREE_LEAVES[kind] or TREE_LEAVES.copa
	part({ Size = V(1.5 * s, h * 0.62, 1.5 * s), Position = V(x, y0 + h * 0.31, z), Color = bark, Material = Enum.Material.Wood })
	part({ Size = V(1.1 * s, h * 0.45, 1.1 * s), Position = V(x, y0 + h * 0.8, z), Color = bark, Material = Enum.Material.Wood })
	local top = V(x, y0 + h, z)
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + math.random()
		part({ Size = V(0.55 * s, 5 * s, 0.55 * s), CFrame = CFrame.new(V(x, y0 + h * 0.7, z)) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-42), 0, 0) * CFrame.new(0, 2.4 * s, 0), Color = bark, Material = Enum.Material.Wood, CanCollide = false })
	end
	part({ Shape = Enum.PartType.Ball, Size = V(7.5 * s, 7.5 * s, 7.5 * s), Position = top + V(0, 1.2 * s, 0), Color = leaves[1], Material = Enum.Material.Grass, CanCollide = false })
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + math.random() * 0.5
		local r = (4.4 + math.random() * 1.6) * s
		part({ Shape = Enum.PartType.Ball, Size = V(r, r, r), Position = top + V(math.cos(a) * 3.4 * s, (math.random() * 2.4 - 0.4) * s, math.sin(a) * 3.4 * s), Color = leaves[math.random(1, #leaves)], Material = Enum.Material.Grass, CanCollide = false })
	end
	if kind ~= "copa" then
		-- fallen petals around the trunk
		part({ Shape = Enum.PartType.Cylinder, Size = V(0.06, 9 * s, 9 * s), CFrame = CFrame.new(x, y0 + 0.16, z) * CFrame.Angles(0, 0, math.rad(90)), Color = leaves[1], Material = Enum.Material.Grass, CanCollide = false, CastShadow = false })
	end
end
math.randomseed(7)

-- ------------------------------------------------------------------ CAR CATALOGUE
-- len/width/height of the body, cabin size and position, nose wedge, wing, price, top speed (studs/s)
local CARS = {
	{ id = "solaris", name = "Solaris GT", len = 15, w = 6.6, h = 2.2, cab = { 6, 1.6, 0.6 }, wing = false, price = 0, top = 120, acc = 34, turn = 1.9, tag = "Esportivo" },
	{ id = "klassik", name = "Klassik 73", len = 13.5, w = 6.2, h = 2.4, cab = { 5.6, 1.9, 1.2 }, wing = false, round = true, price = 0, top = 100, acc = 28, turn = 2.0, tag = "Clássico" },
	{ id = "bravo", name = "Bravo V8", len = 16, w = 6.8, h = 2.4, cab = { 5.5, 1.7, 1.6 }, wing = true, price = 0, top = 125, acc = 36, turn = 1.7, tag = "Muscle" },
	{ id = "titan", name = "Titan X", len = 16, w = 7, h = 3.4, cab = { 9, 2.4, 0.8 }, wing = false, tall = true, price = 0, top = 95, acc = 26, turn = 1.6, tag = "SUV" },
	{ id = "luxo", name = "Luxo S", len = 17, w = 6.8, h = 2.4, cab = { 8, 2.0, 0.4 }, wing = false, price = 300, top = 115, acc = 30, turn = 1.7, tag = "Luxo" },
	{ id = "nova", name = "Nova E", len = 15, w = 6.6, h = 2.3, cab = { 8.5, 1.8, 0 }, wing = false, price = 500, top = 130, acc = 44, turn = 1.9, tag = "Elétrico" },
	{ id = "vortex", name = "Vortex R", len = 16, w = 7.2, h = 1.8, cab = { 5, 1.4, -0.4 }, wing = true, wedge = true, price = 800, top = 150, acc = 42, turn = 2.0, tag = "Supercarro" },
	{ id = "aero", name = "Aero LM", len = 17, w = 7.2, h = 1.9, cab = { 4.5, 1.5, -0.8 }, wing = true, wedge = true, stripe = true, price = 1200, top = 160, acc = 40, turn = 1.9, tag = "Corrida" },
}
local CAR_BY_ID = {}
for _, c in ipairs(CARS) do CAR_BY_ID[c.id] = c end
local catalogue = Instance.new("StringValue")
catalogue.Name = "CatalogoBlocos" -- (not "Catalogo": that is the dealership ModuleScript)
do
	local ids = {}
	for _, c in ipairs(CARS) do
		table.insert(ids, c.id .. "|" .. c.name .. "|" .. c.price .. "|" .. c.top .. "|" .. c.acc .. "|" .. c.tag)
	end
	catalogue.Value = table.concat(ids, ";")
end
catalogue.Parent = ReplicatedStorage

-- Build a car model. driveable=false makes a parked showcase car.
local function buildCar(spec, color, cf, driveable, livery)
	local m = Instance.new("Model")
	m.Name = spec.name
	local L, W, H = spec.len, spec.w, spec.h
	local wheelR = spec.tall and 1.7 or 1.35
	local GB = -0.6 -- bottom of the chassis box = ground level
	local root = Instance.new("Part")
	root.Name = "Chassi"
	root.Size = V(W - 0.4, 1.2, L - 0.6)
	root.CFrame = cf * CFrame.new(0, 0.6, 0)
	root.Transparency = 1
	root.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.05, 0, 1, 1)
	root.Anchored = not driveable
	root.Parent = m
	m.PrimaryPart = root
	local function vis(size, offset, colr, mat, extra)
		local p = Instance.new(extra and extra.wedge and "WedgePart" or "Part")
		p.Size = size
		p.CFrame = root.CFrame * offset
		p.Color = colr
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Reflectance = (mat == nil) and 0.08 or 0
		p.CanCollide = false
		p.Massless = true
		p.Anchored = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if extra and extra.shape then p.Shape = extra.shape end
		p.Parent = m
		local wd = Instance.new("WeldConstraint")
		wd.Part0 = root
		wd.Part1 = p
		wd.Parent = p
		return p
	end
	local paint = color
	local dark = rgb(20, 20, 24)
	-- lower body
	local BH = H * 0.62 + 0.5 -- body height
	local bodyY = GB + wheelR * 0.9 + (spec.tall and 0.5 or 0) + BH / 2
	vis(V(W, BH, L), CFrame.new(0, bodyY, 0), paint)
	-- hood and trunk slopes
	local noseLen = spec.wedge and 4.5 or 3.2
	vis(V(W - 0.2, 0.7, noseLen), CFrame.new(0, bodyY + BH / 2 + 0.25, -L / 2 + noseLen / 2) * CFrame.Angles(0, math.rad(180), 0), paint, nil, { wedge = true })
	-- side skirts / bumpers
	vis(V(W + 0.1, 0.45, L - 4), CFrame.new(0, bodyY - BH / 2 + 0.1, 0), dark)
	vis(V(W - 0.6, 0.6, 0.5), CFrame.new(0, bodyY - 0.2, -L / 2 - 0.1), dark)
	vis(V(W - 0.6, 0.6, 0.5), CFrame.new(0, bodyY - 0.2, L / 2 + 0.1), dark)
	-- cabin: glass greenhouse with a roof in the body colour
	local cl, ch, cz = spec.cab[1], spec.cab[2], spec.cab[3]
	local cabY = bodyY + BH / 2 + ch / 2
	vis(V(W - 1.0, ch, cl), CFrame.new(0, cabY, cz), rgb(25, 30, 38), Enum.Material.Glass).Transparency = 0.25
	vis(V(W - 1.3, 0.25, cl - 1.6), CFrame.new(0, cabY + ch / 2 + 0.05, cz + 0.3), paint)
	vis(V(W - 1.0, ch * 1.02, 1.6), CFrame.new(0, cabY, cz - cl / 2 - 0.6) * CFrame.Angles(0, math.rad(180), 0), rgb(25, 30, 38), Enum.Material.Glass, { wedge = true }).Transparency = 0.25
	vis(V(W - 1.0, ch * 1.02, 1.4), CFrame.new(0, cabY, cz + cl / 2 + 0.5), rgb(25, 30, 38), Enum.Material.Glass, { wedge = true }).Transparency = 0.25
	if spec.round then
		vis(V(W - 0.6, 1.2, 4), CFrame.new(0, bodyY + BH / 2 + 0.3, L / 2 - 2.2), paint, nil, { wedge = true })
	end
	-- wing
	if spec.wing then
		vis(V(W - 0.4, 0.2, 1.4), CFrame.new(0, bodyY + BH / 2 + 1.6, L / 2 - 1), dark)
		for _, s in ipairs({ -1, 1 }) do vis(V(0.2, 1.4, 0.5), CFrame.new(s * (W / 2 - 1), bodyY + BH / 2 + 0.8, L / 2 - 1), dark) end
	end
	-- livery stripes (racing look)
	if livery or spec.stripe then
		local sc = livery or rgb(255, 140, 0)
		vis(V(1.4, BH + 0.04, L + 0.02), CFrame.new(0, bodyY + 0.02, 0), sc)
		vis(V(1.4, 0.3, cl - 1.5), CFrame.new(0, cabY + ch / 2 + 0.12, cz + 0.3), sc)
	end
	-- lights
	local heads = {}
	for _, s in ipairs({ -1, 1 }) do
		local hl = vis(V(1.5, 0.45, 0.2), CFrame.new(s * (W / 2 - 1.1), bodyY + 0.25, -L / 2 - 0.02), rgb(255, 250, 235), Enum.Material.Neon)
		local spot = light(hl, rgb(255, 245, 225), 60, 3, "SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 60
		spot.Enabled = false
		table.insert(heads, spot)
		local tl = vis(V(1.6, 0.4, 0.2), CFrame.new(s * (W / 2 - 1.1), bodyY + 0.3, L / 2 + 0.02), rgb(255, 30, 40), Enum.Material.Neon)
		tl.Name = "Lanterna"
	end
	-- wheels (visual) with rims
	local wheels = {}
	for _, wx in ipairs({ -1, 1 }) do
		for _, wz in ipairs({ -1, 1 }) do
			local off = CFrame.new(wx * (W / 2 - 0.45), GB + wheelR, wz * (L / 2 - 2.8))
			local tyre = vis(V(1.1, wheelR * 2, wheelR * 2), off, rgb(22, 22, 22), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder })
			local rim = vis(V(1.15, wheelR * 1.3, wheelR * 1.3), off, rgb(200, 200, 205), Enum.Material.Metal, { shape = Enum.PartType.Cylinder })
			rim.Reflectance = 0.3
			tyre.Name = "Roda"
			table.insert(wheels, tyre)
		end
	end
	if driveable then
		local seat = Instance.new("VehicleSeat")
		seat.Name = "Banco"
		seat.Size = V(2, 0.4, 2)
		seat.CFrame = root.CFrame * CFrame.new(-1.2, bodyY + BH / 2 - 0.6, cz + 0.6)
		seat.Transparency = 1
		seat.CanCollide = false
		seat.Massless = true
		seat.MaxSpeed = 0
		seat.Torque = 0
		seat.HeadsUpDisplay = false
		seat.Parent = m
		local wd = Instance.new("WeldConstraint")
		wd.Part0 = root
		wd.Part1 = seat
		wd.Parent = seat
		local pas = Instance.new("Seat")
		pas.Name = "Carona"
		pas.Size = V(2, 0.4, 2)
		pas.CFrame = root.CFrame * CFrame.new(1.2, bodyY + BH / 2 - 0.6, cz + 0.6)
		pas.Transparency = 1
		pas.CanCollide = false
		pas.Massless = true
		pas.Parent = m
		local wd2 = Instance.new("WeldConstraint")
		wd2.Part0 = root
		wd2.Part1 = pas
		wd2.Parent = pas
		-- driving constraints, controlled by the driver's client
		local att = Instance.new("Attachment")
		att.Name = "Motor"
		att.Parent = root
		local lv = Instance.new("LinearVelocity")
		lv.Name = "Tracao"
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		lv.PrimaryTangentAxis = V(1, 0, 0)
		lv.SecondaryTangentAxis = V(0, 0, 1)
		lv.PlaneVelocity = Vector2.new(0, 0)
		lv.MaxForce = 4e5
		lv.Parent = root
		local av = Instance.new("AngularVelocity")
		av.Name = "Direcao"
		av.Attachment0 = att
		av.RelativeTo = Enum.ActuatorRelativeTo.World
		av.AngularVelocity = V(0, 0, 0)
		av.MaxTorque = 5e6
		av.Parent = root
		m:SetAttribute("Top", spec.top)
		m:SetAttribute("Acc", spec.acc)
		m:SetAttribute("Turn", spec.turn)
		m:SetAttribute("Car", true)
		m:SetAttribute("Nome", spec.name)
		-- a ProximityPrompt to get in
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Dirigir"
		pp.ObjectText = spec.name
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 14
		pp.RequiresLineOfSight = false
		pp.Parent = root
		pp.Triggered:Connect(function(plr)
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			if hum and not seat.Occupant then seat:Sit(hum) elseif hum and not pas.Occupant then pas:Sit(hum) end
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occ = seat.Occupant
			if occ then
				local plr = Players:GetPlayerFromCharacter(occ.Parent)
				if plr then
					pcall(function() root:SetNetworkOwner(plr) end)
				end
				pp.Enabled = false
			else
				lv.PlaneVelocity = Vector2.new(0, 0)
				av.AngularVelocity = V(0, 0, 0)
				pcall(function() root:SetNetworkOwner(nil) end)
				pp.Enabled = true
			end
		end)
	end
	m:SetAttribute("Heads", #heads)
	for _, h in ipairs(heads) do table.insert(nightLights, { l = h, car = true }) end
	m.Parent = driveable and carsFolder or map
	return m
end

-- ------------------------------------------------------------------ MEET LOT "Encontro Solaris" (spawn)
local PALETTE = { rgb(235, 235, 240), rgb(20, 20, 24), rgb(200, 30, 40), rgb(30, 90, 200), rgb(120, 200, 230), rgb(250, 160, 30), rgb(40, 160, 90), rgb(120, 60, 180), rgb(210, 190, 150), rgb(160, 165, 172) }
-- ------------------------------------------------------------------ VEHICLES for the FORTUNE spawner
-- The cars in ServerStorage.Vehicles come from the vehicle pack, cleaned of every
-- script and fitted with a clean A-Chassis 6C. Here they get their menu category,
-- then the spawner is started.
local ServerStorage = game:GetService("ServerStorage")
-- the spawner menu groups the cars by the dealership categories; the paint parts of
-- each car are tagged once here, before the spawner copies the cars for its menu
local CatalogoV = require(ReplicatedStorage:WaitForChild("Catalogo"))
local vehicles = ServerStorage:WaitForChild("Vehicles")
-- some cars came with their physics joints set to Visible (blue circles and arrows in the
-- game) and "install guide" pictures on the wheels: hide/remove those helpers
local function hideHelpers(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Constraint") or d:IsA("Attachment") then
			d.Visible = false
		elseif (d:IsA("Decal") or d:IsA("Texture")) and d.Name == "Install_Guide" then
			d:Destroy()
		end
	end
end
for _, v in ipairs(vehicles:GetChildren()) do
	hideHelpers(v)
	local info = CatalogoV.info(v.Name)
	v:SetAttribute("CarCategory", info and info.categoria or "Populares")
	local n = CatalogoV.marcarPintura(v)
	if n == 0 then warn("[Porto Solaris] sem peças de pintura: " .. v.Name) end
end
local SHOWCASE = vehicles:GetChildren()
-- parked copy of a real car for the meet lot and the showroom (no scripts, anchored)
-- extent of a model along a world axis (min, max)
local function extentAlong(m, axis)
	local lo, hi = math.huge, -math.huge
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local c = p.CFrame
			local half = 0.5 * (math.abs(c.RightVector:Dot(axis)) * p.Size.X + math.abs(c.UpVector:Dot(axis)) * p.Size.Y + math.abs(c.LookVector:Dot(axis)) * p.Size.Z)
			local d = p.Position:Dot(axis)
			lo = math.min(lo, d - half)
			hi = math.max(hi, d + half)
		end
	end
	return lo, hi
end
local function showcase(cf, index, name)
	if #SHOWCASE == 0 then return nil end
	local src = name and vehicles:FindFirstChild(name) or SHOWCASE[((index or math.random(1, 1000)) - 1) % #SHOWCASE + 1]
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			if d:IsA("VehicleSeat") or d:IsA("Seat") then d.Disabled = true end
			-- suspension guide parts are hidden by the chassis scripts, which parked cars do not run
			if d:FindFirstAncestor("SuspensionGeometry") then d.Transparency = 1 end
		end
	end
	local seat = m:FindFirstChild("DriveSeat")
	if seat then m.PrimaryPart = seat end
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- (streaming: the whole car or nothing)
	-- rest the car on its wheels: lowest wheel bottom goes to the height of cf
	m:PivotTo(cf * CFrame.new(0, 0, 0) * (m:GetPivot() - m:GetPivot().Position))
	-- turn the car so its length runs along the spot (cf's look direction)
	local a1, a2 = extentAlong(m, cf.LookVector)
	local b1, b2 = extentAlong(m, cf.RightVector)
	if (b2 - b1) > (a2 - a1) then
		m:PivotTo(CFrame.new(m:GetPivot().Position) * CFrame.Angles(0, math.rad(90), 0) * (m:GetPivot() - m:GetPivot().Position))
	end
	local low = nil
	local wheels = m:FindFirstChild("Wheels")
	if wheels then
		for _, w in ipairs(wheels:GetChildren()) do
			if w:IsA("BasePart") then
				local b = w.Position.Y - math.max(w.Size.Y, w.Size.Z) / 2
				low = low and math.min(low, b) or b
			end
		end
	end
	if not low then
		local bcf, size = m:GetBoundingBox()
		low = bcf.Position.Y - size.Y / 2
	end
	m:PivotTo(m:GetPivot() + V(0, cf.Position.Y - low, 0))
	local bcf = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + V(cf.Position.X - bcf.Position.X, 0, cf.Position.Z - bcf.Position.Z))
	m.Parent = map
	return m
end
do
	local spawnerScript = game:GetService("ServerScriptService"):FindFirstChild("SpawnerServer")
	if spawnerScript then
		pcall(function() spawnerScript.Enabled = true end)
		pcall(function() spawnerScript.Disabled = false end)
	end
end

-- paint shop: recolour the car you are sitting in
local Paint = remote("Paint")
Paint.OnServerEvent:Connect(function(plr, colorIndex, liveryIndex)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:IsA("VehicleSeat")) then
		Notify:FireClient(plr, "needcar")
		return
	end
	local car = seat.Parent
	local colr = PALETTE[tonumber(colorIndex) or 1] or PALETTE[1]
	local li = tonumber(liveryIndex) or 0
	for _, p in ipairs(car:GetDescendants()) do
		if p:IsA("BasePart") then
			if p.Name == "Pintura" then p.Color = colr end
			if p.Name == "Faixa" then
				if li > 0 then p.Color = PALETTE[li] p.Transparency = 0 else p.Transparency = 1 end
			end
		end
	end
	Notify:FireClient(plr, "painted")
end)

do
	local cx, cz = 45, 0
	part({ Size = V(150, 0.3, 100), Position = V(cx + 60, 0.12, cz), Color = rgb(46, 48, 52), Material = Enum.Material.Asphalt })
	-- parking stalls, two long rows facing each other plus one middle row
	local stall = 0
	for row = -1, 1 do
		for i = 0, 11 do
			local x = cx + 6 + i * 10
			local z = cz + row * 30
			part({ Size = V(0.4, 0.32, 16), Position = V(x - 5, 0.14, z), Color = rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic, CanCollide = false })
			if i == 11 then part({ Size = V(0.4, 0.32, 16), Position = V(x + 5, 0.14, z), Color = rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic, CanCollide = false }) end
			stall = stall + 1
			-- showcase cars parked in about half the stalls
			if math.random() < 0.3 then
				showcase(CFrame.new(x, 0.3, z) * CFrame.Angles(0, row == 1 and math.rad(180) or 0, 0))
			else
				local mark = part({ Name = "Vaga", Size = V(9, 0.33, 15), Position = V(x, 0.14, z), Color = rgb(46, 48, 52), Material = Enum.Material.Asphalt, CanCollide = false, Transparency = 1 })
				mark:SetAttribute("Vaga", true)
			end
		end
	end
	-- curbs, planters and palms around the lot (like the reference)
	for _, z in ipairs({ -50, 50 }) do
		part({ Size = V(150, 0.6, 3), Position = V(cx + 60, 0.3, z), Color = rgb(190, 180, 160), Material = Enum.Material.Concrete })
		for i = 0, 6 do
			palm(cx - 10 + i * 24, z + (z > 0 and 3 or -3))
		end
	end
	-- light poles inside the lot
	for i = 0, 3 do
		for _, z in ipairs({ -15, 15 }) do lamp(cx + 10 + i * 34, z, 0) end
	end
	-- entrance arch with the event name
	local a1 = part({ Size = V(2, 18, 2), Position = V(cx - 16, 9, -18), Color = rgb(30, 30, 34), Material = Enum.Material.Metal })
	local a2 = part({ Size = V(2, 18, 2), Position = V(cx - 16, 9, 18), Color = rgb(30, 30, 34), Material = Enum.Material.Metal })
	local banner = part({ Size = V(1, 5, 38), CFrame = CFrame.new(cx - 16, 16, 0) * CFrame.Angles(0, math.rad(-90), 0), Color = rgb(15, 15, 18), Material = Enum.Material.SmoothPlastic })
	sign(banner, "PORTO SOLARIS • CAR MEET", rgb(255, 200, 60))
	local neon = part({ Size = V(1.1, 0.4, 38), Position = V(cx - 16, 13.4, 0), Color = rgb(255, 120, 40), Material = Enum.Material.Neon })
	local _ = a1 and a2 and neon
	-- DJ / stage corner
	part({ Size = V(16, 1.2, 12), Position = V(cx + 128, 0.6, -30), Color = rgb(30, 30, 34), Material = Enum.Material.DiamondPlate })
	for i = 0, 3 do
		local spk = part({ Size = V(2.5, 5, 2.5), Position = V(cx + 122 + i * 4, 3.7, -35), Color = rgb(15, 15, 15), Material = Enum.Material.SmoothPlastic })
		local led = part({ Size = V(2.6, 0.3, 2.6), Position = spk.Position + V(0, 2.6, 0), Color = rgb(170, 60, 255), Material = Enum.Material.Neon })
		light(led, rgb(170, 60, 255), 18, 2)
	end
end
local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = V(10, 0.4, 10)
spawn.Position = V(30, 0.3, 0)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Duration = 0
spawn.Parent = map

-- ------------------------------------------------------------------ GAS STATION "Posto Aurora"
do
	local cx, cz = 260, -60
	part({ Size = V(70, 0.3, 50), Position = V(cx, 0.12, cz), Color = rgb(70, 72, 76), Material = Enum.Material.Concrete })
	-- canopy
	local can = part({ Size = V(44, 2.2, 26), Position = V(cx, 14, cz), Color = rgb(245, 245, 245), Material = Enum.Material.SmoothPlastic })
	part({ Size = V(44.2, 0.9, 26.2), Position = V(cx, 13.2, cz), Color = rgb(210, 30, 40), Material = Enum.Material.SmoothPlastic })
	for i = -1, 1 do
		for j = -1, 1, 2 do
			local strip = part({ Size = V(10, 0.15, 1.2), Position = V(cx + i * 14, 12.8, cz + j * 6), Color = rgb(255, 255, 255), Material = Enum.Material.Neon })
			local l = light(strip, rgb(255, 250, 240), 26, 2.5, "SpotLight")
			l.Face = Enum.NormalId.Bottom
			l.Angle = 120
		end
	end
	sign(part({ Size = V(16, 3, 0.4), CFrame = CFrame.new(cx, 14, cz - 13.3) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(210, 30, 40), Material = Enum.Material.SmoothPlastic }), "POSTO AURORA", rgb(255, 255, 255))
	for _, x in ipairs({ -18, 18 }) do
		for _, z in ipairs({ -10, 10 }) do
			part({ Size = V(1.6, 13, 1.6), Position = V(cx + x, 6.5, cz + z), Color = rgb(235, 235, 235), Material = Enum.Material.SmoothPlastic })
		end
	end
	-- pumps on islands
	for i = -1, 1 do
		part({ Size = V(3, 0.6, 12), Position = V(cx + i * 14, 0.4, cz), Color = rgb(180, 180, 175), Material = Enum.Material.Concrete })
		for _, z in ipairs({ -3, 3 }) do
			local pump = part({ Size = V(1.8, 5, 2.4), Position = V(cx + i * 14, 3.1, cz + z), Color = rgb(235, 235, 235), Material = Enum.Material.SmoothPlastic })
			part({ Size = V(1.85, 1.6, 2.45), Position = pump.Position + V(0, 1.2, 0), Color = rgb(210, 30, 40), Material = Enum.Material.SmoothPlastic })
			local scr = part({ Size = V(1.9, 0.8, 1.4), Position = pump.Position + V(0, 0.2, 0), Color = rgb(40, 220, 120), Material = Enum.Material.Neon })
			local _ = scr
		end
	end
	-- convenience store
	part({ Size = V(30, 9, 14), Position = V(cx, 4.5, cz + 28), Color = rgb(230, 225, 215), Material = Enum.Material.Concrete })
	local glass = part({ Size = V(26, 6, 0.4), Position = V(cx, 3.6, cz + 20.9), Color = rgb(150, 200, 220), Material = Enum.Material.Glass, Transparency = 0.3 })
	light(glass, rgb(255, 240, 210), 20, 1.5)
	sign(part({ Size = V(18, 2.5, 0.3), CFrame = CFrame.new(cx, 8.2, cz + 20.8) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(20, 20, 20), Material = Enum.Material.SmoothPlastic }), "LOJA 24H", rgb(255, 210, 60))
	-- price totem
	local tot = part({ Size = V(4, 14, 1), Position = V(cx + 30, 7, cz - 22), Color = rgb(210, 30, 40), Material = Enum.Material.SmoothPlastic })
	sign(tot, "AURORA\n5,99", rgb(255, 255, 255))
	for i = 1, 4 do palm(cx - 34, cz - 24 + i * 12) end
end

-- ------------------------------------------------------------------ CONCESSIONÁRIA "Solaris Motors"
-- Glass dealership facing the cross avenue: plaza with outdoor cars, showroom with a
-- hero turntable and 4 lit bays (real 3D cars), reception counter where the catalogue
-- opens, lounge, and a closed inspection studio behind the back wall where each
-- player's client shows the car chosen in the catalogue.
local Catalogo = require(ReplicatedStorage:WaitForChild("Catalogo"))
local turntables = {}
local DEALER = { x1 = -310, x2 = -130, z1 = -84, z2 = 6, h = 24 }
local STUDIO = V(-220, 0.9, 40) -- top centre of the studio turntable
local EXIT = CFrame.new(V(-160, 3, -104)) * CFrame.Angles(0, math.rad(-90), 0) -- vehicle pick-up spot, facing +X
do
	local X0 = -220
	local white = rgb(236, 236, 238)
	local steel = rgb(38, 40, 46)
	local glassC = rgb(150, 190, 210)
	-- plaza and driveway
	part({ Size = V(230, 0.3, 37), Position = V(X0, 0.12, -102.5), Color = rgb(120, 122, 126), Material = Enum.Material.Concrete })
	for i = 0, 10 do
		part({ Size = V(0.4, 0.32, 14), Position = V(-322 + i * 9, 0.14, -108), Color = rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	-- floor: polished dark stone with thin grout lines
	part({ Size = V(180, 0.4, 90), Position = V(X0, 0.2, -39), Color = rgb(52, 54, 58), Material = Enum.Material.Marble, Reflectance = 0.18 })
	for x = DEALER.x1 + 10, DEALER.x2 - 10, 10 do
		part({ Size = V(0.12, 0.02, 90), Position = V(x, 0.41, -39), Color = rgb(30, 31, 34), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
	end
	for z = DEALER.z1 + 10, DEALER.z2 - 10, 10 do
		part({ Size = V(180, 0.02, 0.12), Position = V(X0, 0.41, z), Color = rgb(30, 31, 34), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
	end
	-- roof, fascia and front canopy with an LED edge
	part({ Size = V(184, 1.5, 94), Position = V(X0, DEALER.h + 0.75, -39), Color = rgb(46, 48, 52), Material = Enum.Material.Concrete })
	part({ Size = V(184, 4, 1), Position = V(X0, DEALER.h - 1.6, DEALER.z1 - 0.5), Color = steel, Material = Enum.Material.Metal })
	part({ Size = V(120, 0.8, 12), Position = V(X0, 20.6, DEALER.z1 - 6), Color = rgb(30, 32, 36), Material = Enum.Material.Metal })
	local edge = part({ Size = V(120, 0.3, 0.3), Position = V(X0, 20.2, DEALER.z1 - 11.9), Color = rgb(255, 210, 120), Material = Enum.Material.Neon })
	local _ = edge
	for _, x in ipairs({ -275, -165 }) do
		part({ Size = V(1, 20.2, 1), Position = V(x, 10.1, DEALER.z1 - 11.5), Color = steel, Material = Enum.Material.Metal })
	end
	for i = -2, 2 do
		local dl = part({ Size = V(2.4, 0.15, 2.4), Position = V(X0 + i * 22, 20.15, DEALER.z1 - 6), Color = rgb(255, 245, 225), Material = Enum.Material.Neon })
		local l = light(dl, rgb(255, 236, 210), 24, 1.6, "SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Angle = 90
		table.insert(nightLights, { l = l })
	end
	local fascia = part({ Size = V(70, 3.4, 0.4), CFrame = CFrame.new(X0, DEALER.h - 1.6, DEALER.z1 - 1.25), Color = rgb(15, 16, 20), Material = Enum.Material.SmoothPlastic })
	sign(fascia, "SOLARIS MOTORS", rgb(120, 200, 255))
	-- glass front (door gap in the middle), glass east side, mullions
	local function glass(size, pos)
		return part({ Size = size, Position = pos, Color = glassC, Material = Enum.Material.Glass, Transparency = 0.62, Reflectance = 0.12 })
	end
	for _, seg in ipairs({ { DEALER.x1, X0 - 8 }, { X0 + 8, DEALER.x2 } }) do
		local w = seg[2] - seg[1]
		glass(V(w, 20, 0.3), V(seg[1] + w / 2, 10.4, DEALER.z1))
	end
	glass(V(0.3, 20, 90), V(DEALER.x2, 10.4, -39))
	for x = DEALER.x1, DEALER.x2, 12 do
		part({ Size = V(0.7, 20.4, 0.7), Position = V(x, 10.6, DEALER.z1), Color = steel, Material = Enum.Material.Metal })
	end
	for z = DEALER.z1, DEALER.z2, 12 do
		part({ Size = V(0.7, 20.4, 0.7), Position = V(DEALER.x2, 10.6, z), Color = steel, Material = Enum.Material.Metal })
	end
	part({ Size = V(180, 0.7, 0.7), Position = V(X0, 20.6, DEALER.z1), Color = steel, Material = Enum.Material.Metal })
	part({ Size = V(0.7, 0.7, 90), Position = V(DEALER.x2, 20.6, -39), Color = steel, Material = Enum.Material.Metal })
	-- automatic sliding doors (open as you approach, on every client)
	for _, s in ipairs({ -1, 1 }) do
		local door = glass(V(8, 12, 0.25), V(X0 + s * 4, 6.4, DEALER.z1 - 0.4))
		door.Name = "PortaAutomatica"
		door:SetAttribute("Lado", s)
		door.CanCollide = false
	end
	part({ Size = V(16.6, 0.8, 0.8), Position = V(X0, 12.8, DEALER.z1 - 0.4), Color = steel, Material = Enum.Material.Metal })
	-- west and back walls (white, with a dark plinth)
	part({ Size = V(1, DEALER.h, 90), Position = V(DEALER.x1, DEALER.h / 2, -39), Color = white, Material = Enum.Material.SmoothPlastic })
	part({ Size = V(180, DEALER.h, 1), Position = V(X0, DEALER.h / 2, DEALER.z2), Color = white, Material = Enum.Material.SmoothPlastic })
	part({ Size = V(0.3, 1, 90), Position = V(DEALER.x1 + 0.6, 0.9, -39), Color = steel, Material = Enum.Material.SmoothPlastic })
	part({ Size = V(180, 1, 0.3), Position = V(X0, 0.9, DEALER.z2 - 0.6), Color = steel, Material = Enum.Material.SmoothPlastic })
	-- ceiling: linear LED strips and a big ring light above the hero turntable
	for _, x in ipairs({ -290, -255, -185, -150 }) do
		part({ Size = V(1.2, 0.25, 70), Position = V(x, DEALER.h - 0.15, -40), Color = rgb(255, 250, 240), Material = Enum.Material.Neon, CastShadow = false })
	end
	local function ring(cx, y, cz, r, col)
		local n = 20
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local seg = 2 * math.pi * r / n + 0.2
			part({ Size = V(0.6, 0.6, seg), CFrame = CFrame.new(cx + math.cos(a) * r, y, cz + math.sin(a) * r) * CFrame.Angles(0, -a, 0), Color = col, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		end
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			part({ Size = V(0.1, DEALER.h - y, 0.1), Position = V(cx + math.cos(a) * r, (DEALER.h + y) / 2, cz + math.sin(a) * r), Color = steel, Material = Enum.Material.Metal, CanCollide = false })
		end
	end
	ring(X0, 17, -50, 13, rgb(255, 250, 240))
	ring(X0, 18.5, -50, 8, rgb(255, 250, 240))
	-- key lights for the cars (with shadows)
	local function spot(pos, target, bright)
		local fixture = part({ Shape = Enum.PartType.Cylinder, Size = V(1.4, 1.2, 1.2), CFrame = CFrame.lookAt(pos, target) * CFrame.Angles(0, math.rad(90), 0), Color = rgb(25, 25, 28), Material = Enum.Material.Metal, CanCollide = false })
		local holder = part({ Size = V(0.5, 0.5, 0.5), CFrame = CFrame.lookAt(pos, target), Transparency = 1, CanCollide = false })
		local l = light(holder, rgb(255, 246, 232), 48, bright or 4, "SpotLight")
		l.Face = Enum.NormalId.Front
		l.Angle = 55
		l.Shadows = true
		local _ = fixture
	end
	spot(V(X0 - 14, 21, -66), V(X0, 1, -50), 5)
	spot(V(X0 + 14, 21, -34), V(X0, 1, -50), 5)
	-- hero turntable (spun by each client) with a lit rim
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.6, 26, 26), CFrame = CFrame.new(X0, 0.7, -50) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(28, 29, 33), Material = Enum.Material.Metal, Reflectance = 0.25 })
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.12, 26.6, 26.6), CFrame = CFrame.new(X0, 0.48, -50) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(120, 200, 255), Material = Enum.Material.Neon, CastShadow = false })
	local hero = showcase(CFrame.new(X0, 1.0, -50), nil, "Mistral W16")
	if hero then
		hero:SetAttribute("Giro", 0.25)
		table.insert(turntables, hero)
	end
	-- four display bays: white platform with an LED edge, two spot lights and a price stand
	local BAYS = { { -276, -62, "Brava Hellstar" }, { -276, -24, "Toro SUV" }, { -164, -62, "Sora GT" }, { -164, -24, "Cadenza V" } }
	for _, b in ipairs(BAYS) do
		local bx, bz, carName = b[1], b[2], b[3]
		part({ Size = V(20, 0.5, 30), Position = V(bx, 0.65, bz), Color = rgb(242, 242, 244), Material = Enum.Material.SmoothPlastic, Reflectance = 0.05 })
		for _, s in ipairs({ -1, 1 }) do
			part({ Size = V(20.2, 0.12, 0.25), Position = V(bx, 0.62, bz + s * 15), Color = rgb(255, 60, 70), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false })
			part({ Size = V(0.25, 0.12, 30.2), Position = V(bx + s * 10, 0.62, bz), Color = rgb(255, 60, 70), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false })
		end
		showcase(CFrame.new(bx, 0.9, bz), nil, carName)
		spot(V(bx - 8, 21, bz - 12), V(bx, 1, bz), 3)
		spot(V(bx + 8, 21, bz + 12), V(bx, 1, bz), 3)
		local info = Catalogo.info(carName)
		if info then
			local side = bx < X0 and 1 or -1
			local stand = part({ Size = V(0.4, 4, 3), CFrame = CFrame.new(bx + side * 12, 2.4, bz - 10), Color = rgb(20, 20, 24), Material = Enum.Material.SmoothPlastic })
			part({ Size = V(1.6, 0.4, 1.6), Position = V(bx + side * 12, 0.6, bz - 10), Color = steel, Material = Enum.Material.Metal })
			local sg = Instance.new("SurfaceGui")
			sg.Face = side > 0 and Enum.NormalId.Right or Enum.NormalId.Left
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 50
			sg.LightInfluence = 0
			sg.Parent = stand
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, -16, 1, -16)
			t.Position = UDim2.new(0, 8, 0, 8)
			t.BackgroundTransparency = 1
			t.RichText = true
			t.TextScaled = true
			t.Font = Enum.Font.GothamBold
			t.TextColor3 = rgb(255, 255, 255)
			t.Text = string.format('<font color="#9fb0c0">%s</font>\n%s\n<font color="#5fe08a">%s</font>', info.marca, info.modelo, info.preco > 0 and ("💰 " .. Catalogo.formatar(info.preco)) or "GRÁTIS")
			t.Parent = sg
		end
	end
	-- reception counter with monitors, logo wall and the green "catalogue" area
	local cz = -4
	part({ Size = V(40, 3.6, 4), Position = V(X0, 2.2, cz), Color = rgb(245, 245, 247), Material = Enum.Material.SmoothPlastic })
	part({ Size = V(40.6, 0.4, 4.6), Position = V(X0, 4.2, cz), Color = rgb(150, 105, 70), Material = Enum.Material.WoodPlanks })
	part({ Size = V(40.2, 0.2, 0.2), Position = V(X0, 0.7, cz - 2.05), Color = rgb(120, 200, 255), Material = Enum.Material.Neon, CastShadow = false })
	for i = -1, 1 do
		local mon = part({ Size = V(3.2, 2, 0.2), CFrame = CFrame.new(X0 + i * 12, 5.6, cz + 0.6), Color = rgb(15, 15, 18), Material = Enum.Material.SmoothPlastic })
		part({ Size = V(3, 1.8, 0.05), Position = V(X0 + i * 12, 5.6, cz + 0.48), Color = rgb(60, 130, 200), Material = Enum.Material.Neon, CastShadow = false })
		part({ Size = V(0.3, 1, 0.3), Position = V(X0 + i * 12, 4.7, cz + 0.6), Color = steel, Material = Enum.Material.Metal })
		local _ = mon
		-- chairs behind the counter
		part({ Size = V(2.2, 0.5, 2.2), Position = V(X0 + i * 12, 2.4, cz + 3.4), Color = rgb(30, 30, 34), Material = Enum.Material.Fabric })
		part({ Size = V(2.2, 2.6, 0.4), Position = V(X0 + i * 12, 3.9, cz + 4.5), Color = rgb(30, 30, 34), Material = Enum.Material.Fabric })
		part({ Size = V(0.4, 2.2, 0.4), Position = V(X0 + i * 12, 1.2, cz + 3.4), Color = steel, Material = Enum.Material.Metal })
	end
	local logoWall = part({ Size = V(60, 14, 0.6), CFrame = CFrame.new(X0, 9, DEALER.z2 - 0.8) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(22, 24, 28), Material = Enum.Material.SmoothPlastic })
	local lg = Instance.new("SurfaceGui")
	lg.Face = Enum.NormalId.Front
	lg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	lg.PixelsPerStud = 25
	lg.LightInfluence = 0
	lg.Parent = logoWall
	local lt = Instance.new("TextLabel")
	lt.Size = UDim2.new(1, 0, 0.62, 0)
	lt.BackgroundTransparency = 1
	lt.Text = "SOLARIS MOTORS"
	lt.Font = Enum.Font.GothamBlack
	lt.TextScaled = true
	lt.TextColor3 = rgb(255, 255, 255)
	lt.Parent = lg
	local ls = lt:Clone()
	ls.Size = UDim2.new(1, 0, 0.22, 0)
	ls.Position = UDim2.new(0, 0, 0.66, 0)
	ls.Font = Enum.Font.GothamBold
	ls.Text = "CONCESSIONÁRIA OFICIAL • PORTO SOLARIS"
	ls.TextColor3 = rgb(120, 200, 255)
	ls.Parent = lg
	part({ Size = V(62, 0.3, 0.3), Position = V(X0, 1.9, DEALER.z2 - 1.2), Color = rgb(120, 200, 255), Material = Enum.Material.Neon, CastShadow = false })
	part({ Size = V(62, 0.3, 0.3), Position = V(X0, 16.1, DEALER.z2 - 1.2), Color = rgb(120, 200, 255), Material = Enum.Material.Neon, CastShadow = false })
	local pad = part({ Name = "AreaCatalogo", Size = V(26, 0.12, 10), Position = V(X0, 0.47, -13), Color = rgb(40, 200, 90), Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false, CastShadow = false })
	local padIn = part({ Size = V(24.4, 0.13, 8.4), Position = V(X0, 0.48, -13), Color = rgb(20, 90, 45), Material = Enum.Material.SmoothPlastic, Transparency = 0.2, CanCollide = false, CastShadow = false })
	local _ = padIn
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "AbrirCatalogo"
	pp.ActionText = "Ver catálogo"
	pp.ObjectText = "Solaris Motors"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 16
	pp.RequiresLineOfSight = false
	pp.Parent = pad
	-- lounge: sofas, coffee table, plants and a promo screen
	local function sofa(x, z, ry)
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, ry, 0)
		part({ Size = V(9, 1.4, 3.4), CFrame = base * CFrame.new(0, 1.1, 0), Color = rgb(60, 62, 68), Material = Enum.Material.Fabric })
		part({ Size = V(9, 2.4, 0.8), CFrame = base * CFrame.new(0, 2.4, 1.3), Color = rgb(60, 62, 68), Material = Enum.Material.Fabric })
		for _, s in ipairs({ -1, 1 }) do part({ Size = V(0.8, 2, 3.4), CFrame = base * CFrame.new(s * 4.1, 1.6, 0), Color = rgb(60, 62, 68), Material = Enum.Material.Fabric }) end
	end
	sofa(-294, -6, 0)
	sofa(-303, -16, math.rad(90))
	part({ Size = V(6, 0.3, 4), Position = V(-293, 1.6, -14), Color = rgb(150, 105, 70), Material = Enum.Material.WoodPlanks })
	part({ Size = V(4, 1.3, 2.6), Position = V(-293, 0.85, -14), Color = rgb(30, 30, 34), Material = Enum.Material.Metal })
	local function plant(x, z, s)
		s = s or 1
		part({ Shape = Enum.PartType.Cylinder, Size = V(2.4 * s, 2.6 * s, 2.6 * s), CFrame = CFrame.new(x, 1.6 * s, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(235, 235, 235), Material = Enum.Material.SmoothPlastic })
		for k = 1, 4 do
			part({ Shape = Enum.PartType.Ball, Size = V(2.4 * s, 3 * s, 2.4 * s), Position = V(x + math.cos(k * 1.6) * 0.7 * s, (3 + k * 0.9) * s, z + math.sin(k * 1.6) * 0.7 * s), Color = Color3.fromHSV(0.3, 0.6, 0.35 + k * 0.03), Material = Enum.Material.Grass, CanCollide = false })
		end
	end
	plant(-306, -2, 1.2)
	plant(-306, -80, 1.2)
	plant(-134, -80, 1.2)
	plant(-134, 2, 1.2)
	plant(X0 - 24, -4)
	plant(X0 + 24, -4)
	local tv = part({ Size = V(0.4, 7, 12), Position = V(DEALER.x1 + 0.8, 8, -30), Color = rgb(10, 10, 12), Material = Enum.Material.SmoothPlastic })
	local tg = Instance.new("SurfaceGui")
	tg.Face = Enum.NormalId.Right
	tg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tg.PixelsPerStud = 40
	tg.LightInfluence = 0
	tg.Parent = tv
	local tt = Instance.new("TextLabel")
	tt.Size = UDim2.new(1, -20, 1, -20)
	tt.Position = UDim2.new(0, 10, 0, 10)
	tt.BackgroundColor3 = rgb(20, 40, 70)
	tt.TextScaled = true
	tt.Font = Enum.Font.GothamBlack
	tt.TextColor3 = rgb(255, 255, 255)
	tt.Text = "OFERTA DA SEMANA\nSkovra Superbo e Pontis G8\nGRÁTIS na sua garagem!"
	tt.Parent = tg
	-- security cameras in the corners (red LED)
	for _, c in ipairs({ { DEALER.x1 + 2, DEALER.z1 + 2 }, { DEALER.x2 - 2, DEALER.z1 + 2 }, { DEALER.x1 + 2, DEALER.z2 - 2 }, { DEALER.x2 - 2, DEALER.z2 - 2 } }) do
		local p = V(c[1], DEALER.h - 1.2, c[2])
		local cam = part({ Size = V(1, 0.8, 2), CFrame = CFrame.lookAt(p, V(X0, 2, -39)) * CFrame.Angles(math.rad(-20), 0, 0), Color = rgb(235, 235, 235), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		part({ Size = V(0.25, 0.25, 0.1), CFrame = cam.CFrame * CFrame.new(0.3, 0.2, -1.02), Color = rgb(255, 30, 30), Material = Enum.Material.Neon, CanCollide = false })
		part({ Size = V(0.3, 1.4, 0.3), Position = p + V(0, 0.9, 0), Color = rgb(235, 235, 235), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	-- outside: pylon with the brand, flags, planters, three cars on display and the pick-up spot
	local pylon = part({ Size = V(5, 28, 2), Position = V(-118, 14, -116), Color = rgb(20, 22, 26), Material = Enum.Material.Metal })
	local pg = Instance.new("SurfaceGui")
	pg.Face = Enum.NormalId.Left
	pg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	pg.PixelsPerStud = 20
	pg.LightInfluence = 0
	pg.Parent = pylon
	local pt = Instance.new("TextLabel")
	pt.Size = UDim2.new(1, 0, 1, 0)
	pt.BackgroundTransparency = 1
	pt.Text = "S\nO\nL\nA\nR\nI\nS"
	pt.TextScaled = true
	pt.Font = Enum.Font.GothamBlack
	pt.TextColor3 = rgb(120, 200, 255)
	pt.Parent = pg
	local pg2 = pg:Clone()
	pg2.Face = Enum.NormalId.Right
	pg2.Parent = pylon
	for i = 0, 3 do
		local fx = -330 + i * 7
		part({ Size = V(0.4, 18, 0.4), Position = V(fx, 9, -118), Color = rgb(220, 220, 220), Material = Enum.Material.Metal })
		part({ Size = V(0.1, 4, 6), Position = V(fx, 15.5, -115), Color = ({ rgb(20, 60, 140), rgb(255, 200, 60), rgb(20, 60, 140), rgb(255, 255, 255) })[i + 1], Material = Enum.Material.Fabric, CanCollide = false })
	end
	for i, n in ipairs({ "Kaiser Roadster", "Trackhawk SRT", "Vulpes GT-S" }) do
		showcase(CFrame.new(-318 + i * 9 + 18, 0.3, -104), nil, n)
	end
	local pick = part({ Size = V(12, 0.12, 12), Position = V(EXIT.Position.X, 0.33, EXIT.Position.Z), Color = rgb(255, 200, 60), Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false, CastShadow = false })
	local _ = pick
	sign(part({ Size = V(14, 3, 0.4), CFrame = CFrame.new(EXIT.Position.X, 7, -119), Color = rgb(20, 22, 26), Material = Enum.Material.SmoothPlastic }), "RETIRADA DE VEÍCULOS", rgb(255, 200, 60))
	part({ Size = V(0.4, 6, 0.4), Position = V(EXIT.Position.X - 6, 3, -119), Color = steel, Material = Enum.Material.Metal })
	part({ Size = V(0.4, 6, 0.4), Position = V(EXIT.Position.X + 6, 3, -119), Color = steel, Material = Enum.Material.Metal })

	-- ---- inspection studio (closed room behind the back wall, seen only through the catalogue camera)
	local S = { x1 = -270, x2 = -170, z1 = 7, z2 = 72, h = 26 }
	local sc = V((S.x1 + S.x2) / 2, 0, (S.z1 + S.z2) / 2)
	part({ Size = V(100, 0.4, 65), Position = V(sc.X, 0.2, sc.Z), Color = rgb(150, 105, 70), Material = Enum.Material.WoodPlanks, Reflectance = 0.08 })
	part({ Size = V(100, S.h, 1), Position = V(sc.X, S.h / 2, S.z2), Color = rgb(225, 225, 228), Material = Enum.Material.SmoothPlastic })
	part({ Size = V(1, S.h, 65), Position = V(S.x1, S.h / 2, sc.Z), Color = rgb(225, 225, 228), Material = Enum.Material.SmoothPlastic })
	part({ Size = V(1, S.h, 65), Position = V(S.x2, S.h / 2, sc.Z), Color = rgb(225, 225, 228), Material = Enum.Material.SmoothPlastic })
	part({ Size = V(100, S.h, 1), Position = V(sc.X, S.h / 2, S.z1), Color = rgb(225, 225, 228), Material = Enum.Material.SmoothPlastic })
	part({ Size = V(102, 1, 67), Position = V(sc.X, S.h + 0.5, sc.Z), Color = rgb(40, 42, 46), Material = Enum.Material.Concrete })
	-- LED lines on the walls (low skirting light and vertical strips)
	part({ Size = V(98, 0.25, 0.25), Position = V(sc.X, 0.9, S.z2 - 0.7), Color = rgb(255, 60, 70), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false })
	for _, x in ipairs({ S.x1 + 0.7, S.x2 - 0.7 }) do
		part({ Size = V(0.25, 0.25, 63), Position = V(x, 0.9, sc.Z), Color = rgb(255, 60, 70), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false })
		for _, z in ipairs({ S.z1 + 12, S.z2 - 12 }) do
			part({ Size = V(0.3, 18, 0.6), Position = V(x, 11, z), Color = rgb(255, 250, 240), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false })
		end
	end
	-- turntable, its light ring and the platform edge in red like the reference
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.5, 30, 30), CFrame = CFrame.new(STUDIO.X, 0.65, STUDIO.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(235, 235, 238), Material = Enum.Material.SmoothPlastic, Reflectance = 0.1 })
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.14, 30.8, 30.8), CFrame = CFrame.new(STUDIO.X, 0.5, STUDIO.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 40, 50), Material = Enum.Material.Neon, CastShadow = false })
	-- softbox panels (area lights) and rim lights
	for _, p in ipairs({ { STUDIO.X, STUDIO.Z, 24, 14 }, { STUDIO.X - 26, STUDIO.Z, 8, 30 }, { STUDIO.X + 26, STUDIO.Z, 8, 30 } }) do
		local box = part({ Size = V(p[3], 0.3, p[4]), Position = V(p[1], S.h - 0.3, p[2]), Color = rgb(255, 255, 255), Material = Enum.Material.Neon, CastShadow = false })
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Range = 40
		sl.Brightness = 2.2
		sl.Angle = 90
		sl.Shadows = true
		sl.Color = rgb(255, 250, 244)
		sl.Parent = box
	end
	spot(V(STUDIO.X - 30, 14, STUDIO.Z - 24), V(STUDIO.X, 2, STUDIO.Z), 3)
	spot(V(STUDIO.X + 30, 14, STUDIO.Z + 24), V(STUDIO.X, 2, STUDIO.Z), 2.5)
	-- decoration: paint-chip wall, tyre rack and a perforated acoustic panel with the logo
	local chips = { rgb(190, 20, 30), rgb(250, 200, 20), rgb(30, 140, 70), rgb(25, 70, 190), rgb(110, 40, 170), rgb(245, 110, 20), rgb(240, 240, 242), rgb(18, 18, 20) }
	for r = 0, 3 do
		for c = 0, 7 do
			part({ Size = V(2.2, 2.2, 0.2), Position = V(S.x2 - 22 + c * 2.5, 6 + r * 2.5, S.z2 - 0.65), Color = chips[(c + r) % #chips + 1], Material = Enum.Material.SmoothPlastic, CastShadow = false })
		end
	end
	for r = 0, 2 do
		for c = 0, 3 do
			part({ Shape = Enum.PartType.Cylinder, Size = V(1.4, 4.2, 4.2), CFrame = CFrame.new(S.x1 + 1.4, 3 + r * 4.6, S.z1 + 14 + c * 5), Color = rgb(22, 22, 22), Material = Enum.Material.SmoothPlastic })
		end
	end
	local panel = part({ Size = V(30, 10, 0.3), CFrame = CFrame.new(S.x1 + 30, 12, S.z2 - 0.7) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(30, 32, 36), Material = Enum.Material.Fabric })
	sign(panel, "SOLARIS MOTORS • ESTÚDIO", rgb(255, 255, 255))
end
local estudioValue = Instance.new("CFrameValue")
estudioValue.Name = "Estudio"
estudioValue.Value = CFrame.new(STUDIO)
estudioValue.Parent = ReplicatedStorage

-- ------------------------------------------------------------------ HONG KONG inspired city (src/HongKong.lua)
-- Central skyline, Mong Kok, Temple Street, housing estate, Victoria Harbour, street
-- details and the animated traffic/boats. Replaces the old downtown, houses, Sakura
-- district and neon street.
local TweenService = game:GetService("TweenService")
local buildPond = nil
local mapCtx = {
	part = part, sign = sign, light = light, nightLights = nightLights, V = V, rgb = rgb, T = T,
	vehicles = vehicles, extentAlong = extentAlong, Catalogo = CatalogoV,
}
-- (each map module runs protected: a mistake in one district must never stop the rest of
-- the server, the HUD values, the remotes and the grass-under-asphalt pass)
local function buildSection(name, f)
	local ok, err = xpcall(f, debug.traceback)
	if not ok then warn("[Porto Solaris] erro ao montar " .. name .. ": " .. tostring(err)) end
	task.wait() -- let the server breathe between the big sections (no script timeout)
	return ok
end
buildSection("Hong Kong", function() require(script:WaitForChild("MapaHongKong"))(mapCtx) end)

-- ------------------------------------------------------------------ PONTE SOLARIS + ILHA KOWLOON (src/Kowloon.lua)
-- the second map across the harbour, with the multi-storey car park (src/Estacionamento.lua)
mapCtx.map = map
mapCtx.fill = fill
mapCtx.road = road
mapCtx.lamp = lamp
mapCtx.palm = palm
mapCtx.arvore = arvore
mapCtx.showcase = showcase
mapCtx.estacionamento = require(script:WaitForChild("MapaEstacionamento"))
buildSection("Kowloon", function() require(script:WaitForChild("MapaKowloon"))(mapCtx) end)

-- ------------------------------------------------------------------ JAPÃO (src/Japao.lua, src/JapaoMontanha.lua)
-- the Japan island: Wangan expressway from the city's south-east corner, Parada Solaris PA with
-- its spiral, Tóquio Neon, Kyoto, the touge mountain road, the Fuji pagoda, lake and village
buildSection("Japão (Wangan, PA, Tóquio)", function() mapCtx.japao = require(script:WaitForChild("MapaJapao"))(mapCtx) end)
buildSection("Japão (Kyoto, touge, Fuji)", function() mapCtx.japao2 = require(script:WaitForChild("MapaJapaoMontanha"))(mapCtx) end)

-- ------------------------------------------------------------------ BEACH boulevard + pier lookout
do
	for x = -400, 400, 30 do
		if math.abs(x) > 15 and x < 240 then palm(x, 300 + math.random(-4, 4)) end
	end
	part({ Size = V(820, 0.4, 8), Position = V(0, 0.2, 290), Color = rgb(225, 205, 170), Material = Enum.Material.WoodPlanks })
	-- pier
	part({ Size = V(14, 0.4, 52), Position = V(0, 0, 315), Color = rgb(150, 110, 75), Material = Enum.Material.WoodPlanks })
	part({ Size = V(14, 1, 120), Position = V(0, 1.6, 426), Color = rgb(150, 110, 75), Material = Enum.Material.WoodPlanks })
	for z = 375, 485, 12 do
		for _, x in ipairs({ -6, 6 }) do part({ Size = V(1, 10, 1), Position = V(x, -3, z), Color = rgb(110, 80, 55), Material = Enum.Material.Wood }) end
	end
	-- ramp from the boulevard up to the pier
	part({ Size = V(14, 1, 27), CFrame = CFrame.new(0, 0.85, 353) * CFrame.Angles(math.rad(3.1), 0, 0), Color = rgb(150, 110, 75), Material = Enum.Material.WoodPlanks })
	local lookout = part({ Size = V(30, 1, 30), Position = V(0, 1.6, 500), Color = rgb(150, 110, 75), Material = Enum.Material.WoodPlanks })
	local lh = part({ Shape = Enum.PartType.Cylinder, Size = V(20, 5, 5), CFrame = CFrame.new(10, 11.6, 508) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic })
	local lamp2 = part({ Shape = Enum.PartType.Ball, Size = V(3, 3, 3), Position = V(10, 23, 508), Color = rgb(255, 230, 150), Material = Enum.Material.Neon })
	light(lamp2, rgb(255, 230, 150), 60, 3)
	local _ = lookout and lh
end

-- ------------------------------------------------------------------ REALISM PASS: clouds, sidewalks, greenery, street furniture
do
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = rgb(255, 245, 235)
	clouds.Parent = workspace.Terrain
	-- sidewalks with a low curb along both sides of the main roads
	local function sidewalk(x1, z1, x2, z2, roadW)
		local a, b = V(x1, 0, z1), V(x2, 0, z2)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		for _, s in ipairs({ -1, 1 }) do
			part({ Size = V(5, 0.3, len), CFrame = cf * CFrame.new(s * (roadW / 2 + 4), 0.16, 0), Color = rgb(196, 192, 184), Material = Enum.Material.Concrete, CanCollide = false })
			-- tree pits and bushes every 30 studs
			for d = -len / 2 + 15, len / 2 - 15, 30 do
				local p = (cf * CFrame.new(s * (roadW / 2 + 4.5), 0, d)).Position
				local bush = part({ Shape = Enum.PartType.Ball, Size = V(3.4, 2.6, 3.4), Position = p + V(0, 1.2, 0), Color = Color3.fromHSV(0.27 + math.random() * 0.05, 0.55, 0.32 + math.random() * 0.1), Material = Enum.Material.Grass, CanCollide = false })
				local _ = bush
			end
		end
	end
	sidewalk(0, -520, 0, 270, 24)
	sidewalk(-420, -140, 420, -140, 24)
	sidewalk(-420, 90, 420, 90, 22)
	-- planters with flowers around the meet lot
	local function planter(x, z, w, d)
		part({ Size = V(w, 0.8, d), Position = V(x, 0.4, z), Color = rgb(170, 160, 145), Material = Enum.Material.Concrete })
		part({ Size = V(w - 0.6, 0.3, d - 0.6), Position = V(x, 0.85, z), Color = rgb(70, 50, 35), Material = Enum.Material.Ground })
		for i = 1, math.floor(w * d / 6) do
			part({ Shape = Enum.PartType.Ball, Size = V(0.9, 0.9, 0.9), Position = V(x + (math.random() - 0.5) * (w - 1.5), 1.3, z + (math.random() - 0.5) * (d - 1.5)), Color = Color3.fromHSV(({ 0, 0.08, 0.14, 0.8, 0.92 })[math.random(1, 5)], 0.75, 1), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		end
	end
	for i = 0, 5 do
		planter(55 + i * 22, -44, 12, 3)
		planter(55 + i * 22, 44, 12, 3)
	end
	-- bollards (balizadores) and cones
	local function bollard(x, z)
		part({ Shape = Enum.PartType.Cylinder, Size = V(2.6, 0.7, 0.7), CFrame = CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(250, 140, 30), Material = Enum.Material.SmoothPlastic })
		local band = part({ Shape = Enum.PartType.Cylinder, Size = V(0.3, 0.74, 0.74), CFrame = CFrame.new(x, 2.2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 255, 255), Material = Enum.Material.Neon })
		local _ = band
	end
	for z = -40, 40, 6 do
		if math.abs(z) > 20 then bollard(29, z) end
	end
	for x = 228, 292, 8 do
		if x < 250 or x > 270 then bollard(x, -88) end
	end
	-- benches, bins and bus stops along the central avenue
	local function bench(x, z, ry)
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, ry, 0)
		part({ Size = V(5, 0.3, 1.4), CFrame = base * CFrame.new(0, 1.4, 0), Color = rgb(140, 95, 60), Material = Enum.Material.WoodPlanks })
		part({ Size = V(5, 1.2, 0.25), CFrame = base * CFrame.new(0, 2.1, 0.6), Color = rgb(140, 95, 60), Material = Enum.Material.WoodPlanks })
		for _, s in ipairs({ -2, 2 }) do part({ Size = V(0.3, 1.4, 1.2), CFrame = base * CFrame.new(s, 0.7, 0), Color = rgb(40, 40, 44), Material = Enum.Material.Metal }) end
	end
	local function bin(x, z)
		part({ Shape = Enum.PartType.Cylinder, Size = V(2.4, 1.6, 1.6), CFrame = CFrame.new(x, 1.2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(40, 110, 60), Material = Enum.Material.Metal })
	end
	local function busStop(x, z, ry)
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, ry, 0)
		part({ Size = V(10, 0.3, 4), CFrame = base * CFrame.new(0, 8.2, 0), Color = rgb(30, 30, 34), Material = Enum.Material.Metal })
		part({ Size = V(10, 7, 0.2), CFrame = base * CFrame.new(0, 4.6, 1.8), Color = rgb(170, 210, 230), Material = Enum.Material.Glass, Transparency = 0.5 })
		for _, s in ipairs({ -4.8, 4.8 }) do part({ Size = V(0.3, 8, 0.3), CFrame = base * CFrame.new(s, 4, 1.8), Color = rgb(30, 30, 34), Material = Enum.Material.Metal }) end
		local ad = part({ Size = V(3, 5, 0.3), CFrame = base * CFrame.new(-3, 4.5, 1.6), Color = rgb(255, 255, 255), Material = Enum.Material.Neon })
		sign(ad, "PORTO\nSOLARIS\nCAR MEET", rgb(255, 120, 40))
		bench(x, z, ry)
	end
	for _, z in ipairs({ -480, -380, -60, 40, 160 }) do
		busStop(-21, z, math.rad(-90))
		bin(21, z + 20)
		bench(21, z - 20, math.rad(90))
	end
end

-- ------------------------------------------------------------------ PORTO (container port with ships, south-east beach)
do
	local cx, cz = 330, 340
	part({ Size = V(150, 3, 100), Position = V(cx, -1.35, cz), Color = rgb(120, 120, 118), Material = Enum.Material.Concrete })
	-- stacked containers
	local CC = { rgb(200, 60, 40), rgb(40, 110, 190), rgb(240, 170, 40), rgb(60, 150, 90), rgb(230, 230, 230), rgb(120, 60, 140) }
	for row = 0, 3 do
		for col = 0, 5 do
			local stack = math.random(1, 4)
			for k = 0, stack - 1 do
				local c = part({ Size = V(8, 8.5, 20), Position = V(cx - 50 + col * 11, 0.15 + 4.25 + k * 8.6, cz - 30 + row * 23), Color = CC[math.random(1, #CC)], Material = Enum.Material.CorrodedMetal })
				local _ = c
			end
		end
	end
	-- gantry cranes along the quay edge
	for i = 0, 2 do
		local x = cx - 30 + i * 40
		local y0 = 0.15
		for _, dz in ipairs({ -10, 10 }) do
			for _, dx in ipairs({ -6, 6 }) do part({ Size = V(1.6, 40, 1.6), Position = V(x + dx, y0 + 20, cz + 45 + dz), Color = rgb(230, 80, 40), Material = Enum.Material.Metal }) end
		end
		part({ Size = V(14, 2, 70), Position = V(x, y0 + 40, cz + 60), Color = rgb(230, 80, 40), Material = Enum.Material.Metal })
		local tl = part({ Size = V(1, 1, 1), Position = V(x, y0 + 42, cz + 92), Color = rgb(255, 40, 40), Material = Enum.Material.Neon })
		light(tl, rgb(255, 40, 40), 20, 2)
	end
	-- two cargo ships moored at the quay
	local function ship(x, z, len, hullC)
		part({ Size = V(26, 12, len), Position = V(x, 3, z), Color = hullC, Material = Enum.Material.Metal })
		part({ Size = V(26.2, 2, len + 0.2), Position = V(x, -1.5, z), Color = rgb(150, 30, 30), Material = Enum.Material.Metal })
		part({ Size = V(20, 14, 14), Position = V(x, 16, z + len / 2 - 10), Color = rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic })
		part({ Shape = Enum.PartType.Cylinder, Size = V(10, 4, 4), CFrame = CFrame.new(x, 27, z + len / 2 - 8) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(30, 30, 30), Material = Enum.Material.Metal })
		for k = 0, math.floor((len - 30) / 21) do
			for j = -1, 1 do
				part({ Size = V(7.5, 8, 20), Position = V(x + j * 8, 13, z - len / 2 + 12 + k * 21), Color = CC[math.random(1, #CC)], Material = Enum.Material.CorrodedMetal })
			end
		end
	end
	ship(cx - 20, cz + 140, 150, rgb(30, 60, 110))
	ship(cx + 40, cz + 150, 120, rgb(40, 40, 44))
	sign(part({ Size = V(30, 6, 1), CFrame = CFrame.new(cx - 60, 8, cz - 48) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(20, 40, 70), Material = Enum.Material.SmoothPlastic }), "PORTO SOLARIS", rgb(255, 255, 255))
end

-- ------------------------------------------------------------------ TUNNEL through a hill on the west ring road
do
	local x, z = -420, -25
	T:FillBall(V(x, -30, z), 95, Enum.Material.Rock)
	T:FillBall(V(x - 30, -20, z + 20), 70, Enum.Material.Grass)
	-- carve the road corridor through it (keeps the ground below y=0)
	T:FillBlock(CFrame.new(x, 9, z), V(40, 16, 230), Enum.Material.Air)
	-- tunnel shell, lights and portals
	part({ Size = V(36, 1, 200), Position = V(x, 15, z), Color = rgb(60, 60, 64), Material = Enum.Material.Concrete })
	for _, s in ipairs({ -1, 1 }) do
		part({ Size = V(1, 15, 200), Position = V(x + s * 18, 7.5, z), Color = rgb(170, 168, 160), Material = Enum.Material.Concrete })
		for d = -95, 95, 10 do
			local l = part({ Size = V(0.4, 0.5, 4), Position = V(x + s * 17.4, 12, z + d), Color = rgb(255, 200, 120), Material = Enum.Material.Neon })
			if d % 20 == 5 then light(l, rgb(255, 200, 120), 20, 1.6) end
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		sign(part({ Size = V(36, 4, 1), CFrame = CFrame.new(x, 17.5, z + s * 100) * CFrame.Angles(0, s > 0 and 0 or math.rad(180), 0), Color = rgb(30, 70, 40), Material = Enum.Material.SmoothPlastic }), "TÚNEL DA SERRA", rgb(255, 255, 255))
	end
end

-- ------------------------------------------------------------------ DRIFT ARENA (east of the meet lot)
local DRIFT = { cx = 320, cz = 20, w = 140, d = 90 }
do
	part({ Size = V(DRIFT.w, 0.3, DRIFT.d), Position = V(DRIFT.cx, 0.13, DRIFT.cz), Color = rgb(40, 41, 45), Material = Enum.Material.Asphalt })
	-- painted circle and tyre walls
	for a = 0, 355, 6 do
		local r = 26
		part({ Size = V(0.6, 0.32, 3), CFrame = CFrame.new(DRIFT.cx + math.cos(math.rad(a)) * r, 0.15, DRIFT.cz + math.sin(math.rad(a)) * r) * CFrame.Angles(0, -math.rad(a), 0), Color = rgb(255, 210, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	for i = 0, 27 do
		local a = i / 28 * math.pi * 2
		local x = DRIFT.cx + math.cos(a) * (DRIFT.w / 2 - 3)
		local z = DRIFT.cz + math.sin(a) * (DRIFT.d / 2 - 3)
		part({ Shape = Enum.PartType.Cylinder, Size = V(2.4, 3, 3), CFrame = CFrame.new(x, 1.2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = (i % 2 == 0) and rgb(230, 40, 40) or rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic })
	end
	for i = 0, 7 do
		part({ Size = V(1.2, 2, 1.2), Position = V(DRIFT.cx - 40 + i * 11, 1, DRIFT.cz + (i % 2 == 0 and 8 or -8)), Color = rgb(255, 120, 20), Material = Enum.Material.SmoothPlastic })
	end
	sign(part({ Size = V(40, 6, 1), CFrame = CFrame.new(DRIFT.cx, 9, DRIFT.cz - DRIFT.d / 2 - 2) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(15, 15, 18), Material = Enum.Material.SmoothPlastic }), "ARENA DE DRIFT", rgb(255, 60, 60))
	for _, s in ipairs({ -1, 1 }) do
		local p = part({ Size = V(1, 20, 1), Position = V(DRIFT.cx + s * 21, 10, DRIFT.cz - DRIFT.d / 2 - 2), Color = rgb(30, 30, 34), Material = Enum.Material.Metal })
		local _ = p
	end
end
local driftValue = Instance.new("StringValue")
driftValue.Name = "Drift"
driftValue.Value = DRIFT.cx .. "|" .. DRIFT.cz .. "|" .. DRIFT.w .. "|" .. DRIFT.d
driftValue.Parent = ReplicatedStorage

-- ------------------------------------------------------------------ RACE: time trial around the ring road
local RACE = { V(0, 0, 270), V(410, 0, 262), V(412, 0, -510), V(-410, 0, -512), V(-412, 0, 262), V(-10, 0, 270) }
do
	local gate = RACE[1]
	for _, s in ipairs({ -1, 1 }) do part({ Size = V(1.5, 14, 1.5), Position = gate + V(-4, 7, s * 15), Color = rgb(20, 20, 24), Material = Enum.Material.Metal }) end
	local banner = part({ Size = V(1, 4, 31), Position = gate + V(-4, 14, 0), Color = rgb(15, 15, 18), Material = Enum.Material.SmoothPlastic })
	sign(banner, "LARGADA • CORRIDA DO PORTO", rgb(255, 255, 255))
	-- chequered line
	for i = 0, 11 do
		for j = 0, 1 do
			part({ Size = V(1.2, 0.32, 2.2), Position = gate + V(-4 + j * 1.2, 0.14, -12 + i * 2.2), Color = ((i + j) % 2 == 0) and rgb(240, 240, 240) or rgb(20, 20, 20), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		end
	end
end
local raceValue = Instance.new("StringValue")
raceValue.Name = "Corrida"
do
	local t = {}
	for _, p in ipairs(RACE) do table.insert(t, p.X .. "," .. p.Z) end
	raceValue.Value = table.concat(t, ";")
end
raceValue.Parent = ReplicatedStorage

-- ------------------------------------------------------------------ RECORDS BOARD at the meet lot
local recordsBoard
do
	local b = part({ Size = V(1, 14, 22), CFrame = CFrame.new(186, 9, 0), Color = rgb(12, 12, 16), Material = Enum.Material.SmoothPlastic })
	for _, s in ipairs({ -1, 1 }) do part({ Size = V(1, 16, 1), Position = V(186, 8, s * 11), Color = rgb(30, 30, 34), Material = Enum.Material.Metal }) end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0
	sg.Parent = b
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -40, 1, -40)
	t.Position = UDim2.new(0, 20, 0, 20)
	t.BackgroundTransparency = 1
	t.TextColor3 = rgb(255, 210, 60)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Text = "🏆 RECORDES\n\nCorrida: —\nDrift: —\nCarro mais bonito: —"
	t.Parent = sg
	recordsBoard = t
end

-- ------------------------------------------------------------------ places to discover (credits)
local PLACES = {
	{ id = "meet", name = "Encontro Solaris", pos = V(105, 0, 0), r = 75 },
	{ id = "posto", name = "Posto Aurora", pos = V(260, 0, -60), r = 35 },
	{ id = "loja", name = "Solaris Motors", pos = V(-220, 0, -100), r = 45 },
	{ id = "centro", name = "Central (中環)", pos = V(0, 0, -390), r = 90 },
	{ id = "praia", name = "Victoria Harbour", pos = V(0, 0, 500), r = 25 },
	{ id = "sakura", name = "Temple Street (廟街)", pos = V(-300, 0, 180), r = 90 },
	{ id = "neon", name = "Mong Kok (旺角)", pos = V(0, 0, -235), r = 100 },
	{ id = "porto", name = "Porto de Contêineres", pos = V(330, 0, 340), r = 70 },
	{ id = "tunel", name = "Túnel da Serra", pos = V(-420, 0, -25), r = 60 },
	{ id = "drift", name = "Arena de Drift", pos = V(320, 0, 20), r = 60 },
	{ id = "aeroporto", name = "Aeroporto Solaris", pos = V(0, 0, -900), r = 120 },
	{ id = "serra", name = "Estrada da Serra", pos = V(-1290, 0, -940), r = 70 },
	{ id = "lago", name = "Parque Lago Verde", pos = V(-710, 0, -250), r = 60 },
	{ id = "industria", name = "Zona Industrial", pos = V(720, 0, -290), r = 90 },
	{ id = "shopping", name = "Shopping Solaris", pos = V(720, 0, 155), r = 80 },
	{ id = "rodovia", name = "Rodovia Solaris", pos = V(0, 0, -1200), r = 60 },
	{ id = "ponte", name = "Ponte Solaris", pos = V(-700, 0, 656), r = 60 },
	{ id = "kowloon", name = "Ilha Kowloon (九龍)", pos = V(-700, 0, 1300), r = 90 },
	{ id = "estacionamento", name = "Estacionamento Kowloon", pos = V(-538, 0, 1178), r = 80 },
	{ id = "parque", name = "Parque Kowloon", pos = V(-1001, 0, 1400), r = 90 },
	{ id = "praca", name = "Praça Neon", pos = V(-399, 0, 1400), r = 80 },
	{ id = "wangan", name = "Wangan (ワンガン)", pos = V(1000, 0, 750), r = 70 },
	{ id = "pa", name = "Parada Solaris PA", pos = V(1245, 0, 1450), r = 80 },
	{ id = "toquio", name = "Tóquio Neon (東京)", pos = V(850, 0, 1300), r = 90 },
	{ id = "kyoto", name = "Kyoto (京都)", pos = V(400, 0, 1300), r = 90 },
	{ id = "touge", name = "Solaris Touge (頂上)", pos = V(430, 0, 1945), r = 60 },
	{ id = "fuji", name = "Pagode do Monte Fuji", pos = V(1050, 0, 1900), r = 60 },
}
local placesValue = Instance.new("StringValue")
placesValue.Name = "Lugares"
do
	local t = {}
	for _, p in ipairs(PLACES) do table.insert(t, p.id .. "|" .. p.name .. "|" .. p.pos.X .. "|" .. p.pos.Z .. "|" .. p.r) end
	placesValue.Value = table.concat(t, ";")
end
placesValue.Parent = ReplicatedStorage

-- ------------------------------------------------------------------ players: credits, owned cars, tutorial, discovered places
local data = {}
local dirty = {}
local function saveNow(plr)
	local d = data[plr]
	if not d or not store or d.noSave then return end
	dirty[plr] = nil
	local ok, err = pcall(function() store:SetAsync("p_" .. plr.UserId, d) end)
	if not ok then
		dirty[plr] = true
		warn("[Porto Solaris] save falhou: " .. tostring(err))
	end
end
-- marks the data to be written by the autosave (at most once a minute per player)
local function save(plr)
	if data[plr] then dirty[plr] = true end
end
task.spawn(function()
	while true do
		task.wait(60)
		for plr in pairs(dirty) do
			if plr.Parent then task.spawn(saveNow, plr) else dirty[plr] = nil end
		end
	end
end)
local function sendProgress(plr)
	local d = data[plr]
	if d then Progress:FireClient(plr, d) end
end
local function addCredits(plr, n, why)
	local d = data[plr]
	if not d then return end
	d.credits = d.credits + n
	local ls = plr:FindFirstChild("leaderstats")
	if ls then ls.Creditos.Value = d.credits end
	Notify:FireClient(plr, "credits", n, why)
	sendProgress(plr)
	save(plr)
end

local onDataLoaded = nil -- set by the dealership section
local function onPlayerAdded(plr)
	if data[plr] then return end
	local d = { credits = 0, owned = {}, tutorial = false, found = {}, cores = {} }
	if store then
		local ok, s = false, nil
		for attempt = 1, 3 do
			ok, s = pcall(function() return store:GetAsync("p_" .. plr.UserId) end)
			if ok then break end
			task.wait(attempt)
		end
		if not ok then
			-- never write defaults over a save we could not read
			d.noSave = true
			warn("[Porto Solaris] não foi possível carregar os dados de " .. plr.Name .. "; o progresso desta sessão não será salvo")
		end
		if ok and type(s) == "table" then
			d.credits = s.credits or 0
			d.owned = s.owned or {}
			d.tutorial = s.tutorial or false
			d.found = s.found or {}
			d.cores = type(s.cores) == "table" and s.cores or {}
			d.config = type(s.config) == "string" and s.config or nil
			d.bestLap = s.bestLap
			d.bestDrift = s.bestDrift
		end
	end
	d.bestLap = type(d.bestLap) == "number" and d.bestLap or nil
	if not plr.Parent then return end
	data[plr] = d
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local c = Instance.new("IntValue")
	c.Name = "Creditos"
	c.Value = d.credits
	c.Parent = ls
	ls.Parent = plr
	if d.config then plr:SetAttribute("Config", d.config) end
	if onDataLoaded then onDataLoaded(plr) end
	task.wait(1)
	sendProgress(plr)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, plr) end
game:BindToClose(function()
	for _, plr in ipairs(Players:GetPlayers()) do task.spawn(saveNow, plr) end
	task.wait(3)
end)
Players.PlayerRemoving:Connect(function(plr)
	saveNow(plr)
	dirty[plr] = nil
	local car = carsFolder:FindFirstChild("Carro_" .. plr.UserId)
	if car then car:Destroy() end
	data[plr] = nil
end)

-- spawn the chosen car next to the player and sit them in it
SpawnCar.OnServerEvent:Connect(function(plr, id, colorIndex, liveryIndex)
	local d = data[plr]
	local spec = CAR_BY_ID[id]
	if not d or not spec then return end
	if spec.price > 0 and not d.owned[id] then
		if d.credits < spec.price then
			Notify:FireClient(plr, "nomoney", spec.price - d.credits)
			return
		end
		d.credits = d.credits - spec.price
		d.owned[id] = true
		local ls = plr:FindFirstChild("leaderstats")
		if ls then ls.Creditos.Value = d.credits end
		Notify:FireClient(plr, "bought", spec.name)
		save(plr)
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local old = carsFolder:FindFirstChild("Carro_" .. plr.UserId)
	if old then old:Destroy() end
	local color = PALETTE[tonumber(colorIndex) or 1] or PALETTE[1]
	local livery = nil
	local li = tonumber(liveryIndex) or 0
	if li > 0 then livery = PALETTE[li] end
	local look = root.CFrame.LookVector
	look = V(look.X, 0, look.Z).Unit
	local pos = root.Position + look * 12
	local cf = CFrame.lookAt(V(pos.X, 0.5, pos.Z), V(pos.X, 0.5, pos.Z) + look)
	local car = buildCar(spec, color, cf, true, livery)
	car.Name = "Carro_" .. plr.UserId
	car:SetAttribute("Owner", plr.UserId)
	task.wait(0.2)
	local seat = car:FindFirstChild("Banco")
	if seat and hum then seat:Sit(hum) end
	sendProgress(plr)
end)

Progress.OnServerEvent:Connect(function(plr, kind, value)
	local d = data[plr]
	if not d then return end
	if kind == "tutorial" and not d.tutorial then
		d.tutorial = true
		addCredits(plr, 500, "Tutorial concluído")
	elseif kind == "found" and type(value) == "string" and not d.found[value] then
		for _, p in ipairs(PLACES) do
			if p.id == value then
				local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if root and (V(root.Position.X, 0, root.Position.Z) - p.pos).Magnitude < p.r + 20 then
					d.found[value] = true
					addCredits(plr, 100, "Novo lugar: " .. p.name)
				end
			end
		end
	end
end)

-- ------------------------------------------------------------------ CAR POSES (lean on the car, sit on the hood, float) and saved settings
-- The server places the character (weld to the car, so it rides along) and sets the
-- character attribute "Pose"; every client then bends the joints (PosesCarro script).
local PoseRemote = remote("Pose")
local POSE_KINDS = { encostar = true, capo = true, flutuar = true, deitar = true }
local poseWatch = {} -- character -> connection that ends the pose if the car gets a driver
local poseLast = {} -- player -> os.clock() of the last request (anti-spam)
local function clearPose(char)
	if not char then return end
	if poseWatch[char] then poseWatch[char]:Disconnect() poseWatch[char] = nil end
	for _, n in ipairs({ "PoseWeld", "PoseAncora", "PoseAura" }) do
		local o = char:FindFirstChild(n, true)
		if o then o:Destroy() end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and char:GetAttribute("Pose") then hum.PlatformStand = false end
	char:SetAttribute("Pose", nil)
end
-- nearest car (driveable or on display) to a point
local function nearestCar(pos, maxDist)
	local best, bd = nil, maxDist
	local function scan(folder)
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("Model") and not m:GetAttribute("Giro") then -- (turntable cars spin on each client)
				local seat = m:FindFirstChild("DriveSeat")
				if seat and seat:IsA("BasePart") then
					local cf, size = m:GetBoundingBox()
					local d = (cf.Position - pos).Magnitude - math.max(size.X, size.Z) / 2
					if d < bd then best, bd = m, d end
				end
			end
		end
	end
	scan(workspace)
	scan(map)
	return best
end
PoseRemote.OnServerEvent:Connect(function(plr, kind)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	clearPose(char)
	if kind == nil or not POSE_KINDS[kind] or not (hum and hrp) or hum.Health <= 0 or hum.SeatPart then return end
	local now = os.clock()
	if poseLast[plr] and now - poseLast[plr] < 1.2 then
		Notify:FireClient(plr, "posemsg", "Espere um instante e tente de novo")
		return
	end
	poseLast[plr] = now
	local target, weldTo
	if kind == "flutuar" then
		-- only from the ground (no climbing by floating again and again)
		if hum.FloorMaterial == Enum.Material.Air then
			Notify:FireClient(plr, "posemsg", "Fique no chão para flutuar")
			return
		end
		local anchor = Instance.new("Part")
		anchor.Name = "PoseAncora"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = V(1, 1, 1)
		target = CFrame.new(hrp.Position + V(0, 3, 0)) * (hrp.CFrame - hrp.Position)
		anchor.CFrame = target
		anchor.Parent = char
		weldTo = anchor
		local att = Instance.new("Attachment")
		att.Name = "PoseAura"
		att.Position = V(0, -1.5, 0)
		att.Parent = hrp
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(rgb(140, 210, 255), rgb(255, 200, 255))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Rate = 14
		pe.Lifetime = NumberRange.new(1, 1.8)
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Acceleration = V(0, 1.5, 0)
		pe.Parent = att
	else
		local car = nearestCar(hrp.Position, 14)
		if not car then
			Notify:FireClient(plr, "semcarro")
			return
		end
		local seat = car:FindFirstChild("DriveSeat")
		-- not on a car someone drives, someone else's car, or a moving car
		local owner = car:GetAttribute("Dono")
		if (seat:IsA("VehicleSeat") and seat.Occupant) or (owner ~= nil and owner ~= plr.UserId) or seat.AssemblyLinearVelocity.Magnitude > 2 then
			Notify:FireClient(plr, "carroocupado")
			return
		end
		local k = Catalogo.quadroDoCarro(car)
		local fwd, right, base = k.f, k.r, k.c
		if kind == "encostar" then
			-- standing against the side nearest to the player, facing away from the car
			local side = ((hrp.Position - base):Dot(right) >= 0) and 1 or -1
			local p = base + right * (side * (k.W / 2 + 1.1)) + fwd * (k.L * 0.08)
			target = CFrame.lookAt(V(p.X, hrp.Position.Y, p.Z), V(p.X, hrp.Position.Y, p.Z) + right * side)
		else
			-- on the hood: sitting (legs over the front) or lying on the back (head towards the
			-- windscreen). The hood height comes from the car's height; a raycast is only
			-- trusted when it finds a plausible lower surface (body meshes collide as a box
			-- the size of the whole car, so the ray would land on the roof)
			local p = base + fwd * (k.L * (kind == "deitar" and 0.24 or 0.3))
			local y = k.hoodY
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			local visible = {}
			for _, d in ipairs(car:GetDescendants()) do
				if d:IsA("BasePart") and d.Transparency < 0.95 then table.insert(visible, d) end
			end
			params.FilterDescendantsInstances = visible
			local hit = workspace:Raycast(V(p.X, base.Y + k.H + 10, p.Z), V(0, -(k.H + 20), 0), params)
			if hit and hit.Position.Y < y + 0.3 and hit.Position.Y > base.Y + k.H * 0.35 then y = hit.Position.Y end
			if kind == "deitar" then
				-- body horizontal: the face looks at the sky, the head points to the back of the car
				local at = V(p.X, y + 0.75, p.Z)
				target = CFrame.lookAt(at, at + V(0, 1, 0), -fwd)
			else
				target = CFrame.lookAt(V(p.X, y + 1.1, p.Z), V(p.X, y + 1.1, p.Z) + fwd)
			end
		end
		-- an invisible anchored point (not the car seat: touching a seat would sit you in it)
		local anchor = Instance.new("Part")
		anchor.Name = "PoseAncora"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = V(1, 1, 1)
		anchor.CFrame = target
		anchor.Parent = char
		weldTo = anchor
		-- which car this pose belongs to (clients move the pose with the car's pulse)
		local link = Instance.new("ObjectValue")
		link.Name = "Carro"
		link.Value = car
		link.Parent = anchor
		-- the car drives away or someone takes the wheel: the pose ends
		if seat:IsA("VehicleSeat") then
			poseWatch[char] = seat:GetPropertyChangedSignal("Occupant"):Connect(function() clearPose(char) end)
		end
	end
	hum.PlatformStand = true
	hum.Sit = false
	char:PivotTo(target)
	local w = Instance.new("WeldConstraint")
	w.Name = "PoseWeld"
	w.Part0 = hrp
	w.Part1 = weldTo
	w.Parent = hrp
	char:SetAttribute("Pose", kind)
	Notify:FireClient(plr, "posemsg", "✅ Pose ativada! Ande ou pule para sair")
end)
-- sitting anywhere (seat touched, ENTRAR, garage pick-up) ends a pose
local function watchSeat(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Seated:Connect(function(active) if active then clearPose(char) end end)
	end
end
Players.PlayerAdded:Connect(function(plr) plr.CharacterAdded:Connect(watchSeat) end)
for _, plr in ipairs(Players:GetPlayers()) do
	plr.CharacterAdded:Connect(watchSeat)
	if plr.Character then task.spawn(watchSeat, plr.Character) end
end
Players.PlayerRemoving:Connect(function(plr) poseLast[plr] = nil end)

-- ------------------------------------------------------------------ CAR PULSE / DANCE (hydraulics)
-- The server holds the parked car still (anchors its DriveSeat, the body is welded to it;
-- the wheels hang on their springs) and publishes Pulse / PulseT0 / PulseBase; every client
-- moves the body locally with Catalogo.pulsoOffset (no network traffic per frame).
local Pulsar = remote("Pulsar")
local PULSE_MODES = { pulse = true, dance = true }
local pulseLast = {}
local function stopPulse(car)
	local seat = car and car:FindFirstChild("DriveSeat")
	if not seat then return end
	if car:GetAttribute("PulseAncorou") then
		seat.Anchored = false
		car:SetAttribute("PulseAncorou", nil)
	end
	car:SetAttribute("Pulse", nil)
	car:SetAttribute("PulseT0", nil)
	car:SetAttribute("PulseBase", nil)
end
Pulsar.OnServerEvent:Connect(function(plr, car, mode)
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if typeof(car) ~= "Instance" or not car:IsA("Model") or not hrp then return end
	local seat = car:FindFirstChild("DriveSeat")
	if not seat or not seat:IsA("BasePart") or not car:IsDescendantOf(workspace) then return end
	if (car:GetPivot().Position - hrp.Position).Magnitude > 30 then return end
	local owner = car:GetAttribute("Dono")
	if owner ~= nil and owner ~= plr.UserId then
		Notify:FireClient(plr, "posemsg", "Esse carro é de outro jogador")
		return
	end
	if seat:IsA("VehicleSeat") and seat.Occupant and Players:GetPlayerFromCharacter(seat.Occupant.Parent) ~= plr then return end
	local now = os.clock()
	if pulseLast[plr] and now - pulseLast[plr] < 0.4 then return end
	pulseLast[plr] = now
	if mode == nil or not PULSE_MODES[mode] then
		stopPulse(car)
		return
	end
	if not car:GetAttribute("Pulse") then
		if seat.AssemblyLinearVelocity.Magnitude > 3 then
			Notify:FireClient(plr, "posemsg", "Pare o carro para ligar o PULSE")
			return
		end
		if not seat.Anchored then
			seat.Anchored = true
			car:SetAttribute("PulseAncorou", true)
		end
		car:SetAttribute("PulseBase", seat.CFrame)
		car:SetAttribute("PulseT0", workspace:GetServerTimeNow())
	end
	car:SetAttribute("Pulse", mode)
end)
Players.PlayerRemoving:Connect(function(plr)
	pulseLast[plr] = nil
	-- the player's own car stops dancing when they leave
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("Dono") == plr.UserId and m:GetAttribute("Pulse") then stopPulse(m) end
	end
end)

-- graphics settings chosen in the game (saved with the player's data)
local SalvarConfig = remote("SalvarConfig")
SalvarConfig.OnServerEvent:Connect(function(plr, cfg)
	local d = data[plr]
	if not d or type(cfg) ~= "string" or #cfg > 120 or not string.match(cfg, "^[%w=;]*$") then return end
	d.config = cfg
	plr:SetAttribute("Config", cfg)
	save(plr)
end)

-- ------------------------------------------------------------------ DEALERSHIP: purchases, saved paint, garage pick-up
-- All money checks happen here (never on the client). The FORTUNE spawner (the garage
-- in the top bar) asks PodeSpawnar before spawning and reports each spawned car to
-- CarroSpawnado, so bought cars come out with the paint the player saved.
local Loja = Instance.new("Folder")
Loja.Name = "Loja"
Loja.Parent = ReplicatedStorage
local function lojaRemote(cls, name)
	local r = Instance.new(cls)
	r.Name = name
	r.Parent = Loja
	return r
end
local AbrirLoja = lojaRemote("RemoteEvent", "Abrir")
local Comprar = lojaRemote("RemoteFunction", "Comprar")
local SalvarCor = lojaRemote("RemoteFunction", "SalvarCor")
local Dirigir = lojaRemote("RemoteFunction", "Dirigir")
local PodeSpawnar = Instance.new("BindableFunction")
PodeSpawnar.Name = "PodeSpawnar"
PodeSpawnar.Parent = ServerStorage
local CarroSpawnado = Instance.new("BindableEvent")
CarroSpawnado.Name = "CarroSpawnado"
CarroSpawnado.Parent = ServerStorage

-- the client reads what the player owns from attributes: "|Superbo|Pontis G8|" and "Superbo=3;..."
local function updateOwnedAttributes(plr)
	local d = data[plr]
	if not d then return end
	local names, cores = {}, {}
	for _, nome in ipairs(Catalogo.lista()) do
		if Catalogo.podeUsar(d.owned, nome) then table.insert(names, nome) end
	end
	for nome, i in pairs(d.cores) do table.insert(cores, nome .. "=" .. tostring(i)) end
	plr:SetAttribute("Carros", "|" .. table.concat(names, "|") .. "|")
	plr:SetAttribute("Cores", table.concat(cores, ";"))
end
onDataLoaded = updateOwnedAttributes
for _, plr in ipairs(Players:GetPlayers()) do updateOwnedAttributes(plr) end

local busy = {}
Comprar.OnServerInvoke = function(plr, nome, cor)
	local d = data[plr]
	if not d or type(nome) ~= "string" or busy[plr] then return false, "erro" end
	busy[plr] = true
	local ok, reason, price, missing = Catalogo.validarCompra(d.credits, d.owned, nome)
	if not ok then
		busy[plr] = nil
		return false, reason, missing
	end
	d.credits = d.credits - price
	d.owned[nome] = true
	local ci = Catalogo.corValida(cor)
	if ci then d.cores[nome] = ci end
	local ls = plr:FindFirstChild("leaderstats")
	if ls then ls.Creditos.Value = d.credits end
	saveNow(plr)
	sendProgress(plr)
	updateOwnedAttributes(plr)
	busy[plr] = nil
	return true, "ok", d.credits
end

SalvarCor.OnServerInvoke = function(plr, nome, cor)
	local d = data[plr]
	local ci = Catalogo.corValida(cor)
	if not d or type(nome) ~= "string" or not Catalogo.info(nome) or ci == nil then return false end
	if not Catalogo.podeUsar(d.owned, nome) then return false end
	d.cores[nome] = ci
	save(plr)
	updateOwnedAttributes(plr)
	-- repaint the car the player has out right now, if it is this one
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m.Name == nome and m:GetAttribute("Dono") == plr.UserId then Catalogo.pintar(m, ci) end
	end
	return true
end

PodeSpawnar.OnInvoke = function(plr, nome)
	local d = data[plr]
	if not d then return false end
	return Catalogo.podeUsar(d.owned, nome)
end

local sitOnSpawn = {}
CarroSpawnado.Event:Connect(function(plr, car)
	if not (plr and car) then return end
	car:SetAttribute("Dono", plr.UserId)
	-- (streaming: the owner always has the whole car, the chassis scripts need every part;
	-- the other players get it whole or not at all)
	pcall(function()
		car.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
		car:AddPersistentPlayer(plr)
	end)
	-- joints the chassis creates later must stay invisible too
	car.DescendantAdded:Connect(function(d)
		if d:IsA("Constraint") or d:IsA("Attachment") then d.Visible = false end
	end)
	local d = data[plr]
	local ci = d and d.cores[car.Name]
	if ci and ci > 0 then Catalogo.pintar(car, ci) end
	if sitOnSpawn[plr] == car.Name then
		sitOnSpawn[plr] = nil
		task.delay(0.8, function()
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			local seat = car:FindFirstChild("DriveSeat")
			if hum and seat and seat:IsA("VehicleSeat") and car.Parent and not seat.Occupant then seat:Sit(hum) end
		end)
	end
end)

-- "DIRIGIR AGORA": take the car out at the pick-up spot in front of the dealership
Dirigir.OnServerInvoke = function(plr, nome)
	local d = data[plr]
	if not d or type(nome) ~= "string" or not Catalogo.podeUsar(d.owned, nome) then return false, "nao_tem" end
	local spawnFn = ServerStorage:FindFirstChild("FortuneSpawn")
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not spawnFn or not char or not hum or hum.Health <= 0 then return false, "erro" end
	-- only from the dealership (the button lives in its catalogue)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - EXIT.Position).Magnitude > 220 then return false, "longe" end
	if hum.SeatPart then
		local weld = hum.SeatPart:FindFirstChild("SeatWeld")
		if weld then weld:Destroy() end
		task.wait(0.2)
	end
	clearPose(char)
	local before = char:GetPivot()
	char:PivotTo(EXIT)
	task.wait(0.15)
	sitOnSpawn[plr] = nome
	local ok, res = spawnFn:Invoke(plr, nome)
	if ok ~= true then
		sitOnSpawn[plr] = nil
		if char.Parent then char:PivotTo(before) end
		return false, res == "Spawner on cooldown" and "espera" or "erro"
	end
	return true
end

-- ENTRAR button (ControlesMobile): sit the player in a nearby car seat, checked here
local EntrarCarro = remote("EntrarCarro")
EntrarCarro.OnServerEvent:Connect(function(plr, seat)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) or hum.Health <= 0 or hum.SeatPart then return end
	if typeof(seat) ~= "Instance" or not seat:IsA("VehicleSeat") or seat.Disabled or seat.Occupant then return end
	if not seat:IsDescendantOf(workspace) or (seat.Position - hrp.Position).Magnitude > 16 then return end
	local car = seat.Parent
	local owner = car and car:GetAttribute("Dono")
	if owner ~= nil and owner ~= plr.UserId then return end
	clearPose(plr.Character)
	seat:Sit(hum)
end)

-- ------------------------------------------------------------------ CELULAR (the phone, src/Celular.lua)
-- The phone in the hand (a Tool, so every player sees the Roblox hold pose), "Chaves" calls one
-- of my cars to where I am (same rules as the garage spawner), "Socorro" puts my car back on
-- its wheels or takes me back to the meet.
do
	local folder = Instance.new("Folder")
	folder.Name = "Celular"
	folder.Parent = ReplicatedStorage
	local ChamarCarro = Instance.new("RemoteFunction")
	ChamarCarro.Name = "ChamarCarro"
	ChamarCarro.Parent = folder
	local Reboque = Instance.new("RemoteFunction")
	Reboque.Name = "Reboque"
	Reboque.Parent = folder

	local template = Instance.new("Tool")
	template.Name = "Celular"
	template.CanBeDropped = false
	template.RequiresHandle = true
	template.ToolTip = "Celular"
	template.Grip = CFrame.new(0, -0.15, 0.1)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = V(0.85, 1.7, 0.16)
	handle.Color = rgb(22, 22, 26)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = template
	local screen = Instance.new("Part")
	screen.Name = "Tela"
	screen.Size = V(0.74, 1.54, 0.02)
	screen.Color = rgb(120, 180, 255)
	screen.Material = Enum.Material.Neon
	screen.CanCollide = false
	screen.Massless = true
	screen.CFrame = handle.CFrame * CFrame.new(0, 0, 0.085)
	screen.Parent = template
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = screen
	weld.Parent = screen
	local function give(plr)
		local bp = plr:FindFirstChildOfClass("Backpack")
		if bp and not bp:FindFirstChild("Celular") and not (plr.Character and plr.Character:FindFirstChild("Celular")) then
			template:Clone().Parent = bp
		end
	end
	local function hook(plr)
		plr.CharacterAdded:Connect(function() task.wait(0.5) give(plr) end)
		if plr.Character then give(plr) end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in ipairs(Players:GetPlayers()) do hook(p) end

	ChamarCarro.OnServerInvoke = function(plr, nome)
		local d = data[plr]
		if not d or type(nome) ~= "string" or not Catalogo.podeUsar(d.owned, nome) then return false, "nao_tem" end
		local spawnFn = ServerStorage:FindFirstChild("FortuneSpawn")
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if not spawnFn or not hum or hum.Health <= 0 then return false, "erro" end
		if hum.SeatPart then return false, "dirigindo" end
		clearPose(plr.Character)
		local ok, res = spawnFn:Invoke(plr, nome)
		if ok ~= true then return false, res == "Spawner on cooldown" and "espera" or "erro" end
		return true
	end

	local lastHelp = {}
	Reboque.OnServerInvoke = function(plr, acao)
		local now = os.clock()
		if lastHelp[plr] and now - lastHelp[plr] < 4 then return false, "espera" end
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false, "erro" end
		if acao == "desvirar" then
			local mine = nil
			for _, m in ipairs(workspace:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("Dono") == plr.UserId and m:FindFirstChild("DriveSeat") then mine = m break end
			end
			if not mine then return false, "semcarro" end
			lastHelp[plr] = now
			local piv = mine:GetPivot()
			local flat = V(piv.LookVector.X, 0, piv.LookVector.Z)
			if flat.Magnitude < 0.1 then flat = V(0, 0, -1) end
			local up = piv.Position + V(0, 4, 0)
			mine:PivotTo(CFrame.lookAt(up, up + flat.Unit))
			for _, p in ipairs(mine:GetDescendants()) do
				if p:IsA("BasePart") then
					p.AssemblyLinearVelocity = Vector3.zero
					p.AssemblyAngularVelocity = Vector3.zero
				end
			end
			return true
		elseif acao == "encontro" then
			lastHelp[plr] = now
			if hum.SeatPart then
				local sw = hum.SeatPart:FindFirstChild("SeatWeld")
				if sw then sw:Destroy() end
				hum.Sit = false
				task.wait(0.2)
			end
			clearPose(char)
			char:PivotTo(CFrame.new(spawn.Position + V(0, 4, 0)))
			return true
		end
		return false, "erro"
	end
	Players.PlayerRemoving:Connect(function(plr) lastHelp[plr] = nil end)
end

-- the green area at the counter opens the catalogue
do
	local prompt = map:FindFirstChild("AbrirCatalogo", true)
	if prompt then
		prompt.Triggered:Connect(function(plr)
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.SeatPart then return end -- not while driving
			AbrirLoja:FireClient(plr)
		end)
	end
end
Players.PlayerRemoving:Connect(function(plr)
	busy[plr] = nil
	sitOnSpawn[plr] = nil
end)

-- ------------------------------------------------------------------ RECORDS, DRIFT, RACE and MEET EVENTS
local Score = remote("Score")
local EventR = remote("Evento")
local Vote = remote("Voto")
local records = { lap = nil, lapName = "—", drift = 0, driftName = "—", meetName = "—" }
pcall(function()
	local r = store and store:GetAsync("records")
	if type(r) == "table" then
		for k, v in pairs(r) do records[k] = v end
	end
end)
local function fmtTime(t)
	return string.format("%d:%05.2f", math.floor(t / 60), t % 60)
end
local function refreshBoard()
	recordsBoard.Text = "🏆 RECORDES\n\n🏁 Corrida: " .. (records.lap and (fmtTime(records.lap) .. "  " .. records.lapName) or "—")
		.. "\n💨 Drift: " .. (records.drift > 0 and (tostring(records.drift) .. "  " .. records.driftName) or "—")
		.. "\n⭐ Carro mais bonito: " .. records.meetName
end
local function saveRecords()
	task.spawn(function()
		pcall(function() if store then store:SetAsync("records", records) end end)
	end)
end
refreshBoard()

-- car next to a player (the one they sit in, or the closest model with a DriveSeat)
local function carOf(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart and hum.SeatPart.Parent then return hum.SeatPart.Parent end
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local best, bd = nil, 30
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m:FindFirstChild("DriveSeat") then
			local d = (m.DriveSeat.Position - root.Position).Magnitude
			if d < bd then best, bd = m, d end
		end
	end
	return best
end

local lastScore = {}
Score.OnServerEvent:Connect(function(plr, kind, value)
	local d = data[plr]
	value = tonumber(value)
	if not d or not value then return end
	local now = os.clock()
	if lastScore[plr] and now - lastScore[plr] < 3 then return end
	lastScore[plr] = now
	if kind == "drift" then
		local pts = math.clamp(math.floor(value), 0, 60000)
		if pts < 100 then return end
		if pts > (d.bestDrift or 0) then d.bestDrift = pts end
		if pts > records.drift then
			records.drift = pts
			records.driftName = plr.Name
			refreshBoard()
			saveRecords()
			EventR:FireAllClients("record", "💨 Novo recorde de DRIFT: " .. pts .. " por " .. plr.Name)
		end
		addCredits(plr, math.clamp(math.floor(pts / 150), 5, 200), "Drift: " .. pts .. " pontos")
	elseif kind == "lap" then
		-- the loop is about 3,200 studs long: the fastest cars need more than 12 s
		if value < 12 or value > 600 then
			Notify:FireClient(plr, "badlap")
			return
		end
		local better = (not d.bestLap) or value < d.bestLap
		if better then d.bestLap = value end
		local bonus = 0
		if not records.lap or value < records.lap then
			records.lap = value
			records.lapName = plr.Name
			refreshBoard()
			saveRecords()
			bonus = 200
			EventR:FireAllClients("record", "🏁 Novo recorde da CORRIDA: " .. fmtTime(value) .. " por " .. plr.Name)
		end
		addCredits(plr, 100 + bonus + (better and 50 or 0), "Corrida: " .. fmtTime(value) .. (better and " (seu melhor!)" or ""))
	end
end)

-- meet events: every 8 minutes, at the Encontro Solaris lot
local LOT = { x1 = 30, x2 = 182, z1 = -52, z2 = 52 }
local function inLot(plr)
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = root.Position
	return p.X > LOT.x1 and p.X < LOT.x2 and p.Z > LOT.z1 and p.Z < LOT.z2
end
local votes, voters, participants = {}, {}, {}
Vote.OnServerEvent:Connect(function(plr, targetId)
	targetId = tonumber(targetId)
	if not targetId or voters[plr] or targetId == plr.UserId then return end
	if not participants[targetId] then return end
	voters[plr] = true
	votes[targetId] = (votes[targetId] or 0) + 1
	Notify:FireClient(plr, "voted")
end)
task.spawn(function()
	task.wait(90)
	while true do
		EventR:FireAllClients("announce", 60)
		task.wait(60)
		EventR:FireAllClients("start", 120)
		task.wait(120)
		-- who is at the meet with a car?
		participants = {}
		local list = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if inLot(plr) then
				local car = carOf(plr)
				local carName = car and (car:GetAttribute("Nome") or car.Name) or "a pé"
				participants[plr.UserId] = { plr = plr, car = carName }
				table.insert(list, { id = plr.UserId, name = plr.DisplayName, car = carName })
			end
		end
		if #list >= 2 then
			votes, voters = {}, {}
			EventR:FireAllClients("vote", list, 30)
			task.wait(32)
			local winner, top = nil, 0
			for id, n in pairs(votes) do
				if n > top then winner, top = id, n end
			end
			for id, info in pairs(participants) do
				if info.plr.Parent then addCredits(info.plr, 50, "Participou do encontro") end
				local _ = id
			end
			if winner and participants[winner] and participants[winner].plr.Parent then
				local w = participants[winner]
				addCredits(w.plr, 300, "Carro mais bonito do encontro!")
				records.meetName = w.plr.Name .. " (" .. w.car .. ")"
				refreshBoard()
				saveRecords()
				EventR:FireAllClients("result", w.plr.DisplayName, w.car, top)
			else
				EventR:FireAllClients("result", nil)
			end
		else
			for _, info in pairs(participants) do
				if info.plr.Parent then addCredits(info.plr, 50, "Participou do encontro") end
			end
			EventR:FireAllClients("few", #list)
		end
		task.wait(8 * 60 - 212)
	end
end)

-- ------------------------------------------------------------------ BIGGER MAP: highway ring, airport, mountain road, lake park, industry, mall
do
	-- distance from a point to the nearest road (x/z only), used to keep hills off the asphalt
	local function roadDist(x, z)
		local best = math.huge
		for _, sgm in ipairs(ROADS) do
			local ax, az, bx, bz = sgm[1], sgm[2], sgm[3], sgm[4]
			local dx, dz = bx - ax, bz - az
			local l2 = dx * dx + dz * dz
			local t = l2 > 0 and math.clamp(((x - ax) * dx + (z - az) * dz) / l2, 0, 1) or 0
			local px, pz = ax + dx * t - x, az + dz * t - z
			best = math.min(best, math.sqrt(px * px + pz * pz) - sgm[5] / 2)
		end
		return best
	end
	-- places where no hill or tree may go (x1, z1, x2, z2)
	local KEEP = {
		{ -670, -1095, 670, -865 }, -- airport
		{ -850, -430, -570, -140 }, -- lake park
		{ 515, -465, 925, -195 }, -- industry
		{ 595, 100, 845, 258 }, -- mall
		{ -1345, -960, -1295, -920 }, -- mountain lookout
	}
	local function free(x, z, pad)
		for _, k in ipairs(KEEP) do
			if x > k[1] - pad and x < k[3] + pad and z > k[2] - pad and z < k[4] + pad then return false end
		end
		return true
	end
	local function hill(x, z, r, mat)
		-- a hill whose foot at ground level (y=-1.2) has radius ~r; skipped if it would cover a road or a place
		if roadDist(x, z) < r + 12 or not free(x, z, r) then return false end
		local cy = -r * 0.45
		T:FillBall(V(x, cy, z), math.sqrt(r * r + cy * cy), mat or Enum.Material.Grass)
		return true
	end
	local function tree(x, z, s)
		local r = math.random()
		local kind = r < 0.55 and "copa" or r < 0.7 and "ipe" or r < 0.8 and "jacaranda" or "pinheiro"
		arvore(x, z, kind, s)
	end

	-- ---- roads: the old ring is joined to a new highway ring around everything
	road(-1000, -520, -420, -520, 26)
	road(420, -520, 1000, -520, 26)
	road(-1000, -140, -420, -140, 24)
	road(420, -140, 1000, -140, 24)
	road(-1000, 90, -420, 90, 22)
	road(420, 90, 1000, 90, 22)
	road(-1000, 270, -420, 270, 26)
	road(420, 270, 1000, 270, 26)
	road(-1000, -1200, 1000, -1200, 28) -- Rodovia Solaris (north)
	road(1000, -1200, 1000, 270, 28) -- (east)
	road(-1000, -1200, -1000, 270, 28) -- (west)
	road(0, -520, 0, -872, 24) -- avenue up to the airport
	road(-1000, -900, -650, -900, 24) -- the runway joins the highway on both sides
	road(650, -900, 1000, -900, 24)
	for x = -940, 940, 120 do
		lamp(x, -1182, 0)
	end
	for z = -1140, 220, 120 do
		lamp(1018, z, math.rad(90))
		lamp(-1018, z, math.rad(-90))
	end
	for x = -980, 980, 30 do
		-- (no palms where the Ponte Solaris leaves the boulevard)
		if math.abs(x) > 400 and math.abs(x + 700) > 36 and math.abs(x - 1000) > 36 then palm(x, 300 + math.random(-4, 4)) end
	end
	-- highway signs
	for _, sg in ipairs({ { 0, -1200, "RODOVIA SOLARIS" }, { 1000, -460, "RODOVIA • LESTE" }, { -1000, -460, "RODOVIA • OESTE" } }) do
		local x, z = sg[1], sg[2]
		local alongX = math.abs(z) == 1200
		for _, s in ipairs({ -1, 1 }) do
			part({ Size = V(1, 18, 1), Position = alongX and V(x + s * 16, 9, z - 17) or V(x - 17, 9, z + s * 16), Color = rgb(60, 62, 66), Material = Enum.Material.Metal })
		end
		local board = part({ Size = alongX and V(34, 6, 0.6) or V(0.6, 6, 34), Position = alongX and V(x, 17, z - 17) or V(x - 17, 17, z), Color = rgb(20, 110, 60), Material = Enum.Material.SmoothPlastic })
		sign(board, sg[3], rgb(255, 255, 255))
		if not alongX then board.CFrame = CFrame.new(board.Position) * CFrame.Angles(0, math.rad(90), 0) board.Size = V(34, 6, 0.6) end
	end

	-- ---- AEROPORTO (north): runway, taxiway, apron, hangars, terminal, tower and a parked jet
	do
		local rz = -900
		part({ Size = V(1300, 0.3, 50), Position = V(0, 0.13, rz), Color = rgb(40, 41, 45), Material = Enum.Material.Asphalt })
		for x = -620, 600, 40 do
			part({ Size = V(20, 0.33, 1), Position = V(x + 10, 0.15, rz), Color = rgb(245, 245, 245), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		end
		for _, ex in ipairs({ -630, 630 }) do
			for k = -4, 4 do
				part({ Size = V(16, 0.33, 2.4), Position = V(ex, 0.15, rz + k * 5), Color = rgb(245, 245, 245), Material = Enum.Material.SmoothPlastic, CanCollide = false })
			end
		end
		for x = -640, 640, 40 do
			for _, s in ipairs({ -1, 1 }) do
				local l = part({ Size = V(0.8, 0.6, 0.8), Position = V(x, 0.45, rz + s * 26), Color = rgb(255, 220, 120), Material = Enum.Material.Neon, CanCollide = false })
				local _ = l
			end
		end
		sign(part({ Size = V(30, 5, 1), CFrame = CFrame.new(60, 8, rz + 40), Color = rgb(20, 20, 24), Material = Enum.Material.SmoothPlastic }), "PISTA 09 • ARRANCADA", rgb(255, 210, 60))
		part({ Size = V(30, 0.3, 40), Position = V(0, 0.13, -945), Color = rgb(70, 72, 76), Material = Enum.Material.Concrete })
		part({ Size = V(900, 0.3, 120), Position = V(50, 0.12, -1025), Color = rgb(150, 150, 148), Material = Enum.Material.Concrete })
		for i = 0, 2 do
			local hx = -330 + i * 80
			part({ Size = V(64, 24, 52), Position = V(hx, 12, -1055), Color = rgb(150, 155, 160), Material = Enum.Material.CorrodedMetal })
			part({ Size = V(66, 2, 54), Position = V(hx, 25, -1055), Color = rgb(90, 92, 98), Material = Enum.Material.Metal })
			part({ Size = V(52, 18, 0.5), Position = V(hx, 9, -1028.8), Color = rgb(40, 44, 50), Material = Enum.Material.Metal })
			sign(part({ Size = V(20, 3, 0.4), CFrame = CFrame.new(hx, 21, -1028.6) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(20, 20, 24), Material = Enum.Material.SmoothPlastic }), "HANGAR " .. (i + 1), rgb(255, 255, 255))
		end
		-- terminal and tower
		part({ Size = V(150, 18, 40), Position = V(260, 9, -1060), Color = rgb(120, 170, 200), Material = Enum.Material.Glass, Reflectance = 0.3 })
		part({ Size = V(154, 2, 44), Position = V(260, 19, -1060), Color = rgb(230, 230, 230), Material = Enum.Material.Concrete })
		sign(part({ Size = V(60, 5, 0.5), CFrame = CFrame.new(260, 14, -1039.6) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(20, 40, 70), Material = Enum.Material.SmoothPlastic }), "AEROPORTO SOLARIS", rgb(255, 255, 255))
		part({ Shape = Enum.PartType.Cylinder, Size = V(50, 8, 8), CFrame = CFrame.new(400, 25, -1060) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(235, 235, 235), Material = Enum.Material.Concrete })
		part({ Size = V(16, 7, 16), Position = V(400, 53, -1060), Color = rgb(60, 110, 140), Material = Enum.Material.Glass, Transparency = 0.2 })
		part({ Size = V(18, 1, 18), Position = V(400, 57, -1060), Color = rgb(230, 230, 230), Material = Enum.Material.Concrete })
		local beacon = part({ Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(400, 59, -1060), Color = rgb(255, 50, 50), Material = Enum.Material.Neon })
		light(beacon, rgb(255, 60, 60), 40, 3)
		-- parked jet
		local jx, jz = 60, -1000
		local white = rgb(240, 240, 244)
		part({ Shape = Enum.PartType.Cylinder, Size = V(70, 8, 8), CFrame = CFrame.new(jx, 7, jz), Color = white, Material = Enum.Material.SmoothPlastic })
		part({ Shape = Enum.PartType.Ball, Size = V(8, 8, 8), Position = V(jx - 35, 7, jz), Color = white, Material = Enum.Material.SmoothPlastic })
		part({ Size = V(14, 1, 64), Position = V(jx + 2, 5.5, jz), Color = white, Material = Enum.Material.SmoothPlastic })
		part({ Size = V(8, 0.8, 22), Position = V(jx + 31, 8, jz), Color = white, Material = Enum.Material.SmoothPlastic })
		part({ Size = V(8, 12, 0.8), Position = V(jx + 31, 14, jz), Color = rgb(255, 140, 30), Material = Enum.Material.SmoothPlastic })
		part({ Size = V(64, 1.2, 8.1), Position = V(jx, 7, jz), Color = rgb(255, 140, 30), Material = Enum.Material.SmoothPlastic })
		for _, s in ipairs({ -1, 1 }) do
			part({ Shape = Enum.PartType.Cylinder, Size = V(9, 3.6, 3.6), CFrame = CFrame.new(jx - 2, 3.8, jz + s * 14), Color = rgb(120, 124, 130), Material = Enum.Material.Metal })
		end
		for _, p in ipairs({ { jx - 26, 0 }, { jx + 4, -4 }, { jx + 4, 4 } }) do
			part({ Size = V(0.6, 3.5, 0.6), Position = V(p[1], 1.75, jz + p[2]), Color = rgb(40, 40, 44), Material = Enum.Material.Metal })
		end
	end

	-- ---- ESTRADA DA SERRA (north-west): curvy mountain road between hills
	local SERRA = { V(-1000, 0, -700), V(-1170, 0, -735), V(-1110, 0, -860), V(-1290, 0, -940), V(-1190, 0, -1060), V(-1000, 0, -1110) }
	for i = 1, #SERRA - 1 do
		road(SERRA[i].X, SERRA[i].Z, SERRA[i + 1].X, SERRA[i + 1].Z, 22)
	end
	sign(part({ Size = V(26, 5, 0.6), CFrame = CFrame.new(-1030, 6, -686) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(120, 70, 20), Material = Enum.Material.WoodPlanks }), "ESTRADA DA SERRA", rgb(255, 240, 200))
	-- mirante at the top bend
	local m = SERRA[4]
	local deck = part({ Size = V(20, 1, 20), Position = m + V(-30, 0.5, 0), Color = rgb(150, 110, 75), Material = Enum.Material.WoodPlanks })
	local _ = deck
	for _ = 1, 140 do
		local x = -1380 + math.random() * 360
		local z = -1420 + math.random() * 820
		hill(x, z, 30 + math.random() * 45)
	end
	for _ = 1, 60 do
		local x = -1380 + math.random() * 360
		local z = -1420 + math.random() * 820
		if roadDist(x, z) > 14 and free(x, z, 4) then tree(x, z) end
	end

	-- ---- LAGO VERDE (park with a lake, west)
	do
		local lx, lz = -710, -330
		T:FillBlock(CFrame.new(lx, -2, lz), V(200, 6, 120), Enum.Material.Air)
		T:FillBlock(CFrame.new(lx, -6, lz), V(200, 2, 120), Enum.Material.Mud)
		T:FillBlock(CFrame.new(lx, -3, lz), V(196, 4, 116), Enum.Material.Water)
		for i = 0, 39 do
			local a = i / 40 * math.pi * 2
			tree(lx + math.cos(a) * 125, lz + math.sin(a) * 85)
		end
		-- jetty, benches and a kiosk on the south shore
		-- (NoPave: the paving pass must not fill the water under the jetty)
		part({ Size = V(8, 0.6, 40), Position = V(lx, 0.3, lz + 50), Color = rgb(150, 110, 75), Material = Enum.Material.WoodPlanks }):SetAttribute("NoPave", true)
		for k = 0, 4 do part({ Size = V(1, 6, 1), Position = V(lx + (k % 2 == 0 and -3.5 or 3.5), -2.5, lz + 34 + k * 8), Color = rgb(110, 80, 55), Material = Enum.Material.Wood }) end
		part({ Size = V(16, 8, 12), Position = V(lx + 40, 4, lz + 80), Color = rgb(240, 225, 190), Material = Enum.Material.Plaster })
		part({ Size = V(19, 1, 15), Position = V(lx + 40, 8.5, lz + 80), Color = rgb(40, 120, 70), Material = Enum.Material.SmoothPlastic })
		sign(part({ Size = V(12, 2, 0.4), CFrame = CFrame.new(lx + 40, 6.5, lz + 73.8) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(20, 20, 20), Material = Enum.Material.SmoothPlastic }), "SORVETES", rgb(255, 200, 220))
		sign(part({ Size = V(26, 5, 0.6), CFrame = CFrame.new(lx, 6, lz + 110) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(40, 100, 60), Material = Enum.Material.WoodPlanks }), "PARQUE LAGO VERDE", rgb(255, 255, 255))
		part({ Size = V(10, 0.3, 90), Position = V(lx, 0.15, lz + 140), Color = rgb(196, 192, 184), Material = Enum.Material.Concrete })
	end

	-- ---- ZONA INDUSTRIAL (east): warehouses, trucks and containers
	do
		local ix, iz = 720, -330
		part({ Size = V(380, 0.3, 250), Position = V(ix, 0.12, iz), Color = rgb(110, 112, 114), Material = Enum.Material.Concrete })
		for i = 0, 3 do
			local wx = ix - 135 + i * 90
			local wz = iz - 70
			part({ Size = V(72, 22, 50), Position = V(wx, 11, wz), Color = Color3.fromHSV(0.58, 0.1, 0.55 + i * 0.05), Material = Enum.Material.CorrodedMetal })
			part({ Size = V(74, 1.5, 52), Position = V(wx, 22.7, wz), Color = rgb(80, 82, 86), Material = Enum.Material.Metal })
			for d = -1, 1 do
				part({ Size = V(12, 12, 0.5), Position = V(wx + d * 20, 6, wz + 25.1), Color = rgb(200, 160, 40), Material = Enum.Material.Metal })
			end
			sign(part({ Size = V(30, 4, 0.4), CFrame = CFrame.new(wx, 17, wz + 25.3), Color = rgb(20, 20, 24), Material = Enum.Material.SmoothPlastic }), "GALPÃO " .. (i + 1), rgb(255, 210, 60))
		end
		-- trucks parked in the yard
		local TC = { rgb(200, 40, 40), rgb(40, 90, 180), rgb(240, 240, 240), rgb(240, 170, 30), rgb(40, 140, 80) }
		for i = 0, 4 do
			local tx, tz = ix - 140 + i * 60, iz + 40
			part({ Size = V(8, 7, 8), Position = V(tx, 4.6, tz - 14), Color = TC[i + 1], Material = Enum.Material.SmoothPlastic })
			part({ Size = V(7.6, 2.4, 0.3), Position = V(tx, 6.2, tz - 18.1), Color = rgb(30, 40, 50), Material = Enum.Material.Glass })
			part({ Size = V(8.4, 9, 26), Position = V(tx, 5.6, tz + 4), Color = rgb(225, 225, 228), Material = Enum.Material.Metal })
			for _, wz in ipairs({ -14, 0, 12 }) do
				for _, s in ipairs({ -1, 1 }) do
					part({ Shape = Enum.PartType.Cylinder, Size = V(1.4, 3, 3), CFrame = CFrame.new(tx + s * 4, 1.5, tz + wz), Color = rgb(22, 22, 22), Material = Enum.Material.SmoothPlastic })
				end
			end
		end
		local CC = { rgb(200, 60, 40), rgb(40, 110, 190), rgb(240, 170, 40), rgb(60, 150, 90) }
		for i = 0, 5 do
			for k = 0, math.random(0, 2) do
				part({ Size = V(20, 8.5, 8), Position = V(ix + 110 + (i % 2) * 24, 4.4 + k * 8.6, iz + 75 + math.floor(i / 2) * 11), Color = CC[math.random(1, #CC)], Material = Enum.Material.CorrodedMetal })
			end
		end
		-- chimney with smoke
		local ch = part({ Shape = Enum.PartType.Cylinder, Size = V(60, 7, 7), CFrame = CFrame.new(ix + 160, 30, iz - 115) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(150, 70, 55), Material = Enum.Material.Brick })
		local att = Instance.new("Attachment")
		att.Position = V(30, 0, 0)
		att.Parent = ch
		local smoke = Instance.new("ParticleEmitter")
		smoke.Color = ColorSequence.new(rgb(200, 200, 200))
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 16) })
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		smoke.Rate = 6
		smoke.Lifetime = NumberRange.new(8, 12)
		smoke.Speed = NumberRange.new(6, 9)
		smoke.EmissionDirection = Enum.NormalId.Right
		smoke.Acceleration = V(3, 0, 1)
		smoke.Parent = att
	end

	-- ---- SHOPPING SOLARIS (south-east): mall with a big parking lot (second meet spot)
	do
		local sx, sz = 720, 155
		part({ Size = V(230, 0.3, 84), Position = V(sx, 0.12, sz), Color = rgb(46, 48, 52), Material = Enum.Material.Asphalt })
		for i = 0, 21 do
			for _, row in ipairs({ -1, 1 }) do
				part({ Size = V(0.4, 0.33, 16), Position = V(sx - 105 + i * 10, 0.15, sz + row * 22), Color = rgb(240, 240, 240), Material = Enum.Material.SmoothPlastic, CanCollide = false })
			end
		end
		for i = 0, 7 do
			if math.random() < 0.6 then showcase(CFrame.new(sx - 100 + i * 25, 0.3, sz - 22), i + 5) end
		end
		part({ Size = V(170, 24, 50), Position = V(sx, 12, sz + 72), Color = rgb(235, 232, 225), Material = Enum.Material.Concrete })
		part({ Size = V(120, 14, 0.5), Position = V(sx, 8, sz + 46.8), Color = rgb(130, 190, 220), Material = Enum.Material.Glass, Transparency = 0.35 })
		local band = part({ Size = V(170.2, 1, 0.6), Position = V(sx, 22, sz + 46.8), Color = rgb(255, 120, 40), Material = Enum.Material.Neon })
		light(band, rgb(255, 140, 60), 30, 2)
		sign(part({ Size = V(60, 7, 0.6), CFrame = CFrame.new(sx, 18, sz + 46.5) * CFrame.Angles(0, math.rad(180), 0), Color = rgb(15, 15, 18), Material = Enum.Material.SmoothPlastic }), "SHOPPING SOLARIS", rgb(255, 200, 60))
		for i = 0, 6 do palm(sx - 110 + i * 36, sz - 46) end
	end

	-- ---- mountains all around the edge of the world (with gaps only where the sea is)
	for x = -1400, 1400, 130 do hill(x, -1470, 95 + math.random() * 30) end
	for z = -1350, 230, 130 do
		hill(-1440, z, 95 + math.random() * 30)
		hill(1440, z, 95 + math.random() * 30)
	end
	-- a few hills and trees in the empty fields
	for _ = 1, 70 do
		local x = math.random(-980, 980)
		local z = math.random(-1180, 240)
		if math.abs(x) > 440 or z < -540 then
			if math.random() < 0.25 then hill(x, z, 20 + math.random() * 25) elseif roadDist(x, z) > 14 and free(x, z, 6) then tree(x, z) end
		end
	end
	-- tree-lined roads: flowering trees on the outer side of the highway and along the airport avenue
	local ROW = { "ipe", "copa", "jacaranda", "copa", "sakura", "copa" }
	local n = 0
	local function rowTree(x, z)
		n = n + 1
		if roadDist(x, z) > 9 and free(x, z, 6) then arvore(x, z, ROW[n % #ROW + 1], 0.95 + math.random() * 0.3) end
	end
	for x = -960, 960, 64 do rowTree(x, -1226) end
	for z = -1160, 230, 64 do
		rowTree(1026, z)
		rowTree(-1026, z)
	end
	for z = -560, -850, -36 do
		rowTree(22, z)
		rowTree(-22, z)
	end
end

-- ------------------------------------------------------------------ keep the grass under the asphalt
-- Terrain is drawn in 4-stud voxels; on phones it is drawn even coarser, so grass whose surface sits
-- 1 stud under a 0.2-stud road can still show through it, and the grass blades poke out of it.
-- Under every paved surface: swap the grass for pavement (no grass blades) at the same height,
-- and give the surface a solid base so no terrain can ever be seen through or beside it.
do
	local PAVED = {
		[Enum.Material.Asphalt] = true,
		[Enum.Material.Concrete] = true,
		[Enum.Material.Pavement] = true,
		[Enum.Material.Cobblestone] = true,
		[Enum.Material.Slate] = true,
		[Enum.Material.Brick] = true,
		[Enum.Material.Marble] = true,
		[Enum.Material.WoodPlanks] = true,
	}
	local list = {}
	for _, p in ipairs(map:GetDescendants()) do
		if p:IsA("Part") and p.Shape == Enum.PartType.Block and PAVED[p.Material] and p.Transparency < 1
			and p.Size.Y <= 0.6 and p.Position.Y < 0.8 and p.Size.X * p.Size.Z >= 150 and not p:GetAttribute("NoPave") then
			table.insert(list, p)
		end
	end
	task.wait()
	for i, p in ipairs(list) do
		if i % 40 == 0 then task.wait() end
		local _, ry = p.CFrame:ToEulerAnglesYXZ()
		local flat = CFrame.new(p.Position.X, 0, p.Position.Z) * CFrame.Angles(0, ry, 0)
		-- 2 extra studs each side, same height as the lawn around it (top at y=-1.2), so there is no ditch
		local sx, sz = p.Size.X + 4, p.Size.Z + 4
		T:FillBlock(flat * CFrame.new(0, 2, 0), V(sx, 12, sz), Enum.Material.Air)
		local under = (p.Position.Z > 284 and p.Material == Enum.Material.WoodPlanks) and Enum.Material.Sand or Enum.Material.Pavement
		local topY = (under == Enum.Material.Sand) and -5.6 or -5.2
		T:FillBlock(flat * CFrame.new(0, topY, 0), V(sx, 8, sz), under)
	end
	for _, p in ipairs(list) do
		local bottom = p.Position.Y - p.Size.Y / 2
		part({
			Name = "Base",
			Size = V(p.Size.X, 3, p.Size.Z),
			CFrame = p.CFrame * CFrame.new(0, bottom - p.Position.Y - 1.5 - 0.01, 0),
			Color = p.Color:Lerp(rgb(30, 30, 30), 0.4),
			Material = Enum.Material.Concrete,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
	end
	print("[Porto Solaris] chão pavimentado sob", #list, "superfícies")
	if buildPond then buildPond() end
end

-- ------------------------------------------------------------------ day/night cycle and animations
local DAY_LENGTH = 24 * 60 -- seconds for a full day
local last = os.clock()
RunService.Heartbeat:Connect(function(dt)
	Lighting.ClockTime = (Lighting.ClockTime + dt * 24 / DAY_LENGTH) % 24
end)
task.spawn(function()
	local wasNight = nil
	while true do
		local ct = Lighting.ClockTime
		local night = ct > 18.2 or ct < 6.2
		if night ~= wasNight then
			wasNight = night
			for _, n in ipairs(nightLights) do
				if n.l then n.l.Enabled = night end
				if n.band then n.band.Material = night and Enum.Material.Neon or Enum.Material.Glass n.band.Transparency = night and 0.55 or 1 end
				if n.glow then
					n.dayMat = n.dayMat or n.glow.Material
					n.glow.Material = night and Enum.Material.Neon or n.dayMat
				end
			end
			-- spawned cars switch headlights too
			for _, car in ipairs(carsFolder:GetChildren()) do
				for _, d in ipairs(car:GetDescendants()) do
					if d:IsA("SpotLight") then d.Enabled = night end
				end
			end
			atmo.Density = night and 0.4 or 0.34
			atmo.Color = night and rgb(120, 110, 140) or rgb(205, 196, 182)
			Lighting.OutdoorAmbient = night and rgb(90, 96, 124) or rgb(128, 128, 138)
			Lighting.Brightness = 3
			Lighting.ExposureCompensation = night and 0.35 or 0.15
			bloom.Intensity = night and 0.9 or 0.55 -- neon glows more at night
		end
		task.wait(2)
		local _ = last
	end
end)
