-- NOITE SEM NATAL: diretor de tensão, máquina PURA (Story: NOITE-MEDO). Um por partida, no servidor (Modules/Medo chama
-- Diretor.passo a 10 Hz e executa os comandos). Tensão 0..100 pela distância do Sombra, linha de visão, perseguição,
-- jogadores sozinhos, progresso do capítulo e tempo sem sustos. Ciclo com tabela de transições explícita:
--   CALMA -> TENSAO (assombrações espaçadas, espreita) -> SILENCIO (o som some) -> PICO (lua vermelha: susto, perseguição
--   ou assombração forte) -> ALIVIO (nada acontece) -> CALMA.  Perseguição de verdade leva ao PICO de qualquer fase.
-- Recargas: global entre eventos, por tipo de evento, e sustos limitados por partida (Config.DIRETOR.SUSTOS), nunca em
-- quem está escondido ou pediu "Reduzir sustos".
local D = {}

D.FASES = { "CALMA", "TENSAO", "SILENCIO", "PICO", "ALIVIO" }
D.TRANSICOES = {
	CALMA = { TENSAO = true, PICO = true },
	TENSAO = { SILENCIO = true, PICO = true },
	SILENCIO = { PICO = true },
	PICO = { ALIVIO = true },
	ALIVIO = { CALMA = true, PICO = true },
}

local function lerp(a, b, k) return a + (b - a) * k end
local function faixa(t, rng) return t[1] + (t[2] - t[1]) * rng() end

--- estado novo do diretor (início da partida)
function D.novo(cfg, agora, rng)
	local st = { fase = "CALMA", desde = agora, ultimo = agora, inicio = agora, valor = 0, alvo = 0, sustos = 0, ultimoSusto = -math.huge,
		ultimoEvento = agora, recargas = {}, contagem = {}, log = {}, arranques = 0, espreitou = false, alta = false }
	st.dur = faixa(cfg.CALMA, rng)
	return st
end

--- troca de fase validada pela tabela (fora dela = erro)
function D.mudar(st, fase, agora, motivo)
	if fase == st.fase then return end
	if not (D.TRANSICOES[st.fase] and D.TRANSICOES[st.fase][fase]) then
		error("Diretor: transição inválida " .. tostring(st.fase) .. " -> " .. tostring(fase), 2)
	end
	table.insert(st.log, st.fase .. "->" .. fase .. (motivo and (" (" .. motivo .. ")") or ""))
	if #st.log > 40 then table.remove(st.log, 1) end
	st.fase, st.desde = fase, agora
end

--- tensão-alvo 0..100. ent = { jogadores = { {dist, visto, sozinho} }, perseguicao, progresso 0..1 }, semSusto = s sem evento
function D.alvo(ent, cfg, semSusto)
	local W = cfg.PESOS
	local prox, visto, sozinhos, n = 0, false, 0, 0
	for _, j in ipairs(ent.jogadores or {}) do
		n += 1
		prox = math.max(prox, math.clamp(1 - ((j.dist or math.huge) - cfg.PERTO) / (cfg.LONGE - cfg.PERTO), 0, 1))
		if j.visto then visto = true end
		if j.sozinho then sozinhos = sozinhos + 1 end
	end
	local v = W.DIST * prox + (visto and W.VISTO or 0) + (ent.perseguicao and W.PERSEGUICAO or 0)
	v += W.SOZINHO * (n > 0 and sozinhos / n or 0) + W.PROGRESSO * math.clamp(ent.progresso or 0, 0, 1)
	v += W.SEM_SUSTO * math.clamp((semSusto or 0) / cfg.SEM_SUSTO_MAX, 0, 1)
	return math.clamp(v, 0, 100)
end

