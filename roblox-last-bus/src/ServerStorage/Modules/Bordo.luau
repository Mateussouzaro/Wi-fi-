-- Bordo: tudo o que se faz no ônibus, por dentro e por fora (Story: LASTBUS-ONIBUS): bancos, volante, radar, mapa, cozinha, água,
-- bancada, quadro elétrico, enfermaria, estoque, tanque, motor, pneus, lataria e desvirar. Qualquer um faz; o especialista faz melhor.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Dados = require(Shared.OnibusDados)
local Itens = require(Shared.ItensDados)
local Regra = require(Shared.SobrevivenciaRegra)
local Onibus = require(script.Parent.Onibus)
local OnibusModelo = require(script.Parent.OnibusModelo)
local J = require(script.Parent.Jogadores)
local Interacoes = require(script.Parent.Interacoes)
local Tarefas = require(script.Parent.Tarefas)
local X, XP = {}, Config.XP

X.evento = nil -- function(plr ou nil, tabela)
X.ganha = nil -- function(j, xp)
X.aoAbastecer = nil -- function(j, litros)
X.radar = nil -- function(j) leitura completa (Partida)
X.mangueira = nil -- function() -> dá para usar agora?, motivo (Lugares)
X.ajudante = nil -- function() -> pratos a mais, com quem entende de cozinha a bordo (Sobreviventes)
X.jato = nil -- function(sim) a mangueira aparece esticada enquanto alguém segura (Lugares)
X.LETREIROS = { "ABRIGO · KM 100", "ÚLTIMA CHAMADA", "FORA DE SERVIÇO", "SÓ SE FOR AGORA", "NÃO DEU TEMPO DE LAVAR", "PRÓXIMO: SEI LÁ" }

local defs = {}
local AGUA_COPO = 12

local function conta(j, xp, campo, q)
	if campo then J.marca(j, campo, q) end
	if X.ganha then X.ganha(j, xp) end
end
local function avisa(plr, texto) if X.evento then X.evento(plr, { t = "aviso", texto = texto }) end end
local function parado() return Onibus.estacionado(), "ESTACIONE E PUXE O FREIO DE MÃO" end

--- Ferramenta na mochila de quem conserta, ou guardada no ônibus por alguém.
function X.ferramenta(j) return (J.tem(j, "ferramenta")) or false end

local function reg(nome, x, y, z, def)
	def.lugar = def.lugar or "dentro"
	if def.lugar == "dentro" then
		local pode = def.pode
		def.pode = function(plr)
			local j = J.de(plr)
			if j and j.bp and not Dados.mesmoLado(j.bp.z, z) then return false, "PASSE PELA CATRACA" end
			if pode then return pode(plr) end
			return true
		end
	end
	local d = Interacoes.registra(OnibusModelo.ponto(Onibus.chassi, "Uso" .. nome, x, y, z), def)
	defs[nome] = d
	return d
end

--- Ponto de uso no ônibus de agora, para outros módulos (sobreviventes sentados).
X.registra = reg

local function cozinha()
	local p = Onibus.modelo:GetAttribute("Pratos") or 0
	if p > 0 then
		Interacoes.muda(defs.Cozinha, { texto = "COMER UM PRATO", sub = p == 1 and "Só mais 1 prato" or p .. " pratos prontos", tempo = 1.3, tarefa = "comer", icone = "comida" })
	else
		Interacoes.muda(defs.Cozinha, { texto = "COZINHAR", sub = "1 comida vira " .. 3 + (X.ajudante and X.ajudante() or 0) .. " pratos", tempo = 7, tarefa = "cozinha", icone = "comida" })
	end
end

--- Sobrevivente que cozinha: faz a comida do estoque sozinho quando acabam os pratos. -> cozinhou?
function X.serve()
	if (Onibus.modelo:GetAttribute("Pratos") or 0) > 0 or not Onibus.retira("comida") then return false end
	Onibus.att("Pratos", 3 + (X.ajudante and X.ajudante() or 0))
	return true
end

