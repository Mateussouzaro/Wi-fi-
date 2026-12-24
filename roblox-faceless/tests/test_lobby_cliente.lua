-- FACELESS-SISTEMAS: o lobby visto de um celular, com servidor e cliente ligados: chegar no menu, descer ao hall, entrar no elevador, escolher
-- pelo painel, ver a contagem, sair, descer com um colega, a viagem falhar e voltar.
dofile("tests/dupla.lua")
local Config, Textos, D = require(SHARED.Config), require(SHARED.Textos), require(SHARED.LobbyDados)
local CS = Config.SALAS
local function L(k, v) return Textos.t("pt", k, v) end
local SOC, TPS = game:GetService("SocialService"), game:GetService("TeleportService")
local convites, telas = 0, 0
rawset(SOC, "CanSendGameInviteAsync", function() return true end)
rawset(SOC, "PromptGameInvite", function() convites = convites + 1 end)
rawset(TPS, "SetTeleportGui", function(_, g) telas = telas + 1 end)
local viagens, falhar = {}, true
DUPLA.subir({ modo = "LOBBY", dados = D, z = 30, outros = 2, viagem = { paraPartida = function(js, dados, id)
	table.insert(viagens, dados)
	if falhar then return false, "fora do ar", "srv" end
	return true, nil, "srv"
end, paraLobby = function() return true end } })
local Estado, Hud, Camera, Menus, LC = CLI("Estado"), CLI("Hud"), CLI("CameraControle"), CLI("Menus"), CLI("LobbyCliente")
local EL = game:GetService("ReplicatedStorage").Elevadores
local function limpo(quando)
	local l = {}
	for k, v in pairs(DIAG.falhas) do table.insert(l, k .. ": " .. tostring(v):sub(1, 500)) end
	check(#l == 0, "cliente sem erro " .. quando .. ": " .. table.concat(l, " | "))
	check(#H.diagnostico.erros == 0, "servidor sem erro " .. quando .. ": " .. table.concat(H.diagnostico.erros, " | "):sub(1, 400))
	DIAG.falhas = {}
end
local function painel() return PG:FindFirstChild("Sala") and PG.Sala:FindFirstChild("Cabine") end
local function apertar(nome)
	local p = painel():FindFirstChild(nome, true)
	FIRE((p:IsA("TextButton") and p or p.Botao).Activated)
end
local function naCabine(plr, i, dx) IR(plr, Vector3.new(D.ELEVADORES[i] + (dx or 0), 3, -5)) end

-- chegada
JOGAR(0.5)
limpo("ao chegar")
check(Estado.modo == "LOBBY" and Menus.principalAberto(), "quem chega vê o menu do hotel")
check(Camera.emCena() and CAM.CFrame.Position.Y > 6, "a câmera passeia pelo hall atrás do menu")
local antes = CAM.CFrame.Position
JOGAR(3)
check((CAM.CFrame.Position - antes).Magnitude > 0.05, "e anda devagar")
check(TOCOU("menu") == 1, "a valsa toca no rádio")
check(not painel(), "sem painel de elevador no menu")
Menus.principal() -- redesenhar não duplica
Menus.fecharPrincipal()
Menus.aoEntrar()
JOGAR(0.6)
check(not Camera.emCena() and Camera.qual == "livre", "desceu ao saguão: a câmera volta para a pessoa")
check(VEJO(L("lb_boasvindas")), "a etiqueta diz o que fazer")
JOGAR(5) -- o letreiro de boas-vindas some
check(not VEJO(L("bt_correr"):upper()) and not VEJO(L("bt_lanterna"):upper()), "sem botões de partida no lobby")
limpo("no hall")

-- quadros em cima das portas
local quadros = {}
for _, v in ipairs(game:GetService("CollectionService"):GetTagged("Indicador")) do quadros[v:GetAttribute("Elevador")] = v:FindFirstChild("Quadro") end
check(#quadros == 4, "quatro quadros luminosos")
local function lido(i) local t = {} for _, o in ipairs(quadros[i]:GetChildren()) do if o:IsA("TextLabel") then table.insert(t, o.Text) end end return table.concat(t, "|") end
check(lido(1) == L("lb_vazio") .. "|", "elevador vazio: LIVRE (" .. lido(1) .. ")")

-- entrar
naCabine(EU, 2)
JOGAR(0.5)
check(EU:GetAttribute("Elevador") == 2 and painel(), "entrou na cabine: o painel abre")
check(VEJO(L("lb_sala", { a = 2 })) and VEJO(L("lb_lider")) and VEJO("Bia"), "número da cabine, quem manda e quem está dentro")
check(VEJO(L("lb_comeca", { a = math.ceil(EL["2"]:GetAttribute("Fim") - MOCK_TIME - 0.05) })), "a contagem aparece")
check(lido(2):find("DESCE EM", 1, true), "o quadro da porta conta para todos (" .. lido(2) .. ")")
check(not VEJO(L("lb_boasvindas")) and TOCOU("elevador_ding") == 1, "a etiqueta sai e a campainha toca")
limpo("na cabine")
apertar("Dif_pesadelo")
JOGAR(0.4)
check(EL["2"]:GetAttribute("Dif") == "pesadelo" and VEJO(L("dif_pesadelo_d")), "a dificuldade muda no servidor e na tela")
apertar("depois")
JOGAR(0.3)
check(VEJO(L("cap_2")) and VEJO(L("lb_em_breve")) and EL["2"]:GetAttribute("Cap") == 1, "capítulo 2: carimbo EM BREVE, nada muda no servidor")
JOGAR(4)
check(VEJO(L("cap_1")) and not VEJO(L("lb_em_breve")), "e volta sozinho para o capítulo aberto")
apertar("Amigos")
JOGAR(0.3)
check(EL["2"]:GetAttribute("Amigos") == true, "só amigos")
apertar("Amigos")
apertar("Convidar")
JOGAR(0.3)
check(convites == 1, "convite aberto pela janela do Roblox")
-- colega entra e a pausa por cima
naCabine(COLEGAS[1], 2, 1.5)
JOGAR(0.4)
check(VEJO("Colega1") and EL["2"]:GetAttribute("N") == 2, "o colega aparece no painel")
Menus.pausa()
JOGAR(0.2)
check(not PG.Sala.Enabled, "o menu de pausa esconde o painel")
check(not VEJO(L("sair_partida")), "no lobby não há partida para abandonar")
Menus.pausa()
JOGAR(0.2)
check(PG.Sala.Enabled, "fechou a pausa: o painel volta")
-- idioma troca com o painel aberto
Estado.definir("idioma", "en")
JOGAR(0.4)
check(VEJO(Textos.t("en", "lb_ja")) and lido(1):find("FREE", 1, true), "inglês no painel e no quadro")
Estado.definir("idioma", "pt")
JOGAR(1.4)
check(ctx.Dados.de(EU).config.idioma == "pt", "a configuração chega ao servidor")
-- sair pelo botão
apertar("Sair")
JOGAR(0.4)
check(EU:GetAttribute("Elevador") == nil and not painel() and VEJO(L("lb_boasvindas")), "saiu: painel fecha e a etiqueta volta")
check(EL["2"]:GetAttribute("Lider") == 11, "o colega passa a mandar")
-- entra de novo, agora como convidado
JOGAR(CS.REENTRAR)
naCabine(EU, 2)
JOGAR(0.4)
check(VEJO(L("lb_esperando", { quem = "Colega1" })) and not painel():FindFirstChild("Ja").Visible, "quem não manda só acompanha")
apertar("Dif_hospede")
JOGAR(0.3)
check(EL["2"]:GetAttribute("Dif") == "pesadelo", "e o servidor não deixa mudar")
-- tela gira
CAM.ViewportSize = Vector2.new(568, 320)
JOGAR(0.5)
check(painel() and painel().Position.X.Scale == 1, "tela mudou: o painel é redesenhado")
limpo("depois de girar")
-- a descida falha e volta
check(ctx.lobby.acao(COLEGAS[1], "sala_ja"), "o colega manda descer")
JOGAR(CS.JA + 0.4)
check(EL["2"]:GetAttribute("Estado") == "TELEPORTANDO" and not painel(), "as portas se fecham: o painel sai")
check(TOCOU("elevador") == 1 and TOCOU("agulha") >= 1 and telas == 1, "som da descida, a valsa para e a tela de viagem fica pronta")
JOGAR(Config.LOBBY.GRADE_S + 0.3)
check(#viagens == 1 and EL["2"]:GetAttribute("Estado") == "CONTANDO", "a viagem falhou")
JOGAR(0.4)
check(painel() and VEJO(L("av_viagem_falhou")) and TOCOU("menu") == 2, "a luz volta, o painel reabre, o aviso aparece e a valsa recomeça")
-- agora vai
falhar = false
JOGAR(CS.REPETIR + Config.LOBBY.GRADE_S + 1)
check(#viagens == 2 and #viagens[2].jogadores == 2 and viagens[2].dif == "pesadelo", "desceram os dois com a dificuldade escolhida")
local _, cheia = Hud.telas()
check(cheia.Escuro.BackgroundTransparency < 0.1, "tudo escurece na descida")
limpo("no fim")

-- livro de hóspedes
SAIR(COLEGAS[1])

-- qualidade automática: o engasgo da chegada não conta; depois conta; sobrando desempenho, volta (duas vezes no máximo)
do
	local Q = Config.QUADROS
	local function roda(seg, fps) for _ = 1, math.ceil(seg * fps) do Estado.medir(1 / fps) end end
	local function nivel() local _, n = Estado.qualidade() return n end
	Estado.definir("qualidade", "auto")
	Estado._reiniciarMedida()
	local inicio = nivel()
	roda(Q.ESPERA - 1, 12)
	check(nivel() == inicio, "carregando a 12 quadros: continua em " .. inicio)
	roda(12, 12)
	local baixo = nivel()
	check(baixo ~= inicio, "engasgo de verdade: desce de " .. inicio .. " para " .. baixo)
	roda(Q.SUBIR + 6, 60)
	check(nivel() == inicio, "sobrou desempenho: volta para " .. inicio)
	roda(12, 12) roda(Q.SUBIR + 6, 60) roda(12, 12)
	local fim = nivel()
	roda(Q.SUBIR * 3, 60)
	check(nivel() == fim and fim ~= inicio, "depois de duas voltas fica onde está, sem piscar de nível")
	roda(30, 30)
	check(nivel() == fim, "30 quadros firmes não mexem na qualidade")
end
FIM()
