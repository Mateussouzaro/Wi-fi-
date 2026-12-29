-- Boot da v2 (design/plan-v2.md §0, §1.2 e §1.3). Story: ROUBE-V2-G1b.
-- Ordem: serviços Roblox -> Remotes.criar -> handlers -> PlayerAdded/CharacterAdded (fila até o mapa essencial) ->
-- MapBuilder.essencial (fallback v1: MapBuilder.build) -> reserva se o mapa falhou -> serviços (Boot.servicos) ->
-- decoração -> Heartbeat -> ServidorPronto + ServerStorage.Diagnostico (BindableFunction).
-- Cada passo roda em xpcall(debug.traceback) e o erro vai para diagnostico.erros: o boot NUNCA para no 1º erro.
-- Nunca lê nem escreve Lighting.Technology nem propriedades restritas (só o place.rbxlx, via build.py; lint_api.py).
local Boot = {}

--- Serviços na ordem de `iniciar(ctx)`. chave = campo em ctx; recurso = flag de Config.RECURSOS que liga o serviço
--- (nil = sempre ligado). Os módulos v2 começam como stubs (G2/G3 trocam o miolo, a chave fica).
Boot.SERVICOS = {
	{ chave = "dados", modulo = "PlayerData" },
	{ chave = "anti", modulo = "AntiAbuso" },
	{ chave = "robux", modulo = "Robux" },
	{ chave = "garagens", modulo = "GarageService" },
	{ chave = "progresso", modulo = "Progresso" },
	{ chave = "renda", modulo = "Renda" },
	{ chave = "eventos", modulo = "Eventos" },
	{ chave = "esteira", modulo = "Esteira", recurso = "esteira" },
	{ chave = "conc", modulo = "Concessionaria", recurso = "compra" },
	{ chave = "roubo", modulo = "RouboService", recurso = "rouboPvP" },
	{ chave = "upgrades", modulo = "Upgrades" },
	-- v2
	{ chave = "carregar", modulo = "Carregar" },
	{ chave = "lona", modulo = "Lona" },
	{ chave = "arremesso", modulo = "Arremesso" },
	{ chave = "voo", modulo = "VooChave", recurso = "vooChave" }, -- v3: voo até a chave
	{ chave = "donos", modulo = "DonoNPC", recurso = "donoNPC" }, -- v3: desligado (Config.RECURSOS.donoNPC = false)
	{ chave = "sniper", modulo = "Sniper" },
	{ chave = "barracas", modulo = "Barracas" },
	{ chave = "fusao", modulo = "Fusao" },
}

--- Ajustes do boot (os de jogo ficam em Config). RESERVA = chão e spawn mínimos se o mapa essencial falhar (§1.1).
Boot.AJUSTES = {
	ESTADO_HZ = 4, AUTOSAVE = 60, PREFS = { graficos = { "auto", "alto", "medio", "baixo" } },
	RESERVA = { TAMANHO = 600, ESPESSURA = 4, SPAWN = Vector3.new(0, 1, 0) },
	VAZIO_Y = -40, VAZIO_INTERVALO = 1, STREAM_TIMEOUT = 5, SUBIR = 3,
}

--- Os serviços ligados com estas flags (Config.RECURSOS), na ordem de Boot.SERVICOS.
function Boot.servicos(recursos)
	local t = {}
	for _, s in ipairs(Boot.SERVICOS) do
		if s.recurso == nil or (recursos and recursos[s.recurso] == true) then table.insert(t, s) end
	end
	return t
end

--- Formato do Diagnostico (contrato com tests/teste_no_roblox.luau): valores iniciais.
function Boot.diagnosticoVazio()
	return { partes = 0, bases = 0, spawn = false, remotos = 0, ligados = 0, erros = {}, autoRun = false }
end

--- Chão + SpawnLocation mínimos (pasta workspace.Reserva). Devolve o CFrame de nascimento.
function Boot.reserva(pai: Instance): CFrame
	local R = Boot.AJUSTES.RESERVA
	local f = pai:FindFirstChild("Reserva") or Instance.new("Folder")
	f.Name = "Reserva"
	if not f:FindFirstChild("Baseplate") then
		local b = Instance.new("Part")
		b.Name = "Baseplate"
		b.Anchored = true
		b.Size = Vector3.new(R.TAMANHO, R.ESPESSURA, R.TAMANHO)
		b.CFrame = CFrame.new(0, -R.ESPESSURA / 2, 0)
		b.Parent = f
	end
	if not f:FindFirstChild("SpawnLocation") then
		local s = Instance.new("SpawnLocation")
		s.Name = "SpawnLocation"
		s.Anchored = true
		s.Size = Vector3.new(12, 1, 12)
		s.CFrame = CFrame.new(R.SPAWN)
		s.Parent = f
	end
	f.Parent = pai
	return CFrame.new(R.SPAWN + Vector3.new(0, Boot.AJUSTES.SUBIR + 1, 0))
