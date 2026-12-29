-- Partida: a viagem do começo ao fim (Story: LASTBUS-PARTIDA). Rodoviária -> estrada -> parada -> fuga -> abrigo -> resultado -> de novo.
-- Liga os módulos entre si, recebe os pedidos dos clientes (tudo conferido aqui) e publica o estado em ReplicatedStorage.Estado.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Relogio = require(script.Parent.Relogio)
local Dados = require(Shared.OnibusDados)
local Itens = require(Shared.ItensDados)
local Profissoes = require(Shared.Profissoes)
local Regra = require(Shared.PartidaRegra)
local Rota = require(Shared.Rota)
local Titulos = require(Shared.Titulos)
local M = script.Parent
local Bordo, Interacoes, J, Kit, Lugares = require(M.Bordo), require(M.Interacoes), require(M.Jogadores), require(M.Kit), require(M.Lugares)
local Mapa, Onibus, Perigos, Resgate = require(M.Mapa), require(M.Onibus), require(M.Perigos), require(M.Resgate)
local Salvamento, Tempestade = require(M.Salvamento), require(M.Tempestade)
local X = {}
local C, T, XP = Config.PARTIDA, Config.TORNADO, Config.XP

X.PARADA = Rota.PARADA
X.agora = Relogio.agora
X.sorte = math.random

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

-- portão do abrigo -----------------------------------------------------------------------------------------------------
local function portao()
	local q = Rota.pontos("abrigo.Portao1")[1]
	local base = CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4]), 0)
	local pasta = Instance.new("Folder")
	pasta.Name = "Portao"
	pasta.Parent = Mapa.pasta()
	local function folha(sinal, abre)
		return base * CFrame.new(sinal * abre, 0, 0) * CFrame.Angles(0, sinal < 0 and math.pi or 0, 0)
	end
	p.folhas = {}
	for i, sinal in ipairs({ 1, -1 }) do
		local m = Kit.poe("abrigo_porta", folha(sinal, 27.2), pasta)
		if m then
			m.Name = "Folha" .. i
			m:SetAttribute("Fechada", folha(sinal, 0))
			p.folhas[i] = { m = m, fecha = folha(sinal, 0) }
		end
	end
	-- a alavanca fica do lado de dentro (local -Z entra no túnel)
	local a = Kit.poe("alavanca_portao", base * CFrame.new(23.5, 0, -9) * CFrame.Angles(0, math.rad(90), 0), pasta)
	local alvo = Instance.new("Part")
	alvo.Name = "Alavanca"
	alvo.Anchored, alvo.CanCollide, alvo.CanQuery, alvo.CanTouch, alvo.Transparency = true, false, false, false, 1
	alvo.Size = Vector3.new(1, 1, 1)
	alvo.CFrame = base * CFrame.new(22.4, 4, -9)
	alvo.Parent = a or pasta
	p.alavanca = Interacoes.registra(alvo, { texto = "FECHAR O PORTÃO", sub = "Só com o ônibus inteiro dentro", tempo = 2, tarefa = "portao", icone = "forca", raio = 11, lugar = "fora", prioridade = 5,
		pode = function() return X.noTunel(), "O ÔNIBUS PRECISA ENTRAR INTEIRO" end,
		faz = function() X.fechaPortao() end })
end

--- O ônibus inteiro passou do portão?
function X.noTunel()
	local q = Rota.pontos("abrigo.Portao1")[1]
	return Onibus.posicao().X - Dados.CASCO[3] / 2 > q[1] + 1.5
end

function X.fechaPortao()
	if p.portao ~= "aberto" then return false end
	p.portao = "fechando"
	att("Portao", "fechando")
	att("PortaoIni", Relogio.servidor())
	Interacoes.ativa(p.alavanca, false)
	Tempestade.protege()
	X.evento(nil, { t = "portao" })
	local id = p.id
	task.delay(C.PORTAO_SEGUNDOS, function()
		if not p or p.id ~= id then return end
		for _, f in ipairs(p.folhas) do
			if f.m.Parent then f.m:PivotTo(f.fecha) end
		end
		p.portao = "fechado"
		att("Portao", "fechado")
	end)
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

