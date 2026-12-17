-- NOITE SEM NATAL: toda a interface (Story: NOITE-FATIA). Tema natalino escuro (vermelho/verde/branco, moldura de geada
-- rachada): menu (Jogar, Configurações, Créditos), saguão (votação Começar), HUD (objetivo, chaves, fôlego, bateria,
-- colegas, vinheta de perigo), botões de toque, caído/reanimar, prenda a respiração, página do diário, fim do capítulo.
-- Só desenha e chama callbacks; quem fala com o servidor é o Cliente.client.
local I = {}
local RS = game:GetService("ReplicatedStorage")
local Textos = require(RS.Shared.Textos)

I.COR = {
	fundo = Color3.fromRGB(9, 11, 18), painel = Color3.fromRGB(16, 20, 30), vermelho = Color3.fromRGB(176, 30, 40),
	verde = Color3.fromRGB(26, 96, 62), branco = Color3.fromRGB(240, 244, 250), geada = Color3.fromRGB(190, 220, 255),
	ouro = Color3.fromRGB(236, 196, 110), cinza = Color3.fromRGB(120, 128, 140), papel = Color3.fromRGB(226, 214, 184),
}
local C = I.COR
local F = { titulo = Enum.Font.Creepster, forte = Enum.Font.GothamBold, texto = Enum.Font.Gotham, mao = Enum.Font.IndieFlower }

local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do o[k] = v end
	if pai then o.Parent = pai end
	return o
