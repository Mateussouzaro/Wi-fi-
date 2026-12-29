-- Fórmulas da economia (design/brief.md §2, §4, §7, §8) e Formato pt-BR. bash tests/run_all.sh test_economia
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Cat = require(SHARED.CarCatalog)
local E = require(SHARED.Economia)
local F = require(SHARED.Formato)

-- preço e renda: PRECO_BASE[r] × f, RENDA_BASE[r] × f^0,8
local PB = { 100, 750, 3000, 12000, 60000, 250000, 1200000, 5000000 }
local RB = { 5, 15, 40, 100, 300, 800, 2000, 5000 }
for r = 1, 8 do
	check(Config.RARIDADES[r].precoBase == PB[r] and Config.RARIDADES[r].rendaBase == RB[r], "bases da raridade " .. r)
end
for _, c in ipairs(Cat.lista) do
	check(E.preco(c) == math.floor(PB[c.raridade] * c.fator + 0.5), "preço " .. c.id)
	check(near(E.renda(c), RB[c.raridade] * c.fator ^ 0.8, 1e-9), "renda " .. c.id)
	local ret = E.preco(c) / E.renda(c)
	check(ret >= 15 and ret <= 2000, "retorno de " .. c.id .. " entre ~20 s e ~2.000 s (" .. ret .. ")")
end
local bol = Cat.get("bolinha")
check(E.preco(bol) == 100 and E.renda(bol) == 5, "Bolinha: 100, 5/s")
check(E.preco(Cat.get("diamante_real")) == 10000000, "Diamante Real (Limitada, f 2,0) = 10 mi")

-- renda total: soma × (1 + 0,1 b) × (1 + 0,02 min(n, 50)) × evento × robux, para baixo
check(E.rendaTotal({ carros = { bol, bol } }) == 10, "2 Bolinhas nível 1 sem bônus = 10/s (1,02 → 10)")
check(E.rendaTotal({ carros = { bol }, bonusRenda = 2, nivel = 10, multEvento = 2, multRobux = 2 }) == math.floor(5 * 1.2 * 1.2 * 4), "renda total com todos os multiplicadores")
check(near(E.multJogador(0, 50), 2) and near(E.multJogador(0, 80), 2), "bônus de nível para em +100% no 50")
check(E.rendaTotal({ carros = {} }) == 0, "garagem vazia = 0")

-- offline: renda × min(fora, 2 h) × 0,25
check(E.offline(100, 3600) == 90000, "1 h fora a 100/s")
check(E.offline(100, 99999) == 180000, "teto de 2 h")
check(E.offline(100, -5) == 0, "tempo negativo = 0")

-- upgrades
check(E.custoVaga(7) == 400, "7ª vaga = 400")
check(E.custoVaga(10) == 4259, "10ª vaga ≈ 4,3 mil (" .. tostring(E.custoVaga(10)) .. ")")
check(math.abs(E.custoVaga(15) - 219500) < 1000, "15ª vaga ≈ 220 mil (" .. tostring(E.custoVaga(15)) .. ")")
check(math.abs(E.custoVaga(20) - 11226000) < 100000, "20ª vaga ≈ 11,3 mi (" .. tostring(E.custoVaga(20)) .. ")")
check(E.custoVaga(6) == nil and E.custoVaga(21) == nil, "vagas fora de 7..20 não se compram")
check(E.tetoVagas(0) == 6 and E.tetoVagas(1) == 10 and E.tetoVagas(2) == 15 and E.tetoVagas(3) == 20, "tetos 6/10/15/20")
check(E.custoExpansao(0) == 25000 and E.custoExpansao(1) == 750000 and E.custoExpansao(2) == 20000000 and E.custoExpansao(3) == nil, "expansão 25 mil / 750 mil / 20 mi")
local CP = { 2000, 15000, 80000, 400000, 2000000 }
for n = 1, 5 do
	check(E.custoPortao(n - 1) == CP[n], "portão nível " .. n .. " custa " .. CP[n])
	check(E.travaPortao(n) == 15 + 15 * n, "trava do portão nível " .. n)
end
check(E.custoPortao(5) == nil and E.travaPortao(0) == 0, "portão máximo 5; nível 0 sem trava")
check(E.custoBonusRenda(0) == 5000 and E.custoBonusRenda(3) == 135000 and E.custoBonusRenda(10) == nil, "bônus de renda 5.000 × 3^n, até 10")
check(E.custoEscudo(0) == 1000 and E.custoEscudo(100) == 12000, "escudo max(1.000, 120 × renda/s)")

