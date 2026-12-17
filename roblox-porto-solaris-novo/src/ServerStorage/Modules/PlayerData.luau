-- Dados do jogador: dinheiro, carros comprados, carro escolhido, pintura, peças da Oficina, o visual do
-- personagem ("Seu Personagem") e as compras com Robux (robux). Salva em DataStore.
-- Se o carregamento falhar, o jogador joga com dados temporários e NADA é salvo (não sobrescreve o progresso real).
-- Trava de sessão leve (PlayerData.TRAVA): cada save grava lockServer = game.JobId e lockTime; ao carregar, se a
-- trava de outro servidor é nova, espera ele terminar de salvar (quem trocou de servidor depressa não volta no tempo).
-- O save de quem sai solta a trava. E ao salvar, as compras com Robux que outro servidor já gravou são juntadas
-- (PlayerData.mesclarRobux), para nenhuma compra paga se perder.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local Pecas = require(ReplicatedStorage.Shared.Pecas)
local Aparencia = require(ReplicatedStorage.Shared.Aparencia)
local LojaRobux = require(ReplicatedStorage.Shared.LojaRobux)

local PlayerData = {}

local STORE_NAME = "PortoSolarisData_v1"
local AUTOSAVE_SECONDS = 60
-- Trava de sessão (Story: BUGS-AUDITORIA): a de outro servidor vale por SEGUNDOS; ao carregar, lê de novo até
-- TENTATIVAS vezes, esperando ESPERA segundos entre elas, e depois carrega assim mesmo.
PlayerData.TRAVA = { SEGUNDOS = 30, TENTATIVAS = 5, ESPERA = 2 }
-- Ao desligar (BindToClose, limite de 30 s do Roblox): quanto tempo espera os saves terminarem.
PlayerData.FECHAR_PRAZO = 25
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
	-- opções do Diário de Bordo (Livro.client): livro = abrir ao entrar, vidro = efeito de vidro, botoes = controles
	-- na tela no celular (false = o joystick do Roblox; Shared/Controles), graficos = qualidade gráfica do jogo
	-- ("auto", "alto", "medio" ou "baixo"; PlayerData.OPCOES_PREFS)
	prefs: { [string]: boolean | string },
	-- peças da Oficina por carro: usando[categoria] = opção instalada; compradas["categoria:opção"] = true
	pecas: { [string]: { usando: { [string]: string }, compradas: { [string]: boolean } } },
	-- "Seu Personagem": o visual montado no livro (Shared/Aparencia) e se o personagem está vestido com ele
	-- (false = o avatar do Roblox do jogador)
	visual: Aparencia.Visual,
	vestido: boolean,
	-- compras com Robux (ServerStorage/Modules/Robux): passes = cópia dos passes que o Roblox confirmou (chaves de
	-- Shared/LojaRobux; o Roblox é quem concede, a cópia vale quando ele não responde); recibos = os produtos já
	-- entregues, por PurchaseId: t = quando (os.time), s = Solaris$ dados, k = chave do produto
	robux: Robux,
	-- trava de sessão (PlayerData.TRAVA): o servidor que salvou por último e quando (os.time); nil = solta
	lockServer: string?,
	lockTime: number?,
}
export type Robux = {
	passes: { [string]: boolean },
	recibos: { [string]: { t: number, s: number, k: string? } },
}

-- Opções que o jogador pode mudar no livro, com o valor de quem nunca mexeu.
PlayerData.PREFS = { livro = true, vidro = true, botoes = true, graficos = "auto" }
-- Opções de texto: os valores aceitos (as de sim/não aceitam só true/false).
PlayerData.OPCOES_PREFS = { graficos = { "auto", "alto", "medio", "baixo" } }
-- Atributo do jogador com o dinheiro: o dinheiro ganho dirigindo (addMoney) vai só por ele, sem mandar o snapshot
-- inteiro a cada segundo; o snapshot continua com `money` quando outra coisa muda.
PlayerData.ATRIBUTO_DINHEIRO = "Dinheiro"

-- O valor vale para a opção `nome` (existe em PREFS, do mesmo tipo e, se for texto, um dos OPCOES_PREFS).
function PlayerData.prefValida(nome: any, valor: any): boolean
	if type(nome) ~= "string" or PlayerData.PREFS[nome] == nil then
		return false
	end
	local padrao = PlayerData.PREFS[nome]
	if type(padrao) == "boolean" then
		return type(valor) == "boolean"
	end
	local opcoes = PlayerData.OPCOES_PREFS[nome]
	return type(valor) == "string" and opcoes ~= nil and table.find(opcoes, valor) ~= nil
