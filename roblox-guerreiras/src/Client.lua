-- Guerreiras Estelares: K-Pop vs Demônios — client (StarterPlayerScripts).
-- HUD (team, boss bar, wave/mission, combo, energy + TRANSFORMAR, abilities, forms,
-- upgrades), input (buttons + keys), animations, dashes, and all the light and particle
-- effects the server announces.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")

local plr = Players.LocalPlayer
local G = require(ReplicatedStorage:WaitForChild("Guerreiras"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Habilidade = Remotes:WaitForChild("Habilidade")
local Transformar = Remotes:WaitForChild("Transformar")
local EscolherForma = Remotes:WaitForChild("EscolherForma")
local Melhorar = Remotes:WaitForChild("Melhorar")
local Efeito = Remotes:WaitForChild("Efeito")
local Aviso = Remotes:WaitForChild("Aviso")
local Fala = Remotes:WaitForChild("Fala")
local PasseRemote = Remotes:WaitForChild("Passe")
local Teleportar = Remotes:WaitForChild("Teleportar")
local AbrirPainel = Remotes:WaitForChild("AbrirPainel")

local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function now() return workspace:GetServerTimeNow() end
local PINK, GOLD, RED = rgb(255, 90, 200), rgb(255, 210, 90), rgb(255, 60, 90)

-- ---------------------------------------------------------------- sound
local music = Instance.new("Sound")
music.Name = "MusicaGuerreiras"
music.SoundId = "rbxassetid://1838028467"
music.Looped = true
music.Volume = 0.3
music.Parent = SoundService
pcall(function() music:Play() end)
local SONS = {
	golpe = { "rbxasset://sounds/swordslash.wav", 1.1, 0.7 },
	estrela = { "rbxasset://sounds/electronicpingshort.wav", 0.9, 0.8 },
	sombra = { "rbxasset://sounds/swordlunge.wav", 0.8, 0.8 },
	transformar = { "rbxasset://sounds/electronicpingshort.wav", 0.6, 1 },
	clique = { "rbxasset://sounds/button.wav", 1, 0.5 },
	explosao = { "rbxasset://sounds/swordlunge.wav", 0.5, 0.9 },
}
local sfx = {}
for k, v in pairs(SONS) do
	local s = Instance.new("Sound")
	s.Name = "Som_" .. k
	s.SoundId = v[1]
	s.PlaybackSpeed = v[2]
	s.Volume = v[3]
	s.Parent = SoundService
	sfx[k] = s
end
local function cfgGet(key)
	local v = plr:GetAttribute("Cfg_" .. key)
	if v == nil then return key ~= "qualidade" and true or "alta" end
	return v
end
local function tocar(k)
	if not cfgGet("sons") then return end
	local s = sfx[k]
	if s then pcall(function() s:Play() end) end
end

-- ---------------------------------------------------------------- GUI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "HUDGuerreiras"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = plr:WaitForChild("PlayerGui")
local scales = {}
local function holder(anchor, pos, size)
	local f = Instance.new("Frame")
	f.AnchorPoint = anchor
	f.Position = pos
	f.Size = size
	f.BackgroundTransparency = 1
	f.Parent = gui
	local s = Instance.new("UIScale")
	s.Parent = f
	table.insert(scales, s)
	return f
end
local function rescale()
	local cam = workspace.CurrentCamera
	local h = cam and cam.ViewportSize.Y or 600
	for _, s in ipairs(scales) do s.Scale = math.clamp(h / 560, 0.62, 1.4) end
end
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
	f.BackgroundColor3 = col or rgb(20, 12, 36)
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
	t.TextStrokeTransparency = 0.4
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

-- ---------------------------------------------------------------- team list (top left)
local teamBox = holder(Vector2.new(0, 0), UDim2.new(0, 10, 0, 6), UDim2.new(0, 240, 0, 200))
local teamLayout = Instance.new("UIListLayout")
teamLayout.Padding = UDim.new(0, 4)
teamLayout.Parent = teamBox
local teamRows = {}
local function teamRow(p)
	local r = frame(teamBox, UDim2.new(1, 0, 0, 44), UDim2.new(), rgb(24, 14, 40), 0.2)
	corner(r, 10)
	local st = stroke(r, PINK, 2)
	local icon = label(r, "✨", UDim2.new(0, 36, 0, 36), UDim2.new(0, 4, 0, 4), rgb(255, 255, 255))
	local name = label(r, p.DisplayName, UDim2.new(1, -50, 0, 18), UDim2.new(0, 44, 0, 2), rgb(255, 255, 255), Enum.Font.GothamBold)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local back = frame(r, UDim2.new(1, -52, 0, 16), UDim2.new(0, 44, 0, 23), rgb(10, 6, 20), 0)
	corner(back, 8)
	local bar = frame(back, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(80, 230, 120), 0)
	corner(bar, 8)
	local hp = label(back, "HP 100%", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.GothamBold)
	teamRows[p] = { row = r, stroke = st, icon = icon, bar = bar, hp = hp }
end
local function refreshTeam()
	for p, row in pairs(teamRows) do
		if not p.Parent then row.row:Destroy() teamRows[p] = nil end
	end
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		n = n + 1
		if n <= 4 then
			if not teamRows[p] then teamRow(p) end
			local row = teamRows[p]
			local f = G.FORMAS[p:GetAttribute("Forma") or "luz"] or G.FORMAS.luz
			row.icon.Text = f.icone
			row.stroke.Color = f.cor
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local frac = hum and math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1) or 0
			row.bar.Size = UDim2.new(frac, 0, 1, 0)
			row.bar.BackgroundColor3 = frac > 0.5 and rgb(80, 230, 120) or (frac > 0.25 and rgb(255, 200, 60) or rgb(255, 70, 70))
			row.hp.Text = "HP " .. math.floor(frac * 100 + 0.5) .. "%" .. ((p:GetAttribute("TransformadaAte") or 0) > now() and "  ✦" or "")
		end
	end
end

-- ---------------------------------------------------------------- boss bar / wave status (top centre)
local topBox = holder(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6), UDim2.new(0, 460, 0, 64))
local bossFrame = frame(topBox, UDim2.new(1, 0, 0, 58), UDim2.new(), rgb(40, 6, 20), 0.1)
corner(bossFrame, 12)
stroke(bossFrame, RED, 3)
local bossName = label(bossFrame, "👹 Demônio Supremo", UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 3), rgb(255, 255, 255))
local bossBack = frame(bossFrame, UDim2.new(1, -16, 0, 24), UDim2.new(0, 8, 0, 28), rgb(20, 4, 10), 0)
corner(bossBack, 8)
local bossBar = frame(bossBack, UDim2.new(1, 0, 1, 0), UDim2.new(), RED, 0)
corner(bossBar, 8)
gradient(bossBar, rgb(255, 60, 90), rgb(180, 20, 60), 0)
local bossHP = label(bossBack, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.GothamBold)
bossFrame.Visible = false
local waveFrame = frame(topBox, UDim2.new(0, 330, 0, 40), UDim2.new(0.5, -165, 0, 0), rgb(24, 12, 42), 0.1)
corner(waveFrame, 12)
stroke(waveFrame, PINK, 2)
local waveText = label(waveFrame, "", UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), rgb(255, 255, 255))

-- mission (top right)
local missionBox = holder(Vector2.new(1, 0), UDim2.new(1, -10, 0, 52), UDim2.new(0, 240, 0, 70))
local mission = frame(missionBox, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(24, 12, 42), 0.15)
corner(mission, 12)
stroke(mission, rgb(170, 90, 255), 2)
local missionTitle = label(mission, "◆ Missão Principal", UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 4), rgb(220, 160, 255))
missionTitle.TextXAlignment = Enum.TextXAlignment.Left
local missionText = label(mission, "", UDim2.new(1, -16, 0, 38), UDim2.new(0, 8, 0, 28), rgb(255, 255, 255), Enum.Font.GothamBold)
missionText.TextXAlignment = Enum.TextXAlignment.Left

-- combo (right)
local comboBox = holder(Vector2.new(0, 0.5), UDim2.new(0.24, 0, 0.42, 0), UDim2.new(0, 200, 0, 90))
local comboText = label(comboBox, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 70, 90))
comboText.TextStrokeTransparency = 0
comboText.Rotation = -8

-- coins and gems (left, under the team)
local moneyBox = holder(Vector2.new(0, 1), UDim2.new(0, 10, 0.5, 0), UDim2.new(0, 230, 0, 40))
local moneyFrame = frame(moneyBox, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(24, 12, 42), 0.15)
corner(moneyFrame, 12)
stroke(moneyFrame, GOLD, 2)
local moneyText = label(moneyFrame, "🪙 0   💎 0", UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), GOLD)
moneyText.TextXAlignment = Enum.TextXAlignment.Left
local function refreshMoney()
	moneyText.Text = "🪙 " .. G.formatar(plr:GetAttribute("Moedas") or 0) .. "   <font color=\"#8fe8ff\">💎 " .. G.formatar(plr:GetAttribute("Gemas") or 0) .. "</font>"
end

-- the menu: one ☰ button (top right, under the mission panel) that opens a grid in the middle
local menuToggleBox = holder(Vector2.new(1, 0), UDim2.new(1, -10, 0, 128), UDim2.new(0, 60, 0, 56))
local menuToggle = button(menuToggleBox, '<font size="24">☰</font>\n<font size="11">Menu</font>', UDim2.new(0, 60, 0, 56), UDim2.new(), rgb(120, 50, 200))
menuToggle.TextScaled = false
menuToggle.TextSize = 11
stroke(menuToggle, rgb(255, 255, 255), 2)
local menuBadge = frame(menuToggle, UDim2.new(0, 18, 0, 18), UDim2.new(1, -12, 0, -6), rgb(255, 50, 80), 0)
corner(menuBadge, 9)
label(menuBadge, "!", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255))
menuBadge.Visible = false
local menuBox = holder(Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 410, 0, 170))
menuBox.ZIndex = 55
menuBox.Visible = false
local menuBg = frame(menuBox, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(22, 12, 40), 0.05)
corner(menuBg, 16)
stroke(menuBg, PINK, 3)
local menuGrid = Instance.new("UIGridLayout")
menuGrid.CellSize = UDim2.new(0, 70, 0, 70)
menuGrid.CellPadding = UDim2.new(0, 8, 0, 8)
menuGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
menuGrid.VerticalAlignment = Enum.VerticalAlignment.Center
menuGrid.SortOrder = Enum.SortOrder.LayoutOrder
menuGrid.Parent = menuBg
menuToggle.MouseButton1Click:Connect(function() menuBox.Visible = not menuBox.Visible end)
local badges = {}
local menuN = 0
local function menuButton(key, emoji, text, col)
	menuN = menuN + 1
	local b = button(menuBg, '<font size="28">' .. emoji .. '</font>\n<font size="12">' .. text .. "</font>", UDim2.new(0, 70, 0, 70), UDim2.new(), col)
	b.LayoutOrder = menuN
	b.MouseButton1Click:Connect(function() menuBox.Visible = false end)
	b.TextScaled = false
	b.TextSize = 12
	b.TextWrapped = true
	stroke(b, rgb(255, 255, 255), 1.5)
	local badge = frame(b, UDim2.new(0, 18, 0, 18), UDim2.new(1, -12, 0, -6), rgb(255, 50, 80), 0)
	corner(badge, 9)
	label(badge, "!", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255))
	badge.Visible = false
	badges[key] = badge
	return b
end
local charBtn = menuButton("personagens", "👑", "Guerreiras", rgb(150, 60, 220))
local missBtn = menuButton("missoes", "📜", "Missões", rgb(60, 120, 230))
local dailyBtn = menuButton("diaria", "🎁", "Prêmios", rgb(230, 90, 60))
local shopBtn = menuButton("loja", "🛒", "Loja", rgb(230, 70, 150))
local passBtn = menuButton("passe", "🎫", "Passe", rgb(220, 160, 30))
local mapsBtn = menuButton("mapas", "🗺️", "Mapas", rgb(40, 150, 200))
local conqBtn = menuButton("conquistas", "🏆", "Conquistas", rgb(200, 150, 40))
local rankBtn = menuButton("ranking", "📊", "Ranking", rgb(60, 160, 120))
local cfgBtn = menuButton("config", "⚙️", "Config", rgb(90, 90, 110))

-- toasts
local toastBox = holder(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 74), UDim2.new(0, 440, 0, 130))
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
	local f = frame(toastBox, UDim2.new(1, 0, 0, 36), UDim2.new(), rgb(20, 12, 36), 0.15)
	f.LayoutOrder = toastN
	corner(f, 10)
	stroke(f, col or PINK, 2)
	local t = label(f, msg, UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), col or rgb(255, 255, 255), Enum.Font.GothamBold)
	task.delay(3.8, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.45)
			f:Destroy()
		end
	end)
end
Aviso.OnClientEvent:Connect(function(msg, col) toast(tostring(msg), typeof(col) == "Color3" and col or nil) end)

-- boss dialogue (bottom centre)
local talkBox = holder(Vector2.new(0.5, 1), UDim2.new(0.42, 0, 1, -10), UDim2.new(0, 430, 0, 84))
local talk = frame(talkBox, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(30, 6, 16), 0.08)
corner(talk, 12)
stroke(talk, RED, 2)
label(talk, "👹", UDim2.new(0, 70, 0, 70), UDim2.new(0, 7, 0, 7), rgb(255, 255, 255))
local talkWho = label(talk, "", UDim2.new(1, -92, 0, 22), UDim2.new(0, 84, 0, 6), rgb(255, 80, 100))
talkWho.TextXAlignment = Enum.TextXAlignment.Left
local talkText = label(talk, "", UDim2.new(1, -92, 0, 46), UDim2.new(0, 84, 0, 30), rgb(255, 255, 255), Enum.Font.GothamBold)
talkText.TextXAlignment = Enum.TextXAlignment.Left
talkBox.Visible = false
local talkN = 0
Fala.OnClientEvent:Connect(function(who, text)
	talkN = talkN + 1
	local n = talkN
	talkWho.Text = tostring(who) .. ":"
	talkText.Text = tostring(text)
	talkBox.Visible = true
	task.delay(5, function() if talkN == n then talkBox.Visible = false end end)
end)

