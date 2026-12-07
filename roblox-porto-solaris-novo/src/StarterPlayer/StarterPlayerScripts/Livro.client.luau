-- Menu em livro: o "Diário de Bordo" de Porto Solaris (arte própria: tools/arte_livro.py).
--
-- Ao entrar: tela preta -> um livro fechado cai numa mesa de madeira (poeira) -> "toque no livro para abrir"
-- -> a capa abre em 3D e a câmera sobe para cima do livro aberto -> as páginas ganham vida (Jogar,
-- Configurações, Sobre, Ajuda; o desenho do porto à direita) -> "Jogar" vira a folha para "Seu Carro"
-- (lista de carros, cor e aros à esquerda; o carro girando numa foto colada à direita, com compra e uso)
-- -> "Pegar a estrada": a câmera mergulha na página, o vidro racha, um clarão e os cacos voam,
-- revelando o jogo com o carro escolhido já na rua. O botão DIÁRIO reabre o livro.
-- "Oficina" (no menu, ou no "Seu Carro" de um carro da garagem) vira a folha para as peças: rodas, aerofólio,
-- suspensão, neon, escapamento, motor e turbo (Shared/Pecas); a foto mostra o carro com a peça tocada
-- (Shared/PecasCarro monta as mesmas peças do carro da rua) e as barras mostram quanto ela muda.
-- "Personagem" (no menu) vira a folha para o "Seu Personagem": pele, rosto, cabelo, camisa, calça e sapatos
-- (Shared/Aparencia, tudo de graça). Tocar prova no manequim da foto (Shared/Vestir veste igual ao personagem
-- de verdade); o carimbo "Vestir" manda o visual ao servidor, que veste o personagem (Modules/Personagem).
--
-- Como é feito: o livro, a mesa e a sala são peças só deste cliente, longe do mapa (LivroCena.ORIGEM).
-- As páginas interativas são um ScreenGui posto exatamente em cima das páginas 3D (LivroCena.retanguloPaginas),
-- porque toque em tela é o que funciona melhor no celular. As animações usam um relógio próprio (passo),
-- sem TweenService. Nada aqui muda dados sozinho: compra, uso, pintura e opções passam pelo servidor (ShopAction).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LivroCena = require(Shared:WaitForChild("LivroCena"))
local LivroCacos = require(Shared:WaitForChild("LivroCacos"))
local Imagens = require(Shared:WaitForChild("ImagensLivro"))
local CarCatalog = require(Shared:WaitForChild("CarCatalog"))
local CarPaint = require(Shared:WaitForChild("CarPaint"))
local LojaRobux = require(Shared:WaitForChild("LojaRobux"))
local CarGeometry = require(Shared:WaitForChild("CarGeometry"))
local Pecas = require(Shared:WaitForChild("Pecas"))
local PecasCarro = require(Shared:WaitForChild("PecasCarro"))
local Palette = require(Shared:WaitForChild("Palette"))
local Aparencia = require(Shared:WaitForChild("Aparencia"))
local Vestir = require(Shared:WaitForChild("Vestir"))
local sonsModulo = Shared:FindFirstChild("SonsLivro")
local Sons = sonsModulo and require(sonsModulo) or {}
local dataSync = ReplicatedStorage:WaitForChild("DataSync") :: RemoteEvent
local shopAction = ReplicatedStorage:WaitForChild("ShopAction") :: RemoteFunction
local getData = ReplicatedStorage:WaitForChild("GetData") :: RemoteFunction
local carAction = ReplicatedStorage:WaitForChild("CarAction") :: RemoteEvent

local T = LivroCena.T
local suave, cubica, clamp01 = LivroCena.suave, LivroCena.cubica, LivroCena.clamp01

-- ===== estilo =====
local TINTA = Color3.fromRGB(86, 58, 34)
local TINTA_CLARA = Color3.fromRGB(138, 104, 70)
local CARIMBO = Color3.fromRGB(150, 44, 32)
local VERDE = Color3.fromRGB(46, 112, 58)
local PAPEL = Color3.fromRGB(240, 226, 194)
local CREME = Color3.fromRGB(250, 244, 230)
local AZUL_CAPA = Color3.fromRGB(26, 44, 74)
local DOURADO = Color3.fromRGB(232, 196, 110)
local F_TITULO = Enum.Font.Fondamento
local F_TEXTO = Enum.Font.Merriweather
local F_MAO = Enum.Font.Kalam

-- O livro 2D é desenhado num tamanho fixo (50 px por stud da página 3D) e escalado com UIScale para
-- cobrir a página 3D na tela; assim o desenho é igual em qualquer celular, tablet ou PC.
local PX = 50
local PAG_W, PAG_H = LivroCena.PAGINA.X * PX, LivroCena.PAGINA.Y * PX
local VAO = 2 * LivroCena.CALHA * PX
local LIVRO_W = 2 * PAG_W + VAO
-- Celular deitado mais baixo que o jogo aceita (800 x 360): a escala do livro ali e o tamanho (no desenho) que um
-- alvo de toque precisa ter para dar 44 pt nessa escala (os alvos invisíveis "Alvo", sem mexer na arte).
local ALVO_MIN = math.ceil(44 / (select(4, LivroCena.retanguloPaginas(0, 0, LivroCena.distancia(800, 360), 800, 360)) / PAG_H))
-- TV (ten-foot): o ✕, a dica e o botão DIÁRIO 1,35x (como o HUD e a loja); o livro já fica grande na TV.
local FATOR_TV = GuiService:IsTenFootInterface() and 1.35 or 1
-- (o script já está perto do limite de 200 variáveis locais do Luau: o que é do controle e dos gráficos fica em tabelas)
local Ctl: any = {} -- controle (gamepad): seleção, alvos de toque, B e Y
local Gfx: any = {} -- Gráficos (prefs.graficos e o atributo "Graficos")
local Loja: any = {} -- Loja VIP: os itens de Shared/LojaRobux, comprados com Robux pela janela do Roblox

-- ===== estado =====
local dados: any = nil -- snapshot do servidor (money, owned, selected, custom, prefs)
local aberto = false -- o livro está na tela
local camera = Workspace.CurrentCamera
local camModo = "intro" -- "intro" | "cima"
local camK = 0 -- 0 = câmera da abertura, 1 = câmera de cima (mistura durante a abertura)
local camIntroCF: CFrame? = nil
local zoomK = 0 -- 0 = livro inteiro, 1 = mergulho na página da direita (saída)
local tremor, relogio = 0, 0
local angulo = 0 -- capa: 0 fechada .. π aberta
local altura = 0 -- o livro caindo na mesa
local tela = "menu" -- "menu" | "carro" | "oficina" | "personagem" | "loja"
local ORDEM = { menu = 0, carro = 1, oficina = 2, personagem = 3, loja = 4 } -- a folha vira para a frente quando a ordem sobe
local oficinaCarro: string? = nil -- carro na Oficina (só carros da garagem)
local categoria = "rodas" -- categoria aberta na Oficina
local escolha: string? = nil -- peça tocada na Oficina (para ver na foto); Pecas.ORIGINAL = a de fábrica
local voltarDaOficina = "menu" -- de onde veio: "menu" | "carro"
local direita = "desenho" -- página da direita no menu: "desenho" | "config" | "sobre" | "ajuda"
local previa: string? = nil -- carro mostrado em "Seu Carro"
local aba = "carros" -- "carros" | "cor" | "aros"
local corPrevia: { [string]: number } = {} -- cor tocada (ainda não comprada) por peça
local ocupado = false -- uma animação ou um pedido ao servidor em andamento
local ultimaAcao = -10 -- os.clock() do último pedido ao servidor (o servidor aceita um a cada 0,4 s)
local giroPrevia = 0
local catPersonagem = "pele" -- categoria aberta no "Seu Personagem"
local provando: any = nil -- o visual na foto do "Seu Personagem" (ainda não vestido)
local tocouPersonagem: { cat: string, id: string }? = nil -- a última opção tocada (legenda da foto)

local cena: any = nil -- peças 3D
local ui: any = nil -- interface 2D

-- ===== relógio das animações =====
type Anim = { t: number, dur: number, fn: (number) -> (), fim: (() -> ())? }
local anims: { Anim } = {}
local geracao = 0 -- muda quando o livro fecha: o que sobrou de animação para de rodar
local function animar(dur: number, fn: (number) -> (), fim: (() -> ())?)
	local a = { t = 0, dur = math.max(dur, 1e-3), fn = fn, fim = fim }
	table.insert(anims, a)
	fn(0)
	return a
end
local function depois(seg: number, fim: () -> ())
	return animar(seg, function() end, fim)
end
local function avancarAnims(dt: number)
	local lista = anims
	anims = {}
	local seguem = {}
	local g = geracao
	for _, a in ipairs(lista) do
		if geracao ~= g then
			return
		end
		a.t = a.t + dt
		local k = clamp01(a.t / a.dur)
		a.fn(k)
		if k >= 1 then
			if a.fim then
				a.fim()
			end
		else
			table.insert(seguem, a)
		end
	end
	if geracao ~= g then
		return
	end
	-- as criadas durante este passo (em fn ou fim) entram depois das que continuam
	for _, a in ipairs(anims) do
		table.insert(seguem, a)
	end
	anims = seguem
end

-- ===== utilidades =====
local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in pairs(props) do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function dinheiro(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return "$ " .. (out:gsub("^%.", ""))
end

local function tocar(nome: string, volume: number?)
	local id = Sons[nome]
	if not id or not ui then
		return
	end
	local s = make("Sound", { SoundId = id, Volume = volume or 0.6 }, ui.gui)
	s.Ended:Connect(function()
		s:Destroy()
	end)
	s:Play()
end

-- Transparências "de verdade" de cada elemento, para poder sumir/aparecer um grupo inteiro (alfa 0..1).
local base: { [Instance]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any
local PROPS = {
	Frame = { "BackgroundTransparency" },
	ScrollingFrame = { "BackgroundTransparency", "ScrollBarImageTransparency" },
	TextLabel = { "BackgroundTransparency", "TextTransparency" },
	TextButton = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
	ImageButton = { "BackgroundTransparency", "ImageTransparency" },
	ViewportFrame = { "BackgroundTransparency", "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local function alfa(raiz: Instance, a: number)
	local lista = raiz:GetDescendants()
	table.insert(lista, raiz)
	for _, o in ipairs(lista) do
		local props = PROPS[o.ClassName]
		if props then
			local b = base[o]
			if not b then
				b = {}
				for _, p in ipairs(props) do
					b[p] = (o :: any)[p] or 0
				end
				base[o] = b
			end
			for _, p in ipairs(props) do
				(o :: any)[p] = 1 - (1 - b[p]) * a
			end
		end
	end
end

-- ===== controles, HUD e câmera do jogo =====
local function controles(ligar: boolean)
	pcall(function()
		local mod = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any)
		local c = mod:GetControls()
		if ligar then
			c:Enable()
		else
			c:Disable()
		end
	end)
	pcall(function()
		GuiService.TouchControlsEnabled = ligar
	end)
end

local OUTRAS_GUIS = { "DriveHUD", "ShopUI", "ControlesToque" } -- ControlesToque: botões de dirigir (DriveController)
local function esconderHUD(esconder: boolean)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return
	end
	for _, nome in ipairs(OUTRAS_GUIS) do
		local g = pg:FindFirstChild(nome)
		if g and g:IsA("ScreenGui") then
			g.Enabled = not esconder
		end
	end
	local botao = pg:FindFirstChild("DiarioBotao")
	if botao and botao:IsA("ScreenGui") then
		botao.Enabled = not esconder
	end
end

local function devolverCamera()
	camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		camera.CameraSubject = hum
	end
end

-- ===== dados =====
local function possui(id: string): boolean
	return dados ~= nil and dados.owned ~= nil and dados.owned[id] == true
end
-- Peças da Oficina de um carro (instaladas e compradas), como vêm do servidor.
local function pecasDe(id: string): { usando: { [string]: string }, compradas: { [string]: boolean } }
	local p = dados and dados.pecas and dados.pecas[id]
	if type(p) == "table" then
		return { usando = type(p.usando) == "table" and p.usando or {}, compradas = type(p.compradas) == "table" and p.compradas or {} }
	end
	return { usando = {}, compradas = {} }
end
-- O que está instalado, trocando uma categoria pela peça tocada (para a foto e as barras).
local function usandoCom(id: string, cat: string?, opcao: string?): { [string]: string }
	local u = table.clone(pecasDe(id).usando)
	if cat and opcao then
		if opcao == Pecas.ORIGINAL then
			u[cat] = nil
		else
			u[cat] = opcao
		end
	end
	return u
end
-- O carro da página aberta: o da Oficina ou o de "Seu Carro".
local function carroNaFoto(): string?
	if tela == "oficina" then
		return oficinaCarro
	end
	return previa
end
local function prefere(nome: string): boolean
	if dados and dados.prefs and type(dados.prefs[nome]) == "boolean" then
		return dados.prefs[nome]
	end
	return true
end
local function pedir(...: any): (boolean, string)
	ultimaAcao = os.clock()
	local ok, a, b = pcall(function(...)
		return shopAction:InvokeServer(...)
	end, ...)
	ultimaAcao = os.clock()
	if not ok then
		return false, "Sem resposta do servidor. Tente de novo."
	end
	return a == true, tostring(b or "")
end

-- Gráficos (prefs.graficos, "auto" | "alto" | "medio" | "baixo"); o nível em uso é o atributo "Graficos" do jogador.
Gfx.GRAFICOS = { "auto", "alto", "medio", "baixo" }
Gfx.NOME_GRAFICOS = { auto = "Automático", alto = "Alto", medio = "Médio", baixo = "Baixo" }
function Gfx.graficosPref(): string
	local g = dados and dados.prefs and dados.prefs.graficos
	if type(g) == "string" and Gfx.NOME_GRAFICOS[g] then
		return g
	end
	return "auto"
end
function Gfx.graficosBaixo(): boolean
	return player:GetAttribute("Graficos") == "baixo"
end
function Gfx.rotuloGraficos(): string
	local g = Gfx.graficosPref()
	if g ~= "auto" then
		return Gfx.NOME_GRAFICOS[g]
	end
	local r = player:GetAttribute("Graficos")
	if type(r) == "string" and r ~= "auto" and Gfx.NOME_GRAFICOS[r] then
		return "Automático\n(" .. Gfx.NOME_GRAFICOS[r] .. ")"
	end
	return "Automático"
end

-- ===== controle (gamepad) =====
-- A seleção (GuiService.SelectedObject) só existe com controle; volta para o mesmo botão (pelo nome, na mesma
-- página) depois que a página é refeita, ou para o primeiro botão da tela.
function Ctl.usandoControle(): boolean
	return FATOR_TV > 1 or tostring(UserInputService:GetLastInputType()):find("Gamepad") ~= nil
end
Ctl.acoes = setmetatable({}, { __mode = "k" }) :: any -- botão -> o que ele faz
Ctl.realce = nil
function Ctl.realceControle(): Frame
	if not Ctl.realce then
		local r = make("Frame", { Name = "RealceControle", BackgroundTransparency = 1, Position = UDim2.fromOffset(-2, -2), Size = UDim2.new(1, 4, 1, 4) }, nil)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, r)
		make("UIStroke", { Color = CARIMBO, Thickness = 3 }, r)
		Ctl.realce = r
	end
	return Ctl.realce :: Frame
end
-- Alvo invisível maior em volta de um botão (o toque de 44 pt no celular baixo); não entra no D-pad.
function Ctl.ampliar(b: GuiButton, w: number, h: number, dy: number?)
	local acao = Ctl.acoes[b]
	if not acao then
		return
	end
	local alvo = make("TextButton", {
		Name = "Alvo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, dy or 0),
		Size = UDim2.fromOffset(math.max(w, b.Size.X.Offset), math.max(h, b.Size.Y.Offset)),
		BackgroundTransparency = 1,
		Text = "",
		Selectable = false,
		ZIndex = b.ZIndex,
	}, b)
	alvo.Activated:Connect(acao)
end
-- D-pad numa grade (ou lista, porLinha = 1): cada botão aponta para os vizinhos.
function Ctl.ligarGrade(botoes: { GuiObject }, porLinha: number)
	for i, b in ipairs(botoes) do
		local col = (i - 1) % porLinha
		if col > 0 then
			b.NextSelectionLeft = botoes[i - 1]
		end
		if col < porLinha - 1 and botoes[i + 1] then
			b.NextSelectionRight = botoes[i + 1]
		end
		if botoes[i - porLinha] then
			b.NextSelectionUp = botoes[i - porLinha]
		end
		if botoes[i + porLinha] then
			b.NextSelectionDown = botoes[i + porLinha]
		end
	end
end

-- =====================================================================================
-- Cena 3D
-- =====================================================================================
local function peca(pasta: Instance, nome: string, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material, props: { [string]: any }?): BasePart
	local p = make("Part", {
		Name = nome,
		Size = tamanho,
		CFrame = cf,
		Color = cor,
		Material = material,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	}, nil)
	if props then
		for k, v in pairs(props) do
			(p :: any)[k] = v
		end
	end
	p.Parent = pasta
	return p
end

-- Arte na face de cima (Back) de uma peça "deitada" (LivroCena.DEITADA).
local function arte(p: BasePart, imagem: string, luz: number)
	local sg = make("SurfaceGui", {
		Name = "Arte",
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50,
		LightInfluence = luz,
	}, p)
	make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = Imagens[imagem] or "",
		ScaleType = Enum.ScaleType.Stretch,
	}, sg)
