-- Roube a Idol • Estrelas Neon — client (StarterPlayerScripts).
-- HUD (money, income, collection book, rebirth, go home), toasts, the idols walking on the
-- runway (animated here from the server time) with the "Comprar" prompts, the little dance of
-- the idols on the pedestals, the steal / sell prompts of each base, the "carrying" banner with
-- a beam to your base, the light show, the rainbow idols, the neon arches and the music.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")

local plr = Players.LocalPlayer
local Idols = require(ReplicatedStorage:WaitForChild("Idols"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Comprar = Remotes:WaitForChild("Comprar")
local Renascer = Remotes:WaitForChild("Renascer")
local IrBase = Remotes:WaitForChild("IrBase")
local Aviso = Remotes:WaitForChild("Aviso")
local Melhorar = Remotes:WaitForChild("Melhorar")

local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local PINK, CYAN, GOLD = rgb(255, 80, 200), rgb(90, 220, 255), rgb(255, 210, 80)
local function now() return workspace:GetServerTimeNow() end

-- ---------------------------------------------------------------- music
local music = Instance.new("Sound")
music.Name = "MusicaIdols"
music.SoundId = "rbxassetid://1838028467"
music.Looped = true
music.Volume = 0.35
music.Parent = SoundService
pcall(function() music:Play() end)

-- sound effects (sounds that ship with the Roblox client)
local SONS = {
	compra = { "rbxasset://sounds/electronicpingshort.wav", 1.2, 0.8 },
	moedas = { "rbxasset://sounds/electronicpingshort.wav", 1.6, 0.6 },
	alarme = { "rbxasset://sounds/electronicpingshort.wav", 0.55, 1 },
	acerto = { "rbxasset://sounds/swordslash.wav", 1, 0.9 },
	renascer = { "rbxasset://sounds/electronicpingshort.wav", 0.8, 1 },
	clique = { "rbxasset://sounds/button.wav", 1, 0.6 },
}
local sfx = {}
for k, v in pairs(SONS) do
	local snd = Instance.new("Sound")
	snd.Name = "Som_" .. k
	snd.SoundId = v[1]
	snd.PlaybackSpeed = v[2]
	snd.Volume = v[3]
	snd.Parent = SoundService
	sfx[k] = snd
end
local function tocar(k)
	local snd = sfx[k]
	if not snd then return end
	pcall(function() snd:Play() end)
	if k == "alarme" then task.delay(0.35, function() pcall(function() snd:Play() end) end) end
end

-- ---------------------------------------------------------------- GUI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "HUDIdols"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = plr:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
scale.Parent = gui
local function rescale()
	local cam = workspace.CurrentCamera
	local h = cam and cam.ViewportSize.Y or 600
	scale.Scale = math.clamp(h / 520, 0.68, 1.5)
end
rescale()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = o
	return c
end
local function stroke(o, col, th)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = th or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
local function frame(parent, size, pos, col, transp)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = col or rgb(20, 14, 34)
	f.BackgroundTransparency = transp or 0.15
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function label(parent, text, size, pos, col, font)
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.RichText = true
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = col or rgb(255, 255, 255)
	t.TextStrokeTransparency = 0.5
	t.Parent = parent
	return t
end
local function button(parent, text, size, pos, col)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = col
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = text
	b.TextScaled = true
	b.RichText = true
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = rgb(255, 255, 255)
	b.TextStrokeTransparency = 0.4
	b.Parent = parent
	corner(b, 12)
	b.MouseButton1Click:Connect(function() tocar("clique") end)
	return b
end
local function gradient(o, c0, c1, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c0, c1)
	g.Rotation = rot or 90
	g.Parent = o
	return g
end

-- ---------------------------------------------------------------- money panel (top left)
local moneyPanel = frame(gui, UDim2.new(0, 230, 0, 70), UDim2.new(0, 10, 0, 6), rgb(26, 16, 44), 0.1)
corner(moneyPanel, 16)
stroke(moneyPanel, PINK, 2)
gradient(moneyPanel, rgb(60, 20, 90), rgb(20, 12, 40))
local moneyText = label(moneyPanel, "$0", UDim2.new(1, -16, 0, 38), UDim2.new(0, 8, 0, 4), rgb(120, 255, 160))
moneyText.TextXAlignment = Enum.TextXAlignment.Left
local incomeText = label(moneyPanel, "+$0/s", UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 42), rgb(255, 220, 120), Enum.Font.GothamBold)
incomeText.TextXAlignment = Enum.TextXAlignment.Left

-- ---------------------------------------------------------------- side buttons (left, under the money)
local side = frame(gui, UDim2.new(0, 64, 0, 270), UDim2.new(0, 10, 0, 84), rgb(0, 0, 0), 1)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = side
local function sideButton(emoji, text, col)
	local b = button(side, '<font size="28">' .. emoji .. '</font>\n<font size="12">' .. text .. "</font>", UDim2.new(0, 62, 0, 62), UDim2.new(), col)
	b.TextScaled = false
	b.TextSize = 13
	b.TextWrapped = true
	stroke(b, rgb(255, 255, 255), 1.5)
	return b
end
local bookBtn = sideButton("📖", "Coleção", rgb(150, 60, 220))
local rebirthBtn = sideButton("🔁", "Renascer", rgb(230, 70, 150))
local speedBtn = sideButton("⚡", "Velocidade", rgb(240, 160, 30))
local homeBtn = sideButton("🏠", "Base", rgb(40, 150, 220))

-- ---------------------------------------------------------------- toasts (top centre)
local toastBox = frame(gui, UDim2.new(0, 440, 0, 130), UDim2.new(0.5, -220, 0, 48), rgb(0, 0, 0), 1)
local tl = Instance.new("UIListLayout")
tl.Padding = UDim.new(0, 4)
tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Parent = toastBox
local toastN = 0
local function toast(msg, col)
	toastN = toastN + 1
	local kids = {}
	for _, c in ipairs(toastBox:GetChildren()) do if c:IsA("Frame") then table.insert(kids, c) end end
	if #kids >= 3 then
		table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		kids[1]:Destroy()
	end
	local f = frame(toastBox, UDim2.new(1, 0, 0, 38), UDim2.new(), rgb(20, 12, 36), 0.15)
	f.LayoutOrder = toastN
	corner(f, 10)
	stroke(f, col or PINK, 2)
	local t = label(f, msg, UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), col or rgb(255, 255, 255), Enum.Font.GothamBold)
	t.TextStrokeTransparency = 0.3
	task.delay(4, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.45)
			f:Destroy()
		end
	end)
