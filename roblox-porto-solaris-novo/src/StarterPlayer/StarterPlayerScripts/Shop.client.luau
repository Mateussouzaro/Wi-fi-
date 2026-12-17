-- Menu para celular: dinheiro sempre visível e um painel com Garagem, Concessionária e Pintura. As Edições VIP
-- (Robux) aparecem na garagem de quem tem o passe; na concessionária, só o aviso de onde elas ficam.
-- O dinheiro vem do atributo "Dinheiro" do jogador (o servidor não manda o snapshot inteiro a cada Solaris$ ganho
-- dirigindo): só o rótulo muda, a loja aberta não é refeita. Controle: ao abrir, o primeiro botão fica selecionado,
-- B fecha e a seleção volta ao mesmo botão quando a loja é refeita. Na TV (ten-foot), tudo Controles.TV.ESCALA maior.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local Palette = require(Shared:WaitForChild("Palette"))
local CarPaint = require(Shared:WaitForChild("CarPaint"))
local Controles = require(Shared:WaitForChild("Controles"))
local dataSync = ReplicatedStorage:WaitForChild("DataSync") :: RemoteEvent
local shopAction = ReplicatedStorage:WaitForChild("ShopAction") :: RemoteFunction
local getData = ReplicatedStorage:WaitForChild("GetData") :: RemoteFunction

local ACCENT = Color3.fromRGB(0, 220, 255)
local PANEL = Color3.fromRGB(14, 18, 28)
local CARD = Color3.fromRGB(26, 32, 48)
local GOOD = Color3.fromRGB(60, 220, 120)
local BAD = Color3.fromRGB(255, 90, 90)

local state: any = nil
local tab = "garage"
local paintCar: string? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "ShopUI"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local ATRIBUTO_DINHEIRO = "Dinheiro" -- PlayerData.ATRIBUTO_DINHEIRO (servidor)
local FECHAR = "FecharLoja" -- ação do B do controle com a loja aberta

-- TV: cada bloco da tela ganha um UIScale (cresce a partir do próprio ponto de âncora, dentro da área segura)
local escala = Controles.escalaTela(GuiService:IsTenFootInterface())
local function escalar(o: GuiObject)
	if escala ~= 1 then
		local u = Instance.new("UIScale")
		u.Scale = escala
		u.Parent = o
	end
end

local function make(class: string, props: { [string]: any }, parent: Instance?)
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

local function round(parent: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (out:gsub("^%.", ""))
end

local function text(parent: Instance, t: string, size: number, color: Color3, font: Enum.Font?, props: { [string]: any }?)
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = t,
		TextSize = size,
		TextColor3 = color,
		Font = font or Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	if props then
		for k, v in props do
			(l :: any)[k] = v
		end
	end
	return l
end

-- ===== Dinheiro (topo, direita) e botão de menu =====
local pill = make("Frame", {
	Name = "Carteira",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	Size = UDim2.fromOffset(150, 40),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.15,
}, gui)
round(pill, 20)
make("UIStroke", { Color = GOOD, Thickness = 1.5 }, pill)
escalar(pill)
local moneyLabel = text(pill, "$ ...", 20, GOOD, Enum.Font.GothamBlack, {
	Name = "Dinheiro",
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
})

local menuBtn = make("TextButton", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.45, 0),
	Size = UDim2.fromOffset(110, 56),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.15,
	Text = "MENU",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
}, gui)
round(menuBtn, 14)
escalar(menuBtn)
make("UIStroke", { Color = ACCENT, Thickness = 1.5, Transparency = 0.3 }, menuBtn)

-- ===== Painel principal =====
local modal = make("Frame", {
	Name = "Loja",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.94, 0.86),
	BackgroundColor3 = PANEL,
	Visible = false,
}, gui)
round(modal, 18)
make("UIStroke", { Color = ACCENT, Thickness = 2 }, modal)
make("UISizeConstraint", { MaxSize = Vector2.new(720, 520) }, modal)
escalar(modal)

local closeBtn = make("TextButton", {
	Name = "Fechar",
	Selectable = true,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(52, 52),
	BackgroundColor3 = Color3.fromRGB(60, 30, 40),
	Text = "X",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBlack,
	TextSize = 22,
}, modal)
round(closeBtn, 12)

local tabsFrame = make("Frame", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.new(1, -74, 0, 52),
	BackgroundTransparency = 1,
}, modal)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, tabsFrame)

local toast = text(modal, "", 16, Color3.new(1, 1, 1), nil, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -6),
	Size = UDim2.new(1, -28, 0, 24),
})

local content = make("ScrollingFrame", {
	Name = "Lista",
	Position = UDim2.fromOffset(10, 72),
	Size = UDim2.new(1, -20, 1, -106),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, modal)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, content)

local tabButtons: { [string]: TextButton } = {}
local render

local function say(msg: string, ok: boolean)
	toast.Text = msg
	toast.TextColor3 = ok and GOOD or BAD
end

