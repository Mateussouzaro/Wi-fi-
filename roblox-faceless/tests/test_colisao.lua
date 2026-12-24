-- FACELESS-COLISAO: o monstro não atravessa nada: a geometria (Shared/Colisao), a rota própria (Modules/Rotas) e o corpo sólido andando pelo hotel de
-- verdade, na ronda e na caça, com portas abrindo e fechando.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local Colisao, Config, Planta = require(SHARED.Colisao), require(SHARED.Config), require(SHARED.Planta)
local C = Config.MONSTRO
local K = C.CORPO
local function perto(a, b, t) return math.abs(a - b) <= (t or 0.01) end
local V = Vector3.new

-- 1. sair de dentro do sólido ------------------------------------------------------------------------------------------------
local muro = { x = 0, y = 5, z = 0, sx = 20, sy = 10, sz = 1 }
local ix = Colisao.indice({ muro })
local x, z, coube, bateu = Colisao.fora(ix, 3, 0, 1, K)
check(coube and bateu and perto(x, 3) and perto(z, 0.5 + K.RAIO), "encosta na parede: sai de frente, sem escorregar de lado")
x, z, coube, bateu = Colisao.fora(ix, 3, 0, 2, K)
check(coube and not bateu and x == 3 and z == 2, "longe dela não mexe em nada")
x, z, coube = Colisao.fora(ix, 3, 0, -0.2, K)
check(coube and perto(z, -0.5 - K.RAIO), "com o meio do corpo dentro, sai pelo lado mais perto")
x, z, coube = Colisao.fora(ix, 10.4, 0, 0.9, K)
check(coube and perto(math.sqrt((x - 10) ^ 2 + (z - 0.5) ^ 2), K.RAIO), "na quina, contorna a quina")
check(select(3, Colisao.fora(ix, 0, 20, 0, K)) and not select(4, Colisao.fora(ix, 0, 20, 0, K)), "outro andar não conta")
local baixo = Colisao.indice({ { x = 0, y = 0.4, z = 0, sx = 4, sy = 0.8, sz = 4 }, { x = 20, y = 9, z = 0, sx = 4, sy = 1, sz = 4 } })
check(not select(4, Colisao.fora(baixo, 0, 0, 0, K)) and not select(4, Colisao.fora(baixo, 20, 0, 0, K)), "degrau baixo e verga por cima da cabeça não seguram")
for _, g in ipairs({ 0, 30, 45, 80, 90, 133, 180, 270 }) do -- caixa girada: o mesmo caso visto do referencial dela
	local a = Colisao.indice({ { x = 7, y = 4, z = -3, sx = 6, sy = 8, sz = 2, rot = g } })
	local dx, dz = Planta.girar(1, 1.6, g)
	local ex, ez = Planta.girar(1, 1 + K.RAIO, g)
	local px, pz, ok = Colisao.fora(a, 7 + dx, 0, -3 + dz, K)
	check(ok and perto(px, 7 + ex) and perto(pz, -3 + ez), "caixa girada " .. g .. ": sai pela face certa")
end
local canto = Colisao.indice({ muro, { x = 5, y = 5, z = 5, sx = 1, sy = 10, sz = 10 } })
x, z, coube = Colisao.fora(canto, 4.2, 0, 0.8, K)
check(coube and perto(x, 4.5 - K.RAIO, 0.03) and perto(z, 0.5 + K.RAIO, 0.03), "num canto encosta nas duas paredes")
local fenda = Colisao.indice({ { x = 0, y = 5, z = 0, sx = 1, sy = 10, sz = 10 }, { x = 2.6, y = 5, z = 0, sx = 1, sy = 10, sz = 10 } })
check(not select(3, Colisao.fora(fenda, 1.3, 0, 0, K)), "fenda mais estreita que o corpo: não cabe, e ele sabe")

