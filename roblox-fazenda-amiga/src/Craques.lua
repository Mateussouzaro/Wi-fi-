-- Craques (ModuleScript in ReplicatedStorage): the catalogue of the ORIGINAL football brainrots of
-- "Chute e Rouba: Craques Brainrot" (absurd creatures and foods who play football; invented names, no
-- real player), their rarities and mutations, money formatting, the kick (power bar, zones, luck) and
-- the 3D model builder (used by the server for the tunnel and the bases, and by the client for the
-- 3D pictures of the album).

local M = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

M.RARIDADES = {
	{ id = "Comum", cor = rgb(200, 205, 215), peso = 50 },
	{ id = "Raro", cor = rgb(70, 160, 255), peso = 25 },
	{ id = "Épico", cor = rgb(170, 80, 255), peso = 13 },
	{ id = "Lendário", cor = rgb(255, 190, 40), peso = 7 },
	{ id = "Mítico", cor = rgb(255, 60, 120), peso = 3.5 },
	{ id = "Divino", cor = rgb(255, 240, 160), peso = 1.2 },
	{ id = "Secreto", cor = rgb(20, 20, 24), texto = rgb(235, 235, 255), peso = 0.3 },
}
M.RARIDADE = {}
for i, r in ipairs(M.RARIDADES) do r.ordem = i r.texto = r.texto or r.cor M.RARIDADE[r.id] = r end

-- mutations paint the shirt (ids kept from the first version of the code)
M.MUTACOES = {
	{ id = "", nome = "", mult = 1, chance = 85 },
	{ id = "Dourada", nome = "Ouro", mult = 1.5, chance = 9, cor = rgb(255, 200, 40) },
	{ id = "Diamante", nome = "Diamante", mult = 2.5, chance = 4.5, cor = rgb(120, 230, 255) },
	{ id = "ArcoIris", nome = "Arco-íris", mult = 5, chance = 1.5 },
}
M.MUTACAO = {}
for _, m in ipairs(M.MUTACOES) do M.MUTACAO[m.id] = m end

-- forma: the body; cores = { body, second colour, shirt }; num = shirt number
M.LISTA = {
	{ id = "banana", nome = "Bananinho Chuteirini", rar = "Comum", preco = 25, renda = 1, forma = "banana", cores = { rgb(250, 215, 60), rgb(120, 80, 30), rgb(40, 120, 230) }, num = 7 },
	{ id = "tomate", nome = "Tomatão Zagueirão", rar = "Comum", preco = 60, renda = 2, forma = "tomate", cores = { rgb(225, 45, 40), rgb(60, 150, 50), rgb(250, 250, 250) }, num = 4 },
	{ id = "torrada", nome = "Torradinha Cobra-Falta", rar = "Comum", preco = 120, renda = 3, forma = "torrada", cores = { rgb(225, 170, 95), rgb(160, 95, 40), rgb(230, 40, 50) }, num = 11 },
	{ id = "picole", nome = "Picolé Laterallini", rar = "Comum", preco = 200, renda = 4, forma = "picole", cores = { rgb(255, 130, 170), rgb(230, 200, 150), rgb(30, 160, 90) }, num = 2 },
	{ id = "paodequeijo", nome = "Pão de Queijo Goleirone", rar = "Comum", preco = 300, renda = 5, forma = "pao", cores = { rgb(240, 190, 90), rgb(200, 140, 50), rgb(250, 140, 30) }, num = 1, luvas = true },
	{ id = "capivara", nome = "Capivara Driblatora", rar = "Raro", preco = 500, renda = 8, forma = "capivara", cores = { rgb(140, 95, 60), rgb(90, 60, 40), rgb(250, 210, 40) }, num = 10 },
	{ id = "cafezinho", nome = "Cafezinho Artilheirinho", rar = "Raro", preco = 900, renda = 12, forma = "cafe", cores = { rgb(250, 250, 250), rgb(110, 60, 30), rgb(20, 20, 30) }, num = 9 },
	{ id = "pinguim", nome = "Pinguim Carrinhão", rar = "Raro", preco = 1400, renda = 16, forma = "pinguim", cores = { rgb(30, 32, 40), rgb(250, 250, 250), rgb(220, 40, 60) }, num = 3 },
	{ id = "sapo", nome = "Sapo Bicicletinha", rar = "Raro", preco = 2000, renda = 20, forma = "sapo", cores = { rgb(80, 200, 70), rgb(240, 230, 120), rgb(250, 120, 30) }, num = 8 },
	{ id = "abacaxi", nome = "Abacaxi Camisa Dezzini", rar = "Épico", preco = 4000, renda = 40, forma = "abacaxi", cores = { rgb(250, 180, 40), rgb(60, 160, 60), rgb(40, 90, 220) }, num = 10 },
	{ id = "melancia", nome = "Melancia Chapéu-de-Letra", rar = "Épico", preco = 7000, renda = 60, forma = "melancia", cores = { rgb(60, 160, 60), rgb(240, 60, 80), rgb(250, 250, 250) }, num = 17 },
	{ id = "tubarao", nome = "Tubarão Pé-de-Ouro", rar = "Épico", preco = 11000, renda = 80, forma = "tubarao", cores = { rgb(120, 140, 160), rgb(240, 240, 245), rgb(250, 200, 40) }, num = 99 },
	{ id = "galinha", nome = "Galinha Pedalada", rar = "Épico", preco = 15000, renda = 100, forma = "galinha", cores = { rgb(250, 250, 245), rgb(230, 40, 40), rgb(40, 150, 80) }, num = 6 },
	{ id = "gelatina", nome = "Juiz Gelatinoso Apitão", rar = "Lendário", preco = 40000, renda = 250, forma = "gelatina", cores = { rgb(90, 230, 120), rgb(30, 30, 30), rgb(20, 20, 24) }, num = 0, aura = true },
	{ id = "pizza", nome = "Pizza Fominha", rar = "Lendário", preco = 75000, renda = 400, forma = "pizza", cores = { rgb(250, 200, 80), rgb(210, 50, 40), rgb(230, 230, 240) }, num = 19, aura = true },
	{ id = "polvo", nome = "Polvo Oito Chuteiras", rar = "Lendário", preco = 150000, renda = 600, forma = "polvo", cores = { rgb(200, 90, 200), rgb(250, 200, 240), rgb(40, 200, 220) }, num = 8, aura = true },
	{ id = "brigadeiro", nome = "Brigadeiro Bola de Ouro", rar = "Mítico", preco = 500000, renda = 1500, forma = "brigadeiro", cores = { rgb(90, 50, 30), rgb(255, 210, 60), rgb(255, 215, 80) }, num = 10, aura = true, coroa = true },
	{ id = "coxinha", nome = "Coxinha Craque Supremo", rar = "Mítico", preco = 1200000, renda = 2800, forma = "coxinha", cores = { rgb(230, 150, 60), rgb(255, 230, 180), rgb(40, 180, 90) }, num = 10, aura = true },
	{ id = "dragao", nome = "Dragão Gol Gol Gol", rar = "Mítico", preco = 2000000, renda = 4000, forma = "dragao", cores = { rgb(60, 170, 90), rgb(250, 220, 80), rgb(220, 40, 40) }, num = 1, aura = true, asas = true },
	{ id = "pastel", nome = "Rei Pastel Imperador", rar = "Divino", preco = 8000000, renda = 10000, forma = "pastel", cores = { rgb(240, 200, 120), rgb(200, 150, 70), rgb(120, 40, 180) }, num = 10, aura = true, coroa = true, capa = true },
	{ id = "lhama", nome = "Lhama Lenda do Penta", rar = "Divino", preco = 30000000, renda = 25000, forma = "lhama", cores = { rgb(245, 235, 220), rgb(160, 110, 70), rgb(255, 215, 60) }, num = 5, aura = true, aureola = true },
	{ id = "saci", nome = "Saci Gol de Placa", rar = "Secreto", preco = 250000000, renda = 100000, forma = "saci", cores = { rgb(110, 70, 45), rgb(220, 30, 40), rgb(250, 210, 40) }, num = 1, aura = true, redemoinho = true },
	{ id = "cosmica", nome = "Bola Cósmica Brainrot", rar = "Secreto", preco = 1000000000, renda = 300000, forma = "cosmica", cores = { rgb(40, 20, 90), rgb(120, 220, 255), rgb(250, 250, 255) }, num = 0, aura = true, aureola = true, asas = true },
}
M.POR_ID = {}
for i, d in ipairs(M.LISTA) do d.ordem = i M.POR_ID[d.id] = d end

