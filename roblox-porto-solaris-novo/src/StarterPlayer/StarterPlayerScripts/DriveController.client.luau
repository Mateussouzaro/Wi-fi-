-- Direção do carro no cliente do motorista (sem atraso de rede): comanda os motores das rodas e os servos de
-- esterço. O acelerador e a direção vêm do VehicleSeat (teclado, controle e o joystick do Roblox, como sempre) ou,
-- no celular, dos botões na tela (Shared/Controles): ACELERAR, FREIO/RÉ e DRIFT à direita, ◀ e ▶ à esquerda, com
-- vários dedos ao mesmo tempo. Enquanto os botões estão na tela, o joystick e o pulo do Roblox ficam escondidos
-- (voltam ao sair do carro, com a opção Joystick ou ao usar teclado/controle).
-- DRIFT (o botão; Espaço no teclado em velocidade; B no controle): as rodas de trás perdem aderência e a traseira
-- escorrega na curva, com um pouco de contra-esterço; soltando, a aderência volta aos poucos.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local Controles = require(Shared:WaitForChild("Controles"))
local dataSync = ReplicatedStorage:WaitForChild("DataSync") :: RemoteEvent
local getData = ReplicatedStorage:WaitForChild("GetData") :: RemoteFunction

-- Se as rodas girarem para trás ao acelerar, troque este sinal para 1.
local FORWARD_SIGN = -1
local WHEEL_RADIUS = 1.4
local IDLE_TORQUE = 1500 -- freio-motor ao soltar o acelerador
local ESTALO_VELOCIDADE = 60 -- escape da Oficina: tirar o pé acima disto solta chamas
local B = Controles.BOTOES
local R = Controles.DRIFT

-- A HUD lê a velocidade do atributo "CarSpeed" do jogador.
player:SetAttribute("CarSpeed", 0)
player:SetAttribute(Controles.ATRIBUTO, false)

type Roda = { parte: BasePart, densidade: number, atrito: number, elasticidade: number, pesoAtrito: number, pesoElasticidade: number }
local current: { seat: VehicleSeat, motors: { HingeConstraint }, servos: { HingeConstraint }, top: number, torque: number, radius: number, estalos: { ParticleEmitter }, traseiras: { Roda }, aderencia: number, aplicada: number, perda: number }? = nil
local ultimoAcelerador, proximoEstalo = 0, 0
local velocidadeEscrita = 0 -- o último valor posto no atributo CarSpeed (só escreve quando o arredondado muda)

-- acelerador e direção dos botões no assento: uma função só, criada uma vez (o pcall não cria closure por quadro)
local assentoAlvo: VehicleSeat? = nil
local assentoAcelerador, assentoDirecao = 0, 0
local function escreverAssento()
	local s = assentoAlvo :: VehicleSeat
	s.ThrottleFloat = assentoAcelerador
	s.SteerFloat = assentoDirecao
end

-- estado da entrada
local modo = Controles.modoEntrada(UserInputService.TouchEnabled and "toque" or "computador", UserInputService:GetLastInputType())
local prefBotoes: boolean? = nil -- a opção do save (nil = ainda não chegou: Botões)
local mostrando = false -- botões na tela
local escondiPadrao = false -- fomos nós que escondemos o joystick do Roblox
local direcaoToque = 0 -- direção dos botões, com rampa
local toques = Controles.novosToques()
local ajustes: { [any]: { number } } = {} -- correção das coordenadas de cada toque (Controles.ajuste)
local teclasDrift: { [any]: boolean } = {} -- Espaço / B segurados como freio de mão
local noticias: { [any]: number } = {} -- relógio do último Begin/Change de cada toque (Controles.toquePreso)
local relogio = 0 -- segundos somados dos Heartbeats

-- ===================================================================================== botões na tela

