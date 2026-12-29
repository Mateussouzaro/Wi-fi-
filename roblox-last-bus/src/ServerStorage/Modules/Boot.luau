-- Boot: liga o servidor do LAST BUS (Story: LASTBUS-BASE). Um passo por vez, cada um protegido: o primeiro erro fica em H.erros e no
-- atributo ErroServidor, e o resto continua. opts (testes) = { teste = true } não liga laços nem nascimento automático; remotos = os do teste.
-- Dois modos (Shared/Modo, atributo workspace.Modo): TERMINAL = o lobby com as salas; VIAGEM = a partida de uma turma. Sem teleporte (Studio),
-- o mesmo servidor começa no terminal e vira a partida quando a primeira sala parte.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Boot = {}

function Boot.iniciar(opts)
	opts = opts or {}
	if Boot.H then return Boot.H end
	local M = script.Parent
	local H = { erros = {}, passos = 0 }
	Boot.H = H
	local avisou = {}
	local function seguro(nome, fn, ...)
		local ok, err = xpcall(fn, debug.traceback, ...)
		if ok then
			H.passos = H.passos + 1
		elseif not avisou[nome] then
			avisou[nome] = true
			table.insert(H.erros, nome .. ": " .. tostring(err))
			workspace:SetAttribute("ErroServidor", string.sub(H.erros[1], 1, 300))
			warn("[LAST BUS] " .. nome .. ": " .. tostring(err))
		end
		return ok
	end
	H.seguro = seguro
	Players.CharacterAutoLoads = false
	local Partida, Salvamento, Onibus, Terminal
	local modo
	local function poeModo(m)
		modo, H.modo = m, m
		workspace:SetAttribute("Modo", m)
	end
	seguro("remotos", function() H.remotos = opts.remotos or require(RS:WaitForChild("Shared"):WaitForChild("Remotes")).criar(RS) end)
	seguro("modulos", function()
		Partida, Salvamento, Onibus, Terminal = require(M.Partida), require(M.Salvamento), require(M.Onibus), require(M.Terminal)
		H.Partida, H.Terminal = Partida, Terminal
	end)
	local estudio = not opts.teste and game:GetService("RunService"):IsStudio()
	seguro("modo", function()
		local forcado = opts.modo or (opts.teste and "VIAGEM") or game:GetService("ServerStorage"):GetAttribute("ModoDev")
		poeModo(require(RS.Shared.Modo).detectar({ privado = game.PrivateServerId, dono = game.PrivateServerOwnerId, forcado = forcado }))
	end)
	seguro("ambiente", function() require(M.Ambiente).aplica() end)
	seguro("dados", function()
		if opts.teste then return end
		local ok, loja = pcall(function() return game:GetService("DataStoreService"):GetDataStore(Salvamento.LOJA) end)
		if ok then Salvamento.loja = loja else warn("[LAST BUS] sem DataStore: o progresso vale só nesta sessão") end
		game:BindToClose(function() Salvamento.fecha() end)
	end)
	local teleporte = opts.teleporte
	if not teleporte and not opts.teste and not estudio then teleporte = require(M.Teleporte).criar() end
	local function partida(destino)
		Partida.teleporte = teleporte
		Partida.inicia(H.remotos)
		if opts.teste then Partida.montaTudo = opts.montaTudo end
		Partida.comeca(opts.semente, destino or opts.destino or not opts.teste and require(RS.Shared.Config).SALAS.TRAJETO or nil)
	end
	--- Sem teleporte: o terminal some e a partida começa aqui, com quem está no servidor.
	function H.vira(destino)
		if modo ~= "TERMINAL" then return end
		local gente = Terminal.desmonta()
		poeModo("VIAGEM")
		seguro("partida", partida, destino)
		for _, plr in ipairs(gente) do
			if plr.Parent then H.entra(plr) end
		end
	end
	if modo == "TERMINAL" then
		seguro("terminal", function()
			if not opts.teste and not estudio then require(M.Codigos).liga() end
			Terminal.inicia(H.remotos, { teleporte = teleporte or {}, aquiMesmo = not teleporte and H.vira or nil })
		end)
	else
		seguro("partida", partida)
	end

	H.remotos.Acao.OnServerEvent:Connect(function(plr, nome, a, b)
		seguro("acao/" .. tostring(nome), modo == "TERMINAL" and Terminal.acao or Partida.acao, plr, nome, a, b)
	end)
	H.remotos.Passo.OnServerEvent:Connect(function(plr, x, z, giro)
		if modo == "VIAGEM" then seguro("passoDentro", Partida.passoDentro, plr, x, z, giro) end
	end)
	function H.entra(plr) seguro("entra", modo == "TERMINAL" and Terminal.entra or Partida.entra, plr) end
	function H.sai(plr) seguro("sai", modo == "TERMINAL" and Terminal.sai or Partida.sai, plr) end
	Players.PlayerAdded:Connect(H.entra)
	Players.PlayerRemoving:Connect(H.sai)
	for _, plr in ipairs(Players:GetPlayers()) do task.spawn(H.entra, plr) end

	local a10, a5, aMapa = 0, 0, 0
	--- Um quadro do servidor.
	function H.quadro(dt)
		if modo == "TERMINAL" then
			a5 = a5 + dt
			if a5 >= 0.2 then
				a5 = 0
				seguro("terminal/passo", Terminal.passo)
			end
			return
		end
		seguro("onibus/quadro", Onibus.quadro, dt)
		a10, a5, aMapa = a10 + dt, a5 + dt, aMapa + dt
		if a10 >= 0.1 then
			local d = a10
			a10 = 0
			seguro("partida/passo", Partida.passo, d)
		end
		if a5 >= 0.2 then
			local d = a5
			a5 = 0
			seguro("partida/lento", Partida.passoLento, d)
		end
		if aMapa >= 0.12 then
			aMapa = 0
			seguro("mapa", Partida.passoMapa)
		end
	end
	if not opts.teste then game:GetService("RunService").Heartbeat:Connect(H.quadro) end
	workspace:SetAttribute("ServidorPronto", true)
	print(string.format("[LAST BUS] servidor pronto, %d erro(s)", #H.erros))
	return H
end

return Boot
