-- PrimeiraPessoa: a minha mão com a lanterna e o feixe de luz, e a outra com o megafone (Story: FACELESS-SISTEMAS, FACELESS-MEGAFONE). O braço é cópia do avatar da pessoa (com a manga da
-- roupa); a lanterna é a do kit. A luz sai da lente e mira onde a câmera olha, com um atraso curto que dá peso; pouca bateria faz falhar.
-- Não escreve na câmera (o dono é CameraControle): roda depois dela e só lê.
local PP = { forca = 1, sobe = 0, sobeMega = 0, luzMega = function() return 0 end }
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local LojaRegra = require(Shared:WaitForChild("LojaRegra"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local M, MM, LT, eu = Config.MAO, Config.MEGAFONE.MAO, Config.LANTERNA, Estado.eu -- LT = os números da minha lanterna (a da loja é mais forte)
local V3 = Vector3.new

local vm, braco, lanterna, lente -- modelos locais (só este aparelho vê)
local feixe, luz, halo, poeira
local bracoE, mega, led -- mão esquerda: o megafone
local jeito = {} -- [braco] = como ele segura, em relação ao que segura
local rec, giro, t = 0, nil, 0
local raio = RaycastParams.new()
raio.FilterType = Enum.RaycastFilterType.Exclude

local function limpo(p)
	for _, c in ipairs(p:GetDescendants()) do if c:IsA("JointInstance") or c:IsA("Constraint") or c:IsA("WeldConstraint") or c:IsA("Sound") or c:IsA("LuaSourceContainer") then c:Destroy() end end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.LocalTransparencyModifier = true, false, false, false, false, 0
	return p
end
--- a luva ou a manga do uniforme que cobre este membro (Modules/Uniformes), no mesmo lugar em relação à cópia dele -> MeshPart | nil
local function casca(ch, nome, copia, m)
	local pasta = ch:FindFirstChild(LojaRegra.PASTA)
	local c = pasta and pasta:FindFirstChild(nome)
	local w = c and c:FindFirstChildOfClass("Weld")
	if not w then return nil end
	local x = c:Clone()
	x.CFrame = copia.CFrame * w.C0
	limpo(x).Parent = m
	return x
end
--- copia a mão e o antebraço do avatar (R15) ou o braço (R6), com a camisa ou o uniforme; lado = "Right" | "Left" -> modelo, está de luva?
local function copiarBraco(ch, lado)
	local mao = ch:FindFirstChild(lado .. "Hand") or ch:FindFirstChild(lado .. " Arm")
	if not mao then return nil end
	local m = Instance.new("Model")
	m.Name = lado == "Left" and "BracoEsquerdo" or "Braco"
	local hum = Instance.new("Humanoid") -- existe só para a camisa aparecer na cópia
	hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.RequiresNeck, hum.BreakJointsOnDeath, hum.EvaluateStateMachine, hum.PlatformStand = false, false, false, true
	hum.Parent = m
	for _, c in ipairs(ch:GetChildren()) do if c:IsA("Shirt") or c:IsA("BodyColors") then c:Clone().Parent = m end end
	local h = mao:Clone()
	local ante = ch:FindFirstChild(lado .. "LowerArm")
	if ante then
		local roupa = ch:FindFirstChild(LojaRegra.PASTA)
		local D = roupa and roupa:FindFirstChild(lado .. "Hand") and M.LUVA.DOBRA[lado] or M.DOBRA
		local a = ante:Clone()
		local j, k = h:FindFirstChild(lado .. "WristRigAttachment"), a:FindFirstChild(lado .. "WristRigAttachment")
		h.CFrame = CFrame.new()
		a.CFrame = (j and j.CFrame or CFrame.new(0, h.Size.Y / 2, 0)) * CFrame.Angles(math.rad(D[1]), 0, math.rad(D[2]) * (lado == "Left" and 1 or -1)) * CFrame.new(0, -a.Size.Y * D[3], -(D[4] or 0) * a.Size.Z) * (k and k.CFrame:Inverse() or CFrame.new(0, a.Size.Y / 2, 0))
		limpo(a).Parent = m
	else
		h.CFrame = CFrame.new()
	end
	limpo(h).Parent = m
	if m:FindFirstChild(lado .. "LowerArm") then casca(ch, lado .. "LowerArm", m[lado .. "LowerArm"], m) end
	local luva = casca(ch, lado .. "Hand", h, m)
	m.PrimaryPart = h
	h.PivotOffset = CFrame.new(0, -h.Size.Y / 2, 0) * CFrame.Angles(ante and 0 or -math.rad(M.DOBRA[1]), 0, 0) -- gira pela ponta dos dedos; braço de uma peça só (R6) desce inteiro
	if luva then h.PivotOffset = CFrame.new((h.CFrame:Inverse() * luva.CFrame * luva.Punho.CFrame).Position) end -- a luva gira pelo que ela segura
	m:ScaleTo(luva and M.LUVA.LARGURA / luva.Size.X or math.clamp(M.LARGURA / math.max(0.2, h.Size.X), 0.2, 1.6))
	return m, luva ~= nil
end

local DA_LOJA = { Lanterna = { "lanterna", "LanternaEspecial" }, Megafone = { "vip", "MegafoneVip" } }
--- o modelo que esta pessoa (ou figura) segura: o da loja, se for dela; senão o comum. qual = "Lanterna" | "Megafone"
function PP.molde(plr, qual)
	local moldes, x = RS:FindFirstChild("Moldes"), DA_LOJA[qual]
	if not moldes then return nil end
	return LojaRegra.tem(plr:GetAttribute("Itens"), x[1]) and moldes:FindFirstChild(x[2]) or moldes:FindFirstChild(qual)
end
local ESPECIAL = (LojaRegra.lanterna(true, Config.LANTERNA, Config.LOJA))
--- os números da lanterna desta pessoa
function PP.numeros(plr) return LojaRegra.tem(plr:GetAttribute("Itens"), "lanterna") and ESPECIAL or Config.LANTERNA end

local function clonar(qual, tam, luzinha)
	local molde, achou = PP.molde(eu, qual), nil
	if not molde then return nil end
	local m = molde:Clone()
	m.Name = qual
	m:ScaleTo(tam)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CastShadow = false
			if p.Name:sub(1, #luzinha) == luzinha then achou = p end
		end
	end
	return m, achou
end
--- a lanterna e o megafone que são meus agora (refeito quando compro um melhor, no meio da partida também)
local function pegarItens()
	for _, m in ipairs({ lanterna or false, mega or false }) do if m then m:Destroy() end end
	lanterna, lente = clonar("Lanterna", M.LANTERNA, "LuzLente")
	if lanterna then lanterna.Parent = vm end
	mega, led = clonar("Megafone", MM.TAM, "LuzLed")
	LT = PP.numeros(eu)
	luz.Range, luz.Angle, luz.Color = LT.ALCANCE, LT.ANGULO, Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3])
end

local function montar()
	vm = Instance.new("Model")
	vm.Name = "MaoLocal"
	feixe = Instance.new("Part")
	feixe.Name, feixe.Size, feixe.Transparency = "FeixeLocal", V3(0.1, 0.1, 0.1), 1
	feixe.Anchored, feixe.CanCollide, feixe.CanTouch, feixe.CanQuery, feixe.CastShadow = true, false, false, false, false
	local cor = Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3])
	local function spot(nome, a)
		local l = Instance.new("SpotLight")
		l.Name, l.Face, l.Range, l.Angle, l.Brightness, l.Color, l.Enabled = nome, Enum.NormalId.Front, a.ALCANCE, a.ANGULO, a.BRILHO, cor, false
		l.Parent = feixe
		return l
	end
	luz, halo = spot("LuzMao", LT), spot("HaloMao", Config.LANTERNA.HALO)
	feixe.Parent = vm
	local ar = Instance.new("Part") -- poeira que o feixe revela
	ar.Name, ar.Size, ar.Transparency = "Poeira", V3(9, 6, 12), 1
	ar.Anchored, ar.CanCollide, ar.CanTouch, ar.CanQuery, ar.CastShadow = true, false, false, false, false
	poeira = Instance.new("ParticleEmitter")
	poeira.Texture, poeira.LightInfluence, poeira.LightEmission, poeira.Rate, poeira.Enabled = "rbxasset://textures/particles/smoke_main.dds", 1, 0, 16, false
	poeira.Size, poeira.Lifetime, poeira.Speed = NumberSequence.new(0.035), NumberRange.new(4, 7), NumberRange.new(0.05, 0.3)
	poeira.SpreadAngle = Vector2.new(180, 180)
	poeira.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
	poeira.Parent = ar
	ar.Parent = vm
	pegarItens()
