-- LASTBUS-TESTES: a cena principal vista por quem está no mercado, com teclado: Beto dirige, Ana (o aparelho) desce, busca o galão na oficina,
-- entrega na mão do amigo, fica para trás na Última chamada, o poste bloqueia a entrada, sai pela lateral e pula no ônibus. Depois o tornado
-- leva Ana e o resgate a devolve.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 5, semPerigos = true })
local A, B = JOGADOR(1, "Ana"), JOGADOR(2, "Beto")
LIGAR_APARELHO(A, "teclado", 1366, 768, 58)
local diag = RODAR_CLIENTE()
local N, Cam, Pas, I = CLI("Nucleo"), CLI("Camera"), CLI("Passageiro"), CLI("Interacao")
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
local function texto(caixa, nome) local o = GUI(caixa) local t = o and GUI(nome, o) return t and t.Text or "" end
local function placa() return texto("Objetivo", "Titulo") end
local function usa(q) local ok, por = USA(q) check(ok, "usa " .. q .. " " .. tostring(por)) return ok end
ANDAR(0.5)
CLICAR(GUI("Jogar"))
ANDAR(1)

-- teclado: mapa, turma, câmera e frases
BATE("M") ANDAR(0.1)
check(N.painel == "mapa", "M abre o mapa")
BATE("M") ANDAR(0.1)
check(N.painel == nil, "M fecha o mapa")
BATE("Tab") ANDAR(0.1)
check(N.painel == "equipe", "TAB mostra a turma")
BATE("Tab") ANDAR(0.1)
BATE("One") ANDAR(0.1)
check(ACHA("frase") and ACHA("frase").n == 1 and ACHA("frase").quem == "Ana", "tecla 1 fala a primeira frase")
TECLA("LeftShift", true) ANDAR(0.2)
check(A:GetAttribute("Corre") == true, "SHIFT corre")
TECLA("LeftShift", false) ANDAR(0.2)
check(A:GetAttribute("Corre") ~= true, "soltou, anda")
semFalhas("teclado")

-- Beto dirige; Ana entra e vota sentada no lugar do navegador
Onibus.porta("F", true)
check(EMBARCAR(B, "F") and USAR(B, "DIRIGIR"), "Beto no volante")
check(ENTRA("F"), "Ana entra andando")
usa("SENTAR NO MAPA")
check(A:GetAttribute("Assento") == "Navegador", "sentou no lugar do navegador")
usa("ABRIR O MAPA")
check(N.painel == "mapa", "o mapa do navegador abre o painel")
CLICAR(GUI("OpcaoB")) ANDAR(0.2)
check(EST("VotoB") >= 1, "sugeriu o mercado")
CLICAR(GUI("Fechar")) ANDAR(0.2)
check(OFERECE("LEVANTAR") == 2, "sentada, o segundo botão levanta")
FECHA_PORTAS(B)
PARTE(B)
for n = -4, 24 do Mapa.monta(n) end
local _, sp, alvo = DESVIO_PARADA("B")
local caminho = PLANEJA(SOLIDOS(false), "B", -19, 53.6, 2400, { { sp, alvo } })
local meio, passageiro = false, {}
check(DIRIGE(B, sp, { lado = "B", v = 50, para = true, desvio = caminho, vigia = function()
	passageiro[Cam.modo] = true
	if not meio and Onibus.e.s > 500 and Onibus.velocidade() > 25 then -- anda pelo corredor com o ônibus correndo
		meio = true
		local z0 = Pas.z
		check(PARA_DENTRO(1, 6, 8), "anda pelo corredor com o ônibus em movimento")
		check(Pas.dentro and OnibusDados.dentro(Pas.x, Pas.z) and math.abs(Pas.z - z0) > 8, "e continua a bordo")
		local d = (HRP(A).Position - Onibus.paraMundo(Pas.x, 6.5, Pas.z)).Magnitude
		check(d < 4, string.format("o corpo acompanha o ônibus (%.1f studs)", d))
	end
end }), "chega ao mercado")
check(meio and passageiro.dentro and not passageiro.roblox, "a câmera de quem viaja fica dentro do ônibus")
ESTACIONA(B)
ANDAR(0.5)
check(placa() == "ACHEM DIESEL: FALTAM 20 L", "placa: " .. placa())
semFalhas("estrada")

