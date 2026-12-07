-- Interface do roubo (Story: ROUBE-E). Ladrão: barra de segurar e contagem do prazo para levar o carro (RouboProgresso).
-- Vítima: faixa vermelha piscando na coluna de avisos, seta para a garagem e sirene (RouboAlerta).
-- Qualquer um perto de quem carrega um carro: botão GOLPEAR (remoto Golpear(userId)). Resultado: toast de Textos.RESULTADOS.
local Players = game:GetService("Players")

local RouboUI = {}

RouboUI.AJUSTES = { ALERTA = 20, ALCANCE_GOLPE = 14, RAIO_SETA = 110 }

function RouboUI.criar(ctx)
	local Tema, Fmt, Cat, Textos = ctx.Tema, ctx.Formato, ctx.CarCatalog, ctx.Textos
	local C = Tema.COR
	local A = RouboUI.AJUSTES
	local tela = ctx.tela("RoubeRoubo", 7)
	local raiz = ctx.raiz(tela)
	local estado = nil -- { fase, t, total, prazoAte, nome }
	local alertaAte = 0

	-- barra do ladrão
	local barra = Tema.novo("Frame", { Name = "BarraRoubo", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(290, 60), Visible = false }, raiz)
	Tema.fundo(barra, C.vermelho, 12)
	Tema.xadrez(barra, { nome = "Bandeira", cols = 3, linhas = 3, cel = 6, pos = UDim2.fromOffset(8, 6) })
	local lTitulo = Tema.rotulo(barra, { nome = "Titulo", texto = "", tam = 14, peso = "pesado", italico = true, size = UDim2.new(1, -44, 0, 24),
		pos = UDim2.fromOffset(32, 3) })
	local _, setBarra = Tema.barra(barra, { nome = "Progresso", size = UDim2.new(1, -86, 0, 16), pos = UDim2.fromOffset(12, 32), cor = C.laranja })
	local lTempo = Tema.rotulo(barra, { nome = "Tempo", texto = "", tam = 15, peso = "pesado", italico = true, cor = C.ouro,
		size = UDim2.fromOffset(64, 24), pos = UDim2.new(1, -8, 0, 28), ancora = Vector2.new(1, 0), alinhar = Enum.TextXAlignment.Right })

	-- seta para a garagem
	local seta = Tema.novo("Frame", { Name = "Seta", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(54, 54), BackgroundColor3 = C.vermelho, Visible = false }, raiz)
	Tema.canto(seta, 27)
	Tema.borda(seta, Color3.new(1, 1, 1), 3)
	local lSeta = Tema.rotulo(seta, { nome = "Ponta", texto = "▲", tam = 28, peso = "pesado" })

	-- alerta da vítima (entra em primeiro na coluna de avisos)
	local coluna = ctx.modulos.Notificacoes.coluna
	local alerta = Tema.novo("Frame", { Name = "AlertaRoubo", BackgroundColor3 = C.vermelho, BorderSizePixel = 0, LayoutOrder = 0,
		Size = UDim2.fromOffset(300, 56), Visible = false }, coluna)
	Tema.canto(alerta, 10)
	Tema.borda(alerta, Color3.new(1, 1, 1), 2.5)
	Tema.gradiente(alerta, { Color3.new(1, 1, 1), Color3.fromRGB(170, 160, 170) }, 90)
	Tema.rotulo(alerta, { nome = "Icone", texto = "🚨", tam = 24, contorno = false, size = UDim2.fromOffset(40, 56), pos = UDim2.fromOffset(4, 0) })
	Tema.rotulo(alerta, { nome = "Titulo", texto = ctx.t("alerta_titulo"), tam = 16, peso = "pesado", italico = true, contorno = 2,
		size = UDim2.new(1, -52, 0, 24), pos = UDim2.fromOffset(46, 3), alinhar = Enum.TextXAlignment.Left })
	local lAlerta = Tema.rotulo(alerta, { nome = "Texto", texto = "", tam = 12, peso = "pesado", size = UDim2.new(1, -52, 0, 26),
		pos = UDim2.fromOffset(46, 26), alinhar = Enum.TextXAlignment.Left, quebra = true })

	-- golpear
	local alvo = nil
	local golpe = Tema.botao(raiz, { nome = "Golpear", icone = "👊", texto = ctx.t("golpear"), cor = C.vermelho, size = UDim2.fromOffset(160, 52),
		pos = UDim2.new(0.5, 0, 1, -84), ancora = Vector2.new(0.5, 1), tamTexto = 17,
		aoClicar = function() if alvo then ctx.pedir("Golpear", alvo.UserId) ctx.som("golpe") end end })
	golpe.Visible = false
	function RouboUI.alvo(p) alvo = p golpe.Visible = p ~= nil end

	local function minhaGaragem()
		local mapa = workspace:FindFirstChild("Mapa")
		if not mapa then return nil end
		for _, m in ipairs(mapa:GetDescendants()) do
			if m:IsA("Model") and m:GetAttribute("Indice") and m:GetAttribute("DonoId") == ctx.jogador.UserId then return m end
		end
		return nil
	end

	local function apontar()
		local g = minhaGaragem()
		local cam = workspace.CurrentCamera
		if not g or not cam then seta.Visible = false return end
		local rel = cam.CFrame:PointToObjectSpace(g:GetPivot().Position)
		local ang = math.atan2(rel.X, -rel.Z)
		seta.Visible = true
		seta.Position = UDim2.new(0.5, math.sin(ang) * A.RAIO_SETA, 0.5, -math.cos(ang) * A.RAIO_SETA)
		lSeta.Rotation = math.deg(ang)
		seta.BackgroundColor3 = (estado and estado.fase == "carregando") and C.laranja or C.vermelho
	end

	ctx.on("RouboProgresso", function(p)
		if type(p) ~= "table" then return end
		local def = Cat.get(p.carroId)
		if p.fase == "fim" then
			estado = nil
			barra.Visible = false
			if p.resultado and p.resultado ~= "ok" then
				ctx.notificar(Textos.RESULTADOS[p.resultado] or ctx.t(p.resultado), "erro")
			elseif p.resultado == "ok" then
				ctx.som("uau")
			end
		else
			estado = { fase = p.fase, t = p.t or ctx.agora(), total = p.total or 1, prazoAte = p.prazoAte, nome = def and def.nome or "" }
			barra.Visible = true
		end
		RouboUI.passo(0)
	end)
	ctx.on("RouboAlerta", function(a)
		if type(a) ~= "table" then return end
		local def = Cat.get(a.carroId)
		lAlerta.Text = ctx.t("alerta_roubo", a.ladraoNome or "?", def and def.nome or "")
		alertaAte = ctx.agora() + A.ALERTA
		alerta.Visible = true
		ctx.som("sirene")
		RouboUI.passo(0)
	end)

	local pisca = 0
	function RouboUI.passo(dt)
		local agora = ctx.agora()
		if estado then
			if estado.fase == "segurando" then
				local x = (agora - estado.t) / math.max(0.1, estado.total)
				lTitulo.Text = ctx.t("roubo_segure", Fmt.maiusculas(estado.nome))
				setBarra(x)
				lTempo.Text = ctx.t("segundos", (string.gsub(string.format("%.1f", math.max(0, estado.total - (agora - estado.t))), "%.", ",")))
			else
				local resta = (estado.prazoAte or agora) - agora
				lTitulo.Text = ctx.t("roubo_leve")
				setBarra(resta / ctx.Config.ROUBO.PRAZO_ENTREGA)
				lTempo.Text = Fmt.tempo(resta)
			end
		end
		if alerta.Visible and agora > alertaAte then alerta.Visible = false end
		pisca += dt
		if alerta.Visible then
			local on = math.floor(pisca * 4) % 2 == 0
			alerta.BackgroundColor3 = on and C.vermelho or Color3.fromRGB(140, 10, 30)
		end
		if alerta.Visible or (estado and estado.fase == "carregando") then apontar() else seta.Visible = false end
		-- alvo do golpe: alguém carregando um carro perto de mim
		local me = ctx.jogador.Character
		local hrp = me and me:FindFirstChild("HumanoidRootPart")
		local achou = nil
		if hrp then
			for _, p in ipairs(Players:GetPlayers()) do
				local ch = p ~= ctx.jogador and p:GetAttribute("Carregando") and p.Character
				local ph = ch and ch:FindFirstChild("HumanoidRootPart")
				if ph and (ph.Position - hrp.Position).Magnitude <= A.ALCANCE_GOLPE then achou = p break end
			end
		end
		if achou ~= alvo and not RouboUI.fixo then RouboUI.alvo(achou) end
	end
	ctx.aCada(RouboUI.passo)
end

return RouboUI
