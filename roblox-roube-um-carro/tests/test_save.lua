-- Etapa C (ROUBE-C): save — primeira entrada, trava de sessão, falha de DataStore, recibos, e cenário de 3 jogadores.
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
local PD = C.dados
-- primeira entrada e saída
local A = JOGADOR(1)
local dA = DADOS(A)
check(dA.presenteDado and dA.dinheiro == 250 and NCARROS(dA) == 1, "presente: 250 + Bolinha")
check(PD.podeSalvar(A), "pode salvar")
check(C.garagens.de(A).model:GetAttribute("DonoId") == 1 and C.garagens.de(A).placa.Text == "J1", "garagem atribuída")
local uidA = UIDS(dA)[1]
SAIR(A)
local s = STORE.dados["J_1"]
check(s and s.lockServer == nil and s.carros[uidA] and s.dinheiro == 250, "save de saída solta a trava")
check(C.garagens.handles()[1].model:GetAttribute("DonoId") == 0, "garagem liberada")
-- volta: carrega o mesmo (sem renda offline: relógio de parede fora do teste)
s.ultimaSaida = os.time() + 3600
A = JOGADOR(1)
check(DADOS(A).carros[uidA] ~= nil and NCARROS(DADOS(A)) == 1 and DADOS(A).dinheiro == 250, "volta com o mesmo save (sem novo presente)")
SAIR(A)
-- falha ao carregar: dados temporários, nada salvo
STORE.falhar = 3
local dinheiroReal = STORE.dados["J_1"].dinheiro
A = JOGADOR(1)
check(not PD.podeSalvar(A), "falhou 3 vezes: temporário")
DADOS(A).dinheiro = 999999
SAIR(A)
check(STORE.dados["J_1"].dinheiro == dinheiroReal, "temporário não sobrescreve o save")
-- falha de 2 vezes: a 3ª tentativa carrega
STORE.falhar = 2
A = JOGADOR(1)
check(PD.podeSalvar(A) and DADOS(A).carros[uidA], "retentativa carrega")
SAIR(A)
-- trava de outro servidor: espera e carrega
STORE.dados["J_1"].lockServer = "outro"
STORE.dados["J_1"].lockTime = os.time()
local ch0 = STORE.chamadas
A = JOGADOR(1)
check(STORE.chamadas - ch0 >= PD.TRAVA.TENTATIVAS and PD.podeSalvar(A), "trava de sessão: relê antes de carregar")
-- falha ao salvar: devolve false, mantém pendentes
local uidX = C.garagens.adicionarCarro(A, "pastel")
PD.tirarCarro(A, uidX)
STORE.falhar = 1
check(PD.salvar(A) == false and DADOS(A).removidosPendentes[uidX], "save falhou: pendente continua")
check(PD.salvar(A) == true and DADOS(A).removidosPendentes[uidX] == nil, "save ok limpa pendentes")
-- uid pendente no save não volta
STORE.dados["J_1"].carros["fantasma"] = { id = "bolinha", vaga = 5 }
STORE.dados["J_1"].removidosPendentes["fantasma"] = true
SAIR(A)
STORE.dados["J_1"].carros["fantasma"] = { id = "bolinha", vaga = 5 }
STORE.dados["J_1"].removidosPendentes["fantasma"] = true
A = JOGADOR(1)
check(DADOS(A).carros["fantasma"] == nil, "uid removido pendente não conta")
-- save antigo (expansão 0, 6 vagas) sobe para a expansão P
SAIR(A)
STORE.dados["J_1"].upgrades.expansao = 0
STORE.dados["J_1"].upgrades.vagas = 6
A = JOGADOR(1)
check(DADOS(A).upgrades.expansao == 1 and DADOS(A).upgrades.vagas == 10, "save antigo ganha a expansão inicial")
-- recibos Robux
local Ids = require(SHARED.Ids)
Ids.produtos.escudo = 777
local D = Enum.ProductPurchaseDecision
local info = { PlayerId = 1, ProductId = 777, PurchaseId = "r1" }
check(C.robux.processarRecibo(info) == D.PurchaseGranted and DADOS(A).recibos.r1, "recibo entregue e salvo")
check(STORE.dados["J_1"].recibos.r1 == true, "recibo no save")
check(C.robux.processarRecibo(info) == D.PurchaseGranted, "recibo repetido não dá de novo")
STORE.falhar = 1
check(C.robux.processarRecibo({ PlayerId = 1, ProductId = 777, PurchaseId = "r2" }) == D.NotProcessedYet, "save falhou: NotProcessedYet")
check(C.robux.processarRecibo({ PlayerId = 1, ProductId = 1, PurchaseId = "r3" }) == D.NotProcessedYet, "produto desconhecido")
Ids.produtos.escudo = 0
-- MudarPref
MAIS_TEMPO(1)
check(INV(A, "MudarPref", "graficos", "baixo") == true and DADOS(A).prefs.graficos == "baixo", "pref válida")
check(select(2, INV(A, "MudarPref", "graficos", "ultra")) == "invalido", "valor inválido")
check(select(2, INV(A, "MudarPref", "dinheiro", 5)) == "invalido", "chave inválida")
-- BindToClose
DADOS(A).dinheiro = 4321
PD.fecharTodos(1)
check(STORE.dados["J_1"].dinheiro == 4321, "BindToClose salva todos")
SAIR(A)

