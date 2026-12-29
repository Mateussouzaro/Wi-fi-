-- Teleporte: viagens entre o terminal e a partida (Story: LASTBUS-SALAS). Envolve o TeleportService com tentativas e espera crescente.
-- Servidor da turma: TeleportOptions.ReservedServerId (um GUID nosso: o primeiro teleporte cria o servidor e o mesmo id leva ao mesmo lugar);
-- a segunda tentativa usa o jeito antigo (ReserveServer), por segurança. Tudo que fala com o Roblox é INJETÁVEL: a sessão de testes e o
-- Studio não teleportam, então a viagem de verdade só se prova no jogo publicado.
local Relogio = require(script.Parent.Relogio)
local Teleporte = {}

--- ctx = { placeId, tentativas, espera (s, dobra), novoId() -> id, reservar(placeId) -> codigo, teleportar(placeId, jogadores, opcoes) }
---   opcoes = { id = ReservedServerId | codigo = ReservedServerAccessCode | servidor = ServerInstanceId | pronta = TeleportOptions, dados = tabela }
function Teleporte.criar(ctx)
	ctx = ctx or {}
	local V = { diag = { chamadas = 0, falhas = 0, repetidas = 0 } }
	local function servico() return game:GetService("TeleportService") end
	V.placeId = ctx.placeId or game.PlaceId
	V.tentativas = ctx.tentativas or 3
	V.espera = ctx.espera or 1.5
	V.novoId = ctx.novoId or function() return game:GetService("HttpService"):GenerateGUID(false) end
	V.reservar = ctx.reservar or function(placeId)
		local codigo = servico():ReserveServer(placeId)
		return codigo
	end
	V.teleportar = ctx.teleportar or function(placeId, jogadores, q)
		local o = q.pronta
		if not o then
			o = Instance.new("TeleportOptions")
			if q.id then
				o.ReservedServerId = q.id
			elseif q.codigo then
				o.ReservedServerAccessCode = q.codigo
			elseif q.servidor then
				o.ServerInstanceId = q.servidor
			end
			if q.dados then o:SetTeleportData(q.dados) end
		end
		servico():TeleportAsync(placeId, jogadores, o)
		return true
	end

	local function presentes(jogadores)
		local t = {}
		for _, p in ipairs(jogadores) do
			if p.Parent ~= nil then table.insert(t, p) end
		end
		return t
	end

	--- Chama montar(i) -> opções e teleporta quem ainda está aqui, até dar certo. -> ok, erro, opções usadas
	local function tentar(jogadores, montar)
		V.diag.chamadas = V.diag.chamadas + 1
		local err, espera = nil, V.espera
		for i = 1, V.tentativas do
			local js = presentes(jogadores)
			if #js == 0 then return true end
			local usadas
			local ok, r = pcall(function()
				usadas = montar(i)
				return V.teleportar(V.placeId, js, usadas)
			end)
			if ok and r then return true, nil, usadas end
			err = ok and "teleporte recusado" or tostring(r)
			V.diag.falhas, V.diag.erro = V.diag.falhas + 1, err
			if i < V.tentativas then
				Relogio.espera(espera)
				espera = espera * 2
			end
		end
		return false, err
	end

	--- Leva a turma junta para um servidor só dela. destino = o que uma viagem anterior devolveu (quem ficou para trás alcança os outros).
	--- -> ok, erro, destino
	function V.paraPartida(jogadores, dados, destino)
		destino = destino or { id = V.novoId() }
		local ok, err, usadas = tentar(jogadores, function(i)
			if i % 2 == 0 and destino.id then return { codigo = V.reservar(V.placeId), dados = dados } end -- outro servidor: é ele que vale daqui em diante
			return { id = destino.id, codigo = destino.codigo, dados = dados }
		end)
		return ok, err, usadas and { id = usadas.id, codigo = usadas.codigo } or destino
	end

	--- Para um terminal qualquer (servidor público deste lugar), todos juntos. -> ok, erro
	function V.paraTerminal(jogadores, dados)
		return tentar(jogadores, function() return { dados = dados } end)
	end

	--- Para o terminal onde a sala do código está. -> ok, erro
	function V.paraServidor(jogadores, servidor, dados)
		return tentar(jogadores, function() return { servidor = servidor, dados = dados } end)
	end

	local vezes = {}
	--- O Roblox desistiu de alguém depois de aceitar: tenta de novo para o MESMO destino. -> true enquanto ainda vale tentar
	function V.repetir(plr, resultado, placeId, opcoes)
		local r = string.gsub(string.gsub(tostring(resultado), "^Enum%.", ""), "^TeleportResult%.", "")
		if r == "IsTeleporting" then return true end
		local n = (vezes[plr] or 0) + 1
		vezes[plr] = n
		if n >= V.tentativas or not opcoes or not (r == "Failure" or r == "Flooded" or r == "GameFull") then
			vezes[plr] = nil
			return false
		end
		V.diag.repetidas = V.diag.repetidas + 1
		Relogio.espera(V.espera * (r == "Flooded" and 6 or n))
		if plr.Parent == nil then -- saiu do servidor: ou chegou lá ou foi embora
			vezes[plr] = nil
			return true
		end
		return (pcall(V.teleportar, placeId or V.placeId, { plr }, { pronta = opcoes }))
	end
	function V.esquece(plr) vezes[plr] = nil end

	--- fn(plr, resultado) quando não há mais o que tentar
	function V.aoFalhar(fn)
		return servico().TeleportInitFailed:Connect(function(plr, resultado, _, placeId, opcoes)
			if not V.repetir(plr, resultado, placeId, opcoes) then fn(plr, tostring(resultado)) end
		end)
	end
	return V
end

return Teleporte
