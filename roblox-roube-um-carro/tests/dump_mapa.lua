-- G1a (ROUBE-V2-G1a): monta o mapa v2 no mock com alguns carros (CarBuilder) e imprime as peças em JSON para
-- tests/shoot.js. node tests/run_t.js tests/dump_mapa.lua   (depois de python3 tests/luau2lua.py src tests/_lua)
dofile("tests/comum.lua")
local Cat = require(SHARED.CarCatalog)
local CB = require(MODS.CarBuilder)
-- ROUBE-BONITO-MAPA: malhas do cenário por um carregador falso (caixas do Blender; tests/cenario_caixas.lua); as
-- MeshParts saem com o nome "Malha:<cenario>/<parte>" e o tests/shoot.js desenha os triângulos de
-- assets/modelos/cenario/<cenario>/<cenario>_malha.json. RESERVA=1 no ambiente -> as Parts de reserva.
local Cen = require(MODS.Cenario)
local CAIXAS = dofile("tests/cenario_caixas.lua")
local porId = {}
for nome, id in pairs(require(SHARED.Ids).cenario or {}) do porId[id] = nome end
Cen.carregador = function(id)
	if os and os.getenv and os.getenv("RESERVA") == "1" then error("reserva pedida") end
	local m = Instance.new("Model")
	for parte, cx in pairs(CAIXAS[porId[id]]) do
		local a, b = Vector3.new(cx[1][1], cx[1][2], cx[1][3]), Vector3.new(cx[2][1], cx[2][2], cx[2][3])
		local p = Instance.new("MeshPart")
		p.Name = parte
		p.Size = b - a
		p.CFrame = CFrame.new((a + b) / 2)
		p.Parent = m
	end
	return m
end
Cen.precarregar()
local h = require(MODS.MapBuilder).v2(workspace)
for _, d in ipairs(workspace:GetDescendants()) do
	if d.ClassName == "MeshPart" then
		local a = d.Parent
		while a and not a:GetAttribute("Cenario") do a = a.Parent end
		if a then d.Name = "Malha:" .. a:GetAttribute("Cenario") .. "/" .. d.Name end
	end
end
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
