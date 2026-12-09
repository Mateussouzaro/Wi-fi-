-- Regras puras da v2 (brief-v2 §2–4): medidor p(t), distância, faixa, perfeita, teto 399, leitura do medidor,
-- pesos por faixa, sorteio, dono, sniper, venda/fusão/boost/coleção. Dono: G1.0. bash tests/run_all.sh test_arremesso
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local A = require(SHARED.Arremesso)
local F = require(SHARED.Faixas)
local E = require(SHARED.Economia)
local Cat = require(SHARED.CarCatalog)

-- p(t): onda triangular de 1,2 s
check(near(A.p(0), 0) and near(A.p(0.6), 100) and near(A.p(0.3), 50) and near(A.p(0.9), 50) and near(A.p(1.2), 0), "p(t) 0/50/100/50/0")
check(near(A.p(1.5), 50) and near(A.p(0.9, 1.8), 100), "p(t) periódica e com ciclo do tutorial")
check(A.ciclo(0) == 1.8 and A.ciclo(2) == 1.8 and A.ciclo(3) == 1.2 and near(A.ciclo(5, 0.25), 1.5), "ciclo: tutorial 3 arremessos; cachorro-quente +25%")
-- distância e faixa
check(near(A.distancia(0), 10) and near(A.distancia(93.9), 10 + 0.939 ^ 1.3 * 390), "d = 10 + (p/100)^1,3 × 390")
check(A.distancia(100) == 399 and A.distancia(94) == math.min(10 + 0.94 ^ 1.3 * 390 + 15, 399), "perfeita +15, teto 399")
check(A.perfeita(94) and not A.perfeita(93.99) and A.perfeita(90, 10) and not A.perfeita(89.9, 10), "janela perfeita 6% (10% com lanche)")
check(A.faixa(0) == 1 and A.faixa(39.99) == 1 and A.faixa(40) == 2 and A.faixa(399) == 10 and A.faixa(1000) == 10, "faixa = floor(d/40)+1, 1..10")
-- leitura do medidor (brief-v2 §2): início de cada faixa em p
local LEITURA = { [2] = 13.9, [3] = 26.7, [4] = 37.8, [5] = 48.0, [6] = 57.5, [7] = 66.6, [8] = 75.4, [9] = 83.8, [10] = 92.0 }
check(A.pInicioFaixa(1) == 0, "faixa 1 começa em p 0")
for f = 2, 10 do
	local p0 = A.pInicioFaixa(f)
	check(near(p0, LEITURA[f], 0.06), "faixa " .. f .. " começa em p " .. LEITURA[f] .. " (" .. string.format("%.2f", p0) .. ")")
	check(A.resolver(p0 + 0.01).faixa == f and A.resolver(p0 - 0.01).faixa == f - 1, "fronteira da faixa " .. f)
end
for p = 94, 100, 0.5 do check(A.resolver(p).faixa == 10 and A.resolver(p).perfeita, "perfeita p=" .. p .. " cai na 10") end
-- tempo do cliente (±0,3 s)
check(A.tempoAceito(10.3, 10) and A.tempoAceito(9.7, 10) and not A.tempoAceito(10.31, 10) and not A.tempoAceito(0 / 0, 10), "tolerância 0,3 s")

-- faixas: pesos somam 100, sorteio, pontos, dono, sniper
local nomes = { "grama", "praia", "deserto", "floresta", "neve", "lava", "neon", "doces", "cogumelos", "espaco" }
for f = 1, 10 do
	local soma = 0
	for _, w in pairs(F.pesos(f)) do soma = soma + w end
	check(near(soma, 100), "faixa " .. f .. ": pesos somam 100")
	check(F.bioma(f).id == nomes[f], "faixa " .. f .. ": bioma " .. nomes[f])
	check(F.velocidadeDono(f) == 16 + 2 * f, "faixa " .. f .. ": dono 16 + 2·tier")
