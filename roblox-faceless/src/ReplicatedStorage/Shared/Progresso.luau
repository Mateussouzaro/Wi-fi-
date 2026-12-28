-- Progresso: o que fica salvo de cada jogador e quanto cada partida rende, PURO (Story: FACELESS-SISTEMAS).
-- O servidor nunca grava um valor pronto: guarda a DIFERENÇA da sessão e a soma dentro do UpdateAsync, então dois servidores (lobby e
-- partida) não apagam o trabalho um do outro. Dado estranho no armazenamento vira o padrão, nunca erro.
local P = {}
P.VERSAO = 1
P.CONFIG = { -- configurações do jogador: valores aceitos (o primeiro é o padrão)
	idioma = { "auto", "pt", "en" }, qualidade = { "auto", "baixa", "media", "alta", "ultra" }, balanco = { "baixo", "normal", "desligado" },
	reduzir = { false, true }, sons = { false, true }, legendas = { true, false }, voz = { false, true }, megafone = { "grave", "aguda" },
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
	local r = { v = P.VERSAO, fichas = inteiro(d.fichas), fugas = inteiro(d.fugas), partidas = inteiro(d.partidas), docs = {}, tempos = {}, pagos = {}, config = P.config(d.config) }
	if type(d.docs) == "table" then for k, v in pairs(d.docs) do if type(k) == "string" and v == true then r.docs[k] = true end end end
	if type(d.tempos) == "table" then for k, v in pairs(d.tempos) do if type(k) == "string" and type(v) == "number" and v > 0 then r.tempos[k] = math.floor(v) end end end
	if type(d.pagos) == "table" then for _, k in ipairs(d.pagos) do if type(k) == "string" and #r.pagos < 60 then table.insert(r.pagos, k) end end end
	return r
end

--- diferença vazia de uma sessão
function P.delta() return { fichas = 0, fugas = 0, partidas = 0, docs = {}, tempos = {} } end

function P.vazio(x) return x.fichas == 0 and x.fugas == 0 and x.partidas == 0 and next(x.docs) == nil and next(x.tempos) == nil and x.config == nil end

--- soma a diferença aos dados (tempo guarda o menor) -> dados novos
function P.aplicar(d, x)
	local r = P.sanear(d)
	r.fichas, r.fugas, r.partidas = math.max(0, r.fichas + x.fichas), r.fugas + x.fugas, r.partidas + x.partidas
	for k in pairs(x.docs) do r.docs[k] = true end
	for k, t in pairs(x.tempos) do r.tempos[k] = math.min(r.tempos[k] or math.huge, math.floor(t)) end
	if x.config then r.config = P.config(x.config) end
	return r
end

--- prêmio de uma partida. info = { fugiu, objetivos, docs, imitacao, lab, tempo, quedas, mult } -> total, linhas { { chave, valor } }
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
	return math.floor(total * (info.mult or 1) + 0.5), l
end

return P
