-- Celular (LocalScript): the Solaris phone. Opens with the 📱 button of the HUD (or the P key).
-- While it is open the character holds the phone (the "Celular" tool the server gives).
-- Apps (all of them do something):
--   💬 Mensagens  quick phrases sent to the game chat
--   🚨 Socorro    put my car back on its wheels / go back to the meet (server checks)
--   🔑 Chaves     my cars: call one to where I am (same rules as the garage spawner)
--   🏦 Banco      credits, cars, places found and how to earn more
--   📷 Câmera     photo settings like the reference: FOV, tilt, focus, blur, colour, time of day,
--                 glow, hide players / name tags / me, reset, hide the UI
--   🌦️ Clima      sun, clouds, rain or fog on this device
--   📍 GPS        every place of the map with its distance; a light beam guides you there
--   🔔 Alertas    the history of the game's notices (badge with the unread ones)
--   🖼️ Fundo      the phone's wallpaper
-- Short (landscape phone) screens get a landscape phone so the text stays readable.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("Celular")
local ChamarCarro = remotes:WaitForChild("ChamarCarro")
local Reboque = remotes:WaitForChild("Reboque")

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local DARK, CARD, GOLD, WHITE, MUTED, GREEN, RED = rgb(14, 15, 18), rgb(30, 33, 40), rgb(255, 200, 60), rgb(240, 240, 240), rgb(150, 156, 168), rgb(40, 200, 110), rgb(220, 60, 60)

-- ---------------------------------------------------------------- UI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "Celular"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = o
	return c
end
local function stroke(o, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = th or 1.5
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
local function frame(parent, size, pos, col, tr)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos or UDim2.new(0, 0, 0, 0)
	f.BackgroundColor3 = col or DARK
	f.BackgroundTransparency = tr or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function label(parent, txt, size, pos, ts, col, font)
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos or UDim2.new(0, 0, 0, 0)
	t.BackgroundTransparency = 1
	t.Text = txt
	t.TextSize = ts or 14
	t.TextColor3 = col or WHITE
	t.Font = font or Enum.Font.GothamBold
	t.TextWrapped = true
	t.Parent = parent
	return t
end
local function button(parent, txt, size, pos, col, ts)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos or UDim2.new(0, 0, 0, 0)
	b.BackgroundColor3 = col or CARD
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = txt
	b.TextSize = ts or 15
	b.TextColor3 = WHITE
	b.Font = Enum.Font.GothamBold
	b.TextWrapped = true
	b.Parent = parent
	corner(b, 10)
	return b
end
local function list(parent, pad)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, pad or 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end
local function scroller(parent, size, pos)
	local s = Instance.new("ScrollingFrame")
	s.Size = size
	s.Position = pos or UDim2.new(0, 0, 0, 0)
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 4
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new(0, 0, 0, 0)
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.Parent = parent
	return s
end

-- small notice inside this script (the phone also works when the HUD is hidden)
local notice = label(gui, "", UDim2.new(0, 360, 0, 36), UDim2.new(0.5, -180, 0, 64), 15, GOLD)
notice.BackgroundColor3 = DARK
notice.BackgroundTransparency = 0.1
notice.Visible = false
corner(notice, 18)
local noticeId = 0
local function say(msg, col)
	noticeId = noticeId + 1
	local id = noticeId
	notice.Text = msg
	notice.TextColor3 = col or GOLD
	notice.Visible = true
	task.delay(3, function() if noticeId == id then notice.Visible = false end end)
end

-- ---------------------------------------------------------------- the phone body
-- (anchored at the bottom right, below the HUD button row at the top)
local phone = frame(gui, UDim2.new(0, 270, 0, 540), UDim2.new(1, -16, 1, -8), rgb(10, 10, 12), 0)
phone.Name = "Telefone"
phone.AnchorPoint = Vector2.new(1, 1)
phone.Visible = false
phone.Active = true
corner(phone, 30)
stroke(phone, rgb(70, 74, 84), 3)
local phoneScale = Instance.new("UIScale")
phoneScale.Parent = phone
local screen = frame(phone, UDim2.new(1, -16, 1, -16), UDim2.new(0, 8, 0, 8), rgb(20, 22, 30), 0)
screen.Name = "Tela"
screen.ClipsDescendants = true
corner(screen, 24)
local wallGrad = Instance.new("UIGradient")
wallGrad.Rotation = 90
wallGrad.Parent = screen

local statusBar = frame(screen, UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 0), DARK, 1)
local clockText = label(statusBar, "12:00", UDim2.new(0.5, -14, 1, 0), UDim2.new(0, 14, 0, 0), 15, WHITE, Enum.Font.GothamBlack)
clockText.TextXAlignment = Enum.TextXAlignment.Left
local weatherText = label(statusBar, "☀️ 28°C", UDim2.new(0.5, -14, 1, 0), UDim2.new(0.5, 0, 0, 0), 15, WHITE, Enum.Font.GothamBlack)
weatherText.TextXAlignment = Enum.TextXAlignment.Right

