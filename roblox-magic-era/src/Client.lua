-- MAGIC ERA — Cavaleiros do Grimório: client (StarterPlayerScripts).
-- Loading screen → main menu (the camera circles the town) → the grimoire ceremony the first time →
-- the HUD. Wires the screens (Interface), the effects (Efeitos), the movement (Movimento) and the
-- controls: touch buttons on phones; on PC mouse 1 attacks, Q E R F (or 1-4) cast, Shift runs,
-- Ctrl dodges, X blocks, G flies, T switches stance, M map, I inventory, K grimoire.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local plr = Players.LocalPlayer
-- gameplay timers follow the server clock (cooldowns match the server, tests can drive it)
local function relogio() return workspace:GetServerTimeNow() end

-- ------------------------------------------------------------------ loading screen
local carregando = Instance.new("ScreenGui")
carregando.Name = "Carregando"
carregando.IgnoreGuiInset = true
carregando.ResetOnSpawn = false
carregando.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
carregando.DisplayOrder = 50
carregando.Parent = plr:WaitForChild("PlayerGui")
local bg = Instance.new("Frame")
bg.Size = UDim2.new(1, 0, 1, 0)
bg.BackgroundColor3 = Color3.fromRGB(14, 10, 22)
bg.BorderSizePixel = 0
bg.Parent = carregando
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new(Color3.fromRGB(40, 20, 60), Color3.fromRGB(8, 6, 14))
grad.Rotation = 90
grad.Parent = bg
local function rotulo(text, size, pos, col, font)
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
-- the visual pack: a scenery picture behind, the logo on top
local IMG = require(RS:WaitForChild("AssetIds"))
do
	local cenarios = { IMG.cenario_vila, IMG.cenario_castelo, IMG.cenario_floresta, IMG.cenario_gelo, IMG.cenario_vulcao }
	local fundoImg = Instance.new("ImageLabel")
	fundoImg.Name = "Cenario"
	fundoImg.Size = UDim2.new(1, 0, 1, 0)
	fundoImg.BackgroundTransparency = 1
	fundoImg.ScaleType = Enum.ScaleType.Crop
	fundoImg.Image = cenarios[math.random(1, #cenarios)] or ""
	fundoImg.ImageTransparency = 0.35
	fundoImg.Parent = bg
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.AnchorPoint = Vector2.new(0.5, 0)
	logo.Position = UDim2.new(0.5, 0, 0.12, 0)
	logo.Size = UDim2.new(0.62, 0, 0.42, 0)
	logo.BackgroundTransparency = 1
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Image = IMG.logo or ""
	logo.Parent = bg
	local asp = Instance.new("UIAspectRatioConstraint")
	asp.AspectRatio = 665 / 265
	asp.Parent = logo
	local cl = Instance.new("UICorner")
	cl.CornerRadius = UDim.new(0, 14)
	cl.Parent = logo
end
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
local status = rotulo("Erguendo o reino...", UDim2.new(0.5, 0, 0.05, 0), UDim2.new(0.25, 0, 0.66, 0), Color3.fromRGB(230, 230, 240), Enum.Font.GothamBold)
local frases = { "Erguendo o reino...", "Plantando a floresta...", "Enchendo o rio...", "Acendendo as tochas da vila...", "Abrindo os grimórios..." }
local function progresso()
	local f = workspace:GetAttribute("MundoProgresso") or 0
	fill.Size = UDim2.new(math.clamp(f, 0, 1), 0, 1, 0)
	status.Text = frases[(math.floor(f * 10) % #frases) + 1] .. "  " .. math.floor(f * 100) .. "%"
end
progresso()
workspace:GetAttributeChangedSignal("MundoProgresso"):Connect(progresso)
-- if the server reports a problem it shows here (so a screenshot tells what failed)
local erroL = rotulo("", UDim2.new(0.9, 0, 0.2, 0), UDim2.new(0.05, 0, 0.75, 0), Color3.fromRGB(255, 130, 120), Enum.Font.Code)
erroL.TextScaled = false
erroL.TextSize = 13
erroL.TextWrapped = true
erroL.TextYAlignment = Enum.TextYAlignment.Top
local function mostrarErro()
	local e = workspace:GetAttribute("MundoErro")
	if e then erroL.Text = "Aviso técnico (mande um print):\n" .. tostring(e) end
end
mostrarErro()
workspace:GetAttributeChangedSignal("MundoErro"):Connect(mostrarErro)
-- errors of this phone's scripts show too (while the loading screen is up)
local errosCliente = {}
pcall(function()
	game:GetService("ScriptContext").Error:Connect(function(msg)
		if #errosCliente < 4 then
			table.insert(errosCliente, string.sub(tostring(msg), 1, 180))
			erroL.Text = "Aviso técnico do celular (mande um print):\n" .. table.concat(errosCliente, "\n")
		end
	end)
end)
task.delay(60, function()
	if not workspace:GetAttribute("MundoPronto") and erroL.Text == "" then
		erroL.Text = "O servidor está demorando para montar o reino (" .. math.floor((workspace:GetAttribute("MundoProgresso") or 0) * 100) .. "%). Se não mudar, saia e entre de novo e mande um print."
	end
end)
local function esconderCarregando()
	status.Text = "Bem-vindo, cavaleiro!"
	TweenService:Create(bg, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play()
	for _, d in ipairs(bg:GetDescendants()) do
		if d:IsA("TextLabel") then TweenService:Create(d, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end
		if d:IsA("Frame") then TweenService:Create(d, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play() end
	end
	task.delay(1.1, function() carregando.Enabled = false end)
end

-- ------------------------------------------------------------------ the game
local C = require(RS:WaitForChild("Config"))
local R = RS:WaitForChild("Remotes")
local Efeitos = require(script:WaitForChild("Efeitos"))
local Movimento = require(script:WaitForChild("Movimento"))
local Interface = require(script:WaitForChild("Interface"))
local Cerimonia = require(script:WaitForChild("Cerimonia"))
local Guia = require(script:WaitForChild("Guia"))
local Historia = require(script:WaitForChild("Historia"))
local Finalizacoes = require(script:WaitForChild("Finalizacoes"))
local Musica = require(script:WaitForChild("Musica"))
local verCapitulo, cerimoniaAtivaFn -- the story's chapter cards (defined below, used by the state updates)

local Cliente = {}
local function enviar(nome, ...) R.Acao:FireServer(nome, ...) end
local function aviso(txt, cor) Interface.toast(txt, cor) end

local function partes()
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return end
	return ch, hrp, hum
end

local paramsMira = RaycastParams.new()
paramsMira.FilterType = Enum.RaycastFilterType.Exclude
-- where the player aims: the mouse on PC; on phones the closest enemy in front of the camera
-- the locked target (🎯): attacks and spells go to it while it lives and stays near
local travado = nil
local marcaTrava = nil
local function soltarTrava()
	travado = nil
	if marcaTrava then marcaTrava:Destroy() marcaTrava = nil end
end
local function travadoValido()
	if not travado or not travado.Parent then return nil end
	local r = travado:FindFirstChild("HumanoidRootPart")
	local h = travado:FindFirstChildOfClass("Humanoid")
	local _, hrp = partes()
	if not r or not h or h.Health <= 0 or not hrp or (r.Position - hrp.Position).Magnitude > 150 then return nil end
	return r
end
function Cliente.mira(alcance)
	local ch, hrp = partes()
	if not ch then return nil end
	local rT = travadoValido()
	if rT then return rT.Position end
	local cam = workspace.CurrentCamera
	if UIS.MouseEnabled and not UIS.TouchEnabled then
		local mp = UIS:GetMouseLocation()
		local raio = cam:ViewportPointToRay(mp.X, mp.Y)
		local excluir = { ch }
		local ef = workspace:FindFirstChild("EfeitosLocais")
		if ef then table.insert(excluir, ef) end
		paramsMira.FilterDescendantsInstances = excluir
		local hit = workspace:Raycast(raio.Origin, raio.Direction * 600, paramsMira)
		if hit then return hit.Position end
		return raio.Origin + raio.Direction * alcance
	end
	local olhar = cam.CFrame.LookVector
	local olharH = Vector3.new(olhar.X, 0, olhar.Z)
	olharH = olharH.Magnitude > 0.01 and olharH.Unit or hrp.CFrame.LookVector
	if Interface.config.mira then
		local melhor, nota = nil, math.huge
		local pasta = workspace:FindFirstChild("Inimigos")
		for _, m in ipairs(pasta and pasta:GetChildren() or {}) do
			local r = m:FindFirstChild("HumanoidRootPart")
			local h = m:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then
				local d = r.Position - hrp.Position
				local dist = d.Magnitude
				local dh = Vector3.new(d.X, 0, d.Z)
				local frente = dh.Magnitude > 0.1 and dh.Unit:Dot(olharH) or 1
				if dist <= alcance + 12 and (frente > 0.3 or dist < 18) then
					local n = dist * (2 - frente)
					if n < nota then melhor, nota = r.Position, n end
				end
			end
		end
		if melhor then return melhor end
	end
	return hrp.Position + olharH * math.min(alcance, 60)
end

local function virarPara(alvo)
	local ch, hrp = partes()
	if not ch or Movimento.voando or not alvo then return end
	local d = Vector3.new(alvo.X - hrp.Position.X, 0, alvo.Z - hrp.Position.Z)
	if d.Magnitude > 0.5 then hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + d) end
end

function Cliente.lancar(slot)
	local E = Interface.E
	if not E or not E.atributo or not partes() then return end
	local atr = Interface.atributoAtivo()
	local m = atr and atr.magias[slot]
	if not m then return end
	if E.nivel < C.SLOT_NIVEL[slot] then aviso("Desbloqueia no nível " .. C.SLOT_NIVEL[slot], Interface.COR.suave) return end
	local chave = atr.id .. slot
	if (Interface.cds[chave] or 0) > relogio() then return end
	if (plr:GetAttribute("Mana") or 0) < m.mana then aviso("Mana insuficiente", Interface.COR.mana) return end
	local alvo = Cliente.mira(m.alcance or m.comprimento or m.distancia or 40)
	virarPara(alvo)
	local ch = plr.Character
	Efeitos.animar(ch, slot == 4 and "cheer" or (m.tipo == "investida" and "lunge" or "point"), 1.7)
	Efeitos.abrirGrimorio(ch, slot == 4 and 1.2 or 0.6)
	Interface.cds[chave] = relogio() + m.cd
	enviar("magia", slot, alvo)
end

local comboLocal, ultimoAtaque = 0, 0
function Cliente.atacar()
	local E = Interface.E
	if not E or not E.atributo or not partes() then return end
	local agora0 = relogio()
	if agora0 - ultimoAtaque < C.COMBATE.comboIntervalo then return end
	if agora0 - ultimoAtaque > C.COMBATE.comboReset then comboLocal = 0 end
	ultimoAtaque = agora0
	comboLocal = comboLocal % 3 + 1
	local alvo = Cliente.mira(C.COMBATE.comboAlcance + 6)
	virarPara(alvo)
	Efeitos.animar(plr.Character, comboLocal == 3 and "lunge" or "slash", 1.6)
	local _, hrp = partes()
	enviar("ataque", hrp.CFrame.LookVector)
end

function Cliente.bloquear(on) enviar("bloqueio", on) end
local pesadoPronto = 0
function Cliente.pesado()
	local E = Interface.E
	if not E or not E.atributo or not partes() then return end
	if relogio() < pesadoPronto then return end
	pesadoPronto = relogio() + C.COMBATE.pesadoCd
	local alvo = Cliente.mira(C.COMBATE.pesadoAlcance + 8)
	virarPara(alvo)
	Efeitos.animar(plr.Character, "lunge", 0.9)
	local _, hrp = partes()
	enviar("pesado", hrp.CFrame.LookVector)
end
function Cliente.travar()
	if travado then
		soltarTrava()
		aviso("Alvo solto", Interface.COR.suave)
		return
	end
	local _, hrp = partes()
	local pasta = workspace:FindFirstChild("Inimigos")
	if not hrp or not pasta then return end
	local cam = workspace.CurrentCamera
	local olhar = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	olhar = olhar.Magnitude > 0.01 and olhar.Unit or hrp.CFrame.LookVector
	local melhor, nota = nil, math.huge
	for _, m in ipairs(pasta:GetChildren()) do
		local r = m:FindFirstChild("HumanoidRootPart")
		local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then
			local d = r.Position - hrp.Position
			local dist = d.Magnitude
			local dh = Vector3.new(d.X, 0, d.Z)
			local frente = dh.Magnitude > 0.1 and dh.Unit:Dot(olhar) or 1
			if dist < 90 then
				local n0 = dist * (2 - frente)
				if n0 < nota then melhor, nota = m, n0 end
			end
		end
	end
	if not melhor then aviso("Nenhum inimigo por perto", Interface.COR.suave) return end
	travado = melhor
	local g = Instance.new("BillboardGui")
	g.Name = "MarcaAlvo"
	g.Size = UDim2.new(0, 34, 0, 34)
	g.AlwaysOnTop = true
	g.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
	g.Adornee = melhor:FindFirstChild("HumanoidRootPart")
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 0)
	t.Text = "🎯"
	t.TextScaled = true
	t.Parent = g
	g.Parent = melhor
	marcaTrava = g
	aviso("Alvo travado: " .. melhor.Name, Color3.fromRGB(255, 120, 120))
end
function Cliente.travado() return travadoValido() ~= nil end
function Cliente.pesadoPronto() return math.max(0, pesadoPronto - relogio()) end
function Cliente.esquivar() Movimento.esquivar() end
function Cliente.correr(on) Movimento.correr(on) end
function Cliente.voar(on) Movimento.voar(on) end

-- ------------------------------------------------------------------ obelisk runes (per player)
local function pintarObeliscos()
	local E = Interface.E
	local cen = workspace:FindFirstChild("Cenario")
	if not E or not cen then return end
	for _, m in ipairs(cen:GetChildren()) do
		local id = m:GetAttribute("Obelisco")
		if id then
			local ativo = E.obeliscos and E.obeliscos[id] == true
			for _, p in ipairs(m:GetChildren()) do
				if p.Name == "Runa" or p.Name == "Anel" then p.Color = ativo and Color3.fromRGB(110, 225, 255) or Color3.fromRGB(90, 90, 110) end
			end
		end
	end
end

-- ------------------------------------------------------------------ start
Efeitos.iniciar()
Finalizacoes.iniciar(Efeitos)
Musica.menu = true
Musica.iniciar({ abafar = function() return Historia.ativa end })
Efeitos.aoInvestida = function(dir, dist) Movimento.investida(dir, dist) end
Efeitos.aoObelisco = function() task.delay(0.5, pintarObeliscos) end
local ctx = {
	enviar = enviar, lancar = Cliente.lancar, atacar = Cliente.atacar, esquivar = Cliente.esquivar,
	bloquear = Cliente.bloquear, correr = Cliente.correr, voar = Cliente.voar,
	pesado = function() Cliente.pesado() end, travar = function() Cliente.travar() end,
	travado = function() return Cliente.travado() end, pesadoPronto = function() return Cliente.pesadoPronto() end,
	efeitos = Efeitos, movimento = Movimento, guia = Guia,
	clique = function()
		local _, hrp = partes()
		if hrp and Interface.config.sons then Efeitos.som("rbxasset://sounds/button.wav", hrp.Position, 0.35, 1) end
	end,
	finalizar = function() enviar("finalizar") end,
	musica = Musica,
	aoSons = function(v) Historia.sons = v end,
}
Interface.iniciar(ctx)
Movimento.iniciar({
	nivel = function() return Interface.E and Interface.E.nivel or 1 end,
	nivelVoo = function() return Interface.E and Interface.E.nivelVoo or C.MOVIMENTO.vooNivel end,
	atributo = function() return Interface.E and Interface.E.atributo end,
	efeitos = Efeitos, enviar = enviar, aviso = function(t) aviso(t, Interface.COR.suave) end,
})

R.Estado.OnClientEvent:Connect(function(E)
	Interface.estado(E)
	pintarObeliscos()
	if verCapitulo then task.spawn(verCapitulo) end
end)
R.Aviso.OnClientEvent:Connect(function(txt, cor) aviso(txt, cor) end)
R.Efeito.OnClientEvent:Connect(function(nome, d) Efeitos.tocar(nome, d) end)
local garantirGrimorio, iniciarCerimonia -- (defined below, with the menu)
ctx.trocarGrimorio = function(modo) task.spawn(iniciarCerimonia, modo) end
R.Abrir.OnClientEvent:Connect(function(nome, d)
	if nome == "cerimonia" then
		task.spawn(iniciarCerimonia)
	elseif Interface.E and Interface.E.atributo then
		Interface.abrir(nome, d, true)
	else
		aviso("Primeiro receba seu grimório no Templo do Grimório: siga a seta dourada!", Interface.COR.ouro)
	end
end)

-- keyboard and mouse (PC)
local TECLAS = { [Enum.KeyCode.Q] = 1, [Enum.KeyCode.E] = 2, [Enum.KeyCode.R] = 3, [Enum.KeyCode.F] = 4, [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
local jogando = false
UIS.InputBegan:Connect(function(input, gp)
	if gp or not jogando then return end
	local k = input.KeyCode
	if input.UserInputType == Enum.UserInputType.MouseButton1 then Cliente.atacar()
	elseif TECLAS[k] then Cliente.lancar(TECLAS[k])
	elseif k == Enum.KeyCode.LeftShift then Cliente.correr(true) Interface.atualizarToggles()
	elseif k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.C then Cliente.esquivar()
	elseif k == Enum.KeyCode.X then Cliente.bloquear(true)
	elseif k == Enum.KeyCode.Z then Cliente.pesado()
	elseif k == Enum.KeyCode.V then enviar("finalizar")
	elseif k == Enum.KeyCode.L then Cliente.travar()
	elseif k == Enum.KeyCode.G then Cliente.voar(not Movimento.voando) Interface.atualizarToggles()
	elseif k == Enum.KeyCode.T then enviar("postura")
	elseif k == Enum.KeyCode.M then Interface.abrir("mapa")
	elseif k == Enum.KeyCode.I then Interface.abrir("inventario")
	elseif k == Enum.KeyCode.K then Interface.abrir("grimorio")
	end
end)
UIS.InputEnded:Connect(function(input)
	if not jogando then return end
	if input.KeyCode == Enum.KeyCode.LeftShift then Cliente.correr(false) Interface.atualizarToggles() end
	if input.KeyCode == Enum.KeyCode.X then Cliente.bloquear(false) end
end)

-- the HUD values move all the time (life, mana, cooldowns)
local acum = 0
RunService.Heartbeat:Connect(function(dt)
	acum = acum + dt
	if acum < 0.1 then return end
	acum = 0
	if jogando then
		Interface.tick()
		if travado and not travadoValido() then soltarTrava() end
	end
end)
task.spawn(function()
	while true do
		task.wait(3)
		pintarObeliscos()
		if jogando then pcall(Interface.evitarPulo) end
	end
end)

-- ------------------------------------------------------------------ menu → ceremony → play
local function esperarMundo()
	while not workspace:GetAttribute("MundoPronto") do workspace:GetAttributeChangedSignal("MundoPronto"):Wait() end
	while not plr:GetAttribute("Pronto") do plr:GetAttributeChangedSignal("Pronto"):Wait() end
	enviar("estado")
	local t = relogio()
	while not Interface.E and relogio() - t < 10 do task.wait(0.1) end
end

local orbita = nil
local function orbitar(on)
	local cam = workspace.CurrentCamera
	if on then
		cam.CameraType = Enum.CameraType.Scriptable
		-- around the Knights' Plaza and its temple
		local centro = (workspace:GetAttribute("TemploPos") or Vector3.new(C.TEMPLO[1], 0, C.TEMPLO[2])) + Vector3.new(0, 18, 0)
		local t0 = relogio()
		orbita = RunService.RenderStepped:Connect(function()
			local a = (relogio() - t0) * 0.05
			cam.CFrame = CFrame.lookAt(centro + Vector3.new(math.cos(a) * 85, 40, math.sin(a) * 85), centro)
		end)
	else
		if orbita then orbita:Disconnect() orbita = nil end
		cam.CameraType = Enum.CameraType.Custom
		local _, _, hum = partes()
		if hum then cam.CameraSubject = hum end
	end
end

-- the grimoire from the server even without the ceremony (if the ceremony ever fails)
function garantirGrimorio()
	if Interface.E and Interface.E.atributo then return true end
	local ok, res = pcall(function() return R.Grimorio:InvokeServer() end)
	if ok and type(res) == "table" and res.atributo and C.atributo(res.atributo) then
		aviso("Você recebeu um grimório de " .. C.FOLHAS[res.folhas].nome .. ": " .. C.atributo(res.atributo).nome .. "!", C.atributo(res.atributo).cor)
		local t = relogio()
		while not (Interface.E and Interface.E.atributo) and relogio() - t < 5 do task.wait(0.1) end
		return true
	end
	aviso("Não foi possível receber o grimório agora. Saia e entre de novo.", Interface.COR.vermelho)
	return false
end

-- ------------------------------------------------------------------ story mode
-- a chapter card when the knight's chapter changes (and once on coming back to the game)
local capituloVisto = nil
function verCapitulo()
	local E = Interface.E
	if not jogando or not E or not E.atributo or not E.missao or Historia.ativa or cerimoniaAtivaFn() then return end
	local cap = E.missao.cacada and "Caçada" or E.missao.capitulo
	if cap == capituloVisto then return end
	capituloVisto = cap
	if not C.CAPITULOS[cap] then return end
	Historia.capitulo(cap)
end
ctx.historia = function(qual)
	task.spawn(function()
		if qual == "prologo" then
			Interface.mostrarHUD(false)
			Historia.prologo()
			Interface.mostrarHUD(true)
		else
			local E = Interface.E
			local cap = E and E.missao and (E.missao.cacada and "Caçada" or E.missao.capitulo)
			if cap then Historia.capitulo(cap) end
		end
	end)
end

-- FINALIZAR: the button shows while a stunned enemy is within reach
task.spawn(function()
	local alcance = C.FINALIZACAO.alcance
	while true do
		local nome = nil
		local _, hrp = partes()
		local pasta = workspace:FindFirstChild("Inimigos")
		if hrp and pasta and jogando then
			for _, m in ipairs(pasta:GetChildren()) do
				local r = m:GetAttribute("Finalizavel") and m:FindFirstChild("HumanoidRootPart")
				if r and (r.Position - hrp.Position).Magnitude <= alcance then
					local F = C.FINALIZACOES[m:GetAttribute("Tipo") or ""]
					nome = F and F.nome or "Finalização"
					break
				end
			end
		end
		Interface.mostrarFinalizar(nome)
		task.wait(0.12)
	end
end)

local guiaIniciado = false
local function comecar()
	jogando = true
	Interface.mostrarHUD(true)
	if not guiaIniciado then
		guiaIniciado = true
		Guia.iniciar({ estado = function() return Interface.E end, rotulo = Interface.guiaTexto })
	end
	local E = Interface.E
	if E and not E.atributo then
		aviso("📖 Siga a seta dourada até o Templo do Grimório para receber seu grimório!", Interface.COR.ouro)
	elseif E then
		aviso("📜 " .. E.missao.nome .. " — siga a seta dourada", Interface.COR.ouro)
	end
	-- crossing between the two maps: the land's name in big letters
	if not Cliente.regiaoLigada then
		Cliente.regiaoLigada = true
		task.spawn(function()
			local atual = nil
			while true do
				local _, hrp = partes()
				if hrp then
					local r = C.regiao(hrp.Position.X, hrp.Position.Z)
					if atual and r ~= atual then
						if r == "vale" then
							Interface.regiao("Vale do Crânio", "Terras do Crânio Ancestral · nível " .. C.VALE.nivel .. "+", Color3.fromRGB(220, 170, 255))
						else
							Interface.regiao("Reino de Aurélia", "A Praça dos Cavaleiros fica a oeste", Interface.COR.ouro)
						end
					end
					atual = r
				end
				task.wait(0.5)
			end
		end)
	end
end

-- the ceremony starts at the temple's pedestal (or right away if the temple is missing)
-- modo (a knight who already has one, at the temple): "moedas" or "troca" — the server changes the
-- grimoire first, then the same ceremony shows the new one
local cerimoniaAtiva = false
function cerimoniaAtivaFn() return cerimoniaAtiva end
function iniciarCerimonia(modo)
	if cerimoniaAtiva then return end
	if not modo and Interface.E and Interface.E.atributo then return end
	local pronto = nil
	if modo then
		cerimoniaAtiva = true
		local okI, res = pcall(function() return R.Grimorio:InvokeServer(modo) end)
		cerimoniaAtiva = false
		if not okI or not res or res.erro then
			aviso(okI and res and res.erro or "Não foi possível trocar agora. Tente de novo.", Interface.COR.vermelho)
			return
		end
		pronto = res
	end
	cerimoniaAtiva = true
	Interface.fechar()
	Interface.mostrarHUD(false)
	local ok, err = pcall(Cerimonia.rodar, function() return pronto or R.Grimorio:InvokeServer() end, function(res)
		cerimoniaAtiva = false
		task.delay(1.5, function() if verCapitulo then task.spawn(verCapitulo) end end)
		aviso((modo and "Seu novo grimório: " or "Você recebeu um grimório de ") .. C.FOLHAS[res.folhas].nome .. ": " .. C.atributo(res.atributo).nome .. "!", C.atributo(res.atributo).cor)
		Interface.mostrarHUD(true)
		if modo then return end
		task.delay(2.5, function()
			if Interface.E and Interface.E.missao then aviso("📜 Primeira missão: " .. Interface.E.missao.nome .. " — use os botões de magia!", Interface.COR.ouro) end
		end)
	end)
	if not ok then
		-- the ceremony broke: clean it up and give the grimoire anyway
		warn("cerimonia: " .. tostring(err))
		local torre = workspace:FindFirstChild("TorreDoGrimorio")
		if torre then torre:Destroy() end
		local g = plr.PlayerGui:FindFirstChild("Cerimonia")
		if g then g:Destroy() end
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		Interface.mostrarHUD(true)
		cerimoniaAtiva = false
		garantirGrimorio()
	end
end

local function depoisDoPrologo()
	comecar()
	task.spawn(verCapitulo)
	-- no temple in this server (it failed to build): the ceremony starts at once
	if Interface.E and not Interface.E.atributo and not workspace:GetAttribute("TemploPos") then iniciarCerimonia() end
end
local function jogar()
	orbitar(false)
	Musica.menu = false
	-- a new knight: the narrated prologue first (it can be skipped)
	local E = Interface.E
	if E and not E.atributo and not Historia.vistoPrologo then
		Interface.mostrarHUD(false)
		task.spawn(function()
			local ok, err = pcall(Historia.prologo)
			if not ok then warn("prologo: " .. tostring(err)) end
			depoisDoPrologo()
		end)
		return
	end
	depoisDoPrologo()
end

task.spawn(function()
	esperarMundo()
	esconderCarregando()
	orbitar(true)
	Interface.menuPrincipal(jogar)
end)

_G.MagicEraCliente = { Cliente = Cliente, Interface = Interface, Efeitos = Efeitos, Movimento = Movimento, Guia = Guia, Historia = Historia, Finalizacoes = Finalizacoes, Musica = Musica, jogar = jogar }
