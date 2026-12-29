-- Partida: a viagem do começo ao fim (Story: LASTBUS-PARTIDA). Rodoviária -> estrada -> parada -> fuga -> abrigo -> resultado -> de novo.
-- Liga os módulos entre si, recebe os pedidos dos clientes (tudo conferido aqui) e publica o estado em ReplicatedStorage.Estado.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Dados = require(Shared.OnibusDados)
local GenteRegra = require(Shared.GenteRegra)
local Itens = require(Shared.ItensDados)
local Regioes = require(Shared.Regioes)
local Profissoes = require(Shared.Profissoes)
local Regra = require(Shared.PartidaRegra)
local Rota = require(Shared.Rota)
local Salas = require(Shared.SalasRegra)
local Textos = require(Shared.Textos)
local Titulos = require(Shared.Titulos)
local Viagem = require(Shared.Viagem)
local M = script.Parent
local Bordo, Interacoes, J, Kit, Lugares = require(M.Bordo), require(M.Interacoes), require(M.Jogadores), require(M.Kit), require(M.Lugares)
local Mapa, Onibus, Perigos, Portoes, Resgate = require(M.Mapa), require(M.Onibus), require(M.Perigos), require(M.Portoes), require(M.Resgate)
local Salvamento, Sobreviventes, Tarefas, Tempestade = require(M.Salvamento), require(M.Sobreviventes), require(M.Tarefas), require(M.Tempestade)
local X = {}
local C, T, XP = Config.PARTIDA, Config.TORNADO, Config.XP

X.agora = Relogio.agora
X.sorte = math.random
X.teleporte = nil -- Teleporte.criar(): existe quando dá para voltar ao terminal (nunca no Studio)

local estado, remotos, p -- p = estado da partida atual
local publicado = {}

local function att(nome, v)
	if publicado[nome] ~= v then
		publicado[nome] = v
		estado:SetAttribute(nome, v)
	end
end

--- Evento para um jogador (ou todos, com nil).
function X.evento(plr, ev)
	if not remotos then return end
	if plr then
		if plr.Parent then remotos.Evento:FireClient(plr, ev) end
	else
		remotos.Evento:FireAllClients(ev)
	end
end
local function aviso(plr, texto) if texto and texto ~= "" then X.evento(plr, { t = "aviso", texto = texto }) end end

local function ganha(j, xp)
	if not p or p.fase == "fim" then return end
	j.xpViagem = (j.xpViagem or 0) + xp
	J.att(j, "XPViagem", math.floor(j.xpViagem))
end

--- Conta de diesel de cada parada, guardada: dar ré até a parada de trás não apaga o que já foi posto no tanque.
local function contaDe(i)
	local c = p.contas[i or 0]
	if not c then
		c = { litros = 0, precisa = i == 1 and C.OBJETIVO_DIESEL or 0 }
		p.contas[i or 0] = c
	end
	return c
end

-- portões --------------------------------------------------------------------------------------------------------------
local function portoes()
	p.portao = Portoes.monta(Viagem.abrigo(), Mapa.pasta(), { sub = "Só com o ônibus inteiro dentro", faz = function() X.fechaPortao() end })
	if Viagem.id() == "longa" and Rota.pontos("tunel10.Portao1")[1] then
		p.descanso = Portoes.monta("tunel10", Mapa.pasta(), { sub = "Segura O Devorador por " .. C.PORTAO_SEGURA .. " segundos", faz = function(g, plr)
			local porta = Rota.projeta(g.x, 0, "A")
			local saida, centro = Rota.ponto(Rota.regioes[2].ini, "A")
			if not Portoes.fecha(g, function()
				if Tempestade.s >= porta then return end
				Tempestade.segura(porta - T.RAIO_NUCLEO, C.PORTAO_SEGURA, {
					dentro = function(q) return q.X > g.x and q.X < saida and math.abs(q.Z - centro) < 30 end,
					chegou = function() X.evento(nil, { t = "segurou", lugar = g.lugar, s = C.PORTAO_SEGURA }) end,
					cede = function() X.evento(nil, { t = "cede", lugar = g.lugar, em = C.PORTAO_CEDE }) end,
					abriu = function()
						Portoes.arromba(g)
						X.evento(nil, { t = "arrombou", lugar = g.lugar })
					end,
				})
			end) then return end
			X.evento(nil, { t = "portao", lugar = g.lugar })
			ganha(J.de(plr), XP.CONSERTA)
		end })
	end
end

--- O ônibus inteiro passou do portão do abrigo?
function X.noTunel() return Portoes.dentro(p.portao) end

function X.fechaPortao()
	if not Portoes.fecha(p.portao, function() att("Portao", "fechado") end) then return false end
	att("Portao", "fechando")
	Tempestade.protege()
	X.evento(nil, { t = "portao", lugar = p.portao.lugar })
	return true
end

-- começo ---------------------------------------------------------------------------------------------------------------
local function chegada(i)
	local q = Rota.pontosCom("rodoviaria.Chegada")
	local a = q[(i - 1) % #q + 1]
	return CFrame.new(a[2], a[3], a[4]) * CFrame.Angles(0, math.rad(a[5]), 0)
end

local function vaga()
	local q = Rota.pontos("rodoviaria.Onibus1")[1]
	return CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4]), 0)
end