local navBar = frame(screen, UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 1, -40), DARK, 0.4)
local backBtn = button(navBar, "‹", UDim2.new(0.3, 0, 1, -8), UDim2.new(0.03, 0, 0, 4), DARK, 26)
backBtn.BackgroundTransparency = 1
local homeBtn = button(navBar, "○", UDim2.new(0.3, 0, 1, -8), UDim2.new(0.35, 0, 0, 4), DARK, 22)
homeBtn.BackgroundTransparency = 1
local closeBtn = button(navBar, "✕", UDim2.new(0.3, 0, 1, -8), UDim2.new(0.67, 0, 0, 4), DARK, 20)
closeBtn.BackgroundTransparency = 1

local content = frame(screen, UDim2.new(1, 0, 1, -70), UDim2.new(0, 0, 0, 30), DARK, 1)
content.Name = "Conteudo"
local home = frame(content, UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 6), DARK, 1)
home.Name = "Inicio"
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0, 72, 0, 84)
grid.CellPadding = UDim2.new(0, 10, 0, 8)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = home

-- ---------------------------------------------------------------- apps and pages
local pages, appButtons, badges = {}, {}, {}
local current = nil
local function showPage(name)
	home.Visible = name == nil
	for n, p in pairs(pages) do p.Visible = (n == name) end
	current = name
end
local function newPage(name, title)
	local p = frame(content, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), DARK, 1)
	p.Name = "App" .. name
	p.Visible = false
	local t = label(p, title, UDim2.new(1, -20, 0, 26), UDim2.new(0, 10, 0, 2), 18, WHITE, Enum.Font.GothamBlack)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local body = scroller(p, UDim2.new(1, -16, 1, -34), UDim2.new(0, 8, 0, 32))
	list(body, 6)
	pages[name] = p
	return body, p
end
local opens = {}
local function app(order, name, icon, text, col)
	local cell = frame(home, UDim2.new(0, 72, 0, 84), nil, DARK, 1)
	cell.LayoutOrder = order
	local b = button(cell, icon, UDim2.new(0, 58, 0, 58), UDim2.new(0.5, -29, 0, 0), rgb(24, 26, 32), 28)
	b.Name = "App_" .. name
	corner(b, 16)
	stroke(b, col, 2, 0.15)
	local l = label(cell, text, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 62), 12, WHITE)
	l.TextScaled = true
	local badge = label(b, "", UDim2.new(0, 20, 0, 20), UDim2.new(1, -12, 0, -8), 12, WHITE, Enum.Font.GothamBlack)
	badge.BackgroundColor3 = RED
	badge.BackgroundTransparency = 0
	badge.Visible = false
	corner(badge, 10)
	badges[name] = badge
	appButtons[name] = b
	b.MouseButton1Click:Connect(function()
		if opens[name] then opens[name]() end
	end)
	return b
end
app(1, "Mensagens", "💬", "Mensagens", rgb(60, 200, 110))
app(2, "Socorro", "🚨", "Socorro", rgb(230, 60, 60))
app(3, "Chaves", "🔑", "Chaves", rgb(210, 160, 60))
app(4, "Banco", "🏦", "Banco", rgb(60, 200, 110))
app(5, "Camera", "📷", "Câmera", rgb(160, 160, 170))
app(6, "Clima", "🌦️", "Clima", rgb(60, 170, 240))
app(7, "GPS", "📍", "GPS", rgb(240, 90, 170))
app(8, "Alertas", "🔔", "Alertas", rgb(245, 170, 40))
app(9, "Fundo", "🖼️", "Fundo", rgb(150, 90, 240))

-- portrait phone on tall screens, landscape phone on short ones (readable text on phones)
local landscape = false
local function fit()
	local vs = camera.ViewportSize
	landscape = vs.Y < 560
	if landscape then
		phone.Size = UDim2.new(0, 520, 0, 296)
		grid.CellSize = UDim2.new(0, 80, 0, 84)
		phoneScale.Scale = math.clamp(math.min((vs.Y - 72) / 296, (vs.X - 40) / 520), 0.5, 1.2)
	else
		phone.Size = UDim2.new(0, 270, 0, 540)
		grid.CellSize = UDim2.new(0, 72, 0, 84)
		phoneScale.Scale = math.clamp(math.min((vs.Y - 72) / 540, (vs.X * 0.45) / 270), 0.5, 1.2)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

-- ---------------------------------------------------------------- holding the phone (tool) and open/close
local function humanoid() return player.Character and player.Character:FindFirstChildOfClass("Humanoid") end
local function holdPhone(on)
	local hum = humanoid()
	if not hum then return end
	pcall(function()
		if on then
			if hum.SeatPart then return end -- not while driving
			local bp = player:FindFirstChildOfClass("Backpack")
			local tool = bp and bp:FindFirstChild("Celular")
			if tool then hum:EquipTool(tool) end
		else
			local tool = player.Character:FindFirstChild("Celular")
			if tool then hum:UnequipTools() end
		end
	end)
end
-- the phone is opened from our UI, so the Roblox tool bar is not needed
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)

local isOpen = false
local camPanel -- (defined below)
local function openPhone()
	if isOpen then return end
	isOpen = true
	fit()
	showPage(nil)
	phone.Visible = true
	local target = phone.Position
	phone.Position = UDim2.new(1, 600, 1, -8)
	TweenService:Create(phone, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = target }):Play()
	holdPhone(true)
end
local function closePhone()
	isOpen = false
	phone.Visible = false
	phone.Position = UDim2.new(1, -16, 1, -8)
	holdPhone(false)
