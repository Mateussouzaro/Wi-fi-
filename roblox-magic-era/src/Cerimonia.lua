-- Cerimonia (ModuleScript under the client LocalScript): the first-time grimoire ceremony.
-- A tower of floating grimoires built only on this client, high above the kingdom: the camera
-- descends through the spiral of books, the player asks for a grimoire, the server rolls it
-- (leaves + attribute), one book leaves the spiral and flies to the player, then the reveal card.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local plr = Players.LocalPlayer

local M = {}
local CENTRO = V(0, 900, 0)

local function parte(pai, tam, cor, mat, cf, forma)
	local p = Instance.new("Part")
	p.Size = tam
	p.Color = cor
	p.Material = mat
	if forma then p.Shape = forma end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = cf
	p.Parent = pai
	return p
end

local function livro(pai, cor, folhas, corFolha)
	local capa = parte(pai, V(1.6, 2.1, 0.45), cor, Enum.Material.Fabric, CF())
	local pag = parte(pai, V(1.4, 1.95, 0.36), Color3.fromRGB(245, 235, 210), Enum.Material.SmoothPlastic, CF())
	local itens = { { capa, CF() }, { pag, CF(0.08, 0, 0) } }
	for i = 1, folhas or 0 do
		local a = (i - 1) / folhas * math.pi * 2
		local f = parte(pai, V(0.06, 0.45, 0.22), corFolha, Enum.Material.Neon, CF())
		table.insert(itens, { f, CF(-0.25, math.cos(a) * 0.26, math.sin(a) * 0.26) * ANG(-a, 0, 0) })
	end
	return { capa = capa, itens = itens }
end
local function posicionar(l, cf)
	for _, it in ipairs(l.itens) do it[1].CFrame = cf * it[2] end
end

