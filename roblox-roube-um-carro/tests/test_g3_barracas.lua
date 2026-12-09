-- G3 (Story: ROUBE-V2-G3): barracas da praça, venda, fusão, álbum, buffs, Robux e save, no servidor v2 inteiro
-- (Boot + mapa v2 + decor) com DataStore em memória. Arrange/Act/Assert por bloco; relógios falsos (MOCK_TIME = agora
-- do servidor, RELOGIO = os.time dos boostsAte).
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
MOCK_TIME = 1000
task.defer = function(f, ...) f(...) end
local S = RUNSCRIPT("tests/_lua/ServerScriptService/Main.lua", Instance.new("Script"))
local C = S.ctx
C.rodar = function(f, ...) f(...) end
C.log = {}
local Config = require(SHARED.Config)
local Economia = require(SHARED.Economia)
local Cat = require(SHARED.CarCatalog)
local PD = C.dados
local Bar = C.barracas
local Fus = C.fusao
require(MODS.MapBuilder).decor(S.mapa)
RELOGIO = 1700000000
Bar.relogio = function() return RELOGIO end

check(Bar ~= nil and Fus ~= nil and C.buffs == Bar, "Barracas e Fusao sobem no Boot; ctx.buffs publicado")
check(S.mapa.barracas and S.mapa.barracas.vender and S.mapa.barracas.fusao, "mapa tem as barracas")

local function corpo(plr, pos)
	local ch = Instance.new("Model")
	ch.Name = plr.Name
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.CFrame = CFrame.new(pos)
	hrp.Parent = ch
	local h = Instance.new("Humanoid")
	h.WalkSpeed = 16
	h.Parent = ch
	ch.Parent = workspace
	plr.Character = ch
	return ch
end
local function ir(plr, pos) plr.Character.HumanoidRootPart.CFrame = CFrame.new(pos) end
local function tapete(id) return S.mapa.barracas[id].tapete.Position end
local function naBarraca(plr, id) ir(plr, tapete(id) + Vector3.new(0, 3, 0)) end
local function passo(seg)
	for _ = 1, math.max(1, math.floor((seg or 0.5) / 0.5 + 0.5)) do
		MOCK_TIME = MOCK_TIME + 0.5
		S.passo(0.5)
		Bar.passo(MOCK_TIME)
	end
end
local function inv(plr, nome, ...)
	MOCK_TIME = MOCK_TIME + 1 -- fora da recarga por remoto do AntiAbuso
	return S.remotos[nome].OnServerInvoke(plr, ...)
end
local function envios(nome, plr)
	local t = {}
	for _, e in ipairs(C.log) do if e.nome == nome and (plr == nil or e.plr == plr) then table.insert(t, e.payload) end end
	return t
end
local function ncarros(d) local n = 0 for _ in pairs(d.carros) do n = n + 1 end return n end
local function darCarro(plr, id) return (C.garagens.adicionarCarro(plr, id)) end

local A = NOVO_JOGADOR(1, "Ana")
corpo(A, Vector3.new(0, 3, -48))
local dA = PD.get(A)
check(dA ~= nil and ncarros(dA) == 1, "jogador entra com o carro presente")

-- ------------------------------------------------------------------ save v2: vagas iniciais e migração
check(dA.upgrades.vagas == Config.BASES.VAGAS_INICIAIS and dA.upgrades.vagas == 8, "v2: começa com 8 vagas (Config.BASES)")
check(Economia.tetoVagas(dA.upgrades.expansao) >= 8, "expansão inicial comporta as 8 vagas")
check(type(dA.passesAplicados) == "table", "campo novo passesAplicados")
do
	local velho = { versao = 1, dinheiro = 70, carros = { u1 = { id = "bolinha", vaga = 1 }, u2 = { id = "nao_existe", vaga = 2 } },
		upgrades = { vagas = 12, expansao = 2, portao = 1, bonusRenda = 0, iluminacao = 0, decoracao = {} },
		rastros = { fumaca = true, rastro_falso = true }, rastroAtivo = "rastro_falso", pinturas = { cerca = "vermelho", telhado = "azul", vagas = "cor_falsa" },
		boostsAte = { ima = 5, foguete = 9, velocidade = "x" }, colecao = { tucano = true, carro_falso = true }, insignias = { [3] = true } }
	local d = PD.consertar(velho)
	check(d.versao == 2 and d.dinheiro == 70 and d.upgrades.vagas == 12 and d.upgrades.expansao == 2, "migração mantém dinheiro e vagas")
	check(d.carros.u1 and not d.carros.u2, "migração tira carro inexistente")
	check(d.rastros.fumaca and not d.rastros.rastro_falso and d.rastroAtivo == "", "rastros limpos")
	check(d.pinturas.cerca == "vermelho" and d.pinturas.telhado == nil and d.pinturas.vagas == nil, "pinturas limpas")
	check(d.boostsAte.ima == 5 and d.boostsAte.foguete == nil and d.boostsAte.velocidade == nil, "boosts limpos")
	check(d.colecao.bolinha and d.colecao.tucano and not d.colecao.carro_falso, "coleção semeada com os carros e limpa")
	check(next(d.insignias) == nil, "insígnias recalculadas da coleção (nenhuma raridade completa)")
	check(type(d.passesAplicados) == "table" and type(d.stats.vendas) == "number", "campos v2 completados")
	local novo = PD.consertar(nil)
	check(novo.upgrades.vagas == 8, "save novo: 8 vagas")
