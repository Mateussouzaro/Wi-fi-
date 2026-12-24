-- Wild Waters: save do jogador (adaptado do PlayerData do Roube um Carro). Story: WILD-PESCA.
-- Esquema = Shared/Esquema (versionado). Dados só mudam por aqui.
-- * Carregar: TENTATIVAS leituras com espera crescente; se todas falharem, o jogador joga com dados TEMPORÁRIOS e nada
--   é salvo (não sobrescreve o save real).
-- * Trava de sessão: cada save grava lockServer/lockTime; ao carregar, se outro servidor segura a trava (recente),
--   espera ele soltar (TRAVA.TENTATIVAS leituras) e depois carrega assim mesmo. O save de saída solta a trava.
-- * Save de versão futura (Esquema.migrar -> "futuro"): joga, mas nunca salva por cima.
-- * Salvar: UpdateAsync com TENTATIVAS e espera; autosave dos "sujos" a cada Config.SAVE.AUTO s (Boot); BindToClose.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Esquema = require(RS.Shared.Esquema)
local Pesca = require(RS.Shared.Pesca)

local PlayerData = {}
PlayerData.TENTATIVAS = 3
PlayerData.TRAVA = { SEGUNDOS = 30, TENTATIVAS = 5, ESPERA = 2 }

local ctx = nil
local sessoes, podeSalvarT, sujos, salvando = {}, {}, {}, {}
local loja = nil
local contadorUid = 0

local function store()
	if not loja then loja = DataStoreService:GetDataStore(Config.SAVE.LOJA) end
	return loja
end
local function chave(plr) return "J_" .. tostring(plr.UserId) end
local function job()
	local ok, j = pcall(function() return game.JobId end)
	return (ok and type(j) == "string" and j ~= "") and j or "local"
end
local function esperar(s) if ctx and ctx.esperar then ctx.esperar(s) else task.wait(s) end end

--- ctx opcional: { esperar(s), mudou(plr) }
function PlayerData.iniciar(c) ctx = c end

--- uid novo (GUID; sem HttpService, um contador).
function PlayerData.novoUid(): string
	local ok, g = pcall(function() return HttpService:GenerateGUID(false) end)
	if ok and type(g) == "string" and g ~= "" then return g end
	contadorUid += 1
	return string.format("p-%s-%d", job(), contadorUid)
end

--- Carrega (bloqueia: tentativas e espera da trava). -> dados, ou nil se o jogador já saiu.
function PlayerData.carregar(plr)
	local ok, res
	for i = 1, PlayerData.TENTATIVAS do
		ok, res = pcall(function() return store():GetAsync(chave(plr)) end)
		if ok then break end
		esperar(i)
	end
	local T, leituras = PlayerData.TRAVA, 1
	while ok and leituras < T.TENTATIVAS and type(res) == "table" and res.lockServer ~= nil and res.lockServer ~= job()
		and type(res.lockTime) == "number" and os.time() - res.lockTime < T.SEGUNDOS do
		esperar(T.ESPERA)
		leituras += 1
		local ok2, r2 = pcall(function() return store():GetAsync(chave(plr)) end)
		if ok2 then res = r2 end
	end
	if typeof(plr) == "Instance" and plr.Parent == nil then return nil end
	local d, estado
	if ok then
		d, estado = Esquema.migrar(res)
		podeSalvarT[plr] = estado ~= "futuro"
		if estado == "futuro" then warn("[PlayerData] save de versão futura; não será salvo", plr.Name) end
	else
		warn("[PlayerData] não consegui carregar", plr.Name, res)
		d = Esquema.novo()
		podeSalvarT[plr] = false
	end
	sessoes[plr] = d
	return d
end

function PlayerData.get(plr) return sessoes[plr] end
function PlayerData.podeSalvar(plr): boolean return sessoes[plr] ~= nil and podeSalvarT[plr] == true end
--- Sessão sem DataStore (testes, smoke): nunca salva.
function PlayerData.setSessao(plr, d) sessoes[plr] = d podeSalvarT[plr] = false end

local function sujar(plr)
	sujos[plr] = true
	if ctx and ctx.mudou then ctx.mudou(plr) end
end
--- Marca o save como mudado (autosave). WILD-LOJAS: a loja muda d.loja direto e chama isto.
PlayerData.sujar = sujar

--- Salva agora (bloqueia). soltar = save de saída (solta a trava). -> true só se o DataStore gravou.
function PlayerData.salvar(plr, soltar: boolean?): boolean
	local d = sessoes[plr]
	if not d or not podeSalvarT[plr] then return false end
	local ok, err
	for i = 1, PlayerData.TENTATIVAS do
		ok, err = pcall(function()
			store():UpdateAsync(chave(plr), function(salvo)
				if type(salvo) == "table" and (tonumber(salvo.versao) or 0) > Esquema.VERSAO then return nil end -- nunca rebaixa
				d.lockServer = (not soltar) and job() or nil
				d.lockTime = os.time()
				return d
			end)
		end)
		if ok then break end
		esperar(i)
	end
	if ok then sujos[plr] = nil else warn("[PlayerData] falha ao salvar", plr.Name, err) end
	return ok
end

