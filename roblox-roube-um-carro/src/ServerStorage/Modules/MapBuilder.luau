-- STUB da etapa A. Dono: etapa B (avenida, prédios, 6 áreas, decoração; ≤ 15 mil peças).
-- CONTRATO CONGELADO: MapBuilder.build(pai) -> MapHandle; Esteira e Main.server (C) só usam isto.
-- MapHandle = {
--   model: Model
--   esteira: { inicio: CFrame, fim: CFrame, comprimento: number }   -- carros andam de inicio a fim (Config.ESTEIRA)
--   garagens: { GarageHandle }                                       -- 8, de GarageBuilder.build
--   areas: { [nome] = BasePart }   -- "secreta", "concessionaria", "evento", ...; caixas invisíveis
--   proibidas: { BasePart }        -- ladrão carregando que entra aqui perde o carro (Roubo.impedido "area")
--   spawn: CFrame
-- }
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local GarageBuilder = require(script.Parent.GarageBuilder)

local MapBuilder = {}

--- Frame da garagem i (1..8): 4 de cada lado da avenida, entrada virada para a avenida.
function MapBuilder.frameGaragem(i: number): CFrame
	local lado = i <= 4 and -1 or 1
	local k = (i - 1) % 4
	local z = -150 + 100 * k
	return CFrame.lookAt(Vector3.new(lado * 110, 0, z), Vector3.new(0, 0, z))
end

--- Monta o mapa (versão de reserva: chão, faixa da esteira e as 8 garagens).
function MapBuilder.build(pai: Instance)
	local m = Instance.new("Model")
	m.Name = "Mapa"
	local chao = Instance.new("Part")
	chao.Name = "Chao"
	chao.Size = Vector3.new(400, 1, 400)
	chao.CFrame = CFrame.new(0, -0.5, 0)
	chao.Anchored = true
	chao.Parent = m
	local L = Config.ESTEIRA.COMPRIMENTO
	local garagens = {}
	for i = 1, Config.GARAGEM.QUANTIDADE do
		garagens[i] = GarageBuilder.build(i, MapBuilder.frameGaragem(i), m)
	end
	m.Parent = pai
	return {
		model = m,
		esteira = { inicio = CFrame.new(0, 0.5, -L / 2), fim = CFrame.new(0, 0.5, L / 2), comprimento = L },
		garagens = garagens,
		areas = {},
		proibidas = {},
		spawn = CFrame.new(0, 3, -L / 2 - 20),
	}
end

return MapBuilder
