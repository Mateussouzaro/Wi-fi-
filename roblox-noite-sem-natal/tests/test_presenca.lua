-- NOITE-SOMBRA-V3: a presença do Sombra (Shared/Presenca + AnimSombra): espasmos com intervalo limitado, estátua, cabeça
-- que inclina sem passar do máximo, rastejar (entra/sai nas condições certas, velocidade intocada), sussurro, "ele está
-- olhando" (poste atrás), lanterna, luzes no corpo e nenhum asset de sangue/gore.
dofile("tests/comum.lua")
local P = require(SHARED.Presenca)
local A = require(SHARED.AnimSombra)
local Config = require(SHARED.Config)
local PC = Config.PRESENCA
local V3 = Vector3.new

-- espasmos: o intervalo fica SEMPRE dentro dos limites (normal e caça) e a caça é mais nervosa
local rng = RNG(3)
local okN, okC, somaN, somaC = true, true, 0, 0
for _ = 1, 500 do
	local a = P.proximoTique(rng, PC, false)
	local b = P.proximoTique(rng, PC, true)
	okN = okN and a >= PC.TIQUE.MIN and a <= PC.TIQUE.MAX
	okC = okC and b >= PC.TIQUE.MIN_CACA and b <= PC.TIQUE.MAX_CACA
	somaN, somaC = somaN + a, somaC + b
end
check(okN, "intervalo dos espasmos dentro de [MIN, MAX]")
check(okC, "intervalo na perseguição dentro de [MIN_CACA, MAX_CACA]")
check(somaC < somaN, "na perseguição os espasmos são mais frequentes")
check(P.proximoTique(function() return 0 end, PC, false) == PC.TIQUE.MIN, "rng 0 -> MIN")
check(P.proximoTique(function() return 0.999999 end, PC, false) <= PC.TIQUE.MAX, "rng ~1 -> <= MAX")
local okT = true
for i = 1, 200 do
	local tq = P.novoTique(rng, PC, i)
	local amp = math.max(PC.TIQUE.CABECA, PC.TIQUE.DEDOS, PC.TIQUE.OMBRO)
	okT = okT and math.abs(tq.ang) <= amp + 1e-9 and tq.dur >= PC.TIQUE.DUR[1] and tq.dur <= PC.TIQUE.DUR[2]
		and (tq.alvo == "cabeca" or tq.alvo == "dedos" or tq.alvo == "ombro") and tq.eixo >= 1 and tq.eixo <= 3
end
check(okT, "espasmo: ângulo, duração e alvo limitados")
local tq = { inicio = 10, dur = 0.2 }
check(P.tiqueK(tq, 9.99) == 0 and P.tiqueK(tq, 10) == 1 and P.tiqueK(tq, 10.19) == 1 and P.tiqueK(tq, 10.21) == 0, "espasmo é um degrau (stop-motion)")
check(P.tiqueK(nil, 5) == 0, "sem espasmo -> 0")

-- estátua
local e = P.novaEstatua(function() return 0 end, PC, 100)
check(not e.nada and e.inicio == 100 + PC.ESTATUA.INTERVALO[1] and e.fim - e.inicio == PC.ESTATUA.DUR[1], "estátua agendada com rng 0")
check(P.imovel(e, e.inicio) and not P.imovel(e, e.fim) and not P.imovel(e, e.inicio - 0.01), "imóvel só dentro da janela")
check(not P.imovel(P.novaEstatua(function() return 0.99 end, PC, 0), 1e6), "sem sorte: não fica estátua")

-- cabeça que inclina: 0 sem observar, sobe e nunca passa do máximo (~90°)
check(P.inclinacao(0, PC) == 0, "não observando: sem inclinar")
check(P.inclinacao(PC.INCLINAR.TEMPO / 2, PC) > 0 and P.inclinacao(PC.INCLINAR.TEMPO / 2, PC) < PC.INCLINAR.MAX, "inclinando devagar")
check(near(P.inclinacao(999, PC), PC.INCLINAR.MAX), "inclina até MAX e para")
check(PC.INCLINAR.MAX <= math.rad(90), "nunca passa de 90°")
check(P.observando(V3(0, 9, 0), V3(0, 0, -1), V3(0, 5, -20), PC), "observa quem está à frente e perto")
check(not P.observando(V3(0, 9, 0), V3(0, 0, -1), V3(0, 5, 20), PC), "não observa pelas costas")
check(not P.observando(V3(0, 9, 0), V3(0, 0, -1), V3(0, 5, -200), PC), "não observa longe")
-- tamborilar: um dedo por vez, amplitude limitada
local okD = true
for k = 0, 100 do
	local t = k * 0.037
	local n = 0
	for i = 1, 4 do
		local a = P.tamborilar(t, i, PC)
		if a ~= 0 then n = n + 1 end
		okD = okD and math.abs(a) <= PC.TAMBORILAR.AMP + 1e-9
	end
	okD = okD and n <= 1
