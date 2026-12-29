-- Caminho: por onde o ônibus passa (PURO, sem Instances). Com a lista do que é sólido à frente escolhe um desvio lateral para cada PASSO studs
-- de estrada, numa curva que o ônibus consegue fazer, alisa a linha e diz a velocidade segura em cada ponto; depois vira o volante para seguir
-- essa linha. Quem usa é o Piloto, no aparelho do motorista, e os testes que provam que sempre existe passagem. Story: LASTBUS-PILOTO
local Rota = require(script.Parent.Rota)
local Dados = require(script.Parent.OnibusDados)
local M = {}

M.PASSO = 8
M.FAIXA = 9 -- desvio da nossa mão
M.OMIN, M.OMAX = -21, 62 -- até onde se pode sair do eixo da pista (o pátio das paradas chega a +54)
M.LADO = 21 -- o mesmo, longe das paradas
local DS, K, OMIN, OMAX = M.PASSO, 4, M.OMIN, M.OMAX -- K: inclinação máxima da linha, em studs de lado por passo
local LK, NO = 2 * K + 1, OMAX - OMIN
local COMP, LARG = Dados.CASCO[3] / 2, Dados.CASCO[1] / 2
local FOLGA_C, FOLGA_L = 3, 1.8 -- espaço que se quer em volta da carroceria
local JUSTO_C, JUSTO_L = 0.8, 0.4 -- com menos que isto ela encosta
local SOBRA_C, SOBRA_L = 2, 1.5 -- a mais, para o servidor aceitar derrubar alguma coisa na pista
local CHAO, TETO = 1.7, 11.9 -- altura da carroceria: o que fica abaixo passa entre as rodas, o que fica acima não encosta
local APERTO, BATE, ALINHA = 25, 2000, 30 -- custos: passar apertado, encostar, chegar torto na parada
local LATERAL, SEGURA = 17, 11 -- aceleração de lado aceita nas curvas e freada contada antes delas
M.APERTADO_V = 24 -- velocidade máxima num trecho apertado
local PERTO, PERTO_V, PERTO_K = 4, 32, 7 -- com menos de PERTO studs livres de um lado: PERTO_V + PERTO_K por stud livre

--- Retângulo que uma peça ocupa no chão, na altura da carroceria. -> { x, z, hx, hz, rx, rz, r }, ou nil quando o ônibus não encosta nela
function M.solido(cf, t)
	local p, d, c, l = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
	local a, b, e = t.X / 2, t.Y / 2, t.Z / 2
	local hy = math.abs(d.Y) * a + math.abs(c.Y) * b + math.abs(l.Y) * e
	if p.Y + hy <= CHAO or p.Y - hy >= TETO then return nil end
	-- o lado mais comprido visto de cima dá a direção (um poste deitado vira uma faixa fina)
	local ux, uz, maior = 1, 0, 0
	for _, q in ipairs({ { d.X * a, d.Z * a }, { l.X * e, l.Z * e }, { c.X * b, c.Z * b } }) do
		local n = math.sqrt(q[1] * q[1] + q[2] * q[2])
		if n > maior + 1e-6 then ux, uz, maior = q[1] / n, q[2] / n, n end
	end
	local hx = math.abs(d.X * ux + d.Z * uz) * a + math.abs(c.X * ux + c.Z * uz) * b + math.abs(l.X * ux + l.Z * uz) * e
	local hz = math.abs(-d.X * uz + d.Z * ux) * a + math.abs(-c.X * uz + c.Z * ux) * b + math.abs(-l.X * uz + l.Z * ux) * e
	return { x = p.X, z = p.Z, hx = hx, hz = hz, rx = ux, rz = uz, r = math.sqrt(hx * hx + hz * hz) }
end

