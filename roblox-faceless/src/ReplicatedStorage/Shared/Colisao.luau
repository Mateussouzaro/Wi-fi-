-- Colisao: o corpo dele contra o que é sólido no hotel (Story: FACELESS-COLISAO). Funções PURAS sobre as caixas da planta: um cilindro em pé que
-- encosta, desliza e nunca entra, e o freio dos braços, que param na superfície. Quem move o corpo é Modules/Monstro; quem recolhe os braços e a cabeça é
-- Shared/Encosto, em cada aparelho. corpo = { RAIO, ALTO, DEGRAU }: vale o que está entre os pés + DEGRAU e os pés + ALTO.
local Colisao = {}
local LADO = 8 -- lado de cada quadrado do índice
local FUNDO = 0.002 -- encostar não é entrar

--- as caixas da planta que seguram um corpo (as que somem ao abrir uma passagem ficam de fora: são portas)
function Colisao.solido(c) return c.tipo ~= "piso" and c.tipo ~= "teto" and c.tipo ~= "pano" and not c.abre end
--- caixa pronta para as contas. c = { x, y, z (centro), sx, sy, sz, rot (graus) }
function Colisao.caixa(c)
	local a = math.rad(c.rot or 0)
	return { x = c.x, z = c.z, y0 = c.y - c.sy / 2, y1 = c.y + c.sy / 2, hx = c.sx / 2, hz = c.sz / 2, c = math.cos(a), s = math.sin(a), tipo = c.tipo, de = c, v = 0 }
end
--- a mesma coisa para uma parte de verdade, em pé (portas, grades)
function Colisao.daParte(p)
	local d, t, m = p.CFrame.LookVector, p.Size, p.CFrame.Position
	return Colisao.caixa({ x = m.X, y = m.Y, z = m.Z, sx = t.X, sy = t.Y, sz = t.Z, rot = math.deg(math.atan2(-d.X, -d.Z)), tipo = p.Name })
end

--- guarda uma caixa no índice
function Colisao.guardar(ix, b)
	local ex, ez = math.abs(b.c) * b.hx + math.abs(b.s) * b.hz, math.abs(b.s) * b.hx + math.abs(b.c) * b.hz
	for i = math.floor((b.x - ex) / LADO), math.floor((b.x + ex) / LADO) do
		for j = math.floor((b.z - ez) / LADO), math.floor((b.z + ez) / LADO) do
			local k = i * 4096 + j
			local l = ix.q[k]
			if not l then
				l = {}
				ix.q[k] = l
			end
			table.insert(l, b)
		end
	end
	return b
end
--- índice por quadrado do chão; entra(c) = false deixa a caixa de fora
function Colisao.indice(caixas, entra)
	local ix = { q = {}, n = 0 }
	for _, c in ipairs(caixas) do if not entra or entra(c) then Colisao.guardar(ix, Colisao.caixa(c)) end end
	return ix
end

-- cada caixa que pode tocar o retângulo x0..x1, z0..z1, uma vez só; vivas = caixas que mudam (portas fechadas, grades)
local function cada(ix, x0, z0, x1, z1, vivas, fn)
	ix.n = ix.n + 1
	local n = ix.n
	for i = math.floor(x0 / LADO), math.floor(x1 / LADO) do
		for j = math.floor(z0 / LADO), math.floor(z1 / LADO) do
			for _, b in ipairs(ix.q[i * 4096 + j] or {}) do
				if b.v ~= n then
					b.v = n
					fn(b)
				end
			end
		end
	end
	for _, b in ipairs(vivas or {}) do fn(b) end
end

