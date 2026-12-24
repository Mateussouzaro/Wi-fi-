-- Grade de navegação offline (agente raio 1,5 e altura 5, célula de 1 stud) sobre as colisões de Shared/Planta: prova que os
-- objetivos são alcançáveis sem abrir o Roblox. GRADE.nova(P, fechados, abertas = passagens secretas já abertas, so = { [sala] = true }) -> g; g.alcance(x, y, z) -> conjunto; g.no(x, y, z). Story: FACELESS-SISTEMAS
GRADE = {}
local RAIO, ALTO, DEGRAU = 1.5, 5, 1.2
local function chave(ix, iz) return ix * 4096 + iz end

function GRADE.nova(P, fechados, abertas, so)
	abertas = abertas or {}
	local bins, caixas = {}, {}
	local function por(c)
		table.insert(caixas, c)
		local r = math.sqrt(c.sx * c.sx + c.sz * c.sz) / 2 + RAIO
		if not c.rot then r = nil end
		local hx, hz = r or (c.sx / 2 + RAIO), r or (c.sz / 2 + RAIO)
		for bx = math.floor((c.x - hx) / 10), math.floor((c.x + hx) / 10) do
			for bz = math.floor((c.z - hz) / 10), math.floor((c.z + hz) / 10) do
				local k = chave(bx + 100, bz + 100)
				bins[k] = bins[k] or {}
				table.insert(bins[k], c)
			end
		end
	end
	for _, c in ipairs(P.caixas) do if c.tipo ~= "piso" and c.tipo ~= "teto" and c.tipo ~= "pano" and not (c.abre and abertas[c.abre]) then por(c) end end
	for _, v in ipairs(P.vaos) do
		if v.fixa or v.fora or (fechados and fechados[v.id]) or (v.secreta and not abertas[v.id]) then
			local m = v.tipo == "vazio" and v.larg / 2 or (v.tipo == "arco" and 4 or 2.5)
			if v.eixo == "z" then por({ x = v.c, y = v.y + 5, z = v.pos, sx = m * 2, sy = 10, sz = 1 }) else por({ x = v.pos, y = v.y + 5, z = v.c, sx = 1, sy = 10, sz = m * 2 }) end
		end
	end
	local function bloqueado(x, y, z)
		for _, c in ipairs(bins[chave(math.floor(x / 10) + 100, math.floor(z / 10) + 100)] or {}) do
			if c.y + c.sy / 2 > y + 1.1 and c.y - c.sy / 2 < y + ALTO then
				local dx, dz = x - c.x, z - c.z
				if c.rot and c.rot % 90 ~= 0 then
					local a = math.rad(-c.rot)
					dx, dz = dx * math.cos(a) + dz * math.sin(a), -dx * math.sin(a) + dz * math.cos(a)
				elseif c.rot and c.rot % 180 == 90 then
					dx, dz = dz, dx
				end
				local ex, ez = math.max(math.abs(dx) - c.sx / 2, 0), math.max(math.abs(dz) - c.sz / 2, 0)
				if ex * ex + ez * ez < RAIO * RAIO - 1e-6 then return c end
			end
		end
		for _, r in ipairs(P.rampas) do -- corpo da escada: ninguém anda por dentro
			if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then
				local h = GRADE.alturaRampa(r, x, z)
				if h > y + DEGRAU and h - 7.5 < y + ALTO and r.y0 < y + ALTO then return r end
			end
		end
		return nil
	end
	local g = { bloqueado = bloqueado, nos = {}, celulas = {} }
	local function no(x, y, z)
		if bloqueado(x, y, z) then return end
		local k = chave(math.floor(x) + 1000, math.floor(z) + 1000)
		local l = g.celulas[k]
		if not l then
			l = {}
			g.celulas[k] = l
		end
		for _, n in ipairs(l) do if math.abs(n.y - y) < 0.3 then return end end
		local n = { x = x, y = y, z = z }
		table.insert(l, n)
		table.insert(g.nos, n)
	end
	for _, p in ipairs(P.pisos) do if not so or so[p.amb] then
		for x = p.x0 + 0.5, p.x1 - 0.5 do for z = p.z0 + 0.5, p.z1 - 0.5 do no(x, p.y, z) end end
	end end
	for _, r in ipairs(P.rampas) do if not so or so[r.amb] then
		for x = r.x0 + 0.5, r.x1 - 0.5 do for z = r.z0 + 0.5, r.z1 - 0.5 do no(x, GRADE.alturaRampa(r, x, z), z) end end
	end end
	function g.no(x, y, z, folga)
		local melhor, md
		for ix = -(folga or 2), folga or 2 do for iz = -(folga or 2), folga or 2 do
			for _, n in ipairs(g.celulas[chave(math.floor(x) + ix + 1000, math.floor(z) + iz + 1000)] or {}) do
				local d = (n.x - x) ^ 2 + (n.z - z) ^ 2 + (n.y - y) ^ 2 * 4
				if math.abs(n.y - y) < 3 and (not md or d < md) then melhor, md = n, d end
			end
		end end
		return melhor
	end
	--- nós alcançados a partir de um ponto (marca n[tag] = distância em passos)
	function g.alcance(x, y, z)
		local ini = g.no(x, y, z)
		local visto = {}
		if not ini then return visto, 0 end
		local fila, i = { ini }, 1
		visto[ini] = 0
		while fila[i] do
			local n = fila[i]
			i = i + 1
			for ix = -1, 1 do for iz = -1, 1 do
				if ix ~= 0 or iz ~= 0 then
					for _, m in ipairs(g.celulas[chave(math.floor(n.x) + ix + 1000, math.floor(n.z) + iz + 1000)] or {}) do
						if visto[m] == nil and math.abs(m.y - n.y) <= DEGRAU then
							visto[m] = visto[n] + 1
							table.insert(fila, m)
						end
					end
				end
			end end
		end
		return visto, #fila
	end
	return g
end

function GRADE.alturaRampa(r, x, z)
	local t
	if r.sobe == "N" then t = (r.z1 - z) / (r.z1 - r.z0) elseif r.sobe == "S" then t = (z - r.z0) / (r.z1 - r.z0)
	elseif r.sobe == "O" then t = (r.x1 - x) / (r.x1 - r.x0) else t = (x - r.x0) / (r.x1 - r.x0) end
	return r.y0 + (r.y1 - r.y0) * t
end
