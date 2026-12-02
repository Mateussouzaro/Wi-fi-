-- Direção do carro no cliente do motorista (sem atraso de rede): lê o acelerador/direção do VehicleSeat
-- e comanda os motores das rodas e os servos de esterço. Funciona com teclado, controle e joystick de celular.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- Se as rodas girarem para trás ao acelerar, troque este sinal para 1.
local FORWARD_SIGN = -1
local WHEEL_RADIUS = 1.4
local IDLE_TORQUE = 1500 -- freio-motor ao soltar o acelerador
local MAX_STEER_SLOW, MAX_STEER_FAST = 32, 8 -- graus

-- A HUD lê a velocidade do atributo "CarSpeed" do jogador.
player:SetAttribute("CarSpeed", 0)

local current: { seat: VehicleSeat, motors: { HingeConstraint }, servos: { HingeConstraint }, top: number, torque: number, radius: number, estalos: { ParticleEmitter } }? = nil
local ultimoAcelerador, proximoEstalo = 0, 0
local ESTALO_VELOCIDADE = 60 -- escape da Oficina: tirar o pé acima disto solta chamas

local function bind(seat: VehicleSeat)
	local model = seat.Parent
	if not model or seat:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	local drive = model:FindFirstChild("Drive")
	if not drive then
		return
	end
	local motors, servos = {}, {}
	for _, c in drive:GetChildren() do
		if c:IsA("HingeConstraint") then
			if c.ActuatorType == Enum.ActuatorType.Motor then
				table.insert(motors, c)
			else
				table.insert(servos, c)
			end
		end
	end
	local CarCatalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CarCatalog"))
	local def = CarCatalog.byId[seat:GetAttribute("CarId")]
	if not def then
		return
	end
	-- os carros do pacote têm rodas de tamanhos diferentes (o CarBuilder grava o raio no assento);
	-- motor e turbo da Oficina mudam velocidade e força (também gravadas no assento)
	local radius, top, torque = seat:GetAttribute("WheelRadius"), seat:GetAttribute("TopSpeed"), seat:GetAttribute("Torque")
	local estalos = {}
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") and d.Name == "Estalo" then
			table.insert(estalos, d)
		end
	end
	current = {
		seat = seat,
		motors = motors,
		servos = servos,
		top = type(top) == "number" and top or def.topSpeed,
		torque = type(torque) == "number" and torque or def.torque,
		radius = type(radius) == "number" and radius or WHEEL_RADIUS,
		estalos = estalos,
	}
end

local function release()
	if current then
		for _, m in current.motors do
			m.AngularVelocity = 0
			m.MotorMaxTorque = 10000 -- trava as rodas (freio de estacionamento)
		end
		for _, s in current.servos do
			s.TargetAngle = 0
		end
	end
	current = nil
	player:SetAttribute("CarSpeed", 0)
end

local function onCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
		release()
		local sp = hum.SeatPart
		if sp and sp:IsA("VehicleSeat") then
			bind(sp)
		end
	end)
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

RunService.Heartbeat:Connect(function()
	local c = current
	if not c then
		return
	end
	local seat = c.seat
	if not seat.Parent then
		release()
		return
	end
	local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
	local speed = seat.AssemblyLinearVelocity:Dot(seat.CFrame.LookVector)
	player:SetAttribute("CarSpeed", math.floor(math.abs(speed) + 0.5))

	local targetW = FORWARD_SIGN * throttle * c.top / c.radius
	local torque = throttle == 0 and IDLE_TORQUE or c.torque
	for _, m in c.motors do
		m.AngularVelocity = targetW
		m.MotorMaxTorque = torque
	end

	-- escape da Oficina: estalos de fogo quando o motorista tira o pé em alta velocidade
	if #c.estalos > 0 and ultimoAcelerador > 0.5 and throttle <= 0 and speed > ESTALO_VELOCIDADE and os.clock() > proximoEstalo then
		proximoEstalo = os.clock() + 0.6
		for _, e in c.estalos do
			e:Emit(5)
		end
	end
	ultimoAcelerador = throttle

	local frac = math.clamp(math.abs(speed) / c.top, 0, 1)
	local maxAngle = MAX_STEER_SLOW + (MAX_STEER_FAST - MAX_STEER_SLOW) * frac
	for _, s in c.servos do
		s.TargetAngle = -steer * maxAngle -- direita = ângulo negativo em torno de +Y
	end
end)
