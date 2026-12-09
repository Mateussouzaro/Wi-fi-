-- Corredor (v3, Story: ROUBE-V3-MAPA; antes ROUBE-V2-G1a): o corredor reto de 10 faixas × 40 studs (grama, praia,
-- deserto, floresta, neve, lava, cidade neon, doces, cogumelos, espaço) no estilo "corredor de reinos": paredes altas
-- em degraus (blocos com xadrez nas cores do bioma e friso Neon), pista central elevada com listras acesas, um ARCO
-- temático na entrada de cada faixa, um marco no céu por bioma, enfeites densos no alto das paredes, COBERTURAS
-- (tag "Cobertura") contra o tiro do sniper e UMA torre do sniper no fim do corredor.
-- CONTRATO (G1.0): Corredor.layout() (puro) e o formato do CorredorHandle; posições podem mudar, o formato não.
--   telhados = lista com UMA entrada (a torre): { faixa, de, ate, lado, pos, cf, olho, part "Poleiro1", attachment }.
-- Seções (cada uma em xpcall; falha vai para handle.erros, nunca lança):
--   Corredor.essencial(pai, origem) -> handle: chão, pista, pontos, linha, fundo e as coberturas (jogabilidade).
--   Corredor.decor(handle): placas de tier, arcos, detalhes de chão por faixa e os marcos do céu.
--   Corredor.predios(handle): paredes em degraus com os enfeites (por faixa) e a torre do sniper (Part "Poleiro1"
--     com o Attachment "Poleiro"); preenche telhados[1].part.
--   Corredor.build(pai, origem) = as três (contrato do G1.0).
-- Linha de visão da torre: só peças "Cobertura" bloqueiam o olho -> pontos/pista (tests/test_corredor.lua confere).
-- Arcos, marcos, ladrilhos e frisos são CanQuery = false (não seguram o tiro nem o raio de pouso do voo).
-- ROUBE-BONITO-MAPA: arcos, palmeiras, pinheiros, cristais, cogumelos, pirulitos, planetas e vulcões usam as malhas
-- esculpidas (Modules/Cenario; reserva = as Parts de antes), um GIGANTE por bioma fora das paredes, bandeiras
-- (tag "Bandeira"), neon que pulsa (tag "Pulsar") e planetas que giram (tag "Girar") animados só no cliente
-- (StarterPlayerScripts/AmbienteMapa), e partículas de ambiente por bioma (Corredor.ambiente, ≤ AMBIENTE_MAX).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Faixas = require(RS.Shared.Faixas)
local GB = require(script.Parent.GarageBuilder)
local Cenario = require(script.Parent.Cenario)

local peca, poste, texto = GB.peca, GB.poste, GB.texto
local M = Enum.Material
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local BRANCO, ESCURO = rgb(245, 245, 250), rgb(40, 42, 55)
local function hash(i: number): number
	local s = math.sin(i * 12.9898 + 78.233) * 43758.5453
	return s - math.floor(s)
end
local avisar = warn or print

local Corredor = {}

--- Geometria (studs, coordenadas locais do corredor). DEGRAUS: paredes de cada lado (borda de dentro x0, de fora x1,
--- altura y). PISTA: largura da pista central (topo em PISTA_Y). Torre: centro em Z = fim + TORRE_Z, sacada com topo
--- em POLEIRO_Y; o sniper fica em Z = fim + POLEIRO_Z; olho = pos + OLHO. Coberturas: altura COB_ALTURA0 +
--- COB_ALTURA_PASSO × faixa (mais altas perto da torre, onde o tiro desce mais inclinado), na metade livre da coluna
--- de pontos (ímpar: z0 + COB_Z_IMPAR; par: z0 + COB_Z_PAR) e no centro da divisa das faixas 2..10.
Corredor.GEO = {
	DEGRAUS = { { x0 = 30, x1 = 38, y = 8 }, { x0 = 38, x1 = 47, y = 16 }, { x0 = 47, x1 = 56, y = 26 } },
	LADRILHO = 8, PISTA = 20, PISTA_Y = 0.35,
	TORRE_Z = 14, TORRE_LADO = 14, TORRE_ALTURA = 44, POLEIRO_Y = 26, POLEIRO_Z = 1, OLHO = Vector3.new(0, 3, 0),
	COB_ALTURA0 = 5, COB_ALTURA_PASSO = 0.2, COB_Z_IMPAR = 29, COB_Z_PAR = 11, COB_LARGURA = 7, COB_CENTRO = 8, COB_FUNDO = 3,
	ARCO_RAIO = 37, ARCO_Y = 4, ARCO_Z = 2, FIM = 6,
}
local G = Corredor.GEO

--- Temas por bioma: chão (cor, mat), pista, paredes (xadrez parede[1]/[2], topo[1]/[2]), luz (Neon dos frisos e das
--- listras), arco (2 cores) e o material das paredes. Paleta pedida no brief v3 (cores fortes por zona).
Corredor.TEMAS = {
	grama = { chao = rgb(120, 214, 96), mat = M.Grass, pista = rgb(250, 222, 160), parede = { rgb(222, 150, 100), rgb(196, 122, 78) }, topo = { rgb(110, 210, 80), rgb(84, 182, 64) }, matTopo = M.Grass, matPista = M.Cobblestone, luz = rgb(255, 236, 90), arco = { rgb(255, 120, 150), BRANCO }, predios = { rgb(255, 200, 90) }, destaque = rgb(255, 230, 90) },
	praia = { chao = rgb(248, 222, 150), mat = M.Sand, pista = rgb(205, 150, 100), matPista = M.Wood, parede = { rgb(250, 228, 170), rgb(232, 200, 136) }, topo = { rgb(70, 200, 240), rgb(40, 170, 225) }, matTopo = M.Glass, luz = rgb(0, 230, 255), arco = { rgb(255, 120, 90), rgb(255, 230, 140) }, predios = { rgb(120, 230, 210) }, destaque = rgb(255, 120, 90) },
	deserto = { chao = rgb(236, 180, 100), mat = M.Sandstone, pista = rgb(80, 200, 195), parede = { rgb(232, 176, 104), rgb(206, 146, 84) }, matParede = M.Sandstone, topo = { rgb(245, 210, 140), rgb(228, 186, 116) }, matTopo = M.Sand, luz = rgb(255, 170, 40), arco = { rgb(240, 200, 110), rgb(80, 190, 190) }, predios = { rgb(230, 170, 110) }, destaque = rgb(90, 190, 90) },
	floresta = { chao = rgb(70, 160, 80), mat = M.Grass, pista = rgb(176, 132, 88), matPista = M.Sand, parede = { rgb(108, 140, 74), rgb(86, 116, 60) }, matParede = M.WoodPlanks, topo = { rgb(58, 146, 68), rgb(44, 120, 56) }, matTopo = M.Grass, luz = rgb(170, 255, 90), arco = { rgb(140, 95, 60), rgb(90, 170, 80) }, matArco = M.Wood, predios = { rgb(150, 110, 80) }, destaque = rgb(40, 120, 60) },
	neve = { chao = rgb(240, 248, 255), mat = M.Snow, pista = rgb(196, 232, 255), matPista = M.Glacier, parede = { rgb(170, 214, 250), rgb(136, 190, 240) }, matParede = M.Ice, topo = { rgb(250, 252, 255), rgb(222, 236, 252) }, matTopo = M.Snow, luz = rgb(90, 230, 255), arco = { rgb(120, 210, 255), BRANCO }, matArco = M.Ice, predios = { rgb(180, 210, 255) }, destaque = rgb(120, 200, 255) },
	lava = { chao = rgb(70, 44, 44), mat = M.CrackedLava, pista = rgb(34, 26, 30), matPista = M.Basalt, parede = { rgb(64, 46, 50), rgb(44, 32, 36) }, matParede = M.Basalt, topo = { rgb(78, 54, 52), rgb(255, 110, 30) }, matTopo = M.Basalt, luz = rgb(255, 120, 30), arco = { rgb(60, 40, 44), rgb(200, 50, 30) }, matArco = M.Basalt, predios = { rgb(80, 60, 65) }, destaque = rgb(255, 120, 30) },
	neon = { chao = rgb(50, 50, 78), mat = M.Asphalt, pista = rgb(30, 30, 56), parede = { rgb(56, 44, 104), rgb(36, 30, 76) }, matParede = M.Brick, topo = { rgb(44, 38, 84), rgb(30, 26, 60) }, luz = rgb(255, 60, 200), arco = { rgb(40, 34, 80), rgb(0, 220, 255) }, predios = { rgb(60, 50, 110) }, destaque = rgb(255, 60, 200) },
	doces = { chao = rgb(255, 180, 215), mat = M.SmoothPlastic, pista = rgb(255, 244, 250), parede = { rgb(255, 160, 205), rgb(255, 120, 180) }, topo = { rgb(255, 248, 252), rgb(140, 90, 60) }, luz = rgb(255, 80, 170), arco = { rgb(255, 90, 150), BRANCO }, predios = { rgb(255, 200, 230) }, destaque = rgb(255, 60, 100) },
	cogumelos = { chao = rgb(160, 120, 210), mat = M.Grass, pista = rgb(232, 206, 255), parede = { rgb(150, 110, 206), rgb(122, 86, 180) }, topo = { rgb(90, 206, 170), rgb(64, 176, 146) }, matTopo = M.Grass, luz = rgb(150, 255, 120), arco = { rgb(255, 80, 90), rgb(250, 240, 220) }, predios = { rgb(200, 160, 240) }, destaque = rgb(255, 80, 80) },
	espaco = { chao = rgb(22, 20, 50), mat = M.Slate, pista = rgb(16, 16, 40), parede = { rgb(32, 32, 76), rgb(22, 22, 54) }, matParede = M.Slate, topo = { rgb(44, 42, 96), rgb(28, 26, 66) }, luz = rgb(0, 255, 230), arco = { rgb(60, 50, 120), rgb(0, 200, 255) }, matArco = M.Foil, predios = { rgb(50, 50, 90) }, destaque = rgb(0, 255, 230) },
}

--- Raridade "da placa" da faixa: a de maior peso (empate -> a mais rara).
function Corredor.raridadeDaFaixa(f: number): number
	local melhor, peso = 1, -1
	for r, w in pairs(Faixas.bioma(f).pesos) do
		if w > peso or (w == peso and r > melhor) then melhor, peso = r, w end
	end
	return melhor
end