-- builds the tower; returns the folder and the list of orbiting books
local function torre()
	local f = Instance.new("Folder")
	f.Name = "TorreDoGrimorio"
	parte(f, V(2, 90, 90), Color3.fromRGB(70, 66, 80), Enum.Material.Marble, CF(CENTRO - V(0, 1, 0)) * ANG(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	local runa = parte(f, V(0.3, 30, 30), Color3.fromRGB(255, 210, 120), Enum.Material.Neon, CF(CENTRO + V(0, 0.2, 0)) * ANG(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	runa.Transparency = 0.7
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		local p = CENTRO + V(math.cos(a) * 44, 40, math.sin(a) * 44)
		parte(f, V(12, 84, 3), Color3.fromRGB(55, 50, 65), Enum.Material.Slate, CF(p, CENTRO + V(0, 40, 0)))
		if i % 2 == 0 then
			local col = parte(f, V(3, 84, 3), Color3.fromRGB(90, 85, 100), Enum.Material.Marble, CF(CENTRO + V(math.cos(a) * 41, 40, math.sin(a) * 41)))
			local tocha = parte(f, V(1, 1, 1), Color3.fromRGB(255, 170, 70), Enum.Material.Neon, col.CFrame * CF(0, -26, 0) + (CENTRO - col.Position) * V(1, 0, 1).Unit * 2, Enum.PartType.Ball)
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 170, 90)
			l.Range = 18
			l.Brightness = 1.6
			l.Parent = tocha
		end
	end
	local luz = parte(f, V(80, 6, 6), Color3.fromRGB(255, 230, 170), Enum.Material.Neon, CF(CENTRO + V(0, 40, 0)) * ANG(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	luz.Transparency = 0.75
	local brilho = Instance.new("PointLight")
	brilho.Color = Color3.fromRGB(255, 220, 160)
	brilho.Range = 60
	brilho.Brightness = 1.2
	brilho.Parent = luz
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 150))
	e.LightEmission = 1
	e.Rate = 30
	e.Lifetime = NumberRange.new(2, 4)
	e.Speed = NumberRange.new(2, 6)
	e.Size = NumberSequence.new(0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = luz
	local livros = {}
	for i = 1, 48 do
		local atr = C.ATRIBUTOS[(i - 1) % #C.ATRIBUTOS + 1]
		local l = livro(f, atr.cor:Lerp(Color3.fromRGB(40, 25, 20), 0.55), 0, nil)
		table.insert(livros, { l = l, raio = 10 + (i % 4) * 5, alt = 6 + i * 1.4, fase = i * 0.7, vel = 0.25 + (i % 5) * 0.04 })
	end
	f.Parent = workspace
	return f, livros, luz
end

-- the reveal card
local function cartao(gui, res, aoFim)
	local atr = C.atributo(res.atributo)
	local folha = C.FOLHAS[res.folhas]
	local fundo = Instance.new("Frame")
	fundo.Name = "Revelacao"
	fundo.Size = UDim2.new(0.62, 0, 0.86, 0)
	fundo.Position = UDim2.new(0.5, 0, 0.5, 0)
	fundo.AnchorPoint = Vector2.new(0.5, 0.5)
	fundo.BackgroundColor3 = Color3.fromRGB(20, 14, 28)
	fundo.BackgroundTransparency = 0.08
	fundo.Parent = gui
	local uic = Instance.new("UICorner")
	uic.CornerRadius = UDim.new(0, 14)
	uic.Parent = fundo
	local borda = Instance.new("UIStroke")
	borda.Color = folha.cor
	borda.Thickness = 3
	borda.Parent = fundo
	local function txt(t, y, h, cor, fonte, x, w)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.new(x or 0.04, 0, y, 0)
		l.Size = UDim2.new(w or 0.92, 0, h, 0)
		l.Text = t
		l.TextScaled = true
		l.TextWrapped = true
		l.Font = fonte or Enum.Font.GothamBold
		l.TextColor3 = cor
		l.Parent = fundo
		return l
	end
	txt("GRIMÓRIO DE " .. string.upper(folha.nome), 0.03, 0.09, folha.cor, Enum.Font.Fantasy)
	txt(folha.raridade .. "  •  mana ×" .. folha.mana .. "  •  dano ×" .. folha.dano, 0.12, 0.055, Color3.fromRGB(220, 210, 230), Enum.Font.Gotham)
	-- the leaves of the emblem
	local emb = Instance.new("Frame")
	emb.BackgroundTransparency = 1
	emb.Size = UDim2.new(0.16, 0, 0.22, 0)
	emb.Position = UDim2.new(0.06, 0, 0.2, 0)
	emb.Parent = fundo
	local asp = Instance.new("UIAspectRatioConstraint")
	asp.Parent = emb
	for i = 1, res.folhas do
		local a = (i - 1) / res.folhas * 360
		local fl = Instance.new("Frame")
		fl.Size = UDim2.new(0.24, 0, 0.42, 0)
		fl.AnchorPoint = Vector2.new(0.5, 1)
		fl.Position = UDim2.new(0.5 + math.sin(math.rad(a)) * 0.02, 0, 0.5 - math.cos(math.rad(a)) * 0.02, 0)
		fl.Rotation = a
		fl.BackgroundColor3 = folha.cor
		fl.Parent = emb
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(1, 0)
		cc.Parent = fl
	end
	-- the grimoire picture of the visual pack
	local A = require(game:GetService("ReplicatedStorage"):WaitForChild("AssetIds"))
	local livro0 = Instance.new("ImageLabel")
	livro0.Name = "Livro"
	livro0.BackgroundTransparency = 1
	livro0.Image = A.grimorio or ""
	livro0.ScaleType = Enum.ScaleType.Fit
	livro0.Position = UDim2.new(0.74, 0, 0.17, 0)
	livro0.Size = UDim2.new(0.24, 0, 0.26, 0)
	livro0.Parent = fundo
	txt(atr.nome, 0.2, 0.13, atr.cor, Enum.Font.Fantasy, 0.25, 0.5)
	txt("Atributo " .. atr.raridade .. " — " .. atr.desc, 0.33, 0.08, Color3.fromRGB(230, 225, 240), Enum.Font.Gotham, 0.25, 0.48)
	for i, m in ipairs(atr.magias) do
		local nv = C.SLOT_NIVEL[i]
		local cor = i == 4 and Color3.fromRGB(255, 200, 90) or Color3.fromRGB(240, 235, 250)
		local linha = C.SLOT_NOME[i] .. ": " .. m.nome .. (nv > 1 and ("  (nível " .. nv .. ")") or "")
		txt(linha, 0.45 + (i - 1) * 0.085, 0.07, cor, Enum.Font.GothamMedium, 0.08, 0.84)
	end
	local b = Instance.new("TextButton")
	b.Name = "Comecar"
	b.Size = UDim2.new(0.5, 0, 0.11, 0)
	b.Position = UDim2.new(0.25, 0, 0.84, 0)
	b.BackgroundColor3 = folha.cor:Lerp(Color3.fromRGB(80, 50, 20), 0.35)
	b.Text = "COMEÇAR A JORNADA"
	b.TextScaled = true
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Parent = fundo
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 10)
	bc.Parent = b
	b.MouseButton1Click:Connect(aoFim)
	return fundo
end

-- runs the ceremony; `pedir()` asks the server and returns { folhas, atributo }; `aoFim(res)` at the end
function M.rodar(pedir, aoFim)
	local cam = workspace.CurrentCamera
	local f, livros, luz = torre()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Cerimonia"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 40
	gui.Parent = plr:WaitForChild("PlayerGui")
	local velocidade = 1
	local escolhido = nil
	local t0 = os.clock()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CF(CENTRO + V(30, 90, 30), CENTRO + V(0, 30, 0))
	local con = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		for _, b in ipairs(livros) do
			if b ~= escolhido then
				local a = b.fase + t * b.vel * velocidade
				local p = CENTRO + V(math.cos(a) * b.raio, b.alt + math.sin(t * 1.5 + b.fase) * 0.8, math.sin(a) * b.raio)
				posicionar(b.l, CF(p, CENTRO + V(0, b.alt, 0)) * ANG(0, math.rad(90), math.sin(t + b.fase) * 0.3))
			end
		end
	end)
	TweenService:Create(cam, TweenInfo.new(5, Enum.EasingStyle.Sine), { CFrame = CF(CENTRO + V(0, 14, 34), CENTRO + V(0, 22, 0)) }):Play()
	local function label(texto, y, h, cor, fonte)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(0.8, 0, h, 0)
		l.Position = UDim2.new(0.1, 0, y, 0)
		l.Text = texto
		l.TextScaled = true
		l.TextWrapped = true
		l.Font = fonte
		l.TextColor3 = cor
		l.TextStrokeTransparency = 0.3
		l.Parent = gui
		return l
	end
	local titulo = label("A TORRE DO GRIMÓRIO", 0.06, 0.1, Color3.fromRGB(255, 220, 140), Enum.Font.Fantasy)
	local texto = label("No reino de Aurélia, todo jovem recebe um grimório que revela sua magia. Os livros escolhem seu dono...", 0.17, 0.1, Color3.fromRGB(235, 230, 245), Enum.Font.GothamMedium)
	local botao = Instance.new("TextButton")
	botao.Name = "Receber"
	botao.Size = UDim2.new(0.36, 0, 0.13, 0)
	botao.Position = UDim2.new(0.32, 0, 0.8, 0)
	botao.BackgroundColor3 = Color3.fromRGB(170, 110, 40)
	botao.Text = "RECEBER MEU GRIMÓRIO"
	botao.TextScaled = true
	botao.Font = Enum.Font.GothamBlack
	botao.TextColor3 = Color3.fromRGB(255, 255, 255)
	botao.Parent = gui
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 12)
	bc.Parent = botao
	local pedindo = false
	local function fim(res)
		con:Disconnect()
		f:Destroy()
		gui:Destroy()
		cam.CameraType = Enum.CameraType.Custom
		aoFim(res)
	end
	botao.MouseButton1Click:Connect(function()
		if pedindo then return end
		pedindo = true
		botao.Text = "Os livros estão escolhendo..."
		velocidade = 5
		TweenService:Create(luz, TweenInfo.new(1.2), { Transparency = 0.3, Size = V(80, 12, 12) }):Play()
		local ok, res = pcall(pedir)
		if not ok or type(res) ~= "table" or not res.atributo then
			velocidade = 1
			pedindo = false
			botao.Text = "Tentar de novo"
			texto.Text = "A magia falhou por um instante. Tente de novo."
			return
		end
		task.wait(1.4)
		-- one book leaves the spiral and comes to the player
		local atr = C.atributo(res.atributo)
		local folha = C.FOLHAS[res.folhas]
		escolhido = livros[math.random(1, #livros)]
		for _, it in ipairs(escolhido.l.itens) do it[1]:Destroy() end
		local novo = livro(f, atr.cor:Lerp(Color3.fromRGB(40, 25, 20), 0.45), res.folhas, folha.cor)
		local l = Instance.new("PointLight")
		l.Color = atr.cor
		l.Range = 20
		l.Brightness = 3
		l.Parent = novo.capa
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(atr.cor, atr.cor2)
		e.LightEmission = 1
		e.Rate = 60
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Speed = NumberRange.new(3, 8)
		e.Size = NumberSequence.new(0.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = novo.capa
		local alvo = cam.CFrame * CF(0, -0.4, -6)
		local inicio = CENTRO + V(0, 30, 0)
		local passos = 40
		for k = 1, passos do
			local s = k / passos
			local p = inicio:Lerp(alvo.Position, s) + V(0, math.sin(s * math.pi) * 6, 0)
			posicionar(novo, CF(p, cam.CFrame.Position) * ANG(0, math.rad(-90) + s * math.pi * 4, 0))
			task.wait(0.03)
		end
		posicionar(novo, CF(alvo.Position, cam.CFrame.Position) * ANG(0, math.rad(-90), 0))
		velocidade = 0.6
		titulo.Text = ""
		texto.Text = ""
		botao.Visible = false
		local flash = Instance.new("Frame")
		flash.Size = UDim2.new(1, 0, 1, 0)
		flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		flash.Parent = gui
		TweenService:Create(flash, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		task.delay(0.9, function() flash:Destroy() end)
		cartao(gui, res, function() fim(res) end)
	end)
end

return M
