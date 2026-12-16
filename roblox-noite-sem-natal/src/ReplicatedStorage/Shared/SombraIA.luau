-- NOITE SEM NATAL: cérebro do Sombra, máquina de estados PURA (Story: NOITE-FATIA). O servidor (Modules/Sombra) mede o
-- mundo (percepção, chegada, esconderijos) a 10 Hz, chama IA.passo e executa o comando (andar, abrir porta, pegar, checar).
-- Estados: IDLE -> PATROL -> INVESTIGATE -> CHASE -> SEARCH -> RETURN, com tabela de transições explícita: qualquer
-- transição fora dela é erro (nenhum estado inválido é alcançável).
local IA = {}

IA.ESTADOS = { "IDLE", "PATROL", "INVESTIGATE", "CHASE", "SEARCH", "RETURN" }
IA.TRANSICOES = {
	IDLE = { PATROL = true, INVESTIGATE = true, CHASE = true },
	PATROL = { IDLE = true, INVESTIGATE = true, CHASE = true },
	INVESTIGATE = { CHASE = true, SEARCH = true, RETURN = true },
	CHASE = { SEARCH = true, RETURN = true },
	SEARCH = { CHASE = true, INVESTIGATE = true, RETURN = true },
	RETURN = { PATROL = true, INVESTIGATE = true, CHASE = true },
}
-- máscara por estado: costurada (calmo) -> rasgando (notou) -> mandíbula (perseguição)
IA.MASCARA = { IDLE = "costurada", PATROL = "costurada", RETURN = "costurada", INVESTIGATE = "rasgando", SEARCH = "rasgando", CHASE = "mandibula" }
-- intensidade da música por estado (0..3)
IA.TENSAO = { IDLE = 0, PATROL = 0, RETURN = 0, INVESTIGATE = 1, SEARCH = 2, CHASE = 3 }

--- memória nova. cfg = Config.SOMBRA
function IA.nova(cfg, agora, rng)
	local m = { estado = "IDLE", desde = agora, ultimo = agora, suspeita = {}, alvo = nil, ultimoVisto = nil, ultimaVez = -math.huge,
		ponto = nil, forca = 0, olharAte = nil, pausaAte = -math.huge, fila = {}, buscaFim = 0, checando = nil, log = {} }
	m.esperaAte = agora + cfg.IDLE[1] + (cfg.IDLE[2] - cfg.IDLE[1]) * (rng and rng() or 0.5)
	return m
end

--- troca de estado validada pela tabela
function IA.mudar(m, novo, agora, motivo)
	if novo == m.estado then return end
	if not (IA.TRANSICOES[m.estado] and IA.TRANSICOES[m.estado][novo]) then
		error("SombraIA: transição inválida " .. tostring(m.estado) .. " -> " .. tostring(novo), 2)
	end
	table.insert(m.log, m.estado .. "->" .. novo .. (motivo and (" (" .. motivo .. ")") or ""))
	if #m.log > 40 then table.remove(m.log, 1) end
	m.estado, m.desde = novo, agora
	m.olharAte, m.checando = nil, nil
end

local function maisSuspeito(m, vistos)
	local best, bs = nil, -1
	for _, v in ipairs(vistos or {}) do
		local s = m.suspeita[v.id] or 0
		if s > bs then best, bs = v, s end
	end
	return best, bs
end