--- A turma se juntou dentro do ônibus, no terminal: aqui também já começa sentada, o anfitrião no volante.
local function senta(j)
	if j.daSala == 1 and J.senta(j, "Motorista") then return end
	for _, nome in ipairs(Dados.ORDEM_ASSENTOS) do
		if J.senta(j, nome) then return end
	end
end

--- Zera tudo e monta uma viagem nova. destino = "curta" | "longa" (padrão: o da última)
function X.comeca(semente, destino)
	semente = semente or math.floor(X.sorte() * 999983) + 1
	att("Destino", destino or publicado.Destino or C.DESTINO)
	local r = Random.new(semente)
	local function sorte() return r:NextNumber() end
	X.sorteio = sorte
	p = { id = (p and p.id or 0) + 1, fase = "rodoviaria", semente = semente, desde = X.agora(), n = 1, contas = {}, votos = {}, denovo = {}, chamada = false, avisos = {}, boca = {}, kmXP = 0 }
	Interacoes.limpa()
	Lugares.sorte = sorte
	Lugares.comeca()
	Mapa.aoMontar = Lugares.aoMontar
	Mapa.comeca(semente)
	Onibus.sorte = sorte
	Onibus.novo(vaga(), workspace)
	Tarefas.comeca()
	Bordo.monta()
	Sobreviventes.comeca(semente)
	Tempestade.comeca()
	Perigos.comeca(sorte)
	Mapa.passo(Onibus.posicao().X, {}, T.INICIO, X.montaTudo and 999 or 9)
	portoes()
	att("Semente", semente)
	att("Fase", "rodoviaria")
	att("Portao", "aberto")
	att("Chamada", false)
	att("ChamadaAte", 0)
	att("VotoA", 0)
	att("VotoB", 0)
	att("Rumo", "A")
	att("FimAte", 0)
	att("Litros", 0)
	p.conta = contaDe(1)
	att("Precisa", p.conta.precisa)
	att("Parada", 1)
	for i, j in ipairs(J.todos()) do
		J.zera(j)
		j.xpViagem, j.noAbrigo, j.pontoResgate, j.carregou = 0, nil, nil, nil
		J.att(j, "XPViagem", 0)
		Resgate.limpa(j)
		X.nasceEm(j, chegada(i), j.daSala ~= nil)
	end
	for _, j in ipairs(J.todos()) do if j.daSala then senta(j) end end
	X.dificuldade()
	X.publica()
end

function X.dificuldade()
	local n = J.quantos()
	J.solo = n <= 1
	Tempestade.ajusta(n)
	att("Solo", J.solo)
end

function X.nasceEm(j, cf, aBordo)
	if J.nasce(j, cf, aBordo) and j.plr.Character then X.corpoNovo(j) end
end

-- a turma que veio de uma sala do terminal (chega em segundos diferentes) e quem pediu para voltar para lá
local turma, volta = nil, nil

--- Lê a bagagem do teleporte: quem mais foi chamado para esta viagem. -> lugar da pessoa na sala (1 = anfitrião) ou nil
local function chegouDaSala(plr)
	local ok, d = pcall(function() return plr:GetJoinData() end)
	local b = ok and type(d) == "table" and Salas.lerDados(d.TeleportData, Config.MAX_JOGADORES)
	local lugar = b and table.find(b.jogadores, plr.UserId)
	if not lugar then return nil end
	plr:SetAttribute("DaSala", true) -- o aparelho pula a abertura
	if b.trajeto and not turma then X.mudaDestino(b.trajeto) end -- o que o anfitrião marcou no terminal
	if not turma then
		turma = { faltam = {}, ate = X.agora() + Config.SALAS.ESPERA_TURMA }
		for _, uid in ipairs(b.jogadores) do turma.faltam[uid] = true end
		for _, j in ipairs(J.todos()) do turma.faltam[j.plr.UserId] = nil end
	end
	turma.faltam[plr.UserId] = nil
	return lugar
end

--- Quantos da turma ainda estão a caminho (0 depois do prazo).
function X.chegando()
	if not turma or p.fase ~= "rodoviaria" or X.agora() > turma.ate then return 0 end
	local n = 0
	for _ in pairs(turma.faltam) do n = n + 1 end
	return n
end

--- Leva de volta, juntos, os que pediram quase ao mesmo tempo.
local function levaAoTerminal()
	local js = {}
	for plr in pairs(volta.gente) do table.insert(js, plr) end
	volta = nil
	Relogio.solta(function()
		if X.teleporte.paraTerminal(js, { v = 1, volta = true }) then return end
		for _, plr in ipairs(js) do X.naoFoi(plr) end
	end)
end
function X.naoFoi(plr)
	if not J.de(plr) then return end
	X.evento(plr, { t = "naoFoi" })
	X.evento(plr, { t = "aviso", texto = Textos.SALAS.falhou })
end

--- Quando o corpo some por qualquer motivo (reset, queda no vazio), nasce outro perto do ônibus.
function X.corpoNovo(j)
	local ch = j.plr.Character
	if j.vigia then j.vigia:Disconnect() end
	j.vigia = j.plr.CharacterRemoving:Connect(function(c)
		if c ~= ch or not j.plr.Parent or J.de(j.plr) ~= j then return end
		Relogio.depois(0.4, function()
			if not j.plr.Parent or J.de(j.plr) ~= j or (j.plr.Character and j.plr.Character ~= ch and j.plr.Character.Parent) then return end
			local dentro = p.fase ~= "rodoviaria" and p.fase ~= "fim"
			X.nasceEm(j, chegada(1), dentro)
		end)
	end)
