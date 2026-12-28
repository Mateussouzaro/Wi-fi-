-- Dados: progresso salvo no DataStore, com proteção (Story: FACELESS-SISTEMAS). Regras (Shared/Progresso):
-- a sessão guarda só a DIFERENÇA e a soma dentro do UpdateAsync (lobby e partida podem estar abertos ao mesmo tempo); se a leitura
-- falhar o jogador joga normalmente e a diferença é somada quando o serviço voltar; nunca se grava um valor inteiro por cima.
local Dados = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Progresso = require(Shared.Progresso)

--- ctx = { loja (DataStore ou nil), esperar(s), spawn(fn), aoMudar(plr, dados) }
function Dados.criar(ctx)
	local D = { sessoes = {}, diag = { leituras = 0, gravacoes = 0, falhas = 0, compras = 0 } }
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
	--- o que vale agora: o salvo, mais o que está sendo gravado neste instante, mais o que ainda falta gravar
	local function atual(s) return Progresso.aplicar(s.voando and Progresso.aplicar(s.base, s.voando) or s.base, s.delta) end
	local function publicar(plr, s)
		local d = atual(s)
		if ctx.aoMudar then ctx.aoMudar(plr, d) end -- itens, saldo e roupa (Modules/Loja)
		if typeof(plr) ~= "Instance" then return end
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
		s.pronto = true
		publicar(plr, s)
		return s
	end
	--- a leitura da entrada falhou: tenta de novo mais tarde, sem travar (quem comprou algo não pode ficar sem ele até sair)
	local function reler(plr, s)
		if s.lido or s.salvando or not ctx.loja then return end
		local ok, d = pcall(function() return ctx.loja:GetAsync(chave(plr)) end)
		if ok and D.sessoes[plr] == s and not s.lido then
			s.base, s.lido = Progresso.sanear(d), true
			publicar(plr, s)
		end
	end
	--- dados atuais (o que estava salvo + o desta sessão)
	function D.de(plr) local s = D.sessoes[plr] return s and atual(s) or Progresso.sanear(nil) end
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
		local x = s.delta
		s.salvando, s.voando, s.delta = true, x, Progresso.delta() -- o que mudar enquanto grava vai para a próxima
		local ok, novo = tentar(function() return ctx.loja:UpdateAsync(chave(plr), function(velho) return Progresso.aplicar(velho, x) end) end)
		if ok then
			s.base, s.lido, s.voando = Progresso.sanear(novo), true, nil
			D.diag.gravacoes = D.diag.gravacoes + 1
		else -- devolve a diferença: nada se perde enquanto o servidor viver
			s.voando = nil
			Progresso.juntar(s.delta, x)
		end
		s.salvando = false
		publicar(plr, s)
		return ok
	end
	--- um recibo de compra do Roblox: soma uma vez só e grava já. compra = { id = PurchaseId, item, conta, n, troca }
	--- -> gravado? (só então o Roblox pode dar a compra por entregue), "novo" | "repetido" | nil (este recibo já tinha valido)
	function D.comprar(plr, compra)
		local espera, s = 0, D.sessoes[plr]
		while espera < C.ESPERA_COMPRA and (not s or not s.pronto) do -- o Roblox reenvia recibos logo que a pessoa entra, antes da leitura
			espera = espera + (esperar(0.2) or 0.2)
			s = D.sessoes[plr]
		end
		if not s or not s.pronto then return false end
		local como
		if not table.find(atual(s).pagos, compra.id) then
			como = Progresso.receber(atual(s), compra)
			table.insert(s.delta.compras, compra)
			D.diag.compras = D.diag.compras + 1
			publicar(plr, s) -- a pessoa usa na hora, mesmo que a gravação demore
		end
		for _ = 1, 2 do -- uma gravação que já estava em curso pode ter saído sem esta compra: a segunda leva
			espera = 0
			while s.salvando and espera < C.ESPERA_COMPRA do espera = espera + (esperar(0.2) or 0.2) end
			if table.find(s.base.pagos, compra.id) or not ctx.loja then break end
			D.salvar(plr)
		end
		return table.find(s.base.pagos, compra.id) ~= nil, como
	end
	function D.sair(plr)
		local s = D.sessoes[plr]
		for _ = 1, 50 do -- uma gravação em curso termina antes: o que ficou para a próxima vai junto
			if not s or not s.salvando then break end
			esperar(0.2)
		end
		D.salvar(plr)
		if D.sessoes[plr] == s then D.sessoes[plr] = nil end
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
		for plr, s in pairs(D.sessoes) do
			if s.pronto and not s.lido and agora >= (s.relerEm or 0) then
				s.relerEm = agora + C.RELER
				criar(function() reler(plr, s) end)
			end
		end
		D.ultimo = D.ultimo or agora
	end
	return D
end

return Dados