-- ---------------------------------------------------------------- abilities (bottom right, left of the jump button)
local abBox = holder(Vector2.new(1, 1), UDim2.new(1, -112, 1, -8), UDim2.new(0, 300, 0, 246))
local function abButton(id, x, y, size, col)
	local h = G.HAB[id]
	local b = button(abBox, "", UDim2.new(0, size, 0, size), UDim2.new(0, x, 0, y), col)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	stroke(b, rgb(255, 255, 255), 2)
	gradient(b, col:Lerp(rgb(255, 255, 255), 0.25), col:Lerp(rgb(0, 0, 0), 0.35), 90)
	local ic = label(b, h.icone, UDim2.new(0.6, 0, 0.42, 0), UDim2.new(0.2, 0, 0.08, 0), rgb(255, 255, 255))
	local nm = label(b, h.nome, UDim2.new(0.86, 0, 0.26, 0), UDim2.new(0.07, 0, 0.55, 0), rgb(255, 255, 255), Enum.Font.GothamBold)
	local cdf = frame(b, UDim2.new(1, 0, 0, 0), UDim2.new(0, 0, 1, 0), rgb(0, 0, 0), 0.45)
	cdf.AnchorPoint = Vector2.new(0, 1)
	corner(cdf, size // 2)
	local cdt = label(b, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255))
	local _ = ic
	local _2 = nm
	return { b = b, cd = cdf, cdt = cdt }
end
local AB = {}
-- energy / TRANSFORMAR
local trBtn = button(abBox, "", UDim2.new(0, 290, 0, 46), UDim2.new(0, 5, 0, 0), rgb(60, 20, 90))
local trStroke = stroke(trBtn, PINK, 3)
local trFill = frame(trBtn, UDim2.new(0, 0, 1, 0), UDim2.new(), PINK, 0.2)
corner(trFill, 12)
gradient(trFill, rgb(255, 90, 200), rgb(140, 70, 255), 0)
local trText = label(trBtn, "", UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), rgb(255, 255, 255))
trText.ZIndex = 3
AB.luz = abButton("luz", 6, 56, 84, rgb(230, 60, 170))
AB.estrela = abButton("estrela", 106, 56, 84, rgb(40, 140, 230))
AB.sombra = abButton("sombra", 206, 56, 84, rgb(120, 50, 220))
AB.dash = abButton("dash", 6, 152, 80, rgb(70, 60, 110))
AB.bloqueio = abButton("bloqueio", 98, 152, 80, rgb(70, 60, 110))
AB.ultimate = abButton("ultimate", 194, 146, 96, rgb(160, 60, 255))


-- ---------------------------------------------------------------- effects
local Debris = game:GetService("Debris")
local fxFolder = Instance.new("Folder")
fxFolder.Name = "EfeitosLocais"
fxFolder.Parent = workspace
local function fxPart(props, life)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = fxFolder
	Debris:AddItem(p, life or 2)
	return p
end
local function tween(o, t, goal, style)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function burst(pos, col, n, speed, size, life, tex)
	local p = fxPart({ Size = V(0.2, 0.2, 0.2), Position = pos, Transparency = 1 }, (life or 1) + 0.5)
	local att = Instance.new("Attachment")
	att.Parent = p
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = tex or G.TEX.brilho
	pe.RotSpeed = NumberRange.new(-180, 180)
	pe.Color = ColorSequence.new(col, rgb(255, 255, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new((speed or 20) * 0.5, speed or 20)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new((life or 1) * 0.5, life or 1)
	pe.Drag = 3
	pe.Rate = 0
	pe.Parent = att
	pe:Emit(math.floor((n or 30) * (cfgGet("qualidade") == "baixa" and 0.4 or 1)))
	return p
end
local function flatRing(pos, dia, col, life, grow, th)
	local r = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(th or 0.3, dia, dia), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Transparency = 0.15 }, life + 0.1)
	tween(r, life, { Size = V(th or 0.3, dia * (grow or 2), dia * (grow or 2)), Transparency = 1 })
	return r
end
local function shake(power, time)
	local cam = workspace.CurrentCamera
	if not cam or not cfgGet("tremor") then return end
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		if e > time then con:Disconnect() return end
		local k = power * (1 - e / time)
		cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
	end)
end
local function nearMe(pos, d)
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp and (hrp.Position - pos).Magnitude < (d or 60)
end
local function screenFlash(col, t)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 1, 0)
	f.BackgroundColor3 = col
	f.BackgroundTransparency = 0.35
	f.BorderSizePixel = 0
	f.ZIndex = 20
	f.Parent = gui
	tween(f, t or 0.6, { BackgroundTransparency = 1 })
	Debris:AddItem(f, (t or 0.6) + 0.1)
end
local function bigTitle(text, col)
	local t = label(gui, text, UDim2.new(0.8, 0, 0.16, 0), UDim2.new(0.1, 0, 0.3, 0), col)
	t.TextStrokeTransparency = 0
	t.ZIndex = 21
	local s = Instance.new("UIScale")
	s.Scale = 0.4
	s.Parent = t
	tween(s, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(1.6, function() tween(t, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 }) end)
	Debris:AddItem(t, 2.3)
end

-- ribbons of light: invisible points that orbit a centre and leave glowing trails
local function ribbon(col1, col2, life, width)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = V(0.2, 0.2, 0.2)
	p.Parent = fxFolder
	local a0 = Instance.new("Attachment")
	a0.Position = V(0, (width or 0.7) / 2, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = V(0, -(width or 0.7) / 2, 0)
	a1.Parent = p
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = ColorSequence.new(col1, col2)
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.FaceCamera = true
	tr.Lifetime = life or 0.4
	tr.MinLength = 0.05
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	tr.Parent = p
	return p
end
-- spirals of ribbons around something for a while: getCentre() -> Vector3 (or nil to stop)
local function swirl(getCentre, cols, duration, opts)
	opts = opts or {}
	local n = opts.n or 3
	if cfgGet("qualidade") == "baixa" then n = math.max(1, math.floor(n / 2)) end
	local parts = {}
	for k = 1, n do parts[k] = ribbon(cols[(k - 1) % #cols + 1], cols[k % #cols + 1], opts.life or 0.45, opts.width or 0.8) end
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		local c = getCentre()
		if not c or (duration and e > duration) then
			con:Disconnect()
			for _, p in ipairs(parts) do Debris:AddItem(p, 0.6) end
			return
		end
		for k, p in ipairs(parts) do
			local a = e * (opts.speed or 7) + k * math.pi * 2 / n
			local r = (opts.r or 3.2) + math.sin(e * 2 + k) * (opts.wobble or 0.5)
			local h
			if opts.rise then
				h = ((e * (opts.rise or 1) + k / n) % 1) * (opts.height or 7) - 3
			else
				h = math.sin(e * 2.3 + k * 2) * (opts.height or 2.5)
			end
			p.CFrame = CFrame.new(c + V(math.cos(a) * r, h, math.sin(a) * r))
		end
	end)
	return con
end
-- a rotating magic circle on the ground
local function magicCircle(pos, dia, col, duration)
	local parts = {}
	for k = 0, 11 do
		parts[#parts + 1] = fxPart({ Size = V(dia * math.pi / 12 * 1.05, 0.08, 0.35), Color = col, Transparency = 0.1 }, duration + 0.5)
	end
	for k = 0, 4 do
		parts[#parts + 1] = fxPart({ Size = V(0.3, 0.08, dia * 0.95), Color = col:Lerp(rgb(255, 255, 255), 0.4), Transparency = 0.2 }, duration + 0.5)
	end
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		if e > duration then
			con:Disconnect()
			for _, p in ipairs(parts) do if p.Parent then tween(p, 0.4, { Transparency = 1 }) end end
			return
		end
		local grow = math.min(1, e * 4)
		for i, p in ipairs(parts) do
			if i <= 12 then
				local a = (i - 1) / 12 * math.pi * 2 + e * 1.2
				p.CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.15, dia / 2 * grow)
			else
				local a = (i - 13) / 5 * math.pi * 2 - e * 0.8
				-- a star drawn with 5 lines
				p.CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(dia * 0.15 * grow, 0.16, 0) * CFrame.Angles(0, math.rad(18), 0)
				p.Size = V(0.3, 0.08, dia * 0.8 * grow)
			end
		end
	end)
end
-- a light trail on the hand while a slash animation plays
local function handTrail(char, col, time)
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	if not hand then return end
	local tr = hand:FindFirstChild("RastroLuz")
	if not tr then
		local a0 = Instance.new("Attachment")
		a0.Name = "RastroA"
		a0.Position = V(0, -0.2, 0)
		a0.Parent = hand
		local a1 = Instance.new("Attachment")
		a1.Name = "RastroB"
		a1.Position = V(0, -2.4, 0)
		a1.Parent = hand
		tr = Instance.new("Trail")
		tr.Name = "RastroLuz"
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Lifetime = 0.25
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		tr.Enabled = false
		tr.Parent = hand
	end
	tr.Color = ColorSequence.new(col, rgb(255, 255, 255))
	tr.Enabled = true
	task.delay(time or 0.35, function() if tr.Parent then tr.Enabled = false end end)
end
local function charOf(p) return p and p.Character end
local function hrpPos(p)
	local c = charOf(p)
	local h = c and c:FindFirstChild("HumanoidRootPart")
	return h and h.Position
end

local FX = {}
FX.dano = function(d)
	local p = fxPart({ Size = V(0.2, 0.2, 0.2), Position = d.pos + V((math.random() - 0.5) * 2, 0, 0), Transparency = 1 }, 1.2)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 110, 0, 46)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = p
	local t = label(bb, d.critico and ("💥" .. tostring(d.valor) .. "!") or tostring(d.valor), UDim2.new(1, 0, 1, 0), UDim2.new(), d.critico and rgb(255, 230, 80) or (typeof(d.cor) == "Color3" and d.cor:Lerp(rgb(255, 255, 255), 0.3) or rgb(255, 255, 255)))
	t.TextStrokeTransparency = 0
	if d.critico then bb.Size = UDim2.new(0, 160, 0, 66) end
	if nearMe(d.pos, 90) then
		burst(d.pos, typeof(d.cor) == "Color3" and d.cor or rgb(255, 255, 255), d.critico and 22 or 10, 18, 0.5, 0.35)
	end
	local alvo = d.alvo
	if typeof(alvo) == "Instance" and alvo.Parent and not alvo:FindFirstChild("Acerto") then
		local h = Instance.new("Highlight")
		h.Name = "Acerto"
		h.FillColor = rgb(255, 255, 255)
		h.FillTransparency = 0.25
		h.OutlineTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = alvo
		Debris:AddItem(h, 0.1)
	end
	tween(p, 1, { Position = p.Position + V(0, 5, 0) })
	task.delay(0.5, function() tween(t, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 }) end)
end
FX.luz = function(d)
	-- a glowing crescent slash in front; the 3rd hit of the combo is a big finisher
	local o, dir = d.pos, d.dir
	local col = G.FORMAS.luz.cor
	local golpe = d.golpe or 1
	local tilt = golpe == 1 and math.rad(-25) or (golpe == 2 and math.rad(25) or 0)
	local base = CFrame.lookAt(o, o + dir) * CFrame.Angles(0, 0, tilt)
	handTrail(charOf(d.plr), col, 0.35)
	if golpe == 3 then
		local fin = CFrame.lookAt(o, o + dir)
		for k = 0, 2 do
			local wave = fxPart({ Size = V(k == 1 and 22 or 16, 0.5, 1.4), CFrame = fin * CFrame.new(0, -1.5 + k * 1.2, -3), Color = k == 1 and G.FORMAS.luz.cor2 or col, Transparency = 0.05 }, 0.8)
			tween(wave, 0.45, { CFrame = fin * CFrame.new(0, -1.5 + k * 1.2, -22), Size = V(30, 0.3, 0.6), Transparency = 1 })
		end
		flatRing(o - V(0, 2.5, 0), 6, G.FORMAS.luz.cor2, 0.5, 5, 0.5)
		burst(o + dir * 10, G.FORMAS.luz.cor2, 50, 30, 0.9, 0.8)
		if nearMe(o, 60) then shake(0.7, 0.3) end
	end
	for i = -4, 4 do
		local a = i * 0.22
		local seg = fxPart({ Size = V(0.4, d.transf and 1.4 or 0.8, 3), CFrame = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -4), Color = i % 2 == 0 and col or G.FORMAS.luz.cor2, Transparency = 0.05 }, 0.5)
		tween(seg, 0.35, { CFrame = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -14), Transparency = 1 })
	end
	burst(o + dir * 8, col, 18, 18, 0.6, 0.6)
	if nearMe(o, 80) then tocar("golpe") end
end
FX.estrela = function(d)
	local p = d.pos + V(0, 2, 0)
	local col = G.FORMAS.estrela.cor
	-- a light beam from the warrior to the point, then a star burst
	local from = d.from or p
	local mid = (from + p) / 2
	local beam = fxPart({ Size = V(0.5, 0.5, (p - from).Magnitude), CFrame = CFrame.lookAt(mid, p), Color = G.FORMAS.estrela.cor2 }, 0.4)
	tween(beam, 0.3, { Transparency = 1 })
	for k = 0, 4 do
		local spike = fxPart({ Size = V(1.2, 1.2, 4), CFrame = CFrame.new(p) * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(0, 0, -2), Color = col }, 0.8)
		tween(spike, 0.45, { Size = V(1.6, 1.6, d.transf and 26 or 18), CFrame = CFrame.new(p) * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(0, 0, d.transf and -13 or -9), Transparency = 1 })
		local up = fxPart({ Size = V(1, 1, 4), CFrame = CFrame.new(p) * CFrame.Angles(math.rad(90), k * math.pi * 2 / 5, 0), Color = G.FORMAS.estrela.cor2, Transparency = 0.3 }, 0.8)
		tween(up, 0.5, { Size = V(1, 1, 14), Transparency = 1 })
	end
	local sphere = fxPart({ Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = p, Color = col, Transparency = 0.2 }, 0.6)
	tween(sphere, 0.45, { Size = V(22, 22, 22), Transparency = 1 })
	flatRing(d.pos + V(0, 0.3, 0), 6, col, 0.5, 4)
	magicCircle(d.pos, 12, G.FORMAS.estrela.cor2, 0.6)
	burst(p, col, 40, 30, 0.9, 0.8)
	if nearMe(p, 90) then tocar("estrela") end
