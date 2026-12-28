-- Ambiente: luz de base do fim de tarde com temporal (Story: LASTBUS-TORNADO). O cliente (ClimaVisual) leva a cena até a noite.
-- Lighting.Technology não é gravável por script: vem do build.py.
local A = {}

local function acha(pai, classe, nome)
	local o = pai:FindFirstChild(nome)
	if not o then
		o = Instance.new(classe)
		o.Name = nome
		o.Parent = pai
	end
	return o
end

function A.aplica()
	local L = game:GetService("Lighting")
	L.ClockTime = 17.35
	L.GeographicLatitude = -21
	L.Brightness = 2.2
	L.Ambient = Color3.fromRGB(74, 72, 80)
	L.OutdoorAmbient = Color3.fromRGB(112, 104, 108)
	L.EnvironmentDiffuseScale = 0.75
	L.EnvironmentSpecularScale = 0.9
	L.ExposureCompensation = 0.15
	L.GlobalShadows = true
	L.ShadowSoftness = 0.35
	local at = acha(L, "Atmosphere", "Ar")
	at.Density, at.Offset, at.Haze, at.Glare = 0.34, 0.1, 2.1, 0.25
	at.Color, at.Decay = Color3.fromRGB(196, 176, 150), Color3.fromRGB(96, 84, 86)
	local cc = acha(L, "ColorCorrectionEffect", "Cor")
	cc.Contrast, cc.Saturation, cc.TintColor = 0.1, 0.04, Color3.fromRGB(255, 246, 232)
	local bl = acha(L, "BloomEffect", "Brilho")
	bl.Intensity, bl.Size, bl.Threshold = 0.45, 26, 1.5
	local sr = acha(L, "SunRaysEffect", "Raios")
	sr.Intensity, sr.Spread = 0.05, 0.7
	local t = workspace:FindFirstChildOfClass("Terrain")
	if t then
		local n = acha(t, "Clouds", "Nuvens")
		n.Cover, n.Density, n.Color = 0.86, 0.72, Color3.fromRGB(126, 118, 122)
	end
end

return A
