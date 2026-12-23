-- FACELESS: tela de carregamento (Story: FACELESS-SISTEMAS). Roda antes de tudo: preto, o logo e uma chama de texto pulsando. Sai quando o
-- cliente avisa que está pronto (atributo ClientePronto) ou depois de 40 s, para nunca prender ninguém.
local RF = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local eu = Players.LocalPlayer
local pg = eu:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset, gui.ResetOnSpawn = "Carregando", 100, true, false
local fundo = Instance.new("Frame")
fundo.Name, fundo.Size, fundo.BackgroundColor3, fundo.BorderSizePixel = "Fundo", UDim2.fromScale(1, 1), Color3.fromRGB(8, 7, 8), 0
fundo.Active = true
fundo.Parent = gui
local function texto(nome, t, y, tam, fonte, cor)
	local l = Instance.new("TextLabel")
	l.Name, l.Text, l.TextSize, l.Font, l.TextColor3 = nome, t, tam, fonte, cor
	l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size = 1, Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, y), UDim2.fromOffset(700, tam + 10)
	l.Parent = fundo
	return l
end
local nome = texto("Nome", "FACELESS", -16, 72, Enum.Font.Bodoni, Color3.fromRGB(232, 214, 178))
local pt = eu.LocaleId:lower():sub(1, 2) == "pt"
local dica = texto("Dica", pt and "Preparando o quarto…" or "Preparing your room…", 72, 18, Enum.Font.SpecialElite, Color3.fromRGB(170, 150, 118))
gui.Parent = pg
RF:RemoveDefaultLoadingScreen()

-- o logo entra no lugar do texto só depois de carregar de verdade
task.spawn(function()
	local shared = RS:WaitForChild("Shared", 20)
	local m = shared and shared:WaitForChild("Ids", 20)
	local ids = m and require(m)
	local id = ids and ids.imagens and ids.imagens.logo
	if not id then return end
	local i = Instance.new("ImageLabel")
	i.Name, i.BackgroundTransparency, i.AnchorPoint = "Logo", 1, Vector2.new(0.5, 0.5)
	i.Position, i.Size, i.ImageTransparency = UDim2.new(0.5, 0, 0.5, -20), UDim2.fromOffset(448, 140), 1
	i.Image = "rbxassetid://" .. string.format("%.0f", id)
	i.Parent = fundo
	for _ = 1, 60 do
		if i.IsLoaded or not gui.Parent then break end
		task.wait(0.1)
	end
	if i.IsLoaded and gui.Parent then
		TweenService:Create(i, TweenInfo.new(0.6), { ImageTransparency = 0 }):Play()
		TweenService:Create(nome, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
	end
end)

local pulso = TweenService:Create(dica, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextTransparency = 0.6 })
pulso:Play()
local prazo = os.clock() + 40
while not eu:GetAttribute("ClientePronto") and os.clock() < prazo do task.wait(0.1) end
pulso:Cancel()
local sai = TweenInfo.new(0.7)
for _, o in ipairs(fundo:GetChildren()) do
	if o:IsA("ImageLabel") then TweenService:Create(o, sai, { ImageTransparency = 1 }):Play() elseif o:IsA("TextLabel") then TweenService:Create(o, sai, { TextTransparency = 1 }):Play() end
end
TweenService:Create(fundo, sai, { BackgroundTransparency = 1 }):Play()
task.wait(0.8)
gui:Destroy()
