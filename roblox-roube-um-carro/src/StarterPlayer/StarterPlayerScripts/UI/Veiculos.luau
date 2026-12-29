-- Concessionária / Loja de veículos (Story: ROUBE-E): lê o atributo Estoque ("id:preço:área,...") da área
-- concessionaria do mapa e compra com ComprarConcessionaria(carroId). Carros da área secreta só com SecretaLiberada.
local Veiculos = {}

function Veiculos.criar(ctx)
	local Tema, Fmt, Cat, Eco, Config = ctx.Tema, ctx.Formato, ctx.CarCatalog, ctx.Economia, ctx.Config
	local C = Tema.COR
	local f, corpo = ctx.moldura("Loja", ctx.t("tit_loja"), C.laranja, 600, 290)
	Tema.rotulo(corpo, { nome = "Dica", texto = ctx.t("loja_dica"), tam = 13, peso = "pesado", italico = true, cor = C.sub,
		size = UDim2.fromOffset(572, 22), pos = UDim2.fromOffset(0, 0), alinhar = Enum.TextXAlignment.Left })
	local lista, atualizar = ctx.lista(corpo, { size = UDim2.fromOffset(572, 214), pos = UDim2.fromOffset(0, 26), celula = UDim2.fromOffset(134, 156),
		largura = 566 })
	local vazio = Tema.rotulo(corpo, { nome = "Vazio", texto = ctx.t("loja_vazia"), tam = 15, peso = "pesado", italico = true, cor = C.sub,
		size = UDim2.fromOffset(400, 40), pos = UDim2.fromOffset(86, 110) })

	local function area()
		local mapa = workspace:FindFirstChild("Mapa")
		local areas = mapa and mapa:FindFirstChild("Areas")
		return areas and areas:FindFirstChild("concessionaria")
	end

	--- "id:preço:área,..." -> { { def, preco, area } }
	function Veiculos.estoque(s)
		local t = {}
		for item in string.gmatch(s or "", "[^,]+") do
			local id, preco, ar = string.match(item, "^([^:]+):([%d%.]+):?(.*)$")
			local def = id and Cat.get(id)
			if def then table.insert(t, { def = def, preco = tonumber(preco), area = ar ~= "" and ar or "concessionaria" }) end
		end
		return t
	end

	local function desenhar()
		for _, c in ipairs(lista:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		local a = area()
		local itens = Veiculos.estoque(a and a:GetAttribute("Estoque"))
		local liberada = ctx.jogador:GetAttribute("SecretaLiberada") == true
		for i, it in ipairs(itens) do
			local def = it.def
			local rar = Config.RARIDADES[def.raridade]
			local card = Tema.novo("Frame", { Name = "Item_" .. def.id, BackgroundColor3 = C.painel, LayoutOrder = i, BorderSizePixel = 0 }, lista)
			Tema.canto(card, 10)
			Tema.borda(card, rar.cor2 or rar.cor, 2)
			local faixa = Tema.novo("Frame", { Name = "Raridade", Size = UDim2.new(1, 0, 0, 20), BorderSizePixel = 0 }, card)
			Tema.canto(faixa, 8)
			Tema.pintarRaridade(Config, faixa, def.raridade)
			Tema.rotulo(faixa, { texto = Fmt.maiusculas(rar.nome), tam = 11, peso = "pesado", italico = true })
			Tema.miniCarro(card, def, 70, UDim2.new(0.5, 0, 0, 22), Vector2.new(0.5, 0))
			Tema.rotulo(card, { nome = "Nome", texto = def.nome, tam = 12, peso = "pesado", italico = true, size = UDim2.new(1, -8, 0, 16), pos = UDim2.fromOffset(4, 61) })
			Tema.rotulo(card, { nome = "Renda", texto = ctx.t("por_seg", Fmt.dinheiro(Eco.renda(def))), tam = 12, peso = "pesado", italico = true,
				cor = C.dinheiro, size = UDim2.new(1, -8, 0, 16), pos = UDim2.fromOffset(4, 79) })
			local bloqueado = it.area == "secreta" and not liberada
			local b = Tema.botao(card, { nome = "Comprar", texto = Fmt.dinheiro(it.preco or Eco.preco(def)), cor = C.verde, tamTexto = 15,
				size = UDim2.new(1, -12, 0, Tema.TOQUE), pos = UDim2.fromOffset(6, 101),
				aoClicar = function(bt)
					ctx.chamar("ComprarConcessionaria", { def.id }, function(ok)
						Tema.piscar(bt, ok and C.verde or C.vermelho)
						if not ok then Tema.tremer(bt) end
					end)
				end,
				aoBloqueado = function() ctx.notificar(ctx.t(bloqueado and "loja_secreta" or "sem_dinheiro"), "erro") end })
			if bloqueado then
				Tema.textoBotao(b, ctx.t("loja_bloqueado"))
				Tema.desabilitar(b, true)
			elseif (ctx.dados.dinheiro or 0) < (it.preco or 0) then
				Tema.desabilitar(b, true)
			end
			if it.area == "secreta" or (it.preco or 0) > 0 and def.raridade >= 6 then
				Tema.chip(card, { nome = "Selo", texto = bloqueado and "🔒" or "★", size = UDim2.fromOffset(24, 20), pos = UDim2.new(1, -4, 0, 24),
					ancora = Vector2.new(1, 0), cor = C.escuro, tam = 12 })
			end
		end
		atualizar(#itens)
		vazio.Visible = #itens == 0
	end
	Veiculos.desenhar = desenhar
	ctx.registrarPainel("Loja", { frame = f, w = 600, h = 290, aoAbrir = desenhar })
	ctx.aoMudar(function(o) if o == "estado" and ctx.painel == "Loja" then desenhar() end end)
end

return Veiculos
