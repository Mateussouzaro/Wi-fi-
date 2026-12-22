-- FACELESS-SISTEMAS: a planta em dados. Nenhuma sala sem saída, vãos alinhados às duas salas, nada sobreposto, portas livres e
-- cada objetivo alcançável na ordem do capítulo (e só depois da tranca certa), com o agente de raio 1,5 e altura 5.
dofile("tests/comum.lua")
dofile("tests/grade.lua")
local D = require(SHARED.HotelDados)
local Planta = require(SHARED.Planta)
local Kit = require(SHARED.Kit)
local P = Planta.montar()

-- 1. salas: medidas na malha de 5 e volumes disjuntos
for _, a in ipairs(P.ambientes) do
	check(a.x0 % 5 == 0 and a.z0 % 5 == 0 and a.x1 % 5 == 0 and a.z1 % 5 == 0 and a.x1 - a.x0 >= 10 and a.z1 - a.z0 >= 10, a.id .. " na malha de 5")
	check(a.nome and a.en and a.parede and a.piso and a.luz and a.som, a.id .. " tem nome PT/EN, acabamento, luz e som")
end
for i, a in ipairs(P.ambientes) do
	for j = i + 1, #P.ambientes do
		local b = P.ambientes[j]
		local dentro = a.x0 < b.x1 and b.x0 < a.x1 and a.z0 < b.z1 and b.z0 < a.z1 and a.y < b.y + b.alt and b.y < a.y + a.alt
		check(not dentro, a.id .. " e " .. b.id .. " não se sobrepõem")
	end
end

-- 2. vãos: em cima da divisa das duas salas, módulo inteiro dentro das duas, sem se sobrepor
local grau, viz = {}, {}
for _, v in ipairs(P.vaos) do
	local a, b, n = Planta.salasDoVao(v)
	if v.fora or v.tipo == "janela" then
		check(n == 1, v.id .. ": dá para fora de uma sala só (" .. n .. ")")
	else
		check(n == 2, v.id .. ": une duas salas (" .. n .. ")")
		if a and b then
			grau[a.id], grau[b.id] = (grau[a.id] or 0) + 1, (grau[b.id] or 0) + 1
			viz[a.id], viz[b.id] = viz[a.id] or {}, viz[b.id] or {}
			viz[a.id][b.id], viz[b.id][a.id] = true, true
		end
	end
	local m = Planta.meiaCelula(v)
	for _, s in ipairs({ a, b }) do
		for _, l in ipairs(Planta.LADOS) do
			local w = Planta.lado(s, l)
			if w.eixo == v.eixo and w.pos == v.pos and v.c > w.de and v.c < w.ate then
				check(v.c - m >= w.de and v.c + m <= w.ate and (v.c - m) % 5 == 0, v.id .. ": módulo inteiro e alinhado em " .. s.id)
				for _, o in ipairs(Planta.vaosDoLado(P.vaos, w, v.y)) do
					if o ~= v then check(math.abs(o.c - v.c) >= m + Planta.meiaCelula(o) - 0.01, v.id .. " e " .. o.id .. " não se sobrepõem em " .. s.id) end
				end
			end
		end
	end
	if v.porta then
		check(Kit[v.porta] ~= nil and (v.frente == "N" or v.frente == "S" or v.frente == "O" or v.frente == "L"), v.id .. ": porta do kit com frente")
		check((v.eixo == "z") == (v.frente == "N" or v.frente == "S"), v.id .. ": a frente é perpendicular à parede")
	end
end
-- todas ligadas ao saguão; sala com uma saída só precisa de esconderijo (elevador e escada ficam de fora)
local vistos, pilha = { saguao = true }, { "saguao" }
while #pilha > 0 do
	local id = table.remove(pilha)
	for k in pairs(viz[id] or {}) do
		if not vistos[k] then
			vistos[k] = true
			table.insert(pilha, k)
		end
	end
end
local temEsc = {}
for _, o in ipairs(P.itens) do if o.esconde then temEsc[P.porId[o.amb].quarto or o.amb] = true end end
for _, a in ipairs(P.ambientes) do
	check(a.id == "elevador1" or vistos[a.id], a.id .. " tem saída ligada ao saguão")
	if (grau[a.id] or 0) == 1 and not a.tecnico and a.id ~= "rampa" then check(temEsc[a.quarto or a.id], a.id .. ": saída única, então precisa de esconderijo") end
end

-- 3. paredes: cada lado coberto do começo ao fim, com módulos que existem no kit
for _, w in ipairs(P.paredes) do
	local k = w.friso and ("friso_" .. (w.acab == "saguao" and "saguao" or "concreto") .. "_" .. w.tipo) or ("parede_" .. w.acab .. "_" .. w.tipo)
	check(Kit[k] ~= nil, "módulo no kit: " .. k .. " (" .. w.amb .. ")")
