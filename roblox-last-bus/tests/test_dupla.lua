-- LASTBUS-PARTIDA: duas pessoas pelo mercado: busca, câmara fria, oficina, galão passado de mão em mão, Última chamada com o poste caindo,
-- embarque com o ônibus andando, contagem 1/2 -> 2/2, buzina dupla e galão guardado no bagageiro.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 5, semPerigos = true })
local A, B = JOGADOR(1, "Ana"), JOGADOR(2, "Beto")
ANDAR(0.5)
check(EST("Solo") == false and EST("Total") == 2, "dois jogadores")
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
PEDE(A, "porta", "F")
check(EMBARCAR(A, "F") and USAR(A, "DIRIGIR"), "Ana dirige")
PEDE(A, "motor", true)
ANDAR(0.4)
check(EST("Objetivo") == "FALTA GENTE: 1 DE 2" and EST("Faltam") == "2", "avisa quem falta: " .. EST("Objetivo"))
PEDE(A, "buzina") ANDAR(0.4) PEDE(A, "buzina")
check(ACHA("buzina").dupla == true, "duas buzinadas = chamada")
ANDAR(2) PEDE(A, "buzina")
check(ACHA("buzina").dupla == false, "uma só não chama")
check(EMBARCAR(B, "F"), "Beto entra")
check(USAR(B, "SENTAR NO MAPA"), "Beto senta no lugar do navegador")
PEDE(B, "prof", "navegador")
PEDE(B, "vota", "B")
check(EST("VotoB") == 2 and ACHA("sugere").lado == "B", "voto do navegador vale dois")
FECHA_PORTAS(A)
PARTE(A)
for n = -4, 24 do Mapa.monta(n) end
local _, sp, alvo = DESVIO_PARADA("B")
local caminho = PLANEJA(SOLIDOS(false), "B", -19, 53.6, 2400, { { sp, alvo } })
check(DIRIGE(A, sp, { lado = "B", v = 50, para = true, desvio = caminho }), "chega ao mercado")
ESTACIONA(A)
ANDAR(0.5)
check(EST("Objetivo") == "ACHEM DIESEL: FALTAM 20 L" and Onibus.e.lado == "B", "parada B")
PEDE(B, "levanta")
check(DESCER(B, "F"), "Beto desce")

-- mercado: busca e câmara fria
check(USAR(B, "ABRIR A CÂMARA FRIA"), "abre a câmara")
check(USAR(B, "PROCURAR") or USAR(B, "REVIRAR"), "procura nos móveis")
check(USAR(B, "LEVANTAR A PORTA DA DOCA"), "abre a doca")
local doca
for _, d in ipairs(workspace.Mapa:GetDescendants()) do if d.Name == "mercado_porta_doca" then doca = d end end
check(doca and doca:GetAttribute("Aberta") == true, "porta marcada como aberta")
local solida = false
for _, d in ipairs(doca:GetChildren()) do if d:IsA("BasePart") and d.CanCollide then solida = true end end
check(not solida, "porta aberta não barra ninguém")

-- oficina: galão nas mãos
check(USAR(B, "PEGAR DIESEL") and DE(B).mao == "galao", "pega o galão")
check(B.Character:FindFirstChild("NaMao") ~= nil and B.Character.Humanoid.WalkSpeed < 13, "carrega com as duas mãos, mais devagar")
check(not (USAR(B, "PEGAR DIESEL") and DE(B).mao ~= "galao"), "não pega dois")
check(ACHA("achou") and ACHA("achou").quem == "Beto", "avisa que achou diesel")
check(EST("Objetivo") == "LEVE O GALÃO AO BOCAL" or ATE(1, function() return EST("Objetivo") == "LEVE O GALÃO AO BOCAL" end), "obj bocal")

