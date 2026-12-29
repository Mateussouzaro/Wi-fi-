-- LASTBUS-PILOTO: a direção automática fora do caminho mais fácil, com dois jogadores. Teclado: escolher com A e D sem mexer no volante, tomar
-- o volante e devolver, passar reto pela parada, buscar um amigo resgatado, gente na pista, ônibus preso, ré, trocar de motorista. Controle:
-- escolher com o analógico. Celular: desligar nas opções traz as setas de volta. Viagem nova esquece as escolhas.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 10
PALCO.subir({ semente = 7, semPerigos = true })
local A, B = JOGADOR(601, "Bia"), JOGADOR(602, "Davi")
LIGAR_APARELHO(A, "teclado", 1280, 720, 58)
local diag = RODAR_CLIENTE()
local N, Pil, E, D = CLI("Nucleo"), CLI("Piloto"), CLI("Entrada"), CLI("Direcao")
local Caminho = require(SHARED.Caminho)
local function onde(lado) local p = Onibus.posicao() return Rota.projeta(p.X, p.Z, lado or Pil.situacao().lado) end
local function poe(s, lado, desvio)
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.freioDeMao(true)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	Onibus.e.lado = lado or "T"
	ANDAR(0.3)
	Onibus.freioDeMao(false)
	Pil.limpar()
	ANDAR(0.1)
end
local function desce() -- Davi desce pela porta do meio
	Onibus.freioDeMao(true) Onibus.porta("T", true) ANDAR(0.2)
	check(DESCER(B, "T"), "Davi desceu")
	Onibus.porta("T", false) Onibus.freioDeMao(false)
end
local function solta(k) TECLA(k, false) end
local function freia() solta("W") TECLA("Space", true) solta("Space") ANDAR(0.5) end

ANDAR(1) CLICAR(GUI("Jogar")) ANDAR(0.6)
Onibus.porta("F", true) Onibus.porta("T", true)
EMBARCAR(A, "F") EMBARCAR(B, "T")
USAR(A, "DIRIGIR")
ANDAR(0.4)
Onibus.porta("F", false) Onibus.porta("T", false)
PEDE(A, "motor", true)
check(N.dirigindo() and Pil.automatica(), "Bia está no volante com a direção automática")
Onibus.e.diesel = 10

-- bifurcação pelo teclado: D e A escolhem, sem virar o ônibus
poe(330)
TECLA("W", true)
ANDAR(1.2)
check(Pil.escolha ~= nil and Pil.escolha.tipo == "rumo" and D.v > 8, string.format("segurando só o W o ônibus anda e a escolha aparece (v %.0f)", D.v))
local fora = 0
local function mede() fora = math.max(fora, math.abs(Pil.situacao().fora)) return false end
TECLA("D", true) ATE(1.2, mede, 1 / 30) solta("D")
check(EST("Rumo") == "B" and Pil.escolha.sel == "b" and fora < 0.8, string.format("D escolhe o MERCADO e o ônibus segue na linha (%.2f)", fora))
ATE(0.4, mede, 1 / 30)
TECLA("A", true) ATE(0.8, mede, 1 / 30) solta("A")
check(EST("Rumo") == "A" and Pil.escolha.sel == "a" and fora < 0.8, "A muda para o POSTO")

-- sem nada para escolher, virar toma o volante só enquanto segura
poe(950, "A")
ANDAR(2)
check(Pil.escolha == nil and math.abs(Pil.situacao().fora) < 0.6, "longe de tudo não há escolha")
local _, d0 = onde()
TECLA("D", true) ANDAR(1.4)
check(Pil.naMao, "segurando D o volante é de quem dirige")
solta("D")
local _, d1 = onde()
check(d1 > d0 + 1.5, string.format("e o ônibus vai para a direita (%.1f studs)", d1 - d0))
ANDAR(5)
local _, d2 = onde()
check(not Pil.naMao and math.abs(d2 - Caminho.FAIXA) < 0.8, string.format("soltou, a direção automática volta para a faixa: %.1f", d2))

-- a parada: SEGUIR passa reto mesmo faltando diesel
Onibus.e.diesel = 12
poe(1330, "A")
ANDAR(1)
check(Pil.escolha ~= nil and Pil.escolha.tipo == "parada" and Pil.escolha.sel == "a", "falta diesel: PARAR já vem marcado")
TECLA("D", true) ANDAR(0.2) solta("D")
check(Pil.escolha.sel == "b", "D muda para SEGUIR")
local vmin, dmax = 99, 0
ATE(30, function()
	local s, d = onde()
	if s > 1650 then vmin, dmax = math.min(vmin, D.v), math.max(dmax, math.abs(d)) end
	return s > 2080
end, 1 / 60)
check(vmin > 25 and dmax < Caminho.LADO and Pil.chegou == nil, string.format("passa pelo posto sem entrar: v mínima %.0f, até %.0f studs do meio", vmin, dmax))

