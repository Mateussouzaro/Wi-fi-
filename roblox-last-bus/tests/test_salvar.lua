-- LASTBUS-TESTES: progresso salvo. Falha de leitura nunca apaga; falha de gravação guarda para a próxima; resposta que se perde não conta duas
-- vezes; quem sai no meio da gravação não perde nada; servidor que fecha grava todos; e a viagem inteira volta igual quando a pessoa entra de novo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local loja = DATASTORE_MEMORIA()
MOCK_DATASTORE = function(nome) return loja, nome end
PALCO.subir({ semente = 5, semPerigos = true })
local S = require(game:GetService("ServerStorage").Modules.Salvamento)
S.loja = loja
local esperas = {}
S.espera = function(t) table.insert(esperas, t) return t end
local function dados(id) return loja.dados["j_" .. id] end

-- registro estragado vira registro válido
local r = S.saneia({ xp = "muito", viagens = -4, chegadas = 0 / 0, resgates = math.huge, km = 12.9, profs = { mecanico = 3.7, [4] = 2, medico = "x", navegador = -1 }, prof = 7 })
check(r.xp == 0 and r.viagens == 0 and r.chegadas == 0 and r.resgates == 0 and r.km == 12 and r.prof == nil, "números estragados viram zero")
check(r.profs.mecanico == 3 and r.profs[4] == nil and r.profs.medico == nil and r.profs.navegador == nil, "profissões estragadas saem")
check(S.saneia(nil).xp == 0 and S.saneia("lixo").xp == 0, "registro ausente começa do zero")

-- entra, viaja, sai, volta
loja.dados.j_1 = { xp = 500, viagens = 4, chegadas = 2, resgates = 1, km = 31, profs = { medico = 3 }, prof = "medico" }
local A = JOGADOR(1, "Ana")
ANDAR(0.5)
check(A:GetAttribute("XP") == 500 and A:GetAttribute("Viagens") == 4 and A:GetAttribute("Prof") == "medico", "entra com o que tinha, já na profissão preferida")
S.soma(A, { xp = 100, viagens = 1, chegadas = 1, km = 10, prof = "motorista" })
check(dados(1).xp == 600 and dados(1).viagens == 5 and dados(1).km == 41 and dados(1).profs.motorista == 1 and dados(1).profs.medico == 3, "soma no salvo")
check(A:GetAttribute("XP") == 600, "e na tela")

-- leitura falhando: começa do zero na tela, mas nada se apaga no salvo
loja.dados.j_2 = { xp = 900, viagens = 9 }
loja.falhar = 4
local B = JOGADOR(2, "Beto")
ANDAR(0.2)
check(B:GetAttribute("XP") == 0 and dados(2).xp == 900, "a leitura falhou quatro vezes; o salvo continua lá")
S.soma(B, { xp = 50, viagens = 1 })
check(dados(2).xp == 950 and dados(2).viagens == 10, "a viagem soma em cima do que estava salvo")
check(B:GetAttribute("XP") == 50 and S.de(B).xp == 950, "e a sessão passa a saber o total")

-- gravação falhando: tenta de novo com espera crescente
esperas, loja.falhar = {}, 3
S.soma(A, { xp = 10 })
check(dados(1).xp == 610 and #esperas == 3 and esperas[1] == 1 and esperas[2] == 2 and esperas[3] == 4, "três falhas e a quarta entra")
-- falha total: guarda e manda junto na próxima, uma vez só
loja.falhar = math.huge
S.soma(A, { xp = 7, viagens = 1 })
check(dados(1).xp == 610 and S.de(A).xp == 617, "sem gravar, mas o jogador não perde o que fez")
S.soma(A, { xp = 5 })
loja.falhar = 0
S.soma(A, { xp = 3 })
check(dados(1).xp == 625 and dados(1).viagens == 6 and S.de(A).xp == 625, "quando volta, entra tudo uma vez: " .. dados(1).xp)

-- a gravação entrou mas a resposta se perdeu: a repetição não conta de novo
local original = loja.UpdateAsync
local vezes = 0
loja.UpdateAsync = function(st, k, f)
	local v = original(st, k, f)
	vezes = vezes + 1
	if vezes <= 2 then error("resposta perdida (simulado)") end
	return v
end
S.soma(A, { xp = 40 })
check(dados(1).xp == 665 and S.de(A).xp == 665, "resposta perdida não dobra a experiência: " .. dados(1).xp)
-- idem quando as quatro respostas se perdem e a próxima viagem grava depois
vezes = -2
S.soma(A, { xp = 20 })
loja.UpdateAsync = original
S.soma(A, { xp = 1 })
check(dados(1).xp == 686 and S.de(A).xp == 686, "nem quando todas as respostas se perdem: " .. dados(1).xp)

-- sai no meio: grava antes de esquecer
S.loja = nil
S.soma(A, { xp = 14 })
S.loja = loja
DESCONECTA(A)
check(dados(1).xp == 700, "saiu: gravou o que faltava")
local A2 = JOGADOR(1, "Ana")
ANDAR(0.3)
check(A2:GetAttribute("XP") == 700, "voltou com tudo")

-- servidor fechando com gente dentro
S.loja = nil
S.soma(A2, { xp = 1 }) S.soma(B, { xp = 1 })
S.loja = loja
S.fecha()
check(dados(1).xp == 701 and dados(2).xp == 951, "servidor fechou: todos gravados")

-- uma viagem de verdade: termina, grava uma vez só, e sair depois não soma de novo
local antes = dados(1).viagens
Onibus.porta("F", true)
check(EMBARCAR(A2, "F"), "Ana embarca")
ESTADO:SetAttribute("Fase", "viagem")
local v0 = dados(1).viagens
Partida.termina("todos")
ANDAR(0.5)
local v1, x1 = dados(1).viagens, dados(1).xp
DESCONECTA(A2)
check(dados(1).viagens == v1 and dados(1).xp == x1 and v1 - v0 <= 1, "fim da viagem grava uma vez; sair depois não repete")
check(#H.erros == 0 and #ERRORS == 0, "servidor sem erros " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
