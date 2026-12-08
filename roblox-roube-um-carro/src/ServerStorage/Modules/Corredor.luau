-- Corredor (v2, plan-v2 §2; design/brief-v2.md §2-3; Story: ROUBE-V2-G1a): o corredor reto de 10 faixas × 40 studs
-- (grama, praia, deserto, floresta, neve, lava, cidade neon, doces, cogumelos, espaço), linha de arremesso, 50 âncoras
-- de ponto (6/5/4), prédios dos dois lados e 3 poleiros de sniper (telhados das faixas 3, 6, 9).
-- CONTRATO (G1.0): Corredor.layout() (puro) e o formato do CorredorHandle; posições podem mudar, o formato não.
-- Seções (cada uma em xpcall; falha vai para handle.erros, nunca lança):
--   Corredor.essencial(pai, origem) -> handle: chão das faixas, margens, muretas, linha, faixas de divisa e pontos.
--   Corredor.decor(handle): placas de tier, enfeites temáticos por faixa e o fundo (planeta).
--   Corredor.predios(handle): prédios dos dois lados e as torres da polícia com o poleiro (Part "Poleiro<k>" com o
--     Attachment "Poleiro"); preenche telhados[k].part.
--   Corredor.build(pai, origem) = as três (contrato do G1.0).
-- Linha de visão dos poleiros: nada colidível/consultável entre o olho (pos + OLHO) e os pontos das faixas [de, ate]
-- (tests/test_corredor.lua confere). Por isso o miolo do corredor não tem enfeite alto: os enfeites ficam nas margens.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Faixas = require(RS.Shared.Faixas)
local GB = require(script.Parent.GarageBuilder)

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

--- Geometria (studs, coordenadas locais do corredor): margem temática entre a mureta e os prédios; prédios de
--- PREDIO_X0 a PREDIO_X1; poleiro (sacada da torre) com a borda de dentro em POLEIRO_X; olho do sniper = pos + OLHO.
Corredor.GEO = {
	MURETA = 1.5, MURETA_ALTURA = 1.2, MARGEM_X1 = 38, PREDIO_X0 = 38, PREDIO_X1 = 58,
	POLEIRO_X = 35, POLEIRO_Y = 30, OLHO = Vector3.new(0, 3, 0), FIM = 6,
}
local G = Corredor.GEO

