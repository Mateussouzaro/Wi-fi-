-- Roube a Idol • Estrelas Neon — server (ServerScriptService).
-- A neon K-pop city at night: original idols walk down the runway in the middle; buy them,
-- they make money on the pedestals of your base; steal the idols of the other bases and run
-- back to yours with them; lock your base with the laser; hit thieves with the lightstick;
-- rebirth for a bigger income; the "Show de Luzes" event brings rarer idols. Progress is saved.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local PhysicsService = game:GetService("PhysicsService")

local Idols = require(ReplicatedStorage:WaitForChild("Idols"))
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local rng = Random.new()
local function rand() return rng:NextNumber() end

local store = nil
pcall(function() store = DataStoreService:GetDataStore("RoubeAIdol_v1") end)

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
local Comprar = remote("RemoteEvent", "Comprar")
local Renascer = remote("RemoteFunction", "Renascer")
local IrBase = remote("RemoteEvent", "IrBase")
local Aviso = remote("RemoteEvent", "Aviso")
local Melhorar = remote("RemoteFunction", "Melhorar")

-- ---------------------------------------------------------------- lighting: neon night
Lighting.ClockTime = 21.5
Lighting.Brightness = 1.6
Lighting.Ambient = rgb(70, 50, 100)
Lighting.OutdoorAmbient = rgb(90, 70, 130)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.8
pcall(function() Lighting.Technology = Enum.Technology.Future end)
local function fx(cls, props)
	local e = Instance.new(cls)
	for k, v in pairs(props) do e[k] = v end
	e.Parent = Lighting
	return e
end
fx("Atmosphere", { Density = 0.3, Offset = 0.1, Color = rgb(150, 110, 200), Decay = rgb(90, 60, 140), Glare = 0.2, Haze = 1.6 })
fx("BloomEffect", { Intensity = 1, Size = 30, Threshold = 0.85 })
fx("ColorCorrectionEffect", { Saturation = 0.15, Contrast = 0.08, TintColor = rgb(255, 240, 255) })
fx("SunRaysEffect", { Intensity = 0.03, Spread = 0.6 })

-- ---------------------------------------------------------------- helpers
local map = Instance.new("Folder")
map.Name = "Mapa"
map.Parent = workspace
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
local function span(x1, y1, z1, x2, y2, z2, col, mat, extra)
	local t = { Size = V(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)), Position = V((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), Color = col, Material = mat or Enum.Material.Concrete }
	if extra then for k, v in pairs(extra) do t[k] = v end end
	return part(t)
end
local NEON, SP, GLASS, METAL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Metal
local DECAL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local function textOn(p, face, text, col, ppS)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppS or 25
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.RichText = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = col
	t.Parent = g
	return t
end
local function light(parentPart, col, range, bright)
	local l = Instance.new("PointLight")
	l.Color = col
	l.Range = range
	l.Brightness = bright
	l.Parent = parentPart
	return l
end

-- ---------------------------------------------------------------- the city
span(-330, -2, -330, 330, 0, 330, rgb(34, 30, 44), Enum.Material.Concrete) -- plaza
for k = -300, 300, 50 do
	span(k - 0.15, 0, -300, k + 0.15, 0.03, 300, rgb(120, 60, 200), NEON, DECAL)
	span(-300, 0, k - 0.15, 300, 0.03, k + 0.15, rgb(120, 60, 200), NEON, DECAL)
end
-- skyline with lit windows and billboards
local BILL = { "IDOL LIVE", "스타 STAR", "NEON GIRLS", "DEMON HUNT", "K-POP NIGHT", "ESTRELAS", "LIGHTSTICK", "STAGE 7", "아이돌", "ENCORE!" }
local bi = 0
for a = 0, 359, 12 do
	local r = 300 + (a % 24 == 0 and 20 or 0)
	local x, z = math.cos(math.rad(a)) * r, math.sin(math.rad(a)) * r
	local h = 60 + (a * 37 % 110)
	local w = 28 + (a % 3) * 6
	local b = part({ Size = V(w, h, w), CFrame = CFrame.lookAt(V(x, h / 2, z), V(0, h / 2, 0)), Color = Color3.fromHSV(0.72 + (a % 5) * 0.02, 0.4, 0.18), Material = GLASS, Reflectance = 0.2 })
	for y = 10, h - 8, 9 do
		local band = part({ Size = V(w + 0.2, 1.4, w + 0.2), CFrame = b.CFrame * CFrame.new(0, y - h / 2, 0), Color = Color3.fromHSV((a / 360 + y / 200) % 1, 0.6, 1), Material = NEON, Transparency = 0.35, CanCollide = false, CastShadow = false })
		local _ = band
	end
	if a % 36 == 0 then
		bi = bi % #BILL + 1
		local bb = part({ Size = V(w * 0.9, 12, 0.6), CFrame = b.CFrame * CFrame.new(0, h / 2 - 12, -w / 2 - 0.4), Color = rgb(12, 10, 20), Material = SP, CanCollide = false })
		textOn(bb, Enum.NormalId.Front, BILL[bi], Color3.fromHSV(a / 360, 0.7, 1), 12)
	end
end

-- the runway (passarela) in the middle: pink carpet, LED edges, neon arches
local RZ0, RZ1, RW = -200, 200, 14
span(-RW / 2 - 2, 0, RZ0 - 6, RW / 2 + 2, 1, RZ1 + 6, rgb(30, 26, 40), METAL)
span(-RW / 2, 1, RZ0, RW / 2, 1.2, RZ1, rgb(225, 40, 120), Enum.Material.Fabric)
for _, s in ipairs({ -1, 1 }) do
	span(s * (RW / 2 + 0.6) - 0.4, 1, RZ0 - 6, s * (RW / 2 + 0.6) + 0.4, 1.5, RZ1 + 6, rgb(255, 255, 255), NEON, DECAL)
	span(s * (RW / 2 + 1.6) - 0.5, 1, RZ0 - 6, s * (RW / 2 + 1.6) + 0.5, 2.2, RZ1 + 6, rgb(40, 36, 52), METAL)
end
for z = RZ0 + 20, RZ1 - 20, 40 do
	for _, s in ipairs({ -1, 1 }) do span(s * 11 - 0.8, 1, z - 0.8, s * 11 + 0.8, 18, z + 0.8, rgb(40, 36, 52), METAL) end
	local top = span(-11.8, 18, z - 0.8, 11.8, 19.6, z + 0.8, rgb(255, 80, 200), NEON)
	top.Name = "ArcoNeon"
	local spot = span(-1, 17.4, z - 1, 1, 18, z + 1, rgb(255, 240, 255), NEON, DECAL)
	local sl = Instance.new("SpotLight")
	sl.Face = Enum.NormalId.Bottom
	sl.Range = 24
	sl.Angle = 70
	sl.Brightness = 3
	sl.Color = rgb(255, 210, 250)
	sl.Parent = spot