end
Aviso.OnClientEvent:Connect(function(msg, col, som)
	toast(tostring(msg), typeof(col) == "Color3" and col or nil)
	if type(som) == "string" then tocar(som) end
end)

-- ---------------------------------------------------------------- banners: carrying (bottom), light show (top)
local carryBanner = frame(gui, UDim2.new(0, 380, 0, 46), UDim2.new(0.5, -190, 1, -150), rgb(80, 10, 50), 0.05)
corner(carryBanner, 14)
stroke(carryBanner, GOLD, 3)
local carryText = label(carryBanner, "", UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), GOLD)
carryBanner.Visible = false
local showBanner = frame(gui, UDim2.new(0, 330, 0, 38), UDim2.new(0.5, -165, 0, 6), rgb(60, 10, 80), 0.05)
corner(showBanner, 12)
local showStroke = stroke(showBanner, PINK, 3)
local showText = label(showBanner, "", UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), rgb(255, 255, 255))
showBanner.Visible = false

-- ---------------------------------------------------------------- modal windows
local function modal(title, w, h)
	local m = frame(gui, UDim2.new(0, w, 0, h), UDim2.new(0.5, -w / 2, 0.5, -h / 2), rgb(22, 14, 40), 0.03)
	m.Visible = false
	m.ZIndex = 5
	corner(m, 18)
	stroke(m, PINK, 3)
	gradient(m, rgb(50, 20, 80), rgb(16, 10, 30))
	local t = label(m, title, UDim2.new(1, -80, 0, 38), UDim2.new(0, 16, 0, 8), rgb(255, 255, 255))
	t.TextXAlignment = Enum.TextXAlignment.Left
	local x = button(m, "✖", UDim2.new(0, 40, 0, 40), UDim2.new(1, -50, 0, 8), rgb(220, 50, 80))
	x.MouseButton1Click:Connect(function() m.Visible = false end)
	return m, t