--- Temas por bioma: chão (cor, material), margem, mureta, paleta de prédios, cor de destaque e o enfeite.
Corredor.TEMAS = {
	grama = { chao = rgb(120, 214, 96), mat = M.Grass, margem = rgb(96, 190, 80), mureta = rgb(150, 120, 90), predios = { rgb(255, 200, 90), rgb(255, 140, 120), rgb(120, 200, 255) }, destaque = rgb(255, 230, 90) },
	praia = { chao = rgb(248, 222, 150), mat = M.Sand, margem = rgb(70, 190, 240), matMargem = M.Glass, mureta = rgb(240, 240, 235), predios = { rgb(120, 230, 210), rgb(255, 170, 150), rgb(255, 230, 140) }, destaque = rgb(255, 120, 90) },
	deserto = { chao = rgb(236, 180, 100), mat = M.Sandstone, margem = rgb(220, 160, 90), mureta = rgb(190, 120, 70), predios = { rgb(230, 170, 110), rgb(250, 210, 150), rgb(210, 140, 100) }, destaque = rgb(90, 190, 90) },
	floresta = { chao = rgb(70, 160, 80), mat = M.Grass, margem = rgb(55, 130, 65), mureta = rgb(120, 90, 60), predios = { rgb(150, 110, 80), rgb(120, 200, 140), rgb(200, 170, 120) }, destaque = rgb(40, 120, 60) },
	neve = { chao = rgb(240, 248, 255), mat = M.Snow, margem = rgb(200, 230, 250), matMargem = M.Ice, mureta = rgb(170, 210, 240), predios = { rgb(180, 210, 255), rgb(240, 240, 255), rgb(200, 180, 255) }, destaque = rgb(120, 200, 255) },
	lava = { chao = rgb(58, 40, 44), mat = M.Basalt, margem = rgb(255, 110, 30), matMargem = M.Neon, mureta = rgb(45, 40, 45), predios = { rgb(80, 60, 65), rgb(110, 70, 60), rgb(60, 50, 60) }, destaque = rgb(255, 120, 30) },
	neon = { chao = rgb(50, 50, 78), mat = M.Asphalt, margem = rgb(35, 35, 60), mureta = rgb(60, 60, 90), predios = { rgb(60, 50, 110), rgb(40, 60, 100), rgb(90, 50, 120) }, destaque = rgb(255, 60, 200) },
	doces = { chao = rgb(255, 180, 215), mat = M.SmoothPlastic, margem = rgb(255, 235, 245), mureta = rgb(255, 120, 170), predios = { rgb(255, 200, 230), rgb(190, 240, 255), rgb(255, 240, 170) }, destaque = rgb(255, 60, 100) },
	cogumelos = { chao = rgb(160, 120, 210), mat = M.Grass, margem = rgb(120, 90, 180), mureta = rgb(100, 70, 140), predios = { rgb(200, 160, 240), rgb(150, 220, 200), rgb(240, 170, 210) }, destaque = rgb(255, 80, 80) },
	espaco = { chao = rgb(22, 20, 50), mat = M.Slate, margem = rgb(20, 20, 40), mureta = rgb(60, 60, 100), predios = { rgb(50, 50, 90), rgb(70, 50, 110), rgb(40, 60, 100) }, destaque = rgb(0, 255, 230) },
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
---    pontos = { [id] = { id, faixa, pos: Vector3 } }, telhados = { [k] = { faixa, de, ate, pos: Vector3, lado } },
---    linha = { z, largura } }. telhados[k].pos = onde o sniper fica (em cima da sacada); olho = pos + GEO.OLHO.
function Corredor.layout()
	local C = Config.CORREDOR
	local faixas, pontos, telhados = {}, {}, {}
	local id = 0
	for f = 1, C.FAIXAS do
		local z0, z1 = Faixas.intervaloZ(f)
		local n = Faixas.pontos(f)
		local lista = {}
		for k = 1, n do
			id = id + 1
			local x = -C.LARGURA / 2 + C.LARGURA * (k - 0.5) / n
			local z = z0 + C.FAIXA_COMPRIMENTO * (k % 2 == 0 and 0.65 or 0.35)
			pontos[id] = { id = id, faixa = f, pos = Vector3.new(x, 0, z) }
			table.insert(lista, id)
		end
		faixas[f] = { indice = f, bioma = Faixas.bioma(f).id, z0 = z0, z1 = z1, pontos = lista }
	end
	for k, p in ipairs(Config.SNIPER.POLEIROS) do
		local z0, z1 = Faixas.intervaloZ(p.faixa)
		local lado = k % 2 == 0 and 1 or -1
		telhados[k] = { faixa = p.faixa, de = p.de, ate = p.ate, lado = lado, pos = Vector3.new(lado * (G.POLEIRO_X + 0.5), G.POLEIRO_Y, (z0 + z1) / 2) }
	end
	return { faixas = faixas, pontos = pontos, telhados = telhados, linha = { z = C.Z0, largura = C.LARGURA } }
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

-- ------------------------------------------------------------------ enfeites (pé em `b`, CFrame no chão)
local E = {}
function E.arvore(p, b, s)
	poste(p, "Tronco", b, 5 * s, 1.4 * s, rgb(130, 90, 60), M.Wood)
	peca(p, "Copa", Vector3.new(8, 7, 8) * s, b * CFrame.new(0, 7.5 * s, 0), rgb(60, 175, 80), M.SmoothPlastic, { forma = "Ball" })
	peca(p, "Copa", Vector3.new(5, 5, 5) * s, b * CFrame.new(1.2 * s, 10 * s, 0.8 * s), rgb(100, 210, 90), M.SmoothPlastic, { forma = "Ball" })
end
function E.flores(p, b, s, k)
	local cs = { rgb(255, 110, 150), rgb(255, 220, 60), rgb(180, 120, 255), BRANCO }
	peca(p, "Moita", Vector3.new(4, 2.4, 4) * s, b * CFrame.new(0, 1 * s, 0), rgb(70, 180, 70), M.SmoothPlastic, { forma = "Ball" })
	for j = 0, 2 do
		peca(p, "Flor", Vector3.new(1.2, 1.2, 1.2), b * CFrame.new((j - 1) * 1.3 * s, 2.2 * s, (j % 2) * 0.8), cs[(k + j) % 4 + 1], M.SmoothPlastic, { forma = "Ball", sombra = false })
	end
