-- Dados: progresso salvo no DataStore, com proteção (Story: FACELESS-SISTEMAS). Regras (Shared/Progresso):
-- a sessão guarda só a DIFERENÇA e a soma dentro do UpdateAsync (lobby e partida podem estar abertos ao mesmo tempo); se a leitura
-- falhar o jogador joga normalmente e a diferença é somada quando o serviço voltar; nunca se grava um valor inteiro por cima.
local Dados = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Progresso = require(Shared.Progresso)

--- ctx = { loja (DataStore ou nil), esperar(s), spawn(fn) }
function Dados.criar(ctx)
	local D = { sessoes = {}, diag = { leituras = 0, gravacoes = 0, falhas = 0 } }
	local C = Config.DADOS
	local esperar, criar = ctx.esperar or task.wait, ctx.spawn or task.spawn

	local function tentar(fn)
		local espera = C.ESPERA
		for i = 1, C.TENTATIVAS do
			local ok, r = pcall(fn)
			if ok then return true, r end
			D.diag.falhas = D.diag.falhas + 1
			if i == C.TENTATIVAS then return false, r end
			esperar(espera)
			espera = espera * 2
		end
		return false
	end
	local function chave(plr) return "j_" .. string.format("%.0f", plr.UserId) end
	local function publicar(plr, s)
		if typeof(plr) ~= "Instance" then return end
		local d = Progresso.aplicar(s.base, s.delta)
		plr:SetAttribute("Fichas", d.fichas)
		plr:SetAttribute("Fugas", d.fugas)
		plr:SetAttribute("Salvo", s.lido)
		local docs = {}
		for k in pairs(d.docs) do table.insert(docs, k) end
		table.sort(docs)
		plr:SetAttribute("Docs", table.concat(docs, ",")) -- o arquivo do hotel no menu
	end

	--- carrega (nunca trava o jogo: sem resposta, começa do padrão e tenta somar depois)
	function D.carregar(plr)
		local s = { base = Progresso.sanear(nil), delta = Progresso.delta(), lido = false }
		D.sessoes[plr] = s
		if ctx.loja then
			local ok, d = tentar(function() return ctx.loja:GetAsync(chave(plr)) end)
			D.diag.leituras = D.diag.leituras + 1
			if ok then s.base, s.lido = Progresso.sanear(d), true end
		end
		publicar(plr, s)
		return s
	end
	--- dados atuais (o que estava salvo + o desta sessão)
	function D.de(plr) local s = D.sessoes[plr] return s and Progresso.aplicar(s.base, s.delta) or Progresso.sanear(nil) end
	--- muda a diferença desta sessão: fn(delta)
	function D.mudar(plr, fn)
		local s = D.sessoes[plr]
		if not s then return false end
		fn(s.delta)
		publicar(plr, s)
		return true
	end
	--- configurações vindas do cliente: qualquer coisa estranha vira o padrão -> aceito?
	function D.configurar(plr, v)
		if type(v) ~= "table" then return false end
		local c = Progresso.config(v)
		if typeof(plr) == "Instance" then plr:SetAttribute("ReduzirSustos", c.reduzir) end
		return D.mudar(plr, function(x) x.config = c end)
	end
	--- soma a diferença no armazenamento -> salvou?
	function D.salvar(plr)
		local s = D.sessoes[plr]
		if not s or not ctx.loja or s.salvando or Progresso.vazio(s.delta) then return s ~= nil and Progresso.vazio(s.delta) end
		s.salvando = true
		local x = s.delta
		s.delta = Progresso.delta() -- o que mudar enquanto grava vai para a próxima
		local ok, novo = tentar(function() return ctx.loja:UpdateAsync(chave(plr), function(velho) return Progresso.aplicar(velho, x) end) end)
		if ok then
			s.base, s.lido = Progresso.sanear(novo), true
			D.diag.gravacoes = D.diag.gravacoes + 1
		else -- devolve a diferença: nada se perde enquanto o servidor viver
			local y = s.delta
			for _, k in ipairs({ "fichas", "fugas", "partidas" }) do y[k] = y[k] + x[k] end
			for k in pairs(x.docs) do y.docs[k] = true end
			for k, t in pairs(x.tempos) do y.tempos[k] = math.min(y.tempos[k] or math.huge, t) end
			y.config = y.config or x.config
		end
		s.salvando = false
		publicar(plr, s)
		return ok
	end
	function D.sair(plr)
		D.salvar(plr)
		D.sessoes[plr] = nil
	end
	--- desligando o servidor: grava todos em paralelo
	function D.fechar()
		local falta = 0
		for plr in pairs(D.sessoes) do
			falta = falta + 1
			criar(function()
				pcall(D.salvar, plr)
				falta = falta - 1
			end)
		end
		local t = 0
		while falta > 0 and t < 25 do t = t + esperar(0.2) end
	end
	function D.passo(agora)
		if agora - (D.ultimo or agora) >= C.AUTO then
			D.ultimo = agora
			for plr in pairs(D.sessoes) do criar(function() pcall(D.salvar, plr) end) end
		end
		D.ultimo = D.ultimo or agora
	end
	return D
end

return Dados
