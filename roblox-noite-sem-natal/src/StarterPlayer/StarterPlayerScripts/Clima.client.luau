-- NOITE SEM NATAL: neve caindo em volta da câmera, rajadas de vento (neve de lado + som), barato no celular
-- (taxa pela configuração de gráficos) (Story: NOITE-FATIA). Não toca no Lighting.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local Ids = require(RS:WaitForChild("Shared"):WaitForChild("Ids"))
local cam = workspace.CurrentCamera
local eu = Players.LocalPlayer

local TAXA = { baixo = 45, medio = 120, alto = 220 }
local flocoTex = (Ids.imagens.floco or 0) ~= 0 and ("rbxassetid://" .. Ids.imagens.floco) or "rbxasset://textures/particles/smoke_main.dds"

local caixa = Instance.new("Part")
caixa.Name = "NeveLocal"
caixa.Anchored, caixa.CanCollide, caixa.CanQuery, caixa.CanTouch, caixa.Transparency = true, false, false, false, 1
caixa.Size = Vector3.new(110, 1, 110)
caixa.Parent = workspace
local neve = Instance.new("ParticleEmitter")
neve.Texture = flocoTex
neve.Rate = TAXA.medio
neve.Lifetime = NumberRange.new(5, 8)
neve.Speed = NumberRange.new(5, 9)
neve.EmissionDirection = Enum.NormalId.Bottom
neve.SpreadAngle = Vector2.new(18, 18)
neve.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.16) })
neve.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.15), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
neve.Color = ColorSequence.new(Color3.fromRGB(235, 242, 255))
neve.LightInfluence = 0.7
neve.RotSpeed = NumberRange.new(-60, 60)
neve.Parent = caixa
-- neve soprada rente ao chão nas rajadas
local chao = Instance.new("Part")
chao.Name = "NeveSoprada"
chao.Anchored, chao.CanCollide, chao.CanQuery, chao.CanTouch, chao.Transparency = true, false, false, false, 1
chao.Size = Vector3.new(70, 1, 70)
chao.Parent = workspace
local sopro = Instance.new("ParticleEmitter")
sopro.Texture = "rbxasset://textures/particles/smoke_main.dds"
sopro.Rate = 0
sopro.Lifetime = NumberRange.new(1.5, 2.5)
sopro.Speed = NumberRange.new(1, 2)
sopro.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
sopro.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) })
sopro.Color = ColorSequence.new(Color3.fromRGB(220, 230, 245))
sopro.LightInfluence = 1
sopro.Parent = chao
-- NOITE-MEDO: névoa rente ao chão que engrossa com a tensão
local nevoa = Instance.new("ParticleEmitter")
nevoa.Name = "NevoaChao"
nevoa.Texture = "rbxasset://textures/particles/smoke_main.dds"
nevoa.Rate = 0
nevoa.Lifetime = NumberRange.new(6, 9)
nevoa.Speed = NumberRange.new(0.3, 0.8)
nevoa.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 11) })
nevoa.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.82), NumberSequenceKeypoint.new(1, 1) })
nevoa.Color = ColorSequence.new(Color3.fromRGB(150, 165, 190))
nevoa.LightInfluence = 0.8
nevoa.Parent = chao

local vento = Instance.new("Sound")
vento.Name = "Vento"
vento.SoundId = (Ids.sons.vento or 0) ~= 0 and ("rbxassetid://" .. Ids.sons.vento) or ""
vento.Looped, vento.Volume = true, 0.25
vento.SoundGroup = SoundService:FindFirstChild("Efeitos")
vento.Parent = SoundService
if vento.SoundId ~= "" then vento:Play() end

local rajada, proxima, t = 0, 10, 0
local dirRajada = Vector3.new(1, 0, 0.3).Unit
RunService.Heartbeat:Connect(function(dt)
	t += dt
	local p = cam.CFrame.Position
	caixa.CFrame = CFrame.new(p.X, p.Y + 32, p.Z)
	chao.CFrame = CFrame.new(p.X, p.Y - 4, p.Z)
	local tens = (workspace:GetAttribute("Tensao") or 0) / 100 -- NOITE-MEDO: rajadas mais fortes e frequentes com a tensão
	if t >= proxima then
		proxima = t + (9 + math.random() * 14) * (1 - 0.5 * tens)
		rajada = 4.5
		local a = math.random() * math.pi * 2
		dirRajada = Vector3.new(math.cos(a), 0, math.sin(a))
	end
	rajada = math.max(0, rajada - dt)
	local k = math.sin(math.clamp(rajada / 4.5, 0, 1) * math.pi)
	neve.Acceleration = dirRajada * (2 + 16 * k * (1 + tens)) + Vector3.new(0, -1, 0)
	local cfg = eu:GetAttribute("CfgGraficos") or "medio"
	neve.Rate = TAXA[cfg] or TAXA.medio
	sopro.Rate = cfg == "baixo" and 0 or 14 * k * (1 + 2 * tens)
	nevoa.Rate = cfg == "baixo" and 0 or (2 + 8 * tens)
	sopro.Acceleration = dirRajada * 20
	vento.Volume = 0.22 + 0.5 * k
end)
