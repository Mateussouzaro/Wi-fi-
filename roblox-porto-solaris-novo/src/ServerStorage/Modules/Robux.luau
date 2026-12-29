-- Posse dos passes comprados com Robux (game passes de Shared/LojaRobux). Quem decide é o Roblox
-- (UserOwnsGamePassAsync); o save guarda uma cópia (PlayerData: robux.passes) que vale quando o Roblox não responde
-- e que nunca é tirada sozinha. Comprou agora (PromptGamePassPurchaseFinished com wasPurchased = true): concede na
-- hora, sem perguntar ao Roblox, que demora a saber da compra. Um passe de carro VIP põe o carro na garagem.
-- Os pacotes de Solaris$ (produtos) entram por ProcessReceipt (Robux.processarRecibo), com o livro de recibos do
-- save (PlayerData.robux.recibos, juntado dentro do UpdateAsync): só PurchaseGranted depois de salvo.
-- Efeitos dos passes: dinheiro_dobro dobra o ganho dirigindo (Robux.ganhar); passe_vip põe a etiqueta VIP em cima do
-- personagem e o atributo VIP no jogador (Robux.tagVip). As pinturas cromada e dourada do Passe VIP: pendentes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(script.Parent.PlayerData)
local LojaRobux = require(ReplicatedStorage.Shared.LojaRobux)

local Robux = {}

-- Os serviços do Roblox usados aqui (os testes trocam por falsos).
Robux.servicos = { Marketplace = MarketplaceService :: any, Players = Players :: any }
-- Quantas vezes pergunta ao Roblox por um passe antes de desistir desta vez.
Robux.TENTATIVAS = 3
-- Segundos até a única conferência extra dos passes que o Roblox não respondeu.
Robux.RECHECAR = 60
-- O passe que dobra o dinheiro ganho dirigindo, e quanto ele multiplica.
Robux.PASSE_DOBRO = "dinheiro_dobro"
Robux.MULT_DOBRO = 2
-- O Passe VIP: a etiqueta em cima da cabeça (BillboardGui no HumanoidRootPart) e o atributo do jogador.
Robux.PASSE_VIP = "passe_vip"
Robux.ATRIBUTO_VIP = "VIP"
Robux.TAG_VIP = {
	nome = "TagVIP",
	texto = "VIP",
	tamanho = UDim2.fromOffset(90, 34),
	altura = 3.2, -- studs acima do HumanoidRootPart
	distancia = 80, -- some além disto (studs)
	cor = Color3.fromRGB(255, 205, 60),
	contorno = Color3.fromRGB(60, 35, 0),
}

-- Recado para o jogador (texto, bom = verde). Iniciar troca pelo do Bootstrap (o remote Aviso).
local avisar: (Player, string, boolean) -> () = function() end

-- O jogador tem o passe (pela cópia da sessão).
function Robux.tem(player: Player, chave: any): boolean
	local data = PlayerData.get(player)
	return data ~= nil and data.robux ~= nil and type(chave) == "string" and data.robux.passes[chave] == true
end

-- Dá um passe ao jogador: guarda na cópia do save e, se for de carro VIP, põe o carro na garagem (sem trocar o carro
-- em uso). Só passes, só com os dados carregados. Devolve false se o jogador já tinha (ou não dá para dar).
function Robux.conceder(player: Player, chave: any): boolean
	local it = type(chave) == "string" and LojaRobux.porChave[chave]
	if not it or it.tipo ~= "passe" then
		return false
	end
	local data = PlayerData.get(player)
	if not data or not data.robux or data.robux.passes[chave] then
		return false
	end
	data.robux.passes[chave] = true
	if it.carro then
		data.owned[it.carro] = true
	end
	if chave == Robux.PASSE_VIP then
		Robux.tagVip(player)
	end
	PlayerData.notify(player)
	task.spawn(PlayerData.save, player)
	return true
end