--- ritmo pelo progresso: { calma, evento, tensaoMax, limiar }
function D.ritmo(cfg, progresso, alta)
	local k = math.clamp(progresso or 0, 0, 1)
	local r = alta and cfg.ALTA.RITMO or 1
	return {
		calma = { lerp(cfg.CALMA[1], cfg.CALMA_FIM[1], k) * r, lerp(cfg.CALMA[2], cfg.CALMA_FIM[2], k) * r },
		evento = { lerp(cfg.EVENTO[1], cfg.EVENTO_FIM[1], k) * r, lerp(cfg.EVENTO[2], cfg.EVENTO_FIM[2], k) * r },
		tensaoMax = lerp(cfg.TENSAO_MAX[1], cfg.TENSAO_MAX[2], k),
		limiar = lerp(cfg.LIMIAR_PICO[1], cfg.LIMIAR_PICO[2], k) - (alta and cfg.ALTA.LIMIAR or 0),
	}
end

--- pode dar um susto (jumpscare) em j agora? -> bool, motivo
function D.podeSusto(st, cfg, agora, j)
	if not j then return false, "sem alvo" end
	if j.escondido then return false, "escondido" end
	if j.reduzir then return false, "reduzir" end
	if st.sustos >= (st.alta and cfg.SUSTOS.alta or cfg.SUSTOS.normal) then return false, "limite" end
	if agora - st.ultimoSusto < cfg.SUSTO_INTERVALO then return false, "recarga" end
	if agora - st.inicio < cfg.SUSTO_INICIO then return false, "cedo" end
	return true
end

