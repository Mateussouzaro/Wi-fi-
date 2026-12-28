-- Loja: o lado do servidor de "Achados e perdidos" (Story: FACELESS-LOJA). Quem cobra é a janela do Roblox; quem concede é daqui, e só com o recibo que o
-- Roblox manda AO SERVIDOR (ProcessReceipt). O recibo só é dado por entregue depois de gravado (Dados.comprar), então uma compra nunca se perde e nunca
-- vale duas vezes. O aparelho só pede; o que cada pessoa tem sai nos atributos Itens, Saldo_<conta> e Pele.
local Loja = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Regra = require(Shared.LojaRegra)
local AdminRegra = require(Shared.AdminRegra)
local CL = Config.LOJA

--- ctx = o do Boot (jogadores, porId, agora, spawn, Dados, partida ou lobby) + { produtos = Ids.produtos, mercado (trocável nos testes) }
function Loja.criar(ctx)
	local S = { catalogo = Regra.catalogo(ctx.produtos, CL), aberta = Regra.vende(ctx.produtos, CL), diag = { recibos = 0, entregues = 0, repetidas = 0, pendentes = 0, usos = 0, recusados = 0, leituras = 0 } }
	local gente = {} -- jogador -> { dados, itens (tudo que vale agora), testes, limite }
	local porProduto, porChave = {}, {}
	for _, x in ipairs(S.catalogo) do
		porChave[x.chave] = x
		if x.id then porProduto[x.id] = x end
	end

	local function dono() return ctx.partida or ctx.lobby end
	local function enviar(plr, ev) dono().enviar(plr, ev) end
	local function attr(plr, k, v) if typeof(plr) == "Instance" and plr:GetAttribute(k) ~= v then plr:SetAttribute(k, v) end end
	local function de(plr)
		local g = gente[plr]
		if not g then
			g = { dados = nil, itens = {}, testes = {}, pele = "propria" }
			gente[plr] = g
		end
		return g
	end

	--- junta o que está salvo, os passes do Roblox e os testes dos admins e publica
	function S.refazer(plr)
		local g = de(plr)
		local itens = {}
		for k in pairs(g.dados and g.dados.itens or {}) do itens[k] = true end
		for chave, it in pairs(CL.ITENS) do
			if not it.gratis and ctx.passes and ctx.passes.tem(plr, chave) then itens[chave] = true end
			if g.testes[chave] then itens[chave] = true end
		end
		g.itens = itens
		attr(plr, "Itens", Regra.texto(itens))
		for _, conta in ipairs({ "renascer", "pilhas" }) do attr(plr, "Saldo_" .. conta, S.saldo(plr, conta)) end
		local pele = Regra.pele(itens, g.dados and g.dados.config.pele or "propria")
		if pele ~= g.pele then
			g.pele = pele
			attr(plr, "Pele", pele)
			if S.aoVestir then S.aoVestir(plr, pele) end
		end
		if S.aoMudar then S.aoMudar(plr) end
	end
	--- os dados salvos mudaram (Dados.aoMudar)
	function S.dados(plr, d)
		de(plr).dados = d
		S.refazer(plr)
	end
	--- esta pessoa tem o item agora?
	function S.tem(plr, chave) return gente[plr] ~= nil and gente[plr].itens[chave] == true end
	function S.pele(plr) return gente[plr] and gente[plr].pele or "propria" end
	--- tudo o que esta pessoa tem, como no atributo Itens (para copiar em quem a imita)
	function S.texto(plr) return gente[plr] and Regra.texto(gente[plr].itens) or "" end
	--- quantos avulsos sobram
	function S.saldo(plr, conta)
		local g = gente[plr]
		return g and g.dados and g.dados.saldo[conta] or 0
	end
	--- gasta um avulso -> tinha?
	function S.gastar(plr, conta)
		if S.saldo(plr, conta) <= 0 then return false end
		ctx.Dados.mudar(plr, function(x) x.saldo[conta] = x.saldo[conta] - 1 end)
		S.diag.usos = S.diag.usos + 1
		ctx.spawn(function() ctx.Dados.salvar(plr) end)
		return true
	end
	function S.vende(chave) return porChave[chave] ~= nil and porChave[chave].id ~= nil end
	function S.sair(plr) gente[plr] = nil end

	--- a compra chegou: conta à pessoa e usa na hora o que ela comprou caída
	local function entregar(plr, x, como)
		S.diag.entregues = S.diag.entregues + 1
		if como == "repetido" then S.diag.repetidas = S.diag.repetidas + 1 end
		enviar(plr, { tipo = "loja", como = como, chave = x.chave, n = como == "repetido" and x.preco * CL.DEVOLVE or x.n })
		if x.conta == "renascer" then S.renascer(plr) end
	end
	--- recibo do Roblox -> decisão. Pode chegar mais de uma vez, em qualquer servidor e logo que a pessoa entra
	function S.recibo(info)
		local D = Enum.ProductPurchaseDecision
		S.diag.recibos = S.diag.recibos + 1
		local x, plr = porProduto[info.ProductId], ctx.porId(info.PlayerId)
		if not x or not plr then return D.NotProcessedYet end
		local gravado, como = ctx.Dados.comprar(plr, { id = tostring(info.PurchaseId), item = x.chave, conta = x.conta, n = x.n, troca = x.preco * CL.DEVOLVE })
		if como then entregar(plr, x, como) end
		if not gravado then
			S.diag.pendentes = S.diag.pendentes + 1
			return D.NotProcessedYet -- o Roblox reenvia; o recibo repetido não soma de novo
		end
		return D.PurchaseGranted
	end
	if S.aberta then
		local mercado = ctx.mercado or game:GetService("MarketplaceService")
		mercado.ProcessReceipt = function(info)
			local ok, r = pcall(S.recibo, info)
			if ok then return r end
			warn("[Loja] recibo: " .. tostring(r))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end

	--- levanta quem está caído (ou ficou para trás) com um renascimento avulso -> levantou?
	function S.renascer(plr)
		local P = ctx.partida
		if not P or not P.podeRenascer(plr) or S.saldo(plr, "renascer") <= 0 then return false end
		if not P.renascer(plr) then return false end
		S.gastar(plr, "renascer")
		return true
	end

	local ACOES = {
		loja_fichas = function(plr, v) -- avulso pago com as fichas ganhas no jogo
			local x, g = type(v) == "string" and porChave[v] or nil, de(plr)
			if not x or not x.fichas or not x.conta or not g.dados then return false end
			if g.dados.fichas < x.fichas then
				enviar(plr, { tipo = "loja", como = "sem_fichas", chave = v, n = x.fichas - g.dados.fichas })
				return false
			end
			ctx.Dados.mudar(plr, function(d)
				d.fichas = d.fichas - x.fichas
				d.saldo[x.conta] = d.saldo[x.conta] + x.n
			end)
			ctx.spawn(function() ctx.Dados.salvar(plr) end)
			enviar(plr, { tipo = "loja", como = "novo", chave = v, n = x.n })
			return true
		end,
		loja_teste = function(plr, v) -- só admins: experimentar de graça, até sair do servidor
			local x = type(v) == "string" and porChave[v] or nil
			if not x or x.gratis or not AdminRegra.eh(plr.UserId, Config.ADMIN.IDS) then return false end
			local g = de(plr)
			if x.conta then
				ctx.Dados.mudar(plr, function(d) d.saldo[x.conta] = d.saldo[x.conta] + x.n end)
			else
				g.testes[v] = not g.testes[v] or nil
				S.refazer(plr)
			end
			enviar(plr, { tipo = "loja", como = (x.conta or g.testes[v]) and "teste" or "teste_fim", chave = v, n = x.n })
			return true
		end,
		renascer = function(plr) return S.renascer(plr) end,
		renascer_espera = function(plr) return ctx.partida ~= nil and ctx.partida.esperarCompra(plr) end, -- abriu a janela de compra: a partida espera um pouco
		renascer_nao = function(plr) return ctx.partida ~= nil and ctx.partida.cancelarCompra(plr) end, -- fechou a janela sem comprar
		desistir = function(plr) return ctx.partida ~= nil and ctx.partida.desistir(plr) end,
	}
	--- este pedido é daqui?
	function S.cuida(nome) return nome ~= nil and ACOES[nome] ~= nil end
	--- pedido do cliente (remoto Acao) -> aceito?
	function S.acao(plr, nome, v)
		local g, agora = de(plr), ctx.agora()
		local l = g.limite
		if not l or agora - l.t > 1 then
			l = { t = agora, n = 0 }
			g.limite = l
		end
		l.n = l.n + 1
		local ok = l.n <= CL.PEDIDOS and ACOES[nome](plr, v) == true
		if not ok then S.diag.recusados = S.diag.recusados + 1 end
		return ok
	end

	local proxima, mudo = 0, {}
	--- radar: quem tem recebe onde ELE está, poucas vezes por segundo e só de perto; longe ou escondido, um aviso de silêncio e mais nada
	function S.passo()
		local agora, M = ctx.agora(), ctx.monstro
		if not M or not ctx.partida or agora < proxima then return end
		proxima = agora + CL.RADAR.PASSO
		local anda = ctx.partida.r.fase == "JOGANDO" and M.ia.estado ~= "OCULTO"
		for _, plr in ipairs(ctx.jogadores()) do
			if S.tem(plr, "radar") then
				local h = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if anda and h and ctx.partida.emJogo(plr) and Regra.noRadar((M.pos - h.Position).Magnitude, CL) then
					mudo[plr] = nil
					S.diag.leituras = S.diag.leituras + 1
					enviar(plr, { tipo = "radar", pos = M.pos })
				elseif not mudo[plr] then
					mudo[plr] = true
					enviar(plr, { tipo = "radar" })
				end
			end
		end
		for plr in pairs(mudo) do if not gente[plr] then mudo[plr] = nil end end
	end
	return S
end

return Loja
