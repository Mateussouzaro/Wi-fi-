-- Marcas: onde vai cada decalque da biblioteca (mofo, rasgos, rachaduras, poeira, sombras de quina), em geometria pura (Story:
-- FACELESS-SISTEMAS). Mesma sala = mesmo sorteio sempre (semente pelo nome). Nunca cobre porta, janela, quadro, tela nem interativo e
-- não repete o mesmo desenho lado a lado. Marcas.planejar(P, cfg) -> { { chave, x, y, z, n = normal, u = topo da imagem, larg, alt, nivel, sala } }
-- nivel: 1 = sempre (sombras, pistas) | 2 = médio e alto | 3 = só alto e ultra.
local Marcas = {}
local Materiais = require(script.Parent.Materiais)
local Planta = require(script.Parent.Planta)

-- faixa livre (y do piso da fileira) e afastamento do eixo por acabamento: acima do lambri, onde o pano é liso
local FAIXA = {
	saguao = { 6.4, 11.4, 0.53 }, corredor = { 4.5, 11.4, 0.53 }, escritorio = { 4.5, 11.4, 0.53 }, quarto = { 1.6, 11.4, 0.53 },
	banheiro = { 0.8, 11.8, 0.55 }, tecnico = { 0.8, 11.8, 0.55 }, concreto = { 0.8, 11.8, 0.55 },
}
local PAPEL = { "papel_rasgado_1", "papel_rasgado_2", "papel_rasgado_3", "mofo_canto_1", "mofo_canto_2", "infiltracao", "escorrido_1", "escorrido_2", "rachadura_1", "rachadura_2" }
local AZULEJO = { "escorrido_ferrugem", "mofo_canto_1", "mofo_canto_2", "rachadura_1", "reboco_caido_1", "infiltracao", "escorrido_2" }
local BLOCO = { "rachadura_1", "rachadura_2", "escorrido_1", "escorrido_ferrugem", "infiltracao", "reboco_caido_1", "reboco_caido_2", "mofo_rodape" }
local PAREDE = { saguao = PAPEL, corredor = PAPEL, escritorio = PAPEL, quarto = PAPEL, banheiro = AZULEJO, tecnico = AZULEJO, concreto = BLOCO }
local PISO = { ladrilho_saguao = { "poeira", "folhas", "papeis" }, carpete_vinho = { "poeira", "papeis" }, carpete_quarto = { "poeira", "papeis" }, taco = { "poeira", "papeis" }, ladrilho_banheiro = { "poeira" }, lajota = { "poeira", "entulho" }, cimento = { "poeira", "oleo", "entulho" } }
local TETO = { "agua_teto_1", "agua_teto_2", "rachadura_teto" }
Marcas.FAIXA = FAIXA

--- semente estável a partir do nome da sala
function Marcas.semente(id)
	local h = 5381
	for i = 1, #id do h = (h * 33 + id:byte(i)) % 2147483647 end
	return h
end

local function tem(k) return Materiais.decalques[k] end

-- retângulos (c, y) que um decalque não pode tocar numa parede: vãos, peças de parede e móveis altos encostados
local function proibidos(P, a, l, s, cam)
	local t = {}
	for _, v in ipairs(Planta.vaosDoLado(P.vaos, s, cam.y)) do
		local m = Planta.meiaCelula(v)
		table.insert(t, { v.c - m, v.c + m, -1, 12 })
	end
	for _, o in ipairs(P.itens) do
		if o.amb == a.id and not o.pai then
			local cx, cy, cz, hx, hy, hz, rot = Planta.caixaDoItem(o)
			local ex, ez = Planta.girar(hx, hz, rot)
			local fx, fz = Planta.girar(hx, -hz, rot)
			local mx, mz = math.max(math.abs(ex), math.abs(fx)), math.max(math.abs(ez), math.abs(fz))
			local c, dist, meio = cx, math.abs(cz - s.pos) - mz, mx
			if s.eixo == "x" then c, dist, meio = cz, math.abs(cx - s.pos) - mx, mz end
			local y0, y1 = cy - hy - cam.y, cy + hy - cam.y
			if dist < 1.6 and y1 > 0 and y0 < 12 and (o.pivo == "parede" or hy * 2 > 2.4) then table.insert(t, { c - meio - 0.25, c + meio + 0.25, y0 - 0.25, y1 + 0.25 }) end
		end
	end
	for _, pl in ipairs(P.plataformas) do -- patamar e mezanino encostam na parede
		if pl.amb == a.id then
			local y0, y1 = pl.y - pl.esp - cam.y, pl.y + 0.2 - cam.y
			if s.eixo == "z" and pl.z0 <= s.pos and pl.z1 >= s.pos then table.insert(t, { pl.x0, pl.x1, y0, y1 }) end
			if s.eixo == "x" and pl.x0 <= s.pos and pl.x1 >= s.pos then table.insert(t, { pl.z0, pl.z1, y0, y1 }) end
		end
	end
	for _, r in ipairs(P.rampas) do -- lances colados na parede
		if r.amb == a.id then
			local y0, y1 = math.min(r.y0, r.y1) - cam.y, math.max(r.y0, r.y1) + 4 - cam.y
			if s.eixo == "z" and math.min(math.abs(r.z0 - s.pos), math.abs(r.z1 - s.pos)) < 1 then table.insert(t, { r.x0, r.x1, y0 - 20, y1 }) end
			if s.eixo == "x" and math.min(math.abs(r.x0 - s.pos), math.abs(r.x1 - s.pos)) < 1 then table.insert(t, { r.z0, r.z1, y0 - 20, y1 }) end
		end
	end
	return t