end
closeBtn.MouseButton1Click:Connect(closePhone)
homeBtn.MouseButton1Click:Connect(function() showPage(nil) end)
backBtn.MouseButton1Click:Connect(function()
	if current then showPage(nil) else closePhone() end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.P then
		if isOpen then closePhone() else openPhone() end
	end
end)
task.spawn(function()
	local main = player.PlayerGui:WaitForChild("PortoSolaris", 60)
	local ev = main and main:WaitForChild("AbrirCelular", 30)
	if ev then ev.Event:Connect(function() if isOpen then closePhone() else openPhone() end end) end
end)

-- ---------------------------------------------------------------- 💬 Mensagens
do
	local body = newPage("Mensagens", "💬 Mensagens")
	local info = label(body, "Toque numa frase para mandar no chat do jogo:", UDim2.new(1, 0, 0, 30), nil, 12, MUTED)
	info.LayoutOrder = 0
	local PHRASES = { "👋 E aí, galera!", "🚗 Bora pro Encontro!", "🏁 Corrida na praia?", "💨 Bora de drift na arena!", "🗾 Partiu Japão pela Wangan!", "🅿️ Encontro no terraço do estacionamento!", "📸 Bora tirar foto dos carros!", "😎 Carro top!" }
	local function send(text)
		local ok = pcall(function()
			local tcs = game:GetService("TextChatService")
			local channels = tcs:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if not general then error("sem canal") end
			general:SendAsync(text)
		end)
		say(ok and "💬 Mensagem enviada" or "💬 O chat não está disponível agora", ok and GREEN or RED)
	end
	for i, p in ipairs(PHRASES) do
		local b = button(body, p, UDim2.new(1, -6, 0, 38), nil, CARD, 14)
		b.LayoutOrder = i
		b.MouseButton1Click:Connect(function() send(p) end)
	end
	opens.Mensagens = function() showPage("Mensagens") end
end

-- ---------------------------------------------------------------- 🚨 Socorro
do
	local body = newPage("Socorro", "🚨 Socorro")
	local MSG = { espera = "⏳ Aguarde alguns segundos", semcarro = "🚗 Você não tem carro no mapa agora", erro = "Não foi possível agora" }
	local function help(acao, okMsg)
		local ok, why = false, "erro"
		local good = pcall(function() ok, why = Reboque:InvokeServer(acao) end)
		if good and ok then say(okMsg, GREEN) else say(MSG[why] or MSG.erro, RED) end
	end
	local b1 = button(body, "🔄 Desvirar meu carro", UDim2.new(1, -6, 0, 46), nil, rgb(150, 40, 40), 15)
	b1.LayoutOrder = 1
	b1.MouseButton1Click:Connect(function() help("desvirar", "🔄 Seu carro voltou para as rodas") end)
	local b2 = button(body, "🏠 Voltar ao Encontro", UDim2.new(1, -6, 0, 46), nil, rgb(40, 90, 160), 15)
	b2.LayoutOrder = 2
	b2.MouseButton1Click:Connect(function() help("encontro", "🏠 De volta ao Encontro Solaris") closePhone() end)
	local t = label(body, "Capotou ou ficou preso? Toque em desvirar. Perdido no mapa? Volte ao Encontro ou use o GPS.", UDim2.new(1, 0, 0, 52), nil, 12, MUTED)
	t.LayoutOrder = 3
	opens.Socorro = function() showPage("Socorro") end
end

