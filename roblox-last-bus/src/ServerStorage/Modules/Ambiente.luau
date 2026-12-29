-- Ambiente: luz de base do fim de tarde com temporal (Story: LASTBUS-TORNADO). O cliente (ClimaVisual) leva a cena até a noite.
-- Lighting.Technology não é gravável por script: vem do build.py.
local RS = game:GetService("ReplicatedStorage")
local A = {}

--- Peças que cada aparelho desenha sozinho (tornado, destroços, ruínas, carga): precisam estar onde o cliente alcança.
A.EFEITOS = { "tornado", "nuvem_teto", "vaca", "destroco_chapa", "destroco_tabua", "destroco_telha", "ruina20", "ruina30", "ruina40", "ruina50", "item_galao", "item_pneu", "item_bateria", "item_balde", "boi_solto" }
for _, d in pairs(require(RS:WaitForChild("Shared").GenteDados).GENTE) do table.insert(A.EFEITOS, d.peca) end

function A.efeitos()
	if RS:FindFirstChild("Efeitos") then return end
	local Kit = require(script.Parent.Kit)
	local f = Instance.new("Folder")
	f.Name = "Efeitos"
	for _, k in ipairs(A.EFEITOS) do
		local m = Kit.molde(k)
		if m then
			m = m:Clone()
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false end
			end
			for _, p in ipairs(m:GetChildren()) do
				if p.Name == "Col" or p.Name == "Leve" or p.Name == "Chao" then p:Destroy() end
			end
			m.Name = k
			m.Parent = f
		end
	end
	f.Parent = RS
end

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
	A.efeitos()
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
