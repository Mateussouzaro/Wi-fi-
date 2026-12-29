-- OnibusControle: aplica OnibusFisica ao modelo (PrimaryPart "Chassi" com VectorForce "Forca" e AlignOrientation "Alinhar").
-- Roda no aparelho do motorista, dono de rede da carroceria. Mesma receita que já funciona no barco do Wild Waters:
-- força no centro de massa + rumo guardado; nada de juntas de roda. Story: LASTBUS-DIRECAO
local Config = require(script.Parent.Config)
local Dados = require(script.Parent.OnibusDados)
local F = require(script.Parent.OnibusFisica)
local B = Config.ONIBUS
local C = {}

local estados = setmetatable({}, { __mode = "k" })
local ORDEM = { "FE", "FD", "TE", "TD" }

--- Esquece o rumo guardado (trocou de motorista, rebocou, estacionou).
function C.esquecer(onibus) estados[onibus] = nil end

local function numero(v, padrao) return type(v) == "number" and v or padrao end

--- Estado das peças em números, para F.limites.
function C.estado(onibus)
	local pneu = 100
	for _, r in ipairs(ORDEM) do pneu = math.min(pneu, numero(onibus:GetAttribute("P" .. r), 100)) end
	return {
		saudeMotor = numero(onibus:GetAttribute("SaudeMotor"), 100), pneu = pneu, motorNivel = numero(onibus:GetAttribute("NivelMotor"), 0),
		pneuNivel = numero(onibus:GetAttribute("NivelPneu"), 0), ferve = numero(onibus:GetAttribute("Ferve"), 0) / 100, especialista = onibus:GetAttribute("Especialista") and 1 or 0,
	}
end

--- Um passo. ent = { acel 0..1, freio 0..1, volante -1..1, re = bool, manual = nil | "R" | "N" | 1..5 }; raio(origem, direção) -> resultado de
--- workspace:Raycast; agora = hora do servidor (rajadas). -> { v, marcha, rpm, volante, chao }
function C.passo(onibus, dt, ent, raio, agora, gravidade)
	local chassi = onibus.PrimaryPart
	local forca, alinhar = chassi and chassi:FindFirstChild("Forca"), chassi and chassi:FindFirstChild("Alinhar")
	if not (forca and alinhar) then return nil end
	dt = math.min(dt, 0.1)
	local e = estados[onibus]
	if not e then
		e = { volante = 0, marcha = 1, alturas = {} }
		estados[onibus] = e
	end
	local cf = chassi.CFrame
	local vel = chassi.AssemblyLinearVelocity
	local massa = chassi.AssemblyMass
	local g = gravidade or workspace.Gravity
	local look = cf.LookVector
	local fw = Vector3.new(look.X, 0, look.Z)
	fw = fw.Magnitude < 1e-3 and Vector3.new(0, 0, -1) or fw.Unit
	local dir = Vector3.new(-fw.Z, 0, fw.X)
	local v, vl = vel:Dot(fw), vel:Dot(dir)

	-- chão debaixo das quatro rodas
	local soma, n = 0, 0
	for _, r in ipairs(ORDEM) do
		local p = Dados.RODAS[r]
		local o = cf * Vector3.new(p[1], 4 - Dados.CENTRO_Y, p[2])
		local bate = raio(o, Vector3.new(0, -9, 0))
		if bate then
			local h = bate.Position.Y
			local a = e.alturas[r]
			if a and math.abs(a - h) < 4 then h = a + (h - a) * math.min(1, dt * 12) end
			e.alturas[r] = h
			soma = soma + h
			n = n + 1
		else
			e.alturas[r] = nil
		end
	end
	local base = cf.Position.Y - Dados.CENTRO_Y
	local fy, noChao = 0, false
	if n > 0 then
		local alvo = soma / n
		if base < alvo + 1.2 then
			noChao = true
			fy = F.mola(base, alvo, vel.Y, g, B)
		end
	end

	-- marcha: automática por padrão; segurar o freio parado (ent.re) engata a ré
	local pecas = C.estado(onibus)
	local vmax, puxa, curva = F.limites(pecas, B)
	if onibus:GetAttribute("PortaF") or onibus:GetAttribute("PortaT") then vmax = math.min(vmax, B.PORTA_ABERTA_VMAX) end -- porta aberta segura o acelerador
	local ligado = onibus:GetAttribute("Motor") == true
	local travado = onibus:GetAttribute("Freio") == true
	local marcha
	if ent.manual ~= nil then marcha = ent.manual
	elseif ent.re then marcha = "R"
	else
		e.marcha = F.marchaAuto(math.max(0, v), type(e.marcha) == "number" and e.marcha or 1, B)
		marcha = e.marcha
	end
	local a = noChao and F.acelera({ acel = ent.acel, freio = ent.freio, marcha = marcha, ligado = ligado, travado = travado }, v, vmax, puxa, B) or 0
	local al = noChao and F.clamp(-B.ARRASTO_LATERAL * vl, -60, 60) or 0
	-- vento: rajada lateral avisada antes + o Devorador puxando para trás
	local rFim, rForca = onibus:GetAttribute("RajadaFim"), onibus:GetAttribute("Rajada")
	if type(rFim) == "number" and type(rForca) == "number" and agora and agora < rFim and agora > (onibus:GetAttribute("RajadaIni") or 0) then
		al = al + rForca * math.min(1, math.abs(v) / 14)
		e.yawVento = -rForca * B.VENTO_GIRO * math.min(1, math.abs(v) / 25)
	else
		e.yawVento = 0
	end
	local puxao = onibus:GetAttribute("Puxao")
	if type(puxao) == "number" and not travado then a = a - puxao end
	forca.Force = Vector3.new(0, fy * massa, 0) + fw * (a * massa) + dir * (al * massa)

	-- rumo
	e.volante = F.suaviza(e.volante, F.clamp(ent.volante or 0, -1, 1), dt, B)
	local puxaPneu = 0
	if pecas.pneu <= 10 then -- pneu furado puxa para o lado dele
		for _, r in ipairs(ORDEM) do
			if numero(onibus:GetAttribute("P" .. r), 100) <= 10 then puxaPneu = puxaPneu + (Dados.RODAS[r][1] > 0 and 0.12 or -0.12) end
		end
	end
	local real = F.yawDe(cf)
	if e.yaw == nil or math.abs(F.difAngulo(e.yaw, real)) > B.RESSINCRONIZA then e.yaw = real end
	if noChao then e.yaw = e.yaw + (F.giro(e.volante + puxaPneu, v, curva, B) + (e.yawVento or 0)) * dt end
	local h = e.alturas
	local pitch, roll = 0, 0
	if h.FE and h.FD and h.TE and h.TD then
		pitch = math.atan2((h.FE + h.FD - h.TE - h.TD) / 2, 24)
		roll = math.atan2((h.FD + h.TD - h.FE - h.TE) / 2, 11.5)
	end
	alinhar.CFrame = CFrame.Angles(0, e.yaw, 0) * CFrame.Angles(F.clamp(pitch, -0.3, 0.3), 0, F.clamp(roll, -0.2, 0.2))
	return { v = v, vl = vl, marcha = marcha, rpm = F.rpm(v, marcha, ent.acel, ligado, B), volante = e.volante, chao = noChao, a = a }
end

return C