end

local function emissor(pasta: Instance, nome: string, tamanho: Vector3, cf: CFrame, direcao: Enum.NormalId): ParticleEmitter
	local p = peca(pasta, nome, tamanho, cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { Transparency = 1, CastShadow = false })
	return make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(214, 196, 170)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.4) }),
		Lifetime = NumberRange.new(0.9, 1.5),
		Speed = NumberRange.new(2.5, 5),
		SpreadAngle = Vector2.new(25, 70),
		Drag = 4,
		Acceleration = Vector3.new(0, 0.7, 0),
		RotSpeed = NumberRange.new(-40, 40),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = 0.6,
		Rate = 0,
		EmissionDirection = direcao,
	}, p)
end

local function montarCena()
	local O = LivroCena.ORIGEM
	local pasta = make("Folder", { Name = "LivroMenu" }, nil)
	local c: any = { pasta = pasta, livro = {}, emissores = {} }

	-- mesa e sala (a sala fecha a luz do sol: só o abajur ilumina a mesa)
	local M = LivroCena.MESA
	peca(pasta, "Mesa", M, CFrame.new(O + Vector3.new(0, -M.Y / 2, -2)), Color3.fromRGB(112, 70, 40), Enum.Material.Wood)
	peca(pasta, "Borda", Vector3.new(M.X + 0.6, 0.5, 0.6), CFrame.new(O + Vector3.new(0, -0.6, M.Z / 2 - 2 + 0.3)), Color3.fromRGB(84, 50, 28), Enum.Material.Wood)
	local SALA = { w = 90, h = 60, z0 = -24, z1 = 32 }
	local parede = Color3.fromRGB(58, 40, 30)
	peca(pasta, "ParedeFundo", Vector3.new(SALA.w, SALA.h, 1), CFrame.new(O + Vector3.new(0, 10, SALA.z0)), parede, Enum.Material.WoodPlanks)
	peca(pasta, "ParedeFrente", Vector3.new(SALA.w, SALA.h, 1), CFrame.new(O + Vector3.new(0, 10, SALA.z1)), parede, Enum.Material.WoodPlanks)
	peca(pasta, "ParedeEsq", Vector3.new(1, SALA.h, SALA.z1 - SALA.z0), CFrame.new(O + Vector3.new(-SALA.w / 2, 10, (SALA.z0 + SALA.z1) / 2)), parede, Enum.Material.WoodPlanks)
	peca(pasta, "ParedeDir", Vector3.new(1, SALA.h, SALA.z1 - SALA.z0), CFrame.new(O + Vector3.new(SALA.w / 2, 10, (SALA.z0 + SALA.z1) / 2)), parede, Enum.Material.WoodPlanks)
	peca(pasta, "Teto", Vector3.new(SALA.w, 1, SALA.z1 - SALA.z0), CFrame.new(O + Vector3.new(0, 40, (SALA.z0 + SALA.z1) / 2)), parede, Enum.Material.WoodPlanks)
	peca(pasta, "Chao", Vector3.new(SALA.w, 1, SALA.z1 - SALA.z0), CFrame.new(O + Vector3.new(0, -20, (SALA.z0 + SALA.z1) / 2)), Color3.fromRGB(40, 28, 22), Enum.Material.WoodPlanks)
	-- abajur (a luz quente da cena) à esquerda, atrás do livro
	local ab = O + Vector3.new(-11.5, 0, -6.5)
	peca(pasta, "AbajurBase", Vector3.new(0.5, 3, 3), CFrame.new(ab + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(60, 44, 24), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	peca(pasta, "AbajurHaste", Vector3.new(0.35, 7, 0.35), CFrame.new(ab + Vector3.new(0.9, 3.6, 0.9)) * CFrame.Angles(0.25, 0, -0.25), Color3.fromRGB(150, 116, 60), Enum.Material.Metal)
	local cupula = peca(pasta, "AbajurCupula", Vector3.new(2.6, 3.8, 3.8), CFrame.new(ab + Vector3.new(2.2, 6.8, 2.2)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(46, 84, 60), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	make("PointLight", { Color = Color3.fromRGB(255, 206, 150), Brightness = 2.2, Range = 30, Shadows = not Gfx.graficosBaixo() }, cupula) -- Baixo: sem sombras
	-- luz fraca e fria do teto, para nada ficar preto demais
	local teto = peca(pasta, "Luminaria", Vector3.new(2, 0.2, 2), CFrame.new(O + Vector3.new(4, 30, 4)), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, { Transparency = 1, CastShadow = false })
	make("PointLight", { Color = Color3.fromRGB(190, 200, 230), Brightness = 0.7, Range = 45, Shadows = false }, teto)

	-- tinteiro à direita, atrás; uma caneta-tinteiro deitada na mesa, com a pena virada para ele
	local tin = O + Vector3.new(9.6, 0, -3.6)
	peca(pasta, "Tinteiro", Vector3.new(1.2, 1.4, 1.4), CFrame.new(tin + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(20, 24, 34), Enum.Material.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.2 })
	peca(pasta, "TinteiroTampa", Vector3.new(0.3, 0.8, 0.8), CFrame.new(tin + Vector3.new(0, 1.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(150, 116, 60), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	do
		-- eixo da caneta = X local (o eixo dos cilindros); a ponta fica no +X
		local base = CFrame.new(O + Vector3.new(10.8, 0.2, -0.6)) * CFrame.Angles(0, math.rad(70), 0)
		local corpo = Color3.fromRGB(18, 22, 40)
		local ouro = Color3.fromRGB(206, 164, 84)
		local function cil(nome: string, x: number, comp: number, diam: number, cor: Color3, mat: Enum.Material)
			peca(pasta, nome, Vector3.new(comp, diam, diam), base * CFrame.new(x, 0, 0), cor, mat, { Shape = Enum.PartType.Cylinder })
		end
		cil("CanetaTampa", -1.6, 1.4, 0.4, corpo, Enum.Material.SmoothPlastic)
		cil("CanetaAnel", -0.84, 0.12, 0.42, ouro, Enum.Material.Metal)
		cil("CanetaCorpo", 0.11, 1.78, 0.36, corpo, Enum.Material.SmoothPlastic)
		cil("CanetaPegada", 1.25, 0.5, 0.28, Color3.fromRGB(10, 10, 12), Enum.Material.SmoothPlastic)
		cil("CanetaPena", 1.7, 0.4, 0.16, ouro, Enum.Material.Metal)
		peca(pasta, "CanetaClipe", Vector3.new(1.1, 0.06, 0.08), base * CFrame.new(-1.7, 0.21, 0), ouro, Enum.Material.Metal)
	end
	-- folha de mapa solta à esquerda, na frente
	local mapa = peca(pasta, "Mapa", Vector3.new(6, 7, 0.04), CFrame.new(O + Vector3.new(-11, 0.02, 4.2)) * CFrame.Angles(0, math.rad(-12), 0) * LivroCena.DEITADA, PAPEL, Enum.Material.SmoothPlastic)
	arte(mapa, "livro_pagina", 1)

	-- miniatura do carro escolhido, à direita, na frente
	local def = dados and CarCatalog.byId[dados.selected]
	local tpl = def and CarPaint.template(def)
	local geo = def and CarGeometry[def.model]
	if tpl and geo then
		local mini = tpl:Clone()
		mini.Name = "Miniatura"
		local origem = CFrame.new(0, geo.radius, 0)
		for _, d in ipairs(mini:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CFrame = origem * d.CFrame
			end
		end
		mini.WorldPivot = CFrame.new()
		CarPaint.apply(mini, dados.custom and dados.custom[def.id], def) -- (a Edição VIP com o cromo/ouro de fábrica)
		mini:ScaleTo(0.17)
		mini:PivotTo(CFrame.new(O + Vector3.new(9.4, 0, 3.2)) * CFrame.Angles(0, math.rad(35), 0))
		mini.Parent = pasta
	end

	-- o livro
	for _, p in ipairs(LivroCena.pecas()) do
		local capa = p.tipo == "capa"
		local cor = capa and AZUL_CAPA or Color3.fromRGB(236, 224, 196)
		local parte = peca(pasta, p.nome, p.tamanho, LivroCena.cframe(p, 0), cor, capa and Enum.Material.Leather or Enum.Material.SmoothPlastic)
		if p.face then
			-- capa: um pouco de sombra da luz; páginas: sem luz, iguais às páginas 2D que entram por cima
			arte(parte, p.face, capa and 0.65 or 0)
		end
		table.insert(c.livro, { def = p, parte = parte })
	end
	c.lombada = peca(pasta, "Lombada", LivroCena.LOMBADA, LivroCena.lombada(0), Color3.fromRGB(20, 34, 58), Enum.Material.Leather)
	c.brilho = make("Highlight", {
		FillTransparency = 1,
		OutlineColor = DOURADO,
		OutlineTransparency = 1,
		DepthMode = Enum.HighlightDepthMode.Occluded,
	}, nil)
	local modelo = make("Model", { Name = "Livro" }, pasta)
	for _, item in ipairs(c.livro) do
		item.parte.Parent = modelo
	end
	c.lombada.Parent = modelo
	c.brilho.Adornee = modelo
	c.brilho.Parent = modelo

	-- poeira: um emissor em cada borda do livro, soprando para fora
	local cw, ch = LivroCena.CAPA.X, LivroCena.CAPA.Y
	local y = 0.15
	c.emissores.esq = emissor(pasta, "PoeiraEsq", Vector3.new(0.2, 0.2, ch), CFrame.new(-0.3, y, 0), Enum.NormalId.Left)
	c.emissores.dir = emissor(pasta, "PoeiraDir", Vector3.new(0.2, 0.2, ch), CFrame.new(cw + 0.3, y, 0), Enum.NormalId.Right)
	c.emissores.tras = emissor(pasta, "PoeiraTras", Vector3.new(cw, 0.2, 0.2), CFrame.new(cw / 2, y, -ch / 2 - 0.3), Enum.NormalId.Front)
	c.emissores.frente = emissor(pasta, "PoeiraFrente", Vector3.new(cw, 0.2, 0.2), CFrame.new(cw / 2, y, ch / 2 + 0.3), Enum.NormalId.Back)
	for _, e in pairs(c.emissores) do
		local p = e.Parent :: BasePart
		p.CFrame = CFrame.new(O) * p.CFrame
	end

	pasta.Parent = Workspace
	return c
end

-- Põe as peças do livro no ângulo da capa e na altura da queda.
local function posicionarLivro()
	if not cena then
		return
	end
	local sobe = CFrame.new(0, altura, 0)
	for _, item in ipairs(cena.livro) do
		item.parte.CFrame = sobe * LivroCena.cframe(item.def, angulo)
	end
	cena.lombada.CFrame = sobe * LivroCena.lombada(angulo)
end

local function poeira(qual: { string }, n: number)
	if not cena then
		return
	end
	for _, nome in ipairs(qual) do
		local e = cena.emissores[nome]
		if e then
			e:Emit(n)
		end
	end
end

-- =====================================================================================
-- Interface 2D
-- =====================================================================================
local function texto(parent: Instance, t: string, x: number, y: number, w: number, h: number, fonte: Enum.Font, tam: number, cor: Color3?, props: { [string]: any }?)
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = t,
		Font = fonte,
		TextSize = tam,
		TextColor3 = cor or TINTA,
		TextWrapped = true,
	}, parent)
	if props then
		for k, v in pairs(props) do
			(l :: any)[k] = v
		end
	end
	return l
end

-- Rolagem de uma lista do diário que deixa a linha escolhida [topo, topo + alto] inteira à vista: parte da
-- rolagem guardada e só anda o necessário (a lista não pula a cada toque), sem passar do fim do canvas.
local function rolagemAVista(guardada: number, topo: number, alto: number, visivel: number, total: number): number
	local y = math.min(math.max(guardada, topo + alto - visivel), topo)
	return math.clamp(y, 0, math.max(0, total - visivel))
end

-- Botão "escrito à tinta": texto sem fundo; ao tocar, escurece e ganha um traço embaixo.
local function botaoTinta(parent: Instance, t: string, x: number, y: number, w: number, h: number, tam: number, onClick: () -> ())
	local b = make("TextButton", {
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = t,
		Font = F_TITULO,
		TextSize = tam,
		TextColor3 = TINTA,
	}, parent)
	local traco = make("Frame", {
		Name = "Traco",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.fromOffset(0, 2),
		BackgroundColor3 = TINTA,
		BorderSizePixel = 0,
	}, b)
	b.MouseButton1Down:Connect(function()
		b.TextColor3 = Color3.fromRGB(50, 30, 16)
		traco.Size = UDim2.fromOffset(math.min(w - 20, tam * #t * 0.42), 2)
	end)
	b.MouseButton1Up:Connect(function()
		b.TextColor3 = TINTA
	end)
	b.MouseLeave:Connect(function()
		b.TextColor3 = TINTA
	end)
	local function acionar()
		if not ocupado then
			onClick()
		end
	end
	Ctl.acoes[b] = acionar
	b.Activated:Connect(acionar)
	return b
end

-- Botão "carimbo": caixa com contorno de tinta colorida, um pouco torta.
local function carimbo(parent: Instance, t: string, x: number, y: number, w: number, h: number, cor: Color3, tam: number, onClick: (() -> ())?)
	local b = make("TextButton", {
		BackgroundColor3 = cor,
		BackgroundTransparency = 0.9,
		AutoButtonColor = false,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Rotation = -1.5,
		Text = t,
		Font = F_TITULO,
		TextSize = tam,
		TextColor3 = cor,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	make("UIStroke", { Color = cor, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	if onClick then
		b.MouseButton1Down:Connect(function()
			b.BackgroundTransparency = 0.75
		end)
		b.MouseButton1Up:Connect(function()
			b.BackgroundTransparency = 0.9
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundTransparency = 0.9
		end)
		local function acionar()
			if not ocupado then
				onClick()
			end
		end
		Ctl.acoes[b] = acionar
		b.Activated:Connect(acionar)
	end
	return b
end

local function linha(parent: Instance, x: number, y: number, w: number, transp: number?)
	return make("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, 1),
		BackgroundColor3 = TINTA,
		BackgroundTransparency = transp or 0.45,
		BorderSizePixel = 0,
	}, parent)
end

local function enfeite(parent: Instance, y: number)
	linha(parent, 60, y, 90, 0.35)
	linha(parent, PAG_W - 150, y, 90, 0.35)
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(PAG_W / 2, y),
		Size = UDim2.fromOffset(8, 8),
		Rotation = 45,
		BackgroundColor3 = TINTA,
		BorderSizePixel = 0,
	}, parent)
end

-- sombra da dobra (perto da lombada), para a página não parecer chapada
local function dobra(pagina: Instance, lado: string)
	local f = make("Frame", {
		Name = "Dobra",
		Size = UDim2.new(0, 26, 1, 0),
		Position = lado == "esq" and UDim2.new(1, -26, 0, 0) or UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(60, 40, 20),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}, pagina)
	make("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, lado == "esq" and 1 or 0.55), NumberSequenceKeypoint.new(1, lado == "esq" and 0.55 or 1) }),
	}, f)
end

local function criarUI()
	local pg = player:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", {
		Name = "LivroUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 50,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)
	local u: any = { gui = gui }
	-- o ✕ e a dica ficam dentro da área segura (entalhe do celular, overscan da TV); o livro continua na tela inteira
	u.seguro = make("ScreenGui", {
		Name = "LivroSeguro",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 51,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)

	-- o livro 2D (duas páginas), escalado e posicionado em cima das páginas 3D
	u.livro = make("Frame", {
		Name = "Livro",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(LIVRO_W, PAG_H),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	u.escala = make("UIScale", { Scale = 1 }, u.livro)
	local function pagina(nome: string, x: number)
		local p = make("ImageLabel", {
			Name = nome,
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(PAG_W, PAG_H),
			BackgroundTransparency = 1,
			Image = Imagens.livro_pagina or "",
			ScaleType = Enum.ScaleType.Stretch,
		}, u.livro)
		local conteudo = make("Frame", { Name = "Conteudo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, p)
		return p, conteudo
	end
	u.pagEsq, u.esq = pagina("PaginaEsquerda", 0)
	u.pagDir, u.dir = pagina("PaginaDireita", PAG_W + VAO)
	dobra(u.pagEsq, "esq")
	dobra(u.pagDir, "dir")
	-- a fresta entre as duas páginas: a cor da dobra, senão a lombada 3D embaixo aparece como um fio preto
	make("Frame", {
		Name = "Calha",
		Position = UDim2.fromOffset(PAG_W, 0),
		Size = UDim2.fromOffset(VAO, PAG_H),
		BackgroundColor3 = Color3.fromRGB(128, 106, 78),
		BorderSizePixel = 0,
	}, u.livro)
	-- a folha que vira
	u.folha = make("ImageLabel", {
		Name = "Folha",
		Size = UDim2.fromOffset(PAG_W, PAG_H),
		BackgroundTransparency = 1,
		Image = Imagens.livro_pagina or "",
		ScaleType = Enum.ScaleType.Stretch,
		ZIndex = 5,
		Visible = false,
	}, u.livro)
	u.folhaLuz = make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(196, 184, 166)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.85, Color3.fromRGB(246, 242, 236)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 204, 190)),
		}),
	}, u.folha)

	-- tocar em qualquer lugar (abrir o livro); também segura toques durante as animações
	u.toque = make("TextButton", {
		Name = "Toque",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 20,
		Visible = false,
	}, gui)
	u.dica = make("TextLabel", {
		Name = "Dica",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.new(0.7, 0, 0, 40 * FATOR_TV),
		BackgroundTransparency = 1,
		Text = Ctl.usandoControle() and "Aperte A para abrir" or "Toque no livro para abrir",
		Font = F_TITULO,
		TextScaled = true,
		TextColor3 = CREME,
		TextStrokeColor3 = Color3.fromRGB(30, 18, 10),
		TextStrokeTransparency = 0.35,
		TextTransparency = 1,
		ZIndex = 21,
	}, u.seguro)
	make("UITextSizeConstraint", { MaxTextSize = 30 * FATOR_TV, MinTextSize = 14 }, u.dica)

	-- fechar sem jogar (canto de cima, longe do livro)
	u.fechar = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 12),
		Size = UDim2.fromOffset(46 * FATOR_TV, 46 * FATOR_TV),
		BackgroundColor3 = Color3.fromRGB(30, 20, 14),
		BackgroundTransparency = 0.35,
		Text = "✕",
		Font = Enum.Font.GothamBold,
		TextSize = 22 * FATOR_TV,
		TextColor3 = CREME,
		ZIndex = 22,
		Visible = false,
		Selectable = true,
		SelectionImageObject = Ctl.realceControle(),
	}, u.seguro)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, u.fechar)

	-- vidro: rachaduras, clarão e cacos
	u.rachaduras = make("ImageLabel", {
		Name = "Rachaduras",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = Imagens.livro_rachaduras or "",
		ScaleType = Enum.ScaleType.Stretch,
		ImageTransparency = 1,
		ZIndex = 30,
		Visible = false,
	}, gui)
	u.cacos = make("Frame", { Name = "Cacos", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 31 }, gui)
	u.clarao = make("Frame", {
		Name = "Clarao",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 40,
	}, gui)
	u.escuro = make("Frame", {
		Name = "Escuro",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 50,
	}, gui)

	-- o toque na tela inteira (abrir a capa) também é o botão A, sem moldura de seleção
	u.toque.SelectionImageObject = make("Frame", { Name = "SemRealce", BackgroundTransparency = 1, Size = UDim2.fromScale(0, 0) }, nil)
	gui.Parent = pg
	u.seguro.Parent = pg
	return u
end

-- Põe o livro 2D em cima das páginas 3D (câmera de cima), na escala certa.
local function encaixarLivro()
	if not ui then
		return
	end
	local vs = camera.ViewportSize
	local w, h = vs.X, vs.Y
	local d0 = LivroCena.distancia(w, h)
	local k = cubica(zoomK)
	local alvoX = LivroCena.CALHA + LivroCena.PAGINA.X / 2
	local cx, d = alvoX * k, d0 * (1 + (LivroCena.ZOOM_FINAL - 1) * k)
	local x, y, rw, rh = LivroCena.retanguloPaginas(cx, 0, d, w, h)
	ui.livro.Position = UDim2.fromOffset(x + rw / 2, y + rh / 2)
	ui.escala.Scale = rh / PAG_H
	return cx, d
end

-- =====================================================================================
-- Páginas
-- =====================================================================================
-- (definidas mais abaixo)
local renderizar: () -> ()
local mostrarDireita: (string) -> ()
local virarPara: (string) -> ()
local pegarEstrada: () -> ()
local avisar: (string, boolean) -> ()

-- ----- seleção do controle -----
Ctl.lembrada = nil -- { "esq" | "dir", nome do botão }
function Ctl.selecaoNossa(): boolean
	local s = GuiService.SelectedObject
	return s ~= nil and ui ~= nil and s.Parent ~= nil and (s:IsDescendantOf(ui.gui) or s:IsDescendantOf(ui.seguro))
end
function Ctl.lembrarSelecao()
	local s = GuiService.SelectedObject
	if not ui or not s or not s.Parent then
		return
	end
	for _, lado in ipairs({ "esq", "dir" }) do
		if s:IsDescendantOf(ui[lado]) then
			Ctl.lembrada = { lado, s.Name }
			return
		end
	end
end
function Ctl.botaoPadrao(): GuiObject?
	if camModo == "intro" then
		return ui.toque.Visible and ui.toque or nil
	end
	local function em(nome: string)
		return ui.esq:FindFirstChild(nome, true)
	end
	if tela == "menu" then
		return em("Botao_" .. (direita == "desenho" and "jogar" or direita)) or em("Botao_jogar")
	elseif tela == "carro" then
		return em("Carro_" .. tostring(previa)) or em("Aba_" .. aba)
	elseif tela == "oficina" then
		return em("Cat_" .. categoria)
	elseif tela == "loja" then
		return em("Loja_" .. LojaRobux.itens[1].chave) or em("Voltar")
	end
	return em("Cat_" .. catPersonagem)
end
function Ctl.restaurarSelecao()
	if not ui or not aberto or not Ctl.usandoControle() then
		return
	end
	local alvo = nil
	if Ctl.lembrada and ui[Ctl.lembrada[1]] then
		alvo = ui[Ctl.lembrada[1]]:FindFirstChild(Ctl.lembrada[2], true)
	end
	alvo = alvo or Ctl.botaoPadrao()
	if alvo and alvo.Visible ~= false then
		GuiService.SelectedObject = alvo
	end
end
-- todos os botões das páginas: selecionáveis, com o Ctl.realce do livro (os "Alvo" ficam fora do D-pad)
function Ctl.prepararNavegacao()
	for _, lado in ipairs({ "esq", "dir" }) do
		for _, d in ipairs(ui[lado]:GetDescendants()) do
			if d.ClassName == "TextButton" and d.Name ~= "Alvo" then
				d.Selectable = true
				d.SelectionImageObject = Ctl.realceControle()
			end
		end
	end
end

local function limpar(f: Instance)
	for _, c in ipairs(f:GetChildren()) do
		c:Destroy()
	end
end

-- ----- menu: página da esquerda -----
local function menuEsquerda(f: Frame)
	make("ImageLabel", {
		Name = "Emblema",
		Position = UDim2.fromOffset(PAG_W / 2 - 32, 12),
		Size = UDim2.fromOffset(64, 64),
		BackgroundTransparency = 1,
		Image = Imagens.livro_emblema or "",
		ScaleType = Enum.ScaleType.Fit,
	}, f)
	texto(f, "Porto Solaris", 24, 74, PAG_W - 48, 42, F_TITULO, 38)
	texto(f, "Diário de Bordo", 24, 114, PAG_W - 48, 24, F_MAO, 20, TINTA_CLARA)
	enfeite(f, 144)
	local itens = {
		{ "Jogar", "jogar" },
		{ "Oficina", "oficina" },
		{ "Personagem", "personagem" },
		{ "Loja VIP", "loja" },
		{ "Configurações", "config" },
		{ "Sobre", "sobre" },
		{ "Ajuda", "ajuda" },
	}
	local botoes = {}
	for i, it in ipairs(itens) do
		local escolhido = direita == it[2]
		local b = botaoTinta(f, (escolhido and "› " or "") .. it[1], 28, 152 + (i - 1) * 42, PAG_W - 56, 42, 28, function()
			if it[2] == "jogar" then
				tocar("folha")
				virarPara("carro")
			elseif it[2] == "oficina" then
				tocar("folha")
				oficinaCarro = dados and dados.selected or nil
				voltarDaOficina = "menu"
				virarPara("oficina")
			elseif it[2] == "personagem" then
				tocar("folha")
				virarPara("personagem")
			elseif it[2] == "loja" then
				Loja.abrir("menu")
			elseif direita == it[2] then
				mostrarDireita("desenho")
			else
				mostrarDireita(it[2])
			end
		end)
		b.Name = "Botao_" .. it[2]
		table.insert(botoes, b)
	end
	Ctl.ligarGrade(botoes, 1)
end

-- ----- menu: página da direita -----
-- opcoes: os dois textos do carimbo (sim, não) de uma escolha entre duas coisas; sem ela, "Sim ✓" / "Não"
local function toggle(f: Frame, y: number, rotulo: string, nome: string, opcoes: { string }?)
	local larga = opcoes ~= nil
	texto(f, rotulo, 28, y, larga and 184 or 196, 50, F_TEXTO, 17, TINTA, { TextXAlignment = Enum.TextXAlignment.Left })
	local ligado = prefere(nome)
	local rotuloCarimbo = ligado and (opcoes and opcoes[1] or "Sim ✓") or (opcoes and opcoes[2] or "Não")
	local cor = ligado and VERDE or (larga and AZUL_CAPA or CARIMBO)
	local b = carimbo(f, rotuloCarimbo, larga and 216 or 228, y + 3, larga and 96 or 84, 44, cor, larga and 20 or 22, function()
		local novo = not prefere(nome)
		if dados then
			dados.prefs = dados.prefs or {}
			dados.prefs[nome] = novo
		end
		mostrarDireita("config")
		local ok, msg = pedir("Prefs", nome, novo)
		if not ok then
			if dados and dados.prefs then
				dados.prefs[nome] = not novo
			end
			mostrarDireita("config")
			if ui and ui.aviso then
				ui.aviso.Text = msg
			end
		end
	end)
	b.Name = "Opcao_" .. nome
	Ctl.ampliar(b, larga and 96 or 84, 56)
end

-- Gráficos: o carimbo passa por Automático -> Alto -> Médio -> Baixo; Automático mostra o nível em uso.
function Gfx.linhaGraficos(f: Frame, y: number)
	texto(f, "Gráficos: Automático / Alto / Médio / Baixo", 28, y, 168, 50, F_TEXTO, 15, TINTA, { TextXAlignment = Enum.TextXAlignment.Left })
	local atual = Gfx.graficosPref()
	local b = carimbo(f, Gfx.rotuloGraficos(), 202, y + 3, 110, 44, atual == "auto" and VERDE or AZUL_CAPA, 17, function()
		local antes = Gfx.graficosPref()
		local novo = Gfx.GRAFICOS[(table.find(Gfx.GRAFICOS, antes) or 1) % #Gfx.GRAFICOS + 1]
		if dados then
			dados.prefs = dados.prefs or {}
			dados.prefs.graficos = novo
		end
		mostrarDireita("config")
		local ok, msg = pedir("Prefs", "graficos", novo)
		if not ok then
			if dados and dados.prefs then
				dados.prefs.graficos = antes
			end
			mostrarDireita("config")
			if ui and ui.aviso then
				ui.aviso.Text = msg
			end
		end
	end)
	b.Name = "Opcao_graficos"
	b.TextWrapped = true
	b.LineHeight = 0.9
	Ctl.ampliar(b, 110, 56)
end

local function direitaConteudo(f: Frame, qual: string)
	if qual == "desenho" then
		make("ImageLabel", {
			Name = "Ilustracao",
			Position = UDim2.fromOffset(40, 40),
			Size = UDim2.fromOffset(260, 330),
			BackgroundTransparency = 1,
			Image = Imagens.livro_ilustracao or "",
			ScaleType = Enum.ScaleType.Fit,
		}, f)
		texto(f, "~ O Porto ao Entardecer ~", 24, 378, PAG_W - 48, 30, F_MAO, 21, TINTA_CLARA)
		texto(f, "edição 2  ·  " .. #CarCatalog.list .. " carros na garagem do porto", 24, 404, PAG_W - 48, 22, F_TEXTO, 14, TINTA_CLARA)
	elseif qual == "config" then
		texto(f, "Configurações", 24, 34, PAG_W - 48, 44, F_TITULO, 34)
		enfeite(f, 86)
		toggle(f, 100, "Abrir o diário quando entrar no jogo", "livro")
		toggle(f, 158, "Efeito de vidro quebrando ao sair", "vidro")
		-- no celular: botões na tela (DriveController) ou o joystick do Roblox (Shared/Controles.PREF)
		toggle(f, 216, "Controles: Botões / Joystick", "botoes", { "Botões", "Joystick" })
		Gfx.linhaGraficos(f, 274)
		ui.aviso = texto(f, "Suas escolhas ficam guardadas no seu diário.", 28, 330, PAG_W - 56, 50, F_MAO, 17, TINTA_CLARA)
		Ctl.ampliar(botaoTinta(f, "‹ voltar ao desenho", 28, 384, PAG_W - 56, 42, 22, function()
			mostrarDireita("desenho")
		end), 0, ALVO_MIN)
	elseif qual == "sobre" then
		texto(f, "Sobre", 24, 34, PAG_W - 48, 44, F_TITULO, 34)
		enfeite(f, 86)
		texto(
			f,
			"Porto Solaris é uma cidade no litoral feita para dirigir. Passeie pelas avenidas, ganhe Solaris$ andando rápido, compre carros novos, pinte do seu jeito e encontre a galera no Encontro, ao pôr do sol.",
			28,
			100,
			PAG_W - 56,
			196,
			F_TEXTO,
			16,
			TINTA,
			{ TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.15 }
		)
		texto(f, #CarCatalog.list .. " carros  ·  pintura  ·  garagem  ·  exposição", 28, 304, PAG_W - 56, 40, F_MAO, 18, TINTA_CLARA)
		Ctl.ampliar(botaoTinta(f, "‹ voltar ao desenho", 28, 384, PAG_W - 56, 42, 22, function()
			mostrarDireita("desenho")
		end), 0, ALVO_MIN)
	elseif qual == "ajuda" then
		texto(f, "Ajuda", 24, 34, PAG_W - 48, 44, F_TITULO, 34)
		enfeite(f, 86)
		local dicas = {
			"<b>CHAMAR CARRO</b>: seu carro aparece na sua frente.",
			"<b>ACELERAR</b>, <b>FREIO/RÉ</b> e as setas dirigem (ou o Joystick, nas Configurações).",
			"<b>DRIFT</b>: segure na curva. <b>SAIR</b>: sai do carro.",
			"<b>VIRAR CARRO</b>: desvira se capotar.",
			"<b>MENU</b>: garagem, concessionária e pintura.",
			"<b>DIÁRIO</b>: abre este livro de novo.",
		}
		for i, d in ipairs(dicas) do
			texto(f, d, 28, 96 + (i - 1) * 46, PAG_W - 56, 44, F_TEXTO, 15, TINTA, {
				RichText = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
		Ctl.ampliar(botaoTinta(f, "‹ voltar ao desenho", 28, 384, PAG_W - 56, 42, 22, function()
			mostrarDireita("desenho")
		end), 0, ALVO_MIN)
	end
end

-- Troca o conteúdo da página da direita no menu (some, troca, aparece).
mostrarDireita = function(qual: string)
	if not ui then
		return
	end
	local antes = direita
	direita = qual
	Ctl.lembrarSelecao()
	if antes == qual then
		limpar(ui.dir)
		direitaConteudo(ui.dir, qual)
		limpar(ui.esq)
		menuEsquerda(ui.esq)
		Ctl.prepararNavegacao()
		Ctl.restaurarSelecao()
		return
	end
	tocar("folha", 0.25)
	limpar(ui.esq)
	menuEsquerda(ui.esq)
	Ctl.prepararNavegacao()
	Ctl.restaurarSelecao()
	local velho = ui.dir
	animar(T.trocar / 2, function(k)
		alfa(velho, 1 - k)
	end, function()
		limpar(velho)
		direitaConteudo(velho, qual)
		Ctl.prepararNavegacao()
		alfa(velho, 0)
		animar(T.trocar / 2, function(k)
			alfa(velho, k)
		end)
	end)
end

-- ----- "Seu Carro": página da esquerda -----
local function statusCarro(def: any): (string, Color3)
	if dados and dados.selected == def.id then
		return "em uso ✓", VERDE
	elseif possui(def.id) then
		return "na garagem", TINTA
	elseif def.vip then
		return "na Vitrine VIP", CARIMBO -- (Robux: não se compra no livro)
	end
	return dinheiro(def.price), CARIMBO
end

local function slotsDe(def: any): { string }
	local s = CarPaint.slots(def)
	local out = {}
	for _, n in ipairs(s) do
		if n == "body" or n == "rim" then
			table.insert(out, n)
		end
	end
	return out
end

local function carroEsquerda(f: Frame)
	local def = CarCatalog.byId[previa or ""] or CarCatalog.list[1]
	texto(f, "Seu Carro", 24, 30, PAG_W - 48, 44, F_TITULO, 36)
	local abas = { { "Carros", "carros" }, { "Cor", "cor" } }
	if table.find(slotsDe(def), "rim") then
		table.insert(abas, { "Aros", "aros" })
	end
	if aba == "aros" and #abas < 3 then
		aba = "carros"
	end
	local botoesAbas = {}
	for i, a in ipairs(abas) do
		local x = 28 + (i - 1) * 96
		local b = make("TextButton", {
			Name = "Aba_" .. a[2],
			Position = UDim2.fromOffset(x, 74),
			Size = UDim2.fromOffset(92, 42),
			BackgroundTransparency = 1,
			Text = a[1],
			Font = F_TITULO,
			TextSize = 24,
			TextColor3 = aba == a[2] and TINTA or TINTA_CLARA,
		}, f)
		if aba == a[2] then
			make("Frame", { Position = UDim2.fromOffset(x + 14, 114), Size = UDim2.fromOffset(64, 3), BackgroundColor3 = TINTA, BorderSizePixel = 0 }, f)
		end
		table.insert(botoesAbas, b)
		b.Activated:Connect(function()
			if not ocupado and aba ~= a[2] then
				aba = a[2]
				corPrevia = {}
				tocar("caneta", 0.3)
				renderizar()
			end
		end)
	end
	Ctl.ligarGrade(botoesAbas, #botoesAbas)
	linha(f, 28, 122, PAG_W - 56, 0.6)

	if aba == "carros" then
		local lista = make("ScrollingFrame", {
			Name = "Lista",
			Position = UDim2.fromOffset(24, 128),
			Size = UDim2.fromOffset(PAG_W - 48, 250),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = TINTA,
			ScrollBarImageTransparency = 0.3,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			SelectionGroup = true, -- o D-pad percorre a lista antes de sair dela
		}, f)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, lista)
		local botoesLista = {}
		local ordem, categoria = 0, nil
		local yy, linhaSel = 0, nil -- altura da lista e o topo da linha do carro escolhido
		local larg = PAG_W - 60
		for _, d in ipairs(CarCatalog.todos) do -- os de Solaris$ e, no fim, as Edições VIP
			if d.category ~= categoria then
				categoria = d.category
				ordem += 1
				texto(lista, "— " .. categoria .. " —", 0, 0, larg, 28, F_TITULO, 19, TINTA_CLARA, { LayoutOrder = ordem, Name = "Cat_" .. categoria })
				yy += 28
			end
			ordem += 1
			local sel = d.id == def.id
			local b = make("TextButton", {
				Name = "Carro_" .. d.id,
				LayoutOrder = ordem,
				Size = UDim2.fromOffset(larg, 46),
				BackgroundColor3 = TINTA,
				BackgroundTransparency = sel and 0.86 or 1,
				AutoButtonColor = false,
				Text = "",
			}, lista)
			texto(b, (sel and "› " or "") .. d.name, 6, 0, 170, 46, F_TEXTO, 17, TINTA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Nome" })
			local st, cor = statusCarro(d)
			texto(b, st, 170, 0, larg - 176, 46, F_MAO, 17, cor, { TextXAlignment = Enum.TextXAlignment.Right, Name = "Status" })
			linha(b, 0, 45, larg, 0.8)
			table.insert(botoesLista, b)
			b.Activated:Connect(function()
				if not ocupado and previa ~= d.id then
					previa = d.id
					corPrevia = {}
					tocar("caneta", 0.25)
					renderizar()
				end
			end)
			if sel then
				linhaSel = yy
			end
			yy += 46
		end
		if linhaSel then
			-- deixa o carro escolhido à vista
			lista.CanvasPosition = Vector2.new(0, rolagemAVista(linhaSel - 100, linhaSel, 46, 250, yy))
		end
		Ctl.ligarGrade(botoesLista, 1)
	else
		local slot = aba == "cor" and "body" or "rim"
		texto(f, slot == "body" and "Cor da carroceria" or "Cor dos aros", 24, 130, PAG_W - 48, 28, F_TITULO, 22)
		local custom = dados and dados.custom and dados.custom[def.id] or {}
		local atual = corPrevia[slot] or custom[slot]
		local amostras = {}
		for i, c in ipairs(Palette.colors) do
			local col, lin = (i - 1) % 5, math.floor((i - 1) / 5)
			local b = make("TextButton", {
				Name = "Cor_" .. i,
				Position = UDim2.fromOffset(34 + col * 56, 164 + lin * 58),
				Size = UDim2.fromOffset(48, 48),
				BackgroundColor3 = c.color,
				AutoButtonColor = false,
				Text = "",
			}, f)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
			make("UIStroke", { Color = TINTA, Thickness = atual == i and 4 or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
			table.insert(amostras, b)
			b.Activated:Connect(function()
				if not ocupado then
					corPrevia[slot] = i
					tocar("caneta", 0.25)
					renderizar()
				end
			end)
		end
		Ctl.ligarGrade(amostras, 5)
		local nomeCor = atual and Palette.colors[atual] and Palette.colors[atual].name or "Toque numa cor para ver no carro"
		texto(f, nomeCor, 24, 280, PAG_W - 48, 26, F_MAO, 19, TINTA_CLARA)
		if not possui(def.id) then
			texto(f, "Compre este carro para pintar.", 24, 316, PAG_W - 48, 40, F_MAO, 18, CARIMBO)
		elseif corPrevia[slot] and corPrevia[slot] ~= custom[slot] then
			local b = carimbo(f, "Pintar  ·  " .. dinheiro(Palette.PRICE), 70, 314, 200, 44, CARIMBO, 22, function()
				ocupado = true
				local ok, msg = pedir("Paint", def.id, slot, corPrevia[slot])
				ocupado = false
				if ok then
					tocar("carimbo")
					corPrevia[slot] = nil
				end
				renderizar()
				avisar(msg, ok)
			end)
			b.Name = "Pintar"
			Ctl.ampliar(b, 200, ALVO_MIN)
		else
			texto(f, "Cada pintura custa " .. dinheiro(Palette.PRICE) .. ".", 24, 316, PAG_W - 48, 40, F_MAO, 18, TINTA_CLARA)
		end
	end

	local voltar = botaoTinta(f, "‹ Voltar", 24, 386, 104, 44, 24, function()
		tocar("folha")
		virarPara("menu")
	end)
	voltar.Name = "Voltar"
	Ctl.ampliar(voltar, 104, ALVO_MIN)
	local ir = carimbo(f, "Pegar a estrada ›", 140, 386, 176, 44, CARIMBO, 22, function()
		pegarEstrada()
	end)
	ir.Name = "PegarEstrada"
	Ctl.ampliar(ir, 176, ALVO_MIN)
end

-- ----- "Seu Carro": página da direita (o carro girando numa foto) -----
local function prepararPrevia(foto: Frame, def: any, usando: { [string]: string }?)
	local vp = make("ViewportFrame", {
		Name = "Previa",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -30),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(150, 140, 135),
		LightColor = Color3.fromRGB(255, 232, 205),
		LightDirection = Vector3.new(-0.6, -1, -0.45),
	}, foto)
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local tpl = CarPaint.template(def)
	local geo = CarGeometry[def.model]
	if not tpl or not geo then
		texto(foto, "(foto indisponível)", 8, 60, 244, 30, F_MAO, 16, TINTA_CLARA)
		return nil
	end
	local m = tpl:Clone()
	m.Name = "Carro"
	PecasCarro.aplicar(m, def, usando) -- as peças da Oficina, iguais às do carro da rua
	local origem = CFrame.new(0, geo.radius, 0)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = origem * d.CFrame
		end
	end
	m.WorldPivot = CFrame.new()
	m.Parent = vp
	local comp = geo.hi.Z - geo.lo.Z
	make("Part", {
		Name = "Giratorio",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, comp * 1.08, comp * 1.08),
		CFrame = CFrame.new(0, -0.25, (geo.lo.Z + geo.hi.Z) / 2) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(70, 46, 28),
		Material = Enum.Material.Wood,
		Anchored = true,
	}, vp)
	return {
		vp = vp,
		cam = cam,
		modelo = m,
		centro = Vector3.new(0, (geo.hi.Y + geo.radius) * 0.42, (geo.lo.Z + geo.hi.Z) / 2),
		dist = comp * 1.55,
	}
end

local function pintarPrevia()
	if not ui or not ui.previa or not ui.previa.modelo or ui.previa.modelo.Name ~= "Carro" then
		return -- (a foto do "Seu Personagem" não tem pintura)
	end
	local def = CarCatalog.byId[carroNaFoto() or ""]
	if not def then
		return
	end
	local custom = dados and dados.custom and dados.custom[def.id] or {}
	local cores = corPrevia
	if tela == "oficina" then
		cores = {} -- na Oficina, a pintura que o carro já tem
	end
	local mistura = { body = cores.body or custom.body, rim = cores.rim or custom.rim }
	CarPaint.apply(ui.previa.modelo, mistura, def)
end

-- Barra de desempenho. antes: o valor com as peças instaladas, quando a barra mostra uma peça tocada
-- (o que ela acrescenta fica em verde; o que ela tira, em vermelho claro).
local function barra(f: Frame, y: number, rotulo: string, valor: number, max: number, mostrar: string, antes: number?)
	texto(f, rotulo, 24, y, 96, 24, F_TEXTO, 15, TINTA, { TextXAlignment = Enum.TextXAlignment.Left })
	local fundo = make("Frame", { Name = "Barra_" .. rotulo, Position = UDim2.fromOffset(122, y + 7), Size = UDim2.fromOffset(108, 11), BackgroundTransparency = 1 }, f)
	make("UIStroke", { Color = TINTA, Thickness = 1.5, Transparency = 0.2 }, fundo)
	local a = clamp01((antes or valor) / max)
	local b = clamp01(valor / max)
	make("Frame", { Name = "Cheio", Size = UDim2.new(math.min(a, b), 0, 1, 0), BackgroundColor3 = TINTA, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, fundo)
	if b > a then
		make("Frame", { Name = "Ganho", Position = UDim2.new(a, 0, 0, 0), Size = UDim2.new(b - a, 0, 1, 0), BackgroundColor3 = VERDE, BackgroundTransparency = 0.05, BorderSizePixel = 0 }, fundo)
	elseif a > b then
		make("Frame", { Name = "Perda", Position = UDim2.new(b, 0, 0, 0), Size = UDim2.new(a - b, 0, 1, 0), BackgroundColor3 = CARIMBO, BackgroundTransparency = 0.6, BorderSizePixel = 0 }, fundo)
	end
	local cor = TINTA
	if b > a then
		cor = VERDE
	elseif a > b then
		cor = CARIMBO
	end
	texto(f, mostrar, 234, y, PAG_W - 24 - 234, 24, F_MAO, 16, cor, { Name = "Valor_" .. rotulo, TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
end

-- As barras vão até o melhor carro com o melhor motor e o melhor turbo da Oficina.
local maxVel, maxForca = 0, 0
do
	local turbinado = {}
	for _, c in ipairs({ "motor", "turbo" }) do
		local melhor = nil
		for _, o in ipairs(Pecas.porId[c].opcoes) do
			if not melhor or o.vel > melhor.vel then
				melhor = o
			end
		end
		turbinado[c] = melhor.id
	end
	for _, d in ipairs(CarCatalog.list) do
		local v, f = Pecas.desempenho(d, turbinado)
		maxVel = math.max(maxVel, v)
		maxForca = math.max(maxForca, f)
	end
end
local function nota(forca: number): number
	return math.clamp(math.floor(10 * forca / maxForca + 0.5), 1, 10)
end

-- A foto colada na página: papel branco, céu de fim de tarde e o carro (com as peças) girando.
-- A câmera da foto girando em volta do que está nela (carro ou manequim). Chamada a cada quadro e também logo que
-- a foto é montada, para o primeiro quadro já sair enquadrado.
local function girarFoto(p: any)
	if not p or not p.cam then
		return
	end
	local alvo = p.centro
	local de = alvo + Vector3.new(math.sin(giroPrevia) * p.dist, p.dist * (p.alto or 0.32), math.cos(giroPrevia) * p.dist)
	p.cam.CFrame = CFrame.lookAt(de, alvo)
end

-- A foto colada na página (moldura branca, céu de fim de tarde, legenda e duas fitas), de y até y + altura.
local function molduraFoto(f: Frame, legenda: string, y: number, altura: number): Frame
	local foto = make("Frame", {
		Name = "Foto",
		Position = UDim2.fromOffset(36, y),
		Size = UDim2.fromOffset(268, altura),
		BackgroundColor3 = CREME,
		BorderSizePixel = 0,
	}, f)
	make("UIStroke", { Color = TINTA, Thickness = 1, Transparency = 0.55 }, foto)
	local ceu = make("Frame", { Name = "Ceu", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, foto)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 70, 130)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(236, 128, 96)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 196, 120)),
		}),
	}, ceu)
	texto(foto, legenda, 8, altura - 22, 252, 20, F_MAO, 14, TINTA_CLARA, { Name = "Legenda" })
	for _, lado in ipairs({ -1, 1 }) do
		make("Frame", {
			Name = "Fita",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(lado < 0 and 44 or PAG_W - 44, y + 4),
			Size = UDim2.fromOffset(58, 16),
			Rotation = lado * -32,
			BackgroundColor3 = Color3.fromRGB(236, 222, 180),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
		}, f)
	end
	return foto
end

local function fotoColada(f: Frame, def: any, usando: { [string]: string }?, legenda: string)
	local foto = molduraFoto(f, legenda, 96, 182)
	ui.previa = prepararPrevia(foto, def, usando)
	girarFoto(ui.previa)
	pintarPrevia()
end

-- Carro da garagem: no lugar do preço, o caminho para a Oficina dele.
local function irOficina(f: Frame, def: any)
	local b = botaoTinta(f, "Oficina ›", 20, 344, 150, 44, 26, function()
		tocar("folha")
		oficinaCarro = def.id
		voltarDaOficina = "carro"
		virarPara("oficina")
	end)
	b.Name = "IrOficina"
	Ctl.ampliar(b, 150, ALVO_MIN)
end

local function carroDireita(f: Frame)
	local def = CarCatalog.byId[previa or ""] or CarCatalog.list[1]
	local n = table.find(CarCatalog.list, def) or 1
	texto(f, def.name, 24, 28, PAG_W - 48, 40, F_TITULO, 32)
	local sub = def.category .. "  ·  nº " .. string.format("%02d", n) .. " de " .. #CarCatalog.list
	if def.vip then
		sub = "Edição VIP  ·  com Robux, na Vitrine VIP"
	end
	texto(f, sub, 24, 66, PAG_W - 48, 22, F_MAO, 17, TINTA_CLARA, { Name = "Sub" })

	-- a foto colada com o carro girando (com as peças da Oficina, se ele for seu)
	local usando = possui(def.id) and pecasDe(def.id).usando or nil
	fotoColada(f, def, usando, "Porto Solaris, fim de tarde")

	local vel, forca = Pecas.desempenho(def, usando)
	barra(f, 286, "Velocidade", vel, maxVel, vel .. " km/h")
	barra(f, 312, "Força", forca, maxForca, nota(forca) .. " de 10")

	-- preço e ação
	local acao
	if not possui(def.id) and def.vip then
		-- Edição VIP: o preço em Robux (a palavra, na letra de mão) e onde comprar; o livro não vende com Robux
		local it = LojaRobux.porChave[def.passe]
		texto(f, it and LojaRobux.preco(it.robux) or "", 24, 344, 140, 44, F_MAO, 24, CARIMBO, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Preco" })
		acao = carimbo(f, "Na Vitrine", 176, 344, 136, 44, CARIMBO, 24, function()
			tocar("caneta", 0.3)
			avisar("Ela fica na Vitrine VIP do Encontro: toque na placa do carro.", true)
		end)
	elseif not possui(def.id) then
		texto(f, dinheiro(def.price), 24, 344, 140, 44, F_MAO, 24, CARIMBO, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Preco" })
		acao = carimbo(f, "Comprar", 176, 344, 136, 44, CARIMBO, 24, function()
			ocupado = true
			local ok, msg = pedir("Buy", def.id)
			if ok then
				tocar("carimbo")
				-- já deixa o carro novo em uso (o servidor aceita um pedido a cada 0,4 s)
				depois(0.45, function()
					local ok2 = pedir("Select", def.id)
					if ok2 and dados then
						dados.selected = def.id
					end
					ocupado = false
					renderizar()
					avisar(ok2 and "Já está em uso. Boa viagem!" or "", true)
				end)
			else
				ocupado = false
			end
			renderizar()
			avisar(msg, ok)
		end)
	elseif dados and dados.selected == def.id then
		irOficina(f, def)
		acao = carimbo(f, "Em uso ✓", 176, 344, 136, 44, VERDE, 24, nil)
	else
		irOficina(f, def)
		acao = carimbo(f, "Usar este", 176, 344, 136, 44, TINTA, 24, function()
			ocupado = true
			local ok, msg = pedir("Select", def.id)
			ocupado = false
			if ok and dados then
				dados.selected = def.id
				tocar("carimbo")
			end
			renderizar()
			avisar(msg, ok)
		end)
	end
	acao.Name = "Acao"
	Ctl.ampliar(acao, 136, ALVO_MIN)
	ui.carteira = texto(f, "Carteira: " .. (dados and dinheiro(dados.money) or "..."), 24, 396, PAG_W - 48, 30, F_MAO, 19, TINTA, { Name = "Carteira" })
end

-- =====================================================================================
-- "Oficina": peças do carro (Shared/Pecas). Tocar numa peça só mostra na foto; o carimbo compra ou instala.
-- =====================================================================================
local function carrosDaGaragem(): { any }
	local out = {}
	for _, d in ipairs(CarCatalog.todos) do
		if possui(d.id) then
			table.insert(out, d)
		end
	end
	return out
end

-- O carro da Oficina: o pedido, se ele é do jogador; senão o carro em uso; senão o primeiro da garagem.
local function carroDaOficina(): any
	if oficinaCarro and possui(oficinaCarro) and CarCatalog.byId[oficinaCarro] then
		return CarCatalog.byId[oficinaCarro]
	end
	if dados and dados.selected and possui(dados.selected) and CarCatalog.byId[dados.selected] then
		return CarCatalog.byId[dados.selected]
	end
	return carrosDaGaragem()[1] or CarCatalog.list[1]
end

-- Instalada nesta categoria (Pecas.ORIGINAL = a de fábrica).
local function instalada(id: string, cat: string): string
	return pecasDe(id).usando[cat] or Pecas.ORIGINAL
end

-- Nome curto da opção numa linha da lista.
local function nomeOpcao(cat: string, o: any): string
	if cat == "rodas" then
		local d = CarCatalog.byId[o.id]
		return d and d.name or o.nome
	end
	return o.nome
end

-- Segunda linha da opção: o que ela faz.
local function descricao(cat: string, o: any): string
	if o.vel or o.forca then
		local partes = {}
		if o.vel and o.vel ~= 1 then
			table.insert(partes, "+" .. math.floor((o.vel - 1) * 100 + 0.5) .. "% velocidade")
		end
		if o.forca and o.forca ~= 1 then
			table.insert(partes, "+" .. math.floor((o.forca - 1) * 100 + 0.5) .. "% força")
		end
		return table.concat(partes, "  ·  ")
	end
	return o.desc or ""
end

-- Como a opção está para este carro: texto e cor da coluna da direita.
local function estadoPeca(id: string, cat: string, opcao: string): (string, Color3)
	if instalada(id, cat) == opcao then
		return "no carro ✓", VERDE
	elseif opcao == Pecas.ORIGINAL then
		return "grátis", TINTA_CLARA
	elseif pecasDe(id).compradas[Pecas.chave(cat, opcao)] then
		return "já é sua", TINTA
	end
	local o = Pecas.opcoes[cat][opcao]
	if o and o.passe then
		-- exclusiva: trancada até ter o passe (Loja VIP); o servidor confere de novo
		if Loja.temChave(o.passe) then
			return "já é sua", TINTA
		end
		return o.passe == "passe_vip" and "VIP" or "Robux", CARIMBO
	end
	return dinheiro(o and o.preco or 0), CARIMBO
end

-- Compra/instala/tira a peça no servidor; o carro na rua é remontado lá.
local function instalar(def: any, cat: string, opcao: string)
	ocupado = true
	local ok, msg = pedir("Part", def.id, cat, opcao)
	ocupado = false
	if ok then
		tocar("carimbo")
		if dados then
			dados.pecas = dados.pecas or {}
			local p = dados.pecas[def.id] or { usando = {}, compradas = {} }
			dados.pecas[def.id] = p
			p.usando = p.usando or {}
			p.compradas = p.compradas or {}
			if opcao == Pecas.ORIGINAL then
				p.usando[cat] = nil
			else
				p.usando[cat] = opcao
				p.compradas[Pecas.chave(cat, opcao)] = true
			end
		end
		escolha = nil
	end
	renderizar()
	avisar(msg, ok)
end

local ROW_H = 46
local LISTA_Y, LISTA_H = 162, 218
local rolagemOficina = 0 -- a lista não pula para o topo a cada toque

local function oficinaEsquerda(f: Frame)
	local def = carroDaOficina()
	texto(f, "Oficina", 24, 18, PAG_W - 48, 44, F_TITULO, 36)

	-- categorias: 4 na primeira linha, 3 na segunda
	local largura = PAG_W - 48
	for i, cat in ipairs(Pecas.categorias) do
		local linhaCat = i <= 4 and 0 or 1
		local porLinha = linhaCat == 0 and 4 or 3
		local col = linhaCat == 0 and i - 1 or i - 5
		local w = (largura - (porLinha - 1) * 4) / porLinha
		local sel = categoria == cat.id
		local b = make("TextButton", {
			Name = "Cat_" .. cat.id,
			Position = UDim2.fromOffset(24 + col * (w + 4), 66 + linhaCat * 46),
			Size = UDim2.fromOffset(w, 42),
			BackgroundColor3 = TINTA,
			BackgroundTransparency = sel and 0.08 or 1,
			AutoButtonColor = false,
			Text = cat.nome,
			Font = F_TITULO,
			TextScaled = true,
			TextColor3 = sel and CREME or TINTA,
		}, f)
		make("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 12 }, b)
		make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, b) -- "Escapamento" longe da borda
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		make("UIStroke", { Color = TINTA, Thickness = 1.5, Transparency = sel and 0 or 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		if instalada(def.id, cat.id) ~= Pecas.ORIGINAL then
			-- bolinha verde: tem peça instalada nesta categoria
			local pinta = make("Frame", { Name = "Instalada", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = VERDE, BorderSizePixel = 0 }, b)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, pinta)
			make("UIStroke", { Color = CREME, Thickness = 1.5 }, pinta)
		end
		b.Activated:Connect(function()
			if not ocupado and categoria ~= cat.id then
				categoria = cat.id
				escolha = nil
				rolagemOficina = 0
				tocar("caneta", 0.3)
				renderizar()
			end
		end)
	end
	local cat = Pecas.porId[categoria]

	-- opções: a de fábrica e as da categoria (as rodas do próprio carro são as de fábrica)
	local opcoes = { { id = Pecas.ORIGINAL, nome = "De fábrica" } }
	for _, o in ipairs(cat.opcoes) do
		if Pecas.opcao(def, cat.id, o.id) then
			table.insert(opcoes, o)
		end
	end
	local larg = PAG_W - 60
	local lista = make("ScrollingFrame", {
		Name = "Lista",
		Position = UDim2.fromOffset(24, LISTA_Y),
		Size = UDim2.fromOffset(PAG_W - 48, LISTA_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = TINTA,
		ScrollBarImageTransparency = 0.3,
		CanvasSize = UDim2.fromOffset(0, #opcoes * ROW_H),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		SelectionGroup = true,
	}, f)
	ui.listaOficina = lista
	local marcada = escolha or instalada(def.id, cat.id)
	local iSel = nil
	for i, o in ipairs(opcoes) do
		local sel = marcada == o.id
		if sel then
			iSel = i
		end
		local b = make("TextButton", {
			Name = "Opcao_" .. o.id,
			Position = UDim2.fromOffset(0, (i - 1) * ROW_H),
			Size = UDim2.fromOffset(larg, ROW_H),
			BackgroundColor3 = TINTA,
			BackgroundTransparency = sel and 0.86 or 1,
			AutoButtonColor = false,
			Text = "",
		}, lista)
		local x = 6
		if o.cor then
			local pinta = make("Frame", { Name = "CorNeon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(6, ROW_H / 2), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = o.cor, BorderSizePixel = 0 }, b)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, pinta)
			make("UIStroke", { Color = TINTA, Thickness = 1 }, pinta)
			x = 28
		end
		local sub = ""
		if o.id ~= Pecas.ORIGINAL then
			sub = descricao(cat.id, o)
		end
		local nome = o.nome
		if o.id ~= Pecas.ORIGINAL then
			nome = nomeOpcao(cat.id, o)
		end
		if sel then
			nome = "› " .. nome
		end
		if sub == "" then
			texto(b, nome, x, 0, 182 - x, ROW_H, F_TEXTO, 17, TINTA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Nome", TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		else
			texto(b, nome, x, 3, 182 - x, 22, F_TEXTO, 17, TINTA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Nome", TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
			texto(b, sub, x, 24, larg - x - 4, 19, F_MAO, 14, TINTA_CLARA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Sub", TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local st, cor = estadoPeca(def.id, cat.id, o.id)
		local stY, stH = 0, ROW_H
		if sub ~= "" then
			stY, stH = 3, 22
		end
		texto(b, st, 184, stY, larg - 188, stH, F_MAO, 17, cor, { TextXAlignment = Enum.TextXAlignment.Right, Name = "Status", TextWrapped = false })
		linha(b, 0, ROW_H - 1, larg, 0.8)
		b.Activated:Connect(function()
			if not ocupado then
				escolha = o.id
				if o.id == instalada(def.id, cat.id) then
					escolha = nil -- a que já está no carro: nada a fazer
				end
				rolagemOficina = lista.CanvasPosition.Y
				tocar("caneta", 0.25)
				renderizar()
			end
		end)
	end
	-- a peça marcada sempre à vista (ex.: rodas de ouro, a última da lista)
	local topoSel = iSel and (iSel - 1) * ROW_H or rolagemOficina
	lista.CanvasPosition = Vector2.new(0, rolagemAVista(rolagemOficina, topoSel, iSel and ROW_H or 0, LISTA_H, #opcoes * ROW_H))

	local voltar = botaoTinta(f, "‹ Voltar", 24, 386, 104, 44, 24, function()
		tocar("folha")
		virarPara(voltarDaOficina)
	end)
	voltar.Name = "Voltar"
	Ctl.ampliar(voltar, 104, ALVO_MIN)
	local ir = carimbo(f, "Pegar a estrada ›", 140, 386, 176, 44, CARIMBO, 22, function()
		pegarEstrada()
	end)
	ir.Name = "PegarEstrada"
	Ctl.ampliar(ir, 176, ALVO_MIN)
end

local function oficinaDireita(f: Frame)
	local def = carroDaOficina()
	local cat = Pecas.porId[categoria]

	-- o carro: ‹ nome › (troca entre os carros da garagem)
	local garagem = carrosDaGaragem()
	local titulo = texto(f, def.name, 66, 24, PAG_W - 132, 42, F_TITULO, 32, TINTA, { Name = "CarroOficina", TextScaled = true })
	make("UITextSizeConstraint", { MaxTextSize = 32, MinTextSize = 20 }, titulo)
	if #garagem > 1 then
		local i = table.find(garagem, def) or 1
		for _, lado in ipairs({ -1, 1 }) do
			local b = botaoTinta(f, lado < 0 and "‹" or "›", lado < 0 and 18 or PAG_W - 62, 22, 44, 44, 52, function()
				local outro = garagem[(i - 1 + lado) % #garagem + 1]
				oficinaCarro = outro.id
				escolha = nil
				rolagemOficina = 0
				tocar("caneta", 0.25)
				renderizar()
			end)
			b.Name = lado < 0 and "CarroAnterior" or "CarroProximo"
			Ctl.ampliar(b, ALVO_MIN, ALVO_MIN)
		end
	end
	texto(f, cat.dica, 24, 66, PAG_W - 48, 22, F_MAO, 16, TINTA_CLARA, { Name = "Dica" })

	local agora = pecasDe(def.id).usando
	local vendo = usandoCom(def.id, categoria, escolha)
	local o = escolha and escolha ~= Pecas.ORIGINAL and Pecas.opcoes[categoria][escolha]
	local legenda = "Oficina do Porto"
	if o then
		legenda = "Prévia: " .. Pecas.nomeCompleto(categoria, o)
	elseif escolha then
		legenda = "Prévia: de fábrica"
	end
	fotoColada(f, def, vendo, legenda)

	local vel0, forca0 = Pecas.desempenho(def, agora)
	local vel, forca = Pecas.desempenho(def, vendo)
	barra(f, 286, "Velocidade", vel, maxVel, vel .. " km/h", vel0)
	local forcaTxt = nota(forca) .. " de 10"
	if forca ~= forca0 then
		local pct = math.floor((forca / forca0 - 1) * 100 + 0.5)
		forcaTxt = (pct > 0 and "+" or "") .. pct .. "%"
	end
	barra(f, 312, "Força", forca, maxForca, forcaTxt, forca0)

	-- preço e ação
	local alvo = escolha or instalada(def.id, categoria)
	local acao
	if alvo == instalada(def.id, categoria) then
		local nome = "peça de fábrica"
		if alvo ~= Pecas.ORIGINAL then
			nome = Pecas.nomeCompleto(categoria, Pecas.opcoes[categoria][alvo])
		end
		local l = texto(f, nome, 24, 344, 148, 44, F_MAO, 19, TINTA_CLARA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Preco", TextScaled = true })
		make("UITextSizeConstraint", { MaxTextSize = 19, MinTextSize = 12 }, l)
		acao = carimbo(f, "No carro ✓", 176, 344, 136, 44, VERDE, 24, nil)
	else
		local st, cor = estadoPeca(def.id, categoria, alvo)
		local rotulo = "Instalar"
		if alvo == Pecas.ORIGINAL then
			rotulo = "Tirar peça"
		elseif cor == CARIMBO then
			rotulo = "Comprar"
		end
		texto(f, st, 24, 344, 148, 44, F_MAO, 24, cor, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Preco" })
		local corCarimbo = TINTA
		if cor == CARIMBO then
			corCarimbo = CARIMBO
		end
		local exclusiva = alvo ~= Pecas.ORIGINAL and Pecas.opcoes[categoria][alvo]
		exclusiva = exclusiva and exclusiva.passe and not Loja.temChave(exclusiva.passe) and exclusiva.passe
		if exclusiva then
			-- trancada (sem o passe): o carimbo leva à Loja VIP, onde se compra
			rotulo = "Loja VIP ›"
		end
		acao = carimbo(f, rotulo, 176, 344, 136, 44, corCarimbo, 24, function()
			if exclusiva then
				Loja.abrir("oficina")
			else
				instalar(def, categoria, alvo)
			end
		end)
	end
	acao.Name = "Acao"
	Ctl.ampliar(acao, 136, ALVO_MIN)
	ui.carteira = texto(f, "Carteira: " .. (dados and dinheiro(dados.money) or "..."), 24, 396, PAG_W - 48, 30, F_MAO, 19, TINTA, { Name = "Carteira" })
end

-- =====================================================================================
-- Loja VIP: os itens de Shared/LojaRobux. O livro só mostra e abre a janela de compra do Roblox
-- (MarketplaceService, do cliente); quem entrega é o servidor (ServerStorage/Modules/Robux).
-- Sem id no Roblox (IdsRobux) ou fora de venda: "EM BREVE". Passe que o jogador já tem: "COMPRADO".
-- =====================================================================================
Loja.mercado = game:GetService("MarketplaceService")
Loja.voltar = "menu" -- de onde veio: "menu" | "oficina"
Loja.donos = {} :: { [number]: boolean } -- id do passe -> tem (UserOwnsGamePassAsync, uma vez por id)
Loja.rolagem = {} :: { [string]: number }
Loja.ROW, Loja.CAB = 48, 26
Loja.SECOES = {
	{ id = "carros", titulo = "Carros VIP", filtro = function(it) return it.carro ~= nil end },
	{ id = "passes", titulo = "Passes", filtro = function(it) return it.tipo == "passe" and it.carro == nil and it.peca == nil end },
	{ id = "pecas", titulo = "Peças exclusivas", filtro = function(it) return it.peca ~= nil end },
	{ id = "solaris", titulo = "Solaris$", filtro = function(it) return it.tipo == "produto" end },
}

-- O jogador tem o passe desta chave (pelo save que o servidor manda ou pelo Roblox).
function Loja.temChave(chave: string): boolean
	local p = dados and dados.robux and dados.robux.passes
	if p and p[chave] == true then
		return true
	end
	local id = LojaRobux.id(chave)
	return id ~= nil and Loja.donos[id] == true
end

-- Pergunta ao Roblox pelos passes com id ainda não conferidos (espera a resposta: rode em task.spawn).
-- Devolve true se achou algum que o jogador tem.
function Loja.conferir(): boolean
	local achou = false
	for _, it in ipairs(LojaRobux.itens) do
		local id = it.tipo == "passe" and LojaRobux.id(it.chave)
		if id and Loja.donos[id] == nil then
			local ok, tem = pcall(Loja.mercado.UserOwnsGamePassAsync, Loja.mercado, player.UserId, id)
			if ok then
				Loja.donos[id] = tem == true
				achou = achou or tem == true
			end
		end
	end
	return achou
end

-- Confere os passes e, se mudou algo, refaz a Loja (depois da folha virar).
function Loja.vigiar()
	if Loja.conferir() then
		while ocupado do
			task.wait(0.1)
		end
		if aberto and tela == "loja" then
			renderizar()
		end
	end
end

-- O carimbo de um item: "COMPRADO", "EM BREVE" ou "COMPRAR".
function Loja.estado(it: any): (string, Color3)
	if it.tipo == "passe" and Loja.temChave(it.chave) then
		return "COMPRADO", VERDE
	elseif not LojaRobux.disponivel(it.chave) then
		return "EM BREVE", TINTA_CLARA
	end
	return "COMPRAR", CARIMBO
end

-- Abre a janela de compra do Roblox (passe ou produto).
function Loja.comprar(it: any)
	local id = LojaRobux.id(it.chave)
	if not id or Loja.estado(it) ~= "COMPRAR" then
		return
	end
	tocar("carimbo")
	if it.tipo == "passe" then
		pcall(Loja.mercado.PromptGamePassPurchase, Loja.mercado, player, id)
	else
		pcall(Loja.mercado.PromptProductPurchase, Loja.mercado, player, id)
	end
end

function Loja.abrir(de: string)
	Loja.voltar = de
	tocar("folha")
	virarPara("loja")
end

-- Uma lista rolável com as seções dadas; devolve os carimbos (para o D-pad).
function Loja.lista(f: Frame, y: number, h: number, secoes: { any }, lado: string): { GuiObject }
	local larg = PAG_W - 54
	local lista = make("ScrollingFrame", {
		Name = "Lista",
		Position = UDim2.fromOffset(24, y),
		Size = UDim2.fromOffset(PAG_W - 48, h),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = TINTA,
		ScrollBarImageTransparency = 0.3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		SelectionGroup = true,
	}, f)
	local yy, botoes = 0, {}
	for _, s in ipairs(secoes) do
		texto(lista, s.titulo, 0, yy, larg, Loja.CAB, F_TITULO, 20, TINTA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Secao_" .. s.id })
		linha(lista, 0, yy + Loja.CAB - 2, larg, 0.55)
		yy += Loja.CAB
		for _, it in ipairs(LojaRobux.itens) do
			if s.filtro(it) then
				local row = make("Frame", { Name = "Linha_" .. it.chave, Position = UDim2.fromOffset(0, yy), Size = UDim2.fromOffset(larg, Loja.ROW), BackgroundTransparency = 1 }, lista)
				local img = Imagens[it.icone]
				if type(img) == "string" and img ~= "" then
					make("ImageLabel", { Name = "Icone", Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit }, row)
				else
					texto(row, LojaRobux.emoji(it), 0, 0, 32, Loja.ROW, F_TEXTO, 22, TINTA, { Name = "Icone", TextWrapped = false })
				end
				local rot, cor = Loja.estado(it)
				texto(row, it.nome, 36, 4, larg - 144, 22, F_TEXTO, 16, TINTA, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Nome", TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
				texto(row, LojaRobux.preco(it.robux), 36, 25, larg - 144, 19, F_MAO, 15, rot == "EM BREVE" and TINTA_CLARA or CARIMBO, { TextXAlignment = Enum.TextXAlignment.Left, Name = "Preco", TextWrapped = false })
				local b = carimbo(row, rot, larg - 104, 3, 100, 42, cor, 16, rot == "COMPRAR" and function()
					Loja.comprar(it)
				end or nil)
				b.Name = "Loja_" .. it.chave
				Ctl.ampliar(b, 100, ALVO_MIN)
				linha(row, 0, Loja.ROW - 1, larg, 0.8)
				table.insert(botoes, b)
				yy += Loja.ROW
			end
		end
	end
	lista.CanvasSize = UDim2.fromOffset(0, yy)
	lista.CanvasPosition = Vector2.new(0, math.clamp(Loja.rolagem[lado] or 0, 0, math.max(0, yy - h)))
	lista:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		Loja.rolagem[lado] = lista.CanvasPosition.Y
	end)
	Ctl.ligarGrade(botoes, 1)
	return botoes
end

function Loja.esquerda(f: Frame)
	texto(f, "Loja VIP", 24, 18, PAG_W - 48, 44, F_TITULO, 36)
	texto(f, "Com Robux, pela janela do Roblox.", 24, 58, PAG_W - 48, 22, F_MAO, 16, TINTA_CLARA, { Name = "Dica" })
	local botoes = Loja.lista(f, 86, 292, { Loja.SECOES[1], Loja.SECOES[2] }, "esq")
	local voltar = botaoTinta(f, "‹ Voltar", 24, 386, 104, 44, 24, function()
		tocar("folha")
		virarPara(Loja.voltar)
	end)
	voltar.Name = "Voltar"
	Ctl.ampliar(voltar, 104, ALVO_MIN)
	local ultimo = botoes[#botoes]
	if ultimo then
		ultimo.NextSelectionDown = voltar
		voltar.NextSelectionUp = ultimo
	end
end

function Loja.direita(f: Frame)
	Loja.lista(f, 24, 354, { Loja.SECOES[3], Loja.SECOES[4] }, "dir")
	ui.carteira = texto(f, "Carteira: " .. (dados and dinheiro(dados.money) or "..."), 24, 396, PAG_W - 48, 30, F_MAO, 19, TINTA, { Name = "Carteira" })
end

-- A compra de um passe terminou: passa a "COMPRADO" na hora (o servidor entrega e manda o save depois).
Loja.mercado.PromptGamePassPurchaseFinished:Connect(function(quem: Player, id: number, comprou: boolean)
	if quem ~= player or not comprou then
		return
	end
	Loja.donos[id] = true
	if aberto and ui and not ocupado and (tela == "loja" or tela == "oficina") then
		renderizar()
	end
end)

-- =====================================================================================
-- "Seu Personagem": pele, rosto, cabelo, camisa, calça e sapatos (Shared/Aparencia; tudo de graça). Tocar numa
-- opção só prova no manequim da foto; o carimbo "Vestir" pede ao servidor, que veste o personagem de verdade.
-- =====================================================================================
local TILE, TILE_GAP, TILES_LINHA = 70, 4, 4
local GRADE_Y, GRADE_H = 162, 218
local rolagemPersonagem = 0 -- a grade não pula para o topo a cada toque
local sorteio = Random.new()

-- O manequim e os cabelos vêm do servidor (Modules/Personagem), em ReplicatedStorage.Personagem.
local function pastaPersonagem(): Instance?
	return ReplicatedStorage:FindFirstChild("Personagem")
end
local function cabeloDe(id: string): Instance?
	local o = Aparencia.opcao("cabelo", id)
	local pasta = pastaPersonagem()
	local cabelos = pasta and pasta:FindFirstChild("Cabelos")
	if not o or not o.asset or not cabelos then
		return nil
	end
	return cabelos:FindFirstChild(tostring(o.asset))
end
local function visualSalvo(): any
	return Aparencia.consertar(dados and dados.visual)
end
local function mesmoVisual(a: any, b: any): boolean
	for _, cat in ipairs(Aparencia.categorias) do
		if a[cat.id] ~= b[cat.id] then
			return false
		end
	end
	return true
end

-- A foto do "Seu Personagem": o manequim, vestido com o visual provado, num pedestal de madeira.
local function prepararBoneco(foto: Frame)
	local vp = make("ViewportFrame", {
		Name = "Previa",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -30),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(165, 150, 140),
		LightColor = Color3.fromRGB(255, 236, 210),
		LightDirection = Vector3.new(-0.5, -0.8, -0.6),
	}, foto)
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local pasta = pastaPersonagem()
	local molde = pasta and pasta:FindFirstChild("Manequim")
	if not molde then
		texto(foto, "(a foto está revelando...)", 8, 70, 252, 30, F_MAO, 16, TINTA_CLARA, { Name = "Revelando" })
		return nil
	end
	-- WorldModel: o boneco com Humanoid desenha as roupas clássicas dentro da foto
	local mundo = make("WorldModel", { Name = "Mundo" }, vp)
	local m = molde:Clone()
	m.Name = "Boneco"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	-- de pé no chão (y = 0), no meio, de frente para a câmera (que começa olhando de +Z)
	local caixa, tam = m:GetBoundingBox()
	local alvo = CFrame.new(0, tam.Y / 2, 0) * CFrame.Angles(0, math.pi, 0)
	m:PivotTo(alvo * caixa:ToObjectSpace(m:GetPivot()))
	Vestir.aplicar(m, provando)
	Vestir.cabelo(m, cabeloDe(provando.cabelo))
	m.Parent = mundo
	make("Part", {
		Name = "Pedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 3.4, 3.4),
		CFrame = CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(70, 46, 28),
		Material = Enum.Material.Wood,
		Anchored = true,
	}, vp)
	local h = math.max(tam.Y, 1)
	return {
		vp = vp,
		cam = cam,
		modelo = m,
		centro = Vector3.new(0, h * 0.53, 0),
		dist = h * 2.5, -- o corpo inteiro e o cabelo (que fica acima da caixa do corpo) cabem na foto
		alto = 0.12,
	}
end

-- Um ladrilho da grade: a amostra da opção (cor, rosto, cabelo do catálogo ou o desenho da roupa).
local function ladrilho(grade: Instance, i: number, cat: string, o: any, sel: boolean, usando: boolean)
	local col = (i - 1) % TILES_LINHA
	local lin = math.floor((i - 1) / TILES_LINHA)
	local b = make("TextButton", {
		Name = "Opcao_" .. o.id,
		Position = UDim2.fromOffset(col * (TILE + TILE_GAP), lin * (TILE + TILE_GAP)),
		Size = UDim2.fromOffset(TILE, TILE),
		BackgroundColor3 = CREME,
		BackgroundTransparency = sel and 0 or 0.45,
		AutoButtonColor = false,
		Text = "",
	}, grade)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	make("UIStroke", { Color = TINTA, Thickness = sel and 3 or 1, Transparency = sel and 0 or 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local function figura(props: { [string]: any })
		local img = make("ImageLabel", {
			Name = "Imagem",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(62, 62),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
		}, b)
		for k, v in pairs(props) do
			img[k] = v
		end
		return img
	end
	if cat == "pele" then
		local pinta = make("Frame", { Name = "Cor", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = o.cor, BorderSizePixel = 0 }, b)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, pinta)
		make("UIStroke", { Color = TINTA, Thickness = 1, Transparency = 0.35 }, pinta)
	elseif cat == "rosto" then
		-- o rosto em cima da pele que está sendo provada
		local cabeca = make("Frame", { Name = "Cabeca", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(58, 58), BackgroundColor3 = Aparencia.opcao("pele", provando.pele).cor, BorderSizePixel = 0 }, b)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, cabeca)
		figura({ Image = o.imagem, Size = UDim2.fromOffset(58, 58) })
	elseif cat == "cabelo" then
		if o.asset then
			figura({ Image = Aparencia.miniaturaCabelo(o.asset) })
		else
			texto(b, o.nome, 2, 0, TILE - 4, TILE, F_MAO, 16, TINTA_CLARA, { Name = "Nome" })
		end
	else
		local px = Aparencia.ICONE_PX
		figura({
			Image = Aparencia.ICONES,
			ImageRectOffset = Vector2.new((o.icone % 8) * px, math.floor(o.icone / 8) * px),
			ImageRectSize = Vector2.new(px, px),
		})
	end
	if usando then
		-- bolinha verde: é o que o personagem está usando no jogo
		local pinta = make("Frame", { Name = "Usando", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = VERDE, BorderSizePixel = 0 }, b)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, pinta)
		make("UIStroke", { Color = CREME, Thickness = 1.5 }, pinta)
	end
	return b
end

local function personagemEsquerda(f: Frame)
	texto(f, "Seu Personagem", 24, 18, PAG_W - 48, 44, F_TITULO, 36)

	-- categorias: 3 + 3
	local largura = PAG_W - 48
	local w = (largura - 2 * 4) / 3
	for i, cat in ipairs(Aparencia.categorias) do
		local col = (i - 1) % 3
		local lin = math.floor((i - 1) / 3)
		local sel = catPersonagem == cat.id
		local b = make("TextButton", {
			Name = "Cat_" .. cat.id,
			Position = UDim2.fromOffset(24 + col * (w + 4), 66 + lin * 46),
			Size = UDim2.fromOffset(w, 42),
			BackgroundColor3 = TINTA,
			BackgroundTransparency = sel and 0.08 or 1,
			AutoButtonColor = false,
			Text = cat.nome,
			Font = F_TITULO,
			TextScaled = true,
			TextColor3 = sel and CREME or TINTA,
		}, f)
		make("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 12 }, b)
		make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, b)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		make("UIStroke", { Color = TINTA, Thickness = 1.5, Transparency = sel and 0 or 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		b.Activated:Connect(function()
			if not ocupado and catPersonagem ~= cat.id then
				catPersonagem = cat.id
				rolagemPersonagem = 0
				tocar("caneta", 0.3)
				renderizar()
			end
		end)
	end

	-- a grade de opções da categoria
	local cat = Aparencia.porId[catPersonagem]
	local linhas = math.ceil(#cat.opcoes / TILES_LINHA)
	local altura = linhas * (TILE + TILE_GAP) - TILE_GAP
	local grade = make("ScrollingFrame", {
		Name = "Grade",
		Position = UDim2.fromOffset(24, GRADE_Y),
		Size = UDim2.fromOffset(PAG_W - 48, GRADE_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = TINTA,
		ScrollBarImageTransparency = 0.3,
		CanvasSize = UDim2.fromOffset(0, altura),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		SelectionGroup = true,
	}, f)
	ui.gradePersonagem = grade
	local salvo = visualSalvo()
	local vestido = dados ~= nil and dados.vestido == true
	local ladrilhos = {}
	local topoSel = nil
	for i, o in ipairs(cat.opcoes) do
		if provando[cat.id] == o.id then
			topoSel = math.floor((i - 1) / TILES_LINHA) * (TILE + TILE_GAP)
		end
		local b = ladrilho(grade, i, cat.id, o, provando[cat.id] == o.id, vestido and salvo[cat.id] == o.id)
		table.insert(ladrilhos, b)
		b.Activated:Connect(function()
			if not ocupado and provando[cat.id] ~= o.id then
				provando[cat.id] = o.id
				tocouPersonagem = { cat = cat.id, id = o.id }
				rolagemPersonagem = grade.CanvasPosition.Y
				if cat.id == "rosto" or cat.id == "cabelo" then
					giroPrevia = 0 -- vira de frente para mostrar
				end
				tocar("caneta", 0.25)
				renderizar()
			end
		end)
	end
	Ctl.ligarGrade(ladrilhos, TILES_LINHA)
	-- o ladrilho provado sempre à vista
	grade.CanvasPosition = Vector2.new(0, rolagemAVista(rolagemPersonagem, topoSel or rolagemPersonagem, topoSel and TILE or 0, GRADE_H, altura))

	local voltar = botaoTinta(f, "‹ Voltar", 24, 386, 104, 44, 24, function()
		tocar("folha")
		virarPara("menu")
	end)
	voltar.Name = "Voltar"
	Ctl.ampliar(voltar, 104, ALVO_MIN)
	local ir = carimbo(f, "Pegar a estrada ›", 140, 386, 176, 44, CARIMBO, 22, function()
		pegarEstrada()
	end)
	ir.Name = "PegarEstrada"
	Ctl.ampliar(ir, 176, ALVO_MIN)
end

local function vestirProvando()
	ocupado = true
	local v = table.clone(provando)
	local ok, msg = pedir("Look", v)
	ocupado = false
	if ok and dados then
		dados.visual = v
		dados.vestido = true
		tocar("carimbo")
	end
	renderizar()
	avisar(msg, ok)
end

local function voltarAvatarRoblox()
	ocupado = true
	local ok, msg = pedir("Look", "roblox")
	ocupado = false
	if ok and dados then
		dados.vestido = false
		tocar("carimbo")
	end
	renderizar()
	avisar(msg, ok)
end

local function personagemDireita(f: Frame)
	local titulo = texto(f, player.DisplayName, 24, 22, PAG_W - 48, 42, F_TITULO, 32, TINTA, { Name = "NomeJogador", TextScaled = true })
	make("UITextSizeConstraint", { MaxTextSize = 32, MinTextSize = 20 }, titulo)
	texto(f, "Toque nas opções para provar na foto.", 24, 64, PAG_W - 48, 22, F_MAO, 16, TINTA_CLARA, { Name = "Dica" })

	local legenda = "Porto Solaris, fim de tarde"
	if tocouPersonagem and tocouPersonagem.cat == "sorteio" then
		legenda = "Provando: um visual sorteado"
	elseif tocouPersonagem then
		local cat = Aparencia.porId[tocouPersonagem.cat]
		local o = Aparencia.opcao(tocouPersonagem.cat, tocouPersonagem.id)
		if cat and o then
			legenda = "Provando: " .. string.lower(cat.nome) .. " " .. string.lower(o.nome)
		end
	end
	local foto = molduraFoto(f, legenda, 92, 214)
	ui.previa = prepararBoneco(foto)
	girarFoto(ui.previa)

	local sortear = botaoTinta(f, "Sortear", 20, 312, 130, 44, 24, function()
		provando = Aparencia.sortear(sorteio)
		tocouPersonagem = { cat = "sorteio", id = "" }
		giroPrevia = 0
		tocar("caneta", 0.3)
		renderizar()
	end)
	sortear.Name = "Sortear"
	Ctl.ampliar(sortear, 130, ALVO_MIN, -(ALVO_MIN - 44) / 2 + 1) -- para cima: o carimbo Vestir fica logo embaixo
	local vestido = dados ~= nil and dados.vestido == true
	if vestido then
		local roblox = botaoTinta(f, "Avatar Roblox", 160, 312, 160, 44, 22, voltarAvatarRoblox)
		roblox.Name = "AvatarRoblox"
		Ctl.ampliar(roblox, 160, ALVO_MIN, -(ALVO_MIN - 44) / 2 + 1)
	end

	-- o carimbo: veste o que está na foto
	local status, acao
	if not dados then
		status = "Seus dados ainda estão carregando."
	elseif vestido and mesmoVisual(provando, visualSalvo()) then
		status = "É assim que você está no jogo."
		acao = carimbo(f, "Vestido ✓", 176, 358, 136, 44, VERDE, 24, nil)
	elseif vestido then
		status = "Gostou? Carimbe para vestir."
	else
		status = "Agora você usa o avatar do Roblox."
	end
	if not acao then
		acao = carimbo(f, "Vestir", 176, 358, 136, 44, CARIMBO, 26, vestirProvando)
	end
	acao.Name = "Acao"
	Ctl.ampliar(acao, 136, ALVO_MIN, (ALVO_MIN - 44) / 2 - 1) -- para baixo: Sortear e Avatar Roblox logo em cima
	texto(f, status, 24, 358, 148, 44, F_MAO, 16, TINTA_CLARA, { Name = "Status", TextXAlignment = Enum.TextXAlignment.Left })
	ui.carteira = texto(f, "Tudo aqui é de graça.", 24, 404, PAG_W - 48, 30, F_MAO, 19, TINTA, { Name = "Carteira" })
end

-- Recado curto no lugar da carteira (verde = deu certo).
local avisoAte = 0
avisar = function(msg: string, ok: boolean)
	if not ui or not ui.carteira or msg == "" then
		return
	end
	ui.carteira.Text = msg
	ui.carteira.TextColor3 = ok and VERDE or CARIMBO
	avisoAte = relogio + 2.5
end

renderizar = function()
	if not ui then
		return
	end
	Ctl.lembrarSelecao()
	limpar(ui.esq)
	limpar(ui.dir)
	ui.previa = nil
	ui.carteira = nil
	ui.aviso = nil
	ui.listaOficina = nil
	ui.gradePersonagem = nil
	if tela == "menu" then
		menuEsquerda(ui.esq)
		direitaConteudo(ui.dir, direita)
	elseif tela == "personagem" then
		provando = provando or visualSalvo()
		personagemEsquerda(ui.esq)
		personagemDireita(ui.dir)
	elseif tela == "oficina" then
		oficinaCarro = carroDaOficina().id
		oficinaEsquerda(ui.esq)
		oficinaDireita(ui.dir)
	elseif tela == "loja" then
		Loja.esquerda(ui.esq)
		Loja.direita(ui.dir)
	else
		carroEsquerda(ui.esq)
		carroDireita(ui.dir)
	end
	Ctl.prepararNavegacao()
	if not ocupado then
		Ctl.restaurarSelecao()
	end
end

-- ----- folha virando -----
-- Para uma tela adiante (menu -> carro -> oficina) a folha da direita vira para a esquerda; para trás, o contrário.
virarPara = function(destino: string)
	if not ui or ocupado or tela == destino or not ORDEM[destino] then
		return
	end
	ocupado = true
	ui.toque.Visible = true
	Ctl.lembrada = nil -- tela nova: a seleção começa no primeiro botão dela
	local avanca = ORDEM[destino] > ORDEM[tela]
	local origem = avanca and ui.dir or ui.esq -- conteúdo que sai com a folha
	local outro = avanca and ui.esq or ui.dir -- conteúdo coberto quando a folha deita do outro lado
	local folha = ui.folha
	local xDir = PAG_W + VAO
	animar(0.12, function(k)
		alfa(origem, 1 - k)
	end, function()
		-- monta a tela nova embaixo; o lado que a folha ainda vai cobrir continua mostrando o antigo
		tela = destino
		if destino == "carro" then
			previa = previa or (dados and dados.selected) or CarCatalog.list[1].id
			aba = "carros"
			corPrevia = {}
		elseif destino == "oficina" then
			escolha = nil
			rolagemOficina = 0
		elseif destino == "personagem" then
			provando = visualSalvo() -- começa pelo que está salvo
			tocouPersonagem = nil
			rolagemPersonagem = 0
			giroPrevia = 0
		elseif destino == "loja" then
			Loja.rolagem = {}
			task.spawn(Loja.vigiar)
		else
			direita = "desenho"
		end
		local guardado = {}
		for _, c in ipairs(outro:GetChildren()) do
			c.Parent = nil
			table.insert(guardado, c)
		end
		renderizar()
		local novoOutro = {}
		for _, c in ipairs(outro:GetChildren()) do
			c.Parent = nil
			table.insert(novoOutro, c)
		end
		for _, c in ipairs(guardado) do
			c.Parent = outro
		end
		folha.Visible = true
		animar(T.virar, function(k)
			local th = math.pi * suave(k)
			local largura = math.abs(math.cos(th)) * PAG_W
			local sobe = 1 + 0.05 * math.sin(th)
			local sombra = 1 - 0.28 * math.sin(th)
			folha.ImageColor3 = Color3.new(sombra, sombra * 0.97, sombra * 0.93)
			folha.Size = UDim2.fromOffset(largura, PAG_H * sobe)
			local primeiraMetade = th < math.pi / 2
			-- presa na lombada: na primeira metade do lado de onde saiu, na segunda do outro lado
			if primeiraMetade == avanca then
				folha.AnchorPoint = Vector2.new(0, 0.5)
				folha.Position = UDim2.fromOffset(xDir - VAO / 2, PAG_H / 2)
				ui.folhaLuz.Rotation = 0 -- lombada à esquerda da folha
			else
				folha.AnchorPoint = Vector2.new(1, 0.5)
				folha.Position = UDim2.fromOffset(PAG_W + VAO / 2, PAG_H / 2)
				ui.folhaLuz.Rotation = 180 -- lombada à direita
			end
		end, function()
			folha.Visible = false
			for _, c in ipairs(outro:GetChildren()) do
				c:Destroy()
			end
			for _, c in ipairs(novoOutro) do
				c.Parent = outro
			end
			alfa(outro, 0)
			alfa(origem, 1)
			animar(0.18, function(k)
				alfa(outro, k)
			end, function()
				ocupado = false
				ui.toque.Visible = false
			end)
		end)
	end)
end

-- =====================================================================================
-- Abrir, fechar e sair
-- =====================================================================================
local passo: (number) -> ()

local function ligarPasso()
	RunService:BindToRenderStep("LivroMenu", Enum.RenderPriority.Camera.Value + 1, function(dt)
		passo(dt)
	end)
end

-- Tira tudo do livro e devolve o jogo (câmera, controles, HUD).
local function fechar()
	aberto = false
	geracao += 1
	pcall(function()
		RunService:UnbindFromRenderStep("LivroMenu")
	end)
	anims = {}
	if cena then
		cena.pasta:Destroy()
		cena = nil
	end
	ContextActionService:UnbindAction("LivroVoltar")
	if ui then
		if Ctl.selecaoNossa() then
			GuiService.SelectedObject = nil
		end
		ui.gui:Destroy()
		ui.seguro:Destroy()
		ui = nil
	end
	Ctl.lembrada = nil
	devolverCamera()
	controles(true)
	esconderHUD(false)
	ocupado = false
end

-- Atrás de uma tela cheia (clarão ou preto): tira o livro e devolve a câmera e os controles.
local function trocarPeloJogo()
	if not ui then
		return
	end
	ui.livro.Visible = false
	ui.fechar.Visible = false
	ui.rachaduras.Visible = false
	-- o jogo volta: o B é do carro de novo (freio de mão) e a seleção sai do livro
	ContextActionService:UnbindAction("LivroVoltar")
	if Ctl.selecaoNossa() then
		GuiService.SelectedObject = nil
	end
	if cena then
		cena.pasta:Destroy()
		cena = nil
	end
	camModo = "jogo"
	devolverCamera()
	controles(true)
	esconderHUD(false)
end

-- Sai pelo preto: escurece, troca pelo jogo, clareia e fecha.
local function sairPeloPreto(depoisDeTrocar: (() -> ())?)
	local escuro = ui.escuro
	animar(0.3, function(k)
		escuro.BackgroundTransparency = 1 - k
	end, function()
		trocarPeloJogo()
		if depoisDeTrocar then
			depoisDeTrocar()
		end
		animar(0.4, function(k)
			escuro.BackgroundTransparency = k
		end, function()
			fechar()
		end)
	end)
end

-- Chama o carro escolhido para a rua (o servidor aceita um pedido a cada 0,4 s).
local function chamarCarro()
	local espera = math.max(0, 0.5 - (os.clock() - ultimaAcao))
	local function vai()
		ultimaAcao = os.clock()
		carAction:FireServer("Spawn")
	end
	if espera <= 0 then
		vai()
	else
		task.delay(espera, vai)
	end
end

-- Mostra as páginas 2D (depois que a câmera chegou em cima do livro aberto).
local function mostrarPaginas()
	camModo = "cima"
	encaixarLivro()
	renderizar()
	ui.livro.Visible = true
	ui.fechar.Visible = true
	alfa(ui.livro, 0)
	alfa(ui.fechar, 0)
	animar(T.paginas, function(k)
		alfa(ui.livro, k)
		alfa(ui.fechar, k)
	end, function()
		ocupado = false
		ui.toque.Visible = false
	end)
end

local function abrirCapa()
	if ocupado or not cena then
		return
	end
	ocupado = true
	ui.toque.Visible = true
	tocar("abre")
	local dica = ui.dica
	animar(0.2, function(k)
		dica.TextTransparency = k
		dica.TextStrokeTransparency = 0.35 + 0.65 * k
	end)
	cena.brilho.OutlineTransparency = 1
	camIntroCF = LivroCena.cameraIntro(relogio * 0.6)
	camModo = "abrindo"
	animar(T.capa, function(k)
		angulo = math.pi * cubica(k)
		posicionarLivro()
	end, function()
		poeira({ "esq" }, 14)
		tremor = 0.05
	end)
	animar(T.camera, function(k)
		camK = k
	end, function()
		camK = 1
		mostrarPaginas()
	end)
end

-- Começo: o livro fechado cai na mesa.
local function intro()
	cena = montarCena()
	angulo, altura = 0, 1.6
	posicionarLivro()
	camModo, camK, zoomK = "intro", 0, 0
	local escuro = ui.escuro
	animar(T.escuroSai, function(k)
		escuro.BackgroundTransparency = k
	end)
	depois(0.35, function()
		animar(T.queda, function(k)
			altura = 1.6 * (1 - LivroCena.entra(k))
			posicionarLivro()
		end, function()
			altura = 0
			posicionarLivro()
			tocar("cai")
			poeira({ "esq", "dir", "tras", "frente" }, 18)
			tremor = 0.09
			depois(0.45, function()
				ui.toque.Visible = true
				ocupado = false
				local dica = ui.dica
				animar(T.dica, function(k)
					dica.TextTransparency = 1 - k
				end)
			end)
		end)
	end)
end

-- Reabrir pelo botão DIÁRIO: tela preta rápida e o livro já aberto no menu.
local function reabrirDireto()
	cena = montarCena()
	angulo, altura = math.pi, 0
	posicionarLivro()
	camModo, camK, zoomK = "cima", 1, 0
	tela, direita = "menu", "desenho"
	local escuro = ui.escuro
	mostrarPaginas()
	animar(T.reabrir, function(k)
		escuro.BackgroundTransparency = k
	end)
end

-- ✕ (e B no menu, e Y): fecha sem jogar.
function Ctl.sairSemJogar()
	if ocupado or not ui then
		return
	end
	ocupado = true
	ui.toque.Visible = true
	ui.fechar.Visible = false -- (o ✕ fica na ScreenGui da área segura, por cima do preto)
	sairPeloPreto(nil)
end

-- B do controle: volta uma aba ou página; no menu, fecha.
function Ctl.voltarControle(_nome: string, estado: Enum.UserInputState, _obj: any): Enum.ContextActionResult
	if estado ~= Enum.UserInputState.Begin or not ui or ocupado then
		return Enum.ContextActionResult.Sink
	end
	if camModo == "intro" or (tela == "menu" and direita == "desenho") then
		Ctl.sairSemJogar()
	elseif tela == "menu" then
		mostrarDireita("desenho")
	elseif tela == "carro" and aba ~= "carros" then
		aba = "carros"
		corPrevia = {}
		renderizar()
	elseif tela == "oficina" then
		tocar("folha")
		virarPara(voltarDaOficina)
	elseif tela == "loja" then
		tocar("folha")
		virarPara(Loja.voltar)
	else
		tocar("folha")
		virarPara("menu")
	end
	return Enum.ContextActionResult.Sink
end

local function abrir(direto: boolean)
	if aberto then
		return
	end
	aberto = true
	ocupado = true
	tela, direita, zoomK, tremor = "menu", "desenho", 0, 0
	ui = criarUI()
	ui.toque.Activated:Connect(function()
		if camModo == "intro" and not ocupado then
			abrirCapa()
		end
	end)
	ui.fechar.Activated:Connect(Ctl.sairSemJogar)
	ContextActionService:BindActionAtPriority("LivroVoltar", Ctl.voltarControle, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	esconderHUD(true)
	controles(false)
	camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = LivroCena.FOV
	ligarPasso()
	if direto then
		reabrirDireto()
	else
		intro()
	end
end

-- Os cacos de vidro voam (a câmera já voltou para o jogo, atrás deles).
local function quebrarVidro()
	local vs = camera.ViewportSize
	local w, h = vs.X, vs.Y
	local lista = {}
	for i, c in ipairs(LivroCacos.cacos) do
		local img = make("ImageLabel", {
			Name = "Caco",
			Position = UDim2.fromOffset(c.x * w, c.y * h),
			Size = UDim2.fromOffset(c.w * w, c.h * h),
			BackgroundTransparency = 1,
			Image = Imagens.livro_cacos or "",
			ImageRectOffset = Vector2.new(c.ax, c.ay),
			ImageRectSize = Vector2.new(c.aw, c.ah),
			ScaleType = Enum.ScaleType.Stretch,
			ZIndex = 31,
		}, ui.cacos)
		table.insert(lista, { img = img, c = c, v = LivroCena.voo(c, i, w, h) })
	end
	animar(T.cacos, function(k)
		local t = k * T.cacos
		for _, it in ipairs(lista) do
			local x, y, rot, a = LivroCena.posCaco(it.c, it.v, w, h, t, T.cacos)
			it.img.Position = UDim2.fromOffset(x, y)
			it.img.Rotation = rot
			it.img.ImageTransparency = a
		end
	end, function()
		fechar()
	end)
end

-- "Pegar a estrada": mergulho na página, vidro rachando, clarão, cacos e o jogo.
pegarEstrada = function()
	if not ui or ocupado then
		return
	end
	ocupado = true
	ui.toque.Visible = true
	local def = CarCatalog.byId[carroNaFoto() or ""]
	if def and possui(def.id) and dados and dados.selected ~= def.id then
		local ok = pedir("Select", def.id)
		if ok then
			dados.selected = def.id
		end
	end
	local comVidro = prefere("vidro")
	animar(0.2, function(k)
		alfa(ui.fechar, 1 - k)
	end)
	animar(T.zoom, function(k)
		zoomK = k
	end, function()
		if not comVidro then
			sairPeloPreto(chamarCarro)
			return
		end
		tocar("vidro", 0.8)
		local r = ui.rachaduras
		r.Visible = true
		animar(T.rachar, function(k)
			local s = 0.25 + 0.75 * LivroCena.sai(k)
			r.Size = UDim2.fromScale(s, s)
			r.ImageTransparency = 1 - math.min(1, k * 1.6)
		end, function()
			local cl = ui.clarao
			animar(T.clarao / 2, function(k)
				cl.BackgroundTransparency = 1 - k
			end, function()
				-- tela branca: troca o livro pelo jogo e pelos cacos
				-- (o passo continua só para as animações: camModo "jogo" não mexe na câmera)
				trocarPeloJogo()
				chamarCarro()
				quebrarVidro()
				animar(T.clarao * 2, function(k)
					cl.BackgroundTransparency = k
				end)
			end)
		end)
	end)
end

-- =====================================================================================
-- Passo (cada quadro, antes de desenhar)
-- =====================================================================================
Ctl.acumFoto = 0
passo = function(dt: number)
	relogio += dt
	avancarAnims(dt)
	if not ui then
		return
	end
	-- câmera
	if camModo ~= "jogo" then
		camera = Workspace.CurrentCamera
		local cx, d = encaixarLivro()
		local cima = LivroCena.cameraDeCima(cx, 0, d)
		local cf
		if camModo == "intro" then
			cf = LivroCena.cameraIntro(relogio * 0.6)
		elseif camModo == "abrindo" then
			cf = (camIntroCF :: CFrame):Lerp(cima, suave(camK))
		else
			cf = cima
		end
		if tremor > 0 then
			cf = cf + Vector3.new(math.sin(relogio * 83) * tremor, math.sin(relogio * 61) * tremor, 0)
			tremor = math.max(0, tremor - dt * 0.6)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = LivroCena.FOV
		camera.CFrame = cf
	end
	-- o livro brilha devagar enquanto espera o toque
	if cena and camModo == "intro" and ui.toque.Visible and not ocupado then
		cena.brilho.OutlineTransparency = 0.5 + 0.35 * math.cos(relogio * 3)
		ui.dica.TextTransparency = 0.15 + 0.15 * math.cos(relogio * 3)
	end
	-- o carro gira na foto
	if ui.previa and ui.previa.cam then
		giroPrevia += dt * 0.55
		if Gfx.graficosBaixo() then
			-- Baixo: a câmera da foto anda a ~30 Hz (o ViewportFrame redesenha só quando ela muda)
			Ctl.acumFoto += dt
			if Ctl.acumFoto >= 1 / 30 - 1e-6 then
				Ctl.acumFoto = 0
				girarFoto(ui.previa)
			end
		else
			girarFoto(ui.previa)
		end
	end
	-- controle: sempre um botão do livro selecionado (depois de virar a folha, de refazer a página ou do B do Roblox)
	if Ctl.usandoControle() then
		if Ctl.selecaoNossa() then
			Ctl.lembrarSelecao()
		elseif not ocupado and (camModo == "cima" or camModo == "intro") then
			Ctl.restaurarSelecao()
		end
	elseif Ctl.selecaoNossa() then
		GuiService.SelectedObject = nil
	end
	-- a carteira volta depois de um recado
	if ui.carteira and avisoAte > 0 and relogio > avisoAte then
		avisoAte = 0
		ui.carteira.Text = "Carteira: " .. (dados and dinheiro(dados.money) or "...")
		ui.carteira.TextColor3 = TINTA
	end
end

-- =====================================================================================
-- Início
-- =====================================================================================
dataSync.OnClientEvent:Connect(function(snap)
	if type(snap) ~= "table" then
		return
	end
	dados = snap
	if aberto and ui and not ocupado and (tela == "carro" or tela == "oficina" or tela == "personagem") then
		if ui.listaOficina then
			rolagemOficina = ui.listaOficina.CanvasPosition.Y
		end
		if ui.gradePersonagem then
			rolagemPersonagem = ui.gradePersonagem.CanvasPosition.Y
		end
		renderizar()
	elseif aberto and ui and ui.carteira and avisoAte == 0 then
		ui.carteira.Text = "Carteira: " .. dinheiro(dados.money)
	end
end)

-- O dinheiro ganho dirigindo chega só no atributo "Dinheiro" (PlayerData.addMoney), sem snapshot: muda só a
-- carteira, sem refazer a página.
player:GetAttributeChangedSignal("Dinheiro"):Connect(function()
	local v = player:GetAttribute("Dinheiro")
	if type(v) ~= "number" or not dados then
		return
	end
	dados.money = v
	if aberto and ui and ui.carteira and avisoAte == 0 and (tela == "carro" or tela == "oficina" or tela == "loja") then
		ui.carteira.Text = "Carteira: " .. dinheiro(v)
	end
end)
-- o nível de gráficos em uso mudou: o carimbo "Automático (…)" das Configurações acompanha
player:GetAttributeChangedSignal("Graficos"):Connect(function()
	local b = ui and ui.dir:FindFirstChild("Opcao_graficos", true)
	if b then
		b.Text = Gfx.rotuloGraficos()
	end
end)

-- botão para reabrir o diário (fica embaixo do MENU da loja, à esquerda)
local function criarBotaoDiario()
	local g = make("ScreenGui", { Name = "DiarioBotao", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 5 }, nil)
	local b = make("TextButton", {
		Name = "Diario",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.45, -66 * FATOR_TV),
		Size = UDim2.fromOffset(110 * FATOR_TV, 48 * FATOR_TV),
		BackgroundColor3 = AZUL_CAPA,
		BackgroundTransparency = 0.1,
		Text = "DIÁRIO",
		Font = F_TITULO,
		TextSize = 22 * FATOR_TV,
		TextColor3 = DOURADO,
	}, g)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, b)
	make("UIStroke", { Color = DOURADO, Thickness = 1.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	b.Activated:Connect(function()
		if not aberto then
			abrir(true)
		end
	end)
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	return g
end

local function lerDados()
	local ok, snap = pcall(function()
		return getData:InvokeServer()
	end)
	if ok and type(snap) == "table" then
		dados = snap
	end
end

-- O manequim e os cabelos da foto do "Seu Personagem" chegam do servidor aos poucos: a foto se atualiza sozinha.
local function vigiarPersonagem()
	local pasta = pastaPersonagem()
	if not pasta then
		return
	end
	pasta.ChildAdded:Connect(function(c)
		if c.Name == "Manequim" and aberto and ui and tela == "personagem" and not ocupado then
			renderizar()
		end
	end)
	local cabelos = pasta:FindFirstChild("Cabelos")
	if cabelos then
		cabelos.ChildAdded:Connect(function()
			if aberto and ui and tela == "personagem" and ui.previa and ui.previa.modelo and provando then
				Vestir.cabelo(ui.previa.modelo, cabeloDe(provando.cabelo))
			end
		end)
	end
end

criarBotaoDiario()
-- Y do controle abre e fecha o diário. Prioridade normal: dirigindo, o Y do DriveHUD (VIRAR, prioridade alta) vence.
-- O Select (View) fica com o Roblox (liga e desliga a navegação da interface).
ContextActionService:BindAction("LivroAlternar", function(_nome, estado, _obj)
	if estado ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if aberto then
		Ctl.sairSemJogar()
		return Enum.ContextActionResult.Sink
	end
	-- outra tela usando o controle (a loja, o menu do Roblox): não abre por cima
	if GuiService.SelectedObject ~= nil or GuiService.MenuIsOpen then
		return Enum.ContextActionResult.Pass
	end
	abrir(true)
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.ButtonY)
vigiarPersonagem()
lerDados()
if not dados then
	-- os dados ainda estão carregando: espera um pouco no preto (para respeitar "abrir o diário ao entrar")
	local preto = make("ScreenGui", { Name = "LivroEspera", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 60 }, nil)
	make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, preto)
	preto.Parent = player:WaitForChild("PlayerGui")
	local inicio = os.clock()
	while not dados and os.clock() - inicio < 3 do
		task.wait(0.5)
		if not dados then
			lerDados()
		end
	end
	preto:Destroy()
end

-- as outras telas podem ser criadas depois deste script: escondidas enquanto o livro estiver aberto
player:WaitForChild("PlayerGui").ChildAdded:Connect(function(c)
	if aberto and table.find(OUTRAS_GUIS, c.Name) and c:IsA("ScreenGui") then
		c.Enabled = false
	end
end)

if dados and not prefere("livro") then
	esconderHUD(false)
else
	abrir(false)
end

-- Ganchos só para os testes (tests/test_livro.lua marca o script com o atributo "Teste").
if script:GetAttribute("Teste") == true then
	shared.LivroTeste = {
		estado = function()
			return { aberto = aberto, ocupado = ocupado, tela = tela, direita = direita, camModo = camModo, camK = camK, zoomK = zoomK, angulo = angulo, altura = altura, previa = previa, aba = aba, dados = dados, ui = ui, cena = cena, oficinaCarro = oficinaCarro, categoria = categoria, escolha = escolha, voltarDaOficina = voltarDaOficina, voltarDaLoja = Loja.voltar, catPersonagem = catPersonagem, provando = provando }
		end,
		passo = function(dt: number)
			if aberto then
				passo(dt)
			end
		end,
		abrir = abrir,
		loja = Loja,
	}
end
