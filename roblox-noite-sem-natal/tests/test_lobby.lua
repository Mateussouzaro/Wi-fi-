-- NOITE-LOBBY: salas do lobby (entrar/sair, limite 3, contagem, trava na viagem, falha -> volta à sala), detecção do
-- modo, partida automática (1 a 3 esperados + prazo), volta ao lobby e as viagens com tentativas (teleporte falso).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Salas = require(SHARED.Salas)
local Modo = require(SHARED.Modo)
local R = require(SHARED.Rodada)
local CS, CP, CR, CC = Config.SALAS, Config.PARTIDA, Config.RODADA, Config.CAIDO

-- ===== salas
local s = Salas.nova(1)
check(s.estado == "ABERTA" and Salas.n(s) == 0, "sala nasce aberta e vazia")
check(#Salas.passo(s, 0, CS) == 0, "sala vazia não conta")
check(Salas.entrar(s, 11, 0, CS) and s.estado == "CONTANDO" and near(s.fim, CS.CONTAGEM), "1º entra -> contagem de 20 s")
local ok, m = Salas.entrar(s, 11, 1, CS)
check(not ok and m == "ja", "não entra duas vezes")
check(#Salas.passo(s, CS.CONTAGEM - 0.1, CS) == 0, "ainda contando")
-- quem entra no fim estende para pelo menos ENTROU s
check(Salas.entrar(s, 12, 15, CS) and near(s.fim, 15 + CS.ENTROU), "2º entra perto do fim -> estende (" .. tostring(s.fim) .. ")")
check(Salas.entrar(s, 13, 16, CS) and near(s.fim, 16 + CS.CHEIA), "cheia 3/3 -> parte em CHEIA s")
ok, m = Salas.entrar(s, 14, 16.5, CS)
check(not ok and m == "cheia" and Salas.n(s) == CS.MAX, "limite de 3 por sala")
check(Salas.sair(s, 13) and Salas.n(s) == 2 and s.estado == "CONTANDO", "sair pelo botão")
ok, m = Salas.sair(s, 99)
check(not ok and m == "fora", "sair de sala em que não está")
check(Salas.entrar(s, 14, 17, CS) and Salas.n(s) == 3, "a vaga abre para outro")
local ev = Salas.passo(s, 17 + CS.CHEIA, CS)
check(#ev == 1 and ev[1].tipo == "teleportar" and #ev[1].ids == 3 and ev[1].sala == 1 and s.estado == "TELEPORTANDO", "contagem acaba -> teleportar os 3")
local d = Salas.dados(s, ev[1].ids)
check(d.sala == 1 and #d.jogadores == 3 and d.jogadores[1] == 11, "dados da viagem {sala, jogadores}")
-- trava
ok, m = Salas.entrar(s, 15, 22, CS)
check(not ok and m == "travada", "sala travada não aceita ninguém")
ok, m = Salas.sair(s, 11)
check(not ok and m == "travada" and Salas.n(s) == 3, "botão Sair não tira de sala travada")
check(#Salas.passo(s, 22, CS) == 0, "travada esperando a viagem")
-- falha -> volta à sala
check(Salas.falhou(s, 23, CS) and s.estado == "CONTANDO" and near(s.fim, 23 + CS.REPETIR) and s.falhas == 1, "viagem falhou -> todos de volta na sala, contagem curta")
check(not Salas.falhou(s, 23, CS), "falhou só vale travada")
ev = Salas.passo(s, 23 + CS.REPETIR, CS)
check(ev[1] and ev[1].tipo == "teleportar" and s.viagens == 2, "tenta de novo")
-- sucesso: saem do servidor (forçado) -> libera
check(Salas.sair(s, 11, true) and Salas.sair(s, 12, true) and Salas.sair(s, 14, true), "teleportados saem (servidor)")
ev = Salas.passo(s, 40, CS)
check(ev[1] and ev[1].tipo == "liberou" and s.estado == "ABERTA" and s.fim == nil, "todos foram -> sala aberta")
-- trava vence com gente aqui = falhou
local s2 = Salas.nova(2)
Salas.entrar(s2, 21, 0, CS)
ev = Salas.passo(s2, CS.CONTAGEM, CS)
check(ev[1].tipo == "teleportar" and #ev[1].ids == 1, "sozinho também viaja (MIN 1)")
ev = Salas.passo(s2, CS.CONTAGEM + CS.TRAVA, CS)
check(ev[1] and ev[1].tipo == "falhou" and s2.estado == "CONTANDO", "trava vencida -> volta à sala")
check(Salas.sair(s2, 21) and s2.estado == "ABERTA", "último sai -> aberta")
local res = Salas.resumo(s2, CS)
check(res.n == 0 and res.max == 3 and res.estado == "ABERTA", "resumo")
-- dados que chegam na partida
check(Salas.lerDados({ sala = 2, jogadores = { 5, 6 } }, 3).jogadores[2] == 6, "lerDados válido")
check(Salas.lerDados({ jogadores = { 1, 2, 3, 4 } }, 3) == nil and Salas.lerDados({ jogadores = { "x" } }, 3) == nil
	and Salas.lerDados(nil, 3) == nil and Salas.lerDados({ jogadores = {} }, 3) == nil and Salas.lerDados({ jogadores = { 1.5 } }, 3) == nil, "lerDados recusa lixo")

-- ===== modo
check(Modo.detectar({ privado = "", dono = 0 }) == "LOBBY", "público = lobby")
check(Modo.detectar({ privado = "abc", dono = 0 }) == "PARTIDA", "reservado = partida")
check(Modo.detectar({ privado = "abc", dono = 777 }) == "LOBBY", "VIP com dono = lobby")
check(Modo.detectar({ privado = "abc", dono = 0, forcado = "DEV" }) == "DEV" and Modo.detectar({ privado = "", forcado = "PARTIDA" }) == "PARTIDA", "ModoDev força")
check(Modo.detectar({ privado = "", forcado = "xyz" }) == "LOBBY" and Modo.detectar(nil) == "LOBBY", "ModoDev inválido ignorado")

-- ===== partida automática (1 a 3 esperados)
for n = 1, 3 do
	local r = R.nova(0)
	R.configurarAuto(r, 0, CP)
	local ids = {}
	for i = 1, n do table.insert(ids, 100 + i) end
	check(R.esperar(r, ids) and not R.esperar(r, { 9 }), n .. " esperados (só a 1ª lista vale)")
	for i = 1, n - 1 do R.entrar(r, ids[i]) end
	check(#R.passo(r, 1, CR, CC) == 0 and r.fase == "LOBBY", n .. ": falta gente, espera")
	R.entrar(r, ids[n])
	ev = R.passo(r, 2, CR, CC)
	check(r.fase == "CONTAGEM" and ev[1].tipo == "contagem" and near(r.contagemFim, 2 + CP.CONTAGEM), n .. ": todos chegaram -> contagem curta, sem votos")
	ev = R.passo(r, 2 + CP.CONTAGEM, CR, CC)
	check(r.fase == "JOGANDO" and ev[1].tipo == "comecar" and #ev[1].ids == n, n .. ": partida com " .. n)
end
-- prazo: começa com quem chegou
local r = R.nova(0)
R.configurarAuto(r, 0, CP)
R.esperar(r, { 1, 2, 3 })
R.entrar(r, 1) R.entrar(r, 2)
check(#R.passo(r, CP.ESPERA_CHEGADA - 0.1, CR, CC) == 0, "antes do prazo espera o 3º")
R.passo(r, CP.ESPERA_CHEGADA, CR, CC)
check(r.fase == "CONTAGEM", "prazo vencido -> começa com 2")
R.passo(r, CP.ESPERA_CHEGADA + CP.CONTAGEM, CR, CC)
check(r.fase == "JOGANDO" and #R.participantes(r) == 2, "rodada com quem chegou")
check(R.entrarDuranteRodada(r, 3) == "vivo" and R.ativo(r, 3), "esperado atrasado entra vivo")
check(R.entrarDuranteRodada(r, 77) == "espera", "estranho espera")
-- sem dados da viagem: só o prazo
local r2 = R.nova(0)
R.configurarAuto(r2, 0, CP)
R.entrar(r2, 5)
check(#R.passo(r2, 5, CR, CC) == 0 and R.passo(r2, CP.ESPERA_CHEGADA, CR, CC)[1].tipo == "contagem", "sem dados: começa no prazo")
local r3 = R.nova(0)
R.configurarAuto(r3, 0, CP)
check(#R.passo(r3, 99, CR, CC) == 0 and r3.fase == "LOBBY", "servidor vazio não começa")
-- fim -> voltar ao lobby
R.cair(r, 1, 30, CC) R.cair(r, 2, 30, CC) R.cair(r, 3, 30, CC)
R.passo(r, 30 + CC.JANELA + 1, CR, CC)
check(r.fase == "FIM" and r.resultado == "derrota", "derrota")
local tf = 30 + CC.JANELA + 1
check(#R.passo(r, tf + 0.5, CR, CC) == 0 and near(r.fimAte, tf + 0.5 + CP.VOLTA_AUTO), "tela de resultado por 15 s")
ev = R.passo(r, tf + 0.5 + CP.VOLTA_AUTO, CR, CC)
check(ev[1] and ev[1].tipo == "voltar_lobby" and #ev[1].ids == 4 and r.fase == "FIM", "15 s -> voltar ao lobby (todos)")
check(#R.passo(r, tf + 0.5 + CP.VOLTA_AUTO + 1, CR, CC) == 0, "não repete na hora")
ev = R.passo(r, tf + 0.5 + CP.VOLTA_AUTO + CP.VOLTA_REPETIR, CR, CC)
check(ev[1] and ev[1].tipo == "voltar_lobby", "quem ficou tenta de novo")
local rs = R.resumo(r, 0, CR)
check(rs.auto and rs.esperados == 3 and rs.fimAte ~= nil, "resumo do modo automático")
-- modo DEV continua com votação
local rv = R.nova(0)
R.entrar(rv, 1)
check(#R.passo(rv, 50, CR, CC) == 0 and rv.fase == "LOBBY", "DEV: sem voto não começa")

-- ===== viagens (teleporte falso, tentativas)
local Viagem = require(MODS.Viagem)
local esperas, chamadas = {}, {}
local falhar = 2
local V = Viagem.criar({ placeId = 42, tentativas = 3, espera = 1, esperar = function(x) table.insert(esperas, x) end,
	reservar = function() return "COD" end,
	teleportar = function(pid, js, o)
		table.insert(chamadas, { pid = pid, n = #js, o = o })
		if falhar > 0 then falhar = falhar - 1 error("HTTP 503") end
		return true
	end })
local A, B = { UserId = 1 }, { UserId = 2 }
ok = V.paraPartida({ A, B }, { sala = 1, jogadores = { 1, 2 } })
check(ok and #chamadas == 3 and chamadas[3].o.codigo == "COD" and chamadas[3].o.dados.sala == 1 and chamadas[3].pid == 42 and chamadas[3].n == 2, "teleporte falha 2x e passa na 3ª, com código e dados")
check(#esperas == 2 and esperas[1] == 1 and esperas[2] == 2, "espera crescente entre tentativas")
falhar = 9
local err
ok, err = V.paraPartida({ A }, {})
check(not ok and tostring(err):find("503") ~= nil and V.diag.ultima.ok == false, "3 falhas -> desiste com erro")
local V2 = Viagem.criar({ placeId = 42, esperar = function() end, reservar = function() error("cota") end, teleportar = function() return true end })
ok, err = V2.paraPartida({ A }, {})
check(not ok and tostring(err):find("cota") ~= nil, "ReserveServer falha -> não teleporta")
chamadas, falhar = {}, 0
ok = V.paraLobby({ A, B }, { de = "partida" })
check(ok and chamadas[1].o.codigo == nil and chamadas[1].n == 2, "volta ao lobby: servidor público (sem código)")

FIM()
