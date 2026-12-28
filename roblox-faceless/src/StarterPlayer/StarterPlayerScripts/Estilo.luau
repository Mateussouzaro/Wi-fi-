-- Estilo: a cara do Hotel Blackwood na tela (Story: FACELESS-SISTEMAS). Tudo é objeto da recepção: placa de latão gravada, papel datilografado,
-- papel de parede vinho, botão redondo e mostrador de andar do elevador. Os desenhos são feitos de Frames; as texturas, da biblioteca do hotel.
local S = {}
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Materiais = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Materiais"))
local C3 = Color3.fromRGB

S.C = { latao = C3(206, 164, 92), claro = C3(246, 216, 148), escuro = C3(92, 64, 32), papel = C3(232, 218, 186), papelVelho = C3(198, 178, 140), tinta = C3(38, 26, 22), tintaFraca = C3(112, 88, 68),
	vinho = C3(110, 26, 40), vinhoEscuro = C3(42, 13, 19), noite = C3(12, 9, 11), lampada = C3(255, 198, 112), visor = C3(158, 236, 170), perigo = C3(206, 52, 42), branco = C3(255, 255, 255) }
S.F = { titulo = Enum.Font.Bodoni, placa = Enum.Font.JosefinSans, maquina = Enum.Font.SpecialElite, mao = Enum.Font.IndieFlower, visor = Enum.Font.RobotoMono }
local C, F = S.C, S.F

local function textura(chave)
	local m = Materiais.materiais[chave]
	return m and m.cor and ("rbxassetid://" .. string.format("%.0f", m.cor)) or ""
end
S.textura = textura

local PADRAO = {
	Frame = { BorderSizePixel = 0, BackgroundColor3 = C.branco }, TextLabel = { BorderSizePixel = 0, BackgroundTransparency = 1, Font = F.placa, TextColor3 = C.papel, TextSize = 16 },
	TextButton = { BorderSizePixel = 0, AutoButtonColor = false, Font = F.placa, TextColor3 = C.tinta, TextSize = 16, Text = "" }, ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
	ScrollingFrame = { BorderSizePixel = 0, BackgroundTransparency = 1, ScrollBarThickness = 5, ScrollBarImageColor3 = C.escuro }, CanvasGroup = { BorderSizePixel = 0, BackgroundTransparency = 1 },
}
--- cria um objeto com propriedades; filhos entram na ordem
function S.novo(classe, pai, props, filhos)
	local o = Instance.new(classe)
	for k, v in pairs(PADRAO[classe] or {}) do o[k] = v end
	for k, v in pairs(props or {}) do o[k] = v end
	for _, f in ipairs(filhos or {}) do f.Parent = o end
	o.Parent = pai
	return o
end
local novo = S.novo
local function U(x, xo, y, yo) return UDim2.new(x, xo, y, yo) end

function S.canto(o, px, esc) return novo("UICorner", o, { CornerRadius = UDim.new(esc or 0, px or 0) }) end
function S.contorno(o, cor, t, transp) return novo("UIStroke", o, { Color = cor, Thickness = t or 1, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
function S.degrade(o, a, b, graus, meio)
	local cor = meio and ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, meio), ColorSequenceKeypoint.new(1, b) }) or ColorSequence.new(a, b)
	return novo("UIGradient", o, { Color = cor, Rotation = graus or 90 })
