-- Camera: a pé é a câmera normal do Roblox; no ônibus é nossa (Story: LASTBUS-DIRECAO). Modos: "roblox" (a pé), "dentro" (passageiro, sem
-- atravessar a lataria), "atras" e "cabine" (motorista), "retrovisor" (olhar para trás), "assiste" (levado pelo vento), "cena" (abertura e fim).
local Cam = { modo = nil, yaw = 0, pitch = 0, dist = 1, cabine = false, tras = false, cena = nil }
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local D = require(script.Parent:WaitForChild("Direcao"))
local C, eu = Config.CAMERA, N.eu
local V3 = Vector3.new

local yawBus, mexeu, posAntes, fov = nil, 0, nil, C.FOV
local tremor = { forca = 0, cai = C.TREME.CAI }
local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
filtro.RespectCanCollide = true

local function difAngulo(a, b) return (a - b + math.pi) % (2 * math.pi) - math.pi end

-- olhar em volta -------------------------------------------------------------------------------------------------------------
local function girar(dx, dy)
	local k = N.config.sensibilidade
	Cam.yaw = Cam.yaw - dx * k
	Cam.pitch = math.clamp(Cam.pitch - dy * k, -1.15, 1.0)
	mexeu = os.clock()
end
local dedo, dedoPos, botaoDireito = nil, nil, false
local analogico = Vector2.new()
local function nossa() return Cam.modo ~= "roblox" and Cam.modo ~= nil end
local function largura() return workspace.CurrentCamera.ViewportSize.X end

function Cam.toqueComeca(i, usado)
	if usado or dedo or not nossa() then return end
	if i.Position.X > largura() * 0.38 or N.dirigindo() then dedo, dedoPos = i, i.Position end
end
function Cam.toqueMove(i)
	if i ~= dedo then return end
	local d = i.Position - dedoPos
	dedoPos = i.Position
	girar(d.X * C.TOQUE, d.Y * C.TOQUE)
end
function Cam.toqueTermina(i) if i == dedo then dedo = nil end end

local function ligarOlhar()
	UIS.InputBegan:Connect(function(i, usado)
		if i.UserInputType == Enum.UserInputType.Touch then Cam.toqueComeca(i, usado) elseif i.UserInputType == Enum.UserInputType.MouseButton2 and nossa() then
			botaoDireito = true
			UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end
	end)
	UIS.InputChanged:Connect(function(i, usado)
		if i.UserInputType == Enum.UserInputType.Touch then Cam.toqueMove(i) elseif i.UserInputType == Enum.UserInputType.MouseMovement then
			if botaoDireito and nossa() then girar(i.Delta.X * C.MOUSE, i.Delta.Y * C.MOUSE) end
		elseif i.UserInputType == Enum.UserInputType.MouseWheel then
			if nossa() and not usado then Cam.dist = math.clamp(Cam.dist - i.Position.Z * 0.08, 0.55, 1.5) end
		elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then
			analogico = Vector2.new(math.abs(i.Position.X) > 0.14 and i.Position.X or 0, math.abs(i.Position.Y) > 0.14 and i.Position.Y or 0)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then Cam.toqueTermina(i) elseif i.UserInputType == Enum.UserInputType.MouseButton2 and botaoDireito then
			botaoDireito = false
			UIS.MouseBehavior = Enum.MouseBehavior.Default
		elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then analogico = Vector2.new() end
	end)
end

--- Sacode a tela: forca em studs, some em C.TREME.CAI segundos. Respeita a opção do jogador.
function Cam.tremer(forca) tremor.forca = math.max(tremor.forca, forca) end

-- modos ----------------------------------------------------------------------------------------------------------------------
local function escolher()
	if Cam.cena then return "cena" end
	if N.meu("Perdido") then return "assiste" end
	if not N.onibus() then return "roblox" end
	if N.dentro() then
		if Cam.tras then return "retrovisor" end
		if N.dirigindo() then return Cam.cabine and "cabine" or "atras" end
		return "dentro"
	end
	return "roblox"
end

local semCorpo = nil
--- Some com o meu corpo quando a câmera entra nele.
local function corpoTransparente(sim)
	if semCorpo == sim then return end
	semCorpo = sim
	local ch = N.corpo()
	for _, p in ipairs(ch and ch:GetDescendants() or {}) do
		if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier = sim and 1 or 0 end
	end
end

local function trocar(novo)
	local cam = workspace.CurrentCamera
	local antes = Cam.modo
	Cam.modo = novo
	yawBus, posAntes = nil, nil
	corpoTransparente(false)
	if novo == "roblox" then
		if botaoDireito then
			botaoDireito = false
			UIS.MouseBehavior = Enum.MouseBehavior.Default
		end
		dedo = nil
		cam.CameraType = Enum.CameraType.Custom
		local _, _, hum = N.corpo()
		if hum then cam.CameraSubject = hum end
	else
		cam.CameraType = Enum.CameraType.Scriptable
		if antes ~= "retrovisor" and novo ~= "retrovisor" then
			local b = N.onibus()
			if novo == "dentro" and b then -- começa olhando para onde eu já olhava
				local l = b.chassi.CFrame:VectorToObjectSpace(cam.CFrame.LookVector)
				Cam.yaw, Cam.pitch = math.atan2(-l.X, -l.Z), -0.18
			else
				Cam.yaw, Cam.pitch = 0, 0
			end
		end
	end
	N.avisar("camera", novo, antes)
