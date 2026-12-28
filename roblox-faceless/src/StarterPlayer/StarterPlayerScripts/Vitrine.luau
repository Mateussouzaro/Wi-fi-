-- Vitrine: a tela da loja "Achados e perdidos" (Story: FACELESS-LOJA): nove nichos com o que os hóspedes deixaram e, ao lado, a ficha do item escolhido.
-- Diz o que cada coisa faz sem prometer mais; o preço é o do Roblox para esta pessoa e quem cobra é a janela dele (Compras). Daqui se abre o guarda-roupa:
-- os trajes do hotel, um por cartão. A escolha fica nos ajustes da pessoa (config.pele); quem veste é o servidor, se o traje for dela.
local Vt = {}
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Ids = require(Shared:WaitForChild("Ids"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Compras = require(script.Parent:WaitForChild("Compras"))
local Regra = require(Shared:WaitForChild("LojaRegra"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local novo, C, F, L, CL = S.novo, S.C, S.F, Estado.L, Config.LOJA
local OFF, ESC, V2, C3 = UDim2.fromOffset, UDim2.fromScale, Vector2.new, Color3.fromRGB
local MEIO, ESQ, DIR, TOPO = V2(0.5, 0.5), Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top
local W, H = 700, 292
local LW, LH, VAO = 128, 73, 6 -- nicho
local SIMBOLO = { radar = "usar", lanterna = "lanterna", corrida = "correr", renascer = "antes", vip = "menu", renascer1 = "pular", pilhas3 = "bateria", megafone = "megafone", skins = "pessoa" }
local ROUPA = { skins = "gr_ver", vip = "gr_honra" } -- itens que trazem traje -> o que diz o botão que leva ao guarda-roupa
local METRO = 0.28

local aberta = nil -- { escolhido, volta, alca, nichos, folha, ... }

local function imagem(nome)
	local id = Ids.imagens and Ids.imagens[nome]
	return id and "rbxassetid://" .. string.format("%.0f", id) or nil
end
--- uma foto; até ela carregar (ou se não houver), o desenho gravado
local function foto(g, img, desenho, tam, escala)
	local des = S.simbolo(g, desenho, C.claro, { Size = tam })
	if not img then return end
	local im = novo("ImageLabel", g, { Name = "Foto", Size = ESC(1, 1), ScaleType = escala or Enum.ScaleType.Fit, Image = img, ZIndex = 2 })
	local function chegou() des.Visible = not im.IsLoaded end
	im:GetPropertyChangedSignal("IsLoaded"):Connect(chegou)
	chegou()
end
--- a figura do item (Shared/Ids.imagens.loja_<item>)
function Vt.figura(pai, chave, props)
	local g = novo("Frame", pai, { Name = "Figura", BackgroundTransparency = 1 })
	for k, v in pairs(props) do g[k] = v end
	foto(g, imagem("loja_" .. chave), SIMBOLO[chave], ESC(0.6, 0.6))
	return g
end

local function valores() -- os números que aparecem nas descrições saem da tabela, nunca do texto
	return { m = math.floor(CL.RADAR.ALCANCE * METRO + 0.5), p = math.floor((1 / CL.LANTERNA.GASTO - 1) * 100 / 5 + 0.5) * 5, s = Config.CAIDO.INFINITO_S }
end
local function quantos(x) return x.conta and Estado.meu("Saldo_" .. x.conta, 0) or 0 end
local function meu(x) return x.gratis or (not x.conta and Estado.tenho(x.chave)) end
--- o que o selo do nicho diz -> texto, já é meu?
local function selo(x)
	if x.gratis then return L("loja_gratis"), true end
	if meu(x) then return L("loja_seu"), true end
	return L("loja_preco", { n = Compras.preco(x.chave) }), false
end
local function textoQue(tam, texto, fonte, larg, minimo) return math.max(minimo, math.min(tam, tam * larg / math.max(1, S.largura(texto, tam, fonte)))) end

--- a luz de dentro de um nicho (ou de um cartão do guarda-roupa); acende em quem está escolhido
local function lampadinha(f)
	local luz = novo("Frame", f, { Name = "Luz", Size = ESC(1, 1), BackgroundColor3 = C3(196, 92, 60), BackgroundTransparency = 0.62 })
	S.canto(luz, 5)
	novo("UIGradient", luz, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.95), NumberSequenceKeypoint.new(0.55, 0.15), NumberSequenceKeypoint.new(1, 0.7) }) })
	return luz
end
local function acender(o, sim)
	o.aro.Color, o.aro.Thickness = sim and C.lampada or C.escuro, sim and 2.5 or 1.5
	o.luz.BackgroundTransparency = sim and 0.3 or 0.62
