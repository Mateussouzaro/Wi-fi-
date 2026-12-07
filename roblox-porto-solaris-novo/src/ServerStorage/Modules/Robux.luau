-- Posse dos passes comprados com Robux (game passes de Shared/LojaRobux). Quem decide é o Roblox
-- (UserOwnsGamePassAsync); o save guarda uma cópia (PlayerData: robux.passes) que vale quando o Roblox não responde
-- e que nunca é tirada sozinha. Comprou agora (PromptGamePassPurchaseFinished com wasPurchased = true): concede na
-- hora, sem perguntar ao Roblox, que demora a saber da compra. Um passe de carro VIP põe o carro na garagem.
-- Os pacotes de Solaris$ (produtos, ProcessReceipt) chegam numa etapa seguinte: aqui eles nunca são concedidos.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(script.Parent.PlayerData)
local LojaRobux = require(ReplicatedStorage.Shared.LojaRobux)

local Robux = {}

-- Os serviços do Roblox usados aqui (os testes trocam por falsos).
Robux.servicos = { Marketplace = MarketplaceService :: any }
-- Quantas vezes pergunta ao Roblox por um passe antes de desistir desta vez.
Robux.TENTATIVAS = 3
-- Segundos até a única conferência extra dos passes que o Roblox não respondeu.
Robux.RECHECAR = 60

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
	PlayerData.notify(player)
	task.spawn(PlayerData.save, player)
	return true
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
	if falhou and not ultima then
		task.delay(Robux.RECHECAR, Robux.carregou, player, true)
	end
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
	Robux.servicos.Marketplace.PromptGamePassPurchaseFinished:Connect(Robux.passeTerminou)
end

return Robux
