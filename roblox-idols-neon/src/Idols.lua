-- Idols (ModuleScript in ReplicatedStorage): the catalogue of the ORIGINAL idols of
-- "Roube a Idol • Estrelas Neon" (K-pop stars who hunt neon demons), their rarities and
-- mutations, money formatting, and the 3D model builder (used by the server for the
-- runway and the bases, and by the client for the 3D pictures of the collection).

local M = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

M.RARIDADES = {
	{ id = "Comum", cor = rgb(200, 205, 215), peso = 50 },
	{ id = "Rara", cor = rgb(70, 160, 255), peso = 25 },
	{ id = "Épica", cor = rgb(170, 80, 255), peso = 13 },
	{ id = "Lendária", cor = rgb(255, 190, 40), peso = 7 },
	{ id = "Mítica", cor = rgb(255, 60, 120), peso = 3.5 },
	{ id = "Divina", cor = rgb(255, 240, 160), peso = 1.2 },
	{ id = "Secreta", cor = rgb(20, 20, 24), texto = rgb(235, 235, 255), peso = 0.3 },
}
M.RARIDADE = {}
for i, r in ipairs(M.RARIDADES) do r.ordem = i r.texto = r.texto or r.cor M.RARIDADE[r.id] = r end

M.MUTACOES = {
	{ id = "", nome = "", mult = 1, chance = 85 },
	{ id = "Dourada", nome = "Dourada", mult = 1.5, chance = 9, cor = rgb(255, 200, 40) },
	{ id = "Diamante", nome = "Diamante", mult = 2.5, chance = 4.5, cor = rgb(120, 230, 255) },
	{ id = "ArcoIris", nome = "Arco-íris", mult = 5, chance = 1.5 },
}
M.MUTACAO = {}
for _, m in ipairs(M.MUTACOES) do M.MUTACAO[m.id] = m end

