-- Identidade visual da interface (etapa E, Story: ROUBE-E). Estilo do banner do dono (design/referencias/categorias.png):
-- painéis azul-escuros com borda neon, faixas inclinadas coloridas com título em itálico pesado, bandeira quadriculada,
-- botões com brilho. Só cria Instances; nenhum texto próprio (todo texto vem de Shared/Textos).
-- Medidas em "pixels de projeto" (tela de celular deitado 640 × 360); a escala real vem de Tema.escalaBase.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local Tema = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

Tema.COR = {
	painel = rgb(14, 22, 56), painel2 = rgb(30, 48, 112), escuro = rgb(7, 10, 28), neon = rgb(0, 200, 255),
	texto = rgb(255, 255, 255), sub = rgb(170, 192, 235), dinheiro = rgb(90, 230, 110), xp = rgb(255, 200, 40),
	verde = rgb(46, 200, 76), azul = rgb(28, 118, 255), vermelho = rgb(238, 46, 66), laranja = rgb(255, 136, 20),
	roxo = rgb(146, 66, 255), ouro = rgb(255, 190, 30), rosa = rgb(255, 64, 160), ciano = rgb(0, 196, 214),
	cinza = rgb(86, 96, 122), linha = rgb(40, 60, 130),
}
Tema.TOQUE = 48 -- lado mínimo de um botão em pixels de projeto (≥ 44 px reais a 640 × 360)
Tema.TOPO = 46 -- faixa de cima reservada ao dinheiro (os painéis começam abaixo)
Tema.MOVIMENTO = true -- falso: sem tweens (preferência de movimento reduzido do Roblox)

local FAMILIA = "rbxasset://fonts/families/GothamSSm.json"
--- Fonte da casa: GothamSSm; itálico nos títulos e números, como o banner.
function Tema.fonte(peso: string?, italico: boolean?)
	local w = Enum.FontWeight.Bold
	if peso == "pesado" then w = Enum.FontWeight.Heavy elseif peso == "medio" then w = Enum.FontWeight.Medium end
	return Font.new(FAMILIA, w, italico and Enum.FontStyle.Italic or Enum.FontStyle.Normal)
end

--- Escala da tela: 1 no celular (≤ 900 × 430), cresce até 1,9 no PC.
function Tema.escalaBase(w: number, h: number): number
	return math.clamp(math.min(w / 900, h / 430), 1, 1.9)
end

