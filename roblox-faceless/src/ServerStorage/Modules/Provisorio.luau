-- Provisorio: peças do kit montadas com blocos, na mesma caixa, pivô e nomes de partes de design/kit.md (Story: FACELESS-SISTEMAS).
-- Valem até a malha de cada chave ser enviada (Ids.modelos). Tudo em dados: cada linha é
--   { parte, material, sx, sy, sz, x, y, z, rx, ry, rz, forma, cor }   graus; forma: nil bloco | "c" cilindro em pé | "x"/"z" cilindro deitado | "b" bola | "w" cunha
-- no referencial da peça (frente = -Z). Provisorio.pecas(chave, estrago) -> lista de { nome, material, tam, cf, forma, cor }.
local V = {}
local Acab = require(game:GetService("ReplicatedStorage").Shared.Acabamentos)
local Kit = require(game:GetService("ReplicatedStorage").Shared.Kit)
local C = Color3.fromRGB
local P = {}
local SOZINHAS = { chao = true, vao = true, parede = true, teto = true } -- pivôs das peças que ganham um volume genérico quando não têm desenho

------------------------------------------------------------------------------------------------------- utilidades
local function rep(t, n, fn) for i = 1, n do fn(i, function(...) table.insert(t, { ... }) end) end return t end
local function junta(...)
	local r = {}
	for _, l in ipairs({ ... }) do for _, x in ipairs(l) do table.insert(r, x) end end
	return r
end

------------------------------------------------------------------------------------------------------- paredes
--- parede provisória de qualquer largura: tipo "10"/"5" (cheia), "porta", "arco", "janela", "duto"; "passagem" (106) e "rasgada" (107) são a passagem secreta entre os quartos
function V.parede(acab, tipo, L, alt)
	local a = Acab.PAREDES[acab]
	alt = alt or 12
	local t = {}
	local function por(m, sx, sy, sz, x, y, cor) if sx > 0.01 and sy > 0.01 then table.insert(t, { "Fixo", m, sx, sy, sz, x, y, -sz / 2, nil, nil, nil, nil, cor }) end end
	local function pano(x0, x1, y0, y1) -- pedaço de parede com lambri, rodapé e moldura de meia altura
		local w, cx = x1 - x0, (x0 + x1) / 2
		if y1 > a.ate then por(a.alto, w, y1 - math.max(y0, a.ate), 0.5, cx, (y1 + math.max(y0, a.ate)) / 2) end
		if y0 < a.ate then
			local topo = math.min(a.ate, y1)
			por(a.baixo, w, topo - y0, 0.52, cx, (y0 + topo) / 2, a.faixa)
			if y0 == 0 then por(a.guarnicao, w, 0.7, 0.66, cx, 0.35) end
			if y1 >= a.ate and a.ate > 2 then por(a.guarnicao, w, 0.28, 0.74, cx, a.ate, a.faixa) end
			if a.ripas and y0 == 0 and topo > 3 then
				local n = math.max(math.floor(w / 2.5 + 0.5), 1)
				for i = 1, n do por(a.baixo, w / n - 0.7, topo - 1.9, 0.62, x0 + (i - 0.5) * w / n, 0.7 + (topo - 0.7) / 2) end
			end
		end
	end
	if tipo == "10" or tipo == "5" then
		pano(-L / 2, L / 2, 0, alt)
	else
		local v = ({ porta = { 2.5, 0, 8.5 }, arco = { 4, 0, 10.5 }, janela = { 2.5, 2.5, 9.5 }, duto = { 2.5, 0, 5 }, passagem = { 2.2, 0, 7.5 }, rasgada = { 2.2, 0, 7.5 } })[tipo]
		pano(-L / 2, -v[1], 0, alt)
		pano(v[1], L / 2, 0, alt)
		pano(-v[1], v[1], v[3], alt)
		if v[2] > 0 then pano(-v[1], v[1], 0, v[2]) end
		if tipo == "arco" then
			por(a.guarnicao, 0.5, 10.5, 0.75, -4.25, 5.25)
			por(a.guarnicao, 0.5, 10.5, 0.75, 4.25, 5.25)
			por(a.guarnicao, 9, 0.6, 0.75, 0, 10.8)
		end
	end
	if a.guarnicao ~= "cimento" and a.guarnicao ~= "azulejo_branco" and a.guarnicao ~= "azulejo_verde" then por(a.guarnicao, L, 0.45, 0.7, 0, alt - 0.225) end
	return t
end

------------------------------------------------------------------------------------------------------- portas e vãos
local function batente(m, cor) return { { "Batente", m, 0.62, 9, 1.4, -2.68, 4.5, 0, nil, nil, nil, nil, cor }, { "Batente", m, 0.62, 9, 1.4, 2.68, 4.5, 0, nil, nil, nil, nil, cor }, { "Batente", m, 4.76, 0.6, 1.4, 0, 8.7, 0, nil, nil, nil, nil, cor } } end
local function macaneta(m) return { { "Folha", m, 0.4, 0.4, 0.4, -1.9, 4, -0.35, nil, nil, nil, "b" }, { "Folha", m, 0.4, 0.4, 0.4, -1.9, 4, 0.35, nil, nil, nil, "b" }, { "Folha", m, 0.5, 1.2, 0.36, -1.9, 3.9, 0 } } end
local function almofadas(m, cor)
	return { { "Folha", m, 1.7, 2.6, 0.44, -1.05, 1.9, 0, nil, nil, nil, nil, cor }, { "Folha", m, 1.7, 2.6, 0.44, 1.05, 1.9, 0, nil, nil, nil, nil, cor }, { "Folha", m, 1.7, 2.4, 0.44, -1.05, 6.6, 0, nil, nil, nil, nil, cor }, { "Folha", m, 1.7, 2.4, 0.44, 1.05, 6.6, 0, nil, nil, nil, nil, cor } }
end
local function folha(m, cor) return { { "Folha", m, 4.7, 8.3, 0.3, 0, 4.2, 0, nil, nil, nil, nil, cor } } end
P.porta_quarto = function() return junta(batente("mogno"), folha("mogno"), almofadas("mogno", C(96, 56, 38)), macaneta("latao"), { { "Folha", "latao", 1.3, 0.8, 0.5, 0, 4.4, -0.02 } }) end
P.porta_banheiro = function() return junta(batente("madeira_pintada"), folha("madeira_pintada"), almofadas("madeira_pintada"), macaneta("latao")) end
P.porta_servico = function() return junta(batente("madeira_velha"), folha("madeira_velha"), macaneta("ferro"), { { "Folha", "metal_pintado", 4.4, 1.3, 0.36, 0, 0.8, 0 }, { "Folha", "latao", 2.2, 0.7, 0.4, 0, 6.2, -0.02 } }) end
P.porta_seguranca = function() return junta(batente("ferro"), folha("metal_pintado"), macaneta("cromado"), { { "Folha", "vidro_sujo", 0.9, 2.2, 0.36, 0.9, 6.2, 0 }, { "Folha", "ferro", 1.2, 0.16, 0.42, 0.9, 7.4, 0 }, { "Folha", "ferro", 1.2, 0.16, 0.42, 0.9, 5, 0 },
	{ "LuzTranca", "luz", 0.3, 0.3, 0.44, -1.9, 5, 0 } }) end
P.porta_corta_fogo = function(e)
	local cor = C(150, 62, 52)
	return junta(batente("ferro"), folha("metal_pintado", cor), { { "Folha", "ferro", 4, 0.3, 0.5, 0, 3.7, 0.36, nil, nil, nil }, { "Folha", "ferro", 0.3, 0.7, 0.4, -1.9, 3.8, -0.3 }, { "Folha", "metal_pintado", 3.9, 7.4, 0.36, 0, 4.2, 0, nil, nil, nil, nil, C(128, 50, 42) } })
end
P.porta_principal = function()
	local t = {}
	for i, s in ipairs({ -1, 1 }) do
		local n = i == 1 and "FolhaD" or "FolhaE"
		for _, x in ipairs({ 0.3, 3.65 }) do table.insert(t, { n, "mogno", 0.6, 10.4, 0.5, s * x, 5.2, 0 }) end
		for _, y in ipairs({ 0.9, 4.6, 10 }) do table.insert(t, { n, "mogno", 2.9, y < 1 and 1.8 or 0.7, 0.5, s * 1.98, y, 0 }) end
		table.insert(t, { n, "vidro_sujo", 2.9, 8.4, 0.12, s * 1.98, 5.6, 0 })
		table.insert(t, { n, "latao", 0.2, 1.8, 0.7, s * 0.45, 4.8, 0 })
	end
	for i = -3, 3 do table.insert(t, { "Fixo", "ferro", 0.62, 0.2, 0.2, i * 0.5, 4.7 - math.abs(i) * 0.1, -0.48, 0, 0, (i % 2) * 40 }) end
	table.insert(t, { "Fixo", "latao", 0.55, 0.7, 0.24, 0, 4.2, -0.48 })
	return t
end
P.janela = function()
	return { { "LuzVidro", "luz", 4.3, 6.3, 0.08, 0, 3.5, 0.1 }, { "Fixo", "madeira_pintada", 0.4, 7, 0.6, -2.3, 3.5, 0 }, { "Fixo", "madeira_pintada", 0.4, 7, 0.6, 2.3, 3.5, 0 }, { "Fixo", "madeira_pintada", 4.2, 0.4, 0.6, 0, 0.2, 0 }, { "Fixo", "madeira_pintada", 4.2, 0.4, 0.6, 0, 6.8, 0 },
		{ "Fixo", "madeira_pintada", 0.2, 6.2, 0.3, 0, 3.5, 0 }, { "Fixo", "madeira_pintada", 4.2, 0.2, 0.3, 0, 3.5, 0 }, { "Fixo", "madeira_pintada", 4.2, 0.12, 0.26, 0, 5.2, 0 }, { "Fixo", "madeira_pintada", 4.2, 0.12, 0.26, 0, 1.8, 0 } }
end
P.cortina = function(e)
	local t = { { "Fixo", "latao", 0.22, 7.5, 0.22, 0, 4.5, -0.4, nil, nil, nil, "x" }, { "Fixo", "latao", 0.4, 0.4, 0.4, -3.55, 4.5, -0.4, nil, nil, nil, "b" }, { "Fixo", "latao", 0.4, 0.4, 0.4, 3.55, 4.5, -0.4, nil, nil, nil, "b" } }
	for s = -1, 1, 2 do
		for i = 0, 3 do
			local h = 8.9 - ((e and i > 1) and i * 1.3 or (i % 2) * 0.12)
			table.insert(t, { s < 0 and "PanoD" or "PanoE", "tecido_cortina", 0.5, h, 0.32, s * (3.35 - i * 0.44), 4.45 - h / 2, -0.4 + (i % 2) * 0.16, 0, 0, 0 })
		end
	end
	return t
end
P.coluna_saguao = function()
	return { { "Fixo", "mogno", 3, 1.4, 3, 0, 0.7, 0 }, { "Fixo", "mogno", 2.6, 0.5, 2.6, 0, 1.65, 0 }, { "Fixo", "marmore", 2.1, 22, 2.1, 0, 12.6, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 2.3, 0.3, 2.3, 0, 2.05, 0, nil, nil, nil, "c" },
		{ "Fixo", "latao", 2.3, 0.3, 2.3, 0, 23.4, 0, nil, nil, nil, "c" }, { "Fixo", "mogno", 2.6, 1, 2.6, 0, 24.2, 0 }, { "Fixo", "mogno", 3, 1.3, 3, 0, 25.35, 0 } }
