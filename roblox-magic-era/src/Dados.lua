-- Dados (ModuleScript under the server Script): saving and loading players with DataStoreService.
--   * load with retries; a profile that cannot be read is never overwritten (SemSalvar)
--   * a session lock so two servers never save over each other (UpdateAsync)
--   * every loaded profile is validated against Config (unknown items, bad numbers are fixed)

local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local M = {}
M.LOJA_NOME = "MagicEra_Jogadores_v1"
M.TRAVA_SEGUNDOS = 180

local store = nil
function M.store()
	if store == nil then
		local ok, s = pcall(function() return game:GetService("DataStoreService"):GetDataStore(M.LOJA_NOME) end)
		store = ok and s or false
	end
	return store or nil
end

function M.padrao()
	return {
		v = 1, nivel = 1, xp = 0, moedas = 50, folhas = nil, atributo = nil, antimagia = false,
		pontos = { forca = 0, poder = 0, vit = 0, espirito = 0 }, livres = 0, meritos = 0,
		esquadrao = nil, missao = { i = 1, prog = 0 }, obeliscos = {},
		inv = {}, equip = {}, prox = 1,
		stats = { abates = 0, magias = 0, chefes = 0, mortes = 0, finalizacoes = 0 },
		compras = {}, boostXp = 0, -- Robux purchases already granted; double XP until (os.time)
		historia = C.HISTORIA, -- the chapters this save knows
		trocas = 0, -- grimoire changes bought with Robux, not used yet
	}
end

local function num(v, lo, hi, def)
	if type(v) ~= "number" or v ~= v then return def end
	return math.clamp(math.floor(v), lo, hi)
end

-- fixes any profile so the game can trust it
function M.validar(d)
	local p = M.padrao()
	if type(d) ~= "table" then return p end
	p.nivel = num(d.nivel, 1, C.PERSONAGEM.nivelMax, 1)
	p.xp = num(d.xp, 0, 1e9, 0)
	p.moedas = num(d.moedas, 0, 1e9, 50)
	if type(d.folhas) == "number" and C.FOLHAS[d.folhas] then p.folhas = d.folhas end
	if type(d.atributo) == "string" and d.atributo ~= "antimagia" and C.atributo(d.atributo) then p.atributo = d.atributo end
	if p.folhas == nil or p.atributo == nil then p.folhas, p.atributo = nil, nil end
	p.antimagia = d.antimagia == true
	local gastos = 0
	if type(d.pontos) == "table" then
		for k in pairs(p.pontos) do
			p.pontos[k] = num(d.pontos[k], 0, 1000, 0)
			gastos = gastos + p.pontos[k]
		end
	end
	local total = (p.nivel - 1) * C.PERSONAGEM.pontosNivel
	if gastos > total then p.pontos = M.padrao().pontos gastos = 0 end
	p.livres = total - gastos
	p.meritos = num(d.meritos, 0, 1e9, 0)
	if type(d.esquadrao) == "string" and C.esquadrao(d.esquadrao) then p.esquadrao = d.esquadrao end
	if type(d.missao) == "table" then
		if d.missao.cacada == true then
			p.missao = { cacada = true, prog = num(d.missao.prog, 0, 1000, 0) }
		else
			local i = num(d.missao.i, 1, #C.MISSOES + 1, 1)
			p.missao = { i = i, prog = num(d.missao.prog, 0, 1000, 0) }
			if i > #C.MISSOES then p.missao = { cacada = true, prog = 0 } end
		end
	end
	-- a knight who finished the story before a new chapter came out goes on with it
	p.historia = num(d.historia, 1, 99, 3)
	if p.missao.cacada and p.historia < C.HISTORIA then
		for cap = p.historia + 1, C.HISTORIA do
			local i = C.HISTORIA_INICIO[cap] and C.missaoIndice(C.HISTORIA_INICIO[cap])
			if i then p.missao = { i = i, prog = 0 } break end
		end
	end
	p.historia = C.HISTORIA
	if type(d.obeliscos) == "table" then
		for _, o in ipairs(C.OBELISCOS) do if d.obeliscos[o.id] == true then p.obeliscos[o.id] = true end end
	end
	p.prox = num(d.prox, 1, 1e9, 1)
	local uids = {}
	if type(d.inv) == "table" then
		for _, it in ipairs(d.inv) do
			if #p.inv >= C.INVENTARIO_MAX_PASSE then break end
			if type(it) == "table" and type(it.id) == "string" and C.ITENS[it.id] and type(it.u) == "number" and not uids[it.u] then
				uids[it.u] = true
				table.insert(p.inv, { u = it.u, id = it.id })
				if it.u >= p.prox then p.prox = it.u + 1 end
			end
		end
	end
	if type(d.equip) == "table" then
		for _, slot in ipairs(C.SLOTS) do
			local u = d.equip[slot]
			if type(u) == "number" and uids[u] then
				for _, it in ipairs(p.inv) do
					if it.u == u and C.ITENS[it.id].slot == slot then p.equip[slot] = u end
				end
			end
		end
	end
	if type(d.compras) == "table" then
		for _, c in ipairs(d.compras) do if type(c) == "string" and #p.compras < 50 then table.insert(p.compras, c) end end
	end
	p.boostXp = num(d.boostXp, 0, 1e11, 0)
	p.trocas = math.floor(num(d.trocas, 0, 99, 0))
	if type(d.stats) == "table" then
		for k in pairs(p.stats) do p.stats[k] = num(d.stats[k], 0, 1e9, 0) end
	end
	return p
end

local function tentar(fn, vezes)
	local ultimo
	for i = 1, vezes do
		local ok, r = pcall(fn)
		if ok then return true, r end
		ultimo = r
		task.wait(1.5 * i)
	end
	return false, ultimo
end

-- returns (profile, canSave)
function M.carregar(plr)
	local ds = M.store()
	if not ds then return M.padrao(), false end
	local chave = "u" .. plr.UserId
	local agora = os.time()
	local lido = nil
	local travado = false
	local ok = tentar(function()
		ds:UpdateAsync(chave, function(old)
			lido = old
			if type(old) == "table" and type(old.trava) == "table" and old.trava.job ~= game.JobId and agora - (old.trava.t or 0) < M.TRAVA_SEGUNDOS then
				travado = true
				return nil
			end
			old = type(old) == "table" and old or {}
			old.trava = { job = game.JobId, t = agora }
			return old
		end)
	end, 3)
	if not ok then return M.padrao(), false end
	if travado then
		-- the other server did not release it (crash): wait for the lock to expire once
		task.wait(5)
		return M.carregar2(plr, lido)
	end
	return M.validar(lido), true
end
function M.carregar2(plr, antigo)
	local ds = M.store()
	local ok = tentar(function()
		ds:UpdateAsync("u" .. plr.UserId, function(old)
			old = type(old) == "table" and old or {}
			old.trava = { job = game.JobId, t = os.time() }
			antigo = old
			return old
		end)
	end, 2)
	return M.validar(antigo), ok
end

function M.salvar(plr, d, sair)
	local ds = M.store()
	if not ds or not d then return false end
	local copia = M.validar(d)
	copia.trava = (not sair) and { job = game.JobId, t = os.time() } or nil
	copia.salvo = os.time()
	local ok = tentar(function()
		ds:UpdateAsync("u" .. plr.UserId, function(old)
			if type(old) == "table" and type(old.trava) == "table" and old.trava.job ~= game.JobId and os.time() - (old.trava.t or 0) < M.TRAVA_SEGUNDOS then
				return nil -- another server owns this profile now
			end
			return copia
		end)
	end, sair and 3 or 2)
	return ok
end

return M
