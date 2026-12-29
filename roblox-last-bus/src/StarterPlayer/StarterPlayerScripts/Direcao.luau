-- Direcao: quem está no volante move o ônibus no próprio aparelho (dono de rede da carroceria). A conta é de Shared/OnibusControle, a mesma
-- que os testes rodam; aqui só se juntam os comandos, a ré automática e os números do painel. Story: LASTBUS-DIRECAO
local D = { v = 0, vl = 0, a = 0, marcha = 1, rpm = 0, volante = 0, chao = true, re = false }
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Controle = require(Shared:WaitForChild("OnibusControle"))
local Fisica = require(Shared:WaitForChild("OnibusFisica"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local E = require(script.Parent:WaitForChild("Entrada"))
local Piloto = require(script.Parent:WaitForChild("Piloto"))
local B = Config.ONIBUS

local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
filtro.RespectCanCollide = true
local proxFiltro, proxAviso, segura, dirigia = 0, 0, 0, false
local ent = { acel = 0, freio = 0, volante = 0, re = false }
D.ent = ent

local function raio(o, d) return workspace:Raycast(o, d, filtro) end
local function atualizarFiltro(b)
	local t = { b.modelo }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(t, p.Character) end
	end
	filtro.FilterDescendantsInstances = t
end

--- Ré sem alavanca: parado, segurar o freio engata; acelerar desengata.
local function comandos(dt, manual, marcha)
	local acel, freio = E.acel, E.freio
	ent.volante = E.volante
	if manual then
		D.re, segura = false, 0
		ent.acel, ent.freio, ent.re, ent.manual = acel, freio, false, marcha
		return
	end
	ent.manual = nil
	if D.re then
		if acel > 0.05 and D.v > -1 then D.re, segura = false, 0 end
	elseif freio > 0.05 and acel < 0.05 and math.abs(D.v) < 1 then
		segura = segura + dt
		if segura > 0.35 then D.re = true end
	else
		segura = 0
	end
	ent.re = D.re
	if D.re then ent.acel, ent.freio = freio, acel else ent.acel, ent.freio = acel, freio end
end

--- A cada passo da física.
function D.passo(dt)
	local b = N.onibus()
	if not b or not N.dirigindo() then
		if dirigia then
			dirigia = false
			D.re, segura, D.a, D.volante = false, 0, 0, 0
			E.soltar()
			if b then Controle.esquecer(b.modelo) end
			N.avisar("volante", false)
		end
		return
	end
	if not dirigia then
		dirigia = true
		D.v, D.volante, D.re = 0, 0, false
		Controle.esquecer(b.modelo)
		N.avisar("volante", true)
	end
	local agora = os.clock()
	if agora >= proxFiltro then
		proxFiltro = agora + 1
		atualizarFiltro(b)
	end
	local manual = b.modelo:GetAttribute("Manual") == true
	local marcha = b.modelo:GetAttribute("Marcha") or 1
	comandos(dt, manual, marcha)
	local pede = ent.acel -- o pé de quem dirige, antes do limite do piloto automático
	if Piloto.automatica() then
		if b.chassi.Anchored then Piloto.estacionado(dt, b) else Piloto.guia(dt, b, ent) end
	end
	if (pede > 0.3 and not Piloto.chegou) and agora >= proxAviso then -- o servidor descobre assim que o ônibus está preso
		proxAviso = agora + 0.45
		N.pedir("acel")
	end
	local ligado = b.modelo:GetAttribute("Motor") == true
	if b.chassi.Anchored then -- estacionado: nada a mover, e o rumo guardado não vale mais
		Controle.esquecer(b.modelo)
		D.v, D.vl, D.a = 0, 0, 0
		D.marcha = manual and marcha or D.re and "R" or 1
		D.rpm = Fisica.rpm(0, D.marcha, ent.acel, ligado, B)
		D.volante = D.volante + (ent.volante - D.volante) * math.min(1, dt * B.GIRO_SUAVE)
		return
	end
	local r = Controle.passo(b.modelo, dt, ent, raio, N.agora(), workspace.Gravity)
	if r then D.v, D.vl, D.a, D.marcha, D.rpm, D.volante, D.chao = r.v, r.vl, r.a, r.marcha, r.rpm, r.volante, r.chao end
end

--- Velocidade para a frente do ônibus, seja quem for o motorista.
function D.velocidade()
	local b = N.onibus()
	if not b then return 0 end
	if N.dirigindo() then return D.v end
	if b.chassi.Anchored then return 0 end
	return b.chassi.AssemblyLinearVelocity:Dot(b.chassi.CFrame.LookVector)
end

function D.iniciar() RunService.Heartbeat:Connect(D.passo) end

return D