--- Autosave: salva quem mudou (Boot chama a cada Config.SAVE.AUTO s).
function PlayerData.salvarSujos()
	for plr in pairs(sujos) do
		if sessoes[plr] and not salvando[plr] then PlayerData.salvar(plr, false) end
	end
end

--- Saída: salva soltando a trava e apaga a sessão.
function PlayerData.soltar(plr)
	if not salvando[plr] then
		salvando[plr] = true
		PlayerData.salvar(plr, true)
		salvando[plr] = nil
	end
	sessoes[plr], podeSalvarT[plr], sujos[plr] = nil, nil, nil
end

--- BindToClose: salva todos (rodar = task.spawn no jogo) e espera até o prazo.
function PlayerData.fecharTodos(prazo: number?, rodar)
	local pend = 0
	rodar = rodar or function(f) f() end
	for plr in pairs(sessoes) do
		if not salvando[plr] then
			salvando[plr] = true
			pend += 1
			rodar(function()
				PlayerData.salvar(plr, true)
				salvando[plr] = nil
				pend -= 1
			end)
		end
	end
	local t0 = os.clock()
	while pend > 0 and os.clock() - t0 < (prazo or 25) do task.wait(0.1) end
end

-- ---------------------------------------------------------------- dinheiro, xp, peixes

--- Soma (ou tira, n < 0) dinheiro; recusa se ficaria negativo. -> true se mudou
function PlayerData.addDinheiro(plr, n: number): boolean
	local d = sessoes[plr]
	if not d or not Pesca.numero(n) then return false end
	n = math.floor(n)
	if d.dinheiro + n < 0 then return false end
	d.dinheiro += n
	sujar(plr)
	return true
end

--- Soma XP. -> nível antes, nível depois
function PlayerData.addXp(plr, n: number)
	local d = sessoes[plr]
	if not d or not Pesca.numero(n) or n <= 0 then return nil, nil end
	local antes = Pesca.nivelDe(d.xp)
	d.xp += math.floor(n)
	sujar(plr)
	return antes, (Pesca.nivelDe(d.xp))
end

--- Põe o peixe (de Pesca.rolarPeixe) no inventário. -> uid, recorde (bool) | nil se cheio/inválido
function PlayerData.addPeixe(plr, p)
	local d = sessoes[plr]
	if not d then return nil end
	if Esquema.contar(d) >= Config.INVENTARIO.MAX then return nil end
	local x = { e = p.especie, p = p.peso, c = p.comp, r = p.raridade, t = os.time(), f = false }
	if not Esquema.peixeValido(x) then return nil end
	local uid = PlayerData.novoUid()
	d.peixes[uid] = x
	local recorde = (d.recordes[x.e] or 0) < x.p
	if recorde then d.recordes[x.e] = x.p end
	d.stats.capturas += 1
	sujar(plr)
	return uid, recorde
end

--- Tira o peixe do inventário. -> registro ou nil
function PlayerData.tirarPeixe(plr, uid)
	local d = sessoes[plr]
	local x = d and type(uid) == "string" and d.peixes[uid]
	if not x then return nil end
	d.peixes[uid] = nil
	sujar(plr)
	return x
end

--- Conta um evento em stats (capturas, vendidos, arrebentou, escapou, lances...).
function PlayerData.contar(plr, campo, n)
	local d = sessoes[plr]
	if d and type(d.stats[campo]) == "number" then
		d.stats[campo] += (n or 1)
		sujar(plr)
	end
end

--- Registro do save -> peixe das regras ({ especie, raridade, peso, comp }).
function PlayerData.peixeDe(x) return { especie = x.e, raridade = x.r, peso = x.p, comp = x.c } end

--- Resumo para o cliente (remoto Dados).
function PlayerData.resumo(plr)
	local d = sessoes[plr]
	if not d then return nil end
	local nivel, dentro, prox = Pesca.nivelDe(d.xp)
	local peixes = {}
	for uid, x in pairs(d.peixes) do
		peixes[uid] = { especie = x.e, peso = x.p, comp = x.c, raridade = x.r, t = x.t, favorito = x.f,
			preco = Pesca.preco(PlayerData.peixeDe(x)) }
	end
	return { dinheiro = d.dinheiro, xp = d.xp, nivel = nivel, xpNivel = dentro, xpProx = prox, peixes = peixes,
		max = Config.INVENTARIO.MAX, protegerRaros = d.prefs.protegerRaros, temporario = not podeSalvarT[plr],
		lances = d.stats.lances or 0, loja = PlayerData.resumoLoja(d) }
end

--- WILD-LOJAS: posse e equipados para o cliente (cópia; nunca a tabela do save).
function PlayerData.resumoLoja(d)
	local lj = d.loja or {}
	local out = { equip = {} }
	for _, cat in ipairs({ "barcos", "varas", "molinetes", "iscas" }) do
		out[cat] = {}
		for k, v in pairs(lj[cat] or {}) do out[cat][k] = v end
	end
	for k, v in pairs(lj.equip or {}) do out.equip[k] = v end
	return out
end

--- Só para testes.
function PlayerData._reiniciar() sessoes, podeSalvarT, sujos, salvando, loja = {}, {}, {}, {}, nil end

return PlayerData
