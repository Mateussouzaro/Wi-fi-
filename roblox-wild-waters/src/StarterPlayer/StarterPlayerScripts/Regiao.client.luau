-- Wild Waters: a região onde o jogador está (Story: WILD-REGIAO2). Pesca.regiaoEm(x, z) da posição do personagem (ou
-- da câmera) -> mistura SÓ Atmosphere.Density/Haze/Color e Terrain.WaterColor (local; protegido por pcall) para os
-- valores de Shared/Ambiente.REGIOES_CLIMA em TEMPO s; faixa "Lago da Névoa" ao entrar numa região nova; o nome da
-- região fica no alto da tela (HUD). Nunca mexe em ClockTime/Brightness/Ambient (são do ciclo dia/noite).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Config = require(RS.Shared.Config)
local Pesca = require(RS.Shared.Pesca)
local Amb = require(RS.Shared.Ambiente)
local RC = Amb.REGIOES_CLIMA
local plr = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Regiao"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 2
local nome = Instance.new("TextLabel")
nome.Name = "NomeRegiao"
nome.AnchorPoint = Vector2.new(0.5, 0)
nome.Position = UDim2.new(0.5, 0, 0, 6)
nome.Size = UDim2.fromOffset(220, 26)
nome.BackgroundColor3 = Color3.fromRGB(14, 22, 24)
nome.BackgroundTransparency = 0.45
nome.TextColor3 = Color3.fromRGB(236, 240, 236)
nome.Font = Enum.Font.GothamMedium
nome.TextSize = 15
nome.Parent = gui
Instance.new("UICorner", nome).CornerRadius = UDim.new(0, 13)
local faixa = Instance.new("TextLabel")
faixa.Name = "Faixa"
faixa.AnchorPoint = Vector2.new(0.5, 0.5)
faixa.Position = UDim2.fromScale(0.5, 0.28)
faixa.Size = UDim2.fromScale(0.7, 0.09)
faixa.BackgroundTransparency = 1
faixa.TextColor3 = Color3.fromRGB(246, 244, 236)
faixa.TextStrokeTransparency = 0.55
faixa.Font = Enum.Font.Merriweather
faixa.TextScaled = true
faixa.TextTransparency = 1
faixa.TextStrokeTransparency = 1
faixa.Parent = gui
gui.Parent = plr:WaitForChild("PlayerGui")

local function rgb(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local atual, faixaT = nil, 0
local alvo = RC[Config.REGIAO_PADRAO]
local terrain = workspace:FindFirstChildOfClass("Terrain")
local aguaOk = true

RunService.RenderStepped:Connect(function(dt)
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local p = hrp and hrp.Position or (workspace.CurrentCamera and workspace.CurrentCamera.Focus.Position)
	if not p then return end
	local r = Pesca.regiaoEm(p.X, p.Z)
	if r ~= atual then
		if atual ~= nil then faixaT = RC.FAIXA end
		atual = r
		alvo = RC[r] or RC[Config.REGIAO_PADRAO]
		local reg = Config.REGIOES[r]
		nome.Text = reg and reg.nome or r
		faixa.Text = nome.Text
	end
	if faixaT > 0 then
		faixaT -= dt
		local a = math.clamp(math.min(faixaT, RC.FAIXA - faixaT) / 0.6, 0, 1)
		faixa.TextTransparency, faixa.TextStrokeTransparency = 1 - a, 1 - a * 0.45
	end
	local k = math.clamp(dt / RC.TEMPO * 3, 0, 1)
	local at = Lighting:FindFirstChildOfClass("Atmosphere")
	if at then
		at.Density += (alvo.densidade - at.Density) * k
		at.Haze += (alvo.haze - at.Haze) * k
		at.Color = at.Color:Lerp(rgb(alvo.cor), k)
	end
	if aguaOk and terrain then
		local ok = pcall(function() terrain.WaterColor = terrain.WaterColor:Lerp(rgb(alvo.agua), k) end)
		aguaOk = ok
	end
end)
