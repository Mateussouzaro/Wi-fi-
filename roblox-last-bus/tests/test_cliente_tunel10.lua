-- LASTBUS-ROCA no aparelho: o descanso no túnel do km 10 (portão fecha, relógio conta o portão, aviso, folhas arrebentam) e a plantação que o
-- Devorador desfolha antes de arrancar.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 12, destino = "longa", semPerigos = true })
local A = JOGADOR(1, "Ana")
LIGAR_APARELHO(A, "toque", 800, 360, 58)
local diag = RODAR_CLIENTE()
local N, Som, Pecas, Estrago = CLI("Nucleo"), CLI("Som"), CLI("Pecas"), CLI("EstragoVisual")
CLICAR(GUI("Jogar"))
ANDAR(0.6)
local passoTempestade = Tempestade.passo
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PEDE(A, "motor", true)
ANDAR(0.5)
local falas, tocou = {}, {}
local radio, tocar = Som.radio, Som.tocar
Som.radio = function(chave, ...) falas[chave] = true return radio(chave, ...) end
Som.tocar = function(nome, ...) tocou[nome] = true return tocar(nome, ...) end
for n = 32, 60 do Mapa.monta(n) end
local x, z, rumo = Rota.ponto(4070, "A")
PEDE(A, "freio", true)
Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
ANDAR(0.5)
ESTACIONA(A)
DESCER(A, "F")
check(USAR(A, "FECHAR O PORTÃO"), "puxa a alavanca do túnel do km 10")
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS + 0.6)
local pasta
for _, q in ipairs(workspace.Mapa:GetChildren()) do if q.Name == "Portao" and q:GetAttribute("Estado") == "fechado" then pasta = q end end
local f1, f2 = pasta.Folha1, pasta.Folha2
local function abertura(f) return (f:GetPivot().Position - f:GetAttribute("Fechada").Position).Magnitude end
check(abertura(f1) < 0.05 and abertura(f2) < 0.05, "as folhas encostam")

-- ele chega e fica: o relógio do radar já conta o tempo do portão
local porta = Rota.projeta(Rota.pontos("tunel10.Portao1")[1][1], 0, "A")
Tempestade.s, Tempestade.v = porta - Config.TORNADO.RAIO_NUCLEO - 120, 14
Tempestade.passo = passoTempestade
Tempestade.publica(0)
ANDAR(0.6)
local antes = N.T.eta
check(antes > Config.PARTIDA.PORTAO_SEGURA and antes < Config.PARTIDA.PORTAO_SEGURA + 60, string.format("antes de ele encostar: %.0f s, com o portão na conta", antes))
check(ATE(20, function() return ACHA("segurou") ~= nil end), "ele encosta no portão")
ANDAR(1.3)
check(GUI("Avisos") == nil or falas.segurou, "o rádio diz que segurou")
local e1 = N.T.eta
ANDAR(10)
local e2 = N.T.eta
local px = HRP(A).Position.X - Rota.pontos("tunel10.Portao1")[1][1]
check(px > 5 and not DE(A).perdido and DE(A).e.vida == 100, string.format("quem está a pé fica onde estava, a %.1f studs do portão fechado", px))
check(N.T.vento < 0.35, string.format("e o vento lá dentro é fraco: %.2f", N.T.vento))
check(N.T.v == 0 and math.abs(e1 - e2 - 10) < 1.6, string.format("preso, o relógio corre no tempo certo: %.1f -> %.1f", e1, e2))
check(math.abs(N.T.eta - Tempestade.eta(BUS("S"))) < 2, "e bate com o do servidor")
check(ATE(40, function() return ACHA("cede") ~= nil end), "vem o aviso de que vai ceder")
ANDAR(0.3)
local perigo = GUI("Perigo")
local texto = ""
if perigo then for _, d in ipairs(perigo:GetDescendants()) do if d:IsA("TextLabel") then texto = texto .. d.Text .. " " end end end
check(texto:find("O PORTÃO VAI CEDER", 1, true) ~= nil and falas.cede and tocou.range, "faixa na tela, rádio e o ferro rangendo: " .. texto)
check(ATE(20, function() return pasta:GetAttribute("Estado") == "arrombado" end), "o portão arrebenta")
ANDAR(0.1)
local meio = abertura(f1)
ANDAR(1.6)
check(meio > 0.5 and meio < 27 and abertura(f1) > 27 and abertura(f2) > 27 and tocou.desaba, string.format("as folhas voam para os lados: %.1f studs no começo, %.1f no fim", meio, abertura(f1)))
ANDAR(1)
check(N.est("TMais", 0) == 0 and N.T.v > 5, "o relógio volta ao normal")
Tempestade.passo = function() end

-- plantação: no estágio 2 vão as folhas, no 3 vai o resto, e a terra fica
Tempestade.s = 0
Tempestade.publica(0)
for n = 42, 62 do Mapa.monta(n) end
CLI("Camera").cena = function() return CFrame.new(Rota.ponto(4600, "A"), 40, 0), 60 end
ANDAR(2)
local milho
for _, i in ipairs(Pecas.lista) do if i.chave == "campo_milho" or i.chave == "campo_cana" then milho = milho or i end end
local function conta(i)
	local folhas, terra, resto = 0, 0, 0
	for _, p in ipairs(i.m:GetChildren()) do
		if p:IsA("MeshPart") and not p:GetAttribute("Fora") then
			if p.Name:find("folhagem", 1, true) or p.Name:find("lavoura", 1, true) then folhas = folhas + 1 elseif p.Name:find("__terra", 1, true) then terra = terra + 1 else resto = resto + 1 end
		end
	end
	return folhas, terra, resto
end
local f0, t0 = conta(milho)
check(f0 > 0, "a plantação tem folhas")
Estrago.aplicar(milho, 1, false)
check(conta(milho) == f0, "com o vento de longe ela só balança")
Estrago.aplicar(milho, 2, false)
local fa, ta = conta(milho)
check(fa == 0 and ta == t0, "o vento arranca as folhas e a terra fica")
Estrago.aplicar(milho, 3, false)
local fb, tb, rb = conta(milho)
check(fb == 0 and rb == 0 and tb == t0 and milho.m:FindFirstChild("Ruina") == nil, "depois arranca o resto; não aparece ruína de prédio no meio da roça")
local onde, falha = next(diag.falhas)
check(onde == nil, "sem erro no aparelho: " .. tostring(onde) .. " " .. tostring(falha))
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
