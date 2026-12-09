-- Chute e Rouba: Craques Brainrot — server (ServerScriptService).
-- A sunny football stadium: original football brainrots (absurd creatures and foods who play football)
-- walk out of the tunnel along the middle of the pitch; buy them, they make money on the pedestals of
-- your locker room; KICK the ball on the Campo do Chute (stop the power bar at the right moment): the
-- farther it flies, the luckier the zone, and the craque found there goes to your base; steal the
-- craques of the other bases and run back with them; close your gate; show thieves the red card;
-- rebirth for a bigger income and a stronger kick. Progress is saved.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local PhysicsService = game:GetService("PhysicsService")

local Craques = require(ReplicatedStorage:WaitForChild("Craques"))
-- the craques sculpted in 3D: each Model asset is loaded once; Craques.preparar3D checks it (pieces, which way
-- it faces, scale) and the template goes to ReplicatedStorage "Craques3D" for the server and every client.
-- Until it is there (or if it fails) the craques are built out of parts, as before.
local Craques3D = Instance.new("Folder")
Craques3D.Name = "Craques3D"
Craques3D.Parent = ReplicatedStorage
local function carregarCraques3D()
	local InsertService = game:GetService("InsertService")
	for id, dados in pairs(Craques.MODELOS3D) do
		local ok, asset = pcall(function() return InsertService:LoadAsset(dados.modelo) end)
		if ok and asset then
			local tpl, motivo = Craques.preparar3D(id, asset)
			if tpl then
				tpl.Parent = Craques3D
			else
				warn("craque 3D " .. id .. " recusado: " .. tostring(motivo))
			end
			asset:Destroy()
		else
			warn("craque 3D " .. id .. " não carregou: " .. tostring(asset))
		end
	end
	-- the ball on the penalty spot becomes the textured 3D ball; the part ball stays there, hidden
	local mapa = workspace:FindFirstChild("Mapa")
	for _, tpl in ipairs(Craques3D:GetChildren()) do
		local b = tpl:FindFirstChild("Bola")
		if b and mapa and not mapa:FindFirstChild("BolaDoPenalti3D", true) then
			local nova = b:Clone()
			for _, x in ipairs(nova:GetChildren()) do x:Destroy() end
			local tam = b:GetAttribute("Tamanho") or b.Size
			nova.Size = tam * (2.2 / math.max(tam.Y, 0.01))
			nova.CFrame = CFrame.new(Craques.PENALTI + Vector3.new(0, 1.1, 0))
			nova.Anchored = true
			nova.CanCollide = false
			nova.CanQuery = false
			nova.CanTouch = false
			nova.Name = "BolaDoPenalti3D"
			nova.Parent = mapa
			for _, d in ipairs(mapa:GetDescendants()) do
				if d:IsA("BasePart") and (d.Name == "BolaDoPenalti" or d.Name == "ManchaBola") then d.Transparency = 1 end
			end
			break
		end
	end
end
_G.CarregarCraques3D = carregarCraques3D -- (tests)
task.spawn(carregarCraques3D)
local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local rng = Random.new()
local function rand() return rng:NextNumber() end

local store = nil
pcall(function() store = DataStoreService:GetDataStore("ChuteERoubaCraques_v1") end)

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
local Melhorar = remote("RemoteFunction", "Melhorar") -- (kind: "vel" | "forca" | "sorte")
local Chute = remote("RemoteFunction", "Chute") -- ("iniciar") -> start time; ("soltar", press time) -> result
local Missao = remote("RemoteFunction", "Missao") -- ("pegar", 1..3) -> ok, prize, all three done
local ChuteAnim = remote("RemoteEvent", "ChuteAnim") -- (kicker) to every client: play that avatar's kick

-- ---------------------------------------------------------------- lighting: a sunny afternoon
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.6
Lighting.Ambient = rgb(120, 120, 130)
Lighting.OutdoorAmbient = rgb(150, 150, 160)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.6
pcall(function() Lighting.Technology = Enum.Technology.Future end) -- (phones that cannot draw it fall back by themselves)
local function fx(cls, props)
	local e = Instance.new(cls)
	for k, v in pairs(props) do e[k] = v end
	e.Parent = Lighting
	return e
end
fx("Atmosphere", { Density = 0.25, Offset = 0.05, Color = rgb(200, 225, 255), Decay = rgb(140, 180, 230), Glare = 0.1, Haze = 1 })
fx("BloomEffect", { Intensity = 0.4, Size = 24, Threshold = 1.1 })
fx("ColorCorrectionEffect", { Saturation = 0.25, Contrast = 0.1, TintColor = rgb(255, 252, 245) })
fx("SunRaysEffect", { Intensity = 0.05, Spread = 0.6 })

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

-- ---------------------------------------------------------------- the stadium
-- a big sunny football ground: the craques come out of the tunnel at the south and walk north along
-- the middle of the pitch; the 8 locker rooms (bases) on both sides; stands with fans all around;
-- floodlights; and the Campo do Chute (the kick lane) going far to the north through six zones.
local GRASS = Enum.Material.Grass
local WOOD = Enum.Material.WoodPlanks
local BRANCO = rgb(250, 250, 250)
span(-340, -2, -330, 340, 0, 240, rgb(86, 160, 70), GRASS) -- the ground of the stadium
for k = 0, 21 do -- mowing stripes
	if k % 2 == 0 then span(-44, 0, -220 + k * 20, 44, 0.04, -200 + k * 20, rgb(98, 175, 78), GRASS, DECAL) end
