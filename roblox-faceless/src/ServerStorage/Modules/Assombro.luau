-- Assombro: executa no hotel o que o diretor de tensão pede (Story: FACELESS-SISTEMAS): luz que falha, porta que se abre sozinha, passos
-- atrás, telefone, batidas numa porta trancada, TV, elevador que se mexe, energia que cai, alarme de carro, ele parado no fundo do corredor,
-- espiando por uma porta ou saindo de quatro da parede; no restaurante, na cozinha e na lavanderia as coisas se mexem sozinhas. Nada aqui
-- fere ninguém. Sons e efeitos de tela são do cliente, que respeita "reduzir sustos".
local Assombro = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Diretor = require(Shared.Diretor)
local Planta = require(Shared.Planta)
local Percepcao = require(Shared.Percepcao)
local Modelos = require(script.Parent.Modelos)

--- ctx = { H, Portas, Luzes, Monstro, Roteiro, ruido(pos, raio, tipo, s), agora, rng, agendar(s, fn), linha(a, b), alvos(), evento(ev), enviar(id, ev), progresso() }
function Assombro.criar(ctx)
	local C = Config.DIRETOR
	local S = { st = nil, inicio = 0, diag = { eventos = {}, falhas = 0 } }
	local H = ctx.H

	--- portas a até r do jogador no andar dele: trancada = true (batidas) ou destrancada e fechada
	local function portas(pos, r, trancada)
		local t = {}
		for _, e in ipairs(ctx.Portas.lista) do
			local d = (e.centro - pos).Magnitude
			if e.trancada == trancada and not e.aberta and not e.vaivem and not e.tipo and math.abs(e.centro.Y + 3 - pos.Y) < 5 and d <= r and d > 9 then table.insert(t, e) end
		end
		return t
	end
	--- carro da garagem mais perto (o alarme toca uma vez por partida e chama a criatura)
	local function carro(pos)
		local m, bd = nil, 46
		for _, it in ipairs(H.carros or {}) do
			local d = (it:GetPivot().Position - pos).Magnitude
			if d < bd then m, bd = it, d end
		end
		return m
	end
	local function um(t) return t[math.floor(ctx.rng() * #t) + 1] end
	local function atras(a, d) -- ponto atrás de quem está olhando
		local o = Vector3.new(a.olhar.X, 0, a.olhar.Z)
		if o.Magnitude < 0.1 then o = Vector3.new(0, 0, -1) end
		return a.pos - o.Unit * d
	end

	-- coisas que se mexem sozinhas nos cômodos de serviço
	local CO = C.COMODOS
	local V3 = Vector3.new
	local function depois(s, fn) -- só vale para a partida atual
		local g = S.inicio
		ctx.agendar(s, function() if g == S.inicio then fn() end end)
	end
	local function na(a, ...) return a.sala ~= nil and table.find({ ... }, a.sala.id) ~= nil end
	local function peca(id) return H.itens[id] and H.itens[id].modelo end
	local function meio(id, y) return peca(id):GetPivot() * V3(0, y, 0) end
	local function som(nome, pos, alcance, dur, id) ctx.evento({ tipo = "som3d", som = nome, pos = pos, alcance = alcance, dur = dur, id = id }) end
	--- lavadora que pode ligar sozinha: fechada (ninguém está procurando dentro dela)
	local function lavadoras()
		local t = {}
		for _, id in ipairs(CO.LAVADORAS) do if peca(id) and (peca(id):GetAttribute("Porta") or 0) == 0 and not peca(id):GetAttribute("Ligada") then table.insert(t, id) end end
		return t
	end
	--- pano do varal que a pessoa está vendo de frente, com lugar para alguém de pé atrás dele -> { pos (no piso), rot, lado, id, pano } | nil
	local function pano(a)
		local melhor, bd = nil, CO.VULTO.DIST[2]
		for id, it in pairs(H.itens) do
			local o = it.dado
			for i, c in ipairs(Planta.panos(o.chave, o.e)) do
				local cf = CFrame.new(o.x, o.y, o.z) * CFrame.Angles(0, math.rad(o.rot), 0)
				local l = cf:PointToObjectSpace(a.olho)
				local lado = l.Z > 0 and 1 or -1
				local p, atras = cf * V3(c[1], c[2], lado * 0.5), cf * V3(c[1], 0, -lado * CO.VULTO.ATRAS)
				local chao = Planta.sala(a.pos.X, a.pos.Y, a.pos.Z).y
				local d = p - a.olho
				if c[4] >= CO.VULTO.PANO and math.abs(l.Z) > 4 and d.Magnitude >= CO.VULTO.DIST[1] and d.Magnitude < bd and d.Unit:Dot(a.olhar) > 0.75 and Planta.livre(atras.X, chao, atras.Z, 1, 5) and ctx.linha(a.olho, p) then
					melhor, bd = { pos = V3(p.X, chao, p.Z), rot = o.rot, lado = lado, id = id, pano = i }, d.Magnitude
				end
			end
		end
		return melhor
	end
	--- a cadeira do restaurante e onde ela fica depois de virada para a porta de entrada
	local function cadeira()
		local it, e = H.itens.cadeira_vira, ctx.Portas.porId.restaurante
		if not it or not e then return nil end
		local o, m = it.dado, it.dado.volta
		local fora = V3(o.x - m.x, 0, o.z - m.z).Unit * CO.CADEIRA.AFASTA
		local p = V3(o.x + fora.X, o.y, o.z + fora.Z)
		return it, CFrame.lookAt(p, V3(e.centro.X, p.Y, e.centro.Z))
	end
	local function por(it, cf) -- o móvel e as caixas de colisão dele
		local rel = cf * it.modelo:GetPivot():Inverse()
		it.modelo:PivotTo(cf)
		for _, p in ipairs(H.caixas[it.dado] or {}) do p.CFrame = rel * p.CFrame end
	end
	--- alguém vê a cadeira, onde ela está ou onde vai ficar? No salão basta estar virado para ela (mesas e a própria cadeira cortariam o raio); de
	--- fora, conta a linha até logo acima do encosto
	local function naVista(it, cf)
		local alvos, sala = ctx.alvos(), Planta.montar().porId.restaurante
		local function linha(a, b) return a.X < sala.x1 and a.X > sala.x0 and a.Z > sala.z0 and a.Z < sala.z1 and a.Y < sala.y + sala.alt or ctx.linha(a, b) end
		for _, c in ipairs({ it.modelo:GetPivot(), cf }) do if Percepcao.olhando(alvos, c * V3(0, 5, 0), 0.35, linha) then return true end end
		return false
	end
	S.pano, S.cadeira = pano, cadeira

	local function apareceu() return ctx.agora() - S.inicio > C.MIN_JOGADOR and ctx.Monstro.ia.estado ~= "OCULTO" and not S.perseguindo end
	local POSSIVEL = {
		fundo = apareceu,
		espiar = function(a) return apareceu() and #portas(a.pos, Config.MONSTRO.ESPIAR.DIST[2], false) > 0 end,
		passagem = function(a) return apareceu() and ctx.Monstro.espreita.perto(a.pos, ctx.agora()) end,
		porta = function(a) return #portas(a.pos, 40, false) > 0 end,
		batidas = function(a) return #portas(a.pos, 34, true) > 0 end,
		telefone = function(a) return a.sala ~= nil and (a.sala.id == "corredor_a" or a.sala.id == "corredor_b" or a.sala.id == "saguao") end,
		tv = function(a) return H.itens.tv_103 ~= nil and (H.itens.tv_103.modelo:GetPivot().Position - a.pos).Magnitude < 60 end,
		elevador = function(a) return a.sala ~= nil and a.sala.id == "saguao" end,
		carro = function(a) return not S.alarmou and not S.perseguindo and a.sala ~= nil and a.sala.id == "estacionamento" and carro(a.pos) ~= nil end,
		gerador = function() return ctx.Luzes.ligados.andar == true and ctx.progresso() < 0.8 end,
		panelas = function(a) return peca("panelas") ~= nil and na(a, "cozinha", "restaurante") end,
		monta_carga = function(a) return peca("monta_carga") ~= nil and not S.monta and na(a, "cozinha") end,
		lavadora = function(a) return na(a, "lavanderia") and #lavadoras() > 0 end,
		lencois = function(a) return not S.perseguindo and na(a, "lavanderia") and pano(a) ~= nil end,
		cozinha = function(a) return apareceu() and na(a, "restaurante") end,
		cadeira = function(a)
			local it, cf = cadeira()
			return it ~= nil and not S.virou and na(a, "restaurante") and (cf.Position - a.pos).Magnitude > CO.CADEIRA.LONGE and not naVista(it, cf)
		end,
		piano = function(a) return peca("piano") ~= nil and na(a, "restaurante", "cozinha", "saguao") and (meio("piano", 3) - a.pos).Magnitude < CO.PIANO.ALCANCE and (meio("piano", 3) - a.pos).Magnitude > 10 end,
	}
	local FAZER = {
		luzes = function(a)
			ctx.Luzes.apagarPerto(a.pos, 38, ctx.agora() + 2 + 3 * ctx.rng())
			ctx.evento({ tipo = "apagou", pos = a.pos })
		end,
		fundo = function(a) return ctx.Monstro.pedirFundo(a.id, 14) end,
		espiar = function(a) return ctx.Monstro.pedirEspreita("espiar", a.id, 14) end,
		passagem = function(a) return ctx.Monstro.pedirEspreita("passagem", a.id, 14) end,
		porta = function(a)
			local e = um(portas(a.pos, 40, false))
			return e ~= nil and ctx.Portas.abrir(e, "assombro", 2.6)
		end,
		batidas = function(a)
			local e = um(portas(a.pos, 34, true))
			if not e then return false end
			ctx.evento({ tipo = "som3d", som = "batidas", pos = e.centro + Vector3.new(0, 4, 0), alcance = 70 })
		end,
		passos = function(a) ctx.enviar(a.id, { tipo = "som3d", som = "passos_atras", pos = atras(a, 14), alcance = 40 }) end,
		sussurro = function(a) ctx.enviar(a.id, { tipo = "som3d", som = "sussurro", pos = atras(a, 5), alcance = 24 }) end,
		telefone = function()
			local p = ctx.Roteiro.tocarTelefone(14)
			if not p then return false end
		end,
		tv = function()
			local m = H.itens.tv_103.modelo
			m:SetAttribute("Ligada", true)
			ctx.evento({ tipo = "som3d", som = "estatica", pos = m:GetPivot().Position + Vector3.new(0, 1.5, 0), alcance = 46, dur = 8 })
			ctx.agendar(8, function() m:SetAttribute("Ligada", false) end)
		end,
		elevador = function()
			local mo = H.molduras.elev1
			if not mo then return false end
			Modelos.mover(mo, "Ponteiro", ctx.rng(), 3)
			ctx.evento({ tipo = "som3d", som = "elevador_ding", pos = mo:GetPivot().Position + Vector3.new(0, 5, 0), alcance = 80 })
		end,
		carro = function(a)
			local m = carro(a.pos)
			if not m then return false end
			S.alarmou = true
			local p = m:GetPivot().Position + Vector3.new(0, 2.5, 0)
			m:SetAttribute("Alarme", true)
			ctx.evento({ tipo = "som3d", som = "alarme_carro", pos = p, alcance = 260, dur = C.ALARME_S })
			ctx.ruido(p, Config.MONSTRO.AUDICAO.ALARME, "alarme", C.ALARME_S * 0.5)
			ctx.agendar(C.ALARME_S, function() m:SetAttribute("Alarme", false) end)
		end,
		gerador = function()
			-- só quem está no andar de alguém percebe: todos os circuitos principais caem por alguns segundos
			local ate = ctx.agora() + 3.5 + 2 * ctx.rng()
			for _, a in ipairs(ctx.alvos()) do ctx.Luzes.apagarPerto(a.pos, 90, ate) end
			ctx.evento({ tipo = "apagao", s = 4 })
		end,
		panelas = function()
			local m, p = peca("panelas"), meio("panelas", -2.4)
			m:SetAttribute("Toque", (m:GetAttribute("Toque") or 0) + 1)
			som("panelas", p, 60)
			if ctx.rng() < CO.PANELA_CAI then -- uma vai ao chão, e ele ouve
				depois(1.4, function()
					som("panela_cai", p - V3(0, 5, 0), 110)
					ctx.ruido(p - V3(0, 5, 0), Config.MONSTRO.AUDICAO.PANELA, "panela", 1)
				end)
			end
		end,
		monta_carga = function() -- sobe sozinho: a luz acende, o sino toca, a folha se abre e não há nada dentro
			local m, p, T = peca("monta_carga"), meio("monta_carga", 5), CO.MONTA
			S.monta = true
			m:SetAttribute("Estado", 1)
			som("monta_carga", p, 80, T.SOBE)
			depois(T.SOBE, function() som("monta_sino", p, 70) end)
			depois(T.SOBE + 0.9, function() Modelos.mover(m, "Folha", 1, 1.5) end)
			depois(T.SOBE + T.ABERTA, function()
				Modelos.mover(m, "Folha", 0, 0.7)
				m:SetAttribute("Estado", 0)
				S.monta = nil
			end)
		end,
		lavadora = function()
			local id = um(lavadoras())
			if not id then return false end
			local m, p = peca(id), meio(id, 4)
			som("lavadora_liga", p, 40)
			depois(1.6, function()
				if (m:GetAttribute("Porta") or 0) > 0 then return end
				m:SetAttribute("Ligada", true)
				som("lavadora", p, 60, CO.LAVA_S)
			end)
			depois(1.6 + CO.LAVA_S, function() m:SetAttribute("Ligada", false) end)
		end,
		lencois = function(a) -- só esta pessoa vê
			local v = pano(a)
			if not v then return false end
			ctx.enviar(a.id, { tipo = "vulto", pos = v.pos, rot = v.rot, lado = v.lado, pano = v.pano, s = CO.VULTO.S })
		end,
		cozinha = function(a) return ctx.Monstro.pedirFundo(a.id, 12, "cozinha") end,
		cadeira = function()
			local it, cf = cadeira()
			if S.virou or not it or naVista(it, cf) then return false end
			S.virou = it.modelo:GetPivot()
			por(it, cf)
			som("cadeira_arrasta", cf.Position + V3(0, 0.5, 0), 55)
		end,
		piano = function() som("piano_nota", meio("piano", 2.8), CO.PIANO.ALCANCE, CO.PIANO.S) end,
	}
	--- vozes e talheres baixinho no restaurante vazio, quando a porta se abre; calam de uma vez quando alguém chega perto de uma mesa. Uma vez por partida
	local function jantar(alvos, agora)
		local J, e = CO.JANTAR, ctx.Portas.porId.restaurante
		if S.jantou or not e then return end
		local perto, entrou = false, false
		for _, a in ipairs(alvos) do
			if na(a, "restaurante") or e.aberta and (a.pos - e.centro).Magnitude < J.PORTA then entrou = true end
			for _, id in ipairs(J.MESAS) do
				local d = a.pos - meio(id, 0)
				if math.abs(d.Y) < 8 and V3(d.X, 0, d.Z).Magnitude < J.MESA then perto = true end
			end
		end
		if S.jantar then
			if perto then ctx.evento({ tipo = "cala", id = "jantar" }) end
			if perto or agora >= S.jantar then S.jantar, S.jantou = nil, true end
		elseif entrou and not perto and not S.perseguindo and agora - S.st.ultimoEvento >= C.RECARGA_GLOBAL then
			S.jantar, S.st.ultimoEvento = agora + J.S[1] + (J.S[2] - J.S[1]) * ctx.rng(), agora
			S.diag.eventos.jantar = (S.diag.eventos.jantar or 0) + 1
			som("jantar_fantasma", meio("mesa_3", 4), J.ALCANCE, S.jantar - agora, "jantar")
		end
	end
	S.FAZER, S.POSSIVEL = FAZER, POSSIVEL

	--- começa a partida (nada acontece antes disso)
	function S.iniciar()
		S.inicio, S.alarmou, S.monta, S.jantar, S.jantou = ctx.agora(), false, nil, nil, false
		if S.virou then
			por(H.itens.cadeira_vira, S.virou)
			S.virou = nil
		end
		if peca("monta_carga") then
			peca("monta_carga"):SetAttribute("Estado", 0)
			Modelos.mover(peca("monta_carga"), "Folha", 0, 0.2)
		end
		for _, id in ipairs(CO.LAVADORAS) do if peca(id) then peca(id):SetAttribute("Ligada", false) end end
		S.st = Diretor.novo(C, S.inicio, ctx.rng)
	end
	function S.parar() S.st = nil end

	--- executa um evento pelo nome para o alvo (também usado pelo smoke)
	function S.fazer(nome, a)
		local ok, r = pcall(FAZER[nome], a)
		if not ok or r == false then
			S.diag.falhas = S.diag.falhas + 1
			if not ok then warn("[Assombro] " .. nome .. ": " .. tostring(r)) end
			return false
		end
		S.diag.eventos[nome] = (S.diag.eventos[nome] or 0) + 1
		return true
	end

	--- 10 Hz
	function S.passo()
		if not S.st or ctx.Roteiro.quieto() then return end
		local alvos, js, porId = ctx.alvos(), {}, {}
		local mo = ctx.Monstro
		S.perseguindo = mo.ia.estado == "CHASE"
		for _, a in ipairs(alvos) do
			a.sala = Planta.sala(a.pos.X, a.pos.Y, a.pos.Z)
			local sozinho = true
			for _, b in ipairs(alvos) do if b ~= a and (b.pos - a.pos).Magnitude < 26 then sozinho = false end end
			local dist = mo.ia.estado == "OCULTO" and math.huge or (a.pos - mo.pos).Magnitude
			table.insert(js, { id = a.id, dist = dist, visto = mo.ia.alvo == a.id, sozinho = sozinho, escondido = a.escondido })
			porId[a.id] = a
		end
		jantar(alvos, ctx.agora())
		local cmds = Diretor.passo(S.st, { jogadores = js, perseguicao = S.perseguindo, progresso = ctx.progresso(),
			possivel = function(nome, j) return not POSSIVEL[nome] or POSSIVEL[nome](porId[j.id]) == true end }, C, ctx.agora(), ctx.rng)
		for _, c in ipairs(cmds) do
			if c.tipo == "evento" then S.fazer(c.nome, porId[c.alvo]) elseif c.tipo == "pico" then mo.aliviar = false elseif c.tipo == "alivio" then mo.aliviar = true end
		end
		if S.st.fase == "TENSAO" then mo.aliviar = false end
	end
	return S
end

return Assombro