-- ---------------------------------------------------------------- 🔑 Chaves
local keysBody
do
	keysBody = newPage("Chaves", "🔑 Chaves")
	local MSG = { espera = "⏳ Aguarde alguns segundos para chamar outro carro", dirigindo = "Saia do carro para chamar outro", nao_tem = "🔒 Compre esse carro na Solaris Motors", erro = "Não foi possível chamar o carro agora" }
	local function rebuild()
		for _, c in ipairs(keysBody:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local owned = {}
		for nome in string.gmatch(player:GetAttribute("Carros") or "", "[^|]+") do table.insert(owned, nome) end
		if #owned == 0 then
			local t = label(keysBody, "Você ainda não tem carros. Compre na Solaris Motors!", UDim2.new(1, 0, 0, 40), nil, 13, MUTED)
			t.LayoutOrder = 0
		end
		for i, nome in ipairs(owned) do
			local row = frame(keysBody, UDim2.new(1, -6, 0, 42), nil, CARD, 0)
			row.LayoutOrder = i
			corner(row, 10)
			local n = label(row, "🚗 " .. nome, UDim2.new(1, -110, 1, 0), UDim2.new(0, 10, 0, 0), 14, WHITE)
			n.TextXAlignment = Enum.TextXAlignment.Left
			local call = button(row, "CHAMAR", UDim2.new(0, 90, 1, -10), UDim2.new(1, -96, 0, 5), GOLD, 13)
			call.TextColor3 = DARK
			call.MouseButton1Click:Connect(function()
				local ok, why = false, "erro"
				local good = pcall(function() ok, why = ChamarCarro:InvokeServer(nome) end)
				if good and ok then
					say("🚗 " .. nome .. " chegou! Toque em ENTRAR", GREEN)
					closePhone()
				else
					say(MSG[why] or MSG.erro, RED)
				end
			end)
		end
	end
	player:GetAttributeChangedSignal("Carros"):Connect(function() if current == "Chaves" then rebuild() end end)
	opens.Chaves = function() rebuild() showPage("Chaves") end
end

-- ---------------------------------------------------------------- 🏦 Banco
do
	local body = newPage("Banco", "🏦 Banco Solaris")
	local balance = label(body, "💰 0", UDim2.new(1, -6, 0, 44), nil, 26, GREEN, Enum.Font.GothamBlack)
	balance.LayoutOrder = 1
	local cars = label(body, "", UDim2.new(1, -6, 0, 22), nil, 14, WHITE)
	cars.LayoutOrder = 2
	local tips = label(body, "Como ganhar créditos:\n📍 descubra lugares do mapa (use o GPS)\n🏁 corrida na praia • 💨 drift na arena\n📢 vença a votação do Encontro", UDim2.new(1, -6, 0, 86), nil, 12, MUTED)
	tips.LayoutOrder = 3
	tips.TextXAlignment = Enum.TextXAlignment.Left
	local function refresh()
		local ls = player:FindFirstChild("leaderstats")
		local c = ls and ls:FindFirstChild("Creditos")
		balance.Text = "💰 " .. tostring(c and c.Value or 0)
		local n = 0
		for _ in string.gmatch(player:GetAttribute("Carros") or "", "[^|]+") do n = n + 1 end
		cars.Text = "🚗 Carros na garagem: " .. n
	end
	opens.Banco = function() refresh() showPage("Banco") end
end

-- ---------------------------------------------------------------- 🌦️ Clima (on this device only)
local weather = "sol"
local WEATHER = {
	sol = { icon = "☀️", nome = "Ensolarado", temp = 0 },
	nublado = { icon = "⛅", nome = "Nublado", temp = -3 },
	chuva = { icon = "🌧️", nome = "Chuva", temp = -6 },
	neblina = { icon = "🌫️", nome = "Neblina", temp = -4 },
}
local rainPart, rainEmitter = nil, nil
local original = nil
local function captureOriginal()
	if original then return end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	original = {
		atmoDensity = atmo and atmo.Density, atmoHaze = atmo and atmo.Haze,
		cover = clouds and clouds.Cover, density = clouds and clouds.Density, color = clouds and clouds.Color,
	}
end
local function applyWeather()
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if weather == "sol" then
		if original then
			if atmo and original.atmoDensity then atmo.Density = original.atmoDensity atmo.Haze = original.atmoHaze end
			if clouds and original.cover then clouds.Cover = original.cover clouds.Density = original.density clouds.Color = original.color end
		end
	else
		captureOriginal()
		local W = ({
			nublado = { 0.42, 1.5, 0.85, 0.8, rgb(190, 194, 200) },
			chuva = { 0.5, 2.5, 0.95, 0.95, rgb(120, 124, 132) },
			neblina = { 0.72, 3, 0.6, 0.7, rgb(220, 222, 226) },
		})[weather]
		if atmo then atmo.Density = W[1] atmo.Haze = W[2] end
		if clouds then clouds.Cover = W[3] clouds.Density = W[4] clouds.Color = W[5] end
	end
	if weather == "chuva" and not rainPart then
		rainPart = Instance.new("Part")
		rainPart.Name = "Chuva"
		rainPart.Anchored = true
		rainPart.CanCollide = false
		rainPart.CanQuery = false
		rainPart.CanTouch = false
		rainPart.Transparency = 1
		rainPart.Size = Vector3.new(140, 1, 140)
		rainPart.Parent = camera
		rainEmitter = Instance.new("ParticleEmitter")
		rainEmitter.Rate = 700
		rainEmitter.Lifetime = NumberRange.new(1, 1.2)
		rainEmitter.Speed = NumberRange.new(110, 130)
		rainEmitter.EmissionDirection = Enum.NormalId.Bottom
		rainEmitter.Size = NumberSequence.new(0.12)
		rainEmitter.Squash = NumberSequence.new(2.5)
		rainEmitter.Transparency = NumberSequence.new(0.35)
		rainEmitter.Color = ColorSequence.new(rgb(200, 215, 235))
		rainEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		rainEmitter.LightInfluence = 1
		rainEmitter.Parent = rainPart
	elseif weather ~= "chuva" and rainPart then
		rainPart:Destroy()
		rainPart, rainEmitter = nil, nil
	end
end
do
	local body = newPage("Clima", "🌦️ Clima")
	local info = label(body, "O clima muda só no seu celular (para fotos e passeios).", UDim2.new(1, 0, 0, 30), nil, 12, MUTED)
	info.LayoutOrder = 0
	for i, k in ipairs({ "sol", "nublado", "chuva", "neblina" }) do
		local b = button(body, WEATHER[k].icon .. "  " .. WEATHER[k].nome, UDim2.new(1, -6, 0, 40), nil, CARD, 15)
		b.LayoutOrder = i
		b.MouseButton1Click:Connect(function()
			weather = k
			applyWeather()
			say(WEATHER[k].icon .. " " .. WEATHER[k].nome, GOLD)
		end)
	end
	opens.Clima = function() showPage("Clima") end
end

-- ---------------------------------------------------------------- 📍 GPS
local places = {}
do
	local v = ReplicatedStorage:WaitForChild("Lugares", 30)
	for entry in string.gmatch(v and v.Value or "", "[^;]+") do
		local id, name, x, z = string.match(entry, "([^|]+)|([^|]+)|([^|]+)|([^|]+)")
		if id and tonumber(x) and tonumber(z) then table.insert(places, { id = id, name = name, pos = Vector3.new(tonumber(x), 0, tonumber(z)) }) end
	end
end
local gps = nil -- { target, marker, beam, a0, a1, name }
local function stopGps()
	if gps then
		if gps.marker then gps.marker:Destroy() end
		if gps.a0 then gps.a0:Destroy() end
		gps = nil
	end
end
local function startGps(p)
	stopGps()
	local y = 0
	pcall(function()
		local hit = workspace:Raycast(p.pos + Vector3.new(0, 600, 0), Vector3.new(0, -800, 0))
		if hit then y = hit.Position.Y end
	end)
	local marker = Instance.new("Part")
	marker.Name = "DestinoGPS"
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.Shape = Enum.PartType.Cylinder
	marker.Size = Vector3.new(260, 4, 4)
	marker.CFrame = CFrame.new(p.pos.X, y + 130, p.pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	marker.Material = Enum.Material.Neon
	marker.Color = GOLD
	marker.Transparency = 0.45
	marker.CastShadow = false
	marker.Parent = camera
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-128, 0, 0)
	a1.Parent = marker
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 220, 0, 50)
	bb.AlwaysOnTop = true
	bb.StudsOffsetWorldSpace = Vector3.new(0, 140, 0)
	bb.LightInfluence = 0
	bb.Adornee = marker
	bb.Parent = marker
	local t = label(bb, "📍 " .. p.name, UDim2.new(1, 0, 1, 0), nil, 18, GOLD, Enum.Font.GothamBlack)
	t.TextStrokeTransparency = 0.3
	gps = { target = p, marker = marker, a1 = a1, label = t }
	say("📍 GPS: " .. p.name, GOLD)
