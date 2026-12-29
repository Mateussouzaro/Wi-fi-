-- LASTBUS-ROCA: a viagem longa pela FAZENDA no servidor, sem atalho nas tarefas: túnel do km 10 de passagem, mangueira do radiador que solta,
-- boiada que ouve a buzina, poço e balde, tanque de diesel, motor que ferve para quem vai embora sem água, refúgio do km 25.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 12, destino = "longa", semPerigos = true })
local Viagem, Regioes = require(SHARED.Viagem), require(SHARED.Regioes)
local C = Config.RADIADOR
local A, B = JOGADOR(1, "Ana"), JOGADOR(2, "Bia")
ANDAR(1)
check(EST("Destino") == "longa" and Viagem.km() == 25, "a viagem longa vai até o km " .. Viagem.km())
check(#Rota.paradas == 2 and Viagem.parada(5000) == Rota.paradas[2] and Viagem.parada(9000) == nil, "duas paradas de serviço, e nenhuma depois da segunda")
check(EST("Tarefa") == "" and BUS("Radiador") == 100 and BUS("Ferve") == 0, "radiador cheio na saída")

-- dois a bordo, motor ligado
Tempestade.passo = function() end -- o Devorador fica no lugar: aqui só as tarefas contam o tempo
PEDE(A, "porta", "F") -- quem está a pé não manda no painel
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
EMBARCAR(B, "F")
USAR(A, "DIRIGIR")
PEDE(B, "senta")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
check(EST("Fase") == "viagem" or EST("Ativa"), "saíram")

--- põe o ônibus na estrada em s, a caminho
local function POE(s, lado, desvio)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	PEDE(A, "freio", false)
	ANDAR(0.3)
end

-- túnel do km 10: na viagem longa é passagem, com portão que segura o Devorador
Onibus.e.maiorS = 3700
POE(3700, "A")
check(EST("Fase") == "viagem" and EST("Objetivo") ~= "FECHEM O PORTÃO", "o túnel do km 10 não acaba a viagem: " .. EST("Objetivo"))
DIRIGE(A, 3990, { lado = "A", v = 40, para = true })
check(EST("Fase") == "viagem", "parado dentro do túnel ainda é viagem")

-- a mangueira solta depois da entrada
local s0 = Rota.regioes[2].ini + C.DEPOIS
POE(s0 - 120, "A")
check(EST("Tarefa") == "" and ACHA("tarefa") == nil, "antes do ponto, nada")
DIRIGE(A, s0 + 30, { lado = "A", v = 40 })
check(ACHA("tarefa") and ACHA("tarefa").id == "radiador" and EST("Tarefa") == "radiador" and EST("TarefaPrecisa") == C.LITROS[2], "a mangueira solta: " .. EST("TarefaPrecisa") .. " L para dois")
DIRIGE(A, s0 + 420, { lado = "A", v = 50 })
check(BUS("Radiador") < 80 and BUS("Ferve") == 0, "o radiador vaza, mas até a parada o motor aguenta: " .. BUS("Radiador") .. "%")

-- fazenda: chegar, estacionar e ler o que falta
local parada = Rota.paradas[2]
local q = Rota.pontos("fazenda.Onibus1")[1]
local sp, alvo = Rota.projeta(q[1], q[3], "A")
Onibus.e.diesel = 9 -- o que sobra de verdade depois de 17 km
POE(sp - 400, "A")
check(EST("Pendente") == true, "a parada ainda deve coisa")
local rota = PLANEJA(SOLIDOS(false), "A", sp - 400, 9, sp + 380, { { sp, alvo } })
check(rota ~= nil, "existe caminho até a vaga da fazenda e de volta à estrada")
check(DIRIGE(A, sp, { lado = "A", v = 40, para = true, desvio = rota }), "chega à fazenda")
ESTACIONA(A)
ANDAR(0.6)
check(Onibus.estacionado() and string.find(EST("Objetivo"), "ÁGUA NO RADIADOR", 1, true) ~= nil and string.find(EST("ObjetivoSub"), "Peguem um balde no poço. Faltam também", 1, true) == 1, "estacionou: água no radiador, " .. EST("ObjetivoSub"))
local poco = Rota.pontos("poco.Uso1")[1]
check((Vector3.new(EST("Alvo").X, 0, EST("Alvo").Z) - Vector3.new(poco[1], 0, poco[3])).Magnitude < 4, "o marcador aponta o poço")
check(EST("Precisa") > 0 and EST("Precisa") <= 60, "pede o diesel que falta para o refúgio: " .. EST("Precisa") .. " L")

-- tanque de diesel com manivela
DESCER(A, "F")
DESCER(B, "T")
local voltas = 0
while EST("Litros") < EST("Precisa") and voltas < 6 do
	voltas = voltas + 1
	if not USAR(A, "GIRAR A MANIVELA") then break end
	check(DE(A).mao == "galao", "a manivela enche um galão")
	if not USAR(A, "DESPEJAR") then break end
	ANDAR(0.3)
end
check(EST("Litros") >= EST("Precisa"), "o tanque da fazenda dá o diesel da parada: " .. EST("Litros") .. " de " .. EST("Precisa") .. " L em " .. voltas .. " galões")

-- água: poço, balde, radiador
check(string.find(EST("Objetivo"), "ÁGUA NO RADIADOR", 1, true) ~= nil, "com o tanque pronto ainda falta a água: " .. EST("Objetivo"))
local viagens = 0
while EST("TarefaFeito") < EST("TarefaPrecisa") and viagens < 9 do
	viagens = viagens + 1
	local quem = viagens % 2 == 1 and A or B
	if not USAR(quem, "TIRAR ÁGUA DO POÇO") then break end
	check(DE(quem).mao == "balde", "sai do poço com o balde cheio")
	ANDAR(0.3)
	check(EST("Objetivo") == "LEVEM A ÁGUA AO RADIADOR", "o objetivo segue o balde: " .. EST("Objetivo"))
	if not USAR(quem, "DESPEJAR NO RADIADOR") then break end
	ANDAR(0.3)
	check(DE(quem).mao == nil, "balde vazio não fica na mão")
end
check(viagens == math.ceil(C.LITROS[2] / C.BALDE) and EST("TarefaFeito") == C.LITROS[2], viagens .. " baldes para " .. C.LITROS[2] .. " L")
check(ACHA("tarefaFeita") ~= nil and BUS("Radiador") == 100 and BUS("Ferve") == 0, "mangueira consertada, radiador cheio")
check(EST("Objetivo") == "TUDO PRONTO. VOLTEM!", "e o objetivo manda voltar: " .. EST("Objetivo"))
check((DE(A).stats.agua or 0) > 0 and (DE(B).stats.agua or 0) > 0, "a água conta para quem carregou")

-- vai embora, chega ao refúgio e fecha o portão
for _, plr in ipairs({ A, B }) do
	IR(plr, Onibus.paraMundo(9.2, 0, -18.4))
	EMBARCAR(plr, "F")
end
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PEDE(A, "freio", false)
check(DIRIGE(A, sp + 380, { lado = "A", v = 45, desvio = rota }), "sai da fazenda pela outra ponta")
check(EST("Pendente") == false, "nada pendente depois da parada")
POE(Viagem.fim() - 420, "A")
check(EST("Objetivo") == "FUJAM PARA O ABRIGO" or EST("Fase") == "viagem", "rumo ao refúgio: " .. EST("Objetivo"))
DIRIGE(A, Viagem.fim() - 70, { lado = "A", v = 45, desvio = function(s) return 9 * math.max(0, math.min(1, (Viagem.fim() - 130 - s) / 90)) end })
DIRIGE(A, Viagem.fim() + 66, { lado = "A", v = 25, para = true, desvio = 0, limite = 25 })
PEDE(A, "freio", true)
ANDAR(0.6)
check(EST("Fase") == "abrigo" and EST("Objetivo") == "FECHEM O PORTÃO", "dentro do refúgio: " .. EST("Fase") .. " / " .. EST("Objetivo"))
PEDE(A, "porta", "F")
DESCER(A, "F")
check(USAR(A, "FECHAR O PORTÃO"), "puxa a alavanca")
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS + 0.8)
local fim = ACHA("fim")
check(EST("Fase") == "fim" and fim and fim.venceu and fim.km >= 24.5, "vitória no km " .. tostring(fim and fim.km))
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
