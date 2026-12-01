-- Inimigos (ModuleScript under the server Script): the creatures and enemy mages of the kingdom.
--   * built on the server: wolves, stone boars and the Ancient Golem from parts (their legs and arms
--     are Motor6D joints the clients animate), bandit mages and corrupted knights as R15 avatars
--   * a light AI: wander, chase, telegraphed attacks (a red mark on the ground before every hit),
--     leash back home, respawn; the Golem has three phases
--   * status visuals (burning, frozen, stunned) and the name / level / life plate

local Players = game:GetService("Players")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local Combate = require(script.Parent:WaitForChild("Combate"))
local V = Vector3.new
local CF = CFrame.new

local M = {}
M.lista = {}
local ctx = nil -- { chao(x, z), agua(x, z), jogadores(), efeito(nome, dados), morreu(E) }
local pasta = nil
local rng = Random.new()
local agora = Combate.agora

local ANIM = {
	andar = "rbxassetid://507777826", parado = "rbxassetid://507766666",
	golpe = "rbxassetid://522635514", estocada = "rbxassetid://522638767", conjurar = "rbxassetid://507770453",
}

-- ------------------------------------------------------------------ building the bodies
local function peca(model, nome, tam, cor, mat, forma)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	if forma then p.Shape = forma end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end
-- a limb on a joint the client swings: `junta` is the joint position on the root, `meio` the part centre below it
local function membro(model, root, nome, tam, cor, junta, meio, mat)
	local p = peca(model, nome, tam, cor, mat)
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = root
	m.Part1 = p
	m.C0 = CF(junta)
	m.C1 = CF(junta - meio)
	m.Parent = root
	p.CFrame = root.CFrame * CF(meio)
	return p
end
local function soldar(root, p, rel)
	p.CFrame = root.CFrame * rel
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = p
	w.Parent = p
	return p
end
local function olhos(model, root, cor, pos, dx, tam)
	for _, s in ipairs({ -1, 1 }) do
		local e = peca(model, "Olho", V(tam, tam, tam), cor, Enum.Material.Neon, Enum.PartType.Ball)
		soldar(root, e, CF(pos + V(dx * s, 0, 0)))
	end
end

local CORPOS = {}
function CORPOS.lobo(model, root, def)
	root.Size = V(2.4, 2.2, 5)
	local cor, escuro = def.cor, def.cor:Lerp(Color3.new(0, 0, 0), 0.35)
	soldar(root, peca(model, "Corpo", V(2.5, 2.3, 4.8), cor, Enum.Material.Fabric), CF(0, 0.3, 0))
	soldar(root, peca(model, "Peito", V(2.7, 2.6, 1.6), cor:Lerp(Color3.new(1, 1, 1), 0.15), Enum.Material.Fabric), CF(0, 0.5, -1.9))
	soldar(root, peca(model, "Cabeca", V(1.9, 1.8, 2.1), cor, Enum.Material.Fabric), CF(0, 1.2, -3.2))
	soldar(root, peca(model, "Focinho", V(1.1, 0.9, 1.4), escuro, Enum.Material.Fabric), CF(0, 0.8, -4.6))
	for _, s in ipairs({ -1, 1 }) do
		local o = peca(model, "Orelha", V(0.55, 1, 0.4), escuro, Enum.Material.Fabric)
		soldar(root, o, CF(0.6 * s, 2.4, -2.9) * CFrame.Angles(0, 0, -0.25 * s))
	end
	olhos(model, root, def.olhos, V(0, 1.55, -4.15), 0.55, 0.38)
	membro(model, root, "Cauda", V(0.55, 0.55, 2.4), escuro, V(0, 1, 2.4), V(0, 1.5, 3.5), Enum.Material.Fabric)
	local i = 0
	for _, z in ipairs({ -1.7, 1.7 }) do
		for _, s in ipairs({ -1, 1 }) do
			i = i + 1
			membro(model, root, "P" .. i, V(0.65, 2.4, 0.7), escuro, V(0.85 * s, -0.7, z), V(0.85 * s, -1.9, z), Enum.Material.Fabric)
		end
	end
	return 2.0, 2.2 -- hip height, hit radius
