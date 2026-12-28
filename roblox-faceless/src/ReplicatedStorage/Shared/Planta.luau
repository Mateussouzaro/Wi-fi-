-- Planta: transforma Shared/HotelDados em geometria pura (Story: FACELESS-SISTEMAS). Sem Roblox: roda igual nos testes.
-- Planta.montar(dados) -> { ambientes, porId, vaos, paredes, pisos, tetos, lances, itens, itemPorId, caixas, rampas } (com cache; sem
-- dados = o hotel). As consultas (sala, ponto, livre...) usam a última planta montada.
-- Ângulos em graus, como CFrame.Angles(0, rad, 0): 0 = frente para o norte (-Z), 90 = oeste, 180 = sul, 270 = leste.
local Planta = {}
local HotelDados = require(script.Parent.HotelDados)
local Kit = require(script.Parent.Kit)
local Dutos = require(script.Parent.Dutos)

local ROT = { N = 0, O = 90, S = 180, L = 270 }
local VET = { N = { 0, -1 }, S = { 0, 1 }, O = { -1, 0 }, L = { 1, 0 } } -- vetor (x, z) de cada direção
local DENTRO = { N = "S", S = "N", O = "L", L = "O" } -- parede N olha para o sul (para dentro da sala)
local LADOS = { "N", "S", "O", "L" }
Planta.ROT, Planta.VET, Planta.DENTRO, Planta.LADOS = ROT, VET, DENTRO, LADOS
Planta.VAO = { porta = { 2.5, 0, 8.5 }, arco = { 4, 0, 10.5 }, janela = { 2.5, 2.5, 9.5 }, duto = { 2.5, 0, 5 }, passagem = { 2.2, 0, 7.5 } } -- meia largura, base, topo

--- ângulo de uma direção ("N|S|L|O") ou o próprio número
function Planta.rot(r)
	if type(r) == "string" then return ROT[r] end
	return r or 0
end

--- vetor local (dx, dz) girado em Y
function Planta.girar(dx, dz, graus)
	local a = math.rad(graus)
	local c, s = math.cos(a), math.sin(a)
	return dx * c + dz * s, -dx * s + dz * c
end

local function direcao(x, z)
	if math.abs(x) > math.abs(z) then return x > 0 and "L" or "O" end
	return z > 0 and "S" or "N"
end

------------------------------------------------------------------------------------------------- quartos -> ambientes
local REF = { N = { 1, 0, 0, -1 }, S = { -1, 0, 0, 1 }, L = { 0, 1, 1, 0 }, O = { 0, -1, -1, 0 } } -- u (direita) e p (para dentro)

--- referencial do quarto: mundo(u, p), lado("P|F|E|D") -> lado do mundo, retangulo(u0, p0, u1, p1)
function Planta.referencial(q)
	local m = REF[q.entra]
	local f = {}
	function f.mundo(u, p) return q.x + u * m[1] + p * m[3], q.z + u * m[2] + p * m[4] end
	function f.lado(l)
		if l == "P" then return DENTRO[direcao(m[3], m[4])] end
		if l == "F" then return direcao(m[3], m[4]) end
		if l == "E" then return DENTRO[direcao(m[1], m[2])] end
		return direcao(m[1], m[2])
	end
	function f.retangulo(u0, p0, u1, p1)
		local ax, az = f.mundo(u0, p0)
		local bx, bz = f.mundo(u1, p1)
		return math.min(ax, bx), math.min(az, bz), math.max(ax, bx), math.max(az, bz)
	end
	-- coordenada do mundo ao longo de uma parede local (u em P/F, p em E/D)
	function f.ao_longo(l, c)
		local x, z
		if l == "P" or l == "F" then x, z = f.mundo(c, 0) else x, z = f.mundo(0, c) end
		local w = f.lado(l)
		return (w == "N" or w == "S") and x or z
	end
	f.base = ROT[direcao(m[3], m[4])]
	return f
end

local function vaoLocal(f, id, plano, valor, c, dados)
	local x, z
	if plano == "p" then x, z = f.mundo(c, valor) else x, z = f.mundo(valor, c) end
	local wx, wz = 0, 0
	if plano == "p" then wx, wz = f.mundo(1, 0) else wx, wz = f.mundo(0, 1) end
	local ox, oz = f.mundo(0, 0)
	dados.id = id
	if math.abs(wx - ox) > math.abs(wz - oz) then dados.eixo, dados.pos, dados.c = "z", z, x else dados.eixo, dados.pos, dados.c = "x", x, z end
	return dados
end

