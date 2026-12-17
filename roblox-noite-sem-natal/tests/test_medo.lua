-- NOITE-MEDO: diretor de tensão (fases, recargas, limite de sustos, escondido, "Reduzir sustos", escalada), espreita
-- (para quando olhado, ponto fora da luz e atrás), sino falso do lado errado, memória do esconderijo, arrancada com aviso.
dofile("tests/comum.lua")
local D = require(SHARED.Diretor)
local E = require(SHARED.Espreita)
local IA = require(SHARED.SombraIA)
local Mapa = require(SHARED.Mapa)
local Config = require(SHARED.Config)
local CD, ES, S = Config.DIRETOR, Config.ESPREITA, Config.SOMBRA
local V3 = Vector3.new

-- tabela de transições
for _, f in ipairs(D.FASES) do
	check(D.TRANSICOES[f] and next(D.TRANSICOES[f]) ~= nil, "fase " .. f .. " tem saída")
	for d in pairs(D.TRANSICOES[f]) do check(table.find(D.FASES, d) ~= nil, f .. " -> " .. d .. " conhecido") end
end
check(not pcall(D.mudar, D.novo(CD, 0, RNG(1)), "ALIVIO", 0), "CALMA -> ALIVIO é inválido")
check(not pcall(D.mudar, D.novo(CD, 0, RNG(1)), "SILENCIO", 0), "CALMA -> SILENCIO é inválido (silêncio só depois da tensão)")

-- tensão-alvo
local longe = { jogadores = { { id = 1, dist = 200 } }, progresso = 0 }
local perto = { jogadores = { { id = 1, dist = 10, visto = true, sozinho = true } }, perseguicao = true, progresso = 1 }
check(D.alvo(longe, CD, 0) < 5, "longe e no começo: tensão baixa (" .. D.alvo(longe, CD, 0) .. ")")
check(D.alvo(perto, CD, 0) == 100, "perto, visto, perseguido, sozinho: satura em 100")
check(D.alvo({ jogadores = { { id = 1, dist = 50 } } }, CD, 0) > D.alvo({ jogadores = { { id = 1, dist = 80 } } }, CD, 0), "mais perto = mais tensão")
check(D.alvo({ jogadores = { { id = 1, dist = 200 } }, progresso = 1 }, CD, 0) > D.alvo(longe, CD, 0), "o progresso aumenta a tensão")
check(D.alvo(longe, CD, 200) > D.alvo(longe, CD, 0), "tempo sem susto aumenta a tensão")
-- escalada
local r0, r1 = D.ritmo(CD, 0, false), D.ritmo(CD, 1, false)
check(r1.calma[2] < r0.calma[2] and r1.evento[2] < r0.evento[2] and r1.limiar < r0.limiar and r1.tensaoMax < r0.tensaoMax, "escala com o progresso (calma, eventos, limiar)")
local ra = D.ritmo(CD, 0, true)
check(ra.evento[1] < r0.evento[1] and ra.limiar < r0.limiar, "Intensidade Alta: mais rápido e limiar menor")

-- simulação longa: ciclo completo, recargas e limites
local function simular(semente, opts)
	opts = opts or {}
	local rng = RNG(semente)
	local st = D.novo(CD, 0, rng)
	local t, cmds = 0, {}
	local fases = { CALMA = true }
	local ultimoEv = -math.huge
	local minGap, porTipo, violaTipo = math.huge, {}, false
	local sustos, sustosRuins = 0, 0
	for _ = 1, (opts.ticks or 12000) do
		t = t + 0.1
		local j = { id = 1, dist = opts.dist or 50, sozinho = true, escondido = opts.escondido, reduzir = opts.reduzir,
			oportunidade = opts.oport and "atras" or nil }
		local ent = { jogadores = { j }, progresso = math.min(1, t / 900), sombraLivre = true, alta = opts.alta,
			perseguicao = opts.perseguir and (t % 200) < 10 }
		for _, c in ipairs(D.passo(st, ent, CD, t, rng)) do
			table.insert(cmds, c)
			if c.tipo == "assombrar" then
				minGap = math.min(minGap, t - ultimoEv)
				ultimoEv = t
				if porTipo[c.evento] and t - porTipo[c.evento] < (CD.RECARGA[c.evento] or 0) - 1e-6 then violaTipo = true end
				porTipo[c.evento] = t
			elseif c.tipo == "susto" then
				sustos = sustos + 1
				if j.escondido or j.reduzir then sustosRuins = sustosRuins + 1 end
			end
		end
		fases[st.fase] = true
	end
	return { st = st, cmds = cmds, fases = fases, minGap = minGap, violaTipo = violaTipo, sustos = sustos, ruins = sustosRuins }