end

--- { lugar, { inclina, vira, rola } }: rola em volta do que segura, depois inclina
local function pega(x)
	local p, g = x[1], x[2]
	return CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, 0, math.rad(g[3])) * CFrame.Angles(math.rad(g[1]), math.rad(g[2]), 0)
end
--- o avatar chegou ou trocou de roupa: refaz o braço
function PP.vestir()
	local ch = eu.Character
	for _, b in ipairs({ braco or false, bracoE or false }) do if b then b:Destroy() end end
	braco, bracoE = nil, nil
	if ch then
		local d, e
		braco, d = copiarBraco(ch, "Right")
		bracoE, e = copiarBraco(ch, "Left")
		table.clear(jeito)
		if braco then jeito[braco] = pega(d and M.LUVA.LANTERNA or M.PALMA.LANTERNA) end
		if bracoE then jeito[bracoE] = pega(e and M.LUVA.MEGAFONE or M.PALMA.MEGAFONE) end
		if braco then braco.Parent = vm end
		if bracoE and mega and mega.Parent then bracoE.Parent = vm end
	end
end

--- falha da luz com pouca bateria (0..1); com "reduzir clarões" só enfraquece, sem estrobo
function PP.falha(bateria, tempo, reduzir)
	if not bateria or bateria >= LT.PISCA then return 1 end
	local fraco = 1 - bateria / LT.PISCA
	if reduzir then return 1 - 0.45 * fraco end
	local r = (math.sin(tempo * 13.1) + math.sin(tempo * 7.7 + 1.3) + math.sin(tempo * 29.3)) / 3
	if r > 0.95 - 0.75 * fraco then return 0.12 end
	return 1 - 0.35 * fraco
