-- NOITE SEM NATAL: saguão -> votação "Começar" -> contagem -> rodada -> fim, e o estado de cada jogador (vivo, escondido,
-- caído, apagado). Máquina de estados PURA (Story: NOITE-FATIA); Modules/Partida executa os eventos que ela devolve.
local R = {}
R.FASES = { LOBBY = { CONTAGEM = true }, CONTAGEM = { LOBBY = true, JOGANDO = true }, JOGANDO = { FIM = true, LOBBY = true }, FIM = { LOBBY = true } }

function R.nova(agora)
	return { fase = "LOBBY", desde = agora or 0, votos = {}, jogadores = {}, ordem = {}, contagemFim = nil, fimAte = nil, resultado = nil, inicio = nil }
end

local function mudar(r, fase, agora)
	assert(R.FASES[r.fase][fase], "Rodada: fase inválida " .. r.fase .. " -> " .. fase)
	r.fase, r.desde = fase, agora
end

function R.entrar(r, id)
	if r.jogadores[id] then return end
	r.jogadores[id] = { estado = "saguao" }
	table.insert(r.ordem, id)
end

function R.sair(r, id)
	r.jogadores[id] = nil
	r.votos[id] = nil
	local i = table.find(r.ordem, id)
	if i then table.remove(r.ordem, i) end
end

local function presentes(r)
	local n = 0
	for _ in pairs(r.jogadores) do n = n + 1 end
	return n
end

--- votos necessários para começar com n jogadores no servidor
function R.necessarios(n, cfg) return math.max(1, math.ceil(n * cfg.FRACAO_VOTOS)) end

function R.votar(r, id, sim)
	if not r.jogadores[id] or (r.fase ~= "LOBBY" and r.fase ~= "CONTAGEM") then return false end
	r.votos[id] = sim and true or nil
	return true
end

function R.nVotos(r)
	local n = 0
	for id in pairs(r.votos) do if r.jogadores[id] then n = n + 1 end end
	return n
end

--- participantes da rodada
function R.participantes(r)
	local t = {}
	for _, id in ipairs(r.ordem) do
		local j = r.jogadores[id]
		if j and j.estado ~= "saguao" and j.estado ~= "espera" then table.insert(t, id) end
	end
	return t
end

function R.ativo(r, id)
	local j = r.jogadores[id]
	return r.fase == "JOGANDO" and j ~= nil and (j.estado == "vivo" or j.estado == "escondido")
end

function R.cair(r, id, agora, cfg)
	local j = r.jogadores[id]
	if r.fase ~= "JOGANDO" or not j or (j.estado ~= "vivo" and j.estado ~= "escondido") then return false end
	j.estado, j.caiuEm, j.ate, j.esconderijo = "caido", agora, agora + cfg.JANELA, nil
	return true
end

function R.reviver(r, id, por, agora, cfg, dist)
	local j, k = r.jogadores[id], r.jogadores[por]
	if r.fase ~= "JOGANDO" or id == por or not j or not k or j.estado ~= "caido" or k.estado ~= "vivo" then return false, "estado" end
	if agora > j.ate then return false, "tarde" end
	if dist and dist > cfg.DIST then return false, "longe" end
	j.estado, j.protegidoAte, j.ate = "vivo", agora + cfg.PROTECAO, nil
	return true
end

function R.esconder(r, id, spot)
	local j = r.jogadores[id]
	if r.fase ~= "JOGANDO" or not j or j.estado ~= "vivo" then return false end
	j.estado, j.esconderijo = "escondido", spot
	return true
end

function R.sairEsconderijo(r, id)
	local j = r.jogadores[id]
	if not j or j.estado ~= "escondido" then return false end
	j.estado, j.esconderijo = "vivo", nil
	return true
end

function R.vitoria(r, agora)
	if r.fase ~= "JOGANDO" then return false end
	r.resultado, r.fimAte = "vitoria", nil
	mudar(r, "FIM", agora)
	return true
end

--- avança o relógio -> lista de eventos { tipo = "contagem" | "comecar" | "cancelou" | "apagou" | "derrota" | "saguao" | "vazio" }
function R.passo(r, agora, cfgR, cfgC)
	local ev = {}
	local n = presentes(r)
	if r.fase == "LOBBY" then
		if n > 0 and R.nVotos(r) >= R.necessarios(n, cfgR) then
			mudar(r, "CONTAGEM", agora)
			r.contagemFim = agora + (R.nVotos(r) >= n and cfgR.CONTAGEM_TODOS or cfgR.CONTAGEM)
			table.insert(ev, { tipo = "contagem", fim = r.contagemFim })
		end
	elseif r.fase == "CONTAGEM" then
		if n == 0 or R.nVotos(r) < R.necessarios(n, cfgR) then
			mudar(r, "LOBBY", agora)
			r.contagemFim = nil
			table.insert(ev, { tipo = "cancelou" })
		else
			if R.nVotos(r) >= n then r.contagemFim = math.min(r.contagemFim, agora + cfgR.CONTAGEM_TODOS) end
			if agora >= r.contagemFim then
				mudar(r, "JOGANDO", agora)
				r.inicio, r.votos, r.resultado = agora, {}, nil
				local ids = {}
				for _, id in ipairs(r.ordem) do
					r.jogadores[id].estado = "vivo"
					table.insert(ids, id)
				end
				table.insert(ev, { tipo = "comecar", ids = ids })
			end
		end
	elseif r.fase == "JOGANDO" then
		local vivos, part = 0, 0
		for _, id in ipairs(r.ordem) do
			local j = r.jogadores[id]
			if j.estado == "caido" and agora > j.ate then
				j.estado = "apagado"
				table.insert(ev, { tipo = "apagou", id = id })
			end
			if j.estado == "vivo" or j.estado == "escondido" then vivos = vivos + 1 end
			if j.estado ~= "saguao" and j.estado ~= "espera" then part = part + 1 end
		end
		if part == 0 then
			mudar(r, "LOBBY", agora)
			table.insert(ev, { tipo = "vazio" })
		elseif vivos == 0 then
			r.resultado = "derrota"
			mudar(r, "FIM", agora)
			table.insert(ev, { tipo = "derrota" })
		end
	elseif r.fase == "FIM" then
		r.fimAte = r.fimAte or (agora + cfgR.ESPERA_FIM)
		if agora >= r.fimAte then
			mudar(r, "LOBBY", agora)
			r.fimAte, r.votos = nil, {}
			for _, j in pairs(r.jogadores) do j.estado, j.esconderijo, j.ate = "saguao", nil, nil end
			table.insert(ev, { tipo = "saguao" })
		end
	end
	if r.fase == "LOBBY" or r.fase == "CONTAGEM" then
		for _, j in pairs(r.jogadores) do if j.estado == "espera" then j.estado = "saguao" end end
	end
	return ev
end

--- quem entra no meio da rodada espera no saguão
function R.entrarDuranteRodada(r, id)
	R.entrar(r, id)
	if r.fase == "JOGANDO" or r.fase == "FIM" then r.jogadores[id].estado = "espera" end
end

--- resumo para os clientes
function R.resumo(r, agora, cfgR)
	local js = {}
	for _, id in ipairs(r.ordem) do
		local j = r.jogadores[id]
		table.insert(js, { id = id, estado = j.estado, ate = j.ate, voto = r.votos[id] == true })
	end
	return { fase = r.fase, contagemFim = r.contagemFim, votos = R.nVotos(r), necessarios = R.necessarios(#r.ordem, cfgR),
		jogadores = js, resultado = r.resultado, inicio = r.inicio, agora = agora }
end

return R
