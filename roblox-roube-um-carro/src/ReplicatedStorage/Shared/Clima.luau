-- Clima por bioma (Story: ROUBE-V3-MAPA, luz/céu: ROUBE-BONITO-MAPA): cor/densidade da névoa (Atmosphere) e tinta (ColorCorrection) de cada faixa
-- do corredor, para cada zona ler diferente. PURO: o cliente (StarterPlayerScripts/ClimaBioma.client) aplica no
-- Lighting local; nunca toca Lighting.Technology. O corredor começa na origem do mundo (MapBuilder: CFrame.new()).
local Config = require(script.Parent.Config)
local Faixas = require(script.Parent.Faixas)

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local Clima = {}

-- ROUBE-BONITO-MAPA: além da névoa e da tinta, cada bioma tem hora do dia (hora; > 24 = depois da meia-noite, o
-- cliente usa hora % 24, e a mistura entre vizinhos passa pelo pôr do sol), brilho e exposição, luz ambiente
-- (ambiente/exterior), saturação/contraste, bloom, raios de sol e estrelas. Claros: grama, praia, doces, neve, deserto;
-- escuros com neon: lava (crepúsculo), cogumelos (anoitecer), cidade neon e espaço (noite). Névoa leve (não lava a cor).
local function clima(t)
	t.glare = t.glare or 0.25
	t.estrelas = t.estrelas or 3000
	return t
end

--- Fora do corredor (saguão, praça): os mesmos valores do MapBuilder.luz / build.py.
Clima.PADRAO = clima({ cor = rgb(190, 225, 255), decay = rgb(95, 160, 255), densidade = 0.24, haze = 0.8, tint = rgb(255, 255, 255),
	hora = 14, brilho = 2.2, exposicao = -0.15, ambiente = rgb(92, 92, 112), exterior = rgb(140, 140, 163),
	saturacao = 0.28, contraste = 0.12, bloom = 0.55, raios = 0.06 })
--- Por bioma (id de Config.CORREDOR.BIOMAS).
Clima.BIOMAS = {
	grama = clima({ cor = rgb(170, 230, 255), decay = rgb(90, 200, 150), densidade = 0.22, haze = 0.6, tint = rgb(255, 252, 236),
		hora = 14, brilho = 2.4, exposicao = -0.1, ambiente = rgb(100, 110, 90), exterior = rgb(150, 160, 130), saturacao = 0.35, contraste = 0.12, bloom = 0.5, raios = 0.08 }),
	praia = clima({ cor = rgb(150, 230, 255), decay = rgb(40, 180, 255), densidade = 0.2, haze = 0.4, tint = rgb(245, 255, 255),
		hora = 13, brilho = 2.6, exposicao = -0.15, ambiente = rgb(90, 110, 120), exterior = rgb(150, 170, 180), saturacao = 0.38, contraste = 0.1, bloom = 0.5, raios = 0.1 }),
	deserto = clima({ cor = rgb(255, 205, 150), decay = rgb(240, 140, 70), densidade = 0.28, haze = 1.6, tint = rgb(255, 238, 210),
		hora = 16.8, brilho = 2.4, exposicao = -0.1, ambiente = rgb(120, 95, 80), exterior = rgb(170, 140, 110), saturacao = 0.32, contraste = 0.14, bloom = 0.6, raios = 0.12 }),
	floresta = clima({ cor = rgb(170, 230, 190), decay = rgb(50, 150, 90), densidade = 0.28, haze = 1.2, tint = rgb(236, 255, 236),
		hora = 15.5, brilho = 2.0, exposicao = -0.05, ambiente = rgb(80, 105, 80), exterior = rgb(120, 150, 115), saturacao = 0.34, contraste = 0.13, bloom = 0.6, raios = 0.14 }),
	neve = clima({ cor = rgb(215, 238, 255), decay = rgb(120, 190, 255), densidade = 0.28, haze = 1.4, tint = rgb(240, 248, 255),
		hora = 11.5, brilho = 2.6, exposicao = -0.3, ambiente = rgb(120, 130, 160), exterior = rgb(170, 180, 210), saturacao = 0.2, contraste = 0.1, bloom = 0.5, raios = 0.08 }),
	lava = clima({ cor = rgb(255, 110, 70), decay = rgb(150, 30, 20), densidade = 0.34, haze = 1.8, glare = 0.4, tint = rgb(255, 215, 195),
		hora = 18.6, brilho = 1.2, exposicao = 0.1, ambiente = rgb(90, 40, 40), exterior = rgb(120, 60, 50), saturacao = 0.35, contraste = 0.18, bloom = 1.1, raios = 0.15, estrelas = 1500 }),
	neon = clima({ cor = rgb(130, 80, 220), decay = rgb(40, 20, 100), densidade = 0.3, haze = 1.0, tint = rgb(235, 220, 255),
		hora = 22, brilho = 0.9, exposicao = 0.2, ambiente = rgb(70, 55, 110), exterior = rgb(90, 70, 140), saturacao = 0.35, contraste = 0.16, bloom = 1.3, raios = 0 }),
	doces = clima({ cor = rgb(255, 205, 235), decay = rgb(255, 130, 200), densidade = 0.24, haze = 0.9, tint = rgb(255, 240, 248),
		hora = 14.5, brilho = 2.4, exposicao = -0.1, ambiente = rgb(120, 90, 110), exterior = rgb(180, 150, 170), saturacao = 0.38, contraste = 0.1, bloom = 0.6, raios = 0.08 }),
	cogumelos = clima({ cor = rgb(200, 150, 255), decay = rgb(110, 60, 200), densidade = 0.28, haze = 1.2, tint = rgb(245, 230, 255),
		hora = 19.3, brilho = 1.3, exposicao = 0.1, ambiente = rgb(90, 70, 120), exterior = rgb(120, 100, 160), saturacao = 0.35, contraste = 0.14, bloom = 1.0, raios = 0.05, estrelas = 2000 }),
	espaco = clima({ cor = rgb(70, 60, 160), decay = rgb(20, 10, 70), densidade = 0.22, haze = 0.3, tint = rgb(225, 225, 255),
		hora = 24, brilho = 0.7, exposicao = 0.25, ambiente = rgb(60, 60, 110), exterior = rgb(80, 80, 150), saturacao = 0.3, contraste = 0.15, bloom = 1.4, raios = 0, estrelas = 5000 }),
}
Clima.TRANSICAO = 10 -- studs de mistura antes da divisa de cada faixa
Clima.LARGURA = 70 -- |x| até onde a câmera ainda "está" no corredor (paredes incluídas)

--- Mistura a e b (t em [0, 1]) campo a campo (números e Color3). -> tabela nova.
function Clima.misturar(a, b, t: number)
	t = math.clamp(t, 0, 1)
	local r = {}
	for k, va in pairs(a) do
		local vb = b[k]
		if vb == nil then r[k] = va
		elseif type(va) == "number" then r[k] = va + (vb - va) * t
		else r[k] = va:Lerp(vb, t) end
	end
	return r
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
