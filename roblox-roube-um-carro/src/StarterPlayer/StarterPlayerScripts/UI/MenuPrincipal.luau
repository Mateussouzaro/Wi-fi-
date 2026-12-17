-- Menu principal (Story: ROUBE-E): logo ROUBE UM CARRO (branco + azul, bandeiras), JOGAR, dicas rápidas e o painel
-- de raridades compacto. Abre ao entrar; JOGAR fecha e mostra o HUD.
local MenuPrincipal = {}

function MenuPrincipal.criar(ctx)
	local Tema = ctx.Tema
	local C = Tema.COR
	local tela = ctx.tela("RoubeMenu", 10)
	MenuPrincipal.tela = tela
	local fundo = Tema.novo("Frame", { Name = "Fundo", BackgroundColor3 = C.painel, BackgroundTransparency = 0.12, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1) }, tela)
	Tema.gradiente(fundo, { { 0, Color3.fromRGB(60, 90, 200) }, { 0.55, Color3.fromRGB(120, 130, 180) }, { 1, Color3.fromRGB(40, 50, 90) } }, 90)
	local raiz = ctx.raiz(tela)
	local cont = Tema.novo("Frame", { Name = "Conteudo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(640, 360) }, raiz)
	-- faixas neon diagonais de fundo
	for i, x in ipairs({ 360, 392 }) do
		Tema.novo("Frame", { Name = "Raio" .. i, BackgroundColor3 = i == 1 and C.neon or C.azul, BackgroundTransparency = 0.55, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 180), Size = UDim2.fromOffset(6 - i * 2 + 4, 460), Rotation = 20 }, cont)
	end

	-- logo
	local logo = Tema.novo("Frame", { Name = "Logo", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 14), Size = UDim2.fromOffset(330, 112) }, cont)
	Tema.rotulo(logo, { nome = "Linha1", texto = ctx.t("menu_logo1"), tam = 38, peso = "pesado", italico = true, contorno = 3,
		size = UDim2.fromOffset(330, 42), pos = UDim2.fromOffset(0, 2) })
	local l2 = Tema.rotulo(logo, { nome = "Linha2", texto = ctx.t("menu_logo2"), tam = 62, peso = "pesado", italico = true, contorno = 3.5,
		cor = Color3.new(1, 1, 1), size = UDim2.fromOffset(330, 64), pos = UDim2.fromOffset(0, 42) })
	Tema.gradiente(l2, { Color3.fromRGB(120, 230, 255), Color3.fromRGB(20, 110, 255) }, 90)
	Tema.xadrez(logo, { nome = "BandeiraE", cols = 5, linhas = 4, cel = 8, pos = UDim2.fromOffset(-14, 60), rot = -12, fade = -1 })
	Tema.xadrez(logo, { nome = "BandeiraD", cols = 5, linhas = 4, cel = 8, pos = UDim2.new(1, -26, 0, 60), rot = 12, fade = 1 })
	Tema.rotulo(cont, { nome = "Slogan", texto = ctx.t("menu_slogan"), tam = 12, peso = "pesado", italico = true, cor = C.ouro,
		size = UDim2.fromOffset(340, 18), pos = UDim2.fromOffset(15, 128) })
	Tema.botao(cont, { nome = "Jogar", icone = "🏁", texto = ctx.t("menu_jogar"), cor = C.verde, size = UDim2.fromOffset(230, 56),
		pos = UDim2.fromOffset(70, 154), tamTexto = 26, tamIcone = 24, aoClicar = function() MenuPrincipal.fechar() end })

	-- dicas
	Tema.fita(cont, { nome = "TituloDicas", texto = ctx.t("menu_dicas"), cor = C.laranja, w = 190, h = 26, pos = UDim2.fromOffset(12, 224), tamTexto = 14 })
	for i, ic in ipairs({ "🛒", "🔑", "🔒" }) do
		local row = Tema.novo("Frame", { Name = "Dica" .. i, BackgroundColor3 = C.painel, BackgroundTransparency = 0.15, BorderSizePixel = 0,
			Position = UDim2.fromOffset(16, 254 + (i - 1) * 30), Size = UDim2.fromOffset(370, 26) }, cont)
		Tema.canto(row, 8)
		Tema.borda(row, C.linha, 1.5)
		Tema.rotulo(row, { nome = "Icone", texto = ic, tam = 14, contorno = false, size = UDim2.fromOffset(26, 26) })
		Tema.rotulo(row, { nome = "Texto", texto = ctx.t("dica_" .. i), tam = 11, peso = "medio", size = UDim2.new(1, -32, 1, 0),
			pos = UDim2.fromOffset(28, 0), alinhar = Enum.TextXAlignment.Left, contorno = 1 })
	end

	-- raridades compactas
	local rp = Tema.novo("Frame", { Name = "PainelRaridades", Position = UDim2.fromOffset(400, 26), Size = UDim2.fromOffset(222, 318) }, cont)
	Tema.fundo(rp, C.neon, 14)
	Tema.fita(cont, { nome = "TituloRaridades", texto = ctx.t("menu_raridades"), cor = C.roxo, w = 170, h = 28, pos = UDim2.fromOffset(392, 12), tamTexto = 15, z = 2 })
	local grade = Tema.novo("Frame", { Name = "Grade", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 28), Size = UDim2.fromOffset(206, 282) }, rp)
	local atualizar = ctx.modulos.Raridades.grade(ctx, grade, 206, 282, true)
	ctx.aoMudar(function(o) if o == "evento" then atualizar() end end)

	function MenuPrincipal.abrir()
		ctx.menuAberto = true
		tela.Enabled = true
		ctx.mudou("menu")
	end
	function MenuPrincipal.fechar()
		ctx.menuAberto = false
		tela.Enabled = false
		ctx.mudou("menu")
	end
	MenuPrincipal.abrir()
end

return MenuPrincipal
