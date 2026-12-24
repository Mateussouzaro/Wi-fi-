-- Wild Waters: as duas lojas na doca (Parts de madeira; Story: WILD-LOJAS). Nada flutua: tablado no chão do Terrain
-- (Terreno.coluna) com pés até abaixo do relevo, postes, balcão, telhado de duas águas, placa com SurfaceGui, vendedor
-- de Parts e ProximityPrompt que abre o painel da loja (o Boot manda { tipo = "abrir", aba } no remoto Loja).
--   "LojaDeBarcos": em terra, a leste do píer, ao lado das vagas de barco; vitrine com um barquinho e remos.
--   "LojaDePesca": em terra, ao norte da peixaria (mesma frente, para o píer); porta-varas com as 5 cores dos níveis.
-- Os corredores pisáveis (tests/test_experiencia.lua) continuam livres: as lojas ficam fora do píer e da rampa.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local D = Config.DOCA
local LojasMundo = {}

local MAD, MADE, TELHA = Color3.fromRGB(132, 98, 66), Color3.fromRGB(84, 62, 44), Color3.fromRGB(96, 58, 44)

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function parte(pai, nome, tam, cf, cor, mat, extra)
	local p = nova("Part", pai, nome, { Size = tam, CFrame = cf, Color = cor or MAD, Material = mat or Enum.Material.WoodPlanks,
		Anchored = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	for k, v in pairs(extra or {}) do p[k] = v end
	return p
end

--- Onde ficam as lojas (geometria da Doca). -> { barcos = CFrame, pesca = CFrame } (chão; frente = -Z local)
function LojasMundo.lugares(g)
	-- loja de barcos: a leste do píer, em terra firme (margem + 9 studs), frente para o oeste (o píer)
	local xb = g.x0 + D.LARGURA / 2 + 12
	local zb = Terreno.margemNorte(xb) + 9
	-- loja de pesca: ao norte da peixaria (Mercado.lugar: x0 - LARGURA/2 - 9, zTerra - 4), frente para o leste (o píer)
	local xp = g.x0 - D.LARGURA / 2 - 9
	local zp = g.zTerra + 7.5
	local function chao(x, z) return math.max(Terreno.coluna(x, z), g.topo - 0.3) end
	return {
		barcos = CFrame.new(xb, chao(xb, zb), zb) * CFrame.Angles(0, math.pi / 2, 0), -- frente (-Z local) para -X
		pesca = CFrame.new(xp, chao(xp, zp), zp) * CFrame.Angles(0, -math.pi / 2, 0), -- frente para +X
	}
end

--- Barraca: tablado, pés, postes, paredes do fundo e dos lados, balcão, telhado, placa. -> model, balcao
local function barraca(pai, nome, cf, titulo, corPlaca)
	local m = nova("Model", pai, nome)
	local W, F = 10, 8 -- largura (X local) e fundo (Z local)
	parte(m, "Tablado", Vector3.new(W, 0.5, F), cf * CFrame.new(0, 0.25, 0.5))
	for _, x in ipairs({ -W / 2 + 0.4, W / 2 - 0.4 }) do
		for _, z in ipairs({ -F / 2 + 0.9, F / 2 + 0.1 }) do
			parte(m, "Pe", Vector3.new(0.6, 3, 0.6), cf * CFrame.new(x, -1.3, z), MADE, Enum.Material.Wood) -- entra no chão
			parte(m, "Poste", Vector3.new(0.4, 6.6, 0.4), cf * CFrame.new(x, 3.8, z), MADE, Enum.Material.Wood)
		end
	end
	parte(m, "Fundo", Vector3.new(W - 0.8, 6.6, 0.3), cf * CFrame.new(0, 3.8, F / 2 + 0.25), MAD)
	for _, x in ipairs({ -W / 2 + 0.25, W / 2 - 0.25 }) do
		parte(m, "Lado", Vector3.new(0.3, 3.2, F - 1.2), cf * CFrame.new(x, 2.1, 1), MAD)
	end
	local balcao = parte(m, "Balcao", Vector3.new(W - 2, 2.4, 1.4), cf * CFrame.new(0, 1.7, -2.2), MAD, Enum.Material.Wood)
	parte(m, "Tampo", Vector3.new(W - 1.6, 0.2, 1.8), cf * CFrame.new(0, 3, -2.2), MADE, Enum.Material.Wood)
	-- telhado de duas águas (cumeeira ao longo de X) + cumeeira
	local inc = math.rad(24)
	for _, lado in ipairs({ -1, 1 }) do
		parte(m, "Telhado", Vector3.new(W + 1.2, 0.3, F / 2 / math.cos(inc) + 0.9),
			cf * CFrame.new(0, 7.1 + math.tan(inc) * F / 4, 0.5 + lado * F / 4) * CFrame.Angles(-lado * inc, 0, 0), TELHA)
	end
	parte(m, "Cumeeira", Vector3.new(W + 1.4, 0.4, 0.5), cf * CFrame.new(0, 7.25 + math.tan(inc) * F / 2, 0.5), MADE, Enum.Material.Wood)
	-- placa na frente, presa sob o beiral
	local placa = parte(m, "Placa", Vector3.new(6.4, 1.4, 0.25), cf * CFrame.new(0, 6.35, -F / 2 - 0.1), corPlaca, Enum.Material.Wood)
	for _, x in ipairs({ -2.6, 2.6 }) do
		parte(m, "Corrente", Vector3.new(0.12, 0.5, 0.12), cf * CFrame.new(x, 7.2, -F / 2 - 0.1), MADE, Enum.Material.Metal)
	end
	local sg = nova("SurfaceGui", placa, "Texto", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 1 })
	nova("TextLabel", sg, "Rotulo", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = titulo, TextScaled = true,
		Font = Enum.Font.Merriweather, TextColor3 = Color3.fromRGB(250, 238, 210) })
	-- a placa olha para -Z local: a Front da Part aponta para -Z, igual à frente da barraca
	-- WILD-TEMPO-ECONOMIA: luz da loja sob o beiral, acesa à noite (atributo LuzNoturna -> Modules/Tempo)
	local lamp = parte(m, "Lampada", Vector3.new(0.8, 0.5, 0.8), cf * CFrame.new(0, 5.9, -F / 2 + 1), Color3.fromRGB(255, 214, 150),
		Enum.Material.Neon, { CanCollide = false })
	lamp:SetAttribute("LuzNoturna", true)
	local l = nova("PointLight", lamp, "Luz", { Color = Color3.fromRGB(255, 200, 140), Range = 20, Brightness = 1.8, Shadows = false })
	l:SetAttribute("LuzNoturna", true)
	return m, balcao
