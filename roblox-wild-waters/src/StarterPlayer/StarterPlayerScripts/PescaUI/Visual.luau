-- Wild Waters: o mundo da pesca no cliente (de TODOS os jogadores, pelos atributos do Player que o ServidorPesca grava).
-- Story: WILD-PESCA. Boia (Part local) + linha (Beam da Ponta da vara até a boia), voo em arco, respingo e ondulações
-- no pouso, boia balançando, mordiscadas (mergulhos curtos), fisgada (afunda com respingo), briga (linha treme, boia
-- vem para perto, vara enverga girando o Transform das juntas Seg1..4), peixe na mão (pose segurando) e as poses
-- procedurais do braço (Motor6D C0, como o Poses do Roube um Carro): carregar (braço armado), lançar (chicote),
-- brigar (braços à frente tremendo), segurar (dois braços para cima). Do dono: prévia do arco e sombra do peixe.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local Pesca = require(RS.Shared.Pesca)
local Peixes = require(script.Parent.Peixes)
local P, V = Config.PESCA, Config.VARA
local Visual = {}

Visual.AJUSTES = { DISTANCIA = 220, ARMAR = -2.4, CHICOTE = 1.2, T_ARMAR = 0.12, T_CHICOTE = 0.16, T_VOLTA = 0.3, BRIGA = 1.1,
	SEGURA = 2.7, BALANCO = 0.06, MERGULHO = 0.28, AFUNDA = 0.7, PONTOS_ARCO = 12 }
local A = Visual.AJUSTES
local FUMACA = "rbxasset://textures/particles/smoke_main.dds"

--- Ângulo do braço direito t s depois do lance (armar -> chicote -> volta); nil = acabou.
function Visual.anguloLance(t)
	if t < 0 then return nil end
	if t < A.T_ARMAR then return A.ARMAR * (t / A.T_ARMAR) end
	t -= A.T_ARMAR
	if t < A.T_CHICOTE then return A.ARMAR + (A.CHICOTE - A.ARMAR) * (t / A.T_CHICOTE) end
	t -= A.T_CHICOTE
	if t < A.T_VOLTA then return A.CHICOTE * (1 - t / A.T_VOLTA) end
	return nil
