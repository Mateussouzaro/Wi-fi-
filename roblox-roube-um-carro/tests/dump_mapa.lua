-- G1a (ROUBE-V2-G1a): monta o mapa v2 no mock com alguns carros (CarBuilder) e imprime as peças em JSON para
-- tests/shoot.js. node tests/run_t.js tests/dump_mapa.lua   (depois de python3 tests/luau2lua.py src tests/_lua)
dofile("tests/comum.lua")
local Cat = require(SHARED.CarCatalog)
local CB = require(MODS.CarBuilder)
local h = require(MODS.MapBuilder).v2(workspace)
local lista = Cat.lista
for i, b in ipairs(h.bases) do
	if i % 3 ~= 0 then b.placa.Text = "Jogador" .. i end
	b.dinheiroGui.Text = "$" .. (i * 137) .. "/s"
	for n = 1, (i * 3) % 9 do CB.build(lista[(n * 7 + i) % #lista + 1], b.vagas[n].cf, {}).Parent = workspace end
end
h.bases[5].visual.setIluminacao(3)
-- carros nos pontos (a lona é do G2): um em cada dois pontos
for id, pt in pairs(h.corredor.pontos) do
	if id % 2 == 1 then CB.build(lista[(id * 5) % #lista + 1], pt.cf * CFrame.Angles(0, math.pi, 0), {}).Parent = workspace end
end
print("@@JSON@@" .. DUMP())
