-- Gera o mapa de Porto Solaris: cidade, ruas com sinalização, porto, praia e área de encontro.
-- Coordenadas: X leste, Z sul, topo do chão em Y=0. Mar ao sul (Z>300), porto a leste (X>315).
--
-- Com o mapa importado no lugar (Workspace.Clearview, a Clearview City do dono: tools/limpar_mapa.py), este
-- mapa antigo não é montado: só o Encontro (vagas, vitrine, placa, postes e o ponto de nascimento), em cima do
-- estacionamento do shopping da Clearview (MapBuilder.buildEncontro). O mapa antigo continua aqui inteiro: sem
-- a Clearview no lugar, o Bootstrap volta a montá-lo.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local MapBuilder = {}

local ROAD_W = 30
local ROAD_X = { -300, -100, 100, 300 }
local ROAD_Z = { -200, 0, 200 }
local X_MIN, X_MAX = -600, 620
local Z_MIN, Z_LAND = -400, 300

export type Config = { seed: number? }

local M = Enum.Material
local C = Color3.fromRGB

local function part(parent: Instance, name: string, size: Vector3, pos: Vector3 | CFrame, color: Color3, material: Enum.Material?, props: { [string]: any }?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	if typeof(pos) == "CFrame" then
		p.CFrame = pos :: CFrame
	else
		p.CFrame = CFrame.new(pos :: Vector3)
	end
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function folder(parent: Instance, name: string)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function labelSign(parent: Instance, text: string, size: Vector3, cf: CFrame, bg: Color3, fg: Color3, face: Enum.NormalId)
	local p = part(parent, "Sign_" .. text, size, cf, bg, M.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = fg
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.Parent = gui
	return p
end

-- ===== Terreno =====
local function buildGround(root: Folder)
	local g = folder(root, "Ground")
	part(g, "Land", Vector3.new(X_MAX - X_MIN, 4, Z_LAND - Z_MIN), Vector3.new((X_MAX + X_MIN) / 2, -2, (Z_LAND + Z_MIN) / 2), C(96, 140, 80), M.Grass)
	part(g, "Sea", Vector3.new(1700, 6, 520), Vector3.new(10, -5, 560), C(20, 110, 170), M.SmoothPlastic, { Reflectance = 0.15 })
	-- paredes invisíveis nos limites do mundo
	local function wall(name, size, pos)
		part(g, name, size, pos, C(0, 0, 0), M.SmoothPlastic, { Transparency = 1, CanQuery = false })
	end
	wall("WallW", Vector3.new(4, 300, 1300), Vector3.new(X_MIN - 12, 140, 200))
	wall("WallE", Vector3.new(4, 300, 1300), Vector3.new(X_MAX + 12, 140, 200))
	wall("WallN", Vector3.new(1260, 300, 4), Vector3.new(10, 140, Z_MIN - 12))
	wall("WallS", Vector3.new(1260, 300, 4), Vector3.new(10, 140, 800))
end

-- ===== Ruas e sinalização =====
local function buildRoads(root: Folder)
	local f = folder(root, "Roads")
	local asphalt = C(48, 50, 56)
	local roadLen_Z = Z_LAND - Z_MIN - 85 -- até a calçada da praia
	local zMin, zMax = Z_MIN, 215

	for _, z in ROAD_Z do
		part(f, "RoadEW", Vector3.new(X_MAX - X_MIN, 0.3, ROAD_W), Vector3.new((X_MAX + X_MIN) / 2, 0.05, z), asphalt, M.Asphalt)
	end
	for _, x in ROAD_X do
		part(f, "RoadNS", Vector3.new(ROAD_W, 0.3, zMax - zMin), Vector3.new(x, 0.05, (zMax + zMin) / 2), asphalt, M.Asphalt)
	end

	local white, yellow = C(235, 235, 235), C(245, 200, 40)
	local function inIntersection(v: number, roads: { number }): boolean
		for _, r in roads do
			if math.abs(v - r) < ROAD_W / 2 + 4 then
				return true
			end
		end
		return false
	end

	local mk = folder(f, "Markings")
	-- linha central tracejada + bordas contínuas nas ruas L-O
	for _, z in ROAD_Z do
		local x = X_MIN + 10
		while x < X_MAX - 10 do
			if not inIntersection(x, ROAD_X) then
				part(mk, "Dash", Vector3.new(6, 0.06, 0.6), Vector3.new(x, 0.22, z), yellow, M.SmoothPlastic, { CanCollide = false })
			end
			x += 14
		end
		for _, off in { -13.5, 13.5 } do
			part(mk, "Edge", Vector3.new(X_MAX - X_MIN, 0.06, 0.4), Vector3.new((X_MAX + X_MIN) / 2, 0.22, z + off), white, M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- ruas N-S
	for _, x in ROAD_X do
		local z = zMin + 10
		while z < zMax - 10 do
			if not inIntersection(z, ROAD_Z) then
				part(mk, "Dash", Vector3.new(0.6, 0.06, 6), Vector3.new(x, 0.22, z), yellow, M.SmoothPlastic, { CanCollide = false })
			end
			z += 14
		end
		for _, off in { -13.5, 13.5 } do
			part(mk, "Edge", Vector3.new(0.4, 0.06, zMax - zMin), Vector3.new(x + off, 0.22, (zMax + zMin) / 2), white, M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- faixas de pedestre em cada cruzamento
	for _, x in ROAD_X do
		for _, z in ROAD_Z do
			for i = -5, 5 do
				local o = i * 2.6
				for _, s in { -1, 1 } do
					part(mk, "Zebra", Vector3.new(1.4, 0.06, 5), Vector3.new(x + o, 0.23, z + s * 20), white, M.SmoothPlastic, { CanCollide = false })
					part(mk, "Zebra", Vector3.new(5, 0.06, 1.4), Vector3.new(x + s * 20, 0.23, z + o), white, M.SmoothPlastic, { CanCollide = false })
				end
			end
		end
	end
	return roadLen_Z
end

-- ===== Semáforos (ciclo real: eixo N-S verde 8s, amarelo 2s, depois L-O) =====
local function buildSignals(root: Folder)
	local f = folder(root, "Signals")
	local groups = { NS = {}, EW = {} }
	local colors = { C(255, 50, 40), C(255, 200, 30), C(40, 230, 90) } -- vermelho, amarelo, verde

	for _, x in ROAD_X do
		for _, z in ROAD_Z do
			local px, pz = x + 19, z + 19
			part(f, "Pole", Vector3.new(0.8, 14, 0.8), Vector3.new(px, 7, pz), C(60, 60, 64), M.Metal)
			part(f, "Head", Vector3.new(3, 8.5, 3), Vector3.new(px, 13, pz), C(25, 25, 28), M.SmoothPlastic)
			for _, axis in { "NS", "EW" } do
				local lamps = {}
				for i = 1, 3 do
					local y = 15.5 - (i - 1) * 2.5
					local pos = axis == "NS" and Vector3.new(px, y, pz - 1.55) or Vector3.new(px - 1.55, y, pz)
					local size = axis == "NS" and Vector3.new(1.8, 1.8, 0.2) or Vector3.new(0.2, 1.8, 1.8)
					lamps[i] = part(f, "Lamp", size, pos, colors[i], M.SmoothPlastic, { CanCollide = false })
				end
				table.insert(groups[axis], lamps)
			end
			-- placa de limite de velocidade
			local sx = x - 19
			part(f, "SignPole", Vector3.new(0.4, 8, 0.4), Vector3.new(sx, 4, z - 19), C(120, 120, 124), M.Metal)
			labelSign(f, "50", Vector3.new(3.2, 3.2, 0.3), CFrame.new(sx, 8.5, z - 19), C(250, 250, 250), C(200, 20, 20), Enum.NormalId.Front)
			labelSign(f, "50", Vector3.new(3.2, 3.2, 0.3), CFrame.new(sx, 8.5, z - 19) * CFrame.Angles(0, math.pi, 0), C(250, 250, 250), C(200, 20, 20), Enum.NormalId.Front)
		end
	end

	local function setState(axis: string, state: number)
		-- state: 1 vermelho, 2 amarelo, 3 verde
		for _, lamps in groups[axis] do
			for i, lamp in lamps do
				local on = i == state
				lamp.Material = on and M.Neon or M.SmoothPlastic
				lamp.Transparency = on and 0 or 0.65
			end
		end
	end

	task.spawn(function()
		while true do
			setState("NS", 3)
			setState("EW", 1)
			task.wait(8)
			setState("NS", 2)
			task.wait(2)
			setState("NS", 1)
			setState("EW", 3)
			task.wait(8)
			setState("EW", 2)
			task.wait(2)
		end
	end)
end

-- ===== Cidade =====
local function buildCity(root: Folder, rng: Random)
	local f = folder(root, "City")
	local palette = { C(205, 195, 180), C(170, 185, 200), C(225, 160, 120), C(150, 170, 150), C(235, 230, 220), C(120, 130, 150) }
	local xBlocks = { { -585, -315 }, { -285, -115 }, { -85, 85 }, { 115, 285 }, { 315, 600 } }
	local zBlocks = { { -385, -215 }, { -185, -15 }, { 15, 185 } }

	for xi, xb in xBlocks do
		for zi, zb in zBlocks do
			local isPort = xi == 5 and zi >= 2
			local isMeet = xi == 2 and zi == 3
			if not isPort and not isMeet then
				local nx = math.floor((xb[2] - xb[1]) / 44)
				local nz = math.floor((zb[2] - zb[1]) / 44)
				for i = 0, nx - 1 do
					for j = 0, nz - 1 do
						if rng:NextNumber() > 0.18 then
							local cx = xb[1] + (i + 0.5) * ((xb[2] - xb[1]) / nx)
							local cz = zb[1] + (j + 0.5) * ((zb[2] - zb[1]) / nz)
							local w, d = rng:NextInteger(24, 34), rng:NextInteger(24, 34)
							local h = rng:NextInteger(16, 70)
							local col = palette[rng:NextInteger(1, #palette)]
							part(f, "Building", Vector3.new(w, h, d), Vector3.new(cx, h / 2, cz), col, M.Concrete)
							part(f, "Roof", Vector3.new(w + 1, 1, d + 1), Vector3.new(cx, h + 0.5, cz), col:Lerp(C(40, 40, 45), 0.5), M.Concrete)
							part(f, "GlassX", Vector3.new(w + 0.4, h * 0.72, d * 0.6), Vector3.new(cx, h * 0.5, cz), C(40, 80, 100), M.Glass, { Transparency = 0.2, CanCollide = false })
							part(f, "GlassZ", Vector3.new(w * 0.6, h * 0.72, d + 0.4), Vector3.new(cx, h * 0.5, cz), C(40, 80, 100), M.Glass, { Transparency = 0.2, CanCollide = false })
						end
					end
				end
			end
		end
	end
end

-- ===== Porto =====
local function container(parent: Instance, cf: CFrame, color: Color3)
	part(parent, "Container", Vector3.new(8, 8.5, 20), cf, color, M.Metal)
end

local function buildPort(root: Folder, rng: Random)
	local f = folder(root, "Port")
	part(f, "Apron", Vector3.new(305, 0.4, 485), Vector3.new(467.5, -0.1, 57.5), C(130, 130, 135), M.Concrete)
	part(f, "Pier", Vector3.new(140, 2.4, 140), Vector3.new(470, -1.1, 370), C(150, 150, 155), M.Concrete)

	local boxColors = { C(200, 50, 40), C(40, 90, 170), C(230, 170, 30), C(40, 140, 90), C(220, 220, 220), C(140, 60, 150) }
	local yard = folder(f, "Containers")
	local ci = 0
	local x = 345
	while x <= 595 do
		ci += 1
		if ci % 6 ~= 0 then
			for zi = 0, 13 do
				if zi % 5 ~= 4 then
					local z = -170 + zi * 24
					local stack = rng:NextInteger(0, 3)
					for h = 0, stack - 1 do
						container(yard, CFrame.new(x, 4.45 + h * 8.5, z), boxColors[rng:NextInteger(1, #boxColors)])
					end
				end
			end
		end
		x += 11
	end

	-- navios atracados dos dois lados do píer (eixo longo = Z)
	local function ship(name: string, cx: number, hullColor: Color3)
		local s = folder(f, name)
		local len, wid = 150, 36
		local cz = 420
		part(s, "Hull", Vector3.new(wid, 14, len), Vector3.new(cx, 5, cz), hullColor, M.Metal)
		part(s, "Waterline", Vector3.new(wid + 0.2, 3, len), Vector3.new(cx, -1, cz), C(150, 30, 30), M.Metal)
		part(s, "Bow", Vector3.new(wid * 0.707, 14, wid * 0.707), CFrame.new(cx, 5, cz + len / 2) * CFrame.Angles(0, math.rad(45), 0), hullColor, M.Metal)
		part(s, "Deck", Vector3.new(wid - 2, 0.6, len), Vector3.new(cx, 12.3, cz), C(90, 90, 95), M.DiamondPlate)
		part(s, "Bridge", Vector3.new(26, 18, 18), Vector3.new(cx, 21, cz - len / 2 + 14), C(235, 235, 240), M.SmoothPlastic)
		part(s, "BridgeWindows", Vector3.new(26.4, 4, 18.4), Vector3.new(cx, 26, cz - len / 2 + 14), C(30, 60, 90), M.Glass, { CanCollide = false })
		local funnel = part(s, "Funnel", Vector3.new(14, 8, 8), CFrame.new(cx, 34, cz - len / 2 + 14) * CFrame.Angles(0, 0, math.rad(90)), C(220, 60, 40), M.Metal)
		funnel.Shape = Enum.PartType.Cylinder
		for col = -1, 1, 2 do
			for row = 0, 5 do
				for h = 0, rng:NextInteger(1, 3) do
					container(s, CFrame.new(cx + col * 8.6, 17 + h * 8.5, cz - 10 + row * 22), boxColors[rng:NextInteger(1, #boxColors)])
				end
			end
		end
	end
	ship("ShipWest", 370, C(30, 50, 90))
	ship("ShipEast", 570, C(35, 35, 40))

	-- guindaste de pórtico sobre o píer, braço alcançando os navios
	local crane = folder(f, "Crane")
	local yellow = C(245, 185, 20)
	for _, cx in { 402, 538 } do
		for _, dz in { -8, 8 } do
			part(crane, "Leg", Vector3.new(3, 44, 3), Vector3.new(cx, 22, 350 + dz), yellow, M.Metal)
		end
	end
	for _, dz in { -8, 8 } do
		part(crane, "Beam", Vector3.new(260, 4, 4), Vector3.new(470, 45, 350 + dz), yellow, M.Metal)
	end
	part(crane, "Trolley", Vector3.new(14, 6, 20), Vector3.new(470, 41, 350), C(60, 60, 64), M.Metal)

	-- portaria
	part(f, "GateHouse", Vector3.new(10, 9, 14), Vector3.new(335, 4.5, 15), C(230, 230, 235), M.SmoothPlastic)
	labelSign(f, "PORTO SOLARIS", Vector3.new(30, 5, 0.6), CFrame.new(330, 18, 115) * CFrame.Angles(0, math.rad(-90), 0), C(20, 60, 110), C(255, 255, 255), Enum.NormalId.Front)
	part(f, "SignPostA", Vector3.new(1, 18, 1), Vector3.new(330, 9, 100), C(60, 60, 64), M.Metal)
	part(f, "SignPostB", Vector3.new(1, 18, 1), Vector3.new(330, 9, 130), C(60, 60, 64), M.Metal)
end

-- ===== Praia =====
local function buildBeach(root: Folder, rng: Random)
	local f = folder(root, "Beach")
	part(f, "Sand", Vector3.new(915, 0.3, 85), Vector3.new(-142.5, 0.0, 257.5), C(238, 216, 160), M.Sand)
	part(f, "Boardwalk", Vector3.new(895, 0.5, 8), Vector3.new(-142.5, 0.1, 219), C(150, 105, 65), M.WoodPlanks)

	for i = 1, 14 do
		local x = -560 + i * 58 + rng:NextInteger(-8, 8)
		local z = rng:NextInteger(240, 285)
		-- palmeira
		local trunk = part(f, "PalmTrunk", Vector3.new(1.4, 14, 1.4), CFrame.new(x, 7, z) * CFrame.Angles(0, 0, math.rad(rng:NextInteger(-6, 6))), C(130, 95, 60), M.Wood, { CanCollide = false })
		trunk.CanQuery = false
		for k = 0, 4 do
			part(f, "Frond", Vector3.new(9, 0.3, 2.6), CFrame.new(x, 14.5, z) * CFrame.Angles(0, math.rad(k * 72), 0) * CFrame.new(4, -0.8, 0) * CFrame.Angles(0, 0, math.rad(-18)), C(50, 140, 60), M.Grass, { CanCollide = false })
		end
		-- guarda-sol
		local ux = x + rng:NextInteger(14, 24)
		local uz = rng:NextInteger(245, 290)
		part(f, "UmbrellaPole", Vector3.new(0.3, 8, 0.3), Vector3.new(ux, 4, uz), C(240, 240, 240), M.Metal, { CanCollide = false })
		local top = part(f, "Umbrella", Vector3.new(0.6, 9, 9), CFrame.new(ux, 8.2, uz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromHSV(rng:NextNumber(), 0.7, 1), M.SmoothPlastic, { CanCollide = false })
		top.Shape = Enum.PartType.Cylinder
	end
	-- torres de salva-vidas
	for _, x in { -420, 20 } do
		part(f, "LifeguardTower", Vector3.new(6, 1, 6), Vector3.new(x, 7, 270), C(255, 255, 255), M.Wood)
		part(f, "LifeguardCabin", Vector3.new(6, 5, 6), Vector3.new(x, 10, 270), C(240, 70, 50), M.Wood)
		part(f, "LifeguardLegL", Vector3.new(0.6, 7, 0.6), Vector3.new(x - 2.7, 3.5, 270 - 2.7), C(255, 255, 255), M.Wood)
		part(f, "LifeguardLegR", Vector3.new(0.6, 7, 0.6), Vector3.new(x + 2.7, 3.5, 270 + 2.7), C(255, 255, 255), M.Wood)
	end
end

-- ===== Área de encontro automotivo =====
-- center: o meio do Encontro, na altura do chão (Y = 0 no mapa antigo).
local function buildMeet(root: Folder, center: Vector3)
	local f = folder(root, "CarMeet")
	local cx, cy, cz = center.X, center.Y, center.Z
	part(f, "Lot", Vector3.new(170, 0.3, 170), Vector3.new(cx, cy + 0.05, cz), C(38, 40, 46), M.Asphalt)

	-- vagas
	for _, zrow in { cz - 70, cz + 70 } do
		for i = 0, 16 do
			part(f, "StallLine", Vector3.new(0.4, 0.06, 16), Vector3.new(cx - 80 + i * 10, cy + 0.22, zrow), C(240, 240, 240), M.SmoothPlastic, { CanCollide = false })
		end
	end
	-- palco/vitrine central com anel de neon
	local plat = part(f, "Showcase", Vector3.new(1, 44, 44), CFrame.new(cx, cy + 0.5, cz) * CFrame.Angles(0, 0, math.rad(90)), C(235, 235, 240), M.Marble)
	plat.Shape = Enum.PartType.Cylinder
	local ring = part(f, "NeonRing", Vector3.new(1.2, 47, 47), CFrame.new(cx, cy + 0.3, cz) * CFrame.Angles(0, 0, math.rad(90)), C(0, 220, 255), M.Neon, { CanCollide = false })
	ring.Shape = Enum.PartType.Cylinder

	-- tiras de neon nas bordas
	for i, col in { C(0, 220, 255), C(255, 40, 190), C(0, 220, 255), C(255, 40, 190) } do
		local side = (i - 1) % 2 == 0 and 1 or -1
		if i <= 2 then
			part(f, "NeonEdge", Vector3.new(170, 0.4, 0.6), Vector3.new(cx, cy + 0.5, cz + side * 84.5), col, M.Neon, { CanCollide = false })
		else
			part(f, "NeonEdge", Vector3.new(0.6, 0.4, 170), Vector3.new(cx + side * 84.5, cy + 0.5, cz), col, M.Neon, { CanCollide = false })
		end
	end

	-- placa de entrada
	part(f, "SignPostA", Vector3.new(1.4, 20, 1.4), Vector3.new(cx - 30, cy + 10, cz - 83), C(50, 50, 56), M.Metal)
	part(f, "SignPostB", Vector3.new(1.4, 20, 1.4), Vector3.new(cx + 30, cy + 10, cz - 83), C(50, 50, 56), M.Metal)
	labelSign(f, "ENCONTRO PORTO SOLARIS", Vector3.new(64, 8, 1), CFrame.new(cx, cy + 20, cz - 83), C(15, 15, 22), C(0, 235, 255), Enum.NormalId.Back)
	labelSign(f, "ENCONTRO PORTO SOLARIS", Vector3.new(64, 8, 1), CFrame.new(cx, cy + 20, cz - 84.1) * CFrame.Angles(0, math.pi, 0), C(15, 15, 22), C(0, 235, 255), Enum.NormalId.Back)

	-- postes de luz
	for _, dx in { -75, 75 } do
		for _, dz in { -75, 75 } do
			part(f, "LampPole", Vector3.new(1, 22, 1), Vector3.new(cx + dx, cy + 11, cz + dz), C(60, 60, 64), M.Metal)
			local head = part(f, "LampHead", Vector3.new(4, 0.6, 4), Vector3.new(cx + dx, cy + 22.3, cz + dz), C(255, 245, 210), M.Neon)
			local l = Instance.new("PointLight")
			l.Range = 45
			l.Brightness = 1.5
			l.Color = C(255, 235, 200)
			l.Parent = head
		end
	end

	-- ponto de nascimento
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(cx, cy + 0.5, cz + 40)
	spawn.Material = M.Neon
	spawn.Color = C(0, 220, 255)
	spawn.Transparency = 0.6
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = f
end

local function buildLighting()
	Lighting.ClockTime = 17.3 -- fim de tarde
	Lighting.Brightness = 2.5
	Lighting.GeographicLatitude = 20
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = 0.3
	atm.Offset = 0.25
	atm.Color = C(255, 200, 160)
	atm.Decay = C(255, 140, 100)
	atm.Glare = 0.4
	atm.Haze = 1.5
	atm.Parent = Lighting
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.4
	bloom.Size = 24
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
end

function MapBuilder.build(config: Config?)
	local old = Workspace:FindFirstChild("PortoSolaris")
	if old then
		old:Destroy()
	end
	local rng = Random.new(config and config.seed or 2026)
	local root = Instance.new("Folder")
	root.Name = "PortoSolaris"

	buildGround(root)
	buildRoads(root)
	buildCity(root, rng)
	buildPort(root, rng)
	buildBeach(root, rng)
	buildMeet(root, MapBuilder.MEET_CENTER)
	buildSignals(root)
	buildLighting()
	root.Parent = Workspace
	return root
end

MapBuilder.MEET_CENTER = Vector3.new(-200, 0, 100)

-- Na Clearview City: o estacionamento grande do shopping, ao sul da cidade (chão plano de asfalto no topo
-- Y = 421.831, vazio num quadrado de 220 studs em volta; medido com o mapa em tools/limpar_mapa.py).
MapBuilder.CLEARVIEW_MEET = Vector3.new(500, 421.831, 6240)

-- Só o Encontro, em center, para um mapa importado: não mexe no resto do mundo nem na iluminação (a do mapa).
function MapBuilder.buildEncontro(center: Vector3): Folder
	local old = Workspace:FindFirstChild("PortoSolaris")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "PortoSolaris"
	buildMeet(root, center)
	root.Parent = Workspace
	return root
end

return MapBuilder
