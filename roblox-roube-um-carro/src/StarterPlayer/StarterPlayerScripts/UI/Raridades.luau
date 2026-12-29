-- Painel de raridades (Story: ROUBE-E): as 8 raridades com cor, chance na esteira (já com o evento atual) e renda base.
-- Raridades.linhas(ctx, pai, alto) também desenha a versão compacta do menu principal.
local Raridades = {}

--- Desenha as 8 linhas em 2 colunas dentro de `pai` (w × h). Devolve a função que reatualiza as chances.
function Raridades.grade(ctx, pai, w: number, h: number, compacto: boolean?)
	local Tema, Fmt, Config = ctx.Tema, ctx.Formato, ctx.Config
	local C = Tema.COR
	local cols = compacto and 1 or 2
	local por = math.ceil(#Config.RARIDADES / cols)
	local gap = compacto and 4 or 6
	local cw, ch = (w - (cols - 1) * 10) / cols, (h - (por - 1) * gap) / por
	local chances = {}
	for r, rar in ipairs(Config.RARIDADES) do
		local col, lin = math.floor((r - 1) / por), (r - 1) % por
		local card = Tema.novo("Frame", { Name = "Raridade_" .. rar.id, BackgroundColor3 = C.painel, BorderSizePixel = 0,
			Position = UDim2.fromOffset(col * (cw + 10), lin * (ch + gap)), Size = UDim2.fromOffset(cw, ch) }, pai)
		Tema.canto(card, 8)
		Tema.borda(card, rar.cor2 or rar.cor, compacto and 1.5 or 2)
		local q = ch - 8
		local sw = Tema.novo("Frame", { Name = "Cor", Size = UDim2.fromOffset(q, q), Position = UDim2.fromOffset(4, 4), BorderSizePixel = 0 }, card)
		Tema.canto(sw, 6)
		Tema.pintarRaridade(Config, sw, r)
		Tema.rotulo(sw, { texto = tostring(r), tam = compacto and 11 or 16, peso = "pesado", italico = true })
		local nomeW = compacto and (cw - q - 70) or (cw - q - 100)
		Tema.rotulo(card, { nome = "Nome", texto = Fmt.maiusculas(rar.nome), tam = compacto and 11 or 14, peso = "pesado", italico = true,
			cor = rar.cor2 or rar.cor, contorno = 2, size = UDim2.new(0, nomeW, compacto and 1 or 0.55, 0), pos = UDim2.fromOffset(q + 10, 0),
			alinhar = Enum.TextXAlignment.Left })
		if not compacto then
			local sub = rar.soEvento and ctx.t("rar_so_evento") or ctx.t("rar_renda", Fmt.dinheiro(rar.rendaBase))
			Tema.rotulo(card, { nome = "Renda", texto = sub, tam = 11, cor = C.sub, contorno = false, size = UDim2.new(0, nomeW, 0.45, 0),
				pos = UDim2.new(0, q + 10, 0.5, 0), alinhar = Enum.TextXAlignment.Left })
		end
		chances[r] = Tema.rotulo(card, { nome = "Chance", texto = "", tam = compacto and 12 or 17, peso = "pesado", italico = true, contorno = 2,
			size = UDim2.new(0, compacto and 56 or 84, 1, 0), pos = UDim2.new(1, -6, 0, 0), ancora = Vector2.new(1, 0), alinhar = Enum.TextXAlignment.Right })
	end
	local function atualizar()
		local ev = type(ctx.evento) == "table" and ctx.evento.id or nil
		local ch2 = ctx.Economia.chances(ev)
		for r, l in pairs(chances) do l.Text = Fmt.porcentagem(ch2[r] or 0) end
	end
	atualizar()
	return atualizar
end

function Raridades.criar(ctx)
	local Tema = ctx.Tema
	local f, corpo = ctx.moldura("Raridades", ctx.t("tit_raridades"), Tema.COR.roxo, 600, 290)
	Tema.rotulo(corpo, { nome = "Dica", texto = ctx.t("rar_dica"), tam = 13, peso = "pesado", italico = true, cor = Tema.COR.sub,
		size = UDim2.fromOffset(572, 20), alinhar = Enum.TextXAlignment.Left })
	local grade = Tema.novo("Frame", { Name = "Grade", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.fromOffset(572, 212) }, corpo)
	local atualizar = Raridades.grade(ctx, grade, 572, 212, false)
	ctx.registrarPainel("Raridades", { frame = f, w = 600, h = 290, aoAbrir = atualizar })
	ctx.aoMudar(function(o) if o == "evento" then atualizar() end end)
end

return Raridades
