-- Inventário (Story: ROUBE-E): carros da garagem com raridade, renda e vaga; ordenar por renda / raridade / nome;
-- atalho para o painel de raridades. Estado vazio com dica. Dados: ctx.dados.carros (Estado do servidor).
local Inventario = {}

local ORDENS = { "renda", "raridade", "nome" }

function Inventario.criar(ctx)
	local Tema, Fmt, Cat, Eco, Config = ctx.Tema, ctx.Formato, ctx.CarCatalog, ctx.Economia, ctx.Config
	local C = Tema.COR
	local f, corpo = ctx.moldura("Inventario", ctx.t("tit_inventario"), C.azul, 600, 290)
	local _, lVagas = Tema.chip(corpo, { nome = "Vagas", size = UDim2.fromOffset(104, 30), pos = UDim2.fromOffset(0, 8), tam = 13, peso = "pesado",
		italico = true, borda = C.neon, cor = C.painel })
	local _, lRenda = Tema.chip(corpo, { nome = "RendaTotal", size = UDim2.fromOffset(140, 30), pos = UDim2.fromOffset(112, 8), tam = 13, peso = "pesado",
		italico = true, borda = C.dinheiro, cor = C.painel, corTexto = C.dinheiro })
	local ordem = 1
	local desenhar
	local bOrdem = Tema.botao(corpo, { nome = "Ordenar", texto = "", cor = C.ciano, size = UDim2.fromOffset(150, Tema.TOQUE),
		pos = UDim2.fromOffset(282, 0), tamTexto = 13, aoClicar = function()
			ordem = ordem % #ORDENS + 1
			desenhar()
		end })
	Tema.botao(corpo, { nome = "Raridades", texto = ctx.t("inv_raridades"), cor = C.roxo, size = UDim2.fromOffset(132, Tema.TOQUE),
		pos = UDim2.fromOffset(440, 0), tamTexto = 13, aoClicar = function() ctx.abrir("Raridades") end })
	local lista, atualizar = ctx.lista(corpo, { size = UDim2.fromOffset(572, 186), pos = UDim2.fromOffset(0, 54), celula = UDim2.fromOffset(134, 112),
		largura = 566 })
	local vazio = Tema.rotulo(corpo, { nome = "Vazio", texto = ctx.t("inv_vazio"), tam = 15, peso = "pesado", italico = true, quebra = true,
		cor = C.sub, size = UDim2.fromOffset(420, 80), pos = UDim2.fromOffset(76, 100) })

	function desenhar()
		for _, c in ipairs(lista:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		local itens = {}
		for uid, c in pairs(ctx.dados.carros or {}) do
			local def = Cat.get(c.id)
			if def then table.insert(itens, { uid = uid, def = def, vaga = c.vaga or 0, renda = Eco.renda(def) }) end
		end
		local o = ORDENS[ordem]
		table.sort(itens, function(a, b)
			if o == "nome" then return a.def.nome < b.def.nome end
			if o == "raridade" and a.def.raridade ~= b.def.raridade then return a.def.raridade > b.def.raridade end
			if a.renda ~= b.renda then return a.renda > b.renda end
			return a.vaga < b.vaga
		end)
		local total = 0
		for i, it in ipairs(itens) do
			total += it.renda
			local rar = Config.RARIDADES[it.def.raridade]
			local card = Tema.novo("Frame", { Name = "Carro_" .. i, BackgroundColor3 = C.painel, LayoutOrder = i, BorderSizePixel = 0 }, lista)
			Tema.canto(card, 10)
			Tema.borda(card, rar.cor2 or rar.cor, 2)
			local faixa = Tema.novo("Frame", { Name = "Raridade", Size = UDim2.new(1, 0, 0, 20), BorderSizePixel = 0 }, card)
			Tema.canto(faixa, 8)
			Tema.pintarRaridade(Config, faixa, it.def.raridade)
			Tema.rotulo(faixa, { texto = ctx.Formato.maiusculas(rar.nome), tam = 11, peso = "pesado", italico = true })
			Tema.miniCarro(card, it.def, 74, UDim2.new(0.5, 0, 0, 24), Vector2.new(0.5, 0))
			Tema.rotulo(card, { nome = "Nome", texto = it.def.nome, tam = 12, peso = "pesado", italico = true, size = UDim2.new(1, -8, 0, 16),
				pos = UDim2.fromOffset(4, 66) })
			Tema.rotulo(card, { nome = "Renda", texto = ctx.t("por_seg", Fmt.dinheiro(it.renda)), tam = 12, peso = "pesado", italico = true,
				cor = C.dinheiro, size = UDim2.new(0.6, -4, 0, 18), pos = UDim2.fromOffset(4, 88), alinhar = Enum.TextXAlignment.Left })
			Tema.rotulo(card, { nome = "Vaga", texto = ctx.t("inv_vaga", it.vaga), tam = 11, cor = C.sub, contorno = false,
				size = UDim2.new(0.4, -4, 0, 18), pos = UDim2.new(0.6, 0, 0, 88), alinhar = Enum.TextXAlignment.Right })
		end
		atualizar(#itens)
		vazio.Visible = #itens == 0
		lVagas.Text = ctx.t("inv_vagas", #itens, (ctx.dados.upgrades or {}).vagas or 6)
		lRenda.Text = ctx.t("inv_renda", Fmt.dinheiro(ctx.dados.rendaPorSeg or total))
		Tema.textoBotao(bOrdem, ctx.t("inv_ordenar", ctx.t("ordem_" .. o)))
	end
	Inventario.desenhar = desenhar
	ctx.registrarPainel("Inventario", { frame = f, w = 600, h = 290, aoAbrir = desenhar })
	ctx.aoMudar(function(o) if o == "estado" and ctx.painel == "Inventario" then desenhar() end end)
	desenhar()
end

return Inventario
