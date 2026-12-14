-- Wild Waters: boot do servidor (padrão do Roube um Carro: cada passo em xpcall com traceback; o boot nunca para no
-- 1º erro; ServerStorage.Diagnostico para o smoke real). Story: WILD-FATIA.
-- Ordem: serviços -> remotos -> jogadores -> doca (spawn) -> mundo (Terrain) -> barcos -> vegetação (task.spawn) ->
-- Heartbeat -> Diagnostico + ServidorPronto. Nunca lê nem escreve Lighting.Technology (só o build.py, no arquivo).
local Boot = {}

Boot.AJUSTES = { VAZIO_Y = -60, VAZIO_INTERVALO = 1 }

--- Formato do Diagnostico (contrato com tests/teste_no_roblox.luau).
function Boot.diagnosticoVazio()
	return { partes = 0, spawn = false, doca = false, terreno = nil, vegetacao = nil, remotos = 0, barcos = 0,
		origemBarco = nil, pesca = nil, lojas = nil, erros = {}, passos = {}, autoRun = false }
end

local atual = nil

--- Sobe o servidor. opts = { teste: boolean?, areaTerreno: {x0,x1,z0,z1}?, semVegetacao: boolean?, esperar: function? }
--- -> handle { ctx, diagnostico, diagnosticar, passo, mapa }
function Boot.iniciar(opts)
	opts = opts or {}
	if atual then return atual end
	local diag = Boot.diagnosticoVazio()
	diag.autoRun = not opts.teste
	local H = { diagnostico = diag, mapa = {} }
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

	local RS, Players, RunService, SS, Modules, Remotes, pasta
	local ctx = { agora = function() return workspace:GetServerTimeNow() end }
	H.ctx = ctx
	passo("servicos", function()
		RS = game:GetService("ReplicatedStorage")
		Players = game:GetService("Players")
		RunService = game:GetService("RunService")
		SS = game:GetService("ServerStorage")
		Modules = SS:WaitForChild("Modules")
		Remotes = require(RS.Shared.Remotes)
	end)
	passo("remotos", function()
		pasta = Remotes.criar(RS)
		diag.remotos = #pasta:GetChildren()
	end)
	function ctx.aviso(plr, chave, valor)
		if pasta and typeof(plr) == "Instance" then pasta.Aviso:FireClient(plr, { chave = chave, valor = valor }) end
	end

	passo("doca", function()
		local Doca = require(Modules.Doca)
		H.mapa.doca = Doca.construir(workspace)
		ctx.vagas = H.mapa.doca.vagas
		ctx.prompt = H.mapa.doca.prompt
		ctx.areasDoca = Doca.areas()
		H.spawnCF = H.mapa.doca.spawn.CFrame
		diag.doca = true
	end)
	passo("mundo", function()
		local Mundo = require(Modules.Mundo)
		H.mapa.mundo = Mundo.construir(workspace, { area = opts.areaTerreno, espera = esperar })
		diag.terreno = H.mapa.mundo.terreno
	end)
	passo("barcos", function()
		-- WILD-LOJAS: o spawner cria o barco escolhido na loja (ctx.loja nasce no passo da pesca)
		function ctx.barcoEscolhido(plr) return ctx.loja and ctx.loja.barcoEscolhido(plr) or nil end
		ctx.barcos = require(Modules.Barcos).iniciar(ctx)
	end)
	-- WILD-PESCA: save, malhas (peixe/vara), mercado de peixe, serviço de pesca e remotos da pesca
	passo("pesca", function()
		local Config = require(RS.Shared.Config)
		local Terreno = require(RS.Shared.Terreno)
		local PD = require(Modules.PlayerData)
		local Vara = require(Modules.Vara)
		local Mercado = require(Modules.Mercado)
		PD.iniciar({ esperar = opts.teste and function() end or nil })
		ctx.pd = PD
		local info = require(Modules.Modelos).preparar(RS)
		diag.pesca = { modelos = info }
		ctx.modeloVara = RS.Modelos.Vara
		local cfM = Mercado.lugar(H.mapa.doca.geometria)
		local loja = Mercado.construir(workspace, cfM)
		H.mapa.mercado = loja
		function ctx.posicao(plr)
			local ch = plr and plr.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			return hrp and hrp.Position or nil
		end
		function ctx.dados(plr)
			local r = PD.resumo(plr)
			if r and pasta and typeof(plr) == "Instance" then pasta.Dados:FireClient(plr, r) end
		end
		local function enviar(plr, ev)
			if pasta and typeof(plr) == "Instance" then pasta.PescaEvento:FireClient(plr, ev) end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		ctx.pesca = require(Modules.ServidorPesca).iniciar({
			PlayerData = PD, Vara = Vara, agora = ctx.agora, enviar = enviar, dados = ctx.dados, posicao = ctx.posicao,
			equipamento = function(plr) return ctx.loja.equipamento(plr) end,
			-- WILD-PEIXES: noite ou chuva (Ambiente.chuva do tempo do servidor) liberam o Peixe Aurora.
			-- WILD-TEMPO-ECONOMIA: a noite vem da HORA DO SERVIDOR (Shared/Tempo), não do Lighting do cliente.
			ambiente = function()
				local Pesca = require(RS.Shared.Pesca)
				local t = ctx.agora()
				return Pesca.ambiente(require(RS.Shared.Tempo).hora(t), require(RS.Shared.Ambiente).chuva(t))
			end,
			capturou = function(plr, p) if ctx.anuncios then ctx.anuncios.captura(plr, p) end end,
			gastarIsca = function(plr) return ctx.loja.gastarIsca(plr) end,
			agua = function(x, z)
				local h, _, ag = Terreno.coluna(x, z)
				if not ag then return nil end
				return ag, ag - h
			end,
			bloqueado = function(ponto)
				local hit = workspace:Raycast(ponto + Vector3.new(0, 30, 0), Vector3.new(0, -30.5, 0), params)
				return hit ~= nil and hit.Instance ~= nil and not hit.Instance:IsA("Terrain")
			end,
		})
		-- WILD-LOJAS: loja autoritativa (moedas, equipar, Robux com recibo idempotente)
		local okR, recibos = pcall(function() return game:GetService("DataStoreService"):GetDataStore(Config.LOJA.RECIBOS_LOJA) end)
		ctx.loja = require(Modules.LojaServico).iniciar({
			PlayerData = PD, Ids = require(RS.Shared.Ids), dados = ctx.dados, mps = game:GetService("MarketplaceService"),
			recibos = okR and recibos or nil,
			enviar = function(plr, ev) if pasta and typeof(plr) == "Instance" then pasta.Loja:FireClient(plr, ev) end end,
			ocupado = function(plr) return ctx.pesca ~= nil and ctx.pesca.estado(plr).fase ~= "ocioso" end,
			aplicar = function(plr, eq) if typeof(plr) == "Instance" then Vara.trocar(plr, ctx.modeloVara, eq) end end,
			jogadorPorId = function(id) return Players:GetPlayerByUserId(id) end,
		})
		ctx.anuncios = require(Modules.Anuncios).iniciar({ remoto = pasta and pasta:FindFirstChild("Anuncio") or nil })
		ctx.mercado = Mercado.iniciar({ PlayerData = PD, posicao = ctx.posicao, dados = ctx.dados, aviso = ctx.aviso, lugar = loja.posicao })
		loja.prompt.Triggered:Connect(function(plr) enviar(plr, { tipo = "mercado" }) end)
		pasta.Pesca.OnServerEvent:Connect(function(plr, acao, a, b)
			local ok, err = pcall(ctx.pesca.pedido, plr, acao, a, b)
			if not ok then warn("[Boot] Pesca: " .. tostring(err)) end
		end)
		pasta.Mercado.OnServerEvent:Connect(function(plr, acao, arg)
			local ok, err = pcall(ctx.mercado.pedido, plr, acao, arg)
			if not ok then warn("[Boot] Mercado: " .. tostring(err)) end
		end)
		local Experiencia = require(RS.Shared.Experiencia)
		pcall(Experiencia.aplicarCamera, game:GetService("StarterPlayer")) -- WILD-EXPERIENCIA: zoom e oclusão Zoom
		local function entrou(plr)
			local okC, errC = pcall(Experiencia.aplicarCamera, plr)
			if not okC then warn("[Boot] câmera: " .. tostring(errC)) end
			plr.CharacterAdded:Connect(function() task.wait(0.5) Vara.dar(plr, ctx.modeloVara, ctx.loja.equipamento(plr)) end)
			if plr.Character then Vara.dar(plr, ctx.modeloVara, ctx.loja.equipamento(plr)) end
			task.spawn(function()
				if PD.carregar(plr) then
					pcall(ctx.loja.conferirPasses, plr) -- passes comprados fora do jogo / em outra sessão
					ctx.loja.aplicar(plr) -- vara/molinete do save na mão + atributos
					ctx.dados(plr)
				end
			end)
		end
		Players.PlayerAdded:Connect(entrou)
		for _, plr in ipairs(Players:GetPlayers()) do entrou(plr) end
		game:BindToClose(function() PD.fecharTodos(25, task.spawn) end)
		ctx.autosave = Config.SAVE.AUTO
		diag.pesca.servico = true
	end)
	-- WILD-LOJAS: lojas no mundo, remoto Loja, Robux (ProcessReceipt e passes), vitrines dos barcos para a UI
	passo("lojas", function()
		local Loja = require(RS.Shared.Loja)
		local mundo = require(Modules.LojasMundo).construir(workspace, H.mapa.doca.geometria)
		H.mapa.lojas = mundo
		mundo.barcos.prompt.Triggered:Connect(function(plr) pasta.Loja:FireClient(plr, { tipo = "abrir", aba = "barcos" }) end)
		mundo.pesca.prompt.Triggered:Connect(function(plr) pasta.Loja:FireClient(plr, { tipo = "abrir", aba = "varas" }) end)
		pasta.Loja.OnServerEvent:Connect(function(plr, acao, a, b)
			local ok, err = pcall(ctx.loja.pedido, plr, acao, a, b)
			if not ok then warn("[Boot] Loja: " .. tostring(err)) end
		end)
		local mps = game:GetService("MarketplaceService")
		mps.ProcessReceipt = function(info) return ctx.loja.processarRecibo(info) end
		mps.PromptGamePassPurchaseFinished:Connect(function(plr, id, comprou)
			local ok, err = pcall(ctx.loja.passeTerminou, plr, id, comprou)
			if not ok then warn("[Boot] passe: " .. tostring(err)) end
		end)
		diag.lojas = { barcos = true, pesca = true, vitrines = 0 }
		local pastaM = RS:FindFirstChild("Modelos") or Instance.new("Folder")
		pastaM.Name = "Modelos"
		pastaM.Parent = RS
		local vit = Instance.new("Folder")
		vit.Name = "Barcos"
		vit.Parent = pastaM
		local BarcoModelo = require(Modules.BarcoModelo)
		for _, it in ipairs(Loja.lista("barcos")) do
			local okV, m = pcall(BarcoModelo.vitrine, it.id)
			if okV and m then
				m.Parent = vit
				diag.lojas.vitrines += 1
			end
		end
	end)
	-- WILD-TEMPO-ECONOMIA: hora do servidor (atributos TempoDia/Hora/Noite), lampiões e lojas acendem à noite, Sky com lua
	passo("tempo", function()
		ctx.tempo = require(Modules.Tempo).iniciar({ agora = ctx.agora, raiz = workspace, lighting = game:GetService("Lighting") })
		diag.tempo = { hora = ctx.tempo.hora() }
	end)
	passo("jogadores", function()
		Players.PlayerRemoving:Connect(function(plr)
			if ctx.barcos then
				local ok, err = pcall(ctx.barcos.sair, plr)
				if not ok then warn("[Boot] sair: " .. tostring(err)) end
			end
			if ctx.pesca then ctx.pesca.sair(plr) end
			if ctx.pd then task.spawn(ctx.pd.soltar, plr) end
		end)
	end)
	local function vegetacao()
		passo("vegetacao", function()
			diag.vegetacao = require(Modules.Vegetacao).construir(workspace, opts.areaTerreno, esperar)
		end)
	end
	if opts.semVegetacao then
		diag.vegetacao = false
	elseif opts.vegetacaoJa then
		vegetacao()
	else
		task.spawn(vegetacao)
	end

	local acVazio, acSave = 0, 0
	local function laco(dt)
		if ctx.barcos then seguro("barcos", ctx.barcos.passo, dt, ctx.agora()) end
		if ctx.pesca then seguro("pesca", ctx.pesca.passo, dt) end
		if ctx.tempo then seguro("tempo", ctx.tempo.passo, dt) end
		if ctx.autosave then
			acSave += dt
			if acSave >= ctx.autosave then
				acSave = 0
				task.spawn(ctx.pd.salvarSujos)
			end
		end
		acVazio += dt
		if acVazio >= Boot.AJUSTES.VAZIO_INTERVALO and Players and H.spawnCF then
			acVazio = 0
			for _, p in ipairs(Players:GetPlayers()) do
				local ch = p.Character
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
				if hrp and hrp.Position.Y < Boot.AJUSTES.VAZIO_Y then
					ch:PivotTo(H.spawnCF + Vector3.new(0, 4, 0))
				end
			end
		end
	end
	H.passo = laco
	passo("laco", function() RunService.Heartbeat:Connect(laco) end)

	function H.diagnosticar()
		local n = 0
		local spawn = false
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") then n = n + 1 end
			if d:IsA("SpawnLocation") then spawn = true end
		end
		diag.partes = n
		diag.spawn = spawn
		diag.barcos = ctx.barcos and ctx.barcos.total() or 0
		return diag
	end
	passo("diagnostico", function()
		local bf = SS:FindFirstChild("Diagnostico") or Instance.new("BindableFunction")
		bf.Name = "Diagnostico"
		bf.OnInvoke = function() return H.diagnosticar() end
		bf.Parent = SS
		workspace:SetAttribute("ServidorPronto", true)
	end)
	return H
end

--- Só para os testes: esquece o boot anterior.
function Boot._reiniciar() atual = nil end

return Boot
