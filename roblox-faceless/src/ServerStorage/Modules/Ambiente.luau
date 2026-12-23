-- Ambiente: luz geral, névoa e cor da noite (Story: FACELESS-SISTEMAS). Technology, LightingStyle e PrioritizeLightingQuality não são
-- graváveis por script: vêm no arquivo do lugar (build.py). O cliente parte daqui e ajusta por qualidade e tensão.
local Ambiente = {}
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local function cor(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local function filho(pai, classe, nome, props)
	local o = pai:FindFirstChild(nome) or Instance.new(classe)
	o.Name = nome
	for k, v in pairs(props) do o[k] = v end
	o.Parent = pai
	return o
end

--- modo "LOBBY" = a mesma noite com a luz acesa (Config.AMBIENTE_LOBBY por cima de Config.AMBIENTE)
function Ambiente.aplicar(L, modo)
	local A = table.clone(Config.AMBIENTE)
	if modo == "LOBBY" then for k, v in pairs(Config.AMBIENTE_LOBBY) do A[k] = v end end
	L.Ambient, L.OutdoorAmbient, L.Brightness, L.ClockTime = cor(A.Ambient), cor(A.OutdoorAmbient), A.Brightness, A.ClockTime
	L.ExposureCompensation, L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.GlobalShadows = A.Exposicao, A.Difusa, A.Especular, true
	local t = A.Atmosfera
	filho(L, "Atmosphere", "Atmosfera", { Density = t.Density, Offset = t.Offset, Color = cor(t.Color), Decay = cor(t.Decay), Haze = t.Haze, Glare = t.Glare })
	filho(L, "ColorCorrectionEffect", "Cor", { Contrast = A.Cor.Contrast, Saturation = A.Cor.Saturation, Brightness = A.Cor.Brightness, TintColor = cor(A.Cor.Tint) })
	filho(L, "BloomEffect", "Brilho", { Intensity = A.Bloom.Intensity, Size = A.Bloom.Size, Threshold = A.Bloom.Threshold })
end

return Ambiente