end
check(okD, "garras tamborilam um dedo por vez, amplitude limitada")

-- rastejar: entra só na perseguição, depois do aviso, longe; sai perto/porta/pegada/aparição/fim/tempo
local sim = function() return 0 end -- sempre "sim" na chance
local nao = function() return 0.999 end
local r = P.novoRastejo()
local _, ev = P.rastejar(r, { estado = "PATROL", dist = 60 }, PC, 0, sim)
check(not r.ativo and ev == nil, "fora da perseguição: nunca rasteja")
_, ev = P.rastejar(r, { estado = "CHASE", dist = 60, telegrafo = true }, PC, 1, sim)
check(not r.ativo and not r.decidido, "durante o aviso da arrancada: ainda não decide")
_, ev = P.rastejar(r, { estado = "CHASE", dist = 60 }, PC, 2, sim)
check(r.ativo and ev == "entrar" and r.episodios == 1, "começo da perseguição longe: cai de quatro (evento entrar)")
_, ev = P.rastejar(r, { estado = "CHASE", dist = 40 }, PC, 3, sim)
check(r.ativo and ev == nil, "continua de quatro longe")
_, ev = P.rastejar(r, { estado = "CHASE", dist = PC.RASTEJAR.LEVANTAR - 0.5 }, PC, 4, sim)
check(not r.ativo and ev == "sair", "perto: levanta (evento sair)")
_, ev = P.rastejar(r, { estado = "CHASE", dist = 60 }, PC, 5, sim)
check(not r.ativo and ev == nil, "uma decisão por perseguição: não volta a rastejar na mesma")
P.rastejar(r, { estado = "SEARCH" }, PC, 6, sim)
check(not r.decidido, "nova perseguição decide de novo")
P.rastejar(r, { estado = "CHASE", dist = 60 }, PC, 7, sim)
_, ev = P.rastejar(r, { estado = "CHASE", dist = 60 }, PC, 7 + PC.RASTEJAR.MAX, sim)
check(not r.ativo and ev == "sair", "levanta depois de MAX s")
local function entraE(extra)
	local x = P.novoRastejo()
	local en = { estado = "CHASE", dist = 60 }
	for k, v in pairs(extra) do en[k] = v end
	P.rastejar(x, en, PC, 0, sim)
	return x.ativo
end
check(not entraE({ dist = PC.RASTEJAR.MIN_DIST - 1 }), "já perto no começo: não cai de quatro")
check(not entraE({ agachar = 0.5 }), "numa porta: não cai de quatro")
check(not entraE({ pegando = true }), "pegando alguém: não")
check(not entraE({ aparicao = true }), "numa aparição: não")
local x = P.novoRastejo()
P.rastejar(x, { estado = "CHASE", dist = 60 }, PC, 0, nao)
check(not x.ativo and x.decidido, "chance falhou: anda em pé a perseguição toda")
for _, k in ipairs({ "agachar", "pegando", "aparicao" }) do
	local y = P.novoRastejo()
	P.rastejar(y, { estado = "CHASE", dist = 60 }, PC, 0, sim)
	local en = { estado = "CHASE", dist = 60 }
	en[k] = (k == "agachar") and 0.4 or true
	local _, ev2 = P.rastejar(y, en, PC, 1, sim)
	check(not y.ativo and ev2 == "sair", "levanta: " .. k)
