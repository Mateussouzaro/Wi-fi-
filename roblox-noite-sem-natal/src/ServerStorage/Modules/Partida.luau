-- NOITE SEM NATAL: a partida (Story: NOITE-FATIA). Liga Rodada (saguão/votação/rodada/fim) + Objetivos + Itens + Sombra +
-- Jogadores + Medo e é o ÚNICO lugar que aceita pedidos dos clientes (remoto Acao), com validação de estado, distância
-- e limite de frequência. Jogadores falsos (tabelas com UserId/Character) funcionam igual: o smoke real usa isso.
local Partida = {}
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Rodada = require(RS.Shared.Rodada)
local Objetivos = require(RS.Shared.Objetivos)
local Mapa = require(RS.Shared.Mapa)
local Textos = require(RS.Shared.Textos)
local Salas = require(RS.Shared.Salas)

--- ctx = { remotos, agora, rng, Jogadores, Sombra, Itens, Modelos, Vila, Portas, Esconderijos, cons (Construcoes), Medo,
---   raiz, jogadores() -> lista, porId(id) -> plr, agendar(s, fn), modo ("PARTIDA" = servidor reservado), viagem, spawn(fn) }
function Partida.criar(ctx)
	local S = { r = Rodada.nova(ctx.agora()), o = nil, itens = nil, respirando = {}, limite = {}, sujo = true, ultimoEnvio = 0, prompts = {}, voltando = {} }
	local CR, CC = Config.RODADA, Config.CAIDO
	S.diagVolta = { pedidos = 0, ok = 0, falhas = 0, extras = 0 }
	S.spawn = ctx.spawn or task.spawn -- injetável (o mock não roda task.spawn)
	--- NOITE-LOBBY: modo automático (servidor reservado): sem votação, começa quando a sala chega, volta ao lobby no fim
	function S.configurarAuto() Rodada.configurarAuto(S.r, ctx.agora(), Config.PARTIDA) end
	if ctx.modo == "PARTIDA" then S.configurarAuto() end

	local function id(plr) return plr.UserId end
	local function real(plr) return typeof(plr) == "Instance" end
	local function enviar(plr, ev) if real(plr) and ctx.remotos then ctx.remotos.Evento:FireClient(plr, ev) end end
	local function todos(ev) if ctx.remotos then ctx.remotos.Evento:FireAllClients(ev) end end
	S.enviarTodos = todos
	local function aviso(plr, chave) enviar(plr, { tipo = "aviso", chave = chave, texto = Textos.AVISOS[chave] or chave }) end
	S.aviso = aviso
	local function hrp(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
	local function pos(plr) local h = hrp(plr) return h and h.Position end
	function S.estado(plr) local j = S.r.jogadores[id(plr)] return j and j.estado or "saguao" end
	-- S.pegada (Modules/Pegada, ligada pelo Boot): quem está na mão do Sombra não age, não é alvo, não vence
	local function preso(plr) return S.pegada ~= nil and S.pegada.de(plr) ~= nil end
	S.preso = preso
	local Camera = require(RS.Shared.Camera)
	--- NOITE-MEDO: primeira pessoa na partida; caído/apagado = câmera livre (aplicado a cada mudança de estado)
	function S.camera(plr) return Camera.aplicar(plr, ctx.modo, S.estado(plr)) end
	local function marcar(plr)
		S.camera(plr)
		if real(plr) then plr:SetAttribute("Estado", S.estado(plr)) end
		S.sujo = true
	end

	--- resumo para todos os clientes
	function S.resumo()
		return { rodada = Rodada.resumo(S.r, ctx.agora(), CR), objetivos = S.o and Objetivos.resumo(S.o) or nil }
	end
	local function publicar()
		S.sujo = false
		S.ultimoEnvio = ctx.agora()
		if ctx.remotos then ctx.remotos.Rodada:FireAllClients(S.resumo()) end
	end

	local function teleportar(plr, cf)
		local ch = plr.Character
		if ch then
			local h = hrp(plr)
			if h then h.Anchored = false end
			ch:PivotTo(cf)
		end
	end
	local function spawnSaguao(i)
		local s = Mapa.SAGUAO.spawn
		return CFrame.new(s[1] + ((i or 1) - 2.5) * 3, s[2] + 1, s[3]) * CFrame.Angles(0, 0, 0)
	end

	-- prompt de reanimar no jogador caído
	local function promptReanimar(plr, sim)
		local h = hrp(plr)
		local velho = S.prompts[plr]
		if velho then velho:Destroy() S.prompts[plr] = nil end
		if sim and h then
			local pr = Instance.new("ProximityPrompt")
			pr.Name = "PromptReanimar"
			pr.ActionText, pr.ObjectText = "Levantar", plr.Name
			pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = CC.SEGURAR, CC.DIST, false
			pr.Style = Enum.ProximityPromptStyle.Custom
			pr.Parent = h
			pr.Triggered:Connect(function(por) S.reanimar(plr, por) end)
			S.prompts[plr] = pr
		end
	end

	function S.cair(plr)
		local e = ctx.Esconderijos.de(plr)
		if e then ctx.Esconderijos.sair(e, plr) end
		if not Rodada.cair(S.r, id(plr), ctx.agora(), CC) then return false end
		ctx.Jogadores.ligar(plr, false)
		promptReanimar(plr, true)
		marcar(plr)
		todos({ tipo = "pegou", id = id(plr), nome = plr.Name })
		return true
	end

	function S.reanimar(plr, por)
		local a, b = pos(plr), pos(por)
		if preso(por) then return false end
		local ok = Rodada.reviver(S.r, id(plr), id(por), ctx.agora(), CC, (a and b) and (a - b).Magnitude or nil)
		if ok then
			promptReanimar(plr, false)
			if S.pegada then S.pegada.restaurar(plr) end
			ctx.Jogadores.estamina(plr, CC.ESTAMINA_VOLTA)
			marcar(plr)
			aviso(por, "reviveu")
			todos({ tipo = "levantou", id = id(plr), nome = plr.Name })
		end
		return ok
	end

	function S.esconder(plr, spotId)
		local e = ctx.Esconderijos.porId[spotId]
		local p = pos(plr)
		if preso(plr) then return false, "preso" end
		if not e or not p or (e.entrada - p).Magnitude > 11 then return false, "longe" end
		if e.ocupante then aviso(plr, "ocupado") return false, "ocupado" end
		if not Rodada.esconder(S.r, id(plr), spotId) then return false, "estado" end
		ctx.Esconderijos.entrar(e, plr)
		if ctx.Sombra and ctx.Sombra.ia then require(RS.Shared.SombraIA).lembrar(ctx.Sombra.ia, spotId) end -- NOITE-MEDO: ele lembra
		ctx.Jogadores.ligar(plr, false)
		ctx.Jogadores.ruido(e.entrada, Config.SOMBRA.AUDICAO.ESCONDERIJO, "esconderijo")
		marcar(plr)
		enviar(plr, { tipo = "esconder", spot = spotId })
		return true
	end

	function S.sairEsconderijo(plr)
		local e = ctx.Esconderijos.de(plr)
		if not e or S.respirando[plr] then return false end
		ctx.Esconderijos.sair(e, plr)
		Rodada.sairEsconderijo(S.r, id(plr))
		ctx.Jogadores.ruido(e.entrada, Config.SOMBRA.AUDICAO.ESCONDERIJO, "esconderijo")
		marcar(plr)
		enviar(plr, { tipo = "esconder", spot = nil })
		return true
	end

	--- o Sombra checa um esconderijo: vazio, ou o minijogo de respirar do ocupante
	function S.checar(spotId, viu, devolver)
		local e = ctx.Esconderijos.porId[spotId]
		local plr = e and e.ocupante
		if not plr then
			ctx.agendar(1.6, function() devolver("vazio") end)
			return
		end
		local R = Config.RESPIRAR
		local dur = viu and R.DURACAO_VIU or R.DURACAO
		S.respirando[plr] = { spot = spotId, devolver = devolver, ate = ctx.agora() + dur + R.FOLGA_REDE, viu = viu }
		enviar(plr, { tipo = "respirar", viu = viu == true, dur = dur })
		if not real(plr) and plr.respirar then
			-- jogador falso (smoke/testes): resposta programada
			ctx.agendar(0.1, function() S.respirou(plr, plr.respirar) end)
		end
	end

	function S.respirou(plr, resultado)
		local st = S.respirando[plr]
		if not st then return false end
		S.respirando[plr] = nil
		if resultado == "falhou" then
			-- tirado do esconderijo e agarrado (sequência "pegou"); sem a sequência, cai como antes
			local e = ctx.Esconderijos.de(plr)
			if e then ctx.Esconderijos.sair(e, plr) end
			if Rodada.sairEsconderijo(S.r, id(plr)) then
				marcar(plr)
				enviar(plr, { tipo = "esconder", spot = nil })
			end
			local ok = S.pegada ~= nil and S.pegada.iniciar(plr)
			if not ok then S.cair(plr) end
			st.devolver("pegou")
		else
			st.devolver("escapou")
			enviar(plr, { tipo = "respirar_fim", ok = true })
		end
		return true
	end

	local function contarChaves()
		if ctx.cons and ctx.cons.portao then ctx.cons.portao.marcarChaves(S.o and S.o.nChaves or 0) end
	end

	function S.item(tipo, i, plr)
		if not Rodada.ativo(S.r, id(plr)) or not S.o or preso(plr) then return false, "estado" end
		local p = pos(plr)
		local ok, x
		if tipo == "chave" then
			ok, x = Objetivos.pegarChave(S.o, i, p)
			if ok then
				aviso(plr, "chave")
				contarChaves()
				ctx.Jogadores.ruido(p, Config.SOMBRA.AUDICAO.ITEM, "item")
				todos({ tipo = "objetivo", texto = Objetivos.texto(S.o), quem = plr.Name, item = "chave" })
			end
		elseif tipo == "pagina" then
			ok, x = Objetivos.pegarPagina(S.o, i, p)
			if ok then
				local pg = Textos.DIARIO[x]
				enviar(plr, { tipo = "pagina", n = x, titulo = pg.titulo, texto = pg.texto })
				if ctx.Medo and ctx.Medo.pagina then ctx.Medo.pagina(plr) end -- NOITE-MEDO: oportunidade de susto (ele atrás de você)
				todos({ tipo = "objetivo", texto = Objetivos.texto(S.o), quem = plr.Name, item = "pagina", n = x })
			end
		elseif tipo == "pilha" then
			ok, x = Objetivos.pegarPilha(S.o, i, p)
			if ok then
				ctx.Jogadores.recarregar(plr, Config.LANTERNA.PILHA)
				aviso(plr, "pilha")
			end
		end
		if ok then
			if S.itens then S.itens.remover(tipo, i) end
			S.sujo = true
		elseif x == "longe" or x == "etapa" then
			if tipo == "pagina" and x == "etapa" then aviso(plr, "faltam_chaves") end
		end
		return ok, x
	end

	function S.portao(plr)
		if not Rodada.ativo(S.r, id(plr)) or not S.o or preso(plr) then return false end
		local p = pos(plr)
		if p and (p - Vector3.new(Mapa.PORTAO.x, p.Y, Mapa.PORTAO.z)).Magnitude > 14 then return false end
		local ok, motivo = Objetivos.abrirPortao(S.o)
		if not ok then
			aviso(plr, motivo == "faltam_chaves" and "faltam_chaves" or "longe")
			return false
		end
		if ctx.cons and ctx.cons.portao then ctx.cons.portao.abrir(true) end
		ctx.Jogadores.ruido(Vector3.new(Mapa.PORTAO.x, 2, Mapa.PORTAO.z), 120, "portao", 1.5)
		todos({ tipo = "objetivo", texto = Objetivos.texto(S.o), quem = plr.Name, item = "portao" })
		todos({ tipo = "aviso", chave = "portao", texto = Textos.AVISOS.portao })
		S.sujo = true
		return true
	end

	function S.iniciar(ids)
		local agora = ctx.agora()
		if S.pegada then S.pegada.cancelar() end
		local sorteio = Mapa.sortear(ctx.rng, Config.OBJETIVOS.CHAVES, Config.OBJETIVOS.PAGINAS, Config.OBJETIVOS.PILHAS)
		S.o = Objetivos.novo(sorteio, Config.OBJETIVOS)
		if S.itens then S.itens.destruir() end
		S.itens = ctx.Itens.criar(ctx.raiz, sorteio, ctx.Modelos, function(tipo, i, plr)
			local ok, err = pcall(S.item, tipo, i, plr)
			if not ok then warn("[Partida] item: " .. tostring(err)) end
		end)
		ctx.Portas.reiniciar(ctx.rng)
		if ctx.cons and ctx.cons.portao then ctx.cons.portao.abrir(false) end
		if ctx.Vila then ctx.Vila.apagar(false) end
		ctx.Sombra.reiniciar(Vector3.new(0, 0, -60))
		for _, uid in ipairs(ids) do
			local plr = ctx.porId(uid)
			if plr then
				ctx.Jogadores.reiniciar(plr)
				if S.pegada then S.pegada.restaurar(plr) end
				ctx.Jogadores.grupo(plr, "Rodada")
				marcar(plr)
			end
		end
		if ctx.Medo then ctx.Medo.iniciar() end
		todos({ tipo = "inicio", texto = Objetivos.texto(S.o) })
		S.sujo = true
		S.inicioEm = agora
	end

	function S.fim(resultado)
		if S.pegada then S.pegada.cancelar() end
		if ctx.Medo then ctx.Medo.parar() end
		for plr in pairs(S.respirando) do S.respirando[plr] = nil end
		if resultado == "vitoria" then
			if ctx.cons and ctx.cons.igreja then ctx.Sombra.cena(ctx.cons.igreja.telhado * CFrame.Angles(0, 0, 0)) end
			ctx.agendar(2.5, function() if S.r.fase == "FIM" and ctx.Vila then ctx.Vila.apagar(true) end end)
		end
		todos({ tipo = "fim", resultado = resultado })
		S.sujo = true
	end

	function S.voltarSaguao()
		if S.pegada then S.pegada.cancelar() end
		ctx.Esconderijos.esvaziar()
		if S.itens then S.itens.destruir() S.itens = nil end
		S.o = nil
		if ctx.Vila then ctx.Vila.apagar(false) end
		if ctx.cons and ctx.cons.portao then ctx.cons.portao.abrir(false) end
		ctx.Sombra.reiniciar(Vector3.new(0, 0, -60))
		for i, plr in ipairs(ctx.jogadores()) do
			promptReanimar(plr, false)
			ctx.Jogadores.reiniciar(plr)
			if S.pegada then S.pegada.restaurar(plr) end
			ctx.Jogadores.grupo(plr, "Saguao")
			teleportar(plr, spawnSaguao(i))
			marcar(plr)
		end
		todos({ tipo = "saguao" })
		S.sujo = true
	end

	--- volta ao lobby (servidor público); falhou = aviso e o Rodada tenta de novo em VOLTA_REPETIR s
	function S.voltarLobby(plrs)
		local lista = {}
		for _, p in ipairs(plrs) do
			if p and not S.voltando[p] then
				S.voltando[p] = true
				table.insert(lista, p)
				enviar(p, { tipo = "viagem", lobby = true })
			end
		end
		if #lista == 0 or not ctx.viagem then return false end
		S.diagVolta.pedidos += 1
		local function ir()
			local ok = ctx.viagem.paraLobby(lista, { de = "partida", v = 1 })
			for _, p in ipairs(lista) do
				S.voltando[p] = nil
				if not ok then
					enviar(p, { tipo = "viagem_falhou", texto = Textos.LOBBY.avisos.volta_falhou })
				end
			end
			if ok then S.diagVolta.ok = S.diagVolta.ok + 1 else S.diagVolta.falhas = S.diagVolta.falhas + 1 end
		end
		S.spawn(ir)
		return true
	end

	function S.entrar(plr)
		if S.r.auto then
			-- quem a sala mandou (dados da viagem, validados); mais de MAX = excesso volta ao lobby
			if real(plr) then
				local ok, jd = pcall(function() return plr:GetJoinData() end)
				local d = ok and jd and Salas.lerDados(jd.TeleportData, Config.SALAS.MAX)
				if d then Rodada.esperar(S.r, d.jogadores) end
			elseif plr.dados then
				local d = Salas.lerDados(plr.dados, Config.SALAS.MAX)
				if d then Rodada.esperar(S.r, d.jogadores) end
			end
			if #S.r.ordem >= Config.SALAS.MAX and not table.find(S.r.esperados, id(plr)) then
				S.diagVolta.extras += 1
				S.voltarLobby({ plr })
				return false
			end
		end
		local st = Rodada.entrarDuranteRodada(S.r, id(plr))
		ctx.Jogadores.entrar(plr)
		if st == "vivo" then
			-- esperado que carregou devagar: entra direto na rodada
			ctx.Jogadores.reiniciar(plr)
			ctx.Jogadores.grupo(plr, "Rodada")
		end
		marcar(plr)
		if S.estado(plr) == "espera" then aviso(plr, "espera") end
		return true
	end
	function S.sair(plr)
		if preso(plr) then S.pegada.cancelar() end
		local e = ctx.Esconderijos.de(plr)
		if e then ctx.Esconderijos.sair(e, plr) end
		S.respirando[plr] = nil
		promptReanimar(plr, false)
		Rodada.sair(S.r, id(plr))
		ctx.Jogadores.sair(plr)
		S.limite[plr] = nil
		S.voltando[plr] = nil
		S.sujo = true
	end
	--- personagem (re)nasceu
	function S.personagem(plr)
		local est = S.estado(plr)
		local naRodada = est == "vivo" or est == "caido" or est == "escondido"
		ctx.Jogadores.prepararPersonagem(plr, naRodada and "Rodada" or "Saguao")
		if est == "escondido" then
			Rodada.sairEsconderijo(S.r, id(plr))
			marcar(plr)
		end
	end

	--- pedido do cliente (remoto Acao): tipo, faixa e frequência validados
	function S.acao(plr, acao, a)
		if type(acao) ~= "string" then return false end
		local agora = ctx.agora()
		local l = S.limite[plr] or { t = agora, n = 0 }
		if agora - l.t > 1 then l.t, l.n = agora, 0 end
		l.n += 1
		S.limite[plr] = l
		if l.n > 25 then return false end
		if acao == "olhar" then return ctx.Jogadores.olhar and ctx.Jogadores.olhar(plr, a) or false end -- NOITE-MEDO: câmera
		if acao == "medo_cfg" then
			-- NOITE-MEDO: "Intensidade do medo" (normal/alta) e "Reduzir sustos" (sem sustos nem flashes)
			if type(a) ~= "table" then return false end
			if real(plr) then
				plr:SetAttribute("MedoAlta", a.intensidade == "alta")
				plr:SetAttribute("ReduzirSustos", a.reduzir == true)
			else
				plr.alta, plr.reduzir = a.intensidade == "alta", a.reduzir == true
			end
			return true
		end
		if preso(plr) and acao ~= "resumo" then return false end -- controles travados na mão do Sombra
		if acao == "votar" then
			local ok = Rodada.votar(S.r, id(plr), a == true)
			S.sujo = true
			return ok
		elseif acao == "correr" then
			ctx.Jogadores.querCorrer(plr, a == true)
			return true
		elseif acao == "lanterna" then
			if S.estado(plr) ~= "vivo" and S.estado(plr) ~= "saguao" and S.estado(plr) ~= "espera" then return false end
			ctx.Jogadores.alternarLanterna(plr)
			return true
		elseif acao == "sair" then
			return S.sairEsconderijo(plr)
		elseif acao == "respirar" then
			if a ~= "ok" and a ~= "falhou" then return false end
			return S.respirou(plr, a)
		elseif acao == "resumo" then
			publicar()
			return true
		elseif acao == "voltar" then
			-- botão "Voltar ao lobby": só na partida reservada, no fim ou para quem já apagou/espera
			local st = S.estado(plr)
			if not S.r.auto or not (S.r.fase == "FIM" or st == "apagado" or st == "espera") then return false end
			return S.voltarLobby({ plr })
		end
		return false
	end

	--- 10 Hz
	function S.passo()
		local agora = ctx.agora()
		for _, ev in ipairs(Rodada.passo(S.r, agora, CR, CC)) do
			if ev.tipo == "comecar" then
				S.iniciar(ev.ids)
			elseif ev.tipo == "derrota" then
				S.fim("derrota")
			elseif ev.tipo == "voltar_lobby" then
				local plrs = {}
				for _, uid in ipairs(ev.ids) do
					local p = ctx.porId(uid)
					if p then table.insert(plrs, p) end
				end
				S.voltarLobby(plrs)
			elseif ev.tipo == "saguao" or ev.tipo == "vazio" then
				S.voltarSaguao()
			elseif ev.tipo == "apagou" then
				local plr = ctx.porId(ev.id)
				if plr then
					promptReanimar(plr, false)
					marcar(plr)
					enviar(plr, { tipo = "apagou" })
				end
			end
			S.sujo = true
		end
		-- respirações sem resposta: o jogador aguentou (a rede não pune)
		for plr, st in pairs(S.respirando) do
			if agora > st.ate then S.respirou(plr, "ok") end
		end
		-- fim do capítulo: alguém vivo chegou à escadaria da igreja com as páginas
		if S.r.fase == "JOGANDO" and S.o and S.o.etapa == "torre" then
			local f = Mapa.FIM
			for _, plr in ipairs(ctx.jogadores()) do
				local p = pos(plr)
				if p and Rodada.ativo(S.r, id(plr)) and not preso(plr) and (Vector3.new(p.X, 0, p.Z) - Vector3.new(f[1], 0, f[2])).Magnitude <= f[3] then
					Objetivos.chegarTorre(S.o)
					Rodada.vitoria(S.r, agora)
					S.fim("vitoria")
					break
				end
			end
		end
		for _, plr in ipairs(ctx.jogadores()) do
			if real(plr) and plr:GetAttribute("Estado") ~= S.estado(plr) then marcar(plr) end
		end
		if S.sujo or agora - S.ultimoEnvio > 1 then publicar() end
	end

	--- alvos para a percepção do Sombra
	function S.alvos()
		local t = {}
		local agora = ctx.agora()
		for _, plr in ipairs(ctx.jogadores()) do
			local j = S.r.jogadores[id(plr)]
			local info = ctx.Jogadores.info(plr)
			if j and info and (j.estado == "vivo" or j.estado == "escondido") and not preso(plr) then
				table.insert(t, { id = id(plr), plr = plr, olhar = info.olhar, pos = info.pos, lanterna = info.lanterna, correndo = info.correndo,
					escondido = j.esconderijo, ignorar = (j.protegidoAte or 0) > agora })
			end
		end
		return t
	end
	function S.alvoValido(uid) return Rodada.ativo(S.r, uid) end

	return S
end

return Partida
