-- Poses procedurais (G4a; design/brief-v2.md §1; Story: ROUBE-V2-G2). Sem animação enviada: cada cliente gira o C0 dos
-- Motor6D localmente (ombro/quadril; o Animator mexe no Transform, então as duas coisas se somam e nada é replicado):
--   - arremesso: braço direito vai para trás e por cima da cabeça e chicoteia para a frente (0,55 s); segurando o
--     medidor, o braço fica armado atrás;
--   - carregar: os dois braços para cima segurando o carro (atributo Carregando de qualquer jogador);
--   - atordoado: estrelas girando sobre a cabeça (AtordoadoAte);
--   - dono (rig R6 do servidor): corre (persegue), anda (volta), braços para cima tremendo (susto), parado = base;
--   - sniper mirando: o policial gira para o alvo;
--   - v3 voo até a chave (atributos VooInicio/VooFim): decolagem com os braços para trás e joelhos dobrados, no ar os
--     braços esticados para cima (com o corpo deitado pelo servidor = para a frente, estilo super-herói) e as pernas
--     juntas para trás, no pouso os braços abrem para a frente e as pernas vêm à frente (Poses.anguloVoo).
-- ROUBE-BONITO-FX: comemoração depois de entregar (Poses.comemorar: aceno com o braço direito e os dois braços para cima
-- no fim, Config.FX.COMEMORA_T) e carregar mais vivo (braços acompanham o balanço do carro, UI/Juice).
-- Funciona em R6 e R15: a rotação é feita no espaço do tronco, em volta do ponto da junta.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Poses = {}

Poses.AJUSTES = { DISTANCIA = 160, ARMAR = -2.6, CHICOTE = -5.08, FIM = -2 * math.pi, T_ARMAR = 0.15, T_CHICOTE = 0.12, T_VOLTA = 0.28,
	BRACO_CIMA = 2.85, CORRE_FREQ = 11, CORRE_AMP = 0.95, ANDA_FREQ = 6, ANDA_AMP = 0.5 }
local A = Poses.AJUSTES
--- Pose do voo (rad, positivo = para a frente). DECOLA/POUSA vêm de Config.VOO.
Poses.AJUSTES.VOO = { DECOLA_BRACO = -0.9, DECOLA_PERNA = 0.55, AR_BRACO = 3.0, AR_PERNA = -0.25, AR_ONDA = 0.12, AR_FREQ = 9,
	POUSA_BRACO = 1.5, POUSA_PERNA = 0.4, DEPOIS = 0.25 }

--- Braços na comemoração em t (s desde o início, até `dur`): -> dir, esq (rad) ou nil (acabou).
--- Primeira metade: acena com a direita; segunda: os dois braços para cima pulando ("uhul!").
function Poses.anguloComemora(t: number, dur: number)
	if t < 0 or t >= dur then return nil end
	if t < dur * 0.55 then return A.BRACO_CIMA - 0.25 + math.sin(t * 14) * 0.35, 0 end
	local s = math.abs(math.sin(t * 10)) * 0.25
	return A.BRACO_CIMA - s, A.BRACO_CIMA - s
end

--- Ângulos das juntas no voo em u (0..1, > 1 = logo depois do pouso) e no tempo t (s, para a onda no ar).
--- -> { dir, esq, qdir, qesq } ou nil (sem pose de voo). VC = Config.VOO.
function Poses.anguloVoo(u: number?, t: number, VC)
	local P = A.VOO
	if not u or u < 0 or u > 1 + P.DEPOIS then return nil end
	if u < VC.DECOLA then
		local k = u / VC.DECOLA
		return { dir = P.DECOLA_BRACO * k, esq = P.DECOLA_BRACO * k, qdir = P.DECOLA_PERNA * (1 - k), qesq = P.DECOLA_PERNA * (1 - k) }
	elseif u <= VC.POUSA then
		local o = math.sin(t * P.AR_FREQ) * P.AR_ONDA
		return { dir = P.AR_BRACO + o, esq = P.AR_BRACO - o, qdir = P.AR_PERNA - o, qesq = P.AR_PERNA + o }
	end
	local k = math.clamp((u - VC.POUSA) / (1 - VC.POUSA), 0, 1)
	return { dir = P.AR_BRACO + (P.POUSA_BRACO - P.AR_BRACO) * k, esq = P.AR_BRACO + (P.POUSA_BRACO - P.AR_BRACO) * k,
		qdir = P.AR_PERNA + (P.POUSA_PERNA - P.AR_PERNA) * k, qesq = P.AR_PERNA + (P.POUSA_PERNA - P.AR_PERNA) * k }
end

local base = setmetatable({}, { __mode = "k" }) -- [Motor6D] = C0 original

