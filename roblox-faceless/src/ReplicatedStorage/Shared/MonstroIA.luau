-- MonstroIA: o cérebro, máquina de estados PURA (Story: FACELESS-SISTEMAS; parte da IA já provada no projeto anterior). O servidor
-- (Modules/Monstro) mede o mundo a 10 Hz, chama IA.passo e executa o comando (andar, abrir porta, pegar, revistar, sumir).
--   OCULTO      ainda não apareceu (ou o capítulo acabou)
--   IDLE/PATROL parado olhando / ronda pelos nós do hotel; de um esconderijo que já foi usado ele se lembra, passa lá e revista
--   INVESTIGATE vai ver um barulho ou um vulto        CHASE  persegue        SEARCH  procura em volta e revista esconderijos
--   FINGIR      finge que foi embora: passos que se afastam, espera calado e volta pé ante pé para revistar de novo
--   FUNDO       aparição parada no fundo do corredor; some quando encarada, ataca se chegarem perto
--   ESPIAR      entreabre uma porta e olha; encarado, encosta a porta e vai embora; ataca se chegarem perto
--   RASTEJAR    entra de quatro numa passagem de manutenção e sai pela outra boca (lá dentro não vê nem ouve)
--   DUTO        alguém está na ventilação: ajoelha-se na boca mais perto e enfia o braço, ou entra por outra ponta e vem de rastro
--   RETURN      volta à ronda
-- Transições só pela tabela: qualquer outra é erro (nenhum estado impossível é alcançável).
local IA = {}

IA.ESTADOS = { "OCULTO", "IDLE", "PATROL", "INVESTIGATE", "CHASE", "SEARCH", "RETURN", "FINGIR", "FUNDO", "ESPIAR", "RASTEJAR", "DUTO" }
IA.TRANSICOES = {
	OCULTO = { PATROL = true, CHASE = true, INVESTIGATE = true },
	IDLE = { PATROL = true, INVESTIGATE = true, CHASE = true, FUNDO = true, ESPIAR = true, RASTEJAR = true, DUTO = true, OCULTO = true },
	PATROL = { IDLE = true, INVESTIGATE = true, CHASE = true, SEARCH = true, FUNDO = true, ESPIAR = true, RASTEJAR = true, DUTO = true, OCULTO = true },
	INVESTIGATE = { CHASE = true, SEARCH = true, RETURN = true, DUTO = true, OCULTO = true },
	CHASE = { SEARCH = true, RETURN = true, DUTO = true, OCULTO = true },
	SEARCH = { CHASE = true, INVESTIGATE = true, RETURN = true, FINGIR = true, DUTO = true, OCULTO = true },
	FINGIR = { CHASE = true, INVESTIGATE = true, SEARCH = true, DUTO = true, OCULTO = true },
	RETURN = { PATROL = true, INVESTIGATE = true, CHASE = true, FUNDO = true, ESPIAR = true, RASTEJAR = true, DUTO = true, OCULTO = true },
	FUNDO = { CHASE = true, RETURN = true, OCULTO = true },
	ESPIAR = { CHASE = true, RETURN = true, OCULTO = true },
	RASTEJAR = { CHASE = true, RETURN = true, OCULTO = true },
	DUTO = { CHASE = true, INVESTIGATE = true, SEARCH = true, RETURN = true, OCULTO = true },
}
-- 0 calmo, 1 atento, 2 procurando, 3 perseguindo (música, batimento e abertura do rosto no cliente)
IA.TENSAO = { OCULTO = 0, IDLE = 0, PATROL = 0, RETURN = 0, INVESTIGATE = 1, SEARCH = 2, FINGIR = 1, FUNDO = 1, ESPIAR = 1, RASTEJAR = 1, DUTO = 2, CHASE = 3 }
local CALMO = { IDLE = true, PATROL = true, RETURN = true }

local function faixa(t, rng) return t[1] + (t[2] - t[1]) * rng() end