end

--- Entrou no servidor. No meio da viagem acorda no banco de trás.
function X.entra(plr)
	local j = J.novo(plr)
	if J.quantos() == 1 and p.fase == "rodoviaria" and not Tempestade.ativa then p.desde = X.agora() end -- o servidor da turma abre vazio
	j.daSala = chegouDaSala(plr)
	Salvamento.carrega(plr, function(d)
		J.att(j, "XP", d.xp)
		J.att(j, "Viagens", d.viagens)
		J.att(j, "Chegadas", d.chegadas)
		if not j.prof and Profissoes.valida(d.prof) then
			j.prof = d.prof
			J.publica(j)
		end
	end)
	X.dificuldade()
	local aBordo = p.fase == "viagem" or p.fase == "abrigo"
	X.nasceEm(j, chegada(J.quantos()), aBordo or j.daSala ~= nil)
	if j.daSala then senta(j) end
	if aBordo then
		X.evento(plr, { t = "legenda", quem = "Você", texto = "Hã? Cochilei no banco de trás... Que barulho é esse?" })
		X.evento(nil, { t = "entrou", quem = plr.DisplayName })
	end
end

function X.sai(plr)
	local j = J.de(plr)
	if not j then return end
	if j.vigia then j.vigia:Disconnect() end
	Resgate.limpa(j)
	Interacoes.solta(plr)
	Sobreviventes.esquece(plr)
	X.fechaConta(j, false)
	J.sai(plr)
	p.votos[plr], p.denovo[plr], p.boca[plr] = nil, nil, nil
	if volta then volta.gente[plr] = nil end
	if X.teleporte then X.teleporte.esquece(plr) end
	X.dificuldade()
	Salvamento.sai(plr)
end

--- Soma a viagem no salvo (uma vez).
function X.fechaConta(j, chegou)
	if j.contaFechada == p.id then return end
	j.contaFechada = p.id
	local xp = math.floor(j.xpViagem or 0)
	Salvamento.soma(j.plr, { xp = xp, viagens = p.fase ~= "rodoviaria" and 1 or 0, chegadas = chegou and 1 or 0, resgates = math.floor(j.stats.resgates or 0),
		km = math.floor(Onibus.e.maiorS / Config.KM), prof = j.prof })
end

-- fim ------------------------------------------------------------------------------------------------------------------
function X.termina(motivo)
	if p.fase == "fim" then return end
	local venceu = motivo == "vitoria"
	local lista = {}
	for _, j in ipairs(J.todos()) do
		if venceu then
			ganha(j, XP.CHEGOU)
			if j.bp or J.posicao(j.plr) and J.posicao(j.plr).X > p.portao.x then j.chegou = true end
		end
		table.insert(lista, { id = j.plr.UserId, stats = j.stats })
	end
	local juntos = 0
	for _, j in ipairs(J.todos()) do if j.chegou or j.noAbrigo then juntos = juntos + 1 end end
	if venceu and #lista > 1 and juntos == #lista then
		for _, j in ipairs(J.todos()) do ganha(j, XP.EQUIPE_COMPLETA) end
	end
	p.fase = "fim"
	att("Fase", "fim")
	att("Chamada", false)
	local salvos = venceu and Sobreviventes.chega() or {}
	for _, j in ipairs(J.todos()) do j.xpViagem = (j.xpViagem or 0) + #salvos * XP.SOBREVIVENTE end
	local titulos, saida = Titulos.escolhe(lista), {}
	for _, j in ipairs(J.todos()) do
		local d = Salvamento.de(j.plr)
		local t = titulos[j.plr.UserId]
		table.insert(saida, { uid = j.plr.UserId, nome = j.plr.DisplayName, titulo = t.titulo, frase = t.frase, prof = j.prof, xp = math.floor(j.xpViagem or 0), total = d.xp + math.floor(j.xpViagem or 0), chegou = j.chegou or j.noAbrigo or false })
		X.fechaConta(j, venceu)
		j.chegou = nil
	end
	local s = Onibus.e.maiorS
	p.fimAte = X.agora() + C.FIM_TELA
	att("FimAte", Relogio.servidor() + C.FIM_TELA)
	att("DeNovo", 0)
	X.resultado = { t = "fim", venceu = venceu, motivo = motivo, km = math.floor(Rota.km(math.min(s, Viagem.fim())) * 10) / 10, tempo = math.floor(X.agora() - (p.partiu or p.desde)), juntos = juntos, total = #lista, jogadores = saida,
		salvos = salvos, desfecho = GenteRegra.desfecho(salvos) }
	X.evento(nil, X.resultado)
	if motivo == "onibus" then X.evento(nil, { t = "onibusLevado" }) end
end

