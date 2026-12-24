-- O corpo dele no mundo de mentira: InsertService:LoadAsset devolve as malhas e os 98 ossos como o Roblox os montou de verdade
-- (assets/exportado/faceless_sonda.json). FALHAS_DE_REDE = quantos pedidos falham antes. Story: FACELESS-SISTEMAS
local SONDA = dofile("tests/_lua/sonda.lua")
local function cf12(v) return CFrame.new(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11], v[12]) end
PEDIDOS_DO_CORPO, FALHAS_DE_REDE = 0, FALHAS_DE_REDE or 0
rawset(game:GetService("InsertService"), "LoadAsset", function(_, id)
	PEDIDOS_DO_CORPO = PEDIDOS_DO_CORPO + 1
	if PEDIDOS_DO_CORPO <= FALHAS_DE_REDE then error("HTTP 500") end
	local caixa, m = Instance.new("Model"), Instance.new("Model")
	m.Name, m.Parent = "FACELESS Monstro", caixa
	local raiz = Instance.new("Part")
	raiz.Name, raiz.Transparency, raiz.CFrame, raiz.CanCollide = "RootPart", 1, CFrame.new(), true
	raiz.Parent = m
	m.PrimaryPart = raiz
	for nome, d in pairs(SONDA.partes) do
		local p = Instance.new("MeshPart")
		p.Name, p.Size, p.CFrame = nome, Vector3.new(d.tam[1], d.tam[2], d.tam[3]), cf12(d.cf)
		p.Parent = m
	end
	Instance.new("CFrameValue").Parent = m
	local feito = {}
	local function osso(nome)
		if feito[nome] then return feito[nome] end
		local b, pai = Instance.new("Bone"), SONDA.pais[nome]
		b.Name = nome
		local mundo = cf12(SONDA.ossos[nome])
		local dono = SONDA.ossos[pai] and osso(pai)
		b.CFrame = dono and cf12(SONDA.ossos[pai]):ToObjectSpace(mundo) or mundo
		b.Parent = dono or raiz
		feito[nome] = b
		return b
	end
	for nome in pairs(SONDA.ossos) do osso(nome) end
	return caixa
end)
