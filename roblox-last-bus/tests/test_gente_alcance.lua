-- LASTBUS-GENTE: em cada parada, os pontos em que os sobreviventes esperam estão livres (ninguém dentro de parede nem de móvel), dá para chegar a pé a
-- partir das portas do ônibus estacionado, e o caminho de volta deles, pelas pegadas de quem chamou, não encosta em nada.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 5, destino = "longa", semPerigos = true })
local Regra, Sob = require(SHARED.GenteRegra), require(MODS.Sobreviventes)
local A = JOGADOR(1, "Ana")
ANDAR(0.5)
Tempestade.passo = function() end
Sob.passo = function() end -- aqui só o mapa e as contas

local function folga(solidos, x, z, y) -- distância do ponto até o sólido mais perto, na altura do corpo
	local menor, quem = 1e9, "nada"
	for _, a in ipairs(solidos) do
		if a.y1 > y + 0.7 and a.y0 < y + 5.5 then
			local dx, dz = x - a.x, z - a.z
			local u, v = math.max(0, math.abs(dx * a.rx + dz * a.rz) - a.hx), math.max(0, math.abs(-dx * a.rz + dz * a.rx) - a.hz)
			local d = math.sqrt(u * u + v * v)
			if d < menor then menor, quem = d, a.p.Parent.Name end
		end
	end
	return menor, quem
end

--- Passeio de um jogador da porta até o ponto, pela planta, com folga de quem anda (1,3 stud de tudo). -> pegadas
local function passeio(solidos, sx, sz, tx, tz)
	local x0, z0, W, H = math.min(sx, tx) - 45, math.min(sz, tz) - 25, 0, 0
	W, H = math.floor(math.abs(sx - tx) + 90), math.floor(math.abs(sz - tz) + 50)
	local function livre(i, k)
		local x, z = x0 + i, z0 + k
		for _, a in ipairs(solidos) do
			if a.y1 > 1.2 and a.y0 < 5 and math.abs(x - a.x) < a.r + 2 and math.abs(z - a.z) < a.r + 2 then
				local dx, dz = x - a.x, z - a.z
				if math.abs(dx * a.rx + dz * a.rz) < a.hx + 1.3 and math.abs(-dx * a.rz + dz * a.rx) < a.hz + 1.3 then return false end
			end
		end
		return true
	end
	local function n(x, z) return math.floor(x - x0 + 0.5) * 1000 + math.floor(z - z0 + 0.5) end
	local de, fila, fim = { [n(sx, sz)] = -1 }, { n(sx, sz) }, n(tx, tz)
	local a = 1
	while fila[a] and not de[fim] do
		local c = fila[a]
		a = a + 1
		for _, d in ipairs({ 1000, 1, -1000, -1 }) do
			local q = c + d
			local i, k = q // 1000, q % 1000
			if not de[q] and i >= 0 and i <= W and k >= 0 and k <= H and (q == fim or livre(i, k)) then
				de[q] = c
				table.insert(fila, q)
			end
		end
	end
	local r, c = {}, fim
	while de[c] and c ~= -1 do
		table.insert(r, 1, { x0 + c // 1000, 0, z0 + c % 1000 })
		c = de[c]
	end
	return r
end

local ONDE = { { "posto", 1, "A" }, { "mercado", 1, "B" }, { "oficina", 1, "B", "mercado" }, { "fazenda", 2, "A" }, { "cooperativa", 2, "B" } }
local vistos, curvas = 0, 0
for _, o in ipairs(ONDE) do
	local lugar, parada, lado = o[1], Rota.paradas[o[2]], o[3]
	for n = math.floor(parada.s / 100) - 3, math.floor(parada.s / 100) + 4 do Mapa.monta(n) end
	local q = Rota.pontos((o[4] or lugar) .. ".Onibus1")[1]
	Onibus.move(CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4]), 0), 0)
	ANDAR(0.2)
	local solidos = SOLIDOS(true)
	local b, f = Onibus.chassi.Position, Onibus.chassi.CFrame.LookVector
	table.insert(solidos, { p = Onibus.chassi, x = b.X, z = b.Z, y0 = 1.7, y1 = 11.9, hx = 22.7, hz = 6.3, rx = f.X, rz = f.Z, r = 23.6 })
	local porta = Onibus.paraMundo(9.2, 0, 3.5)
	local chega = ALCANCE(solidos, b.X - 110, b.X + 110, b.Z - 40, b.Z + 180, porta.X, porta.Z)
	Sob.livre = function(p1, p2)
		local dx, dz = p2[1] - p1[1], p2[3] - p1[3]
		local n = math.max(1e-6, math.sqrt(dx * dx + dz * dz))
		for _, a in ipairs(solidos) do
			if a.y1 > math.min(p1[2], p2[2]) + 1.2 and a.y0 < 5 and CRUZA(a, (p1[1] + p2[1]) / 2, (p1[3] + p2[3]) / 2, n / 2, 1, dx / n, dz / n) then return false end
		end
		return true
	end
	for _, k in ipairs(Rota.pontosCom(lugar .. ".Gente")) do
		vistos = vistos + 1
		local d, quem = folga(solidos, k[2], k[4], k[3])
		check(d > 1.3, string.format("%s: livre em volta (%.1f studs até %s)", k[1], d, quem))
		check(chega(k[2], k[4], 1), k[1] .. ": dá para chegar a pé da porta do ônibus")
		local de, ate = { k[2], k[3], k[4] }, { porta.X, 0, porta.Z }
		local pegadas = {}
		for _, p in ipairs(passeio(solidos, porta.X, porta.Z, k[2], k[4])) do Regra.marca(pegadas, p[1], p[2], p[3]) end
		local c = Regra.caminho(de, ate, pegadas, Sob.livre)
		local bate = 0
		for i = 3, #c - 1 do if not Sob.livre(c[i - 1], c[i]) then bate = bate + 1 end end
		local reto = math.sqrt((de[1] - ate[1]) ^ 2 + (de[3] - ate[3]) ^ 2)
		check(#pegadas > 3 and bate == 0 and c.comp < reto * 1.6 + 12, string.format("%s: volta sem encostar em nada (%d pontos, %.0f studs para %.0f em linha reta, %d batidas)", k[1], #c, c.comp, reto, bate))
		if #c > 2 then curvas = curvas + 1 end
	end
end
check(curvas > 0, "pelo menos um deles precisa contornar alguma coisa (" .. curvas .. ")")
check(vistos == 13, "os 13 pontos foram olhados (" .. vistos .. ")")
FIM()
