-- Save do jogador (design/plan.md §2 e §4-C; adaptado de roblox-porto-solaris-novo PlayerData.luau). Story: ROUBE-C.
-- Esquema = Shared/Esquema (contrato congelado). Dados só mudam por aqui ou pelos serviços com o save em mãos.
-- * Carregar: 3 tentativas; se falhar, o jogador joga com dados TEMPORÁRIOS e nada é salvo (não sobrescreve o real).
-- * Trava de sessão: cada save grava lockServer/lockTime; ao carregar, se outro servidor segura a trava (recente),
--   espera ele soltar (TRAVA.TENTATIVAS leituras) e depois carrega assim mesmo. O save de saída solta a trava.
-- * Anti-dupe: cada carro tem uid; tirarCarro marca removidosPendentes[uid] (limpo só depois de um save que deu
--   certo); um uid em removidosPendentes nunca volta a contar ao carregar.
-- * Decisão do dono (ROUBE-C): o jogador novo começa na expansão P (nível 1) com 10 vagas abertas.
-- * v2 (G3, Story: ROUBE-V2-G3; decisão do dono 2026-12-08): o jogador novo começa com Config.BASES.VAGAS_INICIAIS (8)
--   vagas, na menor expansão cujo teto cabe as 8 (P); saves antigos nunca perdem vagas. Com os recursos da v1 ligados
--   (testes LIGAR_V1) continua a regra da v1. consertarV2 limpa os campos da loja (rastros, pinturas, boosts, coleção).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local Config = require(RS.Shared.Config)
local Esquema = require(RS.Shared.Esquema)
local CarCatalog = require(RS.Shared.CarCatalog)
local Economia = require(RS.Shared.Economia)

local PlayerData = {}

--- Ajustes do save (técnicos, não de jogo).
PlayerData.LOJA = "RoubeUmCarro_v1"
PlayerData.TENTATIVAS = 3
PlayerData.TRAVA = { SEGUNDOS = 30, TENTATIVAS = 5, ESPERA = 2 }
PlayerData.HISTORICO_MAX = 20
PlayerData.EXPANSAO_INICIAL = 1 -- decisão ROUBE-C: começa na expansão P

local ctx
local sessoes, podeSalvarT, salvando = {}, {}, {}
local loja = nil
local contadorUid = 0

local function store()
	if not loja then loja = DataStoreService:GetDataStore(PlayerData.LOJA) end
	return loja
end

local function chave(plr) return "J_" .. tostring(plr.UserId) end
local function job() local ok, j = pcall(function() return game.JobId end) return (ok and type(j) == "string" and j ~= "") and j or "local" end

function PlayerData.iniciar(c) ctx = c end

--- Novo uid único (GUID; nos testes sem HttpService, um contador).
function PlayerData.novoUid(): string
	local ok, g = pcall(function() return HttpService:GenerateGUID(false) end)
	if ok and type(g) == "string" and g ~= "" then return g end
	contadorUid += 1
	return string.format("uid-%s-%d", job(), contadorUid)
end

--- Limpa o save carregado: completa campos (Esquema.migrar), tira carros inválidos, uids pendentes e vagas repetidas,
--- e garante a expansão inicial (decisão ROUBE-C).
--- Expansão e vagas iniciais (v1: expansão P e o teto dela; v2: Config.BASES).
function PlayerData.inicio(): (number, number)
	if Config.RECURSOS.esteira == true then
		return PlayerData.EXPANSAO_INICIAL, Economia.tetoVagas(PlayerData.EXPANSAO_INICIAL)
	end
	local n = Config.BASES.EXPANSAO_INICIAL
	while Economia.tetoVagas(n) < Config.BASES.VAGAS_INICIAIS and n < #Config.UPGRADES.EXPANSAO do n = n + 1 end
	return n, Config.BASES.VAGAS_INICIAIS
end