end
FX.sombra = function(d)
	local from, to = d.from, d.to
	local seg = to - from
	local n = math.max(2, math.floor(seg.Magnitude / 3))
	for i = 0, n do
		local p = from + seg * (i / n)
		local s = fxPart({ Shape = Enum.PartType.Ball, Size = V(3.5, 3.5, 3.5), Position = p + V(0, 1, 0), Color = i % 2 == 0 and G.FORMAS.sombra.cor or rgb(30, 10, 50), Transparency = 0.3 }, 0.8)
		task.delay(i * 0.02, function() tween(s, 0.6, { Size = V(0.5, 7, 0.5), Transparency = 1 }) end)
	end
	local slash = fxPart({ Size = V(0.5, 6, seg.Magnitude + 4), CFrame = CFrame.lookAt((from + to) / 2 + V(0, 2, 0), to + V(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(35)), Color = G.FORMAS.sombra.cor, Transparency = 0.1 }, 0.6)
	tween(slash, 0.4, { Transparency = 1, Size = V(0.2, 9, seg.Magnitude + 8) })
	burst(to + V(0, 2, 0), G.FORMAS.sombra.cor, 30, 22, 1, 0.8)
	burst(to + V(0, 1, 0), rgb(40, 10, 70), 16, 8, 3, 1.2, G.TEX.fumaca)
	handTrail(charOf(d.plr), G.FORMAS.sombra.cor, 0.4)
	if nearMe(to, 80) then tocar("sombra") end
end
FX.dash = function(d)
	for i = 0, 3 do
		flatRing(d.pos - d.dir * i * 2 + V(0, 1, 0), 3, d.cor or PINK, 0.35, 2.5)
	end
end
FX.escudo = function(d)
	local p = d.plr
	local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local s = Instance.new("Part")
	s.Shape = Enum.PartType.Ball
	s.Size = V(9, 9, 9)
	s.Material = Enum.Material.ForceField
	s.Color = d.cor or PINK
	s.CanCollide = false
	s.CanQuery = false
	s.CanTouch = false
	s.Massless = true
	s.CastShadow = false
	s.CFrame = hrp.CFrame
	s.Parent = fxFolder
	local w = Instance.new("WeldConstraint")
	w.Part0 = hrp
	w.Part1 = s
	w.Parent = s
	Debris:AddItem(s, d.dura or 1.5)
end
FX.bloqueado = function(d) burst(d.pos + V(0, 2, 0), rgb(200, 230, 255), 14, 14, 0.5, 0.4) end
FX.transformar = function(d)
	local p0 = d.pos
	local col, col2 = d.cor or PINK, d.cor2 or GOLD
	-- a pillar of light, spinning rings around the warrior, sparkles and a flash
	local pillar = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(120, 3, 3), CFrame = CFrame.new(p0 + V(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = col2, Transparency = 0.1 }, 2.2)
	tween(pillar, 0.5, { Size = V(120, 14, 14) })
	task.delay(1.2, function() tween(pillar, 0.8, { Size = V(120, 0.5, 0.5), Transparency = 1 }) end)
	local rings = {}
	for k = 1, 3 do
		rings[k] = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(0.4, 8 + k * 2, 8 + k * 2), Color = k == 2 and col2 or col, Transparency = 0.35 }, 2)
	end
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		local who = d.plr and d.plr.Character and d.plr.Character:FindFirstChild("HumanoidRootPart")
		local c = who and who.Position or p0
		if e > 1.8 then con:Disconnect() return end
		for k, r in ipairs(rings) do
			if r.Parent then
				r.CFrame = CFrame.new(c + V(0, -1 + k * 1.4 + math.sin(e * 3 + k) * 0.8, 0)) * CFrame.Angles(e * (3 + k), e * (2 + k * 1.5), math.rad(90) + k)
				r.Transparency = 0.35 + math.max(0, e - 1.2) * 1.1
			end
		end
	end)
	-- ribbons of light spiralling up around her, a magic circle under her feet
	swirl(function() return hrpPos(d.plr) or p0 end, { col, col2, rgb(255, 255, 255) }, 2.4, { n = 5, r = 3.6, speed = 9, rise = 0.9, height = 9, life = 0.5, width = 1 })
	magicCircle(p0 - V(0, 2.6, 0), 18, col2, 2.4)
	task.delay(1.9, function()
		local c = hrpPos(d.plr) or p0
		burst(c, col, 80, 40, 1.1, 1.4)
		burst(c, col2, 60, 28, 0.8, 1.2)
		flatRing(c - V(0, 2.5, 0), 6, col2, 0.8, 7)
		local sphere = fxPart({ Shape = Enum.PartType.Ball, Size = V(4, 4, 4), Position = c, Color = rgb(255, 255, 255), Transparency = 0.1 }, 0.8)
		tween(sphere, 0.5, { Size = V(30, 30, 30), Transparency = 1 })
	end)
	-- she floats while the magic happens (only her own client moves her)
	if d.plr == plr then
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local att = Instance.new("Attachment")
			att.Parent = hrp
			local lv = Instance.new("LinearVelocity")
			lv.Attachment0 = att
			lv.MaxForce = 1e6
			lv.VectorVelocity = V(0, 7, 0)
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.Parent = att
			task.delay(0.7, function() if lv.Parent then lv.VectorVelocity = V(0, 0, 0) end end)
			Debris:AddItem(att, 2)
		end
	end
	if d.plr == plr then
		task.delay(1.9, function()
			screenFlash(col, 0.9)
			bigTitle("✨ " .. string.upper(d.nome or "TRANSFORMAÇÃO") .. "! ✨", col2)
			shake(0.8, 0.6)
		end)
	end
	if nearMe(p0, 120) then tocar("transformar") end
end
FX.ultimate = function(d)
	local p0 = d.pos
	local col, col2 = d.cor or PINK, d.cor2 or GOLD
	local crown = {}
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2
		crown[k] = fxPart({ Size = V(2, 1, 2), CFrame = CFrame.new(p0 + V(math.cos(a) * 14, 0, math.sin(a) * 14)), Color = k % 2 == 0 and col or col2, Transparency = 0.1 }, 2.4)
		tween(crown[k], 0.6, { Size = V(2, 36, 2), CFrame = CFrame.new(p0 + V(math.cos(a) * 14, 18, math.sin(a) * 14)) }, Enum.EasingStyle.Back)
		task.delay(1.4, function() tween(crown[k], 0.6, { Transparency = 1 }) end)
	end
	swirl(function() return p0 + V(0, 2, 0) end, { col, col2 }, 1.2, { n = 6, r = 12, speed = 6, rise = 1.2, height = 26, life = 0.6, width = 1.6, wobble = 2 })
	magicCircle(p0 + V(0, 0.2, 0), 40, col2, 1.6)
	local pillar = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(140, 6, 6), CFrame = CFrame.new(p0 + V(0, 70, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 250, 230), Transparency = 0.2 }, 2.4)
	tween(pillar, 0.9, { Size = V(140, 26, 26) })
	task.delay(0.9, function()
		tween(pillar, 0.8, { Transparency = 1 })
		local wave = fxPart({ Shape = Enum.PartType.Ball, Size = V(6, 6, 6), Position = p0 + V(0, 2, 0), Color = col2, Transparency = 0.2 }, 1.2)
		tween(wave, 0.7, { Size = V(68, 68, 68), Transparency = 1 })
		flatRing(p0 + V(0, 0.4, 0), 10, col, 0.9, 7, 0.6)
		burst(p0 + V(0, 4, 0), col2, 90, 50, 1.2, 1.4)
		if nearMe(p0, 140) then shake(1.4, 0.8) tocar("explosao") end
	end)
	if nearMe(p0, 140) then bigTitle("👑 ULTIMATE de " .. tostring(d.nome) .. "! 👑", col2) end
end
FX.escolha = function(d) burst(d.pos + V(0, 4, 0), d.cor, 40, 20, 0.8, 1) flatRing(d.pos + V(0, 2.5, 0), 10, d.cor, 0.6, 2) end
FX.surgir = function(d)
	burst(d.pos + V(0, 3, 0), rgb(120, 0, 160), 30, 14, 1.4, 1)
	burst(d.pos + V(0, 2, 0), rgb(60, 0, 80), 12, 6, 4, 1.4, G.TEX.fumaca)
	flatRing(d.pos + V(0, 0.4, 0), 4, rgb(255, 40, 140), 0.6, 3)
end
FX.morte = function(d)
	burst(d.pos + V(0, 2, 0), rgb(255, 60, 200), d.bruto and 70 or 40, 26, 1, 1)
	local s = fxPart({ Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = d.pos, Color = rgb(255, 120, 230), Transparency = 0.2 }, 0.5)
	tween(s, 0.35, { Size = V(d.bruto and 16 or 10, d.bruto and 16 or 10, d.bruto and 16 or 10), Transparency = 1 })
end
FX.alerta = function(d)
	-- a red danger circle on the ground that fills up before the hit
	local edge = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(0.2, d.raio * 2, d.raio * 2), CFrame = CFrame.new(d.pos + V(0, 0.35, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 30, 50), Transparency = 0.6 }, d.tempo + 0.1)
	local fill = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(0.25, 1, 1), CFrame = CFrame.new(d.pos + V(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(255, 80, 60), Transparency = 0.35 }, d.tempo + 0.1)
	tween(fill, d.tempo, { Size = V(0.25, d.raio * 2, d.raio * 2) }, Enum.EasingStyle.Linear)
	local _ = edge
end
FX.explosao = function(d)
	local s = fxPart({ Shape = Enum.PartType.Ball, Size = V(3, 3, 3), Position = d.pos + V(0, 2, 0), Color = d.cor or rgb(255, 80, 60), Transparency = 0.1 }, 0.8)
	tween(s, 0.45, { Size = V(d.raio * 2.2, d.raio * 2.2, d.raio * 2.2), Transparency = 1 })
	burst(d.pos + V(0, 2, 0), d.cor or rgb(255, 80, 60), 40, 30, 1.2, 0.9)
	flatRing(d.pos + V(0, 0.4, 0), d.raio, rgb(255, 160, 80), 0.6, 2)
	if nearMe(d.pos, 50) then shake(0.9, 0.4) tocar("explosao") end
end
FX.garras = function(d)
	for k = -1, 1 do
		local slash = fxPart({ Size = V(1.2, 0.6, 56), CFrame = CFrame.new(d.pos + V(k * 8, 3, 0)) * CFrame.Angles(0, math.rad(60 + k * 8), 0), Color = rgb(255, 40, 80), Transparency = 0.05 }, 0.7)
		tween(slash, 0.5, { Transparency = 1, Size = V(3, 0.6, 64) })
	end
	burst(d.pos + V(0, 3, 0), rgb(255, 40, 80), 50, 40, 1.2, 0.8)
	if nearMe(d.pos, 60) then shake(1.2, 0.5) tocar("explosao") end
end
FX.orbe = function(d)
	local o = fxPart({ Shape = Enum.PartType.Ball, Size = V(4, 4, 4), Position = d.from, Color = rgb(255, 110, 40) }, d.dur + 0.2)
	local att = Instance.new("Attachment")
	att.Parent = o
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = G.TEX.fogo
	pe.Color = ColorSequence.new(rgb(255, 140, 40), rgb(255, 40, 100))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.3, 0.6)
	pe.Rate = 60
	pe.Speed = NumberRange.new(1, 3)
	pe.Parent = att
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 120, 40)
	l.Range = 16
	l.Brightness = 3
	l.Parent = o
	tween(o, d.dur, { Position = d.to }, Enum.EasingStyle.Linear)
end
FX.ataqueDemonio = function(d)
	local mid = (d.pos + d.alvo) / 2
	local s = fxPart({ Size = V(0.4, 0.3, d.bruto and 8 or 5), CFrame = CFrame.lookAt(mid, d.alvo) * CFrame.Angles(0, 0, math.rad(40)), Color = rgb(255, 50, 90), Transparency = 0.1 }, 0.4)
	tween(s, 0.25, { Transparency = 1 })
end
FX.chefeSurge = function(d)
	flatRing(V(d.pos.X, 0.5, d.pos.Z), 20, rgb(255, 30, 90), 1.2, 8, 1)
	burst(d.pos, rgb(160, 0, 200), 120, 50, 2, 2)
	shake(1.5, 1.2)
	screenFlash(rgb(200, 0, 40), 1)
	bigTitle("👹 DEMÔNIO SUPREMO 👹", rgb(255, 70, 90))
end
FX.chefeMorre = function(d)
	for k = 0, 6 do
		task.delay(k * 0.3, function()
			FX.explosao({ pos = d.pos * V(1, 0, 1) + V(math.random(-14, 14), math.random(0, 30), math.random(-8, 8)), raio = 10, cor = k % 2 == 0 and rgb(255, 60, 160) or GOLD })
		end)
	end
	task.delay(2.2, function()
		screenFlash(rgb(255, 240, 200), 1.2)
		bigTitle("🏆 VITÓRIA! 🏆", GOLD)
	end)
end
FX.nivel = function(d)
	local c = hrpPos(d.plr) or d.pos
	if not c then return end
	flatRing(c - V(0, 2.5, 0), 5, GOLD, 0.8, 4)
	burst(c, GOLD, 40, 20, 0.7, 1)
	swirl(function() return hrpPos(d.plr) end, { GOLD, rgb(255, 255, 255) }, 1.2, { n = 3, r = 2.4, speed = 10, rise = 1.2, height = 7, life = 0.4 })
	if d.plr == plr then
		bigTitle("⬆️ NÍVEL " .. tostring(d.nivel) .. "!", GOLD)
		tocar("estrela")
	end