--- Desvios em que a carroceria (meias medidas hc, hl, de frente para fx, fz) encosta em `a` quando o centro desliza por (x, z) + o·(nx, nz).
--- Dois retângulos numa linha reta só se tocam num intervalo: sai direto dos quatro eixos separadores. -> de, até | nil
local function encosta(a, x, z, nx, nz, fx, fz, hc, hl)
	local de, ate = -1e9, 1e9
	local cx, cz = x - a.x, z - a.z
	for i = 1, 4 do
		local ex, ez = a.rx, a.rz
		if i == 2 then ex, ez = -a.rz, a.rx elseif i == 3 then ex, ez = fx, fz elseif i == 4 then ex, ez = -fz, fx end
		local R = a.hx * math.abs(a.rx * ex + a.rz * ez) + a.hz * math.abs(a.rx * ez - a.rz * ex) + hc * math.abs(fx * ex + fz * ez) + hl * math.abs(fx * ez - fz * ex)
		local c, m = cx * ex + cz * ez, nx * ex + nz * ez
		if math.abs(m) < 1e-6 then
			if math.abs(c) > R then return nil end
		else
			local t1, t2 = (-R - c) / m, (R - c) / m
			if t1 > t2 then t1, t2 = t2, t1 end
			if t1 > de then de = t1 end
			if t2 < ate then ate = t2 end
			if de > ate then return nil end
		end
	end
	return de, ate
end
M.encosta = encosta

--- O ônibus parado em (x, z), de frente para (fx, fz), com `sobra` studs a mais em volta, toca neste sólido?
function M.toca(a, x, z, fx, fz, sobra)
	local de, ate = encosta(a, x, z, -fz, fx, fx, fz, COMP + (sobra or 0), LARG + (sobra or 0))
	return de ~= nil and de < 0 and ate > 0
end

--- Onde dá para encostar o ônibus, reto na estrada, na altura s: o desvio livre mais perto de `quer`, andando até `ate`. nil = nenhum
function M.vaga(lado, s, quer, ate, solidos)
	local x, z, rumo = Rota.ponto(s, lado)
	local r = math.rad(rumo)
	local fx, fz = math.cos(r), math.sin(r)
	local cheios = {}
	for _, a in ipairs(solidos) do
		local de, fim = encosta(a, x, z, -fz, fx, fx, fz, COMP + FOLGA_C, LARG + FOLGA_L)
		if de then table.insert(cheios, { de, fim }) end
	end
	local passo = ate < quer and -1 or 1
	for o = quer, ate, passo do
		local livre = true
		for _, c in ipairs(cheios) do if o > c[1] and o < c[2] then livre = false break end end
		if livre then return o end
	end
	return nil
end

local function marca(linha, de, ate, custo)
	for o = math.max(0, math.ceil(de - OMIN)), math.min(NO, math.floor(ate - OMIN)) do
		if (linha[o] or 0) < custo then linha[o] = custo end
	end
end

--- Lugar da estrada no passo i de um plano -> x, z, normal para a direita, rumo em radianos
local function lugar(q, i)
	local x, z, rumo = Rota.ponto(q.s0 + i * DS, q.lado)
	local r = math.rad(rumo)
	return x, z, -math.sin(r), math.cos(r), r
end
--- Os sólidos que o ônibus pode tocar nesse ponto da estrada, em qualquer desvio.
local function vizinhos(q, x, z, nx, nz)
	local perto
	for _, a in ipairs(q.solidos) do
		local dx, dz = a.x - x, a.z - z
		if math.abs(dx * nz - dz * nx) < a.r + COMP + 8 then
			local l = dx * nx + dz * nz
			if l + a.r > OMIN - LARG - 6 and l - a.r < OMAX + LARG + 6 then
				perto = perto or {}
				table.insert(perto, a)
			end
		end
	end
	return perto
end

--- Custo de estar em cada desvio (0 = OMIN) no passo i, para cada inclinação da linha. nil = tudo livre
local function penas(q, i)
	local x, z, nx, nz, r = lugar(q, i)
	local perto = vizinhos(q, x, z, nx, nz)
	q.viz[i] = perto or false
	if not perto then return nil end
	local pen = {}
	local fc, fl = COMP + FOLGA_C, LARG + FOLGA_L
	if q.estrito then fc, fl = fc + SOBRA_C, fl + SOBRA_L end
	for k = -K, K do
		local h = r + math.atan(k / DS)
		local fx, fz = math.cos(h), math.sin(h)
		local linha = {}
		for _, a in ipairs(perto) do
			local de, ate = encosta(a, x, z, nx, nz, fx, fz, fc, fl)
			if de then
				marca(linha, de, ate, q.estrito and BATE or APERTO)
				local d2, a2 = encosta(a, x, z, nx, nz, fx, fz, COMP + JUSTO_C, LARG + JUSTO_L)
				if d2 then marca(linha, d2, a2, BATE) end
			end
		end
		pen[k] = linha
	end
	return pen
