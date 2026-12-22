-- Diretor: ritmo do medo, máquina PURA (Story: FACELESS-SISTEMAS). Tensão de 0 a 100 pela distância dele, perseguição, quem está
-- sozinho, progresso e tempo sem nada acontecer. CALMA -> TENSAO (eventos espaçados) -> PICO -> ALIVIO (nada) -> CALMA; perseguição de
-- verdade leva ao PICO de qualquer fase. Recarga global e por evento: nunca dois sustos colados.
local D = {}
D.FASES = { "CALMA", "TENSAO", "PICO", "ALIVIO" }
D.TRANSICOES = { CALMA = { TENSAO = true, PICO = true }, TENSAO = { PICO = true }, PICO = { ALIVIO = true }, ALIVIO = { CALMA = true, PICO = true } }

local function mistura(a, b, k) return a + (b - a) * k end
local function faixa(a, b, rng) return a + (b - a) * rng() end

--- estado novo (começo da partida)
function D.novo(cfg, agora, rng)
	return { fase = "CALMA", desde = agora, inicio = agora, ultimo = agora, valor = 0, alvo = 0, ultimoEvento = agora, recargas = {}, contagem = {}, log = {}, dur = faixa(cfg.CALMA[1], cfg.CALMA[2], rng) }
end

--- troca de fase validada pela tabela
function D.mudar(st, fase, agora, motivo)
	if not D.TRANSICOES[st.fase][fase] then error("Diretor: transição inválida " .. st.fase .. " -> " .. tostring(fase), 2) end
	table.insert(st.log, st.fase .. "->" .. fase .. " (" .. tostring(motivo) .. ")")
	if #st.log > 40 then table.remove(st.log, 1) end
	st.fase, st.desde = fase, agora
end

--- tensão desejada. ent = { jogadores = { { dist, visto, sozinho } }, perseguicao, progresso (0 a 1) }
function D.alvo(ent, cfg, parado)
	local W, prox, visto, soz, n = cfg.PESOS, 0, 0, 0, 0
	for _, j in ipairs(ent.jogadores or {}) do
		n = n + 1
		prox = math.max(prox, math.clamp(1 - ((j.dist or math.huge) - cfg.PERTO) / (cfg.LONGE - cfg.PERTO), 0, 1))
		if j.visto then visto = 1 end
		if j.sozinho then soz = soz + 1 end
	end
	return math.clamp(W.DIST * prox + W.VISTO * visto + (ent.perseguicao and W.PERSEGUICAO or 0) + W.SOZINHO * (n > 0 and soz / n or 0)
		+ W.PROGRESSO * math.clamp(ent.progresso or 0, 0, 1) + W.SEM_EVENTO * math.clamp(parado / cfg.SEM_EVENTO_MAX, 0, 1), 0, 100)
end

--- sorteia um evento possível para o jogador j (recargas e contexto) -> nome | nil
function D.escolher(st, cfg, agora, j, possivel, rng)
	local nomes, total = {}, 0
	for nome, w in pairs(cfg.PESOS_EVENTO) do
		if agora >= (st.recargas[nome] or -math.huge) and (not possivel or possivel(nome, j)) then
			table.insert(nomes, nome)
			total = total + w
		end
	end
	if total <= 0 then return nil end
	table.sort(nomes)
	local x = rng() * total
	for _, nome in ipairs(nomes) do
		x = x - cfg.PESOS_EVENTO[nome]
		if x < 0 then return nome end
	end
	return nomes[#nomes]
end

--- um tique -> comandos { { tipo = "evento", nome, alvo } | { tipo = "pico" } | { tipo = "alivio" } }
--- ent.jogadores[i] = { id, dist, visto, sozinho, escondido }, ent.possivel(nome, j) -> bool, ent.ativo = ele já anda pelo hotel
function D.passo(st, ent, cfg, agora, rng)
	local dt = math.max(0, agora - st.ultimo)
	st.ultimo = agora
	local js, cmds, k = ent.jogadores or {}, {}, math.clamp(ent.progresso or 0, 0, 1)
	local alvo = D.alvo(ent, cfg, agora - st.ultimoEvento)
	if st.fase == "ALIVIO" then alvo = alvo * 0.35 elseif st.fase == "PICO" then alvo = math.max(alvo, 80) end
	st.alvo = alvo
	st.valor = st.valor + (alvo - st.valor) * math.min(1, (alvo > st.valor and cfg.SUBIR or cfg.DESCER) * dt)
	if #js == 0 then return cmds end
	local function evento(j)
		if agora - st.ultimoEvento < cfg.RECARGA_GLOBAL then return end
		local nome = j and D.escolher(st, cfg, agora, j, ent.possivel, rng)
		if nome then
			st.ultimoEvento = agora
			st.contagem[nome] = (st.contagem[nome] or 0) + 1
			st.recargas[nome] = agora + (cfg.RECARGA[nome] or 20)
			table.insert(cmds, { tipo = "evento", nome = nome, alvo = j.id })
		end
	end
	local function sorteado()
		local c = {}
		for _, j in ipairs(js) do for _ = 1, j.sozinho and 2 or 1 do table.insert(c, j) end end -- quem está sozinho é o preferido
		return c[math.floor(rng() * #c) + 1]
	end
	if ent.perseguicao and st.fase ~= "PICO" then
		D.mudar(st, "PICO", agora, "perseguição")
		st.dur = cfg.PICO
		table.insert(cmds, { tipo = "pico" })
	elseif st.fase == "CALMA" then
		if agora - st.desde >= st.dur then
			D.mudar(st, "TENSAO", agora, "fim da calma")
			st.prox = agora + faixa(mistura(cfg.EVENTO[1], cfg.EVENTO_FIM[1], k), mistura(cfg.EVENTO[2], cfg.EVENTO_FIM[2], k), rng) * 0.4
		end
	elseif st.fase == "TENSAO" then
		if st.valor >= mistura(cfg.LIMIAR_PICO[1], cfg.LIMIAR_PICO[2], k) or agora - st.desde >= mistura(cfg.TENSAO_MAX[1], cfg.TENSAO_MAX[2], k) then
			D.mudar(st, "PICO", agora, "limiar")
			st.dur = cfg.PICO
			table.insert(cmds, { tipo = "pico" })
			evento(sorteado())
		elseif agora >= st.prox then
			evento(sorteado())
			st.prox = agora + faixa(mistura(cfg.EVENTO[1], cfg.EVENTO_FIM[1], k), mistura(cfg.EVENTO[2], cfg.EVENTO_FIM[2], k), rng)
		end
	elseif st.fase == "PICO" then
		if not ent.perseguicao and agora - st.desde >= st.dur then
			D.mudar(st, "ALIVIO", agora, "fim do pico")
			st.dur = faixa(cfg.ALIVIO[1], cfg.ALIVIO[2], rng)
			table.insert(cmds, { tipo = "alivio" })
		end
	elseif agora - st.desde >= st.dur then
		D.mudar(st, "CALMA", agora, "fim do alívio")
		st.dur = faixa(mistura(cfg.CALMA[1], cfg.CALMA_FIM[1], k), mistura(cfg.CALMA[2], cfg.CALMA_FIM[2], k), rng)
	end
	return cmds
end

return D
