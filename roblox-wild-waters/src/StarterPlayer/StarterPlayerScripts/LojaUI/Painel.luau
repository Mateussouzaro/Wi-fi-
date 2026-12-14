-- Wild Waters: painel das lojas e botões do HUD (Story: WILD-LOJAS). Só apresentação: quem decide é o servidor.
-- Mobile primeiro: desenhado em "unidades de celular" (altura 360) e ampliado no PC (UIScale, como PescaUI/Interface).
-- Ícones e botões do pack SKILLTEUS V8 dev-supply enviados como Image do dono (Ids.imagens: ui_loja, ui_vip, ui_comprar,
-- ic_*). HUD: botões Loja e VIP embaixo do botão de peixes (canto de cima, longe do pulo, do analógico e da briga).
-- Painel: abas Barcos / Varas / Molinetes / Iscas / VIP; cards com vista 3D (ViewportFrame: barco de
-- ReplicatedStorage.Modelos.Barcos, vara de Modelos.Vara tingida), barras de status, preço com moeda (ou diamante =
-- Robux), estados comprar / equipar / equipado / chegando em breve; diálogo de confirmação; aviso de moedas insuficientes.
-- O cliente liga ui.on.comprar(cat, id), ui.on.equipar(cat, id), ui.on.robux(cat, id) e chama ui:dados / abrir / aviso.
local Painel = {}

local BRANCO = Color3.fromRGB(255, 255, 255)
local ESCURO = Color3.fromRGB(16, 26, 30)
local PAINEL = Color3.fromRGB(22, 36, 40)
local CARD = Color3.fromRGB(32, 50, 56)
local DESTAQUE = Color3.fromRGB(64, 196, 150)
local OURO = Color3.fromRGB(250, 204, 72)
local PERIGO = Color3.fromRGB(232, 84, 64)
local AZUL = Color3.fromRGB(44, 96, 112)
local ABAS = { "barcos", "varas", "molinetes", "iscas", "vip" }
local CARD_L, CARD_A = 176, 196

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
	local f = nova("Frame", pai, nome, { Size = tam, Position = pos, BackgroundColor3 = cor or PAINEL, BackgroundTransparency = tr or 0.1,
		BorderSizePixel = 0 })
	for k, v in pairs(props or {}) do f[k] = v end
	return f
end
local function texto(pai, nome, tam, pos, txt, ts, cor, props)
	local t = nova("TextLabel", pai, nome, { Size = tam, Position = pos, BackgroundTransparency = 1, Text = txt or "", TextSize = ts or 14,
		TextColor3 = cor or BRANCO, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left })
	for k, v in pairs(props or {}) do t[k] = v end
	return t
end
local function botao(pai, nome, tam, pos, txt, ts, cor, props)
	local b = nova("TextButton", pai, nome, { Size = tam, Position = pos, BackgroundColor3 = cor or DESTAQUE, BorderSizePixel = 0,
		Text = txt or "", TextSize = ts or 15, TextColor3 = BRANCO, Font = Enum.Font.GothamBold, AutoButtonColor = true })
	for k, v in pairs(props or {}) do b[k] = v end
	canto(b, 10)
	borda(b, ESCURO, 2, 0.35)
	return b
end
local function imagem(id) return (id and id ~= 0) and ("rbxassetid://" .. string.format("%.0f", id)) or "" end
local function icone(pai, nome, tam, pos, id, props)
	local i = nova("ImageLabel", pai, nome, { Size = tam, Position = pos, BackgroundTransparency = 1, Image = imagem(id),
		ScaleType = Enum.ScaleType.Fit })
	for k, v in pairs(props or {}) do i[k] = v end
	return i
end
--- Botão de imagem do pack (ImageButton; sem a imagem aprovada, a cor de fundo e o texto de reserva aparecem).
local function botaoImagem(pai, nome, tam, pos, id, reserva, cor, props)
	local b = nova("ImageButton", pai, nome, { Size = tam, Position = pos, Image = imagem(id), ScaleType = Enum.ScaleType.Fit,
		BackgroundColor3 = cor or DESTAQUE, BackgroundTransparency = (id and id ~= 0) and 1 or 0, BorderSizePixel = 0, AutoButtonColor = true })
	for k, v in pairs(props or {}) do b[k] = v end
	canto(b, 10)
	if not (id and id ~= 0) then
		texto(b, "Reserva", UDim2.fromScale(1, 1), UDim2.new(), reserva, 15, BRANCO, { TextXAlignment = Enum.TextXAlignment.Center })
	end
	return b
