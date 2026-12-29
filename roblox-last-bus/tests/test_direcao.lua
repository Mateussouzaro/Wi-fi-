-- LASTBUS-DIRECAO: o ônibus de verdade (OnibusControle + forças) dirigido por um piloto automático, com integrador próprio: as execuções
-- de teste do Roblox não rodam física. Percorre as duas opções do começo ao fim, estaciona, dá ré, aguenta rajada e pneu furado.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 3, semPerigos = true })
Tempestade.passo = function() end -- só o ônibus aqui
local A = JOGADOR(1, "Ana")
PEDE(A, "porta", "F")
check(not Onibus.portaAberta("F") or J.pertoDoOnibus(DE(A), 6), "porta de fora só de perto")
local p = Onibus.paraMundo(8.4, 0, -18.4)
IR(A, p)
if not Onibus.portaAberta("F") then PEDE(A, "porta", "F") end
check(EMBARCAR(A, "F"), "embarca pela frente")
check(USAR(A, "DIRIGIR") and Onibus.motorista == A, "senta no volante: " .. tostring(DE(A).assento))
PEDE(A, "porta", "F")
check(Onibus.chassi.Anchored == true, "com o freio de mão fica preso no lugar")
PEDE(A, "motor", true)
check(BUS("Motor") == true, "motor ligou")
PEDE(A, "freio", false)
check(Onibus.chassi.Anchored == false, "soltou o freio")

for _, lado in ipairs({ "A", "B" }) do
	if lado == "B" then
		local x, z = Rota.ponto(700, "B")
		Onibus.freioDeMao(true)
		Onibus.move(CFrame.new(x, 0, z + 9) * CFrame.Angles(0, math.rad(-90), 0), 0)
		Onibus.e.lado = "B"
		ANDAR(0.2)
		PEDE(A, "freio", false)
	end
	Onibus.e.diesel = 100
	local t0 = AGORA
	local ok, pior = DIRIGE(A, 3700, { lado = lado, v = 58 })
	print(string.format("lado %s: %.0f s, desvio máximo %.1f, casco %.0f, diesel %.1f, motor %.0f", lado, AGORA - t0, pior, Onibus.e.casco, Onibus.e.diesel, Onibus.e.saudeMotor))
	check(ok, "percorre o lado " .. lado)
	check(pior < 24, "sem sair da pista: " .. pior)
	check(Onibus.e.casco == 100, "sem bater")
	check(math.abs(Onibus.chassi.Position.Y - OnibusDados.CENTRO_Y) < 0.6, "suspensão no lugar: " .. Onibus.chassi.Position.Y)
	check(Onibus.e.lado == lado, "servidor sabe o braço")
end
check(DIRIGE(A, 3790, { para = true, v = 40 }) and math.abs(Onibus.velocidade()) < 1.5, "para onde quer")
PEDE(A, "freio", true)
ANDAR(0.4)
check(Onibus.chassi.Anchored and Onibus.estacionado(), "estaciona")

-- ré e giro no lugar
PEDE(A, "freio", false)
PILOTO = function() return { acel = 1, freio = 0, volante = 0, re = true } end
local s0 = Onibus.e.s
ANDAR(4)
check(Onibus.velocidade() < -8 and Onibus.e.s < s0 - 20, "ré: " .. Onibus.velocidade())
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
ANDAR(2)
check(math.abs(Onibus.velocidade()) < 1, "freio segura de ré")

-- rajada: sem corrigir sai da linha; o piloto corrige
local function poe(s, lado)
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.freioDeMao(true)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
	Onibus.e.lado = lado
	Onibus.e.casco, Onibus.e.saudeMotor, Onibus.e.diesel = 100, 90, 60
	ANDAR(0.2)
	PEDE(A, "freio", false)
	if not BUS("Motor") then PEDE(A, "motor", true) end