end

local function vendedor(pai, cf, cor, nome)
	local npc = nova("Model", pai, "Vendedor")
	local pele = Color3.fromRGB(196, 150, 112)
	local base = cf * CFrame.new(0, 0.5, 0.6)
	parte(npc, "PernaE", Vector3.new(0.9, 2, 0.9), base * CFrame.new(-0.5, 1, 0), Color3.fromRGB(52, 52, 60), Enum.Material.SmoothPlastic)
	parte(npc, "PernaD", Vector3.new(0.9, 2, 0.9), base * CFrame.new(0.5, 1, 0), Color3.fromRGB(52, 52, 60), Enum.Material.SmoothPlastic)
	local tronco = parte(npc, "Tronco", Vector3.new(2, 2, 1), base * CFrame.new(0, 3, 0), cor, Enum.Material.SmoothPlastic)
	parte(npc, "BracoE", Vector3.new(0.9, 2, 0.9), base * CFrame.new(-1.45, 3, -0.3) * CFrame.Angles(math.rad(25), 0, 0), pele, Enum.Material.SmoothPlastic)
	parte(npc, "BracoD", Vector3.new(0.9, 2, 0.9), base * CFrame.new(1.45, 3, -0.3) * CFrame.Angles(math.rad(25), 0, 0), pele, Enum.Material.SmoothPlastic)
	local cabeca = parte(npc, "Cabeca", Vector3.new(1.2, 1.2, 1.2), base * CFrame.new(0, 4.6, 0), pele, Enum.Material.SmoothPlastic,
		{ Shape = Enum.PartType.Ball })
	parte(npc, "Bone", Vector3.new(1.3, 0.35, 1.5), base * CFrame.new(0, 5.15, -0.15), cor, Enum.Material.Fabric)
	for _, x in ipairs({ -0.25, 0.25 }) do
		parte(npc, "Olho", Vector3.new(0.14, 0.14, 0.06), base * CFrame.new(x, 4.75, -0.58), Color3.fromRGB(20, 20, 24), Enum.Material.SmoothPlastic)
	end
	for _, p in ipairs(npc:GetChildren()) do p.CanCollide = false end
	npc.PrimaryPart = tronco
	local bb = nova("BillboardGui", cabeca, "Nome", { Size = UDim2.fromOffset(160, 40), StudsOffset = Vector3.new(0, 2.2, 0),
		AlwaysOnTop = false, MaxDistance = 60 })
	nova("TextLabel", bb, "Rotulo", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = nome, TextScaled = true,
		Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4 })
	return npc