--- escolhe um evento de assombração possível para j (recargas + contexto) -> nome | nil
function D.escolherEvento(st, cfg, agora, j, possivel, rng)
	local nomes, total = {}, 0
	for nome, w in pairs(cfg.PESOS_EVENTO) do
		if agora >= (st.recargas[nome] or -math.huge) and (not possivel or possivel(nome, j)) then
			table.insert(nomes, nome)
			total += w
		end
	end
	if total <= 0 then return nil end
	table.sort(nomes)
	local x = rng() * total
	for _, nome in ipairs(nomes) do
		x -= cfg.PESOS_EVENTO[nome]
		if x < 0 then return nome end
	end
	return nomes[#nomes]
end

local function escolherAlvo(js, rng, filtro)
	local c, total = {}, 0
	for _, j in ipairs(js) do
		if not filtro or filtro(j) then
			local w = j.sozinho and 2 or 1 -- quem está sozinho é o alvo preferido
			table.insert(c, { j, w })
			total += w
		end
	end
	local x = rng() * total
	for _, it in ipairs(c) do
		x -= it[2]
		if x < 0 then return it[1] end
	end
	return c[#c] and c[#c][1] or nil
end

local function registrar(st, cfg, agora, nome)
	st.ultimoEvento = agora
	st.contagem[nome] = (st.contagem[nome] or 0) + 1
	st.recargas[nome] = agora + (cfg.RECARGA[nome] or 20)
end

--- Um tique. ent = {
---   jogadores = { {id, dist, visto, escondido, sozinho, reduzir, oportunidade = "atras"|"janela"|nil, perto (do Sombra, studs)} },
---   perseguicao = bool (o Sombra persegue alguém), progresso = 0..1, sombraLivre = bool (IDLE/PATROL/RETURN, sem aparição),
---   alta = bool (alguém escolheu "Alta"), possivel = function(evento, j) -> bool (contexto do mundo) }
--- -> comandos { {tipo = "assombrar", evento, alvo} | {tipo = "espreitar", alvo} | {tipo = "silencio", dur} |
---               {tipo = "pico"} | {tipo = "susto", modo, alvo} | {tipo = "perseguir", alvo, arranque} | {tipo = "alivio"} }
function D.passo(st, ent, cfg, agora, rng)
	local dt = math.max(0, agora - st.ultimo)
	st.ultimo = agora
	st.alta = ent.alta == true
	local js = ent.jogadores or {}
	local cmds = {}
	local ritmo = D.ritmo(cfg, ent.progresso, st.alta)
	-- valor
	local alvo = D.alvo(ent, cfg, agora - st.ultimoEvento)
	if st.fase == "ALIVIO" then alvo = alvo * 0.35 elseif st.fase == "PICO" then alvo = math.max(alvo, 85) end
	st.alvo = alvo
	local taxa = alvo > st.valor and cfg.SUBIR or cfg.DESCER
	st.valor += (alvo - st.valor) * math.min(1, taxa * dt)
	if #js == 0 then return cmds end

	local function entrarPico(motivo)
		D.mudar(st, "PICO", agora, motivo)
		st.dur = cfg.PICO
		table.insert(cmds, { tipo = "pico" })
		if motivo == "perseguicao" then return end
		-- o pico agendado: susto oportuno > perseguição > assombração forte
		local sj = escolherAlvo(js, rng, function(j) return j.oportunidade ~= nil and (D.podeSusto(st, cfg, agora, j)) end)
		if sj then
			st.sustos += 1
			st.ultimoSusto = agora
			registrar(st, cfg, agora, "susto")
			table.insert(cmds, { tipo = "susto", modo = sj.oportunidade, alvo = sj.id })
			return
		end
		local pj = ent.sombraLivre and escolherAlvo(js, rng, function(j) return not j.escondido and (j.dist or math.huge) < 70 end)
		if pj then
			local arr = st.arranques < cfg.ARRANQUE.MAX and rng() < cfg.ARRANQUE.CHANCE
			if arr then st.arranques = st.arranques + 1 end
			table.insert(cmds, { tipo = "perseguir", alvo = pj.id, arranque = arr })
			return
		end
		local aj = escolherAlvo(js, rng)
		table.insert(cmds, { tipo = "assombrar", evento = "sino_falso", alvo = aj.id })
		registrar(st, cfg, agora, "sino_falso")
	end

	local fase = st.fase
	if ent.perseguicao and fase ~= "PICO" then
		entrarPico("perseguicao")
	elseif fase == "CALMA" then
		if agora - st.desde >= st.dur then
			D.mudar(st, "TENSAO", agora, "fim da calma")
			st.proxEvento = agora + faixa(ritmo.evento, rng) * 0.5
			st.espreitou = false
		end
	elseif fase == "TENSAO" then
		local oport = false
		if st.valor >= cfg.LIMIAR_SUSTO then
			for _, j in ipairs(js) do
				if j.oportunidade and D.podeSusto(st, cfg, agora, j) then oport = true end
			end
		end
		if st.valor >= ritmo.limiar or oport or agora - st.desde >= ritmo.tensaoMax then
			D.mudar(st, "SILENCIO", agora, oport and "oportunidade" or (st.valor >= ritmo.limiar and "limiar" or "tempo"))
			st.dur = faixa(cfg.SILENCIO, rng)
			table.insert(cmds, { tipo = "silencio", dur = st.dur })
		else
			if not st.espreitou and ent.sombraLivre and agora - st.desde > 4 then
				st.espreitou = true
				if rng() < cfg.ESPREITA_CHANCE then
					local j = escolherAlvo(js, rng, function(x) return not x.escondido end)
					if j then table.insert(cmds, { tipo = "espreitar", alvo = j.id }) end
				end
			end
			if agora >= (st.proxEvento or 0) and agora - st.ultimoEvento >= cfg.RECARGA_GLOBAL then
				local j = escolherAlvo(js, rng)
				local nome = j and D.escolherEvento(st, cfg, agora, j, ent.possivel, rng)
				if nome then
					registrar(st, cfg, agora, nome)
					table.insert(cmds, { tipo = "assombrar", evento = nome, alvo = j.id })
				end
				st.proxEvento = agora + faixa(ritmo.evento, rng)
			end
		end
	elseif fase == "SILENCIO" then
		if agora - st.desde >= st.dur then entrarPico("agendado") end
	elseif fase == "PICO" then
		if not ent.perseguicao and agora - st.desde >= st.dur then
			D.mudar(st, "ALIVIO", agora, "fim do pico")
			st.dur = faixa(cfg.ALIVIO, rng)
			table.insert(cmds, { tipo = "alivio" })
		end
	elseif fase == "ALIVIO" then
		if agora - st.desde >= st.dur then
			D.mudar(st, "CALMA", agora, "fim do alívio")
			st.dur = faixa(ritmo.calma, rng)
		end
	end
	return cmds
end

return D
