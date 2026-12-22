-- Viagem (copiado do jogo anterior, já provado em jogo): viagens entre o lobby e a partida (Story: FACELESS-SISTEMAS). Envolve o TeleportService com tentativas e
-- espera crescente. As funções reservar/teleportar são INJETÁVEIS: os testes e o smoke real trocam por stubs (a sessão
-- de Luau Execution e o Studio não teleportam; a viagem de verdade só se prova jogando o jogo publicado).
local Viagem = {}

--- ctx = { placeId, tentativas, espera (s, dobra), esperar(s), reservar(placeId) -> codigo, teleportar(placeId, jogadores, opcoes) }
---   opcoes = { codigo = accessCode | nil, dados = tabela | nil }
function Viagem.criar(ctx)
	local V = { diag = { chamadas = 0, falhas = 0, ultima = nil } }
	local TS = nil
	local function servico()
		TS = TS or game:GetService("TeleportService")
		return TS
	end
	V.placeId = ctx.placeId or game.PlaceId
	V.tentativas = ctx.tentativas or 3
	V.espera = ctx.espera or 1.5
	V.esperar = ctx.esperar or function(s) task.wait(s) end
	V.reservar = ctx.reservar or function(placeId)
		local codigo = servico():ReserveServer(placeId)
		return codigo
	end
	V.teleportar = ctx.teleportar or function(placeId, jogadores, opcoes)
		local o = Instance.new("TeleportOptions")
		if opcoes.codigo then o.ReservedServerAccessCode = opcoes.codigo end
		if opcoes.dados then o:SetTeleportData(opcoes.dados) end
		servico():TeleportAsync(placeId, jogadores, o)
		return true
	end

	--- chama fn com tentativas -> ok, valor | erro
	local function tentar(nome, fn)
		local err
		local espera = V.espera
		for i = 1, V.tentativas do
			local ok, r = pcall(fn)
			if ok and r ~= nil and r ~= false then return true, r end
			err = ok and (nome .. " devolveu " .. tostring(r)) or tostring(r)
			V.diag.falhas += 1
			if i < V.tentativas then
				V.esperar(espera)
				espera *= 2
			end
		end
		return false, err
	end

	local function reais(jogadores)
		local t = {}
		for _, p in ipairs(jogadores) do if p and (typeof(p) ~= "Instance" or p.Parent ~= nil) then table.insert(t, p) end end -- falsos do smoke passam
		return t
	end

	--- reserva um servidor novo e leva a sala inteira junta -> ok, erro
	function V.paraPartida(jogadores, dados)
		V.diag.chamadas += 1
		local ok, codigo = tentar("ReserveServer", function() return V.reservar(V.placeId) end)
		if not ok then V.diag.ultima = { ok = false, erro = codigo } return false, codigo end
		local ok2, err = tentar("TeleportAsync", function()
			local js = reais(jogadores)
			if #js == 0 then return "ninguem" end
			return V.teleportar(V.placeId, js, { codigo = codigo, dados = dados })
		end)
		V.diag.ultima = { ok = ok2, erro = not ok2 and err or nil, n = #jogadores, dados = dados }
		return ok2, not ok2 and err or nil
	end

	--- volta para um servidor público do lobby (o mesmo lugar, sem código) -> ok, erro
	function V.paraLobby(jogadores, dados)
		V.diag.chamadas += 1
		local ok, err = tentar("TeleportAsync", function()
			local js = reais(jogadores)
			if #js == 0 then return "ninguem" end
			return V.teleportar(V.placeId, js, { dados = dados })
		end)
		V.diag.ultima = { ok = ok, erro = not ok and err or nil, n = #jogadores, lobby = true }
		return ok, not ok and err or nil
	end

	--- TeleportInitFailed (o Roblox desistiu depois de TeleportAsync ter aceitado): fn(plr, resultado, mensagem)
	function V.aoFalhar(fn)
		local ok, sinal = pcall(function() return servico().TeleportInitFailed end)
		if ok and sinal then
			return sinal:Connect(function(plr, resultado, msg) fn(plr, tostring(resultado), msg) end)
		end
		return nil
	end

	return V
end

return Viagem
