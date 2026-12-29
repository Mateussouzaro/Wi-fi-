-- LASTBUS-TESTES: a viagem inteira pelo celular, só com o direcional e os botões que aparecem na tela: escolhe a profissão, abre a porta, entra
-- andando, dirige, vota no caminho, liga o gerador, abastece, usa um item, foge, fecha o portão, vê o resultado e viaja de novo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 7 })
local A = JOGADOR(501, "Bia")
LIGAR_APARELHO(A, "toque", 873, 393, 58)
local diag = RODAR_CLIENTE()
local N, Cam, Pas = CLI("Nucleo"), CLI("Camera"), CLI("Passageiro")
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
local function placa() local o = GUI("Objetivo") return o and GUI("Titulo", o).Text or "" end
local function usa(texto) local ok, por = USA(texto) check(ok, "usa " .. texto .. " pelo botão da tela " .. tostring(por)) return ok end
local function aperta(nome)
	local b = GUI(nome)
	if check(b ~= nil, "botão " .. nome .. " está na tela") then CLICAR(b) ANDAR(0.25) end
end

-- abertura
ANDAR(1)
check(N.painel == "abertura" and N.escondido and Cam.cena ~= nil and GUI("Objetivo") == nil, "abre com a tela de título e a câmera da cena")
aperta("Jogar")
ANDAR(1.2)
check(N.painel == nil and not N.escondido and Cam.modo == "roblox" and placa() == "EMBARQUE NO ÔNIBUS", "jogar: câmera no jogador e objetivo na placa: " .. placa())
semFalhas("abertura")

-- profissão e embarque, andando
usa("ESCOLHER PROFISSÃO")
check(N.painel == "profissoes", "o quadro abre as profissões")
aperta("cozinheiro")
aperta("Pronto")
check(A:GetAttribute("Prof") == "cozinheiro" and N.painel == nil, "escolheu cozinheiro")
usa("ABRIR A PORTA")
local porta = BUS("PortaF") and "F" or "T"
check(ENTRA(porta) and Cam.modo == "dentro" and Pas.dentro, "entra andando pela porta aberta e a câmera vai junto")
check(math.abs(HRP(A).Position.Y - CLI("Nucleo").onibus().chassi.Position.Y) < 4, "o corpo está na altura do piso do ônibus")
usa("DIRIGIR")
ANDAR(0.4)
check(N.dirigindo() and GUI("Painel") ~= nil and GUI("Pedal_acel") ~= nil and GUI("Mochila") == nil, "no volante aparecem os pedais e o painel; a mochila sai da frente")
if BUS("PortaF") then aperta("Bus_portaF") end
if BUS("PortaT") then aperta("Bus_portaT") end
aperta("Bus_motor")
ANDAR(1.2)
check(BUS("Motor") == true and EST("Ativa") == true and TOCANDO("motor_lento") + TOCANDO("motor_giro") > 0, "motor ligado, com som, e a tempestade começou")
aperta("Bus_freio")
check(BUS("Freio") == false, "freio de mão solto")
semFalhas("partida")

-- pedais de verdade: o dedo no acelerador anda, no freio para
local function dedo(nome)
	local b = GUI(nome)
	local p, t, k = b.Position, b.Size, GUI("Painel").Parent:FindFirstChildOfClass("UIScale")
	return b, p, t, k
end
local v0 = Onibus.velocidade()
CLI("Entrada").toque.acel = true
ANDAR(1.5)
CLI("Entrada").toque.acel = false
check(Onibus.velocidade() > v0 + 3, string.format("acelerador anda: %.1f studs/s", Onibus.velocidade()))

-- estrada até o posto, com o voto no mapa
for n = -4, 24 do Mapa.monta(n) end
local _, sp, alvo = DESVIO_PARADA("A")
local caminho = PLANEJA(SOLIDOS(false), "A", Onibus.e.s, 53.6, 2400, { { sp, alvo } })
local viu, votou, modos, estrada = {}, false, {}, {}
check(DIRIGE(A, sp, { lado = "A", v = 48, para = true, desvio = caminho, vigia = function()
	viu[placa()], modos[Cam.modo] = true, true
	for n in pairs({ forro = 1, vento = 1, motor_giro = 1 }) do estrada[n] = math.max(estrada[n] or 0, TOCANDO(n)) end
	if not votou and placa() == "ESCOLHAM O CAMINHO" then
		votou = true
		aperta("AbrirMapa")
		check(N.painel == "mapa" and GUI("OpcaoA") ~= nil and GUI("OpcaoB") ~= nil, "o mapa mostra os dois caminhos")
		aperta("OpcaoA")
		check(EST("VotoA") == 1 and EST("VotoB") == 0, "votou no posto")
		aperta("Fechar")
	end
end }), "dirige até o posto")
check(votou and viu["SIGA A AVENIDA"] and viu["PAREM NO POSTO"] and viu["ESTACIONE NO POSTO"], "a placa acompanhou a estrada")
check(modos.atras and not modos.roblox, "dirigindo, a câmera segue o ônibus")
check(estrada.motor_giro > 0, "o motor ronca na estrada")
semFalhas("estrada")
aperta("Bus_freio")
aperta("Bus_portaF")
aperta("Bus_portaT")
aperta("Bus_motor")
check(Onibus.estacionado() and BUS("PortaF") and BUS("PortaT") and not BUS("Motor"), "estacionado, portas abertas, motor desligado")
aperta("Bus_sair")
check(not N.dirigindo() and OnibusDados.dentro(Pas.x, Pas.z), string.format("larga o volante e pisa no corredor (%.2f, %.2f)", Pas.x, Pas.z)) -- já ficou preso dentro do banco

