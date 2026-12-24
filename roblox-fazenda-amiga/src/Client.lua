-- Chute e Rouba: Craques Brainrot — client (StarterPlayerScripts).
-- The cartoon HUD (money, income, album, rebirth, upgrades, go home) in the "design mode" style
-- (slanted outlined buttons with a gleam, press / hover / tilt animations), toasts, the craques walking
-- out of the tunnel (animated from the server time) with the "Comprar" prompts, the little dance of the
-- craques on the pedestals, the steal / sell prompts of each base, the "carrying" banner with a beam to
-- your base, the final of the championship, the rainbow craques, and the KICK: the power bar, the grade,
-- the ball flying down the lane with the camera, the zones and their luck, the craque found.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")

local plr = Players.LocalPlayer
local Craques = require(ReplicatedStorage:WaitForChild("Craques"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Comprar = Remotes:WaitForChild("Comprar")
local Renascer = Remotes:WaitForChild("Renascer")
local IrBase = Remotes:WaitForChild("IrBase")
local Aviso = Remotes:WaitForChild("Aviso")
local Melhorar = Remotes:WaitForChild("Melhorar")
local Chute = Remotes:WaitForChild("Chute")
local Missao = Remotes:WaitForChild("Missao")
local ChuteAnim = Remotes:WaitForChild("ChuteAnim")

local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
-- (names kept from the first version: PINK is the pitch green now)
local PINK, CYAN, GOLD = rgb(40, 180, 80), rgb(60, 160, 255), rgb(255, 210, 60)
local PRETO = rgb(12, 10, 14)
-- the pieces of the cartoon UI (images of the owner's account)
local UIMG = {
	ui_botao = "rbxassetid://98441328223142", ui_botao_mascara = "rbxassetid://119023971758894",
	ui_tile = "rbxassetid://103154828186714", ui_tile_mascara = "rbxassetid://132560234819048",
	ui_redondo = "rbxassetid://139901229297049", ui_redondo_mascara = "rbxassetid://127015339048879",
}
local function now() return workspace:GetServerTimeNow() end
-- the interface icons (tools/icones_ui.js -> IconesUI): drawn icons instead of emoji, which look different on every phone
local bola3D -- (defined with the kick; used by the flying ball)
local okIcones, ICONES = pcall(function() return require(ReplicatedStorage:WaitForChild("IconesUI", 5)) end)
if not okIcones or type(ICONES) ~= "table" then ICONES = {} end
local NAVY = Color3.fromRGB(19, 33, 63) -- the panels: navy, so they stand out from the green grass

-- ---------------------------------------------------------------- music and sounds
-- our own sounds and the stadium music (tools/gerar_audio.py); a built-in sound when an id is missing
local okAudio, AudioIds = pcall(function() return require(ReplicatedStorage:WaitForChild("AudioIds", 5)) end)
local AID = (okAudio and type(AudioIds) == "table" and AudioIds.ids) or {}
local function somId(k, reserva) return AID[k] and ("rbxassetid://" .. AID[k]) or reserva end
local PING = "rbxasset://sounds/electronicpingshort.wav"
local music = Instance.new("Sound")
music.Name = "MusicaCraques"
music.SoundId = somId("mus_estadio", "rbxassetid://1838028467")
music.Looped = true
music.Volume = 0.3
music.Parent = SoundService
pcall(function() music:Play() end)

-- { sound, speed, volume } (some files are quiet: Roblox volumes above 1 make them louder)
local SONS = {
	compra = { somId("sfx_compra", PING), 1, 2.5 },
	moedas = { somId("sfx_moedas", PING), 1, 0.9 },
	alarme = { somId("sfx_alarme", PING), 1, 0.8 },
	acerto = { somId("sfx_cartao", "rbxasset://sounds/swordslash.wav"), 1, 1.2 },
	renascer = { somId("sfx_missao", PING), 0.9, 0.9 },
	clique = { "rbxasset://sounds/button.wav", 1, 0.6 },
	missao = { somId("sfx_missao", PING), 1, 0.8 },
	chute = { somId("sfx_chute", "rbxasset://sounds/swordslash.wav"), 1, 3 },
	voo = { somId("sfx_voo", nil), 1, 0.7 },
	torcida = { somId("sfx_torcida", nil), 1, 0.8 },
	apito = { somId("sfx_apito", PING), 1, 0.6 },
	perfeito = { somId("sfx_perfeito", PING), 1, 3 },
}
local sfx = {}
for k, v in pairs(SONS) do
	if v[1] then
		local snd = Instance.new("Sound")
		snd.Name = "Som_" .. k
		snd.SoundId = v[1]
		snd.PlaybackSpeed = v[2]
		snd.Volume = v[3]
		snd.Parent = SoundService
		sfx[k] = snd
	end
end
local function tocar(k)
	local snd = sfx[k]
	if not snd then return end
	pcall(function() snd:Play() end)
	-- (the built-in ping plays twice for the alarm; our siren already wails twice)
	if k == "alarme" and snd.SoundId == PING then task.delay(0.35, function() pcall(function() snd:Play() end) end) end
end

-- ---------------------------------------------------------------- GUI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "HUDCraques"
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
-- the cartoon kit ("design mode"): the button is drawn with a slanted / tile / round picture tinted with
-- its colour, a black outline, a gleam that sweeps over it when pressed, a press (shrink + lean), a hover
-- (grow 1.08) and, for the highlighted ones, a little "tilt" wiggle every few seconds
local function vivo(c)
	local h, sat, v = c:ToHSV()
	return Color3.fromHSV(h, math.clamp(sat * 1.1 + 0.12, 0, 1), math.clamp(math.max(v, 0.6) * 1.08, 0, 1))
end
local FORMAS = { botao = { img = "ui_botao", h = 176, fatia = { 74, 0, 438, 176 } }, tile = { img = "ui_tile" }, redondo = { img = "ui_redondo" } }
local function brilhar(b)
	local g = b:FindFirstChild("Brilho")
	local gr = g and g:FindFirstChildOfClass("UIGradient")
	if not gr then return end
	gr.Offset = Vector2.new(-1, 0)
	TweenService:Create(gr, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Offset = Vector2.new(1, 0) }):Play()
end
local function inclinar(b)
	task.spawn(function()
		for _, r in ipairs({ 4, -3.5, 2, 0 }) do
			TweenService:Create(b, TweenInfo.new(0.09, Enum.EasingStyle.Sine), { Rotation = r }):Play()
			task.wait(0.09)
		end
	end)
end
local function estilizar(b, forma)
	local F = FORMAS[forma or "botao"]
	b:SetAttribute("Estilo", forma or "botao")
	b.AutoButtonColor = false
	local base = Instance.new("ImageLabel")
	base.Name = "Fundo"
	base.BackgroundTransparency = 1
	base.Image = UIMG[F.img]
	base.ImageColor3 = vivo(b.BackgroundColor3)
	base.Size = UDim2.new(1, 0, 1, 0)
	base.ZIndex = b.ZIndex
	base.Parent = b
	local brilho = Instance.new("ImageLabel")
	brilho.Name = "Brilho"
	brilho.BackgroundTransparency = 1
	brilho.Image = UIMG[F.img .. "_mascara"]
	brilho.Size = UDim2.new(1, 0, 1, 0)
	brilho.ZIndex = b.ZIndex
	brilho.Parent = b
	if F.fatia then
		for _, im in ipairs({ base, brilho }) do
			im.ScaleType = Enum.ScaleType.Slice
			im.SliceCenter = Rect.new(F.fatia[1], F.fatia[2], F.fatia[3], F.fatia[4])
		end
		local function ajustar()
			local h = b.AbsoluteSize.Y
			if h and h > 0 then
				base.SliceScale = math.clamp(h / F.h, 0.05, 1)
				brilho.SliceScale = base.SliceScale
			end
		end
		ajustar()
		b:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	end
	local gr = Instance.new("UIGradient")
	gr.Rotation = 20
	gr.Offset = Vector2.new(-1, 0)
	gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) })
	gr.Parent = brilho
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function() base.ImageColor3 = vivo(b.BackgroundColor3) end)
	b.BackgroundTransparency = 1
	-- the text: white rounded letters with a black outline, following the button's own Text
	b.TextTransparency = 1
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.BackgroundTransparency = 1
	t.Position = UDim2.new(0.08, 0, 0.1, 0)
	t.Size = UDim2.new(0.84, 0, 0.8, 0)
	t.Text = b.Text
	t.RichText = true
	t.TextColor3 = rgb(255, 255, 255)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextWrapped = true
	t.ZIndex = b.ZIndex
	t.Parent = b
	local st = Instance.new("UIStroke")
	st.Color = PRETO
	st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = t
	local lim = Instance.new("UITextSizeConstraint")
	lim.MaxTextSize = 30
	lim.Parent = t
	b:GetPropertyChangedSignal("Text"):Connect(function() t.Text = b.Text end)
	local esc = Instance.new("UIScale")
	esc.Name = "Escala"
	esc.Parent = b
	local function voltar()
		TweenService:Create(esc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		TweenService:Create(b, TweenInfo.new(0.18), { Rotation = 0 }):Play()
	end
	b.MouseButton1Down:Connect(function()
		TweenService:Create(esc, TweenInfo.new(0.08), { Scale = 0.9 }):Play()
		TweenService:Create(b, TweenInfo.new(0.08), { Rotation = -3 }):Play()
		brilhar(b)
	end)
	b.MouseButton1Up:Connect(voltar)
	b.MouseLeave:Connect(voltar)
	b.MouseEnter:Connect(function() TweenService:Create(esc, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.08 }):Play() end)
	return b
