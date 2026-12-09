-- ROUBE-V3-MAPA: clima por bioma (Shared/Clima, puro). bash tests/run_all.sh test_clima
dofile("tests/comum.lua")
MODULE(SHARED, "Clima", "tests/_lua/ReplicatedStorage/Shared/Clima.lua")
local Config = require(SHARED.Config)
local Clima = require(SHARED.Clima)
local C = Config.CORREDOR
local vistos = {}
for f = 1, C.FAIXAS do
	local b = C.BIOMAS[f]
	local z0 = C.Z0 + (f - 1) * C.FAIXA_COMPRIMENTO
	local a = Clima.alvo(Vector3.new(0, 5, z0 + 15))
	local e = Clima.BIOMAS[b.id]
	check(e ~= nil, b.id .. ": clima definido")
	check(a.cor == e.cor and a.tint == e.tint and math.abs(a.densidade - e.densidade) < 1e-9, b.id .. ": meio da faixa = clima do bioma")
	check(e.densidade > 0 and e.densidade <= 0.45 and e.haze >= 0 and e.haze <= 3, b.id .. ": névoa leve (celular)")
	local k = string.format("%.2f,%.2f,%.2f", e.cor.R, e.cor.G, e.cor.B)
	check(not vistos[k], b.id .. ": cor própria")
	vistos[k] = true
end
local antes = Clima.alvo(Vector3.new(0, 5, -60))
check(antes.cor == Clima.PADRAO.cor and antes.densidade == Clima.PADRAO.densidade, "saguão = padrão")
check(Clima.alvo(Vector3.new(200, 5, 100)).cor == Clima.PADRAO.cor, "fora do corredor = padrão")
local m = Clima.alvo(Vector3.new(0, 5, C.FAIXA_COMPRIMENTO - 1))
local g, p = Clima.BIOMAS.grama, Clima.BIOMAS.praia
check(m.densidade > math.min(g.densidade, p.densidade) - 1e-9 and m.densidade < math.max(g.densidade, p.densidade) + 1e-9 and m.cor ~= g.cor, "transição suave na divisa")
check(Clima.misturar(g, p, 2).cor == p.cor and Clima.misturar(g, p, -1).cor == g.cor, "misturar limita t")
FIM()
