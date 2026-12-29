-- Wild Waters: o conteúdo da Região 2 "Lago da Névoa" (Story: WILD-REGIAO2). O relevo é o Shared/TerrenoLago (já
-- escrito pelo Mundo.terreno); aqui: a pousada de toras (malha Ids.modelos.lago_pousada, tools/modelagem/lodge_param.py)
-- na clareira da margem oeste com placa "Lago da Névoa", a doca da pousada (píer ao longo de +X, prompt "Pegar barco":
-- Barcos.pedirNaDoca nas vagas ao norte do píer), a cabana da ilha (Ids.modelos.lago_cabana) com trapiche, e camadas
-- baixas de névoa (partículas) sobre a água. Malha que não carregar vira uma reserva simples de Parts (atributo Origem).
-- Orçamento: pousada ~2,3k + cabana ~1,3k tris; névoa 8 emissores x ~12 partículas vivas (grandes e bem transparentes).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local TL = require(RS.Shared.TerrenoLago)
local Ids = require(RS.Shared.Ids)
local LD, A = TL.DADOS, Config.AGUA
local Lago = {}

--- Ajustes (studs). Cores provisórias por malha (o upload Open Cloud não guarda a cor do material: aplica no jogo).
Lago.AJUSTES = {
	POUSADA = { X = 384, GIRO = 0, AFUNDAR = 0.25 }, -- origem (chão no centro das paredes); varanda para +X (o lago)
	CABANA = { GIRO = math.pi, AFUNDAR = 0.3 }, -- varanda para -X (de frente para a pousada)
	MALHAS = {
		Toras = { 108, 74, 46, "Wood" }, Tabuas = { 132, 98, 64, "WoodPlanks" }, Telhado = { 58, 62, 66, "Slate" },
		Pedra = { 118, 114, 106, "Cobblestone" }, Janelas = { 150, 182, 190, "Glass" }, Ferro = { 30, 30, 32, "Metal" },
		Luz = { 255, 200, 120, "Neon" }, Placa = { 92, 62, 40, "Wood" },
	},
	VAGAS = 3, VAGA_PASSO = 11, VAGA_X = 418, -- vagas ao norte do píer: popa em VAGA_X, proa para +X
	NEVOA = { N = 8, TAXA = 0.9, VIDA = { 10, 16 }, TAMANHO = { 26, 44 }, TRANSP = 0.86, ALTURA = 1.2 },
	PLACA = "Lago da Névoa",
}
local AJ = Lago.AJUSTES
Lago.carregar = function(id) return game:GetService("InsertService"):LoadAsset(id) end

local function parte(pai, nome, tam, cf, cor, mat, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor or Color3.fromRGB(120, 88, 60)
	p.Material = mat or Enum.Material.WoodPlanks
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = pai
	return p
end

--- Centros de caixa de cada malha (eixos do Roblox, relativos ao chão no centro da planta), de assets/exportado/
--- lodge_info.json e cabana_info.json (tools/modelagem/lodge_param.py). O giro do upload sai do melhor encaixe.
Lago.CENTROS = {
	lago_pousada = { Toras = Vector3.new(2.39, 8.711, -0.0), Tabuas = Vector3.new(4.388, 7.661, -0.225), Telhado = Vector3.new(3.057, 11.578, -0.0), Pedra = Vector3.new(-1.2, 9.161, -0.0), Janelas = Vector3.new(2.787, 4.8, 1.287), Ferro = Vector3.new(16.57, 6.237, -0.0), Luz = Vector3.new(19.2, 6.7, -0.0), Placa = Vector3.new(19.85, 7.2, -0.0) },
	lago_cabana = { Toras = Vector3.new(0.871, 6.017, -0.0), Tabuas = Vector3.new(2.888, 4.993, -0.225), Telhado = Vector3.new(1.579, 7.851, -0.0), Pedra = Vector3.new(0.0, 0.6, -0.0), Janelas = Vector3.new(6.47, 4.8, -0.0), Ferro = Vector3.new(8.055, 6.237, 2.062), Luz = Vector3.new(9.2, 6.7, 5.0) },
}
local GIROS = { CFrame.new(), CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0) }

