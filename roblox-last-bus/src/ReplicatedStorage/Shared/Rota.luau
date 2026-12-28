-- Rota: matemática PURA do caminho (sem Instances). Progresso em studs ao longo da estrada ("s"), nas duas opções A (posto) e
-- B (mercado), que têm o mesmo comprimento. Story: LASTBUS-CIDADE
local Dados = require(script.Parent.MapaDados)
local Rota = {}

Rota.KM = Dados.KM
Rota.FIM = Dados.FIM
Rota.MEIA_PISTA = Dados.MEIA_PISTA
Rota.lados = { "A", "B" }

--- s do começo e do fim do trecho em que as duas opções estão separadas (calculado uma vez).
local function separadas()
	local A, B = Dados.rotas.A, Dados.rotas.B
	local ini, fim
	for i = 1, math.min(#A, #B) do
		if math.abs(A[i][3] - B[i][3]) > 6 then
			ini = ini or A[i][1]
			fim = A[i][1]
		end
	end
	return ini, fim
end
Rota.SEPARA, Rota.JUNTA = separadas()
Rota.PARADA = { ini = 1700, fim = 2110, s = 1870 } -- trecho em que se para (posto na A, mercado e oficina na B) e o meio dele

--- Ponto (x, z, rumo em graus) da rota `lado` a `s` studs do marco zero. Antes do começo e depois do fim segue reto.
function Rota.ponto(s, lado)
	local P = Dados.rotas[lado] or Dados.rotas.A -- "T" (tronco comum) serve qualquer uma
	if s <= P[1][1] then
		return P[1][2] + (s - P[1][1]), P[1][3], P[1][4]
	end
	local a, b = 1, #P
	if s >= P[b][1] then return P[b][2] + (s - P[b][1]), P[b][3], P[b][4] end
	while b - a > 1 do
		local m = math.floor((a + b) / 2)
		if P[m][1] <= s then a = m else b = m end
	end
	local p, q = P[a], P[b]
	local t = (s - p[1]) / math.max(1e-6, q[1] - p[1])
	return p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t, p[4] + (q[4] - p[4]) * t
end

--- Projeção de (x, z) numa das rotas -> s, desvio lateral (+ = direita), rumo.
function Rota.projeta(x, z, lado)
	local P = Dados.rotas[lado] or Dados.rotas.A
	local melhor, ms, ml, mr = math.huge, P[1][1], 0, P[1][4]
	for i = 1, #P - 1 do
		local p, q = P[i], P[i + 1]
		local dx, dz = q[2] - p[2], q[3] - p[3]
		local L2 = dx * dx + dz * dz
		local t = ((x - p[2]) * dx + (z - p[3]) * dz) / L2
		if t < 0 and i > 1 then t = 0 elseif t > 1 and i < #P - 1 then t = 1 end
		local ex, ez = x - (p[2] + dx * t), z - (p[3] + dz * t)
		local d = ex * ex + ez * ez
		if d < melhor then
			local L = math.sqrt(L2)
			melhor, ms, mr = d, p[1] + (q[1] - p[1]) * t, p[4] + (q[4] - p[4]) * math.max(0, math.min(1, t))
			ml = (dx * ez - dz * ex) / L
		end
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

function Rota.km(s) return math.max(0, s / Dados.KM) end

--- "km 4,7"
function Rota.kmTexto(s)
	local k = math.floor(Rota.km(s) * 10 + 0.5)
	return string.format("%d,%d", math.floor(k / 10), k % 10)
end

--- Pontos do mapa com este nome: { { x, y, z, giro }, ... }
function Rota.pontos(nome)
	local r = {}
	for _, p in ipairs(Dados.pontos) do
		if p[1] == nome then table.insert(r, { p[2], p[3], p[4], p[5] }) end
	end
	return r
end

--- Pontos cujo nome começa com o prefixo: { { nome, x, y, z, giro }, ... }
function Rota.pontosCom(prefixo)
	local r = {}
	for _, p in ipairs(Dados.pontos) do
		if string.sub(p[1], 1, #prefixo) == prefixo then table.insert(r, p) end
	end
	return r
end

return Rota