--- Layout puro (sem Instances), a partir de Config.CORREDOR/SNIPER, em coordenadas locais do corredor (X = largura,
--- Z = 0 na linha de arremesso). -> { faixas = { [f] = { indice, bioma, z0, z1, pontos = { pontoId } } },
---    pontos = { [id] = { id, faixa, pos: Vector3 } }, telhados = { [1] = { faixa, de, ate, pos: Vector3, lado = 0 } },
---    coberturas = { { faixa, pos: Vector3 (centro no chão), tam: Vector3 } }, linha = { z, largura } }.
--- telhados[1] = a torre do fim do corredor; de/ate = a união dos Config.SNIPER.POLEIROS (o Sniper usa o ALCANCE).
function Corredor.layout()
	local C = Config.CORREDOR
	local faixas, pontos, telhados, cobs = {}, {}, {}, {}
	local id = 0
	local function colX(n, k) return -C.LARGURA / 2 + C.LARGURA * (k - 0.5) / n end
	for f = 1, C.FAIXAS do
		local z0, z1 = Faixas.intervaloZ(f)
		local n = Faixas.pontos(f)
		local lista = {}
		for k = 1, n do
			id = id + 1
			local z = z0 + C.FAIXA_COMPRIMENTO * (k % 2 == 0 and 0.65 or 0.35)
			pontos[id] = { id = id, faixa = f, pos = Vector3.new(colX(n, k), 0, z) }
			table.insert(lista, id)
		end
		faixas[f] = { indice = f, bioma = Faixas.bioma(f).id, z0 = z0, z1 = z1, pontos = lista }
		-- coberturas: coluna da esquerda e uma par da direita (na metade sem carro), mais o centro da divisa
		local alt = G.COB_ALTURA0 + G.COB_ALTURA_PASSO * f
		local ks = { 1, (n % 2 == 0) and n or n - 1 }
		if f == 1 then table.insert(ks, 3) end
		for _, k in ipairs(ks) do
			local z = z0 + ((k % 2 == 1) and G.COB_Z_IMPAR or G.COB_Z_PAR)
			table.insert(cobs, { faixa = f, pos = Vector3.new(colX(n, k), 0, z), tam = Vector3.new(G.COB_LARGURA, alt, G.COB_FUNDO) })
		end
		if f > 1 then table.insert(cobs, { faixa = f, pos = Vector3.new(0, 0, z0), tam = Vector3.new(G.COB_CENTRO, alt, G.COB_FUNDO) }) end
	end
	local de, ate = math.huge, -math.huge
	for _, p in ipairs(Config.SNIPER.POLEIROS) do de, ate = math.min(de, p.de), math.max(ate, p.ate) end
	if de == math.huge then de, ate = 2, C.FAIXAS end
	local fim = C.Z0 + C.COMPRIMENTO
	telhados[1] = { faixa = C.FAIXAS, de = de, ate = ate, lado = 0, pos = Vector3.new(0, G.POLEIRO_Y, fim + G.POLEIRO_Z) }
	return { faixas = faixas, pontos = pontos, telhados = telhados, coberturas = cobs, linha = { z = C.Z0, largura = C.LARGURA } }
end

-- roda fn em xpcall; erro vai para h.erros (nunca lança)
local function secao(h, nome, fn, ...)
	local ok, err = xpcall(fn, debug.traceback, ...)
	if not ok then
		table.insert(h.erros, "corredor/" .. nome .. ": " .. tostring(err))
		avisar("[Mapa] seção corredor/" .. nome .. ": " .. tostring(err))
	end
	return ok
end

-- decoração pura: sem colisão, sem toque e sem consulta (não segura tiro nem raio de pouso)
local function soVisual(raiz)
	local lista = raiz:GetDescendants()
	if raiz:IsA("BasePart") then table.insert(lista, raiz) end
	for _, d in ipairs(lista) do
		if d:IsA("BasePart") then d.CanCollide, d.CanTouch, d.CanQuery = false, false, false end
	end
end

-- ------------------------------------------------------------------ enfeites (pé em `b`, CFrame no chão)
local E = {}
function E.arvore(p, b, s)
	poste(p, "Tronco", b, 5 * s, 1.4 * s, rgb(130, 90, 60), M.Wood)
	peca(p, "Copa", Vector3.new(8, 7, 8) * s, b * CFrame.new(0, 7.5 * s, 0), rgb(60, 175, 80), M.Grass, { forma = "Ball" })
	peca(p, "Copa", Vector3.new(5, 5, 5) * s, b * CFrame.new(1.2 * s, 10 * s, 0.8 * s), rgb(100, 210, 90), M.Grass, { forma = "Ball" })
end
function E.flores(p, b, s, k)
	local cs = { rgb(255, 110, 150), rgb(255, 220, 60), rgb(180, 120, 255), BRANCO }
	peca(p, "Moita", Vector3.new(4, 2.4, 4) * s, b * CFrame.new(0, 1 * s, 0), rgb(70, 180, 70), M.SmoothPlastic, { forma = "Ball" })
	for j = 0, 2 do
		peca(p, "Flor", Vector3.new(1.2, 1.2, 1.2), b * CFrame.new((j - 1) * 1.3 * s, 2.2 * s, (j % 2) * 0.8), cs[(k + j) % 4 + 1], M.SmoothPlastic, { forma = "Ball", sombra = false })
	end
end
function E.palmeira(p, b, s, k)
	Cenario.ou(p, "palmeira", b, { altura = 14 * s, pintura = { Tronco = { cor = rgb(176, 120, 70), mat = M.Wood },
		Folhas = { cor = k % 2 == 0 and rgb(50, 190, 80) or rgb(90, 205, 70), mat = M.Grass }, Cocos = { cor = rgb(120, 78, 48), mat = M.Wood } } },
		function(pp) E.palmeiraPartes(pp, b, s, k) end)
end
function E.palmeiraPartes(p, b, s, k)
	local inc = (k % 2 == 0) and 0.12 or -0.12
	local t = b
	for j = 1, 3 do
		t = t * CFrame.Angles(inc, 0, 0)
		poste(p, "Tronco", t, 4.2 * s, (1.5 - j * 0.15) * s, j % 2 == 0 and rgb(170, 120, 70) or rgb(150, 100, 60), M.Wood)
		t = t * CFrame.new(0, 4.2 * s, 0)
	end
	for j = 0, 4 do
		local a = j * math.pi * 2 / 5
		peca(p, "Folha", Vector3.new(1.6, 0.5, 7) * s, t * CFrame.Angles(0, a, 0) * CFrame.Angles(0.35, 0, 0) * CFrame.new(0, 0, -3 * s), rgb(60, 190, 80), M.SmoothPlastic, { forma = "Ball" })
	end
	peca(p, "Coco", Vector3.new(1.3, 1.3, 1.3) * s, t * CFrame.new(0.6, -0.8, 0.4), rgb(120, 80, 50), M.SmoothPlastic, { forma = "Ball", sombra = false })
end
function E.guardasol(p, b, s, k)
	local cs = { rgb(255, 90, 90), rgb(255, 200, 60), rgb(70, 170, 255) }
	poste(p, "Haste", b, 6 * s, 0.3, BRANCO, M.SmoothPlastic)
	peca(p, "Lona", Vector3.new(0.6, 8, 8) * s, b * CFrame.new(0, 6 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), cs[k % 3 + 1], M.Fabric, { forma = "Cyl" })
	peca(p, "Toalha", Vector3.new(3, 0.1, 6), b * CFrame.new(2.5, 0.06, 0), cs[(k + 1) % 3 + 1], M.Fabric, { sombra = false })
end
function E.cacto(p, b, s)
	local v = rgb(70, 170, 80)
	poste(p, "Cacto", b, 8 * s, 2.2 * s, v, M.SmoothPlastic)
	peca(p, "Topo", Vector3.new(2.2, 2.2, 2.2) * s, b * CFrame.new(0, 8 * s, 0), v, M.SmoothPlastic, { forma = "Ball" })
	for _, sx in ipairs({ -1, 1 }) do
		local y = (sx < 0 and 3.5 or 5) * s
		peca(p, "Braco", Vector3.new(2, 1.4, 1.4) * s, b * CFrame.new(sx * 1.8 * s, y, 0), v, M.SmoothPlastic, { forma = "Cyl" })
		poste(p, "Braco", b * CFrame.new(sx * 2.6 * s, y, 0), 2.6 * s, 1.4 * s, v, M.SmoothPlastic)
	end
	peca(p, "Flor", Vector3.new(1, 1, 1), b * CFrame.new(0, 9.1 * s, 0), rgb(255, 90, 150), M.SmoothPlastic, { forma = "Ball", sombra = false })
end
function E.rocha(p, b, s, k, c)
	peca(p, "Rocha", Vector3.new(4.5, 3, 4) * s, b * CFrame.new(0, 1 * s, 0) * CFrame.Angles(0, k, 0.2), c or rgb(200, 140, 90), M.Slate, { forma = "Ball" })
end
function E.pinheiro(p, b, s, k, neve)
	Cenario.ou(p, "pinheiro", b, { altura = 12 * s, pintura = { Tronco = { cor = rgb(110, 75, 50), mat = M.Wood },
		Folhas = { cor = (k or 0) % 2 == 0 and rgb(36, 128, 72) or rgb(50, 150, 80), mat = M.Grass }, Neve = { cor = BRANCO, mat = M.Snow, oculto = not neve } } },
		function(pp) E.pinheiroPartes(pp, b, s, k, neve) end)
end
function E.pinheiroPartes(p, b, s, k, neve)
	poste(p, "Tronco", b, 3 * s, 1.2 * s, rgb(110, 75, 50), M.Wood)
	local v = rgb(40, 130, 70)
	for j = 0, 2 do
		local w = (7 - j * 2) * s
		peca(p, "Galho", Vector3.new(w, 3.2 * s, w), b * CFrame.new(0, (4 + j * 2.8) * s, 0) * CFrame.Angles(0, math.pi / 4 * j, 0), v, M.SmoothPlastic, { forma = "Ball" })
		if neve then peca(p, "Neve", Vector3.new(w * 0.75, 1.2 * s, w * 0.75), b * CFrame.new(0, (5.4 + j * 2.8) * s, 0), BRANCO, M.Snow, { forma = "Ball", sombra = false }) end
	end
end
function E.boneco(p, b, s)
	local n = BRANCO
	peca(p, "Bola", Vector3.new(4.4, 4.4, 4.4) * s, b * CFrame.new(0, 2 * s, 0), n, M.Snow, { forma = "Ball" })
	peca(p, "Bola", Vector3.new(3.4, 3.4, 3.4) * s, b * CFrame.new(0, 5.2 * s, 0), n, M.Snow, { forma = "Ball" })
	peca(p, "Cabeca", Vector3.new(2.6, 2.6, 2.6) * s, b * CFrame.new(0, 7.6 * s, 0), n, M.Snow, { forma = "Ball" })
	peca(p, "Nariz", Vector3.new(1.4, 0.5, 0.5) * s, b * CFrame.new(0, 7.6 * s, -1.4 * s) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 140, 40), M.SmoothPlastic, { forma = "Cyl", sombra = false })
	poste(p, "Chapeu", b * CFrame.new(0, 8.6 * s, 0), 1.8 * s, 1.8 * s, ESCURO, M.SmoothPlastic)
	peca(p, "Aba", Vector3.new(0.3, 2.8, 2.8) * s, b * CFrame.new(0, 8.7 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), ESCURO, M.SmoothPlastic, { forma = "Cyl", sombra = false })
	peca(p, "Cachecol", Vector3.new(2.9, 0.6, 2.9) * s, b * CFrame.new(0, 6.6 * s, 0), rgb(255, 70, 80), M.Fabric, { forma = "Ball", sombra = false })