end
P.coluna_concreto = function() return { { "Fixo", "concreto", 2.4, 12, 2.4, 0, 6, 0 }, { "Fixo", "metal_pintado", 2.48, 0.7, 2.48, 0, 3.6, 0, nil, nil, nil, nil, C(196, 158, 62) }, { "Fixo", "metal_pintado", 2.48, 0.7, 2.48, 0, 1.8, 0, nil, nil, nil, nil, C(196, 158, 62) } } end

------------------------------------------------------------------------------------------------------- escadas
P.escada_nobre = function()
	return rep({}, 14, function(i, a)
		local z = -(i - 0.5) * 10 / 14
		a("Fixo", "mogno", 10, i * 0.5, 10 / 14, 0, i * 0.25, z)
		a("Fixo", "passadeira", 5.4, 0.08, 10 / 14 - 0.02, 0, i * 0.5 - 0.02, z)
		a("Fixo", "latao", 5.6, 0.1, 0.1, 0, i * 0.5 - 0.44, z + 10 / 28 - 0.02)
	end)
end
P.escada_concreto = function()
	return rep({}, 14, function(i, a)
		local z = -(i - 0.5) * 10 / 14
		a("Fixo", "cimento", 10, i * 0.5, 10 / 14, 0, i * 0.25, z)
		a("Fixo", "ferro", 10, 0.1, 0.12, 0, i * 0.5 - 0.05, z + 10 / 28 - 0.07)
	end)
end
P.balaustrada_10 = function(e)
	local t = { { "Fixo", "mogno", 10, 0.35, 0.6, 0, 3.42, 0 }, { "Fixo", "mogno", 10, 0.3, 0.5, 0, 0.35, 0 } }
	for i = 1, 13 do
		if not (e and (i == 5 or i == 6 or i == 9)) then
			table.insert(t, { "Fixo", "mogno", 0.26, 2.8, 0.26, -5 + (i - 0.5) * 10 / 13, 1.85, 0, nil, nil, nil, "c" })
			table.insert(t, { "Fixo", "mogno", 0.4, 0.5, 0.4, -5 + (i - 0.5) * 10 / 13, 1.6, 0, nil, nil, nil, "b" })
		end
	end
	return t
end
P.balaustrada_lance = function()
	local a = math.deg(math.atan(0.7))
	local t = { { "Fixo", "mogno", 0.6, 0.35, 12, 0, 6.92, -5, a, 0, 0 }, { "Fixo", "mogno", 0.5, 0.35, 12, 0, 3.95, -5, a, 0, 0 } }
	for i = 1, 12 do
		local z = (i - 0.5) * 10 / 12
		table.insert(t, { "Fixo", "mogno", 0.26, 2.9, 0.26, 0, z * 0.7 + 1.95, -z, nil, nil, nil, "c" })
	end
	return t
end
P.pilar_balaustrada = function() return { { "Fixo", "mogno", 1, 3.9, 1, 0, 1.95, 0 }, { "Fixo", "mogno", 1.2, 0.25, 1.2, 0, 4, 0 }, { "Fixo", "latao", 0.86, 0.86, 0.86, 0, 4.5, 0, nil, nil, nil, "b" }, { "Fixo", "mogno", 1.2, 0.5, 1.2, 0, 0.25, 0 } } end
P.corrimao_lance = function()
	local a = math.deg(math.atan(0.7))
	return { { "Fixo", "ferro", 0.24, 12, 0.24, 0, 6.45, -5, a - 90, 0, 0, "c" }, { "Fixo", "ferro", 0.18, 3, 0.18, 0, 2, -0.6, nil, nil, nil, "c" }, { "Fixo", "ferro", 0.18, 3, 0.18, 0, 5, -5, nil, nil, nil, "c" }, { "Fixo", "ferro", 0.18, 3, 0.18, 0, 8.1, -9.4, nil, nil, nil, "c" } }
end

------------------------------------------------------------------------------------------------------- recepção e elevador
P.balcao_recepcao = function()
	local t = { { "Fixo", "mogno", 19.4, 3.7, 2.7, 0, 1.85, 0 }, { "Fixo", "marmore", 20, 0.34, 3.4, 0, 4.03, 0 }, { "Fixo", "mogno", 19.8, 0.5, 3, 0, 0.25, 0 }, { "Fixo", "latao", 0.2, 19.2, 0.2, 0, 0.75, -1.58, nil, nil, nil, "x" }, { "Gaveta", "mogno", 3, 1, 0.5, 5, 3, 1.3, nil, nil, nil, nil, C(96, 56, 38) },
		{ "Gaveta", "latao", 0.7, 0.16, 0.2, 5, 3, 1.6 }, { "Fixo", "latao", 2.2, 2.2, 0.12, 0, 2.2, -1.5 }, { "Fixo", "mogno", 0.4, 1.5, 0.12, 0, 2, -1.58 }, { "Fixo", "mogno", 1.5, 0.24, 0.12, 0, 2.6, -1.58, 0, 0, 24 } }
	for i = -4, 4 do if i ~= 0 then table.insert(t, { "Fixo", "mogno", 1.7, 2.3, 0.16, i * 2.1, 2.1, -1.42, nil, nil, nil, nil, C(96, 56, 38) }) end end
	return t
end
P.painel_patamar = function() return { { "Fixo", "mogno", 10, 7, 0.5, 0, 3.5, -0.25 } } end
P.painel_chaves = function()
	local t = { { "Fixo", "mogno", 8, 6, 0.24, 0, 0, -0.12 } }
	for i = 0, 4 do table.insert(t, { "Fixo", "mogno", 8, 0.2, 0.66, 0, -2.9 + i * 1.45, -0.47 }) end
	for i = 0, 6 do table.insert(t, { "Fixo", "mogno", 0.2, 5.9, 0.62, -3.9 + i * 1.3, 0, -0.45 }) end
	for i, q in ipairs({ { 0, 0 }, { 2, 0 }, { 3, 1 }, { 5, 1 }, { 1, 2 }, { 4, 2 }, { 0, 3 }, { 3, 3 } }) do
		table.insert(t, { "Fixo", "latao", 0.2, 0.7, 0.1, -3.25 + q[1] * 1.3, -2.2 + q[2] * 1.45, -0.5, 0, 0, i * 7 - 20 })
		if i % 2 == 0 then table.insert(t, { "Fixo", "papel_velho", 0.8, 0.5, 0.06, -3.25 + q[1] * 1.3, -2.5 + q[2] * 1.45, -0.36, -14, 0, 0 }) end
	end
	return t
end
P.sino_recepcao = function() return { { "Fixo", "mogno", 0.8, 0.12, 0.8, 0, 0.06, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 0.62, 0.5, 0.62, 0, 0.28, 0, nil, nil, nil, "b" }, { "Fixo", "latao", 0.12, 0.14, 0.12, 0, 0.53, 0, nil, nil, nil, "c" } } end
P.placa_latao = function() return { { "Fixo", "latao", 6, 1.4, 0.1, 0, 0, -0.05 }, { "Fixo", "mogno", 5.6, 1, 0.1, 0, 0, -0.12, nil, nil, nil, nil, C(46, 24, 16) }, { "Fixo", "latao", 0.14, 0.14, 0.1, -2.85, 0, -0.14, nil, nil, nil, "z" }, { "Fixo", "latao", 0.14, 0.14, 0.1, 2.85, 0, -0.14, nil, nil, nil, "z" } } end
P.elevador_moldura = function()
	return { { "Fixo", "marmore", 1.9, 12, 1.5, -4.05, 6, 0 }, { "Fixo", "marmore", 1.9, 12, 1.5, 4.05, 6, 0 }, { "Fixo", "marmore", 6.2, 3, 1.5, 0, 10.5, 0 }, { "Fixo", "latao", 0.22, 9.1, 1.6, -3.1, 4.55, 0 }, { "Fixo", "latao", 0.22, 9.1, 1.6, 3.1, 4.55, 0 }, { "Fixo", "latao", 6.4, 0.22, 1.6, 0, 9.1, 0 },
		{ "Fixo", "latao", 2.3, 2.3, 0.1, 0, 10.55, -0.75, nil, nil, nil, "z" }, { "Fixo", "papel_velho", 2, 2, 0.1, 0, 10.55, -0.77, nil, nil, nil, "z" }, { "Ponteiro", "ferro", 0.12, 0.85, 0.06, 0, 10.72, -0.77 } }
end
P.elevador_cabine = function(e)
	local t = { { "Fixo", "taco", 7.8, 0.1, 7.8, 0, 0.05, 0 }, { "Fixo", "mogno", 8, 0.5, 8, 0, 10.2, 0 }, { "Fixo", "latao", 7.9, 0.2, 7.9, 0, 9.85, 0 }, { "LuzTeto", "luz", 2.6, 0.18, 2.6, 0, 9.7, 0, nil, nil, nil, "c" } }
	for s = -1, 1, 2 do
		table.insert(t, { "Fixo", "mogno", 0.3, 4.4, 7.9, s * 3.85, 2.2, 0 })
		table.insert(t, { "Fixo", "latao", 0.34, 0.2, 7.9, s * 3.82, 4.5, 0 })
		table.insert(t, { "Fixo", "mogno", 0.16, 5.2, 7.9, s * 3.92, 7.2, 0, nil, nil, nil, nil, C(120, 74, 50) })
		for z = -3, 3, 1.5 do table.insert(t, { "Fixo", "latao", 0.14, 5.2, 0.14, s * 3.76, 7.2, z, nil, nil, nil, "c" }) end
	end
	for _, g in ipairs({ { "GradeFrente", -3.85 }, { "GradeTras", 3.85 } }) do
		for i = 0, 10 do
			local torto = (e and i % 4 == 1) and 5 or 0
			table.insert(t, { g[1], "latao", 0.14, 9, 0.12, -3.4 + i * 0.68, 4.7, g[2], 0, 0, torto })
		end
		for _, y in ipairs({ 1.2, 4.7, 8.2 }) do table.insert(t, { g[1], "latao", 7, 0.16, 0.16, 0, y, g[2] }) end
	end
	table.insert(t, { "Painel", "latao", 0.12, 2.4, 1.3, -3.62, 4.6, -2.4 })
	for i = 0, 4 do table.insert(t, { "Painel", "porcelana", 0.26, 0.14, 0.26, -3.56, 3.8 + i * 0.4, -2.4, nil, nil, nil, "x" }) end
	return t
end
P.elevador_teclado = function()
	local t = { { "Fixo", "latao", 1.4, 2.2, 0.24, 0, 0, -0.12 }, { "LuzVisor", "luz", 1.05, 0.38, 0.06, 0, 0.78, -0.27 } }
	for l = 0, 3 do for c = -1, 1 do table.insert(t, { "Fixo", "porcelana", 0.28, 0.28, 0.12, c * 0.38, 0.3 - l * 0.38, -0.28, nil, nil, nil, "z" }) end end
	return t
end