--- C0 com a junta girada `a` rad em volta do eixo X do tronco (Part0), no ponto da junta. Positivo = para a frente.
function Poses.girar(c0: CFrame, a: number): CFrame
	return CFrame.new(c0.Position) * CFrame.Angles(a, 0, 0) * c0.Rotation
end

--- Ângulo do braço direito no tempo t (s) do arremesso (armar -> chicote -> volta); nil = acabou.
function Poses.anguloArremesso(t: number): number?
	if t < 0 then return 0 end
	if t < A.T_ARMAR then return A.ARMAR * (t / A.T_ARMAR) end
	t = t - A.T_ARMAR
	if t < A.T_CHICOTE then return A.ARMAR + (A.CHICOTE - A.ARMAR) * (t / A.T_CHICOTE) end
	t = t - A.T_CHICOTE
	if t < A.T_VOLTA then return A.CHICOTE + (A.FIM - A.CHICOTE) * (t / A.T_VOLTA) end
	return nil
end

local NOMES = {
	dir = { "RightShoulder", "Right Shoulder" }, esq = { "LeftShoulder", "Left Shoulder" },
	qdir = { "RightHip", "Right Hip" }, qesq = { "LeftHip", "Left Hip" },
}
--- Motor6D das juntas do personagem/rig: { dir, esq, qdir, qesq } (as que existirem).
function Poses.juntas(modelo)
	local j = {}
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("Motor6D") then
			for k, ns in pairs(NOMES) do
				if d.Name == ns[1] or d.Name == ns[2] then j[k] = d end
			end
		end
	end
	return j
end

local function aplicar(m, a)
	if not m then return end
	if not base[m] then base[m] = m.C0 end
	m.C0 = a and Poses.girar(base[m], a) or base[m]
end

