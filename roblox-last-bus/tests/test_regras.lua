-- LASTBUS-BASE: as regras puras (sem mundo): rota, ônibus, tempestade, sobrevivência, itens, profissões, títulos, objetivo e fim.
dofile("tests/comum.lua")
local C, Rota, F, T = require(SHARED.Config), require(SHARED.Rota), require(SHARED.OnibusFisica), require(SHARED.TempestadeRegra)
local S, I, P, D = require(SHARED.SobrevivenciaRegra), require(SHARED.ItensDados), require(SHARED.Profissoes), require(SHARED.OnibusDados)
local R, Tit, Kit = require(SHARED.PartidaRegra), require(SHARED.Titulos), require(SHARED.KitDados)
local Regioes, Viagem = require(SHARED.Regioes), require(SHARED.Viagem)
local B = C.ONIBUS

-- experiência
check(C.XP.nivel(0) == 1 and C.XP.nivel(79) == 1 and C.XP.nivel(80) == 2 and C.XP.nivel(320) == 3, "níveis")
for n = 1, 30 do check(C.XP.nivel(C.XP.para(n)) == n, "nível " .. n .. " bate com o custo") end

-- rota: ida e volta em toda a extensão, nas duas opções
local erroS, erroL = 0, 0
for _, lado in ipairs(Rota.lados) do
	for s = 0, math.floor(Rota.FIM), 17 do
		for _, d in ipairs({ -20, 0, 12 }) do
			local x, z, rumo = Rota.ponto(s, lado)
			local r = math.rad(rumo)
			local s2, l2 = Rota.projeta(x - math.sin(r) * d, z + math.cos(r) * d, lado)
			erroS, erroL = math.max(erroS, math.abs(s2 - s)), math.max(erroL, math.abs(l2 - d))
		end
	end
end
check(erroS < 6 and erroL < 1.2, string.format("projeção devolve o mesmo ponto (erro %.2f / %.2f)", erroS, erroL))
check(near(select(2, Rota.ponto(1870, "A")), -228.95, 1) and near(select(2, Rota.ponto(1870, "B")), 228.95, 1), "posto à esquerda, mercado à direita")
local _, ladoX = Rota.onde(1870, -230)
check(ladoX == "A" and select(2, Rota.onde(1870, 230)) == "B" and select(2, Rota.onde(300, 5)) == "T", "sabe em que braço está")
check(Rota.kmTexto(1880) == "4,7" and Rota.kmTexto(-50) == "0,0", "quilômetro com vírgula")

-- ônibus: arranque, final, freio, curva
local vmax, forca, curva = F.limites({}, B)
local v, t, m, t30 = 0, 0, 1, nil
while t < 40 do
	m = F.marchaAuto(v, m, B)
	v = v + F.acelera({ acel = 1, marcha = m, ligado = true }, v, vmax, forca, B) / 60
	t = t + 1 / 60
	if not t30 and v >= 30 then t30 = t end
end
check(v > B.VMAX * 0.95 and v <= B.VMAX * 1.02, string.format("chega na velocidade final (%.1f)", v))
check(t30 > 2.5 and t30 < 7, string.format("arranque pesado, mas não lento (30 studs/s em %.1f s)", t30))
-- com motor ruim ou pneu furado a caixa automática ainda troca de marcha (já ficou presa em primeira, a 5 studs/s)
for nome, pecas in pairs({ ["motor ruim"] = { saudeMotor = 0 }, ["pneu furado"] = { pneu = 0 }, ["os dois"] = { saudeMotor = 0, pneu = 0 }, ["motor melhorado"] = { motorNivel = 3 } }) do
	local lim, puxa = F.limites(pecas, B)
	local vv, mm = 0, 1
	for _ = 1, 60 * 40 do
		mm = F.marchaAuto(vv, mm, B)
		vv = vv + F.acelera({ acel = 1, marcha = mm, ligado = true }, vv, lim, puxa, B) / 60
	end
	check(vv > lim * 0.93, string.format("%s: chega a %.0f de %.0f", nome, vv, lim))
