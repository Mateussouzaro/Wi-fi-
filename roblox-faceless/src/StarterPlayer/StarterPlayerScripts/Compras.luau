-- Compras: a janela de compra do Roblox vista deste aparelho (Story: FACELESS-LOJA). Abre a janela, sabe o preço que o Roblox cobra desta pessoa e conta em
-- que pé está a compra. Não concede nada: quem entrega é o servidor (Modules/Loja), com o recibo que o Roblox manda a ele.
local Co = { fase = nil, chave = nil, desde = 0 } -- fase: nil | "janela" (aberta) | "gravando" (pagou) | "demora" | "erro"
local Mercado = game:GetService("MarketplaceService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Regra = require(Shared:WaitForChild("LojaRegra"))
local Ids = require(Shared:WaitForChild("Ids"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local eu, CL = Estado.eu, Config.LOJA
local JANELA_S, DEMORA_S, ERRO_S, REPETE_S = 90, 12, 4, 20

local precos, pedidos, ouvintes = {}, {}, {}
local function avisar() for _, fn in ipairs(ouvintes) do fn() end end
--- fn() quando a compra anda ou um preço chega
function Co.ouvir(fn) table.insert(ouvintes, fn) end
local function mudar(fase, chave)
	if Co.fase == fase and Co.chave == chave then return end
	Co.fase, Co.chave, Co.desde = fase, chave, os.clock()
	avisar()
end

--- o que há na loja agora (Shared/LojaRegra.catalogo)
function Co.catalogo() return Regra.catalogo(Ids.produtos, CL) end
function Co.vende() return Regra.vende(Ids.produtos, CL) end
--- id do produto, se já estiver à venda
function Co.id(chave)
	local id = Ids.produtos and Ids.produtos[chave]
	return type(id) == "number" and id > 0 and id or nil
end
--- preço em Robux: o da tabela até o Roblox responder o desta pessoa (ele pode variar por país)
function Co.preco(chave)
	local id, agora = Co.id(chave), os.clock()
	if id and not precos[chave] and agora >= (pedidos[chave] or -1) then
		pedidos[chave] = agora + REPETE_S
		task.spawn(function()
			local ok, info = pcall(function() return Mercado:GetProductInfoAsync(id, Enum.InfoType.Product) end)
			local n = ok and type(info) == "table" and info.PriceInRobux
			if type(n) ~= "number" then return end
			precos[chave] = n
			if n ~= CL.ITENS[chave].preco then avisar() end
		end)
	end
	return precos[chave] or CL.ITENS[chave].preco
end

--- abre a janela do Roblox -> abriu?
function Co.comprar(chave)
	local id = Co.id(chave)
	if not id or Co.fase == "janela" then return false end
	mudar("janela", chave)
	local ok = pcall(function() Mercado:PromptProductPurchase(eu, id) end)
	if not ok then mudar("erro", chave) end
	return ok
end
--- o servidor entregou (evento "loja")
function Co.entregue(chave) if Co.chave == chave then mudar(nil, nil) end end

--- cada quadro: o que ficou sem resposta muda de cara sozinho
function Co.passo()
	local f, s = Co.fase, os.clock() - Co.desde
	if f == "gravando" and s > DEMORA_S then mudar("demora", Co.chave) elseif (f == "janela" and s > JANELA_S) or (f == "erro" and s > ERRO_S) or (f == "demora" and s > DEMORA_S) then mudar(nil, nil) end
end

function Co.iniciar()
	Mercado.PromptProductPurchaseFinished:Connect(function(uid, id, pagou)
		if uid ~= eu.UserId or Co.id(Co.chave or "") ~= id then return end
		mudar(pagou and "gravando" or nil, pagou and Co.chave or nil)
	end)
end

return Co
