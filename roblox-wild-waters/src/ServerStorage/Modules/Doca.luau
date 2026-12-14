-- Wild Waters: doca de madeira na margem norte do Rio Esmeralda (Parts WoodPlanks por enquanto; modelos depois).
-- Deck do barranco até a cabeça em T (ponto de pesca), postes, banco, lampião, placa, SpawnLocation no começo do deck,
-- poste do barco (ProximityPrompt do spawner) e as vagas de barco ao lado do deck. Story: WILD-FATIA.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local D, A = Config.DOCA, Config.AGUA
local Doca = {}

local MADEIRA = Color3.fromRGB(120, 88, 60)
local MADEIRA_ESCURA = Color3.fromRGB(78, 58, 42)

local function parte(pai, nome, tam, cf, cor, material, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor or MADEIRA
	p.Material = material or Enum.Material.WoodPlanks
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = pai
	return p
end
local function poste(pai, nome, x, z, y0, y1, raio)
	local h = y1 - y0
	local p = parte(pai, nome, Vector3.new(h, raio * 2, raio * 2), CFrame.new(x, y0 + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2),
		MADEIRA_ESCURA, Enum.Material.Wood)
	p.Shape = Enum.PartType.Cylinder
	return p
end

--- Geometria pura (sem Instances): pontos da doca a partir do relevo. -> tabela de números/vetores
function Doca.geometria()
	local x0 = D.X
	local ze = Terreno.margemNorte(x0)
	return {
		x0 = x0, borda = ze, zTerra = ze + D.TERRA, zAgua = ze - D.AGUA, topo = D.ALTURA,
		zCabeca = ze - D.AGUA - D.CABECA.FUNDO,
		zSpawn = ze - Config.EXPERIENCIA.SPAWN_Z, -- centro do SpawnLocation (no píer, sobre a água)
	}
end

--- Áreas pisáveis do píer (Shared/Experiencia.areasDoca): saída do barco no ponto seguro mais perto.
function Doca.areas() return require(RS.Shared.Experiencia).areasDoca(Doca.geometria()) end

--- CFrames das vagas de barco (origem = fundo do casco, proa para o rio = -Z).
function Doca.vagas()
	local g = Doca.geometria()
	local t = {}
	for i = 1, D.VAGAS do
		local x = g.x0 + D.LARGURA / 2 + D.VAGA_AFASTAR + Config.BARCO.CASCO.X / 2 + (i - 1) * D.VAGA_PASSO
		table.insert(t, CFrame.new(x, A.NIVEL - Config.BARCO.CALADO + 0.15, g.borda - D.VAGA_Z))
	end
	return t
end

--- Monta a doca em pai. -> { model, spawn, prompt, vagas, pontoPesca, geometria }
function Doca.construir(pai)
	local g = Doca.geometria()
	local m = Instance.new("Model")
	m.Name = "Doca"
	local x0, topo = g.x0, g.topo
	local esp = 0.3
	-- SpawnLocation no píer, já sobre a água, OLHANDO PARA O RIO (-Z): a cabeça em T (ponto de pesca) à frente
	-- (WILD-EXPERIENCIA; antes ficava no começo do deck em terra). O personagem nasce com a frente do SpawnLocation.
	local zs = g.zSpawn
	local sp = Instance.new("SpawnLocation")
	sp.Name = "SpawnDoca"
	sp.Anchored = true
	sp.Size = Vector3.new(D.LARGURA, esp, D.TERRA_SPAWN)
	sp.CFrame = CFrame.lookAt(Vector3.new(x0, topo - esp / 2, zs), Vector3.new(x0, topo - esp / 2, zs - 1))
	sp.Material = Enum.Material.WoodPlanks
	sp.Color = MADEIRA
	sp.Neutral = true
	sp.Duration = 0
	sp.TopSurface = Enum.SurfaceType.Smooth
	sp.Parent = m
	-- tábuas do deck (atravessadas)
	local deck = Instance.new("Folder")
	deck.Name = "Deck"
	deck.Parent = m
	local z = g.zTerra
	local n = 0
	local s0, s1 = zs - D.TERRA_SPAWN / 2, zs + D.TERRA_SPAWN / 2
	local function tabua(zTopo, comp)
		n += 1
		local tom = 0.92 + 0.08 * math.sin(n * 2.7)
		parte(deck, "Tabua", Vector3.new(D.LARGURA, esp, comp), CFrame.new(x0, topo - esp / 2, zTopo - comp / 2),
			Color3.new(MADEIRA.R * tom, MADEIRA.G * tom, MADEIRA.B * tom))
	end
	while z - D.TABUA > g.zAgua do
		if z > s0 and z - D.TABUA < s1 then
			local resto = z - s1 - D.VAO -- tábua cortada encostando no SpawnLocation (sem buraco no deck)
			if resto > 0.15 then tabua(z, resto) end
			z = s0 - D.VAO -- pula o trecho do SpawnLocation
		else
			tabua(z, D.TABUA)
			z = z - D.TABUA - D.VAO
		end
	end
	-- cabeça em T (tábuas ao longo de Z)
	local CL = D.CABECA.LARGURA
	local x = x0 - CL / 2 + D.TABUA / 2
	while x <= x0 + CL / 2 - D.TABUA / 2 + 1e-6 do
		n += 1
		local tom = 0.92 + 0.08 * math.sin(n * 2.7)
		parte(deck, "Tabua", Vector3.new(D.TABUA, esp, D.CABECA.FUNDO), CFrame.new(x, topo - esp / 2, g.zAgua - D.CABECA.FUNDO / 2),
			Color3.new(MADEIRA.R * tom, MADEIRA.G * tom, MADEIRA.B * tom))
		x = x + D.TABUA + D.VAO
	end
	-- longarinas e postes
	local est = Instance.new("Folder")
	est.Name = "Estrutura"
	est.Parent = m
	for _, lado in ipairs({ -1, 1 }) do
		local xl = x0 + lado * (D.LARGURA / 2 - 0.5)
		parte(est, "Longarina", Vector3.new(0.6, 0.6, g.zTerra - g.zAgua), CFrame.new(xl, topo - esp - 0.3, (g.zTerra + g.zAgua) / 2),
			MADEIRA_ESCURA, Enum.Material.Wood)
		local zp = g.zTerra - 1
		while zp > g.zAgua do
			poste(est, "Poste", x0 + lado * (D.LARGURA / 2 + 0.3), zp, D.POSTE_FUNDO, topo + 0.5, 0.45)
			zp = zp - D.POSTE_PASSO
		end
	end
	for _, xp in ipairs({ x0 - CL / 2 + 0.4, x0 - CL / 4, x0 + CL / 4, x0 + CL / 2 - 0.4 }) do
		for _, zp in ipairs({ g.zAgua - 0.4, g.zCabeca + 0.4 }) do
			poste(est, "Poste", xp, zp, D.POSTE_FUNDO, topo + 0.6, 0.45)
		end
	end
	-- cabeços de amarração
	for _, xp in ipairs({ x0 - CL / 2 + 1.5, x0 + CL / 2 - 1.5 }) do
		parte(est, "Cabeco", Vector3.new(0.7, 0.8, 0.7), CFrame.new(xp, topo + 0.4, g.zCabeca + 1), MADEIRA_ESCURA, Enum.Material.Metal)
	end
	-- ponto de pesca: banco virado para o rio + porta-vara (peixes vêm depois)
	local pesca = Instance.new("Folder")
	pesca.Name = "PontoDePesca"
	pesca.Parent = m
	local xb = x0 - CL / 4
	parte(pesca, "Banco", Vector3.new(4, 0.3, 1.2), CFrame.new(xb, topo + 1.3, g.zAgua - 2.5), MADEIRA, Enum.Material.WoodPlanks)
	for _, dx in ipairs({ -1.6, 1.6 }) do
		parte(pesca, "PeBanco", Vector3.new(0.3, 1.15, 1), CFrame.new(xb + dx, topo + 0.58, g.zAgua - 2.5), MADEIRA_ESCURA, Enum.Material.Wood)
	end
	local ponto = parte(pesca, "Ponto", Vector3.new(4, 0.2, 2), CFrame.new(xb, topo + 0.1, g.zCabeca + 1.2), MADEIRA, Enum.Material.WoodPlanks,
		{ Transparency = 1, CanCollide = false, CanTouch = false })
	ponto:SetAttribute("PontoDePesca", true)
	local suporte = parte(pesca, "PortaVara", Vector3.new(0.25, 1.4, 0.25), CFrame.new(xb + 2.4, topo + 0.7, g.zCabeca + 0.3), MADEIRA_ESCURA, Enum.Material.Metal)
	suporte.Name = "PortaVara"
	-- lampião (luz quente para o fim de tarde)
	local xl = x0 + CL / 2 - 1
	poste(est, "PosteLampiao", xl, g.zAgua - 1, topo, topo + 6, 0.2)
	local bulbo = parte(est, "Lampiao", Vector3.new(0.7, 0.9, 0.7), CFrame.new(xl, topo + 6.2, g.zAgua - 1), Color3.fromRGB(255, 205, 140), Enum.Material.Neon)
	-- WILD-TEMPO-ECONOMIA: lampiões acendem à noite (atributo LuzNoturna -> Modules/Tempo); um em cada ponta da cabeça
	local function lampiao(b)
		b:SetAttribute("LuzNoturna", true)
		local luz = Instance.new("PointLight")
		luz.Color = Color3.fromRGB(255, 196, 130)
		luz.Range = 18
		luz.Brightness = 1.6
		luz.Shadows = false
		luz:SetAttribute("LuzNoturna", true)
		luz.Parent = b
	end
	lampiao(bulbo)
	local xl2 = x0 - CL / 2 + 1
	poste(est, "PosteLampiao", xl2, g.zAgua - 1, topo, topo + 6, 0.2)
	lampiao(parte(est, "Lampiao", Vector3.new(0.7, 0.9, 0.7), CFrame.new(xl2, topo + 6.2, g.zAgua - 1), Color3.fromRGB(255, 205, 140), Enum.Material.Neon))
	-- placa
	local xs = x0 - D.LARGURA / 2 - 2.5
	poste(est, "PostePlaca", xs, g.zTerra - 2, topo - 2.5, topo + 4.2, 0.22)
	local placa = parte(est, "Placa", Vector3.new(4.6, 2, 0.25), CFrame.new(xs, topo + 3.4, g.zTerra - 2.3), MADEIRA, Enum.Material.Wood)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.PixelsPerStud = 50
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "RIO ESMERALDA"
	t.TextScaled = true
	t.Font = Enum.Font.Merriweather
	t.TextColor3 = Color3.fromRGB(242, 228, 200)
	t.Parent = sg
	sg.Parent = placa
	-- poste do barco (spawner)
	local xpb = x0 + D.LARGURA / 2 + 0.3
	local pb = poste(est, "PosteBarco", xpb, g.zTerra - D.TERRA_SPAWN - 1, topo - 2, topo + 3.4, 0.35)
	pb.Name = "PosteBarco"
	parte(est, "PlacaBarco", Vector3.new(0.2, 1.2, 2.2), CFrame.new(xpb + 0.4, topo + 2.6, g.zTerra - D.TERRA_SPAWN - 1),
		Color3.fromRGB(196, 120, 52), Enum.Material.Wood)
	local att = Instance.new("Attachment")
	att.Name = "Prompt"
	att.Position = Vector3.new(0, 1.2, 0)
	att.Parent = pb
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PegarBarco"
	prompt.ActionText = "Pegar barco"
	prompt.ObjectText = "Seu barco (troque na Loja de Barcos)"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = Config.SPAWNER.DIST_PROMPT
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.Parent = att
	m.Parent = pai
	return { model = m, spawn = sp, prompt = prompt, vagas = Doca.vagas(), pontoPesca = ponto, geometria = g }
end

return Doca
