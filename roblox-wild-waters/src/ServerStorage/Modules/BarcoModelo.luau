-- Wild Waters: monta o barco inicial (jon14). Malha enviada pela Open Cloud (Ids.modelos.jon14, InsertService:LoadAsset,
-- como os carros do Roube um Carro); se falhar ou o id for 0, um casco de Parts (reserva). Story: WILD-FATIA.
-- Estrutura: Model "Barco" { Casco (PrimaryPart, colisão invisível) + malhas soldadas, EixoMotor (Motor6D MotorLeme)
-- com Motor_*, EixoHelice (Motor6D MotorHelice) com Propeller_Blades, VehicleSeat "Assento" (prompt Embarcar), Seat
-- "Passageiro" (prompt Sentar), Forca (VectorForce),
-- Alinhar (AlignOrientation), Popa/Proa (rastro, ondulação, borrifo), Som "Motor" }. Origem do CFrame = fundo do casco.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Ids = require(RS.Shared.Ids)
local Loja = require(RS.Shared.Loja)
local B = Config.BARCO
-- WILD-LOJAS: criar(cf, chave) monta o barco do catálogo (Config.LOJA.BARCOS): malha Ids.modelos[item.modelo]; casco,
-- assentos e física (atributo "Barco" -> Loja.paramsBarco no ControleBarco) escalados pelo item. Malha sem as peças
-- Hull_* do jon14 = todas as MeshParts soldadas ao casco, alinhadas pela caixa (sem rig de motor). vitrine(chave) =
-- só as peças visuais (ViewportFrame da loja).
-- WILD-BARCOS: barco com números em Shared/BarcosDados (gerado dos <barco>_info.json; o upload descarta os empties de
-- assento/rastro): malhas no centro de caixa do info (rotação do upload corrigida pelo melhor encaixe), todas sem massa e
-- sem colisão; Casco = caixa de colisão do info (uma Part invisível, nada enrosca); VehicleSeat/Seats nos bancos do info;
-- EixoMotor[n]/EixoHelice[n] por motor (hélice fixa no casco quando heliceGiraComMotor = false: leme da traineira);
-- Popa/Proa na esteira/proa do info, rastro escalado pela boca. jon14 (sem dados) segue exatamente o caminho antigo.
local BarcoModelo = {}

local FUMACA = "rbxasset://textures/particles/smoke_main.dds"
local MOTOR = { Motor_Metal = true, Motor_Plastic = true }
local HELICE = { Propeller_Blades = true }
local CENTRO_HULL_Y = 1.055 -- centro da caixa da malha Hull_Aluminium (fundo do casco = 0)

--- InsertService injetável (testes). carregar(id) -> Instance (o pacote) ou erro
BarcoModelo.carregar = function(id) return game:GetService("InsertService"):LoadAsset(id) end

local cacheMalha = {} -- [modelo] = Model com as MeshParts, ou false (falhou)
--- Malha de um barco (uma vez por servidor). modelo = chave em Ids.modelos (padrão: o jon14). -> Model?, motivo
function BarcoModelo.malha(modelo)
	modelo = modelo or B.NOME
	local c = cacheMalha[modelo]
	if c ~= nil then return c or nil, c and "ok" or "falhou" end
	local id = (Ids.modelos or {})[modelo] or 0
	if id == 0 then
		cacheMalha[modelo] = false
		return nil, "sem_id"
	end
	local ok, res = pcall(BarcoModelo.carregar, id)
	if not ok or not res then
		cacheMalha[modelo] = false
		warn("[BarcoModelo] LoadAsset(" .. tostring(id) .. ") falhou: " .. tostring(res))
		return nil, "erro: " .. tostring(res)
	end
	cacheMalha[modelo] = res
	return res, "ok"
end