end
local a = simular(11, { oport = true })
check(a.fases.TENSAO and a.fases.SILENCIO and a.fases.PICO and a.fases.ALIVIO, "ciclo completo CALMA/TENSAO/SILENCIO/PICO/ALIVIO")
check(a.minGap >= CD.RECARGA_GLOBAL - 1e-6, "recarga global entre assombrações (" .. a.minGap .. " s)")
check(not a.violaTipo, "recarga por tipo de evento respeitada")
check(a.sustos >= 1 and a.sustos <= CD.SUSTOS.normal, "sustos por partida: " .. a.sustos .. " <= " .. CD.SUSTOS.normal)
local nAss = 0
for _, c in ipairs(a.cmds) do if c.tipo == "assombrar" then nAss = nAss + 1 end end
check(nAss >= 20, "assombrações acontecem (" .. nAss .. " em 20 min)")
local tem = {}
for _, c in ipairs(a.cmds) do tem[c.tipo] = true end
check(tem.silencio and tem.pico and tem.alivio and tem.espreitar, "comandos de silêncio, pico, alívio e espreita")
local b = simular(12, { oport = true, alta = true })
check(b.sustos <= CD.SUSTOS.alta and b.sustos >= 1, "Alta: até " .. CD.SUSTOS.alta .. " sustos (" .. b.sustos .. ")")
local c = simular(13, { oport = true, escondido = true })
check(c.sustos == 0, "nenhum susto em quem está escondido")
local d = simular(14, { oport = true, reduzir = true })
check(d.sustos == 0, "\"Reduzir sustos\" respeitado: nenhum susto")
-- sem susto antes de SUSTO_INICIO e com intervalo mínimo
local st = D.novo(CD, 0, RNG(2))
check(not D.podeSusto(st, CD, CD.SUSTO_INICIO - 1, { id = 1 }), "sem susto no começo da partida")
check(D.podeSusto(st, CD, CD.SUSTO_INICIO + 1, { id = 1 }), "susto possível depois do começo")
st.ultimoSusto, st.sustos = 100, 0
check(select(2, D.podeSusto(st, CD, 100 + CD.SUSTO_INTERVALO - 1, { id = 1 })) == "recarga", "intervalo mínimo entre sustos")
-- perseguição leva ao pico de qualquer fase e o pico dura enquanto ela durar
local st2 = D.novo(CD, 0, RNG(3))
local cm = D.passo(st2, { jogadores = { { id = 1, dist = 15 } }, perseguicao = true }, CD, 1, RNG(3))
check(st2.fase == "PICO" and cm[1].tipo == "pico", "perseguição -> PICO")
D.passo(st2, { jogadores = { { id = 1, dist = 15 } }, perseguicao = true }, CD, 1 + CD.PICO + 5, RNG(3))
check(st2.fase == "PICO", "PICO dura enquanto houver perseguição")
D.passo(st2, { jogadores = { { id = 1, dist = 15 } } }, CD, 1 + CD.PICO + 6, RNG(3))
check(st2.fase == "ALIVIO", "fim da perseguição -> ALIVIO")
-- contexto: evento impossível nunca sai
local st3 = D.novo(CD, 0, RNG(4))
local sempre = 0
for i = 1, 200 do
	local n = D.escolherEvento(st3, CD, i, { id = 1 }, function(nome) return nome == "sussurro" end, RNG(i))
	if n == "sussurro" then sempre = sempre + 1 end
