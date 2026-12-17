-- HUD de direção pensada para celular: velocímetro no centro-inferior (longe do joystick e do botão de pulo),
-- botões grandes à direita para chamar, virar e guardar o carro e os recados do servidor no topo (Aviso).
-- Enquanto os botões de dirigir do DriveController estão na tela (atributo Controles.ATRIBUTO), o painel vira uma
-- fileira em cima, à direita (Controles.HUD); o SAIR pequeno dela fica escondido: quem sai é o ENTRAR/SAIR grande.
-- ENTRAR/SAIR (Controles.ENTRAR, Story: BOTAO-ENTRAR): a pé perto do próprio carro, ENTRAR (toque, E ou X pede
-- "Enter" ao servidor); sentado nele, SAIR (pula, como o SAIR de antes); no resto some.
-- Controle (gamepad), só dirigindo: X = CHAMAR, Y = VIRAR, ↓ = GUARDAR (as mesmas funções dos botões; B = DRIFT no
-- DriveController, A = pulo do Roblox, sai do carro) e, com o controle como última entrada, as dicas dos botões
-- embaixo, acima do velocímetro (Controles.DICAS). Na TV (ten-foot) tudo fica Controles.TV.ESCALA maior.
-- Atualiza a ~10 Hz (Controles.HUD.INTERVALO), não a cada quadro; entrar e sair do carro atualiza na hora.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("CarAction") :: RemoteEvent
local Controles = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Controles"))

local ACCENT = Color3.fromRGB(0, 220, 255)
local PANEL = Color3.fromRGB(14, 18, 28)

local gui = Instance.new("ScreenGui")
gui.Name = "DriveHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

-- TV: cada bloco da tela ganha um UIScale (cresce a partir do próprio ponto de âncora, dentro da área segura)
local escala = Controles.escalaTela(GuiService:IsTenFootInterface())
local function escalar(o: GuiObject)
	if escala ~= 1 then
		local u = Instance.new("UIScale")
		u.Scale = escala
		u.Parent = o
	end
end

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function button(parent: Instance, name: string, text: string, order: number, onClick: () -> ())
	local b = Instance.new("TextButton")
	b.Name = name
	b.LayoutOrder = order
	b.TextWrapped = true
	b.Size = UDim2.new(1, 0, 0, 56) -- alvo de toque ≥ 48px
	b.BackgroundColor3 = PANEL
	b.BackgroundTransparency = 0.15
	b.AutoButtonColor = true
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.Parent = parent
	corner(b, 14)
	local s = Instance.new("UIStroke")
	s.Color = ACCENT
	s.Thickness = 1.5
	s.Transparency = 0.3
	s.Parent = b
	b.Activated:Connect(onClick)
	return b
end

-- Painel de botões (direita, abaixo do meio para não cobrir o botão de pulo)
local panel = Instance.new("Frame")
panel.Name = "Painel"
panel.BackgroundTransparency = 1
panel.Parent = gui

-- o que os botões (e X, Y e ↓ do controle) fazem
local ACOES: { [string]: () -> () } = {
	Chamar = function()
		remote:FireServer("Spawn")
	end,
	Virar = function()
		remote:FireServer("Flip")
	end,
	Guardar = function()
		remote:FireServer("Remove")
	end,
	-- ENTRAR: o servidor confere dono, distância e banco livre e senta no VehicleSeat (EntrarCarro)
	Entrar = function()
		remote:FireServer("Enter")
	end,
	-- SAIR: o que o botão de pulo do Roblox fazia (ele fica escondido enquanto os botões de dirigir estão na tela)
	Sair = function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Jump = true
		end
	end,
}

local painel = {
	button(panel, "Chamar", "CHAMAR CARRO", 1, ACOES.Chamar),
	button(panel, "Virar", "VIRAR CARRO", 2, ACOES.Virar),
	button(panel, "Guardar", "GUARDAR", 3, ACOES.Guardar),
}
local sair = button(panel, "Sair", "SAIR", 4, ACOES.Sair)
sair.TextColor3 = Color3.fromRGB(255, 210, 120)
escalar(panel)