--- Malha do modelo chave com a origem (chão no centro da planta) em cf. -> Model, "malha" | nil, motivo
function Lago.malha(chave, cf, pai)
	local id = (Ids.modelos or {})[chave] or 0
	if id == 0 then return nil, "sem_id" end
	local ok, mod = pcall(Lago.carregar, id)
	if not ok or not mod then return nil, "erro: " .. tostring(mod) end
	local partes = {}
	for _, d in ipairs(mod:GetDescendants()) do if d:IsA("MeshPart") then table.insert(partes, d) end end
	if #partes == 0 then return nil, "sem_malha" end
	local C = Lago.CENTROS[chave] or {}
	local ref
	for _, p in ipairs(partes) do if C[p.Name] and (not ref or p.Name == "Toras") then ref = p end end
	if not ref then return nil, "sem_referencia" end
	local giro, erro = GIROS[1], math.huge
	for _, F in ipairs(GIROS) do
		local e = 0
		for _, p in ipairs(partes) do
			if C[p.Name] then e = e + ((F * (p.Position - ref.Position)) - (C[p.Name] - C[ref.Name])).Magnitude ^ 2 end
		end
		if e < erro then giro, erro = F, e end
	end
	-- mundo -> local do modelo: gira pelo encaixe em volta da referência e põe a referência no centro dela do info
	local base = CFrame.new(C[ref.Name]) * giro * CFrame.new(-ref.Position)
	local m = Instance.new("Model")
	m.Name = chave
	local n = 0
	for _, p in ipairs(partes) do
		local c = p:Clone()
		c.Anchored = true
		c.CFrame = cf * base * p.CFrame
		local cor = AJ.MALHAS[c.Name]
		if cor then
			c.Color = Color3.fromRGB(cor[1], cor[2], cor[3])
			c.Material = Enum.Material[cor[4]]
			c.TextureID = ""
		end
		c.CanCollide = c.Name ~= "Luz" and c.Name ~= "Janelas"
		c.Parent = m
		n += 1
		if c.Name == "Luz" then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 196, 130)
			l.Range = 14
			l.Brightness = 1.2
			l.Shadows = false
			l.Parent = c
		end
	end
	m:SetAttribute("Origem", "malha")
	m:SetAttribute("Malhas", n)
	m:SetAttribute("Encaixe", math.sqrt(erro / math.max(1, n)))
	m.Parent = pai
	return m, "malha"
end

--- Reserva: casa de Parts (paredes, telhado, varanda) no mesmo lugar. -> Model
local function reserva(chave, cf, pai, L, P)
	local m = Instance.new("Model")
	m.Name = chave
	local W = Color3.fromRGB(108, 74, 46)
	parte(m, "Paredes", Vector3.new(L, 7, P), cf * CFrame.new(0, 3.5, 0), W, Enum.Material.Wood)
	parte(m, "Telhado", Vector3.new(L + 2, 1, P + 2), cf * CFrame.new(0, 7.5, 0), Color3.fromRGB(58, 62, 66), Enum.Material.Slate)
	parte(m, "Varanda", Vector3.new(5, 0.4, P), cf * CFrame.new(L / 2 + 2.5, 1, 0), Color3.fromRGB(132, 98, 64), Enum.Material.WoodPlanks)
	m:SetAttribute("Origem", "reserva")
	m.Parent = pai
	return m
end

--- Placa com SurfaceGui (texto) num poste em cf. -> Part
local function placa(pai, cf, texto, w, h)
	local p = parte(pai, "Placa", Vector3.new(w, h, 0.25), cf, Color3.fromRGB(92, 62, 40), Enum.Material.Wood)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.PixelsPerStud = 50
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = texto
	t.TextScaled = true
	t.Font = Enum.Font.Merriweather
	t.TextColor3 = Color3.fromRGB(242, 228, 200)
	t.Parent = sg
	sg.Parent = p
	return p
end