------------------------------------------------------------------------------------------------------- quarto
local function cama(L, F, A, m)
	return function(e)
		local t = { { "Fixo", "mogno", L, A, 0.45, 0, A / 2, F / 2 - 0.25 }, { "Fixo", "mogno", L + 0, 0.35, 0.5, 0, A - 0.2, F / 2 - 0.25 }, { "Fixo", "mogno", 0.45, 2.4, 0.45, -L / 2 + 0.25, 1.2, -F / 2 + 0.25 }, { "Fixo", "mogno", 0.45, 2.4, 0.45, L / 2 - 0.25, 1.2, -F / 2 + 0.25 },
			{ "Fixo", "mogno", L, 0.55, F - 0.4, 0, 2.58, -0.1 }, { "Fixo", "tecido_cama", L - 0.4, 0.95, F - 0.7, 0, 3.3, -0.1 }, { "Fixo", "tecido_cortina", L - 0.1, 0.34, F * 0.55, 0, 3.72, -F * 0.2 }, { "Fixo", "tecido_cortina", 0.16, 1.1, F * 0.55, -L / 2 + 0.1, 3.4, -F * 0.2 }, { "Fixo", "tecido_cortina", 0.16, 1.1, F * 0.55, L / 2 - 0.1, 3.4, -F * 0.2 } }
		local n = L > 5 and 2 or 1
		for i = 1, n do table.insert(t, { "Fixo", "tecido_cama", L / n - 0.9, 0.55, 1.5, (i - (n + 1) / 2) * L / n, 4.02, F / 2 - 1.5, -10, e and 14 or 0, 0, nil, C(206, 196, 176) }) end
		return t
	end
end
P.cama_casal = cama(7, 9, 5.5)
P.cama_solteiro = cama(4.4, 8.5, 5)
P.guarda_roupa = function(e)
	local t = { { "Corpo", "mogno", 5, 8.6, 0.25, 0, 4.4, 1.37 }, { "Corpo", "mogno", 0.28, 8.6, 2.7, -2.36, 4.4, 0.1 }, { "Corpo", "mogno", 0.28, 8.6, 2.7, 2.36, 4.4, 0.1 }, { "Corpo", "mogno", 5, 0.45, 3, 0, 8.77, 0 }, { "Corpo", "mogno", 5, 0.4, 3, 0, 0.2, 0 }, { "Corpo", "latao", 0.16, 4.4, 0.16, 0, 7.8, 0.2, nil, nil, nil, "x" } }
	for s = -1, 1, 2 do
		local n = s < 0 and "PortaD" or "PortaE"
		table.insert(t, { n, "mogno", 2.16, 8, 0.2, s * 1.21, 4.45, -1.36 })
		table.insert(t, { n, "mogno", 1.5, 3, 0.28, s * 1.21, 6.4, -1.36, nil, nil, nil, nil, C(96, 56, 38) })
		table.insert(t, { n, "mogno", 1.5, 3, 0.28, s * 1.21, 2.5, -1.36, nil, nil, nil, nil, C(96, 56, 38) })
		table.insert(t, { n, "latao", 0.12, 0.5, 0.1, s * 0.3, 4.4, -1.45 })
	end
	return t
end
P.criado_mudo = function() return { { "Fixo", "mogno", 2.2, 2.1, 1.8, 0, 1.35, 0.05 }, { "Fixo", "mogno", 2.4, 0.2, 2, 0, 2.5, 0 }, { "Fixo", "mogno", 2.3, 0.35, 1.9, 0, 0.18, 0 }, { "Gaveta", "mogno", 1.8, 0.75, 0.16, 0, 1.95, -0.9, nil, nil, nil, nil, C(96, 56, 38) }, { "Gaveta", "latao", 0.4, 0.12, 0.1, 0, 1.95, -0.95 }, { "Fixo", "mogno", 1.8, 0.8, 0.12, 0, 0.95, -0.87, nil, nil, nil, nil, C(96, 56, 38) } } end
P.comoda = function(e)
	local t = { { "Fixo", "mogno", 4.8, 3.4, 1.9, 0, 2, 0.08 }, { "Fixo", "mogno", 5, 0.25, 2.2, 0, 3.87, 0 }, { "Fixo", "mogno", 5, 0.4, 2.1, 0, 0.2, 0 } }
	for i = 0, 2 do
		local fora = (e and i == 1) and 0.05 or 0
		table.insert(t, { i == 2 and "Gaveta" or "Fixo", "mogno", 4.4, 0.95, 0.16, 0, 0.95 + i * 1.08, -0.94 - fora, 0, 0, fora > 0 and 3 or 0, nil, C(96, 56, 38) })
		for s = -1, 1, 2 do table.insert(t, { i == 2 and "Gaveta" or "Fixo", "latao", 0.5, 0.12, 0.1, s * 1.2, 0.95 + i * 1.08, -1.03 }) end
	end
	return t
end
P.abajur = function() return { { "Fixo", "latao", 0.8, 0.16, 0.8, 0, 0.08, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 0.2, 1.3, 0.2, 0, 0.75, 0, nil, nil, nil, "c" }, { "LuzCupula", "luz", 1.3, 0.95, 1.3, 0, 1.85, 0, nil, nil, nil, "c" }, { "Fixo", "tecido_cortina", 1.4, 0.1, 1.4, 0, 1.4, 0, nil, nil, nil, "c" } } end
P.tv_antiga = function() return { { "Fixo", "mogno", 3.2, 2.1, 2.2, 0, 1.1, 0.1 }, { "Fixo", "plastico_bege", 3, 1.9, 0.2, 0, 1.1, -1.08 }, { "Tela", "tela", 1.9, 1.5, 0.12, -0.45, 1.15, -1.18 }, { "Fixo", "ferro", 0.3, 0.3, 0.12, 1.05, 1.5, -1.2, nil, nil, nil, "z" }, { "Fixo", "ferro", 0.3, 0.3, 0.12, 1.05, 0.95, -1.2, nil, nil, nil, "z" },
	{ "Fixo", "cromado", 0.06, 0.7, 0.06, -0.3, 2.42, 0.2, 0, 0, 24, "c" }, { "Fixo", "cromado", 0.06, 0.7, 0.06, 0.3, 2.42, 0.2, 0, 0, -24, "c" } } end
P.telefone = function() return { { "Fixo", "borracha", 1.1, 0.4, 1.1, 0, 0.2, 0 }, { "Fixo", "latao", 0.6, 0.6, 0.08, 0, 0.42, -0.2, 70, 0, 0, "z" }, { "Fone", "borracha", 1.24, 0.2, 0.26, 0, 0.72, 0.28 }, { "Fone", "borracha", 0.28, 0.3, 0.32, -0.5, 0.6, 0.28 }, { "Fone", "borracha", 0.28, 0.3, 0.32, 0.5, 0.6, 0.28 } } end
P.poltrona = function(e) return { { "Fixo", "couro", 3, 1.1, 2.9, 0, 1.3, -0.2 }, { "Fixo", "couro", 2.7, 0.5, 2.5, 0, 2, -0.3, e and 5 or 0, 0, e and 4 or 0 }, { "Fixo", "couro", 3.6, 3.2, 0.7, 0, 2.15, 1.35 }, { "Fixo", "couro", 0.6, 2.5, 3.1, -1.55, 1.4, -0.1 }, { "Fixo", "couro", 0.6, 2.5, 3.1, 1.55, 1.4, -0.1 }, { "Fixo", "mogno", 3.4, 0.4, 3.2, 0, 0.45, 0 }, { "Fixo", "latao", 3.6, 0.1, 0.08, 0, 0.8, -1.66 } } end
P.cadeira = function() return { { "Fixo", "mogno", 1.9, 0.2, 1.8, 0, 1.95, 0 }, { "Fixo", "couro", 1.6, 0.16, 1.5, 0, 2.1, 0 }, { "Fixo", "mogno", 0.2, 1.9, 0.2, -0.8, 0.95, -0.75 }, { "Fixo", "mogno", 0.2, 1.9, 0.2, 0.8, 0.95, -0.75 }, { "Fixo", "mogno", 0.2, 4, 0.2, -0.8, 2, 0.8 }, { "Fixo", "mogno", 0.2, 4, 0.2, 0.8, 2, 0.8 }, { "Fixo", "mogno", 1.6, 0.5, 0.14, 0, 3.7, 0.8 }, { "Fixo", "mogno", 1.6, 0.3, 0.12, 0, 2.9, 0.8 } } end
P.mesa_redonda = function() return { { "Fixo", "mogno", 3.6, 0.24, 3.6, 0, 2.86, 0, nil, nil, nil, "c" }, { "Fixo", "mogno", 0.5, 2.6, 0.5, 0, 1.4, 0, nil, nil, nil, "c" }, { "Fixo", "mogno", 2.2, 0.24, 0.5, 0, 0.12, 0 }, { "Fixo", "mogno", 0.5, 0.24, 2.2, 0, 0.12, 0 } } end
P.malas = function() return { { "Fixo", "couro", 3, 1.4, 1.9, 0, 0.7, 0 }, { "Fixo", "couro", 2.4, 1, 1.5, 0.1, 1.92, 0, 0, 9, 0, nil, C(120, 84, 52) }, { "Fixo", "latao", 0.2, 1.42, 1.94, -0.9, 0.7, 0 }, { "Fixo", "latao", 0.2, 1.42, 1.94, 0.9, 0.7, 0 }, { "Fixo", "borracha", 0.8, 0.14, 0.14, 0.1, 2.5, 0 } } end
local function quadro(L, A, cor, riscos)
	return function()
		local t = { { "Tela", "papel_velho", L - 0.6, A - 0.6, 0.1, 0, 0, -0.12, nil, nil, nil, nil, cor }, { "Fixo", "latao", L, 0.34, 0.25, 0, A / 2 - 0.17, -0.125 }, { "Fixo", "latao", L, 0.34, 0.25, 0, -A / 2 + 0.17, -0.125 }, { "Fixo", "latao", 0.34, A - 0.6, 0.25, -L / 2 + 0.17, 0, -0.125 }, { "Fixo", "latao", 0.34, A - 0.6, 0.25, L / 2 - 0.17, 0, -0.125 } }
		if riscos then -- retrato: ombros, cabeça e o rosto riscado
			table.insert(t, { "Tela", "fumaca", 1.7, 1, 0.04, 0, -1, -0.19 })
			table.insert(t, { "Tela", "papel_velho", 1, 1.3, 0.04, 0, 0.3, -0.19, nil, nil, nil, "z", C(168, 138, 112) })
			for i = 0, 3 do table.insert(t, { "Tela", "fumaca", 0.09, 1.3, 0.03, (i - 1.5) * 0.24, 0.3, -0.22, 0, 0, 18 - i * 9 }) end
		else
			table.insert(t, { "Tela", "fumaca", 1.8, 0.9, 0.04, 0.3, -0.25, -0.19, nil, nil, nil, nil, C(58, 52, 50) })
			table.insert(t, { "Tela", "fumaca", 0.5, 1.4, 0.04, 0.3, 0.05, -0.2, nil, nil, nil, nil, C(48, 42, 40) })
			table.insert(t, { "Tela", "papel_velho", 0.4, 0.4, 0.03, -1.1, 0.6, -0.19, nil, nil, nil, "z", C(224, 214, 176) })
		end
		return t
	end
end
P.quadro_a = quadro(3, 4, C(92, 76, 58), true)
P.quadro_b = quadro(4.5, 3, C(104, 112, 118), false)
P.espelho = function(e)
	local t = { { "Tela", "cromado", 2.5, 4.1, 0.1, 0, 0, -0.16, nil, nil, nil, nil, C(150, 164, 168) }, { "Fixo", "latao", 3, 0.3, 0.3, 0, 2.15, -0.15 }, { "Fixo", "latao", 3, 0.3, 0.3, 0, -2.15, -0.15 }, { "Fixo", "latao", 0.3, 4.1, 0.3, -1.35, 0, -0.15 }, { "Fixo", "latao", 0.3, 4.1, 0.3, 1.35, 0, -0.15 } }
	if e then for i = 0, 4 do table.insert(t, { "Tela", "fumaca", 0.05, 1.5 - i * 0.12, 0.03, math.cos(i * 1.3) * 0.5, 0.4 + math.sin(i * 1.3) * 0.7, -0.23, 0, 0, i * 74 }) end end
	return t