end
function E.rochaLava(p, b, s, k)
	Cenario.ou(p, "vulcao", b * CFrame.Angles(0, k, 0), { largura = 7 * s, pintura = { Rocha = { cor = rgb(52, 42, 48), mat = M.Basalt },
		Lava = { cor = rgb(255, 110, 20), mat = M.Neon } } }, function(pp) E.rochaLavaPartes(pp, b, s, k) end)
end
function E.rochaLavaPartes(p, b, s, k)
	peca(p, "Rocha", Vector3.new(5, 3.6, 4.6) * s, b * CFrame.new(0, 1.4 * s, 0) * CFrame.Angles(0, k, 0.15), rgb(55, 45, 50), M.Basalt, { forma = "Ball" })
	peca(p, "Brasa", Vector3.new(2.4, 2.4, 2.4) * s, b * CFrame.new(0.9 * s, 2.6 * s, -0.8 * s), rgb(255, 110, 20), M.Neon, { forma = "Ball", sombra = false })
	peca(p, "Poca", Vector3.new(0.12, 7, 7) * s, b * CFrame.new(-2 * s, 0.08, 2 * s) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 150, 30), M.Neon, { forma = "Cyl", sombra = false })
end
function E.posteNeon(p, b, s, k)
	local cs = { rgb(255, 60, 200), rgb(0, 230, 255), rgb(170, 90, 255) }
	poste(p, "Poste", b, 11 * s, 0.6, rgb(30, 30, 45), M.Metal)
	peca(p, "Tubo", Vector3.new(0.5, 9 * s, 0.5), b * CFrame.new(0, 5.5 * s, -0.5), cs[k % 3 + 1], M.Neon, { sombra = false })
	peca(p, "Lampada", Vector3.new(2, 2, 2), b * CFrame.new(0, 11.4 * s, 0), cs[(k + 1) % 3 + 1], M.Neon, { forma = "Ball", sombra = false })
end
function E.bengala(p, b, s, k)
	for j = 0, 5 do
		poste(p, "Bengala", b * CFrame.new(0, j * 1.6 * s, 0), 1.6 * s, 1.4 * s, j % 2 == 0 and rgb(240, 40, 60) or BRANCO, M.SmoothPlastic)
	end
	local topo = b * CFrame.new(0, 9.6 * s, 0)
	peca(p, "Curva", Vector3.new(3.2 * s, 1.4 * s, 1.4 * s), topo * CFrame.new(1 * s, 0.3 * s, 0) * CFrame.Angles(0, 0, -0.35), BRANCO, M.SmoothPlastic, { forma = "Cyl" })
	peca(p, "Ponta", Vector3.new(2 * s, 1.4 * s, 1.4 * s), topo * CFrame.new(2.6 * s, -0.6 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(240, 40, 60), M.SmoothPlastic, { forma = "Cyl" })
end
function E.pirulito(p, b, s, k)
	local cs = { rgb(255, 90, 160), rgb(120, 200, 255), rgb(255, 220, 60), rgb(150, 230, 120) }
	Cenario.ou(p, "pirulito", b, { altura = 12 * s, pintura = { Palito = { cor = BRANCO }, Espiral_A = { cor = cs[k % 4 + 1] },
		Espiral_B = { cor = BRANCO }, Miolo = { cor = cs[k % 4 + 1]:Lerp(BRANCO, 0.5) } } }, function(pp) E.pirulitoPartes(pp, b, s, k) end)
end
function E.pirulitoPartes(p, b, s, k)
	local cs = { rgb(255, 90, 160), rgb(120, 200, 255), rgb(255, 220, 60), rgb(150, 230, 120) }
	poste(p, "Palito", b, 7 * s, 0.5, BRANCO, M.SmoothPlastic)
	peca(p, "Bala", Vector3.new(0.8, 5.5, 5.5) * s, b * CFrame.new(0, 8.5 * s, 0) * CFrame.Angles(0, math.pi / 2, 0), cs[k % 4 + 1], M.SmoothPlastic, { forma = "Cyl" })
	peca(p, "Espiral", Vector3.new(0.9, 3, 3) * s, b * CFrame.new(0, 8.5 * s, 0) * CFrame.Angles(0, math.pi / 2, 0), BRANCO, M.SmoothPlastic, { forma = "Cyl", sombra = false })
	peca(p, "Jujuba", Vector3.new(2.4, 2, 2.4), b * CFrame.new(2.5, 1, 1.5), cs[(k + 2) % 4 + 1], M.Glass, { forma = "Ball", t = 0.15 })
end
function E.cogumelo(p, b, s, k)
	local cs = { rgb(255, 70, 80), rgb(255, 150, 40), rgb(90, 150, 255) }
	Cenario.ou(p, "cogumelo", b, { altura = 11 * s, pintura = { Caule = { cor = rgb(250, 240, 220) }, Chapeu = { cor = cs[k % 3 + 1] },
		Pintas = { cor = BRANCO } } }, function(pp) E.cogumeloPartes(pp, b, s, k) end)
end
function E.cogumeloPartes(p, b, s, k)
	local cs = { rgb(255, 70, 80), rgb(255, 150, 40), rgb(90, 150, 255) }
	poste(p, "Caule", b, 8 * s, 2.4 * s, rgb(250, 240, 220), M.SmoothPlastic)
	local cap = b * CFrame.new(0, 8.6 * s, 0)
	peca(p, "Chapeu", Vector3.new(10, 5, 10) * s, cap, cs[k % 3 + 1], M.SmoothPlastic, { forma = "Ball" })
	for j = 0, 2 do
		local a = j * 2.1 + k
		peca(p, "Pinta", Vector3.new(1.6, 1.6, 1.6) * s, cap * CFrame.new(math.cos(a) * 2.6 * s, 2 * s, math.sin(a) * 2.6 * s), BRANCO, M.SmoothPlastic, { forma = "Ball", sombra = false })
	end
	peca(p, "Mini", Vector3.new(2.6, 1.4, 2.6), b * CFrame.new(2.6, 1.4, 1), cs[(k + 1) % 3 + 1], M.Neon, { forma = "Ball", sombra = false })
end
function E.planeta(p, b, s, k)
	local cs = { rgb(255, 150, 90), rgb(120, 180, 255), rgb(200, 120, 255), rgb(120, 230, 180) }
	local c = b * CFrame.new(0, 14 * s, 0)
	local cor = cs[k % 4 + 1]
	Cenario.ou(p, "planeta", c * CFrame.Angles(0.4, 0, 0.3), { maior = 12 * s, ancora = "centro", tag = "Girar", sombra = false,
		pintura = { Planeta = { cor = cor }, Faixas = { cor = cor:Lerp(BRANCO, 0.45) }, Crateras = { cor = cor:Lerp(ESCURO, 0.4) },
			Anel = { cor = rgb(255, 230, 160), mat = M.Neon } } }, function(pp)
		peca(pp, "Planeta", Vector3.new(7, 7, 7) * s, c, cor, M.SmoothPlastic, { forma = "Ball" })
		peca(pp, "Anel", Vector3.new(0.3, 12, 12) * s, c * CFrame.Angles(0.4, 0, math.pi / 2 + 0.3), rgb(255, 230, 160), M.Neon, { forma = "Cyl", sombra = false })
	end)
	peca(p, "Estrela", Vector3.new(1.2, 1.2, 1.2), b * CFrame.new(1.5, 4 + k % 3, 2), rgb(255, 255, 210), M.Neon, { forma = "Ball", sombra = false })
	peca(p, "Cratera", Vector3.new(0.2, 4, 4), b * CFrame.new(-1.5, 0.08, -1.5) * CFrame.Angles(0, 0, math.pi / 2), rgb(60, 60, 90), M.Slate, { forma = "Cyl", sombra = false })
end
--- Cristal (neve: gelo; espaço: neon). Reserva: 3 prismas + base.
function E.cristal(p, b, s, k, cor, mat)
	cor = cor or rgb(140, 225, 255)
	mat = mat or M.Ice
	Cenario.ou(p, "cristal", b * CFrame.Angles(0, (k or 0) * 0.7, 0), { altura = 9 * s, pintura = { Base = { cor = rgb(96, 100, 140), mat = M.Slate },
		Cristal = { cor = cor, mat = mat } } }, function(pp)
		peca(pp, "Base", Vector3.new(5, 2, 5) * s, b * CFrame.new(0, 0.6 * s, 0), rgb(96, 100, 140), M.Slate, { forma = "Ball" })
		for j = 0, 2 do
			local a = j * 2.1 + (k or 0)
			peca(pp, "Cristal", Vector3.new(1.4, 6 - j * 1.4, 1.4) * s, b * CFrame.new(math.cos(a) * 0.9 * s, (3 - j * 0.6) * s, math.sin(a) * 0.9 * s) * CFrame.Angles(math.cos(a) * 0.35, 0.6, math.sin(a) * 0.35), cor, mat, { sombra = false })
		end
	end)
end
Corredor.ENFEITES = E

-- enfeite da faixa (bioma) no pé b; k = índice para variar; s = escala
local PROPS = {
	grama = function(p, b, k, s) if k % 2 == 0 then E.arvore(p, b, s) else E.flores(p, b, s, k) end end,
	praia = function(p, b, k, s) if k % 3 == 1 then E.guardasol(p, b, s, k) else E.palmeira(p, b, 1.2 * s, k) end end,
	deserto = function(p, b, k, s) if k % 3 == 2 then E.rocha(p, b, s, k) else E.cacto(p, b, s) end end,
	floresta = function(p, b, k, s) E.pinheiro(p, b, s * (1 + (k % 2) * 0.25), k, false) end,
	neve = function(p, b, k, s) if k % 3 == 0 then E.boneco(p, b, s) elseif k % 3 == 1 then E.cristal(p, b, s * 0.8, k) else E.pinheiro(p, b, s, k, true) end end,
	lava = function(p, b, k, s) E.rochaLava(p, b, s, k) end,
	neon = function(p, b, k, s) E.posteNeon(p, b, s, k) end,
	doces = function(p, b, k, s) if k % 2 == 0 then E.bengala(p, b, s, k) else E.pirulito(p, b, s, k) end end,
	cogumelos = function(p, b, k, s) E.cogumelo(p, b, s * (1 + (k % 2) * 0.3), k) end,
	espaco = function(p, b, k, s) if k % 2 == 0 then E.planeta(p, b, s, k) else E.cristal(p, b, s * 0.8, k, k % 4 == 1 and rgb(0, 255, 230) or rgb(200, 120, 255), M.Neon) end end,
}
Corredor.PROPS = PROPS

-- ------------------------------------------------------------------ coberturas (tag "Cobertura")
-- núcleo = bloco colidível e consultável (segura o raio do sniper); o resto é enfeite sem colisão/consulta.
local COB = {
	grama = { rgb(64, 170, 72), M.Grass, function(m, cf, t, k)
		for j = -1, 1 do peca(m, "Flor", Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(j * t.X / 3, t.Y + 0.4, (j % 2) * 0.6), ({ rgb(255, 110, 150), rgb(255, 225, 60), BRANCO })[(j + k) % 3 + 1], M.SmoothPlastic, { forma = "Ball", sombra = false }) end
	end },
	praia = { rgb(196, 146, 90), M.Wood, function(m, cf, t)
		for _, y in ipairs({ 0.25, 0.75 }) do peca(m, "Tabua", Vector3.new(t.X + 0.1, 0.5, t.Z + 0.2), cf * CFrame.new(0, t.Y * y, 0), rgb(130, 90, 55), M.Wood, { sombra = false }) end
		peca(m, "Boia", Vector3.new(0.6, 3, 3), cf * CFrame.new(t.X / 4, t.Y / 2, -t.Z / 2 - 0.2) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 80, 70), M.SmoothPlastic, { forma = "Cyl", sombra = false })
	end },
	deserto = { rgb(226, 182, 122), M.Sandstone, function(m, cf, t)
		peca(m, "Capitel", Vector3.new(t.X + 0.8, 0.8, t.Z + 0.8), cf * CFrame.new(0, t.Y + 0.4, 0), rgb(200, 148, 90), M.Sandstone)
		peca(m, "Friso", Vector3.new(t.X + 0.1, 0.5, t.Z + 0.2), cf * CFrame.new(0, t.Y * 0.6, 0), rgb(70, 190, 190), M.SmoothPlastic, { sombra = false })
	end },
	floresta = { rgb(124, 88, 56), M.Wood, function(m, cf, t)
		for j = 0, 2 do peca(m, "Tora", Vector3.new(t.Z + 0.3, 1.9, 1.9), cf * CFrame.new((j - 1) * 2.2, 1.1 + (j % 2) * 2, 0) * CFrame.Angles(0, math.pi / 2, 0), rgb(200, 160, 110), M.Wood, { forma = "Cyl", sombra = false }) end
		peca(m, "Musgo", Vector3.new(t.X + 0.4, 0.6, t.Z + 0.4), cf * CFrame.new(0, t.Y + 0.3, 0), rgb(80, 170, 70), M.Grass, { sombra = false })
	end },
	neve = { rgb(172, 222, 255), M.Ice, function(m, cf, t)
		peca(m, "Neve", Vector3.new(t.X + 1, 1.6, t.Z + 1), cf * CFrame.new(0, t.Y + 0.2, 0), BRANCO, M.Snow, { forma = "Ball", sombra = false })
	end },
	lava = { rgb(56, 44, 50), M.Basalt, function(m, cf, t)
		peca(m, "Fenda", Vector3.new(0.5, t.Y * 0.7, t.Z + 0.2), cf * CFrame.new(-t.X / 5, t.Y * 0.45, 0) * CFrame.Angles(0, 0, 0.3), rgb(255, 110, 20), M.Neon, { sombra = false })
		peca(m, "Brasa", Vector3.new(t.X + 0.1, 0.4, t.Z + 0.2), cf * CFrame.new(0, 0.6, 0), rgb(255, 140, 30), M.Neon, { sombra = false })
	end },
	neon = { rgb(96, 96, 118), M.Concrete, function(m, cf, t, k)
		peca(m, "Listra", Vector3.new(t.X + 0.1, 0.6, t.Z + 0.2), cf * CFrame.new(0, t.Y * 0.55, 0), k % 2 == 0 and rgb(255, 60, 200) or rgb(0, 230, 255), M.Neon, { sombra = false })
		peca(m, "Lampada", Vector3.new(1.4, 0.8, 1.4), cf * CFrame.new(0, t.Y + 0.4, 0), rgb(255, 220, 60), M.Neon, { sombra = false })
	end },
	doces = { rgb(255, 96, 150), M.SmoothPlastic, function(m, cf, t)
		peca(m, "Chocolate", Vector3.new(t.X + 0.6, 1, t.Z + 0.6), cf * CFrame.new(0, t.Y + 0.3, 0), rgb(110, 62, 40), M.SmoothPlastic)
		peca(m, "Glace", Vector3.new(t.X + 0.1, 0.7, t.Z + 0.2), cf * CFrame.new(0, t.Y - 0.6, 0), BRANCO, M.SmoothPlastic, { sombra = false })
		peca(m, "Cereja", Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(t.X / 4, t.Y + 1.4, 0), rgb(230, 30, 50), M.SmoothPlastic, { forma = "Ball", sombra = false })
	end },
	cogumelos = { rgb(246, 236, 216), M.SmoothPlastic, function(m, cf, t, k)
		local cap = cf * CFrame.new(0, t.Y + 0.3, 0)
		peca(m, "Chapeu", Vector3.new(t.X + 2.5, 2.6, t.Z + 3), cap, ({ rgb(255, 70, 80), rgb(255, 150, 40), rgb(90, 150, 255) })[k % 3 + 1], M.SmoothPlastic, { forma = "Ball" })
		for j = -1, 1, 2 do peca(m, "Pinta", Vector3.new(1.1, 1.1, 1.1), cap * CFrame.new(j * t.X / 4, 0.9, -0.6), BRANCO, M.SmoothPlastic, { forma = "Ball", sombra = false }) end
	end },
	espaco = { rgb(72, 82, 124), M.DiamondPlate, function(m, cf, t)
		for _, sx in ipairs({ -1, 1 }) do peca(m, "Aresta", Vector3.new(0.4, 0.4, t.Z + 0.2), cf * CFrame.new(sx * (t.X / 2 - 0.1), t.Y + 0.05, 0), rgb(0, 255, 230), M.Neon, { sombra = false }) end
		peca(m, "Faixa", Vector3.new(t.X + 0.1, 0.5, t.Z + 0.2), cf * CFrame.new(0, t.Y * 0.5, 0), rgb(255, 200, 40), M.SmoothPlastic, { sombra = false })
	end },
}