local function poste(pai, x, z, y0, y1)
	local p = parte(pai, "Poste", Vector3.new(y1 - y0, 0.9, 0.9), CFrame.new(x, (y0 + y1) / 2, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(78, 58, 42), Enum.Material.Wood)
	p.Shape = Enum.PartType.Cylinder
	return p
end

--- Geometria pura da doca da pousada: áreas pisáveis (Experiencia.areasDoca) e vagas (proa para +X, ao norte).
function Lago.geometriaDoca()
	local D = LD.DOCA
	local cab = { x0 = D.X1, x1 = D.X1 + 8, z0 = D.Z - 9, z1 = D.Z + D.LARGURA / 2 }
	local areas = {
		{ x0 = D.X0, x1 = D.X1, z0 = D.Z - D.LARGURA / 2, z1 = D.Z + D.LARGURA / 2, y = D.ALTURA, nome = "pier_lago" },
		{ x0 = cab.x0, x1 = cab.x1, z0 = cab.z0, z1 = cab.z1, y = D.ALTURA, nome = "cabeca_lago" },
	}
	local vagas = {}
	local B = Config.BARCO
	for i = 1, AJ.VAGAS do
		local z = D.Z + D.LARGURA / 2 + 1.2 + B.CASCO.X / 2 + (i - 1) * AJ.VAGA_PASSO
		local pos = Vector3.new(AJ.VAGA_X + B.CASCO.Z / 2, A.NIVEL - B.CALADO + 0.15, z)
		-- CFrame.lookAt para +X: RightVector = +Z (barco maior cresce para longe do píer)
		table.insert(vagas, CFrame.lookAt(pos, pos + Vector3.new(1, 0, 0)))
	end
	return { areas = areas, vagas = vagas, cabeca = cab }
end

--- Doca da pousada (Parts) + prompt do spawner. -> { model, prompt, vagas, areas }
function Lago.doca(pai)
	local D = LD.DOCA
	local g = Lago.geometriaDoca()
	local m = Instance.new("Model")
	m.Name = "DocaLago"
	local topo, esp = D.ALTURA, 0.3
	local x, n = D.X0, 0
	while x < D.X1 do
		n += 1
		local tom = 0.92 + 0.08 * math.sin(n * 2.7)
		parte(m, "Tabua", Vector3.new(0.9, esp, D.LARGURA), CFrame.new(x + 0.45, topo - esp / 2, D.Z), Color3.fromRGB(120 * tom, 88 * tom, 60 * tom))
		x += 1.02
	end
	local c = g.cabeca
	parte(m, "Cabeca", Vector3.new(c.x1 - c.x0, esp, c.z1 - c.z0), CFrame.new((c.x0 + c.x1) / 2, topo - esp / 2, (c.z0 + c.z1) / 2))
	for xp = D.X0 + 2, c.x1, 6 do
		for _, zp in ipairs({ D.Z - D.LARGURA / 2 - 0.3, D.Z + D.LARGURA / 2 + 0.3 }) do poste(m, xp, zp, -7, topo + 0.5) end
	end
	poste(m, c.x1 - 0.4, c.z0 + 0.4, -7, topo + 0.6)
	-- lanterna na ponta e placa na entrada
	poste(m, c.x1 - 1, c.z0 + 1, topo, topo + 6)
	local bulbo = parte(m, "Lampiao", Vector3.new(0.7, 0.9, 0.7), CFrame.new(c.x1 - 1, topo + 6.2, c.z0 + 1), Color3.fromRGB(255, 205, 140), Enum.Material.Neon)
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness, luz.Shadows = Color3.fromRGB(255, 196, 130), 16, 1.3, false
	luz.Parent = bulbo
	poste(m, D.X0 + 1, D.Z - D.LARGURA / 2 - 1.4, topo - 2.5, topo + 4.2)
	placa(m, CFrame.new(D.X0 + 1, topo + 3.4, D.Z - D.LARGURA / 2 - 1.4) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.new(0, 0, -0.3),
		AJ.PLACA:upper(), 4.6, 2)
	local pb = poste(m, D.X0 + 3, D.Z + D.LARGURA / 2 + 0.4, topo - 2, topo + 3.4)
	pb.Name = "PosteBarco"
	local att = Instance.new("Attachment")
	att.Name = "Prompt"
	att.Position = Vector3.new(0, 1.2, 0)
	att.Parent = pb
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PegarBarco"
	prompt.ActionText = "Pegar barco"
	prompt.ObjectText = "Seu barco (Lago da Névoa)"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = Config.SPAWNER.DIST_PROMPT
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.Parent = att
	m.Parent = pai
	prompt.Triggered:Connect(function(plr)
		local ok, err = pcall(function() require(script.Parent.Barcos).pedirNaDoca(plr, g.vagas, g.areas) end)
		if not ok then warn("[Lago] doca: " .. tostring(err)) end
	end)
	return { model = m, prompt = prompt, vagas = g.vagas, areas = g.areas }
end

--- Trapiche simples da ilha do chalé (sem spawner), saindo para -X da margem oeste da ilha.
local function trapiche(pai, il)
	local m = Instance.new("Model")
	m.Name = "TrapicheIlha"
	local z = il.z - 4
	local x0 = il.x - il.r + 8
	for k = 0, 16 do
		parte(m, "Tabua", Vector3.new(0.9, 0.3, 5), CFrame.new(x0 - k * 1.02, 1.85, z))
	end
	for k = 0, 16, 5 do
		for _, dz in ipairs({ -2.7, 2.7 }) do poste(m, x0 - k * 1.02, z + dz, -6, 2.4) end
	end
	m.Parent = pai
	return m
end

--- Névoa baixa sobre a água: N placas invisíveis (área grande) com partículas lentas e bem transparentes.
function Lago.nevoa(pai)
	local N = AJ.NEVOA
	local f = Instance.new("Folder")
	f.Name = "Nevoa"
	local rng = Random.new(Config.MUNDO.SEMENTE + 2)
	local feitos, tent = 0, 0
	while feitos < N.N and tent < 200 do
		tent += 1
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, 0.7)
		local x = LD.CENTRO.X + math.cos(a) * LD.EIXOS.X * r
		local z = LD.CENTRO.Z + math.sin(a) * LD.EIXOS.Z * r
		if Terreno.aguaEm(x, z) then
			feitos += 1
			local p = parte(f, "Nevoa", Vector3.new(110, 1, 90), CFrame.new(x, A.NIVEL + N.ALTURA, z), nil, Enum.Material.SmoothPlastic,
				{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
			local e = Instance.new("ParticleEmitter")
			e.Name = "Nevoa"
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Rate = N.TAXA
			e.Lifetime = NumberRange.new(N.VIDA[1], N.VIDA[2])
			e.Speed = NumberRange.new(0.4, 1.2)
			e.SpreadAngle = Vector2.new(180, 8)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, N.TAMANHO[1]), NumberSequenceKeypoint.new(1, N.TAMANHO[2]) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, N.TRANSP),
				NumberSequenceKeypoint.new(0.7, N.TRANSP), NumberSequenceKeypoint.new(1, 1) })
			e.Color = ColorSequence.new(Color3.fromRGB(228, 234, 236))
			e.LightInfluence = 1
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-4, 4)
			e.Acceleration = Vector3.new(0.3, 0.02, 0)
			e.Parent = p
		end
	end
	f.Parent = pai
	return f, feitos