local function irBuscar(m, centro, e, cfg, agora, rng, forcado)
	local B = cfg.BUSCA
	m.fila = {}
	m.centro = centro
	m.buscaFim = agora + B.DURACAO
	local spots = e.esconderijos and e.esconderijos(centro, B.RAIO) or {}
	for _, s in ipairs(spots) do
		if #m.fila >= B.MAX_ESCONDERIJOS then break end
		local chance = (forcado == s.id) and B.CHANCE_VIU or B.CHANCE
		if forcado == s.id or rng() < chance then
			table.insert(m.fila, forcado == s.id and 1 or #m.fila + 1, { spot = s.id, pos = s.entrada, viu = forcado == s.id })
		end
	end
	-- 2 pontos em volta do último lugar visto (ele "fareja" a área)
	for i = 1, 2 do
		local a = rng() * math.pi * 2
		local r = B.RAIO * (0.35 + 0.4 * rng())
		table.insert(m.fila, { pos = centro + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r) })
	end
	if forcado then
		-- viu se esconder: vai direto ao esconderijo
		local i0 = nil
		for i, it in ipairs(m.fila) do if it.spot == forcado then i0 = i end end
		if i0 and i0 > 1 then table.insert(m.fila, 1, table.remove(m.fila, i0)) end
	end
end

