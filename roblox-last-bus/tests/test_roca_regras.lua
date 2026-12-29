-- LASTBUS-ROCA: contas puras do trecho rural (boiada, tornado menor, radiador, textos). Os dois lados fazem a mesma conta.
dofile("tests/comum.lua")
local C = require(SHARED.Config)
local B, W = require(SHARED.BoiadaRegra), require(SHARED.TornadinhoRegra)

-- boiada parada: ninguém pisa no asfalto antes da hora, todos cabem entre o asfalto e a cerca
local menor, maior, cedo = 1e9, 0, 0
for n = 1, 40 do
	for _, l in ipairs({ -1, 1 }) do
		local h = { n = n, l = l, te = 0, tb = 0 }
		for i = 1, B.quantos(n) do
			local o, d, anda = B.boi(h, i, 5000)
			menor, maior = math.min(menor, o * l), math.max(maior, o * l)
			if anda ~= 0 or math.abs(d) > 26 then cedo = cedo + 1 end
		end
	end
end
check(menor > 30 and maior < 38.5 and cedo == 0, string.format("esperam no acostamento, juntos (lateral %.1f a %.1f)", menor, maior))

-- atravessam sozinhos num tempo que dá para esperar, e acabam do outro lado
local pior, melhor, errado = 0, 1e9, 0
for n = 1, 40 do
	local h = { n = n, l = n % 2 == 0 and 1 or -1, te = 100, tb = 0 }
	local livre = 100
	while B.naPista(h, livre + 1, 22) or livre < 102 do livre = livre + 0.25 end
	pior, melhor = math.max(pior, livre - 100), math.min(melhor, livre - 100)
	for i = 1, B.quantos(n) do
		local o = B.boi(h, i, 200)
		if o * h.l > -30 then errado = errado + 1 end
	end
end
check(pior < 17 and melhor > 7 and errado == 0, string.format("a pista fica livre em %.1f a %.1f s sem buzina", melhor, pior))

-- com a buzina a pista abre depressa, seja qual for o momento; quem estava no acostamento espera
local lento, entrou = 0, 0
for n = 1, 40 do
	for tb = 101, 110, 1.5 do
		local h = { n = n, l = 1, te = 100, tb = tb }
		local t = tb
		while B.naPista(h, t, 20) and t < tb + 30 do t = t + 0.1 end
		lento = math.max(lento, t - tb)
		for i = 1, B.quantos(n) do
			if math.abs((B.boi(h, i, tb))) > 28.2 and math.abs((B.boi(h, i, tb + 6))) < 28 then entrou = entrou + 1 end
		end
	end
end
check(lento < 3.2 and entrou == 0, string.format("buzinou: livre em até %.1f s e ninguém mais entra (%d)", lento, entrou))

-- contínuo: nenhum boi pula de lugar, com susto e batida no meio
local pulo = 0
for n = 1, 12 do
	local h = { n = n, l = -1, te = 10, tb = 16.3, fora = { [2] = 17.1, [3] = 13 } }
	for i = 1, B.quantos(n) do
		local antes = B.boi(h, i, 0)
		for t = 0, 60, 0.05 do
			local o = B.boi(h, i, t)
			pulo = math.max(pulo, math.abs(o - antes))
			antes = o
		end
	end
end
check(pulo < 1.3, string.format("ninguém pula de lugar (%.2f por quadro)", pulo))

-- o estado viaja num texto e volta igual
local h = { n = 7, l = -1, te = 1234.56, tb = 0, fora = { [2] = 1240.25 } }
local v = B.le(B.escreve(h))
check(v.n == 7 and v.l == -1 and near(v.te, 1234.56, 0.01) and v.tb == 0 and near(v.fora[2], 1240.25, 0.01) and v.fora[1] == nil, "estado vai e volta: " .. B.escreve(h))
check(B.le(nil) == nil and B.le("") == nil and B.le("abc;1") == nil, "texto estranho não vira boiada")

-- tornado menor: começa e acaba fora da estrada, cruza no meio do caminho, e só pega perto
local w = { te = 50, s = 100, l = 1 }
local o0, _, f0 = W.onde(w, 49)
local o1, _, f1 = W.onde(w, 50 + W.DURA + 1)
local om, dm, fm = W.onde(w, 50 + W.DURA / 2)
check(o0 == C.TORNADINHO.ALCANCE and f0 == 0 and o1 == -C.TORNADINHO.ALCANCE and f1 == 0, "antes e depois não existe")
check(near(om, 0, 0.01) and fm == 1 and math.abs(dm) <= C.TORNADINHO.ZIGUE, "cruza a estrada no meio, com força total")
check(W.pega(0, 1) == 1 and W.pega(C.TORNADINHO.RAIO + 7, 1) == 0 and W.pega(16, 1) > 0.3 and W.pega(16, 1) < 1, "pega só de perto, aos poucos")
-- a pleno acelerador o encontro acontece; tirando o pé, dá tempo de esperar
local TC = C.TORNADINHO
local em, vmax = C.PERIGO.AVISO, C.ONIBUS.VMAX
local s0 = TC.NA_FRENTE + vmax * em -- distância do ônibus até o cruzamento na hora do aviso
local cruza = em + W.DURA / 2
check(math.abs(vmax * cruza - s0) < 60, string.format("sem frear, chega junto com ele (%.0f studs de diferença)", vmax * cruza - s0))
local para = vmax * 1.5 + vmax * vmax / (2 * C.ONIBUS.FREIO) -- um segundo e meio para reagir, depois freia
check(para < s0 - TC.RAIO - 60, string.format("reagindo em 1,5 s ainda sobra espaço (%.0f de %.0f studs)", para, s0))

-- toda fala do rádio tem a voz gravada (tools/audio/proprio.py), não só a legenda
local Sons, Falas = require(SHARED.Sons), require(SHARED.Textos).RADIO
local mudas = {}
for k in pairs(Falas) do
	local t = Sons.radio_voz.trechos and Sons.radio_voz.trechos[k]
	if not (t and t[2] - t[1] > 1) then table.insert(mudas, k) end
end
check(#mudas == 0, "falas do rádio sem voz: " .. table.concat(mudas, ", "))
FIM()
