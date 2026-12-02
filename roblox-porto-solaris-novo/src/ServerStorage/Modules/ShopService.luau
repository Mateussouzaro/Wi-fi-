-- Regras de compra, seleção e pintura. Tudo é validado aqui: o cliente só pede.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(script.Parent.PlayerData)
local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local Palette = require(ReplicatedStorage.Shared.Palette)
local CarPaint = require(ReplicatedStorage.Shared.CarPaint)

local ShopService = {}

function ShopService.buy(player: Player, carId: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	local def = type(carId) == "string" and CarCatalog.byId[carId]
	if not def then
		return false, "Carro inválido."
	end
	if data.owned[def.id] then
		return false, "Você já tem este carro."
	end
	if data.money < def.price then
		return false, "Dinheiro insuficiente."
	end
	data.money -= def.price
	data.owned[def.id] = true
	PlayerData.notify(player)
	return true, def.name .. " comprado!"
end

function ShopService.select(player: Player, carId: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	if type(carId) ~= "string" or not data.owned[carId] or not CarCatalog.byId[carId] then
		return false, "Você não tem este carro."
	end
	data.selected = carId
	PlayerData.notify(player)
	return true, "Carro selecionado."
end

function ShopService.paint(player: Player, carId: any, slot: any, index: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	if type(carId) ~= "string" or not data.owned[carId] then
		return false, "Você não tem este carro."
	end
	if not table.find(CarPaint.slots(CarCatalog.byId[carId]), slot) then
		return false, "Peça inválida."
	end
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #Palette.colors then
		return false, "Cor inválida."
	end
	local custom = data.custom[carId]
	if not custom then
		custom = {}
		data.custom[carId] = custom
	end
	if (custom :: any)[slot] == index then
		return false, "Essa cor já está aplicada."
	end
	if data.money < Palette.PRICE then
		return false, "Dinheiro insuficiente."
	end
	data.money -= Palette.PRICE;
	(custom :: any)[slot] = index
	PlayerData.notify(player)
	return true, "Pintura aplicada."
end

-- Opções do Diário de Bordo (só as que existem em PlayerData.PREFS, só sim/não).
function ShopService.setPref(player: Player, name: any, value: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	if type(name) ~= "string" or PlayerData.PREFS[name] == nil or type(value) ~= "boolean" then
		return false, "Opção inválida."
	end
	data.prefs[name] = value
	PlayerData.notify(player)
	return true, "Anotado."
end

return ShopService
