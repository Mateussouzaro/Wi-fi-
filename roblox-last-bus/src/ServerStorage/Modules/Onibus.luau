-- Onibus: o estado do ônibus no servidor (Story: LASTBUS-DIRECAO). Tudo que interessa ao cliente vira atributo do modelo.
-- Com motorista e freio solto a física é do aparelho dele (dono de rede); sem motorista o servidor segura; estacionado fica ancorado.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Dados = require(Shared.OnibusDados)
local Fisica = require(Shared.OnibusFisica)
local Controle = require(Shared.OnibusControle)
local Rota = require(Shared.Rota)
local Viagem = require(Shared.Viagem)
local Itens = require(Shared.ItensDados)
local OnibusModelo = require(script.Parent.OnibusModelo)
local B = Config.ONIBUS
local O = {}

O.modelo, O.chassi = nil, nil
O.motorista = nil -- Player
O.evento = nil -- function(tabela) avisa todos
O.aoBater = nil -- function(dano, queda)
O.aoTombar = nil -- function(sentido, cf de pé)
O.aoFalhar = nil -- function(qual) "motor" | "diesel" | "pneu" | "bateria" | "casco"
O.sorte = math.random

local e -- estado numérico
local ultimo = {}
local RODAS = { "FE", "FD", "TE", "TD" }

local function att(nome, v)
	if ultimo[nome] ~= v then
		ultimo[nome] = v
		if O.modelo then O.modelo:SetAttribute(nome, v) end
	end
end
O.att = att

local function arred(v, casas)
	local k = 10 ^ (casas or 0)
	return math.floor(v * k + 0.5) / k
end

--- Publica os números que mudam sempre (arredondados: só viaja o que muda de verdade).
function O.publica()
	att("Diesel", arred(e.diesel, 1))
	att("SaudeMotor", arred(e.saudeMotor))
	att("Bateria", arred(e.bateria))
	att("Casco", arred(e.casco))
	att("Temp", arred(e.temp))
	att("Agua", arred(e.agua))
	for _, r in ipairs(RODAS) do att("P" .. r, arred(e.pneus[r])) end
end

--- Ônibus novo, parado em cf (origem no chão, frente = -Z).
function O.novo(cf, pai)
	if O.modelo then O.modelo:Destroy() end
	ultimo = {}
	O.motorista = nil
	O.modelo = OnibusModelo.monta(cf)
	O.chassi = O.modelo.PrimaryPart
	e = { diesel = B.DIESEL_INICIAL, saudeMotor = B.MOTOR_INICIAL, bateria = B.BATERIA_INICIAL, casco = 100, temp = 30, agua = B.AGUA_INICIAL,
		pneus = { FE = B.PNEU_INICIAL, FD = B.PNEU_INICIAL, TE = B.PNEU_INICIAL, TD = B.PNEU_INICIAL }, curativos = B.CURATIVOS_INICIAL,
		v = 0, km = 0, s = 0, lado = "T", desvio = 0, estoque = {}, cargas = {}, buzina = -9, parado = 0, presoDesde = nil, maiorS = 0, avisou = {}, rumos = {} }
	O.e = e
	e.bom = { cf = O.chassi.CFrame, t = Relogio.agora() }
	for _, k in ipairs({ "Motor", "PortaF", "PortaT", "Farol", "Limpador", "LuzInterna", "Manual" }) do att(k, false) end
	att("Freio", true)
	att("Motorista", 0)
	att("Tombado", 0)
	att("Curativos", e.curativos)
	att("Cargas", "")
	for _, k in ipairs(Itens.ESTOQUE) do
		e.estoque[k] = B.ESTOQUE_INICIAL[k] or 0
		att("E_" .. k, e.estoque[k])
	end
	O.publica()
	O.modelo.Parent = pai or workspace
	Controle.esquecer(O.modelo)
	return O.modelo
end

