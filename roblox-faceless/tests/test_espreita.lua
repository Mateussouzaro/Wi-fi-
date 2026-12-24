-- FACELESS-SISTEMAS: os truques dele no hotel de verdade, um por um e com o contador que o smoke real lê: revista o esconderijo de que se
-- lembra, finge que foi embora e volta, apaga as luzes do trecho, espia por uma porta entreaberta e atravessa de quatro a passagem.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 11 })
local Config = require(SHARED.Config)
local Regra = require(SHARED.LuzRegra)
local Fresta = require(SHARED.Fresta)
local P, M, J, E, L = ctx.partida, ctx.monstro, ctx.Jogadores, ctx.Esconderijos, ctx.Luzes
local C = Config.MONSTRO
local A = JOGADOR(1)
local B = JOGADOR(2)
ANDAR(4 + Config.RODADA.INTRO)
for _, t in ipairs({ "chave", "energia", "fusiveis" }) do ctx.Portas.destrancar(t) end
for _, c in ipairs({ "andar", "terreo", "subsolo" }) do L.ligar(c, true) end
P.r.jogadores[2].protegidoAte = math.huge
IR(B, Vector3.new(-45, 3, 25))
local function por(pos, alvo)
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos = pos
	local d = alvo - pos
	M.yaw = math.atan2(-d.X, -d.Z)
	M.acordar()
	J.sons = {}
	P.r.jogadores[1].protegidoAte, P.r.jogadores[1].vida = 0, 100
end
local function at(k) return M.modelo:GetAttribute(k) end
local function ate(s, estado) return ANDAR(s, function() return M.ia.estado == estado end) end
local function folha(id) return ctx.Portas.porId[id].modelo:GetAttribute("Folha") end

-- 1. lembra do esconderijo usado: passa lá na ronda e abre
local arm
for _, e in ipairs(E.lista) do if e.tipo == "armario" and e.entrada.Y > 13 then arm = arm or e end end
por(Vector3.new(40, 14, -5), Vector3.new(0, 14, -5))
local function vezes(n) -- quantas vezes a ronda escolhe este armário em n sorteios
	local k = 0
	for _ = 1, n do
		M.recentes = {}
		local _, id = M.proximoNo()
		if id == arm.id then k = k + 1 end
	end
	return k
end
IR(A, Vector3.new(-45, 3, 28))
local antes = vezes(400)
require(SHARED.MonstroIA).usou(M.ia, arm.id)
require(SHARED.MonstroIA).usou(M.ia, arm.id)
local depois = vezes(400)
check(depois > antes + 10, "a ronda passa a incluir o esconderijo usado (" .. antes .. " -> " .. depois .. " em 400)")
M.rondar(arm.id)
check(ate(40, "SEARCH") and (M.pos - arm.entrada).Magnitude < 5, "vai até ele e revista")
check(ANDAR(4, function() return M.diag.lembrou == 1 end), "o contador registra: lembrou")
check(ANDAR(20, function() return M.ia.estado == "PATROL" end), "vazio: volta à ronda")

-- 2. finge que foi embora e volta calado
Config.MONSTRO.FINGIR.CHANCE = 1
por(arm.entrada, arm.corpo)
local IA = require(SHARED.MonstroIA)
IA.perseguir(M.ia, 1, arm.entrada, ctx.agora(), M.cfg, "teste")
M.ia.ultimaVez = ctx.agora() - 3
check(ate(60, "FINGIR"), "depois da busca, finge que vai embora")
local longe, calado, volta = 0, true, nil
local ok = ANDAR(60, function()
	longe = math.max(longe, (M.pos - arm.entrada).Magnitude)
	if M.ia.volta and not volta then volta = M.pos end
	if volta and M.ia.estado == "FINGIR" and at("Silencio") ~= true then calado = false end
	return M.ia.estado ~= "FINGIR"
end)
check(ok and M.ia.estado == "SEARCH" and longe > 10 and calado, string.format("afasta-se %.0f studs e volta sem ser ouvido", longe))
check((M.pos - M.ia.centro).Magnitude < 8, "até onde procurava")
check(M.diag.fingiu == 1 and M.diag.voltou == 1, "os contadores registram: fingiu e voltou")
Config.MONSTRO.FINGIR.CHANCE = 0.45

-- 3. apaga as luzes do trecho: só as do ambiente dele, uma depois da outra a partir da mais perto
por(Vector3.new(20, 14, -5), Vector3.new(80, 14, -5))
local ja = M.diag.apagou
local n, agora = M.apagar(), ctx.agora()
local ordem, fora = {}, 0
for _, e in ipairs(L.lista) do
	local de, fim = e.parte:GetAttribute("ApagadaDe"), e.parte:GetAttribute("ApagadaAte")
	if fim and fim > agora then
		if e.sala ~= "corredor_a" then fora = fora + 1 end
		table.insert(ordem, { d = (e.parte.Position - M.pos).Magnitude, de = de, ate = fim })
	end