--- Campos da loja (v2/G3): só ids que existem no Config/catálogo; insígnias recalculadas da coleção.
function PlayerData.consertarV2(d)
	local B = Config.BARRACAS
	local function tem(lista, id) for _, x in ipairs(lista) do if x.id == id then return true end end return false end
	for id in pairs(d.rastros) do if not tem(B.RASTROS, id) then d.rastros[id] = nil end end
	if type(d.rastroAtivo) ~= "string" or (d.rastroAtivo ~= "" and not d.rastros[d.rastroAtivo]) then d.rastroAtivo = "" end
	for alvo, id in pairs(d.pinturas) do
		if not table.find(B.PINTURA_ALVOS, alvo) or not tem(B.PINTURAS, id) then d.pinturas[alvo] = nil end
	end
	for id, ate in pairs(d.boostsAte) do
		if not Config.BOOSTS[id] or type(ate) ~= "number" or ate ~= ate then d.boostsAte[id] = nil end
	end
	for id in pairs(d.colecao) do if not CarCatalog.porId[id] then d.colecao[id] = nil end end
	d.insignias = {}
	for r = 1, #Config.RARIDADES do
		local lista = CarCatalog.daRaridade[r] or {}
		local todos = #lista > 0
		for _, c in ipairs(lista) do if not d.colecao[c.id] then todos = false break end end
		if todos then d.insignias[r] = true end
	end
	return d
end

