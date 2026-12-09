-- MapaEstacionamento (ModuleScript under the server script): "Estacionamento Kowloon",
-- a multi-storey car park built like a real one (and like the "bro i know a spot" clip):
-- TÉRREO + PISO 1 + PISO 2 under cover and an open TERRAÇO on the roof for the meet.
--
-- Layout (local coordinates, origin = south-west corner on the ground, +X east, +Z north):
--   x 0..164    parking: 4 rows of 8 bays (13 x 26) and two 30-stud aisles
--   x 164..184  lane B: the DOWN ramps, stacked (each floor -> the one below, going south)
--   x 184..204  lane A: the UP ramps, stacked (each floor -> the one above, going north)
--   z 0..36 / 140..176  cross aisles (landings, room to turn), z 36..140 the ramps (7.7 degrees, 11 studs headroom)
-- Going up: ramp north, turn left, south along aisle 2, east along the south aisle, next ramp.
-- Going down: ramp south, turn right, north along aisle 1, east along the north aisle, next ramp.
-- A concrete wall separates the two directions; every drop has a parapet.
-- Elevator with a call panel on every floor, entry/exit barriers that lift when someone
-- comes near and the elevator cabin are animated on each client (Cidade LocalScript).

return function(ctx, origin)
	local part, light, V, rgb, nightLights = ctx.part, ctx.light, ctx.V, ctx.rgb, ctx.nightLights
	local Players = game:GetService("Players")
	local B = origin
	local W, D = 204, 176
	local ZA, ZB = 36, 140 -- the ramps run between the two cross aisles (landings) z 0..36 and 140..176
	local BAY = 13 -- bay width (8 bays per row between ZA and ZB)
	local LV = { 0.3, 14, 28, 42 } -- floor tops: térreo, piso 1, piso 2, terraço
	local NAMES = { "TÉRREO", "PISO 1", "PISO 2", "TERRAÇO" }
	local SHORT = { "T", "P1", "P2", "P3" }
	local LCOL = { rgb(40, 130, 235), rgb(40, 185, 100), rgb(250, 145, 30), rgb(190, 60, 210) }
	local CONC, CONC2, FLOOR, ROOF = rgb(176, 174, 168), rgb(136, 134, 130), rgb(132, 132, 130), rgb(112, 114, 116)
	local WHITE, YEL, BLACK, STEEL = rgb(238, 238, 232), rgb(250, 200, 30), rgb(24, 24, 26), rgb(64, 66, 72)
	local C, SP, NEON = Enum.Material.Concrete, Enum.Material.SmoothPlastic, Enum.Material.Neon
	local DECAL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

	local model = Instance.new("Model")
	model.Name = "EstacionamentoKowloon"
	model.Parent = ctx.map

	local function at(x, y, z) return B * CFrame.new(x, y, z) end
	local function box(size, cf, col, mat, extra)
		local t = { Size = size, CFrame = cf, Color = col, Material = mat or C, Parent = model }
		if extra then for k, v in pairs(extra) do t[k] = v end end
		return part(t)
	end
	-- axis-aligned box between two corners (local coordinates)
	local function span(x1, y1, z1, x2, y2, z2, col, mat, extra)
		return box(V(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)), at((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), col, mat, extra)
	end
	-- paint on a floor whose top is y
	local function paint(x1, z1, x2, z2, y, col)
		return span(x1, y, z1, x2, y + 0.04, z2, col or WHITE, SP, DECAL)
	end
	-- a box along a sloped line (ramps, their parapets and markings); yoff moves it along the normal
	local function incl(x, zA, yA, zB, yB, sx, sy, yoff, col, mat, extra, extraLen)
		local a, b = V(x, yA, zA), V(x, yB, zB)
		local len = (b - a).Magnitude + (extraLen or 0)
		return box(V(sx, sy, len), B * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, yoff, 0), col, mat, extra)
	end
	local function text(p, face, str, col, ppS, bg)
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = ppS or 20
		g.LightInfluence = 0
		g.Parent = p
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 1, 0)
		t.BackgroundTransparency = bg and 0 or 1
		if bg then t.BackgroundColor3 = bg end
		t.Text = str
		t.TextScaled = true
		t.RichText = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = col
		t.Parent = g
		return t
	end
	local FRONT, BACK, LEFT, RIGHT = Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right
	-- a board that reads from the given side: "S" faces the street (-Z), "N" +Z, "W" -X, "E" +X
	local function board(x, y, z, w, h, side, str, col, bg, ppS)
		local alongX = side == "S" or side == "N"
		local p = span(alongX and x - w / 2 or x - 0.15, y - h / 2, alongX and z - 0.15 or z - w / 2,
			alongX and x + w / 2 or x + 0.15, y + h / 2, alongX and z + 0.15 or z + w / 2, bg or BLACK, SP, DECAL)
		local face = ({ S = FRONT, N = BACK, W = LEFT, E = RIGHT })[side]
		text(p, face, str, col, ppS)
		return p
	end

	-- ------------------------------------------------------------ floors, ramps and structure
	span(0, 0, 0, W, LV[1], D, FLOOR) -- ground slab (the paving pass gives it a base)
	for k = 2, 4 do
		local y = LV[k]
		local col = k == 4 and ROOF or FLOOR
		span(0, y - 1.2, 0, 164, y, D, col)
		span(164, y - 1.2, 0, W, y, ZA, col)
		span(164, y - 1.2, ZB, W, y, D, col)
		-- downstand beams under the slab
		for _, z in ipairs({ ZA, 62, 88, 114, ZB }) do
			span(0.8, y - 2.5, z - 0.7, 163.2, y - 1.2, z + 0.7, CONC2)
		end
		-- slab edge band on the facades (white concrete line, blue LED at night)
		for _, s in ipairs({ { -0.5, 0, W, 0 }, { -0.5, 0, 0, D } }) do
			local led = (s[3] == W) and span(0, y - 1.0, -0.55, W, y - 0.7, -0.35, rgb(60, 140, 255), Enum.Material.Metal, DECAL)
				or span(-0.55, y - 1.0, 0, -0.35, y - 0.7, D, rgb(60, 140, 255), Enum.Material.Metal, DECAL)
			table.insert(nightLights, { glow = led })
		end
		local ledE = span(W + 0.35, y - 1.0, 0, W + 0.55, y - 0.7, D, rgb(60, 140, 255), Enum.Material.Metal, DECAL)
		table.insert(nightLights, { glow = ledE })
	end

	-- ramps: surface, yellow edge lines, anti-skid grooves, sloped parapets
	local function ramp(x1, x2, zA, yA, zB, yB, wallW, wallE)
		local cx, w = (x1 + x2) / 2, x2 - x1
		incl(cx, zA, yA, zB, yB, w, 1.2, -0.6, FLOOR, C, nil, 1.2)
		incl(cx, zA, yA, zB, yB, w - 2, 1.4, -1.9, CONC2, C, nil, 0) -- ramp beam
		for _, s in ipairs({ -1, 1 }) do
			incl(cx + s * (w / 2 - 1.4), zA, yA, zB, yB, 0.35, 0.04, 0.02, YEL, SP, DECAL)
		end
		local n = math.floor(math.abs(zB - zA) / 7)
		for i = 1, n - 1 do
			local t = i / n
			local z, y = zA + (zB - zA) * t, yA + (yB - yA) * t
			box(V(w - 4, 0.04, 0.7), B * CFrame.lookAt(V(cx, y, z), V(cx, y + (yB - yA), z + (zB - zA))) * CFrame.new(0, 0.02, 0), CONC2, SP, DECAL)
		end
		if wallW then incl(x1 + 0.4, zA, yA, zB, yB, 0.8, 3.5, 1.75, CONC, C, nil, 0) end
		if wallE then incl(x2 - 0.4, zA, yA, zB, yB, 0.8, 3.5, 1.75, CONC, C, nil, 0) end
		-- speed bumps (yellow and black) at both ends
		for _, e in ipairs({ { zA, yA }, { zB, yB } }) do
			local zz = e[1] + (e[1] < 88 and -3 or 3)
			for i = 0, 5 do
				span(x1 + 1 + i * (w - 2) / 6, e[2], zz - 0.8, x1 + 1 + (i + 1) * (w - 2) / 6, e[2] + 0.25, zz + 0.8, i % 2 == 0 and YEL or BLACK, SP)
			end
		end
	end
	for k = 1, 3 do
		ramp(184.6, W, ZA, LV[k], ZB, LV[k + 1], false, true) -- up: floor k -> k+1 (lane A, north)
		ramp(164, 183.4, ZB, LV[k + 1], ZA, LV[k], true, false) -- down: floor k+1 -> k (lane B, south)
	end
	-- wall between the up and the down lanes, up to the roof railing
	span(183.4, 0, ZA, 184.6, LV[4] + 3.5, ZB, CONC)
	-- parapets where a floor ends at a ramp opening (no drops anywhere)
	for k = 1, 4 do span(163.2, LV[k], ZA, 164, LV[k] + 3.5, ZB, CONC) end -- parking | down lane
	span(164.8, LV[1], ZB - 0.8, 183.4, LV[1] + 3.5, ZB, CONC) -- térreo: the space under the first ramps
	span(184.6, LV[1], ZB - 0.8, W - 0.8, LV[1] + 3.5, ZB, CONC)
	span(164.8, LV[4], ZA, 183.4, LV[4] + 3.5, ZA + 0.8, CONC) -- terraço: south edge over the top ramps
	span(184.6, LV[4], ZA, W - 0.8, LV[4] + 3.5, ZA + 0.8, CONC)

	-- facade parapets (west has the elevator door at z 6..14)
	for k = 1, 4 do
		local y, h = LV[k], 3.5
		span(0, y, 0.8, 0.8, y + h, 6, CONC)
		span(0, y, 14, 0.8, y + h, D, CONC)
		span(0, y, D - 0.8, W, y + h, D, CONC)
		if k == 1 then
			span(0, y, 0, 148, y + h, 0.8, CONC) -- 148..164 pedestrian entrance, 164..204 the gates
		else
			span(0, y, 0, W, y + h, 0.8, CONC)
		end
		span(W - 0.8, y, 0.8, W, y + h, ZA, CONC)
		span(W - 0.8, y, ZB, W, y + h, D - 0.8, CONC)
	end
	-- roof: glass railing and steel handrail on top of the parapets
	do
		local y = LV[4] + 3.5
		local GL = rgb(170, 205, 220)
		for _, s in ipairs({ { 0, 0, W, 0.8 }, { 0, D - 0.8, W, D }, { 0, 0.8, 0.8, D - 0.8 }, { W - 0.8, 0.8, W, ZA }, { W - 0.8, ZB, W, D - 0.8 } }) do
			span(s[1] + 0.25, y, s[2] + 0.25, s[3] - 0.25, y + 2.6, s[4] - 0.25, GL, Enum.Material.Glass, { Transparency = 0.55, CastShadow = false })
			span(s[1], y + 2.6, s[2], s[3], y + 3.0, s[4], STEEL, Enum.Material.Metal)
		end
	end

	-- columns: concrete, yellow skirting, floor colour band with the floor name
	local CX = { 0.8, 82, 163.2 }
	local CZ = { 0.8, ZA, 62, 88, 114, ZB, 175.2 }
	for k = 1, 3 do
		local y0, y1 = LV[k], LV[k + 1] - 2.5
		local function column(x, z, label)
			span(x - 0.8, y0, z - 0.8, x + 0.8, y1, z + 0.8, CONC)
			span(x - 0.83, y0, z - 0.83, x + 0.83, y0 + 1.3, z + 0.83, YEL, SP)
			local band = span(x - 0.85, y0 + 4.6, z - 0.85, x + 0.85, y0 + 7.4, z + 0.85, LCOL[k], SP)
			if label then
				for _, f in ipairs({ LEFT, RIGHT }) do text(band, f, SHORT[k], WHITE, 30) end -- (faces the two aisles)
			end
		end
		for _, x in ipairs(CX) do
			for _, z in ipairs(CZ) do column(x, z, x == 82 and z > 1 and z < 175) end
		end
		column(184, 0.8) column(203.2, 0.8) column(184, 175.2) column(203.2, 175.2)
	end

	task.wait()
	-- ------------------------------------------------------------ markings on every floor
	local ROWS = { { 0.8, 26, 13.4, -1 }, { 56, 82, 69, 1 }, { 82, 108, 95, -1 }, { 138, 163.2, 150.6, 1 } } -- x1, x2, bay centre, nose direction (X)
	local function arrow(x, z, y, dx, dz)
		local tip = V(x + dx * 4.6, y + 0.02, z + dz * 4.6)
		local back = V(x - dx * 3, y + 0.02, z - dz * 3)
		local mid = (tip + back) / 2
		box(V(0.8, 0.04, (tip - back).Magnitude - 0.6), B * CFrame.lookAt(mid, tip), WHITE, SP, DECAL)
		local side = V(-dz, 0, dx)
		for _, s in ipairs({ -1, 1 }) do
			local e = tip - V(dx, 0, dz) * 2.2 + side * (2.2 * s)
			box(V(0.8, 0.04, (tip - e).Magnitude + 0.4), B * CFrame.lookAt((tip + e) / 2, tip), WHITE, SP, DECAL)
		end
	end
	for k = 1, 4 do
		local y = LV[k]
		for i = 0, 8 do
			local z = ZA + i * BAY
			paint(0.8, z - 0.17, 26, z + 0.17, y)
			paint(56, z - 0.17, 108, z + 0.17, y)
			paint(138, z - 0.17, 163.2, z + 0.17, y)
		end
		paint(81.75, ZA, 82.25, ZB, y, YEL)
		for _, r in ipairs(ROWS) do
			-- end line on the aisle side, wheel stop at the back of every bay
			local aisleX = r[4] == -1 and r[2] or r[1]
			paint(aisleX - 0.17, ZA, aisleX + 0.17, ZB, y)
			local stopX = r[4] == -1 and r[1] + 3 or r[2] - 3
			for i = 0, 7 do
				local zc = ZA + BAY / 2 + i * BAY
				span(stopX - 0.5, y, zc - 3, stopX + 0.5, y + 0.5, zc + 3, YEL, C)
			end
		end
		-- accessible bays (blue) next to the elevator
		for i = 0, 1 do
			paint(1, ZA + 0.2 + i * BAY, 25.8, ZA + BAY - 0.2 + i * BAY, y, rgb(30, 90, 200))
		end
		-- one-way aisles: north on aisle 1 (towards the down ramps), south on aisle 2 (towards the up ramps)
		arrow(41, 70, y, 0, 1) arrow(41, 118, y, 0, 1)
		arrow(123, 106, y, 0, -1) arrow(123, 58, y, 0, -1)
		-- zebra crossing from the elevator door into the floor
		for xs = 2, 38, 3 do paint(xs, 6.5, xs + 1.6, 13.5, y) end
		-- big floor sign on the north and south inner walls
		board(82, y + 5.6, D - 1, 30, 3.6, "S", NAMES[k], WHITE, LCOL[k], 25)
		board(41, y + 5.6, 1, 22, 3.2, "N", NAMES[k], WHITE, LCOL[k], 25)
	end

	task.wait()
	-- ------------------------------------------------------------ lights (inside: always on)
	local LED = rgb(236, 246, 255)
	for k = 1, 3 do
		local yc = LV[k + 1] - 1.2
		for _, x in ipairs({ 41, 123 }) do
			for _, z in ipairs({ 46, 74, 102, 130 }) do
				local tube = span(x - 0.3, yc - 0.5, z - 4.5, x + 0.3, yc - 0.2, z + 4.5, LED, NEON, DECAL)
				span(x - 0.5, yc - 0.25, z - 4.7, x + 0.5, yc, z + 4.7, STEEL, Enum.Material.Metal, DECAL)
				if z == 46 or z == 102 then
					local l = light(tube, rgb(225, 238, 255), 36, 1.5)
					l.Shadows = false
				end
			end
		end
		for _, x in ipairs({ 30, 82, 134, 194 }) do
			for _, z in ipairs({ 18, 158 }) do
				local tube = span(x - 4.5, yc - 0.5, z - 0.3, x + 4.5, yc - 0.2, z + 0.3, LED, NEON, DECAL)
				if x == 82 or x == 194 then
					local l = light(tube, rgb(225, 238, 255), 34, 1.4)
					l.Shadows = false
				end
			end
		end
	end
	-- wall lights along the ramps
	for _, r in ipairs({ { 194, LV[1], LV[2] }, { 194, LV[2], LV[3] }, { 194, LV[3], LV[4] }, { 174, LV[1], LV[2] }, { 174, LV[2], LV[3] }, { 174, LV[3], LV[4] } }) do
		local x = r[1] < 184 and 183.2 or 184.8
		local y = (r[2] + r[3]) / 2 + 6
		local fix = span(x - 0.2, y, 84, x + 0.2, y + 0.4, 92, LED, NEON, DECAL)
		local l = light(fix, rgb(225, 238, 255), 34, 1.3)
		l.Shadows = false
	end

	-- ------------------------------------------------------------ facade: aluminium fins, signs
	local FIN = rgb(58, 60, 66)
	for x = 3, W - 3, 6 do span(x - 0.25, 12.6, -2.2, x + 0.25, LV[4] + 3.5, -0.8, FIN, Enum.Material.Metal) end
	for z = 22, D - 3, 6 do span(-2.2, 12.6, z - 0.25, -0.8, LV[4] + 3.5, z + 0.25, FIN, Enum.Material.Metal) end
	for z = 3, D - 3, 6 do span(W + 0.8, 12.6, z - 0.25, W + 2.2, LV[4] + 3.5, z + 0.25, FIN, Enum.Material.Metal) end
	-- name on the street facade (lit at night)
	do
		local name = span(32, 31.5, -3.4, 132, 39.5, -2.6, rgb(12, 14, 20), SP)
		text(name, FRONT, "ESTACIONAMENTO KOWLOON", rgb(255, 255, 255), 14)
		local frame = span(31.4, 30.9, -3.0, 132.6, 40.1, -2.5, rgb(60, 150, 255), Enum.Material.Metal, DECAL)
		table.insert(nightLights, { glow = frame })
		local zh = span(50, 19.5, -3.4, 114, 24.5, -2.6, rgb(12, 14, 20), SP)
		text(zh, FRONT, "九龍停車場 • 24H", rgb(255, 210, 90), 14)
	end
	-- the "P" pylon at the corner of the entrance
	do
		span(W + 4, 0, -10, W + 10, 52, -7, rgb(30, 34, 44), Enum.Material.Metal)
		local face = span(W + 4.5, 26, -10.3, W + 9.5, 51, -6.7, rgb(25, 100, 220), SP)
		text(face, FRONT, "P", WHITE, 12)
		text(face, BACK, "P", WHITE, 12)
		table.insert(nightLights, { glow = face })
		local lowp = span(W + 4.5, 8, -10.3, W + 9.5, 25, -6.7, rgb(12, 14, 20), SP)
		text(lowp, FRONT, "E\nS\nT\nA\nC", rgb(120, 190, 255), 10)
		text(lowp, BACK, "E\nS\nT\nA\nC", rgb(120, 190, 255), 10)
	end

	-- ------------------------------------------------------------ entrance: gates, booth, headroom bar
	-- island between the exit (lane B) and the entry (lane A) with the cashier booth
	span(181, LV[1], 2, 187, LV[1] + 0.5, 16, CONC2)
	span(181.4, LV[1] + 0.5, 6, 186.6, LV[1] + 8, 13, rgb(170, 205, 220), Enum.Material.Glass, { Transparency = 0.45 })
	span(181, LV[1] + 8, 5.5, 187, LV[1] + 8.6, 13.5, STEEL, Enum.Material.Metal)
	-- ticket machines
	for _, m in ipairs({ { 187.6, 1 }, { 180.4, -1 } }) do
		span(m[1] - 0.6, LV[1] + 0.5, 9, m[1] + 0.6, LV[1] + 5, 10.4, rgb(220, 60, 50), SP)
		local scr = span(m[1] + m[2] * 0.62 - 0.02, LV[1] + 3.4, 9.2, m[1] + m[2] * 0.62 + 0.02, LV[1] + 4.6, 10.2, rgb(80, 220, 120), NEON, DECAL)
		local _ = scr
	end
	-- barriers (Cidade lifts the arm when a player comes near)
	local function gate(postX, dir, len, label)
		local gm = Instance.new("Model")
		gm.Name = "Cancela"
		gm.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		gm.Parent = model
		span(postX - 0.7, LV[1], 3.3, postX + 0.7, LV[1] + 3.6, 4.7, rgb(250, 190, 30), SP, { Parent = gm })
		local pivot = at(postX, LV[1] + 3.2, 4)
		local arm = box(V(len, 0.5, 0.5), pivot * CFrame.new(dir * len / 2, 0, 0), WHITE, SP, { Parent = gm, CanCollide = false, Name = "Braco" })
		for i = 1, 4 do
			local s = box(V(len / 9, 0.52, 0.52), pivot * CFrame.new(dir * (i * 2 - 0.5) * len / 9, 0, 0), rgb(220, 30, 40), SP, { Parent = gm, CanCollide = false, Anchored = false, Massless = true })
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = arm
			wc.Part1 = s
			wc.Parent = s
		end
		gm:SetAttribute("Pivo", pivot)
		gm:SetAttribute("Dir", dir)
		gm:SetAttribute("Comp", len)
		gm:SetAttribute("Centro", (at(postX + dir * len / 2, 0, 4)).Position)
		board(postX + dir * len / 2, 11.2, 3.0, 12, 1.6, "S", label, WHITE, label == "ENTRADA" and rgb(30, 150, 70) or rgb(200, 40, 40), 30)
	end
	gate(187, 1, 16.5, "ENTRADA")
	gate(181, -1, 16.5, "SAÍDA")
	-- headroom bar hanging in front of the entrance (hazard stripes) and the clearance sign
	do
		for _, x in ipairs({ 162.5, 205.5 }) do span(x - 0.4, 0, -4.4, x + 0.4, 12.6, -3.6, STEEL, Enum.Material.Metal) end
		span(162.5, 12.2, -4.4, 205.5, 12.6, -0.8, STEEL, Enum.Material.Metal)
		for i = 0, 9 do
			span(163 + i * 4.2, 9.4, -4.3, 163 + (i + 1) * 4.2, 10.4, -3.7, i % 2 == 0 and YEL or BLACK, SP)
		end
		for _, x in ipairs({ 170, 198 }) do span(x - 0.08, 10.4, -4.08, x + 0.08, 12.2, -3.92, STEEL, Enum.Material.Metal, DECAL) end
		local cs = span(166, 10.6, -0.62, 202, 12.75, -0.42, rgb(18, 18, 20), SP, DECAL)
		text(cs, FRONT, 'ALTURA LIVRE 2,10 m\n<font size="20" color="#d9d9d9">PROIBIDO VANS E ÔNIBUS</font>', WHITE, 22)
		for i = 0, 11 do
			span(166 + i * 3, 10.15, -0.6, 166 + (i + 1) * 3, 10.55, -0.4, i % 2 == 0 and YEL or BLACK, SP, DECAL)
		end
	end
	-- free spaces counter
	local counterTxt
	do
		span(150.6, 0, -6.6, 151.4, 7, -5.8, STEEL, Enum.Material.Metal)
		local p = span(146.5, 7, -6.6, 155.5, 11.5, -5.8, rgb(10, 10, 12), SP)
		counterTxt = text(p, FRONT, 'VAGAS LIVRES\n<font color="#3cff6e">128</font>', rgb(230, 230, 230), 30)
	end
	-- speed limit and pedestrian entrance
	do
		span(144.6, 0, -1.4, 145.2, 6, -0.8, STEEL, Enum.Material.Metal)
		local s = span(143.4, 6, -1.3, 146.4, 9, -0.9, WHITE, SP)
		text(s, FRONT, '<font color="#d22">10</font>\nkm/h', BLACK, 30)
		board(156, 9.8, 0.4, 14, 1.8, "S", "🚶 PEDESTRES • ELEVADOR", WHITE, rgb(30, 60, 120), 30)
	end
	-- ------------------------------------------------------------ details: CCTV, extinguishers, exits, mirrors
	for k = 1, 3 do
		local y = LV[k]
		for _, z in ipairs({ 60, 116 }) do
			-- fire extinguisher box on the centre columns
			span(80.8, y + 2.2, z - 0.5, 81.2, y + 4.4, z + 0.5, rgb(200, 20, 30), SP)
			-- CCTV camera under the slab
			span(81.4, LV[k + 1] - 3.6, z - 0.4, 82.6, LV[k + 1] - 2.9, z + 1.2, rgb(235, 235, 235), SP)
		end
		-- exit sign over the elevator door, convex mirrors at the ramp ends
		local ex = span(1, y + 8.6, 7, 1.3, y + 10, 13, rgb(30, 200, 90), NEON, DECAL)
		text(ex, RIGHT, "SAÍDA 🏃", WHITE, 30)
		for _, z in ipairs({ ZA - 2, ZB + 2 }) do
			-- (a cylinder's axis is X: 0.5 thick disc of 2.6, turned to face the aisle diagonally)
			box(V(0.5, 2.6, 2.6), at(161.8, y + 8.2, z) * CFrame.Angles(0, math.rad(z < 88 and -45 or 45), 0), rgb(200, 210, 220), Enum.Material.Glass, { Reflectance = 0.6, Shape = Enum.PartType.Cylinder, CanCollide = false })
			span(162.3, y + 8.05, z - 0.15, 163.2, y + 8.35, z + 0.15, STEEL, Enum.Material.Metal, DECAL)
		end
	end
	-- signs on the lane wall: where each ramp goes
	for k = 1, 3 do
		board(184.9, LV[k] + 7.5, ZA + 10, 16, 2.4, "E", "⬆ SUBIDA • " .. NAMES[k + 1], WHITE, rgb(30, 120, 60), 25)
		board(183.1, LV[k + 1] + 7.5, ZB - 6, 16, 2.4, "W", "⬇ DESCIDA • " .. NAMES[k], WHITE, rgb(170, 40, 40), 25)
	end

	-- ------------------------------------------------------------ elevator tower (west side)
	do
		local GL = rgb(150, 190, 210)
		local top = LV[4] + 12
		for _, c in ipairs({ { -18, 2 }, { -18, 18 }, { -2, 2 }, { -2, 18 } }) do
			span(c[1] - 0.8, 0, c[2] - 0.8, c[1] + 0.8, top, c[2] + 0.8, CONC)
		end
		span(-18.8, 0, 2.6, -18.2, top, 17.4, GL, Enum.Material.Glass, { Transparency = 0.5 })
		span(-17.4, 0, 1.2, -2.6, top, 1.8, GL, Enum.Material.Glass, { Transparency = 0.5 })
		span(-17.4, 0, 18.2, -2.6, top, 18.8, GL, Enum.Material.Glass, { Transparency = 0.5 })
		-- east wall (doors side): steel between the floors, doors at every floor
		for k = 1, 4 do
			local y = LV[k]
			span(-2.4, y, 2.6, -1.8, y + 8.6, 6, STEEL, Enum.Material.Metal)
			span(-2.4, y, 14, -1.8, y + 8.6, 17.4, STEEL, Enum.Material.Metal)
			span(-2.2, y, 6, -2.0, y + 8.6, 14, rgb(190, 195, 200), Enum.Material.Metal) -- closed doors
			span(-2.4, y + 8.6, 2.6, -1.8, (LV[k + 1] or top) , 17.4, GL, Enum.Material.Glass, { Transparency = 0.5 })
			if k > 1 then
				-- little bridge from the floor to the doors
				span(-2.4, y - 1.2, 6, 0.8, y, 14, FLOOR)
				span(-2.4, y, 5.6, 0.8, y + 3.5, 6, CONC)
				span(-2.4, y, 14, 0.8, y + 3.5, 14.4, CONC)
			end
		end
		span(-19, top, 1, -1, top + 1.2, 19, CONC2)
		local cap = span(-16, top + 1.2, 4, -4, top + 7, 16, rgb(25, 100, 220), SP)
		for _, f in ipairs({ FRONT, BACK, LEFT, RIGHT }) do text(cap, f, "P", WHITE, 8) end
		table.insert(nightLights, { glow = cap })
		-- the cabin (moved by Cidade between the floors)
		local cab = Instance.new("Model")
		cab.Name = "CabineElevador"
		cab.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		cab.Parent = model
		local root = box(V(13, 9, 13), at(-10, LV[1] + 4.6, 10), rgb(205, 210, 215), Enum.Material.Metal, { Parent = cab, Transparency = 0.15, CanCollide = false, Name = "Raiz" })
		local lamp = box(V(10, 0.3, 10), at(-10, LV[1] + 9.2, 10), LED, NEON, { Parent = cab, CanCollide = false, Anchored = false, Massless = true })
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = root
		wc.Part1 = lamp
		wc.Parent = lamp
		cab.PrimaryPart = root
		cab:SetAttribute("Niveis", table.concat(LV, ","))
		cab:SetAttribute("Base", at(-10, 4.6, 10))
	end
	-- call panels with prompts on every floor: teleport to the chosen floor
	local busy = {}
	local function goTo(plr, k)
		if busy[plr] then return end
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.SeatPart or hum.Health <= 0 then return end
		busy[plr] = true
		char:PivotTo(at(5, LV[k] + 3.2, 10) * CFrame.Angles(0, math.rad(-90), 0))
		task.delay(1, function() busy[plr] = nil end)
	end
	Players.PlayerRemoving:Connect(function(plr) busy[plr] = nil end)
	for k = 1, 4 do
		local y = LV[k]
		local targets = {}
		if k < 4 then table.insert(targets, { k + 1, "⬆ Subir: " .. NAMES[k + 1] }) end
		if k > 1 then table.insert(targets, { k - 1, "⬇ Descer: " .. NAMES[k - 1] }) end
		if k == 1 then table.insert(targets, { 4, "⏫ Ir ao TERRAÇO" }) end
		if k == 4 then table.insert(targets, { 1, "⏬ Ir ao TÉRREO" }) end
		for i, t in ipairs(targets) do
			local btn = span(1.0, y + 3.2 + i * 1.1, 15 + i * 0.9, 1.3, y + 4.0 + i * 1.1, 15.7 + i * 0.9, i == 1 and rgb(40, 200, 120) or rgb(255, 200, 40), NEON, DECAL)
			local pr = Instance.new("ProximityPrompt")
			pr.ObjectText = "Elevador • " .. NAMES[k]
			pr.ActionText = t[2]
			pr.HoldDuration = 0
			pr.MaxActivationDistance = 12
			pr.RequiresLineOfSight = false
			pr.KeyboardKeyCode = i == 1 and Enum.KeyCode.E or Enum.KeyCode.R
			pr.Parent = btn
			local target = t[1]
			pr.Triggered:Connect(function(plr) goTo(plr, target) end)
		end
	end

	-- ------------------------------------------------------------ roof: lights, the meet sign
	do
		local y = LV[4]
		local function pole(x, z, arms)
			span(x - 0.5, y, z - 0.5, x + 0.5, y + 17, z + 0.5, STEEL, Enum.Material.Metal)
			span(x - 1.2, y, z - 1.2, x + 1.2, y + 1.2, z + 1.2, CONC, C)
			for _, a in ipairs(arms) do
				local hx, hz = x + a[1] * 4.5, z + a[2] * 4.5
				span(math.min(x, hx) - 0.2, y + 16.6, math.min(z, hz) - 0.2, math.max(x, hx) + 0.2, y + 17, math.max(z, hz) + 0.2, STEEL, Enum.Material.Metal)
				local head = span(hx - 1.2, y + 16.1, hz - 1.6, hx + 1.2, y + 16.6, hz + 1.6, rgb(255, 246, 225), NEON, DECAL)
				local l = light(head, rgb(255, 240, 215), 52, 2.2, "SpotLight")
				l.Face = Enum.NormalId.Bottom
				l.Angle = 120
				table.insert(nightLights, { l = l, p = head })
			end
		end
		pole(82, 46, { { -1, 0 }, { 1, 0 } })
		pole(82, 88, { { -1, 0 }, { 1, 0 } })
		pole(82, 130, { { -1, 0 }, { 1, 0 } })
		-- (the lane poles stand in the corners, out of the turning cars' way)
		pole(201, 4, { { -1, 0 } })
		pole(201, 172, { { -1, 0 } })
		local s = span(176, y + 4, D - 1.6, 202, y + 9, D - 1.2, rgb(12, 12, 16), SP)
		text(s, FRONT, "MANO, EU CONHEÇO UM PICO 😏", rgb(255, 255, 255), 20)
		local fr = span(175.6, y + 3.6, D - 1.3, 202.4, y + 9.4, D - 1.1, rgb(255, 60, 200), Enum.Material.Metal, DECAL)
		table.insert(nightLights, { glow = fr })
		board(41, y + 6.5, D - 1.2, 26, 3.4, "S", "PONTO DE ENCONTRO • CAR MEET", WHITE, rgb(150, 40, 170), 25)
	end

	task.wait()
	-- ------------------------------------------------------------ parked cars
	local parked = 0
	if ctx.showcase then
		local per = { 3, 3, 3, 8 }
		for k = 1, 4 do
			local bays = {}
			for r = 1, 4 do
				for i = 0, 7 do
					-- keep the accessible bays and the bay in front of the elevator free
					if not (r == 1 and i <= 1) then table.insert(bays, { r, i }) end
				end
			end
			for n = 1, per[k] do
				if #bays == 0 then break end
				local b = table.remove(bays, math.random(1, #bays))
				local row = ROWS[b[1]]
				local cf = at(row[3], LV[k], ZA + BAY / 2 + b[2] * BAY) * CFrame.Angles(0, row[4] == -1 and math.rad(90) or math.rad(-90), 0)
				local m = ctx.showcase(cf, math.random(1, 1000))
				if m then
					parked = parked + 1
					if ctx.Catalogo and ctx.Catalogo.pintar and ctx.Catalogo.CORES then
						pcall(ctx.Catalogo.pintar, m, math.random(1, #ctx.Catalogo.CORES))
					end
				end
			end
		end
	end

	-- free spaces: 128 bays minus the parked cars minus the players' cars inside
	local TOTAL = 128
	local inv = B:Inverse()
	local function inside(pos)
		local p = inv * pos
		return p.X > -1 and p.X < W + 1 and p.Z > -1 and p.Z < D + 1 and p.Y > -2 and p.Y < LV[4] + 10
	end
	local function count()
		local n = 0
		local function scan(folder)
			if not folder then return end
			for _, m in ipairs(folder:GetChildren()) do
				local seat = m:IsA("Model") and m:FindFirstChild("DriveSeat")
				if seat and seat:IsA("BasePart") and inside(seat.Position) then n = n + 1 end
			end
		end
		scan(workspace)
		scan(workspace:FindFirstChild("Carros"))
		return math.max(0, TOTAL - parked - n)
	end
	counterTxt.Text = 'VAGAS LIVRES\n<font color="#3cff6e">' .. count() .. "</font>"
	task.spawn(function()
		while true do
			task.wait(5)
			pcall(function() counterTxt.Text = 'VAGAS LIVRES\n<font color="#3cff6e">' .. count() .. "</font>" end)
		end
	end)

	return {
		model = model,
		inside = inside,
		entrada = at(194, LV[1], -14).Position,
		terraco = at(100, LV[4] + 3, 88).Position,
		niveis = LV,
	}
end