end
local d, vf = 0, v
while vf > 0.5 do
	vf = vf + F.acelera({ freio = 1, marcha = 5, ligado = true }, vf, vmax, forca, B) / 60
	d = d + vf / 60
end
check(d > 35 and d < 75, string.format("freia em %.0f studs", d))
local raio = 8 / math.abs(F.giro(1, 8, curva, B))
check(raio < 50, string.format("manobra: raio %.0f", raio))
check(math.abs(F.giro(1, 60, curva, B)) * 60 <= B.GIRO_LATERAL * 1.01, "em alta velocidade a curva abre")
check(F.giro(1, 10, curva, B) < 0 and F.giro(1, -10, curva, B) > 0, "de ré o volante inverte")
local vf2 = F.limites({ pneu = 0 }, B)
check(vf2 < vmax * 0.6 and vf2 > 25, "pneu furado anda devagar, mas anda")
check(F.limites({ saudeMotor = 10 }, B) >= 30, "motor ruim ainda leva até a parada")
check(F.acelera({ acel = 1, marcha = "N", ligado = true }, 0, vmax, forca, B) == 0, "ponto morto não puxa")
check(F.acelera({ acel = 1, marcha = 1, ligado = false }, 0, vmax, forca, B) == 0, "motor desligado não puxa")
check(F.batida(30, 28, B) == 0 and F.batida(50, 5, B) > 20, "freada não machuca, poste machuca")
local CURTA = C.VIAGENS.curta
check(F.autonomiaKm(B.DIESEL_INICIAL, CURTA.LITROS_KM) > 4.9 and F.autonomiaKm(B.DIESEL_INICIAL, CURTA.LITROS_KM) < 9.5, "sai com diesel para chegar na parada e não no fim")

-- tempestade
local W = setmetatable({ VEL = CURTA.VEL, LONGE = CURTA.LONGE }, { __index = C.TORNADO })
for _, fator in ipairs({ 0.92, 1, 1.05 }) do -- sozinho, grupo pequeno, ônibus cheio
	local s, tempo, parada = W.INICIO, 0, nil
	while not parada and tempo < 900 do
		s = T.passo(s, 0.1, math.min(1870, tempo * 42), W, C.KM, fator) -- ônibus a 42 studs/s de média até a parada
		tempo = tempo + 0.1
		if not parada and s >= 1870 - W.RAIO_NUCLEO then parada = tempo end
	end
	local explora = parada - 1870 / 42
	print(string.format("fator %.2f: ele chega na parada em %.0f s; tempo de exploração %.0f s", fator, parada, explora))
	check(explora > 130 and explora < 200, string.format("tempo de exploração na parada: %.0f s", explora))
end
local sr, vr = 1800, 1
for _ = 1, 600 do sr, vr = T.passo(sr, 0.1, 1870, W, C.KM, 1) end
check(sr == 1870 + W.RONDA and vr == 0, "em cima do ônibus parado ele fica rondando, não passa direto: " .. sr) -- antes passava e ia embora
check(select(2, T.passo(sr, 0.1, 1900, W, C.KM, 1)) > 10, "o ônibus andou: ele vai atrás")
check(T.passo(sr, 0.1, 1700, W, C.KM, 1) == sr, "ônibus de ré não puxa ele para trás")
check(T.passo(sr, 1, nil, W, C.KM, 1) > sr + 10, "sem ônibus para esperar, segue")
check(T.eta(0, 10, 562, W) == 50 and T.eta(100, 10, 50, W) == 0, "tempo até ele chegar")
check(T.vento(0, W) == 1 and T.vento(W.RAIO_VENTO, W) == 0, "vento cresce perto")
local antes = -1
for i = 0, 60 do
	local g = T.estrago(i * 10 - 100, 200, 0.5, W)
	check(g >= antes, "estrago nunca diminui")
	antes = g