--- Origem do ônibus (no chão).
function O.cf() return O.chassi.CFrame * CFrame.new(0, -Dados.CENTRO_Y, 0) end
function O.posicao() return O.chassi.Position end
function O.velocidade() return e.v end
--- Braço que o ônibus já tomou na bifurcação em que está: "A", "B" ou "T" (ainda não escolheu, ou não há bifurcação).
function O.braco()
	local _, f = Rota.forquilha(e.s)
	return f and e.rumos[f] or "T"
end
function O.estacionado() return ultimo.Freio == true and math.abs(e.v) < 1 end

--- Ponto do mundo -> local do ônibus.
function O.paraLocal(p) return O.cf():PointToObjectSpace(p) end
function O.paraMundo(x, y, z) return O.cf() * Vector3.new(x, y, z) end

-- posse da física ------------------------------------------------------------------------------------------------------
local function posse()
	local c = O.chassi
	if ultimo.Freio and math.abs(e.v) < 1.2 or ultimo.Tombado ~= 0 then
		if not c.Anchored then
			c.AssemblyLinearVelocity = Vector3.new()
			c.AssemblyAngularVelocity = Vector3.new()
			c.Forca.Force = Vector3.new()
			c.Anchored = true
			Controle.esquecer(O.modelo)
		end
		O.dono = nil
		return
	end
	if c.Anchored then
		c.Anchored = false
		O.dono = nil
	end
	local quer = O.motorista or false
	if O.dono ~= quer then
		O.dono = quer
		Controle.esquecer(O.modelo)
		pcall(function() c:SetNetworkOwner(O.motorista) end)
	end
end

function O.setMotorista(plr, especialista)
	O.motorista = plr
	att("Motorista", plr and plr.UserId or 0)
	att("Especialista", especialista and true or false)
	e.parado = 0
	e.especialista = especialista
	posse()
end

-- comandos do motorista ------------------------------------------------------------------------------------------------
function O.liga(sim)
	if sim == ultimo.Motor then return true end
	if sim then
		if e.diesel <= 0 then return false, "SEM DIESEL" end
		if e.bateria < 5 then return false, "BATERIA DESCARREGADA" end
		if ultimo.Tombado ~= 0 then return false, "O ÔNIBUS ESTÁ TOMBADO" end
		e.bateria = math.max(0, e.bateria - 2)
	end
	att("Motor", sim and true or false)
	return true
end

function O.freioDeMao(sim)
	att("Freio", sim and true or false)
	posse()
end

function O.porta(qual, sim)
	if qual ~= "F" and qual ~= "T" then return false end
	if sim and math.abs(e.v) > B.PORTA_VMAX then return false, "PARE PARA ABRIR A PORTA" end
	att("Porta" .. qual, sim and true or false)
	return true
end
function O.portaAberta(qual) return ultimo["Porta" .. qual] == true end

function O.alterna(nome)
	if nome ~= "Farol" and nome ~= "Limpador" and nome ~= "LuzInterna" then return false end
	if not ultimo[nome] and e.bateria < 3 then return false, "BATERIA DESCARREGADA" end
	att(nome, not ultimo[nome])
	return true
end

--- Buzinou. -> true quando foi a segunda dentro do tempo (chamada).
function O.buzina(agora)
	local dupla = agora - e.buzina <= B.BUZINA_DUPLA
	e.buzina = dupla and -9 or agora
	return dupla
end

-- peças ----------------------------------------------------------------------------------------------------------------
function O.abastece(litros)
	local antes = e.diesel
	e.diesel = math.min(B.TANQUE, e.diesel + litros)
	e.avisou.diesel = nil
	O.publica()
	return e.diesel - antes
end
function O.autonomia() return Fisica.autonomiaKm(e.diesel, Viagem.cfg().LITROS_KM, (e.especialista and 0.88 or 1) * (e.economia or 1)) end

