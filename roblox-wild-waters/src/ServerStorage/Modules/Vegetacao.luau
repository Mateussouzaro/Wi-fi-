-- Wild Waters: vegetação e rochas da Região 1 (Parts ancoradas, posições determinísticas pela Config.MUNDO.SEMENTE):
-- árvores folhosas e pinheiros nos morros, arbustos, juncos na beira d'água, pedras nas margens rochosas e ninféias nos
-- rasos. Folhagem sem colisão e sem consulta (CanQuery) para não pesar na física. Modelos 3D vêm depois. Story: WILD-FATIA.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local V, M, A = Config.VEGETACAO, Config.MUNDO, Config.AGUA
local Vegetacao = {}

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

local function arvore(pai, rng, x, h, z)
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
		local k = rng:NextNumber(0.9, 1.08)
		parte(m, "Copa", Vector3.new(s, s, s), CFrame.new(x + math.cos(a) * d, h + alt + rng:NextNumber(-2, 1.5) - (i == 1 and -1 or 0), z + math.sin(a) * d),
			Color3.new(math.min(1, cor.R * k), math.min(1, cor.G * k), math.min(1, cor.B * k)), Enum.Material.LeafyGrass, false, Enum.PartType.Ball)
	end
	m.Parent = pai
	return m
end

