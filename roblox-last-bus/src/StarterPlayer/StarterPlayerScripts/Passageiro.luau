-- Passageiro: andar dentro do ônibus em movimento (Story: LASTBUS-DIRECAO). A bordo o corpo fica preso à carroceria por uma junta que o servidor
-- cria; cada aparelho muda só o C0 dela: o meu, na hora em que eu ando; os dos outros, deslizando até a posição publicada (atributo BP).
-- Também percebe a porta: andar para dentro embarca, andar para fora desce.
local P = { x = 0, z = 0, giro = 0, vel = 0, dentro = false }
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dados = require(Shared:WaitForChild("OnibusDados"))
local Itens = require(Shared:WaitForChild("ItensDados"))
local Pose = require(Shared:WaitForChild("Pose"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local E = require(script.Parent:WaitForChild("Entrada"))
local eu, C = N.eu, Config.DENTRO

local enviados, proxEnvio, mandou = {}, 0, nil
local proxPorta, levanta = 0, 0
local sentado = nil -- o banco em que eu estava no quadro anterior
local outros = {} -- uid -> { x, z, giro } o que está na tela
local medidas = setmetatable({}, { __mode = "k" }) -- personagem -> { de pé, sentado }

local function difAngulo(a, b) return (a - b + math.pi) % (2 * math.pi) - math.pi end

--- Altura do centro do corpo sobre o piso (de pé) e sobre o assento (sentado).
local function medir(ch)
	local m = medidas[ch]
	if m and (m.ok or os.clock() < m.rever) then return m end
	local hum, hrp = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then return { pe = 3, sentado = 1.5 } end
	local j = Pose.juntas(ch)
	m = { pe = hum.HipHeight + hrp.Size.Y / 2, sentado = Pose.alturaSentado(ch, j), ok = j.LeftHip ~= nil and ch:FindFirstChild("LeftUpperLeg") ~= nil, rever = os.clock() + 1 }
	medidas[ch] = m
	return m
end

--- O servidor devolveu um passo que eu mesmo mandei há pouco? A resposta vem na ordem: achado um, os anteriores já não voltam; e o que
--- ficou velho não conta (senão levantar num lugar por onde passei parece resposta minha e o corpo fica no banco).
local ECO_S = 1.5
local function meuEco(bp, agora)
	for i, q in ipairs(enviados) do
		if agora - q[4] < ECO_S and math.abs(q[1] - bp.X) + math.abs(q[2] - bp.Z) < 0.25 then
			for _ = 1, i do table.remove(enviados, 1) end
			return true
		end
	end
	return false
end

-- animação própria: dentro do ônibus o Humanoid fica desligado e o script padrão do Roblox não sabe que estou andando
local ANIM = { parado = 507766388, anda = 507777826, corre = 507767714 }
local trilhas, tocando = {}, nil
local function animar(qual, vel)
	local ch, _, hum = N.corpo()
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then return end
	if trilhas.dono ~= ch then
		trilhas = { dono = ch }
		tocando = nil
	end
	if qual ~= tocando then
		if tocando and trilhas[tocando] then trilhas[tocando]:Stop(0.2) end
		tocando = qual
		if qual then
			if not trilhas[qual] then
				local a = Instance.new("Animation")
				a.AnimationId = "rbxassetid://" .. ANIM[qual]
				local ok, t = pcall(function() return an:LoadAnimation(a) end)
				if ok and t then
					t.Priority = Enum.AnimationPriority.Core
					t.Looped = true
					trilhas[qual] = t
				end
			end
			if trilhas[qual] then trilhas[qual]:Play(0.2) end
		end
	end
	if qual and trilhas[qual] and vel then trilhas[qual]:AdjustSpeed(vel) end
end
local function roteiroPadrao(ligado)
	local ch = N.corpo()
	local s = ch and ch:FindFirstChild("Animate")
	if not s then return end
	pcall(function() s.Enabled = ligado end)
	if not ligado then
		local _, _, hum = N.corpo()
		local an = hum and hum:FindFirstChildOfClass("Animator")
		for _, t in ipairs(an and an:GetPlayingAnimationTracks() or {}) do t:Stop(0.1) end
	end
end

local function entrou(bp)
	P.dentro, P.vel, mandou, enviados, sentado = true, 0, nil, {}, N.meu("Assento")
	P.x, P.z, P.giro = bp.X, bp.Z, bp.Y
	local _, _, hum = N.corpo()
	if hum then pcall(function() hum.EvaluateStateMachine = false end) end
	roteiroPadrao(false)
	N.avisar("bordo", true)
end
local function saiu()
	P.dentro, P.vel = false, 0
	animar(nil)
	local _, _, hum = N.corpo()
	if hum then
		pcall(function() hum.EvaluateStateMachine = true end)
		if not N.meu("Caido") then hum.AutoRotate = true end
	end
	roteiroPadrao(true)
	proxPorta = os.clock() + 0.9 -- acabou de descer: não sobe de novo sem querer
	N.avisar("bordo", false)
end

local function enviar(agora)
	local mudou = not mandou or math.abs(mandou[1] - P.x) + math.abs(mandou[2] - P.z) > 0.12 or math.abs(difAngulo(mandou[3], P.giro)) > 0.12
	if not mudou or agora < proxEnvio then return end
	proxEnvio = agora + C.ENVIA
	mandou = { P.x, P.z, P.giro, agora }
	table.insert(enviados, mandou)
	if #enviados > 24 then table.remove(enviados, 1) end
	N.remotos.Passo:FireServer(P.x, P.z, P.giro)
end

--- Direção que o jogador empurra, no espaço do ônibus: dx (direita), dz (trás), força 0..1
local function empurrao(b)
	local m = E.mover()
	local f = math.min(1, math.sqrt(m.X * m.X + m.Z * m.Z))
	if f < 0.08 then return 0, 0, 0 end
	local cf = workspace.CurrentCamera.CFrame
	local frente = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	if frente.Magnitude < 1e-3 then return 0, 0, 0 end
	frente = frente.Unit
	local dir = Vector3.new(-frente.Z, 0, frente.X)
	local d = b.chassi.CFrame:VectorToObjectSpace(dir * m.X - frente * m.Z)
	local n = math.sqrt(d.X * d.X + d.Z * d.Z)
	if n < 1e-3 then return 0, 0, 0 end
	return d.X / n, d.Z / n, f
end
P.empurrao = empurrao

local function andar(b, dt, agora)
	local dx, dz, f = empurrao(b)
	if N.painel then f = 0 end
	local mao = N.meu("Mao")
	local peso = mao and Itens.ITENS[mao] and Itens.ITENS[mao].maos or N.meu("Levando")
	local v = peso and C.CARGA or N.meu("Energia", 100) < 1 and C.FRACO or N.meu("Corre") and C.CORRE or C.ANDA
	if f <= 0 or N.meu("Fazendo") and f < 0.3 then
		P.vel = 0
		animar("parado", 1)
		return
	end
	P.giro = P.giro + difAngulo(math.atan2(-dx, -dz), P.giro) * math.min(1, dt * 12)
	-- saindo pela porta aberta
	local porta = Dados.portaEm(P.z, 0.4)
	if porta and dx > 0.55 and P.x > 4.4 and agora >= proxPorta and b.modelo:GetAttribute("Porta" .. porta) then
		proxPorta = agora + 0.6
		N.pedir("desce")
	end
	local x, z = Dados.anda(P.x, P.z, dx * v * f * dt, dz * v * f * dt)
	local fez = math.sqrt((x - P.x) ^ 2 + (z - P.z) ^ 2) / math.max(dt, 1e-3)
	P.x, P.z = x, z
	P.vel = P.vel + (fez - P.vel) * math.min(1, dt * 10)
	if P.vel < 0.8 then animar("parado", 1) else animar(P.vel > 11 and "corre" or "anda", math.clamp(P.vel / 9, 0.5, 1.6)) end
end

--- De fora: encostar andando numa porta aberta embarca.
local function rondarPorta(b, agora)
	if agora < proxPorta or not N.livre() or N.meu("LevadoPor") then return end
	local _, h = N.corpo()
	if not h then return end
	local l = b.chassi.CFrame:PointToObjectSpace(h.Position)
	local porta = Dados.boca(l.X, l.Z)
	if not porta or l.Y > 3 or l.X > 9.4 or not b.modelo:GetAttribute("Porta" .. porta) then return end
	local dx, _, f = empurrao(b)
	if f > 0.2 and dx < -0.45 then
		proxPorta = agora + 0.5
		N.pedir("embarca", porta)
	end
end

--- Põe cada passageiro no lugar (a junta é do servidor; o C0, de cada aparelho).
local function arrumar(b, dt)
	local pasta = b.modelo:FindFirstChild("Passageiros")
	if not pasta then return end
	local vistos = {}
	for _, j in ipairs(pasta:GetChildren()) do
		local uid = j:GetAttribute("Dono")
		local plr = uid and Players:GetPlayerByUserId(uid)
		local ch = plr and plr.Character
		if j:IsA("Motor6D") and ch and j.Part1 then
			vistos[uid] = true
			local x, z, giro
			if plr == eu and P.dentro then x, z, giro = P.x, P.z, P.giro else
				local bp = plr:GetAttribute("BP")
				if bp then
					local o = outros[uid]
					if not o or math.abs(o.x - bp.X) + math.abs(o.z - bp.Z) > 7 then
						o = { x = bp.X, z = bp.Z, giro = bp.Y }
						outros[uid] = o
					end
					local k = math.min(1, dt * 11)
					o.x, o.z, o.giro = o.x + (bp.X - o.x) * k, o.z + (bp.Z - o.z) * k, o.giro + difAngulo(bp.Y, o.giro) * k
					x, z, giro = o.x, o.z, o.giro
				end
			end
			if x then
				local m = medir(ch)
				local a = plr:GetAttribute("Assento") and Dados.ASSENTOS[plr:GetAttribute("Assento")]
				local y = a and a[2] + m.sentado or Dados.altura(x, z) + m.pe
				j.C0 = CFrame.new(x, y - Dados.CENTRO_Y, z) * CFrame.Angles(0, giro, 0)
			end
		end
	end
	for uid in pairs(outros) do
		if not vistos[uid] then outros[uid] = nil end
	end
end

--- Uma vez por quadro, antes da câmera.
function P.passo(dt)
	local b = N.onibus()
	local bp = eu:GetAttribute("BP")
	local agora = os.clock()
	if not b then return end
	if bp and not P.dentro then entrou(bp) elseif not bp and P.dentro then saiu() end
	if P.dentro then
		local assento = N.meu("Assento")
		if assento ~= sentado then -- sentou ou levantou: vale o lugar que o servidor deu
			sentado, enviados, P.visto = assento, {}, nil
		end
		if P.visto ~= bp then
			if not meuEco(bp, agora) then P.x, P.z, P.giro = bp.X, bp.Z, bp.Y end -- quem mudou foi o servidor (sentou, bateu, foi levado)
			P.visto = bp
		end
		if assento then
			P.x, P.z, P.giro, P.vel = bp.X, bp.Z, bp.Y, 0
			animar("parado", 1)
			-- empurrar o direcional levanta do banco; do volante só sai pelo botão
			local _, _, f = empurrao(b)
			levanta = (f > 0.5 and N.meu("Assento") ~= "Motorista" and not N.painel) and levanta + dt or 0
			if levanta > 0.22 then
				levanta = -0.6
				N.pedir("levanta")
			end
		else
			if not N.meu("Caido") then andar(b, dt, agora) end
			enviar(agora)
		end
	else
		P.visto = nil
		rondarPorta(b, agora)
	end
	arrumar(b, dt)
end

--- Personagem novo: esquece medidas e animações do antigo.
function P.iniciar()
	eu.CharacterAdded:Connect(function()
		trilhas, tocando = {}, nil
		if P.dentro then
			P.dentro = false
		end
	end)
	N.ouvir("acao", function(nome)
		if nome == "sair" then N.pedir("levanta") end
	end)
end

return P