end
function CORPOS.javali(model, root, def)
	root.Size = V(3.2, 2.8, 5.5)
	local cor, escuro = def.cor, def.cor:Lerp(Color3.new(0, 0, 0), 0.4)
	soldar(root, peca(model, "Corpo", V(3.4, 3, 5.4), cor, Enum.Material.Slate), CF(0, 0.4, 0))
	soldar(root, peca(model, "Couraca", V(3.6, 1.2, 4.2), escuro, Enum.Material.Slate), CF(0, 2.1, 0.2))
	soldar(root, peca(model, "Cabeca", V(2.4, 2.2, 2), cor, Enum.Material.Slate), CF(0, 0.4, -3.5))
	soldar(root, peca(model, "Focinho", V(1.4, 1.1, 0.8), escuro, Enum.Material.Slate), CF(0, -0.1, -4.7))
	for _, s in ipairs({ -1, 1 }) do
		local p = peca(model, "Presa", V(0.3, 1.2, 0.3), Color3.fromRGB(240, 230, 210), Enum.Material.Marble)
		soldar(root, p, CF(0.7 * s, 0.1, -4.8) * CFrame.Angles(0.5, 0, 0.3 * s))
	end
	olhos(model, root, def.olhos, V(0, 1.0, -4.45), 0.7, 0.4)
	local i = 0
	for _, z in ipairs({ -1.9, 1.9 }) do
		for _, s in ipairs({ -1, 1 }) do
			i = i + 1
			membro(model, root, "P" .. i, V(0.9, 2.2, 0.9), escuro, V(1.1 * s, -0.9, z), V(1.1 * s, -2.0, z), Enum.Material.Slate)
		end
	end
	return 2.3, 2.8
end
function CORPOS.golem(model, root, def)
	root.Size = V(9, 10, 7)
	local pedra, musgo, runa = def.cor, Color3.fromRGB(70, 110, 60), def.olhos
	soldar(root, peca(model, "Tronco", V(10, 9, 7), pedra, Enum.Material.Slate), CF(0, 1, 0))
	soldar(root, peca(model, "Musgo", V(10.4, 1.4, 7.4), musgo, Enum.Material.Grass), CF(0, 5.6, 0))
	soldar(root, peca(model, "Cabeca", V(5, 4.2, 4.6), pedra:Lerp(Color3.new(0, 0, 0), 0.15), Enum.Material.Slate), CF(0, 7.6, -1.2))
	soldar(root, peca(model, "Runa", V(3.2, 3.2, 0.3), runa, Enum.Material.Neon), CF(0, 1.5, -3.55))
	olhos(model, root, runa, V(0, 8, -3.5), 1.1, 0.9)
	for _, s in ipairs({ -1, 1 }) do
		local b = membro(model, root, s < 0 and "BE" or "BD", V(3.4, 9, 3.4), pedra, V(6.6 * s, 4.5, 0), V(7 * s, 0.5, 0), Enum.Material.Slate)
		local punho = peca(model, "Punho", V(4.4, 4, 4.4), pedra:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Slate)
		punho.CFrame = b.CFrame * CF(0, -5.5, 0)
		local w = Instance.new("WeldConstraint")
		w.Part0 = b
		w.Part1 = punho
		w.Parent = punho
		local r = peca(model, "RunaBraco", V(3.5, 0.5, 3.5), runa, Enum.Material.Neon)
		r.CFrame = b.CFrame * CF(0, 1.5, 0)
		local w2 = Instance.new("WeldConstraint")
		w2.Part0 = b
		w2.Part1 = r
		w2.Parent = r
	end
	membro(model, root, "P1", V(3.6, 6, 3.6), pedra, V(-2.8, -3.5, 0), V(-2.8, -6.5, 0), Enum.Material.Slate)
	membro(model, root, "P2", V(3.6, 6, 3.6), pedra, V(2.8, -3.5, 0), V(2.8, -6.5, 0), Enum.Material.Slate)
	local luz = Instance.new("PointLight")
	luz.Color = runa
	luz.Range = 22
	luz.Brightness = 2
	luz.Parent = root
	return 4.6, 7
end

