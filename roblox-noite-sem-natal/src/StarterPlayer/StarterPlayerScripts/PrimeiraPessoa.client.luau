-- NOITE SEM NATAL: primeira pessoa no cliente (Story: NOITE-MEDO, pedido do dono). O servidor trava o CameraMode
-- (Shared/Camera); aqui: a mão segurando a lanterna na frente da câmera (a luz sai da lanterna e segue o olhar, para
-- cima e para baixo), balanço da cabeça andando/correndo com os passos no ritmo, respiração, FOV que encolhe com ele
-- perto, falha da luz com pouca bateria. Só na câmera "primeira" (Cliente.client publica CameraAtual).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Camera = require(Shared:WaitForChild("Camera"))
local Ids = require(Shared:WaitForChild("Ids"))
local eu = Players.LocalPlayer
local cam = workspace.CurrentCamera
local LT, AT = Config.LANTERNA, Config.ATMOSFERA

-- a mão com a lanterna (Parts locais dentro da câmera: só eu vejo)
local vm = Instance.new("Model")
vm.Name = "MaoLanterna"
local function parte(nome, tam, cor, mat, forma)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = nome, tam, cor, mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if forma then p.Shape = forma end
	p.Parent = vm
	return p
end
local manga = parte("Manga", Vector3.new(0.5, 0.5, 1.5), Color3.fromRGB(60, 40, 44), Enum.Material.Fabric)
local mao = parte("Mao", Vector3.new(0.42, 0.42, 0.5), Color3.fromRGB(234, 190, 160))
local corpo = parte("Lanterna", Vector3.new(1.1, 0.3, 0.3), Color3.fromRGB(28, 28, 32), Enum.Material.Metal, Enum.PartType.Cylinder)
local lente = parte("Lente", Vector3.new(0.06, 0.36, 0.36), Color3.fromRGB(255, 240, 210), Enum.Material.Glass, Enum.PartType.Cylinder)
local luz = Instance.new("SpotLight")
luz.Name, luz.Face, luz.Range, luz.Angle, luz.Brightness, luz.Shadows = "LuzMao", Enum.NormalId.Right, LT.ALCANCE, LT.ANGULO, LT.BRILHO, true
luz.Color = Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3])
luz.Parent = lente
local halo = Instance.new("SpotLight")
halo.Name, halo.Face, halo.Range, halo.Angle, halo.Brightness, halo.Shadows = "HaloMao", Enum.NormalId.Right, LT.HALO.ALCANCE, LT.HALO.ANGULO, LT.HALO.BRILHO, false
halo.Color = luz.Color
halo.Parent = lente
vm.Parent = cam

local passo = Instance.new("Sound")
passo.Name = "PassoNeve"
passo.SoundId = (Ids.sons.passos_jogador or 0) ~= 0 and ("rbxassetid://" .. Ids.sons.passos_jogador) or ""
passo.Volume = 0.45
passo.SoundGroup = SoundService:FindFirstChild("Efeitos")
passo.Parent = SoundService

local fase, t, fov = 0, 0, AT.FOV
local function pisca(bateria, reduzir)
	if not bateria or bateria >= LT.PISCA_BATERIA then return 1 end
	local fraco = 1 - bateria / LT.PISCA_BATERIA
	if reduzir then return 0.8 + 0.2 * math.sin(t * 2) end -- "Reduzir sustos": sem estrobo
	return (math.random() < 0.06 * fraco) and 0.1 or (0.85 + 0.15 * math.sin(t * 13 + math.sin(t * 3) * 4))
end