local function expandirQuarto(q, ambs, vaos, itens)
	local f = Planta.referencial(q)
	local function amb(id, nome, en, u0, p0, u1, p1, parede, piso)
		local x0, z0, x1, z1 = f.retangulo(u0, p0, u1, p1)
		table.insert(ambs, { id = id, nome = nome, en = en, x0 = x0, z0 = z0, x1 = x1, z1 = z1, y = q.y or 14, alt = 12, parede = parede, piso = piso, teto = "teto_gesso", luz = "andar",
			som = parede == "banheiro" and "azulejo" or q.som, quarto = q.id, tinta = parede == "quarto" and q.tinta or nil, tetoE = q.tetoE, molhado = q.molhado })
	end
	amb(q.id, "Quarto " .. q.numero, "Room " .. q.numero, 0, 10, q.larg, 25, "quarto", q.piso)
	amb(q.id .. "h", "Quarto " .. q.numero, "Room " .. q.numero, 0, 0, 10, 10, "quarto", q.piso)
	amb(q.id .. "b", "Banheiro " .. q.numero, "Bathroom " .. q.numero, 10, 0, q.larg, 10, "banheiro", "ladrilho_banheiro")
	table.insert(vaos, vaoLocal(f, q.id, "p", 0, 5, { y = q.y or 14, tipo = "porta", porta = "porta_quarto", frente = f.lado("P"), numero = q.numero, e = q.arranhado and "b" or nil }))
	table.insert(vaos, vaoLocal(f, q.id .. "b", "u", 10, 5, { y = q.y or 14, tipo = "porta", porta = "porta_banheiro", semFolha = true, frente = f.lado("E") }))
	table.insert(vaos, vaoLocal(f, q.id .. "j", "p", 10, 5, { y = q.y or 14, tipo = "vazio", larg = 10 }))
	local function converter(lista, destino)
		itens[destino] = itens[destino] or {}
		for _, it in ipairs(lista) do
			local n = {}
			for k, v in pairs(it) do n[k] = v end
			if it.lado then
				n.lado, n.c = f.lado(it.lado), f.ao_longo(it.lado, it.c)
				if it[1] == "cortina" then table.insert(vaos, vaoLocal(f, "j_" .. q.id, "p", 25, it.c, { y = q.y or 14, tipo = "janela" })) end
			else
				n.x, n.z = f.mundo(it.u, it.p)
				n.r = type(it.r) == "string" and ROT[f.lado(it.r)] or f.base + (it.r or 0)
			end
			-- itens do hall ficam no ambiente do hall
			local alvo = destino
			if destino == q.id and ((it.p and it.p < 10) or ((it.lado == "E" or it.lado == "D") and it.c < 10) or it.lado == "P") then alvo = q.id .. "h" end
			itens[alvo] = itens[alvo] or {}
			table.insert(itens[alvo], n)
		end
	end
	converter(q.itens, q.id)
	converter(q.banho, q.id .. "b")
end

------------------------------------------------------------------------------------------------------- paredes
--- camadas de parede de um ambiente: fileiras de 12 com a faixa de 2 entre elas (26 = 12 + 2 + 12)
function Planta.camadas(a)
	if a.alt <= 12 then return { { y = a.y, alt = a.alt } } end
	return { { y = a.y, alt = 12 }, { y = a.y + 12, alt = 2, friso = true }, { y = a.y + 14, alt = 12 } }
end

--- plano de um lado: eixo, posição, início, fim, normal (para dentro)
function Planta.lado(a, l)
	local n = VET[DENTRO[l]]
	if l == "N" then return { eixo = "z", pos = a.z0, de = a.x0, ate = a.x1, nx = n[1], nz = n[2] } end
	if l == "S" then return { eixo = "z", pos = a.z1, de = a.x0, ate = a.x1, nx = n[1], nz = n[2] } end
	if l == "O" then return { eixo = "x", pos = a.x0, de = a.z0, ate = a.z1, nx = n[1], nz = n[2] } end
	return { eixo = "x", pos = a.x1, de = a.z0, ate = a.z1, nx = n[1], nz = n[2] }
end

-- quanto o desenho da parede avança além do plano (rodapé, lambri, cornija), por altura a partir do pé de cada fileira: { de, até, studs }
local RELEVO = {
	saguao = { { 0, 5.6, 0.25 }, { 9.9, 12, 0.56 } }, corredor = { { 0, 3.8, 0.25 }, { 10.9, 12, 0.56 } }, escritorio = { { 0, 3.8, 0.25 }, { 10.9, 12, 0.56 } },
	quarto = { { 0, 1.3, 0.22 }, { 8.4, 9.2, 0.14 }, { 11.4, 12, 0.34 } }, banheiro = { { 0, 0.9, 0.12 }, { 5.9, 7.2, 0.13 } },
	tecnico = { { 0, 0.8, 0.16 }, { 7.9, 8.2, 0.12 }, { 10.9, 11.8, 0.29 } }, concreto = { { 0, 0.8, 0.1 } },
}
local FRISO = 0.4
local POSTE = { saguao = { 0.5, 0.25 } } -- pilastra nas duas pontas de cada módulo: { largura, avanço }
local SOLTAS = { cortina = true } -- pende do varão, longe da parede: não recua
--- maior relevo da parede do ambiente entre as alturas y0 e y1 (a partir do piso dele): o recuo de tudo que é pendurado nela.
--- trecho = { P, lado, c0, c1 } também conta as pilastras do lado que a peça cobre
function Planta.relevo(a, y0, y1, trecho)
	local r = 0
	local poste = trecho and POSTE[a.parede]
	if poste then
		for _, p in ipairs(trecho[1].paredes) do
			if p.amb == a.id and p.lado == trecho[2] and not p.friso and y0 < p.y - a.y + p.alt and y1 > p.y - a.y then
				local de, ate = p.c - p.larg / 2, p.c + p.larg / 2
				if (trecho[3] < de + poste[1] and trecho[4] > de) or (trecho[4] > ate - poste[1] and trecho[3] < ate) then r = poste[2] end
			end
		end
	end
	for _, cam in ipairs(Planta.camadas(a)) do
		local pe = cam.y - a.y
		for _, f in ipairs(cam.friso and { { 0, 2, a.parede == "saguao" and FRISO or 0 } } or RELEVO[a.parede] or {}) do
			if y0 < pe + f[2] and y1 > pe + f[1] then r = math.max(r, f[3]) end
		end
	end
	return r
