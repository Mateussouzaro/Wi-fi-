-- Boot: liga o servidor do LAST BUS (Story: LASTBUS-BASE). Um passo por vez, cada um protegido: o primeiro erro fica em H.erros e no
-- atributo ErroServidor, e o resto continua. opts (testes) = { teste = true } não liga laços nem nascimento automático; remotos = os do teste.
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
	local Partida, Salvamento, Onibus
	seguro("remotos", function() H.remotos = opts.remotos or require(RS:WaitForChild("Shared"):WaitForChild("Remotes")).criar(RS) end)
	seguro("modulos", function()
		Partida, Salvamento, Onibus = require(M.Partida), require(M.Salvamento), require(M.Onibus)
		H.Partida = Partida
	end)
	seguro("ambiente", function() require(M.Ambiente).aplica() end)
	seguro("dados", function()
		if opts.teste then return end
		local ok, loja = pcall(function() return game:GetService("DataStoreService"):GetDataStore(Salvamento.LOJA) end)
		if ok then Salvamento.loja = loja else warn("[LAST BUS] sem DataStore: o progresso vale só nesta sessão") end
		game:BindToClose(function() Salvamento.fecha() end)
	end)
	seguro("partida", function()
		Partida.inicia(H.remotos)
		if opts.teste then Partida.montaTudo = opts.montaTudo end
		Partida.comeca(opts.semente)
	end)

	H.remotos.Acao.OnServerEvent:Connect(function(plr, nome, a, b) seguro("acao/" .. tostring(nome), Partida.acao, plr, nome, a, b) end)
	H.remotos.Passo.OnServerEvent:Connect(function(plr, x, z, giro) seguro("passoDentro", Partida.passoDentro, plr, x, z, giro) end)
	function H.entra(plr) seguro("entra", Partida.entra, plr) end
	function H.sai(plr) seguro("sai", Partida.sai, plr) end
	Players.PlayerAdded:Connect(H.entra)
	Players.PlayerRemoving:Connect(H.sai)
	for _, plr in ipairs(Players:GetPlayers()) do task.spawn(H.entra, plr) end

	local a10, a5, aMapa = 0, 0, 0
	--- Um quadro do servidor.
	function H.quadro(dt)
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
