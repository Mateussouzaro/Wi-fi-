-- Estilo: a cara do LAST BUS na tela (Story: LASTBUS-INTERFACE). Tudo é objeto da viagem: letreiro de LED do ônibus, placa verde de rodovia,
-- placa amarela de perigo, passagem de papel e botões do painel. Ícones próprios num atlas (tools/interface/icones.py).
local S = {}
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ids = require(Shared:WaitForChild("Ids"))
local Icones = require(Shared:WaitForChild("Icones"))
local C3 = Color3.fromRGB

S.C = { creme = C3(239, 231, 209), papel = C3(246, 239, 220), papelSombra = C3(214, 203, 174), petroleo = C3(31, 90, 98), petroleoEscuro = C3(17, 50, 56), petroleoClaro = C3(58, 134, 142),
	laranja = C3(238, 158, 42), terracota = C3(214, 84, 44), led = C3(255, 190, 70), ledFraco = C3(96, 66, 26), visor = C3(17, 19, 21), verde = C3(24, 104, 66), verdeEscuro = C3(14, 66, 42),
	amarelo = C3(250, 200, 40), preto = C3(18, 20, 22), tinta = C3(34, 38, 40), tintaFraca = C3(104, 100, 88), branco = C3(255, 255, 255), perigo = C3(222, 56, 40), bom = C3(98, 196, 116), agua = C3(86, 176, 226) }
S.F = { placa = Enum.Font.Highway, led = Enum.Font.Arcade, texto = Enum.Font.Oswald }
local C, F = S.C, S.F

--- "rbxassetid://..." de uma imagem do jogo ("" se ainda não existe).
function S.imagem(nome)
	local id = Ids.imagens and Ids.imagens[nome]
	return id and id > 0 and ("rbxassetid://" .. string.format("%.0f", id)) or ""
end
--- 0xRRGGBB -> Color3
function S.hex(n) return C3(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256) end

local PADRAO = {
	Frame = { BorderSizePixel = 0, BackgroundColor3 = C.branco }, TextLabel = { BorderSizePixel = 0, BackgroundTransparency = 1, Font = F.texto, TextColor3 = C.papel, TextSize = 16 },
	TextButton = { BorderSizePixel = 0, AutoButtonColor = false, Font = F.texto, TextColor3 = C.tinta, TextSize = 16, Text = "" }, ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
	ScrollingFrame = { BorderSizePixel = 0, BackgroundTransparency = 1, ScrollBarThickness = 5, ScrollBarImageColor3 = C.petroleo }, CanvasGroup = { BorderSizePixel = 0, BackgroundTransparency = 1 },
}
--- Cria um objeto com propriedades.
function S.novo(classe, pai, props)
	local o = Instance.new(classe)
	for k, v in pairs(PADRAO[classe] or {}) do o[k] = v end
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = pai
	return o
end
local novo = S.novo

