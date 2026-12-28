-- FACELESS-SISTEMAS: o lobby. Planta do hall, regras dos elevadores (Shared/Salas), viagem (Modules/Viagem) e o servidor do lobby inteiro
-- com jogadores de mentira: entrar, liderar, contar, descer, falhar, partida só de amigos.
dofile("tests/comum.lua")
dofile("tests/grade.lua")
dofile("tests/conferir_planta.lua")
local Config = require(SHARED.Config)
local Planta = require(SHARED.Planta)
local D = require(SHARED.LobbyDados)
local P = Planta.montar(D)

-- 1. planta
CONFERIR(P, "hall")
local g = GRADE.nova(P, {})
local v = g.alcance(D.NASCER[1].x, 0, D.NASCER[1].z)
for i, n in ipairs(D.NASCER) do
	local no = g.no(n.x, 0, n.z)
	check(no and v[no], "nascer " .. i .. " livre")
end
check(#D.NASCER >= Config.LOBBY.MAX, "lugar para nascer de todos os " .. Config.LOBBY.MAX)
for i, c in ipairs(D.ELEVADORES) do
	local no = g.no(c, 0, 4)
	check(no and v[no], "frente do elevador " .. i .. " alcançável")
	local dentro = g.no(c, 0, -5)
	check(dentro and v[dentro], "cabine " .. i .. " alcançável")
end

-- 2. regras puras
local Salas, Capitulos = require(SHARED.Salas), require(SHARED.Capitulos)
local CS, REGRAS = Config.SALAS, Salas.regras(Config, Capitulos)
do
	local s = Salas.nova(1, REGRAS)
	check(s.dif == Config.DIFICULDADE_PADRAO and s.cap == 1 and not s.amigos, "sala nova começa no padrão")
	check(Salas.entrar(s, 11, 0, CS) and s.estado == "CONTANDO" and near(s.fim, CS.CONTAGEM), "o primeiro chama o elevador e a contagem começa")
	check(Salas.lider(s) == 11, "quem chegou primeiro lidera")
	check(Salas.entrar(s, 12, CS.CONTAGEM - 1, CS) and near(s.fim, CS.CONTAGEM - 1 + CS.ENTROU), "quem entra no fim garante mais uns segundos")
	check(not Salas.mudar(s, 12, "dif", "pesadelo", 1, CS), "quem não lidera não escolhe")
	check(Salas.mudar(s, 11, "dif", "pesadelo", 1, CS) and s.dif == "pesadelo", "o líder escolhe a dificuldade")
	local ok, m = Salas.mudar(s, 11, "dif", "impossivel", 1, CS)
	check(not ok and m == "invalido", "dificuldade inventada é recusada")
	ok, m = Salas.mudar(s, 11, "cap", 2, 1, CS)
	check(not ok and m == "fechado", "capítulo fechado é recusado")
	check(Salas.mudar(s, 11, "cap", 1, 1, CS), "capítulo aberto é aceito")
	check(Salas.mudar(s, 11, "amigos", true, 1, CS), "só amigos")
	ok, m = Salas.entrar(s, 13, 1, CS, false)
	check(not ok and m == "so_amigos", "desconhecido fica de fora")
	check(Salas.entrar(s, 13, 1, CS, true) and Salas.entrar(s, 14, 2, CS, true), "amigo entra")
	check(s.fim <= 2 + CS.CHEIA + 1e-6, "cheia: a contagem encurta")
	ok, m = Salas.entrar(s, 15, 2, CS, true)
	check(not ok and m == "cheia", "o quinto não cabe")
	check(Salas.apressar(s, 11, 2, CS) and s.fim <= 2 + CS.JA + 1e-6, "o líder manda descer já")
	check(Salas.sair(s, 11) and Salas.lider(s) == 12 and s.dif == "pesadelo", "o líder sai: o próximo lidera e as escolhas ficam")
	local ev = Salas.passo(s, s.fim, CS)
	check(ev[1] and ev[1].tipo == "teleportar" and #ev[1].ids == 3, "fim da contagem: descem os três")
	check(not Salas.sair(s, 12) and Salas.sair(s, 12, true), "descendo: ninguém sai pelo botão, só o servidor tira")
	check(not Salas.entrar(s, 16, 60, CS, true), "descendo: ninguém entra")
	check(Salas.falhou(s, 61, CS) and s.estado == "CONTANDO" and near(s.fim, 61 + CS.REPETIR), "falhou: conta de novo")
	Salas.sair(s, 13)
	Salas.sair(s, 14)
	check(s.estado == "ABERTA" and s.dif == Config.DIFICULDADE_PADRAO and not s.amigos, "vazia volta ao padrão")
	local d = Salas.lerDados({ jogadores = { 1, 2 }, dif = "insone", cap = 1 }, 4, REGRAS)
	check(d and d.dif == "insone" and #d.jogadores == 2, "a partida lê a dificuldade da viagem")
	d = Salas.lerDados({ jogadores = { 1 }, dif = "deus", cap = 9 }, 4, REGRAS)
	check(d and d.dif == Config.DIFICULDADE_PADRAO and d.cap == 1, "dados estranhos viram o padrão")
	for _, ruim in ipairs({ 1, { jogadores = {} }, { jogadores = { "a" } }, { jogadores = { 1.5 } }, { jogadores = { 1, 2, 3, 4, 5 } } }) do check(Salas.lerDados(ruim, 4, REGRAS) == nil, "lista inválida é recusada") end
	check(Capitulos.vizinho(5, 1) == 1 and Capitulos.vizinho(1, -1) == 5, "a lista de capítulos dá a volta")
end

-- 3. viagem: o jeito novo primeiro, o antigo como reserva, e quem falhou depois tenta o mesmo destino
do
	local Viagem = require(MODS.Viagem)
	local feitas, quebra, esperas = {}, 0, 0
	local V = Viagem.criar({ placeId = 1, tentativas = 3, espera = 1, esperar = function(s) esperas = esperas + s end, novoId = function() return "guid-1" end, reservar = function() return "codigo-1" end,
		teleportar = function(_, js, o)
			table.insert(feitas, { js, o })
			if quebra > 0 then
				quebra = quebra - 1
				error("fora do ar")
			end
			return true
		end })
	local ok, _, id = V.paraPartida({ { UserId = 1 } }, { v = 1 })
	check(ok and id == "guid-1" and feitas[1][2].id == "guid-1" and not feitas[1][2].codigo, "servidor reservado pelo ReservedServerId")
	quebra = 1
	ok, _, id = V.paraPartida({ { UserId = 1 } }, { v = 1 })
	check(ok and feitas[3][2].codigo == "codigo-1", "a segunda tentativa usa o código antigo")
	check(type(id) == "table" and id.codigo == "codigo-1", "e devolve o servidor para onde foram de verdade")
	ok, _, id = V.paraPartida({ { UserId = 2 } }, { v = 1 }, id)
	check(ok and feitas[4][2].codigo == "codigo-1" and feitas[4][2].id == nil and id.codigo == "codigo-1", "quem ficou para trás vai para o mesmo servidor dos amigos")
	quebra, esperas = 3, 0
	ok = V.paraPartida({ { UserId = 1 } }, { v = 1 }, "guid-9")
	check(not ok and esperas == 3 and V.diag.ultima.id == "guid-9", "três falhas: desiste, com espera crescente")
	local n = #feitas
	local plr = { UserId = 5 }
	check(V.repetir(plr, "Enum.TeleportResult.Failure", 1, "opcoes-do-evento") and feitas[n + 1][2].pronta == "opcoes-do-evento", "falhou depois de aceito: mesmo destino de novo")
	check(V.repetir(plr, "Enum.TeleportResult.IsTeleporting", 1, "x") and #feitas == n + 1, "já está viajando: não mexe")
	check(V.repetir(plr, "Enum.TeleportResult.Failure", 1, "x") and not V.repetir(plr, "Enum.TeleportResult.Failure", 1, "x"), "depois das tentativas, avisa")
	check(not V.repetir({ UserId = 6 }, "Enum.TeleportResult.Unauthorized", 1, "x"), "sem permissão não adianta insistir")
	V.paraLobby({ { UserId = 1 } }, { de = "partida" })
	check(feitas[#feitas][2].id == nil and feitas[#feitas][2].codigo == nil, "volta para um lobby público")
end

-- 4. o servidor do lobby
dofile("tests/palco.lua")
local viagens, falhar = {}, false
local amigosDe = { ["21:22"] = true }
PALCO.subir({ modo = "LOBBY", dados = D, viagem = { paraPartida = function(js, dados, id)
	table.insert(viagens, { js = js, dados = dados, id = id })
	if falhar then return false, "fora do ar", id or "srv" .. #viagens end
	return true, nil, id or "srv" .. #viagens
end, paraLobby = function() return true end } })
check(#H.diagnostico.erros == 0, "o lobby sobe sem erro: " .. table.concat(H.diagnostico.erros, " | "):sub(1, 400))
local L = H.lobby
ctx.amigos = nil
local RSx = game:GetService("ReplicatedStorage")
local EL = RSx.Elevadores
check(#EL:GetChildren() == 4 and EL["1"]:GetAttribute("Estado") == "ABERTA", "quatro elevadores livres publicados")
local hotel = workspace.Hotel
check(hotel:GetAttribute("Luz_terreo") == true and hotel:GetAttribute("Luz_elevador") == true, "o hall está aceso")
check(H.hotel.itens.cabine1.modelo:GetAttribute("GradeFrente") == 1 and H.hotel.grades.el1.CanCollide == false, "a grade começa aberta")
local CS2 = game:GetService("CollectionService")
check(#CS2:GetTagged("Indicador") == 4, "um quadro luminoso por elevador")

local function naCabine(i) return Vector3.new(D.ELEVADORES[i], 3, -5) end
local FORA = Vector3.new(0, 3, 14)
local a, b = JOGADOR(21, FORA), JOGADOR(22, FORA)
local c, d = JOGADOR(23, FORA), JOGADOR(24, FORA)
local e = JOGADOR(25, FORA)
ANDAR(0.3)
check(a:GetAttribute("Estado") == "lobby" and a.Character.Humanoid.WalkSpeed == Config.LOBBY.ANDAR, "quem chega anda pelo hall")
check(ACHAR("config", a), "as configurações salvas chegam ao aparelho")
IR(a, naCabine(2))
ANDAR(0.2)
check(a:GetAttribute("Elevador") == 2 and EL["2"]:GetAttribute("N") == 1 and EL["2"]:GetAttribute("Lider") == 21, "pisou na cabine: entrou e lidera")
check(EL["2"]:GetAttribute("Fim") > MOCK_TIME + CS.CONTAGEM - 2 and H.hotel.molduras.el2:GetAttribute("Ponteiro") == 1, "contagem publicada e o ponteiro anda")
check(H.lobby.acao(a, "sala_dif", "insone") and EL["2"]:GetAttribute("Dif") == "insone", "o líder escolhe a dificuldade")
check(not L.acao(a, "sala_cap", 3) and ACHAR("aviso", a).chave == "capitulo_fechado", "capítulo 3 ainda fechado: avisa")
check(L.acao(a, "sala_amigos", true) and EL["2"]:GetAttribute("Amigos") == true, "partida só de amigos")
-- só amigos: 22 é amigo, 23 não
local perguntas = 0
rawset(b, "IsFriendsWithAsync", function(_, uid) perguntas = perguntas + 1 return amigosDe[uid .. ":22"] == true end)
rawset(c, "IsFriendsWithAsync", function(_, uid) perguntas = perguntas + 1 return amigosDe[uid .. ":23"] == true end)
IR(b, naCabine(2) + Vector3.new(1.5, 0, 0))
IR(c, naCabine(2) + Vector3.new(-1.5, 0, 0))
ANDAR(0.6)
check(b:GetAttribute("Elevador") == 2 and EL["2"]:GetAttribute("N") == 2, "amigo entra")
check(c:GetAttribute("Elevador") == nil and ACHAR("aviso", c).chave == "so_amigos" and c.Character.HumanoidRootPart.Position.Z > 2, "desconhecido volta para o hall com aviso")
check(perguntas == 2, "a amizade é perguntada uma vez só (" .. perguntas .. ")")
check(not L.acao(b, "sala_dif", "hospede") and EL["2"]:GetAttribute("Dif") == "insone", "quem não lidera não muda nada")
-- sair andando e pelo botão
IR(b, FORA)
ANDAR(0.2)
check(b:GetAttribute("Elevador") == nil and EL["2"]:GetAttribute("N") == 1, "saiu andando: saiu da sala")
check(L.acao(a, "sala_sair") and a:GetAttribute("Elevador") == nil and a.Character.HumanoidRootPart.Position.Z > 2, "o botão põe do lado de fora")
check(EL["2"]:GetAttribute("Estado") == "ABERTA" and EL["2"]:GetAttribute("Amigos") == false, "vazio: livre e no padrão")
ANDAR(0.2)
check(H.hotel.molduras.el2:GetAttribute("Ponteiro") == 0, "o ponteiro volta")
-- cheia
ANDAR(CS.REENTRAR + 0.2)
for i, p in ipairs({ a, b, c, d }) do IR(p, naCabine(3) + Vector3.new(i - 2.5, 0, 0)) end
ANDAR(0.2)
check(EL["3"]:GetAttribute("N") == 4, "quatro na cabine")
IR(e, naCabine(3))
ANDAR(0.2)
check(e:GetAttribute("Elevador") == nil and ACHAR("aviso", e).chave == "sala_cheia" and e.Character.HumanoidRootPart.Position.Z > 2, "o quinto fica de fora")
check(EL["3"]:GetAttribute("Fim") - MOCK_TIME <= CS.CHEIA, "cheia: desce logo")
check(L.acao(a, "sala_ja"), "descer já")
-- descida: a grade fecha antes de viajar; a primeira viagem falha
falhar = true
ANDAR(CS.JA + 0.2, function() return EL["3"]:GetAttribute("Estado") == "TELEPORTANDO" end)
check(H.hotel.grades.el3.CanCollide == true and H.hotel.itens.cabine3.modelo:GetAttribute("GradeFrente") == 0, "a grade fecha")
check(ACHAR("viagem", b) and #viagens == 0, "aviso da descida antes do teleporte")
check(not L.acao(b, "sala_sair") and ACHAR("aviso", b).chave == "sala_travada", "descendo, ninguém sai")
ANDAR(Config.LOBBY.GRADE_S + 0.2)
check(#viagens == 1 and #viagens[1].js == 4 and viagens[1].dados.dif == Config.DIFICULDADE_PADRAO and #viagens[1].dados.jogadores == 4, "o grupo inteiro viaja junto com as escolhas")
check(EL["3"]:GetAttribute("Estado") == "CONTANDO" and ACHAR("viagem_falhou", a) and H.hotel.grades.el3.CanCollide == false, "falhou: a grade abre, avisa e conta de novo")
falhar = false
ANDAR(CS.REPETIR + Config.LOBBY.GRADE_S + 0.5)
check(#viagens == 2 and viagens[2].id == nil and EL["3"]:GetAttribute("Estado") == "TELEPORTANDO", "segunda viagem: servidor novo (ninguém tinha chegado)")
-- três chegam, um fica para trás: tenta alcançar o MESMO servidor
for _, p in ipairs({ a, b, c }) do SAIR(p) end
ANDAR(0.2)
check(EL["3"]:GetAttribute("N") == 1, "quem chegou sai do servidor e da sala")
L.viagemFalhou(d, "Failure")
check(EL["3"]:GetAttribute("Estado") == "CONTANDO" and EL["3"]:GetAttribute("Lider") == 24, "quem ficou volta à contagem")
ANDAR(CS.REPETIR + Config.LOBBY.GRADE_S + 0.5)
check(#viagens == 3 and viagens[3].id == "srv2" and #viagens[3].dados.jogadores == 1, "e desce para o mesmo servidor dos amigos (" .. tostring(viagens[3] and viagens[3].id) .. ")")
SAIR(d)
ANDAR(0.3)
check(EL["3"]:GetAttribute("Estado") == "ABERTA" and H.hotel.grades.el3.CanCollide == false, "todos foram: o elevador volta e abre")
-- caiu do mapa (o piso não tinha chegado ao aparelho)
e.Character:PivotTo(CFrame.new(3, Config.JOGADOR.FUNDO - 5, 10))
ANDAR(0.1)
check((e.Character.PrimaryPart.Position - ctx.nascer(H.hotel.planta)).Magnitude < 0.5, "quem cai do hall volta ao ponto de nascer")
IR(e, FORA)
ANDAR(0.1)
-- pedidos estranhos
for _, x in ipairs({ { "sala_dif", {} }, { "sala_cap", "1" }, { "nada" }, { 7 }, { "sala_amigos", 1 }, { "config", 3 } }) do check(not L.acao(e, x[1], x[2]), "pedido estranho recusado: " .. tostring(x[1])) end
ANDAR(1.2)
local aceitos = 0
for _ = 1, 40 do if L.acao(e, "estado") then aceitos = aceitos + 1 end end
check(aceitos <= CS.LIMITE_ACOES, "limite de pedidos por segundo (" .. aceitos .. ")")
ANDAR(1.2)
check(L.acao(e, "config", { idioma = "en" }) and ctx.Dados.de(e).config.idioma == "en", "configuração salva no lobby")
-- o hall
local function prompt(nome) return hotel.Salas.hall:FindFirstChild(nome).Prompt end
IR(e, Vector3.new(-18, 3, 26))
USAR(prompt("LivroPrompt"), e)
check(ACHAR("arquivo", e), "o livro de hóspedes abre o arquivo")
USAR(prompt("SinoPrompt"), e)
check(ACHAR("som3d", e).som == "sino_balcao", "a campainha toca")
check(#H.diagnostico.erros == 0, "nenhum erro nos laços: " .. table.concat(H.diagnostico.erros, " | "):sub(1, 400))
FIM()
