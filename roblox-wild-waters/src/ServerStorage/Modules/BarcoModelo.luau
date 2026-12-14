-- Wild Waters: monta o barco inicial (jon14). Malha enviada pela Open Cloud (Ids.modelos.jon14, InsertService:LoadAsset,
-- como os carros do Roube um Carro); se falhar ou o id for 0, um casco de Parts (reserva). Story: WILD-FATIA.
-- Estrutura: Model "Barco" { Casco (PrimaryPart, colisão invisível) + malhas soldadas, EixoMotor (Motor6D MotorLeme)
-- com Motor_*, EixoHelice (Motor6D MotorHelice) com Propeller_Blades, VehicleSeat "Assento" (prompt Embarcar), Seat
-- "Passageiro" (prompt Sentar), Forca (VectorForce),
-- Alinhar (AlignOrientation), Popa/Proa (rastro, ondulação, borrifo), Som "Motor" }. Origem do CFrame = fundo do casco.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
local B = Config.BARCO
local BarcoModelo = {}

local FUMACA = "rbxasset://textures/particles/smoke_main.dds"
local MOTOR = { Motor_Metal = true, Motor_Plastic = true }
local HELICE = { Propeller_Blades = true }
local CENTRO_HULL_Y = 1.055 -- centro da caixa da malha Hull_Aluminium (fundo do casco = 0)

--- InsertService injetável (testes). carregar(id) -> Instance (o pacote) ou erro
BarcoModelo.carregar = function(id) return game:GetService("InsertService"):LoadAsset(id) end

local cacheMalha = nil -- Model com as MeshParts, ou false (falhou)
--- Malha do jon14 (uma vez por servidor). -> Model?, motivo
function BarcoModelo.malha()
	if cacheMalha ~= nil then return cacheMalha or nil, cacheMalha and "ok" or "falhou" end
	local id = (Ids.modelos or {})[B.NOME] or 0
	if id == 0 then
		cacheMalha = false
		return nil, "sem_id"
	end
	local ok, res = pcall(BarcoModelo.carregar, id)
	if not ok or not res then
		cacheMalha = false
		warn("[BarcoModelo] LoadAsset(" .. tostring(id) .. ") falhou: " .. tostring(res))
		return nil, "erro: " .. tostring(res)
	end
	cacheMalha = res
	return res, "ok"
end

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function solta(p) -- peça visual: sem massa e sem colisão
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end
local function soldar(a, b, pai) nova("WeldConstraint", pai or b, "Solda", { Part0 = a, Part1 = b }) end

--- Peças da malha, alinhadas ao barco em cf. -> { nome = MeshPart } ou nil
local function pecasDaMalha(malha, cf)
	local partes = {}
	for _, d in ipairs(malha:GetDescendants()) do
		if d:IsA("MeshPart") then partes[d.Name] = d end
	end
	local casco = partes.Hull_Aluminium or partes.Hull_Paint
	if not casco then return nil end
	-- correção de eixo: comprimento em Z e motor na popa (+Z)
	local fix = CFrame.new()
	if casco.Size.X > casco.Size.Z then fix = CFrame.Angles(0, math.pi / 2, 0) end
	local motor = partes.Motor_Plastic or partes.Motor_Metal
	if motor then
		local rel = (casco.CFrame * fix):PointToObjectSpace(motor.Position)
		if rel.Z < 0 then fix = fix * CFrame.Angles(0, math.pi, 0) end
	end
	local alvo = cf * CFrame.new(0, CENTRO_HULL_Y, 0)
	local base = casco.CFrame * fix
	local out = {}
	for nome, p in pairs(partes) do
		local c = p:Clone()
		c.CFrame = alvo * base:ToObjectSpace(p.CFrame)
		out[nome] = c
	end
	return out
end

local COR = { casco = Color3.fromRGB(64, 84, 62), aluminio = Color3.fromRGB(168, 172, 170), banco = Color3.fromRGB(132, 98, 66),
	motor = Color3.fromRGB(32, 34, 38) }