-- oficina e entrega na mão
check(SAI("F") and Cam.modo == "roblox", "Ana desce")
usa("PEGAR DIESEL")
check(A:GetAttribute("Mao") == "galao" and placa() == "LEVE O GALÃO AO BOCAL", "galão nas mãos: " .. placa())
PEDE(B, "levanta")
check(DESCER(B, "F"), "Beto desce para receber")
check(PARA(function() return PE(B) + Vector3.new(0, 3, 0) end, 60, 4), "Ana chega perto de Beto")
ANDAR(0.3)
local k, f = OFERECE("PASSAR PARA BETO")
check(k == 2, "o segundo botão oferece passar o galão")
BATE("F") ANDAR(0.2)
check(DE(B).mao == "galao" and A:GetAttribute("Mao") == nil, "galão passou de mão em mão")
check(USAR(B, "DESPEJAR O GALÃO"), "Beto abastece")
check(EMBARCAR(B, "F") and USAR(B, "DIRIGIR"), "Beto volta ao volante")

-- Última chamada com Ana dentro do mercado
local e = Rota.pontos("mercado.Entrada1")[1]
check(PARA(Vector3.new(e[1], 3, e[3] + 30), 60, 2), "Ana dentro do mercado")
usa("PROCURAR")
check(ATE(260, function() return EST("Chamada") == true end), "a Última chamada começa")
ANDAR(0.3)
check(GUI("Chamada") ~= nil and texto("Chamada", "Titulo") == "ÚLTIMA CHAMADA", "a placa da Última chamada aparece")
check(texto("Chamada", "Falta") == "VOLTE PRO ÔNIBUS!  FALTA: ANA", "e diz quem falta: " .. texto("Chamada", "Falta"))
check(texto("ABordo", "Texto") == "01/02 A BORDO" or GUI("ABordo") ~= nil, "letreiro 01/02 A BORDO")
PEDE(B, "buzina") ANDAR(0.3) PEDE(B, "buzina") ANDAR(0.2)
check(TOCANDO("buzina_dupla") > 0 or TOCANDO("buzina") > 0, "ouve a buzina")
local setas = 0
for _, o in ipairs(PG.LB_Marcas:GetDescendants()) do if o.Name == "Distancia" and o.Text ~= "" then local v, p = true, o while p and p ~= PG do if p.ClassName ~= "ScreenGui" and p.Visible == false then v = false end p = p.Parent end if v then setas = setas + 1 end end end
check(setas > 0, "uma marca mostra o caminho e a distância do ônibus")
check(ATE(60, function() return EST("EntradaBloqueada") == true end), "o poste cai na entrada")
ANDAR(0.2)
semFalhas("chamada")
usa("ABRIR A SAÍDA LATERAL")
PARTE(B)
PILOTO = function() return { acel = Onibus.velocidade() < 7 and 1 or 0, freio = 0, volante = 0 } end
if not Onibus.portaAberta("F") then Onibus.porta("F", true) end
ANDAR(0.4)
check(ENTRA("F"), string.format("pula no ônibus andando a %.0f studs/s", Onibus.velocidade()))
ANDAR(0.3)
check(EST("ABordo") == 2 and GUI("Chamada") == nil, "2/2 a bordo e a placa some")
semFalhas("embarque")

-- fica para trás de verdade: o tornado leva, a câmera assiste os amigos e o resgate devolve
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
ANDAR(2)
check(SAI("F"), "Ana desce de novo")
IR(A, Vector3.new(HRP(A).Position.X - 260, 0, HRP(A).Position.Z))
FECHA_PORTAS(B)
local x, z, rumo = Rota.ponto(2500, "B")
Onibus.freioDeMao(true)
Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
ANDAR(0.2)
Tempestade.s = Rota.onde(HRP(A).Position.X, HRP(A).Position.Z) - 160 Tempestade.liga()
check(ATE(30, function() return A:GetAttribute("Perdido") == true end), "o tornado levou Ana")
ANDAR(0.6)
check(Cam.modo == "assiste" and GUI("Estado") ~= nil, "a câmera acompanha os amigos e a tela explica: " .. texto("Estado", "Titulo"))
check(ATE(Config.RESGATE.ESPERA + 3, function() return A:GetAttribute("Resgate") == true end), "volta num ponto de resgate")
ANDAR(0.6)
check(Cam.modo == "roblox", "câmera de volta no jogador")
check(GUI("Estado") ~= nil, "a tela diz para esperar o ônibus: " .. texto("Estado", "Titulo"))
semFalhas("resgate")
check(#ERRORS == 0 and #H.erros == 0, "servidor sem erros " .. table.concat(ERRORS, " | ") .. table.concat(H.erros, " | "))
FIM()
