-- Progresso: o que fica salvo de cada jogador e quanto cada partida rende, PURO (Story: FACELESS-SISTEMAS).
-- O servidor nunca grava um valor pronto: guarda a DIFERENÇA da sessão e a soma dentro do UpdateAsync, então dois servidores (lobby e
-- partida) não apagam o trabalho um do outro. Dado estranho no armazenamento vira o padrão, nunca erro.
local P = {}
P.VERSAO = 1
P.PAGOS = 100 -- quantos recibos de compra ficam lembrados (os mais novos): o mesmo recibo nunca vale duas vezes
P.CONTAS = { "renascer", "pilhas" } -- avulsos da loja que ficam guardados até o uso
P.CONFIG = { -- configurações do jogador: valores aceitos (o primeiro é o padrão)
	idioma = { "auto", "pt", "en" }, qualidade = { "auto", "baixa", "media", "alta", "ultra" }, balanco = { "baixo", "normal", "desligado" },
	reduzir = { false, true }, sons = { false, true }, legendas = { true, false }, voz = { false, true }, megafone = { "grave", "aguda" },
	pele = { "propria", "mensageiro", "governanca", "zelador", "gerente", "honra" }, -- roupa pedida; vale se a pessoa tiver (LojaRegra.pele)
}
P.CONFIG_NUM = { brilho = { 0, 1, 0.5 }, volume = { 0, 1, 0.8 }, musica = { 0, 1, 0.6 }, sensibilidade = { 0.2, 3, 1 } } -- mínimo, máximo, padrão

local function inteiro(v, max) return type(v) == "number" and v == v and math.clamp(math.floor(v), 0, max or 1e9) or 0 end

--- configuração válida a partir de qualquer coisa
function P.config(c)
	local r = {}
	c = type(c) == "table" and c or {}
	for k, op in pairs(P.CONFIG) do
		r[k] = op[1]
		for _, v in ipairs(op) do if c[k] == v then r[k] = v end end
	end
	for k, f in pairs(P.CONFIG_NUM) do
		local v = c[k]
		r[k] = type(v) == "number" and v == v and math.clamp(v, f[1], f[2]) or f[3]
	end
	return r
end

--- dados válidos a partir do que veio do armazenamento
function P.sanear(d)
	d = type(d) == "table" and d or {}
	local r = { v = P.VERSAO, fichas = inteiro(d.fichas), fugas = inteiro(d.fugas), partidas = inteiro(d.partidas), docs = {}, tempos = {}, itens = {}, saldo = {}, pagos = {}, config = P.config(d.config) }
	if type(d.docs) == "table" then for k, v in pairs(d.docs) do if type(k) == "string" and v == true then r.docs[k] = true end end end
	if type(d.tempos) == "table" then for k, v in pairs(d.tempos) do if type(k) == "string" and type(v) == "number" and v > 0 then r.tempos[k] = math.floor(v) end end end
	if type(d.itens) == "table" then for k, v in pairs(d.itens) do if type(k) == "string" and v == true then r.itens[k] = true end end end
	for _, k in ipairs(P.CONTAS) do r.saldo[k] = inteiro(type(d.saldo) == "table" and d.saldo[k] or 0, 9999) end
	if type(d.pagos) == "table" then for i = math.max(1, #d.pagos - P.PAGOS + 1), #d.pagos do if type(d.pagos[i]) == "string" then table.insert(r.pagos, d.pagos[i]) end end end
	return r
end

--- diferença vazia de uma sessão
function P.delta()
	local x = { fichas = 0, fugas = 0, partidas = 0, docs = {}, tempos = {}, compras = {}, saldo = {} }
	for _, k in ipairs(P.CONTAS) do x.saldo[k] = 0 end
	return x
end

function P.vazio(x)
	for _, k in ipairs(P.CONTAS) do if x.saldo[k] ~= 0 then return false end end
	return x.fichas == 0 and x.fugas == 0 and x.partidas == 0 and next(x.docs) == nil and next(x.tempos) == nil and x.config == nil and #x.compras == 0
end

--- junta duas diferenças: b é a mais velha (uma gravação que não deu certo volta para a sessão) -> a
function P.juntar(a, b)
	for _, k in ipairs({ "fichas", "fugas", "partidas" }) do a[k] = a[k] + b[k] end
	for _, k in ipairs(P.CONTAS) do a.saldo[k] = a.saldo[k] + b.saldo[k] end
	for k in pairs(b.docs) do a.docs[k] = true end
	for k, t in pairs(b.tempos) do a.tempos[k] = math.min(a.tempos[k] or math.huge, t) end
	for i = #b.compras, 1, -1 do table.insert(a.compras, 1, b.compras[i]) end
	a.config = a.config or b.config
	return a
end

--- um recibo do Roblox sobre os dados r (muda r). c = { id = PurchaseId, item, conta, n, troca } -> "novo" | "repetido" (compra fixa que a pessoa
--- já tinha: vira c.troca fichas) | nil (este recibo já valeu)
function P.receber(r, c)
	if table.find(r.pagos, c.id) then return nil end
	table.insert(r.pagos, c.id)
	if #r.pagos > P.PAGOS then table.remove(r.pagos, 1) end
	if c.conta then
		r.saldo[c.conta] = r.saldo[c.conta] + c.n
	elseif r.itens[c.item] then
		r.fichas = r.fichas + c.troca
		return "repetido"
	else
		r.itens[c.item] = true
	end
	return "novo"
end

--- soma a diferença aos dados (tempo guarda o menor) -> dados novos
function P.aplicar(d, x)
	local r = P.sanear(d)
	r.fichas, r.fugas, r.partidas = math.max(0, r.fichas + x.fichas), r.fugas + x.fugas, r.partidas + x.partidas
	for _, c in ipairs(x.compras) do P.receber(r, c) end
	for _, k in ipairs(P.CONTAS) do r.saldo[k] = math.max(0, r.saldo[k] + x.saldo[k]) end
	for k in pairs(x.docs) do r.docs[k] = true end
	for k, t in pairs(x.tempos) do r.tempos[k] = math.min(r.tempos[k] or math.huge, math.floor(t)) end
	if x.config then r.config = P.config(x.config) end
	return r
end

--- prêmio de uma partida. info = { fugiu, objetivos, docs, imitacao, lab, tempo, quedas, mult, vip (vezes) } -> total, linhas { { chave, valor } }
function P.recompensa(info, cfg)
	local l, total = {}, 0
	local function por(k, v) if v > 0 then table.insert(l, { chave = k, valor = v }) total = total + v end end
	if info.fugiu then
		por("premio_fuga", cfg.FUGA)
		if info.tempo and info.tempo <= cfg.TEMPO.ATE then por("premio_tempo", cfg.TEMPO.BONUS) end
		if (info.quedas or 0) == 0 then por("premio_sem_cair", cfg.SEM_CAIR) end
	else
		por("premio_tentativa", cfg.DERROTA)
	end
	por("premio_objetivos", (info.objetivos or 0) * cfg.OBJETIVO)
	por("premio_docs", (info.docs or 0) * cfg.DOC)
	if info.imitacao then por("premio_imitacao", cfg.IMITACAO) end
	if info.lab then por("premio_lab", cfg.LAB) end
	total = math.floor(total * (info.mult or 1) + 0.5)
	if (info.vip or 1) > 1 then
		table.insert(l, { chave = "premio_vip", valor = total * (info.vip - 1) })
		total = total * info.vip
	end
	return total, l
end

return P