end
local function rajada(corrige)
	poe(250, "A") -- reta da cidade
	DIRIGE(A, 450, { lado = "A", v = 45 })
	local agora = workspace:GetServerTimeNow()
	Onibus.att("Rajada", Config.PERIGO.RAJADA)
	Onibus.att("RajadaIni", agora)
	Onibus.att("RajadaFim", agora + Config.PERIGO.RAJADA_DUR)
	if not corrige then
		local rumo = Onibus.chassi.CFrame.LookVector
		PILOTO = function() return { acel = 1, freio = 0, volante = 0 } end
		ANDAR(3)
		local r2 = Onibus.chassi.CFrame.LookVector
		return math.abs(math.deg(math.atan2(rumo.X * r2.Z - rumo.Z * r2.X, rumo:Dot(r2))))
	end
	local _, pior = DIRIGE(A, 450 + 45 * 4, { lado = "A", v = 45 })
	return pior
end
local solto, seguro = rajada(false), rajada(true)
print(string.format("rajada: solto gira %.1f graus; com o motorista segurando o desvio máximo é %.1f", solto, seguro))
check(solto > 6 and solto < 40, "a rajada empurra de verdade, sem capotar")
check(seguro < 24, "dá para segurar")

-- pneu furado
Onibus.e.pneus.FE = 0
Onibus.publica()
PILOTO = function() return { acel = 1, freio = 0, volante = 0 } end
local r1 = Onibus.chassi.CFrame.LookVector
ANDAR(6)
check(Onibus.velocidade() < 40 and Onibus.velocidade() > 20, "pneu furado limita, mas anda: " .. Onibus.velocidade())
local r2 = Onibus.chassi.CFrame.LookVector
check(r1.X * r2.Z - r1.Z * r2.X < -0.02, "puxa para o lado do pneu furado (esquerda)")
Onibus.e.pneus.FE = 100

-- bateu num poste: perde velocidade e casco
Onibus.sorte = function() return 0.99 end
poe(250, "A")
DIRIGE(A, 480, { lado = "A", v = 45 })
local f = Onibus.chassi.CFrame.LookVector
local onde = Onibus.posicao() + f * 60
OBSTACULOS = { { onde.X, onde.Z, 24 } }
DIRIGE(A, Onibus.e.s + 90, { lado = "A", v = 45, limite = 6 })
check(Onibus.e.casco < 95 and Onibus.e.casco > 30, "batida custa casco: " .. Onibus.e.casco)
check(ACHA("batida") ~= nil and DE(A).stats.batidas >= 1, "batida avisada e anotada na conta do motorista")
-- preso: pede reboque
PILOTO = function() PEDE(A, "acel") return { acel = 1, freio = 0, volante = 0 } end
ANDAR(5)
check(BUS("Preso") == true, "percebe que prendeu")
OBSTACULOS = {}
PEDE(A, "reboque")
ANDAR(8)
check(BUS("Preso") == false, "rebocado para a pista")
local _, _, desvio = Rota.onde(Onibus.posicao().X, Onibus.posicao().Z)
check(math.abs(desvio) < 14, "de volta ao meio: " .. desvio)

-- sem motorista andando: o servidor freia e puxa o freio de mão
PEDE(A, "freio", false)
DIRIGE(A, Onibus.e.s + 120, { lado = "A", v = 40 })
PEDE(A, "levanta")
check(Onibus.motorista == nil, "largou o volante")
ANDAR(5)
check(BUS("Freio") == true and Onibus.chassi.Anchored, "ônibus sem motorista para sozinho")

-- trapaça: teleporte do ônibus é desfeito
PEDE(A, "senta", "Motorista")
PEDE(A, "freio", false)
PILOTO = function() return { acel = 0, freio = 0, volante = 0 } end
ANDAR(0.5)
local antes = Onibus.posicao()
for _ = 1, 6 do
	if not Onibus.chassi.Anchored then Onibus.chassi.CFrame = Onibus.chassi.CFrame + Vector3.new(400, 0, 0) end -- ancorado o cliente não move
	ANDAR(0.1)
end
check((Onibus.posicao() - antes).Magnitude < 60, "salto de 400 studs é desfeito")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
