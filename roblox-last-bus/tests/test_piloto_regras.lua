-- LASTBUS-PILOTO: as contas da direção automática (Shared/Caminho e Solidos) e a promessa do servidor de nunca fechar a estrada com um
-- poste ou um carro.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 5, semPerigos = true })
local C, S = require(SHARED.Caminho), require(SHARED.Solidos)
local M = OnibusDados.CASCO

-- o que conta como sólido
local function caixa(s, d, hx, hy, hz, y, giro) -- caixa na estrada: s ao longo, d de lado
	local x, z, r = Rota.ponto(s, "T")
	r = math.rad(r)
	return C.solido(CFrame.new(x - math.sin(r) * d, y or hy, z + math.cos(r) * d) * CFrame.Angles(0, -r + (giro or 0), 0), Vector3.new(hx * 2, hy * 2, hz * 2))
end
local a = caixa(300, 5, 4, 3, 2)
check(math.abs(a.hx - 4) < 0.01 and math.abs(a.hz - 2) < 0.01 and math.abs(math.abs(a.rx) - 1) < 0.01, "uma caixa em pé vira o retângulo dela")
check(caixa(300, 5, 4, 0.5, 2) == nil and caixa(300, 5, 4, 1, 2, 20) == nil, "meio-fio passa entre as rodas e placa alta passa por cima")
local deitado = C.solido(CFrame.new(100, 1.5, 0) * CFrame.Angles(0, 0, math.rad(84)), Vector3.new(1.2, 30, 1.2))
check(deitado.hx > 14 and deitado.hz < 0.8 and math.abs(math.abs(deitado.rx) - 1) < 0.01, string.format("poste caído vira uma faixa comprida e fina: %.1f x %.1f", deitado.hx, deitado.hz))

-- em quais desvios a carroceria encosta: igual à conta completa dos eixos
local sorte, erradas = Random.new(11), 0
for _ = 1, 3000 do
	local g, h = sorte:NextNumber(0, 6.28), sorte:NextNumber(0, 6.28)
	local q = { x = sorte:NextNumber(-40, 40), z = sorte:NextNumber(-40, 40), hx = sorte:NextNumber(0.5, 16), hz = sorte:NextNumber(0.5, 8), rx = math.cos(g), rz = math.sin(g) }
	q.r = math.sqrt(q.hx * q.hx + q.hz * q.hz)
	local fx, fz, o = math.cos(h), math.sin(h), sorte:NextNumber(-30, 60)
	local de, ate = C.encosta(q, 0, 0, 0, 1, fx, fz, M[3] / 2, M[1] / 2)
	local dentro = de ~= nil and o > de and o < ate
	if dentro ~= CRUZA(q, 0, o, M[3] / 2, M[1] / 2, fx, fz) then erradas = erradas + 1 end
end
check(erradas == 0, "3000 posições sorteadas: encostar pela conta rápida = encostar de verdade (" .. erradas .. " diferentes)")

-- o plano numa reta
local function plano(solidos, extra)
	local q = { lado = "T", s0 = 200, o0 = C.FAIXA, k0 = 0, s1 = 560, solidos = solidos, largo = function() return false end }
	for k, v in pairs(extra or {}) do q[k] = v end
	return C.planeja(q)
