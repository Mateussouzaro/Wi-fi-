-- MAGIC ERA — Cavaleiros do Grimório: client (StarterPlayerScripts).
-- Phase 1: the loading screen while the world is built.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local plr = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Carregando"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = plr:WaitForChild("PlayerGui")
local bg = Instance.new("Frame")
bg.Size = UDim2.new(1, 0, 1, 0)
bg.BackgroundColor3 = Color3.fromRGB(14, 10, 22)
bg.BorderSizePixel = 0
bg.Parent = gui
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new(Color3.fromRGB(40, 20, 60), Color3.fromRGB(8, 6, 14))
grad.Rotation = 90
grad.Parent = bg
local function label(text, size, pos, col, font)
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = font or Enum.Font.Fantasy
	t.TextColor3 = col
	t.TextStrokeTransparency = 0.4
	t.Parent = bg
	return t
end
local title = label("MAGIC ERA", UDim2.new(0.8, 0, 0.16, 0), UDim2.new(0.1, 0, 0.26, 0), Color3.fromRGB(255, 220, 140))
local sub = label("Cavaleiros do Grimório", UDim2.new(0.6, 0, 0.07, 0), UDim2.new(0.2, 0, 0.43, 0), Color3.fromRGB(220, 200, 255))
local back = Instance.new("Frame")
back.Size = UDim2.new(0.5, 0, 0, 14)
back.Position = UDim2.new(0.25, 0, 0.62, 0)
back.BackgroundColor3 = Color3.fromRGB(40, 30, 60)
back.BorderSizePixel = 0
back.Parent = bg
local c1 = Instance.new("UICorner")
c1.CornerRadius = UDim.new(0, 7)
c1.Parent = back
local fill = Instance.new("Frame")
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(255, 200, 90)
fill.BorderSizePixel = 0
fill.Parent = back
local c2 = Instance.new("UICorner")
c2.CornerRadius = UDim.new(0, 7)
c2.Parent = fill
local status = label("Erguendo o reino...", UDim2.new(0.5, 0, 0.05, 0), UDim2.new(0.25, 0, 0.66, 0), Color3.fromRGB(230, 230, 240), Enum.Font.GothamBold)
local _ = title
local _2 = sub

local frases = { "Erguendo o reino...", "Plantando a floresta...", "Enchendo o rio...", "Acendendo as tochas da vila...", "Abrindo os grimórios..." }
local n = 0
local function refresh()
	local f = workspace:GetAttribute("MundoProgresso") or 0
	fill.Size = UDim2.new(math.clamp(f, 0, 1), 0, 1, 0)
	n = n + 1
	status.Text = frases[(math.floor(f * 10) % #frases) + 1] .. "  " .. math.floor(f * 100) .. "%"
	if workspace:GetAttribute("MundoPronto") then
		status.Text = "Bem-vindo, cavaleiro!"
		TweenService:Create(bg, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play()
		for _, d in ipairs(bg:GetDescendants()) do
			if d:IsA("TextLabel") then TweenService:Create(d, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end
			if d:IsA("Frame") then TweenService:Create(d, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play() end
		end
		task.delay(1.1, function() gui.Enabled = false end)
		return true
	end
end
refresh()
workspace:GetAttributeChangedSignal("MundoProgresso"):Connect(refresh)
workspace:GetAttributeChangedSignal("MundoPronto"):Connect(refresh)
