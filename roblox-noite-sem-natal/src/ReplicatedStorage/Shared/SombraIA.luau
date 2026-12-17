-- NOITE SEM NATAL: cérebro do Sombra, máquina de estados PURA (Story: NOITE-FATIA). O servidor (Modules/Sombra) mede o
-- mundo (percepção, chegada, esconderijos) a 10 Hz, chama IA.passo e executa o comando (andar, abrir porta, pegar, checar).
-- Estados: IDLE -> PATROL -> INVESTIGATE -> CHASE -> SEARCH -> RETURN, com tabela de transições explícita: qualquer
-- transição fora dela é erro (nenhum estado inválido é alcançável).
-- NOITE-MEDO: STALK (espreitar, pedido pelo diretor de tensão): segue um jogador de longe, fora da luz, e PARA quando
-- é olhado; arrancada rara no começo da perseguição com aviso (máscara rasgando + sino acelerado); lembra o último
-- esconderijo usado e o checa com mais frequência.
local IA = {}

IA.ESTADOS = { "IDLE", "PATROL", "INVESTIGATE", "CHASE", "SEARCH", "RETURN", "STALK" }
IA.TRANSICOES = {
	IDLE = { PATROL = true, INVESTIGATE = true, CHASE = true, STALK = true },
	PATROL = { IDLE = true, INVESTIGATE = true, CHASE = true, STALK = true },
	INVESTIGATE = { CHASE = true, SEARCH = true, RETURN = true },
	CHASE = { SEARCH = true, RETURN = true },
	SEARCH = { CHASE = true, INVESTIGATE = true, RETURN = true },
	RETURN = { PATROL = true, INVESTIGATE = true, CHASE = true, STALK = true },
	STALK = { CHASE = true, RETURN = true, INVESTIGATE = true },
}
-- máscara por estado: costurada (calmo) -> rasgando (notou) -> mandíbula (perseguição)
IA.MASCARA = { IDLE = "costurada", PATROL = "costurada", RETURN = "costurada", INVESTIGATE = "rasgando", SEARCH = "rasgando", CHASE = "mandibula", STALK = "costurada" }
-- intensidade da música por estado (0..3)
IA.TENSAO = { IDLE = 0, PATROL = 0, RETURN = 0, INVESTIGATE = 1, SEARCH = 2, CHASE = 3, STALK = 1 }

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

--- lembra o último esconderijo usado (Partida.esconder): as buscas o checam com chance cfg.LEMBRAR
function IA.lembrar(m, spot) m.lembrar = spot end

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
	local lembra = cfg.LEMBRAR or 0
	m.fila = {}
	m.centro = centro
	m.buscaFim = agora + B.DURACAO
	local spots = e.esconderijos and e.esconderijos(centro, B.RAIO) or {}
	for _, s in ipairs(spots) do
		if #m.fila >= B.MAX_ESCONDERIJOS then break end
		local chance = (forcado == s.id) and B.CHANCE_VIU or (m.lembrar == s.id and math.max(B.CHANCE, lembra) or B.CHANCE)
		if forcado == s.id or rng() < chance then
			local primeiro = forcado == s.id or (not forcado and m.lembrar == s.id)
			table.insert(m.fila, primeiro and 1 or #m.fila + 1, { spot = s.id, pos = s.entrada, viu = forcado == s.id, lembrado = m.lembrar == s.id })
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

--- entra em CHASE atrás de `id` (visto em pos); arranque = aviso (TELEGRAFO s parado) + arrancada (ARRANQUE s)
local function perseguir(m, id, pos, agora, cfg, arranque, motivo)
	m.alvo = id
	m.ultimoVisto, m.ultimaVez = pos, agora
	m.reacaoAte = agora + 0.35
	m.telegrafoAte, m.arranqueAte = nil, nil
	local ES = cfg.ESPREITA
	if arranque and ES then
		m.telegrafoAte = agora + ES.TELEGRAFO
		m.arranqueAte = m.telegrafoAte + ES.ARRANQUE
		m.reacaoAte = m.telegrafoAte + 0.2
	end
	IA.mudar(m, "CHASE", agora, motivo)
end

--- Um tique da IA. e = {
---   vistos = { {id, pos, dist, taxa} },        -- jogadores visíveis neste tique (Percepcao.taxaVisao > 0)
---   ruido = {pos, forca} | nil,                 -- barulho mais forte ouvido (Percepcao.ouvir)
---   chegou = bool,                              -- chegou ao destino atual
---   alvoValido = bool,                          -- o alvo ainda pode ser caçado (vivo, na rodada)
---   alvoEscondido = spotId | nil, viuEsconder = bool,
---   esconderijos = function(centro, raio) -> { {id, entrada} },
---   checou = { resultado = "pegou" | "escapou" | "vazio" } | nil,
---   espreitar = { id, ponto, alvoPos, olhando, dist, perseguir, arranque, dur } | nil  (NOITE-MEDO, do diretor) }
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

	local ep = e.espreitar
	local ES = cfg.ESPREITA
	if est == "STALK" then
		-- espreitando: só o diretor (perseguir), a aproximação do jogador ou o fim mudam o estado
		if not ep or ep.id ~= m.alvo or agora >= (m.espreitaFim or 0) then
			m.alvo = nil
			m.semEspreitaAte = agora + 20 -- não volta a espreitar logo em seguida (o diretor manda a próxima)
			IA.mudar(m, "RETURN", agora, "fim da espreita")
		elseif ep.perseguir or (ES and ep.dist and ep.dist <= ES.PERTO) then
			perseguir(m, ep.id, ep.alvoPos or ep.ponto, agora, cfg, ep.arranque, ep.perseguir and "espreita -> ataque" or "chegou perto")
		end
	elseif ep and (est == "IDLE" or est == "PATROL" or est == "RETURN") and not (melhor and sMelhor >= 1)
		and (ep.perseguir or agora >= (m.semEspreitaAte or -math.huge)) then
		if ep.perseguir then
			perseguir(m, ep.id, ep.alvoPos or ep.ponto, agora, cfg, ep.arranque, "diretor: ataque")
		else
			m.alvo = ep.id
			m.espreitaFim = agora + (ep.dur or 25)
			IA.mudar(m, "STALK", agora, "espreitar " .. tostring(ep.id))
		end
	elseif est ~= "CHASE" and melhor and sMelhor >= 1 then
		perseguir(m, melhor.id, melhor.pos, agora, cfg, false, "viu " .. tostring(melhor.id)) -- reação de 0,35 s: não pega no mesmo instante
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
	elseif est == "STALK" then
		c.destino = ep and ep.ponto
		c.espreitar = true
		if ep and ep.olhando then c.olhar, c.congelar, c.destino = true, true, nil end -- olhado: para (e espia)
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
	if est == "CHASE" and m.telegrafoAte then
		if agora < m.telegrafoAte then
			c.vel, c.telegrafo, c.mascara = 0, true, "rasgando" -- o aviso: a máscara rasga, o sino acelera
		elseif agora < m.arranqueAte then
			c.vel, c.arranque = cfg.VEL.ARRANQUE or cfg.VEL.CHASE, true
		end
	end
	c.alvo = m.alvo
	return c
end

return IA
