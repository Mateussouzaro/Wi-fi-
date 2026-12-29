-- WILD-LOJAS: lojas no mock (Boot inteiro). Catálogo e regras puras (validação da compra, disponível/"em breve"),
-- compra com moedas no servidor (desconta e salva), posse, equipar (status na pesca: alcance, tensão, recolher, sorte;
-- Tool trocada), isca gasta na fisgada, Robux (id 0 = em breve; passe conferido; ProcessReceipt idempotente e com
-- save que falha), migração do save v1 -> v2, barco escolhido nasce no spawner, lojas no mundo com prompt, e a UI da
-- loja no celular/PC (botões >= 44 px, nada fora da tela nem sobre o HUD da pesca, pulo e analógico).
dofile("tests/comum.lua")
dofile("tests/ui_layout.lua")
Font = Font or { new = function(fam, peso, estilo) return { Family = fam, Weight = peso, Style = estilo } end }
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
local Boot = require(MODS.Boot)
require(MODS.BarcoModelo).carregar = function() error("sem rede") end
require(MODS.Modelos).carregar = function() error("sem rede") end
local H = Boot.iniciar({ teste = true, areaTerreno = { 64, 176, -128, 128 }, semVegetacao = true, esperar = function() end })
for _, e in ipairs(H.diagnostico.erros) do print("ERRO", e) end
check(#H.diagnostico.erros == 0, "boot sem erros com as lojas")
local Config = require(SHARED.Config)
local L = Config.LOJA
local Loja = require(SHARED.Loja)
local Ids = require(SHARED.Ids)
local Pesca = require(SHARED.Pesca)
local Esquema = require(SHARED.Esquema)
local PD = require(MODS.PlayerData)
local Doca = require(MODS.Doca)
local C = H.ctx
local S = C.loja
C.adiar = function(f) f() end

-- 1. catálogo
check(#L.BARCOS == 7 and #L.VARAS == 5 and #L.MOLINETES == 5 and #L.ISCAS == 5, "catálogo: 7 barcos, 5 varas, 5 molinetes, 5 iscas")
for _, cat in ipairs(Loja.CATEGORIAS) do
	for _, it in ipairs(Loja.lista(cat)) do
		if not ((it.preco and it.preco >= 0) or it.robux) then check(false, "item sem preço " .. it.id) end
		if cat == "barcos" and not (it.vmax and it.acel and it.giro and it.estab and it.assentos and it.carga and it.modelo) then
			check(false, "barco sem status " .. it.id)
		end
	end
end
local precos = {}
for _, v in ipairs(L.VARAS) do table.insert(precos, v.preco) end
check(precos[1] == 0 and precos[2] < precos[3] and precos[3] < precos[4] and precos[4] < precos[5], "varas: 5 níveis de preço crescente")
check(Loja.disponivel("barcos", Loja.item("barcos", "jon14"), Ids), "jon14 disponível (malha existe)")
check(select(2, Loja.disponivel("barcos", Loja.item("barcos", "traineira"), { modelos = {} })) == "em_breve", "barco sem malha: em breve")
check(select(2, Loja.disponivel("molinetes", Loja.item("molinetes", "molinete_lendario"), { passes = { molinete_lendario = 0 } })) == "em_breve",
	"Robux com id 0: em breve")

-- 2. regras puras da compra
local dd = Esquema.novo()
dd.dinheiro = 1000
check(select(2, Loja.validarCompra(dd, "varas", "vara_carbono", Ids)) == "sem_moedas", "sem moedas recusado")
check(select(2, Loja.validarCompra(dd, "varas", "vara_bambu", Ids)) == "ja_tem", "inicial já é do jogador")
check(select(2, Loja.validarCompra(dd, "varas", "nada", Ids)) == "item" and select(2, Loja.validarCompra(dd, 7, {}, Ids)) == "item", "item inválido recusado")
check(select(2, Loja.validarCompra(dd, "iscas", "isca_dourada", Ids)) == "robux", "item VIP não sai por moedas")
check(Loja.validarCompra(dd, "varas", "vara_fibra", Ids) == true, "vara de fibra (800) com 1000 moedas: ok")

-- 3. migração v1 -> v2
local v1 = { versao = 1, dinheiro = 321, xp = 50, peixes = { a = { e = "carpa", p = 3, c = 55, r = 1, t = 1, f = false } }, recordes = {},
	stats = { capturas = 1 }, prefs = { protegerRaros = false } }
local m2, est = Esquema.migrar(v1)
check(est == "ok" and m2.versao == 2 and Esquema.VERSAO == 2, "v1 -> v2")
check(m2.dinheiro == 321 and m2.peixes.a and m2.prefs.protegerRaros == false, "migração mantém moedas, peixes e preferências")
check(m2.loja.barcos.jon14 and m2.loja.varas.vara_bambu and m2.loja.molinetes.molinete_basico and m2.loja.equip.barco == "jon14"
	and m2.loja.equip.vara == "vara_bambu" and m2.loja.equip.isca == "" and type(m2.recibos) == "table", "migração dá os itens iniciais equipados")
local ruim = Esquema.migrar({ versao = 2, dinheiro = 5, loja = { barcos = { dragao = true }, varas = { vara_mestre = "sim" },
	iscas = { isca_minhoca = 3.7, isca_x = 4, isca_camarao = -2 }, equip = { vara = "vara_mestre", barco = "traineira", isca = "isca_camarao" } },
	recibos = { r1 = 10, [5] = 1, r2 = "x" } })
check(not ruim.loja.barcos.dragao and ruim.loja.barcos.jon14 and not ruim.loja.varas.vara_mestre and ruim.loja.iscas.isca_minhoca == 3
	and ruim.loja.iscas.isca_x == nil and ruim.loja.iscas.isca_camarao == nil, "save da loja corrompido consertado")
check(ruim.loja.equip.vara == "vara_bambu" and ruim.loja.equip.barco == "jon14" and ruim.loja.equip.isca == "", "equipado sem posse volta ao inicial")
check(ruim.recibos.r1 == 10 and ruim.recibos.r2 == nil, "recibos inválidos fora")
check(select(2, Esquema.migrar({ versao = 3 })) == "futuro", "save v3 (futuro) não é rebaixado")

-- 4. jogador falso com personagem, mochila e humanoide
local plr = NOVO_JOGADOR(301, "Compradora")
local mochila = Instance.new("Folder")
mochila.Name = "Backpack"
mochila.Parent = plr
rawget(mochila, "_p").ClassName = "Backpack"
local g = Doca.geometria()
local ch = Instance.new("Model")
ch.Name = "Compradora"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
hrp.Parent = ch
local hum = Instance.new("Humanoid")
hum.Parent = ch
ch.Parent = workspace
plr.Character = ch
local d = PD.carregar(plr)
check(d and d.versao == 2 and d.loja.equip.vara == "vara_bambu", "save novo v2 carregado")
S.aplicar(plr)
check(plr:GetAttribute("VaraAlcance") == 1 and plr:GetAttribute("Barco") == "jon14", "atributos do equipamento inicial")
local tool = mochila:FindFirstChild(Config.VARA.NOME)
check(tool and tool:GetAttribute("Item") == "vara_bambu", "vara inicial na mochila")

-- 5. compra com moedas: servidor confere, desconta e salva
local enviados = {}
local Remotos = RS.Remotos
local fireOrig = Remotos.Loja.FireClient
Remotos.Loja.FireClient = function(_, _p, ev) table.insert(enviados, ev) end
check(select(2, S.pedido(plr, "comprar", "varas", "vara_fibra")) == "sem_moedas" and d.dinheiro == 0, "sem moedas: nada muda")
check(enviados[#enviados] and enviados[#enviados].tipo == "resultado" and enviados[#enviados].motivo == "sem_moedas", "cliente recebe o motivo")
d.dinheiro = 4000
local PC = Loja.item("varas", "vara_carbono").preco -- WILD-TEMPO-ECONOMIA: preços do Config (design/economia.md)
check(S.pedido(plr, "comprar", "varas", "vara_carbono") == true and d.dinheiro == 4000 - PC and d.loja.varas.vara_carbono == true, "comprou vara de carbono: -preço")
check(select(2, S.pedido(plr, "comprar", "varas", "vara_carbono")) == "ja_tem" and d.dinheiro == 4000 - PC, "não compra duas vezes")
local idTraineira = Ids.modelos.barco_traineira
Ids.modelos.barco_traineira = 0 -- WILD-BARCOS: a malha existe; simula o "sem malha"
check(select(2, S.pedido(plr, "comprar", "barcos", "traineira")) == "em_breve", "barco sem malha não vende")
Ids.modelos.barco_traineira = idTraineira
check(select(2, S.pedido(plr, "comprar", "barcos", "canoa")) == "em_breve" or (Ids.modelos or {}).barco_canoa ~= nil, "canoa sem id: em breve")
check(select(2, S.pedido(plr, "hackear", "varas", "vara_mestre")) == "argumento", "ação desconhecida recusada")
check(PD.salvar(plr) == true and STORE.dados["J_301"].loja.varas.vara_carbono == true and STORE.dados["J_301"].dinheiro == 4000 - PC,
	"posse e moedas salvas no DataStore")

-- 6. equipar muda os status da pesca
check(select(2, S.pedido(plr, "equipar", "varas", "vara_mestre")) == "nao_tem", "não equipa o que não tem")
check(S.pedido(plr, "equipar", "varas", "vara_carbono") == true and d.loja.equip.vara == "vara_carbono", "equipou a vara de carbono")
local eq = S.equipamento(plr)
local vc = Loja.item("varas", "vara_carbono")
check(near(eq.alcance, vc.alcance) and near(eq.tensao, vc.tensao) and near(eq.recolher, vc.recolher) and near(eq.sorte, vc.sorte), "status efetivos = vara x molinete")
check(plr:GetAttribute("VaraAlcance") == vc.alcance, "atributo VaraAlcance para a prévia do cliente")
local t2 = mochila:FindFirstChild(Config.VARA.NOME)
check(t2 and t2 ~= tool and t2:GetAttribute("Item") == "vara_carbono" and t2.Seg1.Color == vc.cores.Seg, "Tool trocada e tingida da vara nova")
check(near(Pesca.distancia(1, eq.alcance), Config.PESCA.DIST_MAX * vc.alcance) and Pesca.distancia(1) == Config.PESCA.DIST_MAX, "alcance aumenta o lance")
-- a briga usa tensão e recolher do equipamento
local SP = C.pesca
local st = SP.estado(plr)
st.fase, st.ponto, st.peixe = "fisgada", Vector3.new(g.x0, 0, g.zCabeca - 20), { especie = "carpa", raridade = 1, peso = 3, comp = 55 }
SP.puxar(plr)
check(st.briga and near(st.briga.vara.TENSAO, Config.VARA.TENSAO * eq.tensao) and near(st.briga.vara.RECOLHER, Config.VARA.RECOLHER * eq.recolher),
	"briga com a tensão e o recolher da vara equipada")
check(select(2, S.pedido(plr, "equipar", "molinetes", "molinete_basico")) == "pescando", "não troca a vara no meio da briga")
SP.recolher(plr)
-- vara melhor aguenta mais: mesma briga segurando, tensão menor
local function tensaoFinal(vara)
	local b = Pesca.novaBriga({ especie = "esturjao", raridade = 4, peso = 100, comp = 200 }, 30, vara)
	local r = RNG(3)
	for _ = 1, 20 do Pesca.passoBriga(b, true, 0.1, function() return 0.99 end) end
	return b.T, b.D
end
local T1, D1 = tensaoFinal({ TENSAO = 1, RECOLHER = 1 })
local T2, D2 = tensaoFinal({ TENSAO = 1.45, RECOLHER = 1.3 })
check(T2 < T1 and D2 < D1, "vara/molinete melhores: menos tensão e mais linha recolhida")

-- 7. sorte: mais raros com vara + isca
local function raros(sorte, especies)
	local r, n = RNG(11), 0
	for _ = 1, 3000 do
		local p = Pesca.rolarPeixe("rio_esmeralda", r, { sorte = sorte, especies = especies })
		if p.raridade >= 3 then n = n + 1 end
	end
	return n
end
local base, comSorte = raros(0), raros(0.64)
check(comSorte > base * 1.3, "sorte aumenta os raros (" .. base .. " -> " .. comSorte .. ")")
check(Pesca.rolarPeixe("rio_esmeralda", RNG(5)).especie == Pesca.rolarPeixe("rio_esmeralda", RNG(5), {}).especie, "sem mods: mesmo sorteio de antes")
local function contaEsp(esp, mods)
	local r, n = RNG(21), 0
	for _ = 1, 2000 do if Pesca.rolarPeixe("rio_esmeralda", r, mods).especie == esp then n = n + 1 end end
	return n
end
check(contaEsp("truta", { especies = { black_bass = 2, lucio = 2, truta = 1.5 } }) > contaEsp("truta", { especies = { black_bass = 2 } }) * 1.2
	and contaEsp("black_bass", { especies = { black_bass = 2 } }) > contaEsp("black_bass", nil) * 1.08, "isca atrai as espécies dela (black bass, truta)")
local mods = Loja.modsPeixe({ sorte = 0.1, isca = Loja.item("iscas", "isca_artificial") }, "deep_waters")
check(near(mods.sorte, 0.1) and mods.especies == nil, "isca de região só vale na região dela")

-- 8. iscas: pacote, equipar, gasta 1 por fisgada
d.dinheiro = 200
check(S.pedido(plr, "comprar", "iscas", "isca_minhoca") == true and d.loja.iscas.isca_minhoca == 10 and d.dinheiro == 150, "pacote de 10 minhocas por 50")
check(d.loja.equip.isca == "isca_minhoca" and S.equipamento(plr).isca ~= nil, "primeira isca já vai no anzol")
mochila:FindFirstChild(Config.VARA.NOME).Parent = ch -- vara na mão
st = SP.estado(plr)
st.fase, st.ponto = "espera", Vector3.new(g.x0, 0, g.zCabeca - 20)
st.agenda, st.idx, st.te = { { 0, "fisgada" } }, 1, 0
C.pesca.passo(0.05)
check(st.fase == "fisgada" and d.loja.iscas.isca_minhoca == 9, "fisgada gasta 1 isca")
SP.recolher(plr)
d.loja.iscas.isca_minhoca = 1
S.gastarIsca(plr)
check(d.loja.iscas.isca_minhoca == nil and d.loja.equip.isca == "", "última isca: sai do anzol")
check(S.pedido(plr, "equipar", "iscas", "") == true, "tirar a isca (id vazio)")

-- 9. Robux: id 0 = em breve; passe conferido; recibo idempotente
check(select(2, S.pedido(plr, "robux", "molinetes", "molinete_lendario")) == "em_breve", "passe com id 0: em breve, sem erro")
Ids.passes = Ids.passes or {}
Ids.passes.molinete_lendario = 555
MOCK_COMPRAS = {}
check(S.pedido(plr, "robux", "molinetes", "molinete_lendario") == true and MOCK_COMPRAS[1] and MOCK_COMPRAS[1][2] == 555, "abre o prompt do passe")
check(S.passeTerminou(plr, 555, true) == false and not d.loja.molinetes.molinete_lendario, "passe não confirmado pelo Roblox: nada")
MOCK_PASSES[555] = true
check(S.passeTerminou(plr, 555, true) == true and d.loja.molinetes.molinete_lendario == true, "passe confirmado: molinete lendário")
check(select(2, S.pedido(plr, "robux", "molinetes", "molinete_lendario")) == "ja_tem", "não pede o passe de novo")
d.loja.molinetes.molinete_lendario = nil
check(S.conferirPasses(plr) == 1 and d.loja.molinetes.molinete_lendario, "na entrada, passe já comprado vira item")
local idProd = Ids.produtos.isca_dourada
check(idProd and idProd ~= 0, "produto isca_dourada com id (Open Cloud)")
check(S.pedido(plr, "robux", "iscas", "isca_dourada") == true and MOCK_COMPRAS[#MOCK_COMPRAS][1] == "produto", "abre o prompt do produto")
local G, N = "ProductPurchaseDecision.PurchaseGranted", "ProductPurchaseDecision.NotProcessedYet"
local rec = { PlayerId = 301, ProductId = idProd, PurchaseId = "compra-1", CurrencySpent = 49 }
check(tostring(S.processarRecibo(rec)) == G and d.loja.iscas.isca_dourada == 10 and d.recibos["compra-1"], "recibo entregue: +10 iscas douradas")
check(STORE.dados["J_301"].loja.iscas.isca_dourada == 10 and STORE.dados["J_301"].recibos["compra-1"], "recibo e iscas salvos na hora")
check(tostring(S.processarRecibo(rec)) == G and d.loja.iscas.isca_dourada == 10, "mesmo recibo de novo: concedido SEM entregar de novo")
STORE.falhar = 3
check(tostring(S.processarRecibo({ PlayerId = 301, ProductId = idProd, PurchaseId = "compra-2" })) == N and d.loja.iscas.isca_dourada == 10
	and not d.recibos["compra-2"], "save falhou: desfaz e NotProcessedYet")
STORE.falhar = 0
check(tostring(S.processarRecibo({ PlayerId = 301, ProductId = idProd, PurchaseId = "compra-2" })) == G and d.loja.iscas.isca_dourada == 20, "nova tentativa entrega")
check(tostring(S.processarRecibo({ PlayerId = 999, ProductId = idProd, PurchaseId = "x" })) == N, "jogador fora do servidor: NotProcessedYet")
check(tostring(S.processarRecibo({ PlayerId = 301, ProductId = 123, PurchaseId = "y" })) == N, "produto desconhecido: NotProcessedYet")
local log = 0
for k in pairs(STORE.dados) do if k:sub(1, 2) == "R_" then log = log + 1 end end
check(log == 2, "registro de recibos no DataStore (" .. log .. ")")

-- 10. barco escolhido nasce no spawner
check(select(2, S.pedido(plr, "equipar", "barcos", "canoa")) == "nao_tem", "barco não comprado não é escolhido")
Ids.modelos.barco_canoa = 4242 -- a malha da canoa "chegou"
d.dinheiro = 3000
check(S.pedido(plr, "comprar", "barcos", "canoa") == true and d.dinheiro == 3000 - Loja.item("barcos", "canoa").preco and S.pedido(plr, "equipar", "barcos", "canoa") == true, "comprou e escolheu a canoa")
check(S.barcoEscolhido(plr) == "canoa", "spawner recebe a canoa")
local okB, b = C.barcos.pedir(plr, 1000)
check(okB and b:GetAttribute("Barco") == "canoa" and b:GetAttribute("VMax") == Loja.item("barcos", "canoa").vmax, "barco escolhido nasceu na vaga")
local Dc = Loja.dadosBarco(Loja.item("barcos", "canoa"))
check(Dc and near(b.PrimaryPart.Size.X, Dc.caixa.X) and near(b.PrimaryPart.Size.Z, Dc.caixa.Z), "casco da canoa = caixa de colisão do modelo")
local P = Loja.paramsBarco("canoa")
check(P.VMAX == 30 and P.GIRO_MAX == 1.15 and #P.PONTOS == #Dc.pontos and P.INCLINACAO_MAX > Config.BARCO.INCLINACAO_MAX, "física da canoa (menos estável)")
check(Loja.paramsBarco("jon14").VMAX == Config.BARCO.VMAX and near(Loja.paramsBarco("jon14").INCLINACAO_MAX, Config.BARCO.INCLINACAO_MAX), "jon14 igual ao Config.BARCO")
Ids.modelos.barco_canoa = nil
check(S.barcoEscolhido(plr) == "jon14", "malha sumiu: o spawner volta ao jon14")
local okC, b2 = C.barcos.pedir(plr, 2000)
check(okC and b2:GetAttribute("Barco") == "jon14", "pediu de novo: jon14")
local tem3 = 0
local mb = require(MODS.BarcoModelo).criar(CFrame.new(0, 0, 0), "traineira")
for _, s in ipairs(mb:GetChildren()) do if s.ClassName == "Seat" then tem3 = tem3 + 1 end end
check(tem3 == Loja.assentos(Loja.item("barcos", "traineira")) - 1 and tem3 == 3, "assentos do catálogo (traineira: " .. tem3 .. " passageiros)")
C.barcos.sair(plr)

-- 11. lojas no mundo
local lb, lp = workspace:FindFirstChild("LojaDeBarcos"), workspace:FindFirstChild("LojaDePesca")
check(lb and lp and lb:FindFirstChild("AbrirLojaBarcos", true) and lp:FindFirstChild("AbrirLojaPesca", true), "duas lojas com prompt")
check(H.diagnostico.lojas and H.diagnostico.lojas.vitrines == #L.BARCOS and RS.Modelos.Barcos:FindFirstChild("lancha"), "vitrines dos barcos publicadas")
local function materiais(mdl)
	local ok = true
	for _, p in ipairs(mdl:GetDescendants()) do
		if p:IsA("BasePart") and (p.Name == "Tablado" or p.Name == "Telhado" or p.Name == "Balcao" or p.Name == "Fundo")
			and p.Material ~= "Material.WoodPlanks" and p.Material ~= "Material.Wood" then ok = false end
	end
	return ok
end
check(materiais(lb) and materiais(lp) and lb:FindFirstChild("Telhado") and lb:FindFirstChild("Placa"), "madeira, telhado e placa")
local Terreno = require(SHARED.Terreno)
local function noChao(mdl)
	for _, p in ipairs(mdl:GetChildren()) do
		if p.Name == "Pe" then
			local base = p.Position.Y - p.Size.Y / 2
			if base > Terreno.coluna(p.Position.X, p.Position.Z) + 0.05 then return false end
		end
	end
	return true
end
check(noChao(lb) and noChao(lp), "pés das lojas entram no chão (nada flutua)")
local vend = lb:FindFirstChild("Balcao")
check((vend.Position - workspace.MercadoDePeixe.Balcao.Position).Magnitude > 12 and (lp.Balcao.Position - workspace.MercadoDePeixe.Balcao.Position).Magnitude < 16,
	"loja de barcos longe da peixaria, loja de pesca ao lado dela")
local vaga = C.vagas[1].Position
check((Vector3.new(vend.Position.X, 0, vend.Position.Z) - Vector3.new(vaga.X, 0, vaga.Z)).Magnitude < 30, "loja de barcos perto das vagas")
enviados = {}
PROMPT(lb:FindFirstChild("AbrirLojaBarcos", true), plr)
PROMPT(lp:FindFirstChild("AbrirLojaPesca", true), plr)
check(enviados[1] and enviados[1].tipo == "abrir" and enviados[1].aba == "barcos" and enviados[2].aba == "varas", "prompts abrem o painel na aba certa")
Remotos.Loja.FireClient = fireOrig

-- 12. UI da loja (celular 780/640 x 360 e PC 1280 x 720)
local Experiencia = require(SHARED.Experiencia)
local UIF = Instance.new("Folder")
UIF.Name = "PescaUI"
MODULE(UIF, "Interface", "tests/_lua/StarterPlayer/StarterPlayerScripts/PescaUI/Interface.lua")
local LF = Instance.new("Folder")
LF.Name = "LojaUI"
local Painel = require(MODULE(LF, "Painel", "tests/_lua/StarterPlayer/StarterPlayerScripts/LojaUI/Painel.lua"))
local T = require(SHARED.TextosLoja)
PG = Instance.new("Folder")
PG.Name = "PlayerGui"
PG.Parent = plr
local cam = Instance.new("Camera")
cam.Parent = workspace
function TELA(w, h)
	rawget(cam, "_p").ViewportSize = Vector2.new(w, h)
	local s = rawget(cam, "_p")["_pc_ViewportSize"]
	if s then FIRE(s) end
end
TELA(780, 360)
local pesca = require(UIF.Interface).criar(PG, Config, require(SHARED.TextosPesca), cam)
local ui = Painel.criar(PG, Config, Loja, Ids, T, cam, RS.Modelos)
check(Painel.decorarHud(PG, Ids) and PG.PescaGui.Raiz.HUD.Moeda:FindFirstChild("Icone"), "HUD: moeda com o ícone do pack")
local chamadas = {}
for _, n in ipairs({ "comprar", "equipar", "robux" }) do ui.on[n] = function(...) table.insert(chamadas, { n, ... }) end end
S.pedido(plr, "equipar", "barcos", "jon14")
local resumo = PD.resumo(plr)
resumo.dinheiro = 2400
ui:dados(resumo)
pesca:dados(resumo)
check(ui.botaoLoja.Image == "rbxassetid://" .. string.format("%.0f", Ids.imagens.ui_loja) and ui.botaoVip.Image ~= "", "HUD: Loja e VIP com os botões do pack")

local function caixaDe(o, W, Ha)
	for _, gg in ipairs(TELAS()) do for _, no in ipairs(LAYOUT(gg, W, Ha)) do if no.o == o then return no end end end
end
local function visivel(o)
	while o and o ~= PG do
		if o.Visible == false or (o.ClassName == "ScreenGui" and o.Enabled == false) then return false end
		o = o.Parent
	end
	return true
end
local function toca(a, r) return a.x < r[1] + r[3] - 1 and r[1] < a.x + a.w - 1 and a.y < r[2] + r[4] - 1 and r[2] < a.y + a.h - 1 end
local BOTOES = { TextButton = true, ImageButton = true }
local function conferir(rotulo, objs, modal)
	for _, tam in ipairs({ { 780, 360, 36 }, { 640, 360, 36 }, { 1280, 720, 58 } }) do
		local W, Hs, ins = tam[1], tam[2], tam[3]
		TELA(W, Hs)
		local Ha = Hs - ins
		local z = Experiencia.zonasToque(W, Ha)
		local nos = {}
		for _, o in ipairs(objs) do
			if visivel(o) then
				local no = caixaDe(o, W, Ha)
				table.insert(nos, { o.Name, no })
				if toca(no, z.pulo) and not modal then check(false, rotulo .. ": " .. o.Name .. " sobre o pulo em " .. W) end
				if not modal and toca(no, z.analogico) then check(false, rotulo .. ": " .. o.Name .. " no analógico em " .. W) end
				if no.x < 0 or no.y < 0 or no.x + no.w > W + 0.5 or no.y + no.h > Ha + 0.5 then check(false, rotulo .. ": " .. o.Name .. " fora da tela em " .. W) end
			end
		end
		for i = 1, #nos do for j = i + 1, #nos do
			local a, b = nos[i][2], nos[j][2]
			if toca(a, { b.x, b.y, b.w, b.h }) then check(false, rotulo .. ": " .. nos[i][1] .. " sobre " .. nos[j][1] .. " em " .. W) end
		end end
		-- todo botão visível da loja (dentro da área visível da lista) com >= 44 px e texto cabendo
		for _, no in ipairs(LAYOUT(ui.gui, W, Ha)) do
			local o = no.o
			local dentro = not no.clip or (no.x >= no.clip[1] - 0.5 and no.x + no.w <= no.clip[1] + no.clip[3] + 0.5)
			if visivel(o) and BOTOES[o.ClassName] and dentro and (no.w < 43.5 or no.h < 43.5) then
				check(false, rotulo .. ": botão " .. o.Name .. " < 44 px (" .. math.floor(no.w) .. "x" .. math.floor(no.h) .. ") em " .. W)
			end
			if visivel(o) and (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text ~= "" and not o.TextWrapped and not o.TextScaled then
				local n = 0
				for _ in o.Text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
				if n * o.TextSize * 0.56 * no.acc > no.w + 2 then check(false, rotulo .. ": texto estoura " .. o.Name .. " '" .. o.Text .. "' em " .. W) end
			end
		end
	end
	TELA(780, 360)
	check(true, rotulo .. ": layout conferido")
end
local hudPesca = { pesca.raiz.HUD, pesca.botaoInv, pesca.toast, pesca.brigaPainel, pesca.botao }
local hud = { ui.botaoLoja, ui.botaoVip }
for _, o in ipairs(hudPesca) do table.insert(hud, o) end
pesca:fase("ocioso")
conferir("HUD com Loja e VIP", hud)
pesca:fase("briga")
conferir("HUD na briga", hud)
pesca:fase("ocioso")
FOTO_TAM = { celular = { 780, 360 } }
FOTO("hud")
-- loja de barcos
FIRE(ui.botaoLoja.Activated)
check(ui.painel.Visible and ui.abaAtual == "barcos" and ui.titulo.Text == T.TITULO.barcos, "botão Loja abre a loja de barcos")
local cj = ui.cards.jon14
check(cj and cj.frame:FindFirstChild("Estado") and cj.frame.Estado.Text == T.EQUIPADO and not cj.comprar, "jon14: equipado")
check(ui.cards.traineira.comprar and not (ui.cards.traineira.selo and ui.cards.traineira.selo.Text == T.EM_BREVE), "traineira: malha enviada, à venda (WILD-BARCOS)")
check(cj.vista.ClassName == "ViewportFrame" and cj.vista.CurrentCamera ~= nil and cj.vista:FindFirstChildOfClass("Model") ~= nil, "card com o barco 3D")
local n = 0
for _, c in ipairs(ui.lista:GetChildren()) do if c.ClassName == "Frame" then n = n + 1 end end
check(n == #L.BARCOS, "7 cards de barco")
ui:passo(0.5)
conferir("loja de barcos", { ui.painel }, true)
FOTO("barcos")
-- varas: comprar com confirmação, sem moedas, equipar
FIRE(ui.abas.varas.Activated)
check(ui.abaAtual == "varas" and ui.cards.vara_fibra.comprar and ui.cards.vara_bambu.equipar and not ui.cards.vara_carbono.equipar, "varas: comprar (fibra), equipar (bambu), equipada (carbono)")
check(ui.cards.vara_fibra.vista:FindFirstChildOfClass("Model").Seg1.Color == Loja.item("varas", "vara_fibra").cores.Seg, "vara 3D na cor do nível")
FIRE(ui.cards.vara_fibra.comprar.Activated)
check(ui.dialogo.Visible and ui.dlgSim.Visible and ui.dlgTexto.Text == string.format(T.CONFIRMAR, "Vara de fibra", "800"), "confirmação da compra")
conferir("confirmação", { ui.dialogo }, true)
FOTO("confirmar")
FIRE(ui.dlgSim.Activated)
check(chamadas[#chamadas][1] == "comprar" and chamadas[#chamadas][3] == "vara_fibra" and not ui.dialogo.Visible, "Comprar manda o pedido ao servidor")
FIRE(ui.cards.vara_mestre.comprar.Activated)
check(ui.dialogo.Visible and not ui.dlgSim.Visible and ui.dlgTexto.Text == string.format(T.SEM_MOEDAS, (string.format("%d", Loja.item("varas", "vara_mestre").preco - 2400):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))), "moedas insuficientes: aviso com quanto falta")
FOTO("sem-moedas")
FIRE(ui.dlgNao.Activated)
check(not ui.dialogo.Visible and #chamadas == 1, "Entendi fecha sem pedir nada")
FIRE(ui.cards.vara_bambu.equipar.Activated)
check(chamadas[#chamadas][1] == "equipar" and chamadas[#chamadas][3] == "vara_bambu", "Equipar manda o pedido")
conferir("loja de varas", { ui.painel }, true)
FOTO("varas")
FIRE(ui.abas.molinetes.Activated)
FOTO("molinetes")
FIRE(ui.abas.iscas.Activated)
check(ui.cards.isca_minhoca.comprar and ui.cards.isca_dourada.comprar, "iscas: pacotes à venda")
conferir("loja de iscas", { ui.painel }, true)
FOTO("iscas")
FIRE(ui.abas.vip.Activated)
check(ui.cards.vip_esportiva.selo and ui.cards.isca_dourada.comprar, "VIP: barco sem malha em breve, isca dourada à venda")
FIRE(ui.cards.isca_dourada.comprar.Activated)
FIRE(ui.dlgSim.Activated)
check(chamadas[#chamadas][1] == "robux" and chamadas[#chamadas][3] == "isca_dourada", "VIP: Comprar abre a compra por Robux")
conferir("loja VIP", { ui.painel }, true)
FOTO("vip")
ui:aviso(T.AVISOS.ok_comprar)
FOTO("aviso")
FIRE(ui.botaoFechar.Activated)
check(not ui.painel.Visible, "X fecha o painel")
FOTOS_IMPRIMIR()
FIM()