-- Soma `n` Solaris$ ganhos jogando (dirigindo): o dobro com o passe dinheiro_dobro (a posse fica na cópia da sessão:
-- Robux.carregou pergunta ao Roblox com tentativas, a compra concede na hora). Devolve quanto deu (0 = nada).
function Robux.ganhar(player: Player, n: number): number
	if type(n) ~= "number" or n <= 0 then
		return 0
	end
	local total = Robux.tem(player, Robux.PASSE_DOBRO) and n * Robux.MULT_DOBRO or n
	return PlayerData.addMoney(player, total) and total or 0
end

-- Etiqueta VIP: com o Passe VIP, põe o atributo VIP no jogador e a etiqueta no HumanoidRootPart do personagem (uma só).
-- Devolve a etiqueta, ou nil (sem o passe ou sem personagem).
function Robux.tagVip(player: Player): BillboardGui?
	if not Robux.tem(player, Robux.PASSE_VIP) then
		return nil
	end
	player:SetAttribute(Robux.ATRIBUTO_VIP, true)
	local char = player.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not raiz then
		return nil
	end
	local T = Robux.TAG_VIP
	local tag = raiz:FindFirstChild(T.nome) :: BillboardGui?
	if tag then
		return tag
	end
	local b = Instance.new("BillboardGui")
	b.Name = T.nome
	b.Size = T.tamanho
	b.StudsOffset = Vector3.new(0, T.altura, 0)
	b.MaxDistance = T.distancia
	b.AlwaysOnTop = false
	b.LightInfluence = 0
	b.Adornee = raiz
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = T.texto
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = T.cor
	t.Parent = b
	local c = Instance.new("UIStroke")
	c.Color = T.contorno
	c.Thickness = 2
	c.Parent = t
	b.Parent = raiz
	return b
end

-- Personagem novo: a etiqueta VIP volta (espera o HumanoidRootPart).
function Robux.personagem(player: Player, char: Model)
	if char:WaitForChild("HumanoidRootPart", 10) and player.Character == char then
		Robux.tagVip(player)
	end
end