end

--- Parada marcada no passo i? -> desvio dela, distância em passos (0 = em cima, 1 = logo antes ou depois)
local function parada(q, i)
	for _, p in ipairs(q.paradas) do
		local d = math.abs(q.s0 + i * DS - p[1])
		if d <= DS / 2 then return p[2], 0 elseif d <= DS * 1.5 then return p[2], 1 end
	end
	return nil
end

--- Começa um plano. q = { lado, s0, o0 (desvio agora), k0 (com que inclinação chega ali, studs por passo), s1, solidos, paradas = { { s, desvio } },
--- faixa = function(s) -> desvio desejado, peso; largo = function(s) -> pode usar o pátio? }. Depois chame M.avanca até devolver true.
function M.comeca(q)
	q.paradas = q.paradas or {}
	q.n = math.max(4, math.floor((q.s1 - q.s0) / DS + 0.5))
	local o = math.clamp(math.floor(q.o0 - OMIN + 0.5), 0, NO)
	local k = math.clamp(math.floor((q.k0 or 0) + 0.5), -K, K)
	q.i, q.custo, q.lista = 0, { [o * LK + k + K] = 0 }, { o * LK + k + K }
	q.volta, q.pen, q.viz = {}, {}, {}
	return q
end

local function camada(q, i)
	local s = q.s0 + i * DS
	local pen, antes = penas(q, i), q.pen[i - 1]
	q.pen[i] = pen
	local quer, junto = parada(q, i)
	local faixa, peso = M.FAIXA, 0.04
	if q.faixa then faixa, peso = q.faixa(s) end
	local teto = NO
	if q.largo and not q.largo(s) then teto = M.LADO - OMIN end
	local custo, novo, lista, volta = q.custo, {}, {}, {}
	for _, ch in ipairs(q.lista) do
		local c0 = custo[ch]
		local k = ch % LK - K
		local o = (ch - k - K) / LK
		for k2 = math.max(-K, k - 1), math.min(K, k + 1) do
			local o2 = o + k2
			if o2 >= 0 and o2 <= NO then
				local c = c0 + math.abs(o2 + OMIN - faixa) * peso + math.abs(k2) * 0.3 + math.abs(k2 - k) * 0.6
				if quer then c = c + math.abs(k2) * ALINHA + (junto == 0 and math.abs(o2 + OMIN - quer) * ALINHA or 0) end
				if o2 > teto then c = c + (q.estrito and BATE or (o2 - teto) * 6) end -- fora da pista só para quem já está fora voltar
				if pen then c = c + (pen[k2][o2] or 0) end
				if antes and k2 ~= k then c = c + math.max(0, (antes[k2][o] or 0) - (antes[k][o] or 0)) end -- ao virar, a traseira varre o passo anterior
				local c2 = o2 * LK + k2 + K
				local v = novo[c2]
				if v == nil then
					novo[c2], volta[c2] = c, ch
					table.insert(lista, c2)
				elseif c < v then
					novo[c2], volta[c2] = c, ch
				end
			end
		end
	end
	q.custo, q.lista, q.volta[i] = novo, lista, volta
end

