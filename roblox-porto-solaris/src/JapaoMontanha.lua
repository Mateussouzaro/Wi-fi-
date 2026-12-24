-- MapaJapaoMontanha (ModuleScript under the server script): the Japan island, part 2.
-- KYOTO: stone-paved streets with machiya houses (lattice fronts, noren, lanterns, tiled
-- roofs), a tunnel of a hundred torii gates up to a shrine, a bamboo grove, a Zen temple with
-- a raked gravel garden and koi pond, the Shirakawa canal with cherry trees, a five-storey pagoda.
-- TOUGE: a mountain road with six hairpins climbing to a summit car park with a view of Fuji
-- (the road is cut into the terrain and built on embankments, guardrails on the valley side).
-- FUJI: a snow-capped Mount Fuji on the horizon (always loaded), the red pagoda on a hill of
-- cherry trees with its long stairway, a lake, a village with rice paddies, country roads.
-- TÚNEL: links the Kowloon street z = 1300 with Kyoto through the hills.

return function(ctx)
	local part, sign, light, nightLights, V, rgb, T = ctx.part, ctx.sign, ctx.light, ctx.nightLights, ctx.V, ctx.rgb, ctx.T
	local road, arvore = ctx.road, ctx.arvore
	local SP, NEON, C, METAL, WOOD = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Wood
	local DECAL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	local WHITE, YEL, STEEL, ASPH = rgb(238, 238, 232), rgb(245, 205, 60), rgb(70, 72, 78), rgb(50, 52, 56)
	local out = {}

	local function span(x1, y1, z1, x2, y2, z2, col, mat, extra)
		local t = { Size = V(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)), Position = V((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), Color = col, Material = mat or C }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	local function beam(a, b, sx, sy, col, mat, extra, yoff)
		local t = { Size = V(sx, sy, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, yoff or 0, 0), Color = col, Material = mat or C }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	local function column(x, z, y1, y2, d, col, mat, extra)
		local t = { Shape = Enum.PartType.Cylinder, Size = V(y2 - y1, d, d), CFrame = CFrame.new(x, (y1 + y2) / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or C }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	local function board(x, y, z, w, h, ry, text, col, bg)
		local p = part({ Size = V(w, h, 0.4), CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, 0), Color = bg or rgb(14, 14, 18), Material = SP, CastShadow = false })
		sign(p, text, col)
		return p
	end
	-- a triangle from two wedges (used for Mount Fuji)
	local function triangle(a, b, c, col, mat, parent, th)
		th = th or 2
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab).Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit
		local height = math.abs(ab:Dot(up))
		part({ Wedge = true, Size = V(th, height, math.abs(ab:Dot(back))), CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back), Color = col, Material = mat, Parent = parent, CastShadow = false })
		part({ Wedge = true, Size = V(th, height, math.abs(ac:Dot(back))), CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back), Color = col, Material = mat, Parent = parent, CastShadow = false })
	end
	local function lantern(p, col)
		local l = part({ Shape = Enum.PartType.Ball, Size = V(1.5, 1.5, 1.5), Position = p, Color = col or rgb(220, 40, 30), Material = SP, CanCollide = false, CastShadow = false })
		table.insert(nightLights, { glow = l })
		return l
	end

	-- ------------------------------------------------------------ land north of the island (Fuji's foot)
	ctx.fill(1150, -5.2, 2500, 1900, 8, 440, Enum.Material.Grass) -- x 200..2100, z 2280..2720

	-- ------------------------------------------------------------ KYOTO streets (stone) and the tunnel road
	local STONE = rgb(150, 144, 134)
	local function stoneStreet(x1, z1, x2, z2, w)
		local alongX = math.abs(x2 - x1) > math.abs(z2 - z1)
		if alongX then
			span(math.min(x1, x2), 0, z1 - w / 2, math.max(x1, x2), 0.22, z1 + w / 2, STONE, Enum.Material.Cobblestone)
		else
			span(x1 - w / 2, 0, math.min(z1, z2), x1 + w / 2, 0.22, math.max(z1, z2), STONE, Enum.Material.Cobblestone)
		end
	end
	stoneStreet(140, 1300, 640, 1300, 24) -- Rua Shijo (Kowloon tunnel <-> Tóquio)
	stoneStreet(140, 1460, 640, 1460, 16) -- Rua Gion
	stoneStreet(400, 1052, 400, 1640, 20) -- Rua Karasuma (up to the touge)
	stoneStreet(270, 1312, 270, 1448, 10) -- Hanamikoji (narrow lane)
	-- ground of the old town blocks
	span(140, 0, 1052, 640, 0.12, 1560, rgb(176, 168, 152), Enum.Material.Pavement, { CastShadow = false })

	-- machiya: cf is the middle of the street front on the ground, its LookVector points to the street
	local KOTOBA = { "茶", "宿", "菓子", "酒", "蕎麦", "扇子", "着物", "団子" }
	local function machiya(cf, w, d)
		local h = 11 + math.random() * 3
		local function lp(sx, sy, sz, x, y, z, col, mat, extra)
			local t = { Size = V(sx, sy, sz), CFrame = cf * CFrame.new(x, y, z), Color = col, Material = mat or WOOD }
			if extra then for k, v in pairs(extra) do t[k] = v end end
			return part(t)
		end
		local function lbeam(a, b, sx, sy, col, mat)
			return part({ Size = V(sx, sy, (b - a).Magnitude), CFrame = cf * CFrame.lookAt((a + b) / 2, b), Color = col, Material = mat })
		end
		local wood = ({ rgb(72, 46, 30), rgb(88, 58, 36), rgb(60, 40, 28) })[math.random(1, 3)]
		lp(w, h, d, 0, h / 2, d / 2, wood)
		lp(w - 0.4, 3.4, 0.3, 0, 9.8, -0.05, rgb(232, 224, 206), SP) -- plaster band of the upper floor
		local win = lp(w * 0.55, 1.8, 0.2, 0, 10, -0.25, rgb(255, 226, 170), SP, DECAL) -- shoji window, lit at night
		table.insert(nightLights, { glow = win })
		for k = -w / 2 + 1, w / 2 - 1, 1.7 do lp(0.25, 6.4, 0.25, k, 3.4, -0.2, rgb(40, 26, 18)) end -- lattice
		lbeam(V(0, 7.4, -2.4), V(0, 8.3, 0.4), w + 1, 0.4, rgb(46, 48, 54), Enum.Material.Slate) -- eave
		local noren = lp(3.2, 2.4, 0.12, -w / 4, 5.4, -0.45, ({ rgb(30, 50, 110), rgb(150, 30, 30), rgb(40, 40, 44) })[math.random(1, 3)], Enum.Material.Fabric, DECAL)
		if math.random() < 0.5 then sign(noren, KOTOBA[math.random(1, #KOTOBA)], rgb(245, 240, 225)) end
		local hd = d / 2
		local ridge = V(0, h + hd * 0.47, hd)
		lbeam(V(0, h - 0.7, -1.5), ridge, w + 1.4, 0.5, rgb(46, 48, 54), Enum.Material.Slate)
		lbeam(V(0, h - 0.7, d + 1.5), ridge, w + 1.4, 0.5, rgb(46, 48, 54), Enum.Material.Slate)
		lp(w + 1.6, 0.6, 0.8, 0, ridge.Y + 0.2, ridge.Z, rgb(36, 38, 44), Enum.Material.Slate)
		lantern((cf * CFrame.new(w / 2 - 1.4, 6.6, -1.1)).Position)
	end
	-- rows of houses along the streets (gaps at the crossings)
	local function rowAlongX(z, x1, x2, facing, skip)
		for x = x1 + 7, x2 - 7, 14.5 do
			local ok = true
			for _, s in ipairs(skip or {}) do if math.abs(x - s) < 22 then ok = false end end
			if ok then
				local front = V(x, 0, z)
				machiya(CFrame.lookAt(front, front + V(0, 0, facing)), 13.5, 16)
			end
		end
	end
	local function rowAlongZ(x, z1, z2, facing, skip)
		for z = z1 + 7, z2 - 7, 14.5 do
			local ok = true
			for _, s in ipairs(skip or {}) do if math.abs(z - s) < 18 then ok = false end end
			if ok then
				local front = V(x, 0, z)
				machiya(CFrame.lookAt(front, front + V(facing, 0, 0)), 13.5, 16)
			end
		end
	end
	-- (facing: towards the street; the house extends behind its front)
	-- (fronts 2.6 studs behind the street edge: the eaves and lanterns stay over the pavement)
	rowAlongX(1285.4, 150, 388, 1, { 270 })
	rowAlongX(1314.6, 150, 388, -1, { 270 })
	rowAlongX(1285.4, 412, 630, 1, {})
	rowAlongX(1314.6, 412, 630, -1, {})
	rowAlongX(1449.4, 150, 388, 1, { 270 })
	rowAlongX(1470.6, 412, 630, -1, {})
	rowAlongZ(387.4, 1333, 1430, 1, {})
	rowAlongZ(412.6, 1333, 1430, -1, {})
	rowAlongZ(262.4, 1333, 1430, 1, {})
	rowAlongZ(277.6, 1333, 1430, -1, {})

	-- torii tunnel (a hundred gates) up to the shrine
	do
		local px = 200
		local OR = rgb(232, 84, 32)
		span(px - 3.5, 0, 1062, px + 3.5, 0.3, 1186, rgb(196, 190, 176), Enum.Material.Pebble)
		for z = 1066, 1180, 3.2 do
			for _, s in ipairs({ -1, 1 }) do column(px + s * 2.8, z, 0.3, 8.4, 0.7, OR, SP) end
			span(px - 3.8, 8.4, z - 0.4, px + 3.8, 9, z + 0.4, rgb(30, 30, 30), SP)
			span(px - 3.2, 7.4, z - 0.3, px + 3.2, 7.8, z + 0.3, OR, SP)
		end
		-- the big torii at the entrance and the shrine hall
		for _, s in ipairs({ -1, 1 }) do column(px + s * 6, 1058, 0, 17, 1.6, OR, SP) end
		span(px - 9, 17, 1057, px + 9, 18.4, 1059, rgb(30, 30, 30), SP)
		span(px - 7.5, 14.6, 1057.3, px + 7.5, 15.6, 1058.7, OR, SP)
		local plaque = board(px, 16.1, 1056.8, 3, 1.6, 0, "稲荷", rgb(255, 230, 150))
		local _ = plaque
		span(px - 16, 0, 1192, px + 16, 1.4, 1226, rgb(190, 184, 170), Enum.Material.Granite)
		span(px - 13, 1.4, 1196, px + 13, 12, 1222, OR, WOOD)
		for _, s in ipairs({ -1, 1 }) do beam(V(px, 17.5, 1209), V(px + s * 18, 11, 1209), 1, 30, rgb(40, 44, 50), Enum.Material.Slate) end
		for _, s in ipairs({ -1, 1 }) do
			span(px + s * 7 - 1, 0, 1186, px + s * 7 + 1, 3, 1188, rgb(176, 172, 164), Enum.Material.Granite) -- fox statue bases
			span(px + s * 7 - 0.7, 3, 1186.3, px + s * 7 + 0.7, 5.4, 1187.7, rgb(236, 234, 226), Enum.Material.Marble)
			lantern(V(px + s * 4.5, 6, 1063), rgb(255, 240, 200))
		end
	end
	-- bamboo grove with a path
	do
		local x1, x2, z1, z2 = 556, 628, 1064, 1264
		span(588, 0, z1, 596, 0.3, z2, rgb(170, 158, 130), Enum.Material.Pebble)
		for _ = 1, 150 do
			local x, z = x1 + math.random() * (x2 - x1), z1 + math.random() * (z2 - z1)
			if math.abs(x - 592) > 6 then
				local h = 26 + math.random() * 14
				column(x, z, 0, h, 0.7 + math.random() * 0.4, Color3.fromHSV(0.27 + math.random() * 0.05, 0.55, 0.45 + math.random() * 0.2), SP, { CastShadow = false })
				if math.random() < 0.3 then
					part({ Shape = Enum.PartType.Ball, Size = V(5, 5, 5), Position = V(x, h, z), Color = rgb(96, 150, 60), Material = Enum.Material.Grass, CanCollide = false, CastShadow = false })
				end
			end
		end
	end
	-- Zen temple: hall, raked gravel garden with rocks, koi pond, maples
	do
		local tx, tz = 470, 1150
		span(tx - 34, 0, tz + 20, tx + 34, 2, tz + 60, rgb(190, 184, 170), Enum.Material.Granite)
		span(tx - 30, 2, tz + 24, tx + 30, 14, tz + 56, rgb(96, 64, 40), WOOD)
		for _, s in ipairs({ -1, 1 }) do beam(V(tx, 24, tz + 40), V(tx, 12.5, tz + 40 + s * 22), 68, 0.8, rgb(40, 44, 50), Enum.Material.Slate) end
		span(tx - 36, 0.12, tz - 30, tx + 10, 0.5, tz + 16, rgb(236, 232, 222), Enum.Material.Sand)
		for z = tz - 28, tz + 14, 1.6 do span(tx - 35, 0.5, z - 0.08, tx + 9, 0.56, z + 0.08, rgb(205, 200, 188), SP, DECAL) end
		for _, r in ipairs({ { tx - 26, tz - 18, 4 }, { tx - 8, tz - 6, 3 }, { tx - 20, tz + 6, 2.5 } }) do
			part({ Shape = Enum.PartType.Ball, Size = V(r[3] * 2, r[3] * 2, r[3] * 2), Position = V(r[1], 0.6, r[2]), Color = rgb(110, 108, 102), Material = Enum.Material.Rock })
		end
		span(tx + 16, -0.5, tz - 26, tx + 40, 0.15, tz + 6, rgb(60, 110, 120), Enum.Material.Glass, { Transparency = 0.25, CanCollide = false })
		for i = 1, 6 do
			span(tx + 18 + i * 3, 0.0, tz - 20 + i * 4, tx + 20 + i * 3, 0.3, tz - 19 + i * 4, i % 2 == 0 and rgb(255, 120, 30) or rgb(250, 250, 250), SP, DECAL) -- koi
		end
		for _, p in ipairs({ { tx + 44, tz - 30 }, { tx + 46, tz + 10 }, { tx - 40, tz - 36 } }) do arvore(p[1], p[2], "sakura", 0.9) end
	end
	-- Shirakawa canal with cherry trees and little stone bridges
	do
		local cz = 1385
		span(152, -1.2, cz - 4, 244, 0.1, cz + 4, rgb(60, 120, 130), Enum.Material.Glass, { Transparency = 0.2, CanCollide = false })
		for _, s in ipairs({ -1, 1 }) do span(152, -1.2, cz + s * 4.6 - 0.6, 244, 0.6, cz + s * 4.6 + 0.6, rgb(130, 126, 118), Enum.Material.Granite) end
		for x = 160, 236, 15 do arvore(x, cz + 8, "sakura", 0.85) end
		for _, x in ipairs({ 190, 235 }) do beam(V(x - 0, 0.6, cz - 6), V(x, 0.6, cz + 6), 4, 0.5, rgb(140, 136, 128), Enum.Material.Granite) end
	end
	-- the five-storey pagoda (Yasaka style)
	local function pagoda(x, z, s, y0, col, parent)
		y0 = y0 or 0
		for i = 0, 4 do
			local w = (11 - i * 1.4) * s
			local y = y0 + i * 5.2 * s
			span(x - w * 0.32, y, z - w * 0.32, x + w * 0.32, y + 4.2 * s, z + w * 0.32, col, WOOD, { Parent = parent })
			span(x - w * 0.55, y + 4.2 * s, z - w * 0.55, x + w * 0.55, y + 5 * s, z + w * 0.55, rgb(44, 46, 52), Enum.Material.Slate, { Parent = parent })
		end
		span(x - 0.25 * s, y0 + 26 * s, z - 0.25 * s, x + 0.25 * s, y0 + 36 * s, z + 0.25 * s, rgb(200, 160, 60), METAL, { Parent = parent })
	end
	pagoda(520, 1515, 1.6, 0, rgb(90, 58, 38))
	for _, p in ipairs({ { 470, 1490 }, { 570, 1540 }, { 470, 1545 }, { 575, 1488 } }) do arvore(p[1], p[2], "sakura", 1.0) end

	-- ------------------------------------------------------------ TÚNEL Kowloon <-> Kyoto (z = 1300)
	do
		road(-100, 1300, 140, 1300, 24)
		T:FillBlock(CFrame.new(20, 7.5, 1300), V(270, 17, 32), Enum.Material.Air)
		local x1, x2 = -64, 116
		for _, s in ipairs({ -1, 1 }) do
			span(x1, 0, 1300 + s * 14.5 - 0.8, x2, 13, 1300 + s * 14.5 + 0.8, rgb(176, 174, 168), C)
			span(x1, 9.6, 1300 + s * 13.6 - 0.1, x2, 10, 1300 + s * 13.6 + 0.1, rgb(255, 214, 150), NEON, DECAL) -- light strips
		end
		span(x1, 13, 1284.5, x2, 15, 1315.5, rgb(150, 148, 142), C)
		for x = x1 + 20, x2 - 10, 45 do
			local f = span(x - 2, 12.4, 1299, x + 2, 12.9, 1301, rgb(255, 226, 180), NEON, DECAL)
			light(f, rgb(255, 214, 160), 40, 1.6)
		end
		for _, x in ipairs({ x1, x2 }) do
			span(x - 1.5, 0, 1282, x + 1.5, 18, 1286, rgb(160, 158, 152), C)
			span(x - 1.5, 0, 1314, x + 1.5, 18, 1318, rgb(160, 158, 152), C)
			span(x - 1.5, 15, 1282, x + 1.5, 19, 1318, rgb(160, 158, 152), C)
			local b = board(x + (x == x1 and -1.8 or 1.8), 17, 1300, 26, 2.6, math.rad(90), "TÚNEL KOWLOON ⇄ KYOTO", WHITE, rgb(20, 110, 60))
			local _ = b
		end
	end

	-- ------------------------------------------------------------ TOUGE (mountain road with hairpins)
	local BALLS = { { 300, -200, 1960, 300 }, { 430, -200, 1960, 300 }, { 560, -200, 1960, 300 } }
	for _, b in ipairs(BALLS) do T:FillBall(V(b[1], b[2], b[3]), b[4], Enum.Material.Grass) end
	local function surfaceY(x, z)
		local y = -1.2
		for _, b in ipairs(BALLS) do
			local d2 = (x - b[1]) ^ 2 + (z - b[3]) ^ 2
			if d2 < b[4] * b[4] then y = math.max(y, b[2] + math.sqrt(b[4] * b[4] - d2)) end
		end
		return y
	end
	local SUMMIT = 96
	local pts2 = {} -- plane path
	local hairC = {} -- hairpin centre of each point on a hairpin
	local function add(x, z, hc) table.insert(pts2, V(x, 0, z)) hairC[#pts2] = hc end
	add(400, 1630) add(400, 1700)
	local legZ = { 1716, 1760, 1804, 1848, 1892 } -- (44 apart: hairpins of radius 22, wide enough for the big cars)
	local L, R = 262, 598
	-- approach: diagonal up to the first leg heading east
	add(440, 1716)
	for k = 1, #legZ do
		local z = legZ[k]
		local east = k % 2 == 1
		local xEnd = east and R or L
		if k == #legZ then xEnd = 410 end -- (the last leg curves north into the summit car park)
		add(xEnd, z)
		if k == #legZ then
			for a = 15, 90, 15 do
				local r = math.rad(a)
				add(410 + math.sin(r) * 20, z + 20 - math.cos(r) * 20)
			end
		end
		if k < #legZ then
			-- hairpin: half circle of radius 22 around (xEnd, z + 22)
			local hc = V(xEnd, 0, z + 22)
			hairC[#pts2] = hc
			for a = 15, 165, 15 do
				local r = math.rad(a)
				add(xEnd + (east and 1 or -1) * math.sin(r) * 22, z + 22 - math.cos(r) * 22, hc)
			end
		end
	end
	-- heights: climb evenly along the path
	local total = 0
	for i = 2, #pts2 do total = total + (pts2[i] - pts2[i - 1]).Magnitude end
	local touge = {}
	local acc = 0
	for i, p in ipairs(pts2) do
		if i > 1 then acc = acc + (p - pts2[i - 1]).Magnitude end
		local y = 0.2
		if p.Z > 1705 then y = 0.2 + (SUMMIT - 0.2) * math.clamp((acc - 70) / (total - 70), 0, 1) end
		table.insert(touge, V(p.X, y, p.Z))
	end
	out.touge = touge
	-- terrain: embankment under the road, then a cut above it, along every stretch
	local function seg(a, b) return CFrame.lookAt((a + b) / 2, b) end
	for i = 1, #touge - 1 do
		local a, b = touge[i], touge[i + 1]
		local len = (b - a).Magnitude
		T:FillBlock(seg(a, b) * CFrame.new(0, -10.6, 0), V(30, 20, len + 4), Enum.Material.Ground)
	end
	for i = 1, #touge - 1 do
		local a, b = touge[i], touge[i + 1]
		if math.max(a.Y, b.Y) > 1 then
			local len = (b - a).Magnitude
			T:FillBlock(seg(a, b) * CFrame.new(0, 12, 0), V(24, 24, len + 2), Enum.Material.Air)
		end
	end
	-- the road itself: asphalt, double yellow line, white edges, guardrail on the valley side
	local function valleySide(i, a, b)
		-- legs: the valley is to the south (smaller z); hairpins: the outside of the turn
		local d = V(b.X - a.X, 0, b.Z - a.Z).Unit
		local rt = V(-d.Z, 0, d.X)
		local hc = (hairC[i] and hairC[i + 1] and hairC[i] == hairC[i + 1]) and hairC[i] or nil
		if hc then
			local mid = (a + b) / 2
			return (V(mid.X - hc.X, 0, mid.Z - hc.Z):Dot(rt) > 0) and 1 or -1, rt
		end
		return (rt.Z < 0) and 1 or -1, rt
	end
	for i = 1, #touge - 1 do
		local a, b = touge[i], touge[i + 1]
		local ext = (b - a).Unit * 0.5
		beam(a - ext, b + ext, 18, 1.2, ASPH, Enum.Material.Asphalt, nil, -0.6)
		local vs, rt = valleySide(i, a, b)
		beam(a + rt * 0.35, b + rt * 0.35, 0.3, 0.05, YEL, SP, DECAL, 0.03)
		beam(a - rt * 0.35, b - rt * 0.35, 0.3, 0.05, YEL, SP, DECAL, 0.03)
		beam(a + rt * 8.2, b + rt * 8.2, 0.4, 0.05, WHITE, SP, DECAL, 0.03)
		beam(a - rt * 8.2, b - rt * 8.2, 0.4, 0.05, WHITE, SP, DECAL, 0.03)
		local straight = math.abs(a.Z - b.Z) < 0.5 -- (the legs run along x; the hairpins curve)
		if a.Y > 2 then
			beam(a + rt * vs * 9.8, b + rt * vs * 9.8, 0.3, 0.9, rgb(206, 208, 212), METAL, nil, 1.6) -- W-beam guardrail
			local post = a + rt * vs * 10
			span(post.X - 0.2, a.Y, post.Z - 0.2, post.X + 0.2, a.Y + 2.2, post.Z + 0.2, rgb(150, 150, 154), METAL)
			if straight and i % 3 == 0 then
				local rp = a - rt * vs * 9.8
				span(rp.X - 0.15, a.Y, rp.Z - 0.15, rp.X + 0.15, a.Y + 3, rp.Z + 0.15, WHITE, SP)
				span(rp.X - 0.17, a.Y + 2.4, rp.Z - 0.17, rp.X + 0.17, a.Y + 2.8, rp.Z + 0.17, rgb(255, 160, 30), NEON, DECAL)
			end
		end
	end
	-- chevron signs before every hairpin
	for k = 1, #legZ - 1 do
		local east = k % 2 == 1
		local x = (east and R or L) + (east and 36 or -36) -- (outside the hairpin)
		local y = 0.2
		for _, p in ipairs(touge) do if math.abs(p.Z - legZ[k]) < 1 and math.abs(p.X - (east and R or L)) < 1 then y = p.Y end end
		local chev = board(x, y + 3.5, legZ[k] + 22, 10, 2.2, math.rad(90), east and "◀◀◀" or "▶▶▶", rgb(20, 20, 20), YEL)
		span(x - 0.2, y - 2, legZ[k] + 22 - 0.2, x + 0.2, y + 2.4, legZ[k] + 22 + 0.2, STEEL, METAL)
		local _ = chev
	end
	-- summit car park with a lookout towards Mount Fuji
	do
		local cx, cz, y = 430, 1945, SUMMIT
		T:FillBlock(CFrame.new(cx, y - 10.6, cz), V(124, 20, 74), Enum.Material.Ground)
		T:FillBlock(CFrame.new(cx, y + 14, cz), V(124, 28, 74), Enum.Material.Air)
		span(cx - 60, y - 1.2, cz - 34, cx + 60, y, cz + 34, ASPH, Enum.Material.Asphalt)
		for x = cx - 54, cx + 54, 12 do span(x - 0.18, y, cz + 4, x + 0.18, y + 0.04, cz + 30, WHITE, SP, DECAL) end
		span(cx - 60, y, cz + 33.2, cx + 60, y + 3.4, cz + 34, rgb(170, 168, 162), C) -- lookout wall
		span(cx - 60, y + 3.4, cz + 33.4, cx + 60, y + 4.2, cz + 33.8, STEEL, METAL)
		for x = cx - 45, cx + 45, 45 do
			span(x - 0.4, y, cz - 28.4, x + 0.4, y + 14, cz - 27.6, STEEL, METAL)
			local head = span(x - 1.3, y + 13.6, cz - 29, x + 1.3, y + 14, cz - 24, rgb(255, 240, 210), NEON, DECAL)
			local l = light(head, rgb(255, 236, 200), 50, 2, "SpotLight")
			l.Face = Enum.NormalId.Bottom
			l.Angle = 120
			table.insert(nightLights, { l = l, p = head })
		end
		-- entrance arch (high enough for every car)
		local s = board(cx, y + 15, cz - 33, 34, 4.4, 0, "SOLARIS TOUGE • 頂上 (CUME)", WHITE, rgb(150, 30, 30))
		table.insert(nightLights, { glow = s })
		for _, sx in ipairs({ -1, 1 }) do span(cx + sx * 18 - 0.6, y, cz - 33.6, cx + sx * 18 + 0.6, y + 17.4, cz - 32.4, rgb(150, 30, 30), METAL) end
		for i = 0, 3 do span(cx + 40 + i * 2.6 - 1.2, y, cz - 33, cx + 40 + i * 2.6 + 1.2, y + 6.5, cz - 30, Color3.fromHSV(i / 4, 0.6, 0.9), SP) end
		out.summit = V(cx, y, cz)
	end
	-- autumn maples and pines on the mountain (away from the road)
	do
		local AUT = { rgb(212, 64, 40), rgb(238, 132, 36), rgb(230, 176, 56), rgb(180, 40, 30) }
		local function farFromRoad(x, z)
			for i = 1, #touge - 1 do
				local a, b = touge[i], touge[i + 1]
				local dx, dz = b.X - a.X, b.Z - a.Z
				local l2 = dx * dx + dz * dz
				local t = l2 > 0 and math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / l2, 0, 1) or 0
				local px, pz = a.X + dx * t - x, a.Z + dz * t - z
				if px * px + pz * pz < 22 * 22 then return false end
			end
			return not (math.abs(x - 430) < 70 and math.abs(z - 1945) < 45)
		end
		local n = 0
		for _ = 1, 400 do
			if n >= 150 then break end
			local x, z = 120 + math.random() * 620, 1745 + math.random() * 420
			local y = surfaceY(x, z)
			if y > 2 and farFromRoad(x, z) then
				n = n + 1
				if math.random() < 0.5 then
					local p = part({ Size = V(0.8, 5, 0.8), Position = V(x, y + 2.3, z), Color = rgb(80, 56, 40), Material = WOOD })
					local _ = p
					for _ = 1, 3 do
						local r = 4 + math.random() * 2
						part({ Shape = Enum.PartType.Ball, Size = V(r, r, r), Position = V(x + (math.random() - 0.5) * 3, y + 6 + math.random() * 2, z + (math.random() - 0.5) * 3), Color = AUT[math.random(1, 4)], Material = Enum.Material.Grass, CanCollide = false })
					end
				else
					arvore(x, z, "pinheiro", 1 + math.random() * 0.4, y - 0.4)
				end
			end
		end
	end

	-- ------------------------------------------------------------ roads between the districts
	road(400, 1640, 1400, 1640, 22) -- from the touge foot east to the Fuji road
	road(850, 1560, 850, 1640, 26) -- Tóquio's Rua 850 up to it
	road(1400, 1400, 1400, 2200, 22) -- Rota Fuji (from the PA north, past the village and the lake)
	road(1050, 1640, 1050, 1752, 16) -- to the foot of the pagoda hill

	-- ------------------------------------------------------------ the red pagoda on the cherry hill (Chureito style)
	do
		local hx, hz, top = 1050, 1900, 50
		T:FillBall(V(hx, top - 200, hz), 200, Enum.Material.Grass)
		local function hillY(x, z) local d2 = (x - hx) ^ 2 + (z - hz) ^ 2 return (d2 < 40000) and (top - 200 + math.sqrt(40000 - d2)) or -1.2 end
		-- the long stairway up the south slope
		local z0, z1 = 1758, 1872
		local n = 52
		for i = 1, n do
			local za, zb = z0 + (i - 1) * (z1 - z0) / n, z0 + i * (z1 - z0) / n
			local ytop = math.max(0.4, hillY(hx, zb) + 0.4)
			span(hx - 5, -1.2, za, hx + 5, ytop, zb, rgb(196, 190, 178), Enum.Material.Granite)
		end
		for _, s in ipairs({ -1, 1 }) do
			for i = 0, 6 do
				local z = z0 + i * 18
				local y = math.max(0, hillY(hx, z))
				lantern(V(hx + s * 6.5, y + 3.2, z), rgb(255, 236, 190))
				span(hx + s * 6.5 - 0.3, y, z - 0.3, hx + s * 6.5 + 0.3, y + 2.4, z + 0.3, rgb(150, 146, 140), Enum.Material.Granite)
			end
		end
		local yTop = hillY(hx, hz)
		span(hx - 22, yTop - 4, hz - 26, hx + 22, yTop + 0.4, hz + 18, rgb(190, 184, 170), Enum.Material.Granite)
		local pg = Instance.new("Model")
		pg.Name = "PagodeVermelho"
		pg.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		pg.Parent = ctx.map
		pagoda(hx, hz, 1.7, yTop + 0.4, rgb(206, 52, 40), pg)
		-- cherry trees all over the hill
		local n2 = 0
		for _ = 1, 160 do
			if n2 >= 48 then break end
			local a, r = math.random() * math.pi * 2, 30 + math.random() * 100
			local x, z = hx + math.cos(a) * r, hz + math.sin(a) * r
			if math.abs(x - hx) > 12 or z > hz + 20 then
				n2 = n2 + 1
				arvore(x, z, "sakura", 1.1 + math.random() * 0.3, hillY(x, z) - 0.4)
			end
		end
	end

	-- ------------------------------------------------------------ lake, village and rice paddies
	do
		local lx, lz = 1550, 2080
		T:FillBlock(CFrame.new(lx, -2, lz), V(240, 6, 160), Enum.Material.Air)
		T:FillBlock(CFrame.new(lx, -6, lz), V(240, 2, 160), Enum.Material.Mud)
		T:FillBlock(CFrame.new(lx, -3.2, lz), V(236, 3.6, 156), Enum.Material.Water)
		span(lx - 120, -0.4, lz - 81, lx + 120, 0.3, lz - 78, rgb(150, 146, 136), Enum.Material.Granite)
		-- wooden pier with swan boats
		span(lx - 4, 0.2, lz - 80, lx + 4, 0.8, lz - 40, rgb(140, 104, 70), Enum.Material.WoodPlanks)
		for i = 0, 2 do
			local bx = lx - 14 + i * 14
			span(bx - 2.5, -1, lz - 36, bx + 2.5, 1.2, lz - 30, rgb(250, 250, 250), SP)
			span(bx - 0.6, 1.2, lz - 37, bx + 0.6, 4, lz - 35.8, rgb(250, 250, 250), SP)
			span(bx - 0.4, 3.4, lz - 37.6, bx + 0.4, 3.8, lz - 36.6, rgb(250, 150, 30), SP)
		end
		-- village houses along the Rota Fuji
		for i = 0, 11 do
			local z = 1690 + i * 26
			for _, s in ipairs({ -1, 1 }) do
				local x = 1400 + s * 26
				if not (s == 1 and z > 1990) then
					span(x - 8, 0, z - 6, x + 8, 7, z + 6, rgb(240, 236, 226), C)
					span(x - 8.2, 0, z - 6.2, x + 8.2, 1.2, z + 6.2, rgb(70, 60, 54), WOOD)
					for _, t in ipairs({ -1, 1 }) do beam(V(x - 9, 7, z + t * 7), V(x - 9, 10.5, z), 0.5, 0.5, rgb(30, 50, 90), Enum.Material.Slate) end
					beam(V(x, 6.8, z - 7.2), V(x, 10.6, z), 18, 0.5, rgb(40, 56, 96), Enum.Material.Slate)
					beam(V(x, 6.8, z + 7.2), V(x, 10.6, z), 18, 0.5, rgb(40, 56, 96), Enum.Material.Slate)
					local win = span(x - s * 8.15 - 0.05, 2.5, z - 2, x - s * 8.15 + 0.05, 5, z + 2, rgb(255, 226, 170), SP, DECAL)
					table.insert(nightLights, { glow = win })
				end
			end
		end
		-- rice paddies (flooded fields with rows of green shoots)
		for i = 0, 3 do
			for j = 0, 1 do
				local px, pz = 1200 + i * 44, 2120 + j * 44
				span(px - 20, -0.2, pz - 20, px + 20, 0.25, pz + 20, rgb(110, 140, 120), Enum.Material.Glass, { Transparency = 0.15 })
				span(px - 21, -0.2, pz - 21, px + 21, 0.6, pz - 20, rgb(120, 96, 70), Enum.Material.Ground)
				for r = -16, 16, 4 do span(px - 18, 0.25, pz + r - 0.3, px + 18, 0.6, pz + r + 0.3, rgb(110, 180, 70), Enum.Material.Grass, DECAL) end
			end
		end
		for z = 1700, 2180, 34 do arvore(1352, z, (z % 68 < 34) and "sakura" or "copa", 0.9) end
	end

	-- ------------------------------------------------------------ MOUNT FUJI on the horizon (always loaded)
	do
		local fuji = Instance.new("Model")
		fuji.Name = "MonteFuji"
		fuji.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		fuji.Parent = ctx.map
		local cx, cz, R, H = 1150, 3400, 900, 720
		local apex = V(cx, H, cz)
		local N = 28
		local snowT = {}
		for i = 0, N - 1 do snowT[i] = 0.66 + 0.08 * math.sin(i * 2.4) + 0.03 * math.cos(i * 5.1) end
		for i = 0, N - 1 do
			local a1, a2 = i / N * math.pi * 2, (i + 1) / N * math.pi * 2
			local b1 = V(cx + math.cos(a1) * R, -1, cz + math.sin(a1) * R)
			local b2 = V(cx + math.cos(a2) * R, -1, cz + math.sin(a2) * R)
			local t1, t2 = snowT[i], snowT[(i + 1) % N]
			local s1, s2 = b1:Lerp(apex, t1), b2:Lerp(apex, t2)
			local rock = Color3.fromHSV(0.62, 0.22, 0.36 + 0.04 * math.sin(i))
			triangle(b1, b2, s2, rock, Enum.Material.Rock, fuji, 6)
			triangle(b1, s2, s1, rock, Enum.Material.Rock, fuji, 6)
			triangle(s1, s2, apex, rgb(244, 246, 250), Enum.Material.Snow, fuji, 6)
		end
	end

	-- ------------------------------------------------------------ traffic on the touge, walkers in Kyoto
	local tr = ctx.trafego
	if tr then
		local function laneLoop(pts, o)
			local function offs(list)
				local res = {}
				for i = 1, #list do
					local a, b = list[math.max(1, i - 1)], list[math.min(#list, i + 1)]
					local d = V(b.X - a.X, 0, b.Z - a.Z)
					if d.Magnitude < 0.01 then d = V(0, 0, 1) end
					d = d.Unit
					table.insert(res, list[i] + V(d.Z, 0, -d.X) * o)
				end
				return res
			end
			local rev = {}
			for i = #pts, 1, -1 do table.insert(rev, pts[i]) end
			local s = {}
			for _, p in ipairs(offs(pts)) do table.insert(s, string.format("%.1f,%.1f,%.2f", p.X, p.Z, p.Y - 0.2)) end
			for _, p in ipairs(offs(rev)) do table.insert(s, string.format("%.1f,%.1f,%.2f", p.X, p.Z, p.Y - 0.2)) end
			return table.concat(s, ";")
		end
		for i, k in ipairs({ "Carro", "Carro", "Taxi", "Carro" }) do
			local m = tr.spawnKind(k)
			m:SetAttribute("Rota", laneLoop(touge, 4.2))
			m:SetAttribute("Vel", 38 + i * 3)
			m:SetAttribute("Fase", (i - 1) / 4)
			m:SetAttribute("Faixa", 0)
			m:SetAttribute("Y", 0)
			m:SetAttribute("VaiVem", false)
			m:PivotTo(CFrame.new(400, 0, 1650))
			m.Parent = tr.folder
		end
		for i = 1, 8 do
			local m = tr.vehicle("Pedestre")
			local z = (i % 2 == 0) and 1295 or 1305
			tr.route(m, { { 150, z }, { 630, z } }, 3.5 + math.random() * 2, { fase = i / 8, vaivem = true })
			m:SetAttribute("Anda", true)
		end
		for i = 1, 4 do
			local m = tr.vehicle("Pedestre")
			tr.route(m, { { 200, 1064 }, { 200, 1186 } }, 3 + math.random(), { fase = i / 4, vaivem = true })
			m:SetAttribute("Anda", true)
		end
	end

	return out
end
