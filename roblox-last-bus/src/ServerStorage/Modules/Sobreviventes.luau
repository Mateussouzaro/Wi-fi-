-- Sobreviventes: a gente que espera nas paradas e viaja junto (Story: LASTBUS-GENTE). Aqui fica quem apareceu, onde está, a conversa, o caminho a pé
-- até o ônibus, o banco, a fome e a ajuda (ou o prejuízo) de cada um. Os aparelhos recebem só os atributos de ReplicatedStorage.Gente.<id> e
-- desenham os corpos (Gente.luau). Quem são e o que dizem: Shared/GenteDados; contas: Shared/GenteRegra; números: Config.GENTE.
-- Estados: espera (na parada) -> segue (andando até a porta) -> bordo -> (desce -> espera) | sai (no abrigo); fora = se abrigou por lá
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Dados = require(Shared.GenteDados)
local Itens = require(Shared.ItensDados)
local O = require(Shared.OnibusDados)
local Regra = require(Shared.GenteRegra)
local Rota = require(Shared.Rota)
local Textos = require(Shared.Textos)
local Viagem = require(Shared.Viagem)
local M = script.Parent
local Bordo, Interacoes, J, Lugares, Onibus = require(M.Bordo), require(M.Interacoes), require(M.Jogadores), require(M.Lugares), require(M.Onibus)
local Perigos, Relogio, Tempestade = require(M.Perigos), require(M.Relogio), require(M.Tempestade)
local C = Config.GENTE
local X = {}

X.evento = nil -- function(plr ou nil, tabela)
X.ganha = nil -- function(j, xp)

local gente = {} -- [id] = q
local usados, paradas, pegadas, ditas, sorte, pasta, pontos = {}, {}, {}, {}, math.random, nil, nil
local mudo, proxPapo, escondido = 0, 0, nil

local function att(q, nome, v)
	if q.pub[nome] ~= v then
		q.pub[nome] = v
		q.ficha:SetAttribute(nome, v)
	end