--- memória nova (cfg = Config.MONSTRO)
function IA.nova(agora)
	return { estado = "OCULTO", desde = agora, ultimo = agora, suspeita = {}, alvo = nil, ultimoVisto = nil, ultimaVez = -math.huge, ponto = nil, forca = 0, olharAte = nil,
		pausaAte = -math.huge, fila = {}, buscaFim = 0, checando = nil, usos = {}, log = {}, esperaAte = agora, encarado = 0 }
end

--- troca de estado validada pela tabela
function IA.mudar(m, novo, agora, motivo)
	if novo == m.estado then return end
	if not IA.TRANSICOES[m.estado][novo] then error("MonstroIA: transição inválida " .. m.estado .. " -> " .. tostring(novo), 2) end
	table.insert(m.log, m.estado .. "->" .. novo .. (motivo and (" (" .. motivo .. ")") or ""))
	if #m.log > 60 then table.remove(m.log, 1) end
	m.estado, m.desde = novo, agora
	m.olharAte, m.checando = nil, nil
end

--- entra em cena (a chave de serviço foi encontrada) ou sai dela
function IA.acordar(m, agora) if m.estado == "OCULTO" then IA.mudar(m, "PATROL", agora, "acordou") end end
function IA.ocultar(m, agora)
	IA.mudar(m, "OCULTO", agora, "sumiu")
	m.alvo, m.fila, m.suspeita = nil, {}, {}
end

--- alguém usou este esconderijo: as buscas passam a revistá-lo com mais frequência
function IA.usou(m, spot) m.usos[spot] = math.min((m.usos[spot] or 0) + 1, 5) end

--- chance de revistar um esconderijo
function IA.chance(m, spot, cfg, viu)
	local B = cfg.BUSCA
	if viu then return B.CHANCE_VIU end
	return math.min(B.CHANCE_MAX, B.CHANCE * (cfg.busca or 1) + B.POR_USO * (m.usos[spot] or 0))
end

local function maisSuspeito(m, vistos)
	local best, bs = nil, -1
	for _, v in ipairs(vistos or {}) do
		local s = m.suspeita[v.id] or 0
		if s > bs then best, bs = v, s end
	end
	return best, bs
end