end
function E.palmeira(p, b, s, k)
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
	poste(p, "Palito", b, 7 * s, 0.5, BRANCO, M.SmoothPlastic)
	peca(p, "Bala", Vector3.new(0.8, 5.5, 5.5) * s, b * CFrame.new(0, 8.5 * s, 0) * CFrame.Angles(0, math.pi / 2, 0), cs[k % 4 + 1], M.SmoothPlastic, { forma = "Cyl" })
	peca(p, "Espiral", Vector3.new(0.9, 3, 3) * s, b * CFrame.new(0, 8.5 * s, 0) * CFrame.Angles(0, math.pi / 2, 0), BRANCO, M.SmoothPlastic, { forma = "Cyl", sombra = false })
	peca(p, "Jujuba", Vector3.new(2.4, 2, 2.4), b * CFrame.new(2.5, 1, 1.5), cs[(k + 2) % 4 + 1], M.Glass, { forma = "Ball", t = 0.15 })
end
function E.cogumelo(p, b, s, k)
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
	peca(p, "Planeta", Vector3.new(7, 7, 7) * s, c, cs[k % 4 + 1], M.SmoothPlastic, { forma = "Ball" })
	peca(p, "Anel", Vector3.new(0.3, 12, 12) * s, c * CFrame.Angles(0.4, 0, math.pi / 2 + 0.3), rgb(255, 230, 160), M.Neon, { forma = "Cyl", sombra = false })
	peca(p, "Estrela", Vector3.new(1.2, 1.2, 1.2), b * CFrame.new(1.5, 4 + k % 3, 2), rgb(255, 255, 210), M.Neon, { forma = "Ball", sombra = false })
	peca(p, "Cratera", Vector3.new(0.2, 4, 4), b * CFrame.new(-1.5, 0.08, -1.5) * CFrame.Angles(0, 0, math.pi / 2), rgb(60, 60, 90), M.Slate, { forma = "Cyl", sombra = false })
end
Corredor.ENFEITES = E

-- enfeite da faixa (bioma) no pé b; k = índice para variar
local PROPS = {
	grama = function(p, b, k) if k % 2 == 0 then E.arvore(p, b, 1) else E.flores(p, b, 1, k) end end,
	praia = function(p, b, k) if k % 3 == 1 then E.guardasol(p, b, 1, k) else E.palmeira(p, b, 1.3, k) end end,
	deserto = function(p, b, k) if k % 3 == 2 then E.rocha(p, b, 1, k) else E.cacto(p, b, 1) end end,
	floresta = function(p, b, k) E.pinheiro(p, b, 1 + (k % 2) * 0.25, k, false) end,
	neve = function(p, b, k) if k % 2 == 0 then E.boneco(p, b, 1) else E.pinheiro(p, b, 1, k, true) end end,
	lava = function(p, b, k) E.rochaLava(p, b, 1, k) end,
	neon = function(p, b, k) E.posteNeon(p, b, 1, k) end,
	doces = function(p, b, k) if k % 2 == 0 then E.bengala(p, b, 1, k) else E.pirulito(p, b, 1, k) end end,
	cogumelos = function(p, b, k) E.cogumelo(p, b, 1 + (k % 2) * 0.3, k) end,
	espaco = function(p, b, k) E.planeta(p, b, 1, k) end,
}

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
	local mw = G.MARGEM_X1 - C.LARGURA / 2
	for _, sx in ipairs({ -1, 1 }) do
		peca(m, "Margem", Vector3.new(mw, 1, L), P(sx * (C.LARGURA / 2 + mw / 2), -0.45, zc), T.margem, T.matMargem or T.mat, { col = true })
		peca(m, "Mureta", Vector3.new(G.MURETA, G.MURETA_ALTURA, L), P(sx * (C.LARGURA / 2 + G.MURETA / 2), G.MURETA_ALTURA / 2, zc), T.mureta, M.SmoothPlastic, { col = true })
	end
	local r = Corredor.raridadeDaFaixa(f)
	local rc = Config.RARIDADES[r].cor2 or Config.RARIDADES[r].cor
	if f > 1 then
		peca(m, "Divisa", Vector3.new(C.LARGURA, 0.12, 1), P(0, 0.08, fx.z0), rc, M.Neon, { sombra = false })
	end
	fx.cor = rc
	-- pontos (âncoras de carro): tapete fino na cor da raridade, Attachment "Carro" no centro
	for _, id in ipairs(fx.pontos) do
		local pt = h.pontos[id]
		local pp = peca(m, "Ponto" .. id, Vector3.new(8, 0.1, 13), pt.cf * CFrame.new(0, 0.1, 0), T.chao:Lerp(BRANCO, 0.45), M.SmoothPlastic, { sombra = false })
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
--- -> CorredorHandle = Corredor.layout() + { model, cf, erros, linha.cf, pontos[id].cf/part, faixas[f].model/chao/cor }
function Corredor.essencial(pai: Instance, origem: CFrame?, opts)
	opts = opts or {}
	local h = Corredor.layout()
	local cf = origem or CFrame.new()
	h.cf = cf
	h.erros = {}
	h.falhar = opts.falhar or {}
	for _, p in pairs(h.pontos) do p.cf = cf * CFrame.new(p.pos) end
	for _, t in ipairs(h.telhados) do
		t.cf = cf * CFrame.lookAt(t.pos, Vector3.new(0, t.pos.Y, t.pos.Z))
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
		local l = peca(m, "LinhaArremesso", Vector3.new(C.LARGURA, 0.14, 1.4), h.linha.cf * CFrame.new(0, 0.1, 0), BRANCO, M.Neon, { sombra = false })
		h.linha.part = l
		for k = 0, 11 do -- xadrez de largada logo antes da linha
			peca(l, "Xadrez", Vector3.new(C.LARGURA / 12, 0.1, 1.2), h.linha.cf * CFrame.new(-C.LARGURA / 2 + (k + 0.5) * C.LARGURA / 12, 0.08, -1.3), k % 2 == 0 and ESCURO or BRANCO, M.SmoothPlastic, { sombra = false })
		end
		local fim = C.Z0 + C.COMPRIMENTO
		peca(m, "Fundo", Vector3.new(C.LARGURA + 2 * G.MURETA, 8, 2), cf * CFrame.new(0, 4, fim + 1), rgb(60, 60, 100), M.SmoothPlastic, { col = true })
		-- área do corredor: caixa invisível, sem colisão nem consulta
		local area = peca(m, "Area", Vector3.new(C.LARGURA, 20, C.COMPRIMENTO), cf * CFrame.new(0, 10, C.Z0 + C.COMPRIMENTO / 2), BRANCO, M.SmoothPlastic, { t = 1 })
		area.CanQuery = false
		h.area = area
	end)
	return h
