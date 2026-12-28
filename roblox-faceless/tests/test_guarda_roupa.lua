-- FACELESS-LOJA: o guarda-roupa visto do aparelho, com servidor e cliente ligados: o que aparece antes de comprar, para onde leva o que ainda não é da
-- pessoa, a compra que chega com a tela aberta, vestir e tirar (quem manda é o servidor), o traje do VIP e o teste dos admins.
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local CORPOS = dofile("tests/r15.lua")
local Config, Ids, Textos, Regra = require(SHARED.Config), require(SHARED.Ids), require(SHARED.Textos), require(SHARED.LojaRegra)
local C = Config.LOJA
local IDS = { radar = 101, vip = 105, skins = 106 }
local function L(k, v) return Textos.t("pt", k, v) end
local MS, mercado = game:GetService("MarketplaceService"), {}
rawset(MS, "GetProductInfoAsync", function(_, id) return { PriceInRobux = id == IDS.skins and 29 or id == IDS.vip and 99 or 30 } end) -- preço regional desta pessoa
Config.ADMIN.IDS = {}
local banco = DATASTORE_MEMORIA()
Ids.produtos = IDS
DUPLA.subir({ outros = 1, loja = banco, produtos = IDS, mercado = mercado })
local Menus, Paineis, Estado, Compras, Vitrine = CLI("Menus"), CLI("Paineis"), CLI("Estado"), CLI("Compras"), CLI("Vitrine")
JOGAR(3 + Config.RODADA.INTRO)
LIMPO("ao começar")
local function acha(pai, nome) return pai and pai:FindFirstChild(nome, true) end
local function painel(nome) local g = PG:FindFirstChild("Paineis") return g and g:FindFirstChild(nome) end
local function traje(pele) return acha(painel("guarda_roupa"), "Traje_" .. pele) end
local function toque(pai, nome)
	local b = acha(pai, nome)
	b = b and (b:IsA("TextButton") and b or b:FindFirstChild("Botao", true))
	if b then FIRE(b.Activated) end
	return b ~= nil
end
local function vestir(pele) return toque(traje(pele), "Botao") end
--- o que o cartão diz agora
local function diz(pele)
	local f = traje(pele)
	if not f then return nil end
	if f.Vestindo.Visible then return f.Vestir.Visible and "os dois" or L("gr_vestindo") end
	return f.Vestir.Visible and f.Vestir.Estado.Text or "nada"
end
local function pecas() local n = 0 for _, x in ipairs(Regra.PELES) do if traje(x) then n = n + 1 end end return n end
local n = 0
local function pagar(chave)
	n = n + 1
	local r = mercado.ProcessReceipt({ PlayerId = EU.UserId, ProductId = IDS[chave], PurchaseId = "g" .. n, CurrencySpent = 1, PlaceIdWherePurchased = 1 })
	FIRE(MS.PromptProductPurchaseFinished, EU.UserId, IDS[chave], true)
	return r
end
local function vestido() local p = EU.Character:FindFirstChild(Regra.PASTA) return p and p:GetAttribute("Pele") or nil end

-- 1. da ficha dos uniformes, antes de comprar ------------------------------------------------------------------------------------------------
MOCK_COMPRAS = {}
Menus.loja(nil, "skins")
JOGAR(0.3)
check(acha(painel("loja"), "Comprar") and acha(painel("loja"), "Roupas").Texto.Text == L("gr_ver"), "ficha dos uniformes: comprar ou ver todos")
check(acha(painel("loja"), "Comprar").Texto.Text == L("loja_comprar", { n = 29 }), "com o preço desta pessoa")
toque(painel("loja"), "Roupas")
JOGAR(0.3)
check(Paineis.qual() == "guarda_roupa" and not painel("loja") and pecas() == 6, "abre o guarda-roupa com os seis cartões")
check(diz("propria") == L("gr_vestindo"), "a minha roupa é a que está valendo")
for _, x in ipairs({ "mensageiro", "governanta", "zelador", "gerente" }) do check(diz(x) == L("gr_skins", { n = 29 }), x .. ": diz que são quatro por esse preço: " .. tostring(diz(x))) end
check(diz("honra") == L("gr_vip"), "o de honra é do VIP")
local ant = nil
for _, x in ipairs(Regra.PELES) do
	local f = traje(x)
	local im = acha(f, "Foto").Image
	if x == "propria" then
		check(im == "rbxthumb://type=Avatar&id=" .. EU.UserId .. "&w=420&h=420", "a foto da minha roupa é a do meu avatar: " .. im)
	else
		check(type(Ids.imagens["uni_" .. x]) == "number" and im:find(string.format("%.0f", Ids.imagens["uni_" .. x]), 1, true), x .. ": tem foto de verdade")
	end
	local a, b = f.Position.X.Offset, f.Position.X.Offset + f.Size.X.Offset
	check(a >= 8 and b <= 692 and f.Position.Y.Offset + f.Size.Y.Offset <= 288 and (not ant or a >= ant + 4), x .. ": cabe no armário sem encostar no vizinho")
	ant = b