end

--- a cor da luzinha do megafone: vermelha parada, verde-clara enquanto sai voz. forca = 0 a 1
function PP.acenderLed(p, forca)
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(150, 24, 18):Lerp(Color3.fromRGB(150, 255, 120), math.clamp(forca, 0, 1))
end

local ultimaLigada = false
--- depois da câmera (RenderStep Camera + 2)
function PP.passo(dt)
	if not vm then return end
	t = t + dt
	local cam = workspace.CurrentCamera
	local mostra = Camera.qual == "primeira" and Estado.modo ~= "LOBBY"
	local ligada = Estado.meu("Lanterna", false) == true
	if ligada ~= ultimaLigada then
		ultimaLigada = ligada
		if PP.aoTrocar then PP.aoTrocar(ligada) end
	end
	PP.sobe = PP.sobe + ((mostra and ligada and 1 or 0) - PP.sobe) * math.min(1, dt * M.SOBE)
	local fala = Estado.meu("Megafone", false) == true
	PP.sobeMega = PP.sobeMega + ((mostra and fala and 1 or 0) - PP.sobeMega) * math.min(1, dt * M.SOBE)
	if not mostra and PP.sobe < 0.02 and PP.sobeMega < 0.02 then
		if vm.Parent then vm.Parent = nil end
		luz.Enabled, halo.Enabled, poeira.Enabled = false, false, false
		return
	end
	if vm.Parent ~= cam then vm.Parent = cam end
	local q = Estado.qualidade()
	local cf = cam.CFrame
	raio.FilterDescendantsInstances = Estado.semVazadas({ eu.Character, cam })
	local r = workspace:Raycast(cf.Position, cf.LookVector * M.MIRA, raio)
	local d = r and (r.Position - cf.Position).Magnitude or M.MIRA
	rec = rec + (math.clamp(1 - (d - 0.9) / (M.RECOLHE - 0.9), 0, 1) - rec) * math.min(1, dt * 12) -- parede na cara: traz a mão para perto do corpo
	-- a mão atrasa um pouco no giro da cabeça e balança com o passo
	giro = giro and giro:Lerp(cf.Rotation, 1 - math.exp(-dt * M.ATRASO)) or cf.Rotation
	local atraso = cf.Rotation:ToObjectSpace(giro)
	local e = Camera.efeitos
	local bob = e and e.pos or V3()
	local s = 1 - PP.sobe
	local corre = Estado.meu("Correndo", false) and Camera.peso or 0
	local pos = V3(M.POS[1] + bob.X * 1.6 + M.GUARDADA[1] * s, M.POS[2] + bob.Y * 1.3 + M.GUARDADA[2] * s - rec * 0.14 - corre * 0.06, M.POS[3] + M.GUARDADA[3] * s + rec * 0.75)
	local base = cf * atraso * CFrame.new(pos) * CFrame.Angles(rec * 0.55 - s * 0.7 - corre * 0.12, 0.05 + rec * 0.15, corre * 0.12)
	if lanterna then lanterna:PivotTo(base * CFrame.new(0, -0.08, -0.15)) end
	if braco then braco:PivotTo(base * jeito[braco]) end
	-- a outra mão: o megafone sobe do lado esquerdo e treme um pouco com a voz
	if mega then
		local sobeM = PP.sobeMega > 0.02
		if (mega.Parent ~= nil) ~= sobeM then
			mega.Parent = sobeM and vm or nil
			if bracoE then bracoE.Parent = sobeM and vm or nil end
		end
		if sobeM then
			local x, G, forca = 1 - PP.sobeMega, MM.GIRO, PP.luzMega(eu)
			local treme = forca * 0.004
			local onde = V3(MM.POS[1] - bob.X * 1.4 + MM.GUARDADA[1] * x + math.sin(t * 71) * treme, MM.POS[2] + bob.Y * 1.2 + MM.GUARDADA[2] * x - rec * 0.1 - corre * 0.05 + math.sin(t * 93) * treme, MM.POS[3] + MM.GUARDADA[3] * x + rec * 0.6)
			local b = cf * atraso * CFrame.new(onde) * CFrame.Angles(math.rad(G[1]) + rec * 0.3 - x * 0.6, math.rad(G[2]), math.rad(G[3]) - corre * 0.1)
			mega:PivotTo(b * CFrame.new(0, -0.45 * MM.TAM, -0.5 * MM.TAM)) -- o cabo fica na palma
			if bracoE then bracoE:PivotTo(b * jeito[bracoE]) end
			if led then PP.acenderLed(led, forca) end
		end
	end
	-- a luz mira no ponto que a câmera olha
	local origem = (base * CFrame.new(-0.1, 0.12, -0.7)).Position
	local alvo = cf.Position + cf.LookVector * math.max(3, d)
	local quer = CFrame.lookAt(origem, alvo)
	local antes = feixe.CFrame
	feixe.CFrame = CFrame.new(origem) * antes.Rotation:Lerp(quer.Rotation, 1 - math.exp(-dt * M.SEGUE))
	PP.forca = PP.falha(Estado.meu("Bateria", 100), t, Estado.config.reduzir)
	local acende = ligada and PP.sobe > 0.35
	luz.Enabled, halo.Enabled = acende, acende
	luz.Brightness, halo.Brightness = LT.BRILHO * PP.forca, Config.LANTERNA.HALO.BRILHO * PP.forca
	local sombra = q.sombras > 1
	if luz.Shadows ~= sombra then luz.Shadows = sombra end
	if lente then
		lente.Material = acende and PP.forca > 0.3 and Enum.Material.Neon or Enum.Material.Glass
		lente.Color = Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3])
	end
	poeira.Enabled = acende and q.efeitos >= 2
	poeira.Parent.CFrame = cf * CFrame.new(0, 0, -8)
