-- Toque: onde fica cada peça do HUD na tela, PURO (Story: FACELESS-SISTEMAS). W e H são da área livre (sem a barra do Roblox). O botão de
-- pular continua sendo o do Roblox (tela com lado menor até 500 px: 70 px; maior: 120 px) e os nossos ficam em volta dele; o canto
-- esquerdo de baixo é do analógico. Retângulos { x, y, w, h } em pixels; os testes conferem que nada se encosta em nenhuma tela.
local T = {}
T.LINHA_EQUIPE = 18

local function quadrado(cx, cy, s) return { x = cx - s / 2, y = cy - s / 2, w = s, h = s } end

--- escala dos textos e enfeites (1 = celular 800 x 360)
function T.escala(W, H) return math.clamp(math.min(W / 800, H / 302), 0.85, 1.9) end

--- todas as peças do HUD para esta tela; toque = aparelho sem teclado nem controle; admin = tem o botão de susto ao lado do menu;
--- extra = "radar" (o mostrador de quem comprou, na partida) | "loja" (a placa da loja, no saguão) | nil: fica na coluna da etiqueta
function T.montar(W, H, toque, admin, extra)
	local k = T.escala(W, H)
	local r = { k = k }
	local m = 10 * k
	r.etiqueta = { x = m, y = 4, w = math.min(256 * k, W * 0.36), h = 50 * k }
	r.avisos = { x = m, y = 4 + 56 * k, w = r.etiqueta.w, h = 30 * k }
	if extra == "radar" then
		r.radar = { x = m, y = r.avisos.y, w = 68 * k, h = 68 * k }
		r.avisos.x, r.avisos.w = m + 74 * k, r.etiqueta.w - 74 * k -- ao lado dele
	elseif extra == "loja" then
		r.loja = { x = m, y = r.avisos.y, w = math.min(176 * k, r.etiqueta.w), h = 40 * k }
	end
	T.linhas(r, 2)
	r.menu = { x = W - m - 38 * k, y = 4, w = 38 * k, h = 38 * k }
	r.mostrador = { x = W / 2 - 46 * k, y = -52, w = 92 * k, h = 50 * k }
	local meioX0, meioX1 = W * 0.5 - 170 * k, W * 0.5 + 170 * k
	if toque then
		local pequena = math.min(W, H) <= 500
		local jx, jy, js = W - (pequena and 95 or 170), H - (pequena and 90 or 210), pequena and 70 or 120
		local e = pequena and 1 or 1.4
		local cx, cy = jx + js / 2, jy + js / 2
		r.pulo = { x = jx, y = jy, w = js, h = js }
		r.analogico = { x = 0, y = H / 3, w = W * 0.4, h = H * 2 / 3 }
		r.correr = quadrado(jx - 47 * e, cy + 3, 78 * e)
		r.agachar = quadrado(cx + 4, jy - 43 * e, 66 * e)
		r.lanterna = quadrado(cx + 4 - 76 * e, jy - 43 * e, 66 * e)
		r.bateria = quadrado(cx + 4 - 145 * e, jy - 33 * e, 52 * e)
		r.megafone = quadrado(jx - 114 * e, jy + 21 * e, 48 * e)
		local dir, baixo = r.agachar.x + r.agachar.w, r.agachar.y - 10 * e
		local alto = math.min(56 * e, baixo - 40)
		r.usar = { x = dir - 212 * e, y = baixo - alto, w = 212 * e, h = alto }
		meioX0, meioX1 = W * 0.4 + 8, math.min(r.bateria.x, r.megafone.x) - 8
	else
		r.usar = { x = W / 2 - 135 * k, y = H * 0.66, w = 270 * k, h = 52 * k }
	end
	local lw = 132 * k
	local topo = r.menu -- fila de botões do alto, da direita para a esquerda: menu, susto, microfone e (sem toque) megafone
	local function aoLado()
		topo = { x = topo.x - 8 * k - r.menu.w, y = 4, w = r.menu.w, h = r.menu.h }
		return topo
	end
	if admin then r.susto = aoLado() end
	r.microfone = aoLado()
	if not toque then r.megafone = aoLado() end
	r.equipe = { x = topo.x - 8 - lw, y = 4, w = lw, h = 3 * T.LINHA_EQUIPE * k }
	if toque then r.equipe.h = math.min(r.equipe.h, r.usar.y - 8) end
	-- frases do megafone, só com ele erguido (a lista de colegas sai): duas fileiras de três entre a etiqueta e os botões do alto, abaixo do mostrador;
	-- sob = nos celulares muito baixos o botão de usar passa por cima desta: ela some enquanto ele estiver na tela
	local x0, x1, y0 = r.etiqueta.x + r.etiqueta.w + 8 * k, topo.x - 8 * k, math.max(4, r.mostrador.y + r.mostrador.h + 4)
	local fw, fh = (x1 - x0 - 8) / 3, math.clamp(toque and (r.usar.y - y0 - 12) / 2 or 32 * k, 28, 36 * k)
	r.frases = {}
	for i = 0, 5 do
		local f = { x = x0 + (i % 3) * (fw + 4), y = y0 + math.floor(i / 3) * (fh + 4), w = fw, h = fh }
		f.sob = T.encosta(f, r.usar, 2)
		r.frases[i + 1] = f
	end
	r.sinais = { x = meioX0, y = H - 8 - 30 * k, w = meioX1 - meioX0, h = 30 * k }
	local lx0 = toque and W * 0.18 or W / 2 - 300 * k
	local lx1 = toque and meioX1 or W / 2 + 300 * k
	r.legenda = { x = lx0, y = r.sinais.y - 8 - 46 * k, w = lx1 - lx0, h = 46 * k }
	return r
end

--- a etiqueta do objetivo cresce com o texto (linhas; duas cabem na altura normal) e o que está embaixo dela desce junto
function T.linhas(r, linhas)
	r.etiqueta.h = (50 + 15 * math.max(0, linhas - 2)) * r.k
	local y = r.etiqueta.y + r.etiqueta.h + 6 * r.k
	if r.radar then r.radar.y = y end
	if r.loja then
		r.loja.y = y
		y = y + r.loja.h + 6 * r.k
	end
	r.avisos.y = y
end

--- dois retângulos se encostam?
function T.encosta(a, b, folga)
	folga = folga or 0
	return a.x < b.x + b.w + folga and b.x < a.x + a.w + folga and a.y < b.y + b.h + folga and b.y < a.y + a.h + folga
end

return T
