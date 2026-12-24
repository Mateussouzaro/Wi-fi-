-- Wild Waters: vegetação e rochas da Região 1 (Rio Esmeralda). Story: WILD-AMBIENTE (antes WILD-FATIA, só Parts).
-- Malhas 3D (tools/modelagem/vegetacao_param.py) em 3 pacotes enviados pela Open Cloud (Ids.modelos.veg_arvores,
-- veg_rochas, veg_margem; InsertService:LoadAsset). Cada MeshPart vira um molde com CollisionFidelity escolhida
-- (AssetService:CreateMeshPartAsync: Box para plantas, Hull para pedras/tronco caído) e é clonado com escala, giro,
-- inclinação e tinta (TextureID alternativo, Ids.imagens.veg_<espécie>_b) variados. Distribuição em bosques (aglomerados)
-- com densidade maior perto das margens e menor nos morros; nada em grade. Árvores: malha sem colisão + cilindro
-- invisível no tronco. Grama, juncos, samambaias e ninféias: CanCollide/CanQuery/CanTouch desligados, sem sombra.
-- Se um pacote não carregar (id 0, erro, malha faltando), cada item daquele pacote usa a reserva de Parts (as árvores
-- e pedras antigas). Posições determinísticas (Config.MUNDO.SEMENTE). Pastas planas de Parts ancoradas (streaming).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local TL = require(RS.Shared.TerrenoLago)
local Ids = require(RS.Shared.Ids)
local V, M, A = Config.VEGETACAO, Config.MUNDO, Config.AGUA
local Vegetacao = {}

--- Ajustes do ambiente (orçamento para celular: ver MAX_INSTANCIAS / MAX_TRIS e o log do servidor).
Vegetacao.AJUSTES = {
	PACOTES = { "veg_arvores", "veg_rochas", "veg_margem" },
	-- WILD-REGIAO1-FIX: floresta de abetos mais densa nas duas margens, bétulas na beira, mais juncos/ninféias/samambaias
	ARVORES = 140, BOSQUES = 22, PEDRAS = 78, FALESIAS = 5, JUNCOS = 88, GRAMA = 240, SAMAMBAIAS = 110, NINFEIAS = 32,
	TRONCOS = 6,
	DIST_MIN = { abeto = 8, betula = 7, amieiro = 11 },
	ESCALA = { abeto = { 0.5, 1.2 }, betula = { 0.7, 1.05 }, amieiro = { 0.7, 1.0 }, pedra = { 0.55, 1.45 },
		falesia = { 0.8, 1.25 }, grama = { 0.8, 1.45 }, junco = { 0.8, 1.25 }, samambaia = { 0.7, 1.3 }, ninfeia = { 0.75, 1.2 },
		tronco = { 0.75, 1.15 } },
	VARIANTES = { abeto = { "Abeto1", "Abeto2", "Abeto3" }, betula = { "Betula1", "Betula2" },
		amieiro = { "Amieiro1", "Amieiro2", "Amieiro3" }, pedra = { "Pedra1", "Pedra1", "Pedra4", "Pedra2", "Pedra5", "Pedra3" },
		falesia = { "Falesia1", "Falesia2" }, grama = { "Grama1", "Grama1", "Grama2" }, junco = { "Junco1" },
		samambaia = { "Samambaia1", "Samambaia2" }, ninfeia = { "Ninfeia1", "Ninfeia2", "Ninfeia2" }, tronco = { "Tronco1" } },
	TINTA_ALT = 0.35, -- fração das árvores com o atlas tingido
	MARGEM_DENSA = 95, -- studs da margem com mais árvores
	BEIRA_BETULA = 16, -- até aqui da água: bétulas e amieiros; depois a floresta é de abetos
	RAIO_CHAO = { cima = 24, desce = 70 }, -- raycast no Terrain: começa acima do relevo puro e desce até achar o chão
	-- WILD-REGIAO2: mapa inteiro (rio + lago) <= ~800k tris e ~2000 instâncias. O Rio Esmeralda perdeu 20 árvores (as
	-- longe da água: LONGE studs da margem só passam com chance LONGE_CHANCE) para pagar o lago.
	MAX_INSTANCIAS = 2000, MAX_TRIS = 800000, LONGE = 90, LONGE_CHANCE = 0.45, X_RIO = 300,
	LAGO = { ARVORES = 66, ILHA_FRACAO = 0.4, JUNCOS = 46, NINFEIAS = 40, PEDRAS = 34, GRAMA = 90, MARGEM_MAX = 70, SEMENTE = 2207 },
}
local AJ = Vegetacao.AJUSTES
local COLIDE = { pedra = true, falesia = true, tronco = true } -- a malha colide (Hull)
local SEM_SOMBRA = { grama = true, ninfeia = true, samambaia = true }

