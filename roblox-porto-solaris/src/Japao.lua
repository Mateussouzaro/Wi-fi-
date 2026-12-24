-- MapaJapao (ModuleScript under the server script): the Japan island, part 1.
-- WANGAN: an elevated bay expressway from the city's south-east corner (x = 1000, z = 283) over
-- the sea, with a white suspension bridge whose cables light up in rainbow colours at night;
-- it lands on the Japan island (x 120..1700, z 1040..2300), crosses over Tóquio and ends in
-- a SPIRAL that winds down 1.5 turns into the PARADA SOLARIS PA, the car-meet parking area.
-- TÓQUIO NEON: a street grid with a scramble crossing, giant screens, neon tenements, a red
-- lattice tower, a konbini, vending machines, utility poles with wires and traffic lights.
-- Part 2 (src/JapaoMontanha.lua): Kyoto, the touge mountain road and Mount Fuji.

return function(ctx)
	local part, sign, light, nightLights, V, rgb = ctx.part, ctx.sign, ctx.light, ctx.nightLights, ctx.V, ctx.rgb
	local road, arvore, tenement = ctx.road, ctx.arvore, ctx.tenement
	local SP, NEON, C, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Concrete, Enum.Material.Metal
	local DECAL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	local WHITE, YEL, STEEL, ASPH = rgb(238, 238, 232), rgb(245, 205, 60), rgb(70, 72, 78), rgb(50, 52, 56)
	local JP = { "カラオケ", "ラーメン", "居酒屋", "寿司", "焼肉", "ゲーム", "薬局", "ホテル", "喫茶", "酒場", "電器", "本屋", "うどん", "パチンコ", "古着", "漫画" }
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
	local function grupo(name, mode)
		local m = Instance.new("Model")
		m.Name = name
		if mode then m.ModelStreamingMode = mode end
		m.Parent = ctx.map
		return m
	end
	-- a board with text on both faces; ry turns it (0: the faces look along Z)
	local function board(x, y, z, w, h, ry, text, col, bg, mat)
		local p = part({ Size = V(w, h, 0.4), CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, 0), Color = bg or rgb(14, 14, 18), Material = mat or SP, CastShadow = false })
		sign(p, text, col)
		return p
	end
	local function vertical(text)
		local ch = {}
		for _, code in utf8.codes(text) do table.insert(ch, utf8.char(code)) end
		return table.concat(ch, "\n")
	end
	-- a lit neon sign (vertical Japanese lettering), the frame turns to neon at night
	local function neonSign(x, y, z, ry, text, col)
		local n = utf8.len(text) or 3
		local b = board(x, y, z, 3.4, 3.6 * n + 1, ry, vertical(text), col)
		local fr = part({ Size = V(3.9, 3.6 * n + 1.5, 0.3), CFrame = b.CFrame * CFrame.new(0, 0, 0), Color = col, Material = METAL, CastShadow = false, CanCollide = false })
		table.insert(nightLights, { glow = fr })
		return b
	end

	-- ------------------------------------------------------------ land of the island
	ctx.fill(910, -5.2, 1670, 1580, 8, 1260, Enum.Material.Grass) -- x 120..1700, z 1040..2300 (top y = -1.2)
	-- waterfront promenade behind the quay
	span(140, 0, 1031, 1680, 0.3, 1050, rgb(214, 200, 176), Enum.Material.Pavement)

	-- ------------------------------------------------------------ WANGAN (elevated bay expressway)
	local WX, DY = 1000, 24
	local Z0, Z1 = 286, 500 -- ramp up from the city
	local CUR = { x = 1120, z = 1120, r = 120 } -- curve to the east
	local SP_C, SP_R, SP_TURNS = V(1460, 0, 1310), 70, 1.5 -- spiral into the PA
	-- centre line as a list of surface points (the deck top)
	local path = {}
	local function add(x, y, z) table.insert(path, V(x, y, z)) end
	add(WX, 0.2, Z0)
	add(WX, DY, Z1)
	add(WX, DY, 1120)
	for a = 175, 90, -5 do add(CUR.x + CUR.r * math.cos(math.rad(a)), DY, CUR.z + CUR.r * math.sin(math.rad(a))) end
	local spiral = {}
	for k = 0, SP_TURNS * 72 do
		local phi = math.rad(k * 5)
		local y = DY - (DY - 0.2) * (k / (SP_TURNS * 72))
		table.insert(spiral, V(SP_C.X + SP_R * math.sin(phi), y, SP_C.Z - SP_R * math.cos(phi)))
	end
	out.wanganPath, out.spiral = path, spiral

	local function rightOf(a, b)
		local d = V(b.X - a.X, 0, b.Z - a.Z).Unit
		return V(-d.Z, 0, d.X)
	end
	local function overSea(z) return z > 356 and z < 950 end
	-- one stretch of deck between two centre points: slab, girder, markings, barriers
	local function deck(a, b, w, opts)
		opts = opts or {}
		local rt = rightOf(a, b)
		local ext = (b - a).Unit * 0.5
		beam(a - ext, b + ext, w, 1.2, ASPH, Enum.Material.Asphalt, nil, -0.6)
		beam(a, b, w - 6, 3, opts.girder or rgb(220, 222, 226), METAL, nil, -2.7)
		local function line(off, lw, col)
			beam(a + rt * off, b + rt * off, lw, 0.05, col, SP, DECAL, 0.03)
		end
		if opts.lanes == 2 then
			line(0, 0.35, YEL)
		else
			line(-0.5, 0.35, YEL) line(0.5, 0.35, YEL)
			line(-w / 4, 0.3, WHITE) line(w / 4, 0.3, WHITE)
		end
		line(-(w / 2 - 1.8), 0.45, WHITE) line(w / 2 - 1.8, 0.45, WHITE)
		for _, s in ipairs({ -1, 1 }) do
			beam(a + rt * s * (w / 2 - 0.6), b + rt * s * (w / 2 - 0.6), 1.2, 1.7, rgb(196, 194, 188), C, nil, 0.85)
			beam(a + rt * s * (w / 2 - 0.4), b + rt * s * (w / 2 - 0.4), 0.25, 0.25, STEEL, METAL, nil, 3.2)
		end
	end
	local function pier(p, w, lateral)
		local y = p.Y - 4.2
		local base = overSea(p.Z) and -13 or -1.2
		if y - base < 2 then return end
		local rt = lateral or V(1, 0, 0)
		for _, s in ipairs({ -1, 1 }) do
			local q = p + rt * s * (w / 2 - 6)
			column(q.X, q.Z, base, y, 4.4, rgb(188, 186, 180))
		end
		local a, b = p + rt * -(w / 2 - 3), p + rt * (w / 2 - 3)
		beam(V(a.X, y - 0.8, a.Z), V(b.X, y - 0.8, b.Z), 3.5, 2, rgb(176, 174, 168), C)
	end
	span(WX - 22, 0, 281, WX + 22, 0.2, Z0 + 0.5, ASPH, Enum.Material.Asphalt) -- link to the city corner
	-- the straight part from the city (ramp, sea, bridge, island)
	local DW = 42 -- deck width: 4 lanes for the big cars
	deck(path[1], path[2], DW)
	deck(path[2], path[3], DW)
	for i = 3, #path - 1 do deck(path[i], path[i + 1], DW) end
	-- the east straight to the spiral
	local east1, east2 = path[#path], V(SP_C.X, DY, SP_C.Z - SP_R)
	deck(east1, east2, DW)
	-- the four lanes merge into the two of the spiral: tapering barriers
	for _, s in ipairs({ -1, 1 }) do
		beam(V(1380, DY, 1240 + s * 20.4), V(SP_C.X, DY, 1240 + s * 12), 1.2, 1.7, rgb(196, 194, 188), C, nil, 0.85)
		beam(V(1380, DY, 1240 + s * 20.4), V(SP_C.X, DY, 1240 + s * 12), 0.6, 0.06, rgb(250, 170, 30), SP, DECAL, 1.75)
	end

	-- piers (none inside the spiral footprint, none on the island streets)
	local function onStreet(x, z)
		for _, r in ipairs(out.streets or {}) do
			if r[1] == "x" and math.abs(x - r[2]) < r[3] / 2 + 3 and z > r[4] - 3 and z < r[5] + 3 then return true end
			if r[1] == "z" and math.abs(z - r[2]) < r[3] / 2 + 3 and x > r[4] - 3 and x < r[5] + 3 then return true end
		end
		return false
	end
	-- Tóquio street list (also used to keep piers and buildings off the roads)
	out.streets = {
		{ "z", 1150, 22, 640, 1110 }, { "z", 1300, 26, 640, 1110 }, { "z", 1460, 22, 640, 1110 },
		{ "x", 700, 22, 1080, 1560 }, { "x", 850, 26, 1080, 1560 }, { "x", 1070, 22, 1080, 1560 },
	}
	for z = 330, 1110, 40 do
		if math.abs(z - 640) > 14 and math.abs(z - 860) > 14 and math.abs(z - 520) > 14 and math.abs(z - 980) > 14 and not onStreet(WX, z) then
			local t = math.clamp((z - Z0) / (Z1 - Z0), 0, 1)
			pier(V(WX, 0.2 + (DY - 0.2) * t, z), DW)
		end
	end
	for i = 5, #path - 1, 4 do
		local p = path[i]
		if not onStreet(p.X, p.Z) then pier(p, DW, rightOf(path[i], path[i + 1])) end
	end
	for x = 1150, 1370, 40 do
		if not onStreet(x, 1240) then pier(V(x, DY, 1240), DW, V(0, 0, 1)) end
	end
	-- lamps along the deck (alternating sides, light towards the lanes)
	local function deckLamp(p, rt, s)
		local base = p + rt * s * 20.4
		span(base.X - 0.3, p.Y + 1.7, base.Z - 0.3, base.X + 0.3, p.Y + 13, base.Z + 0.3, STEEL, METAL)
		local headP = p + rt * s * 14.5
		beam(V(base.X, p.Y + 13, base.Z), V(headP.X, p.Y + 13, headP.Z), 0.4, 0.4, STEEL, METAL)
		local head = span(headP.X - 1.4, p.Y + 12.4, headP.Z - 1.4, headP.X + 1.4, p.Y + 12.8, headP.Z + 1.4, rgb(255, 240, 200), NEON, DECAL)
		local l = light(head, rgb(255, 214, 160), 46, 2.2, "SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Angle = 110
		table.insert(nightLights, { l = l, p = head })
	end
	do
		local side = 1
		for z = 320, 1110, 60 do
			local t = math.clamp((z - Z0) / (Z1 - Z0), 0, 1)
			deckLamp(V(WX, 0.2 + (DY - 0.2) * t, z), V(1, 0, 0), side)
			side = -side
		end
		for x = 1160, 1440, 70 do deckLamp(V(x, DY, 1240), V(0, 0, 1), side) side = -side end
	end
	-- gantries
	local function gantry(p, rt, text)
		for _, s in ipairs({ -1, 1 }) do
			local q = p + rt * s * 22
			span(q.X - 0.5, p.Y, q.Z - 0.5, q.X + 0.5, p.Y + 15, q.Z + 0.5, STEEL, METAL)
		end
		beam(V((p + rt * -22.5).X, p.Y + 14.5, (p + rt * -22.5).Z), V((p + rt * 22.5).X, p.Y + 14.5, (p + rt * 22.5).Z), 1, 1, STEEL, METAL)
		local ry = math.atan2(rt.X, rt.Z) + math.pi / 2
		board(p.X, p.Y + 11.8, p.Z, 32, 4.4, ry, text, WHITE, rgb(20, 110, 60))
	end
	gantry(V(WX, 0.2 + (DY - 0.2) * (14 / 214), 300), V(1, 0, 0), "WANGAN ➜ JAPÃO • PARADA SOLARIS PA")
	gantry(V(WX, DY, 1100), V(1, 0, 0), "東京 TÓQUIO • PA ➜")
	gantry(V(1360, DY, 1240), V(0, 0, 1), "ESPIRAL ➜ PARADA SOLARIS PA")

	-- the white suspension bridge over the bay (cables light up in rainbow colours at night)
	do
		local bridge = grupo("PonteArcoIris", Enum.ModelStreamingMode.Persistent)
		local TW, TOP = { 640, 860 }, DY + 104
		local WHITEB = rgb(242, 244, 248)
		for _, tz in ipairs(TW) do
			span(WX - 34, -14, tz - 10, WX + 34, -0.3, tz + 10, rgb(150, 148, 142), C, { Parent = bridge })
			for _, s in ipairs({ -1, 1 }) do
				span(WX + s * 24 - 3, -0.3, tz - 3.5, WX + s * 24 + 3, TOP, tz + 3.5, WHITEB, METAL, { Parent = bridge })
				local beacon = part({ Shape = Enum.PartType.Ball, Size = V(1.8, 1.8, 1.8), Position = V(WX + s * 24, TOP + 1.5, tz), Color = rgb(255, 40, 40), Material = NEON, Parent = bridge })
				light(beacon, rgb(255, 40, 40), 30, 2)
			end
			span(WX - 27, DY - 6.5, tz - 3, WX + 27, DY - 3.6, tz + 3, WHITEB, METAL, { Parent = bridge })
			for _, y in ipairs({ DY + 40, TOP - 10 }) do span(WX - 27, y, tz - 3, WX + 27, y + 5, tz + 3, WHITEB, METAL, { Parent = bridge }) end
			local up = span(WX - 20, DY + 26, tz - 3.2, WX + 20, DY + 32, tz + 3.2, rgb(18, 20, 26), SP, { Parent = bridge })
			sign(up, "WANGAN • ワンガン", rgb(255, 255, 255))
			for _, s in ipairs({ -1, 1 }) do span(WX + s * 16 - 0.2, DY + 32, tz - 0.2, WX + s * 16 + 0.2, DY + 40, tz + 0.2, STEEL, METAL, { Parent = bridge }) end
		end
		for _, az in ipairs({ 520, 980 }) do
			span(WX - 18, -14, az - 10, WX + 18, DY - 4.4, az + 10, rgb(176, 174, 168), C, { Parent = bridge })
			for _, s in ipairs({ -1, 1 }) do span(WX + s * 21.5, -14, az - 10, WX + s * 30, DY + 5, az + 10, rgb(176, 174, 168), C, { Parent = bridge }) end
		end
		local function cableY(z)
			if z < TW[1] then local t = (z - 520) / (TW[1] - 520) return (DY + 5) + (TOP - DY - 5) * t - 26 * t * (1 - t) end
			if z > TW[2] then local t = (z - TW[2]) / (980 - TW[2]) return TOP + (DY + 5 - TOP) * t - 26 * t * (1 - t) end
			local u = (z - (TW[1] + TW[2]) / 2) / ((TW[2] - TW[1]) / 2)
			return (DY + 6) + (TOP - DY - 6) * u * u
		end
		local zs = {}
		for z = 520, 980, 12 do table.insert(zs, z) end
		for _, s in ipairs({ -1, 1 }) do
			local x = WX + s * 22.5
			for i = 1, #zs - 1 do
				local seg = beam(V(x, cableY(zs[i]), zs[i]), V(x, cableY(zs[i + 1]), zs[i + 1]), 1.3, 1.3, Color3.fromHSV((i / #zs) % 1, 0.65, 1), METAL, { CastShadow = false, Parent = bridge })
				table.insert(nightLights, { glow = seg })
				if math.abs(zs[i] - TW[1]) > 5 and math.abs(zs[i] - TW[2]) > 5 and i > 1 then
					span(x - 0.15, DY + 0.4, zs[i] - 0.15, x + 0.15, cableY(zs[i]), zs[i] + 0.15, rgb(220, 222, 228), METAL, { CastShadow = false, CanCollide = false, Parent = bridge })
				end
			end
		end
	end

	-- ------------------------------------------------------------ the SPIRAL down into the PA
	do
		local sp = grupo("EspiralPA")
		local CORE = 20
		column(SP_C.X, SP_C.Z, -1.2, DY + 2, CORE * 2, rgb(170, 168, 162), C, { Parent = sp })
		local lit = span(SP_C.X - 1, DY + 2, SP_C.Z - 1, SP_C.X + 1, DY + 6, SP_C.Z + 1, rgb(255, 210, 120), NEON, { Parent = sp })
		local _ = lit
		for i = 1, #spiral - 1 do
			local a, b = spiral[i], spiral[i + 1]
			local rt = rightOf(a, b)
			local ext = (b - a).Unit * 0.6
			-- (24 wide: two lanes for the big cars, with room for the curve)
			beam(a - ext, b + ext, 25.2, 1.2, ASPH, Enum.Material.Asphalt, { Parent = sp }, -0.6)
			beam(a, b, 0.35, 0.05, YEL, SP, { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = sp }, 0.03)
			for _, s in ipairs({ -1, 1 }) do
				beam(a + rt * s * 12, b + rt * s * 12, 1.2, 1.7, rgb(196, 194, 188), C, { Parent = sp }, 0.85)
				beam(a + rt * s * 10.8, b + rt * s * 10.8, 0.4, 0.05, WHITE, SP, { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = sp }, 0.03)
			end
			-- radial arm from the core to the ramp every 30 degrees
			if (i - 1) % 6 == 0 and a.Y > 2 then
				local dir = V(a.X - SP_C.X, 0, a.Z - SP_C.Z).Unit
				beam(V(SP_C.X, a.Y - 2.4, SP_C.Z) + dir * CORE, V(a.X, a.Y - 2.4, a.Z) - dir * 9, 2.4, 2, rgb(176, 174, 168), C, { Parent = sp })
			end
			if (i - 1) % 12 == 6 then
				-- lamp on the outer barrier
				local dir = V(a.X - SP_C.X, 0, a.Z - SP_C.Z).Unit
				local q = a + dir * 12
				span(q.X - 0.25, a.Y + 1.7, q.Z - 0.25, q.X + 0.25, a.Y + 9, q.Z + 0.25, STEEL, METAL, { Parent = sp })
				local head = span(q.X - 0.9, a.Y + 9, q.Z - 0.9, q.X + 0.9, a.Y + 9.5, q.Z + 0.9, rgb(255, 190, 110), NEON, { CanCollide = false, CastShadow = false, Parent = sp })
				local l = light(head, rgb(255, 180, 100), 30, 1.8)
				table.insert(nightLights, { l = l, p = head })
			end
		end
		-- the spiral ends on the ground heading west, into the PA
		span(1370, 0, SP_C.Z + SP_R - 12, SP_C.X + 4, 0.3, SP_C.Z + SP_R + 12, ASPH, Enum.Material.Asphalt)
	end

	-- ------------------------------------------------------------ PARADA SOLARIS PA (car meet)
	do
		local x1, z1, x2, z2 = 1110, 1370, 1380, 1530
		span(x1, 0, z1, x2, 0.3, z2, rgb(46, 48, 52), Enum.Material.Asphalt)
		-- bays: 4 rows of 19 (13 x 24), two aisles
		local rows = { { 1374, 1398 }, { 1426, 1450 }, { 1450, 1474 }, { 1502, 1526 } }
		for _, r in ipairs(rows) do
			for i = 0, 19 do
				local x = 1122 + i * 13
				span(x - 0.18, 0.3, r[1], x + 0.18, 0.34, r[2], WHITE, SP, DECAL)
			end
		end
		span(1122, 0.3, 1449.8, 1369, 0.34, 1450.2, YEL, SP, DECAL)
		-- light poles on the middle line
		for x = 1140, 1360, 55 do
			span(x - 0.5, 0.3, 1449.5, x + 0.5, 18, 1450.5, STEEL, METAL)
			for _, s in ipairs({ -1, 1 }) do
				span(x - 0.3, 17.5, 1450 + s * 0.3, x + 0.3, 17.9, 1450 + s * 6, STEEL, METAL)
				local head = span(x - 1.4, 17, 1450 + s * 6 - 1, x + 1.4, 17.5, 1450 + s * 6 + 1, rgb(255, 246, 225), NEON, DECAL)
				local l = light(head, rgb(255, 238, 210), 56, 2.2, "SpotLight")
				l.Face = Enum.NormalId.Bottom
				l.Angle = 120
				table.insert(nightLights, { l = l, p = head })
			end
		end
		-- the rest-area building: shop, food court, vending machines, toilets
		span(1150, 0.3, 1540, 1340, 14, 1580, rgb(236, 234, 228), C)
		span(1158, 0.3, 1539.6, 1330, 10, 1540.2, rgb(150, 200, 225), Enum.Material.Glass, { Transparency = 0.35 })
		span(1146, 14, 1532, 1344, 15.2, 1582, rgb(60, 62, 70), METAL) -- canopy
		local nm = board(1245, 17.5, 1539.4, 70, 5, 0, "PARADA SOLARIS PA • ソラリス PA", rgb(255, 255, 255), rgb(20, 60, 120))
		table.insert(nightLights, { glow = nm })
		for i = 0, 9 do
			local x = 1166 + i * 3
			local vm = span(x - 1.2, 0.3, 1535, x + 1.2, 6.5, 1538, Color3.fromHSV(i / 10, 0.65, 0.9), SP)
			local scr = span(x - 1, 2.5, 1534.9, x + 1, 6, 1535, rgb(240, 246, 255), NEON, DECAL)
			local _ = vm and scr
		end
		board(1312, 7.5, 1539.4, 18, 3, 0, "🚻 BANHEIROS • 🍜 COMIDA", WHITE, rgb(30, 30, 34))
		-- planters with trees and the cars of the meet
		for x = 1130, 1370, 60 do arvore(x, 1362, ({ "sakura", "copa", "ipe", "jacaranda" })[(x / 60) % 4 + 1], 0.9) end
		if ctx.showcase then
			local n = 0
			for ri, r in ipairs(rows) do
				for i = 0, 18 do
					if math.random() < 0.18 and n < 16 then
						n = n + 1
						local cf = CFrame.new(1128.5 + i * 13, 0.3, (r[1] + r[2]) / 2) * CFrame.Angles(0, (ri % 2 == 0) and math.pi or 0, 0)
						local m = ctx.showcase(cf, math.random(1, 1000))
						if m and ctx.Catalogo and ctx.Catalogo.CORES then pcall(ctx.Catalogo.pintar, m, math.random(1, #ctx.Catalogo.CORES)) end
					end
				end
			end
		end
	end

	-- ------------------------------------------------------------ TÓQUIO NEON
	for _, r in ipairs(out.streets) do
		if r[1] == "x" then road(r[2], r[4], r[2], r[5], r[3]) else road(r[4], r[2], r[5], r[2], r[3]) end
	end
	-- block test: keeps buildings off the streets and away from the expressway above
	local function nearWangan(x, z, pad)
		if z < 1125 and math.abs(x - WX) < 22 + pad then return true end
		local d = math.sqrt((x - CUR.x) ^ 2 + (z - CUR.z) ^ 2)
		if x < CUR.x + 2 and z > CUR.z - 2 and math.abs(d - CUR.r) < 22 + pad then return true end
		if z > 1240 - 22 - pad and z < 1240 + 22 + pad and x > CUR.x - 2 then return true end
		return false
	end
	-- areas kept for the crossing towers, the konbini and the red tower
	local RESERVED = { { 850, 1300, 64 }, { 940, 1500, 26 }, { 775, 1515, 24 } }
	local function free(x, z, hw, hd)
		if nearWangan(x, z, math.max(hw, hd)) then return false end
		for _, r in ipairs(RESERVED) do
			if math.abs(x - r[1]) < r[3] + hw and math.abs(z - r[2]) < r[3] + hd then return false end
		end
		for _, r in ipairs(out.streets) do
			if r[1] == "x" and math.abs(x - r[2]) < r[3] / 2 + 1 + hw and z > r[4] - hd and z < r[5] + hd then return false end
			if r[1] == "z" and math.abs(z - r[2]) < r[3] / 2 + 1 + hd and x > r[4] - hw and x < r[5] + hw then return false end
		end
		return true
	end
	out.free = free
	local function pave(x1, z1, x2, z2) span(x1, 0, z1, x2, 0.12, z2, rgb(150, 148, 144), Enum.Material.Pavement, { CastShadow = false }) end
	pave(640, 1052, 1110, 1560)
	-- blocks: x ranges between the north-south streets, z ranges between the east-west streets
	local BX = { { 711, 837 }, { 863, 1059 }, { 1081, 1110 } }
	local BZ = { { 1052, 1139 }, { 1161, 1287 }, { 1313, 1449 }, { 1471, 1560 } }
	local towers = 0
	for _, bx in ipairs(BX) do
		for _, bz in ipairs(BZ) do
			-- tenements along the south and north edges of the block, facing the streets
			for x = bx[1] + 14, bx[2] - 14, 28 do
				local w = 24 + math.random(0, 3)
				if bz[1] > 1060 and free(x, bz[1] + 14, w / 2, 12) then
					tenement(x, bz[1] + 14, w, 22, 28 + math.random(0, 40), -1, { signs = 2, words = JP })
					if math.random() < 0.5 then neonSign(x + (math.random() - 0.5) * w * 0.5, 14 + math.random() * 10, bz[1] + 14 - 11.6, 0, JP[math.random(1, #JP)], Color3.fromHSV(math.random(), 0.75, 1)) end
				end
				if bz[2] < 1560 and free(x, bz[2] - 14, w / 2, 12) then
					tenement(x, bz[2] - 14, w, 22, 28 + math.random(0, 40), 1, { signs = 2, words = JP })
					if math.random() < 0.5 then neonSign(x + (math.random() - 0.5) * w * 0.5, 14 + math.random() * 10, bz[2] - 14 + 11.6, 0, JP[math.random(1, #JP)], Color3.fromHSV(math.random(), 0.75, 1)) end
				end
			end
			-- a glass tower in the middle of bigger blocks
			local cx, cz = (bx[1] + bx[2]) / 2, (bz[1] + bz[2]) / 2
			if bx[2] - bx[1] > 100 and bz[2] - bz[1] > 100 and free(cx, cz, 22, 22) then
				towers = towers + 1
				ctx.tower(cx, cz, 40, 36, 90 + math.random(0, 90), Color3.fromHSV(0.58 + math.random() * 0.06, 0.15, 0.3 + math.random() * 0.2), { billboard = (towers % 2 == 0) and "東京 • TÓQUIO" or nil, antenna = towers % 3 == 0 and 22 or nil })
			end
		end
	end
	-- the scramble crossing at Avenida Shibuya (z = 1300) x Rua 850
	do
		local cx, cz = 850, 1300
		local function stripes(x1, z1, x2, z2, n)
			local a, b = V(x1, 0.235, z1), V(x2, 0.235, z2)
			local len = (b - a).Magnitude
			local cf = CFrame.lookAt((a + b) / 2, b)
			for k = -len / 2 + 1.5, len / 2 - 1.5, 2.2 do
				part({ Size = V(n or 6, 0.22, 1.2), CFrame = cf * CFrame.new(0, 0, k), Color = rgb(240, 240, 240), Material = SP, CanCollide = false, CastShadow = false })
			end
		end
		stripes(cx - 17, cz - 13, cx - 17, cz + 13)
		stripes(cx + 17, cz - 13, cx + 17, cz + 13)
		stripes(cx - 13, cz - 17, cx + 13, cz - 17)
		stripes(cx - 13, cz + 17, cx + 13, cz + 17)
		stripes(cx - 11, cz - 11, cx + 11, cz + 11, 4)
		stripes(cx - 11, cz + 11, cx + 11, cz - 11, 4)
		local function trafficLight(x, z, ry, group)
			span(x - 0.25, 0, z - 0.25, x + 0.25, 10, z + 0.25, rgb(40, 40, 44), METAL)
			local box = part({ Name = "Semaforo", Size = V(1.4, 4, 1.2), CFrame = CFrame.new(x, 11.5, z) * CFrame.Angles(0, ry, 0), Color = rgb(30, 30, 32), Material = METAL })
			box:SetAttribute("Grupo", group)
			for _, c in ipairs({ { "Vermelho", rgb(255, 40, 40), 1.2 }, { "Amarelo", rgb(255, 180, 20), 0 }, { "Verde", rgb(40, 255, 110), -1.2 } }) do
				local l = part({ Name = c[1], Shape = Enum.PartType.Ball, Size = V(0.9, 0.9, 0.9), CFrame = box.CFrame * CFrame.new(0, c[3], -0.6), Color = c[2], Material = NEON, Transparency = 0.7, CanCollide = false, CastShadow = false })
				l.Parent = box
			end
		end
		trafficLight(cx - 15, cz - 15, math.rad(180), "A")
		trafficLight(cx + 15, cz + 15, 0, "A")
		trafficLight(cx + 15, cz - 15, math.rad(90), "B")
		trafficLight(cx - 15, cz + 15, math.rad(-90), "B")
		-- corner towers with giant screens facing the crossing
		local SCREENS = { { "PORTO SOLARIS", rgb(255, 60, 140) }, { "東京 TÓQUIO", rgb(60, 200, 255) }, { "JDM • 走り屋", rgb(255, 180, 40) }, { "CAR MEET 🚗", rgb(140, 90, 255) } }
		for i, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local tx, tz = cx + c[1] * 40, cz + c[2] * 40
			if free(tx, tz, 20, 20) or true then
				span(tx - 20, 0, tz - 20, tx + 20, 70 + i * 12, tz + 20, rgb(40, 44, 54), Enum.Material.Glass, { Reflectance = 0.25 })
				span(tx - 21, 0, tz - 21, tx + 21, 9, tz + 21, rgb(230, 225, 215), C)
				local scr = part({ Size = V(30, 16, 0.6), CFrame = CFrame.new(tx - c[1] * 20.6, 40, tz) * CFrame.Angles(0, math.rad(90), 0), Color = SCREENS[i][2], Material = NEON, CastShadow = false, CanCollide = false })
				sign(scr, SCREENS[i][1], rgb(255, 255, 255))
				local scr2 = part({ Size = V(30, 12, 0.6), CFrame = CFrame.new(tx, 30, tz - c[2] * 20.6), Color = rgb(12, 12, 16), Material = SP, CastShadow = false, CanCollide = false })
				sign(scr2, SCREENS[(i % 4) + 1][1], SCREENS[(i % 4) + 1][2])
				table.insert(nightLights, { glow = scr2 })
			end
		end
	end
	-- the red lattice tower ("Torre Solaris")
	do
		local tw = grupo("TorreSolaris", Enum.ModelStreamingMode.Persistent)
		local tx, tz = 775, 1515
		local RED, WH = rgb(230, 70, 40), rgb(245, 245, 240)
		local H = 190
		local function halfW(y) return 16 * (1 - y / H) ^ 1.3 + 1.6 end
		for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			for k = 0, 9 do
				local y1, y2 = k * H / 10, (k + 1) * H / 10
				beam(V(tx + c[1] * halfW(y1), y1, tz + c[2] * halfW(y1)), V(tx + c[1] * halfW(y2), y2, tz + c[2] * halfW(y2)), 1.4, 1.4, k % 2 == 0 and RED or WH, METAL, { Parent = tw })
			end
		end
		for k = 1, 9 do
			local y = k * H / 10
			local w = halfW(y)
			span(tx - w, y - 0.6, tz - w, tx + w, y + 0.6, tz - w + 0.8, k % 2 == 0 and RED or WH, METAL, { Parent = tw })
			span(tx - w, y - 0.6, tz + w - 0.8, tx + w, y + 0.6, tz + w, k % 2 == 0 and RED or WH, METAL, { Parent = tw })
			span(tx - w, y - 0.6, tz - w, tx - w + 0.8, y + 0.6, tz + w, k % 2 == 0 and RED or WH, METAL, { Parent = tw })
			span(tx + w - 0.8, y - 0.6, tz - w, tx + w, y + 0.6, tz + w, k % 2 == 0 and RED or WH, METAL, { Parent = tw })
		end
		local deckY = H * 0.45
		span(tx - halfW(deckY) - 2, deckY, tz - halfW(deckY) - 2, tx + halfW(deckY) + 2, deckY + 7, tz + halfW(deckY) + 2, rgb(60, 70, 90), Enum.Material.Glass, { Reflectance = 0.3, Parent = tw })
		span(tx - 0.6, H, tz - 0.6, tx + 0.6, H + 30, tz + 0.6, RED, METAL, { Parent = tw })
		local tip = part({ Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(tx, H + 31, tz), Color = rgb(255, 40, 40), Material = NEON, Parent = tw })
		light(tip, rgb(255, 40, 40), 40, 2)
		local glowBand = span(tx - halfW(deckY) - 2.1, deckY + 2.5, tz - halfW(deckY) - 2.1, tx + halfW(deckY) + 2.1, deckY + 3.5, tz + halfW(deckY) + 2.1, rgb(255, 150, 60), METAL, { Parent = tw, CastShadow = false })
		table.insert(nightLights, { glow = glowBand })
	end
	-- konbini, vending machines, utility poles with wires
	do
		local kx, kz = 940, 1500
		if free(kx, kz, 16, 10) then
			span(kx - 16, 0, kz - 10, kx + 16, 10, kz + 10, rgb(246, 246, 244), C)
			span(kx - 14, 0.2, kz - 10.2, kx + 14, 8, kz - 10, rgb(170, 210, 230), Enum.Material.Glass, { Transparency = 0.35 })
			for i, col in ipairs({ rgb(40, 160, 90), rgb(250, 140, 30), rgb(40, 110, 200) }) do
				span(kx - 16.1, 8 + i * 0.5, kz - 10.3, kx + 16.1, 8.5 + i * 0.5, kz - 10.1, col, SP)
			end
			local s = board(kx, 12, kz - 10.6, 24, 3, 0, "SOLARIS MART • 24H", WHITE, rgb(20, 140, 80))
			table.insert(nightLights, { glow = s })
		end
		for i = 0, 3 do
			local x = kx + 18 + i * 2.8
			span(x - 1.2, 0.12, kz - 10, x + 1.2, 6.5, kz - 7, Color3.fromHSV(i / 4, 0.6, 0.9), SP)
			span(x - 1, 2.6, kz - 10.1, x + 1, 6, kz - 10, rgb(240, 246, 255), NEON, DECAL)
		end
		-- utility poles with three wires along the Rua 700
		local prev = nil
		for z = 1080, 1550, 30 do
			if math.abs(z - 1150) > 15 and math.abs(z - 1300) > 17 and math.abs(z - 1460) > 15 then
				local x = 700 - 14
				column(x, z, 0, 22, 1.1, rgb(150, 146, 138))
				span(x - 3.5, 19.5, z - 0.2, x + 3.5, 19.9, z + 0.2, rgb(80, 80, 84), METAL)
				span(x - 0.8, 14, z - 0.8, x + 0.8, 16.5, z + 0.8, rgb(120, 125, 130), METAL)
				if prev then
					for _, dx in ipairs({ -3, 0, 3 }) do
						beam(V(prev.X + dx, 19.9, prev.Z), V(x + dx, 19.9, z), 0.12, 0.12, rgb(20, 20, 20), SP, { CanCollide = false, CastShadow = false })
					end
				end
				prev = V(x, 0, z)
			else
				prev = nil
			end
		end
	end
	-- street trees (cherry trees) along the Avenida Shibuya sidewalks
	for x = 660, 1100, 30 do
		for _, s in ipairs({ -1, 1 }) do
			if free(x, 1300 + s * 17, 3, 3) and math.abs(x - 850) > 40 and math.abs(x - 700) > 16 and math.abs(x - 1070) > 16 then arvore(x, 1300 + s * 17.5, "sakura", 0.8) end
		end
	end

	-- ------------------------------------------------------------ traffic: Wangan loop, Tóquio loop, pedestrians
	local tr = ctx.trafego
	if tr then
		-- explicit lane loop (keep left): forward along the centre line, U-turn, back on the other side
		local function laneLoop(pts, o)
			local function offs(list, sgn)
				local res = {}
				for i = 1, #list do
					local a, b = list[math.max(1, i - 1)], list[math.min(#list, i + 1)]
					local d = V(b.X - a.X, 0, b.Z - a.Z)
					if d.Magnitude < 0.01 then d = V(0, 0, 1) end
					d = d.Unit
					local left = V(d.Z, 0, -d.X)
					table.insert(res, list[i] + left * o * sgn)
				end
				return res
			end
			local fw = offs(pts, 1)
			local rev = {}
			for i = #pts, 1, -1 do table.insert(rev, pts[i]) end
			local bw = offs(rev, 1)
			local s = {}
			local function addP(p) table.insert(s, string.format("%.1f,%.1f,%.2f", p.X, p.Z, p.Y - 0.2)) end
			for _, p in ipairs(fw) do addP(p) end
			for _, p in ipairs(bw) do addP(p) end
			return table.concat(s, ";")
		end
		local centre = { V(WX, 0.2, 272) }
		for _, p in ipairs(path) do table.insert(centre, p) end
		table.insert(centre, east2)
		for i = 2, #spiral do table.insert(centre, spiral[i]) end
		table.insert(centre, V(1395, 0.2, SP_C.Z + SP_R))
		local KINDS = { "Taxi", "Carro", "Carro", "Onibus", "Carro", "Taxi", "Microonibus", "Carro" }
		local SPEED = { Taxi = 60, Carro = 66, Onibus = 40, Microonibus = 50 }
		for i, k in ipairs(KINDS) do
			local m = tr.spawnKind(k)
			-- (the spiral is 18 wide: the outer lanes stay on the straight parts only for small vehicles)
			m:SetAttribute("Rota", laneLoop(centre, 5))
			m:SetAttribute("Vel", SPEED[k] or 55)
			m:SetAttribute("Fase", (i - 1) / #KINDS)
			m:SetAttribute("Faixa", 0)
			m:SetAttribute("Y", 0)
			m:SetAttribute("VaiVem", false)
			m:PivotTo(CFrame.new(WX + 5, 0, 300))
			m.Parent = tr.folder
		end
		local loop = { { 700, 1150 }, { 1070, 1150 }, { 1070, 1460 }, { 700, 1460 } }
		for i, k in ipairs({ "Taxi", "Carro", "Taxi", "Microonibus", "Carro", "Taxi" }) do
			tr.route(tr.spawnKind(k), loop, (SPEED[k] or 55) - 14, { fase = (i - 1) / 6, faixa = 6 })
		end
		for i = 1, 8 do
			local m = tr.vehicle("Pedestre")
			local z = 1300 + (i % 2 == 0 and 14.6 or -14.6) -- (between the kerb and the shop fronts)
			tr.route(m, { { 660, z }, { 1060, z } }, 4.5 + math.random() * 2.5, { fase = i / 8, vaivem = true })
			m:SetAttribute("Anda", true)
		end
		for i = 1, 6 do
			local m = tr.vehicle("Pedestre")
			tr.route(m, tr.circle(850, 1300, 12 + (i % 3) * 2, 12 + (i % 3) * 2, 12), 4 + math.random() * 1.5, { fase = i / 6 })
			m:SetAttribute("Anda", true)
		end
	end

	return out
end