end
-- pitch lines: the outline, the halfway line and the centre circle
local function linha(x1, z1, x2, z2) span(math.min(x1, x2) - 0.4, 0.05, math.min(z1, z2) - 0.4, math.max(x1, x2) + 0.4, 0.1, math.max(z1, z2) + 0.4, BRANCO, SP, DECAL) end
linha(-44, -215, 44, -215) linha(-44, 215, 44, 215) linha(-44, -215, -44, 215) linha(44, -215, 44, 215)
for a = 0, 35 do
	local ang = a * math.pi / 18
	part({ Size = V(3.2, 0.1, 0.8), CFrame = CFrame.new(math.cos(ang) * 18, 1.25, math.sin(ang) * 18) * CFrame.Angles(0, -ang + math.pi / 2, 0), Color = BRANCO, Material = SP, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
end
-- the walkway of the craques (the middle of the pitch): a carpet of brighter grass with white borders
local RZ0, RZ1, RW = -200, 200, 14
span(-RW / 2, 0, RZ0, RW / 2, 1.2, RZ1, rgb(120, 200, 90), GRASS)
for _, s in ipairs({ -1, 1 }) do span(s * (RW / 2 + 0.5) - 0.5, 0, RZ0, s * (RW / 2 + 0.5) + 0.5, 1.4, RZ1, BRANCO, SP) end
-- the tunnel at the south end, where they come out
do
	span(-14, 0, RZ0 - 18, -10, 22, RZ0 - 6, rgb(60, 70, 90), Enum.Material.Concrete)
	span(10, 0, RZ0 - 18, 14, 22, RZ0 - 6, rgb(60, 70, 90), Enum.Material.Concrete)
	span(-14, 22, RZ0 - 18, 14, 27, RZ0 - 6, rgb(60, 70, 90), Enum.Material.Concrete)
	span(-10, 0, RZ0 - 18, 10, 22, RZ0 - 16, rgb(15, 15, 20), SP) -- dark inside
	local placa = span(-12, 22.5, RZ0 - 5.9, 12, 26.5, RZ0 - 5.6, rgb(20, 90, 40), SP, DECAL)
	textOn(placa, Enum.NormalId.Back, "⚽ TÚNEL DOS CRAQUES", rgb(255, 230, 90), 12) -- +Z: the face the pitch sees
	for _, s in ipairs({ -1, 1 }) do span(s * 12 - 1, 22, RZ0 - 6.2, s * 12 + 1, 27, RZ0 - 5.8, rgb(255, 210, 60), NEON, DECAL) end
end
-- the penalty area at the north end: the kick spot, its sign and the start of the kick lane
local PENALTI = Craques.PENALTI -- the ball is kicked from here towards +Z
do
	span(-40, 0, 205, 40, 1.2, 250, rgb(100, 180, 80), GRASS)
	linha(-30, 212, 30, 212) linha(-30, 212, -30, 250) linha(30, 212, 30, 250)
	part({ Shape = Enum.PartType.Cylinder, Size = V(0.12, 2.4, 2.4), CFrame = CFrame.new(PENALTI) * CFrame.Angles(0, 0, math.rad(90)), Color = BRANCO, Material = SP, CanCollide = false, CanQuery = false, CanTouch = false })
	local bola = part({ Name = "BolaDoPenalti", Shape = Enum.PartType.Ball, Size = V(2.2, 2.2, 2.2), Position = PENALTI + V(0, 1.1, 0), Color = BRANCO, Material = SP, CanCollide = false })
	for _, o in ipairs({ V(0, 0.9, -0.6), V(0.8, 0.3, -0.6), V(-0.8, 0.3, -0.6), V(0.5, -0.6, -0.7), V(-0.5, -0.6, -0.7) }) do
		part({ Name = "ManchaBola", Shape = Enum.PartType.Ball, Size = V(0.6, 0.6, 0.6), Position = bola.Position + o, Color = rgb(25, 25, 30), Material = SP, CanCollide = false, CanQuery = false })
	end
	local glow = part({ Shape = Enum.PartType.Cylinder, Size = V(0.2, 14, 14), CFrame = CFrame.new(PENALTI + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 210, 60), Material = NEON, Transparency = 0.55, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Name = "AreaDoChute" })
	local _ = glow
	local placa = span(-18, 10, 218, 18, 17, 218.6, rgb(20, 90, 40), SP)
	textOn(placa, Enum.NormalId.Front, "⚽ CAMPO DO CHUTE", rgb(255, 230, 90), 10) -- -Z: seen when coming from the stadium
	textOn(placa, Enum.NormalId.Back, "⚽ CAMPO DO CHUTE", rgb(255, 230, 90), 10)
	span(-18.5, 0, 218, -17.5, 17, 218.6, BRANCO, SP)
	span(17.5, 0, 218, 18.5, 17, 218.6, BRANCO, SP)
end
-- the kick lane: six zones, each with its ground, its decoration and a gate with its luck
local LANE0 = 250 -- z where the lane starts (distances are measured from the penalty spot)
do
	local function z(dist) return PENALTI.Z + dist end
	local CHAO = {
		varzea = { rgb(96, 150, 60), GRASS }, praia = { rgb(240, 215, 140), Enum.Material.Sand }, floresta = { rgb(52, 110, 50), Enum.Material.LeafyGrass },
		neve = { rgb(240, 248, 255), Enum.Material.Snow }, deserto = { rgb(225, 160, 85), Enum.Material.Sand }, vulcao = { rgb(70, 45, 42), Enum.Material.Basalt },
	}
	for i, zona in ipairs(Craques.ZONAS) do
		local fim = (Craques.ZONAS[i + 1] and Craques.ZONAS[i + 1].de) or (Craques.CHUTE_MAX + 60)
		local z0, z1 = math.max(LANE0, z(zona.de)), z(fim)
		local c = CHAO[zona.id]
		span(-90, -2, z0, 90, 0, z1, c[1], c[2])
		span(-12, 0, z0, 12, 0.05, z1, c[1]:Lerp(BRANCO, 0.12), c[2], DECAL)
		-- the gate with the zone's name and luck
		local zg = z(zona.de) + (i == 1 and 20 or 0)
		for _, s in ipairs({ -1, 1 }) do span(s * 26 - 1.5, 0, zg - 1.5, s * 26 + 1.5, 24, zg + 1.5, zona.cor:Lerp(rgb(40, 40, 50), 0.35), Enum.Material.Concrete) end
		local placa = span(-27.5, 24, zg - 1, 27.5, 31, zg + 1, zona.cor:Lerp(rgb(30, 30, 40), 0.55), SP)
		textOn(placa, Enum.NormalId.Front, Craques.maiusculas(zona.nome) .. "  •  SORTE " .. zona.sorte .. "x", rgb(255, 240, 160), 8)
		textOn(placa, Enum.NormalId.Back, Craques.maiusculas(zona.nome), rgb(255, 240, 160), 8)
		-- decoration on both sides of the lane (fixed pattern, no randomness)
		for k = 0, math.floor((z1 - z0) / 28) do
			local zz = z0 + 14 + k * 28
			for _, s in ipairs({ -1, 1 }) do
				local x = s * (32 + ((k * 7 + (s > 0 and 3 or 0)) % 5) * 9)
				if zona.id == "varzea" then
					if k % 3 == 0 then
						for _, dx in ipairs({ -4, 4 }) do span(x + dx - 0.3, 0, zz - 0.3, x + dx + 0.3, 6, zz + 0.3, BRANCO, SP) end
						span(x - 4.3, 6, zz - 0.3, x + 4.3, 6.6, zz + 0.3, BRANCO, SP)
					else
						part({ Size = V(1.6, 2.4, 1.6), Position = V(x, 1.2, zz), Color = rgb(255, 120, 30), Material = SP })
					end
				elseif zona.id == "praia" then
					span(x - 0.6, 0, zz - 0.6, x + 0.6, 12, zz + 0.6, rgb(150, 110, 70), Enum.Material.Wood)
					for a = 0, 4 do
						local ang = a * math.pi * 2 / 5
						part({ Size = V(6, 0.4, 1.6), CFrame = CFrame.new(x + math.cos(ang) * 2.6, 11.6, zz + math.sin(ang) * 2.6) * CFrame.Angles(0, -ang, -0.35), Color = rgb(60, 160, 60), Material = Enum.Material.Grass })
					end
				elseif zona.id == "floresta" then
					span(x - 0.8, 0, zz - 0.8, x + 0.8, 9, zz + 0.8, rgb(100, 70, 45), Enum.Material.Wood)
					part({ Shape = Enum.PartType.Ball, Size = V(10, 10, 10), Position = V(x, 12, zz), Color = rgb(45, 120, 50), Material = Enum.Material.Grass })
				elseif zona.id == "neve" then
					span(x - 0.7, 0, zz - 0.7, x + 0.7, 4, zz + 0.7, rgb(90, 60, 40), Enum.Material.Wood)
					for t = 0, 2 do part({ Shape = Enum.PartType.Ball, Size = V(9 - t * 2.5, 4, 9 - t * 2.5), Position = V(x, 5 + t * 3, zz), Color = t == 2 and BRANCO or rgb(40, 100, 60), Material = t == 2 and Enum.Material.Snow or Enum.Material.Grass }) end
				elseif zona.id == "deserto" then
					span(x - 0.9, 0, zz - 0.9, x + 0.9, 8, zz + 0.9, rgb(70, 150, 70), Enum.Material.Grass)
					span(x - 3.5, 3, zz - 0.7, x - 0.9, 4.4, zz + 0.7, rgb(70, 150, 70), Enum.Material.Grass)
					span(x - 3.5, 3, zz - 0.7, x - 2.1, 6.5, zz + 0.7, rgb(70, 150, 70), Enum.Material.Grass)
				else -- vulcão: rocks and pools of lava
					part({ Shape = Enum.PartType.Ball, Size = V(6, 4, 6), Position = V(x, 1.5, zz), Color = rgb(50, 35, 35), Material = Enum.Material.Basalt })
					if k % 2 == 0 then part({ Shape = Enum.PartType.Cylinder, Size = V(0.2, 7, 7), CFrame = CFrame.new(x * 0.7, 0.05, zz + 10) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 110, 30), Material = NEON, CanCollide = false, CastShadow = false }) end
				end
			end
		end
	end
	-- distance marks every 100 m
	for dist = 100, Craques.CHUTE_MAX, 100 do
		for _, s in ipairs({ -1, 1 }) do
			local p = span(s * 14 - 2.5, 0, z(dist) - 0.3, s * 14 + 2.5, 3, z(dist) + 0.3, rgb(30, 30, 40), SP)
			textOn(p, Enum.NormalId.Front, dist .. " m", rgb(255, 255, 255), 14) -- -Z: the kicker and the ball camera look +Z
			textOn(p, Enum.NormalId.Back, dist .. " m", rgb(255, 255, 255), 14)
		end
	end
	-- the volcano at the end
	for t = 0, 5 do
		part({ Shape = Enum.PartType.Cylinder, Size = V(14, 120 - t * 18, 120 - t * 18), CFrame = CFrame.new(0, 7 + t * 14, z(Craques.CHUTE_MAX) + 120) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(70 - t * 4, 45, 42), Material = Enum.Material.Basalt })
	end
	part({ Shape = Enum.PartType.Cylinder, Size = V(1, 26, 26), CFrame = CFrame.new(0, 91, z(Craques.CHUTE_MAX) + 120) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 120, 30), Material = NEON, CanCollide = false })
	-- low walls along the lane (the stadium continues outside of them)
	for _, s in ipairs({ -1, 1 }) do span(s * 90, 0, LANE0, s * 90 + s * 2, 4, z(Craques.CHUTE_MAX + 200), rgb(200, 200, 205), Enum.Material.Concrete) end
