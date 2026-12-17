-- Wild Waters: loop de pesca AUTORITATIVO no servidor (regras em Shared/Pesca, números em Config.PESCA). Story: WILD-PESCA.
-- Máquina de estados por jogador (tabela de transições TRANSICOES; nenhuma outra é possível):
--   ocioso --lancar--> voo --(VOO_T)--> espera --(agenda: sombra, mordidas)--> fisgada --puxar--> briga
--   fisgada --(JANELA sem puxar)--> espera (perdeu a isca; nova agenda)
--   briga --pego--> segura --(SEGURA_T)--> ocioso;   briga --arrebentou|escapou--> ocioso
--   voo|espera|fisgada|briga --recolher / vara guardada / longe demais--> ocioso
-- O cliente só manda intenções (Remotes "Pesca"): direção + força do lance, puxar, segurar (bool), recolher. O servidor
-- calcula o ponto, valida a água, sorteia o peixe, simula a briga e põe o peixe no save.
-- Atributos no Player (todos os clientes desenham a boia, a linha e as poses): Pesca (fase), PescaAlvo (Vector3),
-- PescaVoo (s), PescaInicio (hora do servidor), PescaMordida (hora da última mordida), PescaTensao (0..1, passo 0,05),
-- PescaPeixe / PescaComp (espécie e cm do peixe na mão).
-- Eventos ao dono (PescaEvento): lancou {ponto, voo, dist} | invalido {motivo} | pousou | sombra | mordida |
--   fisgada {janela} | perdeu_isca | briga {T, E, D, D0, corrida} | fim {resultado, peixe?}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Pesca = require(RS.Shared.Pesca)
local Loja = require(RS.Shared.Loja)
local P = Config.PESCA
local ServidorPesca = {}
local AJUSTAVEL = { terra = true, raso = true, bloqueado = true, direcao = true } -- motivos que a mira automática corrige

ServidorPesca.TRANSICOES = {
	ocioso = { voo = true },
	voo = { espera = true, ocioso = true },
	espera = { fisgada = true, ocioso = true },
	fisgada = { briga = true, espera = true, ocioso = true },
	briga = { segura = true, ocioso = true },
	segura = { ocioso = true },
}

