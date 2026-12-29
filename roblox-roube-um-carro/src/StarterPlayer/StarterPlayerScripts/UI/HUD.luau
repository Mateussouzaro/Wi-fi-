-- HUD (Story: ROUBE-E): dinheiro e renda/s no topo ao centro, nível + XP, trancar portão e coletar à esquerda,
-- Loja / Garagem / Melhorias / Ajustes em 2 × 2 à direita (acima do botão de pulo), ranking no canto e o banner do
-- evento com contagem. Pixels de projeto 640 × 360; nada fica na zona do pulo nem do analógico.
local HUD = {}

function HUD.criar(ctx)
	local Tema, Fmt = ctx.Tema, ctx.Formato
	local C = Tema.COR
	local tela = ctx.tela("RoubeHUD", 1)
	local raiz = ctx.raiz(tela)
	HUD.tela = tela

	-- dinheiro
	local din = Tema.novo("Frame", { Name = "Dinheiro", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5),
		Size = UDim2.fromOffset(226, 40) }, raiz)
	Tema.fundo(din, C.dinheiro, 12)
	Tema.xadrez(din, { nome = "BandeiraE", cols = 3, linhas = 2, cel = 5, pos = UDim2.new(0, -20, 0.5, 0), ancora = Vector2.new(0, 0.5), fade = -1 })
	Tema.xadrez(din, { nome = "BandeiraD", cols = 3, linhas = 2, cel = 5, pos = UDim2.new(1, 5, 0.5, 0), ancora = Vector2.new(0, 0.5), fade = 1 })
	local moeda = Tema.novo("Frame", { Name = "Moeda", BackgroundColor3 = C.ouro, Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(5, 4) }, din)
	Tema.canto(moeda, 16)
	Tema.borda(moeda, C.escuro, 2)
	Tema.rotulo(moeda, { texto = "$", tam = 20, peso = "pesado", italico = true, contorno = 1.5 })
	local lDin = Tema.rotulo(din, { nome = "Valor", texto = "", tam = 21, peso = "pesado", italico = true, cor = C.dinheiro, contorno = 2,
		size = UDim2.new(1, -46, 0, 24), pos = UDim2.fromOffset(42, 1), alinhar = Enum.TextXAlignment.Left })
	local lRenda = Tema.rotulo(din, { nome = "Renda", texto = "", tam = 12, peso = "pesado", italico = true, cor = C.ouro,
		size = UDim2.new(1, -46, 0, 14), pos = UDim2.fromOffset(42, 24), alinhar = Enum.TextXAlignment.Left })

	-- evento
	local ev = Tema.novo("Frame", { Name = "Evento", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52),
		Size = UDim2.fromOffset(270, 28), BackgroundColor3 = C.roxo, BorderSizePixel = 0 }, raiz)
	Tema.canto(ev, 8)
	Tema.gradiente(ev, { Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170) }, 90)
	Tema.borda(ev, C.escuro, 2)
	-- faixas quadriculadas limpas (2 × 4 casas de 5 px, sem degradê), por dentro das pontas arredondadas, uma de cada lado
	Tema.xadrez(ev, { nome = "BandeiraE", cols = 2, linhas = 4, cel = 5, pos = UDim2.new(0, 7, 0.5, 0), ancora = Vector2.new(0, 0.5) })
	Tema.xadrez(ev, { nome = "BandeiraD", cols = 2, linhas = 4, cel = 5, pos = UDim2.new(1, -7, 0.5, 0), ancora = Vector2.new(1, 0.5) })
	local lEv = Tema.rotulo(ev, { nome = "Texto", texto = "", tam = 12, peso = "pesado", italico = true, size = UDim2.new(1, -44, 1, 0),
		pos = UDim2.fromOffset(22, 0) })

	-- coluna esquerda
	local esq = Tema.novo("Frame", { Name = "Esquerda", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 52), Size = UDim2.fromOffset(160, 156) }, raiz)
	local nv = Tema.novo("Frame", { Name = "Nivel", Size = UDim2.fromOffset(160, 46) }, esq)
	Tema.fundo(nv, C.xp, 12)
	local bola = Tema.novo("Frame", { Name = "Bola", BackgroundColor3 = C.xp, Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(4, 4) }, nv)
	Tema.canto(bola, 19)
	Tema.borda(bola, C.escuro, 2)
	local lNum = Tema.rotulo(bola, { nome = "Num", texto = "1", tam = 18, peso = "pesado", italico = true, contorno = 1.8 })
	local lNv = Tema.rotulo(nv, { nome = "Titulo", texto = "", tam = 12, peso = "pesado", italico = true, size = UDim2.new(1, -52, 0, 16),
		pos = UDim2.fromOffset(48, 4), alinhar = Enum.TextXAlignment.Left })
	local _, setXp = Tema.barra(nv, { nome = "XP", size = UDim2.new(1, -54, 0, 10), pos = UDim2.fromOffset(48, 22), cor = C.xp })
	local lXp = Tema.rotulo(nv, { nome = "XPTexto", texto = "", tam = 9, peso = "medio", cor = C.sub, contorno = false,
		size = UDim2.new(1, -54, 0, 10), pos = UDim2.fromOffset(48, 33), alinhar = Enum.TextXAlignment.Left })
	local trancar = Tema.botao(esq, { nome = "Trancar", icone = "🔒", texto = ctx.t("hud_trancar"), cor = C.azul, size = UDim2.fromOffset(160, 48),
		pos = UDim2.fromOffset(0, 54), tamTexto = 15, aoClicar = function() ctx.chamar("TrancarPortao", {}) end,
		aoBloqueado = function() ctx.erro(ctx.dados.upgrades.portao > 0 and "portao_trancado" or "sem_portao") end })
	local coletar = Tema.botao(esq, { nome = "Coletar", icone = "💰", texto = "", cor = C.verde, size = UDim2.fromOffset(160, 48),
		pos = UDim2.fromOffset(0, 108), tamTexto = 14, aoClicar = function() ctx.chamar("Coletar", {}) end })
	-- v2 (G2): sem trava de portão (Config.RECURSOS.travaPortao), o botão some e o Coletar sobe para o lugar dele
	if not ctx.Config.RECURSOS.travaPortao then
		trancar.Visible = false
		coletar.Position = UDim2.fromOffset(0, 54)
	end

	-- grade direita 2 × 2
	local dir = Tema.novo("Frame", { Name = "Direita", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 62),
		Size = UDim2.fromOffset(128, 128) }, raiz)
	local itens = {
		{ "Loja", "🛒", "hud_loja", C.laranja, "Loja" }, { "Inventario", "🚗", "hud_inventario", C.azul, "Inventario" },
		{ "Melhorias", "🔧", "hud_melhorias", C.verde, "Melhorias" }, { "Config", "⚙️", "hud_config", C.roxo, "Configuracoes" },
	}
	-- v2 (G2): sem esteira nem compra (Config.RECURSOS), a "Loja" da v1 some e a grade se refaz com os outros
	local R = ctx.Config.RECURSOS
	local k = 0
	for _, it in ipairs(itens) do
		local oculto = it[1] == "Loja" and not (R.esteira or R.compra)
		local i = oculto and (#itens + 1) or (k + 1)
		if not oculto then k = k + 1 end
		local col, lin = (i - 1) % 2, math.floor((i - 1) / 2)
		local b = Tema.botao(dir, { nome = it[1], icone = it[2], iconeEmCima = true, tamIcone = 24, texto = ctx.t(it[3]), cor = it[4], tamTexto = 10,
			size = UDim2.fromOffset(60, 60), pos = UDim2.fromOffset(col * 68, lin * 68), aoClicar = function() ctx.alternar(it[5]) end })
		if oculto then b.Visible = false end
	end
	local rank = Tema.botao(raiz, { nome = "Ranking", texto = "🏆", cor = C.ouro, size = UDim2.fromOffset(Tema.TOQUE, 44), tamTexto = 22,
		pos = UDim2.new(1, -8, 0, 5), ancora = Vector2.new(1, 0), aoClicar = function() ctx.alternar("Ranking") end })

	local function atualizar()
		local d = ctx.dados
		local agora = ctx.agora()
		lDin.Text = Fmt.dinheiro(d.dinheiro or 0)
		lRenda.Text = ctx.t("hud_por_seg", Fmt.dinheiro(d.rendaPorSeg or 0))
		lNum.Text = tostring(d.nivel or 1)
		lNv.Text = ctx.t("hud_nivel", d.nivel or 1)
		local base = ctx.Economia.xpParaNivel(d.nivel or 1)
		local prox = d.xpProx or 100
		setXp(((d.xp or 0) - base) / math.max(1, prox - base))
		lXp.Text = ctx.t("hud_xp", Fmt.numero(d.xp or 0), Fmt.numero(prox))
		Tema.textoBotao(coletar, ctx.t("hud_coletar", Fmt.dinheiro(d.cofre or 0)))
		local up = d.upgrades or {}
		if (d.travaAte or 0) > agora then
			Tema.textoBotao(trancar, ctx.t("hud_trancado", Fmt.tempo(d.travaAte - agora)))
			Tema.desabilitar(trancar, true)
		else
			Tema.textoBotao(trancar, ctx.t("hud_trancar"))
			Tema.desabilitar(trancar, (up.portao or 0) <= 0)
		end
		local e = ctx.evento
		if type(e) == "table" and e.id then
			local nome = ctx.Economia and HUD.nomeEvento(ctx, e.id)
			lEv.Text = ctx.t("ev_agora", nome, Fmt.tempo((e.fim or agora) - agora))
			ev.BackgroundColor3 = C.roxo
			ev.Visible = true
		elseif type(e) == "table" and e.proximoId then
			lEv.Text = ctx.t("ev_proximo", HUD.nomeEvento(ctx, e.proximoId), Fmt.tempo((e.proximoInicio or agora) - agora))
			ev.BackgroundColor3 = C.azul
			ev.Visible = true
		else
			ev.Visible = false
		end
		local livre = ctx.painel == nil and not ctx.menuAberto
		esq.Visible, dir.Visible, rank.Visible = livre, livre, livre
		din.Visible = not ctx.menuAberto
		ev.Visible = ev.Visible and livre
	end
	HUD.atualizar = atualizar
	ctx.aoMudar(atualizar)
	ctx.aCada(atualizar)
end

function HUD.nomeEvento(ctx, id)
	for _, e in ipairs(ctx.Config.EVENTOS.LISTA) do if e.id == id then return e.nome end end
	return id
end

return HUD
