-- Conferência comum a qualquer planta em dados (hotel e lobby): nenhuma sala sem saída, vãos alinhados às duas salas, paredes completas, nada
-- sobreposto nem fora da sala, portas livres, tudo com luz. CONFERIR(P, raiz, esconde) -> tipos (peças por sala). Story: FACELESS-SISTEMAS
local Planta = require(SHARED.Planta)
local Kit = require(SHARED.Kit)
function CONFERIR(P, raiz, esconde)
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
	if v.passa then -- janela de passar pratos: vê-se de uma sala à outra, mas não é saída de nenhuma
		check(n == 2 and v.tipo == "janela" and not v.porta, v.id .. ": janela entre duas salas (" .. n .. ")")
	elseif v.fora or v.tipo == "janela" then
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
-- todas ligadas ao ambiente principal; sala com uma saída só precisa de esconderijo (elevador e escada ficam de fora)
local vistos, pilha = { [raiz] = true }, { raiz }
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
	check(a.id == "elevador1" or vistos[a.id], a.id .. " tem saída ligada a " .. raiz)
	if esconde and (grau[a.id] or 0) == 1 and not a.tecnico and a.id ~= "rampa" then check(temEsc[a.quarto or a.id], a.id .. ": saída única, então precisa de esconderijo") end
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
--- o cotovelo entra na ponta da linha de canos que ele termina
local function emenda(a, b)
	if a.chave ~= "tubos_10" then a, b = b, a end
	return a.chave == "tubos_10" and b.chave:sub(1, 11) == "tubos_curva" and math.abs(math.max(math.abs(a.x - b.x), math.abs(a.z - b.z)) - a.L / 2) < 0.01 and math.min(math.abs(a.x - b.x), math.abs(a.z - b.z)) < 0.01
end
for _, o in ipairs(P.itens) do
	if not o.estrutura and not o.pai then
		local t, y0, y1 = cantos(o)
		local a = P.porId[o.amb]
		local m = o.chave == "tubos_10" and -0.01 or o.vao and 0.2 or ((o.pivo == "parede" or o.pivo == "teto") and 0.4 or 0.55) -- cano atravessa a parede; móvel que tapa uma passagem encosta nela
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
		if A[1].amb == B[1].amb and A[1].volta ~= B[1] and B[1].volta ~= A[1] and not emenda(A[1], B[1]) and A[3] < B[4] - 0.05 and B[3] < A[4] - 0.05 then -- a cadeira entra debaixo da toalha da mesa dela
			check(not cruza(A[2], B[2], 0.05), string.format("%s (%.0f,%.0f) e %s (%.0f,%.0f) sem se sobrepor em %s", A[1].chave, A[1].x, A[1].z, B[1].chave, B[1].x, B[1].z, A[1].amb))
		end
	end
end
for _, v in ipairs(P.vaos) do
	if v.tipo ~= "janela" then
		local m = v.tipo == "vazio" and v.larg / 2 - 1.2 or (v.tipo == "arco" and 3.6 or ((v.semFolha or v.tipo == "passagem") and 1.7 or 2.5))
		-- sem folha não há giro para respeitar; a grade do duto e o fundo falso do guarda-roupa abrem quase 90 graus para dentro da sala
		local fundo = v.tipo == "vazio" and 1.4 or ((v.tipo == "duto" or v.secreta and v.secreta.movel) and 4.6 or (v.semFolha or v.tipo == "passagem") and 2.8 or 3.2)
		for _, S in ipairs(solidos) do
			local o = S[1]
			local a = P.porId[o.amb]
			local toca = false
			for _, l in ipairs(Planta.LADOS) do
				local w = Planta.lado(a, l)
				if w.eixo == v.eixo and w.pos == v.pos then toca = true end
			end
			if toca and o.vao ~= v.id and S[3] < v.y + 5.5 and S[4] > v.y + 0.3 then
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
					local ao = math.abs(o.c - v.c) < o.L / 2 + (v.moldura and 3 or vao[1]) + (v.tipo == "janela" and 0 or 0.45) -- a moldura do elevador estreita o arco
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
-- 6. de qualquer porta de uma sala chega-se às outras sem sair dela: móvel nenhum corta o caminho ao meio
if GRADE then
	local todas = {}
	for _, v in ipairs(P.vaos) do todas[v.id] = true end
	for _, a in ipairs(P.ambientes) do
		local portas = {}
		for _, v in ipairs(P.vaos) do
			local s1, s2 = Planta.salasDoVao(v)
			if (s1 == a or s2 == a) and s1 and s2 and s1 ~= s2 and v.tipo ~= "janela" and v.tipo ~= "duto" and not v.passa and not v.moldura and not v.portao and not v.boca then
				local cx, cz = (a.x0 + a.x1) / 2, (a.z0 + a.z1) / 2
				table.insert(portas, v.eixo == "z" and { v.id, v.c, v.y, v.pos + (cz > v.pos and 2.4 or -2.4) } or { v.id, v.pos + (cx > v.pos and 2.4 or -2.4), v.y, v.c })
			end
		end
		if #portas > 1 then
			local g = GRADE.nova(P, nil, todas, { [a.id] = true })
			local v = g.alcance(portas[1][2], portas[1][3], portas[1][4])
			for i = 2, #portas do
				local n = g.no(portas[i][2], portas[i][3], portas[i][4], 1)
				check(n ~= nil and v[n] ~= nil, string.format("em %s vai-se de %s a %s", a.id, portas[1][1], portas[i][1]))
			end
		end
	end
end
return tipos
end
