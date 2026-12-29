-- LASTBUS-PARTIDA: uma pessoa sozinha joga a primeira viagem inteira pelo posto, sem atalho de teste: embarca, dirige, liga o gerador,
-- abastece na bomba, come, conserta o motor, foge, fecha o portão, vê o resultado e joga de novo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 21 })
local A = JOGADOR(1, "Ana")
ANDAR(1)
check(EST("Solo") == true, "modo solo")
check(EST("Objetivo") == "EMBARQUE NO ÔNIBUS" and typeof(EST("Alvo")) == "Vector3", "objetivo com marcador: " .. tostring(EST("Objetivo")))
PEDE(A, "prof", "astronauta")
check(A:GetAttribute("Prof") == nil, "profissão inventada é recusada")
PEDE(A, "prof", "mecanico")
check(A:GetAttribute("Prof") == "mecanico" and ACHA("prof").prof == "mecanico", "escolhe a profissão")
USAR(A, "ESCOLHER PROFISSÃO")
check(ACHA("abre", A) and ACHA("abre", A).painel == "profissoes", "quadro abre o painel")
USAR(A, "BEBER ÁGUA")
check(DE(A).e.sede > 85, "bebedouro mata a sede: " .. DE(A).e.sede)

-- embarcar
check(not EMBARCAR(A, "F"), "porta fechada não deixa entrar")
check(Onibus.e.estoque.agua == Config.ONIBUS.ESTOQUE_INICIAL.agua and BUS("E_comida") == Config.ONIBUS.ESTOQUE_INICIAL.comida, "lanche de saída no estoque")
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
check(USAR(A, "ABRIR A PORTA"), "quem está a pé tem um botão para abrir a porta")
check(Onibus.portaAberta("F") and Onibus.chassi.UsoPortaForaF:GetAttribute("Ativo") == false and Onibus.chassi.UsoPortaForaT:GetAttribute("Ativo") == true, "abriu, e só o botão dessa porta some")
check(EMBARCAR(A, "F"), "abre e entra")
check(USAR(A, "FECHAR A PORTA") and not Onibus.portaAberta("F") and USAR(A, "ABRIR A PORTA") and Onibus.portaAberta("F"), "de dentro também fecha e abre")
check(A:GetAttribute("ABordo") == true and typeof(A:GetAttribute("BP")) == "Vector3" and EST("ABordo") ~= nil, "servidor sabe quem está a bordo")
check(Onibus.modelo.Passageiros:FindFirstChild("JuntaPassageiro") ~= nil and HRP(A).Massless == true, "corpo preso à carroceria, sem peso")
ANDAR(0.4)
check(EST("ABordo") == 1 and EST("Objetivo") == "EMBARQUE NO ÔNIBUS", "falta o motorista")
check(USAR(A, "DIRIGIR") and Onibus.motorista == A, "pega o volante")
ANDAR(0.4)
check(EST("Objetivo") == "LIGUE O MOTOR", "obj ligar: " .. EST("Objetivo"))
check(EST("Ativa") == false, "o tornado ainda não anda")
PEDE(A, "porta", "F")
PARTE(A)
ANDAR(0.4)
check(BUS("Motor") and EST("Ativa") == true and ACHA("sirene"), "ligou o motor: a sirene toca e ele começa a vir")
local litros0 = BUS("Diesel")
check(litros0 >= 20 and litros0 <= 22, "tanque de saída: " .. litros0)

-- viagem até o posto (com os perigos ligados)
for n = -4, 24 do Mapa.monta(n) end
local solidos = SOLIDOS(false)
local _, sp, alvo = DESVIO_PARADA("A")
local caminho = PLANEJA(solidos, "A", -19, 53.6, 2400, { { sp, alvo } })
local viu = {}
check(DIRIGE(A, sp, { lado = "A", v = 48, para = true, desvio = caminho, vigia = function() viu[EST("Objetivo")] = true end }), "chega ao posto")
check(EST("Fase") == "viagem" and viu["SIGA A AVENIDA"] and viu["ESCOLHAM O CAMINHO"] and viu["PAREM NO POSTO"], "objetivos na ordem da estrada")
check(BUS("Diesel") < litros0 - 14, "gastou diesel: " .. BUS("Diesel"))
check(ACHA("perigo") ~= nil and ACHA("perigo").dica ~= nil, "os perigos avisam antes: " .. tostring(ACHA("perigo") and ACHA("perigo").titulo))
ESTACIONA(A)
ANDAR(0.6)
check(Onibus.estacionado() and Onibus.portaAberta("F") and EST("Objetivo") == "ACHEM DIESEL: FALTAM 20 L", "obj diesel: " .. EST("Objetivo"))

