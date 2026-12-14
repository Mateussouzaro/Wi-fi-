-- Wild Waters: chuva no cliente (Story: WILD-REGIAO1-FIX). A intensidade é Shared/Ambiente.chuva(tempo do servidor):
-- todos os jogadores veem a mesma chuva sem remoto. Gotas numa caixa em volta da câmera, respingos e anéis na água
-- perto do que a câmera olha, nuvens do Terrain mais fechadas na chuva (cópia local). NÃO mexe no Lighting
-- (só o build.py grava a luz no arquivo). Orçamento: ~GOTAS*0.55 + RESPINGOS*0.3 + ANEIS*0.7 partículas vivas.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Amb = require(Shared:WaitForChild("Ambiente"))
local Terreno = require(Shared:WaitForChild("Terreno"))
local C = Amb.CLIMA
local FUMACA = "rbxasset://textures/particles/smoke_main.dds"

local pasta = Instance.new("Folder")
pasta.Name = "ClimaLocal"
pasta.Parent = workspace

local function ancora(nome, tam)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = tam
	p.Parent = pasta
	return p
end
local function seq(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function emissor(pai, nome, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = nome
	e.Texture = FUMACA
	e.Rate = 0
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.LightInfluence = 0.9
	for k, v in pairs(props) do e[k] = v end
	e.Parent = pai
	return e
end

local caixa = ancora("Chuva", Vector3.new(C.RAIO * 2, 1, C.RAIO * 2))
local gotas = emissor(caixa, "Gotas", {
	EmissionDirection = Enum.NormalId.Bottom, Speed = NumberRange.new(85, 100), Lifetime = NumberRange.new(0.5, 0.6),
	Size = seq(0.09, 0.09), Squash = seq(2.6, 2.6), Orientation = Enum.ParticleOrientation.VelocityParallel,
	Transparency = seq(0.35, 0.5), Color = ColorSequence.new(Color3.fromRGB(205, 216, 226)),
})
local superficie = ancora("Respingos", Vector3.new(C.RAIO * 1.4, 0.1, C.RAIO * 1.4))
local respingos = emissor(superficie, "Respingos", {
	EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, -40, 0), Lifetime = NumberRange.new(0.22, 0.35), Size = seq(0.15, 0.45),
	Transparency = seq(0.3, 1), Color = ColorSequence.new(Color3.fromRGB(230, 238, 240)),
})
local aneis = emissor(superficie, "Aneis", {
	EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.02, 0.05), Lifetime = NumberRange.new(0.6, 0.8),
	Size = seq(0.15, 1.6), Transparency = seq(0.55, 1), Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Color = ColorSequence.new(Color3.fromRGB(225, 236, 236)),
})

local function lerp(a, b, t) return a + (b - a) * t end
local acc, nivel, foco = 1, nil, Vector3.new()
local intensidade = 0
--- um passo (exposto em workspace.ClimaLocal para o teste): atualiza a cada 0,25 s, segue a câmera todo quadro
local function passo(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local p = cam.CFrame.Position
	acc += dt
	if acc >= 0.25 then
		acc = 0
		intensidade = Amb.chuva(workspace:GetServerTimeNow())
		foco = p + cam.CFrame.LookVector * 18
		nivel = Terreno.aguaEm(foco.X, foco.Z)
		gotas.Rate = C.GOTAS * intensidade
		respingos.Rate = nivel and C.RESPINGOS * intensidade or 0
		aneis.Rate = nivel and C.ANEIS * intensidade or 0
		pasta:SetAttribute("Chuva", intensidade)
		local nuvens = workspace.Terrain:FindFirstChildOfClass("Clouds")
		if nuvens then
			nuvens.Cover = lerp(C.NUVENS_SOL.COBERTURA, C.NUVENS_CHUVA.COBERTURA, intensidade)
			nuvens.Density = lerp(C.NUVENS_SOL.DENSIDADE, C.NUVENS_CHUVA.DENSIDADE, intensidade)
		end
	end
	caixa.CFrame = CFrame.new(p.X, p.Y + C.ALTURA, p.Z)
	if nivel then superficie.CFrame = CFrame.new(foco.X, nivel + 0.05, foco.Z) end
end
RunService.RenderStepped:Connect(passo)
