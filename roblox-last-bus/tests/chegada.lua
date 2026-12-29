-- LASTBUS-SALAS: a chegada de uma turma no servidor da viagem, vista pelo celular: a anfitriã já sentada no volante, a convidada em um banco, sem
-- abertura, com o quadro de profissões aberto uma vez, e dali até sair da rodoviária. test_cliente_turma_a = anfitriã, _b = convidada.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 7, semPerigos = true, teleporte = { esquece = function() end, aoFalhar = function() end, paraTerminal = function() return true end } })
local mala = { TeleportData = { v = 1, sala = 3, jogadores = CONVIDADA and { 2, 1 } or { 1, 2 } } }
BAGAGEM[1], BAGAGEM[2] = mala, mala
local ana = JOGADOR(1, "Ana")
LIGAR_APARELHO(ana, "toque", 800, 360, 58)
local diag = RODAR_CLIENTE()
local N, Cam = CLI("Nucleo"), CLI("Camera")
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
local function placa() local o = GUI("Objetivo") return o and GUI("Titulo", o).Text or "" end
local function clica(nome) local b = GUI(nome) check(b ~= nil, "botão " .. nome .. " na tela") if b then CLICAR(b) end ANDAR(0.35) end

ANDAR(0.6)
check(N.painel == nil and not N.escondido and Cam.cena == nil, "sem a tela de título: a turma já se juntou no terminal")
check(N.dentro() and DE(ana).assento ~= nil, "Ana já está dentro do ônibus, sentada: " .. tostring(DE(ana).assento))
check(N.dirigindo() == not CONVIDADA and (GUI("Pedal_acel") ~= nil) == not CONVIDADA, "a anfitriã no volante, com os pedais na tela; a convidada em um banco")
check(CLI("Corpos").poses(ana)[CONVIDADA and "sentado" or "motorista"] == 1, "com a pose de quem está sentada")
ANDAR(1.4)
check(N.painel == "profissoes", "o quadro de profissões abre sozinho enquanto a turma chega")
clica("mecanico")
clica("Pronto")
check(ana:GetAttribute("Prof") == "mecanico" and N.painel == nil, "escolheu e fechou")
ANDAR(3)
check(N.painel == nil, "e não abre de novo")
semFalhas("chegada")

local beto = JOGADOR(2, "Beto")
ANDAR(0.5)
check(DE(beto).bp ~= nil and EST("Total") == 2 and EST("ABordo") == 2, "Beto chega e também já está a bordo")
if not CONVIDADA then
	check(DE(beto).assento ~= "Motorista", "o volante continua com a Ana")
	check(placa() == "LIGUE O MOTOR", "o próximo passo na placa: " .. placa())
	clica("Bus_motor")
	ANDAR(1.2)
	clica("Bus_freio")
	check(BUS("Motor") == true and BUS("Freio") == false and placa() == "SAIAM PARA A AVENIDA", "pronta para sair: " .. placa())
	for _, porta in ipairs({ "PortaF", "PortaT" }) do if BUS(porta) then clica("Bus_p" .. porta:sub(2)) end end
else
	check(DE(beto).assento == "Motorista", "o Beto, que criou a sala, está no volante")
	PEDE(ana, "levanta")
	ANDAR(0.5)
	check(DE(ana).assento == nil and N.dentro(), "dá para levantar e andar pelo ônibus")
end
semFalhas("saída")
FIM()
