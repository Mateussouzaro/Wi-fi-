-- FACELESS-SISTEMAS: o que o hotel esconde, no servidor inteiro: a parede do mural entre o 106 e o 107, o fundo falso do guarda-roupa do porão, o
-- laboratório (prêmio, trinco, o tanque que estoura uma vez só e nunca à vista) e as regras de quem se arrasta na ventilação.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 9 })
local Config, D, Planta, Dutos = require(SHARED.Config), require(SHARED.HotelDados), require(SHARED.Planta), require(SHARED.Dutos)
local Progresso = require(SHARED.Progresso)
local P, M, S, R, Po, J, E = ctx.partida, ctx.monstro, ctx.assombro, ctx.roteiro, ctx.Portas, ctx.Jogadores, ctx.Esconderijos
local HP, C, AU = H.hotel.planta, Config.SEGREDO, Config.MONSTRO.AUDICAO
local V3 = Vector3.new
check(#H.diagnostico.erros == 0, "servidor sobe sem erro: " .. table.concat(H.diagnostico.erros, " | "))
local A, B = JOGADOR(1), JOGADOR(2)
ANDAR(4 + Config.RODADA.INTRO)
M.ocultar()
M.acordar = function() end
S.passo = function() end -- o diretor fica quieto
local FORA = V3(-45, 3, 28) -- escritório
local function limpar() EVENTOS = {} J.sons = {} end
local function conta(tipo, som)
	local n = 0
	for _, e in ipairs(EVENTOS) do if e[2].tipo == tipo and (not som or e[2].som == som) then n = n + 1 end end
	return n
end
local function pos(plr) return plr.Character.HumanoidRootPart.Position end
local function sala(plr) local p = pos(plr) local s = Planta.sala(p.X, p.Y, p.Z) return s and s.id end
local function ouviu(tipo) for _, s in ipairs(J.sons) do if s.tipo == tipo then return s.raio end end end
local function olhar(plr, alvo) J.olhar(plr, (alvo - pos(plr) - V3(0, 1.6, 0)).Unit) end
local function aviso(plr) local a = ACHAR("aviso", plr) return a and a.chave end
--- o corpo dele iria de a até b agora? (rede de salas, só pelo que está aberto)
local function passa(a, b) return ctx.caminho(a, b) ~= nil end
IR(B, FORA)

-- 1. a parede do mural ------------------------------------------------------------------------------------------------------------
local parede = Po.porId.q106_107
local botoes = H.hotel.pasta:FindFirstChild("Segredos")
local b6, b7 = botoes:FindFirstChild("Painel_q106"):FindFirstChild("Prompt"), botoes:FindFirstChild("Painel_q107"):FindFirstChild("Prompt")
local Q6, Q7 = V3(47, 17, 15), V3(62, 17, 15)
local function mural(rodada)
	check(not parede.aberta and parede.solida and b6.Enabled and b7.Enabled, rodada .. ": a parede começa fechada, com um botão de cada lado")
	check(b6:GetAttribute("Acao") == "examinar" and b6:GetAttribute("Objeto") == "mural" and b7:GetAttribute("Acao") == "empurrar", rodada .. ": no 106 é só um mural; do lado rasgado já se vê que a parede é solta")
	local a, b = botoes:FindFirstChild("Painel_q106").Position, botoes:FindFirstChild("Painel_q107").Position
	check(Planta.sala(a.X, a.Y, a.Z).id == "q106" and Planta.sala(b.X, b.Y, b.Z).id == "q107", rodada .. ": cada botão do seu lado")
	check(not passa(Q6, Q7) or #ctx.caminho(Q6, Q7) > 6, rodada .. ": fechada, de um quarto ao outro só pelo corredor")
end
mural("partida 1")
IR(A, V3(40, 17, 5))
check(R.usar(A, "mural", "q106") == false and not parede.aberta, "de longe o mural não responde")
IR(A, V3(52, 17, 15))
ANDAR(0.1)
limpar()
check(R.usar(A, "mural", "q106") == true and not parede.aberta and ACHAR("fala", A).chave == "mural", "examinar mostra o jeito de abrir, sem abrir")
check(b6:GetAttribute("Acao") == "empurrar" and b6.HoldDuration == C.PAINEL_SEGURAR, "daí em diante o botão é de empurrar, segurando")
check(R.usar(A, "mural", "q106") == true and parede.aberta and parede.solida, "empurrou: começa a correr, ainda sem dar passagem")
check(parede.modelo:GetAttribute("Painel") == 1 and parede.modelo:GetAttribute("Folha") == 1 and conta("som3d", "painel_corre") == 1 and ouviu("painel") == AU.PAINEL, "o painel anda, com som de pedra, e ele pode ouvir")
check(not b6.Enabled and not b7.Enabled and aviso(A) == "passagem" and conta("porta") == 0, "os dois botões somem e a pessoa sabe aonde dá")
ANDAR(C.PAINEL_S)
check(not parede.solida and passa(Q6, Q7) and #ctx.caminho(Q6, Q7) <= 3, "aberta, é rota para todos, inclusive para ele")
check(R.usar(A, "mural", "q106") == false and R.usar(A, "mural", "q107") == false, "não fecha mais nesta partida")
check(ctx.linha(V3(52, 18, 15), V3(58, 18, 15)), "e vê-se de um quarto ao outro")

-- 2. o fundo falso ---------------------------------------------------------------------------------------------------------------
local fundo, arm = Po.porId.lab_secreta, E.porId["porao/guarda_roupa_porao"]
local PORAO, LAB = V3(35, -11, -30), V3(42, -11, -50)
local outroArm
for _, e in ipairs(E.lista) do if e.tipo == "armario" and not e.fundo and not outroArm then outroArm = e end end
local function esconder(plr, e)
	IR(plr, e.entrada + V3(0, 3, 0))
	ANDAR(0.1)
	return P.esconder(plr, e.id)
end
check(arm ~= nil and arm.fundo == "lab_secreta" and not fundo.aberta and #fundo.prompts == 0, "o guarda-roupa do porão tapa a passagem, e nada na parede a denuncia")
check(not passa(PORAO, LAB), "fechado, ninguém chega ao laboratório")
IR(A, arm.entrada + V3(0, 3, 0))
ANDAR(0.1)
check(P.acao(A, "fundo") == false and not fundo.aberta, "de fora não se empurra o fundo")
check(esconder(B, outroArm) == true and P.acao(B, "fundo") == false and P.estado(B) == "escondido", "num guarda-roupa comum não há o que empurrar")
P.acao(B, "sair")
IR(B, FORA)
check(esconder(A, arm) == true and P.estado(A) == "escondido", "é um esconderijo como os outros")
ANDAR(1)
arm.revistando = true
check(P.acao(A, "fundo") == false and P.estado(A) == "escondido", "com ele na porta, não")
arm.revistando = false
limpar()
check(P.acao(A, "fundo") == true and P.estado(A) == "vivo" and sala(A) == "laboratorio", "empurrou o fundo: a pessoa sai dentro do laboratório (" .. tostring(sala(A)) .. ")")
check(Planta.livre(pos(A).X, HP.porId.laboratorio.y, pos(A).Z, 1, 5), "e em pé num lugar livre")
check(fundo.aberta and arm.desligado and not arm.prompt.Enabled and arm.ocupante == nil and aviso(A) == "fundo" and conta("som3d", "porta_devagar") == 1, "o móvel vira passagem e deixa de ser esconderijo")
check(esconder(B, arm) == false and P.estado(B) == "vivo", "ninguém mais se esconde ali")
IR(B, FORA)
ANDAR(2)
check(passa(PORAO, LAB) and arm.modelo:GetAttribute("PortaE") == 1 and arm.modelo:GetAttribute("Fundo") == 1, "aberto de fora a fora, passagem para todos")
for _, c in ipairs(H.hotel.abrem.lab_secreta) do check(not c.CanCollide and not c.CanQuery, "a frente e o fundo do móvel não seguram mais ninguém") end
for _, e in ipairs(E.perto(arm.entrada, 12)) do check(e.id ~= arm.id, "ele não perde tempo revistando a passagem") end
do -- revista que já estava a caminho quando o fundo abriu
	local r
	P.checar(arm.id, false, function(x) r = x end)
	ANDAR(4)
	check(r == "vazio" and arm.modelo:GetAttribute("PortaE") == 1 and arm.modelo:GetAttribute("PortaD") == 1, "revistar a passagem não fecha as portas dela")
end

-- 3. laboratório: o trinco, a gaveta, as baterias e o caderno ---------------------------------------------------------------------
local tranca = Po.porId.laboratorio
IR(A, tranca.centro + V3(3, 3, 0))
ANDAR(0.1)
check(tranca.trancada and ctx.usarPorta(A, tranca) == false and aviso(A) == "tranca_dentro", "pelo corredor de serviço a porta está trancada por dentro")
IR(A, tranca.centro + V3(-3, 3, 0))
ANDAR(0.1)
check(ctx.usarPorta(A, tranca) == true and tranca.aberta and not tranca.trancada and aviso(A) == "destrancou", "por dentro o trinco cede e vira atalho")
ctx.usarPorta(A, tranca)
local n = 0
for id in pairs(R.itens.soltos) do if id:match("^Bateria") then n = n + 1 end end
local previstas = Config.DIFICULDADES[P.dif].baterias
check(n >= 1 and n <= previstas + 1, "baterias à vista: " .. n .. " de " .. previstas + 2)
local gaveta = "Bateria" .. previstas + 1
check(R.itens.soltos[gaveta] == nil and R.itens.soltos["Bateria" .. previstas + 2] ~= nil, "das duas do laboratório, uma está na gaveta")
local function chegar(id) CHEGAR(A, R.itens.fixos[id].prompt) ANDAR(0.1) end
chegar("bancada_lab")
check(R.usar(A, "movel", "bancada_lab") == true and R.itens.soltos[gaveta] == nil, "a gaveta corre primeiro")
ANDAR(0.8)
check(R.itens.soltos[gaveta] ~= nil and R.itens.fixos.bancada_lab.modelo:GetAttribute("Gaveta") == 1, "e a bateria aparece dentro dela")
check(R.usar(A, "bateria", previstas + 1) == true, "dá para pegar")

-- 4. o tanque --------------------------------------------------------------------------------------------------------------------
local item = H.hotel.itens.tanque_lab
local T = item.modelo:GetPivot().Position
local LONGE = V3(52, -11, -58)
local function quebrado() return H.hotel.salas.laboratorio:FindFirstChild("tanque_quebrado") end
local function inteiro() return item.modelo.Parent ~= nil end
local seg = R.segredos
check(inteiro() and not quebrado(), "o tanque começa inteiro")
IR(A, LONGE)
J.olhar(A, V3(1, 0, 0))
ANDAR(C.TANQUE.ESPERA + 3)
check(inteiro(), "sem ler o caderno, nada acontece")
chegar("doc_lab")
check(R.usar(A, "documento", "doc_lab") == true and P.docs[1].doc_lab, "o caderno do retratista é um papel do arquivo")
IR(A, LONGE)
J.olhar(A, V3(1, 0, 0))
ANDAR(C.TANQUE.ESPERA - 1)
check(inteiro(), "dá tempo de ler")
olhar(A, T + V3(0, 6, 0))
ANDAR(6)
check(inteiro(), "olhando para ele, nada")
IR(A, T + V3(5, 3, 3))
J.olhar(A, V3(1, 0, 0))
ANDAR(3)
check(inteiro(), "encostado nele, de costas, também não")
IR(A, LONGE)
J.olhar(A, V3(1, 0, 0))
IR(B, V3(44, -11, -66)) -- um colega na mesma sala, de frente para o tanque
olhar(B, T + V3(0, 6, 0))
ANDAR(3)
check(inteiro(), "basta um colega olhando para segurar o susto")
IR(B, FORA)
IR(A, FORA)
ANDAR(3)
check(inteiro(), "sem ninguém no laboratório também não: seria desperdício")
IR(A, LONGE)
J.olhar(A, V3(1, 0, 0))
limpar()
ANDAR(1)
check(not inteiro() and quebrado() ~= nil and conta("som3d", "vidro_estoura") == 1 and ouviu("vidro") == AU.VIDRO and seg.diag.tanque == 1, "ninguém olhando: o tanque estoura às costas de quem leu")
check(R.quieto(), "e o diretor de sustos espera a vez dele")
local pegadas = H.hotel.pasta:FindFirstChild("Pegadas", true)
check(pegadas ~= nil and #pegadas:GetChildren() >= 4, "pegadas molhadas no chão (" .. (pegadas and #pegadas:GetChildren() or 0) .. ")")
do
	local perto, ultimo = 1e9, nil
	for _, m in ipairs(pegadas:GetChildren()) do
		local p = m.Position
		check(Planta.sala(p.X, p.Y + 1, p.Z).id == "laboratorio" and Planta.livre(p.X, HP.porId.laboratorio.y, p.Z, 0.8, 5), "pegada em chão livre: " .. tostring(p))
		local d = (p - tranca.centro).Magnitude
		if d < perto then perto, ultimo = d, m end
	end
	check(perto < 7, "a última chega perto da porta (" .. string.format("%.1f", perto) .. ")")
	local topo = ultimo.CFrame.UpVector -- o alto da imagem é a ponta do pé
	check(topo:Dot((tranca.centro - ultimo.Position).Unit) > 0.5, "e anda para fora do laboratório")
end
if tranca.aberta then ctx.usarPorta(A, tranca) end
ANDAR(C.TANQUE.SILENCIO + 0.5)
local e = ACHAR("som3d")
check(conta("som3d", "passos_molhados") == 1 and e.som == "passos_molhados" and e.ate ~= nil and (e.ate - tranca.centro).Magnitude < 5, "depois do silêncio, passos molhados do tanque até a porta")
ANDAR(C.TANQUE.PASSOS_S + 0.5)
check(tranca.aberta, "e a porta se abre sozinha")
limpar()
ANDAR(20)
check(conta("som3d", "vidro_estoura") == 0 and seg.diag.tanque == 1 and not R.quieto(), "uma vez só")
do
	local l = select(2, Progresso.recompensa({ fugiu = true, docs = 1, lab = true, tempo = 9e9, quedas = 1 }, Config.RECOMPENSA))
	local achou = false
	for _, x in ipairs(l) do achou = achou or (x.chave == "premio_lab" and x.valor == Config.RECOMPENSA.LAB) end
	check(achou, "quem leu o caderno ganha fichas a mais no fim")
end

-- 5. ventilação: de rastro, sem jeito de levantar ----------------------------------------------------------------------------------
local V, Tu = ctx.dutos, HP.dutos
local coz, meio = Po.porId.duto_cozinha, Po.porId.duto_no
local function noRamo(id, s)
	local x, y, z = Dutos.ponto(Tu.porId[id], s)
	return V3(x, y + 3, z)
end
local function grupo(plr)
	local r
	for _, p in ipairs(plr.Character:GetChildren()) do if p:IsA("BasePart") then
		if r and r ~= p.CollisionGroup then return "misturado" end
		r = p.CollisionGroup
	end end
	return r
end
local function fora(id, d) -- em pé diante da boca, do lado da sala
	local x, y, z, dx, dz = Dutos.ponto(Tu.porId[id], 0)
	return V3(x - dx * d, y + 3 - Tu.dados.PISO, z - dz * d)
end
IR(A, fora("duto_cozinha", 2.2))
limpar()
ANDAR(0.2)
check(coz.trancada and ctx.usarPorta(A, coz) == false and aviso(A) == "tranca_energia_duto", "sem energia a grade não solta, e o aviso fala da ventilação")
check(conta("aviso") == 1, "com a grade fechada ninguém manda agachar")
Po.destrancar("energia")
Po.destrancar("fusiveis")
limpar()
check(ctx.usarPorta(A, coz) == true and coz.aberta and ouviu("porta") == AU.GRADE and ACHAR("porta").grade == true, "com energia sai, e faz barulho")
check(#coz.prompts == 2 and not coz.prompts[1].Enabled and not coz.prompts[2].Enabled and Po.fechar(coz, A) == false, "tirada, não volta para o lugar")
ANDAR(1)
check(aviso(A) == "duto_agache" and grupo(A) == "Default" and not J.dados[A].agachado, "de pé diante da boca aberta: 'agache-se'")
limpar()
ANDAR(Config.DUTO.AVISO - 1.5)
check(conta("aviso") == 0, "sem repetir a toda hora")
P.acao(A, "agachar", true)
ANDAR(0.2)
check(grupo(A) == "Agachado" and V.dentro(pos(A)) == nil, "agachado, o corpo passa pela boca")
IR(A, noRamo("duto_cozinha", 12))
ANDAR(0.2)
check(sala(A) == "duto_cozinha" and J.dados[A].duto ~= nil and A:GetAttribute("Duto") == true, "dentro do duto o servidor sabe em que ramo")
limpar()
P.acao(A, "agachar", false)
ANDAR(0.2)
check(J.dados[A].agachado and aviso(A) == "duto_baixo" and A.Character.Humanoid.JumpHeight == 0, "não dá para levantar nem pular")
P.acao(A, "correr", true)
A.Character.HumanoidRootPart.AssemblyLinearVelocity = V3(5, 0, 0)
ANDAR(0.3)
check(J.dados[A].agachado and not J.dados[A].correndo and A.Character.Humanoid.WalkSpeed == Config.JOGADOR.AGACHADO, "nem correr")
check(ouviu("duto") == AU.DUTO, "rastejar na chapa faz barulho que ele ouve")
A.Character.HumanoidRootPart.AssemblyLinearVelocity = V3()
P.acao(A, "correr", false)
IR(A, fora("duto_cozinha", 1.2))
ANDAR(0.2)
check(J.dados[A].agachado and grupo(A) == "Agachado", "na soleira ainda não levanta: ficaria com a cabeça na chapa")
IR(A, fora("duto_cozinha", 4))
ANDAR(0.2)
check(not J.dados[A].agachado and grupo(A) == "Default" and A:GetAttribute("Duto") == nil, "saiu: levanta sozinho, porque pediu lá dentro")
P.acao(A, "agachar", true)
IR(A, noRamo("duto_seguranca", 30))
ANDAR(0.2)
IR(A, fora("duto_seguranca", 5))
ANDAR(0.2)
check(J.dados[A].agachado, "quem entrou agachado porque quis continua agachado ao sair")
P.acao(A, "agachar", false)
IR(A, noRamo("duto_lavanderia", 20))
P.ferir(A, 999)
ANDAR(0.2)
check(P.estado(A) == "caido" and grupo(A) == "Agachado", "caído dentro do duto também cabe")
check(meio.tipo == "duto" and meio.tranca == "fusiveis", "a grade do meio do caminho é do capítulo")

-- 6. partida nova: tudo escondido outra vez -----------------------------------------------------------------------------------------
for _, p in ipairs({ A, B }) do rawset(p, "LoadCharacter", function() end) end
P.recomecar()
ANDAR(4 + Config.RODADA.INTRO)
M.ocultar()
mural("partida 2")
check(inteiro() and not quebrado() and H.hotel.pasta:FindFirstChild("Pegadas", true) == nil and not R.quieto(), "o tanque inteiro, o chão seco")
check(not fundo.aberta and fundo.solida and arm.desligado == nil and arm.prompt.Enabled and arm.modelo:GetAttribute("PortaE") == 0 and arm.modelo:GetAttribute("Fundo") == 0, "o guarda-roupa é só um guarda-roupa")
check(tranca.trancada and not tranca.aberta and coz.trancada and not coz.aberta and coz.solida, "trinco e grades de volta")
IR(B, V3(58, 17, 15))
ANDAR(0.1)
check(R.usar(B, "mural", "q107") == true and parede.aberta, "do 107 a parede se empurra sem precisar do mural")
IR(B, LONGE)
J.olhar(B, V3(1, 0, 0))
ANDAR(8)
check(inteiro(), "na partida nova o susto espera o caderno ser lido de novo")
check(#H.diagnostico.erros == 0, "servidor sem erro: " .. table.concat(H.diagnostico.erros, " | "):sub(1, 600))
FIM()