end
FX.evolucao = function(d)
	local c = hrpPos(d.plr) or d.pos
	if not c then return end
	magicCircle(c - V(0, 2.6, 0), 22, d.cor2 or GOLD, 2.5)
	swirl(function() return hrpPos(d.plr) end, { d.cor or PINK, d.cor2 or GOLD, rgb(255, 255, 255) }, 2.5, { n = 6, r = 4, speed = 8, rise = 0.8, height = 12, life = 0.6, width = 1.2 })
	local pillar = fxPart({ Shape = Enum.PartType.Cylinder, Size = V(120, 10, 10), CFrame = CFrame.new(c + V(0, 58, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = d.cor2 or GOLD, Transparency = 0.2 }, 2.6)
	task.delay(1.8, function() tween(pillar, 0.7, { Transparency = 1, Size = V(120, 0.5, 0.5) }) end)
	task.delay(2.2, function() burst(hrpPos(d.plr) or c, d.cor or PINK, 90, 40, 1.1, 1.4) end)
	if d.plr == plr then
		task.delay(2.2, function()
			screenFlash(d.cor or PINK, 1)
			bigTitle("🌟 EVOLUÇÃO: " .. string.upper(tostring(d.estagio)) .. "! 🌟", d.cor2 or GOLD)
			shake(0.8, 0.6)
		end)
	end
end
FX.teleporte = function(d)
	task.delay(0.05, function()
		local c = hrpPos(d.plr)
		if not c then return end
		burst(c, rgb(120, 220, 255), 40, 20, 0.8, 0.8)
		flatRing(c - V(0, 2.5, 0), 4, rgb(255, 140, 230), 0.6, 4)
		if d.plr == plr then
			screenFlash(rgb(180, 140, 255), 0.6)
			local nomes = { saguao = "🏠 SAGUÃO", arena = "⚔️ ARENA DOS DEMÔNIOS", cidade = "🏙️ CIDADE ESTELAR" }
			if nomes[d.destino] then bigTitle(nomes[d.destino], rgb(255, 230, 255)) end
		end
	end)
end
FX.recompensa = function(d)
	if d.plr ~= plr then return end
	local c = hrpPos(plr)
	if c then burst(c + V(0, 2, 0), GOLD, 30, 16, 0.6, 1) end
	tocar("estrela")
end
Efeito.OnClientEvent:Connect(function(kind, d)
	local f = FX[kind]
	if f and type(d) == "table" then
		local ok, err = pcall(f, d)
		if not ok then warn("efeito " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)

-- ---------------------------------------------------------------- panels: warriors, missions, prizes, shop, achievements, ranking, event, settings
-- (inside a function: Luau allows at most 200 locals per function)
local openPanel = function() end -- set by buildPanels
local function buildPanels()
	local ResgatarMissao = Remotes:WaitForChild("ResgatarMissao")
	local ResgatarDiaria = Remotes:WaitForChild("ResgatarDiaria")
	local ResgatarPrincipal = Remotes:WaitForChild("ResgatarPrincipal")
	local Evoluir = Remotes:WaitForChild("Evoluir")
	local Configurar = Remotes:WaitForChild("Configurar")
	local ComprarBau = Remotes:WaitForChild("ComprarBau")
	local AuraRemote = Remotes:WaitForChild("Aura")
	local panels = {}
	local function modal(title, w, h)
		local m = holder(Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, w, 0, h))
		m.ZIndex = 60
		local f = frame(m, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(22, 12, 40), 0.03)
		corner(f, 18)
		stroke(f, PINK, 3)
		gradient(f, rgb(50, 20, 80), rgb(16, 10, 30))
		local t = label(f, title, UDim2.new(1, -80, 0, 36), UDim2.new(0, 16, 0, 8), rgb(255, 255, 255))
		t.TextXAlignment = Enum.TextXAlignment.Left
		local x = button(f, "✖", UDim2.new(0, 40, 0, 40), UDim2.new(1, -50, 0, 8), rgb(220, 50, 80))
		x.MouseButton1Click:Connect(function() m.Visible = false end)
		m.Visible = false
		table.insert(panels, m)
		return m, f, t
	end
	local function openOnly(m, refresh)
		menuBox.Visible = false
		local was = m.Visible
		for _, p in ipairs(panels) do p.Visible = false end
		m.Visible = not was
		if m.Visible and refresh then refresh() end
	end
	local function bar(parent, size, pos, col)
		local back = frame(parent, size, pos, rgb(10, 6, 20), 0)
		corner(back, 8)
		local fill = frame(back, UDim2.new(0, 0, 1, 0), UDim2.new(), col, 0)
		corner(fill, 8)
		local txt = label(back, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.GothamBold)
		return fill, txt
	end
	local function cfg(key)
		local v = plr:GetAttribute("Cfg_" .. key)
		if v == nil then return key ~= "qualidade" and true or "alta" end
		return v
	end
	local function curLevel()
		local f = plr:GetAttribute("Forma") or "luz"
		return plr:GetAttribute("Nivel_" .. f) or 1, plr:GetAttribute("XP_" .. f) or 0
	end

	-- the warriors: choose, level, evolution
	local charModal, charFrame = modal("👑 Selecionar Guerreira • Evolução", 640, 330)
	local charCards = {}
	for i, id in ipairs(G.ORDEM_FORMAS) do
		local f = G.FORMAS[id]
		local c = frame(charFrame, UDim2.new(0, 196, 0, 264), UDim2.new(0, 14 + (i - 1) * 208, 0, 54), rgb(30, 18, 50), 0)
		corner(c, 14)
		local st = stroke(c, f.cor, 2)
		gradient(c, f.cor:Lerp(rgb(20, 10, 30), 0.55), rgb(20, 10, 30))
		label(c, f.icone, UDim2.new(1, 0, 0, 46), UDim2.new(0, 0, 0, 6), rgb(255, 255, 255))
		label(c, G.GUERREIRAS[id].nome, UDim2.new(1, -12, 0, 22), UDim2.new(0, 6, 0, 52), f.cor2)
		local stage = label(c, "", UDim2.new(1, -12, 0, 18), UDim2.new(0, 6, 0, 76), rgb(255, 230, 150), Enum.Font.GothamBold)
		local xpFill, xpTxt = bar(c, UDim2.new(1, -20, 0, 16), UDim2.new(0, 10, 0, 98), f.cor)
		local info = label(c, "", UDim2.new(1, -16, 0, 50), UDim2.new(0, 8, 0, 118), rgb(240, 230, 255), Enum.Font.GothamBold)
		local pick = button(c, "ESCOLHER", UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 1, -82), f.cor)
		local evo = button(c, "", UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 1, -42), rgb(240, 160, 30))
		pick.MouseButton1Click:Connect(function() EscolherForma:FireServer(id) end)
		evo.MouseButton1Click:Connect(function()
			local ok, why = Evoluir:InvokeServer(id)
			if not ok then
				local msg = ({ nivel = "⬆️ Suba mais de nível com esta guerreira!", moedas = "🪙 Faltam moedas!", gemas = "💎 Faltam gemas! Faça missões.", max = "👑 Já está no máximo!" })[why]
				if msg then toast(msg, rgb(255, 160, 120)) end
			end
		end)
		charCards[id] = { stroke = st, stage = stage, xpFill = xpFill, xpTxt = xpTxt, info = info, pick = pick, evo = evo }
	end
	local function refreshChars()
		local cur = plr:GetAttribute("Forma") or "luz"
		local moedas, gemas = plr:GetAttribute("Moedas") or 0, plr:GetAttribute("Gemas") or 0
		for id, c in pairs(charCards) do
			local nivel = plr:GetAttribute("Nivel_" .. id) or 1
			local xp = plr:GetAttribute("XP_" .. id) or 0
			local est = plr:GetAttribute("Estagio_" .. id) or 0
			local e = G.ESTAGIOS[est + 1]
			c.stroke.Thickness = id == cur and 5 or 2
			c.pick.Text = id == cur and "✔ ATUAL" or "ESCOLHER"
			c.stage.Text = e.icone .. " " .. e.nome .. "  •  Nível " .. nivel
			local need = G.xpParaNivel(nivel)
			c.xpFill.Size = UDim2.new(nivel >= G.NIVEL_MAX and 1 or math.clamp(xp / need, 0, 1), 0, 1, 0)
			c.xpTxt.Text = nivel >= G.NIVEL_MAX and "NÍVEL MÁXIMO" or ("XP " .. xp .. " / " .. need)
			c.info.Text = G.FORMAS[id].desc .. "\nEvolução: +" .. math.floor((G.multEvolucao(est) - 1) * 100 + 0.5) .. "% de dano" .. (est >= 2 and " • asas de luz" or "")
			local nxt = G.ESTAGIOS[est + 2]
			if not nxt then
				c.evo.Text = "👑 LENDÁRIA"
				c.evo.BackgroundColor3 = rgb(90, 80, 100)
			elseif nivel < nxt.nivel then
				c.evo.Text = "Evoluir no nível " .. nxt.nivel
				c.evo.BackgroundColor3 = rgb(90, 80, 100)
			else
				c.evo.Text = "🌟 EVOLUIR 🪙" .. G.formatar(nxt.moedas) .. (nxt.gemas > 0 and (" 💎" .. nxt.gemas) or "")
				c.evo.BackgroundColor3 = (moedas >= nxt.moedas and gemas >= nxt.gemas) and rgb(240, 160, 30) or rgb(120, 90, 60)
			end
		end
	end

	-- missions: the main mission + 3 missions
	local missModal, missFrame = modal("📜 Missões", 560, 390)
	local princ = frame(missFrame, UDim2.new(1, -28, 0, 96), UDim2.new(0, 14, 0, 52), rgb(60, 14, 50), 0)
	corner(princ, 12)
	stroke(princ, GOLD, 2)
	local princTitle = label(princ, "", UDim2.new(1, -180, 0, 24), UDim2.new(0, 10, 0, 6), GOLD)
	princTitle.TextXAlignment = Enum.TextXAlignment.Left
	local princReward = label(princ, "", UDim2.new(1, -180, 0, 22), UDim2.new(0, 10, 0, 34), rgb(255, 255, 255), Enum.Font.GothamBold)
	princReward.TextXAlignment = Enum.TextXAlignment.Left
	local princFill, princTxt = bar(princ, UDim2.new(1, -190, 0, 18), UDim2.new(0, 10, 0, 64), rgb(255, 90, 120))
	local princBtn = button(princ, "", UDim2.new(0, 150, 0, 60), UDim2.new(1, -160, 0, 18), rgb(60, 180, 100))
	princBtn.MouseButton1Click:Connect(function() ResgatarPrincipal:InvokeServer() end)
	local missRows = {}
	for i = 1, 3 do
		local r = frame(missFrame, UDim2.new(1, -28, 0, 66), UDim2.new(0, 14, 0, 156 + (i - 1) * 74), rgb(30, 18, 50), 0)
		corner(r, 12)
		local txt = label(r, "", UDim2.new(1, -170, 0, 26), UDim2.new(0, 10, 0, 5), rgb(255, 255, 255), Enum.Font.GothamBold)
		txt.TextXAlignment = Enum.TextXAlignment.Left
		local fill, ptxt = bar(r, UDim2.new(1, -180, 0, 18), UDim2.new(0, 10, 0, 38), rgb(90, 200, 255))
		local b = button(r, "", UDim2.new(0, 150, 0, 48), UDim2.new(1, -160, 0, 9), rgb(60, 180, 100))
		b.MouseButton1Click:Connect(function() ResgatarMissao:InvokeServer(i) end)
		missRows[i] = { txt = txt, fill = fill, ptxt = ptxt, btn = b }
	end
	local function missionInfo(i)
		local raw = plr:GetAttribute("Missao" .. i)
		if type(raw) ~= "string" then return nil end
		local tipo, meta, prog = string.match(raw, "^([^|]+)|([^|]+)|([^|]+)$")
		meta, prog = tonumber(meta), tonumber(prog)
		if not tipo or not G.MISSAO[tipo] or not meta then return nil end
		return tipo, meta, prog
	end
	local function principalInfo()
		local k = plr:GetAttribute("Principal") or 1
		return G.PRINCIPAL[k], plr:GetAttribute("StatVitorias") or 0
	end
	local function refreshMissions()
		local ready = false
		local m, vit = principalInfo()
		if m then
			princTitle.Text = "👑 MISSÃO PRINCIPAL: Derrote o Demônio Supremo" .. (m.meta > 1 and (" " .. m.meta .. "x") or "")
			princReward.Text = "🪙 " .. G.formatar(m.moedas) .. "   💎 " .. m.gemas .. "   ⭐ " .. G.formatar(m.xp) .. " XP"
			princFill.Size = UDim2.new(math.clamp(vit / m.meta, 0, 1), 0, 1, 0)
			princTxt.Text = math.min(vit, m.meta) .. " / " .. m.meta
			if vit >= m.meta then
				princBtn.Text = "🎉 RESGATAR"
				princBtn.BackgroundColor3 = rgb(60, 180, 100)
				ready = true
			else
				princBtn.Text = "Em andamento"
				princBtn.BackgroundColor3 = rgb(70, 60, 100)
			end
		else
			princTitle.Text = "👑 Todas as missões principais completas!"
			princReward.Text = ""
			princBtn.Text = "✔"
		end
		for i, r in ipairs(missRows) do
			local tipo, meta, prog = missionInfo(i)
			if tipo then
				local moedas, gemas = G.recompensaMissao(tipo, meta)
				r.txt.Text = string.format(G.MISSAO[tipo].texto, meta)
				r.fill.Size = UDim2.new(math.clamp(prog / meta, 0, 1), 0, 1, 0)
				r.ptxt.Text = G.formatar(prog) .. " / " .. G.formatar(meta)
				if prog >= meta then
					r.btn.Text = "🎉 RESGATAR"
					r.btn.BackgroundColor3 = rgb(60, 180, 100)
					ready = true
				else
					r.btn.Text = "🪙" .. G.formatar(moedas) .. "  💎" .. gemas
					r.btn.BackgroundColor3 = rgb(70, 60, 100)
				end
			else
				r.txt.Text = "..."
				r.btn.Text = ""
			end
		end
		badges.missoes.Visible = ready
		menuBadge.Visible = badges.missoes.Visible or badges.diaria.Visible
		return ready
	end

	-- daily prizes
	local dailyModal, dailyFrame = modal("🎁 Prêmios Diários", 560, 260)
	local dayTiles = {}
	for k, r in ipairs(G.DIARIAS) do
		local t = frame(dailyFrame, UDim2.new(0, 70, 0, 110), UDim2.new(0, 14 + (k - 1) * 77, 0, 54), rgb(30, 18, 50), 0)
		corner(t, 10)
		local st = stroke(t, rgb(120, 100, 160), 2)
		label(t, "Dia " .. k, UDim2.new(1, -8, 0, 20), UDim2.new(0, 4, 0, 4), rgb(255, 255, 255))
		label(t, k == 7 and "👑" or "🪙", UDim2.new(1, 0, 0, 32), UDim2.new(0, 0, 0, 26), rgb(255, 255, 255))
		label(t, G.formatar(r.moedas) .. (r.gemas > 0 and ("\n💎" .. r.gemas) or ""), UDim2.new(1, -8, 0, 40), UDim2.new(0, 4, 0, 62), GOLD, Enum.Font.GothamBold)
		dayTiles[k] = { frame = t, stroke = st }
	end
	local dailyClaim = button(dailyFrame, "", UDim2.new(0, 240, 0, 50), UDim2.new(0.5, -120, 1, -64), rgb(230, 90, 60))
	dailyClaim.MouseButton1Click:Connect(function() ResgatarDiaria:InvokeServer() end)
	local function refreshDaily()
		local pronta = plr:GetAttribute("DiariaPronta") or 0
		local dia = plr:GetAttribute("DiariaDia") or 0
		for k, t in ipairs(dayTiles) do
			local done = (pronta > 0 and k < pronta) or (pronta == 0 and k <= dia)
			t.frame.BackgroundColor3 = done and rgb(40, 90, 60) or rgb(30, 18, 50)
			t.stroke.Color = (k == pronta) and GOLD or rgb(120, 100, 160)
			t.stroke.Thickness = (k == pronta) and 4 or 2
		end
		if pronta > 0 then
			dailyClaim.Text = "🎁 RESGATAR DIA " .. pronta
			dailyClaim.BackgroundColor3 = rgb(230, 90, 60)
		else
			dailyClaim.Text = "Volte amanhã! ⏰"
			dailyClaim.BackgroundColor3 = rgb(90, 80, 100)
		end
		badges.diaria.Visible = pronta > 0
		menuBadge.Visible = badges.missoes.Visible or badges.diaria.Visible
		return pronta > 0
	end

	-- the shop: star chest, auras, upgrades
	local shopModal, shopFrame = modal("🛒 Loja Estelar", 620, 360)
	local chest = frame(shopFrame, UDim2.new(0, 280, 0, 120), UDim2.new(0, 14, 0, 52), rgb(50, 20, 70), 0)
	corner(chest, 12)
	stroke(chest, GOLD, 2)
	label(chest, "🎁 Baú Estelar", UDim2.new(1, -16, 0, 26), UDim2.new(0, 8, 0, 6), GOLD)
	label(chest, "Moedas, XP ou gemas!", UDim2.new(1, -16, 0, 20), UDim2.new(0, 8, 0, 34), rgb(240, 230, 255), Enum.Font.GothamBold)
	local chestBtn = button(chest, "ABRIR 🪙" .. G.BAU.preco, UDim2.new(1, -20, 0, 46), UDim2.new(0, 10, 1, -54), rgb(240, 160, 30))
	chestBtn.MouseButton1Click:Connect(function()
		local ok, premio = ComprarBau:InvokeServer()
		if ok then
			toast("🎁 Você ganhou: " .. tostring(premio), GOLD)
		elseif premio == "moedas" then
			toast("🪙 Faltam moedas!", rgb(255, 140, 120))
		end
	end)
	local upRows = {}
	for i, id in ipairs({ "forca", "vida" }) do
		local def = G.MELHORIAS[id]
		local r = frame(shopFrame, UDim2.new(0, 280, 0, 74), UDim2.new(0, 14, 0, 180 + (i - 1) * 82), rgb(30, 18, 50), 0)
		corner(r, 12)
		local info = label(r, "", UDim2.new(1, -130, 1, -12), UDim2.new(0, 10, 0, 6), rgb(255, 255, 255), Enum.Font.GothamBold)
		info.TextXAlignment = Enum.TextXAlignment.Left
		local b = button(r, "", UDim2.new(0, 110, 0, 50), UDim2.new(1, -118, 0, 12), rgb(240, 160, 30))
		b.MouseButton1Click:Connect(function()
			local ok, why = Melhorar:InvokeServer(id)
			if not ok and why == "moedas" then toast("🪙 Faltam moedas! Derrote demônios.", rgb(255, 140, 120)) end
		end)
		upRows[id] = { info = info, btn = b, def = def }
	end
	local auraRows = {}
	for i, a in ipairs(G.AURAS) do
		local r = frame(shopFrame, UDim2.new(0, 300, 0, 64), UDim2.new(0, 306, 0, 52 + (i - 1) * 72), rgb(30, 18, 50), 0)
		corner(r, 12)
		local sw = frame(r, UDim2.new(0, 44, 0, 44), UDim2.new(0, 10, 0, 10), a.cor or PINK, 0)
		corner(sw, 22)
		if a.cor2 then gradient(sw, a.cor, a.cor2, 45) end
		local t = label(r, a.nome, UDim2.new(1, -190, 1, -16), UDim2.new(0, 62, 0, 8), rgb(255, 255, 255), Enum.Font.GothamBold)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local b = button(r, "", UDim2.new(0, 116, 0, 44), UDim2.new(1, -124, 0, 10), rgb(80, 160, 230))
		b.MouseButton1Click:Connect(function()
			local ok, why = AuraRemote:InvokeServer(a.id)
			if not ok and why == "gemas" then toast("💎 Faltam gemas! Faça missões e pegue os prêmios.", rgb(255, 140, 120)) end
			if not ok and why == "passe" then toast("🎫 Esta aura vem do Passe de Temporada!", rgb(255, 210, 120)) end
		end)
		auraRows[a.id] = { btn = b, def = a }
	end
	local function refreshShop()
		local coins, gems = plr:GetAttribute("Moedas") or 0, plr:GetAttribute("Gemas") or 0
		chestBtn.BackgroundColor3 = coins >= G.BAU.preco and rgb(240, 160, 30) or rgb(90, 80, 100)
		for id, r in pairs(upRows) do
			local lvl = plr:GetAttribute(id == "forca" and "Forca" or "Vida") or 0
			r.info.Text = r.def.icone .. " " .. r.def.nome .. " Nv " .. lvl .. "\n<font size=\"13\">" .. r.def.desc .. "</font>"
			if lvl >= r.def.max then
				r.btn.Text = "MÁXIMO"
				r.btn.BackgroundColor3 = rgb(90, 80, 100)
			else
				local cost = G.custoMelhoria(lvl)
				r.btn.Text = "🪙 " .. G.formatar(cost)
				r.btn.BackgroundColor3 = coins >= cost and rgb(240, 160, 30) or rgb(90, 80, 100)
			end
		end
		local own = {}
		for id in string.gmatch(plr:GetAttribute("Auras") or "", "[^,]+") do own[id] = true end
		local eq = plr:GetAttribute("AuraEq") or ""
		for id, r in pairs(auraRows) do
			if id == eq then
				r.btn.Text = "✔ USANDO"
				r.btn.BackgroundColor3 = rgb(60, 180, 100)
			elseif id == "" or own[id] then
				r.btn.Text = "USAR"
				r.btn.BackgroundColor3 = rgb(80, 160, 230)
			else
				if r.def.passe then
					r.btn.Text = "🎫 Passe"
					r.btn.BackgroundColor3 = rgb(120, 90, 40)
				else
					r.btn.Text = "💎 " .. r.def.preco
					r.btn.BackgroundColor3 = gems >= r.def.preco and rgb(80, 160, 230) or rgb(90, 80, 100)
				end
			end
		end
	end

	-- achievements and stats
	local conqModal, conqFrame, conqTitle = modal("🏆 Conquistas", 560, 360)
	local statText = label(conqFrame, "", UDim2.new(0, 220, 1, -70), UDim2.new(0, 16, 0, 56), rgb(255, 255, 255), Enum.Font.GothamBold)
	statText.TextXAlignment = Enum.TextXAlignment.Left
	statText.TextYAlignment = Enum.TextYAlignment.Top
	local conqScroll = Instance.new("ScrollingFrame")
	conqScroll.Size = UDim2.new(1, -260, 1, -66)
	conqScroll.Position = UDim2.new(0, 246, 0, 54)
	conqScroll.BackgroundTransparency = 1
	conqScroll.BorderSizePixel = 0
	conqScroll.ScrollBarThickness = 6
	conqScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	conqScroll.CanvasSize = UDim2.new()
	conqScroll.Parent = conqFrame
	local conqList = Instance.new("UIListLayout")
	conqList.Padding = UDim.new(0, 4)
	conqList.Parent = conqScroll
	local conqRows = {}
	for i, c in ipairs(G.CONQUISTAS) do
		local r = frame(conqScroll, UDim2.new(1, -10, 0, 30), UDim2.new(), rgb(30, 18, 50), 0)
		r.LayoutOrder = i
		corner(r, 8)
		local t = label(r, "", UDim2.new(1, -12, 1, -6), UDim2.new(0, 6, 0, 3), rgb(255, 255, 255), Enum.Font.GothamBold)
		t.TextXAlignment = Enum.TextXAlignment.Left
		conqRows[i] = { frame = r, txt = t }
	end
	local function conquistas()
		local n = 0
		for _, c in ipairs(G.CONQUISTAS) do
			if (plr:GetAttribute(c.stat) or 0) >= c.meta then n = n + 1 end
		end
		return n, #G.CONQUISTAS
	end
	local function refreshConq()
		statText.Text = "👿 Demônios: " .. G.formatar(plr:GetAttribute("StatAbates") or 0)
			.. "\n🏆 Vitórias: " .. G.formatar(plr:GetAttribute("StatVitorias") or 0)
			.. "\n💥 Dano total: " .. G.formatar(plr:GetAttribute("StatDano") or 0)
			.. "\n🔥 Maior combo: " .. G.formatar(plr:GetAttribute("StatCombo") or 0)
			.. "\n✨ Transformações: " .. G.formatar(plr:GetAttribute("StatTransf") or 0)
		for i, c in ipairs(G.CONQUISTAS) do
			local v = plr:GetAttribute(c.stat) or 0
			local done = v >= c.meta
			conqRows[i].txt.Text = (done and "✅ " or "🔒 ") .. c.nome .. "  <font color=\"#c8b4ff\">(" .. G.formatar(math.min(v, c.meta)) .. "/" .. G.formatar(c.meta) .. ")</font>"
			conqRows[i].frame.BackgroundColor3 = done and rgb(40, 90, 60) or rgb(30, 18, 50)
		end
		local n, total = conquistas()
		conqTitle.Text = "🏆 Conquistas  " .. n .. "/" .. total
	end

	-- ranking
	local rankModal, rankFrame = modal("📊 Ranking", 520, 360)
	local rankGlobal = label(rankFrame, "", UDim2.new(0.5, -20, 1, -70), UDim2.new(0, 16, 0, 56), rgb(255, 255, 255), Enum.Font.GothamBold)
	rankGlobal.TextXAlignment = Enum.TextXAlignment.Left
	rankGlobal.TextYAlignment = Enum.TextYAlignment.Top
	local rankServer = label(rankFrame, "", UDim2.new(0.5, -20, 1, -70), UDim2.new(0.5, 4, 0, 56), rgb(255, 255, 255), Enum.Font.GothamBold)
	rankServer.TextXAlignment = Enum.TextXAlignment.Left
	rankServer.TextYAlignment = Enum.TextYAlignment.Top
	local function refreshRank()
		local rv = ReplicatedStorage:FindFirstChild("Ranking") and ReplicatedStorage.Ranking:FindFirstChild("Global")
		local lines = { "<font color=\"#ffd84f\">🌍 MUNDIAL (vitórias)</font>" }
		local raw = rv and rv.Value or ""
		local k = 0
		for entry in string.gmatch(raw, "[^;]+") do
			local n, v = string.match(entry, "^(.*)|(%d+)$")
			k = k + 1
			lines[#lines + 1] = k .. ". " .. tostring(n) .. " — " .. tostring(v)
		end
		if k == 0 then lines[#lines + 1] = "(carregando...)" end
		rankGlobal.Text = table.concat(lines, "\n")
		local ps = Players:GetPlayers()
		table.sort(ps, function(a, b) return (a:GetAttribute("StatAbates") or 0) > (b:GetAttribute("StatAbates") or 0) end)
		local sl = { "<font color=\"#8fe8ff\">🏠 ESTE SERVIDOR (demônios)</font>" }
		for i, p in ipairs(ps) do
			if i <= 10 then sl[#sl + 1] = i .. ". " .. p.DisplayName .. " — " .. G.formatar(p:GetAttribute("StatAbates") or 0) end
		end
		rankServer.Text = table.concat(sl, "\n")
	end

	-- the weekend event
	local eventModal, eventFrame = modal("🔥 Evento Especial", 440, 230)
	local eventText = label(eventFrame, "", UDim2.new(1, -40, 1, -70), UDim2.new(0, 20, 0, 56), rgb(255, 255, 255), Enum.Font.GothamBold)
	local function eventLine()
		local t = os.time()
		local left = G.eventoTroca(t)
		local d, h = math.floor(left / 86400), math.floor(left % 86400 / 3600)
		if G.eventoAtivo(t) then return "🔥 ATIVO! Termina em: " .. d .. "d " .. h .. "h", true end
		return "⏳ Começa em: " .. d .. "d " .. h .. "h", false
	end
	local function refreshEvent()
		local line = eventLine()
		eventText.Text = "<font color=\"#ff6a9a\">" .. string.upper(G.EVENTO.nome) .. "</font>\n" .. G.EVENTO.desc .. "\n\n" .. line
	end

	-- settings
	local cfgModal, cfgFrame = modal("⚙️ Configurações", 420, 300)
	local CFGS = {
		{ key = "musica", nome = "🎵 Música" },
		{ key = "sons", nome = "🔊 Efeitos sonoros" },
		{ key = "tremor", nome = "📳 Tremor da tela" },
		{ key = "qualidade", nome = "✨ Qualidade dos efeitos" },
	}
	local cfgButtons = {}
	for i, c in ipairs(CFGS) do
		local r = frame(cfgFrame, UDim2.new(1, -28, 0, 50), UDim2.new(0, 14, 0, 52 + (i - 1) * 58), rgb(30, 18, 50), 0)
		corner(r, 10)
		local t = label(r, c.nome, UDim2.new(1, -150, 1, -12), UDim2.new(0, 10, 0, 6), rgb(255, 255, 255), Enum.Font.GothamBold)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local b = button(r, "", UDim2.new(0, 120, 0, 38), UDim2.new(1, -130, 0, 6), rgb(60, 180, 100))
		b.MouseButton1Click:Connect(function()
			local v = cfg(c.key)
			if c.key == "qualidade" then
				Configurar:FireServer(c.key, v == "alta" and "baixa" or "alta")
			else
				Configurar:FireServer(c.key, v == false)
			end
		end)
		cfgButtons[c.key] = b
	end
	local function refreshCfg()
		for key, b in pairs(cfgButtons) do
			local v = cfg(key)
			if key == "qualidade" then
				b.Text = v == "alta" and "ALTA" or "BAIXA"
				b.BackgroundColor3 = v == "alta" and rgb(60, 180, 100) or rgb(200, 140, 40)
			else
				b.Text = v and "LIGADO" or "DESLIGADO"
				b.BackgroundColor3 = v and rgb(60, 180, 100) or rgb(160, 60, 70)
			end
		end
		music.Volume = cfg("musica") and 0.3 or 0
	end

	-- the season pass
	local passModal, passFrame, passTitle = modal("🎫 " .. G.PASSE.nome, 660, 360)
	local passInfo = label(passFrame, "", UDim2.new(1, -260, 0, 20), UDim2.new(0, 16, 0, 44), rgb(230, 210, 255), Enum.Font.GothamBold)
	passInfo.TextXAlignment = Enum.TextXAlignment.Left
	local passFill, passTxt = bar(passFrame, UDim2.new(1, -260, 0, 18), UDim2.new(0, 16, 0, 68), rgb(255, 200, 60))
	local premBtn = button(passFrame, "", UDim2.new(0, 220, 0, 46), UDim2.new(1, -236, 0, 48), rgb(220, 160, 30))
	stroke(premBtn, rgb(255, 255, 255), 2)
	premBtn.MouseButton1Click:Connect(function()
		if plr:GetAttribute("PassePremium") then return end
		if G.PASSE.gamepassId > 0 then
			pcall(function() game:GetService("MarketplaceService"):PromptGamePassPurchase(plr, G.PASSE.gamepassId) end)
			return
		end
		local ok, why = PasseRemote:InvokeServer("premium")
		if not ok and why == "gemas" then toast("💎 Precisa de " .. G.PASSE.precoGemas .. " gemas para o Premium", rgb(255, 160, 120)) end
	end)
	label(passFrame, "GRÁTIS", UDim2.new(0, 60, 0, 16), UDim2.new(0, 10, 0, 140), rgb(200, 170, 255), Enum.Font.GothamBold).Rotation = 0
	label(passFrame, "PREMIUM", UDim2.new(0, 60, 0, 16), UDim2.new(0, 10, 0, 248), GOLD, Enum.Font.GothamBold)
	local passScroll = Instance.new("ScrollingFrame")
	passScroll.Size = UDim2.new(1, -86, 0, 250)
	passScroll.Position = UDim2.new(0, 76, 0, 100)
	passScroll.BackgroundTransparency = 1
	passScroll.BorderSizePixel = 0
	passScroll.ScrollBarThickness = 8
	passScroll.ScrollBarImageColor3 = GOLD
	passScroll.ScrollingDirection = Enum.ScrollingDirection.X
	passScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	passScroll.CanvasSize = UDim2.new()
	passScroll.Parent = passFrame
	local passList = Instance.new("UIListLayout")
	passList.FillDirection = Enum.FillDirection.Horizontal
	passList.Padding = UDim.new(0, 6)
	passList.SortOrder = Enum.SortOrder.LayoutOrder
	passList.Parent = passScroll
	local passCols = {}
	for n = 1, G.PASSE.niveis do
		local def = G.PASSE_NIVEIS[n]
		local col = frame(passScroll, UDim2.new(0, 88, 0, 236), UDim2.new(), rgb(26, 14, 44), 0.2)
		col.LayoutOrder = n
		corner(col, 10)
		local num = label(col, "Nv " .. n, UDim2.new(1, -8, 0, 20), UDim2.new(0, 4, 0, 2), rgb(255, 255, 255))
		local fb = frame(col, UDim2.new(1, -8, 0, 98), UDim2.new(0, 4, 0, 24), rgb(60, 30, 100), 0)
		corner(fb, 8)
		label(fb, G.textoRecompensa(def.free), UDim2.new(1, -8, 0, 46), UDim2.new(0, 4, 0, 4), rgb(255, 255, 255), Enum.Font.GothamBold)
		local fbtn = button(fb, "", UDim2.new(1, -8, 0, 38), UDim2.new(0, 4, 1, -42), rgb(120, 70, 220))
		fbtn.MouseButton1Click:Connect(function() PasseRemote:InvokeServer("resgatar", n, "free") end)
		local pb = frame(col, UDim2.new(1, -8, 0, 104), UDim2.new(0, 4, 0, 128), rgb(110, 70, 10), 0)
		corner(pb, 8)
		stroke(pb, GOLD, 1.5)
		label(pb, G.textoRecompensa(def.prem), UDim2.new(1, -8, 0, 50), UDim2.new(0, 4, 0, 4), rgb(255, 240, 200), Enum.Font.GothamBold)
		local pbtn = button(pb, "", UDim2.new(1, -8, 0, 38), UDim2.new(0, 4, 1, -42), rgb(220, 160, 30))
		pbtn.MouseButton1Click:Connect(function()
			local ok, why = PasseRemote:InvokeServer("resgatar", n, "prem")
			if not ok and why == "premium" then toast("👑 Ative o Passe Premium para pegar esta recompensa!", GOLD) end
		end)
		passCols[n] = { num = num, fbtn = fbtn, pbtn = pbtn, col = col }
	end
	local function parseSet(attr)
		local t = {}
		for x in string.gmatch(plr:GetAttribute(attr) or "", "[^,]+") do t[tonumber(x)] = true end
		return t
	end
	local function passReady()
		local nivel = G.nivelPasse(plr:GetAttribute("PassePts") or 0)
		local free, prem = parseSet("Passe_free"), parseSet("Passe_prem")
		local premium = plr:GetAttribute("PassePremium") == true
		for n = 1, nivel do
			if not free[n] or (premium and not prem[n]) then return true end
		end
		return false
	end
	local function refreshPass()
		local pts = plr:GetAttribute("PassePts") or 0
		local nivel = G.nivelPasse(pts)
		local premium = plr:GetAttribute("PassePremium") == true
		local free, prem = parseSet("Passe_free"), parseSet("Passe_prem")
		local left = math.max(0, G.PASSE.fim - os.time())
		passInfo.Text = "Nível " .. nivel .. "/" .. G.PASSE.niveis .. "   •   Termina em " .. math.floor(left / 86400) .. "d " .. math.floor(left % 86400 / 3600) .. "h"
		local inLevel = pts - nivel * G.PASSE.pontosPorNivel
		passFill.Size = UDim2.new(nivel >= G.PASSE.niveis and 1 or math.clamp(inLevel / G.PASSE.pontosPorNivel, 0, 1), 0, 1, 0)
		passTxt.Text = nivel >= G.PASSE.niveis and "COMPLETO! 👑" or (inLevel .. " / " .. G.PASSE.pontosPorNivel .. " pontos")
		if premium then
			premBtn.Text = "👑 PREMIUM ATIVO"
			premBtn.BackgroundColor3 = rgb(60, 160, 90)
		else
			premBtn.Text = G.PASSE.gamepassId > 0 and "👑 SER PREMIUM (Robux)" or ("👑 SER PREMIUM  💎" .. G.PASSE.precoGemas)
			premBtn.BackgroundColor3 = rgb(220, 160, 30)
		end
		for n, c in ipairs(passCols) do
			local reached = n <= nivel
			c.col.BackgroundColor3 = reached and rgb(60, 30, 90) or rgb(26, 14, 44)
			if free[n] then c.fbtn.Text = "✔" c.fbtn.BackgroundColor3 = rgb(60, 160, 90)
			elseif reached then c.fbtn.Text = "PEGAR" c.fbtn.BackgroundColor3 = rgb(160, 80, 255)
			else c.fbtn.Text = "🔒" c.fbtn.BackgroundColor3 = rgb(70, 60, 90) end
			if prem[n] then c.pbtn.Text = "✔" c.pbtn.BackgroundColor3 = rgb(60, 160, 90)
			elseif reached and premium then c.pbtn.Text = "PEGAR" c.pbtn.BackgroundColor3 = rgb(240, 170, 30)
			elseif not premium then c.pbtn.Text = "👑🔒" c.pbtn.BackgroundColor3 = rgb(90, 70, 40)
			else c.pbtn.Text = "🔒" c.pbtn.BackgroundColor3 = rgb(90, 70, 40) end
		end
		badges.passe.Visible = passReady()
		menuBadge.Visible = menuBadge.Visible or badges.passe.Visible
	end
	local _ = passTitle

	-- maps (teleports)
	local mapsModal, mapsFrame = modal("🗺️ Mapas", 520, 230)
	local MAPAS = {
		{ "saguao", "🏠", "Saguão", "Formas e transformação", rgb(200, 80, 200) },
		{ "arena", "⚔️", "Arena", "Lute contra os demônios", rgb(220, 60, 90) },
		{ "cidade", "🏙️", "Cidade Estelar", "NOVO! Explore a cidade", rgb(60, 150, 230) },
	}
	for i, m in ipairs(MAPAS) do
		local b = button(mapsFrame, '<font size="34">' .. m[2] .. '</font>\n' .. m[3] .. '\n<font size="12">' .. m[4] .. "</font>", UDim2.new(0, 152, 0, 150), UDim2.new(0, 14 + (i - 1) * 166, 0, 58), m[5])
		b.TextScaled = false
		b.TextSize = 18
		b.TextWrapped = true
		stroke(b, rgb(255, 255, 255), 2)
		b.MouseButton1Click:Connect(function()
			mapsModal.Visible = false
			Teleportar:FireServer(m[1])
		end)
	end
	passBtn.MouseButton1Click:Connect(function() openOnly(passModal, refreshPass) end)
	mapsBtn.MouseButton1Click:Connect(function() openOnly(mapsModal) end)
	-- panels the server can open (city buildings)
	openPanel = function(name)
		if name == "loja" then openOnly(shopModal, refreshShop)
		elseif name == "guerreiras" then openOnly(charModal, refreshChars)
		elseif name == "passe" then openOnly(passModal, refreshPass) end
	end

	charBtn.MouseButton1Click:Connect(function() openOnly(charModal, refreshChars) end)
	missBtn.MouseButton1Click:Connect(function() openOnly(missModal, refreshMissions) end)
	dailyBtn.MouseButton1Click:Connect(function() openOnly(dailyModal, refreshDaily) end)
	shopBtn.MouseButton1Click:Connect(function() openOnly(shopModal, refreshShop) end)
	conqBtn.MouseButton1Click:Connect(function() openOnly(conqModal, refreshConq) end)
	rankBtn.MouseButton1Click:Connect(function() openOnly(rankModal, refreshRank) end)
	cfgBtn.MouseButton1Click:Connect(function() openOnly(cfgModal, refreshCfg) end)

	-- ---------------------------------------------------------------- title screen (the official start screen)
	local hudHolders = {}
	for _, h in ipairs(gui:GetChildren()) do
		if h:IsA("Frame") and not table.find(panels, h) and h ~= toastBox and h ~= talkBox and h ~= menuBox then table.insert(hudHolders, h) end
	end
	local title = Instance.new("Frame")
	title.Name = "TelaInicial"
	title.Size = UDim2.new(1, 0, 1, 0)
	title.BackgroundTransparency = 1
	title.ZIndex = 40
	title.Parent = gui
	local function tHolder(anchor, pos, size)
		local f = Instance.new("Frame")
		f.AnchorPoint = anchor
		f.Position = pos
		f.Size = size
		f.BackgroundTransparency = 1
		f.Parent = title
		local s = Instance.new("UIScale")
		s.Parent = f
		table.insert(scales, s)
		return f
	end
	-- a soft vignette over the 3D scene
	local vig = frame(title, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(20, 6, 40), 0.55)
	local vg = Instance.new("UIGradient")
	vg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.3, 0.85), NumberSequenceKeypoint.new(0.7, 0.85), NumberSequenceKeypoint.new(1, 0.1) })
	vg.Parent = vig
	local titleArt = Instance.new("ImageLabel")
	titleArt.Size = UDim2.new(1, 0, 1, 0)
	titleArt.BackgroundTransparency = 1
	titleArt.ScaleType = Enum.ScaleType.Crop
	titleArt.Image = G.ARTE_TITULO or ""
	titleArt.Visible = (G.ARTE_TITULO or "") ~= ""
	titleArt.Parent = title

	-- profile (top left): avatar, name, level, XP
	local leftCol = tHolder(Vector2.new(0, 0), UDim2.new(0, 10, 0, 8), UDim2.new(0, 270, 0, 420))
	local profF = frame(leftCol, UDim2.new(1, 0, 0, 80), UDim2.new(), rgb(24, 10, 44), 0.15)
	corner(profF, 14)
	stroke(profF, PINK, 2)
	local head = Instance.new("ImageLabel")
	head.Size = UDim2.new(0, 68, 0, 68)
	head.Position = UDim2.new(0, 6, 0, 6)
	head.BackgroundColor3 = rgb(60, 20, 80)
	head.BorderSizePixel = 0
	head.Parent = profF
	corner(head, 12)
	task.spawn(function()
		local ok, img = pcall(function() return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
		if ok and img then head.Image = img end
	end)
	local profName = label(profF, plr.DisplayName .. " 👑", UDim2.new(1, -90, 0, 24), UDim2.new(0, 82, 0, 4), rgb(255, 255, 255))
	profName.TextXAlignment = Enum.TextXAlignment.Left
	local profLvl = label(profF, "", UDim2.new(1, -90, 0, 22), UDim2.new(0, 82, 0, 28), GOLD)
	profLvl.TextXAlignment = Enum.TextXAlignment.Left
	local profFill, profXp = bar(profF, UDim2.new(1, -92, 0, 16), UDim2.new(0, 82, 0, 56), rgb(180, 80, 255))

	-- coins and gems (top centre), the logo under them
	local cur = tHolder(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8), UDim2.new(0, 380, 0, 150))
	local function pill(x, icon, col)
		local p = frame(cur, UDim2.new(0, 180, 0, 40), UDim2.new(0, x, 0, 0), rgb(20, 8, 36), 0.1)
		corner(p, 20)
		stroke(p, col, 2)
		local t = label(p, icon .. " 0", UDim2.new(1, -56, 1, -8), UDim2.new(0, 10, 0, 4), col)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local plus = button(p, "+", UDim2.new(0, 34, 0, 34), UDim2.new(1, -37, 0, 3), rgb(150, 60, 220))
		plus.MouseButton1Click:Connect(function() openOnly(shopModal, refreshShop) end)
		return t
	end
	local coinTxt = pill(0, "🪙", GOLD)
	local gemTxt = pill(198, "💎", rgb(140, 230, 255))
	local logoA = label(cur, "⭐ GUERREIRAS ESTELARES ⭐", UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 48), rgb(255, 255, 255))
	gradient(logoA, rgb(255, 230, 255), rgb(200, 120, 255), 90)
	logoA.TextStrokeTransparency = 0
	local logoB = label(cur, "K-POP  vs  DEMÔNIOS", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 98), rgb(255, 90, 200))
	logoB.TextStrokeTransparency = 0

	-- top right: prizes, event, achievements, settings
	local rightCol = tHolder(Vector2.new(1, 0), UDim2.new(1, -10, 0, 8), UDim2.new(0, 300, 0, 444))
	local topR = Instance.new("Frame")
	topR.Size = UDim2.new(1, 0, 0, 60)
	topR.BackgroundTransparency = 1
	topR.Parent = rightCol
	local trl = Instance.new("UIListLayout")
	trl.FillDirection = Enum.FillDirection.Horizontal
	trl.HorizontalAlignment = Enum.HorizontalAlignment.Right
	trl.Padding = UDim.new(0, 6)
	trl.Parent = topR
	local function topIcon(emoji, text, onClick)
		local b = button(topR, '<font size="24">' .. emoji .. '</font>\n<font size="11">' .. text .. "</font>", UDim2.new(0, 56, 0, 58), UDim2.new(), rgb(30, 14, 56))
		b.TextScaled = false
		b.TextSize = 11
		stroke(b, rgb(200, 150, 255), 1.5)
		b.MouseButton1Click:Connect(onClick)
		return b
	end
	topIcon("🎁", "Presentes", function() openOnly(dailyModal, refreshDaily) end)
	topIcon("📅", "Eventos", function() openOnly(eventModal, refreshEvent) end)
	topIcon("🏆", "Conquistas", function() openOnly(conqModal, refreshConq) end)
	topIcon("⚙️", "Config.", function() openOnly(cfgModal, refreshCfg) end)

	-- left menu: JOGAR + the list
	local left = leftCol
	local playBtn = button(left, '▶  JOGAR\n<font size="14">Entre na batalha!</font>', UDim2.new(1, 0, 0, 74), UDim2.new(0, 0, 0, 88), rgb(200, 50, 170))
	playBtn.TextScaled = false
	playBtn.TextSize = 34
	stroke(playBtn, rgb(255, 255, 255), 3)
	gradient(playBtn, rgb(255, 110, 220), rgb(140, 40, 220), 0)
	local menuItems = {}
	local function leftItem(i, emoji, text, onClick, badgeFn)
		local b = button(left, emoji .. "  " .. text, UDim2.new(0, 230, 0, 34), UDim2.new(0, 0, 0, 170 + (i - 1) * 38), i == 2 and rgb(110, 70, 10) or rgb(30, 14, 56))
		b.TextScaled = false
		b.TextSize = 16
		b.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.Parent = b
		stroke(b, rgb(170, 110, 255), 1.5)
		b.MouseButton1Click:Connect(onClick)
		local badge = frame(b, UDim2.new(0, 20, 0, 20), UDim2.new(1, -12, 0, -6), rgb(255, 50, 80), 0)
		corner(badge, 10)
		label(badge, "!", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255))
		badge.Visible = false
		menuItems[#menuItems + 1] = { badge = badge, fn = badgeFn }
		return b
	end
	leftItem(1, "👥", "Selecionar Personagem", function() openOnly(charModal, refreshChars) end)
	leftItem(2, "🎫", "Passe de Temporada 👑", function() openOnly(passModal, refreshPass) end, function() return badges.passe.Visible end)
	leftItem(3, "📜", "Missões", function() openOnly(missModal, refreshMissions) end, function() return badges.missoes.Visible end)
	leftItem(4, "🎁", "Recompensas", function() openOnly(dailyModal, refreshDaily) end, function() return badges.diaria.Visible end)
	leftItem(5, "📈", "Evolução", function() openOnly(charModal, refreshChars) end)
	leftItem(6, "🛒", "Loja", function() openOnly(shopModal, refreshShop) end)
	leftItem(7, "🏆", "Ranking", function() openOnly(rankModal, refreshRank) end)

	-- right: main mission card, event card, progress
	local right = rightCol
	local mCard = frame(right, UDim2.new(1, 0, 0, 118), UDim2.new(0, 0, 0, 68), rgb(30, 10, 50), 0.1)
	corner(mCard, 14)
	stroke(mCard, rgb(200, 120, 255), 2)
	local mTitle = label(mCard, "🎯 Missão Principal", UDim2.new(1, -16, 0, 24), UDim2.new(0, 8, 0, 4), rgb(255, 255, 255))
	mTitle.TextXAlignment = Enum.TextXAlignment.Left
	local mText = label(mCard, "", UDim2.new(1, -16, 0, 36), UDim2.new(0, 8, 0, 30), rgb(240, 220, 255), Enum.Font.GothamBold)
	mText.TextXAlignment = Enum.TextXAlignment.Left
	local mFill, mProg = bar(mCard, UDim2.new(1, -16, 0, 16), UDim2.new(0, 8, 0, 68), rgb(255, 90, 140))
	local mReward = label(mCard, "", UDim2.new(1, -16, 0, 26), UDim2.new(0, 8, 0, 88), GOLD)
	mReward.TextXAlignment = Enum.TextXAlignment.Left
	local mClick = Instance.new("TextButton")
	mClick.Size = UDim2.new(1, 0, 1, 0)
	mClick.BackgroundTransparency = 1
	mClick.Text = ""
	mClick.Parent = mCard
	mClick.MouseButton1Click:Connect(function() openOnly(missModal, refreshMissions) end)
	local eCard = frame(right, UDim2.new(1, 0, 0, 80), UDim2.new(0, 0, 0, 194), rgb(70, 8, 30), 0.1)
	corner(eCard, 14)
	stroke(eCard, rgb(255, 70, 110), 2)
	gradient(eCard, rgb(110, 10, 50), rgb(30, 6, 30), 0)
	label(eCard, "EVENTO ESPECIAL", UDim2.new(1, -16, 0, 16), UDim2.new(0, 8, 0, 4), rgb(255, 200, 220), Enum.Font.GothamBold).TextXAlignment = Enum.TextXAlignment.Left
	local eName = label(eCard, "🔥 " .. G.EVENTO.nome, UDim2.new(1, -16, 0, 26), UDim2.new(0, 8, 0, 20), rgb(255, 90, 170))
	eName.TextXAlignment = Enum.TextXAlignment.Left
	local eTime = label(eCard, "", UDim2.new(1, -16, 0, 20), UDim2.new(0, 8, 0, 54), rgb(255, 255, 255), Enum.Font.GothamBold)
	eTime.TextXAlignment = Enum.TextXAlignment.Left
	local eClick = mClick:Clone()
	eClick.Parent = eCard
	eClick.MouseButton1Click:Connect(function() openOnly(eventModal, refreshEvent) end)
	local pCard = frame(right, UDim2.new(1, 0, 0, 66), UDim2.new(0, 0, 0, 282), rgb(30, 10, 50), 0.1)
	corner(pCard, 14)
	stroke(pCard, GOLD, 2)
	gradient(pCard, rgb(30, 90, 160), rgb(20, 10, 50), 0)
	local pTitle = label(pCard, "🏙️ NOVO MAPA!", UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 3), GOLD)
	pTitle.TextXAlignment = Enum.TextXAlignment.Left
	local pText = label(pCard, "", UDim2.new(1, -16, 0, 18), UDim2.new(0, 8, 0, 24), rgb(255, 255, 255), Enum.Font.GothamBold)
	pText.TextXAlignment = Enum.TextXAlignment.Left
	local pFill = bar(pCard, UDim2.new(1, -16, 0, 14), UDim2.new(0, 8, 0, 46), rgb(180, 80, 255))
	local pClick = mClick:Clone()
	pClick.Parent = pCard


	-- bottom: my warriors + news line
	local warF = frame(rightCol, UDim2.new(1, 0, 0, 88), UDim2.new(0, 0, 0, 356), rgb(24, 10, 44), 0.15)
	corner(warF, 14)
	stroke(warF, rgb(170, 110, 255), 2)
	label(warF, "Minhas Guerreiras", UDim2.new(1, -16, 0, 20), UDim2.new(0, 8, 0, 4), rgb(255, 255, 255))
	local warLv = {}
	for i, id in ipairs(G.ORDEM_FORMAS) do
		local f = G.FORMAS[id]
		local b = button(warF, f.icone, UDim2.new(0, 84, 0, 56), UDim2.new(0, 10 + (i - 1) * 96, 0, 26), f.cor:Lerp(rgb(20, 10, 30), 0.4))
		stroke(b, f.cor, 2)
		local lv = label(b, "Nv 1", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -18), rgb(255, 255, 255), Enum.Font.GothamBold)
		b.MouseButton1Click:Connect(function() EscolherForma:FireServer(id) end)
		warLv[id] = lv
	end
	local news = tHolder(Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8), UDim2.new(0, 420, 0, 30))
	local newsF = frame(news, UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(24, 10, 44), 0.3)
	corner(newsF, 15)
	local newsT = label(newsF, "📣 Bem-vinda às Guerreiras Estelares! Seja uma guerreira. Faça a diferença! 💜", UDim2.new(1, -20, 1, -8), UDim2.new(0, 10, 0, 4), rgb(255, 255, 255), Enum.Font.GothamBold)
	local _ = newsT

	local function refreshTitle()
		local nivel, xp = curLevel()
		local f = G.FORMAS[plr:GetAttribute("Forma") or "luz"] or G.FORMAS.luz
		profLvl.Text = f.icone .. " Nível " .. nivel
		local need = G.xpParaNivel(nivel)
		profFill.Size = UDim2.new(nivel >= G.NIVEL_MAX and 1 or math.clamp(xp / need, 0, 1), 0, 1, 0)
		profXp.Text = nivel >= G.NIVEL_MAX and "MÁX" or (G.formatar(xp) .. " / " .. G.formatar(need) .. " XP")
		coinTxt.Text = "🪙 " .. G.formatar(plr:GetAttribute("Moedas") or 0)
		gemTxt.Text = "💎 " .. G.formatar(plr:GetAttribute("Gemas") or 0)
		local m, vit = principalInfo()
		if m then
			mText.Text = "Derrote o Demônio Supremo" .. (m.meta > 1 and (" " .. m.meta .. " vezes") or "") .. "!\nVá até a Arena dos Demônios."
			mFill.Size = UDim2.new(math.clamp(vit / m.meta, 0, 1), 0, 1, 0)
			mProg.Text = math.min(vit, m.meta) .. " / " .. m.meta
			mReward.Text = "🪙" .. G.formatar(m.moedas) .. "  💎" .. m.gemas .. "  ⭐" .. G.formatar(m.xp) .. " XP"
		else
			mText.Text = "Todas completas! Você é uma lenda 👑"
		end
		pText.Text = "Cidade Estelar • Explore agora! ➜"
		pFill.Size = UDim2.new(1, 0, 1, 0)
		eTime.Text = (eventLine())
		for id, lv in pairs(warLv) do lv.Text = "Nv " .. (plr:GetAttribute("Nivel_" .. id) or 1) end
		for _, it in ipairs(menuItems) do if it.fn then it.badge.Visible = it.fn() == true end end
	end

	local function refreshAll()
		refreshMoney()
		refreshMissions()
		refreshDaily()
		refreshCfg()
		if charModal.Visible then refreshChars() end
		if shopModal.Visible then refreshShop() end
		if conqModal.Visible then refreshConq() end
		if passModal.Visible then refreshPass() else badges.passe.Visible = passReady() end
		if badges.passe.Visible then menuBadge.Visible = true end
		if title.Visible then refreshTitle() end
	end
	local refreshQueued = false
	plr.AttributeChanged:Connect(function()
		if refreshQueued then return end
		refreshQueued = true
		task.defer(function()
			refreshQueued = false
			refreshAll()
		end)
	end)
	refreshAll()
	rescale()
	if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end
	for _, h in ipairs(hudHolders) do h.Visible = false end

	-- the three warriors on the stage: clones of the player's own avatar, one per form, with aura
	local stageClones = {}
	local function makeClones()
		local char = plr.Character or plr.CharacterAdded:Wait()
		local hrp = char:WaitForChild("HumanoidRootPart", 10)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hrp or not hum then return end
		task.wait(1.5) -- let the avatar finish loading
		local lift = hum.RigType == Enum.HumanoidRigType.R15 and (hum.HipHeight + hrp.Size.Y / 2) or 3
		local old = char.Archivable
		char.Archivable = true
		local spots = { { "estrela", -8.5, -249 }, { "luz", 0, -246 }, { "sombra", 8.5, -249 } }
		for _, s in ipairs(spots) do
			local ok, c = pcall(function() return char:Clone() end)
			if ok and c then
				local f = G.FORMAS[s[1]]
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("LuaSourceContainer") or d:IsA("ForceField") then d:Destroy()
					elseif d:IsA("BasePart") then d.CanCollide = false d.CanQuery = false d.CanTouch = false end
				end
				for _, n in ipairs({ "AuraGuerreira", "AsasGuerreira" }) do local x = c:FindFirstChild(n) if x then x:Destroy() end end
				local tagOld = c:FindFirstChild("PlacaGuerreira", true)
				if tagOld then tagOld:Destroy() end
				local r = c:FindFirstChild("HumanoidRootPart")
				if r then r.Anchored = true end
				local h2 = c:FindFirstChildOfClass("Humanoid")
				if h2 then h2.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
				c.Name = "GuerreiraPalco"
				c:PivotTo(CFrame.new(s[2], 4.3 + lift, s[3]) * CFrame.Angles(0, math.pi + (s[2] < 0 and -0.25 or (s[2] > 0 and 0.25 or 0)), 0))
				c.Parent = fxFolder
				local hl = Instance.new("Highlight")
				hl.FillColor = f.cor
				hl.FillTransparency = 0.8
				hl.OutlineColor = f.cor2
				hl.Parent = c
				local tag = Instance.new("BillboardGui")
				tag.Size = UDim2.new(0, 140, 0, 34)
				tag.StudsOffset = V(0, 3.4, 0)
				tag.LightInfluence = 0
				tag.Adornee = c:FindFirstChild("Head")
				tag.Parent = c
				local tl2 = label(tag, "👑 " .. G.GUERREIRAS[s[1]].nome, UDim2.new(1, 0, 1, 0), UDim2.new(), f.cor2)
				tl2.TextStrokeTransparency = 0
				if r then
					swirl(function() return (c.Parent and r.Parent) and r.Position or nil end, { f.cor, f.cor2 }, nil, { n = 2, r = 2.6, speed = 3 + #stageClones, height = 2.4, life = 0.7, width = 0.6 })
					burst(r.Position, f.cor, 20, 10, 0.6, 1)
				end
				-- a pose: the centre one dances, the others cheer
				local an = h2 and h2:FindFirstChildOfClass("Animator")
				if an then
					local ids = h2.RigType == Enum.HumanoidRigType.R15 and G.ANIM or G.ANIM_R6
					local a = Instance.new("Animation")
					a.AnimationId = s[1] == "luz" and ids.danca or ids.cheer
					pcall(function()
						local tr = an:LoadAnimation(a)
						tr.Looped = true
						tr:Play()
					end)
				end
				table.insert(stageClones, c)
			end
		end
		char.Archivable = old
	end
	task.spawn(function() pcall(makeClones) end)

	-- the camera frames the three warriors on the stage
	local controls = nil
	pcall(function()
		local pm = require(plr:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5))
		controls = pm:GetControls()
	end)
	if controls then pcall(function() controls:Disable() end) end
	local inTitle = true
	local titleCon = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam or not inTitle then return end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 55
		local t = os.clock()
		cam.CFrame = CFrame.lookAt(V(math.sin(t * 0.25) * 4, 9 + math.sin(t * 0.4) * 0.6, -222), V(0, 8.5, -250))
	end)
	local titleTick = 0
	RunService.RenderStepped:Connect(function()
		if not inTitle then return end
		if os.clock() - titleTick > 1 then
			titleTick = os.clock()
			refreshTitle()
		end
	end)
	local function enterGame()
		if not inTitle then return end
		inTitle = false
		titleCon:Disconnect()
		for _, p in ipairs(panels) do p.Visible = false end
		local cam = workspace.CurrentCamera
		if cam then cam.CameraType = Enum.CameraType.Custom cam.FieldOfView = 70 end
		if controls then pcall(function() controls:Enable() end) end
		title.Visible = false
		for _, h in ipairs(hudHolders) do h.Visible = true end
		for _, c in ipairs(stageClones) do c:Destroy() end
		stageClones = {}
		screenFlash(rgb(255, 255, 255), 0.6)
		tocar("transformar")
	end
	playBtn.MouseButton1Click:Connect(enterGame)
	pClick.MouseButton1Click:Connect(function()
		enterGame()
		Teleportar:FireServer("cidade")
	end)
	refreshTitle()
