-- Wild Waters: o barco no cliente (Story: WILD-FATIA; WILD-EXPERIENCIA). Sentado no Assento (piloto): roda
-- Shared/ControleBarco no Heartbeat (o servidor deu a posse de rede ao piloto) com o acelerador/leme do VehicleSeat ou,
-- se zerados, o analógico do celular (PlayerModule:GetControls():GetMoveVector(), Experiencia.entradaBarco), e a
-- câmera de perseguição (Experiencia.cameraBarco: nunca no casco nem na água). Piloto ou passageiro: painel com
-- "Sair do barco" (PescaUI/PainelBarco); o servidor põe o personagem no píer ou no convés (Barcos.desembarcar).
-- A pé: guarda da câmera depois do módulo de câmera (Experiencia.guardaCamera: fora dos cascos, acima da água).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local ControleBarco = require(RS.Shared.ControleBarco)
local Experiencia = require(RS.Shared.Experiencia)
local Terreno = require(RS.Shared.Terreno)
local PainelBarco = require(script.Parent:WaitForChild("PescaUI"):WaitForChild("PainelBarco"))
local B, C = Config.BARCO, Config.CAMERA
local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera

local painel = PainelBarco.criar(plr:WaitForChild("PlayerGui"), cam)
local controles = nil
task.spawn(function()
	local pm = plr:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 15)
	if pm then
		local ok, c = pcall(function() return require(pm):GetControls() end)
		if ok then controles = c end
	end
end)
local function vetorAnalogico()
	if not controles then return nil end
	local ok, v = pcall(controles.GetMoveVector, controles)
	return ok and v or nil
end

local barco, seat, hum = nil, nil, nil
local pilotando = false
local conexao = nil
local camCF = nil

local function parar()
	if conexao then conexao:Disconnect() end
	conexao = nil
	if barco and pilotando then ControleBarco.esquecer(barco) end
	if pilotando then
		cam.CameraType = Enum.CameraType.Custom
		if hum then cam.CameraSubject = hum end
		cam.FieldOfView = C.FOV
	end
	barco, seat, pilotando = nil, nil, false
	painel.esconder()
	camCF = nil
end

local function comecar(s, piloto)
	parar()
	seat, barco, pilotando = s, s.Parent, piloto
	painel.mostrar(piloto)
	if not piloto then return end
	cam.CameraType = Enum.CameraType.Scriptable
	conexao = RunService.Heartbeat:Connect(function(dt)
		if not (barco and barco.Parent and barco.PrimaryPart and seat.Occupant == hum) then
			parar()
			return
		end
		if barco:GetAttribute("Piloto") == plr.UserId then
			local acel, leme = Experiencia.entradaBarco(seat.ThrottleFloat, seat.SteerFloat, vetorAnalogico())
			ControleBarco.passo(barco, dt, acel, leme, workspace:GetServerTimeNow())
		end
	end)
end

local function nivelEm(x) return Terreno.nivel(x) or Config.AGUA.NIVEL end

RunService:BindToRenderStep("CameraBarco", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if barco and pilotando and barco.PrimaryPart then
		local casco = barco.PrimaryPart
		local alvo = Experiencia.cameraBarco(casco.CFrame, nivelEm(casco.Position.X), casco.Size)
		local a = 1 - math.exp(-dt * C.SUAVE)
		camCF = camCF and camCF:Lerp(alvo, a) or alvo
		local olho = Experiencia.guardaCamera(camCF.Position, alvo.Position + alvo.LookVector * 10,
			{ Experiencia.caixaCasco(casco.CFrame, casco.Size) }, nivelEm(casco.Position.X))
		cam.CFrame = CFrame.lookAt(olho, olho + camCF.LookVector)
		local v = casco.AssemblyLinearVelocity.Magnitude
		cam.FieldOfView = C.FOV + C.FOV_VEL * math.clamp(v / B.VMAX, 0, 1)
		painel.velocidade.Text = string.format("%d km/h", math.floor(v * 0.28 * 3.6 + 0.5))
		return
	end
	-- a pé (ou passageiro): a câmera padrão não entra no casco (as malhas não colidem) nem desce abaixo da água
	if cam.CameraType ~= Enum.CameraType.Custom then return end
	local ch = plr.Character
	local cabeca = ch and ch:FindFirstChild("Head")
	if not cabeca then return end
	local pos = cam.CFrame.Position
	local caixas = {}
	local pasta = workspace:FindFirstChild("Barcos")
	for _, b in ipairs(pasta and pasta:GetChildren() or {}) do
		local c = b.PrimaryPart
		if c and (c.Position - pos).Magnitude < 40 then table.insert(caixas, Experiencia.caixaCasco(c.CFrame, c.Size)) end
	end
	local novo, mudou = Experiencia.guardaCamera(pos, cabeca.Position, caixas, nivelEm(pos.X))
	if mudou then cam.CFrame = CFrame.lookAt(novo, cam.Focus.Position) end
end)

painel.botao.Activated:Connect(function()
	if hum then
		hum.Sit = false
		hum.Jump = true
	end
end)

local function personagem(ch)
	parar()
	hum = ch:WaitForChild("Humanoid")
	hum.Seated:Connect(function(sentado, s)
		local doBarco = s and s.Parent and s.Parent:GetAttribute("Barco")
		if sentado and doBarco and s.Name == "Assento" and s:IsA("VehicleSeat") then
			comecar(s, true)
		elseif sentado and doBarco and s.Name:sub(1, 10) == "Passageiro" then -- WILD-BARCOS: Passageiro2, 3...
			comecar(s, false)
		elseif not sentado then
			parar()
		end
	end)
end
if plr.Character then personagem(plr.Character) end
plr.CharacterAdded:Connect(personagem)
