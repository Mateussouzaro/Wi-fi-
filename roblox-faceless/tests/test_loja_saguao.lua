-- FACELESS-LOJA: a loja no saguão, com servidor e cliente ligados: a bandeja de achados e perdidos no balcão, a placa na tela, o menu principal e a compra
-- que vale para a próxima partida. Num lugar sem nada à venda o balcão é só enfeite.
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local Config, Ids, Textos, D = require(SHARED.Config), require(SHARED.Ids), require(SHARED.Textos), require(SHARED.LobbyDados)
local IDS = { radar = 101, lanterna = 102, corrida = 103, renascer = 104, vip = 105, renascer1 = 107, pilhas3 = 108 }
local function L(k, v) return Textos.t("pt", k, v) end
local MS, mercado = game:GetService("MarketplaceService"), {}
rawset(MS, "GetProductInfoAsync", function(_, id) for k, v in pairs(IDS) do if v == id then return { PriceInRobux = Config.LOJA.ITENS[k].preco } end end error("HTTP 404") end)
rawset(game:GetService("SocialService"), "CanSendGameInviteAsync", function() return true end)
Config.ADMIN.IDS = {}
Ids.produtos = IDS
DUPLA.subir({ modo = "LOBBY", dados = D, z = 30, outros = 1, loja = DATASTORE_MEMORIA(), produtos = IDS, mercado = mercado, viagem = { paraPartida = function() return false, "x", "x" end, paraLobby = function() return true end } })
local Menus, Paineis, Estado, Vitrine, Hud, Radar = CLI("Menus"), CLI("Paineis"), CLI("Estado"), CLI("Vitrine"), CLI("Hud"), CLI("Radar")
JOGAR(1)
LIMPO("ao chegar")

-- 1. o balcão -----------------------------------------------------------------------------------------------------------------------------------
local bandeja, placa, itens = nil, nil, {}
for _, sala in pairs(D.ITENS) do for _, c in ipairs(sala) do
	for _, x in ipairs(c.cima or {}) do
		if x[1] == "bandeja_achados" then bandeja = x elseif x.id == "placa_achados" then placa = x end
		if Config.LOJA.ITENS[x[1]] or x[1] == "relogio_bolso" or x[1] == "sais" or x[1] == "chave_honra" or x[1] == "lanterna_especial" or x[1] == "tenis" then itens[x[1]] = x end
	end
end end
check(bandeja and placa and placa.texto == "ACHADOS E PERDIDOS", "bandeja e placa estão no balcão")
for _, k in ipairs({ "radar", "relogio_bolso", "sais", "chave_honra", "lanterna_especial", "tenis" }) do check(itens[k] ~= nil, k .. ": exposto") end
local escrito, visor
for _, o in ipairs(workspace:GetDescendants()) do
	if o:IsA("TextLabel") and o.Text == "ACHADOS E PERDIDOS" then escrito = o end
	if o:IsA("BasePart") and o:GetAttribute("Peca") == "radar" then visor = o end
end
check(escrito ~= nil, "a placa tem o nome escrito")
check(visor ~= nil and visor:HasTag("Acende") and visor:GetAttribute("Circuito") == "sempre", "a tela do radar exposto fica acesa")
local prompt
for _, o in ipairs(workspace:GetDescendants()) do if o:IsA("ProximityPrompt") and o.Parent and o.Parent.Name == "AchadosPrompt" then prompt = o end end
check(prompt ~= nil and prompt.Enabled ~= false and prompt.MaxActivationDistance == 8, "a bandeja responde a quem chega perto")
Menus.fecharPrincipal()
JOGAR(1)
FIRE(prompt.Triggered, EU)
JOGAR(0.3)
check(CONTOU("loja_abrir", EU) == 1 and CONTOU("loja_abrir", COLEGAS[1]) == 0 and Paineis.qual() == "loja", "olhar a bandeja abre a loja, só para quem olhou")
check(VEJO("30 Robux") ~= nil and VEJO(L("lj_radar")) ~= nil, "com os preços")

-- 2. comprar no saguão: vale para a próxima partida ----------------------------------------------------------------------------------------------
local r = mercado.ProcessReceipt({ PlayerId = EU.UserId, ProductId = IDS.radar, PurchaseId = "s1", CurrencySpent = 30, PlaceIdWherePurchased = 1 })
JOGAR(0.4)
check(r == Enum.ProductPurchaseDecision.PurchaseGranted and Estado.tenho("radar") and VEJO(L("loja_seu")) ~= nil, "comprou e já é seu")
check(PG.Hud:FindFirstChild("Radar") == nil and Radar.dist == nil, "mas aqui não há mostrador: ele não anda pelo saguão")
Paineis.fechar("loja")
JOGAR(0.3)
check(EU:GetAttribute("Baterias") == nil or EU:GetAttribute("Baterias") == 0, "no saguão ninguém ganha bateria")

-- 3. a placa na tela e o menu principal ------------------------------------------------------------------------------------------------------------
local bp = PG.Hud:FindFirstChild("Botao_loja")
check(bp ~= nil and bp.Visible and bp.AbsoluteSize.Y >= 33, "no saguão: a placa da loja na tela")
FIRE(bp:FindFirstChildWhichIsA("TextButton", true).Activated)
JOGAR(0.3)
check(Paineis.qual() == "loja", "um toque nela abre a loja")
Paineis.fechar("loja")
Menus.principal()
JOGAR(0.3)
local b = VEJO(L("menu_loja"))
check(Menus.principalAberto() and b ~= nil, "e no menu principal também está")
FIRE((b:IsA("TextButton") and b or b.Parent:FindFirstChildWhichIsA("TextButton", true)).Activated)
JOGAR(0.3)
check(Paineis.qual() == "loja", "que abre a mesma vitrine")
Paineis.fechar("loja")
JOGAR(0.3)
check(Menus.principalAberto(), "e volta para o menu")
Menus.fecharPrincipal()
-- quem é VIP mostra o megafone dourado também aqui
mercado.ProcessReceipt({ PlayerId = EU.UserId, ProductId = IDS.vip, PurchaseId = "s2", CurrencySpent = 99, PlaceIdWherePurchased = 1 })
PEDIR(EU, "megafone", true)
JOGAR(0.5)
local c = CLI("Corpos")._corpos[EU]
check(c and c.molde.megafone and c.molde.megafone.Name == "MegafoneVip", "VIP no saguão: megafone dourado na mão")
LIMPO("depois de tudo")
FIM()
