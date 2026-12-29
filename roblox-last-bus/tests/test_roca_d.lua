-- LASTBUS-ROCA: regras da roça que as mutações mostraram sem teste: quem sai do jogo alivia a tarefa, o portão do km 10 segura o Devorador e depois
-- solta, o tornado menor não assusta num braço que ninguém escolheu, o cocho dos bois seca e a mangueira da torre tem comprimento.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 12, destino = "longa", semPerigos = true })
local C, W = Config.RADIADOR, Config.TORNADINHO
local A, B, D = JOGADOR(1, "Ana"), JOGADOR(2, "Bia"), JOGADOR(3, "Davi")
ANDAR(1)
local passoTempestade = Tempestade.passo
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
for _, plr in ipairs({ A, B, D }) do EMBARCAR(plr, "F") end
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
local function POE(s, lado, desvio)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
	Onibus.e.lado = lado
	for r in pairs(Onibus.e.pneus) do Onibus.e.pneus[r] = 90 end
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	PEDE(A, "freio", false)
	ANDAR(0.3)
end

-- túnel do km 10: o portão fechado segura o Devorador do lado de fora, por um tempo, e depois ele volta a andar
Onibus.e.maiorS = 3700
POE(3700, "A")
DIRIGE(A, 4070, { lado = "A", v = 40, para = true })
ESTACIONA(A)
DESCER(A, "F")
check(USAR(A, "FECHAR O PORTÃO") and ACHA("portao") and ACHA("portao").lugar == "tunel10", "fecha o portão do túnel do km 10")
check(EST("Fase") == "viagem", "e a viagem continua")
local porta = Rota.projeta(Rota.pontos("tunel10.Portao1")[1][1], 0, "A")
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS + 0.5) -- as folhas encostam
Tempestade.s, Tempestade.v = porta - Config.TORNADO.RAIO_NUCLEO - 200, 14
Tempestade.passo = passoTempestade
local casco0, saude0 = Onibus.e.casco, DE(A).e.vida
ANDAR(20)
local preso = Tempestade.s
check(preso <= porta - Config.TORNADO.RAIO_NUCLEO + 1, string.format("em 20 s ele chega ao portão e para: a %.0f studs", porta - preso))
ANDAR(10)
check(math.abs(Tempestade.s - preso) < 1, "e fica preso ali")
check(ACHA("segurou") and EST("TV") == 0 and EST("TLivre") > 5, "ele encostou: todos são avisados")
check(Onibus.e.casco == casco0 and DE(A).e.vida == saude0 and not DE(A).perdido, "dentro do túnel fechado ninguém se machuca e o ônibus fica inteiro")
local falta = Tempestade.portao()
check(falta > 5 and Tempestade.eta(Onibus.e.s) > falta, string.format("o relógio conta o portão: faltam %.0f s dele", falta))
check(ATE(Config.PARTIDA.PORTAO_SEGURA, function() return ACHA("cede") ~= nil end) and ACHA("arrombou") == nil, "avisa antes de ceder")
local t0 = AGORA
IR(A, Onibus.paraMundo(9.2, 0, -18.4))
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
check(DE(A).assento == "Motorista", "dá tempo de voltar ao volante")
check(ATE(Config.PARTIDA.PORTAO_SEGURA, function() return Tempestade.s > preso + 20 end) and ACHA("arrombou") ~= nil, string.format("o portão arrebenta e ele volta a andar: +%.0f studs", Tempestade.s - preso))
check(math.abs(AGORA - t0 - Config.PARTIDA.PORTAO_CEDE) < 3, string.format("o aviso dá tempo de embarcar: %.1f s", AGORA - t0))
Tempestade.passo = function() end
Tempestade.s = 0

-- tornado menor: num braço da bifurcação que o ônibus ainda não escolheu, não nasce; escolhido, nasce no braço certo
local _, f = Rota.forquilha(6200)
Onibus.e.rumos = {}
POE(5880, "A")
Onibus.e.rumos = {}
check(f ~= nil and Perigos.dispara({ tipo = "tornadinho", lado = 1, s = Onibus.e.s }, 3) == false and Perigos.tornadinho() == nil, "sem rumo escolhido, nenhum tornado menor nos braços")
Onibus.e.rumos = { [f] = "B" }
check(Perigos.dispara({ tipo = "tornadinho", lado = 1, s = Onibus.e.s }, 3) and ACHA("perigo").braco == "B", "rumo escolhido: aparece no braço do ônibus")
ANDAR(16)

-- a mangueira do radiador solta: três no jogo pedem mais água; um sai, sobra menos; quem chega depois não aumenta
Onibus.e.maiorS = Rota.regioes[2].ini + C.DEPOIS + 1200
ANDAR(0.4)
check(EST("TarefaPrecisa") == C.LITROS[3], "três: " .. EST("TarefaPrecisa") .. " L")
DESCONECTA(D)
ANDAR(0.4)
check(EST("TarefaPrecisa") == C.LITROS[2], "um saiu do jogo: " .. EST("TarefaPrecisa") .. " L")
JOGADOR(4, "Edu")
ANDAR(0.4)
check(EST("TarefaPrecisa") == C.LITROS[2], "quem chega no meio não aumenta a conta")

-- cocho dos bois na fazenda: alguns baldes e seca
Onibus.e.rumos = { [f] = "A" }
local q = Rota.pontos("fazenda.Onibus1")[1]
local sp, alvo = Rota.projeta(q[1], q[3], "A")
POE(sp, "A", alvo)
ESTACIONA(A)
DESCER(A, "F")
local baldes = 0
while baldes < 12 and PONTO(A, "ENCHER UM BALDE") and USAR(A, "ENCHER UM BALDE") do
	baldes = baldes + 1
	PEDE(A, "larga")
	ANDAR(0.2)
end
check(baldes >= 3 and baldes <= 6 and PONTO(A, "ENCHER UM BALDE") == nil, "o cocho dá " .. baldes .. " baldes e seca")
check(PONTO(A, "TIRAR ÁGUA DO POÇO") ~= nil, "o poço nunca seca")

-- cooperativa: com o ônibus longe da torre a mangueira não chega
IR(A, Onibus.paraMundo(9.2, 0, -18.4))
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
q = Rota.pontos("cooperativa.Onibus1")[1]
sp, alvo = Rota.projeta(q[1], q[3], "B")
POE(sp - 110, "B", alvo)
ESTACIONA(A)
DESCER(A, "F")
check(USAR(A, "ABRIR O REGISTRO"), "abre o registro")
local ok, motivo = Lugares.mangueira()
check(not ok and string.find(motivo or "", "NÃO CHEGA", 1, true) ~= nil and not USAR(A, "SEGURAR A MANGUEIRA"), "de longe a mangueira não chega: " .. tostring(motivo))
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