--- Quem mais precisa de cuidado perto da maca: caído primeiro, depois o mais ferido. nil = ninguém
function X.paciente(j)
	local melhor, nota = nil, 100
	for _, q in ipairs(J.todos()) do
		if q.bp and not q.perdido and (q.bp.z > 4 or q == j) then
			local n = q.caido and -1 or q.e.sangra and q.e.vida - 40 or q.e.vida
			if n < nota - 1e-6 then melhor, nota = q, n end
		end
	end
	return melhor
end

--- Os botões das portas: por fora só para abrir (porta aberta, basta entrar andando); por dentro, abre e fecha.
local function portas(tombado)
	local devagar = math.abs(Onibus.velocidade()) <= Config.ONIBUS.PORTA_VMAX
	for q in pairs(Dados.PORTAS) do
		local aberta = Onibus.portaAberta(q)
		Interacoes.ativa(defs["PortaFora" .. q], not aberta and devagar and not tombado)
		Interacoes.ativa(defs["PortaDentro" .. q], (aberta or devagar) and not tombado)
		Interacoes.texto(defs["PortaDentro" .. q], aberta and "FECHAR A PORTA" or "ABRIR A PORTA")
	end
end

--- Registra tudo no ônibus novo.
function X.monta()
	defs = {}
	local e = Onibus.e
	for q, o in pairs(Dados.PORTAS) do
		local z = (o.z0 + o.z1) / 2
		local function troca(plr)
			local ok, motivo = Onibus.porta(q, not Onibus.portaAberta(q))
			if not ok then avisa(plr, motivo) end
			portas((Onibus.modelo:GetAttribute("Tombado") or 0) ~= 0)
		end
		reg("PortaFora" .. q, 7.0, 6.2, z, { texto = "ABRIR A PORTA", sub = "Depois é só entrar andando", icone = "porta", lugar = "fora", raio = 8, prioridade = 1, faz = troca })
		reg("PortaDentro" .. q, 5.0, 7.4, z, { texto = "ABRIR A PORTA", icone = "porta", raio = 5.4, prioridade = 1, tecla = 2, faz = troca })
	end
	-- bancos
	reg("Motorista", -3.7, 7.2, -17.6, { texto = "DIRIGIR", sub = "Pegar o volante", icone = "volante", raio = 8, prioridade = 3,
		pode = function(plr)
			local quem = J.ocupado("Motorista")
			if quem then return false, quem.plr == plr and "" or "JÁ TEM MOTORISTA" end
			return J.de(plr).mao == nil, "SOLTE O QUE ESTÁ NAS MÃOS"
		end, faz = function(plr) J.senta(J.de(plr), "Motorista") end })
	local function banco(nome, texto, sub, prio)
		local a = Dados.ASSENTOS[nome]
		reg(nome, a[1], a[2] + 0.9, a[3], { texto = texto, sub = sub, icone = "banco", raio = 6, prioridade = prio or -2,
			pode = function() return J.vago(nome), "LUGAR OCUPADO" end,
			faz = function(plr) J.senta(J.de(plr), nome) end })
	end
	banco("Navegador", "SENTAR NO MAPA", "Lugar do navegador", -0.5)
	banco("Meteorologista", "SENTAR NO RADAR", "Lugar do meteorologista", -0.5)
	for _, n in ipairs(Dados.ORDEM_ASSENTOS) do banco(n, "SENTAR", "Descansa mais rápido") end

	-- frente
	reg("Radar", 4.9, 7.6, -12.7, { texto = "LER O RADAR", sub = "Mostra a próxima ameaça", tempo = 2.6, tarefa = "radar", icone = "radar", prioridade = 1, faz = function(plr)
		local j = J.de(plr)
		if X.radar then X.radar(j) end
		conta(j, 3, "tarefas")
	end })
	reg("Mapa", -2.9, 7.1, -13.2, { texto = "ABRIR O MAPA", sub = "Escolher a parada", icone = "mapa", raio = 6, faz = function(plr)
		if X.evento then X.evento(plr, { t = "abre", painel = "mapa" }) end
	end })
	reg("Radio", -0.1, 6.6, -20.2, { texto = "CHAMAR NO RÁDIO", sub = "Defesa Civil", tempo = 1.5, tarefa = "radio", icone = "radio", raio = 7, faz = function(plr)
		if X.evento then X.evento(plr, { t = "radio" }) end
	end })
	reg("Letreiro", 2.0, 9.4, -21.4, { texto = "TROCAR O LETREIRO", sub = "Todo mundo vê lá fora", icone = "letreiro", raio = 7, prioridade = -2, faz = function()
		e.letreiro = (e.letreiro or 1) % #X.LETREIROS + 1
		Onibus.att("Letreiro", X.LETREIROS[e.letreiro])
	end })
	Onibus.att("Letreiro", X.LETREIROS[1])

	-- cozinha e água
	Onibus.att("Pratos", 0)
	reg("Cozinha", -5.0, 7.9, 4.6, { texto = "COZINHAR", sub = "1 comida vira 3 pratos", tempo = 7, tarefa = "cozinha", icone = "comida",
		pode = function(plr)
			if (Onibus.modelo:GetAttribute("Pratos") or 0) > 0 then return J.de(plr).e.fome < 97, "VOCÊ ESTÁ SEM FOME" end
			return J.temOuEstoque(J.de(plr), "comida"), "FALTA COMIDA PARA COZINHAR"
		end,
		faz = function(plr)
			local j = J.de(plr)
			local p = Onibus.modelo:GetAttribute("Pratos") or 0
			if p > 0 then
				Onibus.att("Pratos", p - 1)
				Regra.usa(j.e, { fome = 48, energia = 30 }, 1)
				J.publica(j)
			elseif J.gastaOuEstoque(j, "comida") then
				local n = (j.prof == "cozinheiro" and 6 or 3) + (X.ajudante and X.ajudante() or 0)
				Onibus.att("Pratos", n)
				conta(j, XP.COZINHA, "pratos", n)
				if X.evento then X.evento(nil, { t = "legenda", quem = j.plr.DisplayName, texto = "Tá na mesa! Quem não comer, eu como." }) end
			end
			cozinha()
		end })
	reg("AguaBus", -5.0, 7.4, 2.7, { texto = "BEBER ÁGUA", sub = "Filtro do ônibus", tempo = 1.2, tarefa = "beber", icone = "agua",
		pode = function(plr)
			local j = J.de(plr)
			if e.agua < AGUA_COPO then return J.temOuEstoque(j, "agua"), "FILTRO VAZIO: TRAGA ÁGUA" end
			return j.e.sede < 97, "VOCÊ ESTÁ SEM SEDE"
		end,
		faz = function(plr)
			local j = J.de(plr)
			if e.agua < AGUA_COPO then
				if J.gastaOuEstoque(j, "agua") then Onibus.poeAgua(28) end
			elseif Onibus.gastaAgua(AGUA_COPO) then
				Regra.usa(j.e, { sede = 45 }, 1)
				J.publica(j)
			end
		end })

	-- fundo: bancada, quadro, enfermaria, estoque, motor
	reg("Bancada", -4.8, 7.4, 12.0, { texto = "FAZER UMA CORREIA", sub = "Gasta 2 sucatas", tempo = 8, tarefa = "bancada", icone = "ferramenta",
		pode = function(plr)
			local j = J.de(plr)
			local n = 0
			for _, k in ipairs(j.mochila) do if k == "sucata" then n = n + 1 end end
			return n + (Onibus.e.estoque.sucata or 0) >= 2, "FALTA SUCATA (2)"
		end,
		faz = function(plr)
			local j = J.de(plr)
			if J.gastaOuEstoque(j, "sucata") and J.gastaOuEstoque(j, "sucata") then
				if not J.da(j, "correia") then Onibus.guarda("correia") end
				conta(j, XP.CONSERTA / 2, "consertos")
			end
		end })
	reg("Eletrica", -5.3, 8.0, 15.8, { texto = "RELIGAR O QUADRO", sub = "Dá carga na bateria", tempo = 6, tarefa = "eletrica", icone = "raio",
		pode = function() return e.bateria < 90, "A PARTE ELÉTRICA ESTÁ BOA" end,
		faz = function(plr)
			local j = J.de(plr)
			if J.gasta(j, "bateria") then Onibus.conserta("bateria", 100) else Onibus.conserta("bateria", j.prof == "eletricista" and 60 or 35) end
			conta(j, XP.CONSERTA / 2, "consertos")
		end })
	reg("Enfermaria", 5.0, 7.2, 10.7, { texto = "FAZER CURATIVO", sub = "No mais ferido por perto", tempo = 4, tarefa = "cura", icone = "remedio",
		pode = function(plr)
			local j = J.de(plr)
			local q = X.paciente(j)
			if not q then return false, "TODO MUNDO INTEIRO" end
			return e.curativos > 0 or J.temOuEstoque(j, "atadura") or J.temOuEstoque(j, "remedio"), "ACABARAM OS CURATIVOS"
		end,
		faz = function(plr)
			local j = J.de(plr)
			local q = X.paciente(j)
			if not q then return end
			local cura = 50
			if not Onibus.gastaCurativo() and not J.gastaOuEstoque(j, "atadura") then
				if not J.gastaOuEstoque(j, "remedio") then return end
				cura = 80
			end
			if j.prof == "medico" then cura = cura * 2 end
			if q.caido then J.levanta(q, math.min(100, cura)) else
				Regra.usa(q.e, { vida = cura, estanca = true }, 1)
				J.publica(q)
			end
			if q ~= j then conta(j, XP.CURA, "curas") end
		end })
	reg("Estoque", 5.0, 6.8, 16.9, { texto = "ABRIR O ESTOQUE", sub = "Guardar e pegar", icone = "mochila", faz = function(plr)
		if X.evento then X.evento(plr, { t = "abre", painel = "estoque" }) end
	end })

	local function motor(plr)
		local j = J.de(plr)
		if J.gastaOuEstoque(j, "correia") then
			Onibus.conserta("motor", 100)
		else
			Onibus.conserta("motor", math.max(0, math.min(35, 70 - e.saudeMotor)))
			if X.evento then X.evento(nil, { t = "legenda", quem = j.plr.DisplayName, texto = "Amarrei com barbante. Reza e não acelera muito." }) end
		end
		conta(j, XP.CONSERTA, "consertos")
	end
	local function podeMotor(plr, andando)
		if e.saudeMotor >= 90 then return false, "O MOTOR ESTÁ ÓTIMO" end
		if e.saudeMotor >= 69 and not J.temOuEstoque(J.de(plr), "correia") then return false, "PARA MELHORAR MAIS, SÓ COM CORREIA NOVA" end
		if not andando then return parado() end
		return true
	end
	reg("MotorDentro", 0, 4.4, 15.6, { texto = "MEXER NO MOTOR", sub = "Pela tampa do piso", tempo = 9, tarefa = "motor", icone = "ferramenta",
		pode = function(plr)
			local j = J.de(plr)
			if math.abs(Onibus.velocidade()) > 1 and j.prof ~= "mecanico" and not J.solo then return false, "ANDANDO, SÓ O MECÂNICO MEXE" end
			return podeMotor(plr, true)
		end, faz = motor })

	-- por fora
	reg("Diesel", Dados.FORA.Diesel[1], Dados.FORA.Diesel[2], Dados.FORA.Diesel[3], { texto = "DESPEJAR O GALÃO", sub = "+20 L no tanque", tempo = 3, tarefa = "abastece", icone = "galao", lugar = "fora", prioridade = 3,
		pode = function(plr)
			if J.de(plr).mao ~= "galao" then return false, "TRAGA UM GALÃO DE DIESEL" end
			if math.abs(Onibus.velocidade()) > 1 then return false, "O ÔNIBUS PRECISA ESTAR PARADO" end
			return e.diesel < Config.ONIBUS.TANQUE - 0.5, "TANQUE CHEIO"
		end,
		faz = function(plr)
			local j = J.de(plr)
			if not J.gasta(j, "galao") then return end
			local q = Onibus.abastece(Config.ONIBUS.GALAO)
			conta(j, XP.ABASTECE, "litros", q)
			if X.aoAbastecer then X.aoAbastecer(j, q) end
		end })
	reg("Bagageiro", Dados.FORA.Bagageiro[1], Dados.FORA.Bagageiro[2] + 0.6, Dados.FORA.Bagageiro[3], { texto = "ABRIR O BAGAGEIRO", sub = "Guardar e pegar carga", icone = "mochila", lugar = "fora", raio = 8, prioridade = -1,
		faz = function(plr)
			local j = J.de(plr)
			if j.mao then
				local item = j.mao
				if Onibus.guarda(item) then J.gasta(j, item) else avisa(plr, "BAGAGEIRO CHEIO") end
			elseif X.evento then
				X.evento(plr, { t = "abre", painel = "estoque" })
			end
		end })
	reg("Motor", 0, 4.4, 24.6, { texto = "REVISAR O MOTOR", sub = "Correia nova = motor novo", tempo = 8, tarefa = "motor", icone = "ferramenta", lugar = "fora",
		pode = function(plr) return podeMotor(plr, false) end, faz = motor })
	-- radiador sem água (região 2): balde, garrafa ou a mangueira da torre
	local R, C = Config.RADIADOR, Dados.FORA.Radiador
	reg("Radiador", C[1], C[2], C[3], { texto = "DESPEJAR NO RADIADOR", sub = "Balde +" .. R.BALDE .. " L, garrafa +" .. R.GARRAFA .. " L", tempo = 1.6, tarefa = "despeja", icone = "balde", lugar = "fora", prioridade = 2, ativo = false,
		pode = function(plr)
			local j = J.de(plr)
			if math.abs(Onibus.velocidade()) > 1 then return false, "O ÔNIBUS PRECISA ESTAR PARADO" end
			if j.mao and j.mao ~= "balde" then return false, "SOLTE O QUE ESTÁ NAS MÃOS" end
			return j.mao == "balde" or (J.tem(j, "agua")), "TRAGA UM BALDE DE ÁGUA"
		end,
		faz = function(plr)
			local j = J.de(plr)
			local q = J.gasta(j, "balde") and R.BALDE or J.gasta(j, "agua") and R.GARRAFA
			if q and Tarefas.agua(j, q) > 0 then conta(j, XP.ABASTECE / 3, "tarefas") end
		end })
	reg("Mangueira", C[1] - 1.2, C[2] - 1.6, C[3] + 0.4, { texto = "SEGURAR A MANGUEIRA", sub = "Água direto no radiador", tempo = 40, tarefa = "mangueira", icone = "balde", lugar = "fora", raio = 9.5, prioridade = 3, ativo = false,
		pode = function(plr)
			local j = J.de(plr)
			if j.mao then return false, "SOLTE O QUE ESTÁ NAS MÃOS" end
			if not Tarefas.seca() then return false, "O RADIADOR ESTÁ CHEIO" end
			return X.mangueira()
		end,
		passo = function(plr, dt)
			local j = J.de(plr)
			local q = Tarefas.agua(j, R.MANGUEIRA * dt)
			conta(j, XP.ABASTECE / 3 * q / R.BALDE)
			X.usaJato = 3 -- passos lentos até recolher
			return q > 0
		end, faz = function() end })
	for r, p in pairs(Dados.RODAS) do
		reg("Pneu" .. r, p[1] > 0 and 7.4 or -7.4, 2.4, p[2], { texto = "TROCAR O PNEU", sub = "Sem pneu novo, vai remendado", tempo = 9, tarefa = "pneu", icone = "pneu", lugar = "fora", prioridade = 2, ativo = e.pneus[r] <= 45,
			pode = parado,
			faz = function(plr)
				local j = J.de(plr)
				if J.gasta(j, "pneu") then Onibus.conserta("pneu", 100, r) else Onibus.conserta("pneu", math.max(0, 50 - e.pneus[r]), r) end
				conta(j, XP.CONSERTA, "consertos")
			end })
	end
	for lado, p in pairs({ E = Dados.FORA.LataE, D = Dados.FORA.LataD }) do
		reg("Lata" .. lado, p[1] > 0 and 7.0 or -7.0, p[2], p[3], { texto = "REMENDAR A LATARIA", sub = "Gasta 1 sucata", tempo = 6, tarefa = "lataria", icone = "sucata", lugar = "fora",
			pode = function(plr)
				if e.casco > 95 then return false, "A LATARIA ESTÁ BOA" end
				if not J.temOuEstoque(J.de(plr), "sucata") then return false, "FALTA SUCATA" end
				return parado()
			end,
			faz = function(plr)
				local j = J.de(plr)
				if J.gastaOuEstoque(j, "sucata") then
					Onibus.conserta("casco", 35)
					conta(j, XP.CONSERTA, "consertos")
				end
			end })
	end
	for i, p in ipairs({ { 0, -0.6, -11 }, { 0, -0.6, 11 }, { 0, 13.2, -11 }, { 0, 13.2, 11 } }) do
		reg("Desvira" .. i, p[1], p[2], p[3], { texto = "EMPURRAR O ÔNIBUS", sub = "Quanto mais gente, mais rápido", tempo = 60, tarefa = "empurra", icone = "forca", lugar = "fora", raio = 15, prioridade = 9, ativo = false,
			passo = function(plr, dt)
				J.marca(J.de(plr), "tarefas", dt / 5)
				return not Onibus.empurra(dt)
			end, faz = function() end })
	end
	X.passo()