-- ======================== cenário de 3 jogadores: comprar, render, roubar, defender, sair e voltar
local P = { JOGADOR(11), JOGADOR(12), JOGADOR(13) }
for _, p in ipairs(P) do DADOS(p).tempoJogo = 1000 DADOS(p).dinheiro = 5000 end
local E = C.esteira
local compras = 0
for i, p in ipairs(P) do
	local u = E.spawnar(MOCK_TIME, CarCatalog.get("sabia"))
	IR(p, u.model:GetPivot().Position)
	if E.comprar(p, u.id) then compras = compras + 1 end
	IR(p, CASA(p))
end
check(compras == 3, "3 compras")
AVANCAR(15)
for _, p in ipairs(P) do check(DADOS(p).stats.rendaAcumulada > 0, "rendeu " .. p.Name) end
-- 13 rouba o sabiá de 11
local vit, lad, def = P[1], P[3], P[2]
local alvo
for uid, c in pairs(DADOS(vit).carros) do if c.id == "sabia" then alvo = uid end end
IR(lad, POSCARRO(alvo))
local ok, t = INV(lad, "IniciarRoubo", alvo)
AVANCAR(t + 0.5)
AVANCAR(25)
IR(lad, CASA(lad))
AVANCAR(0.5)
check(DADOS(lad).carros[alvo] and not DADOS(vit).carros[alvo], "roubo completo no cenário")
-- 11 rouba de volta? protegido não — 12 tenta roubar de 13 e 13 defende encostando
MAIS_TEMPO(30)
local alvo2
for uid, c in pairs(DADOS(lad).carros) do if c.id == "sabia" and uid ~= alvo then alvo2 = uid end end
IR(def, POSCARRO(alvo2))
ok, t = INV(def, "IniciarRoubo", alvo2)
AVANCAR(t + 0.5)
IR(def, Vector3.new(0, 3, 20))
IR(lad, Vector3.new(1, 3, 20))
AVANCAR(0.5)
check(DADOS(lad).carros[alvo2] and DADOS(lad).stats.defesas == 1, "defesa no cenário")
-- todos saem e voltam
local antes = {}
for _, p in ipairs(P) do antes[p.UserId] = { n = NCARROS(DADOS(p)), uids = UIDS(DADOS(p)) } end
for _, p in ipairs(P) do SAIR(p) end
local vistos, dup = {}, false
for _, sv in pairs(STORE.dados) do
	for uid in pairs(sv.carros) do if vistos[uid] then dup = true end vistos[uid] = true end
end
check(not dup, "nenhum uid em dois saves")
local Q = { JOGADOR(11), JOGADOR(12), JOGADOR(13) }
for _, p in ipairs(Q) do
	check(NCARROS(DADOS(p)) == antes[p.UserId].n, "volta com os mesmos carros " .. p.Name)
	for _, uid in ipairs(antes[p.UserId].uids) do check(DADOS(p).carros[uid] ~= nil, "uid carregado") end
end
check(DADOS(Q[3]).carros[alvo] ~= nil and DADOS(Q[1]).carros[alvo] == nil, "carro roubado continua com o ladrão")
FIM()
