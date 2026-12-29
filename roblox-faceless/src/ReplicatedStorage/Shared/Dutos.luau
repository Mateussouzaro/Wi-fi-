-- Dutos: a ventilação do hotel em dados puros (Story: FACELESS-SISTEMAS). Cada ramo sai da sua boca (um vão "duto" na parede de uma sala) e chega
-- ao nó, onde todos se encontram. Shared/Planta monta; Modules/Hotel põe as peças e a colisão; servidor e cliente perguntam aqui onde alguém está.
-- s = quanto se andou na horizontal desde a boca, pelo eixo do ramo; o nó fica em s = L de todos. y dos dados = base da chapa; o piso fica PISO acima.
local Dutos = {}

local VET = { N = { 0, -1 }, S = { 0, 1 }, O = { -1, 0 }, L = { 1, 0 } }
local CONTRA = { N = "S", S = "N", O = "L", L = "O" }
local LADOS = { "N", "S", "O", "L" }
local CHAPA, FORRO = 0.5, 2 -- espessura das caixas de colisão, para fora do vão livre (o teto é grosso para fechar o degrau entre a rampa e o plano)

local function sinal(v) return v > 0.01 and 1 or v < -0.01 and -1 or 0 end
local function para(x, z) -- vetor -> lado do mundo
	for _, l in ipairs(LADOS) do if VET[l][1] == sinal(x) and VET[l][2] == sinal(z) then return l end end
	return nil
end
--- lado do mundo para onde aponta o (x, z) de uma peça girada em g graus
local function girado(x, z, g)
	if g == 90 then x, z = z, -x elseif g == 180 then x, z = -x, -z elseif g == 270 then x, z = -z, x end
	return para(x, z)
end
local function giro(serve)
	for g = 0, 270, 90 do if serve(g) then return g end end
	return nil
end

