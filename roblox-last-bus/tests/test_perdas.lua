-- LASTBUS-RESGATE: tudo que dá errado: cair e ser levantado, ser carregado até o ônibus, ficar para trás e voltar num ponto de resgate,
-- sem diesel na estrada, capotar, tornado com as portas abertas, ônibus destruído e todos caídos.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 13, semPerigos = true })
local A, B, C = JOGADOR(1, "Ana"), JOGADOR(2, "Beto"), JOGADOR(3, "Caio")
local function poe(s, lado, desvio)
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.freioDeMao(true)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	if lado then Onibus.e.lado = lado end
	ANDAR(0.3)
end
local function tornado(s) Tempestade.s = s Tempestade.liga() ANDAR(0.2) end
Onibus.porta("F", true) Onibus.porta("T", true)
EMBARCAR(A, "F") EMBARCAR(B, "T") EMBARCAR(C, "T")
USAR(A, "DIRIGIR")
PEDE(A, "motor", true)
Onibus.e.maiorS = 200
poe(1000, "A")
tornado(-1000)
ANDAR(0.5)
check(EST("Fase") == "viagem", "na estrada")

-- cai e é levantado
DESCER(B, "T") DESCER(C, "T")
IR(B, PE(C) + Vector3.new(3, 0, 0))
J.machuca(DE(B), 200)
ANDAR(0.3)
check(B:GetAttribute("Caido") == true and ACHA("caiu").quem == "Beto" and B.Character.Humanoid.WalkSpeed == 0, "Beto caiu")
PEDE(B, "usar", "1") PEDE(B, "larga") PEDE(B, "usa", "agua")
check(B:GetAttribute("Caido") == true, "caído não faz nada sozinho em grupo")
check(USAR(C, "LEVANTAR BETO") and B:GetAttribute("Caido") == false and DE(B).e.vida >= 35, "Caio levanta Beto")
check(DE(C).stats.resgates == 1 and PONTO(C, "LEVANTAR BETO") == nil, "resgate contado e botão some")
-- cai de novo e é carregado para o ônibus
ANDAR(3.5)
J.machuca(DE(B), 200)
ANDAR(0.3)
check(USAR(C, "CARREGAR BETO"), "Caio carrega Beto")
check(C:GetAttribute("Levando") == 2 and B:GetAttribute("LevadoPor") == 1 * 3 and C.Character.Humanoid.WalkSpeed <= 9, "nas costas, bem devagar")
IR(C, Onibus.paraMundo(9.2, 0, 3))
check(EMBARCAR(C, "T") and DE(B).bp ~= nil and C:GetAttribute("Levando") == nil, "os dois a bordo")
check(DE(B).bp.z > 8 and B:GetAttribute("Caido") == true, "ferido vai para a maca")
check(USAR(C, "FAZER CURATIVO") and B:GetAttribute("Caido") == false, "curativo na enfermaria levanta")

-- fica para trás: o vento leva, some, e volta sinalizado à frente
DESCER(B, "T")
IR(B, Vector3.new(960, 0, -60))
tornado(Onibus.e.s - 420)
poe(1700, "A")
tornado(1000)
ANDAR(0.5)
check(B:GetAttribute("Perdido") == true and ACHA("levado").quem == "Beto", "o vento levou Beto")
local _, _, dePe = nil, nil, select(2, Resgate.sobrou())
check(EST("Fase") == "viagem" and dePe == 2, "a viagem continua com os outros")
ANDAR(Config.RESGATE.ESPERA + 0.6)
check(B:GetAttribute("Resgate") == true and ACHA("resgate").quem == "Beto", "reaparece num ponto sinalizado")
local sB, ladoB = Rota.onde(PE(B).X, PE(B).Z)
check(sB > 2300 and sB < 2600 and ladoB == "A", "à frente do ônibus, no braço certo (s " .. math.floor(sB) .. " " .. ladoB .. ")")
Onibus.e.diesel = 60
poe(sB - 6, "A", 20)
ESTACIONA(A)
local xp0 = DE(A).xpViagem
IR(B, Onibus.paraMundo(9.2, 0, 3))
check(EMBARCAR(B, "T") and ACHA("resgatado").quem == "Beto" and B:GetAttribute("Resgate") == false, "resgatado no caminho")
check(DE(A).xpViagem > xp0 and DE(A).stats.resgates >= 1, "todos a bordo ganham pelo resgate")
-- quem ninguém busca: o grupo passou do último ponto -> espera no portão do abrigo, sem travar a partida
DESCER(C, "T")
J.leva(DE(C))
poe(3600, "A")
tornado(2600)
ANDAR(Config.RESGATE.ESPERA + 1)
check(ACHA("resgateAbrigo") and ACHA("resgateAbrigo").quem == "Caio", "sem ponto à frente, a equipe do abrigo recolhe")