end
-- the entrance tunnel (south) and the big stage (north)
do
	span(-14, 0, RZ0 - 18, -10, 24, RZ0 - 6, rgb(30, 26, 40), METAL)
	span(10, 0, RZ0 - 18, 14, 24, RZ0 - 6, rgb(30, 26, 40), METAL)
	span(-14, 24, RZ0 - 18, 14, 30, RZ0 - 6, rgb(30, 26, 40), METAL)
	local scr = span(-12, 24.5, RZ0 - 5.8, 12, 29.5, RZ0 - 5.5, rgb(20, 10, 40), SP, DECAL)
	textOn(scr, Enum.NormalId.Back, "⭐ IDOLS ENTRANDO ⭐", rgb(255, 120, 220), 20)
	span(-10, 0, RZ0 - 18, 10, 24, RZ0 - 16, rgb(10, 8, 16), SP) -- dark inside
	-- the concert stage (north): stairs up from the runway, a huge LED wall, side screens,
	-- truss towers with moving lights, speakers, and three giant idols
	local SZ = RZ1 + 14 -- front of the stage
	span(-52, 0, SZ, 52, 5, SZ + 40, rgb(26, 22, 36), METAL)
	span(-52.2, 4.6, SZ - 0.2, 52.2, 5, SZ + 0.2, rgb(160, 80, 255), NEON, DECAL)
	for k = 0, 3 do
		local z0 = RZ1 + 6 + k * 2
		local y1 = 1.2 + (k + 1) * 0.95
		span(-12, 0, z0, 12, y1, z0 + 2, rgb(30, 26, 42), METAL)
		span(-12, y1 - 0.15, z0 - 0.05, 12, y1, z0 + 0.25, rgb(200, 120, 255), NEON, DECAL)
	end
	local function screen(x1, y1, z1, x2, y2, z2, face, title, sub, c0, c1, ppS)
		local p = span(x1, y1, z1, x2, y2, z2, rgb(10, 8, 20), SP)
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = ppS or 12
		g.LightInfluence = 0
		g.Brightness = 2
		g.Parent = p
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, 0, 1, 0)
		f.BackgroundColor3 = rgb(255, 255, 255)
		f.BorderSizePixel = 0
		f.Parent = g
		local gr = Instance.new("UIGradient")
		gr.Color = ColorSequence.new(c0, c1)
		gr.Rotation = 90
		gr.Parent = f
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(0.9, 0, sub and 0.55 or 0.8, 0)
		t.Position = UDim2.new(0.05, 0, 0.1, 0)
		t.BackgroundTransparency = 1
		t.Text = title
		t.TextScaled = true
		t.RichText = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = rgb(255, 255, 255)
		t.TextStrokeTransparency = 0.4
		t.Parent = f
		if sub then
			local s2 = t:Clone()
			s2.Size = UDim2.new(0.9, 0, 0.22, 0)
			s2.Position = UDim2.new(0.05, 0, 0.7, 0)
			s2.Text = sub
			s2.Font = Enum.Font.GothamBold
			s2.Parent = f
		end
		return p
	end
	-- the big LED wall (behind the giant idols) and its neon frame
	screen(-40, 8, SZ + 37, 40, 46, SZ + 38, Enum.NormalId.Front, "⭐ ESTRELAS NEON ⭐", "ROUBE A IDOL", rgb(120, 40, 220), rgb(30, 10, 80), 8)
	span(-41, 46, SZ + 36.6, 41, 47.2, SZ + 37, rgb(255, 80, 220), NEON, DECAL)
	span(-41, 6.8, SZ + 36.6, 41, 8, SZ + 37, rgb(255, 80, 220), NEON, DECAL)
	for _, s in ipairs({ -1, 1 }) do
		span(s * 41 - 0.6, 6.8, SZ + 36.6, s * 41 + 0.6, 47.2, SZ + 37, rgb(80, 180, 255), NEON, DECAL)
	end
	-- the sign on top
	screen(-24, 48, SZ + 36, 24, 60, SZ + 37, Enum.NormalId.Front, "ROUBE A IDOL", nil, rgb(255, 90, 220), rgb(120, 40, 255), 10)
	-- side screens with slogans
	for _, s in ipairs({ -1, 1 }) do
		local p = screen(s * 50 - 7, 8, SZ + 18, s * 50 + 7, 40, SZ + 19, Enum.NormalId.Front,
			s < 0 and "SEJA A\nESTRELA" or "ROUBE\n• DANCE •\nBRILHE", "⭐", rgb(90, 30, 200), rgb(255, 60, 190), 8)
		local _ = p
		-- truss towers with LED dots
		for _, x in ipairs({ s * 58, s * 43 }) do
			span(x - 1.2, 5, SZ + 30, x + 1.2, 58, SZ + 32.4, rgb(50, 46, 62), METAL)
			for y = 9, 55, 4 do span(x - 1.3, y, SZ + 29.8, x + 1.3, y + 0.8, SZ + 30, Color3.fromHSV(0.75 + (y % 8) * 0.02, 0.6, 1), NEON, DECAL) end
		end
		-- speaker stacks
		for k = 0, 2 do span(s * 32 - 4, 5 + k * 5, SZ + 2, s * 32 + 4, 9.8 + k * 5, SZ + 8, rgb(18, 18, 22), SP) end
		for k = 0, 2 do span(s * 32 - 3, 6 + k * 5, SZ + 1.9, s * 32 + 3, 9 + k * 5, SZ + 2, rgb(40, 40, 50), METAL, DECAL) end
	end
	span(-60, 56, SZ + 30, 60, 58.4, SZ + 32.4, rgb(50, 46, 62), METAL) -- top truss
	-- moving lights hanging from the truss (the clients sweep them around)
	for k = -3, 3 do
		local head = part({ Name = "Holofote", Size = V(2, 2, 2), Position = V(k * 15, 54.5, SZ + 30), Color = rgb(30, 30, 36), Material = METAL, CanCollide = false })
		head:SetAttribute("Base", head.Position)
		head:SetAttribute("Fase", k * 0.9)
		head:SetAttribute("Cor", Color3.fromHSV(((k + 3) / 7 * 0.35 + 0.65) % 1, 0.7, 1))
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Range = 60
		sl.Angle = 25
		sl.Brightness = 4
		sl.Color = head:GetAttribute("Cor")
		sl.Parent = head
		local beam = part({ Name = "Feixe", Shape = Enum.PartType.Cylinder, Size = V(50, 5, 5), CFrame = CFrame.new(k * 15, 29.5, SZ + 30) * CFrame.Angles(0, 0, math.rad(90)), Color = head:GetAttribute("Cor"), Material = NEON, Transparency = 0.88, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		head:SetAttribute("Feixe", true)
		beam.Parent = head
	end
	-- three giant idols on the stage
	local giants = { { "luna", -22 }, { "aurora", 0 }, { "kaia", 22 } }
	for _, g in ipairs(giants) do
		local m = Idols.construir(g[1], "", { semEfeitos = true })
		if m then
			m.Name = "IdolGigante"
			pcall(function() m:ScaleTo(3.2) end)
			m:PivotTo(CFrame.new(g[2], 5, SZ + 30) * CFrame.Angles(0, 0, 0))
			m.Parent = map
			local lp = part({ Size = V(1, 1, 1), Position = V(g[2], 22, SZ + 16), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
			local sl = Instance.new("SpotLight")
			sl.Face = Enum.NormalId.Back
			sl.Range = 30
			sl.Angle = 60
			sl.Brightness = 3
			sl.Color = rgb(255, 225, 245)
			sl.Parent = lp
		end
	end
	-- a glowing star logo on the floor in front of the stage
	for a = 0, 4 do
		local ang = a * math.pi * 2 / 5
		part({ Size = V(2.2, 0.06, 26), CFrame = CFrame.new(0, 5.04, SZ + 20) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -6), Color = rgb(180, 110, 255), Material = NEON, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	end
end

-- ---------------------------------------------------------------- the crowd (fans with lightsticks)
do
	local crowd = Instance.new("Folder")
	crowd.Name = "Plateia"
	crowd.Parent = map
	local shirts = { rgb(30, 30, 40), rgb(240, 240, 245), rgb(120, 60, 200), rgb(255, 120, 190), rgb(60, 120, 230), rgb(40, 40, 50) }
	local skins = { rgb(255, 224, 196), rgb(234, 192, 150), rgb(170, 120, 90), rgb(110, 75, 55) }
	local n = 0
	for _, s in ipairs({ -1, 1 }) do
		for row = 0, 3 do
			for z = 168, 204, 3.2 do
				n = n + 1
				local x = s * (13 + row * 3 + ((z * 7) % 1.3))
				local base = CFrame.new(x, 0, z + (row % 2) * 1.6) * CFrame.Angles(0, math.rad(s > 0 and -60 or 60) + math.pi, 0)
				local fan = Instance.new("Model")
				fan.Name = "Fa"
				local col = shirts[(n * 7) % #shirts + 1]
				local sk = skins[(n * 3) % #skins + 1]
				local function fp(size, off, c, mat)
					return part({ Size = size, CFrame = base * off, Color = c, Material = mat or SP, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = fan })
				end
				fp(V(1.6, 2, 1), CFrame.new(0, 1, 0), rgb(30, 30, 50))
				fp(V(2, 2, 1), CFrame.new(0, 3, 0), col)
				fp(V(1.2, 1.2, 1.2), CFrame.new(0, 4.6, 0), sk)
				fp(V(0.9, 0.5, 1.25), CFrame.new(0, 5.3, 0.05), ({ rgb(30, 20, 20), rgb(90, 60, 40), rgb(240, 200, 120), rgb(20, 20, 30) })[n % 4 + 1])
				fp(V(0.5, 2, 0.5), CFrame.new(-1.25, 3, 0), sk)
				local arm = fp(V(0.5, 1.8, 0.5), CFrame.new(1.25, 4.4, 0) * CFrame.Angles(0, 0, 0.2), sk)
				local stick = fp(V(0.35, 1.4, 0.35), CFrame.new(1.45, 5.9, 0) * CFrame.Angles(0, 0, 0.2), Color3.fromHSV((n * 0.13) % 1, 0.7, 1), NEON)
				stick.Name = "Lightstick"
				local _ = arm
				fan.Parent = crowd
			end
		end
	end
	-- the barricades between the crowd and the runway
	for _, s in ipairs({ -1, 1 }) do
		span(s * 11.4 - 0.2, 0, 164, s * 11.4 + 0.2, 3.4, 206, rgb(170, 170, 185), METAL)
		span(s * 11.4 - 0.25, 3.2, 164, s * 11.4 + 0.25, 3.5, 206, rgb(200, 120, 255), NEON, DECAL)
	end
end

-- ---------------------------------------------------------------- cherry trees, street lamps, sky
do
	local function tree(x, z, sc)
		sc = sc or 1
		part({ Shape = Enum.PartType.Cylinder, Size = V(9 * sc, 1.4 * sc, 1.4 * sc), CFrame = CFrame.new(x, 4.5 * sc, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(70, 45, 40), Material = Enum.Material.Wood })
		local pinks = { rgb(255, 160, 210), rgb(255, 130, 200), rgb(250, 190, 230), rgb(230, 120, 220) }
		for k = 1, 6 do
			local a = k * 1.05
			local r = (k % 2 == 0) and 3 or 2.2
			part({ Shape = Enum.PartType.Ball, Size = V(6, 6, 6) * sc * (0.8 + (k % 3) * 0.15), Position = V(x + math.cos(a) * r * sc, (9.5 + (k % 3) * 1.2) * sc, z + math.sin(a) * r * sc), Color = pinks[k % #pinks + 1], Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
		end
		part({ Shape = Enum.PartType.Ball, Size = V(7, 7, 7) * sc, Position = V(x, 12.5 * sc, z), Color = rgb(255, 175, 220), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
	end
	for z = -210, 210, 42 do
		for _, s in ipairs({ -1, 1 }) do tree(s * 135, z, 1.1) end
	end
	for x = -110, 110, 44 do
		for _, z in ipairs({ -262, 270 }) do tree(x, z, 1.2) end
	end
	-- street lamps between the base entrances
	for _, z in ipairs({ -100, 0, 100 }) do
		for _, s in ipairs({ -1, 1 }) do
			local x = s * 30
			part({ Shape = Enum.PartType.Cylinder, Size = V(12, 0.6, 0.6), CFrame = CFrame.new(x, 6, z) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(30, 30, 40), Material = METAL })
			local bulb = part({ Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Position = V(x, 12.5, z), Color = rgb(255, 210, 250), Material = NEON, CanCollide = false })
			light(bulb, rgb(255, 170, 240), 28, 2)
			for k = 0, 2 do
				part({ Size = V(0.15, 1.6, 1.2), CFrame = CFrame.new(x, 9 - k * 0.2, z) * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0, 0.8), Color = Color3.fromHSV(0.8 + k * 0.06, 0.6, 1), Material = NEON, CanCollide = false, CastShadow = false })
			end
		end
	end
	local sky = Instance.new("Sky")
	sky.StarCount = 3000
	sky.CelestialBodiesShown = true
	sky.MoonAngularSize = 14
	sky.Parent = Lighting
end

-- ---------------------------------------------------------------- the 8 bases
-- index 1..4 west of the runway, 5..8 east; local frame: origin at the middle of the entrance,
-- +X of the frame points away from the runway (into the base), +Z along the runway.
local BASE_COLORS = { rgb(255, 80, 200), rgb(80, 200, 255), rgb(255, 200, 60), rgb(140, 90, 255), rgb(60, 230, 140), rgb(255, 110, 70), rgb(120, 160, 255), rgb(255, 120, 160) }
local SLOT_UV = {}
for _, u in ipairs({ 30, 46 }) do
	for _, v in ipairs({ -30, -18, -6, 6, 18, 30 }) do table.insert(SLOT_UV, { u, v }) end
end
local MAX_SLOTS = #SLOT_UV
local bases = {}
local function baseFrame(i)
	local side = i <= 4 and -1 or 1
	local z = ({ -150, -50, 50, 150 })[(i - 1) % 4 + 1]
	local origin = V(side * 50, 1, z)
	-- local +X points away from the runway: rotate so that X = side * world X
	local cf = CFrame.fromMatrix(origin, V(side, 0, 0), V(0, 1, 0))
	return cf, side
end
for i = 1, 8 do
	local cf, side = baseFrame(i)
	local col = BASE_COLORS[i]
	local function at(u, y, v) return cf * CFrame.new(u, y, v) end
	local function box(size, c, colr, mat, extra)
		local t = { Size = size, CFrame = c, Color = colr, Material = mat or Enum.Material.Concrete }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	local model = Instance.new("Model")
	model.Name = "Base" .. i
	model.Parent = map
	local function bx(size, c, colr, mat, extra0)
		local extra = {}
		if extra0 then for k, v in pairs(extra0) do extra[k] = v end end
		extra.Parent = model
		return box(size, c, colr, mat, extra)
	end
	bx(V(60, 1, 80), at(30, -0.5, 0), rgb(46, 40, 60), Enum.Material.Marble) -- floor (top at y = 1)
	bx(V(60.4, 0.2, 0.4), at(30, 0.1, -40), col, NEON, DECAL)
	bx(V(60.4, 0.2, 0.4), at(30, 0.1, 40), col, NEON, DECAL)
	-- walls: glass on the sides, back wall with the screen, front wall with the entrance
	for _, v in ipairs({ -40, 40 }) do
		bx(V(60, 10, 1), at(30, 5, v), rgb(170, 140, 220), GLASS, { Transparency = 0.6 })
		bx(V(60, 0.6, 1.2), at(30, 10.2, v), col, NEON)
	end
	bx(V(1, 16, 80), at(60, 8, 0), rgb(30, 26, 40), METAL)
	for _, v in ipairs({ -24, 24 }) do
		bx(V(1, 10, 32), at(0, 5, v), rgb(170, 140, 220), GLASS, { Transparency = 0.6 })
		bx(V(1.2, 0.6, 32), at(0, 10.2, v), col, NEON)
	end
	for _, v in ipairs({ -8.5, 8.5 }) do bx(V(1.4, 12, 1.4), at(0, 6, v), col, NEON) end
	bx(V(1.4, 1.4, 18.4), at(0, 12.4, 0), col, NEON)
	-- the laser door (only collides with the others; see the collision groups)
	local laser = bx(V(0.6, 11, 16), at(0, 5.5, 0), rgb(255, 40, 60), Enum.Material.ForceField, { Transparency = 1, CanCollide = false, Name = "Laser" })
	-- back screen: owner, money waiting, lock timer
	local screen = bx(V(0.4, 9, 40), at(59.3, 9, 0), rgb(12, 10, 20), SP, DECAL)
	local screenText = textOn(screen, Enum.NormalId.Left, "BASE LIVRE", col, 14)
	if side == 1 then
		screenText.Parent.Face = Enum.NormalId.Left
	end
	-- pedestals
	local slots = {}
	for k, uv in ipairs(SLOT_UV) do
		local ped = bx(V(1.6, 7, 7), at(uv[1], 0.8, uv[2]) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 52, 78), Enum.Material.Marble, { Shape = Enum.PartType.Cylinder })
		local rim = bx(V(0.4, 7.4, 7.4), at(uv[1], 1.4, uv[2]) * CFrame.Angles(0, 0, math.rad(90)), rgb(80, 76, 90), NEON, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		slots[k] = { cf = at(uv[1], 1.6, uv[2]) * CFrame.Angles(0, math.rad(90), 0), ped = ped, rim = rim }
	end
	-- dressing-room look: rug, vanity mirrors with bulbs, clothing racks, sofas, a neon crown
	bx(V(26, 0.06, 74), at(38, 1.03, 0), col:Lerp(rgb(30, 20, 40), 0.75), Enum.Material.Fabric, DECAL)
	for _, v in ipairs({ -30, 30 }) do
		bx(V(4, 2.6, 14), at(57, 2.3, v), rgb(240, 240, 248), SP) -- table
		bx(V(4.2, 0.2, 14.2), at(57, 3.65, v), col, NEON, DECAL)
		bx(V(0.3, 6, 10), at(59.2, 8, v), rgb(200, 210, 230), GLASS, { Reflectance = 0.5, Transparency = 0.1 })
		for k = 0, 9 do
			local t = k / 9
			local vv = v - 5.6 + t * 11.2
			bx(V(0.7, 0.7, 0.7), at(58.9, 11.4, vv), rgb(255, 250, 230), NEON, { Shape = Enum.PartType.Ball, CanCollide = false })
		end
		for _, side in ipairs({ -1, 1 }) do
			for k = 0, 3 do bx(V(0.7, 0.7, 0.7), at(58.9, 5.6 + k * 1.8, v + side * 5.6), rgb(255, 250, 230), NEON, { Shape = Enum.PartType.Ball, CanCollide = false }) end
		end
		local lamp = bx(V(0.4, 0.4, 0.4), at(58, 9, v), rgb(255, 250, 230), NEON, { Transparency = 1, CanCollide = false })
		light(lamp, rgb(255, 240, 220), 18, 1.5)
		-- sofa in the corner by the entrance
		bx(V(4, 1.6, 9), at(20, 1.8, v * 1.17), rgb(28, 24, 34), Enum.Material.Fabric)
		bx(V(1.2, 3.2, 9), at(18.6, 2.6, v * 1.17), rgb(28, 24, 34), Enum.Material.Fabric)
		bx(V(1.6, 1.4, 1.6), at(20.5, 3.2, v * 1.17 - 2.5), col, Enum.Material.Fabric)
		bx(V(1.6, 1.4, 1.6), at(20.5, 3.2, v * 1.17 + 2.5), rgb(255, 255, 255), Enum.Material.Fabric)
		-- clothing rack along the side wall
		local rv = v * 1.25
		bx(V(10, 0.25, 0.25), at(30 + 8, 7.4, rv), rgb(200, 200, 210), METAL, { CanCollide = false })
		for _, uu in ipairs({ 33, 43 }) do bx(V(0.25, 6.4, 0.25), at(uu, 4.2, rv), rgb(200, 200, 210), METAL) end
		for k = 0, 6 do
			local c = ({ rgb(25, 22, 30), col, rgb(25, 22, 30), rgb(240, 240, 245), col:Lerp(rgb(255, 255, 255), 0.4), rgb(25, 22, 30), col })[k + 1]
			bx(V(1.1, 3, 0.25), at(33.8 + k * 1.35, 5.6, rv), c, Enum.Material.Fabric, { CanCollide = false })
		end
	end
	-- neon crown over the screen
	for k = -2, 2 do bx(V(0.4, 1.4 + (k % 2 == 0 and 1 or 0), 1.2), at(59.4, 14.6 + (k % 2 == 0 and 0.5 or 0), k * 1.6), rgb(255, 215, 80), NEON, DECAL) end
	bx(V(0.4, 0.6, 7.6), at(59.4, 13.8, 0), rgb(255, 215, 80), NEON, DECAL)

	-- pads: collect money (green), lock the base (red)
	local collect = bx(V(0.6, 8, 8), at(10, 0.25, -26) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 220, 110), NEON, { Shape = Enum.PartType.Cylinder, Name = "Coletar" })
	local lockPad = bx(V(0.6, 8, 8), at(10, 0.25, 26) * CFrame.Angles(0, 0, math.rad(90)), rgb(230, 50, 60), NEON, { Shape = Enum.PartType.Cylinder, Name = "Trancar" })
	local function padLabel(p, text, colr)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 200, 0, 50)
		bb.StudsOffsetWorldSpace = V(0, 5, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 80
		bb.LightInfluence = 0
		bb.Parent = p
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 1, 0)
		t.BackgroundTransparency = 1
		t.Text = text
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = colr
		t.TextStrokeTransparency = 0.3
		t.Parent = bb
		return t
	end
	local collectText = padLabel(collect, "💵 $0", rgb(120, 255, 160))
	local lockText = padLabel(lockPad, "🔒 TRANCAR", rgb(255, 140, 140))
	local spawnCF = at(16, 3.5, 0) * CFrame.Angles(0, math.rad(90), 0)
	bases[i] = {
		i = i, cf = cf, side = side, col = col, model = model, laser = laser, screen = screenText,
		slots = slots, collect = collect, lockPad = lockPad, collectText = collectText, lockText = lockText,
		spawnCF = spawnCF, owner = nil, cash = 0, lockedUntil = 0, idols = {},
	}
end
local function baseOfPlayer(plr)
	for _, b in ipairs(bases) do if b.owner == plr then return b end end
	return nil
end
local function insideBase(b, pos)
	local p = b.cf:PointToObjectSpace(pos)
	return p.X > 0.5 and p.X < 60 and math.abs(p.Z) < 40 and p.Y > -3 and p.Y < 20
end

-- collision groups: each laser lets its owner through
local groupsOk = pcall(function()
	for i = 1, 8 do
		PhysicsService:RegisterCollisionGroup("Laser" .. i)
		PhysicsService:RegisterCollisionGroup("Dono" .. i)
		PhysicsService:CollisionGroupSetCollidable("Laser" .. i, "Dono" .. i, false)
	end
end)
for i, b in ipairs(bases) do if groupsOk then b.laser.CollisionGroup = "Laser" .. i end end
local function setCharGroup(char, group)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then pcall(function() d.CollisionGroup = group end) end
	end
end

-- ---------------------------------------------------------------- player data
local data = {}
local function leaderstats(plr)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = plr
	local money = Instance.new("NumberValue")
	money.Name = "Dinheiro"
	money.Parent = ls
	local steals = Instance.new("IntValue")
	steals.Name = "Roubos"
	steals.Parent = ls
	local reb = Instance.new("IntValue")
	reb.Name = "Renascer"
	reb.Parent = ls
	return money, steals, reb
end
local function publish(plr)
	local d = data[plr]
	if not d then return end
	d.vMoney.Value = math.floor(d.money)
	d.vSteals.Value = d.steals
	d.vReb.Value = d.reb
	local col = {}
	for id in pairs(d.colecao) do table.insert(col, id) end
	table.sort(col)
	plr:SetAttribute("Colecao", table.concat(col, ","))
	plr:SetAttribute("Dinheiro", d.money)
	plr:SetAttribute("Renascer", d.reb)
	plr:SetAttribute("Velocidade", d.vel or 0)
	local b = baseOfPlayer(plr)
	local inc = 0
	if b then for _, it in pairs(b.idols) do inc = inc + Idols.renda(it.id, it.mut, d.reb) end end
	plr:SetAttribute("Renda", inc)
end
local function aviso(plr, msg, col, som) if plr and plr.Parent then Aviso:FireClient(plr, msg, col, som) end end
local function speedOf(plr) local d = data[plr] return Idols.velocidade(d and d.vel or 0) end
local function carrySpeedOf(plr) local d = data[plr] return Idols.velocidadeCarregando(d and d.vel or 0) end

-- ---------------------------------------------------------------- idols on the pedestals
local function idolLabel(m, text, col)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Etiqueta"
	bb.Size = UDim2.new(0, 170, 0, 54)
	bb.StudsOffsetWorldSpace = V(0, 5.6, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.Adornee = m.PrimaryPart
	bb.Parent = m.PrimaryPart
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.RichText = true
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = col
	t.TextStrokeTransparency = 0.2
	t.Parent = bb
	return t
end
local function labelText(id, mut, line)
	local d = Idols.POR_ID[id]
	local m = Idols.MUTACAO[mut or ""]
	local mutTxt = (m and m.nome ~= "") and ("✨ " .. m.nome .. "\n") or ""
	return mutTxt .. d.nome .. "\n<font size=\"14\">" .. d.rar .. " • " .. line .. "</font>"
end
local stealPrompt -- forward
local walkHome -- forward
local indo = {} -- forward (filled further down)
local function placeInSlot(b, k, id, mut, model)
	local slot = b.slots[k]
	model = model or Idols.construir(id, mut)
	model.PrimaryPart.Anchored = true
	model:PivotTo(slot.cf)
	model.Parent = b.model
	model:SetAttribute("Base", b.i)
	model:SetAttribute("Slot", k)
	model:SetAttribute("Pivo", slot.cf)
	model.Name = "Idol"
	local etiq = model.PrimaryPart:FindFirstChild("Etiqueta")
	if etiq then etiq:Destroy() end
	local d = b.owner and data[b.owner]
	idolLabel(model, labelText(id, mut, Idols.formatar(Idols.renda(id, mut, d and d.reb or 0)) .. "/s"), Idols.RARIDADE[Idols.POR_ID[id].rar].texto)
	slot.rim.Color = Idols.RARIDADE[Idols.POR_ID[id].rar].cor
	b.idols[k] = { id = id, mut = mut, model = model }
	stealPrompt(b, k)
end
local function freeSlot(b)
	for k = 1, MAX_SLOTS do
		if not b.idols[k] and not (b.reserved and b.reserved[k]) then return k end
	end
	return nil
end
local function clearSlot(b, k, keepModel)
	local it = b.idols[k]
	if it and it.model and not keepModel then it.model:Destroy() end
	b.idols[k] = nil
	b.slots[k].rim.Color = rgb(80, 76, 90)
end
local function saveList(b)
	local list = {}
	for k = 1, MAX_SLOTS do
		local it = b.idols[k]
		if it then table.insert(list, it.id .. ":" .. (it.mut or "")) end
	end
	return list
end

-- carrying a stolen idol: thief -> { from = base, slot, id, mut, model, t0 }
local carrying = {}
local returnCarried -- forward
local Vender = {}

function stealPrompt(b, k)
	local it = b.idols[k]
	local root = it.model.PrimaryPart
	for _, p in ipairs(root:GetChildren()) do if p:IsA("ProximityPrompt") then p:Destroy() end end
	-- "Vender" for the owner, "Roubar" for the others (each client shows only its own)
	local sell = Instance.new("ProximityPrompt")
	sell.Name = "Vender"
	sell.ActionText = "Vender " .. Idols.formatar(Idols.precoVenda(it.id, it.mut))
	sell.ObjectText = Idols.POR_ID[it.id].nome
	sell.HoldDuration = 1
	sell.MaxActivationDistance = 10
	sell.RequiresLineOfSight = false
	sell.KeyboardKeyCode = Enum.KeyCode.F
	sell.Parent = root
	local steal = Instance.new("ProximityPrompt")
	steal.Name = "Roubar"
	steal.ActionText = "Roubar"
	steal.ObjectText = Idols.POR_ID[it.id].nome
	steal.HoldDuration = 1.3
	steal.MaxActivationDistance = 10
	steal.RequiresLineOfSight = false
	steal.KeyboardKeyCode = Enum.KeyCode.E
	steal.Parent = root
	sell.Triggered:Connect(function(plr)
		if b.owner ~= plr or b.idols[k] ~= it then return end
		local d = data[plr]
		if not d then return end
		d.money = d.money + Idols.precoVenda(it.id, it.mut)
		clearSlot(b, k)
		aviso(plr, "💸 Vendeu " .. Idols.POR_ID[it.id].nome .. " por " .. Idols.formatar(Idols.precoVenda(it.id, it.mut)), rgb(120, 255, 160))
		publish(plr)
	end)
	steal.Triggered:Connect(function(plr)
		if b.owner == plr or b.idols[k] ~= it or carrying[plr] then return end
		local d = data[plr]
		local myBase = baseOfPlayer(plr)
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not d or not myBase or not hrp or not hum or hum.Health <= 0 then return end
		if (hrp.Position - root.Position).Magnitude > 14 then return end
		-- take it: the slot is kept for it, the idol rides above the thief's head
		b.reserved = b.reserved or {}
		b.reserved[k] = true
		b.idols[k] = nil
		b.slots[k].rim.Color = rgb(80, 76, 90)
		for _, p in ipairs(root:GetChildren()) do if p:IsA("ProximityPrompt") then p:Destroy() end end
		local model = it.model
		model.Parent = workspace
		root.Anchored = false
		root.Massless = true
		model:PivotTo(hrp.CFrame * CFrame.new(0, 3.2, 0.6))
		local w = Instance.new("WeldConstraint")
		w.Name = "Carregando"
		w.Part0 = hrp
		w.Part1 = root
		w.Parent = root
		hum.WalkSpeed = carrySpeedOf(plr)
		carrying[plr] = { from = b, slot = k, id = it.id, mut = it.mut, model = model, t0 = os.clock() }
		plr:SetAttribute("Carregando", it.id)
		aviso(plr, "🏃 Leve " .. Idols.POR_ID[it.id].nome .. " para a SUA base!", rgb(255, 220, 80))
		aviso(b.owner, "🚨 " .. plr.DisplayName .. " está roubando " .. Idols.POR_ID[it.id].nome .. "! Use o bastão de luz!", rgb(255, 90, 90), "alarme")
		publish(b.owner)
	end)
end

-- give the stolen idol back to its base (hit, death, time out, thief left)
function returnCarried(plr, why)
	local c = carrying[plr]
	if not c then return end
	carrying[plr] = nil
	if plr.Parent then plr:SetAttribute("Carregando", nil) end
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = speedOf(plr) end
	local w = c.model.PrimaryPart and c.model.PrimaryPart:FindFirstChild("Carregando")
	if w then w:Destroy() end
	local b = c.from
	if b.reserved then b.reserved[c.slot] = nil end
	if b.owner and not b.idols[c.slot] then
		placeInSlot(b, c.slot, c.id, c.mut, c.model)
		aviso(b.owner, "✅ " .. Idols.POR_ID[c.id].nome .. " voltou para a sua base!", rgb(120, 255, 160))
		publish(b.owner)
	else
		c.model:Destroy()
	end
	if why then aviso(plr, why, rgb(255, 120, 120)) end
end
-- delivered to the thief's own base
local function deliver(plr)
	local c = carrying[plr]
	local d = data[plr]
	local mine = baseOfPlayer(plr)
	if not c or not d or not mine then return end
	local k = freeSlot(mine)
	if not k then
		returnCarried(plr, "😬 Sua base está cheia! A idol voltou para a dona.")
		return
	end
	carrying[plr] = nil
	plr:SetAttribute("Carregando", nil)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = speedOf(plr) end
	local w = c.model.PrimaryPart and c.model.PrimaryPart:FindFirstChild("Carregando")
	if w then w:Destroy() end
	if c.from.reserved then c.from.reserved[c.slot] = nil end
	placeInSlot(mine, k, c.id, c.mut, c.model)
	d.steals = d.steals + 1
	d.colecao[c.id] = true
	aviso(plr, "😎 Roubou " .. Idols.POR_ID[c.id].nome .. "!", rgb(255, 220, 80), "compra")
	if c.from.owner then aviso(c.from.owner, "💔 " .. plr.DisplayName .. " roubou " .. Idols.POR_ID[c.id].nome .. "!", rgb(255, 90, 90)) publish(c.from.owner) end
	publish(plr)
end

-- ---------------------------------------------------------------- join / leave / save
local function load(plr)
	local saved = nil
	local ok = true
	if store then
		ok = pcall(function() saved = store:GetAsync("p" .. plr.UserId) end)
	end
	local d = { money = 100, reb = 0, steals = 0, vel = 0, colecao = {}, lista = {}, noSave = not ok }
	if type(saved) == "table" then
		d.money = tonumber(saved.money) or 100
		d.reb = tonumber(saved.reb) or 0
		d.vel = math.clamp(math.floor(tonumber(saved.vel) or 0), 0, Idols.VEL_MAX)
		d.steals = tonumber(saved.steals) or 0
		if type(saved.colecao) == "table" then for _, id in ipairs(saved.colecao) do if Idols.POR_ID[id] then d.colecao[id] = true end end end
		if type(saved.lista) == "table" then d.lista = saved.lista end
	end
	return d
end
local function save(plr)
	local d = data[plr]
	if not d or d.noSave or not store then return end
	local b = baseOfPlayer(plr)
	local lista = b and saveList(b) or d.lista
	-- an idol being carried away still belongs to this player until it is delivered
	for thief, c in pairs(carrying) do
		if c.from == b then table.insert(lista, c.id .. ":" .. (c.mut or "")) end
		local _ = thief
	end
	for _, it in pairs(indo) do
		if it.b == b and it.owner == plr then table.insert(lista, it.id .. ":" .. (it.mut or "")) end
	end
	local col = {}
	for id in pairs(d.colecao) do table.insert(col, id) end
	pcall(function()
		store:SetAsync("p" .. plr.UserId, { money = math.floor(d.money), reb = d.reb, vel = d.vel, steals = d.steals, colecao = col, lista = lista })
	end)
end
local function spawnAtBase(plr)
	local b = baseOfPlayer(plr)
	local char = plr.Character
	if not b or not char then return end
	task.wait(0.1)
	char:PivotTo(b.spawnCF)
	if groupsOk then setCharGroup(char, "Dono" .. b.i) end
end
local function onPlayerAdded(plr)
	if data[plr] then return end
	local money, steals, reb = leaderstats(plr)
	local d = load(plr)
	d.vMoney, d.vSteals, d.vReb = money, steals, reb
	data[plr] = d
	-- a free base
	local b = nil
	for _, bb in ipairs(bases) do if not bb.owner then b = bb break end end
	if b then
		b.owner = plr
		b.cash = 0
		b.screen.Text = "BASE DE\n" .. string.upper(plr.DisplayName)
		for _, entry in ipairs(d.lista) do
			local id, mut = string.match(tostring(entry), "^([^:]+):?(.*)$")
			local k = freeSlot(b)
			if id and Idols.POR_ID[id] and k then placeInSlot(b, k, id, Idols.MUTACAO[mut] and mut or "") end
		end
		plr:SetAttribute("Base", b.i)
	else
		aviso(plr, "😢 Todas as bases estão ocupadas neste servidor. Entre em outro!", rgb(255, 120, 120))
	end
	-- the lightstick
	local function giveTool()
		local bp = plr:FindFirstChildOfClass("Backpack")
		if bp and not bp:FindFirstChild("Bastao de Luz") and not (plr.Character and plr.Character:FindFirstChild("Bastao de Luz")) then
			local tool = ReplicatedStorage:WaitForChild("Bastao de Luz", 5)
			if tool then tool:Clone().Parent = bp end
		end
	end
	plr.CharacterAdded:Connect(function(char)
		task.wait(0.3)
		giveTool()
		spawnAtBase(plr)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			hum.WalkSpeed = speedOf(plr)
			hum.Died:Connect(function() returnCarried(plr, nil) end)
		end
		char.DescendantAdded:Connect(function(dd)
			local mb = baseOfPlayer(plr)
			if groupsOk and mb and dd:IsA("BasePart") then pcall(function() dd.CollisionGroup = "Dono" .. mb.i end) end
		end)
	end)
	if plr.Character then giveTool() spawnAtBase(plr) end
	publish(plr)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, plr in ipairs(Players:GetPlayers()) do onPlayerAdded(plr) end
Players.PlayerRemoving:Connect(function(plr)
	returnCarried(plr, nil)
	save(plr)
	local b = baseOfPlayer(plr)
	if b then
		-- idols carried away from this base go nowhere now
		for thief, c in pairs(carrying) do
			if c.from == b then
				carrying[thief] = nil
				thief:SetAttribute("Carregando", nil)
				local hum = thief.Character and thief.Character:FindFirstChildOfClass("Humanoid")
				if hum then hum.WalkSpeed = speedOf(thief) end
				c.model:Destroy()
			end
		end
		for k = 1, MAX_SLOTS do clearSlot(b, k) end
		b.reserved = {}
		b.owner = nil
		b.cash = 0
		b.lockedUntil = 0
		b.screen.Text = "BASE LIVRE"
	end
	data[plr] = nil
end)
game:BindToClose(function()
	for _, plr in ipairs(Players:GetPlayers()) do save(plr) end
end)
task.spawn(function()
	while true do
		task.wait(120)
		for _, plr in ipairs(Players:GetPlayers()) do save(plr) end
	end
end)

-- ---------------------------------------------------------------- the lightstick (bastão de luz)
do
	local tool = Instance.new("Tool")
	tool.Name = "Bastao de Luz"
	tool.ToolTip = "Bata nos ladrões!"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, -1, 0)
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = V(0.5, 3, 0.5)
	h.Color = rgb(255, 255, 255)
	h.Material = SP
	h.CanCollide = false
	h.Massless = true
	h.Parent = tool
	local glow = Instance.new("Part")
	glow.Name = "Luz"
	glow.Shape = Enum.PartType.Ball
	glow.Size = V(1.4, 1.4, 1.4)
	glow.Color = rgb(255, 80, 220)
	glow.Material = NEON
	glow.CanCollide = false
	glow.Massless = true
	glow.CFrame = h.CFrame * CFrame.new(0, 1.8, 0)
	glow.Parent = tool
	local w = Instance.new("WeldConstraint")
	w.Part0 = h
	w.Part1 = glow
	w.Parent = glow
	local pl = Instance.new("PointLight")
	pl.Color = rgb(255, 80, 220)
	pl.Range = 10
	pl.Brightness = 1.5
	pl.Parent = glow
	tool.Parent = ReplicatedStorage
end
local lastHit = {}
local stunned = {}
local function hit(attacker)
	local now = os.clock()
	if lastHit[attacker] and now - lastHit[attacker] < 0.8 then return end
	lastHit[attacker] = now
	local a = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart")
	if not a then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		local hrp = plr ~= attacker and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local hum = hrp and plr.Character:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local rel = hrp.Position - a.Position
			local flat = V(rel.X, 0, rel.Z)
			if flat.Magnitude < 10 and (flat.Magnitude < 3 or flat.Unit:Dot(V(a.CFrame.LookVector.X, 0, a.CFrame.LookVector.Z).Unit) > 0.2) then
				local wasCarrying = carrying[plr] ~= nil
				if wasCarrying then
					returnCarried(plr, "💥 " .. attacker.DisplayName .. " te acertou com o bastão de luz!")
					aviso(attacker, "💥 Pegou o ladrão! A idol voltou.", rgb(120, 255, 160), "acerto")
				end
				if not stunned[plr] then
					stunned[plr] = true
					local before = hum.WalkSpeed
					hum.WalkSpeed = 0
					hum.JumpPower = 0
					task.delay(wasCarrying and 1.6 or 0.7, function()
						stunned[plr] = nil
						if hum.Parent then
							hum.WalkSpeed = carrying[plr] and carrySpeedOf(plr) or speedOf(plr)
							hum.JumpPower = 50
						end
					end)
				end
				-- sparkles where it hit
				local att = Instance.new("Attachment")
				att.Parent = hrp
				local pe = Instance.new("ParticleEmitter")
				pe.Color = ColorSequence.new(rgb(255, 120, 230))
				pe.LightEmission = 1
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
				pe.Speed = NumberRange.new(10, 18)
				pe.SpreadAngle = Vector2.new(180, 180)
				pe.Lifetime = NumberRange.new(0.4, 0.7)
				pe.Rate = 0
				pe.Parent = att
				pe:Emit(30)
				task.delay(1, function() att:Destroy() end)
			end
		end
	end
end
-- the tool's Activated reaches the server: connect when a lightstick is equipped
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Tool") and d.Name == "Bastao de Luz" and not d:GetAttribute("Ligado") then
		d:SetAttribute("Ligado", true)
		d.Activated:Connect(function()
			local plr = Players:GetPlayerFromCharacter(d.Parent)
			if plr then hit(plr) end
		end)
	end
end)
Players.PlayerRemoving:Connect(function(plr) lastHit[plr] = nil stunned[plr] = nil end)

-- ---------------------------------------------------------------- the runway: idols walk, players buy
local runway = Instance.new("Folder")
runway.Name = "Passarela"
runway.Parent = workspace
local VEL = 6
local walking = {} -- id -> { model, id, mut, t0 }
local nextId = 0
local showUntil = 0
local function runwayPos(w, now)
	local z = RZ0 + VEL * (now - w.t0)
	return V(0, 1.2, z)
end
local function spawnIdol()
	local show = workspace:GetServerTimeNow() < showUntil
	local id, mut = Idols.sortear(rand, show)
	local m = Idols.construir(id, mut)
	nextId = nextId + 1
	local key = "i" .. nextId
	local t0 = workspace:GetServerTimeNow()
	m.Name = key
	m:SetAttribute("T0", t0)
	m:SetAttribute("Vel", VEL)
	m:SetAttribute("Z0", RZ0)
	m:SetAttribute("Z1", RZ1)
	m:SetAttribute("Preco", math.floor(Idols.POR_ID[id].preco * Idols.MUTACAO[mut].mult))
	m:PivotTo(CFrame.new(0, 1.2, RZ0) * CFrame.Angles(0, math.rad(180), 0))
	idolLabel(m, labelText(id, mut, Idols.formatar(m:GetAttribute("Preco"))), Idols.RARIDADE[Idols.POR_ID[id].rar].texto)
	m.Parent = runway
	walking[key] = { model = m, id = id, mut = mut, t0 = t0 }
	if Idols.RARIDADE[Idols.POR_ID[id].rar].ordem >= 5 then
		for _, plr in ipairs(Players:GetPlayers()) do aviso(plr, "🌟 Uma idol " .. Idols.POR_ID[id].rar .. " entrou na passarela: " .. Idols.POR_ID[id].nome .. "!", Idols.RARIDADE[Idols.POR_ID[id].rar].texto) end
	end
	return key
end
-- a bought idol walks from the runway to its pedestal (the clients animate it from the
-- attributes T0, Vel and the path P1..Pn; the server only waits for the arrival)
local indoFolder = Instance.new("Folder")
indoFolder.Name = "Indo"
indoFolder.Parent = workspace
-- indo: model -> { b, k, id, mut, owner, t0, dur }
local VEL_INDO = 14
function walkHome(plr, b, k, id, mut, model, from)
	b.reserved = b.reserved or {}
	b.reserved[k] = true
	local slot = b.slots[k]
	local entrada = b.cf * V(-4, 0, 0)
	local dentro = b.cf * V(4, 0, 0)
	local pts = {
		V(0, 1.2, from.Z),
		V(b.side * 13, 0, from.Z),
		V(entrada.X, 0, entrada.Z),
		V(dentro.X, 1, dentro.Z),
		slot.cf.Position,
	}
	local t0 = workspace:GetServerTimeNow()
	model:SetAttribute("T0", t0)
	model:SetAttribute("Vel", VEL_INDO)
	model:SetAttribute("NPontos", #pts)
	for i, p in ipairs(pts) do model:SetAttribute("P" .. i, p) end
	model.Parent = indoFolder
	indo[model] = { b = b, k = k, id = id, mut = mut, owner = plr, t0 = t0, dur = Idols.comprimento(pts) / VEL_INDO }
end
Comprar.OnServerEvent:Connect(function(plr, key)
	local w = type(key) == "string" and walking[key]
	local d = data[plr]
	local b = baseOfPlayer(plr)
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not w or not d or not b or not hrp then return end
	local pos = runwayPos(w, workspace:GetServerTimeNow())
	if (V(hrp.Position.X, pos.Y, hrp.Position.Z) - pos).Magnitude > 20 then return end
	local price = math.floor(Idols.POR_ID[w.id].preco * Idols.MUTACAO[w.mut].mult)
	if d.money < price then aviso(plr, "💰 Falta dinheiro para " .. Idols.POR_ID[w.id].nome, rgb(255, 120, 120)) return end
	local k = freeSlot(b)
	if not k then aviso(plr, "😬 Sua base está cheia! Venda uma idol.", rgb(255, 120, 120)) return end
	walking[key] = nil
	d.money = d.money - price
	d.colecao[w.id] = true
	for _, a in ipairs({ "T0", "Vel", "Z0", "Z1", "Preco" }) do w.model:SetAttribute(a, nil) end
	walkHome(plr, b, k, w.id, w.mut, w.model, pos)
	aviso(plr, "⭐ " .. Idols.POR_ID[w.id].nome .. " é sua! Ela está indo para a sua base.", rgb(255, 220, 80), "compra")
	publish(plr)
end)

-- ---------------------------------------------------------------- pads, income, lock, rebirth
local LOCK_TIME, LOCK_COOLDOWN = 60, 20
for _, b in ipairs(bases) do
	b.collect.Touched:Connect(function(hitPart)
		local plr = Players:GetPlayerFromCharacter(hitPart.Parent)
		if not plr or plr ~= b.owner or b.cash < 1 then return end
		local d = data[plr]
		if not d then return end
		d.money = d.money + b.cash
		aviso(plr, "💵 +" .. Idols.formatar(b.cash), rgb(120, 255, 160), "moedas")
		b.cash = 0
		b.collectText.Text = "💵 $0"
		publish(plr)
	end)
	b.lockPad.Touched:Connect(function(hitPart)
		local plr = Players:GetPlayerFromCharacter(hitPart.Parent)
		if not plr or plr ~= b.owner then return end
		local now = workspace:GetServerTimeNow()
		if now < b.lockedUntil + LOCK_COOLDOWN then return end
		b.lockedUntil = now + LOCK_TIME
		b.laser.Transparency = 0.35
		b.laser.CanCollide = true
		aviso(plr, "🔒 Base trancada por " .. LOCK_TIME .. " segundos!", rgb(255, 140, 140))
	end)
end
Renascer.OnServerInvoke = function(plr)
	local d = data[plr]
	local b = baseOfPlayer(plr)
	if not d or not b then return false, "erro" end
	local cost = Idols.custoRenascer(d.reb)
	if d.money < cost then return false, "dinheiro" end
	d.money = 0
	d.reb = d.reb + 1
	for k = 1, MAX_SLOTS do clearSlot(b, k) end
	for m, it in pairs(indo) do
		if it.owner == plr then
			indo[m] = nil
			if b.reserved then b.reserved[it.k] = nil end
			m:Destroy()
		end
	end
	b.cash = 0
	aviso(plr, "🔁 RENASCEU! Agora suas idols rendem " .. string.format("%.1f", 1 + 0.5 * d.reb) .. "x", rgb(255, 220, 80), "renascer")
	publish(plr)
	save(plr)
	return true
end
Melhorar.OnServerInvoke = function(plr)
	local d = data[plr]
	if not d then return false, "erro" end
	if d.vel >= Idols.VEL_MAX then return false, "max" end
	local cost = Idols.custoVelocidade(d.vel)
	if d.money < cost then return false, "dinheiro" end
	d.money = d.money - cost
	d.vel = d.vel + 1
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if hum and not stunned[plr] then hum.WalkSpeed = carrying[plr] and carrySpeedOf(plr) or speedOf(plr) end
	aviso(plr, "⚡ Velocidade nível " .. d.vel .. "!", rgb(120, 220, 255), "compra")
	publish(plr)
	return true
end
IrBase.OnServerEvent:Connect(function(plr)
	if carrying[plr] then return end
	local b = baseOfPlayer(plr)
	if b and plr.Character then plr.Character:PivotTo(b.spawnCF) end
end)

-- ---------------------------------------------------------------- the loops
local spawnEvery = 3.5
local lastSpawn = 0
local lastTick = os.clock()
local lastShow = workspace:GetServerTimeNow()
RunService.Heartbeat:Connect(function()
	local now = workspace:GetServerTimeNow()
	-- runway
	local gap = now < showUntil and 2.4 or spawnEvery
	if now - lastSpawn > gap then
		lastSpawn = now
		spawnIdol()
	end
	for key, w in pairs(walking) do
		if runwayPos(w, now).Z > RZ1 then
			walking[key] = nil
			w.model:Destroy()
		end
	end
	-- bought idols arriving at their pedestals
	for m, it in pairs(indo) do
		if now - it.t0 >= it.dur then
			indo[m] = nil
			if it.b.reserved then it.b.reserved[it.k] = nil end
			if it.b.owner == it.owner and not it.b.idols[it.k] then
				for _, a in ipairs({ "T0", "Vel", "NPontos", "P1", "P2", "P3", "P4", "P5" }) do m:SetAttribute(a, nil) end
				placeInSlot(it.b, it.k, it.id, it.mut, m)
				publish(it.owner)
			else
				m:Destroy()
			end
		end
	end
	-- light show event every 8 minutes, 90 seconds long
	if now - lastShow > 480 then
		lastShow = now
		showUntil = now + 90
		workspace:SetAttribute("ShowAte", showUntil)
		for _, plr in ipairs(Players:GetPlayers()) do aviso(plr, "🎆 SHOW DE LUZES! Idols raras e brilhantes na passarela!", rgb(255, 120, 230)) end
	end
	-- carried idols: delivered when the thief reaches home; time out after 90 s
	for plr, c in pairs(carrying) do
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local mine = baseOfPlayer(plr)
		if not hrp or not mine then
			returnCarried(plr, nil)
		elseif insideBase(mine, hrp.Position) then
			deliver(plr)
		elseif os.clock() - c.t0 > 90 then
			returnCarried(plr, "⌛ Demorou demais! A idol voltou para a dona.")
		end
	end
	-- income once per second; locks; screens
	local clock = os.clock()
	if clock - lastTick >= 1 then
		lastTick = clock
		for _, b in ipairs(bases) do
			local d = b.owner and data[b.owner]
			if d then
				local inc = 0
				for _, it in pairs(b.idols) do inc = inc + Idols.renda(it.id, it.mut, d.reb) end
				b.cash = b.cash + inc
				b.collectText.Text = "💵 " .. Idols.formatar(b.cash) .. "\n<font size=\"14\">pise para coletar</font>"
				b.collectText.RichText = true
			end
			if b.lockedUntil > 0 then
				local left = math.ceil(b.lockedUntil - now)
				if left <= 0 then
					b.lockedUntil = 0
					b.laser.Transparency = 1
					b.laser.CanCollide = false
					b.lockText.Text = "🔒 TRANCAR"
					if b.owner then aviso(b.owner, "🔓 Sua base destrancou!", rgb(255, 200, 120)) end
				else
					b.lockText.Text = "🔒 " .. left .. "s"
				end
			end
			if b.owner then
				local left = b.lockedUntil > 0 and math.ceil(b.lockedUntil - now) or 0
				b.screen.Text = "BASE DE\n" .. string.upper(b.owner.DisplayName) .. (left > 0 and ("\n🔒 " .. left .. "s") or "")
			end
		end
	end
end)

-- a spawn point (players are moved to their base right away)
do
	local sp = Instance.new("SpawnLocation")
	sp.Anchored = true
	sp.Size = V(12, 1, 12)
	sp.Position = V(0, 1.5, 0)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Duration = 0
	sp.Parent = workspace
end

-- exposed for the offline tests
_G.RoubeTeste = { bases = bases, data = data, walking = walking, carrying = carrying, spawnIdol = spawnIdol, deliver = deliver, returnCarried = returnCarried, hit = hit, insideBase = insideBase, runwayPos = runwayPos, placeInSlot = placeInSlot, indo = indo, freeSlot = freeSlot, save = save }
