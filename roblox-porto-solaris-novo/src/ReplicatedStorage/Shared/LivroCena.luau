-- Geometria, tempos e contas do menu em livro ("Diário de Bordo", Livro.client). Só dados e matemática,
-- sem criar nada: os testes (tests/test_livro.lua) conferem as contas fora do Roblox.
--
-- O livro fica deitado numa mesa, longe do mapa (só no cliente). Quem lê está do lado +Z olhando para -Z:
-- o "alto" da página aponta para -Z e a direita para +X. A lombada é a reta x = 0 (ao longo de Z) na
-- altura do meio do livro fechado; a metade de cima (capa da frente + metade das folhas) gira em volta
-- dela de 0 (fechado, por cima da outra metade) até π (aberto, deitada à esquerda, espelhando a direita).
-- Assim as duas páginas abertas ficam na mesma altura e a câmera de cima vê as duas do mesmo tamanho:
-- a página 2D (ScreenGui) é posta exatamente em cima da página 3D (LivroCena.retanguloPaginas).
local LivroCena = {}

-- ===== medidas (studs) =====
LivroCena.ORIGEM = Vector3.new(0, 1500, 0) -- tampo da mesa embaixo da lombada (bem acima do mapa)
LivroCena.CAPA = Vector2.new(7.0, 9.5) -- largura (X) e altura (Z) de cada capa; a arte tem 706 x 960 px
LivroCena.CAPA_ESP = 0.12 -- espessura de cada capa
LivroCena.MIOLO_ESP = 0.25 -- espessura de cada metade das folhas
LivroCena.PAGINA = Vector2.new(6.8, 9.25) -- a página; a arte tem 700 x 950 px
LivroCena.CALHA = 0.05 -- folga entre a lombada e a página
LivroCena.MESA = Vector3.new(60, 2, 40)

-- altura do plano das páginas abertas (e da lombada) acima do tampo
LivroCena.MEIO = LivroCena.CAPA_ESP + LivroCena.MIOLO_ESP

-- ===== câmera =====
LivroCena.FOV = 40 -- campo de visão vertical (graus) durante o menu
LivroCena.ENCAIXE = 0.96 -- o livro aberto ocupa até 96% da tela (altura ou largura, o que limitar)
LivroCena.ABERTURA_INTRO = Vector3.new(-1.6, 11, 9.5) -- câmera da abertura, a partir do livro fechado
LivroCena.ZOOM_FINAL = 0.3 -- na saída, a câmera desce até 30% da altura (a página enche a tela)

-- ===== tempos (s) =====
LivroCena.T = {
	escuroSai = 0.8, -- a tela preta some
	queda = 0.38, -- o livro cai na mesa
	tremor = 0.14, -- a câmera treme com a pancada
	dica = 0.5, -- a dica "toque no livro" aparece
	capa = 1.15, -- a capa abre
	camera = 1.35, -- a câmera vai para cima do livro aberto
	paginas = 0.35, -- o conteúdo das páginas aparece
	virar = 0.6, -- uma folha vira
	trocar = 0.22, -- o conteúdo da página da direita troca (Configurações, Sobre, Ajuda)
	zoom = 0.8, -- "Pegar a estrada": a câmera mergulha na página
	rachar = 0.32, -- as rachaduras correm pelo vidro
	clarao = 0.12, -- o clarão
	cacos = 1.0, -- os cacos voam
	reabrir = 0.3, -- reabrir pelo botão DIÁRIO (tela preta rápida)
}

-- ===== curvas =====
function LivroCena.clamp01(t: number): number
	if t < 0 then
		return 0
	elseif t > 1 then
		return 1
	end
	return t
end
function LivroCena.suave(t: number): number -- ease in-out (seno)
	t = LivroCena.clamp01(t)
	return 0.5 - 0.5 * math.cos(math.pi * t)
end
function LivroCena.cubica(t: number): number -- ease in-out (cúbica)
	t = LivroCena.clamp01(t)
	if t < 0.5 then
		return 4 * t * t * t
	end
	return 1 - (-2 * t + 2) ^ 3 / 2
end
function LivroCena.entra(t: number): number -- ease in (queda)
	t = LivroCena.clamp01(t)
	return t * t
end
function LivroCena.sai(t: number): number -- ease out
	t = LivroCena.clamp01(t)
	return 1 - (1 - t) * (1 - t)