function Tema.novo(classe: string, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do o[k] = v end
	if pai then o.Parent = pai end
	return o
end

function Tema.canto(o, r: number?)
	return Tema.novo("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
end

--- Contorno: modo "borda" (frames/botões) ou "texto" (contorno das letras).
function Tema.borda(o, cor, esp: number?, modo: string?, transp: number?)
	return Tema.novo("UIStroke", { Color = cor or Tema.COR.escuro, Thickness = esp or 2, Transparency = transp or 0,
		ApplyStrokeMode = modo == "texto" and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border }, o)
end

--- Degradê de cor (multiplica a cor do objeto). cores = { Color3, Color3 } ou keypoints { {t, Color3}, ... }.
function Tema.gradiente(o, cores, rot: number?)
	local seq
	local keypoints = type(cores[1]) == "table" and cores[1].R == nil -- Color3 é userdata no Roblox
	if not keypoints then
		seq = ColorSequence.new(cores[1], cores[2])
	else
		local kps = {}
		for _, k in ipairs(cores) do table.insert(kps, ColorSequenceKeypoint.new(k[1], k[2])) end
		seq = ColorSequence.new(kps)
	end
	return Tema.novo("UIGradient", { Color = seq, Rotation = rot or 90 }, o)
end

--- Rótulo transparente com a fonte da casa e contorno escuro.
function Tema.rotulo(pai, p)
	local l = Tema.novo("TextLabel", {
		Name = p.nome or "Rotulo", BackgroundTransparency = 1, Text = p.texto or "", TextColor3 = p.cor or Tema.COR.texto,
		FontFace = Tema.fonte(p.peso, p.italico), TextSize = p.tam or 14, Size = p.size or UDim2.fromScale(1, 1),
		Position = p.pos or UDim2.new(), AnchorPoint = p.ancora or Vector2.new(0, 0), TextWrapped = p.quebra == true,
		TextXAlignment = p.alinhar or Enum.TextXAlignment.Center, TextYAlignment = p.alinharY or Enum.TextYAlignment.Center,
		ZIndex = p.z or 1, LayoutOrder = p.ordem or 0,
	}, pai)
	if p.contorno ~= false then Tema.borda(l, Tema.COR.escuro, p.contorno or 1.5, "texto") end
	return l
end

--- Fundo de painel: azul-escuro com degradê, cantos 14 e borda neon.
function Tema.fundo(f, corBorda, raio: number?)
	f.BackgroundColor3 = Tema.COR.painel2
	f.BackgroundTransparency = 0.04
	f.BorderSizePixel = 0
	Tema.canto(f, raio or 14)
	Tema.gradiente(f, { Color3.new(1, 1, 1), Color3.fromRGB(120, 125, 150) }, 90)
	Tema.borda(f, corBorda or Tema.COR.neon, 2.5)
	return f
end

local function partesFita(c, cor, h: number, w: number, transp: number)
	-- paralelogramo "/ /": corpo + duas pontas (quadrados girados 20°, cortados pelo pai)
	local function q(nome, cx)
		Tema.novo("Frame", { Name = nome, BorderSizePixel = 0, BackgroundColor3 = cor, BackgroundTransparency = transp,
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2 * h, 2 * h), Position = UDim2.fromOffset(cx, h / 2), Rotation = 20 }, c)
	end
	q("PontaE", 1.246 * h)
	q("PontaD", w - 1.246 * h)
	Tema.novo("Frame", { Name = "Corpo", BorderSizePixel = 0, BackgroundColor3 = cor, BackgroundTransparency = transp,
		Position = UDim2.fromOffset(1.246 * h, 0), Size = UDim2.fromOffset(math.max(0, w - 2.492 * h), h) }, c)
end

--- Faixa inclinada com título em itálico (a marca do banner). Devolve o container e o rótulo.
function Tema.fita(pai, p)
	local w, h = p.w, p.h or 34
	local c = Tema.novo("Frame", { Name = p.nome or "Fita", BackgroundTransparency = 1, Size = UDim2.fromOffset(w + 4, h + 4),
		Position = p.pos or UDim2.new(), AnchorPoint = p.ancora or Vector2.new(0, 0), ZIndex = p.z or 1, LayoutOrder = p.ordem or 0 }, pai)
	local sombra = Tema.novo("Frame", { Name = "Sombra", BackgroundTransparency = 1, ClipsDescendants = true,
		Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(w, h) }, c)
	partesFita(sombra, Tema.COR.escuro, h, w, 0.35)
	local faixa = Tema.novo("Frame", { Name = "Faixa", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromOffset(w, h) }, c)
	partesFita(faixa, p.cor or Tema.COR.azul, h, w, 0)
	-- brilho de cima e dois riscos claros na ponta direita (como as faixas do banner)
	Tema.novo("Frame", { Name = "Brilho", BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8,
		Position = UDim2.fromOffset(1.246 * h, 0), Size = UDim2.fromOffset(math.max(0, w - 2.492 * h), math.floor(h * 0.42)) }, faixa)
	for i, dx in ipairs({ 0.9, 0.62 }) do
		Tema.novo("Frame", { Name = "Risco" .. i, BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35 + 0.2 * i,
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, h * 2), Position = UDim2.fromOffset(w - dx * h, h / 2), Rotation = 20 }, faixa)
	end
	local l = Tema.rotulo(faixa, { nome = "Titulo", texto = p.texto, tam = p.tamTexto or 20, peso = "pesado", italico = true, contorno = 2,
		alinhar = p.alinhar, size = UDim2.new(1, -1.6 * h, 1, 0), pos = UDim2.fromOffset(0.8 * h, 0) })
	return c, l
end

--- Bandeira quadriculada (acento do banner): colunas × linhas, some aos poucos para o lado `fade` (1 = direita, -1 = esquerda).
function Tema.xadrez(pai, p)
	local cel = p.cel or 7
	local c = Tema.novo("Frame", { Name = p.nome or "Xadrez", BackgroundTransparency = 1, Size = UDim2.fromOffset(cel * p.cols, cel * p.linhas),
		Position = p.pos or UDim2.new(), AnchorPoint = p.ancora or Vector2.new(0, 0), Rotation = p.rot or 0, ZIndex = p.z or 1 }, pai)
	for i = 0, p.cols - 1 do
		local t = 0.05
		if p.fade == 1 then t = 0.05 + 0.85 * i / p.cols elseif p.fade == -1 then t = 0.05 + 0.85 * (p.cols - 1 - i) / p.cols end
		for j = 0, p.linhas - 1 do
			local branco = (i + j) % 2 == 0
			Tema.novo("Frame", { Name = "C", BorderSizePixel = 0, BackgroundColor3 = branco and Color3.new(1, 1, 1) or Tema.COR.escuro,
				BackgroundTransparency = branco and t or math.min(1, t + 0.25), Position = UDim2.fromOffset(i * cel, j * cel), Size = UDim2.fromOffset(cel, cel) }, c)
		end
	end
	return c
