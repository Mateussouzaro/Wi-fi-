-- Assombro: executa no hotel o que o diretor de tensão pede (Story: FACELESS-SISTEMAS): luz que falha, porta que se abre sozinha, passos
-- atrás, telefone, batidas numa porta trancada, TV, elevador que se mexe, energia que cai, alarme de carro, ele parado no fundo do corredor,
-- espiando por uma porta ou saindo de quatro da parede. Nada aqui
-- fere ninguém. Sons e efeitos de tela são do cliente, que respeita "reduzir sustos".
local Assombro = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Diretor = require(Shared.Diretor)
local Planta = require(Shared.Planta)
local Modelos = require(script.Parent.Modelos)

--- ctx = { H, Portas, Luzes, Monstro, Roteiro, ruido(pos, raio, tipo, s), agora, rng, agendar(s, fn), alvos(), evento(ev), enviar(id, ev), progresso() }
function Assombro.criar(ctx)
	local C = Config.DIRETOR
	local S = { st = nil, inicio = 0, diag = { eventos = {}, falhas = 0 } }
	local H = ctx.H

	--- portas a até r do jogador no andar dele: trancada = true (batidas) ou destrancada e fechada
	local function portas(pos, r, trancada)
		local t = {}
		for _, e in ipairs(ctx.Portas.lista) do
			local d = (e.centro - pos).Magnitude
			if e.trancada == trancada and not e.aberta and math.abs(e.centro.Y + 3 - pos.Y) < 5 and d <= r and d > 9 then table.insert(t, e) end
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
	}
	S.FAZER, S.POSSIVEL = FAZER, POSSIVEL

	--- começa a partida (nada acontece antes disso)
	function S.iniciar()
		S.inicio, S.alarmou = ctx.agora(), false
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