end

--- 12345 -> "12.345"
function Painel.numero(n)
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then out = out:sub(2) end
	return out
end

-- cores de cada peça da vara para o item (mesma regra do servidor: Modules/Vara.cores)
local function coresVara(Config, vara, mol)
	local c = {}
	for k, v in pairs(Config.VARA.CORES) do c[k] = v end
	if vara and vara.cores then
		c["Cabo"] = vara.cores.Cabo or c["Cabo"]
		for k = 1, 3 do c["Seg" .. k] = vara.cores.Seg end
		c["Seg4"] = vara.cores.Ponta or c["Seg4"]
	end
	if mol and mol.cor then c["Molinete"] = mol.cor end
	return c
end

--- Põe o modelo m (Model) na vista vp com uma câmera que enquadra a caixa dele. -> passo(dt) que gira o modelo
function Painel.vista(vp, m)
	for _, c in ipairs(vp:GetChildren()) do
		if c:IsA("Model") or c:IsA("Camera") or c:IsA("BasePart") then c:Destroy() end
	end
	if not m then return nil end
	m.Parent = vp
	local cf, tam = m:GetBoundingBox()
	local centro = cf.Position
	local r = math.max(tam.X, tam.Y, tam.Z)
	local cam = nova("Camera", vp, "Camera", { FieldOfView = 30 })
	cam.CFrame = CFrame.lookAt(centro + Vector3.new(r * 1.25, r * 0.7, r * 1.6), centro)
	vp.CurrentCamera = cam
	local rel = CFrame.new(centro):ToObjectSpace(m:GetPivot()) -- o modelo gira em volta do centro da caixa
	local a = 0
	return function(dt)
		a += dt * 0.6
		m:PivotTo(CFrame.new(centro) * CFrame.Angles(0, a, 0) * rel)
	end
end