end
--- o móvel das telas daqui: parede, moldura de latão, placa com o título e o botão que sai -> placa, botão
local function movel(q, titulo, sub, sai, fn)
	S.canto(S.parede(q, { ImageColor3 = C3(168, 146, 146), ImageTransparency = 0.18 }), 9)
	local moldura = novo("Frame", q, { Size = ESC(1, 1), BackgroundTransparency = 1 })
	S.canto(moldura, 9)
	S.contorno(moldura, C.latao, 3)
	local topo = S.placa(q, { Position = OFF(8, 7), Size = OFF(W - 16, 41) }, { parafusos = 4, canto = 6, tamParafuso = 6 })
	S.texto(topo, L(titulo), { Name = "Titulo", Position = OFF(18, 1), Size = OFF(330, 25), Font = F.titulo, TextSize = 25, TextColor3 = C.tinta, TextXAlignment = ESQ })
	S.texto(topo, L(sub), { Position = OFF(18, 25), Size = OFF(330, 13), Font = F.placa, TextSize = 11.5, TextColor3 = C.vinho, TextXAlignment = ESQ })
	return topo, S.botao(q, { Name = "Fechar", Position = OFF(W - 124, 12), Size = OFF(104, 31) }, L(sai), fn, { tam = 15, margem = 2 })
end
--- ao fechar: esquece a tela e, se ela foi aberta por cima do menu de entrada, devolve o menu
local function aoSair(alca, volta, esquecer)
	if volta then volta(alca) end
	local fechou = alca.aoFechar
	alca.aoFechar = function()
		esquecer()
		if fechou then fechou() end
	end
end

