-- Wild Waters: interface da pesca (mobile primeiro; PC com UIScale). Story: WILD-PESCA. Só apresentação: nada de regra.
-- Telas: HUD (moedas, nível, XP), botão de ação grande (LANÇAR segurando / PUXAR! / SEGURAR), arco de força em volta
-- do botão, Recolher, aviso de fisgada com a janela, painel da briga (tensão com zona verde, fôlego do peixe, linha),
-- cartão da captura, inventário com venda (um, selecionados, tudo, proteger favoritos/raros), avisos curtos.
-- O script do cliente liga os callbacks em ui.on (acaoInicio, acaoFim, recolher, inventario, vender, venderSel,
-- venderTudo, favorito, proteger) e chama ui:dados/fase/forca/janela/briga/cartao/abrirInventario/aviso.
local Interface = {}

local BRANCO = Color3.fromRGB(255, 255, 255)
local ESCURO = Color3.fromRGB(16, 26, 30)
local PAINEL = Color3.fromRGB(22, 36, 40)
local DESTAQUE = Color3.fromRGB(64, 196, 150)
local OURO = Color3.fromRGB(250, 204, 72)
local PERIGO = Color3.fromRGB(232, 84, 64)
local VERDE = Color3.fromRGB(86, 206, 112)

--- 12345 -> "12.345"
function Interface.numero(n)
	local s = tostring(math.floor(n or 0))
	local neg = s:sub(1, 1) == "-"
	if neg then s = s:sub(2) end
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then out = out:sub(2) end
	return (neg and "-" or "") .. out
end
--- 4.25 -> "4,25"
function Interface.kg(p) return (string.format("%.2f", p):gsub("%.", ",")) end

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function canto(o, r) nova("UICorner", o, "Canto", { CornerRadius = UDim.new(0, r or 10) }) end
local function borda(o, cor, esp, tr) nova("UIStroke", o, "Borda", { Color = cor or ESCURO, Thickness = esp or 2, Transparency = tr or 0.2 }) end
local function caixa(pai, nome, tam, pos, cor, tr, props)
	local f = nova("Frame", pai, nome, { Size = tam, Position = pos, BackgroundColor3 = cor or PAINEL, BackgroundTransparency = tr or 0.15,
		BorderSizePixel = 0 })
	for k, v in pairs(props or {}) do f[k] = v end
	return f