local function act(...: any)
	local ok, msg = shopAction:InvokeServer(...)
	say(msg or "", ok)
end

local function tabButton(id: string, label: string, order: number)
	local b = make("TextButton", {
		Name = "Aba_" .. id,
		Selectable = true,
		LayoutOrder = order,
		Size = UDim2.new(0.33, -4, 1, 0),
		BackgroundColor3 = CARD,
		Text = label,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
	}, tabsFrame)
	round(b, 12)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, b)
	b.Activated:Connect(function()
		tab = id
		toast.Text = ""
		render()
	end)
	tabButtons[id] = b
end
tabButton("garage", "GARAGEM", 1)
tabButton("dealer", "LOJA", 2)
tabButton("paint", "PINTURA", 3)

local function row(order: number, height: number)
	local f = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, height),
		BackgroundColor3 = CARD,
	}, content)
	round(f, 14)
	return f
end

local function actionButton(parent: Instance, name: string, label: string, color: Color3, enabled: boolean, onClick: () -> ())
	local b = make("TextButton", {
		Name = name,
		Selectable = enabled, -- o controle só para nos botões que fazem algo
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 50),
		BackgroundColor3 = enabled and color or Color3.fromRGB(70, 74, 86),
		Text = label,
		TextColor3 = enabled and Color3.fromRGB(10, 14, 22) or Color3.fromRGB(170, 175, 190),
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		AutoButtonColor = enabled,
	}, parent)
	round(b, 12)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, b)
	if enabled then
		b.Activated:Connect(onClick)
	end
end

local function carRow(order: number, def: any)
	local r = row(order, 76)
	text(r, def.name, 20, Color3.new(1, 1, 1), nil, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -150, 0, 26) })
	text(r, ("Vel. máx %d km/h"):format(def.topSpeed), 15, Color3.fromRGB(170, 180, 200), Enum.Font.Gotham, { Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -150, 0, 22) })
	local preco = def.vip and "Edição VIP" or (def.price == 0 and "Grátis" or ("$ " .. money(def.price)))
	text(r, preco, 15, def.vip and Color3.fromRGB(255, 200, 70) or GOOD, nil, { Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -150, 0, 20) })
	return r
end

local function renderGarage()
	local order = 0
	for _, def in CarCatalog.todos do
		if state.owned[def.id] then
			order += 1
			local r = carRow(order, def)
			local isSel = state.selected == def.id
			actionButton(r, "Acao_" .. def.id, isSel and "EM USO" or "USAR", ACCENT, not isSel, function()
				act("Select", def.id)
			end)
		end
	end
end

local function renderDealer()
	local order = 0
	for _, def in CarCatalog.list do
		order += 1
		local r = carRow(order, def)
		if state.owned[def.id] then
			actionButton(r, "Acao_" .. def.id, "TEM", GOOD, false, function() end)
		else
			local can = state.money >= def.price
			actionButton(r, "Acao_" .. def.id, can and "COMPRAR" or "FALTA $", GOOD, can, function()
				act("Buy", def.id)
			end)
		end
	end
	-- as Edições VIP não se compram com $: ficam na Vitrine VIP do Encontro
	local info = row(order + 1, 56)
	text(info, "Edições VIP: na Vitrine VIP do Encontro, com Robux.", 15, Color3.fromRGB(255, 200, 70), nil, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0) })
end

local function renderPaint()
	if not paintCar or not state.owned[paintCar] then
		paintCar = state.selected
	end
	local def = CarCatalog.byId[paintCar :: string]
	local head = row(1, 56)
	text(head, "Carro: " .. def.name .. "  ·  $ " .. money(Palette.PRICE) .. " por peça", 16, Color3.new(1, 1, 1), nil, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -150, 1, 0) })
	local nextBtn = make("TextButton", {
		Name = "Trocar",
		Selectable = true,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 40),
		BackgroundColor3 = ACCENT,
		Text = "TROCAR",
		TextColor3 = Color3.fromRGB(10, 14, 22),
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
	}, head)
	round(nextBtn, 10)
	nextBtn.Activated:Connect(function()
		local ids = {}
		for _, d in CarCatalog.todos do
			if state.owned[d.id] then
				table.insert(ids, d.id)
			end
		end
		local i = table.find(ids, paintCar :: string) or 0
		paintCar = ids[i % #ids + 1]
		render()
	end)

	local labels = { body = "Carroceria", stripe = "Faixas", rim = "Rodas" }
	local current = state.custom[paintCar :: string] or {}
	for i, slot in CarPaint.slots(def) do
		local r = row(1 + i, 120)
		text(r, labels[slot], 18, Color3.new(1, 1, 1), nil, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 24) })
		local grid = make("Frame", { Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 1, -40), BackgroundTransparency = 1 }, r)
		local amostra = Controles.LOJA.AMOSTRA -- alvo de toque de pelo menos 44 x 44
		make("UIGridLayout", { CellSize = UDim2.fromOffset(amostra.X, amostra.Y), CellPadding = UDim2.fromOffset(6, 6) }, grid)
		for ci, c in Palette.colors do
			local sw = make("TextButton", {
				Name = "Cor_" .. slot .. "_" .. ci,
				Selectable = true,
				BackgroundColor3 = c.color,
				Text = current[slot] == ci and "✓" or "",
				TextColor3 = Color3.new(0, 0, 0),
				TextSize = 20,
				Font = Enum.Font.GothamBlack,
			}, grid)
			round(sw, 8)
			if current[slot] == ci then
				make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, sw)
			end
			sw.Activated:Connect(function()
				act("Paint", paintCar, slot, ci)
			end)
		end
	end
