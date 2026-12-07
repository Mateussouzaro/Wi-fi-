-- STUB da etapa A. Dono: etapa D (troca o miolo pelas 9 formas de CarFormas e pelas malhas de Ids.malhas).
-- CONTRATO CONGELADO: a assinatura e o Model devolvido; Esteira, GarageService e RouboService (C) só usam isto.
--
-- CarBuilder.build(def, cf: CFrame, opts?) -> Model
--   def: carro de CarCatalog; cf: centro do carro no chão, LookVector = frente.
--   opts = { escala: number? (1; 0,3 = miniatura nas costas do ladrão), ancorado: boolean? (true),
--            uid: string?, donoId: number? }
--   Model: Name = def.id; PrimaryPart = "Corpo" (BasePart); todas as partes sem colisão com jogador exceto Corpo;
--          atributos CarroId, Raridade e, se dados, Uid e DonoId (Remotes.ATRIBUTOS.CarroNaVaga).
--   Visual: def.visual.malha com id em Ids.malhas ≠ 0 -> malha; senão a forma de código def.visual.codigo.
--   Orçamento: ≤ 60 peças por carro (plan.md §4 D).
-- CarBuilder.temMalha(def) -> boolean   -- há id de malha publicado para este carro
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.Ids)

local CarBuilder = {}

CarBuilder.TAMANHO = Vector3.new(6, 3, 12) -- caixa de referência (largura, altura, comprimento) na escala 1

--- Há malha publicada para o carro?
function CarBuilder.temMalha(def): boolean
	local nome = def.visual and def.visual.malha
	return nome ~= nil and (Ids.malhas[nome] or 0) ~= 0
end

--- Monta o carro (versão de reserva: uma caixa na cor do carro).
function CarBuilder.build(def, cf: CFrame, opts)
	opts = opts or {}
	local esc = opts.escala or 1
	local m = Instance.new("Model")
	m.Name = def.id
	local corpo = Instance.new("Part")
	corpo.Name = "Corpo"
	corpo.Size = CarBuilder.TAMANHO * esc
	corpo.CFrame = cf * CFrame.new(0, CarBuilder.TAMANHO.Y * esc / 2, 0)
	corpo.Color = def.cores.principal
	corpo.Anchored = opts.ancorado ~= false
	corpo.Parent = m
	m.PrimaryPart = corpo
	m:SetAttribute("CarroId", def.id)
	m:SetAttribute("Raridade", def.raridade)
	if opts.uid then m:SetAttribute("Uid", opts.uid) end
	if opts.donoId then m:SetAttribute("DonoId", opts.donoId) end
	return m
end

return CarBuilder