-- coluna de sempre (150 x 56, 8 entre eles) ou a fileira compacta de Controles.HUD
local compacto: boolean? = nil
local function arrumarPainel(c: boolean)
	if compacto == c then
		return
	end
	compacto = c
	local Hd = Controles.HUD
	if c then
		local n = #painel -- o SAIR pequeno fica escondido (o ENTRAR/SAIR grande faz o mesmo)
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Position = UDim2.new(1, -Hd.MARGEM, 0, Hd.TOPO)
		panel.Size = UDim2.fromOffset(n * Hd.LARGURA + (n - 1) * Hd.ESPACO, Hd.ALTURA)
		for i, b in ipairs(painel) do
			b.Position = UDim2.fromOffset((i - 1) * (Hd.LARGURA + Hd.ESPACO), 0)
			b.Size = UDim2.fromOffset(Hd.LARGURA, Hd.ALTURA)
			b.TextSize = Hd.TEXTO
		end
		sair.Visible = false
	else
		panel.AnchorPoint = Vector2.new(1, 0.5)
		panel.Position = UDim2.new(1, -12, 0.45, 0)
		panel.Size = UDim2.fromOffset(150, #painel * 56 + (#painel - 1) * 8)
		for i, b in ipairs(painel) do
			b.Position = UDim2.fromOffset(0, (i - 1) * 64)
			b.Size = UDim2.new(1, 0, 0, 56) -- alvo de toque ≥ 48px
			b.TextSize = 18
		end
		sair.Visible = false
	end
end
arrumarPainel(false)
player:GetAttributeChangedSignal(Controles.ATRIBUTO):Connect(function()
	arrumarPainel(player:GetAttribute(Controles.ATRIBUTO) == true)
end)

-- ENTRAR / SAIR grande (Controles.ENTRAR): à esquerda do DRIFT, preso no canto de baixo à direita da área segura
local En = Controles.ENTRAR
local estadoEntrar: string? = nil
local rEntrar = Controles.botaoEntrar()
local entrarBtn = button(gui, rEntrar.nome, "ENTRAR", 0, function()
	if estadoEntrar == "Entrar" then
		ACOES.Entrar()
	elseif estadoEntrar == "Sair" then
		ACOES.Sair()
	end
end)
entrarBtn.AnchorPoint = Vector2.new(1, 1)
entrarBtn.Position = UDim2.new(1, -rEntrar.x, 1, -rEntrar.y)
entrarBtn.Size = UDim2.fromOffset(rEntrar.w, rEntrar.h)
entrarBtn.TextSize = En.TEXTO
entrarBtn.Visible = false
local entrarMargem = Instance.new("UIPadding")
entrarMargem.Parent = entrarBtn
-- dica do controle (como as do HUD): o X, num círculo na cor dele, à esquerda do texto
local corDica = Color3.fromRGB(60, 140, 240)
for _, it in Controles.DICAS.itens do
	if it.letra == En.DICA then
		corDica = it.cor
	end
end
local entrarDica = Instance.new("Frame")
entrarDica.Name = "Dica"
entrarDica.AnchorPoint = Vector2.new(0, 0.5)
entrarDica.Position = UDim2.new(0, 8, 0.5, 0)
entrarDica.Size = UDim2.fromOffset(En.DICA_TAMANHO, En.DICA_TAMANHO)
entrarDica.BackgroundColor3 = corDica
entrarDica.BorderSizePixel = 0
entrarDica.Visible = false
entrarDica.Parent = entrarBtn
corner(entrarDica, En.DICA_TAMANHO / 2)
local entrarLetra = Instance.new("TextLabel")
entrarLetra.Name = "Letra"
entrarLetra.Size = UDim2.fromScale(1, 1)
entrarLetra.BackgroundTransparency = 1
entrarLetra.Text = En.DICA
entrarLetra.TextColor3 = Color3.new(1, 1, 1)
entrarLetra.Font = Enum.Font.GothamBlack
entrarLetra.TextSize = Controles.DICAS.LETRA
entrarLetra.Parent = entrarDica
escalar(entrarBtn)

-- Velocímetro
local speedo = Instance.new("Frame")
speedo.Name = "Velocimetro"
speedo.AnchorPoint = Vector2.new(0.5, 1)
speedo.Position = UDim2.new(0.5, 0, 1, -16)
speedo.Size = UDim2.fromOffset(150, 70)
speedo.BackgroundColor3 = PANEL
speedo.BackgroundTransparency = 0.2
speedo.Visible = false
speedo.Parent = gui
corner(speedo, 18)
local stroke = Instance.new("UIStroke")
stroke.Color = ACCENT
stroke.Thickness = 2
stroke.Parent = speedo

escalar(speedo)

local num = Instance.new("TextLabel")
num.Name = "Numero"
num.Size = UDim2.new(1, 0, 0.7, 0)
num.BackgroundTransparency = 1
num.Text = "0"
num.TextColor3 = Color3.new(1, 1, 1)
num.Font = Enum.Font.GothamBlack
num.TextScaled = true
num.Parent = speedo
local unit = Instance.new("TextLabel")
unit.Position = UDim2.fromScale(0, 0.68)
unit.Size = UDim2.fromScale(1, 0.28)
unit.BackgroundTransparency = 1
unit.Text = "KM/H"
unit.TextColor3 = ACCENT
unit.Font = Enum.Font.GothamBold
unit.TextScaled = true
unit.Parent = speedo

-- Dicas do controle: letra (círculo na cor do botão) e o que faz; o ↓ do D-pad é desenhado com dois traços
local Dc = Controles.DICAS
local dicas = Instance.new("Frame")
dicas.Name = "DicasControle"
dicas.AnchorPoint = Vector2.new(0.5, 1)
dicas.Position = UDim2.new(0.5, 0, 1, -(16 + 70 * escala + Dc.ACIMA)) -- acima do velocímetro (16 da borda, 70 de altura, x escala na TV)
dicas.BackgroundColor3 = PANEL
dicas.BackgroundTransparency = 0.25
dicas.Visible = false
dicas.Parent = gui
corner(dicas, (Dc.TAMANHO + 2 * Dc.MARGEM) / 2)
do
	local x = Dc.MARGEM
	for _, it in ipairs(Dc.itens) do
		local chip = Instance.new("Frame")
		chip.Name = "Dica_" .. (it.letra ~= "" and it.letra or "Baixo")
		chip.AnchorPoint = Vector2.new(0, 0.5)
		chip.Position = UDim2.new(0, x, 0.5, 0)
		chip.Size = UDim2.fromOffset(Dc.TAMANHO, Dc.TAMANHO)
		chip.BackgroundColor3 = it.cor
		chip.BorderSizePixel = 0
		chip.Parent = dicas
		corner(chip, it.seta and 6 or Dc.TAMANHO / 2)
		local claro = it.cor.R * 0.3 + it.cor.G * 0.59 + it.cor.B * 0.11 > 0.6
		if it.seta then
			-- ∨: o traço da esquerda desce para a direita (+45°), o da direita sobe para a direita (-45°)
			for _, lado in { -1, 1 } do
				local t = Instance.new("Frame")
				t.Name = "Seta"
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = UDim2.new(0.5, lado * 3, 0.5, 0)
				t.Size = UDim2.fromOffset(10, 3)
				t.Rotation = -lado * 45
				t.BackgroundColor3 = Color3.new(1, 1, 1)
				t.BorderSizePixel = 0
				t.Parent = chip
			end
		else
			local l = Instance.new("TextLabel")
			l.Name = "Letra"
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = 1
			l.Text = it.letra
			l.TextColor3 = claro and Color3.fromRGB(20, 20, 24) or Color3.new(1, 1, 1)
			l.Font = Enum.Font.GothamBlack
			l.TextSize = Dc.LETRA
			l.Parent = chip
		end
		local largura = #it.texto * Dc.LARGURA_LETRA
		local txt = Instance.new("TextLabel")
		txt.Name = "Texto"
		txt.AnchorPoint = Vector2.new(0, 0.5)
		txt.Position = UDim2.new(0, x + Dc.TAMANHO + 6, 0.5, 0)
		txt.Size = UDim2.fromOffset(largura, Dc.TAMANHO)
		txt.BackgroundTransparency = 1
		txt.Text = it.texto
		txt.TextColor3 = Color3.new(1, 1, 1)
		txt.Font = Enum.Font.GothamBold
		txt.TextSize = Dc.TEXTO
		txt.TextXAlignment = Enum.TextXAlignment.Left
		txt.Parent = dicas
		x += Dc.TAMANHO + 6 + largura + Dc.ESPACO
	end
	dicas.Size = UDim2.fromOffset(x - Dc.ESPACO + Dc.MARGEM, Dc.TAMANHO + 2 * Dc.MARGEM)
end
escalar(dicas)

-- última entrada: controle mostra as dicas; toque, teclado e mouse escondem
local mostrarDicas = Controles.ehControle(UserInputService:GetLastInputType())

-- X, Y e ↓ do controle: ligados só enquanto dirige
local porTecla: { [any]: string } = {}
local teclas = {}
for _, c in Controles.CONTROLE do
	porTecla[c.tecla] = c.acao
	table.insert(teclas, c.tecla)
end
local function noControle(_: string, estado: Enum.UserInputState, input: InputObject)
	local acao = porTecla[input.KeyCode]
	if not acao then
		return Enum.ContextActionResult.Pass
	end
	if estado == Enum.UserInputState.Begin then
		ACOES[acao]()
	end
	return Enum.ContextActionResult.Sink
end
local controleLigado = false
local function ligarControle(dirigindo: boolean)
	if dirigindo == controleLigado then
		return
	end
	controleLigado = dirigindo
	if dirigindo then
		ContextActionService:BindActionAtPriority(Controles.ACAO_CONTROLE, noControle, false, Enum.ContextActionPriority.High.Value, table.unpack(teclas))
	else
		ContextActionService:UnbindAction(Controles.ACAO_CONTROLE)
	end
end

-- E (teclado) e X (controle) entram: ligados só com o ENTRAR na tela; com um botão do Roblox (ProximityPrompt, a
-- Vitrine) na tela, E e X ficam com ele
local promptsNaTela = 0
ProximityPromptService.PromptShown:Connect(function()
	promptsNaTela += 1
end)
ProximityPromptService.PromptHidden:Connect(function()
	promptsNaTela = math.max(0, promptsNaTela - 1)
end)
local function teclaEntrar(_: string, estado: Enum.UserInputState, _input: InputObject)
	if promptsNaTela > 0 or estadoEntrar ~= "Entrar" then
		return Enum.ContextActionResult.Pass
	end
	if estado == Enum.UserInputState.Begin then
		ACOES.Entrar()
	end
	return Enum.ContextActionResult.Sink
end
local entrarLigado = false
local function ligarEntrar(ligar: boolean)
	if ligar == entrarLigado then
		return
	end
	entrarLigado = ligar
	if ligar then
		ContextActionService:BindActionAtPriority(En.ACAO, teclaEntrar, false, Enum.ContextActionPriority.High.Value, table.unpack(En.TECLAS))
	else
		ContextActionService:UnbindAction(En.ACAO)
	end
end

-- o banco do meu carro na rua (Workspace.Cars), se já chegou a este cliente
local function meuBanco(): BasePart?
	local pasta = workspace:FindFirstChild("Cars")
	for _, m in (pasta and pasta:GetChildren() or {}) do
		if m:GetAttribute("OwnerUserId") == player.UserId then
			-- o banco é o PrimaryPart (o carro de blocos chama o seu de "Chassis"), como no servidor (EntrarCarro)
			local b = m.PrimaryPart or m:FindFirstChild("DriveSeat")
			if b and b:IsA("VehicleSeat") then
				return b
			end
		end
	end
	return nil
end

local function atualizarEntrar(char: Model?, hum: Humanoid?)
	local banco = hum and hum.SeatPart
	local noMeu = banco ~= nil and banco:IsA("VehicleSeat") and banco:GetAttribute("OwnerUserId") == player.UserId
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local aPe = hum ~= nil and banco == nil and root ~= nil and hum.Health > 0
	local meu = aPe and meuBanco() or nil
	local dist = (meu and root) and (root.Position - meu.Position).Magnitude or nil
	estadoEntrar = Controles.estadoEntrar(noMeu, aPe, dist, meu ~= nil and meu.Occupant == nil)
	-- dirigindo com controle, a faixa de dicas (A Sair) fica no lugar do botão
	entrarBtn.Visible = estadoEntrar ~= nil and not (estadoEntrar == "Sair" and mostrarDicas)
	local texto = estadoEntrar == "Sair" and "SAIR" or "ENTRAR"
	if entrarBtn.Text ~= texto then
		entrarBtn.Text = texto
		entrarBtn.TextColor3 = estadoEntrar == "Sair" and Color3.fromRGB(255, 210, 120) or Color3.fromRGB(120, 230, 140)
	end
	local dica = estadoEntrar == "Entrar" and mostrarDicas
	entrarDica.Visible = dica
	entrarMargem.PaddingLeft = UDim.new(0, dica and (En.DICA_TAMANHO + 8) or 0)
	ligarEntrar(estadoEntrar == "Entrar")
end

local function refresh()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local inCar = hum ~= nil and hum.SeatPart ~= nil and hum.SeatPart:IsA("VehicleSeat")
	speedo.Visible = inCar
	local texto = tostring(player:GetAttribute("CarSpeed") or 0)
	if num.Text ~= texto then
		num.Text = texto
	end
	arrumarPainel(player:GetAttribute(Controles.ATRIBUTO) == true)
	dicas.Visible = inCar and mostrarDicas
	ligarControle(inCar)
	atualizarEntrar(char, hum)
end
refresh()

UserInputService.LastInputTypeChanged:Connect(function(tipo)
	local antes = mostrarDicas
	mostrarDicas = Controles.dicasControle(mostrarDicas, tipo)
	if mostrarDicas ~= antes then
		refresh()
	end
end)

-- entrar e sair do carro: na hora (o laço abaixo cobre o resto, inclusive um evento perdido)
local function onCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	hum:GetPropertyChangedSignal("SeatPart"):Connect(refresh)
	refresh()
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

-- um só laço, a ~10 Hz: velocímetro, painel, dicas e o controle
local acumulado = 0
RunService.Heartbeat:Connect(function(dt: number)
	local agora
	agora, acumulado = Controles.passo(acumulado, dt, Controles.HUD.INTERVALO)
	if agora then
		refresh()
	end
end)

-- Recados do servidor (ReplicatedStorage.Aviso: texto, bom): obrigado pela compra com Robux, "em breve" da Vitrine
-- VIP. Fica 4 s no topo, no meio (longe dos botões do Roblox nos cantos).
local GOOD, BAD = Color3.fromRGB(120, 230, 140), Color3.fromRGB(255, 120, 110)
local aviso = Instance.new("TextLabel")
aviso.Name = "Aviso"
aviso.AnchorPoint = Vector2.new(0.5, 0)
aviso.Position = UDim2.new(0.5, 0, 0, 10)
aviso.Size = UDim2.new(0.6, 0, 0, 52)
aviso.BackgroundColor3 = PANEL
aviso.BackgroundTransparency = 0.1
aviso.Text = ""
aviso.TextColor3 = Color3.new(1, 1, 1)
aviso.Font = Enum.Font.GothamBold
aviso.TextScaled = true
aviso.TextWrapped = true
aviso.Visible = false
aviso.Parent = gui
corner(aviso, 14)
escalar(aviso)
local avisoLimite = Instance.new("UISizeConstraint")
avisoLimite.MaxSize = Vector2.new(480, 52)
avisoLimite.Parent = aviso
local avisoMargem = Instance.new("UIPadding")
avisoMargem.PaddingLeft = UDim.new(0, 14)
avisoMargem.PaddingRight = UDim.new(0, 14)
avisoMargem.PaddingTop = UDim.new(0, 6)
avisoMargem.PaddingBottom = UDim.new(0, 6)
avisoMargem.Parent = aviso
local avisoBorda = Instance.new("UIStroke")
avisoBorda.Thickness = 2
avisoBorda.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
avisoBorda.Parent = aviso
local avisoVez = 0
task.spawn(function()
	(ReplicatedStorage:WaitForChild("Aviso") :: RemoteEvent).OnClientEvent:Connect(function(texto: any, bom: any)
		if type(texto) ~= "string" or texto == "" then
			return
		end
		avisoVez += 1
		local vez = avisoVez
		aviso.Text = texto
		avisoBorda.Color = bom and GOOD or BAD
		aviso.Visible = true
		task.delay(4, function()
			if avisoVez == vez then
				aviso.Visible = false
			end
		end)
	end)
end)
