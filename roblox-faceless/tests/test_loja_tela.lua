-- FACELESS-LOJA: a loja vista do aparelho, com servidor e cliente ligados numa partida: a vitrine, a janela do Roblox, o recibo que vira item na mão, o radar,
-- a lanterna especial e a oferta de quem caiu. Nada é concedido pela tela: só o recibo do Roblox no servidor entrega.
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local Config, Ids, Textos = require(SHARED.Config), require(SHARED.Ids), require(SHARED.Textos)
local C, CC = Config.LOJA, Config.CAIDO
local IDS = { radar = 101, lanterna = 102, corrida = 103, renascer = 104, vip = 105, renascer1 = 107, pilhas3 = 108 } -- sem os uniformes: ainda não estão à venda
local function L(k, v) return Textos.t("pt", k, v) end
local MS, mercado = game:GetService("MarketplaceService"), {}
local consultas = 0
rawset(MS, "GetProductInfoAsync", function(_, id)
	consultas = consultas + 1
	if id == IDS.vip then return { PriceInRobux = 79 } end -- preço regional desta pessoa
	for k, v in pairs(IDS) do if v == id then return { PriceInRobux = C.ITENS[k].preco } end end
	error("HTTP 404")
end)
Config.ADMIN.IDS = {}
local banco = DATASTORE_MEMORIA()
Ids.produtos = {}
DUPLA.subir({ outros = 1, loja = banco, produtos = IDS, mercado = mercado })
local Ana = COLEGAS[1]
local Menus, Paineis, Estado, Compras, Vitrine, Socorro, Radar, Hud, PP = CLI("Menus"), CLI("Paineis"), CLI("Estado"), CLI("Compras"), CLI("Vitrine"), CLI("Socorro"), CLI("Radar"), CLI("Hud"), CLI("PrimeiraPessoa")
local S = ctx.partida
JOGAR(3 + Config.RODADA.INTRO)
check(S.r.fase == "JOGANDO" and Estado.fase() == "JOGANDO", "partida andando nos dois lados")
LIMPO("ao começar")
local function acha(pai, nome) return pai and pai:FindFirstChild(nome, true) end
local function painel() local g = PG:FindFirstChild("Paineis") return g and g:FindFirstChild("loja") end
local function texto(nome) local o = acha(painel(), nome) return o and o.Text or "" end
local function dizFicha(t) for _, o in ipairs(acha(painel(), "Ficha"):GetDescendants()) do if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:find(t, 1, true) then return true end end return false end
local function toque(pai, nome) -- toca na chapa com este nome
	local b = acha(pai, nome)
	b = b and (b:IsA("TextButton") and b or b:FindFirstChild("Botao", true))
	if b then FIRE(b.Activated) end
	return b ~= nil
end
--- papelzinho de aviso na tela do jogo (ela fica escondida enquanto um painel está aberto; o aviso espera embaixo)
local function avisado(t) for _, o in ipairs(PG.Hud:GetDescendants()) do if o:IsA("TextLabel") and o.Parent.Name == "Aviso" and o.Text == t then return true end end return false end
local recibos = 0
--- o Roblox manda o recibo ao servidor e fecha a janela no aparelho
local function pagar(chave, id)
	recibos = recibos + 1
	local r = mercado.ProcessReceipt({ PlayerId = EU.UserId, ProductId = IDS[chave], PurchaseId = id or "r" .. recibos, CurrencySpent = C.ITENS[chave].preco, PlaceIdWherePurchased = 1 })
	FIRE(MS.PromptProductPurchaseFinished, EU.UserId, IDS[chave], true)
	return r
end

-- 1. sem produto no Roblox não há loja nenhuma -----------------------------------------------------------------------------------------
Menus.loja()
check(painel() == nil and not Compras.vende(), "sem produtos a loja não abre")
Menus.pausa()
check(VEJO(L("continuar")) and not VEJO(L("menu_loja")), "nem aparece no menu de pausa")
Paineis.fechar("pausa")

