-- Carros do pacote do dono em exposição no Encontro: um na vitrine (gira no cliente: Exposicao.client)
-- e uma fila em cada lado das vagas, de frente para o centro. São só visuais e ancorados; uma caixa
-- invisível em volta de cada um impede que alguém atravesse o carro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local CarPaint = require(ReplicatedStorage.Shared.CarPaint)
local CarGeometry = require(ReplicatedStorage.Shared.CarGeometry)
local PecasCarro = require(ReplicatedStorage.Shared.PecasCarro)

local Exposicao = {}

Exposicao.VITRINE = "mistral_w16"
Exposicao.VITRINE_TOPO = 1.0 -- altura do tampo de mármore acima do chão (MapBuilder: cilindro de 1 stud centrado em 0.5)
Exposicao.GIRO = 0.25 -- rad/s
Exposicao.FILA_Z = 70 -- as vagas ficam em z = centro ± 70 (MapBuilder)
-- vagas: centro em x = centro - 75 + k * 10 (k = 0..15)
Exposicao.FILA_FRENTE_MAIS_Z = { { 2, "brava_hellstar" }, { 5, "marlin_rs" }, { 10, "cadenza_v" }, { 13, "kaiser_roadster" } }
Exposicao.FILA_FRENTE_MENOS_Z = { { 2, "corvo_gtr" }, { 5, "vento_s" }, { 10, "toro_suv" }, { 13, "brava_charger" } }

-- Põe um modelo do pacote com as rodas no chão: cf = ponto no chão, embaixo do centro do carro.
-- opcoes (opcional): custom (pintura, índices da Palette) e pecas (peças da Oficina, { categoria = opção }).
-- Sem elas o carro sai de fábrica: o comum como o modelo, a Edição VIP com o acabamento e o neon dela.
function Exposicao.place(def, cf: CFrame, parent: Instance, name: string, opcoes: { custom: any?, pecas: any? }?): Model?
	local tpl = CarPaint.template(def)
	local geo = def and def.model and CarGeometry[def.model]
	if not tpl or not geo then
		return nil
	end
	local m = tpl:Clone()
	m.Name = name
	PecasCarro.aplicar(m, def, opcoes and opcoes.pecas) -- ainda no referencial do modelo (nada, num carro comum)
	local origin = cf * CFrame.new(0, geo.radius, 0)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = origin * d.CFrame
		end
	end
	CarPaint.apply(m, opcoes and opcoes.custom, def)
	m.WorldPivot = origin
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- com streaming, chega inteiro (a vitrine gira o modelo todo)
	m:SetAttribute("CarId", def.id)
	m.Parent = parent
	return m
end

local function blocker(parent: Instance, name: string, size: Vector3, cf: CFrame, cylinder: boolean)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Transparency = 1
	p.CastShadow = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	if cylinder then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

function Exposicao.build(center: Vector3): Folder
	local old = Workspace:FindFirstChild("Exposicao")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Exposicao"

	-- vitrine: o carro mais caro, girando
	local def = CarCatalog.byId[Exposicao.VITRINE]
	local top = Vector3.new(center.X, center.Y + Exposicao.VITRINE_TOPO, center.Z)
	local m = Exposicao.place(def, CFrame.new(top) * CFrame.Angles(0, math.rad(-35), 0), folder, "Vitrine")
	if m then
		m:SetAttribute("Girar", Exposicao.GIRO)
		local geo = CarGeometry[def.model]
		local r = (geo.hi.Z - geo.lo.Z) / 2
		blocker(folder, "VitrineBarreira", Vector3.new(6, 2 * r, 2 * r), CFrame.new(top + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), true)
	end

	-- filas nas vagas, de frente para o centro do Encontro
	for _, row in { { -1, Exposicao.FILA_FRENTE_MAIS_Z, math.pi }, { 1, Exposicao.FILA_FRENTE_MENOS_Z, 0 } } do
		local side, list, yaw = row[1], row[2], row[3]
		for _, e in list do
			local d = CarCatalog.byId[e[2]]
			local x, z = center.X - 75 + e[1] * 10, center.Z + side * Exposicao.FILA_Z
			local cf = CFrame.new(x, center.Y + 0.2, z) * CFrame.Angles(0, yaw, 0)
			local car = Exposicao.place(d, cf, folder, "Exposto_" .. e[2])
			if car then
				local geo = CarGeometry[d.model]
				local lo, hi = geo.lo, geo.hi
				local size = Vector3.new(hi.X - lo.X - 0.6, hi.Y - lo.Y, hi.Z - lo.Z - 0.4)
				local mid = Vector3.new((lo.X + hi.X) / 2, geo.radius + (lo.Y + hi.Y) / 2, (lo.Z + hi.Z) / 2)
				blocker(folder, "Barreira", size, cf * CFrame.new(mid), false)
			end
		end
	end
	folder.Parent = Workspace
	return folder
end

return Exposicao
