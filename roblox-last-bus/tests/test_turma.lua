-- LASTBUS-SALAS: no servidor da viagem: a turma da sala chega aos poucos, já sentada no ônibus, a sirene espera por ela, e no fim (ou no meio) dá para
-- voltar ao terminal.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local IDAS, RECUSA, ESQUECIDOS = {}, false, 0
local TP = { esquece = function() ESQUECIDOS = ESQUECIDOS + 1 end, aoFalhar = function(fn) DESISTIU = fn end,
	paraTerminal = function(quem, dados)
		table.insert(IDAS, { quem = quem, dados = dados })
		return not RECUSA, RECUSA and "cheio" or nil
	end }
PALCO.subir({ semente = 5, semPerigos = true, teleporte = TP })
local C, Textos = require(SHARED.Config), require(SHARED.Textos)
check(workspace:GetAttribute("Modo") == "VIAGEM" and EST("Terminal") == true and #H.erros == 0, "servidor de viagem, com volta ao terminal")

-- o servidor abre vazio e fica um tempo sem ninguém
ANDAR(C.PARTIDA.SIRENE_SOZINHA + 30)
check(EST("Fase") == "rodoviaria" and QUANTOS("sirene") == 0, "vazio, nada acontece")
check(EST("Destino") == C.PARTIDA.DESTINO, "sem turma, o destino é o de sempre")
local mala = { v = 1, sala = 3, trajeto = "longa", jogadores = { 1, 2, 3 } }
for id = 1, 3 do BAGAGEM[id] = { TeleportData = mala } end
local ana = JOGADOR(1, "Ana")
ANDAR(0.3)
check(ana:GetAttribute("DaSala") == true and QUANTOS("sirene") == 0, "a primeira chega: o relógio da sirene começa agora, não na abertura do servidor")
check(EST("Destino") == "longa" and #H.erros == 0, "o destino marcado no terminal vale aqui: " .. EST("Destino"))
check(EST("ObjetivoSub") == "Faltam chegar 2 pessoas da turma", "avisa quem está a caminho: " .. EST("ObjetivoSub"))
ANDAR(2)
check(DE(ana).assento == "Motorista" and BUS("Motorista") == 1 and EST("Objetivo") == "LIGUE O MOTOR", "a anfitriã já começa no volante: " .. EST("Objetivo"))
BAGAGEM[2] = { TeleportData = { v = 1, sala = 3, trajeto = "curta", jogadores = { 1, 2, 3 } } }
local bia = JOGADOR(2, "Bia")
ANDAR(0.3)
check(EST("Destino") == "longa", "quem chega depois não muda o destino da turma")
check(DE(bia).bp ~= nil and DE(bia).assento == "Assento1", "a convidada, em um banco: " .. tostring(DE(bia).assento))
check(EST("ObjetivoSub") == "Falta chegar 1 pessoa da turma", EST("ObjetivoSub"))

-- pressa: motor ligado antes de todos chegarem
PEDE(ana, "motor", true)
ANDAR(1)
check(BUS("Motor") == true and QUANTOS("sirene") == 0 and EST("Objetivo") == "ESPEREM A TURMA", "motor ligado, mas a sirene espera a turma: " .. EST("Objetivo"))
local caio = JOGADOR(3, "Caio")
ANDAR(0.5)
check(QUANTOS("sirene") == 1 and DE(caio).assento == "Assento2" and EST("Objetivo") == "SAIAM PARA A AVENIDA", "chegaram todos, todos a bordo: podem sair: " .. EST("Objetivo"))

-- voltar no meio da viagem: vão juntos os que pedem quase juntos
PEDE(bia, "terminal")
check(ACHA("viajando", bia) and #IDAS == 0, "a tela avisa, e espera um instante pelos outros")
ANDAR(1)
PEDE(caio, "terminal")
ANDAR(C.SALAS.VOLTA_JUNTO)
check(#IDAS == 1 and #IDAS[1].quem == 2 and IDAS[1].dados.volta == true, "Bia e Caio voltam juntos")
DESCONECTA(bia)
DESCONECTA(caio)
ANDAR(1)
check(EST("Total") == 1 and ESQUECIDOS == 2 and #IDAS == 1, "Ana segue a viagem")

-- o Roblox recusa
RECUSA = true
PEDE(ana, "terminal")
ANDAR(C.SALAS.VOLTA_JUNTO + 0.5)
check(#IDAS == 2 and ACHA("naoFoi", ana) and ACHA("aviso", ana).texto == Textos.SALAS.falhou, "não deu: avisa e a pessoa continua jogando")
DESISTIU(ana)
check(QUANTOS("naoFoi") == 2, "desistência depois de aceito também avisa")

-- a turma quer jogar de novo: a viagem recomeça inteira, com todos outra vez sentados
local dani = JOGADOR(2, "Bia")
ANDAR(0.5)
Partida.termina("todos")
ANDAR(1)
PEDE(ana, "denovo")
PEDE(dani, "denovo")
ANDAR(1)
check(EST("Fase") == "rodoviaria" and #H.erros == 0, "de novo: recomeça sem erro: " .. tostring(H.erros[1]))
check(DE(ana).assento == "Motorista" and BUS("Motorista") == 1 and DE(dani).assento == "Assento1", "e a turma da sala já volta sentada: " .. tostring(DE(ana).assento) .. ", " .. tostring(DE(dani).assento))
check(EST("Solo") == false, "a dificuldade é a do grupo de agora")
check(EST("Destino") == "longa", "e o destino continua o mesmo")

-- quem não veio de uma sala, ou traz bagagem torta
BAGAGEM[9] = { TeleportData = { jogadores = { 1, 2 } } }
BAGAGEM[10] = { TeleportData = "oi" }
BAGAGEM[11] = { TeleportData = { jogadores = { "x", {} } } }
for id = 9, 11 do
	local plr = JOGADOR(id, "P" .. id)
	check(plr:GetAttribute("DaSala") == nil and DE(plr).assento == nil, "bagagem que não vale: " .. id)
end
ANDAR(0.5)
check(#H.erros == 0, "nenhum erro: " .. tostring(H.erros[1]))
FIM()