end
local function texto(pai, nome, tam, pos, txt, ts, cor, props)
	local t = nova("TextLabel", pai, nome, { Size = tam, Position = pos, BackgroundTransparency = 1, Text = txt or "", TextSize = ts or 16,
		TextColor3 = cor or BRANCO, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
	for k, v in pairs(props or {}) do t[k] = v end
	return t
end
local function botao(pai, nome, tam, pos, txt, ts, cor, props)
	local b = nova("TextButton", pai, nome, { Size = tam, Position = pos, BackgroundColor3 = cor or DESTAQUE, BackgroundTransparency = 0,
		BorderSizePixel = 0, Text = txt or "", TextSize = ts or 16, TextColor3 = BRANCO, Font = Enum.Font.GothamBold, AutoButtonColor = true })
	for k, v in pairs(props or {}) do b[k] = v end
	canto(b, 10)
	borda(b, ESCURO, 2, 0.35)
	return b
end
local function conectar(b, f) b.Activated:Connect(f) end

--- Texto do anúncio de captura (WILD-PEIXES) a = { nome, especie, raridade, peso }. -> simples, rich (chat), cor
function Interface.textoAnuncio(a, Config, T)
	local r = Config.RARIDADES[a.raridade] or Config.RARIDADES[1]
	local nomeE = a.especie
	for _, e in ipairs(Config.ESPECIES) do if e.id == a.especie then nomeE = e.nome end end
	local txt = string.format(T.ANUNCIO, tostring(a.nome or "?"), nomeE, r.nome, Interface.kg(tonumber(a.peso) or 0))
	local hex = string.format("#%02X%02X%02X", math.floor(r.cor.R * 255 + 0.5), math.floor(r.cor.G * 255 + 0.5), math.floor(r.cor.B * 255 + 0.5))
	local seguro = txt:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return txt, '<font color="' .. hex .. '"><b>' .. seguro .. "</b></font>", r.cor
end

--- Cria a interface em playerGui. -> ui
function Interface.criar(playerGui, Config, T, camera)
	local ui = { on = {}, faseAtual = "sem_vara", selecionados = {}, dadosAtuais = nil, perto = false, modoVenda = false }
	local function chamar(nome, ...) if ui.on[nome] then ui.on[nome](...) end end
	local sg = nova("ScreenGui", playerGui, "PescaGui", { ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local raiz = caixa(sg, "Raiz", UDim2.fromScale(1, 1), UDim2.new(), PAINEL, 1)
	local escala = nova("UIScale", raiz, "Escala", { Scale = 1 })
	ui.gui, ui.raiz = sg, raiz
	-- a raiz é desenhada em "unidades de celular" (altura 360) e ampliada no PC. WILD-EXPERIENCIA: o tamanho é em
	-- escala (1/s) da área REAL da ScreenGui (sem a barra do Roblox); antes era a tela inteira e o rodapé saía cortado.
	local posicionar = nil
	local function ajustar()
		local vp = camera and camera.ViewportSize
		if not vp then return end
		local s = math.clamp(vp.Y / 360, 1, 1.6)
		escala.Scale = s
		raiz.Size = UDim2.fromScale(1 / s, 1 / s)
		if posicionar then posicionar(vp, s) end
	end

	-- HUD: moedas, nível, XP
	local hud = caixa(raiz, "HUD", UDim2.fromOffset(196, 58), UDim2.fromOffset(10, 8))
	canto(hud, 12)
	local moeda = caixa(hud, "Moeda", UDim2.fromOffset(22, 22), UDim2.fromOffset(10, 7), OURO, 0)
	canto(moeda, 11)
	borda(moeda, Color3.fromRGB(150, 110, 20), 2, 0)
	ui.dinheiro = texto(hud, "Dinheiro", UDim2.fromOffset(150, 26), UDim2.fromOffset(38, 5), "0", 20, OURO,
		{ TextXAlignment = Enum.TextXAlignment.Left })
	ui.nivel = texto(hud, "Nivel", UDim2.fromOffset(70, 18), UDim2.fromOffset(8, 34), string.format(T.NIVEL, 1), 14, BRANCO,
		{ TextXAlignment = Enum.TextXAlignment.Left })
	local xpFundo = caixa(hud, "XP", UDim2.fromOffset(104, 10), UDim2.fromOffset(82, 38), ESCURO, 0.2)
	canto(xpFundo, 5)
	ui.xp = caixa(xpFundo, "Barra", UDim2.fromScale(0, 1), UDim2.new(), DESTAQUE, 0)
	canto(ui.xp, 5)

	-- inventário (botão)
	ui.botaoInv = botao(raiz, "BotaoInventario", UDim2.fromOffset(132, 44), UDim2.new(1, -10, 0, 8), string.format(T.INVENTARIO, 0, 60), 15,
		Color3.fromRGB(44, 96, 112), { AnchorPoint = Vector2.new(1, 0) })
	conectar(ui.botaoInv, function() chamar("inventario") end)

	-- aviso curto
	ui.toast = texto(raiz, "Aviso", UDim2.fromOffset(330, 34), UDim2.new(0.5, 0, 0, 92), "", 16, BRANCO,
		{ AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.25, BackgroundColor3 = ESCURO, Visible = false, TextWrapped = true,
			ZIndex = 6 }) -- acima do inventário e do cartão (aviso da venda)
	canto(ui.toast, 10)

	-- botão de ação + arco de força
	local acao
	local function modal()
		if acao then acao.Visible = not ui.inv.Visible and not ui.cartaoQuadro.Visible end
	end
	acao = caixa(raiz, "Acao", UDim2.fromOffset(176, 176), UDim2.new(1, -4, 1, -4), PAINEL, 1, { AnchorPoint = Vector2.new(1, 1) })
	ui.arco = {}
	local N = 12
	for i = 1, N do
		local a = math.rad(180 + (i - 1) * 90 / (N - 1)) -- de 9 h a 12 h em volta do botão
		local r = 76
		local seg = caixa(acao, "Arco" .. i, UDim2.fromOffset(9, 18), UDim2.fromOffset(112 + math.cos(a) * r, 112 + math.sin(a) * r), ESCURO, 0.45,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Rotation = math.deg(a) + 90 })
		canto(seg, 4)
		ui.arco[i] = seg
	end
	ui.botao = botao(acao, "Botao", UDim2.fromOffset(108, 108), UDim2.fromOffset(58, 58), T.LANCAR, 20, DESTAQUE)
	ui.botao.Canto.CornerRadius = UDim.new(0.5, 0)
	ui.botao.Borda.Thickness = 3
	ui.botao.InputBegan:Connect(function(inp)
		local t = inp.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then chamar("acaoInicio") end
	end)
	ui.botao.InputEnded:Connect(function(inp)
		local t = inp.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then chamar("acaoFim") end
	end)
	ui.dica = texto(raiz, "Dica", UDim2.fromOffset(170, 20), UDim2.new(1, -190, 1, -20), T.SEGURE, 13, BRANCO,
		{ AnchorPoint = Vector2.new(1, 1), TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.5 })
	ui.recolher = botao(raiz, "Recolher", UDim2.fromOffset(96, 44), UDim2.new(1, -14, 1, -122), T.RECOLHER, 15,
		Color3.fromRGB(96, 104, 110), { AnchorPoint = Vector2.new(1, 1), Visible = false })
	conectar(ui.recolher, function() chamar("recolher") end)
	-- WILD-EXPERIENCIA: dica da primeira vez (até o 1º lance), ao lado do botão
	ui.dicaPrimeira = caixa(raiz, "DicaPrimeira", UDim2.fromOffset(160, 76), UDim2.new(1, -220, 1, -40), ESCURO, 0.15,
		{ AnchorPoint = Vector2.new(1, 1), Visible = false })
	canto(ui.dicaPrimeira, 12)
	borda(ui.dicaPrimeira, OURO, 2, 0.2)
	texto(ui.dicaPrimeira, "Texto", UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), T.DICA_PRIMEIRA, 13, BRANCO, { TextWrapped = true })
	ui.mostrarDica = false
	-- o botão, a Recolher e as dicas ficam à esquerda do pulo do Roblox (Config.EXPERIENCIA.PULO), em unidades
	posicionar = function(vp, s)
		local J = Config.EXPERIENCIA.PULO
		local j = math.min(vp.X, vp.Y) <= J.MENOR and J.PEQUENO or J.GRANDE
		local livre = math.ceil(j.DIREITA / s) + 6 -- unidades livres na direita (o pulo + folga)
		acao.Position = UDim2.new(1, -(livre - 10), 1, -6) -- o botão fica 10 dentro da caixa
		local esq = livre + 108 + 8 -- borda esquerda do botão + folga
		ui.recolher.Position = UDim2.new(1, -esq, 1, -16)
		ui.dica.Position = UDim2.new(1, -esq, 1, -16)
		ui.dicaPrimeira.Position = UDim2.new(1, -esq, 1, -16)
	end

	-- fisgada
	ui.fisgou = caixa(raiz, "Fisgou", UDim2.fromOffset(220, 58), UDim2.new(0.5, 0, 0.38, 0), ESCURO, 0.25,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Visible = false })
	canto(ui.fisgou, 12)
	texto(ui.fisgou, "Texto", UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 4), T.PUXAR, 28, OURO)
	local jf = caixa(ui.fisgou, "Janela", UDim2.new(1, -24, 0, 8), UDim2.fromOffset(12, 42), BRANCO, 0.7)
	canto(jf, 4)
	ui.janelaBarra = caixa(jf, "Barra", UDim2.fromScale(1, 1), UDim2.new(), OURO, 0)
	canto(ui.janelaBarra, 4)

	-- briga (no alto, no centro: longe do analógico e do pulo)
	local br = caixa(raiz, "Briga", UDim2.fromOffset(260, 78), UDim2.new(0.5, 26, 0, 8), PAINEL, 0.15,
		{ AnchorPoint = Vector2.new(0.5, 0), Visible = false })
	canto(br, 12)
	ui.brigaPainel = br
	texto(br, "RotuloTensao", UDim2.fromOffset(80, 16), UDim2.fromOffset(10, 6), T.TENSAO, 13, BRANCO, { TextXAlignment = Enum.TextXAlignment.Left })
	ui.linha = texto(br, "Linha", UDim2.fromOffset(80, 16), UDim2.new(1, -90, 0, 6), string.format(T.LINHA, 0), 13, BRANCO,
		{ TextXAlignment = Enum.TextXAlignment.Right })
	local tb = caixa(br, "Tensao", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 24), ESCURO, 0.1)
	canto(tb, 6)
	local V = Config.PESCA.VERDE
	local zona = caixa(tb, "ZonaVerde", UDim2.fromScale(V[2] - V[1], 1), UDim2.fromScale(V[1], 0), VERDE, 0.45)
	canto(zona, 4)
	local vermelho = caixa(tb, "ZonaVermelha", UDim2.fromScale(0.1, 1), UDim2.fromScale(0.9, 0), PERIGO, 0.5)
	canto(vermelho, 4)
	ui.tensao = caixa(tb, "Marcador", UDim2.fromOffset(6, 26), UDim2.fromScale(0.5, 0.5), BRANCO, 0, { AnchorPoint = Vector2.new(0.5, 0.5) })
	canto(ui.tensao, 3)
	texto(br, "RotuloFolego", UDim2.fromOffset(140, 14), UDim2.fromOffset(10, 46), T.FOLEGO, 12, BRANCO, { TextXAlignment = Enum.TextXAlignment.Left })
	local fb = caixa(br, "Folego", UDim2.new(1, -20, 0, 8), UDim2.fromOffset(10, 62), ESCURO, 0.1)
	canto(fb, 4)
	ui.folego = caixa(fb, "Barra", UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(80, 170, 230), 0)
	canto(ui.folego, 4)

	-- cartão da captura
	local cc = caixa(raiz, "Cartao", UDim2.fromOffset(440, 236), UDim2.fromScale(0.5, 0.5), PAINEL, 0.05,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 5 })
	canto(cc, 14)
	ui.cartaoQuadro = cc
	-- WILD-PEIXES: contorno brilhante do cartão nas capturas Mítico+ (arco-íris no Secreto; animado em ui:passoCartao)
	ui.cartaoBrilho = nova("UIStroke", cc, "Brilho", { Color = OURO, Thickness = 0, Transparency = 0 })
	ui.cartaoFaixa = caixa(cc, "Faixa", UDim2.new(1, 0, 0, 34), UDim2.new(), Color3.new(0.6, 0.6, 0.6), 0)
	canto(ui.cartaoFaixa, 14)
	ui.cartaoRaridade = texto(ui.cartaoFaixa, "Raridade", UDim2.fromScale(1, 1), UDim2.new(), "", 18, BRANCO, { TextStrokeTransparency = 0.4 })
	-- WILD-EXPERIENCIA: o peixe em 3D (ViewportFrame; o cliente põe a carpa nadando com Peixes.vitrine)
	ui.cartaoVista = nova("ViewportFrame", cc, "Peixe3D", { Size = UDim2.fromOffset(190, 132), Position = UDim2.fromOffset(10, 42),
		BackgroundColor3 = Color3.fromRGB(34, 70, 76), BackgroundTransparency = 0.2, BorderSizePixel = 0,
		Ambient = Color3.fromRGB(150, 150, 150), LightColor = Color3.fromRGB(255, 244, 228), LightDirection = Vector3.new(-1, -1, -0.5) })
	canto(ui.cartaoVista, 10)
	ui.cartaoNome = texto(cc, "Especie", UDim2.fromOffset(220, 32), UDim2.fromOffset(210, 42), "", 22, BRANCO, { TextWrapped = true })
	ui.cartaoRecorde = texto(cc, "Recorde", UDim2.fromOffset(220, 18), UDim2.fromOffset(210, 74), T.RECORDE, 14, OURO, { Visible = false })
	ui.cartaoPeso = texto(cc, "Peso", UDim2.fromOffset(105, 26), UDim2.fromOffset(210, 96), "", 19, BRANCO)
	ui.cartaoComp = texto(cc, "Comprimento", UDim2.fromOffset(105, 26), UDim2.fromOffset(325, 96), "", 19, BRANCO)
	ui.cartaoValor = texto(cc, "Valor", UDim2.fromOffset(220, 26), UDim2.fromOffset(210, 128), "", 19, OURO)
	local guardar = botao(cc, "Guardar", UDim2.fromOffset(150, 44), UDim2.new(0.5, -75, 1, -52), T.GUARDAR, 18, DESTAQUE)
	conectar(guardar, function()
		cc.Visible = false
		modal()
	end)

	-- WILD-PEIXES: faixa do anúncio de captura Lendário+ de qualquer jogador (no alto, some sozinha)
	ui.faixaAnuncio = texto(raiz, "Anuncio", UDim2.new(0.62, 0, 0, 30), UDim2.new(0.19, 0, 0, 8), "", 16, BRANCO,
		{ BackgroundColor3 = ESCURO, BackgroundTransparency = 0.2, Visible = false, ZIndex = 6, TextWrapped = true, TextStrokeTransparency = 0.5 })
	canto(ui.faixaAnuncio, 10)
	ui.faixaBorda = nova("UIStroke", ui.faixaAnuncio, "Borda", { Color = OURO, Thickness = 2, Transparency = 0.1 })

	-- inventário (painel)
	local inv = caixa(raiz, "Inventario", UDim2.fromOffset(560, 282), UDim2.new(0.5, 0, 1, -4), PAINEL, 0.04,
		{ AnchorPoint = Vector2.new(0.5, 1), Visible = false, ZIndex = 4 })
	canto(inv, 14)
	ui.inv = inv
	ui.invTitulo = texto(inv, "Titulo", UDim2.new(1, -70, 0, 30), UDim2.fromOffset(14, 6), "", 20, BRANCO,
		{ TextXAlignment = Enum.TextXAlignment.Left })
	local fechar = botao(inv, "Fechar", UDim2.fromOffset(44, 44), UDim2.new(1, -50, 0, 4), "X", 20, PERIGO)
	conectar(fechar, function()
		inv.Visible = false
		modal()
	end)
	ui.lista = nova("ScrollingFrame", inv, "Lista", { Size = UDim2.new(1, -20, 1, -110), Position = UDim2.fromOffset(10, 50),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new() })
	nova("UIListLayout", ui.lista, "Layout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	ui.vazio = texto(inv, "Vazio", UDim2.new(1, -40, 0, 40), UDim2.fromOffset(20, 110), T.VAZIO, 16, BRANCO, { TextWrapped = true, Visible = false })
	ui.dicaVenda = texto(inv, "DicaVenda", UDim2.new(1, -20, 0, 16), UDim2.new(0, 10, 1, -58), T.VA_AO_PEIXEIRO, 13, OURO)
	ui.venderSel = botao(inv, "VenderSel", UDim2.fromOffset(190, 44), UDim2.new(0, 10, 1, -50), string.format(T.VENDER_SEL, 0), 14, DESTAQUE)
	ui.venderTudo = botao(inv, "VenderTudo", UDim2.fromOffset(124, 44), UDim2.new(0, 208, 1, -50), T.VENDER_TUDO, 15, Color3.fromRGB(214, 140, 48))
	ui.proteger = botao(inv, "Proteger", UDim2.fromOffset(200, 44), UDim2.new(1, -210, 1, -50), "", 13, Color3.fromRGB(60, 80, 90),
		{ TextWrapped = true })
	conectar(ui.venderSel, function()
		local l = {}
		for uid in pairs(ui.selecionados) do table.insert(l, uid) end
		if #l > 0 then chamar("venderSel", l) end
	end)
	conectar(ui.venderTudo, function() chamar("venderTudo", ui.dadosAtuais and ui.dadosAtuais.protegerRaros) end)
	conectar(ui.proteger, function() chamar("proteger", not (ui.dadosAtuais and ui.dadosAtuais.protegerRaros)) end)

	local Rar = Config.RARIDADES
	local nomeDe = {}
	for _, e in ipairs(Config.ESPECIES) do nomeDe[e.id] = e.nome end
	ui.nomeDe = nomeDe

	local function atualizarRodape()
		local n = 0
		for _ in pairs(ui.selecionados) do
			n += 1
		end
		ui.venderSel.Text = string.format(T.VENDER_SEL, n)
		local d = ui.dadosAtuais
		ui.proteger.Text = ((d and d.protegerRaros) and "[x] " or "[ ] ") .. T.PROTEGER
		local pode = ui.perto or not Config.VENDA.EXIGE_PEIXEIRO
		ui.dicaVenda.Visible = not pode
		for _, b in ipairs({ ui.venderSel, ui.venderTudo }) do
			b.Active = pode
			b.AutoButtonColor = pode
			b.BackgroundTransparency = pode and 0 or 0.6
		end
	end

	local function linhaPeixe(uid, p, ordem)
		local r = Rar[p.raridade] or Rar[1]
		local l = caixa(ui.lista, "Peixe_" .. uid, UDim2.new(1, -10, 0, 44), UDim2.new(), ESCURO, 0.3, { LayoutOrder = ordem })
		canto(l, 8)
		local faixa = caixa(l, "Faixa", UDim2.new(0, 8, 1, 0), UDim2.new(), r.cor, 0)
		canto(faixa, 4)
		if r.arcoIris then
			nova("UIGradient", faixa, "Arco", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 120, 255)) }), Rotation = 90 })
		end
		texto(l, "Nome", UDim2.fromOffset(150, 22), UDim2.fromOffset(16, 2), nomeDe[p.especie] or p.especie, 15, BRANCO,
			{ TextXAlignment = Enum.TextXAlignment.Left })
		texto(l, "Raridade", UDim2.fromOffset(150, 16), UDim2.fromOffset(16, 24), r.nome, 12, r.cor, { TextXAlignment = Enum.TextXAlignment.Left })
		texto(l, "Peso", UDim2.fromOffset(80, 40), UDim2.fromOffset(166, 2), string.format(T.PESO, Interface.kg(p.peso)), 14, BRANCO)
		texto(l, "Valor", UDim2.fromOffset(84, 40), UDim2.fromOffset(246, 2), Interface.numero(p.preco or 0), 15, OURO)
		local fav = botao(l, "Favorito", UDim2.fromOffset(44, 36), UDim2.new(1, -150, 0, 4), p.favorito and "★" or "☆", 20,
			p.favorito and Color3.fromRGB(200, 150, 30) or Color3.fromRGB(70, 80, 86))
		conectar(fav, function() chamar("favorito", uid) end)
		local sel = ui.selecionados[uid]
		local chk = botao(l, "Selecionar", UDim2.fromOffset(44, 36), UDim2.new(1, -102, 0, 4), sel and "✓" or "", 20,
			sel and DESTAQUE or Color3.fromRGB(70, 80, 86))
		conectar(chk, function()
			if p.favorito then return end
			ui.selecionados[uid] = (not ui.selecionados[uid]) or nil
			chk.Text = ui.selecionados[uid] and "✓" or ""
			chk.BackgroundColor3 = ui.selecionados[uid] and DESTAQUE or Color3.fromRGB(70, 80, 86)
			atualizarRodape()
		end)
		local v = botao(l, "Vender", UDim2.fromOffset(50, 36), UDim2.new(1, -54, 0, 4), T.VENDER, 13, Color3.fromRGB(214, 140, 48))
		conectar(v, function() chamar("vender", uid) end)
	end

	local function montarLista()
		for _, c in ipairs(ui.lista:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		local d = ui.dadosAtuais
		local itens = {}
		for uid, p in pairs(d and d.peixes or {}) do table.insert(itens, { uid, p }) end
		table.sort(itens, function(a, b)
			if a[2].raridade ~= b[2].raridade then return a[2].raridade > b[2].raridade end
			if (a[2].preco or 0) ~= (b[2].preco or 0) then return (a[2].preco or 0) > (b[2].preco or 0) end
			return a[1] < b[1]
		end)
		for uid in pairs(ui.selecionados) do
			if not (d and d.peixes[uid]) or d.peixes[uid].favorito then ui.selecionados[uid] = nil end
		end
		for i, it in ipairs(itens) do linhaPeixe(it[1], it[2], i) end
		ui.lista.CanvasSize = UDim2.fromOffset(0, #itens * 50)
		ui.vazio.Visible = #itens == 0
		ui.invTitulo.Text = string.format(T.INVENTARIO, #itens, d and d.max or 60)
		atualizarRodape()
	end

	--- Dados do servidor (remoto Dados).
	function ui:dados(d)
		self.dadosAtuais = d
		self.dinheiro.Text = Interface.numero(d.dinheiro)
		self.nivel.Text = string.format(T.NIVEL, d.nivel or 1)
		self.xp.Size = UDim2.fromScale(math.clamp((d.xpNivel or 0) / math.max(1, d.xpProx or 1), 0, 1), 1)
		local n = 0
		for _ in pairs(d.peixes or {}) do
			n += 1
		end
		self.botaoInv.Text = string.format(T.INVENTARIO, n, d.max or 60)
		if self.inv.Visible then montarLista() end
	end

	--- Abre/fecha o inventário. perto = ao lado do peixeiro (vender liberado).
	function ui:abrirInventario(abrir, perto)
		self.perto = perto == true
		self.inv.Visible = abrir
		if abrir then montarLista() end
		modal()
	end
	function ui:setPerto(perto)
		if perto ~= self.perto then
			self.perto = perto
			if self.inv.Visible then atualizarRodape() end
		end
	end

	--- Fase da pesca no cliente: sem_vara | ocioso | carregando | voo | espera | fisgada | briga | segura
	function ui:fase(f)
		self.faseAtual = f
		local b = self.botao
		b.TextWrapped = false
		modal()
		self.dica.Visible = f == "ocioso" and not self.mostrarDica
		self.dicaPrimeira.Visible = (f == "ocioso" or f == "carregando" or f == "sem_vara") and self.mostrarDica
		self.recolher.Visible = f == "voo" or f == "espera" or f == "fisgada" or f == "briga"
		self.fisgou.Visible = f == "fisgada"
		self.brigaPainel.Visible = f == "briga"
		for _, s in ipairs(self.arco) do s.Visible = f == "ocioso" or f == "carregando" end
		if f == "fisgada" then
			b.Text, b.BackgroundColor3 = T.PUXAR, PERIGO
		elseif f == "briga" then
			b.Text, b.BackgroundColor3 = T.REEL, Color3.fromRGB(48, 132, 200)
		elseif f == "espera" or f == "voo" or f == "segura" then
			b.Text, b.BackgroundColor3 = "...", Color3.fromRGB(80, 92, 98)
		elseif f == "sem_vara" then
			b.Text, b.BackgroundColor3 = T.EQUIPAR, Color3.fromRGB(44, 96, 112)
			b.TextWrapped = true
		else
			b.Text, b.BackgroundColor3 = T.LANCAR, DESTAQUE
			self.dica.Text = T.SEGURE
		end
		if f ~= "carregando" then self:forca(0) end
	end

	--- Força da carga (0..1): acende o arco (verde -> amarelo -> vermelho).
	function ui:forca(f)
		local n = #self.arco
		for i, s in ipairs(self.arco) do
			local aceso = f > 0 and (i - 0.5) / n <= f
			local u = (i - 1) / (n - 1)
			s.BackgroundColor3 = aceso and (u < 0.5 and VERDE:Lerp(OURO, u * 2) or OURO:Lerp(PERIGO, (u - 0.5) * 2)) or ESCURO
			s.BackgroundTransparency = aceso and 0 or 0.45
		end
	end

	--- Dica da primeira vez (WILD-EXPERIENCIA): mostra até o 1º lance.
	function ui:dicaInicial(sim)
		self.mostrarDica = sim == true
		self:fase(self.faseAtual)
	end

	--- Fração restante da janela da fisgada (1 -> 0).
	function ui:janela(frac) self.janelaBarra.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) end

	--- Estado da briga { T, E, D, D0, corrida }.
	function ui:briga(ev)
		self.tensao.Position = UDim2.fromScale(math.clamp(ev.T, 0, 1), 0.5)
		local V2 = Config.PESCA.VERDE
		self.tensao.BackgroundColor3 = ev.T > V2[2] and PERIGO or (ev.T < V2[1] and Color3.fromRGB(120, 180, 230) or BRANCO)
		self.folego.Size = UDim2.fromScale(math.clamp(ev.E, 0, 1), 1)
		self.linha.Text = string.format(T.LINHA, math.max(0, math.floor(ev.D * 0.28 + 0.5))) -- 1 stud ~ 0,28 m
	end

	--- Cartão da captura { especie, raridade, peso, comp, preco, recorde }.
	function ui:cartao(p)
		local r = Rar[p.raridade] or Rar[1]
		self.cartaoFaixa.BackgroundColor3 = r.cor
		self.cartaoRaridade.Text = r.nome
		self.cartaoNome.Text = nomeDe[p.especie] or p.especie
		self.cartaoPeso.Text = string.format(T.PESO, Interface.kg(p.peso))
		self.cartaoComp.Text = string.format(T.COMPRIMENTO, p.comp)
		self.cartaoValor.Text = string.format(T.VALOR, Interface.numero(p.preco or 0))
		self.cartaoRecorde.Visible = p.recorde == true
		self.cartaoEspecial = p.raridade >= Config.PEIXES.VFX_MIN and r or nil
		self.cartaoBrilho.Thickness = self.cartaoEspecial and 4 or 0
		self.cartaoBrilho.Color = r.cor
		self.cartaoQuadro.Visible = true
		modal()
	end

	--- Animação do contorno do cartão Mítico+ (t = os.clock()): pulsa; Secreto (arcoIris) gira a cor.
	function ui:passoCartao(t)
		local r = self.cartaoEspecial
		if not r or not self.cartaoQuadro.Visible then return end
		self.cartaoBrilho.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 5))
		if r.arcoIris then self.cartaoBrilho.Color = Color3.fromHSV((t * 0.35) % 1, 0.75, 1) end
	end

	--- Faixa do anúncio (nil = esconde).
	function ui:anuncio(txt, cor)
		self.faixaAnuncio.Text = txt or ""
		self.faixaAnuncio.Visible = txt ~= nil and txt ~= ""
		if cor then self.faixaBorda.Color = cor end
	end

	--- Aviso curto (o cliente esconde depois de uns segundos).
	function ui:aviso(txt)
		self.toast.Text = txt or ""
		self.toast.Visible = txt ~= nil and txt ~= ""
	end

	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
	end
	ajustar()
	ui:fase("sem_vara")
	return ui
end

return Interface