-- posto
check(SAI("F") and Cam.modo == "roblox", "desce andando e a câmera volta para o jogador")
usa("LIGAR O GERADOR")
check(EST("Luz_posto") == true and TOCANDO("gerador") > 0, "o gerador liga, com som")
usa("SEGURAR O BICO")
check(EST("Litros") >= 20 and placa() == "TANQUE PRONTO. VOLTEM!", "abasteceu " .. EST("Litros") .. " L: " .. placa())
usa("PEGAR ÁGUA")
check((A:GetAttribute("Moch") or ""):find("agua") ~= nil, "a água foi para a mochila")
DE(A).e.sede = 30
ANDAR(0.2)
aperta("Vaga1")
check(GUI("ItemMenu") ~= nil, "tocar no item abre o que dá para fazer com ele")
aperta("ItemUsar")
check(DE(A).e.sede > 60 and not (A:GetAttribute("Moch") or ""):find("agua"), "bebeu pela mochila: sede " .. math.floor(DE(A).e.sede))
semFalhas("posto")

-- fuga
check(ENTRA("F"), "volta para o ônibus")
usa("DIRIGIR")
ANDAR(0.3)
for _, b in ipairs({ "Bus_portaF", "Bus_portaT", "Bus_motor" }) do aperta(b) end
ANDAR(1.2)
aperta("Bus_freio")
for n = 25, 42 do Mapa.monta(n) end
local solidos = SOLIDOS(false)
local c2 = PLANEJA(solidos, "A", Onibus.e.s, math.floor(alvo), 3930, {}) or PLANEJA(solidos, "A", Onibus.e.s, math.floor(alvo), 3930, { { sp, alvo } })
local perigos = 0
check(DIRIGE(A, 3930, { lado = "A", v = 50, desvio = function(s) return s > 3790 and c2(s) * math.max(0, (3870 - s) / 80) or c2(s) end, vigia = function()
	if GUI("Perigo") then perigos = perigos + 1 end
end }), "chega à boca do túnel")
check(perigos > 0, "a placa amarela avisou os perigos da estrada")
DIRIGE(A, 4066, { lado = "A", v = 25, para = true, desvio = 0, limite = 20 })
check(placa() == "FECHEM O PORTÃO", "dentro do túnel: " .. placa())
aperta("Bus_freio")
aperta("Bus_portaF")
aperta("Bus_sair")
check(SAI("F"), "desce no túnel")
usa("FECHAR O PORTÃO")
semFalhas("fuga")

-- fim e outra viagem
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS + 1)
check(EST("Fase") == "fim" and Cam.cena ~= nil and GUI("Objetivo") == nil, "o portão fecha e entra a cena do fim")
ANDAR(4)
check(N.painel == "fim" and GUI("DeNovo") ~= nil and GUI("AvisoDemo") ~= nil, "o resultado aparece, com o aviso de demonstração")
local _, titulo = nil, nil
for _, o in ipairs(PG.LB_Paineis:GetDescendants()) do if o.ClassName == "TextLabel" and o.Name == "Titulo" and not titulo then titulo = o.Text end end
check(titulo == "CHEGARAM VIVOS!", "título da vitória: " .. tostring(titulo))
aperta("DeNovo")
ANDAR(1.5)
check(EST("Fase") == "rodoviaria" and N.painel == nil and not N.escondido and Cam.cena == nil and Cam.modo == "roblox" and placa() == "EMBARQUE NO ÔNIBUS", "nova viagem na rodoviária: " .. placa())
check(not Pas.dentro and TOCANDO("motor_giro") == 0, "tudo zerado no aparelho")
ANDAR(2)
semFalhas("outra viagem")
check(#ERRORS == 0 and #H.erros == 0, "servidor sem erros " .. table.concat(ERRORS, " | ") .. table.concat(H.erros, " | "))
print(string.format("viagem em %.0f s, %d quadros no aparelho", AGORA, diag.quadros))
FIM()