end

--- Pastilha arredondada com texto (raridade, vagas, renda...).
function Tema.chip(pai, p)
	local f = Tema.novo("Frame", { Name = p.nome or "Chip", BackgroundColor3 = p.cor or Tema.COR.escuro, BackgroundTransparency = p.transp or 0,
		BorderSizePixel = 0, Size = p.size, Position = p.pos or UDim2.new(), AnchorPoint = p.ancora or Vector2.new(0, 0), LayoutOrder = p.ordem or 0 }, pai)
	Tema.canto(f, p.raio or 8)
	if p.borda then Tema.borda(f, p.borda, 1.5) end
	local l = Tema.rotulo(f, { texto = p.texto, tam = p.tam or 12, peso = p.peso, italico = p.italico, cor = p.corTexto })
	return f, l
end

--- Barra de progresso; devolve o frame e uma função set(0..1).
function Tema.barra(pai, p)
	local f = Tema.novo("Frame", { Name = p.nome or "Barra", BackgroundColor3 = Tema.COR.escuro, BorderSizePixel = 0, Size = p.size,
		Position = p.pos or UDim2.new(), AnchorPoint = p.ancora or Vector2.new(0, 0) }, pai)
	Tema.canto(f, p.raio or 6)
	Tema.borda(f, p.borda or Tema.COR.escuro, 1.5)
	local fill = Tema.novo("Frame", { Name = "Cheio", BackgroundColor3 = p.cor or Tema.COR.xp, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, f)
	Tema.canto(fill, p.raio or 6)
	Tema.gradiente(fill, { Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170) }, 90)
	local function set(x: number) fill.Size = UDim2.fromScale(math.clamp(x, 0, 1), 1) end
	return f, set
end

