-- Etiquetas da esteira, só no cliente (Story: ROUBE-E): substitui a etiqueta simples do servidor por um cartão com
-- faixa da raridade, preço, renda e botão COMPRAR (Comprar(unidadeId), com retorno verde/vermelho), brilho na cor da
-- raridade (Highlight; desligado no gráfico baixo) e contagem para o próximo carro no portal (atributo ProximoEm).
local Etiquetas = {}

function Etiquetas.criar(ctx)
	local Tema, Fmt, Cat, Eco, Config = ctx.Tema, ctx.Formato, ctx.CarCatalog, ctx.Economia, ctx.Config
	local C = Tema.COR
	local pasta = Tema.novo("Folder", { Name = "RoubeEtiquetas" }, ctx.jogador:WaitForChild("PlayerGui"))
	Etiquetas.pasta = pasta
	local porUnidade = {}

	local function remover(id)
		local e = porUnidade[id]
		if e then
			e.gui:Destroy()
			if e.brilho then e.brilho:Destroy() end
			porUnidade[id] = nil
		end
	end

	function Etiquetas.adicionar(m)
		local id = m:GetAttribute("UnidadeId")
		local def = Cat.get(m:GetAttribute("CarroId"))
		local pp = m.PrimaryPart
		if not id or not def or not pp or porUnidade[id] then return end
		local r = m:GetAttribute("Raridade") or def.raridade
		local rar = Config.RARIDADES[r]
		local velha = pp:FindFirstChild("Etiqueta")
		if velha then velha.Enabled = false end
		local gui = Tema.novo("BillboardGui", { Name = "Etiqueta_" .. id, Adornee = pp, Size = UDim2.fromOffset(190, 128), StudsOffset = Vector3.new(0, 8, 0),
			MaxDistance = 90, LightInfluence = 0, Active = true, AlwaysOnTop = false }, pasta)
		local card = Tema.fundo(Tema.novo("Frame", { Name = "Cartao", Position = UDim2.fromOffset(4, 14), Size = UDim2.new(1, -8, 1, -18) }, gui), rar.cor2 or rar.cor, 12)
		Tema.fita(gui, { nome = "Raridade", texto = Fmt.maiusculas(rar.nome), cor = rar.cor2 and C.escuro or rar.cor, w = 150, h = 26,
			pos = UDim2.fromOffset(20, 0), tamTexto = 14 })
		local secreto = r == Config.R.secreto
		Tema.rotulo(card, { nome = "Nome", texto = secreto and "???" or def.nome, tam = 16, peso = "pesado", italico = true, size = UDim2.new(1, -8, 0, 20),
			pos = UDim2.fromOffset(4, 16) })
		local preco = m:GetAttribute("Preco") or Eco.preco(def)
		Tema.rotulo(card, { nome = "Renda", texto = ctx.t("por_seg", Fmt.dinheiro(m:GetAttribute("Renda") or Eco.renda(def))), tam = 13, peso = "pesado",
			italico = true, cor = C.ouro, size = UDim2.new(1, -8, 0, 16), pos = UDim2.fromOffset(4, 36) })
		local b = Tema.botao(card, { nome = "Comprar", icone = "🛒", texto = Fmt.dinheiro(preco), cor = C.verde, tamTexto = 16,
			size = UDim2.new(1, -16, 0, Tema.TOQUE), pos = UDim2.fromOffset(8, 56),
			aoClicar = function(bt)
				Tema.textoBotao(bt, ctx.t("etq_aguarde"))
				ctx.chamar("Comprar", { id }, function(ok)
					Tema.piscar(bt, ok and C.verde or C.vermelho)
					Tema.textoBotao(bt, ok and ctx.t("etq_comprado") or Fmt.dinheiro(preco))
					if not ok then Tema.tremer(bt) end
				end)
			end,
			aoBloqueado = function() ctx.erro("sem_dinheiro") end })
		local brilho = nil
		if ctx.jogador:GetAttribute("Graficos") ~= "baixo" and r >= 2 then
			brilho = Tema.novo("Highlight", { Name = "BrilhoRaridade", Adornee = m, FillColor = rar.cor2 or rar.cor, FillTransparency = 0.82,
				OutlineColor = rar.cor2 or rar.cor, OutlineTransparency = 0.1, DepthMode = Enum.HighlightDepthMode.Occluded }, pasta)
		end
		porUnidade[id] = { gui = gui, botao = b, preco = preco, brilho = brilho }
		m.AncestryChanged:Connect(function() if not m.Parent then remover(id) end end)
		return gui
	end

	local function unidades()
		local mapa = workspace:FindFirstChild("Mapa")
		local est = mapa and mapa:FindFirstChild("Esteira")
		return est and est:FindFirstChild("Unidades"), est
	end

	-- contagem do próximo carro (portal da esteira)
	local cont, lCont = nil, nil
	local function ligar()
		local u, est = unidades()
		if not u then return false end
		for _, m in ipairs(u:GetChildren()) do Etiquetas.adicionar(m) end
		u.ChildAdded:Connect(function(m) task.defer(function() Etiquetas.adicionar(m) end) end)
		local portal = est:FindFirstChild("PortalNeonTopo", true)
		if portal then
			cont = Tema.novo("BillboardGui", { Name = "ProximoCarro", Adornee = portal, Size = UDim2.fromOffset(240, 44), StudsOffset = Vector3.new(0, 3, 0),
				MaxDistance = 200, LightInfluence = 0 }, pasta)
			local f = Tema.fundo(Tema.novo("Frame", { Name = "Fundo", Size = UDim2.fromScale(1, 1) }, cont), C.ouro, 10)
			lCont = Tema.rotulo(f, { nome = "Texto", texto = "", tam = 16, peso = "pesado", italico = true, cor = C.ouro })
		end
		Etiquetas.unidades = u
		return true
	end
	local ligado = ligar()
	ctx.on("Venda", function(v) if type(v) == "table" then remover(v.unidadeId) end end)
	ctx.aCada(function()
		if not ligado then ligado = ligar() return end
		if lCont then
			local prox = Etiquetas.unidades:GetAttribute("ProximoEm")
			lCont.Text = ctx.t("etq_proximo", tostring(math.max(0, math.ceil((prox or 0) - ctx.agora()))))
		end
		for _, e in pairs(porUnidade) do
			Tema.desabilitar(e.botao, (ctx.dados.dinheiro or 0) < e.preco)
		end
	end)
	Etiquetas.porUnidade = porUnidade
end

return Etiquetas