end
local function button(parent, text, size, pos, col, forma)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = col
	b.BorderSizePixel = 0
	b.Text = text
	b.TextScaled = true
	b.RichText = true
	b.Font = Enum.Font.FredokaOne
	b.TextColor3 = rgb(255, 255, 255)
	b.Parent = parent
	estilizar(b, forma or "botao")
	b.MouseButton1Click:Connect(function() tocar("clique") end)
	return b
end
-- a drawn icon (IconesUI) inside a GUI object, above its picture and text
local function icone(parent, nome, tam, pos)
	local im = Instance.new("ImageLabel")
	im.Name = "Icone"
	im.BackgroundTransparency = 1
	im.Image = ICONES[nome] or ""
	im.ScaleType = Enum.ScaleType.Fit
	im.Size = tam
	im.Position = pos
	im.ZIndex = (parent.ZIndex or 1) + 2
	im.Parent = parent
	return im
end
local function gradient(o, c0, c1, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c0, c1)
	g.Rotation = rot or 90
	g.Parent = o
	return g
end

-- ---------------------------------------------------------------- money panel (top left)
local moneyPanel = frame(gui, UDim2.new(0, 230, 0, 70), UDim2.new(0, 10, 0, 6), NAVY, 0.04)
moneyPanel.Name = "PainelDinheiro"
corner(moneyPanel, 16)
stroke(moneyPanel, PRETO, 3)
icone(moneyPanel, "ic_moeda", UDim2.new(0, 42, 0, 42), UDim2.new(0, 8, 0.5, -21))
local moneyText = label(moneyPanel, "$0", UDim2.new(1, -64, 0, 36), UDim2.new(0, 56, 0, 5), rgb(255, 255, 255), Enum.Font.LuckiestGuy)
moneyText.TextXAlignment = Enum.TextXAlignment.Left
moneyText.TextStrokeTransparency = 1
local mst = Instance.new("UIStroke")
mst.Color = PRETO
mst.Thickness = 2.5
mst.Parent = moneyText
local incomeText = label(moneyPanel, "+$0/s", UDim2.new(1, -64, 0, 22), UDim2.new(0, 56, 0, 42), rgb(255, 210, 63), Enum.Font.FredokaOne)
incomeText.TextXAlignment = Enum.TextXAlignment.Left

-- ---------------------------------------------------------------- side buttons (left, under the money)
-- a 3 x 2 grid: it fits on short phones and keeps the bottom left free for the thumbstick
local side = frame(gui, UDim2.new(0, 204, 0, 130), UDim2.new(0, 10, 0, 84), rgb(0, 0, 0), 1)
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.new(0, 64, 0, 62)
layout.CellPadding = UDim2.new(0, 6, 0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = side
local ordemLado = 0
local function sideButton(nomeIcone, text, col)
	local b = button(side, text, UDim2.new(0, 64, 0, 62), UDim2.new(), col, "tile")
	ordemLado = ordemLado + 1
	b.LayoutOrder = ordemLado
	icone(b, nomeIcone, UDim2.new(0, 30, 0, 30), UDim2.new(0.5, -15, 0, 6))
	local t = b:FindFirstChild("Texto")
	if t then
		t.Size = UDim2.new(0.9, 0, 0.3, 0)
		t.Position = UDim2.new(0.05, 0, 0.62, 0)
	end
	return b
end
local bookBtn = sideButton("ic_album", "Álbum", rgb(150, 60, 220))
local rebirthBtn = sideButton("ic_renascer", "Renascer", rgb(230, 70, 150))
local speedBtn = sideButton("ic_melhorias", "Melhorias", rgb(240, 160, 30))
local homeBtn = sideButton("ic_base", "Base", rgb(40, 150, 220))
local missoesBtn = sideButton("ic_missoes", "Missões", rgb(30, 170, 160))
missoesBtn.Name = "BotaoMissoes"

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
-- ---------------------------------------------------------------- short visual effects
-- driven by the frame loop (passo(k) with k going 0..1, then fim), so each one ends and cleans up on time
local efeitos = {}
local function efeito(dur, passo, fim)
	table.insert(efeitos, { t0 = now(), dur = dur, passo = passo, fim = fim })
	if passo then passo(0) end -- drawn at once, not one frame later
end
local function pecaFx(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do p[k] = v end
	p.Parent = workspace
	return p
end
-- the kick: a ring of light that runs out over the grass
local function ondaChute(pos, cor)
	local pecas = {}
	for i = 1, 16 do
		local a = i * math.pi * 2 / 16
		pecas[i] = { a = a, p = pecaFx({ Name = "OndaChute", Size = V(2.2, 0.25, 0.7), Color = cor, CFrame = CFrame.new(pos) }) }
	end
	efeito(0.5, function(k)
		local r = 1.5 + k * 16
		for _, e in ipairs(pecas) do
			e.p.CFrame = CFrame.new(pos + V(math.cos(e.a) * r, 0.2, math.sin(e.a) * r)) * CFrame.Angles(0, -e.a + math.pi / 2, 0)
			e.p.Transparency = k
		end
	end, function() for _, e in ipairs(pecas) do e.p:Destroy() end end)
end
-- the landing of an Épico or better: a column of light in the rarity's colour
local function feixe(pos, cor, ordem)
	local larg = 2 + ordem
	local f = pecaFx({ Name = "FeixeRaridade", Shape = Enum.PartType.Cylinder, Color = cor, Transparency = 0.25,
		Size = V(90, larg, larg), CFrame = CFrame.new(pos + V(0, 45, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	local luz = Instance.new("PointLight")
	luz.Color = cor
	luz.Range = 40
	luz.Brightness = 3
	luz.Parent = f
	efeito(2.4, function(k)
		local w = larg * (1 + 0.15 * math.sin(k * 40)) * (1 - 0.6 * k)
		f.Size = V(90, w, w)
		f.Transparency = 0.25 + 0.75 * k * k
	end, function() f:Destroy() end)
end
-- full-screen tints (behind the HUD): the zone flash and the steal alarm
local function tela(nome)
	local f = Instance.new("Frame")
	f.Name = nome
	f.Size = UDim2.new(1, 0, 1, 36)
	f.Position = UDim2.new(0, 0, 0, -36)
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	f.ZIndex = 0
	f.Visible = false
	f.Parent = gui
	return f
end
local flashT = tela("FlashZona")
-- the steal alarm is a red vignette (red edges, the middle clear): a full red tint over the green
-- grass reads as brown, the edges read as an alarm
local alarmeT = tela("AlarmeRoubo")
local bordas = {}
for i, rot in ipairs({ 0, 90 }) do
	local b = Instance.new("Frame")
	b.Name = (i == 1) and "BordaH" or "BordaV"
	b.Size = UDim2.new(1, 0, 1, 0)
	b.BorderSizePixel = 0
	b.BackgroundColor3 = rgb(255, 25, 35)
	b.BackgroundTransparency = 1
	b.ZIndex = 0
	b.Parent = alarmeT
	local g = Instance.new("UIGradient")
	g.Rotation = rot
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 0) })
	g.Parent = b
	bordas[i] = b
end
local function flashZona(cor)
	flashT.BackgroundColor3 = cor
	flashT.Visible = true
	efeito(0.4, function(k) flashT.BackgroundTransparency = 0.45 + 0.55 * k end, function() flashT.Visible = false end)
end
local function alarmeRoubo()
	alarmeT.Visible = true
	efeito(2.4, function(k)
		local a = 1 - 0.85 * (0.5 - 0.5 * math.cos(k * math.pi * 8)) * (1 - 0.6 * k) -- four pulses
		for _, b in ipairs(bordas) do b.BackgroundTransparency = a end
	end, function() alarmeT.Visible = false end)
end
-- collecting the base's money: gold coins burst from the player
local function chuvaMoedas()
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local p = pecaFx({ Name = "ChuvaMoedas", Size = V(1, 1, 1), Transparency = 1, CFrame = hrp.CFrame + V(0, 2, 0) })
	local att = Instance.new("Attachment")
	att.Parent = p
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(255, 215, 60), rgb(255, 170, 30))
	pe.LightEmission = 0.5
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.4) })
	pe.Speed = NumberRange.new(18, 30)
	pe.SpreadAngle = Vector2.new(35, 35)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Lifetime = NumberRange.new(0.8, 1.3)
	pe.Acceleration = V(0, -55, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-300, 300)
	pe.Rate = 0
	pe.Parent = att
	pe:Emit(30)
	efeito(1.5, nil, function() p:Destroy() end)