-- estado público -------------------------------------------------------------------------------------------------------
--- Onde está o alvo do marcador na tela.
function X.alvo(nome)
	local e = Onibus.e
	if nome == "porta" then return Onibus.paraMundo(7.5, 5, Onibus.portaAberta("T") and 3.5 or -18.4)
	elseif nome == "volante" then return Onibus.paraMundo(-3.7, 8, -17.6)
	elseif nome == "bocal" then return Onibus.paraMundo(Dados.FORA.Diesel[1], Dados.FORA.Diesel[2] + 1, Dados.FORA.Diesel[3])
	elseif nome == "radiador" then return Onibus.paraMundo(Dados.FORA.Radiador[1], Dados.FORA.Radiador[2] + 1, Dados.FORA.Radiador[3])
	elseif nome == "agua" then return Lugares.agua(Rota.paradas[p.n], e.lado)
	elseif nome == "onibus" then return Onibus.posicao()
	elseif nome == "estrada" then
		local f = Viagem.forquilha(e.s)
		local x, z = Rota.ponto(e.s + 160, f and e.s < f.separa and estado:GetAttribute("Rumo") or e.lado)
		return Vector3.new(x, 5, z)
	elseif nome == "parada" then
		local q = Rota.pontos(Viagem.lugar(Rota.paradas[p.n], e.lado) .. ".Onibus1")[1]
		return Vector3.new(q[1], 5, q[3])
	elseif nome == "diesel" then return Lugares.diesel(Rota.paradas[p.n], e.lado)
	elseif nome == "alavanca" then return p.portao.alavanca.onde.Position
	elseif nome == "abrigo" then
		local q = Rota.pontos(Viagem.abrigo() .. ".Portao1")[1]
		return Vector3.new(q[1], 12, q[3])
	elseif nome == "galao" then return X.galaoPerto() end
	return nil
end

function X.galaoPerto()
	local melhor, d = nil, 1e9
	local b = Onibus.posicao()
	for m, q in pairs(Lugares.solto()) do
		if q.item == "galao" and m.Parent then
			local pos = m.PrimaryPart.Position
			local k = (pos - b).Magnitude
			if k < d then melhor, d = pos, k end
		end
	end
	return melhor and Vector3.new(melhor.X, melhor.Y + 2, melhor.Z) or nil
end

--- { nas mãos de alguém, soltos no chão }. Com `raio`, só os que estão a essa distância do ônibus.
local function galoes(raio)
	local mao, chao = 0, 0
	local b = Onibus.posicao()
	local function vale(pos) return not raio or pos and (pos - b).Magnitude < raio end
	for _, j in ipairs(J.todos()) do if j.mao == "galao" and vale(J.posicao(j.plr)) then mao = mao + 1 end end
	for m, q in pairs(Lugares.solto()) do if q.item == "galao" and m.PrimaryPart and vale(m.PrimaryPart.Position) then chao = chao + 1 end end
	return { mao, chao }
end

--- A parada em que se está ou a próxima. Cada uma tem a sua conta de diesel: da segunda em diante, pede o que falta para chegar à seguinte.
local function servico()
	local e = Onibus.e
	local q, i = Viagem.parada(e.s)
	if i ~= p.n then
		p.n, p.conta = i, contaDe(i)
		att("Parada", i or 0)
	end
	local c = p.conta
	if q and i > 1 and not c.trava then
		local vg = Viagem.cfg()
		local ao_chegar = e.diesel - math.max(0, q.s - e.s) / Config.KM * vg.LITROS_KM
		c.precisa = math.max(0, math.ceil((Viagem.trecho(i) * vg.LITROS_KM * C.DIESEL_FOLGA + C.DIESEL_RESERVA - ao_chegar) / 5) * 5)
		c.trava = e.s >= q.ini
	end
	att("Precisa", c.precisa)
	local _, f = Viagem.forquilha(e.s)
	if f ~= p.f then -- bifurcação nova: votos e escolha zerados
		p.f, p.votos, p.rumo = f, {}, nil
		att("VotoA", 0)
		att("VotoB", 0)
		att("Rumo", "A")
	end
	return q, i
end

function X.retrato()
	local e = Onibus.e
	local q, n = servico()
	local m = Onibus.modelo
	local aBordo, total, fora = 0, 0, {}
	for _, j in ipairs(J.todos()) do
		total = total + 1
		if j.bp then aBordo = aBordo + 1 else table.insert(fora, j) end
	end
	return { fase = p.fase, s = e.s, lado = e.lado, parada = q, n = n or 0, textos = q and Regioes.lugar(q, e.lado), via = q and Regioes.LISTA[q.regiao].via, escolha = q and Regioes.escolha(q), opcoes = q and Regioes.opcoes(q), seguinte = q and Viagem.seguinte(n),
		fim = Viagem.fim() - 60, chegada = Viagem.km(), motorista = Onibus.motorista ~= nil, motor = m:GetAttribute("Motor"), freio = m:GetAttribute("Freio"),
		estacionado = Onibus.estacionado(), tombado = (m:GetAttribute("Tombado") or 0) ~= 0, preso = m:GetAttribute("Preso"), diesel = e.diesel, autonomia = Onibus.autonomia(), litros = p.conta.litros, precisa = p.conta.precisa,
		tarefa = q and Tarefas.falta(n, e.lado), fez = Tarefas.fez(n), galoes = galoes(), aBordo = aBordo, total = total, fora = fora, portao = p.portao.estado, KM = Config.KM, solo = J.solo, chegando = X.chegando() }
end