end
local function distanceText(d)
	-- one stud is about 28 cm
	local m = d * 0.28
	if m >= 1000 then return string.format("%.1f km", m / 1000) end
	return string.format("%d m", math.floor(m / 10 + 0.5) * 10)
end
local gpsBody
do
	gpsBody = newPage("GPS", "📍 GPS")
	local function rebuild()
		for _, c in ipairs(gpsBody:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local here = root and root.Position or Vector3.zero
		local sorted = {}
		for _, p in ipairs(places) do table.insert(sorted, { p = p, d = (Vector3.new(p.pos.X, 0, p.pos.Z) - Vector3.new(here.X, 0, here.Z)).Magnitude }) end
		table.sort(sorted, function(a, b) return a.d < b.d end)
		if gps then
			local stop = button(gpsBody, "⛔ Parar GPS (" .. gps.target.name .. ")", UDim2.new(1, -6, 0, 38), nil, rgb(150, 40, 40), 13)
			stop.LayoutOrder = 0
			stop.MouseButton1Click:Connect(function() stopGps() rebuild() end)
		end
		for i, e in ipairs(sorted) do
			local b = button(gpsBody, e.p.name .. "  •  " .. distanceText(e.d), UDim2.new(1, -6, 0, 36), nil, CARD, 13)
			b.LayoutOrder = i
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.MouseButton1Click:Connect(function() startGps(e.p) closePhone() end)
		end
	end
	opens.GPS = function() rebuild() showPage("GPS") end
end

-- ---------------------------------------------------------------- 🔔 Alertas
local alerts, unread = {}, 0
local alertsBody
local function setBadge()
	badges.Alertas.Text = tostring(math.min(unread, 99))
	badges.Alertas.Visible = unread > 0
end
do
	alertsBody = newPage("Alertas", "🔔 Alertas")
	local function rebuild()
		for _, c in ipairs(alertsBody:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		if #alerts == 0 then
			local t = label(alertsBody, "Nenhum alerta por enquanto.", UDim2.new(1, 0, 0, 30), nil, 13, MUTED)
			t.LayoutOrder = 0
		end
		for i = #alerts, 1, -1 do
			local a = alerts[i]
			local row = frame(alertsBody, UDim2.new(1, -6, 0, 44), nil, CARD, 0)
			row.LayoutOrder = #alerts - i + 1
			corner(row, 10)
			local t = label(row, a.msg, UDim2.new(1, -60, 1, 0), UDim2.new(0, 8, 0, 0), 12, WHITE)
			t.TextXAlignment = Enum.TextXAlignment.Left
			local h = label(row, a.hora, UDim2.new(0, 48, 1, 0), UDim2.new(1, -52, 0, 0), 11, MUTED)
			local _ = h
		end
	end
	opens.Alertas = function()
		unread = 0
		setBadge()
		rebuild()
		showPage("Alertas")
	end
	task.spawn(function()
		local main = player.PlayerGui:WaitForChild("PortoSolaris", 60)
		local ev = main and main:WaitForChild("AlertaCelular", 30)
		if ev then
			ev.Event:Connect(function(msg)
				table.insert(alerts, { msg = tostring(msg), hora = clockText.Text })
				if #alerts > 30 then table.remove(alerts, 1) end
				if current == "Alertas" and isOpen then rebuild() else unread = unread + 1 setBadge() end
			end)
		end
	end)
end

-- ---------------------------------------------------------------- 🖼️ Fundo (wallpaper)
local WALL = {
	{ "Solaris", rgb(255, 140, 40), rgb(110, 40, 160) },
	{ "Noite neon", rgb(30, 40, 120), rgb(220, 40, 160) },
	{ "Sakura", rgb(255, 190, 215), rgb(150, 70, 120) },
	{ "Oceano", rgb(40, 180, 200), rgb(20, 40, 110) },
	{ "Carbono", rgb(60, 62, 70), rgb(12, 12, 14) },
	{ "Pôr do sol", rgb(255, 210, 80), rgb(200, 40, 50) },
}
local function setWall(i)
	local w = WALL[i] or WALL[1]
	wallGrad.Color = ColorSequence.new(w[2], w[3])
	screen.BackgroundColor3 = rgb(255, 255, 255)
end
setWall(2)
do
	local body = newPage("Fundo", "🖼️ Papel de parede")
	for i, w in ipairs(WALL) do
		local b = button(body, w[1], UDim2.new(1, -6, 0, 40), nil, CARD, 14)
		b.LayoutOrder = i
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(w[2], w[3])
		g.Parent = b
		b.MouseButton1Click:Connect(function() setWall(i) end)
	end
	opens.Fundo = function() showPage("Fundo") end
end

-- ---------------------------------------------------------------- 📷 Câmera (photo settings panel)
local cam = {}
local DEFAULTS = { fov = 70, tilt = 0, focus = 0, amount = 40, blur = 0, bright = 0, contrast = 0, sat = 0, tint = 0, time = -1, glow = -1, hidePlayers = false, hideNames = false, hideMe = false }
for k, v in pairs(DEFAULTS) do cam[k] = v end
local dofFx = Instance.new("DepthOfFieldEffect")
dofFx.Name = "CameraCelularFoco"
dofFx.Enabled = false
dofFx.InFocusRadius = 10
dofFx.Parent = camera
local blurFx = Instance.new("BlurEffect")
blurFx.Name = "CameraCelularDesfoque"
blurFx.Enabled = false
blurFx.Size = 0
blurFx.Parent = camera
local ccFx = Instance.new("ColorCorrectionEffect")
ccFx.Name = "CameraCelularCor"
ccFx.Enabled = false
ccFx.Parent = camera
local function applyCamera()
	camera.FieldOfView = cam.fov
	dofFx.Enabled = cam.focus > 0
	dofFx.FocusDistance = cam.focus
	dofFx.FarIntensity = cam.amount / 100
	dofFx.NearIntensity = cam.amount / 160
	blurFx.Enabled = cam.blur > 0
	blurFx.Size = cam.blur
	local colour = cam.bright ~= 0 or cam.contrast ~= 0 or cam.sat ~= 0 or cam.tint ~= 0
	ccFx.Enabled = colour
	ccFx.Brightness = cam.bright / 100
	ccFx.Contrast = cam.contrast / 100
	ccFx.Saturation = cam.sat / 100
	local t = cam.tint / 100
	ccFx.TintColor = t >= 0 and Color3.new(1, 1, 1):Lerp(rgb(255, 190, 120), t) or Color3.new(1, 1, 1):Lerp(rgb(140, 180, 255), -t)
	-- name tags of the others
	for _, plr in ipairs(Players:GetPlayers()) do
		local hum = plr ~= player and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = cam.hideNames and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer end
	end
end
-- every frame: tilt, time of day, hidden characters (Roblox resets them each frame)
RunService:BindToRenderStep("CameraCelular", Enum.RenderPriority.Camera.Value + 2, function()
	if cam.tilt ~= 0 then camera.CFrame = camera.CFrame * CFrame.Angles(0, 0, math.rad(cam.tilt)) end
	if cam.time >= 0 then Lighting.ClockTime = cam.time end
	if cam.hidePlayers or cam.hideMe then
		for _, plr in ipairs(Players:GetPlayers()) do
			local hide = (plr == player) and cam.hideMe or (plr ~= player and cam.hidePlayers)
			if hide and plr.Character then
				for _, d in ipairs(plr.Character:GetDescendants()) do
					if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 1 end
				end
			end
		end
	end
	if rainPart then rainPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0)) end
end)
local function unhide(who)
	for _, plr in ipairs(Players:GetPlayers()) do
		if who == "all" or (who == "me" and plr == player) or (who == "others" and plr ~= player) then
			if plr.Character then
				for _, d in ipairs(plr.Character:GetDescendants()) do
					if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end
				end
			end
		end
	end