--- Malha de outro barco sem as peças do jon14: todas as MeshParts, comprimento em Z, fundo em y 0, centrada em cf.
local function pecasGenericas(malha, cf)
	local partes = {}
	for _, d in ipairs(malha:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(partes, d) end
	end
	if #partes == 0 then return nil end
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(partes) do
		local h = p.Size / 2
		lo = Vector3.new(math.min(lo.X, p.Position.X - h.X), math.min(lo.Y, p.Position.Y - h.Y), math.min(lo.Z, p.Position.Z - h.Z))
		hi = Vector3.new(math.max(hi.X, p.Position.X + h.X), math.max(hi.Y, p.Position.Y + h.Y), math.max(hi.Z, p.Position.Z + h.Z))
	end
	local centro = Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	local fix = (hi.X - lo.X) > (hi.Z - lo.Z) and CFrame.Angles(0, math.pi / 2, 0) or CFrame.new()
	local base = CFrame.new(centro) * fix
	local out = {}
	for i, p in ipairs(partes) do
		local c = p:Clone()
		c.CFrame = cf * base:ToObjectSpace(p.CFrame)
		out[p.Name .. "_" .. i] = c
	end
	return out
end

-- giros possíveis do upload (o GLB sai em Y para cima; só pode ter girado em torno de Y)
local GIROS = { CFrame.new(), CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0) }
--- WILD-BARCOS: malha de um barco com dados: cada MeshPart no centro de caixa do info (origem = fundo do casco em cf).
--- O giro do upload sai do melhor encaixe entre o layout carregado e o do info; o resíduo (studs) prova o encaixe.
--- -> { nome = MeshPart }, resíduo máximo | nil
local function pecasComDados(malha, cf, D)
	local partes = {}
	for _, d in ipairs(malha:GetDescendants()) do
		if d:IsA("MeshPart") then table.insert(partes, d) end
	end
	local ref
	for _, p in ipairs(partes) do
		if D.centros[p.Name] and (not ref or p.Name == "Hull_Paint") then ref = p end
	end
	if not ref then return nil end
	local cRef = D.centros[ref.Name]
	local giro, erroMin = GIROS[1], math.huge
	for _, F in ipairs(GIROS) do
		local e = 0
		for _, p in ipairs(partes) do
			local c = D.centros[p.Name]
			if c then e = e + ((F * (p.Position - ref.Position)) - (c - cRef)).Magnitude ^ 2 end
		end
		if e < erroMin then giro, erroMin = F, e end
	end
	local out, residuo = {}, 0
	for _, p in ipairs(partes) do
		local rel = giro * (p.Position - ref.Position)
		local c = D.centros[p.Name]
		if c then residuo = math.max(residuo, (rel - (c - cRef)).Magnitude) end
		local x = p:Clone()
		x.CFrame = cf * CFrame.new(c or (cRef + rel)) * (giro * p.CFrame.Rotation)
		local nome = p.Name
		if out[nome] then nome = nome .. "_" .. #partes end
		out[nome] = x
	end
	return out, residuo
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

--- Peças visuais do barco do item em cf. -> { nome = BasePart }, origem ("malha" | "reserva")
local function pecasDoItem(it, cf, P)
	local malha = BarcoModelo.malha(it.modelo)
	local pecas, residuo
	if malha and P.DADOS then pecas, residuo = pecasComDados(malha, cf, P.DADOS) end
	pecas = pecas or (malha and (pecasDaMalha(malha, cf) or pecasGenericas(malha, cf)))
	if pecas then return pecas, "malha", residuo end
	pecas = pecasDeReserva(cf)
	local esc = P.ESCALA
	if esc.X ~= 1 or esc.Y ~= 1 or esc.Z ~= 1 then -- reserva de outro barco: o casco de Parts escalado e na cor do item
		for nome, p in pairs(pecas) do
			local l = cf:ToObjectSpace(p.CFrame)
			p.Size = Vector3.new(p.Size.X * esc.X, p.Size.Y * esc.Y, p.Size.Z * esc.Z)
			p.CFrame = cf * CFrame.new(l.X * esc.X, l.Y * esc.Y, l.Z * esc.Z) * (l - l.Position)
			if nome:find("^Hull_Paint") then p.Color = it.cor or p.Color end
		end
	end
	return pecas, "reserva"
end

--- Só as peças visuais (ancoradas, sem colisão) para a vitrine da loja. -> Model (origem = fundo do casco)
function BarcoModelo.vitrine(chave)
	local it = Loja.item("barcos", chave) or Loja.inicial("barcos")
	local m = Instance.new("Model")
	m.Name = it.id
	local pecas, origem = pecasDoItem(it, CFrame.new(), Loja.paramsBarco(it.id))
	for _, p in pairs(pecas) do
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = m
	end
	m:SetAttribute("Origem", origem)
	return m
end