end

-- the collection book: one card per idol with a 3D picture
local book, bookTitle = modal("📖 Coleção de Idols", 640, 330)
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -20, 1, -60)
scroll.Position = UDim2.new(0, 10, 0, 52)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 8
scroll.ScrollBarImageColor3 = PINK
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = book
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 112, 0, 150)
grid.CellPadding = UDim2.new(0, 8, 0, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = scroll
local cards = {}
local function buildBook()
	if next(cards) then return end
	for i, d in ipairs(Idols.LISTA) do
		local r = Idols.RARIDADE[d.rar]
		local c = frame(scroll, UDim2.new(), UDim2.new(), rgb(30, 22, 50), 0)
		c.LayoutOrder = i
		corner(c, 12)
		local st = stroke(c, r.texto, 2)
		local vp = Instance.new("ViewportFrame")
		vp.Size = UDim2.new(1, -8, 0, 92)
		vp.Position = UDim2.new(0, 4, 0, 4)
		vp.BackgroundColor3 = r.cor:Lerp(rgb(10, 6, 20), 0.75)
		vp.BorderSizePixel = 0
		vp.Ambient = rgb(170, 160, 190)
		vp.LightColor = rgb(255, 255, 255)
		vp.LightDirection = V(-0.6, -1, 0.8)
		vp.Parent = c
		corner(vp, 10)
		local model = Idols.construir(d.id, "", { semEfeitos = true })
		if model then model.Parent = vp end
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt(V(2.8, 6.2, -13), V(0, 4.6, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
		local name = label(c, d.nome, UDim2.new(1, -8, 0, 20), UDim2.new(0, 4, 0, 98), rgb(255, 255, 255), Enum.Font.GothamBold)
		local info = label(c, d.rar .. " • " .. Idols.formatar(d.renda) .. "/s", UDim2.new(1, -8, 0, 16), UDim2.new(0, 4, 0, 120), r.texto, Enum.Font.GothamBold)
		cards[d.id] = { vp = vp, name = name, info = info, stroke = st, d = d }
	end
end
local function refreshBook()
	buildBook()
	local have = {}
	for id in string.gmatch(plr:GetAttribute("Colecao") or "", "[^,]+") do have[id] = true end
	local n = 0
	for id, c in pairs(cards) do
		if have[id] then
			n = n + 1
			c.vp.ImageColor3 = rgb(255, 255, 255)
			c.name.Text = c.d.nome
		else
			c.vp.ImageColor3 = rgb(0, 0, 0)
			c.name.Text = "???"
		end
	end
	bookTitle.Text = "📖 Coleção de Idols  " .. n .. "/" .. #Idols.LISTA
end

-- rebirth window
local reb, _ = modal("🔁 Renascer", 420, 250)
local rebInfo = label(reb, "", UDim2.new(1, -32, 0, 70), UDim2.new(0, 16, 0, 50), rgb(255, 255, 255), Enum.Font.GothamBold)
local barBack = frame(reb, UDim2.new(1, -32, 0, 22), UDim2.new(0, 16, 0, 128), rgb(10, 6, 20), 0)
corner(barBack, 11)
local bar = frame(barBack, UDim2.new(0, 0, 1, 0), UDim2.new(), rgb(120, 255, 160), 0)
corner(bar, 11)
local barText = label(barBack, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.GothamBold)
local rebGo = button(reb, "🔁 RENASCER", UDim2.new(0, 220, 0, 52), UDim2.new(0.5, -110, 1, -66), rgb(230, 70, 150))
local function refreshRebirth()
	local r = plr:GetAttribute("Renascer") or 0
	local cost = Idols.custoRenascer(r)
	local money = plr:GetAttribute("Dinheiro") or 0
	rebInfo.Text = "Renda atual: <font color=\"#ffd84f\">" .. string.format("%.1f", 1 + 0.5 * r) .. "x</font>  →  depois: <font color=\"#78ffa0\">" .. string.format("%.1f", 1 + 0.5 * (r + 1)) .. "x</font>\nVocê perde o dinheiro e as idols da base, mas a coleção fica!"
	bar.Size = UDim2.new(math.clamp(money / cost, 0, 1), 0, 1, 0)
	barText.Text = Idols.formatar(money) .. " / " .. Idols.formatar(cost)
	rebGo.BackgroundColor3 = money >= cost and rgb(230, 70, 150) or rgb(90, 80, 100)
end
rebGo.MouseButton1Click:Connect(function()
	local ok, why = Renascer:InvokeServer()
	if ok then reb.Visible = false
	elseif why == "dinheiro" then toast("💰 Ainda falta dinheiro para renascer", rgb(255, 120, 120)) end
	refreshRebirth()
end)

-- speed shop window
local shop, _ = modal("⚡ Velocidade", 420, 230)
local shopInfo = label(shop, "", UDim2.new(1, -32, 0, 80), UDim2.new(0, 16, 0, 50), rgb(255, 255, 255), Enum.Font.GothamBold)
local shopGo = button(shop, "", UDim2.new(0, 260, 0, 52), UDim2.new(0.5, -130, 1, -66), rgb(240, 160, 30))
local function refreshShop()
	local lvl = plr:GetAttribute("Velocidade") or 0
	local money = plr:GetAttribute("Dinheiro") or 0
	if lvl >= Idols.VEL_MAX then
		shopInfo.Text = "Velocidade MÁXIMA! 🏃💨\nAndando: " .. Idols.velocidade(lvl) .. "  •  Carregando idol: " .. Idols.velocidadeCarregando(lvl)
		shopGo.Text = "✅ NO MÁXIMO"
		shopGo.BackgroundColor3 = rgb(90, 80, 100)
		return
	end
	local cost = Idols.custoVelocidade(lvl)
	shopInfo.Text = "Nível " .. lvl .. "/" .. Idols.VEL_MAX .. "\nAndando: " .. Idols.velocidade(lvl) .. " → <font color=\"#78ffa0\">" .. Idols.velocidade(lvl + 1) .. "</font>   Carregando: " .. Idols.velocidadeCarregando(lvl) .. " → <font color=\"#78ffa0\">" .. Idols.velocidadeCarregando(lvl + 1) .. "</font>"
	shopGo.Text = "⚡ COMPRAR " .. Idols.formatar(cost)
	shopGo.BackgroundColor3 = money >= cost and rgb(240, 160, 30) or rgb(90, 80, 100)
end
shopGo.MouseButton1Click:Connect(function()
	local ok, why = Melhorar:InvokeServer()
	if not ok and why == "dinheiro" then toast("💰 Ainda falta dinheiro para a velocidade", rgb(255, 120, 120)) end
	refreshShop()
end)
speedBtn.MouseButton1Click:Connect(function()
	book.Visible = false
	reb.Visible = false
	shop.Visible = not shop.Visible
	if shop.Visible then refreshShop() end
end)
plr:GetAttributeChangedSignal("Velocidade"):Connect(function() if shop.Visible then refreshShop() end end)

bookBtn.MouseButton1Click:Connect(function()
	shop.Visible = false
	reb.Visible = false
	book.Visible = not book.Visible
	if book.Visible then refreshBook() end
end)
rebirthBtn.MouseButton1Click:Connect(function()
	book.Visible = false
	shop.Visible = false
	reb.Visible = not reb.Visible
	if reb.Visible then refreshRebirth() end
end)
homeBtn.MouseButton1Click:Connect(function()
	if plr:GetAttribute("Carregando") then toast("🏃 Corra! Não dá para teleportar carregando uma idol", rgb(255, 200, 120)) return end
	IrBase:FireServer()
end)

-- money / income text
local shownMoney = 0
local function refreshMoney()
	incomeText.Text = "+" .. Idols.formatar(plr:GetAttribute("Renda") or 0) .. "/s   🔁 " .. string.format("%.1f", 1 + 0.5 * (plr:GetAttribute("Renascer") or 0)) .. "x"
	if reb.Visible then refreshRebirth() end
	if book.Visible then refreshBook() end
end
plr:GetAttributeChangedSignal("Renda"):Connect(refreshMoney)
plr:GetAttributeChangedSignal("Renascer"):Connect(refreshMoney)
plr:GetAttributeChangedSignal("Colecao"):Connect(refreshMoney)
plr:GetAttributeChangedSignal("Dinheiro"):Connect(function()
	if reb.Visible then refreshRebirth() end
	if shop.Visible then refreshShop() end
end)
refreshMoney()

-- ---------------------------------------------------------------- my base: marker + beam when carrying
local function myBase()
	local i = plr:GetAttribute("Base")
	local mapa = workspace:FindFirstChild("Mapa")
	return i and mapa and mapa:FindFirstChild("Base" .. i)
end
local marker = Instance.new("BillboardGui")
marker.Name = "MinhaBase"
marker.Size = UDim2.new(0, 150, 0, 46)
marker.StudsOffset = V(0, 16, 0)
marker.AlwaysOnTop = true
marker.LightInfluence = 0
marker.Parent = gui
local markerText = label(marker, "🏠 SUA BASE", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255))
markerText.TextStrokeTransparency = 0
local beamAtt1 = nil
local beam = nil
local function setupMarker()
	local b = myBase()
	local laser = b and b:FindFirstChild("Laser")
	marker.Adornee = laser
	marker.Enabled = laser ~= nil
	if laser and not beamAtt1 then
		beamAtt1 = Instance.new("Attachment")
		beamAtt1.Name = "DestinoBase"
		beamAtt1.Parent = workspace.Terrain
	end
	if laser and beamAtt1 then beamAtt1.WorldPosition = (laser.CFrame * CFrame.new(-6, -3, 0)).Position end
end
plr:GetAttributeChangedSignal("Base"):Connect(setupMarker)
task.spawn(function()
	for _ = 1, 40 do
		if myBase() then break end
		task.wait(0.5)
	end
	setupMarker()
end)

local carryStart = 0
local function refreshCarry()
	local id = plr:GetAttribute("Carregando")
	carryBanner.Visible = id ~= nil
	if id then
		carryStart = os.clock()
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and beamAtt1 then
			local a0 = hrp:FindFirstChild("BeamOrigem") or Instance.new("Attachment")
			a0.Name = "BeamOrigem"
			a0.Parent = hrp
			if beam then beam:Destroy() end
			beam = Instance.new("Beam")
			beam.Attachment0 = a0
			beam.Attachment1 = beamAtt1
			beam.FaceCamera = true
			beam.Width0 = 1.4
			beam.Width1 = 1.4
			beam.LightEmission = 1
			beam.Segments = 12
			beam.Color = ColorSequence.new(GOLD, PINK)
			beam.Transparency = NumberSequence.new(0.25)
			beam.Parent = hrp
		end
	elseif beam then
		beam:Destroy()
		beam = nil
	end
end
plr:GetAttributeChangedSignal("Carregando"):Connect(refreshCarry)

-- ---------------------------------------------------------------- prompts of the bases (sell for the owner, steal for the others)
local basePrompts = {}
local function updatePrompt(p)
	local m = p.Parent and p.Parent.Parent
	local baseIdx = m and m:GetAttribute("Base")
	local mine = baseIdx ~= nil and baseIdx == plr:GetAttribute("Base")
	if p.Name == "Vender" then
		p.Enabled = mine
	elseif p.Name == "Roubar" then
		p.Enabled = (not mine) and plr:GetAttribute("Carregando") == nil
	end
end
local function trackPrompt(p)
	if p:IsA("ProximityPrompt") and (p.Name == "Vender" or p.Name == "Roubar") then
		basePrompts[p] = true
		updatePrompt(p)
		p.AncestryChanged:Connect(function() if not p:IsDescendantOf(workspace) then basePrompts[p] = nil end end)
	end
end
local mapa = workspace:WaitForChild("Mapa")
for _, d in ipairs(mapa:GetDescendants()) do trackPrompt(d) end
mapa.DescendantAdded:Connect(trackPrompt)
local function updateAllPrompts() for p in pairs(basePrompts) do updatePrompt(p) end end
plr:GetAttributeChangedSignal("Base"):Connect(updateAllPrompts)
plr:GetAttributeChangedSignal("Carregando"):Connect(updateAllPrompts)

-- ---------------------------------------------------------------- the runway: walking idols + "Comprar"
local passarela = workspace:WaitForChild("Passarela")
local walkers = {}
local function addWalker(m)
	if not m:IsA("Model") then return end
	local root = m.PrimaryPart or m:WaitForChild("Raiz", 5)
	if not root or not m:GetAttribute("T0") then return end
	local id = m:GetAttribute("Idol")
	local d = id and Idols.POR_ID[id]
	local p = Instance.new("ProximityPrompt")
	p.Name = "Comprar"
	p.ActionText = "Comprar " .. Idols.formatar(m:GetAttribute("Preco") or 0)
	p.ObjectText = d and d.nome or "Idol"
	p.HoldDuration = 0.4
	p.MaxActivationDistance = 13
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.Parent = root
	p.Triggered:Connect(function()
		if (plr:GetAttribute("Dinheiro") or 0) < (m:GetAttribute("Preco") or 0) then
			toast("💰 Falta dinheiro para " .. (d and d.nome or "essa idol"), rgb(255, 120, 120))
			return
		end
		Comprar:FireServer(m.Name)
	end)
	walkers[m] = { prompt = p, phase = math.random() * 6 }
end
for _, m in ipairs(passarela:GetChildren()) do task.spawn(addWalker, m) end
passarela.ChildAdded:Connect(addWalker)
passarela.ChildRemoved:Connect(function(m)
	local w = walkers[m]
	if w then
		walkers[m] = nil
		if w.prompt then w.prompt:Destroy() end
	end
end)

-- bought idols walking from the runway to their base
local indoFolder = workspace:WaitForChild("Indo", 10)
local function caminho(m)
	local n = m:GetAttribute("NPontos")
	if not n then return nil end
	local pts = {}
	for i = 1, n do
		local p = m:GetAttribute("P" .. i)
		if typeof(p) ~= "Vector3" then return nil end
		pts[i] = p
	end
	return pts
end

-- idols on the pedestals: a little dance
local dancers = {}
local function addDancer(m)
	if m:IsA("Model") and m.Name == "Idol" and m:GetAttribute("Idol") then dancers[m] = math.random() * 6 end
end
for _, d in ipairs(mapa:GetDescendants()) do addDancer(d) end
mapa.DescendantAdded:Connect(addDancer)
mapa.DescendantRemoving:Connect(function(d) dancers[d] = nil end)

-- neon arches
local arches = {}
for _, d in ipairs(mapa:GetDescendants()) do if d:IsA("BasePart") and d.Name == "ArcoNeon" then table.insert(arches, d) end end

-- moving stage lights and the crowd's lightsticks
local holofotes, sticks = {}, {}
for _, d in ipairs(mapa:GetDescendants()) do
	if d:IsA("BasePart") and d.Name == "Holofote" then table.insert(holofotes, { head = d, beam = d:FindFirstChild("Feixe"), base = d:GetAttribute("Base"), fase = d:GetAttribute("Fase") or 0 }) end
	if d:IsA("BasePart") and d.Name == "Lightstick" then table.insert(sticks, d) end
end

-- light show: local colour correction + fireworks above the stage
local showCC = Instance.new("ColorCorrectionEffect")
showCC.Name = "ShowLocal"
showCC.Enabled = false
showCC.Parent = Lighting
local lastFirework = 0
local function firework()
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(1, 1, 1)
	p.Position = V(math.random(-60, 60), math.random(50, 80), math.random(150, 240))
	p.Parent = workspace
	local att = Instance.new("Attachment")
	att.Parent = p
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(Color3.fromHSV(math.random(), 0.7, 1))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	pe.Speed = NumberRange.new(25, 40)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(1, 1.6)
	pe.Drag = 2
	pe.Acceleration = V(0, -12, 0)
	pe.Rate = 0
	pe.Parent = att
	pe:Emit(80)
	task.delay(2.5, function() p:Destroy() end)
end

-- the lightstick: a flash ring when you swing it
local function swingFx()
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = PINK
	ring.Transparency = 0.3
	ring.Size = V(0.2, 2, 2)
	ring.CFrame = hrp.CFrame * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.rad(90), 0)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.3), { Size = V(0.2, 12, 12), Transparency = 1 }):Play()
	task.delay(0.35, function() ring:Destroy() end)