end

-- ===== peças =====
-- Orientação "deitada com a face Back para cima": X da peça = +X do mundo, Y da peça = -Z (o alto da página),
-- Z da peça = para cima. Um SurfaceGui na face Back fica em pé para quem lê do lado +Z.
-- O tamanho dessas peças é (largura, altura da página, espessura).
local DEITADA = CFrame.fromMatrix(Vector3.zero, Vector3.new(1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0))
LivroCena.DEITADA = DEITADA
-- Igual, mas de cabeça para baixo enquanto o livro está fechado: depois do giro de π fica como DEITADA.
local VIRADA = CFrame.Angles(0, 0, math.pi) * DEITADA
LivroCena.VIRADA = VIRADA

-- A lombada (eixo do giro) no mundo.
function LivroCena.eixo(): CFrame
	return CFrame.new(LivroCena.ORIGEM + Vector3.new(0, LivroCena.MEIO, 0))
end

-- Peças do livro. movel = gira com a capa (posição "rel" relativa ao eixo com a capa fechada);
-- as fixas também são dadas relativas ao eixo. face = arte da face de cima (Back), quando houver.
export type Peca = {
	nome: string,
	tamanho: Vector3,
	rel: CFrame,
	movel: boolean,
	tipo: string, -- "capa" | "miolo" | "lombada"
	face: string?,
}
function LivroCena.pecas(): { Peca }
	local cw, ch, ce = LivroCena.CAPA.X, LivroCena.CAPA.Y, LivroCena.CAPA_ESP
	local pw, ph, me = LivroCena.PAGINA.X, LivroCena.PAGINA.Y, LivroCena.MIOLO_ESP
	local m = LivroCena.MEIO
	local px = LivroCena.CALHA + pw / 2
	return {
		-- metade de baixo (direita quando aberto): não se mexe
		{ nome = "CapaTras", tamanho = Vector3.new(cw, ch, ce), rel = CFrame.new(cw / 2, ce / 2 - m, 0) * DEITADA, movel = false, tipo = "capa" },
		{ nome = "MioloDireito", tamanho = Vector3.new(pw, ph, me), rel = CFrame.new(px, -me / 2, 0) * DEITADA, movel = false, tipo = "miolo", face = "livro_pagina" },
		-- metade de cima (esquerda quando aberto): gira em volta do eixo
		{ nome = "MioloEsquerdo", tamanho = Vector3.new(pw, ph, me), rel = CFrame.new(px, me / 2, 0) * VIRADA, movel = true, tipo = "miolo", face = "livro_pagina" },
		{ nome = "CapaFrente", tamanho = Vector3.new(cw, ch, ce), rel = CFrame.new(cw / 2, m - ce / 2, 0) * DEITADA, movel = true, tipo = "capa", face = "livro_capa" },
	}
end

-- Onde fica uma peça com a capa aberta no ângulo a (0 = fechada, π = aberta).
function LivroCena.cframe(p: Peca, a: number): CFrame
	if p.movel then
		return LivroCena.eixo() * CFrame.Angles(0, 0, a) * p.rel
	end
	return LivroCena.eixo() * p.rel
end

-- A lombada gira metade do ângulo da capa: fechada, tapa o lado esquerdo do livro; aberta, fica deitada
-- embaixo das páginas (só aparece a beirada no vão entre elas).
LivroCena.LOMBADA = Vector3.new(LivroCena.CAPA_ESP, 2 * LivroCena.MEIO, LivroCena.CAPA.Y)
function LivroCena.lombada(a: number): CFrame
	return LivroCena.eixo() * CFrame.Angles(0, 0, a / 2) * CFrame.new(-LivroCena.CAPA_ESP / 2, 0, 0)
end

-- ===== câmera =====
local function tanMeio(fov: number): number
	return math.tan(math.rad(fov) / 2)
end

-- Distância da câmera (olhando reto para baixo) até o plano das páginas para o livro aberto inteiro
-- (as duas capas) caber em ENCAIXE da tela de w x h pixels.
function LivroCena.distancia(w: number, h: number, fov: number?): number
	local t = tanMeio(fov or LivroCena.FOV)
	local aspecto = w / math.max(h, 1)
	local larg, alt = 2 * LivroCena.CAPA.X, LivroCena.CAPA.Y
	local k = LivroCena.ENCAIXE
	return math.max(alt / (k * 2 * t), larg / (k * aspecto * 2 * t))