end

Aviso.OnClientEvent:Connect(function(msg, col, som)
	toast(tostring(msg), typeof(col) == "Color3" and col or nil)
	if type(som) == "string" then tocar(som) end
	if som == "moedas" then chuvaMoedas() end
	if som == "alarme" then alarmeRoubo() end
end)

-- ---------------------------------------------------------------- banners: carrying (bottom), light show (top)
local carryBanner = frame(gui, UDim2.new(0, 380, 0, 46), UDim2.new(0.5, -190, 1, -150), rgb(80, 10, 50), 0.05)
corner(carryBanner, 14)
stroke(carryBanner, GOLD, 3)
local carryText = label(carryBanner, "", UDim2.new(1, -16, 1, -8), UDim2.new(0, 8, 0, 4), GOLD)
carryBanner.Visible = false
local showBanner = frame(gui, UDim2.new(0, 330, 0, 38), UDim2.new(0.5, -165, 0, 6), NAVY, 0.04)
corner(showBanner, 19)
local showStroke = stroke(showBanner, GOLD, 3)
icone(showBanner, "ic_trofeu", UDim2.new(0, 26, 0, 26), UDim2.new(0, 10, 0.5, -13))
local showText = label(showBanner, "", UDim2.new(1, -50, 1, -8), UDim2.new(0, 40, 0, 4), rgb(255, 210, 63), Enum.Font.LuckiestGuy)
showBanner.Visible = false

-- ---------------------------------------------------------------- modal windows
local function modal(title, w, h, nomeIcone)
	local m = frame(gui, UDim2.new(0, w, 0, h), UDim2.new(0.5, -w / 2, 0.5, -h / 2), rgb(255, 255, 255), 0)
	m.Visible = false
	m.ZIndex = 5
	corner(m, 18)
	stroke(m, PRETO, 4)
	m.BackgroundColor3 = NAVY
	local fita = frame(m, UDim2.new(0, w * 0.62, 0, 46), UDim2.new(0, 8, 0, 4), rgb(255, 200, 40), 0)
	corner(fita, 12)
	stroke(fita, PRETO, 3)
	local t = label(m, title, UDim2.new(0, w * 0.58, 0, 38), UDim2.new(0, 18, 0, 8), rgb(255, 255, 255), Enum.Font.FredokaOne)
	t.TextXAlignment = Enum.TextXAlignment.Left
	if nomeIcone then
		icone(fita, nomeIcone, UDim2.new(0, 34, 0, 34), UDim2.new(0, 8, 0.5, -17))
		t.Position = UDim2.new(0, 56, 0, 8)
		t.Size = UDim2.new(0, w * 0.58 - 38, 0, 38)
	end
	local tst = Instance.new("UIStroke")
	tst.Color = PRETO
	tst.Thickness = 2.5
	tst.Parent = t
	local x = button(m, "X", UDim2.new(0, 44, 0, 40), UDim2.new(1, -52, 0, 8), rgb(220, 50, 60))
	x.MouseButton1Click:Connect(function() m.Visible = false end)
	return m, t
end