local function coberturas(h)
	local porFaixa = {}
	for i, c in ipairs(h.coberturas) do
		local fx = h.faixas[c.faixa]
		if not porFaixa[c.faixa] then
			local pasta = Instance.new("Folder")
			pasta.Name = "Coberturas"
			pasta.Parent = fx.model or h.model
			porFaixa[c.faixa] = pasta
		end
		local st = COB[fx.bioma] or COB.grama
		local m = Instance.new("Model")
		m.Name = "Cobertura"
		m:SetAttribute("Faixa", c.faixa)
		local cf = h.cf * CFrame.new(c.pos)
		local nucleo = peca(m, "Nucleo", c.tam, cf * CFrame.new(0, c.tam.Y / 2, 0), st[1], st[2], { col = true })
		nucleo:AddTag("Cobertura")
		nucleo:SetAttribute("Cobertura", true)
		m.PrimaryPart = nucleo
		local enfeite = Instance.new("Model")
		enfeite.Name = "Enfeite"
		st[3](enfeite, cf, c.tam, i)
		soVisual(enfeite)
		enfeite.Parent = m
		m.Parent = porFaixa[c.faixa]
		c.part, c.model, c.cf = nucleo, m, cf
	end
end

-- ------------------------------------------------------------------ essencial
local function faixaChao(h, f)
	local C = Config.CORREDOR
	local fx = h.faixas[f]
	local T = Corredor.TEMAS[fx.bioma]
	local m = Instance.new("Model")
	m.Name = "Faixa" .. f
	m:SetAttribute("Faixa", f)
	m:SetAttribute("Bioma", fx.bioma)
	local zc = (fx.z0 + fx.z1) / 2
	local L = C.FAIXA_COMPRIMENTO
	local function P(x, y, z) return h.cf * CFrame.new(x, y, z) end
	fx.chao = peca(m, "Chao", Vector3.new(C.LARGURA, 1, L), P(0, -0.45, zc), T.chao, T.mat, { col = true })
	-- xadrez do chão fora da pista (ladrilhos 10 × 10, finos e só visuais)
	local enf = Instance.new("Model")
	enf.Name = "Piso"
	local c2 = T.chao:Lerp(BRANCO, 0.22)
	for _, sx in ipairs({ -1, 1 }) do
		for col = 0, 1 do
			for lin = 0, 3 do
				if (col + lin + f) % 2 == 0 then
					peca(enf, "Ladrilho", Vector3.new(10, 0.05, 10), P(sx * (G.PISTA / 2 + 5 + col * 10), 0.07, fx.z0 + 5 + lin * 10), c2, T.mat, { sombra = false })
				end
			end
		end
	end
	-- pista central elevada com listras acesas nas bordas e traços no meio
	local py = G.PISTA_Y
	peca(m, "Pista", Vector3.new(G.PISTA, py, L), P(0, py / 2 + 0.05, zc), T.pista, T.matPista or M.SmoothPlastic, { col = true })
	for _, sx in ipairs({ -1, 1 }) do
		peca(enf, "Listra", Vector3.new(0.6, 0.06, L), P(sx * (G.PISTA / 2 - 0.4), py + 0.08, zc), T.luz, M.Neon, { sombra = false })
	end
	for j = 0, 1 do
		peca(enf, "Traco", Vector3.new(0.5, 0.06, 7), P(0, py + 0.08, fx.z0 + 10 + j * 20), BRANCO, M.SmoothPlastic, { sombra = false })
	end
	soVisual(enf)
	enf.Parent = m
	local r = Corredor.raridadeDaFaixa(f)
	local rc = Config.RARIDADES[r].cor2 or Config.RARIDADES[r].cor
	if f > 1 then
		peca(m, "Divisa", Vector3.new(C.LARGURA, 0.08, 1), P(0, py + 0.1, fx.z0), rc, M.Neon, { sombra = false })
	end
	fx.cor = rc
	-- pontos (âncoras de carro): tapete na cor da raridade (acima da pista), Attachment "Carro" no centro
	for _, id in ipairs(fx.pontos) do
		local pt = h.pontos[id]
		local pp = peca(m, "Ponto" .. id, Vector3.new(8, 0.7, 13), pt.cf * CFrame.new(0, 0.1, 0), T.chao:Lerp(BRANCO, 0.45), M.SmoothPlastic, { sombra = false })
		pp.CanTouch = false
		pp.CanQuery = false
		pp:SetAttribute("PontoId", id)
		pp:SetAttribute("Faixa", f)
		local a = Instance.new("Attachment")
		a.Name = "Carro"
		a.Parent = pp
		pt.part = pp
	end
	m.Parent = h.model
	fx.model = m