end
check(sempre == 200, "escolherEvento respeita o contexto (só o possível)")
-- pico sem oportunidade de susto: perseguição (com arrancada limitada) ou assombração forte
local arr = 0
for sem = 20, 60 do
	local s4 = D.novo(CD, 0, RNG(sem))
	s4.fase, s4.desde, s4.dur = "SILENCIO", 0, 1
	for _, cmd in ipairs(D.passo(s4, { jogadores = { { id = 1, dist = 30 } }, sombraLivre = true }, CD, 2, RNG(sem))) do
		if cmd.tipo == "perseguir" and cmd.arranque then arr = arr + 1 end
	end
end
check(arr > 0, "arrancada acontece às vezes no pico (" .. arr .. "/41)")

-- Espreita: olhar (produto escalar)
check(E.olhando(V3(0, 5, 0), V3(0, 0, -1), V3(0, 5, -30), ES.OLHAR_COS), "olhando para frente vê o Sombra")
check(not E.olhando(V3(0, 5, 0), V3(1, 0, 0), V3(0, 5, -30), ES.OLHAR_COS), "olhando de lado não conta")
check(not E.olhando(V3(0, 5, 0), V3(0, 0, 1), V3(0, 5, -30), ES.OLHAR_COS), "de costas não conta")
local ok, quem = E.alguemOlhando({ { olho = V3(0, 5, 0), olhar = V3(0, 0, 1) }, { olho = V3(3, 5, 0), olhar = V3(0, 0, -1) } }, V3(0, 5, -30), ES.OLHAR_COS)
check(ok and quem.olho.X == 3, "alguemOlhando acha quem olha")
check(not E.alguemOlhando({ { olho = V3(0, 5, 0), olhar = V3(0, 0, -1) } }, V3(0, 5, -30), ES.OLHAR_COS, function() return false end), "parede: não conta como olhado")
-- ponto de espreita: atrás, fora da luz, na faixa
local jog = { pos = V3(0, 0, 0), olhar = V3(0, 0, -1) }
local cands = { V3(0, 0, -30), V3(0, 0, 30), V3(0, 0, 80), V3(5, 0, 2) }
local pt = E.ponto(jog, cands, ES, {})
check(pt and pt.Z == 30, "espreita escolhe o ponto atrás do jogador")
local pt2 = E.ponto(jog, cands, ES, { V3(0, 0, 32) })
check(pt2 and pt2.Z == -30, "evita o ponto iluminado")
check(E.ponto(jog, { V3(0, 0, 5), V3(0, 0, 90) }, ES, {}) == nil, "fora da faixa: nenhum ponto")
-- sino falso do lado errado
local errado = true
for i = 1, 50 do
	local p = E.decoy(V3(0, 0, 0), V3(40, 0, 0), ES.DECOY, RNG(i))
	local dist = V3(p.X, 0, p.Z).Magnitude
	if p.X >= 0 or dist < ES.DECOY.MIN - 1e-6 or dist > ES.DECOY.MAX + 1e-6 then errado = false end
end
check(errado, "sino falso sempre do lado oposto ao Sombra e na distância")
local at = E.atras(V3(10, 0, 10), V3(0, 0, -1), ES.SUSTO_ATRAS)
check(near(at.Z, 10 + ES.SUSTO_ATRAS) and near(at.X, 10), "susto: ponto atrás do jogador")