end
P.pia = function() return { { "Fixo", "porcelana", 3, 0.7, 2.1, 0, 2.85, 0.05 }, { "Fixo", "porcelana", 0.9, 2.6, 0.9, 0, 1.3, 0.4, nil, nil, nil, "c" }, { "Fixo", "fumaca", 2.1, 0.04, 1.2, 0, 3.19, -0.1, nil, nil, nil, "c", C(120, 116, 104) }, { "Fixo", "cromado", 0.2, 0.2, 0.9, 0, 3.1, 0.55 } } end
P.vaso_sanitario = function() return { { "Fixo", "porcelana", 1.5, 1.5, 1.9, 0, 0.75, -0.4 }, { "Fixo", "porcelana", 1.8, 0.3, 2, 0, 1.6, -0.45, nil, nil, nil, "c" }, { "Fixo", "porcelana", 2, 1.7, 0.8, 0, 2.6, 1.05 }, { "Fixo", "porcelana", 2, 0.16, 0.9, 0, 3.5, 1.04 }, { "Fixo", "cromado", 0.4, 0.12, 0.12, -0.6, 3.1, 0.6 } } end
P.banheira = function(e)
	return { { "Fixo", "porcelana", 0.4, 2, 7.3, -1.8, 1.5, 0 }, { "Fixo", "porcelana", 0.4, 2, 7.3, 1.8, 1.5, 0 }, { "Fixo", "porcelana", 3.4, 2, 0.4, 0, 1.5, -3.5 }, { "Fixo", "porcelana", 3.4, 2, 0.4, 0, 1.5, 3.5 }, { "Fixo", "porcelana", 3.4, 0.3, 6.8, 0, 0.65, 0 }, { "Fixo", "porcelana", 4, 0.18, 7.5, 0, 2.5, 0, nil, nil, nil, nil, nil },
		{ "Fixo", "agua", 3.3, 0.06, 6.7, 0, e and 2.57 or 1.2, 0 }, { "Fixo", "latao", 0.4, 0.6, 0.4, -1.6, 0.3, -3.1, nil, nil, nil, "b" }, { "Fixo", "latao", 0.4, 0.6, 0.4, 1.6, 0.3, -3.1, nil, nil, nil, "b" }, { "Fixo", "latao", 0.4, 0.6, 0.4, -1.6, 0.3, 3.1, nil, nil, nil, "b" }, { "Fixo", "latao", 0.4, 0.6, 0.4, 1.6, 0.3, 3.1, nil, nil, nil, "b" } }
end
P.cortina_box = function() return rep({ { "Fixo", "cromado", 0.16, 0.16, 7.5, 0, 7.4, 0 } }, 8, function(i, a) a("Fixo", "lona", 0.12, 6.9, 0.95, (i % 2) * 0.12 - 0.06, 3.9, -3.75 + (i - 0.5) * 0.93, 0, 0, 0, nil, C(168, 158, 136)) end) end
P.brinquedos = function() return { { "Fixo", "madeira_pintada", 0.5, 0.5, 0.5, -1, 0.25, -0.9, 0, 20, 0, nil, C(140, 60, 52) }, { "Fixo", "madeira_pintada", 0.5, 0.5, 0.5, -0.4, 0.25, -1.1, 0, 50, 0, nil, C(74, 92, 120) }, { "Fixo", "madeira_pintada", 0.5, 0.5, 0.5, -0.7, 0.74, -1, 0, 5, 0, nil, C(168, 140, 70) }, { "Fixo", "madeira_velha", 1.3, 0.5, 0.35, 0.7, 0.72, 0.6, 0, 30, 0 },
	{ "Fixo", "madeira_velha", 0.4, 0.45, 0.3, 1.2, 0.95, 0.3, 0, 30, 0 }, { "Fixo", "madeira_velha", 1.6, 0.14, 0.2, 0.55, 0.1, 0.3, 0, 30, 0 }, { "Fixo", "madeira_velha", 1.6, 0.14, 0.2, 0.85, 0.1, 0.85, 0, 30, 0 }, { "Fixo", "lona", 0.4, 0.7, 0.3, -0.9, 0.35, 0.8, -60, 20, 0 }, { "Fixo", "lona", 0.36, 0.36, 0.36, -0.9, 0.2, 1.25, nil, nil, nil, "b", C(206, 186, 156) } } end
P.maquina_escrever = function() return { { "Fixo", "ferro", 1.8, 0.45, 1.5, 0, 0.23, 0 }, { "Fixo", "borracha", 0.24, 1.7, 0.24, 0, 0.62, 0.4, nil, nil, nil, "x" }, { "Fixo", "papel_velho", 1.1, 0.42, 0.04, 0, 0.78, 0.5, -10, 0, 0 }, { "Fixo", "porcelana", 1.4, 0.1, 0.7, 0, 0.48, -0.35, 14, 0, 0, nil, C(120, 112, 96) } } end
P.mural_jornais = function()
	local t = { { "Fixo", "papelao", 8, 5, 0.08, 0, 0, -0.04 } }
	for i = 0, 10 do table.insert(t, { "Fixo", "papel_velho", 1.1 + (i * 7 % 5) * 0.14, 1.3 + (i * 3 % 4) * 0.16, 0.04, -3.1 + (i % 4) * 2.05, 1.5 - math.floor(i / 4) * 1.55, -0.1 - (i % 2) * 0.02, 0, 0, (i * 37 % 17) - 8, nil, C(206 - i * 3, 190 - i * 4, 152 - i * 2) }) end
	for _, l in ipairs({ { -1, 0.8, 4.3, 25 }, { 1.2, -0.2, 3.9, -38 }, { -1.4, -0.8, 3.4, 58 } }) do table.insert(t, { "Fixo", "tecido_cortina", l[3], 0.05, 0.04, l[1], l[2], -0.17, 0, 0, l[4], nil, C(170, 30, 36) }) end
	return t
end
P.lencol_espelho = function() return { { "Fixo", "tecido_cama", 3.3, 5, 0.3, 0, 0, -0.15 }, { "Fixo", "tecido_cama", 0.5, 4.8, 0.44, -1.2, -0.05, -0.24, 0, 0, 2 }, { "Fixo", "tecido_cama", 0.5, 4.8, 0.44, 0.1, -0.05, -0.24, 0, 0, -2 }, { "Fixo", "tecido_cama", 0.5, 4.8, 0.42, 1.2, -0.05, -0.23, 0, 0, 1 } } end
P.planta_morta = function()
	return rep({ { "Fixo", "tijolo", 1.6, 1.5, 1.6, 0, 0.75, 0, nil, nil, nil, "c" }, { "Fixo", "tijolo", 1.8, 0.25, 1.8, 0, 1.45, 0, nil, nil, nil, "c" }, { "Fixo", "fumaca", 1.5, 0.06, 1.5, 0, 1.58, 0, nil, nil, nil, "c", C(48, 36, 28) } }, 6, function(i, a)
		local g = i * 60
		a("Fixo", "madeira_velha", 0.1, 2.6, 0.1, math.cos(math.rad(g)) * 0.32, 2.8, math.sin(math.rad(g)) * 0.32, math.sin(math.rad(g)) * 14, 0, -math.cos(math.rad(g)) * 14, "c")
		a("Fixo", "folha_seca", 0.34, 0.9, 0.05, math.cos(math.rad(g)) * 0.72, 3.9 - (i % 3) * 0.5, math.sin(math.rad(g)) * 0.72, 30, -g, 0)
	end)
end

------------------------------------------------------------------------------------------------------- luzes
P.arandela = function(e) return { { "Fixo", "latao", 0.9, 1.5, 0.16, 0, -0.2, -0.08 }, { "Fixo", "latao", 0.16, 0.16, 0.7, 0, -0.5, -0.45 }, { "Fixo", "latao", 0.7, 0.16, 0.7, 0, -0.1, -0.8, nil, nil, nil, "c" }, { "LuzCupula", "luz", 0.95, 1.15, 0.95, 0, 0.55, -0.8, e and 12 or 0, 0, e and 14 or 0, "c" }, { "Fixo", "latao", 0.4, 0.4, 0.4, 0, -0.75, -0.8, nil, nil, nil, "b" } } end
P.lustre = function()
	local t = { { "Fixo", "latao", 0.3, 5, 0.3, 0, -2.5, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 1.6, 1.6, 1.6, 0, -5.4, 0, nil, nil, nil, "b" }, { "Fixo", "latao", 1.6, 0.4, 1.6, 0, -0.2, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 0.7, 0.9, 0.7, 0, -8, 0, nil, nil, nil, "b" }, { "Fixo", "latao", 0.24, 2.4, 0.24, 0, -6.9, 0, nil, nil, nil, "c" } }
	for i = 0, 11 do
		local g = i * 30
		local x, z = math.cos(math.rad(g)) * 5.2, math.sin(math.rad(g)) * 5.2
		table.insert(t, { "Fixo", "latao", 2.76, 0.3, 0.3, x, -7, z, 0, 90 - g, 0 })
		table.insert(t, { "Fixo", "porcelana", 0.32, 0.9, 0.32, x, -6.4, z, nil, nil, nil, "c" })
		table.insert(t, { "LuzVelas", "luz", 0.34, 0.6, 0.34, x, -5.7, z, nil, nil, nil, "b" })
		if i % 3 == 0 then table.insert(t, { "Fixo", "latao", 5.2, 0.2, 0.2, x / 2, -6.9, z / 2, 0, -g, 0 }) end
		if i % 3 == 1 then table.insert(t, { "Fixo", "latao", 0.08, 6, 0.08, x * 0.52, -3.8, z * 0.52, math.sin(math.rad(g)) * -40, 0, math.cos(math.rad(g)) * 40, "c" }) end
	end
	return t
end
P.luminaria_teto = function(e) return { { "Fixo", "latao", 1.4, 0.3, 1.4, 0, -0.15, 0, nil, nil, nil, "c" }, { "LuzVidro", "luz", 1.9, 1.2, 1.9, 0, -0.95, 0, e and 10 or 0, 0, 0, "b" }, { "Fixo", "latao", 2, 0.12, 2, 0, -0.5, 0, nil, nil, nil, "c" } } end
P.lampada_tubular = function(e) return { { "Fixo", "metal_pintado", 5, 0.26, 1, 0, -0.13, 0, nil, nil, nil, nil, C(170, 174, 164) }, { "LuzTubo", "luz", 0.24, 4.5, 0.24, 0, -0.4, -0.22, nil, nil, nil, "x" }, { "LuzTubo", "luz", 0.24, 4.5, 0.24, 0, -0.4, 0.22, nil, nil, nil, "x" }, { "Fixo", "ferro", 0.2, 0.3, 0.9, -2.35, -0.4, 0 }, { "Fixo", "ferro", 0.2, 0.3, 0.9, 2.35, -0.4, 0 } } end
P.poste_rua = function() return { { "Fixo", "ferro", 0.6, 15, 0.6, 0, 7.5, 0 }, { "Fixo", "ferro", 3.3, 0.25, 0.25, 1.6, 14, 0 }, { "LuzVidro", "luz", 1, 1.1, 1, 3.24, 12.2, 0 } } end
P.arvore_morta = function() return { { "Fixo", "madeira_velha", 1.1, 11, 1.1, 0, 5.5, 0 }, { "Fixo", "madeira_velha", 7, 0.4, 0.4, 0, 9, 0 }, { "Fixo", "madeira_velha", 0.4, 0.4, 6, 0, 11, 0 } } end
P.muro_rua_10 = function() return { { "Fixo", "tijolo", 10, 2.7, 0.9, 0, 1.35, 0 }, { "Fixo", "tijolo", 1.3, 6.8, 1.3, -4.3, 3.4, 0 }, { "Fixo", "ferro", 8.6, 0.2, 0.2, 0.7, 5.8, 0 } } end
P.letreiro_rua = function() return { { "Fixo", "ferro", 0.5, 13.5, 0.5, -4.6, 6.75, 0 }, { "Fixo", "ferro", 0.5, 13.5, 0.5, 4.6, 6.75, 0 }, { "Fixo", "metal_pintado", 13, 5.5, 0.6, 0, 9.35, 0 }, { "LuzNeon", "luz", 10.6, 2, 0.1, 0, 8.7, -0.6 }, { "LuzVagas", "luz", 4.6, 1.3, 0.1, 0, 5.45, -0.3 } } end
P.luz_emergencia = function() return { { "Fixo", "plastico_bege", 1.4, 0.55, 0.36, 0, -0.15, -0.18 }, { "LuzVidro", "luz", 0.44, 0.44, 0.3, -0.4, 0.2, -0.42, nil, nil, nil, "z" }, { "LuzVidro", "luz", 0.44, 0.44, 0.3, 0.4, 0.2, -0.42, nil, nil, nil, "z" } } end
P.placa_saida = function() return { { "Fixo", "ferro", 3, 1.2, 0.2, 0, 0, -0.1 }, { "LuzVidro", "luz", 2.8, 1, 0.08, 0, 0, -0.24 } } end