--- Zera tudo e monta uma viagem nova.
function X.comeca(semente)
	semente = semente or math.floor(X.sorte() * 999983) + 1
	local r = Random.new(semente)
	local function sorte() return r:NextNumber() end
	p = { id = (p and p.id or 0) + 1, fase = "rodoviaria", semente = semente, desde = X.agora(), litros = 0, portao = "aberto", votos = {}, denovo = {}, chamada = false, avisos = {}, boca = {}, kmXP = 0 }
	Interacoes.limpa()
	Lugares.sorte = sorte
	Lugares.comeca()
	Mapa.aoMontar = Lugares.aoMontar
	Mapa.comeca(semente)
	Onibus.sorte = sorte
	Onibus.novo(vaga(), workspace)
	Bordo.monta()
	Tempestade.comeca()
	Perigos.comeca(sorte)
	Mapa.passo(Onibus.posicao().X, {}, T.INICIO, X.montaTudo and 999 or 9)
	portao()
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
	att("Precisa", C.OBJETIVO_DIESEL)
	for i, j in ipairs(J.todos()) do
		J.zera(j)
		j.xpViagem, j.noAbrigo, j.pontoResgate, j.carregou = 0, nil, nil, nil
		J.att(j, "XPViagem", 0)
		Resgate.limpa(j)
		X.nasceEm(j, chegada(i), false)
	end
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

--- Quando o corpo some por qualquer motivo (reset, queda no vazio), nasce outro perto do ônibus.
function X.corpoNovo(j)
	local ch = j.plr.Character
	if j.vigia then j.vigia:Disconnect() end
	j.vigia = j.plr.CharacterRemoving:Connect(function(c)
		if c ~= ch or not j.plr.Parent or J.de(j.plr) ~= j then return end
		task.delay(0.4, function()
			if not j.plr.Parent or J.de(j.plr) ~= j or (j.plr.Character and j.plr.Character ~= ch and j.plr.Character.Parent) then return end
			local dentro = p.fase ~= "rodoviaria" and p.fase ~= "fim"
			X.nasceEm(j, chegada(1), dentro)
		end)
	end)
end

