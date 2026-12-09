-- Clima por bioma no cliente (Story: ROUBE-V3-MAPA): a névoa (Atmosphere "RoubeAtmosfera") e a tinta
-- (ColorCorrectionEffect "RoubeCor") seguem a faixa onde a câmera está (Shared/Clima). 10 Hz, transição suave.
-- Só Color/Decay/Density/Haze/TintColor; nunca Lighting.Technology.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Clima = require(RS:WaitForChild("Shared"):WaitForChild("Clima"))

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
	local cc = Lighting:FindFirstChild("RoubeCor")
	if cc then cc.TintColor = atual.tint end
end)