local function pinheiro(pai, rng, x, h, z)
	local m = Instance.new("Model")
	m.Name = "Pinheiro"
	local alt = rng:NextNumber(14, 24)
	parte(m, "Tronco", Vector3.new(alt, 1.2, 1.2), vertical(CFrame.new(x, h + alt / 2 - 0.6, z)), CASCA[2], Enum.Material.Wood, true, Enum.PartType.Cylinder)
	local cor = PINHO[rng:NextInteger(1, #PINHO)]
	local niveis = 5
	for i = 1, niveis do
		local t = (i - 1) / (niveis - 1)
		local raio = (1 - t) * rng:NextNumber(4.2, 5.4) + 1
		local y = h + 3.5 + t * (alt - 3.5)
		parte(m, "Galhos", Vector3.new(2.6 - t, raio * 2, raio * 2), vertical(CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)),
			cor, Enum.Material.LeafyGrass, false, Enum.PartType.Cylinder)
	end
	m.Parent = pai
	return m
end

--- Monta tudo em pai (Folder "Vegetacao"). area = { x0, x1, z0, z1 } (padrão: moldura). espera entre lotes.
--- -> { arvores, pinheiros, arbustos, juncos, pedras, ninfeias, partes }
function Vegetacao.construir(pai, area, espera)
	area = area or { -M.MOLDURA.X + 20, M.MOLDURA.X - 20, -M.MOLDURA.Z + 20, M.MOLDURA.Z - 20 }
	local rng = Random.new(M.SEMENTE)
	local f = Instance.new("Folder")
	f.Name = "Vegetacao"
	local r = { arvores = 0, pinheiros = 0, arbustos = 0, juncos = 0, pedras = 0, ninfeias = 0, partes = 0 }
	local troncos = {}
	local function livre(x, z)
		for _, t in ipairs(troncos) do
			if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < V.DIST_MIN_ARVORE ^ 2 then return false end
		end
		return true
	end
	local function sorteio() return rng:NextNumber(area[1], area[2]), rng:NextNumber(area[3], area[4]) end
	-- árvores (mais tentativas que árvores: muitas caem na água ou em encosta)
	local tent = 0
	while r.arvores + r.pinheiros < V.ARVORES and tent < V.ARVORES * 12 do
		tent += 1
		local x, z = sorteio()
		local h = Vegetacao.lugarSeco(x, z)
		if h and livre(x, z) then
			table.insert(troncos, { x, z })
			if h > 22 or rng:NextNumber() < V.PINHEIROS_FRACAO then
				pinheiro(f, rng, x, h, z)
				r.pinheiros += 1
			else
				arvore(f, rng, x, h, z)
				r.arvores += 1
			end
			if espera and tent % 40 == 0 then espera() end
		end
	end
	-- arbustos
	tent = 0
	while r.arbustos < V.ARBUSTOS and tent < V.ARBUSTOS * 10 do
		tent += 1
		local x, z = sorteio()
		local h = Vegetacao.lugarSeco(x, z, V.MAX_DECLIVE * 1.4)
		if h then
			local m = Instance.new("Model")
			m.Name = "Arbusto"
			local cor = FOLHAS[rng:NextInteger(1, #FOLHAS)]
			for i = 1, rng:NextInteger(2, 3) do
				local s = rng:NextNumber(2.4, 4.6)
				parte(m, "Folhas", Vector3.new(s, s, s), CFrame.new(x + rng:NextNumber(-1.4, 1.4), h + s * 0.25, z + rng:NextNumber(-1.4, 1.4)),
					cor, Enum.Material.LeafyGrass, false, Enum.PartType.Ball)
			end
			m.Parent = f
			r.arbustos += 1
		end
	end
	-- juncos e ninféias: na beira, perto do rio
	tent = 0
	while (r.juncos < V.JUNCOS or r.ninfeias < V.NINFEIAS) and tent < (V.JUNCOS + V.NINFEIAS) * 40 do
		tent += 1
		local x = rng:NextNumber(math.max(area[1], M.CACHOEIRA.X + 20), area[2])
		local zc, w = Terreno.centro(x), Terreno.largura(x)
		local lado = rng:NextNumber() < 0.5 and -1 or 1
		local z = zc + lado * w / 2 * rng:NextNumber(0.72, 1.25)
		if z >= area[3] and z <= area[4] and longeDaDoca(x, z) then
			local h, mat, agua, info = Terreno.coluna(x, z)
			local prof = agua and (agua - h) or -(h - A.NIVEL)
			if r.juncos < V.JUNCOS and not info.ladoFora and prof > -1.2 and prof < 1.2 then
				local m = Instance.new("Model")
				m.Name = "Juncos"
				for i = 1, 5 do
					local a = rng:NextNumber(3.2, 5.6)
					local px, pz = x + rng:NextNumber(-1.3, 1.3), z + rng:NextNumber(-1.3, 1.3)
					local inc = CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15))
					local base = CFrame.new(px, math.max(h, A.NIVEL - 1.2) + a / 2 - 0.3, pz) * inc
					parte(m, "Haste", Vector3.new(0.16, a, 0.16), base, Color3.fromRGB(118, 128, 66), Enum.Material.Grass, false)
					if i <= 2 then
						parte(m, "Taboa", Vector3.new(0.34, 0.9, 0.34), base * CFrame.new(0, a / 2 - 0.3, 0), Color3.fromRGB(92, 62, 40), Enum.Material.Fabric, false)
					end
				end
				m.Parent = f
				r.juncos += 1
			elseif r.ninfeias < V.NINFEIAS and agua and prof > 1 and prof < 4 and not info.ladoFora then
				local d = rng:NextNumber(1.8, 3)
				parte(f, "Ninfeia", Vector3.new(0.08, d, d), vertical(CFrame.new(x, agua + 0.05, z)), Color3.fromRGB(70, 108, 50), Enum.Material.Grass, false, Enum.PartType.Cylinder)
				if rng:NextNumber() < 0.3 then
					parte(f, "Flor", Vector3.new(0.6, 0.6, 0.6), CFrame.new(x + 0.3, agua + 0.25, z), Color3.fromRGB(246, 232, 236), Enum.Material.SmoothPlastic, false, Enum.PartType.Ball)
				end
				r.ninfeias += 1
			end
		end
	end
	-- pedras: margens de fora e rasos
	tent = 0
	while r.pedras < V.PEDRAS and tent < V.PEDRAS * 30 do
		tent += 1
		local x = rng:NextNumber(math.max(area[1], M.CACHOEIRA.X - 30), area[2])
		local zc, w = Terreno.centro(x), Terreno.largura(x)
		local z = zc + (rng:NextNumber() < 0.5 and -1 or 1) * w / 2 * rng:NextNumber(0.85, 1.6)
		if z >= area[3] and z <= area[4] and longeDaDoca(x, z) then
			local h, mat = Terreno.coluna(x, z)
			if mat == "Rock" or mat == "Slate" or mat == "Pebble" or (math.abs(x - M.CACHOEIRA.X) < 40) then
				local s = rng:NextNumber(1.6, 5)
				local cinza = rng:NextNumber(0.36, 0.5)
				parte(f, "Pedra", Vector3.new(s * rng:NextNumber(1, 1.6), s * 0.7, s), CFrame.new(x, h + s * 0.1, z) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4)),
					Color3.new(cinza, cinza * 0.98, cinza * 0.92), Enum.Material.Slate, true)
				r.pedras += 1
			end
		end
	end
	f.Parent = pai
	for _, d in ipairs(f:GetDescendants()) do if d:IsA("BasePart") then r.partes = r.partes + 1 end end
	return r
end

return Vegetacao