end

local function filtrar(b)
	local t = { b and b.modelo }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(t, p.Character) end
	end
	filtro.FilterDescendantsInstances = t
end

local function volta(dt, espera, taxa) -- solta o dedo e a câmera volta sozinha para a frente
	if os.clock() - mexeu > espera then
		local k = math.min(1, dt * taxa)
		Cam.yaw = Cam.yaw - difAngulo(Cam.yaw, 0) * k
		Cam.pitch = Cam.pitch - Cam.pitch * k
	end
end

local BAIXO, ALTO = 0.08, 1.35 -- inclinações da câmera de fora: rente ao teto do ônibus e quase por cima
local teto = ALTO -- até onde a câmera pode subir agora: debaixo de uma cobertura ela desce, em vez de grudar no ônibus
--- Por fora, atrás do ônibus.
local function atras(b, dt, o)
	local look = b.chassi.CFrame.LookVector
	local alvo = math.atan2(-look.X, -look.Z)
	yawBus = yawBus and yawBus + difAngulo(alvo, yawBus) * math.min(1, dt * 5.5) or alvo
	local dist = math.clamp(o.dist * Cam.dist, C.ATRAS.perto, C.ATRAS.longe)
	local quer = math.clamp(0.36 - Cam.pitch * 0.9, BAIXO, ALTO)
	local centro = b.chassi.Position + V3(0, 3.2, 0)
	local olho = centro + V3(0, 3, 0)
	local function mede(cima)
		local pos = centro + (CFrame.Angles(0, yawBus + Cam.yaw, 0) * CFrame.Angles(-cima, 0, 0)):VectorToWorldSpace(V3(0, 0, dist))
		return pos, workspace:Raycast(olho, pos - olho, filtro)
	end
	local _, bate = mede(quer)
	local cabe = ALTO
	if bate then
		local livre, preso, melhor = nil, quer, bate.Distance
		for k = 1, 4 do
			local c = quer + (BAIXO - quer) * k / 4
			local _, outra = mede(c)
			if not outra then livre = c break end
			preso = c
			if outra.Distance > melhor + 2 then cabe, melhor = c, outra.Distance end
		end
		if livre then -- a maior altura que ainda passa por baixo, sem degrau
			for _ = 1, 3 do
				local c = (livre + preso) / 2
				local _, outra = mede(c)
				if outra then preso = c else livre = c end
			end
			cabe = livre
		end
	end
	teto = cabe < teto and cabe or math.min(cabe, teto + dt * 0.9)
	local pos
	pos, bate = mede(math.min(quer, teto))
	if bate then pos = bate.Position + (centro - pos).Unit * 1.5 end
	local mira = centro + V3(0, o.mira or 4, 0) + V3(-math.sin(yawBus + Cam.yaw), 0, -math.cos(yawBus + Cam.yaw)) * 6
	return CFrame.lookAt(pos, mira)
end

--- Passageiro: terceira pessoa que nunca sai do salão.
local function dentro(b, _)
	local ch = N.corpo()
	local cab = ch and ch:FindFirstChild("Head")
	local cf = b.chassi.CFrame
	local foco = cab and cf:PointToObjectSpace(cab.Position) or V3(0, 3, 0)
	foco = foco + V3(0, 0.35, 0)
	local rot = CFrame.Angles(0, Cam.yaw, 0) * CFrame.Angles(Cam.pitch, 0, 0)
	local d = C.DENTRO
	local vai = rot:VectorToWorldSpace(V3(0.9, d.alto * 0.35, math.clamp(d.dist * Cam.dist, d.perto, d.longe)))
	local cx = d.caixa
	local t, y0, y1 = 1, cx[2] - 6.8, cx[3] - 6.8 -- a caixa vem na altura do chão; o chassi tem a origem no centro
	local function corta(p, v, a, z)
		if v > 1e-4 then t = math.min(t, (z - p) / v) elseif v < -1e-4 then t = math.min(t, (a - p) / v) end
	end
	corta(foco.X, vai.X, -cx[1], cx[1])
	corta(foco.Y, vai.Y, y0, y1)
	corta(foco.Z, vai.Z, cx[4], cx[5])
	t = math.max(0.02, t)
	local pos = foco + vai * t
	corpoTransparente((vai * t).Magnitude < 1.9)
	return cf * (CFrame.new(pos) * rot)
end

