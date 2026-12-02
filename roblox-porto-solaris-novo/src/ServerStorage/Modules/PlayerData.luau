-- Dados do jogador: dinheiro, carros comprados, carro escolhido, pintura, peças da Oficina e o visual do
-- personagem ("Seu Personagem"). Salva em DataStore.
-- Se o carregamento falhar, o jogador joga com dados temporários e NADA é salvo (não sobrescreve o progresso real).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local Pecas = require(ReplicatedStorage.Shared.Pecas)
local Aparencia = require(ReplicatedStorage.Shared.Aparencia)

local PlayerData = {}

local STORE_NAME = "PortoSolarisData_v1"
local AUTOSAVE_SECONDS = 60
local storeCache: GlobalDataStore? = nil
local function getStore(): GlobalDataStore
	if not storeCache then
		storeCache = DataStoreService:GetDataStore(STORE_NAME)
	end
	return storeCache :: GlobalDataStore
end

export type Data = {
	money: number,
	owned: { [string]: boolean },
	selected: string,
	custom: { [string]: { body: number?, stripe: number?, rim: number? } },
	prefs: { [string]: boolean }, -- opções do Diário de Bordo (Livro.client): livro = abrir ao entrar, vidro = efeito de vidro
	-- peças da Oficina por carro: usando[categoria] = opção instalada; compradas["categoria:opção"] = true
	pecas: { [string]: { usando: { [string]: string }, compradas: { [string]: boolean } } },
	-- "Seu Personagem": o visual montado no livro (Shared/Aparencia) e se o personagem está vestido com ele
	-- (false = o avatar do Roblox do jogador)
	visual: Aparencia.Visual,
	vestido: boolean,
}

-- Opções que o jogador pode mudar no livro, com o valor de quem nunca mexeu.
PlayerData.PREFS = { livro = true, vidro = true }

local sessions: { [Player]: Data } = {}
local canSave: { [Player]: boolean } = {}
local listeners: { (Player) -> () } = {}
-- PlayerData.Changed:Connect(function(player) ... end), chamado sempre que os dados do jogador mudam.
PlayerData.Changed = {
	Connect = function(_, fn: (Player) -> ())
		table.insert(listeners, fn)
	end,
}
local function fire(player: Player)
	for _, fn in listeners do
		task.spawn(fn, player)
	end
end

local function defaults(): Data
	return {
		money = 2500,
		owned = { solaris_gt = true },
		selected = "solaris_gt",
		custom = {},
		prefs = table.clone(PlayerData.PREFS),
		pecas = {},
		visual = table.clone(Aparencia.PADRAO),
		vestido = false,
	}
end

-- Peças salvas de um carro: só as que existem; instalada só se foi comprada.
local function reconcilePecas(def, c: any)
	local out = { usando = {}, compradas = {} }
	if type(c) ~= "table" then
		return out
	end
	if type(c.compradas) == "table" then
		for k, v in c.compradas do
			local cat, id
			if type(k) == "string" then
				cat, id = string.match(k, "^([^:]+):(.+)$")
			end
			if v == true and cat and Pecas.opcao(def, cat, id) then
				out.compradas[k] = true
			end
		end
	end
	for cat, id in Pecas.limpar(def, c.usando) do
		if out.compradas[Pecas.chave(cat, id)] then
			out.usando[cat] = id
		end
	end
	return out
end
PlayerData.reconcilePecas = reconcilePecas

local function reconcile(saved: any): Data
	local d = defaults()
	if type(saved) ~= "table" then
		return d
	end
	if type(saved.money) == "number" and saved.money >= 0 then
		d.money = math.floor(saved.money)
	end
	if type(saved.owned) == "table" then
		for id, v in saved.owned do
			if v == true and type(id) == "string" then
				d.owned[id] = true
			end
		end
	end
	if type(saved.selected) == "string" and d.owned[saved.selected] then
		d.selected = saved.selected
	end
	if type(saved.custom) == "table" then
		for id, c in saved.custom do
			if type(id) == "string" and type(c) == "table" then
				d.custom[id] = { body = c.body, stripe = c.stripe, rim = c.rim }
			end
		end
	end
	if type(saved.prefs) == "table" then
		for k in PlayerData.PREFS do
			if type(saved.prefs[k]) == "boolean" then
				d.prefs[k] = saved.prefs[k]
			end
		end
	end
	if type(saved.pecas) == "table" then
		for id, c in saved.pecas do
			local def = type(id) == "string" and CarCatalog.byId[id]
			if def then
				d.pecas[id] = reconcilePecas(def, c)
			end
		end
	end
	d.visual = Aparencia.consertar(saved.visual)
	d.vestido = saved.vestido == true
	return d
end
PlayerData.reconcile = reconcile

local function key(player: Player): string
	return "Player_" .. player.UserId
end

function PlayerData.load(player: Player)
	local ok, result
	for attempt = 1, 3 do
		ok, result = pcall(function()
			return getStore():GetAsync(key(player))
		end)
		if ok then
			break
		end
		task.wait(attempt)
	end
	if not player.Parent then
		return
	end
	if ok then
		sessions[player] = reconcile(result)
		canSave[player] = true
	else
		warn("[PlayerData] não consegui carregar", player.Name, result)
		sessions[player] = defaults()
		canSave[player] = false -- dados temporários, não salvar
	end
	fire(player)
end

-- Usado nos testes e por quem precisa criar a sessão sem DataStore (não salva).
function PlayerData.setSession(player: Player, data: Data?)
	sessions[player] = data
	canSave[player] = false
end

function PlayerData.get(player: Player): Data?
	return sessions[player]
end

function PlayerData.save(player: Player)
	local data = sessions[player]
	if not data or not canSave[player] then
		return
	end
	local ok, err = pcall(function()
		getStore():UpdateAsync(key(player), function()
			return data
		end)
	end)
	if not ok then
		warn("[PlayerData] falha ao salvar", player.Name, err)
	end
end

function PlayerData.notify(player: Player)
	fire(player)
end

function PlayerData.addMoney(player: Player, amount: number): boolean
	local data = sessions[player]
	if not data then
		return false
	end
	if data.money + amount < 0 then
		return false
	end
	data.money += amount
	fire(player)
	return true
end

function PlayerData.release(player: Player)
	PlayerData.save(player)
	sessions[player] = nil
	canSave[player] = nil
end

-- Versão serializável para enviar ao cliente.
function PlayerData.snapshot(player: Player)
	local d = sessions[player]
	if not d then
		return nil
	end
	return {
		money = d.money,
		owned = d.owned,
		selected = d.selected,
		custom = d.custom,
		prefs = d.prefs,
		pecas = d.pecas,
		visual = d.visual,
		vestido = d.vestido,
	}
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player in sessions do
			task.spawn(PlayerData.save, player)
		end
	end
end)

-- pcall: o simulador de testes fora do Studio não tem BindToClose.
pcall(function()
	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		for player in sessions do
			PlayerData.save(player)
		end
	end)
end)

return PlayerData