--- Anima (ou aplica direto com movimento reduzido). Nunca bloqueia.
function Tema.animar(o, dur: number, props)
	if not Tema.MOVIMENTO or dur <= 0 then
		for k, v in pairs(props) do o[k] = v end
		return nil
	end
	local tw = TweenService:Create(o, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function escalaDe(b)
	return b:FindFirstChild("Escala") or Tema.novo("UIScale", { Name = "Escala" }, b)
end

--- Botão com brilho, contorno escuro, estados hover/apertado/desabilitado e som. p.aoClicar é obrigatório
--- (não existe botão decorativo). p.aoBloqueado: chamado ao tocar com o botão desabilitado (explica o porquê).
function Tema.botao(pai, p)
	assert(type(p.aoClicar) == "function", "botão sem função: " .. tostring(p.nome))
	local cor = p.cor or Tema.COR.azul
	local b = Tema.novo("TextButton", {
		Name = p.nome or "Botao", Text = "", AutoButtonColor = false, BackgroundColor3 = cor, BorderSizePixel = 0,
		Size = p.size or UDim2.fromOffset(120, Tema.TOQUE), Position = p.pos or UDim2.new(), AnchorPoint = p.ancora or Vector2.new(0, 0),
		LayoutOrder = p.ordem or 0, ZIndex = p.z or 1, Selectable = true,
	}, pai)
	b:SetAttribute("Cor", cor)
	Tema.canto(b, p.raio or 10)
	Tema.gradiente(b, { Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 175) }, 90)
	Tema.borda(b, Tema.COR.escuro, 2.5)
	Tema.novo("Frame", { Name = "Brilho", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0,
		Position = UDim2.new(0, 4, 0, 3), Size = UDim2.new(1, -8, 0.4, 0) }, b)
	Tema.canto(b.Brilho, 8)
	local escala = escalaDe(b)
	if p.icone then
		Tema.rotulo(b, { nome = "Icone", texto = p.icone, tam = p.tamIcone or 20, contorno = false,
			size = p.iconeEmCima and UDim2.new(1, 0, 0.58, 0) or UDim2.new(0, 30, 1, 0),
			pos = p.iconeEmCima and UDim2.fromOffset(0, 2) or UDim2.fromOffset(6, 0) })
	end
	local tsize, tpos = UDim2.fromScale(1, 1), UDim2.new()
	if p.icone and p.iconeEmCima then
		tsize, tpos = UDim2.new(1, -4, 0.4, 0), UDim2.new(0, 2, 0.56, 0)
	elseif p.icone then
		tsize, tpos = UDim2.new(1, -38, 1, 0), UDim2.fromOffset(34, 0)
	end
	Tema.rotulo(b, { nome = "Texto", texto = p.texto or "", tam = p.tamTexto or 16, peso = "pesado", italico = true, contorno = 1.8,
		size = tsize, pos = tpos })
	b.MouseEnter:Connect(function() if not b:GetAttribute("Desabilitado") then Tema.animar(escala, 0.1, { Scale = 1.06 }) end end)
	b.MouseLeave:Connect(function() Tema.animar(escala, 0.1, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() Tema.animar(escala, 0.06, { Scale = 0.94 }) end)
	b.MouseButton1Up:Connect(function() Tema.animar(escala, 0.08, { Scale = 1 }) end)
	b.Activated:Connect(function()
		if b:GetAttribute("Desabilitado") then
			Tema.tremer(b)
			if p.aoBloqueado then p.aoBloqueado() end
			return
		end
		if Tema.aoClique then Tema.aoClique() end
		p.aoClicar(b)
	end)
	return b
end

function Tema.textoBotao(b, texto: string) b.Texto.Text = texto end

--- Desabilita/habilita (cinza, sem hover). O toque continua chamando aoBloqueado, para explicar o motivo.
function Tema.desabilitar(b, sim: boolean)
	b:SetAttribute("Desabilitado", sim or nil)
	b.BackgroundColor3 = sim and Tema.COR.cinza or b:GetAttribute("Cor")
	b.Texto.TextTransparency = sim and 0.25 or 0
end

--- Pisca o botão numa cor (retorno de compra) e volta.
function Tema.piscar(b, cor)
	b.BackgroundColor3 = cor
	task.delay(0.35, function()
		if b.Parent then b.BackgroundColor3 = b:GetAttribute("Desabilitado") and Tema.COR.cinza or b:GetAttribute("Cor") end
	end)
end

--- Balança de leve (erro).
function Tema.tremer(o)
	if not Tema.MOVIMENTO then return end
	local r0 = o.Rotation or 0
	o.Rotation = r0 + 4
	task.delay(0.06, function() o.Rotation = r0 - 3 end)
	task.delay(0.12, function() o.Rotation = r0 end)
end

--- Cor de uma raridade (índice 1..8) e se é arco-íris.
function Tema.corRaridade(Config, r: number)
	local rar = Config.RARIDADES[r]
	return rar.cor2 or rar.cor, rar.arcoIris == true, rar.cor
end

--- Pinta um frame com a cor da raridade (Edição Limitada = arco-íris; Secreto = preto com borda ciano).
function Tema.pintarRaridade(Config, f, r: number)
	local rar = Config.RARIDADES[r]
	f.BackgroundColor3 = rar.cor
	if rar.arcoIris then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		Tema.gradiente(f, { { 0, rgb(255, 70, 70) }, { 0.25, rgb(255, 210, 50) }, { 0.5, rgb(70, 230, 110) }, { 0.75, rgb(60, 160, 255) }, { 1, rgb(200, 90, 255) } }, 0)
	elseif rar.cor2 then
		Tema.borda(f, rar.cor2, 2)
	end
end

-- silhueta por categoria: { comprimento, altura da carroceria, cabine (largura, altura, deslocamento), roda }
local FORMAS = {
	popular = { 0.78, 0.30, 0.50, 0.26, 0.02, 0.17 }, sedan = { 0.92, 0.26, 0.46, 0.22, 0.0, 0.15 },
	suv = { 0.90, 0.36, 0.60, 0.24, -0.04, 0.19 }, esportivo = { 0.96, 0.22, 0.38, 0.18, 0.06, 0.15 },
	supercarro = { 1.0, 0.20, 0.34, 0.16, 0.04, 0.15 }, hipercarro = { 1.0, 0.19, 0.30, 0.17, -0.02, 0.15 },
	corrida = { 1.0, 0.18, 0.26, 0.16, 0.0, 0.17 }, classico = { 0.92, 0.25, 0.40, 0.21, -0.06, 0.16 },
	secreto = { 0.96, 0.21, 0.34, 0.18, 0.0, 0.0 },
}
--- Carrinho vetorial (frames) nas cores do carro, com a silhueta da categoria. w = largura em px de projeto.
function Tema.miniCarro(pai, def, w: number, pos, ancora)
	local f = FORMAS[def.categoria] or FORMAS.popular
	local h = w * 0.55
	local c = Tema.novo("Frame", { Name = "MiniCarro", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), Position = pos or UDim2.new(),
		AnchorPoint = ancora or Vector2.new(0, 0) }, pai)
	local cor1 = def.cores and (def.cores.principal or def.cores[1]) or Tema.COR.azul
	local cor2 = def.cores and (def.cores.detalhe or def.cores[2]) or Tema.COR.escuro
	local L, ch, cw, chh, dx, rw = w * f[1], h * f[2] * 1.6, w * f[3], h * f[4] * 1.6, w * f[5], w * f[6]
	local base = h - rw * 0.55 -- linha da carroceria (as rodas ficam metade para baixo)
	local x0 = (w - L) / 2
	local cab = Tema.novo("Frame", { Name = "Cabine", BackgroundColor3 = cor1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(x0 + (L - cw) / 2 + dx, base - ch - chh + 4), Size = UDim2.fromOffset(cw, chh + 6) }, c)
	Tema.canto(cab, math.floor(chh * 0.6))
	Tema.borda(cab, Tema.COR.escuro, 1.5)
	local vidro = Tema.novo("Frame", { Name = "Vidro", BackgroundColor3 = rgb(150, 215, 255), BorderSizePixel = 0,
		Position = UDim2.new(0, 4, 0, 3), Size = UDim2.new(1, -8, 0, math.max(3, chh - 3)) }, cab)
	Tema.canto(vidro, math.floor(chh * 0.4))
	local corpo = Tema.novo("Frame", { Name = "Corpo", BackgroundColor3 = cor1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(x0, base - ch), Size = UDim2.fromOffset(L, ch) }, c)
	Tema.canto(corpo, math.floor(ch * 0.45))
	Tema.borda(corpo, Tema.COR.escuro, 1.5)
	Tema.gradiente(corpo, { Color3.new(1, 1, 1), rgb(170, 170, 180) }, 90)
	Tema.novo("Frame", { Name = "Faixa", BackgroundColor3 = cor2, BorderSizePixel = 0, Position = UDim2.new(0, 3, 0.45, 0), Size = UDim2.new(1, -6, 0, math.max(2, ch * 0.16)) }, corpo)
	Tema.novo("Frame", { Name = "Farol", BackgroundColor3 = rgb(255, 245, 180), BorderSizePixel = 0, Position = UDim2.new(1, -7, 0.18, 0), Size = UDim2.fromOffset(5, math.max(3, ch * 0.22)) }, corpo)
	if def.categoria == "corrida" or def.categoria == "hipercarro" or def.categoria == "supercarro" then
		local asa = Tema.novo("Frame", { Name = "Aerofolio", BackgroundColor3 = cor2, BorderSizePixel = 0,
			Position = UDim2.fromOffset(x0 + 1, base - ch - math.max(3, chh * 0.35) - 1), Size = UDim2.fromOffset(L * 0.16, math.max(3, chh * 0.35)) }, c)
		Tema.borda(asa, Tema.COR.escuro, 1)
	end
	if rw > 0 then
		for i, px in ipairs({ x0 + L * 0.2, x0 + L * 0.8 }) do
			local r = Tema.novo("Frame", { Name = "Roda" .. i, BackgroundColor3 = rgb(30, 30, 38), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(px, base), Size = UDim2.fromOffset(rw, rw) }, c)
			Tema.canto(r, math.ceil(rw / 2))
			local cubo = Tema.novo("Frame", { Name = "Cubo", BackgroundColor3 = rgb(200, 205, 220), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.45, 0.45) }, r)
			Tema.canto(cubo, math.ceil(rw / 4))
		end
	else -- secreto: flutua sobre um brilho neon
		local g = Tema.novo("Frame", { Name = "Neon", BackgroundColor3 = rgb(0, 255, 230), BackgroundTransparency = 0.3, BorderSizePixel = 0,
			Position = UDim2.fromOffset(x0 + L * 0.1, base + 4), Size = UDim2.fromOffset(L * 0.8, 3) }, c)
		Tema.canto(g, 2)
	end
	return c
end

--- Lê a preferência de movimento reduzido do Roblox (se existir).
function Tema.lerMovimento()
	local ok, v = pcall(function() return GuiService.ReducedMotionEnabled end)
	Tema.MOVIMENTO = not (ok and v == true)
end

return Tema