end

local function meia(v) return v.tipo == "vazio" and v.larg / 2 or 5 end
Planta.meiaCelula = meia

--- vãos que caem num lado e camada, em ordem
function Planta.vaosDoLado(vaos, s, y)
	local t = {}
	for _, v in ipairs(vaos) do
		if v.eixo == s.eixo and v.pos == s.pos and v.y == y and v.c > s.de and v.c < s.ate then table.insert(t, v) end
	end
	table.sort(t, function(a, b) return a.c < b.c end)
	return t
end

local function ponto2d(s, c, afast)
	if s.eixo == "z" then return c, s.pos + s.nz * afast end
	return s.pos + s.nx * afast, c
end

local function paredesDe(a, vaos, P)
	for _, l in ipairs(LADOS) do
		if not (a.aberto and a.aberto[l]) then
			local s = Planta.lado(a, l)
			local rot = ROT[DENTRO[l]]
			for _, cam in ipairs(Planta.camadas(a)) do
				local lista = cam.friso and {} or Planta.vaosDoLado(vaos, s, cam.y)
				local function celula(c, larg, tipo, v)
					local x, z = ponto2d(s, c, 0)
					table.insert(P.paredes, { amb = a.id, lado = l, acab = a.parede, tipo = tipo, larg = larg, x = x, y = cam.y, z = z, c = c, rot = rot, alt = cam.alt, friso = cam.friso, vao = v, tinta = a.tinta })
				end
				local function cheio(de, ate) -- módulos de 10 e um de 5 para acertar
					while ate - de >= 10 do
						celula(de + 5, 10, "10")
						de = de + 10
					end
					if ate - de >= 5 then celula(de + 2.5, 5, "5") end
				end
				local em = s.de
				for _, v in ipairs(lista) do
					cheio(em, v.c - meia(v))
					-- sem módulo de janela neste acabamento, usa o de porta e Hotel fecha o peitoril
					if v.tipo ~= "vazio" then celula(v.c, 10, v.modulo and v.modulo[a.id] or v.passa and not Kit["parede_" .. a.parede .. "_janela"] and "porta" or v.tipo, v) end
					em = v.c + meia(v)
				end
				cheio(em, s.ate)
				-- colisão: trechos cheios + vergas (0,5 de espessura, do eixo para dentro)
				local function caixa(de, ate, y0, y1, tipo)
					if ate - de < 0.01 or y1 - y0 < 0.01 then return end
					local x, z = ponto2d(s, (de + ate) / 2, 0.25)
					local sx, sz = 0.5, ate - de
					if s.eixo == "z" then sx, sz = ate - de, 0.5 end
					table.insert(P.caixas, { x = x, y = (y0 + y1) / 2, z = z, sx = sx, sy = y1 - y0, sz = sz, tipo = tipo or "parede", amb = a.id, som = a.parede })
				end
				-- miolo: chapa fina e opaca no eixo da parede, recortada nos vãos; uma emenda do módulo mostra o miolo, e não o vazio.
				-- Um fio (F) longe do batente e do piso de cima, senão as faces caem no mesmo plano e piscam
				local F = 0.02
				local function miolo(de, ate, y0, y1)
					if ate - de < 0.01 or y1 - y0 < 0.01 then return end
					local x, z = ponto2d(s, (de + ate) / 2, 0.02)
					table.insert(P.miolos, { x = x, y = (y0 + y1) / 2, z = z, sx = s.eixo == "z" and ate - de or 0.03, sy = y1 - y0, sz = s.eixo == "z" and 0.03 or ate - de, amb = a.id })
				end
				local topo, mi = cam.y + cam.alt, s.de
				for _, v in ipairs(lista) do
					local q = v.fura or v.tipo == "vazio" and { v.larg / 2, 0, cam.alt } or Planta.VAO[v.tipo]
					local m = q[1] + F
					miolo(mi, v.c - m, cam.y - 2 * F, topo - F)
					miolo(v.c - m, v.c + m, cam.y - 2 * F, cam.y + q[2] - F)
					miolo(v.c - m, v.c + m, cam.y + q[3] + F, topo - F)
					mi = v.c + m
				end
				miolo(mi, s.ate, cam.y - 2 * F, topo - F)
				local ini = s.de
				for _, v in ipairs(lista) do
					if v.passa then
						local m, y0, y1 = v.passa[1], cam.y + v.passa[2], cam.y + v.passa[3]
						caixa(ini, v.c - m, cam.y, cam.y + cam.alt)
						caixa(v.c - m, v.c + m, cam.y, y0)
						caixa(v.c - m, v.c + m, y1, cam.y + cam.alt)
						caixa(v.c - m, v.c + m, y0, y1, "guarda")
						ini = v.c + m
					elseif v.tipo ~= "janela" then
						local m = v.tipo == "vazio" and v.larg / 2 or Planta.VAO[v.tipo][1]
						caixa(ini, v.c - m, cam.y, cam.y + cam.alt)
						if v.tipo ~= "vazio" then caixa(v.c - m, v.c + m, cam.y + Planta.VAO[v.tipo][3], cam.y + cam.alt, v.tipo == "duto" and "duto_teto" or nil) end -- quem entra agachado no duto não esbarra na verga
						ini = v.c + m
					end
				end
				caixa(ini, s.ate, cam.y, cam.y + cam.alt)
			end
		end
	end