------------------------------------------------------------------------------------------------------------------- nichos
local function nicho(q, i, x)
	local px, py = 10 + ((i - 1) % 3) * (LW + VAO), 54 + math.floor((i - 1) / 3) * (LH + VAO)
	local f = novo("Frame", q, { Name = "Item_" .. x.chave, Position = OFF(px, py), Size = OFF(LW, LH), BackgroundColor3 = C.noite, BackgroundTransparency = 0.12 })
	S.canto(f, 5)
	local luz = lampadinha(f)
	local aro = S.contorno(f, C.escuro, 1.5)
	Vt.figura(f, x.chave, { Position = OFF(7, 1), Size = OFF(53, 53), ZIndex = 2 }) -- à esquerda; o selo e a quantidade ficam à direita
	local nome = L("lj_" .. x.chave)
	local tira = novo("Frame", f, { AnchorPoint = V2(0, 1), Position = ESC(0, 1), Size = OFF(LW, 19), BackgroundColor3 = C.papelVelho, ZIndex = 3 })
	S.canto(tira, 4)
	S.texto(tira, nome, { TextSize = textoQue(13, nome, F.placa, LW - 8, 10), Font = F.placa, TextColor3 = C.tinta, ZIndex = 3 })
	local s = novo("Frame", f, { Name = "Selo", AnchorPoint = V2(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = OFF(40, 16), ZIndex = 4 })
	S.canto(s, 3)
	S.contorno(s, C.tinta, 1, 0.3)
	local st = S.texto(s, "", { TextSize = 11, Font = F.placa, TextColor3 = C.tinta, ZIndex = 4 })
	local n = S.texto(f, "", { Name = "Quantos", AnchorPoint = V2(1, 0), Position = UDim2.new(1, -7, 0, 25), Size = OFF(44, 24), TextSize = 21, Font = F.titulo, TextColor3 = C.claro, TextXAlignment = DIR, TextStrokeTransparency = 0.4, TextStrokeColor3 = C.noite, ZIndex = 4 })
	local b = novo("TextButton", f, { Name = "Botao", Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 6 })
	S.ligar(b, function() Vt.escolher(x.chave) end, f)
	return { x = x, base = f, aro = aro, luz = luz, selo = s, seloTexto = st, n = n, botao = b }
end
local function escreverNicho(o)
	local texto, tenho = selo(o.x)
	o.seloTexto.Text = texto
	o.selo.Size = OFF(S.largura(texto, 11, F.placa) + 10, 16)
	o.selo.BackgroundColor3 = tenho and C.visor or C.latao
	local q = quantos(o.x)
	o.n.Text = q > 0 and "x" .. q or ""
	acender(o, aberta.escolhido == o.x.chave)
end

------------------------------------------------------------------------------------------------------------------- ficha do item
local FX, FY, FW, FH = 416, 54, 274, 231
local function ficha()
	local a = aberta
	if a.folha then a.folha:Destroy() end
	local x = a.itens[a.escolhido]
	local p = S.papel(a.q, { Name = "Ficha", Position = OFF(FX, FY), Size = OFF(FW, FH) }, 0)
	a.folha, a.foco = p, nil
	local quadro = novo("Frame", p, { Position = OFF(10, 10), Size = OFF(84, 84), BackgroundColor3 = C.vinhoEscuro })
	S.canto(quadro, 4)
	S.contorno(quadro, C.latao, 2)
	Vt.figura(quadro, x.chave, { AnchorPoint = MEIO, Position = ESC(0.5, 0.5), Size = ESC(0.94, 0.94) })
	S.texto(p, L("lj_" .. x.chave), { Name = "Nome", Position = OFF(104, 8), Size = OFF(FW - 112, 48), Font = F.titulo, TextSize = 22, TextColor3 = C.vinho, TextWrapped = true, TextXAlignment = ESQ, LineHeight = 0.92 })
	local tenho, n = meu(x), quantos(x)
	local teste = Estado.meu("Admin", false) == true and not x.gratis
	local como = x.conta and L("loja_tem", { n = n }) or tenho and L(x.gratis and "loja_gratis" or "loja_seu") or L("loja_preco", { n = Compras.preco(x.chave) })
	S.texto(p, como, { Name = "Situacao", Position = OFF(104, 58), Size = OFF(teste and 72 or FW - 112, 34), Font = F.maquina, TextSize = 13.5, TextColor3 = tenho and C3(40, 98, 58) or C.tintaFraca, TextWrapped = true, TextXAlignment = ESQ })
	if teste then -- quem cuida do jogo experimenta sem pagar; vale até sair do servidor
		local ligado = a.testes[x.chave]
		S.botao(p, { Name = "Testar", Position = OFF(180, 60), Size = OFF(84, 30) }, L(ligado and "loja_parar" or "loja_testar"), function() Estado.pedir("loja_teste", x.chave) end, { tam = 11.5, margem = 2 })
	end
	S.texto(p, L("lj_" .. x.chave .. "_d", valores()), { Name = "Descricao", Position = OFF(12, 100), Size = OFF(FW - 24, 84), Font = F.maquina, TextSize = 13, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = TOPO, LineHeight = 1.05 })
	local by = FH - 46
	local f = Compras.chave == x.chave and Compras.fase or nil
	if f == "gravando" or f == "demora" or f == "erro" or f == "janela" then
		local caixa = novo("Frame", p, { Name = "Recado", Position = OFF(10, by), Size = OFF(FW - 20, 40), BackgroundColor3 = C.tinta })
		S.canto(caixa, 4)
		S.texto(caixa, L(f == "janela" and "of_esperando" or "loja_" .. f), { Position = OFF(8, 0), Size = OFF(FW - 36, 40), Font = F.maquina, TextSize = f == "demora" and 11 or 13, TextColor3 = f == "erro" and C3(255, 150, 130) or C.lampada, TextWrapped = true })
		return
	end
	local roupa = ROUPA[x.chave] -- este item veste: o guarda-roupa mostra os trajes antes e depois da compra
	local w = (x.fichas or roupa) and 146 or FW - 20
	local function segundo(nome, texto, fn) return select(2, S.botao(p, { Name = nome, Position = OFF(162, by), Size = OFF(FW - 172, 40) }, texto, fn, { tam = textoQue(14, texto, F.placa, FW - 184, 9), margem = 3 })) end
	local function trajes() Vt.roupas(a.volta, x.chave) end
	if tenho and x.chave == "skins" then
		a.foco = S.botao(p, { Name = "Roupas", Position = OFF(10, by), Size = OFF(FW - 20, 40) }, L("gr_abrir"), trajes, { tam = 17, margem = 3 })
		return
	elseif tenho then
		local caixa = novo("Frame", p, { Name = "Pronto", Position = OFF(10, by), Size = OFF(w, 40), BackgroundColor3 = C3(40, 74, 50) })
		S.canto(caixa, 4)
		S.contorno(caixa, C.visor, 1, 0.5)
		S.texto(caixa, L("loja_usar"), { Position = OFF(8, 0), Size = OFF(w - 16, 40), Font = F.maquina, TextSize = 13, TextColor3 = C.visor, TextWrapped = true })
	elseif Compras.id(x.chave) then
		local texto = L("loja_comprar", { n = Compras.preco(x.chave) })
		a.foco = S.botao(p, { Name = "Comprar", Position = OFF(10, by), Size = OFF(w, 40) }, texto, function() Compras.comprar(x.chave) end, { tam = textoQue(17, texto, F.placa, w - 12, 10), margem = 3 })
		if x.fichas then
			local placa = segundo("Trocar", L("loja_trocar", { n = x.fichas }), function() Estado.pedir("loja_fichas", x.chave) end)
			if Estado.meu("Fichas", 0) < x.fichas then placa.ImageColor3, placa.BackgroundColor3 = C3(118, 98, 74), C3(142, 116, 78) end
		end
	end
	if roupa then segundo("Roupas", L(roupa), trajes) end
end

local arrumar -- escreve os cartões do guarda-roupa aberto (abaixo)
--- escreve o que mudou (preço, saldo, compra andando) sem refazer a tela
local function atualizar()
	arrumar()
	if not aberta then return end
	aberta.fichas.Text = L("loja_fichas", { n = Estado.meu("Fichas", 0) })
	for _, o in ipairs(aberta.nichos) do escreverNicho(o) end
	ficha()
end
function Vt.escolher(chave)
	if not aberta or not aberta.itens[chave] or aberta.escolhido == chave then return end
	aberta.escolhido = chave
	atualizar()
end

local testes = {} -- o que está ligado em teste (admins); o servidor manda
--- a loja; volta = aberta por cima do menu de entrada (function(alça), a de Menus); chave = item que já abre escolhido
function Vt.abrir(volta, chave)
	if not Compras.vende() then return end
	Paineis.abrir("loja", W, H, function(q, alca)
		alca.refazer = function() Vt.abrir(volta, aberta and aberta.escolhido or chave) end
		aoSair(alca, volta, function() if aberta and aberta.alca == alca then aberta = nil end end)
		local topo, fechar = movel(q, "loja_tit", "loja_sub", "fechar", function() Paineis.fechar("loja") end)
		local visor = novo("Frame", topo, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -124, 0.5, 0), Size = OFF(128, 28), BackgroundColor3 = C3(20, 13, 8) })
		S.canto(visor, 4)
		S.contorno(visor, C.tinta, 1.5)
		local fichas = S.texto(visor, "", { Name = "Fichas", Font = F.visor, TextSize = 14, TextColor3 = C.lampada })
		aberta = { alca = alca, q = q, volta = volta, fichas = fichas, itens = {}, nichos = {}, testes = testes }
		local lista = Compras.catalogo()
		for i, x in ipairs(lista) do
			aberta.itens[x.chave] = x
			aberta.nichos[i] = nicho(q, i, x)
		end
		aberta.escolhido = chave and aberta.itens[chave] and chave or lista[1].chave
		atualizar()
		for i, x in ipairs(lista) do if x.chave == aberta.escolhido then alca.foco = aberta.nichos[i].botao end end
		alca.foco = alca.foco or fechar
	end, { escuro = volta and 0.72 or 0.6 })