-- IA: STALK
local rng = RNG(5)
local m = IA.nova(S, 0, rng)
local t = 0
local function tq(e) t = t + 0.1 return IA.passo(m, e or {}, S, t, rng) end
local ep = { id = 4, ponto = V3(0, 0, 30), alvoPos = V3(0, 0, 0), dist = 30, dur = 20 }
local cc = tq({ espreitar = ep })
check(m.estado == "STALK" and m.alvo == 4, "diretor pede espreita -> STALK")
cc = tq({ espreitar = ep })
check(cc.vel == S.VEL.STALK and cc.destino == ep.ponto and cc.mascara == "costurada", "STALK anda até o ponto escuro com a máscara costurada")
ep.olhando = true
cc = tq({ espreitar = ep, vistos = { { id = 4, pos = V3(0, 0, 0), dist = 30, taxa = 5 } } })
check(cc.vel == 0 and cc.congelar and cc.destino == nil and m.estado == "STALK", "olhado: PARA (não persegue só por ser visto)")
ep.olhando = false
cc = tq({ espreitar = ep })
check(cc.vel > 0, "não olhado: volta a se mover")
ep.dist = ES.PERTO - 1
cc = tq({ espreitar = ep })
check(m.estado == "CHASE", "jogador perto demais -> CHASE")
-- fim da espreita
local m2 = IA.nova(S, 0, rng)
local t2 = 0
local function tq2(e) t2 = t2 + 0.1 return IA.passo(m2, e or {}, S, t2, rng) end
tq2({ espreitar = { id = 1, ponto = V3(0, 0, 30), dist = 30, dur = 1 } })
for _ = 1, 15 do tq2({ espreitar = { id = 1, ponto = V3(0, 0, 30), dist = 30, dur = 1 } }) end
check(m2.estado == "RETURN", "espreita acaba -> RETURN")
-- arrancada com aviso
local m3 = IA.nova(S, 0, rng)
local t3 = 0
local function tq3(e) t3 = t3 + 0.1 return IA.passo(m3, e or {}, S, t3, rng) end
local c3 = tq3({ espreitar = { id = 2, ponto = V3(0, 0, 30), alvoPos = V3(0, 0, 0), dist = 30, perseguir = true, arranque = true } })
check(m3.estado == "CHASE" and c3.telegrafo and c3.vel == 0 and c3.mascara == "rasgando", "arrancada: primeiro o aviso (parado, máscara rasgando)")
local viuArr, pegouNoAviso = false, false
for _ = 1, 12 do
	local x = tq3({ vistos = { { id = 2, pos = V3(0, 0, 3), dist = 3, taxa = 12 } } })
	if x.telegrafo and x.pegar then pegouNoAviso = true end
	if x.arranque and x.vel == S.VEL.ARRANQUE then viuArr = true end
	if x.pegar then break end
end
check(not pegouNoAviso, "nunca pega durante o aviso (justo)")
local m4 = IA.nova(S, 0, rng)
local t4 = 0
local c4
for _ = 1, 3 do t4 = t4 + 0.1 c4 = IA.passo(m4, { espreitar = { id = 2, ponto = V3(0, 0, 40), alvoPos = V3(0, 0, -40), dist = 40, perseguir = true, arranque = true } }, S, t4, rng) end
for _ = 1, 9 do t4 = t4 + 0.1 c4 = IA.passo(m4, { vistos = { { id = 2, pos = V3(0, 0, -40), dist = 40, taxa = 3 } } }, S, t4, rng) end
check(c4.arranque and c4.vel == S.VEL.ARRANQUE and S.VEL.ARRANQUE > Config.JOGADOR.CORRER, "depois do aviso, arrancada curta mais rápida que correr")
for _ = 1, 20 do t4 = t4 + 0.1 c4 = IA.passo(m4, { vistos = { { id = 2, pos = V3(0, 0, -40), dist = 40, taxa = 3 } } }, S, t4, rng) end
check(not c4.arranque and c4.vel == S.VEL.CHASE, "a arrancada acaba (velocidade normal)")
-- memória do último esconderijo
local spots = function() return { { id = "casa1/A", entrada = V3(5, 0, 0) }, { id = "casa1/B", entrada = V3(-5, 0, 0) }, { id = "casa2/C", entrada = V3(0, 0, 5) } } end
local alto = function() return 0.6 end -- acima de BUSCA.CHANCE (0,4) e abaixo de LEMBRAR
local m5 = IA.nova(S, 0, alto)
IA.lembrar(m5, "casa1/B")
IA.mudar(m5, "PATROL", 0)
IA.passo(m5, { ruido = { pos = V3(0, 0, 0), forca = 0.9 } }, S, 0.1, alto)
IA.passo(m5, { chegou = true }, S, 0.2, alto)
IA.passo(m5, { esconderijos = spots }, S, 0.2 + S.INVESTIGAR_OLHAR + 0.1, alto)
check(m5.estado == "SEARCH" and m5.fila[1] and m5.fila[1].spot == "casa1/B" and m5.fila[1].lembrado, "busca checa primeiro o último esconderijo usado")
local outros = 0
for _, it in ipairs(m5.fila) do if it.spot and it.spot ~= "casa1/B" then outros = outros + 1 end end
check(outros == 0, "os outros esconderijos (chance normal) não entram com o mesmo sorteio")