-- Pergunta ao Roblox se o jogador tem o passe de id `id`: true/false, ou nil se o Roblox não respondeu depois de
-- TENTATIVAS vezes.
function Robux.consultar(player: Player, id: number): boolean?
	for tentativa = 1, Robux.TENTATIVAS do
		local ok, tem = pcall(function()
			return Robux.servicos.Marketplace:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if ok then
			return tem == true
		end
		if tentativa < Robux.TENTATIVAS then
			task.wait(tentativa)
		end
	end
	return nil
end

-- Os dados do jogador carregaram: pergunta ao Roblox só os passes (com id) que faltam na cópia do save e concede os
-- que ele tem. Se o Roblox não respondeu algum, confere de novo uma vez daqui a RECHECAR segundos (ultima = true).
function Robux.carregou(player: Player, ultima: boolean?)
	local data = PlayerData.get(player)
	if not data or not data.robux then
		return
	end
	local falhou = false
	for _, it in LojaRobux.itens do
		local id = it.tipo == "passe" and not data.robux.passes[it.chave] and LojaRobux.id(it.chave)
		if id then
			local tem = Robux.consultar(player, id)
			if PlayerData.get(player) ~= data then
				return -- saiu enquanto o Roblox respondia
			end
			if tem == nil then
				falhou = true
			elseif tem then
				Robux.conceder(player, it.chave)
			end
		end
	end
	Robux.tagVip(player) -- o Passe VIP que já estava na cópia do save
	if falhou and not ultima then
		task.delay(Robux.RECHECAR, Robux.carregou, player, true)
	end
end

-- Recibos em entrega agora (PurchaseId = true): um recibo repetido enquanto o save não volta espera.
local entregando: { [string]: boolean } = {}

-- MarketplaceService.ProcessReceipt: entrega um pacote de Solaris$. O recibo vai para o livro do save
-- (robux.recibos) dentro do UpdateAsync, depois de juntar o que outro servidor gravou: um PurchaseId já entregue
-- devolve PurchaseGranted sem dar de novo. PurchaseGranted só depois de salvo; jogador fora, dados que não podem ser
-- salvos, save que falhou ou produto desconhecido: NotProcessedYet (o Roblox tenta de novo depois).
function Robux.processarRecibo(info: any): Enum.ProductPurchaseDecision
	local NAO, SIM = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted
	local id = type(info) == "table" and info.PurchaseId ~= nil and tostring(info.PurchaseId) or nil
	local it = id and LojaRobux.porId("produto", info.ProductId)
	if not it or type(it.solaris) ~= "number" or entregando[id] then
		return NAO
	end
	local player = Robux.servicos.Players:GetPlayerByUserId(info.PlayerId)
	local data = player and PlayerData.get(player)
	if not data or not data.robux or not PlayerData.podeSalvar(player) then
		return NAO
	end
	if data.robux.recibos[id] then
		return SIM -- já entregue e salvo
	end
	local s = it.solaris
	local dado = false
	entregando[id] = true
	local salvou = PlayerData.save(player, function(d)
		if not d.robux.recibos[id] then
			d.robux.recibos[id] = { t = os.time(), s = s, k = it.chave }
			d.money += s
			dado = true
		end
	end)
	entregando[id] = nil
	if not salvou then
		if dado then -- desfaz: o Roblox reenvia o recibo
			data.robux.recibos[id] = nil
			data.money = math.max(0, data.money - s)
		end
		return NAO
	end
	PlayerData.notify(player)
	if dado then
		avisar(player, "Obrigado! +" .. it.nome .. " na sua carteira.", true)
	end
	return SIM
end

-- Fim da janela de compra de um passe (MarketplaceService.PromptGamePassPurchaseFinished).
function Robux.passeTerminou(player: Player, passId: any, comprou: boolean)
	if not comprou then
		return
	end
	local it = LojaRobux.porId("passe", passId)
	if it and Robux.conceder(player, it.chave) then
		avisar(player, "Obrigado! " .. it.nome .. " é seu para sempre." .. (it.carro and " Já está na sua garagem." or ""), true)
	end
end

-- Abre a janela de compra do Roblox para um item. Devolve (false, recado) se não abriu: item sem id ou fora de
-- venda ("em breve"), passe que o jogador já tem, dados carregando.
function Robux.oferecer(player: Player, chave: any): (boolean, string)
	local it = type(chave) == "string" and LojaRobux.porChave[chave]
	if not it then
		return false, "Item inválido."
	end
	if not LojaRobux.disponivel(chave) then
		return false, it.nome .. ": em breve na loja."
	end
	if not PlayerData.get(player) then
		return false, "Seus dados ainda estão carregando."
	end
	if it.tipo == "passe" and Robux.tem(player, chave) then
		return false, "Você já tem " .. it.nome .. "."
	end
	local id = LojaRobux.id(chave)
	local mercado = Robux.servicos.Marketplace
	local ok = pcall(function()
		if it.tipo == "passe" then
			mercado:PromptGamePassPurchase(player, id)
		else
			mercado:PromptProductPurchase(player, id)
		end
	end)
	if not ok then
		return false, "A loja do Roblox não abriu. Tente de novo."
	end
	return true, ""
end

-- Liga a loja: ouve o fim das compras de passe. `aviso` mostra um recado ao jogador.
function Robux.iniciar(aviso: ((Player, string, boolean) -> ())?)
	if aviso then
		avisar = aviso
	end
	local mercado, jogadores = Robux.servicos.Marketplace, Robux.servicos.Players
	mercado.PromptGamePassPurchaseFinished:Connect(Robux.passeTerminou)
	mercado.ProcessReceipt = Robux.processarRecibo
	local function entrou(player: Player)
		player.CharacterAdded:Connect(function(char)
			Robux.personagem(player, char)
		end)
	end
	jogadores.PlayerAdded:Connect(entrou)
	for _, player in jogadores:GetPlayers() do
		entrou(player)
	end
end

return Robux
