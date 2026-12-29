-- Wild Waters: malhas da pesca carregadas pelo servidor (InsertService, como o BarcoModelo) e publicadas em
-- ReplicatedStorage.Modelos para os clientes clonarem (cardumes, peixe na mão, sombra) e para a Tool da vara.
-- Story: WILD-PESCA.
--   WILD-PEIXES: Modelos.Peixes.<especie>: Model { Fish (MeshPart com SurfaceAppearance e os Bones Root>Head>Spine1..4>Tail) },
--     uma malha própria por espécie (Ids.modelos.peixe_<chave>), carregada UMA vez e clonada; emissivos com brilho.
--   Modelos.Carpa: cópia do molde da carpa (compatibilidade).
--     CONFERIDO num servidor Roblox: o upload do GLB pela Open Cloud mantém os ossos e o skinning
--     (HasSkinnedMesh = true) e cria a SurfaceAppearance das texturas embutidas. Atributo Origem = "malha".
--     Reserva (LoadAsset falhou): Fish de Parts sem ossos (Origem = "reserva"): o cliente balança o peixe inteiro.
--   Modelos.Vara: Model { Cabo, Porta, Molinete, Seg1..4 } (malha Blender) ou Parts de reserva com os mesmos nomes.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
local PeixesDados = require(RS.Shared.PeixesDados)
local Modelos = {}

