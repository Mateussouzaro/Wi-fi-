-- LASTBUS-ROCA: a viagem longa pela COOPERATIVA e os perigos do campo no servidor: boiada (buzina, freio, batida), poeirão (farol), tornado menor,
-- registro da torre, mangueira, bomba com luz, caminhão, e quem vai embora sem água com o motor fervendo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 8, destino = "longa" })
local Viagem, BoiadaRegra = require(SHARED.Viagem), require(SHARED.BoiadaRegra)
local C, W = Config.RADIADOR, Config.TORNADINHO
local A = JOGADOR(1, "Ana")
ANDAR(1)
for i = #Perigos.lista(), 1, -1 do table.remove(Perigos.lista(), i) end -- os sorteados ficam de fora: aqui cada um entra na sua vez
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
local function POE(s, lado, desvio)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end -- parado até alguém dirigir
	Onibus.e.lado = lado
	for r in pairs(Onibus.e.pneus) do Onibus.e.pneus[r] = 90 end -- o salto conta como estrada rodada e pode furar um pneu
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	PEDE(A, "freio", false)
	ANDAR(0.3)
end
local function LIMPA() for i = #EVENTOS, 1, -1 do EVENTOS[i] = nil end end

-- boiada: três lugares no mapa, dois por viagem; no trecho da bifurcação os dois braços têm a deles
local lugares = {}
for _, h in ipairs(Perigos.bois()) do lugares[string.sub(h.nome, 1, 1)] = true end
local quantos = 0
for _ in pairs(lugares) do quantos = quantos + 1 end
check(quantos == Config.BOIADA.POR_VIAGEM, "boiada em " .. quantos .. " dos lugares marcados")
local h
for _, b in ipairs(Perigos.bois()) do if b.braco == "T" then h = b end end
check(h ~= nil and EST("Boi_" .. h.nome) ~= nil, "os aparelhos sabem onde ela está")

-- com a buzina ninguém se machuca
POE(h.s - 420, "A")
LIMPA()
local casco = Onibus.e.casco
local buzinou = false
DIRIGE(A, h.s + 140, { lado = "A", v = 40, vigia = function()
	if h.te > 0 and not buzinou and MOCK_TIME > h.te + 0.5 then -- buzina assim que o aviso aparece, ainda de longe
		buzinou = true
		PEDE(A, "buzina")
	end
end })
check(ACHA("perigo") and ACHA("perigo").tipo == "boiada" and ACHA("perigo").dica == "Buzine para abrir caminho", "avisa antes de chegar")
check(buzinou and h.tb > 0 and Onibus.e.casco == casco and QUANTOS("boi") == 0, "buzinou: a boiada abre e o ônibus passa inteiro")

-- sem buzina e sem freio, bate; e a mesma batida não conta duas vezes
h.te, h.tb, h.fora = 0, 0, {}
Perigos.publicaBoiada(h)
POE(h.s - 420, "A")
LIMPA()
DIRIGE(A, h.s + 140, { lado = "A", v = 58 })
check(QUANTOS("boi") >= 1 and Onibus.e.casco < casco, "sem buzina, bate: " .. QUANTOS("boi") .. " vez(es), casco " .. math.floor(Onibus.e.casco))
check(Onibus.e.casco >= casco - Config.BOIADA.DANO * BoiadaRegra.quantos(h.n), "cada boi só bate uma vez")

-- parado, espera eles passarem
h.te, h.tb, h.fora = 0, 0, {}
Perigos.publicaBoiada(h)
POE(h.s - 420, "A")
LIMPA()
casco = Onibus.e.casco
DIRIGE(A, h.s - 60, { lado = "A", v = 40, para = true })
local esperou = 0
while BoiadaRegra.naPista(h, MOCK_TIME, 20) and esperou < 60 do
	ANDAR(1)
	esperou = esperou + 1
end
DIRIGE(A, h.s + 140, { lado = "A", v = 40 })
check(h.te > 0 and QUANTOS("boi") == 0 and Onibus.e.casco == casco and esperou < 25, "quem para e espera também passa inteiro (" .. esperou .. " s)")

-- poeirão: devagar e de farol aceso não acontece nada
POE(5200, "A")
Onibus.modelo:SetAttribute("Farol", true)
Perigos.dispara({ tipo = "poeirao", lado = 1, s = Onibus.e.s }, 0.5)
check(EST("PoeiraAte") - EST("PoeiraDe") == Config.POEIRAO.DUR and ACHA("perigo").tipo == "poeirao", "a poeira tem hora para começar e acabar")
casco = Onibus.e.casco
DIRIGE(A, 5660, { lado = "A", v = 48 })
check(Onibus.e.casco == casco, "farol aceso a 48: nada")
POE(5200, "A")
Onibus.modelo:SetAttribute("Farol", false)
Perigos.dispara({ tipo = "poeirao", lado = 1, s = Onibus.e.s }, 0.5)
DIRIGE(A, 5660, { lado = "A", v = 48 })
check(Onibus.e.casco < casco, "sem farol na mesma velocidade: o ônibus se machuca (" .. string.format("%.1f", casco - Onibus.e.casco) .. ")")

