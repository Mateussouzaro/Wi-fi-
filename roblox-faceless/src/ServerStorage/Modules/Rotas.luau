--!native
-- Rotas: por onde ele anda (Story: FACELESS-COLISAO). Uma grade de 1 stud sobre os pisos e as escadas da planta, com a folga de cada ponto até o sólido
-- mais perto: a rota vai pelo meio do corredor, contorna entulho, cone e porta aberta, e nunca passa onde o corpo não cabe. O PathfindingService não serve
-- de guia: medido no Roblox, pedindo 1,5 stud de folga, uma em cada cinco rotas passa a menos de 0,6 das quinas; fica de reserva (Modules/Boot).
-- PURO: só Shared/Planta e Shared/Colisao. O que muda durante a partida (portas trancadas, passagens) entra em cada pergunta.
local Rotas = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Planta = require(Shared.Planta)
local Colisao = require(Shared.Colisao)

local DEGRAU = 1.2 -- diferença de altura entre dois pontos vizinhos (a escada sobe 0,7 por stud)
local ALCANCE = 9.5 -- quanto abaixo do meio do corpo de alguém fica o piso, com a pessoa em cima do móvel mais alto a que se sobe (3 + 5,4)
local MOLE = { entulho = true, cone = true, cancela = true, brinquedos = true } -- não seguram ninguém, mas ele dá a volta
local VIZINHOS = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, 1.41421 }, { 1, -1, 1.41421 }, { -1, 1, 1.41421 }, { -1, -1, 1.41421 } }
local FOLHA = { x = 2.76, z = 2.31, giro = -80, largo = 5, grosso = 1 } -- a folha aberta (Shared/Articulacoes: dobradiça em x = 2,35, 100 graus) no referencial da porta
local VAZIO = Colisao.indice({})
local function chave(i, j) return (i + 2048) * 4096 + j + 2048 end

--- o que não segura ninguém mas não se atravessa: entulho, cones e a folha das portas que abrem -> caixas
function Rotas.moles(P)
	local t = {}
	for _, o in ipairs(P.itens) do
		if o.livre and MOLE[o.chave] and o.pivo == "chao" then table.insert(t, { x = o.x, y = o.y + 2, z = o.z, sx = o.L, sy = 4, sz = o.F, rot = o.rot, tipo = o.chave }) end
	end
	for _, v in ipairs(P.vaos) do
		if v.porta and v.tipo == "porta" and not (v.semFolha or v.vaivem or v.fora) then
			local g = Planta.ROT[v.frente or (v.eixo == "z" and "N" or "L")]
			local dx, dz = Planta.girar(FOLHA.x, FOLHA.z, g)
			table.insert(t, { x = (v.eixo == "z" and v.c or v.pos) + dx, y = v.y + 4.25, z = (v.eixo == "z" and v.pos or v.c) + dz, sx = FOLHA.largo, sy = 8.5, sz = FOLHA.grosso, rot = g + FOLHA.giro, tipo = "folha" })
		end
	end
	return t
end