end

--- Monta a parte essencial (já parentada em `pai`) e devolve o CorredorHandle. Nunca lança.
--- origem: CFrame da linha de arremesso (Z local cresce corredor adentro). opts.falhar = { [secao] = true } (testes).
--- -> CorredorHandle = Corredor.layout() + { model, cf, erros, linha.cf, pontos[id].cf/part, faixas[f].model/chao/cor,
---    coberturas[i].part/model/cf }
function Corredor.essencial(pai: Instance, origem: CFrame?, opts)
	opts = opts or {}
	local h = Corredor.layout()
	local cf = origem or CFrame.new()
	h.cf = cf
	h.erros = {}
	h.falhar = opts.falhar or {}
	for _, p in pairs(h.pontos) do p.cf = cf * CFrame.new(p.pos) end
	for _, t in ipairs(h.telhados) do
		t.cf = cf * CFrame.lookAt(t.pos, t.pos - Vector3.new(0, 0, 1))
		t.olho = (cf * CFrame.new(t.pos + G.OLHO)).Position
	end
	h.linha.cf = cf * CFrame.new(0, 0, h.linha.z)
	local m = Instance.new("Model")
	m.Name = "Corredor"
	m.Parent = pai
	h.model = m
	local function teste(nome) if h.falhar[nome] then error("falha de teste: " .. nome) end end
	for f = 1, #h.faixas do
		secao(h, "faixa" .. f, function() teste("faixa"); faixaChao(h, f) end)
	end
	secao(h, "linha", function()
		teste("linha")
		local C = Config.CORREDOR
		local l = peca(m, "LinhaArremesso", Vector3.new(C.LARGURA, 0.14, 1.4), h.linha.cf * CFrame.new(0, G.PISTA_Y + 0.1, 0), BRANCO, M.Neon, { sombra = false })
		h.linha.part = l
		for k = 0, 11 do -- xadrez de largada logo antes da linha
			peca(l, "Xadrez", Vector3.new(C.LARGURA / 12, 0.1, 1.2), h.linha.cf * CFrame.new(-C.LARGURA / 2 + (k + 0.5) * C.LARGURA / 12, 0.08, -1.3), k % 2 == 0 and ESCURO or BRANCO, M.SmoothPlastic, { sombra = false })
		end
		local fim = C.Z0 + C.COMPRIMENTO
		local fundo = peca(m, "Fundo", Vector3.new(C.LARGURA, 8, 2), cf * CFrame.new(0, 4, fim + 1), rgb(36, 44, 90), M.SmoothPlastic, { col = true })
		local pl = peca(m, "PlacaFim", Vector3.new(26, 3.4, 0.4), cf * CFrame.new(0, 4, fim - 0.2), ESCURO, M.SmoothPlastic)
		texto(pl, "⭐ FIM DO CORREDOR ⭐", rgb(0, 255, 230), "Front")
		local _ = fundo
		-- área do corredor: caixa invisível, sem colisão nem consulta
		local area = peca(m, "Area", Vector3.new(C.LARGURA, 20, C.COMPRIMENTO), cf * CFrame.new(0, 10, C.Z0 + C.COMPRIMENTO / 2), BRANCO, M.SmoothPlastic, { t = 1 })
		area.CanQuery = false
		h.area = area
	end)
	secao(h, "coberturas", function() teste("coberturas"); coberturas(h) end)
	return h
end

-- ------------------------------------------------------------------ arcos (um por faixa, na entrada)
local function disco(p, nome, d, esp, cf, cor, mat) -- cilindro com o eixo em Z (de frente para o corredor)
	return peca(p, nome, Vector3.new(esp, d, d), cf * CFrame.Angles(0, math.pi / 2, 0), cor, mat or M.SmoothPlastic, { forma = "Cyl", sombra = false })
end
local function barra(p, d, cf, ang, comp, larg, cor, mat) -- barra no plano XY girada `ang`
	return peca(p, "Barra", Vector3.new(comp, larg, d), cf * CFrame.Angles(0, 0, ang), cor, mat or M.Neon, { sombra = false })
end
local EMBLEMA = {
	grama = function(p, c, T)
		peca(p, "Miolo", Vector3.new(4.5, 4.5, 4.5), c, rgb(255, 220, 60), M.SmoothPlastic, { forma = "Ball" })
		for j = 0, 5 do local a = j * math.pi / 3 peca(p, "Petala", Vector3.new(3.4, 3.4, 2), c * CFrame.new(math.cos(a) * 3.6, math.sin(a) * 3.6, 0.3), T.arco[1], M.SmoothPlastic, { forma = "Ball" }) end
	end,
	praia = function(p, c)
		peca(p, "Miolo", Vector3.new(3.4, 3.4, 3.4), c, rgb(255, 170, 60), M.SmoothPlastic, { forma = "Ball" })
		for j = 0, 4 do local a = math.pi / 2 + j * 2 * math.pi / 5 barra(p, 1.6, c * CFrame.new(math.cos(a) * 3, math.sin(a) * 3, 0), a, 5, 2.2, rgb(255, 130, 70), M.SmoothPlastic) end
	end,
	deserto = function(p, c)
		disco(p, "Sol", 9, 1, c, rgb(255, 170, 40), M.Neon)
		disco(p, "Centro", 6, 1.2, c, rgb(255, 230, 140), M.SmoothPlastic)
	end,
	floresta = function(p, c)
		peca(p, "Bolota", Vector3.new(5, 6, 5), c * CFrame.new(0, -0.6, 0), rgb(170, 110, 60), M.Wood, { forma = "Ball" })
		peca(p, "Chapeu", Vector3.new(6, 2.6, 6), c * CFrame.new(0, 2, 0), rgb(110, 75, 45), M.Wood, { forma = "Ball" })
	end,
	neve = function(p, c)
		for j = 0, 2 do barra(p, 0.8, c, j * math.pi / 3, 11, 1, rgb(120, 230, 255)) end
	end,
	lava = function(p, c)
		peca(p, "Joia", Vector3.new(4.5, 4.5, 4.5), c * CFrame.Angles(0, 0, math.pi / 4), rgb(255, 120, 20), M.Neon, { sombra = false })
		for _, sx in ipairs({ -1, 1 }) do barra(p, 2, c * CFrame.new(sx * 3.6, 2.6, 0), sx * -0.5, 2.2, 5.5, rgb(40, 30, 34), M.Basalt) end
	end,
	neon = function(p, c)
		for j, d in ipairs({ { -1.2, 2.4, -0.5 }, { 0.6, 0, -0.5 }, { -0.6, -2.4, -0.5 } }) do barra(p, 0.8, c * CFrame.new(d[1], d[2], 0), d[3] + (j == 2 and 0.9 or 0), 5, 1.2, rgb(255, 230, 60)) end
	end,
	doces = function(p, c, T)
		disco(p, "Rosquinha", 10, 2.4, c, rgb(255, 120, 180), M.SmoothPlastic)
		disco(p, "Furo", 3.6, 2.6, c, T.arco[1]:Lerp(ESCURO, 0.6), M.SmoothPlastic)
	end,
	cogumelos = function(p, c)
		poste(p, "Caule", c * CFrame.new(0, -3, 0), 3, 2, rgb(250, 240, 220), M.SmoothPlastic)
		peca(p, "Chapeu", Vector3.new(9, 5, 6), c * CFrame.new(0, 1, 0), rgb(255, 70, 80), M.SmoothPlastic, { forma = "Ball" })
	end,
	espaco = function(p, c)
		peca(p, "Planetinha", Vector3.new(5, 5, 5), c, rgb(200, 120, 255), M.SmoothPlastic, { forma = "Ball" })
		peca(p, "Anel", Vector3.new(0.4, 10, 10), c * CFrame.Angles(0.3, 0, math.pi / 2 + 0.4), rgb(0, 255, 230), M.Neon, { forma = "Cyl", sombra = false })
	end,
}
Corredor.EMBLEMA = EMBLEMA

local function arco(pai, h, f)
	local fx = h.faixas[f]
	local T = Corredor.TEMAS[fx.bioma]
	local m = Instance.new("Model")
	m.Name = "Arco"
	local zc = fx.z0 + G.ARCO_Z
	local R, cy, N = G.ARCO_RAIO, G.ARCO_Y, 13
	local corda = 2 * math.sin(math.pi / (2 * N))
	local matA = T.matArco or M.SmoothPlastic
	Cenario.ou(m, "arco", h.cf * CFrame.new(0, cy, zc), { largura = 2 * (R + 2.5), pintura = { Pedra_A = { cor = T.arco[1], mat = matA },
		Pedra_B = { cor = T.arco[2], mat = matA }, Luz = { cor = T.luz, mat = M.Neon, tag = "Pulsar" } } }, function(mm)
		for i = 0, N - 1 do
			local a = math.pi * (i + 0.5) / N
			local giro = CFrame.Angles(0, 0, a + math.pi / 2)
			peca(mm, "Bloco", Vector3.new(R * corda + 0.7, 5, 4), h.cf * CFrame.new(math.cos(a) * R, cy + math.sin(a) * R, zc) * giro, i % 2 == 0 and T.arco[1] or T.arco[2], matA)
			local r2 = R - 3
			local aro = peca(mm, "Aro", Vector3.new(r2 * corda + 0.3, 1, 4.6), h.cf * CFrame.new(math.cos(a) * r2, cy + math.sin(a) * r2, zc) * giro, T.luz, M.Neon, { sombra = false })
			if i % 3 == 0 then aro:AddTag("Pulsar") end
		end
	end)
	local topo = h.cf * CFrame.new(0, cy + R + 5, zc - 0.5)
	EMBLEMA[fx.bioma](m, topo, T)
	local pl = peca(m, "Nome", Vector3.new(16, 3.6, 0.6), h.cf * CFrame.new(0, cy + R - 6.5, zc), T.arco[1]:Lerp(ESCURO, 0.35), M.SmoothPlastic)
	local nome = string.upper(Faixas.bioma(f).nome)
	texto(pl, nome, BRANCO, "Back", "GuiTras")
	texto(pl, nome, BRANCO, "Front")
	soVisual(m)
	m.Parent = pai
	return m
end