function S.canto(o, px, esc) return novo("UICorner", o, { CornerRadius = UDim.new(esc or 0, px or 0) }) end
function S.contorno(o, cor, t, transp) return novo("UIStroke", o, { Color = cor, Thickness = t or 1, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
function S.degrade(o, a, b, graus) return novo("UIGradient", o, { Color = ColorSequence.new(a, b), Rotation = graus or 90 }) end
--- Anima propriedades (TweenService); devolve o Tween.
function S.animar(o, props, s, estilo, dir)
	local t = TweenService:Create(o, TweenInfo.new(s or 0.22, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

function S.texto(pai, texto, props)
	local o = { Text = texto, Size = UDim2.fromScale(1, 1) }
	for k, v in pairs(props or {}) do o[k] = v end
	return novo("TextLabel", pai, o)
end
--- Texto com contorno escuro, para ler em cima do jogo.
function S.legivel(rotulo, t, transp)
	return novo("UIStroke", rotulo, { Color = C.preto, Thickness = t or 1.5, Transparency = transp or 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

--- Ícone do atlas, pintado de cor.
function S.icone(pai, nome, cor, props)
	local q = Icones[nome] or Icones.mao
	local i = novo("ImageLabel", pai, { Name = "Icone", Image = S.imagem("icones" .. (q[3] or "")), ImageRectOffset = Vector2.new(q[1] * 128, q[2] * 128), ImageRectSize = Vector2.new(128, 128), ImageColor3 = cor or C.branco,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), ScaleType = Enum.ScaleType.Fit })
	for k, v in pairs(props or {}) do i[k] = v end
	return i
end
function S.trocarIcone(i, nome)
	local q = Icones[nome] or Icones.mao
	local img = S.imagem("icones" .. (q[3] or "")) -- a partir do 65º, o ícone mora na segunda folha
	if i.Image ~= img then i.Image = img end
	i.ImageRectOffset = Vector2.new(q[1] * 128, q[2] * 128)
end
--- Retrato de um sobrevivente (folhas retratos e retratos2: boca fechada e falando). -> imagem, function(falando)
function S.retrato(pai, id, props)
	local q = Icones._retratos[id]
	local i = novo("ImageLabel", pai, { Name = "Retrato", Image = S.imagem("retratos"), ImageRectOffset = Vector2.new(q[1] * 256, q[2] * 256), ImageRectSize = Vector2.new(256, 256), ScaleType = Enum.ScaleType.Fit })
	for k, v in pairs(props or {}) do i[k] = v end
	return i, function(fala) i.Image = S.imagem(fala and "retratos2" or "retratos") end
end

-- objetos da viagem ---------------------------------------------------------------------------------------------------------
--- Placa verde de rodovia, com o filete branco por dentro.
function S.placa(pai, props, cor)
	local p = novo("Frame", pai, { BackgroundColor3 = cor or C.verde })
	for k, v in pairs(props or {}) do p[k] = v end
	S.canto(p, 7)
	S.degrade(p, C3(255, 255, 255), C3(196, 206, 200))
	local f = novo("Frame", p, { Name = "Filete", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6) })
	S.canto(f, 5)
	S.contorno(f, C.papel, 1.5)
	return p
end

--- Visor de LED: caixa preta, texto âmbar e a grade de pontos por cima. -> caixa, texto
function S.led(pai, props, texto, tam, cor)
	local p = novo("Frame", pai, { BackgroundColor3 = C.visor })
	for k, v in pairs(props or {}) do p[k] = v end
	S.canto(p, 4)
	S.contorno(p, C3(70, 74, 76), 1.5)
	local t = S.texto(p, texto or "", { Name = "Texto", Font = F.led, TextSize = tam or 12, TextColor3 = cor or C.led, ZIndex = 2 })
	local passo = math.max(2, (tam or 12) / 8)
	novo("ImageLabel", p, { Name = "Grade", Image = S.imagem("led"), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(passo * 8, passo * 8), Size = UDim2.fromScale(1, 1), ImageTransparency = 0.55, ZIndex = 3 })
	return p, t
end

--- Folha de passagem: papel creme com a faixa do ônibus em cima. o = { faixa = altura, titulo, icone, recuo = espaço antes do título }
function S.passagem(pai, props, o)
	o = o or {}
	local p = novo("Frame", pai, { BackgroundColor3 = C.papel, Active = true })
	for k, v in pairs(props or {}) do p[k] = v end
	S.canto(p, 10)
	S.contorno(p, C.petroleoEscuro, 2)
	local h = o.faixa or 38
	local f = novo("Frame", p, { Name = "Faixa", BackgroundColor3 = C.petroleo, Size = UDim2.new(1, 0, 0, h) })
	S.canto(f, 10)
	novo("Frame", f, { Name = "Base", BackgroundColor3 = C.petroleo, Position = UDim2.new(0, 0, 1, -10), Size = UDim2.new(1, 0, 0, 10) })
	novo("Frame", p, { Name = "Laranja", BackgroundColor3 = C.laranja, Position = UDim2.fromOffset(0, h), Size = UDim2.new(1, 0, 0, 3) })
	local r = o.recuo or 0
	local x = 14 + r
	if o.icone then
		S.icone(f, o.icone, C.papel, { Position = UDim2.fromOffset(14 + r + h * 0.3, h / 2), Size = UDim2.fromOffset(h * 0.62, h * 0.62), ZIndex = 2 })
		x = 20 + r + h * 0.62
	end
	S.texto(f, o.titulo or "", { Name = "Titulo", Font = F.placa, TextSize = h * 0.54, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 50, 1, 0), ZIndex = 2 })
	return p, f
end

--- Barra de medida. -> base, function(0..1, cor)
function S.barra(pai, props, cor)
	local b = novo("Frame", pai, { BackgroundColor3 = C.preto, BackgroundTransparency = 0.35 })
	for k, v in pairs(props or {}) do b[k] = v end
	S.canto(b, 0, 0.5)
	local c = novo("Frame", b, { Name = "Cheio", BackgroundColor3 = cor or C.bom, Size = UDim2.fromScale(1, 1) })
	S.canto(c, 0, 0.5)
	local antes, corAntes
	return b, function(v, nova)
		v = math.floor(math.clamp(v, 0, 1) * 200 + 0.5) / 200
		if v ~= antes then
			antes = v
			c.Size = UDim2.fromScale(v, 1)
			c.Visible = v > 0.005
		end
		if nova and nova ~= corAntes then
			corAntes = nova
			c.BackgroundColor3 = nova
		end
	end
end

-- botões --------------------------------------------------------------------------------------------------------------------
S.aoClicar = function() end -- Som toca o clique
local selo
local function selecao()
	if not selo then
		selo = novo("Frame", nil, { Name = "Selecao", BackgroundTransparency = 1, Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3) })
		S.canto(selo, 9)
		S.contorno(selo, C.led, 3)
	end
	return selo
end
--- Liga um botão: clique com som, retorno visual e contorno para o controle.
function S.ligar(b, fn, alvo)
	alvo = alvo or b
	b.SelectionImageObject = selecao()
	local base = alvo.Position
	local function mover(y) alvo.Position = base + UDim2.fromOffset(0, y) end
	b.MouseButton1Down:Connect(function() mover(2) end)
	b.MouseButton1Up:Connect(function() mover(0) end)
	b.MouseLeave:Connect(function() mover(0) end)
	b.Activated:Connect(function()
		mover(0)
		S.aoClicar()
		fn()
	end)
	return b
end
--- Botão retangular. o = { cor, tinta, tam, icone, fonte } -> botão, texto
function S.botao(pai, props, texto, fn, o)
	o = o or {}
	local b = novo("TextButton", pai, { BackgroundColor3 = o.cor or C.laranja })
	for k, v in pairs(props or {}) do b[k] = v end
	S.canto(b, 7)
	S.degrade(b, C3(255, 255, 255), C3(214, 208, 200))
	S.contorno(b, C.preto, 1.5, 0.45)
	local tinta = o.tinta or C.tinta
	local x = 6
	if o.icone then
		local h = b.Size.Y.Offset > 0 and b.Size.Y.Offset or 36
		S.icone(b, o.icone, tinta, { Position = UDim2.new(0, 8 + h * 0.3, 0.5, 0), Size = UDim2.fromOffset(h * 0.58, h * 0.58) })
		x = 10 + h * 0.6
	end
	local t = S.texto(b, texto, { Name = "Texto", Font = o.fonte or F.placa, TextSize = o.tam or 17, TextColor3 = tinta, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 6, 1, 0), TextWrapped = true })
	if fn then S.ligar(b, fn) end
	return b, t
end
--- Botão redondo do painel (toque). o = { icone, texto, cor, tinta, tam } -> botão, { acender(sim), icone, texto }
function S.redondo(pai, props, o)
	o = o or {}
	local b = novo("TextButton", pai, { BackgroundColor3 = o.cor or C.petroleoEscuro, BackgroundTransparency = o.transp or 0.22 })
	for k, v in pairs(props or {}) do b[k] = v end
	S.canto(b, o.quadrado or 0, o.quadrado and 0 or 0.5)
	local aro = S.contorno(b, o.aro or C.papel, 2, 0.35)
	local alca = { aro = aro, aceso = nil }
	alca.icone = S.icone(b, o.icone or "mao", o.tinta or C.papel, { Position = UDim2.fromScale(0.5, o.texto and 0.4 or 0.5), Size = o.texto and UDim2.fromScale(0.52, 0.52) or UDim2.fromScale(0.62, 0.62), ZIndex = 2 })
	if o.texto then
		alca.texto = S.texto(b, o.texto, { Name = "Rotulo", Font = o.fonte or F.placa, TextSize = o.tam or 10, TextColor3 = o.tinta or C.papel, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.78), Size = UDim2.new(1, 0, 0, (o.tam or 10) + 2), ZIndex = 2 })
		alca.borda = S.legivel(alca.texto, 1, 0.4)
	end
	function alca.acender(sim, cor)
		if alca.aceso == sim then return end
		alca.aceso = sim
		b.BackgroundColor3 = sim and (cor or C.laranja) or o.cor or C.petroleoEscuro
		b.BackgroundTransparency = sim and 0.05 or o.transp or 0.22
		alca.icone.ImageColor3 = sim and C.tinta or o.tinta or C.papel
		if alca.texto then -- aceso o fundo é claro: letra escura, sem contorno
			alca.texto.TextColor3 = sim and C.tinta or o.tinta or C.papel
			alca.borda.Transparency = sim and 1 or 0.4
		end
		aro.Transparency = sim and 0 or 0.35
	end
	alca.acender(false)
	return b, alca