--- Casco de Parts (reserva quando a malha não carrega). Mesmos nomes da malha para o rig do motor.
local function pecasDeReserva(cf)
	local t = {}
	local function p(nome, tam, off, cor, mat, forma)
		local x = Instance.new("Part")
		x.Name = nome
		x.Size = tam
		x.CFrame = cf * off
		x.Color = cor
		x.Material = mat
		x.TopSurface = Enum.SurfaceType.Smooth
		x.BottomSurface = Enum.SurfaceType.Smooth
		if forma then x.Shape = forma end
		table.insert(t, x)
		return x
	end
	p("Hull_Paint", Vector3.new(5.2, 0.2, 12), CFrame.new(0, 0.1, 1), COR.casco, Enum.Material.Metal)
	for _, l in ipairs({ -1, 1 }) do
		p("Hull_Paint", Vector3.new(0.2, 1.9, 13.6), CFrame.new(l * 2.55, 1.05, 0.2), COR.casco, Enum.Material.Metal)
		p("Hull_Aluminium", Vector3.new(0.35, 0.18, 14), CFrame.new(l * 2.55, 2.05, 0), COR.aluminio, Enum.Material.Metal)
	end
	p("Hull_Paint", Vector3.new(5.2, 1.9, 0.25), CFrame.new(0, 1.05, 7), COR.casco, Enum.Material.Metal)
	local proa = p("Hull_Paint", Vector3.new(5.2, 1.9, 2.4), CFrame.new(0, 1.05, -6.2) * CFrame.Angles(0, math.pi, 0), COR.casco, Enum.Material.Metal)
	proa.Name = "Hull_Paint"
	for _, z in ipairs({ -3.5, 1.2, 6.2 }) do
		p("Seats_Wood", Vector3.new(4.9, 0.25, 1.1), CFrame.new(0, 1.6, z), COR.banco, Enum.Material.Wood)
	end
	p("Motor_Plastic", Vector3.new(1.2, 1.4, 1.8), CFrame.new(0, 2.2, 7.5), COR.motor, Enum.Material.SmoothPlastic)
	p("Motor_Metal", Vector3.new(0.5, 2.6, 0.6), CFrame.new(0, 0.4, 7.6), COR.motor, Enum.Material.Metal)
	p("Propeller_Blades", Vector3.new(0.2, 1.2, 0.3), CFrame.new(B.HUB_HELICE), COR.aluminio, Enum.Material.Metal)
	local out = {}
	for _, x in ipairs(t) do
		local n = x.Name
		if out[n] then
			local k = 2
			while out[n .. k] do k = k + 1 end
			out[n .. k] = x
		else
			out[n] = x
		end
	end
	return out
end

