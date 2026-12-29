-- Boot: sobe o servidor um passo por vez, cada um protegido por xpcall (o primeiro erro não derruba o resto e fica em Diagnostico)
-- (Story: FACELESS-SISTEMAS). Servidor público = LOBBY (Modules/Lobby); reservado = PARTIDA; DEV = partida sem viagem (testes, smoke, Studio).
-- Laço: portas e corpo do monstro a cada quadro; IA, jogadores, partida, assombro e gravação a 10 Hz. Nunca escreve Lighting.Technology.
local Boot = {}
local atual = nil

--- opts (testes e smoke) = { teste, modo, viagem, loja (DataStore), spawn, agendar, esperar, sincrono, caminho(a, b), semMarcas, semVida } -> alça
function Boot.iniciar(opts)
	opts = opts or {}
	if atual then return atual end
	local RS, SS, Players = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), game:GetService("Players")
	local Shared, Mods = RS:WaitForChild("Shared"), SS:WaitForChild("Modules")
	local modo = opts.modo or (opts.teste and "DEV") or require(Shared.Modo).detectar({ privado = game.PrivateServerId, dono = game.PrivateServerOwnerId, forcado = SS:GetAttribute("ModoDev") })
	workspace:SetAttribute("Modo", modo)
	local diag = { modo = modo, passos = {}, erros = {}, autoRun = not opts.teste }
	local H = { diagnostico = diag, modo = modo }
	atual = H

	local function passo(nome, fn)
		local ok, err = xpcall(fn, debug.traceback)
		table.insert(diag.passos, nome .. (ok and ": ok" or ": ERRO"))
		if not ok then
			table.insert(diag.erros, nome .. ": " .. tostring(err))
			warn("[Boot] " .. nome .. ": " .. tostring(err))
		end
		return ok
	end
	local avisou = {}
	local function seguro(nome, fn, ...) -- laços: avisa uma vez, continua sempre
		local ok, err = pcall(fn, ...)
		if not ok and not avisou[nome] then
			avisou[nome] = true
			table.insert(diag.erros, "laco/" .. nome .. ": " .. tostring(err))
			warn("[Boot] laco/" .. nome .. ": " .. tostring(err))
		end
	end

	local rnd = Random.new(os.time() % 1000003)
	local ctx = { modo = modo, opts = opts, falsos = {}, produtos = opts.produtos or require(Shared.Ids).produtos, mercado = opts.mercado, spawn = opts.spawn or task.spawn, agendar = opts.agendar or task.delay, esperar = opts.esperar or function() task.wait() end,
		agora = function() return workspace:GetServerTimeNow() end, rng = opts.rng or function() return rnd:NextNumber() end, Config = require(Shared.Config), passo = passo, seguro = seguro }
	H.ctx = ctx
	--- jogadores de verdade + os falsos dos testes
	function ctx.jogadores()
		local t = Players:GetPlayers()
		for _, f in ipairs(ctx.falsos) do table.insert(t, f) end
		return t
	end
	function ctx.porId(uid)
		for _, p in ipairs(ctx.jogadores()) do if p.UserId == uid then return p end end
		return nil
	end

	--- item da loja: esta pessoa tem?
	function ctx.tem(plr, item) return ctx.loja ~= nil and ctx.loja.tem(plr, item) end
	function ctx.itens(plr) return ctx.loja and ctx.loja.texto(plr) or "" end
	--- a roupa que a pessoa escolheu, no corpo dela; figura = uma cópia dela (reflexo, imitação), vestida igual -> vestiu?
	function ctx.vestir(plr, figura, denovo)
		local ch, pele = figura or plr.Character, ctx.loja and ctx.loja.pele(plr) or "propria"
		if not ch or (figura and pele == "propria") then return false end
		return require(Mods.Uniformes).vestir(ch, pele, pele ~= "propria" and require(Mods.Modelos).molde("uni_" .. pele) or nil, { figura = figura ~= nil, denovo = denovo })
	end

	--- ponto de nascer de uma planta, na altura do corpo
	function ctx.nascer(planta) return Vector3.new(require(Shared.Planta).ponto(planta.dados.NASCER[1])) + Vector3.new(0, 3, 0) end

	local function soltar() -- o nascimento volta a ser automático e quem já esperava nasce agora
		if Players.CharacterAutoLoads then return end
		Players.CharacterAutoLoads = true
		for _, plr in ipairs(Players:GetPlayers()) do ctx.spawn(function() plr:LoadCharacter() end) end -- mesmo com corpo: pode ter caído no vazio antes
	end
	if not opts.teste then
		Players.CharacterAutoLoads = false -- ninguém nasce antes de haver piso (o passo "nascer" solta)
		ctx.agendar(ctx.Config.JOGADOR.NASCER_MAX, soltar) -- a montagem parou no meio: melhor nascer num hotel incompleto do que nunca
	end
	passo("remotos", function() ctx.remotos = require(Shared.Remotes).criar(RS) end)
	passo("ambiente", function() require(Mods.Ambiente).aplicar(game:GetService("Lighting"), modo) end)
	passo("dados", function()
		local loja = opts.loja
		if not loja and not opts.teste then
			local ok, l = pcall(function() return game:GetService("DataStoreService"):GetDataStore(ctx.Config.DADOS.LOJA) end)
			loja = ok and l or nil
			if not ok then warn("[Boot] DataStore indisponível: " .. tostring(l)) end
		end
		ctx["Dados"] = require(Mods.Dados).criar({ loja = loja, spawn = ctx.spawn, aoMudar = function(plr, d) if ctx.loja then ctx.loja.dados(plr, d) end end, esperar = opts.esperar and function(s) opts.esperar(s) return s end or nil })
		if not opts.teste then game:BindToClose(function() ctx.Dados.fechar() end) end
	end)
	passo("viagem", function() ctx.viagem = opts.viagem or require(Mods.Viagem).criar({ tentativas = ctx.Config.SALAS.TENTATIVAS, espera = ctx.Config.SALAS.ESPERA_TENTATIVA }) end)

	--- liga entrada, personagem, saída e pedidos ao dono do modo: S = { entrar(plr), personagem(plr), sair(plr), acao(plr, nome, v) }
	function ctx.ligarJogadores(S)
		local function chamar(nome, fn, ...)
			local ok, err = pcall(fn, ...)
			if not ok then
				warn("[Boot] " .. nome .. ": " .. tostring(err))
				if not avisou[nome] then
					avisou[nome] = true
					table.insert(diag.erros, nome .. ": " .. tostring(err))
				end
			end
		end
		local function entrou(plr)
			chamar("entrar", S.entrar, plr)
			chamar("admin", ctx.admin.entrar, plr)
			chamar("passes", ctx.passes.entrar, plr)
			chamar("loja", ctx.loja.refazer, plr)
			plr.CharacterAdded:Connect(function()
				task.wait(0.2) -- as partes do corpo chegam logo depois do sinal
				chamar("personagem", S.personagem, plr)
				chamar("roupa", ctx.vestir, plr, nil, true)
			end)
			plr.CharacterAppearanceLoaded:Connect(function() chamar("roupa", ctx.vestir, plr, nil, true) end) -- a aparência acabou de chegar: mede de novo
			if plr.Character then
				chamar("personagem", S.personagem, plr)
				chamar("roupa", ctx.vestir, plr, nil, true)
			end
		end
		ctx.passes = require(Mods.Passes).criar({ ids = require(Shared.Ids).passes, spawn = ctx.spawn, esperar = opts.esperar or task.wait, aoMudar = function(plr) if ctx.loja then ctx.loja.refazer(plr) end end })
		ctx.loja = require(Mods.Loja).criar(ctx)
		if ctx.Jogadores then ctx.loja.aoMudar = ctx.Jogadores.refazer end
		ctx.loja.aoVestir = function(plr) chamar("roupa", ctx.vestir, plr) end
		ctx.admin = require(Mods.Admin).criar(ctx)
		ctx.megafone = require(Mods.Megafone).criar(ctx)
		Players.PlayerAdded:Connect(entrou)
		for _, plr in ipairs(Players:GetPlayers()) do entrou(plr) end
		Players.PlayerRemoving:Connect(function(plr)
			chamar("sair", S.sair, plr)
			ctx.admin.sair(plr)
			ctx.megafone.sair(plr)
			ctx.passes.sair(plr)
			ctx.loja.sair(plr)
		end)
		ctx.remotos.Acao.OnServerEvent:Connect(function(plr, nome, v)
			for _, k in ipairs({ "admin", "megafone", "loja" }) do
				if ctx[k].cuida(nome) then
					chamar(k, ctx[k].acao, plr, nome, v)
					return
				end
			end
			chamar("acao", S.acao, plr, nome, v)
		end)
	end

	if modo == "LOBBY" then Boot._lobby(H, ctx, Mods) else Boot._partida(H, ctx, Mods) end
	passo("viagem/falha", function() -- o Roblox desistiu de alguém depois de ter aceitado: quem manda no modo decide o que fazer
		local dono = ctx.lobby or ctx.partida
		if ctx.viagem and ctx.viagem.aoFalhar and dono then ctx.viagem.aoFalhar(function(plr, r) dono.viagemFalhou(plr, r) end) end
	end)

	passo("laco", function()
		local acum = 0
		function H.passo(dt)
			if H.quadro then H.quadro(dt) end
			acum = acum + dt
			if acum >= ctx.Config.MONSTRO.TICK - 1e-4 then
				local d = acum
				acum = 0
				if H.decimo then H.decimo(d) end
				seguro("gravar", ctx.Dados.passo, ctx.agora())
			end
		end
		if not opts.semVida then game:GetService("RunService").Heartbeat:Connect(H.passo) end
	end)
	function H.diagnosticar()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("BasePart") then n = n + 1 end end
		diag.partes, diag.limite = n, ctx.Config.LIMITES.PARTES
		diag.pecas = require(Mods.Modelos).estado
		if H.detalhar then H.detalhar(diag) end
		return diag
	end
	if opts.teste then passo("teste", function() H.teste = require(Mods.Teste).instalar(SS, H) end) end
	if not opts.teste then passo("nascer", soltar) end
	workspace:SetAttribute("ServidorPronto", true)
	print(string.format("[FACELESS] %s pronto: %d passos, %d erros", modo, #diag.passos, #diag.erros))
	return H
end

--- pasta com o que cada cliente copia para si
local function moldes()
	local pasta = Instance.new("Folder")
	pasta.Name, pasta.Parent = "Moldes", game:GetService("ReplicatedStorage")
	return pasta
end
--- o corpo dele (malha com ossos) vem da rede para a pasta dos moldes, sem segurar a montagem
local function carregarCorpo(ctx, Mods, pasta)
	local id = require(game:GetService("ReplicatedStorage").Shared.Ids).modelos.faceless or 0
	if id == 0 then return end
	ctx.spawn(function()
		ctx.passo("corpo dele", function()
			local m = require(Mods.Modelos).corpo(id, ctx.esperar)
			m:SetAttribute("Pecas", #m:GetDescendants()) -- o cliente só veste quando recebeu tudo
			m.Parent = pasta
		end)
	end)
end

--- o hall dos elevadores
function Boot._lobby(H, ctx, Mods)
	local Shared = game:GetService("ReplicatedStorage").Shared
	ctx.passo("modulos", function() for _, n in ipairs({ "Hotel", "Portas", "Luzes", "Lobby" }) do ctx[n] = require(Mods[n]) end end)
	ctx.passo("hotel", function()
		H.hotel = ctx.Hotel.construir(workspace, { planta = require(Shared.Planta).montar(require(Shared.LobbyDados)), passo = ctx.passo, esperar = ctx.esperar,
			semMarcas = ctx.opts.semMarcas, decalques = ctx.Config.LOBBY.DECALQUES })
		ctx.H = H.hotel
	end)
	ctx.passo("lobby", function()
		ctx.lobby = ctx.Lobby.criar(ctx)
		H.lobby = ctx.lobby
	end)
	ctx.passo("moldes", function() -- aqui o corpo dele só serve ao susto dos admins: vem quando entra um
		local pasta, pediu = moldes(), false
		function ctx.corpoDele()
			if pediu then return end
			pediu = true
			carregarCorpo(ctx, Mods, pasta)
		end
		require(Mods.Modelos).criar("megafone", CFrame.new(), pasta, { nome = "Megafone" })
		require(Mods.Modelos).criar("megafone_vip", CFrame.new(), pasta, { nome = "MegafoneVip" })
	end)
	ctx.passo("entradas", function() ctx.ligarJogadores(ctx.lobby) end)
	function H.decimo()
		ctx.seguro("lobby", ctx.lobby.passo)
		ctx.seguro("megafone", ctx.megafone.passo)
	end
	function H.detalhar(d) d.lobby = ctx.lobby.diag end
end

--- o hotel e a partida
function Boot._partida(H, ctx, Mods)
	local opts, passo, seguro, Config = ctx.opts, ctx.passo, ctx.seguro, ctx.Config
	local C = Config.MONSTRO
	passo("modulos", function()
		for _, n in ipairs({ "Hotel", "Portas", "Luzes", "Esconderijos", "Roteiro", "Assombro", "Partida" }) do ctx[n] = require(Mods[n]) end
	end)
	passo("hotel", function()
		H.hotel = ctx.Hotel.construir(workspace, { exterior = true, passo = passo, esperar = ctx.esperar, semMarcas = opts.semMarcas })
	end)
	passo("moldes", function() -- o que cada cliente copia para si: a lanterna, o megafone e o corpo dele (malha com ossos, quando existir)
		local pasta = moldes()
		for chave, nome in pairs({ lanterna = "Lanterna", lanterna_especial = "LanternaEspecial", megafone = "Megafone", megafone_vip = "MegafoneVip" }) do
			require(Mods.Modelos).criar(chave, CFrame.new(), pasta, { nome = nome })
		end
		carregarCorpo(ctx, Mods, pasta)
	end)
	passo("jogadores", function()
		if H.hotel.planta.dutos then ctx.dutos = require(Mods.Ventilacao).criar({ planta = H.hotel.planta, Portas = ctx.Portas }) end
		ctx["Jogadores"] = require(Mods.Jogadores).criar({ agora = ctx.agora, dutos = ctx.dutos, nascer = ctx.nascer(H.hotel.planta), estado = function(plr) -- na abertura ninguém anda
				return ctx.partida and ctx.partida.r.fase ~= "INTRO" and ctx.partida.estado(plr) or "espera"
			end, megafone = function(plr) return ctx.megafone ~= nil and ctx.megafone.de(plr) end,
			tem = ctx.tem, saldo = function(plr, k) return ctx.loja and ctx.loja.saldo(plr, k) or 0 end, gastar = function(plr, k) return ctx.loja ~= nil and ctx.loja.gastar(plr, k) end,
			aviso = function(plr, k) if ctx.partida then ctx.partida.aviso(plr, k) end end })
	end)
	passo("esconderijos", function()
		for _, it in ipairs(H.hotel.esconde) do ctx.Esconderijos.registrar(it, H.hotel.pasta, function(plr, id) ctx.partida.esconder(plr, id) end) end
	end)
	passo("monstro", function()
		local params, solidos = RaycastParams.new(), RaycastParams.new()
		params.FilterType, solidos.FilterType = Enum.RaycastFilterType.Exclude, Enum.RaycastFilterType.Exclude
		function ctx.filtrar() -- raios ignoram gente (e o corpo dele); móveis e paredes tapam, guarda-corpos e grades não
			local t = {}
			for _, p in ipairs(ctx.jogadores()) do if p.Character then table.insert(t, p.Character) end end
			if ctx.monstro then table.insert(t, ctx.monstro.modelo) end
			for _, m in ipairs(game:GetService("CollectionService"):GetTagged("Reflexo")) do table.insert(t, m) end
			solidos.FilterDescendantsInstances = t
			t = table.clone(t)
			table.insert(t, H.hotel.vazadas)
			params.FilterDescendantsInstances = t
		end
		ctx.filtrar()
		function ctx.linha(a, b) return workspace:Raycast(a, b - a, params) == nil end
		function ctx.reto(a, b) return workspace:Raycast(a, b - a, solidos) == nil end -- nada no caminho de um corpo, nem o que se vê através
		function ctx.chao(p)
			local r = workspace:Raycast(p, Vector3.new(0, -9, 0), params)
			return r and r.Position.Y or nil
		end
		local PFS = game:GetService("PathfindingService")
		-- rota própria, que sabe a largura do corpo dele; o PathfindingService fica de reserva para onde a grade não chega
		local fechos, rotas = {}, nil -- fechos = o que abre e fecha: portas, passagens, grades dos elevadores, porta principal, portão
		if not opts.caminho then
			local Colisao = require(game:GetService("ReplicatedStorage").Shared.Colisao)
			rotas = require(Mods.Rotas).nova(H.hotel.planta, C)
			local function por(p) if p then table.insert(fechos, { p = p, pos = p.Position, r = p.Size.Magnitude / 2, b = Colisao.daParte(p) }) end end
			for _, e in ipairs(ctx.Portas.lista) do
				por(e.colisao)
				for _, p in ipairs(e.info.caixas or {}) do por(p) end
			end
			for _, g in pairs(H.hotel.grades) do por(g) end
			por(H.hotel.principalColisao)
			por(H.hotel.portao and H.hotel.portao.colisao)
			ctx.solidos = { ix = rotas.ix, moles = rotas.moles, perto = function(pos)
				local t = {}
				for _, f in ipairs(fechos) do if f.p.CanCollide and (f.pos - pos).Magnitude < f.r + 6 and (f.p.Position - f.pos).Magnitude < 4 then table.insert(t, f.b) end end
				return t
			end }
			ctx.rotas = rotas
			if not opts.sincrono then
				ctx.spawn(function() -- mede o hotel aos poucos, 3 ms por quadro; quem pede uma rota antes de acabar não espera
					local t0 = os.clock()
					seguro("rotas", rotas.montar, function()
						if os.clock() - t0 > 0.003 then
							ctx.esperar()
							t0 = os.clock()
						end
					end)
				end)
			end
		end
		--- dá para atravessar este vão agora? (elevador e portão: a grade levantou)
		local function aberto(v)
			local p = v.moldura and H.hotel.grades[v.id] or v.portao and H.hotel.portao and H.hotel.portao.colisao
			if p then return not p.CanCollide or (v.portao and p.Position.Y > v.y + 9) end
			return ctx.monstro.passa(v)
		end
		ctx.caminho = opts.caminho or function(a, b, pressa)
			local pts, lado = rotas.caminho(a, b, aberto, pressa)
			if pts then return pts, lado, true end
			local cam = PFS:CreatePath({ AgentRadius = C.PATH.RAIO, AgentHeight = C.PATH.ALTURA, AgentCanJump = true, WaypointSpacing = C.PATH.ESPACO, Costs = { Porta = C.PATH.CUSTO_PORTA } })
			cam:ComputeAsync(a + Vector3.new(0, 2.5, 0), b + Vector3.new(0, 2.5, 0))
			if cam.Status ~= Enum.PathStatus.Success then return nil end
			local t = {}
			for _, w in ipairs(cam:GetWaypoints()) do table.insert(t, w.Position) end
			return t
		end
		ctx.monstro = require(Mods.Monstro).criar({ raiz = H.hotel.pasta, Portas = ctx.Portas, Luzes = ctx.Luzes, Esconderijos = ctx.Esconderijos, dutos = ctx.dutos, agora = ctx.agora, rng = ctx.rng,
			linha = ctx.linha, reto = ctx.reto, chao = ctx.chao, caminho = ctx.caminho, solidos = ctx.solidos, spawn = ctx.spawn, sincrono = opts.sincrono,
			alvos = function() return ctx.partida and ctx.partida.alvos() or {} end, ruidos = function() return ctx.Jogadores.ruidos() end,
			alvoValido = function(id) return ctx.partida ~= nil and ctx.partida.alvoValido(id) end,
			aoPegar = function(id)
				local p = ctx.porId(id)
				if p and ctx.partida then ctx.partida.ferir(p) end
			end,
			aoChecar = function(spot, viu, devolver) ctx.partida.checar(spot, viu, devolver) end,
			aoOuvir = function(quem) ctx.megafone.ouviu(quem) end,
			evento = function(ev) if ctx.partida then ctx.partida.todos(ev) end end })
	end)
	passo("partida", function()
		ctx.partida = ctx.Partida.criar({ remotos = ctx.remotos, agora = ctx.agora, rng = ctx.rng, spawn = ctx.spawn, agendar = ctx.agendar, modo = ctx.modo, viagem = ctx.viagem,
			Jogadores = ctx.Jogadores, Monstro = ctx.monstro, Esconderijos = ctx.Esconderijos, Dados = ctx.Dados, jogadores = ctx.jogadores, porId = ctx.porId,
			tem = ctx.tem, oferta = function(plr) return ctx.loja ~= nil and (ctx.loja.vende("renascer1") or ctx.loja.saldo(plr, "renascer") > 0) end,
			roteiro = function(r)
				for k, v in pairs({ H = H.hotel, Portas = ctx.Portas, Luzes = ctx.Luzes, Jogadores = ctx.Jogadores, Monstro = ctx.monstro, Esconderijos = ctx.Esconderijos,
					agora = ctx.agora, rng = ctx.rng, spawn = ctx.spawn, agendar = ctx.agendar, jogadores = ctx.jogadores, chao = ctx.chao, linha = ctx.linha, corpo = opts.corpo, itens = ctx.itens, vestir = ctx.vestir,
					falhou = function(nome, erro) seguro(nome, error, erro) end }) do r[k] = v end
				ctx.roteiro = ctx.Roteiro.criar(r)
				return ctx.roteiro
			end,
			aoComecar = function() if ctx.assombro then ctx.assombro.iniciar() end end, aoAcabar = function() if ctx.assombro then ctx.assombro.parar() end end })
	end)
	passo("assombro", function()
		local P = ctx.partida
		ctx.assombro = ctx.Assombro.criar({ H = H.hotel, Portas = ctx.Portas, Luzes = ctx.Luzes, Monstro = ctx.monstro, Roteiro = ctx.roteiro, ruido = ctx.Jogadores.ruido, agora = ctx.agora, rng = ctx.rng, agendar = ctx.agendar, linha = ctx.linha,
			alvos = P.alvos, evento = P.todos, progresso = P.progresso, enviar = function(id, ev)
				local p = ctx.porId(id)
				if p then P.enviar(p, ev) end
			end })
	end)
	if Config.IMITACAO.LIGADA then passo("imitacao", function()
		local Planta, pontos = require(game:GetService("ReplicatedStorage").Shared.Planta), {}
		for _, n in ipairs(Planta.montar().dados.NOS) do table.insert(pontos, Vector3.new(Planta.ponto(n))) end
		ctx.imitacao = require(Mods.Imitacao).criar({ agora = ctx.agora, rng = ctx.rng, spawn = ctx.spawn, alvos = ctx.partida.alvos, porId = ctx.porId, pontos = pontos, pasta = H.hotel.pasta,
			linha = ctx.linha, provocar = ctx.monstro.provocar, quieto = ctx.roteiro.quieto, corpo = opts.corpo, vestir = ctx.vestir, enviar = function(id, ev)
				local p = ctx.porId(id)
				if p then ctx.partida.enviar(p, ev) end
			end })
	end) end
	passo("portas", function()
		local P, AU = ctx.partida, C.AUDICAO
		--- jogador na maçaneta: agachado abre devagar e quase sem barulho; trancada só avisa
		function ctx.usarPorta(plr, e)
			if P.r.fase ~= "JOGANDO" or P.estado(plr) ~= "vivo" then return false end
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local sala = e.trancada and e.dentro and hrp and require(game:GetService("ReplicatedStorage").Shared.Planta).sala(hrp.Position.X, hrp.Position.Y, hrp.Position.Z)
			if sala and sala.id == e.dentro and ctx.Portas.soltar(e) then P.aviso(plr, "destrancou") end -- o trinco é deste lado: vira atalho para todos
			if e.trancada then
				P.aviso(plr, "tranca_" .. e.tranca .. (e.tipo and "_" .. e.tipo or ""))
				P.enviar(plr, { tipo = "som3d", som = "trancada", pos = e.centro + Vector3.new(0, 4, 0), alcance = 26 })
				return false
			end
			if e.tipo == "duto" then -- a grade não tem jeito de sair em silêncio
				if ctx.Portas.abrir(e, plr, Config.DUTO.GRADE_S) then ctx.Jogadores.ruido(e.centro, AU.GRADE, "porta", 0.8) end
				return true
			end
			local d = ctx.Jogadores.dados[plr]
			local quieto = d ~= nil and d.agachado
			ctx.Portas.alternar(e, plr, quieto and 1.4 or nil)
			ctx.Jogadores.ruido(e.centro, quieto and AU.PORTA_QUIETA or AU.PORTA, "porta", 0.6)
			return true
		end
		for _, e in ipairs(ctx.Portas.lista) do
			for _, pr in ipairs(e.prompts) do pr.Triggered:Connect(function(plr) seguro("porta", ctx.usarPorta, plr, e) end) end
		end
		ctx.Portas.aoMudar = function(e, quem, devagar)
			if e.tipo == "secreta" then return end -- Segredos conta o que aconteceu, com o som de cada uma
			P.todos({ tipo = "porta", pos = e.centro + Vector3.new(0, e.tipo and 2.4 or 4, 0), abriu = e.aberta, devagar = devagar, quem = type(quem) == "string" and quem or nil, grade = e.tipo == "duto" or nil })
		end
		ctx.Portas.corpos = function()
			local t, M = {}, ctx.monstro
			for _, p in ipairs(ctx.jogadores()) do
				local h = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				local d = ctx.Jogadores.dados[p]
				if h then table.insert(t, { pos = h.Position - Vector3.new(0, 3, 0), quem = p, quieto = d ~= nil and d.agachado }) end
			end
			if M.ia.estado ~= "OCULTO" then table.insert(t, { pos = M.pos, quem = "monstro", quieto = M.ia.estado ~= "CHASE" }) end
			return t
		end
		ctx.Portas.aoEmpurrar = function(e, b)
			local ele = b.quem == "monstro"
			P.todos({ tipo = "vaivem", pos = e.centro + Vector3.new(0, 4, 0), devagar = b.quieto, quem = ele and "monstro" or nil })
			if not ele then ctx.Jogadores.ruido(e.centro, b.quieto and AU.PORTA_QUIETA or AU.PORTA, "porta", 0.6) end
		end
		ctx.Portas.ocupado = function(pos, raio)
			for _, p in ipairs(ctx.jogadores()) do
				local h = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if h and (h.Position - pos).Magnitude < raio then return true end
			end
			local d = ctx.monstro.pos - pos
			return ctx.monstro.ia.estado ~= "OCULTO" and math.abs(d.Y) < 5 and Vector3.new(d.X, 0, d.Z).Magnitude < raio + 1
		end
	end)
	passo("entradas", function()
		ctx.ligarJogadores(ctx.partida)
		ctx.remotos.Olhar.OnServerEvent:Connect(function(plr, v) ctx.Jogadores.olhar(plr, v) end)
	end)
	function H.quadro(dt)
		seguro("portas", ctx.Portas.passo, dt)
		seguro("monstro", ctx.monstro.passo, dt)
	end
	function H.decimo(dt)
		seguro("filtro", ctx.filtrar)
		seguro("ia", ctx.monstro.tique)
		seguro("jogadores", ctx.Jogadores.passo, dt)
		seguro("partida", ctx.partida.passo, dt)
		seguro("megafone", ctx.megafone.passo)
		seguro("loja", ctx.loja.passo)
		seguro("assombro", ctx.assombro.passo)
		if ctx.imitacao then seguro("imitacao", ctx.imitacao.passo) end
	end
	function H.detalhar(d)
		local m, P = ctx.monstro, ctx.partida
		d.fase, d.etapa = P.r.fase, ctx.roteiro.cap and ctx.roteiro.cap.etapa or nil
		d.monstro = { estado = m.ia.estado, pos = { math.floor(m.pos.X), math.floor(m.pos.Y), math.floor(m.pos.Z) }, diag = m.diag, falha = m.ultimaFalha and tostring(m.ultimaFalha.de) .. " -> " .. tostring(m.ultimaFalha.para) or nil }
		d.hotel, d.semPeca, d.assombro, d.partida = H.hotel.contagem, H.hotel.semPeca, ctx.assombro.diag, P.diag
		d.reflexos, d.imitacao = ctx.roteiro.reflexos.diag, ctx.imitacao and ctx.imitacao.diag or nil
		d.portas, d.esconderijos, d.luzes = #ctx.Portas.lista, #ctx.Esconderijos.lista, #ctx.Luzes.lista
	end
end

--- só nos testes: permite subir outra vez na mesma sessão
function Boot._reiniciar() atual = nil end

return Boot