end
check(PC.RASTEJAR.CHANCE > 0 and PC.RASTEJAR.CHANCE < 1, "rastejar é às vezes, não sempre")
-- justiça: a presença não muda velocidade nem detecção (nenhuma chave de velocidade/visão em Config.PRESENCA)
for k in pairs(PC) do check(k ~= "VEL" and k ~= "VISAO" and k ~= "PEGAR", "Config.PRESENCA não mexe em " .. k) end
-- pose de quatro: abaixa o corpo (bob) e mexe pernas e braços; parado não anda
local pose, raiz = A.pose("rastejar", 0.7, 0, 1)
check(raiz.bob < -2, "de quatro: corpo baixo")
local temBraco, temPerna = false, false
for _, q in ipairs(pose) do
	if q[1] == "RightUpperArm" then temBraco = true end
	if q[1] == "LeftUpperLeg" then temPerna = true end
end
check(temBraco and temPerna, "de quatro: braços viram patas e pernas dobram")
check(A.modo("CHASE", 16, "", true) == "rastejar", "atributo Rastejar -> modo rastejar")
check(A.modo("CHASE", 16, "agarrar", true) == "agarrar", "a pegada vence o rastejar")
check(A.modo("CHASE", 16, "", false) == "correr", "sem Rastejar corre em pé")
check(A.MEDO.observar and A.QUIETO.observar, "modo observar existe e é quieto")
local p2 = {}
A.presenca(p2, { alvo = "cabeca", eixo = 2, ang = 0.3, lado = "Right" }, 1, 0.5, { 0, 0, 0, -0.2 })
local n2 = 0
for _ in ipairs(p2) do n2 = n2 + 1 end
check(n2 >= 4, "camada de presença: torto + espasmo + tamborilar")

-- regressão (conferido no rig com tools/modelagem/sombra_pose.py): X positivo no braço = para a FRENTE; o "pegou" erguia o
-- braço para TRÁS (-1,9) e a mão ficava atrás da cabeça
local soma = 0
for _, q in ipairs((A.pose("agarrar", 0, 0, 1))) do if q[1] == "RightUpperArm" and q[2].X == 1 then soma = soma + q[3] end end
check(soma > 1.2, "agarrar: o braço direito vai para a frente (" .. soma .. ")")
local soma2 = 0
for _, q in ipairs((A.pose("pegar", 0, 0, 1))) do if q[1] == "RightUpperArm" and q[2].X == 1 then soma2 = soma2 + q[3] end end
check(soma2 > 1.0, "pegar: braços estendidos para a frente")

-- sussurro: só perto e sem ser visto
check(P.sussurro(5, false, PC) > 0, "perto e sem ser visto: sussurra")
check(P.sussurro(5, true, PC) == 0, "visto: silêncio")
check(P.sussurro(PC.SUSSURRO.RAIO + 1, false, PC) == 0, "longe: silêncio")
check(P.sussurro(2, false, PC) > P.sussurro(15, false, PC), "mais alto mais perto")
check(P.sussurro(0, false, PC) <= PC.SUSSURRO.VOL, "nunca passa do volume máximo")
local som = Instance.new("Sound")
P.atualizarSussurro(som, 5, false, PC)
check(som.Volume > 0, "atualizar: volume sobe perto")
P.atualizarSussurro(som, 5, true, PC)
check(som.Volume == 0, "atualizar: visto -> volume 0")
check(P.naVista(V3(0, 0, 0), V3(0, 0, -1), V3(0, 0, -10), 0.6) and not P.naVista(V3(0, 0, 0), V3(0, 0, -1), V3(0, 0, 10), 0.6), "cone da câmera")

-- lanterna
check(P.naLanterna(V3(0, 5, 0), V3(0, 0, -1), V3(0, 6, -30), 50, 70), "no cone da lanterna")
check(not P.naLanterna(V3(0, 5, 0), V3(0, 0, -1), V3(20, 6, -10), 50, 70), "fora do ângulo")
check(not P.naLanterna(V3(0, 5, 0), V3(0, 0, -1), V3(0, 6, -90), 50, 70), "fora do alcance")
local okP, caiu = true, false
for k = 0, 400 do
	local f = P.piscar(k * 0.013, PC)
	okP = okP and f >= PC.LUZ.LANTERNA.PISCAR and f <= 1
	if f < 1 then caiu = true end
end
check(okP and caiu, "lanterna pisca entre PISCAR e 1")

