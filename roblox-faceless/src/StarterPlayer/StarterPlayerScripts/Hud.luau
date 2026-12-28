-- Hud: o que se vê durante a partida (Story: FACELESS-SISTEMAS): etiqueta de bagagem com o objetivo, mostrador de andar, lanterna e fôlego,
-- colegas, placa de interação, legendas, botões de toque e as telas de respirar, caído e assistindo. Posições: Shared/Toque (testadas).
-- Só mostra: quem decide é o servidor (atributos e resumo) e quem pede é Entrada, pelas funções de Hud.acoes.
local Hud = { acoes = {}, prompt = nil }
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Toque = require(Shared:WaitForChild("Toque"))
local Textos = require(Shared:WaitForChild("Textos"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Compras = require(script.Parent:WaitForChild("Compras"))
local novo, C, F, L = S.novo, S.C, S.F, Estado.L
local V2, OFF, ESC = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local MEIO = V2(0.5, 0.5)

local gui, cheia, r, k -- telas, retângulos e escala
local P = {} -- peças
local avisos, legendaAte, tituloAte = {}, 0, 0
local ultimo = {} -- último valor desenhado de cada coisa
local ocupado = nil -- "escondido" | "caido" | "fora": estados que trocam os botões
local erguido = false -- estou com o megafone na mão
local respirando = nil -- a revista que está acontecendo ({ viu }) ou nil
local progresso, segurando = 0, false

local function por(o, q) o.Position, o.Size = OFF(q.x, q.y), OFF(q.w, q.h) end
local function mudou(nome, v)
	if ultimo[nome] == v then return false end
	ultimo[nome] = v
	return true
end
local function area()
	local s = gui.AbsoluteSize
	if s and s.X > 0 then return s.X, s.Y end
	local v = workspace.CurrentCamera.ViewportSize
	return v.X, v.Y - 58
end

------------------------------------------------------------------------------------------------------------------- montagem
local function etiqueta()
	local g = novo("Frame", gui, { Name = "Etiqueta", BackgroundTransparency = 1 })
	por(g, r.etiqueta)
	local barbante = novo("Frame", g, { AnchorPoint = V2(1, 1), Position = OFF(12 * k, 16 * k), Size = OFF(40 * k, 2), Rotation = 38, BackgroundColor3 = C.papelVelho })
	barbante.ZIndex = 0
	local p = S.papel(g, { Size = ESC(1, 1) })
	local furo = novo("Frame", p, { AnchorPoint = MEIO, Position = UDim2.new(0, 13 * k, 0.5, 0), Size = OFF(12 * k, 12 * k), BackgroundColor3 = C.noite })
	S.canto(furo, 0, 0.5)
	S.contorno(furo, C.latao, 2.5 * k)
	P.objTitulo = S.texto(p, "", { Position = OFF(27 * k, 5 * k), Size = UDim2.new(1, -34 * k, 0, 11 * k), Font = F.placa, TextSize = 9.5 * k, TextColor3 = C.vinho, TextXAlignment = Enum.TextXAlignment.Left })
	P.objetivo = S.texto(p, "", { Position = OFF(27 * k, 16 * k), Size = UDim2.new(1, -34 * k, 1, -19 * k), Font = F.maquina, TextSize = 12.5 * k, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, LineHeight = 0.95 })
	P.etiqueta, P.etiquetaPapel = g, p
end

local function mostrador()
	P.andar = S.mostrador(gui, { Position = OFF(r.mostrador.x, r.mostrador.y) }, { marcas = { "S", Estado.idioma == "pt" and "T" or "G", "1" }, tam = r.mostrador.w })
end

local function sinais()
	local q = r.sinais
	local g = novo("Frame", gui, { Name = "Sinais", BackgroundColor3 = C.noite, BackgroundTransparency = 0.42 })
	por(g, q)
	S.canto(g, 4 * k)
	P.sinaisLinha = S.contorno(g, C.latao, 1, 0.55)
	local meio = q.w * 0.5
	-- lanterna: 5 células e reservas
	S.simbolo(g, "lanterna", C.claro, { Position = UDim2.new(0, 13 * k, 0.5, 0), Size = OFF(16 * k, 16 * k) })
	P.celulas = {}
	local livre = meio - 24 * k - 24 * k
	local curto = livre < 34 * k -- tela muito estreita: células finas e as reservas só no botão de trocar
	local cel = curto and math.max(3, (meio - 27 * k) / 5 - 2) or math.min(12 * k, livre / 5 - 2)
	for i = 1, 5 do
		P.celulas[i] = novo("Frame", g, { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 25 * k + (i - 1) * (cel + 2), 0.5, 0), Size = OFF(cel, 11 * k), BackgroundColor3 = C.lampada })
		S.canto(P.celulas[i], 1)
	end
	P.reservas = S.texto(g, "", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 27 * k + 5 * (cel + 2), 0.5, 0), Size = OFF(26 * k, 16 * k), TextSize = 13 * k, TextColor3 = C.papel, TextXAlignment = Enum.TextXAlignment.Left, Visible = not curto })
	-- fôlego
	S.simbolo(g, "correr", C.claro, { Position = UDim2.new(0, meio + 10 * k, 0.5, 0), Size = OFF(14 * k, 14 * k) })
	local trilho = novo("Frame", g, { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, meio + 22 * k, 0.5, 0), Size = OFF(meio - 32 * k, 6 * k), BackgroundColor3 = C.escuro, BackgroundTransparency = 0.35 })
	S.canto(trilho, 0, 0.5)
	P.folego = novo("Frame", trilho, { Size = ESC(1, 1), BackgroundColor3 = C.papel })
	S.canto(P.folego, 0, 0.5)
	-- vida: fio que só aparece quando falta
	P.vidaTrilho = novo("Frame", g, { AnchorPoint = V2(0, 1), Position = OFF(0, -3 * k), Size = UDim2.new(1, 0, 0, 3 * k), BackgroundColor3 = C.vinhoEscuro, BackgroundTransparency = 0.3, Visible = false })
	P.vida = novo("Frame", P.vidaTrilho, { Size = ESC(1, 1), BackgroundColor3 = C.perigo })
	P.sinais = g
