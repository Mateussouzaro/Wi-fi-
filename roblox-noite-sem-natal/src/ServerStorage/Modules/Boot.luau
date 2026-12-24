-- NOITE SEM NATAL: boot do servidor (padrão do Wild Waters: cada passo em xpcall com traceback, o boot nunca para no 1º
-- erro; ServerStorage.Diagnostico para o smoke real) (Story: NOITE-FATIA).
-- Ordem: serviços -> remotos -> TERRENO PRIMEIRO -> ambiente -> limites/cerca -> vila -> construções -> jogadores ->
-- Sombra -> medo -> partida -> floresta (task.spawn) -> Heartbeat (portas e Sombra a 60 Hz; IA/partida a 10 Hz) ->
-- Diagnostico + ServidorPronto. Nunca lê nem escreve Lighting.Technology nem Terrain.Decoration.
local Boot = {}
local atual = nil

function Boot.diagnosticoVazio()
	return { partes = 0, orcamento = 0, spawn = false, terreno = nil, malhas = {}, vila = nil, construcoes = false, floresta = nil, cerca = 0,
		sombra = nil, rodada = nil, remotos = 0, luzes = 0, erros = {}, passos = {}, autoRun = false }
end

--- opts = { teste, modo ("LOBBY" | "PARTIDA" | "DEV"), viagem, spawn, areaTerreno {x0,x1,z0,z1}, semFloresta, florestaJa, esperar }
--- Modo (NOITE-LOBBY): servidor público = LOBBY (Modules/Lobby; a vila nem é construída); reservado = PARTIDA (sem
--- votação, começa quando a sala chega, volta ao lobby no fim); DEV = a partida com votação (testes, smoke, Studio).
function Boot.iniciar(opts)
	opts = opts or {}
	if atual then return atual end
	local SS0 = game:GetService("ServerStorage")
	local modo = opts.modo or (opts.teste and "DEV") or require(game:GetService("ReplicatedStorage").Shared.Modo).detectar({
		privado = game.PrivateServerId, dono = game.PrivateServerOwnerId, forcado = SS0:GetAttribute("ModoDev") })
	workspace:SetAttribute("Modo", modo)
	if modo == "LOBBY" then
		local HL = require(SS0.Modules.Lobby).iniciar(opts)
		atual = HL
		local bf = SS0:FindFirstChild("Diagnostico") or Instance.new("BindableFunction")
		bf.Name = "Diagnostico"
		bf.OnInvoke = function() return HL.diagnosticar() end
		bf.Parent = SS0
		workspace:SetAttribute("ServidorPronto", true)
		print(string.format("[NoiteSemNatal] lobby pronto: %d salas, %d erros", HL.diagnostico.salas, #HL.diagnostico.erros))
		return HL
	end
	local diag = Boot.diagnosticoVazio()
	diag.autoRun = not opts.teste
	local H = { diagnostico = diag }
	atual = H
	local function passo(nome, fn, ...)
		local ok, err = xpcall(fn, debug.traceback, ...)
		table.insert(diag.passos, nome .. (ok and ": ok" or ": ERRO"))
		if not ok then
			table.insert(diag.erros, nome .. ": " .. tostring(err))
			warn("[Boot] " .. nome .. ": " .. tostring(err))
		end
		return ok
	end
	local jaFalhou = {}
	local function seguro(nome, fn, ...)
		local ok, err = pcall(fn, ...)
		if not ok and not jaFalhou[nome] then
			jaFalhou[nome] = true
			table.insert(diag.erros, "passo/" .. nome .. ": " .. tostring(err))
			warn("[Boot] passo/" .. nome .. ": " .. tostring(err))
		end
	end
	local esperar = opts.esperar or function() task.wait() end
	local RS, Players, RunService, SS, Mods, Config, pasta
	local ctx = { agora = function() return workspace:GetServerTimeNow() end, modo = modo, spawn = opts.spawn or task.spawn }
	H.ctx = ctx
	H.modo = modo
	diag.modo = modo
	local rnd = Random.new(os.time() % 100000)
	ctx.rng = function() return rnd:NextNumber() end
	ctx.agendar = function(s, fn) task.delay(s, fn) end

	passo("servicos", function()
		RS = game:GetService("ReplicatedStorage")
		Players = game:GetService("Players")
		RunService = game:GetService("RunService")
		SS = game:GetService("ServerStorage")
		Mods = SS:WaitForChild("Modules")
		Config = require(RS.Shared.Config)
		ctx.Modelos = require(Mods.Modelos)
		ctx.Portas = require(Mods.Portas)
		ctx.Esconderijos = require(Mods.Esconderijos)
		pcall(function() Players.MaxPlayers = Config.RODADA.MAX_JOGADORES end) -- só funciona via configuração do lugar (publicar.py --renomear)
		ctx.viagem = opts.viagem or require(Mods.Viagem).criar({ tentativas = Config.SALAS.TENTATIVAS, espera = Config.SALAS.ESPERA_TENTATIVA })
	end)
	passo("remotos", function()
		pasta = require(RS.Shared.Remotes).criar(RS)
		ctx.remotos = pasta
		diag.remotos = #pasta:GetChildren()
	end)
	passo("malhas", function()
		if opts.semPrecarga then return end
		local chaves = {}
		for k in pairs(require(RS.Shared.Ids).modelos) do if k:sub(1, 5) == "vila_" or k:sub(1, 7) == "mascara" or k == "saco" or k == "sombra_corpo" then table.insert(chaves, k) end end
		table.insert(chaves, "veg_arvores")
		diag.malhasParalelo = ctx.Modelos.precarregar(chaves, 90)
	end)
	passo("terreno", function()
		local Mundo = require(Mods.Mundo)
		diag.terreno = Mundo.terreno(workspace.Terrain, opts.areaTerreno, esperar)
	end)
	passo("ambiente", function()
		require(Mods.Ambiente).aplicar(game:GetService("Lighting"))
		local SoundService = game:GetService("SoundService")
		for _, n in ipairs({ "Efeitos", "Musica" }) do
			if not SoundService:FindFirstChild(n) then
				local g = Instance.new("SoundGroup")
				g.Name = n
				g.Parent = SoundService
			end
		end
	end)
	passo("colisao", function()
		local PS = game:GetService("PhysicsService")
		for _, g in ipairs({ "Barreira", "Saguao", "Rodada" }) do pcall(function() PS:RegisterCollisionGroup(g) end) end
		PS:CollisionGroupSetCollidable("Rodada", "Barreira", false)
		PS:CollisionGroupSetCollidable("Saguao", "Barreira", true)
	end)
	local mapa = Instance.new("Folder")
	mapa.Name = "Mapa"
	mapa.Parent = workspace
	H.mapa = mapa
	passo("limites", function()
		local Mundo = require(Mods.Mundo)
		H.limites = Mundo.limites(mapa)
		diag.cerca = Mundo.cerca(mapa, ctx.Modelos)
	end)
	passo("vila", function()
		ctx.Vila = require(Mods.Vila)
		diag.vila = ctx.Vila.construir(mapa, ctx.Modelos, ctx.Portas, ctx.Esconderijos)
		diag.luzes = diag.vila.luzes
	end)
	passo("construcoes", function()
		ctx.cons = require(Mods.Construcoes).construir(mapa)
		ctx.cons.portao.abrir(false)
		diag.construcoes = true
	end)
	passo("jogadores", function()
		ctx.Jogadores = require(Mods.Jogadores).criar({ agora = ctx.agora,
			estado = function(plr) return ctx.partida and ctx.partida.estado(plr) or "saguao" end,
			aviso = function(plr, k) if ctx.partida then ctx.partida.aviso(plr, k) end end })
	end)
	-- jogadores (reais + falsos do smoke)
	ctx.falsos = {}
	ctx.jogadores = function()
		local t = Players and Players:GetPlayers() or {}
		for _, f in ipairs(ctx.falsos) do table.insert(t, f) end
		return t
	end
	ctx.porId = function(uid)
		for _, p in ipairs(ctx.jogadores()) do if p.UserId == uid then return p end end
		return nil
	end
	passo("sombra", function()
		local C = Config.SOMBRA
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local function filtro()
			local t = { ctx.sombra and ctx.sombra.modelo or nil }
			for _, p in ipairs(ctx.jogadores()) do if p.Character then table.insert(t, p.Character) end end
			local it = workspace:FindFirstChild("Itens")
			if it then table.insert(t, it) end
			params.FilterDescendantsInstances = t
		end
		ctx.linha = function(a, b)
			local hit = workspace:Raycast(a, b - a, params)
			return hit == nil
		end
		ctx.chao = function(p)
			local hit = workspace:Raycast(p, Vector3.new(0, -14, 0), params)
			return hit and hit.Position.Y or nil
		end
		local PFS = game:GetService("PathfindingService")
		ctx.caminho = function(a, b)
			local path = PFS:CreatePath({ AgentRadius = C.PATH.RAIO, AgentHeight = C.PATH.ALTURA, AgentCanJump = true,
				WaypointSpacing = C.PATH.ESPACO, Costs = { Porta = 1.5 } })
			path:ComputeAsync(a + Vector3.new(0, 2.5, 0), b + Vector3.new(0, 2.5, 0))
			if path.Status ~= Enum.PathStatus.Success then return nil end
			local t = {}
			for _, w in ipairs(path:GetWaypoints()) do table.insert(t, w.Position) end
			return t
		end
		ctx.sombra = require(Mods.Sombra).criar({ raiz = workspace, Modelos = ctx.Modelos, Portas = ctx.Portas, Esconderijos = ctx.Esconderijos,
			agora = ctx.agora, rng = ctx.rng, linha = ctx.linha, chao = ctx.chao, caminho = ctx.caminho, sincrono = opts.teste == true and opts.sincrono == true,
			alvos = function() filtro() return ctx.partida and ctx.partida.alvos() or {} end,
			ruidos = function() return ctx.Jogadores and ctx.Jogadores.ruidos() or {} end,
			alvoValido = function(uid) return ctx.partida ~= nil and ctx.partida.alvoValido(uid) end,
			aoPegar = function(uid)
				-- sequência "pegou" (Modules/Pegada); escondido/ocupado/fora da rodada = nada; sem sequência possível = cai como antes
				local p = ctx.porId(uid)
				if not p or not ctx.partida then return end
				local ok, motivo = false, nil
				if ctx.pegada then ok, motivo = ctx.pegada.iniciar(p) end
				if not ok and motivo ~= "escondido" and motivo ~= "ocupado" and motivo ~= "estado" then ctx.partida.cair(p) end
			end,
			aoChecar = function(spot, viu, devolver) if ctx.partida then ctx.partida.checar(spot, viu, devolver) else devolver("vazio") end end,
			portaoAberto = function() return ctx.cons ~= nil and ctx.cons.portao.aberto end })
		filtro()
		local som = ctx.sombra.modelo:FindFirstChild("Sino", true)
		local g = game:GetService("SoundService"):FindFirstChild("Efeitos")
		if som and g then som.SoundGroup = g end
	end)
	passo("medo", function()
		-- NOITE-MEDO: diretor de tensão + assombrações + espreita + sustos (Modules/Medo, Shared/Diretor)
		ctx.Medo = require(Mods.Medo).criar({ agora = ctx.agora, rng = ctx.rng, Vila = ctx.Vila, Portas = ctx.Portas, agendar = ctx.agendar,
			Esconderijos = ctx.Esconderijos, Sombra = ctx.sombra, linha = ctx.linha,
			alvos = function() return ctx.partida and ctx.partida.alvos() or {} end,
			enviarPara = function(plr, ev) if pasta and typeof(plr) == "Instance" then pasta.Evento:FireClient(plr, ev) end end,
			enviar = function(ev) if pasta then pasta.Evento:FireAllClients(ev) end end,
			progresso = function()
				local o = ctx.partida and ctx.partida.o
				return o and require(RS.Shared.Objetivos).progresso(o) or 0
			end,
			posicoes = function()
				local t = {}
				for _, a in ipairs(ctx.partida and ctx.partida.alvos() or {}) do table.insert(t, a.pos) end
				return t
			end })
	end)
	passo("partida", function()
		ctx.partida = require(Mods.Partida).criar({ remotos = pasta, agora = ctx.agora, rng = ctx.rng, Jogadores = ctx.Jogadores, Sombra = ctx.sombra,
			Itens = require(Mods.Itens), Modelos = ctx.Modelos, Vila = ctx.Vila, Portas = ctx.Portas, Esconderijos = ctx.Esconderijos, cons = ctx.cons,
			Medo = ctx.Medo, raiz = workspace, jogadores = ctx.jogadores, porId = ctx.porId, agendar = ctx.agendar,
			modo = ctx.modo, viagem = ctx.viagem, spawn = ctx.spawn })
		local P = ctx.partida
		ctx.pegada = require(Mods.Pegada).criar({ agora = ctx.agora, rng = ctx.rng, Sombra = ctx.sombra, partida = P, raiz = workspace,
			chao = ctx.chao, enviarTodos = P.enviarTodos })
		P.pegada = ctx.pegada
		ctx.Portas.aoMudar = function(e, quem)
			if quem ~= "medo" then ctx.Jogadores.ruido(e.centro, Config.SOMBRA.AUDICAO.PORTA, "porta", 0.8) end
			if pasta and quem ~= "medo" then pasta.Evento:FireAllClients({ tipo = "porta", pos = e.centro, abriu = e.alvo > 0 }) end -- medo: som próprio
		end
		for _, e in ipairs(ctx.Portas.lista) do
			if e.prompt then
				e.prompt.Triggered:Connect(function(plr)
					local st = P.estado(plr)
					if st == "vivo" or st == "saguao" or st == "espera" then ctx.Portas.alternar(e, plr) end
				end)
			end
		end
		for _, e in ipairs(ctx.Esconderijos.lista) do
			e.prompt.Triggered:Connect(function(plr)
				local ok, err = pcall(P.esconder, plr, e.id)
				if not ok then warn("[Boot] esconder: " .. tostring(err)) end
			end)
		end
		ctx.cons.portao.prompt.Triggered:Connect(function(plr)
			local ok, err = pcall(P.portao, plr)
			if not ok then warn("[Boot] portão: " .. tostring(err)) end
		end)
		pasta.Acao.OnServerEvent:Connect(function(plr, acao, a)
			local ok, err = pcall(P.acao, plr, acao, a)
			if not ok then warn("[Boot] Acao: " .. tostring(err)) end
		end)
		local function entrou(plr)
			P.entrar(plr)
			plr.CharacterAdded:Connect(function()
				task.wait(0.2)
				local ok, err = pcall(P.personagem, plr)
				if not ok then warn("[Boot] personagem: " .. tostring(err)) end
			end)
			if plr.Character then P.personagem(plr) end
		end
		Players.PlayerAdded:Connect(function(plr)
			local ok, err = pcall(entrou, plr)
			if not ok then warn("[Boot] entrou: " .. tostring(err)) end
		end)
		for _, plr in ipairs(Players:GetPlayers()) do entrou(plr) end
		Players.PlayerRemoving:Connect(function(plr) pcall(P.sair, plr) end)
	end)
	local function floresta()
		passo("floresta", function() diag.floresta = require(Mods.Floresta).construir(mapa, ctx.Modelos, esperar) end)
	end
	if opts.semFloresta then diag.floresta = false elseif opts.florestaJa then floresta() else task.spawn(floresta) end

	local acum = 0
	local function laco(dt)
		seguro("portas", ctx.Portas.passo, dt)
		if ctx.sombra then seguro("sombra", ctx.sombra.passo, dt) end
		if ctx.pegada then seguro("pegada", ctx.pegada.passo) end
		acum += dt
		if acum >= Config.SOMBRA.TICK then
			local d = acum
			acum = 0
			if ctx.sombra then seguro("ia", ctx.sombra.tique) end
			if ctx.Jogadores then seguro("jogadores", ctx.Jogadores.passo, d) end
			if ctx.partida then seguro("partida", ctx.partida.passo) end
			if ctx.Medo then seguro("medo", ctx.Medo.passo) end
		end
	end
	H.passo = laco
	passo("laco", function() RunService.Heartbeat:Connect(laco) end)

	function H.diagnosticar()
		local n, spawn = 0, false
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") then n = n + 1 end
			if d:IsA("SpawnLocation") then spawn = true end
		end
		diag.partes, diag.spawn = n, spawn
		diag.orcamento = Config.MUNDO.ORCAMENTO_PARTES
		diag.malhas = table.clone(ctx.Modelos.estado)
		local s = ctx.sombra
		if s then
			diag.sombra = { estado = s.ia.estado, ticks = s.diag.ticks, caminhos = s.diag.caminhos, falhas = s.diag.falhas, presos = s.diag.presos,
				portas = s.diag.portas, ossos = s.info.ossos, partes = s.info.partes, malha = s.info.malha, mascaras = s.info.mascaras, saco = s.info.saco,
				pos = { math.floor(s.pos.X), math.floor(s.pos.Y), math.floor(s.pos.Z) }, transicoes = table.clone(s.ia.log) }
		end
		diag.rodada = ctx.partida and ctx.partida.r.fase or nil
		return diag
	end
	passo("teste", function() require(Mods.Teste).instalar(SS, H, Config) end)
	passo("diagnostico", function()
		local bf = SS:FindFirstChild("Diagnostico") or Instance.new("BindableFunction")
		bf.Name = "Diagnostico"
		bf.OnInvoke = function() return H.diagnosticar() end
		bf.Parent = SS
		workspace:SetAttribute("ServidorPronto", true)
		print(string.format("[NoiteSemNatal] pronto: %d passos, %d erros", #diag.passos, #diag.erros))
	end)
	return H
end

function Boot._reiniciar() atual = nil end

return Boot
