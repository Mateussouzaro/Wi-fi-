-- Etapa C (ROUBE-C): renda — cofre por segundo, coleta automática/tapete/remoto, multiplicadores, offline, Robux.
-- Montagem comum (etapa C): servidor inteiro (Main.server) com DataStore em memória e relógio MOCK_TIME.
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
MOCK_TIME = 1000
LIGAR_V1() -- módulos da v1 preservados (desligados no jogo v2 por Config.RECURSOS; ROUBE-V2-G1.0)
S = RUNSCRIPT("tests/_lua/ServerScriptService/Main.lua", Instance.new("Script"))
C = S.ctx
C.rodar = function(f, ...) f(...) end
C.log = {}
Config = require(SHARED.Config)
Economia = require(SHARED.Economia)
CarCatalog = require(SHARED.CarCatalog)
function CORPO(plr, pos)
	local ch = Instance.new("Model")
	ch.Name = plr.Name
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(pos or Vector3.new(0, 3, -215))
	hrp.Parent = ch
	local h = Instance.new("Humanoid")
	h.WalkSpeed = 16
	h.Health = 100
	h.Parent = ch
	ch.Parent = workspace
	plr.Character = ch
	return ch
end
function IR(plr, pos) plr.Character.HumanoidRootPart.CFrame = CFrame.new(pos) end
function AVANCAR(seg, dt)
	dt = dt or 0.5
	for _ = 1, math.floor(seg / dt + 0.5) do
		MOCK_TIME = MOCK_TIME + dt
		S.passo(dt)
	end
end
function INV(plr, nome, ...) return S.remotos[nome].OnServerInvoke(plr, ...) end
function ENVIOS(nome, plr)
	local n = 0
	for _, e in ipairs(C.log) do if e.nome == nome and (plr == nil or e.plr == plr) then n = n + 1 end end
	return n
end
function DADOS(plr) return C.dados.get(plr) end
function UIDS(d) local t = {} for uid in pairs(d.carros) do table.insert(t, uid) end return t end
function NCARROS(d) local n = 0 for _ in pairs(d.carros) do n = n + 1 end return n end
function POSCARRO(uid) return C.garagens.carro(uid).model:GetPivot().Position + Vector3.new(0, 1, 0) end
function CASA(plr) return C.garagens.nascimento(plr).Position end
function JOGADOR(id, veterano)
	local p = NOVO_JOGADOR(id, "J" .. id)
	CORPO(p, CASA(p))
	if veterano then DADOS(p).tempoJogo = 1000 end
	return p
