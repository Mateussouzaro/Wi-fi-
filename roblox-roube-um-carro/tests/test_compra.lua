-- Etapa C (ROUBE-C): compra na esteira, concessionária e upgrades; exploits de compra e de remotos.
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
local A, B = JOGADOR(1), JOGADOR(2)
local dA = DADOS(A)
check(dA.dinheiro == 250 and NCARROS(dA) == 1 and dA.upgrades.expansao == 1 and dA.upgrades.vagas == 10, "novo: 250, Bolinha, expansão P, 10 vagas")
local E = C.esteira
local def = CarCatalog.get("chiclete")
local u = E.spawnar(MOCK_TIME, def)
local preco = Economia.preco(def)
check(preco >= 100 and preco <= 200, "Comum custa 100–200 (fórmula)")
local pos = u.model:GetPivot().Position
IR(A, pos) IR(B, pos)
-- corrida: o prompt dos dois no mesmo instante
local okA, uidA = E.comprar(A, u.id)
local okB, motB = E.comprar(B, u.id)
check(okA and type(uidA) == "string", "A compra")
check(not okB and motB == "vendido", "B chega depois: vendido")
check(dA.dinheiro == 250 - preco, "cobrou uma vez")
check(NCARROS(dA) == 2 and dA.carros[uidA].vaga == 2, "carro na vaga 2")
check(C.garagens.carro(uidA) ~= nil and C.garagens.carro(uidA).model:GetAttribute("Uid") == uidA, "Model na vaga com Uid")
check(DADOS(B).dinheiro == 250 and NCARROS(DADOS(B)) == 1, "B não pagou nada")
-- item 3 (acabamento): o servidor põe o carro JÁ na vaga e só marca de onde ele veio (o cliente anima)
do
	local cm = C.garagens.carro(uidA).model
	local h = C.garagens.de(A)
	check(cm:GetAttribute("ChegadaTipo") == "esteira", "chegada: tipo esteira")
	check(near((cm:GetAttribute("ChegadaDe") - pos).Magnitude, 0, 0.01), "chegada: origem = unidade na esteira")
	check(near((cm:GetAttribute("ChegadaPortao") - h.entrada.Position).Magnitude, 0, 0.01), "chegada: passa pelo portão")
	check(cm:GetAttribute("ChegadaEm") == MOCK_TIME, "chegada: hora do servidor")
	check(near((cm:GetPivot().Position - h.vagas[2].cf.Position).Magnitude, 0, 2.5), "servidor: carro já na vaga (CFrame final)")