-- Davi ficou para trás e espera no sinal: o ônibus encosta com a porta do meio perto dele
freia()
Onibus.e.diesel = 60
poe(2200, "A")
desce()
J.leva(DE(B))
ANDAR(Config.RESGATE.ESPERA + 0.8)
check(B:GetAttribute("Resgate") == true, "Davi espera num ponto de resgate")
TECLA("W", true)
check(ATE(20, function() return Pil.escolha ~= nil end, 1 / 60) and Pil.escolha.tipo == "resgate" and Pil.escolha.titulo == "RESGATE À FRENTE" and Pil.escolha.sel == "a", "o ônibus avisa e já vem marcado PARAR")
check(ATE(40, function() return Pil.chegou ~= nil end, 1 / 60) and Pil.chegou.tipo == "resgate", "e para sozinho no sinal")
ANDAR(1.2)
local q = OnibusDados.PORTAS.T
local porta = Onibus.paraMundo(8.2, 0, (q.z0 + q.z1) / 2)
local ate = Vector3.new(porta.X - PE(B).X, 0, porta.Z - PE(B).Z).Magnitude
local dentro = Onibus.paraLocal and Onibus.paraLocal(PE(B)) or Onibus.chassi.CFrame:PointToObjectSpace(PE(B))
check(ate < 12 and dentro.X > 6.8 and math.abs(D.v) < 0.5, string.format("a porta do meio fica a %.1f studs do Davi, e ele não foi atropelado (x %.1f)", ate, dentro.X))
solta("W") ANDAR(0.2)
PEDE(A, "porta", "T") ANDAR(0.3)
check(EMBARCAR(B, "T") and B:GetAttribute("Resgate") == false, "Davi sobe")
PEDE(A, "porta", "T") ANDAR(0.3)
local sAntes = onde()
TECLA("W", true)
check(ATE(8, function() return onde() > sAntes + 60 end, 1 / 60), "e um toque no acelerador segue viagem")

-- alguém no meio da pista: vai devagar até a pessoa sair
freia()
poe(1000, "A")
desce()
local x, z = Rota.ponto(1110, "A")
local _, _, r0 = Rota.ponto(1110, "A")
IR(B, Vector3.new(x - math.sin(math.rad(r0)) * 9, 0, z + math.cos(math.rad(r0)) * 9))
TECLA("W", true)
local vPerto = 99
ATE(16, function() if onde() > 1083 then vPerto = math.min(vPerto, D.v) return true end return false end, 1 / 60) -- a frente do ônibus a 4 studs
check(vPerto < 7, string.format("com gente na frente chega devagar: v %.1f", vPerto))
IR(B, Vector3.new(x, 0, z + 60))
check(ATE(5, function() return D.v > 15 end, 1 / 60), "a pessoa saiu: volta a acelerar")

-- preso atrás de uma parede que apareceu: dá uma ré curta e contorna
freia()
poe(1000, "A")
local parede = Instance.new("Part")
parede.Name, parede.CanCollide, parede.Anchored, parede.Size = "Muro", true, true, Vector3.new(4, 8, 16)
do
	local px, pz, pr = Rota.ponto(1025.5, "A")
	parede.CFrame = CFrame.new(px - math.sin(math.rad(pr)) * 9, 4, pz + math.cos(math.rad(pr)) * 9) * CFrame.Angles(0, -math.rad(pr), 0)
end
local caixa = Instance.new("Model")
caixa.Name = "Muro"
parede.Parent = caixa
caixa.Parent = workspace.Mapa
ANDAR(2.2)
local M, muro = OnibusDados.CASCO, Caminho.solido(parede.CFrame, parede.Size)
local function noMuro()
	local c = Onibus.chassi.CFrame
	return CRUZA(muro, c.Position.X, c.Position.Z, M[3] / 2, M[1] / 2, c.LookVector.X, c.LookVector.Z)
end
Pil.limpar()
TECLA("W", true)
local re, smin, bate, ultimo = false, 1e9, 0, Onibus.chassi.CFrame
local passou = ATE(40, function()
	if noMuro() then -- a parede segura o ônibus (o simulador não tem colisão)
		if smin < 990 then bate = bate + 1 end -- antes da ré ele nasceu colado nela
		Onibus.chassi.CFrame = ultimo
		Onibus.chassi.AssemblyLinearVelocity = Vector3.new()
	else ultimo = Onibus.chassi.CFrame end
	if Pil.situacao().manobra then re = true end
	local s = onde()
	smin = math.min(smin, s)
	return s > 1090
end, 1 / 60)
check(re and smin < 994, string.format("de cara para a parede, dá ré sozinho (até s %.0f)", smin))
check(passou and bate == 0, string.format("e passa pelo lado sem encostar (%d toques, s %.0f)", bate, onde()))
caixa:Destroy()

