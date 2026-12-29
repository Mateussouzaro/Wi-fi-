-- Clima por bioma no cliente (Story: ROUBE-V3-MAPA; luz e céu: ROUBE-BONITO-MAPA): névoa (Atmosphere "RoubeAtmosfera"),
-- tinta/saturação (ColorCorrectionEffect "RoubeCor"), hora do dia, brilho, exposição, luz ambiente, bloom ("RoubeBloom"),
-- raios ("RoubeRaios") e estrelas do céu ("RoubeCeu") seguem a faixa onde a câmera está (Shared/Clima). 10 Hz, suave.
-- Só no Lighting local; nunca Lighting.Technology. Profundidade de campo ("RoubeFoco"): só sem toque (PC), nunca no celular.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Clima = require(RS:WaitForChild("Shared"):WaitForChild("Clima"))

local foco = Lighting:WaitForChild("RoubeFoco", 10)
if foco then foco.Enabled = UIS.KeyboardEnabled and not UIS.TouchEnabled end

local atual = nil
local acumulado = 0
RunService.Heartbeat:Connect(function(dt)
	acumulado = acumulado + dt
	if acumulado < 0.1 then return end
	local passo = acumulado
	acumulado = 0
	local cam = workspace.CurrentCamera
	local atm = Lighting:FindFirstChild("RoubeAtmosfera")
	if not cam or not atm then return end
	local alvo = Clima.alvo(cam.CFrame.Position)
	atual = Clima.misturar(atual or alvo, alvo, passo * 2.5)
	atm.Color = atual.cor
	atm.Decay = atual.decay
	atm.Density = atual.densidade
	atm.Haze = atual.haze
	atm.Glare = atual.glare
	Lighting.ClockTime = atual.hora % 24
	Lighting.Brightness = atual.brilho
	Lighting.ExposureCompensation = atual.exposicao
	Lighting.Ambient = atual.ambiente
	Lighting.OutdoorAmbient = atual.exterior
	local cc = Lighting:FindFirstChild("RoubeCor")
	if cc then
		cc.TintColor = atual.tint
		cc.Saturation = atual.saturacao
		cc.Contrast = atual.contraste
	end
	local bloom = Lighting:FindFirstChild("RoubeBloom")
	if bloom then bloom.Intensity = atual.bloom end
	local raios = Lighting:FindFirstChild("RoubeRaios")
	if raios then raios.Intensity = atual.raios end
	local ceu = Lighting:FindFirstChild("RoubeCeu")
	if ceu then ceu.StarCount = math.floor(atual.estrelas) end
end)