--- Cria um barco em cf (origem = fundo do casco). chave = id em Config.LOJA.BARCOS (nil = jon14).
--- -> Model, origem ("malha" | "reserva")
function BarcoModelo.criar(cf, chave)
	local it = Loja.item("barcos", chave) or Loja.inicial("barcos")
	local P = Loja.paramsBarco(it.id)
	local D = P.DADOS -- WILD-BARCOS: nil no jon14 (caminho antigo, intacto)
	local esc = P.ESCALA
	local function escalar(v) return Vector3.new(v.X * esc.X, v.Y * esc.Y, v.Z * esc.Z) end
	local m = Instance.new("Model")
	m.Name = "Barco"
	local meio = P.CASCO.Y / 2
	local casco = nova("Part", m, "Casco", { Size = P.CASCO, CFrame = cf * CFrame.new(0, meio, 0), Transparency = 1,
		CustomPhysicalProperties = PhysicalProperties.new(B.DENSIDADE, 0.3, 0.5, 1, 1), TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
	m.PrimaryPart = casco
	local function loc(v) return v - Vector3.new(0, meio, 0) end
	local pecas, origem, residuo = pecasDoItem(it, cf, P)
	if D then
		-- um eixo de leme e um de hélice por motor; malha do motor no eixo do leme, pás no eixo da hélice
		local dono = {}
		for n, mo in ipairs(D.motores) do
			local suf = n == 1 and "" or tostring(n)
			local eixoM = nova("Part", m, "EixoMotor" .. suf, { Size = Vector3.new(0.4, 0.4, 0.4), CFrame = cf * CFrame.new(mo.pivo), Transparency = 1 })
			local eixoH = nova("Part", m, "EixoHelice" .. suf, { Size = Vector3.new(0.4, 0.4, 0.4), CFrame = cf * CFrame.new(mo.hub), Transparency = 1 })
			solta(eixoM)
			solta(eixoH)
			nova("Motor6D", eixoM, "MotorLeme", { Part0 = casco, Part1 = eixoM, C0 = CFrame.new(loc(mo.pivo)) })
			if mo.heliceGiraComMotor then
				nova("Motor6D", eixoH, "MotorHelice", { Part0 = eixoM, Part1 = eixoH, C0 = CFrame.new(mo.hub - mo.pivo) })
			else -- hélice fixa no casco (traineira: só o leme gira)
				nova("Motor6D", eixoH, "MotorHelice", { Part0 = casco, Part1 = eixoH, C0 = CFrame.new(loc(mo.hub)) })
			end
			for _, nome in ipairs(mo.malhas) do dono[nome] = HELICE[nome:gsub("%d+$", "")] and eixoH or eixoM end
		end
		for nome, p in pairs(pecas) do
			solta(p)
			p.Parent = m
			soldar(dono[nome] or casco, p)
		end
	else
		local pivoMotor, hubHelice = escalar(B.PIVO_MOTOR), escalar(B.HUB_HELICE)
		local eixoM = nova("Part", m, "EixoMotor", { Size = Vector3.new(0.4, 0.4, 0.4), CFrame = cf * CFrame.new(pivoMotor), Transparency = 1 })
		local eixoH = nova("Part", m, "EixoHelice", { Size = Vector3.new(0.4, 0.4, 0.4), CFrame = cf * CFrame.new(hubHelice), Transparency = 1 })
		solta(eixoM)
		solta(eixoH)
		for nome, p in pairs(pecas) do
			solta(p)
			p.Parent = m
			local raiz = nome:gsub("%d+$", "")
			if MOTOR[raiz] then soldar(eixoM, p) elseif HELICE[raiz] then soldar(eixoH, p) else soldar(casco, p) end
		end
		nova("Motor6D", eixoM, "MotorLeme", { Part0 = casco, Part1 = eixoM, C0 = CFrame.new(loc(pivoMotor)) })
		nova("Motor6D", eixoH, "MotorHelice", { Part0 = eixoM, Part1 = eixoH, C0 = CFrame.new(hubHelice - pivoMotor) })
	end
	-- assento do piloto (cana do leme)
	local posPiloto = D and D.motorista or escalar(B.ASSENTO)
	local assento = nova("VehicleSeat", m, "Assento", { Size = Vector3.new(1.8, 0.2, 1.8), CFrame = cf * CFrame.new(posPiloto - Vector3.new(0, 0.1, 0)),
		Transparency = 1, MaxSpeed = 0, Torque = 0, TurnSpeed = 0, HeadsUpDisplay = false })
	solta(assento)
	assento.CanTouch = true
	soldar(casco, assento)
	-- WILD-EXPERIENCIA: banco do passageiro (Seat comum, qualquer jogador) e prompts claros para subir a bordo
	-- WILD-LOJAS: assentos do item = piloto + passageiros (Passageiro, Passageiro2...) ao longo do convés
	-- WILD-BARCOS: com dados, um Seat em cada banco do modelo (a contagem sai dos bancos)
	local posPass = {}
	if D then
		posPass = D.passageiros
	else
		local nPass = math.max(1, (it.assentos or 2) - 1)
		local pp = escalar(B.PASSAGEIRO)
		for i = 1, nPass do
			local z = pp.Z + (i - 1) * (P.CASCO.Z * 0.6) / math.max(1, nPass) -- da frente para trás, antes do piloto
			local x = (nPass > 2 and i % 2 == 0) and P.CASCO.X * 0.22 or 0
			posPass[i] = Vector3.new(x, pp.Y, z)
		end
	end
	local passageiros = {}
	for i, pos in ipairs(posPass) do
		local s2 = nova("Seat", m, i == 1 and "Passageiro" or ("Passageiro" .. i), { Size = Vector3.new(1.8, 0.2, 1.2),
			CFrame = cf * CFrame.new(pos - Vector3.new(0, 0.1, 0)), Transparency = 1 })
		solta(s2)
		s2.CanTouch = true
		soldar(casco, s2)
		table.insert(passageiros, s2)
	end
	local distPrompt = Config.SPAWNER.DIST_PROMPT * (D and math.max(1, D.comprimento / B.CASCO.Z) or 1)
	local function prompt(seat, nome, acao, objeto)
		local att = nova("Attachment", seat, "Prompt", { Position = Vector3.new(0, 1.6, 0) })
		return nova("ProximityPrompt", att, nome, { ActionText = acao, ObjectText = objeto, HoldDuration = 0,
			MaxActivationDistance = distPrompt, KeyboardKeyCode = Enum.KeyCode.E, RequiresLineOfSight = false })
	end
	prompt(assento, "Embarcar", "Embarcar", "Pilotar o " .. it.nome)
	for _, s2 in ipairs(passageiros) do prompt(s2, "Sentar", "Sentar", "Passageiro") end
	-- física
	local centro = nova("Attachment", casco, "Centro")
	nova("VectorForce", casco, "Forca", { Attachment0 = centro, RelativeTo = Enum.ActuatorRelativeTo.World, ApplyAtCenterOfMass = true,
		Force = Vector3.new() })
	nova("AlignOrientation", casco, "Alinhar", { Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = centro,
		MaxTorque = B.ALINHAR.TORQUE, Responsiveness = B.ALINHAR.RESPOSTA, CFrame = CFrame.new(-cf.Position) * cf })
	-- rastro: espuma e ondulações na popa, borrifo na proa (o cliente liga pela velocidade); WILD-BARCOS: na esteira e
	-- na proa do modelo, tamanhos escalados pela boca (k = 1 no jon14)
	local k = P.RASTRO_ESCALA or 1
	local popa = nova("Attachment", casco, "Popa", { Position = loc(D and D.esteira or escalar(Vector3.new(0, 0.35, 7.6))) })
	local proa = nova("Attachment", casco, "Proa", { Position = loc(D and D.proa or escalar(Vector3.new(0, 0.6, -6.8))) })
	emissor(popa, "Espuma", { Lifetime = NumberRange.new(2.5, 3.6), Speed = NumberRange.new(0.3, 1), Size = ns(1.4 * k, 4.2 * k),
		Transparency = ns(0.25, 1), Color = ColorSequence.new(Color3.fromRGB(236, 244, 242)), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, SpreadAngle = Vector2.new(20, 20), Rotation = NumberRange.new(0, 360) })
	emissor(popa, "Ondulacao", { Lifetime = NumberRange.new(2.2, 3), Speed = NumberRange.new(0.1, 0.2), Size = ns(2 * k, 11 * k),
		Transparency = ns(0.55, 1), Color = ColorSequence.new(Color3.fromRGB(200, 222, 214)), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rotation = NumberRange.new(0, 360) })
	emissor(proa, "Borrifo", { Lifetime = NumberRange.new(0.45, 0.7), Speed = NumberRange.new(7 * math.sqrt(k), 12 * math.sqrt(k)),
		Size = ns(0.5 * k, 1.4 * k), Transparency = ns(0.2, 1), Color = ColorSequence.new(Color3.fromRGB(240, 248, 248)),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 15), Acceleration = Vector3.new(0, -90, 0) })
	local som = Config.BARCO.SOM
	local idSom = (Ids.sons or {}).motor or 0
	nova("Sound", casco, "Motor", { SoundId = idSom ~= 0 and ("rbxassetid://" .. idSom) or "", Looped = true, Volume = som.VOLUME,
		PlaybackSpeed = som.PITCH_MIN, RollOffMaxDistance = 160, RollOffMinDistance = 12 }) -- TODO som do motor: id 0 até escolhermos um livre
	m:SetAttribute("Barco", it.id)
	m:SetAttribute("VMax", P.VMAX)
	m:SetAttribute("Origem", origem)
	if D then
		m:SetAttribute("Rastro", k) -- o cliente multiplica as partículas/s
		m:SetAttribute("Conves", P.CONVES) -- em pé no convés (local ao Casco): Barcos.desembarcar
		if residuo then m:SetAttribute("EncaixeMalha", residuo) end -- studs: layout carregado x info (smoke)
	end
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return m, origem
end

--- Só para testes: esquece a malha em cache.
function BarcoModelo._reiniciar() cacheMalha = {} end

return BarcoModelo
