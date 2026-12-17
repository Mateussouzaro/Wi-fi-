-- Vitrine VIP: uma loja de vidro no lado +X do Encontro com as Edições VIP (CarCatalog.vip) girando em giratórios
-- com anel dourado. Na frente de cada carro, uma placa com o nome e o preço em Robux; com o passe à venda
-- (LojaRobux.disponivel), um botão (ProximityPrompt) que chama aoTocar(jogador, carId): o Bootstrap decide entre
-- comprar (Robux.oferecer) e dirigir (quem tem o passe sai com o carro em Vitrine.SAIDA). Sem id no Roblox, a placa
-- diz "EM BREVE" e não há botão.
-- Tudo é medido a partir do centro do Encontro, igual nos dois mapas. Workspace.VitrineVIP guarda os carros (filhos
-- diretos, girados no cliente pelo Exposicao.client) e a pasta Estrutura (piso, giratórios, vidro, teto, placas, luzes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CarCatalog = require(ReplicatedStorage.Shared.CarCatalog)
local LojaRobux = require(ReplicatedStorage.Shared.LojaRobux)
local Exposicao = require(script.Parent.Exposicao)

local Vitrine = {}

Vitrine.NOME = "VitrineVIP"
Vitrine.GIRO = 0.25 -- rad/s, como a vitrine central
-- a loja, a partir do centro do Encontro: x de x0 (a frente, virada para o palco) a x1, z de -z a +z
-- (o lote vai de -85 a 85; as vagas ficam em z = ±70 e o palco central tem raio 23.5)
Vitrine.AREA = { x0 = 41, x1 = 73, z = 38.5 }
Vitrine.PISO = 0.5 -- topo do piso da loja acima do chão do Encontro (o asfalto do lote está em 0.2)
Vitrine.ALTURA = 12 -- paredes de vidro, a partir do piso
Vitrine.PORTA = { z = 31, largura = 8, altura = 8.5 } -- duas portas na frente, em z = ±31
Vitrine.GIRATORIO_X = 59
Vitrine.GIRATORIO_Z = { -25, 0, 25 } -- um carro em cada, na ordem de CarCatalog.vip
Vitrine.RAIO = 11 -- raio dos giratórios (e da barreira invisível em volta de cada carro)
Vitrine.TOPO = 1.2 -- topo dos giratórios acima do chão do Encontro
Vitrine.ANGULO = 55 -- graus: os carros começam de três quartos para o corredor
Vitrine.PLACA_X = 46.4 -- as placas, no corredor entre a frente e os giratórios
Vitrine.PROMPT_DIST = 12 -- alcance do botão (studs)
Vitrine.SAIDA = Vector3.new(32, 0, 0) -- onde nasce o carro VIP de quem tem o passe, virado para -Z
Vitrine.CORES = {
	vidro = Color3.fromRGB(170, 215, 235),
	metal = Color3.fromRGB(42, 42, 48),
	ouro = Color3.fromRGB(255, 190, 40),
	piso = Color3.fromRGB(28, 28, 34),
	giratorio = Color3.fromRGB(70, 70, 78),
	placa = Color3.fromRGB(16, 16, 22),
	luz = Color3.fromRGB(255, 240, 215),
}

local function peca(parent: Instance, nome: string, size: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = cor
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- cilindro deitado no chão (o eixo do Roblox é o X da peça): altura h, raio r, centro em pos
local function disco(parent: Instance, nome: string, h: number, r: number, pos: Vector3, cor: Color3, material: Enum.Material, props: { [string]: any }?): Part
	local p = peca(parent, nome, Vector3.new(h, 2 * r, 2 * r), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), cor, material, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- texto numa face da peça (linhas de cima para baixo: { texto, cor, fonte, altura em fração })
local function letreiro(p: BasePart, face: Enum.NormalId, linhas: { { any } })
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	gui.Parent = p
	local y = 0
	for i, l in ipairs(linhas) do
		local t = Instance.new("TextLabel")
		t.Name = "Linha" .. i
		t.Size = UDim2.fromScale(0.92, l[4])
		t.Position = UDim2.fromScale(0.04, y)
		t.BackgroundTransparency = 1
		t.Text = l[1]
		t.TextColor3 = l[2]
		t.Font = l[3]
		t.TextScaled = true
		t.Parent = gui
		y += l[4]
	end
end

-- a casca de vidro: piso, paredes (frente com duas portas), teto, colunas, frisos de neon dourado e o letreiro
local function estrutura(f: Folder, c: Vector3)
	local a, cor = Vitrine.AREA, Vitrine.CORES
	local x0, x1, zz = c.X + a.x0, c.X + a.x1, a.z
	local w, piso = a.x1 - a.x0, c.Y + Vitrine.PISO
	local topo = piso + Vitrine.ALTURA
	local cx = (x0 + x1) / 2
	local vidro = { Transparency = 0.65, Reflectance = 0.15, CastShadow = false }
	peca(f, "Piso", Vector3.new(w, 0.3, 2 * zz), CFrame.new(cx, piso - 0.15, c.Z), cor.piso, Enum.Material.Marble, { Reflectance = 0.12 })
	-- paredes de vidro (sólidas: só se entra pelas portas)
	local h = Vitrine.ALTURA
	peca(f, "VidroFundo", Vector3.new(0.4, h, 2 * zz), CFrame.new(x1 - 0.2, piso + h / 2, c.Z), cor.vidro, Enum.Material.Glass, vidro)
	for _, s in { -1, 1 } do
		peca(f, "VidroLado", Vector3.new(w, h, 0.4), CFrame.new(cx, piso + h / 2, c.Z + s * (zz - 0.2)), cor.vidro, Enum.Material.Glass, vidro)
	end
	local pz, meia, ph = Vitrine.PORTA.z, Vitrine.PORTA.largura / 2, Vitrine.PORTA.altura
	local function frente(z0: number, z1: number, y0: number, y1: number, nome: string)
		peca(f, nome, Vector3.new(0.4, y1 - y0, z1 - z0), CFrame.new(x0 + 0.2, piso + (y0 + y1) / 2, c.Z + (z0 + z1) / 2), cor.vidro, Enum.Material.Glass, vidro)
	end
	frente(-(pz - meia), pz - meia, 0, h, "VidroFrente")
	for _, s in { -1, 1 } do
		local z0, z1 = pz + meia, zz
		if s < 0 then
			z0, z1 = -zz, -(pz + meia)
		end
		frente(z0, z1, 0, h, "VidroFrente")
		frente(s * pz - meia, s * pz + meia, ph, h, "VidroPorta") -- vidro em cima da porta
	end
	peca(f, "VidroTeto", Vector3.new(w, 0.4, 2 * zz), CFrame.new(cx, topo + 0.2, c.Z), cor.vidro, Enum.Material.Glass, { Transparency = 0.55, Reflectance = 0.2, CastShadow = false })
	-- colunas de metal: cantos e batentes das portas
	local colunas = { { x0 + 0.5, -zz + 0.5 }, { x0 + 0.5, zz - 0.5 }, { x1 - 0.5, -zz + 0.5 }, { x1 - 0.5, zz - 0.5 } }
	for _, s in { -1, 1 } do
		table.insert(colunas, { x0 + 0.5, s * (pz - meia - 0.5) })
		table.insert(colunas, { x0 + 0.5, s * (pz + meia + 0.5) })
	end
	for _, xz in colunas do
		peca(f, "Coluna", Vector3.new(1, h + 0.4, 1), CFrame.new(xz[1], piso + (h + 0.4) / 2, c.Z + xz[2]), cor.metal, Enum.Material.Metal)
	end
	-- frisos dourados em volta do teto
	local neon = { CanCollide = false, CastShadow = false }
	peca(f, "NeonTeto", Vector3.new(0.4, 0.4, 2 * zz), CFrame.new(x0 + 0.2, topo + 0.6, c.Z), cor.ouro, Enum.Material.Neon, neon)
	peca(f, "NeonTeto", Vector3.new(0.4, 0.4, 2 * zz), CFrame.new(x1 - 0.2, topo + 0.6, c.Z), cor.ouro, Enum.Material.Neon, neon)
	for _, s in { -1, 1 } do
		peca(f, "NeonTeto", Vector3.new(w, 0.4, 0.4), CFrame.new(cx, topo + 0.6, c.Z + s * (zz - 0.2)), cor.ouro, Enum.Material.Neon, neon)
	end
	-- letreiro em cima da frente, virado para o palco (-X)
	local placa = peca(f, "Letreiro", Vector3.new(0.4, 4, 30), CFrame.new(x0 - 0.2, topo + 2.6, c.Z), cor.placa, Enum.Material.SmoothPlastic)
	letreiro(placa, Enum.NormalId.Left, { { "VITRINE VIP", cor.ouro, Enum.Font.GothamBlack, 1 } })
end

-- um giratório com o carro, a luz de cima, a barreira e a placa (com o botão, se o passe estiver à venda)
local function giratorio(f: Folder, carros: Folder, c: Vector3, def, z: number, aoTocar: ((Player, string) -> ())?)
	local cor = Vitrine.CORES
	local x = c.X + Vitrine.GIRATORIO_X
	local piso, topo = c.Y + Vitrine.PISO, c.Y + Vitrine.TOPO
	disco(f, "Giratorio", topo - piso, Vitrine.RAIO, Vector3.new(x, (piso + topo) / 2, c.Z + z), cor.giratorio, Enum.Material.Metal, { Reflectance = 0.25 })
	disco(f, "AnelOuro", 0.4, Vitrine.RAIO + 0.4, Vector3.new(x, piso + 0.2, c.Z + z), cor.ouro, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	disco(f, "Barreira", 7, Vitrine.RAIO, Vector3.new(x, topo + 3.5, c.Z + z), cor.vidro, Enum.Material.SmoothPlastic, { Transparency = 1, CastShadow = false, CanTouch = false })
	-- holofote no teto
	local holofote = peca(f, "Holofote", Vector3.new(2, 0.3, 2), CFrame.new(x, piso + Vitrine.ALTURA - 0.15, c.Z + z), cor.luz, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Bottom
	luz.Angle = 70
	luz.Range = 18
	luz.Brightness = 4
	luz.Color = cor.luz
	luz.Parent = holofote

	local cf = CFrame.new(x, topo, c.Z + z) * CFrame.Angles(0, math.rad(Vitrine.ANGULO), 0)
	local m = Exposicao.place(def, cf, carros, "Vitrine_" .. def.id)
	if m then
		m:SetAttribute("Girar", Vitrine.GIRO)
	end

	-- a placa no corredor, virada para quem entra (-X), num pé de metal
	local px = c.X + Vitrine.PLACA_X
	peca(f, "Pedestal", Vector3.new(0.5, 1, 0.5), CFrame.new(px, piso + 0.5, c.Z + z), cor.metal, Enum.Material.Metal)
	local placa = peca(f, "Placa_" .. def.id, Vector3.new(0.3, 2.6, 6), CFrame.new(px, piso + 2.3, c.Z + z), cor.placa, Enum.Material.SmoothPlastic)
	local item = LojaRobux.porChave[def.passe]
	local aVenda = LojaRobux.disponivel(def.passe)
	letreiro(placa, Enum.NormalId.Left, {
		{ def.name, Color3.new(1, 1, 1), Enum.Font.GothamBlack, 0.42 },
		{ item and LojaRobux.preco(item.robux, true) or "", cor.ouro, Enum.Font.GothamBold, 0.33 },
		{ aVenda and "EDIÇÃO VIP" or "EM BREVE", Color3.fromRGB(190, 190, 200), Enum.Font.GothamBold, 0.25 },
	})
	if aVenda then
		local ponto = Instance.new("Attachment")
		ponto.Name = "Botao"
		ponto.Position = Vector3.new(-0.8, 0.4, 0)
		ponto.Parent = placa
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = def.name
		prompt.ActionText = "Comprar" -- o Vitrine.client troca por "Dirigir" para quem tem o passe
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = Vitrine.PROMPT_DIST
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("CarId", def.id)
		prompt:SetAttribute("Passe", def.passe)
		prompt.Parent = ponto
		if aoTocar then
			prompt.Triggered:Connect(function(player: Player)
				aoTocar(player, def.id)
			end)
		end
	end
end

-- Monta (ou troca) a Vitrine VIP no Encontro de centro `center`. aoTocar(jogador, carId): o botão de um carro.
function Vitrine.build(center: Vector3, aoTocar: ((Player, string) -> ())?): Folder
	local old = Workspace:FindFirstChild(Vitrine.NOME)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = Vitrine.NOME
	local f = Instance.new("Folder")
	f.Name = "Estrutura"
	f.Parent = folder
	estrutura(f, center)
	for i, def in ipairs(CarCatalog.vip) do
		local z = Vitrine.GIRATORIO_Z[i]
		if z then
			giratorio(f, folder, center, def, z, aoTocar)
		end
	end
	folder.Parent = Workspace
	return folder
end

return Vitrine
