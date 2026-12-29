-- NOITE SEM NATAL: o Sombra no cliente (Story: NOITE-FATIA): animação procedural dos 50 ossos (Bone.Transform, Shared/
-- AnimSombra), máscaras e saco presos aos ossos Head/UpperTorso, olhos pulsando na perseguição, sino mais rápido quando
-- ele corre. Sequência "pegou" (NOITE-PEGOU): agarrar/morder/soltar pelo atributo PegarFase. Longe da câmera anima menos vezes; muito longe, não anima.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local A = require(RS:WaitForChild("Shared"):WaitForChild("AnimSombra"))
local Config = require(RS.Shared:WaitForChild("Config"))
local AG = Config.SOMBRA.AGACHAR
local cam = workspace.CurrentCamera
-- NOITE-SOMBRA-V3: presença (espasmos, estátua, cabeça que inclina, garras, rastejar, sons no corpo, sussurro, lanterna)
local P = require(RS.Shared:WaitForChild("Presenca"))
local PC = Config.PRESENCA
A.TORTO, A.RASTEJO_BOB = PC.TORTO, PC.RASTEJAR.BOB
local Players = game:GetService("Players")
local rnd = Random.new()
local function rng() return rnd:NextNumber() end
local sons, tq, proxTique, est, eraImovel, tObs, inclSinal, proxDedos = {}, nil, 0, nil, false, 0, 1, 0
local lanterna, brilhoBase, raioVisto = nil, nil, RaycastParams.new()
raioVisto.FilterType = Enum.RaycastFilterType.Exclude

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
	if corpo then
		sons = P.montarSons(corpo, PC, Ids.sons)
		for _, k in ipairs({ "Respirar", "Correntes" }) do
			local x = sons[k]
			if x then
				x.SoundGroup = game:GetService("SoundService"):FindFirstChild("Efeitos")
				x.TimePosition = math.random() * 3
				x:Play()
			end
		end
	end
	tq, est, tObs = nil, nil, 0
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
	local estado = m:GetAttribute("Estado")
	local modo = A.modo(estado, vel, m:GetAttribute("Acao"), m:GetAttribute("Rastejar") == true)
	local agora = os.clock()
	local cabecaOsso = ossos.Head and ossos.Head.osso
	local hpos = cabecaOsso and cabecaOsso.TransformedWorldCFrame.Position or m:GetPivot().Position + Vector3.new(0, 8, 0)
	-- sussurro: perto e sem ser visto (fora do cone da câmera ou atrás de parede)
	local camPos = cam.CFrame.Position
	local distCam = (hpos - camPos).Magnitude
	local visto = P.naVista(camPos, cam.CFrame.LookVector, hpos, PC.SUSSURRO.COS_VISTO)
	if visto and distCam < PC.SUSSURRO.RAIO then
		raioVisto.FilterDescendantsInstances = { m, Players.LocalPlayer.Character }
		local hit = workspace:Raycast(camPos, hpos - camPos, raioVisto)
		if hit then visto = false end
	end
	P.atualizarSussurro(sons.Sussurro, distCam, visto, PC)
	if sons.Respirar then sons.Respirar.Volume = m:GetAttribute("Silencioso") and 0.2 or PC.SONS.RESPIRAR * (estado == "CHASE" and 1.4 or 1) end
	-- lanterna: piscando quando ele está no cone; as rachaduras da máscara "acendem"
	local ch = Players.LocalPlayer.Character
	local cab = ch and ch:FindFirstChild("Head")
	local l = cab and cab:FindFirstChild("Lanterna")
	if l ~= lanterna then
		if lanterna and brilhoBase then lanterna.Brightness = brilhoBase end
		lanterna, brilhoBase = l, l and l.Brightness or nil
	end
	local luzM = m:FindFirstChild("LuzMascara", true)
	local naLuz = l and l.Enabled and P.naLanterna(cab.Position, cam.CFrame.LookVector, hpos, l.Angle, l.Range * PC.LUZ.LANTERNA.ALCANCE)
	if l and brilhoBase then l.Brightness = naLuz and brilhoBase * P.piscar(t, PC) or brilhoBase end
	if luzM then luzM.Brightness = naLuz and PC.LUZ.MASCARA.BRILHO * (0.6 + 0.4 * math.sin(t * 5)) or 0 end
	local hl = m:FindFirstChild("Contorno")
	if hl then hl.OutlineTransparency = distCam < 22 and 1 or PC.LUZ.CONTORNO.TRANSP end
	-- estátua: parado, às vezes fica PERFEITAMENTE imóvel e volta de uma vez com um estalo
	local quieto = A.QUIETO[modo] and vel < 0.5
	if quieto then
		if not est or agora >= est.fim then est = P.novaEstatua(rng, PC, agora) end
	else
		est = nil
	end
	local imovel = quieto and P.imovel(est, agora)
	if imovel then
		eraImovel = true
		return -- nenhum osso se mexe (nem a respiração)
	end
	if eraImovel then
		eraImovel = false
		proxTique = agora -- volta de estalo
	end
	-- espasmos stop-motion
	if agora >= proxTique then
		tq = P.novoTique(rng, PC, agora)
		proxTique = agora + P.proximoTique(rng, PC, estado == "CHASE")
		local som = tq.alvo == "dedos" and sons.Dedos or sons.Estalo
		if som then
			som.PlaybackSpeed = 0.85 + rng() * 0.4
			som:Play()
		end
	end
	-- cabeça que inclina devagar enquanto te observa
	local frente = m:GetPivot().LookVector
	if (quieto or modo == "andar") and P.observando(hpos, frente, camPos, PC) then
		if tObs <= 0 then inclSinal = rng() < 0.5 and -1 or 1 end
		tObs += d
	else
		tObs = math.max(0, tObs - 2 * d)
	end
	local tambor = nil
	if quieto then
		tambor = { P.tamborilar(t, 1, PC), P.tamborilar(t, 2, PC), P.tamborilar(t, 3, PC), P.tamborilar(t, 4, PC) }
		if agora >= proxDedos and sons.Dedos then
			proxDedos = agora + 4 / PC.TAMBORILAR.VEL
			sons.Dedos.PlaybackSpeed = 1.1 + rng() * 0.2
			sons.Dedos:Play()
		end
	end
	local k = nil
	if modo == "rastejar" then k = vel > 0.5 and 1 or 0 end
	if A.PEGOU[modo] then
		local CP = Config.PEGOU
		local dur = ({ agarrar = CP.AGARRAR, morder = CP.MORDER, soltar = CP.SOLTAR })[modo]
		k = (workspace:GetServerTimeNow() - (m:GetAttribute("PegarFase") or 0)) / dur
	end
	local pose, raiz = A.pose(modo, fase, t, k)
	A.presenca(pose, tq, P.tiqueK(tq, agora), P.inclinacao(tObs, PC) * inclSinal, tambor)
	A.agachar(pose, raiz, m:GetAttribute("Agachar") or 0, AG.MAX)
	aplicar(pose, raiz)
	for _, s in ipairs(segue) do
		if s.parte.Transparency < 1 or s.parte.Name:sub(1, 4) == "Saco" then s.parte.CFrame = s.osso.TransformedWorldCFrame * s.off end
	end
	local olhos = m:FindFirstChild("LuzOlhos", true)
	if olhos then olhos.Brightness = estado == "CHASE" and PC.LUZ.OLHOS.CACA + math.sin(t * 9) * 1.0 or PC.LUZ.OLHOS.BRILHO end
	local sino = m:FindFirstChild("Sino", true)
	if sino then
		-- NOITE-MEDO: o sino acelera no aviso da arrancada (atributo Sino) e fica mudo nas aparições (Silencioso)
		sino.PlaybackSpeed = (0.9 + math.min(vel, 18) / 40) * (m:GetAttribute("Sino") or 1)
		sino.Volume = m:GetAttribute("Silencioso") and 0 or 0.9
	end
end)