-- 2. a vitrine ------------------------------------------------------------------------------------------------------------------------------
Ids.produtos = IDS
Menus.pausa()
local bLoja = VEJO(L("menu_loja"))
check(bLoja ~= nil, "com produtos: Loja no menu de pausa")
local fundo = 0
for _, o in ipairs(PG.Paineis.pausa:GetDescendants()) do if o:IsA("TextButton") then fundo = math.max(fundo, o.Parent.Position.Y.Offset + o.Parent.Size.Y.Offset) end end
check(fundo <= 284, "e os botões da pausa continuam dentro da folha: " .. fundo)
FIRE((bLoja:IsA("TextButton") and bLoja or bLoja.Parent.Botao).Activated)
JOGAR(0.3)
check(painel() ~= nil and Paineis.qual() == "loja" and not VEJO(L("continuar")), "a loja toma o lugar da pausa")
local n = 0
for _, x in ipairs(C.ORDEM) do if acha(painel(), "Item_" .. x) then n = n + 1 end end
check(n == 8 and not acha(painel(), "Item_skins"), "oito nichos; o que não tem produto não aparece")
for _, x in ipairs(C.ORDEM) do
	local o = acha(painel(), "Item_" .. x)
	if o then
		local ic = Ids.imagens["loja_" .. x]
		check(type(ic) == "number" and acha(o, "Foto").Image:find(string.format("%.0f", ic), 1, true), x .. ": tem foto de verdade")
	end
end
JOGAR(0.3)
check(acha(acha(painel(), "Item_radar"), "Selo").TextLabel.Text == "30 Robux", "preço no selo")
check(acha(acha(painel(), "Item_vip"), "Selo").TextLabel.Text == "79 Robux", "o preço é o que o Roblox cobra desta pessoa")
check(acha(acha(painel(), "Item_megafone"), "Selo").TextLabel.Text == L("loja_gratis"), "o megafone é de graça")
local antes = consultas
JOGAR(1)
check(consultas == antes, "e o preço não é perguntado de novo a cada quadro")
check(Vitrine.qual() == "radar" and texto("Nome") == L("lj_radar") and dizFicha("27 metros"), "o primeiro já vem escolhido, com o alcance da tabela")
toque(acha(painel(), "Item_vip"), "Botao")
check(Vitrine.qual() == "vip" and texto("Nome") == L("lj_vip") and dizFicha("79 ROBUX"), "tocar em outro nicho troca a ficha")
toque(acha(painel(), "Item_megafone"), "Botao")
check(not acha(painel(), "Comprar") and dizFicha(L("loja_usar")), "o que é de graça não tem botão de compra")
toque(acha(painel(), "Item_pilhas3"), "Botao")
check(acha(painel(), "Trocar") ~= nil and acha(painel(), "Comprar") ~= nil, "avulso: Robux ou fichas")
check(not acha(painel(), "Testar"), "teste grátis só para quem cuida do jogo")

