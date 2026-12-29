-- NOITE-LOBBY no mock: o lobby (garagem, 4 ônibus, placas, quadro, outdoor), jogadores falsos entrando/saindo andando e
-- pelo botão Sair, cheia/travada empurra para fora, contagem -> teleporte (stub) com os ids e os dados certos, falha ->
-- volta à sala com aviso; e a partida reservada no Boot do mock: começa com 1 a 3 esperados ou no prazo, excesso volta,
-- fim -> volta ao lobby (stub) e o botão Voltar.
dofile("tests/boot_mock.lua")
local CS, CP = Config.SALAS, Config.PARTIDA
local Lobby = require(MODS.Lobby)
local Viagem = require(MODS.Viagem)

-- ===== lobby
local chamadas, falhar = {}, false
local V = Viagem.criar({ placeId = 777, tentativas = 2, espera = 0, esperar = function() end, reservar = function() return "COD" end,
	teleportar = function(pid, js, o)
		table.insert(chamadas, { pid = pid, js = js, o = o })
		if falhar then error("Teleport failed") end
		return true
	end })
MOCK_TIME = 1000
local pasta = Instance.new("Folder")
pasta.Parent = workspace
local L = Lobby.iniciar({ teste = true, semLaco = true, raiz = pasta, viagem = V, spawn = function(f) f() end, agora = function() return MOCK_TIME end })
local Lt = game:GetService("Lighting")
check(L.diagnostico.noite == true and Lt.ClockTime < 6 and Lt:FindFirstChild("NoiteCeu") and Lt:FindFirstChild("NoiteAtmosfera"), "NOITE-CAMERA: lobby à noite (lua, névoa), não de dia")
local d = L.diagnosticar()
check(#d.erros == 0, "lobby sobe sem erros " .. tostring(d.erros[1]))
check(d.salas == 4 and #L.salas == 4, "4 ônibus (salas)")
check(d.partes > 120 and d.partes < 900, "partes do lobby (" .. d.partes .. ")")
local lp = pasta.Lobby
check(lp:FindFirstChild("SpawnLobby") ~= nil and lp:FindFirstChild("Arvore") and lp:FindFirstChild("Quadro") and lp:FindFirstChild("Outdoor") and lp:FindFirstChild("Bancos") and lp:FindFirstChild("Postes"), "spawn, árvore, quadro, outdoor, bancos, postes")
check(lp.Outdoor.Painel.Letreiro:FindFirstChild("Capa") ~= nil, "capa no outdoor")
check(lp.Onibus1.Placa.Letreiro.Fundo.Nome.Text == "ÔNIBUS 1" and lp.Onibus4.Placa.Letreiro.Fundo.Contagem.Text == "0/3", "placas ÔNIBUS 1-4 com 0/3")
check(lp.Quadro.Quadro.Letreiro:FindFirstChild("Historia") and lp.Quadro.Quadro.Letreiro:FindFirstChild("Controles"), "quadro com a história e os controles")
local T = L.teste
local fora = Vector3.new(0, 3, 40)
local A, B, C, D = T.falso(1, fora), T.falso(2, fora), T.falso(3, fora), T.falso(4, fora)
L.passo()
check(L.salaDe[1] == nil, "longe dos ônibus: em nenhuma sala")
T.mover(A, T.dentroDo(1))
L.passo()
local s1 = L.salas[1]
check(L.salaDe[1] == s1 and s1.s.estado == "CONTANDO" and near(s1.s.fim, MOCK_TIME + CS.CONTAGEM), "entrou andando no ônibus 1 -> contagem")
check(L.enviados[1].tipo == "sala" and L.enviados[1].sala == 1 and L.enviados[1].nomes[1] == "Falso1", "HUD da sala recebe nomes")
check(s1.placa.contagem.Text == "1/3" and s1.placa.status.Text:find("20") ~= nil, "placa 1/3 e a contagem")
-- sair andando
T.mover(A, fora)
MOCK_TIME = MOCK_TIME + 1 L.passo()
check(L.salaDe[1] == nil and s1.s.estado == "ABERTA" and L.enviados[1].sala == nil, "saiu andando -> sala vazia")
T.mover(A, T.dentroDo(1))
MOCK_TIME = MOCK_TIME + 1 L.passo()
check(L.salaDe[1] == nil, "reentrar só depois de REENTRAR s")
MOCK_TIME = MOCK_TIME + CS.REENTRAR L.passo()
check(L.salaDe[1] == s1, "reentrou")
-- Sair pelo botão
T.mover(B, T.dentroDo(1)) L.passo()
check(#s1.s.ids == 2, "2/3")
check(L.acao(B, "sala_sair") == true and L.salaDe[2] == nil and (B.Character:GetPivot().Position - s1.saida.Position).Magnitude < 0.1, "Sair: sai da sala e fica fora da porta")
check(L.acao(B, 42) == false and L.acao(B, "hack") == false, "remoto valida o tipo")
local n = 0
for _ = 1, 20 do if L.acao(B, "resumo") then n = n + 1 end end
check(n <= CS.LIMITE_ACOES, "limite de pedidos por segundo (" .. n .. ")")
-- cheia
MOCK_TIME = MOCK_TIME + 3
for _, f in ipairs({ B, C }) do T.mover(f, T.dentroDo(1)) end
L.passo()
check(#s1.s.ids == 3 and s1.placa.contagem.Text == "3/3" and near(s1.s.fim, MOCK_TIME + CS.CHEIA), "3/3: parte em 5 s")
T.mover(D, T.dentroDo(1)) L.passo()
check(L.salaDe[4] == nil and (D.Character:GetPivot().Position - s1.saida.Position).Magnitude < 0.1 and L.enviados[4].chave == "cheia", "4º empurrado para fora com aviso")
-- outra sala ao mesmo tempo
T.mover(D, T.dentroDo(3)) L.passo()
check(L.salaDe[4] == L.salas[3] and L.salas[3].s.estado == "CONTANDO", "ônibus 3 com o 4º (solo)")
-- partida
MOCK_TIME = MOCK_TIME + CS.CHEIA L.passo()
check(#chamadas == 1 and chamadas[1].pid == 777 and #chamadas[1].js == 3 and chamadas[1].o.codigo == "COD", "teleporte chamado com os 3 e o código reservado")
local dd = chamadas[1].o.dados
check(dd.sala == 1 and #dd.jogadores == 3 and dd.jogadores[1] == 1, "dados {sala, jogadores}")
check(s1.s.estado == "TELEPORTANDO" and L.enviados[1].estado == "TELEPORTANDO" and L.diagnosticar().viagens == 1 and s1.placa.status.Text == "Partindo...", "sala travada, tela de viagem")
check(L.acao(C, "sala_sair") == false and L.enviados[3].chave == "travada_sair", "travada: não desce")
T.mover(C, fora) L.passo()
check(L.salaDe[3] == s1, "travada: andar para fora não tira da sala")
T.mover(C, T.dentroDo(1))
-- teleportados saem do servidor -> sala libera
for _, f in ipairs({ A, B, C }) do T.removerFalso(f) end
L.passo()
check(s1.s.estado == "ABERTA" and #s1.s.ids == 0 and s1.placa.contagem.Text == "0/3", "todos foram -> ônibus 1 livre")
-- falha: o solo do ônibus 3 volta à sala com aviso
falhar = true
MOCK_TIME = MOCK_TIME + CS.CONTAGEM L.passo()
local s3 = L.salas[3]
check(#chamadas == 3, "tentativas de teleporte (" .. #chamadas .. ")")
check(s3.s.estado == "CONTANDO" and L.salaDe[4] == s3 and L.enviados[4].tipo ~= "viagem", "falhou -> de volta na sala")
check(L.diagnosticar().falhas == 1, "falha registrada")
-- TeleportInitFailed com a trava vencida
falhar = false
MOCK_TIME = MOCK_TIME + CS.REPETIR L.passo()
check(s3.s.estado == "TELEPORTANDO", "tentou de novo")
MOCK_TIME = MOCK_TIME + CS.TRAVA L.passo()
check(s3.s.estado == "CONTANDO" and L.enviados[4].tipo == "sala", "trava vencida com ele aqui -> volta com aviso")
L.destruir()
check(pasta:FindFirstChild("Lobby") == nil, "destruir limpa o lobby")

-- ===== partida reservada (Boot do mock, modo automático)
local P = H.ctx.partida
P.spawn = function(f) f() end
local voltas = {}
H.ctx.viagem.esperar = function() end
H.ctx.viagem.teleportar = function(pid, js, o) table.insert(voltas, { js = js, o = o }) return true end
MOCK_TIME = 5000
P.configurarAuto()
local function falso(id, dados)
	local ch = Instance.new("Model")
	local p = Instance.new("Part")
	p.Name, p.CFrame = "HumanoidRootPart", CFrame.new(id * 3, 3, 226)
	p.Parent = ch
	ch.PrimaryPart = p
	ch.Parent = workspace
	local f = { UserId = id, Name = "F" .. id, Character = ch, dados = dados }
	table.insert(H.ctx.falsos, f)
	P.entrar(f)
	P.personagem(f)
	return f
end
local dados = { sala = 2, jogadores = { 11, 12 }, v = 1 }
local F1 = falso(11, dados)
MOCK_TIME = 5001 P.passo()
check(P.r.fase == "LOBBY" and P.r.auto and #P.r.esperados == 2, "espera o 2º da sala")
check(P.acao(F1, "votar", true) and P.r.fase == "LOBBY", "sem votação no modo reservado")
local F2 = falso(12, dados)
MOCK_TIME = 5002 P.passo()
check(P.r.fase == "CONTAGEM", "a sala chegou -> contagem")
MOCK_TIME = 5002 + CP.CONTAGEM P.passo()
check(P.r.fase == "JOGANDO" and P.estado(F1) == "vivo" and P.estado(F2) == "vivo", "partida com os 2")
local X = falso(13, nil)
check(P.estado(X) == "espera", "estranho espera")
local X2 = falso(14, nil)
check(P.diagVolta.extras == 1 and #voltas == 1 and voltas[1].o.codigo == nil and voltas[1].js[1] == X2, "4º (acima de 3) volta ao lobby")
check(P.acao(F1, "voltar") == false, "Voltar ao lobby não vale no meio da partida")
-- derrota -> resultado 15 s -> volta
for _, f in ipairs({ F1, F2 }) do P.cair(f) end
MOCK_TIME = 5100 + Config.CAIDO.JANELA P.passo()
check(P.r.fase == "FIM" and P.r.resultado == "derrota", "derrota")
check(P.acao(X, "voltar") == true and #voltas == 2, "botão Voltar ao lobby no fim")
MOCK_TIME = MOCK_TIME + 1 P.passo()
MOCK_TIME = MOCK_TIME + CP.VOLTA_AUTO P.passo()
check(#voltas == 3 and #voltas[3].js >= 2 and voltas[3].o.dados.de == "partida", "15 s -> todos de volta ao lobby (público)")
-- volta falhou: aviso e repete
H.ctx.viagem.teleportar = function() error("HTTP 500") end
MOCK_TIME = MOCK_TIME + CP.VOLTA_REPETIR P.passo()
check(P.diagVolta.falhas == 1 and P.r.fase == "FIM", "volta falhou -> fica no resultado e tenta de novo")
FIM()