function O.dano(q, onde)
	if q <= 0 then return end
	local antes = e.casco
	e.casco = math.max(0, e.casco - q)
	if e.casco <= 0 and antes > 0 and O.aoFalhar then O.aoFalhar("casco") end
	if onde ~= "vento" then O.publica() end
end

function O.furaPneu(r)
	r = r or RODAS[1 + math.floor(O.sorte() * 4) % 4]
	if e.pneus[r] <= 10 then return nil end
	e.pneus[r] = 0
	O.publica()
	if O.aoFalhar then O.aoFalhar("pneu", r) end
	return r
end
function O.piorPneu()
	local pior, v = "FE", 1e9
	for _, r in ipairs(RODAS) do
		if e.pneus[r] < v then pior, v = r, e.pneus[r] end
	end
	return pior, v
end
function O.conserta(oque, q, r)
	if oque == "motor" then
		e.saudeMotor = math.min(100, e.saudeMotor + q)
		if e.saudeMotor > 25 then e.avisou.motor = nil end
		if q >= 100 then e.temp = math.min(e.temp, B.TEMP_NORMAL) end
	elseif oque == "pneu" then
		e.pneus[r] = math.min(100, e.pneus[r] + q)
	elseif oque == "bateria" then
		e.bateria = math.min(100, e.bateria + q)
		e.avisou.bateria = nil
	elseif oque == "casco" then
		e.casco = math.min(100, e.casco + q)
	end
	O.publica()
end

-- estoque --------------------------------------------------------------------------------------------------------------
function O.guarda(item)
	if Itens.ITENS[item] and Itens.ITENS[item].maos then
		if #e.cargas >= #Dados.CARGAS then return false end
		table.insert(e.cargas, item)
		att("Cargas", table.concat(e.cargas, ","))
		return true
	end
	if e.estoque[item] == nil then return false end
	e.estoque[item] = e.estoque[item] + 1
	att("E_" .. item, e.estoque[item])
	return true
end
function O.retira(item)
	if Itens.ITENS[item] and Itens.ITENS[item].maos then
		for i, k in ipairs(e.cargas) do
			if k == item then
				table.remove(e.cargas, i)
				att("Cargas", table.concat(e.cargas, ","))
				return true
			end
		end
		return false
	end
	if (e.estoque[item] or 0) <= 0 then return false end
	e.estoque[item] = e.estoque[item] - 1
	att("E_" .. item, e.estoque[item])
	return true
end
function O.tem(item)
	for _, k in ipairs(e.cargas) do
		if k == item then return true end
	end
	return (e.estoque[item] or 0) > 0
end
function O.gastaAgua(q)
	if e.agua < q then return false end
	e.agua = e.agua - q
	O.publica()
	return true
end
function O.poeAgua(q)
	e.agua = math.min(100, e.agua + q)
	O.publica()
end
function O.gastaCurativo()
	if e.curativos <= 0 then return false end
	e.curativos = e.curativos - 1
	att("Curativos", e.curativos)
	return true
end
function O.poeCurativo(n)
	e.curativos = math.min(9, e.curativos + n)
	att("Curativos", e.curativos)
end

-- mudar de lugar (reboque, tombo) --------------------------------------------------------------------------------------
--- Leva o ônibus ancorado até cf (origem no chão) em `dur` segundos.
function O.move(cf, dur)
	local c = O.chassi
	att("Freio", true)
	e.v = 0
	c.AssemblyLinearVelocity = Vector3.new()
	c.Anchored = true
	O.dono = nil
	local de, para = c.CFrame, cf * CFrame.new(0, Dados.CENTRO_Y, 0)
	local n = math.max(1, math.floor((dur or 0) * 20))
	for i = 1, n do
		if O.chassi ~= c then return end
		local t = i / n
		c.CFrame = de:Lerp(para, t * t * (3 - 2 * t))
		if i < n then Relogio.espera(0.05) end
	end
	e.bom = { cf = c.CFrame, t = Relogio.agora() }
	Controle.esquecer(O.modelo)