end

--------------------------------------------------------------------------------------------------------- pisos e tetos
local function laje(P, x0, z0, x1, z1, topo, esp, tipo, amb)
	table.insert(P.caixas, { x = (x0 + x1) / 2, y = topo - esp / 2, z = (z0 + z1) / 2, sx = x1 - x0, sy = esp, sz = z1 - z0, tipo = tipo, amb = amb })
end

local function pisosDe(a, P)
	for _, r in ipairs(a.pisos or { { x0 = a.x0, z0 = a.z0, x1 = a.x1, z1 = a.z1, y = a.y } }) do
		table.insert(P.pisos, { amb = a.id, x0 = r.x0, z0 = r.z0, x1 = r.x1, z1 = r.z1, y = r.y, mat = a.piso, som = a.som })
		laje(P, r.x0, r.z0, r.x1, r.z1, r.y, 1, "piso", a.id)
	end
	for _, r in ipairs(a.plataformas or {}) do
		table.insert(P.plataformas, { amb = a.id, x0 = r.x0, z0 = r.z0, x1 = r.x1, z1 = r.z1, y = r.y, esp = r.esp, mat = r.piso, lado = r.lado, base = r.base, forro = r.forro })
		if not r.base then table.insert(P.pisos, { amb = a.id, x0 = r.x0, z0 = r.z0, x1 = r.x1, z1 = r.z1, y = r.y, mat = r.piso, som = "carpete" }) end
		laje(P, r.x0, r.z0, r.x1, r.z1, r.y, r.esp, "plataforma", a.id)
	end
	for _, l in ipairs(a.lances or {}) do
		table.insert(P.lances, { amb = a.id, x = l.x, z = l.z, y = l.y, rot = ROT[l.r], r = l.r, tipo = l.tipo })
		local vx, vz = VET[l.r][1], VET[l.r][2]
		local cx, cz = l.x + vx * 5, l.z + vz * 5
		table.insert(P.rampas, { amb = a.id, x0 = cx - 5, z0 = cz - 5, x1 = cx + 5, z1 = cz + 5, y0 = l.y, y1 = l.y + 7, sobe = l.r, som = l.tipo == "nobre" and "madeira" or "concreto" })
	end
	for _, r in ipairs(a.rampas or {}) do
		table.insert(P.rampas, { amb = a.id, x0 = r.x0, z0 = r.z0, x1 = r.x1, z1 = r.z1, y0 = r.y0, y1 = r.y1, sobe = "L", lisa = true, som = "concreto" })
	end
	if a.teto then
		table.insert(P.tetos, { amb = a.id, x0 = a.x0, z0 = a.z0, x1 = a.x1, z1 = a.z1, y = a.y + a.alt, mat = a.teto, e = a.tetoE })
		laje(P, a.x0, a.z0, a.x1, a.z1, a.y + a.alt + 1, 1, "teto", a.id)
	end
end

--------------------------------------------------------------------------------------------------------------- itens
local function resolver(a, it, P, pai)
	local k = Kit[it[1]]
	assert(k, "peça fora do kit: " .. tostring(it[1]) .. " em " .. a.id)
	local esc = it.esc or 1
	local L, A, F = k.caixa[1] * esc, k.caixa[2] * esc, k.caixa[3] * esc
	local o = { chave = it[1], amb = a.id, esc = esc, e = it.e, id = it.id, livre = it.livre or k.colisao == "nenhuma", estrutura = it.estrutura, esconde = it.esconde, texto = it.texto, luz = it.luz,
		cheia = it.cheia, vao = it.vao, L = L, A = A, F = F, pivo = k.pivo, colisao = k.colisao, lado = it.lado, c = it.c }
	if pai then
		local dx, dz = Planta.girar(it.dx or 0, it.dz or 0, pai.rot)
		o.x, o.z, o.y, o.rot = pai.x + dx, pai.z + dz, pai.y + pai.A + (it.y or 0), (pai.rot + (it.r or 0)) % 360
		o.pai = pai
	elseif it.lado then
		local s = Planta.lado(a, it.lado)
		o.rot = ROT[DENTRO[it.lado]]
		if k.pivo == "parede" then
			o.x, o.z = ponto2d(s, it.c, 0.52 + (SOLTAS[it[1]] and 0 or Planta.relevo(a, (it.y or 0) - A / 2, (it.y or 0) + A / 2, { P, it.lado, it.c - L / 2, it.c + L / 2 })) + (it.d or 0))
		else
			o.x, o.z = ponto2d(s, it.c, 0.8 + F / 2 + (it.d or 0))
		end
		o.y = a.y + (it.y or 0)
	else
		o.x, o.z, o.rot = it.x, it.z, Planta.rot(it.r) % 360
		o.y = it.teto and (a.y + a.alt) or (a.y + (it.y or 0))
	end
	table.insert(P.itens, o)
	if o.id then
		assert(not P.itemPorId[o.id], "id repetido: " .. o.id)
		P.itemPorId[o.id] = o
	end
	for _, c in ipairs(it.cima or {}) do resolver(a, c, P, o) end
	for _, c in ipairs(it.volta or {}) do -- soltas no piso, em volta dele
		local dx, dz = Planta.girar(c.dx, c.dz, o.rot)
		resolver(a, { c[1], x = o.x + dx, z = o.z + dz, r = o.rot + (c.r or 0), e = c.e, id = c.id }, P).volta = o
	end
	return o