end
function Vt.qual() return aberta and aberta.escolhido or nil end

------------------------------------------------------------------------------------------------------------------- guarda-roupa
local TW, TH = 108, 230 -- cartão de um traje
local armario = nil -- { cartoes }: o guarda-roupa aberto
--- os trajes que dá para mostrar: o da própria pessoa, os que ela tem e os que estão à venda
local function trajes()
	local t = {}
	for _, pele in ipairs(Regra.PELES) do
		local item = Regra.itemDe(pele)
		if not item or Estado.tenho(item) or Compras.id(item) then table.insert(t, { pele = pele, item = item }) end
	end
	return t
end
local function vestir(o)
	if o.item and not Estado.tenho(o.item) then return armario.loja(o.item) end -- ainda não é dela: a ficha do item, com o preço
	if Estado.config.pele ~= o.pele then Estado.definir("pele", o.pele) end
	arrumar()
end
local function cartao(q, x, t)
	local f = novo("Frame", q, { Name = "Traje_" .. t.pele, Position = OFF(x, 54), Size = OFF(TW, TH), BackgroundColor3 = C.noite, BackgroundTransparency = 0.12 })
	S.canto(f, 5)
	local o = { pele = t.pele, item = t.item, luz = lampadinha(f), aro = S.contorno(f, C.escuro, 1.5) }
	local g = novo("Frame", f, { Name = "Figura", Position = OFF(2, 3), Size = OFF(104, 159), BackgroundTransparency = 1, ClipsDescendants = true })
	local meu = not t.item -- a própria pessoa, como o Roblox a mostra; os outros são os trajes no manequim da loja
	foto(g, meu and "rbxthumb://type=Avatar&id=" .. Estado.eu.UserId .. "&w=420&h=420" or imagem("uni_" .. t.pele), "pessoa", OFF(62, 74), meu and Enum.ScaleType.Crop or nil)
	local nome = L("tr_" .. t.pele)
	local tira = novo("Frame", f, { Position = OFF(0, 165), Size = OFF(TW, 20), BackgroundColor3 = C.papelVelho, ZIndex = 3 })
	S.texto(tira, nome, { Name = "Nome", TextSize = textoQue(13, nome, F.placa, TW - 8, 10), Font = F.placa, TextColor3 = C.tinta, ZIndex = 3 })
	o.placa = S.placa(f, { Name = "Vestir", Position = OFF(5, 191), Size = OFF(TW - 10, 34), ZIndex = 3 }, { canto = 5 })
	o.texto = S.texto(o.placa, "", { Name = "Estado", Font = F.placa, TextColor3 = C.tinta, ZIndex = 4 })
	o.vestindo = novo("Frame", f, { Name = "Vestindo", Position = OFF(5, 191), Size = OFF(TW - 10, 34), BackgroundColor3 = C3(40, 74, 50), Visible = false, ZIndex = 3 })
	S.canto(o.vestindo, 5)
	S.contorno(o.vestindo, C.visor, 1, 0.5)
	S.texto(o.vestindo, L("gr_vestindo"), { TextSize = 14, Font = F.placa, TextColor3 = C.visor, ZIndex = 4 })
	o.botao = novo("TextButton", f, { Name = "Botao", Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 6 })
	S.ligar(o.botao, function() vestir(o) end, f)
	return o
