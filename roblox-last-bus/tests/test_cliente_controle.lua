-- LASTBUS-TESTES: controle de videogame na televisão: menus com o direcional, dirige com gatilhos e analógico, câmbio manual, faróis, câmeras e
-- retrovisor; capota, cai, é levantado e carregado; o tornado destrói o ônibus, aparece a derrota e a viagem recomeça sozinha. No fim, troca de
-- aparelho e de qualidade sem parar o jogo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 13, semPerigos = true })
local A, B, C = JOGADOR(1, "Ana"), JOGADOR(2, "Beto"), JOGADOR(3, "Caio")
LIGAR_APARELHO(A, "controle", 1920, 1080, 58)
local diag = RODAR_CLIENTE()
local N, Cam, Pas, E = CLI("Nucleo"), CLI("Camera"), CLI("Passageiro"), CLI("Entrada")
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
local function texto(caixa, nome) local o = GUI(caixa) local t = o and GUI(nome, o) return t and t.Text or "" end
local function usa(q) local ok, por = USA(q) check(ok, "usa " .. q .. " " .. tostring(por)) return ok end
local function eixo(nome, x, z) FIRE(UIS.InputChanged, { KeyCode = Enum.KeyCode[nome], UserInputType = Enum.UserInputType.Gamepad1, Position = Vector3.new(x or 0, 0, z or 0) }, false) end
local function foco() return rawget(GUIS, "_p").SelectedObject end

-- menus com o controle
ANDAR(0.6)
check(foco() ~= nil and foco().Name == "Jogar", "a abertura já vem com o botão de embarcar marcado")
CLICAR(GUI("Jogar"))
ANDAR(1)
check(foco() == nil, "sem painel, nada fica marcado na tela")
BATE("DPadUp") ANDAR(0.2)
check(N.painel == "mapa" and foco() ~= nil, "seta para cima abre o mapa, com um botão marcado")
BATE("ButtonB") ANDAR(0.2)
check(N.painel == nil, "B fecha")
BATE("ButtonR1") ANDAR(0.2)
check(GUI("ListaFrases") ~= nil and GUI("Frase1") ~= nil, "RB abre as frases")
BATE("ButtonR1") ANDAR(0.1) BATE("DPadDown") ANDAR(0.1) BATE("DPadUp") ANDAR(0.1)
check(CLI("Hud").u.fraseSel == 2 and CLI("Camera").modo == "roblox", "RB e as setas andam pela lista sem mexer na câmera nem abrir o mapa")
EVENTOS = {}
BATE("ButtonX") ANDAR(0.1)
check(GUI("ListaFrases") == nil and ACHA("frase") and ACHA("frase").n == 2, "X manda a frase marcada: ACHEI DIESEL!")
BATE("ButtonR1") ANDAR(0.1) BATE("ButtonB") ANDAR(0.1)
check(GUI("ListaFrases") == nil, "B fecha sem mandar nada")
-- mochila pelo controle: seta esquerda escolhe, X usa, Y dá, B larga
for _, k in ipairs({ "agua", "comida" }) do J.da(DE(A), k) end
DE(A).e.sede = 20
IR(B, HRP(A).Position + Vector3.new(4, -3, 0))
ANDAR(0.3)
BATE("DPadLeft") ANDAR(0.15)
check(GUI("ItemMenu") ~= nil and texto("ItemUsar", "Texto") == "X  USAR", "seta esquerda abre o primeiro item: " .. texto("ItemUsar", "Texto"))
BATE("ButtonX") ANDAR(0.3)
check(DE(A).e.sede > 40 and GUI("ItemMenu") == nil, "X bebe a água")
BATE("DPadLeft") ANDAR(0.15) BATE("ButtonY") ANDAR(0.3)
check(B:GetAttribute("Moch") == "comida" and A:GetAttribute("Moch") == "", "Y dá a comida ao amigo do lado")
J.da(DE(A), "atadura") ANDAR(0.2)
BATE("DPadLeft") ANDAR(0.15) BATE("ButtonB") ANDAR(0.3)
check(A:GetAttribute("Moch") == "" and GUI("ItemMenu") == nil, "B larga a atadura")
J.da(DE(A), "atadura") ANDAR(0.2)
BATE("DPadLeft") ANDAR(8.4)
check(GUI("ItemMenu") == nil, "o menu do item fecha sozinho e devolve a tecla ao jogo")
semFalhas("menus")