-- the collection book: one card per idol with a 3D picture
local book, bookTitle = modal("Álbum de Craques", 640, 330, "ic_album")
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
	for i, d in ipairs(Craques.LISTA) do
		local r = Craques.RARIDADE[d.rar]
		local c = frame(scroll, UDim2.new(), UDim2.new(), rgb(30, 22, 50), 0)
		c.LayoutOrder = i
		corner(c, 12)
		local st = stroke(c, r.texto, 2)
		local vp = Instance.new("ViewportFrame")
		vp.Size = UDim2.new(1, -8, 0, 92)
		vp.Position = UDim2.new(0, 4, 0, 4)
		vp.BackgroundColor3 = r.cor:Lerp(rgb(30, 90, 45), 0.6)
		vp.BorderSizePixel = 0
		vp.Ambient = rgb(170, 160, 190)
		vp.LightColor = rgb(255, 255, 255)
		vp.LightDirection = V(-0.6, -1, 0.8)
		vp.Parent = c
		corner(vp, 10)
		local model = Craques.construir(d.id, "", { semEfeitos = true })
		if model then model.Parent = vp end
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt(V(3.5, 5.8, -14), V(0.4, 3.9, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
		local name = label(c, d.nome, UDim2.new(1, -8, 0, 20), UDim2.new(0, 4, 0, 98), rgb(255, 255, 255), Enum.Font.GothamBold)
		local info = label(c, d.rar .. " • " .. Craques.formatar(d.renda) .. "/s", UDim2.new(1, -8, 0, 16), UDim2.new(0, 4, 0, 120), r.texto, Enum.Font.GothamBold)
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
	bookTitle.Text = "📖 Álbum de Craques  " .. n .. "/" .. #Craques.LISTA
end

-- rebirth window
local reb, _ = modal("Renascer", 420, 250, "ic_renascer")
local rebInfo = label(reb, "", UDim2.new(1, -32, 0, 70), UDim2.new(0, 16, 0, 50), rgb(255, 255, 255), Enum.Font.GothamBold)
local barBack = frame(reb, UDim2.new(1, -32, 0, 22), UDim2.new(0, 16, 0, 128), rgb(10, 6, 20), 0)
corner(barBack, 11)
local bar = frame(barBack, UDim2.new(0, 0, 1, 0), UDim2.new(), rgb(120, 255, 160), 0)
corner(bar, 11)
local barText = label(barBack, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.GothamBold)
local rebGo = button(reb, "RENASCER", UDim2.new(0, 220, 0, 52), UDim2.new(0.5, -110, 1, -66), rgb(230, 70, 150))
local function refreshRebirth()
	local r = plr:GetAttribute("Renascer") or 0
	local cost = Craques.custoRenascer(r)
	local money = plr:GetAttribute("Dinheiro") or 0
	rebInfo.Text = "Renda atual: <font color=\"#ffd84f\">" .. string.format("%.1f", 1 + 0.5 * r) .. "x</font>  →  depois: <font color=\"#78ffa0\">" .. string.format("%.1f", 1 + 0.5 * (r + 1)) .. "x</font>\nVocê perde o dinheiro e os craques da base, mas o álbum fica!"
	bar.Size = UDim2.new(math.clamp(money / cost, 0, 1), 0, 1, 0)
	barText.Text = Craques.formatar(money) .. " / " .. Craques.formatar(cost)
	rebGo.BackgroundColor3 = money >= cost and rgb(230, 70, 150) or rgb(90, 80, 100)
end
rebGo.MouseButton1Click:Connect(function()
	local ok, why = Renascer:InvokeServer()
	if ok then reb.Visible = false
	elseif why == "dinheiro" then toast("💰 Ainda falta dinheiro para renascer", rgb(255, 120, 120)) end
	refreshRebirth()
end)

-- the upgrades window: walking speed, kick strength, luck
local refreshShop, refreshShopLater -- (defined below)
local shop, _ = modal("Melhorias", 470, 300, "ic_melhorias")
local MELHORIAS = {
	{ tipo = "vel", nome = "⚡ Velocidade", attr = "Velocidade", max = Craques.VEL_MAX, custo = Craques.custoVelocidade, cor = rgb(240, 160, 30),
		efeito = function(l) return "anda " .. Craques.velocidade(l) .. " • carregando " .. Craques.velocidadeCarregando(l) end },
	{ tipo = "forca", nome = "🦵 Força do Chute", attr = "Forca", max = Craques.FORCA_MAX, custo = Craques.custoForca, cor = rgb(230, 70, 60),
		efeito = function(l) return math.floor(Craques.distanciaBase(l, plr:GetAttribute("Renascer") or 0)) .. " m (" .. Craques.zonaEm(Craques.distanciaBase(l, plr:GetAttribute("Renascer") or 0)).nome .. ")" end },
	{ tipo = "sorte", nome = "🍀 Sorte", attr = "Sorte", max = Craques.SORTE_MAX, custo = Craques.custoSorte, cor = rgb(40, 170, 80),
		efeito = function(l) return string.format("%.2fx", Craques.sorteJogador(l)) end },
}
local linhas = {}
for i, mlh in ipairs(MELHORIAS) do
	local y = 58 + (i - 1) * 78
	local info = label(shop, "", UDim2.new(0, 270, 0, 62), UDim2.new(0, 16, 0, y), rgb(255, 255, 255), Enum.Font.FredokaOne)
	info.TextXAlignment = Enum.TextXAlignment.Left
	local st = Instance.new("UIStroke")
	st.Color = PRETO
	st.Thickness = 1.5
	st.Parent = info
	local go = button(shop, "", UDim2.new(0, 160, 0, 56), UDim2.new(1, -176, 0, y + 3), mlh.cor)
	go.Name = "Comprar_" .. mlh.tipo
	linhas[i] = { info = info, go = go, m = mlh }
	go.MouseButton1Click:Connect(function()
		local ok, why = Melhorar:InvokeServer(mlh.tipo)
		if not ok and why == "dinheiro" then toast("💰 Ainda falta dinheiro para " .. mlh.nome, rgb(255, 120, 120)) end
		refreshShopLater()
	end)
end
function refreshShop()
	local money = plr:GetAttribute("Dinheiro") or 0
	for _, ln in ipairs(linhas) do
		local mlh = ln.m
		local lvl = plr:GetAttribute(mlh.attr) or 0
		if lvl >= mlh.max then
			ln.info.Text = mlh.nome .. "  •  MÁXIMO\n" .. mlh.efeito(lvl)
			ln.go.Text = "✅ MÁXIMO"
			ln.go.BackgroundColor3 = rgb(90, 90, 100)
		else
			local cost = mlh.custo(lvl)
			ln.info.Text = mlh.nome .. "  •  nível " .. lvl .. "\n" .. mlh.efeito(lvl) .. "  »  " .. mlh.efeito(lvl + 1)
			ln.go.Text = Craques.formatar(cost)
			ln.go.BackgroundColor3 = money >= cost and mlh.cor or rgb(90, 90, 100)
		end
	end
end
function refreshShopLater() if shop.Visible then refreshShop() end end
-- ---------------------------------------------------------------- daily missions
-- a red "!" on the button when a prize is waiting
local selo = frame(missoesBtn, UDim2.new(0, 22, 0, 22), UDim2.new(1, -14, 0, -8), rgb(235, 40, 50), 0)
selo.Name = "SeloMissoes"
selo.ZIndex = missoesBtn.ZIndex + 3
corner(selo, 11)
stroke(selo, PRETO, 2)
local seloT = label(selo, "!", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.FredokaOne)
seloT.ZIndex = selo.ZIndex
selo.Visible = false
local mWin = modal("Missões do Dia", 470, 300, "ic_missoes")
mWin.Name = "JanelaMissoes"
local mLinhas = {}
local CINZA = rgb(90, 90, 100)
for i = 1, Craques.MISSOES_POR_DIA do
	local y = 56 + (i - 1) * 70
	local info = label(mWin, "", UDim2.new(0, 286, 0, 28), UDim2.new(0, 16, 0, y), rgb(255, 255, 255), Enum.Font.FredokaOne)
	info.Name = "TextoMissao_" .. i
	info.TextXAlignment = Enum.TextXAlignment.Left
	local st = Instance.new("UIStroke")
	st.Color = PRETO
	st.Thickness = 1.5
	st.Parent = info
	local barra = frame(mWin, UDim2.new(0, 286, 0, 20), UDim2.new(0, 16, 0, y + 32), rgb(16, 40, 24), 0)
	corner(barra, 10)
	stroke(barra, PRETO, 2)
	local cheio = frame(barra, UDim2.new(0, 0, 1, 0), UDim2.new(), rgb(255, 205, 50), 0)
	cheio.Name = "Cheio"
	corner(cheio, 10)
	gradient(cheio, rgb(255, 230, 110), rgb(250, 160, 30), 90)
	local prog = label(barra, "", UDim2.new(1, 0, 1, 0), UDim2.new(), rgb(255, 255, 255), Enum.Font.FredokaOne)
	prog.Name = "Progresso"
	prog.ZIndex = barra.ZIndex + 2
	local go = button(mWin, "", UDim2.new(0, 140, 0, 52), UDim2.new(1, -156, 0, y + 2), rgb(40, 190, 80))
	go.Name = "PegarMissao_" .. i
	mLinhas[i] = { info = info, cheio = cheio, prog = prog, go = go }
end
local rodape = label(mWin, "", UDim2.new(1, -32, 0, 26), UDim2.new(0, 16, 1, -34), rgb(255, 230, 120), Enum.Font.FredokaOne)
rodape.Name = "RodapeMissoes"
local function tempo(seg)
	seg = math.max(0, math.floor(seg))
	if seg >= 3600 then return math.floor(seg / 3600) .. "h " .. math.floor(seg % 3600 / 60) .. "m" end
	return math.floor(seg / 60) .. ":" .. string.format("%02d", seg % 60)
end
local function estadoMissoes()
	local m = Craques.decodificarMissoes(plr:GetAttribute("Missoes"))
	if not m then return nil end
	return m, Craques.missoesDoDia(m.dia)
end
local function textoRodape()
	local m = estadoMissoes()
	if not m then return "" end
	local boost = (plr:GetAttribute("SorteBoost") or 0) - now()
	local novas = "novas em " .. tempo(Craques.fimDoDia(m.dia) - now())
	if boost > 0 then return "🍀 Sorte " .. Craques.BONUS_SORTE .. "x ativa: " .. tempo(boost) .. "  •  " .. novas end
	local todas = true
	for i = 1, Craques.MISSOES_POR_DIA do if not m.pego[i] then todas = false end end
	if todas then return "✅ Tudo feito hoje!  •  " .. novas end
	return "Faça as 3 → 🍀 Sorte " .. Craques.BONUS_SORTE .. "x por " .. math.floor(Craques.BONUS_DURACAO / 60) .. " min  •  " .. novas
end
local function refreshMissoes()
	local m, lista = estadoMissoes()
	local prontas = 0
	if m then
		for i, ln in ipairs(mLinhas) do
			local ms = lista[i]
			local txt, p = Craques.textoMissao(ms.id, ms.meta, m.prog[i])
			local f = Craques.fracaoMissao(ms.id, ms.meta, m.prog[i])
			local premio = Craques.premioMissao(ms.id, plr:GetAttribute("Renda") or 0)
			ln.info.Text = txt
			ln.cheio.Size = UDim2.new(f, 0, 1, 0)
			ln.prog.Text = p
			if m.pego[i] then
				ln.go.Text = "✅ PEGO"
				ln.go.BackgroundColor3 = CINZA
			elseif f >= 1 then
				ln.go.Text = "🎁 " .. Craques.formatar(premio)
				ln.go.BackgroundColor3 = rgb(40, 190, 80)
				prontas = prontas + 1
			else
				ln.go.Text = Craques.formatar(premio)
				ln.go.BackgroundColor3 = CINZA
			end
		end
	end
	selo.Visible = prontas > 0
	rodape.Text = textoRodape()
end
for i, ln in ipairs(mLinhas) do
	ln.go.MouseButton1Click:Connect(function()
		local ok, premio, todas = Missao:InvokeServer("pegar", i)
		if ok then
			toast("🎁 Prêmio da missão: +" .. Craques.formatar(premio), rgb(120, 255, 160))
			tocar(todas and "renascer" or "moedas")
			brilhar(ln.go)
		elseif premio == "falta" then
			toast("📋 Termine a missão primeiro!", rgb(255, 220, 120))
		end
		refreshMissoes()
	end)
end
plr:GetAttributeChangedSignal("Missoes"):Connect(refreshMissoes)
plr:GetAttributeChangedSignal("SorteBoost"):Connect(refreshMissoes)
missoesBtn.MouseButton1Click:Connect(function()
	book.Visible = false
	reb.Visible = false
	shop.Visible = false
	mWin.Visible = not mWin.Visible
	if mWin.Visible then refreshMissoes() end
end)
refreshMissoes()

speedBtn.MouseButton1Click:Connect(function()
	book.Visible = false
	reb.Visible = false
	mWin.Visible = false
	shop.Visible = not shop.Visible
	if shop.Visible then refreshShop() end
end)
for _, a in ipairs({ "Forca", "Sorte" }) do plr:GetAttributeChangedSignal(a):Connect(function() refreshShopLater() end) end
plr:GetAttributeChangedSignal("Velocidade"):Connect(function() if shop.Visible then refreshShop() end end)

bookBtn.MouseButton1Click:Connect(function()
	shop.Visible = false
	reb.Visible = false
	mWin.Visible = false
	book.Visible = not book.Visible
	if book.Visible then refreshBook() end
end)
rebirthBtn.MouseButton1Click:Connect(function()
	book.Visible = false
	shop.Visible = false
	mWin.Visible = false
	reb.Visible = not reb.Visible
	if reb.Visible then refreshRebirth() end
end)
homeBtn.MouseButton1Click:Connect(function()
	if plr:GetAttribute("Carregando") then toast("🏃 Corra! Não dá para teleportar carregando um craque", rgb(255, 200, 120)) return end
	IrBase:FireServer()
end)

-- money / income text
local shownMoney = 0
local function textoRenda()
	local txt = "+" .. Craques.formatar(plr:GetAttribute("Renda") or 0) .. "/s   •   x" .. string.format("%.1f", 1 + 0.5 * (plr:GetAttribute("Renascer") or 0))
	local boost = (plr:GetAttribute("SorteBoost") or 0) - now()
	if boost > 0 then txt = txt .. "   🍀" .. Craques.BONUS_SORTE .. "x " .. tempo(boost) end
	return txt
end
local function refreshMoney()
	incomeText.Text = textoRenda()
	if mWin.Visible then refreshMissoes() end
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
	local id = m:GetAttribute("Craque")
	local d = id and Craques.POR_ID[id]
	local p = Instance.new("ProximityPrompt")
	p.Name = "Comprar"
	p.ActionText = "Comprar " .. Craques.formatar(m:GetAttribute("Preco") or 0)
	p.ObjectText = d and d.nome or "Craque"
	p.HoldDuration = 0.4
	p.MaxActivationDistance = 13
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.Parent = root
	p.Triggered:Connect(function()
		if (plr:GetAttribute("Dinheiro") or 0) < (m:GetAttribute("Preco") or 0) then
			toast("💰 Falta dinheiro para " .. (d and d.nome or "esse craque"), rgb(255, 120, 120))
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

-- the rest pose of each limb joint (Craques.animarMembros), forgotten with the joint
local repousoJuntas = setmetatable({}, { __mode = "k" })
-- craques carried over a thief's head: they kick their legs
local carregados = {}
workspace.ChildAdded:Connect(function(m)
	if m:IsA("Model") and m:GetAttribute("Craque") then carregados[m] = true end
end)
workspace.ChildRemoved:Connect(function(m) carregados[m] = nil end)

-- idols on the pedestals: a little dance
local dancers = {}
local function addDancer(m)
	if m:IsA("Model") and m.Name == "Craque" and m:GetAttribute("Craque") then dancers[m] = math.random() * 6 end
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

-- the evening of the final: the sun goes down, the floodlights' spotlights and the screen over the south stand
-- (all looked up by name, so a map without them still plays)
local focos, telao = {}, nil
for _, d in ipairs(mapa:GetDescendants()) do
	if d:IsA("SpotLight") and d.Name == "Foco" then table.insert(focos, d) end
	if d:IsA("BasePart") and d.Name == "Telao" then telao = d end
end
local telaoLinha = telao and telao:FindFirstChild("Linha", true)
local TARDE, NOITINHA = Lighting.ClockTime, 17.6 -- the afternoon of the server; the sunset of the final
local entardecer, tEntardecer = 0, nil -- 0 = afternoon, 1 = sunset; the time of the last step (3 s each way)
local DURACAO_ENTARDECER = 3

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
	ring.Color = rgb(230, 30, 40)
	ring.Transparency = 0.3
	ring.Size = V(0.2, 2, 2)
	ring.CFrame = hrp.CFrame * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.rad(90), 0)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.3), { Size = V(0.2, 12, 12), Transparency = 1 }):Play()
	task.delay(0.35, function() ring:Destroy() end)
