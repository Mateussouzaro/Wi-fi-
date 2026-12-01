-- Interface (ModuleScript under the client LocalScript): every screen of MAGIC ERA, built for a phone
-- held sideways (it scales up on bigger screens).
--   main menu (Jogar, Configurações, Atualizações, Créditos) · HUD (life, mana, XP, level, coins, rank,
--   mission tracker, boss bar, big spell buttons around the attack button, dodge, block, sprint, flight,
--   stance) · panels: Inventário, Grimório, Status, Missões, Mapa, Esquadrão, Loja, Configurações,
--   NPC dialogue · toasts.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local A = require(game:GetService("ReplicatedStorage"):WaitForChild("AssetIds")) -- the visual pack's images
local plr = Players.LocalPlayer
-- gameplay timers follow the server clock (cooldowns match the server, tests can drive it)
local function relogio() return workspace:GetServerTimeNow() end

local M = {}
M.E = nil -- the last state from the server
M.cds = {} -- [slot] = relogio() when ready
M.aberto = nil
local ctx = nil -- { enviar(nome, ...), lancar(slot), atacar(), esquivar(), bloquear(on), correr(on), voar(on), efeitos, aoJogar() }
local gui, hud, painel, conteudo, tituloPainel = nil, nil, nil, nil, nil
local W = {}
local UI = {}
local P = {} -- panel builders

local COR = {
	fundo = Color3.fromRGB(20, 15, 28), painel = Color3.fromRGB(34, 26, 46), linha = Color3.fromRGB(48, 38, 62),
	ouro = Color3.fromRGB(255, 205, 110), texto = Color3.fromRGB(240, 235, 250), suave = Color3.fromRGB(175, 165, 195),
	vida = Color3.fromRGB(220, 60, 70), mana = Color3.fromRGB(70, 140, 255), xp = Color3.fromRGB(255, 200, 80),
	verde = Color3.fromRGB(90, 200, 120), vermelho = Color3.fromRGB(220, 80, 80),
}
M.COR = COR

-- ------------------------------------------------------------------ small UI kit
function UI.novo(cls, props, pai)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = pai
	return o
end
function UI.canto(o, r) UI.novo("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) return o end
function UI.borda(o, cor, esp)
	if o:GetAttribute("Estilo") then return o end -- the picture already has its black outline
	UI.novo("UIStroke", { Color = cor or COR.ouro, Thickness = esp or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end
function UI.caixa(pai, pos, tam, cor, transp)
	local f = UI.novo("Frame", { Position = pos, Size = tam, BackgroundColor3 = cor or COR.painel, BackgroundTransparency = transp or 0.1, BorderSizePixel = 0 }, pai)
	return f
end
function UI.texto(pai, txt, pos, tam, cor, fonte, alinhar)
	local l = UI.novo("TextLabel", {
		Position = pos, Size = tam, BackgroundTransparency = 1, Text = txt, TextColor3 = cor or COR.texto,
		Font = fonte or Enum.Font.GothamMedium, TextScaled = true, TextWrapped = true,
		TextXAlignment = alinhar or Enum.TextXAlignment.Center,
	}, pai)
	UI.novo("UITextSizeConstraint", { MaxTextSize = 30 }, l)
	return l
end
-- ------------------------------------------------------------------ the button style
-- Slanted game buttons: a white picture with a black outline, shading, halftone dots and a light stripe,
-- tinted with the button's colour; bold text with a black outline; pressing shrinks and tilts it and a
-- gleam sweeps across. The button keeps its Text and BackgroundColor3 (a label and the picture follow them).
local function vivo(c)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.clamp(s * 1.1 + 0.12, 0, 1), math.clamp(math.max(v, 0.6) * 1.08, 0, 1))
end
UI.vivo = vivo
local FORMAS = {
	botao = { img = "ui_botao", h = 176, fatia = { 74, 0, 438, 176 } },
	tile = { img = "ui_tile", h = 260 },
	redondo = { img = "ui_redondo", h = 256 },
}
function UI.brilhar(b)
	local g = b:FindFirstChild("Brilho")
	local gr = g and g:FindFirstChildOfClass("UIGradient")
	if not gr then return end
	gr.Offset = Vector2.new(-1, 0)
	TweenService:Create(gr, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Offset = Vector2.new(1, 0) }):Play()
end
function UI.estilizar(b, forma, semTexto)
	local F = FORMAS[forma or "botao"]
	b:SetAttribute("Estilo", forma or "botao")
	b.AutoButtonColor = false
	local base = UI.novo("ImageLabel", { Name = "Fundo", BackgroundTransparency = 1, Image = A[F.img] or "", ImageColor3 = vivo(b.BackgroundColor3), Size = UDim2.new(1, 0, 1, 0), ZIndex = 0 }, b)
	if F.fatia then
		base.ScaleType = Enum.ScaleType.Slice
		base.SliceCenter = Rect.new(F.fatia[1], F.fatia[2], F.fatia[3], F.fatia[4])
		local function ajustar()
			local h = b.AbsoluteSize.Y
			if h and h > 0 then base.SliceScale = math.clamp(h / F.h, 0.05, 1) end
		end
		ajustar()
		b:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	else
		base.ScaleType = Enum.ScaleType.Stretch
	end
	local brilho = UI.novo("ImageLabel", { Name = "Brilho", BackgroundTransparency = 1, Image = A[F.img .. "_mascara"] or "", Size = UDim2.new(1, 0, 1, 0), ZIndex = 0, ScaleType = base.ScaleType }, b)
	if F.fatia then brilho.SliceCenter = base.SliceCenter end
	UI.novo("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, brilho)
	-- the colour and the dimming follow the button's own properties
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function() base.ImageColor3 = vivo(b.BackgroundColor3) end)
	local function transp()
		local v = b.BackgroundTransparency or 0
		if v ~= 1 then
			base.ImageTransparency = v >= 0.5 and 0.45 or 0
			b.BackgroundTransparency = 1
		end
	end
	transp()
	b:GetPropertyChangedSignal("BackgroundTransparency"):Connect(transp)
	if not semTexto then
		b.TextTransparency = 1
		local t = UI.novo("TextLabel", { Name = "Texto", BackgroundTransparency = 1, Position = UDim2.new(0.08, 0, 0.1, 0), Size = UDim2.new(0.84, 0, 0.78, 0),
			Text = b.Text, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, TextWrapped = true }, b)
		UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, t)
		UI.novo("UITextSizeConstraint", { MaxTextSize = 26 }, t)
		b:GetPropertyChangedSignal("Text"):Connect(function() t.Text = b.Text end)
	end
	-- press: shrink and lean, then the gleam; release: back
	local esc = UI.novo("UIScale", { Name = "Escala", Scale = 1 }, b)
	local function voltar() TweenService:Create(esc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play() TweenService:Create(b, TweenInfo.new(0.18), { Rotation = 0 }):Play() end
	b.MouseButton1Down:Connect(function()
		TweenService:Create(esc, TweenInfo.new(0.08), { Scale = 0.9 }):Play()
		TweenService:Create(b, TweenInfo.new(0.08), { Rotation = -3 }):Play()
		UI.brilhar(b)
	end)
	b.MouseButton1Up:Connect(voltar)
	b.MouseLeave:Connect(voltar)
	-- hover: a smooth grow (the "smooth" effect of the Framewisp plugins: 1.08)
	b.MouseEnter:Connect(function() TweenService:Create(esc, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.08 }):Play() end)
	return b
end
-- "tilt": a quick wiggle that calls the eye to a highlighted button (with its gleam)
function UI.inclinar(b)
	task.spawn(function()
		for _, r in ipairs({ 4, -3.5, 2, 0 }) do
			TweenService:Create(b, TweenInfo.new(0.09, Enum.EasingStyle.Sine), { Rotation = r }):Play()
			task.wait(0.09)
		end
	end)
end
function UI.botao(pai, txt, pos, tam, cor, fn, fonte, forma)
	local b = UI.novo("TextButton", {
		Position = pos, Size = tam, BackgroundColor3 = cor or COR.linha, BorderSizePixel = 0, Text = txt,
		TextColor3 = COR.texto, Font = fonte or Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = true,
	}, pai)
	UI.estilizar(b, forma or "botao")
	if fn then b.MouseButton1Click:Connect(function()
		if ctx and ctx.efeitos then ctx.clique() end
		fn()
	end) end
	return b
end
-- slanted bars (life, mana, XP): a dark slanted frame and a tinted slanted fill (9-slice, any width)
function UI.barra(pai, pos, tam, cor, rotulo)
	local fundo = UI.caixa(pai, pos, tam, Color3.fromRGB(15, 10, 20), 1)
	local function fatia(img)
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = Rect.new(40, 0, 472, 64)
		local function ajustar()
			local h = fundo.AbsoluteSize.Y
			if h and h > 0 then img.SliceScale = math.clamp(h / 64, 0.05, 1) end
		end
		ajustar()
		fundo:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	end
	local moldura = UI.novo("ImageLabel", { Name = "Moldura", BackgroundTransparency = 1, Image = A.ui_barra_fundo or "", Size = UDim2.new(1, 0, 1, 0) }, fundo)
	fatia(moldura)
	local enche = UI.novo("ImageLabel", { Name = "Cheia", BackgroundTransparency = 1, Image = A.ui_barra_cheia or "", ImageColor3 = cor, Size = UDim2.new(1, 0, 1, 0) }, fundo)
	fatia(enche)
	local t = UI.texto(fundo, rotulo or "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.texto, Enum.Font.FredokaOne)
	UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, t)
	t.ZIndex = 3
	return enche, t
end
function UI.imagem(pai, img, pos, tam, ajuste)
	return UI.novo("ImageLabel", { Position = pos, Size = tam, BackgroundTransparency = 1, Image = img or "", ScaleType = ajuste or Enum.ScaleType.Fit }, pai)