end

-- 2. o que ainda não é da pessoa leva à ficha com o preço; não compra nem veste sozinho ----------------------------------------------------------
vestir("zelador")
JOGAR(0.3)
check(Paineis.qual() == "loja" and Vitrine.qual() == "skins" and acha(painel("loja"), "Comprar"), "uniforme que não é meu: volta à ficha dos uniformes")
toque(painel("loja"), "Roupas")
vestir("honra")
JOGAR(0.3)
check(Vitrine.qual() == "vip" and acha(painel("loja"), "Roupas").Texto.Text == L("gr_honra"), "traje de honra: leva à ficha do VIP, que também mostra o traje")
check(#MOCK_COMPRAS == 0 and Estado.config.pele == "propria", "nenhuma janela de compra se abriu e nada foi pedido")
toque(painel("loja"), "Roupas")
toque(painel("guarda_roupa"), "Fechar")
check(Vitrine.qual() == "vip", "voltar devolve a ficha de onde vim")

-- 3. a compra chega com o guarda-roupa aberto ----------------------------------------------------------------------------------------------------
toque(acha(painel("loja"), "Item_skins"), "Botao")
toque(painel("loja"), "Comprar")
check(#MOCK_COMPRAS == 1 and MOCK_COMPRAS[1][2] == IDS.skins, "comprar abre a janela do Roblox")
FIRE(MS.PromptProductPurchaseFinished, EU.UserId, IDS.skins, true)
Vitrine.roupas(nil, "skins")
check(diz("gerente") == L("gr_skins", { n = 29 }), "pagou, mas o recibo não chegou: ainda não veste")
check(pagar("skins") == Enum.ProductPurchaseDecision.PurchaseGranted, "o recibo chega ao servidor")
JOGAR(0.3)
check(Paineis.qual() == "guarda_roupa" and diz("gerente") == L("gr_vestir") and diz("honra") == L("gr_vip"), "os quatro liberam na hora, sem reabrir; o do VIP continua fechado")
LIMPO("depois da compra")

-- 4. vestir: a tela responde na hora e quem veste é o servidor -------------------------------------------------------------------------------------
vestir("zelador")
check(diz("zelador") == L("gr_vestindo") and diz("propria") == L("gr_vestir"), "o cartão muda na hora")
JOGAR(1.5)
check(EU:GetAttribute("Pele") == "zelador" and ctx.loja.pele(EU) == "zelador", "o servidor aceitou")
check(diz("zelador") == L("gr_vestindo") and acha(traje("zelador"), "Foto") ~= nil, "e a tela continua dizendo o mesmo")
JOGAR(3)
check(banco.dados["j_" .. EU.UserId] ~= nil, "a escolha vai para os dados da pessoa")
vestir("mensageiro")
vestir("gerente")
JOGAR(1.5)
check(EU:GetAttribute("Pele") == "gerente", "dois toques seguidos: vale o último")
vestir("gerente")
JOGAR(1)
check(Paineis.qual() == "guarda_roupa" and EU:GetAttribute("Pele") == "gerente", "tocar no que já visto não muda nada")

-- 5. num corpo R15 de verdade ----------------------------------------------------------------------------------------------------------------------
MONTAR_R15(EU.Character, CORPOS[1])
ctx.vestir(EU, nil, true)
JOGAR(0.5)
check(vestido() == "gerente", "o personagem está de gerente: " .. tostring(vestido()))
vestir("propria")
JOGAR(1.5)
check(EU:GetAttribute("Pele") == "propria" and vestido() == nil, "minha roupa: o uniforme sai do corpo")
vestir("governanta")
JOGAR(1.5)
check(vestido() == "governanta", "e outro entra: " .. tostring(vestido()))

-- 6. VIP ---------------------------------------------------------------------------------------------------------------------------------------------
pagar("vip")
JOGAR(0.4)
check(diz("honra") == L("gr_vestir"), "virou VIP: o traje de honra libera")
vestir("honra")
JOGAR(1.5)
check(vestido() == "honra", "e veste: " .. tostring(vestido()))
Vitrine.abrir(nil, "vip")
JOGAR(0.2)
check(acha(painel("loja"), "Pronto") and acha(painel("loja"), "Roupas") and not acha(painel("loja"), "Comprar"), "VIP comprado: a ficha diz que já vale e ainda leva ao traje")
toque(acha(painel("loja"), "Item_skins"), "Botao")
check(acha(painel("loja"), "Roupas").Texto.Text == L("gr_abrir") and not acha(painel("loja"), "Pronto") and not acha(painel("loja"), "Comprar"), "uniformes comprados: o botão grande abre o guarda-roupa")
toque(painel("loja"), "Roupas")
check(Paineis.qual() == "guarda_roupa" and diz("honra") == L("gr_vestindo"), "que abre no que estou vestindo")

-- 7. idioma, fechar e por cima do menu -------------------------------------------------------------------------------------------------------------
Estado.idioma = "en"
Paineis.refazer()
check(acha(painel("guarda_roupa"), "Titulo").Text == Textos.t("en", "gr_tit") and acha(traje("zelador"), "Nome").Text == Textos.t("en", "tr_zelador"), "trocar o idioma refaz a tela")
Estado.idioma = "pt"
Paineis.fechar()
check(not painel("guarda_roupa") and Paineis.qual() == nil, "o botão de voltar do aparelho fecha tudo")
vestir("propria")
local menu = 0
Vitrine.roupas(function(alca) alca.aoFechar = function() menu = menu + 1 end end, "skins")
check(painel("guarda_roupa") and menu == 0, "por cima do menu de entrada")
Paineis.fechar()
check(menu == 1, "e ao fechar o menu volta")
JOGAR(0.5)
LIMPO("depois do guarda-roupa")

-- 8. só o que existe à venda (ou já é da pessoa) aparece ----------------------------------------------------------------------------------------------
Ids.produtos = { vip = IDS.vip }
EU:SetAttribute("Itens", "")
Vitrine.roupas(nil, "vip")
check(pecas() == 2 and traje("propria") and traje("honra"), "sem o produto dos uniformes: só a minha roupa e o do VIP")
check(math.abs(traje("propria").Position.X.Offset - (700 - traje("honra").Position.X.Offset - 108)) < 1.5, "centrados")
check(diz("propria") == L("gr_vestindo"), "sem o item, a tela mostra o que vale: a minha roupa")
Paineis.fechar()
Ids.produtos = IDS

-- 9. teste dos admins: liga, veste, desliga e a roupa sai ----------------------------------------------------------------------------------------------
local Ana = COLEGAS[1]
check(ctx.loja.pele(Ana) == "propria" and not ctx.loja.acao(Ana, "loja_teste", "skins"), "quem não cuida do jogo não testa")
Config.ADMIN.IDS = { Ana.UserId }
ctx.Dados.configurar(Ana, { pele = "zelador" })
check(ctx.loja.pele(Ana) == "propria", "pedir sem ter não veste")
check(ctx.loja.acao(Ana, "loja_teste", "skins") and ctx.loja.pele(Ana) == "zelador", "teste ligado: a roupa pedida passa a valer")
check(ctx.loja.acao(Ana, "loja_teste", "skins") and ctx.loja.pele(Ana) == "propria", "teste desligado: volta à roupa da pessoa")

FIM()
