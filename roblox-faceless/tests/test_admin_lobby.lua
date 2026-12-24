-- FACELESS-ADMIN: o susto dos admins no saguão, com servidor e cliente ligados: o corpo dele só é carregado quando entra um admin, o botão aparece,
-- o susto cobre o menu e o hall e a câmera volta para onde estava, dentro e fora do elevador.
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local Textos, D = require(SHARED.Textos), require(SHARED.LobbyDados)
local function L(k, v) return Textos.t("pt", k, v) end
local RS = game:GetService("ReplicatedStorage")
local ADMINS = require(SHARED.Config).ADMIN
ADMINS.IDS = {}
rawset(game:GetService("SocialService"), "CanSendGameInviteAsync", function() return true end)
DUPLA.subir({ modo = "LOBBY", dados = D, z = 30, outros = 1, viagem = { paraPartida = function() return false, "x", "x" end, paraLobby = function() return true end } })
local Estado, Camera, Menus, Paineis, Fa = CLI("Estado"), CLI("CameraControle"), CLI("Menus"), CLI("Paineis"), CLI("Fantasma")
JOGAR(0.5)
check(PEDIDOS_DO_CORPO == 0 and RS.Moldes and not RS.Moldes:FindFirstChild("Monstro"), "sem admin no saguão, o corpo dele nem é pedido")
check(EU:GetAttribute("Admin") == nil and not PG.Hud:FindFirstChild("Botao_susto"), "e o botão não existe")
ENTRADA(true, "J")
check(Paineis.qual() == nil, "nem pela tecla")
check(Fa.pular() == "carregando", "sem o corpo: só o breu e o grito")
local claro = 0
for _ = 1, 240 do
	QUADRO(1 / 60)
	if Fa.noAr() and not Estado.tapado then claro = math.max(claro, 1 - PG.Fantasma.Preto.BackgroundTransparency) end
end
check(claro == 1 and TOCOU("ele_grito") == 1 and not Fa.noAr() and not CAM:FindFirstChild("Vazio"), "tela preta e grito, sem mexer na câmera")

-- entra um admin: é a Bia, que já estava aqui
ADMINS.IDS = { 501 }
check(ctx.admin.entrar(EU) and ctx.admin.entrar(EU), "a Bia é admin")
JOGAR(1.5)
check(PEDIDOS_DO_CORPO == 1 and RS.Moldes:FindFirstChild("Monstro"), "o corpo dele vem uma vez só")
check(PG.Hud:FindFirstChild("Botao_susto"), "o botão aparece quando a marca chega")
LIMPO("com um admin")
-- no menu de entrada, com a câmera passeando
check(Menus.principalAberto() and Camera.emCena(), "ainda no menu")
ENTRADA(true, "J")
check(Paineis.qual() == nil, "por cima do menu o painel não abre")
PEDIR(EU, "admin_susto", EU.UserId)
check(Fa.noAr(), "o susto pega também quem está no menu")
LEVAR("no menu")
check(Camera.emCena() and Menus.principalAberto() and PG.Menu.Enabled, "e o passeio da câmera continua atrás do menu")
Menus.fecharPrincipal()
Menus.aoEntrar()
JOGAR(8)
-- no hall
local q = PG.Hud.Botao_susto
check(q.Visible, "o botão fica à mão no hall")
FIRE(q.Activated)
JOGAR(0.1)
check(Paineis.qual() == "susto" and VEJO("Colega1"), "o painel abre no saguão")
Paineis.fechar("susto")
PEDIR(EU, "admin_susto", EU.UserId)
LEVAR("no hall")
-- na cabine do elevador
IR(EU, Vector3.new(D.ELEVADORES[2], 3, -5))
JOGAR(8)
check(PG.Sala.Cabine and PG.Sala.Enabled and not PG.Hud.Botao_susto.Visible, "no elevador o painel da cabine toma o lugar")
PEDIR(EU, "admin_susto", "todos")
check(CONTOU("fantasma", EU) == 2 and CONTOU("fantasma", COLEGAS[1]) == 1, "todos = os outros")
JOGAR(1.6)
PEDIR(EU, "admin_susto", EU.UserId)
LEVAR("na cabine")
check(PG.Sala.Enabled and VEJO(L("lb_sala", { a = 2 })), "e o painel da cabine está lá")
-- outro admin chega depois e outro sai
ADMINS.IDS = { 501, 700 }
local dono = NOVO_JOGADOR(700, "Dono")
JOGAR(0.2)
check(dono:GetAttribute("Admin") == true and PEDIDOS_DO_CORPO == 1, "o segundo admin é reconhecido ao entrar")
MOCK_TIME = MOCK_TIME + 8
PEDIR(dono, "admin_susto", COLEGAS[1].UserId)
check(ULTIMO("admin_foi", dono), "e também manda")
SAIR(dono)
PEDIR(COLEGAS[1], "susto_visto", "ok")
JOGAR(0.2)
check(CONTOU("admin_visto", dono) == 0, "quem saiu não recebe resposta")
LIMPO("no fim")
FIM()
