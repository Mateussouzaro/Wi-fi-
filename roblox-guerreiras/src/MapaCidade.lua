-- MapaCidade (ModuleScript under the server Script): the new map "Cidade Estelar", a neon
-- K-pop city district east of the hub: central plaza with a fountain and a star statue, a huge
-- curved LED screen, the Star Mall (shop), the Music Studio, the Central Station with a train,
-- the warriors' Dressing Room, streets with crosswalks, cars, a bus, cherry trees, lamps,
-- direction signs and fans. Returns the spots the server hooks up (prompts, portals, spawn).

local M = {}

function M.build(ctx)
	local V, rgb, part, box, deco, textOn, light, ring = ctx.V, ctx.rgb, ctx.part, ctx.box, ctx.deco, ctx.textOn, ctx.light, ctx.ring
	local NEON, SP, METAL, GLASS = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Glass
	local C = ctx.centro -- the plaza centre
	local folder = Instance.new("Folder")
	folder.Name = "CidadeEstelar"
	folder.Parent = ctx.map
	local function P(t) t.Parent = t.Parent or folder return part(t) end
	local function B(size, cf, col, mat, extra)
		local t = { Size = size, CFrame = cf, Color = col, Material = mat or Enum.Material.Concrete, Parent = folder }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	local DEC = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	local function D(size, cf, col, mat) return B(size, cf, col, mat or NEON, DEC) end
	local function at(x, y, z) return CFrame.new(C.X + x, y, C.Z + z) end
	local out = { prompts = {}, portais = {} }

	-- ground, sidewalks and the edge of the district (invisible walls so nobody falls)
	local HALF = 220
	B(V(HALF * 2, 2, HALF * 2), at(0, -1, 0), rgb(72, 66, 90), Enum.Material.Pavement)
	for _, s in ipairs({ -1, 1 }) do
		B(V(HALF * 2, 60, 2), at(0, 30, s * HALF), rgb(0, 0, 0), SP, { Transparency = 1 })
		B(V(2, 60, HALF * 2), at(s * HALF, 30, 0), rgb(0, 0, 0), SP, { Transparency = 1 })
	end
	-- two avenues crossing at the plaza: asphalt, lane lines, crosswalks
	local ASF = rgb(36, 34, 42)
	B(V(HALF * 2, 0.2, 30), at(0, 0.1, 0), ASF, Enum.Material.Asphalt)
	B(V(30, 0.2, HALF * 2), at(0, 0.1, 0), ASF, Enum.Material.Asphalt)
	for k = -HALF + 10, HALF - 10, 16 do
		if math.abs(k) > 50 then
			D(V(7, 0.05, 0.5), at(k, 0.22, 0), rgb(255, 240, 200), SP)
			D(V(0.5, 0.05, 7), at(0, 0.22, k), rgb(255, 240, 200), SP)
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		for k = -12, 12, 3 do
			D(V(1.6, 0.05, 6), at(k, 0.23, s * 56), rgb(240, 240, 245), SP)
			D(V(6, 0.05, 1.6), at(s * 56, 0.23, k), rgb(240, 240, 245), SP)
		end
		-- neon kerbs
		D(V(HALF * 2, 0.3, 0.4), at(0, 0.3, s * 15.2), rgb(200, 100, 255))
		D(V(0.4, 0.3, HALF * 2), at(s * 15.2, 0.3, 0), rgb(200, 100, 255))
	end

	-- the central plaza: a round marble square, the fountain and the star statue
	P({ Shape = Enum.PartType.Cylinder, Size = V(0.6, 86, 86), CFrame = at(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(210, 200, 225), Material = Enum.Material.Marble })
	ring(at(0, 0.65, 0), 84, 0.8, rgb(255, 120, 220))
	ring(at(0, 0.65, 0), 60, 0.5, rgb(140, 120, 255))
	P({ Shape = Enum.PartType.Cylinder, Size = V(2.4, 34, 34), CFrame = at(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(70, 60, 90), Material = Enum.Material.Marble })
	local water = P({ Shape = Enum.PartType.Cylinder, Size = V(0.4, 31, 31), CFrame = at(0, 2.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(90, 200, 255), Material = GLASS, Transparency = 0.25, CanCollide = false })
	light(water, rgb(120, 200, 255), 30, 2)
	P({ Shape = Enum.PartType.Cylinder, Size = V(8, 5, 5), CFrame = at(0, 6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(70, 60, 90), Material = Enum.Material.Marble })
	-- the star on top: two crossed five-pointed neon stars (each point = two wedges)
	local function starShape(cf, R, col)
		local L, w = R * 0.62, R * 0.26
		for k = 0, 4 do
			local spike = cf * CFrame.Angles(k * math.pi * 2 / 5, 0, 0) * CFrame.new(0, R - L, 0)
			for _, side in ipairs({ -1, 1 }) do
				local wcf = spike * CFrame.new(0, L / 2, side * w / 2)
				if side == 1 then wcf = wcf * CFrame.Angles(0, math.pi, 0) end
				P({ Wedge = true, Size = V(1.2, L, w), CFrame = wcf, Color = col, Material = NEON, CanCollide = false, Name = "EstrelaPraca" })
			end
		end
		P({ Shape = Enum.PartType.Cylinder, Size = V(1.3, (R - L) * 2.3, (R - L) * 2.3), CFrame = cf, Color = col, Material = NEON, CanCollide = false, Name = "EstrelaPraca" })
	end
	starShape(at(0, 15, 0), 6, rgb(255, 200, 240))
	starShape(at(0, 15, 0) * CFrame.Angles(0, math.rad(90), 0), 6, rgb(190, 140, 255))
	local core = P({ Shape = Enum.PartType.Ball, Size = V(3, 3, 3), CFrame = at(0, 14.5, 0), Color = rgb(255, 255, 255), Material = NEON, CanCollide = false })
	light(core, rgb(255, 160, 240), 50, 3)
	-- fountain jets: water particles
	local jets = P({ Size = V(26, 1, 26), CFrame = at(0, 3, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Name = "Emissor" })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = ctx.tex.brilho
	pe.Color = ColorSequence.new(rgb(150, 220, 255), rgb(255, 160, 240))
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.1) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new(14, 20)
	pe.Acceleration = V(0, -24, 0)
	pe.Lifetime = NumberRange.new(1.2, 1.6)
	pe.SpreadAngle = Vector2.new(8, 8)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Rate = 70
	pe.Parent = jets
	-- benches and cherry trees around the plaza
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + math.pi / 8
		local cf = at(math.cos(a) * 33, 0, math.sin(a) * 33) * CFrame.Angles(0, -a + math.pi / 2, 0)
		B(V(7, 0.5, 2), cf * CFrame.new(0, 1.8, 0), rgb(240, 240, 250), SP)
		B(V(7, 2, 0.4), cf * CFrame.new(0, 2.8, 0.8), rgb(240, 240, 250), SP)
		for _, sx in ipairs({ -3, 3 }) do B(V(0.4, 1.6, 1.8), cf * CFrame.new(sx, 0.8, 0), rgb(60, 60, 70), METAL) end
		local ta = a + math.pi / 8
		ctx.tree(C.X + math.cos(ta) * 39, C.Z + math.sin(ta) * 39, 0.9)
	end

	-- buildings: window grids, neon trims, rooftop signs
	local function windows(cf, w, h, d, face, col)
		for y = 6, h - 4, 6 do
			for x = -w / 2 + 3, w / 2 - 3, 5 do
				if (x * 7 + y * 3) % 4 ~= 0 then
					D(V(2.6, 3.4, 0.2), cf * CFrame.new(x, y - h / 2, face * (d / 2 + 0.1)), Color3.fromHSV(0.62 + ((x + y) % 5) * 0.04, 0.45, (x + y) % 3 == 0 and 1 or 0.6))
				end
			end
		end
		local _ = col
	end
	local function sign(cf, w, h, text, col, face)
		local p = B(V(w, h, 0.6), cf, rgb(14, 8, 26), SP, { CanCollide = false })
		textOn(p, face or Enum.NormalId.Front, text, col, 12)
		D(V(w + 0.6, 0.4, 0.8), cf * CFrame.new(0, h / 2 + 0.2, 0), col)
		D(V(w + 0.6, 0.4, 0.8), cf * CFrame.new(0, -h / 2 - 0.2, 0), col)
		return p
	end
	local function tower(x, z, w, d, h, col, trim, facing)
		local cf = at(x, h / 2, z)
		B(V(w, h, d), cf, col, GLASS, { Reflectance = 0.15 })
		windows(cf, w, h, d, facing, trim)
		windows(cf * CFrame.Angles(0, math.rad(90), 0), d, h, w, facing, trim)
		D(V(w + 0.4, 1, d + 0.4), cf * CFrame.new(0, h / 2 - 0.5, 0), trim)
		D(V(0.6, h, 0.6), cf * CFrame.new(w / 2, 0, -d / 2), trim)
		D(V(0.6, h, 0.6), cf * CFrame.new(-w / 2, 0, -d / 2), trim)
		return cf
	end
	-- skyline towers in the four blocks (behind the named buildings)
	local seed = 0
	for _, qx in ipairs({ -1, 1 }) do
		for _, qz in ipairs({ -1, 1 }) do
			for k = 0, 2 do
				seed = seed + 1
				local x = qx * (150 + (k % 2) * 30)
				local z = qz * (60 + k * 50)
				local h = 70 + (seed * 37 % 80)
				local tcol = Color3.fromHSV(0.75 + (seed % 5) * 0.05, 0.7, 1)
				local cf = tower(x, z, 26, 26, h, Color3.fromHSV(0.7 + (seed % 4) * 0.03, 0.35, 0.22), tcol, -qx)
				if seed % 2 == 1 then
					local words = { "K-POP", "ESTRELA", "아이돌", "LUZ", "SHINE", "LIVE", "STAR", "NEON" }
					local sc = cf * CFrame.new(0, h / 2 + 5, 0) * CFrame.Angles(0, qx > 0 and math.rad(90) or math.rad(-90), 0)
					sign(sc, 22, 6, words[seed % #words + 1], tcol)
				end
			end
		end
	end

	-- the giant curved LED screen (north side of the avenue)
	do
		local R = 48
		local base = at(0, 0, -112)
		B(V(70, 30, 30), base * CFrame.new(0, 15, -8), rgb(30, 26, 44), GLASS)
		for k = -6, 6 do
			local a = k * 0.09
			local seg = base * CFrame.new(0, 0, R) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R)
			local p = B(V(R * 0.09 + 0.2, 26, 1), seg * CFrame.new(0, 45, 0), rgb(255, 255, 255), SP, { CanCollide = false, Name = "Telao" })
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Back
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 10
			g.LightInfluence = 0
			g.Brightness = 2
			g.Parent = p
			local f = Instance.new("Frame")
			f.Size = UDim2.new(1, 0, 1, 0)
			f.BorderSizePixel = 0
			f.BackgroundColor3 = Color3.fromHSV(0.78 + k * 0.012, 0.75, 0.9)
			f.Parent = g
			local gr = Instance.new("UIGradient")
			gr.Color = ColorSequence.new(rgb(255, 255, 255), rgb(120, 60, 220))
			gr.Rotation = 90
			gr.Parent = f
		end
		-- the text of the screen on a flat panel in front of the middle segments
		local txt = B(V(52, 20, 0.4), base * CFrame.new(0, 45, 1.2), rgb(0, 0, 0), SP, { Transparency = 1, CanCollide = false })
		textOn(txt, Enum.NormalId.Back, '<font color="#ffffff">⭐ GUERREIRAS ESTELARES ⭐</font>\n<font color="#ffd84f">TEMPORADA 1: LUA VERMELHA</font>', rgb(255, 255, 255), 8)
		D(V(R * 1.2, 1, 1.4), base * CFrame.new(0, 58.5, 0), rgb(255, 90, 220))
		D(V(R * 1.2, 1, 1.4), base * CFrame.new(0, 31.5, 0), rgb(255, 90, 220))
	end

	-- named buildings with a door prompt each
	local function namedBuilding(x, z, w, d, h, col, trim, name, prompt, face)
		-- face: rotation of the front (the front is the local -Z side, where the door is)
		local cf = at(x, h / 2, z)
		B(V(w, h, d), cf, col, GLASS, { Reflectance = 0.15 })
		local fr = cf * CFrame.Angles(0, face, 0)
		windows(fr * CFrame.new(0, 6, 0), w, h - 12, d, -1, trim)
		-- glass shop front and a canopy
		B(V(w - 6, 9, 0.6), fr * CFrame.new(0, -h / 2 + 4.5, -d / 2 - 0.3), rgb(200, 220, 255), GLASS, { Transparency = 0.5 })
		D(V(w - 4, 0.6, 5), fr * CFrame.new(0, -h / 2 + 9.6, -d / 2 - 2.4), trim)
		local s = sign(fr * CFrame.new(0, -h / 2 + 13.5, -d / 2 - 0.8), w * 0.8, 5, name, trim)
		local _ = s
		local door = B(V(8, 8, 1), fr * CFrame.new(0, -h / 2 + 4, -d / 2 - 1), trim, NEON, { Transparency = 0.6, CanCollide = false, Name = "Porta" })
		light(door, trim, 18, 2)
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Cidade"
		pp.ActionText = prompt
		pp.ObjectText = name
		pp.HoldDuration = 0.3
		pp.MaxActivationDistance = 14
		pp.RequiresLineOfSight = false
		pp.Parent = door
		return door, pp
	end
	local _, pLoja = namedBuilding(-60, -75, 48, 34, 34, rgb(40, 28, 60), rgb(255, 100, 210), "🛍️ SHOPPING ESTELAR", "Abrir a Loja", math.pi)
	out.prompts.loja = pLoja
	local _, pEst = namedBuilding(60, -75, 40, 34, 30, rgb(30, 30, 60), rgb(90, 200, 255), "🎵 ESTÚDIO DE MÚSICA", "Ensaiar (+XP)", math.pi)
	out.prompts.estudio = pEst
	local _, pCam = namedBuilding(-60, 75, 40, 34, 26, rgb(50, 24, 50), rgb(255, 150, 220), "💄 CAMARIM DAS GUERREIRAS", "Escolher guerreira", 0)
	out.prompts.camarim = pCam
	-- the central station with a platform and a train
	do
		local cf = at(80, 0, 80)
		B(V(60, 18, 30), cf * CFrame.new(0, 9, 8), rgb(36, 32, 52), Enum.Material.Concrete)
		B(V(64, 2, 34), cf * CFrame.new(0, 19, 8), rgb(80, 70, 110), METAL)
		D(V(64.4, 0.6, 34.4), cf * CFrame.new(0, 20.2, 8), rgb(120, 200, 255))
		sign(cf * CFrame.new(0, 14, -7.4), 40, 5, "🚉 ESTAÇÃO CENTRAL", rgb(120, 200, 255), Enum.NormalId.Front)
		B(V(70, 1.2, 10), cf * CFrame.new(0, 0.6, 30), rgb(120, 116, 132), Enum.Material.Concrete)
		for k = -2, 2 do
			local car = cf * CFrame.new(k * 14, 4, 40)
			B(V(13, 7, 7), car, rgb(240, 240, 250), SP)
			D(V(13.2, 1.2, 7.2), car * CFrame.new(0, 0.5, 0), rgb(200, 100, 255))
			for w = -1, 1 do B(V(3, 2.4, 0.2), car * CFrame.new(w * 4, 1.2, -3.6), rgb(30, 40, 60), GLASS, { Transparency = 0.2 }) end
		end
		local door = B(V(10, 9, 1), cf * CFrame.new(0, 4.5, -7.2), rgb(120, 200, 255), NEON, { Transparency = 0.6, CanCollide = false, Name = "Porta" })
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Cidade"
		pp.ActionText = "Viajar para a Arena"
		pp.ObjectText = "Estação Central"
		pp.HoldDuration = 0.3
		pp.MaxActivationDistance = 14
		pp.RequiresLineOfSight = false
		pp.Parent = door
		out.prompts.estacao = pp
	end

	-- direction sign post at the plaza corner
	do
		local cf = at(24, 0, 24) * CFrame.Angles(0, math.rad(-135), 0)
		B(V(0.8, 16, 0.8), cf * CFrame.new(0, 8, 0), rgb(40, 40, 50), METAL)
		local lines = { "Centro da Cidade ➜", "Shopping Estelar ➜", "Estúdio de Música ➜", "Estação Central ➜" }
		for i, t in ipairs(lines) do
			local p = B(V(12, 2.2, 0.4), cf * CFrame.new(5.5, 15 - i * 2.6, 0), rgb(20, 14, 34), SP)
			textOn(p, Enum.NormalId.Front, t, rgb(255, 255, 255), 16)
			textOn(p, Enum.NormalId.Back, t, rgb(255, 255, 255), 16)
		end
	end

	-- street lamps along the avenues, parked cars and a bus
	for k = -200, 200, 40 do
		if math.abs(k) > 50 then
			for _, s in ipairs({ -1, 1 }) do
				for _, axis in ipairs({ "x", "z" }) do
					local x, z = k, s * 19
					if axis == "z" then x, z = s * 19, k end
					B(V(0.6, 12, 0.6), at(x, 6, z), rgb(30, 30, 40), METAL)
					local bulb = P({ Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Position = V(C.X + x, 12.5, C.Z + z), Color = rgb(255, 210, 250), Material = NEON, CanCollide = false })
					light(bulb, rgb(255, 170, 240), 26, 2)
				end
			end
		end
	end
	local CAR_COLORS = { rgb(20, 20, 26), rgb(240, 240, 245), rgb(150, 60, 220), rgb(220, 40, 120), rgb(60, 120, 230) }
	local function car(cf, col)
		B(V(5, 1.6, 10), cf * CFrame.new(0, 1.3, 0), col, SP)
		B(V(4.4, 1.4, 5), cf * CFrame.new(0, 2.8, 0.5), rgb(30, 40, 60), GLASS, { Transparency = 0.15 })
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				P({ Shape = Enum.PartType.Cylinder, Size = V(0.8, 2, 2), CFrame = cf * CFrame.new(sx * 2.4, 1, sz * 3.4), Color = rgb(20, 20, 20), Material = SP })
			end
			D(V(1.2, 0.4, 0.2), cf * CFrame.new(sx * 1.6, 1.5, -5.05), rgb(255, 250, 220))
			D(V(1.2, 0.4, 0.2), cf * CFrame.new(sx * 1.6, 1.5, 5.05), rgb(255, 40, 70))
		end
	end
	local n = 0
	for _, z in ipairs({ -170, -130, 120, 160, 195 }) do
		n = n + 1
		car(at(-10, 0, z), CAR_COLORS[n % #CAR_COLORS + 1])
		car(at(10, 0, z + 18) * CFrame.Angles(0, math.pi, 0), CAR_COLORS[(n + 2) % #CAR_COLORS + 1])
	end
	for _, x in ipairs({ -190, -120, 110, 170 }) do
		n = n + 1
		car(at(x, 0, -10) * CFrame.Angles(0, math.rad(90), 0), CAR_COLORS[n % #CAR_COLORS + 1])
	end
	do -- the bus with the game's name
		local cf = at(120, 0, 9) * CFrame.Angles(0, math.rad(-90), 0)
		B(V(8, 8, 26), cf * CFrame.new(0, 5, 0), rgb(120, 70, 220), SP)
		D(V(8.2, 0.6, 26.2), cf * CFrame.new(0, 2.2, 0), rgb(255, 255, 255))
		for k = -4, 4 do B(V(0.2, 2.6, 2.4), cf * CFrame.new(4.05, 6.2, k * 2.8), rgb(30, 40, 60), GLASS, { Transparency = 0.2 }) end
		local p = B(V(0.2, 2.4, 16), cf * CFrame.new(4.15, 3.4, 0), rgb(120, 70, 220), SP, { CanCollide = false })
		textOn(p, Enum.NormalId.Right, "⭐ GUERREIRAS ESTELARES", rgb(255, 255, 255), 14)
		for _, sz in ipairs({ -9, 9 }) do
			for _, sx in ipairs({ -1, 1 }) do
				P({ Shape = Enum.PartType.Cylinder, Size = V(1, 3, 3), CFrame = cf * CFrame.new(sx * 3.6, 1.5, sz), Color = rgb(20, 20, 20), Material = SP })
			end
		end
	end

	-- fans with lightsticks in front of the big screen
	local fans = Instance.new("Folder")
	fans.Name = "Plateia"
	fans.Parent = folder
	local skins = { rgb(255, 224, 196), rgb(234, 192, 150), rgb(170, 120, 90), rgb(110, 75, 55) }
	local shirts = { rgb(30, 30, 40), rgb(240, 240, 245), rgb(120, 60, 200), rgb(255, 120, 190), rgb(60, 120, 230) }
	local k = 0
	for row = 0, 2 do
		for x = -30, 30, 4 do
			k = k + 1
			local base = at(x + (row % 2) * 2, 0, -50 - row * 4)
			local function fp(size, off, c, mat)
				return P({ Size = size, CFrame = base * off, Color = c, Material = mat or SP, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = fans })
			end
			local sk = skins[k % #skins + 1]
			fp(V(1.6, 2, 1), CFrame.new(0, 1, 0), rgb(30, 30, 50))
			fp(V(2, 2, 1), CFrame.new(0, 3, 0), shirts[k % #shirts + 1])
			fp(V(1.2, 1.2, 1.2), CFrame.new(0, 4.6, 0), sk)
			fp(V(0.5, 1.8, 0.5), CFrame.new(1.25, 4.4, 0) * CFrame.Angles(0, 0, 0.2), sk)
			local st = fp(V(0.35, 1.4, 0.35), CFrame.new(1.45, 5.9, 0) * CFrame.Angles(0, 0, 0.2), Color3.fromHSV((k * 0.13) % 1, 0.7, 1), NEON)
			st.Name = "Lightstick"
		end
	end

	-- floating petals over the whole district
	local em = P({ Size = V(HALF * 2, 1, HALF * 2), CFrame = at(0, 60, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Name = "Emissor" })
	local pet = Instance.new("ParticleEmitter")
	pet.Texture = ctx.tex.brilho
	pet.Color = ColorSequence.new(rgb(255, 170, 230), rgb(220, 140, 255))
	pet.LightEmission = 0.5
	pet.Size = NumberSequence.new(0.4)
	pet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pet.Speed = NumberRange.new(2, 4)
	pet.Lifetime = NumberRange.new(14, 18)
	pet.Rate = 40
	pet.Acceleration = V(1.5, -3, 0.5)
	pet.EmissionDirection = Enum.NormalId.Bottom
	pet.Parent = em

	-- portals back to the hub and to the arena (west end of the avenue)
	local function portal(cf, text, col, dest)
		local f = cf * CFrame.new(0, 9, 0)
		for _, sx in ipairs({ -1, 1 }) do B(V(2, 18, 2), f * CFrame.new(sx * 7, 0, 0), rgb(30, 26, 40), METAL) end
		B(V(16, 2, 2), f * CFrame.new(0, 10, 0), rgb(30, 26, 40), METAL)
		local disc = P({ Shape = Enum.PartType.Cylinder, Size = V(0.6, 13, 13), CFrame = f * CFrame.Angles(0, math.rad(90), 0), Color = col, Material = NEON, Transparency = 0.35, CanCollide = false, Name = "Portal" })
		light(disc, col, 24, 3)
		local s = B(V(14, 3, 0.4), f * CFrame.new(0, 13, 0), rgb(14, 8, 26), SP, { CanCollide = false })
		textOn(s, Enum.NormalId.Front, text, col, 14)
		textOn(s, Enum.NormalId.Back, text, col, 14)
		table.insert(out.portais, { part = disc, destino = dest })
	end
	portal(at(-200, 0, -40) * CFrame.Angles(0, math.rad(90), 0), "🏠 SAGUÃO", rgb(255, 120, 220), "saguao")
	portal(at(-200, 0, 40) * CFrame.Angles(0, math.rad(90), 0), "⚔️ ARENA", rgb(255, 70, 90), "arena")

	out.spawn = at(-170, 4, 0)
	return out
end

return M
