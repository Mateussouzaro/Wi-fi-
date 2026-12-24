-- Carros do pacote do dono: catálogo, montagem (física por baixo do visual), pintura, loja, exposição e a Vitrine VIP.
-- node tests/run_t.js tests/test_carros.lua   (depois de: python3 tests/luau2lua.py src tests/_lua && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared = Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia", "LojaRobux", "IdsRobux" }) do
	MODULE(shared, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "CarBuilder", "PlayerData", "ShopService", "Exposicao", "MapBuilder", "Vitrine" }) do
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
	-- todos = os 13 de Solaris$ e, no fim, as Edições VIP (Robux); todos achados pelo id, sem repetir
	check(#CarCatalog.todos == #CarCatalog.list + #CarCatalog.vip and #CarCatalog.vip == 3, "todos = 13 + 3 Edições VIP")
	for i, def in ipairs(CarCatalog.todos) do
		check(not (i <= 13 and def.vip) and not (i > 13 and not def.vip), "VIP só no fim de todos: " .. def.id)
		check(CarCatalog.byId[def.id] == def, "achado pelo id: " .. def.id)
		if def.vip then check(not seen[def.id], "id VIP não repete um carro comum: " .. def.id) end
	end
end

-- ===== montagem de cada carro (os de Solaris$ e as Edições VIP) =====
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
for _, def in ipairs(CarCatalog.todos) do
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
	-- BUG-DIRECAO-4: servo estável para a massa do carro (v40: 1e7 numa manga de 0,15 → roda além de ±45°, treme e o carro roda)
	do
		local function massa(p)
			local pp = p.CustomPhysicalProperties
			local v = p.Shape == Enum.PartType.Cylinder and math.pi * (p.Size.Y / 2) ^ 2 * p.Size.X or p.Size.X * p.Size.Y * p.Size.Z
			return v * (pp and pp.Density or 0.7)
		end
		local M = 0
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and not p.Massless then M = M + massa(p) end
		end
		for _, t in ipairs({ "FL", "FR" }) do
			local s, w = drive:FindFirstChild("Servo" .. t), model:FindFirstChild("Wheel" .. t)
			local k = s.Attachment1.Parent
			-- arrasto do pneu ao esterçar parado: atrito · peso na roda · largura / 4
			local arrasto = CarBuilder.ATRITO_RODA * (M * 196.2 / 4) * w.Size.X / 4
			check(massa(k) >= 0.5 * massa(w), "manga com massa da ordem da roda " .. t .. tag)
			check(s.ServoMaxTorque >= 1.5 * arrasto, "servo vence o arrasto do pneu " .. t .. tag)
			check(s.ServoMaxTorque <= 20 * arrasto, "servo sem torque absurdo para a massa " .. t .. tag)
			check(s.AngularSpeed > 0 and s.AngularSpeed <= 8 and s.LowerAngle == -45 and s.UpperAngle == 45, "servo: velocidade e limites " .. t .. tag)
		end
	end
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

-- ===== pintura: os modelos em que a regra geral erra (CarPaint.PINTURA_MODELO) pintam a carroceria =====
do
	-- Sora GT: a carroceria é verde (Metal, sem "paint" no nome); a regra geral pintava o interior e os frisos
	local sora = CarPaint.template(CarCatalog.byId.marlin_rs)
	local verdes, pintadas, erradas = 0, 0, 0
	for _, p in ipairs(sora.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") then
			local verde = math.floor(p.Color.R * 255 + 0.5) == 52 and math.floor(p.Color.G * 255 + 0.5) == 142
			if verde then verdes = verdes + 1 end
			if p:GetAttribute("Pintura") then pintadas = pintadas + 1 end
			if (p:GetAttribute("Pintura") ~= nil) ~= verde then erradas = erradas + 1 end
		end
	end
	check(verdes >= 5 and pintadas == verdes and erradas == 0, "Sora GT: pinta a carroceria verde e só ela (" .. pintadas .. " pintadas, " .. verdes .. " verdes, " .. erradas .. " erradas)")
	local m = CarBuilder.build(CarCatalog.byId.marlin_rs, CFrame.new(0, 3, 0), { body = 6 })
	local nova, interior = 0, 0
	for _, p in ipairs(m.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") and p.Color == Palette.colors[6].color then
			if string.find(p.Name, "SUPRA_BODY", 1, true) or string.find(p.Name, "front_spoiler", 1, true) then nova = nova + 1 else interior = interior + 1 end
		end
	end
	check(nova == verdes and interior == 0, "Sora GT pintado: a carroceria muda de cor, o interior não")
	-- Brava Charger Wide: só as peças COLOR (as malhas cinzentas com textura não são pintura)
	local brava = CarPaint.template(CarCatalog.byId.brava_charger)
	local cor, outras = 0, 0
	for _, p in ipairs(brava.Carroceria:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Pintura") then
			if p.Name == "COLOR" then cor = cor + 1 else outras = outras + 1 end
		end
	end
	check(cor >= 5 and outras == 0, "Brava Charger: pinta as peças COLOR, nada mais (" .. cor .. " COLOR, " .. outras .. " outras)")
	-- os outros modelos seguem a regra geral
	for id, regra in pairs(CarPaint.PINTURA_MODELO) do
		check(models:FindFirstChild(id) ~= nil and #regra > 0, "regra de pintura de um modelo que existe: " .. id)
	end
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

-- ===== Vitrine VIP: as Edições VIP (Robux) numa loja de vidro no lado +X do Encontro, nos dois mapas =====
local Vitrine = require(mods.Vitrine)
local IdsRobux = require(shared.IdsRobux)
-- IdsRobux tem os ids reais: a Vitrine é montada sem os 3 carros VIP para o "sem ids" e eles voltam depois
local idsVip = { IdsRobux.carro_sora_vip, IdsRobux.carro_charger_vip, IdsRobux.carro_vulpes_vip }
local LojaRobux = require(shared.LojaRobux)
-- a caixa (alinhada aos eixos) de uma peça, mesmo girada
local function caixa(p)
	local r, u, l, s = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector, p.Size
	local e = Vector3.new((math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2,
		(math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2,
		(math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2)
	return p.Position - e, p.Position + e
end
local function cruza(alo, ahi, blo, bhi)
	return alo.X < bhi.X and blo.X < ahi.X and alo.Y < bhi.Y and blo.Y < ahi.Y and alo.Z < bhi.Z and blo.Z < ahi.Z
end
local function prompts(folder)
	local t = {}
	for _, d in ipairs(folder:GetDescendants()) do
		if d.ClassName == "ProximityPrompt" then table.insert(t, d) end
	end
	return t
end
for _, center in ipairs({ MapBuilder.MEET_CENTER, MapBuilder.CLEARVIEW_MEET }) do
	local tag = center == MapBuilder.MEET_CENTER and " [mapa antigo]" or " [Clearview]"
	-- o mapa inteiro (o antigo tem cidade em volta; na Clearview, só o Encontro)
	local root = center == MapBuilder.MEET_CENTER and MapBuilder.build() or MapBuilder.buildEncontro(center)
	local Exposicao = require(mods.Exposicao)
	local expo = Exposicao.build(center)
	local tocou = {}
	IdsRobux.carro_sora_vip, IdsRobux.carro_charger_vip, IdsRobux.carro_vulpes_vip = nil, nil, nil -- "sem ids" abaixo
	local folder = Vitrine.build(center, function(plr, id) table.insert(tocou, { plr, id }) end)
	check(folder.Name == "VitrineVIP" and folder.Parent == workspace, "Workspace.VitrineVIP" .. tag)
	local a = Vitrine.AREA
	local lo = Vector3.new(center.X + a.x0, center.Y + 0.21, center.Z - a.z) -- acima do asfalto do lote
	local hi = Vector3.new(center.X + a.x1, center.Y + 24, center.Z + a.z)
	-- a área: dentro do lote (170 x 170), longe do palco central (anel r 23.5), do nascimento e das filas (z ± 70)
	check(a.x0 > 23.5 + 8 and a.x1 < 85 - 2 and a.z < 70 - 8 - 2, "área da vitrine no lote, longe do palco e das vagas" .. tag)
	-- os carros: as 3 Edições VIP, girando, com o acabamento e o neon de fábrica, nas rodas em cima do tampo
	local cars, porId = {}, {}
	for _, m in ipairs(folder:GetChildren()) do
		if m.ClassName == "Model" then
			table.insert(cars, m)
			porId[m:GetAttribute("CarId")] = m
		end
	end
	check(#cars == 3 and #CarCatalog.vip == 3, "3 carros na vitrine (" .. #cars .. ")" .. tag)
	for _, def in ipairs(CarCatalog.vip) do
		local m = porId[def.id]
		local t2 = " " .. def.id .. tag
		check(m ~= nil, "na vitrine:" .. t2)
		if m then
			check(m:GetAttribute("Girar") == Vitrine.GIRO and Vitrine.GIRO > 0, "gira:" .. t2)
			check(m.ModelStreamingMode == Enum.ModelStreamingMode.Atomic, "com streaming, chega inteiro:" .. t2)
			local piv = m:GetPivot().Position
			check(piv.X > lo.X + Vitrine.RAIO and piv.X < hi.X - Vitrine.RAIO and math.abs(piv.Z - center.Z) < a.z - Vitrine.RAIO, "carro dentro da loja de vidro:" .. t2)
			local low, raio, fixos, acab, neon = math.huge, 0, 0, 0, nil
			local ac = CarPaint.ACABAMENTOS[def.acabamento.body]
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					if not (p.Anchored and not p.CanCollide) then fixos = fixos + 1 end
					-- o raio do giro: o canto mais longe do eixo, das peças que se veem (o brilho do neon no chão é
					-- uma placa invisível com um Decal que some antes das bordas: tools/arte_pecas.py)
					for _, sx in ipairs(p.Transparency < 1 and { -1, 1 } or {}) do
						for _, sz in ipairs({ -1, 1 }) do
							local w = p.CFrame * Vector3.new(sx * p.Size.X / 2, 0, sz * p.Size.Z / 2)
							raio = math.max(raio, math.sqrt((w.X - piv.X) ^ 2 + (w.Z - piv.Z) ^ 2))
						end
					end
					if p:GetAttribute("Pintura") and p.Material == ac.material and p.Reflectance == ac.reflectance and p.Color == def.color then acab = acab + 1 end
					if p.Name == "Barra" and p.Parent and p.Parent.Name == "Neon" then neon = p end
				end
			end
			for _, t in ipairs({ "FL", "FR", "RL", "RR" }) do
				for _, p in ipairs(m["Roda_" .. t]:GetDescendants()) do
					if p:IsA("BasePart") then low = math.min(low, p.Position.Y - p.Size.Y / 2) end
				end
			end
			check(math.abs(low - (center.Y + Vitrine.TOPO)) < 0.35, "rodas no tampo do giratório:" .. t2 .. " (" .. string.format("%.2f", low - center.Y) .. ")")
			check(fixos == 0, "peças ancoradas e sem colisão:" .. t2)
			check(raio < Vitrine.RAIO, "gira sem sair do tampo (raio " .. string.format("%.1f", raio) .. "):" .. t2)
			check(acab > 0, "acabamento de fábrica (" .. def.acabamento.body .. ") na vitrine:" .. t2)
			check(neon ~= nil and neon.Color == def.neonCor, "neon de fábrica na vitrine:" .. t2)
		end
	end
	-- os giratórios não se tocam
	for i = 1, #cars do
		for j = i + 1, #cars do
			local d = (cars[i]:GetPivot().Position - cars[j]:GetPivot().Position) * Vector3.new(1, 0, 1)
			check(d.Magnitude > 2 * Vitrine.RAIO + 1, "giratórios separados" .. tag)
		end
	end
	-- a estrutura: dentro da área, nada enterrado, nada acima de c.Y + 24, paredes de vidro sólidas
	local fora, vidros, enterrado, alto = 0, 0, math.huge, -math.huge
	local estrutura = folder:FindFirstChild("Estrutura")
	check(estrutura ~= nil, "pasta Estrutura" .. tag)
	for _, p in ipairs(folder:GetDescendants()) do
		if p:IsA("BasePart") then
			local plo, phi = caixa(p)
			enterrado = math.min(enterrado, plo.Y)
			alto = math.max(alto, phi.Y)
			if plo.X < lo.X - 0.6 or phi.X > hi.X + 0.6 or plo.Z < lo.Z - 0.6 or phi.Z > hi.Z + 0.6 then fora = fora + 1 end
			if string.sub(p.Name, 1, 5) == "Vidro" then
				vidros = vidros + 1
				check(p.Transparency >= 0.5 and p.CanCollide == true and p.Anchored, "vidro transparente e sólido: " .. p.Name .. tag)
			end
		end
	end
	check(fora == 0, "tudo dentro da área da vitrine (" .. fora .. " fora)" .. tag)
	check(enterrado > center.Y + 0.2 - 0.01, "nada enterrado no chão (" .. string.format("%.2f", enterrado - center.Y) .. ")" .. tag)
	check(alto <= center.Y + 24, "nada acima de 24 studs do chão (" .. string.format("%.1f", alto - center.Y) .. ")" .. tag)
	check(vidros >= 5, "paredes de vidro em volta (" .. vidros .. ")" .. tag)
	-- dá para entrar: as duas portas e o corredor até as placas sem nada sólido (da altura do pé à da cabeça)
	local function solidas(blo, bhi)
		local t = {}
		for _, p in ipairs(folder:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide ~= false then
				local plo, phi = caixa(p)
				if cruza(plo, phi, blo, bhi) then table.insert(t, p.Name) end
			end
		end
		return t
	end
	local piso, porta = center.Y + Vitrine.PISO, Vitrine.PORTA
	check(porta.largura >= 6 and porta.altura >= 7, "portas largas e altas para o boneco" .. tag)
	for _, sz in ipairs({ -1, 1 }) do
		local zc = center.Z + sz * porta.z
		local b = solidas(Vector3.new(lo.X - 2, piso + 0.3, zc - porta.largura / 2 + 0.6), Vector3.new(lo.X + 3, piso + 6.5, zc + porta.largura / 2 - 0.6))
		check(#b == 0, "porta aberta em z " .. sz * porta.z .. " (" .. table.concat(b, ", ") .. ")" .. tag)
	end
	local corredor = solidas(Vector3.new(lo.X + 1.2, piso + 0.3, center.Z - porta.z), Vector3.new(center.X + Vitrine.PLACA_X - 0.6, piso + 6.5, center.Z + porta.z))
	check(#corredor == 0, "corredor livre da porta até as placas (" .. table.concat(corredor, ", ") .. ")" .. tag)
	-- não invade nada do mapa nem da exposição (só o piso do lote fica embaixo)
	local invade = {}
	for _, pasta in ipairs({ root, expo }) do
		for _, p in ipairs(pasta:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "Lot" then
				local plo, phi = caixa(p)
				if cruza(plo, phi, lo, hi) then table.insert(invade, p.Name) end
			end
		end
	end
	check(#invade == 0, "a vitrine não invade o mapa nem a exposição (" .. table.concat(invade, ", ") .. ")" .. tag)
	-- a saída do carro: no lote, fora da loja e do palco, longe do nascimento
	local s = center + Vitrine.SAIDA
	check(s.X - 4 > center.X + 23.5 and s.X + 4 < lo.X and math.abs(s.Z - center.Z) + 8 < 70 - 8, "saída do carro VIP entre o palco e a vitrine" .. tag)
	check((Vector3.new(s.X, 0, s.Z) - Vector3.new(center.X, 0, center.Z + 40)).Magnitude > 20, "saída longe do nascimento" .. tag)
	-- sem ids do Roblox: as placas dizem "em breve" e não há botão de compra
	check(#prompts(folder) == 0, "sem ids: nenhum botão de compra" .. tag)
	local placas = 0
	for _, d in ipairs(folder:GetDescendants()) do
		if d.ClassName == "TextLabel" and string.find(string.upper(d.Text or ""), "EM BREVE", 1, true) then placas = placas + 1 end
		if d.ClassName == "TextLabel" then check(not string.find(d.Text or "", "R$", 1, true), "nunca R$ numa placa" .. tag) end
	end
	check(placas == 3, "3 placas 'em breve' (" .. placas .. ")" .. tag)
	-- com ids: um botão por carro, que chama quem montou a vitrine com o carro tocado
	IdsRobux.carro_sora_vip, IdsRobux.carro_charger_vip, IdsRobux.carro_vulpes_vip = 1001, 1002, 1003
	folder = Vitrine.build(center, function(plr, id) table.insert(tocou, { plr, id }) end)
	local ps = prompts(folder)
	check(#ps == 3, "com ids: 3 botões de compra (" .. #ps .. ")" .. tag)
	for _, pr in ipairs(ps) do
		local def = CarCatalog.byId[pr:GetAttribute("CarId")]
		check(def and def.vip and pr:GetAttribute("Passe") == def.passe and LojaRobux.disponivel(def.passe), "botão do carro e do passe certos" .. tag)
		check(pr.HoldDuration == 0 and pr.RequiresLineOfSight == false and pr.MaxActivationDistance == Vitrine.PROMPT_DIST and pr.MaxActivationDistance >= 8, "botão fácil de tocar no celular" .. tag)
		check(pr.Parent and pr.Parent.ClassName == "Attachment", "botão num ponto da placa" .. tag)
		check(pr.ObjectText == def.name and not string.find(pr.ActionText, "R$", 1, true), "botão com o nome do carro" .. tag)
		tocou = {}
		FIRE(pr.Triggered, "jogador")
		check(#tocou == 1 and tocou[1][1] == "jogador" and tocou[1][2] == def.id, "tocar no botão avisa o servidor" .. tag)
	end
	IdsRobux.carro_sora_vip, IdsRobux.carro_charger_vip, IdsRobux.carro_vulpes_vip = table.unpack(idsVip) -- devolve os ids reais
	-- montar de novo troca a vitrine, sem mexer na exposição
	local n = 0
	for _, ch in ipairs(workspace:GetChildren()) do
		if ch.Name == "VitrineVIP" then n = n + 1 end
	end
	check(n == 1, "montar de novo troca a vitrine (" .. n .. ")" .. tag)
	local expostos, barreiras = 0, 0
	for _, c in ipairs(expo:GetChildren()) do
		if c.ClassName == "Model" then expostos = expostos + 1 else barreiras = barreiras + 1 end
	end
	check(expo.Parent == workspace and expostos == 9 and barreiras == 9, "a exposição continua com 9 carros e 9 barreiras" .. tag)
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

-- ===== BUG-DIRECAO-2: roda esterçada não bate no chassi (base, casco, chassi do carro de blocos) =====
do
	local function temNC(model, a, b)
		for _, d in ipairs(model:GetDescendants()) do
			if d.ClassName == "NoCollisionConstraint" and ((d.Part0 == a and d.Part1 == b) or (d.Part0 == b and d.Part1 == a)) then
				return true
			end
		end
		return false
	end
	-- ao alcance: o centro da roda a até raio + largura da caixa da peça (qualquer esterço até o limite do servo)
	local function alcanca(w, p)
		local l = p.CFrame:PointToObjectSpace(w.Position)
		local h = p.Size / 2
		local d = Vector3.new(l.X - math.clamp(l.X, -h.X, h.X), l.Y - math.clamp(l.Y, -h.Y, h.Y), l.Z - math.clamp(l.Z, -h.Z, h.Z))
		return d.Magnitude <= w.Size.Y / 2 + w.Size.X
	end
	local fake = { id = "x", name = "Teste", model = "Nao Existe", price = 0, topSpeed = 100, torque = 1, length = 14, color = Color3.new(1, 0, 0), stripe = Color3.new(0, 0, 0) }
	local lista = {}
	for _, def in ipairs(CarCatalog.todos) do
		table.insert(lista, def)
	end
	table.insert(lista, fake)
	WARNINGS = {}
	for _, def in ipairs(lista) do
		local model = CarBuilder.build(def, CFrame.new(0, 3, 0), nil)
		local faltam = {}
		for _, w in ipairs(model:GetChildren()) do
			if w:IsA("BasePart") and string.sub(w.Name, 1, 5) == "Wheel" then
				for _, p in ipairs(model:GetDescendants()) do
					if p:IsA("BasePart") and p.CanCollide and string.sub(p.Name, 1, 5) ~= "Wheel" and alcanca(w, p) and not temNC(model, w, p) then
						table.insert(faltam, w.Name .. "-" .. p.Name)
					end
				end
			end
		end
		check(#faltam == 0, "roda não colide com o chassi ao alcance (" .. def.id .. "): " .. table.concat(faltam, ", "))
	end
end

print(string.format("%d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")
