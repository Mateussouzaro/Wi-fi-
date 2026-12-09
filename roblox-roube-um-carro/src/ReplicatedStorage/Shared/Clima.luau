-- Clima por bioma (Story: ROUBE-V3-MAPA): cor/densidade da névoa (Atmosphere) e tinta (ColorCorrection) de cada faixa
-- do corredor, para cada zona ler diferente. PURO: o cliente (StarterPlayerScripts/ClimaBioma.client) aplica no
-- Lighting local; nunca toca Lighting.Technology. O corredor começa na origem do mundo (MapBuilder: CFrame.new()).
local Config = require(script.Parent.Config)
local Faixas = require(script.Parent.Faixas)

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local Clima = {}

--- Fora do corredor (saguão, praça): os mesmos valores do MapBuilder.luz.
Clima.PADRAO = { cor = rgb(199, 225, 255), decay = rgb(110, 170, 255), densidade = 0.26, haze = 1.1, tint = rgb(255, 255, 255) }
--- Por bioma (id de Config.CORREDOR.BIOMAS).
Clima.BIOMAS = {
	grama = { cor = rgb(214, 242, 200), decay = rgb(120, 200, 110), densidade = 0.28, haze = 1.2, tint = rgb(255, 255, 246) },
	praia = { cor = rgb(200, 240, 255), decay = rgb(80, 200, 240), densidade = 0.25, haze = 1.0, tint = rgb(248, 255, 255) },
	deserto = { cor = rgb(255, 226, 172), decay = rgb(240, 170, 90), densidade = 0.32, haze = 2.0, tint = rgb(255, 246, 226) },
	floresta = { cor = rgb(190, 226, 190), decay = rgb(60, 140, 80), densidade = 0.36, haze = 1.6, tint = rgb(240, 255, 240) },
	neve = { cor = rgb(226, 240, 255), decay = rgb(150, 200, 255), densidade = 0.38, haze = 2.2, tint = rgb(240, 248, 255) },
	lava = { cor = rgb(255, 150, 110), decay = rgb(200, 60, 30), densidade = 0.40, haze = 2.0, tint = rgb(255, 226, 212) },
	neon = { cor = rgb(200, 150, 255), decay = rgb(120, 60, 200), densidade = 0.36, haze = 1.4, tint = rgb(240, 226, 255) },
	doces = { cor = rgb(255, 216, 236), decay = rgb(255, 140, 200), densidade = 0.32, haze = 1.6, tint = rgb(255, 240, 248) },
	cogumelos = { cor = rgb(220, 190, 255), decay = rgb(150, 100, 220), densidade = 0.34, haze = 1.6, tint = rgb(246, 236, 255) },
	espaco = { cor = rgb(120, 110, 200), decay = rgb(40, 30, 110), densidade = 0.30, haze = 0.6, tint = rgb(230, 230, 255) },
}
Clima.TRANSICAO = 10 -- studs de mistura antes da divisa de cada faixa
Clima.LARGURA = 70 -- |x| até onde a câmera ainda "está" no corredor (paredes incluídas)

--- Mistura a e b (t em [0, 1]) campo a campo. -> tabela nova.
function Clima.misturar(a, b, t: number)
	t = math.clamp(t, 0, 1)
	return {
		cor = a.cor:Lerp(b.cor, t), decay = a.decay:Lerp(b.decay, t), tint = a.tint:Lerp(b.tint, t),
		densidade = a.densidade + (b.densidade - a.densidade) * t, haze = a.haze + (b.haze - a.haze) * t,
	}
end

--- Clima alvo na posição (mundo = local do corredor). Mistura com a faixa seguinte nos últimos TRANSICAO studs e com o
--- PADRAO antes da linha e depois do fim.
function Clima.alvo(pos: Vector3)
	local C = Config.CORREDOR
	if math.abs(pos.X) > Clima.LARGURA then return Clima.misturar(Clima.PADRAO, Clima.PADRAO, 0) end
	local z = pos.Z
	if z < C.Z0 then
		return Clima.misturar(Clima.PADRAO, Clima.BIOMAS[Faixas.bioma(1).id], 1 - math.clamp((C.Z0 - z) / Clima.TRANSICAO, 0, 1))
	end
	local f = Faixas.faixaDoZ(z) or C.FAIXAS
	local atual = Clima.BIOMAS[Faixas.bioma(f).id] or Clima.PADRAO
	local _, z1 = Faixas.intervaloZ(f)
	if f < C.FAIXAS and z > z1 - Clima.TRANSICAO then
		local prox = Clima.BIOMAS[Faixas.bioma(f + 1).id] or Clima.PADRAO
		return Clima.misturar(atual, prox, (z - (z1 - Clima.TRANSICAO)) / Clima.TRANSICAO * 0.5)
	end
	return Clima.misturar(atual, atual, 0)
end

return Clima