end

-- ------------------------------------------------------------------ abrir pelo tapete e pelo prompt
C.log = {}
naBarraca(A, "vender")
passo(0.5)
local ab = envios("BarracaAbrir", A)
check(#ab == 1 and ab[1].id == "vender" and type(ab[1].loja) == "table", "pisar no tapete abre a barraca (com o estado da loja)")
passo(2)
check(#envios("BarracaAbrir", A) == 1, "ficar em cima não reabre")
ir(A, tapete("vender") + Vector3.new(30, 3, 0))
passo(0.5)
naBarraca(A, "vender")
passo(0.5)
check(#envios("BarracaAbrir", A) == 2, "sair e voltar reabre")
local prompt = S.mapa.barracas.fusao.model.Balcao:FindFirstChild("AbrirBarraca")
check(prompt ~= nil and prompt.MaxActivationDistance == Config.LOJA.PROMPT_DISTANCIA, "prompt no balcão")
PROMPT(prompt, A) -- longe da fusão: nada
check(#envios("BarracaAbrir", A) == 2, "prompt de longe não abre")
naBarraca(A, "fusao")
passo(0.5)
PROMPT(prompt, A)
local abs = envios("BarracaAbrir", A)
check(abs[#abs].id == "fusao", "prompt perto abre a fusão")
FIRE(S.mapa.barracas.rastros.tapete.Touched, A.Character.HumanoidRootPart)
check(envios("BarracaAbrir", A)[#envios("BarracaAbrir", A)].id == "fusao", "Touched de longe não abre outra barraca")

-- ------------------------------------------------------------------ venda: 120 × renda/s
for r = 1, #Config.RARIDADES do
	local def = Cat.daRaridade[r][1]
	check(Economia.venda(def) == math.floor(120 * Economia.renda(def) + 0.5), "venda = 120 × renda: " .. def.id)
end
check(Economia.venda(Cat.porId.bolinha) == 600, "Bolinha vende por 600")
local uidB = next(dA.carros)
local din0 = dA.dinheiro
naBarraca(A, "fusao")
local ok, m = inv(A, "Barraca", "vender", uidB)
check(not ok and m == "longe_barraca", "vender longe da barraca: recusado")
naBarraca(A, "vender")
ok, m = inv(A, "Barraca", "vender", "uid-de-outro")
check(not ok and m == "nao_e_seu", "vender carro que não é seu: recusado")
ok, m = inv(A, "Barraca", "vender", uidB)
check(ok and m == 600 and dA.dinheiro == din0 + 600, "vendeu a Bolinha por 600")
check(dA.carros[uidB] == nil and dA.removidosPendentes[uidB] and C.garagens.carro(uidB) == nil, "carro sai do save e da base")
check(dA.stats.vendas == 1, "stats.vendas")
ok, m = inv(A, "Barraca", "vender", uidB)
check(not ok and m == "nao_e_seu", "vender duas vezes: recusado")
ok, m = inv(A, "Barraca", "vender", "carregado")
check(not ok and m == "nada_carregado", "vender o carregado sem carregar: recusado")
do -- carregado (Carregar do G2 falso)
	local real = C.carregar
	local devolvido
	C.carregar = { carregando = function() return { carroId = "tucano", pontoId = 3 } end, devolver = function(_, mot) devolvido = mot end }
	local d0 = dA.dinheiro
	ok, m = inv(A, "Barraca", "vender", "carregado")
	check(ok and m == Economia.venda(Cat.porId.tucano) and dA.dinheiro == d0 + m and devolvido == "vendido", "vende o carro carregado (Carregar solta)")
	C.carregar = real
end

-- ------------------------------------------------------------------ fusão: regras e limites
naBarraca(A, "fusao")
local u = {}
for i = 1, 3 do u[i] = darCarro(A, Cat.daRaridade[1][i].id) end
local inc = darCarro(A, Cat.daRaridade[2][1].id)
dA.dinheiro = 0
ok, m = inv(A, "Fusao", u[1], u[2], u[3])
check(not ok and m == "sem_dinheiro", "fusão sem a taxa: recusada")
dA.dinheiro = 10000
ok, m = inv(A, "Fusao", u[1], u[2], inc)
check(not ok and m == "raridade_diferente", "raridades diferentes: recusada")
ok, m = inv(A, "Fusao", u[1], u[1], u[2])
check(not ok and m == "invalido", "uid repetido: recusado")
ok, m = inv(A, "Fusao", u[1], u[2], "nao-existe")
check(not ok and m == "nao_e_seu", "uid de fora: recusado")
naBarraca(A, "vender")
ok, m = inv(A, "Fusao", u[1], u[2], u[3])
check(not ok and m == "longe_barraca", "fusão longe da barraca: recusada")
naBarraca(A, "fusao")
-- falha do DataStore: nada muda
STORE.falhar = 1
local antes = ncarros(dA)
ok, m = inv(A, "Fusao", u[1], u[2], u[3])
check(not ok and m == "falha_save", "DataStore falhou: fusão recusada")
check(dA.dinheiro == 10000 and ncarros(dA) == antes and dA.carros[u[1]] and dA.carros[u[3]], "falha: dinheiro e carros intactos")
check(not dA.removidosPendentes[u[1]], "falha: nenhum uid pendente")
STORE.falhar = 0
C.log = {}
ok, m = inv(A, "Fusao", u[1], u[2], u[3])
check(ok and type(m) == "table" and Cat.porId[m.carroId] and Cat.porId[m.carroId].raridade == 2, "3 Comuns -> 1 Incomum")
check(m and m.taxa == Economia.taxaFusao(2) and m.taxa == 900 and dA.dinheiro == 10000 - 900, "taxa 60 × rendaBase (900)")
check(dA.carros[u[1]] == nil and dA.carros[u[2]] == nil and dA.carros[u[3]] == nil and dA.carros[m.uid], "os 3 saem e o novo entra")
check(C.garagens.carro(u[1]) == nil and C.garagens.carro(m.uid) ~= nil, "base: modelos trocados")
local salvo = STORE.dados["J_1"]
check(salvo and salvo.carros[m.uid] and not salvo.carros[u[1]] and not salvo.carros[u[2]], "save único já gravou a troca")
check(dA.colecao[m.carroId] and dA.stats.fusoes == 1, "fundido entra no álbum; stats.fusoes")
check(Economia.fusaoResultado(6) == 7 and Economia.fusaoResultado(7) == nil and Economia.fusaoResultado(8) == nil, "até Secreto; Secreto e Limitada não se fundem")
do
	local s3, l3 = {}, {}
	for i = 1, 3 do s3[i] = darCarro(A, Cat.daRaridade[7][1].id) end
	dA.dinheiro = 1e9
	ok, m = inv(A, "Fusao", s3[1], s3[2], s3[3])
	check(not ok and m == "nao_funde", "3 Secretos: não funde")
	for _, x in ipairs(s3) do PD.tirarCarro(A, x) C.garagens.removerModelo(x) end
	for i = 1, 3 do l3[i] = darCarro(A, Cat.daRaridade[8][1].id) end
	ok, m = inv(A, "Fusao", l3[1], l3[2], l3[3])
	check(not ok and m == "nao_funde", "3 Limitadas: não funde")
	for _, x in ipairs(l3) do PD.tirarCarro(A, x) C.garagens.removerModelo(x) end
	for r = 1, 6 do check(Economia.taxaFusao(r + 1) == 60 * Config.RARIDADES[r + 1].rendaBase, "taxa da fusão para r=" .. (r + 1)) end
	local m3 = {}
	for i = 1, 3 do m3[i] = darCarro(A, Cat.daRaridade[6][1].id) end
	local d0 = dA.dinheiro
	ok, m = inv(A, "Fusao", m3[1], m3[2], m3[3])
	check(ok and Cat.porId[m.carroId].raridade == 7 and dA.dinheiro == d0 - 120000, "3 Míticos -> Secreto por 120 mil")
	PD.tirarCarro(A, m.uid) C.garagens.removerModelo(m.uid)
end

-- ------------------------------------------------------------------ álbum: +5% por raridade, teto 40%
check(Economia.bonusColecao(1) == 0.05 and Economia.bonusColecao(8) == 0.40 and Economia.bonusColecao(12) == 0.40, "bônus 5% por raridade, teto 40%")
for k in pairs(dA.colecao) do dA.colecao[k] = nil end
dA.insignias = {}
check(Bar.bonusColecao(A) == 0, "sem raridade completa: 0%")
C.log = {}
local ultimo
for _, c in ipairs(Cat.daRaridade[1]) do ultimo = { Bar.colecionar(A, c.id) } end
check(ultimo[1] == true and ultimo[2] == 1 and dA.insignias[1], "último Comum completa a raridade")
local cn = envios("ColecaoNova", A)
check(#cn == #Cat.daRaridade[1] and cn[#cn].raridadeCompleta == 1 and near(cn[#cn].bonus, 0.05), "ColecaoNova avisa a raridade completa")
check(near(Bar.bonusColecao(A), 0.05), "1 raridade completa: +5%")
check(Bar.colecionar(A, Cat.daRaridade[1][1].id) == false, "repetido não entra de novo")
local mr = C.robux.multRenda(A)
check(near(mr, 1.05), "renda recebe a coleção por Robux.multRenda (" .. tostring(mr) .. ")")
for r = 2, #Config.RARIDADES do for _, c in ipairs(Cat.daRaridade[r]) do Bar.colecionar(A, c.id) end end
check(near(Bar.bonusColecao(A), 0.40) and near(C.robux.multRenda(A), 1.40), "álbum completo: teto +40%")
local okC, col = inv(A, "Colecao")
check(okC and col.modelos.bolinha and col.completas[8] and near(col.bonus, 0.40), "remoto Colecao devolve o álbum")
do -- carro novo no save entra no álbum sozinho no passo (entrega do G2)
	dA.colecao.tucano = nil
	dA.insignias[2] = nil
	local x = darCarro(A, "tucano")
	passo(0.5)
	check(dA.colecao.tucano and dA.insignias[2], "carro novo no save entra no álbum no passo")
	PD.tirarCarro(A, x) C.garagens.removerModelo(x)
end

-- ------------------------------------------------------------------ bônus: preço por R, efeito e expiração
naBarraca(A, "bonus")
dA.dinheiro = 1e7
local R = C.renda.porSeg(A)
local preco = Economia.precoBoost("velocidade", R)
check(preco == math.max(500, math.floor(60 * R + 0.5)), "preço do bônus = max(500, 60R)")
local d0 = dA.dinheiro
ok, m = inv(A, "Barraca", "bonus", "velocidade")
check(ok and m == preco and dA.dinheiro == d0 - preco, "comprou Velocidade")
passo(0.5)
local hum = A.Character.Humanoid
check(Bar.ativo(A, "velocidade") and near(A:GetAttribute("BonusVelocidade"), 0.30) and near(hum.WalkSpeed, 16 * 1.3), "Velocidade: +30% no WalkSpeed")
check(#envios("Loja", A) >= 1, "compra manda o estado da loja")
A:SetAttribute("Carregando", "tucano")
hum.WalkSpeed = 14
passo(0.5)
check(hum.WalkSpeed == 14, "carregando: o WalkSpeed é do Carregar (G2)")
A:SetAttribute("Carregando", "")
local ok2 = inv(A, "Barraca", "bonus", "velocidade")
local ok3 = inv(A, "Barraca", "bonus", "velocidade")
ok, m = inv(A, "Barraca", "bonus", "velocidade")
check(ok2 and ok3 and not ok and m == "maximo", "acumula até 3× a duração e depois recusa")
RELOGIO = RELOGIO + 3 * Config.BOOSTS.velocidade.duracao + 1
passo(0.5)
check(not Bar.ativo(A, "velocidade") and A:GetAttribute("BonusVelocidade") == 0 and hum.WalkSpeed == 16, "Velocidade expira (WalkSpeed volta a 16)")
ok = inv(A, "Barraca", "bonus", "renda2x")
check(ok and Bar.multRenda(A) == 2 and near(C.robux.multRenda(A), 2 * 1.40), "Renda ×2 dobra a renda")
RELOGIO = RELOGIO + Config.BOOSTS.renda2x.duracao + 1
check(Bar.multRenda(A) == 1, "Renda ×2 expira")
ok = inv(A, "Barraca", "bonus", "ima")
local col0 = #envios("Coleta", A)
passo(Config.LOJA.IMA_INTERVALO + 2)
check(ok and Bar.ativo(A, "ima") and #envios("Coleta", A) > col0, "Ímã coleta a renda sozinho")
ok, m = inv(A, "Barraca", "bonus", "foguete")
check(not ok and m == "invalido", "bônus desconhecido: recusado")

-- ------------------------------------------------------------------ lanches: um por vez, 60 s
naBarraca(A, "lanches")
ok = inv(A, "Barraca", "lanches", "pastel")
passo(0.5)
check(ok and Bar.ativo(A, "pastel") and near(A:GetAttribute("BonusPulo"), 0.40) and near(hum.JumpHeight, 7.2 * 1.4), "Pastel: pulo +40%")
ok = inv(A, "Barraca", "lanches", "acai")
passo(0.5)
check(ok and Bar.ativo(A, "acai") and not Bar.ativo(A, "pastel") and A:GetAttribute("Lanche") == "acai", "lanche novo substitui o atual")
check(near(Bar.bonusVelocidade(A), 0.15) and near(hum.WalkSpeed, 16 * 1.15), "Açaí: +15%")
RELOGIO = RELOGIO - 10000 -- Velocidade de novo (relógio do save) + Açaí: soma 45%, teto 45%
dA.boostsAte.velocidade = RELOGIO + 100
passo(0.5)
check(near(Bar.bonusVelocidade(A), 0.45) and near(hum.WalkSpeed, Economia.velocidade(16, 0.45)), "bônus somados (teto +45%)")
check(near(Economia.velocidade(16, 0.9), 16 * 1.45), "teto de +45% em Economia.velocidade")
dA.boostsAte.velocidade = nil
inv(A, "Barraca", "lanches", "cachorro_quente")
check(near(Bar.multMedidor(A), 1.25) and Bar.janelaPerfeita(A) == 10, "Cachorro-quente: medidor 25% mais lento, janela +10")
inv(A, "Barraca", "lanches", "sorvete")
check(near(Bar.multAtordoamento(A), 0.6), "Sorvete: atordoamento −40%")
MOCK_TIME = MOCK_TIME + Config.LANCHES.DURACAO + 1
passo(0.5)
check(not Bar.ativo(A, "sorvete") and A:GetAttribute("Lanche") == "", "lanche expira em 60 s")

-- ------------------------------------------------------------------ rastros e pinturas
naBarraca(A, "rastros")
d0 = dA.dinheiro
ok, m = inv(A, "Barraca", "rastros", "fumaca")
local hrp = A.Character.HumanoidRootPart
check(ok and m == 2000 and dA.dinheiro == d0 - 2000 and dA.rastros.fumaca and dA.rastroAtivo == "fumaca", "comprou o rastro Fumaça")
check(hrp:FindFirstChild("RastroLoja") and hrp.RastroLoja.ClassName == "Trail" and A:GetAttribute("Rastro") == "fumaca", "Trail atrás do jogador")
ok = inv(A, "Barraca", "rastros", "nenhum")
check(ok and dA.rastroAtivo == "" and hrp:FindFirstChild("RastroLoja") == nil, "tirar o rastro")
d0 = dA.dinheiro
ok, m = inv(A, "Barraca", "rastros", "fumaca")
check(ok and m == 0 and dA.dinheiro == d0, "rastro já comprado: só equipa, sem cobrar")
dA.dinheiro = 100
ok, m = inv(A, "Barraca", "rastros", "arco_iris")
check(not ok and m == "sem_dinheiro" and not dA.rastros.arco_iris, "rastro caro sem dinheiro: recusado")
dA.dinheiro = 1e7
naBarraca(A, "pinturas")
ok = inv(A, "Barraca", "pinturas", "vermelho", "cerca")
passo(0.5)
local h = C.garagens.de(A)
local trav = h.cerca:FindFirstChild("Travessa")
check(ok and dA.pinturas.cerca == "vermelho" and trav.Color == Config.BARRACAS.PINTURAS[1].cor, "cerca pintada de vermelho")
ok, m = inv(A, "Barraca", "pinturas", "vermelho", "cerca")
check(not ok and m == "maximo", "mesma cor de novo: recusado")
ok, m = inv(A, "Barraca", "pinturas", "azul", "telhado")
check(not ok and m == "invalido", "alvo inválido: recusado")
ok = inv(A, "Barraca", "pinturas", "azul", "vagas")
passo(2.5)
check(ok and h.vagas[1].part.Color == Config.BARRACAS.PINTURAS[2].cor, "vagas abertas pintadas de azul")
ok = inv(A, "Barraca", "pinturas", "decoracao", "vaso")
check(ok and dA.upgrades.decoracao.vaso, "decoração da base pela barraca (Upgrades)")
SAIR(A)
local sv = STORE.dados["J_1"]
check(sv and sv.pinturas.cerca == "vermelho" and sv.rastros.fumaca and sv.upgrades.decoracao.vaso, "pinturas, rastros e decoração salvos")

-- ------------------------------------------------------------------ remotos: validação e Robux
local B2 = NOVO_JOGADOR(2, "Bia")
corpo(B2, tapete("robux") + Vector3.new(0, 3, 0))
local dB = PD.get(B2)
dB.dinheiro = 1e6
local rec0 = C.anti.recusados
local function crua(...) MOCK_TIME = MOCK_TIME + 1 return S.remotos.Barraca.OnServerInvoke(B2, ...) end
ok, m = crua(123, "x")
check(not ok and m == "invalido", "tipo errado: recusado")
ok, m = crua("vender", 0 / 0)
check(not ok and m == "invalido", "NaN: recusado")
ok, m = crua("vender", "a", "b", "c")
check(not ok and m == "invalido", "argumento a mais: recusado")
ok, m = crua("cassino", "x")
check(not ok and m == "invalido", "barraca inexistente: recusada")
check(C.anti.recusados >= rec0 + 3, "recusas contadas no AntiAbuso")
ok, m = crua("robux", "escudo")
check(not ok and m == "invalido", "escudo não é oferecido (roubo desligado)")
check(C.robux.aplicar(B2, "escudo") == false, "recibo do escudo não entrega nada")
for _, it in ipairs(Config.LOJA_ROBUX) do
	ok, m = crua("robux", it.chave)
	check(not ok and m == "em_breve", "Robux sem id: em breve (" .. it.chave .. ")")
	check(it.chave ~= "escudo", "lista Robux sem escudo")
end
do -- recarga por remoto
	MOCK_TIME = MOCK_TIME + 5
	local r1 = { S.remotos.Barraca.OnServerInvoke(B2, "robux", "vagas_vip") }
	local r2 = { S.remotos.Barraca.OnServerInvoke(B2, "robux", "vagas_vip") }
	check(r1[2] == "em_breve" and r2[1] == false and r2[2] == "recarga", "duas chamadas na mesma janela: recarga")
	local f1 = { S.remotos.Fusao.OnServerInvoke(B2, "a", "b", "c") }
	local f2 = { S.remotos.Fusao.OnServerInvoke(B2, "a", "b", "c") }
	check(f1[2] == "longe_barraca" and f2[2] == "recarga", "Fusao também tem recarga")
end
do -- pacote de dinheiro (recibo) e passe vagas_vip
	local d0b = dB.dinheiro
	check(C.robux.aplicar(B2, "pacote_dinheiro") and dB.dinheiro - d0b >= Config.LOJA.PACOTE_DINHEIRO_MIN, "pacote de dinheiro entrega")
	local v0 = dB.upgrades.vagas
	local Ids = require(SHARED.Ids)
	Ids.passes.vagas_vip = 777
	MOCK_PASSES = MOCK_PASSES or {}
	MOCK_PASSES[777] = true
	C.robux.conferirPasses(B2)
	C.robux.conferirPasses(B2)
	check(dB.upgrades.vagas == v0 + Config.ROBUX_V2.VAGAS_VIP and dB.passesAplicados.vagas_vip, "passe Vagas VIP: +4 vagas uma vez")
	check(Economia.tetoVagas(dB.upgrades.expansao) >= dB.upgrades.vagas, "teto acompanha as vagas VIP")
	Ids.passes.vagas_vip = 0
end
naBarraca(B2, "vender")
ok, m = crua("fusao", "x")
check(not ok and m == "invalido", "fusão só pelo remoto Fusao")
FIM()