-- ------------------------------------------------------------------ gigantes (um por bioma, fora das paredes)
local GIGANTES = {
	grama = function(p, b, k) E.arvore(p, b, 4.2) end,
	praia = function(p, b, k) E.palmeira(p, b, 3.4, k) E.palmeira(p, b * CFrame.new(14, 0, 10) * CFrame.Angles(0, 2, 0), 2.6, k + 1) end,
	floresta = function(p, b, k) E.pinheiro(p, b, 4.2, k, false) E.pinheiro(p, b * CFrame.new(-16, 0, 8), 3.2, k + 1, false) end,
	neve = function(p, b, k) E.cristal(p, b, 4.5, k) end,
	lava = function(p, b, k) E.rochaLava(p, b, 15, k) end,
	doces = function(p, b, k) E.pirulito(p, b, 4.2, k) E.pirulito(p, b * CFrame.new(-15, 0, 6), 3, k + 1) end,
	cogumelos = function(p, b, k) E.cogumelo(p, b, 4.5, k) E.cogumelo(p, b * CFrame.new(16, 0, -8), 2.6, k + 1) end,
	espaco = function(p, b, k) E.cristal(p, b, 4.5, k, rgb(0, 255, 230), M.Neon) end,
}
Corredor.GIGANTES = GIGANTES

-- ------------------------------------------------------------------ decoração por faixa
local function faixaDecor(h, f)
	local C = Config.CORREDOR
	local fx = h.faixas[f]
	local T = Corredor.TEMAS[fx.bioma]
	local pasta = Instance.new("Model")
	pasta.Name = "Enfeites"
	local function P(x, y, z) return h.cf * CFrame.new(x, y, z) end
	local D1 = G.DEGRAUS[1]
	-- placa do tier: em cima do 1º degrau, no começo da faixa, virada para quem arremessa, nos dois lados
	local r = Corredor.raridadeDaFaixa(f)
	local R = Config.RARIDADES[r]
	local nomes = {}
	for rr = 1, #Config.RARIDADES do if fx.bioma and Faixas.bioma(f).pesos[rr] then table.insert(nomes, Config.RARIDADES[rr].nome) end end
	for _, sx in ipairs({ -1, 1 }) do
		local b = P(sx * (D1.x0 + 4), D1.y + 0.4, fx.z0 + 6)
		for _, dx in ipairs({ -2.6, 2.6 }) do poste(pasta, "PostePlaca", b * CFrame.new(dx, 0, 0), 8, 0.5, ESCURO, M.Metal) end
		local pl = peca(pasta, "Placa", Vector3.new(7, 4.4, 0.5), b * CFrame.new(0, 9.6, 0), R.cor, M.SmoothPlastic)
		local t = texto(pl, "FAIXA " .. f .. " · " .. string.upper(Faixas.bioma(f).nome), r == 7 and R.cor2 or BRANCO, "Front")
		t.Size = UDim2.fromScale(1, 0.5)
		local t2 = Instance.new("TextLabel")
		t2.Name = "Raridade"
		t2.Size, t2.Position = UDim2.fromScale(1, 0.45), UDim2.fromScale(0, 0.52)
		t2.BackgroundTransparency, t2.TextScaled, t2.Font = 1, true, Enum.Font.FredokaOne
		t2.Text, t2.TextColor3, t2.TextStrokeTransparency = table.concat(nomes, " · "), BRANCO, 0.3
		t2.Parent = t.Parent
		pl:SetAttribute("Faixa", f)
		pl:SetAttribute("Raridade", r)
		peca(pasta, "PlacaNeon", Vector3.new(7.4, 0.4, 0.6), b * CFrame.new(0, 12, 0), Config.RARIDADES[r].cor2 or R.cor:Lerp(BRANCO, 0.4), M.Neon, { sombra = false }):AddTag("Pulsar")
	end
	arco(pasta, h, f)
	local gig = GIGANTES[fx.bioma]
	if gig then -- landmark gigante fora das paredes (lado alternado), visível de longe por cima dos degraus
		local lado = f % 2 == 1 and 1 or -1
		gig(pasta, P(lado * 84, 0, (fx.z0 + fx.z1) / 2) * CFrame.Angles(0, f * 1.3, 0), f)
	end
	-- detalhe de chão/parede por tema (sem colisão)
	local zc = (fx.z0 + fx.z1) / 2
	if fx.bioma == "lava" then
		for j = 0, 3 do -- rachaduras de lava no chão (fora da pista) e cascatas de lava nas paredes
			local sx = j % 2 == 0 and -1 or 1
			peca(pasta, "Rachadura", Vector3.new(1, 0.06, 9), P(sx * (17 + math.floor(j / 2) * 6), 0.08, (j < 2) and fx.z0 + 4 or fx.z1 - 4) * CFrame.Angles(0, 1.1 + j * 0.4, 0), rgb(255, 120, 30), M.Neon, { sombra = false })
		end
		for _, sx in ipairs({ -1, 1 }) do
			peca(pasta, "Brilho", Vector3.new(0.3, 0.6, C.FAIXA_COMPRIMENTO), P(sx * (D1.x0 - 0.2), 0.35, zc), rgb(255, 90, 20), M.Neon, { sombra = false })
			for j = 0, 1 do
				peca(pasta, "Cascata", Vector3.new(0.3, D1.y, 2.4), P(sx * (D1.x0 - 0.25), D1.y / 2, fx.z0 + 12 + j * 16), rgb(255, 110, 20), M.Neon, { sombra = false })
			end
		end
	elseif fx.bioma == "neon" then
		for _, sx in ipairs({ -1, 1 }) do
			local pl = peca(pasta, "Letreiro", Vector3.new(0.4, 4, 14), P(sx * (G.DEGRAUS[2].x0 - 0.3), 11.5, zc), rgb(20, 16, 40), M.SmoothPlastic)
			texto(pl, sx < 0 and "★ TURBO ★" or "♦ NITRO ♦", sx < 0 and rgb(255, 60, 200) or rgb(0, 230, 255), sx < 0 and "Right" or "Left")
		end
	elseif fx.bioma == "espaco" then
		for j = 1, 16 do
			peca(pasta, "Estrela", Vector3.new(0.9, 0.06, 0.9), P(-28 + hash(j * 3 + f) * 56, 0.42, fx.z0 + hash(j * 5 + f) * 40), rgb(255, 255, 220), M.Neon, { sombra = false })
		end
	elseif fx.bioma == "praia" then
		for _, sx in ipairs({ -1, 1 }) do
			peca(pasta, "Espuma", Vector3.new(0.5, 0.3, C.FAIXA_COMPRIMENTO), P(sx * (G.DEGRAUS[1].x1 - 0.4), G.DEGRAUS[1].y + 0.6, zc), BRANCO, M.SmoothPlastic, { sombra = false })
		end
	elseif fx.bioma == "doces" then
		for j = 0, 5 do
			peca(pasta, "Granulado", Vector3.new(0.5, 0.06, 2), P((j % 2 == 0 and -1 or 1) * (14 + (j % 3) * 5), 0.1, fx.z0 + 4 + j * 6) * CFrame.Angles(0, j, 0), ({ rgb(255, 240, 90), rgb(120, 200, 255), BRANCO })[j % 3 + 1], M.SmoothPlastic, { sombra = false })
		end
	end
	soVisual(pasta)
	pasta.Parent = fx.model or h.model
end

-- ------------------------------------------------------------------ marcos do céu (um por bioma)
local function nuvem(p, c, s)
	for j, d in ipairs({ { 0, 0, 7 }, { 5, -1, 5.5 }, { -5.5, -1.2, 5 } }) do
		peca(p, "Nuvem", Vector3.new(d[3], d[3] * 0.8, d[3]) * s, c * CFrame.new(d[1] * s, d[2] * s, j * 0.3), BRANCO, M.SmoothPlastic, { forma = "Ball", sombra = false })
	end
