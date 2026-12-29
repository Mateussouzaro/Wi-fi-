-- Rota: matemática PURA da estrada inteira (sem Instances). Progresso em studs ("s") nas duas opções de cada bifurcação, A (esquerda) e
-- B (direita), que têm sempre o mesmo comprimento. A estrada segue o eixo X: nenhuma curva passa de 30 graus. Story: LASTBUS-CIDADE
local Dados = require(script.Parent.RotaDados)
local Rota = {}

Rota.KM = Dados.KM
Rota.MEIA_PISTA = Dados.MEIA_PISTA
Rota.lados = { "A", "B" }
Rota.fins = Dados.FIM -- destino -> s em que a viagem acaba
Rota.regioes = Dados.regioes
Rota.paradas = Dados.paradas -- { regiao, separa, junta, ini, fim, s, A = lugares, B = lugares }

-- a primeira parada (a única da viagem curta)
Rota.SEPARA, Rota.JUNTA, Rota.PARADA, Rota.FIM = Dados.paradas[1].separa, Dados.paradas[1].junta, Dados.paradas[1], Dados.FIM.curta

--- Último índice i de P com P[i][col] <= v (1 se nenhum).
local function acha(P, col, v)
	local a, b = 1, #P
	while b - a > 1 do
		local m = math.floor((a + b) / 2)
		if P[m][col] <= v then a = m else b = m end
	end
	return a
end

--- Ponto (x, z, rumo em graus) da rota `lado` a `s` studs do marco zero. Antes do começo e depois do fim segue reto.
function Rota.ponto(s, lado)
	local P = Dados.rotas[lado] or Dados.rotas.A -- "T" (tronco comum) serve qualquer uma
	if s <= P[1][1] then return P[1][2] + (s - P[1][1]), P[1][3], P[1][4] end
	local b = #P
	if s >= P[b][1] then return P[b][2] + (s - P[b][1]), P[b][3], P[b][4] end
	local a = acha(P, 1, s)
	local p, q = P[a], P[a + 1]
	local t = (s - p[1]) / math.max(1e-6, q[1] - p[1])
	return p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t, p[4] + (q[4] - p[4]) * t
end

--- Projeção de (x, z) numa das rotas -> s, desvio lateral (+ = direita), rumo. Começa no pedaço de mesmo x e abre para os dois lados.
function Rota.projeta(x, z, lado)
	local P = Dados.rotas[lado] or Dados.rotas.A
	local n = #P
	local melhor, ms, ml, mr = math.huge, P[1][1], 0, P[1][4]
	local function olha(i)
		local p, q = P[i], P[i + 1]
		local dx, dz = q[2] - p[2], q[3] - p[3]
		local L2 = dx * dx + dz * dz
		local t = ((x - p[2]) * dx + (z - p[3]) * dz) / L2
		if t < 0 and i > 1 then t = 0 elseif t > 1 and i < n - 1 then t = 1 end
		local ex, ez = x - (p[2] + dx * t), z - (p[3] + dz * t)
		local d = ex * ex + ez * ez
		if d < melhor then
			melhor, ms, mr = d, p[1] + (q[1] - p[1]) * t, p[4] + (q[4] - p[4]) * math.max(0, math.min(1, t))
			ml = (dx * ez - dz * ex) / math.sqrt(L2)
		end
	end
	local c = math.min(acha(P, 2, x), n - 1)
	olha(c)
	local i = c - 1
	while i >= 1 and (x - P[i + 1][2]) ^ 2 < melhor do
		olha(i)
		i = i - 1
	end
	i = c + 1
	while i <= n - 1 and (P[i][2] - x) ^ 2 < melhor do
		olha(i)
		i = i + 1
	end
	return ms, ml, mr
end

--- Onde (x, z) está: s, lado ("A"/"B"; "T" enquanto as duas opções ainda são a mesma pista), desvio lateral, rumo.
function Rota.onde(x, z)
	local sa, la, ra = Rota.projeta(x, z, "A")
	local _, za = Rota.ponto(sa, "A")
	local _, zb = Rota.ponto(sa, "B")
	if math.abs(za - zb) < Dados.MEIA_PISTA * 1.5 then return sa, "T", la, ra end
	local sb, lb, rb = Rota.projeta(x, z, "B")
	if math.abs(la) <= math.abs(lb) then return sa, "A", la, ra end
	return sb, "B", lb, rb
end

--- A parada em que se está ou a próxima -> parada, número (nil depois da última).
function Rota.parada(s)
	for i, p in ipairs(Rota.paradas) do
		if s < p.fim then return p, i end
	end
	return nil
end

--- A bifurcação em que se está ou a próxima -> parada, número (nil depois da última junção).
function Rota.forquilha(s)
	for i, p in ipairs(Rota.paradas) do
		if p.junta and s < p.junta then return p, i end
	end
	return nil
end

--- Número da região em que `s` está.
function Rota.regiao(s)
	for i, r in ipairs(Rota.regioes) do
		if s < r.fim then return i end
	end
	return #Rota.regioes
end

function Rota.km(s) return math.max(0, s / Dados.KM) end

--- "km 4,7"
function Rota.kmTexto(s)
	local k = math.floor(Rota.km(s) * 10 + 0.5)
	return string.format("%d,%d", math.floor(k / 10), k % 10)
end

local porNome, porLugar = {}, {}
for _, p in ipairs(Dados.pontos) do
	porNome[p[1]] = porNome[p[1]] or {}
	table.insert(porNome[p[1]], { p[2], p[3], p[4], p[5] })
	local lugar = string.match(p[1], "^[^.]+") or p[1]
	porLugar[lugar] = porLugar[lugar] or {}
	table.insert(porLugar[lugar], p)
end

--- Pontos do mapa com este nome: { { x, y, z, giro }, ... }
function Rota.pontos(nome) return porNome[nome] or {} end

--- Pontos cujo nome começa com o prefixo ("lugar." ou "lugar.Coisa"): { { nome, x, y, z, giro, destino }, ... }
function Rota.pontosCom(prefixo)
	local r = {}
	for _, p in ipairs(porLugar[string.match(prefixo, "^[^.]+") or prefixo] or {}) do
		if string.sub(p[1], 1, #prefixo) == prefixo then table.insert(r, p) end
	end
	return r
end

return Rota