-- forcado = esconderijo onde ele viu alguém entrar; volta = está voltando depois de fingir que foi embora (revista mais, e não finge outra vez)
local function irBuscar(m, centro, e, cfg, agora, rng, forcado, volta)
	local B = cfg.BUSCA
	m.fila, m.centro, m.buscaFim, m.voltou = {}, centro, agora + B.DURACAO, volta == true
	for _, s in ipairs(e.esconderijos and e.esconderijos(centro, B.RAIO) or {}) do
		if #m.fila >= B.MAX_ESCONDERIJOS and s.id ~= forcado then break end
		if s.id == forcado or rng() < IA.chance(m, s.id, cfg) + (volta and cfg.FINGIR.CERTEZA or 0) then
			-- o que ele viu ou já conhece vem primeiro
			local primeiro = s.id == forcado or (m.usos[s.id] or 0) >= 2 and m.fila[1] == nil
			table.insert(m.fila, primeiro and 1 or #m.fila + 1, { spot = s.id, pos = s.entrada, viu = s.id == forcado })
		end
	end
	local pontos = e.pontos and e.pontos(centro, B.RAIO) or {}
	for _ = 1, 2 do
		if #pontos > 0 then table.insert(m.fila, { pos = table.remove(pontos, math.floor(rng() * #pontos) + 1) }) end
	end
end

--- vai a uma boca da ventilação: a = { boca, pos (frente dela), entra (senão só enfia o braço), pressa, calmo (é a ronda: não procura depois), motivo }
local function irAoDuto(m, a, agora)
	m.duto = { fase = "vai", boca = a.boca, pos = a.pos, entra = a.entra, pressa = a.pressa, calmo = a.calmo, desde = agora, trocas = 0 }
	m.alvo, m.suspeita = nil, {}
	IA.mudar(m, "DUTO", agora, a.motivo)
end

--- começa a perseguir id, visto em pos
function IA.perseguir(m, id, pos, agora, cfg, motivo)
	m.alvo, m.ultimoVisto, m.ultimaVez = id, pos, agora
	m.reacaoAte = agora + cfg.REACAO
	IA.mudar(m, "CHASE", agora, motivo)
end

--- Um tique. e = {
---   vistos = { { id, pos, dist, taxa } }, ruido = { pos, forca, tipo } | nil, chegou = bool, alvoValido = bool,
---   alvoEscondido = spot | nil, viuEsconder = bool, checou = { resultado = "pegou"|"escapou"|"vazio" } | nil,
---   esconderijos(centro, raio) -> { { id, entrada } }, pontos(centro, raio) -> { Vector3 }, pontoFingir(centro) -> Vector3 | nil,
---   aparecer, espiar = bool (o diretor pediu e o corpo já está no lugar), encarado = bool, perto = { id, pos, dist, junto = na mesma sala } | nil,
---   lembrado = { id, entrada } (a ronda o trouxe a um esconderijo já usado), passagem = "entra" | "dentro" | nil (está na boca da
---   passagem ou já lá dentro), fora = bool (saiu da passagem o bastante para ver), bocaOcupada = bool,
---   aviso = { boca, pos, entra, pressa, calmo, motivo } | nil (há alguém na ventilação, ou a ronda quer olhar ou atravessar: por onde começar),
---   duto = no estado DUTO, { longe = não há caminho até a boca, fechado = agora não pode entrar, pronto = já ajoelhado na boca, alcanca = id de quem está
---   ao alcance da mão, sabe = percebeu alguém lá dentro, fim = chegou à saída, fora = já saiu, frente = chão diante da boca, entrar() -> aviso | nil (outra
---   ponta por onde ir atrás de quem está lá) },
---   encostado = bool (não cabe onde o alvo está e já parou ao lado: estica o braço por cima do móvel, até cfg.PEGAR_LADO) }
--- -> comando { estado, vel, destino, patrulhar, voltar, olhar, pegar, checar, viu, silencio, sumir, encarar, espiar, rastejar (fase), duto (fase), tensao, alvo }
function IA.passo(m, e, cfg, agora, rng)
	local dt = math.max(0, agora - m.ultimo)
	m.ultimo = agora
	local V, c = cfg.VISAO, {}
	if m.estado == "OCULTO" then return { estado = "OCULTO", vel = 0, tensao = 0, oculto = true } end
	local vistos = {}
	for _, v in ipairs(e.vistos or {}) do
		vistos[v.id] = v
		m.suspeita[v.id] = math.min(1.5, (m.suspeita[v.id] or 0) + v.taxa * dt)
	end
	for id, s in pairs(m.suspeita) do
		if not vistos[id] then
			local n = s - V.ESQUECER * dt
			m.suspeita[id] = n > 0 and n or nil
		end
	end
	local melhor, sm = maisSuspeito(m, e.vistos)
	local est = m.estado

	-- o que interrompe qualquer coisa
	if est == "DUTO" and m.duto.fase ~= "vai" then
		m.suspeita = {} -- com a cabeça na chapa não vê o que se passa na sala
	elseif est == "FUNDO" or est == "ESPIAR" then
		local p = e.perto
		if p and p.dist <= cfg[est].PERTO then IA.perseguir(m, p.id, p.pos, agora, cfg, est == "FUNDO" and "chegou perto da aparição" or "chegou perto da porta") end
	elseif est == "RASTEJAR" and not e.fora then
		m.suspeita = {} -- dentro da passagem não vê nem ouve
	elseif est ~= "CHASE" and melhor and sm >= 1 then
		IA.perseguir(m, melhor.id, melhor.pos, agora, cfg, "viu " .. tostring(melhor.id))
	elseif e.aviso and IA.TRANSICOES[est].DUTO and not m.checando then
		irAoDuto(m, e.aviso, agora)
		e.chegou = false
	elseif e.aviso and est == "DUTO" and e.aviso.boca ~= m.duto.boca and agora - m.duto.desde > 3 and m.duto.trocas < 2 then -- mudaram de lugar lá dentro
		m.duto.boca, m.duto.pos, m.duto.entra, m.duto.trocas = e.aviso.boca, e.aviso.pos, e.aviso.entra, m.duto.trocas + 1
		e.chegou = false
	elseif (CALMO[est] or est == "SEARCH" or est == "FINGIR") and melhor and sm >= V.INVESTIGAR then
		m.ponto, m.forca = melhor.pos, 0.8
		IA.mudar(m, "INVESTIGATE", agora, "vulto")
	elseif e.ruido and (CALMO[est] or (est == "SEARCH" and not m.checando and e.ruido.forca > 0.4) or (est == "FINGIR" and e.ruido.forca > 0.12)) then
		m.ponto, m.forca = e.ruido.pos, e.ruido.forca
		IA.mudar(m, "INVESTIGATE", agora, "ruído " .. tostring(e.ruido.tipo))
	elseif est == "INVESTIGATE" and e.ruido and e.ruido.forca >= m.forca * 0.8 then
		m.ponto, m.forca, m.olharAte = e.ruido.pos, e.ruido.forca, nil
	elseif e.passagem and CALMO[est] then
		m.passa = { fase = e.passagem, desde = agora, ate = agora + (e.passagem == "dentro" and cfg.RASTEJAR.PREPARO or 0) }
		IA.mudar(m, "RASTEJAR", agora, "passagem de manutenção")
		e.chegou = false -- o que ele alcançou foi a boca, não o fundo
	elseif e.espiar and CALMO[est] then
		m.encarado, m.fundoAte = 0, agora + faixa(cfg.ESPIAR.SEGUNDOS, rng)
		IA.mudar(m, "ESPIAR", agora, "porta entreaberta")
	elseif e.aparecer and CALMO[est] then
		m.encarado, m.fundoAte = 0, agora + cfg.FUNDO.SEGUNDOS
		IA.mudar(m, "FUNDO", agora, "aparição")
	end
	est = m.estado

	if est == "IDLE" then
		c.olhar = true
		if agora >= m.esperaAte then IA.mudar(m, "PATROL", agora, "fim da pausa") end
	elseif est == "PATROL" then
		c.patrulhar = true
		if e.chegou and e.lembrado then
			m.fila, m.centro, m.buscaFim, m.voltou = { { spot = e.lembrado.id, pos = e.lembrado.entrada } }, e.lembrado.entrada, agora + cfg.BUSCA.DURACAO, false
			c.patrulhar = nil
			IA.mudar(m, "SEARCH", agora, "lembrou do esconderijo")
		elseif e.chegou and rng() < 0.3 then
			m.esperaAte = agora + faixa(cfg.IDLE, rng)
			IA.mudar(m, "IDLE", agora, "olha em volta")
		end
	elseif est == "INVESTIGATE" then
		c.destino = m.ponto
		if e.chegou and not m.olharAte then m.olharAte = agora + cfg.INVESTIGAR_OLHAR end
		if m.olharAte then
			c.olhar, c.destino = true, nil
			if agora >= m.olharAte then
				if m.forca >= 0.45 then
					irBuscar(m, m.ponto, e, cfg, agora, rng)
					IA.mudar(m, "SEARCH", agora, "barulho forte")
				else
					IA.mudar(m, "RETURN", agora, "nada")
				end
			end
		elseif agora - m.desde > 40 then
			IA.mudar(m, "RETURN", agora, "desistiu")
		end
	elseif est == "CHASE" then
		local v = m.alvo and vistos[m.alvo]
		local function agarrar()
			c.pegar = m.alvo
			m.suspeita[m.alvo] = nil
			m.alvo = nil
			m.pausaAte = agora + cfg.PEGAR_PAUSA
			IA.mudar(m, "RETURN", agora, "pegou")
		end
		if melhor and sm >= 1 and (not v or melhor.dist < v.dist * 0.6) then m.alvo, v = melhor.id, melhor end -- outro mais perto
		if e.alvoValido == false and not v then
			m.alvo = nil
			IA.mudar(m, "RETURN", agora, "alvo fora")
		elseif v then
			m.ultimoVisto, m.ultimaVez = v.pos, agora
			c.destino = v.pos
			if v.dist <= (e.encostado and cfg.PEGAR_LADO or cfg.PEGAR) and agora >= m.reacaoAte then agarrar() end
		elseif e.alvoEscondido then
			irBuscar(m, m.ultimoVisto, e, cfg, agora, rng, e.viuEsconder and e.alvoEscondido or nil)
			IA.mudar(m, "SEARCH", agora, e.viuEsconder and "viu esconder" or "sumiu num esconderijo")
		else
			local p = e.perto and e.perto.id == m.alvo and e.perto.dist <= cfg.RENTE.DIST and e.perto or nil
			local junto = p and p.junto -- atrás de um móvel, a um braço dele: ele ouve onde está
			if junto or (p and agora - m.ultimaVez <= cfg.RENTE.S) then m.ultimoVisto = p.pos end
			c.destino = m.ultimoVisto
			if junto and (e.encostado or p.dist <= cfg.PEGAR + 1) and agora >= m.reacaoAte then
				agarrar() -- p.dist vai do pé dele ao meio do corpo: 1 a mais que no plano
			elseif agora - m.ultimaVez > cfg.PERDER or (e.chegou and not junto and agora - m.ultimaVez > 0.5) then
				irBuscar(m, m.ultimoVisto, e, cfg, agora, rng)
				IA.mudar(m, "SEARCH", agora, "perdeu de vista")
			end
		end
	elseif est == "SEARCH" then
		local item = m.fila[1]
		c.silencio = m.voltou or nil -- voltou de surpresa: ninguém o ouve chegar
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
			local p = not m.voltou and rng() < cfg.FINGIR.CHANCE and e.pontoFingir and e.pontoFingir(m.centro) or nil
			if p then
				m.ponto, m.esperaAte, m.volta = p, nil, nil
				IA.mudar(m, "FINGIR", agora, "finge que foi embora")
			else
				IA.mudar(m, "RETURN", agora, "busca acabou")
			end
		else
			c.destino = item.pos
			if e.chegou then
				c.destino, c.olhar = nil, true
				if item.spot then
					m.checando = item.spot
					c.checar, c.viu = item.spot, item.viu
				else
					m.olharAte = m.olharAte or agora + cfg.BUSCA.OLHAR
					if agora >= m.olharAte then
						m.olharAte = nil
						table.remove(m.fila, 1)
					end
				end
			end
		end
	elseif est == "FINGIR" then
		if not m.esperaAte and (e.chegou or agora - m.desde > 14) then m.esperaAte = agora + faixa(cfg.FINGIR.DURACAO, rng) end
		if not m.esperaAte then
			c.destino = m.ponto -- passos que se afastam, para serem ouvidos
		elseif agora < m.esperaAte then
			c.olhar, c.silencio = true, true
		elseif m.volta and (e.chegou or agora - m.volta > 16) then
			irBuscar(m, m.centro, e, cfg, agora, rng, nil, true)
			c.silencio = true
			IA.mudar(m, "SEARCH", agora, "voltou de surpresa")
		else -- pé ante pé, calado, até onde procurava
			m.volta = m.volta or agora
			c.destino, c.silencio, c.passada = m.centro, true, cfg.FINGIR.VOLTA
		end
	elseif est == "FUNDO" then
		c.olhar, c.silencio, c.encarar = true, true, true
		m.encarado = e.encarado and m.encarado + dt or m.encarado
		if m.encarado >= cfg.FUNDO.VISTO or agora >= m.fundoAte then
			c.sumir = true
			IA.mudar(m, "RETURN", agora, m.encarado >= cfg.FUNDO.VISTO and "encarado" or "ninguém viu")
		end
	elseif est == "ESPIAR" then
		c.olhar, c.silencio, c.espiar = true, true, true
		m.encarado = e.encarado and m.encarado + dt or m.encarado
		local visto = m.encarado >= cfg.ESPIAR.VISTO
		if visto or agora >= m.fundoAte then IA.mudar(m, "RETURN", agora, visto and "encarado na porta" or "ninguém viu") end
	elseif est == "RASTEJAR" then
		local p, R = m.passa, cfg.RASTEJAR
		if p.fase == "entra" and (e.chegou or agora - p.desde > R.MAX) then
			p.fase, p.desde, p.ate = "dentro", agora, agora + faixa(R.DENTRO, rng)
		elseif p.fase == "dentro" and agora >= p.ate and (not e.bocaOcupada or agora >= p.ate + R.ESPERA) then
			p.fase, p.desde = "sai", agora
		elseif p.fase == "sai" and (e.chegou or agora - p.desde > R.MAX) and agora - p.desde > 0.5 then
			p.fase = "saiu"
			IA.mudar(m, "RETURN", agora, "saiu da passagem")
		end
		if p.fase ~= "saiu" then c.rastejar, c.silencio = p.fase, p.fase == "dentro" end
	elseif est == "DUTO" then
		local p, D, d = m.duto, cfg.DUTO, e.duto or {}
		local function fase(n, depois)
			p.fase, p.desde, p.depois = n, agora, depois or p.depois
		end
		local function agarrar()
			c.pegar = d.alcanca
			m.pausaAte = agora + cfg.PEGAR_PAUSA
		end
		if d.sabe then p.calmo = nil end
		local procura = p.calmo and "RETURN" or "SEARCH"
		if p.fase == "vai" then
			if e.chegou then fase(p.entra and not d.fechado and "dentro" or "boca") elseif d.longe or agora - p.desde > D.ANDANDO then
				IA.mudar(m, "RETURN", agora, "não chegou à ventilação")
			else
				c.destino, c.passada = p.pos, p.pressa and cfg.VEL.CHASE or cfg.VEL.INVESTIGATE
			end
		elseif p.fase == "boca" then
			if d.pronto and not p.ate then p.pronto, p.ate = agora, agora + faixa(D.BOCA, rng) end
			if p.ate and d.alcanca and agora >= p.pronto + D.REACAO then
				agarrar()
				fase("sai", "RETURN")
			elseif e.ruido and e.ruido.forca >= D.BARULHO then -- alguém o chama na sala
				m.ponto, m.forca = e.ruido.pos, e.ruido.forca
				fase("sai", "INVESTIGATE")
			elseif (p.ate and agora >= p.ate) or agora - p.desde > 12 then
				p.outra = not p.voltou and rng() < D.ENTRA and d.entrar and d.entrar() or nil
				fase("sai", procura)
			end
		elseif p.fase == "dentro" then
			if d.alcanca and not p.recua and agora - p.desde > D.REACAO then
				agarrar()
				p.recua, p.depois = true, "RETURN" -- pegou: volta pelo lado de onde veio
			elseif d.fim or agora - p.desde > D.DENTRO then fase("sai", p.recua and "RETURN" or procura) end
		elseif d.fora then
			local outra, frente = p.outra, d.frente or p.pos
			if outra then
				p.fase, p.desde, p.boca, p.pos, p.entra, p.outra, p.voltou, p.pressa, p.ate = "vai", agora, outra.boca, outra.pos, outra.entra, nil, true, nil, nil
				e.chegou = false
			else
				if p.depois == "SEARCH" then irBuscar(m, frente, e, cfg, agora, rng) end
				IA.mudar(m, p.depois, agora, "largou a ventilação")
			end
		end
		if m.estado == "DUTO" then c.duto = p.fase end
	elseif est == "RETURN" then
		if agora < m.pausaAte then
			c.olhar = true
		else
			c.voltar = true
			if e.chegou then IA.mudar(m, "PATROL", agora, "de volta à ronda") end
		end
	end
	est = m.estado
	c.estado, c.tensao, c.alvo = est, IA.TENSAO[est], m.alvo
	c.vel = (c.olhar or c.rastejar == "dentro" or agora < m.pausaAte) and 0 or (c.passada or cfg.VEL[est]) * (cfg.vel or 1)
	return c
end

return IA