-- tornado menor: atravessa na frente; quem espera passa, quem corre leva
POE(5880, "A")
LIMPA()
casco = Onibus.e.casco
check(Perigos.dispara({ tipo = "tornadinho", lado = 1, s = Onibus.e.s }, 3), "aparece na frente do ônibus")
local ev = ACHA("perigo")
check(ev.tipo == "tornadinho" and math.abs(ev.s - Onibus.e.s - W.NA_FRENTE) < 40 and ev.te > MOCK_TIME, "e o aviso diz onde e quando")
ANDAR(4)
local p1 = Perigos.tornadinho()
ANDAR(2)
local p2 = Perigos.tornadinho()
check(p1 and p2 and math.abs((p2 - p1).Magnitude - 2 * W.VEL) < 30, "anda de verdade: " .. string.format("%.0f studs em 2 s", (p2 - p1).Magnitude))
ANDAR(8)
check(Perigos.tornadinho() == nil and Onibus.e.casco == casco, "acaba sozinho, e quem ficou parado não sofreu nada")
Perigos.dispara({ tipo = "tornadinho", lado = -1, s = Onibus.e.s }, 0.2)
local onde = Rota.ponto(ACHA("perigo").s, "A")
ANDAR(W.ALCANCE / W.VEL - 0.5)
POE(ACHA("perigo").s - 6, "A")
ANDAR(1.2)
check(Onibus.e.casco < casco and (BUS("Rajada") or 0) ~= 0, "no meio dele o ônibus sofre e é empurrado: " .. string.format("%.1f", casco - Onibus.e.casco))
ANDAR(12)
local parada = Rota.paradas[2]
POE(parada.ini - W.NA_FRENTE, "A")
check(Perigos.dispara({ tipo = "tornadinho", lado = 1, s = Onibus.e.s }, 3) == false, "nunca nasce em cima da parada")

-- cooperativa
Onibus.e.maiorS = Rota.regioes[2].ini + C.DEPOIS + 1200
Onibus.e.diesel = 9
local q = Rota.pontos("cooperativa.Onibus1")[1]
local sp, alvo = Rota.projeta(q[1], q[3], "B")
POE(sp - 400, "B")
check(EST("TarefaPrecisa") == C.LITROS[1], "sozinho: " .. EST("TarefaPrecisa") .. " L")
local rota = PLANEJA(SOLIDOS(false), "B", sp - 400, 9, sp + 380, { { sp, alvo } })
check(rota ~= nil, "existe caminho até a vaga da cooperativa e de volta à estrada")
check(DIRIGE(A, sp, { lado = "B", v = 40, para = true, desvio = rota }), "chega à cooperativa")
ESTACIONA(A)
ANDAR(0.6)
check(string.find(EST("ObjetivoSub") or "", "Abram o registro da torre de água", 1, true) == 1, "pede o registro: " .. tostring(EST("ObjetivoSub")))
DESCER(A, "F")
check(PONTO(A, "SEGURAR A MANGUEIRA") == nil, "sem o registro não há mangueira")
check(USAR(A, "ABRIR O REGISTRO") and ACHA("registro") ~= nil, "abre o registro da torre")
ANDAR(0.4)
check(string.find(EST("ObjetivoSub"), "Segurem a mangueira atrás do ônibus", 1, true) == 1, "agora a mangueira: " .. EST("ObjetivoSub"))
local t0 = AGORA
check(USAR(A, "SEGURAR A MANGUEIRA"), "segura a mangueira")
check(EST("TarefaFeito") == C.LITROS[1] and AGORA - t0 < C.LITROS[1] / C.MANGUEIRA + 2.5, string.format("%d L em %.1f s", EST("TarefaFeito"), AGORA - t0))
check(BUS("Radiador") == 100 and ACHA("tarefaFeita") ~= nil, "radiador cheio")
check(USAR(A, "SEGURAR O BICO") and EST("Litros") >= EST("Precisa") and EST("Litros") > 0, "a bomba da cooperativa tem luz: " .. EST("Litros") .. " L")
ANDAR(0.3)
check(EST("Objetivo") == "TUDO PRONTO. VOLTEM!", "tudo pronto: " .. EST("Objetivo"))
check(USAR(A, "TIRAR DIESEL DO CAMINHÃO") and DE(A).mao == "galao", "e o caminhão ainda dá um galão")
PEDE(A, "larga")

check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