end

local function bate(lista, a0, a1, b0, b1)
	for _, r in ipairs(lista) do if a0 < r[2] and a1 > r[1] and b0 < r[4] and b1 > r[3] then return true end end
	return false
end

local function naParede(P, a, l, cam, chave, rng, lista, ocup, nivel, tentativas)
	local d, f = tem(chave), FAIXA[a.parede]
	if not d then return false end
	local s = Planta.lado(a, l)
	local topo = math.min(f[2], cam.alt - 0.6)
	local base = f[1]
	if a.parede == "banheiro" and chave == "reboco_caido_1" then base = 7.4 end
	if a.parede == "tecnico" and chave == "reboco_caido_1" then base = 8.4 end
	local e = math.min(1, (topo - base) / d.altura)
	local larg, alt = d.largura * e, d.altura * e
	for _ = 1, tentativas or 7 do
		local c = s.de + 0.9 + larg / 2 + rng:NextNumber() * math.max(s.ate - s.de - 1.8 - larg, 0)
		local y
		if d.onde == "parede_alto" then y = topo - alt / 2 elseif d.onde == "parede_baixo" then y = base + alt / 2 else y = base + alt / 2 + rng:NextNumber() * (topo - base - alt) end
		local perto = false
		for _, o in ipairs(ocup) do if o.chave == chave and math.abs(o.c - c) < 14 then perto = true end end
		if s.ate - s.de - 1.8 >= larg and not perto and not bate(ocup.rets, c - larg / 2, c + larg / 2, y - alt / 2, y + alt / 2) then
			table.insert(ocup.rets, { c - larg / 2 - 0.6, c + larg / 2 + 0.6, y - alt / 2 - 0.3, y + alt / 2 + 0.3 })
			table.insert(ocup, { chave = chave, c = c })
			local x, z = c, s.pos + s.nz * f[3]
			if s.eixo == "x" then x, z = s.pos + s.nx * f[3], c end
			table.insert(lista, { chave = chave, x = x, y = cam.y + y, z = z, n = { s.nx, 0, s.nz }, u = { 0, 1, 0 }, larg = larg, alt = alt, nivel = nivel, sala = a.id, onde = "parede", lado = l })
			return true
		end
	end
	return false
end