-- XP e níveis: 100 × L^1,6
check(E.xpParaNivel(2) == 303, "nível 2 = 303")
check(math.abs(E.xpParaNivel(10) - 4000) < 50, "nível 10 ≈ 4 mil")
check(math.abs(E.xpParaNivel(50) - 52000) < 600, "nível 50 ≈ 52 mil (" .. E.xpParaNivel(50) .. ")")
check(E.nivelDeXP(0) == 1 and E.nivelDeXP(302) == 1 and E.nivelDeXP(303) == 2, "nivelDeXP nas bordas")
check(E.nivelDeXP(E.xpParaNivel(50)) == 50, "nivelDeXP(50)")
check(E.xpDe("compra", 3) == 30 and E.xpDe("roubo", 3) == 75 and E.xpDe("impedir") == 30 and E.xpDe("minuto") == 5, "XP por ação")

-- chances: somam 100 fora e dentro de cada evento
local function soma(t) local s = 0 for _, v in ipairs(t) do s = s + v end return s end
local base = E.chances(nil)
check(near(soma(base), 100, 1e-9) and base[8] == 0, "fora de evento: soma 100 e sem Limitada")
check(near(base[1], 50 * 100 / 99.99, 1e-9), "fora de evento: normalizado")
for _, ev in ipairs(Config.EVENTOS.LISTA) do
	local t = E.chances(ev.id)
	check(near(soma(t), 100, 1e-9), "evento " .. ev.id .. ": soma 100")
	for r = 1, 8 do check(t[r] >= 0, "evento " .. ev.id .. ": chance ≥ 0") end
end
check(near(E.chances("carros_secretos")[7], 1.45, 1e-9), "Carros Secretos: Secreto 1,45%")
check(near(E.chances("lendarios")[5], 10.5) and near(E.chances("lendarios")[6], 3.6), "Veículos Lendários: ×3")
check(near(E.chances("concessionaria_especial")[8], 0.5), "Concessionária Especial: Limitada 0,5%")
check(E.multRendaEvento("dinheiro_dobro") == 2 and E.multRendaEvento(nil) == 1, "Dinheiro em Dobro ×2")

-- sorteio determinístico
check(E.sortearRaridade(nil, 0, 0) == 1, "u = 0 -> Comum")
check(E.sortearRaridade(nil, 0, 0.9999999) == 7, "u ~ 1 fora de evento -> Secreto (nunca Limitada)")
check(E.sortearRaridade("concessionaria_especial", 0, 0.9999999) == 8, "u ~ 1 na Concessionária Especial -> Limitada")
for i = 0, 99 do
	check(E.sortearRaridade(nil, 150, i / 100) >= 5, "garantia: 150 sem Lendário -> Lendário+ (u=" .. i / 100 .. ")")
end
local cont = {}
for i = 0, 99999 do local r = E.sortearRaridade(nil, 0, (i + 0.5) / 100000) cont[r] = (cont[r] or 0) + 1 end
check(math.abs(cont[1] / 1000 - base[1]) < 0.01 and math.abs((cont[5] or 0) / 1000 - base[5]) < 0.01, "distribuição bate com as chances")
local super = 0
for i = 0, 999 do local c = E.sortearCarro(4, "noite_supercarros", (i + 0.5) / 1000) if c.categoria == "supercarro" then super = super + 1 end end
check(math.abs(super / 1000 - 6 / 9) < 0.01, "Noite dos Supercarros: supercarro ×3 dentro do Épico (" .. super .. ")")
check(E.sortearCarro(1, nil, 0).id == "bolinha", "sortearCarro u = 0")

-- rodízio de eventos
check(E.eventoNoTempo(0) == nil, "sem evento no começo")
local a, prox, pid = E.eventoNoTempo(1200)
check(a == "noite_supercarros" and prox == 2400, "1º evento aos 20 min")
check(E.eventoNoTempo(1200 + 300) == nil, "evento dura 5 min")
check(E.eventoNoTempo(1200 * 6 + 1) == "noite_supercarros", "rodízio volta ao primeiro")
check(pid == "carros_secretos", "próximo evento")

-- Formato pt-BR
check(F.numero(999) == "999" and F.numero(1500) == "1,5 mil" and F.numero(1000) == "1 mil", "mil")
check(F.numero(2300000) == "2,3 mi" and F.numero(250000) == "250 mil" and F.numero(4e9) == "4 bi", "mi/bi")
check(F.dinheiro(1500) == "$1,5 mil" and F.dinheiro(-20) == "-$20", "dinheiro")
check(F.milhar(12000) == "12.000" and F.milhar(999) == "999" and F.milhar(1234567) == "1.234.567", "milhar")
check(F.tempo(65) == "01:05" and F.tempo(3725) == "1:02:05" and F.tempo(-3) == "00:00", "tempo")
check(F.porcentagem(0.29) == "0,29%" and F.porcentagem(50) == "50%" and F.porcentagem(3.5) == "3,5%", "porcentagem")
check(F.maiusculas("comprar já") == "COMPRAR JÁ", "maiúsculas com acento")
FIM()
