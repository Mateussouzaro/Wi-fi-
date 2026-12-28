-- LASTBUS-PARTIDA: ônibus cheio (12 pessoas): bancos, dois pegando o mesmo item, motorista que sai do servidor, quem chega no meio da
-- viagem, vários trabalhando ao mesmo tempo, gente carregando peso, votos e "de novo" do grupo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 9, semPerigos = true })
Tempestade.passo = function() end
local P = {}
for i = 1, 12 do P[i] = JOGADOR(i, "J" .. i) end
ANDAR(0.5)
check(EST("Total") == 12 and EST("Solo") == false, "doze na rodoviária")
local ocupa = {}
for i = 1, 12 do
	local p = PE(P[i])
	local k = math.floor(p.X) .. "," .. math.floor(p.Z)
	check(not ocupa[k], "cada um nasce num lugar: " .. k)
	ocupa[k] = true
end

-- dois pegam o mesmo item no mesmo instante: só um fica com ele
local o = PONTO(P[1], "PEGAR ")
local pos = MUNDO(o)
IR(P[1], Vector3.new(pos.X + 1, 0, pos.Z)) IR(P[2], Vector3.new(pos.X - 1, 0, pos.Z))
ANDAR(0.2)
local id = o:GetAttribute("Id")
local soltos0 = 0
for _ in pairs(Lugares.solto()) do soltos0 = soltos0 + 1 end
PEDE(P[1], "usar", id) PEDE(P[2], "usar", id) PEDE(P[1], "usar", id)
local soltos1 = 0
for _ in pairs(Lugares.solto()) do soltos1 = soltos1 + 1 end
check(#DE(P[1]).mochila + #DE(P[2]).mochila == 1 and soltos1 == soltos0 - 1, "item não se duplica")

-- todos embarcam e sentam
IR(P[1], Onibus.paraMundo(8.4, 0, -18.4))
PEDE(P[1], "porta", "F") ANDAR(1.1)
PEDE(P[1], "porta", "T")
if not Onibus.portaAberta("T") then IR(P[1], Onibus.paraMundo(8.4, 0, 3)) PEDE(P[1], "porta", "T") end
for i = 1, 12 do check(EMBARCAR(P[i], i % 2 == 0 and "F" or "T"), "embarca J" .. i) end
ANDAR(0.4)
check(EST("ABordo") == 12 and EST("Faltam") == "", "12/12")
check(USAR(P[1], "DIRIGIR"), "J1 dirige")
PEDE(P[2], "senta", "Motorista")
check(Onibus.motorista == P[1] and DE(P[2]).assento ~= "Motorista", "só um motorista")
local sentados = 0
for i = 2, 12 do
	PEDE(P[i], "senta", OnibusDados.ORDEM_ASSENTOS[i - 1])
	if DE(P[i]).assento then sentados = sentados + 1 end
end
check(sentados == 11, "todo mundo tem banco: " .. sentados)
PEDE(P[3], "senta", DE(P[4]).assento)
check(DE(P[3]).assento ~= DE(P[4]).assento, "banco ocupado não se divide")
FECHA_PORTAS(P[1])
PARTE(P[1])
DIRIGE(P[1], 400, { v = 45, lado = "A", desvio = 9 })
check(EST("Fase") == "viagem", "viagem começou")

-- motorista sai do servidor em plena estrada
DESCONECTA(P[1])
check(Onibus.motorista == nil and J.quantos() == 11, "motorista saiu: o volante fica livre")
ANDAR(4)
check(math.abs(Onibus.velocidade()) < 1 and BUS("Freio") == true, "o ônibus para sozinho")
PEDE(P[2], "levanta")
check(USAR(P[2], "DIRIGIR") and Onibus.motorista == P[2], "outro assume")
PARTE(P[2])
-- quem chega agora acorda no banco de trás
local N = JOGADOR(50, "Nina")
ANDAR(0.4)
check(N:GetAttribute("ABordo") == true and DE(N).bp ~= nil and ACHA("legenda", N) ~= nil and ACHA("entrou") ~= nil, "quem entra no meio aparece a bordo")
check(EST("Total") == 12, "conta de novo com 12")
DIRIGE(P[2], 560, { v = 45, lado = "A", desvio = 9, para = true })
ESTACIONA(P[2])

-- todo mundo trabalhando ao mesmo tempo
Onibus.e.saudeMotor, Onibus.e.casco, Onibus.e.bateria = 30, 50, 40
Onibus.e.pneus.TD, Onibus.e.pneus.FD = 0, 0
DE(P[5]).e.vida = 30
J.publica(DE(P[5]))
for _ = 1, 3 do Onibus.guarda("sucata") end
Onibus.guarda("comida")
ANDAR(0.4)
check(BUS("PTD") == 0 and PONTO(P[3], "TROCAR O PNEU") ~= nil, "pneu furado abre o conserto")
for _, i in ipairs({ 3, 4, 5, 6, 7, 8 }) do if DE(P[i]).assento then PEDE(P[i], "levanta") end end
DESCER(P[3], "T") DESCER(P[4], "T") DESCER(P[6], "F")
PEDE(P[3], "prof", "medico") -- fora do ônibus não troca
check(DE(P[3]).prof == nil, "troca de profissão só dentro do ônibus")
local function comeca(plr, texto)
	local q = PONTO(plr, texto)
	if not q then return nil end
	local p = MUNDO(q)
	if DE(plr).bp then
		local l = Onibus.paraLocal(p)
		ANDA_DENTRO(plr, OnibusDados.maisPerto(l.X, l.Z))
	else
		IR(plr, Vector3.new(p.X, 0, p.Z))
		ANDAR(0.2)
	end
	PEDE(plr, "usar", q:GetAttribute("Id"))
	return Interacoes.usandoAgora(plr) ~= nil
end
PEDE(P[8], "prof", "cozinheiro")
check(comeca(P[7], "RELIGAR O QUADRO"), "J7 no quadro elétrico")
check(comeca(P[8], "COZINHAR"), "J8 na cozinha")
check(comeca(P[5], "FAZER CURATIVO"), "J5 na enfermaria")
check(comeca(P[3], "TROCAR O PNEU"), "J3 no pneu")
check(comeca(P[4], "REVISAR O MOTOR"), "J4 no motor")
check(comeca(P[6], "REMENDAR A LATARIA"), "J6 na lataria")
check(P[3]:GetAttribute("Fazendo") == "pneu" and P[4]:GetAttribute("FazTempo") > 0, "barra de progresso para cada um")
ANDAR(10)
check(Onibus.e.bateria > 60 and Onibus.e.casco > 80 and Onibus.e.saudeMotor > 60, string.format("bateria %.0f casco %.0f motor %.0f", Onibus.e.bateria, Onibus.e.casco, Onibus.e.saudeMotor))
check(math.max(Onibus.e.pneus.TD, Onibus.e.pneus.FD) >= 50, "um pneu remendado")
check(DE(P[5]).e.vida > 70 and BUS("Curativos") == Config.ONIBUS.CURATIVOS_INICIAL - 1, "curado na enfermaria: " .. DE(P[5]).e.vida)
check(BUS("Pratos") == 6, "cozinheiro rende o dobro: " .. tostring(BUS("Pratos")))
ANDAR(0.3)
DE(P[9]).e.fome = 10
PEDE(P[9], "levanta")
check(USAR(P[9], "COMER UM PRATO") and DE(P[9]).e.fome > 50 and BUS("Pratos") == 5, "come um prato")
-- interromper: largou o botão, não conclui
Onibus.e.bateria = 40
ANDAR(0.3)
comeca(P[7], "RELIGAR O QUADRO")
ANDAR(1)
PEDE(P[7], "solta")
ANDAR(8)
check(Onibus.e.bateria < 45 and P[7]:GetAttribute("Fazendo") == nil, "soltou no meio: nada acontece")

-- fim: metade quer de novo, falta gente; todos querem -> recomeça antes do tempo
Partida.termina("todos")
ANDAR(0.4)
check(EST("Fase") == "fim" and ACHA("fim").venceu == false and #ACHA("fim").jogadores == 12, "resultado do grupo")
local t = {}
for _, q in ipairs(ACHA("fim").jogadores) do t[q.titulo] = (t[q.titulo] or 0) + 1 end
local repetido = 0
for _, n in pairs(t) do repetido = math.max(repetido, n) end
check(repetido <= 3, "títulos variados: o mais repetido saiu " .. repetido .. " vezes")
for i = 2, 7 do PEDE(P[i], "denovo") end
ANDAR(1)
check(EST("DeNovo") == 6 and EST("Fase") == "fim", "6 de 12 querem de novo")
for i = 8, 12 do PEDE(P[i], "denovo") end
PEDE(N, "denovo")
ANDAR(0.6)
check(EST("Fase") == "rodoviaria" and EST("ABordo") == 0, "todos prontos: recomeça com o mesmo grupo")
local n = 0
for _, m in ipairs(workspace:GetChildren()) do if m.Name == "Onibus" then n = n + 1 end end
check(n == 1 and #Onibus.modelo.Passageiros:GetChildren() == 0, "um ônibus só, vazio")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
