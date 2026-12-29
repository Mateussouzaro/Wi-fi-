-- Boot no mock com malhas falsas (montadas do VilaDados como o upload as entrega: girada 180°), para test_boot e
-- test_pegou. Deixa globais: H (gancho do Boot), Boot, Config, Mapa, VD, Rig, Modelos, MOCK_TIME = 100. Story: NOITE-PEGOU
dofile("tests/comum.lua")
VD = require(SHARED.VilaDados)
Rig = require(SHARED.SombraRig)
Config = require(SHARED.Config)
Mapa = require(SHARED.Mapa)
Modelos = require(MODS.Modelos)
local Ids = require(SHARED.Ids)
local porId = {}
for k, id in pairs(Ids.modelos) do porId[id] = k end
porId[137098994480554] = "veg_arvores"
Ids.modelos.veg_arvores = 137098994480554
local function mp(pai, nome, centro, tam)
	local p = Instance.new("MeshPart")
	p.Name, p.Size = nome, Vector3.new(tam[1], tam[2], tam[3])
	p.CFrame = CFrame.new(-centro[1], centro[2], -centro[3]) -- como o upload entrega (girado 180° em Y)
	p.Parent = pai
	return p
end
CARREGOU = {}
Modelos.carregar = function(id)
	local k = porId[id]
	CARREGOU[k] = true
	local m = Instance.new("Model")
	local info = VD[(k or ""):gsub("^vila_", "")]
	if info then
		for nome, p in pairs(info.partes) do mp(m, nome, p.centro_caixa_roblox, p.tamanho_roblox) end
	elseif k == "sombra_corpo" then
		local raiz = Instance.new("Part")
		raiz.Name, raiz.CFrame = "RootPart", CFrame.new(0, 3.9, 0)
		raiz.Parent = m
		for _, o in ipairs(Rig.ossos) do local b = Instance.new("Bone") b.Name = o.nome b.Parent = raiz end
		for _, n in ipairs({ "Sombra_Mascara", "Sombra_Olhos", "Sombra_Pelo", "Sombra_Casaco", "Sombra_Gorro", "Sombra_Botas", "Sombra_Metal" }) do mp(m, n, { 0, 5, 0 }, { 1, 1, 1 }) end
	elseif k == "veg_arvores" then
		for _, n in ipairs({ "Abeto1", "Abeto2", "Abeto3" }) do mp(m, n, { 0, 20, 0 }, { 20, 44, 20 }) end
	else
		mp(m, k or "x", { 0, 1, 0 }, { 1, 1, 1 })
	end
	return m
end
Boot = require(MODS.Boot)
MOCK_TIME = 100
H = Boot.iniciar({ teste = true, semPrecarga = true, sincrono = true, areaTerreno = { -64, 64, -64, 64 }, florestaJa = true, esperar = function() end })