end
-- Por quantos dias um recibo de compra fica no save (o Roblox reenvia um recibo não entregue por bem menos tempo).
PlayerData.RECIBO_DIAS = 30

local sessions: { [Player]: Data } = {}
local canSave: { [Player]: boolean } = {}
local listeners: { (Player) -> () } = {}
-- PlayerData.Changed:Connect(function(player) ... end), chamado sempre que os dados do jogador mudam.
PlayerData.Changed = {
	Connect = function(_, fn: (Player) -> ())
		table.insert(listeners, fn)
	end,
}
-- o dinheiro da sessão no atributo do jogador (só num Player de verdade; os testes passam tabelas)
local function publicarDinheiro(player: Player)
	local d = sessions[player]
	if d and typeof(player) == "Instance" then
		player:SetAttribute(PlayerData.ATRIBUTO_DINHEIRO, d.money)
	end
end

local function fire(player: Player)
	publicarDinheiro(player)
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
		robux = { passes = {}, recibos = {} },
	}
end

-- Compras com Robux salvas: só passes que existem na loja e recibos bem formados dos últimos RECIBO_DIAS dias.
local function reconcileRobux(r: any): Robux
	local out: Robux = { passes = {}, recibos = {} }
	if type(r) ~= "table" then
		return out
	end
	if type(r.passes) == "table" then
		for chave, v in r.passes do
			local it = type(chave) == "string" and LojaRobux.porChave[chave]
			if v == true and it and it.tipo == "passe" then
				out.passes[chave] = true
			end
		end
	end
	if type(r.recibos) == "table" then
		local desde = os.time() - PlayerData.RECIBO_DIAS * 86400
		for id, e in r.recibos do
			if type(id) == "string" and type(e) == "table" and type(e.t) == "number" and type(e.s) == "number" and e.s >= 0 and e.t >= desde then
				out.recibos[id] = { t = e.t, s = e.s, k = type(e.k) == "string" and e.k or nil }
			end
		end
	end
	return out
end

-- Carros das Edições VIP na garagem: exatamente os que têm o passe (na cópia do save); o carro em uso precisa estar
-- na garagem.
local function carrosDosPasses(d: Data)
	for _, def in CarCatalog.vip do
		d.owned[def.id] = d.robux.passes[def.passe] == true or nil
	end
	if not d.owned[d.selected] then
		d.selected = "solaris_gt"
	end
end

-- Peças salvas de um carro: só as que existem; instalada só se foi comprada. Uma peça exclusiva (Pecas.passe) só
-- com o passe dela em `passes` (os passes do save).
local function reconcilePecas(def, c: any, passes: { [string]: boolean }?)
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
			local passe = cat and Pecas.passe(cat, id)
			if v == true and cat and Pecas.opcao(def, cat, id) and (not passe or (passes ~= nil and passes[passe] == true)) then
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
	-- carros VIP só com o passe (antes de conferir o carro em uso)
	d.robux = reconcileRobux(saved.robux)
	carrosDosPasses(d)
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
			if PlayerData.prefValida(k, saved.prefs[k]) then
				d.prefs[k] = saved.prefs[k]
			end
		end
	end
	if type(saved.pecas) == "table" then
		for id, c in saved.pecas do
			local def = type(id) == "string" and CarCatalog.byId[id]
			if def then
				d.pecas[id] = reconcilePecas(def, c, d.robux.passes)
			end
		end
	end
	d.visual = Aparencia.consertar(saved.visual)
	d.vestido = saved.vestido == true
	return d
end
PlayerData.reconcile = reconcile

-- Junta à sessão as compras com Robux que estão no save (salvo) e ela não conhece: outro servidor as gravou (o
-- jogador trocou de servidor antes deste salvar). Um recibo novo volta com os Solaris$ dele; um passe novo, com o
-- carro VIP dele. Só o que é válido (reconcileRobux). Muda a sessão; repetir não muda mais nada.
-- Devolve true se mudou alguma coisa.
function PlayerData.mesclarRobux(sessao: Data, salvo: any): boolean
	if type(salvo) ~= "table" or type(salvo.robux) ~= "table" then
		return false
	end
	local s = reconcileRobux(salvo.robux)
	sessao.robux = sessao.robux or { passes = {}, recibos = {} }
	local mudou = false
	for chave in s.passes do
		if not sessao.robux.passes[chave] then
			sessao.robux.passes[chave] = true
			mudou = true
		end
	end
	for id, e in s.recibos do
		if not sessao.robux.recibos[id] then
			sessao.robux.recibos[id] = e
			sessao.money += e.s
			mudou = true
		end
	end
	if mudou then
		carrosDosPasses(sessao)
	end
	return mudou
