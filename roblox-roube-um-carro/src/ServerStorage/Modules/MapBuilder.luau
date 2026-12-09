-- Mapa do Roube um Carro (etapa B; design/plan.md §4-B, design/art-direction.md "Mapa", "Luz", "Materiais e formas").
-- CONTRATO CONGELADO: MapBuilder.build(pai) -> MapHandle; Esteira e Main.server (C) só usam isto.
-- MapHandle = {
--   model: Model
--   esteira: { inicio: CFrame, fim: CFrame, comprimento: number }   -- carros andam de inicio a fim (Config.ESTEIRA)
--   garagens: { GarageHandle }                                       -- 8, de GarageBuilder.build
--   areas: { [nome] = BasePart }   -- "secreta", "concessionaria", "evento", ...; caixas invisíveis
--   proibidas: { BasePart }        -- ladrão carregando que entra aqui perde o carro (Roubo.impedido "area")
--   spawn: CFrame
-- }
-- Layout (vista de cima, studs; chão 520 × 520, topo do chão em y = 0):
--   avenida N-S em x = 0: esteira x ±8,5 (z -150..150; nasce no portal em +z e some no túnel em -z),
--   pistas x ±8,5..±20, calçadas x ±20..±30; garagens em x = ±110, z = -165 + 110k (vãos de 20 = ruas transversais);
--   praça do nascimento em z ≈ -215 (raio livre 15); concessionária e área secreta no fim +z;
--   atrás das garagens: oeste = praça dos eventos, prédios, estacionamento; leste = loja de upgrades, oficina, parque.
-- Áreas (caixas invisíveis em areas): concessionaria, secreta, evento, estacionamento, oficina, loja, praca.
-- Proibidas: concessionaria, secreta, praca. A porta da área secreta é o Model "AreaSecreta" > Part "PortaSecreta"
-- (atributo "Trancada" = true; C abre no evento). Pontos para malhas futuras: Attachments "Malha_*".
-- Luz: Atmosphere, Sky, Clouds, Bloom, ColorCorrection. A tecnologia de luz fica só no place.rbxlx (build.py; plan-v2 §1.4).
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local GarageBuilder = require(script.Parent.GarageBuilder)

local MapBuilder = {}

MapBuilder.LAYOUT = {
	CHAO = 520, GARAGEM_X = 110, GARAGEM_Z0 = -165, GARAGEM_PASSO = 110,
	AVENIDA_X = 20, CALCADA_X = 30, ESTEIRA_X = 8.5, TOPO_ESTEIRA = 1.3,
	SPAWN = Vector3.new(0, 3, -215), PRACA_RAIO = 32,
	RUAS_Z = { -110, 0, 110 }, -- ruas transversais (vãos entre garagens) e faixas de pedestre
}
local LY = MapBuilder.LAYOUT
local peca, poste, texto = GarageBuilder.peca, GarageBuilder.poste, GarageBuilder.texto
local M = Enum.Material
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local BRANCO, ESCURO, CALCADA = rgb(245, 245, 250), rgb(40, 42, 55), rgb(225, 215, 195)
local ASFALTO = rgb(70, 72, 85)
local PISO_PRACA = rgb(168, 156, 140) -- G3: praça mais escura que a CALCADA (não fica branca no sol do Future)
local PASTEIS = { rgb(255, 140, 120), rgb(255, 200, 90), rgb(120, 200, 255), rgb(180, 140, 255), rgb(120, 230, 180) }
local VIDROS = { rgb(110, 185, 245), rgb(150, 215, 255), rgb(120, 220, 210), rgb(170, 160, 255), rgb(255, 170, 150) }
local CORES_CARRO = { rgb(255, 80, 80), rgb(60, 180, 255), rgb(255, 220, 50), rgb(90, 210, 90), rgb(255, 110, 200), rgb(245, 245, 250), rgb(140, 100, 255) }
local function at(x, y, z) return CFrame.new(x, y, z) end
local function hash(i: number): number -- 0..1 determinístico (mesmo mapa em todo servidor)
	local s = math.sin(i * 12.9898 + 78.233) * 43758.5453
	return s - math.floor(s)
end

--- Frame da garagem i (1..8): 4 de cada lado da avenida, entrada virada para a avenida.
function MapBuilder.frameGaragem(i: number): CFrame
	local lado = i <= 4 and -1 or 1
	local z = LY.GARAGEM_Z0 + LY.GARAGEM_PASSO * ((i - 1) % 4)
	return CFrame.lookAt(Vector3.new(lado * LY.GARAGEM_X, 0, z), Vector3.new(0, 0, z))
end

-- ------------------------------------------------------------------ peças de cenário
local function arvore(pai, x, z, k, n)
	k = k or 1
	local base = at(x, 0, z)
	poste(pai, "Tronco", base, 6 * k, 1.4 * k, rgb(130, 90, 60), M.Wood)
	local verde = ({ rgb(60, 170, 80), rgb(90, 200, 90), rgb(110, 210, 90) })[(n or 0) % 3 + 1]
	peca(pai, "Copa", Vector3.new(10, 9, 10) * k, base * at(0, 9 * k, 0), verde, M.Grass, { forma = "Ball" })
	peca(pai, "Copa", Vector3.new(6.5, 6, 6.5) * k, base * at(1.8 * k, 12.5 * k, 1 * k), verde:Lerp(rgb(255, 255, 200), 0.18), M.Grass, { forma = "Ball" })
end

local function posteLuz(pai, x, z, ladoBraco, comLuz)
	local base = at(x, 0, z)
	poste(pai, "Poste", base, 14, 0.8, ESCURO, M.Metal)
	peca(pai, "Braco", Vector3.new(5, 0.5, 0.5), base * at(ladoBraco * 2.2, 14, 0), ESCURO, M.Metal)
	local l = peca(pai, "Lampada", Vector3.new(2.6, 0.8, 1.6), base * at(ladoBraco * 4.4, 13.6, 0), rgb(255, 244, 200), M.Neon, { sombra = false })
	if comLuz then
		local pl = Instance.new("PointLight")
		pl.Range, pl.Brightness, pl.Color = 26, 1, rgb(255, 230, 180)
		pl.Parent = l
	end
end

local function banco(pai, cf)
	peca(pai, "Assento", Vector3.new(6, 0.5, 2), cf * at(0, 1.6, 0), rgb(200, 120, 70), M.Wood)
	peca(pai, "Encosto", Vector3.new(6, 1.6, 0.4), cf * at(0, 2.6, 0.9), rgb(200, 120, 70), M.Wood)
	for _, sx in ipairs({ -2.4, 2.4 }) do peca(pai, "Pe", Vector3.new(0.4, 1.4, 1.8), cf * at(sx, 0.7, 0), ESCURO, M.Metal) end
end

local function canteiro(pai, cf, comp, n)
	peca(pai, "Canteiro", Vector3.new(comp, 1, 3.5), cf * at(0, 0.5, 0), rgb(150, 110, 80), M.SmoothPlastic)
	local flores = { rgb(255, 110, 150), rgb(255, 220, 60), rgb(180, 120, 255), rgb(255, 255, 255) }
	local q = math.max(2, math.floor(comp / 3.5))
	for f = 1, q do
		peca(pai, "Flor", Vector3.new(2.2, 2.2, 2.2), cf * at(-comp / 2 + (f - 0.5) * comp / q, 1.4, 0), flores[(f + (n or 0)) % 4 + 1], M.SmoothPlastic, { forma = "Ball", sombra = false })
	end
end

--- Placa em poste(s): o texto fica na face Front, virada para `olhar`.
local function placa(pai, nome, pos: Vector3, olhar: Vector3, txt, larg, alt, cor, corTxt, altura)
	altura = altura or 8
	local cf = CFrame.lookAt(pos, Vector3.new(olhar.X, pos.Y, olhar.Z))
	for _, sx in ipairs({ -1, 1 }) do poste(pai, "PostePlaca", cf * at(sx * (larg / 2 - 0.6), 0, 0.3), altura, 0.6, ESCURO, M.Metal) end
	local b = peca(pai, nome, Vector3.new(larg, alt, 0.5), cf * at(0, altura + alt / 2 - 0.5, 0), cor, M.SmoothPlastic)
	texto(b, txt, corTxt or BRANCO)
	return b
end

local function carroDecor(pai, cf, cor)
	local c = Instance.new("Model")
	c.Name = "CarroEnfeite"
	peca(c, "Corpo", Vector3.new(6, 2, 12), cf * at(0, 2, 0), cor, M.SmoothPlastic, { rf = 0.1 })
	peca(c, "Cabine", Vector3.new(5.2, 1.8, 6), cf * at(0, 3.9, 0.8), rgb(60, 80, 110), M.Glass, { rf = 0.2 })
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -3.8, 3.8 }) do
			peca(c, "Roda", Vector3.new(1.2, 2.6, 2.6), cf * at(sx * 3, 1.3, sz), rgb(30, 30, 36), M.SmoothPlastic, { forma = "Cyl" })
		end
		peca(c, "Farol", Vector3.new(1.2, 0.8, 0.3), cf * at(sx * 2, 2.3, -6.05), rgb(255, 250, 220), M.Neon, { sombra = false })
	end
	c.Parent = pai
	return c
end

