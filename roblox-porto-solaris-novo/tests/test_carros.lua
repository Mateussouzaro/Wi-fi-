-- Carros do pacote do dono: catálogo, montagem (física por baixo do visual), pintura, loja e exposição.
-- node tests/run_t.js tests/test_carros.lua   (depois de: python3 tests/luau2lua.py src tests/_lua && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared = Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia" }) do
	MODULE(shared, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "CarBuilder", "PlayerData", "ShopService", "Exposicao", "MapBuilder" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 0.05) end

local CarCatalog = require(shared.CarCatalog)
local CarGeometry = require(shared.CarGeometry)
local CarPaint = require(shared.CarPaint)
local Palette = require(shared.Palette)
local CarBuilder = require(mods.CarBuilder)

-- ===== catálogo =====
do
	local seen = {}
	for i, def in ipairs(CarCatalog.list) do
		check(not seen[def.id], "id repetido " .. def.id)
		seen[def.id] = true
		check(models:FindFirstChild(def.model) ~= nil, "modelo existe: " .. def.model)
		check(CarGeometry[def.model] ~= nil, "geometria existe: " .. def.model)
		if i > 1 then
			check(def.price > CarCatalog.list[i - 1].price, "preços sobem: " .. def.id)
			check(def.topSpeed > CarCatalog.list[i - 1].topSpeed, "velocidade sobe: " .. def.id)
		end
	end
	check(#CarCatalog.list == 13, "13 carros do pacote")
	for _, old in ipairs({ "solaris_gt", "marlin_rs", "vento_s", "corvo_gtr" }) do
		check(CarCatalog.byId[old] ~= nil, "id antigo mantido (saves continuam valendo): " .. old)
	end
	check(CarCatalog.byId.solaris_gt.price == 0, "o carro inicial continua grátis")
end

-- ===== montagem de cada carro =====
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
for _, def in ipairs(CarCatalog.list) do
	local geo = CarGeometry[def.model]
	local cf = CFrame.new(100, 2.4, -50) * CFrame.Angles(0, math.rad(30), 0)
	local model, seat = CarBuilder.build(def, cf, nil)
	local tag = " [" .. def.name .. "]"
	check(model and seat, "monta" .. tag)
	check(model.PrimaryPart == seat and seat.ClassName == "VehicleSeat", "PrimaryPart é o VehicleSeat" .. tag)
	check(seat:GetAttribute("CarId") == def.id, "CarId no assento" .. tag)
	check(near(seat:GetAttribute("WheelRadius"), geo.radius, 1e-6), "raio da roda no assento" .. tag)
	local drive = model:FindFirstChild("Drive")
	local motors, servos = 0, 0
	for _, c in ipairs(drive:GetChildren()) do
		if c.ActuatorType == Enum.ActuatorType.Motor then motors = motors + 1 else servos = servos + 1 end
	end
	check(motors == 4 and servos == 2, "4 motores e 2 servos" .. tag)
	-- rodas físicas nos centros das rodas do modelo, todas encostando no mesmo chão
	local origin = cf * CFrame.new(0, -0.3, 0)
	local floor = nil
	for _, t in ipairs({ "FL", "FR", "RL", "RR" }) do
		local w = model:FindFirstChild("Wheel" .. t)
		local want = origin * geo.wheels[t].pos
		check(w and (w.Position - want).Magnitude < 1e-3, "roda " .. t .. " no lugar" .. tag)
		check(w.CanCollide == true and w.Transparency == 1, "roda física invisível e sólida " .. t .. tag)
		local bottom = w.Position.Y - w.Size.Y / 2
		floor = floor or bottom
		check(near(bottom, floor, 0.12), "as 4 rodas tocam o mesmo chão " .. t .. tag)
		local nc = w:FindFirstChildOfClass("NoCollisionConstraint")
		check(nc and nc.Part0 == model.Casco and nc.Part1 == w, "casco não raspa na roda " .. t .. tag)
		-- as malhas da roda giram com a roda; as fixas ficam na manga/base
		local spin = model:FindFirstChild("Roda_" .. t)
		check(#spin:GetChildren() > 0, "malhas da roda " .. t .. tag)
		for _, p in ipairs(spin:GetDescendants()) do
			if p:IsA("BasePart") then
				local wc = p:FindFirstChildOfClass("WeldConstraint")
				check(wc and wc.Part0 == w and p.Anchored == false and p.Massless == true and p.CanCollide == false, "malha soldada à roda " .. t .. tag)
			end
		end
	end
	-- o carro nasce acima do chão e não afunda: rodas 0.4+ acima do ponto de nascimento - 2.4
	check(floor > cf.Position.Y - 2.4 + 0.3, "rodas acima do chão ao nascer" .. tag)
	-- visual soldado à base, solto, sem massa, sem colisão
	local base = model.Base
	check(base.CanCollide == true and base.Transparency == 1 and base.Massless ~= true, "base física invisível com massa" .. tag)
	local loose = 0
	for _, p in ipairs(model.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") then
			local wc = p:FindFirstChildOfClass("WeldConstraint")
			if not (wc and wc.Part0 == base and p.Anchored == false and p.Massless and p.CanCollide == false and p.CanQuery == false) then loose = loose + 1 end
		end
	end
	check(loose == 0, "toda a carroceria soldada na base (" .. loose .. " soltas)" .. tag)
	-- nada ancorado no carro que vai andar
	local anchored = 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Anchored then anchored = anchored + 1 end
	end
	check(anchored == 0, "nenhuma peça ancorada (" .. anchored .. ")" .. tag)
	-- casco: acima do chão, dentro da carroceria
	local hull = model.Casco
	local hullBottom = hull.Position.Y - hull.Size.Y / 2
	check(hullBottom > floor + 0.5, "casco não arrasta no chão" .. tag)
	check(hull.Size.X <= (geo.hi.X - geo.lo.X) and hull.Size.Z <= (geo.hi.Z - geo.lo.Z), "casco dentro da carroceria" .. tag)
	-- o assento do motorista fica onde estava no carro do pacote, dentro da carroceria
	local sp = origin:PointToObjectSpace(seat.Position)
	-- (o Sora GT é japonês: volante na direita)
	check(math.abs(sp.X) > 0.8 and sp.X > geo.lo.X and sp.X < geo.hi.X and sp.Z > geo.lo.Z and sp.Z < geo.hi.Z and sp.Y > geo.lo.Y and sp.Y < geo.hi.Y, "motorista num banco da frente, dentro do carro" .. tag)
	-- carroceria inteira acima do chão
	check(geo.lo.Y > -geo.radius - 0.05, "carroceria não fura o chão" .. tag)
	-- pintura: o carro tem peças de pintura marcadas
	local painted = 0
	for _, p in ipairs(model.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Pintura") then painted = painted + 1 end
	end
	check(painted > 0, "peças de pintura achadas" .. tag)
end

-- ===== pintura =====
do
	local def = CarCatalog.byId.vento_s
	local model = CarBuilder.build(def, CFrame.new(0, 3, 0), { body = 6 })
	local want = Palette.colors[6].color
	local ok, other = 0, 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Pintura") then
			if p.Color == want then ok = ok + 1 else other = other + 1 end
		end
	end
	check(ok > 0 and other == 0, "pintura do jogador aplicada ao nascer")
	CarBuilder.applyPaint(model, def, { body = 2 })
	local again = 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Pintura") and p.Color == Palette.colors[2].color then again = again + 1 end
	end
	check(again == ok, "repintar o carro na rua")
	-- vidro e neon nunca são pintados
	for _, p in ipairs(model.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") and (p.Material == Enum.Material.Glass or p.Material == Enum.Material.Neon) then
			check(not p:GetAttribute("Pintura"), "vidro/neon não pinta: " .. p.Name)
		end
	end
	-- o modelo original em ReplicatedStorage continua com a cor de fábrica
	local tplPainted = 0
	for _, p in ipairs(models[def.model]:GetDescendants()) do
		if p:IsA("BasePart") and p.Color == Palette.colors[2].color and p:GetAttribute("Pintura") then tplPainted = tplPainted + 1 end
	end
	check(tplPainted == 0, "pintar um carro não muda o modelo original")
	-- peças: sem "faixas" nos carros do pacote
	local slots = CarPaint.slots(def)
	check(slots[1] == "body" and not table.find(slots, "stripe"), "carro do pacote pinta carroceria (e aros), não faixas")
end

-- ===== loja: só aceita peças que existem no carro =====
do
	local PlayerData = require(mods.PlayerData)
	local ShopService = require(mods.ShopService)
	local data = { money = 10000, owned = { solaris_gt = true }, selected = "solaris_gt", custom = {} }
	PlayerData.get = function() return data end
	PlayerData.notify = function() end
	local ok1 = ShopService.paint({}, "solaris_gt", "stripe", 3)
	check(ok1 == false and data.money == 10000, "loja recusa 'faixas' num carro do pacote sem cobrar")
	local ok2 = ShopService.paint({}, "solaris_gt", "body", 3)
	check(ok2 == true and data.money == 10000 - Palette.PRICE and data.custom.solaris_gt.body == 3, "loja pinta a carroceria e cobra")
	local ok3 = ShopService.buy({}, "aurion_b9")
	check(ok3 == true and data.owned.aurion_b9 and data.money == 10000 - Palette.PRICE - 8000, "comprar o Aurion B9")
end

-- ===== reserva: sem o modelo, o carro de blocos =====
do
	local fake = { id = "x", name = "Teste", model = "Nao Existe", price = 0, topSpeed = 100, torque = 1, length = 14, color = Color3.new(1, 0, 0), stripe = Color3.new(0, 0, 0) }
	WARNINGS = {}
	local model, seat = CarBuilder.build(fake, CFrame.new(0, 3, 0), nil)
	check(model and seat and model:FindFirstChild("Hood") and #WARNINGS == 1, "modelo faltando: monta o carro de blocos e avisa")
end

-- ===== exposição no Encontro (no mapa antigo, chão em Y = 0, e na Clearview City, chão no estacionamento) =====
local MapBuilder = require(mods.MapBuilder)
for _, center in ipairs({ MapBuilder.MEET_CENTER, MapBuilder.CLEARVIEW_MEET }) do
	local Exposicao = require(mods.Exposicao)
	local folder = Exposicao.build(center)
	local cars, barriers = {}, {}
	for _, c in ipairs(folder:GetChildren()) do
		if c.ClassName == "Model" then table.insert(cars, c) else table.insert(barriers, c) end
	end
	check(#cars == 9, "9 carros expostos (" .. #cars .. ")")
	check(#barriers == 9, "uma barreira por carro")
	local vit = folder.Vitrine
	check(vit and vit:GetAttribute("Girar") == Exposicao.GIRO, "carro da vitrine gira")
	for _, m in ipairs(cars) do
		local def = CarCatalog.byId[m:GetAttribute("CarId")]
		local geo = CarGeometry[def.model]
		-- rodas no chão: a mais baixa das malhas de roda encosta no piso (vitrine 1.0, estacionamento 0.2)
		local low = math.huge
		for _, t in ipairs({ "FL", "FR", "RL", "RR" }) do
			for _, p in ipairs(m["Roda_" .. t]:GetDescendants()) do
				if p:IsA("BasePart") then low = math.min(low, p.Position.Y - p.Size.Y / 2) end
			end
		end
		local floorY = center.Y + (m == vit and 1.0 or 0.2)
		check(math.abs(low - floorY) < 0.35, "rodas no piso: " .. m.Name .. " (" .. string.format("%.2f", low) .. ")")
		check(m.ModelStreamingMode == Enum.ModelStreamingMode.Atomic, "com streaming, chega inteiro: " .. m.Name)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then check(p.Anchored and not p.CanCollide, "peça exposta ancorada e sem colisão") break end
		end
		if m ~= vit then
			-- de frente para o centro do Encontro
			local look = m:GetPivot().LookVector
			local toCenter = (center - m:GetPivot().Position)
			check(look.Z * toCenter.Z > 0, "olhando para o centro: " .. m.Name)
			-- dentro do estacionamento (170 x 170)
			check(math.abs(m:GetPivot().Position.X - center.X) < 85 - 5 and math.abs(m:GetPivot().Position.Z - center.Z) < 85, "dentro do lote: " .. m.Name)
		end
	end
	-- barreiras das filas não se tocam e não cobrem o ponto de nascimento (centro + (0, 40))
	for i = 1, #barriers do
		local a = barriers[i]
		check(not (math.abs(a.Position.X - center.X) < 6 + a.Size.X / 2 and math.abs(a.Position.Z - (center.Z + 40)) < 6 + a.Size.Z / 2), "barreira longe do nascimento: " .. a.Name)
		for j = i + 1, #barriers do
			local b = barriers[j]
			if a.Name == "Barreira" and b.Name == "Barreira" then
				local apart = math.abs(a.Position.X - b.Position.X) > (a.Size.X + b.Size.X) / 2 or math.abs(a.Position.Z - b.Position.Z) > (a.Size.Z + b.Size.Z) / 2
				check(apart, "carros expostos não se encostam")
			end
		end
	end
end

-- ===== o Encontro montado em cima da Clearview City (MapBuilder.buildEncontro) =====
do
	local c = MapBuilder.CLEARVIEW_MEET
	local root = MapBuilder.buildEncontro(c)
	check(root.Name == "PortoSolaris" and root.Parent == workspace, "o Encontro fica em Workspace.PortoSolaris")
	local meet = root:FindFirstChild("CarMeet")
	check(meet ~= nil and #root:GetChildren() == 1, "só o Encontro (nada do mapa antigo: chão, ruas, cidade, porto)")
	local lot = meet and meet:FindFirstChild("Lot")
	check(lot and near(lot.Position.Y + lot.Size.Y / 2, c.Y + 0.2, 0.01) and near(lot.Position.X, c.X) and near(lot.Position.Z, c.Z), "o piso do Encontro em cima do asfalto do shopping")
	local spawn = meet and meet:FindFirstChild("Spawn")
	check(spawn and spawn.ClassName == "SpawnLocation" and near(spawn.Position.Y, c.Y + 0.5) and near(spawn.Position.Z, c.Z + 40), "o ponto de nascimento no Encontro")
	local baixo = math.huge
	for _, p in ipairs(meet:GetDescendants()) do
		if p:IsA("BasePart") then
			-- meia altura da peça já girada (o tampo da vitrine é um cilindro deitado)
			local r, u, l = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
			local meia = (math.abs(r.Y) * p.Size.X + math.abs(u.Y) * p.Size.Y + math.abs(l.Y) * p.Size.Z) / 2
			baixo = math.min(baixo, p.Position.Y - meia)
		end
	end
	check(baixo > c.Y - 0.5, "nada do Encontro enterrado no chão da cidade (" .. string.format("%.2f", baixo - c.Y) .. ")")
	local placa = meet:FindFirstChild("Sign_ENCONTRO PORTO SOLARIS")
	check(placa and near(placa.Position.Y, c.Y + 20), "a placa do Encontro na altura certa")
	-- de novo: troca o Encontro, não empilha
	MapBuilder.buildEncontro(c)
	local n = 0
	for _, ch in ipairs(workspace:GetChildren()) do
		if ch.Name == "PortoSolaris" then n = n + 1 end
	end
	check(n == 1, "montar de novo troca o Encontro (" .. n .. ")")
end

-- ===== o carro de cada jogador chega inteiro com streaming =====
do
	local def = CarCatalog.list[1]
	local model = CarBuilder.build(def, CFrame.new(0, 3, 0), nil)
	check(model.ModelStreamingMode == Enum.ModelStreamingMode.Atomic, "carro do jogador: ModelStreamingMode Atomic")
	local fake = { id = "y", name = "Teste", model = "Nao Existe", price = 0, topSpeed = 100, torque = 1, length = 14, color = Color3.new(1, 0, 0), stripe = Color3.new(0, 0, 0) }
	WARNINGS = {}
	local bloco = CarBuilder.build(fake, CFrame.new(0, 3, 0), nil)
	check(bloco.ModelStreamingMode == Enum.ModelStreamingMode.Atomic, "carro de blocos também: Atomic")
end

print(string.format("%d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")