--- Quanto a carroceria encosta no passo i com esta linha: 0 livre, APERTO, BATE. -> estado, espaço livre à esquerda, à direita
local function estadoEm(q, i, desvio, incl)
	local x, z, nx, nz, r = lugar(q, i)
	local perto = q.viz and q.viz[i]
	if perto == nil then perto = vizinhos(q, x, z, nx, nz) end
	if not perto then return 0, 30, 30 end
	local h = r + math.atan(incl / DS)
	local fx, fz = math.cos(h), math.sin(h)
	local pior, esq, dir = 0, 30, 30
	for _, a in ipairs(perto) do
		local de, ate = encosta(a, x, z, nx, nz, fx, fz, COMP + FOLGA_C - 0.5, LARG + FOLGA_L - 0.5)
		if de then
			if desvio >= ate then esq = math.min(esq, desvio - ate)
			elseif desvio <= de then dir = math.min(dir, de - desvio)
			else
				esq, dir = 0, 0
				pior = math.max(pior, APERTO)
				local d2, a2 = encosta(a, x, z, nx, nz, fx, fz, COMP + JUSTO_C, LARG + JUSTO_L)
				if d2 and desvio > d2 and desvio < a2 then return BATE, 0, 0 end
			end
		end
	end
	return pior, esq, dir
end

--- Inclinação da linha no passo i, em studs por passo (o[-1] é de onde ela vem)
local function inclina(o, i, n)
	local a, b = i - 1, math.min(n, i + 1)
	if o[a] == nil then a = i end
	return (o[b] - o[a]) / math.max(1, b - a)
end

--- Alisa a linha: menos quinas, sem sair do corredor livre em volta dela nem encostar onde o plano passava folgado.
local function alisar(q, o, ks)
	local n = q.n
	local lo, hi, cru, livre = {}, {}, {}, {}
	for i = 1, n do
		local linha = q.pen[i] and q.pen[i][ks[i]]
		local c = math.floor(o[i] - OMIN + 0.5)
		local base = linha and linha[c] or 0
		local a, b = c, c
		while a > 0 and c - a < 7 and (not linha or (linha[a - 1] or 0) <= base) do a = a - 1 end
		while b < NO and b - c < 7 and (not linha or (linha[b + 1] or 0) <= base) do b = b + 1 end
		lo[i], hi[i] = a + OMIN, b + OMIN
		local quer = parada(q, i)
		if quer then
			o[i] = quer
			lo[i], hi[i] = quer, quer
		end
		cru[i] = o[i]
	end
	for i = 1, n do livre[i] = estadoEm(q, i, o[i], inclina(o, i, n)) end
	for vez = 1, 4 do
		for _ = 1, 40 do
			for i = 1, n do
				local v
				if i == n then v = 2 * o[n - 1] - o[n - 2]
				elseif i == n - 1 then v = (-o[n - 3] + 4 * o[n - 2] + 2 * o[n]) / 5
				else v = (4 * (o[i - 1] + o[i + 1]) - o[i - 2] - o[i + 2]) / 6 end
				o[i] = math.clamp(v, lo[i], hi[i])
			end
		end
		local piorou = false
		for i = 1, n do
			if estadoEm(q, i, o[i], inclina(o, i, n)) > livre[i] then -- alisou demais aqui: chega mais perto da linha do plano
				piorou = true
				for k = math.max(1, i - 2), math.min(n, i + 2) do
					local t = vez >= 3 and 0 or 0.4
					lo[k], hi[k] = cru[k] + (lo[k] - cru[k]) * t, cru[k] + (hi[k] - cru[k]) * t
					o[k] = math.clamp(o[k], lo[k], hi[k])
				end
			end
		end
		if not piorou then break end
	end
end

local function difAngulo(a) return math.atan2(math.sin(a), math.cos(a)) end

