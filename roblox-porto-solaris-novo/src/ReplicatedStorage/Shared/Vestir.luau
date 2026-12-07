-- Veste um boneco com um visual do "Seu Personagem" (Shared/Aparencia): cor da pele, rosto, camisa, calça e
-- sapatos. O mesmo código veste:
--   * o personagem de verdade (servidor, Modules/Personagem): depois do Humanoid:ApplyDescription, que já tirou
--     as roupas e acessórios do avatar do Roblox e pôs o cabelo;
--   * o manequim da foto no Diário de Bordo (cliente, Livro.client), que também recebe o cabelo por Vestir.cabelo
--     porque ali não tem ApplyDescription.
-- Funciona em R15 e em R6. As roupas são roupas clássicas (Shirt/Pants com a nossa arte); os sapatos são peças
-- 3D soldadas no pé, sem massa e sem colisão (não mudam nada no andar nem no carro).
-- O rosto: numa cabeça clássica (Part, o R6) é o Decal "face" de sempre. Desde a migração das cabeças dinâmicas
-- (Roblox, 2026) a cabeça do R15 é uma MeshPart com o rosto do avatar pintado na malha, e um Decal nela não aparece
-- (cai num canto da malha): ali a cabeça de verdade fica invisível (cabelo e chapéus continuam presos nela) e uma
-- cabeça clássica (a malha "Head" de sempre), soldada no mesmo lugar e com a cor da pele, leva o nosso rosto.
local Aparencia = require(script.Parent.Aparencia)

local Vestir = {}

Vestir.SAPATOS = "Sapatos" -- Model com as peças dos dois pés
Vestir.CABELO = "CabeloPrevia" -- o cabelo do manequim (o do personagem de verdade vem do HumanoidDescription)
Vestir.CAMISA = "CamisaPorto"
Vestir.CALCA = "CalcaPorto"
Vestir.CABECA = "CabecaClassica" -- a cabeça clássica com o nosso rosto, por cima de uma cabeça dinâmica

-- A cabeça clássica é um cubo do tamanho do menor lado da cabeça de verdade, com a malha "Head" do Roblox nesta
-- escala (1 = a malha enche o cubo, do tamanho da cabeça do R15 clássico).
local CABECA_ESCALA = 1
-- Atributo com a transparência de antes do que Vestir escondeu (a cabeça dinâmica e os Decals dela).
local ESCONDIDO = "TransparenciaOriginal"

-- partes do corpo que levam a cor da pele (R15 e R6)
local PELE = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
	"Torso",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}
local CORES_CORPO = { "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" }

-- No R6 o pé é o fim da perna: a parte de baixo, com esta altura.
local PE_R6 = 0.34

local function apagar(modelo: Instance, nome: string)
	local velho = modelo:FindFirstChild(nome)
	while velho do
		velho:Destroy()
		velho = modelo:FindFirstChild(nome)
	end
end

local function pintarPele(modelo: Model, cor: Color3)
	for _, nome in PELE do
		local p = modelo:FindFirstChild(nome)
		if p and p:IsA("BasePart") then
			p.Color = cor
		end
	end
	local bc = modelo:FindFirstChildOfClass("BodyColors")
	if bc then
		local cores: any = bc
		for _, prop in CORES_CORPO do
			cores[prop] = cor
		end
	end
end

-- Cabeça dinâmica: uma MeshPart (desde a migração toda cabeça de R15 é), ou uma cabeça que deforma (FaceControls,
-- Bones) ou traz o rosto pintado (SurfaceAppearance). O rosto do avatar está na própria malha.
local function dinamica(cabeca: BasePart): boolean
	if cabeca:IsA("MeshPart") then
		return true
	end
	for _, c in cabeca:GetChildren() do
		if c:IsA("FaceControls") or c:IsA("SurfaceAppearance") or c:IsA("Bone") then
			return true
		end
	end
	return false
end

-- Esconde (guardando a transparência de antes, uma vez) e mostra de novo o que foi escondido.
local function esconder(x: any)
	if x:GetAttribute(ESCONDIDO) == nil then
		x:SetAttribute(ESCONDIDO, x.Transparency)
	end
	x.Transparency = 1
end
local function mostrar(x: any)
	local antes = x:GetAttribute(ESCONDIDO)
	if type(antes) == "number" then
		x.Transparency = antes
		x:SetAttribute(ESCONDIDO, nil)
	end
end

