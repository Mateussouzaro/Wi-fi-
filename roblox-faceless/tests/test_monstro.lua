-- FACELESS-SISTEMAS: o monstro de verdade no hotel (raios contra as paredes e portas da planta): ver, ouvir, perseguir, pegar, abrir porta,
-- revistar esconderijo, aparecer no fundo do corredor, sumir; e as travas contra trapaça do jogador.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 5 })
local Config = require(SHARED.Config)
local P, M, J, E = ctx.partida, ctx.monstro, ctx.Jogadores, ctx.Esconderijos
local A = JOGADOR(1)
local B = JOGADOR(2)
ANDAR(4 + Config.RODADA.INTRO)
check(P.r.fase == "JOGANDO", "partida em jogo")
local function solta()
	for _, j in pairs(P.r.jogadores) do j.protegidoAte, j.vida = 0, 100 end
end
--- monstro em pos olhando para alvo, acordado e calmo
local function por(pos, alvo)
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos = pos
	local d = alvo - pos
	M.yaw = math.atan2(-d.X, -d.Z)
	M.acordar()
	J.sons = {}
	solta()
end
local function longe(p) IR(p, Vector3.new(-45, 3, 25)) end
local function ate(s, estado) return ANDAR(s, function() return M.ia.estado == estado end) end
ctx.Portas.destrancar("chave")
ctx.Portas.destrancar("energia")

-- 1. visão: parede tapa, corredor livre não
longe(B)
IR(A, Vector3.new(0, 17, -20)) -- dentro de um quarto fechado
por(Vector3.new(40, 14, -5), Vector3.new(0, 14, -5))
check(ctx.linha(Vector3.new(40, 21, -5), Vector3.new(0, 17, -5)) and not ctx.linha(Vector3.new(40, 21, -5), Vector3.new(0, 17, -25)), "raio: corredor livre, quarto fechado tapado")
IR(A, Vector3.new(8, 17, -5))
check(ate(4, "CHASE"), "no corredor, à frente dele: perseguição")
check(M.modelo:GetAttribute("Estado") == "CHASE" and M.modelo:GetAttribute("Tensao") == 3 and ACHAR("grito") ~= nil, "clientes sabem: rosto aberto e grito")
local d0 = (M.pos - A.Character.PrimaryPart.Position).Magnitude
ANDAR(2)
check((M.pos - A.Character.PrimaryPart.Position).Magnitude < d0 - 8, "corre atrás")

-- 2. pega: fere, derruba, colega levanta
local pegou = ANDAR(12, function() return P.r.jogadores[1].vida < 100 end)
check(pegou and ACHAR("ferido", A) ~= nil, "alcança e fere")
P.r.jogadores[1].protegidoAte = 0
P.ferir(A, 100)
check(P.estado(A) == "caido" and A:GetAttribute("CaidoAte") ~= nil and ACHAR("caiu").id == 1, "sem vida: caído, com tempo para alguém levantar")
ANDAR(0.2)
check(A.Character.Humanoid.WalkSpeed == Config.JOGADOR.CAIDO, "caído só rasteja")
check(P.reviver(A, B) == false, "de longe não levanta")
M.ocultar()
IR(B, A.Character.PrimaryPart.Position + Vector3.new(3, 0, 0))
check(A.Character.PrimaryPart:FindFirstChild("Prompt") ~= nil, "colega vê o botão de levantar")
PROMPT(A.Character.PrimaryPart.Prompt, B)
check(P.estado(A) == "vivo" and P.r.jogadores[1].vida == Config.CAIDO.VIDA_VOLTA and A.Character.PrimaryPart:FindFirstChild("Prompt") == nil, "colega levanta")

-- 3. audição: correr chama, andar agachado não; ele investiga atravessando a porta
longe(B)
IR(A, Vector3.new(-14, 17, -26))
por(Vector3.new(-6, 14, -5), Vector3.new(60, 14, -5))
A.Character.PrimaryPart.AssemblyLinearVelocity = Vector3.new(0, 0, -Config.JOGADOR.AGACHADO)
P.acao(A, "agachar", true)
ANDAR(1)
check(M.ia.estado ~= "INVESTIGATE" and M.ia.estado ~= "CHASE", "agachado não faz barulho")
P.acao(A, "agachar", false)
P.acao(A, "correr", true)
A.Character.PrimaryPart.AssemblyLinearVelocity = Vector3.new(0, 0, -Config.JOGADOR.CORRER)
check(ate(3, "INVESTIGATE") , "correr no quarto ao lado: ele vem ver")
A.Character.PrimaryPart.AssemblyLinearVelocity = Vector3.new()
P.acao(A, "correr", false)
local porta101 = ctx.Portas.porId.q101
local abriu = ANDAR(8, function() return porta101.aberta end)
check(abriu and M.diag.portas > 0, "abre a porta do quarto sozinho")
check(ACHAR("porta") ~= nil and ACHAR("porta").quem == "monstro", "a porta aberta por ele soa diferente")

