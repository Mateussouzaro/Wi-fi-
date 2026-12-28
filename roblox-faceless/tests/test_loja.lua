-- FACELESS-LOJA: a loja por Robux no servidor. Regras puras (o que existe, o que muda), dinheiro (um recibo nunca se perde nem vale duas vezes, nem com a
-- gravação falhando, nem com dois servidores), renascimentos (a partida espera por quem pode usar) e cada vantagem dentro de uma partida de verdade.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local Config, R, P, Rodada = require(SHARED.Config), require(SHARED.LojaRegra), require(SHARED.Progresso), require(SHARED.Rodada)
local C, CC = Config.LOJA, Config.CAIDO
local IDS = { radar = 101, lanterna = 102, corrida = 103, renascer = 104, vip = 105, skins = 106, renascer1 = 107, pilhas3 = 108 }
local function perto(a, b, e) return math.abs(a - b) <= (e or 1e-6) end

-- 1. o que está à venda ---------------------------------------------------------------------------------------------------------------
check(not R.vende({}, C) and #R.catalogo({}, C) == 1 and R.catalogo({}, C)[1].chave == "megafone", "sem produto nenhum só sobra o megafone, que é de graça")
check(not R.vende({ radar = 0, vip = "99" }, C), "id vazio ou texto não vale")
local cat = R.catalogo(IDS, C)
check(#cat == #C.ORDEM and R.vende(IDS, C), "com os ids aparece tudo")
for i, x in ipairs(cat) do
	check(x.chave == C.ORDEM[i] and x.id == IDS[x.chave], x.chave .. " na ordem da vitrine")
	check(x.gratis or (x.preco >= 1 and x.preco == math.floor(x.preco)), x.chave .. ": preço inteiro")
	check(R.fixo(x.chave, C) == (x.preco ~= nil and x.conta == nil), x.chave .. ": fixo ou avulso")
end
local pedido = { radar = 30, corrida = 60, renascer = 75, lanterna = 45, vip = 99, skins = 35 } -- os preços que o dono pediu
for k, v in pairs(pedido) do check(C.ITENS[k].preco == v, k .. " custa " .. v .. " Robux") end
check(R.texto({ vip = true, radar = true, x = false }) == "radar,vip" and R.lista("radar,vip").vip and next(R.lista("")) == nil and next(R.lista(nil)) == nil, "lista de itens vira texto e volta")
check(R.podeVestir({}, "propria") and not R.podeVestir({}, "gerente") and R.podeVestir({ skins = true }, "gerente"), "uniforme só de quem comprou")
check(not R.podeVestir({ skins = true }, "honra") and R.podeVestir({ vip = true }, "honra") and not R.podeVestir({ vip = true }, "zelador"), "traje de honra é do VIP")
check(R.itemDe("propria") == nil and R.itemDe("rei") == nil and R.itemDe("honra") == "vip" and R.itemDe("mensageiro") == "skins", "que item libera cada roupa")
check(R.pele({ skins = true }, "rei") == "propria" and R.pele({}, "honra") == "propria" and R.pele({ skins = true }, "zelador") == "zelador", "roupa que não existe ou não é sua não veste")
local g0, v0, c0 = R.corrida(false, Config.JOGADOR, C)
local g1, v1, c1 = R.corrida(true, Config.JOGADOR, C)
check(g0 == Config.JOGADOR.FOLEGO_GASTO and v0 == Config.JOGADOR.FOLEGO_VOLTA and c0 == Config.JOGADOR.CORRER, "sem o item a corrida é a de sempre")
check(g1 < g0 and v1 > v0 and c1 > c0 and c1 < Config.JOGADOR.VEL_MAX * 0.7, "com ele cansa menos, recupera antes e corre um pouco mais")
check(c1 < Config.MONSTRO.VEL.ARRANQUE and c1 > Config.MONSTRO.VEL.CHASE * Config.DIFICULDADES.pesadelo.vel, "corre mais que ele na caça, mas o arranque dele ainda alcança")
local l1, vezes = R.lanterna(true, Config.LANTERNA, C)
check(l1.ALCANCE > Config.LANTERNA.ALCANCE and l1.BRILHO > Config.LANTERNA.BRILHO and vezes < 1 and #l1.COR == 3 and R.lanterna(false, Config.LANTERNA, C) == Config.LANTERNA, "a lanterna especial é mais forte e gasta menos")
-- ponteiro do radar: olhando para o norte (-z), leste fica à direita
local function pt(x, z, y) local g, d, a = R.ponteiro(Vector3.new(0, 3, 0), Vector3.new(0, 0, -1), Vector3.new(x, y or 0, z)) return g, d, a end
check(perto(pt(0, -10), 0) and perto(pt(10, 0), 90) and perto(pt(-10, 0), -90) and perto(math.abs((pt(0, 10))), 180), "ponteiro: frente, direita, esquerda e trás")
local _, d, andar = pt(3, 4, 14)
check(perto(d, 5) and andar == 1 and select(3, pt(3, 4, -14)) == -1 and select(3, pt(3, 4, 0)) == 0, "distância no plano e a seta de outro andar")
local olhar = Vector3.new(1, 0.4, 0) -- olhando para o leste, um pouco para cima
check(perto((R.ponteiro(Vector3.new(0, 0, 0), olhar, Vector3.new(20, 0, 0))), 0) and perto((R.ponteiro(Vector3.new(0, 0, 0), olhar, Vector3.new(0, 0, 20))), 90), "vira junto com a câmera")
check(R.bip(0, C) == C.RADAR.BIP[1] and perto(R.bip(C.RADAR.ALCANCE, C), C.RADAR.BIP[2]) and R.bip(20, C) < R.bip(60, C) and R.noRadar(C.RADAR.ALCANCE, C) and not R.noRadar(C.RADAR.ALCANCE + 1, C), "quanto mais perto, mais depressa apita")

-- 2. o dinheiro, puro -----------------------------------------------------------------------------------------------------------------
local function compra(id, chave)
	local it = C.ITENS[chave]
	return { id = id, item = chave, conta = it.conta, n = it.n, troca = (it.preco or 0) * C.DEVOLVE }
end
local r = P.sanear(nil)
check(next(r.itens) == nil and r.saldo.renascer == 0 and r.saldo.pilhas == 0 and #r.pagos == 0, "quem nunca comprou")
check(P.receber(r, compra("a", "radar")) == "novo" and r.itens.radar and r.fichas == 0, "compra fixa")
check(P.receber(r, compra("a", "radar")) == nil and r.fichas == 0 and #r.pagos == 1, "o mesmo recibo outra vez não faz nada")
check(P.receber(r, compra("b", "radar")) == "repetido" and r.fichas == 30 * C.DEVOLVE, "pagou de novo pelo que já tinha: vira fichas, nunca some")
check(P.receber(r, compra("c", "pilhas3")) == "novo" and r.saldo.pilhas == 3 and P.receber(r, compra("d", "pilhas3")) == "novo" and r.saldo.pilhas == 6, "avulso soma ao saldo")
for i = 1, 300 do P.receber(r, compra("n" .. i, "renascer1")) end
check(#r.pagos == P.PAGOS and r.pagos[#r.pagos] == "n300" and r.saldo.renascer == 300, "só os recibos mais novos ficam na memória")
check(P.receber(r, compra("n299", "renascer1")) == nil, "e os novos são lembrados")
local antigo = { fichas = 5, pagos = {}, itens = { radar = true, vip = 1, [3] = true }, saldo = { renascer = 2.7, pilhas = -4, ouro = 99 } }
for i = 1, 180 do antigo.pagos[i] = "v" .. i end
local s = P.sanear(antigo)
check(#s.pagos == P.PAGOS and s.pagos[1] == "v81" and s.pagos[P.PAGOS] == "v180", "ao ler, valem os recibos do fim da lista (os mais novos)")
check(s.itens.radar and not s.itens.vip and next(s.itens, next(s.itens)) == nil and s.saldo.renascer == 2 and s.saldo.pilhas == 0 and s.saldo.ouro == nil, "lixo salvo não vira item nem saldo")
local a, b = P.delta(), P.delta()
b.fichas, b.saldo.pilhas, b.docs.x, b.tempos.insone, b.config = 4, 3, true, 90, P.config({ idioma = "en" })
table.insert(b.compras, compra("1", "radar"))
a.fichas, a.saldo.pilhas, a.tempos.insone = 2, -1, 80
table.insert(a.compras, compra("2", "vip"))
P.juntar(a, b)
check(a.fichas == 6 and a.saldo.pilhas == 2 and a.docs.x and a.tempos.insone == 80 and a.config.idioma == "en" and a.compras[1].id == "1" and a.compras[2].id == "2", "a gravação que falhou volta para a sessão, na ordem")
check(P.vazio(P.delta()) and not P.vazio(a), "diferença vazia")
local so = P.delta()
so.saldo.pilhas = -1
check(not P.vazio(so) and P.aplicar({ saldo = { pilhas = 0 } }, so).saldo.pilhas == 0, "gastar também é diferença, e o saldo nunca fica negativo")
local t1, linhas1 = P.recompensa({ fugiu = true, objetivos = 4, docs = 2, tempo = 9999, quedas = 1, mult = 1.5 }, Config.RECOMPENSA)
local t2, linhas2 = P.recompensa({ fugiu = true, objetivos = 4, docs = 2, tempo = 9999, quedas = 1, mult = 1.5, vip = 2 }, Config.RECOMPENSA)
check(t2 == t1 * 2 and #linhas2 == #linhas1 + 1 and linhas2[#linhas2].chave == "premio_vip" and linhas2[#linhas2].valor == t1, "VIP ganha o dobro de fichas, com a linha na conta")

-- 3. a gravação -------------------------------------------------------------------------------------------------------------------------
local Dados = require(MODS.Dados)
local function banco(loja, esperar, aoMudar) return Dados.criar({ loja = loja, spawn = function(f) f() end, esperar = esperar or function(x) return x end, aoMudar = aoMudar }) end
local loja = DATASTORE_MEMORIA()
local ana = { UserId = 7, Name = "Ana" }
local D = banco(loja)
D.carregar(ana)
local ok, como = D.comprar(ana, compra("r1", "radar"))
check(ok and como == "novo" and loja.dados.j_7.itens.radar and loja.dados.j_7.pagos[1] == "r1", "só dá por entregue depois de gravado")
ok, como = D.comprar(ana, compra("r1", "radar"))
check(ok and como == nil and #loja.dados.j_7.pagos == 1, "o Roblox reenviou: confirma sem somar")
loja.falhar = 999
ok, como = D.comprar(ana, compra("r2", "pilhas3"))
check(not ok and como == "novo" and D.de(ana).saldo.pilhas == 3, "o serviço caiu: a pessoa já usa, mas o Roblox ainda não recebe o recibo")
ok, como = D.comprar(ana, compra("r2", "pilhas3"))
check(not ok and como == nil and D.de(ana).saldo.pilhas == 3, "reenviado com o serviço fora: não soma de novo")
loja.falhar = 0
ok, como = D.comprar(ana, compra("r2", "pilhas3"))
check(ok and como == nil and loja.dados.j_7.saldo.pilhas == 3 and D.de(ana).saldo.pilhas == 3, "voltou: grava uma vez só")
D.sair(ana)
-- outro servidor já gravou este recibo: aqui ele não soma
local D2 = banco(loja)
D2.carregar(ana)
table.insert(loja.dados.j_7.pagos, "r3") -- o outro servidor, agora mesmo
loja.dados.j_7.saldo.pilhas = 6
ok = D2.comprar(ana, compra("r3", "pilhas3"))
check(ok and loja.dados.j_7.saldo.pilhas == 6 and D2.de(ana).saldo.pilhas == 6, "dois servidores com o mesmo recibo: vale um")
D2.sair(ana)
-- recibo antes de a leitura acabar (o Roblox reenvia logo que a pessoa entra)
local D3
local entrou = 0
D3 = banco(loja, function(x)
	entrou = entrou + 1
	if entrou == 3 then D3.carregar(ana) end
	return x
end)
ok, como = D3.comprar(ana, compra("r4", "vip"))
check(ok and como == "novo" and entrou >= 3 and loja.dados.j_7.itens.vip and loja.dados.j_7.itens.radar, "o recibo espera a leitura e soma sobre o que já havia")
local D4 = banco(loja)
ok = D4.comprar({ UserId = 8 }, compra("r5", "vip"))
check(ok == false and loja.dados.j_8 == nil, "a pessoa foi embora: fica para a próxima vez")
-- uma gravação em curso: o que chega no meio não some da tela nem do disco
local visto = {}
local D5
local meio = {}
local lenta = { GetAsync = function(_, k) return loja:GetAsync(k) end, UpdateAsync = function(_, k, f)
	local x = meio.fn
	meio.fn = nil
	if x then x() end
	return loja:UpdateAsync(k, f)
end }
local bia = { UserId = 9, Name = "Bia" }
D5 = banco(lenta, nil, function(_, d) table.insert(visto, { lanterna = d.itens.lanterna == true, corrida = d.itens.corrida == true }) end)
D5.carregar(bia)
meio.fn = function() D5.mudar(bia, function(x) x.fichas = x.fichas + 1 end) end
ok = D5.comprar(bia, compra("m1", "lanterna"))
local some = false
local tinha = false
for _, v in ipairs(visto) do
	if tinha and not v.lanterna then some = true end
	tinha = tinha or v.lanterna
end
check(ok and tinha and not some, "enquanto grava, o item comprado não pisca")
D5.sair(bia)
check(loja.dados.j_9.itens.lanterna and loja.dados.j_9.fichas == 1, "o que mudou no meio da gravação também foi para o disco")
-- a leitura falhou na entrada: o que a pessoa comprou volta logo, sem ela sair
local D6 = banco(loja)
loja.falhar = Config.DADOS.TENTATIVAS
D6.carregar(bia)
check(D6.de(bia).itens.lanterna == nil, "sem leitura começa do zero")
D6.passo(1000)
check(D6.de(bia).itens.lanterna == true, "poucos segundos depois lê de novo e devolve os itens")

-- 4. renascimentos, puro ------------------------------------------------------------------------------------------------------------------
local function rodada(ids)
	local x = Rodada.nova(0, Config.RODADA)
	Rodada.esperar(x, ids)
	for _, id in ipairs(ids) do Rodada.entrar(x, id, Config.JOGADOR) end
	Rodada.passo(x, 1, 0.1, Config)
	Rodada.passo(x, 1 + Config.RODADA.INTRO, 0.1, Config)
	assert(x.fase == "JOGANDO")
	return x
end
local function tem(evs, tipo) for _, e in ipairs(evs) do if e.tipo == tipo then return e end end return nil end
local x = rodada({ 1 })
Rodada.ferir(x, 1, 999, 20, CC)
Rodada.passo(x, 20 + CC.SEGUNDO_S, 0.1, Config)
Rodada.ferir(x, 1, 999, 100, CC)
check(tem(Rodada.passo(x, 100.1, 0.1, Config), "fim"), "sem loja, a segunda queda sozinho encerra na hora (como sempre foi)")
x = rodada({ 1 })
Rodada.loja(x, 1, false, true)
Rodada.ferir(x, 1, 999, 20, CC)
Rodada.passo(x, 20 + CC.SEGUNDO_S, 0.1, Config)
Rodada.ferir(x, 1, 999, 100, CC)
check(not tem(Rodada.passo(x, 100.1, 0.1, Config), "fim") and perto(Rodada.resumo(x).ultimaAte, 100.1 + CC.ULTIMA_S), "com um renascimento à mão a partida espera e conta quanto")
check(not tem(Rodada.passo(x, 100 + CC.ULTIMA_S - 0.5, 0.1, Config), "fim") and tem(Rodada.passo(x, 100.2 + CC.ULTIMA_S, 0.1, Config), "fim"), "acabou o tempo: fim")
x = rodada({ 1 })
Rodada.loja(x, 1, false, true)
Rodada.ferir(x, 1, 999, 20, CC)
Rodada.passo(x, 20 + CC.SEGUNDO_S, 0.1, Config)
Rodada.ferir(x, 1, 999, 100, CC)
Rodada.passo(x, 100.1, 0.1, Config)
check(Rodada.podeRenascer(x, 1) and Rodada.renascer(x, 1, 105, CC) and Rodada.estado(x, 1) == "vivo" and x.jogadores[1].vida == CC.VIDA_VOLTA and x.jogadores[1].protegidoAte == 105 + CC.PROTECAO, "usou: levanta com a proteção de sempre")
check(not Rodada.renascer(x, 1, 105, CC) and not tem(Rodada.passo(x, 105.1, 0.1, Config), "fim") and Rodada.resumo(x).ultimaAte == nil, "de pé não há o que usar, e a partida segue")
Rodada.ferir(x, 1, 999, 200, CC)
Rodada.passo(x, 200.1, 0.1, Config)
check(Rodada.desistir(x, 1) and tem(Rodada.passo(x, 200.2, 0.1, Config), "fim"), "desistiu: não fica esperando à toa")
x = rodada({ 1 })
Rodada.loja(x, 1, false, true)
x.jogadores[1].segundo = 1
Rodada.ferir(x, 1, 999, 100, CC)
Rodada.passo(x, 100.1, 0.1, Config)
check(Rodada.esperarCompra(x, 1, 110, CC) and not Rodada.esperarCompra(x, 1, 111, CC), "a janela de compra segura a partida uma vez por queda")
check(not tem(Rodada.passo(x, 110 + CC.ULTIMA_COMPRA - 1, 0.1, Config), "fim") and tem(Rodada.passo(x, 110.1 + CC.ULTIMA_COMPRA, 0.1, Config), "fim"), "e não para sempre")
x = rodada({ 1 })
Rodada.loja(x, 1, false, true)
x.jogadores[1].segundo = 1
Rodada.ferir(x, 1, 999, 100, CC)
Rodada.passo(x, 100.1, 0.1, Config)
Rodada.esperarCompra(x, 1, 110, CC)
check(Rodada.cancelarCompra(x, 1) and not Rodada.cancelarCompra(x, 1) and not Rodada.cancelarCompra(x, 99), "fechou a janela sem comprar: a espera acaba (uma vez)")
check(tem(Rodada.passo(x, 100.2 + CC.ULTIMA_S, 0.1, Config), "fim"), "e a partida volta ao tempo da última chance")
-- a tela precisa saber quem vai levantar sozinho (não oferece nada a essa pessoa) e quando
x = rodada({ 1 })
Rodada.ferir(x, 1, 999, 20, CC)
Rodada.passo(x, 20.1, 0.1, Config)
check(Rodada.resumo(x).jogadores[1].volta == 20 + CC.SEGUNDO_S, "sozinho, na primeira queda: a hora em que levanta")
Rodada.passo(x, 20 + CC.SEGUNDO_S, 0.1, Config)
check(Rodada.resumo(x).jogadores[1].volta == nil, "de pé: nada marcado")
Rodada.loja(x, 1, false, true)
Rodada.ferir(x, 1, 999, 100, CC)
Rodada.passo(x, 100.1, 0.1, Config)
check(Rodada.resumo(x).jogadores[1].volta == nil and Rodada.resumo(x).ultimaAte ~= nil, "na segunda não levanta sozinho: aí a tela oferece")
-- infinito
x = rodada({ 1, 2 })
Rodada.loja(x, 1, true, false)
for i = 1, 5 do
	local t = i * 100
	Rodada.ferir(x, 1, 999, t, CC)
	check(not tem(Rodada.passo(x, t + CC.INFINITO_S - 1, 0.1, Config), "levantou_sozinho"), "queda " .. i .. ": ainda no chão")
	check(Rodada.resumo(x).jogadores[1].volta == t + CC.INFINITO_S, "queda " .. i .. ": a tela sabe quando")
	local e = tem(Rodada.passo(x, t + CC.INFINITO_S, 0.1, Config), "levantou_sozinho")
	check(e and e.id == 1 and e.infinito and Rodada.estado(x, 1) == "vivo", "queda " .. i .. ": levanta sozinho")
end
Rodada.ferir(x, 2, 999, 900, CC)
Rodada.ferir(x, 1, 999, 901, CC)
check(not tem(Rodada.passo(x, 902, 0.1, Config), "fim") and x.ultimaAte == nil, "todos no chão, mas um deles vai levantar: a partida segue")
-- em grupo: caído além da janela morre e ainda pode voltar enquanto há gente jogando
x = rodada({ 1, 2 })
Rodada.loja(x, 1, false, true)
Rodada.ferir(x, 1, 999, 100, CC)
check(tem(Rodada.passo(x, 100 + CC.JANELA, 0.1, Config), "morreu") and Rodada.podeRenascer(x, 1) and Rodada.renascer(x, 1, 150, CC) and Rodada.estado(x, 1) == "vivo", "quem ficou para trás volta com um renascimento")
Rodada.ferir(x, 1, 999, 200, CC)
Rodada.esperarCompra(x, 1, 230, CC)
check(not tem(Rodada.passo(x, 200 + CC.JANELA + 5, 0.1, Config), "morreu"), "comprando, os 45 segundos esperam")
Rodada.entrar(x, 3, Config.JOGADOR)
check(Rodada.estado(x, 3) == "morto" and not Rodada.podeRenascer(x, 3), "quem chegou depois e só assiste não entra por aqui")
check(not Rodada.podeRenascer(x, 99) and not Rodada.desistir(x, 99) and not Rodada.esperarCompra(x, 99, 1, CC), "id que não existe não derruba nada")

-- 5. dentro de uma partida ----------------------------------------------------------------------------------------------------------------
local banco2 = DATASTORE_MEMORIA()
banco2.dados.j_3 = { itens = { radar = true, corrida = true, lanterna = true, vip = true }, saldo = { pilhas = 2 }, fichas = 500 }
local mercado = {}
PALCO.subir({ loja = banco2, produtos = IDS, mercado = mercado })
check(#H.diagnostico.erros == 0, "sobe sem erro: " .. tostring(H.diagnostico.erros[1]))
check(type(mercado.ProcessReceipt) == "function", "o servidor recebe os recibos do Roblox")
local L, S = ctx.loja, ctx.partida
local A, B, V = JOGADOR(1, Vector3.new(0, 3, 40)), JOGADOR(2, Vector3.new(6, 3, 40)), JOGADOR(3, Vector3.new(-6, 3, 40))
local function recibo(plr, chave, id) return mercado.ProcessReceipt({ PlayerId = plr.UserId, ProductId = IDS[chave], PurchaseId = id, CurrencySpent = C.ITENS[chave].preco, PlaceIdWherePurchased = 1 }) end
local SIM, NAO = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
ANDAR(4 + Config.RODADA.INTRO)
check(S.r.fase == "JOGANDO", "partida começou")
check(V:GetAttribute("Itens") == "corrida,lanterna,radar,vip" and V:GetAttribute("Saldo_pilhas") == 2 and (A:GetAttribute("Itens") or "") == "", "o que cada um tem chega ao aparelho")
check(V:GetAttribute("Baterias") == C.VIP.PILHAS and A:GetAttribute("Baterias") == 0, "VIP começa com uma bateria a mais")
-- lanterna especial
local function luz(p) return p.Character.Head.Feixe.Lanterna end
check(luz(V).Range == C.LANTERNA.ALCANCE and luz(A).Range == Config.LANTERNA.ALCANCE, "os colegas veem a luz mais forte")
S.acao(V, "lanterna")
S.acao(A, "lanterna")
local bv, ba = ctx.Jogadores.dados[V].bateria, ctx.Jogadores.dados[A].bateria
ANDAR(10)
local gv, ga = bv - ctx.Jogadores.dados[V].bateria, ba - ctx.Jogadores.dados[A].bateria
check(perto(gv / ga, C.LANTERNA.GASTO, 0.02), "e gasta menos bateria")
check(recibo(A, "lanterna", "p1") == SIM and luz(A).Range == C.LANTERNA.ALCANCE and A:GetAttribute("Itens") == "lanterna", "comprou no meio da partida: vale na hora")
local ev = ACHAR("loja", A)
check(ev and ev.como == "novo" and ev.chave == "lanterna", "e a pessoa é avisada")
check(banco2.dados.j_1.itens.lanterna and recibo(A, "lanterna", "p1") == SIM and #banco2.dados.j_1.pagos == 1, "recibo reenviado: confirma e não repete")
check(recibo(A, "lanterna", "p2") == SIM and A:GetAttribute("Fichas") == 45 * C.DEVOLVE and ACHAR("loja", A).como == "repetido", "comprou o mesmo de novo: vira fichas")
check(mercado.ProcessReceipt({ PlayerId = 1, ProductId = 999, PurchaseId = "x" }) == NAO and mercado.ProcessReceipt({ PlayerId = 77, ProductId = IDS.vip, PurchaseId = "x" }) == NAO, "produto de outro jogo ou pessoa que saiu: não confirma")
banco2.falhar = 999
check(recibo(B, "vip", "p3") == NAO and L.tem(B, "vip"), "gravação fora do ar: a pessoa já tem, o Roblox fica com o recibo em aberto")
banco2.falhar = 0
local antes = L.diag.entregues
check(recibo(B, "vip", "p3") == SIM and L.diag.entregues == antes and banco2.dados.j_2.itens.vip, "o Roblox reenvia e aí grava, sem entregar duas vezes")
-- corrida
local function correr(p, s)
	ctx.Jogadores.reiniciar(p)
	p.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(15, 0, 0)
	S.acao(p, "correr", true)
	ANDAR(s)
	local f, w = ctx.Jogadores.dados[p].folego, p.Character.Humanoid.WalkSpeed
	p.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new()
	S.acao(p, "correr", false)
	return f, w
end
local fa, wa = correr(A, 3)
local fv, wv = correr(V, 3)
check(wa == Config.JOGADOR.CORRER and wv == C.CORRIDA.CORRER and fv > fa and perto((100 - fv) / (100 - fa), C.CORRIDA.GASTO, 0.03), "a corrida aprimorada corre mais e cansa menos")
-- baterias compradas: ficam guardadas até o uso
ctx.Jogadores.reiniciar(V)
ctx.Jogadores.dados[V].bateria = 10
check(S.acao(V, "recarregar") and V:GetAttribute("Baterias") == 0 and V:GetAttribute("Saldo_pilhas") == 2, "primeiro usa a do bolso")
ctx.Jogadores.dados[V].bateria = 10
check(S.acao(V, "recarregar") and V:GetAttribute("Saldo_pilhas") == 1 and banco2.dados.j_3.saldo.pilhas == 1, "depois uma das compradas, e a conta já fica gravada")
ctx.Jogadores.dados[V].bateria = 10
S.acao(V, "recarregar")
ctx.Jogadores.dados[V].bateria = 10
check(not S.acao(V, "recarregar") and V:GetAttribute("Saldo_pilhas") == 0 and ACHAR("aviso", V).chave == "sem_reserva", "acabou, acabou")
check(recibo(V, "pilhas3", "p4") == SIM and V:GetAttribute("Saldo_pilhas") == 3 and S.acao(V, "recarregar") and V:GetAttribute("Saldo_pilhas") == 2, "comprou no escuro e já usa")
-- radar: só quem tem, só de perto, só com ele andando
local M = ctx.monstro
local function leituras(plr)
	local n, ult = 0, nil
	for _, e in ipairs(EVENTOS) do
		if e[2].tipo == "radar" and e[1] == plr then
			n = n + 1
			ult = e[2]
		end
	end
	return n, ult
end
M.ia.estado = "OCULTO"
EVENTOS = {}
ANDAR(2)
check(leituras(V) <= 1 and not (select(2, leituras(V)) or {}).pos, "ele ainda não anda pelo hotel: o radar fica mudo")
local function ele(pos, s) -- ele parado num ponto, andando pelo hotel
	EVENTOS, M.pos = {}, pos
	ANDAR(s, function()
		M.ia.estado = "PATROL"
		M.pos = pos
		return false
	end)
end
ele(Vector3.new(-6, 0, 0), 3)
local n, u = leituras(V)
check(n >= 3 / C.RADAR.PASSO - 4 and n <= 3 / C.RADAR.PASSO + 2 and u.pos ~= nil, "perto: " .. n .. " leituras em 3 s")
check(leituras(A) == 0 and leituras(B) == 0, "quem não comprou não recebe nada")
local todosRadar = 0
for _, e in ipairs(EVENTOS) do if e[2].tipo == "radar" and e[1] == "todos" then todosRadar = todosRadar + 1 end end
check(todosRadar == 0, "a posição dele nunca é espalhada para todos")
ele(Vector3.new(-6, 0, -400), 2)
n, u = leituras(V)
check(n == 1 and u.pos == nil, "longe demais: um só recado de silêncio")

-- 6. cair e levantar --------------------------------------------------------------------------------------------------------------------
M.ia.estado = "OCULTO"
local function derrubar(p)
	S.r.jogadores[p.UserId].protegidoAte = nil
	return S.ferir(p, 999)
end
check(not L.acao(A, "renascer"), "de pé não há o que usar")
derrubar(A)
check(S.estado(A) == "caido" and not L.acao(A, "renascer"), "caiu e não tem nenhum guardado")
check(recibo(A, "renascer1", "p5") == SIM and S.estado(A) == "vivo" and A:GetAttribute("Saldo_renascer") == 0, "comprou caído: levanta na hora")
check(ACHAR("levantou", A).renasceu == true, "e todos ficam sabendo")
check(recibo(A, "renascer1", "p6") == SIM and A:GetAttribute("Saldo_renascer") == 1, "comprou de pé: fica guardado")
derrubar(A)
check(L.acao(A, "renascer") and S.estado(A) == "vivo" and A:GetAttribute("Saldo_renascer") == 0 and banco2.dados.j_1.saldo.renascer == 0, "o guardado levanta e é gasto")
derrubar(A)
ANDAR(CC.JANELA + 1)
check(S.estado(A) == "morto" and A.Character.HumanoidRootPart.Anchored, "passou o tempo: ficou para trás")
recibo(A, "renascer1", "p7")
check(S.estado(A) == "vivo" and not A.Character.HumanoidRootPart.Anchored and A.ReplicationFocus == nil, "volta para a partida com o corpo solto")
A.Character:PivotTo(CFrame.new(0, Config.JOGADOR.FORA_Y, 0))
S.r.jogadores[1].estado = "morto"
recibo(A, "renascer1", "p8")
check(A.Character.HumanoidRootPart.Position.Y > -5, "se o corpo estava fora do mapa, volta para um piso")
-- todos no chão
for _, p in ipairs({ A, B, V }) do derrubar(p) end
ANDAR(1)
check(S.r.fase == "JOGANDO" and S.resumo().rodada.ultimaAte ~= nil, "todos caíram: a última chance está na tela")
check(L.acao(A, "renascer_espera"), "abriu a compra")
ANDAR(CC.ULTIMA_S + 2)
check(S.r.fase == "JOGANDO", "a partida espera a compra")
for _, p in ipairs({ A, B, V }) do L.acao(p, "desistir") end
ANDAR(0.3)
check(S.r.fase == "FIM", "todos desistiram: acaba")
local fimV = ACHAR("fim", V)
check(fimV.linhas[#fimV.linhas].chave == "premio_vip" and fimV.total % 2 == 0, "e o VIP recebe o dobro")
check(recibo(A, "renascer1", "p9") == SIM and A:GetAttribute("Saldo_renascer") == 1, "o recibo que chega depois do fim fica guardado para a próxima")

-- 7. fichas, testes dos admins e abuso --------------------------------------------------------------------------------------------------
ANDAR(2)
local f0 = A:GetAttribute("Fichas")
check(f0 >= C.ITENS.renascer1.fichas and L.acao(A, "loja_fichas", "renascer1") and A:GetAttribute("Fichas") == f0 - C.ITENS.renascer1.fichas and A:GetAttribute("Saldo_renascer") == 2, "avulso também sai pelas fichas ganhas jogando")
ctx.Dados.mudar(A, function(q) q.fichas = q.fichas - A:GetAttribute("Fichas") end)
ANDAR(2)
check(not L.acao(A, "loja_fichas", "renascer1") and ACHAR("loja", A).como == "sem_fichas" and ACHAR("loja", A).n == C.ITENS.renascer1.fichas, "sem fichas: diz quantas faltam")
for _, ruim in ipairs({ "vip", "radar", "megafone", "xyz", 5, {} }) do
	ANDAR(0.6)
	check(not L.acao(A, "loja_fichas", ruim), "fichas não compram " .. tostring(ruim))
end
ANDAR(2)
check(not L.acao(A, "loja_teste", "radar") and not L.tem(A, "radar"), "teste grátis é só para admin")
Config.ADMIN.IDS = { 2 }
check(L.acao(B, "loja_teste", "radar") and L.tem(B, "radar") and banco2.dados.j_2.itens.radar == nil, "admin experimenta sem gravar")
check(L.acao(B, "loja_teste", "radar") and not L.tem(B, "radar"), "e desliga")
check(not L.acao(B, "loja_teste", "megafone") and not L.acao(B, "loja_teste", nil), "o que não se vende não se testa")
ANDAR(2)
local aceitos = 0
for _ = 1, 40 do if L.acao(B, "loja_teste", "corrida") then aceitos = aceitos + 1 end end
check(aceitos == C.PEDIDOS, "no máximo " .. C.PEDIDOS .. " pedidos por segundo")
A:SetAttribute("Itens", "vip,radar") -- mentira do aparelho não chega aqui; mesmo escrita por fora não vale
check(not L.tem(A, "vip") and not L.tem(A, "radar"), "atributo não concede nada")
check(L.cuida("renascer") and not L.cuida("correr") and not L.cuida(nil), "sabe quais pedidos são daqui")
check(#H.diagnostico.erros == 0, "nenhum erro nos laços: " .. tostring(H.diagnostico.erros[1]))
FIM()