end
local function maior(p, fn) local m = -1e9 for i = 0, p.n do m = math.max(m, fn(i)) end return m end
local p = plano({})
check(maior(p, function(i) return math.abs(p.o[i] - C.FAIXA) end) < 0.05 and C.velocidade(p, 400) > 62, "pista livre: segue reto na mão certa, sem limite")
p = plano({ caixa(380, 9, 8, 3, 3) })
check(C.confere(p, { caixa(380, 9, 8, 3, 3) }) == 0, "carro parado na faixa: passa com folga")
check(math.abs(p.o[p.n] - C.FAIXA) < 1 and math.abs(p.o[0] - C.FAIXA) < 0.01, "e volta para a mão certa depois dele")
check(maior(p, function(i) return i > 0 and math.abs(p.o[i] - p.o[i - 1]) or 0 end) < 4.6, "a linha nunca pede mais do que o ônibus consegue virar")
check(C.velocidade(p, 380) < 62 or maior(p, function(i) return -p.v[i] end) > -62, "e passa mais devagar ao lado dele")
local parede = {}
for d = -34, 76, 8 do table.insert(parede, caixa(400, d, 2, 4, 5)) end
p = plano(parede)
check(p.trava ~= nil and C.velocidade(p, 392) == 0 and C.velocidade(p, 250) > 20, "estrada fechada: para antes, freando aos poucos")
check(C.confere(p, {}) == 0 and p.trava == nil and C.velocidade(p, 392) > 20, "liberou, o mesmo plano volta a valer")

-- parada marcada: chega reto e em cima
p = plano({}, { s1 = 520, paradas = { { 440, 16 } } })
local o, incl = C.desvio(p, 440)
check(math.abs(o - 16) < 0.3 and math.abs(incl) < 0.03, string.format("na parada o ônibus está no lugar e alinhado: %.2f de lado, inclinação %.3f", o, incl))

-- encostar do lado de alguém: só até onde cabe
local carro = caixa(400, 23.6, 8.2, 3, 3.1)
check(C.vaga("T", 409, 18, 9, {}) == 18, "acostamento livre: encosta onde se quer")
local v = C.vaga("T", 409, 18, 9, { carro })
check(v ~= nil and v < 13 and v >= 9, "carro largado no acostamento: encosta só até onde cabe (" .. tostring(v) .. ")")
check(C.vaga("T", 460, 18, 9, parede) == 18 and C.vaga("T", 409, 18, 9, parede) == nil, "tudo fechado: não há vaga")
local vx, vz, vr = Rota.ponto(409, "T")
vr = math.rad(vr)
local function em(o) return vx - math.sin(vr) * o, vz + math.cos(vr) * o end
local ax, az = em(v)
check(not C.toca(carro, ax, az, math.cos(vr), math.sin(vr), 0.3), "nessa vaga o ônibus não toca no carro")
ax, az = em(18)
check(C.toca(carro, ax, az, math.cos(vr), math.sin(vr), 0), "e onde se queria tocaria")

-- trocar de plano no meio de uma curva não pode mudar a linha de repente
local s2, d2 = Rota.projeta(Rota.pontos("posto.Onibus1")[1][1], Rota.pontos("posto.Onibus1")[1][3], "A")
for n = 14, 24 do Mapa.monta(n) end
local function largo() return true end
local sol = S.perto("A", s2 - 60, s2 + 340, largo)
local ini = C.planeja({ lado = "A", s0 = s2 - 16, o0 = d2, k0 = 0, s1 = s2 + 300, solidos = sol, largo = largo })
check(C.confere(ini, sol) == 0, "sai do posto sem passar apertado na bomba")
for j = 2, 9 do
	local novo = C.planeja({ lado = "A", s0 = ini.s0 + j * 8, o0 = ini.o[j], k0 = ini.o[j] - ini.o[j - 1], s1 = s2 + 300, solidos = sol, largo = largo })
	local junto = C.emenda(ini, j, novo)
	local pior = C.confere(junto, sol)
	local quina = 0
	for i = 1, junto.n - 1 do quina = math.max(quina, math.abs(junto.o[i + 1] - 2 * junto.o[i] + junto.o[i - 1])) end
	check(pior == 0 and quina < 1.7, string.format("emenda no passo %d: continua folgado (%d) e sem quina (%.2f)", j, pior, quina))
end

