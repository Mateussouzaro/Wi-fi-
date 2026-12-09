-- Monta um carro esportivo dirigível: chassi VehicleSeat + 4 rodas motrizes (HingeConstraint Motor),
-- rodas dianteiras esterçáveis (HingeConstraint Servo). A direção roda no cliente do motorista (DriveController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local CarPaint = require(ReplicatedStorage.Shared.CarPaint)
local CarGeometry = require(ReplicatedStorage.Shared.CarGeometry)
local Pecas = require(ReplicatedStorage.Shared.Pecas)
local PecasCarro = require(ReplicatedStorage.Shared.PecasCarro)

local CarBuilder = {}

CarBuilder.WHEEL_RADIUS = 1.4
--- Atrito de fábrica das rodas; vai no assento ("AtritoRoda") para o DriveController voltar a ele sem DRIFT (BUG-DIRECAO-3).
CarBuilder.ATRITO_RODA = 2.2
--- Direção (BUG-DIRECAO-4, v40): ServoMaxTorque 1e7 numa manga de massa 0,15 vencia o solver; a roda passava
--- do limite de ±45° (atual -72° com alvo -15°), tremia e o carro rodava sozinho. Agora o servo vai na escala do carro.
CarBuilder.DIRECAO = {
	VELOCIDADE = 6, -- AngularSpeed do servo (rad/s)
	MANGA = 1, -- massa da manga / massa da roda (sem peça minúscula entre a base pesada e a roda)
	FOLGA = 4, -- torque do servo / arrasto do pneu ao esterçar parado (atrito · peso na roda · largura / 4)
	G = 196.2, -- gravidade do Workspace (studs/s²)
}
local R = CarBuilder.WHEEL_RADIUS
local TRACK = 3.4 -- distância do centro até o centro de cada roda (eixo X)
local WHEEL_Y = -0.3 -- altura do centro da roda em relação ao chassi

local function newPart(model, name, size, cf, color, material, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide or false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = model
	return p
end

local function attach(part, localCF, name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = localCF
	a.Parent = part
	return a
end

local function weld(body, chassis)
	body.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = chassis
	w.Part1 = body
	w.Parent = body
end

local BODY_PARTS = { Hood = true, Trunk = true, SillL = true, SillR = true, Roof = true }
local STRIPE_PARTS = { Stripe = true, Splitter = true, Diffuser = true, WingL = true, WingR = true, Wing = true }

-- Aplica as cores do catálogo, trocadas pela pintura do jogador (índices da Palette) quando houver; nos carros do
-- pacote, a pintura de fábrica do def (acabamento cromado/dourado das Edições VIP) onde o jogador não pintou.
function CarBuilder.applyPaint(model: Model, def, custom)
	if model:FindFirstChild("Carroceria") then
		CarPaint.apply(model, custom, def) -- carro do pacote (com a pintura de fábrica das Edições VIP)
		return
	end
	local function pick(slot: string, fallback: Color3): Color3
		local i = custom and custom[slot]
		local entry = i and Palette.colors[i]
		return entry and entry.color or fallback
	end
	local body, stripe, rim = pick("body", def.color), pick("stripe", def.stripe), pick("rim", Color3.fromRGB(200, 200, 210))
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			if BODY_PARTS[p.Name] then
				p.Color = body
			elseif STRIPE_PARTS[p.Name] then
				p.Color = stripe
			elseif string.sub(p.Name, 1, 3) == "Rim" then
				p.Color = rim
			end
		end
	end
end

-- ===== Carro do pacote do dono =====
-- O visual vem pronto de ReplicatedStorage.CarModels (só aparência, ancorado, sem colisão). Por baixo vai a
-- mesma física do carro de blocos: uma base pesada e invisível, 4 rodas invisíveis com motor (HingeConstraint)
-- nos centros medidos das rodas do modelo, servos de esterço na frente e um casco invisível para bater em paredes.
-- As malhas das rodas ("Roda_XX") giram soldadas à roda física; pinças e braços ("Fixo_XX") não giram.
local function weldTo(part: BasePart, anchor: BasePart)
	part.Anchored = false
	part.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = anchor
	w.Part1 = part
	w.Parent = part
end

-- peça só de visual: nunca colide, não é tocada, não bloqueia raios (câmera, chão)
local function visual(part: BasePart, anchor: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	weldTo(part, anchor)
end

local function hidden(model: Model, name: string, size: Vector3, cf: CFrame, collide: boolean): Part
	local p = newPart(model, name, size, cf, Color3.new(), Enum.Material.SmoothPlastic, collide)
	p.Transparency = 1
	p.CastShadow = false
	return p
end

-- pecas: as peças da Oficina instaladas neste carro ({ categoria = opção }, PlayerData.pecas[id].usando)
function CarBuilder.buildPack(def, cf: CFrame, custom, pecas): (Model?, VehicleSeat?)
	local tpl = CarPaint.template(def)
	local geo = def.model and CarGeometry[def.model]
	if not tpl or not geo then
		return nil, nil
	end
	local model = tpl:Clone()
	model.Name = def.name
	PecasCarro.aplicar(model, def, pecas) -- ainda no referencial do modelo
	-- origem do modelo = centro entre as rodas, na altura do centro delas (a mesma do carro de blocos)
	local origin = cf * CFrame.new(0, WHEEL_Y, 0)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = origin * d.CFrame
		end
	end

	local fl, rl = geo.wheels.FL.pos, geo.wheels.RL.pos
	local track, wheelbase = math.abs(fl.X), math.abs(rl.Z - fl.Z)
	local WIDTH = 1.4 -- largura da roda física

	local base = hidden(model, "Base", Vector3.new(2 * (track - WIDTH / 2 - 0.3), 0.8, wheelbase), origin * CFrame.new(0, -WHEEL_Y, (fl.Z + rl.Z) / 2), true)
	base.CanQuery = true
	base.CustomPhysicalProperties = PhysicalProperties.new(8, 0.3, 0, 1, 1) -- pesado e baixo: não capota fácil

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = geo.seatSize
	seat.CFrame = origin * geo.seat
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = true
	seat.MaxSpeed = 0 -- a tração é feita pelos motores das rodas
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
	seat.Parent = model
	weldTo(seat, base)
	model.PrimaryPart = seat

	-- casco: largura da carroceria (sem contar retrovisores), acima das rodas por baixo, abaixo do teto por cima
	local lo, hi, R = geo.lo, geo.hi, geo.radius
	local half = math.min(math.max(-lo.X, hi.X) - 0.3, track + 0.9)
	local bottom, top = -R + 0.9, math.max(hi.Y - 0.6, -R + 2.4)
	local hull = hidden(model, "Casco", Vector3.new(2 * half, top - bottom, (hi.Z - lo.Z) - 0.8), origin * CFrame.new(0, (bottom + top) / 2, (lo.Z + hi.Z) / 2), true)
	hull.CanQuery = true
	weldTo(hull, base)

	for _, d in model.Carroceria:GetDescendants() do
		if d:IsA("BasePart") then
			visual(d, base)
		end
	end
	local chao = model:FindFirstChild("PecasChao") -- brilho do neon no chão
	if chao then
		for _, d in chao:GetDescendants() do
			if d:IsA("BasePart") then
				visual(d, base)
			end
		end
	end

	local drive = Instance.new("Folder")
	drive.Name = "Drive"
	drive.Parent = model
	for _, tag in { "FL", "FR", "RL", "RR" } do
		local w = geo.wheels[tag]
		local steer = string.sub(tag, 1, 1) == "F"
		local wheelCF = origin * CFrame.new(w.pos)
		local atBase = base.CFrame:ToObjectSpace(wheelCF).Position

		local wheel = hidden(model, "Wheel" .. tag, Vector3.new(WIDTH, w.radius * 2, w.radius * 2), wheelCF, true)
		wheel.Shape = Enum.PartType.Cylinder -- eixo ao longo de X
		wheel.CanQuery = true
		wheel.CustomPhysicalProperties = PhysicalProperties.new(0.5, CarBuilder.ATRITO_RODA, 0, 100, 0)
		local nc = Instance.new("NoCollisionConstraint")
		nc.Part0 = hull
		nc.Part1 = wheel
		nc.Parent = wheel
		-- a roda esterçada alcança a base invisível (BUG-DIRECAO-2)
		local nb = Instance.new("NoCollisionConstraint")
		nb.Part0 = base
		nb.Part1 = wheel
		nb.Parent = wheel

		local motor = Instance.new("HingeConstraint")
		motor.Name = "Motor" .. tag
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = 10000 -- freio de estacionamento; o cliente do motorista altera
		motor.MotorMaxAcceleration = 1e4
		motor.AngularVelocity = 0

		local holder = base
		if steer then
			local knuckle = hidden(model, "Knuckle" .. tag, Vector3.new(0.6, 0.6, 0.6), wheelCF, false)
			knuckle.CanQuery = false
			local servo = Instance.new("HingeConstraint")
			servo.Name = "Servo" .. tag
			servo.ActuatorType = Enum.ActuatorType.Servo
			servo.ServoMaxTorque = 1e7
			servo.AngularSpeed = 6
			servo.LimitsEnabled = true
			servo.LowerAngle = -45
			servo.UpperAngle = 45
			servo.Attachment0 = attach(base, CFrame.new(atBase) * CFrame.Angles(0, 0, math.rad(90)), "Steer" .. tag)
			servo.Attachment1 = attach(knuckle, CFrame.Angles(0, 0, math.rad(90)), "Steer")
			servo.Parent = drive
			motor.Attachment0 = attach(knuckle, CFrame.new(), "Axle")
			holder = knuckle
		else
			motor.Attachment0 = attach(base, CFrame.new(atBase), "Axle" .. tag)
		end
		motor.Attachment1 = attach(wheel, CFrame.new(), "Axle")
		motor.Parent = drive

		for _, d in model["Roda_" .. tag]:GetDescendants() do
			if d:IsA("BasePart") then
				visual(d, wheel)
			end
		end
		for _, d in model["Fixo_" .. tag]:GetDescendants() do
			if d:IsA("BasePart") then
				visual(d, holder)
			end
		end
	end

	CarPaint.apply(model, custom, def)
	seat:SetAttribute("CarId", def.id)
	seat:SetAttribute("WheelRadius", R)
	return model, seat
end

-- Velocidade máxima e força com motor e turbo: o DriveController lê do assento.
local function desempenho(seat: BasePart, def, pecas)
	local vel, forca = Pecas.desempenho(def, pecas)
	seat:SetAttribute("TopSpeed", vel)
	seat:SetAttribute("Torque", forca)
	seat:SetAttribute("AtritoRoda", CarBuilder.ATRITO_RODA)
end

local function montar(def, cf: CFrame, custom, pecas)
	if def.model then
		local model, seat = CarBuilder.buildPack(def, cf, custom, pecas)
		if model and seat then
			desempenho(seat, def, pecas)
			return model, seat
		end
		warn("[Porto Solaris] modelo do carro não encontrado, usando o carro de blocos:", def.model)
	end
	local model = Instance.new("Model")
	model.Name = def.name
	local L = def.length

	-- Chassi (assento de veículo; frente = -Z)
	local chassis = Instance.new("VehicleSeat")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(4.6, 0.8, L - 3.5)
	chassis.CFrame = cf
	chassis.Color = Color3.fromRGB(25, 25, 28)
	chassis.Material = Enum.Material.Metal
	chassis.MaxSpeed = 0 -- a tração é feita pelos motores das rodas, não pelo VehicleSeat
	chassis.Torque = 0
	chassis.TurnSpeed = 0
	chassis.HeadsUpDisplay = false
	chassis.CustomPhysicalProperties = PhysicalProperties.new(8, 0.3, 0, 1, 1) -- pesado e baixo: não capota fácil
	chassis.Parent = model
	model.PrimaryPart = chassis

	local function body(name, size, offset, color, material)
		local p = newPart(model, name, size, cf * CFrame.new(offset), color, material, false)
		weld(p, chassis)
		return p
	end

	local paint = def.color
	body("Hood", Vector3.new(6, 1.2, L * 0.32), Vector3.new(0, 0.8, -L * 0.34), paint)
	body("Trunk", Vector3.new(6, 1.4, L * 0.22), Vector3.new(0, 0.9, L * 0.38), paint)
	body("SillL", Vector3.new(0.8, 1.2, L * 0.42), Vector3.new(-2.6, 0.8, 0.4), paint)
	body("SillR", Vector3.new(0.8, 1.2, L * 0.42), Vector3.new(2.6, 0.8, 0.4), paint)
	body("Cabin", Vector3.new(5, 2.4, L * 0.38), Vector3.new(0, 1.9, 0.5), Color3.fromRGB(30, 45, 60), Enum.Material.Glass).Transparency = 0.45
	body("Roof", Vector3.new(5.2, 0.3, L * 0.34), Vector3.new(0, 3.2, 0.6), paint)
	body("Stripe", Vector3.new(1.2, 0.1, L * 0.32), Vector3.new(0, 1.45, -L * 0.34), def.stripe)
	body("Splitter", Vector3.new(5.6, 0.3, 1), Vector3.new(0, -0.1, -L / 2), def.stripe)
	body("Diffuser", Vector3.new(5.6, 0.3, 1), Vector3.new(0, -0.1, L / 2), def.stripe)
	body("WingL", Vector3.new(0.3, 1.2, 0.4), Vector3.new(-2, 1.9, L * 0.44), def.stripe)
	body("WingR", Vector3.new(0.3, 1.2, 0.4), Vector3.new(2, 1.9, L * 0.44), def.stripe)
	body("Wing", Vector3.new(6.2, 0.25, 1.4), Vector3.new(0, 2.6, L * 0.45), def.stripe)
	for _, sx in { -2.2, 2.2 } do
		body("Headlight", Vector3.new(1.2, 0.5, 0.2), Vector3.new(sx, 0.9, -L / 2 - 0.05), Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
		body("Taillight", Vector3.new(1.4, 0.4, 0.2), Vector3.new(sx, 1.0, L * 0.49 + 0.05), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	end

	-- Rodas
	local drive = Instance.new("Folder")
	drive.Name = "Drive"
	drive.Parent = model

	local wheelbaseZ = L * 0.33
	local layout = {
		{ "FL", -TRACK, -wheelbaseZ, true },
		{ "FR", TRACK, -wheelbaseZ, true },
		{ "RL", -TRACK, wheelbaseZ, false },
		{ "RR", TRACK, wheelbaseZ, false },
	}
	for _, w in layout do
		local tag, x, z, steer = w[1], w[2], w[3], w[4]
		local wheelCF = cf * CFrame.new(x, WHEEL_Y, z)

		local wheel = newPart(model, "Wheel" .. tag, Vector3.new(1.2, R * 2, R * 2), wheelCF, Color3.fromRGB(20, 20, 20), Enum.Material.Rubber, true)
		wheel.Shape = Enum.PartType.Cylinder -- eixo ao longo de X
		wheel.CanQuery = true
		wheel.CustomPhysicalProperties = PhysicalProperties.new(0.5, CarBuilder.ATRITO_RODA, 0, 100, 0)
		-- a roda esterçada alcança o chassi (BUG-DIRECAO-2)
		local nc = Instance.new("NoCollisionConstraint")
		nc.Part0 = chassis
		nc.Part1 = wheel
		nc.Parent = wheel
		local rim = newPart(model, "Rim" .. tag, Vector3.new(1.3, R * 1.2, R * 1.2), wheelCF, Color3.fromRGB(200, 200, 210), Enum.Material.Metal, false)
		rim.Shape = Enum.PartType.Cylinder
		weld(rim, wheel)

		local motor = Instance.new("HingeConstraint")
		motor.Name = "Motor" .. tag
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = 10000 -- freio de estacionamento; o cliente do motorista altera
		motor.MotorMaxAcceleration = 1e4
		motor.AngularVelocity = 0

		if steer then
			local knuckle = newPart(model, "Knuckle" .. tag, Vector3.new(0.6, 0.6, 0.6), wheelCF, Color3.new(), Enum.Material.Metal, false)
			knuckle.Transparency = 1
			knuckle.CanQuery = false
			local servo = Instance.new("HingeConstraint")
			servo.Name = "Servo" .. tag
			servo.ActuatorType = Enum.ActuatorType.Servo
			servo.ServoMaxTorque = 1e7
			servo.AngularSpeed = 6
			servo.LimitsEnabled = true
			servo.LowerAngle = -45
			servo.UpperAngle = 45
			-- eixo X do attachment apontando para cima (Y)
			servo.Attachment0 = attach(chassis, CFrame.new(x, WHEEL_Y, z) * CFrame.Angles(0, 0, math.rad(90)), "Steer" .. tag)
			servo.Attachment1 = attach(knuckle, CFrame.Angles(0, 0, math.rad(90)), "Steer")
			servo.Parent = drive
			motor.Attachment0 = attach(knuckle, CFrame.new(), "Axle")
		else
			motor.Attachment0 = attach(chassis, CFrame.new(x, WHEEL_Y, z), "Axle" .. tag)
		end
		motor.Attachment1 = attach(wheel, CFrame.new(), "Axle")
		motor.Parent = drive
	end

	CarBuilder.applyPaint(model, def, custom)
	chassis:SetAttribute("CarId", def.id)
	desempenho(chassis, def, pecas)
	return model, chassis
end

-- massa de uma peça (densidade de fábrica do plástico: 0,7)
local function massaDe(p: BasePart): number
	local pp = p.CustomPhysicalProperties
	local v = p.Size.X * p.Size.Y * p.Size.Z
	if p.Shape == Enum.PartType.Cylinder then
		v = math.pi * (p.Size.Y / 2) ^ 2 * p.Size.X
	end
	return v * (pp and pp.Density or 0.7)
end

--- Manga com a massa da roda e servo com torque de FOLGA × o arrasto do pneu (DIRECAO): firme, sem vencer o solver.
function CarBuilder.ajustarDirecao(model: Model)
	local D, servos = CarBuilder.DIRECAO, {}
	for _, s in model:GetDescendants() do
		if s:IsA("HingeConstraint") and s.ActuatorType == Enum.ActuatorType.Servo then
			local manga, roda = s.Attachment1 and s.Attachment1.Parent, model:FindFirstChild("Wheel" .. string.sub(s.Name, 6))
			if manga and roda then
				local d = math.clamp(D.MANGA * massaDe(roda) / (manga.Size.X * manga.Size.Y * manga.Size.Z), 0.01, 100)
				manga.CustomPhysicalProperties = PhysicalProperties.new(d, 0.3, 0, 1, 1)
				table.insert(servos, { s, roda })
			end
		end
	end
	local massa = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not p.Massless then
			massa += massaDe(p)
		end
	end
	for _, sr in servos do
		sr[1].ServoMaxTorque = D.FOLGA * CarBuilder.ATRITO_RODA * (massa * D.G / 4) * sr[2].Size.X / 4
		sr[1].AngularSpeed = D.VELOCIDADE
	end
end

-- O carro de um jogador: o do pacote (ou o de blocos, se o modelo faltar). Com streaming ligado, chega inteiro
-- no celular do motorista (o DriveController procura os motores das rodas assim que ele senta).
function CarBuilder.build(def, cf: CFrame, custom, pecas)
	local model, seat = montar(def, cf, custom, pecas)
	CarBuilder.ajustarDirecao(model)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model, seat
end

return CarBuilder