end
local function hookTool(t)
	if t:IsA("Tool") and t.Name == "Cartao Vermelho" and not t:GetAttribute("FxLocal") then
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

-- ---------------------------------------------------------------- the kick (Campo do Chute)
-- near the penalty spot the CHUTAR button shows; the first tap starts the power bar (it goes up and down),
-- the second stops it: the server gives the grade, the distance, the zone and the craque found. The ball
-- then flies down the lane with the camera behind it; the zones it crosses show their luck.
local PENALTI = Craques.PENALTI
local kickBtn = button(gui, "CHUTAR", UDim2.new(0, 210, 0, 66), UDim2.new(0.5, -105, 1, -150), rgb(255, 185, 30))
kickBtn.Name = "Chutar"
kickBtn.Visible = false
local kickIcone = icone(kickBtn, "ic_bola", UDim2.new(0, 42, 0, 42), UDim2.new(0, 16, 0.5, -21))
do
	local t = kickBtn:FindFirstChild("Texto")
	if t then
		t.Font = Enum.Font.LuckiestGuy
		t.Position = UDim2.new(0.3, 0, 0.12, 0)
		t.Size = UDim2.new(0.62, 0, 0.76, 0)
	end
end
local function estadoBotaoChute(parar)
	kickBtn.Text = parar and "PARAR!" or "CHUTAR"
	kickBtn.BackgroundColor3 = parar and rgb(229, 49, 59) or rgb(255, 185, 30)
	kickIcone.Image = ICONES[parar and "ic_parar" or "ic_bola"] or ""