end
M.UI = UI
M.A = A
-- the pictures of the pack for an item slot, a spell, a rank and a squad
local ITEM_IMG = { arma = "item_arma", armadura = "item_armadura", capa = "item_capa", botas = "item_botas", acessorio = "item_acessorio" }
function M.imgItem(def) return A[ITEM_IMG[def.slot]] or "" end
local ICONE_TIPO = { projetil = 1, area = 3, aura = 4, linha = 5, investida = 6, escudo = 7, cura = 4, teleporte = 4 }
function M.imgMagia(atr, slot)
	local m = atr.magias[slot]
	local i = slot == 4 and 2 or (ICONE_TIPO[m.tipo] or 1)
	if atr.id == "agua" then return A["magia" .. i] or "", Color3.new(1, 1, 1) end
	local cor = atr.id == "antimagia" and Color3.fromRGB(230, 60, 70) or atr.cor:Lerp(Color3.new(1, 1, 1), 0.2)
	return A["magia" .. i .. "_cinza"] or "", cor
end
function M.imgRank(nome)
	for i, r in ipairs(C.RANKS) do if r.nome == nome then return A["insignia" .. i] or "" end end
	return A.insignia1 or ""
end
local LIDER = { grifos = 1, corvos = 3, fenix = 4, lobos = 2, serpentes = 5 }
function M.imgLider(id) return A["lider" .. (LIDER[id] or 1)] or "" end

-- ------------------------------------------------------------------ toasts
-- the name of the land the knight walks into, big and centred, then it fades (Aurélia <-> the Vale)
function M.regiao(nome, sub, cor)
	if not hud then return end
	local velho = hud:FindFirstChild("Regiao")
	if velho then velho:Destroy() end
	local f = UI.novo("Frame", { Name = "Regiao", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.new(0.6, 0, 0.16, 0) }, hud)
	local t = UI.texto(f, nome, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.62, 0), cor or COR.ouro, Enum.Font.FredokaOne)
	t.Name = "Nome"
	local st = UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, t)
	local s2 = UI.texto(f, sub or "", UDim2.new(0.1, 0, 0.62, 0), UDim2.new(0.8, 0, 0.34, 0), Color3.new(1, 1, 1), Enum.Font.FredokaOne)
	s2.Name = "Sub"
	UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, s2)
	local esc = UI.novo("UIScale", { Scale = 0.8 }, f)
	TweenService:Create(esc, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(3.5, function()
		if not f.Parent then return end
		for _, o in ipairs({ t, s2 }) do TweenService:Create(o, TweenInfo.new(0.8), { TextTransparency = 1 }):Play() end
		TweenService:Create(st, TweenInfo.new(0.8), { Transparency = 1 }):Play()
		task.delay(0.9, function() f:Destroy() end)
	end)
	return f
end

function M.toast(txt, cor)
	if not W.toasts then return end
	local l = UI.texto(W.toasts, txt, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 26), cor or COR.texto, Enum.Font.GothamBold)
	l.BackgroundColor3 = Color3.fromRGB(10, 8, 14)
	l.BackgroundTransparency = 0.35
	l.Font = Enum.Font.FredokaOne
	UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, l)
	M.ordemToast = (M.ordemToast or 0) + 1
	l.LayoutOrder = M.ordemToast
	UI.canto(l, 6)
	local filhos = W.toasts:GetChildren()
	local n = 0
	for _, f in ipairs(filhos) do if f:IsA("TextLabel") then n = n + 1 end end
	if n > 4 then
		for _, f in ipairs(filhos) do if f:IsA("TextLabel") and f ~= l then f:Destroy() break end end
	end
	task.delay(3.2, function()
		if l.Parent then
			TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.delay(0.55, function() l:Destroy() end)
		end
	end)
end

-- ------------------------------------------------------------------ main menu
-- The menu IS the pack's picture (02_Menu_Principal): it keeps its proportions and every button
-- drawn on it has a real button on top (Continuar Aventura, Novo Jogo, Configurações, Atualizações,
-- Créditos, Sair). The side panel opens over the knight on the right.
local MENU_BOTOES = { -- scale of the picture (786 x 360): x, y, w, h of each drawn button
	{ "Continuar", 148, 125, 230, 35 }, { "NovoJogo", 148, 166, 230, 34 }, { "Configuracoes", 148, 201, 230, 33 },
	{ "Atualizacoes", 148, 236, 230, 32 }, { "Creditos", 148, 270, 230, 32 }, { "Sair", 148, 304, 230, 32 },
}
function M.menuPrincipal(aoJogar)
	local mg = UI.novo("ScreenGui", { Name = "MenuPrincipal", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, plr:WaitForChild("PlayerGui"))
	local fundo = UI.caixa(mg, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Color3.fromRGB(8, 10, 20), 0)
	fundo.Name = "Fundo"
	local quadro = UI.caixa(fundo, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, 0, 1, 0), Color3.fromRGB(8, 10, 20), 1)
	quadro.Name = "Quadro"
	quadro.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.novo("UIAspectRatioConstraint", { AspectRatio = 786 / 360 }, quadro)
	local img = UI.imagem(quadro, A.menu, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Enum.ScaleType.Stretch)
	img.Name = "Imagem"
	-- the little leftover of the board at the bottom left becomes the version tag
	local versao = UI.caixa(quadro, UDim2.new(0, 0, 0.895, 0), UDim2.new(0.085, 0, 0.105, 0), Color3.fromRGB(10, 10, 18), 0)
	UI.texto(versao, "v" .. C.VERSAO, UDim2.new(0.05, 0, 0.15, 0), UDim2.new(0.9, 0, 0.7, 0), COR.suave, Enum.Font.GothamBold)
	local lado = UI.caixa(quadro, UDim2.new(0.53, 0, 0.1, 0), UDim2.new(0.44, 0, 0.8, 0), COR.painel, 0.08)
	lado.Name = "Lado"
	lado.Visible = false
	local function mostrar(titulo, linhas, botaoTexto, botaoFn)
		lado:ClearAllChildren()
		UI.canto(lado, 12)
		UI.borda(lado, COR.ouro, 1.5)
		lado.Visible = true
		UI.texto(lado, titulo, UDim2.new(0.05, 0, 0.03, 0), UDim2.new(0.75, 0, 0.12, 0), COR.ouro, Enum.Font.Fantasy, Enum.TextXAlignment.Left)
		UI.botao(lado, "X", UDim2.new(0.86, 0, 0.03, 0), UDim2.new(0.1, 0, 0.12, 0), COR.vermelho, function() lado.Visible = false end, Enum.Font.GothamBlack).Name = "FecharLado"
		local lista = UI.novo("ScrollingFrame", { Position = UDim2.new(0.05, 0, 0.18, 0), Size = UDim2.new(0.9, 0, botaoTexto and 0.6 or 0.78, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0) }, lado)
		UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
		for i, l in ipairs(linhas) do
			UI.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = l, TextColor3 = COR.texto, Font = Enum.Font.Gotham, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, RichText = true }, lista)
		end
		if botaoTexto then
			local b = UI.botao(lado, botaoTexto, UDim2.new(0.2, 0, 0.82, 0), UDim2.new(0.6, 0, 0.13, 0), COR.ouro:Lerp(Color3.fromRGB(120, 60, 10), 0.45), botaoFn, Enum.Font.GothamBlack)
			b.Name = "BotaoLado"
		end
		return lista
	end
	local function jogar()
		mg:Destroy()
		aoJogar()
	end
	local acoes = {
		Continuar = jogar,
		NovoJogo = function()
			mostrar("Novo por aqui?", {
				"<b>1.</b> Siga a <b>seta dourada</b> até o <b>Templo do Grimório</b>, no centro da Praça dos Cavaleiros, e toque no pedestal.",
				"<b>2.</b> Os livros escolhem seu grimório (1 a 5 folhas) e seu atributo mágico.",
				"<b>3.</b> Use os botões redondos para lançar magias, o ⚔ para atacar, 💨 para esquivar e 🛡 para bloquear.",
				"<b>4.</b> A Capitã Liora tem as missões da história. Seu progresso é salvo sozinho.",
			}, "COMEÇAR", jogar)
		end,
		Configuracoes = function()
			mostrar("Configurações", {})
			M.opcoes(lado, UDim2.new(0.05, 0, 0.2, 0), UDim2.new(0.9, 0, 0.75, 0))
		end,
		Atualizacoes = function()
			local t = {}
			for _, a in ipairs(C.ATUALIZACOES) do table.insert(t, "<b>v" .. a[1] .. "</b>  " .. a[2]) end
			mostrar("Atualizações", t)
		end,
		Creditos = function() mostrar("Créditos", C.CREDITOS) end,
		Sair = function()
			mostrar("Sair do jogo", { "Seu progresso já está salvo.", "Para sair, toque no botão do Roblox no canto de cima da tela e depois em <b>Sair</b>." }, "VOLTAR AO JOGO", jogar)
		end,
	}
	for _, b in ipairs(MENU_BOTOES) do
		local bt = UI.novo("TextButton", {
			Name = "Menu_" .. b[1], Text = "", BackgroundColor3 = Color3.fromRGB(255, 220, 140), BackgroundTransparency = 1, AutoButtonColor = false,
			Position = UDim2.new(b[2] / 786, 0, b[3] / 360, 0), Size = UDim2.new(b[4] / 786, 0, b[5] / 360, 0), BorderSizePixel = 0,
		}, quadro)
		UI.canto(bt, 10)
		bt.MouseButton1Down:Connect(function() bt.BackgroundTransparency = 0.75 end)
		bt.MouseButton1Up:Connect(function() bt.BackgroundTransparency = 1 end)
		bt.MouseLeave:Connect(function() bt.BackgroundTransparency = 1 end)
		bt.MouseButton1Click:Connect(function()
			if ctx and ctx.clique then ctx.clique() end
			acoes[b[1]]()
		end)
	end
	return mg
end