end

--- Monta tudo em pai (pasta "Lago"). -> { pousada, cabana, doca, nevoa, origem = { pousada, cabana } }
function Lago.construir(pai)
	local f = Instance.new("Folder")
	f.Name = "Lago"
	f.Parent = pai
	local r = { origem = {} }
	local P = LD.POUSADA
	local cfP = CFrame.new(AJ.POUSADA.X, P.Y - AJ.POUSADA.AFUNDAR, P.Z) * CFrame.Angles(0, AJ.POUSADA.GIRO, 0)
	local m, mot = Lago.malha("lago_pousada", cfP, f)
	if not m then
		warn("[Lago] pousada: " .. tostring(mot))
		m = reserva("lago_pousada", cfP, f, 26, 16)
	end
	m.Name = "Pousada"
	r.pousada, r.origem.pousada = m, m:GetAttribute("Origem")
	placa(f, cfP * CFrame.new(20.05, 7.2, 0) * CFrame.Angles(0, -math.pi / 2, 0), AJ.PLACA, 5.6, 1.3).Name = "PlacaPousada"
	local il = LD.ILHAS[1]
	local cfC = CFrame.new(il.x, LD.CHALE.Y - AJ.CABANA.AFUNDAR, il.z) * CFrame.Angles(0, AJ.CABANA.GIRO, 0)
	local c, motC = Lago.malha("lago_cabana", cfC, f)
	if not c then
		warn("[Lago] cabana: " .. tostring(motC))
		c = reserva("lago_cabana", cfC, f, 12, 10)
	end
	c.Name = "Cabana"
	r.cabana, r.origem.cabana = c, c:GetAttribute("Origem")
	trapiche(f, il)
	r.doca = Lago.doca(f)
	local _, nN = Lago.nevoa(f)
	r.nevoa = nN
	return r
end

return Lago