-- 2. o corpo inteiro passa em linha reta? --------------------------------------------------------------------------------------
check(Colisao.passa(ix, -5, 1.7, 5, 1.7, 0, K) and not Colisao.passa(ix, -5, 1.5, 5, 1.5, 0, K), "rente à parede: passa quem tem espaço para o ombro")
check(not Colisao.passa(ix, 0, 5, 0, -5, 0, K) and not Colisao.passa(ix, 0, 0, 0, 0, 0, K), "atravessar a parede, ou já estar nela, não passa")
check(not Colisao.passa(ix, 8, 3, 13, -1, 0, K) and Colisao.passa(ix, 8, 6, 15, 0, 0, K), "corte de quina: só com folga")
check(Colisao.passa(ix, 0, 5, 0, -5, 0, K, nil, 1) == false and Colisao.passa(baixo, -5, 0, 5, 0, 0, K), "por cima do degrau baixo, passa")
local porta = Colisao.caixa({ x = 30, y = 4, z = 0, sx = 1, sy = 8, sz = 5 })
check(Colisao.passa(ix, 25, 0, 35, 0, 0, K) and not Colisao.passa(ix, 25, 0, 35, 0, 0, K, { porta }), "porta fechada (caixa viva) segura; aberta, não")
-- contra a conta de força bruta, em caixas e linhas sorteadas
local rng = RNG(3)
local erros = 0
for _ = 1, 400 do
	local c = { x = rng() * 6 - 3, y = 4, z = rng() * 6 - 3, sx = 0.5 + rng() * 5, sy = 8, sz = 0.5 + rng() * 5, rot = rng() * 360 }
	local um = Colisao.indice({ c })
	local ax, az, bx, bz = rng() * 16 - 8, rng() * 16 - 8, rng() * 16 - 8, rng() * 16 - 8
	local m = 1e9
	for i = 0, 400 do
		local lx, lz = Planta.girar(ax + (bx - ax) * i / 400 - c.x, az + (bz - az) * i / 400 - c.z, -c.rot)
		m = math.min(m, math.sqrt(math.max(math.abs(lx) - c.sx / 2, 0) ^ 2 + math.max(math.abs(lz) - c.sz / 2, 0) ^ 2))
	end
	if math.abs(m - K.RAIO) > 0.03 and (m > K.RAIO) ~= Colisao.passa(um, ax, az, bx, bz, 0, K) then erros = erros + 1 end
end
check(erros == 0, "400 linhas sorteadas iguais à força bruta (" .. erros .. " diferentes)")

-- 3. a linha de um braço até a parede --------------------------------------------------------------------------------------------
local f, n = Colisao.linha(ix, V(0, 4, 4), V(0, 4, -4), 0)
check(perto(f, 3.5 / 8) and perto(n.Z, 1) and perto(n.X, 0), "bate na face de frente, no ponto certo")
f, n = Colisao.linha(ix, V(0, 4, 4), V(0, 4, -4), 0.2)
check(perto(f, 3.3 / 8), "com folga, para antes")
check(Colisao.linha(ix, V(0, 4, 0), V(0, 4, 6), 0) == nil and Colisao.linha(ix, V(0, 12, 4), V(0, 12, -4), 0) == nil, "quem já está dentro sai; por cima do muro passa")
f, n = Colisao.linha(ix, V(0, 14, 0), V(0, 6, 0), 0)
check(perto(f, 0.5) and perto(n.Y, 1), "de cima para baixo, encontra o topo")
f, n = Colisao.linha(Colisao.indice({ { x = 0, y = 4, z = 0, sx = 2, sy = 8, sz = 2, rot = 45 } }), V(-6, 4, -1), V(6, 4, -1), 0)
check(f ~= nil and perto(math.abs(n.X), math.sqrt(0.5)) and perto(n.X * n.X + n.Z * n.Z, 1) and n.X < 0, "caixa girada: a normal gira junto")

-- 4. o hotel --------------------------------------------------------------------------------------------------------------------
dofile("tests/solido.lua")
local M, R, r = SOLIDO.M, SOLIDO.R, SOLIDO.medida
check(R ~= nil and ctx.solidos ~= nil and M.passa ~= nil, "no servidor ele tem rota própria e corpo sólido")
M.reiniciar()
M.acordar()
M.pos, M.waypoints, M.wi, M.cmd, M.destino = V(0, 14, -5), { V(0, 14, 12) }, 1, { estado = "PATROL", vel = 15 }, V(0, 14, 12)
for _ = 1, 20 do M.passo(0.05) end
check(M.diag.encostou > 0 and M.pos.Z < -0.4 - K.RAIO + 0.5 and Colisao.passa(R.ix, M.pos.X, M.pos.Z, M.pos.X, M.pos.Z, M.pos.Y, K, nil, K.RAIO - 0.06), "mandado contra a parede do corredor, encosta e não atravessa: " .. tostring(M.pos))
M.diag.falhas, M.diag.preso, M.diag.encostou = 0, 0, 0
local ruins, no = {}, {}
for _, l in ipairs({ { "nó", M.nos }, { "fundo", M.fundos } }) do
	for _, q in ipairs(l[2]) do
		no[q.id] = no[q.id] or q.pos
		if not Colisao.passa(R.ix, q.pos.X, q.pos.Z, q.pos.X, q.pos.Z, q.pos.Y, K) then table.insert(ruins, l[1] .. " " .. q.id) end
	end