--- Cria o HUD da loja e o painel em playerGui. Ids = Shared/Ids; modelos = ReplicatedStorage.Modelos (ou nil). -> ui
function Painel.criar(playerGui, Config, Loja, Ids, T, camera, modelos)
	local img = Ids.imagens or {}
	local ui = { on = {}, abaAtual = "barcos", dadosAtuais = nil, cards = {}, giros = {}, pendente = nil }
	local function chamar(n, ...) if ui.on[n] then ui.on[n](...) end end
	local sg = nova("ScreenGui", playerGui, "LojaGui", { ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 7,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local raiz = caixa(sg, "Raiz", UDim2.fromScale(1, 1), UDim2.new(), PAINEL, 1)
	local escala = nova("UIScale", raiz, "Escala", { Scale = 1 })
	ui.gui, ui.raiz = sg, raiz
	local function ajustar()
		local vp = camera and camera.ViewportSize
		if not vp then return end
		local s = math.clamp(vp.Y / 360, 1, 1.6)
		escala.Scale = s
		raiz.Size = UDim2.fromScale(1 / s, 1 / s)
	end

	-- HUD: Loja e VIP embaixo do botão de peixes (PescaUI: 132 x 44 em (direita 10, topo 8))
	ui.botaoLoja = botaoImagem(raiz, "BotaoLoja", UDim2.fromOffset(52, 52), UDim2.new(1, -10, 0, 58), img.ui_loja, "Loja", AZUL,
		{ AnchorPoint = Vector2.new(1, 0) })
	ui.botaoVip = botaoImagem(raiz, "BotaoVip", UDim2.fromOffset(52, 52), UDim2.new(1, -68, 0, 58), img.ui_vip, "VIP", OURO,
		{ AnchorPoint = Vector2.new(1, 0) })
	ui.botaoLoja.Activated:Connect(function() ui:abrir(ui.abaAtual == "vip" and "barcos" or ui.abaAtual) end)
	ui.botaoVip.Activated:Connect(function() ui:abrir("vip") end)

	-- painel
	local p = caixa(raiz, "Painel", UDim2.fromOffset(600, 304), UDim2.fromScale(0.5, 0.5), PAINEL, 0.04,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 10 })
	canto(p, 14)
	borda(p, ESCURO, 2, 0.1)
	ui.painel = p
	ui.titulo = texto(p, "Titulo", UDim2.fromOffset(250, 34), UDim2.fromOffset(14, 6), "", 20)
	local saldo = caixa(p, "Saldo", UDim2.fromOffset(176, 36), UDim2.new(1, -236, 0, 6), ESCURO, 0.3)
	canto(saldo, 10)
	icone(saldo, "Moeda", UDim2.fromOffset(28, 28), UDim2.fromOffset(6, 4), img.ic_moeda)
	ui.saldo = texto(saldo, "Valor", UDim2.fromOffset(136, 36), UDim2.fromOffset(38, 0), "0", 18, OURO)
	ui.botaoFechar = botao(p, "Fechar", UDim2.fromOffset(44, 44), UDim2.new(1, -52, 0, 2), T.FECHAR, 20, PERIGO)
	ui.botaoFechar.Activated:Connect(function() ui:fechar() end)
	ui.abas = {}
	for i, a in ipairs(ABAS) do
		local b = botao(p, "Aba_" .. a, UDim2.fromOffset(110, 44), UDim2.fromOffset(13 + (i - 1) * 116, 48), T.ABAS[a], 15,
			a == "vip" and Color3.fromRGB(176, 128, 30) or AZUL)
		if a == "vip" then icone(b, "Icone", UDim2.fromOffset(30, 30), UDim2.fromOffset(6, 7), img.ui_vip) end
		b.Activated:Connect(function() ui:aba(a) end)
		ui.abas[a] = b
	end
	ui.lista = nova("ScrollingFrame", p, "Lista", { Size = UDim2.fromOffset(580, 204), Position = UDim2.fromOffset(10, 96),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new() })
	nova("UIListLayout", ui.lista, "Layout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder })
	ui.toast = texto(p, "Aviso", UDim2.fromOffset(380, 32), UDim2.new(0.5, 0, 1, -6), "", 15, BRANCO,
		{ AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 0.15, BackgroundColor3 = ESCURO, Visible = false,
			TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	canto(ui.toast, 10)

	-- diálogo (confirmação / moedas insuficientes)
	local dlg = caixa(raiz, "Dialogo", UDim2.fromOffset(360, 176), UDim2.fromScale(0.5, 0.5), ESCURO, 0.02,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 20 })
	canto(dlg, 14)
	borda(dlg, OURO, 2, 0.2)
	ui.dialogo = dlg
	ui.dlgTexto = texto(dlg, "Texto", UDim2.new(1, -28, 0, 96), UDim2.fromOffset(14, 10), "", 17, BRANCO,
		{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	ui.dlgSim = botaoImagem(dlg, "Sim", UDim2.fromOffset(140, 52), UDim2.fromOffset(28, 112), img.ui_comprar, T.SIM, DESTAQUE)
	ui.dlgNao = botao(dlg, "Cancelar", UDim2.fromOffset(140, 48), UDim2.new(1, -168, 0, 114), T.CANCELAR, 16, Color3.fromRGB(96, 104, 110))
	ui.dlgSim.Activated:Connect(function()
		local pend = ui.pendente
		ui:fecharDialogo()
		if pend then chamar(pend.acao, pend.cat, pend.id) end
	end)
	ui.dlgNao.Activated:Connect(function() ui:fecharDialogo() end)

	local function d() return ui.dadosAtuais or { dinheiro = 0, loja = { barcos = {}, varas = {}, molinetes = {}, iscas = {}, equip = {} } } end

	local function itensDa(aba)
		local t = {}
		if aba == "vip" then
			for _, cat in ipairs(Loja.CATEGORIAS) do
				for _, it in ipairs(Loja.lista(cat)) do if it.robux then table.insert(t, { cat, it }) end end
			end
		else
			for _, it in ipairs(Loja.lista(aba)) do table.insert(t, { aba, it }) end
		end
		return t
	end

	local STATUS = {
		barcos = { { "vmax", "ic_velocidade" }, { "acel", "ic_relogio" }, { "giro", "ic_giro" }, { "estab", "ic_martelo" },
			{ "assentos", nil }, { "carga", "ic_bau" } },
		varas = { { "alcance", "ic_alvo" }, { "tensao", "ic_martelo" }, { "recolher", "ic_relogio" }, { "sorte", "ic_sorte" } },
		molinetes = { { "tensao", "ic_martelo" }, { "recolher", "ic_relogio" }, { "sorte", "ic_sorte" } },
		iscas = { { "sorte", "ic_sorte" } },
	}

	local function vistaDe(card, cat, it)
		if not modelos then return end
		local m
		if cat == "barcos" then
			local v = modelos:FindFirstChild("Barcos") and modelos.Barcos:FindFirstChild(it.id)
			m = v and v:Clone()
		elseif cat == "varas" or cat == "molinetes" then
			local v = modelos:FindFirstChild("Vara")
			if v then
				m = v:Clone()
				local cores = coresVara(Config, cat == "varas" and it or Loja.inicial("varas"), cat == "molinetes" and it or nil)
				for _, pt in ipairs(m:GetChildren()) do
					if pt:IsA("BasePart") and cores[pt.Name] then pt.Color = cores[pt.Name] end
				end
			end
		end
		if m then
			local passo = Painel.vista(card.vista, m)
			if passo then table.insert(ui.giros, passo) end
		end
	end

	local function card(cat, it, ordem)
		local dd = d()
		local lj = dd.loja
		local c = caixa(ui.lista, "Card_" .. it.id, UDim2.fromOffset(CARD_L, CARD_A), UDim2.new(), CARD, 0.05, { LayoutOrder = ordem })
		canto(c, 12)
		if it.vip then borda(c, OURO, 2, 0.1) end
		local tem = Loja.tem(lj, cat, it.id)
		local equipado = (lj.equip or {})[Loja.EQUIP[cat]] == it.id
		local disp = Loja.disponivel(cat, it, Ids)
		local nome = it.nome
		if cat == "iscas" and (lj.iscas[it.id] or 0) > 0 then nome = nome .. " x" .. lj.iscas[it.id] end
		texto(c, "Nome", UDim2.fromOffset(164, 20), UDim2.fromOffset(6, 3), nome, 14, it.vip and OURO or BRANCO, { TextScaled = true })
		local reg = { frame = c }
		if cat == "iscas" then
			reg.vista = caixa(c, "Vista", UDim2.fromOffset(164, 58), UDim2.fromOffset(6, 24), Color3.fromRGB(34, 70, 76), 0.2)
			icone(reg.vista, "Icone", UDim2.fromOffset(54, 54), UDim2.new(0.5, -27, 0, 2), img[it.icone or "ic_sorte"])
		else
			reg.vista = nova("ViewportFrame", c, "Vista", { Size = UDim2.fromOffset(164, 58), Position = UDim2.fromOffset(6, 24),
				BackgroundColor3 = Color3.fromRGB(34, 70, 76), BackgroundTransparency = 0.2, BorderSizePixel = 0,
				Ambient = Color3.fromRGB(150, 150, 150), LightColor = Color3.fromRGB(255, 244, 228), LightDirection = Vector3.new(-1, -1, -0.5) })
		end
		canto(reg.vista, 8)
		if not disp then
			reg.selo = texto(c, "Selo", UDim2.fromOffset(164, 20), UDim2.fromOffset(6, 62), T.EM_BREVE, 13, ESCURO,
				{ BackgroundTransparency = 0.05, BackgroundColor3 = OURO, TextXAlignment = Enum.TextXAlignment.Center })
		elseif equipado then
			reg.selo = texto(c, "Selo", UDim2.fromOffset(84, 18), UDim2.fromOffset(6, 64), cat == "iscas" and T.NO_ANZOL or T.EQUIPADO, 12,
				ESCURO, { BackgroundTransparency = 0.05, BackgroundColor3 = DESTAQUE, TextXAlignment = Enum.TextXAlignment.Center })
		end
		-- status: 2 colunas x 3 linhas (ícone + barra, ou ícone + número)
		local lista = STATUS[cat] or {}
		for i, s in ipairs(lista) do
			local col, lin = (i - 1) % 2, math.floor((i - 1) / 2)
			local x, y = 6 + col * 84, 86 + lin * 16
			if s[1] == "assentos" then
				texto(c, "Status_assentos", UDim2.fromOffset(80, 14), UDim2.fromOffset(x, y), string.format(T.LUGARES, Loja.assentos and Loja.assentos(it) or it.assentos or 1), 11)
			else
				icone(c, "Icone_" .. s[1], UDim2.fromOffset(14, 14), UDim2.fromOffset(x, y), img[s[2]])
				if s[1] == "carga" then
					texto(c, "Status_carga", UDim2.fromOffset(62, 14), UDim2.fromOffset(x + 18, y), tostring(it.carga or 0), 12)
				else
					local fundo = caixa(c, "Status_" .. s[1], UDim2.fromOffset(62, 7), UDim2.fromOffset(x + 18, y + 4), ESCURO, 0.1)
					canto(fundo, 3)
					local cheio = caixa(fundo, "Barra", UDim2.fromScale(Loja.barra(s[1], it[s[1]]), 1), UDim2.new(), OURO, 0)
					canto(cheio, 3)
				end
			end
		end
		if cat == "iscas" then
			local nomes = {}
			for _, e in ipairs(Config.ESPECIES) do if it.especies and it.especies[e.id] then table.insert(nomes, e.nome) end end
			texto(c, "Bonus", UDim2.fromOffset(164, 28), UDim2.fromOffset(6, 102), #nomes > 0 and string.format(T.BONUS, table.concat(nomes, ", "))
				or T.SEM_BONUS, 11, BRANCO, { TextWrapped = true })
		end
		-- preço
		local preco
		if it.robux then
			icone(c, "IconePreco", UDim2.fromOffset(18, 18), UDim2.fromOffset(6, 132), img.ic_diamante)
			preco = string.format(T.ROBUX, tostring(ui.precosRobux and ui.precosRobux[it.id] or it.robux.preco))
		else
			icone(c, "IconePreco", UDim2.fromOffset(18, 18), UDim2.fromOffset(6, 132), img.ic_moeda)
			preco = (it.preco or 0) == 0 and T.GRATIS or Painel.numero(it.preco)
		end
		if cat == "iscas" then preco = preco .. " · " .. string.format(T.PACOTE, it.pacote) end
		texto(c, "Preco", UDim2.fromOffset(140, 18), UDim2.fromOffset(28, 132), (tem and cat ~= "iscas") and T.SEU or preco, 14, OURO)
		-- ação
		local function confirmar()
			if it.robux then
				ui.pendente = { acao = "robux", cat = cat, id = it.id }
				ui:dialogar(string.format(T.CONFIRMAR_ROBUX, it.nome), true)
			elseif (d().dinheiro or 0) < (it.preco or 0) then
				ui.pendente = nil
				ui:dialogar(string.format(T.SEM_MOEDAS, Painel.numero((it.preco or 0) - (d().dinheiro or 0))), false)
			else
				ui.pendente = { acao = "comprar", cat = cat, id = it.id }
				ui:dialogar(string.format(T.CONFIRMAR, it.nome, Painel.numero(it.preco or 0)), true)
			end
		end
		local yb = CARD_A - 48
		if not disp then
			texto(c, "Estado", UDim2.fromOffset(164, 44), UDim2.fromOffset(6, yb), T.EM_BREVE_CURTO, 15, Color3.fromRGB(180, 190, 196),
				{ TextXAlignment = Enum.TextXAlignment.Center })
		elseif cat == "iscas" then
			reg.comprar = botaoImagem(c, "Comprar", UDim2.fromOffset(96, 44), UDim2.fromOffset(6, yb), img.ui_comprar, T.SIM, DESTAQUE)
			reg.comprar.Activated:Connect(confirmar)
			if tem and not equipado then
				reg.equipar = botao(c, "Equipar", UDim2.fromOffset(62, 44), UDim2.fromOffset(108, yb), T.USAR, 15, AZUL)
				reg.equipar.Activated:Connect(function() chamar("equipar", cat, it.id) end)
			end
		elseif not tem then
			reg.comprar = botaoImagem(c, "Comprar", UDim2.fromOffset(164, 44), UDim2.fromOffset(6, yb), img.ui_comprar, T.SIM, DESTAQUE)
			reg.comprar.Activated:Connect(confirmar)
		elseif not equipado then
			reg.equipar = botao(c, "Equipar", UDim2.fromOffset(164, 44), UDim2.fromOffset(6, yb), cat == "barcos" and T.USAR or T.EQUIPAR, 16, AZUL)
			reg.equipar.Activated:Connect(function() chamar("equipar", cat, it.id) end)
		else
			texto(c, "Estado", UDim2.fromOffset(164, 44), UDim2.fromOffset(6, yb), T.EQUIPADO, 16, DESTAQUE,
				{ TextXAlignment = Enum.TextXAlignment.Center })
		end
		ui.cards[it.id] = reg
		vistaDe(reg, cat, it)
	end

	local function montar()
		ui.giros = {}
		ui.cards = {}
		for _, c in ipairs(ui.lista:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		local itens = itensDa(ui.abaAtual)
		for i, x in ipairs(itens) do card(x[1], x[2], i) end
		ui.lista.CanvasSize = UDim2.fromOffset(#itens * (CARD_L + 8), 0)
		for a, b in pairs(ui.abas) do
			b.BackgroundTransparency = a == ui.abaAtual and 0 or 0.45
		end
		ui.titulo.Text = T.TITULO[ui.abaAtual]
	end
	ui.montar = montar

	--- Dados do servidor (remoto Dados: dinheiro e loja).
	function ui:dados(dd)
		self.dadosAtuais = dd
		self.saldo.Text = Painel.numero(dd.dinheiro or 0)
		if self.painel.Visible then montar() end
	end
	--- Abre o painel na aba.
	function ui:abrir(aba)
		self.abaAtual = table.find(ABAS, aba) and aba or "barcos"
		self.painel.Visible = true
		montar()
	end
	function ui:aba(aba)
		self.abaAtual = aba
		montar()
	end
	function ui:fechar()
		self.painel.Visible = false
		self:fecharDialogo()
		self.giros = {}
	end
	--- Diálogo: comConfirmar = Comprar + Cancelar; senão só Entendi.
	function ui:dialogar(txt, comConfirmar)
		self.dlgTexto.Text = txt
		self.dlgSim.Visible = comConfirmar == true
		self.dlgNao.Text = comConfirmar and T.CANCELAR or T.OK
		self.dlgNao.Position = comConfirmar and UDim2.new(1, -168, 0, 114) or UDim2.new(0.5, -70, 0, 114)
		self.dialogo.Visible = true
	end
	function ui:fecharDialogo()
		self.dialogo.Visible = false
		self.pendente = nil
	end
	--- Aviso curto no rodapé do painel (o cliente esconde depois de uns segundos).
	function ui:aviso(txt)
		self.toast.Text = txt or ""
		self.toast.Visible = txt ~= nil and txt ~= ""
	end
	--- Gira as vistas 3D da aba aberta.
	function ui:passo(dt)
		if not self.painel.Visible then return end
		for _, f in ipairs(self.giros) do f(dt) end
	end

	if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar) end
	ajustar()
	return ui
end

--- Moeda do HUD da pesca (PescaGui.Raiz.HUD.Moeda) vira o ícone de moeda do pack.
function Painel.decorarHud(playerGui, Ids)
	local id = (Ids.imagens or {}).ic_moeda
	local pg = playerGui:FindFirstChild("PescaGui")
	local m = pg and pg:FindFirstChild("Raiz") and pg.Raiz:FindFirstChild("HUD") and pg.Raiz.HUD:FindFirstChild("Moeda")
	if not (m and id and id ~= 0) or m:FindFirstChild("Icone") then return false end
	m.BackgroundTransparency = 1
	local b = m:FindFirstChildOfClass("UIStroke")
	if b then b.Enabled = false end
	icone(m, "Icone", UDim2.new(1, 4, 1, 4), UDim2.fromOffset(-2, -2), id)
	return true
end

return Painel
