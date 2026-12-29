-- WILD-PESCA: save versionado (Shared/Esquema) e PlayerData: migração v0 -> v1, conserto de campos ruins, save de
-- versão futura não é sobrescrito, tentativas na falha do DataStore, trava de sessão, dados temporários.
dofile("tests/comum.lua")
local Esquema = require(SHARED.Esquema)
local PD = require(MODS.PlayerData)
-- migração
local novo, e0 = Esquema.migrar(nil)
check(e0 == "novo" and novo.versao == Esquema.VERSAO and novo.dinheiro == 0 and next(novo.peixes) == nil, "nil -> save novo")
local v0 = { dinheiro = 150.7, xp = "x", peixes = { a = { e = "carpa", p = 3, c = 55, r = 1, t = 1 }, b = { e = "dragao", p = 1, c = 1, r = 1 },
	c = { e = "carpa", p = -2, c = 1, r = 1 }, d = { e = "carpa", p = 2, c = 50, r = 99 } }, recordes = { carpa = 3, ruim = "x" } }
local m, e1 = Esquema.migrar(v0)
check(e1 == "ok" and m.versao == Esquema.VERSAO, "v0 (sem versão) -> versão atual")
check(m.dinheiro == 150 and m.xp == 0, "dinheiro arredondado, xp inválido zerado")
check(m.peixes.a and m.peixes.a.f == false and not m.peixes.b and not m.peixes.c and not m.peixes.d, "peixes inválidos removidos, válidos mantidos")
check(m.recordes.carpa == 3 and m.recordes.ruim == nil and m.stats.capturas == 0 and m.prefs.protegerRaros == true, "campos novos completados")
local m2 = Esquema.migrar(m)
check(m2.peixes.a and m2.dinheiro == 150, "migrar é idempotente")
local futuro = { versao = 99, dinheiro = 5, campoNovo = true }
local mf, ef = Esquema.migrar(futuro)
check(ef == "futuro" and mf.campoNovo == true and mf.versao == 99, "versão futura intacta")
check(Esquema.migrar({ dinheiro = -5 }).dinheiro == 0, "dinheiro negativo zerado")
-- PlayerData com DataStore em memória
local store = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return store end
PD.iniciar({ esperar = function() end })
local p1 = NOVO_JOGADOR(1, "A")
store.falhar = 2
local d = PD.carregar(p1)
check(d and PD.podeSalvar(p1), "carrega depois de 2 falhas (tentativas)")
PD.addDinheiro(p1, 100)
check(PD.addDinheiro(p1, -500) == false and d.dinheiro == 100, "não fica negativo")
local uid = PD.addPeixe(p1, { especie = "carpa", raridade = 1, peso = 3.5, comp = 57 })
check(uid and d.peixes[uid] and d.recordes.carpa == 3.5, "peixe no save")
check(PD.addPeixe(p1, { especie = "nada", raridade = 1, peso = 1, comp = 1 }) == nil, "peixe inválido recusado")
store.falhar = 1
check(PD.salvar(p1) == true and store.dados.J_1.dinheiro == 100 and store.dados.J_1.lockServer ~= nil, "salva com nova tentativa e trava")
PD.soltar(p1)
check(store.dados.J_1.lockServer == nil and PD.get(p1) == nil, "saída solta a trava")
-- falha total: temporário, nunca salva
local p2 = NOVO_JOGADOR(2, "B")
store.falhar = math.huge
local d2 = PD.carregar(p2)
store.falhar = 0
check(d2 and not PD.podeSalvar(p2) and PD.salvar(p2) == false and store.dados.J_2 == nil, "DataStore fora: dados temporários, sem salvar")
-- save futuro não é sobrescrito
store.dados.J_3 = { versao = 99, dinheiro = 7 }
local p3 = NOVO_JOGADOR(3, "C")
PD.carregar(p3)
check(not PD.podeSalvar(p3) and PD.salvar(p3) == false and store.dados.J_3.versao == 99, "save de versão futura não é sobrescrito")
-- trava de outro servidor recente: espera e carrega assim mesmo
store.dados.J_4 = { versao = 1, dinheiro = 9, lockServer = "outro", lockTime = os.time() }
local p4 = NOVO_JOGADOR(4, "D")
local antes = store.chamadas
local d4 = PD.carregar(p4)
check(d4 and d4.dinheiro == 9 and store.chamadas - antes == PD.TRAVA.TENTATIVAS, "trava de outro servidor: relê e carrega")
-- resumo para o cliente
local r = PD.resumo(p4)
check(r and r.nivel == 1 and r.max == require(SHARED.Config).INVENTARIO.MAX, "resumo com nível e capacidade")
FIM()