end
-- the power bar: FRACO (red) at the bottom, BOM (yellow), ÓTIMO (green), PERFEITO (gold) at the top
local barraF = frame(gui, UDim2.new(0, 56, 0, 236), UDim2.new(0.5, 240, 0.5, -104), rgb(20, 20, 26), 0) -- right of the toasts, under the event banner
barraF.Name = "BarraForca"
barraF.Visible = false
corner(barraF, 28)
stroke(barraF, PRETO, 4)
do
	local titulo = label(barraF, "FORÇA", UDim2.new(0, 90, 0, 22), UDim2.new(0.5, -45, 0, -28), rgb(255, 255, 255), Enum.Font.LuckiestGuy)
	titulo.Name = "TituloForca"
	for _, faixa in ipairs({ { 0, 0.45, rgb(229, 49, 59), "FRACO" }, { 0.45, 0.75, rgb(47, 123, 234), "BOM" }, { 0.75, 0.92, rgb(47, 191, 91), "ÓTIMO" }, { 0.92, 1, rgb(255, 210, 63), "PERFEITO" } }) do
		local f = frame(barraF, UDim2.new(1, -12, faixa[2] - faixa[1], -2), UDim2.new(0, 6, 1 - faixa[2], 1), faixa[3], 0)
		f.Name = "Faixa"
		corner(f, (faixa[1] == 0 or faixa[2] == 1) and 18 or 4)
		local r = label(barraF, faixa[4], UDim2.new(0, 80, 0, 18), UDim2.new(1, 8, 1 - (faixa[1] + faixa[2]) / 2, -9), faixa[3]:Lerp(rgb(255, 255, 255), 0.35), Enum.Font.FredokaOne)
		r.Name = "RotuloFaixa"
		r.TextXAlignment = Enum.TextXAlignment.Left
	end
end
-- the needle: a white line across the gauge with a drawn arrow on its left
local agulha = frame(barraF, UDim2.new(1, 30, 0, 6), UDim2.new(0, -28, 1, -3), rgb(255, 255, 255), 0)
agulha.Name = "Agulha"
corner(agulha, 3)
stroke(agulha, PRETO, 2)
icone(agulha, "ic_agulha", UDim2.new(0, 30, 0, 30), UDim2.new(0, -14, 0.5, -15))
-- big texts: the grade, the distance, the zone with its luck
local function textoGrande(nome, tam, pos, cor)
	local t = label(gui, "", tam, pos, cor, Enum.Font.LuckiestGuy)
	t.Name = nome
	t.TextStrokeTransparency = 1
	local st = Instance.new("UIStroke")
	st.Color = PRETO
	st.Thickness = 4
	st.Parent = t
	local esc = Instance.new("UIScale")
	esc.Parent = t
	t.Visible = false
	return t, esc