end

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function ns(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function solta(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
end

local base = setmetatable({}, { __mode = "k" }) -- [Motor6D] = C0 original
local function girar(m, a)
	if not m then return end
	if not base[m] then base[m] = m.C0 end
	m.C0 = a and (CFrame.new(base[m].Position) * CFrame.Angles(a, 0, 0) * base[m].Rotation) or base[m]
end
local function juntas(ch)
	local j = {}
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("Motor6D") then
			if d.Name == "RightShoulder" or d.Name == "Right Shoulder" then j.dir = d end
			if d.Name == "LeftShoulder" or d.Name == "Left Shoulder" then j.esq = d end
		end
	end
	return j
end

--- ctx = { jogador (local), agora() (hora do servidor) } -> api { passo(dt), carregar(bool), previa(pontos, ok),
--- sombra(), dono(D, D0), splash(pos) }
function Visual.iniciar(ctx)
	local api = {}
	local pasta = nova("Folder", workspace, "PescaVisual")
	local por = {} -- [Player] = { boia, beam, fase, ... }
	local carregando = false
	local donoD, donoD0 = nil, nil

	local function respingo(pos, forte)
		local p = nova("Part", pasta, "Respingo", { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) })
		solta(p)
		local gotas = nova("ParticleEmitter", p, "Gotas", { Texture = FUMACA, Rate = 0, Lifetime = NumberRange.new(0.4, 0.7),
			Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -60, 0), Size = ns(0.35, 0.9),
			Transparency = ns(0.15, 1), Color = ColorSequence.new(Color3.fromRGB(236, 246, 246)), EmissionDirection = Enum.NormalId.Top })
		local onda = nova("ParticleEmitter", p, "Ondas", { Texture = FUMACA, Rate = 0, Lifetime = NumberRange.new(1.2, 1.8),
			Speed = NumberRange.new(0.05, 0.1), Size = ns(0.6, forte and 7 or 4.5), Transparency = ns(0.45, 1),
			Color = ColorSequence.new(Color3.fromRGB(214, 232, 228)), Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			EmissionDirection = Enum.NormalId.Top })
		gotas:Emit(forte and 26 or 14)
		onda:Emit(forte and 4 or 2)
		task.delay(2.5, function() p:Destroy() end)
	end
	api.splash = respingo

	local function boiaDe(plr)
		local s = por[plr]
		if s then return s end
		local b = nova("Part", pasta, "Boia_" .. plr.Name, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45),
			Color = Color3.fromRGB(226, 56, 44), Material = Enum.Material.SmoothPlastic })
		solta(b)
		local topo = nova("Part", b, "Topo", { Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Color = Color3.fromRGB(245, 245, 240),
			Material = Enum.Material.SmoothPlastic })
		solta(topo)
		local att = nova("Attachment", b, "Linha", { Position = Vector3.new(0, 0.2, 0) })
		local beam = nova("Beam", b, "Linha", { Attachment1 = att, Width0 = V.LINHA.LARGURA, Width1 = V.LINHA.LARGURA, Segments = 12,
			Color = ColorSequence.new(V.LINHA.COR), Transparency = NumberSequence.new(0.15), FaceCamera = true, LightInfluence = 1 })
		s = { boia = b, topo = topo, beam = beam, fase = "ocioso" }
		por[plr] = s
		return s
	end
	local function largar(plr)
		local s = por[plr]
		if not s then return end
		s.boia:Destroy()
		if s.peixe then s.peixe:Destroy() end
		por[plr] = nil
	end

	local function ferramenta(ch) return ch and ch:FindFirstChild(V.NOME) end

	local function poseJogador(plr, ch, fase, agora, t, s)
		local j = s.juntas
		if not j or not (j.dir and j.dir.Parent) then
			j = juntas(ch)
			s.juntas = j
		end
		local ini = plr:GetAttribute("PescaInicio") or 0
		local tens = plr:GetAttribute("PescaTensao") or 0
		if fase == "voo" then
			local a = Visual.anguloLance(agora - ini)
			girar(j.dir, a)
		elseif fase == "briga" then
			local tremor = math.sin(t * 38) * 0.05 * tens
			girar(j.dir, A.BRIGA + tremor)
			girar(j.esq, A.BRIGA * 0.8 - tremor)
		elseif fase == "segura" then
			girar(j.dir, A.SEGURA)
			girar(j.esq, A.SEGURA)
		elseif plr == ctx.jogador and carregando then
			girar(j.dir, A.ARMAR)
			girar(j.esq, nil)
		else
			girar(j.dir, nil)
			girar(j.esq, nil)
		end
	end

	local function envergar(tool, tens, t)
		if not tool then return end
		for k = 1, 4 do
			local seg = tool:FindFirstChild("Seg" .. k)
			local jt = seg and seg:FindFirstChild("Junta")
			if jt then jt.Transform = CFrame.Angles(-V.ENVERGAR[k] * tens * (1 + math.sin(t * 9 + k) * 0.08), 0, 0) end
		end
	end

	local function peixeNaMao(plr, ch, s, t)
		local esp = plr:GetAttribute("PescaPeixe")
		if not esp then
			if s.peixe then s.peixe:Destroy() s.peixe = nil end
			return
		end
		if not s.peixe then
			local m, ossos = Peixes.criar(esp, Peixes.escalaComp(esp, plr:GetAttribute("PescaComp") or 50))
			if not m then return end
			m.Parent = pasta
			s.peixe, s.ossosPeixe = m, ossos
		end
		local hrp = ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			local extra = Peixes.nadar(s.ossosPeixe, t, 1.8, esp) or CFrame.new()
			s.peixe:PivotTo(hrp.CFrame * CFrame.new(0, 2.6, -1.2) * CFrame.Angles(0, math.pi / 2, 0) * extra)
		end
	end

	local function passoJogador(plr, agora, t, dt)
		local ch = plr.Character
		local fase = plr:GetAttribute("Pesca") or "ocioso"
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if not hrp or (cam and (cam.CFrame.Position - hrp.Position).Magnitude > A.DISTANCIA) then
			largar(plr)
			return
		end
		local s = boiaDe(plr)
		local anterior = s.fase
		s.fase = fase
		local tool = ferramenta(ch)
		local ponta = tool and tool:FindFirstChild("Ponta", true)
		poseJogador(plr, ch, fase, agora, t, s)
		envergar(tool, fase == "briga" and (plr:GetAttribute("PescaTensao") or 0) or 0, t)
		peixeNaMao(plr, ch, s, t)
		local alvo = plr:GetAttribute("PescaAlvo")
		local ativa = alvo ~= nil and (fase == "voo" or fase == "espera" or fase == "fisgada" or fase == "briga")
		s.boia.Transparency = ativa and 0 or 1
		s.topo.Transparency = ativa and 0 or 1
		s.beam.Enabled = ativa and ponta ~= nil
		s.beam.Attachment0 = ponta
		if not ativa then return end
		local ini = plr:GetAttribute("PescaInicio") or agora
		local pos
		if fase == "voo" then
			local u = math.clamp((agora - ini) / math.max(0.1, plr:GetAttribute("PescaVoo") or 1), 0, 1)
			pos = Pesca.arco(ponta and ponta.WorldPosition or hrp.Position + Vector3.new(0, P.ALTURA_PONTA, 0), alvo, u)
			s.beam.CurveSize0, s.beam.CurveSize1 = 0, 0
		else
			if anterior == "voo" then respingo(alvo, false) end
			local y = alvo.Y + 0.08 + math.sin(t * 2.2) * A.BALANCO
			local mord = agora - (plr:GetAttribute("PescaMordida") or -100)
			if fase == "espera" and mord < 0.35 then
				y -= A.MERGULHO * (1 - mord / 0.35)
			end
			local xz = alvo
			if fase == "fisgada" then
				if anterior ~= "fisgada" then respingo(alvo, true) end
				y = alvo.Y - A.AFUNDA
				xz = alvo + Vector3.new(math.sin(t * 23) * 0.15, 0, math.cos(t * 19) * 0.15)
			elseif fase == "briga" then
				local tens = plr:GetAttribute("PescaTensao") or 0
				if plr == ctx.jogador and donoD and donoD0 then
					local d = Vector3.new(alvo.X - hrp.Position.X, 0, alvo.Z - hrp.Position.Z)
					local frac = math.clamp(donoD / math.max(1, donoD0), 0, 1.6)
					xz = Vector3.new(hrp.Position.X, alvo.Y, hrp.Position.Z) + d * frac
				end
				xz = xz + Vector3.new(math.sin(t * 7) * 0.6, 0, math.cos(t * 5) * 0.6)
				y = alvo.Y - 0.35 - tens * 0.3
				local tremor = V.LINHA.TREMOR * tens
				s.beam.CurveSize0, s.beam.CurveSize1 = math.sin(t * 31) * tremor, math.cos(t * 27) * tremor
			else
				s.beam.CurveSize0, s.beam.CurveSize1 = -1.2, 0 -- linha frouxa
			end
			pos = Vector3.new(xz.X, y, xz.Z)
		end
		s.boia.CFrame = CFrame.new(pos)
		s.topo.CFrame = CFrame.new(pos + Vector3.new(0, 0.18, 0))
	end

	-- prévia do arco (dono, carregando)
	local pontos = {}
	for i = 1, A.PONTOS_ARCO do
		local p = nova("Part", pasta, "Previa" .. i, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), Material = Enum.Material.Neon,
			Transparency = 1 })
		solta(p)
		pontos[i] = p
	end
	local alvoPrevia = nova("Part", pasta, "AlvoPrevia", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 2.4, 2.4), Material = Enum.Material.Neon,
		Transparency = 1 })
	solta(alvoPrevia)
	--- Mostra a prévia de a até b (nil = esconde); ok = cai na água (verde) ou não (vermelho).
	function api.previa(a, b, ok)
		local cor = ok and Color3.fromRGB(110, 240, 150) or Color3.fromRGB(240, 90, 80)
		for i, p in ipairs(pontos) do
			if a and b then
				p.CFrame = CFrame.new(Pesca.arco(a, b, i / (#pontos + 1)))
				p.Color = cor
				p.Transparency = 0.25
			else
				p.Transparency = 1
			end
		end
		if a and b then
			alvoPrevia.CFrame = CFrame.new(b + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			alvoPrevia.Color = cor
			alvoPrevia.Transparency = 0.45
		else
			alvoPrevia.Transparency = 1
		end
	end
	function api.carregar(sim) carregando = sim == true end
	function api.dono(D, D0) donoD, donoD0 = D, D0 end

	--- Sombra do peixe chegando na boia do dono (SOMBRA_ANTES s).
	function api.sombra()
		local alvo = ctx.jogador:GetAttribute("PescaAlvo")
		if not alvo then return end
		local m = Peixes.criar("carpa", 1.3)
		if not m then return end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then d.Color = Color3.fromRGB(10, 18, 16) end
			if d:IsA("SurfaceAppearance") then d.Color = Color3.fromRGB(20, 26, 24) end
		end
		m.Parent = pasta
		local ang = math.random() * 2 * math.pi
		local de = alvo + Vector3.new(math.cos(ang) * 7, -1.6, math.sin(ang) * 7)
		local para = alvo + Vector3.new(0, -1.1, 0)
		local t0 = os.clock()
		local ossos = require(RS.Shared.NadoPeixe).ossos(m, require(RS.Shared.NadoPeixe).CARPA)
		local conn
		conn = game:GetService("RunService").RenderStepped:Connect(function()
			local u = math.clamp((os.clock() - t0) / P.SOMBRA_ANTES, 0, 1)
			local pos = de:Lerp(para, u)
			local extra = Peixes.nadar(ossos, os.clock(), 1.2) or CFrame.new()
			m:PivotTo(CFrame.lookAt(pos, para + (para - de).Unit * 0.01) * extra)
			if os.clock() - t0 > P.SOMBRA_ANTES + 2.5 or (ctx.jogador:GetAttribute("Pesca") or "ocioso") == "ocioso" then
				conn:Disconnect()
				m:Destroy()
			end
		end)
	end

	--- Um quadro (RenderStepped).
	function api.passo(dt)
		local agora, t = ctx.agora(), os.clock()
		for _, plr in ipairs(Players:GetPlayers()) do
			local ok, err = pcall(passoJogador, plr, agora, t, dt)
			if not ok and not api.erro then
				api.erro = err
				warn("[PescaVisual] " .. tostring(err))
			end
		end
		for plr in pairs(por) do
			if plr.Parent == nil then largar(plr) end
		end
	end
	return api
end

return Visual
