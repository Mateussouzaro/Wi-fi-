-- Wild Waters: efeitos baratos da água da Região 1 (Story: WILD-REGIAO1-FIX). Partículas em Parts invisíveis ancoradas:
-- espuma deitada na água e borrifo nas corredeiras, ondulação nas estacas do píer que estão na água, borrifo e espuma
-- no poço da cachoeira. Números em Shared/Ambiente.EFEITOS (orçamento: ~40 emissores, < 600 partículas vivas).
-- Textura: fumaça embutida do Roblox (rbxasset); sem imagem enviada. A chuva fica no cliente (Clima.client).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Amb = require(RS.Shared.Ambiente)
local Terreno = require(RS.Shared.Terreno)
local A, M, E = Config.AGUA, Config.MUNDO, Amb.EFEITOS
local AguaEfeitos = {}

local FUMACA = "rbxasset://textures/particles/smoke_main.dds"
local ESPUMA_COR = Color3.fromRGB(236, 244, 241)

local function ancora(pai, nome, pos, tam)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = tam
	p.CFrame = CFrame.new(pos)
	p.Parent = pai
	return p
end

local function seq(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end

--- emissor deitado na água (anéis/espuma): sobe devagar, então a face fica horizontal
local function deitado(pai, nome, taxa, vida, t0, t1, transp)
	local e = Instance.new("ParticleEmitter")
	e.Name = nome
	e.Texture = FUMACA
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Speed = NumberRange.new(0.05, 0.15)
	e.Rate = taxa
	e.Lifetime = NumberRange.new(vida[1], vida[2])
	e.Size = seq(t0, t1)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, transp),
		NumberSequenceKeypoint.new(1, 1) })
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-12, 12)
	e.Color = ColorSequence.new(ESPUMA_COR)
	e.LightInfluence = 1
	e.Parent = pai
	return e
end

--- borrifo branco que pula e cai
local function borrifo(pai, nome, taxa, vel, tam)
	local e = Instance.new("ParticleEmitter")
	e.Name = nome
	e.Texture = FUMACA
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(vel[1], vel[2])
	e.SpreadAngle = Vector2.new(35, 35)
	e.Acceleration = Vector3.new(0, -28, 0)
	e.Rate = taxa
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Size = seq(tam[1], tam[2])
	e.Transparency = seq(0.35, 1)
	e.Rotation = NumberRange.new(0, 360)
	e.Color = ColorSequence.new(ESPUMA_COR)
	e.LightInfluence = 0.9
	e.Parent = pai
	return e
end

--- Monta em pai (Folder "Efeitos"); raiz = onde está a Doca (workspace). -> contagem
function AguaEfeitos.construir(pai, raiz)
	local f = Instance.new("Folder")
	f.Name = "Efeitos"
	local r = { espuma = 0, borrifo = 0, ondulacao = 0, cachoeira = 0, emissores = 0 }
	-- corredeiras: faixas de espuma deitada e borrifo nas pedras
	local ES, BO = E.ESPUMA, E.BORRIFO
	for ci, c in ipairs(Amb.CORREDEIRAS) do
		for i = 1, ES.POR_CORREDEIRA do
			local x = c.x0 + (c.x1 - c.x0) * (i - 0.5) / ES.POR_CORREDEIRA
			local nivel = Terreno.nivel(x) or A.NIVEL
			local zc, larg = Terreno.centro(x), Terreno.largura(x) * 0.7
			if c.canal then -- WILD-REGIAO2: canal fundo no meio; a espuma fica nas faixas rasas dos lados (alternadas)
				local livre = c.canal.meia + c.canal.borda
				larg = math.max(2, Terreno.largura(x) / 2 - livre)
				zc = zc + (i % 2 == 1 and 1 or -1) * (livre + larg / 2)
			end
			local p = ancora(f, "Corredeira" .. ci, Vector3.new(x, nivel + 0.08, zc),
				Vector3.new((c.x1 - c.x0) / ES.POR_CORREDEIRA, 0.2, larg))
			deitado(p, "Espuma", ES.TAXA, ES.VIDA, ES.TAMANHO[1], ES.TAMANHO[2], 0.5)
			r.espuma += 1
			if i % 2 == 1 and r.borrifo < BO.POR_CORREDEIRA * ci then
				borrifo(p, "Borrifo", BO.TAXA, { 3, 6 }, { 0.6, 1.8 })
				r.borrifo += 1
			end
		end
	end
	-- ondulação nas estacas do píer que cruzam a linha d'água
	local OD = E.ONDULACAO
	local doca = raiz and raiz:FindFirstChild("Doca")
	for _, d in ipairs(doca and doca:GetDescendants() or {}) do
		if r.ondulacao >= OD.MAX then break end
		if d:IsA("BasePart") and d.Name == "Poste" then
			local alt = math.max(d.Size.X, d.Size.Y, d.Size.Z)
			local pos = d.Position
			if pos.Y - alt / 2 < A.NIVEL and pos.Y + alt / 2 > A.NIVEL then
				local p = ancora(f, "Ondulacao", Vector3.new(pos.X, A.NIVEL + 0.06, pos.Z), Vector3.new(0.6, 0.1, 0.6))
				deitado(p, "Anel", OD.TAXA, { OD.VIDA * 0.8, OD.VIDA * 1.2 }, OD.TAMANHO[1], OD.TAMANHO[2], 0.72)
				r.ondulacao += 1
			end
		end
	end
	-- cachoeira: borrifo forte e espuma no poço de mergulho
	local C = M.CACHOEIRA
	local xb = C.X + C.LARGURA_X / 2 + 3
	local base = ancora(f, "CachoeiraPoco", Vector3.new(xb, A.NIVEL + 0.1, Terreno.centro(xb)),
		Vector3.new(6, 0.2, Terreno.largura(C.X) * 0.7))
	borrifo(base, "Borrifo", E.CACHOEIRA_BORRIFO, { 8, 14 }, { 1, 3.2 })
	deitado(base, "Espuma", ES.TAXA * 1.5, ES.VIDA, ES.TAMANHO[1] * 1.4, ES.TAMANHO[2] * 1.4, 0.4)
	r.cachoeira = 2
	f.Parent = pai
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("ParticleEmitter") then r.emissores = r.emissores + 1 end
	end
	return r
end

return AguaEfeitos