-- "ele está olhando"
local st = { n = 0 }
local j = { correuAte = 100, correuDur = 3, dist = 80 }
check(P.podeObservar(j, st, 101, PC, sim), "depois de correr, longe dele: pode")
check(not P.podeObservar(j, st, 100 + PC.OLHAR.JANELA + 1, PC, sim), "muito depois de parar de correr: não")
check(not P.podeObservar({ correuAte = 100, correuDur = 0.5, dist = 80 }, st, 101, PC, sim), "correu pouco: não")
check(not P.podeObservar({ correuAte = 100, correuDur = 3, dist = 10 }, st, 101, PC, sim), "ele já está perto: não")
check(not P.podeObservar({ correuAte = 100, correuDur = 3, dist = 80, escondido = "x" }, st, 101, PC, sim), "escondido: nunca")
check(not P.podeObservar({ correuAte = 100, correuDur = 3, dist = 80, reduzir = true }, st, 101, PC, sim), "Reduzir sustos: nunca")
check(not P.podeObservar(j, { n = 0, ultimo = 90 }, 101, PC, sim), "recarga")
check(not P.podeObservar(j, { n = PC.OLHAR.MAX }, 101, PC, sim), "teto por partida")
check(not P.podeObservar(j, st, 101, PC, nao), "é raro (chance)")
local postes = { { pos = V3(0, 0, 60) }, { pos = V3(0, 0, -60) }, { pos = V3(0, 0, 200) }, { pos = V3(0, 0, 45) } }
local ps = P.posteAtras(postes, V3(0, 0, 0), V3(0, 0, -1), PC)
check(ps == postes[1], "poste atrás de quem olha para a frente (o mais longe na faixa)")
check(P.posteAtras(postes, V3(0, 0, 0), V3(0, 0, 1), PC) == postes[2], "virou: o outro poste")
check(P.posteAtras({ { pos = V3(0, 0, 500) } }, V3(0, 0, 0), V3(0, 0, -1), PC) == nil, "nenhum na faixa -> nil")

-- luzes: olhos Neon + PointLight pequena; máscara apagada (lanterna acende); contorno frio; nada que ilumine o corpo
local L = P.luzes(PC)
check(L.olhos.Name == "LuzOlhos" and L.olhos.Range <= 8 and L.olhos.Brightness > 0 and L.olhos.Shadows == false, "olhos: luz pequena")
check(L.olhos.Color.R > 0.9 and L.olhos.Color.G < 0.2, "olhos vermelhos")
check(L.mascara.Brightness == 0 and L.mascara.Range <= 4, "rachaduras apagadas por padrão, alcance curto")
check(L.contorno.FillTransparency == 1 and L.contorno.OutlineTransparency >= 0.8, "contorno: só um aro fraco, sem preencher o corpo")
check(L.contorno.OutlineColor.B > L.contorno.OutlineColor.R, "contorno frio (lua)")
check(PC.LUZ.OLHOS.CACA <= 4, "olhos na caça não viram holofote")
-- sons no corpo: ids existem e o sussurro começa mudo
local Ids = require(SHARED.Ids)
local sons = P.sons(PC, Ids.sons)
for _, k in ipairs({ "Respirar", "Correntes", "Sussurro", "Estalo", "Dedos" }) do check(sons[k] and (sons[k].id or 0) ~= 0, "som " .. k .. " tem id") end
check(sons.Sussurro.vol == 0 and sons.Sussurro.loop, "sussurro em loop, começa mudo")
check((Ids.sons.aviso_rastejar or 0) ~= 0, "aviso do rastejar tem id")
local parte = Instance.new("Part")
local feitos = P.montarSons(parte, PC, Ids.sons)
check(feitos.Respirar and feitos.Respirar.Parent == parte and feitos.Respirar.Looped, "montarSons cria os sons 3D no corpo")

-- nada de sangue/gore: nenhum asset com nome de sangue/vísceras e a "carne" da boca quebrada é escuridão
local proib = { "sangue", "blood", "gore", "visc", "tripa", "carne", "flesh", "guts" }
local function limpo(t, onde)
	for k in pairs(t or {}) do
		local s = string.lower(tostring(k))
		for _, w in ipairs(proib) do check(not s:find(w, 1, true), onde .. ": " .. s .. " sem '" .. w .. "'") end
	end
end
limpo(Ids.sons, "sons")
limpo(Ids.modelos, "modelos")
limpo(Ids.imagens, "imagens")
FIM()