end
I.novo = novo
local function canto(o, r) novo("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o) end

--- painel com moldura de geada (contorno azul-gelo + rachaduras nos cantos)
local function painel(pai, nome, tam, pos, ancora)
	local p = novo("Frame", { Name = nome, Size = tam, Position = pos, AnchorPoint = ancora or Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.painel, BackgroundTransparency = 0.12, BorderSizePixel = 0 }, pai)
	canto(p, 12)
	local s = novo("UIStroke", { Color = C.geada, Thickness = 2, Transparency = 0.25 }, p)
	novo("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.branco), ColorSequenceKeypoint.new(0.5, C.geada), ColorSequenceKeypoint.new(1, C.branco) }), Rotation = 35 }, s)
	for i, c in ipairs({ { 0, 0, 35 }, { 1, 0, -35 }, { 0, 1, -35 }, { 1, 1, 35 } }) do
		for k = 0, 1 do
			novo("Frame", { Name = "Rachadura", Size = UDim2.fromOffset(18 - k * 7, 2), Position = UDim2.new(c[1], (c[1] == 0 and 6 or -22) + k * 5, c[2], (c[2] == 0 and 8 or -10) + k * 6),
				Rotation = c[3] + k * 30 * (i % 2 == 0 and -1 or 1), BackgroundColor3 = C.geada, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, p)
		end
	end
	return p
end
I.painel = painel

local function texto(pai, nome, txt, tam, pos, fonte, cor, alinh)
	return novo("TextLabel", { Name = nome, Text = txt, Size = tam, Position = pos or UDim2.new(), BackgroundTransparency = 1, Font = fonte or F.texto,
		TextColor3 = cor or C.branco, TextScaled = true, TextWrapped = true, TextXAlignment = alinh or Enum.TextXAlignment.Center }, pai)
end

local function botao(pai, nome, txt, tam, pos, cor, cb)
	local b = novo("TextButton", { Name = nome, Text = txt, Size = tam, Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = cor or C.vermelho,
		Font = F.forte, TextColor3 = C.branco, TextScaled = true, AutoButtonColor = true, BorderSizePixel = 0 }, pai)
	canto(b, 10)
	novo("UIStroke", { Color = C.branco, Thickness = 1.5, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	novo("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	if cb then b.Activated:Connect(cb) end
	return b
end
I.botao = botao

local function barra(pai, nome, tam, pos, cor, rotulo)
	local f = novo("Frame", { Name = nome, Size = tam, Position = pos, BackgroundColor3 = Color3.fromRGB(30, 34, 44), BorderSizePixel = 0 }, pai)
	canto(f, 6)
	local enc = novo("Frame", { Name = "Cheio", Size = UDim2.fromScale(1, 1), BackgroundColor3 = cor, BorderSizePixel = 0 }, f)
	canto(enc, 6)
	texto(f, "Rotulo", rotulo or "", UDim2.fromScale(1, 1), nil, F.forte, C.branco)
	return f, enc
end

--- opts: callbacks { jogar, votar(bool), lanterna, correr(bool), interagir, sair, segurar(bool), fecharDiario, config(k, v), espiar(bool),
---   sairSala, voltar }  (NOITE-LOBBY: Sair do ônibus; Voltar ao lobby no fim da partida reservada)
function I.criar(PG, opts)
	opts = opts or {}
	local ui = { config = { volume = 0.8, musica = 0.6, graficos = "medio", sensibilidade = 1.0, medo = "normal", reduzir = "nao", balanco = "baixo" }, telaAtual = nil, movel = false }
	local gui = novo("ScreenGui", { Name = "NoiteUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 }, PG)
	ui.gui = gui
	local raiz = novo("Frame", { Name = "Raiz", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	ui.raiz = raiz
	novo("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, raiz)
	local function cb(nome, ...) local f = opts[nome] if f then f(...) end end

	-- NOITE-MEDO: camada do pavor (atrás da interface): vinheta escura, grão de filme, geada nas bordas, clarão do susto
	local pav = novo("ScreenGui", { Name = "PavorUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4 }, PG)
	local function img(nome, id, z)
		return novo("ImageLabel", { Name = nome, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = z,
			Image = (id or 0) ~= 0 and string.format("rbxassetid://%.0f", id) or "", ScaleType = Enum.ScaleType.Stretch }, pav)
	end
	local Ids = require(RS.Shared.Ids)
	ui.pavorGui = pav
	img("Vinheta", Ids.imagens.vinheta_escura, 1)
	local grao = img("Grao", Ids.imagens.grao, 2)
	grao.ScaleType, grao.TileSize = Enum.ScaleType.Tile, UDim2.fromOffset(256, 256)
	img("Geada", Ids.imagens.geada, 3)
	novo("Frame", { Name = "Clarao", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4 }, pav)
	--- estado = { escuro 0..1, grao 0..1, geada 0..1, clarao 0..1, cor (Color3 do clarão) }
	function ui.pavor(estado) I.pavor(pav, estado) end

	-- vinheta de perigo (bordas vermelho-escuras)
	local vin = novo("Frame", { Name = "Vinheta", Size = UDim2.new(1, 24, 1, 16), Position = UDim2.fromOffset(-12, -8), BackgroundTransparency = 1, ZIndex = 0 }, raiz)
	ui.vinheta = {}
	for _, l in ipairs({ { "Cima", UDim2.new(1, 0, 0.35, 0), UDim2.new(), 90 }, { "Baixo", UDim2.new(1, 0, 0.35, 0), UDim2.fromScale(0, 0.65), -90 },
		{ "Esq", UDim2.new(0.3, 0, 1, 0), UDim2.new(), 0 }, { "Dir", UDim2.new(0.3, 0, 1, 0), UDim2.fromScale(0.7, 0), 180 } }) do
		local f = novo("Frame", { Name = l[1], Size = l[2], Position = l[3], BackgroundColor3 = Color3.fromRGB(90, 0, 8), BorderSizePixel = 0, BackgroundTransparency = 1 }, vin)
		novo("UIGradient", { Rotation = l[4], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, f)
		table.insert(ui.vinheta, f)
	end
	function ui.perigo(x)
		x = math.clamp(x or 0, 0, 1)
		for _, f in ipairs(ui.vinheta) do f.BackgroundTransparency = 1 - 0.85 * x end
	end

	-- MENU
	local menu = novo("Frame", { Name = "Menu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.fundo, BackgroundTransparency = 0.35 }, raiz)
	novo("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) }) }, menu)
	texto(menu, "Titulo", Textos.TITULO, UDim2.fromScale(0.8, 0.22), UDim2.fromScale(0.1, 0.08), F.titulo, C.vermelho)
	texto(menu, "Capitulo", Textos.CAPITULO .. "  ·  " .. Textos.REGIAO, UDim2.fromScale(0.6, 0.07), UDim2.fromScale(0.2, 0.3), F.forte, C.geada)
	local col = novo("Frame", { Name = "Botoes", Size = UDim2.fromScale(0.34, 0.42), Position = UDim2.fromScale(0.5, 0.66), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, menu)
	novo("UISizeConstraint", { MaxSize = Vector2.new(420, 300), MinSize = Vector2.new(200, 150) }, col)
	ui.bJogar = botao(col, "Jogar", "JOGAR", UDim2.fromScale(1, 0.3), UDim2.fromScale(0.5, 0.15), C.vermelho, function() cb("jogar") end)
	ui.bConfig = botao(col, "Configuracoes", "CONFIGURAÇÕES", UDim2.fromScale(1, 0.26), UDim2.fromScale(0.5, 0.52), C.verde, function() ui.tela("config") end)
	ui.bCreditos = botao(col, "Creditos", "CRÉDITOS", UDim2.fromScale(1, 0.26), UDim2.fromScale(0.5, 0.86), C.verde, function() ui.tela("creditos") end)
	ui.menu = menu

	-- CONFIGURAÇÕES
	local cfg = painel(raiz, "Configuracoes", UDim2.fromScale(0.62, 0.84), UDim2.fromScale(0.5, 0.5))
	novo("UISizeConstraint", { MaxSize = Vector2.new(620, 520) }, cfg)
	texto(cfg, "Titulo", "CONFIGURAÇÕES", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.05, 0.03), F.forte, C.ouro)
	ui.ajustes = {}
	local function linhaAjuste(i, chave, nome, passo, min, max, fmt, ordem)
		local y = 0.14 + (i - 1) * 0.1
		texto(cfg, "Nome_" .. chave, nome, UDim2.fromScale(0.36, 0.1), UDim2.fromScale(0.05, y), F.forte, C.branco, Enum.TextXAlignment.Left)
		local valor = texto(cfg, "Valor_" .. chave, "", UDim2.fromScale(0.2, 0.1), UDim2.fromScale(0.58, y), F.forte, C.geada)
		local function mostrar()
			local v = ui.config[chave]
			valor.Text = fmt(v)
		end
		local function mudar(d)
			if passo then
				ui.config[chave] = math.clamp(math.floor((ui.config[chave] + d * passo) * 100 + 0.5) / 100, min, max)
			else
				local o = ordem or { "baixo", "medio", "alto" }
				local k = table.find(o, ui.config[chave]) or 1
				ui.config[chave] = o[(k - 1 + d) % #o + 1]
			end
			mostrar()
			cb("config", chave, ui.config[chave])
		end
		ui.ajustes[chave] = { menos = botao(cfg, "Menos_" .. chave, "−", UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.52, y + 0.05), C.verde, function() mudar(-1) end),
			mais = botao(cfg, "Mais_" .. chave, "+", UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.86, y + 0.05), C.verde, function() mudar(1) end), mostrar = mostrar }
		mostrar()
	end
	local pct = function(v) return math.floor(v * 100 + 0.5) .. "%" end
	linhaAjuste(1, "volume", "Volume", 0.1, 0, 1, pct)
	linhaAjuste(2, "musica", "Música", 0.1, 0, 1, pct)
	linhaAjuste(3, "graficos", "Gráficos", nil, nil, nil, function(v) return ({ baixo = "Baixo", medio = "Médio", alto = "Alto" })[v] end)
	linhaAjuste(4, "sensibilidade", "Sensibilidade", 0.1, 0.2, 2, function(v) return string.format("%.1fx", v) end)
	-- NOITE-MEDO: intensidade do medo e acessibilidade (sem sustos nem flashes)
	linhaAjuste(5, "medo", "Intensidade do medo", nil, nil, nil, function(v) return v == "alta" and "Alta" or "Normal" end, { "normal", "alta" })
	linhaAjuste(6, "reduzir", "Reduzir sustos", nil, nil, nil, function(v) return v == "sim" and "Sim" or "Não" end, { "nao", "sim" })
	-- NOITE-CAMERA: balanço da cabeça andando (Baixo por padrão; Desligado = câmera parada)
	linhaAjuste(7, "balanco", "Balanço da câmera", nil, nil, nil, function(v) return ({ normal = "Normal", baixo = "Baixo", desligado = "Desligado" })[v] end,
		{ "desligado", "baixo", "normal" })
	ui.bVoltarCfg = botao(cfg, "Voltar", "VOLTAR", UDim2.fromScale(0.4, 0.1), UDim2.fromScale(0.5, 0.92), C.vermelho, function() ui.tela(ui.voltarPara or "menu") end)
	ui.cfg = cfg

	-- CRÉDITOS
	local cred = painel(raiz, "Creditos", UDim2.fromScale(0.62, 0.84), UDim2.fromScale(0.5, 0.5))
	novo("UISizeConstraint", { MaxSize = Vector2.new(620, 520) }, cred)
	texto(cred, "Titulo", "CRÉDITOS", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.05, 0.03), F.forte, C.ouro)
	texto(cred, "Lista", table.concat(Textos.CREDITOS, "\n"), UDim2.fromScale(0.86, 0.6), UDim2.fromScale(0.07, 0.19), F.texto, C.branco)
	ui.bVoltarCred = botao(cred, "Voltar", "VOLTAR", UDim2.fromScale(0.4, 0.12), UDim2.fromScale(0.5, 0.88), C.vermelho, function() ui.tela("menu") end)
	ui.cred = cred

	-- SAGUÃO
	local sag = painel(raiz, "Saguao", UDim2.fromScale(0.42, 0.5), UDim2.fromScale(0.5, 0.02), Vector2.new(0.5, 0))
	novo("UISizeConstraint", { MaxSize = Vector2.new(460, 300) }, sag)
	texto(sag, "Titulo", "VILA DO NATAL  ·  SAGUÃO", UDim2.fromScale(0.9, 0.14), UDim2.fromScale(0.05, 0.04), F.forte, C.ouro)
	ui.sagLista = texto(sag, "Jogadores", "", UDim2.fromScale(0.9, 0.34), UDim2.fromScale(0.05, 0.2), F.texto, C.branco)
	ui.sagStatus = texto(sag, "Status", Textos.DICAS.saguao, UDim2.fromScale(0.9, 0.14), UDim2.fromScale(0.05, 0.55), F.texto, C.geada)
	ui.bComecar = botao(sag, "Comecar", "COMEÇAR", UDim2.fromScale(0.6, 0.2), UDim2.fromScale(0.5, 0.84), C.vermelho, function()
		ui.meuVoto = not ui.meuVoto
		cb("votar", ui.meuVoto)
	end)
	ui.bCfgSag = botao(sag, "Opcoes", "⚙", UDim2.fromScale(0.14, 0.2), UDim2.fromScale(0.9, 0.84), C.verde, function() ui.voltarPara = "saguao" ui.tela("config") end)
	ui.sag = sag

	-- HUD
	local hud = novo("Frame", { Name = "HUD", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, raiz)
	local obj = painel(hud, "Objetivo", UDim2.fromScale(0.36, 0.16), UDim2.fromScale(0, 0), Vector2.new(0, 0))
	novo("UISizeConstraint", { MaxSize = Vector2.new(420, 110), MinSize = Vector2.new(220, 60) }, obj)
	texto(obj, "Rotulo", "OBJETIVO", UDim2.fromScale(0.5, 0.26), UDim2.fromScale(0.05, 0.06), F.forte, C.ouro, Enum.TextXAlignment.Left)
	ui.objTexto = texto(obj, "Texto", "", UDim2.fromScale(0.9, 0.42), UDim2.fromScale(0.05, 0.34), F.texto, C.branco, Enum.TextXAlignment.Left)
	ui.chaves = texto(obj, "Chaves", "", UDim2.fromScale(0.4, 0.24), UDim2.fromScale(0.55, 0.06), F.forte, C.ouro, Enum.TextXAlignment.Right)
	local st = novo("Frame", { Name = "Status", Size = UDim2.fromScale(0.26, 0.13), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 1 }, hud)
	novo("UISizeConstraint", { MaxSize = Vector2.new(300, 70), MinSize = Vector2.new(160, 40) }, st)
	ui.fFolego, ui.folego = barra(st, "Folego", UDim2.fromScale(1, 0.42), UDim2.fromScale(0, 0), C.verde, "FÔLEGO")
	ui.fBateria, ui.bateria = barra(st, "Bateria", UDim2.fromScale(1, 0.42), UDim2.fromScale(0, 0.56), C.ouro, "LANTERNA")
	local eq = painel(hud, "Equipe", UDim2.fromScale(0.2, 0.24), UDim2.fromScale(1, 0), Vector2.new(1, 0))
	novo("UISizeConstraint", { MaxSize = Vector2.new(240, 150), MinSize = Vector2.new(130, 70) }, eq)
	ui.equipe = texto(eq, "Lista", "", UDim2.fromScale(0.9, 0.86), UDim2.fromScale(0.05, 0.07), F.texto, C.branco, Enum.TextXAlignment.Left)
	ui.equipe.RichText = true
	ui.dicaPC = texto(hud, "DicaPC", "F lanterna  ·  Shift correr  ·  E interagir", UDim2.fromScale(0.4, 0.04), UDim2.fromScale(0.3, 0.955), F.texto, C.cinza)
	-- botões de toque (canto inferior direito, longe do pulo do Roblox)
	local mov = novo("Frame", { Name = "Toque", Size = UDim2.fromScale(0.3, 0.42), Position = UDim2.new(1, 0, 1, -96), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, Visible = false }, hud)
	novo("UISizeConstraint", { MaxSize = Vector2.new(260, 190) }, mov)
	ui.bLanterna = botao(mov, "Lanterna", "LUZ", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.25, 0.25), C.ouro, function() cb("lanterna") end)
	ui.bInteragir = botao(mov, "Interagir", "USAR", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.75, 0.25), C.verde, function() cb("interagir") end)
	ui.bCorrer = botao(mov, "Correr", "CORRER", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.25, 0.75), C.vermelho, nil)
	ui.bCorrer.MouseButton1Down:Connect(function() cb("correr", true) end)
	ui.bCorrer.MouseButton1Up:Connect(function() cb("correr", false) end)
	ui.bCorrer.Activated:Connect(function() end)
	ui.bSair = botao(mov, "Esconder", "ESCONDER", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.75, 0.75), C.verde, function()
		if ui.escondidoAgora then cb("sair") else cb("interagir") end
	end)
	ui.movelFrame = mov
	ui.bSairEsc = botao(hud, "SairEsconderijo", "SAIR  (E)", UDim2.new(0.2, 0, 0, 44), UDim2.fromScale(0.5, 0.86), C.verde, function() cb("sair") end)
	ui.bSairEsc.Visible = false
	ui.bEspiar = botao(hud, "Espiar", "ESPIAR", UDim2.new(0.16, 0, 0, 44), UDim2.fromScale(0.5, 0.72), C.cinza, nil)
	ui.bEspiar.MouseButton1Down:Connect(function() cb("espiar", true) end)
	ui.bEspiar.MouseButton1Up:Connect(function() cb("espiar", false) end)
	ui.bEspiar.Activated:Connect(function() end)
	ui.bEspiar.Visible = false
	ui.hud = hud

	-- frestas do esconderijo (escuro com uma fresta)
	local fresta = novo("Frame", { Name = "Fresta", Size = UDim2.new(1, 24, 1, 16), Position = UDim2.fromOffset(-12, -8), BackgroundTransparency = 1, Visible = false, ZIndex = 0 }, raiz)
	ui.frestaA = novo("Frame", { Name = "A", Size = UDim2.fromScale(0.46, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 5), BorderSizePixel = 0 }, fresta)
	ui.frestaB = novo("Frame", { Name = "B", Size = UDim2.fromScale(0.46, 1), Position = UDim2.fromScale(0.54, 0), BackgroundColor3 = Color3.fromRGB(8, 6, 5), BorderSizePixel = 0 }, fresta)
	ui.fresta = fresta
	function ui.escondido(tipo, espiar)
		ui.escondidoAgora = tipo ~= nil
		fresta.Visible = tipo ~= nil
		ui.bSairEsc.Visible = tipo ~= nil
		ui.bEspiar.Visible = tipo ~= nil
		ui.bSair.Text = tipo and "SAIR" or "ESCONDER"
		local abre = espiar and 0.16 or 0.04
		if tipo == "debaixo_da_cama" then
			ui.frestaA.Size, ui.frestaA.Position = UDim2.fromScale(1, 0.5 - abre), UDim2.new()
			ui.frestaB.Size, ui.frestaB.Position = UDim2.fromScale(1, 0.5 - abre), UDim2.fromScale(0, 0.5 + abre)
		else
			ui.frestaA.Size, ui.frestaA.Position = UDim2.fromScale(0.5 - abre, 1), UDim2.new()
			ui.frestaB.Size, ui.frestaB.Position = UDim2.fromScale(0.5 - abre, 1), UDim2.fromScale(0.5 + abre, 0)
		end
	end

	-- CAÍDO
	local cai = novo("Frame", { Name = "Caido", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(60, 0, 6), BackgroundTransparency = 0.55 }, raiz)
	texto(cai, "Titulo", "VOCÊ CAIU", UDim2.fromScale(0.7, 0.16), UDim2.fromScale(0.15, 0.24), F.titulo, C.branco)
	ui.caidoTexto = texto(cai, "Texto", Textos.DICAS.caido, UDim2.fromScale(0.7, 0.08), UDim2.fromScale(0.15, 0.42), F.texto, C.geada)
	ui.fCaido, ui.caidoBarra = barra(cai, "Tempo", UDim2.fromScale(0.4, 0.05), UDim2.fromScale(0.3, 0.54), C.vermelho, "")
	ui.caido = cai

	-- RESPIRAR
	local resp = painel(raiz, "Respirar", UDim2.fromScale(0.34, 0.62), UDim2.fromScale(0.5, 0.48))
	novo("UISizeConstraint", { MaxSize = Vector2.new(360, 330), MinSize = Vector2.new(220, 200) }, resp)
	texto(resp, "Titulo", "PRENDA A RESPIRAÇÃO", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.05, 0.04), F.forte, C.vermelho)
	local med = novo("Frame", { Name = "Medidor", Size = UDim2.fromScale(0.16, 0.52), Position = UDim2.fromScale(0.42, 0.2), BackgroundColor3 = Color3.fromRGB(28, 30, 40), BorderSizePixel = 0 }, resp)
	canto(med, 6)
	ui.zona = novo("Frame", { Name = "Zona", Size = UDim2.fromScale(1, 0.32), Position = UDim2.fromScale(0, 0.34), BackgroundColor3 = C.verde, BorderSizePixel = 0 }, med)
	ui.marcador = novo("Frame", { Name = "Marcador", Size = UDim2.new(1.4, 0, 0, 4), Position = UDim2.fromScale(-0.2, 0.5), BackgroundColor3 = C.branco, BorderSizePixel = 0 }, med)
	ui.fResp, ui.respTempo = barra(resp, "Tempo", UDim2.fromScale(0.8, 0.05), UDim2.fromScale(0.1, 0.74), C.geada, "")
	ui.bSegurar = botao(resp, "Segurar", "SEGURAR (Espaço)", UDim2.new(0.8, 0, 0, 40), UDim2.new(0.5, 0, 1, -26), C.vermelho, nil)
	ui.bSegurar.MouseButton1Down:Connect(function() cb("segurar", true) end)
	ui.bSegurar.MouseButton1Up:Connect(function() cb("segurar", false) end)
	ui.bSegurar.Activated:Connect(function() end)
	ui.resp = resp
	function ui.respirar(st, cfg)
		if not st then resp.Visible = false return end
		resp.Visible = true
		ui.zona.Position = UDim2.fromScale(0, 1 - cfg.ZONA[2])
		ui.zona.Size = UDim2.fromScale(1, cfg.ZONA[2] - cfg.ZONA[1])
		ui.marcador.Position = UDim2.fromScale(-0.2, 1 - st.v)
		ui.marcador.BackgroundColor3 = (st.v < cfg.ZONA[1] or st.v > cfg.ZONA[2]) and C.vermelho or C.branco
		ui.respTempo.Size = UDim2.fromScale(math.clamp(1 - st.t / st.dur, 0, 1), 1)
	end

	-- DIÁRIO
	local dia = novo("Frame", { Name = "Diario", Size = UDim2.fromScale(0.56, 0.86), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.papel, BorderSizePixel = 0 }, raiz)
	novo("UISizeConstraint", { MaxSize = Vector2.new(560, 560) }, dia)
	canto(dia, 4)
	novo("UIStroke", { Color = Color3.fromRGB(120, 90, 60), Thickness = 3 }, dia)
	ui.diaTitulo = texto(dia, "Titulo", "", UDim2.fromScale(0.9, 0.1), UDim2.fromScale(0.05, 0.04), F.mao, Color3.fromRGB(90, 30, 24))
	ui.diaTexto = texto(dia, "Texto", "", UDim2.fromScale(0.88, 0.66), UDim2.fromScale(0.06, 0.15), F.mao, Color3.fromRGB(50, 34, 26), Enum.TextXAlignment.Left)
	ui.bFecharDiario = botao(dia, "Fechar", "FECHAR", UDim2.fromScale(0.36, 0.1), UDim2.fromScale(0.5, 0.9), C.verde, function()
		dia.Visible = false
		cb("fecharDiario")
	end)
	ui.diario = dia
	function ui.pagina(titulo, txt)
		ui.diaTitulo.Text, ui.diaTexto.Text = titulo, txt
		dia.Visible = true
	end

	-- FIM
	local fim = novo("Frame", { Name = "Fim", Size = UDim2.new(1, 24, 1, 16), Position = UDim2.fromOffset(-12, -8), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.05 }, raiz)
	ui.fimTitulo = texto(fim, "Titulo", "", UDim2.fromScale(0.8, 0.18), UDim2.fromScale(0.1, 0.22), F.titulo, C.vermelho)
	ui.fimSub = texto(fim, "Sub", "", UDim2.fromScale(0.7, 0.08), UDim2.fromScale(0.15, 0.44), F.texto, C.branco)
	ui.fimRodape = texto(fim, "Rodape", "", UDim2.fromScale(0.6, 0.06), UDim2.fromScale(0.2, 0.55), F.forte, C.geada)
	ui.bFim = botao(fim, "Continuar", "VOLTAR AO ÔNIBUS", UDim2.fromScale(0.3, 0.1), UDim2.fromScale(0.5, 0.75), C.vermelho, function()
		if ui.fimAuto then cb("voltar") else fim.Visible = false end
	end)
	novo("UISizeConstraint", { MinSize = Vector2.new(170, 44) }, ui.bFim)
	ui.fim = fim
	--- auto = partida reservada (NOITE-LOBBY): o botão vira "VOLTAR AO LOBBY" e o rodapé conta a volta automática
	function ui.final(resultado, auto)
		local t = resultado == "vitoria" and Textos.FIM_VITORIA or Textos.FIM_DERROTA
		ui.fimTitulo.Text, ui.fimSub.Text, ui.fimRodape.Text = t.titulo, t.sub, t.rodape
		ui.fimAuto = auto == true
		ui.bFim.Text = auto and "VOLTAR AO LOBBY" or "VOLTAR AO ÔNIBUS"
		fim.Visible = true
	end
	function ui.voltaEm(seg)
		if ui.fimAuto and seg then ui.fimRodape.Text = string.format(Textos.LOBBY.voltando, math.max(0, math.ceil(seg))) end
	end

	-- PEGOU (NOITE-PEGOU): clarão vermelho na mordida, depois tela preta "O SOMBRA TE PEGOU" com moldura de geada rachada
	local flash = novo("Frame", { Name = "PegouFlash", Size = UDim2.new(1, 24, 1, 16), Position = UDim2.fromOffset(-12, -8), BackgroundColor3 = Color3.fromRGB(170, 0, 12),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 20 }, raiz)
	local preto = novo("Frame", { Name = "Pegou", Size = UDim2.new(1, 24, 1, 16), Position = UDim2.fromOffset(-12, -8), BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0, Visible = false, ZIndex = 21 }, raiz)
	local caixa = painel(preto, "Caixa", UDim2.fromScale(0.72, 0.42), UDim2.fromScale(0.5, 0.5))
	caixa.BackgroundColor3, caixa.BackgroundTransparency = Color3.fromRGB(8, 10, 16), 0.05
	novo("UISizeConstraint", { MaxSize = Vector2.new(760, 300) }, caixa)
	ui.pegouTitulo = texto(caixa, "Titulo", Textos.PEGOU.titulo, UDim2.fromScale(0.9, 0.5), UDim2.fromScale(0.05, 0.1), F.titulo, C.vermelho)
	ui.pegouTitulo.TextStrokeColor3, ui.pegouTitulo.TextStrokeTransparency = C.geada, 0.55
	texto(caixa, "Sub", Textos.PEGOU.sub, UDim2.fromScale(0.8, 0.18), UDim2.fromScale(0.1, 0.68), F.texto, C.geada)
	ui.pegouFlash, ui.pegouTela = flash, preto
	--- "flash" (x = 0..1 de vermelho) | "tela" (preto com o título) | nil (some)
	function ui.pegou(modo, x)
		flash.BackgroundTransparency = modo == "flash" and 1 - 0.75 * math.clamp(x or 1, 0, 1) or 1
		preto.Visible = modo == "tela"
	end

	-- SALA DO LOBBY (NOITE-LOBBY): quem está no ônibus, a contagem e Sair (topo, fora do caminho do analógico)
	local sala = painel(raiz, "Sala", UDim2.fromScale(0.36, 0.46), UDim2.fromScale(0.5, 0.02), Vector2.new(0.5, 0))
	novo("UISizeConstraint", { MaxSize = Vector2.new(400, 270), MinSize = Vector2.new(240, 165) }, sala)
	ui.salaTitulo = texto(sala, "Titulo", "ÔNIBUS 1", UDim2.fromScale(0.62, 0.17), UDim2.fromScale(0.05, 0.05), F.titulo, C.ouro, Enum.TextXAlignment.Left)
	ui.salaN = texto(sala, "Vagas", "1/3", UDim2.fromScale(0.28, 0.17), UDim2.fromScale(0.67, 0.05), F.forte, C.branco, Enum.TextXAlignment.Right)
	ui.salaVagas = {}
	for i = 1, 3 do
		local v = novo("Frame", { Name = "Vaga" .. i, Size = UDim2.fromScale(0.9, 0.115), Position = UDim2.fromScale(0.05, 0.23 + (i - 1) * 0.13), BackgroundColor3 = Color3.fromRGB(28, 32, 44), BorderSizePixel = 0 }, sala)
		canto(v, 6)
		ui.salaVagas[i] = texto(v, "Nome", "", UDim2.fromScale(0.92, 0.8), UDim2.fromScale(0.04, 0.1), F.texto, C.branco, Enum.TextXAlignment.Left)
	end
	ui.salaStatus = texto(sala, "Status", "", UDim2.fromScale(0.56, 0.15), UDim2.fromScale(0.05, 0.74), F.forte, C.geada, Enum.TextXAlignment.Left)
	ui.bSairSala = botao(sala, "SairSala", "SAIR", UDim2.fromScale(0.3, 0.23), UDim2.fromScale(0.8, 0.82), C.vermelho, function() cb("sairSala") end)
	novo("UISizeConstraint", { MinSize = Vector2.new(90, 40) }, ui.bSairSala)
	ui.salaPainel = sala
	ui.lobbyDica = texto(raiz, "DicaLobby", Textos.LOBBY.dica, UDim2.fromScale(0.6, 0.05), UDim2.fromScale(0.2, 0.03), F.forte, C.geada)
	ui.lobbyDica.TextStrokeTransparency = 0.4
	--- info = evento "sala" do servidor (nil = fora de sala); agora = relógio do servidor (a contagem corre aqui)
	function ui.sala(info, agora)
		ui.salaInfo = info and info.sala and info or nil
		local i = ui.salaInfo
		sala.Visible = i ~= nil
		ui.lobbyDica.Visible = i == nil and ui.telaAtual == "lobby"
		if not i then return end
		ui.salaTitulo.Text = string.format(Textos.LOBBY.onibus, i.sala)
		ui.salaN.Text = string.format("%d/%d", i.n or #(i.nomes or {}), i.max or 3)
		for k = 1, 3 do
			local nome = i.nomes and i.nomes[k]
			ui.salaVagas[k].Text = nome and ("● " .. nome) or "○ vaga livre"
			ui.salaVagas[k].TextColor3 = nome and C.branco or C.cinza
		end
		ui.salaTempo(agora)
	end
	function ui.salaTempo(agora)
		local i = ui.salaInfo
		if not i then return end
		if i.estado == "TELEPORTANDO" then
			ui.salaStatus.Text = Textos.LOBBY.viajando
		elseif i.estado == "CONTANDO" and i.fim then
			ui.salaStatus.Text = string.format(Textos.LOBBY.partindo, math.max(0, math.ceil(i.fim - (agora or 0))))
		else
			ui.salaStatus.Text = Textos.LOBBY.aguardando
		end
		ui.bSairSala.Visible = i.estado ~= "TELEPORTANDO"
	end

	-- TELA DE VIAGEM (NOITE-LOBBY): ScreenGui própria (vai para TeleportService:SetTeleportGui): a capa + "Entrando na Vila do Natal..."
	local vg = novo("ScreenGui", { Name = "NoiteViagem", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, Enabled = false }, PG)
	local vf = novo("Frame", { Name = "Fundo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, vg)
	local Ids = require(RS.Shared.Ids)
	local capa = Ids.imagens and Ids.imagens.capa
	ui.viagemCapa = novo("ImageLabel", { Name = "Capa", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
		Image = capa and string.format("rbxassetid://%.0f", capa) or "", ImageTransparency = 0.15 }, vf)
	local sombra = novo("Frame", { Name = "Escuro", Size = UDim2.fromScale(1, 0.45), Position = UDim2.fromScale(0, 0.55), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, vf)
	novo("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 0) }) }, sombra)
	ui.viagemTexto = texto(vf, "Texto", Textos.LOBBY.viagem, UDim2.fromScale(0.8, 0.09), UDim2.fromScale(0.1, 0.8), F.titulo, C.branco)
	ui.viagemTexto.TextStrokeColor3, ui.viagemTexto.TextStrokeTransparency = C.vermelho, 0.4
	ui.viagemSub = texto(vf, "Sub", "", UDim2.fromScale(0.6, 0.045), UDim2.fromScale(0.2, 0.9), F.texto, C.geada)
	ui.viagemGui = vg
	function ui.viagem(sim, txt, sub)
		vg.Enabled = sim == true
		ui.viagemTexto.Text = txt or Textos.LOBBY.viagem
		ui.viagemSub.Text = sub or ""
	end

	-- AVISO
	ui.avisoLbl = texto(raiz, "Aviso", "", UDim2.fromScale(0.6, 0.06), UDim2.fromScale(0.2, 0.2), F.forte, C.ouro)
	ui.avisoLbl.TextStrokeTransparency = 0.4
	function ui.aviso(txt) ui.avisoLbl.Text = txt or "" ui.avisoEm = os.clock() end

	--- tela principal: "menu" | "config" | "creditos" | "saguao" | "jogo" | "lobby"
	function ui.tela(nome)
		ui.telaAtual = nome
		sala.Visible = nome == "lobby" and ui.salaInfo ~= nil
		ui.lobbyDica.Visible = nome == "lobby" and ui.salaInfo == nil
		menu.Visible = nome == "menu"
		cfg.Visible = nome == "config"
		cred.Visible = nome == "creditos"
		sag.Visible = nome == "saguao"
		hud.Visible = nome == "jogo" or nome == "saguao"
		obj.Visible = nome == "jogo"
		eq.Visible = nome == "jogo"
		st.Visible = nome == "jogo" or nome == "saguao"
		mov.Visible = ui.movel and (nome == "jogo" or nome == "saguao")
		ui.dicaPC.Visible = not ui.movel and nome == "jogo"
	end
	function ui.modoMovel(sim)
		ui.movel = sim
		ui.tela(ui.telaAtual or "menu")
	end

	--- resumo da rodada do servidor
	function ui.rodada(res, meuId, nomes)
		local r = res.rodada
		local linhas, eqs = {}, {}
		local cores = { vivo = "#58d68d", escondido = "#7fb3ff", caido = "#ff4b4b", apagado = "#7a7f88", saguao = "#e8e8e8", espera = "#e8e8e8" }
		local rot = { vivo = "vivo", escondido = "escondido", caido = "CAÍDO", apagado = "apagou", saguao = "no ônibus", espera = "esperando" }
		for _, j in ipairs(r.jogadores) do
			local n = (nomes and nomes[j.id]) or ("Jogador " .. tostring(j.id))
			table.insert(linhas, (j.voto and "✔ " or "· ") .. n)
			table.insert(eqs, string.format('<font color="%s">●</font> %s <font color="#9aa3b0">%s</font>', cores[j.estado] or "#fff", n, rot[j.estado] or j.estado))
			if j.id == meuId then ui.meuVoto = j.voto end
		end
		ui.sagLista.Text = table.concat(linhas, "\n")
		ui.equipe.Text = table.concat(eqs, "\n")
		ui.bComecar.Text = (ui.meuVoto and "CANCELAR" or "COMEÇAR") .. string.format("  (%d/%d)", r.votos, r.necessarios)
		ui.bComecar.Visible = not r.auto -- partida reservada: sem votação, começa quando a sala chega
		if r.auto and r.fase == "LOBBY" then
			ui.sagStatus.Text = string.format(Textos.LOBBY.esperando, #r.jogadores, math.max(r.esperados or 0, #r.jogadores))
		elseif r.fase == "CONTAGEM" and r.contagemFim then
			ui.sagStatus.Text = string.format("Começando em %d...", math.max(0, math.ceil(r.contagemFim - (r.agora or 0))))
		elseif r.fase == "JOGANDO" or r.fase == "FIM" then
			ui.sagStatus.Text = Textos.DICAS.espera
		else
			ui.sagStatus.Text = Textos.DICAS.saguao
		end
		local o = res.objetivos
		if o then
			ui.objTexto.Text = o.texto
			ui.chaves.Text = string.format("🔑 %d/%d   📜 %d/%d", o.chaves, o.totalChaves, o.paginas, o.totalPaginas)
		end
	end
	function ui.status(estamina, bateria, lanterna, correndo)
		ui.folego.Size = UDim2.fromScale(math.clamp((estamina or 100) / 100, 0, 1), 1)
		ui.folego.BackgroundColor3 = (estamina or 100) < 15 and C.vermelho or C.verde
		ui.bateria.Size = UDim2.fromScale(math.clamp((bateria or 100) / 100, 0, 1), 1)
		ui.bLanterna.BackgroundColor3 = lanterna and C.ouro or C.cinza
		ui.bCorrer.BackgroundColor3 = correndo and C.ouro or C.vermelho
	end
	function ui.caidoTempo(frac, apagado)
		cai.Visible = frac ~= nil
		if frac then
			ui.caidoBarra.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
			ui.caidoTexto.Text = apagado and "Você apagou. Assistindo os amigos..." or Textos.DICAS.caido
			ui.fCaido.Visible = not apagado
		end
	end

	cfg.Visible, cred.Visible, sag.Visible, cai.Visible, resp.Visible, dia.Visible, fim.Visible, sala.Visible = false, false, false, false, false, false, false, false
	ui.tela("menu")
	return ui
end

--- NOITE-MEDO: aplica o estado do pavor na ScreenGui PavorUI (cliente: Assombro.client; testes: renders)
function I.pavor(pav, e)
	if not pav then return end
	e = e or {}
	local v, g, q, c = pav:FindFirstChild("Vinheta"), pav:FindFirstChild("Grao"), pav:FindFirstChild("Geada"), pav:FindFirstChild("Clarao")
	if v then v.ImageTransparency = 1 - math.clamp(e.escuro or 0, 0, 1) end
	if g then g.ImageTransparency = 1 - 0.35 * math.clamp(e.grao or 0, 0, 1) end
	if q then q.ImageTransparency = 1 - 0.9 * math.clamp(e.geada or 0, 0, 1) end
	if c then
		c.BackgroundTransparency = 1 - math.clamp(e.clarao or 0, 0, 1)
		if e.cor then c.BackgroundColor3 = e.cor end
	end
end

return I
