-- NOITE SEM NATAL: noite de lua, névoa fria azul, estrelas, correção de cor e brilho das lâmpadas (Story: NOITE-FATIA).
-- O arquivo do lugar só define Technology = Future (build.py); TUDO o mais é escrito aqui. Barato no celular: sem
-- SunRays, Bloom moderado, uma Atmosphere.
local Ambiente = {}

Ambiente.LUZ = {
	-- NOITE-MEDO: noite mais escura (a lanterna importa mais)
	ClockTime = 0.2, Brightness = 0.85, ExposureCompensation = -0.1, GlobalShadows = true,
	Ambient = { 16, 18, 28 }, OutdoorAmbient = { 38, 44, 66 },
	EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.5, ShadowSoftness = 0.25,
}
Ambiente.ATMOSFERA = { Density = 0.48, Offset = 0.04, Haze = 1.9, Glare = 0, Color = { 104, 122, 160 }, Decay = { 36, 44, 72 } }
Ambiente.COR = { TintColor = { 212, 224, 255 }, Saturation = -0.22, Contrast = 0.16, Brightness = -0.02 }
Ambiente.BRILHO = { Intensity = 0.7, Size = 22, Threshold = 1.35 }

local function c3(t) return Color3.fromRGB(t[1], t[2], t[3]) end

function Ambiente.aplicar(L)
	L = L or game:GetService("Lighting")
	for k, v in pairs(Ambiente.LUZ) do
		local ok, err = pcall(function() L[k] = type(v) == "table" and c3(v) or v end)
		if not ok then warn("[Ambiente] " .. k .. ": " .. tostring(err)) end
	end
	local function filho(classe, nome)
		local o = L:FindFirstChild(nome) or Instance.new(classe)
		o.Name = nome
		o.Parent = L
		return o
	end
	local a = filho("Atmosphere", "NoiteAtmosfera")
	for k, v in pairs(Ambiente.ATMOSFERA) do a[k] = type(v) == "table" and c3(v) or v end
	local cc = filho("ColorCorrectionEffect", "NoiteCor")
	for k, v in pairs(Ambiente.COR) do cc[k] = type(v) == "table" and c3(v) or v end
	local b = filho("BloomEffect", "NoiteBrilho")
	for k, v in pairs(Ambiente.BRILHO) do b[k] = v end
	local ceu = filho("Sky", "NoiteCeu")
	ceu.StarCount = 2600
	ceu.MoonAngularSize = 13
	ceu.CelestialBodiesShown = true
	-- o cliente usa este efeito para a vinheta de perigo (Medo.client) e o "apagão" do fim do capítulo
	return { atmosfera = a, cor = cc, brilho = b, ceu = ceu }
end

return Ambiente