-- A cabeça dinâmica some (com os Decals que tiver: o "face" antigo de uma cabeça migrada aparece num canto) e uma
-- cabeça clássica no mesmo lugar, com a cor da pele, leva o nosso rosto. Soldada na cabeça de verdade, sem massa e
-- sem colisão; no manequim da foto, ancorada como ela.
local function porCabecaClassica(modelo: Model, cabeca: BasePart, imagem: string, cor: Color3)
	esconder(cabeca)
	for _, d in cabeca:GetChildren() do
		if d:IsA("Decal") or d:IsA("Texture") then
			esconder(d)
		end
	end
	local lado = math.min(cabeca.Size.X, cabeca.Size.Y, cabeca.Size.Z)
	local p = Instance.new("Part")
	p.Name = Vestir.CABECA
	p.Size = Vector3.new(lado, lado, lado)
	p.CFrame = cabeca.CFrame
	p.Color = cor
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = cabeca.Anchored
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	local malha = Instance.new("SpecialMesh")
	malha.MeshType = Enum.MeshType.Head
	malha.Scale = Vector3.new(CABECA_ESCALA, CABECA_ESCALA, CABECA_ESCALA)
	malha.Parent = p
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Face = Enum.NormalId.Front
	face.Texture = imagem
	face.Parent = p
	if not cabeca.Anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0 = cabeca
		w.Part1 = p
		w.Parent = p
	end
	p.Parent = modelo
end

-- O rosto: numa cabeça dinâmica, a cabeça clássica por cima; numa cabeça clássica, o Decal "face" da cabeça
-- (guarda o rosto de antes num atributo para Vestir.tirar devolver). Refeito a cada vez (pele ou cabeça nova).
local function porRosto(modelo: Model, imagem: string, cor: Color3)
	apagar(modelo, Vestir.CABECA)
	local cabeca = modelo:FindFirstChild("Head")
	if not cabeca or not cabeca:IsA("BasePart") then
		return
	end
	if dinamica(cabeca) then
		porCabecaClassica(modelo, cabeca, imagem, cor)
		return
	end
	local face = cabeca:FindFirstChild("face")
	if not face then
		face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Parent = cabeca
		face:SetAttribute("CriadoPeloPorto", true)
	end
	if face:GetAttribute("RostoOriginal") == nil then
		face:SetAttribute("RostoOriginal", face.Texture or "")
	end
	face.Texture = imagem
end

local function porRoupas(modelo: Model, camisa: string, calca: string)
	-- tira qualquer roupa clássica (do avatar ou nossa) e a camiseta gráfica
	for _, c in modelo:GetChildren() do
		if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
			c:Destroy()
		end
	end
	local s = Instance.new("Shirt")
	s.Name = Vestir.CAMISA
	s.ShirtTemplate = camisa
	s.Parent = modelo
	local p = Instance.new("Pants")
	p.Name = Vestir.CALCA
	p.PantsTemplate = calca
	p.Parent = modelo
end

-- ---------------------------------------------------------------- sapatos
-- Cada pé: a parte onde o sapato é soldado e o tamanho do pé (largura, altura, comprimento).
local function pes(modelo: Model): { { parte: BasePart, w: number, h: number, d: number, baixo: number } }
	local out = {}
	for _, lado in { "Left", "Right" } do
		local pe = modelo:FindFirstChild(lado .. "Foot")
		if pe and pe:IsA("BasePart") then
			table.insert(out, { parte = pe, w = pe.Size.X, h = pe.Size.Y, d = pe.Size.Z, baixo = -pe.Size.Y / 2 })
		else
			local perna = modelo:FindFirstChild(lado .. " Leg")
			if perna and perna:IsA("BasePart") then
				table.insert(out, { parte = perna, w = perna.Size.X, h = PE_R6, d = perna.Size.Z, baixo = -perna.Size.Y / 2 })
			end
		end
	end
	return out
end

-- Uma peça do sapato. onde: no espaço do pé, com a origem no centro da sola do pé (frente = -Z, cima = +Y).
-- A peça nasce já no lugar e só então é soldada (mexer no CFrame de uma peça soldada arrastaria o personagem).
local function peca(pasta: Model, pe, nome: string, tam: Vector3, onde: CFrame, cor: Color3, forma: Enum.PartType?)
	local p = Instance.new("Part")
	p.Name = nome
	if forma then
		p.Shape = forma
	end
	p.Size = tam
	p.CFrame = pe.parte.CFrame * CFrame.new(0, pe.baixo, 0) * onde
	p.Color = cor
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = pe.parte.Anchored
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	if not pe.parte.Anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0 = pe.parte
		w.Part1 = p
		w.Parent = p
	end
	p.Parent = pasta
	return p
