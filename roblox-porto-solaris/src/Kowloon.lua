-- MapaKowloon (ModuleScript under the server script): the second map, across the harbour.
-- PONTE SOLARIS: a red suspension bridge (two 124-stud towers, main cables with lights,
-- hangers, 4 lanes, lamps) from the beach boulevard (x = -700, z = 283) to the Kowloon shore.
-- ILHA KOWLOON (x -1300..-100, z 1030..1680): Avenida Nathan, waterfront road and a street
-- grid; Estacionamento Kowloon (src/Estacionamento.lua), the Rua do Mercado with neon
-- tenements and a basketball court, Parque Kowloon (lake, flowering trees, pavilion,
-- fountains), Praça Neon (giant screens, fountain), temple on the hill, residential towers,
-- hills around. Traffic crosses the bridge (3D routes animated by the Cidade LocalScript).

return function(ctx)
	local part, sign, light, nightLights, V, rgb, T = ctx.part, ctx.sign, ctx.light, ctx.nightLights, ctx.V, ctx.rgb, ctx.T
	local road, lamp, palm, arvore = ctx.road, ctx.lamp, ctx.palm, ctx.arvore
	local tower, tenement, CANTONESE = ctx.tower, ctx.tenement, ctx.CANTONESE
	local SP, NEON, C = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Concrete
	local DECAL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	local BX = -700

	local function span(x1, y1, z1, x2, y2, z2, col, mat, extra)
		local t = { Size = V(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)), Position = V((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), Color = col, Material = mat or C }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	-- a box from a to b (its length along the line), yoff along the up vector of that frame
	local function beam(a, b, sx, sy, col, mat, extra, yoff)
		local t = { Size = V(sx, sy, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, yoff or 0, 0), Color = col, Material = mat or C }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	local function column(x, z, y1, y2, d, col, mat)
		return part({ Shape = Enum.PartType.Cylinder, Size = V(y2 - y1, d, d), CFrame = CFrame.new(x, (y1 + y2) / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or C })
	end

	-- ------------------------------------------------------------ land
	ctx.fill(-700, -5.2, 1400, 1400, 8, 760, Enum.Material.Grass) -- x -1400..0, z 1020..1780 (top y = -1.2, like the city)

	-- ------------------------------------------------------------ PONTE SOLARIS
	-- road surface height along the bridge (z): ramp up, flat deck, ramp down
	local Z0, Z1, Z2, Z3, DECKY = 286, 466, 846, 1030, 18.2
	local function yRoad(z)
		if z <= Z0 or z >= Z3 then return 0.2 end
		if z < Z1 then return 0.2 + (DECKY - 0.2) * (z - Z0) / (Z1 - Z0) end
		if z <= Z2 then return DECKY end
		return DECKY - (DECKY - 0.2) * (z - Z2) / (Z3 - Z2)
	end
	local RED, RED2, ASPH, STEEL = rgb(196, 58, 44), rgb(160, 44, 34), rgb(50, 52, 56), rgb(70, 72, 78)
	local WHITE, YEL = rgb(238, 238, 232), rgb(245, 205, 60)
	-- link to the boulevard
	span(BX - 22, 0, 281, BX + 22, 0.2, Z0 + 0.5, ASPH, Enum.Material.Asphalt)
	local function deck(zA, zB)
		local yA, yB = yRoad(zA), yRoad(zB)
		local a, b = V(BX, yA, zA), V(BX, yB, zB)
		beam(a, b + (b - a).Unit * 0.6, 44, 1.2, ASPH, Enum.Material.Asphalt, nil, -0.6)
		beam(a, b, 36, 3.2, RED, Enum.Material.Metal, nil, -2.8) -- box girder
		local len = (b - a).Magnitude
		local function line(x, w, col, dash)
			local pa, pb = V(BX + x, yA, zA), V(BX + x, yB, zB)
			if not dash then
				beam(pa, pb, w, 0.05, col, SP, DECAL, 0.03)
			else
				local n = math.floor(len / 14)
				for i = 0, n - 1 do
					local t1, t2 = (i * 14 + 4) / len, (i * 14 + 10) / len
					beam(pa:Lerp(pb, t1), pa:Lerp(pb, t2), w, 0.05, col, SP, DECAL, 0.03)
				end
			end
		end
		line(-0.5, 0.35, YEL) line(0.5, 0.35, YEL)
		line(-9.5, 0.35, WHITE, true) line(9.5, 0.35, WHITE, true)
		line(-18, 0.45, WHITE) line(18, 0.45, WHITE)
		for _, s in ipairs({ -1, 1 }) do
			beam(V(BX + s * 19.6, yA, zA), V(BX + s * 19.6, yB, zB), 1.2, 1.7, rgb(190, 188, 182), C, nil, 0.85) -- concrete barrier
			beam(V(BX + s * 21.4, yA, zA), V(BX + s * 21.4, yB, zB), 0.25, 0.25, STEEL, Enum.Material.Metal, nil, 3.4) -- handrail
			beam(V(BX + s * 21.4, yA, zA), V(BX + s * 21.4, yB, zB), 0.15, 0.15, STEEL, Enum.Material.Metal, nil, 2.0)
			beam(V(BX + s * 22.1, yA, zA), V(BX + s * 22.1, yB, zB), 0.5, 1.6, RED2, Enum.Material.Metal, nil, -0.3) -- fascia
		end
		for z = zA + 6, zB - 1, 12 do
			for _, s in ipairs({ -1, 1 }) do span(BX + s * 21.4 - 0.12, yRoad(z), z - 0.12, BX + s * 21.4 + 0.12, yRoad(z) + 3.4, z + 0.12, STEEL, Enum.Material.Metal) end
		end
	end
	deck(Z0, Z1)
	deck(Z1, Z2)
	deck(Z2, Z3)
	-- piers under the approach ramps (over the beach, the water and the Kowloon quay)
	local function pier(z)
		local y = yRoad(z) - 4.4
		local base = (z > 360 and z < 950) and -13 or -2
		if y - base < 1 then return end
		for _, s in ipairs({ -1, 1 }) do column(BX + s * 11, z, base, y, 4.2, rgb(186, 184, 178)) end
		span(BX - 17, y - 1.6, z - 2.2, BX + 17, y + 0.2, z + 2.2, rgb(176, 174, 168))
	end
	for z = 310, 450, 35 do pier(z) end
	for z = 870, 1010, 35 do pier(z) end
	-- towers
	local TW = { 560, 752 }
	local TOP = 112
	for _, tz in ipairs(TW) do
		span(BX - 32, -14, tz - 9, BX + 32, -0.3, tz + 9, rgb(150, 148, 142)) -- pile cap
		for _, s in ipairs({ -1, 1 }) do
			span(BX + s * 23 - 2.6, -0.3, tz - 3.2, BX + s * 23 + 2.6, TOP, tz + 3.2, RED, Enum.Material.Metal)
			span(BX + s * 23 - 3.0, TOP, tz - 3.6, BX + s * 23 + 3.0, TOP + 2, tz + 3.6, RED2, Enum.Material.Metal) -- saddle
			local beacon = part({ Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Position = V(BX + s * 23, TOP + 3, tz), Color = rgb(255, 40, 40), Material = NEON })
			light(beacon, rgb(255, 40, 40), 30, 2)
		end
		span(BX - 25.6, DECKY - 6.5, tz - 3, BX + 25.6, DECKY - 3.6, tz + 3, RED2, Enum.Material.Metal) -- deck support
		local portal = span(BX - 25.6, 62, tz - 3, BX + 25.6, 68, tz + 3, RED, Enum.Material.Metal)
		sign(portal, "PONTE SOLARIS", rgb(255, 255, 255))
		span(BX - 25.6, TOP - 8, tz - 3, BX + 25.6, TOP - 3, tz + 3, RED, Enum.Material.Metal)
		-- X bracing between the portal and the top
		for _, s in ipairs({ -1, 1 }) do
			beam(V(BX - 20.4, 68, tz), V(BX + 20.4, TOP - 8, tz), 1.2, 1.2, RED2, Enum.Material.Metal)
			beam(V(BX + 20.4 * s, 68, tz), V(BX - 20.4 * s, TOP - 8, tz), 1.2, 1.2, RED2, Enum.Material.Metal)
		end
	end
	-- anchorages at both ends of the suspended part
	for _, az in ipairs({ Z1, Z2 }) do
		span(BX - 18, -14, az - 10, BX + 18, DECKY - 4.4, az + 10, rgb(170, 168, 162))
		-- (cable anchor blocks outside the barriers: x 20.5..28 from the axis)
		for _, s in ipairs({ -1, 1 }) do span(BX + s * 20.5, -14, az - 10, BX + s * 28, DECKY + 5, az + 10, rgb(170, 168, 162)) end
	end
	-- main cables: parabola between the towers, sagging side spans to the anchorages
	local function cableY(z)
		if z < TW[1] then
			local t = (z - Z1) / (TW[1] - Z1)
			return (DECKY + 5) + (TOP + 1 - DECKY - 5) * t - 7 * 4 * t * (1 - t)
		elseif z > TW[2] then
			local t = (z - TW[2]) / (Z2 - TW[2])
			return (TOP + 1) + (DECKY + 5 - TOP - 1) * t - 7 * 4 * t * (1 - t)
		end
		local mid, half = (TW[1] + TW[2]) / 2, (TW[2] - TW[1]) / 2
		local u = (z - mid) / half
		return (DECKY + 6) + (TOP + 1 - DECKY - 6) * u * u
	end
	local zs = {}
	for z = Z1, TW[1], 13.4 do table.insert(zs, z) end
	for z = TW[1], TW[2], 12 do table.insert(zs, z) end
	for z = TW[2], Z2, 13.4 do table.insert(zs, z) end
	table.sort(zs)
	for _, s in ipairs({ -1, 1 }) do
		local x = BX + s * 22
		for i = 1, #zs - 1 do
			if zs[i + 1] - zs[i] > 1 then
				local seg = beam(V(x, cableY(zs[i]), zs[i]), V(x, cableY(zs[i + 1]), zs[i + 1]), 1.3, 1.3, rgb(214, 70, 52), Enum.Material.Metal, { CastShadow = false })
				table.insert(nightLights, { glow = seg }) -- the cables light up at night
			end
		end
		for z = Z1 + 12, Z2 - 12, 12 do
			if math.abs(z - TW[1]) > 5 and math.abs(z - TW[2]) > 5 then
				local y2 = cableY(z)
				span(x - 0.15, DECKY + 0.4, z - 0.15, x + 0.15, y2, z + 0.15, RED2, Enum.Material.Metal, { CastShadow = false, CanCollide = false })
			end
		end
	end
	-- lamps on the deck (on the barriers, light towards the lanes)
	for z = 300, 1020, 60 do
		for _, s in ipairs({ -1, 1 }) do
			local y = yRoad(z)
			span(BX + s * 19.6 - 0.3, y + 1.7, z - 0.3, BX + s * 19.6 + 0.3, y + 13, z + 0.3, STEEL, Enum.Material.Metal)
			span(math.min(BX + s * 19.6, BX + s * 15) - 0.2, y + 12.8, z - 0.2, math.max(BX + s * 19.6, BX + s * 15) + 0.2, y + 13.2, z + 0.2, STEEL, Enum.Material.Metal)
			local head = span(BX + s * 15 - 1.4, y + 12.4, z - 0.8, BX + s * 15 + 1.4, y + 12.8, z + 0.8, rgb(255, 240, 200), NEON, DECAL)
			local l = light(head, rgb(255, 214, 160), 44, 2.2, "SpotLight")
			l.Face = Enum.NormalId.Bottom
			l.Angle = 110
			table.insert(nightLights, { l = l, p = head })
		end
	end
	-- gantry signs at both ends
	local function gantry(z, text)
		local y = yRoad(z)
		for _, s in ipairs({ -1, 1 }) do span(BX + s * 21 - 0.5, y, z - 0.5, BX + s * 21 + 0.5, y + 15, z + 0.5, STEEL, Enum.Material.Metal) end
		span(BX - 21.5, y + 14, z - 0.4, BX + 21.5, y + 15, z + 0.4, STEEL, Enum.Material.Metal)
		local b = span(BX - 16, y + 9.6, z - 0.3, BX + 16, y + 14, z + 0.3, rgb(20, 110, 60), SP)
		sign(b, text, rgb(255, 255, 255))
	end
	gantry(300, "PONTE SOLARIS ➜ ILHA KOWLOON")
	gantry(1012, "BEM-VINDO A KOWLOON 九龍")

	task.wait()
	-- ------------------------------------------------------------ KOWLOON: streets
	road(BX, Z3, BX, 1680, 28) -- Avenida Nathan
	road(-1300, 1066, -100, 1066, 22) -- Avenida do Cais (waterfront)
	road(-1300, 1300, -100, 1300, 24)
	road(-1300, 1500, -100, 1500, 24)
	road(-1300, 1680, -100, 1680, 24)
	road(-1300, 1066, -1300, 1680, 24)
	road(-100, 1066, -100, 1680, 24)
	-- sidewalks and street lamps along the Avenida Nathan
	-- (sidewalks stop at the cross streets: z 1055..1077, 1288..1312, 1488..1512)
	local CROSS = { { 1053, 1079 }, { 1286, 1314 }, { 1486, 1514 }, { 1666, 1694 } }
	local function onCross(z, pad)
		for _, c in ipairs(CROSS) do if z > c[1] - (pad or 0) and z < c[2] + (pad or 0) then return true end end
		return false
	end
	for _, s in ipairs({ -1, 1 }) do
		for _, seg in ipairs({ { 1079, 1286 }, { 1314, 1486 }, { 1514, 1666 } }) do
			span(BX + s * 18 - 2.5, 0, seg[1], BX + s * 18 + 2.5, 0.35, seg[2], rgb(196, 192, 184), C)
		end
	end
	for z = 1090, 1660, 50 do
		if not onCross(z, 4) then
			lamp(BX + 16, z, math.rad(90))
			lamp(BX - 16, z, math.rad(-90))
		end
	end
	for x = -1270, -130, 60 do
		if math.abs(x - BX) > 30 then
			lamp(x, 1081, 0)
			lamp(x, 1316, 0)
		end
	end
	-- waterfront promenade with palms between the quay and the Avenida do Cais (open where the avenue starts)
	span(-1300, 0, 1031, BX - 16, 0.3, 1053, rgb(214, 200, 176), Enum.Material.Pavement)
	span(BX + 16, 0, 1031, -100, 0.3, 1053, rgb(214, 200, 176), Enum.Material.Pavement)
	for x = -1280, -120, 48 do
		if math.abs(x - BX) > 30 then palm(x, 1042) end
	end

	task.wait()
	-- ------------------------------------------------------------ city blocks
	local function pave(x1, z1, x2, z2, col)
		span(x1, 0, z1, x2, 0.12, z2, col or rgb(150, 148, 144), Enum.Material.Pavement, { CastShadow = false })
	end
	-- (1) SW: waterfront towers and tenements
	pave(-1288, 1077, -714, 1288)
	for i, x in ipairs({ -1245, -1170, -1095, -1020, -945, -870, -790 }) do
		local h = 90 + math.random(0, 110)
		local col = Color3.fromHSV(0.55 + math.random() * 0.08, 0.15 + math.random() * 0.2, 0.3 + math.random() * 0.25)
		tower(x, 1125, 40, 34, h, col, { billboard = (i % 3 == 0) and "KOWLOON" or nil, helipad = i == 4, antenna = (i == 2 or i == 6) and 26 or nil })
	end
	for x = -1250, -760, 44 do
		tenement(x, 1250, 38, 26, 40 + math.random(0, 30), 1, { signs = 2, words = CANTONESE })
	end

	task.wait()
	-- (2) Estacionamento Kowloon + forecourt
	pave(-686, 1077, -420, 1090, rgb(120, 120, 120))
	local garage = nil
	if ctx.estacionamento then
		garage = ctx.estacionamento(ctx, CFrame.new(-640, 0, 1090))
	end
	-- (2b) Rua do Mercado: neon tenements, a basketball court and market stalls
	pave(-420, 1077, -112, 1288)
	for x = -400, -130, 40 do
		tenement(x, 1102, 36, 22, 36 + math.random(0, 26), -1, { signs = 3, words = CANTONESE })
		tenement(x, 1265, 36, 22, 36 + math.random(0, 26), 1, { signs = 3, words = CANTONESE })
	end
	do
		-- basketball court (Hong Kong style, green with fences)
		local cx, cz = -330, 1185
		span(cx - 30, 0.12, cz - 18, cx + 30, 0.3, cz + 18, rgb(40, 120, 80), SP)
		span(cx - 0.2, 0.3, cz - 16, cx + 0.2, 0.34, cz + 16, WHITE, SP, DECAL)
		span(cx - 28, 0.3, cz - 16.2, cx + 28, 0.34, cz - 15.8, WHITE, SP, DECAL)
		span(cx - 28, 0.3, cz + 15.8, cx + 28, 0.34, cz + 16.2, WHITE, SP, DECAL)
		for _, s in ipairs({ -1, 1 }) do
			span(cx + s * 27.6, 0.3, cz - 16, cx + s * 28, 0.34, cz + 16, WHITE, SP, DECAL)
			span(cx + s * 29 - 0.3, 0.3, cz - 0.3, cx + s * 29 + 0.3, 11, cz + 0.3, STEEL, Enum.Material.Metal)
			span(cx + s * 27.6 - 0.15, 9, cz - 3, cx + s * 27.6 + 0.15, 12.5, cz + 3, WHITE, Enum.Material.Glass, { Transparency = 0.3 })
			span(cx + s * 28.2, 10.5, cz - 0.15, cx + s * 29, 10.8, cz + 0.15, STEEL, Enum.Material.Metal)
			part({ Shape = Enum.PartType.Cylinder, Size = V(0.2, 2.2, 2.2), CFrame = CFrame.new(cx + s * 26.6, 9.6, cz) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(240, 100, 30), Material = Enum.Material.Metal, CanCollide = false })
			-- fences
			span(cx - 32, 0.3, cz + s * 20 - 0.1, cx + 32, 10, cz + s * 20 + 0.1, rgb(60, 90, 70), Enum.Material.DiamondPlate, { Transparency = 0.55 })
		end
		-- market stalls with lanterns along the court
		for x = -395, -140, 16 do
			if math.abs(x - cx) > 36 then
				local col = Color3.fromHSV(math.random(), 0.6, 0.9)
				span(x - 6, 0.12, 1180, x + 6, 3.4, 1188, rgb(150, 120, 90), Enum.Material.WoodPlanks)
				span(x - 6.6, 7, 1179, x + 6.6, 7.4, 1189, col, Enum.Material.Fabric)
				for _, s in ipairs({ -1, 1 }) do span(x + s * 6 - 0.2, 0.12, 1179.4, x + s * 6 + 0.2, 7, 1179.8, STEEL, Enum.Material.Metal) end
				local lan = part({ Shape = Enum.PartType.Ball, Size = V(1.4, 1.4, 1.4), Position = V(x, 6.2, 1179), Color = rgb(255, 60, 40), Material = NEON, CanCollide = false })
				table.insert(nightLights, { glow = lan })
			end
		end
	end

	task.wait()
	-- (3) PARQUE KOWLOON: lake, flowering trees, pavilion, paths, fountains
	do
		local x1, z1, x2, z2 = -1288, 1312, -714, 1488
		local cx, cz = (x1 + x2) / 2, (z1 + z2) / 2
		-- lake (terrain water in a hollow)
		local lx, lz = cx - 60, cz
		T:FillBlock(CFrame.new(lx, -2, lz), V(160, 6, 90), Enum.Material.Air)
		T:FillBlock(CFrame.new(lx, -6, lz), V(160, 2, 90), Enum.Material.Mud)
		T:FillBlock(CFrame.new(lx, -3.2, lz), V(156, 3.6, 86), Enum.Material.Water)
		-- stone edge and a red zig-zag bridge across the lake
		for _, s in ipairs({ -1, 1 }) do
			span(lx - 80, -1.4, lz + s * 44 - 1, lx + 80, 0.4, lz + s * 44 + 1, rgb(170, 160, 140), Enum.Material.Slate)
			span(lx + s * 79 - 1, -1.4, lz - 44, lx + s * 79 + 1, 0.4, lz + 44, rgb(170, 160, 140), Enum.Material.Slate)
		end
		local zig = { V(lx - 20, 1, lz - 44), V(lx - 6, 1, lz - 22), V(lx - 16, 1, lz), V(lx - 2, 1, lz + 22), V(lx - 12, 1, lz + 44) }
		for i = 1, #zig - 1 do
			beam(zig[i], zig[i + 1], 6, 0.6, rgb(150, 110, 80), Enum.Material.WoodPlanks)
			for _, s in ipairs({ -1, 1 }) do beam(zig[i], zig[i + 1], 0.3, 0.3, rgb(200, 40, 40), SP, nil, 2.4):PivotTo(CFrame.lookAt((zig[i] + zig[i + 1]) / 2, zig[i + 1]) * CFrame.new(s * 2.8, 2.4, 0)) end
		end
		-- pavilion (red columns, green roof) on the island side
		local px, pz = lx + 100, lz
		span(px - 14, 0.12, pz - 14, px + 14, 1.2, pz + 14, rgb(200, 190, 170), Enum.Material.Marble)
		for _, a in ipairs({ { -10, -10 }, { 10, -10 }, { -10, 10 }, { 10, 10 } }) do
			column(px + a[1], pz + a[2], 1.2, 11, 1.4, rgb(190, 30, 30), SP)
		end
		span(px - 14, 11, pz - 14, px + 14, 12.4, pz + 14, rgb(40, 110, 80), Enum.Material.Slate)
		span(px - 10, 12.4, pz - 10, px + 10, 14.6, pz + 10, rgb(40, 110, 80), Enum.Material.Slate)
		span(px - 5, 14.6, pz - 5, px + 5, 16.4, pz + 5, rgb(40, 110, 80), Enum.Material.Slate)
		part({ Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(px, 17.4, pz), Color = rgb(230, 180, 60), Material = Enum.Material.Metal })
		-- paths
		-- (attribute NoPave: the paving pass leaves the lawn and the lake around these paths alone)
		span(x1 + 6, 0, cz - 3, lx - 82, 0.25, cz + 3, rgb(210, 196, 170), Enum.Material.Pavement):SetAttribute("NoPave", true)
		span(lx + 82, 0, cz - 3, x2 - 6, 0.25, cz + 3, rgb(210, 196, 170), Enum.Material.Pavement):SetAttribute("NoPave", true)
		span(px - 3, 0, z1 + 6, px + 3, 0.25, z2 - 6, rgb(210, 196, 170), Enum.Material.Pavement):SetAttribute("NoPave", true)
		-- fountains (water jets)
		for _, f in ipairs({ { px + 60, cz }, { px, z1 + 30 } }) do
			local basin = part({ Shape = Enum.PartType.Cylinder, Size = V(1.4, 16, 16), CFrame = CFrame.new(f[1], 0.7, f[2]) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(200, 196, 188), Material = Enum.Material.Marble })
			local water = part({ Shape = Enum.PartType.Cylinder, Size = V(0.2, 14.4, 14.4), CFrame = CFrame.new(f[1], 1.35, f[2]) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(70, 150, 190), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
			local jet = span(f[1] - 0.6, 1.4, f[2] - 0.6, f[1] + 0.6, 2.6, f[2] + 0.6, rgb(200, 196, 188), Enum.Material.Marble)
			local att = Instance.new("Attachment")
			att.Position = V(0, 0.6, 0)
			att.Parent = jet
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "Chafariz"
			pe.Color = ColorSequence.new(rgb(220, 240, 255))
			pe.LightEmission = 0.3
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.4) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
			pe.Speed = NumberRange.new(22, 26)
			pe.SpreadAngle = Vector2.new(6, 6)
			pe.Acceleration = V(0, -40, 0)
			pe.Lifetime = NumberRange.new(1.1, 1.3)
			pe.Rate = 70
			pe.Parent = att
			local _ = basin and water
		end
		-- beautiful trees: avenues of ipê, jacarandá and cherry trees, broadleaf groups, pines at the back
		local KINDS = { "ipe", "jacaranda", "sakura", "copa", "copa" }
		for x = x1 + 14, x2 - 14, 22 do
			if math.abs(x - lx) > 88 then
				arvore(x, cz - 14, KINDS[(math.floor(x / 22) % 3) + 1], 1.1)
				arvore(x, cz + 14, KINDS[((math.floor(x / 22) + 1) % 3) + 1], 1.1)
			end
		end
		for _ = 1, 40 do
			local x, z = math.random(x1 + 10, x2 - 10), math.random(z1 + 10, z2 - 10)
			local inLake = math.abs(x - lx) < 90 and math.abs(z - lz) < 52
			local nearPath = math.abs(z - cz) < 22 or math.abs(x - px) < 18
			if not inLake and not nearPath then arvore(x, z, KINDS[math.random(1, #KINDS)]) end
		end
		for x = x1 + 10, x2 - 10, 26 do arvore(x, z2 - 6, "pinheiro") end
		-- benches and lamps along the main path
		for x = x1 + 30, x2 - 30, 40 do
			if math.abs(x - lx) >= 92 then -- (not over the lake)
				for _, s in ipairs({ -1, 1 }) do
					span(x - 2.5, 1.2, cz + s * 5 - 0.7, x + 2.5, 1.5, cz + s * 5 + 0.7, rgb(140, 95, 60), Enum.Material.WoodPlanks)
					span(x - 0.15, 0, cz + s * 5 - 0.15, x + 0.15, 1.2, cz + s * 5 + 0.15, STEEL, Enum.Material.Metal)
				end
				span(x + 10 - 0.25, 0, cz + 4.2, x + 10 + 0.25, 9, cz + 4.7, rgb(30, 32, 36), Enum.Material.Metal)
				local globe = part({ Shape = Enum.PartType.Ball, Size = V(1.8, 1.8, 1.8), Position = V(x + 10, 9.6, cz + 4.45), Color = rgb(255, 236, 190), Material = NEON })
				local l = light(globe, rgb(255, 220, 170), 28, 1.6)
				table.insert(nightLights, { l = l, p = globe })
			end
		end
		local gate = span(x2 - 3, 0, cz - 9, x2 - 1, 14, cz - 7, rgb(190, 30, 30), SP)
		span(x2 - 3, 0, cz + 7, x2 - 1, 14, cz + 9, rgb(190, 30, 30), SP)
		local gs = span(x2 - 3.2, 11, cz - 9, x2 - 0.8, 15, cz + 9, rgb(30, 30, 30), SP)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Right
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 20
		sg.LightInfluence = 0
		sg.Parent = gs
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.new(1, 0, 1, 0)
		tl.BackgroundTransparency = 1
		tl.Text = "九龍公園 PARQUE KOWLOON"
		tl.TextScaled = true
		tl.Font = Enum.Font.GothamBlack
		tl.TextColor3 = rgb(255, 210, 90)
		tl.Parent = sg
		local _ = gate
	end

	task.wait()
	-- (4) PRAÇA NEON: plaza with giant screens, fountain and trees in planters
	do
		local x1, z1, x2, z2 = -686, 1312, -112, 1488
		local cx, cz = (x1 + x2) / 2, (z1 + z2) / 2
		pave(x1, z1, x2, z2, rgb(120, 118, 124))
		-- pattern of light/dark stone rings around the fountain
		for r = 1, 4 do
			local ring = part({ Shape = Enum.PartType.Cylinder, Size = V(0.08, 20 + r * 14, 20 + r * 14), CFrame = CFrame.new(cx, 0.14 + r * 0.01, cz) * CFrame.Angles(0, 0, math.rad(90)), Color = r % 2 == 0 and rgb(170, 166, 160) or rgb(96, 94, 100), Material = Enum.Material.Slate, CanCollide = false, CastShadow = false })
			local _ = ring
		end
		local basin = part({ Shape = Enum.PartType.Cylinder, Size = V(2, 22, 22), CFrame = CFrame.new(cx, 1, cz) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(60, 60, 66), Material = Enum.Material.Granite })
		local water = part({ Shape = Enum.PartType.Cylinder, Size = V(0.2, 20.4, 20.4), CFrame = CFrame.new(cx, 1.9, cz) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(60, 140, 220), Material = NEON, Transparency = 0.4, CanCollide = false })
		table.insert(nightLights, { glow = water })
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			local jet = span(cx + math.cos(a) * 6 - 0.4, 1.9, cz + math.sin(a) * 6 - 0.4, cx + math.cos(a) * 6 + 0.4, 2.4, cz + math.sin(a) * 6 + 0.4, rgb(60, 60, 66), Enum.Material.Metal)
			local att = Instance.new("Attachment")
			att.Parent = jet
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "Chafariz"
			pe.Color = ColorSequence.new(Color3.fromHSV(k / 6, 0.35, 1))
			pe.LightEmission = 0.6
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.1) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			pe.Speed = NumberRange.new(18, 22)
			pe.SpreadAngle = Vector2.new(4, 4)
			pe.Acceleration = V(0, -36, 0)
			pe.Lifetime = NumberRange.new(1, 1.2)
			pe.Rate = 45
			pe.Parent = att
		end
		local _ = basin
		-- giant LED screens on towers around the plaza
		local SCREENS = { "PORTO SOLARIS CAR MEET", "九龍 KOWLOON", "ESTACIONAMENTO 24H ➜", "SOLARIS MOTORS", "PULSE • DANCE 🎵", "DRIFT • CORRIDA" }
		for i, t in ipairs({ { x1 + 40, z2 - 40 }, { x2 - 40, z2 - 40 }, { x1 + 40, z1 + 40 }, { x2 - 40, z1 + 40 } }) do
			local h = 110 + math.random(0, 60)
			tower(t[1], t[2], 44, 44, h, Color3.fromHSV(0.6, 0.15, 0.25 + math.random() * 0.15), { podium = 14, antenna = i % 2 == 0 and 20 or nil })
			local face = t[2] > cz and -1 or 1
			local scr = span(t[1] - 18, 30, t[2] + face * 22.6 - 0.3, t[1] + 18, 52, t[2] + face * 22.6 + 0.3, Color3.fromHSV(i / 4, 0.75, 1), NEON, DECAL)
			sign(scr, SCREENS[i], rgb(255, 255, 255))
			local scr2 = span(t[1] - 18, 60, t[2] + face * 22.6 - 0.3, t[1] + 18, 74, t[2] + face * 22.6 + 0.3, rgb(12, 12, 16), SP, DECAL)
			sign(scr2, SCREENS[(i + 3) % #SCREENS + 1], Color3.fromHSV((i / 4 + 0.3) % 1, 0.7, 1))
			local _ = scr
		end
		-- planters with trees around the plaza
		for _, p in ipairs({ { cx - 70, cz - 50 }, { cx + 70, cz - 50 }, { cx - 70, cz + 50 }, { cx + 70, cz + 50 }, { cx, cz - 70 }, { cx, cz + 70 }, { cx - 120, cz }, { cx + 120, cz } }) do
			span(p[1] - 6, 0.12, p[2] - 6, p[1] + 6, 1.6, p[2] + 6, rgb(90, 90, 96), Enum.Material.Granite)
			span(p[1] - 5.4, 1.6, p[2] - 5.4, p[1] + 5.4, 1.8, p[2] + 5.4, rgb(70, 50, 35), Enum.Material.Ground)
			arvore(p[1], p[2], ({ "sakura", "ipe", "jacaranda", "copa" })[math.random(1, 4)], 1.0, 1.8)
		end
		-- neon light poles
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local x, z = cx + math.cos(a) * 46, cz + math.sin(a) * 46
			span(x - 0.3, 0.12, z - 0.3, x + 0.3, 12, z + 0.3, rgb(30, 30, 34), Enum.Material.Metal)
			local tube = span(x - 0.35, 4, z - 0.35, x + 0.35, 11.6, z + 0.35, Color3.fromHSV(k / 8, 0.7, 1), NEON, DECAL)
			table.insert(nightLights, { glow = tube })
		end
	end

	task.wait()
	-- terrain hills: remembered so trees can stand on their surface
	local HILLS = {}
	local function hillBall(x, cy, z, r)
		T:FillBall(V(x, cy, z), r, Enum.Material.Grass)
		table.insert(HILLS, { x, cy, z, r })
	end
	local function groundY(x, z)
		local y = -1.2
		for _, h in ipairs(HILLS) do
			local d2 = (x - h[1]) ^ 2 + (z - h[3]) ^ 2
			if d2 < h[4] * h[4] then y = math.max(y, h[2] + math.sqrt(h[4] * h[4] - d2)) end
		end
		return y
	end

	-- (5) NW: temple on the hill with pines and a lookout
	do
		local tx, tz = -1000, 1590
		local top = 14
		hillBall(tx, top - 66, tz, 66) -- the hill top is level with the temple terrace
		-- stone terrace (its walls hide where the hill falls away) and stairs up from the street
		span(tx - 30, -1.2, tz - 24, tx + 30, top, tz + 24, rgb(190, 180, 160), Enum.Material.Granite)
		local z0 = tz - 24 - 12 * 2.6
		for st = 1, 12 do
			span(tx - 8, -1.2, z0 + (st - 1) * 2.6, tx + 8, top * st / 12, z0 + st * 2.6, rgb(200, 192, 176), Enum.Material.Granite)
		end
		span(tx - 16, top, tz - 4, tx + 16, top + 12, tz + 14, rgb(200, 50, 40), SP)
		for _, a in ipairs({ { -14, -6 }, { 14, -6 }, { -5, -6 }, { 5, -6 } }) do column(tx + a[1], tz + a[2], top, top + 12, 1.4, rgb(180, 30, 30), SP) end
		span(tx - 20, top + 12, tz - 9, tx + 20, top + 13.6, tz + 18, rgb(30, 110, 80), Enum.Material.Slate)
		span(tx - 15, top + 13.6, tz - 5, tx + 15, top + 16, tz + 14, rgb(30, 110, 80), Enum.Material.Slate)
		span(tx - 21, top + 13, tz - 9.6, tx + 21, top + 13.6, tz - 9, rgb(230, 190, 60), Enum.Material.Metal)
		local plaque = span(tx - 6, top + 8.5, tz - 4.4, tx + 6, top + 11.5, tz - 4.1, rgb(20, 20, 20), SP)
		sign(plaque, "天后廟", rgb(240, 200, 80))
		for k = 0, 5 do
			local lan = part({ Shape = Enum.PartType.Ball, Size = V(1.6, 2, 1.6), Position = V(tx - 12.5 + k * 5, top + 10.6, tz - 8), Color = rgb(255, 50, 40), Material = NEON, CanCollide = false })
			table.insert(nightLights, { glow = lan })
		end
		for _, p in ipairs({ { -24, 16 }, { 24, 16 }, { -26, -16 }, { 26, -16 } }) do arvore(tx + p[1], tz + p[2], "pinheiro", 1.0, top) end
		for _ = 1, 16 do
			local a = math.random() * math.pi * 2
			local r = 42 + math.random() * 18
			local x, z = tx + math.cos(a) * r, tz + math.sin(a) * r
			if math.abs(x - tx) > 12 or z > tz then -- (not on the stairs)
				arvore(x, z, math.random() < 0.5 and "pinheiro" or "copa", nil, groundY(x, z) - 0.5)
			end
		end
	end
	-- NE: residential towers (housing estate with podium gardens)
	do
		pave(-686, 1512, -112, 1668)
		for i, x in ipairs({ -640, -560, -480, -400, -320, -240, -160 }) do
			local h = 120 + math.random(0, 70)
			tower(x, 1610, 44, 40, h, Color3.fromHSV(0.08 + math.random() * 0.05, 0.15, 0.6 + math.random() * 0.2), { podium = 12, antenna = i % 3 == 0 and 18 or nil })
			arvore(x + 26, 1545, ({ "ipe", "copa", "jacaranda" })[i % 3 + 1], 1.0)
		end
		for x = -1270, -760, 46 do
			if math.abs(x + 1000) > 90 then tenement(x, 1540, 40, 26, 30 + math.random(0, 30), -1, { signs = 1, words = CANTONESE }) end
		end
	end
	-- street trees along the Avenida Nathan
	for z = 1110, 1650, 36 do
		for _, s in ipairs({ -1, 1 }) do
			if math.abs(z - 1300) > 20 and math.abs(z - 1500) > 20 then arvore(BX + s * 20.5, z, z % 72 < 36 and "ipe" or "copa", 0.85) end
		end
	end

	-- ------------------------------------------------------------ hills around the island
	-- (kept clear of the ring roads: x -1312 / -88, z 1692)
	for z = 1150, 1760, 110 do -- (not over the waterfront skyline)
		hillBall(-1420, -40, z, 95 + math.random(0, 10))
		hillBall(30, -40, z, 95 + math.random(0, 10))
	end
	for x = -1320, -60, 110 do hillBall(x, -40, 1810, 95 + math.random(0, 10)) end
	for _ = 1, 36 do
		local side = math.random(1, 3)
		local x, z
		if side == 1 then x, z = -1335 - math.random(0, 50), math.random(1160, 1760)
		elseif side == 2 then x, z = -70 + math.random(0, 50), math.random(1160, 1760)
		else x, z = math.random(-1300, -80), 1715 + math.random(0, 50) end
		if math.abs(z - 1300) > 26 then -- (the tunnel to Kyoto passes here)
			arvore(x, z, math.random() < 0.6 and "pinheiro" or "copa", 1.2, groundY(x, z) - 0.5)
		end
	end

	task.wait()
	-- ------------------------------------------------------------ traffic over the bridge and on the island
	local tr = ctx.trafego
	if tr then
		-- closed loop: up the left lane (Hong Kong) to the end of the Avenida Nathan, U-turn, back over the bridge
		local function laneLoop(o, zStart, zEnd)
			local pts = {}
			local function add(x, z)
				table.insert(pts, string.format("%.1f,%.1f,%.2f", x, z, yRoad(z) - 0.2))
			end
			local zsUp = { zStart, Z0, Z1, Z2, Z3, zEnd }
			for _, z in ipairs(zsUp) do add(BX + o, z) end
			for k = 1, 5 do
				local a = k / 6 * math.pi
				add(BX + o * math.cos(a), zEnd + o * math.sin(a))
			end
			for i = #zsUp, 1, -1 do add(BX - o, zsUp[i]) end
			for k = 1, 5 do
				local a = k / 6 * math.pi
				add(BX - o * math.cos(a), zStart - o * math.sin(a))
			end
			return table.concat(pts, ";")
		end
		local KINDS = { "Taxi", "Carro", "Onibus", "Carro", "Microonibus", "Taxi", "Carro", "Carro" }
		local SPEED = { Taxi = 58, Carro = 64, Onibus = 40, Microonibus = 50 }
		for i, k in ipairs(KINDS) do
			local m = tr.spawnKind(k)
			local inner = i % 2 == 0
			m:SetAttribute("Rota", laneLoop(inner and 5 or 14, 272, 1640))
			m:SetAttribute("Vel", SPEED[k] or 55)
			m:SetAttribute("Fase", (i - 1) / #KINDS)
			m:SetAttribute("Faixa", 0)
			m:SetAttribute("Y", 0)
			m:SetAttribute("VaiVem", false)
			m:PivotTo(CFrame.new(BX + 5, 0, 300))
			m.Parent = tr.folder
		end
		-- waterfront road and the z = 1300 street: loop through the ring roads
		local loop = { { -1300, 1066 }, { -100, 1066 }, { -100, 1300 }, { -1300, 1300 } }
		for i, k in ipairs({ "Taxi", "Carro", "Microonibus", "Carro", "Taxi", "Onibus" }) do
			tr.route(tr.spawnKind(k), loop, (SPEED[k] or 55) - 8, { fase = (i - 1) / 6, faixa = 6 })
		end
		-- pedestrians on the Avenida Nathan sidewalks and around the Praça Neon
		for i = 1, 5 do
			for _, s in ipairs({ -1, 1 }) do
				local m = tr.vehicle("Pedestre")
				tr.route(m, { { BX + s * 18, 1060 }, { BX + s * 18, 1660 } }, 5 + math.random() * 2.5, { fase = i / 5 + (s > 0 and 0.1 or 0), vaivem = true })
				m:SetAttribute("Anda", true)
			end
		end
		for i = 1, 6 do
			local m = tr.vehicle("Pedestre")
			tr.route(m, tr.circle(-399, 1400, 36 + (i % 3) * 8, 36 + (i % 3) * 8, 12), 4.5 + math.random() * 2, { fase = i / 6 })
			m:SetAttribute("Anda", true)
		end
		-- seagulls around the bridge, a second blimp over the island
		for i = 1, 4 do
			local m = tr.vehicle("Gaivota")
			tr.route(m, tr.circle(BX + 40, 650, 90 + i * 10, 140, 10), 15 + i, { fase = i / 4, y = 40 + i * 6 })
			m:SetAttribute("Voa", true)
		end
		tr.route(tr.vehicle("Dirigivel"), tr.circle(-700, 1380, 380, 260, 14), 13, { y = 190, fase = 0.6 })
	end

	return { garage = garage, yRoad = yRoad }
end