--- Prédio de vidro (corpo Glass opaco e brilhante, faixas brancas nos andares, coroa neon opcional).
local function predio(pai, n, cx, cz, w, d, h, longe)
	local p = Instance.new("Model")
	p.Name = "Predio"
	local vidro = VIDROS[n % #VIDROS + 1]
	local base = peca(p, "Base", Vector3.new(w + 3, 4, d + 3), at(cx, 2, cz), PASTEIS[(n + 2) % #PASTEIS + 1], M.SmoothPlastic, { col = true })
	peca(p, "Corpo", Vector3.new(w, h, d), at(cx, 4 + h / 2, cz), vidro, M.Glass, { col = true, rf = 0.3 })
	local passo = longe and 14 or 8
	local nf = math.min(math.floor(h / passo), longe and 6 or 12)
	for f = 1, nf do
		peca(p, "Andar", Vector3.new(w + 0.4, 0.8, d + 0.4), at(cx, 4 + f * h / (nf + 1), cz), BRANCO, M.SmoothPlastic, { sombra = false })
	end
	if not longe then
		for _, sx in ipairs({ -1, 1 }) do
			peca(p, "Coluna", Vector3.new(1.2, h, 1.2), at(cx + sx * w / 2, 4 + h / 2, cz - d / 2), BRANCO, M.SmoothPlastic, { sombra = false })
			peca(p, "Coluna", Vector3.new(1.2, h, 1.2), at(cx + sx * w / 2, 4 + h / 2, cz + d / 2), BRANCO, M.SmoothPlastic, { sombra = false })
		end
	end
	local topo = peca(p, "Topo", Vector3.new(w + 1.5, 2, d + 1.5), at(cx, 5 + h, cz), BRANCO, M.SmoothPlastic)
	if n % 2 == 0 then
		peca(p, "Coroa", Vector3.new(w + 1.7, 0.6, d + 1.7), at(cx, 5.6 + h, cz), PASTEIS[n % #PASTEIS + 1], M.Neon, { sombra = false })
	end
	if n % 3 == 0 then
		peca(p, "CasaMaquinas", Vector3.new(w * 0.4, 4, d * 0.4), at(cx, 8 + h, cz), rgb(200, 205, 215), M.SmoothPlastic)
		poste(p, "Antena", at(cx + w * 0.15, 10 + h, cz), 10, 0.5, rgb(220, 220, 230), M.Metal)
	end
	local a = Instance.new("Attachment")
	a.Name = "Malha_Predio"
	a.Parent = topo
	p.Parent = pai
	return p
end

local function areaCaixa(pai, nome, x0, x1, z0, z1)
	local a = peca(pai, "Area_" .. nome, Vector3.new(x1 - x0, 30, z1 - z0), at((x0 + x1) / 2, 15, (z0 + z1) / 2), rgb(255, 0, 255), M.SmoothPlastic, { t = 1 })
	a.CanQuery = false
	return a
end

-- ------------------------------------------------------------------ luz
function MapBuilder.luz()
	local Lighting = game:GetService("Lighting")
	-- ROUBE-BONITO-MAPA: os mesmos números do build.py (Future, sombras macias, cores saturadas sem lavar). O cliente
	-- (ClimaBioma) muda hora, ambiente, névoa e tinta por bioma só no Lighting local. Technology só no arquivo do lugar.
	Lighting.ClockTime = 14
	Lighting.GeographicLatitude = 23
	Lighting.Brightness = 2.2
	Lighting.ExposureCompensation = -0.15
	Lighting.ShadowSoftness = 0.25
	Lighting.OutdoorAmbient = rgb(140, 140, 163)
	Lighting.Ambient = rgb(92, 92, 112)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	local function filho(classe, nome, ajustar)
		if Lighting:FindFirstChild(nome) then return end
		local o = Instance.new(classe)
		o.Name = nome
		ajustar(o)
		o.Parent = Lighting
	end
	filho("Atmosphere", "RoubeAtmosfera", function(atm)
		atm.Density, atm.Offset, atm.Glare, atm.Haze = 0.24, 0.12, 0.25, 0.8
		atm.Color, atm.Decay = rgb(190, 225, 255), rgb(95, 160, 255)
	end)
	filho("Sky", "RoubeCeu", function(sky)
		sky.SunAngularSize, sky.MoonAngularSize, sky.CelestialBodiesShown, sky.StarCount = 11, 11, true, 3000
	end)
	filho("BloomEffect", "RoubeBloom", function(b) b.Intensity, b.Threshold, b.Size = 0.55, 1.25, 28 end)
	filho("SunRaysEffect", "RoubeRaios", function(r) r.Intensity, r.Spread = 0.06, 0.55 end)
	filho("ColorCorrectionEffect", "RoubeCor", function(cc) cc.Saturation, cc.Contrast, cc.Brightness = 0.28, 0.12, 0 end)
	filho("DepthOfFieldEffect", "RoubeFoco", function(d)
		d.Enabled = false -- o cliente liga só sem toque (PC); no celular fica desligado
		d.FarIntensity, d.FocusDistance, d.InFocusRadius, d.NearIntensity = 0.12, 120, 90, 0
	end)
	local terreno = workspace:FindFirstChildOfClass("Terrain")
	if terreno and not terreno:FindFirstChild("RoubeNuvens") then
		local nv = Instance.new("Clouds")
		nv.Name = "RoubeNuvens"
		nv.Cover, nv.Density, nv.Color = 0.55, 0.6, rgb(255, 255, 255)
		nv.Parent = terreno
	end
end

-- ------------------------------------------------------------------ avenida e esteira
local function montarAvenida(m)
	local f = Instance.new("Folder")
	f.Name = "Avenida"
	f.Parent = m
	local z0, z1 = -186, 214
	local zc, zl = (z0 + z1) / 2, z1 - z0
	peca(f, "Asfalto", Vector3.new(LY.AVENIDA_X * 2, 0.2, zl), at(0, 0.1, zc), ASFALTO, M.SmoothPlastic, { col = true, rf = 0.06 })
	for _, sx in ipairs({ -1, 1 }) do
		local xc = sx * (LY.AVENIDA_X + LY.CALCADA_X) / 2
		peca(f, "Calcada", Vector3.new(LY.CALCADA_X - LY.AVENIDA_X, 0.5, zl), at(xc, 0.25, zc), CALCADA, M.SmoothPlastic, { col = true })
		peca(f, "MeioFio", Vector3.new(0.8, 0.6, zl), at(sx * (LY.AVENIDA_X + 0.4), 0.3, zc), BRANCO, M.SmoothPlastic, { col = true })
		peca(f, "FaixaBranca", Vector3.new(0.4, 0.05, zl), at(sx * (LY.AVENIDA_X - 1), 0.22, zc), BRANCO, M.SmoothPlastic, { sombra = false })
		peca(f, "FaixaAmarela", Vector3.new(0.4, 0.05, zl), at(sx * (LY.ESTEIRA_X + 1.2), 0.22, zc), rgb(255, 210, 60), M.SmoothPlastic, { sombra = false })
		-- tracejado no meio de cada pista e setas de sentido
		for k = 0, math.floor(zl / 16) - 1 do
			local z = z0 + 8 + k * 16
			local perto = false
			for _, rz in ipairs(LY.RUAS_Z) do if math.abs(z - rz) < 8 then perto = true end end
			if not perto then peca(f, "Tracejado", Vector3.new(0.35, 0.05, 6), at(sx * 14.5, 0.22, z), BRANCO, M.SmoothPlastic, { sombra = false }) end
		end
		-- postes da calçada
		for k = 0, 9 do
			posteLuz(f, sx * 27.5, -175 + k * 42, -sx, k % 2 == 0)
		end
	end
	-- faixas de pedestre e placas de rua nas ruas transversais
	local nomesRua = { "Rua Turbo", "Rua Nitro", "Rua Pistão" }
	for i, rz in ipairs(LY.RUAS_Z) do
		for _, sx in ipairs({ -1, 1 }) do
			for k = 0, 3 do
				peca(f, "Zebra", Vector3.new(1.6, 0.06, 9), at(sx * (LY.ESTEIRA_X + 2.4 + k * 2.8), 0.24, rz), BRANCO, M.SmoothPlastic, { sombra = false })
			end
			placa(f, "PlacaRua", Vector3.new(sx * 24, 0.5, rz + 7), Vector3.new(sx * 24, 0.5, rz + 20), nomesRua[i], 9, 2.2, rgb(40, 140, 80), BRANCO, 7)
		end
	end
	placa(f, "PlacaAvenida", Vector3.new(-25, 0.5, -178), Vector3.new(-25, 0.5, -200), "Av. das Garagens", 12, 2.4, rgb(40, 110, 200), BRANCO, 7)
end

local function montarEsteira(m)
	local f = Instance.new("Model")
	f.Name = "Esteira"
	f.Parent = m
	local L = Config.ESTEIRA.COMPRIMENTO
	local z0, z1 = -L / 2, L / 2
	local EX = LY.ESTEIRA_X
	peca(f, "Base", Vector3.new(EX * 2, 0.9, L + 4), at(0, 0.45, 0), rgb(60, 62, 78), M.Metal, { col = true })
	local cinta = peca(f, "Cinta", Vector3.new(12, 0.4, L), at(0, LY.TOPO_ESTEIRA - 0.2, 0), rgb(45, 46, 60), M.SmoothPlastic, { col = true, rf = 0.04 })
	cinta.CanTouch = true
	for z = z0 + 2, z1 - 2, 4 do
		peca(f, "Rolo", Vector3.new(15, 0.9, 0.9), at(0, 0.95, z), rgb(190, 195, 210), M.Metal, { forma = "Cyl", sombra = false })
	end
	for z = z0 + 10, z1 - 10, 15 do -- setas de sentido (do portal para o túnel = -z)
		for _, sx in ipairs({ -1, 1 }) do
			peca(f, "Seta", Vector3.new(4, 0.08, 1.2), at(sx * 1.6, LY.TOPO_ESTEIRA + 0.02, z) * CFrame.Angles(0, sx * math.rad(-35), 0), rgb(255, 210, 60), M.SmoothPlastic, { sombra = false })
		end
	end
	-- trilhos laterais com neon (abertos nas faixas de pedestre)
	local cortes = { z0 }
	for _, rz in ipairs(LY.RUAS_Z) do table.insert(cortes, rz - 5) table.insert(cortes, rz + 5) end
	table.insert(cortes, z1)
	for k = 1, #cortes, 2 do
		local a, b = cortes[k], cortes[k + 1]
		for _, sx in ipairs({ -1, 1 }) do
			peca(f, "Trilho", Vector3.new(1, 1.5, b - a), at(sx * (EX - 0.5), 1.65, (a + b) / 2), rgb(200, 205, 220), M.Metal, { col = true })
			peca(f, "TrilhoNeon", Vector3.new(0.6, 0.3, b - a), at(sx * (EX - 0.5), 2.55, (a + b) / 2), sx < 0 and rgb(60, 220, 255) or rgb(255, 110, 200), M.Neon, { sombra = false })
		end
	end
	-- arcos
	local coresArco = { rgb(60, 220, 255), rgb(255, 110, 200), rgb(255, 210, 60) }
	local frases = { "COMPRE AQUI!", "ESTEIRA DE CARROS", "RAROS PASSAM RÁPIDO!", "COMPRE AQUI!" }
	for k, z in ipairs({ -135, -55, 55, 135 }) do
		for _, sx in ipairs({ -1, 1 }) do poste(f, "PilarArco", at(sx * 18.5, 0, z), 17, 1.8, BRANCO, M.SmoothPlastic, { col = true }) end
		peca(f, "Viga", Vector3.new(38.6, 1.8, 1.8), at(0, 17, z), BRANCO, M.SmoothPlastic)
		peca(f, "ArcoNeon", Vector3.new(35, 0.5, 0.8), at(0, 15.9, z), coresArco[k % 3 + 1], M.Neon, { sombra = false })
		local pl = peca(f, "PlacaArco", Vector3.new(18, 3.4, 0.6), at(0, 19.6, z), rgb(30, 34, 50), M.SmoothPlastic)
		texto(pl, frases[k], coresArco[k % 3 + 1], "Front")
		texto(pl, frases[k], coresArco[k % 3 + 1], "Back", "GuiTras")
	end
	-- portal de nascimento (z1): pilares, viga, letreiro, luzes piscantes, cortina escura
	local pz = z1 + 2
	local pilares = {}
	for _, sx in ipairs({ -1, 1 }) do
		pilares[#pilares + 1] = peca(f, "PilarPortal", Vector3.new(5, 24, 5), at(sx * 13.5, 12, pz), rgb(230, 50, 60), M.SmoothPlastic, { col = true })
		peca(f, "PortalNeon", Vector3.new(0.6, 21, 0.6), at(sx * 10.7, 10.5, pz - 2.4), rgb(255, 210, 60), M.Neon, { sombra = false })
		for k = 0, 6 do
			peca(f, "Lampada", Vector3.new(1.2, 1.2, 1.2), at(sx * 13.5, 2.5 + k * 3, pz - 2.7), k % 2 == 0 and rgb(255, 230, 90) or BRANCO, M.Neon, { forma = "Ball", sombra = false })
		end
	end
	peca(f, "VigaPortal", Vector3.new(32, 6, 6), at(0, 27, pz), rgb(230, 50, 60), M.SmoothPlastic)
	peca(f, "PortalNeonTopo", Vector3.new(21.6, 0.6, 0.6), at(0, 21.3, pz - 2.4), rgb(255, 210, 60), M.Neon, { sombra = false })
	for k = -5, 5 do
		peca(f, "Lampada", Vector3.new(1.2, 1.2, 1.2), at(k * 2.8, 23.6, pz - 3.1), k % 2 == 0 and rgb(255, 230, 90) or BRANCO, M.Neon, { forma = "Ball", sombra = false })
	end
	local lp = peca(f, "LetreiroPortal", Vector3.new(28, 4.6, 0.5), at(0, 27.3, pz - 3.2), rgb(255, 210, 60), M.SmoothPlastic)
	texto(lp, "NOVOS CARROS!", rgb(200, 30, 40))
	peca(f, "Cortina", Vector3.new(21, 21, 0.4), at(0, 11, pz + 1.5), rgb(25, 25, 40), M.SmoothPlastic)
	for _, p in ipairs(pilares) do
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 24, 1.5, rgb(255, 220, 120)
		l.Parent = p
	end
	local a = Instance.new("Attachment")
	a.Name = "Malha_Portal"
	a.Parent = f:FindFirstChild("VigaPortal")
	-- túnel do fim (z0): paredes, teto, fundo escuro, faixa zebrada, luzes vermelhas
	local tz = z0 - 7
	for _, sx in ipairs({ -1, 1 }) do
		peca(f, "TunelParede", Vector3.new(3, 12, 14), at(sx * 11, 6, tz), rgb(120, 125, 145), M.Concrete, { col = true })
		peca(f, "LuzFim", Vector3.new(1.4, 1.4, 1.4), at(sx * 11, 12.8, z0 + 0.2), rgb(255, 60, 70), M.Neon, { forma = "Ball", sombra = false })
	end
	peca(f, "TunelTeto", Vector3.new(25, 2.4, 14), at(0, 13.2, tz), rgb(120, 125, 145), M.Concrete, { col = true })
	peca(f, "TunelFundo", Vector3.new(19, 12, 1), at(0, 6, tz - 6.5), rgb(15, 15, 25), M.SmoothPlastic, { col = true })
	for k = -6, 6 do
		peca(f, "Zebrado", Vector3.new(1.9, 2.2, 0.3), at(k * 1.92, 13.2, z0 + 0.1), k % 2 == 0 and rgb(255, 210, 60) or ESCURO, M.SmoothPlastic, { sombra = false })
	end
	local pf = peca(f, "PlacaFim", Vector3.new(16, 3, 0.4), at(0, 16.4, z0 - 0.3), ESCURO, M.SmoothPlastic)
	texto(pf, "FIM DA ESTEIRA", rgb(255, 90, 90))
	local pt = peca(f, "PlacaTunelTras", Vector3.new(22, 4, 0.4), at(0, 8, tz - 7.2), rgb(40, 110, 200), M.SmoothPlastic)
	texto(pt, "⬆ ESTEIRA DE CARROS ⬆", BRANCO, "Back")
	return {
		inicio = CFrame.lookAt(Vector3.new(0, LY.TOPO_ESTEIRA, z1), Vector3.new(0, LY.TOPO_ESTEIRA, z0)),
		fim = CFrame.lookAt(Vector3.new(0, LY.TOPO_ESTEIRA, z0), Vector3.new(0, LY.TOPO_ESTEIRA, z0 - 1)),
		comprimento = L,
	}
end

-- ------------------------------------------------------------------ praça do nascimento
local function montarPraca(m)
	local f = Instance.new("Model")
	f.Name = "Praca"
	f.Parent = m
	local c = LY.SPAWN
	local R = LY.PRACA_RAIO
	peca(f, "PisoPraca", Vector3.new(124, 0.3, 74), at(0, 0.15, -222), CALCADA, M.SmoothPlastic, { col = true })
	peca(f, "Disco", Vector3.new(0.2, R * 2, R * 2), at(c.X, 0.35, c.Z) * CFrame.Angles(0, 0, math.pi / 2), rgb(250, 235, 210), M.SmoothPlastic, { forma = "Cyl", col = true })
	peca(f, "Anel", Vector3.new(0.24, R * 2 - 6, R * 2 - 6), at(c.X, 0.37, c.Z) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 140, 120), M.SmoothPlastic, { forma = "Cyl", sombra = false })
	peca(f, "Miolo", Vector3.new(0.28, R * 2 - 9, R * 2 - 9), at(c.X, 0.39, c.Z) * CFrame.Angles(0, 0, math.pi / 2), rgb(250, 235, 210), M.SmoothPlastic, { forma = "Cyl", sombra = false })
	local sp = Instance.new("SpawnLocation")
	sp.Name = "Nascimento"
	sp.Size, sp.CFrame = Vector3.new(10, 0.4, 10), at(c.X, 0.6, c.Z)
	sp.Anchored, sp.Neutral, sp.Duration = true, true, 0
	sp.Color, sp.Material = rgb(255, 210, 60), M.SmoothPlastic
	sp.Parent = f
	-- anel de canteiros, bancos e postes fora do raio livre
	for k = 0, 7 do
		local ang = math.rad(22.5 + k * 45)
		local x, z = c.X + math.cos(ang) * 26, c.Z + math.sin(ang) * 26
		if z < c.Z - 2 or math.abs(x) > 12 then -- deixa o caminho para a avenida (+z) aberto
			local cf = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(c.X, 0, c.Z))
			if k % 2 == 0 then canteiro(f, cf, 10, k) else banco(f, cf * CFrame.Angles(0, math.pi, 0)) end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		posteLuz(f, sx * 40, -200, -sx, true)
		posteLuz(f, sx * 40, -244, -sx, false)
		for k = 0, 2 do arvore(f, sx * (50 + k * 4), -255 + k * 14, 1, k) end
	end
	-- arco de boas-vindas atrás do nascimento
	for _, sx in ipairs({ -1, 1 }) do poste(f, "PilarBemVindo", at(sx * 22, 0, -254), 16, 2.4, rgb(255, 140, 120), M.SmoothPlastic, { col = true }) end
	local bv = peca(f, "BemVindo", Vector3.new(48, 6, 1.2), at(0, 17, -254), rgb(255, 200, 90), M.SmoothPlastic)
	texto(bv, "BEM-VINDO AO ROUBE UM CARRO!", rgb(200, 40, 60), "Back")
	texto(bv, "VOLTE SEMPRE!", rgb(200, 40, 60), "Front", "GuiFrente")
	peca(f, "BemVindoNeon", Vector3.new(50, 0.6, 1.4), at(0, 13.8, -254), rgb(255, 110, 200), M.Neon, { sombra = false })
	placa(f, "PlacaOeste", Vector3.new(-34, 0.3, -206), Vector3.new(-34, 0.3, -230), "GARAGENS 1-4", 11, 2.6, rgb(40, 110, 200), BRANCO, 6)
	placa(f, "PlacaLeste", Vector3.new(34, 0.3, -206), Vector3.new(34, 0.3, -230), "GARAGENS 5-8", 11, 2.6, rgb(40, 110, 200), BRANCO, 6)
end

-- ------------------------------------------------------------------ concessionária (fim +z)
local function montarConcessionaria(m)
	local f = Instance.new("Model")
	f.Name = "Concessionaria"
	f.Parent = m
	local z0, z1 = 220, 258
	local zc = (z0 + z1) / 2
	peca(f, "Patio", Vector3.new(124, 0.3, 12), at(0, 0.15, 214), CALCADA, M.SmoothPlastic, { col = true })
	peca(f, "Piso", Vector3.new(112, 1, z1 - z0), at(0, 0.5, zc), rgb(250, 250, 255), M.SmoothPlastic, { col = true, rf = 0.12 })
	peca(f, "Fundo", Vector3.new(112, 17, 1), at(0, 9.5, z1 - 0.5), BRANCO, M.SmoothPlastic, { col = true })
	for _, sx in ipairs({ -1, 1 }) do
		peca(f, "Lado", Vector3.new(1, 17, z1 - z0), at(sx * 55.5, 9.5, zc), BRANCO, M.SmoothPlastic, { col = true })
	end
	peca(f, "Vidraca", Vector3.new(110, 15, 0.4), at(0, 8.5, z0 + 0.5), rgb(170, 220, 255), M.Glass, { col = true, t = 0.35, rf = 0.25 })
	for k = -4, 4 do peca(f, "Montante", Vector3.new(0.8, 15, 0.8), at(k * 12.2, 8.5, z0 + 0.3), BRANCO, M.SmoothPlastic) end
	-- telhado vermelho com marquise inclinada e colunas
	peca(f, "Telhado", Vector3.new(116, 1.6, z1 - z0 + 2), at(0, 18.8, zc), rgb(225, 45, 55), M.SmoothPlastic)
	peca(f, "Marquise", Vector3.new(116, 3, 10), at(0, 19.1, z0 - 4), rgb(225, 45, 55), M.SmoothPlastic, { forma = "Cunha" })
	peca(f, "Fascia", Vector3.new(116.4, 3, 1), at(0, 18.6, z0 - 9.2), rgb(225, 45, 55), M.SmoothPlastic)
	peca(f, "Beiral", Vector3.new(116.6, 0.5, 1.2), at(0, 17.2, z0 - 9.2), BRANCO, M.Neon, { sombra = false })
	for _, x in ipairs({ -50, -25, 25, 50 }) do poste(f, "Coluna", at(x, 0, z0 - 7.5), 17.6, 1.6, BRANCO, M.SmoothPlastic, { col = true }) end
	local letreiro = peca(f, "Letreiro", Vector3.new(64, 7, 1), at(0, 25, z0 + 2), BRANCO, M.SmoothPlastic)
	texto(letreiro, "CONCESSIONÁRIA", rgb(220, 40, 50))
	peca(f, "LetreiroNeon", Vector3.new(66, 8.4, 0.6), at(0, 25, z0 + 2.8), rgb(255, 210, 60), M.Neon, { sombra = false })
	local a = Instance.new("Attachment")
	a.Name = "Malha_Concessionaria"
	a.Parent = letreiro
	-- carros em plataformas giratórias e spots
	for k, x in ipairs({ -32, 0, 32 }) do
		peca(f, "Plataforma", Vector3.new(1, 18, 18), at(x, 1.5, 240) * CFrame.Angles(0, 0, math.pi / 2), rgb(230, 230, 240), M.SmoothPlastic, { forma = "Cyl", col = true, rf = 0.1 })
		peca(f, "PlataformaNeon", Vector3.new(0.4, 18.6, 18.6), at(x, 1.3, 240) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 210, 60), M.Neon, { forma = "Cyl", sombra = false })
		carroDecor(f, at(x, 2, 240) * CFrame.Angles(0, math.rad(200 + k * 25), 0), CORES_CARRO[k + 1])
	end
	-- bandeiras
	for k, x in ipairs({ -58, -46, 46, 58 }) do
		poste(f, "Mastro", at(x, 0, 212), 20, 0.5, BRANCO, M.Metal)
		peca(f, "Bandeira", Vector3.new(5, 3, 0.2), at(x + 2.7, 18, 212), k % 2 == 0 and rgb(255, 210, 60) or rgb(225, 45, 55), M.SmoothPlastic)
	end
	canteiro(f, at(-40, 0, 208), 18, 1)
	canteiro(f, at(40, 0, 208), 18, 2)
end

-- ------------------------------------------------------------------ área secreta (canto +z oeste)
-- Hangar tecnológico escuro (acabamento ROUBE-F1, item 1): arco de chapas com nervuras neon ciano, porta de cofre
-- redonda ("PortaSecreta", Cylinder; peças "PortaDetalhe" andam junto, o cliente UI/PortaSecreta anima a abertura para
-- quem tem SecretaLiberada), névoa e brilhos (ParticleEmitter), 3 pedestais com holofote (pasta "Pedestais") e "???".
MapBuilder.SECRETA = { X0 = -252, X1 = -183, Z0 = 204, Z1 = 257, HX0 = -250, HX1 = -198, HZ0 = 210, HZ1 = 250, PAREDE = 12,
	PISO = 1.5, VAO = 10, DISCO = 14.2 }
local function montarSecreta(m)
	local S = MapBuilder.SECRETA
	local f = Instance.new("Model")
	f.Name = "AreaSecreta"
	f.Parent = m
	local CIANO, ROXO, CASCO = rgb(60, 235, 255), rgb(150, 90, 255), rgb(26, 24, 40)
	local x0, x1, z0, z1 = S.X0, S.X1, S.Z0, S.Z1
	local xc, zc = (x0 + x1) / 2, (z0 + z1) / 2
	local neon = { sombra = false }
	peca(f, "PisoEscuro", Vector3.new(x1 - x0, 0.3, z1 - z0), at(xc, 0.15, zc), rgb(30, 28, 46), M.SmoothPlastic, { col = true, rf = 0.15 })
	-- cerca baixa escura com neon ciano (aberta para a entrada, em +x)
	for _, d in ipairs({ { xc, z0, x1 - x0, 0.6 }, { xc, z1, x1 - x0, 0.6 }, { x0, zc, 0.6, z1 - z0 } }) do
		peca(f, "Cerca", Vector3.new(d[3], 3, d[4]), at(d[1], 1.5, d[2]), CASCO, M.Metal, { col = true })
		peca(f, "CercaNeon", Vector3.new(d[3] + 0.2, 0.3, d[4] + 0.2), at(d[1], 3.1, d[2]), CIANO, M.Neon, neon)
	end
	for _, z in ipairs({ z0, z1 }) do
		peca(f, "CercaEntrada", Vector3.new(0.6, 3, 12), at(x1, 1.5, z + (z == z0 and 6 or -6)), CASCO, M.Metal, { col = true })
	end
	-- hangar: paredes laterais e do fundo, arco do telhado em chapas com nervuras neon nas duas bordas
	local hx0, hx1, hz0, hz1, H = S.HX0, S.HX1, S.HZ0, S.HZ1, S.PAREDE
	local hxc, hzc, hw, hd = (hx0 + hx1) / 2, (hz0 + hz1) / 2, hx1 - hx0, hz1 - hz0
	peca(f, "PisoHangar", Vector3.new(hw, S.PISO, hd), at(hxc, S.PISO / 2, hzc), rgb(20, 20, 32), M.SmoothPlastic, { col = true, rf = 0.35 })
	for _, z in ipairs({ hz0, hz1 }) do
		peca(f, "ParedeHangar", Vector3.new(hw, H, 1), at(hxc, H / 2, z), CASCO, M.DiamondPlate, { col = true })
		for _, y in ipairs({ 0.8, H - 0.4 }) do
			peca(f, "FaixaNeon", Vector3.new(hw + 0.2, 0.35, 1.3), at(hxc, y, z), CIANO, M.Neon, neon)
		end
	end
	local R, yA = hd / 2, H
	local SEG = 9
	for k = 0, SEG - 1 do
		local a = math.pi * (k + 0.5) / SEG
		local corda = 2 * R * math.sin(math.pi / SEG / 2) + 0.3
		local cf = at(hxc, yA, hzc) * CFrame.Angles(a - math.pi / 2, 0, 0) * CFrame.new(0, R, 0)
		peca(f, "Arco", Vector3.new(hw, 1, corda), cf, k % 2 == 0 and CASCO or rgb(34, 32, 52), M.DiamondPlate, { col = true })
		for _, x in ipairs({ hx0 - 0.2, hx1 + 0.2 }) do
			peca(f, "Nervura", Vector3.new(0.6, 0.6, corda), at(x, yA, hzc) * CFrame.Angles(a - math.pi / 2, 0, 0) * CFrame.new(0, R + 0.3, 0), CIANO, M.Neon, neon)
		end
	end
	for _, z in ipairs({ hz0 + 8, hzc, hz1 - 8 }) do -- nervuras do meio (faixas de luz no telhado)
		peca(f, "Claraboia", Vector3.new(hw - 6, 0.3, 1.2), at(hxc, yA + math.sqrt(R * R - (z - hzc) ^ 2) + 0.6, z), CIANO, M.Neon, neon)
	end
	-- frente (x = hx1) e fundo: parede reta até H e faixas horizontais acompanhando o arco
	local vao, yP = S.VAO, S.PISO
	local function empena(x, comPorta)
		if comPorta then
			local lado = (hd - vao) / 2
			for _, sz in ipairs({ -1, 1 }) do
				peca(f, "Fachada", Vector3.new(1, H, lado), at(x, H / 2, hzc + sz * (vao / 2 + lado / 2)), CASCO, M.DiamondPlate, { col = true })
			end
			peca(f, "Fachada", Vector3.new(1, H - yP - vao, vao), at(x, yP + vao + (H - yP - vao) / 2, hzc), CASCO, M.DiamondPlate, { col = true })
		else
			peca(f, "Fundo", Vector3.new(1, H, hd), at(x, H / 2, hzc), CASCO, M.DiamondPlate, { col = true })
		end
		local n = 9
		for k = 0, n - 1 do
			local y0 = (k + 0.5) * R / n
			local w = 2 * math.sqrt(math.max(0, R * R - y0 ^ 2)) + 0.6
			peca(f, "Empena", Vector3.new(1, R / n + 0.05, w), at(x, yA + y0, hzc), CASCO, M.DiamondPlate, { col = true })
		end
		for _, sz in ipairs({ -1, 1 }) do
			peca(f, "Quina", Vector3.new(1.4, H, 0.6), at(x, H / 2, hzc + sz * (hd / 2)), CIANO, M.Neon, neon)
		end
	end
	empena(hx1, true)
	empena(hx0, false)
	-- porta de cofre redonda: disco (PortaSecreta) + detalhes que andam junto (PortaDetalhe), soleira e moldura neon
	local fx = hx1 + 0.5
	local yc = yP + vao / 2
	peca(f, "Soleira", Vector3.new(5, yP, vao + 8), at(fx + 2.5, yP / 2, hzc), rgb(40, 38, 60), M.DiamondPlate, { col = true })
	peca(f, "MolduraCofre", Vector3.new(0.5, S.DISCO + 2.4, S.DISCO + 2.4), at(fx + 0.2, yc, hzc) , CIANO, M.Neon, { forma = "Cyl", sombra = false })
	peca(f, "AnelCofre", Vector3.new(0.7, S.DISCO + 1.4, S.DISCO + 1.4), at(fx + 0.35, yc, hzc), rgb(50, 52, 70), M.Metal, { forma = "Cyl" })
	local porta = peca(f, "PortaSecreta", Vector3.new(1.4, S.DISCO, S.DISCO), at(fx + 1.2, yc, hzc), rgb(70, 74, 96), M.DiamondPlate, { col = true, forma = "Cyl" })
	porta:SetAttribute("Trancada", true)
	local pc = porta.CFrame
	local function det(nome, tam, rel, cor, mat, op)
		local d = peca(f, nome, tam, pc * rel, cor, mat, op)
		d:SetAttribute("PortaDetalhe", true)
		d.Name = "PortaDetalhe"
		return d
	end
	det("Aro", Vector3.new(0.4, S.DISCO - 1.2, S.DISCO - 1.2), CFrame.new(0.6, 0, 0), CIANO, M.Neon, { forma = "Cyl", sombra = false })
	det("Face", Vector3.new(0.4, S.DISCO - 2.2, S.DISCO - 2.2), CFrame.new(0.75, 0, 0), rgb(60, 64, 86), M.DiamondPlate, { forma = "Cyl" })
	det("Cubo", Vector3.new(1.2, 4, 4), CFrame.new(1.2, 0, 0), rgb(90, 96, 120), M.Metal, { forma = "Cyl" })
	det("CuboNeon", Vector3.new(1.3, 1.6, 1.6), CFrame.new(1.4, 0, 0), CIANO, M.Neon, { forma = "Cyl", sombra = false })
	for k = 0, 2 do -- volante de 3 raios
		det("Raio", Vector3.new(0.6, 9, 0.8), CFrame.new(1.5, 0, 0) * CFrame.Angles(k * math.pi / 3, 0, 0), rgb(170, 180, 200), M.Metal)
	end
	for k = 0, 7 do -- travas na borda
		local a = k * math.pi / 4
		det("Trava", Vector3.new(0.8, 1, 1), CFrame.new(0.9, math.cos(a) * (S.DISCO / 2 - 1.6), math.sin(a) * (S.DISCO / 2 - 1.6)), ROXO, M.Neon, { sombra = false })
	end
	local luz = Instance.new("PointLight")
	luz.Range, luz.Brightness, luz.Color = 24, 2.5, CIANO
	luz.Parent = porta
	-- "???" aceso sobre a porta e aviso na rua
	local pl = peca(f, "PlacaSecreta", Vector3.new(0.6, 5, 16), at(fx + 0.6, H + 4.5, hzc), rgb(12, 12, 22), M.SmoothPlastic)
	texto(pl, "???", CIANO, "Right")
	peca(f, "PlacaNeon", Vector3.new(0.4, 5.8, 16.8), at(fx + 0.2, H + 4.5, hzc), ROXO, M.Neon, neon)
	local sl = Instance.new("SurfaceLight")
	sl.Face, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Right, 16, 2, CIANO
	sl.Parent = pl
	placa(f, "AvisoSecreto", Vector3.new(-178, 0.3, 196), Vector3.new(-160, 0.3, 190), "??? NÃO ENTRE ???", 11, 2.4, rgb(15, 14, 26), CIANO, 5)
	-- caminho neon até a porta e dois mastros de antena com luz roxa
	for _, sz in ipairs({ -1, 1 }) do
		peca(f, "Pista", Vector3.new(x1 - fx - 5, 0.06, 0.5), at((fx + 5 + x1) / 2, 0.33, hzc + sz * 6), CIANO, M.Neon, neon)
		local b = at(fx + 8, 0, hzc + sz * 15)
		poste(f, "Mastro", b, 16, 0.8, CASCO, M.Metal)
		peca(f, "Pisca", Vector3.new(1.4, 1.4, 1.4), b * at(0, 16.4, 0), ROXO, M.Neon, { forma = "Ball", sombra = false })
		peca(f, "Anel", Vector3.new(0.4, 3, 3), b * at(0, 11, 0) * CFrame.Angles(0, 0, math.pi / 2), CIANO, M.Neon, { forma = "Cyl", sombra = false })
	end
	-- dentro: 3 pedestais com holofote (pasta Pedestais: Main.server põe os carros Secretos em vitrine), névoa e brilhos
	local ped = Instance.new("Folder")
	ped.Name = "Pedestais"
	ped.Parent = f
	for k, z in ipairs({ hzc - 13, hzc, hzc + 13 }) do
		local x = hxc - 4
		local base = peca(ped, "Pedestal" .. k, Vector3.new(1.4, 10, 10), at(x, yP + 0.7, z) * CFrame.Angles(0, 0, math.pi / 2), rgb(40, 40, 60), M.Metal, { col = true, forma = "Cyl", rf = 0.3 })
		base:SetAttribute("Topo", Vector3.new(x, yP + 1.4, z))
		peca(f, "PedestalNeon", Vector3.new(0.3, 10.6, 10.6), at(x, yP + 0.2, z) * CFrame.Angles(0, 0, math.pi / 2), CIANO, M.Neon, { forma = "Cyl", sombra = false })
		local cab = peca(f, "Holofote", Vector3.new(1.6, 1.6, 1.6), at(x, yA + 2, z), rgb(220, 250, 255), M.Neon, { forma = "Ball", sombra = false })
		local s2 = Instance.new("SpotLight")
		s2.Face, s2.Angle, s2.Range, s2.Brightness, s2.Color = Enum.NormalId.Bottom, 45, 26, 4, rgb(200, 245, 255)
		s2.Parent = cab
		peca(f, "Feixe", Vector3.new(yA - yP, 4.5, 4.5), at(x, (yA + 2 + yP) / 2, z) * CFrame.Angles(0, 0, math.pi / 2), CIANO, M.Neon, { forma = "Cyl", t = 0.94, sombra = false })
	end
	local nev = peca(f, "Nevoa", Vector3.new(hw - 4, 1, hd - 4), at(hxc, yP + 0.6, hzc), CIANO, M.SmoothPlastic, { t = 1, sombra = false })
	nev.CanQuery = false
	local e = Instance.new("ParticleEmitter")
	e.Name = "Nevoa"
	e.Color = ColorSequence.new(rgb(90, 200, 255), rgb(150, 90, 255))
	e.Size = NumberSequence.new(9)
	e.Transparency = NumberSequence.new(0.85)
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(6, 9), 5, NumberRange.new(0.5, 1.2)
	e.LightEmission = 0.3
	e.Parent = nev
	local b2 = Instance.new("ParticleEmitter")
	b2.Name = "Brilhos"
	b2.Color = ColorSequence.new(CIANO)
	b2.Size = NumberSequence.new(0.25)
	b2.LightEmission, b2.Lifetime, b2.Rate, b2.Speed = 1, NumberRange.new(2, 4), 12, NumberRange.new(1, 3)
	b2.Parent = nev
	local fora = peca(f, "NevoaPorta", Vector3.new(4, 1, vao + 6), at(fx + 3, yP + 0.4, hzc), CIANO, M.SmoothPlastic, { t = 1, sombra = false })
	fora.CanQuery = false
	local e2 = e:Clone()
	e2.Rate, e2.Size = 2, NumberSequence.new(5)
	e2.Parent = fora
end

--- CFrames (em cima de cada pedestal, olhando para a porta) onde ficam os carros Secretos em vitrine.
function MapBuilder.pedestaisSecretos(mapaModel): { CFrame }
	local a = mapaModel:FindFirstChild("AreaSecreta", true)
	local p = a and a:FindFirstChild("Pedestais")
	local t = {}
	if not p then return t end
	for k = 1, 3 do
		local b = p:FindFirstChild("Pedestal" .. k)
		local topo = b and b:GetAttribute("Topo")
		if topo then table.insert(t, CFrame.lookAt(topo, topo + Vector3.new(1, 0, 0))) end
	end
	return t
end

-- ------------------------------------------------------------------ fundos das garagens
local function montarEventos(m)
	local f = Instance.new("Model")
	f.Name = "PracaEventos"
	f.Parent = m
	local x0, x1, z0, z1 = -252, -166, -208, -60
	local xc, zc = (x0 + x1) / 2, (z0 + z1) / 2
	peca(f, "Piso", Vector3.new(x1 - x0, 0.3, z1 - z0), at(xc, 0.15, zc), rgb(236, 226, 250), M.SmoothPlastic, { col = true })
	for k = 0, 6 do
		peca(f, "Faixa", Vector3.new(x1 - x0 - 6, 0.06, 1.2), at(xc, 0.33, z0 + 12 + k * 20), rgb(255, 170, 210), M.SmoothPlastic, { sombra = false })
	end
	local sx = -238 -- palco virado para +x
	peca(f, "Palco", Vector3.new(22, 4, 56), at(sx, 2, -134), rgb(60, 50, 90), M.SmoothPlastic, { col = true })
	peca(f, "PalcoBorda", Vector3.new(0.6, 0.6, 56.4), at(sx + 11.2, 3.8, -134), rgb(255, 110, 200), M.Neon, { sombra = false })
	peca(f, "Degrau", Vector3.new(4, 2, 14), at(sx + 13, 1, -134), rgb(80, 70, 110), M.SmoothPlastic, { col = true })
	peca(f, "Fundo", Vector3.new(2, 26, 60), at(-249, 13, -134), rgb(40, 36, 70), M.SmoothPlastic, { col = true })
	local function tela(nome, z, w, h, y, txt)
		local t = peca(f, nome, Vector3.new(w, h, 0.6), CFrame.lookAt(Vector3.new(-247.6, y, z), Vector3.new(0, y, z)), rgb(30, 70, 160), M.SmoothPlastic)
		texto(t, txt, rgb(255, 230, 90))
		peca(f, nome .. "Moldura", Vector3.new(0.6, h + 1.2, w + 1.2), at(-248, y, z), rgb(255, 210, 60), M.Neon, { sombra = false })
		return t
	end
	tela("Telao", -134, 30, 13, 15, "NOITE DOS SUPERCARROS")
	tela("TelaEsq", -156, 10, 7, 12, "EVENTO!")
	tela("TelaDir", -112, 10, 7, 12, "x2 RENDA")
	-- treliça e luzes de palco
	for _, z in ipairs({ -164, -104 }) do
		peca(f, "Torre", Vector3.new(2, 28, 2), at(sx + 8, 14, z), rgb(170, 175, 190), M.Metal, { col = true })
		peca(f, "Caixa", Vector3.new(5, 9, 5), at(sx + 8, 4.5 + 4, z + (z < -134 and 4 or -4)), ESCURO, M.SmoothPlastic, { col = true })
		peca(f, "CaixaNeon", Vector3.new(5.2, 0.4, 5.2), at(sx + 8, 12.4, z + (z < -134 and 4 or -4)), rgb(60, 220, 255), M.Neon, { sombra = false })
	end
	peca(f, "Trelica", Vector3.new(2, 2, 62), at(sx + 8, 28, -134), rgb(170, 175, 190), M.Metal)
	local coresLuz = { rgb(255, 80, 80), rgb(60, 220, 255), rgb(255, 210, 60), rgb(140, 100, 255), rgb(90, 230, 110), rgb(255, 110, 200) }
	for k = 1, 6 do
		peca(f, "Refletor", Vector3.new(1.6, 1.6, 1.6), at(sx + 8, 26.4, -158 + k * 7), coresLuz[k], M.Neon, { forma = "Ball", sombra = false })
	end
	-- plateia
	for r = 0, 3 do
		for k = -1, 1 do banco(f, at(-206 + r * 9, 0, -134 + k * 14) * CFrame.Angles(0, math.rad(-90), 0)) end
	end
	-- barracas
	for k, z in ipairs({ -196, -76 }) do
		local x = -186
		peca(f, "Barraca", Vector3.new(10, 4, 8), at(x, 2, z), BRANCO, M.SmoothPlastic, { col = true })
		peca(f, "Toldo", Vector3.new(11, 1.6, 9), at(x, 6, z), PASTEIS[k + 1], M.SmoothPlastic)
		for j = -1, 1, 2 do poste(f, "Haste", at(x + j * 5, 4, z - 4), 2, 0.4, BRANCO, M.Metal) end
	end
	placa(f, "PlacaEventos", Vector3.new(-170, 0.3, -66), Vector3.new(-150, 0.3, -66), "PRAÇA DOS EVENTOS", 16, 3, rgb(140, 100, 255), BRANCO, 6)
	for k = 0, 3 do arvore(f, -170, -200 + k * 40, 0.9, k) end
end

local function montarEstacionamento(m)
	local f = Instance.new("Model")
	f.Name = "Estacionamento"
	f.Parent = m
	local x0, x1, z0, z1 = -252, -166, 58, 188
	local xc, zc = (x0 + x1) / 2, (z0 + z1) / 2
	peca(f, "Asfalto", Vector3.new(x1 - x0, 0.25, z1 - z0), at(xc, 0.125, zc), ASFALTO, M.SmoothPlastic, { col = true, rf = 0.05 })
	for _, lx in ipairs({ -238, -180 }) do
		for z = z0 + 6, z1 - 6, 10 do
			peca(f, "Linha", Vector3.new(14, 0.05, 0.4), at(lx, 0.28, z), BRANCO, M.SmoothPlastic, { sombra = false })
		end
	end
	peca(f, "Canteiro", Vector3.new(6, 0.8, z1 - z0 - 20), at(xc, 0.4, zc), rgb(110, 210, 90), M.SmoothPlastic)
	for k = 0, 3 do arvore(f, xc, z0 + 20 + k * 30, 0.85, k) end
	for k = 0, 11 do
		if hash(k) > 0.25 then
			local lado = k % 2 == 0 and -1 or 1
			local z = z0 + 11 + math.floor(k / 2) * 20
			local x = lado < 0 and -238 or -180
			carroDecor(f, at(x, 0.25, z) * CFrame.Angles(0, lado < 0 and math.rad(90) or math.rad(-90), 0), CORES_CARRO[k % #CORES_CARRO + 1])
		end
	end
	peca(f, "Cabine", Vector3.new(6, 7, 6), at(-170, 3.5, z0 + 6), BRANCO, M.SmoothPlastic, { col = true })
	peca(f, "CabineTeto", Vector3.new(7, 1, 7), at(-170, 7.5, z0 + 6), rgb(40, 110, 200), M.SmoothPlastic)
	placa(f, "PlacaEstacionamento", Vector3.new(-170, 0.3, z0 - 3), Vector3.new(-150, 0.3, z0 - 3), "ESTACIONAMENTO", 15, 3, rgb(40, 110, 200), BRANCO, 6)
	posteLuz(f, xc, z0 + 3, 1, false)
	posteLuz(f, xc, z1 - 3, -1, false)
end

local function montarOficina(m)
	local f = Instance.new("Model")
	f.Name = "Oficina"
	f.Parent = m
	local bx, bz, bw, bd, bh = 226, 156, 40, 64, 16 -- bw em x, bd em z; abertura virada para -x
	local LAR = rgb(255, 160, 40)
	peca(f, "Patio", Vector3.new(52, 0.3, 84), at(bx - 4, 0.15, bz), rgb(205, 205, 215), M.SmoothPlastic, { col = true })
	peca(f, "Piso", Vector3.new(bw, 0.6, bd), at(bx, 0.6, bz), rgb(120, 125, 140), M.SmoothPlastic, { col = true, rf = 0.05 })
	peca(f, "Fundo", Vector3.new(1, bh, bd), at(bx + bw / 2 - 0.5, bh / 2 + 0.6, bz), BRANCO, M.SmoothPlastic, { col = true })
	for _, s in ipairs({ -1, 1 }) do
		peca(f, "Lado", Vector3.new(bw, bh, 1), at(bx, bh / 2 + 0.6, bz + s * (bd / 2 - 0.5)), BRANCO, M.SmoothPlastic, { col = true })
		peca(f, "FaixaLado", Vector3.new(bw, 1.6, 0.3), at(bx, 3, bz + s * (bd / 2 + 0.1)), LAR, M.SmoothPlastic)
	end
	peca(f, "Pilar", Vector3.new(1.6, bh, 3), at(bx - bw / 2 + 0.8, bh / 2 + 0.6, bz), BRANCO, M.SmoothPlastic, { col = true })
	peca(f, "Teto", Vector3.new(bw + 2, 1.4, bd + 2), at(bx, bh + 1.3, bz), LAR, M.SmoothPlastic, { col = true })
	peca(f, "Frontao", Vector3.new(1, 3.6, bd), at(bx - bw / 2 + 0.5, bh - 1.2, bz), BRANCO, M.SmoothPlastic)
	local letreiro = peca(f, "Letreiro", Vector3.new(1, 6, 46), at(bx - bw / 2 - 0.3, bh + 5, bz), BRANCO, M.SmoothPlastic)
	texto(letreiro, "OFICINA DE CUSTOMIZAÇÃO", rgb(230, 110, 20), "Left")
	peca(f, "LetreiroNeon", Vector3.new(0.6, 7.4, 48), at(bx - bw / 2 + 0.4, bh + 5, bz), LAR, M.Neon, { sombra = false })
	-- elevador com carro, cabine de pintura, pneus, armários
	for _, s in ipairs({ -1, 1 }) do poste(f, "ColunaElevador", at(bx - 2, 0.9, bz - 16 + s * 5), 10, 1, rgb(220, 60, 60), M.Metal) end
	peca(f, "Elevador", Vector3.new(14, 0.6, 9), at(bx - 2, 5, bz - 16) * CFrame.Angles(0, math.pi / 2, 0), rgb(200, 205, 215), M.Metal)
	carroDecor(f, at(bx - 2, 4.6, bz - 16) * CFrame.Angles(0, math.pi / 2, 0), rgb(60, 180, 255))
	peca(f, "CabinePintura", Vector3.new(18, 12, 18), at(bx + 8, 6.6, bz + 18), rgb(235, 240, 250), M.SmoothPlastic, { col = true })
	peca(f, "PinturaNeon", Vector3.new(18.4, 0.5, 18.4), at(bx + 8, 12.8, bz + 18), rgb(255, 110, 200), M.Neon, { sombra = false })
	for k, c in ipairs({ rgb(255, 80, 80), rgb(255, 220, 50), rgb(60, 180, 255) }) do
		peca(f, "Mancha", Vector3.new(0.2, 3, 3), at(bx - 1.1, 5 + k * 1.5, bz + 13 + k * 3) * CFrame.Angles(0, 0, 0), c, M.SmoothPlastic, { sombra = false })
	end
	for i = 0, 2 do
		for j = 0, 2 do
			peca(f, "Pneu", Vector3.new(1.4, 3.6, 3.6), at(bx + 15, 1.6 + j * 1.5, bz - 26 + i * 4.2) * CFrame.Angles(0, 0, math.pi / 2), rgb(30, 30, 36), M.SmoothPlastic, { forma = "Cyl" })
		end
	end
	for k = 0, 1 do peca(f, "Armario", Vector3.new(3, 5, 6), at(bx + 17.5, 3.1, bz - 4 + k * 7), rgb(220, 50, 50), M.Metal) end
	placa(f, "PlacaOficina", Vector3.new(170, 0.3, 104), Vector3.new(150, 0.3, 104), "OFICINA ➜ TINTA E RODAS", 16, 2.6, LAR, BRANCO, 6)
end

local function montarLoja(m)
	local f = Instance.new("Model")
	f.Name = "LojaUpgrades"
	f.Parent = m
	local bx, bz, bw, bd, bh = 226, 32, 36, 54, 18
	local AZUL = rgb(60, 150, 255)
	peca(f, "Patio", Vector3.new(52, 0.3, 74), at(bx - 4, 0.15, bz), rgb(205, 205, 215), M.SmoothPlastic, { col = true })
	peca(f, "Corpo", Vector3.new(bw, bh, bd), at(bx, bh / 2 + 0.3, bz), rgb(120, 200, 255), M.SmoothPlastic, { col = true })
	peca(f, "Vitrine", Vector3.new(0.4, 10, bd - 12), at(bx - bw / 2 - 0.2, 6.5, bz), rgb(170, 225, 255), M.Glass, { rf = 0.35 })
	peca(f, "Porta", Vector3.new(0.5, 9, 7), at(bx - bw / 2 - 0.3, 4.8, bz), ESCURO, M.SmoothPlastic)
	peca(f, "Topo", Vector3.new(bw + 2, 1.4, bd + 2), at(bx, bh + 1, bz), BRANCO, M.SmoothPlastic)
	for k = 0, 7 do -- toldo listrado
		peca(f, "Toldo", Vector3.new(bd / 8, 2, 6), at(bx - bw / 2 - 3, 13, bz - bd / 2 + (k + 0.5) * bd / 8) * CFrame.Angles(0, math.rad(90), 0), k % 2 == 0 and AZUL or BRANCO, M.SmoothPlastic, { forma = "Cunha" })
	end
	local letreiro = peca(f, "Letreiro", Vector3.new(1, 5, 40), at(bx - bw / 2 - 0.3, bh + 4.5, bz), rgb(30, 34, 50), M.SmoothPlastic)
	texto(letreiro, "⚙ LOJA DE UPGRADES ⚙", rgb(90, 230, 255), "Left")
	peca(f, "LetreiroNeon", Vector3.new(0.6, 6.2, 41.2), at(bx - bw / 2 + 0.3, bh + 4.5, bz), AZUL, M.Neon, { sombra = false })
	-- engrenagem gigante no telhado
	local ec = at(bx + 4, bh + 12, bz) * CFrame.Angles(0, math.pi / 2, 0)
	peca(f, "Engrenagem", Vector3.new(2, 12, 12), ec * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 210, 60), M.Metal, { forma = "Cyl" })
	for k = 0, 7 do
		peca(f, "Dente", Vector3.new(2.6, 2.6, 2), ec * CFrame.Angles(0, 0, k * math.pi / 4) * at(0, 6.6, 0), rgb(255, 210, 60), M.Metal)
	end
	peca(f, "Miolo", Vector3.new(2.4, 4, 4), ec * CFrame.Angles(0, math.pi / 2, 0), AZUL, M.Neon, { forma = "Cyl", sombra = false })
	for _, z in ipairs({ bz - 20, bz + 20 }) do canteiro(f, at(bx - bw / 2 - 5, 0, z) * CFrame.Angles(0, math.pi / 2, 0), 10, z) end
	banco(f, at(bx - bw / 2 - 9, 0, bz - 12) * CFrame.Angles(0, math.rad(90), 0))
	banco(f, at(bx - bw / 2 - 9, 0, bz + 12) * CFrame.Angles(0, math.rad(90), 0))
end

local function montarParque(m)
	local f = Instance.new("Model")
	f.Name = "Parque"
	f.Parent = m
	-- fonte
	local c = at(196, 0, -128)
	peca(f, "Bacia", Vector3.new(2, 22, 22), c * at(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(235, 235, 245), M.SmoothPlastic, { forma = "Cyl", col = true })
	peca(f, "Agua", Vector3.new(0.4, 19.5, 19.5), c * at(0, 2, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(80, 190, 255), M.Glass, { forma = "Cyl", rf = 0.3 })
	poste(f, "Coluna", c * at(0, 2, 0), 6, 2, rgb(235, 235, 245), M.SmoothPlastic)
	peca(f, "Jato", Vector3.new(3, 3, 3), c * at(0, 8.6, 0), rgb(150, 220, 255), M.Neon, { forma = "Ball", sombra = false })
	peca(f, "Caminho", Vector3.new(80, 0.3, 8), at(205, 0.15, -128), CALCADA, M.SmoothPlastic, { col = true })
	for k = 0, 3 do banco(f, c * CFrame.Angles(0, k * math.pi / 2 + math.pi / 4, 0) * at(0, 0, -16)) end
	for k = 0, 9 do arvore(f, 172 + (k % 2) * 8, -196 + k * 15, 0.9 + hash(k + 50) * 0.3, k) end
	for k = 0, 3 do arvore(f, 208 + hash(k) * 4, -112 + k * 12 * (k % 2 == 0 and 1 or -1) - 20, 1, k) end
end

local function montarCidade(m)
	local f = Instance.new("Folder")
	f.Name = "Cidade"
	f.Parent = m
	-- prédios dentro do mapa (fundos)
	local perto = {
		{ 228, -70, 28, 24, 62 }, { 232, -176, 26, 26, 92 }, { 222, 234, 34, 26, 78 },
		{ -222, -18, 30, 26, 70 }, { -224, 30, 26, 22, 48 }, { 110, 240, 30, 22, 40 }, { -110, 240, 30, 22, 54 },
		{ 110, -244, 34, 22, 36 }, { -110, -244, 34, 22, 44 },
	}
	for i, p in ipairs(perto) do predio(f, i, p[1], p[2], p[3], p[4], p[5], false) end
	-- skyline em volta do chão
	local n = 100
	for x = -420, 420, 70 do
		for z = -420, 420, 70 do
			if math.max(math.abs(x), math.abs(z)) > 300 then
				n += 1
				local h = 40 + math.floor(hash(n) * 120)
				local w = 26 + math.floor(hash(n + 7) * 22)
				predio(f, n, x + (hash(n + 3) - 0.5) * 16, z + (hash(n + 5) - 0.5) * 16, w, w * (0.7 + hash(n + 9) * 0.5), h, true)
			end
		end
	end
	-- ruas transversais (vãos entre garagens) com calçamento, árvores, bancos e postes
	for _, sx in ipairs({ -1, 1 }) do
		for i, rz in ipairs(LY.RUAS_Z) do
			peca(f, "Travessa", Vector3.new(124, 0.3, 12), at(sx * 92, 0.15, rz), CALCADA, M.SmoothPlastic, { col = true })
			peca(f, "TravessaFaixa", Vector3.new(120, 0.06, 1), at(sx * 92, 0.33, rz), rgb(255, 200, 90), M.SmoothPlastic, { sombra = false })
			for _, dz in ipairs({ -1, 1 }) do
				canteiro(f, at(sx * 60, 0, rz + dz * 7.8), 14, i + dz)
				canteiro(f, at(sx * 124, 0, rz + dz * 7.8), 14, i)
			end
			arvore(f, sx * 92, rz + 7, 0.75, i)
			banco(f, at(sx * 80, 0, rz - 4) * CFrame.Angles(0, math.pi, 0))
		end
		-- rua de serviço atrás das garagens
		peca(f, "RuaFundos", Vector3.new(10, 0.25, 430), at(sx * 159, 0.125, 0), ASFALTO, M.SmoothPlastic, { col = true, rf = 0.04 })
		for k = 0, 5 do posteLuz(f, sx * 165, -190 + k * 76, -sx, false) end
		-- pontas das fileiras de garagens: jardins
		for k, x in ipairs({ 66, 80, 140, 150 }) do
			arvore(f, sx * x, -232 + (k % 2) * 8, 1 + hash(k + sx * 3) * 0.3, k)
			arvore(f, sx * x, 228 + (k % 2) * 8, 1 + hash(k + 11) * 0.3, k + 1)
		end
		canteiro(f, at(sx * 90, 0, -220), 30, 3)
		canteiro(f, at(sx * 100, 0, 218), 24, 4)
	end
	-- sebe na borda do chão
	local B = LY.CHAO / 2
	for _, d in ipairs({ { 0, B - 1, LY.CHAO, 2 }, { 0, -B + 1, LY.CHAO, 2 }, { B - 1, 0, 2, LY.CHAO }, { -B + 1, 0, 2, LY.CHAO } }) do
		peca(f, "Sebe", Vector3.new(d[3], 3, d[4]), at(d[1], 1.5, d[2]), rgb(60, 150, 70), M.SmoothPlastic, { col = true })
	end
end

--- Monta o mapa inteiro (luz, chão, avenida, esteira, 8 garagens, áreas e decoração) e devolve o MapHandle.
function MapBuilder.build(pai: Instance)
	MapBuilder.luz()
	local m = Instance.new("Model")
	m.Name = "Mapa"
	peca(m, "Chao", Vector3.new(LY.CHAO, 1, LY.CHAO), at(0, -0.5, 0), rgb(110, 210, 90), M.SmoothPlastic, { col = true })
	peca(m, "ChaoCidade", Vector3.new(1100, 1, 1100), at(0, -0.6, 0), rgb(150, 160, 175), M.SmoothPlastic, { col = true })
	montarAvenida(m)
	local esteira = montarEsteira(m)
	montarPraca(m)
	montarConcessionaria(m)
	montarSecreta(m)
	montarEventos(m)
	montarEstacionamento(m)
	montarOficina(m)
	montarLoja(m)
	montarParque(m)
	montarCidade(m)
	local garagens = {}
	for i = 1, Config.GARAGEM.QUANTIDADE do
		garagens[i] = GarageBuilder.build(i, MapBuilder.frameGaragem(i), m)
	end
	local af = Instance.new("Folder")
	af.Name = "Areas"
	af.Parent = m
	local areas = {
		concessionaria = areaCaixa(af, "concessionaria", -56, 56, 206, 258),
		secreta = areaCaixa(af, "secreta", -252, -183, 204, 257),
		evento = areaCaixa(af, "evento", -252, -166, -208, -60),
		estacionamento = areaCaixa(af, "estacionamento", -252, -166, 58, 188),
		oficina = areaCaixa(af, "oficina", 200, 252, 112, 200),
		loja = areaCaixa(af, "loja", 200, 252, -5, 69),
		praca = areaCaixa(af, "praca", -32, 32, -247, -183),
	}
	m.Parent = pai
	return {
		model = m,
		esteira = esteira,
		garagens = garagens,
		areas = areas,
		proibidas = { areas.concessionaria, areas.secreta, areas.praca },
		spawn = CFrame.lookAt(LY.SPAWN, LY.SPAWN + Vector3.new(0, 0, 1)),
	}
end

-- ======================================================================== v2 (G1a; plan-v2 §1-§2, brief-v2 §2 e §5)
-- MapBuilder.essencial(pai, opts?) -> MapHandleV2 (o Model "Mapa" já parentado; chão, spawn, 10 bases, chão do
--   corredor e plataforma de arremesso). MapBuilder.decor(handleOuPai, opts?) monta o resto (luz, enfeites do
--   corredor, prédios e poleiros, praça das barracas, saguão). Cada seção roda em xpcall: a falha vira texto em
--   handle.erros (+ warn "[Mapa] seção X") e nunca lança. Seção essencial que falha ganha reserva mínima
--   (handle.reservas lista quais): Baseplate RESERVA_CHAO × RESERVA_CHAO, SpawnLocation, bases simples.
--   opts.falhar = { [nomeDaSecao] = true } força a falha (testes). MapBuilder.v2(pai) = essencial + decor.
-- MapHandleV2 = {
--   model: Model "Mapa", erros: { string }, reservas: { string },
--   spawn: CFrame, spawnPart: SpawnLocation,
--   bases: { BaseHandle } (Config.BASES.QUANTIDADE, GarageBuilder.base), garagens = bases (compatível com a v1),
--   corredor: CorredorHandle (Corredor.essencial), telhados = corredor.telhados (pos, cf, olho, part, attachment),
--   plataforma = { model, cf (ponto de arremesso, olhando corredor adentro), linha: CFrame },
--   barracas = { [id de Config.BARRACAS.LISTA] = { id, model, tapete: BasePart "Tapete", cf } } (preenchido no decor),
--   areas = { saguao, praca, corredor }, proibidas = {},
-- }
-- Layout (studs): corredor Z 0 → 400 (largura 60, linha em Z = 0); plataforma em Z -14..0; bases num leque de 180°
-- (raio BASE_RAIO a partir de CENTRO), portão virado para o centro; praça: 7 barracas no raio PRACA_RAIO; spawn no
-- centro do saguão. Distância portão -> linha ≤ 170 (brief §5).
local Corredor = require(script.Parent.Corredor)
MapBuilder.V2 = {
	CENTRO = Vector3.new(0, 0, -10), BASE_RAIO = 172, ARCO0 = 189, ARCO_PASSO = 18,
	PRACA_RAIO = 90, PRACA_ARCO0 = 207, PRACA_PASSO = 21, SPAWN = Vector3.new(0, 0, -48),
	CHAO_X = 250, CHAO_Z0 = -245, CHAO_Z1 = 470, SAGUAO = { -135, 135, -140, -2 },
	PLATAFORMA = { LARGURA = 20, FUNDO = 12, ALTURA = 1 },
}
local V2 = MapBuilder.V2
local avisar = warn or print

--- Frame da base i (1..10) da v2: centro do chão, LookVector para o centro do saguão.
function MapBuilder.frameBase(i: number): CFrame
	local a = math.rad(V2.ARCO0 + (i - 1) * V2.ARCO_PASSO)
	local pos = V2.CENTRO + Vector3.new(math.cos(a), 0, math.sin(a)) * V2.BASE_RAIO
	return CFrame.lookAt(pos, Vector3.new(V2.CENTRO.X, 0, V2.CENTRO.Z))
end

--- Frame da barraca k (1..7): centro do chão, LookVector para o centro (o tapete fica na frente).
function MapBuilder.frameBarraca(k: number): CFrame
	local a = math.rad(V2.PRACA_ARCO0 + (k - 1) * V2.PRACA_PASSO)
	local pos = V2.CENTRO + Vector3.new(math.cos(a), 0, math.sin(a)) * V2.PRACA_RAIO
	return CFrame.lookAt(pos, Vector3.new(V2.CENTRO.X, 0, V2.CENTRO.Z))
end

local function secao(h, nome, fn, ...)
	local args = table.pack(...)
	local ok, err = xpcall(function()
		if h.falhar[nome] then error("falha de teste: " .. nome) end
		return fn(table.unpack(args, 1, args.n))
	end, debug.traceback)
	if not ok then
		table.insert(h.erros, nome .. ": " .. tostring(err))
		avisar("[Mapa] seção " .. nome .. ": " .. tostring(err))
	end
	return ok
end

local function reservaChao(h)
	local n = Config.MAPA_V2.RESERVA_CHAO
	h.chao = peca(h.model, "Baseplate", Vector3.new(n, 1, n), at(0, -0.5, 0), rgb(110, 210, 90), M.SmoothPlastic, { col = true })
	table.insert(h.reservas, "chao")
end
local function criarSpawn(h, simples)
	local s = Instance.new("SpawnLocation")
	s.Name = "Nascimento"
	s.Size = Vector3.new(12, 1, 12)
	s.CFrame = CFrame.new(V2.SPAWN + Vector3.new(0, 0.5, 0))
	s.Anchored, s.CanCollide = true, true
	s.Color, s.Material = rgb(255, 210, 60), M.SmoothPlastic
	s.Duration, s.Neutral = 0, true
	s.Parent = h.model
	h.spawnPart = s
	h.spawn = CFrame.lookAt(V2.SPAWN + Vector3.new(0, 3, 0), Vector3.new(0, 3, 0))
	if simples then table.insert(h.reservas, "spawn") end
end

--- Algum recurso da v1 que depende do mapa da v1 (esteira, concessionária, roubo) está ligado em Config.RECURSOS?
function MapBuilder.usaMapaV1(): boolean
	local R = Config.RECURSOS or {}
	return R.esteira == true or R.compra == true or R.rouboPvP == true
end

--- Parte essencial do mapa v2 (já parentada). Nunca lança.
--- Com recurso da v1 ligado (MapBuilder.usaMapaV1: só nos testes dos módulos preservados, LIGAR_V1) devolve o mapa
--- da v1 (MapBuilder.build, com esteira/concessionária/áreas que esses módulos exigem) + erros/reservas vazios; o
--- decor não faz nada nele (handle.v1 = true).
function MapBuilder.essencial(pai: Instance, opts)
	opts = opts or {}
	if MapBuilder.usaMapaV1() and not opts.v2 then
		local h1 = MapBuilder.build(pai)
		h1.erros, h1.reservas, h1.v1, h1.falhar = {}, {}, true, {}
		h1.bases = h1.garagens
		MapBuilder.atual = h1
		return h1
	end
	local m = Instance.new("Model")
	m.Name = "Mapa"
	m.Parent = pai
	local h = { model = m, erros = {}, reservas = {}, bases = {}, barracas = {}, telhados = {}, areas = {}, proibidas = {}, falhar = opts.falhar or {} }
	MapBuilder.atual = h
	-- 1. chão (grama em volta, calçada no saguão)
	if not secao(h, "chao", function()
		local x, z0, z1 = V2.CHAO_X, V2.CHAO_Z0, V2.CHAO_Z1
		h.chao = peca(m, "Chao", Vector3.new(2 * x, 1, z1 - z0), at(0, -0.5, (z0 + z1) / 2), rgb(110, 210, 90), M.Grass, { col = true })
		local s = V2.SAGUAO
		peca(m, "Saguao", Vector3.new(s[2] - s[1], 0.2, s[4] - s[3]), at((s[1] + s[2]) / 2, 0.02, (s[3] + s[4]) / 2), PISO_PRACA, M.Pavement, { col = true })
	end) then reservaChao(h) end
	-- 2. spawn
	if not secao(h, "spawn", criarSpawn, h) then pcall(criarSpawn, h, true) end
	-- 3. bases (cada uma isolada; a que falhar vira base simples)
	local pastaB = Instance.new("Folder")
	pastaB.Name = "Bases"
	pastaB.Parent = m
	local okBases = secao(h, "bases", function()
		for i = 1, Config.BASES.QUANTIDADE do
			secao(h, "base" .. i, function() h.bases[i] = GarageBuilder.base(i, MapBuilder.frameBase(i), pastaB) end)
		end
	end)
	for i = 1, Config.BASES.QUANTIDADE do
		if not h.bases[i] then
			local ok = pcall(function() h.bases[i] = GarageBuilder.base(i, MapBuilder.frameBase(i), pastaB, { simples = true }) end)
			if ok then table.insert(h.reservas, "base" .. i) end
		end
	end
	h.garagens = h.bases
	local _ = okBases
	-- 4. corredor (chão, muretas, linha, pontos) e plataforma de arremesso
	secao(h, "corredor", function()
		h.corredor = Corredor.essencial(m, CFrame.new(), { falhar = h.falhar })
		h.telhados = h.corredor.telhados
		h.areas.corredor = h.corredor.area
		for _, e in ipairs(h.corredor.erros) do table.insert(h.erros, e) end
		h.corredor.erros = {}
	end)
	secao(h, "plataforma", function()
		local P = V2.PLATAFORMA
		local pm = Instance.new("Model")
		pm.Name = "Plataforma"
		local zc = -P.FUNDO / 2 - 0.8
		local base = peca(pm, "Base", Vector3.new(P.LARGURA, P.ALTURA, P.FUNDO), at(0, P.ALTURA / 2, zc), rgb(60, 150, 255), M.SmoothPlastic, { col = true })
		pm.PrimaryPart = base
		peca(pm, "Topo", Vector3.new(P.LARGURA - 2, 0.1, P.FUNDO - 2), at(0, P.ALTURA + 0.05, zc), BRANCO, M.SmoothPlastic, { sombra = false })
		local marca = peca(pm, "Marca", Vector3.new(0.12, 6, 6), at(0, P.ALTURA + 0.12, zc + 1) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 210, 60), M.Neon, { forma = "Cyl", sombra = false })
		marca:SetAttribute("Arremesso", true)
		for _, sx in ipairs({ -1, 1 }) do
			peca(pm, "Rampa", Vector3.new(4, P.ALTURA, P.FUNDO), at(sx * (P.LARGURA / 2 + 2), P.ALTURA / 2, zc) * CFrame.Angles(0, sx * math.pi / 2, 0), rgb(60, 150, 255), M.SmoothPlastic, { col = true, forma = "Cunha" })
		end
		peca(pm, "Rampa", Vector3.new(P.LARGURA, P.ALTURA, 4), at(0, P.ALTURA / 2, zc - P.FUNDO / 2 - 2) * CFrame.Angles(0, math.pi, 0), rgb(60, 150, 255), M.SmoothPlastic, { col = true, forma = "Cunha" })
		pm.Parent = m
		h.plataforma = { model = pm, cf = CFrame.lookAt(Vector3.new(0, P.ALTURA + 3, zc + 1), Vector3.new(0, P.ALTURA + 3, 100)), linha = CFrame.new(0, 0, 0), marca = marca }
	end)
	return h
end

-- ------------------------------------------------------------------ decor v2
local BARRACAS_INFO = {
	vender = { "VENDER", rgb(80, 210, 100), "💰" }, fusao = { "FUSÃO", rgb(170, 90, 255), "✨" },
	rastros = { "RASTROS", rgb(0, 200, 230), "💨" }, bonus = { "BOOSTS", rgb(255, 150, 40), "⚡" },
	lanches = { "LANCHES", rgb(255, 90, 110), "🍦" }, pinturas = { "PINTURAS", rgb(60, 140, 255), "🎨" },
	robux = { "ROBUX", rgb(40, 200, 120), "💎" },
}
MapBuilder.BARRACAS_INFO = BARRACAS_INFO

local function barraca(pai, id, k, frame)
	local info = BARRACAS_INFO[id] or { string.upper(id), PASTEIS[k % #PASTEIS + 1], "" }
	local cor = info[2]
	local m = Instance.new("Model")
	m.Name = "Barraca_" .. id
	m:SetAttribute("Barraca", id)
	local function L_(x, y, z) return frame * CFrame.new(x, y, z) end
	local chao = peca(m, "Piso", Vector3.new(14, 0.4, 10), L_(0, 0.2, 2), rgb(196, 170, 140), M.Wood, { col = true })
	m.PrimaryPart = chao
	peca(m, "Balcao", Vector3.new(12, 3.4, 2.4), L_(0, 2.1, -1), cor:Lerp(BRANCO, 0.35), M.Wood, { col = true })
	peca(m, "Tampo", Vector3.new(12.6, 0.4, 3), L_(0, 4, -1), BRANCO, M.SmoothPlastic, { col = true })
	peca(m, "Fundo", Vector3.new(12, 8, 0.6), L_(0, 4.4, 6.5), cor:Lerp(ESCURO, 0.2), M.Wood, { col = true })
	for _, sx in ipairs({ -1, 1 }) do
		poste(m, "Poste", L_(sx * 6.3, 0.4, -2.2), 8.2, 0.6, BRANCO, M.Wood, { col = true })
		poste(m, "Poste", L_(sx * 6.3, 0.4, 6.3), 8.2, 0.6, BRANCO, M.Wood, { col = true })
		-- G3: laterais fechadas (o jogador entrava pelo lado e atravessava a barraca)
		peca(m, "Lateral", Vector3.new(0.5, 4.2, 8.5), L_(sx * 6.3, 2.5, 2.05), cor:Lerp(BRANCO, 0.5), M.Wood, { col = true })
	end
	-- G3: barreira invisível sobre o balcão (não dá para pular para dentro da barraca)
	local barreira = peca(m, "Barreira", Vector3.new(13, 6, 9.6), L_(0, 7.4, 2.05), BRANCO, M.SmoothPlastic, { col = true, t = 1, sombra = false })
	barreira.CanQuery = false
	barreira.CanTouch = false
	-- toldo listrado (cunhas alternadas) e franja
	for j = 0, 5 do
		local c = j % 2 == 0 and cor or BRANCO
		peca(m, "Toldo", Vector3.new(14 / 6, 2.2, 10), L_(-7 + (j + 0.5) * 14 / 6, 9.7, 2) * CFrame.Angles(0, math.pi, 0), c, M.Fabric, { forma = "Cunha" })
		peca(m, "Franja", Vector3.new(14 / 6, 0.8, 0.3), L_(-7 + (j + 0.5) * 14 / 6, 8.3, -3), c, M.Fabric, { sombra = false })
	end
	local pl = peca(m, "Placa", Vector3.new(11, 2.8, 0.4), L_(0, 12.4, 6.4), ESCURO, M.SmoothPlastic)
	local t = texto(pl, info[3] .. " " .. info[1], BRANCO, "Front")
	t.Name = "Nome"
	peca(m, "PlacaNeon", Vector3.new(11.4, 0.3, 0.5), L_(0, 13.95, 6.4), cor, M.Neon, { sombra = false })
	-- tapete de pisar (G3 liga o Touched): círculo na frente do balcão
	local tapete = peca(m, "Tapete", Vector3.new(0.3, 7, 7), L_(0, 0.17, -7) * CFrame.Angles(0, 0, math.pi / 2), cor, M.Neon, { forma = "Cyl", sombra = false })
	tapete.CanTouch = true
	tapete:SetAttribute("Barraca", id)
	peca(m, "Aro", Vector3.new(0.2, 8.2, 8.2), L_(0, 0.11, -7) * CFrame.Angles(0, 0, math.pi / 2), BRANCO, M.SmoothPlastic, { forma = "Cyl", sombra = false })
	if id == "lanches" then -- pastel, açaí, cachorro-quente, sorvete no balcão
		local y = 4.2
		peca(m, "Pastel", Vector3.new(2, 0.6, 1.3), L_(-4.5, y + 0.3, -1), rgb(240, 190, 90), M.SmoothPlastic)
		peca(m, "Acai", Vector3.new(1.2, 1.6, 1.6), L_(-1.5, y + 0.6, -1) * CFrame.Angles(0, 0, math.pi / 2), rgb(110, 40, 120), M.SmoothPlastic, { forma = "Cyl" })
		peca(m, "Pao", Vector3.new(2.4, 0.7, 0.9), L_(1.5, y + 0.35, -1), rgb(230, 170, 90), M.SmoothPlastic)
		peca(m, "Salsicha", Vector3.new(2.8, 0.45, 0.45), L_(1.5, y + 0.75, -1) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, math.pi / 2, 0), rgb(200, 80, 60), M.SmoothPlastic, { forma = "Cyl" })
		peca(m, "Casquinha", Vector3.new(1.6, 0.8, 0.8), L_(4.5, y + 0.8, -1) * CFrame.Angles(0, 0, math.pi / 2), rgb(220, 170, 100), M.SmoothPlastic, { forma = "Cyl" })
		peca(m, "Bola", Vector3.new(1.3, 1.3, 1.3), L_(4.5, y + 2, -1), rgb(255, 170, 210), M.SmoothPlastic, { forma = "Ball" })
	elseif id == "pinturas" then
		for j = 0, 3 do peca(m, "Lata", Vector3.new(1.4, 1.2, 1.2), L_(-4.5 + j * 3, 4.9, -1) * CFrame.Angles(0, 0, math.pi / 2), PASTEIS[j + 1], M.SmoothPlastic, { forma = "Cyl" }) end
	elseif id == "fusao" or id == "robux" or id == "rastros" then
		peca(m, "Cristal", Vector3.new(2, 2, 2), L_(0, 5.4, -1) * CFrame.Angles(0.6, 0.6, 0), cor, M.Neon, { sombra = false })
	elseif id == "vender" or id == "bonus" then
		peca(m, "Caixa", Vector3.new(3, 1.4, 2), L_(-3, 4.9, -1), rgb(255, 210, 60), M.SmoothPlastic)
	end
	m.Parent = pai
	return { id = id, model = m, tapete = tapete, cf = tapete.CFrame, placa = t }
end

local function montarPracaV2(h)
	local pasta = Instance.new("Folder")
	pasta.Name = "Praca"
	pasta.Parent = h.model
	for k, id in ipairs(Config.BARRACAS.LISTA) do
		secao(h, "barraca_" .. id, function() h.barracas[id] = barraca(pasta, id, k, MapBuilder.frameBarraca(k)) end)
	end
	h.areas.praca = areaCaixa(pasta, "praca", -95, 95, -110, -40)
	-- fonte do spawn e placa de boas-vindas
	local c = V2.SPAWN
	peca(pasta, "Fonte", Vector3.new(1.2, 26, 26), at(c.X, 0.6, c.Z - 22) * CFrame.Angles(0, 0, math.pi / 2), rgb(200, 205, 220), M.Marble, { forma = "Cyl", col = true })
	peca(pasta, "Agua", Vector3.new(0.3, 23, 23), at(c.X, 1.2, c.Z - 22) * CFrame.Angles(0, 0, math.pi / 2), rgb(90, 190, 255), M.Glass, { forma = "Cyl", t = 0.2 })
	poste(pasta, "Coluna", at(c.X, 1, c.Z - 22), 5, 2, BRANCO, M.Marble)
	peca(pasta, "Jato", Vector3.new(3, 3, 3), at(c.X, 6.5, c.Z - 22), rgb(150, 220, 255), M.Glass, { forma = "Ball", t = 0.3 })
end

local function montarSaguao(h)
	local f = Instance.new("Folder")
	f.Name = "Saguao"
	f.Parent = h.model
	-- arco "LANCE A CHAVE" sobre a plataforma (alto: não atrapalha o voo nem a visão)
	for _, sx in ipairs({ -1, 1 }) do
		poste(f, "PilarArco", at(sx * 14, 0, -8), 18, 2.4, rgb(255, 80, 80), M.SmoothPlastic, { col = true })
	end
	local faixa = peca(f, "Faixa", Vector3.new(30, 4, 1), at(0, 19, -8), rgb(255, 210, 60), M.SmoothPlastic)
	texto(faixa, "🔑 LANCE A CHAVE! 🔑", ESCURO, "Back")
	texto(faixa, "ROUBE UM CARRO", ESCURO, "Front", "GuiFrente")
	-- árvores e postes entre as bases (fora do leque das bases e da praça)
	for i = 0, Config.BASES.QUANTIDADE do
		local a = math.rad(V2.ARCO0 + (i - 0.5) * V2.ARCO_PASSO)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = V2.CENTRO + d * (V2.BASE_RAIO + 22)
		if p.Z < -6 then arvore(f, p.X, p.Z, 1, i) end
		local q = V2.CENTRO + d * 124
		if q.Z < -6 then posteLuz(f, q.X, q.Z, 1, i % 3 == 0) end
	end
	for _, g in ipairs({ 195, 215, 235, 305, 325, 345 }) do -- canteiros na praça (longe da fonte)
		local a = math.rad(g)
		canteiro(f, at(V2.CENTRO.X + math.cos(a) * 60, 0, V2.CENTRO.Z + math.sin(a) * 60) * CFrame.Angles(0, -a + math.pi / 2, 0), 8, 3)
	end
	h.areas.saguao = areaCaixa(f, "saguao", V2.SAGUAO[1], V2.SAGUAO[2], V2.SAGUAO[3], V2.SAGUAO[4])
	-- ROUBE-BONITO-MAPA: bandeiras no arco de largada e pétalas caindo na praça (1 emissor)
	for _, sx in ipairs({ -1, 1 }) do
		poste(f, "Mastro", at(sx * 14, 18, -8), 7, 0.35, BRANCO, M.Metal)
		local bd = peca(f, "Bandeira", Vector3.new(5, 3, 0.15), at(sx * 14, 23.4, -8) * CFrame.Angles(0, sx > 0 and 0 or math.pi, 0) * at(2.7, 0, 0), sx > 0 and rgb(60, 150, 255) or rgb(255, 80, 80), M.Fabric, { sombra = false })
		bd:AddTag("Bandeira")
	end
	local c = V2.SPAWN
	local pe = Corredor.emissor(f, at(c.X, 12, c.Z - 10), Vector3.new(120, 8, 80), { "Petalas", "fumaca", rgb(255, 150, 200), rgb(255, 230, 120), 0.5, { 6, 9 }, 4, { 1, 2 }, Vector3.new(1, -1.2, 0.3), 12, 8, 0, 0.1, 90 })
	h.emissorSaguao = pe
end

-- fora do corredor e do saguão: árvores e morros (enche a vista de cima; nada colide)
local function montarBorda(h)
	local f = Instance.new("Folder")
	f.Name = "Borda"
	f.Parent = h.model
	local k = 0
	for z = 10, 440, 30 do
		for _, sx in ipairs({ -1, 1 }) do
			for j = 0, 2 do
				k = k + 1
				local x = sx * (72 + j * 50 + hash(k) * 24)
				if hash(k * 3) < 0.7 then
					arvore(f, x, z + hash(k * 7) * 16, 0.8 + hash(k * 5) * 0.5, k)
				else
					peca(f, "Morro", Vector3.new(40, 16, 34) * (0.7 + hash(k * 11) * 0.6), at(x, -2, z), rgb(95, 195, 85), M.Grass, { forma = "Ball" })
				end
			end
		end
	end
end

--- Resto do mapa v2. Aceita o handle do essencial (ou `pai`: usa o último handle). Nunca lança.
function MapBuilder.decor(alvo, opts)
	local ehInstancia = alvo == nil or typeof(alvo) == "Instance"
	local h = (not ehInstancia and alvo) or MapBuilder.atual or MapBuilder.essencial(alvo or workspace, opts)
	if h.v1 then return h end
	if opts and opts.falhar then for k, v in pairs(opts.falhar) do h.falhar[k] = v end end
	secao(h, "luz", MapBuilder.luz)
	-- malhas do cenário (ROUBE-BONITO-MAPA): carrega antes do decor (o decor já roda em task.spawn no Boot); se uma
	-- falhar, o Corredor monta as Parts de reserva no lugar dela
	secao(h, "malhas", function() require(script.Parent.Cenario).precarregar() end)
	if h.corredor then
		h.corredor.falhar = h.falhar
		secao(h, "corredor_decor", Corredor.decor, h.corredor)
		secao(h, "predios", Corredor.predios, h.corredor)
		for _, e in ipairs(h.corredor.erros) do table.insert(h.erros, e) end
		h.corredor.erros = {}
	end
	secao(h, "praca", montarPracaV2, h)
	secao(h, "saguao", montarSaguao, h)
	secao(h, "borda", montarBorda, h)
	return h
end

--- Mapa v2 inteiro (essencial + decor), para testes e renders.
function MapBuilder.v2(pai: Instance, opts)
	local h = MapBuilder.essencial(pai, opts)
	return MapBuilder.decor(h, opts)
end

return MapBuilder