------------------------------------------------------------------------------------------------------- escritório e segurança
P.mesa_escritorio = function() return { { "Fixo", "mogno", 7, 0.24, 3.6, 0, 3.08, 0 }, { "Fixo", "couro", 5.4, 0.03, 2.4, 0, 3.19, 0, nil, nil, nil, nil, C(52, 66, 48) }, { "Fixo", "mogno", 1.9, 2.96, 3.2, -2.4, 1.48, 0 }, { "Fixo", "mogno", 1.9, 2.96, 3.2, 2.4, 1.48, 0 }, { "Fixo", "mogno", 3, 2.4, 0.2, 0, 1.76, -1.4 }, { "Gaveta", "mogno", 2.7, 0.6, 0.2, 0, 2.62, 1.62, nil, nil, nil, nil, C(96, 56, 38) }, { "Gaveta", "latao", 0.5, 0.12, 0.1, 0, 2.62, 1.74 },
	{ "Fixo", "latao", 0.4, 0.1, 0.1, 2.4, 2.3, 1.64 }, { "Fixo", "latao", 0.4, 0.1, 0.1, 2.4, 1.4, 1.64 }, { "Fixo", "latao", 0.4, 0.1, 0.1, -2.4, 2.3, 1.64 }, { "Fixo", "latao", 0.4, 0.1, 0.1, -2.4, 1.4, 1.64 } } end
P.cadeira_escritorio = function() return { { "Fixo", "couro", 2.1, 0.45, 2.1, 0, 2, 0 }, { "Fixo", "couro", 2, 2, 0.4, 0, 3.4, 0.95 }, { "Fixo", "cromado", 0.3, 1.5, 0.3, 0, 1.1, 0, nil, nil, nil, "c" }, { "Fixo", "cromado", 2.4, 0.2, 0.3, 0, 0.3, 0 }, { "Fixo", "cromado", 0.3, 0.2, 2.4, 0, 0.3, 0 }, { "Fixo", "mogno", 0.24, 0.2, 1.4, -1.15, 2.9, 0.1 }, { "Fixo", "mogno", 0.24, 0.2, 1.4, 1.15, 2.9, 0.1 } } end
P.estante = function(e)
	local t = { { "Fixo", "mogno", 6, 9, 0.2, 0, 4.5, 0.8 }, { "Fixo", "mogno", 0.24, 9, 1.8, -2.88, 4.5, 0 }, { "Fixo", "mogno", 0.24, 9, 1.8, 2.88, 4.5, 0 } }
	for i = 0, 5 do table.insert(t, { "Fixo", "mogno", 5.6, 0.2, 1.7, 0, 0.1 + i * 1.76, 0 }) end
	local cores = { C(92, 40, 36), C(58, 66, 48), C(52, 58, 76), C(112, 86, 52) }
	for i = 0, 4 do
		for j = 0, 3 do
			if not (e and (i + j) % 3 == 0) then
				local h = 1.1 + ((i * 5 + j * 3) % 4) * 0.1
				table.insert(t, { "Fixo", "couro", 1.05, h, 1.1, -2.1 + j * 1.35, 0.2 + i * 1.76 + h / 2, 0.1, 0, 0, (j == 3 and i % 2 == 0) and 9 or 0, nil, cores[(i + j) % 4 + 1] })
			end
		end
	end
	return t
end
P.arquivo = function(e)
	local t = { { "Fixo", "metal_pintado", 2, 5.4, 2.4, 0, 2.7, 0.08 } }
	for i = 0, 3 do
		local n = i == 3 and "Gaveta" or "Fixo"
		table.insert(t, { n, "metal_pintado", 1.8, 1.2, 0.12, 0, 0.72 + i * 1.32, -1.17, nil, nil, nil, nil, C(112, 124, 116) })
		table.insert(t, { n, "cromado", 0.6, 0.12, 0.08, 0, 0.6 + i * 1.32, -1.26 })
	end
	return t
end
P.cofre = function() return { { "Fixo", "ferro", 2.6, 3, 2.4, 0, 1.5, 0.08 }, { "Porta", "ferro", 2.2, 2.5, 0.2, 0, 1.5, -1.14, nil, nil, nil, nil, C(78, 78, 84) }, { "Porta", "latao", 0.7, 0.7, 0.1, 0, 1.7, -1.24, nil, nil, nil, "z" }, { "Porta", "cromado", 0.9, 0.12, 0.1, 0, 1, -1.24 } } end
P.relogio_carrilhao = function() return { { "Fixo", "mogno", 2.4, 1.4, 1.7, 0, 0.7, 0 }, { "Fixo", "mogno", 1.8, 4.4, 1.3, 0, 3.6, 0.1 }, { "Fixo", "mogno", 2.4, 2.3, 1.7, 0, 6.95, 0 }, { "Fixo", "mogno", 2.6, 0.5, 1.8, 0, 8.3, 0 }, { "Fixo", "mogno", 1.2, 0.45, 1.2, 0, 8.76, 0 }, { "Fixo", "papel_velho", 1.7, 1.7, 0.1, 0, 7, -0.86, nil, nil, nil, "z" }, { "Fixo", "ferro", 0.1, 0.7, 0.04, 0, 7.25, -0.89, 0, 0, 12 },
	{ "Fixo", "ferro", 0.1, 0.5, 0.04, 0.2, 7.05, -0.89, 0, 0, -70 }, { "Fixo", "vidro_sujo", 1.2, 3.6, 0.06, 0, 3.6, -0.58 }, { "Pendulo", "latao", 0.1, 2.4, 0.08, 0, 4.4, -0.62 }, { "Pendulo", "latao", 0.7, 0.7, 0.08, 0, 3.1, -0.64, nil, nil, nil, "z" } } end
P.mesa_seguranca = function()
	local t = { { "Fixo", "metal_pintado", 10, 0.3, 3.4, 0, 2.95, 0.1 }, { "Fixo", "metal_pintado", 0.4, 2.8, 3.2, -4.8, 1.4, 0.1 }, { "Fixo", "metal_pintado", 0.4, 2.8, 3.2, 4.8, 1.4, 0.1 }, { "Fixo", "metal_pintado", 9.4, 2.4, 0.2, 0, 1.6, 1.6 }, { "Fixo", "ferro", 5, 0.4, 1.3, 1, 3.22, 0.9, 14, 0, 0 } }
	for i = 0, 5 do table.insert(t, { "LuzPainel", "luz", 0.24, 0.12, 0.24, -1 + i * 0.8, 3.4, 0.7, 14, 0, 0 }) end
	return t
end
P.monitores = function()
	local t = { { "Fixo", "ferro", 10, 0.24, 1.8, 0, -2.38, -0.9 }, { "Fixo", "ferro", 10, 0.24, 1.8, 0, 0.02, -0.9 } }
	for i = 0, 5 do
		local x, y = (i % 3 - 1) * 3.3, i < 3 and 1.3 or -1.15
		table.insert(t, { "Fixo", "plastico_bege", 3, 2.2, 1.9, x, y, -1, nil, nil, nil, nil, C(96, 92, 84) })
		table.insert(t, { "Tela" .. (i + 1), "tela", 2.4, 1.75, 0.1, x - 0.1, y, -1.98 })
	end
	return t
end
P.gravador_fita = function() return { { "Fixo", "ferro", 2.4, 0.8, 1.7, 0, 0.42, 0.04 }, { "Fixo", "fumaca", 1.4, 0.24, 0.08, -0.3, 0.55, -0.83 }, { "LuzPainel", "luz", 0.5, 0.14, 0.06, 0.8, 0.55, -0.84 }, { "Fixo", "cromado", 1.8, 0.12, 0.08, 0, 0.24, -0.84 } } end
P.armario_metal = function()
	return { { "Corpo", "metal_pintado", 3.6, 8.4, 0.16, 0, 4.2, 1.3 }, { "Corpo", "metal_pintado", 0.18, 8.4, 2.5, -1.7, 4.2, 0.1 }, { "Corpo", "metal_pintado", 0.18, 8.4, 2.5, 1.7, 4.2, 0.1 }, { "Corpo", "metal_pintado", 3.6, 0.3, 2.7, 0, 8.25, 0.02 }, { "Corpo", "metal_pintado", 3.6, 0.3, 2.7, 0, 0.15, 0.02 }, { "Porta", "metal_pintado", 1.5, 7.7, 0.14, -0.88, 4.2, -1.26, nil, nil, nil, nil, C(104, 118, 110) },
		{ "Porta", "metal_pintado", 1.5, 7.7, 0.14, 0.88, 4.2, -1.26, nil, nil, nil, nil, C(104, 118, 110) }, { "Porta", "metal_pintado", 0.3, 1.2, 0.1, 0, 7.4, -1.26 }, { "Porta", "metal_pintado", 0.3, 3, 0.1, 0, 1.9, -1.26 }, { "Porta", "ferro", 1.1, 0.1, 0.06, -0.88, 7, -1.36 }, { "Porta", "ferro", 1.1, 0.1, 0.06, -0.88, 6.7, -1.36 }, { "Porta", "cromado", 0.16, 0.7, 0.1, -1.3, 4.2, -1.35 } }
end
P.caixa_fusiveis = function() return { { "Fixo", "metal_pintado", 3, 4, 0.16, 0, 0, -0.08 }, { "Fixo", "metal_pintado", 0.16, 4, 0.8, -1.42, 0, -0.4 }, { "Fixo", "metal_pintado", 0.16, 4, 0.8, 1.42, 0, -0.4 }, { "Fixo", "metal_pintado", 3, 0.16, 0.8, 0, 1.92, -0.4 }, { "Fixo", "metal_pintado", 3, 0.16, 0.8, 0, -1.92, -0.4 }, { "Fixo", "borracha", 2.6, 1.9, 0.2, 0, 0, -0.26 },
	{ "Fixo", "latao", 0.5, 0.2, 0.2, -0.8, 0.8, -0.44 }, { "Fixo", "latao", 0.5, 0.2, 0.2, -0.8, -0.8, -0.44 }, { "Fixo", "latao", 0.5, 0.2, 0.2, 0, 0.8, -0.44 }, { "Fixo", "latao", 0.5, 0.2, 0.2, 0, -0.8, -0.44 }, { "Fixo", "latao", 0.5, 0.2, 0.2, 0.8, 0.8, -0.44 }, { "Fixo", "latao", 0.5, 0.2, 0.2, 0.8, -0.8, -0.44 },
	{ "LuzEstado", "luz", 0.4, 0.3, 0.12, 0, 1.45, -0.3 }, { "Tampa", "metal_pintado", 2.9, 3.9, 0.1, 0, 0, -0.85, nil, nil, nil, nil, C(112, 124, 116) } } end