end
-- glow (bloom) and weather are also written by the server at dusk and dawn: keep them applied
local bloomOriginal = nil
task.spawn(function()
	while true do
		task.wait(1)
		local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
		if bloom and cam.glow >= 0 then
			if bloomOriginal == nil then bloomOriginal = bloom.Intensity end
			bloom.Intensity = cam.glow / 50
		elseif bloom and bloomOriginal ~= nil then
			bloom.Intensity = bloomOriginal -- back to "Auto"
			bloomOriginal = nil
		end
		if weather ~= "sol" then pcall(applyWeather) end
	end
end)

camPanel = frame(gui, UDim2.new(0, 300, 0, 560), UDim2.new(1, -12, 1, -8), rgb(16, 17, 21), 0.04)
camPanel.Name = "PainelCamera"
camPanel.AnchorPoint = Vector2.new(1, 1)
camPanel.Visible = false
camPanel.Active = true
corner(camPanel, 14)
stroke(camPanel, rgb(70, 74, 84), 1.5)
local camScale = Instance.new("UIScale")
camScale.Parent = camPanel
local function fitPanel()
	local vs = camera.ViewportSize
	camScale.Scale = math.clamp(vs.X / 900, 0.8, 1.1)
	-- below the HUD button row (y 0..56)
	camPanel.Size = UDim2.new(0, 300, 0, math.clamp((vs.Y - 72) / camScale.Scale, 240, 560))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitPanel)