end
check(antes == 4, "por fim leva tudo")
check(T.relogio(65) == "1:05" and T.relogio(-3) == "0:00", "relógio")

-- sobrevivência: 12 minutos sem comer não matam; com tudo zerado, machuca aos poucos
local V = C.VIDA
local e = S.novo(V)
for _ = 1, 600 do S.passo(e, 1, {}, V) end
check(e.fome > 0 and e.sede > 0 and e.vida > 0, string.format("10 min sem nada: fome %.0f sede %.0f vida %.0f", e.fome, e.sede, e.vida))
local e2 = S.novo(V)
local avisos = {}
for _ = 1, 1000 do for _, a in ipairs(S.passo(e2, 1, {}, V)) do table.insert(avisos, a[1] .. ":" .. a[2]) end end
local sede, fome = {}, {}
for _, a in ipairs(avisos) do table.insert(a:sub(1, 4) == "sede" and sede or fome, a:sub(6)) end
check(table.concat(sede, " ") == "aviso critico zerou" and table.concat(fome, " ") == "aviso critico zerou", "avisa duas vezes antes de faltar: " .. table.concat(avisos, " "))
local e3 = S.novo(V)
e3.energia = 100
local corre = 0
while e3.energia > 0 do S.passo(e3, 0.1, { correndo = true }, V) corre = corre + 0.1 end
check(corre > 10 and corre < 18, string.format("corre %.0f s sem parar", corre))
check(S.velocidade(S.novo(V), { carga = true }, C.ANDAR, V) < C.ANDAR.NORMAL and S.velocidade(S.novo(V), { amigo = true, correndo = true }, C.ANDAR, V) == C.ANDAR.AMIGO, "peso deixa mais lento")
local e4 = S.novo(V)
e4.vida, e4.sangra = 40, true
check(S.usa(e4, I.ITENS.atadura, 1) and not e4.sangra and e4.vida == 65, "atadura estanca e cura")

-- itens: toda parada garante o mínimo, qualquer que seja o sorteio
for semente = 1, 40 do
	for _, lugar in ipairs({ "rodoviaria", "posto", "mercado", "oficina" }) do
		local L = I.sorteia(lugar, 1 + semente % 12, RNG(semente))
		local n = {}
		for _, k in ipairs(L) do
			n[k] = (n[k] or 0) + 1
			if not I.ITENS[k] then check(false, "item inventado " .. tostring(k)) end
		end
		if lugar == "oficina" and (n.galao or 0) < 2 then check(false, "oficina sem diesel na semente " .. semente) end
		if lugar ~= "oficina" and ((n.agua or 0) < 1 or (n.comida or 0) < 1) then check(false, lugar .. " sem o básico") end
	end
end
for k, it in pairs(I.ITENS) do check(Kit[it.peca] ~= nil, "modelo do item " .. k) end
for _, L in pairs(I.LUGARES) do for k in pairs(L.pesos) do check(I.ITENS[k] ~= nil, "peso de item que existe: " .. k) end end
for k in pairs(I.VAGAS) do check(Kit[k] ~= nil, "móvel com vaga existe: " .. k) end
for k in pairs(I.BUSCA) do check(Kit[k] ~= nil, "móvel de busca existe: " .. k) end