-- seguir a linha: carrinho com o mesmo volante lento e o mesmo escorregão da física do jogo
local B, F = Config.ONIBUS, require(SHARED.OnibusFisica)
p = plano({ caixa(330, 9, 8, 3, 3), caixa(430, -8, 8, 3, 3) }, { s1 = 640 })
local x, z, r = Rota.ponto(204, "T")
local yaw, vol, v, vx, vz, fora = math.rad(r), 0, 30, 0, 0, 0
x, z = x - math.sin(yaw) * 9, z + math.cos(yaw) * 9
vx, vz = math.cos(yaw) * v, math.sin(yaw) * v
for _ = 1, 60 * 12 do
	local fx, fz = math.cos(yaw), math.sin(yaw)
	local quer, s, d = C.volante(p, x, z, fx, fz, v, false, B)
	if s > 610 then break end
	fora = math.max(fora, math.abs(d))
	vol = F.suaviza(vol, quer, 1 / 60, B)
	yaw = yaw - F.giro(vol, v, 1, B) / 60
	v = math.min(v + 11 / 60, C.velocidade(p, s))
	local vl = -vx * math.sin(yaw) + vz * math.cos(yaw)
	vl = vl - vl * B.ARRASTO_LATERAL / 60
	vx, vz = math.cos(yaw) * v - math.sin(yaw) * vl, math.sin(yaw) * v + math.cos(yaw) * vl
	x, z = x + vx / 60, z + vz / 60
end
check(fora < 1.2, string.format("em volta de dois obstáculos fica a %.2f stud da linha, no máximo", fora))

-- o servidor só derruba onde ainda sobra passagem
for n = 24, 42 do Mapa.monta(n) end
local function perigo(tipo, sBus, lado)
	Onibus.e.s, Onibus.e.v, Onibus.e.lado = sBus, 0, "T"
	for i = #EVENTOS, 1, -1 do EVENTOS[i] = nil end
	local ok = Perigos.dispara({ tipo = tipo, lado = lado or 1, forca = 1 }, 3)
	local e
	for _, q in ipairs(EVENTOS) do if q.e.t == "perigo" then e = q.e end end
	return ok, e
end
local fechados = {}
for _, f in ipairs(workspace.Mapa:GetChildren()) do
	for _, m in ipairs(f:GetChildren()) do
		if m.Name == "poste" then
			local q = m:GetPivot().Position
			local s, l, d = Rota.onde(q.X, q.Z)
			if s > 3000 and s < 3860 and math.abs(d) < 60 and not S.passa(l, s, { S.poste(q.X, q.Z, s, l) }) then fechados[math.floor(s + 0.5)] = true end
		end
	end
end
check(next(fechados) ~= nil, "há postes que, caindo, fechariam a estrada")
for s = 3020, 3560, 45 do
	Perigos.comeca(function() return 0.4 end)
	local ok, e = perigo("raio", s)
	if ok then check(not fechados[math.floor(e.s + 0.5)], string.format("raio com o ônibus em %d: o poste escolhido (%.0f) deixa passagem", s, e.s)) end
end
-- dois perigos quase juntos: o segundo conta com o primeiro, que ainda está no ar
local juntos = 0
for s = 3040, 3440, 40 do
	Perigos.comeca(function() return 0.4 end)
	local l = {}
	local ok1, e1 = perigo("raio", s)
	if ok1 then table.insert(l, S.poste(e1.x, e1.z, e1.s, "T")) end
	local ok2, e2 = perigo("carro", s + 20)
	if ok2 then table.insert(l, S.carro(e2.x, e2.z)) end
	if ok1 and ok2 then
		juntos = juntos + 1
		local de, ate = math.min(e1.s - 160, e2.s - 160, 3390), math.max(e1.s, e2.s) + 120 -- 3390: antes da árvore caída, não em cima dela
		local todos = S.perto("T", de - 10, ate + 10)
		for _, q in ipairs(l) do table.insert(todos, q) end
		local pl = C.planeja({ lado = "T", s0 = de, o0 = C.FAIXA, s1 = ate, solidos = todos, largo = function() return false end })
		check(C.confere(pl, todos) == 0, string.format("poste em %.0f e carro em %.0f juntos: ainda se passa com folga", e1.s, e2.s))
	end
end
check(juntos >= 3, "casos com os dois ao mesmo tempo: " .. juntos)
FIM()
