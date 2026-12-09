-- Toasts (compras, recompensas, erros) numa coluna no alto da tela, abaixo do banner do evento. Story: ROUBE-E.
-- O alerta de roubo (RouboUI) entra na mesma coluna, em primeiro, para nada se sobrepor.
local Notificacoes = {}

local MAX, DURACAO = 3, 3.2

function Notificacoes.criar(ctx)
	local Tema = ctx.Tema
	local C = Tema.COR
	local CORES = { erro = C.vermelho, sucesso = C.verde, dinheiro = C.verde, raro = C.roxo, info = C.azul }
	local tela = ctx.tela("RoubeAvisos", 8)
	local raiz = ctx.raiz(tela)
	local coluna = Tema.novo("Frame", { Name = "Coluna", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(300, 200) }, raiz)
	Tema.novo("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center }, coluna)
	Notificacoes.coluna = coluna
	local fila, n = {}, 0

	function Notificacoes.mostrar(texto: string, tipo: string?)
		n += 1
		local cor = CORES[tipo or "info"] or C.azul
		local f = Tema.novo("Frame", { Name = "Toast", BackgroundColor3 = C.painel, BorderSizePixel = 0, Size = UDim2.fromOffset(290, 34),
			LayoutOrder = 10 + n }, coluna)
		Tema.canto(f, 9)
		Tema.borda(f, cor, 2)
		local tarja = Tema.novo("Frame", { Name = "Tarja", BackgroundColor3 = cor, BorderSizePixel = 0, Size = UDim2.fromOffset(8, 34) }, f)
		Tema.canto(tarja, 4)
		Tema.rotulo(f, { nome = "Texto", texto = texto, tam = 13, peso = "pesado", italico = true, quebra = true,
			size = UDim2.new(1, -22, 1, 0), pos = UDim2.fromOffset(16, 0), alinhar = Enum.TextXAlignment.Left })
		table.insert(fila, f)
		while #fila > MAX do table.remove(fila, 1):Destroy() end
		local esc = Tema.novo("UIScale", { Scale = 0.85 }, f)
		Tema.animar(esc, 0.12, { Scale = 1 })
		task.delay(DURACAO, function()
			local i = table.find(fila, f)
			if i then table.remove(fila, i) end
			f:Destroy()
		end)
		return f
	end
end

return Notificacoes