end
local MARCO = {
	grama = function(p, c)
		peca(p, "Sol", Vector3.new(22, 22, 22), c, rgb(255, 225, 60), M.Neon, { forma = "Ball", sombra = false })
		for j = 0, 9 do local a = j * math.pi / 5 barra(p, 1, c * CFrame.new(math.cos(a) * 17, math.sin(a) * 17, 2), a, 8, 2.4, rgb(255, 170, 40)) end
		nuvem(p, c * CFrame.new(-16, -12, -6), 1.3)
		nuvem(p, c * CFrame.new(18, -9, -5), 1)
	end,
	praia = function(p, c)
		peca(p, "Bola", Vector3.new(22, 22, 22), c, BRANCO, M.SmoothPlastic, { forma = "Ball", sombra = false })
		for j, cor in ipairs({ rgb(255, 70, 70), rgb(255, 210, 40), rgb(40, 140, 255) }) do
			peca(p, "Gomo", Vector3.new(4, 22.3, 22.3), c * CFrame.Angles(0, j * math.pi / 3, 0), cor, M.SmoothPlastic, { forma = "Cyl", sombra = false })
		end
		nuvem(p, c * CFrame.new(15, -11, -4), 1.2)
	end,
	deserto = function(p, c)
		disco(p, "Poente", 30, 1, c, rgb(255, 150, 50), M.Neon)
		for j = 1, 4 do peca(p, "Listra", Vector3.new(32, 0.6 + j * 0.5, 0.6), c * CFrame.new(0, -2 - j * 3, -0.8), rgb(250, 190, 120), M.SmoothPlastic, { sombra = false }) end
	end,
	floresta = function(p, c)
		peca(p, "Ilha", Vector3.new(22, 12, 20), c * CFrame.new(0, -5, 0), rgb(130, 95, 70), M.Slate, { forma = "Ball", sombra = false })
		peca(p, "Grama", Vector3.new(1.6, 22, 22), c * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 170, 70), M.Grass, { forma = "Cyl", sombra = false })
		E.pinheiro(p, c * CFrame.new(-4, 1.4, 0), 1.6, 1, false)
		E.arvore(p, c * CFrame.new(5, 1.4, 2), 1.1)
		peca(p, "Cachoeira", Vector3.new(3, 16, 0.6), c * CFrame.new(6, -10, -9), rgb(110, 210, 255), M.Neon, { sombra = false, t = 0.2 })
	end,
	neve = function(p, c)
		for j = 0, 2 do barra(p, 1.2, c, j * math.pi / 3, 26, 2, rgb(170, 240, 255)) end
		for j = 0, 2 do barra(p, 1.2, c * CFrame.new(0, 0, 0.4), j * math.pi / 3 + math.pi / 6, 12, 1.4, BRANCO) end
		for j, cor in ipairs({ rgb(90, 255, 170), rgb(0, 220, 255), rgb(220, 120, 255) }) do
			peca(p, "Aurora", Vector3.new(90, 3, 0.6), c * CFrame.new(0, 14 + j * 4, 30) * CFrame.Angles(0, 0, 0.12 * (j - 2)), cor, M.Neon, { sombra = false, t = 0.35 })
		end
	end,
	lava = function(p, c)
		disco(p, "Coroa", 32, 0.6, c * CFrame.new(0, 0, 1), rgb(255, 100, 20), M.Neon)
		peca(p, "Eclipse", Vector3.new(24, 24, 24), c, rgb(30, 20, 24), M.SmoothPlastic, { forma = "Ball", sombra = false })
		for j = 0, 1 do
			local m0 = c * CFrame.new(-26 + j * 50, 12 - j * 6, -4)
			peca(p, "Meteoro", Vector3.new(3, 3, 3), m0, rgb(255, 160, 40), M.Neon, { forma = "Ball", sombra = false })
			barra(p, 1, m0 * CFrame.new(-4, 2.6, 0), -0.6, 8, 1, rgb(255, 90, 20))
		end
	end,
	neon = function(p, c)
		for j, d in ipairs({ { 32, rgb(255, 60, 200) }, { 27, rgb(24, 16, 50) }, { 21, rgb(0, 230, 255) }, { 16, rgb(24, 16, 50) }, { 10, rgb(170, 90, 255) }, { 5, rgb(24, 16, 50) } }) do
			disco(p, "Portal", d[1], 0.6, c * CFrame.new(0, 0, -j * 0.5), d[2], (j % 2 == 1) and M.Neon or M.SmoothPlastic)
		end
	end,
	doces = function(p, c)
		local cores = { rgb(255, 70, 70), rgb(255, 160, 40), rgb(255, 230, 60), rgb(90, 220, 110), rgb(70, 160, 255), rgb(170, 100, 255) }
		local N = 9
		for b, cor in ipairs(cores) do
			local r = 30 - (b - 1) * 2.2
			for i = 0, N - 1 do
				local a = math.pi * (i + 0.5) / N
				peca(p, "Arco-iris", Vector3.new(2 * r * math.sin(math.pi / (2 * N)) + 0.5, 2.2, 1), c * CFrame.new(math.cos(a) * r, math.sin(a) * r - 12, 0) * CFrame.Angles(0, 0, a + math.pi / 2), cor, M.Neon, { sombra = false })
			end
		end
		nuvem(p, c * CFrame.new(-27, -12, -2), 1.3)
		nuvem(p, c * CFrame.new(27, -12, -2), 1.3)
	end,
	cogumelos = function(p, c)
		peca(p, "Lua", Vector3.new(22, 22, 22), c, rgb(255, 150, 220), M.SmoothPlastic, { forma = "Ball", sombra = false })
		for j = 0, 2 do
			local a = j * 2.1
			peca(p, "Mancha", Vector3.new(4, 4, 4), c * CFrame.new(math.cos(a) * 6, math.sin(a) * 6, -8.5), rgb(255, 230, 250), M.Neon, { forma = "Ball", sombra = false })
			peca(p, "Esporo", Vector3.new(2, 2, 2), c * CFrame.new(-18 + j * 17, -14 + (j % 2) * 26, -3), rgb(150, 255, 120), M.Neon, { forma = "Ball", sombra = false })
		end
	end,
	espaco = function(p, c)
		Cenario.ou(p, "planeta", c * CFrame.Angles(0.35, 0, 0.25), { maior = 90, ancora = "centro", tag = "Girar", sombra = false,
			pintura = { Planeta = { cor = rgb(140, 100, 255), mat = M.SmoothPlastic }, Faixas = { cor = rgb(255, 170, 120) },
				Crateras = { cor = rgb(90, 60, 170) }, Anel = { cor = rgb(0, 255, 230), mat = M.Neon } } }, function(pp)
			peca(pp, "Planeta", Vector3.new(50, 50, 50), c, rgb(140, 100, 255), M.SmoothPlastic, { forma = "Ball", sombra = false })
			peca(pp, "Anel", Vector3.new(1, 84, 84), c * CFrame.Angles(0.35, 0, math.pi / 2 + 0.25), rgb(0, 255, 230), M.Neon, { forma = "Cyl", sombra = false })
		end)
		peca(p, "Lua", Vector3.new(12, 12, 12), c * CFrame.new(-48, 22, -10), rgb(255, 230, 160), M.SmoothPlastic, { forma = "Ball", sombra = false })
		for j = 1, 8 do peca(p, "Estrela", Vector3.new(1.6, 1.6, 1.6), c * CFrame.new(-60 + hash(j) * 120, -10 + hash(j * 7) * 60, -20), rgb(255, 255, 220), M.Neon, { forma = "Ball", sombra = false }) end
	end,
}
Corredor.MARCO = MARCO

--- Posição local do marco do céu da faixa f: à frente da faixa, alto, alternando os lados (o do espaço atrás da torre).
function Corredor.posMarco(f: number): Vector3
	local C = Config.CORREDOR
	local _, z1 = Faixas.intervaloZ(f)
	if f == C.FAIXAS then return Vector3.new(0, 78, z1 + 80) end
	local lado = f % 2 == 1 and -1 or 1
	return Vector3.new(lado * (26 + (f % 3) * 6), 56 + (f % 3) * 7, z1 + 55)
end

local function ceu(h)
	h.marcos = {}
	local pasta = Instance.new("Folder")
	pasta.Name = "Ceu"
	pasta.Parent = h.model
	for f, fx in ipairs(h.faixas) do
		local m = Instance.new("Model")
		m.Name = "Marco_" .. fx.bioma
		m:SetAttribute("Faixa", f)
		local p = Corredor.posMarco(f)
		MARCO[fx.bioma](m, h.cf * CFrame.new(p))
		soVisual(m)
		m.Parent = pasta
		h.marcos[f] = m
	end
end

-- ------------------------------------------------------------------ partículas de ambiente (baratas)
-- Uma caixa invisível por emissor (Shape Box/Volume), Rate baixo. Texturas embutidas do Roblox (rbxasset://, sem
-- upload). AMBIENTE_MAX = teto de emissores do mapa inteiro (tests/test_bonito_mapa.lua confere), RATE_MAX por emissor.
Corredor.AMBIENTE_MAX, Corredor.RATE_MAX = 30, 10
local TEX = { brilho = "rbxasset://textures/particles/sparkles_main.dds", fumaca = "rbxasset://textures/particles/smoke_main.dds",
	faisca = "rbxasset://textures/particles/fire_sparks_main.dds" }
Corredor.TEX = TEX
local function seq(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function fade(t0) return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, t0), NumberSequenceKeypoint.new(0.8, t0), NumberSequenceKeypoint.new(1, 1) }) end
local function cores(a, b) return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) }) end
-- { nome, textura, cor1, cor2, tamanho, vida{min,max}, rate, velocidade{min,max}, aceleração, y da caixa, altura da caixa,
--   brilho (LightEmission), transparência, giro (RotSpeed) }
local AMB = {
	grama = { { "Folhas", "fumaca", rgb(120, 200, 70), rgb(255, 200, 60), 0.6, { 6, 9 }, 4, { 1, 2 }, Vector3.new(1.2, -1.6, 0.4), 22, 8, 0, 0.1, 90 } },
	praia = { { "Brilhos", "brilho", BRANCO, rgb(120, 240, 255), 0.7, { 1, 2 }, 6, { 0, 0.5 }, Vector3.new(0, 0.3, 0), 9, 2, 1, 0.1, 0 } },
	deserto = { { "VentoAreia", "fumaca", rgb(240, 200, 140), rgb(230, 170, 100), 4, { 3, 5 }, 3, { 8, 12 }, Vector3.new(0, 0.2, 0), 2, 3, 0, 0.75, 20 } },
	floresta = { { "Vagalumes", "brilho", rgb(220, 255, 120), rgb(150, 255, 90), 0.4, { 4, 7 }, 5, { 0.5, 1.2 }, Vector3.new(0, 0.15, 0), 5, 8, 1, 0, 0 } },
	neve = { { "Neve", "fumaca", BRANCO, rgb(220, 240, 255), 0.5, { 7, 10 }, 8, { 1, 2 }, Vector3.new(0.6, -2.2, 0), 26, 4, 0.2, 0.05, 40 } },
	lava = { { "Brasas", "faisca", rgb(255, 200, 60), rgb(255, 70, 20), 0.35, { 2, 4 }, 8, { 3, 6 }, Vector3.new(0.4, 1.5, 0), 1, 2, 1, 0, 0 } },
	neon = { { "PoeiraNeon", "brilho", rgb(255, 60, 200), rgb(0, 230, 255), 0.35, { 3, 5 }, 6, { 0.3, 1 }, Vector3.new(0, 0.2, 0), 8, 10, 1, 0.1, 0 } },
	doces = { { "Granulado", "fumaca", rgb(255, 90, 160), rgb(120, 220, 255), 0.35, { 6, 9 }, 6, { 1, 2 }, Vector3.new(0, -2.4, 0), 24, 4, 0.3, 0, 160 } },
	cogumelos = { { "Esporos", "fumaca", rgb(160, 255, 140), rgb(255, 150, 230), 0.5, { 5, 8 }, 5, { 0.4, 1 }, Vector3.new(0, 0.6, 0), 3, 4, 0.8, 0.2, 30 } },
	espaco = { { "Estrelas", "brilho", rgb(255, 255, 220), rgb(120, 220, 255), 0.8, { 2, 3 }, 6, { 0, 0.2 }, Vector3.new(0, 0, 0), 14, 18, 1, 0, 0 } },
}
Corredor.AMB = AMB

--- Emissor de ambiente numa caixa invisível (já parentada em `pai`). -> ParticleEmitter
function Corredor.emissor(pai, cf: CFrame, tam: Vector3, e)
	local caixa = peca(pai, "Ambiente_" .. e[1], tam, cf, BRANCO, M.SmoothPlastic, { t = 1, sombra = false })
	caixa.CanQuery = false
	local pe = Instance.new("ParticleEmitter")
	pe.Name = e[1]
	pe.Texture = TEX[e[2]]
	pe.Color = cores(e[3], e[4])
	pe.Size = seq(e[5], e[5] * 0.6)
	pe.Lifetime = NumberRange.new(e[6][1], e[6][2])
	pe.Rate = math.min(e[7], Corredor.RATE_MAX)
	pe.Speed = NumberRange.new(e[8][1], e[8][2])
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = e[9]
	pe.LightEmission = e[12]
	pe.LightInfluence = e[12] > 0.5 and 0 or 1
	pe.Transparency = fade(e[13])
	pe.RotSpeed = NumberRange.new(-e[14], e[14])
	pe.Rotation = NumberRange.new(0, 360)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Parent = caixa
	return pe
end

--- Um emissor por faixa (cobre a largura e o comprimento da faixa) + 1 no saguão. h.emissores = lista. Nunca lança.
function Corredor.ambiente(h)
	local C = Config.CORREDOR
	local pasta = Instance.new("Folder")
	pasta.Name = "Ambiente"
	pasta.Parent = h.model
	h.emissores = {}
	for f, fx in ipairs(h.faixas) do
		for _, e in ipairs(AMB[fx.bioma] or {}) do
			if #h.emissores >= Corredor.AMBIENTE_MAX then break end
			local zc = (fx.z0 + fx.z1) / 2
			table.insert(h.emissores, Corredor.emissor(pasta, h.cf * CFrame.new(0, e[10], zc), Vector3.new(C.LARGURA + 20, e[11], C.FAIXA_COMPRIMENTO), e))
		end
	end