local function cabine(b, dt)
	local c = C.CABINE
	if os.clock() - mexeu > 1.1 and math.abs(D.v) > 3 then
		local k = math.min(1, dt * c.volta * 2.2)
		Cam.yaw, Cam.pitch = Cam.yaw - difAngulo(Cam.yaw, 0) * k, Cam.pitch - (Cam.pitch + 0.02) * k
	end
	Cam.yaw = math.clamp(difAngulo(Cam.yaw, 0), -2.3, 2.3)
	corpoTransparente(true)
	local base = b.carroceria.CFrame
	return base * CFrame.new(c.x, c.y - 6.8, c.z) * CFrame.Angles(0, Cam.yaw - D.volante * 0.16, 0) * CFrame.Angles(math.clamp(Cam.pitch, -0.8, 0.6) - 0.03, 0, 0)
end

--- Treme conforme o vento do Devorador, batidas e o motor ligado.
local function sacudir(cf, dt)
	tremor.forca = math.max(0, tremor.forca - tremor.forca * math.min(1, dt * tremor.cai) - dt * 0.02)
	if not N.config.tremor then return cf end
	local f = tremor.forca + N.T.vento * C.TREME.TORNADO
	if N.dentro() and N.bus("Motor") then f = f + C.TREME.MOTOR * (1 + math.abs(D.velocidade()) / 30) end
	if f < 0.004 then return cf end
	local t = os.clock() * 11
	return cf * CFrame.new(math.noise(t, 0, 1) * f, math.noise(0, t, 7) * f, 0) * CFrame.Angles(math.noise(t, 9, 3) * f * 0.02, math.noise(3, t, 5) * f * 0.02, math.noise(5, 2, t) * f * 0.03)
end

--- Depois da câmera do Roblox, a cada quadro.
function Cam.passo(dt)
	local cam = workspace.CurrentCamera
	local b = N.onibus()
	local m = escolher()
	if m ~= Cam.modo then trocar(m) end
	if analogico.X ~= 0 or analogico.Y ~= 0 then
		if nossa() then girar(analogico.X * C.CONTROLE * dt, -analogico.Y * C.CONTROLE * dt * 0.8) end
	end
	local cf
	local querFov = C.FOV
	if m == "cena" then
		local f
		cf, f = Cam.cena(dt, cam)
		querFov = f or querFov
	elseif m == "roblox" then
		cf = cam.CFrame
	elseif m == "cabine" then
		cf = cabine(b, dt)
		querFov = C.CABINE.fov
	elseif m == "retrovisor" then
		cf = b.chassi.CFrame * CFrame.new(0, 4.4, 22) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0.02, 0, 0)
		corpoTransparente(false)
		querFov = 62
	elseif m == "dentro" then
		cf = dentro(b, dt)
	else
		filtrar(b)
		if m == "assiste" then
			if b then
				cf = atras(b, dt, C.ASSISTE)
				if os.clock() - mexeu > 4 then Cam.yaw = Cam.yaw + dt * 0.12 end
			else
				cf = cam.CFrame
			end
		else
			volta(dt, 1.6, C.ATRAS.volta)
			cf = atras(b, dt, C.ATRAS)
			querFov = C.FOV + (N.config.tremor and C.FOV_CORRIDA * math.clamp(D.v / Config.ONIBUS.VMAX, 0, 1) or 0)
		end
	end
	if m ~= "roblox" then
		if posAntes and m == "atras" then -- amacia a batida da câmera em parede
			local d = cf.Position - posAntes
			if d.Magnitude > 9 and d.Magnitude < 60 then cf = CFrame.new(posAntes + d * math.min(1, dt * 14)) * cf.Rotation end
		end
		posAntes = cf.Position
	end
	fov = fov + (querFov - fov) * math.min(1, dt * 6)
	if math.abs(cam.FieldOfView - fov) > 0.02 then cam.FieldOfView = fov end
	local pronto = sacudir(cf, dt)
	if m ~= "roblox" or pronto ~= cf then cam.CFrame = pronto end
	if m ~= "roblox" then cam.Focus = CFrame.new(b and b.chassi.Position or pronto.Position + pronto.LookVector * 12) end -- (colado na câmera, o Roblox apagaria o meu corpo)
end

function Cam.trocar()
	if N.dirigindo() then
		Cam.cabine = not Cam.cabine
		Cam.yaw, Cam.pitch = 0, 0
	else
		Cam.dist = Cam.dist > 1.2 and 0.6 or Cam.dist + 0.35
	end
end

function Cam.iniciar()
	ligarOlhar()
	N.ouvir("acao", function(nome, comecou)
		if nome == "camera" and comecou then Cam.trocar() elseif nome == "tras" then Cam.tras = comecou == true end
	end)
	N.ouvir("bordo", function() Cam.tras = false end)
	eu.CharacterAdded:Connect(function() semCorpo = nil end)
	eu.CameraMaxZoomDistance = 24
end
Cam._girar = girar
Cam._runService = RunService

return Cam
