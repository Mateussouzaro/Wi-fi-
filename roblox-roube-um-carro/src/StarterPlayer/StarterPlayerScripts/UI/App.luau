-- Núcleo do cliente (etapa E, Story: ROUBE-E): estado vindo do servidor, chamadas aos remotos, gerenciador de painéis,
-- escala responsiva e sons. Cada tela é um módulo com criar(ctx); o ctx é a única dependência (testável no mock).
-- O cliente só PEDE (Shared/Remotes); nada aqui muda dado de jogo.
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local App = {}

local MODULOS = { "Notificacoes", "HUD", "Inventario", "Veiculos", "Raridades", "UpgradesUI", "Ranking", "Configuracoes",
	"RouboUI", "Etiquetas", "Chegada", "PortaSecreta", "MenuPrincipal" }
-- G4b (Story: ROUBE-V2-G3): barracas da praça e álbum, antes do MenuPrincipal (o álbum põe o botão 📖 no HUD)
for _, n in ipairs({ "BarracasUI", "Colecao" }) do table.insert(MODULOS, #MODULOS, n) end
--- G2/G4a (Story: ROUBE-V2-G2): o loop da v2 (opcionais: só sobem se o módulo estiver na pasta UI).
local MODULOS_V2 = { "Poses", "Medidor", "Revelacao", "Carga", "Ameacas", "Voo" } -- v3: Voo (ROUBE-V3-VOO)
-- ROUBE-BONITO-FX: Efeitos primeiro (os outros o usam por ctx.modulos.Efeitos), Juice por último (liga nos sinais).
table.insert(MODULOS_V2, 1, "Efeitos")
table.insert(MODULOS_V2, "Juice")


function App.iniciar(o)
	local UI = o.pastaUI
	local Sh = RS:WaitForChild("Shared")
	local ctx = {
		remotos = o.remotos, jogador = o.jogador, UI = UI,
		Tema = require(UI.Tema), Textos = require(Sh.Textos), Config = require(Sh.Config), Economia = require(Sh.Economia),
		CarCatalog = require(Sh.CarCatalog), Formato = require(Sh.Formato), Graficos = require(Sh.Graficos), Ids = require(Sh.Ids),
		dados = { dinheiro = 0, rendaPorSeg = 0, cofre = 0, nivel = 1, xp = 0, xpProx = 100, carros = {}, tetoVagas = 6,
			upgrades = { vagas = 6, expansao = 0, portao = 0, bonusRenda = 0, iluminacao = 0, decoracao = {} } },
		prefs = { graficos = "auto", musica = 0.6, sons = 1, escala = 1 }, -- volumes e escala ficam no cliente
		evento = nil, painel = nil, paineis = {}, modulos = {},
	}
	local Tema, Textos = ctx.Tema, ctx.Textos
	Tema.lerMovimento()
	local pg = o.jogador:WaitForChild("PlayerGui")

	function ctx.t(chave, ...)
		local ok, s = pcall(Textos.f, chave, ...)
		return ok and s or chave
	end
	function ctx.agora() return workspace:GetServerTimeNow() end

	-- --------------------------------------------------------- telas (ScreenGui por camada)
	function ctx.tela(nome: string, ordem: number)
		local g = Tema.novo("ScreenGui", { Name = nome, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = ordem,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }, pg)
		return g
	end

	-- --------------------------------------------------------- ouvintes
	local ouvintes, porEvento = {}, {}
	function ctx.aoMudar(fn) table.insert(ouvintes, fn) end
	function ctx.mudou(o2) for _, fn in ipairs(ouvintes) do fn(o2) end end
	function ctx.on(nome: string, fn)
		porEvento[nome] = porEvento[nome] or {}
		table.insert(porEvento[nome], fn)
	end

	-- --------------------------------------------------------- remotos
	--- Chama uma RemoteFunction sem travar a interface. cb(ok, dado) opcional; recusa vira aviso de erro.
	function ctx.chamar(nome: string, args, cb)
		task.spawn(function()
			local rf = ctx.remotos[nome]
			local okp, ok, dado = pcall(function() return rf:InvokeServer(table.unpack(args or {})) end)
			if not okp then ok, dado = false, "invalido" end
			if not ok and dado ~= nil then ctx.erro(dado) end
			if cb then cb(ok, dado) end
		end)
	end
	function ctx.pedir(nome: string, ...) ctx.remotos[nome]:FireServer(...) end
	function ctx.erro(motivo: string) ctx.notificar(ctx.t(motivo), "erro") ctx.som("erro") end
	function ctx.notificar(texto: string, tipo: string?) if ctx.modulos.Notificacoes then ctx.modulos.Notificacoes.mostrar(texto, tipo) end end

	-- --------------------------------------------------------- sons (Ids.sons; id 0 = silêncio, nunca id quebrado)
	local sons = {}
	function ctx.som(nome: string)
		local id = ctx.Ids.sons[nome]
		local src = (type(id) == "number" and id > 0) and ("rbxassetid://" .. id) or nil
		if not src or ctx.prefs.sons <= 0 then return end
		local s = sons[nome]
		if not s then
			s = Tema.novo("Sound", { Name = "UI_" .. nome, SoundId = src }, SoundService)
			sons[nome] = s
		end
		s.Volume = 0.6 * ctx.prefs.sons
		s:Play()
	end
	Tema.aoClique = function() ctx.som("clique") end
	--- Música de fundo (Ids.sons.musica, em loop): SoundService > Folder "Musica" (Configuracoes ajusta o volume).
	function ctx.musica()
		local id = ctx.Ids.sons.musica
		if type(id) ~= "number" or id <= 0 then return nil end
		local pasta = SoundService:FindFirstChild("Musica") or Tema.novo("Folder", { Name = "Musica" }, SoundService)
		local s = pasta:FindFirstChild("Fundo") or Tema.novo("Sound", { Name = "Fundo", SoundId = "rbxassetid://" .. id, Looped = true }, pasta)
		s.Volume = 0.5 * ctx.prefs.musica
		if not s.Playing then pcall(function() s:Play() end) end
		return s
	end
	ctx.musica()

	-- --------------------------------------------------------- escala e painéis
	local cam = workspace.CurrentCamera
	function ctx.viewport()
		local v = cam and cam.ViewportSize
		if not v or v.X < 10 then return 1280, 720 end
		return v.X, v.Y
	end
	--- Escala da interface: base da tela × preferência, limitada para caber (HUD).
	function ctx.escala(): number
		local w, h = ctx.viewport()
		return math.min(Tema.escalaBase(w, h) * ctx.prefs.escala, math.max(0.8, math.min(w / 600, h / 340)))
	end
	local redims = {}
	function ctx.aoRedimensionar(fn) table.insert(redims, fn) fn() end
	function ctx.redimensionar() for _, fn in ipairs(redims) do fn() end end
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() ctx.redimensionar() end) end

	--- Raiz em pixels de projeto (640 × 360 no celular): Frame de tamanho 1/s com UIScale s.
	function ctx.raiz(tela)
		local r = Tema.novo("Frame", { Name = "Raiz", BackgroundTransparency = 1 }, tela)
		local sc = Tema.novo("UIScale", { Name = "Escala" }, r)
		ctx.aoRedimensionar(function()
			local s = ctx.escala()
			sc.Scale = s
			r.Size = UDim2.fromScale(1 / s, 1 / s)
		end)
		return r
	end

	local telaPaineis = ctx.tela("RoubePaineis", 5)
	ctx.telaPaineis = telaPaineis

	--- Registra um painel { frame, w, h, aoAbrir? }. O frame recebe UIScale e é centrado abaixo da faixa do dinheiro.
	function ctx.registrarPainel(nome: string, p)
		p.escala = Tema.novo("UIScale", { Name = "Escala" }, p.frame)
		p.frame.Visible = false
		ctx.paineis[nome] = p
		ctx.aoRedimensionar(function()
			local w, h = ctx.viewport()
			local topo = Tema.TOPO * ctx.escala()
			local livre = h - topo - 8
			local s = math.min(ctx.escala(), (w - 16) / p.w, livre / (p.h + 20))
			p.escala.Scale = s
			p.frame.Position = UDim2.new(0.5, 0, 0, topo + livre / 2 + 6 * s)
		end)
	end
	function ctx.abrir(nome: string)
		local p = ctx.paineis[nome]
		if not p then return end
		if ctx.painel and ctx.painel ~= nome then ctx.paineis[ctx.painel].frame.Visible = false end
		ctx.painel = nome
		if p.aoAbrir then p.aoAbrir() end
		p.frame.Visible = true
		local s = p.escala.Scale
		p.escala.Scale = s * 0.92
		Tema.animar(p.escala, 0.14, { Scale = s })
		if UserInputService.GamepadEnabled then
			local b = p.frame:FindFirstChild("Fechar", true)
			pcall(function() GuiService.SelectedObject = b end)
		end
		ctx.mudou("painel")
	end
	function ctx.fechar()
		if ctx.painel then ctx.paineis[ctx.painel].frame.Visible = false end
		ctx.painel = nil
		pcall(function() GuiService.SelectedObject = nil end)
		ctx.mudou("painel")
	end
	function ctx.alternar(nome: string) if ctx.painel == nome then ctx.fechar() else ctx.abrir(nome) end end

	--- Moldura padrão de painel: fundo neon, faixa-título, bandeira, botão fechar. Devolve frame e corpo.
	function ctx.moldura(nome: string, titulo: string, cor, w: number, h: number)
		local f = Tema.novo("Frame", { Name = "Painel_" .. nome, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(w, h) }, telaPaineis)
		local sombra = Tema.novo("Frame", { Name = "Sombra", BackgroundColor3 = Tema.COR.escuro, BackgroundTransparency = 0.45, BorderSizePixel = 0,
			Position = UDim2.fromOffset(5, 6), Size = UDim2.fromScale(1, 1) }, f)
		Tema.canto(sombra, 14)
		local fundo = Tema.fundo(Tema.novo("Frame", { Name = "Fundo", Size = UDim2.fromScale(1, 1) }, f))
		Tema.xadrez(fundo, { nome = "Bandeira", cols = 8, linhas = 3, cel = 6, pos = UDim2.new(1, -112, 0, 7), fade = -1 })
		Tema.novo("Frame", { Name = "LinhaNeon", BackgroundColor3 = cor, BorderSizePixel = 0, Position = UDim2.new(0, 14, 0, 30),
			Size = UDim2.new(1, -28, 0, 2), BackgroundTransparency = 0.2 }, fundo)
		Tema.fita(f, { nome = "Titulo", texto = titulo, cor = cor, w = math.min(300, w * 0.55), h = 34, pos = UDim2.fromOffset(-6, -16), tamTexto = 19, z = 2 })
		Tema.botao(f, { nome = "Fechar", texto = "✕", cor = Tema.COR.vermelho, size = UDim2.fromOffset(Tema.TOQUE, Tema.TOQUE),
			pos = UDim2.new(1, 8, 0, -16), ancora = Vector2.new(1, 0), tamTexto = 20, z = 3, aoClicar = function() ctx.fechar() end })
		local corpo = Tema.novo("Frame", { Name = "Corpo", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 40),
			Size = UDim2.new(1, -28, 1, -50) }, f)
		return f, corpo
	end

	--- Lista rolável vertical; devolve o ScrollingFrame e atualizar() (recalcula o CanvasSize).
	function ctx.lista(pai, p)
		local sf = Tema.novo("ScrollingFrame", { Name = p.nome or "Lista", BackgroundTransparency = 1, BorderSizePixel = 0, Size = p.size,
			Position = p.pos or UDim2.new(), ScrollBarThickness = 6, ScrollBarImageColor3 = Tema.COR.neon, CanvasSize = UDim2.new(),
			ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = true }, pai)
		local lay
		if p.celula then
			lay = Tema.novo("UIGridLayout", { CellSize = p.celula, CellPadding = UDim2.fromOffset(p.gap or 8, p.gap or 8),
				SortOrder = Enum.SortOrder.LayoutOrder }, sf)
		else
			lay = Tema.novo("UIListLayout", { Padding = UDim.new(0, p.gap or 6), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
		end
		local function atualizar(n: number)
			local alt
			if p.celula then
				local por = math.max(1, math.floor((p.largura + (p.gap or 8)) / (p.celula.X.Offset + (p.gap or 8))))
				alt = math.ceil(n / por) * (p.celula.Y.Offset + (p.gap or 8))
			else
				alt = n * (p.altItem + (p.gap or 6))
			end
			sf.CanvasSize = UDim2.fromOffset(0, alt + 4)
		end
		return sf, atualizar, lay
	end

	--- Relógio da interface: fn(dt) até 10 vezes por segundo (contagens, barras). Nunca bloqueia.
	local relogio, acum = {}, 0
	function ctx.aCada(fn) table.insert(relogio, fn) end
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acum += dt
		if acum < 0.1 then return end
		local passo = acum
		acum = 0
		for _, fn in ipairs(relogio) do fn(passo) end
	end)

	-- --------------------------------------------------------- módulos
	for _, n in ipairs(MODULOS) do
		local m = require(UI[n])
		ctx.modulos[n] = m
		m.criar(ctx)
	end
	for _, n in ipairs(MODULOS_V2) do
		local mod = UI:FindFirstChild(n)
		if mod then
			local m = require(mod)
			ctx.modulos[n] = m
			m.criar(ctx)
		end
	end

	-- --------------------------------------------------------- eventos do servidor
	local function ligar(nome, fn) ctx.remotos[nome].OnClientEvent:Connect(fn) end
	ligar("Estado", function(e)
		if type(e) ~= "table" then return end
		for k, v in pairs(e) do ctx.dados[k] = v end
		ctx.mudou("estado")
	end)
	ligar("Aviso", function(a)
		if type(a) ~= "table" then return end
		local ok, s = pcall(Textos.f, a.chave, table.unpack(a.args or {}))
		ctx.notificar(ok and s or Textos.f(a.chave), a.tipo)
		if a.tipo == "erro" then ctx.som("erro") elseif a.chave == "compra_ok" then ctx.som("compra") end
	end)
	ligar("Evento", function(ev)
		local antes = ctx.evento and ctx.evento.id
		ctx.evento = ev
		if type(ev) == "table" and ev.id and ev.id ~= antes then ctx.som("evento") end
		ctx.mudou("evento")
	end)
	ligar("Coleta", function(c)
		if type(c) == "table" and (c.valor or 0) > 0 then
			ctx.notificar(ctx.t("coleta", ctx.Formato.dinheiro(c.valor)), "dinheiro")
			ctx.som("moedas")
		end
	end)
	ligar("Conquista", function(c)
		if type(c) == "table" then ctx.notificar(ctx.t("conquista", Textos.CONQUISTAS[c.id] or c.id), "sucesso") ctx.som("uau") end
	end)
	ligar("Revelacao", function(r)
		local rar = type(r) == "table" and ctx.Config.RARIDADES[r.raridade]
		if rar then ctx.notificar(ctx.t("revelacao", ctx.Formato.maiusculas(rar.nome)), "raro") ctx.som("uau") end
	end)
	for _, nome in ipairs({ "RouboAlerta", "RouboProgresso", "Venda" }) do
		ligar(nome, function(p) for _, fn in ipairs(porEvento[nome] or {}) do fn(p) end end)
	end
	for _, nome in ipairs({ "Chave", "Entrega", "Pego" }) do -- v2 (G2): ctx.on(nome, fn) nos módulos do loop
		if ctx.remotos[nome] then ligar(nome, function(p) for _, fn in ipairs(porEvento[nome] or {}) do fn(p) end end) end
	end

	-- estado inicial
	ctx.chamar("PedirEstado", {}, function(ok, e)
		if ok and type(e) == "table" then
			for k, v in pairs(e) do ctx.dados[k] = v end
			ctx.mudou("estado")
		end
	end)
	ctx.mudou("inicio")
	return ctx
end

return App
