-- WILD-TEMPO-ECONOMIA: metas da economia (design/economia.md). Sessões simuladas com as regras reais (tests/economia_sim.lua),
-- sementes fixas: moedas/min por tier dentro das faixas, tempo para comprar cada item, progressão completa, preço da carpa.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Pesca = require(SHARED.Pesca)
local Loja = require(SHARED.Loja)
local Sim = dofile("tests/economia_sim.lua")

-- 1. fórmula: base × (peso/médio)^EXP_PESO × mult; a carpa de 6,4 kg (caso do dono) vale bem mais que 13
local carpa = Pesca.especie("carpa")
local med = Pesca.pesoMedio(carpa)
check(Pesca.preco({ especie = "carpa", raridade = 1, peso = med }) == carpa.base, "carpa no peso médio = base")
local p64 = Pesca.preco({ especie = "carpa", raridade = 1, peso = 6.4 })
check(p64 >= 35 and p64 <= 60, "carpa de 6,4 kg entre 35 e 60 moedas (" .. p64 .. ")")
local p30 = Pesca.preco({ especie = "carpa", raridade = 1, peso = 30 })
check(p30 > p64 and p30 <= carpa.base * 2, "troféu de 30 kg vale mais, sem explodir (" .. p30 .. ")")
check(Pesca.preco({ especie = "carpa", raridade = 1, peso = 1 }) >= 15, "carpa de 1 kg ainda vale algo")

-- 2. moedas/min por tier (mediana de 9 sessões de 30 min, líquidas da isca)
local FAIXA = { inicial = { 130, 200 }, primeiros = { 150, 230 }, meio = { 150, 240 }, topo = { 180, 280 } }
local taxa = {}
for _, tier in ipairs({ "inicial", "primeiros", "meio", "topo" }) do
	local v = {}
	for k = 1, 9 do v[k] = Sim.sessao(tier, 1800, k, k * 977).porMin end
	table.sort(v)
	taxa[tier] = v[5]
	check(v[5] >= FAIXA[tier][1] and v[5] <= FAIXA[tier][2], string.format("%s: %.0f moedas/min na faixa %d-%d", tier, v[5], FAIXA[tier][1], FAIXA[tier][2]))
end
check(taxa.topo > taxa.inicial * 1.2, "equipamento de topo rende mais que o inicial")

-- 3. tempo para comprar cada item na taxa do tier anterior (minutos)
local function min(cat, id, tier) return Loja.item(cat, id).preco / taxa[tier] end
for _, c in ipairs({ { "varas", "vara_fibra", 3, 12 }, { "molinetes", "molinete_rapido", 5, 15 }, { "barcos", "canoa", 10, 20 } }) do
	local m = min(c[1], c[2], "inicial")
	check(m >= c[3] and m <= c[4], string.format("primeiros itens: %s em %.0f min (%d-%d)", c[2], m, c[3], c[4]))
end
local meio = (Loja.item("varas", "vara_carbono").preco + Loja.item("molinetes", "molinete_forte").preco + Loja.item("barcos", "cabine").preco) / taxa.primeiros
check(meio >= 60 and meio <= 120, string.format("conjunto do meio em %.0f min (60-120)", meio))
for _, c in ipairs({ { "barcos", "lancha", "meio" }, { "varas", "vara_mestre", "meio" }, { "barcos", "traineira", "topo" } }) do
	local h = min(c[1], c[2], c[3]) / 60
	check(h >= 2 and h <= 8, string.format("topo: %s em %.1f h (2-8)", c[2], h))
end

-- 4. progressão de um jogador (compra na ordem, equipamento melhora na hora): mediana de 3 sementes
local ORDEM = { { "varas", "vara_fibra" }, { "molinetes", "molinete_rapido" }, { "iscas", "isca_minhoca" }, { "barcos", "canoa" },
	{ "varas", "vara_carbono" }, { "molinetes", "molinete_forte" }, { "iscas", "isca_artificial" }, { "barcos", "cabine" },
	{ "varas", "vara_titanio" }, { "molinetes", "molinete_pro" }, { "barcos", "lancha" } }
local qs = {}
for k = 1, 3 do qs[k] = Sim.progressao(ORDEM, 10 * 3600, k, k * 331) end
local function mediana(id)
	local v = {}
	for k = 1, 3 do v[k] = qs[k][id] or math.huge end
	table.sort(v)
	return v[2]
end
check(mediana("vara_fibra") <= 10, "progressão: 1ª vara em até 10 min (" .. math.floor(mediana("vara_fibra")) .. ")")
check(mediana("canoa") >= 15 and mediana("canoa") <= 35, "progressão: canoa em 15-35 min (" .. math.floor(mediana("canoa")) .. ")")
check(mediana("cabine") >= 60 and mediana("cabine") <= 150, "progressão: cabine (fim do meio) em 1-2,5 h (" .. math.floor(mediana("cabine")) .. ")")
check(mediana("lancha") >= 240 and mediana("lancha") <= 600, "progressão: lancha em 4-10 h (" .. math.floor(mediana("lancha")) .. ")")

-- 5. VIP é conveniência: molinete lendário e isca dourada não passam a sorte do topo comprado com moedas
local vip = Loja.item("molinetes", "molinete_lendario")
check(vip.sorte <= Loja.item("molinetes", "molinete_pro").sorte, "molinete VIP: sorte <= molinete pro")
check(Loja.item("varas", "vara_mestre").sorte + Loja.item("molinetes", "molinete_pro").sorte > vip.sorte + Loja.item("varas", "vara_mestre").sorte - 1e-9,
	"topo por moedas >= topo com VIP na sorte")
FIM()