end
buildPanels()

AbrirPainel.OnClientEvent:Connect(function(name)
	if name == "dancar" then
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local a = Instance.new("Animation")
			a.AnimationId = (hum.RigType == Enum.HumanoidRigType.R15 and G.ANIM or G.ANIM_R6).danca
			pcall(function() animator:LoadAnimation(a):Play() end)
		end
	else
		openPanel(name)
	end
end)

-- ---------------------------------------------------------------- enemy health bars
local demonios = workspace:WaitForChild("Demonios")
local function hpBar(m)
	if not m:IsA("Model") then return end
	local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
	if not root or m:GetAttribute("Inimigo") == "chefe" then return end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 90, 0, 26)
	bb.StudsOffsetWorldSpace = V(0, m:GetAttribute("Inimigo") == "bruto" and 9 or 5.5, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Adornee = root
	bb.Parent = gui
	local name = label(bb, m.Name, UDim2.new(1, 0, 0, 12), UDim2.new(), rgb(255, 160, 200), Enum.Font.GothamBold)
	local back = frame(bb, UDim2.new(1, 0, 0, 10), UDim2.new(0, 0, 0, 14), rgb(20, 4, 10), 0)
	corner(back, 5)
	local bar = frame(back, UDim2.new(1, 0, 1, 0), UDim2.new(), RED, 0)
	corner(bar, 5)
	local function upd()
		local v, mx = m:GetAttribute("Vida") or 0, m:GetAttribute("VidaMax") or 1
		bar.Size = UDim2.new(math.clamp(v / math.max(1, mx), 0, 1), 0, 1, 0)
	end
	upd()
	m:GetAttributeChangedSignal("Vida"):Connect(upd)
	m.AncestryChanged:Connect(function() if not m:IsDescendantOf(workspace) then bb:Destroy() end end)
	local _ = name
end
for _, m in ipairs(demonios:GetChildren()) do task.spawn(hpBar, m) end
demonios.ChildAdded:Connect(function(m) task.defer(hpBar, m) end)

-- ---------------------------------------------------------------- input: abilities
local cdAte = {}
local anims = {}
local function playAnim(key)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local ids = hum.RigType == Enum.HumanoidRigType.R15 and G.ANIM or G.ANIM_R6
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local cache = anims[hum]
	if not cache then cache = {} anims[hum] = cache end
	if not cache[key] then
		local a = Instance.new("Animation")
		a.AnimationId = ids[key]
		local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
		if ok then cache[key] = tr end
	end
	local tr = cache[key]
	if tr then pcall(function() tr:Play(0.05, 1, 1.4) end) end
end
local function aimDir()
	local cam = workspace.CurrentCamera
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	-- moving: the way we walk; standing: where the camera looks
	if hum and hum.MoveDirection.Magnitude > 0.1 then return hum.MoveDirection end
	local look = cam and cam.CFrame.LookVector or (hrp and hrp.CFrame.LookVector) or V(0, 0, -1)
	local f = V(look.X, 0, look.Z)
	return f.Magnitude > 0.01 and f.Unit or V(0, 0, -1)
end
local function impulse(hrp, dir, speed, time)
	local att = Instance.new("Attachment")
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VectorVelocity = dir * speed
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = att
	Debris:AddItem(att, time)
end
local function usar(name)
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return end
	local t = now()
	if cdAte[name] and t < cdAte[name] then return end
	local transf = (plr:GetAttribute("TransformadaAte") or 0) > t
	if name == "ultimate" and (not transf or plr:GetAttribute("UltimateUsada")) then
		toast("👑 O Ultimate só funciona TRANSFORMADA (uma vez por transformação)", rgb(255, 200, 120))
		return
	end
	local dir = aimDir()
	hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir)
	cdAte[name] = t + G.HAB[name].cd * (transf and 0.7 or 1)
	if name == "luz" then
		playAnim((plr:GetAttribute("Combo") or 0) % 3 == 1 and "lunge" or "slash")
		Habilidade:FireServer(name, dir)
	elseif name == "estrela" then
		playAnim("point")
		Habilidade:FireServer(name, dir)
	elseif name == "sombra" then
		playAnim("lunge")
		local start = hrp.Position
		impulse(hrp, dir, 110, 0.2)
		swirl(function() local c = plr.Character local h = c and c:FindFirstChild("HumanoidRootPart") return h and h.Position end, { G.FORMAS.sombra.cor, rgb(30, 10, 50) }, 0.3, { n = 2, r = 1.5, speed = 20, life = 0.3 })
		task.delay(0.22, function() Habilidade:FireServer(name, dir, start) end)
	elseif name == "dash" then
		impulse(hrp, dir, 95, 0.2)
		local f = G.FORMAS[plr:GetAttribute("Forma") or "luz"] or G.FORMAS.luz
		swirl(function() local c = plr.Character local h = c and c:FindFirstChild("HumanoidRootPart") return h and h.Position end, { f.cor, f.cor2 }, 0.3, { n = 2, r = 1.2, speed = 25, life = 0.35 })
		Habilidade:FireServer(name, dir)
	elseif name == "bloqueio" then
		Habilidade:FireServer(name, dir)
	elseif name == "ultimate" then
		playAnim("cheer")
		Habilidade:FireServer(name, dir)
	end