--- Entrou no servidor. No meio da viagem acorda no banco de trás.
function X.entra(plr)
	local j = J.novo(plr)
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
	X.nasceEm(j, chegada(J.quantos()), aBordo)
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
	X.fechaConta(j, false)
	J.sai(plr)
	p.votos[plr], p.denovo[plr], p.boca[plr] = nil, nil, nil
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
			if j.bp or J.posicao(j.plr) and J.posicao(j.plr).X > Rota.pontos("abrigo.Portao1")[1][1] then j.chegou = true end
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
	X.resultado = { t = "fim", venceu = venceu, motivo = motivo, km = math.floor(Rota.km(math.min(s, Rota.FIM)) * 10) / 10, tempo = math.floor(X.agora() - (p.partiu or p.desde)), juntos = juntos, total = #lista, jogadores = saida }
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
	elseif nome == "onibus" then return Onibus.posicao()
	elseif nome == "estrada" then
		local x, z = Rota.ponto(e.s + 160, e.lado == "T" and estado:GetAttribute("Rumo") or e.lado)
		return Vector3.new(x, 5, z)
	elseif nome == "parada" then
		local q = Rota.pontos(e.lado == "B" and "mercado.Onibus1" or "posto.Onibus1")[1]
		return Vector3.new(q[1], 5, q[3])
	elseif nome == "diesel" then
		local q = Rota.pontos(e.lado == "B" and "oficina.Uso1" or (Lugares.estado.energia.posto and "bomba_diesel.Uso1" or "gerador.Uso1"))[1]
		return q and Vector3.new(q[1], 5, q[3])
	elseif nome == "alavanca" then return p.alavanca.onde.Position
	elseif nome == "abrigo" then
		local q = Rota.pontos("abrigo.Portao1")[1]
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

function X.retrato()
	local e = Onibus.e
	local m = Onibus.modelo
	local aBordo, total, fora = 0, 0, {}
	for _, j in ipairs(J.todos()) do
		total = total + 1
		if j.bp then aBordo = aBordo + 1 else table.insert(fora, j) end
	end
	return { fase = p.fase, s = e.s, lado = e.lado, separa = Rota.SEPARA, parada = X.PARADA, fim = Rota.FIM - 60, motorista = Onibus.motorista ~= nil, motor = m:GetAttribute("Motor"), freio = m:GetAttribute("Freio"),
		estacionado = Onibus.estacionado(), tombado = (m:GetAttribute("Tombado") or 0) ~= 0, preso = m:GetAttribute("Preso"), diesel = e.diesel, autonomia = Onibus.autonomia(), litros = p.litros, precisa = C.OBJETIVO_DIESEL,
		galoes = galoes(), aBordo = aBordo, total = total, fora = fora, portao = p.portao, KM = Config.KM, solo = J.solo }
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
	att("Litros", math.floor(p.litros))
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
		if eta <= 36 and r.s > X.PARADA.ini and r.s < X.PARADA.fim and not p.avisos.cai then
			p.avisos.cai = true
			if r.lado == "B" then
				Lugares.derrubaPoste()
			else
				Lugares.luz("posto", false)
			end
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
	Bordo.passo()
	Lugares.passo()
	Resgate.passo(agora)
	local r = X.publica()
	local e = Onibus.e
	-- partida: motor ligado ou tempo demais na rodoviária
	if not Tempestade.ativa and r.total > 0 then
		if r.motor or agora - p.desde > C.SIRENE_SOZINHA then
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
			if p.portao == "aberto" then
				p.fase = "viagem"
				att("Fase", "viagem")
			end
		elseif p.portao == "aberto" and Onibus.estacionado() and agora - p.chegouEm > C.PORTAO_AUTOMATICO or (p.portao == "aberto" and agora - p.chegouEm > C.PORTAO_AUTOMATICO * 2) then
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
	local fim = Regra.fim({ portao = p.portao, casco = e.casco, dePe = dePe, total = total })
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
	task.spawn(function()
		task.wait(5)
		Onibus.reboca()
		p.rebocando = false
	end)
end
ACAO.buzina = function(j)
	if not motorista(j.plr) then return end
	J.marca(j, "buzinas")
	local dupla = Onibus.buzina(X.agora())
	X.evento(nil, { t = "buzina", dupla = dupla })
end
ACAO.corre = function(j, sim) J.corre(j, sim == true) end
ACAO.larga = function(j, item) if J.livre(j) then avisaSe(j.plr, J.larga(j, item)) end end
ACAO.usa = function(j, item, uid)
	if type(item) ~= "string" then return end
	local alvo = type(uid) == "number" and J.de(Players:GetPlayerByUserId(uid)) or nil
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
ACAO.passa = function(j, uid, item)
	local para = type(uid) == "number" and J.de(Players:GetPlayerByUserId(uid)) or nil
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
	if lado ~= "A" and lado ~= "B" or Onibus.motorista ~= j.plr or Onibus.e.s > Rota.SEPARA or p.fase == "fim" then return end
	if p.rumo == lado then return end
	p.rumo = lado
	att("Rumo", lado)
	X.evento(nil, { t = "rumo", quem = j.plr.DisplayName, lado = lado })
end
ACAO.denovo = function(j) if p.fase == "fim" then p.denovo[j.plr] = true end end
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
		local antes = p.litros
		p.litros = p.litros + litros
		if antes < C.OBJETIVO_DIESEL and p.litros >= C.OBJETIVO_DIESEL then
			X.evento(nil, { t = "abastecido", km = math.floor(Onibus.autonomia()) })
			for _, q in ipairs(J.todos()) do ganha(q, XP.ABASTECE) end
		end
	end
	Lugares.aoAbastecer, Bordo.aoAbastecer = abasteceu, abasteceu
	Bordo.evento, Bordo.ganha = X.evento, ganha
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
	Resgate.sTornado = function() return Tempestade.ativa and Tempestade.s or -1e9 end
	Resgate.aberto = function() return p ~= nil and p.fase ~= "fim" end
	Tempestade.evento, Perigos.evento = X.evento, X.evento
end

function X.estado() return p end

return X
