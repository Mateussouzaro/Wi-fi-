-- Historia (ModuleScript under the client Script): the story mode of MAGIC ERA, narrated in Brazilian
-- Portuguese (AudioIds, made by tools/gerar_audio.py).
--   * M.prologo(): the opening — five scenes, a camera flying over the kingdom and the Vale, black bars,
--     subtitles and the narrator; "Pular »" skips it. Plays when a new knight enters, and from the menu.
--   * M.capitulo(chave): a narrated title card when a chapter starts (C.CAPITULOS).
-- Both wait until they end (or are skipped).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Config"))
local okAU, AU = pcall(function() return require(RS:WaitForChild("AudioIds", 5)) end)
if not okAU or type(AU) ~= "table" then AU = { ids = {}, dur = {} } end

local plr = Players.LocalPlayer
-- (the game clock, also driven by the test mock)
local function relogio() return workspace:GetServerTimeNow() end
local V, CF = Vector3.new, CFrame.new

local M = {}
M.ativa = false
M.pulou = false
M.sons = true
M.cenaAtual = nil -- (for the tests) the id of the scene on screen

local function tw(o, t, props, estilo)
	local x = TweenService:Create(o, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = pai
	return o
end
local function duracao(id, texto)
	return AU.dur[id] or math.max(4, #texto * 0.065)
end
local voz = nil
local function falar(id)
	if voz then voz:Stop() voz:Destroy() voz = nil end
	if not M.sons or not AU.ids[id] then return end
	voz = novo("Sound", { Name = "Narracao", SoundId = AU.ids[id], Volume = 1 }, SoundService)
	pcall(function() voz:Play() end)
end
local function calar()
	if voz then voz:Stop() voz:Destroy() voz = nil end
end
-- waits `t` seconds, or less if the player skipped
local function esperar(t)
	if not coroutine.isyieldable() then return end
	local fim = relogio() + t
	while relogio() < fim and not M.pulou do task.wait(0.05) end
end

-- the screen: black bars, a dark veil for the cuts, the subtitle and the skip button
local function tela(nome)
	local pg = plr:WaitForChild("PlayerGui")
	local velho = pg:FindFirstChild(nome)
	if velho then velho:Destroy() end
	local g = novo("ScreenGui", { Name = nome, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 35, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	local cima = novo("Frame", { Name = "BarraCima", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0.13, 0), Position = UDim2.new(0, 0, -0.13, 0) }, g)
	local baixo = novo("Frame", { Name = "BarraBaixo", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0.2, 0), Position = UDim2.new(0, 0, 1, 0) }, g)
	tw(cima, 0.5, { Position = UDim2.new(0, 0, 0, 0) })
	tw(baixo, 0.5, { Position = UDim2.new(0, 0, 0.8, 0) })
	local veu = novo("Frame", { Name = "Veu", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2 }, g)
	local legenda = novo("TextLabel", { Name = "Legenda", BackgroundTransparency = 1, Position = UDim2.new(0.08, 0, 0.815, 0), Size = UDim2.new(0.84, 0, 0.17, 0),
		Font = Enum.Font.FredokaOne, TextScaled = true, TextWrapped = true, Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, g)
	novo("UITextSizeConstraint", { MaxTextSize = 30 }, legenda)
	novo("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2 }, legenda)
	local pular = novo("TextButton", { Name = "Pular", Text = "Pular »", Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(40, 30, 60), BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.98, 0, 0.02, 0), Size = UDim2.new(0.13, 0, 0.09, 0), ZIndex = 4 }, g)
	novo("UICorner", { CornerRadius = UDim.new(0.3, 0) }, pular)
	novo("UIStroke", { Color = Color3.fromRGB(255, 215, 120), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pular)
	pular.MouseButton1Click:Connect(function() M.pulou = true end)
	return g, legenda, veu
end

local function escrever(legenda, texto)
	legenda.Text = texto
	legenda.TextTransparency = 1
	tw(legenda, 0.5, { TextTransparency = 0 })
end

-- ------------------------------------------------------------------ the prologue
function M.prologo()
	if M.ativa then return end
	M.ativa = true
	M.pulou = false
	local cam = workspace.CurrentCamera
	local tipoAntes = cam.CameraType
	local g, legenda, veu = tela("Historia")
	local titulo = novo("TextLabel", { Name = "Titulo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 0),
		Size = UDim2.new(0.7, 0, 0.16, 0), Font = Enum.Font.FredokaOne, TextScaled = true, Text = "MAGIC ERA", TextColor3 = Color3.fromRGB(255, 220, 130), TextTransparency = 1, ZIndex = 3 }, g)
	novo("UIStroke", { Color = Color3.fromRGB(40, 20, 0), Thickness = 3 }, titulo)
	cam.CameraType = Enum.CameraType.Scriptable
	for i, c in ipairs(C.PROLOGO) do
		if M.pulou then break end
		M.cenaAtual = c.id
		local dur = duracao(c.id, c.texto) + 0.9
		-- a cut to black, the next place, then light again
		veu.BackgroundTransparency = i == 1 and 0 or veu.BackgroundTransparency
		tw(veu, 0.35, { BackgroundTransparency = 0 })
		esperar(0.35)
		if M.pulou then break end
		local de, para, olha
		if c.jogador then
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local p = hrp and hrp.Position or V(C.SPAWN[1], 5, C.SPAWN[2])
			local atras = hrp and (hrp.CFrame * CF(0, 6, 16)).Position or p + V(0, 6, 16)
			de, para, olha = p + V(0, 70, 50), atras, p + V(0, 2, 0)
		else
			de, para, olha = V(table.unpack(c.de)), V(table.unpack(c.para)), V(table.unpack(c.olha))
			if c.vale then pcall(function() plr:RequestStreamAroundAsync(olha, 3) end) end
		end
		cam.CFrame = CF(de, olha)
		tw(cam, dur, { CFrame = CF(para, olha) }, Enum.EasingStyle.Sine)
		tw(veu, 0.6, { BackgroundTransparency = 1 })
		if i == 1 then
			tw(titulo, 0.8, { TextTransparency = 0 })
			task.delay(3, function() if titulo.Parent then tw(titulo, 1, { TextTransparency = 1 }) end end)
		end
		escrever(legenda, c.texto)
		falar(c.id)
		esperar(dur)
	end
	calar()
	tw(veu, 0.3, { BackgroundTransparency = 0 })
	task.wait(0.3)
	cam.CameraType = tipoAntes == Enum.CameraType.Scriptable and Enum.CameraType.Custom or tipoAntes
	if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
	g:Destroy()
	M.cenaAtual = nil
	M.ativa = false
	M.vistoPrologo = true
end

-- ------------------------------------------------------------------ a chapter's title card
function M.capitulo(chave)
	local def = C.CAPITULOS[chave]
	if not def or M.ativa then return end
	M.ativa = true
	M.pulou = false
	M.cenaAtual = def.id
	local g, legenda, veu = tela("Capitulo")
	veu.BackgroundTransparency = 1
	tw(veu, 0.5, { BackgroundTransparency = 0.45 })
	local cap = novo("TextLabel", { Name = "Numero", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.33, 0),
		Size = UDim2.new(0.5, 0, 0.08, 0), Font = Enum.Font.FredokaOne, TextScaled = true, Text = def.titulo, TextColor3 = Color3.fromRGB(255, 215, 120), ZIndex = 3 }, g)
	local nome = novo("TextLabel", { Name = "Nome", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.48, 0),
		Size = UDim2.new(0.8, 0, 0.15, 0), Font = Enum.Font.FredokaOne, TextScaled = true, Text = def.nome, TextColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, g)
	novo("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 3 }, nome)
	novo("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2 }, cap)
	local esc = novo("UIScale", { Scale = 0.8 }, nome)
	tw(esc, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
	-- the subtitle: what comes after the title in the narration
	local resto = string.match(def.texto, "^[^%.]+%.[^%.]+%.%s*(.*)$") or def.texto
	escrever(legenda, resto)
	falar(def.id)
	esperar(duracao(def.id, def.texto) + 0.6)
	calar()
	for _, o in ipairs({ cap, nome, legenda }) do tw(o, 0.4, { TextTransparency = 1 }) end
	tw(veu, 0.4, { BackgroundTransparency = 1 })
	task.wait(0.4)
	g:Destroy()
	M.cenaAtual = nil
	M.ativa = false
end

return M
