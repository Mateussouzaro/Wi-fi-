-- Wild Waters: malhas da pesca carregadas pelo servidor (InsertService, como o BarcoModelo) e publicadas em
-- ReplicatedStorage.Modelos para os clientes clonarem (cardumes, peixe na mão, sombra) e para a Tool da vara.
-- Story: WILD-PESCA.
--   Modelos.Carpa: Model { Fish (MeshPart com SurfaceAppearance e os Bones Root>Head>Spine1..4>Tail) }.
--     CONFERIDO num servidor Roblox: o upload do GLB pela Open Cloud mantém os ossos e o skinning
--     (HasSkinnedMesh = true) e cria a SurfaceAppearance das texturas embutidas. Atributo Origem = "malha".
--     Reserva (LoadAsset falhou): Fish de Parts sem ossos (Origem = "reserva"): o cliente balança o peixe inteiro.
--   Modelos.Vara: Model { Cabo, Porta, Molinete, Seg1..4 } (malha Blender) ou Parts de reserva com os mesmos nomes.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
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

--- Peixe de Parts (reserva): corpo elipsoide + cauda + dorsal, comprido em Z (frente = -Z), 2,2 studs como a carpa.
local function peixeReserva(m)
	local corpo = nova("Part", m, "Fish", { Size = Vector3.new(0.46, 0.9, 2.1), Color = Color3.fromRGB(150, 120, 70),
		Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Ball })
	local esf = nova("SpecialMesh", corpo, "Forma", { MeshType = Enum.MeshType.Sphere })
	esf.Scale = Vector3.new(1, 1, 1)
	visual(corpo)
	local cauda = nova("WedgePart", m, "Cauda", { Size = Vector3.new(0.08, 0.8, 0.5), Color = Color3.fromRGB(120, 90, 50),
		CFrame = CFrame.new(0, 0, 1.15) })
	visual(cauda)
	return corpo
end

--- Carrega as malhas e publica em pai (ReplicatedStorage). -> { peixe = origem, ossos = n, vara = origem }
function Modelos.preparar(pai)
	local pasta = pai:FindFirstChild("Modelos") or nova("Folder", pai, "Modelos")
	local info = {}
	-- peixe
	local carpa = nova("Model", pasta, "Carpa")
	local pacote, motivo = malha("carpa")
	local fish = nil
	if pacote then
		for _, d in ipairs(pacote:GetDescendants()) do
			if d:IsA("MeshPart") then fish = d break end
		end
	end
	if fish then
		fish.Parent = carpa
		fish.Name = "Fish"
		visual(fish)
		fish.CFrame = CFrame.new()
		info.peixe = "malha"
	else
		fish = peixeReserva(carpa)
		info.peixe = "reserva"
		info.motivoPeixe = motivo
	end
	carpa.PrimaryPart = fish
	local ossos = 0
	for _, d in ipairs(fish:GetDescendants()) do
		if d:IsA("Bone") then
			ossos += 1
		end
	end
	info.ossos = ossos
	info.surface = fish:FindFirstChildOfClass("SurfaceAppearance") ~= nil
	carpa:SetAttribute("Origem", info.peixe)
	carpa:SetAttribute("Ossos", ossos)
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
