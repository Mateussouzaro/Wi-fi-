-- NOITE SEM NATAL: cliente principal (Story: NOITE-FATIA). Liga a Interface aos remotos, à entrada (teclado/toque),
-- às câmeras (menu, esconderijo com fresta/espiar, espectador, cena final), aos prompts customizados e ao minijogo de
-- respirar, e a câmera da vítima do "pegou" (NOITE-PEGOU: corte para a mandíbula, tremor, clarão, tela preta). Nunca decide nada: só pede ao servidor (remoto Acao).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Mapa = require(Shared.Mapa)
local Respirar = require(Shared.Respirar)
local Abocanhar = require(Shared.Abocanhar)
local Camera = require(Shared:WaitForChild("Camera")) -- NOITE-MEDO: primeira pessoa (qual câmera em cada quadro)
local Interface = require(script.Parent:WaitForChild("Interface"))

local eu = Players.LocalPlayer
local PG = eu:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
local Remotos = RS:WaitForChild("Remotos")
local Acao, RodadaR, Evento = Remotos:WaitForChild("Acao"), Remotos:WaitForChild("Rodada"), Remotos:WaitForChild("Evento")

-- NOITE-LOBBY: o servidor diz o modo (workspace.Modo): LOBBY = garagem com os ônibus; PARTIDA = servidor reservado
local function modo() return workspace:GetAttribute("Modo") end
local TeleportService = game:GetService("TeleportService")
local estado = { tela = "menu", espiar = false, segurando = false, resp = nil, ultimo = nil, prompt = nil, cena = nil }
local spots = {}
for _, b in ipairs(Mapa.construcoes()) do for _, s in ipairs(Mapa.esconderijos(b)) do spots[s.id] = s end end

local ui
ui = Interface.criar(PG, {
	jogar = function()
		if modo() == "LOBBY" then
			ui.tela("lobby")
			cam.CameraType = Enum.CameraType.Custom
			Acao:FireServer("resumo")
			return
		end
		local st = eu:GetAttribute("Estado")
		ui.tela((st == "vivo" or st == "escondido" or st == "caido") and "jogo" or "saguao")
		cam.CameraType = Enum.CameraType.Custom
		Acao:FireServer("resumo")
	end,
	votar = function(sim) Acao:FireServer("votar", sim) end,
	sairSala = function() Acao:FireServer("sala_sair") end,
	voltar = function()
		ui.viagem(true, "Voltando à garagem...")
		Acao:FireServer("voltar")
	end,
	lanterna = function() Acao:FireServer("lanterna") end,
	correr = function(sim) Acao:FireServer("correr", sim) end,
	sair = function() Acao:FireServer("sair") end,
	espiar = function(sim) estado.espiar = sim end,
	segurar = function(sim) estado.segurando = sim end,
	interagir = function()
		local p = estado.prompt
		if p and p.Parent then
			p:InputHoldBegin()
			task.delay(p.HoldDuration + 0.05, function() p:InputHoldEnd() end)
		end
	end,
	config = function(k, v)
		if k == "volume" then
			local g = SoundService:FindFirstChild("Efeitos")
			if g then g.Volume = v end
		elseif k == "musica" then
			local g = SoundService:FindFirstChild("Musica")
			if g then g.Volume = v end
		elseif k == "graficos" then
			eu:SetAttribute("CfgGraficos", v)
			local b = Lighting:FindFirstChild("NoiteBrilho")
			if b then b.Enabled = v ~= "baixo" end
			Lighting.GlobalShadows = v ~= "baixo"
		elseif k == "sensibilidade" then
			UIS.MouseDeltaSensitivity = v
			eu:SetAttribute("CfgSensibilidade", v) -- toque: PrimeiraPessoa.client escala o arrasto
		elseif k == "balanco" then
			eu:SetAttribute("CfgBalanco", v) -- NOITE-CAMERA: CameraControle lê
		elseif k == "medo" or k == "reduzir" then
			-- NOITE-MEDO: o servidor decide os sustos; o cliente também corta flashes com "Reduzir sustos"
			eu:SetAttribute("CfgReduzir", ui.config.reduzir == "sim")
			Acao:FireServer("medo_cfg", { intensidade = ui.config.medo, reduzir = ui.config.reduzir == "sim" })
		end
	end,
})
ui.modoMovel(UIS.TouchEnabled and not UIS.KeyboardEnabled)
pcall(function() TeleportService:SetTeleportGui(ui.viagemGui) end) -- a tela da viagem continua durante o teleporte
task.spawn(function()
	-- chegou numa partida reservada: o grupo já escolheu jogar, pula o menu
	local t = os.clock()
	while not modo() and os.clock() - t < 5 do task.wait(0.2) end
	if modo() == "PARTIDA" and ui.telaAtual == "menu" then
		ui.tela("saguao")
		cam.CameraType = Enum.CameraType.Custom
		Acao:FireServer("resumo")
	end
end)
UIS.LastInputTypeChanged:Connect(function(t) ui.modoMovel(t == Enum.UserInputType.Touch) end)
eu:SetAttribute("CfgGraficos", "medio")
eu:SetAttribute("CfgReduzir", false)
eu:SetAttribute("CfgBalanco", ui.config.balanco)
task.delay(2, function() Acao:FireServer("medo_cfg", { intensidade = ui.config.medo, reduzir = ui.config.reduzir == "sim" }) end)

