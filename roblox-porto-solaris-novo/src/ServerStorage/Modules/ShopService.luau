-- Regras de compra, seleção, pintura, peças da Oficina e o visual do personagem. Tudo é validado aqui: o cliente só pede.
-- As Edições VIP (CarCatalog.vip) não se compram com Solaris$: vêm de um passe (Robux) e só saem da garagem com ele.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(script.Parent.PlayerData)
local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local Palette = require(ReplicatedStorage.Shared.Palette)
local CarPaint = require(ReplicatedStorage.Shared.CarPaint)
local Pecas = require(ReplicatedStorage.Shared.Pecas)
local Aparencia = require(ReplicatedStorage.Shared.Aparencia)

local ShopService = {}

-- O save tem o passe (LojaRobux) `chave` (a cópia que o Robux guarda).
function ShopService.temPasse(data: any, chave: any): boolean
	return type(data) == "table" and type(data.robux) == "table" and type(data.robux.passes) == "table"
		and type(chave) == "string" and data.robux.passes[chave] == true
end

-- O jogador pode usar o carro: está na garagem e, se for uma Edição VIP, tem o passe dela.
function ShopService.podeDirigir(player: Player, carId: any): boolean
	local data = PlayerData.get(player)
	local def = type(carId) == "string" and CarCatalog.byId[carId]
	if not data or not def or not data.owned[def.id] then
		return false
	end
	return not def.vip or ShopService.temPasse(data, def.passe)
end

function ShopService.buy(player: Player, carId: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	local def = type(carId) == "string" and CarCatalog.byId[carId]
	if not def then
		return false, "Carro inválido."
	end
	if def.vip or type(def.price) ~= "number" then
		return false, def.name .. " é uma Edição VIP: compre com Robux na Vitrine VIP do Encontro."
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
	if not ShopService.podeDirigir(player, carId) then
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

-- Oficina: instala uma peça (compra na primeira vez) ou volta a de fábrica (opcao = Pecas.ORIGINAL).
-- Peça já comprada naquele carro instala de graça.
function ShopService.peca(player: Player, carId: any, categoria: any, opcao: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	local def = type(carId) == "string" and CarCatalog.byId[carId]
	if not def or not data.owned[def.id] then
		return false, "Você não tem este carro."
	end
	if type(categoria) ~= "string" or not Pecas.porId[categoria] then
		return false, "Peça inválida."
	end
	data.pecas = data.pecas or {}
	local p = data.pecas[def.id]
	if not p then
		p = { usando = {}, compradas = {} }
		data.pecas[def.id] = p
	end
	if opcao == Pecas.ORIGINAL or (categoria == "rodas" and opcao == def.id) then
		if p.usando[categoria] == nil then
			return false, "A peça de fábrica já está no carro."
		end
		p.usando[categoria] = nil
		PlayerData.notify(player)
		return true, "Peça de fábrica de volta."
	end
	local o = Pecas.opcao(def, categoria, opcao)
	if not o then
		return false, "Peça inválida."
	end
	if p.usando[categoria] == o.id then
		return false, "Essa peça já está no carro."
	end
	local chave = Pecas.chave(categoria, o.id)
	if o.passe then
		-- exclusiva: só com o passe (a cópia que o Robux guarda); instala de graça, em qualquer carro
		if not ShopService.temPasse(data, o.passe) then
			local nomePasse = o.passe == "passe_vip" and " do Passe VIP" or ""
			return false, Pecas.nomeCompleto(categoria, o) .. " é exclusiva" .. nomePasse .. ": compre com Robux na Loja VIP do Diário."
		end
		p.compradas[chave] = true
	end
	if p.compradas[chave] then
		p.usando[categoria] = o.id
		PlayerData.notify(player)
		return true, "Pronto: " .. Pecas.nomeCompleto(categoria, o) .. " no carro."
	end
	if data.money < o.preco then
		return false, "Dinheiro insuficiente."
	end
	data.money -= o.preco
	p.compradas[chave] = true
	p.usando[categoria] = o.id
	PlayerData.notify(player)
	return true, "Comprou " .. Pecas.nomeCompleto(categoria, o) .. "! Já está no carro."
end

-- Peças instaladas no carro (para montar), ou nil.
function ShopService.pecasDe(player: Player, carId: string)
	local data = PlayerData.get(player)
	local p = data and data.pecas and data.pecas[carId]
	return p and p.usando or nil
end

-- Opções do Diário de Bordo: só as que existem em PlayerData.PREFS; as de sim/não só true/false, graficos só
-- "auto", "alto", "medio" ou "baixo" (PlayerData.prefValida).
function ShopService.setPref(player: Player, name: any, value: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	if not PlayerData.prefValida(name, value) then
		return false, "Opção inválida."
	end
	data.prefs[name] = value
	PlayerData.notify(player)
	return true, "Anotado."
end

-- "Seu Personagem" (de graça): visual = um visual completo (Shared/Aparencia) para vestir, ou "roblox" para voltar
-- ao avatar do Roblox. Quem chama (Bootstrap) veste o personagem depois, com Personagem.atualizar.
function ShopService.look(player: Player, visual: any): (boolean, string)
	local data = PlayerData.get(player)
	if not data then
		return false, "Seus dados ainda estão carregando."
	end
	if visual == "roblox" then
		if not data.vestido then
			return false, "Já está com o avatar do Roblox."
		end
		data.vestido = false
		PlayerData.notify(player)
		return true, "Voltou o seu avatar do Roblox."
	end
	local v = Aparencia.validar(visual)
	if not v then
		return false, "Visual inválido."
	end
	data.visual = v
	data.vestido = true
	PlayerData.notify(player)
	return true, "Pronto: visual novo!"
end

return ShopService