-- the options (used by the main menu and the in-game settings)
M.config = { qualidade = 2, mira = true, dano = true, sons = true, musica = true }
function M.opcoes(pai, pos, tam)
	local f = UI.caixa(pai, pos, tam, COR.painel, 1)
	local function linha(i, rotulo, opcoes, valor, aplicar)
		UI.texto(f, rotulo, UDim2.new(0, 0, (i - 1) * 0.2, 0), UDim2.new(0.38, 0, 0.16, 0), COR.texto, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		local bts = {}
		for k, op in ipairs(opcoes) do
			local w = 0.6 / #opcoes
			bts[k] = UI.botao(f, op[1], UDim2.new(0.4 + (k - 1) * w, 0, (i - 1) * 0.2, 0), UDim2.new(w - 0.01, 0, 0.16, 0), COR.linha, nil, Enum.Font.GothamBold)
			bts[k].Name = "Opcao_" .. i .. "_" .. k
		end
		local function pintar(v)
			for k, op in ipairs(opcoes) do bts[k].BackgroundColor3 = op[2] == v and COR.ouro:Lerp(Color3.fromRGB(90, 50, 10), 0.5) or COR.linha end
		end
		for k, op in ipairs(opcoes) do
			bts[k].MouseButton1Click:Connect(function()
				aplicar(op[2])
				pintar(op[2])
			end)
		end
		pintar(valor)
	end
	linha(1, "Gráficos", { { "Baixo", 1 }, { "Médio", 2 }, { "Alto", 3 } }, M.config.qualidade, function(v)
		M.config.qualidade = v
		if ctx then ctx.efeitos.definirQualidade(v) end
	end)
	linha(2, "Mira automática", { { "Ligada", true }, { "Desligada", false } }, M.config.mira, function(v) M.config.mira = v end)
	linha(3, "Números de dano", { { "Ligados", true }, { "Desligados", false } }, M.config.dano, function(v)
		M.config.dano = v
		if ctx then ctx.efeitos.mostrarDano = v end
	end)
	linha(4, "Sons e narração", { { "Ligados", true }, { "Desligados", false } }, M.config.sons, function(v)
		M.config.sons = v
		if ctx then ctx.efeitos.sons = v end
		if ctx and ctx.aoSons then ctx.aoSons(v) end
	end)
	linha(5, "Música", { { "Ligada", true }, { "Desligada", false } }, M.config.musica, function(v)
		M.config.musica = v
		if ctx and ctx.musica then ctx.musica.definirLigada(v) end
	end)
	return f
end

-- ------------------------------------------------------------------ HUD
local function botaoAcao(nome, txt, cx, cy, tam, cor)
	local b = UI.novo("TextButton", {
		Name = nome, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -cx, 1, -cy), Size = UDim2.new(0, tam, 0, tam),
		BackgroundColor3 = cor, BackgroundTransparency = 0.15, Text = "", AutoButtonColor = true, BorderSizePixel = 0,
	}, W.acoes)
	UI.estilizar(b, "redondo", true)
	local t = UI.texto(b, txt, UDim2.new(0.12, 0, 0.18, 0), UDim2.new(0.76, 0, 0.64, 0), COR.texto, Enum.Font.FredokaOne)
	UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, t)
	t.Name = "Rotulo"
	return b, t
end