-- bandits and knights: an R15 avatar dressed with parts (robe/hood/staff or armour/greatsword)
local function humano(def, nivel)
	local desc = Instance.new("HumanoidDescription")
	local pele = ({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(176, 120, 86), Color3.fromRGB(120, 80, 60) })[rng:NextInteger(1, 3)]
	desc.HeadColor = pele
	desc.LeftArmColor, desc.RightArmColor = def.cor, def.cor
	desc.TorsoColor = def.cor
	desc.LeftLegColor, desc.RightLegColor = def.cor:Lerp(Color3.new(0, 0, 0), 0.4), def.cor:Lerp(Color3.new(0, 0, 0), 0.4)
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then return nil end
	local function veste(nome, alvo, tam, cor, mat, rel)
		local parte = model:FindFirstChild(alvo)
		if not parte then return end
		local p = peca(model, nome, tam, cor, mat)
		soldar(parte, p, rel)
	end
	if def.armadura then
		local aco = Color3.fromRGB(45, 45, 55)
		veste("Elmo", "Head", V(1.5, 1.5, 1.5), aco, Enum.Material.Metal, CF(0, 0.15, 0))
		veste("Viseira", "Head", V(1.1, 0.18, 0.2), def.olhos, Enum.Material.Neon, CF(0, 0.15, -0.75))
		veste("Peitoral", "UpperTorso", V(2.3, 1.7, 1.3), aco, Enum.Material.Metal, CF(0, 0.1, 0))
		veste("OmbroE", "LeftUpperArm", V(1.3, 0.7, 1.3), aco, Enum.Material.Metal, CF(0, 0.45, 0))
		veste("OmbroD", "RightUpperArm", V(1.3, 0.7, 1.3), aco, Enum.Material.Metal, CF(0, 0.45, 0))
		veste("Lamina", "RightHand", V(0.35, 5.5, 0.9), Color3.fromRGB(30, 30, 35), Enum.Material.Metal, CF(0, -0.2, -2.6) * CFrame.Angles(math.rad(90), 0, 0))
		veste("Fio", "RightHand", V(0.4, 5.3, 0.15), def.olhos, Enum.Material.Neon, CF(0, -0.2, -2.6) * CFrame.Angles(math.rad(90), 0, 0))
	else
		veste("Capuz", "Head", V(1.45, 1.45, 1.5), def.cor:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.Fabric, CF(0, 0.2, 0.1))
		veste("Manto", "LowerTorso", V(2.2, 2.6, 1.4), def.cor:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Fabric, CF(0, -1.1, 0))
		veste("Cajado", "RightHand", V(0.3, 6, 0.3), Color3.fromRGB(90, 60, 40), Enum.Material.Wood, CF(0, 0.6, 0))
		veste("Cristal", "RightHand", V(0.8, 0.8, 0.8), def.olhos, Enum.Material.Neon, CF(0, 3.8, 0))
	end
	return model
end

-- ------------------------------------------------------------------ the plate over the head
local function placa(E)
	local alvo = E.model:FindFirstChild("Head") or E.model:FindFirstChild("Cabeca") or E.root
	local g = Instance.new("BillboardGui")
	g.Name = "Placa"
	g.Size = UDim2.new(0, 150, 0, 34)
	g.StudsOffsetWorldSpace = V(0, (E.def.chefe and 9 or 2.6), 0)
	g.MaxDistance = 90
	g.Adornee = alvo
	g.Parent = alvo
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0.55, 0)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = E.def.chefe and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(255, 235, 200)
	t.TextStrokeTransparency = 0.3
	t.Text = E.def.nome .. "  Nv " .. E.nivel
	t.Parent = g
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(0.8, 0, 0.25, 0)
	fundo.Position = UDim2.new(0.1, 0, 0.66, 0)
	fundo.BackgroundColor3 = Color3.fromRGB(30, 20, 25)
	fundo.BorderSizePixel = 0
	fundo.Parent = g
	local barra = Instance.new("Frame")
	barra.Name = "Vida"
	barra.Size = UDim2.new(1, 0, 1, 0)
	barra.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
	barra.BorderSizePixel = 0
	barra.Parent = fundo
	E.barra = barra
end

-- ------------------------------------------------------------------ spawning
local function pontoNaZona(z)
	for _ = 1, 30 do
		local a = rng:NextNumber() * math.pi * 2
		local r = math.sqrt(rng:NextNumber()) * z.raio
		local x, zz = z.centro[1] + math.cos(a) * r, z.centro[2] + math.sin(a) * r
		if not ctx.agua(x, zz) and (not ctx.livre or ctx.livre(x, zz)) then return x, zz end
	end
	return z.centro[1], z.centro[2]
end