end

--- linha de canos que acaba no meio do teto: em cada ponta solta entra um cotovelo que sobe e some no forro
local function pontasDeCano(P)
	local pontas = {}
	for _, o in ipairs(P.itens) do
		for s = -1, o.chave == "tubos_10" and 1 or -2, 2 do
			local ux, uz = Planta.girar(s, 0, o.rot)
			table.insert(pontas, { o = o, s = s, ux = ux, uz = uz, x = o.x + ux * o.L / 2, z = o.z + uz * o.L / 2 })
		end
	end
	for _, q in ipairs(pontas) do
		local a = P.porId[q.o.amb]
		local ateParede = q.ux > 0.5 and a.x1 - q.x or q.ux < -0.5 and q.x - a.x0 or q.uz > 0.5 and a.z1 - q.z or q.z - a.z0
		local solta = ateParede > 0.8
		for _, r in ipairs(pontas) do
			if r ~= q and r.o.amb == q.o.amb and math.abs(r.x - q.x) + math.abs(r.z - q.z) < 1 then solta = false end
		end
		if solta then resolver(a, { q.s > 0 and "tubos_curva_d" or "tubos_curva_e", x = q.x, z = q.z, r = q.o.rot, teto = true }, P) end
	end
end

--- caixa do item em coordenadas do mundo: cx, cy, cz, meia largura, meia altura, meia profundidade, rot
function Planta.caixaDoItem(o)
	local cy = o.y + o.A / 2
	local dz = 0
	if o.pivo == "parede" then
		cy, dz = o.y, -o.F / 2
	elseif o.pivo == "teto" then
		cy = o.y - o.A / 2
	elseif o.pivo == "lance" then
		dz = -o.F / 2
	end
	local x, z = Planta.girar(0, dz, o.rot)
	return o.x + x, cy, o.z + z, o.L / 2, o.A / 2, o.F / 2, o.rot
end

local PISO_ARMARIO = 0.7 -- altura do fundo de madeira de guarda_roupa_fundo (design/kit.md 4.1)
-- colisão por tipo: lista de caixas locais { x, y, z, sx, sy, sz } no referencial da peça (pivô chao)
local function colisaoLocal(o)
	local L, A, F = o.L, o.A, o.F
	if o.colisao == "cama" then return { { 0, A * 0.55, 0, L, A * 0.16, F }, { 0, A / 2, F / 2 - 0.25, L, A, 0.5 } } end -- estrado + cabeceira: vão livre embaixo
	if o.colisao == "armario" then
		local t = { { 0, A / 2, F / 2 - 0.15, L, A, 0.3, abre = o.vao }, { -L / 2 + 0.15, A / 2, 0, 0.3, A, F }, { L / 2 - 0.15, A / 2, 0, 0.3, A, F }, { 0, A - 0.15, 0, L, 0.3, F }, { 0, A / 2, -F / 2 + 0.15, L, A, 0.3, abre = o.vao } }
		if o.vao then table.insert(t, { 0, PISO_ARMARIO / 2, 0, L, PISO_ARMARIO, F }) end -- aberto, passa-se por dentro dele: a frente e o fundo somem (abre), o piso de madeira fica
		return t
	end
	if o.colisao == "cabine" then
		return { { -L / 2 + 0.15, A / 2, 0, 0.3, A, F }, { L / 2 - 0.15, A / 2, 0, 0.3, A, F }, { 0, A - 0.15, 0, L, 0.3, F } }
	end
	if o.colisao == "guarita" then
		local a, b = L / 2, F / 2
		return { { 0, A / 2, b - 0.2, L, A, 0.4 }, { -a + 0.2, A / 2, 0, 0.4, A, F }, { a - 0.2, A / 2, 0, 0.4, A, F }, { 0, A - 0.25, 0, L, 0.5, F }, { -(a + 1.8) / 2, A / 2, -b + 0.2, a - 1.8, A, 0.4 }, { (a + 1.8) / 2, A / 2, -b + 0.2, a - 1.8, A, 0.4 } }
	end
	if o.colisao == "cancela" then return { { 0, 1.85, 5.34, 1.4, 3.7, 1.32 } } end -- o gabinete do motor; pelo braço quebrado se passa
	if o.colisao == "guarda" then return { { 0, 4, 0, L, 8, F } } end -- guarda-corpo: mais alto que o desenho para ninguém cair
	if o.colisao == "caixa" then return { { 0, A / 2, 0, L, A, F } } end
	return {}
end

-- panos do varal { x, y do meio, largura, altura } (design/kit.md 4.12), medidos na malha: tapam a visão dele e não seguram ninguém
local PANOS = { varal_lencois = { { -3.28, -5.05, 3.06, 8.85 }, { -0.03, -5.2, 3.08, 9.1 }, { 3.27, -4.95, 3.1, 8.6 } },
	varal_lencois_b = { { -3.09, -4.86, 3.42, 8.48 }, { -0.05, -3.78, 2.7, 6.32 }, { 3.1, -5.15, 3.4, 9.07 } } }