--- Velocidade segura em cada passo: curva, aperto e o que estiver fechado.
local function velocidades(q, plano)
	local n, o, th, v = plano.n, plano.o, {}, {}
	for i = 0, n do
		local _, _, rumo = Rota.ponto(plano.s0 + i * DS, plano.lado)
		th[i] = math.rad(rumo) + math.atan((o[math.min(n, i + 1)] - o[math.max(0, i - 1)]) / ((math.min(n, i + 1) - math.max(0, i - 1)) * DS))
	end
	for i = 0, n do
		local a, b = math.max(0, i - 1), math.min(n, i + 1)
		local curva = math.abs(difAngulo(th[b] - th[a])) / ((b - a) * DS)
		v[i] = math.clamp(math.sqrt(LATERAL / math.max(curva, 1e-4)), 12, 200)
		local e = plano.estado[i]
		if e >= BATE then
			v[i] = 0
			if i > 0 then v[i - 1] = 0 end
			plano.trava = plano.trava or plano.s0 + i * DS
		elseif e >= APERTO then v[i] = math.min(v[i], M.APERTADO_V)
		else
			local livre = math.min(plano.esq[i], plano.dir[i])
			if livre < PERTO then v[i] = math.min(v[i], PERTO_V + PERTO_K * livre) end
		end
	end
	for i = n - 1, 0, -1 do v[i] = math.min(v[i], math.sqrt(v[i + 1] ^ 2 + 2 * SEGURA * DS)) end
	plano.v = v
end

--- Trabalha até `camadas` passos do plano (o aparelho divide a conta em vários quadros). -> terminou?
function M.avanca(q, camadas)
	for _ = 1, camadas or 1e9 do
		if q.i >= q.n then break end
		q.i = q.i + 1
		camada(q, q.i)
	end
	if q.i < q.n then return false end
	local melhor, bc = math.huge, nil
	for _, ch in ipairs(q.lista) do if q.custo[ch] < melhor then melhor, bc = q.custo[ch], ch end end
	local o, ks = {}, {}
	for i = q.n, 1, -1 do
		ks[i] = bc % LK - K
		o[i] = (bc - ks[i] - K) / LK + OMIN
		bc = q.volta[i][bc]
	end
	o[0], o[-1] = q.o0, q.o0 - (q.k0 or 0)
	alisar(q, o, ks)
	o[-1] = nil
	local plano = { lado = q.lado, s0 = q.s0, s1 = q.s0 + q.n * DS, n = q.n, o = o, estado = {}, custo = melhor }
	M.confere(plano, q.solidos)
	q.volta, q.pen, q.custo, q.lista, q.viz = nil, nil, nil, nil, nil
	q.plano = plano
	return true
end

--- Refaz as contas de folga e velocidade de um plano com os sólidos de agora. -> pior estado do passo `de` em diante (0 livre, 1 apertado, 2 fechado)
function M.confere(plano, solidos, de)
	local q = { s0 = plano.s0, lado = plano.lado, solidos = solidos }
	local pior, o, n = 0, plano.o, plano.n
	plano.trava = nil
	plano.esq, plano.dir = {}, {}
	for i = 0, n do
		local e, a, b = 0, 30, 30
		if i >= (de or 0) and i > 0 then e, a, b = estadoEm(q, i, o[i], inclina(o, i, n)) end
		plano.estado[i], plano.esq[i], plano.dir[i] = e, a, b
		pior = math.max(pior, e)
	end
	velocidades(q, plano)
	return pior >= BATE and 2 or pior >= APERTO and 1 or 0
end

--- Menor espaço livre ao lado da linha entre s0 e s1. para > 0 olha à direita, < 0 à esquerda. (30 = nada por perto)
function M.folga(plano, s0, s1, para)
	local menor, l = 30, para > 0 and plano.dir or plano.esq
	for i = math.max(0, math.floor((s0 - plano.s0) / DS)), math.min(plano.n, math.ceil((s1 - plano.s0) / DS)) do menor = math.min(menor, l[i] or 30) end
	return menor
end

--- O ônibus passa com folga de q.s0 a q.s1, vindo de qualquer ponto da pista?
function M.passa(q)
	q.estrito, q.o0, q.largo = true, M.FAIXA, q.largo or function() return false end
	M.comeca(q)
	q.custo, q.lista = {}, {}
	for o = -M.LADO - OMIN, M.LADO - OMIN do
		q.custo[o * LK + K] = 0
		table.insert(q.lista, o * LK + K)
	end
	for i = 1, q.n do camada(q, i) end
	for _, ch in ipairs(q.lista) do if q.custo[ch] < BATE then return true end end
	return false
end

--- Plano inteiro de uma vez. -> plano
function M.planeja(q)
	M.comeca(q)
	M.avanca(q)
	return q.plano