end
function arrumar()
	if not armario then return end
	local vale = Regra.pele(Regra.lista(Estado.meu("Itens", "")), Estado.config.pele) -- a mesma conta do servidor
	for _, o in ipairs(armario.cartoes) do
		local meu, uso = not o.item or Estado.tenho(o.item), o.pele == vale
		local texto = meu and L("gr_vestir") or L("gr_" .. o.item, { n = Compras.preco(o.item) })
		o.placa.Visible, o.vestindo.Visible = not uso, uso
		o.texto.Text, o.texto.TextSize = texto, textoQue(15, texto, F.placa, TW - 20, 9)
		o.placa.ImageColor3 = meu and C3(255, 236, 196) or C3(196, 166, 126)
		acender(o, uso)
	end
end
--- os trajes do hotel; item = de que ficha da loja se veio (é para ela que "Voltar" leva)
function Vt.roupas(volta, item)
	Paineis.abrir("guarda_roupa", W, H, function(q, alca)
		alca.refazer = function() Vt.roupas(volta, item) end
		local eu = { cartoes = {}, loja = function(chave) Vt.abrir(volta, chave) end }
		aoSair(alca, volta, function() if armario == eu then armario = nil end end)
		movel(q, "gr_tit", "gr_sub", "voltar", function() Vt.abrir(volta, item) end)
		local lista = trajes()
		for i, t in ipairs(lista) do eu.cartoes[i] = cartao(q, W / 2 + (i - 1 - #lista / 2) * (TW + VAO) + VAO / 2, t) end
		armario = eu
		arrumar()
		for _, o in ipairs(eu.cartoes) do if o.vestindo.Visible then alca.foco = o.botao end end
	end, { escuro = volta and 0.72 or 0.6 })
end

--- recado do servidor sobre a loja (evento "loja") -> texto do aviso, é boa notícia?
function Vt.recado(ev)
	local item = L("lj_" .. ev.chave)
	if ev.como == "teste" or ev.como == "teste_fim" then
		testes[ev.chave] = ev.como == "teste" and CL.ITENS[ev.chave].conta == nil or nil
		atualizar()
		return L("loja_" .. ev.como, { item = item }), ev.como == "teste"
	end
	if ev.como == "sem_fichas" then return L("loja_sem_fichas", { n = ev.n }), false end
	Compras.entregue(ev.chave)
	if ev.como == "repetido" then return L("loja_repetido", { item = item, n = ev.n }), true end
	local conta = CL.ITENS[ev.chave].conta
	if conta then return L("loja_guardado", { item = item, n = math.max(ev.n or 1, Estado.meu("Saldo_" .. conta, 0)) }), true end
	return L("loja_novo", { item = item }), true
end

function Vt.iniciar()
	local INTERESSA = { Itens = true, Fichas = true, Saldo_renascer = true, Saldo_pilhas = true, Admin = true, Pele = true }
	Compras.ouvir(atualizar)
	Estado.eu.AttributeChanged:Connect(function(nome) if INTERESSA[nome] then atualizar() end end)
end

return Vt