--- tira o corpo de dentro do que é sólido: sai pela face mais perto, da batida mais funda para a mais rasa -> x, z, coube (false = não há lugar aqui),
--- bateu (encostou em alguma coisa)
function Colisao.fora(ix, x, y, z, corpo, vivas)
	local r, y0, y1, bateu = corpo.RAIO, y + corpo.DEGRAU, y + corpo.ALTO, false
	for volta = 1, 7 do
		local fundo, px, pz = FUNDO, 0, 0
		cada(ix, x - r, z - r, x + r, z + r, vivas, function(b)
			if b.y1 <= y0 or b.y0 >= y1 then return end
			local dx, dz = x - b.x, z - b.z
			local lx, lz = dx * b.c - dz * b.s, dx * b.s + dz * b.c
			local ex, ez = lx - math.clamp(lx, -b.hx, b.hx), lz - math.clamp(lz, -b.hz, b.hz)
			local d2 = ex * ex + ez * ez
			if d2 >= r * r then return end
			local f, ux, uz
			if d2 > 1e-9 then
				local d = math.sqrt(d2)
				f, ux, uz = r - d, ex / d, ez / d
			else -- o meio do corpo está dentro: sai pelo lado mais perto
				local ax, az = b.hx - math.abs(lx), b.hz - math.abs(lz)
				if ax < az then f, ux, uz = ax + r, lx < 0 and -1 or 1, 0 else f, ux, uz = az + r, 0, lz < 0 and -1 or 1 end
			end
			if f > fundo then fundo, px, pz = f, ux * b.c + uz * b.s, uz * b.c - ux * b.s end
		end)
		if fundo <= FUNDO then return x, z, true, bateu end
		bateu = true
		if volta == 7 then return x, z, fundo < 0.03, true end
		x, z = x + px * fundo, z + pz * fundo
	end
	return x, z, false, true
end

-- distância ao quadrado de um segmento a um retângulo centrado na origem
local function ateRetangulo(ax, az, bx, bz, hx, hz)
	local dx, dz, t0, t1, cruza = bx - ax, bz - az, 0, 1, true
	for _, e in ipairs({ { ax, dx, hx }, { az, dz, hz } }) do
		if math.abs(e[2]) < 1e-9 then cruza = cruza and math.abs(e[1]) <= e[3] else
			local a, b = (-e[3] - e[1]) / e[2], (e[3] - e[1]) / e[2]
			t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
		end
	end
	if cruza and t0 <= t1 then return 0 end
	local function ponta(x, z) return math.max(math.abs(x) - hx, 0) ^ 2 + math.max(math.abs(z) - hz, 0) ^ 2 end
	local m, l2 = math.min(ponta(ax, az), ponta(bx, bz)), dx * dx + dz * dz
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			local cx, cz = i * hx - ax, j * hz - az
			local t = l2 > 0 and math.clamp((cx * dx + cz * dz) / l2, 0, 1) or 0
			m = math.min(m, (cx - dx * t) ^ 2 + (cz - dz * t) ^ 2)
		end
	end
	return m
end
--- o corpo inteiro passa em linha reta de um ponto a outro, no piso y, sem encostar em nada? raio = no lugar de corpo.RAIO
function Colisao.passa(ix, ax, az, bx, bz, y, corpo, vivas, raio)
	local r, y0, y1, livre = raio or corpo.RAIO, y + corpo.DEGRAU, y + corpo.ALTO, true
	cada(ix, math.min(ax, bx) - r, math.min(az, bz) - r, math.max(ax, bx) + r, math.max(az, bz) + r, vivas, function(b)
		if not livre or b.y1 <= y0 or b.y0 >= y1 then return end
		local pax, paz, pbx, pbz = ax - b.x, az - b.z, bx - b.x, bz - b.z
		if ateRetangulo(pax * b.c - paz * b.s, pax * b.s + paz * b.c, pbx * b.c - pbz * b.s, pbx * b.s + pbz * b.c, b.hx, b.hz) < r * r then livre = false end
	end)
	return livre
end

--- a primeira face que a linha de a até b encontra, com as caixas engordadas de `folga` -> fração do caminho (0 a 1), normal (Vector3) | nil. Uma caixa que já
--- contém o ponto a não conta
function Colisao.linha(ix, a, b, folga, vivas)
	local melhor, nx, ny, nz = nil, 0, 0, 0
	cada(ix, math.min(a.X, b.X) - folga, math.min(a.Z, b.Z) - folga, math.max(a.X, b.X) + folga, math.max(a.Z, b.Z) + folga, vivas, function(q)
		if math.max(a.Y, b.Y) <= q.y0 - folga or math.min(a.Y, b.Y) >= q.y1 + folga then return end
		local ox, oz, dx, dz = a.X - q.x, a.Z - q.z, b.X - a.X, b.Z - a.Z
		local o = { ox * q.c - oz * q.s, a.Y - (q.y0 + q.y1) / 2, ox * q.s + oz * q.c }
		local d = { dx * q.c - dz * q.s, b.Y - a.Y, dx * q.s + dz * q.c }
		local h = { q.hx + folga, (q.y1 - q.y0) / 2 + folga, q.hz + folga }
		local t0, t1, eixo = 0, 1, nil
		for k = 1, 3 do
			if math.abs(d[k]) < 1e-9 then
				if math.abs(o[k]) >= h[k] then return end
			else
				local e, s = (-h[k] - o[k]) / d[k], (h[k] - o[k]) / d[k]
				if e > s then e, s = s, e end
				if e > t0 then t0, eixo = e, k end
				t1 = math.min(t1, s)
				if t0 >= t1 then return end
			end
		end
		if not eixo or (melhor and t0 >= melhor) then return end
		melhor = t0
		local lado = d[eixo] > 0 and -1 or 1
		if eixo == 2 then nx, ny, nz = 0, lado, 0 elseif eixo == 1 then nx, ny, nz = lado * q.c, 0, -lado * q.s else nx, ny, nz = lado * q.s, 0, lado * q.c end
	end)
	if not melhor then return nil end
	return melhor, Vector3.new(nx, ny, nz)