-- hair styles: bob, maria-chiquinha (twin tails), rabo, longo, coque, espetado
-- weapons: mic, leque (fan), espada, fita (ribbon), baquetas, estrela, coracao, cajado, lanca, guitarra, escudo
M.LISTA = {
	{ id = "mina", nome = "Mina Pop", rar = "Comum", preco = 25, renda = 1, cabelo = "bob", cores = { rgb(255, 120, 180), rgb(255, 255, 255), rgb(255, 150, 200) }, arma = "mic" },
	{ id = "jiwoo", nome = "Jiwoo Bolha", rar = "Comum", preco = 60, renda = 2, cabelo = "chiquinha", cores = { rgb(90, 170, 255), rgb(240, 248, 255), rgb(120, 200, 255) }, arma = "mic" },
	{ id = "hana", nome = "Hana Brilho", rar = "Comum", preco = 120, renda = 3, cabelo = "rabo", cores = { rgb(255, 215, 80), rgb(255, 250, 235), rgb(255, 190, 60) }, arma = "leque" },
	{ id = "yuri", nome = "Yuri Fofa", rar = "Comum", preco = 200, renda = 4, cabelo = "bob", cores = { rgb(120, 80, 50), rgb(250, 220, 230), rgb(255, 120, 160) }, arma = "coracao" },
	{ id = "soojin", nome = "Soojin Beat", rar = "Comum", preco = 300, renda = 5, cabelo = "espetado", cores = { rgb(30, 30, 36), rgb(60, 60, 70), rgb(255, 90, 90) }, arma = "baquetas" },
	{ id = "seoyeon", nome = "Seoyeon Estrela", rar = "Rara", preco = 500, renda = 8, cabelo = "longo", cores = { rgb(220, 225, 235), rgb(40, 50, 90), rgb(255, 230, 120) }, arma = "estrela" },
	{ id = "demonio", nome = "Demônio Neon", rar = "Rara", preco = 1000, renda = 14, demonio = true, cores = { rgb(140, 60, 220), rgb(60, 20, 90), rgb(255, 80, 220) } },
	{ id = "dahye", nome = "Dahye Ritmo", rar = "Rara", preco = 900, renda = 12, cabelo = "coque", cores = { rgb(170, 110, 255), rgb(255, 255, 255), rgb(200, 150, 255) }, arma = "leque" },
	{ id = "nayeon", nome = "Nayeon Laço", rar = "Rara", preco = 1400, renda = 16, cabelo = "longo", cores = { rgb(220, 40, 60), rgb(250, 240, 240), rgb(255, 80, 100) }, arma = "fita" },
	{ id = "bora", nome = "Bora Raio", rar = "Rara", preco = 2000, renda = 20, cabelo = "espetado", cores = { rgb(80, 220, 120), rgb(30, 40, 40), rgb(160, 255, 80) }, arma = "espada" },
	{ id = "luna", nome = "Luna Lâmina", rar = "Épica", preco = 4000, renda = 40, cabelo = "longo", cores = { rgb(40, 50, 120), rgb(20, 20, 30), rgb(80, 220, 255) }, arma = "espada" },
	{ id = "sora", nome = "Sora Fita", rar = "Épica", preco = 7000, renda = 60, cabelo = "chiquinha", cores = { rgb(200, 170, 255), rgb(255, 255, 255), rgb(255, 120, 220) }, arma = "fita" },
	{ id = "chifrudo", nome = "Demônio Chifrudo", rar = "Épica", preco = 9000, renda = 70, demonio = true, cores = { rgb(220, 40, 60), rgb(40, 10, 20), rgb(255, 160, 40) } },
	{ id = "eunbi", nome = "Eunbi Trovão", rar = "Épica", preco = 11000, renda = 80, cabelo = "espetado", cores = { rgb(255, 230, 60), rgb(40, 40, 50), rgb(255, 255, 120) }, arma = "guitarra" },
	{ id = "ari", nome = "Ari Coração", rar = "Épica", preco = 15000, renda = 100, cabelo = "longo", cores = { rgb(255, 130, 190), rgb(255, 230, 240), rgb(255, 60, 140) }, arma = "escudo" },
	{ id = "rin", nome = "Rin Tempestade", rar = "Lendária", preco = 40000, renda = 250, cabelo = "longo", cores = { rgb(245, 245, 250), rgb(60, 70, 110), rgb(140, 200, 255) }, arma = "espada", aura = true },
	{ id = "aera", nome = "Aera Fênix", rar = "Lendária", preco = 75000, renda = 400, cabelo = "rabo", cores = { rgb(255, 110, 30), rgb(60, 20, 10), rgb(255, 200, 60) }, arma = "leque", aura = true },
	{ id = "haneul", nome = "Haneul Céu", rar = "Lendária", preco = 150000, renda = 600, cabelo = "bob", cores = { rgb(130, 200, 255), rgb(255, 255, 255), rgb(200, 240, 255) }, arma = "cajado", aura = true, asas = true },
	{ id = "kaia", nome = "Kaia Lua", rar = "Mítica", preco = 500000, renda = 1500, cabelo = "longo", cores = { rgb(190, 210, 255), rgb(30, 30, 70), rgb(200, 220, 255) }, arma = "cajado", aura = true, aureola = true },
	{ id = "nari", nome = "Nari Dragão", rar = "Mítica", preco = 1200000, renda = 2800, cabelo = "rabo", cores = { rgb(200, 30, 40), rgb(25, 20, 25), rgb(255, 120, 40) }, arma = "lanca", aura = true },
	{ id = "yeji", nome = "Yeji Galáxia", rar = "Mítica", preco = 2000000, renda = 4000, cabelo = "coque", cores = { rgb(110, 60, 200), rgb(20, 20, 60), rgb(255, 220, 255) }, arma = "estrela", aura = true, coroa = true },
	{ id = "seraphina", nome = "Seraphina Neon", rar = "Divina", preco = 8000000, renda = 10000, cabelo = "longo", cores = { rgb(255, 225, 120), rgb(255, 255, 255), rgb(255, 245, 200) }, arma = "espada", aura = true, asas = true, aureola = true },
	{ id = "aurora", nome = "Imperatriz Aurora", rar = "Divina", preco = 30000000, renda = 25000, cabelo = "longo", cores = { rgb(255, 140, 220), rgb(80, 40, 120), rgb(120, 255, 220) }, arma = "cajado", aura = true, coroa = true },
	{ id = "rainha", nome = "Rainha do Palco", rar = "Secreta", preco = 250000000, renda = 100000, cabelo = "longo", cores = { rgb(20, 20, 24), rgb(200, 160, 40), rgb(255, 215, 80) }, arma = "mic", aura = true, coroa = true, asas = true },
	{ id = "celestial", nome = "Ídolo Celestial", rar = "Secreta", preco = 1000000000, renda = 300000, cabelo = "coque", cores = { rgb(250, 250, 255), rgb(120, 200, 255), rgb(255, 255, 255) }, arma = "estrela", aura = true, aureola = true, asas = true },
}
-- look extras: wide pants, happy faces, two-tone hair tips
local EXTRA = {
	soojin = { calca = true }, bora = { calca = true }, eunbi = { calca = true }, luna = { calca = true },
	nari = { calca = true }, mina = { expressao = "feliz" }, yuri = { expressao = "feliz" }, sora = { expressao = "feliz" },
	ari = { expressao = "feliz", roupa = rgb(26, 22, 32) }, dahye = { roupa = rgb(26, 22, 32) }, nayeon = { roupa = rgb(26, 22, 32) }, jiwoo = { expressao = "feliz" }, aera = { pontas = rgb(255, 220, 80), roupa = rgb(26, 22, 32) },
	rin = { pontas = rgb(120, 180, 255), roupa = rgb(26, 22, 32) }, kaia = { pontas = rgb(160, 120, 255), roupa = rgb(26, 22, 32) }, rainha = { pontas = rgb(255, 215, 80) },
	seraphina = { pontas = rgb(255, 255, 255) }, aurora = { pontas = rgb(120, 255, 220) }, celestial = { pontas = rgb(140, 210, 255) },
}
for _, d in ipairs(M.LISTA) do
	for k, v in pairs(EXTRA[d.id] or {}) do d[k] = v end
