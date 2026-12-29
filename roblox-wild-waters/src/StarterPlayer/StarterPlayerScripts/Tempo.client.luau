-- Wild Waters: dia/noite no cliente (Story: WILD-TEMPO-ECONOMIA). Segue a hora do servidor (workspace "TempoDia",
-- Shared/Tempo.seguir: anda suave e corrige para o servidor) e aplica SÓ ClockTime, Brightness, Ambient, OutdoorAmbient e
-- ExposureCompensation (Tempo.luz, com a chuva de Ambiente.chuva). NUNCA toca em Lighting.Technology nem na Atmosphere
-- (a Atmosphere é do Regiao.client). Vaga-lumes nas margens à noite; relógio sol/lua no HUD (abaixo das moedas).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Tempo = require(Shared:WaitForChild("Tempo"))
local Amb = require(Shared:WaitForChild("Ambiente"))
local Terreno = require(Shared:WaitForChild("Terreno"))
local T = Config.TEMPO

local pasta = Instance.new("Folder")
pasta.Name = "TempoLocal"
pasta.Parent = workspace

-- vaga-lumes: uma caixa por ponto nas duas margens (perto da doca e dos remansos)
local vagalumes = {}
for _, x in ipairs(T.VAGALUMES_XS) do
	for _, lado in ipairs({ -1, 1 }) do
		local z = Terreno.centro(x) + lado * (Terreno.largura(x) / 2 + 4)
		local h = Terreno.coluna(x, z)
		local p = Instance.new("Part")
		p.Name = "Vagalumes"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(14, 4, 8)
		p.CFrame = CFrame.new(x, (h or 0) + 2.5, z)
		p.Parent = pasta
		local e = Instance.new("ParticleEmitter")
		e.Name = "Luzes"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = 0
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Lifetime = NumberRange.new(3, 5)
		e.Speed = NumberRange.new(0.2, 0.8)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new(0.22)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Color = ColorSequence.new(Color3.fromRGB(214, 255, 120))
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1),
			NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = p
		table.insert(vagalumes, e)
	end
end

-- relógio no HUD (abaixo do quadro de moedas da PescaGui: x 10, y 70)
local relogio, disco, sombra, rotulo
local function criarRelogio()
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local sg = Instance.new("ScreenGui")
	sg.Name = "RelogioGui"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = false
	sg.DisplayOrder = 4
	sg.Parent = pg
	relogio = Instance.new("Frame")
	relogio.Name = "Relogio"
	relogio.Size = UDim2.fromOffset(96, 30)
	relogio.Position = UDim2.fromOffset(10, 72)
	relogio.BackgroundColor3 = Color3.fromRGB(16, 30, 36)
	relogio.BackgroundTransparency = 0.25
	relogio.Parent = sg
	Instance.new("UICorner", relogio).CornerRadius = UDim.new(0, 10)
	disco = Instance.new("Frame")
	disco.Name = "Astro"
	disco.Size = UDim2.fromOffset(18, 18)
	disco.Position = UDim2.fromOffset(8, 6)
	disco.Parent = relogio
	Instance.new("UICorner", disco).CornerRadius = UDim.new(0.5, 0)
	sombra = Instance.new("Frame") -- a lua é um disco claro com um disco escuro deslocado (crescente)
	sombra.Name = "Sombra"
	sombra.Size = UDim2.fromOffset(15, 15)
	sombra.Position = UDim2.fromOffset(13, 4)
	sombra.BackgroundColor3 = Color3.fromRGB(16, 30, 36)
	sombra.Parent = relogio
	Instance.new("UICorner", sombra).CornerRadius = UDim.new(0.5, 0)
	rotulo = Instance.new("TextLabel")
	rotulo.Name = "Hora"
	rotulo.Size = UDim2.fromOffset(60, 30)
	rotulo.Position = UDim2.fromOffset(32, 0)
	rotulo.BackgroundTransparency = 1
	rotulo.Font = Enum.Font.GothamBold
	rotulo.TextSize = 16
	rotulo.TextColor3 = Color3.fromRGB(240, 244, 240)
	rotulo.TextXAlignment = Enum.TextXAlignment.Left
	rotulo.Parent = relogio
end
criarRelogio()

local COR = { dia = Color3.fromRGB(255, 214, 80), nascer = Color3.fromRGB(255, 150, 70), por = Color3.fromRGB(255, 130, 60),
	noite = Color3.fromRGB(226, 232, 245) }
local s, alvo, desde = nil, nil, 0
local function lerAlvo()
	alvo = workspace:GetAttribute("TempoDia")
	desde = 0
end
workspace:GetAttributeChangedSignal("TempoDia"):Connect(lerAlvo)
lerAlvo()

local acc = 1
--- um passo (exposto em workspace.TempoLocal para o teste): hora todo quadro, o resto a cada 0,25 s
local function passo(dt)
	desde += dt
	local a = alvo and (alvo + desde) or Tempo.cicloS(workspace:GetServerTimeNow())
	s = Tempo.seguir(s, a, dt)
	local h = Tempo.horaDe(s)
	Lighting.ClockTime = h
	pasta:SetAttribute("Hora", h)
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	local chuva = Amb.chuva(workspace:GetServerTimeNow())
	local luz = Tempo.luz(h, chuva)
	Lighting.Brightness = luz.Brightness
	Lighting.ExposureCompensation = luz.ExposureCompensation
	Lighting.Ambient = luz.Ambient
	Lighting.OutdoorAmbient = luz.OutdoorAmbient
	local v = Tempo.vagalumes(h, chuva)
	for _, e in ipairs(vagalumes) do e.Rate = T.VAGALUMES_TAXA * v end
	pasta:SetAttribute("Vagalumes", v)
	if relogio then
		local fase = Tempo.fase(h)
		disco.BackgroundColor3 = COR[fase]
		sombra.Visible = fase == "noite"
		rotulo.Text = Tempo.relogio(h)
	end
end
RunService.RenderStepped:Connect(passo)