end
--- anima propriedades (TweenService); devolve o Tween
function S.animar(o, props, s, estilo, dir)
	local t = TweenService:Create(o, TweenInfo.new(s or 0.25, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

--- texto simples: o = { texto, fonte, tam, cor, x (alinhamento), quebra, ... props }
function S.texto(pai, texto, props)
	local o = { Text = texto, Size = UDim2.fromScale(1, 1) }
	for k, v in pairs(props or {}) do o[k] = v end
	return novo("TextLabel", pai, o)
end

local function parafuso(pai, x, y, s, giro)
	local p = novo("Frame", pai, { Name = "Parafuso", AnchorPoint = Vector2.new(0.5, 0.5), Position = U(x, x == 0 and s or -s, y, y == 0 and s or -s), Size = UDim2.fromOffset(s, s), BackgroundColor3 = C.claro, ZIndex = 3 })
	S.canto(p, 0, 0.5)
	S.degrade(p, C3(255, 255, 255), C3(110, 96, 78), 60)
	novo("Frame", p, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = U(0.8, 0, 0, math.max(1, s * 0.18)), Rotation = giro, BackgroundColor3 = C.escuro, ZIndex = 3 })
end

--- placa de latão com parafusos; o = { parafusos = 0 | 2 | 4, canto, props }
function S.placa(pai, props, o)
	o = o or {}
	local p = novo("ImageLabel", pai, { Image = textura("latao"), ScaleType = Enum.ScaleType.Crop, BackgroundTransparency = 0, BackgroundColor3 = C3(214, 172, 100), ImageColor3 = C3(255, 236, 196), ImageTransparency = 0.72 })
	for k, v in pairs(props or {}) do p[k] = v end
	S.canto(p, o.canto or 4)
	S.degrade(p, C3(255, 252, 240), C3(168, 146, 116), 90, C3(226, 212, 188))
	S.contorno(p, C3(34, 22, 14), 1.5, 0.1)
	local n, s = o.parafusos or 0, o.tamParafuso or 7
	if n >= 2 then
		parafuso(p, 0, n == 4 and 0 or 0.5, s, 35)
		parafuso(p, 1, n == 4 and 0 or 0.5, s, 80)
	end
	if n == 4 then
		parafuso(p, 0, 1, s, 110)
		parafuso(p, 1, 1, s, 15)
	end
	if n == 2 then
		for _, f in ipairs(p:GetChildren()) do if f.Name == "Parafuso" then f.Position = U(f.Position.X.Scale, f.Position.X.Offset, 0.5, 0) end end
	end
	return p
end

--- folha de papel do hotel
function S.papel(pai, props, giro)
	local p = novo("ImageLabel", pai, { Image = textura("papel_velho"), ScaleType = Enum.ScaleType.Crop, BackgroundTransparency = 0, BackgroundColor3 = C.papel, ImageColor3 = C3(255, 248, 230), ImageTransparency = 0.28, Rotation = giro or 0 })
	for k, v in pairs(props or {}) do p[k] = v end
	S.canto(p, 2)
	S.contorno(p, C3(74, 52, 34), 1, 0.35)
	return p
end

--- papel de parede vinho escurecido nas bordas (fundo dos menus)
function S.parede(pai, props)
	local p = novo("ImageLabel", pai, { Size = UDim2.fromScale(1, 1), Image = textura("papel_vinho"), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(300, 300), BackgroundTransparency = 0, BackgroundColor3 = C.vinhoEscuro, ImageColor3 = C3(150, 120, 124) })
	for k, v in pairs(props or {}) do p[k] = v end
	return p
end

-- desenhos gravados, em unidades de 0 a 1: { x, y, largura, altura, giro, redondo, só contorno }
local SIMBOLOS = {
	correr = { { 0.28, 0.5, 0.12, 0.62, 24 }, { 0.52, 0.5, 0.12, 0.62, 24 }, { 0.76, 0.5, 0.12, 0.62, 24 } },
	agachar = { { 0.34, 0.4, 0.5, 0.12, 42 }, { 0.66, 0.4, 0.5, 0.12, -42 }, { 0.5, 0.82, 0.76, 0.1, 0 } },
	pular = { { 0.34, 0.5, 0.5, 0.12, -42 }, { 0.66, 0.5, 0.5, 0.12, 42 }, { 0.5, 0.88, 0.76, 0.1, 0 } },
	lanterna = { { 0.5, 0.6, 0.34, 0.34, 0, 0.5 }, { 0.5, 0.2, 0.1, 0.24, 0 }, { 0.17, 0.34, 0.1, 0.24, -52 }, { 0.83, 0.34, 0.1, 0.24, 52 } },
	bateria = { { 0.46, 0.5, 0.72, 0.46, 0, 0.12, true }, { 0.9, 0.5, 0.1, 0.24, 0 }, { 0.3, 0.5, 0.14, 0.26, 0 }, { 0.52, 0.5, 0.14, 0.26, 0 } },
	usar = { { 0.5, 0.5, 0.72, 0.72, 0, 0.5, true }, { 0.5, 0.5, 0.3, 0.3, 0, 0.5 } },
	sair = { { 0.4, 0.5, 0.56, 0.12, 0 }, { 0.66, 0.36, 0.38, 0.12, 45 }, { 0.66, 0.64, 0.38, 0.12, -45 } },
	menu = { { 0.5, 0.26, 0.66, 0.1, 0 }, { 0.5, 0.5, 0.66, 0.1, 0 }, { 0.5, 0.74, 0.66, 0.1, 0 } },
	fechar = { { 0.5, 0.5, 0.8, 0.12, 45 }, { 0.5, 0.5, 0.8, 0.12, -45 } },
	susto = { { 0.5, 0.19, 0.25, 0.38, 0, 0.5 }, { 0.795, 0.404, 0.25, 0.38, 72, 0.5 }, { 0.682, 0.751, 0.25, 0.38, 144, 0.5 }, { 0.318, 0.751, 0.25, 0.38, 216, 0.5 }, { 0.205, 0.404, 0.25, 0.38, 288, 0.5 } }, -- o rosto dele aberto
	microfone = { { 0.5, 0.29, 0.34, 0.56, 0, 0.5 }, { 0.2, 0.44, 0.09, 0.27, 0, 0.5 }, { 0.23, 0.588, 0.22, 0.09, 62.4, 0.5 }, { 0.32, 0.672, 0.222, 0.09, 24.6, 0.5 }, { 0.5, 0.7, 0.33, 0.09, 0, 0.5 }, { 0.68, 0.672, 0.222, 0.09, -24.6, 0.5 }, { 0.77, 0.588, 0.22, 0.09, -62.4, 0.5 }, { 0.8, 0.44, 0.09, 0.27, 0, 0.5 }, { 0.5, 0.82, 0.09, 0.2, 0 }, { 0.5, 0.93, 0.44, 0.09, 0, 0.5 } },
	megafone = { { 0.1, 0.42, 0.14, 0.26, 0, 0.3 }, { 0.22, 0.42, 0.2, 0.3, 0 }, { 0.42, 0.42, 0.2, 0.45, 0 }, { 0.62, 0.42, 0.2, 0.6, 0 }, { 0.438, 0.202, 0.643, 0.1, -20.97 }, { 0.438, 0.638, 0.643, 0.1, 20.97 }, { 0.78, 0.42, 0.11, 0.9, 0, 0.45 }, { 0.3, 0.78, 0.13, 0.36, 12, 0.2 } }, -- corneta (o miolo em degraus some atrás das duas bordas inclinadas), aro e cabo
	corte = { { 0.5, 0.5, 1.12, 0.11, -45 } }, -- risco por cima: desligado
	acima = { { 0.3, 0.52, 0.62, 0.2, -45 }, { 0.7, 0.52, 0.62, 0.2, 45 } }, sacola = { { 0.5, 0.62, 0.78, 0.62, 0, 0.12 }, { 0.5, 0.3, 0.4, 0.42, 0, 0.5, true } },
	pessoa = { { 0.5, 0.25, 0.36, 0.4, 0, 0.5 }, { 0.5, 0.78, 0.76, 0.5, 0, 0.35 } },
	antes = { { 0.42, 0.36, 0.44, 0.12, -45 }, { 0.42, 0.64, 0.44, 0.12, 45 } }, depois = { { 0.58, 0.36, 0.44, 0.12, 45 }, { 0.58, 0.64, 0.44, 0.12, -45 } },
}
--- desenho simples gravado na peça
function S.simbolo(pai, nome, cor, props)
	local g = novo("Frame", pai, { Name = "Simbolo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5) })
	for k, v in pairs(props or {}) do g[k] = v end
	for _, d in ipairs(SIMBOLOS[nome] or {}) do
		local f = novo("Frame", g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(d[3], d[4]), Rotation = d[5], BackgroundColor3 = cor, BackgroundTransparency = d[7] and 1 or 0, ZIndex = g.ZIndex })
		if d[6] then S.canto(f, 0, d[6]) end
		if d[7] then S.contorno(f, cor, 2) end
	end
	return g
end
S.SIMBOLOS = SIMBOLOS

--- botão redondo do elevador: aro, disco e gravação. o = { simbolo, texto, tamTexto, cor (do disco), tinta (da gravação) } -> botão, { disco, texto, acender(sim) }
function S.redondo(pai, props, o)
	o = o or {}
	local b = novo("TextButton", pai, { BackgroundColor3 = C.latao })
	for k, v in pairs(props or {}) do b[k] = v end
	S.canto(b, 0, 0.5)
	S.degrade(b, C3(255, 244, 214), C3(92, 72, 48), 90)
	local aro = S.contorno(b, C3(30, 20, 14), 2, 0.05)
	local d = novo("Frame", b, { Name = "Disco", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), BackgroundColor3 = C.latao })
	S.canto(d, 0, 0.5)
	S.degrade(d, C3(170, 148, 116), C3(255, 246, 222), 90)
	local tinta = o.tinta or C3(58, 38, 24)
	if o.simbolo then S.simbolo(d, o.simbolo, tinta, { Position = UDim2.fromScale(0.5, o.texto and 0.38 or 0.5), Size = o.texto and UDim2.fromScale(0.36, 0.36) or UDim2.fromScale(0.5, 0.5), ZIndex = 2 }) end
	local t
	if o.texto then t = S.texto(d, o.texto, { Name = "Rotulo", Position = UDim2.fromScale(0, o.simbolo and 0.6 or 0), Size = UDim2.fromScale(1, o.simbolo and 0.3 or 1), TextSize = o.tamTexto or 11, TextColor3 = tinta, Font = o.fonte or F.placa, ZIndex = 2 }) end
	local alca = { disco = d, texto = t, aceso = nil }
	function alca.acender(sim)
		if alca.aceso == sim then return end
		alca.aceso = sim
		aro.Color = sim and C.lampada or C3(30, 20, 14)
		d.BackgroundColor3 = sim and C3(255, 206, 122) or o.cor or C.latao
	end
	alca.acender(false)
	return b, alca
end

--- chamado a cada botão apertado (Som toca o clique)
S.aoClicar = function() end
local selo -- contorno de quem navega com o controle
local function selecao()
	if not selo then
		selo = novo("Frame", nil, { Name = "Selecao", BackgroundTransparency = 1, Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3) })
		S.canto(selo, 6)
		S.contorno(selo, C.lampada, 3)
	end
	return selo