end
table.sort(ordem, function(a, b) return a.d < b.d end)
check(n >= 3 and #ordem == n and fora == 0, "apaga " .. n .. " luzes, todas do corredor onde está")
local cresce = true
for i = 2, #ordem do if ordem[i].de <= ordem[i - 1].de then cresce = false end end
check(cresce and ordem[#ordem].d <= C.LUZES.ALCANCE and near(ordem[1].de, agora), "da mais perto para a mais longe")
local l = { circuito = "andar", sala = "corredor_a", de = ordem[2].de, ate = ordem[2].ate }
check(Regra.acesa(l, { andar = true }, agora) and not Regra.acesa(l, { andar = true }, l.de + 0.01) and Regra.acesa(l, { andar = true }, l.ate), "no aparelho cada uma apaga na sua vez e volta")
check(M.diag.apagou == ja + 1 and ACHAR("apagou") ~= nil, "o contador registra: apagou")
check(ANDAR(60, function()
	M.proxLuz, M.aliviar = 0, false
	return M.diag.apagou > ja + 1
end), "na ronda isso acontece sozinho")

-- 4. espia por uma porta entreaberta: do outro lado dela, sem ninguém o ver chegar
IR(A, Vector3.new(20, 17, -26)) -- dentro do 103
J.olhar(A, Vector3.new(0, 0, -1))
por(Vector3.new(75, 14, -50), Vector3.new(75, 14, -60))
check(M.pedirEspreita("espiar", 1, 20) == true and M.pedirEspreita("espiar", 1, 20) == false, "um pedido de cada vez")
local de = M.pos
check(ate(5, "ESPIAR"), "o diretor pede: ele espia")
local porta = M.espreita.porta
local e103 = ctx.Portas.porId.q103
check(porta == e103 and near(folha("q103"), C.ESPIAR.FRENTE.ABRE) and not porta.aberta and porta.solida, "a porta do quarto fica entreaberta e continua fechada para o corpo")
check(at("Acao") == "espiar" and at("Silencio") == true and at("Espia") == "q103" and at("Agachar") == 0, "o aparelho sabe a pose e a porta")
local cab = M.raiz.CFrame * Vector3.new(at("Espelho") and -Fresta.CABECA.X or Fresta.CABECA.X, Fresta.CABECA.Y, Fresta.CABECA.Z)
local olho = P.alvos()[1].olho
check(M.pos.Z > -10 and Fresta.ve(e103.cf, olho, cab, C.ESPIAR.FRENTE.ABRE, 1.7453292519943295) and not ctx.linha(olho, cab), "do corredor, com a cabeça no vão que a pessoa vê")
check(M.diag.espiou == 1 and ACHAR("som3d") ~= nil and ACHAR("som3d").som == "porta_devagar", "o contador registra: espiou; e a porta range")
ANDAR(2)
check(M.ia.estado == "ESPIAR", "de costas para a porta a pessoa não o espanta")
check(J.olhar(A, (M.espreita.lugar.fresta - olho).Unit), "a pessoa olha para o vão")
local t0 = ctx.agora()
check(ate(4, "RETURN") and ctx.agora() - t0 < C.ESPIAR.VISTO + 0.4, "encarado, encosta a porta e vai embora")
ANDAR(0.2)
check(folha("q103") == 0 and at("Espia") == "" and M.espreita.porta == nil, "a porta se fecha")
-- do outro lado: a pessoa no corredor, ele dentro do quarto
IR(A, Vector3.new(4, 17, -5))
J.olhar(A, Vector3.new(-1, 0, 0))
por(Vector3.new(75, 14, -50), Vector3.new(75, 14, -60))
M.pedirEspreita("espiar", 1, 20)
check(ate(5, "ESPIAR") and M.pos.Z < -10, "também espia de dentro de um quarto para o corredor (" .. tostring(at("Espia")) .. ")")
porta = M.espreita.porta
IR(A, Vector3.new(porta.centro.X, 17, -6.6))
check(ate(1, "CHASE") and porta.aberta, "quem chega perto demais: a porta se escancara e ele ataca")
check(M.espreita.porta == nil and at("Espia") == "", "e larga a porta")
-- ninguém repara
IR(A, Vector3.new(20, 17, -26))
J.olhar(A, Vector3.new(0, 0, -1))
por(Vector3.new(75, 14, -50), Vector3.new(75, 14, -60))
ctx.Portas.reiniciar()
for _, t in ipairs({ "chave", "energia", "fusiveis" }) do ctx.Portas.destrancar(t) end
M.pedirEspreita("espiar", 1, 20)
ate(5, "ESPIAR")
check(ate(C.ESPIAR.SEGUNDOS[2] + 1, "RETURN"), "ninguém olhou: encosta a porta sozinho")
-- sem porta que sirva, o pedido vence
IR(A, Vector3.new(80, 3, 40))
A.Character:PivotTo(CFrame.new(90, -11, 40))
por(Vector3.new(75, 14, -50), Vector3.new(75, 14, -60))
M.pedirEspreita("espiar", 1, 1)
ANDAR(2)
check(M.ia.estado ~= "ESPIAR" and M.espreita.pedido == nil, "sem porta por perto, nada acontece")

-- 5. passagem de manutenção: na ronda ele entra de quatro por uma boca e sai pela outra, em outro andar
IR(A, Vector3.new(-45, 3, 28))
por(Vector3.new(75, 14, -26), Vector3.new(75, 14, -60))
M.rondar("boca_manutencao")
check(ate(30, "RASTEJAR") and at("Acao") == "rastejar", "chega à porta de manutenção e se abaixa")
ANDAR(0.3)
check(folha("manutencao") == 1 and ctx.Portas.porId.manutencao.trancada and ctx.Portas.porId.manutencao.solida, "a porta trancada se abre só para ele")
check(ANDAR(8, function() return at("Dentro") == true end) and M.pos.Y < 0 and folha("manutencao") == 0, "some lá dentro e a porta se encosta")
IR(A, Vector3.new(65, -11, -22))
J.olhar(A, Vector3.new(0, 0, 1))
check(M.ia.estado == "RASTEJAR" and at("Silencio") == true, "calado no escuro")
check(ANDAR(C.RASTEJAR.DENTRO[2] + C.RASTEJAR.ESPERA + 1, function() return at("Dentro") == false end) and folha("manutencao_s") == 1, "a boca do subsolo se abre")
IR(A, Vector3.new(-45, 3, 28))
local alturas = true
check(ANDAR(8, function() if math.abs(M.pos.Y + 14) > 0.3 then alturas = false end return M.ia.estado ~= "RASTEJAR" end) and M.diag.rastejou == 1, "o contador registra: rastejou")
check(alturas and (M.pos - Vector3.new(65, -14, -40)).Magnitude < 3, "sai no corredor técnico")
ANDAR(2)
check(folha("manutencao_s") == 0, "a porta se encosta atrás dele")
check(#M.espreita.abertas(M.alcance(), ctx.agora()) == 0, "não volta logo em seguida")
-- o diretor pede: sai à vista de quem está no corredor do 1º andar, e ataca se vir
IR(A, Vector3.new(75, 17, -18))
J.olhar(A, Vector3.new(0, 0, -1))
por(Vector3.new(6, -14, -5), Vector3.new(60, -14, -5))
check(M.pedirEspreita("passagem", 1, 20) == true and ate(3, "RASTEJAR") and at("Dentro") == true and M.pos.Y > 13, "o diretor o põe atrás da parede, perto da pessoa")
check(ACHAR("ferido", A) == nil, "ninguém se machuca com isso")
check(ANDAR(C.RASTEJAR.PREPARO + 6, function() return M.ia.estado ~= "RASTEJAR" end) and (M.pos - Vector3.new(75, 14, -45)).Magnitude < 4 and M.diag.rastejou == 2, "sai de quatro da parede, à vista dela")
-- alguém encostado na saída: espera e, se não adianta, volta por onde veio
IR(A, Vector3.new(75, 17, -45))
por(Vector3.new(65, -14, -30), Vector3.new(65, -14, -60))
M.rondar("boca_manutencao_s")
check(ate(20, "RASTEJAR") and ANDAR(8, function() return at("Dentro") == true end), "entra pela boca do subsolo")
check(ANDAR(C.RASTEJAR.DENTRO[2] + C.RASTEJAR.ESPERA + 2, function() return at("Dentro") == false end) and M.pos.Y < 0, "saída ocupada: volta por onde entrou")
-- recomeçar no meio não deixa rastro
M.reiniciar()
check(folha("manutencao") == 0 and folha("manutencao_s") == 0 and at("Dentro") == false and M.espreita.passa == nil, "recomeçar no meio fecha tudo")
-- o diretor de tensão usa os dois
local alvo
IR(A, Vector3.new(75, 17, -18))
por(Vector3.new(6, -14, -5), Vector3.new(60, -14, -5))
for _, a in ipairs(P.alvos()) do if a.id == 1 then alvo = a end end
alvo.sala = require(SHARED.Planta).sala(alvo.pos.X, alvo.pos.Y, alvo.pos.Z)
ctx.assombro.inicio = -math.huge
check(ctx.assombro.POSSIVEL.passagem(alvo) == true and ctx.assombro.fazer("passagem", alvo) == true and ctx.assombro.diag.eventos.passagem == 1, "evento do diretor: passagem")
por(Vector3.new(6, -14, -5), Vector3.new(60, -14, -5))
check(ctx.assombro.POSSIVEL.espiar(alvo) == true and ctx.assombro.fazer("espiar", alvo) == true, "evento do diretor: espiar")
check(#H.diagnostico.erros == 0, "nenhum erro nos laços: " .. table.concat(H.diagnostico.erros, " | "))
FIM()
