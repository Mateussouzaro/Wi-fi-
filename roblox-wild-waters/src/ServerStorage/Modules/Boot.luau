-- Wild Waters: boot do servidor (padrão do Roube um Carro: cada passo em xpcall com traceback; o boot nunca para no
-- 1º erro; ServerStorage.Diagnostico para o smoke real). Story: WILD-FATIA.
-- Ordem: serviços -> remotos -> jogadores -> doca (spawn) -> mundo (Terrain) -> barcos -> vegetação (task.spawn) ->
-- Heartbeat -> Diagnostico + ServidorPronto. Nunca lê nem escreve Lighting.Technology (só o build.py, no arquivo).
local Boot = {}

Boot.AJUSTES = { VAZIO_Y = -60, VAZIO_INTERVALO = 1 }

--- Formato do Diagnostico (contrato com tests/teste_no_roblox.luau).
function Boot.diagnosticoVazio()
	return { partes = 0, spawn = false, doca = false, terreno = nil, vegetacao = nil, remotos = 0, barcos = 0,
		origemBarco = nil, erros = {}, passos = {}, autoRun = false }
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
	function ctx.aviso(plr, chave)
		if pasta and typeof(plr) == "Instance" then pasta.Aviso:FireClient(plr, { chave = chave }) end
	end

	passo("doca", function()
		local Doca = require(Modules.Doca)
		H.mapa.doca = Doca.construir(workspace)
		ctx.vagas = H.mapa.doca.vagas
		ctx.prompt = H.mapa.doca.prompt
		H.spawnCF = H.mapa.doca.spawn.CFrame
		diag.doca = true
	end)
	passo("mundo", function()
		local Mundo = require(Modules.Mundo)
		H.mapa.mundo = Mundo.construir(workspace, { area = opts.areaTerreno, espera = esperar })
		diag.terreno = H.mapa.mundo.terreno
	end)
	passo("barcos", function()
		ctx.barcos = require(Modules.Barcos).iniciar(ctx)
	end)
	passo("jogadores", function()
		Players.PlayerRemoving:Connect(function(plr)
			if ctx.barcos then
				local ok, err = pcall(ctx.barcos.sair, plr)
				if not ok then warn("[Boot] sair: " .. tostring(err)) end
			end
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

	local acVazio = 0
	local function laco(dt)
		if ctx.barcos then seguro("barcos", ctx.barcos.passo, dt, ctx.agora()) end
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