end

local em = CFrame.new

-- Desenho de cada estilo, em proporção ao pé (o mesmo sapato serve no R15, no R6 e em avatares maiores).
-- Os pés do Roblox ficam encostados: o sapato é rente ao pé do lado de dentro e só cresce para fora
-- (fora = -1 no pé esquerdo, +1 no direito, no X do pé), senão um sapato entraria no outro.
local function montarSapato(pasta: Model, pe, s, lado: string, fora: number)
	local w, h, d = pe.w, pe.h, pe.d
	local frente = -(d / 2) -- a ponta do pé
	-- uma caixa de largura W, rente ao lado de dentro do pé
	local function caixa(nome: string, W: number, H: number, D: number, y: number, z: number, cor: Color3, forma: Enum.PartType?)
		return peca(pasta, pe, nome .. lado, Vector3.new(W, H, D), em(fora * (W - w) / 2, y, z), cor, forma)
	end
	if s.estilo == "chinelo" then
		-- sola fina e as tiras em V; o pé aparece
		local sola = 0.07
		caixa("Sola", w + 0.06, sola, d + 0.14, sola / 2 - 0.02, -0.03, s.sola)
		caixa("Palmilha", w + 0.01, 0.02, d + 0.08, sola - 0.01, -0.03, s.cabedal)
		-- as tiras saem do meio, perto da ponta, e abrem para os lados
		local tira = Vector3.new(0.07, 0.06, d * 0.62)
		local base = em(0, sola + 0.05, frente + 0.12)
		for i, ang in { 32, -32 } do
			local onde = base * CFrame.Angles(0, math.rad(ang), 0) * em(0, 0, d * 0.3)
			peca(pasta, pe, "Tira" .. i .. lado, tira, onde, s.detalhe)
		end
		return
	end
	local bota = s.estilo == "bota"
	local sola = 0.1
	local cano = h + 0.04 -- altura do cabedal
	if bota then
		sola = 0.14
		cano = h + 0.34
	end
	local r = (h + 0.04) / 2 -- raio do bico (a ponta é baixa até na bota)
	local tras = d / 2 + 0.04 -- o calcanhar do cabedal
	local ponta = frente - 0.04 -- a frente do cabedal
	local topo = sola - 0.02 -- onde o cabedal começa
	local comp = tras - (ponta + r) -- comprimento do cabedal, do calcanhar até o bico
	local meio = (tras + ponta + r) / 2
	local wc = w + 0.04 -- largura do cabedal
	-- sola um pouco maior que o pé, com a ponta para a frente
	caixa("Sola", w + 0.07, sola, d + 0.18, sola / 2 - 0.02, -0.05, s.sola)
	-- cabedal (a parte de cima)
	caixa("Cabedal", wc, cano, comp, topo + cano / 2, meio, s.cabedal)
	-- bico arredondado: um cilindro deitado de lado a lado (o eixo do cilindro é o X do pé)
	caixa("Bico", wc, r * 2, r * 2, topo + r, ponta + r, s.cabedal, Enum.PartType.Cylinder)
	-- a borracha na ponta da sola (no tênis, da cor da sola; na bota, a biqueira)
	caixa("Ponta", w + 0.07, sola + 0.06, 0.1, (sola + 0.06) / 2 - 0.02, ponta - 0.04, s.sola)
	if bota then
		-- gola costurada no alto do cano e os cadarços na frente do cano
		caixa("Gola", wc + 0.04, 0.08, comp + 0.04, topo + cano - 0.04, meio, s.detalhe)
		for i = 0, 2 do
			local y = topo + r * 2 + 0.06 + i * 0.1
			peca(pasta, pe, "Cadarco" .. i .. lado, Vector3.new(w * 0.46, 0.035, 0.03), em(fora * (wc - w) / 2, y, ponta + r - 0.015), s.detalhe)
		end
		return
	end
	-- tênis: a listra do lado de fora, o cadarço em cima e o reforço do calcanhar
	local xFora = fora * ((wc - w) / 2 + wc / 2 + 0.006)
	local onde = em(xFora, topo + cano * 0.45, 0.04) * CFrame.Angles(math.rad(-14), 0, 0)
	peca(pasta, pe, "Listra" .. lado, Vector3.new(0.02, 0.05, d * 0.6), onde, s.detalhe)
	caixa("Cadarco", w * 0.5, 0.03, comp * 0.55, topo + cano + 0.005, ponta + r + comp * 0.3, s.detalhe)
	caixa("Calcanhar", wc + 0.02, cano * 0.6, 0.06, topo + cano * 0.3, tras - 0.01, s.sola)