------------------------------------------------------------------------------------------------------- subsolo
P.gerador = function()
	return { { "Fixo", "ferro", 10, 0.6, 5, 0, 0.3, 0 }, { "Fixo", "metal_pintado", 5.6, 3.8, 3.6, -1.4, 2.6, 0.1, nil, nil, nil, nil, C(168, 124, 56) }, { "Fixo", "ferro", 3, 5, 3, -1.6, 4.4, 0.1, nil, nil, nil, "x" }, { "Fixo", "metal_pintado", 2.6, 4.6, 3.2, 3.4, 2.9, 0.4 }, { "Fixo", "ferro", 2.2, 1.8, 0.2, 3.4, 4.2, -1.3 }, { "Fixo", "ferrugem", 0.7, 2, 0.7, -3, 5.4, 0.8, nil, nil, nil, "c" },
		{ "LuzPainel", "luz", 0.3, 0.3, 0.12, 2.8, 4.7, -1.42, nil, nil, nil, "z" }, { "LuzPainel", "luz", 0.3, 0.3, 0.12, 3.4, 4.7, -1.42, nil, nil, nil, "z" }, { "LuzPainel", "luz", 0.3, 0.3, 0.12, 4, 4.7, -1.42, nil, nil, nil, "z" }, { "Fixo", "papel_velho", 0.7, 0.7, 0.1, 2.9, 3.9, -1.42, nil, nil, nil, "z" }, { "Fixo", "papel_velho", 0.7, 0.7, 0.1, 3.9, 3.9, -1.42, nil, nil, nil, "z" },
		{ "Alavanca", "ferro", 0.24, 1.6, 0.24, 3.4, 3.6, -1.75, 24, 0, 0 }, { "Alavanca", "ferrugem", 0.46, 0.46, 0.46, 3.4, 4.3, -2.1, nil, nil, nil, "b", C(150, 40, 34) }, { "Ventoinha", "ferro", 0.2, 3.2, 0.5, -4.6, 3, 0 }, { "Ventoinha", "ferro", 0.2, 0.5, 3.2, -4.6, 3, 0 }, { "Fixo", "ferro", 0.14, 3.6, 0.14, -4.85, 3, 0.9 }, { "Fixo", "ferro", 0.14, 3.6, 0.14, -4.85, 3, -0.9 } }
end
P.tanque = function(e) return { { "Fixo", e and "ferrugem" or "metal_pintado", 4.4, 4.4, 7.8, 0, 3.1, 0, nil, nil, nil, "z" }, { "Fixo", "ferro", 4.6, 0.4, 0.6, 0, 0.9, -2.6 }, { "Fixo", "ferro", 4.6, 0.4, 0.6, 0, 0.9, 2.6 }, { "Fixo", "ferro", 0.5, 1.6, 0.6, -2, 0.8, -2.6 }, { "Fixo", "ferro", 0.5, 1.6, 0.6, 2, 0.8, -2.6 }, { "Fixo", "ferro", 0.5, 1.6, 0.6, -2, 0.8, 2.6 }, { "Fixo", "ferro", 0.5, 1.6, 0.6, 2, 0.8, 2.6 }, { "Fixo", "latao", 0.5, 0.5, 0.5, 0, 5.1, -1.6, nil, nil, nil, "b" }, { "Fixo", "ferro", 4.52, 4.52, 0.3, 0, 3.1, 1.2, nil, nil, nil, "z" } } end
P.tubos_10 = function(e) return { { "Fixo", e and "ferrugem" or "metal_pintado", 0.62, 10, 0.62, 0, -0.75, -0.42, nil, nil, nil, "x" }, { "Fixo", "ferrugem", 0.4, 10, 0.4, 0, -0.66, 0.2, nil, nil, nil, "x" }, { "Fixo", "ferro", 0.3, 10, 0.3, 0, -0.6, 0.6, nil, nil, nil, "x" }, { "Fixo", "ferro", 0.24, 1.2, 1.5, -3, -0.62, 0 }, { "Fixo", "ferro", 0.24, 1.2, 1.5, 3, -0.62, 0 } } end
P.tubo_vertical = function() return { { "Fixo", "metal_pintado", 0.8, 12, 0.8, 0, 6, 0.1, nil, nil, nil, "c" }, { "Fixo", "ferro", 1.1, 0.4, 1.1, 0, 3, 0.1, nil, nil, nil, "c" }, { "Fixo", "ferro", 1.1, 0.4, 1.1, 0, 9, 0.1, nil, nil, nil, "c" }, { "Fixo", "ferrugem", 1.2, 1.2, 0.16, 0, 4.4, -0.56, nil, nil, nil, "z", C(150, 48, 40) }, { "Fixo", "ferro", 0.24, 0.24, 0.5, 0, 4.4, -0.4 } } end
P.quadro_eletrico = function() return { { "Fixo", "metal_pintado", 4, 6, 0.7, 0, 0, -0.35 }, { "Fixo", "metal_pintado", 3.6, 5.5, 0.12, 0, 0, -0.74, nil, nil, nil, nil, C(112, 124, 116) }, { "Fixo", "ferro", 0.2, 0.9, 0.16, 1.4, 0, -0.86 }, { "LuzPainel", "luz", 0.26, 0.26, 0.14, -1, 2.1, -0.84, nil, nil, nil, "z" }, { "LuzPainel", "luz", 0.26, 0.26, 0.14, -0.5, 2.1, -0.84, nil, nil, nil, "z" }, { "Fixo", "papel_velho", 1.2, 0.8, 0.04, 0.4, 1.9, -0.82, nil, nil, nil, nil, C(214, 178, 62) } } end
P.prateleira_metal = function(e)
	local t = {}
	for sx = -1, 1, 2 do for sz = -1, 1, 2 do table.insert(t, { "Fixo", "ferro", 0.18, 8, 0.18, sx * 3.9, 4, sz * 1.1 }) end end
	for i = 0, 3 do table.insert(t, { "Fixo", "metal_pintado", 7.9, 0.14, 2.3, 0, 0.5 + i * 2.3, 0 }) end
	for i, b in ipairs({ { -2.6, 0, 2, 1.6 }, { 0.2, 0, 1.6, 1.3 }, { 2.6, 0, 1.8, 1.7 }, { -2.4, 1, 2.4, 1.2 }, { 1.4, 1, 2.6, 1.5 }, { -1.8, 2, 1.7, 1.5 }, { 2.2, 2, 2.2, 1.1 } }) do
		if not (e and i % 3 == 0) then table.insert(t, { "Fixo", i % 3 == 1 and "lona" or "papelao", b[3], b[4], 1.7, b[1], 0.57 + b[2] * 2.3 + b[4] / 2, 0, 0, i * 5 - 14, 0 }) end
	end
	return t
end
P.caixas = function(e) return { { "Fixo", "papelao", 2.3, 2, 2.3, -0.75, 1, -0.6, 0, 6, 0 }, { "Fixo", "madeira_velha", 1.9, 1.7, 1.9, 0.95, 0.85, 0.9, 0, -8, 0 }, { "Fixo", "papelao", 1.9, 1.6, 1.8, -0.4, e and 2.8 or 2.8, 0.1, 0, 22, 0, nil, C(134, 100, 66) }, { "Fixo", "papelao", 1.3, 1.1, 1.3, 1, 2.25, 0.9, 0, 40, 0 }, { "Fixo", "papel_velho", 0.4, 0.02, 1.9, -0.75, 2.01, -0.6, 0, 6, 0 } } end
P.caldeira = function() return { { "Fixo", "ferrugem", 5.6, 7, 5.6, 0, 4.4, 0.4, nil, nil, nil, "c" }, { "Fixo", "ferro", 6.4, 0.9, 6.2, 0, 0.45, 0.3 }, { "Fixo", "ferro", 5.9, 0.4, 5.9, 0, 6.6, 0.4, nil, nil, nil, "c" }, { "Fixo", "ferro", 5.9, 0.4, 5.9, 0, 2.6, 0.4, nil, nil, nil, "c" }, { "Fixo", "ferrugem", 1.4, 2.4, 1.4, 0, 8.8, 0.4, nil, nil, nil, "c" }, { "Fixo", "ferro", 2.8, 2.4, 0.5, 0, 2.6, -2.5 }, { "LuzBoca", "luz", 1.8, 1.2, 0.12, 0, 2.5, -2.78 },
	{ "Fixo", "ferro", 0.12, 1.3, 0.12, -0.5, 2.5, -2.88 }, { "Fixo", "ferro", 0.12, 1.3, 0.12, 0, 2.5, -2.88 }, { "Fixo", "ferro", 0.12, 1.3, 0.12, 0.5, 2.5, -2.88 }, { "Fixo", "papel_velho", 0.9, 0.9, 0.1, 0, 5, -2.5, nil, nil, nil, "z" }, { "Fixo", "metal_pintado", 0.7, 6, 0.7, 2.9, 5.5, 2.4, nil, nil, nil, "c" } } end
P.carrinho_lavanderia = function() return { { "Fixo", "lona", 4.4, 2.6, 2.9, 0, 2, 0 }, { "Fixo", "cromado", 5, 0.16, 3.3, 0, 3.35, 0 }, { "Fixo", "tecido_cama", 3.6, 0.9, 2.3, 0.1, 3.6, 0, 6, 10, 4 }, { "Fixo", "tecido_cama", 1.4, 0.8, 1.4, -1.2, 3.9, 0.3, nil, nil, nil, "b" }, { "Fixo", "cromado", 0.14, 3.3, 0.14, -2.4, 1.7, -1.5 }, { "Fixo", "cromado", 0.14, 3.3, 0.14, 2.4, 1.7, -1.5 }, { "Fixo", "cromado", 0.14, 3.3, 0.14, -2.4, 1.7, 1.5 }, { "Fixo", "cromado", 0.14, 3.3, 0.14, 2.4, 1.7, 1.5 },
	{ "Fixo", "borracha", 0.5, 0.5, 0.3, -2.1, 0.25, -1.4, nil, nil, nil, "z" }, { "Fixo", "borracha", 0.5, 0.5, 0.3, 2.1, 0.25, -1.4, nil, nil, nil, "z" }, { "Fixo", "borracha", 0.5, 0.5, 0.3, -2.1, 0.25, 1.4, nil, nil, nil, "z" }, { "Fixo", "borracha", 0.5, 0.5, 0.3, 2.1, 0.25, 1.4, nil, nil, nil, "z" } } end
