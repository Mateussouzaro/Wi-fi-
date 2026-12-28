-- Partida: uma partida do começo ao fim (Story: FACELESS-SISTEMAS). Junta Rodada (quem está vivo), Roteiro (o capítulo), Monstro,
-- Esconderijos, Jogadores e Dados, e é o ÚNICO lugar que aceita pedidos dos clientes (remoto Acao): tipo, estado, distância e frequência
-- conferidos. Jogadores falsos (tabelas com UserId, Name e Character) funcionam igual: testes e smoke usam isso.
local Partida = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Rodada = require(Shared.Rodada)
local Capitulo = require(Shared.Capitulo)
local Progresso = require(Shared.Progresso)
local Salas = require(Shared.Salas)
local REGRAS = Salas.regras(Config, require(Shared.Capitulos))
local IA = require(Shared.MonstroIA)
local Prompts = require(script.Parent.Prompts)

--- ctx = { remotos, agora, rng, spawn, agendar(s, fn), modo ("PARTIDA" | "DEV"), viagem, Jogadores, Monstro, Esconderijos, Dados, jogadores(),
---   porId(uid), roteiro(ctxR) -> Roteiro, aoComecar(), aoAcabar(), tem(plr, item) e oferta(plr) (loja; nil = sem loja) }
function Partida.criar(ctx)
	local S = { r = Rodada.nova(ctx.agora(), Config.RODADA), dif = Config.DIFICULDADE_PADRAO, respirando = {}, limite = {}, voltando = {}, prompts = {}, docs = {}, sujo = true, ultimoEnvio = -1,
		diag = { pedidos = 0, recusados = 0, extras = 0, voltas = 0, voltaFalhou = 0 } }
	local AU, CC = Config.MONSTRO.AUDICAO, Config.CAIDO
	if ctx.modo == "DEV" then S.r.prazo = ctx.agora() + 3 end

	local function id(plr) return plr.UserId end
	local function real(plr) return typeof(plr) == "Instance" end
	local function hrp(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
	local function pos(plr)
		local h = hrp(plr)
		return h and h.Position
	end
	function S.enviar(plr, ev) if real(plr) and ctx.remotos then ctx.remotos.Evento:FireClient(plr, ev) elseif not real(plr) and plr.recebe then plr.recebe(ev) end end
	function S.todos(ev)
		if ctx.remotos then ctx.remotos.Evento:FireAllClients(ev) end
		for _, p in ipairs(ctx.jogadores()) do if not real(p) and p.recebe then p.recebe(ev) end end
	end
	function S.aviso(plr, chave) S.enviar(plr, { tipo = "aviso", chave = chave }) end
	function S.estado(plr) return Rodada.estado(S.r, id(plr)) end
	local function tem(plr, item) return ctx.tem ~= nil and ctx.tem(plr, item) end
	local function vivo(plr) return S.r.fase == "JOGANDO" and S.estado(plr) == "vivo" end
	local function emJogo(plr) return S.r.fase == "JOGANDO" and Rodada.EM_JOGO[S.estado(plr)] == true end
	S.emJogo = emJogo
	local function marcar(plr)
		local j = S.r.jogadores[id(plr)]
		if real(plr) then
			plr:SetAttribute("Estado", S.estado(plr))
			plr:SetAttribute("Vida", j and math.floor(j.vida + 0.5) or 0)
			plr:SetAttribute("CaidoAte", j and j.ate or nil)
		end
		S.sujo = true
	end

	S.roteiro = ctx.roteiro({ evento = S.todos, enviar = S.enviar, aviso = S.aviso, estado = S.estado, vivo = vivo, emJogo = emJogo, pos = pos, mudou = function() S.sujo = true end,
		aoFugir = function(plr) S.fugiu(plr) end,
		aoDocumento = function(plr, doc)
			S.docs[id(plr)] = S.docs[id(plr)] or {}
			S.docs[id(plr)][doc] = true
			ctx.Dados.mudar(plr, function(x) x.docs[doc] = true end)
		end })

	--- resumo para todos os clientes
	function S.resumo() return { rodada = Rodada.resumo(S.r), capitulo = S.roteiro.resumo(), dif = S.dif, agora = ctx.agora() } end
	local function publicar()
		S.sujo, S.ultimoEnvio = false, ctx.agora()
		if ctx.remotos then ctx.remotos.Estado:FireAllClients(S.resumo()) end
	end

	-- caído: os colegas veem um botão para levantar
	local function promptReviver(plr, sim)
		if S.prompts[plr] then S.prompts[plr]:Destroy() end
		S.prompts[plr] = nil
		local h = hrp(plr)
		if sim and h then
			S.prompts[plr] = Prompts.criar(h, { acao = "reviver", objeto = "colega", nome = plr.Name, segurar = CC.SEGURAR, dist = CC.DIST, fn = function(por) S.reviver(plr, por) end })
		end
	end
	local function soltarEsconderijo(plr, cf)
		local e = ctx.Esconderijos.de(plr)
		if not e then return nil end
		ctx.Esconderijos.portas(e, 1, 0.35)
		ctx.Jogadores.liberar(plr, 2)
		ctx.Esconderijos.sair(e, plr, cf)
		S.enviar(plr, { tipo = "esconder" })
		return e
	end

	--- golpe do monstro -> "ferido" | "caido" | nil
	function S.ferir(plr, dano)
		local de = ctx.Monstro.pos
		local r = Rodada.ferir(S.r, id(plr), dano or Config.DIFICULDADES[S.dif].dano, ctx.agora(), CC)
		if not r then return nil end
		soltarEsconderijo(plr) -- quem apanha nunca continua dentro do móvel
		S.enviar(plr, { tipo = "ferido", caiu = r == "caido", de = de })
		if r == "caido" then
			ctx.Jogadores.ligar(plr, false)
			S.roteiro.soltar(plr)
			if #S.r.ordem > 1 then promptReviver(plr, true) end
			S.todos({ tipo = "caiu", id = id(plr), nome = plr.Name })
		end
		marcar(plr)
		return r
	end
	function S.reviver(plr, por)
		local a, b = pos(plr), pos(por)
		if not Rodada.reviver(S.r, id(plr), id(por), ctx.agora(), CC, a and b and (a - b).Magnitude or nil) then return false end
		promptReviver(plr, false)
		if b then ctx.Jogadores.ruido(b, AU.REVIVER, "reviver") end
		S.todos({ tipo = "levantou", id = id(plr), nome = plr.Name, por = por.Name })
		marcar(plr)
		return true
	end

	-- renascimentos da loja (Modules/Loja confere e gasta)
	function S.podeRenascer(plr) return Rodada.podeRenascer(S.r, id(plr)) end
	--- levanta quem caiu ou traz de volta quem tinha ficado para trás -> bool
	function S.renascer(plr)
		local antes = S.estado(plr)
		if not Rodada.renascer(S.r, id(plr), ctx.agora(), CC) then return false end
		promptReviver(plr, false)
		local h = hrp(plr)
		if h and antes == "morto" then -- só assistia: o corpo estava preso onde caiu (ou guardado fora do mapa)
			ctx.Jogadores.liberar(plr, 3)
			if h.Position.Y < Config.JOGADOR.FUNDO then plr.Character:PivotTo(CFrame.new(ctx.Jogadores.firme(plr))) end
			h.Anchored = false
		end
		if real(plr) then plr.ReplicationFocus = nil end
		S.todos({ tipo = "levantou", id = id(plr), nome = plr.Name, renasceu = true })
		marcar(plr)
		return true
	end
	--- abriu a janela de compra: os 45 s de caído e a última chance esperam por ela, uma vez por queda
	function S.esperarCompra(plr)
		if not Rodada.esperarCompra(S.r, id(plr), ctx.agora(), CC) then return false end
		marcar(plr)
		return true
	end
	function S.cancelarCompra(plr) return Rodada.cancelarCompra(S.r, id(plr)) end
	function S.desistir(plr) return Rodada.desistir(S.r, id(plr)) end

	-- esconderijos e respiração -----------------------------------------------------------------------------------------------
	function S.esconder(plr, spotId)
		local e, p = ctx.Esconderijos.porId[spotId], pos(plr)
		if not e or not p or (e.entrada + Vector3.new(0, 3, 0) - p).Magnitude > 9 then return false, "longe" end
		if e.desligado then return false, "estado" end
		if e.ocupante or e.revistando then
			S.aviso(plr, "ocupado")
			return false, "ocupado"
		end
		if not Rodada.esconder(S.r, id(plr), spotId) then return false, "estado" end
		S.roteiro.soltar(plr)
		ctx.Jogadores.liberar(plr, 2)
		ctx.Esconderijos.entrar(e, plr)
		ctx.Esconderijos.portas(e, 1, 0.25)
		ctx.agendar(0.45, function() if e.ocupante and not e.revistando then ctx.Esconderijos.portas(e, 0, 0.35) end end)
		IA.usou(ctx.Monstro.ia, spotId) -- ele lembra quais já foram usados
		ctx.Jogadores.ligar(plr, false)
		ctx.Jogadores.ruido(e.entrada, AU.ESCONDERIJO, "esconderijo")
		marcar(plr)
		S.enviar(plr, { tipo = "esconder", spot = spotId, movel = e.tipo })
		S.todos({ tipo = "som3d", som = e.som, pos = e.corpo, alcance = 30 })
		return true
	end
	function S.sairEsconderijo(plr)
		if S.respirando[plr] or S.estado(plr) ~= "escondido" then return false end
		local e = soltarEsconderijo(plr)
		if not e then return false end
		ctx.agendar(0.7, function() if not e.ocupante and not e.revistando then ctx.Esconderijos.portas(e, 0, 0.5) end end)
		Rodada.sairEsconderijo(S.r, id(plr))
		ctx.Jogadores.ruido(e.entrada, AU.ESCONDERIJO, "esconderijo")
		S.todos({ tipo = "som3d", som = e.som, pos = e.corpo, alcance = 30 })
		marcar(plr)
		return true
	end
	--- quem está no guarda-roupa do porão empurra o fundo e sai do outro lado, no laboratório
	function S.empurrarFundo(plr)
		local e = S.estado(plr) == "escondido" and ctx.Esconderijos.de(plr)
		if not e or not e.fundo or e.revistando or S.respirando[plr] then return false end
		local cf = S.roteiro.segredos.abrirFundo(e, plr)
		if not cf then return false end
		soltarEsconderijo(plr, cf)
		Rodada.sairEsconderijo(S.r, id(plr))
		marcar(plr)
		return true
	end
	--- ele revista um esconderijo: vazio; viu entrar = arranca para fora; senão, quem está dentro precisa prender a respiração
	function S.checar(spotId, viu, devolver)
		local e, R = ctx.Esconderijos.porId[spotId], Config.RESPIRAR
		local plr = e and e.ocupante
		if e then e.revistando = true end
		local function fim(resultado)
			if e then
				e.revistando = false
				ctx.agendar(0.6, function() if not e.ocupante then ctx.Esconderijos.portas(e, 0, 0.8) end end)
			end
			devolver(resultado)
		end
		if not plr then
			ctx.agendar(0.5, function() if e and not e.ocupante then ctx.Esconderijos.portas(e, 1, 0.5) end end)
			if e then S.todos({ tipo = "som3d", som = e.somAbre, pos = e.corpo, alcance = 44 }) end
			ctx.agendar(R.VAZIO, function() fim("vazio") end)
			return
		end
		local agora = ctx.agora()
		local dur = R.DURACAO[1] + (R.DURACAO[2] - R.DURACAO[1]) * ctx.rng()
		S.respirando[plr] = { de = agora + (viu and 0.9 or R.AVISO), ate = agora + (viu and 0.9 or R.AVISO + dur), falha = 0, viu = viu == true, fim = fim }
		S.enviar(plr, { tipo = "respirar", viu = viu == true, aviso = R.AVISO, dur = dur })
	end
	local function respirar(dt, agora)
		for plr, st in pairs(table.clone(S.respirando)) do
			if S.estado(plr) ~= "escondido" then
				S.respirando[plr] = nil
				st.fim("vazio")
			elseif agora >= st.de then
				if not ctx.Jogadores.prendendo(plr) then st.falha = st.falha + dt end
				if (st.viu and agora >= st.ate) or st.falha > Config.RESPIRAR.FOLGA then
					S.respirando[plr] = nil
					soltarEsconderijo(plr)
					Rodada.sairEsconderijo(S.r, id(plr))
					marcar(plr)
					S.enviar(plr, { tipo = "achou" })
					S.ferir(plr)
					st.fim("pegou")
				elseif agora >= st.ate then
					S.respirando[plr] = nil
					S.enviar(plr, { tipo = "respirar_fim" })
					st.fim("escapou")
				end
			end
		end
	end

	-- começo e fim ------------------------------------------------------------------------------------------------------------
	--- dificuldade da partida (a sala do lobby escolheu)
	function S.definirDificuldade(nome)
		if not Config.DIFICULDADES[nome] then return false end
		S.dif = nome
		return true
	end
	local function comecar(n)
		local dif = Config.DIFICULDADES[S.dif]
		ctx.Monstro.reiniciar()
		ctx.Monstro.dificuldade(dif)
		ctx.Jogadores.gasto = dif.bateria
		S.docs = {}
		S.roteiro.montar(n, dif)
		for _, plr in ipairs(ctx.jogadores()) do
			if S.r.jogadores[id(plr)] then
				ctx.Jogadores.reiniciar(plr)
				marcar(plr)
			end
		end
		S.todos({ tipo = "intro", n = n, s = Config.RODADA.INTRO })
	end
	function S.fugiu(plr)
		local ok, primeiro = Rodada.fugir(S.r, id(plr), ctx.agora(), Config.CAPITULO.FUGA_S)
		if not ok then return false end
		ctx.Jogadores.ligar(plr, false)
		local h = hrp(plr)
		if h then h.Anchored = true end
		S.enviar(plr, { tipo = "fugiu" })
		S.todos({ tipo = "alguem_fugiu", nome = plr.Name, id = id(plr), primeiro = primeiro, s = Config.CAPITULO.FUGA_S })
		marcar(plr)
		return true
	end
	local function fim(resultado)
		local agora = ctx.agora()
		for plr in pairs(S.respirando) do S.respirando[plr] = nil end
		local cap, tempo = S.roteiro.cap, S.r.inicio and agora - S.r.inicio or 0
		local objetivos = cap and #cap.historico or 0
		ctx.Monstro.ocultar()
		S.roteiro.encerrar()
		for _, plr in ipairs(ctx.jogadores()) do
			local j = S.r.jogadores[id(plr)]
			if j then
				promptReviver(plr, false)
				local docs = 0
				for _ in pairs(S.docs[id(plr)] or {}) do docs = docs + 1 end
				local fugiu = j.estado == "fugiu"
				local total, linhas = Progresso.recompensa({ fugiu = fugiu, objetivos = objetivos, docs = docs, imitacao = cap ~= nil and cap.descobriu == true, lab = (S.docs[id(plr)] or {}).doc_lab == true, tempo = tempo, quedas = j.quedas, mult = Config.DIFICULDADES[S.dif].recompensa, vip = tem(plr, "vip") and Config.LOJA.VIP.FICHAS or 1 }, Config.RECOMPENSA)
				ctx.Dados.mudar(plr, function(x)
					x.fichas, x.partidas = x.fichas + total, x.partidas + 1
					if fugiu then
						x.fugas = x.fugas + 1
						x.tempos[S.dif] = math.min(x.tempos[S.dif] or math.huge, tempo)
					end
				end)
				S.enviar(plr, { tipo = "fim", resultado = resultado, fugiu = fugiu, total = total, linhas = linhas, tempo = math.floor(tempo), n = S.r.n, fugiram = S.r.fugiram })
				ctx.spawn(function() ctx.Dados.salvar(plr) end)
				marcar(plr)
			end
		end
		S.todos({ tipo = "acabou", resultado = resultado })
	end

	--- volta ao lobby (servidor público). Falhou = aviso; Rodada tenta de novo
	function S.voltarLobby(plrs)
		local lista = {}
		for _, p in ipairs(plrs) do
			if p and not S.voltando[p] then
				S.voltando[p] = true
				table.insert(lista, p)
				S.enviar(p, { tipo = "viagem", lobby = true })
			end
		end
		if #lista == 0 then return false end
		S.diag.voltas = S.diag.voltas + 1
		ctx.spawn(function()
			for _, p in ipairs(lista) do pcall(ctx.Dados.salvar, p) end
			local ok = ctx.viagem.paraLobby(lista, { de = "partida", v = 1 })
			for _, p in ipairs(lista) do
				S.voltando[p] = nil
				if not ok then S.enviar(p, { tipo = "viagem_falhou" }) end
			end
			if not ok then S.diag.voltaFalhou = S.diag.voltaFalhou + 1 end
		end)
		return true
	end

	--- o Roblox desistiu de levar este jogador de volta ao lobby: ele tenta de novo pelo botão ou no próximo prazo
	function S.viagemFalhou(plr)
		S.voltando[plr] = nil
		S.diag.voltaFalhou = S.diag.voltaFalhou + 1
		S.enviar(plr, { tipo = "viagem_falhou" })
	end

	--- partida nova com quem está no servidor (só no modo DEV: na partida de verdade todos voltam ao lobby)
	function S.recomecar()
		ctx.Monstro.ocultar()
		S.roteiro.encerrar()
		for _, plr in ipairs(ctx.jogadores()) do
			local e = ctx.Esconderijos.de(plr)
			if e then ctx.Esconderijos.sair(e, plr) end
			promptReviver(plr, false)
		end
		S.r, S.respirando = Rodada.nova(ctx.agora(), Config.RODADA), {}
		S.r.prazo = ctx.agora() + 3
		for _, plr in ipairs(ctx.jogadores()) do
			Rodada.entrar(S.r, id(plr), Config.JOGADOR)
			if real(plr) then ctx.spawn(function() plr:LoadCharacter() end) end
			marcar(plr)
		end
	end

	-- entrada e saída ---------------------------------------------------------------------------------------------------------
	function S.entrar(plr)
		if ctx.modo == "PARTIDA" then
			local dados
			if real(plr) then
				local ok, jd = pcall(function() return plr:GetJoinData() end)
				dados = ok and jd and jd.TeleportData or nil
			else
				dados = plr.dados
			end
			local d = Salas.lerDados(dados, Config.SALAS.MAX, REGRAS)
			if d and #S.r.esperados == 0 then
				Rodada.esperar(S.r, d.jogadores)
				S.definirDificuldade(d.dif)
			end
			if #S.r.ordem >= Config.RODADA.MAX and not table.find(S.r.esperados, id(plr)) then
				S.diag.extras = S.diag.extras + 1
				S.voltarLobby({ plr })
				return false
			end
		end
		Rodada.entrar(S.r, id(plr), Config.JOGADOR)
		ctx.Jogadores.entrar(plr)
		ctx.spawn(function()
			ctx.Dados.carregar(plr)
			S.enviar(plr, { tipo = "config", config = ctx.Dados.de(plr).config })
		end)
		marcar(plr)
		return true
	end
	function S.sair(plr)
		local p = pos(plr)
		if Rodada.EM_JOGO[S.estado(plr)] then S.roteiro.largar(plr, p) end
		local e = ctx.Esconderijos.de(plr)
		if e then ctx.Esconderijos.sair(e, plr) end
		promptReviver(plr, false)
		Rodada.sair(S.r, id(plr))
		ctx.Jogadores.sair(plr)
		S.limite[plr], S.voltando[plr] = nil, nil
		ctx.spawn(function() ctx.Dados.sair(plr) end)
		S.sujo = true
	end
	--- personagem (re)nasceu; no meio da partida, é quem usou "Redefinir personagem" no menu do Roblox
	function S.personagem(plr)
		ctx.Jogadores.preparar(plr)
		local st = S.estado(plr)
		if st == "escondido" then
			local e = ctx.Esconderijos.de(plr)
			if e then ctx.Esconderijos.sair(e, plr) end
			Rodada.sairEsconderijo(S.r, id(plr))
		elseif st == "caido" then
			if #S.r.ordem > 1 then promptReviver(plr, true) end -- o botão de levantar foi embora com o corpo antigo
		elseif st == "morto" or st == "fugiu" then -- só assiste: o corpo novo não fica de pé no saguão
			local h = hrp(plr)
			if h then
				h.Anchored = true
				plr.Character:PivotTo(CFrame.new(0, Config.JOGADOR.FORA_Y, 0))
			end
		end
		marcar(plr)
	end

	-- pedidos dos clientes ----------------------------------------------------------------------------------------------------
	local ACOES = {
		correr = function(plr, v) ctx.Jogadores.correr(plr, v == true) return true end,
		agachar = function(plr, v) ctx.Jogadores.agachar(plr, v == true) return true end,
		lanterna = function(plr)
			local st = S.estado(plr)
			if st ~= "vivo" and st ~= "espera" then return false end
			ctx.Jogadores.alternar(plr)
			return true
		end,
		recarregar = function(plr)
			if not emJogo(plr) then return false end
			local ok, motivo = ctx.Jogadores.recarregar(plr)
			S.aviso(plr, ok and "recarregou" or motivo)
			return ok
		end,
		sair = function(plr) return S.sairEsconderijo(plr) end,
		fundo = function(plr) return S.empurrarFundo(plr) end,
		ar = function(plr, v) ctx.Jogadores.segurarAr(plr, v == true) return true end,
		voz = function(plr, v) return emJogo(plr) and ctx.Jogadores.falar(plr, v) end,
		codigo = function(plr, v)
			if type(v) ~= "table" or #v ~= Config.CAPITULO.CODIGO then return false end
			local t = {}
			for i = 1, Config.CAPITULO.CODIGO do
				if type(v[i]) ~= "number" or v[i] ~= math.floor(v[i]) or v[i] < 0 or v[i] > 9 then return false end
				t[i] = v[i]
			end
			return S.roteiro.digitar(plr, t)
		end,
		soltar = function(plr) return S.roteiro.soltar(plr) end,
		config = function(plr, v) return ctx.Dados.configurar(plr, v) end,
		espectar = function(plr, v) -- quem assiste recebe o mapa em volta de quem é assistido
			local st, alvo = S.estado(plr), type(v) == "number" and ctx.porId(v) or nil
			if (st ~= "morto" and st ~= "fugiu") or not alvo or not hrp(alvo) or not real(plr) then return false end
			plr.ReplicationFocus = hrp(alvo)
			return true
		end,
		estado = function() S.sujo = true return true end,
		voltar = function(plr)
			local st = S.estado(plr)
			if ctx.modo ~= "PARTIDA" or not (S.r.fase == "FIM" or st == "morto" or st == "fugiu") then return false end
			return S.voltarLobby({ plr })
		end,
	}
	--- pedido do cliente (remoto Acao) -> aceito?
	function S.acao(plr, nome, v)
		S.diag.pedidos = S.diag.pedidos + 1
		if type(nome) ~= "string" or not ACOES[nome] or not S.r.jogadores[id(plr)] then S.diag.recusados = S.diag.recusados + 1 return false end
		local agora = ctx.agora()
		local l = S.limite[plr] or { t = agora, n = 0 }
		if agora - l.t > 1 then l.t, l.n = agora, 0 end
		l.n = l.n + 1
		S.limite[plr] = l
		if l.n > Config.INTERAGIR.LIMITE then S.diag.recusados = S.diag.recusados + 1 return false end
		return ACOES[nome](plr, v) == true
	end

	--- alvos para a percepção do monstro e para o diretor
	function S.alvos()
		local t, agora = {}, ctx.agora()
		if S.r.fase ~= "JOGANDO" then return t end
		for _, plr in ipairs(ctx.jogadores()) do
			local j = S.r.jogadores[id(plr)]
			if j and (j.estado == "vivo" or j.estado == "escondido") then
				local i = ctx.Jogadores.info(plr)
				if i then
					i.id, i.plr, i.escondido, i.ignorar = id(plr), plr, j.esconderijo, (j.protegidoAte or 0) > agora
					table.insert(t, i)
				end
			end
		end
		return t
	end
	function S.alvoValido(uid) return Rodada.ativo(S.r, uid) end
	function S.progresso() return S.roteiro.cap and Capitulo.progresso(S.roteiro.cap) or 0 end

	--- 10 Hz
	function S.passo(dt)
		local agora = ctx.agora()
		if S.r.fase == "JOGANDO" then
			for _, plr in ipairs(ctx.jogadores()) do Rodada.loja(S.r, id(plr), tem(plr, "renascer"), ctx.oferta ~= nil and ctx.oferta(plr)) end
		end
		for _, ev in ipairs(Rodada.passo(S.r, agora, dt, Config)) do
			if ev.tipo == "intro" then
				comecar(ev.n)
			elseif ev.tipo == "comecar" then
				if ctx.aoComecar then ctx.aoComecar() end
				S.todos({ tipo = "comecou" })
			elseif ev.tipo == "fim" then
				if ctx.aoAcabar then ctx.aoAcabar() end
				fim(ev.resultado)
			elseif ev.tipo == "voltar_lobby" and ctx.modo == "DEV" then
				S.recomecar()
				break
			elseif ev.tipo == "voltar_lobby" then
				local plrs = {}
				for _, uid in ipairs(ev.ids) do table.insert(plrs, ctx.porId(uid)) end
				S.voltarLobby(plrs)
			elseif ev.tipo == "morreu" or ev.tipo == "levantou_sozinho" then
				local plr = ctx.porId(ev.id)
				if plr then
					promptReviver(plr, false)
					if ev.tipo == "morreu" then
						S.roteiro.largar(plr, pos(plr))
						if hrp(plr) then hrp(plr).Anchored = true end
						S.todos({ tipo = "morreu", id = ev.id, nome = plr.Name })
					else
						S.enviar(plr, { tipo = "levantou", id = ev.id, sozinho = true, infinito = ev.infinito })
					end
				end
			end
			S.sujo = true
		end
		if S.r.fase == "JOGANDO" then
			respirar(dt, agora)
			S.roteiro.passo(dt)
		end
		for _, plr in ipairs(ctx.jogadores()) do
			local j = S.r.jogadores[id(plr)]
			if j and real(plr) and (plr:GetAttribute("Estado") ~= j.estado or plr:GetAttribute("Vida") ~= math.floor(j.vida + 0.5)) then marcar(plr) end
		end
		local marca = Rodada.marca(S.r)
		if marca ~= S.marca then S.marca, S.sujo = marca, true end
		if (S.sujo and agora - S.ultimoEnvio >= 0.2) or agora - S.ultimoEnvio > 2 then publicar() end
	end
	return S
end

return Partida