local function emissor(pai, nome, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = nome
	e.Texture = FUMACA
	e.Rate = 0
	e.LightInfluence = 1
	for k, v in pairs(props) do e[k] = v end
	e.Parent = pai
	return e
end
local function ns(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end

--- Cria um barco em cf (origem = fundo do casco). -> Model, origem ("malha" | "reserva")
function BarcoModelo.criar(cf)
	local m = Instance.new("Model")
	m.Name = "Barco"
	local meio = B.CASCO.Y / 2
	local casco = nova("Part", m, "Casco", { Size = B.CASCO, CFrame = cf * CFrame.new(0, meio, 0), Transparency = 1,
		CustomPhysicalProperties = PhysicalProperties.new(B.DENSIDADE, 0.3, 0.5, 1, 1), TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
	m.PrimaryPart = casco
	local function loc(v) return v - Vector3.new(0, meio, 0) end
	local malha = BarcoModelo.malha()
	local pecas = malha and pecasDaMalha(malha, cf)
	local origem = pecas and "malha" or "reserva"
	pecas = pecas or pecasDeReserva(cf)
	local eixoM = nova("Part", m, "EixoMotor", { Size = Vector3.new(0.4, 0.4, 0.4), CFrame = cf * CFrame.new(B.PIVO_MOTOR), Transparency = 1 })
	local eixoH = nova("Part", m, "EixoHelice", { Size = Vector3.new(0.4, 0.4, 0.4), CFrame = cf * CFrame.new(B.HUB_HELICE), Transparency = 1 })
	solta(eixoM)
	solta(eixoH)
	for nome, p in pairs(pecas) do
		solta(p)
		p.Parent = m
		local raiz = nome:gsub("%d+$", "")
		if MOTOR[raiz] then soldar(eixoM, p) elseif HELICE[raiz] then soldar(eixoH, p) else soldar(casco, p) end
	end
	nova("Motor6D", eixoM, "MotorLeme", { Part0 = casco, Part1 = eixoM, C0 = CFrame.new(loc(B.PIVO_MOTOR)) })
	nova("Motor6D", eixoH, "MotorHelice", { Part0 = eixoM, Part1 = eixoH, C0 = CFrame.new(B.HUB_HELICE - B.PIVO_MOTOR) })
	-- assento do piloto (cana do leme)
	local assento = nova("VehicleSeat", m, "Assento", { Size = Vector3.new(1.8, 0.2, 1.8), CFrame = cf * CFrame.new(B.ASSENTO - Vector3.new(0, 0.1, 0)),
		Transparency = 1, MaxSpeed = 0, Torque = 0, TurnSpeed = 0, HeadsUpDisplay = false })
	solta(assento)
	assento.CanTouch = true
	soldar(casco, assento)
	-- WILD-EXPERIENCIA: banco do passageiro (Seat comum, qualquer jogador) e prompts claros para subir a bordo
	local pass = nova("Seat", m, "Passageiro", { Size = Vector3.new(1.8, 0.2, 1.2), CFrame = cf * CFrame.new(B.PASSAGEIRO - Vector3.new(0, 0.1, 0)),
		Transparency = 1 })
	solta(pass)
	pass.CanTouch = true
	soldar(casco, pass)
	local function prompt(seat, nome, acao, objeto)
		local att = nova("Attachment", seat, "Prompt", { Position = Vector3.new(0, 1.6, 0) })
		return nova("ProximityPrompt", att, nome, { ActionText = acao, ObjectText = objeto, HoldDuration = 0,
			MaxActivationDistance = Config.SPAWNER.DIST_PROMPT, KeyboardKeyCode = Enum.KeyCode.E, RequiresLineOfSight = false })
	end
	prompt(assento, "Embarcar", "Embarcar", "Pilotar o Jon 14")
	prompt(pass, "Sentar", "Sentar", "Passageiro")
	-- física
	local centro = nova("Attachment", casco, "Centro")
	nova("VectorForce", casco, "Forca", { Attachment0 = centro, RelativeTo = Enum.ActuatorRelativeTo.World, ApplyAtCenterOfMass = true,
		Force = Vector3.new() })
	nova("AlignOrientation", casco, "Alinhar", { Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = centro,
		MaxTorque = B.ALINHAR.TORQUE, Responsiveness = B.ALINHAR.RESPOSTA, CFrame = CFrame.new(-cf.Position) * cf })
	-- rastro: espuma e ondulações na popa, borrifo na proa (o cliente liga pela velocidade)
	local popa = nova("Attachment", casco, "Popa", { Position = loc(Vector3.new(0, 0.35, 7.6)) })
	local proa = nova("Attachment", casco, "Proa", { Position = loc(Vector3.new(0, 0.6, -6.8)) })
	emissor(popa, "Espuma", { Lifetime = NumberRange.new(2.5, 3.6), Speed = NumberRange.new(0.3, 1), Size = ns(1.4, 4.2),
		Transparency = ns(0.25, 1), Color = ColorSequence.new(Color3.fromRGB(236, 244, 242)), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, SpreadAngle = Vector2.new(20, 20), Rotation = NumberRange.new(0, 360) })
	emissor(popa, "Ondulacao", { Lifetime = NumberRange.new(2.2, 3), Speed = NumberRange.new(0.1, 0.2), Size = ns(2, 11),
		Transparency = ns(0.55, 1), Color = ColorSequence.new(Color3.fromRGB(200, 222, 214)), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = NumberRange.new(0, 360) })
	emissor(proa, "Borrifo", { Lifetime = NumberRange.new(0.45, 0.7), Speed = NumberRange.new(7, 12), Size = ns(0.5, 1.4),
		Transparency = ns(0.2, 1), Color = ColorSequence.new(Color3.fromRGB(240, 248, 248)), EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(35, 15), Acceleration = Vector3.new(0, -90, 0) })
	local som = Config.BARCO.SOM
	local idSom = (Ids.sons or {}).motor or 0
	nova("Sound", casco, "Motor", { SoundId = idSom ~= 0 and ("rbxassetid://" .. idSom) or "", Looped = true, Volume = som.VOLUME,
		PlaybackSpeed = som.PITCH_MIN, RollOffMaxDistance = 160, RollOffMinDistance = 12 }) -- TODO som do motor: id 0 até escolhermos um livre
	m:SetAttribute("Barco", B.NOME)
	m:SetAttribute("Origem", origem)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return m, origem
end

--- Só para testes: esquece a malha em cache.
function BarcoModelo._reiniciar() cacheMalha = nil end

return BarcoModelo