-- 4. esconderijo: não vê quem está dentro; revista; prender a respiração salva, soltar entrega
local arm
for _, e in ipairs(E.lista) do if e.tipo == "armario" and e.entrada.Y > 13 then arm = arm or e end end
ctx.Portas.reiniciar()
ctx.Portas.destrancar("chave")
ctx.Portas.destrancar("energia")
local function esconder()
	IR(A, arm.entrada + Vector3.new(0, 3, 0))
	return P.esconder(A, arm.id)
end
por(Vector3.new(75, 14, -50), Vector3.new(75, 14, -60))
check(esconder() == true and P.estado(A) == "escondido" and A.Character.PrimaryPart.Anchored, "entra no armário")
check(P.esconder(B, arm.id) == false, "armário ocupado ou longe não aceita outro")
check(#P.alvos() > 0 and P.alvos()[1].escondido ~= nil, "a percepção sabe que está escondido")
local r
P.checar(arm.id, false, function(x) r = x end)
P.acao(A, "ar", true)
ANDAR(7, function() return r ~= nil end)
check(r == "escapou" and P.estado(A) == "escondido", "respiração presa: ele vai embora")
P.acao(A, "ar", false)
ANDAR(9)
r = nil
P.checar(arm.id, false, function(x) r = x end)
ANDAR(5, function() return r ~= nil end)
check(r == "pegou" and P.estado(A) == "vivo" and P.r.jogadores[1].vida < 100 and not A.Character.PrimaryPart.Anchored, "respirando: ele acha, fere e a pessoa sai do armário")
r = nil
P.checar(arm.id, false, function(x) r = x end)
ANDAR(3, function() return r ~= nil end)
check(r == "vazio", "armário vazio")
-- viu entrar: abre na hora, mesmo com a respiração presa
solta()
esconder()
r = nil
P.acao(A, "ar", true)
P.checar(arm.id, true, function(x) r = x end)
ANDAR(2, function() return r ~= nil end)
check(r == "pegou", "se viu entrar, prender a respiração não adianta")
P.acao(A, "ar", false)

-- 5. perseguição que termina em esconderijo: procura, revista por perto, lembra do lugar
solta()
IR(A, arm.entrada + Vector3.new(0, 3, 0))
local usos = M.ia.usos[arm.id] or 0
P.esconder(A, arm.id)
check((M.ia.usos[arm.id] or 0) > usos, "ele lembra que este esconderijo já foi usado")
por(arm.entrada + Vector3.new(0, 0, 0) - arm.frente * -9, arm.entrada)
M.ia.usos[arm.id] = 3
local IA = require(SHARED.MonstroIA)
IA.perseguir(M.ia, 1, arm.entrada, ctx.agora(), M.cfg, "teste")
M.ia.ultimaVez = ctx.agora() - 2 -- perdeu de vista antes de a pessoa entrar no armário
check(ate(14, "SEARCH"), "perdeu de vista: procura")
local prendendo = false
local function comoJogador() -- prende a respiração só quando ele para na frente, como o HUD manda
	local quer = P.respirando[A] ~= nil
	if quer ~= prendendo then prendendo = quer P.acao(A, "ar", quer) end
end
local checou0 = M.diag.checou
check(ANDAR(16, function() comoJogador() return M.diag.checou > checou0 end), "revista o armário mais suspeito")
ANDAR(9, comoJogador)
check(P.estado(A) == "escondido", "quem prende a respiração na hora certa escapa da revista")
P.sairEsconderijo(A)

-- 6. aparece no fundo do corredor e some quando encarado; as luzes apagam junto
IR(A, Vector3.new(12, 17, -5))
J.olhar(A, Vector3.new(0, 0, -1))
longe(B)
for _, c in ipairs({ "andar", "terreo" }) do ctx.Luzes.ligar(c, true) end
por(Vector3.new(20, 14, -28), Vector3.new(20, 14, -30))
local antes = M.pos
check(M.pedirFundo(1, 20), "o diretor pede a aparição")
check(ate(6, "FUNDO") and (M.pos - antes).Magnitude > 5, "surge no fundo sem ninguém ver")
check(ctx.linha(Vector3.new(12, 19, -5), M.pos + Vector3.new(0, 7, 0)) and (M.pos - A.Character.PrimaryPart.Position).Magnitude > Config.MONSTRO.FUNDO.MIN, "à vista e longe (" .. string.format("%.0f", (M.pos - A.Character.PrimaryPart.Position).Magnitude) .. " studs)")
check(J.olhar(A, (M.pos + Vector3.new(0, 7, 0) - Vector3.new(12, 19, -5)).Unit), "a pessoa olha para ele")
local onde = M.pos
ANDAR(Config.MONSTRO.FUNDO.VISTO + 0.5, function() return ACHAR("sumiu") ~= nil end)
check(ACHAR("sumiu") ~= nil and (M.pos - onde).Magnitude > 10, "encarado, some")

-- 7. trapaça: teleporte do cliente volta; pedidos demais são recusados
M.ocultar()
IR(A, Vector3.new(0, 3, 30))
ANDAR(1)
A.Character:PivotTo(CFrame.new(Vector3.new(0, 3, 5)))
ANDAR(0.1)
A.Character:PivotTo(CFrame.new(Vector3.new(0, 3, 45)))
ANDAR(0.1)
A.Character:PivotTo(CFrame.new(Vector3.new(0, 3, 5)))
ANDAR(0.2)
A.Character:PivotTo(CFrame.new(Vector3.new(0, 3, 45)))
ANDAR(0.2)
check(J.bloqueados >= 1, "teleporte repetido: o servidor devolve")
local aceitos = 0
for _ = 1, 60 do if P.acao(A, "lanterna") then aceitos = aceitos + 1 end end
check(aceitos <= Config.INTERAGIR.LIMITE, "no máximo " .. Config.INTERAGIR.LIMITE .. " pedidos por segundo (" .. aceitos .. ")")
ANDAR(1.2)
check(P.acao(A, "nada") == false and P.acao(A, 5) == false and P.acao(A, "voz", 9) == false and P.acao(A, "voz", 2) == true, "pedido desconhecido ou fora da faixa é recusado")
check(J.olhar(A, Vector3.new(0 / 0, 0, 0)) == false and J.olhar(A, "x") == false, "direção inválida é recusada")

-- 8. sozinho: levanta uma vez por conta própria; na segunda acaba
SAIR(B)
P.r.n = 1
solta()
P.ferir(A, 100)
check(P.estado(A) == "caido", "caído, só")
ANDAR(Config.CAIDO.SEGUNDO_S + 0.5)
check(P.estado(A) == "vivo" and ACHAR("levantou", A).sozinho == true, "segundo fôlego")
solta()
P.ferir(A, 100)
ANDAR(1)
check(P.r.fase == "FIM" and P.r.resultado == "derrota" and ACHAR("fim", A).fugiu == false, "na segunda queda a partida acaba")
-- 9. no modo DEV a partida recomeça sozinha; marcha (cenas e smoke) anda até o ponto abrindo portas
rawset(A, "LoadCharacter", function() end)
check(ANDAR(Config.RODADA.VOLTA_AUTO + 1, function() return P.r.fase == "ESPERA" end), "modo DEV: partida nova depois do resultado")
ANDAR(4 + Config.RODADA.INTRO)
check(P.r.fase == "JOGANDO" and P.estado(A) == "vivo" and ctx.roteiro.cap.etapa == "chave", "tudo de volta ao começo")
P.r.jogadores[1].protegidoAte = math.huge
M.reiniciar()
M.pos = Vector3.new(30, 14, -5)
M.acordar()
local dentro = Vector3.new(-20, 14, -30)
M.marchar(dentro, 14, 20)
check(ANDAR(14, function() return (M.pos - dentro).Magnitude < 4 end), "marcha até dentro do quarto fechado")
check(#H.diagnostico.erros == 0, "nenhum erro nos laços: " .. table.concat(H.diagnostico.erros, " | "))
FIM()