end
local function evento(plr, ev) if X.evento then X.evento(plr, ev) end end
local function avisa(plr, texto) evento(plr, { t = "aviso", texto = texto }) end
local function escolhe(l) return l[1 + math.floor(sorte() * #l) % #l] end

--- Fala com balão em cima da pessoa. solta = conversa à toa: cala se alguém falou agora há pouco. menos = quem já leu no painel.
--- alerta = é aviso de perigo
local function fala(q, texto, solta, menos, alerta)
	local agora = Relogio.agora()
	if solta and agora < mudo then return false end
	mudo = agora + C.SILENCIO
	evento(nil, { t = "fala", id = q.id, texto = texto, menos = menos, alerta = alerta })
	return true
end
X.fala = fala

-- consultas ------------------------------------------------------------------------------------------------------------
function X.todos() return gente end
function X.de(id) return gente[id] end
--- Quem viaja no ônibus agora, na ordem fixa de GenteDados.
function X.aBordo()
	local r = {}
	for _, id in ipairs(Dados.ORDEM) do
		if gente[id] and gente[id].estado == "bordo" then table.insert(r, gente[id]) end
	end
	return r
end
--- Está a bordo e em condição de ajudar? (com fome ninguém ajuda)
function X.tem(id)
	local q = gente[id]
	return q ~= nil and q.estado == "bordo" and q.faltas == 0 and q or nil
end
--- Assento ocupado por um sobrevivente (Jogadores.reservado).
function X.noBanco(nome)
	for _, q in pairs(gente) do
		if q.assento == nome then return true end
	end
	return false
end
--- Quantos ocupam banco ou já estão a caminho dele.
function X.quantos()
	local n = 0
	for _, q in pairs(gente) do
		if q.d.senta and (q.estado == "bordo" or q.estado == "segue") then n = n + 1 end
	end
	return n
end
function X.vagas() return Regra.vagas(J.quantos(), X.quantos(), C.MAX) end
--- Segundos a mais de aviso antes de um perigo, e quem avisa fala (Perigos.antes).
function X.avisoAntes()
	local mais, quem = 0, nil
	for id, s in pairs(C.AVISO) do
		local q = X.tem(id)
		if q and s > mais then mais, quem = s, q end
	end
	if quem then fala(quem, escolhe(quem.d.ajuda), false, nil, true) end
	return mais
end
function X.pratos() return X.tem("zefa") and C.PRATOS or 0 end

-- aparecer e sumir -------------------------------------------------------------------------------------------------------
local function parte(nome, x, y, z)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency, p.Size = true, false, false, false, 1, Vector3.new(2, 5, 2)
	p.CFrame = CFrame.new(x, y + 2.8, z)
	p.Parent = pontos
	return p
end

local function solta(q) -- tira o ponto de conversa de onde estiver
	if q.def then
		Interacoes.remove(q.def)
		if q.def.onde then q.def.onde:Destroy() end
		q.def = nil
	end
end

local function espera(q, x, y, z, giro)
	solta(q)
	q.estado, q.x, q.y, q.z, q.giro, q.assento, q.caminho = "espera", x, y, z, giro, nil, nil
	q.s = Rota.projeta(x, z, q.onde.lado or Onibus.e.lado)
	att(q, "Pos", Vector3.new(x, y, z))
	att(q, "Giro", giro)
	att(q, "Assento", nil)
	att(q, "Estado", "espera")
	local nome = Regra.ficha(q.id, q.flagra).nome
	q.def = Interacoes.registra(parte(q.id, x, y, z), { texto = q.d.bicho and "CHAMAR O " .. Textos.maiusculo(nome) or "CONVERSAR", sub = q.d.bicho and q.d.quem or nome, icone = "pessoa", raio = C.ALCANCE, lugar = "fora", prioridade = 2,
		faz = function(plr) X.conversa(plr, q.id) end })
end

--- Põe alguém num ponto do mapa. onde = { parada, lado, lugar }
function X.poe(id, x, y, z, giro, onde)
	if gente[id] then X.tira(id) end
	local ficha = Instance.new("Folder")
	ficha.Name = id
	local q = { id = id, d = Dados.GENTE[id], ficha = ficha, pub = {}, faltas = 0, vez = 0, roubado = {}, furtos = 0, afago = {}, achou = {}, onde = onde or {} }
	gente[id], usados[id] = q, true
	espera(q, x, y, z, giro)
	ficha.Parent = pasta
	return q
end

function X.tira(id)
	local q = gente[id]
	if not q then return end
	solta(q)
	q.ficha:Destroy()
	gente[id] = nil
end

--- Foi se abrigar por lá mesmo: ninguém se machuca, só não vai junto.
local function abriga(q)
	solta(q)
	q.estado, q.assento, q.caminho = "fora", nil, nil
	att(q, "Assento", nil)
	att(q, "Estado", "fora")
end

function X.comeca(semente)
	for id in pairs(gente) do X.tira(id) end
	pasta = RS:FindFirstChild("Gente")
	if not pasta then
		pasta = Instance.new("Folder")
		pasta.Name = "Gente"
		pasta.Parent = RS
	end
	pontos = workspace:FindFirstChild("GentePontos")
	if not pontos then
		pontos = Instance.new("Folder")
		pontos.Name = "GentePontos"
		pontos.Parent = workspace
	end
	local r = Random.new(semente % 999983 * 3 + 11)
	sorte = function() return r:NextNumber() end
	gente, usados, paradas, pegadas, ditas = {}, {}, {}, {}, {}
	mudo, proxPapo, escondido = 0, 0, nil
	pasta:SetAttribute("Escondido", nil)
	pasta:SetAttribute("Max", C.MAX)
end

local function pontosDe(lugar) return #Rota.pontosCom(lugar .. ".Gente") end

--- O ônibus tomou um dos braços da bifurcação: quem vai estar na parada dele?
local function aparece(i, lado)
	local quer = { bento = X.tem("zefa") ~= nil }
	local lista = Regra.escolhe(sorte, Rota.paradas[i][lado], usados, C.POR_PARADA + (J.quantos() >= C.GRUPO and 1 or 0), quer, pontosDe)
	for _, k in ipairs(lista) do
		local p = Rota.pontos(k.lugar .. ".Gente" .. k.ponto)[1]
		X.poe(k.id, p[1], p[2], p[3], p[4], { parada = i, lado = lado, lugar = k.lugar })
	end
	if #lista > 0 then evento(nil, { t = "gente", n = #lista }) end
end

-- andar até o ônibus -----------------------------------------------------------------------------------------------------
local raio = RaycastParams.new()
raio.FilterType = Enum.RaycastFilterType.Include
raio.RespectCanCollide = true

--- Dá para ir reto de a até b ({ x, y, z })? Nada sólido do mapa na largura do corpo, nem o próprio ônibus no meio.
function X.livre(a, b)
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local n = math.sqrt(dx * dx + dz * dz)
	if n < 0.05 then return true end
	if math.abs(dy) > 0.7 + n * 0.3 then return false end
	for k = 0, math.floor(n / 1.5) do
		local t = math.min(1, k * 1.5 / n)
		local l = Onibus.paraLocal(Vector3.new(a[1] + dx * t, a[2] + 3, a[3] + dz * t))
		if O.distanciaCasco(l.X, l.Z) < 0.8 then return false end
	end
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then return true end
	raio.FilterDescendantsInstances = { mapa }
	for lado = -1, 1 do
		local px, pz = -dz / n * 1.15 * lado, dx / n * 1.15 * lado
		for _, h in ipairs({ 1.3, 3.4 }) do
			if workspace:Raycast(Vector3.new(a[1] + px, a[2] + h, a[3] + pz), Vector3.new(dx, dy, dz), raio) then return false end
		end
	end
	return true
end

--- A porta para onde ir: a aberta, ou a mais perto. -> qual, ponto do lado de fora
local function porta(x, z)
	local melhor, nota, onde
	for _, k in ipairs({ "T", "F" }) do
		local p = O.PORTAS[k]
		local w = Onibus.paraMundo(O.PORTA_X_FORA, 0, (p.z0 + p.z1) / 2)
		local n = (w.X - x) ^ 2 + (w.Z - z) ^ 2 - (Onibus.portaAberta(k) and 1e6 or 0)
		if not nota or n < nota then melhor, nota, onde = k, n, w end
	end
	return melhor, onde
end

local function caminha(q, rastro)
	local k, w = porta(q.x, q.z)
	q.porta = k
	q.caminho = Regra.caminho({ q.x, q.y, q.z }, { w.X, w.Y, w.Z }, rastro or {}, X.livre)
	q.de = Relogio.servidor()
	att(q, "Porta", k)
	att(q, "Caminho", Regra.escreve(q.caminho))
	att(q, "De", q.de)
	att(q, "Estado", "segue")
end

--- Desistiu do ônibus (foi embora sem ele).
local function ficou(q)
	fala(q, q.d.ficou)
	abriga(q)
end

local function traz(q)
	for _, item in ipairs(C.TRAZ[q.id] or {}) do
		if not Onibus.guarda(item) and item == "galao" then Onibus.abastece(Config.ONIBUS.GALAO) end -- bagageiro cheio: vai direto no tanque
	end
end

local function embarca(q)
	local banco = nil
	if q.d.senta then
		banco = Regra.banco(function(n) return not J.vago(n) end)
		if not banco then return ficou(q) end
	end
	local agora = Relogio.agora()
	solta(q)
	q.estado, q.assento, q.caminho = "bordo", banco, nil
	q.dentro = Regra.porDentro(q.porta, banco)
	q.sentou = agora + q.dentro.comp / C.SOBE
	q.come = agora + C.COME * (q.d.bicho and 2 or 1)
	q.ajuda = q.sentou + (q.id == "valdo" and C.FURTO.COMECO or C.COMECO) + (q.magoa and C.MAGOA or 0)
	att(q, "Assento", banco)
	att(q, "Subiu", Relogio.servidor())
	att(q, "Estado", "bordo")
	local a = banco and O.ASSENTOS[banco]
	local nome = Regra.ficha(q.id, q.flagra).nome
	q.def = Bordo.registra("Gente_" .. q.id, a and a[1] or Regra.CHAO[1], a and a[2] + 2.2 or O.PISO + 1.6, a and a[3] or Regra.CHAO[2], { texto = q.d.bicho and "FAZER CARINHO" or "CONVERSAR", sub = nome, icone = q.d.bicho and "coracao" or "pessoa", raio = 6.5, prioridade = -1,
		faz = function(plr) if q.d.bicho then X.responde(J.de(plr), q.id, "carinho") else X.conversa(plr, q.id) end end })
	if not q.subiu then -- só na primeira vez que sobe
		q.subiu = true
		traz(q)
		local j = q.chamou and J.de(q.chamou)
		if j then
			J.marca(j, "acolheu")
			if X.ganha then X.ganha(j, Config.XP.ACOLHE) end
		end
	end
	evento(nil, { t = "subiu", id = q.id, n = X.quantos(), max = C.MAX })
end

local function anda(q)
	local x, y, z, giro, chegou = Regra.em(q.caminho, (Relogio.servidor() - q.de) * C.ANDA)
	q.x, q.y, q.z, q.giro = x, y, z, giro
	local b, v = Onibus.posicao(), math.abs(Onibus.velocidade())
	if (b.X - x) ^ 2 + (b.Z - z) ^ 2 > C.LARGA ^ 2 then return ficou(q) end
	if not chegou then return end
	local w = Onibus.paraMundo(O.PORTA_X_FORA, 0, (O.PORTAS[q.porta].z0 + O.PORTAS[q.porta].z1) / 2)
	if (w.X - x) ^ 2 + (w.Z - z) ^ 2 > 9 then -- o ônibus saiu do lugar: espera ele parar e vai de novo
		if v < 1 then caminha(q) end
		return
	end
	if (Onibus.modelo:GetAttribute("Tombado") or 0) ~= 0 then return end
	if Onibus.portaAberta(q.porta) and v <= Config.ONIBUS.EMBARQUE_VMAX then return embarca(q) end
	local k = porta(x, z)
	if k ~= q.porta and Onibus.portaAberta(k) then return caminha(q) end
	local agora = Relogio.agora()
	if agora > (q.pede or 0) then
		q.pede = agora + 9
		fala(q, q.d.bicho and q.d.ajuda[1] or escolhe(Textos.GENTE.porta))
	end
end

--- Desce na parada e volta a esperar ali perto (dá para chamar de novo).
local function desce(q)
	local k = Onibus.portaAberta("T") and "T" or "F"
	if not Onibus.portaAberta(k) then
		k = "T"
		Onibus.porta(k, true)
	end
	local p = O.PORTAS[k]
	local w = Onibus.paraMundo(O.PORTA_X_FORA + 4, 0, (p.z0 + p.z1) / 2)
	local f = Onibus.cf().LookVector
	fala(q, q.d.desce)
	q.onde = { lado = Onibus.e.lado }
	espera(q, w.X, w.Y, w.Z, math.deg(math.atan2(-f.X, -f.Z)) + 90)
	q.faltas, q.magoa = 0, nil
	att(q, "Fome", nil)
end

-- conversa ---------------------------------------------------------------------------------------------------------------
--- O ônibus está parado num lugar onde dá para alguém descer?
local function naParada()
	if not Onibus.estacionado() then return false end
	local p = Rota.parada(Onibus.e.s)
	return p ~= nil and Onibus.e.s > p.ini and Onibus.e.s < p.fim
end

local function eu(j, q)
	return { manda = Onibus.motorista == j.plr or q.chamou == j.plr, parado = naParada(), sucata = J.temOuEstoque(j, "sucata"), carinho = Relogio.agora() >= (q.afago[j.plr] or 0) }
end

local function mostra(j, q, texto, primeira)
	evento(j.plr, { t = "conversa", id = q.id, texto = texto, primeira = primeira, flagra = q.flagra, opcoes = Regra.opcoes(q, eu(j, q)) })
	fala(q, texto, false, j.plr.UserId)
end

--- Alguém puxou conversa.
function X.conversa(plr, id)
	local j, q = J.de(plr), gente[id]
	if not j or not q or q.estado ~= "espera" and q.estado ~= "bordo" then return end
	J.marca(j, "conversas")
	if q.estado == "espera" then return mostra(j, q, q.d.ola, true) end
	if q.faltas > 0 then return mostra(j, q, q.d.fome) end
	if not q.contou then
		q.contou = true
		return mostra(j, q, Regra.ficha(id, q.flagra).conta)
	end
	q.papo = (q.papo or 0) % #q.d.papo + 1
	mostra(j, q, q.d.papo[q.papo])
end

local function guarda(j, item) -- o que foi achado na revista: no ônibus vai para o estoque, na rua para a mochila de quem achou
	if j.bp or not J.da(j, item) then return Onibus.guarda(item) end
	evento(j.plr, { t = "pegou", item = item })
	return true
end

local ESCOLHA = {}
function ESCOLHA.vem(j, q)
	if q.estado ~= "espera" then return end
	if q.d.senta and X.vagas() <= 0 then return avisa(j.plr, string.format(Textos.GENTE.cheio, X.quantos())) end
	q.chamou = j.plr
	q.estado = "segue"
	Interacoes.ativa(q.def, false)
	caminha(q, pegadas[j.plr])
	fala(q, q.d.vem)
end
function ESCOLHA.nao(_, q) if q.estado == "espera" then fala(q, q.d.nao) end end
function ESCOLHA.revista(j, q)
	J.marca(j, "revistas")
	if q.id == "nunes" and not q.flagra then
		q.flagra = true
		att(q, "Flagra", true)
		for _, item in ipairs(C.CONFISSAO) do guarda(j, item) end
	elseif q.id == "valdo" and q.furtos > 0 then
		q.flagra = true
		att(q, "Flagra", true)
		for item, n in pairs(q.roubado) do
			for _ = 1, n do Onibus.guarda(item) end
		end
		q.roubado, q.furtos = {}, 0
	elseif not q.flagra then
		if q.id ~= "valdo" and not q.magoa then -- revistou gente honesta: fica de cara fechada por um tempo
			q.magoa = true
			if q.ajuda then q.ajuda = math.max(q.ajuda, Relogio.agora()) + C.MAGOA end
		end
		return mostra(j, q, q.d.revista)
	else
		return mostra(j, q, q.d.revista)
	end
	if q.def and q.id == "nunes" then Interacoes.texto(q.def, "CONVERSAR", q.d.depois.nome) end
	evento(nil, { t = "flagra", id = q.id, quem = j.plr.DisplayName })
	mostra(j, q, q.d.flagra)
end
function ESCOLHA.desce(j, q)
	if q.estado ~= "bordo" or not (Onibus.motorista == j.plr or q.chamou == j.plr) then return end
	if not naParada() then return avisa(j.plr, "SÓ DÁ PARA DESCER COM O ÔNIBUS ESTACIONADO NUMA PARADA") end
	desce(q)
end
function ESCOLHA.carinho(j, q)
	local agora = Relogio.agora()
	if not q.d.bicho or q.estado ~= "bordo" or agora < (q.afago[j.plr] or 0) then return end
	q.afago[j.plr] = agora + C.CARINHO.CADA
	j.e.vida = math.min(100, j.e.vida + C.CARINHO.VIDA)
	J.publica(j)
	evento(nil, { t = "carinho", id = q.id, quem = j.plr.DisplayName })
	fala(q, q.contou and escolhe(q.d.papo) or q.d.conta)
	q.contou = true
end
function ESCOLHA.troca(j, q)
	if q.id ~= "valdo" or not q.flagra or q.estado ~= "bordo" then return end
	if not J.gastaOuEstoque(j, "sucata") then return avisa(j.plr, "FALTA SUCATA PARA TROCAR") end
	for _, item in ipairs(C.TROCA) do Onibus.guarda(item) end
	mostra(j, q, escolhe(q.d.ajuda))
end
function ESCOLHA.fecha() end

--- O botão apertado na conversa. Tudo conferido aqui: distância, estado e o que a escolha pede. -> aceitou?
function X.responde(j, id, escolha)
	local q = type(id) == "string" and gente[id]
	local f = type(escolha) == "string" and ESCOLHA[escolha]
	if not j or not q or not f or not J.livre(j) or q.estado ~= "espera" and q.estado ~= "bordo" or not q.def then return false end
	if not Interacoes.confere(j.plr, q.def) then return false end
	f(j, q)
	return true
end

-- o que cada um faz a bordo. -> segundos até a próxima vez ------------------------------------------------------------------
local AJUDA = {}
local function dizAjuda(q, ...) -- não repete a cada conserto
	local agora = Relogio.agora()
	if agora < (q.disse or 0) then return end
	if fala(q, string.format(escolhe(q.d.ajuda), ...), true) then q.disse = agora + 30 end
end
function AJUDA.zefa(q)
	local p, agora = naParada() and Viagem.parada(Onibus.e.s), Relogio.agora()
	if p and not q.achou[p] then -- chegou numa parada: café para quem veio no ônibus, antes de todo mundo descer correndo
		local l = {}
		for _, j in ipairs(J.todos()) do
			if not j.caido and not j.perdido and (j.bp or J.pertoDoOnibus(j, 30)) then
				j.cafe = agora + C.CAFE.DURA
				table.insert(l, j)
				evento(j.plr, { t = "cafe", id = q.id, dura = C.CAFE.DURA })
			end
		end
		if #l == 0 then return 1 end
		q.achou[p] = true
		fala(q, string.format(escolhe(q.d.ajuda), escolhe(l).plr.DisplayName))
		return 3
	end
	if Bordo.serve() then -- acabou o prato pronto e tem mantimento cru: ela mesma cozinha
		fala(q, escolhe(q.d.cozinha))
		return C.COZINHA
	end
	return 3
end
function AJUDA.socorro(q)
	local pior, nota
	for _, j in ipairs(J.todos()) do
		if j.bp and not j.perdido then
			local n = j.caido and -100 or j.e.sangra and j.e.vida - 50 or j.e.vida
			if n < C.CURA.ABAIXO and (not nota or n < nota) then pior, nota = j, n end
		end
	end
	if not pior then return 3 end
	if pior.caido then
		if q.trata ~= pior then
			q.trata = pior
			return C.CURA.LEVANTA
		end
		J.levanta(pior)
	else
		pior.e.vida, pior.e.sangra = math.min(100, pior.e.vida + C.CURA.VIDA), false
		J.publica(pior)
	end
	q.trata = nil
	evento(pior.plr, { t = "curou", id = q.id })
	fala(q, string.format(escolhe(q.d.ajuda), pior.plr.DisplayName))
	return C.CURA.CADA
end
function AJUDA.tiao(q)
	local e, k, fez = Onibus.e, C.OFICINA, false
	if e.saudeMotor < k.MOTOR_ATE then
		Onibus.conserta("motor", math.min(k.MOTOR, k.MOTOR_ATE - e.saudeMotor))
		fez = true
	end
	if e.casco < k.CASCO_ATE then
		Onibus.conserta("casco", math.min(k.CASCO, k.CASCO_ATE - e.casco))
		fez = true
	end
	if fez then dizAjuda(q) end
	return k.CADA
end
function AJUDA.nunes(q)
	local k, e = C.LATARIA, Onibus.e
	if not q.flagra then return k.CADA end
	local parado = Onibus.estacionado()
	local ate = parado and k.PARADO_ATE or k.ANDANDO_ATE
	if e.casco < ate then
		Onibus.conserta("casco", math.min(parado and k.PARADO or k.ANDANDO, ate - e.casco))
		dizAjuda(q)
	end
	return k.CADA
end
function AJUDA.valdo(q)
	if q.flagra or q.furtos >= C.FURTO.MAX then return C.FURTO.CADA end
	local tem = {}
	for _, item in ipairs(Itens.ESTOQUE) do
		if Onibus.tem(item) then table.insert(tem, item) end
	end
	if #tem == 0 then return 10 end
	local item = escolhe(tem)
	if not Onibus.retira(item) then return 10 end
	q.roubado[item] = (q.roubado[item] or 0) + 1
	q.furtos = q.furtos + 1
	local texto = string.format(Textos.GENTE.sumiu[math.min(q.furtos, #Textos.GENTE.sumiu)], string.lower(Itens.ITENS[item].nome))
	for _, j in ipairs(J.todos()) do
		if j.bp then evento(j.plr, { t = "legenda", quem = "Você", texto = texto }) end
	end
	return C.FURTO.CADA
end
function AJUDA.iris(q)
	local l = Perigos.previsao(2)
	if #l == 0 then return C.PREVISAO end
	evento(nil, { t = "previsao", quem = q.d.nome, lista = l, calado = true })
	fala(q, string.format(escolhe(q.d.ajuda), string.lower(l[1].titulo)))
	return C.PREVISAO
end
function AJUDA.genival(q)
	if Onibus.velocidade() > 30 then dizAjuda(q) end
	return 20
end
function AJUDA.bento(q)
	local p = naParada() and Viagem.parada(Onibus.e.s)
	if not p or q.achou[p] then return 3 end
	q.achou[p] = true
	local l = {}
	for i, item in ipairs(C.ACHADOS) do table.insert(l, { item, (Onibus.e.estoque[item] or 0) * 10 + i }) end
	table.sort(l, function(a, b) return a[2] < b[2] end)
	for i = 1, 2 do Onibus.guarda(l[i][1]) end
	fala(q, escolhe(q.d.ajuda))
	evento(nil, { t = "achados", id = q.id, itens = { l[1][1], l[2][1] } })
	return 3
end
X.AJUDA = AJUDA

local function estoqueTem(k)
	if k == "pratos" then return (Onibus.modelo:GetAttribute("Pratos") or 0) > 0 end
	if k == "filtro" then return Onibus.e.agua >= 12 end
	return Onibus.tem(k)
end
local function come(q, agora)
	q.vez = q.vez + 1
	local k = Regra.refeicao(q.d.bicho and 1 or q.vez, estoqueTem)
	if k == "pratos" then Onibus.att("Pratos", Onibus.modelo:GetAttribute("Pratos") - 1)
	elseif k == "filtro" then Onibus.gastaAgua(12)
	elseif k then Onibus.retira(k) end
	if k then
		q.faltas = 0
		att(q, "Fome", nil)
		q.come = agora + C.COME * (q.d.bicho and 2 or q.id == "nunes" and not q.flagra and 0.5 or 1) / (J.solo and Config.VIDA.SOLO_CONSUMO or 1)
	else
		q.vez = q.vez - 1
		q.faltas = q.faltas + 1
		att(q, "Fome", true)
		q.come = agora + C.TENTA
		if q.faltas == 1 or q.faltas % 3 == 0 then fala(q, q.d.fome) end
	end
end

--- Conversa solta na estrada: primeiro o que um tem a dizer do outro, depois as frases de cada um.
local function papo(agora)
	local l = X.aBordo()
	local pronto = {}
	for _, q in ipairs(l) do if agora > q.sentou + 5 then pronto[q.id] = q end end
	for i, k in ipairs(Dados.CRUZA) do
		local a, b = pronto[k[1]], pronto[k[2]]
		if a and b and not ditas[i] then
			local vale = not k.se or k.se == "mentira" and not b.flagra or k.se == "furto" and b.furtos > 0
			if vale and (k.junta or agora >= proxPapo) and fala(a, k[3], true) then
				ditas[i] = true
				if k[4] then Relogio.depois(3.2, function() if b.estado == "bordo" then fala(b, k[4]) end end) end
				if k.junta then
					for _, j in ipairs(J.todos()) do
						if not j.caido then j.e.vida = math.min(100, j.e.vida + C.REENCONTRO.VIDA) end
						J.publica(j)
						if X.ganha then X.ganha(j, C.REENCONTRO.XP) end
					end
					evento(nil, { t = "reencontro" })
				end
				proxPapo = agora + C.PAPO[1]
				return
			end
		end
	end
	if agora < proxPapo or #l == 0 then return end
	proxPapo = agora + C.PAPO[1] + sorte() * (C.PAPO[2] - C.PAPO[1])
	local q = escolhe(l)
	if not pronto[q.id] or q.faltas > 0 then return end
	q.papo = (q.papo or 0) % #q.d.papo + 1
	fala(q, q.d.papo[q.papo], true)
end

--- Genival conta onde guardou um galão: só para quem quiser parar.
local function esconderijo()
	local k = C.ESCONDIDO
	if escondido or not X.tem("genival") or Viagem.fim() < k.S + 300 or Onibus.e.maiorS < k.S - 520 or Onibus.e.maiorS > k.S - 150 then return end
	local x, z, rumo = Rota.ponto(k.S, Onibus.e.lado)
	local rd = math.rad(rumo)
	x, z = x - math.sin(rd) * k.DESVIO, z + math.cos(rd) * k.DESVIO
	escondido = Vector3.new(x, 0.1, z)
	for i, item in ipairs(k.ITENS) do
		local d = (i - (#k.ITENS + 1) / 2) * 2.6
		Lugares.item(item, Vector3.new(x + math.cos(rd) * d, 0.1, z + math.sin(rd) * d), i * 0.7)
	end
	pasta:SetAttribute("Escondido", escondido)
	fala(X.tem("genival"), Textos.GENTE.escondido)
end

--- 5 vezes por segundo, enquanto a viagem dura.
function X.passo()
	local e, agora = Onibus.e, Relogio.agora()
	if not e or not pasta then return end
	-- pegadas de quem está fora
	for _, j in ipairs(J.todos()) do
		if j.bp or j.perdido then
			pegadas[j.plr] = nil
		else
			local pos = J.posicao(j.plr)
			if pos then
				pegadas[j.plr] = pegadas[j.plr] or {}
				Regra.marca(pegadas[j.plr], pos.X, math.max(0, pos.Y - 3), pos.Z)
			end
		end
	end
	-- quem espera na parada deste braço
	local p, i = Viagem.parada(e.s)
	if p and e.s > p.ini - C.APARECE and Onibus.braco() ~= "T" then
		local chave = i .. e.lado
		if not paradas[chave] then
			paradas[chave] = true
			aparece(i, e.lado)
		end
	end
	local sumiram = false
	for _, q in pairs(gente) do
		if q.estado == "espera" then
			local outro = q.onde.lado and Onibus.braco() ~= "T" and q.onde.lado ~= e.lado and e.s > q.s -- o ônibus foi pelo outro braço
			if outro or e.maiorS > q.s + 330 or Tempestade.ativa and Tempestade.s > q.s - 130 then
				abriga(q)
				sumiram = true
			end
		elseif q.estado == "segue" then
			anda(q)
		elseif q.estado == "bordo" then
			if agora >= q.come then come(q, agora) end
			if q.faltas > C.FALTAS and q.d.senta and naParada() then
				desce(q)
			elseif q.faltas == 0 and agora >= q.ajuda and AJUDA[q.id] then
				q.ajuda = agora + AJUDA[q.id](q)
			end
		end
	end
	if sumiram then evento(nil, { t = "legenda", quem = "Rádio", texto = Textos.GENTE.abrigou }) end
	e.economia = X.tem("genival") and C.DIESEL or nil
	papo(agora)
	esconderijo()
	if escondido and e.maiorS > C.ESCONDIDO.S + 160 then pasta:SetAttribute("Escondido", nil) end
end

--- Chegaram ao abrigo: quem veio no ônibus desce e vai para junto dos outros. -> { ids }
function X.chega()
	local r, lugares = {}, Rota.pontosCom(Viagem.abrigo() .. ".Gente")
	for i, q in ipairs(X.aBordo()) do
		table.insert(r, q.id)
		local a = lugares[i]
		if a then
			solta(q)
			local k = Onibus.portaAberta("F") and not Onibus.portaAberta("T") and "F" or "T"
			local w = Onibus.paraMundo(O.PORTA_X_FORA, 0, (O.PORTAS[k].z0 + O.PORTAS[k].z1) / 2)
			q.estado = "sai"
			att(q, "Porta", k)
			att(q, "Caminho", Regra.escreve({ { w.X, w.Y, w.Z }, { a[2], a[3], a[4] } }))
			att(q, "Giro", a[5])
			att(q, "De", Relogio.servidor() + (i - 1) * 0.9)
			att(q, "Estado", "sai")
		end
	end
	return r
end

--- Quem saiu do jogo deixa de ser "quem convidou".
function X.esquece(plr)
	pegadas[plr] = nil
	for _, q in pairs(gente) do
		q.afago[plr] = nil
		if q.chamou == plr then q.chamou = nil end
	end
end

return X