-- Ana desce e recebe o galão
PEDE(A, "levanta")
check(DESCER(A, "F"), "Ana desce")
IR(B, PE(A) + Vector3.new(30, 0, 0))
ANDAR(0.2)
PEDE(B, "passa", 1)
check(DE(B).mao == "galao" and DE(A).mao == nil, "de longe não passa")
IR(B, PE(A) + Vector3.new(4, 0, 0))
ANDAR(0.2)
PEDE(B, "passa", 1)
check(DE(A).mao == "galao" and DE(B).mao == nil and ACHA("recebeu", A).quem == "Beto", "galão passou de mão em mão")
PEDE(B, "passa", 1, "galao")
check(DE(A).mao == "galao" and DE(B).mao == nil, "não passa o que não tem")
local antes = Onibus.e.diesel
check(USAR(A, "DESPEJAR O GALÃO") and DE(A).mao == nil, "despeja no bocal")
ANDAR(0.3)
check(near(Onibus.e.diesel - antes, 20, 0.2) and EST("Litros") == 20 and ACHA("abastecido"), "+20 L")
local g = Onibus.autonomia()
check(g > 5, "autonomia subiu para " .. g)

-- largar da mochila: a pé cai no chão para o amigo pegar; a bordo vai para o estoque; o que não se tem, não se larga
J.da(DE(A), "atadura") J.da(DE(A), "agua")
PEDE(A, "larga", "atadura")
ANDAR(0.2)
check(A:GetAttribute("Moch") == "agua", "larga só o item escolhido da mochila: " .. tostring(A:GetAttribute("Moch")))
IR(B, PE(A) + Vector3.new(2, 0, 0))
check(USAR(B, "PEGAR ATADURA") and J.tem(DE(B), "atadura"), "o amigo pega a atadura do chão")
PEDE(A, "larga", "remedio") PEDE(A, "larga", { "agua" }) PEDE(A, "larga", 3)
check(A:GetAttribute("Moch") == "agua", "não larga o que não tem")
J.gasta(DE(A), "agua") J.gasta(DE(B), "atadura")

-- segundo galão vai para o bagageiro (estoque comum), depois a Última chamada
USAR(B, "PEGAR DIESEL")
if DE(B).mao == "galao" then
	IR(B, Onibus.paraMundo(9, 0, -4.2))
	ANDAR(0.2)
	check(USAR(B, "BAGAGEIRO") and DE(B).mao == nil and Onibus.tem("galao") and BUS("Cargas") == "galao", "galão guardado no bagageiro")
end
check(EMBARCAR(A, "F") and USAR(A, "DIRIGIR"), "Ana volta ao volante")
local e = Rota.pontos("mercado.Entrada1")[1]
IR(B, Vector3.new(e[1], 0, e[3] + 30))
check(ATE(260, function() return EST("Chamada") == true end), "a Última chamada começa sozinha")
check(ACHA("chamada") and EST("ChamadaAte") > workspace:GetServerTimeNow() + 40, "com relógio até ele chegar")
check(EST("ABordo") == 1 and EST("Total") == 2 and EST("Faltam") == "2", "1/2 a bordo")
check(ATE(60, function() return EST("EntradaBloqueada") == true end) and ACHA("poste"), "o poste cai e bloqueia a entrada")
local bloqueio
for _, d in ipairs(workspace.Mapa:GetDescendants()) do if d.Name == "Bloqueio" then bloqueio = d end end
check(bloqueio and bloqueio.CanCollide, "a entrada fica fechada de verdade")
check(USAR(B, "ABRIR A SAÍDA LATERAL"), "sai pela lateral")
-- embarca com o ônibus já andando devagar
PARTE(A)
PILOTO = function() return { acel = Onibus.velocidade() < 8 and 1 or 0, freio = 0, volante = 0 } end
ANDAR(2.5)
check(Onibus.velocidade() > 5 and Onibus.velocidade() < 10, "porta aberta: só rasteja (" .. Onibus.velocidade() .. ")")
check(EMBARCAR(B, "F"), "pula para dentro andando")
ANDAR(0.4)
check(EST("ABordo") == 2 and EST("Faltam") == "" and ACHA("todos").quem == "Beto" and DE(B).stats.ultimo >= 1, "2/2 a bordo: PODE IR")
check(EST("Chamada") == false, "chamada encerrada")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