end

-- ------------------------------------------------------------------ decoração por faixa
local function faixaDecor(h, f)
	local C = Config.CORREDOR
	local fx = h.faixas[f]
	local T = Corredor.TEMAS[fx.bioma]
	local pasta = Instance.new("Model")
	pasta.Name = "Enfeites"
	local function P(x, y, z) return h.cf * CFrame.new(x, y, z) end
	-- placa do tier: no começo da faixa, virada para quem arremessa, nos dois lados
	local r = Corredor.raridadeDaFaixa(f)
	local R = Config.RARIDADES[r]
	local nomes = {}
	for rr = 1, #Config.RARIDADES do if fx.bioma and Faixas.bioma(f).pesos[rr] then table.insert(nomes, Config.RARIDADES[rr].nome) end end
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * (C.LARGURA / 2 + 4)
		local b = P(x, 0, fx.z0 + 2)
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
		peca(pasta, "PlacaNeon", Vector3.new(7.4, 0.4, 0.6), b * CFrame.new(0, 12, 0), Config.RARIDADES[r].cor2 or R.cor:Lerp(BRANCO, 0.4), M.Neon, { sombra = false })
	end
	-- enfeites temáticos nas margens (entre a mureta e os prédios)
	local fn = PROPS[fx.bioma]
	local k = 0
	for _, sx in ipairs({ -1, 1 }) do
		for j = 0, 2 do
			k += 1
			local z = fx.z0 + 9 + j * 12 + (hash(f * 7 + k) - 0.5) * 3
			fn(pasta, P(sx * (C.LARGURA / 2 + 4.2), 0.05, z) * CFrame.Angles(0, hash(f * 13 + k) * 6.28, 0), f * 10 + k)
		end
	end
	-- detalhe de chão por tema (plano, sem colisão)
	if fx.bioma == "lava" then
		for j = 0, 7 do -- rachaduras de lava nas pontas da faixa (fora dos carros) e brilho nas muretas
			local z = (j % 2 == 0) and fx.z0 + 4 or fx.z1 - 4
			peca(pasta, "Rachadura", Vector3.new(1, 0.06, 9), P(-24 + math.floor(j / 2) * 16, 0.07, z) * CFrame.Angles(0, 1.1 + (j % 3) * 0.4, 0), rgb(255, 120, 30), M.Neon, { sombra = false })
		end
		for _, sx in ipairs({ -1, 1 }) do
			peca(pasta, "Brilho", Vector3.new(0.3, 0.4, C.FAIXA_COMPRIMENTO), P(sx * (C.LARGURA / 2 + 0.1), G.MURETA_ALTURA - 0.3, (fx.z0 + fx.z1) / 2), rgb(255, 90, 20), M.Neon, { sombra = false })
		end
	elseif fx.bioma == "neon" then
		for _, x in ipairs({ -10, 10 }) do
			peca(pasta, "Faixa", Vector3.new(0.5, 0.06, C.FAIXA_COMPRIMENTO - 2), P(x, 0.07, (fx.z0 + fx.z1) / 2), rgb(0, 230, 255), M.Neon, { sombra = false })
		end
	elseif fx.bioma == "espaco" then
		for j = 1, 24 do
			peca(pasta, "Estrela", Vector3.new(0.9, 0.06, 0.9), P(-28 + hash(j * 3 + f) * 56, 0.07, fx.z0 + hash(j * 5 + f) * 40), rgb(255, 255, 220), M.Neon, { sombra = false })
		end
	elseif fx.bioma == "praia" then
		peca(pasta, "Espuma", Vector3.new(0.8, 0.08, C.FAIXA_COMPRIMENTO), P(-(C.LARGURA / 2 + G.MURETA + 0.6), 0.07, (fx.z0 + fx.z1) / 2), BRANCO, M.SmoothPlastic, { sombra = false })
	elseif fx.bioma == "doces" then
		for j = 0, 4 do
			peca(pasta, "Granulado", Vector3.new(0.5, 0.06, 2), P(-24 + j * 12, 0.07, fx.z0 + 6 + (j % 2) * 26) * CFrame.Angles(0, j, 0), ({ rgb(255, 240, 90), rgb(120, 200, 255), BRANCO })[j % 3 + 1], M.SmoothPlastic, { sombra = false })
		end
	end
	pasta.Parent = fx.model or h.model