end

local function contar(raiz, classe)
	local n = 0
	for _, d in ipairs(raiz:GetDescendants()) do
		if d:IsA(classe) then n = n + 1 end
	end
	return n
end

local function temSpawn(raiz)
	for _, d in ipairs(raiz:GetDescendants()) do
		if d:IsA("SpawnLocation") then return true end
	end
	return false
end

local atual = nil -- BootHandle (iniciar é idempotente)

--- Sobe o servidor. opts = { teste: boolean?, MapBuilder: table? } (o smoke chama com teste = true quando o Script do
--- lugar não rodou; os testes injetam um MapBuilder falso). Devolve BootHandle
--- { mapa, garagens, ctx, remotos, passo, entrar, sair, diagnostico, diagnosticar }.
function Boot.iniciar(opts)
	opts = opts or {}
	if atual then return atual end
	local A = Boot.AJUSTES
	local diag = Boot.diagnosticoVazio()
	diag.autoRun = not opts.teste
	diag.passos = {}
	local H = { diagnostico = diag, garagens = {} }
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
	local function seguro(nome, fn, ...) -- para o Heartbeat: registra só o 1º erro de cada parte
		local ok, err = pcall(fn, ...)
		if not ok and not jaFalhou[nome] then
			jaFalhou[nome] = true
			table.insert(diag.erros, "passo/" .. nome .. ": " .. tostring(err))
			warn("[Boot] passo/" .. nome .. ": " .. tostring(err))
		end
	end

	local RS, Players, RunService, SS, Modules, Remotes, Economia, Config, RECURSOS
	local pasta
	local ctx = {
		rng = Random.new(),
		agora = function() return workspace:GetServerTimeNow() end,
		rodar = function(f, ...) task.spawn(f, ...) end,
		log = nil, -- testes: tabela que recebe { plr, nome, payload } de cada envio
	}
	H.ctx = ctx
	local sujos = {}
	local pronto, fila = false, {}
	local nascerReserva = nil

	-- 1. serviços Roblox e módulos compartilhados
	passo("servicos", function()
		RS = game:GetService("ReplicatedStorage")
		Players = game:GetService("Players")
		RunService = game:GetService("RunService")
		SS = game:GetService("ServerStorage")
		Modules = SS:WaitForChild("Modules")
		Remotes = require(RS.Shared.Remotes)
		Economia = require(RS.Shared.Economia)
		Config = require(RS.Shared.Config)
		RECURSOS = Config.RECURSOS -- v2: esteira, compra e roubo desligados (plan-v2 §2)
	end)

	function ctx.enviar(plr, nome, payload)
		if ctx.log then table.insert(ctx.log, { plr = plr, nome = nome, payload = payload }) end
		pasta[nome]:FireClient(plr, payload)
	end
	function ctx.todos(nome, payload)
		if ctx.log then table.insert(ctx.log, { nome = nome, payload = payload }) end
		pasta[nome]:FireAllClients(payload)
	end
	function ctx.aviso(plr, chave, tipo, args) ctx.enviar(plr, "Aviso", { chave = chave, args = args or {}, tipo = tipo or "info" }) end
	function ctx.sujo(plr) sujos[plr] = true end
	--- Estado completo do jogador (remoto Estado / PedirEstado; formato em Remotes.EVENTOS.Estado).
	function ctx.estado(plr)
		local d = ctx.dados and ctx.dados.get(plr)
		if not d then return nil end
		local agora = ctx.agora()
		local nivel = Economia.nivelDeXP(d.xp)
		local carros = {}
		for uid, c in pairs(d.carros) do carros[uid] = { id = c.id, vaga = c.vaga } end
		local e = { dinheiro = d.dinheiro, rendaPorSeg = ctx.renda.porSeg(plr), cofre = math.floor(ctx.renda.cofre(plr)), nivel = nivel,
			xp = d.xp, xpProx = Economia.xpParaNivel(nivel + 1), carros = carros, upgrades = d.upgrades,
			tetoVagas = Economia.tetoVagas(d.upgrades.expansao) }
		if ctx.roubo then for k, v in pairs(ctx.roubo.estado(plr, agora)) do e[k] = v end end
		return e
	end

	-- 2. remotos
	passo("remotos", function()
		pasta = Remotes.criar(RS)
		H.remotos = pasta
		ctx.remotos = pasta
		diag.remotos = #pasta:GetChildren()
	end)

	-- 3. handlers (todos por AntiAbuso, embrulhados na 1ª chamada: o AntiAbuso sobe depois do mapa)
	local invocar = {} -- nome -> handler ligado (o Diagnostico usa para o "ida e volta" do smoke)
	--- G3/G5: um serviço troca o handler de um remoto (por AntiAbuso) e o Diagnostico passa a chamar o handler novo
	--- (sem isto o "ida e volta" do smoke via o stub "nao_implementado" do Barraca/Fusao/Colecao). -> true se ligou
	function ctx.ligarRemoto(nome, fn)
		local r = pasta and pasta:FindFirstChild(nome)
		if not (r and ctx.anti) then return false end
		local h = ctx.anti.envolverFuncao(nome, fn)
		r.OnServerInvoke = h
		invocar[nome] = h
		return true
	end
	passo("handlers", function()
		local F = {
			Comprar = function(plr, id) return ctx.esteira.comprar(plr, id) end,
			ComprarConcessionaria = function(plr, id) return ctx.conc.comprar(plr, id) end,
			ComprarUpgrade = function(plr, tipo, item)
				if (tipo == "portao" and not RECURSOS.travaPortao) or (tipo == "escudo" and not RECURSOS.escudo) then return false, "desligado" end
				return ctx.upgrades.comprar(plr, tipo, item)
			end,
			TrancarPortao = function(plr) return ctx.roubo.trancar(plr) end,
			IniciarRoubo = function(plr, uid) return ctx.roubo.comecar(plr, uid) end,
			Coletar = function(plr) if not ctx.dados.get(plr) then return false, "invalido" end return true, ctx.renda.coletar(plr) end,
			MudarPref = function(plr, chave, valor)
				local d = ctx.dados.get(plr)
				if not d or d.prefs[chave] == nil then return false, "invalido" end
				local ok = type(valor) == type(d.prefs[chave]) and (A.PREFS[chave] == nil or table.find(A.PREFS[chave], valor) ~= nil)
				if not ok then return false, "invalido" end
				d.prefs[chave] = valor
				if chave == "graficos" then plr:SetAttribute("Graficos", valor) end
				return true
			end,
			PedirEstado = function(plr) local e = ctx.estado(plr) return e ~= nil, e end,
		}
		-- v2 (G2 liga o loop; Barraca/Fusao/Colecao: o serviço do G3 religa o OnServerInvoke no próprio iniciar)
		local function naoImpl() return false, "nao_implementado" end
		for _, nome in ipairs({ "Barraca", "Fusao", "Colecao" }) do F[nome] = naoImpl end
		F.Arremesso = function(plr, acao, t)
			if not ctx.arremesso then return false, "nao_implementado" end
			if acao == "iniciar" then return ctx.arremesso.iniciarMedidor(plr, ctx.agora()) end
			if acao == "soltar" then return ctx.arremesso.soltar(plr, t, ctx.agora()) end
			return false, "invalido"
		end
		F.Pegar = function(plr, id)
			if not ctx.carregar then return false, "nao_implementado" end
			return ctx.carregar.pegar(plr, id, ctx.agora())
		end
		local function desligado() return false, "desligado" end
		for nome, fn in pairs(F) do
			if not Remotes.ligado(nome, RECURSOS) then fn = desligado end
			local envolvido = nil
			local function h(plr, ...)
				if not envolvido then
					if not ctx.anti then return false, "iniciando" end
					envolvido = ctx.anti.envolverFuncao(nome, fn)
				end
				return envolvido(plr, ...)
			end
			invocar[nome] = h
			pasta[nome].OnServerInvoke = h
			diag.ligados += 1
		end
		if Remotes.ligado("SoltarRoubo", RECURSOS) then
			local E = { SoltarRoubo = function(plr) ctx.roubo.soltar(plr) end, Golpear = function(plr, id) ctx.roubo.golpear(plr, id) end }
			for nome, fn in pairs(E) do
				local envolvido = nil
				pasta[nome].OnServerEvent:Connect(function(plr, ...)
					if not envolvido then
						if not ctx.anti then return end
						envolvido = ctx.anti.envolverEvento(nome, fn)
					end
					envolvido(plr, ...)
				end)
				diag.ligados += 1
			end
		end
	end)

	-- 4. jogadores: personagem sempre vai para a base (ou a reserva), com streaming pedido antes do PivotTo
	local function destino(plr)
		local cf = nil
		if ctx.garagens then pcall(function() cf = ctx.garagens.nascimento(plr) end) end
		return cf or nascerReserva
	end
	local function teleportar(plr, ch)
		local cf = destino(plr)
		if not (cf and ch and ch.Parent) then return end
		pcall(function() plr:RequestStreamAroundAsync(cf.Position, A.STREAM_TIMEOUT) end)
		if ch.Parent then ch:PivotTo(cf) end
	end
	H.teleportar = teleportar
	ctx.teleportar = teleportar -- v2: pego pelo dono renasce na base (Carregar)
	local function entrar(plr)
		plr.CharacterAdded:Connect(function(ch) task.defer(teleportar, plr, ch) end)
		if not ctx.dados then return end
		local d = ctx.dados.carregar(plr)
		if not d then return end
		if not ctx.garagens.atribuir(plr) then
			if H.mapa and H.mapa.reserva then return end -- mapa de reserva: sem bases, o jogador fica no chão reserva
			ctx.dados.soltar(plr)
			plr:Kick("Servidor cheio")
			return
		end
		ctx.garagens.montarTudo(plr)
		ctx.progresso.entrar(plr)
		ctx.renda.entrar(plr, ctx.agora())
		d.ultimaSaida = 0
		plr:SetAttribute("Graficos", d.prefs.graficos)
		ctx.enviar(plr, "Evento", ctx.eventos.payload(ctx.agora()))
		ctx.sujo(plr)
	end
	local function entrarSeguro(plr)
		local ok, err = xpcall(entrar, debug.traceback, plr)
		if not ok then table.insert(diag.erros, "entrar: " .. tostring(err)) warn("[Boot] entrar: " .. tostring(err)) end
		if plr.Character then task.defer(teleportar, plr, plr.Character) end
	end
	local function sair(plr)
		sujos[plr] = nil
		if not (ctx.dados and ctx.dados.get(plr)) then return end
		if ctx.roubo then ctx.roubo.sair(plr) end
		for _, k in ipairs({ "voo", "carregar", "arremesso", "donos", "sniper", "lona" }) do -- v2 (G2); v3: voo
			if ctx[k] and ctx[k].sair then
				local ok, err = pcall(ctx[k].sair, plr)
				if not ok then warn("[Boot] sair/" .. k .. ": " .. tostring(err)) end
			end
		end
		ctx.renda.sair(plr)
		ctx.dados.get(plr).ultimaSaida = os.time()
		ctx.dados.soltar(plr)
		ctx.garagens.liberar(plr)
		ctx.progresso.sair(plr)
		ctx.robux.sair(plr)
		ctx.anti.sair(plr)
	end
	H.entrar, H.sair = entrarSeguro, sair
	passo("jogadores", function()
		Players.PlayerAdded:Connect(function(plr)
			if pronto then entrarSeguro(plr) else table.insert(fila, plr) end
		end)
		Players.PlayerRemoving:Connect(function(plr)
			local ok, err = xpcall(sair, debug.traceback, plr)
			if not ok then warn("[Boot] sair: " .. tostring(err)) end
		end)
	end)

	-- 5. mapa essencial (G1a: MapBuilder.essencial; até lá, MapBuilder.build da v1)
	local MapBuilder = opts.MapBuilder
	passo("mapa", function()
		MapBuilder = MapBuilder or require(Modules.MapBuilder)
		local f = MapBuilder.essencial or MapBuilder.build
		H.mapa = f(workspace)
		ctx.mapa = H.mapa
		H.garagens = H.mapa.garagens or {}
		for _, e in ipairs(H.mapa.erros or {}) do table.insert(diag.erros, "mapa: " .. tostring(e)) end
	end)
	passo("reserva", function()
		if not H.mapa then
			nascerReserva = Boot.reserva(workspace)
			H.mapa = { model = workspace.Reserva, garagens = {}, reserva = true }
			ctx.mapa = H.mapa
		elseif not temSpawn(workspace) then
			nascerReserva = Boot.reserva(workspace)
		end
	end)

	-- 6. serviços do jogo (cada require e cada iniciar isolados)
	passo("modulos", function()
		for _, sv in ipairs(Boot.servicos(RECURSOS)) do
			passo("require/" .. sv.modulo, function() ctx[sv.chave] = require(Modules[sv.modulo]) end)
		end
		for _, sv in ipairs(Boot.servicos(RECURSOS)) do
			if ctx[sv.chave] and not passo("iniciar/" .. sv.modulo, ctx[sv.chave].iniciar, ctx) then ctx[sv.chave] = nil end
		end
	end)

	-- 7. jogadores da fila (e os que já estavam no servidor)
	pronto = true
	passo("fila", function()
		for _, p in ipairs(fila) do entrarSeguro(p) end
		fila = {}
		for _, p in ipairs(Players:GetPlayers()) do if not (ctx.dados and ctx.dados.get(p)) then ctx.rodar(entrarSeguro, p) end end
	end)

	-- 8. decoração (G1a: MapBuilder.decor em task.spawn; v1: vitrine secreta + modos de streaming)
	local function decor()
		if MapBuilder and MapBuilder.decor and H.mapa and not H.mapa.reserva then
			passo("decor", MapBuilder.decor, H.mapa)
			return
		end
		if not H.mapa or H.mapa.reserva or not MapBuilder then return end
		passo("vitrine", function()
			local CarCatalog = require(RS.Shared.CarCatalog)
			local CarBuilder = require(Modules.CarBuilder)
			local lista = CarCatalog.daRaridade[Config.R.secreto] or {}
			local vit = Instance.new("Folder")
			vit.Name = "VitrineSecreta"
			for k, cf in ipairs(MapBuilder.pedestaisSecretos and MapBuilder.pedestaisSecretos(H.mapa.model) or {}) do
				if lista[k] then pcall(function() CarBuilder.build(lista[k], cf, { ancorado = true }).Parent = vit end) end
			end
			vit.Parent = H.mapa.model:FindFirstChild("AreaSecreta", true) or H.mapa.model
		end)
		-- streaming: esteira sempre no cliente; garagens Atomic (compra/roubo nunca pela metade)
		pcall(function() H.mapa.model.Esteira.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
		for _, g in ipairs(H.garagens) do pcall(function() g.model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end) end
	end
	if MapBuilder and MapBuilder.decor then task.spawn(decor) else decor() end

	-- 9. laço (cada parte isolada; rede do vazio)
	local acEstado, acSave, acVazio = 0, 0, 0
	local function laco(dt: number)
		local agora = ctx.agora()
		for _, k in ipairs({ "eventos", "conc", "esteira", "roubo", "renda", "garagens", "arremesso", "voo", "lona", "carregar", "donos", "sniper" }) do
			if ctx[k] then seguro(k, ctx[k].passo, agora) end
		end
		if ctx.progresso then seguro("progresso", ctx.progresso.passo, dt) end
		acEstado += dt
		if acEstado >= 1 / A.ESTADO_HZ then
			acEstado = 0
			for plr in pairs(sujos) do
				sujos[plr] = nil
				seguro("estado", function()
					local e = ctx.estado(plr)
					if e then ctx.enviar(plr, "Estado", e) end
				end)
			end
		end
		acSave += dt
		if acSave >= A.AUTOSAVE then
			acSave = 0
			if ctx.dados then for _, p in ipairs(Players:GetPlayers()) do ctx.rodar(ctx.dados.salvar, p) end end
		end
		acVazio += dt
		if acVazio >= A.VAZIO_INTERVALO then
			acVazio = 0
			for _, p in ipairs(Players:GetPlayers()) do
				local ch = p.Character
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
				if hrp and hrp.Position.Y < A.VAZIO_Y then seguro("vazio", teleportar, p, ch) end
			end
		end
	end
	H.passo = laco
	passo("laco", function()
		RunService.Heartbeat:Connect(laco)
		pcall(function() game:BindToClose(function() if ctx.dados then ctx.dados.fecharTodos() end end) end)
	end)

	-- 10. diagnóstico (só servidor) e ServidorPronto
	function H.diagnosticar()
		diag.partes = contar(workspace, "BasePart")
		diag.bases = #H.garagens
		diag.spawn = temSpawn(workspace)
		return diag
	end
	passo("diagnostico", function()
		local bf = SS:FindFirstChild("Diagnostico") or Instance.new("BindableFunction")
		bf.Name = "Diagnostico"
		--- Invoke() -> diagnóstico; Invoke("remoto", nome, ...) -> { ok, a, b } chamando o handler ligado do remoto
		--- com um jogador falso (ida e volta do lado do servidor, para o smoke).
		bf.OnInvoke = function(cmd, nome, ...)
			if cmd == "remoto" then
				local h = invocar[nome]
				if not h then return { ok = false, erro = "sem handler: " .. tostring(nome) } end
				local ok, a, b = pcall(h, { Name = "Smoke", UserId = -1 }, ...)
				return { ok = ok, a = a, b = b }
			end
			return H.diagnosticar()
		end
		bf.Parent = SS
		workspace:SetAttribute("ServidorPronto", true)
	end)
	return H
end

--- Só para os testes: esquece o boot anterior (iniciar volta a subir tudo).
function Boot._reiniciar() atual = nil end

return Boot
