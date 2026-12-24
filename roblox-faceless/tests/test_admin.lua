-- FACELESS-ADMIN: o botão de susto dos admins, com servidor e cliente ligados. Quem pode, quem leva, as esperas; o que o aparelho de quem levou mostra
-- (o rosto sempre no meio da tela, nada do jogo muda) e o painel. O saguão está em test_admin_lobby.
dofile("tests/dupla.lua")
local Config, Textos, Regra = require(SHARED.Config), require(SHARED.Textos), require(SHARED.AdminRegra)
local C = Config.ADMIN
local function L(k, v) return Textos.t("pt", k, v) end

-- 1. a regra --------------------------------------------------------------------------------------------------------------
check(#C.IDS == 2 and Regra.eh(7901217110, C.IDS) and Regra.eh(7955189654, C.IDS) and not Regra.eh(501, C.IDS) and not Regra.eh(nil, C.IDS), "o dono e o amigo dele são admins; mais ninguém")
do
	local R, m = { IDS = { 1, 2 }, ESPERA = 1.5, ALVO = 8 }, Regra.nova()
	local gente = { 1, 2, 3, 4 }
	local l, por = Regra.pedir(m, 3, 4, gente, 0, R)
	check(l == nil and por == "admin", "quem não é admin não assusta ninguém")
	l = Regra.pedir(m, 1, 3, gente, 0, R)
	check(#l == 1 and l[1] == 3 and Regra.falta(m, 3, 2, R) == 6, "um só leva, e fica 8 s em paz")
	l, por = Regra.pedir(m, 1, 4, gente, 1, R)
	check(l == nil and por == "espera", "o mesmo admin espera entre um pedido e outro")
	l, por = Regra.pedir(m, 2, 3, gente, 1, R)
	check(l == nil and por == "espera", "outro admin também não repete na mesma pessoa")
	l = Regra.pedir(m, 2, "todos", gente, 1.2, R)
	check(#l == 2 and l[1] == 1 and l[2] == 4, "todos = todos menos quem pediu e quem acabou de levar")
	l, por = Regra.pedir(m, 1, 77, gente, 5, R)
	check(l == nil and por == "ninguem", "quem não está aqui não leva")
	Regra.desfazer(m, 3)
	l = Regra.pedir(m, 1, 3, gente, 5, R)
	check(l and l[1] == 3, "não chegou a levar: pode ser já")
	check(Regra.pedir(m, 1, 1, gente, 30, R)[1] == 1, "e o admin testa em si mesmo")
	Regra.sair(m, 3)
	check(m.alvo[3] == nil, "quem sai é esquecido")
end

dofile("tests/admin_ajuda.lua")

-- 2. a partida ----------------------------------------------------------------------------------------------------------
DUPLA.subir({ outros = 2 })
local Ana, Leo = COLEGAS[1], COLEGAS[2]
local Estado, Hud, Camera, Paineis, Fa, Entrada = CLI("Estado"), CLI("Hud"), CLI("CameraControle"), CLI("Paineis"), CLI("Fantasma"), CLI("Entrada")
check(EU:GetAttribute("Admin") == true and Ana:GetAttribute("Admin") == nil, "só o admin recebe a marca")
PEDIR(EU, "admin_susto", Ana.UserId)
check(CONTOU("fantasma") == 0 and ULTIMO("admin_nao", EU) and ULTIMO("admin_nao", EU).motivo == "filme", "na abertura não")
JOGAR(14)
check(ctx.partida.r.fase == "JOGANDO", "a partida começou (" .. ctx.partida.r.fase .. ")")
LIMPO("na partida")
PEDIR(Ana, "admin_susto", EU.UserId)
PEDIR(Ana, "admin_susto", "todos")
Ana:SetAttribute("Admin", true) -- mentira de um aparelho mexido
PEDIR(Ana, "admin_susto", EU.UserId)
check(CONTOU("fantasma") == 0 and CONTOU("admin_foi") == 0, "quem não é admin não consegue, nem com a marca falsa")
PEDIR(EU, "admin_susto", { 11 }) PEDIR(EU, "admin_susto", "x") PEDIR(EU, "admin_susto", 0 / 0) PEDIR(EU, "admin_susto")
check(CONTOU("fantasma") == 0, "pedido torto não faz nada")
JOGAR(2)
-- pelo painel, como no celular
local b = PG.Hud:FindFirstChild("Botao_susto")
check(b and b.Visible and b.Position.X.Offset + b.Size.X.Offset < PG.Hud.Botao_menu.Position.X.Offset, "o botão fica à esquerda do menu")
local vida, barulhos = ctx.partida.r.jogadores[Ana.UserId].estado, ctx.monstro and ctx.monstro.ouviu
FIRE(b.Activated)
JOGAR(0.2)
check(Paineis.qual() == "susto" and VEJO(L("adm_tit")) and VEJO("Colega1") and VEJO("Colega2") and not VEJO("Bia"), "o painel lista os outros")
local function botao(id) return PG.Paineis.susto.Lista:FindFirstChild("Pessoa_" .. id).Assustar.Botao end
FIRE(botao(Ana.UserId).Activated)
JOGAR(0.2)
check(CONTOU("fantasma", Ana) == 1 and CONTOU("fantasma") == 1 and VEJO(L("adm_foi", { quem = "Colega1" })), "um toque: só ela leva, e a faixa confirma")
check(VEJO("8 s") or VEJO("7 s"), "o botão dela conta os segundos")
local j = ctx.partida.r.jogadores[Ana.UserId]
check(j.estado == vida and j.protegidoAte > MOCK_TIME + 3, "ela não se fere e ele não a vê enquanto a tela está tomada")
PEDIR(Ana, "susto_visto", "mentira")
check(CONTOU("admin_visto") == 0, "resposta inventada não passa")
JOGAR(1.5)
FIRE(botao(Leo.UserId).Activated)
JOGAR(0.1)
PEDIR(Leo, "susto_visto", "ok")
JOGAR(0.1)
check(CONTOU("admin_visto", EU) == 1 and VEJO(L("adm_ok", { quem = "Colega2" })), "o aparelho dele respondeu: \"levou o susto\"")
PEDIR(Leo, "susto_visto", "ok")
check(CONTOU("admin_visto", EU) == 1, "uma resposta por susto")
JOGAR(1.6)
FIRE(botao(Leo.UserId).Activated)
JOGAR(0.1)
check(CONTOU("fantasma", Leo) == 1 and VEJO(L("adm_espera")), "de novo tão cedo, não")
JOGAR(8)
FIRE(PG.Paineis.susto.Todos.Botao.Activated)
JOGAR(0.1)
check(CONTOU("fantasma") == 4 and CONTOU("fantasma", EU) == 0 and VEJO(L("adm_foi_n", { n = 2 })), "todos: os dois, menos quem pediu")
PEDIR(Ana, "susto_visto", "ocupado")
JOGAR(0.1)
check(VEJO(L("adm_ocupado", { quem = "Colega1" })), "quem não podia é avisado ao admin")
JOGAR(1.6)
FIRE(botao(Ana.UserId).Activated)
JOGAR(0.1)
check(CONTOU("fantasma", Ana) == 3, "e pode ser tentado de novo logo")
SAIR(Leo)
JOGAR(0.1)
check(Paineis.qual() == "susto" and not VEJO("Colega2") and VEJO("Colega1"), "quem sai some da lista")
LIMPO("com o painel")
-- testar em mim: o susto inteiro no corredor
JOGAR(2)
FIRE(PG.Paineis.susto.Mim.Botao.Activated)
check(Paineis.qual() == nil and Fa.noAr() and CONTOU("fantasma", EU) == 1, "testar em mim fecha o painel e o susto vem")
check(ULTIMO("admin_visto", EU).id == EU.UserId and ULTIMO("admin_visto", EU).como == "ok", "o meu aparelho respondeu")
check(Fa.pular() == "ocupado", "um susto por vez")
LEVAR("no corredor")
for _, som in ipairs({ "lampada_quebra", "ele_respira_perto", "ele_estalo", "susto_forte", "ele_grito", "ele_abre", "susto_folego" }) do check(TOCOU(som) >= 1, "som: " .. som) end
-- tecla e controle
ENTRADA(true, "J")
check(Paineis.qual() == "susto", "tecla J abre")
ENTRADA(true, "J")
check(Paineis.qual() == nil, "e fecha")
ENTRADA(true, "DPadDown")
check(Paineis.qual() == "susto", "no controle, a seta para baixo")
ENTRADA(true, "ButtonB")
check(Paineis.qual() == nil, "e B fecha")
-- sustos reduzidos: só a luz se apaga
JOGAR(8)
Estado.config.reduzir = true
local gritos = TOCOU("ele_grito")
check(Fa.pular() == "reduzido", "reduzir sustos vale também aqui")
local pior = 0
for _ = 1, 150 do
	QUADRO(1 / 60)
	check(not Estado.tapado and CAM.CFrame.Position.Y > -5, "a câmera não sai do lugar")
	pior = math.max(pior, 1 - PG.Fantasma.Preto.BackgroundTransparency)
end
check(pior > 0.9 and pior < 0.97 and TOCOU("ele_grito") == gritos and not Fa.noAr() and not PG.Fantasma.Preto.Visible, "a tela escurece e volta, sem grito")
Estado.config.reduzir = false
-- respiração presa e filme: ocupado
Entrada.respirando = true
check(Fa.pular() == "ocupado", "prendendo a respiração não")
Entrada.respirando = false
Camera.cena(function() return CFrame.new(0, 5, 0) end)
check(Fa.pular() == "ocupado", "num filme não")
Camera.cena(nil)
JOGAR(0.6)
-- dentro de um armário
EU:SetAttribute("EscTipo", "armario")
JOGAR(0.5)
check(Fa.pular() == "ok", "escondido também leva")
LEVAR("escondido")
EU:SetAttribute("EscTipo", nil)
JOGAR(0.3)
FIM()