function M.criar(tipo, x, z, zona)
	local def = C.INIMIGOS[tipo]
	local nivel = rng:NextInteger(def.nivel[1], def.nivel[2])
	local model, root, hum, hip, raio
	if def.forma == "humano" then
		model = humano(def, nivel)
	end
	if model then
		root = model:FindFirstChild("HumanoidRootPart")
		hum = model:FindFirstChildOfClass("Humanoid")
		hip, raio = hum.HipHeight, 1.8
	else
		model = Instance.new("Model")
		root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Transparency = 1
		root.CanCollide = true
		root.Parent = model
		hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R15
		local corpo = CORPOS[def.forma] or CORPOS.lobo
		root.CFrame = CF(0, 0, 0)
		hip, raio = corpo(model, root, def)
		hum.HipHeight = hip
		hum.Parent = model
		model.PrimaryPart = root
	end
	model.Name = def.nome
	local k = nivel - def.nivel[1]
	hum.MaxHealth = math.floor(def.vida * (1 + C.INIMIGO_VIDA_NIVEL * k) + 0.5)
	hum.Health = hum.MaxHealth
	hum.WalkSpeed = def.vel
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
	local y = ctx.chao(x, z)
	local alturaRaiz = root.Size.Y / 2 + hip
	model:PivotTo(CF(x, y + alturaRaiz + 0.5, z) * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0))
	model:SetAttribute("Tipo", tipo)
	model:SetAttribute("Forma", def.forma)
	model:SetAttribute("Nivel", nivel)
	model:SetAttribute("Inimigo", true)
	if def.chefe then
		model:SetAttribute("Chefe", true)
		model:SetAttribute("Fase", 1)
	end
	pcall(function() model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	model.Parent = pasta
	pcall(function() root:SetNetworkOwner(nil) end)
	local E = {
		tipo = tipo, def = def, nivel = nivel, model = model, root = root, hum = hum, raio = raio,
		vivo = true, casa = V(x, y, z), zona = zona, contrib = {}, proxAtaque = 0, proxPasseio = 0, fase = 1,
		dano = def.dano * (1 + C.INIMIGO_DANO_NIVEL * k), escudo = 0,
	}
	local animador = hum:FindFirstChildOfClass("Animator")
	if def.forma == "humano" and animador then
		E.anims = {}
		for nome, id in pairs(ANIM) do
			local a = Instance.new("Animation")
			a.AnimationId = id
			local ok, trilha = pcall(function() return animador:LoadAnimation(a) end)
			if ok and trilha then E.anims[nome] = trilha end
		end
	end
	if not def.chefe then placa(E) end
	hum.HealthChanged:Connect(function()
		if E.barra then E.barra.Size = UDim2.new(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 0, 1, 0) end
	end)
	table.insert(M.lista, E)
	return E
end

-- ------------------------------------------------------------------ status visuals
function M.visual(E)
	if not E.vivo then return end
	local t = agora()
	local fogo = E.root:FindFirstChild("Queimando")
	if (E.queimaAte or 0) > t then
		if not fogo then
			fogo = Instance.new("Fire")
			fogo.Name = "Queimando"
			fogo.Size = math.max(4, E.raio * 2.2)
			fogo.Heat = 6
			fogo.Parent = E.root
		end
	elseif fogo then
		fogo:Destroy()
	end
	local gelo = E.model:FindFirstChild("Gelo")
	if (E.paradoAte or 0) > t and E.paradoTipo == "congela" then
		if not gelo then
			local _, tam = E.model:GetBoundingBox()
			gelo = peca(E.model, "Gelo", tam + V(0.6, 0.6, 0.6), Color3.fromRGB(170, 220, 255), Enum.Material.Ice)
			gelo.Transparency = 0.35
			soldar(E.root, gelo, CF(0, 0, 0))
		end
	elseif gelo then
		gelo:Destroy()
	end
	local tonto = E.root:FindFirstChild("Atordoado")
	if (E.paradoAte or 0) > t and E.paradoTipo == "atordoa" then
		if not tonto then
			tonto = Instance.new("ParticleEmitter")
			tonto.Name = "Atordoado"
			tonto.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			tonto.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120))
			tonto.Rate = 18
			tonto.Lifetime = NumberRange.new(0.5, 0.8)
			tonto.Speed = NumberRange.new(2, 4)
			tonto.Size = NumberSequence.new(0.6)
			tonto.LightEmission = 1
			tonto.Parent = E.root
		end
	elseif tonto then
		tonto:Destroy()
	end