--- os panos de uma peça { x, y do meio, largura, altura }, no referencial dela; e = estrago (a malha gasta tem outros panos)
function Planta.panos(chave, e) return PANOS[e and chave .. "_" .. e or chave] or PANOS[chave] or {} end

local function colisoesDosItens(P)
	for _, o in ipairs(P.itens) do
		for i, c in ipairs(Planta.panos(o.chave, o.e)) do
			local x, z = Planta.girar(c[1], 0, o.rot)
			table.insert(P.caixas, { x = o.x + x, y = o.y + c[2], z = o.z + z, sx = c[3], sy = c[4], sz = 0.3, rot = o.rot, tipo = "pano", amb = o.amb, item = o, i = i })
		end
		if o.chave == "balaustrada_lance" then -- inclinada: três degraus de caixa bastam para segurar o corpo
			for i = 0, 3 do
				local x, z = Planta.girar(0, -1.25 - i * 2.5, o.rot)
				local bx, bz = Planta.girar(o.L, 2.5, o.rot)
				table.insert(P.caixas, { x = o.x + x, y = o.y + 4 + i * 1.75, z = o.z + z, sx = math.abs(bx), sy = 8, sz = math.abs(bz), tipo = "guarda", amb = o.amb })
			end
		elseif not o.pai and not o.livre then
			for _, c in ipairs(colisaoLocal(o)) do
				local x, z = Planta.girar(c[1], c[3], o.rot)
				table.insert(P.caixas, { x = o.x + x, y = o.y + c[2], z = o.z + z, sx = c[4], sy = c[5], sz = c[6], rot = o.rot, tipo = o.colisao == "guarda" and "guarda" or "movel", chave = o.chave, amb = o.amb, item = o, abre = c.abre })
			end
		end
	end
end

-- canto vivo: no fim de um vão sem parede sobra um entalhe de 0,5 x 0,5 onde as metades das duas paredes não se encontram
local GIRO = { ["1,-1"] = 0, ["-1,-1"] = 90, ["-1,1"] = 180, ["1,1"] = 270 }
local function quinasDe(P)
	P.quinas = {}
	local function faixa(x, z, y) -- o ponto está dentro de uma metade de parede desta fileira?
		for _, w in ipairs(P.paredes) do
			if w.y == y and not w.friso then
				local s = Planta.lado(P.porId[w.amb], w.lado)
				local ao, fundo = x, (z - s.pos) * s.nz
				if s.eixo == "x" then ao, fundo = z, (x - s.pos) * s.nx end
				if math.abs(ao - w.c) < w.larg / 2 and fundo > 0 and fundo < 0.5 then return true end
			end
		end
		return false
	end
	local function sala(x, z, y)
		for _, a in ipairs(P.ambientes) do
			if x > a.x0 and x < a.x1 and z > a.z0 and z < a.z1 and y >= a.y and y < a.y + a.alt then return a end
		end
		return nil
	end
	local feitas = {}
	for _, v in ipairs(P.vaos) do
		for _, d in ipairs(v.tipo == "vazio" and { -v.larg / 2, v.larg / 2 } or {}) do
			local x, z = v.pos, v.c + d
			if v.eixo == "z" then x, z = v.c + d, v.pos end
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local a, k = sala(x + sx, z + sz, v.y), table.concat({ x, z, v.y, sx, sz }, "/")
					local aberto = a and not faixa(x + sx, z + sz * 0.25, v.y) and not faixa(x + sx * 0.25, z + sz, v.y)
					if aberto and not feitas[k] and (faixa(x - sx, z + sz * 0.25, v.y) or faixa(x + sx * 0.25, z - sz, v.y)) then
						feitas[k] = true
						table.insert(P.quinas, { amb = a.id, acab = a.parede, x = x, y = v.y, z = z, rot = GIRO[sx .. "," .. sz], sx = sx, sz = sz })
					end
				end
			end
		end
	end
end