end

--- Junta o começo de um plano antigo (até o passo i) com um novo que parte dali.
function M.emenda(antigo, i, novo)
	local o = {}
	for k = 0, i do o[k] = antigo.o[k] end
	for k = 1, novo.n do o[i + k] = novo.o[k] end
	return { lado = novo.lado, s0 = antigo.s0, s1 = novo.s1, n = i + novo.n, o = o, estado = {}, custo = novo.custo }
end

--- Desvio lateral do plano em s e quanto ele muda por stud (curva suave entre os passos).
function M.desvio(plano, s)
	local t = (s - plano.s0) / DS
	local n, o = plano.n, plano.o
	if t <= 0 then return o[0], 0 elseif t >= n then return o[n], 0 end
	local i = math.min(n - 1, math.floor(t))
	local u = t - i
	local a, b = o[i], o[i + 1]
	local ma, mb = (b - o[math.max(0, i - 1)]) / 2, (o[math.min(n, i + 2)] - a) / 2
	if i == 0 then ma = b - a end
	if i + 1 == n then mb = b - a end
	local u2, u3 = u * u, u * u * u
	local v = (2 * u3 - 3 * u2 + 1) * a + (u3 - 2 * u2 + u) * ma + (-2 * u3 + 3 * u2) * b + (u3 - u2) * mb
	local d = (6 * u2 - 6 * u) * a + (3 * u2 - 4 * u + 1) * ma + (-6 * u2 + 6 * u) * b + (3 * u2 - 2 * u) * mb
	return v, d / DS
end

--- Velocidade segura do plano em s.
function M.velocidade(plano, s)
	local t = math.clamp((s - plano.s0) / DS, 0, plano.n)
	local i = math.min(plano.n - 1, math.floor(t))
	return plano.v[i] + (plano.v[i + 1] - plano.v[i]) * (t - i)
end

--- Direção da linha em s, em radianos.
local function direcao(plano, s)
	local _, _, rumo = Rota.ponto(s, plano.lado)
	local _, incl = M.desvio(plano, s)
	return math.rad(rumo) + math.atan(incl)
end
--- Curvatura da linha em s (radianos por stud, + = para a direita).
local function curvatura(plano, s) return difAngulo(direcao(plano, s + 8) - direcao(plano, s - 8)) / 16 end

--- Volante para seguir a linha. (x, z) centro, (fx, fz) frente, v velocidade para a frente (negativa de ré), re = está dando ré.
--- Vira pela curva que vem (o volante demora a responder) e corrige o que faltar. firme (0..1) = quanto corrige; vento = força da
--- rajada a compensar (+ empurra para a direita); desloca = quanto andar ao lado da linha. -> volante -1..1, s, distância da linha (+ = à direita dela),
--- erro de direção em radianos
function M.volante(plano, x, z, fx, fz, v, re, B, firme, vento, desloca)
	local s, d = Rota.projeta(x, z, plano.lado)
	d = d - (desloca or 0)
	local va, sinal = math.max(4, math.abs(v)), re and -1 or 1
	local fora = d - M.desvio(plano, s)
	local giro = sinal * va * curvatura(plano, s + sinal * va / B.GIRO_SUAVE)
	-- na curva a carroceria escorrega um pouco para fora: a frente aponta para dentro na mesma medida
	local quero = direcao(plano, s) + sinal * va * curvatura(plano, s) / B.ARRASTO_LATERAL - sinal * math.atan(1.3 * fora / (va + 6))
	if vento then -- aponta um pouco contra o vento e segura o giro que ele dá
		quero = quero - sinal * vento * math.min(1, va / 14) / (B.ARRASTO_LATERAL * va)
		giro = giro - vento * B.VENTO_GIRO * math.min(1, va / 25)
	end
	local erro = difAngulo(quero - math.atan2(fz, fx))
	local lim = math.min(va / B.GIRO_RAIO, B.GIRO_LATERAL / math.max(8, va))
	return sinal * math.clamp((giro + 2.6 * (firme or 1) * erro) / lim, -1, 1), s, fora, erro
end

return M