-- ---------------------------------------------------------------- money
local SUFIXOS = { "", "K", "M", "B", "T", "Qa" }
-- string.upper only knows A-Z: "Várzea" would become "VáRZEA", so the accents are done by hand
local MAIUSCULA = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
function M.maiusculas(s)
	s = string.upper(tostring(s))
	for a, b in pairs(MAIUSCULA) do s = string.gsub(s, a, b) end
	return s
end
function M.formatar(n)
	n = tonumber(n) or 0
	local neg = n < 0
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFIXOS do
		n = n / 1000
		i = i + 1
	end
	local s
	if i == 1 then
		s = tostring(math.floor(n))
	elseif n < 10 then
		s = string.format("%.2f", math.floor(n * 100) / 100) .. SUFIXOS[i]
	elseif n < 100 then
		s = string.format("%.1f", math.floor(n * 10) / 10) .. SUFIXOS[i]
	else
		s = tostring(math.floor(n)) .. SUFIXOS[i]
	end
	return (neg and "-$" or "$") .. s
end

-- income per second of one craque (type + mutation) with the player's rebirth multiplier
function M.renda(id, mut, renasc)
	local d = M.POR_ID[id]
	if not d then return 0 end
	local m = M.MUTACAO[mut or ""] or M.MUTACAO[""]
	return d.renda * m.mult * (1 + 0.5 * (renasc or 0))
end
function M.precoVenda(id, mut)
	local d = M.POR_ID[id]
	if not d then return 0 end
	local m = M.MUTACAO[mut or ""] or M.MUTACAO[""]
	return math.floor(d.preco * m.mult * 0.5)
end
function M.custoRenascer(r) return 1000000 * (r + 1) ^ 2 end

-- speed shop: walk speed 16 + 2 per level (carrying: 13 + 1 per level)
M.VEL_MAX = 7
function M.custoVelocidade(lvl) return math.floor(300 * 4 ^ lvl) end
function M.velocidade(lvl) return 16 + 2 * (lvl or 0) end
function M.velocidadeCarregando(lvl) return 13 + (lvl or 0) end

