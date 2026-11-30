-- Interface (ModuleScript under the client LocalScript): every screen of MAGIC ERA, built for a phone
-- held sideways (it scales up on bigger screens).
--   main menu (Jogar, Configurações, Atualizações, Créditos) · HUD (life, mana, XP, level, coins, rank,
--   mission tracker, boss bar, big spell buttons around the attack button, dodge, block, sprint, flight,
--   stance) · panels: Inventário, Grimório, Status, Missões, Mapa, Esquadrão, Loja, Configurações,
--   NPC dialogue · toasts.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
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
function UI.borda(o, cor, esp) UI.novo("UIStroke", { Color = cor or COR.ouro, Thickness = esp or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) return o end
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
function UI.botao(pai, txt, pos, tam, cor, fn, fonte)
	local b = UI.novo("TextButton", {
		Position = pos, Size = tam, BackgroundColor3 = cor or COR.linha, BorderSizePixel = 0, Text = txt,
		TextColor3 = COR.texto, Font = fonte or Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = true,
	}, pai)
	UI.canto(b, 8)
	UI.novo("UITextSizeConstraint", { MaxTextSize = 24 }, b)
	UI.novo("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, b)
	if fn then b.MouseButton1Click:Connect(function()
		if ctx and ctx.efeitos then ctx.clique() end
		fn()
	end) end
	return b
end
function UI.barra(pai, pos, tam, cor, rotulo)
	local fundo = UI.caixa(pai, pos, tam, Color3.fromRGB(15, 10, 20), 0.2)
	UI.canto(fundo, 5)
	local enche = UI.caixa(fundo, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), cor, 0)
	UI.canto(enche, 5)
	local t = UI.texto(fundo, rotulo or "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.texto, Enum.Font.GothamBold)
	t.ZIndex = 3
	return enche, t
end
M.UI = UI

-- ------------------------------------------------------------------ toasts
function M.toast(txt, cor)
	if not W.toasts then return end
	local l = UI.texto(W.toasts, txt, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 26), cor or COR.texto, Enum.Font.GothamBold)
	l.BackgroundColor3 = Color3.fromRGB(10, 8, 14)
	l.BackgroundTransparency = 0.35
	l.TextStrokeTransparency = 0.4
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
function M.menuPrincipal(aoJogar)
	local mg = UI.novo("ScreenGui", { Name = "MenuPrincipal", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 30 }, plr:WaitForChild("PlayerGui"))
	local fundo = UI.caixa(mg, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Color3.fromRGB(10, 6, 16), 0.35)
	UI.novo("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.6), NumberSequenceKeypoint.new(1, 1) }) }, fundo)
	UI.texto(fundo, "MAGIC ERA", UDim2.new(0.05, 0, 0.08, 0), UDim2.new(0.45, 0, 0.17, 0), COR.ouro, Enum.Font.Fantasy, Enum.TextXAlignment.Left).TextStrokeTransparency = 0.3
	UI.texto(fundo, "Cavaleiros do Grimório", UDim2.new(0.05, 0, 0.25, 0), UDim2.new(0.4, 0, 0.07, 0), Color3.fromRGB(220, 200, 255), Enum.Font.Fantasy, Enum.TextXAlignment.Left)
	local lado = UI.caixa(fundo, UDim2.new(0.53, 0, 0.12, 0), UDim2.new(0.42, 0, 0.76, 0), COR.painel, 0.15)
	UI.canto(lado, 12)
	UI.borda(lado, COR.ouro, 1)
	lado.Visible = false
	local function mostrar(titulo, linhas)
		lado:ClearAllChildren()
		UI.canto(lado, 12)
		UI.borda(lado, COR.ouro, 1)
		lado.Visible = true
		UI.texto(lado, titulo, UDim2.new(0.05, 0, 0.03, 0), UDim2.new(0.9, 0, 0.12, 0), COR.ouro, Enum.Font.Fantasy)
		local lista = UI.novo("ScrollingFrame", { Position = UDim2.new(0.05, 0, 0.17, 0), Size = UDim2.new(0.9, 0, 0.8, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0) }, lado)
		UI.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
		for i, l in ipairs(linhas) do
			local t = UI.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = l, TextColor3 = COR.texto, Font = Enum.Font.Gotham, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, RichText = true }, lista)
			local _ = t
		end
	end
	local function configLinhas()
		mostrar("Configurações", {})
		M.opcoes(lado, UDim2.new(0.05, 0, 0.2, 0), UDim2.new(0.9, 0, 0.75, 0))
	end
	local botoes = {
		{ "JOGAR", function()
			mg:Destroy()
			aoJogar()
		end, COR.ouro:Lerp(Color3.fromRGB(120, 60, 10), 0.45) },
		{ "Configurações", configLinhas },
		{ "Atualizações", function()
			local t = {}
			for _, a in ipairs(C.ATUALIZACOES) do table.insert(t, "<b>v" .. a[1] .. "</b>  " .. a[2]) end
			mostrar("Atualizações", t)
		end },
		{ "Créditos", function() mostrar("Créditos", C.CREDITOS) end },
	}
	for i, b in ipairs(botoes) do
		local bt = UI.botao(fundo, b[1], UDim2.new(0.06, 0, 0.38 + (i - 1) * 0.13, 0), UDim2.new(0.3, 0, 0.105, 0), b[3] or COR.painel, b[2], i == 1 and Enum.Font.GothamBlack or Enum.Font.GothamBold)
		bt.Name = "Menu_" .. b[1]
		UI.borda(bt, COR.ouro, i == 1 and 2 or 1)
	end
	UI.texto(fundo, "v" .. C.VERSAO, UDim2.new(0.06, 0, 0.92, 0), UDim2.new(0.2, 0, 0.05, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
	return mg
end

-- the options (used by the main menu and the in-game settings)
M.config = { qualidade = 2, mira = true, dano = true, sons = true }
function M.opcoes(pai, pos, tam)
	local f = UI.caixa(pai, pos, tam, COR.painel, 1)
	local function linha(i, rotulo, opcoes, valor, aplicar)
		UI.texto(f, rotulo, UDim2.new(0, 0, (i - 1) * 0.24, 0), UDim2.new(0.38, 0, 0.18, 0), COR.texto, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		local bts = {}
		for k, op in ipairs(opcoes) do
			local w = 0.6 / #opcoes
			bts[k] = UI.botao(f, op[1], UDim2.new(0.4 + (k - 1) * w, 0, (i - 1) * 0.24, 0), UDim2.new(w - 0.01, 0, 0.18, 0), COR.linha, nil, Enum.Font.GothamBold)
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
	linha(4, "Sons", { { "Ligados", true }, { "Desligados", false } }, M.config.sons, function(v)
		M.config.sons = v
		if ctx then ctx.efeitos.sons = v end
	end)
	return f
end

-- ------------------------------------------------------------------ HUD
local function botaoAcao(nome, txt, cx, cy, tam, cor)
	local b = UI.novo("TextButton", {
		Name = nome, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -cx, 1, -cy), Size = UDim2.new(0, tam, 0, tam),
		BackgroundColor3 = cor, BackgroundTransparency = 0.15, Text = "", AutoButtonColor = true, BorderSizePixel = 0,
	}, W.acoes)
	UI.canto(b, tam)
	UI.borda(b, Color3.fromRGB(255, 255, 255), 2)
	local t = UI.texto(b, txt, UDim2.new(0.1, 0, 0.2, 0), UDim2.new(0.8, 0, 0.6, 0), COR.texto, Enum.Font.GothamBlack)
	t.TextStrokeTransparency = 0.4
	t.Name = "Rotulo"
	return b, t
end

local SLOT_POS = { { 238, 58 }, { 214, 128 }, { 150, 158 }, { 84, 128 } }
function M.criarHUD()
	gui = UI.novo("ScreenGui", { Name = "HUD", ResetOnSpawn = false, DisplayOrder = 10, IgnoreGuiInset = false, Enabled = false }, plr:WaitForChild("PlayerGui"))
	hud = UI.caixa(gui, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.fundo, 1)
	hud.Name = "Raiz"
	W.escala = UI.novo("UIScale", { Scale = 1 }, hud)
	-- status (top left)
	local st = UI.caixa(hud, UDim2.new(0, 8, 0, 6), UDim2.new(0, 250, 0, 88), COR.fundo, 0.25)
	st.Name = "Status"
	UI.canto(st, 10)
	UI.borda(st, COR.ouro, 1)
	W.nome = UI.texto(st, plr.DisplayName, UDim2.new(0, 8, 0, 3), UDim2.new(0, 160, 0, 18), COR.ouro, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	W.nivel = UI.texto(st, "Nv 1", UDim2.new(1, -78, 0, 3), UDim2.new(0, 70, 0, 18), COR.texto, Enum.Font.GothamBlack, Enum.TextXAlignment.Right)
	W.vida, W.vidaT = UI.barra(st, UDim2.new(0, 8, 0, 24), UDim2.new(1, -16, 0, 16), COR.vida, "100/100")
	W.mana, W.manaT = UI.barra(st, UDim2.new(0, 8, 0, 43), UDim2.new(1, -16, 0, 13), COR.mana, "100/100")
	W.xp, W.xpT = UI.barra(st, UDim2.new(0, 8, 0, 59), UDim2.new(1, -16, 0, 8), COR.xp, "")
	W.xpT.Visible = false
	W.moedas = UI.texto(st, "🪙 0", UDim2.new(0, 8, 0, 69), UDim2.new(0.42, 0, 0, 16), COR.ouro, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	W.rank = UI.texto(st, "Novato", UDim2.new(0.45, 0, 0, 69), UDim2.new(0.53, 0, 0, 16), COR.suave, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
	W.escudo = UI.texto(st, "", UDim2.new(0, 8, 1, 2), UDim2.new(1, -16, 0, 14), Color3.fromRGB(160, 220, 255), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	-- mission tracker (top centre)
	W.missao = UI.botao(hud, "📜 Missão", UDim2.new(0.5, -150, 0, 6), UDim2.new(0, 300, 0, 34), COR.fundo, function() M.abrir("missoes") end, Enum.Font.GothamBold)
	W.missao.BackgroundTransparency = 0.3
	W.missao.Name = "Missao"
	-- the guide line (where the golden arrow leads); tap to hide / show the arrow
	W.guia = UI.botao(hud, "", UDim2.new(0.5, -150, 0, 43), UDim2.new(0, 300, 0, 24), COR.fundo, function()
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
	W.chefe = UI.caixa(hud, UDim2.new(0.5, -190, 0, 72), UDim2.new(0, 380, 0, 30), COR.fundo, 0.25)
	W.chefe.Name = "Chefe"
	W.chefe.Visible = false
	UI.canto(W.chefe, 8)
	W.chefeBarra, W.chefeT = UI.barra(W.chefe, UDim2.new(0, 6, 0, 6), UDim2.new(1, -12, 1, -12), Color3.fromRGB(180, 40, 60), "Golem Ancestral")
	-- menu button (top right)
	local mb = UI.botao(hud, "☰ Menu", UDim2.new(1, -100, 0, 6), UDim2.new(0, 92, 0, 34), COR.fundo, function() M.abrir("menu") end, Enum.Font.GothamBlack)
	mb.Name = "BotaoMenu"
	mb.BackgroundTransparency = 0.25
	UI.borda(mb, COR.ouro, 1)
	local mapa = UI.botao(hud, "🗺 Mapa", UDim2.new(1, -100, 0, 44), UDim2.new(0, 92, 0, 30), COR.fundo, function() M.abrir("mapa") end, Enum.Font.GothamBold)
	mapa.Name = "BotaoMapa"
	mapa.BackgroundTransparency = 0.25
	-- toggles (left, under the status)
	W.toggles = UI.caixa(hud, UDim2.new(0, 8, 0, 112), UDim2.new(0, 230, 0, 34), COR.fundo, 1)
	UI.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, W.toggles)
	W.correr = UI.botao(W.toggles, "🏃 Correr", UDim2.new(), UDim2.new(0, 72, 0, 32), COR.fundo, function() ctx.correr(not ctx.movimento.correndo) M.atualizarToggles() end)
	W.correr.LayoutOrder = 1
	W.voar = UI.botao(W.toggles, "🕊 Voar", UDim2.new(), UDim2.new(0, 66, 0, 32), COR.fundo, function() ctx.voar(not ctx.movimento.voando) M.atualizarToggles() end)
	W.voar.LayoutOrder = 2
	W.postura = UI.botao(W.toggles, "⚔ Anti", UDim2.new(), UDim2.new(0, 66, 0, 32), Color3.fromRGB(40, 10, 14), function() ctx.enviar("postura") end)
	W.postura.LayoutOrder = 3
	-- the action cluster (bottom right, clear of the mobile jump button)
	W.acoes = UI.caixa(hud, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), COR.fundo, 1)
	W.acoes.Name = "Acoes"
	local atk = botaoAcao("Ataque", "⚔", 150, 62, 84, Color3.fromRGB(150, 60, 40))
	atk.MouseButton1Down:Connect(function() ctx.atacar() end)
	W.slots = {}
	for i = 1, 4 do
		local pos = SLOT_POS[i]
		local b, t = botaoAcao("Magia" .. i, "", pos[1], pos[2], i == 4 and 64 or 58, COR.linha)
		local cd = UI.caixa(b, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 0), Color3.fromRGB(0, 0, 0), 0.4)
		cd.Name = "Recarga"
		UI.canto(cd, 60)
		cd.ZIndex = 2
		local custo = UI.texto(b, "", UDim2.new(0.15, 0, 0.72, 0), UDim2.new(0.7, 0, 0.24, 0), Color3.fromRGB(150, 200, 255), Enum.Font.GothamBold)
		custo.ZIndex = 3
		t.ZIndex = 3
		b.MouseButton1Down:Connect(function() ctx.lancar(i) end)
		W.slots[i] = { b = b, t = t, cd = cd, custo = custo }
	end
	local esq = botaoAcao("Esquiva", "💨", 36, 200, 52, Color3.fromRGB(60, 110, 140))
	esq.MouseButton1Down:Connect(function() ctx.esquivar() end)
	W.esquiva = esq
	local blq = botaoAcao("Bloqueio", "🛡", 300, 50, 52, Color3.fromRGB(110, 100, 60))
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
	UI.canto(painel, 12)
	UI.borda(painel, COR.ouro, 1.5)
	tituloPainel = UI.texto(painel, "", UDim2.new(0.03, 0, 0.02, 0), UDim2.new(0.8, 0, 0.1, 0), COR.ouro, Enum.Font.Fantasy, Enum.TextXAlignment.Left)
	local fechar = UI.botao(painel, "✕", UDim2.new(1, -46, 0, 6), UDim2.new(0, 40, 0, 34), COR.vermelho, function() M.fechar() end, Enum.Font.GothamBlack)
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

-- the guide line under the mission tracker (nil hides it)
function M.guiaTexto(txt)
	if not W.guia then return end
	W.guia.Visible = txt ~= nil or (ctx.guia and not ctx.guia.ligado) or false
	W.guia.Text = txt or "➤ Seta dourada desligada (toque para ligar)"
end

function M.atualizarToggles()
	if not W.correr then return end
	W.correr.BackgroundColor3 = ctx.movimento.correndo and Color3.fromRGB(60, 120, 70) or COR.fundo
	W.voar.BackgroundColor3 = ctx.movimento.voando and Color3.fromRGB(60, 100, 140) or COR.fundo
	local E = M.E
	W.voar.Visible = E ~= nil and E.nivel >= ((E.atributo == "vento") and C.MOVIMENTO.vooNivelVento or C.MOVIMENTO.vooNivel)
	W.postura.Visible = E ~= nil and E.antimagia == true
	if E and E.postura == "antimagia" then W.postura.Text = "✦ Grimório" else W.postura.Text = "⚔ Anti" end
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
			s.t.Text = trav and ("🔒" .. C.SLOT_NIVEL[i]) or m.nome
			s.custo.Text = (not trav and m.mana > 0) and tostring(m.mana) or ""
			s.b.BackgroundColor3 = trav and Color3.fromRGB(40, 36, 44) or atr.cor:Lerp(Color3.fromRGB(20, 15, 30), 0.45)
			local resta = (M.cds[atr.id .. i] or 0) - agora0
			local frac = resta > 0 and math.clamp(resta / m.cd, 0, 1) or 0
			s.cd.Size = UDim2.new(1, 0, frac, 0)
			s.cd.Position = UDim2.new(0, 0, 1 - frac, 0)
			s.b.BackgroundTransparency = (mana < m.mana and not trav) and 0.5 or 0.15
		end
	end
	local re = ctx.movimento.esquivaPronta()
	W.esquiva.BackgroundTransparency = re > 0 and 0.6 or 0.15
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
	W.moedas.Text = "🪙 " .. E.moedas
	W.rank.Text = E.rank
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
		{ "🎒 Inventário", "inventario" }, { "📖 Grimório", "grimorio" }, { "📊 Status", "status" }, { "📜 Missões", "missoes" },
		{ "🗺 Mapa", "mapa" }, { "🛡 Esquadrão", "esquadroes" }, { "⚙ Configurações", "config" },
	}
	for i, it in ipairs(itens) do
		local col, lin = (i - 1) % 4, math.floor((i - 1) / 4)
		local b = UI.botao(c, it[1], UDim2.new(col * 0.25 + 0.01, 0, lin * 0.36 + 0.05, 0), UDim2.new(0.23, 0, 0.3, 0), COR.painel, function() M.abrir(it[2]) end)
		b.Name = "Abrir_" .. it[2]
		UI.borda(b, COR.ouro, 1)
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
	-- equipped slots
	for i, slot in ipairs(C.SLOTS) do
		local u = E.equip[slot]
		local def = nil
		for _, it in ipairs(E.inv) do if it.u == u then def = C.ITENS[it.id] end end
		local cx = UI.caixa(c, UDim2.new((i - 1) * 0.2, 2, 0, 0), UDim2.new(0.2, -4, 0.2, 0), COR.painel, 0.1)
		UI.canto(cx, 8)
		UI.borda(cx, def and itemCor(def) or COR.linha, 2)
		UI.texto(cx, C.SLOT_TITULO[slot], UDim2.new(0.05, 0, 0.04, 0), UDim2.new(0.9, 0, 0.3, 0), COR.suave, Enum.Font.GothamBold)
		UI.texto(cx, def and def.nome or "—", UDim2.new(0.05, 0, 0.36, 0), UDim2.new(0.9, 0, 0.36, 0), def and itemCor(def) or COR.suave, Enum.Font.GothamBold)
		if def then
			local b = UI.botao(cx, "Tirar", UDim2.new(0.2, 0, 0.74, 0), UDim2.new(0.6, 0, 0.24, 0), COR.linha, function() ctx.enviar("desequipar", slot) end)
			b.Name = "Tirar_" .. slot
		end
	end
	local sel = dados.sel
	local grade = lista(c, UDim2.new(0, 0, 0.23, 0), UDim2.new(0.62, 0, 0.77, 0), UDim2.new(0, 92, 0, 62))
	for i, it in ipairs(E.inv) do
		local def = C.ITENS[it.id]
		local equipado = false
		for _, u in pairs(E.equip) do if u == it.u then equipado = true end end
		local b = UI.botao(grade, (equipado and "✓ " or "") .. def.nome, UDim2.new(), UDim2.new(), it.u == sel and COR.linha:Lerp(COR.ouro, 0.25) or COR.painel, function() M.abrir("inventario", { sel = it.u }, true) end, Enum.Font.GothamBold)
		b.TextColor3 = itemCor(def)
		b.LayoutOrder = i
		UI.borda(b, itemCor(def), 1.5)
	end
	if #E.inv == 0 then UI.texto(grade, "Derrote inimigos ou visite o Mercador Bram para conseguir itens.", UDim2.new(), UDim2.new(0, 280, 0, 40), COR.suave) end
	local det = UI.caixa(c, UDim2.new(0.64, 0, 0.23, 0), UDim2.new(0.36, 0, 0.77, 0), COR.painel, 0.1)
	UI.canto(det, 8)
	local it, def = nil, nil
	for _, x in ipairs(E.inv) do if x.u == sel then it, def = x, C.ITENS[x.id] end end
	if def then
		UI.texto(det, def.nome, UDim2.new(0.05, 0, 0.03, 0), UDim2.new(0.9, 0, 0.16, 0), itemCor(def), Enum.Font.GothamBlack)
		UI.texto(det, def.raridade .. " • " .. C.SLOT_TITULO[def.slot], UDim2.new(0.05, 0, 0.2, 0), UDim2.new(0.9, 0, 0.1, 0), COR.suave, Enum.Font.Gotham)
		UI.texto(det, bonusTxt(def.bonus), UDim2.new(0.05, 0, 0.32, 0), UDim2.new(0.9, 0, 0.2, 0), COR.texto, Enum.Font.GothamBold)
		UI.botao(det, "Equipar", UDim2.new(0.08, 0, 0.58, 0), UDim2.new(0.84, 0, 0.16, 0), COR.verde:Lerp(Color3.new(0, 0, 0), 0.35), function() ctx.enviar("equipar", it.u) end).Name = "Equipar"
		UI.botao(det, "Vender (" .. C.VENDA[def.raridade] .. " 🪙)", UDim2.new(0.08, 0, 0.78, 0), UDim2.new(0.84, 0, 0.16, 0), COR.vermelho:Lerp(Color3.new(0, 0, 0), 0.35), function()
			ctx.enviar("vender", it.u)
			M.dadosAbertos = {}
		end).Name = "Vender"
	else
		UI.texto(det, "Toque em um item para ver, equipar ou vender.", UDim2.new(0.05, 0, 0.3, 0), UDim2.new(0.9, 0, 0.3, 0), COR.suave)
	end
	return "Inventário  (" .. #E.inv .. "/" .. C.INVENTARIO_MAX .. ")"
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
	UI.texto(c, "Grimório de " .. folha.nome .. " (" .. folha.raridade .. ")", UDim2.new(0, 0, 0, 0), UDim2.new(0.6, 0, 0.1, 0), folha.cor, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	UI.texto(c, atr.nome .. " — " .. atr.desc, UDim2.new(0, 0, 0.1, 0), UDim2.new(1, 0, 0.09, 0), atr.cor, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	local l = lista(c, UDim2.new(0, 0, 0.21, 0), UDim2.new(1, 0, 0.79, 0))
	local function cartoes(a, ordem0)
		for i, m in ipairs(a.magias) do
			local f = UI.caixa(l, UDim2.new(), UDim2.new(1, -8, 0, 46), COR.painel, 0.1)
			f.LayoutOrder = ordem0 + i
			UI.canto(f, 8)
			local trav = E.nivel < C.SLOT_NIVEL[i]
			UI.texto(f, C.SLOT_NOME[i] .. ": " .. m.nome .. (trav and ("  🔒 nível " .. C.SLOT_NIVEL[i]) or ""), UDim2.new(0.02, 0, 0.05, 0), UDim2.new(0.96, 0, 0.48, 0), i == 4 and COR.ouro or a.cor:Lerp(COR.texto, 0.4), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
			UI.texto(f, descMagia(m), UDim2.new(0.02, 0, 0.53, 0), UDim2.new(0.96, 0, 0.42, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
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
	UI.texto(c, "Recompensa: " .. (m.xp or 0) .. " XP • " .. (m.moedas or 0) .. " moedas" .. (m.nivel and ("  •  requer nível " .. m.nivel) or ""), UDim2.new(0, 0, 0.36, 0), UDim2.new(1, 0, 0.07, 0), COR.verde, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	local l = lista(c, UDim2.new(0, 0, 0.46, 0), UDim2.new(1, 0, 0.54, 0))
	local atual = 0
	for i, x in ipairs(C.MISSOES) do if x.nome == m.nome then atual = i end end
	if m.cacada then atual = #C.MISSOES + 1 end
	for i, x in ipairs(C.MISSOES) do
		local feito = i < atual
		local t = UI.texto(l, (feito and "✓ " or (i == atual and "➤ " or "• ")) .. x.capitulo .. ": " .. x.nome, UDim2.new(), UDim2.new(1, -8, 0, 24), feito and COR.verde or (i == atual and COR.ouro or COR.suave), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		t.LayoutOrder = i
	end
	return "Missões"
end

local MAPA_MIN, MAPA_TAM = -372, 748
function P.mapa(c)
	local E = M.E
	local quadro = UI.caixa(c, UDim2.new(0, 0, 0, 0), UDim2.new(0.6, 0, 1, 0), Color3.fromRGB(70, 110, 60), 0)
	UI.novo("UIAspectRatioConstraint", { AspectRatio = 1 }, quadro)
	UI.canto(quadro, 8)
	UI.borda(quadro, COR.ouro, 1)
	local function ponto(x, z) return UDim2.new((x - MAPA_MIN) / MAPA_TAM, 0, (z - MAPA_MIN) / MAPA_TAM, 0) end
	-- the hills and the river
	UI.caixa(quadro, ponto(90, MAPA_MIN), UDim2.new(0.38, 0, 0.3, 0), Color3.fromRGB(110, 125, 80), 0.2)
	UI.caixa(quadro, ponto(MAPA_MIN, 120), UDim2.new(0.28, 0, 0.34, 0), Color3.fromRGB(110, 125, 80), 0.2)
	UI.caixa(quadro, ponto(44, MAPA_MIN), UDim2.new(32 / MAPA_TAM, 0, 1, 0), Color3.fromRGB(60, 130, 200), 0)
	local function marca(x, z, txt, cor, tam)
		local l = UI.texto(quadro, txt, ponto(x, z), UDim2.new(0, tam or 70, 0, 16), cor, Enum.Font.GothamBold)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.TextStrokeTransparency = 0.3
		return l
	end
	marca(-130, -40, "Vila de Aurélia", COR.ouro, 90)
	marca(C.TEMPLO[1], C.TEMPLO[2] + 16, "Praça dos Cavaleiros", COR.ouro, 110)
	marca(250, -200, "Aldeia da Colina", COR.ouro, 90)
	for _, z in ipairs(C.ZONAS) do
		local d = C.INIMIGOS[z.tipo]
		marca(z.centro[1], z.centro[2] + 22, (d.chefe and "☠ " or "") .. d.nome .. " " .. d.nivel[1] .. (d.nivel[2] ~= d.nivel[1] and ("-" .. d.nivel[2]) or ""), d.chefe and COR.vermelho or Color3.fromRGB(255, 190, 170), 96)
	end
	for _, n in ipairs(C.NPCS) do marca(n.pos[1], n.pos[2] - 18, n.id == "liora" and "!" or "•", COR.ouro, 14) end
	marca(C.ALTAR_NEGRO[1], C.ALTAR_NEGRO[2], "◆", Color3.fromRGB(200, 40, 60), 14)
	-- obelisks: tap to travel
	local l = lista(c, UDim2.new(0.62, 0, 0, 0), UDim2.new(0.38, 0, 1, 0))
	for i, o in ipairs(C.OBELISCOS) do
		local ativo = E.obeliscos[o.id] == true
		local m = UI.texto(quadro, "▲", ponto(o.pos[1], o.pos[2]), UDim2.new(0, 18, 0, 18), ativo and Color3.fromRGB(120, 230, 255) or Color3.fromRGB(150, 150, 160), Enum.Font.GothamBlack)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		local b = UI.botao(l, (ativo and "✦ Viajar: " or "🔒 ") .. o.nome, UDim2.new(), UDim2.new(1, -6, 0, 34), ativo and Color3.fromRGB(40, 80, 100) or COR.linha, function()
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
	local voce = UI.texto(quadro, "●", UDim2.new(), UDim2.new(0, 16, 0, 16), Color3.fromRGB(255, 255, 255), Enum.Font.GothamBlack)
	voce.AnchorPoint = Vector2.new(0.5, 0.5)
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if hrp then voce.Position = ponto(hrp.Position.X, hrp.Position.Z) end
	return "Mapa do Reino de Aurélia"
end

function P.esquadroes(c)
	local E = M.E
	local l = lista(c, UDim2.new(0, 0, 0, 0), UDim2.new(0.66, 0, 1, 0))
	for i, e in ipairs(C.ESQUADROES) do
		local f = UI.caixa(l, UDim2.new(), UDim2.new(1, -8, 0, 52), COR.painel, 0.1)
		f.LayoutOrder = i
		UI.canto(f, 8)
		UI.borda(f, e.cor, E.esquadrao == e.id and 3 or 1)
		UI.caixa(f, UDim2.new(0, 0, 0, 0), UDim2.new(0, 8, 1, 0), e.cor, 0)
		UI.texto(f, e.simbolo .. " " .. e.nome, UDim2.new(0.04, 0, 0.05, 0), UDim2.new(0.62, 0, 0.5, 0), e.cor:Lerp(COR.texto, 0.3), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
		UI.texto(f, e.lider .. " • " .. e.desc, UDim2.new(0.04, 0, 0.55, 0), UDim2.new(0.62, 0, 0.4, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
		local meu = E.esquadrao == e.id
		local txt = meu and "Seu esquadrão" or (E.esquadrao and "Trocar (500🪙)" or "Entrar")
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
		UI.texto(h, (eu and "➤ " or "") .. r.nome .. "  " .. r.meritos, UDim2.new(0.05, 0, 0.13 + (#C.RANKS - i) * 0.12, 0), UDim2.new(0.9, 0, 0.1, 0), eu and COR.ouro or COR.suave, eu and Enum.Font.GothamBlack or Enum.Font.Gotham, Enum.TextXAlignment.Left)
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
		UI.texto(f, def.nome .. "  (" .. def.raridade .. ", " .. C.SLOT_TITULO[def.slot] .. ")", UDim2.new(0.02, 0, 0.05, 0), UDim2.new(0.6, 0, 0.5, 0), itemCor(def), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		UI.texto(f, bonusTxt(def.bonus), UDim2.new(0.02, 0, 0.55, 0), UDim2.new(0.6, 0, 0.4, 0), COR.suave, Enum.Font.Gotham, Enum.TextXAlignment.Left)
		local b = UI.botao(f, "Comprar " .. def.preco .. " 🪙", UDim2.new(0.66, 0, 0.12, 0), UDim2.new(0.32, 0, 0.76, 0), E.moedas >= def.preco and COR.verde:Lerp(Color3.new(0, 0, 0), 0.35) or COR.linha, function() ctx.enviar("comprar", id) end)
		b.Name = "Comprar_" .. id
	end
	return "Loja do Mercador Bram  —  🪙 " .. E.moedas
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
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(M.ajustarEscala) end
end

return M