-- Mapa: janelas, cantos, casa em que se está, bonecos de neve fora das casas e das ruas
local b1 = Mapa.construcoes()[1]
check(#Mapa.janelas(b1) >= 1 and #Mapa.cantos(b1) == 4, "janelas e cantos da casa1")
check(Mapa.casaEm(b1.cf * V3(0, 2, 0)) == b1 or Mapa.casaEm(b1.cf * V3(0, 2, 0)).id == b1.id, "casaEm acha a casa por dentro")
check(Mapa.casaEm(V3(0, 2, 150)) == nil, "na rua não está em casa nenhuma")
for i, bo in ipairs(Mapa.BONECOS) do
	local p = V3(bo[1], 2, bo[2])
	check(Mapa.casaEm(p) == nil and Mapa.distRua(bo[1], bo[2]) > 2, "boneco de neve " .. i .. " fora das casas e da rua")
end
-- primeira pessoa (pedido do dono): modo de câmera por modo do servidor e estado; volta à primeira pessoa depois de cada sobreposição
local Cam = require(SHARED.Camera)
check(Cam.modo("PARTIDA", "vivo").modo == "LockFirstPerson" and Cam.modo("DEV", "escondido").modo == "LockFirstPerson", "partida: primeira pessoa travada")
check(Cam.modo("PARTIDA", "saguao").modo == "LockFirstPerson", "saguão da partida: primeira pessoa")
check(Cam.modo("LOBBY").modo == "Classic" and Cam.modo("LOBBY").max > 5, "lobby: câmera livre (vê os outros nos ônibus)")
check(Cam.modo("PARTIDA", "caido").modo == "Classic" and Cam.modo("PARTIDA", "apagado").modo == "Classic", "caído/apagado: câmera livre para olhar/assistir")
check(Cam.modo("PARTIDA", "vivo").max <= 0.5, "zoom máximo 0,5 na primeira pessoa")
local f = {}
check(Cam.aplicar(f, "PARTIDA", "vivo") and f.CameraMode == "LockFirstPerson", "aplicar no jogador falso")
Cam.aplicar(f, "PARTIDA", "caido")
check(f.CameraMode == "Classic", "caiu: livre")
Cam.aplicar(f, "PARTIDA", "vivo")
check(f.CameraMode == "LockFirstPerson", "levantou: primeira pessoa de volta")
local base = { tela = "jogo", estado = "vivo", modo = "PARTIDA" }
local function com(k, v) local c = table.clone(base) c[k] = v return c end
check(Cam.decidir(base) == "primeira", "jogando: primeira")
for _, caso in ipairs({ { "pegou", true, "pegou" }, { "cena", true, "cena" }, { "escondido", "casa1/HidingSpot_Bed", "esconderijo" }, { "tela", "menu", "menu" },
	{ "tela", "creditos", "menu" }, { "estado", "caido", "caido" }, { "estado", "apagado", "espectador" } }) do
	local c = com(caso[1], caso[2])
	check(Cam.decidir(c) == caso[3], "sobreposição " .. caso[3])
	check(Cam.decidir(base) == "primeira" and not Cam.ROTEIRO[Cam.decidir(base)], "depois de " .. caso[3] .. ": volta à primeira pessoa (Custom)")
end
check(Cam.decidir(com("tela", "config")) == "menu" and Cam.decidir({ tela = "config", voltarPara = "saguao", estado = "saguao", modo = "PARTIDA" }) == "primeira", "configurações: menu do título / por cima do jogo")
check(Cam.decidir({ tela = "lobby", modo = "LOBBY" }) == "livre", "lobby: livre")
check(Cam.ROTEIRO.pegou and Cam.ROTEIRO.esconderijo and Cam.ROTEIRO.cena and Cam.ROTEIRO.menu and not Cam.ROTEIRO.caido, "câmeras roteirizadas x Custom")
local b0, b1 = Cam.balanco(0.5, 0, false), Cam.balanco(math.pi / 2, 12, false)
local b2 = Cam.balanco(math.pi / 2, 21, true)
check(b0.Magnitude == 0 and b1.Y < 0 and b2.Y < b1.Y, "balanço da cabeça: parado 0, correndo mais forte")
FIM()