-- profissões
check(#P.LISTA == 8, "oito profissões")
for t, q in pairs(P.TAREFA) do
	check(P.valida(q[1]) and P.tempo(10, t, q[1]) < P.tempo(10, t, "nenhuma") - 1e-6, "especialista mais rápido em " .. t)
	check(P.tempo(10, t, "nenhuma") == 10, "qualquer um consegue " .. t)
end
check(P.tempo(10, "motor", nil, true) < 10, "sozinho é mais rápido")

-- dentro do ônibus: da porta da frente se chega a tudo, e a catraca é a única passagem
local function chega(x0, z0)
	local visto, fila = {}, { { x0, z0 } }
	local function k(x, z) return math.floor(x * 4 + 0.5) .. "," .. math.floor(z * 4 + 0.5) end
	visto[k(x0, z0)] = true
	while #fila > 0 do
		local p = table.remove(fila)
		for _, q in ipairs({ { 0.25, 0 }, { -0.25, 0 }, { 0, 0.25 }, { 0, -0.25 } }) do
			local x, z = p[1] + q[1], p[2] + q[2]
			if D.dentro(x, z) and not visto[k(x, z)] then
				visto[k(x, z)] = true
				table.insert(fila, { x, z })
			end
		end
	end
	return function(x, z)
		x, z = D.maisPerto(x, z)
		for dx = -2, 2 do for dz = -2, 2 do if visto[k(x + dx * 0.25, z + dz * 0.25)] then return true end end end
		return false
	end
end
local alcanca = chega(5.0, -18.5)
for nome, p in pairs(D.POSTOS) do
	local x, z = D.maisPerto(p[1], p[2])
	check(alcanca(p[1], p[2]) and math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) < 0.6, "da porta se chega ao posto " .. nome)
end
-- quem senta fica na altura do banco também no servidor (corpo em pé: centro a 3 do piso; sentado: a 1,5 do assento)
for nome, a in pairs(D.ASSENTOS) do
	check(math.abs(D.altura(a[1], a[3]) + 3 - (a[2] + 1.5)) < 0.06, string.format("altura do corpo em %s: servidor %.2f, banco %.2f", nome, D.altura(a[1], a[3]) + 3, a[2] + 1.5))
end
for nome, a in pairs(D.ASSENTOS) do
	local x, z = D.maisPerto(a[1], a[3])
	check(alcanca(a[1], a[3]), "dá para sentar em " .. nome)
	check(math.sqrt((x - a[1]) ^ 2 + (z - a[3]) ^ 2) < 6, "levanta perto do banco " .. nome)
end
local n = 0
for _ in pairs(D.ASSENTOS) do n = n + 1 end
check(n >= 12 + 6, "banco para 12 jogadores e 6 sobreviventes (" .. n .. ")")
check(D.portaEm(-18.4) == "F" and D.portaEm(3) == "T" and D.portaEm(-5) == nil, "portas")
check(D.altura(5.5, -18) < D.PISO and D.altura(0, 0) == D.PISO, "degrau da porta")

-- títulos: um por pessoa, sem repetir enquanto houver
local lista = {}
for i = 1, 12 do table.insert(lista, { id = i, stats = { batidas = i == 3 and 4 or 0, consertos = i == 5 and 3 or 0, resgates = i == 7 and 2 or 0 } }) end
local tt = Tit.escolhe(lista)
check(tt[3].titulo == "QUEM DEU A CNH?" and tt[5].titulo == "MECÂNICO DO MILAGRE" and tt[7].titulo == "ANJO DA GUARDA", "títulos certos")
for i = 1, 12 do check(tt[i] and tt[i].frase ~= "" and not tt[i].frase:find("%%"), "todo mundo recebe um título") end

-- objetivo em cada momento
local function obj(m)
	local parada = Rota.paradas[1]
	local r = { fase = "viagem", s = 300, lado = "A", n = 1, parada = parada, textos = Regioes.lugar(parada, m.lado), via = "SIGA A AVENIDA", escolha = Regioes.escolha(parada), opcoes = Regioes.opcoes(parada), fim = 3940, chegada = 10, motorista = true, motor = true, estacionado = false, tombado = false, preso = false, diesel = 20, autonomia = 5,
		litros = 0, precisa = 20, galoes = { 0, 0 }, aBordo = 2, total = 2, portao = "aberto", KM = 400 }
	for k, q in pairs(m) do r[k] = q end
	return R.objetivo(r)
