-- Wild Waters: o piloto do barco (cliente). Story: WILD-FATIA.
-- Sentado no Assento de um barco: roda Shared/ControleBarco no Heartbeat (o servidor deu a posse de rede ao piloto),
-- câmera de perseguição em terceira pessoa, botão "Sair do barco" (celular e PC) e velocímetro.
-- Controles: o VehicleSeat recebe WASD/setas, o analógico do celular e o gamepad pelo PlayerModule padrão.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local ControleBarco = require(RS.Shared.ControleBarco)
local B, C = Config.BARCO, Config.CAMERA
local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera

-- UI: botão Sair do barco + velocidade
local gui = Instance.new("ScreenGui")
gui.Name = "BarcoUI"
gui.ResetOnSpawn = false
gui.Enabled = false
local painel = Instance.new("Frame")
painel.AnchorPoint = Vector2.new(1, 0)
painel.Position = UDim2.new(1, -16, 0.18, 0)
painel.Size = UDim2.fromOffset(190, 118)
painel.BackgroundTransparency = 1
painel.Parent = gui
local vel = Instance.new("TextLabel")
vel.Name = "Velocidade"
vel.Size = UDim2.new(1, 0, 0, 40)
vel.BackgroundColor3 = Color3.fromRGB(18, 32, 30)
vel.BackgroundTransparency = 0.35
vel.TextColor3 = Color3.fromRGB(236, 244, 236)
vel.Font = Enum.Font.GothamBold
vel.TextScaled = true
vel.Text = "0 km/h"
vel.Parent = painel
local botao = Instance.new("TextButton")
botao.Name = "Sair"
botao.Position = UDim2.new(0, 0, 0, 50)
botao.Size = UDim2.new(1, 0, 0, 64)
botao.BackgroundColor3 = Color3.fromRGB(196, 120, 52)
botao.TextColor3 = Color3.fromRGB(255, 255, 255)
botao.Font = Enum.Font.GothamBold
botao.TextScaled = true
botao.Text = "Sair do barco"
botao.Parent = painel
for _, o in ipairs({ vel, botao }) do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = o
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = o
end
gui.Parent = plr:WaitForChild("PlayerGui")

local barco, seat, hum = nil, nil, nil
local conexao = nil
local camCF = nil

local function parar()
	if conexao then conexao:Disconnect() end
	conexao = nil
	if barco then ControleBarco.esquecer(barco) end
	barco, seat = nil, nil
	gui.Enabled = false
	cam.CameraType = Enum.CameraType.Custom
	if hum then cam.CameraSubject = hum end
	cam.FieldOfView = C.FOV
	camCF = nil
end

local function comecar(s)
	parar()
	seat = s
	barco = s.Parent
	gui.Enabled = true
	cam.CameraType = Enum.CameraType.Scriptable
	conexao = RunService.Heartbeat:Connect(function(dt)
		if not (barco and barco.Parent and barco.PrimaryPart and seat.Occupant == hum) then
			parar()
			return
		end
		if barco:GetAttribute("Piloto") == plr.UserId then
			ControleBarco.passo(barco, dt, seat.ThrottleFloat, seat.SteerFloat, workspace:GetServerTimeNow())
		end
	end)
end

RunService:BindToRenderStep("CameraBarco", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not (barco and barco.PrimaryPart) then return end
	local casco = barco.PrimaryPart
	local cf = casco.CFrame
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	look = look.Magnitude > 1e-3 and look.Unit or Vector3.new(0, 0, -1)
	local pos = cf.Position
	local alvo = CFrame.lookAt(pos - look * C.ATRAS + Vector3.new(0, C.ALTURA, 0), pos + look * C.OLHAR_FRENTE + Vector3.new(0, 1.5, 0))
	local a = 1 - math.exp(-dt * C.SUAVE)
	camCF = camCF and camCF:Lerp(alvo, a) or alvo
	cam.CFrame = camCF
	local v = casco.AssemblyLinearVelocity.Magnitude
	cam.FieldOfView = C.FOV + C.FOV_VEL * math.clamp(v / B.VMAX, 0, 1)
	vel.Text = string.format("%d km/h", math.floor(v * 0.28 * 3.6 + 0.5))
end)

botao.Activated:Connect(function()
	if hum then
		hum.Sit = false
		hum.Jump = true
	end
end)

local function personagem(ch)
	parar()
	hum = ch:WaitForChild("Humanoid")
	hum.Seated:Connect(function(sentado, s)
		if sentado and s and s.Name == "Assento" and s:IsA("VehicleSeat") and s.Parent and s.Parent:GetAttribute("Barco") then
			comecar(s)
		elseif not sentado then
			parar()
		end
	end)
end
if plr.Character then personagem(plr.Character) end
plr.CharacterAdded:Connect(personagem)