end

local function porSapatos(modelo: Model, s)
	apagar(modelo, Vestir.SAPATOS)
	local pasta = Instance.new("Model")
	pasta.Name = Vestir.SAPATOS
	for _, pe in pes(modelo) do
		local lado, fora = "E", -1
		if string.find(pe.parte.Name, "Right") then
			lado, fora = "D", 1
		end
		montarSapato(pasta, pe, s, lado, fora)
	end
	pasta.Parent = modelo
end

-- ---------------------------------------------------------------- API

-- Veste o modelo com o visual (que é consertado: id que não existe vira o padrão).
function Vestir.aplicar(modelo: Model, visual: any)
	local v = Aparencia.consertar(visual)
	local cor = Aparencia.opcao("pele", v.pele).cor
	pintarPele(modelo, cor)
	porRosto(modelo, Aparencia.opcao("rosto", v.rosto).imagem, cor)
	porRoupas(modelo, Aparencia.opcao("camisa", v.camisa).imagem, Aparencia.opcao("calca", v.calca).imagem)
	porSapatos(modelo, Aparencia.opcao("sapato", v.sapato))
	for _, cat in Aparencia.categorias do
		modelo:SetAttribute("Visual_" .. cat.id, v[cat.id])
	end
	modelo:SetAttribute("Vestido", true)
end

-- Tira o que Vestir.aplicar pôs (roupas, sapatos, rosto, a cabeça clássica), para o avatar do Roblox voltar
-- inteiro: a cabeça dinâmica e os Decals dela aparecem de novo como estavam.
function Vestir.tirar(modelo: Model)
	apagar(modelo, Vestir.SAPATOS)
	apagar(modelo, Vestir.CAMISA)
	apagar(modelo, Vestir.CALCA)
	apagar(modelo, Vestir.CABELO)
	apagar(modelo, Vestir.CABECA)
	local cabeca = modelo:FindFirstChild("Head")
	if cabeca then
		mostrar(cabeca)
		for _, d in cabeca:GetChildren() do
			if d:IsA("Decal") or d:IsA("Texture") then
				mostrar(d)
			end
		end
	end
	local face = cabeca and cabeca:FindFirstChild("face")
	if face then
		if face:GetAttribute("CriadoPeloPorto") then
			face:Destroy()
		else
			local original = face:GetAttribute("RostoOriginal")
			if type(original) == "string" then
				face.Texture = original
			end
			face:SetAttribute("RostoOriginal", nil)
		end
	end
	for _, cat in Aparencia.categorias do
		modelo:SetAttribute("Visual_" .. cat.id, nil)
	end
	modelo:SetAttribute("Vestido", nil)
end

-- O cabelo do manequim: uma cópia do acessório presa na cabeça pelo attachment de mesmo nome (como o Roblox
-- faz ao vestir). acessorio = nil tira o cabelo.
function Vestir.cabelo(modelo: Model, acessorio: Instance?)
	apagar(modelo, Vestir.CABELO)
	local cabeca = modelo:FindFirstChild("Head")
	if not acessorio or not cabeca or not cabeca:IsA("BasePart") then
		return
	end
	local copia = acessorio:Clone()
	copia.Name = Vestir.CABELO
	local alca = copia:FindFirstChild("Handle")
	if not alca or not alca:IsA("BasePart") then
		copia:Destroy()
		return
	end
	-- solda antiga (de quando o acessório foi usado) não serve aqui
	for _, d in alca:GetChildren() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	local meu, alvo = nil, nil
	for _, a in alca:GetChildren() do
		if a:IsA("Attachment") then
			local par = cabeca:FindFirstChild(a.Name)
			if par and par:IsA("Attachment") then
				meu, alvo = a, par
				break
			end
		end
	end
	if meu and alvo then
		alca.CFrame = (alvo :: Attachment).WorldCFrame * (meu :: Attachment).CFrame:Inverse()
	else
		alca.CFrame = cabeca.CFrame * CFrame.new(0, cabeca.Size.Y * 0.55, 0) -- acessório antigo, sem attachment
	end
	alca.Anchored = true
	alca.CanCollide = false
	alca.CanQuery = false
	alca.CanTouch = false
	alca.Massless = true
	copia.Parent = modelo
end

return Vestir