end
check(obj({ fase = "rodoviaria", motorista = false })[1] == "EMBARQUE NO ÔNIBUS", "obj embarcar")
check(obj({ fase = "rodoviaria", aBordo = 1 })[1] == "FALTA GENTE: 1 DE 2", "obj falta gente")
check(obj({ s = 760 })[1] == "ESCOLHAM O CAMINHO", "obj bifurcação")
check(obj({ s = 1500 })[1] == "PAREM NO POSTO" and obj({ s = 1500, lado = "B" })[1] == "PAREM NO MERCADO", "obj parada conforme o braço")
check(obj({ s = 1870, estacionado = true, galoes = { 1, 0 } })[3] == "bocal", "com galão na mão aponta o bocal")
check(obj({ s = 1870, estacionado = true, litros = 12 })[1] == "ACHEM DIESEL: FALTAM 8 L", "conta o que falta")
check(obj({ s = 1870, estacionado = true, litros = 20, aBordo = 1 })[1] == "TANQUE PRONTO. VOLTEM!", "obj concluído assim que abastece")
check(obj({ s = 2600, litros = 20, autonomia = 9 })[1] == "FUJAM PARA O ABRIGO", "obj fuga")
check(obj({ s = 2600, litros = 0, autonomia = 2 })[3] == "galao", "diesel não dá: aponta um galão")
check(obj({ fase = "abrigo" })[3] == "alavanca", "obj portão")
check(obj({ s = 1870, estacionado = true, litros = 20, aBordo = 2 })[1] == "PÉ NA ESTRADA", "tudo pronto e todos a bordo: PÉ NA ESTRADA")
-- viagem longa: as paradas seguintes
check(obj({ s = 2000, litros = 20, seguinte = 7000 })[2] == "Próxima parada no km 18", "saindo de uma parada: aponta a seguinte, não o abrigo")
local longe = obj({ s = -3000, n = 2, autonomia = 30 })
check(longe[1] == "PRÓXIMA PARADA: KM 5" and longe[2] == "Posto ou mercado. Diesel para 30 km", "a caminho da segunda parada: " .. longe[1] .. " / " .. longe[2])
check(obj({ s = -3000, n = 2, autonomia = 3 })[3] == "galao", "não chega na próxima parada: aponta um galão")
local tarefa = { texto = "ENCHAM O RADIADOR: 0 DE 3", sub = "O poço fica atrás do paiol", alvo = "tarefa" }
check(obj({ s = 1870, estacionado = true, litros = 20, tarefa = tarefa })[1] == tarefa.texto, "a tarefa da região aparece quando o diesel já está pronto")
check(obj({ s = 1870, estacionado = true, litros = 20, galoes = { 1, 0 }, tarefa = tarefa })[1] == tarefa.texto, "galão na mão com o tanque pronto não esconde a tarefa")
check(obj({ s = 1500, litros = 20, tarefa = tarefa })[1] == "PAREM NO POSTO", "só com a tarefa por fazer a parada continua marcada")

-- última chamada e fim
check(R.chamada(false, 70, 1, false, W) == false and R.chamada(false, 58, 1, false, W) == true and R.chamada(false, 58, 0, false, W) == false, "chamada só perto e com gente fora")
check(R.chamada(true, 65, 1, false, W) == true and R.chamada(true, 65, 0, false, W) == false, "chamada acaba quando todos embarcam")
check(R.chamada(false, math.huge, 3, true, W) == false, "sem tornado não há chamada")
check(R.fim({ portao = "fechado", casco = 0, dePe = 0, total = 1 }) == "vitoria" and R.fim({ portao = "aberto", casco = 0, dePe = 2, total = 2 }) == "onibus" and R.fim({ portao = "aberto", casco = 9, dePe = 0, total = 2 }) == "todos"
	and R.fim({ portao = "aberto", casco = 9, dePe = 1, total = 2 }) == nil, "condições de fim")
FIM()