end

local function prompt(balcao, nome, acao, objeto)
	local att = nova("Attachment", balcao, "Prompt", { Position = Vector3.new(0, 1.8, 0) })
	return nova("ProximityPrompt", att, nome, { ActionText = acao, ObjectText = objeto, HoldDuration = 0,
		MaxActivationDistance = Config.LOJA.PROMPT_DIST, KeyboardKeyCode = Enum.KeyCode.E, RequiresLineOfSight = false })
end

--- Monta as duas lojas. g = Doca.geometria(). -> { barcos = { model, prompt, posicao }, pesca = { model, prompt, posicao } }
function LojasMundo.construir(pai, g)
	local lug = LojasMundo.lugares(g)
	-- loja de barcos
	local mb, bb = barraca(pai, "LojaDeBarcos", lug.barcos, "LOJA DE BARCOS", Color3.fromRGB(40, 92, 120))
	vendedor(mb, lug.barcos, Color3.fromRGB(40, 92, 120), "Barqueiro")
	local cf = lug.barcos
	parte(mb, "VitrineCasco", Vector3.new(1.6, 0.6, 3.6), cf * CFrame.new(-3, 3.45, -2.2) * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(64, 84, 62), Enum.Material.Metal)
	parte(mb, "VitrineBanco", Vector3.new(1.4, 0.15, 0.4), cf * CFrame.new(-3, 3.8, -2.2) * CFrame.Angles(0, math.pi / 2, 0), MAD, Enum.Material.Wood)
	for _, x in ipairs({ -2.2, -1.6 }) do
		parte(mb, "Remo", Vector3.new(0.2, 4.2, 0.35), cf * CFrame.new(x * 2, 3.2, 3.9) * CFrame.Angles(0, 0, math.rad(12)), MADE, Enum.Material.Wood)
	end
	parte(mb, "Boia", Vector3.new(0.5, 1.8, 1.8), cf * CFrame.new(3.2, 4.4, 3.95) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(230, 80, 50), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	local pb = prompt(bb, "AbrirLojaBarcos", "Loja de barcos", "Barqueiro")
	-- loja de pesca
	local mp, bp = barraca(pai, "LojaDePesca", lug.pesca, "LOJA DE PESCA", Color3.fromRGB(46, 110, 70))
	vendedor(mp, lug.pesca, Color3.fromRGB(46, 110, 70), "Vendedor de pesca")
	cf = lug.pesca
	parte(mp, "PortaVaras", Vector3.new(6, 0.3, 0.6), cf * CFrame.new(0, 1.2, 3.7), MADE, Enum.Material.Wood)
	for i, v in ipairs(Config.LOJA.VARAS) do
		local vara = parte(mp, "VaraExposta", Vector3.new(0.12, 5.4, 0.12), cf * CFrame.new(-2.4 + (i - 1) * 1.2, 3.9, 3.75) * CFrame.Angles(math.rad(-6), 0, 0),
			v.cores.Seg, Enum.Material.SmoothPlastic)
		vara.CanCollide = false
	end
	for i, c in ipairs({ Color3.fromRGB(200, 70, 60), Color3.fromRGB(240, 200, 60), Color3.fromRGB(70, 140, 220) }) do
		parte(mp, "CaixaIsca", Vector3.new(0.9, 0.5, 0.7), cf * CFrame.new(1.6 + (i - 1) * 1.05, 3.35, -2.2), c, Enum.Material.SmoothPlastic)
	end
	local pp = prompt(bp, "AbrirLojaPesca", "Loja de pesca", "Varas, molinetes e iscas")
	return { barcos = { model = mb, prompt = pb, posicao = bb.Position }, pesca = { model = mp, prompt = pp, posicao = bp.Position } }
end

return LojasMundo