end

--- o segmento a-b, engordado de `folga` (número, ou { dir = lado do corpo (Vector3 deitado), lado, frente, alto }), entra em alguma caixa?
--- -> normal da primeira face, distância de a até ela já descontada a folga (negativa: a está encostado) | nil. Se o ponto a está no miolo de uma caixa, ela não conta
function Colisao.freio(ix, a, b, folga, vivas)
	local solto = type(folga) == "number"
	local maior, my = solto and folga or folga.lado, solto and folga or folga.alto
	local ordem, fim, nx, ny, nz, dist = 2, 0, 0, 0, 0, nil
	cada(ix, math.min(a.X, b.X) - maior, math.min(a.Z, b.Z) - maior, math.max(a.X, b.X) + maior, math.max(a.Z, b.Z) + maior, vivas, function(q)
		if math.max(a.Y, b.Y) <= q.y0 - my or math.min(a.Y, b.Y) >= q.y1 + my then return end
		local mx, mz = maior, maior
		if not solto then -- quanto o corpo, de lado ou de frente, ocupa na direção de cada face
			local p, f = math.abs(folga.dir.X * q.c - folga.dir.Z * q.s), math.abs(folga.dir.X * q.s + folga.dir.Z * q.c)
			mx, mz = folga.lado * p + folga.frente * f, folga.lado * f + folga.frente * p
		end
		local ox, oz, dx, dz = a.X - q.x, a.Z - q.z, b.X - a.X, b.Z - a.Z
		local o = { ox * q.c - oz * q.s, a.Y - (q.y0 + q.y1) / 2, ox * q.s + oz * q.c }
		local d = { dx * q.c - dz * q.s, b.Y - a.Y, dx * q.s + dz * q.c }
		local h, m = { q.hx + mx, (q.y1 - q.y0) / 2 + my, q.hz + mz }, { mx, my, mz }
		local t0, t1, eixo, raso, ex = 0, 1, nil, -math.huge, 1
		for k = 1, 3 do
			local s = math.abs(o[k]) - h[k]
			if s + m[k] > raso then raso, ex = s + m[k], k end
			if math.abs(d[k]) < 1e-9 then
				if s >= 0 then return end
			else
				local e, f = (-h[k] - o[k]) / d[k], (h[k] - o[k]) / d[k]
				if e > f then e, f = f, e end
				if e > t0 then t0, eixo = e, k end
				t1 = math.min(t1, f)
				if t0 >= t1 then return end
			end
		end
		local lado
		if eixo then lado = d[eixo] > 0 and -1 or 1 else -- a já está dentro da folga: vale a face de que está mais perto de sair
			if raso < -0.05 then return end
			eixo = ex
			lado = o[eixo] < 0 and -1 or 1
		end
		local passou = lado * (o[eixo] + d[eixo]) - h[eixo] -- quanto a ponta está além da face (negativo = dentro)
		if passou > -0.01 or t0 > ordem or (t0 == ordem and passou >= fim) then return end
		ordem, fim, dist = t0, passou, lado * o[eixo] - h[eixo]
		if eixo == 2 then nx, ny, nz = 0, lado, 0 elseif eixo == 1 then nx, ny, nz = lado * q.c, 0, -lado * q.s else nx, ny, nz = lado * q.s, 0, lado * q.c end
	end)
	if not dist then return nil end
	return Vector3.new(nx, ny, nz), dist
end

return Colisao