function PlayerData.consertar(d)
	d = Esquema.migrar(d)
	local expIni, vagasIni = PlayerData.inicio()
	if type(d.dinheiro) ~= "number" or d.dinheiro ~= d.dinheiro or d.dinheiro < 0 then d.dinheiro = 0 end
	d.dinheiro = math.floor(d.dinheiro)
	local up = d.upgrades
	if (up.expansao or 0) < expIni then up.expansao = expIni end
	up.expansao = math.min(up.expansao, #Config.UPGRADES.EXPANSAO)
	up.vagas = math.max(up.vagas or 0, vagasIni)
	up.vagas = math.min(up.vagas, Economia.tetoVagas(up.expansao))
	local usadas = {}
	for uid, c in pairs(d.carros) do
		local ok = type(uid) == "string" and type(c) == "table" and CarCatalog.porId[c.id] ~= nil
			and not d.removidosPendentes[uid] and type(c.vaga) == "number" and c.vaga >= 1 and c.vaga <= Config.GARAGEM.VAGAS
			and not usadas[c.vaga]
		if ok then usadas[c.vaga] = true else d.carros[uid] = nil end
	end
	return PlayerData.consertarV2(d)
end

--- Carrega o jogador (bloqueia: tentativas e espera da trava). Devolve os dados ou nil se ele já saiu.
function PlayerData.carregar(plr)
	local ok, res
	for i = 1, PlayerData.TENTATIVAS do
		ok, res = pcall(function() return store():GetAsync(chave(plr)) end)
		if ok then break end
		task.wait(i)
	end
	local T, leituras = PlayerData.TRAVA, 1
	while ok and leituras < T.TENTATIVAS and type(res) == "table" and res.lockServer ~= nil and res.lockServer ~= job()
		and type(res.lockTime) == "number" and os.time() - res.lockTime < T.SEGUNDOS do
		task.wait(T.ESPERA)
		leituras += 1
		local ok2, r2 = pcall(function() return store():GetAsync(chave(plr)) end)
		if ok2 then res = r2 end
	end
	if plr.Parent == nil then return nil end
	local d
	if ok then
		d = PlayerData.consertar(type(res) == "table" and res or Esquema.novo())
		podeSalvarT[plr] = true
	else
		warn("[PlayerData] não consegui carregar", plr.Name, res)
		d = PlayerData.consertar(Esquema.novo())
		podeSalvarT[plr] = false -- temporário: nunca salva
	end
	sessoes[plr] = d
	if not d.presenteDado then -- primeira entrada: 250 + Bolinha
		d.presenteDado = true
		d.dinheiro += Config.ECONOMIA.DINHEIRO_INICIAL
		PlayerData.addCarro(plr, Config.ECONOMIA.CARRO_PRESENTE, 1)
	end
	return d
end

function PlayerData.get(plr) return sessoes[plr] end
function PlayerData.podeSalvar(plr): boolean return sessoes[plr] ~= nil and podeSalvarT[plr] == true end
--- Sessão sem DataStore (testes/ferramentas): nunca salva.
function PlayerData.setSessao(plr, d) sessoes[plr] = d podeSalvarT[plr] = false end

--- Salva agora (bloqueia). soltar = save de saída (solta a trava). Devolve true só se o DataStore gravou.
function PlayerData.salvar(plr, soltar: boolean?): boolean
	local d = sessoes[plr]
	if not d or not podeSalvarT[plr] then return false end
	local pend = {}
	for uid in pairs(d.removidosPendentes) do pend[uid] = true end
	local ok, err = pcall(function()
		store():UpdateAsync(chave(plr), function(_salvo)
			d.lockServer = (not soltar) and job() or nil
			d.lockTime = os.time()
			return d
		end)
	end)
	if ok then
		for uid in pairs(pend) do d.removidosPendentes[uid] = nil end
	else
		warn("[PlayerData] falha ao salvar", plr.Name, err)
	end
	return ok
end

--- Saída do jogador: salva soltando a trava e apaga a sessão.
function PlayerData.soltar(plr)
	if not salvando[plr] then
		salvando[plr] = true
		PlayerData.salvar(plr, true)
		salvando[plr] = nil
	end
	sessoes[plr] = nil
	podeSalvarT[plr] = nil
end

--- BindToClose: salva todos (em paralelo no jogo; ctx.rodar) e espera até o prazo.
function PlayerData.fecharTodos(prazo: number?)
	local pend = 0
	for plr in pairs(sessoes) do
		if not salvando[plr] then
			salvando[plr] = true
			pend += 1
			local rodar = (ctx and ctx.rodar) or function(f) f() end
			rodar(function() PlayerData.salvar(plr, true) salvando[plr] = nil pend = pend - 1 end)
		end
	end
	local t0 = os.clock()
	while pend > 0 and os.clock() - t0 < (prazo or 25) do task.wait(0.1) end
end

-- ---------------------------------------------------------------- dinheiro e carros

--- Soma (ou tira, n < 0) dinheiro. Recusa se ficaria negativo. Devolve true se mudou.
function PlayerData.addDinheiro(plr, n: number): boolean
	local d = sessoes[plr]
	if not d or type(n) ~= "number" or n ~= n then return false end
	n = math.floor(n)
	if d.dinheiro + n < 0 then return false end
	d.dinheiro += n
	if ctx and ctx.sujo then ctx.sujo(plr) end
	return true
end

--- Cobra o preço. false se não tem dinheiro.
function PlayerData.gastar(plr, preco: number): boolean
	if type(preco) ~= "number" or preco < 0 then return false end
	return PlayerData.addDinheiro(plr, -preco)
end

--- Põe um carro no save (uid novo, ou o dado no roubo). Devolve o uid.
function PlayerData.addCarro(plr, carroId: string, vaga: number, uid: string?): string?
	local d = sessoes[plr]
	if not d or not CarCatalog.porId[carroId] then return nil end
	uid = uid or PlayerData.novoUid()
	if d.carros[uid] then return nil end
	d.carros[uid] = { id = carroId, vaga = vaga }
	d.removidosPendentes[uid] = nil
	if ctx and ctx.sujo then ctx.sujo(plr) end
	return uid
end

--- Tira o carro do save (marca pendente até salvar). Devolve o registro tirado ou nil.
function PlayerData.tirarCarro(plr, uid: string)
	local d = sessoes[plr]
	local c = d and d.carros[uid]
	if not c then return nil end
	d.carros[uid] = nil
	d.removidosPendentes[uid] = true
	if ctx and ctx.sujo then ctx.sujo(plr) end
	return c
end

--- Guarda a compra no histórico (últimas HISTORICO_MAX).
function PlayerData.registrarCompra(plr, carroId: string, preco: number, origem: string?)
	local d = sessoes[plr]
	if not d then return end
	table.insert(d.historico, { id = carroId, preco = preco, t = os.time(), origem = origem })
	while #d.historico > PlayerData.HISTORICO_MAX do table.remove(d.historico, 1) end
end

return PlayerData