end
-- one column under the event banner (y 6..44): distance, zone, grade, and what was found at the bottom
local distT = textoGrande("Distancia", UDim2.new(0, 300, 0, 54), UDim2.new(0.5, -150, 0, 50), rgb(255, 255, 255))
local zonaT, zonaEsc = textoGrande("Zona", UDim2.new(0, 500, 0, 48), UDim2.new(0.5, -250, 0, 106), rgb(120, 255, 160))
local notaT, notaEsc = textoGrande("Nota", UDim2.new(0, 440, 0, 74), UDim2.new(0.5, -220, 0, 158), rgb(255, 230, 90))
local achouT, achouEsc = textoGrande("Achou", UDim2.new(0, 560, 0, 62), UDim2.new(0.5, -280, 1, -70), rgb(255, 255, 255))
local function pop(t, esc, txt, cor)
	t.Text = txt
	if cor then t.TextColor3 = cor end
	t.Visible = true
	esc.Scale = 1.8
	TweenService:Create(esc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end
local CORES_NOTA = { ["PERFEITO!"] = rgb(255, 225, 80), ["ÓTIMO!"] = rgb(90, 230, 110), BOM = rgb(255, 255, 255), FRACO = rgb(255, 110, 100) }
local chuteEstado = nil -- nil | { t0 = start } while the bar runs | "voando"
local function confete(pos, cor, n)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(1, 1, 1)
	p.Position = pos
	p.Parent = workspace
	local att = Instance.new("Attachment")
	att.Parent = p
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, cor), ColorSequenceKeypoint.new(0.5, rgb(255, 255, 255)), ColorSequenceKeypoint.new(1, GOLD) })
	pe.LightEmission = 0.6
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.2) })
	pe.Speed = NumberRange.new(20, 40)
	pe.SpreadAngle = Vector2.new(70, 70)
	pe.Lifetime = NumberRange.new(1, 1.8)
	pe.Acceleration = V(0, -30, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.Rate = 0
	pe.Parent = att
	pe:Emit(n or 60)
	task.delay(3, function() p:Destroy() end)
end
-- ---------------------------------------------------------------- the avatar's kick
-- A kick made on the avatar's own joints (R15 or R6): the right leg swings back with the knee bent, then
-- whips through the ball; the arms swing against it and the body leans back, then forward. Each joint's C0
-- turns around its parent part's X axis (the body's right), on top of what the Animator plays, and is put
-- back at the end; golpe() is called when the foot meets the ball. Other players' kicks play the same way.
local CHUTE_GOLPE, CHUTE_DUR = 0.3, 0.62
-- (time s, angle rad) per joint: + swings a leg or an arm forward, + leans the body back
local CHUTE_POSES = {
	quadrilD = { { 0, 0 }, { 0.22, -0.9 }, { 0.32, 1.4 }, { 0.42, 1.1 }, { 0.62, 0 } },
	joelhoD = { { 0, 0 }, { 0.22, -1.3 }, { 0.32, -0.1 }, { 0.42, -0.25 }, { 0.62, 0 } },
	quadrilE = { { 0, 0 }, { 0.22, 0.15 }, { 0.32, -0.2 }, { 0.42, -0.15 }, { 0.62, 0 } },
	ombroD = { { 0, 0 }, { 0.22, -0.5 }, { 0.32, 0.6 }, { 0.42, 0.4 }, { 0.62, 0 } },
	ombroE = { { 0, 0 }, { 0.22, 0.9 }, { 0.32, -0.5 }, { 0.42, -0.3 }, { 0.62, 0 } },
	corpo = { { 0, 0 }, { 0.22, 0.15 }, { 0.32, -0.2 }, { 0.42, -0.15 }, { 0.62, 0 } },
}
local function curva(chaves, t)
	for i = 1, #chaves - 1 do
		local a, b = chaves[i], chaves[i + 1]
		if t <= b[1] then
			local k = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			k = k * k * (3 - 2 * k)
			return a[2] + (b[2] - a[2]) * k
		end
	end
	return chaves[#chaves][2]
end
local function juntasDoChute(ch)
	local function j(parte, nome)
		local p = ch:FindFirstChild(parte)
		local mo = p and p:FindFirstChild(nome)
		return (mo and mo:IsA("Motor6D")) and mo or nil
	end
	if ch:FindFirstChild("UpperTorso") then
		return { quadrilD = j("RightUpperLeg", "RightHip"), joelhoD = j("RightLowerLeg", "RightKnee"), quadrilE = j("LeftUpperLeg", "LeftHip"),
			ombroD = j("RightUpperArm", "RightShoulder"), ombroE = j("LeftUpperArm", "LeftShoulder"), corpo = j("UpperTorso", "Waist") }
	end
	return { quadrilD = j("Torso", "Right Hip"), quadrilE = j("Torso", "Left Hip"), ombroD = j("Torso", "Right Shoulder"),
		ombroE = j("Torso", "Left Shoulder"), corpo = j("HumanoidRootPart", "RootJoint") }
end
local chutando = setmetatable({}, { __mode = "k" }) -- a character whose kick is playing
local function animarChute(ch, golpe)
	if not ch or chutando[ch] then
		if golpe then golpe() end
		return
	end
	local juntas, base = {}, {}
	for nome, mo in pairs(juntasDoChute(ch)) do juntas[nome] = mo base[nome] = mo.C0 end
	chutando[ch] = true
	local bateu = false
	efeito(CHUTE_DUR, function(k)
		local t = k * CHUTE_DUR
		for nome, mo in pairs(juntas) do
			local b = base[nome]
			local p = b.Position
			mo.C0 = CFrame.new(p) * CFrame.Angles(curva(CHUTE_POSES[nome], t), 0, 0) * CFrame.new(-p) * b
		end
		if not bateu and t >= CHUTE_GOLPE then
			bateu = true
			if golpe then golpe() end
		end
	end, function()
		for nome, mo in pairs(juntas) do mo.C0 = base[nome] end
		chutando[ch] = nil
		if not bateu and golpe then golpe() end
	end)
end
-- while the bar runs the avatar stands behind the ball, facing the lane, its right foot in line with it
local pulosAntes = nil
local function prepararChute()
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	local pos = V(PENALTI.X + 1, hrp.Position.Y, PENALTI.Z - 3) -- facing +Z the right side is -X
	hrp.CFrame = CFrame.lookAt(pos, pos + V(0, 0, 1))
	pulosAntes = pulosAntes or { hum.JumpPower, hum.JumpHeight }
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
end
local function soltarPersonagem()
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = Craques.velocidade(plr:GetAttribute("Velocidade") or 0)
		if pulosAntes then hum.JumpPower, hum.JumpHeight = pulosAntes[1], pulosAntes[2] end
		hum.AutoRotate = true
	end
	pulosAntes = nil
end
ChuteAnim.OnClientEvent:Connect(function(quem)
	if quem == plr then return end
	local ch = quem and quem.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if hrp and cam and (hrp.Position - cam.CFrame.Position).Magnitude < 300 then animarChute(ch) end
end)
-- the ball on the penalty spot (server parts): hidden here while the kicked ball flies, so there is one ball.
-- When the server put the 3D ball there (BolaDoPenalti3D) only that one is shown/hidden: the old part ball
-- stays hidden under it.
local function bolaParada(visivel)
	local nova = mapa:FindFirstChild("BolaDoPenalti3D", true)
	for _, d in ipairs(mapa:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "BolaDoPenalti3D" or (not nova and (d.Name == "BolaDoPenalti" or d.Name == "ManchaBola"))) then
			d.Transparency = visivel and 0 or 1
		end
	end
end
-- the textured 3D ball of a sculpted craque (Craques3D), the given size; nil while none is loaded
bola3D = function(diametro)
	local pasta = ReplicatedStorage:FindFirstChild("Craques3D")
	if not pasta then return nil end
	for _, tpl in ipairs(pasta:GetChildren()) do
		local b = tpl:FindFirstChild("Bola")
		if b and b:IsA("BasePart") then
			local nova = b:Clone()
			for _, a in ipairs(nova:GetChildren()) do a:Destroy() end
			local tam = b:GetAttribute("Tamanho") or b.Size
			nova.Size = tam * (diametro / math.max(tam.Y, 0.01))
			nova.CanCollide = false
			nova.CanQuery = false
			nova.CanTouch = false
			return nova
		end
	end
	return nil
end
local function terminarChute(cam, tipoAntes, bola, modelo)
	for _, o in ipairs({ bola, modelo }) do if o then o:Destroy() end end
	soltarPersonagem()
	bolaParada(true)
	if cam then cam.CameraType = (tipoAntes == nil or tipoAntes == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or tipoAntes end
	for _, t in ipairs({ notaT, distT, zonaT, achouT }) do t.Visible = false end
	chuteEstado = nil
	estadoBotaoChute(false)
end
local function voarBola(r)
	pop(notaT, notaEsc, r.nota, CORES_NOTA[r.nota])
	ondaChute(PENALTI + V(0, 0.2, 0), CORES_NOTA[r.nota] or GOLD)
	tocar("chute")
	tocar("voo")
	if r.nota == "PERFEITO!" then tocar("perfeito") end
	local cam = workspace.CurrentCamera
	local tipoAntes = cam and cam.CameraType
	local camInicio = cam and cam.CFrame
	local bola = bola3D(2.2)
	if not bola then
		bola = Instance.new("Part")
		bola.Shape = Enum.PartType.Ball
		bola.Size = V(2.2, 2.2, 2.2)
		bola.Color = rgb(255, 255, 255)
		bola.Material = Enum.Material.SmoothPlastic
	end
	bola.Name = "BolaChutada"
	bola.CFrame = CFrame.new(PENALTI + V(0, 1.1, 0)) -- born on the spot, not at the world's origin
	bola.Anchored = true
	bola.CanCollide = false
	bola.CanQuery = false
	bola.CanTouch = false
	bola.Parent = workspace
	local a0 = Instance.new("Attachment")
	a0.Position = V(0, 0.8, 0)
	a0.Parent = bola
	local a1 = Instance.new("Attachment")
	a1.Position = V(0, -0.8, 0)
	a1.Parent = bola
	local rastro = Instance.new("Trail")
	rastro.Attachment0, rastro.Attachment1 = a0, a1
	rastro.Color = ColorSequence.new(CORES_NOTA[r.nota] or GOLD, rgb(255, 255, 255))
	rastro.LightEmission = 0.7
	rastro.Lifetime = 0.5
	rastro.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	rastro.Parent = bola
	local origem = PENALTI + V(0, 1.1, 0)
	local destino = PENALTI + V(0, 1.1, r.dist)
	local dur = 1.3 + r.dist / 380
	local altura = 18 + r.dist * 0.16
	if cam then cam.CameraType = Enum.CameraType.Scriptable end
	local t0 = now()
	local zonaAtual = nil
	local pousou, modelo = nil, nil
	local con
	con = RunService.RenderStepped:Connect(function()
		if pousou then
			-- a moment to look at the craque found, then back to the player
			if now() - pousou >= 2.4 then
				con:Disconnect()
				terminarChute(cam, tipoAntes, bola, modelo)
			end
			return
		end
		local k = math.clamp((now() - t0) / dur, 0, 1)
		local pos = origem:Lerp(destino, k) + V(0, math.sin(k * math.pi) * altura, 0)
		bola.CFrame = CFrame.new(pos) * CFrame.Angles(k * 40, 0, 0)
		-- a PERFEITO shakes the camera for a moment
		local tremor = (r.nota == "PERFEITO!" and now() - t0 < 0.35) and V(math.random() - 0.5, math.random() - 0.5, 0) * 1.4 or V()
		if cam then
			local alvo = CFrame.lookAt(pos + V(16, 9 + altura * 0.15, -28) + tremor, pos)
			local mistura = math.clamp((now() - t0) / 0.35, 0, 1) -- from the kick view to the chase view
			cam.CFrame = camInicio and camInicio:Lerp(alvo, mistura * mistura * (3 - 2 * mistura)) or alvo
		end
		local d = r.dist * k
		distT.Visible = true
		distT.Text = math.floor(d) .. " m"
		local z = Craques.zonaEm(d)
		if z ~= zonaAtual then
			if zonaAtual then flashZona(z.cor) end -- a flash each time the ball enters a new zone
			zonaAtual = z
			pop(zonaT, zonaEsc, Craques.maiusculas(z.nome) .. "  •  SORTE " .. z.sorte .. "x", z.cor:Lerp(rgb(255, 255, 255), 0.35))
		end
		if k >= 1 then
			pousou = now()
			-- the landing: confetti, the craque found pops up there, then back to the knight
			local def = Craques.POR_ID[r.id]
			local rar = def and Craques.RARIDADE[def.rar]
			confete(destino, rar and rar.cor or GOLD, rar and (rar.ordem >= 4 and 140 or 60) or 60)
			if rar and rar.ordem >= 3 then feixe(V(destino.X, PENALTI.Y, destino.Z), rar.cor, rar.ordem) end
			modelo = def and Craques.construir(r.id, r.mut)
			if modelo then
				modelo:PivotTo(CFrame.new(destino.X, PENALTI.Y - 1.2, destino.Z) * CFrame.Angles(0, math.rad(180), 0))
				modelo.Parent = workspace
				if cam then cam.CFrame = CFrame.lookAt(destino + V(7, 6, -14), destino + V(0, 3, 0)) end
			end
			local mut = Craques.MUTACAO[r.mut or ""]
			local nomeMut = (mut and mut.nome ~= "") and (" " .. mut.nome) or ""
			pop(achouT, achouEsc, "ACHOU: " .. (def and def.nome or "?") .. nomeMut .. "\n<font size=\"22\">" .. (def and def.rar or "") .. (r.destino == "base" and "  •  foi para a sua base!" or "  •  base cheia: vendido") .. "</font>", rar and rar.texto or GOLD)
			-- the crowd cheers; a fanfare for Lendário and up, coins otherwise
			tocar("torcida")
			tocar(rar and rar.ordem >= 4 and "missao" or "moedas")
		end
	end)
end
kickBtn.MouseButton1Click:Connect(function()
	if chuteEstado == "voando" then return end
	if type(chuteEstado) == "table" then
		-- second tap: stop the bar and kick
		local t = now()
		chuteEstado = "voando"
		barraF.Visible = false
		kickBtn.Visible = false
		toastBox.Visible = false
		local r = Chute:InvokeServer("soltar", t)
		if type(r) ~= "table" then terminarChute(nil, nil) return end
		-- the kick seen from the side; the ball leaves when the foot meets it
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(PENALTI + V(-8.5, 3.8, -1.5), PENALTI + V(0.6, 2.4, -1.6))
		end
		animarChute(plr.Character, function()
			bolaParada(false)
			voarBola(r)
		end)
		return
	end
	local t0, erro, falta = Chute:InvokeServer("iniciar")
	if type(t0) ~= "number" then
		if erro == "espera" then toast("⏳ Espere " .. math.ceil(falta or 1) .. "s para chutar de novo", rgb(255, 220, 120))
		elseif erro == "carregando" then toast("🏃 Leve o craque para a sua base antes de chutar!", rgb(255, 200, 120))
		elseif erro == "longe" then toast("⚽ Vá até a marca do pênalti!", rgb(255, 220, 120)) end
		return
	end
	chuteEstado = { t0 = t0 }
	prepararChute()
	tocar("apito")
	-- the windows would cover the power bar and the big texts
	book.Visible = false
	reb.Visible = false
	shop.Visible = false
	mWin.Visible = false
	barraF.Visible = true
	estadoBotaoChute(true)
end)
local function pertoDoPenalti()
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	local p = hrp.Position
	return (V(p.X, PENALTI.Y, p.Z) - PENALTI).Magnitude < 16
end

-- ---------------------------------------------------------------- the frame loop
local PI = math.pi
local lastSlow = 0
local ultimoSegundo = 0
RunService.RenderStepped:Connect(function(dt)
	local t = now()
	for i = #efeitos, 1, -1 do
		local e = efeitos[i]
		local k = math.clamp((t - e.t0) / e.dur, 0, 1)
		if e.passo then e.passo(k) end
		if k >= 1 then
			table.remove(efeitos, i)
			if e.fim then e.fim() end
		end
	end
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or V()
	-- money counts up smoothly
	local target = plr:GetAttribute("Dinheiro") or 0
	shownMoney = shownMoney + (target - shownMoney) * math.min(1, dt * 8)
	if math.abs(target - shownMoney) < 1 then shownMoney = target end
	moneyText.Text = Craques.formatar(shownMoney)
	-- the kick: the button near the penalty spot, the needle of the power bar
	-- (hidden while the ball flies, so it does not cover the texts; the toasts too, they come back after)
	kickBtn.Visible = type(chuteEstado) == "table" or (chuteEstado == nil and pertoDoPenalti())
	toastBox.Visible = chuteEstado ~= "voando"
	if type(chuteEstado) == "table" then
		local v = Craques.barra(t - chuteEstado.t0)
		agulha.Position = UDim2.new(0, -28, 1 - v, -3)
	end
	-- runway walkers (position from the server clock, a little hop and sway)
	for m, w in pairs(walkers) do
		local t0, vel, z0 = m:GetAttribute("T0"), m:GetAttribute("Vel"), m:GetAttribute("Z0")
		if m.Parent == passarela and t0 and vel and z0 and m.PrimaryPart then
			local z = z0 + vel * (t - t0)
			local ph = t * 7 + w.phase
			local hop = math.abs(math.sin(ph)) * 0.35
			m:PivotTo(CFrame.new(0, 1.2 + hop, z) * CFrame.Angles(0, PI, math.sin(ph) * 0.06))
			Craques.animarMembros(m, ph, 1, repousoJuntas) -- one step per hop
		end
	end
	-- idols walking home
	if indoFolder then
		for _, m in ipairs(indoFolder:GetChildren()) do
			local pts = m:IsA("Model") and m.PrimaryPart and caminho(m)
			local t0, vel = m:GetAttribute("T0"), m:GetAttribute("Vel")
			if pts and t0 and vel then
				local pos, dir = Craques.pontoNoCaminho(pts, vel * (t - t0))
				local flat = Vector3.new(dir.X, 0, dir.Z)
				local hop = math.abs(math.sin(t * 9)) * 0.4
				local look = flat.Magnitude > 0.01 and CFrame.lookAt(pos, pos + flat) or CFrame.new(pos)
				m:PivotTo(look + Vector3.new(0, hop, 0))
				Craques.animarMembros(m, t * 9, 1, repousoJuntas)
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
	-- carried craques kick their legs in the air
	for m in pairs(carregados) do
		local raiz = m.PrimaryPart
		if m.Parent == workspace and raiz and raiz:FindFirstChild("Carregando") then
			Craques.animarMembros(m, t * 14, 0.6, repousoJuntas)
		elseif m.Parent ~= workspace then
			carregados[m] = nil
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
				Craques.animarMembros(m, a, 0.45, repousoJuntas) -- a little dance step
			end
		end
	end
	-- show / arches / rainbow, a few times per second is enough for colours
	if t - lastSlow > 0.05 then
		lastSlow = t
		if math.floor(t) ~= ultimoSegundo then
			-- once a second: the luck bonus and the missions countdown
			ultimoSegundo = math.floor(t)
			incomeText.Text = textoRenda()
			if mWin.Visible then rodape.Text = textoRodape() end
		end
		local showAte = workspace:GetAttribute("ShowAte") or 0
		local show = t < showAte
		showBanner.Visible = show
		showCC.Enabled = show
		if show then
			local left = math.max(0, math.floor(showAte - t))
			showText.Text = string.format("FINAL DO CAMPEONATO  %d:%02d", left // 60, left % 60)
			local hue = (t * 0.3) % 1
			showStroke.Color = Color3.fromHSV(hue, 0.8, 1)
			showCC.TintColor = Color3.fromHSV(hue, 0.12, 1)
			showCC.Saturation = 0.25
			if t - lastFirework > 0.5 then
				lastFirework = t
				firework()
			end
			if telaoLinha then
				telaoLinha.Text = (math.floor(t * 2) % 2 == 0) and "FINAL DO CAMPEONATO!" or "CRAQUES RAROS NO TÚNEL!"
				telaoLinha.TextColor3 = Color3.fromHSV(hue, 0.5, 1)
			end
		elseif telaoLinha and telaoLinha.Text ~= "CRAQUES BRAINROT" then
			telaoLinha.Text = "CRAQUES BRAINROT"
			telaoLinha.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		-- the sun sets for the final and comes back after it (3 s each way, by the clock, whatever the frame rate)
		local alvoTarde = show and 1 or 0
		local passo = math.min(t - (tEntardecer or t), 0.5) / DURACAO_ENTARDECER
		tEntardecer = t
		if entardecer ~= alvoTarde then
			entardecer = alvoTarde > entardecer and math.min(1, entardecer + passo) or math.max(0, entardecer - passo)
			Lighting.ClockTime = TARDE + (NOITINHA - TARDE) * entardecer
			for _, f in ipairs(focos) do f.Enabled = entardecer > 0.5 end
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
		{ "⚽ Bem-vindo ao CHUTE E ROUBA: CRAQUES BRAINROT!", GOLD },
		{ "🦵 Vá até a marca do pênalti (norte) e CHUTE: pare a barra no amarelo = PERFEITO!", rgb(255, 230, 120) },
		{ "🍀 Quanto mais longe a bola cair, mais sorte: Praia, Floresta, Neve, Deserto, Vulcão!", rgb(120, 255, 160) },
		{ "🛍️ Compre craques que saem do túnel — eles rendem dinheiro na sua base", CYAN },
		{ "😈 Roube craques das outras bases e corra para a sua! 🟥 Use o cartão vermelho nos ladrões", rgb(255, 140, 140) },
	}
	for _, tip in ipairs(tips) do
		toast(tip[1], tip[2])
		task.wait(4.2)
	end
end)