local function rodas(t, x, z1, z2, d) for _, s in ipairs({ -1, 1 }) do for _, z in ipairs({ z1, z2 }) do table.insert(t, { "Fixo", "borracha", d, 0.8, d, s * x, d / 2, z, nil, nil, nil, "x" }) table.insert(t, { "Fixo", "cromado", d * 0.5, 0.84, d * 0.5, s * x, d / 2, z, nil, nil, nil, "x" }) end end return t end
P.carro_a = function(e)
	local m, cor = "metal_pintado", e and C(110, 92, 74) or C(74, 86, 104)
	local t = { { "Fixo", m, 6.6, 1.7, 15.4, 0, 1.95, 0, nil, nil, nil, nil, cor }, { "Fixo", m, 5.6, 0.2, 6.4, 0, 4.9, 1, nil, nil, nil, nil, cor }, { "Fixo", "vidro_sujo", 5.6, 2.1, 0.12, 0, 3.8, -2.7, -32, 0, 0 }, { "Fixo", "vidro_sujo", 5.6, 2.1, 0.12, 0, 3.8, 4.7, 32, 0, 0 }, { "Fixo", "vidro_sujo", 0.1, 1.9, 6.6, -2.8, 3.85, 1 }, { "Fixo", "vidro_sujo", 0.1, 1.9, 6.6, 2.8, 3.85, 1 },
		{ "Fixo", "cromado", 6.8, 0.5, 0.4, 0, 1.3, -7.75 }, { "Fixo", "cromado", 6.8, 0.5, 0.4, 0, 1.3, 7.75 }, { "Fixo", "fumaca", 3.4, 0.7, 0.16, 0, 2.2, -7.7 }, { "LuzFarol", "luz", 1, 0.7, 0.2, -2.5, 2.2, -7.72 }, { "LuzFarol", "luz", 1, 0.7, 0.2, 2.5, 2.2, -7.72 }, { "Fixo", "fumaca", 5, 1.6, 5.6, 0, 3, 1 }, { "Fixo", m, 0.24, 2, 0.24, -2.75, 3.9, 1.2, nil, nil, nil, nil, cor }, { "Fixo", m, 0.24, 2, 0.24, 2.75, 3.9, 1.2, nil, nil, nil, nil, cor } }
	return rodas(t, 2.95, -4.7, 4.7, 2)
end
P.carro_b = function()
	local cor = C(148, 134, 108)
	local t = { { "Fixo", "metal_pintado", 7, 5.6, 12.6, 0, 4.5, 2, nil, nil, nil, nil, cor }, { "Fixo", "metal_pintado", 7, 2.2, 4, 0, 2.6, -6.2, nil, nil, nil, nil, cor }, { "Fixo", "vidro_sujo", 6.4, 3, 0.14, 0, 5.3, -5.1, -28, 0, 0 }, { "Fixo", "tecido_cortina", 7.06, 0.7, 12.7, 0, 3.4, 2, nil, nil, nil, nil, C(110, 34, 44) }, { "Fixo", "cromado", 7.2, 0.6, 0.4, 0, 1.4, -8.2 }, { "Fixo", "cromado", 7.2, 0.6, 0.3, 0, 1.4, 8.3 },
		{ "LuzFarol", "luz", 1, 1, 0.2, -2.6, 2.7, -8.24, nil, nil, nil, "z" }, { "LuzFarol", "luz", 1, 1, 0.2, 2.6, 2.7, -8.24, nil, nil, nil, "z" }, { "Fixo", "latao", 2, 0.06, 2, -3.55, 5.2, 2.6, nil, nil, nil, "x" }, { "Fixo", "latao", 2, 0.06, 2, 3.55, 5.2, 2.6, nil, nil, nil, "x" }, { "Fixo", "fumaca", 7.04, 1.6, 2, 0, 5.4, -3 } }
	return rodas(t, 3.15, -5.2, 5.6, 2.2)
end
P.guarita = function()
	local t = { { "Fixo", "bloco_pintado", 8, 0.5, 8, 0, 8.75, 0 }, { "Fixo", "bloco_pintado", 8, 8.5, 0.4, 0, 4.25, 3.8 }, { "Fixo", "cimento", 7.4, 0.1, 7.4, 0, 0.05, 0 } }
	for s = -1, 1, 2 do
		table.insert(t, { "Fixo", "bloco_pintado", 0.4, 3.4, 7.6, s * 3.8, 1.7, 0 })
		table.insert(t, { "Fixo", "vidro_sujo", 0.12, 3.4, 7.2, s * 3.8, 5.1, 0 })
		table.insert(t, { "Fixo", "ferro", 0.4, 1.7, 7.6, s * 3.8, 7.65, 0 })
		table.insert(t, { "Fixo", "bloco_pintado", 2.2, 8.5, 0.4, s * 2.9, 4.25, -3.8 })
	end
	table.insert(t, { "Fixo", "mogno", 6.6, 0.2, 1.8, 0, 3, 2.7 })
	return t
end
P.alavanca_portao = function() return { { "Fixo", "metal_pintado", 1.8, 3, 1.2, 0, 1.5, 0, nil, nil, nil, nil, C(168, 124, 56) }, { "Fixo", "ferro", 2, 0.4, 1.4, 0, 0.2, 0 }, { "Haste", "ferro", 0.3, 2.2, 0.3, 0, 3.4, 0.1, 6, 0, 0 }, { "Haste", "ferrugem", 0.4, 0.8, 0.4, 0, 4.1, 0.2, 6, 0, 0, nil, C(150, 40, 34) }, { "LuzEstado", "luz", 0.36, 0.36, 0.14, 0.5, 2.4, -0.62, nil, nil, nil, "z" } } end
P.portao_garagem = function()
	local t = { { "Fixo", "ferro", 0.5, 11, 1, -9.75, 5.5, 0 }, { "Fixo", "ferro", 0.5, 11, 1, 9.75, 5.5, 0 }, { "Fixo", "ferro", 20, 0.9, 1, 0, 10.55, 0 } }
	for i = 0, 9 do table.insert(t, { "Folha", i % 3 == 1 and "ferrugem" or "metal_pintado", 18.9, 0.96, 0.3, 0, 0.55 + i, (i % 2) * 0.06 - 0.03 }) end
	table.insert(t, { "Folha", "borracha", 18.9, 0.24, 0.44, 0, 0.12, 0 })
	return t
end
P.cancela = function() return { { "Fixo", "metal_pintado", 1.3, 3.2, 1.3, 0, 1.6, 5.3, nil, nil, nil, nil, C(168, 124, 56) }, { "Fixo", "madeira_pintada", 0.24, 0.5, 5.4, 0, 2.6, 2.2, -16, 0, 0 }, { "Fixo", "madeira_pintada", 0.24, 0.5, 4.6, 0, 0.3, -3.2, 0, 8, 0, nil, C(170, 60, 52) } } end
P.barril = function() return { { "Fixo", "ferrugem", 2.2, 3.3, 2.2, 0, 1.66, 0, nil, nil, nil, "c" }, { "Fixo", "ferro", 2.36, 0.16, 2.36, 0, 1.1, 0, nil, nil, nil, "c" }, { "Fixo", "ferro", 2.36, 0.16, 2.36, 0, 2.3, 0, nil, nil, nil, "c" }, { "Fixo", "ferro", 2.36, 0.12, 2.36, 0, 3.32, 0, nil, nil, nil, "c" } } end
P.cone = function() return { { "Fixo", "borracha", 1.4, 0.12, 1.4, 0, 0.06, 0 }, { "Fixo", "borracha", 0.9, 0.7, 0.9, 0, 0.45, 0, nil, nil, nil, "c", C(176, 82, 40) }, { "Fixo", "borracha", 0.6, 0.6, 0.6, 0, 1.1, 0, nil, nil, nil, "c", C(206, 198, 182) }, { "Fixo", "borracha", 0.34, 0.6, 0.34, 0, 1.68, 0, nil, nil, nil, "c", C(176, 82, 40) } } end

------------------------------------------------------------------------------------------------------- itens e detalhes
P.lanterna = function() return { { "Fixo", "ferro", 0.34, 0.34, 1.3, 0, 0.27, 0.32, nil, nil, nil, "z" }, { "Fixo", "ferro", 0.52, 0.52, 0.5, 0, 0.27, -0.6, nil, nil, nil, "z" }, { "LuzLente", "luz", 0.44, 0.44, 0.08, 0, 0.27, -0.88, nil, nil, nil, "z" } } end
P.bateria = function() return { { "Fixo", "metal_pintado", 0.56, 0.72, 0.56, 0, 0.36, 0, nil, nil, nil, nil, C(168, 124, 56) }, { "Fixo", "cromado", 0.16, 0.14, 0.16, -0.14, 0.79, 0, nil, nil, nil, "c" }, { "Fixo", "cromado", 0.16, 0.14, 0.16, 0.14, 0.79, 0, nil, nil, nil, "c" } } end
P.chave = function() return { { "Fixo", "latao", 0.5, 0.1, 0.5, 0, 0.08, 0.5, nil, nil, nil, "c" }, { "Fixo", "latao", 0.12, 0.1, 1.1, 0, 0.08, -0.2 }, { "Fixo", "latao", 0.3, 0.1, 0.12, 0.1, 0.08, -0.6 }, { "Fixo", "latao", 0.24, 0.1, 0.12, 0.1, 0.08, -0.4 } } end
P.fusivel = function() return { { "Fixo", "porcelana", 0.42, 0.9, 0.42, 0, 0.75, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 0.48, 0.28, 0.48, 0, 0.16, 0, nil, nil, nil, "c" }, { "Fixo", "latao", 0.48, 0.28, 0.48, 0, 1.34, 0, nil, nil, nil, "c" } } end
P.fita_video = function() return { { "Fixo", "fumaca", 1.6, 0.34, 1, 0, 0.17, 0 }, { "Fixo", "papel_velho", 1, 0.02, 0.5, 0, 0.34, 0 } } end
P.documento = function() return { { "Fixo", "papel_velho", 1.3, 0.04, 1.7, 0, 0.03, 0 } } end
P.extintor = function() return { { "Fixo", "metal_pintado", 0.8, 1.9, 0.8, 0, -0.35, -0.5, nil, nil, nil, "c", C(150, 40, 34) }, { "Fixo", "ferro", 0.3, 0.4, 0.3, 0, 0.8, -0.5, nil, nil, nil, "c" }, { "Fixo", "ferro", 0.2, 0.16, 0.7, 0, 1.05, -0.5 }, { "Fixo", "borracha", 0.14, 1.2, 0.14, 0.4, 0.1, -0.6, 0, 0, 10, "c" }, { "Fixo", "ferro", 0.7, 0.2, 0.5, 0, -0.3, -0.25 } } end
P.carrinho_malas = function() return { { "Fixo", "carpete_vinho", 3.3, 0.3, 5.3, 0, 0.95, 0 }, { "Fixo", "latao", 3.5, 0.18, 5.5, 0, 0.78, 0 }, { "Fixo", "latao", 0.18, 5.2, 0.18, -1.6, 3.6, -2.5, nil, nil, nil, "c" }, { "Fixo", "latao", 0.18, 5.2, 0.18, 1.6, 3.6, -2.5, nil, nil, nil, "c" }, { "Fixo", "latao", 0.18, 5.2, 0.18, -1.6, 3.6, 2.5, nil, nil, nil, "c" }, { "Fixo", "latao", 0.18, 5.2, 0.18, 1.6, 3.6, 2.5, nil, nil, nil, "c" },
	{ "Fixo", "latao", 0.18, 0.18, 5.2, -1.6, 6.3, 0 }, { "Fixo", "latao", 0.18, 0.18, 5.2, 1.6, 6.3, 0 }, { "Fixo", "latao", 3.4, 0.18, 0.18, 0, 6.3, 2.5 }, { "Fixo", "latao", 3.4, 0.18, 0.18, 0, 6.3, -2.5 }, { "Fixo", "couro", 2.5, 1.6, 2.2, 0, 1.9, 1.1 }, { "Fixo", "couro", 2.2, 1.2, 1.7, 0.1, 3.3, 1.1, 0, 8, 0, nil, C(120, 84, 52) }, { "Fixo", "lona", 2.2, 1.4, 1.8, 0, 1.8, -1.3 },
	{ "Fixo", "borracha", 0.6, 0.3, 0.6, -1.4, 0.34, -2.2, nil, nil, nil, "x" }, { "Fixo", "borracha", 0.6, 0.3, 0.6, 1.4, 0.34, -2.2, nil, nil, nil, "x" }, { "Fixo", "borracha", 0.6, 0.3, 0.6, -1.4, 0.34, 2.2, nil, nil, nil, "x" }, { "Fixo", "borracha", 0.6, 0.3, 0.6, 1.4, 0.34, 2.2, nil, nil, nil, "x" } } end