--- Um tique da IA. e = {
---   vistos = { {id, pos, dist, taxa} },        -- jogadores visíveis neste tique (Percepcao.taxaVisao > 0)
---   ruido = {pos, forca} | nil,                 -- barulho mais forte ouvido (Percepcao.ouvir)
---   chegou = bool,                              -- chegou ao destino atual
---   alvoValido = bool,                          -- o alvo ainda pode ser caçado (vivo, na rodada)
---   alvoEscondido = spotId | nil, viuEsconder = bool,
---   esconderijos = function(centro, raio) -> { {id, entrada} },
---   checou = { resultado = "pegou" | "escapou" | "vazio" } | nil }
--- -> comando { estado, mascara, vel, destino, patrulhar, voltar, olhar, pegar, checar, tensao }
function IA.passo(m, e, cfg, agora, rng)
	local dt = math.max(0, agora - m.ultimo)
	m.ultimo = agora
	local V = cfg.VISAO
	-- suspeita por jogador
	local vistosPorId = {}
	for _, v in ipairs(e.vistos or {}) do
		vistosPorId[v.id] = v
		m.suspeita[v.id] = math.min(1.5, (m.suspeita[v.id] or 0) + v.taxa * dt)
	end
	for id, s in pairs(m.suspeita) do
		if not vistosPorId[id] then
			local n = s - V.ESQUECER * dt
			m.suspeita[id] = n > 0 and n or nil
		end
	end
	local c = { pegar = nil, checar = nil }
	local melhor, sMelhor = maisSuspeito(m, e.vistos)
	local est = m.estado

	if est ~= "CHASE" and melhor and sMelhor >= 1 then
		m.alvo = melhor.id
		m.ultimoVisto, m.ultimaVez = melhor.pos, agora
		m.reacaoAte = agora + 0.35 -- tempo de reação: não pega no mesmo instante em que nota
		IA.mudar(m, "CHASE", agora, "viu " .. tostring(melhor.id))
	elseif (est == "IDLE" or est == "PATROL" or est == "RETURN" or est == "SEARCH") and melhor and sMelhor >= V.INVESTIGAR then
		m.ponto, m.forca = melhor.pos, 0.8
		IA.mudar(m, "INVESTIGATE", agora, "vulto")
	elseif e.ruido and (est == "IDLE" or est == "PATROL" or est == "RETURN" or (est == "SEARCH" and e.ruido.forca > 0.4)) then
		m.ponto, m.forca = e.ruido.pos, e.ruido.forca
		IA.mudar(m, "INVESTIGATE", agora, "ruído")
	elseif est == "INVESTIGATE" and e.ruido and e.ruido.forca >= m.forca * 0.8 then
		m.ponto, m.forca = e.ruido.pos, e.ruido.forca
		m.olharAte = nil
	end
	est = m.estado

	if est == "IDLE" then
		c.olhar = true
		if agora >= m.esperaAte then IA.mudar(m, "PATROL", agora, "fim da pausa") end
	elseif est == "PATROL" then
		c.patrulhar = true
		if e.chegou and rng() < 0.18 then
			m.esperaAte = agora + cfg.IDLE[1] + (cfg.IDLE[2] - cfg.IDLE[1]) * rng()
			IA.mudar(m, "IDLE", agora, "olha em volta")
		end
	elseif est == "INVESTIGATE" then
		c.destino = m.ponto
		if e.chegou and not m.olharAte then m.olharAte = agora + cfg.INVESTIGAR_OLHAR end
		if m.olharAte then
			c.olhar, c.destino = true, nil
			if agora >= m.olharAte then
				if m.forca >= 0.55 then
					irBuscar(m, m.ponto, e, cfg, agora, rng)
					IA.mudar(m, "SEARCH", agora, "barulho forte")
				else
					IA.mudar(m, "RETURN", agora, "nada")
				end
			end
		elseif agora - m.desde > 25 then
			IA.mudar(m, "RETURN", agora, "desistiu")
		end
	elseif est == "CHASE" then
		local v = m.alvo and vistosPorId[m.alvo]
		if not v and melhor and sMelhor >= 1 then -- trocou de alvo: outro jogador mais perto e visível
			m.alvo, v = melhor.id, melhor
		end
		if e.alvoValido == false then
			m.alvo = nil
			IA.mudar(m, "RETURN", agora, "alvo caiu")
		elseif v then
			m.ultimoVisto, m.ultimaVez = v.pos, agora
			c.destino = v.pos
			if v.dist <= cfg.PEGAR and agora >= (m.reacaoAte or 0) then
				c.pegar = m.alvo
				m.suspeita[m.alvo] = nil
				m.alvo = nil
				m.pausaAte = agora + cfg.PEGAR_PAUSA
				IA.mudar(m, "RETURN", agora, "pegou")
			end
		elseif e.alvoEscondido then
			irBuscar(m, m.ultimoVisto or Vector3.new(), e, cfg, agora, rng, e.viuEsconder and e.alvoEscondido or nil)
			IA.mudar(m, "SEARCH", agora, e.viuEsconder and "viu esconder" or "sumiu num esconderijo")
		else
			c.destino = m.ultimoVisto
			if agora - m.ultimaVez > cfg.PERDER or (e.chegou and agora - m.ultimaVez > 0.5) then
				irBuscar(m, m.ultimoVisto or Vector3.new(), e, cfg, agora, rng)
				IA.mudar(m, "SEARCH", agora, "perdeu de vista")
			end
		end
	elseif est == "SEARCH" then
		local item = m.fila[1]
		if e.checou then
			m.checando = nil
			table.remove(m.fila, 1)
			if e.checou.resultado == "pegou" then
				m.pausaAte = agora + cfg.PEGAR_PAUSA
				IA.mudar(m, "RETURN", agora, "tirou do esconderijo")
			end
		elseif m.checando then
			c.olhar = true
		elseif not item or agora >= m.buscaFim then
			IA.mudar(m, "RETURN", agora, "busca acabou")
		else
			c.destino = item.pos
			if e.chegou then
				if item.spot then
					m.checando = item.spot
					c.checar, c.viu = item.spot, item.viu
					c.destino, c.olhar = nil, true
				else
					if not m.olharAte then m.olharAte = agora + cfg.BUSCA.OLHAR end
					c.olhar, c.destino = true, nil
					if agora >= m.olharAte then
						m.olharAte = nil
						table.remove(m.fila, 1)
					end
				end
			end
		end
	elseif est == "RETURN" then
		if agora < m.pausaAte then
			c.olhar = true
		else
			c.voltar = true
			if e.chegou then IA.mudar(m, "PATROL", agora, "de volta à ronda") end
		end
	end
	est = m.estado
	c.estado = est
	c.mascara = IA.MASCARA[est]
	c.tensao = IA.TENSAO[est]
	c.vel = (c.olhar or agora < m.pausaAte) and 0 or cfg.VEL[est]
	c.alvo = m.alvo
	return c
end

return IA
