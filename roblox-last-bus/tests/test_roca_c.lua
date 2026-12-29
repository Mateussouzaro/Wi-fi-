-- LASTBUS-ROCA: trocar para a viagem longa na rodoviária traz a tarefa do radiador; e quem vai embora sem pôr água: o motor ferve, o ônibus anda menos (mas anda), e cada garrafa ou balde alivia.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 8, destino = "curta", semPerigos = true })
local C = Config.RADIADOR
local A = JOGADOR(1, "Ana")
ANDAR(1)
PEDE(A, "destino", "longa") -- decidiram na rodoviária: a tarefa da roça tem que vir junto
ANDAR(0.3)
check(EST("Destino") == "longa" and ACHA("destino") and ACHA("destino").km > 20, "trocou o destino na rodoviária")
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
local function POE(s, lado)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end -- parado até alguém dirigir
	Onibus.e.lado = lado
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
	for r in pairs(Onibus.e.pneus) do Onibus.e.pneus[r] = 90 end
	PEDE(A, "freio", false)
	ANDAR(0.3)
end
local s0 = Rota.regioes[2].ini + C.DEPOIS
POE(s0 + 100, "A") -- a mangueira solta
ANDAR(0.5)
check(EST("Tarefa") == "radiador" and BUS("Ferve") == 0, "a mangueira soltou: " .. tostring(EST("Tarefa")))
Onibus.e.maiorS = s0 + 1300
Onibus.e.diesel = 60
POE(8060, "A")
ANDAR(0.5)
local tudo = math.floor(100 * C.PERDE_VMAX + 0.5)
check(BUS("Radiador") == 0 and BUS("Ferve") == tudo, "foi embora sem água: radiador " .. BUS("Radiador") .. ", ferve " .. BUS("Ferve"))
check(EST("Pendente") == false and EST("Tarefa") == "radiador", "a parada já passou, mas a água continua faltando na tela")
DIRIGE(A, 8420, { lado = "A", v = 62 })
local seco = Onibus.velocidade()
check(seco < Config.ONIBUS.VMAX * (1 - C.PERDE_VMAX) + 1 and seco > 25, string.format("anda menos, mas anda: %.0f", seco))
PEDE(A, "freio", true)
ANDAR(40)
check(BUS("Temp") > Config.ONIBUS.TEMP_NORMAL + 12, "o painel mostra o motor quente: " .. BUS("Temp"))
if not Onibus.portaAberta("F") then PEDE(A, "porta", "F") end
check(DESCER(A, "F"), "desce na estrada")
J.da(DE(A), "agua")
check(USAR(A, "DESPEJAR NO RADIADOR"), "despeja uma garrafa")
ANDAR(0.3)
check(EST("TarefaFeito") == C.GARRAFA, "uma garrafa conta " .. EST("TarefaFeito") .. " L")
check(BUS("Ferve") < tudo and not J.tem(DE(A), "agua"), "e o motor já alivia: " .. BUS("Ferve"))
for _ = 1, 3 do
	J.da(DE(A), "balde")
	USAR(A, "DESPEJAR NO RADIADOR")
end
ANDAR(0.3)
check(BUS("Ferve") == 0 and BUS("Radiador") == 100 and PONTO(A, "DESPEJAR NO RADIADOR") == nil and ACHA("tarefaFeita") ~= nil, "cheio: o botão some e o motor volta ao normal")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