end
for id, a in pairs(AB) do a.b.MouseButton1Click:Connect(function() usar(id) end) end
local function transformar()
	if (plr:GetAttribute("TransformadaAte") or 0) > now() then return end
	if (plr:GetAttribute("Energia") or 0) < G.ENERGIA_MAX then
		toast("⚡ Acerte os demônios para encher a energia!", rgb(255, 170, 120))
		return
	end
	playAnim("danca")
	task.delay(1.6, function() playAnim("cheer") end)
	Transformar:FireServer()
end
trBtn.MouseButton1Click:Connect(transformar)
local KEYS = { One = "luz", Two = "estrela", Three = "sombra", Q = "dash", F = "bloqueio", R = "ultimate" }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then usar("luz") return end
	if input.KeyCode == Enum.KeyCode.T then transformar() return end
	for k, id in pairs(KEYS) do
		if input.KeyCode == Enum.KeyCode[k] then usar(id) return end
	end
end)

-- ---------------------------------------------------------------- the frame loop: HUD refresh
local lastSlow = 0
local lastCombo = 0
RunService.RenderStepped:Connect(function()
	local t = now()
	-- cooldowns
	for id, a in pairs(AB) do
		local left = (cdAte[id] or 0) - t
		local total = G.HAB[id].cd
		if left > 0 then
			a.cd.Size = UDim2.new(1, 0, math.clamp(left / total, 0, 1), 0)
			a.cdt.Text = string.format("%.0f", math.ceil(left))
		else
			a.cd.Size = UDim2.new(1, 0, 0, 0)
			a.cdt.Text = ""
		end
	end
	-- energy / transformation button
	local transfAte = plr:GetAttribute("TransformadaAte") or 0
	local energia = plr:GetAttribute("Energia") or 0
	local f = G.FORMAS[plr:GetAttribute("Forma") or "luz"] or G.FORMAS.luz
	if transfAte > t then
		local left = transfAte - t
		trFill.Size = UDim2.new(math.clamp(left / G.TRANSFORMACAO_DURA, 0, 1), 0, 1, 0)
		trText.Text = f.icone .. " " .. string.upper(f.nome) .. "  " .. math.ceil(left) .. "s"
		trStroke.Color = Color3.fromHSV((t * 0.5) % 1, 0.6, 1)
		local ultReady = not plr:GetAttribute("UltimateUsada")
		AB.ultimate.b.BackgroundTransparency = ultReady and 0 or 0.5
		local pulse = ultReady and (1 + math.sin(t * 8) * 0.06) or 1
		AB.ultimate.b.Size = UDim2.new(0, 96 * pulse, 0, 96 * pulse)
	else
		trFill.Size = UDim2.new(math.clamp(energia / G.ENERGIA_MAX, 0, 1), 0, 1, 0)
		if energia >= G.ENERGIA_MAX then
			trText.Text = "✨ TRANSFORMAR! ✨"
			trStroke.Color = Color3.fromHSV((t * 0.8) % 1, 0.7, 1)
		else
			trText.Text = "⚡ ENERGIA " .. math.floor(energia) .. "%"
			trStroke.Color = PINK
		end
		AB.ultimate.b.BackgroundTransparency = 0.6
		AB.ultimate.b.Size = UDim2.new(0, 96, 0, 96)
	end
	-- combo
	local combo = plr:GetAttribute("Combo") or 0
	if combo >= 3 then
		comboText.Text = combo .. " HITS!"
		if combo ~= lastCombo then
			comboText.TextSize = 60
			comboText.Rotation = -8 + (combo % 3) * 3
		end
		comboText.Visible = true
	else
		comboText.Visible = false
	end
	lastCombo = combo
	if t - lastSlow < 0.2 then return end
	lastSlow = t
	refreshTeam()
	-- boss / waves / mission
	local estado = workspace:GetAttribute("OndaEstado") or "pausa"
	local onda = workspace:GetAttribute("Onda") or 0
	local bossHp, bossMax = workspace:GetAttribute("ChefeVida") or 0, workspace:GetAttribute("ChefeVidaMax") or 1
	bossFrame.Visible = estado == "chefe" and bossHp > 0
	waveFrame.Visible = not bossFrame.Visible
	if bossFrame.Visible then
		bossName.Text = "👹 " .. (workspace:GetAttribute("ChefeNome") or "Demônio Supremo")
		bossBar.Size = UDim2.new(math.clamp(bossHp / math.max(1, bossMax), 0, 1), 0, 1, 0)
		bossHP.Text = "HP " .. G.formatar(bossHp) .. " / " .. G.formatar(bossMax)
		missionText.Text = "Derrote o Demônio Supremo!  0/1"
	else
		local nivel = (workspace:GetAttribute("Ciclo") or 0) + 1
		if estado == "luta" then
			waveText.Text = "⚔️ ONDA " .. onda .. "/" .. #G.ONDAS .. "  •  👿 " .. (workspace:GetAttribute("Inimigos") or 0)
		elseif estado == "intervalo" then
			local left = math.max(0, math.ceil((workspace:GetAttribute("OndaAte") or 0) - t))
			waveText.Text = "⏳ Onda " .. (onda + 1) .. " em " .. left .. "s"
		elseif estado == "vitoria" then
			waveText.Text = "🏆 VITÓRIA!"
		else
			waveText.Text = "⭐ Guerreiras Estelares"
		end
		missionText.Text = estado == "vitoria" and "Chefe derrotado! 1/1" or ("Vença as ondas: " .. math.max(0, onda - (estado == "luta" and 1 or 0)) .. "/" .. (#G.ONDAS - 1) .. "  (Nível " .. nivel .. ")")
	end
end)

-- the aura of every transformed warrior: two ribbons circling her while it lasts
local auraSwirl = {}
local function auraLoop()
	local t = now()
	for _, p in ipairs(Players:GetPlayers()) do
		local on = (p:GetAttribute("TransformadaAte") or 0) > t and hrpPos(p) ~= nil
		if on and not auraSwirl[p] then
			local f = G.FORMAS[p:GetAttribute("Forma") or "luz"] or G.FORMAS.luz
			auraSwirl[p] = true
			swirl(function()
				if (p:GetAttribute("TransformadaAte") or 0) <= now() or not p.Parent then auraSwirl[p] = nil return nil end
				return hrpPos(p)
			end, { f.cor, f.cor2 }, nil, { n = 2, r = 2.6, speed = 4, height = 2.2, life = 0.6, width = 0.5 })
		end
	end
end
-- the boss breathes (only its body moves here, the throne stays)
local bossParts, bossModel = nil, nil
local function bossLoop(t)
	local boss = demonios:FindFirstChild("DemonioSupremo")
	if not boss then bossParts = nil return end
	if boss ~= bossModel then bossParts = nil bossModel = boss end
	if not bossParts then
		bossParts = {}
		for _, d in ipairs(boss:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "Trono" and d.Name ~= "Nucleo" then bossParts[d] = d.CFrame end
		end
	end
	local bob = math.sin(t * 1.3) * 0.7
	local lean = math.sin(t * 0.7) * 0.03
	for p, cf in pairs(bossParts) do
		if p.Parent then
			local rel = cf.Position - V(0, 0, 175)
			p.CFrame = CFrame.new(0, bob, 175) * CFrame.Angles(lean, 0, 0) * CFrame.new(rel) * cf.Rotation
		end
	end
end
local chamas = {}
for _, d in ipairs(workspace:WaitForChild("Mapa"):GetDescendants()) do
	if d:IsA("PointLight") and d.Name == "Chama" then table.insert(chamas, d) end
end
RunService.RenderStepped:Connect(function()
	local t = now()
	bossLoop(t)
	for i, l in ipairs(chamas) do l.Brightness = 2.4 + math.sin(t * 13 + i * 2) * 0.6 + math.sin(t * 7.3 + i) * 0.4 end
end)
task.spawn(function()
	while true do
		pcall(auraLoop)
		task.wait(0.3)
	end
end)

-- first-time tips
task.delay(3, function()
	local tips = {
		{ "⭐ Bem-vinda(o), Guerreira Estelar!", PINK },
		{ "👑 Escolha sua forma nos pedestais (ou no botão Formas)", rgb(200, 150, 255) },
		{ "⚔️ Passe pelo portal e lute contra os demônios na arena!", rgb(255, 120, 140) },
		{ "✨ Acerte os demônios para encher a energia e TRANSFORME-SE!", GOLD },
		{ "👑 Transformada, use o ULTIMATE!", rgb(255, 230, 120) },
	}
	for _, tip in ipairs(tips) do
		toast(tip[1], tip[2])
		task.wait(4)
	end
end)