end
function MAIS_TEMPO(seg) MOCK_TIME = MOCK_TIME + seg end
-- ---------------------------------------------------------------- fim da montagem comum
local A = JOGADOR(1)
local dA = DADOS(A)
local R = C.renda
local bol = CarCatalog.get("bolinha")
local esperado = Economia.rendaTotal({ carros = { bol }, bonusRenda = 0, nivel = 1 })
check(R.porSeg(A) == esperado and esperado == 5, "renda bate com a fórmula (Bolinha = 5/s)")
AVANCAR(1)
check(R.cofre(A) == esperado, "1 s: cofre")
check(C.garagens.de(A).dinheiroGui.Text ~= "", "placa de dinheiro")
local antes = dA.dinheiro
AVANCAR(14)
check(R.cofre(A) == 0 and dA.dinheiro == antes + 15 * esperado, "coleta automática aos 15 s")
check(ENVIOS("Coleta", A) == 1, "Coleta (chuva de moedas)")
AVANCAR(3)
local ok, v = INV(A, "Coletar")
check(ok and v == 3 * esperado, "remoto Coletar")
AVANCAR(2)
FIRE(C.garagens.de(A).tapetes.coleta.Touched, A.Character.HumanoidRootPart)
check(R.cofre(A) == 0 and dA.stats.rendaAcumulada == 20 * esperado, "tapete coleta")
-- outro jogador no tapete não coleta
local B = JOGADOR(2)
AVANCAR(1)
FIRE(C.garagens.de(A).tapetes.coleta.Touched, B.Character.HumanoidRootPart)
check(R.cofre(A) == esperado, "tapete alheio não coleta")
-- multiplicadores
for n = 2, 6 do C.dados.addCarro(A, "pastel", n) end
local defs = { bol }
for _ = 2, 6 do table.insert(defs, CarCatalog.get("pastel")) end
dA.upgrades.bonusRenda = 3
dA.xp = Economia.xpParaNivel(10)
check(R.porSeg(A) == Economia.rendaTotal({ carros = defs, bonusRenda = 3, nivel = 10 }), "bônus de renda e nível")
local semEv = R.porSeg(A)
C.eventos.forcar("dinheiro_dobro")
check(R.porSeg(A) == Economia.rendaTotal({ carros = defs, bonusRenda = 3, nivel = 10, multEvento = 2 }), "Dinheiro em Dobro ×2")
C.eventos.forcar(nil)
C.robux.aplicar(A, "dinheiro_dobro")
check(R.porSeg(A) == Economia.rendaTotal({ carros = defs, bonusRenda = 3, nivel = 10, multRobux = 2 }), "produto Robux ×2")
MAIS_TEMPO(901)
check(R.porSeg(A) == semEv, "×2 do Robux acaba em 15 min")
-- prêmio do tapete do evento
C.eventos.forcar("lendarios")
local d0 = dA.dinheiro
FIRE(C.garagens.de(A).tapetes.evento.Touched, A.Character.HumanoidRootPart)
check(dA.dinheiro == d0 + 60 * R.porSeg(A), "prêmio do evento: 60 × renda/s")
FIRE(C.garagens.de(A).tapetes.evento.Touched, A.Character.HumanoidRootPart)
check(dA.dinheiro == d0 + 60 * R.porSeg(A), "prêmio uma vez por evento")
C.eventos.forcar("dinheiro_dobro")
FIRE(C.garagens.de(A).tapetes.evento.Touched, A.Character.HumanoidRootPart)
check(dA.conquistas.chuva_de_grana, "Dinheiro em Dobro: conquista Chuva de Grana")
C.eventos.forcar(nil)
-- tempo de jogo, XP por minuto
local t0, xp0 = dA.tempoJogo, dA.xp
AVANCAR(60, 1)
check(near(dA.tempoJogo, t0 + 60, 0.01) and dA.xp == xp0 + 5, "tempo de jogo e 5 XP/min")
check(A.leaderstats["Renda/s"].Value == R.porSeg(A), "leaderstats Renda/s")
-- leaderstat Dinheiro (aba Dinheiro do Ranking aparece sozinha)
check(A.leaderstats:FindFirstChild("Dinheiro") ~= nil, "leaderstats tem Dinheiro")
check(A.leaderstats.Dinheiro.Value == math.floor(dA.dinheiro), "Dinheiro = saldo do save")
C.dados.addDinheiro(A, 1234)
AVANCAR(0.1, 0.1)
check(A.leaderstats.Dinheiro.Value == math.floor(dA.dinheiro), "Dinheiro acompanha o saldo no passo seguinte")
check(A.leaderstats.Dinheiro.ClassName == "IntValue" and A.leaderstats.Roubos ~= nil, "Dinheiro é IntValue, Roubos continua")
-- offline: sai e volta 1 h depois
local rps = R.porSeg(A)
SAIR(A)
local salvo = STORE.dados["J_1"]
check(salvo and salvo.ultimaSaida > 0, "saída grava ultimaSaida")
salvo.ultimaSaida = salvo.ultimaSaida - 3600
local dinheiroSalvo = salvo.dinheiro
local A2 = NOVO_JOGADOR(1, "J1")
local esperadoOff = Economia.offline(Economia.rendaTotal({ carros = defs, bonusRenda = 3, nivel = Economia.nivelDeXP(salvo.xp) }), 3600)
check(DADOS(A2).dinheiro >= dinheiroSalvo + esperadoOff and DADOS(A2).dinheiro <= dinheiroSalvo + esperadoOff + rps, "renda offline: renda × 1 h × 0,25")
-- eventos: rodízio e aviso 30 s antes
C.log = {}
MOCK_TIME = 1000 + Config.EVENTOS.INTERVALO - 29
S.passo(0)
check(ENVIOS("Aviso") >= 1, "aviso 30 s antes do evento")
MOCK_TIME = 1000 + Config.EVENTOS.INTERVALO + 1
S.passo(0)
check(C.eventos.atual() == Config.EVENTOS.LISTA[1].id and ENVIOS("Evento") >= 1, "evento 1 começa aos 20 min e é anunciado")
MOCK_TIME = 1000 + Config.EVENTOS.INTERVALO + Config.EVENTOS.DURACAO + 1
S.passo(0)
check(C.eventos.atual() == nil, "acaba depois de 5 min")
MOCK_TIME = 1000 + 2 * Config.EVENTOS.INTERVALO + 1
S.passo(0)
check(C.eventos.atual() == "carros_secretos", "rodízio: Carros Secretos")
local porta = S.mapa.model:FindFirstChild("AreaSecreta", true).PortaSecreta
check(porta:GetAttribute("Trancada") == false and porta.CanCollide == false, "Carros Secretos abre a Área Secreta")
check(A2:GetAttribute("SecretaLiberada") == true, "jogador liberado para a área secreta no evento")
MOCK_TIME = 1000 + 2 * Config.EVENTOS.INTERVALO + Config.EVENTOS.DURACAO + 1
S.passo(0)
check(porta:GetAttribute("Trancada") == true, "porta tranca de novo")
FIM()