--- Injetáveis (testes): id do pacote, LoadAsset, molde com fidelidade de colisão.
Vegetacao.idDe = function(pacote) return (Ids.modelos or {})[pacote] or 0 end
Vegetacao.carregar = function(id) return game:GetService("InsertService"):LoadAsset(id) end
Vegetacao.criarMalha = function(mp, hull)
	local fid = hull and Enum.CollisionFidelity.Hull or Enum.CollisionFidelity.Box
	local novo = game:GetService("AssetService"):CreateMeshPartAsync(mp.MeshContent, { CollisionFidelity = fid })
	novo.TextureID = mp.TextureID
	return novo
end

local function catalogo()
	local mods = script and script.Parent
	local m = mods and mods:FindFirstChild("VegetacaoCatalogo")
	if not m then return {} end
	local ok, c = pcall(require, m)
	return ok and c or {}
end

--- Moldes { nome = MeshPart } e origem por pacote ("malha" | "sem_id" | "erro: ..." | "faltam N").
function Vegetacao.moldes(cat)
	local moldes, origem = {}, {}
	for _, pacote in ipairs(AJ.PACOTES) do
		local id = Vegetacao.idDe(pacote)
		if id == 0 then
			origem[pacote] = "sem_id"
		else
			local ok, mod = pcall(Vegetacao.carregar, id)
			if not ok or not mod then
				origem[pacote] = "erro: " .. tostring(mod)
				warn("[Vegetacao] LoadAsset(" .. tostring(id) .. ") falhou: " .. tostring(mod))
			else
				local faltam = 0
				local achou = {}
				for _, d in ipairs(mod:GetDescendants()) do
					if d:IsA("MeshPart") then achou[d.Name] = d end
				end
				for nome, info in pairs(cat) do
					if info.pacote == pacote then
						local mp = achou[nome]
						if mp then
							local okM, t = pcall(Vegetacao.criarMalha, mp, COLIDE[info.tipo] == true)
							if not okM or not t then
								warn("[Vegetacao] CreateMeshPartAsync(" .. nome .. "): " .. tostring(t) .. " (usa o clone)")
								t = mp:Clone()
							end
							t.Name = nome
							moldes[nome] = t
						else
							faltam += 1
						end
					end
				end
				origem[pacote] = faltam == 0 and "malha" or ("faltam " .. faltam)
			end
		end
	end
	return moldes, origem
end

-- ------------------------------------------------------------------ reserva de Parts (WILD-FATIA) --------------
local FOLHAS = { Color3.fromRGB(62, 88, 40), Color3.fromRGB(78, 104, 46), Color3.fromRGB(52, 76, 36), Color3.fromRGB(92, 110, 52) }
local PINHO = { Color3.fromRGB(38, 64, 42), Color3.fromRGB(46, 72, 46), Color3.fromRGB(34, 56, 38) }
local CASCA = { Color3.fromRGB(86, 66, 50), Color3.fromRGB(70, 56, 46), Color3.fromRGB(98, 80, 62) }