-- centres measured from the bottom right; the corner (about 150 x 135) is left to the Roblox jump button
local SLOT_POS = { { 330, 52 }, { 340, 118 }, { 270, 160 }, { 200, 196 } }
function M.criarHUD()
	-- Sibling: a child is always drawn over its parent (with Global a panel's background covers its own buttons)
	gui = UI.novo("ScreenGui", { Name = "HUD", ResetOnSpawn = false, DisplayOrder = 10, IgnoreGuiInset = false, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, plr:WaitForChild("PlayerGui"))
	hud = UI.caixa(gui, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.fundo, 1)
	hud.Name = "Raiz"
	W.escala = UI.novo("UIScale", { Scale = 1 }, hud)
	-- status (top left)
	local st = UI.caixa(hud, UDim2.new(0, 8, 0, 6), UDim2.new(0, 270, 0, 88), COR.fundo, 0.25)
	st.Name = "Status"
	UI.canto(st, 12)
	UI.borda(st, Color3.fromRGB(10, 8, 14), 3)
	UI.novo("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 56, 100), Color3.fromRGB(26, 20, 40)) }, st)
	st.BackgroundColor3 = Color3.new(1, 1, 1)
	st.BackgroundTransparency = 0.08
	-- the portrait of the visual pack in its golden ring
	local ret = UI.imagem(st, A.retrato, UDim2.new(0, 3, 0, 9), UDim2.new(0, 68, 0, 68), Enum.ScaleType.Crop)
	ret.Name = "Retrato"
	UI.canto(ret, 40)
	UI.borda(ret, COR.ouro, 2)
	W.nome = UI.texto(st, plr.DisplayName, UDim2.new(0, 78, 0, 3), UDim2.new(0, 130, 0, 18), COR.ouro, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	W.nivel = UI.texto(st, "Nv 1", UDim2.new(1, -62, 0, 3), UDim2.new(0, 56, 0, 18), COR.texto, Enum.Font.GothamBlack, Enum.TextXAlignment.Right)
	W.vida, W.vidaT = UI.barra(st, UDim2.new(0, 78, 0, 24), UDim2.new(1, -86, 0, 16), COR.vida, "100/100")
	W.mana, W.manaT = UI.barra(st, UDim2.new(0, 78, 0, 43), UDim2.new(1, -86, 0, 13), COR.mana, "100/100")
	W.xp, W.xpT = UI.barra(st, UDim2.new(0, 78, 0, 59), UDim2.new(1, -86, 0, 8), COR.xp, "")
	W.xpT.Visible = false
	UI.imagem(st, A.moeda, UDim2.new(0, 78, 0, 69), UDim2.new(0, 17, 0, 17)).Name = "IconeMoeda"
	W.moedas = UI.texto(st, "0", UDim2.new(0, 98, 0, 69), UDim2.new(0, 70, 0, 16), COR.ouro, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	W.insignia = UI.imagem(st, A.insignia1, UDim2.new(1, -124, 0, 68), UDim2.new(0, 18, 0, 18))
	W.insignia.Name = "Insignia"
	W.rank = UI.texto(st, "Novato", UDim2.new(1, -104, 0, 69), UDim2.new(0, 98, 0, 16), COR.suave, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	W.escudo = UI.texto(st, "", UDim2.new(0, 78, 1, 2), UDim2.new(1, -16, 0, 14), Color3.fromRGB(160, 220, 255), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	-- mission tracker (top centre)
	W.missao = UI.botao(hud, "📜 Missão", UDim2.new(0.5, -125, 0, 6), UDim2.new(0, 260, 0, 34), Color3.fromRGB(200, 120, 40), function() M.abrir("missoes") end, Enum.Font.GothamBold)
	W.missao.BackgroundTransparency = 0.3
	W.missao.Name = "Missao"
	-- the guide line (where the golden arrow leads); tap to hide / show the arrow
	W.guia = UI.botao(hud, "", UDim2.new(0.5, -125, 0, 43), UDim2.new(0, 260, 0, 24), Color3.fromRGB(70, 66, 96), function()
		if ctx.guia then
			ctx.guia.ligado = not ctx.guia.ligado
			M.toast(ctx.guia.ligado and "Seta dourada ligada" or "Seta dourada desligada (toque de novo para ligar)", COR.ouro)
		end
	end, Enum.Font.GothamBold)
	W.guia.Name = "Guia"
	W.guia.BackgroundTransparency = 0.35
	W.guia.TextColor3 = COR.ouro
	W.guia.Visible = false
	-- boss bar
	W.chefe = UI.caixa(hud, UDim2.new(0.5, -125, 0, 72), UDim2.new(0, 260, 0, 30), COR.fundo, 0.25)
	W.chefe.Name = "Chefe"
	W.chefe.Visible = false
	UI.canto(W.chefe, 8)
	W.chefeBarra, W.chefeT = UI.barra(W.chefe, UDim2.new(0, 6, 0, 6), UDim2.new(1, -12, 1, -12), Color3.fromRGB(180, 40, 60), "Golem Ancestral")
	-- menu button (top right)
	local mb = UI.botao(hud, "🏰 Menu", UDim2.new(1, -100, 0, 6), UDim2.new(0, 92, 0, 34), Color3.fromRGB(125, 75, 225), function() M.abrir("menu") end, Enum.Font.GothamBlack)
	mb.Name = "BotaoMenu"
	mb.BackgroundTransparency = 0.25
	UI.borda(mb, COR.ouro, 1)
	local mapa = UI.botao(hud, "🗺 Mapa", UDim2.new(1, -100, 0, 44), UDim2.new(0, 92, 0, 30), Color3.fromRGB(35, 165, 150), function() M.abrir("mapa") end, Enum.Font.GothamBold)
	mapa.Name = "BotaoMapa"
	mapa.BackgroundTransparency = 0.25
	-- toggles (left, under the status)
	W.toggles = UI.caixa(hud, UDim2.new(0, 8, 0, 112), UDim2.new(0, 230, 0, 34), COR.fundo, 1)
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, W.toggles)
	W.correr = UI.botao(W.toggles, "🏃 Correr", UDim2.new(), UDim2.new(0, 72, 0, 32), Color3.fromRGB(45, 135, 200), function() ctx.correr(not ctx.movimento.correndo) M.atualizarToggles() end)
	W.correr.LayoutOrder = 1
	W.voar = UI.botao(W.toggles, "🕊 Voar", UDim2.new(), UDim2.new(0, 66, 0, 32), Color3.fromRGB(90, 160, 235), function() ctx.voar(not ctx.movimento.voando) M.atualizarToggles() end)
	W.voar.LayoutOrder = 2
	W.postura = UI.botao(W.toggles, "⚔ Anti", UDim2.new(), UDim2.new(0, 66, 0, 32), Color3.fromRGB(40, 10, 14), function() ctx.enviar("postura") end)
	W.postura.LayoutOrder = 3
	W.loja = UI.botao(W.toggles, "💎 Loja", UDim2.new(), UDim2.new(0, 70, 0, 32), Color3.fromRGB(255, 185, 40), function() M.abrir("robux") end)
	W.loja:SetAttribute("Destaque", true)
	-- FINALIZAR: shown only while a stunned enemy is within reach (the finishing blow)
	W.finalizar = UI.botao(hud, "💀 FINALIZAR", UDim2.new(0.5, 0, 0.34, 0), UDim2.new(0, 220, 0, 50), Color3.fromRGB(215, 35, 45), function()
		if ctx and ctx.finalizar then ctx.finalizar() end
	end, Enum.Font.GothamBlack)
	W.finalizar.Name = "Finalizar"
	W.finalizar.AnchorPoint = Vector2.new(0.5, 0.5)
	W.finalizar.Visible = false
	W.finalizar:SetAttribute("Destaque", true)
	W.loja.Name = "BotaoLoja"
	W.loja.LayoutOrder = 0
	-- the action cluster (bottom right, clear of the mobile jump button)
	W.acoes = UI.caixa(hud, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.fundo, 1)
	W.acoes.Name = "Acoes"
	local atk = botaoAcao("Ataque", "⚔", 232, 62, 84, Color3.fromRGB(150, 60, 40))
	atk.MouseButton1Down:Connect(function() ctx.atacar() end)
	W.slots = {}
	for i = 1, 4 do
		local pos = SLOT_POS[i]
		local b, t = botaoAcao("Magia" .. i, "", pos[1], pos[2], i == 4 and 64 or 58, COR.linha)
		-- the spell's picture from the pack (tinted with the attribute's colour)
		local icone = UI.imagem(b, "", UDim2.new(0.08, 0, 0.08, 0), UDim2.new(0.84, 0, 0.84, 0), Enum.ScaleType.Crop)
		icone.Name = "Icone"
		UI.canto(icone, 60)
		local cd = UI.caixa(b, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 0), Color3.fromRGB(0, 0, 0), 0.4)
		cd.Name = "Recarga"
		UI.canto(cd, 60)
		cd.ZIndex = 2
		local custo = UI.texto(b, "", UDim2.new(0.15, 0, 0.72, 0), UDim2.new(0.7, 0, 0.24, 0), Color3.fromRGB(150, 200, 255), Enum.Font.GothamBold)
		custo.ZIndex = 3
		t.ZIndex = 3
		b.MouseButton1Down:Connect(function() ctx.lancar(i) end)
		W.slots[i] = { b = b, t = t, cd = cd, custo = custo, icone = icone }
	end
	local esq = botaoAcao("Esquiva", "💨", 60, 215, 52, Color3.fromRGB(60, 110, 140))
	esq.MouseButton1Down:Connect(function() ctx.esquivar() end)
	W.esquiva = esq
	-- the heavy attack and the target lock (above the spells, clear of the jump button)
	local pes = botaoAcao("Pesado", "💥", 130, 256, 56, Color3.fromRGB(170, 90, 30))
	pes.MouseButton1Down:Connect(function() ctx.pesado() end)
	W.pesado = pes
	local trv = botaoAcao("Travar", "🎯", 230, 262, 46, Color3.fromRGB(60, 40, 50))
	trv.MouseButton1Down:Connect(function() ctx.travar() end)
	W.travar = trv
	local blq = botaoAcao("Bloqueio", "🛡", 410, 48, 52, Color3.fromRGB(110, 100, 60))
	blq.MouseButton1Down:Connect(function() ctx.bloquear(true) end)
	blq.MouseButton1Up:Connect(function() ctx.bloquear(false) end)
	blq.MouseLeave:Connect(function() ctx.bloquear(false) end)
	-- toasts
	W.toasts = UI.caixa(hud, UDim2.new(0.5, -170, 0, 106), UDim2.new(0, 340, 0, 150), COR.fundo, 1)
	W.toasts.ZIndex = 6 -- above the panels: feedback stays visible
	UI.novo("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top }, W.toasts)
	-- the panel (one at a time)
	painel = UI.caixa(hud, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.82, 0, 0.84, 0), COR.fundo, 0.04)
	painel.AnchorPoint = Vector2.new(0.5, 0.5)
	painel.Name = "Painel"
	painel.Visible = false
	painel.ZIndex = 5
	UI.canto(painel, 14)
	UI.borda(painel, Color3.fromRGB(10, 8, 14), 3)
	UI.novo("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(52, 42, 78), Color3.fromRGB(18, 14, 28)) }, painel)
	painel.BackgroundColor3 = Color3.new(1, 1, 1)
	local fita = UI.novo("ImageLabel", { Name = "Fita", BackgroundTransparency = 1, Image = A.ui_botao or "", ImageColor3 = Color3.fromRGB(240, 170, 50),
		Position = UDim2.new(0.015, 0, 0.015, 0), Size = UDim2.new(0.62, 0, 0.11, 0), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(74, 0, 438, 176), SliceScale = 0.2 }, painel)
	local _ = fita
	tituloPainel = UI.texto(painel, "", UDim2.new(0.05, 0, 0.025, 0), UDim2.new(0.55, 0, 0.09, 0), Color3.new(1, 1, 1), Enum.Font.FredokaOne, Enum.TextXAlignment.Left)
	UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, tituloPainel)
	local fechar = UI.botao(painel, "X", UDim2.new(1, -46, 0, 6), UDim2.new(0, 40, 0, 34), COR.vermelho, function() M.fechar() end, Enum.Font.GothamBlack)
	fechar.Name = "Fechar"
	conteudo = UI.caixa(painel, UDim2.new(0.03, 0, 0.14, 0), UDim2.new(0.94, 0, 0.83, 0), COR.fundo, 1)
	conteudo.Name = "Conteudo"
	M.ajustarEscala()
	return gui
end

function M.ajustarEscala()
	local cam = workspace.CurrentCamera
	if not cam or not W.escala then return end
	local vp = cam.ViewportSize
	local s = math.clamp(math.min(vp.X / 820, vp.Y / 380), 0.8, 1.5)
	W.escala.Scale = s
	hud.Size = UDim2.new(1 / s, 0, 1 / s, 0)
end

function M.mostrarHUD(on) if gui then gui.Enabled = on end end
-- the FINALIZAR button: nome = the finisher's name (shown) or nil (hidden)
function M.mostrarFinalizar(nome)
	if not W.finalizar then return end
	local on = nome ~= nil
	if on then W.finalizar.Text = "💀 FINALIZAR · " .. nome end
	if W.finalizar.Visible ~= on then
		W.finalizar.Visible = on
		if on then UI.brilhar(W.finalizar) UI.inclinar(W.finalizar) end
	end
end

-- if the Roblox jump button of this phone still covers one of our buttons, slide them all to the left
local GuiService = game:GetService("GuiService")
local function naTela(o, sg)
	local p = o.AbsolutePosition
	if sg and not sg.IgnoreGuiInset then
		local ok, ins = pcall(function() return GuiService:GetGuiInset() end)
		if ok and ins then return p.X + ins.X, p.Y + ins.Y end
	end
	return p.X, p.Y
end
function M.evitarPulo()
	local tg = plr:FindFirstChild("PlayerGui") and plr.PlayerGui:FindFirstChild("TouchGui")
	local jb = tg and tg:FindFirstChild("JumpButton", true)
	if not jb or not jb.Visible or not W.acoes or not gui then return 0 end
	local jx, jy = naTela(jb, tg)
	local js = jb.AbsoluteSize
	local m = 6
	local precisa = 0
	for _, b in ipairs(W.acoes:GetChildren()) do
		if b:IsA("GuiButton") and b.Visible then
			local bx, by = naTela(b, gui)
			local bs = b.AbsoluteSize
			if bx < jx + js.X + m and bx + bs.X > jx - m and by < jy + js.Y + m and by + bs.Y > jy - m then
				precisa = math.max(precisa, bx + bs.X - (jx - m))
			end
		end
	end
	if precisa > 0 then
		W.deslocar = (W.deslocar or 0) + precisa / math.max(0.5, W.escala.Scale)
		W.acoes.Position = UDim2.new(0, -W.deslocar, 0, 0)
	end
	return precisa
end

-- the guide line under the mission tracker (nil hides it)
function M.guiaTexto(txt)
	if not W.guia then return end
	W.guia.Visible = txt ~= nil or (ctx.guia and not ctx.guia.ligado) or false
	W.guia.Text = txt or "» Seta dourada desligada (toque para ligar)"
end

function M.atualizarToggles()
	if not W.correr then return end
	W.correr.BackgroundColor3 = ctx.movimento.correndo and Color3.fromRGB(70, 200, 90) or Color3.fromRGB(45, 135, 200)
	W.voar.BackgroundColor3 = ctx.movimento.voando and Color3.fromRGB(70, 200, 90) or Color3.fromRGB(90, 160, 235)
	local E = M.E
	W.voar.Visible = E ~= nil and E.nivel >= (E.nivelVoo or ((E.atributo == "vento") and C.MOVIMENTO.vooNivelVento or C.MOVIMENTO.vooNivel))
	W.postura.Visible = E ~= nil and E.antimagia == true
	if E and E.postura == "antimagia" then W.postura.Text = "📖 Grimório" else W.postura.Text = "⚔ Anti" end
end

function M.atributoAtivo()
	local E = M.E
	if not E then return nil end
	if E.postura == "antimagia" and E.antimagia then return C.ANTIMAGIA end
	return C.atributo(E.atributo or "")
end

-- refreshes the HUD from the state and the live values (called often)
function M.tick()
	local E = M.E
	if not E or not gui then return end
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		local f = hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 0
		W.vida.Size = UDim2.new(math.clamp(f, 0, 1), 0, 1, 0)
		W.vidaT.Text = math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	end
	local mana, mmax = plr:GetAttribute("Mana") or 0, plr:GetAttribute("ManaMax") or 100
	W.mana.Size = UDim2.new(math.clamp(mana / math.max(1, mmax), 0, 1), 0, 1, 0)
	W.manaT.Text = math.floor(mana) .. " / " .. mmax
	local esc = plr:GetAttribute("Escudo") or 0
	W.escudo.Text = esc > 0 and ("🛡 Escudo " .. esc) or ""
	local atr = M.atributoAtivo()
	local agora0 = relogio()
	for i, s in ipairs(W.slots) do
		local m = atr and atr.magias[i]
		local trav = E.nivel < C.SLOT_NIVEL[i]
		if m then
			s.t.Text = trav and ("🔒" .. C.SLOT_NIVEL[i]) or ""
			s.custo.Text = (not trav and m.mana > 0) and tostring(m.mana) or ""
			s.b.BackgroundColor3 = trav and Color3.fromRGB(40, 36, 44) or atr.cor:Lerp(Color3.fromRGB(20, 15, 30), 0.45)
			local img, cor = M.imgMagia(atr, i)
			s.icone.Image = img
			s.icone.ImageColor3 = cor
			s.icone.ImageTransparency = trav and 0.7 or 0
			local resta = (M.cds[atr.id .. i] or 0) - agora0
			local frac = resta > 0 and math.clamp(resta / m.cd, 0, 1) or 0
			s.cd.Size = UDim2.new(1, 0, frac, 0)
			s.cd.Position = UDim2.new(0, 0, 1 - frac, 0)
			s.b.BackgroundTransparency = (mana < m.mana and not trav) and 0.5 or 0.15
		end
	end
	local re = ctx.movimento.esquivaPronta()
	W.esquiva.BackgroundTransparency = re > 0 and 0.6 or 0.15
	W.pesado.BackgroundTransparency = (ctx.pesadoPronto and ctx.pesadoPronto() > 0) and 0.6 or 0.15
	W.travar.BackgroundColor3 = (ctx.travado and ctx.travado()) and Color3.fromRGB(200, 50, 60) or Color3.fromRGB(60, 40, 50)
	-- the boss bar when close to a boss
	local chefe = nil
	local pasta = workspace:FindFirstChild("Inimigos")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if pasta and hrp then
		for _, m in ipairs(pasta:GetChildren()) do
			if m:GetAttribute("Chefe") then
				local r = m:FindFirstChild("HumanoidRootPart")
				if r and (r.Position - hrp.Position).Magnitude < 140 then chefe = m end
			end
		end
	end
	W.chefe.Visible = chefe ~= nil
	if chefe then
		local h = chefe:FindFirstChildOfClass("Humanoid")
		if h then
			W.chefeBarra.Size = UDim2.new(math.clamp(h.Health / h.MaxHealth, 0, 1), 0, 1, 0)
			W.chefeT.Text = chefe.Name .. "  Nv " .. (chefe:GetAttribute("Nivel") or "?") .. "  —  Fase " .. (chefe:GetAttribute("Fase") or 1) .. "  —  " .. math.floor(h.Health)
		end
	end
end

-- a new state from the server
function M.estado(E)
	M.E = E
	if not gui then return end
	W.nivel.Text = "Nv " .. E.nivel
	W.xp.Size = UDim2.new(math.clamp(E.xp / math.max(1, E.xpProx), 0, 1), 0, 1, 0)
	W.moedas.Text = tostring(E.moedas)
	W.rank.Text = E.rank
	W.insignia.Image = M.imgRank(E.rank)
	local m = E.missao
	local alvo = m.qtd > 1 and (" " .. m.prog .. "/" .. m.qtd) or ""
	W.missao.Text = "📜 " .. m.nome .. alvo .. (m.nivel and E.nivel < m.nivel and ("  (nível " .. m.nivel .. ")") or "")
	if not E.atributo then W.missao.Text = "📖 Receba seu grimório no Templo" end
	M.atualizarToggles()
	if M.aberto and M.aberto ~= "dialogo" then M.abrir(M.aberto, M.dadosAbertos, true) end
end

-- ------------------------------------------------------------------ panels
function M.fechar()
	painel.Visible = false
	M.aberto = nil
end

function M.abrir(nome, dados, recarregar)
	if not P[nome] then return end
	if not recarregar and M.aberto == nome and nome ~= "dialogo" then M.fechar() return end
	conteudo:ClearAllChildren()
	-- the panel pops in (from 88% with a little overshoot) when it opens, not when it refreshes
	local pop = painel:FindFirstChild("Pop") or UI.novo("UIScale", { Name = "Pop", Scale = 1 }, painel)
	if not painel.Visible then
		pop.Scale = 0.88
		TweenService:Create(pop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	painel.Visible = true
	M.aberto = nome
	M.dadosAbertos = dados
	tituloPainel.Text = P[nome](conteudo, dados or {}) or ""
end

local function lista(pai, pos, tam, grade)
	local s = UI.novo("ScrollingFrame", { Position = pos, Size = tam, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0) }, pai)
	if grade then
		UI.novo("UIGridLayout", { CellSize = grade, CellPadding = UDim2.new(0, 6, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	else
		UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	end
	return s
end

function P.menu(c)
	local itens = {
		{ "🎒", "Inventário", "inventario", Color3.fromRGB(255, 140, 50) }, { "📖", "Grimório", "grimorio", Color3.fromRGB(150, 90, 255) },
		{ "📊", "Status", "status", Color3.fromRGB(60, 170, 255) }, { "📜", "Missões", "missoes", Color3.fromRGB(70, 200, 110) },
		{ "🗺", "Mapa", "mapa", Color3.fromRGB(35, 190, 175) }, { "🛡", "Esquadrão", "esquadroes", Color3.fromRGB(235, 60, 70) },
		{ "⚙", "Configurações", "config", Color3.fromRGB(120, 135, 175) }, { "💎", "Loja", "robux", Color3.fromRGB(255, 190, 40) },
	}
	for i, it in ipairs(itens) do
		local col, lin = (i - 1) % 4, math.floor((i - 1) / 4)
		local b = UI.botao(c, "", UDim2.new(col * 0.25 + 0.015, 0, lin * 0.5 + 0.02, 0), UDim2.new(0.22, 0, 0.44, 0), it[4], function() M.abrir(it[3]) end, nil, "tile")
		b.Name = "Abrir_" .. it[3]
		local ic = UI.texto(b, it[1], UDim2.new(0.18, 0, 0.06, 0), UDim2.new(0.64, 0, 0.5, 0), Color3.new(1, 1, 1), Enum.Font.FredokaOne)
		ic.Name = "Icone"
		local nome = UI.texto(b, it[2], UDim2.new(0.06, 0, 0.6, 0), UDim2.new(0.84, 0, 0.3, 0), Color3.new(1, 1, 1), Enum.Font.FredokaOne)
		UI.novo("UIStroke", { Color = Color3.fromRGB(10, 8, 14), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, nome)
		if it[3] == "robux" then b:SetAttribute("Destaque", true) end
	end
	return "Menu"
end

local function itemCor(def) return C.RARIDADES[def.raridade].cor end
local function bonusTxt(b)
	local nomes = { forca = "Força", poder = "Poder", vit = "Vitalidade", espirito = "Espírito", vel = "Velocidade" }
	local t = {}
	for _, k in ipairs({ "forca", "poder", "vit", "espirito", "vel" }) do if b[k] then table.insert(t, "+" .. b[k] .. " " .. nomes[k]) end end
	return table.concat(t, "  ")
end

function P.inventario(c, dados)
	local E = M.E
	-- equipped slots, each with the item's picture
	for i, slot in ipairs(C.SLOTS) do
		local u = E.equip[slot]
		local def = nil
		for _, it in ipairs(E.inv) do if it.u == u then def = C.ITENS[it.id] end end
		local cx = UI.caixa(c, UDim2.new((i - 1) * 0.2, 2, 0, 0), UDim2.new(0.2, -4, 0.2, 0), COR.painel, 0.1)
		UI.canto(cx, 8)
		UI.borda(cx, def and itemCor(def) or COR.linha, 2)
		local ic = UI.imagem(cx, A[ITEM_IMG[slot]], UDim2.new(0.03, 0, 0.08, 0), UDim2.new(0.3, 0, 0.84, 0))
		ic.ImageTransparency = def and 0 or 0.75
		UI.texto(cx, C.SLOT_TITULO[slot], UDim2.new(0.36, 0, 0.04, 0), UDim2.new(0.62, 0, 0.3, 0), COR.suave, Enum.Font.GothamBold)
		UI.texto(cx, def and def.nome or "—", UDim2.new(0.36, 0, 0.36, 0), UDim2.new(0.62, 0, 0.36, 0), def and itemCor(def) or COR.suave, Enum.Font.GothamBold)
		if def then
			local b = UI.botao(cx, "Tirar", UDim2.new(0.42, 0, 0.74, 0), UDim2.new(0.5, 0, 0.24, 0), COR.linha, function() ctx.enviar("desequipar", slot) end)
			b.Name = "Tirar_" .. slot
		end
	end
	local sel = dados.sel
	local grade = lista(c, UDim2.new(0, 0, 0.23, 0), UDim2.new(0.62, 0, 0.77, 0), UDim2.new(0, 84, 0, 84))
	for i, it in ipairs(E.inv) do
		local def = C.ITENS[it.id]
		local equipado = false
		for _, u in pairs(E.equip) do if u == it.u then equipado = true end end
		local b = UI.botao(grade, "", UDim2.new(), UDim2.new(), it.u == sel and COR.linha:Lerp(COR.ouro, 0.25) or COR.painel, function() M.abrir("inventario", { sel = it.u }, true) end, Enum.Font.GothamBold)
		b.LayoutOrder = i
		b.Name = "Item_" .. it.u
		UI.borda(b, itemCor(def), 1.5)
		UI.imagem(b, M.imgItem(def), UDim2.new(0.15, 0, 0.04, 0), UDim2.new(0.7, 0, 0.6, 0))
		local n = UI.texto(b, (equipado and "✅ " or "") .. def.nome, UDim2.new(0.02, 0, 0.66, 0), UDim2.new(0.96, 0, 0.32, 0), itemCor(def), Enum.Font.GothamBold)
		n.Name = "Nome"
	end
	if #E.inv == 0 then UI.texto(grade, "Derrote inimigos ou visite o Mercador Bram para conseguir itens.", UDim2.new(), UDim2.new(0, 280, 0, 40), COR.suave) end
	local det = UI.caixa(c, UDim2.new(0.64, 0, 0.23, 0), UDim2.new(0.36, 0, 0.77, 0), COR.painel, 0.1)
	UI.canto(det, 8)
	local it, def = nil, nil
	for _, x in ipairs(E.inv) do if x.u == sel then it, def = x, C.ITENS[x.id] end end
	if def then
		UI.imagem(det, M.imgItem(def), UDim2.new(0.05, 0, 0.03, 0), UDim2.new(0.3, 0, 0.3, 0))
		UI.texto(det, def.nome, UDim2.new(0.38, 0, 0.04, 0), UDim2.new(0.6, 0, 0.16, 0), itemCor(def), Enum.Font.GothamBlack)
		UI.texto(det, def.raridade .. " • " .. C.SLOT_TITULO[def.slot], UDim2.new(0.38, 0, 0.2, 0), UDim2.new(0.6, 0, 0.1, 0), COR.suave, Enum.Font.Gotham)
		UI.texto(det, bonusTxt(def.bonus), UDim2.new(0.05, 0, 0.36, 0), UDim2.new(0.9, 0, 0.18, 0), COR.texto, Enum.Font.GothamBold)
		UI.botao(det, "Equipar", UDim2.new(0.08, 0, 0.58, 0), UDim2.new(0.84, 0, 0.16, 0), COR.verde:Lerp(Color3.new(0, 0, 0), 0.35), function() ctx.enviar("equipar", it.u) end).Name = "Equipar"
		UI.botao(det, "Vender (" .. C.VENDA[def.raridade] .. " 💰)", UDim2.new(0.08, 0, 0.78, 0), UDim2.new(0.84, 0, 0.16, 0), COR.vermelho:Lerp(Color3.new(0, 0, 0), 0.35), function()
			ctx.enviar("vender", it.u)
			M.dadosAbertos = {}
		end).Name = "Vender"
	else
		UI.imagem(det, A.item_bau, UDim2.new(0.3, 0, 0.08, 0), UDim2.new(0.4, 0, 0.35, 0))
		UI.texto(det, "Toque em um item para ver, equipar ou vender.", UDim2.new(0.05, 0, 0.5, 0), UDim2.new(0.9, 0, 0.3, 0), COR.suave)
	end
	return "Inventário  (" .. #E.inv .. "/" .. (E.invMax or C.INVENTARIO_MAX) .. ")"
end

local function descMagia(m)
	local t = { m.tipo }
	if m.dano then table.insert(t, "dano " .. m.dano .. ((m.qtd and m.qtd > 1) and (" ×" .. m.qtd) or "") .. ((m.ticks and m.ticks > 1) and (" ×" .. m.ticks) or "")) end
	if m.valor then table.insert(t, (m.tipo == "cura" and "cura " or "absorve ") .. m.valor) end
	table.insert(t, m.mana > 0 and ("mana " .. m.mana) or "sem mana")
	table.insert(t, "recarga " .. m.cd .. "s")
	local ef = m.efeito or {}
	local nomes = { queima = "queima", lento = "lentidão", atordoa = "atordoa", congela = "prende", puxa = "puxa", empurra = "empurra", drena = "rouba vida", anula = "anula magia" }
	for k in pairs(ef) do table.insert(t, nomes[k] or k) end
	return table.concat(t, " • ")
end

function P.grimorio(c)
	local E = M.E
	local atr = C.atributo(E.atributo or "")
	if not atr then return "Grimório" end
	local folha = C.FOLHAS[E.folhas]
	local livro = UI.imagem(c, A.grimorio, UDim2.new(0.8, 0, 0, 0), UDim2.new(0.2, 0, 0.2, 0))
	livro.Name = "Livro"
	UI.texto(c, "Grimório de " .. folha.nome .. " (" .. folha.raridade .. ")", UDim2.new(0, 0, 0, 0), UDim2.new(0.78, 0, 0.1, 0), folha.cor, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	UI.texto(c, atr.nome .. " — " .. atr.desc, UDim2.new(0, 0, 0.1, 0), UDim2.new(0.78, 0, 0.09, 0), atr.cor, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	local l = lista(c, UDim2.new(0, 0, 0.21, 0), UDim2.new(1, 0, 0.79, 0))
	local function cartoes(a, ordem0)
		for i, m in ipairs(a.magias) do
			local f = UI.caixa(l, UDim2.new(), UDim2.new(1, -8, 0, 50), COR.painel, 0.1)
			f.LayoutOrder = ordem0 + i
			UI.canto(f, 8)
			local trav = E.nivel < C.SLOT_NIVEL[i]
			local img, cor = M.imgMagia(a, i)
			local ic = UI.imagem(f, img, UDim2.new(0, 4, 0, 3), UDim2.new(0, 44, 0, 44), Enum.ScaleType.Crop)
			ic.ImageColor3 = cor
			ic.ImageTransparency = trav and 0.6 or 0
			UI.canto(ic, 8)
			UI.texto(f, C.SLOT_NOME[i] .. ": " .. m.nome .. (trav and ("  🔒 nível " .. C.SLOT_NIVEL[i]) or ""), UDim2.new(0, 54, 0.05, 0), UDim2.new(1, -60, 0.48, 0), i == 4 and COR.ouro or a.cor:Lerp(COR.texto, 0.4), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
			UI.texto(f, descMagia(m), UDim2.new(0, 54, 0.53, 0), UDim2.new(1, -60, 0.42, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
		end
	end
	cartoes(atr, 0)
	if E.antimagia then
		local t = UI.texto(l, "ANTI-MAGIA — " .. C.ANTIMAGIA.desc, UDim2.new(), UDim2.new(1, -8, 0, 30), Color3.fromRGB(255, 80, 90), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
		t.LayoutOrder = 10
		cartoes(C.ANTIMAGIA, 10)
	end
	return "Grimório"
end

function P.status(c)
	local E = M.E
	local nomes = { { "forca", "Força", "dano corpo a corpo e da Anti-Magia" }, { "poder", "Poder Mágico", "dano das magias, escudos e curas" }, { "vit", "Vitalidade", "+" .. C.PERSONAGEM.vidaVit .. " de vida" }, { "espirito", "Espírito", "+" .. C.PERSONAGEM.manaEsp .. " de mana e regeneração" } }
	UI.texto(c, "Pontos livres: " .. E.livres, UDim2.new(0, 0, 0, 0), UDim2.new(0.5, 0, 0.1, 0), E.livres > 0 and COR.ouro or COR.suave, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	for i, s in ipairs(nomes) do
		local y = 0.12 + (i - 1) * 0.15
		UI.texto(c, s[2] .. ": " .. E.pontos[s[1]] .. "  (total " .. (E.stats[s[1]] or 0) .. ")", UDim2.new(0, 0, y, 0), UDim2.new(0.42, 0, 0.07, 0), COR.texto, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		UI.texto(c, s[3], UDim2.new(0, 0, y + 0.07, 0), UDim2.new(0.42, 0, 0.06, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
		local b = UI.botao(c, "+", UDim2.new(0.43, 0, y + 0.01, 0), UDim2.new(0.06, 0, 0.11, 0), E.livres > 0 and COR.verde:Lerp(Color3.new(0, 0, 0), 0.3) or COR.linha, function() ctx.enviar("ponto", s[1]) end, Enum.Font.GothamBlack)
		b.Name = "Ponto_" .. s[1]
	end
	local k = E.contagem or {}
	local folha = E.folhas and C.FOLHAS[E.folhas]
	local linhas = {
		"Vida máxima: " .. (E.vidaMax or 0), "Mana máxima: " .. (E.manaMax or 0),
		"Grimório: " .. (folha and folha.nome or "—") .. "  •  Atributo: " .. ((C.atributo(E.atributo or "") or {}).nome or "—"),
		"Rank: " .. E.rank .. "  (" .. E.meritos .. " méritos)",
		"Inimigos derrotados: " .. (k.abates or 0) .. "  •  Chefes: " .. (k.chefes or 0),
		"Magias lançadas: " .. (k.magias or 0) .. "  •  Quedas: " .. (k.mortes or 0),
	}
	for i, t in ipairs(linhas) do
		UI.texto(c, t, UDim2.new(0.53, 0, (i - 1) * 0.12, 0), UDim2.new(0.47, 0, 0.09, 0), COR.texto, Enum.Font.Gotham, Enum.TextXAlignment.Left)
	end
	if E.semSalvar then UI.texto(c, "⚠ Progresso desta sessão não será salvo", UDim2.new(0.53, 0, 0.75, 0), UDim2.new(0.47, 0, 0.08, 0), COR.vermelho, Enum.Font.GothamBold) end
	return "Status — Nível " .. E.nivel .. "  (XP " .. E.xp .. "/" .. E.xpProx .. ")"
end

function P.missoes(c)
	local E = M.E
	local m = E.missao
	UI.texto(c, m.capitulo, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.08, 0), COR.suave, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	UI.texto(c, m.nome .. "  —  " .. m.prog .. "/" .. m.qtd, UDim2.new(0, 0, 0.08, 0), UDim2.new(1, 0, 0.1, 0), COR.ouro, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	UI.texto(c, m.fala or "", UDim2.new(0, 0, 0.19, 0), UDim2.new(1, 0, 0.16, 0), COR.texto, Enum.Font.Gotham, Enum.TextXAlignment.Left)
	UI.texto(c, "Recompensa: " .. (m.xp or 0) .. " XP • " .. (m.moedas or 0) .. " moedas" .. (m.nivel and ("  •  requer nível " .. m.nivel) or ""), UDim2.new(0, 0, 0.36, 0), UDim2.new(0.6, 0, 0.07, 0), COR.verde, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	local l = lista(c, UDim2.new(0, 0, 0.46, 0), UDim2.new(1, 0, 0.54, 0))
	local atual = 0
	for i, x in ipairs(C.MISSOES) do if x.nome == m.nome then atual = i end end
	if m.cacada then atual = #C.MISSOES + 1 end
	-- the story: replay the prologue or hear the current chapter
	if ctx and ctx.historia then
		UI.botao(c, "🎬 Prólogo", UDim2.new(0.62, 0, 0.36, 0), UDim2.new(0.18, 0, 0.09, 0), Color3.fromRGB(150, 90, 255), function()
			M.fechar()
			ctx.historia("prologo")
		end).Name = "VerPrologo"
		UI.botao(c, "🔊 Capítulo", UDim2.new(0.81, 0, 0.36, 0), UDim2.new(0.18, 0, 0.09, 0), Color3.fromRGB(230, 140, 40), function()
			M.fechar()
			ctx.historia("capitulo")
		end).Name = "OuvirCapitulo"
	end
	for i, x in ipairs(C.MISSOES) do
		local feito = i < atual
		local t = UI.texto(l, (feito and "✅ " or (i == atual and "» " or "• ")) .. x.capitulo .. ": " .. x.nome, UDim2.new(), UDim2.new(1, -8, 0, 24), feito and COR.verde or (i == atual and COR.ouro or COR.suave), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		t.LayoutOrder = i
	end
	return "Missões"
end

-- the map is the pack's illustrated map of Aurélia; the game's places are pinned onto it (C.noMapa)
M.zoomMapa = 1
-- two maps: the Kingdom of Aurélia (the pack's picture) and the Vale do Crânio (drawn from its data);
-- it opens on the one the knight is in, the tabs switch
function P.mapa(c, dados)
	local E = M.E
	local hrp0 = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local aqui = hrp0 and C.regiao(hrp0.Position.X, hrp0.Position.Z) or "aurelia"
	local aba = dados.aba or aqui
	local vale = aba == "vale"
	local MI = vale and C.VALE.mapa or C.MAPA_IMAGEM
	local noMapa = vale and C.noMapaVale or C.noMapa
	local function naAba(x, z) return (C.regiao(x, z) == "vale") == vale end
	local quadro = UI.caixa(c, UDim2.new(0, 0, 0, 0), UDim2.new(0.62, 0, 1, 0), Color3.fromRGB(10, 12, 20), 0)
	quadro.Name = "Quadro"
	quadro.ClipsDescendants = true
	UI.novo("UIAspectRatioConstraint", { AspectRatio = MI.w / MI.h }, quadro)
	UI.canto(quadro, 8)
	UI.borda(quadro, COR.ouro, 1)
	local mundo = UI.caixa(quadro, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.fundo, 1)
	mundo.Name = "Mundo"
	UI.imagem(mundo, vale and A.mapa_vale or A.mapa, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Enum.ScaleType.Stretch).Name = "Imagem"
	local function ponto(x, z)
		local u, v = noMapa(x, z)
		return UDim2.new(u, 0, v, 0), u, v
	end
	local function marca(x, z, txt, cor, tam, alto)
		local l = UI.texto(mundo, txt, (ponto(x, z)), UDim2.new(0, tam or 70, 0, alto or 14), cor, Enum.Font.GothamBold)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.TextStrokeTransparency = 0.15
		return l
	end
	if vale then
		local V0 = C.VALE
		marca(V0.vila[1], V0.vila[2] - 34, "🏘 Vila Espiga", COR.ouro, 110, 14)
		marca(V0.cranio[1], V0.cranio[2] + 70, "💀 Crânio Ancestral", Color3.fromRGB(230, 200, 255), 130, 14).Name = "MarcaCranio"
		marca(V0.portao[1] + 30, V0.portao[2] - 14, "🚪 Portão (Aurélia)", Color3.fromRGB(220, 200, 255), 120, 12)
	else
		marca(C.TEMPLO[1], C.TEMPLO[2], "⭐ Praça dos Cavaleiros", COR.ouro, 120, 14)
		marca(C.NPCS[1].pos[1], C.NPCS[1].pos[2] + 6, "!", COR.ouro, 14, 16)
		marca(C.ALTAR_NEGRO[1], C.ALTAR_NEGRO[2], "📕", Color3.fromRGB(200, 40, 60), 16, 16)
		marca(C.VALE.portao[1] - 20, C.VALE.portao[2], "🚪 Vale »", Color3.fromRGB(220, 200, 255), 70, 14).Name = "MarcaPortao"
	end
	for _, z in ipairs(C.ZONAS) do
		if naAba(z.centro[1], z.centro[2]) then
			local d = C.INIMIGOS[z.tipo]
			marca(z.centro[1], z.centro[2], (d.chefe and "💀 " or "⚔ ") .. d.nome .. " " .. d.nivel[1] .. (d.nivel[2] ~= d.nivel[1] and ("-" .. d.nivel[2]) or ""), d.chefe and Color3.fromRGB(255, 90, 90) or Color3.fromRGB(255, 200, 180), 110, 12)
		end
	end
	-- the tabs, then the obelisks to travel to (both maps)
	for i, t in ipairs({ { "aurelia", "🏰 Aurélia" }, { "vale", "💀 Vale" } }) do
		local b = UI.botao(c, t[2], UDim2.new(0.64 + (i - 1) * 0.18, 0, 0, 0), UDim2.new(0.17, 0, 0.11, 0), aba == t[1] and Color3.fromRGB(35, 165, 150) or COR.linha, function()
			M.abrir("mapa", { aba = t[1] }, true)
		end)
		b.Name = "Aba_" .. t[1]
	end
	local l = lista(c, UDim2.new(0.64, 0, 0.13, 0), UDim2.new(0.36, 0, 0.87, 0))
	for i, o in ipairs(C.OBELISCOS) do
		local ativo = E.obeliscos[o.id] == true
		local m = naAba(o.pos[1], o.pos[2]) and marca(o.pos[1], o.pos[2], ativo and "🔷" or "⚪", ativo and Color3.fromRGB(120, 230, 255) or Color3.fromRGB(170, 170, 180), 18, 18)
		if m then m.Name = "MarcaObelisco" end
		local b = UI.botao(l, (ativo and "⭐ Viajar: " or "🔒 ") .. o.nome, UDim2.new(), UDim2.new(1, -6, 0, 34), ativo and Color3.fromRGB(40, 80, 100) or COR.linha, function()
			if ativo then
				ctx.enviar("teleportar", o.id)
				M.fechar()
			else
				M.toast("Toque no obelisco para despertá-lo primeiro", COR.suave)
			end
		end)
		b.LayoutOrder = i
		b.Name = "Obelisco_" .. o.id
	end
	local voce = UI.texto(mundo, "📍", UDim2.new(), UDim2.new(0, 22, 0, 22), Color3.fromRGB(80, 200, 255), Enum.Font.GothamBlack)
	voce.Name = "Voce"
	voce.AnchorPoint = Vector2.new(0.5, 0.5)
	voce.TextStrokeTransparency = 0
	local pu, pv = 0.5, 0.5
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if hrp and aqui == aba then
		local pos
		pos, pu, pv = ponto(hrp.Position.X, hrp.Position.Z)
		voce.Position = pos
	else
		voce.Visible = false
	end
	-- zoom on the player (the + and - drawn on the picture work)
	local function aplicarZoom()
		local zm = M.zoomMapa
		mundo.Size = UDim2.new(zm, 0, zm, 0)
		mundo.Position = UDim2.new(math.clamp(0.5 - zm * pu, 1 - zm, 0), 0, math.clamp(0.5 - zm * pv, 1 - zm, 0), 0)
	end
	aplicarZoom()
	for _, z in ipairs({ { "+", 0.803, 1 }, { "-", 0.918, -1 } }) do
		local b = UI.novo("TextButton", { Name = z[3] > 0 and "Zoom_mais" or "Zoom_menos", Text = (vale or M.zoomMapa > 1) and z[1] or "", Position = UDim2.new(0.053, 0, z[2], 0), Size = UDim2.new(0.07, 0, 0.08, 0),
			BackgroundColor3 = COR.fundo, BackgroundTransparency = (vale or M.zoomMapa > 1) and 0.2 or 1, TextColor3 = COR.texto, Font = Enum.Font.GothamBlack, TextScaled = true, ZIndex = 3 }, quadro)
		UI.canto(b, 6)
		b.MouseButton1Click:Connect(function()
			M.zoomMapa = math.clamp(M.zoomMapa + z[3] * 0.6, 1, 2.2)
			M.abrir("mapa", { aba = aba }, true)
		end)
	end
	return vale and "Mapa do Vale do Crânio" or "Mapa do Reino de Aurélia"
end

function P.esquadroes(c)
	local E = M.E
	local l = lista(c, UDim2.new(0, 0, 0, 0), UDim2.new(0.66, 0, 1, 0))
	for i, e in ipairs(C.ESQUADROES) do
		local f = UI.caixa(l, UDim2.new(), UDim2.new(1, -8, 0, 56), COR.painel, 0.1)
		f.LayoutOrder = i
		UI.canto(f, 8)
		UI.borda(f, e.cor, E.esquadrao == e.id and 3 or 1)
		-- the squad's captain (a character of the visual pack)
		local ret = UI.imagem(f, M.imgLider(e.id), UDim2.new(0, 4, 0, 4), UDim2.new(0, 48, 0, 48), Enum.ScaleType.Crop)
		ret.Name = "Lider"
		UI.canto(ret, 8)
		UI.borda(ret, e.cor, 2)
		UI.texto(f, e.simbolo .. " " .. e.nome, UDim2.new(0, 58, 0.05, 0), UDim2.new(0.62, -58, 0.5, 0), e.cor:Lerp(COR.texto, 0.3), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
		UI.texto(f, e.lider .. " • " .. e.desc, UDim2.new(0, 58, 0.55, 0), UDim2.new(0.62, -58, 0.4, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
		local meu = E.esquadrao == e.id
		local txt = meu and "Seu esquadrão" or (E.esquadrao and "Trocar (500 💰)" or "Entrar")
		local b = UI.botao(f, txt, UDim2.new(0.68, 0, 0.18, 0), UDim2.new(0.3, 0, 0.64, 0), meu and COR.linha or e.cor:Lerp(Color3.new(0, 0, 0), 0.45), function()
			if not meu then ctx.enviar("esquadrao", e.id) end
		end)
		b.Name = "Esquadrao_" .. e.id
	end
	local h = UI.caixa(c, UDim2.new(0.68, 0, 0, 0), UDim2.new(0.32, 0, 1, 0), COR.painel, 0.1)
	UI.canto(h, 8)
	UI.texto(h, "Hierarquia", UDim2.new(0.05, 0, 0.02, 0), UDim2.new(0.9, 0, 0.1, 0), COR.ouro, Enum.Font.Fantasy)
	for i = #C.RANKS, 1, -1 do
		local r = C.RANKS[i]
		local eu = r.nome == E.rank
		local y = 0.13 + (#C.RANKS - i) * 0.12
		UI.imagem(h, A["insignia" .. i], UDim2.new(0.03, 0, y, 0), UDim2.new(0.14, 0, 0.1, 0)).Name = "Insignia" .. i
		UI.texto(h, (eu and "» " or "") .. r.nome .. "  " .. r.meritos, UDim2.new(0.18, 0, y, 0), UDim2.new(0.8, 0, 0.1, 0), eu and COR.ouro or COR.suave, eu and Enum.Font.GothamBlack or Enum.Font.Gotham, Enum.TextXAlignment.Left)
	end
	UI.texto(h, "Méritos: " .. E.meritos, UDim2.new(0.05, 0, 0.88, 0), UDim2.new(0.9, 0, 0.09, 0), COR.texto, Enum.Font.GothamBold)
	return "Esquadrões dos Cavaleiros" .. (E.nivel < C.ESQUADRAO_NIVEL and ("  (a partir do nível " .. C.ESQUADRAO_NIVEL .. ")") or "")
end

function P.loja(c)
	local E = M.E
	local l = lista(c, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0))
	for i, id in ipairs(C.LOJA) do
		local def = C.ITENS[id]
		local f = UI.caixa(l, UDim2.new(), UDim2.new(1, -8, 0, 42), COR.painel, 0.1)
		f.LayoutOrder = i
		UI.canto(f, 8)
		UI.imagem(f, M.imgItem(def), UDim2.new(0, 4, 0, 3), UDim2.new(0, 36, 0, 36)).Name = "Icone"
		UI.texto(f, def.nome .. "  (" .. def.raridade .. ", " .. C.SLOT_TITULO[def.slot] .. ")", UDim2.new(0, 46, 0.05, 0), UDim2.new(0.64, -46, 0.5, 0), itemCor(def), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		UI.texto(f, bonusTxt(def.bonus), UDim2.new(0, 46, 0.55, 0), UDim2.new(0.64, -46, 0.4, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
		local b = UI.botao(f, "Comprar " .. def.preco .. " 💰", UDim2.new(0.66, 0, 0.12, 0), UDim2.new(0.32, 0, 0.76, 0), E.moedas >= def.preco and COR.verde:Lerp(Color3.new(0, 0, 0), 0.35) or COR.linha, function() ctx.enviar("comprar", id) end)
		b.Name = "Comprar_" .. id
	end
	return "Loja do Mercador Bram  —  💰 " .. E.moedas
end

-- ------------------------------------------------------------------ the Robux shop
local IDS = require(game:GetService("ReplicatedStorage"):WaitForChild("RobuxIds"))
local Marketplace = game:GetService("MarketplaceService")
function M.comprarRobux(k)
	local id = IDS[k]
	if not id or id == 0 then
		M.toast("💎 Disponível em breve!", COR.suave)
		return
	end
	if C.ROBUX.passes[k] then
		pcall(function() Marketplace:PromptGamePassPurchase(plr, id) end)
	else
		pcall(function() Marketplace:PromptProductPurchase(plr, id) end)
	end
end
function P.robux(c)
	local E = M.E
	local l = lista(c, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0))
	local n = 0
	for i, k in ipairs(C.ROBUX.ordem) do
		local def = C.ROBUX.passes[k] or C.ROBUX.produtos[k]
		local id = IDS[k] or 0
		if def then
			local breve = id == 0
			n = n + 1
			local passe = C.ROBUX.passes[k] ~= nil
			local tem = passe and E.passes and E.passes[k]
			local f = UI.caixa(l, UDim2.new(), UDim2.new(1, -8, 0, 50), COR.painel, 0.1)
			f.LayoutOrder = i
			UI.canto(f, 8)
			UI.borda(f, passe and COR.ouro or Color3.fromRGB(150, 110, 255), 1)
			UI.texto(f, def.icone, UDim2.new(0, 4, 0.1, 0), UDim2.new(0, 40, 0.8, 0), COR.texto, Enum.Font.GothamBlack)
			local titulo = def.nome .. (passe and "  (para sempre)" or "")
			if k == "pocaoxp" and (E.boostXp or 0) > 0 then titulo = titulo .. "  — ativa: " .. math.ceil(E.boostXp / 60) .. " min" end
			UI.texto(f, titulo, UDim2.new(0, 48, 0.06, 0), UDim2.new(0.62, -48, 0.48, 0), passe and COR.ouro or Color3.fromRGB(200, 170, 255), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
			UI.texto(f, def.desc, UDim2.new(0, 48, 0.55, 0), UDim2.new(0.62, -48, 0.4, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
			local b = UI.botao(f, tem and "✅ Você tem" or (breve and ("R$ " .. def.preco .. " · em breve") or ("R$ " .. def.preco)), UDim2.new(0.68, 0, 0.16, 0), UDim2.new(0.3, 0, 0.68, 0),
				(tem or breve) and COR.linha or Color3.fromRGB(40, 150, 80), function()
				if not tem then M.comprarRobux(k) end
			end)
			b.Name = "Robux_" .. k
		end
	end
	if n == 0 then
		UI.texto(l, "A loja de Robux abre em breve.", UDim2.new(), UDim2.new(1, -8, 0, 40), COR.suave, Enum.Font.GothamBold)
	end
	return "💎 Loja de Robux — apoie o jogo"
end

-- the Temple of the Grimoire, for a knight who already has one: start over with another grimoire
function P.templo(c, d)
	local E = M.E
	local atr = C.atributo(E.atributo or "")
	if not atr then return "Templo do Grimório" end
	local folha = C.FOLHAS[E.folhas or 1]
	local T = C.TROCA_GRIMORIO
	UI.imagem(c, A.grimorio, UDim2.new(0, 0, 0.02, 0), UDim2.new(0.2, 0, 0.4, 0)).Name = "Livro"
	UI.texto(c, "Seu grimório: " .. folha.nome .. " — " .. atr.nome, UDim2.new(0.23, 0, 0.02, 0), UDim2.new(0.77, 0, 0.12, 0), atr.cor, Enum.Font.FredokaOne, Enum.TextXAlignment.Left).Name = "Atual"
	UI.texto(c, "Troque por um grimório novo, de outro atributo.", UDim2.new(0.23, 0, 0.16, 0), UDim2.new(0.77, 0, 0.11, 0), COR.texto, Enum.Font.FredokaOne, Enum.TextXAlignment.Left).Name = "Explica"
	UI.texto(c, "Nível, pontos, itens e missões continuam.", UDim2.new(0.23, 0, 0.28, 0), UDim2.new(0.77, 0, 0.1, 0), COR.suave, Enum.Font.FredokaOne, Enum.TextXAlignment.Left)
	if d.confirmar then
		local aviso = UI.texto(c, "Tem certeza? O grimório de " .. atr.nome .. " será trocado por um novo." .. (d.confirmar == "moedas" and ("  (" .. T.moedas .. " moedas)") or "  (1 troca)"),
			UDim2.new(0, 0, 0.47, 0), UDim2.new(1, 0, 0.14, 0), COR.ouro, Enum.Font.FredokaOne)
		aviso.Name = "Confirmar"
		UI.botao(c, "✅ Sim, trocar", UDim2.new(0.12, 0, 0.66, 0), UDim2.new(0.36, 0, 0.2, 0), Color3.fromRGB(40, 150, 80), function()
			M.fechar()
			if ctx.trocarGrimorio then ctx.trocarGrimorio(d.confirmar) end
		end).Name = "Sim"
		UI.botao(c, "Voltar", UDim2.new(0.52, 0, 0.66, 0), UDim2.new(0.36, 0, 0.2, 0), COR.linha, function() M.abrir("templo", {}, true) end).Name = "Voltar"
		return "📖 Templo do Grimório"
	end
	local pode = E.moedas >= T.moedas
	local bm = UI.botao(c, "💰 Trocar por " .. T.moedas .. " moedas", UDim2.new(0, 0, 0.46, 0), UDim2.new(0.48, 0, 0.2, 0), pode and Color3.fromRGB(230, 160, 30) or COR.linha, function()
		if (M.E.moedas or 0) < T.moedas then
			M.toast("Faltam " .. (T.moedas - M.E.moedas) .. " moedas para a troca", COR.vermelho)
		else
			M.abrir("templo", { confirmar = "moedas" }, true)
		end
	end)
	bm.Name = "TrocarMoedas"
	local P0 = C.ROBUX.produtos[T.produto]
	local breve = (IDS[T.produto] or 0) == 0
	local br = UI.botao(c, "💎 Trocar por R$ " .. P0.preco .. (breve and " · em breve" or ""), UDim2.new(0.52, 0, 0.46, 0), UDim2.new(0.48, 0, 0.2, 0), breve and COR.linha or Color3.fromRGB(40, 150, 80), function()
		M.comprarRobux(T.produto)
	end)
	br.Name = "TrocarRobux"
	if (E.trocas or 0) > 0 then
		local bt = UI.botao(c, "🎟 Usar troca comprada (" .. E.trocas .. ")", UDim2.new(0, 0, 0.7, 0), UDim2.new(0.48, 0, 0.2, 0), Color3.fromRGB(150, 90, 255), function()
			M.abrir("templo", { confirmar = "troca" }, true)
		end)
		bt.Name = "UsarTroca"
		bt:SetAttribute("Destaque", true)
	end
	UI.botao(c, "📖 Ver minhas magias", UDim2.new(0.52, 0, 0.7, 0), UDim2.new(0.48, 0, 0.2, 0), Color3.fromRGB(110, 80, 200), function() M.abrir("grimorio") end).Name = "VerMagias"
	return "📖 Templo do Grimório"
end

function P.config(c)
	M.opcoes(c, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.9, 0))
	return "Configurações"
end

function P.dialogo(c, d)
	UI.texto(c, d.texto or "", UDim2.new(0, 0, 0.02, 0), UDim2.new(1, 0, 0.5, 0), COR.texto, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
	if d.missao then UI.texto(c, "Missão: " .. d.missao, UDim2.new(0, 0, 0.56, 0), UDim2.new(1, 0, 0.12, 0), COR.ouro, Enum.Font.GothamBold, Enum.TextXAlignment.Left) end
	UI.botao(c, "Entendido", UDim2.new(0.35, 0, 0.75, 0), UDim2.new(0.3, 0, 0.18, 0), COR.ouro:Lerp(Color3.fromRGB(90, 50, 10), 0.5), function() M.fechar() end).Name = "Entendido"
	return d.nome or "Conversa"
end
M.P = P

-- ------------------------------------------------------------------ start
function M.iniciar(c)
	ctx = c
	M.criarHUD()
	task.spawn(function()
		while gui and gui.Parent do
			task.wait(4)
			for _, b in ipairs(gui:GetDescendants()) do
				if b:GetAttribute("Destaque") and b.Visible then
					UI.brilhar(b)
					UI.inclinar(b)
				end
			end
		end
	end)
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(M.ajustarEscala) end
end

return M
