-- Viagem: viagens entre o lobby e a partida (Story: FACELESS-SISTEMAS). Envolve o TeleportService com tentativas e espera crescente.
-- Servidor reservado: TeleportOptions.ReservedServerId (um GUID nosso; o primeiro teleporte cria o servidor e o mesmo id leva ao mesmo
-- lugar), que a documentação recomenda desde que ReserveServer ficou obsoleto; a segunda tentativa usa o jeito antigo, por segurança.
-- As funções novoId/reservar/teleportar são INJETÁVEIS: testes e smoke trocam por stubs (a sessão de Luau Execution e o Studio não
-- teleportam; a viagem de verdade só se prova no jogo publicado).
local Viagem = {}

--- ctx = { placeId, tentativas, espera (s, dobra), esperar(s), novoId() -> id, reservar(placeId) -> codigo, teleportar(placeId, jogadores, opcoes) }
---   opcoes = { id = ReservedServerId | codigo = ReservedServerAccessCode | pronta = TeleportOptions, dados = tabela } (sem id nem codigo = servidor público)
function Viagem.criar(ctx)
	local V = { diag = { chamadas = 0, falhas = 0, repetidas = 0, ultima = nil } }
	local TS = nil
	local function servico()
		TS = TS or game:GetService("TeleportService")
		return TS
	end
	V.placeId = ctx.placeId or game.PlaceId
	V.tentativas = ctx.tentativas or 3
	V.espera = ctx.espera or 1.5
	V.esperar = ctx.esperar or function(s) task.wait(s) end
	V.novoId = ctx.novoId or function() return game:GetService("HttpService"):GenerateGUID(false) end
	V.reservar = ctx.reservar or function(placeId)
		local codigo = servico():ReserveServer(placeId)
		return codigo
	end
	V.teleportar = ctx.teleportar or function(placeId, jogadores, opcoes)
		local o = opcoes.pronta
		if not o then
			o = Instance.new("TeleportOptions")
			if opcoes.id then o.ReservedServerId = opcoes.id elseif opcoes.codigo then o.ReservedServerAccessCode = opcoes.codigo end
			if opcoes.dados then o:SetTeleportData(opcoes.dados) end
		end
		servico():TeleportAsync(placeId, jogadores, o)
		return true
	end

	--- chama fn(tentativa) até dar certo -> ok, valor | erro
	local function tentar(nome, fn)
		local err
		local espera = V.espera
		for i = 1, V.tentativas do
			local ok, r = pcall(fn, i)
			if ok and r ~= nil and r ~= false then return true, r end
			err = ok and (nome .. " devolveu " .. tostring(r)) or tostring(r)
			V.diag.falhas = V.diag.falhas + 1
			if i < V.tentativas then
				V.esperar(espera)
				espera = espera * 2
			end
		end
		return false, err
	end

	local function reais(jogadores)
		local t = {}
		for _, p in ipairs(jogadores) do if p and (typeof(p) ~= "Instance" or p.Parent ~= nil) then table.insert(t, p) end end -- falsos do smoke passam
		return t
	end

	--- leva o grupo junto para um servidor reservado; id = o que uma viagem anterior devolveu (quem ficou para trás alcança os amigos): um
	--- ReservedServerId ou { codigo = ReservedServerAccessCode } -> ok, erro, id
	function V.paraPartida(jogadores, dados, id)
		V.diag.chamadas = V.diag.chamadas + 1
		id = id or V.novoId()
		local usado = id
		local ok, err = tentar("TeleportAsync", function(i)
			local js = reais(jogadores)
			if #js == 0 then return "ninguem" end
			if i % 2 == 0 and type(id) ~= "table" then -- o jeito antigo cria outro servidor: é ele que vale daqui em diante
				usado = { codigo = V.reservar(V.placeId) }
			else
				usado = id
			end
			return V.teleportar(V.placeId, js, type(usado) == "table" and { codigo = usado.codigo, dados = dados } or { id = usado, dados = dados })
		end)
		if not ok then usado = id end
		V.diag.ultima = { ok = ok, erro = not ok and err or nil, n = #jogadores, dados = dados, id = usado }
		return ok, not ok and err or nil, usado
	end

	--- volta para um servidor público do lobby (o mesmo lugar, sem código) -> ok, erro
	function V.paraLobby(jogadores, dados)
		V.diag.chamadas = V.diag.chamadas + 1
		local ok, err = tentar("TeleportAsync", function()
			local js = reais(jogadores)
			if #js == 0 then return "ninguem" end
			return V.teleportar(V.placeId, js, { dados = dados })
		end)
		V.diag.ultima = { ok = ok, erro = not ok and err or nil, n = #jogadores, lobby = true }
		return ok, not ok and err or nil
	end

	local vezes = setmetatable({}, { __mode = "k" })
	--- o Roblox desistiu de um jogador depois de TeleportAsync ter aceitado: tenta de novo para o MESMO destino (as opções vêm no evento)
	--- -> true enquanto ainda vale tentar; false = desista e avise
	function V.repetir(plr, resultado, placeId, opcoes)
		local r = tostring(resultado):gsub("^Enum%.TeleportResult%.", ""):gsub("^TeleportResult%.", "")
		if r == "IsTeleporting" then return true end -- já está indo
		local n = (vezes[plr] or 0) + 1
		vezes[plr] = n
		if n >= V.tentativas or not opcoes or not (r == "Failure" or r == "Flooded" or r == "GameFull") then
			vezes[plr] = nil
			return false
		end
		V.diag.repetidas = V.diag.repetidas + 1
		V.esperar(V.espera * (r == "Flooded" and 6 or n))
		if #reais({ plr }) == 0 then return true end -- saiu do servidor: ou chegou lá ou foi embora
		return (pcall(V.teleportar, placeId or V.placeId, { plr }, { pronta = opcoes }))
	end

	--- fn(plr, resultado, mensagem) quando não há mais o que tentar -> conexão ou nil
	function V.aoFalhar(fn)
		local ok, sinal = pcall(function() return servico().TeleportInitFailed end)
		if not ok or not sinal then return nil end
		return sinal:Connect(function(plr, resultado, msg, placeId, opcoes)
			if not V.repetir(plr, resultado, placeId, opcoes) then fn(plr, tostring(resultado), msg) end
		end)
	end

	return V
end

return Viagem