RunService:BindToRenderStep("PrimeiraPessoa", Enum.RenderPriority.Camera.Value + 2, function(dt)
	t += dt
	local qual = eu:GetAttribute("CameraAtual") or "primeira"
	local primeira = qual == "primeira" and cam.CameraType == Enum.CameraType.Custom
	local ch = eu.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local ligada = eu:GetAttribute("Lanterna") == true
	local reduzir = eu:GetAttribute("CfgReduzir") == true
	-- passos no ritmo do balanço (o som padrão de corrida fica mudo)
	local vel, correndo = 0, eu:GetAttribute("Correndo") == true
	if hrp and hum then
		local rs = hrp:FindFirstChild("Running")
		if rs and rs:IsA("Sound") then rs.Volume = 0 end
		vel = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
		if hum.FloorMaterial == Enum.Material.Air then vel = 0 end
		local antes = fase
		fase = (fase + vel * dt * (2 * math.pi / 8.4)) % (math.pi * 200) -- um passo a cada 4,2 studs
		if vel > 1 and math.floor(fase / math.pi) ~= math.floor(antes / math.pi) and passo.SoundId ~= "" then
			passo.PlaybackSpeed = (correndo and 1.05 or 0.9) + math.random() * 0.2
			passo:Play()
		end
	end
	-- a luz da cabeça (replicada para os outros) fica local na mão em primeira pessoa
	local cab = ch and ch:FindFirstChild("Head")
	for _, n in ipairs({ "Lanterna", "LanternaHalo" }) do
		local l = cab and cab:FindFirstChild(n)
		if l then l.Enabled = ligada and not primeira end
	end
	local f = pisca(eu:GetAttribute("Bateria"), reduzir)
	luz.Enabled, halo.Enabled = ligada and primeira, ligada and primeira
	luz.Brightness, halo.Brightness = LT.BRILHO * f, LT.HALO.BRILHO * f
	lente.Material = (ligada and f > 0.3) and Enum.Material.Neon or Enum.Material.Glass
	-- lanterna dos colegas falhando com pouca bateria (só o brilho, local)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= eu and p.Character and p.Character:FindFirstChild("Head") then
			local l = p.Character.Head:FindFirstChild("Lanterna")
			if l then l.Brightness = LT.BRILHO * pisca(p:GetAttribute("Bateria"), reduzir) end
		end
	end
	-- FOV encolhe com ele perto
	local s = workspace:FindFirstChild("Sombra")
	local d = s and s.Parent and (s:GetPivot().Position - cam.CFrame.Position).Magnitude or math.huge
	local alvoFov = AT.FOV
	if primeira or qual == "caido" then alvoFov = AT.FOV - (AT.FOV - AT.FOV_PERTO) * math.clamp(1 - d / AT.FOV_DIST, 0, 1) end
	fov += (alvoFov - fov) * math.min(1, dt * 3)
	if not Camera.ROTEIRO[qual] then cam.FieldOfView = fov end
	if not primeira then
		vm.Parent = nil
		return
	end
	-- balanço da cabeça + respiração (mais forte com a tensão e correndo)
	local tens = (workspace:GetAttribute("Tensao") or 0) / 100
	local bob = Camera.balanco(fase, vel, correndo)
	local resp = AT.RESPIRAR * (1 + tens * 1.5 + (correndo and 1.5 or 0))
	cam.CFrame = cam.CFrame * CFrame.new(bob) * CFrame.Angles(math.sin(t * 1.4) * resp, math.sin(t * 0.7) * resp * 0.6, 0)
	-- a mão: canto de baixo à direita, atrasada no balanço
	vm.Parent = cam
	local base = cam.CFrame * CFrame.new(0.95 + bob.X * 2, -0.95 + bob.Y * 1.5, -1.7) * CFrame.Angles(0.05, 0.06, 0)
	manga.CFrame = base * CFrame.new(0.15, -0.12, 0.85)
	mao.CFrame = base * CFrame.new(0, 0, 0)
	corpo.CFrame = base * CFrame.new(0, 0.2, -0.45) * CFrame.Angles(0, math.pi / 2, 0)
	lente.CFrame = base * CFrame.new(0, 0.2, -1.02) * CFrame.Angles(0, math.pi / 2, 0)
	local cor = ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm"))
	if cor and cor:IsA("BasePart") then mao.Color = cor.Color end
end)