end
M.POR_ID = {}
for i, d in ipairs(M.LISTA) do d.ordem = i M.POR_ID[d.id] = d end

-- ---------------------------------------------------------------- money
local SUFIXOS = { "", "K", "M", "B", "T", "Qa" }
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

-- income per second of one idol (type + mutation) with the player's rebirth multiplier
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

-- random draw for the runway (rng returns a number in [0,1)); "show" = light show event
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

-- ---------------------------------------------------------------- 3D model
-- A chibi idol about 6.5 studs tall, built of parts around an anchored, invisible root
-- ("Raiz", the model's PrimaryPart, its bottom on the ground). Everything else is welded to
-- the root, so moving the root moves the idol.
function M.construir(id, mut, opts)
	opts = opts or {}
	local d = M.POR_ID[id]
	if not d then return nil end
	local mutacao = M.MUTACAO[mut or ""] or M.MUTACAO[""]
	local hair, outfit, accent = d.cores[1], d.roupa or d.cores[2], d.cores[3]
	if mutacao.cor then outfit = mutacao.cor end
	local skin = ({ rgb(255, 226, 200), rgb(246, 208, 176), rgb(226, 182, 146) })[(d.ordem % 3) + 1]
	local DARK = rgb(22, 20, 28)
	local SILVER = rgb(210, 214, 226)
	local m = Instance.new("Model")
	m.Name = d.nome
	local root = Instance.new("Part")
	root.Name = "Raiz"
	root.Size = Vector3.new(3, 8.4, 2)
	root.CFrame = CFrame.new(0, 4.2, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = opts.consulta == true
	root.CanTouch = false
	root.Parent = m
	m.PrimaryPart = root
	local V = Vector3.new
	local BALL = Enum.PartType.Ball
	local CYL = Enum.PartType.Cylinder
	local NEON = Enum.Material.Neon
	local METAL = Enum.Material.Metal
	local FABRIC = Enum.Material.Fabric
	local GLOSS = Enum.Material.SmoothPlastic
	-- add(size, position, colour, material, shape, cframe-or-nil, extra)
	local function add(size, pos, col, mat, shape, cf, extra)
		local p = Instance.new("Part")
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
		if extra then for k, v in pairs(extra) do p[k] = v end end
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end
	-- a disc facing the front (-Z)
	local function disc(dia, x, y, z, col, mat, extra)
		return add(V(0.05, dia, dia), nil, col, mat, CYL, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(90), 0), extra)
	end
	local function star(size, x, y, z, col)
		add(V(size, size, 0.06), nil, col, NEON, nil, CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(45)))
		add(V(size * 0.45, size * 1.5, 0.07), V(x, y, z - 0.005), col, NEON)
		add(V(size * 1.5, size * 0.45, 0.07), V(x, y, z - 0.005), col, NEON)
	end

	if d.demonio then
		-- a round neon demon with horns, glowing eyes, fangs and little claws
		add(V(3.6, 3.6, 3.6), V(0, 2.2, 0), outfit, NEON, BALL, nil, { Transparency = 0.1 })
		add(V(4.1, 4.1, 4.1), V(0, 2.2, 0), hair, Enum.Material.Glass, BALL, nil, { Transparency = 0.55 })
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.55, 1.8, 0.55), nil, accent, NEON, nil, CFrame.new(s * 1.15, 4.3, 0) * CFrame.Angles(0, 0, -s * 0.45))
			add(V(0.35, 0.8, 0.35), nil, accent, NEON, nil, CFrame.new(s * 1.6, 5.05, 0) * CFrame.Angles(0, 0, -s * 1.0))
			disc(0.85, s * 0.65, 2.65, -1.75, rgb(255, 255, 255), NEON)
			disc(0.42, s * 0.6, 2.6, -1.8, accent, NEON)
			disc(0.18, s * 0.6, 2.6, -1.83, DARK)
			add(V(0.75, 0.12, 0.08), nil, DARK, nil, nil, CFrame.new(s * 0.65, 3.15, -1.72) * CFrame.Angles(0, 0, s * 0.35))
			add(V(1.3, 0.55, 0.55), V(s * 2.05, 1.8, 0), hair)
			for k = -1, 1 do add(V(0.15, 0.4, 0.15), V(s * 2.75, 1.7 + k * 0.18, -0.15 + k * 0.15), rgb(255, 255, 255), NEON) end
			add(V(0.2, 0.35, 0.1), V(s * 0.3, 1.5, -1.85), rgb(255, 255, 255), NEON)
		end
		add(V(1.2, 0.3, 0.1), V(0, 1.7, -1.82), DARK)
	else
		local calca = d.calca == true
		-- legs: platform boots (or wide pants), thighs, straps
		for _, s in ipairs({ -0.47, 0.47 }) do
			add(V(0.98, 0.42, 1.32), V(s, 0.21, -0.06), accent, NEON) -- glowing platform sole
			if calca then
				add(V(1.0, 0.55, 1.2), V(s, 0.68, -0.05), DARK, GLOSS, nil, nil, { Reflectance = 0.15 })
				add(V(1.02, 3.1, 1.16), V(s, 2.5, 0), outfit, FABRIC)
				add(V(1.04, 0.14, 1.18), V(s, 1.25, 0), accent, NEON)
				add(V(0.12, 1.6, 0.06), V(s + s * 0.25, 2.3, -0.6), accent, NEON) -- side stripe
				star(0.28, s, 1.8, -0.6, accent)
			else
				add(V(0.92, 2.3, 1.12), V(s, 1.57, -0.02), DARK, GLOSS, nil, nil, { Reflectance = 0.18 })
				for _, y in ipairs({ 1.0, 1.75, 2.5 }) do add(V(0.96, 0.14, 1.16), V(s, y, -0.02), SILVER, METAL) end
				add(V(0.3, 0.2, 0.06), V(s, 1.75, -0.62), SILVER, METAL) -- buckle
				star(0.26, s, 2.15, -0.6, accent)
				add(V(0.8, 0.95, 0.84), V(s, 3.18, 0), skin) -- thigh
				add(V(0.84, 0.12, 0.88), V(s, 3.3, 0), DARK) -- garter strap
			end
		end
		-- shorts, belts, chain, sash
		add(V(2.0, 0.78, 1.16), V(0, 3.92, 0), outfit, FABRIC)
		add(V(2.06, 0.2, 1.22), V(0, 4.22, 0), DARK)
		add(V(2.0, 0.16, 1.2), nil, DARK, nil, nil, CFrame.new(0, 3.98, 0) * CFrame.Angles(0, 0, 0.12))
		add(V(0.42, 0.3, 0.08), V(-0.35, 4.22, -0.64), SILVER, METAL)
		add(V(0.3, 0.24, 0.08), V(0.45, 4.03, -0.63), SILVER, METAL)
		for k = 0, 6 do
			local t = k / 6
			add(V(0.13, 0.13, 0.13), V(-0.95 + t * 1.5, 3.95 - math.sin(t * math.pi) * 0.35, -0.64), SILVER, METAL, BALL)
		end
		add(V(0.12, 1.4, 0.8), nil, accent, FABRIC, nil, CFrame.new(1.04, 3.55, 0.05) * CFrame.Angles(0, 0, -0.12))
		-- midriff, crop top with the glowing emblem, straps, choker
		add(V(1.7, 0.5, 0.92), V(0, 4.55, 0), skin)
		add(V(1.95, 0.95, 1.12), V(0, 5.25, 0), outfit, FABRIC)
		add(V(1.98, 0.12, 1.15), V(0, 4.8, 0), accent, NEON)
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.09, 0.55, 0.06), nil, accent, NEON, nil, CFrame.new(s * 0.22, 5.3, -0.575) * CFrame.Angles(0, 0, s * 0.6))
			add(V(0.12, 0.5, 0.12), V(s * 0.55, 5.95, 0), DARK)
		end
		add(V(0.09, 0.45, 0.06), V(0, 5.2, -0.575), accent, NEON)
		add(V(0.55, 0.35, 0.55), V(0, 5.92, 0), skin) -- neck
		add(V(0.64, 0.16, 0.64), V(0, 5.95, 0), DARK) -- choker
		add(V(0.14, 0.14, 0.06), V(0, 5.9, -0.33), accent, NEON)
		-- arms: bare shoulders, arm warmers, hands
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.6, 0.9, 0.6), V(s * 1.28, 5.35, 0), skin)
			add(V(0.74, 1.3, 0.74), V(s * 1.28, 4.3, 0), DARK, GLOSS, nil, nil, { Reflectance = 0.12 })
			add(V(0.78, 0.12, 0.78), V(s * 1.28, 4.93, 0), accent, NEON)
			add(V(0.55, 0.4, 0.55), V(s * 1.28, 3.47, 0), skin)
		end
		-- head and anime face (the face is made of parts so it shows in the 3D pictures too)
		local HY, FZ = 6.95, -0.93
		add(V(2.0, 1.9, 1.86), V(0, HY, 0), skin)
		local eye = d.olhos or accent
		local happy = d.expressao == "feliz"
		for _, s in ipairs({ -1, 1 }) do
			local ex = s * 0.43
			if happy then
				-- ^ ^ closed happy eyes
				add(V(0.3, 0.09, 0.05), nil, DARK, nil, nil, CFrame.new(ex - 0.11, HY - 0.05, FZ - 0.01) * CFrame.Angles(0, 0, 0.55))
				add(V(0.3, 0.09, 0.05), nil, DARK, nil, nil, CFrame.new(ex + 0.11, HY - 0.05, FZ - 0.01) * CFrame.Angles(0, 0, -0.55))
			else
				disc(0.5, ex, HY - 0.1, FZ - 0.005, DARK)
				disc(0.42, ex, HY - 0.12, FZ - 0.02, eye:Lerp(DARK, 0.25))
				disc(0.24, ex, HY - 0.16, FZ - 0.035, eye, NEON, { Transparency = 0.1 })
				disc(0.13, ex + s * 0.08, HY - 0.01, FZ - 0.05, rgb(255, 255, 255), NEON)
				disc(0.06, ex - s * 0.08, HY - 0.22, FZ - 0.05, rgb(255, 255, 255), NEON)
				add(V(0.58, 0.11, 0.05), nil, DARK, nil, nil, CFrame.new(ex, HY + 0.14, FZ - 0.03) * CFrame.Angles(0, 0, -s * 0.12))
				add(V(0.16, 0.08, 0.05), nil, DARK, nil, nil, CFrame.new(ex + s * 0.31, HY + 0.17, FZ - 0.03) * CFrame.Angles(0, 0, s * 0.6))
			end
			add(V(0.42, 0.07, 0.04), nil, hair:Lerp(DARK, 0.4), nil, nil, CFrame.new(ex, HY + 0.38, FZ - 0.02) * CFrame.Angles(0, 0, s * 0.14))
			disc(0.26, s * 0.62, HY - 0.42, FZ - 0.01, rgb(255, 140, 170), nil, { Transparency = 0.35 })
		end
		if happy then
			disc(0.22, 0, HY - 0.6, FZ - 0.01, rgb(200, 50, 80))
		else
			add(V(0.22, 0.06, 0.04), V(0, HY - 0.62, FZ - 0.01), rgb(200, 80, 100))
		end
		-- headset with microphone
		add(V(0.26, 0.62, 0.62), V(-1.1, HY - 0.05, 0.05), DARK, nil, CYL)
		add(V(0.08, 0.08, 0.8), nil, DARK, nil, nil, CFrame.new(-0.98, HY - 0.32, -0.45) * CFrame.Angles(0, -0.35, 0))
		add(V(0.2, 0.2, 0.2), V(-0.78, HY - 0.42, -0.86), DARK, nil, BALL)
		-- hair
		local tip = d.pontas or accent
		local top = HY + 0.95
		add(V(2.2, 0.5, 2.06), V(0, top + 0.05, 0.04), hair)
		add(V(2.2, 1.9, 0.55), V(0, HY + 0.15, 0.96), hair)
		local bangs = { { -0.78, 0.8, -0.12 }, { -0.33, 0.6, 0.05 }, { 0.15, 0.7, 0.1 }, { 0.62, 0.9, 0.15 } }
		for _, b in ipairs(bangs) do
			add(V(0.5, b[2], 0.24), nil, hair, nil, nil, CFrame.new(b[1], top + 0.1 - b[2] / 2, -0.98) * CFrame.Angles(0, 0, b[3]))
		end
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.36, 2.5, 0.46), V(s * 1.1, top - 1.3, -0.5), hair)
			add(V(0.34, 0.6, 0.44), V(s * 1.1, top - 2.85, -0.5), tip)
		end
		local style = d.cabelo or "longo"
		if style == "longo" then
			add(V(2.1, 4.1, 0.5), V(0, top - 2.0, 1.08), hair)
			for k = -1, 1 do
				add(V(0.68, 1.0, 0.48), nil, tip, nil, nil, CFrame.new(k * 0.7, top - 4.45, 1.1) * CFrame.Angles(0, 0, k * 0.08))
			end
			for _, s in ipairs({ -1, 1 }) do add(V(0.45, 3.2, 0.6), V(s * 1.12, top - 2.4, 0.55), hair) end
		elseif style == "rabo" then
			add(V(0.45, 0.45, 0.45), V(0, top + 0.25, 0.85), accent, NEON, BALL)
			add(V(0.95, 0.95, 0.95), V(0, top + 0.3, 1.15), hair, nil, BALL)
			add(V(0.9, 4.0, 0.72), nil, hair, nil, nil, CFrame.new(0, top - 1.75, 1.5) * CFrame.Angles(-0.1, 0, 0))
			add(V(0.72, 1.0, 0.6), V(0, top - 4.15, 1.72), tip)
		elseif style == "chiquinha" then
			for _, s in ipairs({ -1, 1 }) do
				add(V(0.42, 0.42, 0.42), V(s * 1.12, top - 0.15, 0.4), accent, NEON, BALL)
				add(V(0.85, 0.85, 0.85), V(s * 1.35, top - 0.15, 0.45), hair, nil, BALL)
				add(V(0.75, 3.6, 0.68), nil, hair, nil, nil, CFrame.new(s * 1.5, top - 2.15, 0.5) * CFrame.Angles(0, 0, s * 0.07))
				add(V(0.6, 0.9, 0.56), V(s * 1.62, top - 4.3, 0.5), tip)
			end
		elseif style == "bob" then
			for _, s in ipairs({ -1, 1 }) do add(V(0.4, 1.9, 1.95), V(s * 1.1, HY + 0.05, 0.05), hair) end
			add(V(2.25, 1.9, 0.6), V(0, HY + 0.05, 0.95), hair)
			add(V(2.25, 0.3, 0.62), V(0, HY - 0.85, 0.95), tip)
		elseif style == "coque" then
			for _, s in ipairs({ -1, 1 }) do
				add(V(1.0, 1.0, 1.0), V(s * 0.72, top + 0.4, 0.3), hair, nil, BALL)
				add(V(0.18, 1.1, 1.1), V(s * 0.72, top + 0.4, 0.3), accent, NEON, CYL, CFrame.new(s * 0.72, top + 0.4, 0.3) * CFrame.Angles(0, 0, math.rad(90)))
			end
			add(V(2.1, 2.6, 0.5), V(0, top - 1.3, 1.05), hair)
		elseif style == "espetado" then
			for k = -2, 2 do
				add(V(0.5, 1.0, 0.5), nil, hair, nil, nil, CFrame.new(k * 0.42, top + 0.35, 0.1) * CFrame.Angles(0, 0, -k * 0.25))
			end
			add(V(2.1, 1.4, 0.5), V(0, HY + 0.3, 1.0), hair)
		end
		-- star hair clips with a little chain
		star(0.3, 0.85, top - 0.25, -0.88, rgb(235, 240, 255))
		star(0.22, 0.55, top + 0.05, -0.9, accent)
		for k = 1, 3 do add(V(0.09, 0.09, 0.09), V(0.95 - k * 0.12, top - 0.35 - k * 0.12, -0.95), SILVER, METAL, BALL) end
		-- the prop in the hand
		local hx, hy, hz = -1.28, 3.25, -0.45
		local a = d.arma
		if a == "mic" then
			add(V(1.1, 0.25, 0.25), nil, rgb(40, 40, 46), nil, CYL, CFrame.new(hx, hy + 0.5, hz) * CFrame.Angles(0, 0, math.rad(90)))
			add(V(0.5, 0.5, 0.5), V(hx, hy + 1.1, hz), accent, NEON, BALL)
		elseif a == "leque" then
			add(V(0.1, 1.8, 1.8), V(hx - 0.1, hy + 0.9, hz), accent, NEON, CYL, nil, { Transparency = 0.15 })
		elseif a == "espada" then
			add(V(0.25, 0.8, 0.25), V(hx, hy, hz), rgb(40, 40, 46))
			add(V(0.9, 0.2, 0.3), V(hx, hy + 0.45, hz), rgb(200, 180, 80), METAL)
			add(V(0.2, 3.2, 0.45), V(hx, hy + 2.1, hz), accent, NEON)
		elseif a == "fita" then
			add(V(0.15, 1.2, 0.15), V(hx, hy + 0.4, hz), rgb(240, 240, 240))
			for k = 0, 4 do add(V(0.15, 0.6, 0.9), V(hx - 0.2 - k * 0.15, hy + 1.2 + k * 0.4, hz + math.sin(k) * 0.6), accent, NEON) end
		elseif a == "baquetas" then
			for _, s in ipairs({ -0.15, 0.15 }) do add(V(0.15, 1.6, 0.15), V(hx + s, hy + 0.6, hz), rgb(230, 200, 150), Enum.Material.Wood) end
		elseif a == "estrela" then
			add(V(0.18, 1.6, 0.18), V(hx, hy + 0.6, hz), rgb(240, 240, 240))
			star(0.8, hx, hy + 1.6, hz, accent)
		elseif a == "coracao" then
			add(V(0.18, 1.5, 0.18), V(hx, hy + 0.6, hz), rgb(255, 255, 255))
			for _, s in ipairs({ -0.22, 0.22 }) do add(V(0.6, 0.6, 0.25), V(hx + s, hy + 1.6, hz), accent, NEON, BALL) end
		elseif a == "cajado" then
			add(V(0.22, 4, 0.22), V(hx, hy + 1, hz), rgb(240, 230, 210), METAL)
			add(V(0.8, 0.8, 0.8), V(hx, hy + 3.2, hz), accent, NEON, BALL)
		elseif a == "lanca" then
			add(V(0.2, 4.4, 0.2), V(hx, hy + 1.2, hz), rgb(30, 30, 30), METAL)
			add(V(0.35, 1.1, 0.35), nil, accent, NEON, nil, CFrame.new(hx, hy + 3.8, hz) * CFrame.Angles(0, math.rad(45), 0))
		elseif a == "guitarra" then
			add(V(0.4, 1.4, 1.1), V(-0.2, 4.3, -0.8), accent, NEON)
			add(V(0.2, 1.6, 0.25), V(-0.2, 5.5, -0.8), rgb(40, 40, 46))
		elseif a == "escudo" then
			add(V(0.25, 1.6, 1.6), nil, accent, NEON, CYL, CFrame.new(hx - 0.1, hy + 0.6, hz) * CFrame.Angles(0, math.rad(90), 0))
		end
		-- crown, halo and wings of the higher rarities
		if d.coroa then
			for k = -2, 2 do add(V(0.3, 0.6, 0.3), V(k * 0.35, top + 0.55, -0.3), rgb(255, 210, 60), NEON) end
			add(V(1.9, 0.25, 0.4), V(0, top + 0.3, -0.3), rgb(255, 210, 60), METAL)
		end
		if d.aureola then
			add(V(0.2, 2.2, 2.2), nil, rgb(255, 245, 190), NEON, CYL, CFrame.new(0, top + 1.0, 0.2) * CFrame.Angles(0, 0, math.rad(90)), { Transparency = 0.2 })
		end
		if d.asas then
			for _, s in ipairs({ -1, 1 }) do
				add(V(0.2, 2.8, 1.8), nil, rgb(255, 255, 255), NEON, nil, CFrame.new(s * 1.35, 5.3, 1.2) * CFrame.Angles(0, s * 0.6, s * 0.3), { Transparency = 0.25 })
			end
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
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") and p ~= root and p.Color == outfit then p:SetAttribute("Roupa", true) end
		end
	end
	root.PivotOffset = CFrame.new(0, -4.2, 0)
	m:SetAttribute("Idol", id)
	m:SetAttribute("Mutacao", mutacao.id)
	return m
end


return M