end
--- liga um botão: clique com som, retorno visual e contorno para o controle
function S.ligar(b, fn, alvo)
	alvo = alvo or b
	b.SelectionImageObject = selecao()
	local base = alvo.Position
	local function mover(y) alvo.Position = base + UDim2.fromOffset(0, y) end
	b.MouseButton1Down:Connect(function() mover(1.5) end)
	b.MouseButton1Up:Connect(function() mover(0) end)
	b.MouseLeave:Connect(function() mover(0) end)
	b.Activated:Connect(function()
		mover(0)
		S.aoClicar()
		fn()
	end)
	return b
end
--- placa de latão que se aperta. o = { tam, fonte, cor, alinhar, parafusos } -> TextButton, placa, texto
function S.botao(pai, props, texto, fn, o)
	o = o or {}
	local p = S.placa(pai, props, { parafusos = o.parafusos or 0, canto = o.canto or 5, tamParafuso = 6 })
	local t = S.texto(p, texto, { Name = "Texto", Position = UDim2.fromOffset(o.margem or 8, 0), Size = UDim2.new(1, -2 * (o.margem or 8), 1, 0), TextSize = o.tam or 17, Font = o.fonte or F.placa, TextColor3 = C.tinta, TextWrapped = o.quebra == true, TextXAlignment = o.alinhar or Enum.TextXAlignment.Center })
	local b = novo("TextButton", p, { Name = "Botao", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	S.ligar(b, fn, p)
	return b, p, t
end

--- mostrador de andar do elevador: meia-lua com marcas e ponteiro. o = { marcas = { "S", "T", "1" }, tam (largura), cor } -> { base, apontar(0..1, s), marcas }
function S.mostrador(pai, props, o)
	local w = o.tam
	local base = novo("Frame", pai, { Name = "Mostrador", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, w * 0.56) })
	for k, v in pairs(props or {}) do base[k] = v end
	local r, cy = w * 0.5, w * 0.5
	local cx = w / 2
	local n, rot = #o.marcas, {}
	local function anel(raio, esp, cor, passo)
		for a = -84, 84, passo do
			local rad = math.rad(a)
			novo("Frame", base, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + math.sin(rad) * raio, cy - math.cos(rad) * raio), Size = UDim2.fromOffset(raio * math.rad(passo) + 1.5, esp), Rotation = a, BackgroundColor3 = cor })
		end
	end
	anel(r * 0.96, math.max(2, w * 0.03), C.latao, 12)
	for i = 0, (n - 1) * 4 do -- riscos entre os andares
		local a = math.rad(-66 + 132 * i / ((n - 1) * 4))
		local grande = i % 4 == 0
		novo("Frame", base, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + math.sin(a) * r * 0.86, cy - math.cos(a) * r * 0.86), Size = UDim2.fromOffset(grande and 2 or 1, w * (grande and 0.07 or 0.04)), Rotation = math.deg(a), BackgroundColor3 = grande and C.claro or C.latao, BackgroundTransparency = grande and 0 or 0.4 })
	end
	for i, m in ipairs(o.marcas) do
		local a = math.rad(-66 + 132 * (i - 1) / (n - 1))
		rot[i] = S.texto(base, m, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + math.sin(a) * r * 0.68, cy - math.cos(a) * r * 0.68), Size = UDim2.fromOffset(w * 0.2, w * 0.2), TextSize = w * 0.15, Font = F.titulo, TextColor3 = C.claro })
	end
	local eixo = novo("Frame", base, { Name = "Ponteiro", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(4, r * 1.5), BackgroundTransparency = 1, Rotation = -66, ZIndex = 3 })
	novo("Frame", eixo, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.16), Size = U(0, math.max(2, w * 0.022), 0.36, 0), BackgroundColor3 = C.perigo, ZIndex = 3 })
	local pino = novo("Frame", base, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w * 0.1, w * 0.1), BackgroundColor3 = C.claro, ZIndex = 4 })
	S.canto(pino, 0, 0.5)
	local alca = { base = base, marcas = rot, onde = nil }
	function alca.apontar(t, s)
		if alca.onde == t then return end
		alca.onde = t
		local giro = -66 + 132 * math.clamp(t, 0, 1)
		if s == 0 then eixo.Rotation = giro else S.animar(eixo, { Rotation = giro }, s or 0.9, Enum.EasingStyle.Back) end
	end
	return alca