end

function PP.iniciar()
	montar()
	PP.vestir()
	local antes = PP.molde(eu, "Lanterna")
	local antesM = PP.molde(eu, "Megafone")
	eu:GetAttributeChangedSignal("Itens"):Connect(function()
		local a, b = PP.molde(eu, "Lanterna"), PP.molde(eu, "Megafone")
		if a == antes and b == antesM then return end
		antes, antesM = a, b
		pegarItens()
	end)
	local function seguir(ch) -- pôs ou tirou o uniforme no meio do jogo: outra mão
		local function mudou(c) if c.Name == LojaRegra.PASTA then task.delay(0.2, PP.vestir) end end
		ch.ChildAdded:Connect(mudou)
		ch.ChildRemoved:Connect(mudou)
	end
	if eu.Character then seguir(eu.Character) end
	eu.CharacterAdded:Connect(function(ch)
		seguir(ch)
		task.delay(1, PP.vestir)
	end)
	eu.CharacterAppearanceLoaded:Connect(function() task.delay(0.2, PP.vestir) end)
	RunService:BindToRenderStep("FacelessMao", Enum.RenderPriority.Camera.Value + 2, PP.passo)
end
PP._partes = function() return { vm = vm, braco = braco, lanterna = lanterna, luz = luz, feixe = feixe, mega = mega, bracoE = bracoE, led = led } end

return PP