local CORES = {
	Acelerar = Color3.fromRGB(60, 220, 120),
	Freio = Color3.fromRGB(255, 96, 90),
	Drift = Color3.fromRGB(255, 160, 40),
	Esquerda = Color3.fromRGB(0, 220, 255),
	Direita = Color3.fromRGB(0, 220, 255),
}
local FUNDO = Color3.fromRGB(14, 18, 28)

local gui = Instance.new("ScreenGui")
gui.Name = Controles.GUI
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- fora do entalhe da câmera
gui.DisplayOrder = 4
gui.Enabled = true -- o Livro.client desliga enquanto o livro está aberto
local raiz = Instance.new("Frame")
raiz.Name = "Botoes"
raiz.Size = UDim2.fromScale(1, 1)
raiz.BackgroundTransparency = 1
raiz.Visible = false
raiz.Parent = gui

local botoes: { [string]: TextButton } = {}
local bordas: { [string]: UIStroke } = {}
local defs: { [string]: Controles.Botao } = {}

-- seta desenhada com dois traços (não depende de a fonte do celular ter ◀ ▶)
local function seta(b: TextButton, lado: number)
	local L, G = B.SETA_TAMANHO, B.SETA_GROSSURA
	local d = L * math.cos(math.rad(45)) / 2 -- meia largura da seta
	for _, sobe in { -1, 1 } do
		local t = Instance.new("Frame")
		t.Name = "Seta"
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.new(0.5, 0, 0.5, sobe * d)
		t.Size = UDim2.fromOffset(L, G)
		-- Rotation positiva gira no sentido horário na tela. ◀ (lado -1): o traço de cima (sobe -1) sobe para a
		-- direita (-45°); ▶ (lado +1): o de cima desce para a direita (+45°)
		t.Rotation = -sobe * lado * 45
		t.BackgroundColor3 = Color3.new(1, 1, 1)
		t.BorderSizePixel = 0
		t.Parent = b
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, G / 2)
		c.Parent = t
	end
end

for _, d in Controles.botoes() do
	local b = Instance.new("TextButton")
	b.Name = d.nome
	if d.canto == "direita" then
		b.AnchorPoint = Vector2.new(1, 1)
		b.Position = UDim2.new(1, -d.x, 1, -d.y)
	else
		b.AnchorPoint = Vector2.new(0, 1)
		b.Position = UDim2.new(0, d.x, 1, -d.y)
	end
	b.Size = UDim2.fromOffset(d.w, d.h)
	b.AutoButtonColor = false
	b.Active = true
	b.BackgroundColor3 = FUNDO
	b.BackgroundTransparency = B.TRANSPARENCIA
	b.Text = d.texto
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = d.nome == "Drift" and B.TEXTO_DRIFT or B.TEXTO
	b.TextWrapped = true
	b.Parent = raiz
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 18)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Color = CORES[d.nome]
	s.Thickness = B.BORDA
	s.Transparency = 0.15
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	if d.seta then
		seta(b, d.seta)
	end
	botoes[d.nome] = b
	bordas[d.nome] = s
	defs[d.nome] = d
end
gui.Parent = player:WaitForChild("PlayerGui")

-- aceso (na cor do botão) enquanto algum dedo segura
local function pintar()
	for nome, b in botoes do
		local apertado = toques.apertado(nome)
		b.BackgroundColor3 = apertado and CORES[nome] or FUNDO
		b.BackgroundTransparency = apertado and B.TRANSPARENCIA_APERTADO or B.TRANSPARENCIA
		bordas[nome].Thickness = apertado and B.BORDA_APERTADO or B.BORDA
		bordas[nome].Color = apertado and Color3.new(1, 1, 1) or CORES[nome]
	end
end

local function soltar(input: any)
	if toques.botaoDe(input) then
		toques.solta(input)
		ajustes[input] = nil
		noticias[input] = nil
		pintar()
	end
end

local function soltarTudo()
	toques.soltaTudo()
	ajustes = {}
	noticias = {}
	pintar()
end

-- perdeu o foco ou abriu o menu do Roblox: o fim dos toques e das teclas pode não chegar
local function soltarTudoETeclas()
	soltarTudo()
	teclasDrift = {}