fitPanel()
label(camPanel, "📷 Câmera", UDim2.new(1, -60, 0, 34), UDim2.new(0, 12, 0, 6), 18, WHITE, Enum.Font.GothamBlack).TextXAlignment = Enum.TextXAlignment.Left
local camClose = button(camPanel, "✕", UDim2.new(0, 32, 0, 32), UDim2.new(1, -42, 0, 8), RED, 16)
local camBody = scroller(camPanel, UDim2.new(1, -16, 1, -104), UDim2.new(0, 8, 0, 44))
list(camBody, 6)
local resetBtn = button(camPanel, "Resetar", UDim2.new(0.38, 0, 0, 40), UDim2.new(0, 8, 1, -50), CARD, 15)
local hideUiBtn = button(camPanel, "Esconder UI", UDim2.new(0.58, -8, 0, 40), UDim2.new(0.42, 0, 1, -50), rgb(30, 150, 70), 15)
local order = 0
local function section(title)
	order = order + 1
	local l = label(camBody, title, UDim2.new(1, 0, 0, 16), nil, 11, MUTED, Enum.Font.GothamBlack)
	l.LayoutOrder = order
	l.TextXAlignment = Enum.TextXAlignment.Left
end
local sliders = {}
local function fmt(key, v)
	if key == "fov" then return string.format("%d°", v) end
	if key == "tilt" then return string.format("%d°", v) end
	if key == "focus" then return v <= 0 and "Off" or string.format("%d", v) end
	if key == "time" then
		if v < 0 then return "Auto" end
		return string.format("%02d:%02d", math.floor(v), math.floor((v % 1) * 60))
	end
	if key == "glow" then return v < 0 and "Auto" or string.format("%d%%", v) end
	if key == "amount" then return string.format("%d%%", v) end
	return tostring(math.floor(v + 0.5))
end
local function slider(key, title, mn, mx, step)
	order = order + 1
	local row = frame(camBody, UDim2.new(1, -4, 0, 34), nil, CARD, 0)
	row.LayoutOrder = order
	corner(row, 8)
	local t = label(row, title, UDim2.new(0, 84, 1, 0), UDim2.new(0, 8, 0, 0), 13, WHITE)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local track = frame(row, UDim2.new(1, -170, 0, 6), UDim2.new(0, 94, 0.5, -3), rgb(60, 64, 72), 0)
	corner(track, 3)
	local fill = frame(track, UDim2.new(0, 0, 1, 0), nil, GREEN, 0)
	corner(fill, 3)
	local knob = frame(track, UDim2.new(0, 16, 0, 16), UDim2.new(0, 0, 0.5, -8), WHITE, 0)
	corner(knob, 8)
	local val = label(row, "", UDim2.new(0, 60, 0, 24), UDim2.new(1, -66, 0.5, -12), 12, WHITE)
	val.BackgroundColor3 = rgb(16, 17, 21)
	val.BackgroundTransparency = 0
	corner(val, 6)
	local s = { key = key, mn = mn, mx = mx, step = step or 1 }
	function s.show()
		local v = cam[key]
		local a = math.clamp((math.max(v, mn) - mn) / (mx - mn), 0, 1)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, -8, 0.5, -8)
		val.Text = fmt(key, v)
	end
	function s.set(v)
		v = math.clamp(math.floor(v / s.step + 0.5) * s.step, mn, mx)
		cam[key] = v
		applyCamera()
		s.show()
	end
	local dragging = false
	local function at(x)
		local ax, aw = track.AbsolutePosition and track.AbsolutePosition.X or 0, track.AbsoluteSize and track.AbsoluteSize.X or 1
		s.set(mn + (mx - mn) * math.clamp((x - ax) / math.max(1, aw), 0, 1))
	end
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			at(input.Position.X)
		end
	end)
	row.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then at(input.Position.X) end
	end)
	sliders[key] = s
	s.show()
	return s
end
local function toggle(key, title)
	order = order + 1
	local row = frame(camBody, UDim2.new(1, -4, 0, 34), nil, CARD, 0)
	row.LayoutOrder = order
	corner(row, 8)
	local t = label(row, title, UDim2.new(1, -70, 1, 0), UDim2.new(0, 8, 0, 0), 13, WHITE)
	t.TextXAlignment = Enum.TextXAlignment.Left
	local b = button(row, "", UDim2.new(0, 46, 0, 22), UDim2.new(1, -54, 0.5, -11), rgb(70, 74, 84), 12)
	corner(b, 11)
	local dot = frame(b, UDim2.new(0, 18, 0, 18), UDim2.new(0, 2, 0.5, -9), WHITE, 0)
	corner(dot, 9)
	local s = {}
	function s.show()
		b.BackgroundColor3 = cam[key] and GREEN or rgb(70, 74, 84)
		dot.Position = cam[key] and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
	end
	b.MouseButton1Click:Connect(function()
		cam[key] = not cam[key]
		if not cam[key] then unhide(key == "hideMe" and "me" or "others") end
		applyCamera()
		s.show()
	end)
	sliders[key] = s
	s.show()
	return s