-- a point on a path (list of Vector3) at a given distance from its start, and the direction there
function M.pontoNoCaminho(pts, dist)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		if dist <= len or i == #pts - 1 then
			local t = len > 0 and math.clamp(dist / len, 0, 1) or 1
			return a + (b - a) * t, (len > 0 and (b - a) / len or Vector3.new(0, 0, 1))
		end
		dist = dist - len
	end
	return pts[#pts], Vector3.new(0, 0, 1)
end
function M.comprimento(pts)
	local n = 0
	for i = 1, #pts - 1 do n = n + (pts[i + 1] - pts[i]).Magnitude end
	return n
end

-- random draw for the tunnel (rng returns a number in [0,1)); "show" = light show event
function M.sortear(rng, show)
	local total = 0
	for _, r in ipairs(M.RARIDADES) do total = total + r.peso * ((show and r.ordem >= 4) and 2 or 1) end
	local x = rng() * total
	local rar = M.RARIDADES[1].id
	for _, r in ipairs(M.RARIDADES) do
		x = x - r.peso * ((show and r.ordem >= 4) and 2 or 1)
		if x <= 0 then rar = r.id break end
	end
	local pool = {}
	for _, d in ipairs(M.LISTA) do if d.rar == rar then table.insert(pool, d) end end
	local d = pool[math.floor(rng() * #pool) + 1] or pool[1]
	local mtotal = 0
	for _, m in ipairs(M.MUTACOES) do mtotal = mtotal + m.chance * ((show and m.id ~= "") and 3 or 1) end
	local y = rng() * mtotal
	local mut = ""
	for _, m in ipairs(M.MUTACOES) do
		y = y - m.chance * ((show and m.id ~= "") and 3 or 1)
		if y <= 0 then mut = m.id break end
	end
	return d.id, mut
end


-- ---------------------------------------------------------------- the kick (the "Campo do Chute")
-- the lane starts at the penalty spot; every zone further away brings more luck
M.ZONAS = {
	{ id = "varzea", nome = "Várzea", de = 0, sorte = 1, cor = rgb(110, 170, 70) },
	{ id = "praia", nome = "Praia", de = 150, sorte = 1.5, cor = rgb(240, 215, 140) },
	{ id = "floresta", nome = "Floresta", de = 320, sorte = 2.5, cor = rgb(50, 120, 60) },
	{ id = "neve", nome = "Neve", de = 520, sorte = 4, cor = rgb(235, 245, 255) },
	{ id = "deserto", nome = "Deserto", de = 750, sorte = 6, cor = rgb(230, 160, 80) },
	{ id = "vulcao", nome = "Vulcão", de = 1000, sorte = 10, cor = rgb(90, 50, 45) },
}
M.CHUTE_MAX = 1250
M.PENALTI = Vector3.new(0, 1.2, 236) -- the penalty spot: the ball is kicked from here towards +Z
M.CHUTE_CD = 6 -- seconds between kicks
function M.zonaEm(dist)
	local z = M.ZONAS[1]
	for _, x in ipairs(M.ZONAS) do if dist >= x.de then z = x end end
	return z
end
-- kick strength (shop): the base distance grows with each level and with the rebirths
M.FORCA_MAX = 40
function M.custoForca(l) return math.floor(100 * 1.32 ^ l) end
function M.distanciaBase(forca, reb) return (70 + 26 * (forca or 0)) * (1 + 0.1 * (reb or 0)) end
-- luck (shop)
M.SORTE_MAX = 20
function M.custoSorte(l) return math.floor(500 * 1.6 ^ l) end
function M.sorteJogador(l) return 1 + 0.15 * (l or 0) end
-- the power bar: goes up and down (0..1..0) every BARRA_PERIODO seconds; where it stops gives the grade
M.BARRA_PERIODO = 1.4
function M.barra(t)
	local x = (t / M.BARRA_PERIODO) % 1
	return x < 0.5 and x * 2 or 2 - x * 2
end
function M.qualidade(v)
	if v >= 0.92 then return "PERFEITO!", 1.25 end
	if v >= 0.75 then return "ÓTIMO!", 1.1 end
	if v >= 0.45 then return "BOM", 1 end
	return "FRACO", 0.65
end
function M.distancia(forca, reb, v)
	local _, k = M.qualidade(v)
	return math.min(M.CHUTE_MAX, M.distanciaBase(forca, reb) * k)
end
-- the craque found where the ball lands: rarer ones weigh more with luck (zone x player)
function M.sortearChute(rng, sorte)
	local total, pesos = 0, {}
	for i, r in ipairs(M.RARIDADES) do
		pesos[i] = r.peso * sorte ^ ((r.ordem - 1) / 3)
		total = total + pesos[i]
	end
	local x = rng() * total
	local rar = M.RARIDADES[1].id
	for i, r in ipairs(M.RARIDADES) do
		x = x - pesos[i]
		if x <= 0 then rar = r.id break end
	end
	local pool = {}
	for _, d in ipairs(M.LISTA) do if d.rar == rar then table.insert(pool, d) end end
	local d = pool[math.floor(rng() * #pool) + 1] or pool[1]
	local mtotal = 0
	for _, m in ipairs(M.MUTACOES) do mtotal = mtotal + m.chance * ((m.id ~= "") and sorte ^ 0.3 or 1) end
	local y = rng() * mtotal
	local mut = ""
	for _, m in ipairs(M.MUTACOES) do
		y = y - m.chance * ((m.id ~= "") and sorte ^ 0.3 or 1)
		if y <= 0 then mut = m.id break end
	end
	return d.id, mut
end

-- ---------------------------------------------------------------- daily missions
-- Everyone gets the same 3 missions on the same day (day = Brazil date, the reset is at midnight UTC-3).
-- "conta" missions count events; "max" missions keep the best value of the day (zone reached, rarity found).
M.MISSOES = {
	{ id = "chutar", tipo = "conta", metas = { 5, 8, 12 }, mult = 1, emoji = "⚽", texto = "Chute a bola %d vezes" },
	{ id = "perfeito", tipo = "conta", metas = { 2, 3, 5 }, mult = 1.5, emoji = "🎯", texto = "Faça %d chutes PERFEITO!" },
	{ id = "zona", tipo = "max", metas = { 2, 3, 4 }, mult = 1.5, emoji = "🗺️", texto = "Chute até a zona %s" },
	{ id = "comprar", tipo = "conta", metas = { 3, 5, 8 }, mult = 1, emoji = "🛒", texto = "Compre %d craques na passarela" },
	{ id = "roubar", tipo = "conta", metas = { 1, 2, 3 }, mult = 2, emoji = "😎", texto = "Roube %d craques de outras bases" },
	{ id = "coletar", tipo = "conta", metas = { 3, 5, 8 }, mult = 1, emoji = "💵", texto = "Colete o dinheiro da base %d vezes" },
	{ id = "raridade", tipo = "max", metas = { 3, 3, 4 }, mult = 2, emoji = "💎", texto = "Ache um craque %s ou melhor chutando" },
}
M.MISSAO = {}
for _, m in ipairs(M.MISSOES) do M.MISSAO[m.id] = m end
M.MISSOES_POR_DIA = 3
M.FUSO_MISSOES = -3 * 3600 -- Brasília
M.BONUS_SORTE = 2 -- luck x2 ...
M.BONUS_DURACAO = 600 -- ... for 10 minutes when the 3 missions of the day are claimed
function M.diaDe(t) return math.floor((t + M.FUSO_MISSOES) / 86400) end
function M.fimDoDia(dia) return (dia + 1) * 86400 - M.FUSO_MISSOES end
-- the missions of a day: { { id =, meta = }, ... }, 3 different kinds, the same for every server
function M.missoesDoDia(dia)
	local ordem = {}
	for i = 1, #M.MISSOES do ordem[i] = i end
	-- a small generator whose numbers stay exact in doubles (Luau) and in 64-bit integers alike
	local x = (dia * 7919 + 13) % 65537
	for i = #ordem, 2, -1 do
		x = (x * 75 + 74) % 65537
		local j = (x % i) + 1
		ordem[i], ordem[j] = ordem[j], ordem[i]
	end
	local lista = {}
	for k = 1, M.MISSOES_POR_DIA do
		local m = M.MISSOES[ordem[k]]
		table.insert(lista, { id = m.id, meta = m.metas[((dia + k) % #m.metas) + 1] })
	end
	return lista
end
-- what the player reads: the task and the progress ("3/5", "Praia", ...)
function M.textoMissao(id, meta, prog)
	local m = M.MISSAO[id]
	prog = prog or 0
	if id == "zona" then
		local alvo = M.ZONAS[meta] and M.ZONAS[meta].nome or "?"
		local agora = prog > 0 and M.ZONAS[prog] and M.ZONAS[prog].nome or "nenhuma"
		return m.emoji .. " " .. string.format(m.texto, alvo), "melhor: " .. agora
	elseif id == "raridade" then
		local alvo = M.RARIDADES[meta] and M.RARIDADES[meta].id or "?"
		return m.emoji .. " " .. string.format(m.texto, alvo), (prog >= meta and "1/1" or "0/1")
	end
	return m.emoji .. " " .. string.format(m.texto, meta), math.min(prog, meta) .. "/" .. meta
end
function M.fracaoMissao(id, meta, prog)
	prog = prog or 0
	if id == "zona" then return math.clamp((prog - 1) / math.max(1, meta - 1), 0, 1) end
	if id == "raridade" then return prog >= meta and 1 or 0 end
	return math.clamp(prog / meta, 0, 1)
end
-- the prize grows with the base's income, so it is worth it at any stage of the game
function M.premioMissao(id, renda)
	return math.floor((250 + (renda or 0) * 120) * M.MISSAO[id].mult)
end
-- the "Missoes" attribute: "dia|p1,p2,p3|pego1pego2pego3|bonusUntil"
function M.codificarMissoes(m)
	local pg = ""
	for i = 1, M.MISSOES_POR_DIA do pg = pg .. (m.pego[i] and "1" or "0") end
	return m.dia .. "|" .. table.concat(m.prog, ",") .. "|" .. pg
end
function M.decodificarMissoes(s)
	if type(s) ~= "string" then return nil end
	local dia, progs, pg = s:match("^(%-?%d+)|([%d,]*)|([01]*)$")
	if not dia then return nil end
	local m = { dia = tonumber(dia), prog = {}, pego = {} }
	for n in progs:gmatch("%d+") do table.insert(m.prog, tonumber(n)) end
	for i = 1, M.MISSOES_POR_DIA do m.prog[i] = m.prog[i] or 0 m.pego[i] = pg:sub(i, i) == "1" end
	return m
end

-- ---------------------------------------------------------------- craques sculpted in 3D
-- tools/gen_craque.py sculpts a craque in pieces (Corpo, BracoE, BracoD, PernaE, PernaD, Bola) and
-- tools/enviar_craque3d.py uploads them (Modelos3D). The server loads each Model once and keeps a template
-- in ReplicatedStorage "Craques3D": each piece with its place in the craque (attribute Local, feet on y = 0,
-- face to -Z) and its size (Tamanho). construir uses the template when it is there and builds the craque
-- out of parts as before when it is not (not loaded yet, or the model failed a check): the part-built
-- craque stays as the fallback.
local okModelos, MODELOS3D = pcall(function()
	local mod = game:GetService("ReplicatedStorage"):FindFirstChild("Modelos3D")
	return mod and require(mod) or {}
end)
if not okModelos or type(MODELOS3D) ~= "table" then MODELOS3D = {} end
M.MODELOS3D = MODELOS3D

local function centroCaixa(c) return Vector3.new((c.min[1] + c.max[1]) / 2, (c.min[2] + c.max[2]) / 2, (c.min[3] + c.max[3]) / 2) end
local function tamanhoCaixa(c) return Vector3.new(c.max[1] - c.min[1], c.max[2] - c.min[2], c.max[3] - c.min[3]) end

-- When the importer renamed the pieces: the body is the biggest; each other piece goes to the kind whose
-- expected size is nearest (sizes sorted, so turning does not matter); the ball tells which way the model
-- faces, and then the two arms (and the two legs) are told apart by their side.
local function pecasPorForma(asset, dados)
	local partes = {}
	for _, d in ipairs(asset:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(partes, d) end
	end
	local nomes = {}
	for nome in pairs(dados.caixas) do table.insert(nomes, nome) end
	if #partes ~= #nomes or not dados.caixas.Corpo or not dados.caixas.Bola then return nil end
	table.sort(partes, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
	local corpo = partes[1]
	if corpo.Size.Y <= 0 then return nil end
	local k = tamanhoCaixa(dados.caixas.Corpo).Y / corpo.Size.Y
	local function assinatura(v)
		local t = { v.X, v.Y, v.Z }
		table.sort(t)
		return t
	end
	local grupos = {}
	for i = 2, #partes do
		local sa = assinatura(partes[i].Size * k)
		local melhor, md = nil, math.huge
		for _, nome in ipairs(nomes) do
			if nome ~= "Corpo" then
				local sb = assinatura(tamanhoCaixa(dados.caixas[nome]))
				local dd = (sa[1] - sb[1]) ^ 2 + (sa[2] - sb[2]) ^ 2 + (sa[3] - sb[3]) ^ 2
				if dd < md then melhor, md = nome, dd end
			end
		end
		local tipo = (string.gsub(melhor, "[ED]$", ""))
		grupos[tipo] = grupos[tipo] or {}
		table.insert(grupos[tipo], partes[i])
	end
	if not grupos.Bola or #grupos.Bola ~= 1 then return nil end
	local achadas = { Corpo = corpo, Bola = grupos.Bola[1] }
	local d = achadas.Bola.Position - corpo.Position
	local e = centroCaixa(dados.caixas.Bola) - centroCaixa(dados.caixas.Corpo)
	local R = CFrame.Angles(0, (d.X * e.X > 0 and d.Z * e.Z > 0) and 0 or math.pi, 0)
	for tipo, lista in pairs(grupos) do
		if tipo ~= "Bola" then
			local eN, dN = tipo .. "E", tipo .. "D"
			if #lista == 2 and dados.caixas[eN] and dados.caixas[dN] then
				local function x(p) return R:VectorToWorldSpace(p.Position - corpo.Position).X end
				table.sort(lista, function(a, b) return x(a) < x(b) end)
				local eMenor = centroCaixa(dados.caixas[eN]).X < centroCaixa(dados.caixas[dN]).X
				achadas[eN] = eMenor and lista[1] or lista[2]
				achadas[dN] = eMenor and lista[2] or lista[1]
			elseif #lista == 1 and dados.caixas[tipo] then
				achadas[tipo] = lista[1]
			else
				return nil
			end
		end
	end
	for _, nome in ipairs(nomes) do
		if not achadas[nome] then return nil end
	end
	return achadas
end

-- Turns a loaded Model asset into the template of craque `id`. The importer may scale the model, move it,
-- or turn it around: where the ball sits from the body tells which way it faces, the body's height gives
-- the scale. A mirrored model, swapped axes or a missing piece are refused (nil, why), so the game keeps
-- the part-built craque rather than show a broken one.
function M.preparar3D(id, asset)
	local dados = MODELOS3D[id]
	if not dados then return nil, "sem dados de " .. tostring(id) end
	local achadas = {}
	for _, d in ipairs(asset:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = string.lower(d.Name)
			for nome in pairs(dados.caixas) do
				if not achadas[nome] and (n == string.lower(nome) or string.find(n, string.lower(nome), 1, true)) then achadas[nome] = d end
			end
		end
	end
	for nome in pairs(dados.caixas) do
		if not achadas[nome] then
			achadas = pecasPorForma(asset, dados)
			if not achadas then return nil, "falta a peça " .. nome end
			break
		end
	end
	local corpo, bola = achadas.Corpo, achadas.Bola
	local esperado = tamanhoCaixa(dados.caixas.Corpo)
	if corpo.Size.Y <= 0 then return nil, "corpo sem tamanho" end
	local s = esperado.Y / corpo.Size.Y
	local d = bola.Position - corpo.Position
	local e = centroCaixa(dados.caixas.Bola) - centroCaixa(dados.caixas.Corpo)
	local mesmoX, mesmoZ = d.X * e.X > 0, d.Z * e.Z > 0
	local giro
	if mesmoX and mesmoZ then giro = 0
	elseif not mesmoX and not mesmoZ then giro = math.pi
	else return nil, "modelo espelhado" end
	if math.abs(corpo.Size.X * s - esperado.X) > 0.15 * esperado.X or math.abs(corpo.Size.Z * s - esperado.Z) > 0.15 * esperado.Z then
		return nil, "eixos trocados"
	end
	local R = CFrame.Angles(0, giro, 0)
	local cCorpo = centroCaixa(dados.caixas.Corpo)
	local tpl = Instance.new("Model")
	tpl.Name = id
	tpl:SetAttribute("Giro", math.deg(giro))
	tpl:SetAttribute("Escala", s)
	for nome, p in pairs(achadas) do
		local rot = p.CFrame - p.CFrame.Position
		local pos = cCorpo + R:VectorToWorldSpace((p.Position - corpo.Position) * s)
		p:SetAttribute("Local", CFrame.new(pos) * R * rot)
		p:SetAttribute("Tamanho", p.Size * s)
		p.Name = nome
		if p:IsA("MeshPart") then p.TextureID = dados.texturas[nome] or "" end
		p.Anchored = true
		p.Parent = tpl
	end
	return tpl
end
function M.modelo3D(id)
	local pasta = game:GetService("ReplicatedStorage"):FindFirstChild("Craques3D")
	return pasta and pasta:FindFirstChild(id) or nil
end

-- ---------------------------------------------------------------- limb animation
-- Swings the legs and arms of a craque (the Motor6D made by construir): fase in radians (one step = pi),
-- forca 0..1 (0 = standing). repouso remembers each joint's rest C0 (pass the same table every frame).
M.PASSO_PERNA = 0.75 -- rad, legs forward/back at full stride
M.PASSO_BRACO = 0.9 -- rad, arms swing against the legs
function M.animarMembros(m, fase, forca, repouso)
	local raiz = m.PrimaryPart
	if not raiz then return 0 end
	local n = 0
	for _, mo in ipairs(raiz:GetChildren()) do
		if mo.ClassName == "Motor6D" then
			local r = repouso[mo]
			if not r then r = mo.C0 repouso[mo] = r end
			local lado = mo:GetAttribute("Lado") or 0
			local amp = mo:GetAttribute("Braco") and -M.PASSO_BRACO or M.PASSO_PERNA
			mo.C0 = r * CFrame.Angles(math.sin(fase) * forca * amp * lado, 0, 0)
			n = n + 1
		end
	end
	return n
end

-- ---------------------------------------------------------------- 3D model
-- A cartoon craque about 7 studs tall, built of parts around an anchored, invisible root ("Raiz", the
-- model's PrimaryPart, its bottom on the ground): legs with socks and cleats, the body of its kind
-- wearing the shirt, a face, and a ball at its feet. Everything is welded to the root.
function M.construir(id, mut, opts)
	opts = opts or {}
	local d = M.POR_ID[id]
	if not d then return nil end
	local mutacao = M.MUTACAO[mut or ""] or M.MUTACAO[""]
	local corpo, cor2, camisa = d.cores[1], d.cores[2], d.cores[3]
	if mutacao.cor then camisa = mutacao.cor end
	local DARK, WHITE, GOLD = rgb(28, 24, 30), rgb(250, 250, 250), rgb(255, 205, 60)
	local V = Vector3.new
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	local NEON, GLOSS, FABRIC, METAL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Fabric, Enum.Material.Metal
	local m = Instance.new("Model")
	m.Name = d.nome
	local root = Instance.new("Part")
	root.Name = "Raiz"
	root.Size = V(3.4, 7.6, 3)
	root.CFrame = CFrame.new(0, 3.8, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = opts.consulta == true
	root.CanTouch = false
	root.Parent = m
	m.PrimaryPart = root
	local roupa = {}
	local function add(size, pos, col, mat, shape, cf, extra)
		local p = Instance.new((extra and extra.Wedge) and "WedgePart" or "Part")
		p.Size = size
		p.CFrame = cf or CFrame.new(pos)
		p.Color = col
		p.Material = mat or GLOSS
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		if extra then for k, v in pairs(extra) do if k ~= "Wedge" then p[k] = v end end end
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end
	local function veste(p) table.insert(roupa, p) return p end
	-- a limb that can swing: its main part hangs from the root by a Motor6D at the hip / shoulder (pivo,
	-- in model space), and the other parts of the limb are welded to the main part instead of the root
	local function articular(principal, outras, pivo, tipo, lado)
		local w = principal:FindFirstChildOfClass("WeldConstraint")
		if w then w:Destroy() end
		for _, p in ipairs(outras) do
			local wp = p:FindFirstChildOfClass("WeldConstraint")
			if wp then wp.Part0 = principal end
		end
		local mo = Instance.new("Motor6D")
		mo.Name = tipo .. (lado < 0 and "E" or "D")
		mo.Part0 = root
		mo.Part1 = principal
		mo.C0 = root.CFrame:ToObjectSpace(CFrame.new(pivo))
		mo.C1 = principal.CFrame:ToObjectSpace(CFrame.new(pivo))
		mo:SetAttribute("Lado", lado)
		mo:SetAttribute("Braco", tipo == "Braco")
		mo.Parent = root
	end
	-- a disc facing the front (-Z)
	local function disc(dia, x, y, z, col, mat, extra)
		return add(V(0.06, dia, dia), nil, col, mat, CYL, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(90), 0), extra)
	end
	-- a vertical cylinder (y = its middle)
	local function cil(diam, alt, x, y, z, col, mat, extra)
		return add(V(alt, diam, diam), nil, col, mat, CYL, CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90)), extra)
	end
	-- a vertical capsule from y0 to y1
	local function capsula(diam, y0, y1, x, z, col, mat)
		cil(diam, y1 - y0, x, (y0 + y1) / 2, z, col, mat)
		add(V(diam, diam, diam), V(x, y0, z), col, mat, BALL)
		add(V(diam, diam, diam), V(x, y1, z), col, mat, BALL)
	end
	-- the face: big cartoon eyes, a mouth (happy = open smile with teeth)
	local function rosto(x, y, z, k, feliz)
		k = k or 1
		for _, s in ipairs({ -1, 1 }) do
			disc(0.8 * k, x + s * 0.45 * k, y, z, WHITE)
			disc(0.4 * k, x + s * 0.5 * k, y - 0.05 * k, z - 0.03, DARK)
			disc(0.13 * k, x + s * 0.56 * k, y + 0.08 * k, z - 0.06, WHITE, NEON)
			add(V(0.5 * k, 0.1 * k, 0.08), nil, DARK, nil, nil, CFrame.new(x + s * 0.45 * k, y + 0.55 * k, z) * CFrame.Angles(0, 0, -s * 0.25))
		end
		if feliz ~= false then
			add(V(0.9 * k, 0.34 * k, 0.1), V(x, y - 0.68 * k, z), rgb(130, 20, 35))
			add(V(0.7 * k, 0.12 * k, 0.11), V(x, y - 0.58 * k, z - 0.01), WHITE)
		else
			add(V(0.6 * k, 0.12 * k, 0.1), V(x, y - 0.62 * k, z), DARK)
		end
	end
	-- the shirt number on the chest
	local function numero(x, y, z, larg)
		local p = add(V(larg, larg * 0.75, 0.05), V(x, y, z), camisa, FABRIC)
		veste(p)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.CanvasSize = Vector2.new(100, 75)
		g.LightInfluence = 0
		g.Parent = p
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 1, 0)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Text = tostring(d.num or 10)
		t.TextColor3 = WHITE
		t.TextStrokeTransparency = 0.2
		t.Parent = g
	end
	-- a shirt band around a round body (diameter, y middle, height)
	local function faixa(diam, y, alt, z)
		veste(cil(diam, alt, 0, y, z or 0, camisa, FABRIC))
		numero(0, y, (z or 0) - diam / 2 - 0.02, math.min(1.2, alt * 0.9))
	end
	local function pernas(cor, alto, uma)
		alto = alto or 2.5
		for _, s in ipairs(uma and { 0 } or { -0.55, 0.55 }) do
			local pe = {
				add(V(0.85, 0.42, 1.3), V(s, 0.21, -0.12), (id == "tubarao") and GOLD or DARK, (id == "tubarao") and METAL or GLOSS),
				add(V(0.87, 0.1, 1.32), V(s, 0.04, -0.12), camisa, NEON),
				add(V(0.62, 1.0, 0.62), V(s, 0.92, 0), WHITE, FABRIC),
				veste(add(V(0.64, 0.18, 0.64), V(s, 1.25, 0), camisa, FABRIC)),
			}
			local coxa = add(V(0.55, alto - 1.4, 0.55), V(s, 1.4 + (alto - 1.4) / 2, 0), cor)
			articular(coxa, pe, V(s, alto, 0), "Perna", (s < 0 and -1) or (s > 0 and 1) or 0)
		end
		add(V(uma and 1.0 or 1.9, 0.7, 1.2), V(0, alto, 0), DARK, FABRIC) -- shorts
	end
	local function bracos(y, x, cor, comp)
		comp = comp or 1.6
		for _, s in ipairs({ -1, 1 }) do
			local cfBraco = CFrame.new(s * x, y, 0) * CFrame.Angles(0, 0, s * 0.45)
			local braco = add(V(0.42, comp, 0.42), nil, cor, nil, nil, cfBraco)
			local mao = add(V(0.62, 0.62, 0.62), nil, d.luvas and camisa or cor, nil, BALL, CFrame.new(s * (x + 0.45), y - 0.75, 0))
			if d.luvas then mao.Size = V(1.0, 1.0, 1.0) veste(mao) end
			articular(braco, { mao }, cfBraco * V(0, comp / 2, 0), "Braco", s)
		end
	end
	local function bola()
		local bc = V(1.45, 0.75, -1.45)
		add(V(1.5, 1.5, 1.5), bc, (id == "brigadeiro") and GOLD or WHITE, (id == "brigadeiro") and METAL or GLOSS, BALL)
		for _, o in ipairs({ { 0, 0.55, -0.45 }, { 0.55, 0.15, -0.45 }, { -0.55, 0.15, -0.45 }, { 0.3, -0.45, -0.5 }, { -0.3, -0.45, -0.5 }, { 0, 0.72, 0.1 } }) do
			add(V(0.4, 0.4, 0.4), bc + V(o[1], o[2], o[3]), DARK, GLOSS, BALL)
		end
	end

	local f = d.forma
	-- the sculpted 3D pieces when the template is loaded (opts.blocos forces the part-built craque)
	local function montar3D()
		local tpl = M.modelo3D(id)
		local dados = MODELOS3D[id]
		if not tpl or not dados then return false end
		for _, peca in ipairs(tpl:GetChildren()) do
			if peca:IsA("BasePart") then
				local p = peca:Clone()
				p.Size = peca:GetAttribute("Tamanho") or peca.Size
				p.CFrame = peca:GetAttribute("Local") or CFrame.new()
				p.Anchored = false
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Massless = true
				p.CastShadow = true
				for _, a in ipairs(p:GetChildren()) do a:Destroy() end
				p.Parent = m
				local piv = dados.pivos[p.Name]
				if piv then
					-- an arm or a leg: a Motor6D at its shoulder / hip, like articular() (animarMembros swings it)
					local lado = (string.sub(p.Name, -1) == "E") and -1 or 1
					local pivo = CFrame.new(piv[1], piv[2], piv[3])
					local mo = Instance.new("Motor6D")
					mo.Name = p.Name
					mo.Part0 = root
					mo.Part1 = p
					mo.C0 = root.CFrame:ToObjectSpace(pivo)
					mo.C1 = p.CFrame:ToObjectSpace(pivo)
					mo:SetAttribute("Lado", lado)
					mo:SetAttribute("Braco", string.sub(p.Name, 1, 5) == "Braco")
					mo.Parent = root
				else
					local w = Instance.new("WeldConstraint")
					w.Part0 = root
					w.Part1 = p
					w.Parent = p
				end
				if p.Name == "Corpo" then
					-- the jersey texels are see-through: the body's Color is the jersey (mutations recolour it)
					p.Color = camisa
					veste(p)
				end
			end
		end
		m:SetAttribute("Em3D", true)
		return true
	end
	local em3D = (not opts.blocos) and montar3D()
	if em3D then
		-- (built from the sculpted pieces above)
	elseif f == "banana" then
		pernas(corpo)
		for i = 0, 3 do
			local t = i / 3
			add(V(1.55, 1.3, 1.45), nil, corpo, GLOSS, nil, CFrame.new(-0.15 + math.sin(t * 2.6) * 0.45, 3.3 + t * 2.5, 0) * CFrame.Angles(0, 0, 0.25 - t * 0.45))
		end
		add(V(0.5, 0.6, 0.5), nil, cor2, nil, nil, CFrame.new(0.35, 7.4, 0) * CFrame.Angles(0, 0, -0.4))
		add(V(1.0, 0.4, 1.0), V(-0.15, 2.8, 0), cor2)
		veste(add(V(1.75, 1.2, 1.6), V(-0.05, 3.5, 0), camisa, FABRIC))
		numero(-0.05, 3.5, -0.83, 1.0)
		rosto(0.15, 5.6, -0.76, 0.85)
		bracos(4.0, 1.0, corpo)
	elseif f == "tomate" then
		pernas(rgb(60, 150, 50), 2.3)
		add(V(3.4, 3.2, 3.4), V(0, 4.3, 0), corpo, GLOSS, BALL)
		for a = 0, 4 do
			local ang = a * math.pi * 2 / 5
			add(V(1.1, 0.12, 0.45), nil, cor2, nil, nil, CFrame.new(math.cos(ang) * 0.5, 5.95, math.sin(ang) * 0.5) * CFrame.Angles(0, -ang, 0.35))
		end
		cil(0.25, 0.6, 0, 6.2, 0, cor2)
		faixa(3.45, 3.6, 1.1)
		rosto(0, 4.9, -1.62, 0.9)
		bracos(4.0, 1.75, cor2)
	elseif f == "torrada" then
		pernas(cor2)
		add(V(3.0, 3.6, 0.8), V(0, 4.6, 0.05), cor2)
		add(V(2.6, 3.2, 0.82), V(0, 4.6, 0), corpo)
		for _, s in ipairs({ -0.85, 0.85 }) do add(V(1.5, 1.5, 0.8), V(s, 6.35, 0.05), cor2, GLOSS, BALL) end
		add(V(2.6, 0.9, 0.84), V(0, 6.1, 0), corpo)
		veste(add(V(3.05, 1.1, 0.95), V(0, 3.4, 0), camisa, FABRIC))
		numero(0, 3.4, -0.5, 0.9)
		rosto(0, 5.2, -0.45, 0.85)
		bracos(4.2, 1.55, cor2)
	elseif f == "picole" then
		pernas(corpo)
		add(V(2.1, 3.8, 1.2), V(0, 4.8, 0), corpo)
		add(V(2.1, 2.1, 1.2), V(0, 6.7, 0), corpo, GLOSS, CYL, CFrame.new(0, 6.6, 0) * CFrame.Angles(0, math.rad(90), 0))
		add(V(0.4, 1.6, 0.25), V(0, 8.2, 0), cor2, Enum.Material.Wood)
		add(V(0.7, 0.7, 1.25), V(0.8, 7.1, 0), rgb(110, 60, 30)) -- a chocolate bite
		veste(add(V(2.15, 1.1, 1.25), V(0, 3.4, 0), camisa, FABRIC))
		numero(0, 3.4, -0.65, 0.9)
		rosto(0, 5.4, -0.62, 0.8)
		bracos(4.3, 1.25, corpo)
	elseif f == "pao" then
		pernas(cor2, 2.2)
		add(V(3.4, 3.2, 3.4), V(0, 4.3, 0), corpo, GLOSS, BALL)
		for a = 0, 7 do
			local ang = a * 0.8
			add(V(0.35, 0.35, 0.35), V(math.cos(ang) * 1.35, 4.9 + math.sin(a * 1.7) * 0.6, math.sin(ang) * 1.35), cor2, GLOSS, BALL)
		end
		faixa(3.45, 3.5, 1.1)
		rosto(0, 4.8, -1.62, 0.9)
		bracos(4.0, 1.75, corpo)
	elseif f == "capivara" then
		pernas(corpo, 2.2)
		add(V(2.6, 2.4, 2.6), V(0, 3.6, 0.2), corpo)
		veste(add(V(2.7, 1.5, 2.7), V(0, 3.3, 0.2), camisa, FABRIC))
		numero(0, 3.3, -1.18, 1.0)
		add(V(2.2, 1.9, 2.1), V(0, 5.6, -0.3), corpo)
		add(V(1.6, 1.0, 0.7), V(0, 5.2, -1.6), cor2)
		for _, s in ipairs({ -0.35, 0.35 }) do add(V(0.2, 0.2, 0.1), V(s, 5.45, -1.97), DARK) end
		for _, s in ipairs({ -0.8, 0.8 }) do add(V(0.45, 0.45, 0.3), V(s, 6.6, -0.2), cor2, GLOSS, BALL) end
		rosto(0, 6.0, -1.37, 0.6, false)
		bracos(3.8, 1.5, corpo, 1.3)
	elseif f == "cafe" then
		pernas(rgb(240, 240, 240), 2.2)
		cil(2.8, 3.4, 0, 4.3, 0, corpo)
		cil(2.5, 0.1, 0, 6.02, 0, cor2)
		cil(2.9, 0.3, 0, 6.0, 0, corpo)
		for _, y in ipairs({ 4.9, 3.9 }) do add(V(0.5, 0.5, 0.5), V(1.65, y, 0), corpo, GLOSS, BALL) end
		add(V(0.45, 1.3, 0.45), V(1.9, 4.4, 0), corpo)
		for k = 0, 2 do add(V(0.25, 1.1, 0.25), nil, WHITE, NEON, nil, CFrame.new(-0.6 + k * 0.6, 6.9 + (k % 2) * 0.3, 0) * CFrame.Angles(0, 0, 0.3 - k * 0.3), { Transparency = 0.6 }) end
		faixa(2.85, 3.3, 1.1)
		for _, s in ipairs({ -0.45, 0.45 }) do veste(add(V(0.25, 1.1, 0.06), V(s, 3.3, -1.46), WHITE, FABRIC)) end
		rosto(0, 4.9, -1.42, 0.85)
		bracos(4.3, 1.6, rgb(240, 240, 240))
	elseif f == "pinguim" then
		pernas(rgb(250, 160, 40), 1.9)
		capsula(2.6, 3.1, 5.4, 0, 0, corpo)
		disc(2.0, 0, 4.4, -1.31, cor2)
		add(V(0.5, 0.35, 0.8), V(0, 5.5, -1.45), rgb(250, 160, 40))
		faixa(2.65, 3.2, 1.0)
		rosto(0, 6.0, -1.15, 0.75)
		for _, s in ipairs({ -1, 1 }) do add(V(0.3, 1.8, 1.0), nil, corpo, nil, nil, CFrame.new(s * 1.4, 4.4, 0) * CFrame.Angles(0, 0, s * 0.35)) end
	elseif f == "sapo" then
		pernas(corpo, 2.0)
		add(V(3.4, 2.8, 3.0), V(0, 3.9, 0), corpo, GLOSS, BALL)
		disc(2.2, 0, 3.6, -1.42, cor2)
		for _, s in ipairs({ -0.75, 0.75 }) do
			add(V(1.2, 1.2, 1.2), V(s, 5.35, -0.6), corpo, GLOSS, BALL)
			disc(0.9, s, 5.4, -1.2, WHITE)
			disc(0.45, s, 5.35, -1.24, DARK)
		end
		add(V(2.0, 0.15, 0.1), V(0, 4.3, -1.5), DARK)
		faixa(3.0, 3.1, 0.9)
		bracos(3.7, 1.7, corpo, 1.3)
	elseif f == "abacaxi" then
		pernas(rgb(200, 140, 30))
		capsula(2.6, 3.6, 5.2, 0, 0, corpo)
		for k = 0, 5 do
			local y = 3.2 + (k % 3) * 0.9
			local a = (k < 3) and -0.6 or 0.6
			add(V(0.3, 0.3, 0.08), nil, rgb(170, 100, 20), nil, nil, CFrame.new(a, y + 1.0, -1.32) * CFrame.Angles(0, 0, math.rad(45)))
		end
		for a = 0, 6 do
			local ang = a * math.pi * 2 / 7
			add(V(0.35, 2.0, 0.6), nil, cor2, nil, nil, CFrame.new(math.cos(ang) * 0.35, 7.2, math.sin(ang) * 0.35) * CFrame.Angles(math.sin(ang) * 0.5, 0, -math.cos(ang) * 0.5))
		end
		faixa(2.65, 3.5, 1.1)
		rosto(0, 5.2, -1.3, 0.8)
		bracos(4.2, 1.6, rgb(200, 140, 30))
	elseif f == "melancia" then
		pernas(cor2:Lerp(DARK, 0.3), 2.2)
		add(V(3.5, 3.3, 3.5), V(0, 4.3, 0), corpo, GLOSS, BALL)
		for a = 0, 5 do
			local ang = a * math.pi / 3
			add(V(0.25, 3.0, 0.25), V(math.cos(ang) * 1.72, 4.3, math.sin(ang) * 1.72), corpo:Lerp(DARK, 0.45))
		end
		-- the "chapéu" (hat): a slice of watermelon
		add(V(0.6, 1.4, 2.4), nil, cor2, nil, nil, CFrame.new(0, 6.3, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0))
		add(V(0.62, 0.3, 2.45), V(0, 5.95, 0), corpo)
		faixa(3.55, 3.5, 1.1)
		rosto(0, 4.9, -1.65, 0.9)
		bracos(4.0, 1.8, cor2:Lerp(DARK, 0.3))
	elseif f == "tubarao" then
		pernas(corpo, 2.2)
		capsula(2.6, 3.2, 5.6, 0, 0.1, corpo)
		disc(1.9, 0, 4.2, -1.25, cor2)
		add(V(0.3, 1.6, 1.4), nil, corpo, nil, nil, CFrame.new(0, 7.1, 0.5) * CFrame.Angles(-0.6, 0, 0))
		add(V(0.3, 1.4, 1.2), nil, corpo, nil, nil, CFrame.new(0, 3.2, 1.6) * CFrame.Angles(0.9, 0, 0))
		for k = -3, 3 do add(V(0.22, 0.35, 0.1), nil, WHITE, nil, nil, CFrame.new(k * 0.22, 4.95, -1.27) * CFrame.Angles(0, 0, math.rad(45))) end
		add(V(1.7, 0.4, 0.1), V(0, 4.95, -1.25), rgb(120, 20, 35))
		faixa(2.65, 3.3, 1.0, 0.1)
		rosto(0, 5.9, -1.15, 0.75, false)
		for _, s in ipairs({ -1, 1 }) do add(V(0.3, 1.6, 1.0), nil, corpo, nil, nil, CFrame.new(s * 1.45, 4.4, 0) * CFrame.Angles(0, 0, s * 0.5)) end
	elseif f == "galinha" then
		pernas(rgb(250, 190, 40), 2.2)
		add(V(3.0, 2.8, 3.0), V(0, 3.9, 0), corpo, GLOSS, BALL)
		add(V(1.9, 1.9, 1.9), V(0, 5.7, -0.2), corpo, GLOSS, BALL)
		for k = -1, 1 do add(V(0.5, 0.5, 0.5), V(0, 6.75 + (k == 0 and 0.15 or 0), -0.2 + k * 0.4), cor2, GLOSS, BALL) end
		add(V(0.5, 0.35, 0.6), V(0, 5.5, -1.25), rgb(250, 190, 40))
		add(V(0.3, 0.5, 0.2), V(0, 5.05, -1.05), cor2)
		for _, s in ipairs({ -1, 1 }) do add(V(0.3, 1.6, 1.8), nil, corpo, nil, nil, CFrame.new(s * 1.55, 4.0, 0.2) * CFrame.Angles(0, 0, s * 0.5)) end
		faixa(3.05, 3.4, 1.0)
		rosto(0, 5.85, -0.95, 0.6, false)
	elseif f == "gelatina" then
		pernas(corpo, 2.1)
		add(V(3.0, 3.2, 3.0), V(0, 4.3, 0), corpo, Enum.Material.Glass, nil, nil, { Transparency = 0.25 })
		add(V(2.2, 2.4, 2.2), V(0, 4.3, 0), corpo:Lerp(WHITE, 0.3), NEON, nil, nil, { Transparency = 0.6 })
		-- referee shirt: black with white collar, a whistle and the red card
		veste(add(V(3.05, 1.1, 3.05), V(0, 3.3, 0), camisa, FABRIC))
		add(V(3.07, 0.15, 3.07), V(0, 3.85, 0), WHITE, FABRIC)
		rosto(0, 4.9, -1.52, 0.8)
		add(V(0.5, 0.3, 0.3), V(0.55, 4.25, -1.65), rgb(200, 205, 215), METAL)
		add(V(0.06, 0.06, 1.0), V(0.75, 3.9, -1.5), DARK)
		bracos(4.0, 1.7, corpo)
		add(V(0.7, 1.0, 0.08), nil, rgb(230, 30, 40), NEON, nil, CFrame.new(-2.3, 4.2, -0.3) * CFrame.Angles(0, 0, 0.2))
	elseif f == "pizza" then
		pernas(rgb(240, 190, 90), 2.2)
		-- the slice standing, tip up: two wedges back to back, the crust at the bottom
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.7, 4.4, 1.6), nil, corpo, GLOSS, nil, CFrame.new(s * 0.8, 4.8, 0) * CFrame.Angles(0, -s * math.rad(90), 0), { Wedge = true })
		end
		add(V(3.4, 0.9, 0.9), nil, rgb(200, 140, 60), GLOSS, CYL, CFrame.new(0, 2.7, 0.1))
		for _, p in ipairs({ { -0.5, 3.6 }, { 0.6, 3.9 }, { 0, 4.8 }, { 0.2, 5.8 } }) do disc(0.65, p[1], p[2], -0.38, cor2) end
		veste(add(V(3.6, 0.6, 1.0), nil, camisa, FABRIC, nil, CFrame.new(0, 3.3, 0) * CFrame.Angles(0, 0, 0.15)))
		rosto(0, 4.4, -0.42, 0.7)
		bracos(3.9, 1.3, rgb(240, 190, 90))
	elseif f == "polvo" then
		add(V(3.4, 3.4, 3.4), V(0, 5.3, 0), corpo, GLOSS, BALL)
		for k = 0, 4 do add(V(0.45, 0.45, 0.45), V(math.cos(k) * 1.3, 6.2 + math.sin(k * 2) * 0.4, math.sin(k) * 1.3), cor2, GLOSS, BALL) end
		for a = 0, 7 do
			local ang = a * math.pi / 4
			local x, z = math.cos(ang) * 1.15, math.sin(ang) * 1.15
			add(V(0.5, 2.6, 0.5), nil, corpo, nil, nil, CFrame.new(x, 2.2, z) * CFrame.Angles(math.sin(ang) * 0.3, 0, -math.cos(ang) * 0.3))
			add(V(0.6, 0.3, 0.9), V(x * 1.35, 0.15, z * 1.35 - 0.1), DARK)
			veste(add(V(0.62, 0.08, 0.92), V(x * 1.35, 0.03, z * 1.35 - 0.1), camisa, NEON))
		end
		faixa(3.45, 4.2, 0.8)
		rosto(0, 5.6, -1.65, 0.9)
	elseif f == "brigadeiro" then
		pernas(corpo, 2.2)
		cil(3.2, 1.0, 0, 3.2, 0, GOLD, METAL)
		add(V(3.3, 3.2, 3.3), V(0, 4.6, 0), corpo, GLOSS, BALL)
		for k = 0, 24 do
			local a, b = k * 2.39, (k % 7) / 7 * 1.3 + 0.1
			add(V(0.12, 0.35, 0.12), nil, Color3.fromHSV((k * 0.13) % 1, 0.7, 1), NEON, nil, CFrame.new(math.cos(a) * 1.55 * math.cos(b), 4.6 + math.sin(b) * 1.5, math.sin(a) * 1.55 * math.cos(b)) * CFrame.Angles(a, k, 0))
		end
		faixa(3.35, 4.0, 0.9)
		rosto(0, 5.1, -1.6, 0.85)
		bracos(4.2, 1.75, corpo)
	elseif f == "coxinha" then
		pernas(cor2, 2.2)
		add(V(3.2, 3.0, 3.2), V(0, 4.0, 0), corpo, Enum.Material.Sand, BALL)
		for k, dd in ipairs({ 2.6, 2.0, 1.3, 0.6 }) do add(V(dd, dd, dd), V(0, 4.6 + k * 0.75, 0), corpo, Enum.Material.Sand, BALL) end
		faixa(3.25, 3.4, 1.0)
		rosto(0, 4.7, -1.5, 0.85)
		bracos(3.9, 1.7, corpo)
	elseif f == "dragao" then
		pernas(corpo, 2.3)
		capsula(2.8, 3.3, 4.8, 0, 0.2, corpo)
		disc(2.0, 0, 4.0, -1.22, cor2)
		add(V(2.2, 1.8, 2.4), V(0, 6.4, -0.3), corpo)
		add(V(1.6, 0.8, 1.0), V(0, 6.0, -1.8), corpo)
		for _, s in ipairs({ -0.6, 0.6 }) do add(V(0.3, 1.3, 0.3), nil, cor2, nil, nil, CFrame.new(s, 7.7, 0) * CFrame.Angles(0.4, 0, s * 0.6)) end
		for k = 1, 4 do add(V(0.6 - k * 0.1, 0.6 - k * 0.1, 1.1), V(0, 3.2 - k * 0.3, 1.4 + k * 0.9), corpo) end
		add(V(0.6, 0.6, 0.6), V(0, 5.95, -2.4), rgb(255, 140, 40), NEON, BALL, nil, { Transparency = 0.2 })
		faixa(2.85, 3.5, 1.0, 0.2)
		rosto(0, 6.6, -1.52, 0.75)
		bracos(4.2, 1.7, corpo, 1.3)
	elseif f == "pastel" then
		pernas(cor2, 2.2)
		add(V(1.2, 3.8, 3.8), nil, corpo, GLOSS, CYL, CFrame.new(0, 4.6, 0) * CFrame.Angles(0, math.rad(90), 0))
		for k = 0, 8 do
			local a = math.pi * k / 8
			add(V(0.5, 0.5, 0.5), V(math.cos(a) * 1.85, 4.6 + math.sin(a) * 1.85, 0), cor2, GLOSS, BALL)
		end
		veste(add(V(0.6, 3.6, 0.3), nil, camisa, FABRIC, nil, CFrame.new(0, 4.4, -0.65) * CFrame.Angles(0, 0, 0.7)))
		rosto(0, 4.9, -0.65, 0.85)
		bracos(4.2, 2.0, cor2)
	elseif f == "lhama" then
		pernas(corpo, 2.5)
		add(V(2.6, 2.2, 3.2), V(0, 3.6, 0.4), corpo, Enum.Material.Fabric)
		cil(1.2, 2.6, 0, 5.6, -0.6, corpo, Enum.Material.Fabric)
		add(V(1.5, 1.4, 2.0), V(0, 7.2, -0.9), corpo, Enum.Material.Fabric)
		add(V(1.0, 0.7, 0.6), V(0, 6.95, -2.0), cor2)
		for _, s in ipairs({ -0.5, 0.5 }) do add(V(0.3, 1.0, 0.25), nil, corpo, nil, nil, CFrame.new(s, 8.2, -0.7) * CFrame.Angles(0, 0, s * 0.3)) end
		veste(add(V(2.65, 1.4, 3.25), V(0, 3.5, 0.4), camisa, FABRIC))
		for k = -2, 2 do add(V(0.35, 0.35, 0.06), nil, rgb(40, 150, 70), NEON, nil, CFrame.new(k * 0.45, 3.6, -1.2) * CFrame.Angles(0, 0, math.rad(45))) end
		rosto(0, 7.35, -1.92, 0.55, false)
	elseif f == "saci" then
		pernas(corpo, 2.6, true)
		add(V(1.7, 1.9, 1.2), V(0, 3.9, 0), camisa, FABRIC)
		veste(add(V(1.75, 1.9, 1.25), V(0, 3.9, 0), camisa, FABRIC))
		numero(0, 3.9, -0.65, 0.9)
		add(V(1.9, 1.9, 1.9), V(0, 5.7, 0), corpo, GLOSS, BALL)
		for k, dd in ipairs({ 1.9, 1.4, 0.9, 0.5 }) do add(V(dd, 0.6, dd), V(0.1 * k, 6.55 + k * 0.45, 0.1 * k), cor2, FABRIC) end
		rosto(0, 5.8, -0.94, 0.6)
		bracos(4.4, 1.1, corpo, 1.4)
	else -- "cosmica": a living galaxy ball
		pernas(cor2, 2.2)
		add(V(3.6, 3.6, 3.6), V(0, 4.6, 0), corpo, NEON, BALL, nil, { Transparency = 0.05 })
		for k = 0, 14 do
			local a, b = k * 2.39, (k % 5) / 5 * 2.6 - 1.3
			add(V(0.22, 0.22, 0.22), V(math.cos(a) * 1.75 * math.cos(b), 4.6 + math.sin(b) * 1.75, math.sin(a) * 1.75 * math.cos(b)), Color3.fromHSV((k * 0.07) % 1, 0.3, 1), NEON, BALL)
		end
		faixa(3.65, 3.6, 0.8)
		rosto(0, 5.0, -1.8, 0.9)
		bracos(4.4, 1.9, cor2)
	end
	if not em3D then bola() end
	-- extras of the rarer ones
	local topo = (f == "lhama") and 8.8 or ((f == "abacaxi") and 8.3 or 7.2)
	if d.coroa then
		for k = -2, 2 do add(V(0.35, 0.7, 0.35), V(k * 0.4, topo + 0.5, 0), GOLD, NEON) end
		add(V(2.2, 0.3, 0.6), V(0, topo + 0.2, 0), GOLD, METAL)
	end
	if d.aureola then
		add(V(0.2, 2.4, 2.4), nil, rgb(255, 245, 190), NEON, CYL, CFrame.new(0, topo + 1.0, 0.2) * CFrame.Angles(0, 0, math.rad(90)), { Transparency = 0.2 })
	end
	if d.asas then
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.2, 3.0, 2.0), nil, (f == "dragao") and corpo or WHITE, (f == "dragao") and GLOSS or NEON, nil, CFrame.new(s * 1.6, 5.4, 1.3) * CFrame.Angles(0, s * 0.6, s * 0.35), { Transparency = (f == "dragao") and 0 or 0.25 })
		end
	end
	if d.capa then
		veste(add(V(3.4, 4.0, 0.2), nil, camisa, FABRIC, nil, CFrame.new(0, 4.4, 1.0) * CFrame.Angles(0.15, 0, 0)))
	end
	if d.redemoinho then
		for k = 0, 2 do
			add(V(0.3, 1.6 + k * 0.6, 1.6 + k * 0.6), nil, rgb(200, 200, 210), Enum.Material.Glass, CYL, CFrame.new(0, 0.5 + k * 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), { Transparency = 0.6 })
		end
	end
	-- aura of the rare ones / mutations (sparkles), a light
	if (d.aura or mutacao.id ~= "") and not opts.semEfeitos then
		local att = Instance.new("Attachment")
		att.Parent = root
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Aura"
		local col = mutacao.cor or M.RARIDADE[d.rar].cor
		pe.Color = ColorSequence.new(col)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		pe.Speed = NumberRange.new(1, 2.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Lifetime = NumberRange.new(0.8, 1.4)
		pe.Rate = mutacao.id == "ArcoIris" and 30 or 14
		pe.Parent = att
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = 10
		l.Brightness = 1.2
		l.Parent = root
	end
	if mutacao.id == "ArcoIris" then
		m:SetAttribute("ArcoIris", true)
		for _, p in ipairs(roupa) do p:SetAttribute("Roupa", true) end
	end
	root.PivotOffset = CFrame.new(0, -3.8, 0)
	m:SetAttribute("Craque", id)
	m:SetAttribute("Mutacao", mutacao.id)
	return m
end


return M