-- sombra nas quinas: no piso, a de contato (borda escura encostada na parede)
local function sombras(P, a, l, lista)
	if not tem("sombra_canto") then return end
	local s = Planta.lado(a, l)
	local cams = Planta.camadas(a)
	local piso, teto = cams[1].y, a.y + a.alt
	local cortes = { s.de + 0.5 }
	for _, v in ipairs(Planta.vaosDoLado(P.vaos, s, piso)) do
		if v.tipo ~= "janela" then
			local m = v.tipo == "vazio" and v.larg / 2 or Planta.VAO[v.tipo][1]
			table.insert(cortes, v.c - m)
			table.insert(cortes, v.c + m)
		end
	end
	table.insert(cortes, s.ate - 0.5)
	local function faixa(de, ate, y)
		if ate - de < 1 then return end
		local c, af = (de + ate) / 2, 0.5 + 1.1
		local x, z = c, s.pos + s.nz * af
		if s.eixo == "x" then x, z = s.pos + s.nx * af, c end
		table.insert(lista, { chave = "sombra_canto", x = x, y = y, z = z, n = { 0, 1, 0 }, u = { -s.nx, 0, -s.nz }, larg = ate - de, alt = 2.2, nivel = 1, sala = a.id, onde = "piso", sombra = true })
	end
	local temPiso = not a.pisos and #(a.lances or {}) == 0 or a.id == "saguao"
	if temPiso then
		for i = 1, #cortes, 2 do
			local bloqueio = false -- embaixo do patamar e dos lances do saguão não há quina à vista
			for _, pl in ipairs(a.plataformas or {}) do
				if pl.y <= piso + 7.5 and ((s.eixo == "z" and pl.z0 <= s.pos and pl.z1 >= s.pos and cortes[i] < pl.x1 and cortes[i + 1] > pl.x0)) then bloqueio = true end
			end
			if not bloqueio then faixa(cortes[i], cortes[i + 1], piso + 0.03) end
		end
	end
	if not tem("sombra_quina") then return end
	-- véu largo no teto, no alto das paredes e nas quinas: em aparelho fraco a luz clareia tudo por igual e é isto que dá volume. A ponta escura
	-- nasce escondida: dentro da cornija, na parede vizinha
	local function veu(c, y, af, larg, alt, n, u, forca)
		local x, z = c, s.pos + s.nz * af
		if s.eixo == "x" then x, z = s.pos + s.nx * af, c end
		table.insert(lista, { chave = "sombra_quina", x = x, y = y, z = z, n = n, u = u, larg = larg, alt = alt, nivel = 1, sala = a.id, onde = "quina", lado = l, sombra = true, forca = forca })
	end
	local dentro, meio, comp = { s.nx, 0, s.nz }, (s.de + s.ate) / 2, s.ate - s.de - 1
	if a.teto then
		local alt = math.min(5, ((s.eixo == "z" and a.z1 - a.z0 or a.x1 - a.x0) - 1) / 2)
		veu(meio, teto - 0.03, 0.5 + alt / 2, comp, alt, { 0, -1, 0 }, { -s.nx, 0, -s.nz }, 0.55)
		veu(meio, teto - 2.5, 0.54, comp, 5, dentro, { 0, 1, 0 }, 0.6)
	end
	for _, cam in ipairs(cams) do
		if not cam.friso then
			local af = 0.53 + Planta.relevo(a, cam.y - a.y + 2, cam.y - a.y + 9.8)
			for _, p in ipairs({ { s.de + 0.5, 1 }, { s.ate - 0.5, -1 } }) do
				local larg = math.min(4, comp / 2)
				for _, v in ipairs(Planta.vaosDoLado(P.vaos, s, cam.y)) do -- porta ou janela perto da quina: só até a moldura
					local m = v.tipo == "vazio" and v.larg / 2 or Planta.VAO[v.tipo][1]
					larg = math.min(larg, math.max((v.c - p[1]) * p[2] - m - 0.6, 0))
				end
				if larg >= 1 then veu(p[1] + p[2] * larg / 2, cam.y + cam.alt / 2, af, cam.alt, larg, dentro, { s.eixo == "z" and -p[2] or 0, 0, s.eixo == "x" and -p[2] or 0 }, 0.52) end
			end
		end
	end
end

local function noPiso(P, a, chave, rng, lista, ocup, nivel, alvo)
	local d = tem(chave)
	if not d then return false end
	local r0 = alvo or a
	local w, h = r0.x1 - r0.x0 - 2, r0.z1 - r0.z0 - 2
	for k = 1, 10 do
		-- lugar estreito: alinha com o comprimento do corredor; senão qualquer giro
		local g = k > 5 and (w > h and 90 or 0) + 180 * rng:NextInteger(0, 1) or rng:NextInteger(0, 11) * 30
		g = math.rad(g)
		local sn, cs = math.abs(math.sin(g)), math.abs(math.cos(g))
		local rx, rz = (sn * d.altura + cs * d.largura) / 2, (cs * d.altura + sn * d.largura) / 2
		local x = r0.x0 + 1 + rx + rng:NextNumber() * math.max(w - rx * 2, 0)
		local z = r0.z0 + 1 + rz + rng:NextNumber() * math.max(h - rz * 2, 0)
		if w >= rx * 2 and h >= rz * 2 and not bate(ocup, x - rx, x + rx, z - rz, z + rz) then
			table.insert(ocup, { x - rx, x + rx, z - rz, z + rz })
			table.insert(lista, { chave = chave, x = x, y = (alvo and alvo.y or a.y) + 0.035, z = z, n = { 0, 1, 0 }, u = { math.sin(g), 0, math.cos(g) }, larg = d.largura, alt = d.altura, nivel = nivel, sala = a.id, onde = "piso" })
			return true
		end
	end
	return false
end