end

-- Câmera de cima: centro (x, z) no plano das páginas, a uma distância d acima dele; o alto da tela é -Z.
function LivroCena.cameraDeCima(x: number, z: number, d: number): CFrame
	local p = LivroCena.ORIGEM + Vector3.new(x, LivroCena.MEIO + d, z)
	return CFrame.fromMatrix(p, Vector3.new(1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0))
end

-- Câmera da abertura (livro fechado), olhando o centro da capa de cima e um pouco de frente.
function LivroCena.cameraIntro(balanco: number?): CFrame
	local alvo = LivroCena.ORIGEM + Vector3.new(LivroCena.CAPA.X / 2, 2 * LivroCena.MEIO, 0.4)
	local b = balanco or 0
	local de = alvo + LivroCena.ABERTURA_INTRO + Vector3.new(0.25 * math.sin(b), 0.12 * math.sin(b * 0.7), 0)
	return CFrame.lookAt(de, alvo)
end

-- Projeta um ponto do plano das páginas na tela, para a câmera de cima em (cx, cz) a uma distância d.
function LivroCena.projetar(x: number, z: number, cx: number, cz: number, d: number, w: number, h: number, fov: number?): (number, number)
	local pxPorStud = (h / 2) / (d * tanMeio(fov or LivroCena.FOV))
	return w / 2 + (x - cx) * pxPorStud, h / 2 + (z - cz) * pxPorStud
end

-- Retângulo (pixels) das duas páginas abertas na tela: x, y, largura, altura (a página esquerda é a metade
-- esquerda; o vão da lombada fica no meio). Usado para pôr o livro 2D em cima do 3D.
function LivroCena.retanguloPaginas(cx: number, cz: number, d: number, w: number, h: number, fov: number?)
	local meiaL = LivroCena.CALHA + LivroCena.PAGINA.X
	local meiaA = LivroCena.PAGINA.Y / 2
	local x0, y0 = LivroCena.projetar(-meiaL, -meiaA, cx, cz, d, w, h, fov)
	local x1, y1 = LivroCena.projetar(meiaL, meiaA, cx, cz, d, w, h, fov)
	return x0, y0, x1 - x0, y1 - y0
end

-- ===== cacos de vidro =====
-- Os cacos vêm de LivroCacos (tools/arte_livro.py): cada um com o lugar na tela (fração) e o meio (mx, my).
-- Cada caco voa para longe do impacto (meio da tela), os de perto primeiro e mais rápido, girando e caindo.
-- Sem sorteio: o mesmo desenho toda vez. Velocidades em pixels/s para uma tela de altura h.
LivroCena.GRAVIDADE = 2.6 -- alturas de tela por s²
export type Voo = { vx: number, vy: number, giro: number, atraso: number }
function LivroCena.voo(c: any, i: number, w: number, h: number): Voo
	local dx, dy = (c.mx - 0.5) * w, (c.my - 0.5) * h
	local dist = math.sqrt(dx * dx + dy * dy)
	local ux, uy = 0, -1
	if dist > 1 then
		ux, uy = dx / dist, dy / dist
	end
	local t = (i * 7) % 10 / 10
	local forca = (1.3 - 0.16 * c.anel) * (0.85 + 0.3 * t) * h
	local giro = 70 + 170 * t
	if i % 2 == 1 then
		giro = -giro
	end
	return { vx = ux * 1.15 * forca, vy = uy * 0.9 * forca - 0.35 * h, giro = giro, atraso = 0.03 * c.anel }
end

-- Onde está o caco t segundos depois de quebrar: canto (x, y) em pixels, rotação (graus), transparência.
function LivroCena.posCaco(c: any, v: Voo, w: number, h: number, t: number, dur: number): (number, number, number, number)
	local tt = math.max(0, t - v.atraso)
	local x = c.x * w + v.vx * tt
	local y = c.y * h + v.vy * tt + 0.5 * LivroCena.GRAVIDADE * h * tt * tt
	local alfa = LivroCena.clamp01((tt / math.max(dur - v.atraso, 0.01) - 0.45) / 0.55)
	return x, y, v.giro * tt, alfa
end

return LivroCena