-- 3. comprar --------------------------------------------------------------------------------------------------------------------------------
MOCK_COMPRAS = {}
toque(acha(painel(), "Item_radar"), "Botao")
toque(painel(), "Comprar")
check(#MOCK_COMPRAS == 1 and MOCK_COMPRAS[1][1] == "produto" and MOCK_COMPRAS[1][2] == IDS.radar, "comprar abre a janela do Roblox")
check(Compras.fase == "janela" and not acha(painel(), "Comprar") and dizFicha(L("of_esperando")), "enquanto ela está aberta o botão espera")
check(not Compras.comprar("vip") and #MOCK_COMPRAS == 1, "uma janela de cada vez")
FIRE(MS.PromptProductPurchaseFinished, EU.UserId, IDS.radar, false)
check(Compras.fase == nil and acha(painel(), "Comprar") and not ctx.loja.tem(EU, "radar") and not PG.Hud:FindFirstChild("Radar"), "fechou sem comprar: nada muda")
toque(painel(), "Comprar")
FIRE(MS.PromptProductPurchaseFinished, EU.UserId, IDS.radar, true)
JOGAR(0.5)
check(Compras.fase == "gravando" and dizFicha(L("loja_gravando")) and not ctx.loja.tem(EU, "radar"), "o aviso do aparelho não concede nada: quem entrega é o recibo")
JOGAR(12.5)
check(Compras.fase == "demora" and dizFicha(L("loja_demora")), "demorou: diz para não comprar de novo")
check(pagar("radar") == Enum.ProductPurchaseDecision.PurchaseGranted, "o recibo chega ao servidor")
JOGAR(0.4)
check(Compras.fase == nil and Estado.tenho("radar") and dizFicha(L("loja_seu")) and not acha(painel(), "Comprar"), "entregue: a ficha muda na hora, com a loja aberta")
check(acha(acha(painel(), "Item_radar"), "Selo").TextLabel.Text == L("loja_seu"), "e o selo do nicho também")
check(avisado(L("loja_novo", { item = L("lj_radar") })), "com um aviso para quando fechar a loja")
check(banco.dados["j_" .. EU.UserId].itens.radar == true, "e está gravado")
rawset(MS, "PromptProductPurchase", function() error("a compra está desligada nesta conta") end)
toque(acha(painel(), "Item_vip"), "Botao")
toque(painel(), "Comprar")
check(Compras.fase == "erro" and dizFicha(L("loja_erro")), "a janela não abriu: diz que falhou")
JOGAR(5)
check(Compras.fase == nil and acha(painel(), "Comprar"), "e dá para tentar de novo")
rawset(MS, "PromptProductPurchase", nil)
Paineis.fechar("loja")
JOGAR(0.4)
check(Vitrine.qual() == nil and not painel(), "fechou")
LIMPO("depois da loja")

-- 4. radar ----------------------------------------------------------------------------------------------------------------------------------
local M = ctx.monstro
local function ele(pos, s)
	M.pos = pos
	JOGAR(s, function()
		M.ia.estado = "PATROL"
		M.pos = pos
		return false
	end)
end
local eu3 = EU.Character.HumanoidRootPart.Position
local mostrador = PG.Hud:FindFirstChild("Radar")
check(mostrador ~= nil and mostrador.Visible, "o mostrador entrou na tela sem reiniciar nada")
M.ia.estado = "OCULTO"
JOGAR(2)
check(VEJO(L("rd_nada")) and Radar.dist == nil and not mostrador.Tela.Ele.Visible, "ele não anda pelo hotel: sem sinal")
local bipes = TOCOU("tecla")
ele(eu3 + Vector3.new(0, -3, -14), 3)
check(Radar.dist and math.abs(Radar.dist - 14.3) < 1 and mostrador.Tela.Ele.Visible and VEJO(L("rd_m", { n = 4 })), "perto: o ponto e os metros (" .. tostring(Radar.dist) .. ")")
local rapido = TOCOU("tecla") - bipes
check(rapido >= 4, "e apita: " .. rapido .. " bipes em 3 s")
bipes = TOCOU("tecla")
ele(eu3 + Vector3.new(0, -3, -80), 3)
check(TOCOU("tecla") - bipes < rapido, "de longe apita menos: " .. (TOCOU("tecla") - bipes))
-- o ponteiro acompanha a câmera
local cam = CAM.CFrame
local function pontoCom(dir)
	CAM.CFrame = CFrame.lookAt(eu3, eu3 + dir)
	Radar.passo(1 / 60)
	local q = mostrador.Tela.Ele.Position
	return q.X.Scale - 0.5, q.Y.Scale - 0.5
end
local x, y = pontoCom(Vector3.new(0, 0, -1))
check(math.abs(x) < 0.06 and y < -0.2, "olhando para ele: ponto em cima")
x, y = pontoCom(Vector3.new(1, 0, 0))
check(x < -0.2 and math.abs(y) < 0.06, "virei para a direita: ele fica à esquerda")
CAM.CFrame = cam
ele(eu3 + Vector3.new(0, 12, -20), 1.5)
check(mostrador.Faixa.Andar.Visible and mostrador.Faixa.Andar.Rotation == 0, "um andar acima: a seta para cima")
ele(eu3 + Vector3.new(0, -3, -300), 2)
check(Radar.dist == nil and VEJO(L("rd_nada")), "longe demais: sem sinal")
check(CONTOU("radar", Ana) == 0, "quem não tem radar não recebe a posição dele")
M.ia.estado = "OCULTO"
LIMPO("com o radar")

-- 5. lanterna especial e megafone de honra, na minha mão ----------------------------------------------------------------------------------
local moldes = RS_MOLDES or game:GetService("ReplicatedStorage").Moldes
check(moldes:FindFirstChild("LanternaEspecial") and moldes:FindFirstChild("MegafoneVip"), "os dois modelos esperam no aparelho")
check(PP.molde(EU, "Lanterna").Name == "Lanterna" and math.abs(PP._partes().luz.Range - Config.LANTERNA.ALCANCE) < 1e-6, "antes: a lanterna comum")
local velha = PP._partes().lanterna
pagar("lanterna")
JOGAR(0.3)
check(PP.molde(EU, "Lanterna").Name == "LanternaEspecial" and PP._partes().lanterna ~= velha and PP._partes().luz.Range == C.LANTERNA.ALCANCE, "comprou: outra lanterna na mão, no meio da partida")
if not EU:GetAttribute("Lanterna") then PEDIR(EU, "lanterna") end
JOGAR(1)
check(math.abs(PP._partes().luz.Brightness - C.LANTERNA.BRILHO) < 0.01 and PP._partes().luz.Enabled, "e o feixe é o dela")
pagar("vip")
JOGAR(0.3)
check(PP.molde(EU, "Megafone").Name == "MegafoneVip" and PP.molde(Ana, "Megafone").Name == "Megafone", "VIP: megafone dourado, só para ele")
check(EU:GetAttribute("Itens") == "lanterna,radar,vip", "o que é meu está publicado para os colegas verem")

-- e na mão dos colegas: cada um com o que comprou
local Corpos = CLI("Corpos")
local function dela(campo) local c = Corpos._corpos[Ana] return c and c[campo], c and c.molde[campo] end
PEDIR(Ana, "lanterna")
JOGAR(0.5)
local ml, mol = dela("lanterna")
check(ml and mol and mol.Name == "Lanterna", "a Ana acendeu a lanterna comum")
check(mercado.ProcessReceipt({ PlayerId = Ana.UserId, ProductId = IDS.lanterna, PurchaseId = "ana1", CurrencySpent = 45, PlaceIdWherePurchased = 1 }) == Enum.ProductPurchaseDecision.PurchaseGranted, "ela compra a especial")
JOGAR(0.4)
local ml2, mol2 = dela("lanterna")
check(ml2 and ml2 ~= ml and ml.Parent == nil and mol2.Name == "LanternaEspecial", "eu a vejo trocar de lanterna na hora")
local luzAna = Ana.Character.Head.Feixe.Lanterna
check(luzAna.Range == C.LANTERNA.ALCANCE and math.abs(luzAna.Brightness - C.LANTERNA.BRILHO) < 0.6, "com o feixe mais forte")
PEDIR(Ana, "megafone", true)
JOGAR(0.5)
check(select(2, dela("megafone")).Name == "Megafone", "o megafone dela continua o comum")
mercado.ProcessReceipt({ PlayerId = Ana.UserId, ProductId = IDS.vip, PurchaseId = "ana2", CurrencySpent = 99, PlaceIdWherePurchased = 1 })
JOGAR(0.4)
check(select(2, dela("megafone")).Name == "MegafoneVip", "virou VIP: megafone dourado, com ele erguido")
PEDIR(Ana, "megafone", false)
PEDIR(Ana, "lanterna")
JOGAR(0.5)
check(dela("lanterna") == nil and dela("megafone") == nil, "guardou os dois: nada sobra na mão")
LIMPO("com os itens na mão")

-- 6. caí --------------------------------------------------------------------------------------------------------------------------------------
local function derrubar(p)
	S.r.jogadores[p.UserId].protegidoAte = nil
	S.ferir(p, 999)
	JOGAR(0.4)
end
local function oferta() local g = PG:FindFirstChild("Socorro") return g and g:FindFirstChild("Oferta") end
check(oferta() == nil, "de pé: nenhuma oferta")
derrubar(EU)
check(S.estado(EU) == "caido" and Socorro.situacao() == "caido" and oferta() and VEJO("15 Robux"), "caí com um colega de pé: a oferta aparece com o preço")
check(not acha(oferta(), "Desistir") and not acha(oferta(), "Trocar"), "sem fichas e com gente jogando: só o que serve")
MOCK_COMPRAS = {}
toque(oferta(), "Comprar")
JOGAR(0.2)
check(#MOCK_COMPRAS == 1 and MOCK_COMPRAS[1][2] == IDS.renascer1 and S.r.jogadores[EU.UserId].compraAte ~= nil and VEJO(L("of_esperando")), "abre a janela e a partida espera por mim")
FIRE(MS.PromptProductPurchaseFinished, EU.UserId, IDS.renascer1, false)
JOGAR(0.2)
check(S.r.jogadores[EU.UserId].compraAte == nil and acha(oferta(), "Comprar"), "fechei sem comprar: não espera mais, e a oferta volta")
toque(oferta(), "Comprar")
JOGAR(0.2)
check(pagar("renascer1") == Enum.ProductPurchaseDecision.PurchaseGranted, "paguei")
JOGAR(0.4)
check(S.estado(EU) == "vivo" and oferta() == nil and VEJO(L("renasceu")) and Compras.fase == nil, "levantei na hora e a oferta some")
check(ULTIMO("levantou", "todos") and ULTIMO("levantou", "todos").renasceu, "os colegas ficam sabendo")
-- com um guardado
pagar("renascer1")
JOGAR(0.3)
check(EU:GetAttribute("Saldo_renascer") == 1, "comprado de pé: guardado")
derrubar(EU)
check(oferta() and VEJO(L("of_tem", { n = 1 })) and not acha(oferta(), "Comprar"), "caí com um guardado: não me vende outro")
toque(oferta(), "Levantar")
JOGAR(0.4)
check(S.estado(EU) == "vivo" and EU:GetAttribute("Saldo_renascer") == 0, "um toque e levanto")
-- com fichas
ctx.Dados.mudar(EU, function(q) q.fichas = q.fichas + 130 end)
derrubar(EU)
JOGAR(0.3)
check(acha(oferta(), "Trocar") ~= nil, "com fichas ganhas jogando: dá para trocar")
toque(oferta(), "Trocar")
JOGAR(0.4)
check(S.estado(EU) == "vivo" and EU:GetAttribute("Saldo_renascer") == 0 and EU:GetAttribute("Fichas") == 130 - C.ITENS.renascer1.fichas, "e levanto com elas")
-- a queda de verdade: o relógio e o painel por cima
derrubar(EU)
Menus.pausa()
JOGAR(0.2)
check(oferta() == nil, "com um painel aberto a oferta sai da frente")
Paineis.fechar("pausa")
JOGAR(0.2)
check(oferta() ~= nil, "e volta")
JOGAR(CC.JANELA)
check(S.estado(EU) == "morto" and Socorro.situacao() == "fora" and oferta() and VEJO(L("of_voltar")), "fiquei para trás: ainda posso voltar")
pagar("renascer1")
JOGAR(0.5)
check(S.estado(EU) == "vivo" and oferta() == nil, "voltei para a partida")
-- todos no chão: a última chance conta, e quem não quer deixa acabar
derrubar(Ana)
derrubar(EU)
JOGAR(0.5)
check(VEJO(L("of_ultima")) and acha(oferta(), "Desistir") and S.r.ultimaAte ~= nil, "todos caíram: o tempo da última chance na tela")
-- renascimentos infinitos: ninguém oferece nada a quem vai levantar sozinho
pagar("renascer")
JOGAR(0.3)
check(Socorro.situacao() == nil and oferta() == nil and VEJO("O relógio volta") ~= nil, "comprei o infinito caído: na hora vira só a contagem, sem oferta")
JOGAR(CC.INFINITO_S)
check(S.estado(EU) == "vivo" and S.r.fase == "JOGANDO" and VEJO(L("levantou_inf")), "e levanto sozinho, com a partida viva")
LIMPO("depois das quedas")

-- 7. o fim: quem deixa acabar, e o teste de quem cuida do jogo ---------------------------------------------------------------------------------
Config.ADMIN.IDS = { EU.UserId }
EU:SetAttribute("Admin", true)
Menus.loja(nil, "corrida")
check(Vitrine.qual() == "corrida" and acha(painel(), "Testar") ~= nil, "admin: botão de teste")
toque(painel(), "Testar")
JOGAR(0.3)
check(Estado.tenho("corrida") and avisado(L("loja_teste", { item = L("lj_corrida") })) and dizFicha(L("loja_parar")), "testa sem pagar")
check(banco.dados["j_" .. EU.UserId].itens.corrida == nil, "e nada é gravado")
JOGAR(0.3)
toque(painel(), "Testar")
JOGAR(0.3)
check(not Estado.tenho("corrida") and dizFicha(L("loja_testar")), "para de testar")
Paineis.fechar("loja")
Ana:SetAttribute("Saldo_renascer", 0)
ctx.loja.dados(EU, { itens = {}, saldo = { renascer = 0, pilhas = 0 }, fichas = 0, config = {} }) -- como quem nunca comprou nada
derrubar(EU)
JOGAR(0.5)
check(oferta() and acha(oferta(), "Desistir"), "outra vez todos no chão")
toque(oferta(), "Desistir")
JOGAR(0.4)
check(S.r.fase == "JOGANDO" and S.r.jogadores[EU.UserId].desistiu and S.r.ultimaAte ~= nil, "eu desisti, mas a Ana ainda pode comprar: a partida espera por ela")
PEDIR(Ana, "desistir")
JOGAR(1)
check(S.r.fase == "FIM" and oferta() == nil, "ela também: acabou, sem oferta por cima do resultado")
LIMPO("no fim")
FIM()