-- resumo da rodada
local ultimoResumo = nil
RodadaR.OnClientEvent:Connect(function(res)
	ultimoResumo = res
	local nomes = {}
	for _, p in ipairs(Players:GetPlayers()) do nomes[p.UserId] = p.DisplayName end
	ui.rodada(res, eu.UserId, nomes)
	local st = eu:GetAttribute("Estado")
	if ui.telaAtual == "saguao" and (st == "vivo" or st == "escondido" or st == "caido") then ui.tela("jogo") end
	if ui.telaAtual == "jogo" and (st == "saguao" or st == "espera") then ui.tela("saguao") end
end)

local function avisar(t) ui.aviso(t) end
-- controles travados na mão do Sombra (o servidor também ancora o corpo)
local function controles(sim)
	pcall(function()
		local c = require(eu:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
		if sim then c:Enable() else c:Disable() end
	end)
end
Evento.OnClientEvent:Connect(function(ev)
	if type(ev) ~= "table" then return end
	if ev.tipo == "aviso" then avisar(ev.texto)
	elseif ev.tipo == "sala" then
		if ui.telaAtual ~= "lobby" and ev.sala then ui.tela("lobby") end
		ui.sala(ev, workspace:GetServerTimeNow())
		if ev.estado == "TELEPORTANDO" then ui.viagem(true) elseif ev.sala == nil or ev.estado == "CONTANDO" then ui.viagem(false) end
	elseif ev.tipo == "viagem" then
		ui.viagem(true, ev.lobby and "Voltando à garagem..." or nil)
	elseif ev.tipo == "viagem_falhou" then
		ui.viagem(false)
		avisar(ev.texto)
	elseif ev.tipo == "pagina" then ui.pagina(ev.titulo, ev.texto)
	elseif ev.tipo == "objetivo" then
		local o = { chave = "Chave de latão encontrada", pagina = "Página do diário encontrada", portao = "O portão se abriu" }
		avisar((o[ev.item] or ev.texto) .. (ev.quem and (" por " .. ev.quem) or ""))
	elseif ev.tipo == "respirar" then
		estado.resp = Respirar.novo(Config.RESPIRAR, ev.viu)
		estado.segurando = false
	elseif ev.tipo == "respirar_fim" then
		estado.resp = nil
		ui.respirar(nil)
	elseif ev.tipo == "abocanhar" and ev.id == eu.UserId then
		estado.pegou = { t0 = os.clock(), ev = ev, camIni = cam.CFrame }
		estado.resp = nil
		ui.respirar(nil)
		controles(false)
	elseif ev.tipo == "pegou" then
		avisar(ev.id == eu.UserId and "Ele te pegou!" or (ev.nome .. " caiu! Ajude a levantar."))
	elseif ev.tipo == "levantou" then avisar(ev.nome .. " levantou!")
	elseif ev.tipo == "inicio" then
		avisar("A noite começou. Ouça o sino.")
		if ui.telaAtual == "saguao" then ui.tela("jogo") end
	elseif ev.tipo == "fim" then
		estado.resp = nil
		ui.respirar(nil)
		if ev.resultado == "vitoria" then
			estado.cena = os.clock()
			task.delay(6, function() estado.cena = nil ui.final("vitoria", modo() == "PARTIDA") end)
		else
			ui.final("derrota", modo() == "PARTIDA")
		end
	elseif ev.tipo == "saguao" then
		if estado.pegou then estado.pegou = nil ui.pegou(nil) controles(true) end
		ui.fim.Visible = false
		if ui.telaAtual == "jogo" then ui.tela("saguao") end
		cam.CameraType = Enum.CameraType.Custom
	end
end)

-- prompts customizados com o tema (e o botão USAR do toque)
PPS.PromptShown:Connect(function(prompt, tipoEntrada)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	estado.prompt = prompt
	local bb = Instance.new("BillboardGui")
	bb.Name = "PromptNoite"
	bb.AlwaysOnTop, bb.Size, bb.StudsOffset = true, UDim2.fromOffset(210, 58), Vector3.new(0, 1.6, 0)
	bb.Adornee = prompt.Parent:IsA("BasePart") and prompt.Parent or nil
	bb.Active = true
	local f = Interface.painel(bb, "Caixa", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	local tecla = Interface.novo("TextLabel", { Name = "Tecla", Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(9, 9), BackgroundColor3 = Interface.COR.vermelho,
		Text = tipoEntrada == Enum.ProximityPromptInputType.Touch and "☝" or prompt.KeyboardKeyCode.Name, TextColor3 = Interface.COR.branco, Font = Enum.Font.GothamBold, TextScaled = true }, f)
	Interface.novo("UICorner", { CornerRadius = UDim.new(0, 8) }, tecla)
	Interface.novo("TextLabel", { Name = "Acao", Size = UDim2.new(1, -60, 0.5, 0), Position = UDim2.fromOffset(56, 6), BackgroundTransparency = 1, Text = prompt.ActionText,
		TextColor3 = Interface.COR.branco, Font = Enum.Font.GothamBold, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, f)
	Interface.novo("TextLabel", { Name = "Objeto", Size = UDim2.new(1, -60, 0.32, 0), Position = UDim2.new(0, 56, 0.58, 0), BackgroundTransparency = 1, Text = prompt.ObjectText,
		TextColor3 = Interface.COR.geada, Font = Enum.Font.Gotham, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, f)
	local prog = Interface.novo("Frame", { Name = "Progresso", Size = UDim2.new(0, 0, 0, 4), Position = UDim2.new(0, 0, 1, -4), BackgroundColor3 = Interface.COR.ouro, BorderSizePixel = 0 }, f)
	local toque = Interface.novo("TextButton", { Name = "Toque", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, bb)
	toque.MouseButton1Down:Connect(function() prompt:InputHoldBegin() end)
	toque.MouseButton1Up:Connect(function() prompt:InputHoldEnd() end)
	local inicio = nil
	local c1 = prompt.PromptButtonHoldBegan:Connect(function() inicio = os.clock() end)
	local c2 = prompt.PromptButtonHoldEnded:Connect(function() inicio = nil prog.Size = UDim2.new(0, 0, 0, 4) end)
	local c3 = RunService.RenderStepped:Connect(function()
		if inicio and prompt.HoldDuration > 0 then prog.Size = UDim2.new(math.clamp((os.clock() - inicio) / prompt.HoldDuration, 0, 1), 0, 0, 4) end
		local a = prompt:FindFirstAncestorOfClass("Workspace") and prompt.ActionText
		if a then f.Acao.Text = a end
	end)
	bb.Parent = PG
	prompt.PromptHidden:Once(function()
		c1:Disconnect() c2:Disconnect() c3:Disconnect()
		bb:Destroy()
		if estado.prompt == prompt then estado.prompt = nil end
	end)
end)

-- teclado
UIS.InputBegan:Connect(function(inp, gp)
	if gp then return end
	local k = inp.KeyCode
	if k == Enum.KeyCode.F then Acao:FireServer("lanterna")
	elseif k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.RightShift or k == Enum.KeyCode.ButtonL3 then Acao:FireServer("correr", true)
	elseif k == Enum.KeyCode.Space and estado.resp then estado.segurando = true
	elseif (k == Enum.KeyCode.E or k == Enum.KeyCode.Space) and eu:GetAttribute("Escondido") then Acao:FireServer("sair")
	elseif k == Enum.KeyCode.Q and eu:GetAttribute("Escondido") then estado.espiar = true
	end
	if inp.UserInputType == Enum.UserInputType.MouseButton2 and eu:GetAttribute("Escondido") then estado.espiar = true end
end)
UIS.InputEnded:Connect(function(inp)
	local k = inp.KeyCode
	if k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.RightShift or k == Enum.KeyCode.ButtonL3 then Acao:FireServer("correr", false)
	elseif k == Enum.KeyCode.Space then estado.segurando = false
	elseif k == Enum.KeyCode.Q or inp.UserInputType == Enum.UserInputType.MouseButton2 then estado.espiar = false
	end
end)

-- câmera do menu, do esconderijo, do espectador e da cena final + HUD a cada quadro
local t0 = os.clock()
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock() - t0
	local esc = eu:GetAttribute("Escondido")
	local st = eu:GetAttribute("Estado")
	local qual = Camera.decidir({ tela = ui.telaAtual, voltarPara = ui.voltarPara, pegou = estado.pegou ~= nil, cena = estado.cena ~= nil,
		escondido = esc and spots[esc] and esc or nil, estado = st, modo = modo() })
	if qual ~= estado.camera then estado.camDe, estado.camEm = cam.CFrame, os.clock() end -- NOITE-CAMERA: troca sem salto
	estado.camera = qual
	eu:SetAttribute("CameraAtual", qual) -- PrimeiraPessoa.client: braço/lanterna, balanço e FOV só em "primeira"
	if qual == "pegou" then
		-- vítima: corte para a mandíbula enchendo a tela, tremor forte e clarão na mordida, depois tela preta com o título
		local p, CP = estado.pegou, Config.PEGOU
		local d = os.clock() - p.t0
		local a1, a2 = p.ev.agarrar or CP.AGARRAR, (p.ev.agarrar or CP.AGARRAR) + (p.ev.morder or CP.MORDER)
		if d < a2 then
			cam.CameraType = Enum.CameraType.Scriptable
			local s = workspace:FindFirstChild("Sombra")
			local alvo = s and Abocanhar.camera(s:GetPivot(), CP, Config.SOMBRA.ESCALA) or p.camIni
			local k = math.clamp(d / CP.ZOOM.TEMPO, 0, 1)
			local amp = Abocanhar.tremor(0, CP, true) * (d >= a1 and 1 or 0.35)
			local r = function() return (math.random() * 2 - 1) * amp end
			-- primeira pessoa: ele te levanta até a cara (sobe e inclina) antes de fechar na mandíbula
			local sobe = CFrame.new(0, 1.6 * math.min(1, d / a1), 0) * CFrame.Angles(0, 0, 0.12 * math.sin(math.min(1, d / a1) * math.pi))
			cam.CFrame = (p.camIni * sobe):Lerp(alvo, 1 - (1 - k) ^ 3) * CFrame.Angles(r(), r(), r() * 0.5)
			ui.pegou("flash", d >= a1 and 1 - (d - a1) / 0.6 or 0)
		elseif d < a2 + CP.TELA then
			ui.pegou("tela")
		else
			estado.pegou = nil
			ui.pegou(nil)
			cam.CameraType = Enum.CameraType.Custom
			controles(true)
		end
	elseif qual == "cena" then
		cam.CameraType = Enum.CameraType.Scriptable
		local k = math.clamp((os.clock() - estado.cena) / 6, 0, 1)
		local I = Mapa.IGREJA
		cam.CFrame = CFrame.lookAt(Vector3.new(6 - 4 * k, 14 + 6 * k, I.z + 70 - 20 * k), Vector3.new(I.x, 50, I.z + I.frente - 6))
	elseif qual == "menu" then
		cam.CameraType = Enum.CameraType.Scriptable
		local a = t * 0.03
		if modo() == "LOBBY" then
			cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 30, 16, 74 + math.cos(a) * 6), Vector3.new(0, 7, -20)) -- os ônibus
		else
			cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 26 + 10, 22, 96 + math.cos(a) * 8), Vector3.new(0, 18, 0))
		end
	elseif qual == "esconderijo" then
		local s = spots[esc]
		cam.CameraType = Enum.CameraType.Scriptable
		local f = Vector3.new(s.frente.X, 0, s.frente.Z).Unit
		local olho
		if s.tipo == "debaixo_da_cama" then olho = s.centro + f * (estado.espiar and 2.2 or 1.4) + Vector3.new(0, 0.1, 0)
		else olho = s.centro + f * (estado.espiar and 1.4 or 0.7) + Vector3.new(0, 1.6, 0) end
		local giro = estado.espiar and math.sin(t * 0.8) * 0.35 or 0
		local alvo = CFrame.lookAt(olho, olho + (CFrame.Angles(0, giro, 0) * f) + Vector3.new(0, -0.08, 0))
		local k = (os.clock() - (estado.camEm or 0)) / Config.CAMERA.TRANSICAO
		cam.CFrame = (k < 1 and estado.camDe) and estado.camDe:Lerp(alvo, Camera.suave(k)) or alvo
		ui.escondido(s.tipo, estado.espiar)
	else
		-- primeira/caído/espectador/livre: volta à câmera do jogo (Custom; o CameraMode do servidor trava a primeira pessoa)
		if estado.ultimo and not esc then cam.CameraType = Enum.CameraType.Custom end
		ui.escondido(nil)
		if cam.CameraType == Enum.CameraType.Scriptable and ui.telaAtual ~= "menu" then cam.CameraType = Enum.CameraType.Custom end
		if st == "apagado" then
			for _, p in ipairs(Players:GetPlayers()) do
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if p ~= eu and h and (p:GetAttribute("Estado") == "vivo" or p:GetAttribute("Estado") == "escondido") then cam.CameraSubject = h break end
			end
		elseif eu.Character and eu.Character:FindFirstChildOfClass("Humanoid") and cam.CameraSubject ~= eu.Character:FindFirstChildOfClass("Humanoid") then
			cam.CameraSubject = eu.Character:FindFirstChildOfClass("Humanoid")
		end
	end
	estado.ultimo = esc
	-- NOITE-MEDO: direção da câmera para o servidor (quem olha para o Sombra), ~6 Hz e só quando muda
	local lv = cam.CFrame.LookVector
	if os.clock() - (estado.olharEm or 0) > 0.16 and (not estado.olhar or (lv - estado.olhar).Magnitude > 0.04) then
		estado.olharEm, estado.olhar = os.clock(), lv
		Acao:FireServer("olhar", lv)
	end
	ui.status(eu:GetAttribute("Estamina"), eu:GetAttribute("Bateria"), eu:GetAttribute("Lanterna"), eu:GetAttribute("Correndo"))
	-- caído: tempo até apagar
	if st == "caido" or st == "apagado" then
		local frac = 0
		if ultimoResumo then
			for _, j in ipairs(ultimoResumo.rodada.jogadores) do
				if j.id == eu.UserId and j.ate then frac = (j.ate - workspace:GetServerTimeNow()) / Config.CAIDO.JANELA end
			end
		end
		ui.caidoTempo(frac, st == "apagado")
	else
		ui.caidoTempo(nil)
	end
	-- minijogo de respirar
	if estado.resp then
		local r = Respirar.passo(estado.resp, Config.RESPIRAR, dt, estado.segurando)
		ui.respirar(estado.resp, Config.RESPIRAR)
		if r then
			Acao:FireServer("respirar", r)
			estado.resp = nil
			task.delay(0.6, function() if not estado.resp then ui.respirar(nil) end end)
		end
	end
	-- NOITE-LOBBY: contagem da sala e da volta ao lobby correm aqui (relógio do servidor)
	if ui.salaInfo then ui.salaTempo(workspace:GetServerTimeNow()) end
	if ui.fimAuto and ui.fim.Visible and ultimoResumo and ultimoResumo.rodada.fimAte then ui.voltaEm(ultimoResumo.rodada.fimAte - workspace:GetServerTimeNow()) end
	if ui.avisoEm and os.clock() - ui.avisoEm > 3.5 then ui.aviso("") ui.avisoEm = nil end
end)