end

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
	-- outro servidor ainda segura a sessão (o jogador trocou de servidor depressa): espera ele soltar
	local T = PlayerData.TRAVA
	local leituras = 1
	while
		ok
		and leituras < T.TENTATIVAS
		and type(result) == "table"
		and result.lockServer ~= nil
		and result.lockServer ~= game.JobId
		and type(result.lockTime) == "number"
		and os.time() - result.lockTime < T.SEGUNDOS
		and player.Parent
	do
		task.wait(T.ESPERA)
		leituras += 1
		local ok2, r2 = pcall(function()
			return getStore():GetAsync(key(player))
		end)
		if ok2 then
			result = r2
		end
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

-- Os dados deste jogador vieram do DataStore e podem ser salvos (false: carregamento falhou, sessão de teste ou
-- jogador que já saiu). Uma compra com Robux só é entregue quando pode ser salva.
function PlayerData.podeSalvar(player: Player): boolean
	return sessions[player] ~= nil and canSave[player] == true
end

-- Salva agora. Devolve true só se o DataStore gravou (as compras com Robux esperam por isso). `junto(dados)`, se
-- dado, roda dentro do UpdateAsync depois de juntar as compras de outra sessão (Robux.processarRecibo entrega ali o
-- recibo; precisa poder rodar mais de uma vez).
local salvando: { [Player]: boolean } = {} -- save de saída (release ou BindToClose) em andamento

-- soltar: o save de saída, que solta a trava de sessão (os outros gravam a trava deste servidor).
local function salvar(player: Player, junto: ((Data) -> ())?, soltar: boolean?): boolean
	local data = sessions[player]
	if not data or not canSave[player] then
		return false
	end
	local mudou = false
	local ok, err = pcall(function()
		getStore():UpdateAsync(key(player), function(salvo)
			if PlayerData.mesclarRobux(data, salvo) then
				mudou = true
			end
			if junto then
				junto(data)
			end
			if soltar then
				data.lockServer = nil
			else
				data.lockServer = game.JobId
			end
			data.lockTime = os.time()
			return data
		end)
	end)
	if not ok then
		warn("[PlayerData] falha ao salvar", player.Name, err)
	end
	if mudou then
		fire(player)
	end
	return ok
end

function PlayerData.save(player: Player, junto: ((Data) -> ())?): boolean
	return salvar(player, junto, false)
end

function PlayerData.notify(player: Player)
	fire(player)
end

-- Soma (ou tira) dinheiro. Só o atributo ATRIBUTO_DINHEIRO muda: PlayerData.Changed NÃO dispara (nenhum snapshot).
function PlayerData.addMoney(player: Player, amount: number): boolean
	local data = sessions[player]
	if not data then
		return false
	end
	if data.money + amount < 0 then
		return false
	end
	data.money += amount
	-- só o dinheiro mudou: vai pelo atributo, sem o snapshot inteiro (Bootstrap chama isto a cada segundo dirigindo)
	publicarDinheiro(player)
	return true
end

function PlayerData.release(player: Player)
	if salvando[player] then
		-- o BindToClose já está salvando (e soltando) este jogador: espera em vez de salvar de novo
		local t0 = os.clock()
		while salvando[player] and os.clock() - t0 < PlayerData.FECHAR_PRAZO do
			task.wait(0.1)
		end
	else
		salvando[player] = true
		salvar(player, nil, true)
		salvando[player] = nil
	end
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
		robux = { passes = d.robux and d.robux.passes or {} }, -- os recibos ficam só no servidor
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
		-- todos em paralelo; quem já está saindo (release) não é salvo de novo, só esperado
		local pendentes = 0
		for player in sessions do
			if not salvando[player] then
				salvando[player] = true
				pendentes += 1
				task.spawn(function()
					salvar(player, nil, true)
					salvando[player] = nil
					pendentes -= 1
				end)
			end
		end
		local t0 = os.clock()
		while (pendentes > 0 or next(salvando) ~= nil) and os.clock() - t0 < PlayerData.FECHAR_PRAZO do
			task.wait(0.1)
		end
	end)
end)

return PlayerData