P.caixa_musica = function() return { { "Fixo", "mogno", 1.2, 0.5, 0.9, -0.1, 0.25, 0 }, { "Tampa", "mogno", 1.2, 0.1, 0.9, -0.1, 0.56, 0, nil, nil, nil, nil, C(96, 56, 38) }, { "Fixo", "latao", 0.24, 0.08, 0.08, 0.58, 0.25, 0 }, { "Fixo", "latao", 0.06, 0.3, 0.06, 0.66, 0.36, 0 } } end
P.vela = function() return { { "Fixo", "latao", 0.58, 0.08, 0.58, 0, 0.04, 0, nil, nil, nil, "c" }, { "Fixo", "porcelana", 0.28, 0.7, 0.28, 0, 0.42, 0, nil, nil, nil, "c", C(224, 210, 176) }, { "LuzChama", "luz", 0.13, 0.32, 0.13, 0, 0.95, 0, nil, nil, nil, "b" } } end
P.entulho = function(e)
	return rep({}, 9, function(i, a)
		local g = i * 2.4
		local r = 0.4 + (i % 4) * 0.45
		local s = 0.7 + (i * 7 % 5) * 0.2
		a("Fixo", i % 3 == 0 and "madeira_velha" or "reboco", i % 3 == 0 and 2.2 or s, i % 3 == 0 and 0.2 or s * 0.5, i % 3 == 0 and 0.4 or s * 0.9, math.cos(g) * r, 0.46 + (i % 2) * 0.12, math.sin(g) * r * 0.7, (i * 13 % 12) - 6, i * 47, (i * 17 % 16) - 8)
	end)
end
P.jornais = function() return rep({}, 4, function(i, a) a("Fixo", "papel_velho", 1.3, 0.02, 1, math.cos(i * 1.9) * 0.72, 0.02 + i * 0.012, math.sin(i * 1.9) * 0.72, 0, i * 41, 0, nil, C(206 - i * 8, 192 - i * 8, 158 - i * 8)) end) end
P.poca = function() return { { "Fixo", "agua", 5.6, 0.04, 4.4, 0, 0.02, 0, nil, nil, nil, "c" }, { "Fixo", "agua", 3, 0.03, 4.2, 1.1, 0.016, 0.7, nil, nil, nil, "c" } } end
P.rodape_solto_10 = function() return { { "Fixo", "mogno", 10, 0.7, 0.24, 0, 0.35, -0.12 } } end
P.tapete_corredor_10 = function() return { { "Fixo", "passadeira", 5, 0.08, 10, 0, 0.04, 0 } } end
P.tapete_saguao = function() return { { "Fixo", "tapete_saguao", 17.4, 0.08, 13.4, 0, 0.04, 0 }, { "Fixo", "latao", 17.8, 0.05, 13.8, 0, 0.025, 0, nil, nil, nil, nil, C(120, 92, 48) }, { "Fixo", "tapete_saguao", 6, 0.02, 6, 0, 0.09, 0, nil, nil, nil, "c", C(172, 136, 82) }, { "Fixo", "tapete_saguao", 5.2, 0.02, 5.2, 0, 0.098, 0, nil, nil, nil, "c" } } end
for _, k in ipairs({ "saguao", "concreto" }) do
	for _, w in ipairs({ 10, 5 }) do
		P["friso_" .. k .. "_" .. w] = function() return V.friso(k, w) end
	end
end

--- canto vivo: pilarete que cobre o entalhe entre duas metades de parede (x 0..1.1, z -1.1..0), nas alturas do acabamento
function V.quina(acab)
	local a, t = Acab.PAREDES[acab], {}
	local function por(m, w, y0, y1, cor) table.insert(t, { "Fixo", m, w, y1 - y0, w, w / 2, (y0 + y1) / 2, -w / 2, nil, nil, nil, nil, cor }) end
	if a.ate < 12 then por(a.alto, 0.5, a.ate, 12) end
	por(a.baixo, 0.52, 0, a.ate, a.faixa)
	por(a.guarnicao, 0.66, 0, 0.7)
	if a.ate > 2 and a.ate < 12 then por(a.guarnicao, 0.74, a.ate - 0.14, a.ate + 0.14, a.faixa) end
	return t
end
for _, k in ipairs({ "saguao", "corredor", "quarto", "banheiro", "escritorio", "tecnico", "concreto" }) do P["quina_" .. k] = function() return V.quina(k) end end

--- faixa de 2 studs entre as duas fileiras de parede, de qualquer largura
function V.friso(acab, L)
	if acab ~= "saguao" then return { { "Fixo", "bloco_pintado", L, 2, 0.5, 0, 1, -0.25 } } end
	return { { "Fixo", "mogno", L, 2, 0.6, 0, 1, -0.3 }, { "Fixo", "latao", L, 0.14, 0.72, 0, 1.75, -0.36 }, { "Fixo", "latao", L, 0.14, 0.72, 0, 0.25, -0.36 }, { "Fixo", "mogno", L, 0.4, 0.85, 0, 1, -0.42, nil, nil, nil, nil, C(96, 56, 38) } }
end

------------------------------------------------------------------------------------------------------- resolução
local GIRO = { c = CFrame.Angles(0, 0, math.pi / 2), z = CFrame.Angles(0, math.pi / 2, 0) }

--- linhas -> { nome, material, tam, cf, forma, cor }; cilindro do Roblox tem o eixo em X
function V.resolver(linhas)
	local r = {}
	for _, l in ipairs(linhas) do
		local cf = CFrame.new(l[6], l[7], l[8])
		if l[9] or l[10] or l[11] then cf = cf * CFrame.Angles(math.rad(l[9] or 0), math.rad(l[10] or 0), math.rad(l[11] or 0)) end
		local sx, sy, sz, f = l[3], l[4], l[5], l[12]
		local tam = Vector3.new(sx, sy, sz)
		if f == "c" then
			tam, cf = Vector3.new(sy, sx, sz), cf * GIRO.c
		elseif f == "x" then
			tam = Vector3.new(sy, sx, sz) -- { diâmetro, comprimento, diâmetro } deitado em X
		elseif f == "z" then
			tam, cf = Vector3.new(sz, sy, sx), cf * GIRO.z
		end
		table.insert(r, { nome = l[1], material = l[2], tam = tam, cf = cf, forma = f == "b" and "Ball" or ((f == "c" or f == "x" or f == "z") and "Cylinder" or "Block"), cor = l[13] })
	end
	return r
end

------------------------------------------------------------------------------------------------------- etapa 2b
-- dutos: { piso, teto, lado -X, lado +X, fundo +Z }; o que não existe é abertura
local function duto(px, mx, fundo, z0, z1)
	local m, z, f = "metal_pintado", ((z0 or -2.5) + (z1 or 2.5)) / 2, (z1 or 2.5) - (z0 or -2.5)
	local t = { { "Fixo", m, 5, 0.25, f, 0, 0.125, z }, { "Fixo", m, 5, 0.25, f, 0, 4.875, z } }
	if mx then table.insert(t, { "Fixo", m, 0.25, 4.5, f, -2.375, 2.5, z }) end
	if px then table.insert(t, { "Fixo", m, 0.25, 4.5, f, 2.375, 2.5, z }) end
	if fundo then table.insert(t, { "Fixo", m, 4.5, 4.5, 0.25, 0, 2.5, 2.375 }) end
	return t
end
P.duto_reto = function() return duto(true, true) end
P.duto_fresta = function() return junta(duto(true, true), { { "LuzFresta", "luz", 0.1, 1, 0.3, 2.2, 2.6, 0 } }) end
P.duto_curva = function() return duto(false, true, true) end
P.duto_t = function() return duto(false, true) end
P.duto_rampa = function()
	local m = "metal_pintado"
	return { { "Fixo", m, 5, 0.25, 5.7, 0, 1.53, 0, -29.25 }, { "Fixo", m, 5, 0.25, 5.7, 0, 6.27, 0, -29.25 }, { "Fixo", m, 0.25, 7.6, 5, -2.375, 3.85, 0 }, { "Fixo", m, 0.25, 7.6, 5, 2.375, 3.85, 0 } }
end
P.duto_grade = function() return junta(duto(true, true, false, 0, 2.5), rep({}, 5, function(i, por) por("Grade", "ferro", 4.4, 0.12, 0.1, 0, i * 0.8, -0.58) end)) end
P.porta_cozinha = P.porta_servico
P.parede_quarto_passagem = function() return junta(V.parede("quarto", "passagem", 10), { { "Painel", "madeira_velha", 4.4, 7.5, 0.4, 0, 3.75, -0.25 } }) end
P.guarda_roupa_fundo = function()
	local m = "madeira_velha"
	return { { "Corpo", m, 0.2, 9, 3, -2.4, 4.5, 0 }, { "Corpo", m, 0.2, 9, 3, 2.4, 4.5, 0 }, { "Corpo", m, 4.6, 0.3, 3, 0, 8.8, 0 }, { "PortaE", m, 2.25, 8, 0.2, -1.15, 4.4, -1.4 }, { "PortaD", m, 2.25, 8, 0.2, 1.15, 4.4, -1.4 },
		{ "Fundo", m, 4.4, 7.3, 0.15, 0, 3.9, 1.4 } }
end
--- peça sem desenho próprio: um volume no tamanho da caixa do kit, com cada parte móvel e luz no lugar (só se vê se a malha não vier)
local function generica(chave)
	local i = Kit[chave]
	local L, A, F = i.caixa[1], i.caixa[2], i.caixa[3]
	local y, z = ({ teto = -A / 2, parede = 0 })[i.pivo] or A / 2, i.pivo == "parede" and -F / 2 or 0
	local t = { { "Fixo", "madeira_velha", L * 0.94, A * 0.9, F * 0.9, 0, y, z } }
	for _, g in ipairs(i.partes) do
		local luz = g:sub(1, 3) == "Luz"
		table.insert(t, { g, luz and "luz" or "madeira_velha", luz and 0.6 or L * 0.4, luz and 0.6 or A * 0.4, 0.1, 0, y, z - F * 0.47 })
	end
	return t
end

--- blocos de uma chave do kit (estrago = nil | "b" | "c")
function V.pecas(chave, estrago)
	local fn = P[chave]
	if fn then return V.resolver(fn(estrago)) end
	local acab, tipo = chave:match("^parede_(%a+)_(%w+)$")
	if acab then return V.resolver(V.parede(acab, tipo, Kit[chave].caixa[1])) end
	return SOZINHAS[Kit[chave] and Kit[chave].pivo] and V.resolver(generica(chave)) or nil
end

--- chaves do kit que ainda dependem de malha para existir (pisos e tetos são lajes lisas do Hotel)
function V.tem(chave) return P[chave] ~= nil or chave:match("^parede_") ~= nil or (Kit[chave] ~= nil and SOZINHAS[Kit[chave].pivo] == true) end

return V