--- ponto do eixo do ramo -> x, y (piso), z, dx, dz (para onde s cresce), inclinação (altura ganha por stud andado)
function Dutos.ponto(r, s)
	s = math.clamp(s, 0, r.L)
	local g = r.segs[#r.segs]
	for i = #r.segs, 1, -1 do if s < r.segs[i].s1 then g = r.segs[i] end end
	local d = s - g.s0
	return g.x + g.dx * d, g.y + g.inc * d + r.piso, g.z + g.dz * d, g.dx, g.dz, g.inc
end

local function ramoDe(q, d)
	local r = { id = q.id, nome = d.NOME, en = d.EN, duto = true, som = "duto", luz = d.LUZ, parede = "duto", piso = d.PISO, segs = {}, L = 0, y = math.huge, alt = 0 }
	local topo = -math.huge
	for i = 1, #q.pontos - 1 do
		local a, b = q.pontos[i], q.pontos[i + 1]
		local l = math.abs(b[1] - a[1]) + math.abs(b[3] - a[3])
		table.insert(r.segs, { s0 = r.L, s1 = r.L + l, x = a[1], y = a[2], z = a[3], dx = (b[1] - a[1]) / l, dz = (b[3] - a[3]) / l, inc = (b[2] - a[2]) / l })
		r.L = r.L + l
		r.y, topo = math.min(r.y, a[2], b[2]), math.max(topo, a[2], b[2])
	end
	r.alt = topo - r.y + d.LADO
	return r
end

--- D.DUTOS -> { ramos, porId, celulas, pecas, caixas, rampas }: caixas com tipo "duto" (chapa que segura todos), "duto_teto" e "duto_boca" (só
--- seguram quem está em pé)
function Dutos.montar(d)
	local M, V, TETO = d.LADO / 2, d.LIVRE / 2, d.PISO + d.LIVRE
	local T = { dados = d, ramos = {}, porId = {}, celulas = {}, pecas = {}, caixas = {}, rampas = {} }
	local function caixa(amb, tipo, x0, x1, y0, y1, z0, z1)
		table.insert(T.caixas, { x = (x0 + x1) / 2, y = (y0 + y1) / 2, z = (z0 + z1) / 2, sx = x1 - x0, sy = y1 - y0, sz = z1 - z0, tipo = tipo, amb = amb, som = "duto" })
	end
	--- chapa do lado l de um retângulo: por fora do vão livre
	local function parede(amb, l, x0, x1, y0, y1, z0, z1)
		local cx, cz, v = (x0 + x1) / 2, (z0 + z1) / 2, VET[l]
		if v[1] ~= 0 then x0, x1 = math.min(cx + v[1] * V, cx + v[1] * (V + CHAPA)), math.max(cx + v[1] * V, cx + v[1] * (V + CHAPA)) else z0, z1 = math.min(cz + v[2] * V, cz + v[2] * (V + CHAPA)), math.max(cz + v[2] * V, cz + v[2] * (V + CHAPA)) end
		caixa(amb, "duto", x0, x1, y0, y1, z0, z1)
	end
	--- um pedaço de duto: retângulo no chão, lados abertos; em rampa a chapa é feita pelo trecho inteiro
	local function celula(r, cx, cz, hx, hz, y0, y1, abre)
		local c = { ramo = r.id, x0 = cx - hx, x1 = cx + hx, z0 = cz - hz, z1 = cz + hz, y0 = y0, y1 = y1, abre = abre }
		table.insert(T.celulas, c)
		if y0 ~= y1 then return end
		caixa(r.id, "duto", c.x0, c.x1, y0 + d.PISO - 1, y0 + d.PISO, c.z0, c.z1)
		caixa(r.id, "duto_teto", c.x0, c.x1, y0 + TETO, y0 + TETO + FORRO, c.z0, c.z1)
		for _, l in ipairs(LADOS) do if not abre[l] then parede(r.id, l, c.x0, c.x1, y0, y0 + d.LADO, c.z0, c.z1) end end
	end
	local function peca(r, chave, x, y, z, rot) table.insert(T.pecas, { chave = chave, ramo = r.id, x = x, y = y, z = z, rot = rot }) end

	local no = {}
	for _, q in ipairs(d.RAMOS) do
		local r = ramoDe(q, d)
		table.insert(T.ramos, r)
		T.porId[r.id] = r
		-- boca: 2,5 de duto depois da parede (a peça é a própria grade, posta como porta)
		local x, y, z, dx, dz = Dutos.ponto(r, 0)
		y = y - d.PISO
		celula(r, x + dx * M / 2, z + dz * M / 2, dx ~= 0 and M / 2 or M, dz ~= 0 and M / 2 or M, y, y, { [para(dx, dz)] = true, [para(-dx, -dz)] = true })
		local bx, bz = x + dx * CHAPA / 2, z + dz * CHAPA / 2
		local mx, mz = dx ~= 0 and CHAPA / 2 or V, dz ~= 0 and CHAPA / 2 or V
		caixa(r.id, "duto_boca", bx - mx, bx + mx, y + d.PISO, y + TETO, bz - mz, bz + mz)
		-- peças de 5 em 5
		for s = d.LADO, r.L - d.LADO, d.LADO do
			local cx, cy, cz, ax, az, inc = Dutos.ponto(r, s)
			local _, _, _, vx, vz = Dutos.ponto(r, s - 1)
			cy = cy - d.PISO
			local volta, vai = para(-vx, -vz), para(ax, az)
			local abre = { [volta] = true, [vai] = true }
			if inc ~= 0 then
				local h = inc * M
				celula(r, cx, cz, M, M, math.min(cy - h, cy + h), math.max(cy - h, cy + h), abre)
				local sobe = inc > 0 and vai or volta
				peca(r, "duto_rampa", cx, math.min(cy - h, cy + h), cz, giro(function(g) return girado(0, 1, g) == sobe end))
			else
				celula(r, cx, cz, M, M, cy, cy, abre)
				if vai ~= CONTRA[volta] then
					peca(r, "duto_curva", cx, cy, cz, giro(function(g) return abre[girado(0, -1, g)] and abre[girado(1, 0, g)] end))
				else
					local f = (q.frestas or {})[s]
					peca(r, f and "duto_fresta" or "duto_reto", cx, cy, cz, f and giro(function(g) return girado(1, 0, g) == f end) or (ax ~= 0 and 90 or 0))
				end
			end
		end
		local nx, ny, nz, fx, fz = Dutos.ponto(r, r.L)
		no.x, no.y, no.z = nx, ny - d.PISO, nz
		no.abre = no.abre or {}
		no.abre[para(-fx, -fz)] = true
		-- rampa: uma cunha, duas chapas do pé ao alto e o teto em degraus
		for _, g in ipairs(r.segs) do
			if g.inc ~= 0 then
				local l = g.s1 - g.s0
				local x1, z1 = g.x + g.dx * l, g.z + g.dz * l
				local y1 = g.y + g.inc * l
				local a = { math.min(g.x, x1) - (g.dx == 0 and M or 0), math.max(g.x, x1) + (g.dx == 0 and M or 0), math.min(g.z, z1) - (g.dz == 0 and M or 0), math.max(g.z, z1) + (g.dz == 0 and M or 0) }
				local de, ate = math.min(g.y, y1), math.max(g.y, y1)
				table.insert(T.rampas, { amb = r.id, x0 = a[1], x1 = a[2], z0 = a[3], z1 = a[4], y0 = de + d.PISO, y1 = ate + d.PISO, sobe = para(g.dx * g.inc, g.dz * g.inc), som = "duto" })
				for _, k in ipairs(g.dx ~= 0 and { "N", "S" } or { "O", "L" }) do parede(r.id, k, a[1], a[2], de, ate + d.LADO, a[3], a[4]) end
				local n = math.floor(l / M + 0.5)
				for i = 1, n do
					local s0, s1 = l * (i - 1) / n, l * i / n
					local alto = math.max(g.y + g.inc * s0, g.y + g.inc * s1) + TETO
					local xa, xb, za, zb = g.x + g.dx * s0, g.x + g.dx * s1, g.z + g.dz * s0, g.z + g.dz * s1
					local ex, ez = g.dx == 0 and M or 0, g.dz == 0 and M or 0
					caixa(r.id, "duto_teto", math.min(xa, xb) - ex, math.max(xa, xb) + ex, alto, alto + FORRO, math.min(za, zb) - ez, math.max(za, zb) + ez)
				end
			end
		end
	end
	-- nó: um T em que os ramos se encontram
	local dono = T.ramos[1]
	celula(dono, no.x, no.z, M, M, no.y, no.y, no.abre)
	peca(dono, "duto_t", no.x, no.y, no.z, giro(function(g) return no.abre[girado(0, -1, g)] and no.abre[girado(0, 1, g)] and no.abre[girado(1, 0, g)] end))
	T.no = { x = no.x, y = no.y, z = no.z }
	return T
end

--- pedaço de duto em que o ponto está (y dos pés ao alto do corpo), ou nil
function Dutos.celula(T, x, y, z)
	for _, c in ipairs(T.celulas) do
		if x >= c.x0 and x <= c.x1 and z >= c.z0 and z <= c.z1 and y >= c.y0 - 1 and y < c.y1 + T.dados.LADO + 0.5 then return c end
	end
	return nil
end

--- lugar mais perto no eixo dos dutos -> ramo, s, distância até ele
function Dutos.onde(T, x, y, z)
	local melhor, ramo, onde = math.huge, nil, nil
	for _, r in ipairs(T.ramos) do
		for _, g in ipairs(r.segs) do
			local d = math.clamp((x - g.x) * g.dx + (z - g.z) * g.dz, 0, g.s1 - g.s0)
			local py = g.y + g.inc * d
			local q = (g.x + g.dx * d - x) ^ 2 + (g.z + g.dz * d - z) ^ 2 + math.max(math.abs(y - py - 2) - 3, 0) ^ 2
			if q < melhor - 1e-6 then melhor, ramo, onde = q, r, g.s0 + d end
		end
	end
	return ramo, onde, math.sqrt(melhor)
end

--- quanto se rasteja entre dois lugares dos dutos
function Dutos.distancia(a, sa, b, sb)
	if a == b then return math.abs(sa - sb) end
	return a.L - sa + b.L - sb
end

--- anda ds studs a partir de (a, sa) na direção de (b, sb), sem passar dele -> ramo, s
function Dutos.andar(a, sa, b, sb, ds)
	if a ~= b then
		if sa + ds < a.L then return a, sa + ds end
		ds, a, sa = ds - (a.L - sa), b, b.L
	end
	if sa < sb then return a, math.min(sb, sa + ds) end
	return a, math.max(sb, sa - ds)
end

--- o caminho de (a, sa) a (b, sb) passa pelo ponto (r, s)?
function Dutos.passaPor(a, sa, b, sb, r, s)
	if a == b then return r == a and s >= math.min(sa, sb) and s <= math.max(sa, sb) end
	return (r == a and s >= sa) or (r == b and s >= sb)
end
--- nenhuma grade do meio do caminho impede de ir de (a, sa) a (b, sb)? passa(id) = a grade não está trancada
function Dutos.livre(T, a, sa, b, sb, passa)
	for _, g in ipairs(T.dados.GRADES or {}) do
		if Dutos.passaPor(a, sa, b, sb, T.porId[g.ramo], g.s) and not passa(g.id) then return false end
	end
	return true
end

--- quem está em (a, sa) ainda sai por alguma boca sem que quem vem de (b, sb) o alcance? V = { foge, segue (studs/s dos dois), pega (até onde chega o
--- braço), abre (s que a grade leva para sair) } -> id da boca, ou nil
function Dutos.saida(T, a, sa, b, sb, V, passa)
	sb = math.max(sb, 0) -- ajoelhado do lado de fora, também tapa a boca
	for _, r in ipairs(T.ramos) do
		if passa(r.id) and not Dutos.passaPor(a, sa, r, 0, b, sb) and Dutos.livre(T, a, sa, r, 0, passa) then
			local total = Dutos.distancia(a, sa, r, 0)
			-- onde os dois caminhos se encontram: no nó, se ele vem do terceiro ramo; senão ele já vem atrás
			local ate, dele = 0, Dutos.distancia(a, sa, b, sb)
			if a ~= r and b ~= a then ate, dele = a.L - sa, b.L - sb end
			if (dele - V.pega) / V.segue > ate / V.foge and (dele + total - ate - V.pega) / V.segue > total / V.foge + V.abre then return r.id end
		end
	end
	return nil
end

--- em frente a uma boca aberta, tão perto que ficar em pé poria o corpo dentro da chapa? -> ramo. aberta(id) diz se a grade já saiu
function Dutos.soleira(T, x, y, z, dist, aberta)
	for _, r in ipairs(T.ramos) do
		local px, py, pz, dx, dz = Dutos.ponto(r, 0)
		local f, l = (px - x) * dx + (pz - z) * dz, math.abs((x - px) * dz) + math.abs((z - pz) * dx)
		if f > -0.6 and f <= dist and l < T.dados.LADO / 2 + 0.4 and y > py - 2 and y < py + T.dados.LADO + 1 and aberta(r.id) then return r end
	end
	return nil
end

return Dutos