end

--- Bordas da tela que escurecem ou avermelham: { cor(Color3), forca(0..1) }
function S.bordas(pai, cor)
	local i = novo("ImageLabel", pai, { Name = "Bordas", Image = S.imagem("vinheta"), ImageColor3 = cor, ImageTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
	local alca = { base = i, valor = 0 }
	function alca.cor(c) i.ImageColor3 = c end
	function alca.forca(v)
		v = math.clamp(v, 0, 1)
		if math.abs(v - alca.valor) < 0.004 and v ~= 0 then return end
		alca.valor = v
		i.Visible = v > 0.004
		i.ImageTransparency = 1 - v
	end
	return alca
end

--- Largura de um texto de uma linha em pixels.
function S.largura(texto, tam, fonte)
	local ok, v = pcall(function() return TextService:GetTextSize(texto, tam, fonte, Vector2.new(4000, 200)).X end)
	return ok and v or (utf8.len(texto) or #texto) * tam * 0.55
end
--- Maior tamanho (até tam) em que o texto cabe em `larg`.
function S.caber(texto, tam, fonte, larg, minimo)
	local w = S.largura(texto, tam, fonte)
	if w <= larg then return tam end
	return math.max(minimo or 9, math.floor(tam * larg / w))
end
--- Corta com reticências o que não cabe em `larg` pixels (nome de pessoa pode ter vinte letras largas).
function S.corta(texto, tam, fonte, larg)
	if S.largura(texto, tam, fonte) <= larg then return texto end
	local n = utf8.len(texto) or #texto
	while n > 1 do
		n = n - 1
		local t = string.sub(texto, 1, (utf8.offset(texto, n + 1) or #texto + 1) - 1) .. "…"
		if S.largura(t, tam, fonte) <= larg then return t end
	end
	return "…"
end

--- Tela do jogo. o = { cheia (cobre recortes e a barra do Roblox), ligada }
function S.tela(nome, ordem, o)
	o = o or {}
	return novo("ScreenGui", game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), { Name = nome, DisplayOrder = ordem, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, AutoLocalize = false,
		ScreenInsets = o.cheia and Enum.ScreenInsets.None or Enum.ScreenInsets.DeviceSafeInsets, Enabled = o.ligada ~= false })
end
--- Escala da interface para uma tela de w x h: no dedo ela é desenhada para 800 x 360; no teclado e no controle tudo fica um pouco menor.
function S.escala(w, h, toque) return math.clamp(toque and math.min(w / 800, h / 360) or math.min(w / 980, h / 500), 0.72, toque and 1.7 or 2.6) end
--- Botões do Roblox no alto da tela: onde acaba o lado esquerdo deles e a altura da barra, em unidades de desenho
function S.barraRoblox(k)
	local x0, alt = 0, 0
	pcall(function()
		local r = game:GetService("GuiService").TopbarInset
		if r and r.Max.X > r.Min.X then x0, alt = r.Min.X / k, r.Max.Y / k end
	end)
	return x0, alt
end
--- Grupo escalado que ocupa o pai inteiro -> grupo, largura e altura em unidades de desenho
function S.escalado(pai, w, h, toque)
	local k = S.escala(w, h, toque)
	local g = novo("Frame", pai, { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1 / k, 1 / k) })
	novo("UIScale", g, { Scale = k })
	return g, w / k, h / k, k
end

return S