end
check(#dA.historico == 1 and dA.historico[1].id == "chiclete" and dA.historico[1].preco == preco, "histórico de compras")
check(ENVIOS("Venda") == 1, "Venda a todos")
check(dA.conquistas.primeira_compra and dA.xp == 10, "conquista + XP de compra")
check(E.unidades()[u.id] == nil, "unidade saiu da esteira")
check(select(2, E.comprar(B, u.id)) == "vendido", "unidade que já saiu: vendido")
-- sem dinheiro
local caro = E.spawnar(MOCK_TIME, CarCatalog.get("relampago"))
IR(B, caro.model:GetPivot().Position)
local ok, mot = E.comprar(B, caro.id)
check(not ok and mot == "sem_dinheiro" and not caro.vendida and DADOS(B).dinheiro == 250, "sem dinheiro: recusa e destrava")
-- de longe (teleporte / prompt de longe)
local barato = E.spawnar(MOCK_TIME, CarCatalog.get("bolinha"))
IR(B, barato.model:GetPivot().Position + Vector3.new(0, 0, 80))
ok, mot = INV(B, "Comprar", barato.id)
check(not ok and mot == "longe" and not barato.vendida, "comprar de longe: longe")
-- garagem cheia
for n = 3, 10 do C.dados.addCarro(A, "bolinha", n) end
MAIS_TEMPO(1)
dA.dinheiro = 1000
IR(A, barato.model:GetPivot().Position)
ok, mot = E.comprar(A, barato.id)
check(not ok and mot == "garagem_cheia" and not barato.vendida, "garagem cheia: recusa e destrava")
-- argumentos ruins no remoto
check(select(2, INV(B, "Comprar", "1")) == "invalido", "tipo errado")
check(select(2, INV(B, "Comprar", 0 / 0)) == "invalido", "NaN")
check(select(2, INV(B, "Comprar", 1, 2)) == "invalido", "argumento a mais")
check(select(2, INV(B, "Comprar", 99999)) == "vendido", "unidade inexistente")
-- spam
MAIS_TEMPO(2)
local recusas = 0
for _ = 1, 25 do if select(2, INV(B, "PedirEstado")) == "recarga" then recusas = recusas + 1 end end
check(recusas == 15, "spam: só 10 remotos por segundo (" .. recusas .. ")")
MAIS_TEMPO(1)
local okE, est = INV(B, "PedirEstado")
check(okE and est.dinheiro == 250 and est.tetoVagas == 10 and est.nivel == 1 and est.novatoAte ~= nil, "PedirEstado depois da janela")
-- concessionária
local Conc = C.conc
AVANCAR(0.5)
local estq = Conc.estoque()
check(#estq == Conc.AJUSTES.QTD + 3, "estoque: " .. Conc.AJUSTES.QTD .. " + 3 Secretos")
check(type(S.mapa.areas.concessionaria:GetAttribute("Estoque")) == "string", "estoque publicado no atributo")
local it = estq[1]
dA.dinheiro = it.preco + 5
for uid, c in pairs(dA.carros) do if c.vaga > 2 then dA.carros[uid] = nil end end
IR(A, Vector3.new(0, 3, 0))
check(select(2, Conc.comprar(A, it.carroId)) == "longe", "concessionária: fora da área")
IR(A, S.mapa.areas.concessionaria.Position)
ok, mot = INV(A, "ComprarConcessionaria", it.carroId)
check(ok and dA.dinheiro == 5, "concessionária: compra (" .. tostring(mot) .. ")")
check(dA.historico[#dA.historico].origem == "concessionaria", "histórico com origem")
local sec = estq[#estq]
dA.dinheiro = sec.preco
IR(A, S.mapa.areas.secreta.Position)
check(select(2, Conc.comprar(A, sec.carroId)) == "invalido", "área secreta trancada (nível baixo)")
dA.conquistas.primeiro_lendario = true
check(Conc.comprar(A, sec.carroId) == true, "área secreta liberada por conquista")
check(select(2, Conc.comprar(A, "nao_existe")) == "invalido", "carro fora do estoque")
-- Concessionária Especial: 1 Limitada por servidor
C.eventos.forcar("concessionaria_especial")
AVANCAR(0.5)
local lim
for _, x in ipairs(Conc.estoque()) do if x.limitada then lim = x end end
check(lim ~= nil, "evento especial: Limitada no estoque")
DADOS(B).dinheiro = lim.preco * 2
IR(B, S.mapa.areas.concessionaria.Position)
check(Conc.comprar(B, lim.carroId) == true, "B compra a Limitada")
check(DADOS(B).conquistas.carro_de_evento, "conquista carro de evento")
check(select(2, Conc.comprar(B, lim.carroId)) == "invalido", "Limitada saiu do estoque (1 por servidor)")
C.eventos.forcar(nil)
-- upgrades
local U = C.upgrades
dA.dinheiro = 0
check(select(2, INV(A, "ComprarUpgrade", "vaga")) == "maximo", "vaga 11 precisa da expansão M")
check(select(2, INV(A, "ComprarUpgrade", "expansao")) == "sem_dinheiro", "expansão sem dinheiro")
dA.dinheiro = 750000 + Economia.custoVaga(11)
check(INV(A, "ComprarUpgrade", "expansao") == true and dA.upgrades.expansao == 2, "expansão M")
check(INV(A, "ComprarUpgrade", "vaga") == true and dA.upgrades.vagas == 11 and dA.dinheiro == 0, "vaga 11 pelo custo da fórmula")
local h = C.garagens.de(A)
check(h.expansao.nivel() == 2 and h.vagas[11].part:GetAttribute("Aberta") == true and h.vagas[12].part:GetAttribute("Aberta") == false, "garagem mostra vagas abertas")
dA.dinheiro = 2000 + 5000 + 1000
check(INV(A, "ComprarUpgrade", "portao") == true and dA.upgrades.portao == 1, "portão 1")
check(INV(A, "ComprarUpgrade", "bonusRenda") == true and dA.upgrades.bonusRenda == 1, "bônus de renda 1")
check(INV(A, "ComprarUpgrade", "decoracao", "vaso") == true and dA.upgrades.decoracao.vaso, "decoração")
check(select(2, INV(A, "ComprarUpgrade", "decoracao", "vaso")) == "maximo", "decoração repetida")
check(h.model:GetAttribute("Decoracao") == "vaso", "atributo de decoração")
check(select(2, INV(A, "ComprarUpgrade", "foguete")) == "invalido", "tipo de upgrade inválido")
MAIS_TEMPO(1)
dA.dinheiro = 1000
check(INV(A, "ComprarUpgrade", "iluminacao", "neon_azul") == true and dA.upgrades.iluminacao == 1, "iluminação")
do
	local gm = S.garagens[1] and S.ctx.garagens.de(A)
	check(gm and gm.visual.iluminacao() == 1 and gm.model.Iluminacao:FindFirstChild("Luminaria") ~= nil, "compra de iluminação acende a garagem")
	check(gm and gm.model.Decoracao:FindFirstChild("Deco_vaso") ~= nil, "decoração comprada aparece na garagem")
end
local custoEsc = Economia.custoEscudo(C.renda.porSeg(A))
dA.dinheiro = custoEsc
check(INV(A, "ComprarUpgrade", "escudo") == true and dA.dinheiro == 0, "escudo pelo custo max(1000, 120 × renda/s)")
check(select(2, INV(A, "ComprarUpgrade", "escudo")) == "recarga", "escudo em recarga (10 min)")
FIM()