end

-- retângulos dos botões nas mesmas coordenadas dos toques (AbsolutePosition: o Roblox calcula)
local function retangulos(): { [string]: { any } }
	local r = {}
	for nome, b in botoes do
		local p, s = b.AbsolutePosition, b.AbsoluteSize
		if p and s then
			r[nome] = { p.X, p.Y, s.X, s.Y, defs[nome].canto }
		end
	end
	return r
end

local function eToque(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

for nome, b in botoes do
	b.InputBegan:Connect(function(input: InputObject)
		if not mostrando or not eToque(input) then
			return
		end
		toques.aperta(input, nome)
		noticias[input] = relogio
		local r = retangulos()[nome]
		if r then
			local dx, dy = Controles.ajuste(input.Position.X, input.Position.Y, r[1], r[2], r[3], r[4])
			ajustes[input] = { dx, dy }
		end
		pintar()
	end)
	b.InputEnded:Connect(function(input: InputObject)
		if toques.botaoDe(input) == nome and input.UserInputState ~= Enum.UserInputState.Change then
			soltar(input)
		end
	end)
end

-- o dedo se mexeu: continua no botão (com folga), troca para o vizinho do mesmo lado ou solta
UserInputService.TouchMoved:Connect(function(input: InputObject)
	local atual = toques.botaoDe(input)
	if not atual then
		return
	end
	noticias[input] = relogio
	local a = ajustes[input] or { 0, 0 }
	local novo = Controles.aoMover(atual, input.Position.X - a[1], input.Position.Y - a[2], retangulos(), B.FOLGA)
	if novo == nil then
		soltar(input)
	elseif novo ~= atual then
		toques.aperta(input, novo)
		pintar()
	end
end)
UserInputService.TouchEnded:Connect(soltar)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		soltar(input)
	end
end)
UserInputService.WindowFocusReleased:Connect(soltarTudoETeclas)
GuiService.MenuOpened:Connect(soltarTudoETeclas)
UserInputService.LastInputTypeChanged:Connect(function(tipo)
	modo = Controles.modoEntrada(modo, tipo)
end)

-- a opção do save (Configurações do Diário): chega com os dados e a cada mudança
local function lerPrefs(snap: any)
	if type(snap) == "table" and type(snap.prefs) == "table" then
		prefBotoes = Controles.preferencia(snap.prefs)
	end
end
dataSync.OnClientEvent:Connect(lerPrefs)
task.spawn(function()
	local ok, snap = pcall(function()
		return getData:InvokeServer()
	end)
	if ok and prefBotoes == nil then
		lerPrefs(snap)
	end
end)

-- ===================================================================================== diagnóstico do dono

-- BUG-DIRECAO-3: o que a física do carro recebe, na tela do dono do jogo (Controles.DIAG), 5 vezes por segundo
local DG = Controles.DIAG
local diag = Instance.new("TextLabel")
diag.Name = "Diagnostico"
diag.Position = UDim2.fromOffset(DG.X, DG.Y)
diag.Size = UDim2.fromOffset(DG.LARGURA, DG.ALTURA)
diag.BackgroundColor3 = FUNDO
diag.BackgroundTransparency = 0.35
diag.TextColor3 = Color3.new(1, 1, 1)
diag.Font = Enum.Font.Code
diag.TextSize = DG.TEXTO
diag.TextXAlignment = Enum.TextXAlignment.Left
diag.TextYAlignment = Enum.TextYAlignment.Top
diag.Text = ""
diag.Visible = false
diag.Parent = gui
local proximoDiag = 0
local donoGrupo: number? = nil
if DG.ATIVO and game.CreatorType == Enum.CreatorType.Group then
	task.spawn(function()
		local ok, info = pcall(function()
			return game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId)
		end)
		if ok and type(info) == "table" and type(info.Owner) == "table" then
			donoGrupo = info.Owner.Id
		end
	end)
end