function Poses.criar(ctx)
	local Config = ctx.Config
	local eu = ctx.jogador
	local cache = setmetatable({}, { __mode = "k" }) -- [modelo] = juntas
	local function juntasDe(m)
		local j = cache[m]
		if not j or not (j.dir and j.dir.Parent) then
			j = Poses.juntas(m)
			cache[m] = j
		end
		return j
	end
	local arremessos = {} -- [userId] = os.clock() do início
	local armado = false
	local estrelas = setmetatable({}, { __mode = "k" }) -- [character] = BillboardGui
	local voou = setmetatable({}, { __mode = "k" }) -- [character] = true enquanto a pose de voo mexe nas pernas
	local comemora = {} -- [userId] = os.clock() do início
	local FXC = Config.FX

	--- Comemoração do jogador userId (o carro dele caiu na vaga: UI/Chegada).
	function Poses.comemorar(userId: number) comemora[userId] = os.clock() end
	function Poses.comemorando(userId: number): boolean
		local c = comemora[userId]
		return c ~= nil and os.clock() - c < (FXC and FXC.COMEMORA_T or 2)
	end

	--- Começa a animação de arremesso do jogador userId (evento Chave).
	function Poses.arremessar(userId: number)
		arremessos[userId] = os.clock()
		if userId == eu.UserId then armado = false end
	end
	--- Braço armado enquanto o jogador local segura o medidor.
	function Poses.preparar(sim: boolean) armado = sim == true end

	local function pertoDaCamera(pos)
		local cam = workspace.CurrentCamera
		return not cam or (cam.CFrame.Position - pos).Magnitude <= A.DISTANCIA
	end

	local function estrela(ch, sim, t)
		local bb = estrelas[ch]
		if sim and not bb then
			local cabeca = ch:FindFirstChild("Head")
			if not cabeca then return end
			bb = Instance.new("BillboardGui")
			bb.Name = "Estrelas"
			bb.Size = UDim2.fromOffset(70, 30)
			bb.StudsOffset = Vector3.new(0, 2.4, 0)
			bb.Adornee = cabeca
			bb.Parent = cabeca
			local l = Instance.new("TextLabel")
			l.Name = "Texto"
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = 1
			l.TextScaled = true
			l.Text = "⭐💫⭐"
			l.Parent = bb
			estrelas[ch] = bb
		elseif not sim and bb then
			bb:Destroy()
			estrelas[ch] = nil
		end
		if bb then bb.Texto.Rotation = math.sin(t * 6) * 25 end
	end

	local function poseJogador(p, agora, t)
		local ch = p.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not hrp or not pertoDaCamera(hrp.Position) then return end
		local j = juntasDe(ch)
		local carregando = (p:GetAttribute("Carregando") or "") ~= ""
		local inicio = arremessos[p.UserId]
		local aArr = inicio and Poses.anguloArremesso(os.clock() - inicio)
		if inicio and not aArr then arremessos[p.UserId] = nil end
		local vi, vf = p:GetAttribute("VooInicio") or 0, p:GetAttribute("VooFim") or 0
		local pouso = p:GetAttribute("VooPousoEm") or 0
		local uVoo = nil
		if vf > vi and vi > 0 then uVoo = math.clamp((agora - vi) / (vf - vi), 0, 1)
		elseif pouso > 0 and agora - pouso < A.VOO.DEPOIS then uVoo = 1 + (agora - pouso) end
		local aVoo = Config.VOO and Poses.anguloVoo(uVoo, t, Config.VOO)
		if aVoo and not carregando then
			aplicar(j.dir, aVoo.dir)
			aplicar(j.esq, aVoo.esq)
			aplicar(j.qdir, aVoo.qdir)
			aplicar(j.qesq, aVoo.qesq)
			voou[ch] = true
		elseif carregando then
			local bal = FXC and math.sin(t * FXC.BALANCO_FREQ * 0.5) * 0.08 or 0 -- segue a inclinação do carro (UI/Juice)
			aplicar(j.dir, A.BRACO_CIMA + bal)
			aplicar(j.esq, A.BRACO_CIMA - bal)
		elseif comemora[p.UserId] and Poses.anguloComemora(os.clock() - comemora[p.UserId], FXC and FXC.COMEMORA_T or 2) then
			local d, e = Poses.anguloComemora(os.clock() - comemora[p.UserId], FXC and FXC.COMEMORA_T or 2)
			aplicar(j.dir, d)
			aplicar(j.esq, e ~= 0 and e or nil)
		elseif aArr then
			aplicar(j.dir, aArr)
			aplicar(j.esq, -aArr * 0.25)
		elseif p == eu and armado then
			aplicar(j.dir, A.ARMAR)
			aplicar(j.esq, 0.6)
		else
			aplicar(j.dir, nil)
			aplicar(j.esq, nil)
		end
		if voou[ch] and not aVoo then -- fim do voo: pernas voltam à base
			aplicar(j.qdir, nil)
			aplicar(j.qesq, nil)
			voou[ch] = nil
		end
		estrela(ch, (p:GetAttribute("AtordoadoAte") or 0) > agora, t)
	end

	local function poseDono(d, t)
		local e = d:GetAttribute("Estado")
		local hrp = d.PrimaryPart
		if not hrp or not pertoDaCamera(hrp.Position) then return end
		local j = juntasDe(d)
		if e == "persegue" or e == "volta" then
			local f, amp = A.CORRE_FREQ, A.CORRE_AMP
			if e == "volta" then f, amp = A.ANDA_FREQ, A.ANDA_AMP end
			local s = math.sin(t * f) * amp
			aplicar(j.qdir, s)
			aplicar(j.qesq, -s)
			aplicar(j.dir, -s * 0.9)
			aplicar(j.esq, s * 0.9)
		elseif e == "susto" then
			local tremor = math.sin(t * 40) * 0.12
			aplicar(j.dir, A.BRACO_CIMA + tremor)
			aplicar(j.esq, A.BRACO_CIMA - tremor)
			aplicar(j.qdir, nil)
			aplicar(j.qesq, nil)
		else
			for _, k in ipairs({ "dir", "esq", "qdir", "qesq" }) do aplicar(j[k], nil) end
			cache[d] = nil -- parado: volta à base e sai da lista até mexer de novo
		end
	end

	local giro = setmetatable({}, { __mode = "k" }) -- [sniper] = pivô original
	local function poseSniper(s)
		local alvoId = s:GetAttribute("AlvoId") or 0
		local p = alvoId ~= 0 and Players:GetPlayerByUserId(alvoId)
		local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			if not giro[s] then giro[s] = s:GetPivot() end
			local o = giro[s]
			local alvo = Vector3.new(hrp.Position.X, o.Position.Y, hrp.Position.Z)
			if (alvo - o.Position).Magnitude > 0.5 then s:PivotTo(CFrame.lookAt(o.Position, alvo)) end
		elseif giro[s] then
			s:PivotTo(giro[s])
			giro[s] = nil
		end
	end

	local acum = 0
	RunService.RenderStepped:Connect(function(dt)
		acum = acum + (dt or 0)
		local t = os.clock()
		local agora = ctx.agora()
		local ok, err = pcall(function()
			for _, p in ipairs(Players:GetPlayers()) do poseJogador(p, agora, t) end
			local donos = workspace:FindFirstChild("Donos")
			if donos then
				for _, d in ipairs(donos:GetChildren()) do
					if d:GetAttribute("Estado") ~= "parado" or cache[d] then poseDono(d, t) end
				end
			end
			local snipers = workspace:FindFirstChild("Snipers")
			if snipers then for _, s in ipairs(snipers:GetChildren()) do poseSniper(s) end end
		end)
		if not ok and not Poses.erro then Poses.erro = err warn("[Poses] " .. tostring(err)) end
	end)
end

return Poses