function X.publica()
	local r = X.retrato()
	local o = p.fase == "fim" and { "", "", nil } or Regra.objetivo(r)
	att("Objetivo", o[1])
	att("ObjetivoSub", o[2])
	local a = o[3] and X.alvo(o[3])
	att("Alvo", a and Vector3.new(math.floor(a.X), math.floor(a.Y), math.floor(a.Z)) or nil)
	att("AlvoTipo", o[3])
	att("ABordo", r.aBordo)
	att("Total", r.total)
	local ids = {}
	for _, j in ipairs(r.fora) do table.insert(ids, tostring(math.floor(j.plr.UserId))) end
	att("Faltam", table.concat(ids, ","))
	att("Litros", math.floor(p.conta.litros))
	att("Pendente", r.litros < r.precisa or r.tarefa ~= nil and r.tarefa ~= false) -- a parada de agora ainda pede alguma coisa?
	Tarefas.publica(p.n)
	return r
end

-- Última chamada -------------------------------------------------------------------------------------------------------
local function chamada(r)
	local eta = Tempestade.eta(r.s)
	local quer = p.fase == "viagem" and Regra.chamada(p.chamada, eta, #r.fora, r.estacionado, T)
	if quer ~= p.chamada then
		p.chamada = quer
		att("Chamada", quer)
		if quer then X.evento(nil, { t = "chamada" }) end
	end
	if quer then
		att("ChamadaAte", math.floor((Relogio.servidor() + eta) * 2) / 2)
		if eta <= 36 and r.parada and r.s > r.parada.ini and r.s < r.parada.fim and p.avisos.cai ~= r.n then
			p.avisos.cai = r.n
			Lugares.aperta(Viagem.lugar(r.parada, r.lado))
		end
	end
	return eta
end

-- laços ----------------------------------------------------------------------------------------------------------------
--- 10 vezes por segundo.
function X.passo(dt)
	if not p then return end
	local agora = X.agora()
	Onibus.passo(dt, agora, { solo = J.solo, acelerando = p.acel and agora - p.acel < 0.7 })
	Interacoes.passo()
	if p.fase == "fim" then return end
	Tempestade.passo(dt, agora)
	Perigos.passo(dt, agora)
end

--- 5 vezes por segundo.
function X.passoLento(dt)
	if not p then return end
	local agora = X.agora()
	if volta and agora >= volta.em then levaAoTerminal() end
	if p.fase == "fim" then
		local n, total = 0, 0
		for _, j in ipairs(J.todos()) do
			total = total + 1
			if p.denovo[j.plr] then n = n + 1 end
		end
		att("DeNovo", n)
		if agora >= p.fimAte or total > 0 and n >= total then X.comeca() end
		return
	end
	J.passo(dt, p.fase ~= "rodoviaria")
	Tarefas.passo()
	Bordo.passo()
	Lugares.passo()
	Resgate.passo(agora)
	Sobreviventes.passo()
	local r = X.publica()
	local e = Onibus.e
	-- partida: motor ligado ou tempo demais na rodoviária
	if not Tempestade.ativa and r.total > 0 then
		if r.chegando == 0 and (r.motor or agora - p.desde > C.SIRENE_SOZINHA) then
			Tempestade.liga()
			X.evento(nil, { t = "sirene" })
		end
	end
	if p.fase == "rodoviaria" and e.s > 130 then
		p.fase = "viagem"
		p.partiu = agora
		for _ = 1, math.floor((#J.todos() - 1) / Config.ONIBUS.ESTOQUE_POR) do
			Onibus.guarda("agua")
			Onibus.guarda("comida")
		end
		att("Fase", "viagem")
		for _, j in ipairs(r.fora) do X.evento(nil, { t = "ficou", quem = j.plr.DisplayName }) end
	elseif p.fase == "viagem" and X.noTunel() then
		p.fase = "abrigo"
		p.chegouEm = agora
		att("Fase", "abrigo")
		X.evento(nil, { t = "tunel" })
	elseif p.fase == "abrigo" then
		if not X.noTunel() then
			if p.portao.estado == "aberto" then
				p.fase = "viagem"
				att("Fase", "viagem")
			end
		elseif p.portao.estado == "aberto" and Onibus.estacionado() and agora - p.chegouEm > C.PORTAO_AUTOMATICO or (p.portao.estado == "aberto" and agora - p.chegouEm > C.PORTAO_AUTOMATICO * 2) then
			X.fechaPortao()
		end
	end
	chamada(r)
	-- quilômetros valem experiência para quem está a bordo
	local kmAgora = math.floor(e.maiorS / Config.KM)
	if kmAgora > p.kmXP then
		p.kmXP = kmAgora
		for _, j in ipairs(J.todos()) do if j.bp then ganha(j, XP.KM) end end
	end
	-- motorista parado demais no meio da estrada
	if Onibus.motorista and p.fase == "viagem" and math.abs(e.v) < 1 and not r.estacionado then
		e.parado = (e.parado or 0) + dt
		if e.parado > C.PARADO_SAIU then
			local j = J.de(Onibus.motorista)
			if j then
				aviso(j.plr, "O VOLANTE FOI LIBERADO: VOCÊ PAROU DEMAIS")
				J.levantaDoBanco(j)
			end
		end
	else
		e.parado = 0
	end
	-- sem diesel longe de uma parada: sempre existe um galão por perto (o que ficou quilômetros atrás não conta)
	local perto = e.diesel <= 0 and p.fase == "viagem" and math.abs(e.v) < 1 and not Onibus.tem("galao") and galoes(C.GALAO_PERTO)
	if perto and perto[1] + perto[2] == 0 then
		local x, z, rumo = Rota.ponto(e.s + 70, e.lado)
		local rd = math.rad(rumo)
		Lugares.item("galao", Vector3.new(x - math.sin(rd) * 24, 0.1, z + math.cos(rd) * 24), 0.6)
		X.evento(nil, { t = "legenda", quem = "Rádio", texto = "Tem um galão largado na beira da pista, logo à frente de vocês. Corre!" })
	end
	-- acabou?
	local _, dePe, total = Resgate.sobrou()
	local fim = Regra.fim({ portao = p.portao.estado, casco = e.casco, dePe = dePe, total = total })
	if fim == "todos" and p.fase == "abrigo" then fim = nil end
	if fim then
		p.fimDesde = p.fimDesde or agora
		if fim ~= "todos" or agora - p.fimDesde > 3 then X.termina(fim) end
	else
		p.fimDesde = nil
	end
end

--- Janela do mapa: um trecho por vez, para não travar.
function X.passoMapa()
	if not p then return 0 end
	local xs = {}
	for _, j in ipairs(J.todos()) do
		local pos = J.posicao(j.plr)
		if pos then table.insert(xs, pos.X) end
	end
	return Mapa.passo(Onibus.posicao().X, xs, Tempestade.ativa and Tempestade.centro().X or T.INICIO, 1)
end

-- pedidos dos clientes -------------------------------------------------------------------------------------------------
local ACAO = {}

local function motorista(plr) return Onibus.motorista == plr end
local function avisaSe(plr, ok, motivo) if not ok then aviso(plr, motivo) end end

ACAO.usar = function(j, id) if type(id) == "string" then Interacoes.usar(j.plr, id) end end
ACAO.solta = function(j) Interacoes.solta(j.plr) end
ACAO.prof = function(j, id)
	if not Profissoes.valida(id) or j.prof == id then return end
	if p.fase ~= "rodoviaria" and j.bp == nil then return aviso(j.plr, "TROQUE DE PROFISSÃO DENTRO DO ÔNIBUS") end
	j.prof = id
	if Onibus.motorista == j.plr then Onibus.setMotorista(j.plr, id == "motorista") end
	J.velocidade(j)
	J.publica(j)
	X.evento(nil, { t = "prof", quem = j.plr.DisplayName, prof = id })
end
ACAO.embarca = function(j, porta)
	if (porta ~= "F" and porta ~= "T") or j.bp or not J.livre(j) or p.fase == "fim" then return end
	if not Onibus.portaAberta(porta) or math.abs(Onibus.velocidade()) > Config.ONIBUS.EMBARQUE_VMAX + 1.5 or (Onibus.modelo:GetAttribute("Tombado") or 0) ~= 0 then return end
	local _, _, hrp = J.corpo(j)
	if not hrp then return end
	local l = Onibus.paraLocal(hrp.Position)
	if l.X < 3.5 or l.X > 14 or Dados.portaEm(l.Z, 2.4) ~= porta or l.Y < -4 or l.Y > 11 then return end
	J.embarca(j, porta)
end
ACAO.desce = function(j)
	if p.fase == "fim" then return end
	avisaSe(j.plr, J.desce(j))
end
ACAO.senta = function(j, nome) if type(nome) == "string" then avisaSe(j.plr, J.senta(j, nome)) end end
ACAO.levanta = function(j) J.levantaDoBanco(j) end
ACAO.motor = function(j, sim) if motorista(j.plr) then avisaSe(j.plr, Onibus.liga(sim == true)) end end
ACAO.freio = function(j, sim) if motorista(j.plr) then Onibus.freioDeMao(sim == true) end end
ACAO.porta = function(j, qual) -- o motorista abre as duas; quem está ao lado também
	if qual ~= "F" and qual ~= "T" then return end
	if not (motorista(j.plr) or j.bp and Dados.portaEm(j.bp.z, 3) == qual or not j.bp and J.pertoDoOnibus(j, 6)) or not J.livre(j) then return end
	avisaSe(j.plr, Onibus.porta(qual, not Onibus.portaAberta(qual)))
end
for _, nome in ipairs({ "Farol", "Limpador", "LuzInterna" }) do
	ACAO[string.lower(nome)] = function(j) if motorista(j.plr) or j.bp and j.bp.z < -14 then avisaSe(j.plr, Onibus.alterna(nome)) end end
end
ACAO.manual = function(j) if motorista(j.plr) then Onibus.att("Manual", not Onibus.modelo:GetAttribute("Manual")) end end
ACAO.marcha = function(j, m) if motorista(j.plr) and (m == "R" or m == "N" or type(m) == "number" and m >= 1 and m <= 5 and m % 1 == 0) then Onibus.att("Marcha", tostring(m)) end end
ACAO.acel = function(j) if motorista(j.plr) then p.acel = X.agora() end end
ACAO.reboque = function(j)
	if not (motorista(j.plr) and Onibus.modelo:GetAttribute("Preso")) or p.rebocando then return end
	p.rebocando = true
	X.evento(nil, { t = "aviso", texto = "REBOCANDO O ÔNIBUS..." })
	Relogio.solta(function()
		Relogio.espera(5)
		Onibus.reboca()
		p.rebocando = false
	end)
end
ACAO.buzina = function(j)
	if not motorista(j.plr) then return end
	J.marca(j, "buzinas")
	local dupla = Onibus.buzina(X.agora())
	if Perigos.buzina() then J.marca(j, "bois") end
	X.evento(nil, { t = "buzina", dupla = dupla })
end
ACAO.corre = function(j, sim) J.corre(j, sim == true) end
ACAO.larga = function(j, item) if J.livre(j) then avisaSe(j.plr, J.larga(j, item)) end end
ACAO.usa = function(j, item, uid)
	if type(item) ~= "string" then return end
	local alvo = type(uid) == "number" and J.porId(uid) or nil
	if alvo then
		local a, b = J.posicao(j.plr), J.posicao(alvo.plr)
		if not a or not b or (a - b).Magnitude > Config.ALCANCE + Config.FOLGA then return aviso(j.plr, "LONGE DEMAIS") end
	end
	if item == "sinalizador" and J.livre(j) and J.gasta(j, "sinalizador") then
		J.att(j, "Sinal", Relogio.servidor() + 40)
		X.evento(nil, { t = "sinal", quem = j.plr.DisplayName, uid = j.plr.UserId })
		return
	end
	avisaSe(j.plr, J.usa(j, item, alvo))
end
--- Resposta na conversa com um sobrevivente.
ACAO.gente = function(j, id, escolha) if p.fase ~= "fim" then Sobreviventes.responde(j, id, escolha) end end
ACAO.passa = function(j, uid, item)
	local para = type(uid) == "number" and J.porId(uid) or nil
	if not para or item ~= nil and type(item) ~= "string" then return end
	local qual = item or j.mao
	local ok, motivo = J.passa(j, para, item)
	if ok then
		X.evento(para.plr, { t = "recebeu", item = qual, quem = j.plr.DisplayName })
	else
		aviso(j.plr, motivo)
	end
end
ACAO.poechao = function(j) J.poeNoChao(j) end
ACAO.estoquePega = function(j, item) if type(item) == "string" then avisaSe(j.plr, Bordo.estoquePega(j, item)) end end
ACAO.estoqueGuarda = function(j, item) if type(item) == "string" then avisaSe(j.plr, Bordo.estoqueGuarda(j, item)) end end
ACAO.frase = function(j, n)
	if type(n) ~= "number" or not Config.FRASES[n] then return end
	local agora = X.agora()
	if agora - (j.ultimaFrase or -9) < Config.FRASE_INTERVALO then return end
	j.ultimaFrase = agora
	J.marca(j, "frases")
	local pos = J.posicao(j.plr)
	if n == 3 and pos then p.pedido = { uid = j.plr.UserId, quem = j.plr.DisplayName } end
	X.evento(nil, { t = "frase", uid = j.plr.UserId, quem = j.plr.DisplayName, n = n, pos = pos })
end
ACAO.vota = function(j, lado)
	if lado ~= "A" and lado ~= "B" then return end
	p.votos[j.plr] = lado
	local a, b = 0, 0
	for plr, v in pairs(p.votos) do
		if plr.Parent then
			local peso = J.de(plr) and J.de(plr).prof == "navegador" and 2 or 1
			if v == "A" then a = a + peso else b = b + peso end
		end
	end
	att("VotoA", a)
	att("VotoB", b)
	if not p.rumo then att("Rumo", b > a and "B" or "A") end -- quem dirige ainda não escolheu: vale a maioria
	if j.prof == "navegador" then X.evento(nil, { t = "sugere", quem = j.plr.DisplayName, lado = lado }) end
end
--- Quem dirige escolhe o lado da bifurcação (a direção automática vai por ele); depois da divisão não muda mais.
ACAO.rumo = function(j, lado)
	local f = Viagem.forquilha(Onibus.e.s)
	if lado ~= "A" and lado ~= "B" or Onibus.motorista ~= j.plr or not f or Onibus.e.s > f.separa or p.fase == "fim" then return end
	if p.rumo == lado then return end
	p.rumo = lado
	att("Rumo", lado)
	X.evento(nil, { t = "rumo", quem = j.plr.DisplayName, lado = lado })
end
--- Troca o destino na rodoviária, enquanto o Devorador não andou. -> true se mudou
function X.mudaDestino(id)
	if not Config.VIAGENS[id] or p.fase ~= "rodoviaria" or Tempestade.ativa or publicado.Destino == id then return false end
	att("Destino", id)
	Mapa.refazLimites()
	for _, g in ipairs({ p.portao, p.descanso or p.portao }) do
		if g.pasta.Parent then
			Interacoes.remove(g.alavanca)
			g.pasta:Destroy()
		end
	end
	p.descanso = nil
	portoes()
	Tempestade.comeca()
	Perigos.comeca(X.sorteio)
	Tarefas.comeca() -- cada viagem tem as paradas dela
	return true
end
ACAO.destino = function(j, id)
	if X.mudaDestino(id) then X.evento(nil, { t = "destino", quem = j.plr.DisplayName, id = id, km = Viagem.km() }) end
end
ACAO.denovo = function(j) if p.fase == "fim" then p.denovo[j.plr] = true end end
--- Voltar ao terminal: quem aperta nos próximos instantes vai junto, para o mesmo servidor.
ACAO.terminal = function(j)
	if not X.teleporte then return end
	volta = volta or { gente = {}, em = X.agora() + Config.SALAS.VOLTA_JUNTO }
	volta.gente[j.plr] = true
	X.evento(j.plr, { t = "viajando", texto = "Voltando ao terminal…" })
end
X.ACAO = ACAO

--- Todo pedido passa por aqui: existe, não vem em rajada e não derruba o servidor.
function X.acao(plr, nome, a, b)
	local j = J.de(plr)
	if not j or not p or type(nome) ~= "string" or not ACAO[nome] then return false end
	local agora = X.agora()
	if agora - (j.janela or -9) > 1 then j.janela, j.pedidos = agora, 0 end
	j.pedidos = j.pedidos + 1
	if j.pedidos > 30 then return false end
	ACAO[nome](j, a, b)
	return true
end

function X.passoDentro(plr, x, z, giro)
	local j = J.de(plr)
	if j and p then J.passoDentro(j, x, z, giro, X.agora()) end
end

-- ligações entre módulos -----------------------------------------------------------------------------------------------
function X.inicia(remotosDoJogo)
	remotos = remotosDoJogo
	estado = RS:WaitForChild("Estado")
	publicado = {}
	turma, volta = nil, nil
	att("Terminal", X.teleporte ~= nil)
	if X.teleporte then X.teleporte.aoFalhar(X.naoFoi) end
	Interacoes.posicao = J.posicao
	Interacoes.contexto = function(plr)
		local j = J.de(plr)
		if not j then return { livre = false } end
		return { prof = j.prof, solo = J.solo, ferramenta = Bordo.ferramenta(j), livre = J.livre(j) and p.fase ~= "fim", dentro = j.bp ~= nil }
	end
	Interacoes.avisar = aviso
	J.evento, J.soltarItem = X.evento, Lugares.solta
	J.aoCair = function(j)
		Resgate.caiu(j)
		X.evento(nil, { t = "caiu", quem = j.plr.DisplayName, uid = j.plr.UserId })
	end
	J.aoLevantar = function(j)
		Resgate.limpa(j)
		X.evento(nil, { t = "levantou", quem = j.plr.DisplayName })
	end
	J.aoLevar = function(j)
		Resgate.limpa(j)
		X.evento(nil, { t = "levado", quem = j.plr.DisplayName, uid = j.plr.UserId })
	end
	J.aoEmbarcar = function(j, eraResgate)
		Resgate.embarcou(j, eraResgate)
		local r = X.retrato()
		if p.chamada and math.abs(Onibus.velocidade()) > 2 then J.marca(j, "ultimo") end
		if p.chamada and r.aBordo == r.total then
			ganha(j, XP.ULTIMO)
			X.evento(nil, { t = "todos", quem = j.plr.DisplayName })
		end
	end
	Lugares.evento, Lugares.ganha = X.evento, ganha
	Lugares.aoPegar = function(j, item) if item == "galao" then X.evento(nil, { t = "achou", quem = j.plr.DisplayName, item = item }) end end
	local function abasteceu(_, litros)
		local c = p.conta
		local antes = c.litros
		c.litros = antes + litros
		if p.n and antes < c.precisa and c.litros >= c.precisa then
			X.evento(nil, { t = "abastecido", km = math.floor(Onibus.autonomia()) })
			for _, q in ipairs(J.todos()) do ganha(q, XP.ABASTECE) end
		end
	end
	Lugares.aoAbastecer, Bordo.aoAbastecer = abasteceu, abasteceu
	Bordo.evento, Bordo.ganha = X.evento, ganha
	Bordo.mangueira, Bordo.jato = Lugares.mangueira, Lugares.jato
	Tarefas.lugares, Tarefas.ganha = Lugares, ganha
	Tarefas.evento = function(plr, ev)
		if ev.t == "tarefaFeita" then
			for _, q in ipairs(J.todos()) do ganha(q, XP.ABASTECE) end
		end
		X.evento(plr, ev)
	end
	Bordo.radar = function(j)
		X.evento(nil, { t = "previsao", quem = j.plr.DisplayName, lista = Perigos.previsao(j.prof == "meteorologista" and 3 or 1), eta = Tempestade.ativa and math.floor(Tempestade.eta(Onibus.e.s)) or nil })
	end
	Onibus.evento = X.evento
	Onibus.aoBater = function(dano, queda)
		if Onibus.motorista and J.de(Onibus.motorista) then J.marca(J.de(Onibus.motorista), "batidas") end
		X.evento(nil, { t = "batida", forca = math.floor(queda) })
	end
	Onibus.aoFalhar = function(qual, r)
		X.evento(nil, { t = "falha", qual = qual, roda = r })
	end
	Onibus.aoTombar = function(sentido, dePe)
		for _, j in ipairs(J.todos()) do
			if j.bp then
				local z = j.bp.z
				J.desce(j, true)
				J.poe(j, dePe * CFrame.new(-sentido * 13, 0, math.max(-18, math.min(18, z))) * CFrame.Angles(0, sentido * math.pi / 2, 0))
				J.machuca(j, 14)
			end
		end
		X.evento(nil, { t = "tombou" })
	end
	Resgate.evento, Resgate.ganha = X.evento, ganha
	Sobreviventes.evento, Sobreviventes.ganha = X.evento, ganha
	J.reservado, Bordo.ajudante, Perigos.antes = Sobreviventes.noBanco, Sobreviventes.pratos, Sobreviventes.avisoAntes
	Resgate.sTornado = function() return Tempestade.ativa and Tempestade.s or -1e9 end
	Resgate.aberto = function() return p ~= nil and p.fase ~= "fim" end
	Tempestade.evento, Perigos.evento = X.evento, X.evento
end

function X.estado() return p end

return X