local function parte(pai, nome, tam, cf, cor, material, colide, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = material
	p.CanCollide = colide == true
	p.CanQuery = colide == true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if forma then p.Shape = forma end
	p.Parent = pai
	return p
end
local function vertical(cf) return cf * CFrame.Angles(0, 0, math.pi / 2) end -- Cylinder: eixo X -> Y

local RESERVA = {}
function RESERVA.arvore(pai, rng, x, h, z)
	local m = Instance.new("Model")
	m.Name = "Arvore"
	local alt = rng:NextNumber(10, 17)
	local r = rng:NextNumber(0.55, 0.95)
	parte(m, "Tronco", Vector3.new(alt, r * 2, r * 2), vertical(CFrame.new(x, h + alt / 2 - 0.6, z)), CASCA[rng:NextInteger(1, #CASCA)],
		Enum.Material.Wood, true, Enum.PartType.Cylinder)
	local nb = rng:NextInteger(4, 6)
	local cor = FOLHAS[rng:NextInteger(1, #FOLHAS)]
	for i = 1, nb do
		local a = i / nb * math.pi * 2 + rng:NextNumber(0, 1)
		local d = i == 1 and 0 or rng:NextNumber(1.5, 3.4)
		local s = rng:NextNumber(6.5, 10.5) * (i == 1 and 1.2 or 1)
		parte(m, "Copa", Vector3.new(s, s, s), CFrame.new(x + math.cos(a) * d, h + alt + rng:NextNumber(-2, 1.5), z + math.sin(a) * d),
			cor, Enum.Material.LeafyGrass, false, Enum.PartType.Ball)
	end
	m.Parent = pai
end
function RESERVA.pinheiro(pai, rng, x, h, z)
	local m = Instance.new("Model")
	m.Name = "Pinheiro"
	local alt = rng:NextNumber(14, 24)
	parte(m, "Tronco", Vector3.new(alt, 1.2, 1.2), vertical(CFrame.new(x, h + alt / 2 - 0.6, z)), CASCA[2], Enum.Material.Wood, true, Enum.PartType.Cylinder)
	local cor = PINHO[rng:NextInteger(1, #PINHO)]
	for i = 1, 5 do
		local t = (i - 1) / 4
		local raio = (1 - t) * rng:NextNumber(4.2, 5.4) + 1
		parte(m, "Galhos", Vector3.new(2.6 - t, raio * 2, raio * 2), vertical(CFrame.new(x, h + 3.5 + t * (alt - 3.5), z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)),
			cor, Enum.Material.LeafyGrass, false, Enum.PartType.Cylinder)
	end
	m.Parent = pai
end
function RESERVA.pedra(pai, rng, x, h, z, s)
	local cinza = rng:NextNumber(0.36, 0.5)
	s = 2.4 * s
	parte(pai, "Pedra", Vector3.new(s * rng:NextNumber(1, 1.6), s * 0.7, s), CFrame.new(x, h + s * 0.1, z) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4)),
		Color3.new(cinza, cinza * 0.98, cinza * 0.92), Enum.Material.Slate, true)
end
function RESERVA.junco(pai, rng, x, h, z)
	local m = Instance.new("Model")
	m.Name = "Juncos"
	for i = 1, 5 do
		local a = rng:NextNumber(3.2, 5.6)
		local base = CFrame.new(x + rng:NextNumber(-1.3, 1.3), math.max(h, A.NIVEL - 1.2) + a / 2 - 0.3, z + rng:NextNumber(-1.3, 1.3))
			* CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15))
		parte(m, "Haste", Vector3.new(0.16, a, 0.16), base, Color3.fromRGB(118, 128, 66), Enum.Material.Grass, false)
		if i <= 2 then
			parte(m, "Taboa", Vector3.new(0.34, 0.9, 0.34), base * CFrame.new(0, a / 2 - 0.3, 0), Color3.fromRGB(92, 62, 40), Enum.Material.Fabric, false)
		end
	end
	m.Parent = pai
end
function RESERVA.ninfeia(pai, rng, x, agua, z)
	local d = rng:NextNumber(1.8, 3)
	parte(pai, "Ninfeia", Vector3.new(0.08, d, d), vertical(CFrame.new(x, agua + 0.05, z)), Color3.fromRGB(70, 108, 50), Enum.Material.Grass, false, Enum.PartType.Cylinder)
end
function RESERVA.arbusto(pai, rng, x, h, z)
	local s = rng:NextNumber(1.6, 2.8)
	parte(pai, "Folhas", Vector3.new(s, s * 0.7, s), CFrame.new(x, h + s * 0.2, z), FOLHAS[rng:NextInteger(1, #FOLHAS)], Enum.Material.LeafyGrass, false, Enum.PartType.Ball)
end

-- ------------------------------------------------------------------ terreno ------------------------------------
--- declive (studs/stud) do relevo em (x, z)
function Vegetacao.declive(x, z)
	local hx1 = Terreno.coluna(x + 2, z)
	local hx0 = Terreno.coluna(x - 2, z)
	local hz1 = Terreno.coluna(x, z + 2)
	local hz0 = Terreno.coluna(x, z - 2)
	return math.sqrt(((hx1 - hx0) / 4) ^ 2 + ((hz1 - hz0) / 4) ^ 2)
end

local function longeDaDoca(x, z)
	local D = Config.DOCA
	local zd = Terreno.margemNorte(D.X)
	return (x - D.X) ^ 2 + (z - zd) ^ 2 > V.LIVRE_DOCA ^ 2
end

--- Lugar em terra firme para planta: -> h ou nil
function Vegetacao.lugarSeco(x, z, maxDeclive)
	local h, mat, agua = Terreno.coluna(x, z)
	if agua or not (mat == "Grass" or mat == "LeafyGrass" or mat == "Ground") then return nil end
	if h < A.NIVEL + 1 or not longeDaDoca(x, z) then return nil end
	if Vegetacao.declive(x, z) > (maxDeclive or V.MAX_DECLIVE) then return nil end
	return h
end

--- altura de apoio de uma peça larga: o ponto mais baixo do chão sob a pegada (nada fica no ar na encosta)
function Vegetacao.apoio(x, z, raio)
	local h = Terreno.coluna(x, z)
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, -0.7 }, { 0.7, -0.7 }, { -0.7, 0.7 } }) do
		h = math.min(h, (Terreno.coluna(x + d[1] * raio, z + d[2] * raio)))
	end
	return h
end

--- distância (studs) da margem do rio (negativa dentro d'água)
function Vegetacao.distMargem(x, z) return math.abs(z - Terreno.centro(x)) - Terreno.largura(x) / 2 end

--- WILD-REGIAO1-FIX: chão real (raycast só no Terrain, ignorando a água) em (x, z) a partir da altura pura h.
--- -> y, normal (ou h, nil quando não há terreno escrito: testes/mock). Nada flutua nem afunda no voxel.
local paramsChao
function Vegetacao.chao(x, z, h)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then return h, nil end
	if not paramsChao then
		paramsChao = RaycastParams.new()
		paramsChao.FilterType = Enum.RaycastFilterType.Include
		paramsChao.FilterDescendantsInstances = { terrain }
		paramsChao.IgnoreWater = true
	end
	local RC = AJ.RAIO_CHAO
	local hit = workspace:Raycast(Vector3.new(x, h + RC.cima, z), Vector3.new(0, -RC.desce, 0), paramsChao)
	if hit and hit.Instance == terrain and hit.Normal then return hit.Position.Y, hit.Normal end
	return h, nil
end

--- giro que inclina o eixo Y para a normal do chão (fator 0..1)
local function alinhar(n, fator)
	if not n or fator <= 0 then return CFrame.new() end
	local eixo = Vector3.new(0, 1, 0):Cross(n)
	if eixo.Magnitude < 1e-3 then return CFrame.new() end
	return CFrame.fromAxisAngle(eixo.Unit, math.acos(math.clamp(n.Y, -1, 1)) * fator)
end

-- ------------------------------------------------------------------ montagem -----------------------------------
--- Monta tudo em pai (Folder "Vegetacao"). area = { x0, x1, z0, z1 } (padrão: moldura). espera entre lotes.
--- -> { arvores, pinheiros, pedras, falesias, juncos, grama, samambaias, ninfeias, troncos, arbustos, malhas, reserva,
---      partes, instancias, tris, origem = { pacote = motivo }, especies = { abeto, betula, amieiro } }
function Vegetacao.construir(pai, area, espera)
	local areaLago = area or { AJ.X_RIO, (M.MOLDURA.X1 or M.MOLDURA.X) - 20, -M.MOLDURA.Z + 20, M.MOLDURA.Z - 20 }
	area = area or { -M.MOLDURA.X + 20, AJ.X_RIO, -M.MOLDURA.Z + 20, M.MOLDURA.Z - 20 }
	local rng = Random.new(M.SEMENTE)
	local cat = catalogo()
	local moldes, origem = Vegetacao.moldes(cat)
	local f = Instance.new("Folder")
	f.Name = "Vegetacao"
	local pastas = {}
	for _, n in ipairs({ "Arvores", "Colisores", "Rochas", "Margem", "Reserva" }) do
		local p = Instance.new("Folder")
		p.Name = n
		p.Parent = f
		pastas[n] = p
	end
	local r = { arvores = 0, pinheiros = 0, pedras = 0, falesias = 0, juncos = 0, grama = 0, samambaias = 0, ninfeias = 0,
		troncos = 0, arbustos = 0, malhas = 0, reserva = 0, partes = 0, instancias = 0, tris = 0, origem = origem,
		especies = { abeto = 0, betula = 0, amieiro = 0 }, chao = { raycast = 0, puro = 0 } }
	local feitos = 0
	local function pausa()
		feitos += 1
		if espera and feitos % 40 == 0 then espera() end
	end
	local function escolher(lista) return lista[rng:NextInteger(1, #lista)] end
	local function escala(tipo) local e = AJ.ESCALA[tipo] return rng:NextNumber(e[1], e[2]) end

	--- coloca a malha nome com o ponto de apoio em base. -> MeshPart ou nil (sem molde)
	--- WILD-REGIAO1-FIX: base.Y vem do raycast no Terrain (afunda um pouco na encosta) e plantas/pedras deitam na normal
	local ALINHA = { pedra = 1, falesia = 0.6, tronco = 1, grama = 0.8, samambaia = 0.8, junco = 0.3, arvore = 0 }
	local function malha(nome, base, s, inclina, pasta, naAgua)
		local t, info = moldes[nome], cat[nome]
		if not t or not info then return nil end
		local normal
		if not naAgua then
			local y
			y, normal = Vegetacao.chao(base.X, base.Z, base.Y)
			if normal then
				r.chao.raycast += 1
				local raio = math.min(info.tamanho.X, info.tamanho.Z) * s * (info.tipo == "arvore" and 0.06 or 0.25)
				local declive = math.sqrt(math.max(0, 1 - normal.Y * normal.Y)) / math.max(normal.Y, 0.5)
				-- pedras já vêm afundadas pelo apoio: não sobe nada; o resto assenta no chão real
				y = math.min(y, base.Y + (info.tipo == "pedra" and 0 or 1.5)) - raio * declive - 0.1
				base = Vector3.new(base.X, info.tipo == "pedra" and math.min(base.Y, y) or y, base.Z)
			else
				r.chao.puro += 1
			end
		end
		local p = t:Clone()
		p.Size = info.tamanho * s
		p.CFrame = CFrame.new(base) * alinhar(normal, ALINHA[info.tipo] or 0) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			* (inclina or CFrame.new()) * CFrame.new(info.centro * s)
		p.Anchored = true
		local colide = COLIDE[info.tipo] == true
		p.CanCollide = colide
		p.CanQuery = colide
		p.CanTouch = false
		p.CastShadow = not SEM_SOMBRA[info.tipo]
		if info.especie and rng:NextNumber() < AJ.TINTA_ALT then
			local alt = (Ids.imagens or {})["veg_" .. info.especie .. "_b"] or 0
			if alt ~= 0 then p.TextureID = "rbxassetid://" .. alt end
		end
		p.Parent = pasta
		r.malhas += 1
		r.tris += info.tris
		return p
	end
	local function inclinacao(a) return CFrame.Angles(rng:NextNumber(-a, a), 0, rng:NextNumber(-a, a)) end
	local function sorteio() return rng:NextNumber(area[1], area[2]), rng:NextNumber(area[3], area[4]) end

	-- 1. bosques: centros de aglomerados com espécie dominante (margem: amieiro/bétula; morro: abeto)
	local bosques = {}
	local tent = 0
	while #bosques < AJ.BOSQUES and tent < AJ.BOSQUES * 30 do
		tent += 1
		local x, z = sorteio()
		local h = Vegetacao.lugarSeco(x, z, V.MAX_DECLIVE * 1.3)
		if h then
			local d = Vegetacao.distMargem(x, z)
			local esp = d < 25 and (rng:NextNumber() < 0.5 and "amieiro" or "betula") or (rng:NextNumber() < 0.85 and "abeto" or "betula")
			table.insert(bosques, { x = x, z = z, raio = rng:NextNumber(30, 75), esp = esp })
		end
	end
	local function bosqueEm(x, z)
		local melhor, w = nil, 0
		for _, b in ipairs(bosques) do
			local k = math.exp(-(((x - b.x) ^ 2 + (z - b.z) ^ 2) / b.raio ^ 2))
			if k > w then melhor, w = b, k end
		end
		return melhor, w
	end
	local function densidade(x, z, d)
		local _, w = bosqueEm(x, z)
		local margem = math.clamp(1 - d / AJ.MARGEM_DENSA, 0, 1)
		return math.clamp(0.05 + margem * 0.7 + w * 0.8, 0, 1)
	end

	-- 2. árvores
	local troncos = {}
	local function livre(x, z, dmin)
		for _, t in ipairs(troncos) do
			if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < math.max(dmin, t[3]) ^ 2 then return false end
		end
		return true
	end
	tent = 0
	while r.arvores + r.pinheiros < AJ.ARVORES and tent < AJ.ARVORES * 40 do
		tent += 1
		local x, z = sorteio()
		local h = Vegetacao.lugarSeco(x, z)
		local d = h and Vegetacao.distMargem(x, z)
		if h and d > AJ.LONGE and rng:NextNumber() > AJ.LONGE_CHANCE then h = nil end
		if h and rng:NextNumber() < densidade(x, z, d) then
			local b, w = bosqueEm(x, z)
			local esp
			local u = rng:NextNumber()
			if b and u < w * 0.75 then
				esp = b.esp
			elseif d < AJ.BEIRA_BETULA then
				esp = u < 0.5 and "betula" or (u < 0.75 and "amieiro" or "abeto")
			elseif h > 22 then
				esp = u < 0.9 and "abeto" or "betula"
			else
				esp = u < 0.72 and "abeto" or (u < 0.88 and "betula" or "amieiro")
			end
			if livre(x, z, AJ.DIST_MIN[esp]) then
				table.insert(troncos, { x, z, AJ.DIST_MIN[esp] * 0.6 })
				local nome = escolher(AJ.VARIANTES[esp])
				if esp == "abeto" and (h > 24 or d > 40) and rng:NextNumber() < 0.45 then nome = "Abeto3" end
				local s = escala(esp)
				local p = malha(nome, Vector3.new(x, h, z), s, inclinacao(0.035), pastas.Arvores)
				if p then
					local info = cat[nome]
					local alt = info.alturaTronco * s
					local col = Instance.new("Part")
					col.Name = "ColisorTronco"
					col.Shape = Enum.PartType.Cylinder
					col.Size = Vector3.new(alt, info.raioTronco * 2 * s, info.raioTronco * 2 * s)
					col.CFrame = vertical(CFrame.new(x, p.Position.Y - info.centro.Y * s + alt / 2 - 0.5, z))
					col.Anchored = true
					col.Transparency = 1
					col.CanCollide = true
					col.CanQuery = false
					col.CanTouch = false
					col.CastShadow = false
					col.Parent = pastas.Colisores
					r.especies[esp] = r.especies[esp] + 1
				else
					r.reserva += 1
					if esp == "abeto" then RESERVA.pinheiro(pastas.Reserva, rng, x, h, z) else RESERVA.arvore(pastas.Reserva, rng, x, h, z) end
				end
				if esp == "abeto" then r.pinheiros = r.pinheiros + 1 else r.arvores = r.arvores + 1 end
				-- sub-bosque: samambaias na sombra da árvore
				if r.samambaias < AJ.SAMAMBAIAS and rng:NextNumber() < 0.5 then
					for _ = 1, rng:NextInteger(1, 3) do
						local a, rr = rng:NextNumber(0, math.pi * 2), rng:NextNumber(2.5, 7)
						local fx, fz = x + math.cos(a) * rr, z + math.sin(a) * rr
						local fh = Vegetacao.lugarSeco(fx, fz, V.MAX_DECLIVE * 1.4)
						if fh and r.samambaias < AJ.SAMAMBAIAS then
							if not malha(escolher(AJ.VARIANTES.samambaia), Vector3.new(fx, fh, fz), escala("samambaia"), inclinacao(0.08), pastas.Margem) then
								RESERVA.arbusto(pastas.Reserva, rng, fx, fh, fz)
								r.reserva += 1
							end
							r.samambaias += 1
						end
					end
				end
				pausa()
			end
		end
	end

	-- 3. tufos de grama em touceiras: muitas na beira, menos no aberto
	tent = 0
	while r.grama < AJ.GRAMA and tent < AJ.GRAMA * 12 do
		tent += 1
		local x, z = sorteio()
		local h = Vegetacao.lugarSeco(x, z, V.MAX_DECLIVE * 1.5)
		if h and rng:NextNumber() < 0.15 + 0.85 * math.clamp(1 - Vegetacao.distMargem(x, z) / 45, 0, 1) then
			local seca = rng:NextNumber() < 0.35
			for _ = 1, rng:NextInteger(3, 7) do
				local gx, gz = x + rng:NextNumber(-4.5, 4.5), z + rng:NextNumber(-4.5, 4.5)
				local gh = r.grama < AJ.GRAMA and Vegetacao.lugarSeco(gx, gz, V.MAX_DECLIVE * 1.5)
				if gh then
					if not malha(seca and "Grama2" or escolher(AJ.VARIANTES.grama), Vector3.new(gx, gh, gz), escala("grama"), inclinacao(0.12), pastas.Margem) then
						-- sem grama na reserva (as Parts antigas não tinham)
						r.reserva += 1
					end
					r.grama += 1
				end
			end
			pausa()
		end
	end

	-- 4. juncos (linha d'água) e ninféias (rasos calmos), em grupos
	tent = 0
	while (r.juncos < AJ.JUNCOS or r.ninfeias < AJ.NINFEIAS) and tent < (AJ.JUNCOS + AJ.NINFEIAS) * 40 do
		tent += 1
		local x = rng:NextNumber(math.max(area[1], M.CACHOEIRA.X + 20), area[2])
		local zc, w = Terreno.centro(x), Terreno.largura(x)
		local lado = rng:NextNumber() < 0.5 and -1 or 1
		local z = zc + lado * w / 2 * rng:NextNumber(0.72, 1.25)
		if z >= area[3] and z <= area[4] and longeDaDoca(x, z) then
			local h, _, agua, info = Terreno.coluna(x, z)
			local prof = agua and (agua - h) or -(h - A.NIVEL)
			if r.juncos < AJ.JUNCOS and not info.ladoFora and prof > -1.2 and prof < 1.2 then
				for k = 1, rng:NextInteger(1, 3) do
					local jx, jz = x + (k - 1) * rng:NextNumber(2.5, 4) * lado, z + rng:NextNumber(-1.5, 1.5)
					local jh = Terreno.coluna(jx, jz)
					local base = Vector3.new(jx, math.max(jh, A.NIVEL - 1.2), jz)
					if r.juncos < AJ.JUNCOS then
						if not malha("Junco1", base, escala("junco"), inclinacao(0.06), pastas.Margem) then
							RESERVA.junco(pastas.Reserva, rng, jx, jh, jz)
							r.reserva += 1
						end
						r.juncos += 1
					end
				end
				pausa()
			elseif r.ninfeias < AJ.NINFEIAS and agua and prof > 1 and prof < 4 and not info.ladoFora then
				if not malha(escolher(AJ.VARIANTES.ninfeia), Vector3.new(x, agua, z), escala("ninfeia"), nil, pastas.Margem, true) then
					RESERVA.ninfeia(pastas.Reserva, rng, x, agua, z)
					r.reserva += 1
				end
				r.ninfeias += 1
			end
		end
	end

	-- 5. pedras: margens de fora, rasos, cachoeira; matacões soltos nos morros
	tent = 0
	while r.pedras < AJ.PEDRAS and tent < AJ.PEDRAS * 30 do
		tent += 1
		local x, z, h, ok
		if rng:NextNumber() < 0.75 then
			x = rng:NextNumber(math.max(area[1], M.CACHOEIRA.X - 30), area[2])
			local zc, w = Terreno.centro(x), Terreno.largura(x)
			z = zc + (rng:NextNumber() < 0.5 and -1 or 1) * w / 2 * rng:NextNumber(0.85, 1.6)
			local mat
			h, mat = Terreno.coluna(x, z)
			ok = mat == "Rock" or mat == "Slate" or mat == "Pebble" or math.abs(x - M.CACHOEIRA.X) < 40
		else
			x, z = sorteio()
			h = Vegetacao.lugarSeco(x, z, 1.2)
			ok = h ~= nil and h > 16
		end
		if ok and z >= area[3] and z <= area[4] and longeDaDoca(x, z) then
			for k = 1, rng:NextInteger(1, 3) do
				if r.pedras < AJ.PEDRAS then
					local px, pz = x + (k - 1) * rng:NextNumber(-6, 6), z + (k - 1) * rng:NextNumber(-6, 6)
					local s = escala("pedra") * (k == 1 and 1 or 0.6)
					local nomeP = escolher(AJ.VARIANTES.pedra)
					local tam = cat[nomeP] and cat[nomeP].tamanho or Vector3.new(4, 2, 4)
					local ph = Vegetacao.apoio(px, pz, math.min(tam.X, tam.Z) * s * 0.5) - 0.15 * tam.Y * s
					if not malha(nomeP, Vector3.new(px, ph, pz), s, inclinacao(0.12), pastas.Rochas) then
						RESERVA.pedra(pastas.Reserva, rng, px, ph, pz, s)
						r.reserva += 1
					end
					r.pedras += 1
				end
			end
			pausa()
		end
	end

	-- 6. falésias nas encostas íngremes e troncos caídos na beira
	tent = 0
	while r.falesias < AJ.FALESIAS and tent < 600 do
		tent += 1
		local x, z = sorteio()
		local h, mat, agua = Terreno.coluna(x, z)
		if not agua and h > A.NIVEL + 3 and longeDaDoca(x, z) and Vegetacao.declive(x, z) > 0.75 then
			local sF = escala("falesia")
			if malha(escolher(AJ.VARIANTES.falesia), Vector3.new(x, Vegetacao.apoio(x, z, 10 * sF) - 2.5, z), sF, inclinacao(0.06), pastas.Rochas) then
				r.falesias += 1
			else
				tent = 600 -- sem malha: as falésias não têm reserva
			end
		end
	end
	tent = 0
	while r.troncos < AJ.TRONCOS and tent < 400 do
		tent += 1
		local x, z = sorteio()
		local h = Vegetacao.lugarSeco(x, z, 0.3)
		local d = h and Vegetacao.distMargem(x, z)
		if h and d > 3 and d < 30 then
			if malha("Tronco1", Vector3.new(x, Vegetacao.apoio(x, z, 5) + 0.2, z), escala("tronco"), inclinacao(0.04), pastas.Margem) then
				r.troncos += 1
			else
				tent = 400
			end
		end
	end

	-- 7. WILD-REGIAO2: Lago da Névoa (semente própria; o Rio Esmeralda fica igual): ilhas com floresta, árvores na
	-- beira do lago, juncos e ninféias nas baías rasas, pedras na praia e no pé das falésias, touceiras de grama.
	local LA = AJ.LAGO
	local rngRio = rng
	rng = Random.new(M.SEMENTE + LA.SEMENTE)
	local function lagoLivre(x, z)
		local P, D = TL.DADOS.POUSADA, TL.DADOS.DOCA
		if TL.pousada(x, z) > 0 then return false end
		if x > D.X0 - 4 and x < D.POCO.x1 and z > D.Z - 14 and z < D.POCO.z1 then return false end
		local il = TL.DADOS.ILHAS[1]
		if (x - il.x) ^ 2 + (z - il.z) ^ 2 < (TL.DADOS.CHALE.RAIO + 4) ^ 2 then return false end
		return P ~= nil
	end
	local function sorteioLago() return rng:NextNumber(areaLago[1], areaLago[2]), rng:NextNumber(areaLago[3], areaLago[4]) end
	local nArv, nJ, nN, nP, nG = 0, 0, 0, 0, 0
	tent = 0
	while nArv < LA.ARVORES and tent < LA.ARVORES * 60 do
		tent += 1
		local x, z
		if rng:NextNumber() < LA.ILHA_FRACAO then
			local il = TL.DADOS.ILHAS[rng:NextInteger(1, #TL.DADOS.ILHAS)]
			local a, rr = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * il.r * 0.8
			x, z = il.x + math.cos(a) * rr, il.z + math.sin(a) * rr
		else
			x, z = sorteioLago()
		end
		local h = Vegetacao.lugarSeco(x, z, V.MAX_DECLIVE * 1.2)
		local e = h and TL.distMargem(x, z, Terreno)
		if h and e > 3 and e < LA.MARGEM_MAX and lagoLivre(x, z) and rng:NextNumber() < 1 - e / LA.MARGEM_MAX * 0.6 then
			local u = rng:NextNumber()
			local esp = e < 14 and (u < 0.45 and "betula" or (u < 0.7 and "amieiro" or "abeto")) or (u < 0.8 and "abeto" or "betula")
			if livre(x, z, AJ.DIST_MIN[esp]) then
				table.insert(troncos, { x, z, AJ.DIST_MIN[esp] * 0.6 })
				local nome = escolher(AJ.VARIANTES[esp])
				local s = escala(esp)
				local p = malha(nome, Vector3.new(x, h, z), s, inclinacao(0.035), pastas.Arvores)
				if p then
					local info = cat[nome]
					local alt = info.alturaTronco * s
					local col = Instance.new("Part")
					col.Name = "ColisorTronco"
					col.Shape = Enum.PartType.Cylinder
					col.Size = Vector3.new(alt, info.raioTronco * 2 * s, info.raioTronco * 2 * s)
					col.CFrame = vertical(CFrame.new(x, p.Position.Y - info.centro.Y * s + alt / 2 - 0.5, z))
					col.Anchored, col.Transparency, col.CanCollide, col.CanQuery, col.CanTouch, col.CastShadow = true, 1, true, false, false, false
					col.Parent = pastas.Colisores
					r.especies[esp] = r.especies[esp] + 1
				else
					r.reserva += 1
					RESERVA.pinheiro(pastas.Reserva, rng, x, h, z)
				end
				if esp == "abeto" then r.pinheiros = r.pinheiros + 1 else r.arvores = r.arvores + 1 end
				nArv += 1
				pausa()
			end
		end
	end
	tent = 0
	while (nJ < LA.JUNCOS or nN < LA.NINFEIAS) and tent < 6000 do
		tent += 1
		local b = TL.DADOS.BAIAS[rng:NextInteger(1, #TL.DADOS.BAIAS)]
		local rb = TL.raio(b.ang)
		local a = b.ang + rng:NextNumber(-0.3, 0.3)
		local rr = TL.raio(a) + rng:NextNumber(-b.raio, 6)
		local x, z = TL.DADOS.CENTRO.X + math.cos(a) * rr, TL.DADOS.CENTRO.Z + math.sin(a) * rr
		local h, _, agua = Terreno.coluna(x, z)
		local prof = agua and (agua - h) or -(h - A.NIVEL)
		if rb and lagoLivre(x, z) then
			if nJ < LA.JUNCOS and prof > -1 and prof < 1.2 then
				if not malha("Junco1", Vector3.new(x, math.max(h, A.NIVEL - 1.2), z), escala("junco"), inclinacao(0.06), pastas.Margem) then
					RESERVA.junco(pastas.Reserva, rng, x, h, z)
					r.reserva += 1
				end
				nJ += 1
				r.juncos += 1
			elseif nN < LA.NINFEIAS and agua and prof > 1 and prof < 3.6 then
				if not malha(escolher(AJ.VARIANTES.ninfeia), Vector3.new(x, agua, z), escala("ninfeia"), nil, pastas.Margem, true) then
					RESERVA.ninfeia(pastas.Reserva, rng, x, agua, z)
					r.reserva += 1
				end
				nN += 1
				r.ninfeias += 1
			end
		end
	end
	tent = 0
	while nP < LA.PEDRAS and tent < 3000 do
		tent += 1
		local x, z = sorteioLago()
		local h, mat, agua = Terreno.coluna(x, z)
		local e = TL.distMargem(x, z, Terreno)
		if not agua and e > 0 and e < 30 and (mat == "Pebble" or mat == "Rock" or mat == "Slate") and lagoLivre(x, z) then
			local s = escala("pedra")
			local nomeP = escolher(AJ.VARIANTES.pedra)
			local tam = cat[nomeP] and cat[nomeP].tamanho or Vector3.new(4, 2, 4)
			local ph = Vegetacao.apoio(x, z, math.min(tam.X, tam.Z) * s * 0.5) - 0.15 * tam.Y * s
			if not malha(nomeP, Vector3.new(x, ph, z), s, inclinacao(0.12), pastas.Rochas) then
				RESERVA.pedra(pastas.Reserva, rng, x, ph, z, s)
				r.reserva += 1
			end
			nP += 1
			r.pedras += 1
			pausa()
		end
	end
	tent = 0
	while nG < LA.GRAMA and tent < 3000 do
		tent += 1
		local x, z = sorteioLago()
		local h = Vegetacao.lugarSeco(x, z, V.MAX_DECLIVE * 1.5)
		local e = h and TL.distMargem(x, z, Terreno)
		if h and e < 35 and lagoLivre(x, z) then
			if not malha(escolher(AJ.VARIANTES.grama), Vector3.new(x, h, z), escala("grama"), inclinacao(0.12), pastas.Margem) then r.reserva = r.reserva + 1 end
			nG += 1
			r.grama += 1
		end
	end
	r.lago = { arvores = nArv, juncos = nJ, ninfeias = nN, pedras = nP, grama = nG }
	rng = rngRio

	f.Parent = pai
	for _, d in ipairs(f:GetDescendants()) do
		r.instancias += 1
		if d:IsA("BasePart") then r.partes = r.partes + 1 end
	end
	r.arbustos = r.samambaias
	print(string.format("[Vegetacao] %d instâncias (%d malhas, %d partes), ~%d tris de malha, reserva %d; árvores %d (abeto %d, bétula %d, amieiro %d); chão raycast %d / puro %d",
		r.instancias, r.malhas, r.partes, r.tris, r.reserva, r.arvores + r.pinheiros, r.especies.abeto, r.especies.betula, r.especies.amieiro,
		r.chao.raycast, r.chao.puro))
	print(string.format("[Vegetacao] lago: %d árvores, %d juncos, %d ninféias, %d pedras, %d grama", r.lago.arvores, r.lago.juncos,
		r.lago.ninfeias, r.lago.pedras, r.lago.grama))
	return r
end

return Vegetacao