end

--- bordas que escurecem ou avermelham: { base, cor(Color3), forca(0..1) }
function S.bordas(pai, cor)
	local g = novo("Frame", pai, { Name = "Bordas", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local l = {}
	for _, d in ipairs({ { 0, 0, 1, 0.42, 90 }, { 0, 0.58, 1, 0.42, 270 }, { 0, 0, 0.36, 1, 0 }, { 0.64, 0, 0.36, 1, 180 } }) do
		local f = novo("Frame", g, { Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(d[3], d[4]), BackgroundColor3 = cor, BackgroundTransparency = 1 })
		novo("UIGradient", f, { Rotation = d[5], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.62), NumberSequenceKeypoint.new(1, 1) }) })
		table.insert(l, f)
	end
	local alca = { base = g, valor = 0 }
	function alca.cor(c) for _, f in ipairs(l) do f.BackgroundColor3 = c end end
	function alca.forca(v)
		v = math.clamp(v, 0, 1)
		if math.abs(v - alca.valor) < 0.004 and v ~= 0 then return end
		alca.valor = v
		g.Visible = v > 0.004
		for _, f in ipairs(l) do f.BackgroundTransparency = 1 - v end
	end
	alca.forca(0)
	return alca
end

--- largura de um texto de uma linha em pixels
function S.largura(texto, tam, fonte)
	local ok, v = pcall(function() return TextService:GetTextSize(texto, tam, fonte, Vector2.new(4000, 200)).X end)
	return ok and v or (utf8.len(texto) or #texto) * tam * 0.52
end

--- linha de conta: rótulo, pontinhos e valor à direita (ficha, nota do hotel). w = largura da linha
function S.conta(pai, rotulo, valor, w, props)
	local l = novo("Frame", pai, { BackgroundTransparency = 1, Size = UDim2.fromOffset(w, 22) })
	for k, v in pairs(props or {}) do l[k] = v end
	local tam = l.Size.Y.Offset * 0.68
	local a, b = S.largura(rotulo, tam, F.maquina) + 6, S.largura(valor, tam, F.maquina) + 6
	local p = novo("Frame", l, { Name = "Pontos", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(a, 0), Size = U(0, math.max(0, w - a - b), 1, 0) })
	S.texto(p, string.rep(". ", 90), { Size = U(0, 1200, 1, 0), TextSize = tam * 0.9, Font = F.maquina, TextColor3 = C.tintaFraca, TextTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Left })
	local ra = S.texto(l, rotulo, { TextSize = tam, Font = F.maquina, TextColor3 = C.tinta, TextXAlignment = Enum.TextXAlignment.Left })
	local rb = S.texto(l, valor, { TextSize = tam, Font = F.maquina, TextColor3 = C.tinta, TextXAlignment = Enum.TextXAlignment.Right })
	return l, ra, rb
end

--- escala um grupo inteiro (UIScale) sem perder a área: o conteúdo é desenhado em unidades de 800 x 360
function S.escalado(pai, k, props)
	local g = novo("Frame", pai, { BackgroundTransparency = 1, Size = UDim2.fromScale(1 / k, 1 / k) })
	for p, v in pairs(props or {}) do g[p] = v end
	local e = novo("UIScale", g, { Scale = k })
	return g, function(n)
		e.Scale = n
		g.Size = UDim2.fromScale(1 / n, 1 / n)
	end
end

--- tela cheia (ScreenGui) do jogo
function S.tela(nome, ordem, opts)
	opts = opts or {}
	return novo("ScreenGui", game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), { Name = nome, DisplayOrder = ordem, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, AutoLocalize = false,
		ScreenInsets = opts.cheia and Enum.ScreenInsets.None or Enum.ScreenInsets.CoreUISafeInsets, Enabled = opts.ligada ~= false })
end

return S