local function porNome(lista: { HingeConstraint }, nomes: { string }, campo: string): { number }
	local v = {}
	for i, nome in nomes do
		v[i] = 0
		for _, h in lista do
			if h.Name == nome then
				v[i] = tonumber((h :: any)[campo]) or 0
			end
		end
	end
	return v
end

local function atualizarDiag(c, steer: number, speed: number, drift: boolean)
	local ok = c ~= nil and DG.ATIVO and Controles.ehDono(player.UserId, game.CreatorId, game.CreatorType == Enum.CreatorType.Group, donoGrupo)
	if not ok then
		diag.Visible = false
		return
	end
	if relogio < proximoDiag and diag.Visible then
		return
	end
	proximoDiag = relogio + 1 / DG.HZ
	local atrito = {}
	for i, r in c.traseiras do
		local pp = r.parte.CustomPhysicalProperties
		atrito[i] = pp and pp.Friction or 0
	end
	local nomes = {}
	for nome, sim in toques.estado() do
		if sim then
			table.insert(nomes, nome)
		end
	end
	table.sort(nomes)
	local servos = { "ServoFL", "ServoFR" }
	diag.Text = Controles.textoDiag({
		steer = steer,
		alvo = porNome(c.servos, servos, "TargetAngle"),
		atual = porNome(c.servos, servos, "CurrentAngle"),
		atrito = atrito,
		drift = drift,
		perda = c.perda,
		motores = porNome(c.motors, { "MotorFL", "MotorFR", "MotorRL", "MotorRR" }, "AngularVelocity"),
		vel = speed,
		guinada = c.seat.AssemblyAngularVelocity and math.deg(c.seat.AssemblyAngularVelocity.Y) or 0,
		toques = nomes,
	})
	diag.Visible = true
end

-- ===================================================================================== freio de mão (teclado/controle)

-- Espaço em velocidade e B: freio de mão (DRIFT). Espaço devagar passa para o pulo do Roblox (sai do carro).
local function freioDeMao(_: string, estado: Enum.UserInputState, input: InputObject)
	local c = current
	if estado == Enum.UserInputState.Begin then
		if c then
			local v = c.seat.AssemblyLinearVelocity
			local rapidez = Vector3.new(v.X, 0, v.Z).Magnitude
			if input.KeyCode ~= Enum.KeyCode.Space or Controles.espacoFreia(rapidez) then
				teclasDrift[input.KeyCode] = true
				return Enum.ContextActionResult.Sink
			end
		end
		return Enum.ContextActionResult.Pass
	elseif teclasDrift[input.KeyCode] then
		teclasDrift[input.KeyCode] = nil
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end

-- ===================================================================================== o carro

-- atrito das rodas de trás = o de fábrica x multiplicador (só no cliente do motorista, que simula o carro)
local function aplicarAderencia(c, forcar: boolean?)
	if not forcar and math.abs(c.aderencia - c.aplicada) < R.PASSO_ATRITO and not (c.aderencia == 1 and c.aplicada ~= 1) then
		if c.aderencia < 1 then
			return
		end
		-- sem DRIFT a traseira fica no atrito de fábrica: um valor baixo que sobrou é corrigido (BUG-DIRECAO-3)
		local certo = true
		for _, r in c.traseiras do
			local pp = r.parte.CustomPhysicalProperties
			if not pp or math.abs(pp.Friction - r.atrito) > 1e-3 then
				certo = false
			end
		end
		if certo then
			return
		end
	end
	c.aplicada = c.aderencia
	for _, r in c.traseiras do
		r.parte.CustomPhysicalProperties = PhysicalProperties.new(r.densidade, r.atrito * c.aderencia, r.elasticidade, r.pesoAtrito, r.pesoElasticidade)
	end
end

