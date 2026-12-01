-- Fazenda Amiga (em construção): the map was cleared; a field of grass, a wooden spawn platform and a sign
-- while the new game is being made.
local Lighting = game:GetService("Lighting")
local V = Vector3.new

workspace.Terrain:FillBlock(CFrame.new(0, -6, 0), V(512, 12, 512), Enum.Material.Grass)
pcall(function() workspace.Terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(104, 158, 70)) end)

local spawn = Instance.new("SpawnLocation")
spawn.Name = "Chegada"
spawn.Anchored = true
spawn.Size = V(14, 1, 14)
spawn.Position = V(0, 0.5, 0)
spawn.Material = Enum.Material.WoodPlanks
spawn.Color = Color3.fromRGB(150, 110, 70)
spawn.Duration = 0
spawn.Parent = workspace

-- the sign
local function peca(nome, tam, cf, cor, mat)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.Parent = workspace
	return p
end
local madeira = Color3.fromRGB(120, 82, 50)
for _, x in ipairs({ -7, 7 }) do peca("Poste", V(1, 10, 1), CFrame.new(x, 5, -16), madeira, Enum.Material.Wood) end
local placa = peca("Placa", V(16, 7, 0.6), CFrame.new(0, 8, -16), Color3.fromRGB(170, 120, 70), Enum.Material.WoodPlanks)
local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Back
sg.CanvasSize = Vector2.new(480, 210)
sg.Parent = placa
local function texto(t, y, h, cor)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0.05, 0, y, 0)
	l.Size = UDim2.new(0.9, 0, h, 0)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = cor
	l.TextStrokeTransparency = 0.3
	l.Parent = sg
end
texto("🌾 Fazenda Amiga", 0.06, 0.4, Color3.fromRGB(255, 240, 170))
texto("Um jogo novo está chegando! Volte em breve.", 0.52, 0.36, Color3.new(1, 1, 1))

Lighting.ClockTime = 14
Lighting.Brightness = 2.5
Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