--------------------------------------------------------------------------------------------------------------- montar
local cache, atual = {}, nil
--- planta completa (tabela única por conjunto de dados, não alterar)
function Planta.montar(dados)
	local D = dados or HotelDados
	if cache[D] then
		if dados or not atual then atual = cache[D] end
		return dados and cache[D] or atual
	end
	if not dados and atual then return atual end
	local P = { dados = D, ambientes = {}, porId = {}, vaos = {}, vaoPorId = {}, paredes = {}, miolos = {}, pisos = {}, plataformas = {}, tetos = {}, lances = {}, itens = {}, itemPorId = {}, caixas = {}, rampas = {} }
	local itens = {}
	for k, l in pairs(D.ITENS) do itens[k] = l end
	for _, a in ipairs(D.AMBIENTES) do table.insert(P.ambientes, a) end
	for _, v in ipairs(D.VAOS) do table.insert(P.vaos, v) end
	for _, q in ipairs(D.QUARTOS or {}) do expandirQuarto(q, P.ambientes, P.vaos, itens) end
	for _, v in ipairs(P.vaos) do
		P.vaoPorId[v.id] = v
		if v.moldura then -- a moldura do elevador estreita o arco de 8 para 6
			for s = -1, 1, 2 do
				local x, z = v.pos, v.c + s * 3.5
				if v.eixo == "z" then x, z = v.c + s * 3.5, v.pos end
				table.insert(P.caixas, { x = x, y = v.y + 5.25, z = z, sx = v.eixo == "x" and 1.5 or 1, sy = 10.5, sz = v.eixo == "x" and 1 or 1.5, tipo = "parede", amb = "moldura" })
			end
		end
	end
	for _, a in ipairs(P.ambientes) do
		P.porId[a.id] = a
		paredesDe(a, P.vaos, P)
		pisosDe(a, P)
	end
	for _, a in ipairs(P.ambientes) do
		for _, it in ipairs(itens[a.id] or {}) do resolver(a, it, P) end
	end
	pontasDeCano(P)
	colisoesDosItens(P)
	quinasDe(P)
	if D.DUTOS then -- cada ramo entra em porId como se fosse uma sala; não está em ambientes (nada de parede, móvel ou patrulha)
		P.dutos = Dutos.montar(D.DUTOS)
		for _, r in ipairs(P.dutos.ramos) do P.porId[r.id] = r end
		for _, c in ipairs(P.dutos.caixas) do table.insert(P.caixas, c) end
		for _, r in ipairs(P.dutos.rampas) do table.insert(P.rampas, r) end
	end
	cache[D], atual = P, P
	return P
end

--- ambiente que contém o ponto (y dos pés ou do corpo) ou nil; dentro da ventilação, o ramo do duto (tem duto = true)
function Planta.sala(x, y, z)
	local P = Planta.montar()
	local melhor, area
	for _, a in ipairs(P.ambientes) do
		if x >= a.x0 and x <= a.x1 and z >= a.z0 and z <= a.z1 and y >= a.y - 1 and y < a.y + a.alt + 0.5 then
			local ar = (a.x1 - a.x0) * (a.z1 - a.z0)
			if not melhor or ar < area then melhor, area = a, ar end
		end
	end
	if not melhor and P.dutos then
		local c = Dutos.celula(P.dutos, x, y, z)
		return c and P.porId[c.ramo]
	end
	return melhor
end

--- posição (x, y, z) de um ponto dos dados: { em = id do móvel, dx, dy, dz } ou { sala, x, z, y }
function Planta.ponto(p)
	local P = Planta.montar()
	if p.em then
		local o = P.itemPorId[p.em]
		assert(o, "móvel não encontrado: " .. tostring(p.em))
		local dx, dz = Planta.girar(p.dx or 0, p.dz or 0, o.rot)
		local topo = o.pivo == "parede" and (o.y + o.A / 2) or (o.y + o.A)
		return o.x + dx, topo + (p.dy or 0), o.z + dz, o
	end
	local a = p.sala and P.porId[p.sala]
	return p.x, (a and a.y or 0) + (p.y or 0), p.z
end

-- portas que deixam ver do outro lado mesmo fechadas: a da segurança tem visor e as arrombadas têm buraco
local VAZADAS = { porta_seguranca = true, porta_quarto_b = true, porta_corta_fogo_c = true }
--- fechado, este vão ainda deixa ver o outro lado? (só o batente, visor, buraco na folha)
function Planta.vazado(v)
	return v.semFolha == true or v.porta ~= nil and (VAZADAS[v.porta] or VAZADAS[v.porta .. "_" .. (v.e or "")]) == true
end

--- salas dos dois lados de um vão (a segunda é nil quando dá para fora)
function Planta.salasDoVao(v)
	local P = Planta.montar()
	local t = {}
	for _, a in ipairs(P.ambientes) do
		for _, l in ipairs(LADOS) do
			local s = Planta.lado(a, l)
			if s.eixo == v.eixo and s.pos == v.pos and v.c > s.de and v.c < s.ate then
				for _, cam in ipairs(Planta.camadas(a)) do
					if not cam.friso and cam.y == v.y then table.insert(t, a) end
				end
			end
		end
	end
	return t[1], t[2], #t
end

local NO = { id = "duto_no", tipo = "duto" } -- a passagem de um ramo a outro
--- salas que se alcançam andando a partir de uma, passando só pelos vãos que passa(v) aceita (tipo "duto" = ventilação) -> { [id] = true }
function Planta.alcance(de, passa)
	local P = Planta.montar()
	if not P.grafo then
		P.grafo = {}
		for _, a in ipairs(P.ambientes) do P.grafo[a.id] = {} end
		for _, v in ipairs(P.vaos) do
			local a, b = Planta.salasDoVao(v)
			if a and b then
				table.insert(P.grafo[a.id], { b.id, v })
				table.insert(P.grafo[b.id], { a.id, v })
			end
		end
		for _, r in ipairs(P.dutos and P.dutos.ramos or {}) do
			local v = P.vaoPorId[r.id]
			local a = Planta.salasDoVao(v)
			P.grafo[r.id] = { { a.id, v } }
			table.insert(P.grafo[a.id], { r.id, v })
			for _, q in ipairs(P.dutos.ramos) do if q ~= r then table.insert(P.grafo[r.id], { q.id, NO }) end end
		end
	end
	local vistos, fila = { [de] = true }, { de }
	while #fila > 0 do
		for _, e in ipairs(P.grafo[table.remove(fila)] or {}) do
			if not vistos[e[1]] and passa(e[2]) then
				vistos[e[1]] = true
				table.insert(fila, e[1])
			end
		end
	end
	return vistos
