-- Etapa C (ROUBE-C): proteções e recargas do roubo (vítima 45 s, par 120 s, ladrão 20 s, novato 10 min, escudo, portão).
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
local A, T, Z = JOGADOR(1, true), JOGADOR(2, true), JOGADOR(3, true)
local dA, dT = DADOS(A), DADOS(T)
local RB = C.roubo
local function tentar(ladrao, uid) IR(ladrao, POSCARRO(uid)) return INV(ladrao, "IniciarRoubo", uid) end
local function roubar(ladrao, uid)
	local ok, t = tentar(ladrao, uid)
	if not ok then return false, t end
	AVANCAR(t + 0.5)
	AVANCAR(30)
	IR(ladrao, CASA(ladrao))
	AVANCAR(0.5)
	return DADOS(ladrao).carros[uid] ~= nil
end
local u1 = UIDS(dA)[1]
local u2 = C.garagens.adicionarCarro(A, "pastel")
local u3 = C.garagens.adicionarCarro(A, "marmita")
-- recusas básicas
check(select(2, tentar(A, u1)) == "propria_garagem", "o próprio carro")
IR(A, Vector3.new(0, 3, -215)) -- o dono longe (encostar no ladrão impede o roubo)
IR(T, CASA(T))
check(select(2, INV(T, "IniciarRoubo", u1)) == "fora_da_garagem", "fora da garagem da vítima")
IR(T, POSCARRO(u1) + Vector3.new(0, 0, 25))
check(select(2, INV(T, "IniciarRoubo", u1)) == "longe", "longe do carro (> 12 studs)")
dT.tempoJogo = 10
check(select(2, tentar(T, u1)) == "conta_nova", "conta com < 1 min não rouba")
dT.tempoJogo = 1000
-- roubo ok -> proteções
check(roubar(T, u1) == true, "primeiro roubo")
check(select(2, tentar(Z, u2)) == "protegido", "vítima protegida 45 s")
AVANCAR(0.5)
check(C.garagens.de(A).protecao.ativa() == true and C.garagens.de(A).model:GetAttribute("EscudoAte") > MOCK_TIME, "campo de proteção visível")
check(select(2, tentar(T, u2)) == "recarga", "ladrão em recarga 20 s")
MAIS_TEMPO(46)
AVANCAR(0.5)
check(C.garagens.de(A).protecao.ativa() == false, "campo desliga")
check(select(2, tentar(T, u2)) == "mesma_vitima", "mesmo ladrão, mesma vítima: 120 s")
local okZ = tentar(Z, u2)
check(okZ == true, "outro ladrão pode depois de 45 s")
check(select(2, tentar(T, u2)) == "invalido", "carro já sendo roubado")
FIRE(S.remotos.SoltarRoubo.OnServerEvent, Z)
MAIS_TEMPO(80)
check(tentar(T, u2) == true, "depois de 120 s o par libera")
check(select(2, INV(T, "IniciarRoubo", u3)) == "ja_carregando" or select(2, INV(T, "IniciarRoubo", u3)) == "longe", "um roubo por vez")
FIRE(S.remotos.SoltarRoubo.OnServerEvent, T)
-- novato
local N = JOGADOR(4)
local un = UIDS(DADOS(N))[1]
MAIS_TEMPO(30)
check(select(2, tentar(T, un)) == "novato", "jogador novo protegido 10 min")
AVANCAR(0.5)
check(C.garagens.de(N).protecao.ativa() == true, "campo do novato visível")
local okE, est = INV(N, "PedirEstado")
check(okE and est.novatoAte and est.novatoAte > MOCK_TIME + 500, "Estado.novatoAte")
-- quem rouba perde a proteção de novato
local dN = DADOS(N)
dN.tempoJogo = 70
MAIS_TEMPO(30)
check(tentar(N, u3) == true and dN.perdeuNovato == true, "novato que rouba perde a proteção")
FIRE(S.remotos.SoltarRoubo.OnServerEvent, N)
MAIS_TEMPO(30)
check(tentar(T, un) == true, "agora pode ser roubado")
FIRE(S.remotos.SoltarRoubo.OnServerEvent, T)
-- escudo (produto/upgrade)
MAIS_TEMPO(30)
C.robux.aplicar(A, "escudo")
check(select(2, tentar(T, u3)) == "escudo", "escudo: 120 s sem roubo")
MAIS_TEMPO(121)
-- portão
check(select(2, INV(A, "TrancarPortao")) == "sem_portao", "trancar sem portão")
dA.dinheiro = 2000
MAIS_TEMPO(1)
INV(A, "ComprarUpgrade", "portao")
local okT, dur = INV(A, "TrancarPortao")
check(okT and dur == 30, "portão 1 tranca 30 s")
local h = C.garagens.de(A)
check(h.model:GetAttribute("Trancada") == true and h.portao.barreira.CanCollide == true, "barreira física")
check(select(2, tentar(T, u3)) == "portao_trancado", "portão trancado: recusa")
local pr = C.garagens.carro(u3).model.PrimaryPart.RoubarPrompt
check(pr.HoldDuration == 3 + 0.5 + 0.5, "portão +0,5 s no prompt")
AVANCAR(30.5)
check(h.model:GetAttribute("Trancada") == false, "destranca quando vence")
check(select(2, INV(A, "TrancarPortao")) == "recarga", "recarga de 20 s da trava")
AVANCAR(20)
check(INV(A, "TrancarPortao") == true, "trava de novo depois da recarga")
-- prompt do carro (segurar) leva ao mesmo fluxo
MAIS_TEMPO(31)
AVANCAR(0.5)
IR(Z, POSCARRO(u3))
MAIS_TEMPO(130)
PROMPT_SEGURAR(pr, Z, true)
check(RB.de(Z) and RB.de(Z).fase == "segurando", "PromptButtonHoldBegan começa")
PROMPT_SEGURAR(pr, Z, false)
check(RB.de(Z) == nil, "PromptButtonHoldEnded cancela")
FIM()