-- posto: sem energia a bomba não funciona
PEDE(A, "levanta")
check(Onibus.motorista == nil, "largou o volante")
check(DESCER(A, "F"), "desce pela frente")
check(A:GetAttribute("ABordo") == false and HRP(A).Massless == false, "corpo solto de novo")
USAR(A, "SEGURAR O BICO")
check(ACHA("aviso", A).texto == "SEM ENERGIA: LIGUE O GERADOR", "bomba sem luz explica o que fazer")
local t0 = AGORA
check(USAR(A, "LIGAR O GERADOR"), "liga o gerador")
check(EST("Luz_posto") == true and ACHA("energia") and AGORA - t0 > 4 and AGORA - t0 < 6, string.format("a luz do posto volta depois de segurar %.1f s", AGORA - t0))
check(USAR(A, "SEGURAR O BICO"), "abastece")
check(EST("Litros") >= 20 and ACHA("abastecido") and ACHA("abastecido").km >= 5, "abasteceu: " .. EST("Litros") .. " L, dá para " .. ACHA("abastecido").km .. " km")
check(DE(A).stats.litros >= 20, "conta de litros")
ANDAR(0.3)
check(EST("Objetivo") == "TANQUE PRONTO. VOLTEM!", "obj volta: " .. EST("Objetivo"))

-- itens: pega, enche a mochila, usa
local pegou = 0
for _ = 1, 8 do
	local o = PONTO(A, "PEGAR ÁGUA") or PONTO(A, "PEGAR COMIDA") or PONTO(A, "PEGAR SUCATA")
	if not o then break end
	if USAR(A, o:GetAttribute("Texto")) then pegou = pegou + 1 end
end
check(#DE(A).mochila >= 1 and #DE(A).mochila <= 4, "mochila com " .. #DE(A).mochila .. " itens")
DE(A).e.sede, DE(A).e.fome = 20, 20
for _, k in ipairs({ "agua", "comida" }) do
	if not J.tem(DE(A), k) then J.da(DE(A), k) end
	PEDE(A, "usa", k)
end
check(DE(A).e.sede > 60 and DE(A).e.fome > 55, "comer e beber funcionam")
-- motor: remendo por fora
Onibus.e.saudeMotor = 40
ANDAR(0.3)
check(USAR(A, "REVISAR O MOTOR") and Onibus.e.saudeMotor > 60, "conserta o motor: " .. Onibus.e.saudeMotor)

-- fuga
IR(A, Onibus.paraMundo(9.2, 0, -18.4))
check(EMBARCAR(A, "F") and USAR(A, "DIRIGIR"), "volta ao volante")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.3)
check(EST("Objetivo") == "PÉ NA ESTRADA" or EST("Objetivo") == "FUJAM PARA O ABRIGO", "obj fuga: " .. EST("Objetivo"))
for n = 25, 42 do Mapa.monta(n) end
local c2 = PLANEJA(SOLIDOS(false), "A", Onibus.e.s, math.floor(alvo), 3930, {})
if not c2 then c2 = PLANEJA(SOLIDOS(false), "A", Onibus.e.s, math.floor(alvo), 3930, { { sp, alvo } }) end
check(DIRIGE(A, 3930, { lado = "A", v = 50, desvio = function(s) return s > 3790 and c2(s) * math.max(0, (3870 - s) / 80) or c2(s) end }), "chega à boca do túnel")
check(QUANTOS("perigo") >= 4, "perigos no caminho: " .. QUANTOS("perigo"))
DIRIGE(A, 4066, { lado = "A", v = 25, para = true, desvio = 0, limite = 20 })
PEDE(A, "freio", true)
ANDAR(0.6)
check(EST("Fase") == "abrigo" and EST("Objetivo") == "FECHEM O PORTÃO", "dentro do túnel: " .. EST("Objetivo"))
PEDE(A, "porta", "F")
check(DESCER(A, "F"), "desce no túnel")
check(USAR(A, "FECHAR O PORTÃO"), "puxa a alavanca")
check(EST("Portao") == "fechando" and ACHA("portao"), "portão fechando")
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS + 0.6)
check(EST("Portao") == "fechado" and EST("Fase") == "fim", "vitória")
local fim = ACHA("fim")
check(fim and fim.venceu == true and fim.motivo == "vitoria" and #fim.jogadores == 1 and fim.jogadores[1].titulo ~= nil and fim.jogadores[1].xp > 200, "resultado com título e experiência")
print(string.format("resultado: km %.1f em %d s, %s, %d XP, casco %.0f, perigos %d", fim.km, fim.tempo, fim.jogadores[1].titulo, fim.jogadores[1].xp, Onibus.e.casco, QUANTOS("perigo")))
check(fim.km >= 9.5 and fim.tempo > 90, "quilômetros e tempo")
check(A:GetAttribute("XP") >= fim.jogadores[1].xp and A:GetAttribute("Chegadas") == 1, "experiência somada no jogador")

-- de novo
PEDE(A, "denovo")
ANDAR(1)
check(EST("Fase") == "rodoviaria" and EST("Litros") == 0 and EST("Portao") == "aberto" and BUS("Diesel") == Config.ONIBUS.DIESEL_INICIAL, "tudo zerado")
check(A:GetAttribute("ABordo") == false and #DE(A).mochila == 0 and A:GetAttribute("Prof") == "mecanico", "jogador zerado, profissão guardada")
check((PE(A) - Vector3.new(-30, 1, 88)).Magnitude < 45, "de volta à plataforma")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
