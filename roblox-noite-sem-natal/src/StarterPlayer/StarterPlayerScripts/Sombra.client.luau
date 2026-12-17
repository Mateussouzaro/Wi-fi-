-- NOITE SEM NATAL: o Sombra no cliente (Story: NOITE-FATIA): animação procedural dos 50 ossos (Bone.Transform, Shared/
-- AnimSombra), máscaras e saco presos aos ossos Head/UpperTorso, olhos pulsando na perseguição, sino mais rápido quando
-- ele corre. Sequência "pegou" (NOITE-PEGOU): agarrar/morder/soltar pelo atributo PegarFase. Longe da câmera anima menos vezes; muito longe, não anima.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local A = require(RS:WaitForChild("Shared"):WaitForChild("AnimSombra"))
local Config = require(RS.Shared:WaitForChild("Config"))
local AG = Config.SOMBRA.AGACHAR
local cam = workspace.CurrentCamera

local Ids = require(RS.Shared:WaitForChild("Ids"))
local m, ossos, eixosLocais, raizOsso, segue, fase, t, acum = nil, {}, {}, nil, {}, 0, 0, 0
local passos = nil

local function preparar(modelo)
	m, ossos, segue, eixosLocais = modelo, {}, {}, {}
	local piv = modelo:GetPivot()
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("Bone") then
			d.Transform = CFrame.new()
			ossos[d.Name] = { osso = d, rest = piv:ToObjectSpace(d.WorldCFrame) }
		end
	end
	raizOsso = ossos.HumanoidRootPart
	-- passos pesados na neve: som 3D no corpo dele (cada cliente toca o seu; mais alto quanto mais perto)
	local corpo = modelo:FindFirstChild("RootPart", true) or modelo:FindFirstChildWhichIsA("BasePart", true)
	local id = Ids.sons.passos_sombra or 0
	if corpo and id ~= 0 then
		passos = Instance.new("Sound")
		passos.Name = "PassosSombra"
		passos.SoundId = "rbxassetid://" .. id
		passos.Volume, passos.RollOffMinDistance, passos.RollOffMaxDistance = 1, 8, 150
		pcall(function() passos.RollOffMode = Enum.RollOffMode.InverseTapered end)
		passos.SoundGroup = game:GetService("SoundService"):FindFirstChild("Efeitos")
		passos.Parent = corpo
	end
	for _, d in ipairs(modelo:GetDescendants()) do
		local nome = d:IsA("BasePart") and d:GetAttribute("SegueOsso")
		local o = nome and ossos[nome]
		if o then table.insert(segue, { parte = d, osso = o.osso, off = o.osso.WorldCFrame:ToObjectSpace(d.CFrame) }) end
	end
end

local function aplicar(pose, raiz)
	local acc = {}
	for _, r in ipairs(pose) do
		local o = ossos[r[1]]
		if o then
			local eixo = o.rest:VectorToObjectSpace(r[2])
			acc[r[1]] = (acc[r[1]] or CFrame.new()) * CFrame.fromAxisAngle(eixo, r[3])
		end
	end
	for nome, o in pairs(ossos) do o.osso.Transform = acc[nome] or CFrame.new() end
	if raizOsso then
		local up = raizOsso.rest:VectorToObjectSpace(Vector3.new(0, raiz.bob, 0))
		local giro = CFrame.fromAxisAngle(raizOsso.rest:VectorToObjectSpace(Vector3.new(0, 1, 0)), raiz.giro)
		raizOsso.osso.Transform = CFrame.new(up) * giro * (acc.HumanoidRootPart or CFrame.new())
	end
end

RunService.RenderStepped:Connect(function(dt)
	if not m or not m.Parent then
		local s = workspace:FindFirstChild("Sombra")
		if s and s:FindFirstChildWhichIsA("BasePart", true) then preparar(s) else return end
	end
	local dist = (m:GetPivot().Position - cam.CFrame.Position).Magnitude
	if dist > 260 then return end
	acum += dt
	local passo = dist > 90 and 1 / 20 or 0
	if acum < passo then return end
	local d = acum
	acum = 0
	t += d
	local vel = m:GetAttribute("Vel") or 0
	local antes = fase
	fase = A.avancar(fase, vel, d)
	-- um passo a cada meio ciclo do andar
	if passos and vel > 0.5 and math.floor(fase / math.pi) ~= math.floor(antes / math.pi) then
		passos.PlaybackSpeed = 0.85 + math.random() * 0.2
		passos:Play()
	end
	local modo = A.modo(m:GetAttribute("Estado"), vel, m:GetAttribute("Acao"))
	local k = nil
	if A.PEGOU[modo] then
		local CP = Config.PEGOU
		local dur = ({ agarrar = CP.AGARRAR, morder = CP.MORDER, soltar = CP.SOLTAR })[modo]
		k = (workspace:GetServerTimeNow() - (m:GetAttribute("PegarFase") or 0)) / dur
	end
	local pose, raiz = A.pose(modo, fase, t, k)
	A.agachar(pose, raiz, m:GetAttribute("Agachar") or 0, AG.MAX)
	aplicar(pose, raiz)
	for _, s in ipairs(segue) do
		if s.parte.Transparency < 1 or s.parte.Name:sub(1, 4) == "Saco" then s.parte.CFrame = s.osso.TransformedWorldCFrame * s.off end
	end
	local olhos = m:FindFirstChild("LuzOlhos", true)
	if olhos then olhos.Brightness = m:GetAttribute("Estado") == "CHASE" and 2.6 + math.sin(t * 9) * 1.2 or 1.8 end
	local sino = m:FindFirstChild("Sino", true)
	if sino then
		-- NOITE-MEDO: o sino acelera no aviso da arrancada (atributo Sino) e fica mudo nas aparições (Silencioso)
		sino.PlaybackSpeed = (0.9 + math.min(vel, 18) / 40) * (m:GetAttribute("Sino") or 1)
		sino.Volume = m:GetAttribute("Silencioso") and 0 or 0.9
	end
end)
