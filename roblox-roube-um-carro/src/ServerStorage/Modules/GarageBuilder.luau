-- STUB da etapa A. Dono: etapa B (troca o miolo por portão animado, painel, placa, tapetes, vitrine de verdade).
-- CONTRATO CONGELADO: a assinatura e os campos do GarageHandle abaixo; GarageService (C) só usa isto.
--
-- GarageBuilder.build(indice: number, frame: CFrame, pai: Instance) -> GarageHandle
--   frame: centro do chão da garagem; LookVector aponta da garagem para a avenida (a entrada).
-- GarageHandle = {
--   model: Model                          -- atributos Remotes.ATRIBUTOS.Garagem (Indice já posto aqui)
--   indice: number                        -- 1..8
--   vagas: { [n] = { cf: CFrame, part: BasePart } }   -- 20 vagas; cf = onde o carro fica (centro, no chão)
--   portao: { model: Model, barreira: BasePart, setTrancado: (boolean) -> () }  -- barreira CanCollide só trancado
--   painel: BasePart                      -- SurfaceGui do painel (renda, upgrades) vai nele
--   placa: TextLabel                      -- nome do dono
--   tapetes: { coleta: BasePart, evento: BasePart }    -- Touched = coletar / prêmio do evento
--   vitrine: BasePart                     -- pedestal do carro mais raro
--   area: BasePart                        -- caixa invisível (CanCollide false) que define "dentro da garagem"
--   entrada: CFrame                       -- ponto na frente do portão (carro comprado dirige até aqui)
-- }
-- GarageBuilder.dentro(handle, pos: Vector3) -> boolean    -- pos dentro de handle.area (checagem do roubo)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local GarageBuilder = {}

GarageBuilder.LARGURA, GarageBuilder.FUNDO, GarageBuilder.ALTURA = 90, 70, 16 -- studs (B pode mudar)

local function parte(nome: string, tamanho: Vector3, cf: CFrame, pai: Instance, cor: Color3?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.CFrame = cf
	p.Anchored = true
	p.Color = cor or Color3.fromRGB(200, 200, 200)
	p.Parent = pai
	return p
end

--- Posição local (relativa ao frame) da vaga n: 4 fileiras de 5, de trás para a frente.
function GarageBuilder.vagaLocal(n: number): CFrame
	local col, fila = (n - 1) % 5, math.floor((n - 1) / 5)
	return CFrame.new(-28 + col * 14, 0.5, 26 - fila * 13)
end

--- Monta a garagem (versão de reserva: caixas simples) e devolve o GarageHandle.
function GarageBuilder.build(indice: number, frame: CFrame, pai: Instance)
	local L, F, A = GarageBuilder.LARGURA, GarageBuilder.FUNDO, GarageBuilder.ALTURA
	local m = Instance.new("Model")
	m.Name = "Garagem" .. indice
	m:SetAttribute("Indice", indice)
	m:SetAttribute("DonoId", 0)
	local chao = parte("Chao", Vector3.new(L, 1, F), frame, m)
	m.PrimaryPart = chao
	local vagas = {}
	for n = 1, Config.GARAGEM.VAGAS do
		local cf = frame * GarageBuilder.vagaLocal(n)
		vagas[n] = { cf = cf, part = parte("Vaga" .. n, Vector3.new(12, 0.2, 11), cf, m, Color3.fromRGB(90, 90, 100)) }
	end
	local portaoM = Instance.new("Model")
	portaoM.Name = "Portao"
	portaoM.Parent = m
	local barreira = parte("Barreira", Vector3.new(L, A, 1), frame * CFrame.new(0, A / 2, -F / 2), portaoM)
	barreira.Transparency = 1
	barreira.CanCollide = false
	local area = parte("Area", Vector3.new(L, A, F), frame * CFrame.new(0, A / 2, 0), m)
	area.Transparency = 1
	area.CanCollide = false
	local painel = parte("Painel", Vector3.new(8, 6, 1), frame * CFrame.new(-L / 2 + 6, 4, -F / 2 + 2), m)
	local placaP = parte("Placa", Vector3.new(16, 3, 1), frame * CFrame.new(0, A + 2, -F / 2), m)
	local gui = Instance.new("SurfaceGui")
	gui.Parent = placaP
	local placa = Instance.new("TextLabel")
	placa.Text = ""
	placa.Parent = gui
	local handle = {
		model = m, indice = indice, vagas = vagas, painel = painel, placa = placa, area = area,
		portao = {
			model = portaoM, barreira = barreira,
			setTrancado = function(t: boolean)
				barreira.CanCollide = t
				m:SetAttribute("Trancada", t)
			end,
		},
		tapetes = {
			coleta = parte("TapeteColeta", Vector3.new(8, 0.2, 6), frame * CFrame.new(L / 2 - 8, 0.6, -F / 2 + 6), m, Color3.fromRGB(80, 220, 100)),
			evento = parte("TapeteEvento", Vector3.new(8, 0.2, 6), frame * CFrame.new(L / 2 - 20, 0.6, -F / 2 + 6), m, Color3.fromRGB(255, 190, 40)),
		},
		vitrine = parte("Vitrine", Vector3.new(14, 1, 12), frame * CFrame.new(0, 1, -F / 2 + 8), m),
		entrada = frame * CFrame.new(0, 0.5, -F / 2 - 10),
	}
	m.Parent = pai
	return handle
end

--- pos está dentro da área da garagem?
function GarageBuilder.dentro(handle, pos: Vector3): boolean
	local rel = handle.area.CFrame:PointToObjectSpace(pos)
	local s = handle.area.Size
	return math.abs(rel.X) <= s.X / 2 and math.abs(rel.Y) <= s.Y / 2 and math.abs(rel.Z) <= s.Z / 2
end

return GarageBuilder