--- P = Planta.montar(); C = Config.MONSTRO (CORPO, ROTA) -> R. Cada ponto é medido na primeira vez que alguém passa por ele; R.montar mede todos
function Rotas.nova(P, C)
	local corpo, Q = C.CORPO, C.ROTA
	local moles = Rotas.moles(P)
	local R = { ix = Colisao.indice(P.caixas, Colisao.solido), moles = Colisao.indice(moles), listaMoles = moles, abrem = {}, n = 0, pronta = false, diag = { rotas = 0, abertos = 0, falhas = 0 } }
	local X, Y, Z, FOLGA, CUSTO, RENTE, SALA, VAO, ABRE, VIZ, LIGADO, coluna = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {} -- CUSTO de andar com calma, RENTE com pressa
	R.x, R.y, R.z, R.folga, R.sala = X, Y, Z, FOLGA, SALA
	for _, c in ipairs(P.caixas) do
		if c.abre then
			R.abrem[c.abre] = R.abrem[c.abre] or {}
			table.insert(R.abrem[c.abre], Colisao.caixa(c))
		end
	end
	local vaos, pisos, rampas = {}, {}, {}
	for _, v in ipairs(P.vaos) do
		if v.tipo ~= "janela" and v.tipo ~= "duto" then
			local m = v.larg and v.larg / 2 or (v.tipo == "arco" and 4 or 2.5)
			local x, z, mx, mz = v.pos, v.c, 1.3, m
			if v.eixo == "z" then x, z, mx, mz = v.c, v.pos, m, 1.3 end
			table.insert(vaos, { v = v, y = v.y, x0 = x - mx, x1 = x + mx, z0 = z - mz, z1 = z + mz })
		end
	end
	for _, p in ipairs(P.pisos) do if p.amb ~= "exterior" then table.insert(pisos, p) end end
	for _, r in ipairs(P.rampas) do if P.porId[r.amb] and not P.porId[r.amb].duto then table.insert(rampas, r) end end

	--- quanto espaço há em volta deste ponto (0 = o corpo não cabe; no máximo ROTA.LARGO)
	local function espaco(x, y, z)
		local de, ate = corpo.RAIO, Q.LARGO
		if not Colisao.passa(R.ix, x, z, x, z, y, corpo, nil, de) then return 0 end
		if Colisao.passa(R.ix, x, z, x, z, y, corpo, nil, ate) then return ate end
		for _ = 1, 4 do
			local meio = (de + ate) / 2
			if Colisao.passa(R.ix, x, z, x, z, y, corpo, nil, meio) then de = meio else ate = meio end
		end
		return de
	end
	local function altura(r, x, z)
		local t
		if r.sobe == "N" then t = (r.z1 - z) / (r.z1 - r.z0) elseif r.sobe == "S" then t = (z - r.z0) / (r.z1 - r.z0)
		elseif r.sobe == "O" then t = (r.x1 - x) / (r.x1 - r.x0) else t = (x - r.x0) / (r.x1 - r.x0) end
		return r.y0 + (r.y1 - r.y0) * t
	end
	local function dentroDaEscada(x, y, z) -- no corpo de uma escada ninguém anda
		for _, r in ipairs(P.rampas) do
			if r.y0 < y + corpo.ALTO and x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then
				local h = altura(r, x, z)
				if h > y + DEGRAU and h - 7.5 < y + corpo.ALTO then return true end
			end
		end
		return false
	end
	--- r = o piso ou a escada; numa passagem da largura dele o meio do quadrado não serve: vale o lugar mais perto em que cabe, sem sair do quadrado
	local function ponto(l, x, y, z, r)
		local sala = r.amb
		for _, o in ipairs(l) do if math.abs(Y[o] - y) < 0.3 then return end end
		if dentroDaEscada(x, y, z) then return end
		local f = espaco(x, y, z)
		if f == 0 then
			local nx, nz, coube = Colisao.fora(R.ix, x, y, z, corpo)
			if not coube or math.abs(nx - x) > 0.5 or math.abs(nz - z) > 0.5 or nx < r.x0 or nx > r.x1 or nz < r.z0 or nz > r.z1 then return end
			f, x, z = corpo.RAIO, nx, nz
			if r.sobe then y = altura(r, x, z) end
		end
		local n = R.n + 1
		R.n = n
		X[n], Y[n], Z[n], FOLGA[n], SALA[n] = x, y, z, f, sala
		local perto = math.clamp((Q.FOLGA - f) / (Q.FOLGA - corpo.RAIO), 0, 1)
		local mole = Colisao.passa(R.moles, x, z, x, z, y, corpo, nil, Q.MOLE_RAIO) and 0 or Q.MOLE
		CUSTO[n], RENTE[n] = 1 + Q.APERTO * perto + mole, 1 + Q.APERTO_CACA * perto + mole
		for _, v in ipairs(vaos) do if math.abs(v.y - y) < 2 and x > v.x0 and x < v.x1 and z > v.z0 and z < v.z1 then VAO[n] = v.v end end
		for id, b in pairs(R.abrem) do if not Colisao.passa(VAZIO, x, z, x, z, y, corpo, b, corpo.RAIO) then ABRE[n] = id end end
		table.insert(l, n)
	end
	--- os pontos do quadrado i, j (um por andar)
	local function em(i, j)
		local k = chave(i, j)
		local l = coluna[k]
		if l then return l end
		l = {}
		coluna[k] = l
		local x, z = i + 0.5, j + 0.5
		for _, p in ipairs(pisos) do if x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1 then ponto(l, x, p.y, z, p) end end
		for _, r in ipairs(rampas) do if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then ponto(l, x, altura(r, x, z), z, r) end end
		return l
	end
	--- vizinhos de um ponto e o custo de ir até cada um: { n, custo, custo com pressa, n, custo, ... }
	local function vizinhos(n)
		local v = VIZ[n]
		if v then return v end
		v = {}
		local i, j = math.floor(X[n]), math.floor(Z[n])
		for _, d in ipairs(VIZINHOS) do
			for _, o in ipairs(em(i + d[1], j + d[2])) do
				if math.abs(Y[o] - Y[n]) <= DEGRAU then
					table.insert(v, o)
					table.insert(v, d[3] * (CUSTO[n] + CUSTO[o]) / 2)
					table.insert(v, d[3] * (RENTE[n] + RENTE[o]) / 2)
				end
			end
		end
		VIZ[n] = v
		return v
	end
	--- este ponto dá para o resto do hotel? (atrás de um balcão ou entre dois móveis há bolsões de onde não se sai)
	local function ligado(n)
		if LIGADO[n] ~= nil then return LIGADO[n] end
		local vistos, fila, k, sai = { [n] = true }, { n }, 1, false
		while fila[k] and not sai do
			local v = vizinhos(fila[k])
			for q = 1, #v, 3 do
				local o = v[q]
				if LIGADO[o] or #fila > 400 then
					sai = true
					break
				elseif not vistos[o] then
					vistos[o] = true
					table.insert(fila, o)
				end
			end
			k = k + 1
		end
		for _, o in ipairs(fila) do LIGADO[o] = sai end
		return sai
	end
	--- mede o hotel inteiro de uma vez. folga() = chamada a cada coluna, para quem quiser dividir o trabalho em quadros
	function R.montar(folga)
		for _, l in ipairs({ pisos, rampas }) do
			for _, p in ipairs(l) do
				for i = math.floor(p.x0), math.ceil(p.x1) - 1 do
					for j = math.floor(p.z0), math.ceil(p.z1) - 1 do for _, n in ipairs(em(i, j)) do vizinhos(n) end end
					if folga then folga() end
				end
			end
		end
		for n = 1, R.n do ligado(n) end
		R.pronta = true
		return R
	end

	--- o ponto da grade mais perto de p, até `raio` studs, que serve(n) aceita -> n, distância | nil
	local function perto(p, raio, serve)
		local melhor, md, i, j = nil, raio, math.floor(p.X), math.floor(p.Z)
		for k = 0, math.ceil(raio) + 1 do -- em anéis: depois do melhor, só mais um
			if melhor and k - 1.5 > md then break end
			for a = -k, k do
				for b = -k, k, (math.abs(a) == k or k == 0) and 1 or 2 * k do
					for _, n in ipairs(em(i + a, j + b)) do
						local d = math.sqrt((X[n] - p.X) ^ 2 + (Z[n] - p.Z) ^ 2)
						if d < md and serve(n) then melhor, md = n, d end
					end
				end
			end
		end
		return melhor, md
	end

	-- busca: menor custo primeiro, com a distância que falta como palpite. As tabelas são reaproveitadas de uma rota para a outra (VEZ = de qual rota é o valor)
	local G, DE, VEZ, FEITO, vez = {}, {}, {}, {}, 0
	local hN, hF, hn = {}, {}, 0
	local function sobe(n, f)
		hn = hn + 1
		local i = hn
		while i > 1 do
			local p = math.floor(i / 2)
			if hF[p] <= f then break end
			hN[i], hF[i] = hN[p], hF[p]
			i = p
		end
		hN[i], hF[i] = n, f
	end
	local function tira()
		local n, un, uf = hN[1], hN[hn], hF[hn]
		hn = hn - 1
		local i = 1
		while true do
			local f = i * 2
			if f > hn then break end
			if f < hn and hF[f + 1] < hF[f] then f = f + 1 end
			if hF[f] >= uf then break end
			hN[i], hF[i] = hN[f], hF[f]
			i = f
		end
		hN[i], hF[i] = un, uf
		return n
	end
	local function buscar(de, ate, passa, pressa)
		vez = vez + 1
		hn = 0
		local fechado, tx, ty, tz = {}, X[ate], Y[ate], Z[ate]
		local function livre(n)
			local v, a = VAO[n], ABRE[n]
			if v then
				if fechado[v] == nil then fechado[v] = not passa(v) end
				if fechado[v] then return false end
			end
			if a then
				if fechado[a] == nil then fechado[a] = not passa(P.vaoPorId[a] or { id = a, secreta = true }) end
				return not fechado[a]
			end
			return true
		end
		G[de], VEZ[de], DE[de], FEITO[de] = 0, vez, 0, false
		sobe(de, 0)
		while hn > 0 do
			local n = tira()
			if n == ate then
				local t = {}
				while n ~= 0 do
					table.insert(t, n)
					n = DE[n]
				end
				for i = 1, math.floor(#t / 2) do t[i], t[#t - i + 1] = t[#t - i + 1], t[i] end
				return t
			end
			if not FEITO[n] then
				FEITO[n] = true
				R.diag.abertos = R.diag.abertos + 1
				local v, g, c = vizinhos(n), G[n], pressa and 2 or 1
				for q = 1, #v, 3 do
					local o = v[q]
					local novo = g + v[q + c]
					if (VEZ[o] ~= vez or novo < G[o]) and livre(o) then
						if VEZ[o] ~= vez then VEZ[o], FEITO[o] = vez, false end
						if not FEITO[o] then
							G[o], DE[o] = novo, n
							sobe(o, novo + math.sqrt((X[o] - tx) ^ 2 + (Y[o] - ty) ^ 2 + (Z[o] - tz) ^ 2))
						end
					end
				end
			end
		end
		return nil
	end
	-- tira os pontos do meio dos trechos retos, sem nunca passar mais perto do sólido do que a rota já passava; com pressa, até encostar
	local function esticar(t, pressa)
		local r, i = {}, 1
		while i < #t do
			local melhor, menor, erros = i + 1, math.min(FOLGA[t[i]], FOLGA[t[i + 1]]), 0
			local a = t[i]
			for k = i + 2, math.min(i + 60, #t) do
				local b = t[k]
				if math.abs(Y[b] - Y[a]) > 0.05 then break end
				menor = math.min(menor, FOLGA[b])
				if Colisao.passa(R.ix, X[a], Z[a], X[b], Z[b], Y[a], corpo, nil, pressa and corpo.RAIO - 0.02 or math.max(menor - 0.1, corpo.RAIO - 0.02)) and Colisao.passa(R.moles, X[a], Z[a], X[b], Z[b], Y[a], corpo, nil, 0.3) then
					melhor, erros = k, 0
				else
					erros = erros + 1
				end
				if erros > 6 or (VAO[b] and VAO[b] ~= VAO[a]) then break end -- o meio do vão é sempre um ponto da rota
			end
			table.insert(r, t[melhor])
			i = melhor
		end
		return r
	end

	--- de a até b (pés) -> { Vector3 }, lado | nil. lado = true: o corpo não cabe em b, a rota para no lugar mais perto (até ROTA.LADO studs). passa(vao) -> dá
	--- para atravessar este vão agora? pressa = caçando: rente às quinas, o mais curto
	function R.caminho(a, b, passa, pressa)
		passa = passa or function() return true end
		local sa, sb = Planta.sala(a.X, a.Y + 1, a.Z), Planta.sala(b.X, b.Y + 1, b.Z)
		if not sb or sb.duto or (sa and not sa.duto and not Planta.alcance(sa.id, passa)[sb.id]) then return nil end
		local de = perto(a, 4, function(n) return math.abs(Y[n] - a.Y) < 2 and ligado(n) and Colisao.passa(R.ix, a.X, a.Z, X[n], Z[n], a.Y, corpo, nil, 0.3) end)
			or perto(a, 7, function(n) return math.abs(Y[n] - a.Y) < 2 and (not sa or SALA[n] == sa.id) and ligado(n) end)
		if not de then return nil end
		-- b pode estar em cima de um móvel, ou no ar: vale o piso da mesma sala logo abaixo, de preferência de onde ele vê e o braço chega; sem isso, o mais perto
		local ate, d
		for _, abaixo in ipairs({ ALCANCE, math.huge }) do
			local function serve(n) return SALA[n] == sb.id and Y[n] < b.Y + 1.5 and Y[n] > b.Y - abaixo and ligado(n) end
			ate, d = perto(b, C.PEGAR_LADO, function(n) return serve(n) and Colisao.linha(R.ix, Vector3.new(X[n], Y[n] + C.VISAO.ALTURA_OLHO, Z[n]), b, 0) == nil end)
			if not ate then ate, d = perto(b, Q.LADO, serve) end
			if ate then break end
		end
		if not ate then return nil end
		R.diag.rotas = R.diag.rotas + 1
		local t = de == ate and { de } or buscar(de, ate, passa, pressa)
		if not t then
			R.diag.falhas = R.diag.falhas + 1
			return nil
		end
		local pts = {}
		for _, n in ipairs(#t > 1 and esticar(t, pressa) or t) do table.insert(pts, Vector3.new(X[n], Y[n], Z[n])) end
		-- ele não está bem no quadrado de partida: se dali não dá para ir direto (raspar numa quina dá: desliza), passa por ele primeiro
		if #t > 1 and not Colisao.passa(R.ix, a.X, a.Z, pts[1].X, pts[1].Z, Y[de], corpo, nil, corpo.RAIO - 0.3) then table.insert(pts, 1, Vector3.new(X[de], Y[de], Z[de])) end
		if d > 0.05 and Colisao.passa(R.ix, X[ate], Z[ate], b.X, b.Z, Y[ate], corpo) then -- o fim é o ponto pedido, não o do quadrado
			if #pts > 1 then table.remove(pts) end
			table.insert(pts, Vector3.new(b.X, Y[ate], b.Z))
			d = 0
		end
		return pts, d > Q.CHEGA
	end
	return R
end

return Rotas