--- InsertService injetável (testes).
Modelos.carregar = function(id) return game:GetService("InsertService"):LoadAsset(id) end

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function visual(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
end

local function malha(nome)
	local id = (Ids.modelos or {})[nome] or 0
	if id == 0 then return nil, "sem_id" end
	local ok, res = pcall(Modelos.carregar, id)
	if not ok or not res then
		warn("[Modelos] LoadAsset(" .. tostring(id) .. ") falhou: " .. tostring(res))
		return nil, "erro: " .. tostring(res)
	end
	return res, "ok"
end

--- Peixe de Parts (reserva, LoadAsset falhou): corpo elipsoide + cauda, L studs em Z (frente = -Z), cor da espécie.
local function peixeReserva(m, L, cor)
	local corpo = nova("Part", m, "Fish", { Size = Vector3.new(L * 0.21, L * 0.42, L * 0.95), Color = cor or Color3.fromRGB(150, 120, 70),
		Material = Enum.Material.SmoothPlastic })
	nova("SpecialMesh", corpo, "Forma", { MeshType = Enum.MeshType.Sphere })
	visual(corpo)
	local cauda = nova("WedgePart", m, "Cauda", { Size = Vector3.new(0.04 * L, 0.36 * L, 0.23 * L), Color = cor or Color3.fromRGB(120, 90, 50),
		CFrame = CFrame.new(0, 0, 0.54 * L) })
	visual(cauda)
	return corpo
end

--- A SurfaceAppearance trouxe a máscara emissiva do upload? (Content com um rbxassetid de imagem de verdade; o
--- upload Open Cloud do GLB deixa "rbxassetid://6" quando a textura emissiva NÃO veio: conferido na sonda real.)
function Modelos.texturaEmissiva(sa)
	if not sa then return false end
	local ok, c = pcall(function() return sa.EmissiveMaskContent end)
	local n = ok and tonumber(string.match(tostring(c), "rbxassetid://(%d+)") or "") or nil
	return n ~= nil and n >= 1000000
end

--- Molde de UMA espécie (Config.ESPECIES[]): Model { Centro (PrimaryPart, pivô), Fish (+ Nucleo) } de frente para -Z.
--- cache[modelo] = MeshPart carregada (uma por malha: o esturjão comum reaproveita a do Ancestral). -> Model, info
function Modelos.moldePeixe(pasta, e, cache)
	local PV = Config.PEIXES
	local d = PeixesDados[e.visual.modelo] or {}
	local m = nova("Model", pasta, e.id)
	if cache[e.visual.modelo] == nil then
		local pacote, motivo = malha(e.visual.modelo)
		local mp = nil
		if pacote then
			for _, x in ipairs(pacote:GetDescendants()) do
				if x:IsA("MeshPart") then mp = x break end
			end
		end
		cache[e.visual.modelo] = mp or false
		cache[e.visual.modelo .. "#motivo"] = mp and "ok" or (motivo or "sem MeshPart")
	end
	local fonte = cache[e.visual.modelo]
	local info = { origem = "reserva", ossos = 0, surface = false, brilho = "nenhum", virado = false }
	local fish
	if fonte then
		fish = fonte:Clone()
		fish.Parent = m
		fish.Name = "Fish"
		visual(fish)
		fish.CFrame = CFrame.new()
		info.origem = "malha"
		-- frente: a cadeia Head -> Tail aponta para a cauda. O upload sai com a cabeça em +Z (sonda real): vira 180°.
		-- (posição no espaço da malha compondo os CFrame locais da cadeia: WorldPosition não vale fora do workspace)
		local head, tail = fish:FindFirstChild("Head", true), fish:FindFirstChild("Tail", true)
		local function noPeixe(b)
			local cf = b.CFrame
			local pai = b.Parent
			while pai and pai:IsA("Bone") do
				cf = pai.CFrame * cf
				pai = pai.Parent
			end
			return cf.Position
		end
		local okP, dz = pcall(function() return noPeixe(head).Z - noPeixe(tail).Z end)
		if okP and type(dz) == "number" and dz > 0 then
			fish.CFrame = CFrame.Angles(0, math.pi, 0)
			info.virado = true
		end
	else
		fish = peixeReserva(m, d.comprimentoStuds or 2.2, e.visual.corReserva)
		info.motivo = cache[e.visual.modelo .. "#motivo"]
	end
	-- pivô = peça invisível "Centro" na origem (frente -Z). Um PivotOffset na própria malha virada NÃO sobrevive ao
	-- Clone (sonda real wild-peixes-sonda2.json: o clone voltava com a cabeça em +Z); assim a virada fica na geometria.
	local centro = nova("Part", m, "Centro", { Size = Vector3.new(0.05, 0.05, 0.05), CFrame = CFrame.new(), Transparency = 1 })
	visual(centro)
	m.PrimaryPart = centro
	for _, x in ipairs(fish:GetDescendants()) do
		if x:IsA("Bone") then
			info.ossos += 1
		end
	end
	local sa = fish:FindFirstChildOfClass("SurfaceAppearance")
	info.surface = sa ~= nil
	local L = info.origem == "malha" and fish.Size.Z or (d.comprimentoStuds or 2.2)
	info.comprimento = L
	if e.visual.transparencia then fish.Transparency = e.visual.transparencia end
	if e.visual.brilho then
		local B = PV.BRILHO
		if Modelos.texturaEmissiva(sa) then
			sa.EmissiveTint = e.visual.brilho
			sa.EmissiveStrength = B.EMISSIVO
			info.brilho = "textura"
		else
			-- a máscara emissiva não veio no upload: luz + (corpo translúcido) núcleo Neon visto através do corpo
			nova("PointLight", fish, "Brilho", { Color = e.visual.brilho, Brightness = B.LUZ, Range = L * B.ALCANCE, Shadows = false })
			if e.visual.transparencia then
				local nucleo = nova("Part", m, "Nucleo", { Size = fish.Size * B.NUCLEO, CFrame = fish.CFrame, Color = e.visual.brilho,
					Material = Enum.Material.Neon, Transparency = B.NUCLEO_TRANSP })
				nova("SpecialMesh", nucleo, "Forma", { MeshType = Enum.MeshType.Sphere })
				visual(nucleo)
			end
			info.brilho = "neon"
		end
	end
	m.WorldPivot = CFrame.new()
	m:SetAttribute("Origem", info.origem)
	m:SetAttribute("Ossos", info.ossos)
	m:SetAttribute("Comprimento", L)
	m:SetAttribute("Brilho", info.brilho)
	return m, info
end

--- Carrega as malhas e publica em pai (ReplicatedStorage): Modelos.Peixes.<especie> (um molde por espécie),
--- Modelos.Carpa (cópia do molde da carpa, compatibilidade) e Modelos.Vara.
--- -> { peixe, ossos, surface (da carpa), especies = { [id] = info do molde }, vara }
function Modelos.preparar(pai)
	local pasta = pai:FindFirstChild("Modelos") or nova("Folder", pai, "Modelos")
	local info = { especies = {} }
	-- peixes: a pasta só vai para o ReplicatedStorage completa (o cliente espera por ela)
	local velha = pasta:FindFirstChild("Peixes")
	if velha then velha:Destroy() end
	local pastaP = Instance.new("Folder")
	pastaP.Name = "Peixes"
	local cache = {}
	for _, e in ipairs(Config.ESPECIES) do
		local okM, m, inf = pcall(Modelos.moldePeixe, pastaP, e, cache)
		if okM then
			info.especies[e.id] = inf
		else
			warn("[Modelos] molde " .. e.id .. ": " .. tostring(m))
			info.especies[e.id] = { origem = "erro", ossos = 0, motivo = tostring(m) }
		end
	end
	local moldeCarpa = pastaP:FindFirstChild("carpa")
	local carpa = pasta:FindFirstChild("Carpa")
	if carpa then carpa:Destroy() end
	if moldeCarpa then
		carpa = moldeCarpa:Clone()
		carpa.Name = "Carpa"
		carpa.Parent = pasta
	end
	pastaP.Parent = pasta
	local ic = info.especies.carpa or {}
	info.peixe, info.ossos, info.surface, info.motivoPeixe = ic.origem, ic.ossos, ic.surface, ic.motivo
	-- vara
	local vara = nova("Model", pasta, "Vara")
	local pv = malha("vara")
	local n = 0
	if pv then
		for _, d in ipairs(pv:GetDescendants()) do
			if d:IsA("MeshPart") and Config.VARA.CORES[d.Name] then
				d.Parent = vara
				d.Color = Config.VARA.CORES[d.Name]
				d.Anchored = true
				n += 1
			end
		end
	end
	if n >= 7 then
		info.vara = "malha"
	else
		vara:ClearAllChildren()
		Modelos.varaReserva(vara)
		info.vara = "reserva"
	end
	vara:SetAttribute("Origem", info.vara)
	return info
end

--- Vara de Parts (reserva) com os mesmos nomes e eixos da malha (vara ao longo de -Z; cabo em z 0,12..0,95).
function Modelos.varaReserva(m)
	local S = Config.VARA.SEGMENTOS
	local function cil(nome, z0, z1, r, y)
		local p = nova("Part", m, nome, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(z1 - z0, r * 2, r * 2),
			CFrame = CFrame.new(0, y or 0, -(z0 + z1) / 2) * CFrame.Angles(0, math.pi / 2, 0), Color = Config.VARA.CORES[nome],
			Material = Enum.Material.SmoothPlastic, Anchored = true })
		return p
	end
	cil("Cabo", -0.95, 0.12, 0.09)
	cil("Porta", 0.12, 0.5, 0.07)
	local mol = nova("Part", m, "Molinete", { Size = Vector3.new(0.3, 0.3, 0.45), CFrame = CFrame.new(0, -0.33, -0.3),
		Color = Config.VARA.CORES.Molinete, Material = Enum.Material.Metal, Anchored = true })
	mol.Shape = Enum.PartType.Block
	local raios = { 0.055, 0.042, 0.031, 0.021, 0.012 }
	for k = 1, 4 do cil("Seg" .. k, S[k], S[k + 1], (raios[k] + raios[k + 1]) / 2) end
end

return Modelos