-- ao volante
Onibus.porta("F", true) Onibus.porta("T", true)
check(ENTRA("F"), "entra andando com o analógico")
usa("DIRIGIR")
ANDAR(0.3)
check(N.dirigindo() and GUI("Pedal_acel") == nil and GUI("Painel") ~= nil, "no controle não aparecem pedais de toque")
check(EMBARCAR(B, "T") and EMBARCAR(C, "T"), "amigos a bordo")
BATE("ButtonX") ANDAR(0.1) BATE("DPadLeft") ANDAR(0.1)
check(not BUS("PortaF") and not BUS("PortaT"), "X e seta esquerda fecham as portas")
BATE("DPadUp") ANDAR(1.6)
check(BUS("Motor") == true, "seta para cima liga o motor")
BATE("DPadRight") ANDAR(0.1)
check(BUS("Farol") == true, "seta direita acende os faróis")
BATE("ButtonR3") ANDAR(0.1)
check(BUS("Limpador") == true, "R3 liga os limpadores")
BATE("ButtonY") ANDAR(0.1)
check(ACHA("buzina") ~= nil, "Y buzina")
BATE("ButtonA") ANDAR(0.1)
check(BUS("Freio") == false, "A solta o freio de mão")
eixo("ButtonR2", 0, 1) ANDAR(1.5)
check(E.acel == 1 and Onibus.velocidade() > 4, string.format("gatilho direito acelera: %.1f studs/s", Onibus.velocidade()))
local r0 = Onibus.chassi.CFrame.LookVector
eixo("Thumbstick1", 0.9) ANDAR(0.8)
check(E.volante > 0.6 and CLI("Direcao").volante > 0.1, "analógico vira o volante")
eixo("Thumbstick1", 0)
eixo("ButtonR2", 0, 0)
eixo("ButtonL2", 0, 1) ANDAR(1.2)
check(math.abs(Onibus.velocidade()) < 6, "gatilho esquerdo freia")
eixo("ButtonL2", 0, 0)
check((Onibus.chassi.CFrame.LookVector - r0).Magnitude > 0.01, "o ônibus virou")
-- câmeras
BATE("DPadDown") ANDAR(0.2)
check(Cam.modo == "cabine", "seta para baixo: câmera da cabine")
TECLA("ButtonL1", true) ANDAR(0.2)
check(Cam.modo == "retrovisor", "LB olha para trás")
TECLA("ButtonL1", false) ANDAR(0.2)
check(Cam.modo == "cabine", "soltou, volta")
BATE("DPadDown") ANDAR(0.2)
check(Cam.modo == "atras", "de novo: câmera de fora")
-- câmbio manual
BATE("ButtonL3") ANDAR(0.1)
check(BUS("Manual") == true, "L3: câmbio manual")
CLI("HudMotorista").ACOES.mais() ANDAR(0.1)
local m1 = BUS("Marcha")
CLI("HudMotorista").ACOES.menos() ANDAR(0.1)
check(m1 ~= BUS("Marcha"), "sobe e desce marcha: " .. tostring(m1) .. " -> " .. tostring(BUS("Marcha")))
BATE("ButtonL3") ANDAR(0.1)
check(BUS("Manual") == false, "volta ao automático")
semFalhas("volante")

-- na estrada, capota: todos saem, a câmera volta para o jogador
local function poe(s, lado)
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.freioDeMao(true)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
	Onibus.e.lado = lado
	ANDAR(0.3)
end
for n = 5, 24 do Mapa.monta(n) end
Onibus.e.maiorS = 200
poe(1000, "A")
Tempestade.s = -1000 Tempestade.liga()
ANDAR(0.5)
Onibus.tomba(1)
ANDAR(1.2)
check(BUS("Tombado") == 1 and Cam.modo == "roblox" and not Pas.dentro and not N.dirigindo(), "tombou: fora do ônibus, câmera no jogador")
check(texto("Objetivo", "Titulo") == "DESVIREM O ÔNIBUS", "a placa manda desvirar")
semFalhas("tombo")
local meio = Onibus.chassi.Position
IR(A, Vector3.new(meio.X, 0, meio.Z + 24)) IR(B, Vector3.new(meio.X, 0, meio.Z - 10)) IR(C, Vector3.new(meio.X + 4, 0, meio.Z - 10))
ANDAR(0.3)
for _, q in ipairs({ B, C }) do PEDE(q, "usar", PONTO(q, "EMPURRAR"):GetAttribute("Id")) end
usa("EMPURRAR O ÔNIBUS")
check(ATE(4, function() return BUS("Tombado") == 0 end), "os três desviram o ônibus")

