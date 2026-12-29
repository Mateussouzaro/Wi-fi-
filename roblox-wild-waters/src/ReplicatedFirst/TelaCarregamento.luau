-- Wild Waters: tela de carregamento (Story: WILD-MARKETING). Só apresentação: quem diz o que já carregou é o
-- Carregamento.client (atributo ServidorPronto do Boot, personagem, ContentProvider). Mobile primeiro: a raiz é
-- desenhada em "unidades de celular" (altura 360) e ampliada no PC com UIScale, como a PescaUI.
-- Capa 1 em tela cheia (ScaleType Crop: preenche qualquer proporção sem distorcer), degradê escuro embaixo, barra de
-- progresso com "Carregando o Rio Esmeralda...", dicas de pesca que trocam sozinhas e o botão JOGAR quando tudo está
-- pronto. Estados: carregando -> pronto -> fechando (JOGAR ou 25 s de segurança) -> fechado (ScreenGui destruída).
-- O sumiço é um fade manual (sem TweenService) e é instantâneo com "reduzir movimento".
local Tela = {}

Tela.AJUSTES = {
	AUTO_FECHAR = 25, -- s: fecha sozinha mesmo sem estar pronta (segurança)
	DICA_INTERVALO = 4.5, -- s por dica
	FADE = 0.45, -- s do sumiço
	PRECARGA_MAX = 12, -- s de espera máxima do ContentProvider (depois conta como carregado)
	BARRA_VEL = 5, -- suavização da barra (1/s)
	-- peso de cada parte no progresso (soma 1 com a base)
	BASE = 0.08, PESO_SERVIDOR = 0.37, PESO_PERSONAGEM = 0.15, PESO_ASSETS = 0.4,
}

-- todo texto visível da tela sai daqui
Tela.TEXTOS = {
	CARREGANDO = "Carregando o Rio Esmeralda...",
	PRONTO = "Tudo pronto!",
	JOGAR = "JOGAR",
	PORCENTO = "%d%%",
	DICA = "Dica: %s",
	DICAS = {
		"Segure LANÇAR para carregar a força e solte para lançar a isca.",
		"Quando a boia afundar, toque PUXAR! rápido para fisgar o peixe.",
		"Na briga, mantenha a tensão na zona verde para a linha não arrebentar.",
		"Peixes raros e pesados valem mais moedas no peixeiro da doca.",
		"Pegue um barco na doca para chegar aos melhores pontos do rio.",
		"Marque seus peixes favoritos com a estrela para não vendê-los sem querer.",
		"Cada região do rio tem cardumes e espécies diferentes. Explore!",
	},
}

local BRANCO = Color3.fromRGB(255, 255, 255)
local ESCURO = Color3.fromRGB(10, 18, 22)
local FUNDO = Color3.fromRGB(14, 34, 40) -- aparece se a capa não carregar (com o degradê)
local DESTAQUE = Color3.fromRGB(64, 196, 150)
local VERDE = Color3.fromRGB(70, 190, 96)
local CLARO = Color3.fromRGB(226, 236, 232)

--- Ids de imagem de Ids (IdsCarregamento): capas na ordem (capa_1, capa_2, ...) e a lista para pré-carregar.
function Tela.imagensDe(Ids)
	local im = (Ids and Ids.imagens) or {}
	local capas, chaves = {}, {}
	for k in pairs(im) do table.insert(chaves, k) end
	table.sort(chaves)
	local lista = {}
	for _, k in ipairs(chaves) do
		local id = tonumber(im[k]) or 0
		if id > 0 then
			local url = "rbxassetid://" .. string.format("%.0f", id)
			local ehCapa = k:sub(1, 5) == "capa_"
			if ehCapa then table.insert(capas, url) end
			if not ehCapa or k == "capa_1" then table.insert(lista, url) end -- as capas de reserva só se a 1 falhar
		end
	end
	return capas, lista
end

--- Alvo da barra (0..1) para o estado { servidor, personagem, assets (0..1) }.
function Tela.alvo(e)
	local A = Tela.AJUSTES
	local a = A.BASE + (e.servidor and A.PESO_SERVIDOR or 0) + (e.personagem and A.PESO_PERSONAGEM or 0)
		+ A.PESO_ASSETS * math.clamp(e.assets or 0, 0, 1)
	return math.clamp(a, 0, 1)