end
check(#ruins == 0, "o corpo cabe em todo nó da ronda e em toda aparição (" .. table.concat(ruins, ", ") .. ")")

-- ronda: de um nó a outro, com o corpo sólido, o tempo todo fora de tudo
local function vai(a, b, vel)
	SOLIDO.por(no[a], no[b])
	M.marchar(no[b], vel or 7, 90)
	local ok = SOLIDO.correr(90, function() return M.marcha == nil end)
	check(ok and (M.pos - no[b]).Magnitude <= C.CHEGOU + 0.7, "vai de " .. a .. " a " .. b .. string.format(" (parou a %.1f studs)", (M.pos - no[b]).Magnitude))
end
for _, p in ipairs({ { "saguao_s", "escritorio" }, { "ca_1", "ca_l" }, { "cb_1", "cb_2" }, { "tec_4", "patamar" }, { "rest_1", "coz_1" }, { "porao_2", "ger" }, { "lav_1", "tec_2" }, { "gar_1", "gar_3" } }) do vai(p[1], p[2]) end
local t = {}
for q, n in pairs(r.moles) do table.insert(t, q .. " x" .. n) end
print(string.format("ronda: %d passos, %d dentro de algo, encostou %d, preso %d; por cima de: %s", r.passos, r.dentro, M.diag.encostou, M.diag.preso, table.concat(t, ", ")))
check(r.dentro == 0, "na ronda, nenhum passo dentro de parede, porta ou móvel: " .. table.concat(r.onde, " | "))
check(r.saltos == 0 and M.diag.falhas == 0, "sem saltos nem rotas que faltam")
for _, q in ipairs({ "entulho 2 -6", "entulho 1 -6", "entulho 73 -38" }) do r.moles[q] = nil end -- estes montes fecham o corredor de lado a lado: só por cima (0,7 stud de altura)
check(next(r.moles) == nil, "fora deles, não pisa em entulho nem atravessa folha de porta: " .. table.concat(t, ", "))

-- com pressa (caçando) corta rente às quinas, mas só por onde o corpo cabe; com calma guarda distância
do
	local function medir(de, t) -- comprimento, e o pedaço em que o corpo não cabe
		local s, ruim, a = 0, nil, de
		for i, p in ipairs(t) do -- no primeiro trecho pode raspar
			if math.abs(p.Y - a.Y) < 0.05 and not Colisao.passa(R.ix, a.X, a.Z, p.X, p.Z, a.Y, K, nil, K.RAIO - (i == 1 and 0.3 or 0.01)) then ruim = ruim or tostring(p) end
			s, a = s + (p - a).Magnitude, p
		end
		return s, ruim
	end
	local calma, pressa, ruim = 0, 0, {}
	for _, q in ipairs({ { "saguao_s", "escritorio" }, { "rest_1", "coz_1" }, { "tec_4", "patamar" } }) do
		local a, b = R.caminho(no[q[1]], no[q[2]], nil, false), R.caminho(no[q[1]], no[q[2]], nil, true)
		local ca, ra = medir(no[q[1]], a or {})
		local cb, rb = medir(no[q[1]], b or {})
		calma, pressa = calma + ca, pressa + cb
		if not a or not b or ra or rb then table.insert(ruim, q[1] .. " " .. tostring(ra or rb)) end
	end
	print(string.format("rotas: %.1f studs com calma, %.1f com pressa", calma, pressa))
	check(#ruim == 0, "o corpo cabe em toda a rota, com calma e com pressa: " .. table.concat(ruim, " | "))
	check(pressa < calma and pressa > calma * 0.7, "com pressa ele corta caminho")
	-- passagem da largura dele (2,2 a 2,5 studs): atrás dos geradores, ao lado das camas; e gente em cima de móvel alto: ninguém fica fora do alcance
	for _, q in ipairs({ { "atrás dos geradores", V(15, -14, -25), V(12, -11, -38.5) }, { "ao lado da cama do 104", V(44, 14, -32), V(31.5, 17, -33.5) }, { "ao lado da cama do 108", V(90, 14, -20), V(103.5, 17, -31) } }) do
		local pts, lado = R.caminho(q[2], q[3])
		local f = pts and pts[#pts]
		check(f ~= nil and not lado and ((f - q[3]) * V(1, 0, 1)).Magnitude < 1.2, "ele se espreme até " .. q[1] .. ": " .. tostring(f))
	end
	local escada = medir(no.tec_4, R.caminho(no.tec_4, no.patamar) or {})
	check(escada > 60 and escada < 120, "do corredor técnico ao patamar, sobe pela escada de emergência (" .. escada .. " studs)")
	for _, q in ipairs({ { "guarda-roupa do corredor", V(20, 14, -5), V(-4, 21, -1.9) }, { "estante do escritório", V(-45, 0, 28), V(-51.5, 8.4, 42.9) },
		{ "barril do porão, atrás do carrinho", V(42, -14, -16), V(57.8, -7.6, -11.9) } }) do
		local pts = R.caminho(q[2], q[3])
		local f = pts and pts[#pts]
		check(f ~= nil and math.abs(f.Y - q[2].Y) < 0.1 and ((f - q[3]) * V(1, 0, 1)).Magnitude < C.PEGAR_LADO, "alcança quem sobe no " .. q[1] .. ": " .. tostring(f))
	end
end
FIM()