end

-- ===== Controle (gamepad) =====
local function comControle(): boolean
	return Controles.ehControle(UserInputService:GetLastInputType())
end

-- o botão selecionado pelo controle está nesta loja
local function selecionadoAqui(): GuiObject?
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(modal) then
		return sel
	end
	return nil
end

local function selecionarPrimeiro()
	local b = modal:FindFirstChild("Aba_" .. tab, true) or tabButtons.garage
	GuiService.SelectedObject = b
end

function render()
	-- refazer a loja destrói os botões: a seleção do controle volta para o botão de mesmo nome
	local sel = selecionadoAqui()
	local nomeSel = sel and sel.Name
	for id, b in tabButtons do
		b.BackgroundColor3 = id == tab and ACCENT or CARD
		b.TextColor3 = id == tab and Color3.fromRGB(10, 14, 22) or Color3.new(1, 1, 1)
	end
	for _, c in content:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if not state then
		return
	end
	moneyLabel.Text = "$ " .. money(state.money)
	if tab == "garage" then
		renderGarage()
	elseif tab == "dealer" then
		renderDealer()
	else
		renderPaint()
	end
	if nomeSel and (not sel or sel.Parent == nil or not sel:IsDescendantOf(modal)) then
		local novo = modal:FindFirstChild(nomeSel, true)
		if novo and novo:IsA("GuiButton") and novo.Selectable then
			GuiService.SelectedObject = novo
		else
			selecionarPrimeiro()
		end
	end
end

-- quantos carros da concessionária dá para comprar agora (a loja aberta só é refeita quando isto muda)
local function compraveis(): number
	local n = 0
	if state then
		for _, def in CarCatalog.list do
			if not state.owned[def.id] and type(def.price) == "number" and state.money >= def.price then
				n += 1
			end
		end
	end
	return n
end

local function fechar()
	modal.Visible = false
	ContextActionService:UnbindAction(FECHAR)
	if selecionadoAqui() then
		GuiService.SelectedObject = nil
	end
end

-- Pede os dados ao servidor (GetData), com novas tentativas se a rede falhar ou ainda não houver dados.
-- Story: BUGS-AUDITORIA: o MENU aberto antes disto não quebra a loja.
local buscando = false
local function buscarDados()
	if buscando then
		return
	end
	buscando = true
	for tentativa = 1, 5 do
		local ok, r = pcall(function()
			return getData:InvokeServer()
		end)
		if state then
			break -- chegou antes pelo DataSync
		end
		if ok and type(r) == "table" then
			state = r
			moneyLabel.Text = "$ " .. money(r.money)
			if modal.Visible then
				toast.Text = ""
				render()
			end
			break
		end
		task.wait(tentativa)
	end
	buscando = false
end

local function abrir()
	modal.Visible = true
	toast.Text = ""
	if state then
		render()
	else
		toast.Text = "Carregando..." -- os dados ainda não chegaram: a loja aparece quando chegarem
		task.spawn(buscarDados)
	end
	-- B do controle fecha (acima do B do DRIFT enquanto a loja está aberta)
	ContextActionService:BindActionAtPriority(FECHAR, function(_, estado: Enum.UserInputState)
		if estado == Enum.UserInputState.Begin then
			fechar()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.ButtonB)
	if comControle() then
		selecionarPrimeiro()
	end
end

dataSync.OnClientEvent:Connect(function(snap)
	state = snap
	if modal.Visible then
		toast.Text = ""
		render()
	else
		moneyLabel.Text = "$ " .. money(snap.money)
	end
end)

-- só o dinheiro mudou (ganho dirigindo): o rótulo; a loja aberta só é refeita na concessionária, se mudar o que dá
-- para comprar
player:GetAttributeChangedSignal(ATRIBUTO_DINHEIRO):Connect(function()
	local v = player:GetAttribute(ATRIBUTO_DINHEIRO)
	if type(v) ~= "number" then
		return
	end
	moneyLabel.Text = "$ " .. money(v)
	if state then
		local antes = compraveis()
		state.money = v
		if modal.Visible and tab == "dealer" and compraveis() ~= antes then
			render()
		end
	end
end)

menuBtn.Activated:Connect(function()
	if modal.Visible then
		fechar()
	else
		abrir()
	end
end)
closeBtn.Activated:Connect(fechar)

buscarDados()