end
section("VISÃO")
slider("fov", "FOV", 20, 110, 1)
slider("tilt", "Inclinação", -30, 30, 1)
section("FOCO")
slider("focus", "Distância", 0, 200, 1)
slider("amount", "Intensidade", 0, 100, 1)
slider("blur", "Desfoque", 0, 24, 1)
section("COR")
slider("bright", "Brilho", -50, 50, 1)
slider("contrast", "Contraste", -50, 50, 1)
slider("sat", "Saturação", -100, 100, 1)
slider("tint", "Tom", -100, 100, 1)
section("CENA")
slider("time", "Horário", -1, 24, 0.25)
slider("glow", "Brilho neon", -1, 100, 1)
section("ESCONDER")
toggle("hidePlayers", "Jogadores")
toggle("hideNames", "Nomes")
toggle("hideMe", "Eu")

local function resetCamera()
	for k, v in pairs(DEFAULTS) do cam[k] = v end
	unhide("all")
	applyCamera()
	for _, s in pairs(sliders) do s.show() end
end
resetBtn.MouseButton1Click:Connect(resetCamera)
camClose.MouseButton1Click:Connect(function() camPanel.Visible = false end)
opens.Camera = function()
	closePhone()
	fitPanel()
	camPanel.Visible = true
end

-- hide every UI for a clean screenshot; one tap anywhere brings it back
local hiddenGuis = nil
local backTap = button(gui, "", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), DARK, 14)
backTap.Name = "VoltarUI"
backTap.BackgroundTransparency = 1
backTap.Visible = false
local tapHint = label(backTap, "📷 Toque na tela para voltar", UDim2.new(0, 280, 0, 30), UDim2.new(0.5, -140, 1, -50), 14, WHITE)
tapHint.BackgroundColor3 = DARK
tapHint.BackgroundTransparency = 0.3
corner(tapHint, 15)
hideUiBtn.MouseButton1Click:Connect(function()
	hiddenGuis = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
			g.Enabled = false
			table.insert(hiddenGuis, g)
		end
	end
	camPanel.Visible = false
	notice.Visible = false
	pcall(function() StarterGui:SetCore("TopbarEnabled", false) end)
	backTap.Visible = true
	tapHint.Visible = true
	task.delay(2.5, function() tapHint.Visible = false end)
end)
backTap.MouseButton1Click:Connect(function()
	for _, g in ipairs(hiddenGuis or {}) do if g.Parent then g.Enabled = true end end
	hiddenGuis = nil
	backTap.Visible = false
	camPanel.Visible = true
	pcall(function() StarterGui:SetCore("TopbarEnabled", true) end)
end)

-- ---------------------------------------------------------------- status bar, GPS guide, arrival
local function weatherIcon()
	local ct = Lighting.ClockTime
	local night = ct > 18.2 or ct < 6.2
	if weather == "sol" and night then return "🌙" end
	return WEATHER[weather].icon
end
task.spawn(function()
	while true do
		local ct = Lighting.ClockTime
		clockText.Text = string.format("%02d:%02d", math.floor(ct) % 24, math.floor((ct % 1) * 60))
		local night = ct > 18.2 or ct < 6.2
		local temp = (night and 22 or 28) + WEATHER[weather].temp
		weatherText.Text = weatherIcon() .. " " .. temp .. "°C"
		-- GPS: the beam from the character to the destination, distance, arrival
		if gps then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				if not gps.a0 or gps.a0.Parent ~= root then
					if gps.a0 then gps.a0:Destroy() end
					local a0 = Instance.new("Attachment")
					a0.Name = "GPSOrigem"
					a0.Parent = root
					local beam = Instance.new("Beam")
					beam.Attachment0 = a0
					beam.Attachment1 = gps.a1
					beam.Width0 = 1.2
					beam.Width1 = 6
					beam.FaceCamera = true
					beam.LightEmission = 1
					beam.Transparency = NumberSequence.new(0.35)
					beam.Color = ColorSequence.new(GOLD)
					beam.Parent = a0
					gps.a0 = a0
				end
				local d = (Vector3.new(root.Position.X, 0, root.Position.Z) - gps.target.pos).Magnitude
				gps.label.Text = "📍 " .. gps.target.name .. "\n" .. distanceText(d)
				if d < 45 then
					say("✅ Você chegou: " .. gps.target.name, GREEN)
					stopGps()
				end
			end
		end
		task.wait(0.25)
	end
end)

-- exposed for the offline tests
_G.CelularTeste = {
	open = openPhone, close = closePhone, isOpen = function() return isOpen end, phone = phone, pages = pages, opens = opens,
	apps = appButtons, badges = badges, sliders = sliders, cam = cam, camPanel = camPanel, applyCamera = applyCamera,
	weather = function() return weather end, setWeather = function(k) weather = k applyWeather() end, rain = function() return rainPart end,
	places = places, startGps = startGps, gps = function() return gps end, stopGps = stopGps, keysBody = keysBody, gpsBody = gpsBody,
	alerts = alerts, hideUi = hideUiBtn, backTap = backTap, reset = resetCamera, fx = { dof = dofFx, blur = blurFx, cc = ccFx },
	landscape = function() return landscape end, fit = fit, distanceText = distanceText,
}