end

--- Volta para o meio da pista, no rumo da estrada.
function O.reboca()
	local lado = e.lado == "B" and "B" or "A"
	local s = math.max(0, e.s - 6)
	local x, z, rumo = Rota.ponto(s, lado)
	O.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 1.6)
	e.presoDesde = nil
	att("Preso", false)
end

function O.tomba(sentido)
	if ultimo.Tombado ~= 0 then return end
	att("Tombado", sentido)
	att("Motor", false)
	att("PortaF", false)
	att("PortaT", false)
	e.empurrao = 0
	att("Empurrao", 0)
	posse()
	local base = O.cf()
	e.dePe = base
	if O.aoTombar then O.aoTombar(sentido, base) end -- quem está dentro sai rolando antes de o ônibus deitar
	-- deita para o lado `sentido` (+1 = direita), apoiado na quina de baixo
	local quina = CFrame.new(sentido * 6.2, 0, 0)
	local c = O.chassi
	for i = 1, 16 do
		local t = (i / 16) ^ 2
		if O.chassi ~= c then return end
		c.CFrame = base * quina * CFrame.Angles(0, 0, -sentido * math.rad(88) * t) * quina:Inverse() * CFrame.new(0, Dados.CENTRO_Y, 0)
		if i < 16 then Relogio.espera(0.05) end
	end
end

--- Gente empurrando para desvirar. -> true quando levantou
function O.empurra(q)
	if ultimo.Tombado == 0 then return false end
	e.empurrao = (e.empurrao or 0) + q
	att("Empurrao", arred(math.min(1, e.empurrao / B.DESVIRAR), 2))
	if e.empurrao < B.DESVIRAR then return false end
	e.empurrao = 0
	local alvo = e.dePe or O.cf()
	Relogio.solta(function()
		O.move(alvo, 1)
		att("Tombado", 0)
		att("Empurrao", 0)
	end)
	return true
end

-- laço -----------------------------------------------------------------------------------------------------------------
local function falha(q, r)
	if O.aoFalhar then O.aoFalhar(q, r) end
end

