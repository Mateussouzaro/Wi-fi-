-- HUD de direção pensada para celular: velocímetro no centro-inferior (longe do joystick e do botão de pulo),
-- botões grandes à direita para chamar, virar e guardar o carro e os recados do servidor no topo (Aviso).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("CarAction") :: RemoteEvent

local ACCENT = Color3.fromRGB(0, 220, 255)
local PANEL = Color3.fromRGB(14, 18, 28)

local gui = Instance.new("ScreenGui")
gui.Name = "DriveHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function button(parent: Instance, text: string, order: number, onClick: () -> ())
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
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
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -12, 0.45, 0)
panel.Size = UDim2.fromOffset(150, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundTransparency = 1
panel.Parent = gui
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel

button(panel, "CHAMAR CARRO", 1, function()
	remote:FireServer("Spawn")
end)
button(panel, "VIRAR CARRO", 2, function()
	remote:FireServer("Flip")
end)
button(panel, "GUARDAR", 3, function()
	remote:FireServer("Remove")
end)

-- Velocímetro
local speedo = Instance.new("Frame")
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

local num = Instance.new("TextLabel")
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

local function refresh()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local inCar = hum ~= nil and hum.SeatPart ~= nil and hum.SeatPart:IsA("VehicleSeat")
	speedo.Visible = inCar
	num.Text = tostring(player:GetAttribute("CarSpeed") or 0)
end

player:GetAttributeChangedSignal("CarSpeed"):Connect(refresh)
game:GetService("RunService").Heartbeat:Connect(function()
	-- cobre entrar/sair do carro sem depender de eventos do personagem
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local inCar = hum ~= nil and hum.SeatPart ~= nil and hum.SeatPart:IsA("VehicleSeat")
	if speedo.Visible ~= inCar then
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
