-- Etapa B: monta o mapa no mock com alguns carros (CarBuilder) e imprime as peças em JSON para tests/shoot.js.
-- node tests/run_t.js tests/dump_mapa.lua   (depois de python3 tests/luau2lua.py src tests/_lua)
dofile("tests/comum.lua")
local Cat = require(SHARED.CarCatalog)
local CB = require(MODS.CarBuilder)
local mapa = require(MODS.MapBuilder).build(workspace)
local lista = Cat.lista
local g1 = mapa.garagens[1]
g1.placa.Text = "Jogador1"
g1.dinheiroGui.Text = "$12,4 mil"
for n = 1, 6 do CB.build(lista[(n * 5) % #lista + 1], g1.vagas[n].cf, { ancorado = true }).Parent = workspace end
-- upgrades visuais no máximo na garagem 1 (acabamento ROUBE-F1)
g1.visual.setIluminacao(#require(SHARED.Config).UPGRADES.ILUMINACAO)
local decs = {}
for _, it in ipairs(require(SHARED.Config).UPGRADES.DECORACAO) do table.insert(decs, it.id) end
g1.visual.setDecoracao(decs)
g1.expansao.setNivel(1)
CB.build(lista[#lista], g1.vitrine.CFrame * CFrame.new(0, 0.6, 0), {}).Parent = workspace
for i = 2, 8 do
	local g = mapa.garagens[i]
	if i % 2 == 0 then g.placa.Text = "Jogador" .. i end
	for n = 1, (i * 3) % 7 do CB.build(lista[(n * 7 + i) % #lista + 1], g.vagas[n].cf, {}).Parent = workspace end
end
mapa.garagens[6].protecao.setAtiva(true)
mapa.garagens[3].portao.setTrancado(true)
for k = 0, 6 do
	CB.build(lista[(k * 4) % #lista + 1], mapa.esteira.inicio:Lerp(mapa.esteira.fim, k / 7 + 0.03), {}).Parent = workspace
end
for k, cf in ipairs(require(MODS.MapBuilder).pedestaisSecretos(mapa.model)) do
	local def = Cat.daRaridade[require(SHARED.Config).R.secreto][k]
	if def then CB.build(def, cf, { ancorado = true }).Parent = workspace end
end
print("@@JSON@@" .. DUMP())
