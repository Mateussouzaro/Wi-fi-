-- Wild Waters: cliente das lojas (Story: WILD-LOJAS). Liga o painel (LojaUI/Painel) aos remotos: só manda intenções
-- (comprar, equipar, robux); posse, saldo e equipados chegam pelo remoto Dados; o prompt da loja no mundo manda
-- { tipo = "abrir", aba } pelo remoto Loja. Preço real dos itens de Robux: MarketplaceService:GetProductInfo.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(RS.Shared.Config)
local Loja = require(RS.Shared.Loja)
local Ids = require(RS.Shared.Ids)
local T = require(RS.Shared.TextosLoja)
local Painel = require(script.Parent:WaitForChild("LojaUI"):WaitForChild("Painel"))

local eu = Players.LocalPlayer
local pg = eu:WaitForChild("PlayerGui")
local remotos = RS:WaitForChild("Remotos")
local modelos = RS:WaitForChild("Modelos", 20)
local ui = Painel.criar(pg, Config, Loja, Ids, T, workspace.CurrentCamera, modelos)
local avisoAte = 0

local function aviso(chave)
	ui:aviso(T.AVISOS[chave] or chave)
	avisoAte = os.clock() + 2.6
end

function ui.on.comprar(cat, id) remotos.Loja:FireServer("comprar", cat, id) end
function ui.on.equipar(cat, id) remotos.Loja:FireServer("equipar", cat, id) end
function ui.on.robux(cat, id) remotos.Loja:FireServer("robux", cat, id) end

remotos.Loja.OnClientEvent:Connect(function(ev)
	if type(ev) ~= "table" then return end
	if ev.tipo == "abrir" then
		ui:abrir(ev.aba)
	elseif ev.tipo == "resultado" then
		if ev.ok then
			aviso(ev.acao == "comprar" and (ev.cat == "iscas" and "ok_comprar_isca" or "ok_comprar") or ("ok_" .. tostring(ev.acao)))
		else
			aviso(ev.motivo or "argumento")
		end
	end
end)
remotos.Dados.OnClientEvent:Connect(function(d)
	if type(d) == "table" and type(d.loja) == "table" then ui:dados(d) end
end)
remotos.Loja:FireServer("estado")

-- preço real em Robux (o do Config é só a sugestão)
task.spawn(function()
	ui.precosRobux = {}
	for _, cat in ipairs(Loja.CATEGORIAS) do
		for _, it in ipairs(Loja.lista(cat)) do
			local id, tipo = Loja.idRobux(it, Ids)
			if id ~= 0 then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(id, tipo == "passe" and Enum.InfoType.GamePass or Enum.InfoType.Product)
				end)
				if ok and type(info) == "table" and info.PriceInRobux then ui.precosRobux[it.id] = info.PriceInRobux end
			end
		end
	end
end)

-- moeda do HUD da pesca com o ícone do pack (a PescaGui nasce no Pesca.client)
task.spawn(function()
	for _ = 1, 20 do
		if Painel.decorarHud(pg, Ids) then break end
		task.wait(0.5)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	ui:passo(dt)
	if avisoAte > 0 and os.clock() > avisoAte then
		avisoAte = 0
		ui:aviso(nil)
	end
end)