end
local function hookTool(t)
	if t:IsA("Tool") and t.Name == "Bastao de Luz" and not t:GetAttribute("FxLocal") then
		t:SetAttribute("FxLocal", true)
		t.Activated:Connect(swingFx)
	end
end
local function hookChar(char)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	char.ChildAdded:Connect(hookTool)
	task.defer(refreshCarry)
end
if plr.Character then hookChar(plr.Character) end
plr.CharacterAdded:Connect(hookChar)

-- ---------------------------------------------------------------- the frame loop
local PI = math.pi
local lastSlow = 0
RunService.RenderStepped:Connect(function(dt)
	local t = now()
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or V()
	-- money counts up smoothly
	local target = plr:GetAttribute("Dinheiro") or 0
	shownMoney = shownMoney + (target - shownMoney) * math.min(1, dt * 8)
	if math.abs(target - shownMoney) < 1 then shownMoney = target end
	moneyText.Text = "💰 " .. Idols.formatar(shownMoney)
	-- runway walkers (position from the server clock, a little hop and sway)
	for m, w in pairs(walkers) do
		local t0, vel, z0 = m:GetAttribute("T0"), m:GetAttribute("Vel"), m:GetAttribute("Z0")
		if m.Parent == passarela and t0 and vel and z0 and m.PrimaryPart then
			local z = z0 + vel * (t - t0)
			local ph = t * 7 + w.phase
			local hop = math.abs(math.sin(ph)) * 0.35
			m:PivotTo(CFrame.new(0, 1.2 + hop, z) * CFrame.Angles(0, PI, math.sin(ph) * 0.06))
		end
	end
	-- idols walking home
	if indoFolder then
		for _, m in ipairs(indoFolder:GetChildren()) do
			local pts = m:IsA("Model") and m.PrimaryPart and caminho(m)
			local t0, vel = m:GetAttribute("T0"), m:GetAttribute("Vel")
			if pts and t0 and vel then
				local pos, dir = Idols.pontoNoCaminho(pts, vel * (t - t0))
				local flat = Vector3.new(dir.X, 0, dir.Z)
				local hop = math.abs(math.sin(t * 9)) * 0.4
				local look = flat.Magnitude > 0.01 and CFrame.lookAt(pos, pos + flat) or CFrame.new(pos)
				m:PivotTo(look + Vector3.new(0, hop, 0))
			end
		end
	end
	-- stage lights sweep over the runway and the crowd
	for _, h in ipairs(holofotes) do
		local b = h.base
		if typeof(b) == "Vector3" then
			local target = Vector3.new(b.X * 0.6 + math.sin(t * 0.7 + h.fase) * 22, 0, b.Z - 45 + math.cos(t * 0.55 + h.fase * 1.3) * 25)
			local dir = (target - b).Unit
			h.head.CFrame = CFrame.lookAt(b, target)
			if h.beam then h.beam.CFrame = CFrame.lookAt(b + dir * 25, b + dir * 26) * CFrame.Angles(0, math.rad(90), 0) end
		end
	end
	-- dancers near the camera
	for m, ph in pairs(dancers) do
		local pivo = m:GetAttribute("Pivo")
		local root = m.PrimaryPart
		if typeof(pivo) == "CFrame" and root and root.Anchored and m.Parent and m.Parent.Name:sub(1, 4) == "Base" then
			if (pivo.Position - camPos).Magnitude < 140 then
				local a = t * 3 + ph
				m:PivotTo(pivo * CFrame.new(0, math.abs(math.sin(a)) * 0.3, 0) * CFrame.Angles(0, math.sin(a * 0.5) * 0.35, 0))
			end
		end
	end
	-- show / arches / rainbow, a few times per second is enough for colours
	if t - lastSlow > 0.05 then
		lastSlow = t
		local showAte = workspace:GetAttribute("ShowAte") or 0
		local show = t < showAte
		showBanner.Visible = show
		showCC.Enabled = show
		if show then
			local left = math.max(0, math.floor(showAte - t))
			showText.Text = string.format("🎆 SHOW DE LUZES  %d:%02d", left // 60, left % 60)
			local hue = (t * 0.3) % 1
			showStroke.Color = Color3.fromHSV(hue, 0.8, 1)
			showCC.TintColor = Color3.fromHSV(hue, 0.12, 1)
			showCC.Saturation = 0.25
			if t - lastFirework > 0.5 then
				lastFirework = t
				firework()
			end
		end
		local speed = show and 0.6 or 0.12
		for i, st in ipairs(sticks) do
			st.Color = Color3.fromHSV((t * (show and 0.5 or 0.15) + i * 0.013) % 1, 0.75, 1)
		end
		for _, a in ipairs(arches) do a.Color = Color3.fromHSV((t * speed + a.Position.Z / 400) % 1, 0.7, 1) end
		for m in pairs(dancers) do
			if m:GetAttribute("ArcoIris") then
				local col = Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
				for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p:GetAttribute("Roupa") then p.Color = col end end
			end
		end
		for m in pairs(walkers) do
			if m:GetAttribute("ArcoIris") then
				local col = Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
				for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p:GetAttribute("Roupa") then p.Color = col end end
			end
		end
		if carryBanner.Visible then
			local left = math.max(0, 90 - math.floor(os.clock() - carryStart))
			carryText.Text = "🏃 CORRA PARA A SUA BASE!  " .. left .. "s"
		end
	end
end)

-- ---------------------------------------------------------------- first-time tips
task.delay(3, function()
	local tips = {
		{ "⭐ Bem-vinda(o) ao ROUBE A IDOL • ESTRELAS NEON!", PINK },
		{ "🛍️ Compre idols na passarela rosa (segure E / toque no botão)", CYAN },
		{ "💵 Elas rendem dinheiro na sua base — pise no círculo verde para coletar", rgb(120, 255, 160) },
		{ "😈 Roube idols das outras bases e corra para a sua!", GOLD },
		{ "🔒 Pise no círculo vermelho para trancar a base com o laser", rgb(255, 140, 140) },
	}
	for _, tip in ipairs(tips) do
		toast(tip[1], tip[2])
		task.wait(4.2)
	end
end)