local function bind(seat: VehicleSeat)
	local model = seat.Parent
	if not model or seat:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	local drive = model:FindFirstChild("Drive")
	if not drive then
		return
	end
	local motors, servos = {}, {}
	for _, c in drive:GetChildren() do
		if c:IsA("HingeConstraint") then
			if c.ActuatorType == Enum.ActuatorType.Motor then
				table.insert(motors, c)
			else
				table.insert(servos, c)
			end
		end
	end
	local def = CarCatalog.byId[seat:GetAttribute("CarId")]
	if not def then
		return
	end
	-- os carros do pacote têm rodas de tamanhos diferentes (o CarBuilder grava o raio no assento);
	-- motor e turbo da Oficina mudam velocidade e força (também gravadas no assento)
	local radius, top, torque = seat:GetAttribute("WheelRadius"), seat:GetAttribute("TopSpeed"), seat:GetAttribute("Torque")
	local estalos = {}
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") and d.Name == "Estalo" then
			table.insert(estalos, d)
		end
	end
	local traseiras = {}
	local fabrica = seat:GetAttribute("AtritoRoda") -- o do CarBuilder, não o que a roda tem agora (BUG-DIRECAO-3)
	for _, tag in { "RL", "RR" } do
		local w = model:FindFirstChild("Wheel" .. tag)
		if w and w:IsA("BasePart") then
			local pp = w.CustomPhysicalProperties
			table.insert(traseiras, {
				parte = w,
				densidade = pp and pp.Density or 0.5,
				atrito = type(fabrica) == "number" and fabrica or (pp and pp.Friction) or R.ATRITO_PADRAO,
				elasticidade = pp and pp.Elasticity or 0,
				pesoAtrito = pp and pp.FrictionWeight or 100,
				pesoElasticidade = pp and pp.ElasticityWeight or 0,
			})
		end
	end
	current = {
		seat = seat,
		motors = motors,
		servos = servos,
		top = type(top) == "number" and top or def.topSpeed,
		torque = type(torque) == "number" and torque or def.torque,
		radius = type(radius) == "number" and radius or WHEEL_RADIUS,
		estalos = estalos,
		traseiras = traseiras,
		aderencia = 1,
		aplicada = 1,
		perda = 0,
	}
	teclasDrift = {}
	ContextActionService:BindActionAtPriority("FreioDeMao", freioDeMao, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space, Enum.KeyCode.ButtonB)
end

local function release()
	local c = current
	if c then
		for _, m in c.motors do
			m.AngularVelocity = 0
			m.MotorMaxTorque = 10000 -- trava as rodas (freio de estacionamento)
		end
		for _, s in c.servos do
			s.TargetAngle = 0
		end
		c.aderencia = 1
		aplicarAderencia(c, true)
		c.seat:SetAttribute(Controles.ATRIBUTO_DRIFT, 0)
		ContextActionService:UnbindAction("FreioDeMao")
	end
	current = nil
	diag.Visible = false
	soltarTudo()
	teclasDrift = {}
	velocidadeEscrita = 0
	player:SetAttribute("CarSpeed", 0)
end

local function onCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
		release()
		local sp = hum.SeatPart
		if sp and sp:IsA("VehicleSeat") then
			bind(sp)
		end
	end)
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

-- Botões na tela ou não (motorista, toque, opção Botões, livro fechado) e o joystick do Roblox ao contrário.
local function atualizarTela()
	local livroAberto = not gui.Enabled
	local quer = Controles.visivel(current ~= nil, modo, prefBotoes)
	local mostrar = quer and not livroAberto
	if mostrar ~= mostrando then
		mostrando = mostrar
		raiz.Visible = mostrar
		player:SetAttribute(Controles.ATRIBUTO, mostrar)
		if not mostrar then
			soltarTudo()
			direcaoToque = 0
			local c = current
			if c then
				pcall(function()
					c.seat.ThrottleFloat = 0
					c.seat.SteerFloat = 0
				end)
			end
		end
	end
	if mostrar then
		escondiPadrao = true
		if GuiService.TouchControlsEnabled then
			pcall(function()
				GuiService.TouchControlsEnabled = false
			end)
		end
	elseif escondiPadrao then
		-- com o livro aberto é ele quem devolve os controles quando fechar
		escondiPadrao = false
		if not livroAberto then
			pcall(function()
				GuiService.TouchControlsEnabled = true
			end)
		end
	end