end
for _, a in ipairs(P.ambientes) do
	for _, l in ipairs(Planta.LADOS) do
		if not (a.aberto and a.aberto[l]) then
			local s = Planta.lado(a, l)
			for _, cam in ipairs(Planta.camadas(a)) do
				local soma = 0
				for _, w in ipairs(P.paredes) do if w.amb == a.id and w.lado == l and w.y == cam.y then soma = soma + w.larg end end
				if not cam.friso then for _, v in ipairs(Planta.vaosDoLado(P.vaos, s, cam.y)) do if v.tipo == "vazio" then soma = soma + v.larg end end end
				check(near(soma, s.ate - s.de), string.format("%s lado %s y %d coberto (%.0f de %.0f)", a.id, l, cam.y, soma, s.ate - s.de))
			end
		end
	end
end

-- 4. móveis: dentro da sala, sem se sobrepor, sem tapar porta nem vão
local function cantos(o)
	local cx, cy, cz, hx, hy, hz, rot = Planta.caixaDoItem(o)
	local t = {}
	for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		local x, z = Planta.girar(s[1] * hx, s[2] * hz, rot)
		table.insert(t, { cx + x, cz + z })
	end
	return t, cy - hy, cy + hy
end
local function eixos(t)
	local r = {}
	for i = 1, 2 do
		local a, b = t[i], t[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local n = math.sqrt(dx * dx + dz * dz)
		table.insert(r, { -dz / n, dx / n })
	end
	return r
end
local function cruza(a, b, folga) -- SAT em planta
	for _, ls in ipairs({ eixos(a), eixos(b) }) do
		for _, e in ipairs(ls) do
			local function proj(t)
				local mi, ma = math.huge, -math.huge
				for _, p in ipairs(t) do
					local d = p[1] * e[1] + p[2] * e[2]
					mi, ma = math.min(mi, d), math.max(ma, d)
				end
				return mi, ma
			end
			local a0, a1 = proj(a)
			local b0, b1 = proj(b)
			if a1 - folga <= b0 or b1 - folga <= a0 then return false end
		end
	end
	return true
end
local solidos = {}
for _, o in ipairs(P.itens) do
	if not o.estrutura and not o.pai then
		local t, y0, y1 = cantos(o)
		local a = P.porId[o.amb]
		local m = o.chave == "tubos_10" and -0.01 or ((o.pivo == "parede" or o.pivo == "teto") and 0.4 or 0.55) -- cano atravessa a parede
		for _, p in ipairs(t) do
			check(p[1] >= a.x0 + m and p[1] <= a.x1 - m and p[2] >= a.z0 + m and p[2] <= a.z1 - m, string.format("%s em %s dentro das paredes (%.1f, %.1f)", o.chave, o.amb, p[1], p[2]))
		end
		check(y0 >= a.y - 0.01 and y1 <= a.y + a.alt + 0.01, string.format("%s em %s entre piso e teto (%.1f a %.1f)", o.chave, o.amb, y0 - a.y, y1 - a.y))
		if not (o.livre and o.pivo == "chao") then table.insert(solidos, { o, t, y0, y1 }) end
	end
end
for i, A in ipairs(solidos) do
	for j = i + 1, #solidos do
		local B = solidos[j]
		if A[1].amb == B[1].amb and A[3] < B[4] - 0.05 and B[3] < A[4] - 0.05 then
			check(not cruza(A[2], B[2], 0.05), string.format("%s (%.0f,%.0f) e %s (%.0f,%.0f) sem se sobrepor em %s", A[1].chave, A[1].x, A[1].z, B[1].chave, B[1].x, B[1].z, A[1].amb))
		end
	end
end
for _, v in ipairs(P.vaos) do
	if v.tipo ~= "janela" then
		local m = v.tipo == "vazio" and v.larg / 2 - 1.2 or (v.tipo == "arco" and 3.6 or (v.semFolha and 1.7 or 2.5))
		local fundo = v.tipo == "vazio" and 1.4 or 3.2
		for _, S in ipairs(solidos) do
			local o = S[1]
			local a = P.porId[o.amb]
			local toca = false
			for _, l in ipairs(Planta.LADOS) do
				local w = Planta.lado(a, l)
				if w.eixo == v.eixo and w.pos == v.pos then toca = true end
			end
			if toca and S[3] < v.y + 5.5 and S[4] > v.y + 0.3 then
				local z = v.eixo == "z" and { { v.c - m, v.pos - fundo }, { v.c + m, v.pos - fundo }, { v.c + m, v.pos + fundo }, { v.c - m, v.pos + fundo } } or { { v.pos - fundo, v.c - m }, { v.pos + fundo, v.c - m }, { v.pos + fundo, v.c + m }, { v.pos - fundo, v.c + m } }
				check(not cruza(z, S[2], 0.05), string.format("%s (%.1f,%.1f) não tapa o vão %s", o.chave, o.x, o.z, v.id))
			end
		end
	end
end
-- peça de parede não fica em cima de porta, janela (só cortina) nem de outra peça
for _, o in ipairs(P.itens) do
	if o.pivo == "parede" and o.lado then
		local a = P.porId[o.amb]
		local s = Planta.lado(a, o.lado)
		for _, cam in ipairs(Planta.camadas(a)) do
			for _, v in ipairs(Planta.vaosDoLado(P.vaos, s, cam.y)) do
				local vao = Planta.VAO[v.tipo]
				if vao and not (v.tipo == "janela" and o.chave == "cortina") then
					local ao = math.abs(o.c - v.c) < o.L / 2 + vao[1] + (v.tipo == "janela" and 0 or 0.45)
					local al = o.y - o.A / 2 < cam.y + vao[3] + 0.3 and o.y + o.A / 2 > cam.y + vao[2]
					check(not (ao and al), string.format("%s em %s (lado %s c %.1f) não cobre o vão %s", o.chave, o.amb, o.lado, o.c, v.id))
				end
			end
		end
	end
end

-- 5. conteúdo: nada vazio, cada sala com luz e identidade
local n, luz, tipos = {}, {}, {}
for _, o in ipairs(P.itens) do
	n[o.amb] = (n[o.amb] or 0) + 1
	tipos[o.amb] = tipos[o.amb] or {}
	tipos[o.amb][o.chave] = true
	for _, parte in ipairs(Kit[o.chave].partes) do if parte:sub(1, 3) == "Luz" then luz[o.amb] = (luz[o.amb] or 0) + 1 end end
end
for _, a in ipairs(P.ambientes) do
	check((luz[a.id] or 0) >= 1, a.id .. " tem luz")
	if not a.tecnico then check((n[a.id] or 0) >= 2, a.id .. " não está vazio (" .. (n[a.id] or 0) .. ")") end
end
check(#D.QUARTOS >= 4, "pelo menos 4 quartos abertos (" .. #D.QUARTOS .. ")")
for i, q in ipairs(D.QUARTOS) do
	for j = i + 1, #D.QUARTOS do
		local dif = 0
		for k in pairs(tipos[q.id]) do if not tipos[D.QUARTOS[j].id][k] then dif = dif + 1 end end
		for k in pairs(tipos[D.QUARTOS[j].id]) do if not tipos[q.id][k] then dif = dif + 1 end end
		check(dif >= 4 and q.tema ~= D.QUARTOS[j].tema, q.id .. " e " .. D.QUARTOS[j].id .. " são diferentes (" .. dif .. ")")
	end
end

-- 6. objetivos alcançáveis na ordem e só depois da tranca certa
local function trancas(menos)
	local f = {}
	for _, v in ipairs(P.vaos) do if v.tranca and not menos[v.tranca] then f[v.id] = true end end
	return f
end
local s0 = D.NASCER[2]
local function etapa(nome, abertas)
	local g = GRADE.nova(P, trancas(abertas))
	local v, q = g.alcance(s0.x, 0, s0.z)
	return function(p, deve)
		local x, y, z = Planta.ponto(p)
		if p.em then -- item em cima de móvel: basta chegar a 6 studs dele (alcance do botão)
			local o = P.itemPorId[p.em]
			local a = P.porId[o.amb]
			local chao = o.pai and o.pai.y or (o.pivo == "parede" and a.y or o.y)
			if a.alt > 12 and o.y > a.y + 13 then chao = a.y + 14 end
			local ok = false
			for no in pairs(v) do if math.abs(no.y - chao) < 1.5 and (no.x - x) ^ 2 + (no.z - z) ^ 2 < 36 then ok = true end end
			check(ok == deve, string.format("%s: %s %s", nome, p.em, deve and "alcançável" or "ainda trancado"))
		else
			local no = g.no(x, y, z)
			check((no ~= nil and v[no] ~= nil) == deve, string.format("%s: (%s %.0f,%.0f) %s", nome, p.id or p.sala or "ponto", x, z, deve and "alcançável" or "ainda trancado"))
		end
	end, q
end
local e1 = etapa("sem chave", {})
for _, s in ipairs(D.NASCER) do e1(s, true) end
for _, p in ipairs(D.CHAVE) do e1(p, true) end
e1({ em = "gerador1" }, false)
e1({ em = "mesa_seguranca" }, false)
for _, l in pairs(D.FUSIVEIS) do for _, p in ipairs(l) do e1(p, true) end end -- o andar já pode ser explorado
local e2 = etapa("com a chave", { chave = true })
e2({ em = "gerador1" }, true)
e2({ em = "gerador2" }, true)
e2({ em = "mesa_seguranca" }, false)
e2({ em = "alavanca" }, false)
local e3 = etapa("com energia", { chave = true, energia = true })
e3({ em = "caixa_fusiveis" }, true)
e3({ sala = "emerg_patamar", x = 70, z = -93.4 }, true)
local e4 = etapa("com fusíveis", { chave = true, energia = true, fusiveis = true })
e4({ em = "mesa_seguranca" }, true)
e4({ em = "teclado" }, true)
e4({ em = "alavanca" }, false)
local e5, area = etapa("final", { chave = true, energia = true, fusiveis = true, final = true })
e5({ em = "alavanca" }, true)
e5({ sala = "rampa", x = 141, z = 20, y = 9.8 }, true)
for _, no in ipairs(D.NOS) do e5(no, true) end
for _, f in ipairs(D.FUNDOS) do e5(f, true) end
for _, b in ipairs(D.BATERIAS) do e5(b, true) end
e5(D.MONSTRO.inicio, true)
e5(D.MONSTRO.final, true)
check(area > 7000, "área andável do hotel (" .. area .. " células)")
-- esconderijos: a entrada (na frente do armário, do lado da cama) precisa ser alcançável
local g5 = GRADE.nova(P, trancas({ chave = true, energia = true, fusiveis = true, final = true }))
local v5 = g5.alcance(s0.x, 0, s0.z)
local esc = 0
for _, o in ipairs(P.itens) do
	if o.esconde then
		esc = esc + 1
		local ok = false
		local lados = o.colisao == "armario" and { { 0, -o.F / 2 - 2 } } or { { -o.L / 2 - 2, 0 }, { o.L / 2 + 2, 0 }, { 0, -o.F / 2 - 2 } }
		for _, l in ipairs(lados) do
			local x, z = Planta.girar(l[1], l[2], o.rot)
			local no = g5.no(o.x + x, o.y, o.z + z, 1)
			if no and v5[no] then ok = true end
		end
		check(ok, string.format("esconderijo %s em %s tem entrada livre", o.chave, o.amb))
	end
end
check(esc >= 16, "esconderijos no hotel: " .. esc)
-- canto vivo: dentro das salas, todo entalhe de 0,5 x 0,5 e toda ponta de parede têm a sua quina, virada para o quadrante vazio
local function naParede(x, y, z)
	for _, w in ipairs(P.paredes) do
		if not w.friso and y > w.y and y < w.y + 12 then
			local s = Planta.lado(P.porId[w.amb], w.lado)
			local ao, fundo = x, (z - s.pos) * s.nz
			if s.eixo == "x" then ao, fundo = z, (x - s.pos) * s.nx end
			if math.abs(ao - w.c) < w.larg / 2 and fundo > 0 and fundo < 0.5 then return true end
		end
	end
	return false
end
local tem, entalhes = {}, 0
for _, q in ipairs(P.quinas) do
	local dx, dz = Planta.girar(0.25, -0.25, q.rot)
	tem[string.format("%.2f/%.2f/%.2f", q.x + dx, q.y, q.z + dz)] = q
end
for _, y in ipairs({ -14, 0, 14 }) do
	for x = -60, 150, 5 do
		for z = -100, 60, 5 do
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local px, pz, h = x + sx * 0.25, z + sz * 0.25, y + 5
					local a, b, c = naParede(x - sx * 0.25, h, pz), naParede(px, h, z - sz * 0.25), naParede(x - sx * 0.25, h, z - sz * 0.25)
					-- entalhe (os dois vizinhos cobertos) ou ponta solta de parede dupla (só um vizinho e o oposto)
					if Planta.sala(px, h, pz) and not naParede(px, h, pz) and ((a and b) or (c and (a or b))) then
						entalhes = entalhes + 1
						check(tem[string.format("%.2f/%.2f/%.2f", px, y, pz)], string.format("quina no canto vivo %g,%g,%g (%d,%d)", x, y, z, sx, sz))
					end
				end
			end
		end
	end
end
check(entalhes == #P.quinas and entalhes >= 10, "cada quina cobre um entalhe: " .. entalhes .. " de " .. #P.quinas)
FIM()