-- ré na mão continua valendo, e o volante mantém o ônibus na estrada
freia()
poe(1200, "A")
TECLA("S", true) ANDAR(4)
local s3, d3 = onde()
check(D.re and s3 < 1175 and math.abs(d3 - Caminho.FAIXA) < 1.5, string.format("segurar o freio dá ré reto: s %.0f, %.1f do meio", s3, d3))
solta("S") ANDAR(1.5)

-- largou o volante: tudo que era do motorista some; quem voltar começa de novo
freia()
PEDE(A, "levanta") ANDAR(0.4)
check(not N.dirigindo() and Pil.plano == nil and Pil.escolha == nil, "saiu do volante: sem plano e sem escolha na tela")
USAR(A, "DIRIGIR") ANDAR(0.4)
Onibus.freioDeMao(false)
TECLA("W", true) ANDAR(1.5) solta("W")
check(N.dirigindo() and Pil.plano ~= nil and D.v > 5, "voltou para o volante e o ônibus anda de novo")

-- controle: o analógico escolhe
freia()
APARELHO("controle", 1920, 1080, 58)
ANDAR(0.6)
local function eixo(nome, ax, az) FIRE(UIS.InputChanged, { KeyCode = Enum.KeyCode[nome], UserInputType = Enum.UserInputType.Gamepad1, Position = Vector3.new(ax or 0, 0, az or 0) }, false) end
poe(400)
eixo("ButtonR2", 0, 1) ANDAR(1)
check(Pil.escolha ~= nil and D.v > 6, "no controle, só o gatilho: anda e mostra a escolha")
eixo("Thumbstick1", 0.9) ANDAR(0.3) eixo("Thumbstick1", 0) ANDAR(0.1)
check(EST("Rumo") == "B", "analógico para a direita escolhe o MERCADO")
eixo("Thumbstick1", -0.9) ANDAR(0.3) eixo("Thumbstick1", 0) ANDAR(0.1)
check(EST("Rumo") == "A", "para a esquerda, o POSTO")
eixo("ButtonR2", 0, 0)

-- celular: desligar nas opções traz as setas; ligar de novo tira
APARELHO("toque", 873, 393, 58)
ANDAR(0.6)
check(GUI("Pedal_esq") == nil and GUI("Pedal_acel") ~= nil, "no celular, direção automática: sem setas")
N.opcao("automatica", false) ANDAR(0.3)
check(GUI("Pedal_esq") ~= nil and GUI("Pedal_dir") ~= nil and not (GUI("Escolha") and GUI("Escolha").Visible), "desligada nas opções: as setas voltam")
E.toque.acel, E.toque.dir = true, true
ANDAR(1.2)
check(D.volante > 0.5, "e quem vira é o jogador")
E.toque.acel, E.toque.dir = false, false
N.opcao("automatica", true) ANDAR(0.3)
check(GUI("Pedal_esq") == nil, "ligada de novo: as setas somem")

-- viagem nova: as escolhas da anterior não valem mais
poe(1330, "A")
E.toque.acel = true ANDAR(0.6)
check(Pil.escolha ~= nil and Pil.escolha.sel == "b", "nesta viagem ele já tinha escolhido SEGUIR")
E.toque.acel = false
CLI("Piloto").zerar()
Onibus.freioDeMao(false)
E.toque.acel = true ANDAR(0.6)
check(Pil.escolha ~= nil and Pil.escolha.sel == "a", "zerado para a viagem nova: volta a parar")
E.toque.acel = false

-- dar ré até a parada que já ficou para trás não apaga o diesel que o grupo pôs no tanque
poe(1870, "A") ANDAR(0.3)
Lugares.aoAbastecer(nil, 20) ANDAR(0.3) -- o que a bomba e o bocal avisam
check(EST("Litros") == 20 and EST("Precisa") == 20, "abasteceu na primeira parada: " .. EST("Litros") .. " de " .. EST("Precisa"))
poe(2300, "A") ANDAR(0.3)
poe(1900, "A") ANDAR(0.3)
check(EST("Litros") == 20 and EST("Precisa") == 20, "voltou de ré: a conta continua " .. EST("Litros") .. " de " .. EST("Precisa"))
E.toque.acel = false
local l = {}
for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) end
check(#l == 0 and #ERRORS == 0, "nenhuma falha no aparelho nem no servidor " .. table.concat(l, " | ") .. table.concat(ERRORS, " | "):sub(1, 300))
FIM()