end

-- toques que acabaram sem aviso (o celular pode perder um evento): soltos; e os presos (Controles.toquePreso)
local function limparToques()
	for _, k in toques.chaves() do
		local st = k.UserInputState
		if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or Controles.toquePreso(st, relogio - (noticias[k] or relogio)) then
			soltar(k)
		end
	end
end

RunService.Heartbeat:Connect(function(dt: number)
	relogio += dt
	atualizarTela()
	local c = current
	if not c then
		return
	end
	local seat = c.seat
	if not seat.Parent then
		release()
		atualizarTela()
		return
	end
	local cf = seat.CFrame
	local vel = seat.AssemblyLinearVelocity
	local speed = vel:Dot(cf.LookVector)
	local arredondada = math.floor(math.abs(speed) + 0.5)
	if arredondada ~= velocidadeEscrita then
		velocidadeEscrita = arredondada
		player:SetAttribute("CarSpeed", arredondada)
	end

	local throttle, steer, driftToque
	if mostrando then
		limparToques()
		local alvo
		throttle, alvo, driftToque = Controles.eixos(toques.estado())
		direcaoToque = Controles.rampaDirecao(direcaoToque, alvo, dt)
		steer = direcaoToque
		-- no assento também (o EfeitosCarro lê dali a fumaça de arrancada/freada e as chamas)
		assentoAlvo, assentoAcelerador, assentoDirecao = seat, throttle, steer
		pcall(escreverAssento)
	else
		throttle, steer, driftToque = seat.ThrottleFloat, seat.SteerFloat, false
	end

	local targetW = FORWARD_SIGN * throttle * c.top / c.radius
	local torque = throttle == 0 and IDLE_TORQUE or c.torque
	for _, m in c.motors do
		m.AngularVelocity = targetW
		m.MotorMaxTorque = torque
	end

	-- escape da Oficina: estalos de fogo quando o motorista tira o pé em alta velocidade
	if #c.estalos > 0 and ultimoAcelerador > 0.5 and throttle <= 0 and speed > ESTALO_VELOCIDADE and os.clock() > proximoEstalo then
		proximoEstalo = os.clock() + 0.6
		for _, e in c.estalos do
			e:Emit(5)
		end
	end
	ultimoAcelerador = throttle

	-- DRIFT: aderência da traseira, atributo para a fumaça, contra-esterço
	local drift = driftToque or next(teclasDrift) ~= nil
	local rapidez = Vector3.new(vel.X, 0, vel.Z).Magnitude
	c.aderencia = Controles.aderenciaTraseira(c.aderencia, drift, rapidez, dt)
	aplicarAderencia(c)
	local perda = Controles.perda(c.aderencia)
	if perda ~= c.perda then
		c.perda = perda
		seat:SetAttribute(Controles.ATRIBUTO_DRIFT, perda)
	end
	steer = math.clamp(steer + Controles.contraEsterco(vel:Dot(cf.RightVector), speed, perda), -1, 1)

	local frac = math.clamp(math.abs(speed) / c.top, 0, 1)
	local maxAngle = Controles.anguloMaximo(frac, perda)
	for _, s in c.servos do
		s.TargetAngle = -steer * maxAngle -- direita = ângulo negativo em torno de +Y
	end
	atualizarDiag(c, steer, speed, drift)
end)

-- Ganchos só para os testes (tests/test_controles.lua marca o script com o atributo "Teste").
if script:GetAttribute("Teste") == true then
	shared.DirecaoTeste = {
		estado = function()
			return { mostrando = mostrando, modo = modo, pref = prefBotoes, atual = current, direcao = direcaoToque, toques = toques.estado(), drift = teclasDrift }
		end,
		gui = gui,
		botoes = botoes,
		diag = diag,
	}
end