end

--- Placas de tier, enfeites e o fundo. Cada faixa isolada. Nunca lança.
function Corredor.decor(h)
	local C = Config.CORREDOR
	for f = 1, #h.faixas do
		secao(h, "decor" .. f, function()
			if h.falhar and h.falhar.decor then error("falha de teste: decor") end
			faixaDecor(h, f)
		end)
	end
	secao(h, "fundo", function()
		local fim = C.Z0 + C.COMPRIMENTO
		local m = Instance.new("Model")
		m.Name = "Fundo"
		local c = h.cf * CFrame.new(0, 34, fim + 46)
		peca(m, "Planeta", Vector3.new(56, 56, 56), c, rgb(140, 100, 255), M.SmoothPlastic, { forma = "Ball" })
		peca(m, "Anel", Vector3.new(1, 92, 92), c * CFrame.Angles(0.35, 0, math.pi / 2 + 0.25), rgb(0, 255, 230), M.Neon, { forma = "Cyl", sombra = false })
		peca(m, "Lua", Vector3.new(14, 14, 14), h.cf * CFrame.new(-48, 58, fim + 30), rgb(255, 230, 160), M.SmoothPlastic, { forma = "Ball" })
		local pl = peca(m, "PlacaFim", Vector3.new(30, 5, 0.6), h.cf * CFrame.new(0, 6.5, fim - 0.4), ESCURO, M.SmoothPlastic)
		texto(pl, "⭐ FIM DO CORREDOR ⭐", rgb(0, 255, 230), "Front")
		m.Parent = h.model
	end)
end

-- ------------------------------------------------------------------ prédios e poleiros
local function predio(pai, cf, w, d, h, c, k, policia)
	local m = Instance.new("Model")
	m.Name = policia and "TorrePolicia" or "Predio"
	local corpo = peca(m, "Corpo", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), c, M.SmoothPlastic, { col = true })
	peca(m, "Telhado", Vector3.new(w + 1, 1, d + 1), cf * CFrame.new(0, h + 0.5, 0), c:Lerp(ESCURO, 0.25), M.SmoothPlastic, { col = true })
	-- janelas na face de dentro (+X local do cf aponta para o corredor)
	local andares = math.max(2, math.floor((h - 4) / 6))
	for a = 1, andares do
		peca(m, "Janelas", Vector3.new(0.3, 2.6, d - 4), cf * CFrame.new(w / 2 + 0.1, 2 + a * (h - 4) / (andares + 1), 0), k % 3 == 0 and rgb(255, 240, 180) or rgb(150, 215, 255), (k % 3 == 0) and M.Neon or M.Glass, { sombra = false, rf = 0.2 })
	end
	peca(m, "Friso", Vector3.new(0.4, 0.5, d), cf * CFrame.new(w / 2 + 0.2, h - 0.6, 0), c:Lerp(BRANCO, 0.5), M.Neon, { sombra = false })
	if not policia then
		peca(m, "Caixa", Vector3.new(4, 3, 4), cf * CFrame.new(-w / 4, h + 2.5, d / 4), rgb(170, 175, 190), M.Metal)
	end
	m.PrimaryPart = corpo
	m.Parent = pai
	return m