--- ctx = { PlayerData, Vara (equipada), agora(), enviar(plr, evento), dados(plr), posicao(plr) -> Vector3?,
---   agua(x, z) -> nivel, prof, bloqueado(ponto) -> bool, rng?(),
---   equipamento(plr)? -> Loja.equipamento (WILD-LOJAS: alcance, tensão, recolher, sorte, isca), gastarIsca(plr)?,
---   ambiente()? -> Pesca.ambiente (WILD-PEIXES: noite/chuva liberam o Secreto), capturou(plr, peixe)? (anúncio/VFX) } -> serviço
function ServidorPesca.iniciar(ctx)
	local S = {}
	local estados = {}
	local rng = ctx.rng or (function()
		local r = Random.new()
		return function() return r:NextNumber() end
	end)()
	local forcado = {} -- [plr] = peixe (smoke/testes)

	local function equip(plr) return ctx.equipamento and ctx.equipamento(plr) or Loja.equipamento(nil) end
	S.equip = equip
	local function attr(plr, k, v) if typeof(plr) == "Instance" then plr:SetAttribute(k, v) end end
	local function enviar(plr, ev) if ctx.enviar then ctx.enviar(plr, ev) end end

	local function mudar(plr, st, fase)
		assert(ServidorPesca.TRANSICOES[st.fase][fase], "transição inválida " .. st.fase .. " -> " .. fase)
		st.fase = fase
		attr(plr, "Pesca", fase)
		attr(plr, "PescaInicio", ctx.agora())
		if fase == "ocioso" then
			st.briga, st.peixe, st.segurando = nil, nil, false
			attr(plr, "PescaTensao", 0)
			attr(plr, "PescaAlvo", nil)
		end
	end

	local function estado(plr)
		local st = estados[plr]
		if not st then
			st = { fase = "ocioso", ultimo = -math.huge, segurando = false }
			estados[plr] = st
		end
		return st
	end
	S.estado = function(plr) return estado(plr) end

	--- Lança na direção dir com força 0..1 (fora d'água: mira automática). -> true, ponto, ajustado | false, motivo
	function S.lancar(plr, dir, forca)
		local st = estado(plr)
		if st.fase ~= "ocioso" then return false, "ocupado" end
		if not ctx.Vara.equipada(plr) then return false, "sem_vara" end
		local d = ctx.PlayerData.get(plr)
		if not d then return false, "sem_dados" end
		if require(RS.Shared.Esquema).contar(d) >= Config.INVENTARIO.MAX then return false, "inventario_cheio" end
		local pos = ctx.posicao(plr)
		if not pos then return false, "argumento" end
		local alcance = equip(plr).alcance -- WILD-LOJAS: a vara equipada lança mais longe
		local ok, ponto, dist = Pesca.validarLance(pos, dir, forca, ctx.agua, ctx.bloqueado, alcance)
		local ajustado = false
		if not ok and AJUSTAVEL[ponto] then
			-- WILD-EXPERIENCIA: mirou em terra/raso/píer -> lança na água mais perto do ponto mirado (ao alcance)
			local _, _, p2, d2 = Pesca.mirarAgua(pos, dir, forca, ctx.agua, ctx.bloqueado, alcance)
			if not p2 then return false, "longe_agua" end
			ok, ponto, dist, ajustado = true, p2, d2, true
		end
		if not ok then return false, ponto end
		st.ponto, st.dist, st.t = ponto, dist, Pesca.vooT(dist)
		mudar(plr, st, "voo")
		attr(plr, "PescaAlvo", ponto)
		attr(plr, "PescaVoo", st.t)
		ctx.PlayerData.contar(plr, "lances")
		enviar(plr, { tipo = "lancou", ponto = ponto, voo = st.t, dist = dist, ajustado = ajustado })
		return true, ponto, ajustado
	end

	local function novaAgenda(st, extra)
		st.agenda = Pesca.agenda(rng)
		st.idx, st.te = 1, -(extra or 0)
	end

	--- Toca PUXAR (só vale na janela da fisgada). -> true | false, motivo
	function S.puxar(plr)
		local st = estado(plr)
		if st.fase ~= "fisgada" then return false, "fora_da_janela" end
		local pos = ctx.posicao(plr) or st.ponto
		local dist = math.sqrt((pos.X - st.ponto.X) ^ 2 + (pos.Z - st.ponto.Z) ^ 2)
		local eq = equip(plr) -- WILD-LOJAS: vara x molinete = tensão suportada e velocidade de recolher
		st.briga = Pesca.novaBriga(st.peixe, math.max(dist, P.POUSO + 4),
			{ TENSAO = Config.VARA.TENSAO * eq.tensao, RECOLHER = Config.VARA.RECOLHER * eq.recolher })
		st.envio = 0
		mudar(plr, st, "briga")
		enviar(plr, { tipo = "briga", T = st.briga.T, E = 1, D = st.briga.D, D0 = st.briga.D0, corrida = false, inicio = true })
		return true
	end

	--- Botão REEL (segurar = true/false).
	function S.segurar(plr, sim)
		if type(sim) ~= "boolean" then return false end
		estado(plr).segurando = sim
		return true
	end

	--- Recolhe a linha (cancela). Na briga, o peixe escapa.
	function S.recolher(plr, motivo)
		local st = estado(plr)
		if st.fase == "ocioso" or st.fase == "segura" then return false end
		if st.fase == "briga" then
			ctx.PlayerData.contar(plr, "escapou")
			enviar(plr, { tipo = "fim", resultado = "escapou" })
		else
			enviar(plr, { tipo = "fim", resultado = motivo or "recolheu" })
		end
		mudar(plr, st, "ocioso")
		return true
	end

	--- Pedido do remoto (valida tipo e ritmo). -> ok, motivo
	function S.pedido(plr, acao, a, b)
		local st = estado(plr)
		local agora = ctx.agora()
		if acao == "segurar" then return S.segurar(plr, a) end
		if agora - st.ultimo < P.LIMITE_REQ then return false, "devagar" end
		st.ultimo = agora
		if acao == "lancar" then
			if typeof(a) ~= "Vector3" or type(b) ~= "number" then
				enviar(plr, { tipo = "invalido", motivo = "argumento" })
				return false, "argumento"
			end
			local ok, mot = S.lancar(plr, a, b)
			if not ok then enviar(plr, { tipo = "invalido", motivo = mot }) end
			return ok, mot
		elseif acao == "puxar" then
			return S.puxar(plr)
		elseif acao == "recolher" then
			return S.recolher(plr)
		end
		return false, "argumento"
	end

	--- Só servidor (smoke/testes): o próximo peixe fisgado deste jogador.
	function S.forcarPeixe(plr, peixe) forcado[plr] = peixe end
	--- Só servidor (smoke/testes): a fisgada acontece já no próximo passo.
	function S.fisgarJa(plr)
		local st = estado(plr)
		if st.fase == "espera" then
			st.agenda = { { 0, "fisgada" } }
			st.idx, st.te = 1, 0
		end
	end

	local function pegou(plr, st)
		local p = st.peixe
		local uid, recorde = ctx.PlayerData.addPeixe(plr, p)
		if not uid then
			enviar(plr, { tipo = "fim", resultado = "inventario_cheio" })
			mudar(plr, st, "ocioso")
			return
		end
		ctx.PlayerData.addXp(plr, Pesca.xp(p))
		mudar(plr, st, "segura")
		st.t = P.SEGURA_T
		attr(plr, "PescaPeixe", p.especie)
		attr(plr, "PescaComp", p.comp)
		enviar(plr, { tipo = "fim", resultado = "pego", peixe = { uid = uid, especie = p.especie, raridade = p.raridade, peso = p.peso,
			comp = p.comp, preco = Pesca.preco(p), xp = Pesca.xp(p), recorde = recorde } })
		if ctx.dados then ctx.dados(plr) end
		if ctx.capturou then
			local okC, errC = pcall(ctx.capturou, plr, p) -- WILD-PEIXES: anúncio (Lendário+) e VFX (Mítico+)
			if not okC then warn("[ServidorPesca] capturou: " .. tostring(errC)) end
		end
	end

	local function passoJogador(plr, st, dt)
		local f = st.fase
		if f == "ocioso" then return end
		if f ~= "segura" and not ctx.Vara.equipada(plr) then
			S.recolher(plr, "sem_vara")
			return
		end
		if f == "voo" then
			st.t -= dt
			if st.t <= 0 then
				mudar(plr, st, "espera")
				novaAgenda(st)
				enviar(plr, { tipo = "pousou", ponto = st.ponto })
			end
		elseif f == "espera" then
			local pos = ctx.posicao(plr)
			if pos and math.sqrt((pos.X - st.ponto.X) ^ 2 + (pos.Z - st.ponto.Z) ^ 2) > P.LINHA_MAX then
				S.recolher(plr, "longe")
				return
			end
			st.te += dt
			while st.agenda[st.idx] and st.agenda[st.idx][1] <= st.te do
				local ev = st.agenda[st.idx][2]
				st.idx += 1
				if ev == "fisgada" then
					if forcado[plr] then
						st.peixe = forcado[plr]
					else
						local eq = equip(plr) -- WILD-LOJAS: sorte da vara/molinete/isca; a isca é gasta na fisgada
						local regiao = Pesca.regiaoEm(st.ponto.X, st.ponto.Z)
						st.peixe = Pesca.rolarPeixe(regiao, rng, Loja.modsPeixe(eq, regiao), ctx.ambiente and ctx.ambiente() or nil)
						if eq.isca and ctx.gastarIsca then ctx.gastarIsca(plr) end
					end
					forcado[plr] = nil
					st.t = P.JANELA
					mudar(plr, st, "fisgada")
					attr(plr, "PescaMordida", ctx.agora())
					enviar(plr, { tipo = "fisgada", janela = P.JANELA })
					break
				end
				if ev == "mordida" then attr(plr, "PescaMordida", ctx.agora()) end
				enviar(plr, { tipo = ev })
			end
		elseif f == "fisgada" then
			st.t -= dt
			if st.t <= 0 then
				mudar(plr, st, "espera")
				novaAgenda(st, P.PERDEU_ISCA_ESPERA[1] + rng() * (P.PERDEU_ISCA_ESPERA[2] - P.PERDEU_ISCA_ESPERA[1]))
				enviar(plr, { tipo = "perdeu_isca" })
			end
		elseif f == "briga" then
			local b = Pesca.passoBriga(st.briga, st.segurando, dt, rng)
			st.envio += dt
			local tens = math.floor(b.T * 20 + 0.5) / 20
			if tens ~= st.tensAttr then
				st.tensAttr = tens
				attr(plr, "PescaTensao", tens)
			end
			if b.resultado == "pego" then
				pegou(plr, st)
			elseif b.resultado then
				ctx.PlayerData.contar(plr, b.resultado)
				enviar(plr, { tipo = "fim", resultado = b.resultado })
				mudar(plr, st, "ocioso")
			elseif st.envio >= 1 / P.ENVIO_HZ then
				st.envio = 0
				enviar(plr, { tipo = "briga", T = b.T, E = b.E, D = b.D, D0 = b.D0, corrida = b.corrida > 0 })
			end
		elseif f == "segura" then
			st.t -= dt
			if st.t <= 0 then
				attr(plr, "PescaPeixe", nil)
				mudar(plr, st, "ocioso")
			end
		end
	end

	--- Heartbeat do servidor.
	function S.passo(dt)
		for plr, st in pairs(estados) do
			local ok, err = pcall(passoJogador, plr, st, dt)
			if not ok then
				warn("[ServidorPesca] " .. tostring(err))
				st.fase = "ocioso"
				attr(plr, "Pesca", "ocioso")
			end
		end
	end

	--- Jogador saiu.
	function S.sair(plr)
		estados[plr] = nil
		forcado[plr] = nil
	end

	return S
end

return ServidorPesca