-- sem diesel no meio da estrada: aparece um galão por perto
Onibus.e.diesel = 0.05
FECHA_PORTAS(A)
PARTE(A)
PILOTO = function() return { acel = 1, freio = 0, volante = 0 } end
ANDAR(6)
check(BUS("Motor") == false and ACHA("falha").qual ~= nil, "o motor apaga sem diesel")
check(PEDE(A, "motor", true) == nil and ACHA("aviso", A).texto == "SEM DIESEL", "avisa por que não liga")
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
ANDAR(3)
check(EST("Objetivo") == "SEM DIESEL!" and EST("AlvoTipo") == "galao" and typeof(EST("Alvo")) == "Vector3", "obj aponta o galão")
check((EST("Alvo") - Onibus.posicao()).Magnitude < 130, "galão a " .. math.floor((EST("Alvo") - Onibus.posicao()).Magnitude) .. " studs")
ESTACIONA(A)
DESCER(B, "F")
check(USAR(B, "PEGAR DIESEL") and USAR(B, "DESPEJAR O GALÃO") and Onibus.e.diesel > 19, "Beto busca e abastece")

-- capota: quem está dentro sai rolando; empurram e ele volta
IR(B, Onibus.paraMundo(30, 0, 0))
Onibus.tomba(1)
ANDAR(1.2)
check(BUS("Tombado") == 1 and ACHA("tombou") and DE(A).bp == nil and Onibus.motorista == nil, "tombou e todos saíram")
check(EST("Objetivo") == "DESVIREM O ÔNIBUS", "obj desvirar")
check(DE(A).e.vida < 100 and DE(A).e.vida > 60, "machuca, mas não mata")
local up = Onibus.chassi.CFrame.UpVector
check(math.abs(up.Y) < 0.2, "deitado de verdade")
local meio = Onibus.chassi.Position
IR(A, Vector3.new(meio.X, 0, meio.Z + 10)) IR(B, Vector3.new(meio.X, 0, meio.Z - 10))
ANDAR(0.3)
local t0 = AGORA
PEDE(A, "usar", PONTO(A, "EMPURRAR"):GetAttribute("Id"))
PEDE(B, "usar", PONTO(B, "EMPURRAR"):GetAttribute("Id"))
check(ATE(20, function() return BUS("Tombado") == 0 end), "em dupla desvira")
print(string.format("desvirou em %.1f s com duas pessoas", AGORA - t0))
check(AGORA - t0 < 10 and Onibus.chassi.CFrame.UpVector.Y > 0.99, "de pé outra vez")

-- tornado com as portas abertas: machuca o ônibus e leva quem está fora; dentro, ninguém é levado
ESTACIONA(A)
IR(A, Onibus.paraMundo(9.2, 0, -18.4))
if not Onibus.portaAberta("F") then PEDE(A, "porta", "F") end
check(EMBARCAR(A, "F"), "Ana entra")
IR(B, Onibus.paraMundo(16, 0, 0))
Onibus.e.casco = 100
tornado(Onibus.e.s - 30)
ANDAR(2)
check(B:GetAttribute("Perdido") == true, "quem está fora é levado")
check(DE(A).perdido == false and Onibus.e.casco < 95, "quem está dentro fica; o casco sofre: " .. Onibus.e.casco)
check(BUS("Puxao") > 2, "o vento puxa o ônibus")
check(J.da(DE(A), "pneu") ~= false and A:GetAttribute("Mao") == "pneu", "Ana termina a viagem dentro do ônibus, com um pneu nas mãos")
-- casco zerado: fim de viagem
check(ATE(60, function() return EST("Fase") == "fim" end), "o tornado destrói o ônibus")
check(ACHA("fim").motivo == "onibus" and ACHA("fim").venceu == false and ACHA("onibusLevado"), "derrota: ônibus perdido")
-- recomeça sozinho depois do tempo da tela
ANDAR(Config.PARTIDA.FIM_TELA + 1)
check(EST("Fase") == "rodoviaria" and Onibus.e.casco == 100 and EST("Ativa") == false, "volta para a rodoviária sozinho")
check(A:GetAttribute("Perdido") == false and B:GetAttribute("Perdido") == false and HRP(B).Anchored == false, "todos de volta, soltos")
check(A:GetAttribute("BP") == nil and A:GetAttribute("Assento") == nil and A:GetAttribute("Mao") == nil and A:GetAttribute("ABordo") == false, "quem terminou a bordo recomeça a pé e de mãos vazias também no aparelho dele")

-- todos caídos = fim
ANDAR(0.5)
for _, q in ipairs({ A, B, C }) do DE(q).imune = nil J.machuca(DE(q), 500) end
ANDAR(4)
check(EST("Fase") == "fim" and ACHA("fim").motivo == "todos", "todos caídos: derrota")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