end

local function equipe()
	P.equipe = novo("Frame", gui, { Name = "Equipe", BackgroundTransparency = 1 })
	por(P.equipe, r.equipe)
	P.linhas = {}
	local h = Toque.LINHA_EQUIPE * k
	for i = 1, 3 do
		local f = novo("Frame", P.equipe, { Position = OFF(0, (i - 1) * h), Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Visible = false })
		local marca = novo("Frame", f, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = OFF(8 * k, 8 * k), BackgroundColor3 = C.lampada })
		S.canto(marca, 0, 0.5)
		local t = S.texto(f, "", { Size = UDim2.new(1, -15 * k, 1, 0), TextSize = 13 * k, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeTransparency = 0.6, TextStrokeColor3 = C.noite })
		P.linhas[i] = { base = f, marca = marca, nome = t }
	end
end

local function placaUsar()
	local q = r.usar
	local b = S.placa(gui, { Name = "Usar", Visible = false }, { parafusos = 0, canto = 5 })
	por(b, q)
	P.usarCheio = novo("Frame", b, { Size = ESC(0, 1), BackgroundColor3 = C.lampada, BackgroundTransparency = 0.45 })
	S.canto(P.usarCheio, 5)
	local s = q.h * 0.7
	local tecla = novo("Frame", b, { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, q.h * 0.15, 0.5, 0), Size = OFF(s, s), BackgroundColor3 = C.tinta })
	S.canto(tecla, Estado.toque and 0 or 5 * k, Estado.toque and 0.5 or 0)
	S.contorno(tecla, C.claro, 1.5, 0.2)
	P.usarTecla = S.texto(tecla, "E", { TextSize = s * 0.56, Font = F.titulo, TextColor3 = C.claro })
	P.usarSimbolo = S.simbolo(tecla, "usar", C.claro, { Size = ESC(0.62, 0.62) })
	local x = q.h * 0.15 + s + 10
	local ap = math.min(q.h / 56, 1.6)
	P.usarAcao = S.texto(b, "", { Position = OFF(x, q.h * 0.12), Size = OFF(q.w - x - 8, q.h * 0.44), TextSize = 18 * ap, Font = F.placa, TextColor3 = C.tinta, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	P.usarObjeto = S.texto(b, "", { Position = OFF(x, q.h * 0.53), Size = OFF(q.w - x - 8, q.h * 0.34), TextSize = 12.5 * ap, Font = F.maquina, TextColor3 = Color3.fromRGB(84, 26, 26), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	P.usar = b
	local botao = novo("TextButton", b, { Name = "Alvo", Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 5, Selectable = false })
	botao.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if Hud.acoes.usar then Hud.acoes.usar(true) end
	end)
	botao.InputEnded:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if Hud.acoes.usar then Hud.acoes.usar(false) end
	end)
end

--- a tecla do botão, escrita embaixo dele
local function tecla(b, q, nome) return S.texto(b, nome, { Name = "Tecla", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = OFF(q.w, 13 * k), TextSize = 12 * k, TextColor3 = C.papel, TextStrokeTransparency = 0.5, TextStrokeColor3 = C.noite }) end
--- as frases do megafone: placas que só existem com ele erguido
local function frases()
	P.frases = novo("Frame", gui, { Name = "Frases", Size = ESC(1, 1), BackgroundTransparency = 1, Visible = false })
	P.fala = {}
	for i, f in ipairs(Config.MEGAFONE.FRASES) do
		local q = r.frases[i]
		local texto = L("mg_" .. f)
		local tam = math.min(13 * k, 13 * k * (q.w - 12) / math.max(1, S.largura(f == "sirene" and texto .. " 14" or texto, 13 * k, F.placa))) -- a placa é estreita nos celulares pequenos: a letra cabe, não corta
		local b, placa, t = S.botao(P.frases, { Name = "Frase_" .. f, Position = OFF(q.x, q.y), Size = OFF(q.w, q.h) }, texto, function() if Hud.acoes.frase then Hud.acoes.frase(i) end end, { tam = tam, margem = 3 })
		b.Selectable = false
		if f == "sirene" then placa.ImageColor3, t.TextColor3 = Color3.fromRGB(255, 150, 120), C.vinhoEscuro end
		if not Estado.toque and not Estado.controle then S.texto(placa, tostring(i), { Name = "Tecla", Position = OFF(5 * k, 2 * k), Size = OFF(12 * k, 12 * k), TextSize = 10 * k, TextColor3 = C.vinho, TextXAlignment = Enum.TextXAlignment.Left }) end
		local espera = novo("Frame", placa, { Name = "Espera", AnchorPoint = V2(1, 0), Position = ESC(1, 0), Size = ESC(0, 1), BackgroundColor3 = C.noite, BackgroundTransparency = 0.5, ZIndex = 4 }) -- a sombra recua até a frase poder sair
		S.canto(espera, 5)
		P.fala[i] = { placa = placa, texto = t, nome = texto, cor = placa.ImageColor3, espera = espera, total = f == "sirene" and Config.MEGAFONE.ESPERA.SIRENE or Config.MEGAFONE.ESPERA.FRASE, sob = q.sob }
	end
end

local function botoes()
	P.botoes = {}
	if Estado.toque then
		for _, d in ipairs({ { "correr", "bt_correr" }, { "agachar", "bt_agachar" }, { "lanterna", "bt_lanterna" }, { "bateria", "bt_bateria" } }) do
			local q = r[d[1]]
			local b, alca = S.redondo(gui, { Name = "Botao_" .. d[1], Position = OFF(q.x, q.y), Size = OFF(q.w, q.h), Selectable = false }, { simbolo = d[1], texto = Textos.alto(L(d[2])), tamTexto = q.w * 0.135 })
			b.Activated:Connect(function() if Hud.acoes[d[1]] then Hud.acoes[d[1]]() end end)
			P.botoes[d[1]] = { botao = b, alca = alca }
		end
	end
	local q = r.megafone
	P.megafone, P.megafoneAlca = S.redondo(gui, { Name = "Botao_megafone", Position = OFF(q.x, q.y), Size = OFF(q.w, q.h), Selectable = false }, { simbolo = "megafone" })
	P.megafone.Activated:Connect(function() if Hud.acoes.megafone then Hud.acoes.megafone() end end)
	q = r.microfone
	P.microfone, P.microfoneAlca = S.redondo(gui, { Name = "Botao_microfone", Position = OFF(q.x, q.y), Size = OFF(q.w, q.h), Selectable = false }, { simbolo = "microfone" })
	P.microfone.Activated:Connect(function() if Hud.acoes.microfone then Hud.acoes.microfone() end end)
	P.microfoneCorte = S.simbolo(P.microfoneAlca.disco, "corte", C.perigo, { Name = "Corte", Size = ESC(0.86, 0.86), ZIndex = 3 })
	if not Estado.toque then
		tecla(P.megafone, r.megafone, Estado.controle and "◄" or "G")
		if not Estado.controle then tecla(P.microfone, r.microfone, "V") end
	end
	q = r.menu
	local b = S.redondo(gui, { Name = "Botao_menu", Position = OFF(q.x, q.y), Size = OFF(q.w, q.h), Selectable = false }, { simbolo = "menu" })
	b.Activated:Connect(function() if Hud.acoes.menu then Hud.acoes.menu() end end)
	P.menu = b
	if r.susto then -- só admins: esmalte vermelho, para não ser apertado por engano
		q = r.susto
		local s = S.redondo(gui, { Name = "Botao_susto", Position = OFF(q.x, q.y), Size = OFF(q.w, q.h), Selectable = false }, { simbolo = "susto", cor = Color3.fromRGB(214, 60, 48), tinta = C.claro })
		s.Activated:Connect(function() if Hud.acoes.susto then Hud.acoes.susto() end end)
		if not Estado.toque then tecla(s, q, Estado.controle and "▼" or "J") end
		P.susto = s
	end
end

--- a placa da loja, no saguão, embaixo da etiqueta
local function placaLoja()
	local q = r.loja
	if not q then return end
	local b, placa, t = S.botao(gui, { Name = "Botao_loja", Position = OFF(q.x, q.y), Size = OFF(q.w, q.h) }, Textos.alto(L("menu_loja")), function() if Hud.acoes.loja then Hud.acoes.loja() end end, { tam = 17 * k, margem = 0, alinhar = Enum.TextXAlignment.Left })
	b.Selectable = false
	S.simbolo(placa, "sacola", C.vinho, { Position = UDim2.new(0, 21 * k, 0.5, 0), Size = OFF(24 * k, 24 * k) })
	t.Position, t.Size = OFF(42 * k, 4 * k), OFF(q.w - 46 * k, 19 * k)
	S.texto(placa, L("loja_tit"), { Position = OFF(42 * k, 22 * k), Size = OFF(q.w - 46 * k, 13 * k), TextSize = 10.5 * k, TextColor3 = C.vinho, TextXAlignment = Enum.TextXAlignment.Left })
	P.loja = placa
end

local function comPulo() return ocupado == nil or ocupado == "lobby" end
--- o botão de pular é do Roblox, que pode criá-lo bem depois do HUD: ganha a mesma cara dos outros. refazer = a tela ou o idioma mudou
local function vestirPulo(refazer)
	local tg = Estado.eu:FindFirstChild("PlayerGui") and Estado.eu.PlayerGui:FindFirstChild("TouchGui")
	local j = tg and tg:FindFirstChild("JumpButton", true)
	if not j then return end
	local v = j:FindFirstChild("Vestido")
	if v and refazer then
		v:Destroy()
		v = nil
	end
	if j.Visible and not comPulo() then j.Visible = false end
	if v then
		P.pulo = v
		return
	end
	j.ImageTransparency = 1
	v = S.redondo(j, { Name = "Vestido", Size = ESC(1, 1), Active = false, Selectable = false, Interactable = false }, { simbolo = "pular", texto = Textos.alto(L("bt_pular")), tamTexto = r.pulo.w * 0.14 })
	P.pulo = v
end

-- telas cheias: bordas, mira, legenda grande, respiração, caído, escuro -------------------------------------------------------
local function telasCheias()
	P.perigo = S.bordas(cheia, C.vinhoEscuro)
	P.sombra = S.bordas(cheia, C.noite)
	P.mira = novo("Frame", cheia, { Name = "Mira", AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = OFF(5, 5), BackgroundColor3 = C.claro, BackgroundTransparency = 0.45 })
	S.canto(P.mira, 0, 0.5)
	S.contorno(P.mira, C.noite, 1, 0.5)
	P.faixas = {}
	for i = 0, 1 do P.faixas[i + 1] = novo("Frame", cheia, { Name = "Faixa", AnchorPoint = V2(0, i), Position = ESC(0, i), Size = ESC(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 4 }) end -- abertura: tarjas de cinema
	P.tituloFundo = novo("Frame", cheia, { Name = "TituloFundo", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.33, -12 * k), BackgroundColor3 = C.noite, BackgroundTransparency = 1 }) -- véu: lê-se também sobre um lustre aceso
	novo("UIGradient", P.tituloFundo, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	P.titulo = S.texto(cheia, "", { Name = "Titulo", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.33, 0), Size = UDim2.new(0.8, 0, 0, 44 * k), Font = F.titulo, TextSize = 34 * k, TextColor3 = C.papel, TextTransparency = 1, TextWrapped = true })
	P.subtitulo = S.texto(cheia, "", { Name = "Subtitulo", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.33, 46 * k), Size = UDim2.new(0.7, 0, 0, 40 * k), Font = F.maquina, TextSize = 15 * k, TextColor3 = C.papelVelho, TextTransparency = 1, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	P.escuro = novo("Frame", cheia, { Name = "Escuro", Size = ESC(1, 1), BackgroundColor3 = C.noite, BackgroundTransparency = 1, ZIndex = 20 })
	P.introTexto = S.texto(P.escuro, "", { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = UDim2.new(0.8, 0, 0, 120 * k), Font = F.titulo, TextSize = 26 * k, TextColor3 = C.papel, TextWrapped = true, TextTransparency = 1, ZIndex = 21 })
	-- respirar: aro que fecha e ar que sobra
	local g = novo("Frame", cheia, { Name = "Respirar", Size = ESC(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 6 })
	P.respirar = g
	P.respTitulo = S.texto(g, "", { AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, -34 * k), Size = UDim2.new(0.9, 0, 0, 36 * k), Font = F.titulo, TextSize = 28 * k, TextColor3 = C.claro, ZIndex = 6 })
	local trilho = novo("Frame", g, { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = OFF(240 * k, 8 * k), BackgroundColor3 = C.noite, BackgroundTransparency = 0.3, ZIndex = 6 })
	S.canto(trilho, 0, 0.5)
	S.contorno(trilho, C.latao, 1.5, 0.2)
	P.ar = novo("Frame", trilho, { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(1, 1), BackgroundColor3 = C.papel, ZIndex = 6 })
	S.canto(P.ar, 0, 0.5)
	P.respDica = S.texto(g, "", { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 14 * k), Size = UDim2.new(0.9, 0, 0, 22 * k), Font = F.maquina, TextSize = 14 * k, TextColor3 = C.papelVelho, ZIndex = 6 })
	-- caído
	local q = novo("Frame", cheia, { Name = "Caido", Size = ESC(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 5 })
	P.caido = q
	P.caidoTitulo = S.texto(q, "", { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0.9, 0, 0, 44 * k), Font = F.titulo, TextSize = 36 * k, TextColor3 = C.papel, TextStrokeColor3 = C.tinta, TextStrokeTransparency = 0.35, ZIndex = 5 })
	P.caidoDica = S.texto(q, "", { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0.24, 46 * k), Size = UDim2.new(0.8, 0, 0, 24 * k), Font = F.maquina, TextSize = 16 * k, TextColor3 = C.papelVelho, TextStrokeColor3 = C.tinta, TextStrokeTransparency = 0.35, ZIndex = 5 })
end
--- altura (na tela inteira) do título de quem caiu: 24 %, ou logo abaixo do papel do objetivo quando ele chega ao meio (celular pequeno)
function Hud.caidoY()
	if not gui then return 0 end
	local topo, tela, e = Hud.inset().Y, gui.AbsoluteSize, r.etiqueta
	local y = (tela.Y + topo) * 0.24
	local larga = math.max(S.largura(P.caidoTitulo.Text, P.caidoTitulo.TextSize, F.titulo), S.largura(P.caidoDica.Text, P.caidoDica.TextSize, F.maquina))
	if (tela.X - larga) / 2 < e.x + e.w + 8 * k then y = math.max(y, topo + e.y + e.h + 6 * k) end
	return y
end

local function assistindo()
	local w, h = math.min(330 * k, r.legenda.w), 48 * k
	local g = S.placa(gui, { Name = "Assistindo", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = OFF(w, h), Visible = false }, { canto = 5 })
	P.assistNome = S.texto(g, "", { Position = OFF(h, 0), Size = UDim2.new(1, -2 * h, 1, 0), Font = F.maquina, TextSize = 15 * k, TextColor3 = C.tinta, TextTruncate = Enum.TextTruncate.AtEnd })
	for _, d in ipairs({ { "antes", 0, -1 }, { "depois", 1, 1 } }) do
		local b = novo("TextButton", g, { Name = d[1], AnchorPoint = V2(d[2], 0), Position = ESC(d[2], 0), Size = OFF(h, h), BackgroundTransparency = 1 })
		S.simbolo(b, d[1], C.tinta, { Size = ESC(0.5, 0.5) })
		b.Activated:Connect(function() if Hud.acoes.trocar then Hud.acoes.trocar(d[3]) end end)
	end
	P.assistir = g
	local b = S.placa(gui, { Name = "Voltar", AnchorPoint = V2(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = OFF(math.min(170 * k, (area() - w) / 2 - 20), h), Visible = false, Active = true }, { canto = 5 })
	S.texto(b, L("sair_partida"), { TextSize = 13 * k, TextColor3 = C.tinta, TextWrapped = true })
	novo("TextButton", b, { Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 5 }).Activated:Connect(function() if Hud.acoes.voltar then Hud.acoes.voltar() end end)
	P.voltar = b
end

--- desenha tudo de novo (primeira vez, tela girou, idioma ou aparelho mudou)
function Hud.montar()
	local antes = P
	if not gui then
		gui = S.tela("Hud", 10)
		cheia = S.tela("HudCheia", 5, { cheia = true })
	end
	for _, g in ipairs({ gui, cheia }) do for _, o in ipairs(g:GetChildren()) do o:Destroy() end end
	P, ultimo, avisos = {}, {}, {}
	local W, H = area()
	local lobby = Estado.modo == "LOBBY"
	r = Toque.montar(W, H, Estado.toque, Estado.meu("Admin", false) == true, lobby and Compras.vende() and "loja" or not lobby and Estado.tenho("radar") and "radar" or nil)
	k = r.k
	Hud.medidas = { W = W, H = H }
	telasCheias()
	etiqueta()
	mostrador()
	sinais()
	equipe()
	botoes()
	placaLoja()
	P.radar = Hud.aoMontar and Hud.aoMontar(gui, r.radar, k) or nil
	frases()
	placaUsar()
	assistindo()
	local q = r.legenda
	P.legenda = S.texto(gui, "", { Name = "Legenda", BackgroundColor3 = C.noite, BackgroundTransparency = 1, Font = F.maquina, TextSize = 15 * k, TextColor3 = C.papel, TextWrapped = true, TextTransparency = 1, TextYAlignment = Enum.TextYAlignment.Center })
	por(P.legenda, q)
	S.canto(P.legenda, 3)
	if antes.escuro then P.escuro.BackgroundTransparency = antes.escuro.BackgroundTransparency end
	if Estado.toque then vestirPulo(true) end
	Hud.ocupar(ocupado)
	Hud.mostrarPrompt(Hud.prompt)
	Hud.respirar(respirando) -- girou no meio da revista: a tela de prender a respiração continua
	Hud.atualizar()
	Hud.visivel()
end

------------------------------------------------------------------------------------------------------------------- mensagens
local function arrumarAvisos()
	local q = r.avisos
	local y = q.y
	for _, a in ipairs(avisos) do
		S.animar(a.base, { Position = OFF(q.x, y) }, 0.28, Enum.EasingStyle.Back)
		y = y + a.h + 5 * k
	end
end
--- aviso curto num papelzinho que entra pela esquerda
function Hud.aviso(texto, dur)
	if not texto or texto == "" or not gui then return end
	for _, a in ipairs(avisos) do if a.texto == texto then a.ate = os.clock() + (dur or 3.2) return end end
	local q = r.avisos
	local linhas = math.min(4, math.ceil(S.largura(texto, 12 * k, F.maquina) * 1.12 / (q.w - 18 * k))) -- 1.12: a quebra de linha não enche a folha até a borda
	local h = math.max(q.h, (linhas * 13.5 + 5) * k)
	local p = S.papel(gui, { Name = "Aviso", Position = OFF(-q.w, q.y), Size = OFF(q.w, h), ImageColor3 = Color3.fromRGB(236, 220, 190) }, -0.6)
	local fita = novo("Frame", p, { Size = OFF(5 * k, h), BackgroundColor3 = C.vinho })
	fita.ZIndex = 2
	S.texto(p, texto, { Position = OFF(12 * k, 0), Size = UDim2.new(1, -18 * k, 1, 0), Font = F.maquina, TextSize = 12 * k, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
	table.insert(avisos, 1, { base = p, ate = os.clock() + (dur or 3.2), texto = texto, h = h })
	if #avisos > 3 then table.remove(avisos).base:Destroy() end
	arrumarAvisos()
end

--- legenda embaixo: fala (firme) ou som entre colchetes (mais apagado)
function Hud.legenda(texto, dur, som)
	if not P.legenda then return end
	if som and os.clock() < legendaAte - 0.5 and not ultimo.legendaSom then return end -- não apaga uma fala por causa de um ruído
	ultimo.legendaSom = som == true
	legendaAte = os.clock() + (dur or 4)
	P.legenda.Text, P.legenda.TextColor3 = texto, som and C.papelVelho or C.papel
	local q = r.legenda
	local w = S.largura(texto, P.legenda.TextSize, F.maquina) + 28 * k
	local alto = w > q.w and q.h or q.h * 0.6
	w = math.min(w, q.w)
	P.legenda.Position, P.legenda.Size = OFF(q.x + (q.w - w) / 2, q.y + q.h - alto), OFF(w, alto)
	P.legenda.TextTransparency, P.legenda.BackgroundTransparency = som and 0.15 or 0, 0.4
end

--- frase grande no alto (energia caiu, portão abriu)
function Hud.titulo(texto, sub, dur, cor)
	if not P.titulo then return end
	tituloAte = os.clock() + (dur or 4)
	P.titulo.Text, P.titulo.TextColor3, P.subtitulo.Text = texto, cor or C.papel, sub or ""
	P.titulo.TextTransparency, P.subtitulo.TextTransparency = 1, 1
	S.animar(P.titulo, { TextTransparency = 0 }, 0.5)
	S.animar(P.subtitulo, { TextTransparency = 0 }, 0.9)
	local w = math.max(S.largura(texto, P.titulo.TextSize, F.titulo), S.largura(P.subtitulo.Text, P.subtitulo.TextSize, F.maquina))
	P.tituloFundo.Size = UDim2.new(0, w * 1.5 + 60 * k, 0, (P.subtitulo.Text == "" and 68 or 92) * k)
	S.animar(P.tituloFundo, { BackgroundTransparency = 0.35 }, 0.5)
end

--- tela preta: alvo 0 (vê o jogo) a 1 (preto) em s segundos; texto opcional no meio
function Hud.escurecer(alvo, s, texto)
	if not P.escuro then return end
	S.animar(P.escuro, { BackgroundTransparency = 1 - alvo }, s or 0.5)
	if texto then
		P.introTexto.Text, P.introTexto.TextTransparency = texto, 1
		S.animar(P.introTexto, { TextTransparency = 0 }, 0.8)
	else
		S.animar(P.introTexto, { TextTransparency = 1 }, math.min(s or 0.5, 0.4))
	end
end
function Hud.dano(forca) if P.perigo then ultimo.dano = math.max(ultimo.dano or 0, forca or 1) end end

------------------------------------------------------------------------------------------------------------------- interação
--- a placa de usar aparece ou some; nos celulares muito baixos ela passa por cima de frases do megafone, que saem enquanto isso
local function mostrarUsar(sim)
	P.usar.Visible = sim
	for _, f in ipairs(P.fala) do if f.sob then f.placa.Visible = not sim end end
end
--- info = { acao, objeto, tecla, segurar (s) } ou nil
function Hud.mostrarPrompt(info)
	Hud.prompt = info
	if not P.usar then return end
	mostrarUsar(info ~= nil and Estado.painel == nil)
	S.animar(P.mira, { Size = info and OFF(11, 11) or OFF(5, 5), BackgroundTransparency = info and 0.1 or 0.45 }, 0.15)
	if not info then progresso, segurando = 0, false return end
	local toque = Estado.toque
	P.usarTecla.Visible, P.usarSimbolo.Visible = not toque, toque
	P.usarTecla.Text = info.tecla or "E"
	P.usarAcao.Text = Textos.alto(info.acao)
	P.usarObjeto.Text = info.objeto .. ((info.segurar or 0) > 0.6 and "  ·  " .. L("tecla_segurar") or "")
	P.usarCheio.Size = ESC(0, 1)
	progresso = 0
end
--- começou ou parou de segurar
function Hud.segurar(sim) segurando = sim end

--- troca os botões conforme o estado: nil (jogando) | "escondido" | "caido" | "fora" | "cinema" (abertura: só legenda e tarjas) | "lobby" (hall
--- dos elevadores: só etiqueta, menu e pulo) | "cabine" (dentro do elevador do lobby: o painel dele ocupa a tela)
function Hud.ocupar(qual)
	ocupado = qual
	if not P.botoes then return end
	for _, b in pairs(P.botoes) do b.botao.Visible = qual == nil end
	P.mira.Visible = qual == nil
	P.sinais.Visible = qual == nil or qual == "escondido"
	P.caido.Visible = qual == "caido"
	P.assistir.Visible, P.voltar.Visible = qual == "fora", qual == "fora" and Estado.modo == "PARTIDA"
	P.etiqueta.Visible = qual ~= "fora" and qual ~= "cinema" and qual ~= "cabine"
	P.andar.base.Visible = qual ~= "cinema" and qual ~= "lobby" and qual ~= "cabine"
	P.menu.Visible = qual ~= "cabine"
	if P.loja then P.loja.Visible = qual == "lobby" end
	if P.radar then P.radar.Visible = qual == nil or qual == "escondido" or qual == "caido" end
	if P.susto then P.susto.Visible = qual ~= "cabine" and qual ~= "cinema" end
	P.megafone.Visible = qual == nil or qual == "lobby"
	P.microfone.Visible = qual ~= "cabine" and qual ~= "cinema"
	P.frases.Visible = erguido and P.megafone.Visible
	for _, f in ipairs(P.faixas) do S.animar(f, { Size = ESC(1, qual == "cinema" and 0.11 or 0) }, 0.7) end
	if P.pulo and P.pulo.Parent then P.pulo.Parent.Visible = comPulo() end
end
--- megafone na mão: as frases ocupam o lugar da lista de colegas. falta = segundos até cada frase poder sair; vez = a próxima no controle
function Hud.megafone(sim, falta, vez)
	if not P.frases then return end
	erguido = sim == true
	P.megafoneAlca.acender(erguido)
	P.frases.Visible = erguido and P.megafone.Visible
	if not erguido then return end
	for i, f in ipairs(P.fala) do
		local s = falta and falta[i] or 0
		local parte = math.ceil(math.min(1, s / f.total) * 40 - 0.01) -- quanto da placa ainda está na sombra
		if mudou("fala" .. i, parte * 10 + (vez == i and 1 or 0)) then
			f.espera.Size = ESC(parte / 40, 1)
			f.placa.ImageColor3 = vez == i and Color3.fromRGB(255, 214, 120) or f.cor
		end
		s = math.ceil(s - 0.05)
		if i == #P.fala and mudou("falaS", s) then f.texto.Text = s > 3 and f.nome .. " " .. s or f.nome end -- só a sirene demora o bastante para valer a pena contar
	end
end
--- como está o meu microfone (Shared/MegafoneRegra.microfone) e quanto capta agora (0 a 3): acende com a voz, riscado quando não funciona
function Hud.microfone(como, nivel)
	if not P.microfone then return end
	P.microfoneCorte.Visible = como ~= "ligado"
	P.microfoneAlca.acender(como == "ligado" and (nivel or 0) > 0)
end
--- o que ocupa a tela agora: nil (jogando) | "escondido" | "caido" | "fora" | "cinema" | "lobby" | "cabine"
function Hud.qual() return ocupado end
function Hud.assistir(nome) if P.assistNome then P.assistNome.Text = nome and L("assistindo", { quem = nome }) or L("fugiu_dica") end end

--- respiração: ev = { viu } começa; nil termina
function Hud.respirar(ev)
	respirando = ev
	if not P.respirar then return end
	P.respirar.Visible = ev ~= nil
	if ev then
		P.respTitulo.Text = L(ev.viu and "esc_viu" or "esc_segure")
		P.respTitulo.TextColor3 = ev.viu and C.perigo or C.claro
		P.respDica.Text = ev.viu and "" or L("esc_dica")
	end
end

------------------------------------------------------------------------------------------------------------------- atualização
local CORES = { vivo = C.lampada, escondido = C.escuro, caido = C.perigo, morto = C.tintaFraca, fugiu = C.visor, espera = C.tintaFraca }
--- 10 Hz: lê atributos e resumo
function Hud.atualizar()
	if not P.objetivo then return end
	local res, eu = Estado.resumo, Estado.eu
	local cap, rod = res and res.capitulo, res and res.rodada
	local fase = rod and rod.fase
	local texto = L(Estado.modo == "LOBBY" and "lb_boasvindas" or "obj_espera")
	if cap and (fase == "JOGANDO" or fase == "INTRO") then
		local f = {}
		for i, z in ipairs(cap.faltam or {}) do f[i] = L("zona_" .. z) end -- onde ainda falta procurar
		texto = L(cap.texto, { a = cap.a, b = cap.b, f = table.concat(f, "\n") })
	end
	if mudou("objetivo", texto) then
		P.objTitulo.Text, P.objetivo.Text = L("obj_titulo"), texto
		Toque.linhas(r, select(2, texto:gsub("\n", "")) + 1)
		por(P.etiqueta, r.etiqueta)
		if P.radar then por(P.radar, r.radar) end
		if P.loja then por(P.loja, r.loja) end
		arrumarAvisos()
		P.etiquetaPapel.Rotation = -5
		S.animar(P.etiquetaPapel, { Rotation = -0.8 }, 0.6, Enum.EasingStyle.Elastic)
	end
	local ch = eu.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if hrp then P.andar.apontar(math.floor(math.clamp((hrp.Position.Y - 3 + 14) / 28, 0, 1) * 40 + 0.5) / 40, 0.35) end
	-- lanterna
	local bat, ligada, reservas = Estado.meu("Bateria", 100), Estado.meu("Lanterna", false), Estado.meu("Baterias", 0) + Estado.meu("Saldo_pilhas", 0)
	local cheias = math.ceil(bat / 20 - 0.01)
	if mudou("bateria", cheias * 100 + (ligada and 50 or 0) + reservas) then
		for i, c in ipairs(P.celulas) do
			c.BackgroundColor3 = i <= cheias and (cheias <= 1 and C.perigo or ligada and C.lampada or C.latao) or C.escuro
			c.BackgroundTransparency = i <= cheias and 0 or 0.6
		end
		P.reservas.Text = reservas > 0 and "+" .. reservas or ""
		if P.botoes.lanterna then P.botoes.lanterna.alca.acender(ligada) end
	end
	if P.botoes.bateria then P.botoes.bateria.botao.Visible = ocupado == nil and reservas > 0 and bat <= 60 end
	if P.botoes.agachar then P.botoes.agachar.alca.acender(Estado.meu("Agachado", false)) end
	if P.botoes.correr then P.botoes.correr.alca.acender(Hud.querCorrer == true) end
	if Estado.toque then vestirPulo() end
	-- vida e colegas
	local vida = Estado.meu("Vida", 100)
	P.vidaTrilho.Visible = vida > 0 and vida < Config.JOGADOR.VIDA_MAX
	P.vida.Size = ESC(math.clamp(vida / Config.JOGADOR.VIDA_MAX, 0, 1), 1)
	local i = 0
	for _, j in ipairs(rod and rod.jogadores or {}) do
		local p = Players:GetPlayerByUserId(j.id)
		if j.id ~= eu.UserId and p and i < 3 then
			i = i + 1
			local l = P.linhas[i]
			l.base.Visible = ocupado ~= "cinema" and not P.frases.Visible and i * Toque.LINHA_EQUIPE * k <= r.equipe.h + 1
			l.nome.Text = p.DisplayName .. (j.estado == "caido" and j.ate and "  " .. math.max(0, math.ceil(j.ate - Estado.agora())) .. "s" or "")
			l.nome.TextTransparency = (j.estado == "morto" or j.estado == "escondido") and 0.5 or 0
			l.nome.TextColor3 = j.estado == "caido" and Color3.fromRGB(240, 130, 110) or C.papel
			l.marca.BackgroundColor3 = CORES[j.estado] or C.tintaFraca
		end
	end
	for n = i + 1, 3 do P.linhas[n].base.Visible = false end
	if ocupado == "caido" then
		local mim, todos = Estado.naRodada(), (rod and rod.n or 1) > 1
		local ultima, volta = rod and rod.ultimaAte, mim and mim.volta
		local ate = volta or ultima or eu:GetAttribute("CaidoAte")
		local s = ate and math.max(0, math.ceil(ate - Estado.agora())) or 0
		P.caidoTitulo.Text = L(ultima and not volta and todos and "of_ultima" or "caido")
		P.caidoDica.Text = L(volta and (Estado.tenho("renascer") and "of_infinito" or "caido_so") or ultima and "of_ultima_d" or todos and "caido_dica" or "caido_so", { a = s })
		local y = Hud.caidoY()
		P.caidoTitulo.Position, P.caidoDica.Position = UDim2.new(0.5, 0, 0, y), UDim2.new(0.5, 0, 0, y + 46 * k)
	end
	-- alavanca do portão: a placa vira medidor
	if cap and cap.alavanca == eu.UserId and cap.portao < 1 then
		if not P.usar.Visible or mudou("portao", cap.portao) then
			mostrarUsar(Estado.painel == nil)
			P.usarAcao.Text, P.usarObjeto.Text = L("fuga_segura", { a = math.floor(cap.portao * 100) }), L("bt_soltar")
			P.usarTecla.Visible, P.usarSimbolo.Visible = not Estado.toque, Estado.toque
			P.usarCheio.Size = ESC(cap.portao, 1)
		end
		Hud.alavanca = true
	elseif Hud.alavanca then
		Hud.alavanca = false
		Hud.mostrarPrompt(Hud.prompt)
	end
end

--- cada quadro: fôlego liso, avisos que saem, bordas, ar. o = { perigo (0..1), ar }
function Hud.passo(dt, o)
	if not P.folego then return end
	local agora = os.clock()
	local f = Estado.meu("Folego", 100) / Config.JOGADOR.FOLEGO_MAX
	ultimo.folego = (ultimo.folego or f) + (f - (ultimo.folego or f)) * math.min(1, dt * 10)
	P.folego.Size = ESC(math.clamp(ultimo.folego, 0, 1), 1)
	if mudou("folegoBaixo", f < 0.25) then P.folego.BackgroundColor3 = f < 0.25 and C.perigo or C.papel end
	if Hud.prompt and segurando and (Hud.prompt.segurar or 0) > 0 then progresso = math.min(1, progresso + dt / Hud.prompt.segurar) else progresso = math.max(0, progresso - dt * 4) end
	if not Hud.alavanca and P.usar.Visible then P.usarCheio.Size = ESC(progresso, 1) end
	for i = #avisos, 1, -1 do
		local a = avisos[i]
		if agora > a.ate then
			table.remove(avisos, i)
			S.animar(a.base, { Position = OFF(-r.avisos.w - 20, a.base.Position.Y.Offset) }, 0.3)
			task.delay(0.35, function() a.base:Destroy() end)
		end
	end
	if legendaAte > 0 and agora > legendaAte then
		legendaAte = 0
		S.animar(P.legenda, { TextTransparency = 1, BackgroundTransparency = 1 }, 0.4)
	end
	if tituloAte > 0 and agora > tituloAte then
		tituloAte = 0
		S.animar(P.titulo, { TextTransparency = 1 }, 0.7)
		S.animar(P.subtitulo, { TextTransparency = 1 }, 0.5)
		S.animar(P.tituloFundo, { BackgroundTransparency = 1 }, 0.7)
	end
	ultimo.dano = math.max(0, (ultimo.dano or 0) - dt * 0.8)
	P.perigo.forca(math.max(o.perigo or 0, ultimo.dano, ocupado == "caido" and 0.7 or 0))
	P.sombra.forca(P.respirar.Visible and 0.95 or (ocupado == "escondido" and 0.55 or 0.12))
	if P.respirar.Visible then P.ar.Size = ESC(math.clamp((o.ar or 100) / 100, 0, 1), 1) end
end

local mostrarTudo = true
--- esconde o HUD inteiro (menu, conta final) ou só as peças (painel aberto: as bordas e o escuro continuam)
function Hud.visivel(sim)
	if sim ~= nil then mostrarTudo = sim end
	if not gui then return end
	gui.Enabled = mostrarTudo and Estado.painel == nil and not Estado.tapado
	cheia.Enabled = mostrarTudo and not Estado.tapado
end
Estado.ouvir("painel", function() Hud.visivel() end)
function Hud.telas() return gui, cheia end
function Hud.retangulos() return r end
function Hud.inset() return GuiService:GetGuiInset() end

return Hud