end
local s10 = 0
for _, w in pairs(F.pesos(10, "dinheiro_dobro")) do s10 = s10 + w end
check(near(s10, 100) and F.pesos(10, "dinheiro_dobro")[8] == 3 and F.pesos(10)[8] == nil, "Limitada só em evento e só na faixa 10")
check(F.pesos(9, "dinheiro_dobro")[8] == nil, "faixa 9 nunca tem Limitada")
check(F.pesos(9, "carros_secretos")[7] == 50, "evento mult ×5 no Secreto")
check(F.sortearRaridade(1, 0) == 1 and F.sortearRaridade(1, 0.8999) == 1 and F.sortearRaridade(1, 0.9) == 2 and F.sortearRaridade(1, 0.99999) == 2, "sorteio faixa 1: 90/10")
check(F.sortearRaridade(10, 0.5) == 7 and F.sortearRaridade(10, 0.98, "dinheiro_dobro") == 8, "sorteio faixa 10")
check(F.totalPontos() == 50 and F.pontos(1) == 6 and F.pontos(4) == 5 and F.pontos(10) == 4, "50 pontos (6/5/4)")
local z0, z1 = F.intervaloZ(3)
check(z0 == 80 and z1 == 120 and F.faixaDoZ(0) == 1 and F.faixaDoZ(399) == 10 and F.faixaDoZ(400) == nil and F.faixaDoZ(-1) == nil, "Z das faixas")
check(F.sniperDaFaixa(1) == nil and F.sniperDaFaixa(2) == 1 and F.sniperDaFaixa(4) == 1 and F.sniperDaFaixa(5) == 2 and F.sniperDaFaixa(10) == 3, "cobertura dos snipers")
check(F.escapa(14, F.velocidadeDono(5)) and not F.escapa(14, F.velocidadeDono(6)) and F.escapa(14 * 1.45, F.velocidadeDono(10)), "perseguição: tier 5 no limite, 6+ precisa bônus")

-- economia v2
local def = {}
for _, c in ipairs(Cat.lista) do if not def[c.raridade] and c.fator == 1 then def[c.raridade] = c end end
if def[1] then check(E.venda(def[1]) == 600, "venda Comum = 600") end
local VENDA = { 600, 1800, 4800, 12000, 36000, 96000, 240000, 600000 }
for r = 1, 8 do check(E.venda({ raridade = r, fator = 1 }) == VENDA[r], "venda raridade " .. r .. " = 120 × renda") end
local TAXA = { [2] = 900, [3] = 2400, [4] = 6000, [5] = 18000, [6] = 48000, [7] = 120000 }
for r = 2, 7 do check(E.taxaFusao(r) == TAXA[r], "taxa da fusão para " .. r) end
check(E.taxaFusao(8) == nil and E.taxaFusao(1) == nil, "Limitada não sai de fusão")
check(E.fusaoResultado(1) == 2 and E.fusaoResultado(6) == 7 and E.fusaoResultado(7) == nil and E.fusaoResultado(8) == nil, "fusão sobe uma raridade até Secreto")
check(E.precoBoost("velocidade", 0) == 500 and E.precoBoost("velocidade", 100) == 6000 and E.precoBoost("ima", 10) == 400
	and E.precoBoost("renda2x", 100) == 15000 and E.precoBoost("nada", 1) == nil, "preço dos bônus max(min, k·R)")
check(near(E.bonusColecao(1), 0.05) and near(E.bonusColecao(8), 0.40) and near(E.bonusColecao(20), 0.40) and E.bonusColecao(0) == 0, "álbum +5% por raridade, teto 40%")
check(E.rendaTotal({ carros = { { raridade = 1, fator = 1 } }, bonusColecao = 0.10, nivel = 0 }) == math.floor(5 * 1.10 + 1e-9), "renda com bônus da coleção")
check(near(E.velocidade(14, 0.6), 14 * 1.45) and near(E.velocidade(16, 0.15), 18.4), "velocidade com teto +45%")
check(near(E.tempoMinEntrega(16 * 1.45 * 1.3 * 10), 10), "tempo mínimo de entrega")
check(E.xpDe("arremesso") == 2 and E.xpDe("entrega", 3) == 30 and E.xpDe("fusao") == 25 and E.xpDe("primeiro_modelo") == 50, "XP v2")
FIM()