end

-- ---------------------------------------------------------------- the stands, the fans, the floodlights
do
	local crowd = Instance.new("Folder")
	crowd.Name = "Torcida"
	crowd.Parent = map
	local CAMISAS = { rgb(250, 210, 40), rgb(40, 140, 60), rgb(40, 90, 220), rgb(230, 40, 50), rgb(250, 250, 250), rgb(30, 30, 40) }
	local PELE = { rgb(255, 224, 196), rgb(234, 192, 150), rgb(170, 120, 90), rgb(110, 75, 55) }
	local n = 0
	-- a stand: 5 steps going up and outwards; fans on every other seat
	local function arquibancada(cf, comp)
		for row = 0, 4 do
			local c = cf * CFrame.new(0, 2 + row * 3, row * 4)
			part({ Size = V(comp, 3 + row * 3, 4), CFrame = c * CFrame.new(0, -(1.5 + row * 1.5) + 1.5, 0), Color = (row % 2 == 0) and rgb(40, 120, 200) or rgb(250, 250, 250), Material = Enum.Material.Concrete, Parent = crowd })
			for x = -comp / 2 + 3, comp / 2 - 3, 4.5 do
				n = n + 1
				if n % 2 == 0 then
					local base = c * CFrame.new(x, 1.5, 0)
					part({ Size = V(1.6, 2.2, 1), CFrame = base * CFrame.new(0, 1.1, 0), Color = CAMISAS[n % #CAMISAS + 1], Material = Enum.Material.Fabric, Parent = crowd, CanCollide = false, CastShadow = false })
					part({ Shape = Enum.PartType.Ball, Size = V(1.2, 1.2, 1.2), CFrame = base * CFrame.new(0, 2.8, 0), Color = PELE[n % #PELE + 1], Material = SP, Parent = crowd, CanCollide = false, CastShadow = false })
					if n % 6 == 0 then
						part({ Name = "Bandeira", Size = V(2.2, 1.4, 0.1), CFrame = base * CFrame.new(0.9, 4.4, 0), Color = CAMISAS[(n // 6) % #CAMISAS + 1], Material = Enum.Material.Fabric, Parent = crowd, CanCollide = false, CastShadow = false })
					end
				end
			end
		end
	end
	-- the two long stands behind the locker rooms (facing the pitch) and the south stand behind the tunnel
	arquibancada(CFrame.new(-140, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), 430)
	arquibancada(CFrame.new(140, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 430)
	arquibancada(CFrame.new(0, 0, -250) * CFrame.Angles(0, math.rad(180), 0), 260)
	-- floodlights in the four corners
	for _, c in ipairs({ { -130, -235 }, { 130, -235 }, { -130, 230 }, { 130, 230 } }) do
		span(c[1] - 1.5, 0, c[2] - 1.5, c[1] + 1.5, 70, c[2] + 1.5, rgb(180, 185, 195), METAL)
		local cab = span(c[1] - 7, 70, c[2] - 2, c[1] + 7, 78, c[2] + 2, rgb(60, 60, 70), METAL)
		local lamp = part({ Name = "Refletor", Size = V(12, 6, 0.4), CFrame = cab.CFrame * CFrame.new(0, 0, c[2] > 0 and -2.2 or 2.2), Color = rgb(255, 255, 230), Material = NEON, CanCollide = false })
		-- a spotlight aimed at the pitch, off by day: the client turns it on in the evening of the final
		local foco = Instance.new("SpotLight")
		foco.Name = "Foco"
		foco.Face = c[2] > 0 and Enum.NormalId.Front or Enum.NormalId.Back
		foco.Angle = 75
		foco.Range = 60
		foco.Brightness = 4
		foco.Color = rgb(255, 245, 225)
		foco.Enabled = false
		foco.Parent = lamp
	end
end

-- ---------------------------------------------------------------- sky
do
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 12
	sky.Parent = Lighting
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.4
	pcall(function() clouds.Parent = workspace.Terrain end)
end

-- ---------------------------------------------------------------- the stadium dressed up (v15)
-- Only adds: the roofs over the stands with their masts and a lit edge, the back walls, the big screen over
-- the south stand, advertising boards with invented brands, corner flags, the wall around the grounds, the
-- ground outside and a city skyline with windows. Nothing of the old stadium is moved or removed.
local IconesUI = require(ReplicatedStorage:WaitForChild("IconesUI"))
local ESTADIO = {
	telhado = 30, -- height of the underside of the roofs
	telhadoBorda = rgb(19, 33, 63), -- the navy edge of the roofs, with a gold neon line under it
	luzBorda = rgb(255, 200, 60),
	fachada = rgb(236, 238, 244),
	faixa = rgb(40, 120, 200),
	muro = rgb(236, 228, 210),
	chaoFora = rgb(78, 150, 64),
	-- invented brands for the boards (no real brands): text, background, text colour
	marcas = {
		{ "BRAINROT COLA", rgb(220, 30, 45), rgb(255, 255, 255) },
		{ "CHUTEIRA VOADORA", rgb(20, 20, 30), rgb(255, 210, 60) },
		{ "PIZZA DO GOL", rgb(255, 170, 30), rgb(120, 20, 20) },
		{ "CAPIVARA ESPORTES", rgb(30, 140, 70), rgb(255, 255, 255) },
		{ "BANCO BANANINHA", rgb(255, 225, 60), rgb(30, 60, 140) },
		{ "SORVETE POLAR", rgb(120, 200, 255), rgb(20, 40, 110) },
		{ "PIPOCA CRAQUE", rgb(250, 250, 250), rgb(220, 30, 45) },
		{ "TÊNIS FOGUETE", rgb(120, 40, 200), rgb(255, 255, 255) },
	},
}
do
	local est = Instance.new("Folder")
	est.Name = "Estadio"
	est.Parent = map
	local function peca(t) t.Parent = t.Parent or est return part(t) end
	local function caixa(x1, y1, z1, x2, y2, z2, col, mat, extra)
		local t = { Parent = est }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return span(x1, y1, z1, x2, y2, z2, col, mat, t)
	end
	local function viga(a, b, esp, col) -- a beam from a to b
		local L = (b - a).Magnitude
		return peca({ Size = V(esp, esp, L), CFrame = CFrame.lookAt((a + b) / 2, b), Color = col, Material = METAL, CanCollide = false, CanQuery = false })
	end
	local AC = rgb(200, 205, 215)
	local H = ESTADIO.telhado
	-- the ground outside the grounds (below the old ground, so nothing overlaps); parts are at most 2048 wide
	for _, x in ipairs({ -1000, 1000 }) do
		for _, z in ipairs({ -500, 1500 }) do
			peca({ Name = "ChaoFora", Size = V(2000, 2, 2000), Position = V(x, -1.4, z), Color = ESTADIO.chaoFora, Material = GRASS })
		end
	end
	-- the long stands (west s = -1, east s = 1): back wall, roof, the lit edge, masts and stays
	for _, s in ipairs({ -1, 1 }) do
		local face = s < 0 and Enum.NormalId.Right or Enum.NormalId.Left -- the face that looks at the pitch
		caixa(s * 158, 0, -217, s * 161, H, 217, ESTADIO.fachada, Enum.Material.Concrete)
		caixa(s * 157.9, 19, -217, s * 158.1, 22, 217, ESTADIO.faixa, SP, DECAL)
		caixa(s * 161, H, -219, s * 126, H + 1.5, 219, rgb(245, 246, 250), SP, { Name = "Telhado" })
		caixa(s * 127.5, H - 1.6, -219, s * 125.8, H + 1.6, 219, ESTADIO.telhadoBorda, SP, { CanCollide = false })
		caixa(s * 127.6, H - 2, -219, s * 125.9, H - 1.6, 219, ESTADIO.luzBorda, NEON, DECAL)
		for z = -216, 216, 48 do
			caixa(s * 161.2, 0, z - 1, s * 159.2, H + 18, z + 1, AC, METAL)
			viga(V(s * 160, H + 17, z), V(s * 128, H + 1.6, z), 0.6, AC)
		end
	end
	-- the south stand behind the tunnel, and the big screen on its roof
	caixa(-132, 0, -271, 132, H, -268, ESTADIO.fachada, Enum.Material.Concrete)
	caixa(-132, 19, -268.1, 132, 22, -267.9, ESTADIO.faixa, SP, DECAL)
	-- (the roof stops short of the floodlight towers at x = +-130; no mast in the middle, behind the screen)
	caixa(-127, H, -271, 127, H + 1.5, -236, rgb(245, 246, 250), SP, { Name = "Telhado" })
	caixa(-127, H - 1.6, -237.5, 127, H + 1.6, -235.8, ESTADIO.telhadoBorda, SP, { CanCollide = false })
	caixa(-127, H - 2, -236.1, 127, H - 1.6, -235.9, ESTADIO.luzBorda, NEON, DECAL)
	for _, x in ipairs({ -120, -80, -40, 40, 80, 120 }) do
		caixa(x - 1, 0, -271.2, x + 1, H + 18, -269.2, AC, METAL)
		viga(V(x, H + 17, -270), V(x, H + 1.6, -238), 0.6, AC)
	end
	do
		local quadro = caixa(-36, H + 3, -262, 36, H + 41, -259.6, ESTADIO.telhadoBorda, SP, { Name = "TelaoQuadro" })
		local _ = quadro
		for _, x in ipairs({ -20, 20 }) do caixa(x - 1.2, H + 1.5, -262, x + 1.2, H + 3, -259.6, AC, METAL) end
		local tela = caixa(-34, H + 5, -259.6, 34, H + 39, -259.2, rgb(10, 12, 20), SP, { Name = "Telao", CanCollide = false })
		local g = Instance.new("SurfaceGui")
		g.Name = "Tela"
		g.Face = Enum.NormalId.Back -- +Z: the pitch
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 12
		g.LightInfluence = 0
		g.Brightness = 1.4
		g.Parent = tela
		local fundo = Instance.new("Frame")
		fundo.Size = UDim2.new(1, 0, 1, 0)
		fundo.BackgroundColor3 = rgb(19, 33, 63)
		fundo.BorderSizePixel = 0
		fundo.Parent = g
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(rgb(40, 80, 170), rgb(12, 20, 45))
		grad.Rotation = 90
		grad.Parent = fundo
		local img = Instance.new("ImageLabel")
		img.Name = "Logo"
		img.BackgroundTransparency = 1
		img.Size = UDim2.new(0.42, 0, 0.92, 0)
		img.Position = UDim2.new(0.02, 0, 0.04, 0)
		img.Image = "rbxassetid://87021003908289" -- the game's icon
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = fundo
		local function rotulo(nome, texto, y, h, cor)
			local t = Instance.new("TextLabel")
			t.Name = nome
			t.BackgroundTransparency = 1
			t.Size = UDim2.new(0.54, 0, h, 0)
			t.Position = UDim2.new(0.45, 0, y, 0)
			t.Text = texto
			t.TextScaled = true
			t.Font = Enum.Font.LuckiestGuy
			t.TextColor3 = cor
			t.TextStrokeTransparency = 0.2
			t.Parent = fundo
			return t
		end
		rotulo("Titulo", "CHUTE E ROUBA", 0.1, 0.3, rgb(255, 210, 60))
		rotulo("Linha", "CRAQUES BRAINROT", 0.45, 0.2, rgb(255, 255, 255))
		rotulo("Rodape", "CHUTE, ACHE E ROUBE CRAQUES!", 0.72, 0.14, rgb(150, 210, 255))
	end
	-- advertising boards in front of the stands (inner face lit, like LED boards)
	local nMarca = 0
	local function placa(x1, z1, x2, z2, face)
		nMarca = nMarca + 1
		local m = ESTADIO.marcas[(nMarca - 1) % #ESTADIO.marcas + 1]
		local p = caixa(x1, 0, z1, x2, 4, z2, rgb(20, 24, 36), SP, { Name = "Placa" })
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 16
		g.LightInfluence = 0
		g.Parent = p
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, 0, 1, 0)
		f.BackgroundColor3 = m[2]
		f.BorderSizePixel = 0
		f.Parent = g
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(0.9, 0, 0.8, 0)
		t.Position = UDim2.new(0.05, 0, 0.1, 0)
		t.BackgroundTransparency = 1
		t.Text = m[1]
		t.TextScaled = true
		t.Font = Enum.Font.LuckiestGuy
		t.TextColor3 = m[3]
		t.Parent = f
		return p
	end
	for _, s in ipairs({ -1, 1 }) do
		for z = -210, 180, 30 do placa(s * 124 - 0.4, z + 0.3, s * 124 + 0.4, z + 29.7, s < 0 and Enum.NormalId.Right or Enum.NormalId.Left) end
	end
	for _, x in ipairs({ -125, -95, -65, 35, 65, 95 }) do placa(x + 0.3, -243.4, x + 29.7, -242.6, Enum.NormalId.Back) end
	-- corner flags
	for _, c in ipairs({ { -44, -215 }, { 44, -215 }, { -44, 215 }, { 44, 215 } }) do
		caixa(c[1] - 0.2, 0, c[2] - 0.2, c[1] + 0.2, 8, c[2] + 0.2, BRANCO, SP, { Name = "Escanteio", CanCollide = false })
		peca({ Name = "Bandeirinha", Wedge = true, Size = V(0.1, 2.4, 3), CFrame = CFrame.new(c[1], 6.6, c[2] + (c[2] > 0 and -1.6 or 1.6)) * CFrame.Angles(0, c[2] > 0 and 0 or math.pi, 0), Color = rgb(255, 210, 40), Material = Enum.Material.Fabric, CanCollide = false, CastShadow = false })
	end
	-- the wall around the grounds, with pillars and lamps
	local function muro(x1, z1, x2, z2)
		caixa(x1, 0, z1, x2, 10, z2, ESTADIO.muro, Enum.Material.Brick)
		local horizontal = math.abs(x2 - x1) > math.abs(z2 - z1)
		local a, b = horizontal and math.min(x1, x2) or math.min(z1, z2), horizontal and math.max(x1, x2) or math.max(z1, z2)
		local c = horizontal and (z1 + z2) / 2 or (x1 + x2) / 2
		for k = a, b, 40 do
			local x, z = horizontal and k or c, horizontal and c or k
			caixa(x - 1.6, 0, z - 1.6, x + 1.6, 12, z + 1.6, ESTADIO.faixa, Enum.Material.Concrete)
			peca({ Shape = Enum.PartType.Ball, Size = V(2.4, 2.4, 2.4), Position = V(x, 13.2, z), Color = rgb(255, 240, 200), Material = NEON, CanCollide = false, CastShadow = false })
		end
	end
	muro(-341, -331, -339, 241) muro(339, -331, 341, 241) muro(-341, -331, 341, -329)
	muro(-341, 239, -92, 241) muro(92, 239, 341, 241)
	-- the avenue around the wall (west, east and south): asphalt, a yellow middle line, pavements on both sides
	local ASFALTO, CALCADA = rgb(62, 64, 72), rgb(196, 196, 200)
	local function avenida(x1, z1, x2, z2, alongZ)
		caixa(x1, -0.5, z1, x2, -0.2, z2, ASFALTO, Enum.Material.Asphalt, { Name = "Avenida" })
		if alongZ then
			local cx = (x1 + x2) / 2
			caixa(cx - 0.3, -0.2, z1, cx + 0.3, -0.15, z2, rgb(250, 200, 40), SP, DECAL)
			caixa(math.min(x1, x2) - 4, -0.5, z1, math.min(x1, x2), 0, z2, CALCADA, Enum.Material.Concrete, { Name = "Calcada" })
			caixa(math.max(x1, x2), -0.5, z1, math.max(x1, x2) + 4, 0, z2, CALCADA, Enum.Material.Concrete, { Name = "Calcada" })
		else
			local cz = (z1 + z2) / 2
			caixa(x1, -0.2, cz - 0.3, x2, -0.15, cz + 0.3, rgb(250, 200, 40), SP, DECAL)
			caixa(x1, -0.5, math.min(z1, z2) - 4, x2, 0, math.min(z1, z2), CALCADA, Enum.Material.Concrete, { Name = "Calcada" })
			caixa(x1, -0.5, math.max(z1, z2), x2, 0, math.max(z1, z2) + 4, CALCADA, Enum.Material.Concrete, { Name = "Calcada" })
		end
	end
	avenida(-390, -362, -362, 300, true)
	avenida(362, -362, 390, 300, true)
	avenida(-358, -390, 358, -362, false)
	-- the city around the grounds: blocks with windows and glass towers (a fixed pattern, no randomness)
	local CORES = { rgb(240, 222, 196), rgb(214, 228, 240), rgb(246, 206, 190), rgb(206, 234, 214), rgb(226, 214, 240), rgb(200, 206, 220) }
	local semente = 12345
	local function sorteio(a, b)
		semente = (semente * 1103515245 + 12345) % 2147483648
		return a + (b - a) * (semente / 2147483648)
	end
	local cidade = Instance.new("Folder")
	cidade.Name = "Cidade"
	cidade.Parent = est
	local function predio(x, z, w, d, h, vidro)
		local cor = vidro and rgb(150, 175, 200) or CORES[math.floor(sorteio(1, #CORES + 0.999))]
		local p = peca({ Name = "Predio", Size = V(w, h, d), Position = V(x, h / 2 - 0.5, z), Color = cor, Material = vidro and Enum.Material.Glass or Enum.Material.Concrete, Reflectance = vidro and 0.15 or 0, Parent = cidade })
		for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
			local t = Instance.new("Texture")
			t.Texture = vidro and IconesUI.tx_vidro or IconesUI.tx_janelas
			t.Face = f
			t.StudsPerTileU = vidro and 16 or 12
			t.StudsPerTileV = vidro and 16 or 12
			t.Parent = p
		end
		peca({ Size = V(w + 2, 2, d + 2), Position = V(x, h, z), Color = cor:Lerp(rgb(60, 60, 70), 0.35), Material = Enum.Material.Concrete, Parent = cidade })
		if sorteio(0, 1) < 0.5 then -- a water tank or a machine room on the roof
			peca({ Size = V(w * 0.3, 6, d * 0.3), Position = V(x + w * 0.15, h + 4, z - d * 0.1), Color = rgb(170, 170, 180), Material = METAL, Parent = cidade })
		end
	end
	for k = 0, 11 do -- west and east: from behind the south stand to the north end of the grounds
		for _, s in ipairs({ -1, 1 }) do
			local z = -560 + k * 72 + sorteio(-10, 10)
			predio(s * sorteio(440, 520), z, sorteio(40, 64), sorteio(40, 64), sorteio(60, 170), k % 3 == 1)
			if k % 2 == 0 then predio(s * sorteio(580, 660), z + 30, sorteio(50, 80), sorteio(50, 80), sorteio(120, 240), k % 4 == 0) end
		end
	end
	for k = 0, 9 do -- south
		local x = -420 + k * 92 + sorteio(-10, 10)
		predio(x, sorteio(-470, -430), sorteio(44, 70), sorteio(40, 60), sorteio(60, 160), k % 3 == 2)
		predio(x + 40, sorteio(-610, -560), sorteio(50, 80), sorteio(50, 80), sorteio(120, 230), k % 3 == 0)
	end
end

-- ---------------------------------------------------------------- the 8 bases
-- index 1..4 west of the runway, 5..8 east; local frame: origin at the middle of the entrance,
-- +X of the frame points away from the runway (into the base), +Z along the runway.
-- team colours of the 8 locker rooms
local BASE_COLORS = { rgb(230, 40, 50), rgb(40, 120, 230), rgb(250, 200, 30), rgb(40, 160, 80), rgb(150, 60, 220), rgb(255, 120, 30), rgb(30, 30, 40), rgb(0, 170, 190) }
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
	bx(V(60, 1, 80), at(30, -0.5, 0), rgb(205, 170, 120), Enum.Material.WoodPlanks) -- floor (top at y = 1)
	bx(V(60.4, 0.2, 0.4), at(30, 0.1, -40), col, NEON, DECAL)
	bx(V(60.4, 0.2, 0.4), at(30, 0.1, 40), col, NEON, DECAL)
	-- walls: glass on the sides, back wall with the screen, front wall with the entrance
	for _, v in ipairs({ -40, 40 }) do
		bx(V(60, 10, 1), at(30, 5, v), rgb(235, 238, 245), Enum.Material.Concrete)
		bx(V(60, 0.6, 1.2), at(30, 10.2, v), col, NEON)
	end
	bx(V(1, 16, 80), at(60, 8, 0), rgb(240, 240, 245), Enum.Material.Concrete)
	bx(V(1.2, 2, 80), at(59.8, 6, 0), col, SP) -- a stripe of the team colour
	for _, v in ipairs({ -24, 24 }) do
		bx(V(1, 10, 32), at(0, 5, v), rgb(235, 238, 245), Enum.Material.Concrete)
		bx(V(1.2, 0.6, 32), at(0, 10.2, v), col, NEON)
	end
	for _, v in ipairs({ -8.5, 8.5 }) do bx(V(1.4, 12, 1.4), at(0, 6, v), col, NEON) end
	bx(V(1.4, 1.4, 18.4), at(0, 12.4, 0), col, NEON)
	-- the laser door (only collides with the others; see the collision groups)
	local laser = bx(V(0.6, 11, 16), at(0, 5.5, 0), rgb(255, 40, 60), Enum.Material.ForceField, { Transparency = 1, CanCollide = false, Name = "Laser" })
	-- back screen: owner, money waiting, lock timer
	local screen = bx(V(0.4, 9, 40), at(59.3, 9.5, 0), rgb(20, 60, 30), SP, DECAL)
	local screenText = textOn(screen, Enum.NormalId.Left, "BASE LIVRE", col, 14)
	if side == 1 then
		screenText.Parent.Face = Enum.NormalId.Left
	end
	-- pedestals
	local slots = {}
	for k, uv in ipairs(SLOT_UV) do
		local ped = bx(V(1.6, 7, 7), at(uv[1], 0.8, uv[2]) * CFrame.Angles(0, 0, math.rad(90)), rgb(90, 170, 80), Enum.Material.Grass, { Shape = Enum.PartType.Cylinder })
		local rim = bx(V(0.4, 7.4, 7.4), at(uv[1], 1.4, uv[2]) * CFrame.Angles(0, 0, math.rad(90)), rgb(80, 76, 90), NEON, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		slots[k] = { cf = at(uv[1], 1.6, uv[2]) * CFrame.Angles(0, math.rad(90), 0), ped = ped, rim = rim }
	end
	-- dressing-room look: rug, vanity mirrors with bulbs, clothing racks, sofas, a neon crown
	bx(V(26, 0.06, 74), at(38, 1.03, 0), col:Lerp(rgb(255, 255, 255), 0.55), Enum.Material.Fabric, DECAL)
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
	-- a golden trophy over the screen
	bx(V(1.2, 0.8, 3), at(58.8, 14.4, 0), rgb(255, 205, 60), METAL, DECAL)
	bx(V(0.8, 1.6, 0.8), at(58.8, 15.6, 0), rgb(255, 205, 60), METAL, DECAL)
	bx(V(2.4, 2.6, 2.4), at(58.8, 17.6, 0), rgb(255, 205, 60), METAL, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false, CastShadow = false })
	for _, vv in ipairs({ -1.5, 1.5 }) do bx(V(0.4, 1.2, 0.4), at(58.8, 17.8, vv), rgb(255, 205, 60), METAL, DECAL) end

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
-- the daily missions of a player, reset when the day changes
local function missoesDe(d)
	local dia = Craques.diaDe(workspace:GetServerTimeNow())
	if not d.missoes or d.missoes.dia ~= dia then
		d.missoes = { dia = dia, prog = {}, pego = {} }
		for i = 1, Craques.MISSOES_POR_DIA do d.missoes.prog[i] = 0 d.missoes.pego[i] = false end
	end
	return d.missoes, Craques.missoesDoDia(dia)
end
local function rendaDe(plr)
	local d = data[plr]
	local b = baseOfPlayer(plr)
	local inc = 0
	if d and b then for _, it in pairs(b.idols) do inc = inc + Craques.renda(it.id, it.mut, d.reb) end end
	return inc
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
	plr:SetAttribute("Forca", d.forca or 0)
	plr:SetAttribute("Sorte", d.sorte or 0)
	plr:SetAttribute("Chutes", d.chutes or 0)
	plr:SetAttribute("Renda", rendaDe(plr))
	plr:SetAttribute("Missoes", Craques.codificarMissoes((missoesDe(d))))
	plr:SetAttribute("SorteBoost", d.boostAte or 0)
end
local function aviso(plr, msg, col, som) if plr and plr.Parent then Aviso:FireClient(plr, msg, col, som) end end
-- a step in today's missions: "conta" missions add (valor or 1), "max" missions keep the best valor
local function avancarMissao(plr, id, valor)
	local d = data[plr]
	if not d then return end
	local m, lista = missoesDe(d)
	for i, ms in ipairs(lista) do
		if ms.id == id and not m.pego[i] then
			local antes = m.prog[i]
			if Craques.MISSAO[id].tipo == "max" then m.prog[i] = math.max(antes, valor or 0) else m.prog[i] = antes + (valor or 1) end
			if Craques.fracaoMissao(id, ms.meta, antes) < 1 and Craques.fracaoMissao(id, ms.meta, m.prog[i]) >= 1 then
				aviso(plr, "📋 Missão completa! Abra 📋 Missões e pegue o prêmio.", rgb(120, 255, 160), "missao")
			end
		end
	end
end
local function speedOf(plr) local d = data[plr] return Craques.velocidade(d and d.vel or 0) end
local function carrySpeedOf(plr) local d = data[plr] return Craques.velocidadeCarregando(d and d.vel or 0) end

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
	local d = Craques.POR_ID[id]
	local m = Craques.MUTACAO[mut or ""]
	local mutTxt = (m and m.nome ~= "") and ("✨ " .. m.nome .. "\n") or ""
	return mutTxt .. d.nome .. "\n<font size=\"14\">" .. d.rar .. " • " .. line .. "</font>"
end
local stealPrompt -- forward
local walkHome -- forward
local indo = {} -- forward (filled further down)
local function placeInSlot(b, k, id, mut, model)
	local slot = b.slots[k]
	model = model or Craques.construir(id, mut)
	model.PrimaryPart.Anchored = true
	model:PivotTo(slot.cf)
	model.Parent = b.model
	model:SetAttribute("Base", b.i)
	model:SetAttribute("Slot", k)
	model:SetAttribute("Pivo", slot.cf)
	model.Name = "Craque"
	local etiq = model.PrimaryPart:FindFirstChild("Etiqueta")
	if etiq then etiq:Destroy() end
	local d = b.owner and data[b.owner]
	idolLabel(model, labelText(id, mut, Craques.formatar(Craques.renda(id, mut, d and d.reb or 0)) .. "/s"), Craques.RARIDADE[Craques.POR_ID[id].rar].texto)
	slot.rim.Color = Craques.RARIDADE[Craques.POR_ID[id].rar].cor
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
	sell.ActionText = "Vender " .. Craques.formatar(Craques.precoVenda(it.id, it.mut))
	sell.ObjectText = Craques.POR_ID[it.id].nome
	sell.HoldDuration = 1
	sell.MaxActivationDistance = 10
	sell.RequiresLineOfSight = false
	sell.KeyboardKeyCode = Enum.KeyCode.F
	sell.Parent = root
	local steal = Instance.new("ProximityPrompt")
	steal.Name = "Roubar"
	steal.ActionText = "Roubar"
	steal.ObjectText = Craques.POR_ID[it.id].nome
	steal.HoldDuration = 1.3
	steal.MaxActivationDistance = 10
	steal.RequiresLineOfSight = false
	steal.KeyboardKeyCode = Enum.KeyCode.E
	steal.Parent = root
	sell.Triggered:Connect(function(plr)
		if b.owner ~= plr or b.idols[k] ~= it then return end
		local d = data[plr]
		if not d then return end
		d.money = d.money + Craques.precoVenda(it.id, it.mut)
		clearSlot(b, k)
		aviso(plr, "💸 Vendeu " .. Craques.POR_ID[it.id].nome .. " por " .. Craques.formatar(Craques.precoVenda(it.id, it.mut)), rgb(120, 255, 160))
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
		aviso(plr, "🏃 Leve " .. Craques.POR_ID[it.id].nome .. " para a SUA base!", rgb(255, 220, 80))
		aviso(b.owner, "🚨 " .. plr.DisplayName .. " está roubando " .. Craques.POR_ID[it.id].nome .. "! Mostre o cartão vermelho!", rgb(255, 90, 90), "alarme")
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
		aviso(b.owner, "✅ " .. Craques.POR_ID[c.id].nome .. " voltou para a sua base!", rgb(120, 255, 160))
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
		returnCarried(plr, "😬 Sua base está cheia! O craque voltou para o dono.")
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
	avancarMissao(plr, "roubar")
	aviso(plr, "😎 Roubou " .. Craques.POR_ID[c.id].nome .. "!", rgb(255, 220, 80), "compra")
	if c.from.owner then aviso(c.from.owner, "💔 " .. plr.DisplayName .. " roubou " .. Craques.POR_ID[c.id].nome .. "!", rgb(255, 90, 90)) publish(c.from.owner) end
	publish(plr)
end

-- ---------------------------------------------------------------- join / leave / save
local function load(plr)
	local saved = nil
	local ok = true
	if store then
		ok = pcall(function() saved = store:GetAsync("p" .. plr.UserId) end)
	end
	local d = { money = 100, reb = 0, steals = 0, vel = 0, forca = 0, sorte = 0, chutes = 0, colecao = {}, lista = {}, noSave = not ok }
	if type(saved) == "table" then
		d.money = tonumber(saved.money) or 100
		d.reb = tonumber(saved.reb) or 0
		d.vel = math.clamp(math.floor(tonumber(saved.vel) or 0), 0, Craques.VEL_MAX)
		d.steals = tonumber(saved.steals) or 0
		d.forca = math.clamp(math.floor(tonumber(saved.forca) or 0), 0, Craques.FORCA_MAX)
		d.sorte = math.clamp(math.floor(tonumber(saved.sorte) or 0), 0, Craques.SORTE_MAX)
		d.chutes = math.max(0, math.floor(tonumber(saved.chutes) or 0))
		if type(saved.colecao) == "table" then for _, id in ipairs(saved.colecao) do if Craques.POR_ID[id] then d.colecao[id] = true end end end
		if type(saved.lista) == "table" then d.lista = saved.lista end
		local m = saved.missoes
		if type(m) == "table" and tonumber(m.dia) and type(m.prog) == "table" and type(m.pego) == "table" then
			d.missoes = { dia = tonumber(m.dia), prog = {}, pego = {} }
			for i = 1, Craques.MISSOES_POR_DIA do
				d.missoes.prog[i] = math.max(0, math.floor(tonumber(m.prog[i]) or 0))
				d.missoes.pego[i] = m.pego[i] == true
			end
		end
		d.boostAte = tonumber(saved.boostAte)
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
		store:SetAsync("p" .. plr.UserId, { money = math.floor(d.money), reb = d.reb, vel = d.vel, forca = d.forca, sorte = d.sorte, chutes = d.chutes, steals = d.steals, colecao = col, lista = lista,
			missoes = d.missoes, boostAte = d.boostAte })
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
		b.screen.Text = "BASE DE\n" .. Craques.maiusculas(plr.DisplayName)
		for _, entry in ipairs(d.lista) do
			local id, mut = string.match(tostring(entry), "^([^:]+):?(.*)$")
			local k = freeSlot(b)
			if id and Craques.POR_ID[id] and k then placeInSlot(b, k, id, Craques.MUTACAO[mut] and mut or "") end
		end
		plr:SetAttribute("Base", b.i)
	else
		aviso(plr, "😢 Todas as bases estão ocupadas neste servidor. Entre em outro!", rgb(255, 120, 120))
	end
	-- the lightstick
	local function giveTool()
		local bp = plr:FindFirstChildOfClass("Backpack")
		if bp and not bp:FindFirstChild("Bastao de Luz") and not (plr.Character and plr.Character:FindFirstChild("Bastao de Luz")) then
			local tool = ReplicatedStorage:WaitForChild("Cartao Vermelho", 5)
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

-- ---------------------------------------------------------------- the red card (expels thieves)
do
	local tool = Instance.new("Tool")
	tool.Name = "Cartao Vermelho"
	tool.ToolTip = "Mostre o cartão vermelho aos ladrões!"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, -0.6, 0)
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = V(0.15, 2.2, 1.5)
	h.Color = rgb(225, 25, 35)
	h.Material = NEON
	h.CanCollide = false
	h.Massless = true
	h.Parent = tool
	local pl = Instance.new("PointLight")
	pl.Color = rgb(255, 60, 60)
	pl.Range = 8
	pl.Brightness = 1.2
	pl.Parent = h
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
					returnCarried(plr, "🟥 CARTÃO VERMELHO de " .. attacker.DisplayName .. "! O craque voltou.")
					aviso(attacker, "🟥 Expulsou o ladrão! O craque voltou.", rgb(120, 255, 160), "acerto")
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
				pe.Color = ColorSequence.new(rgb(255, 50, 50))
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
	if d:IsA("Tool") and d.Name == "Cartao Vermelho" and not d:GetAttribute("Ligado") then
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
runway.Name = "Passarela" -- (the walkway of the craques)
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
	local id, mut = Craques.sortear(rand, show)
	local m = Craques.construir(id, mut)
	nextId = nextId + 1
	local key = "i" .. nextId
	local t0 = workspace:GetServerTimeNow()
	m.Name = key
	m:SetAttribute("T0", t0)
	m:SetAttribute("Vel", VEL)
	m:SetAttribute("Z0", RZ0)
	m:SetAttribute("Z1", RZ1)
	m:SetAttribute("Preco", math.floor(Craques.POR_ID[id].preco * Craques.MUTACAO[mut].mult))
	m:PivotTo(CFrame.new(0, 1.2, RZ0) * CFrame.Angles(0, math.rad(180), 0))
	idolLabel(m, labelText(id, mut, Craques.formatar(m:GetAttribute("Preco"))), Craques.RARIDADE[Craques.POR_ID[id].rar].texto)
	m.Parent = runway
	walking[key] = { model = m, id = id, mut = mut, t0 = t0 }
	if Craques.RARIDADE[Craques.POR_ID[id].rar].ordem >= 5 then
		for _, plr in ipairs(Players:GetPlayers()) do aviso(plr, "🌟 Um craque " .. Craques.POR_ID[id].rar .. " saiu do túnel: " .. Craques.POR_ID[id].nome .. "!", Craques.RARIDADE[Craques.POR_ID[id].rar].texto) end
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
	indo[model] = { b = b, k = k, id = id, mut = mut, owner = plr, t0 = t0, dur = Craques.comprimento(pts) / VEL_INDO }
end
Comprar.OnServerEvent:Connect(function(plr, key)
	local w = type(key) == "string" and walking[key]
	local d = data[plr]
	local b = baseOfPlayer(plr)
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not w or not d or not b or not hrp then return end
	local pos = runwayPos(w, workspace:GetServerTimeNow())
	if (V(hrp.Position.X, pos.Y, hrp.Position.Z) - pos).Magnitude > 20 then return end
	local price = math.floor(Craques.POR_ID[w.id].preco * Craques.MUTACAO[w.mut].mult)
	if d.money < price then aviso(plr, "💰 Falta dinheiro para " .. Craques.POR_ID[w.id].nome, rgb(255, 120, 120)) return end
	local k = freeSlot(b)
	if not k then aviso(plr, "😬 Sua base está cheia! Venda um craque.", rgb(255, 120, 120)) return end
	walking[key] = nil
	d.money = d.money - price
	d.colecao[w.id] = true
	for _, a in ipairs({ "T0", "Vel", "Z0", "Z1", "Preco" }) do w.model:SetAttribute(a, nil) end
	walkHome(plr, b, k, w.id, w.mut, w.model, pos)
	avancarMissao(plr, "comprar")
	aviso(plr, "⭐ " .. Craques.POR_ID[w.id].nome .. " é seu! Ele está indo para a sua base.", rgb(255, 220, 80), "compra")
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
		aviso(plr, "💵 +" .. Craques.formatar(b.cash), rgb(120, 255, 160), "moedas")
		avancarMissao(plr, "coletar")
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
	local cost = Craques.custoRenascer(d.reb)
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
	aviso(plr, "🔁 RENASCEU! Agora seus craques rendem " .. string.format("%.1f", 1 + 0.5 * d.reb) .. "x", rgb(255, 220, 80), "renascer")
	publish(plr)
	save(plr)
	return true
end
Melhorar.OnServerInvoke = function(plr, tipo)
	local d = data[plr]
	if not d then return false, "erro" end
	tipo = (tipo == "forca" or tipo == "sorte") and tipo or "vel"
	local nivel = d[tipo] or 0
	local max = ({ vel = Craques.VEL_MAX, forca = Craques.FORCA_MAX, sorte = Craques.SORTE_MAX })[tipo]
	if nivel >= max then return false, "max" end
	local cost = ({ vel = Craques.custoVelocidade, forca = Craques.custoForca, sorte = Craques.custoSorte })[tipo](nivel)
	if d.money < cost then return false, "dinheiro" end
	d.money = d.money - cost
	d[tipo] = nivel + 1
	if tipo == "vel" then
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum and not stunned[plr] then hum.WalkSpeed = carrying[plr] and carrySpeedOf(plr) or speedOf(plr) end
		aviso(plr, "⚡ Velocidade nível " .. d.vel .. "!", rgb(120, 220, 255), "compra")
	elseif tipo == "forca" then
		aviso(plr, "🦵 Força do chute nível " .. d.forca .. "! (" .. math.floor(Craques.distanciaBase(d.forca, d.reb)) .. " m)", rgb(255, 200, 80), "compra")
	else
		aviso(plr, "🍀 Sorte nível " .. d.sorte .. "! (" .. string.format("%.2f", Craques.sorteJogador(d.sorte)) .. "x)", rgb(120, 255, 140), "compra")
	end
	publish(plr)
	return true
end

-- ---------------------------------------------------------------- the kick (Campo do Chute)
-- "iniciar" starts the power bar (the server keeps its start time); "soltar" with the time the bar was
-- stopped on the phone (server clock): the bar's value there gives the grade and the distance; the zone
-- where the ball lands gives the luck; the craque found goes to a free pedestal (or is sold if full)
local chutes, ultimoChute = {}, {}
Chute.OnServerInvoke = function(plr, acao, t)
	local d = data[plr]
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not d or not hrp then return nil, "erro" end
	local agora = workspace:GetServerTimeNow()
	if acao == "iniciar" then
		if carrying[plr] then return nil, "carregando" end
		if (V(hrp.Position.X, PENALTI.Y, hrp.Position.Z) - PENALTI).Magnitude > 18 then return nil, "longe" end
		local falta = Craques.CHUTE_CD - (agora - (ultimoChute[plr] or -1e9))
		if falta > 0 then return nil, "espera", falta end
		chutes[plr] = { t0 = agora }
		return agora
	elseif acao == "soltar" then
		local c = chutes[plr]
		chutes[plr] = nil
		if not c or agora - c.t0 > 30 then return nil, "erro" end
		t = tonumber(t)
		if not t or t < c.t0 or t > agora + 0.25 then t = agora end
		ultimoChute[plr] = agora
		local v = Craques.barra(t - c.t0)
		local nota = Craques.qualidade(v)
		local dist = Craques.distancia(d.forca, d.reb, v)
		local zona = Craques.zonaEm(dist)
		local sorte = zona.sorte * Craques.sorteJogador(d.sorte)
		if d.boostAte and agora < d.boostAte then sorte = sorte * Craques.BONUS_SORTE end
		local id, mut = Craques.sortearChute(rand, sorte)
		d.chutes = (d.chutes or 0) + 1
		d.colecao[id] = true
		local destino = "vendido"
		local b = baseOfPlayer(plr)
		local k = b and freeSlot(b)
		if k then
			placeInSlot(b, k, id, mut)
			destino = "base"
		else
			d.money = d.money + Craques.precoVenda(id, mut)
		end
		local def = Craques.POR_ID[id]
		ChuteAnim:FireAllClients(plr)
		avancarMissao(plr, "chutar")
		if nota == "PERFEITO!" then avancarMissao(plr, "perfeito") end
		for iz, z in ipairs(Craques.ZONAS) do if z == zona then avancarMissao(plr, "zona", iz) end end
		avancarMissao(plr, "raridade", Craques.RARIDADE[def.rar].ordem)
		if Craques.RARIDADE[def.rar].ordem >= 5 then
			for _, p in ipairs(Players:GetPlayers()) do
				aviso(p, "⚽ " .. plr.DisplayName .. " chutou " .. math.floor(dist) .. " m e achou um " .. def.rar .. ": " .. def.nome .. "!", Craques.RARIDADE[def.rar].texto)
			end
		end
		publish(plr)
		return { v = v, nota = nota, dist = dist, zona = zona.id, sorte = sorte, id = id, mut = mut, destino = destino }
	end
	return nil, "erro"
end

Missao.OnServerInvoke = function(plr, acao, i)
	local d = data[plr]
	if not d or acao ~= "pegar" then return false, "erro" end
	local m, lista = missoesDe(d)
	i = tonumber(i)
	local ms = i and lista[i]
	if not ms then return false, "erro" end
	if m.pego[i] then return false, "pego" end
	if Craques.fracaoMissao(ms.id, ms.meta, m.prog[i]) < 1 then return false, "falta" end
	m.pego[i] = true
	local premio = Craques.premioMissao(ms.id, rendaDe(plr))
	d.money = d.money + premio
	local todas = true
	for k = 1, Craques.MISSOES_POR_DIA do if not m.pego[k] then todas = false end end
	if todas then
		d.boostAte = workspace:GetServerTimeNow() + Craques.BONUS_DURACAO
		aviso(plr, "🍀 As 3 missões feitas! Sorte " .. Craques.BONUS_SORTE .. "x no chute por " .. math.floor(Craques.BONUS_DURACAO / 60) .. " minutos!", rgb(120, 255, 160), "renascer")
	end
	publish(plr)
	return true, premio, todas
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
		for _, plr in ipairs(Players:GetPlayers()) do aviso(plr, "🏆 FINAL DO CAMPEONATO! Craques raros saindo do túnel!", rgb(255, 120, 230)) end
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
			returnCarried(plr, "⌛ Demorou demais! O craque voltou para o dono.")
		end
	end
	-- income once per second; locks; screens
	local clock = os.clock()
	if clock - lastTick >= 1 then
		lastTick = clock
		local hoje = Craques.diaDe(workspace:GetServerTimeNow())
		for plr, d in pairs(data) do if d.missoes and d.missoes.dia ~= hoje then publish(plr) end end
		for _, b in ipairs(bases) do
			local d = b.owner and data[b.owner]
			if d then
				local inc = 0
				for _, it in pairs(b.idols) do inc = inc + Craques.renda(it.id, it.mut, d.reb) end
				b.cash = b.cash + inc
				b.collectText.Text = "💵 " .. Craques.formatar(b.cash) .. "\n<font size=\"14\">pise para coletar</font>"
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
				b.screen.Text = "BASE DE\n" .. Craques.maiusculas(b.owner.DisplayName) .. (left > 0 and ("\n🔒 " .. left .. "s") or "")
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
_G.RoubeTeste = { Chute = Chute, ChuteAnim = ChuteAnim, Missao = Missao, avancarMissao = avancarMissao, PENALTI = PENALTI, ultimoChute = ultimoChute, bases = bases, data = data, walking = walking, carrying = carrying, spawnIdol = spawnIdol, deliver = deliver, returnCarried = returnCarried, hit = hit, insideBase = insideBase, runwayPos = runwayPos, placeInSlot = placeInSlot, indo = indo, freeSlot = freeSlot, save = save }
