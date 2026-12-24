-- Melhorias da garagem (Story: ROUBE-E): cada upgrade com ícone, nível, custo e botão (ComprarUpgrade(tipo, itemId)).
-- Os custos são as mesmas funções puras do servidor (Shared/Economia); o servidor confere tudo de novo.
-- Abre pelo botão do HUD e pelo botão MELHORIAS da garagem (prompt "Prompt" em BotaoUpgrade).
local UpgradesUI = {}

function UpgradesUI.criar(ctx)
	local Tema, Fmt, Eco, Config = ctx.Tema, ctx.Formato, ctx.Economia, ctx.Config
	local C = Tema.COR
	local U = Config.UPGRADES
	local f, corpo = ctx.moldura("Melhorias", ctx.t("tit_melhorias"), C.verde, 600, 290)

	-- tipo -> { ícone, cor, nível atual, máximo, custo, itemId }
	local function info(tipo)
		local d = ctx.dados
		local up = d.upgrades or {}
		local agora = ctx.agora()
		if tipo == "vaga" then
			local n = (up.vagas or 6) + 1
			local teto = d.tetoVagas or Eco.tetoVagas(up.expansao or 0)
			return "🅿️", C.azul, up.vagas or 6, U.VAGAS_MAX, n <= teto and Eco.custoVaga(n) or nil
		elseif tipo == "expansao" then
			return "🏗️", C.laranja, up.expansao or 0, #U.EXPANSAO, Eco.custoExpansao(up.expansao or 0)
		elseif tipo == "portao" then
			return "🚪", C.ciano, up.portao or 0, #U.PORTAO, Eco.custoPortao(up.portao or 0)
		elseif tipo == "bonusRenda" then
			return "📈", C.verde, up.bonusRenda or 0, U.BONUS_RENDA_MAX, Eco.custoBonusRenda(up.bonusRenda or 0)
		elseif tipo == "escudo" then
			local ativo = (d.escudoAte or 0) > agora
			return "🛡️", C.roxo, ativo and 1 or 0, 1, Eco.custoEscudo(d.rendaPorSeg or 0), nil, ativo
		elseif tipo == "iluminacao" then
			local prox = U.ILUMINACAO[(up.iluminacao or 0) + 1]
			return "💡", C.rosa, up.iluminacao or 0, #U.ILUMINACAO, prox and prox.custo, prox and prox.id
		else
			local n, prox = 0, nil
			for _, it in ipairs(U.DECORACAO) do
				if (up.decoracao or {})[it.id] then n = n + 1 elseif not prox then prox = it end
			end
			return "🎀", C.ouro, n, #U.DECORACAO, prox and prox.custo, prox and prox.id
		end
	end

	local TIPOS = { "vaga", "expansao", "portao", "bonusRenda", "escudo", "iluminacao", "decoracao" }
	local lista, atualizar = ctx.lista(corpo, { size = UDim2.fromOffset(572, 240), altItem = 56, gap = 6 })
	atualizar(#TIPOS)
	local linhas = {}
	for i, tipo in ipairs(TIPOS) do
		local icone, cor = info(tipo)
		local row = Tema.novo("Frame", { Name = "Upg_" .. tipo, BackgroundColor3 = C.painel, BorderSizePixel = 0, LayoutOrder = i,
			Size = UDim2.new(1, -10, 0, 56) }, lista)
		Tema.canto(row, 10)
		Tema.borda(row, C.linha, 1.5)
		local bola = Tema.novo("Frame", { Name = "Icone", BackgroundColor3 = cor, Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(6, 6) }, row)
		Tema.canto(bola, 22)
		Tema.borda(bola, C.escuro, 2)
		Tema.rotulo(bola, { texto = icone, tam = 22, contorno = false })
		Tema.rotulo(row, { nome = "Nome", texto = ctx.t("upg_" .. tipo), tam = 15, peso = "pesado", italico = true, size = UDim2.fromOffset(220, 22),
			pos = UDim2.fromOffset(58, 6), alinhar = Enum.TextXAlignment.Left })
		Tema.rotulo(row, { nome = "Desc", texto = ctx.t("upg_" .. tipo .. "_d"), tam = 11, cor = C.sub, contorno = false, size = UDim2.fromOffset(220, 18),
			pos = UDim2.fromOffset(58, 30), alinhar = Enum.TextXAlignment.Left })
		local _, lNivel = Tema.chip(row, { nome = "Nivel", size = UDim2.fromOffset(84, 26), pos = UDim2.fromOffset(292, 15), cor = C.escuro, borda = cor,
			tam = 12, peso = "pesado", italico = true })
		local b = Tema.botao(row, { nome = "Comprar", texto = "", cor = C.verde, size = UDim2.fromOffset(160, Tema.TOQUE),
			pos = UDim2.new(1, -6, 0.5, 0), ancora = Vector2.new(1, 0.5), tamTexto = 15,
			aoClicar = function(bt)
				local _, _, _, _, _, item = info(tipo)
				local args = { tipo }
				if item then table.insert(args, item) end
				ctx.chamar("ComprarUpgrade", args, function(ok)
					Tema.piscar(bt, ok and C.verde or C.vermelho)
					if ok then ctx.som("upgrade") end
				end)
			end,
			aoBloqueado = function()
				local _, _, _, _, custo, _, ativo = info(tipo)
				ctx.erro((custo == nil or ativo) and "maximo" or "sem_dinheiro")
			end })
		linhas[tipo] = { nivel = lNivel, botao = b }
	end

	local function desenhar()
		for tipo, l in pairs(linhas) do
			local _, _, nivel, max, custo, _, ativo = info(tipo)
			l.nivel.Text = ctx.t("upg_nivel", nivel, max)
			if ativo then
				Tema.textoBotao(l.botao, ctx.t("upg_ativo"))
				Tema.desabilitar(l.botao, true)
			elseif custo == nil then
				Tema.textoBotao(l.botao, ctx.t("upg_maximo"))
				Tema.desabilitar(l.botao, true)
			else
				Tema.textoBotao(l.botao, Fmt.dinheiro(custo))
				Tema.desabilitar(l.botao, (ctx.dados.dinheiro or 0) < custo)
			end
		end
	end
	UpgradesUI.desenhar = desenhar
	ctx.registrarPainel("Melhorias", { frame = f, w = 600, h = 290, aoAbrir = desenhar })
	ctx.aoMudar(function(o) if o == "estado" or o == "inicio" then desenhar() end end)
	local PPS = game:GetService("ProximityPromptService")
	PPS.PromptTriggered:Connect(function(p)
		if p.Parent and p.Parent.Name == "BotaoUpgrade" then ctx.abrir("Melhorias") end
	end)
end

return UpgradesUI