--- cfg = { DENSIDADE = marcas de parede por 10 studs, PISO = por 100 studs², TETO = por 100 studs², HISTORIA = { sala = { chaves } } }
function Marcas.planejar(P, cfg)
	local lista = {}
	for _, a in ipairs(P.ambientes) do
		local rng = Random.new(Marcas.semente(a.id))
		local ocup = {}
		for _, l in ipairs(Planta.LADOS) do
			if not (a.aberto and a.aberto[l]) then
				sombras(P, a, l, lista)
				ocup[l] = {}
				for i, cam in ipairs(Planta.camadas(a)) do
					if not cam.friso then ocup[l][i] = { rets = proibidos(P, a, l, Planta.lado(a, l), cam) } end
				end
			end
		end
		-- pistas primeiro: têm lugar garantido
		for _, chave in ipairs((cfg.HISTORIA or {})[a.id] or {}) do
			local d = tem(chave)
			if d and d.onde == "piso" then
				noPiso(P, a, chave, rng, lista, {}, 1)
			else
				local i = rng:NextInteger(0, 3)
				for k = 0, 3 do
					local l = Planta.LADOS[(i + k) % 4 + 1]
					if ocup[l] and naParede(P, a, l, Planta.camadas(a)[1], chave, rng, lista, ocup[l][1], 1, 14) then break end
				end
			end
		end
		if not a.tecnico then
			for _, l in ipairs(Planta.LADOS) do
				if ocup[l] then
					local s = Planta.lado(a, l)
					local opcoes = PAREDE[a.parede]
					for i, cam in ipairs(Planta.camadas(a)) do
						if not cam.friso then
							local n = math.floor((s.ate - s.de) / 10 * cfg.DENSIDADE * (a.molhado and 1.6 or 1) + rng:NextNumber())
							for k = 1, n do naParede(P, a, l, cam, opcoes[rng:NextInteger(1, #opcoes)], rng, lista, ocup[l][i], k % 2 == 1 and 2 or 3) end
						end
					end
				end
			end
			-- piso: longe de escadas; pode passar por baixo de móvel
			local chaves, pisos = PISO[a.piso] or {}, a.pisos or { { x0 = a.x0, z0 = a.z0, x1 = a.x1, z1 = a.z1, y = a.y } }
			local op = {}
			for _, r in ipairs(P.rampas) do if r.amb == a.id then table.insert(op, { r.x0, r.x1, r.z0, r.z1 }) end end
			for _, pl in ipairs(a.plataformas or {}) do if pl.y - pl.esp <= a.y then table.insert(op, { pl.x0, pl.x1, pl.z0, pl.z1 }) end end
			for _, r in ipairs(pisos) do
				local n = math.floor((r.x1 - r.x0) * (r.z1 - r.z0) / 100 * cfg.PISO + rng:NextNumber())
				if #chaves > 0 then for k = 1, n do noPiso(P, a, chaves[rng:NextInteger(1, #chaves)], rng, lista, op, k % 2 == 1 and 2 or 3, r) end end
			end
			if a.teto and a.teto ~= "teto_madeira" and a.teto ~= "teto_ondulado" then
				local ot = {}
				for _, o in ipairs(P.itens) do
					if o.amb == a.id and o.pivo == "teto" then
						local h = math.max(o.L, o.F) / 2
						table.insert(ot, { o.x - h, o.x + h, o.z - h, o.z + h })
					end
				end
				local n = math.floor((a.x1 - a.x0) * (a.z1 - a.z0) / 100 * cfg.TETO * (a.molhado and 2 or 1) + rng:NextNumber())
				for k = 1, n do
					local antes = #lista
					if noPiso(P, a, TETO[rng:NextInteger(1, #TETO)], rng, lista, ot, k % 2 == 1 and 2 or 3) then
						local m = lista[antes + 1]
						m.y, m.n, m.onde = a.y + a.alt - 0.035, { 0, -1, 0 }, "teto"
					end
				end
			end
		end
	end
	-- sombra embaixo dos móveis grandes; poças, papéis e entulho da planta ganham o desenho da biblioteca
	local TROCA = { poca = "poca", jornais = "papeis", entulho = "entulho" }
	for _, o in ipairs(P.itens) do
		local g = math.rad(o.rot)
		local u = { -math.sin(g), 0, -math.cos(g) }
		if TROCA[o.chave] and tem(TROCA[o.chave]) then
			local d = tem(TROCA[o.chave])
			local e = (o.chave == "jornais" and 0.9 or 1.15) * o.esc
			table.insert(lista, { chave = TROCA[o.chave], x = o.x, y = o.y + 0.045, z = o.z, n = { 0, 1, 0 }, u = u, larg = d.largura * e, alt = d.altura * e, nivel = 1, sala = o.amb, onde = "piso", item = o.chave })
		elseif tem("sombra_movel") and o.pivo == "chao" and not o.pai and not o.estrutura and o.colisao ~= "nenhuma" and o.L * o.F > 3 and o.y == P.porId[o.amb].y then
			table.insert(lista, { chave = "sombra_movel", x = o.x, y = o.y + 0.04, z = o.z, n = { 0, 1, 0 }, u = u, larg = o.L + 1.8, alt = o.F + 1.8, nivel = 1, sala = o.amb, onde = "piso", sombra = true })
		end
	end
	return lista
end

return Marcas