end

--- Prédios dos dois lados (um por faixa e lado) e as 3 torres da polícia com o poleiro. Nunca lança.
function Corredor.predios(h)
	local C = Config.CORREDOR
	local pasta = Instance.new("Folder")
	pasta.Name = "Predios"
	pasta.Parent = h.model
	h.predios = {}
	local torre = {}
	for k, t in ipairs(h.telhados) do torre[t.faixa .. ":" .. t.lado] = k end
	local w = G.PREDIO_X1 - G.PREDIO_X0
	for f = 1, #h.faixas do
		secao(h, "predios" .. f, function()
			if h.falhar and h.falhar.predios then error("falha de teste: predios") end
			local fx = h.faixas[f]
			local T = Corredor.TEMAS[fx.bioma]
			local zc = (fx.z0 + fx.z1) / 2
			for _, sx in ipairs({ -1, 1 }) do
				local k = torre[f .. ":" .. sx]
				local x = sx * (G.PREDIO_X0 + w / 2)
				-- +X local aponta para o corredor
				local base = h.cf * CFrame.new(x, 0, zc) * CFrame.Angles(0, sx > 0 and math.pi or 0, 0)
				local alt = k and (G.POLEIRO_Y - 1) or (12 + math.floor(hash(f * 3 + sx) * 10))
				local cor = T.predios[(f + (sx > 0 and 1 or 0)) % #T.predios + 1]
				local m = predio(pasta, base, w, C.FAIXA_COMPRIMENTO - 4, alt, cor, f + sx, k ~= nil)
				m:SetAttribute("Faixa", f)
				table.insert(h.predios, m)
				if k then
					local tl = h.telhados[k]
					-- sacada do sniper: borda de dentro em POLEIRO_X, topo em POLEIRO_Y; sem parapeito do lado do corredor
					local sw = G.PREDIO_X0 - G.POLEIRO_X
					local sac = peca(m, "Poleiro" .. k, Vector3.new(sw + 1, 1, 12), h.cf * CFrame.new(sx * (G.POLEIRO_X + (sw + 1) / 2), G.POLEIRO_Y - 0.5, zc), rgb(40, 60, 120), M.DiamondPlate, { col = true })
					local a = Instance.new("Attachment")
					a.Name = "Poleiro"
					a.CFrame = sac.CFrame:ToObjectSpace(tl.cf)
					a.Parent = sac
					sac:SetAttribute("Poleiro", k)
					tl.part, tl.attachment = sac, a
					for _, dz in ipairs({ -6, 6 }) do -- guarda-corpo só nos lados (z) e luzes da polícia atrás
						peca(m, "Grade", Vector3.new(sw, 1.6, 0.3), h.cf * CFrame.new(sx * (G.POLEIRO_X + sw / 2 + 0.5), G.POLEIRO_Y + 0.8, zc + dz), BRANCO, M.Metal)
						peca(m, "Sirene", Vector3.new(1.4, 1.4, 1.4), h.cf * CFrame.new(sx * (G.PREDIO_X0 + 1.5), G.POLEIRO_Y + 0.9, zc + dz * 0.8), dz < 0 and rgb(255, 50, 60) or rgb(50, 120, 255), M.Neon, { forma = "Ball", sombra = false })
					end
					local pl = peca(m, "PlacaPolicia", Vector3.new(0.4, 3, 12), h.cf * CFrame.new(sx * (G.PREDIO_X0 - 0.2), G.POLEIRO_Y - 4, zc), rgb(30, 60, 140), M.SmoothPlastic)
					texto(pl, "🚓 POLÍCIA", BRANCO, sx < 0 and "Right" or "Left")
				end
			end
		end)
	end
end

--- Monta tudo (contrato do G1.0): essencial + decor + prédios. -> CorredorHandle.
function Corredor.build(pai: Instance, origem: CFrame?, opts)
	local h = Corredor.essencial(pai, origem, opts)
	Corredor.decor(h)
	Corredor.predios(h)
	return h
end

return Corredor
