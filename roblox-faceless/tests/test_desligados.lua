-- FACELESS-SISTEMAS: o que está pronto e DESLIGADO: gamepasses (sem id não existem) e os capítulos 2 a 5. O teste prova as duas coisas: que hoje
-- nada disso aparece e que, ligado, funciona sem confiar no cliente. No fim, a imitação que aparece para quem se afastou do grupo (ligada; a etapa
-- do saguão está em test_reflexos).
dofile("tests/dupla.lua")
local RS = game:GetService("ReplicatedStorage")
local Config, Ids, Textos = require(RS.Shared.Config), require(RS.Shared.Ids), require(RS.Shared.Textos)
local Regra, Capitulos = require(RS.Shared.PassesRegra), require(RS.Shared.Capitulos)
local Modulos = game:GetService("ServerStorage").Modules

-- 1. hoje: nada ligado
check(#Regra.ativos(Ids.passes) == 0, "nenhum gamepass configurado")
check(Config.IMITACAO.LIGADA == true, "imitação ligada")
for n = 1, 5 do check(Capitulos.aberto(n) == (n == 1), "capítulo " .. n .. (n == 1 and " aberto" or " fechado")) end

-- 2. passes: só id de verdade conta, e só o Roblox concede
check(#Regra.ativos({ a = 0, b = -1, c = "123", d = 7 }) == 1 and Regra.ativos({ b = 2, a = 1 })[1].chave == "a", "id vazio, negativo ou texto não vale")
local Passes = require(Modulos.Passes)
local comprou = Instance.new("BindableEvent")
local mercado = { PromptGamePassPurchaseFinished = comprou.Event, respostas = {}, vezes = 0 }
function mercado:UserOwnsGamePassAsync(uid, id)
	self.vezes = self.vezes + 1
	local r = table.remove(self.respostas, 1)
	if r == "erro" then error("HTTP 500") end
	return r
end
local esperou = 0
local ctxP = { ids = {}, mercado = mercado, spawn = function(f) f() end, esperar = function(s) esperou = esperou + s end }
local vazio = Passes.criar(ctxP)
local ana = NOVO_JOGADOR(601, "Ana")
vazio.entrar(ana)
check(mercado.vezes == 0 and vazio.tem(ana, "vip") == false, "sem id nada é perguntado ao Roblox")
ctxP.ids = { vip = 77 }
local P = Passes.criar(ctxP)
mercado.respostas = { "erro", true }
P.entrar(ana)
check(P.tem(ana, "vip") and ana:GetAttribute("Passe_vip") == true and mercado.vezes == 2 and esperou > 0, "a rede falhou uma vez: pergunta de novo e reconhece quem tem")
local leo = NOVO_JOGADOR(602, "Leo")
mercado.respostas = { false }
P.entrar(leo)
leo:SetAttribute("Passe_vip", true) -- mentira
check(not P.tem(leo, "vip"), "atributo escrito por fora não concede nada")
FIRE(comprou.Event, leo, 77, false)
check(not P.tem(leo, "vip"), "fechou a janela sem comprar")
FIRE(comprou.Event, leo, 99, true)
check(not P.tem(leo, "vip"), "compra de outra coisa")
FIRE(comprou.Event, leo, 77, true)
check(P.tem(leo, "vip"), "comprou de verdade: vale na hora")
P.sair(leo)
FIRE(comprou.Event, leo, 77, true)
check(not P.tem(leo, "vip"), "quem saiu não fica na memória")
mercado.respostas = { "erro", "erro", "erro", true }
P.entrar(leo)
check(not P.tem(leo, "vip") and P.diag.falhas == 4, "Roblox fora do ar: desiste sem conceder")

-- 3. o jogo de hoje não mostra loja; com um id de verdade o botão aparece e quem cobra é a janela do Roblox
DUPLA.subir({ outros = 1 })
check(ctx.passes ~= nil and #ctx.passes.ativos == 0 and ctx.imitacao ~= nil, "servidor sobe sem passes e com a imitação")
local Menus, Paineis, Estado = CLI("Menus"), CLI("Paineis"), CLI("Estado")
JOGAR(12.5)
Menus.loja()
check(Paineis.qual() ~= "loja" and not VEJO("Robux"), "sem passes a loja nem abre")
local pedidos = {}
local MS = game:GetService("MarketplaceService")
rawset(MS, "PromptGamePassPurchase", function(_, plr, id) table.insert(pedidos, { plr, id }) end)
rawset(MS, "GetProductInfoAsync", function(_, id) return { Name = "Passe de teste " .. id, PriceInRobux = 49 } end)
Ids.passes = { vip = 77 }
Menus.loja()
check(Paineis.qual() == "loja" and VEJO("Passe de teste 77") ~= nil and VEJO("49 Robux") ~= nil, "com id: nome e preço vindos do Roblox")
local botao = VEJO("49 Robux")
FIRE(botao.Parent.Botao.Activated)
check(#pedidos == 1 and pedidos[1][1] == EU and pedidos[1][2] == 77, "comprar abre a janela do Roblox")
check(EU:GetAttribute("Passe_vip") == nil, "abrir a janela não concede nada")
Paineis.fechar("loja")
Ids.passes = {}

-- 4. imitação: regras e uma aparição inteira
local Imitacao = require(Modulos.Imitacao)
local C = Config.IMITACAO
local function alvo(id, x, z, extra)
	local a = { id = id, pos = Vector3.new(x, 14, z) }
	for k, v in pairs(extra or {}) do a[k] = v end
	return a
end
local juntos = { alvo(1, 0, 0), alvo(2, 10, 0) }
check(Imitacao.escolher(juntos, C) == nil, "juntos: ninguém é enganado")
local a, b, c = alvo(1, 0, 0), alvo(2, 90, 0), alvo(3, 100, 0)
local v, copia = Imitacao.escolher({ a, b, c }, C)
check(v == a and copia == c, "a pessoa isolada vê o colega mais distante")
check(Imitacao.escolher({ alvo(1, 0, 0, { escondido = "x" }), b, c }, C) == nil, "quem está escondido fica em paz")
local pontos = { Vector3.new(12, 14, 0), Vector3.new(30, 14, 0), Vector3.new(50, 14, 0), Vector3.new(300, 14, 0), Vector3.new(40, 0, 0) }
check(Imitacao.lugar(a, pontos, C, function() return true end) == pontos[3], "aparece no ponto mais distante do alcance, no mesmo andar")
check(Imitacao.lugar(a, pontos, C, function(_, p) return p.X < 40 end) == pontos[2], "só onde a vítima enxerga")
check(Imitacao.lugar(a, pontos, C, function() return false end) == nil, "sem visão não aparece")
local agora, enviados, provocou, alvos = 1000, {}, 0, { a, b }
local pasta = Instance.new("Folder")
local quieto = false
local I = Imitacao.criar({ quieto = function() return quieto end, agora = function() return agora end, rng = function() return 0.5 end, spawn = function(f) f() end, alvos = function() return alvos end, porId = function(id) return { UserId = id } end,
	pontos = pontos, pasta = pasta, linha = function() return true end, enviar = function(id, ev) table.insert(enviados, { id, ev }) end, provocar = function() provocou = provocou + 1 end,
	corpo = function()
		local m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Name, p.Parent = "HumanoidRootPart", m
		m.PrimaryPart = p
		return m
	end })
agora = agora + C.PAUSA + 1
C.LIGADA = false
I.passo()
check(I.ativa == nil, "desligada: nada acontece mesmo na hora certa")
C.LIGADA = true
I.passo()
check(I.ativa ~= nil and I.ativa.modelo:HasTag("Reflexo") and I.ativa.modelo:GetAttribute("Lanterna") == false and I.ativa.modelo.HumanoidRootPart.Anchored, "de pé, sem lanterna, animada pelo cliente")
check(#pasta:GetChildren() == 1 and #enviados == 1 and enviados[1][1] == 1 and enviados[1][2].id == 2, "ligada: a cópia do colega aparece só para a vítima ouvir")
local frase = enviados[1][2].i
agora = agora + C.REPETE + 0.1
I.passo()
check(#enviados == 2 and enviados[2][2].i == frase, "repete exatamente a mesma frase (é o sinal)")
a.pos = pontos[3] + Vector3.new(-C.PERTO + 1, 0, 0)
I.passo()
check(I.ativa == nil and #pasta:GetChildren() == 0 and provocou == 1, "chegou perto: some e chama a criatura")
a.pos = Vector3.new(0, 14, 0)
agora = agora + C.PAUSA + 6
I.passo()
check(I.ativa ~= nil, "volta depois da pausa")
b.pos = pontos[3] + Vector3.new(5, 0, 0)
I.passo()
check(I.ativa == nil and provocou == 1, "o colega de verdade chega: some sem castigo")
b.pos = Vector3.new(90, 14, 0)
agora = agora + C.PAUSA + 6
I.passo()
quieto = true
I.passo()
check(I.ativa == nil and #pasta:GetChildren() == 0 and provocou == 1, "durante a etapa do saguão ela não aparece")
-- no aparelho: a fala é rotulada como do jogo
FIRE(ctx.remotos.Evento.OnClientEvent, { tipo = "imitacao", id = COLEGAS[1].UserId, i = 1 })
check(VEJO("MENSAGEM DO JOGO") ~= nil and VEJO("Colega1") ~= nil, "a fala aparece rotulada como mensagem do jogo")
check(#DIAG.falhas == 0, "nenhuma falha no cliente")
FIM()