end

--- Placas de tier, arcos, detalhes por faixa e os marcos do céu. Cada faixa isolada. Nunca lança.
function Corredor.decor(h)
	for f = 1, #h.faixas do
		secao(h, "decor" .. f, function()
			if h.falhar and h.falhar.decor then error("falha de teste: decor") end
			faixaDecor(h, f)
		end)
	end
	secao(h, "ceu", function()
		if h.falhar and h.falhar.ceu then error("falha de teste: ceu") end
		ceu(h)
	end)
	secao(h, "ambiente", function()
		if h.falhar and h.falhar.ambiente then error("falha de teste: ambiente") end
		Corredor.ambiente(h)
	end)
end

-- ------------------------------------------------------------------ paredes em degraus (por faixa) e torre
local function paredeLado(h, f, sx, pai)
	local C = Config.CORREDOR
	local fx = h.faixas[f]
	local T = Corredor.TEMAS[fx.bioma]
	local L = C.FAIXA_COMPRIMENTO
	local zc = (fx.z0 + fx.z1) / 2
	local function P(x, y, z) return h.cf * CFrame.new(sx * x, y, z) end
	local m = Instance.new("Model")
	m.Name = sx < 0 and "ParedeEsq" or "ParedeDir"
	m:SetAttribute("Faixa", f)
	local vis = Instance.new("Model")
	vis.Name = "Acabamento"
	local nT = math.floor(L / G.LADRILHO)
	local yAnt = 0
	for d, D in ipairs(G.DEGRAUS) do
		local w = D.x1 - D.x0
		local bloco = peca(m, "Degrau" .. d, Vector3.new(w, D.y, L), P(D.x0 + w / 2, D.y / 2, zc), T.parede[1], T.matParede or M.SmoothPlastic, { col = true })
		if d == 1 then m.PrimaryPart = bloco end
		peca(m, "Topo" .. d, Vector3.new(w, 0.4, L), P(D.x0 + w / 2, D.y + 0.2, zc), T.topo[1], T.matTopo or M.SmoothPlastic, { col = true })
		local hf = D.y - yAnt
		for i = 0, nT - 1 do
			local z = fx.z0 + (i + 0.5) * G.LADRILHO
			if ((f - 1) * nT + i + d) % 2 == 0 then
				peca(vis, "Xadrez", Vector3.new(0.2, hf, G.LADRILHO), P(D.x0 - 0.1, yAnt + hf / 2, z), T.parede[2], T.matParede or M.SmoothPlastic, { sombra = false })
			else
				peca(vis, "XadrezTopo", Vector3.new(w, 0.1, G.LADRILHO), P(D.x0 + w / 2, D.y + 0.45, z), T.topo[2], T.matTopo or M.SmoothPlastic, { sombra = false })
			end
		end
		peca(vis, "Friso", Vector3.new(0.6, 0.6, L), P(D.x0 + 0.3, D.y + 0.5, zc), T.luz, M.Neon, { sombra = false })
		yAnt = D.y
	end
	soVisual(vis)
	vis.Parent = m
	-- enfeites temáticos no alto dos degraus (densos, escala crescendo para fora)
	local en = Instance.new("Model")
	en.Name = "Enfeites"
	local fn = PROPS[fx.bioma]
	local k = (f * 31 + (sx > 0 and 17 or 0))
	local linhas = { { 1, 0.6, { 12, 30 } }, { 2, 0.85, { 6, 20, 34 } }, { 3, 1, { 13, 27 } } }
	for _, ln in ipairs(linhas) do
		local D = G.DEGRAUS[ln[1]]
		for _, dz in ipairs(ln[3]) do
			k += 1
			local x = (D.x0 + D.x1) / 2 + (ln[1] == 1 and 1.5 or (hash(k * 3) - 0.5) * 2)
			fn(en, P(x, D.y + 0.5, fx.z0 + dz + (hash(k) - 0.5) * 3) * CFrame.Angles(0, hash(k * 13) * 6.28, 0), k, ln[2])
		end
	end
	-- bandeira no alto do 3º degrau (tremula no cliente: tag "Bandeira", dobradiça na borda -X local)
	local D3 = G.DEGRAUS[3]
	local pe = P(D3.x1 - 2, D3.y + 0.4, fx.z0 + 20)
	poste(en, "Mastro", pe, 12, 0.4, BRANCO, M.Metal)
	local bd = peca(en, "Bandeira", Vector3.new(6, 3.6, 0.15), pe * CFrame.new(0, 10, 0) * CFrame.Angles(0, sx > 0 and 0 or math.pi, 0) * CFrame.new(3.2, 0, 0), T.arco[1], M.Fabric, { sombra = false })
	bd:AddTag("Bandeira")
	soVisual(en)
	en.Parent = m
	m.Parent = pai
	return m
end

local function torre(h)
	local C = Config.CORREDOR
	local fim = C.Z0 + C.COMPRIMENTO
	local tl = h.telhados[1]
	local m = Instance.new("Model")
	m.Name = "TorreSniper"
	local zc = fim + G.TORRE_Z
	local LT, HT, PY = G.TORRE_LADO, G.TORRE_ALTURA, G.POLEIRO_Y
	local function P(x, y, z) return h.cf * CFrame.new(x, y, z) end
	local AZUL, AZUL2, LUZ = rgb(34, 54, 120), rgb(230, 236, 255), rgb(0, 200, 255)
	local base = peca(m, "Base", Vector3.new(24, 6, 24), P(0, 3, zc), rgb(28, 36, 70), M.Concrete, { col = true })
	m.PrimaryPart = base
	peca(m, "Degrau", Vector3.new(19, 3, 19), P(0, 7.5, zc), rgb(40, 50, 96), M.Concrete, { col = true })
	peca(m, "Corpo", Vector3.new(LT, HT - 9, LT), P(0, 9 + (HT - 9) / 2, zc), AZUL, M.SmoothPlastic, { col = true })
	peca(m, "Cornija", Vector3.new(LT + 3, 2, LT + 3), P(0, HT + 1, zc), rgb(24, 30, 64), M.SmoothPlastic, { col = true })
	local vis = Instance.new("Model")
	vis.Name = "Acabamento"
	local frente = zc - LT / 2
	local lt = 3.5
	for i = 0, 3 do
		for j = 0, math.floor((HT - 9) / lt) - 1 do
			if (i + j) % 2 == 0 then
				peca(vis, "Xadrez", Vector3.new(lt, lt, 0.2), P(-LT / 2 + (i + 0.5) * lt, 9 + (j + 0.5) * lt, frente - 0.1), AZUL2, M.SmoothPlastic, { sombra = false })
			end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do -- frisos acesos nas quinas
		peca(vis, "Quina", Vector3.new(0.6, HT - 9, 0.6), P(sx * (LT / 2 + 0.1), 9 + (HT - 9) / 2, frente - 0.1), LUZ, M.Neon, { sombra = false })
	end
	poste(vis, "Antena", P(0, HT + 2, zc), 16, 1.2, rgb(180, 185, 200), M.Metal)
	peca(vis, "Farol", Vector3.new(2.6, 2.6, 2.6), P(0, HT + 18.5, zc), rgb(255, 50, 60), M.Neon, { forma = "Ball", sombra = false })
	peca(vis, "Farol", Vector3.new(2, 2, 2), P(0, HT + 13, zc), rgb(50, 120, 255), M.Neon, { forma = "Ball", sombra = false })
	-- sacada do sniper: topo em POLEIRO_Y, borda de dentro em fim; aberta para o corredor (sem parapeito na frente)
	local fundoS = frente - (fim)
	local sac = peca(m, "Poleiro1", Vector3.new(12, 1, fundoS), P(0, PY - 0.5, fim + fundoS / 2), rgb(40, 60, 120), M.DiamondPlate, { col = true })
	peca(m, "Console", Vector3.new(8, 3, fundoS - 1), P(0, PY - 2.5, fim + fundoS / 2 + 0.5), rgb(28, 36, 70), M.Concrete, { col = true })
	local a = Instance.new("Attachment")
	a.Name = "Poleiro"
	a.CFrame = sac.CFrame:ToObjectSpace(tl.cf)
	a.Parent = sac
	sac:SetAttribute("Poleiro", 1)
	tl.part, tl.attachment = sac, a
	for _, sx in ipairs({ -1, 1 }) do
		peca(vis, "Grade", Vector3.new(0.3, 1.6, fundoS), P(sx * 5.9, PY + 0.8, fim + fundoS / 2), BRANCO, M.Metal)
		peca(vis, "Sirene", Vector3.new(1.6, 1.6, 1.6), P(sx * 6, PY + 7.9, fim + 0.6), sx < 0 and rgb(255, 50, 60) or rgb(50, 120, 255), M.Neon, { forma = "Ball", sombra = false })
	end
	peca(vis, "Toldo", Vector3.new(13, 0.6, fundoS + 1), P(0, PY + 7.3, fim + fundoS / 2), AZUL, M.SmoothPlastic)
	peca(vis, "ToldoLuz", Vector3.new(13.2, 0.3, 0.4), P(0, PY + 7, fim - 0.3), LUZ, M.Neon, { sombra = false })
	local pl = peca(vis, "PlacaPolicia", Vector3.new(12, 3.4, 0.4), P(0, PY + 10.5, frente - 0.4), rgb(30, 60, 140), M.SmoothPlastic)
	texto(pl, "🚓 POLÍCIA", BRANCO, "Front")
	soVisual(vis)
	vis.Parent = m
	m.Parent = h.model
	h.torre = m
	return m
end
Corredor.torre = torre

--- Paredes em degraus dos dois lados (uma por faixa e lado, com os enfeites) e a torre do sniper. Nunca lança.
--- h.predios = os 20 modelos de parede (PrimaryPart = 1º degrau); h.torre = a torre (PrimaryPart = Base).
function Corredor.predios(h)
	local pasta = Instance.new("Folder")
	pasta.Name = "Paredes"
	pasta.Parent = h.model
	h.predios = {}
	for f = 1, #h.faixas do
		secao(h, "paredes" .. f, function()
			if h.falhar and h.falhar.predios then error("falha de teste: predios") end
			for _, sx in ipairs({ -1, 1 }) do table.insert(h.predios, paredeLado(h, f, sx, pasta)) end
		end)
	end
	secao(h, "torre", function()
		if h.falhar and h.falhar.torre then error("falha de teste: torre") end
		torre(h)
	end)
end

--- Monta tudo (contrato do G1.0): essencial + decor + paredes/torre. -> CorredorHandle.
function Corredor.build(pai: Instance, origem: CFrame?, opts)
	local h = Corredor.essencial(pai, origem, opts)
	Corredor.decor(h)
	Corredor.predios(h)
	return h
end

return Corredor
