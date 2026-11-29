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
	local hair, outfit, accent = d.cores[1], d.cores[2], d.cores[3]
	if mutacao.cor then
		-- golden / diamond idols: the outfit takes the mutation colour
		outfit = mutacao.cor
	end
	local skin = ({ rgb(255, 224, 196), rgb(246, 206, 170), rgb(222, 178, 140) })[(d.ordem % 3) + 1]
	local m = Instance.new("Model")
	m.Name = d.nome
	local root = Instance.new("Part")
	root.Name = "Raiz"
	root.Size = Vector3.new(3, 6.6, 2)
	root.CFrame = CFrame.new(0, 3.3, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = opts.consulta == true
	root.CanTouch = false
	root.Parent = m
	m.PrimaryPart = root
	local function add(size, pos, col, mat, shape, extra)
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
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
	local V = Vector3.new
	local BALL = Enum.PartType.Ball
	local CYL = Enum.PartType.Cylinder
	local NEON = Enum.Material.Neon
	if d.demonio then
		-- a round neon demon with horns, eyes and little arms
		add(V(3.4, 3.4, 3.4), V(0, 2, 0), outfit, NEON, BALL, { Transparency = 0.15 })
		add(V(3.8, 3.8, 3.8), V(0, 2, 0), hair, Enum.Material.Glass, BALL, { Transparency = 0.6 })
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.5, 1.6, 0.5), V(s * 1.1, 4, 0), accent, NEON, nil, { CFrame = CFrame.new(s * 1.1, 4, 0) * CFrame.Angles(0, 0, -s * 0.4) })
			add(V(0.7, 0.7, 0.3), V(s * 0.6, 2.4, -1.65), rgb(255, 255, 255), NEON)
			add(V(0.3, 0.3, 0.2), V(s * 0.6, 2.35, -1.82), rgb(20, 20, 20))
			add(V(1.2, 0.5, 0.5), V(s * 1.9, 1.7, 0), hair, nil, nil)
		end
		add(V(1.2, 0.25, 0.2), V(0, 1.4, -1.7), rgb(255, 255, 255), NEON)
	else
		-- legs, skirt/shorts, torso, arms
		for _, s in ipairs({ -0.45, 0.45 }) do
			add(V(0.7, 2.2, 0.7), V(s, 1.25, 0), skin)
			add(V(0.85, 0.9, 1.1), V(s, 0.45, -0.1), accent) -- boots
		end
		add(V(2.3, 0.9, 1.5), V(0, 2.6, 0), outfit, Enum.Material.Fabric)
		add(V(1.9, 1.8, 1.1), V(0, 3.6, 0), outfit, Enum.Material.Fabric)
		add(V(2, 0.3, 1.15), V(0, 3.1, 0), accent, NEON) -- glowing belt
		for _, s in ipairs({ -1, 1 }) do
			add(V(0.55, 1.7, 0.55), V(s * 1.2, 3.55, 0), skin)
			add(V(0.62, 0.6, 0.62), V(s * 1.2, 4.2, 0), outfit, Enum.Material.Fabric) -- sleeves
		end
		-- head and face
		add(V(1.9, 1.9, 1.9), V(0, 5.4, 0), skin)
		for _, s in ipairs({ -0.42, 0.42 }) do
			add(V(0.32, 0.45, 0.1), V(s, 5.45, -0.96), rgb(30, 30, 40))
			add(V(0.12, 0.12, 0.1), V(s + 0.06, 5.55, -1), rgb(255, 255, 255), NEON)
			add(V(0.35, 0.15, 0.08), V(s * 1.35, 5.1, -0.96), rgb(255, 150, 170))
		end
		add(V(0.4, 0.1, 0.08), V(0, 4.9, -0.96), rgb(200, 60, 80))
		-- hair
		local style = d.cabelo or "bob"
		add(V(2.1, 0.7, 2.1), V(0, 6.45, 0.05), hair) -- top
		add(V(2.1, 0.5, 0.35), V(0, 6.05, -0.95), hair) -- bangs
		if style == "bob" then
			add(V(2.2, 1.6, 0.6), V(0, 5.5, 0.85), hair)
			for _, s in ipairs({ -1, 1 }) do add(V(0.35, 1.6, 2.1), V(s * 1.05, 5.5, 0.05), hair) end
		elseif style == "chiquinha" then
			add(V(2.1, 1.4, 0.5), V(0, 5.6, 0.85), hair)
			for _, s in ipairs({ -1, 1 }) do
				add(V(1.1, 1.1, 1.1), V(s * 1.45, 6.1, 0.3), hair, nil, BALL)
				add(V(0.7, 2.2, 0.7), V(s * 1.6, 4.9, 0.4), hair)
				add(V(0.5, 0.5, 0.5), V(s * 1.15, 6.4, 0.3), accent, NEON, BALL)
			end
		elseif style == "rabo" then
			add(V(2.1, 1.4, 0.5), V(0, 5.6, 0.85), hair)
			add(V(0.9, 0.9, 0.9), V(0, 6.2, 1.3), hair, nil, BALL)
			add(V(0.8, 2.6, 0.6), V(0, 4.9, 1.55), hair)
			add(V(0.45, 0.45, 0.45), V(0, 6.2, 1.05), accent, NEON, BALL)
		elseif style == "longo" then
			add(V(2.2, 3.6, 0.6), V(0, 4.7, 0.9), hair)
			for _, s in ipairs({ -1, 1 }) do add(V(0.35, 2.6, 1.6), V(s * 1.05, 5.0, 0.3), hair) end
		elseif style == "coque" then
			add(V(2.1, 1.3, 0.5), V(0, 5.7, 0.85), hair)
			add(V(1.3, 1.3, 1.3), V(0, 7.2, 0.3), hair, nil, BALL)
			add(V(1.5, 0.3, 0.3), V(0, 7.2, 0.3), accent, NEON)
		elseif style == "espetado" then
			for k = -2, 2 do
				add(V(0.5, 1.1, 0.5), V(k * 0.42, 7, 0.1), hair, nil, nil, { CFrame = CFrame.new(k * 0.42, 6.9, 0.1) * CFrame.Angles(0, 0, -k * 0.25) })
			end
			add(V(2.1, 1.2, 0.5), V(0, 5.8, 0.85), hair)
		end
		-- the weapon / prop in the right hand
		local hx, hy, hz = -1.25, 2.7, -0.5
		local a = d.arma
		if a == "mic" then
			add(V(1.1, 0.25, 0.25), V(hx, hy + 0.5, hz), rgb(40, 40, 46), nil, CYL, { CFrame = CFrame.new(hx, hy + 0.5, hz) * CFrame.Angles(0, 0, math.rad(90)) })
			add(V(0.5, 0.5, 0.5), V(hx, hy + 1.1, hz), accent, NEON, BALL)
		elseif a == "leque" then
			add(V(0.1, 1.8, 1.8), V(hx - 0.1, hy + 0.9, hz), accent, NEON, CYL, { Transparency = 0.15 })
		elseif a == "espada" then
			add(V(0.25, 0.8, 0.25), V(hx, hy, hz), rgb(40, 40, 46))
			add(V(0.9, 0.2, 0.3), V(hx, hy + 0.45, hz), rgb(200, 180, 80), Enum.Material.Metal)
			add(V(0.2, 3.2, 0.45), V(hx, hy + 2.1, hz), accent, NEON)
		elseif a == "fita" then
			add(V(0.15, 1.2, 0.15), V(hx, hy + 0.4, hz), rgb(240, 240, 240))
			for k = 0, 4 do add(V(0.15, 0.6, 0.9), V(hx - 0.2 - k * 0.15, hy + 1.2 + k * 0.4, hz + math.sin(k) * 0.6), accent, NEON) end
		elseif a == "baquetas" then
			for _, s in ipairs({ -0.15, 0.15 }) do add(V(0.15, 1.6, 0.15), V(hx + s, hy + 0.6, hz), rgb(230, 200, 150), Enum.Material.Wood) end
		elseif a == "estrela" then
			add(V(0.18, 1.6, 0.18), V(hx, hy + 0.6, hz), rgb(240, 240, 240))
			add(V(0.9, 0.9, 0.25), V(hx, hy + 1.6, hz), accent, NEON, nil, { CFrame = CFrame.new(hx, hy + 1.6, hz) * CFrame.Angles(0, 0, math.rad(45)) })
			add(V(0.9, 0.9, 0.25), V(hx, hy + 1.6, hz), accent, NEON)
		elseif a == "coracao" then
			add(V(0.18, 1.5, 0.18), V(hx, hy + 0.6, hz), rgb(255, 255, 255))
			for _, s in ipairs({ -0.22, 0.22 }) do add(V(0.6, 0.6, 0.25), V(hx + s, hy + 1.6, hz), accent, NEON, BALL) end
		elseif a == "cajado" then
			add(V(0.22, 4, 0.22), V(hx, hy + 1, hz), rgb(240, 230, 210), Enum.Material.Metal)
			add(V(0.8, 0.8, 0.8), V(hx, hy + 3.2, hz), accent, NEON, BALL)
		elseif a == "lanca" then
			add(V(0.2, 4.4, 0.2), V(hx, hy + 1.2, hz), rgb(30, 30, 30), Enum.Material.Metal)
			add(V(0.35, 1.1, 0.35), V(hx, hy + 3.8, hz), accent, NEON, nil, { CFrame = CFrame.new(hx, hy + 3.8, hz) * CFrame.Angles(0, math.rad(45), 0) })
		elseif a == "guitarra" then
			add(V(0.4, 1.4, 1.1), V(-0.2, 3.4, -0.75), accent, NEON)
			add(V(0.2, 1.6, 0.25), V(-0.2, 4.6, -0.75), rgb(40, 40, 46))
		elseif a == "escudo" then
			add(V(0.25, 1.6, 1.6), V(hx - 0.1, hy + 0.6, hz), accent, NEON, CYL, { CFrame = CFrame.new(hx - 0.1, hy + 0.6, hz) * CFrame.Angles(0, math.rad(90), 0) })
		end
		-- crown, halo and wings of the higher rarities
		if d.coroa then
			for k = -2, 2 do add(V(0.3, 0.6, 0.3), V(k * 0.35, 7.1, -0.3), rgb(255, 210, 60), NEON) end
			add(V(1.9, 0.25, 0.4), V(0, 6.85, -0.3), rgb(255, 210, 60), Enum.Material.Metal)
		end
		if d.aureola then
			add(V(0.2, 2.2, 2.2), V(0, 7.6, 0.2), rgb(255, 245, 190), NEON, CYL, { CFrame = CFrame.new(0, 7.6, 0.2) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.2 })
		end
		if d.asas then
			for _, s in ipairs({ -1, 1 }) do
				add(V(0.2, 2.6, 1.6), V(s * 1.1, 4.4, 1.2), rgb(255, 255, 255), NEON, nil, { CFrame = CFrame.new(s * 1.3, 4.4, 1.1) * CFrame.Angles(0, s * 0.6, s * 0.3), Transparency = 0.25 })
			end
		end
	end
	-- aura of the rare ones / mutations (sparkles), a light
	if (d.aura or mutacao.id ~= "") and not opts.semEfeitos then
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, 0, 0)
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
		-- rainbow idols: the client cycles the colour of the outfit parts
		m:SetAttribute("ArcoIris", true)
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") and p ~= root and p.Color == outfit then p:SetAttribute("Roupa", true) end
		end
	end
	-- the pivot is between the feet
	root.PivotOffset = CFrame.new(0, -3.3, 0)
	m:SetAttribute("Idol", id)
	m:SetAttribute("Mutacao", mutacao.id)
	return m
end

return M