end

--- o corpo (raio, altura) cabe em pé neste ponto? (contra as caixas de colisão, sem rampas)
function Planta.livre(x, y, z, raio, alto)
	for _, c in ipairs(Planta.montar().caixas) do
		if c.tipo ~= "piso" and c.tipo ~= "pano" and c.y + c.sy / 2 > y + 0.6 and c.y - c.sy / 2 < y + alto then
			local dx, dz = Planta.girar(x - c.x, z - c.z, -(c.rot or 0))
			if math.max(math.abs(dx) - c.sx / 2, 0) ^ 2 + math.max(math.abs(dz) - c.sz / 2, 0) ^ 2 < raio * raio then return false end
		end
	end
	return true
end

local function sobreMovel(x, y, z) -- y é o tampo de um móvel, e não o piso?
	for _, c in ipairs(Planta.montar().caixas) do
		if c.tipo == "movel" and math.abs(c.y + c.sy / 2 - y) < 0.6 then
			local dx, dz = Planta.girar(x - c.x, z - c.z, -(c.rot or 0))
			if math.abs(dx) < c.sx / 2 and math.abs(dz) < c.sz / 2 then return true end
		end
	end
	return false
end
--- lugares em volta de (x, z) em que um corpo (raio, altura) cabe em pé: na mesma sala (sem parede no meio: cada sala é um retângulo), do mais
--- perto ao mais longe, separados entre si e no máximo n. y é o piso ali: o ponto pode estar dentro de um móvel, em cima dele ou num canto apertado. chao(x, y, z) -> altura do piso ou nil
function Planta.aoLado(x, y, z, raio, alto, n, chao)
	local s, l = Planta.sala(x, y + 1, z), {}
	if not s then return l end
	for k = 1, 6 do
		local r = k * 1.5
		local voltas = 4 + k * 4
		for i = 1, voltas do
			local a = 2 * math.pi * (i + k * 0.5) / voltas
			local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
			local novo = Planta.sala(px, y + 1, pz) == s
			for _, o in ipairs(l) do if (o[1] - px) ^ 2 + (o[3] - pz) ^ 2 < 2.8 ^ 2 then novo = false end end
			local h = novo and chao(px, y + 1.5, pz)
			if h and h < y + 1 and h > y - 6 and Planta.livre(px, h, pz, raio, alto) and not sobreMovel(px, h, pz) then
				table.insert(l, { px, h, pz })
				if #l >= n then return l end
			end
		end
	end
	return l
end

-- olho de quem se esconde, por peça: x da fresta (armários) ou altura (debaixo da mesa: entre o piso e a barra da toalha, que acaba a 0,73)
local FRESTA, OLHO = { armario_metal = -1.2, geladeira_industrial = -1.5 }, { mesa_banquete = 0.45 }
local DEITA = { mesa_exame = 0.6 } -- a mesa é curta: quem deita embaixo fica um pouco para o lado da cabeça, para o pé não sobrar
--- esconderijo de um móvel: { tipo, x, y, z (corpo), ex, ey, ez (entrada no piso), fx, fz (para onde olha), ox, oy, oz (olho atrás da fresta),
---   dx, dz (cama: para onde fica a cabeça de quem deita, ao longo dela) }
function Planta.esconderijo(o)
	local arm = o.colisao == "armario"
	local lados = arm and { { 0, -o.F / 2 - 2.2, 0, -1 } } or { { -o.L / 2 - 2.1, -0.6, -1, 0 }, { o.L / 2 + 2.1, -0.6, 1, 0 }, { 0, -o.F / 2 - 2.1, 0, -1 } }
	if o.chave == "mesa_exame" then table.remove(lados, 1) end -- o lençol dela cai do lado -X
	local a = Planta.montar().porId[o.amb]
	for _, l in ipairs(lados) do
		local dx, dz = Planta.girar(l[1], l[2], o.rot)
		local x, z = o.x + dx, o.z + dz
		local s = Planta.sala(x, o.y + 1, z)
		if s and (s.id == a.id or s.quarto == a.quarto and s.quarto ~= nil) and Planta.livre(x, o.y, z, 1.3, 5) then
			local fx, fz = Planta.girar(l[3], l[4], o.rot)
			local ox, oy, oz = o.x + dx - fx * 2.8, o.y + (OLHO[o.chave] or 1.05), o.z + dz - fz * 2.8 -- cama: 0,7 para dentro da beirada
			if arm then -- atrás da fresta: no meio do guarda-roupa, do lado oposto à dobradiça no armário de metal
				local lx, lz = Planta.girar(FRESTA[o.chave] or 0, -0.65, o.rot)
				ox, oy, oz = o.x + lx, o.y + 5, o.z + lz
			end
			local cx, cz = Planta.girar(0, 1, o.rot)
			local k = DEITA[o.chave] or 0
			return { tipo = arm and "armario" or "cama", x = o.x + cx * k, y = o.y + (arm and 3.2 or 1.15), z = o.z + cz * k, ex = x, ey = o.y, ez = z, fx = fx, fz = fz, ox = ox, oy = oy, oz = oz, dx = cx, dz = cz }
		end
	end
	return nil
end

return Planta