--- 10 vezes por segundo. agora = Relogio.agora()
function O.passo(dt, agora, ctx)
	if not O.modelo then return end
	local c = O.chassi
	local cf = O.cf()
	-- valida o movimento de quem dirige
	local d = (c.Position - e.bom.cf.Position).Magnitude
	local dtBom = math.max(dt, agora - e.bom.t)
	if not c.Anchored and (d > B.VALIDA_VMAX * dtBom + 25 or c.Position.Y < -20 or c.Position.Y > 60) then
		e.suspeito = (e.suspeito or 0) + 1
		if e.suspeito >= 3 then
			e.suspeito = 0
			c.Anchored = true
			c.CFrame = e.bom.cf
			c.AssemblyLinearVelocity = Vector3.new()
			O.dono = nil
			att("Freio", true)
		end
		return
	end
	e.suspeito = 0
	e.bom = { cf = c.CFrame, t = agora }
	local look = c.CFrame.LookVector
	local v = c.Anchored and 0 or c.AssemblyLinearVelocity:Dot(look)
	-- batida: perda de velocidade que freio nenhum explica
	local queda = math.abs(e.v) - math.abs(v)
	if not c.Anchored and queda > B.BATIDA_LIMIAR + B.FREIO * dt then
		local dano = Fisica.batida(e.v, v, B)
		if dano > 0 and agora - (e.ultimaBatida or -9) > 0.6 then
			e.ultimaBatida = agora
			O.dano(dano)
			if O.aoBater then O.aoBater(dano, queda) end
			if queda > B.CAPOTA_BATIDA and O.sorte() < B.CAPOTA_CHANCE then Relogio.solta(O.tomba, O.sorte() < 0.5 and -1 or 1) end
		end
	end
	e.v = v
	local s, lado, desvio, rumo = Rota.onde(c.Position.X, c.Position.Z)
	e.s, e.desvio, e.rumo = s, desvio, rumo
	if lado ~= "T" and math.abs(desvio) < 200 then
		e.lado = lado
		local _, f = Rota.forquilha(s)
		if f then e.rumos[f] = lado end -- por onde passou em cada bifurcação
	end
	e.maiorS = math.max(e.maiorS, s)
	att("S", math.floor(s))
	att("Lado", e.lado)
	att("Vel", math.floor(v + 0.5))
	-- diesel, temperatura e desgaste
	local andou = math.abs(v) * dt
	e.km = e.km + andou / Config.KM
	if ultimo.Motor then
		local fator, vg = (e.especialista and 0.88 or 1) * (e.economia or 1) * (ctx and ctx.solo and 0.9 or 1), Viagem.cfg()
		e.diesel = math.max(0, e.diesel - (andou / Config.KM * vg.LITROS_KM * fator + B.LITROS_PARADO * dt))
		e.saudeMotor = math.max(0, e.saudeMotor - andou / Config.KM * vg.DESGASTE_KM)
		e.bateria = math.min(100, e.bateria + 0.12 * dt)
		local alvo = B.TEMP_NORMAL + math.max(e.saudeMotor <= 25 and 34 or 0, e.calor or 0) + math.abs(v) / B.VMAX * 9
		e.temp = e.temp + (alvo - e.temp) * math.min(1, dt * 0.05)
		if e.saudeMotor <= 25 and not e.avisou.motor then
			e.avisou.motor = true
			falha("motor")
		end
		if e.diesel <= 0 then
			att("Motor", false)
			falha("diesel")
		elseif e.diesel <= 4 and not e.avisou.diesel then
			e.avisou.diesel = true
			falha("reserva")
		end
	else
		e.temp = e.temp + (30 - e.temp) * math.min(1, dt * 0.01)
		if ultimo.Farol then e.bateria = math.max(0, e.bateria - B.BATERIA_FAROL * dt) end
	end
	if e.bateria <= 2 then
		if ultimo.Farol then att("Farol", false) end
		if ultimo.LuzInterna then att("LuzInterna", false) end
		if not e.avisou.bateria then
			e.avisou.bateria = true
			falha("bateria")
		end
	end
	if math.abs(v) > B.PORTA_ABERTA_VMAX + 4 then -- ganhou velocidade: a porta fecha sozinha
		if ultimo.PortaF then att("PortaF", false) end
		if ultimo.PortaT then att("PortaT", false) end
	end
	-- preso: motor puxando e nada
	if O.motorista and ultimo.Motor and not ultimo.Freio and math.abs(v) < 1 and (ctx and ctx.acelerando) then
		e.presoDesde = e.presoDesde or agora
		if agora - e.presoDesde > 3.5 then att("Preso", true) end
	elseif math.abs(v) > 3 then
		e.presoDesde = nil
		att("Preso", false)
	end
	e.fora = math.abs(desvio) > 150
	posse()
	O.publica()
end

--- Todo quadro: sem motorista e solto, o servidor freia até parar e puxa o freio de mão.
function O.quadro(dt)
	if not O.modelo or O.chassi.Anchored or O.motorista then return end
	if math.abs(O.chassi.AssemblyLinearVelocity:Dot(O.chassi.CFrame.LookVector)) < 1 then
		att("Freio", true)
		posse()
		return
	end
	O.raios = O.raios or RaycastParams.new()
	O.raios.FilterType = Enum.RaycastFilterType.Exclude
	O.raios.FilterDescendantsInstances = { O.modelo }
	O.raios.RespectCanCollide = true
	Controle.passo(O.modelo, dt, { acel = 0, freio = 0.7, volante = 0 }, function(o, d) return workspace:Raycast(o, d, O.raios) end, Relogio.servidor())
end

return O
