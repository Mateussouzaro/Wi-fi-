-- Espreita: os truques dele que dependem do lugar (Story: FACELESS-SISTEMAS): espiar por uma porta entreaberta e atravessar de quatro uma
-- passagem de manutenção. Quem decide quando começa e quando acaba é Shared/MonstroIA; aqui se escolhe a porta, põe o corpo no lugar certo
-- (só quando ninguém vê nem de onde ele sai nem aonde ele chega) e mexe nas folhas. O dono do corpo é Modules/Monstro.
local Espreita = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Art = require(Shared.Articulacoes)
local Fresta = require(Shared.Fresta)
local Percepcao = require(Shared.Percepcao)
local Planta = require(Shared.Planta)

--- S = corpo (pos, yaw, ronda, diag, alcance()); ctx = o de Monstro; C = Config.MONSTRO; u = { visivel(p, alvos), limpar(), saltar(pos, yaw), attr(k, v), distMin(p, alvos) }
function Espreita.criar(S, ctx, C, u)
	local E = { bocas = {}, pedido = nil, porta = nil, passa = nil, proxPassagem = 0 }
	local P, R, GIRO = C.ESPIAR, C.RASTEJAR, Art.DEFS.porta_quarto.Folha.max
	local CABECA = Vector3.new(0, 6, 0)

	for _, p in ipairs(Planta.montar().dados.PASSAGENS or {}) do
		local par = {}
		for i, id in ipairs(p.bocas) do
			local e = ctx.Portas.porId[id]
			local v = e.cf.LookVector
			par[i] = { id = "boca_" .. id, porta = e, sala = e.salas[1], frente = e.cf * Vector3.new(0, 0, -R.FRENTE), fundo = e.cf * Vector3.new(0, 0, R.FUNDO), yaw = math.atan2(-v.X, -v.Z) }
			table.insert(E.bocas, par[i])
		end
		par[1].outra, par[2].outra = par[2], par[1]
	end

	local function som(nome, pos, alcance) ctx.evento({ tipo = "som3d", som = nome, pos = pos + Vector3.new(0, 3, 0), alcance = alcance }) end
	local function ocupada(b) return u.distMin(b.frente + Vector3.new(0, 3, 0), ctx.alvos()) < R.LIVRE end
	--- passagens que a ronda pode usar agora: as duas bocas em salas aonde ele chega andando
	function E.abertas(alc, agora)
		local t = {}
		for _, b in ipairs(agora >= E.proxPassagem and E.bocas or {}) do if alc[b.sala] and alc[b.outra.sala] then table.insert(t, b) end end
		return t
	end

	--- há uma boca de passagem por perto que ele possa usar agora?
	function E.perto(pos, agora)
		for _, b in ipairs(E.abertas(S.alcance(), agora)) do
			local d = (b.frente - pos).Magnitude
			if d >= R.DIST[1] * 0.7 and d <= R.DIST[2] then return true end
		end
		return false
	end

	--- o diretor pede: tipo = "espiar" | "passagem" para o jogador id; vale por s segundos, até ninguém estar olhando
	function E.pedir(tipo, id, s)
		if E.pedido or E.porta or E.passa then return false end
		E.pedido = { tipo = tipo, id = id, ate = ctx.agora() + s }
		return true
	end
	--- porta mais perto da pessoa por onde ela veria a cabeça dele -> { e, g (Shared/Fresta.lugar) } | nil
	function E.portaPara(alvo, alvos, alc)
		local melhor, bd = nil, P.DIST[2]
		for _, e in ipairs(ctx.Portas.lista) do
			local l = e.cf:PointToObjectSpace(alvo.pos)
			local d = math.sqrt(l.X * l.X + l.Z * l.Z)
			if not e.aberta and not e.trancada and not e.fresta and not e.vaivem and not e.tipo and math.abs(l.Y - 3) < 5 and d >= P.DIST[1] and d <= bd then
				local g = Fresta.lugar(e.cf, alvo.olho, P, GIRO)
				local p = g and g.cf.Position
				local s = p and Planta.sala(p.X, p.Y + 1, p.Z)
				if s and alc[s.id] and Planta.livre(p.X, p.Y, p.Z, 1, 8) and ctx.linha(alvo.olho, g.fresta) and not u.visivel(p + CABECA, alvos) then melhor, bd = { e = e, g = g }, d end
			end
		end
		return melhor
	end
	local function bocaPara(alvo, alvos, alc, agora)
		local melhor, bd = nil, R.DIST[2]
		for _, b in ipairs(E.abertas(alc, agora)) do
			local d = (b.frente - alvo.pos).Magnitude
			if d >= R.DIST[1] and d <= bd and ctx.linha(alvo.olho, b.frente + Vector3.new(0, 4, 0)) and not ocupada(b) then melhor, bd = b, d end
		end
		return melhor
	end

	--- antes de decidir (só na ronda): chegou = alcançou o destino -> espiar, passagem ("entra" | "dentro")
	function E.tentar(alvos, agora, chegou)
		local b = S.ronda and S.ronda.boca
		if b and chegou and (S.pos - b.frente).Magnitude < 4 then
			S.ronda = nil
			E.passa = { de = b, para = b.outra }
			return nil, "entra"
		end
		local q, alvo = E.pedido, nil
		if not q then return nil end
		if agora > q.ate then
			E.pedido = nil
			return nil
		end
		for _, a in ipairs(alvos) do if a.id == q.id and not a.escondido then alvo = a end end
		if not alvo or u.visivel(S.pos + CABECA, alvos) then return nil end
		local alc = S.alcance()
		if q.tipo == "espiar" then
			local m = E.portaPara(alvo, alvos, alc)
			if not m then return nil end
			E.pedido, E.porta, E.lugar, E.unhas = nil, m.e, m.g, agora + P.ENTREABRE_S * 0.8
			u.limpar()
			local v = m.g.cf.LookVector
			u.saltar(m.g.cf.Position, math.atan2(-v.X, -v.Z))
			u.attr("Espia", m.e.id)
			u.attr("Espelho", m.g.espelho)
			ctx.Portas.fresta(m.e, m.g.abre, P.ENTREABRE_S)
			som("porta_devagar", m.e.centro, 46)
			S.diag.espiou = S.diag.espiou + 1
			return true
		end
		b = bocaPara(alvo, alvos, alc, agora)
		if not b then return nil end
		E.pedido, E.passa = nil, { de = b.outra, para = b }
		return nil, "dentro"
	end

	--- alguém encara a fresta (ou o vê de lado, no corredor)?
	function E.encarado(alvos)
		local g, frente, lado = E.lugar, {}, {}
		if not g then return false end
		for _, a in ipairs(alvos) do table.insert(Fresta.ve(E.porta.cf, a.olho, g.cabeca, g.abre, GIRO) and (a.olho - g.fresta):Dot(g.cf.LookVector) > 0 and frente or lado, a) end
		return Percepcao.olhando(frente, g.fresta, 0.9, ctx.linha) or Percepcao.olhando(lado, g.cabeca, 0.9, ctx.linha)
	end
	--- saiu do vão o bastante para ver e ser visto?
	function E.fora() return E.passa ~= nil and E.passa.fase == "sai" and E.passa.para.porta.cf:PointToObjectSpace(S.pos).Z < -1.5 end
	function E.bocaOcupada() return E.passa ~= nil and ocupada(E.passa.para) end

	local ir = {
		entra = function(p, agora)
			ctx.Portas.fresta(p.de.porta, 1, R.PORTA_S)
			som("ele_grade_duto", p.de.frente, 70)
			S.yaw = p.de.yaw + math.pi
			S.pausaAte = agora + R.PORTA_S -- a porta primeiro
			S.destino, S.waypoints = p.de.fundo, { p.de.fundo }
		end,
		dentro = function(p)
			if p.de.porta.fresta then
				ctx.Portas.fresta(p.de.porta, 0, 1.2)
				som("ele_duto", p.de.frente, 70)
			end
			u.attr("Dentro", true)
			u.saltar(p.para.fundo, p.para.yaw)
		end,
		sai = function(p, agora)
			if ocupada(p.para) and not ocupada(p.de) then -- alguém à espera na saída: volta por onde veio
				p.para = p.de
				u.saltar(p.para.fundo, p.para.yaw)
			end
			u.attr("Dentro", false)
			ctx.Portas.fresta(p.para.porta, 1, R.PORTA_S)
			som("ele_grade_duto", p.para.frente, 90)
			S.pausaAte = agora + R.PORTA_S
			S.destino, S.waypoints = p.para.frente, { p.para.frente }
		end,
	}
	--- depois de decidir: c = comando deste tique (Shared/MonstroIA)
	function E.executar(c, agora)
		if E.porta then
			if c.estado ~= "ESPIAR" then
				local e = E.porta
				E.porta, E.lugar = nil, nil
				u.attr("Espia", "")
				if c.estado == "CHASE" then ctx.Portas.abrir(e, "monstro", 0.22) elseif e.fresta then ctx.Portas.fresta(e, 0, 1.4) end
			elseif E.unhas and agora >= E.unhas then
				E.unhas = nil
				som("ele_unhas", E.porta.centro, 40)
			end
		end
		local p = E.passa
		if not p then return end
		if c.estado ~= "RASTEJAR" then
			if p.fase == "sai" then S.diag.rastejou = S.diag.rastejou + 1 end
			E.proxPassagem = agora + R.RECARGA
			E.largar()
		elseif c.rastejar ~= p.fase then
			p.fase = c.rastejar
			u.limpar()
			ir[p.fase](p, agora)
		elseif p.fase == "dentro" and not p.avisou and S.ia.passa.ate - agora < R.PREPARO then
			p.avisou = true -- quem estiver perto da saída ouve antes de ver
			som("ele_duto", p.para.frente, 90)
		end
	end
	--- solta tudo (saiu, escondeu-se ou a partida recomeçou): portas encostadas e, se estava na parede, corpo do lado de fora
	function E.largar()
		local p = E.passa
		E.pedido, E.passa = nil, nil
		if p then
			for _, b in ipairs({ p.de, p.para }) do if b.porta.fresta then ctx.Portas.fresta(b.porta, 0, 1.4) end end
			if p.fase == "entra" then u.saltar(p.de.frente) elseif p.fase ~= nil and p.para.porta.cf:PointToObjectSpace(S.pos).Z > -1 then u.saltar(p.para.frente) end
			u.attr("Dentro", false)
		end
		if E.porta then
			if E.porta.fresta then ctx.Portas.fresta(E.porta, 0, 1.4) end
			E.porta, E.lugar = nil, nil
			u.attr("Espia", "")
		end
	end
	return E
end

return Espreita