end
--- Pronto = servidor subiu, personagem existe e o ContentProvider terminou (ou esgotou o tempo).
function Tela.pronto(e) return e.servidor == true and e.personagem == true and (e.assets or 0) >= 1 end
--- Índice da dica no tempo t (troca a cada DICA_INTERVALO).
function Tela.dicaEm(t, inicio)
	local n = #Tela.TEXTOS.DICAS
	return ((inicio or 1) - 1 + math.floor(math.max(t, 0) / Tela.AJUSTES.DICA_INTERVALO)) % n + 1
end

local function nova(cls, pai, nome, props)
	local i = Instance.new(cls)
	i.Name = nome
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = pai
	return i
end
local function canto(o, r) nova("UICorner", o, "Canto", { CornerRadius = UDim.new(0, r) }) end

--- Cria a tela em playerGui. opts = { capas = {url...}, reduzirMovimento = bool, dicaInicial = n }
--- -> tela { gui, capa, botao, barra, status, porcento, dica, estado, motivo, on = { pronto, fechado } }
function Tela.criar(playerGui, camera, opts)
	opts = opts or {}
	local T = Tela.TEXTOS
	local tela = { on = {}, estado = "carregando", motivo = nil, mostrado = 0, alfa = 0, capas = opts.capas or {}, capaN = 1,
		reduzir = opts.reduzirMovimento == true, dicaInicial = opts.dicaInicial or 1, tempo = 0 }
	local sg = nova("ScreenGui", playerGui, "Carregamento", { ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	tela.gui = sg
	local fade = {} -- { objeto, propriedade, valor base }
	local function some(o, prop) table.insert(fade, { o, prop, o[prop] or 0 }) end -- (padrão do Roblox: 0)

	-- capa em tela cheia: Crop preenche sem distorcer; o fundo escuro fica se a imagem faltar
	tela.capa = nova("ImageLabel", sg, "Capa", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = FUNDO, BackgroundTransparency = 0,
		BorderSizePixel = 0, Image = tela.capas[1] or "", ScaleType = Enum.ScaleType.Crop, Active = true })
	some(tela.capa, "BackgroundTransparency")
	some(tela.capa, "ImageTransparency")
	-- degradê escuro na metade de baixo (legibilidade da barra e das dicas)
	local deg = nova("Frame", sg, "Degrade", { Size = UDim2.fromScale(1, 0.55), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = ESCURO, BackgroundTransparency = 0, BorderSizePixel = 0 })
	nova("UIGradient", deg, "Sombra", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.55), NumberSequenceKeypoint.new(1, 0.12) }) })
	some(deg, "BackgroundTransparency")

	local raiz = nova("Frame", sg, "Raiz", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 })
	local escala = nova("UIScale", raiz, "Escala", { Scale = 1 })
	tela.raiz = raiz
	local function ajustar()
		local vp = camera and camera.ViewportSize
		if not vp or vp.Y <= 0 then return end
		local s = math.clamp(vp.Y / 360, 1, 1.6)
		escala.Scale = s
		raiz.Size = UDim2.fromOffset(vp.X / s, vp.Y / s)
	end
	if camera then
		tela._vp = camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustar)
		ajustar()
	end

	-- bloco de baixo (unidades de celular, de baixo para cima): dica, barra, status + %, JOGAR
	local function texto(nome, tam, pos, txt, ts, cor, props)
		local t = nova("TextLabel", raiz, nome, { Size = tam, Position = pos, AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1,
			Text = txt, TextSize = ts, TextColor3 = cor, Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.6,
			TextStrokeColor3 = ESCURO })
		for k, v in pairs(props or {}) do t[k] = v end
		some(t, "TextTransparency")
		some(t, "TextStrokeTransparency")
		return t
	end
	tela.dica = texto("Dica", UDim2.fromOffset(460, 36), UDim2.new(0.5, 0, 1, -10), "", 14, CLARO,
		{ TextWrapped = true, Font = Enum.Font.GothamMedium, TextYAlignment = Enum.TextYAlignment.Top })
	local trilho = nova("Frame", raiz, "Barra", { Size = UDim2.fromOffset(420, 12), Position = UDim2.new(0.5, 0, 1, -52),
		AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = ESCURO, BackgroundTransparency = 0.35, BorderSizePixel = 0 })
	canto(trilho, 6)
	some(trilho, "BackgroundTransparency")
	tela.barra = nova("Frame", trilho, "Preenchimento", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = DESTAQUE, BackgroundTransparency = 0,
		BorderSizePixel = 0 })
	canto(tela.barra, 6)
	some(tela.barra, "BackgroundTransparency")
	tela.status = texto("Status", UDim2.fromOffset(340, 22), UDim2.new(0.5, -40, 1, -68), T.CARREGANDO, 17, BRANCO,
		{ TextXAlignment = Enum.TextXAlignment.Left })
	tela.porcento = texto("Porcento", UDim2.fromOffset(80, 22), UDim2.new(0.5, 170, 1, -68), string.format(T.PORCENTO, 0), 17, BRANCO,
		{ TextXAlignment = Enum.TextXAlignment.Right })
	tela.botao = nova("TextButton", raiz, "Jogar", { Size = UDim2.fromOffset(220, 62), Position = UDim2.new(0.5, 0, 1, -100),
		AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = VERDE, BackgroundTransparency = 0, BorderSizePixel = 0, Text = T.JOGAR,
		TextSize = 32, TextColor3 = BRANCO, Font = Enum.Font.GothamBlack, AutoButtonColor = true, Visible = false, Selectable = true })
	canto(tela.botao, 14)
	nova("UIStroke", tela.botao, "Borda", { Color = ESCURO, Thickness = 3, Transparency = 0.15,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	some(tela.botao, "BackgroundTransparency")
	some(tela.botao, "TextTransparency")
	tela.botao.Activated:Connect(function() tela:jogar() end)

	--- Aplica o fade (0 = como criado, 1 = invisível).
	function tela:_fade(a)
		self.alfa = a
		for _, f in ipairs(fade) do f[1][f[2]] = f[3] + (1 - f[3]) * a end
	end
	return setmetatable(tela, { __index = Tela })
end

--- Atualiza com o estado { servidor, personagem, assets (0..1) } e o dt do quadro.
function Tela:atualizar(e, dt)
	if self.estado == "fechado" then return end
	dt = dt or 0
	self.tempo = self.tempo + dt
	if self.estado == "fechando" then
		local a = self.reduzir and 1 or math.min(1, self.alfa + dt / Tela.AJUSTES.FADE)
		self:_fade(a)
		if a >= 1 then self:_destruir() end
		return
	end
	local alvo = Tela.alvo(e)
	self.mostrado = self.mostrado + (alvo - self.mostrado) * math.min(1, dt * Tela.AJUSTES.BARRA_VEL)
	if alvo >= 1 and math.abs(alvo - self.mostrado) < 0.01 then self.mostrado = 1 end
	self.barra.Size = UDim2.fromScale(self.mostrado, 1)
	self.porcento.Text = string.format(Tela.TEXTOS.PORCENTO, math.floor(self.mostrado * 100 + 0.5))
	local d = Tela.TEXTOS.DICAS[Tela.dicaEm(self.tempo, self.dicaInicial)]
	self.dica.Text = string.format(Tela.TEXTOS.DICA, d)
	if self.estado == "carregando" and Tela.pronto(e) then
		self.estado = "pronto"
		self.status.Text = Tela.TEXTOS.PRONTO
		self.botao.Visible = true
		if self.on.pronto then self.on.pronto(self) end
	end
	if self.tempo >= Tela.AJUSTES.AUTO_FECHAR then self:fechar("auto") end
end

--- Toque em JOGAR: só fecha quando pronto. -> true se começou a fechar
function Tela:jogar()
	if self.estado ~= "pronto" then return false end
	return self:fechar("jogar")
end

--- Começa o sumiço (motivo "jogar" ou "auto").
function Tela:fechar(motivo)
	if self.estado == "fechando" or self.estado == "fechado" then return false end
	self.estado = "fechando"
	self.motivo = motivo
	self.botao.Active = false
	if self.reduzir then self:atualizar(nil, 0) end
	return true
end

--- A capa atual não carregou: passa para a próxima (capa 2); sem mais capas, fica o fundo com o degradê.
function Tela:imagemFalhou()
	self.capaN = self.capaN + 1
	self.capa.Image = self.capas[self.capaN] or ""
	return self.capa.Image
end

function Tela:_destruir()
	self.estado = "fechado"
	if self._vp then self._vp:Disconnect() end
	self.gui:Destroy()
	if self.on.fechado then self.on.fechado(self.motivo) end
end

return Tela