end

--- 5 vezes por segundo: liga e desliga pontos conforme o estado das peças.
function X.passo()
	local e = Onibus.e
	if not e or not defs.Motorista then return end
	local tombado = (Onibus.modelo:GetAttribute("Tombado") or 0) ~= 0
	portas(tombado)
	for nome in pairs(Dados.ASSENTOS) do -- lugar ocupado não é oferecido
		if defs[nome] then Interacoes.ativa(defs[nome], J.vago(nome)) end
	end
	for i = 1, 4 do Interacoes.ativa(defs["Desvira" .. i], tombado) end
	for r in pairs(Dados.RODAS) do Interacoes.ativa(defs["Pneu" .. r], not tombado and e.pneus[r] <= 45) end
	Interacoes.ativa(defs.Motor, not tombado and e.saudeMotor < 90)
	Interacoes.ativa(defs.MotorDentro, not tombado and e.saudeMotor < 90)
	Interacoes.ativa(defs.LataE, not tombado and e.casco <= 95)
	Interacoes.ativa(defs.LataD, not tombado and e.casco <= 95)
	Interacoes.ativa(defs.Eletrica, e.bateria < 90)
	Interacoes.ativa(defs.Diesel, not tombado and e.diesel < Config.ONIBUS.TANQUE - 0.5)
	local seca = not tombado and Tarefas.seca() ~= nil
	Interacoes.ativa(defs.Radiador, seca)
	Interacoes.ativa(defs.Mangueira, seca and X.mangueira ~= nil and (X.mangueira()))
	X.usaJato = math.max(0, (X.usaJato or 0) - 1)
	if X.jato then X.jato(X.usaJato > 0) end
	Interacoes.muda(defs.AguaBus, { texto = e.agua < AGUA_COPO and "ENCHER O FILTRO" or "BEBER ÁGUA", sub = e.agua < AGUA_COPO and "Gasta 1 garrafa" or math.floor(e.agua / AGUA_COPO) .. " copos no filtro" })
	cozinha() -- os sobreviventes também comem dos pratos
	Interacoes.muda(defs.Bagageiro, { texto = "BAGAGEIRO", sub = #e.cargas .. " de " .. #Dados.CARGAS .. " cargas" })
end

function X.def(nome) return defs[nome] end

--- Estoque pelo painel: pega ou guarda. -> ok, motivo
function X.estoquePega(j, item)
	if not Itens.ITENS[item] or not J.livre(j) or not (j.bp or J.pertoDoOnibus(j, 11)) then return false end
	if not Onibus.tem(item) then return false, "ACABOU" end
	local ok, motivo = J.da(j, item)
	if not ok then return false, motivo end
	Onibus.retira(item)
	return true
end
function X.estoqueGuarda(j, item)
	if not Itens.ITENS[item] or not J.livre(j) or not (j.bp or J.pertoDoOnibus(j, 11)) or not J.tem(j, item) then return false end
	if not Onibus.guarda(item) then return false, "NÃO CABE NO ESTOQUE" end
	J.gasta(j, item)
	return true
end

return X