-- cai: a tela explica e pede ajuda; um amigo levanta; cai de novo e é carregado para a maca
IR(A, Vector3.new(meio.X, 0, meio.Z + 24)) IR(C, Vector3.new(meio.X + 3, 0, meio.Z + 24))
ANDAR(3.5)
J.machuca(DE(A), 200)
ANDAR(0.4)
check(A:GetAttribute("Caido") == true and texto("Estado", "Titulo") == "VOCÊ CAIU" and GUI("Mochila") == nil, "caiu: a tela explica")
CLICAR(GUI("Pedir")) ANDAR(0.1)
check(ACHA("frase") and ACHA("frase").quem == "Ana" and ACHA("frase").n == 3, "PRECISO DE AJUDA! chega aos amigos")
check(USAR(C, "LEVANTAR ANA") and A:GetAttribute("Caido") == false, "Caio levanta Ana")
ANDAR(0.3)
check(GUI("Estado") == nil, "a tela volta ao normal")
ANDAR(3.5)
J.machuca(DE(A), 200)
ANDAR(0.4)
check(USAR(C, "CARREGAR ANA"), "Caio põe Ana nas costas")
ANDAR(0.3)
check(texto("Estado", "Titulo") == "ESTÃO TE LEVANDO", "a tela dela diz que está sendo levada")
if not Onibus.portaAberta("T") then Onibus.porta("T", true) end
IR(C, Onibus.paraMundo(9.2, 0, 3))
ANDAR(0.2)
check(EMBARCAR(C, "T"), "Caio embarca com ela")
ANDAR(0.3)
check(Pas.dentro and Cam.modo == "dentro", "embarcou carregada; a câmera entra junto")
check(USAR(C, "FAZER CURATIVO") and A:GetAttribute("Caido") == false, "curativo na maca")
ANDAR(0.3)
check(PARA_DENTRO(1, 0, 8), "de pé outra vez, anda pelo corredor")
semFalhas("socorro")

-- o tornado chega com todos dentro: efeitos de perto, ônibus destruído, derrota e recomeço
Onibus.e.casco = 60
Tempestade.s = Onibus.e.s - 90
local perto = { bordas = false, som = 0 }
check(ATE(80, function()
	if TOCANDO("tornado") > 0 then perto.som = perto.som + 1 end
	return EST("Fase") == "fim"
end), "o tornado destrói o ônibus")
check(perto.som > 0, "o rugido do tornado tocou")
ANDAR(5)
check(N.painel == "fim" and foco() ~= nil, "a derrota aparece com o botão marcado")
local titulo
for _, o in ipairs(PG.LB_Paineis:GetDescendants()) do if o.ClassName == "TextLabel" and o.Name == "Titulo" and not titulo then titulo = o.Text end end
check(titulo ~= nil and titulo ~= "CHEGARAM VIVOS!", "título da derrota: " .. tostring(titulo))
semFalhas("derrota")
ANDAR(Config.PARTIDA.FIM_TELA + 1)
check(EST("Fase") == "rodoviaria" and N.painel == nil and Cam.modo == "roblox", string.format("a viagem recomeça sozinha: %s, painel %s, câmera %s", EST("Fase"), tostring(N.painel), tostring(Cam.modo)))

-- troca de aparelho e de qualidade no meio do jogo
for _, q in ipairs({ { "toque", 667, 375 }, { "teclado", 1366, 768 }, { "toque", 873, 393 }, { "controle", 1920, 1080 } }) do
	APARELHO(q[1], q[2], q[3], 58)
	ANDAR(0.9)
	check(N.aparelho == q[1] and GUI("Objetivo") ~= nil and GUI("Radar") ~= nil, "interface refeita para " .. q[1] .. " " .. q[2])
end
for _, q in ipairs({ 1, 3, 2, "auto" }) do
	N.opcao("qualidade", q)
	ANDAR(0.5)
end
semFalhas("troca de aparelho")
check(#ERRORS == 0 and #H.erros == 0, "servidor sem erros " .. table.concat(ERRORS, " | ") .. table.concat(H.erros, " | "))
FIM()