end

-- ------------------------------------------------------------------ death and respawn
function M.morrer(E)
	if not E.vivo then return end
	E.vivo = false
	E.model:SetAttribute("Finalizavel", nil)
	if E.finalizado then
		-- the finisher's show: each kind its own (Efeitos), the body stays for it
		local F = C.FINALIZACOES[E.tipo]
		ctx.efeito("finalizacao", { p = E.root.Position, m = E.model, tipo = E.tipo, estilo = F.estilo, nome = F.nome, por = E.finalizadoPor,
			cor = E.corFinal or E.def.olhos, chefe = E.def.chefe or false, raio = E.raio })
	else
		ctx.efeito("morte", { p = E.root.Position, cor = E.def.olhos, chefe = E.def.chefe or false, m = E.model })
	end
	if ctx.morreu then ctx.morreu(E) end
	for _, d in ipairs(E.model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
	end
	task.delay(E.finalizado and C.FINALIZACAO.duracao or 1.2, function() E.model:Destroy() end)
	for i, x in ipairs(M.lista) do if x == E then table.remove(M.lista, i) break end end
	if E.invocado then return end
	task.delay(E.def.renascer or C.INIMIGO_RENASCER, function()
		local px, pz = pontoNaZona(E.zona)
		M.criar(E.tipo, px, pz, E.zona)
	end)
end

function M.verificar(E)
	if E.vivo and E.hum.Health <= 0 then M.morrer(E) end
end

-- ------------------------------------------------------------------ finishing blows ("Finalização")
-- called by the killing blow: true = the enemy stays at 1 HP, stunned, waiting to be finished
function M.entrarFinal(E, S)
	if not E.vivo or E.invocado or E.jaFinal or not C.FINALIZACOES[E.tipo] then return false end
	local F = C.FINALIZACAO
	local chance = E.def.chefe and F.chanceChefe or F.chance
	if S and not E.def.chefe and F.chance > 0 then
		S.finalVistos = S.finalVistos or {}
		if not S.finalVistos[E.tipo] then chance = 1 end -- the first of each kind is always offered
	end
	if rng:NextNumber() > chance then return false end
	if S and S.finalVistos then S.finalVistos[E.tipo] = true end
	E.jaFinal = true
	local t = agora()
	E.finalAte = t + (E.def.chefe and F.janelaChefe or F.janela)
	E.hum.Health = 1
	E.paradoAte = E.finalAte
	E.paradoTipo = "atordoa"
	E.queimaAte = 0
	E.model:SetAttribute("Finalizavel", true)
	ctx.efeito("finalizavel", { m = E.model, p = E.root.Position, dur = E.finalAte - t, nome = C.FINALIZACOES[E.tipo].nome })
	M.visual(E)
	return true
end

-- a knight finishes it: the kill counts as theirs (with the bonus) and the show starts
function M.finalizar(E, S, cor)
	if not E.vivo or not E.finalAte or E.finalizado then return false end
	E.finalizado = true
	E.finalizadoPor = S.plr
	E.corFinal = cor
	E.contrib[S.plr] = (E.contrib[S.plr] or 0) + E.hum.MaxHealth
	E.hum.Health = 0
	M.morrer(E)
	return true
end

-- the nearest enemy waiting for a finisher within reach of a point
function M.finalizavelPerto(p, alcance)
	local melhor, md = nil, alcance
	for _, E in ipairs(M.lista) do
		if E.vivo and E.finalAte and not E.finalizado then
			local d = (E.root.Position - p).Magnitude
			if d <= md then melhor, md = E, d end
		end
	end
	return melhor
end

-- ------------------------------------------------------------------ attacks
local function jogadoresEm(filtro)
	local t = {}
	for _, S in ipairs(ctx.jogadores()) do
		local ch, hrp = Combate.personagem(S)
		if ch and filtro(hrp.Position) then table.insert(t, S) end
	end
	return t
end
local function olharPara(E, p)
	local r = E.root.Position
	local d = V(p.X - r.X, 0, p.Z - r.Z)
	if d.Magnitude > 0.1 then E.root.CFrame = CF(r, r + d) end
end
local function tocar(E, nome)
	if E.anims and E.anims[nome] then pcall(function() E.anims[nome]:Play(0.1, 1, 1.4) end) end
end

local ATAQUES = {}
-- a bite / sword swing in front
function ATAQUES.corpo(E, alvoPos, prep)
	olharPara(E, alvoPos)
	local look = E.root.CFrame.LookVector
	local centro = E.root.Position + look * (E.def.alcance * 0.6)
	local raio = E.def.alcance * 0.75 + 1
	ctx.efeito("aviso", { forma = "circulo", p = Combate.chao(centro), raio = raio, dur = prep })
	E.model:SetAttribute("Ataque", agora())
	tocar(E, "golpe")
	task.delay(prep, function()
		if not E.vivo or (E.paradoAte or 0) > agora() then return end
		for _, S in ipairs(jogadoresEm(function(p) return (V(p.X, 0, p.Z) - V(centro.X, 0, centro.Z)).Magnitude <= raio and math.abs(p.Y - centro.Y) < 10 end)) do
			Combate.ferirJogador(S, E.dano, E)
		end
	end)
end
-- the boar charges along a line
function ATAQUES.investida(E, alvoPos, prep)
	olharPara(E, alvoPos)
	local o = E.root.Position
	local d = E.root.CFrame.LookVector
	local L = E.def.investida
	ctx.efeito("aviso", { forma = "linha", p = Combate.chao(o), d = d, comp = L, larg = 7, dur = prep })
	E.model:SetAttribute("Ataque", agora())
	task.delay(prep, function()
		if not E.vivo or (E.paradoAte or 0) > agora() then return end
		pcall(function() E.root.AssemblyLinearVelocity = d * 75 + V(0, 4, 0) end)
		E.hum:MoveTo(o + d * L)
		task.delay(0.25, function()
			for _, S in ipairs(jogadoresEm(function(p)
				local rel = p - o
				local a = rel:Dot(d)
				return a > -2 and a < L + 2 and (rel - d * a).Magnitude < 4.5 and math.abs(rel.Y) < 10
			end)) do
				Combate.ferirJogador(S, E.dano * 1.3, E)
			end
		end)
	end)
end
-- a bandit's spell lands where the player stood
function ATAQUES.distancia(E, alvoPos, prep)
	olharPara(E, alvoPos)
	local p = Combate.chao(alvoPos)
	local raio = 7
	ctx.efeito("aviso", { forma = "circulo", p = p, raio = raio, dur = prep + 0.45 })
	E.model:SetAttribute("Ataque", agora())
	tocar(E, "conjurar")
	task.delay(prep, function()
		if not E.vivo or (E.paradoAte or 0) > agora() then return end
		ctx.efeito("projetilInimigo", { o = E.root.Position + V(0, 2.5, 0), p = p, t = 0.45, cor = E.def.olhos })
		task.delay(0.45, function()
			for _, S in ipairs(jogadoresEm(function(q) return (V(q.X, 0, q.Z) - V(p.X, 0, p.Z)).Magnitude <= raio and math.abs(q.Y - p.Y) < 12 end)) do
				Combate.ferirJogador(S, E.dano, E)
			end
		end)
	end)
end
-- the Golem: slam around itself, throw a boulder, and (phase 2+) a shock wave ring
function ATAQUES.golem(E, alvoPos, prep, alvoDist)
	local fase = E.fase
	local escolha
	if alvoDist > 26 then escolha = "arremesso"
	elseif fase >= 2 and rng:NextNumber() < 0.4 then escolha = "onda"
	else escolha = "esmagar" end
	olharPara(E, alvoPos)
	E.model:SetAttribute("Ataque", agora())
	E.model:SetAttribute("Golpe", escolha)
	local o = Combate.chao(E.root.Position)
	if escolha == "esmagar" then
		local raio = 20
		ctx.efeito("aviso", { forma = "circulo", p = o, raio = raio, dur = prep })
		task.delay(prep, function()
			if not E.vivo then return end
			ctx.efeito("tremor", { p = o, raio = raio })
			for _, S in ipairs(jogadoresEm(function(p) return (V(p.X, 0, p.Z) - V(o.X, 0, o.Z)).Magnitude <= raio and math.abs(p.Y - o.Y) < 14 end)) do
				Combate.ferirJogador(S, E.dano, E)
			end
		end)
	elseif escolha == "onda" then
		local dentro, fora = 11, 36
		ctx.efeito("aviso", { forma = "anel", p = o, raio = fora, dentro = dentro, dur = prep + 0.3 })
		task.delay(prep + 0.3, function()
			if not E.vivo then return end
			ctx.efeito("onda", { p = o, raio = fora })
			for _, S in ipairs(jogadoresEm(function(p)
				local d = (V(p.X, 0, p.Z) - V(o.X, 0, o.Z)).Magnitude
				return d >= dentro and d <= fora and math.abs(p.Y - o.Y) < 14
			end)) do
				Combate.ferirJogador(S, E.dano * 0.9, E)
			end
		end)
	else
		local p = Combate.chao(alvoPos)
		local raio = 11
		ctx.efeito("aviso", { forma = "circulo", p = p, raio = raio, dur = prep + 0.7 })
		task.delay(prep, function()
			if not E.vivo then return end
			ctx.efeito("pedra", { o = E.root.Position + V(0, 9, 0), p = p, t = 0.7 })
			task.delay(0.7, function()
				ctx.efeito("tremor", { p = p, raio = raio })
				for _, S in ipairs(jogadoresEm(function(q) return (V(q.X, 0, q.Z) - V(p.X, 0, p.Z)).Magnitude <= raio and math.abs(q.Y - p.Y) < 14 end)) do
					Combate.ferirJogador(S, E.dano * 0.8, E)
				end
			end)
		end)
	end
end

-- ------------------------------------------------------------------ the brain (called ~5 times a second)
local function alvoDe(E)
	local melhor, md = nil, E.def.aggro
	local ult = E.ultimoAtacante
	for _, S in ipairs(ctx.jogadores()) do
		local ch, hrp = Combate.personagem(S)
		if ch then
			local d = (hrp.Position - E.root.Position).Magnitude
			if S == ult and d < E.def.aggro * 1.6 then d = d * 0.5 end
			if d < md then melhor, md = S, d end
		end
	end
	return melhor
end

function M.pensar(E, dt)
	if not E.vivo then return end
	local t = agora()
	-- nobody finished it in time: it falls by itself
	if E.finalAte and not E.finalizado then
		if t >= E.finalAte then
			E.hum.Health = 0
			M.morrer(E)
		end
		return
	end
	-- burning
	if (E.queimaAte or 0) > t and E.queimaDe then
		E.acumQueima = (E.acumQueima or 0) + E.queimaDps * dt
		if E.acumQueima >= 1 then
			local v = math.floor(E.acumQueima)
			E.acumQueima = E.acumQueima - v
			E.hum.Health = math.max(0, E.hum.Health - v)
			E.contrib[E.queimaDe.plr] = (E.contrib[E.queimaDe.plr] or 0) + v
		end
	end
	M.visual(E)
	M.verificar(E)
	if not E.vivo then return end
	-- boss phases
	if E.def.chefe then
		local f = E.hum.Health / E.hum.MaxHealth
		local fase = f < 0.3 and 3 or (f < 0.6 and 2 or 1)
		if fase > E.fase then
			E.fase = fase
			E.model:SetAttribute("Fase", fase)
			ctx.efeito("chefeFase", { fase = fase, p = E.root.Position, nome = E.def.nome })
			if fase == 3 then
				for i = 1, 2 do
					local a = i * math.pi
					M.criar("lobo", E.root.Position.X + math.cos(a) * 18, E.root.Position.Z + math.sin(a) * 18, E.zona).invocado = true
				end
			end
		end
	end
	if (E.paradoAte or 0) > t then
		E.hum.WalkSpeed = 0
		return
	end
	local furia = (E.def.chefe and E.fase == 3) and 1.4 or 1
	local lento = (E.lentoAte or 0) > t and (1 - (E.lentoPct or 0) / 100) or 1
	E.hum.WalkSpeed = E.def.vel * furia * lento
	local daCasa = (E.root.Position - E.casa).Magnitude
	if E.voltando then
		if daCasa < 10 then
			E.voltando = false
			E.hum.Health = E.hum.MaxHealth
			E.contrib = {}
		else
			E.hum:MoveTo(E.casa)
			return
		end
	end
	if daCasa > C.INIMIGO_LONGE then
		E.voltando = true
		E.ultimoAtacante = nil
		E.hum:MoveTo(E.casa)
		return
	end
	if E.atacandoAte and E.atacandoAte > t then return end
	-- corrupted knights raise their guard when a player comes close
	if E.def.armadura and t > (E.proxGuarda or 0) then
		local S0 = alvoDe(E)
		local h0 = S0 and select(2, Combate.personagem(S0))
		if h0 and (h0.Position - E.root.Position).Magnitude < 18 then
			E.proxGuarda = t + C.COMBATE.guardaCd + rng:NextNumber(0, 3)
			E.guardaAte = t + C.COMBATE.guardaDur
			E.atacandoAte = E.guardaAte
			E.hum:MoveTo(E.root.Position)
			ctx.efeito("guarda", { m = E.model, dur = C.COMBATE.guardaDur })
			return
		end
	end
	local S = alvoDe(E)
	if not S then
		if not E.def.chefe and t > E.proxPasseio then
			E.proxPasseio = t + rng:NextNumber(4, 9)
			local a = rng:NextNumber() * math.pi * 2
			local r = rng:NextNumber() * math.min(25, E.zona.raio * 0.6)
			E.hum:MoveTo(E.casa + V(math.cos(a) * r, 0, math.sin(a) * r))
		end
		if E.anims then
			local andando = E.root.AssemblyLinearVelocity.Magnitude > 1
			if andando and E.anims.andar and not E.anims.andar.IsPlaying then pcall(function() E.anims.andar:Play() end) end
			if not andando and E.anims.andar and E.anims.andar.IsPlaying then pcall(function() E.anims.andar:Stop() end) end
		end
		return
	end
	local _, hrp = Combate.personagem(S)
	local alvoPos = hrp.Position
	local dist = (V(alvoPos.X, 0, alvoPos.Z) - V(E.root.Position.X, 0, E.root.Position.Z)).Magnitude - E.raio
	local alcance = E.def.alcance
	if E.def.investida and dist > alcance and dist < E.def.investida * 0.9 then alcance = E.def.investida * 0.9 end
	if dist > alcance * 0.9 then
		local alvo = alvoPos
		if E.def.distancia and dist < alcance * 0.5 then
			-- mages keep their distance
			local fuga = (E.root.Position - alvoPos)
			alvo = E.root.Position + V(fuga.X, 0, fuga.Z).Unit * 12
		end
		E.hum:MoveTo(alvo)
		if E.anims and E.anims.andar and not E.anims.andar.IsPlaying then pcall(function() E.anims.andar:Play() end) end
		return
	end
	if t < E.proxAtaque then
		if E.def.distancia and dist < alcance * 0.5 then
			local fuga = (E.root.Position - alvoPos)
			E.hum:MoveTo(E.root.Position + V(fuga.X, 0, fuga.Z).Unit * 12)
		else
			E.hum:MoveTo(E.root.Position)
		end
		return
	end
	-- attack
	local prep = E.def.preparo / (furia > 1 and 1.25 or 1)
	E.proxAtaque = t + E.def.cd / furia
	E.atacandoAte = t + prep + 0.2
	E.hum:MoveTo(E.root.Position)
	if E.def.chefe then
		ATAQUES.golem(E, alvoPos, prep, dist)
	elseif E.def.distancia then
		ATAQUES.distancia(E, alvoPos, prep)
	elseif E.def.investida and dist > E.def.alcance then
		ATAQUES.investida(E, alvoPos, prep)
	else
		ATAQUES.corpo(E, alvoPos, prep)
	end
end

-- ------------------------------------------------------------------ start
function M.iniciar(c)
	ctx = c
	pasta = Instance.new("Folder")
	pasta.Name = "Inimigos"
	pasta.Parent = workspace
	local acum = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acum = acum + dt
		if acum < 0.2 then return end
		local passo = acum
		acum = 0
		for _, E in ipairs(table.clone and table.clone(M.lista) or M.lista) do
			local ok, err = pcall(M.pensar, E, passo)
			if not ok then warn("inimigo " .. tostring(E.def.nome) .. ": " .. tostring(err)) end
		end
	end)
	-- one creature that fails to build does not stop the others; the first error is reported
	local primeiro = nil
	for _, z in ipairs(C.ZONAS) do
		for _ = 1, z.qtd do
			local x, zz = pontoNaZona(z)
			local ok, err = pcall(M.criar, z.tipo, x, zz, z)
			if not ok and not primeiro then primeiro = "criar " .. z.tipo .. ": " .. tostring(err) end
		end
	end
	if primeiro then error(primeiro) end
end

return M
