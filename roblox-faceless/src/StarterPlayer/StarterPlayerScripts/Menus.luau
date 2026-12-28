-- Menus: a entrada do hotel, a pausa, as configurações, o "como sobreviver" e o arquivo (Story: FACELESS-SISTEMAS). O menu é o painel do
-- elevador: cada opção é um andar e o ponteiro do mostrador vai até ela. As configurações valem na hora e são gravadas pelo servidor.
local Menus = {}
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Progresso = require(Shared:WaitForChild("Progresso"))
local Textos = require(Shared:WaitForChild("Textos"))
local Ids = require(Shared:WaitForChild("Ids"))
local Passes = require(Shared:WaitForChild("PassesRegra"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Paineis = require(script.Parent:WaitForChild("Paineis"))
local S = require(script.Parent:WaitForChild("Estilo"))
local novo, C, F, L = S.novo, S.C, S.F, Estado.L
local OFF, ESC, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new
local ESQ, TOPO = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

Menus.aoEntrar = nil -- function(): a pessoa desceu ao saguão
local principal = nil -- { cheia, gui, passo }

--- a loja só aparece quando houver algum passe com id de verdade (nunca uma compra de mentira)
local function temLoja() return #Passes.ativos(Ids.passes) > 0 end

------------------------------------------------------------------------------------------------------------------- entrada
--- o logo (Shared/Ids.imagens.logo, 1024x320; as letras vão de 8 % a 92 % da largura); o texto com o FACE que se apaga fica até ele carregar
--- -> passo(t)
local function titulo(pai, x, y, tam)
	local w1 = S.largura("FACE", tam, F.titulo)
	local face = S.texto(pai, "FACE", { Position = OFF(x, y), Size = OFF(w1 + 4, tam), Font = F.titulo, TextSize = tam, TextColor3 = C.papel, TextXAlignment = ESQ })
	local less = S.texto(pai, "LESS", { Position = OFF(x + w1, y), Size = OFF(w1 + 40, tam), Font = F.titulo, TextSize = tam, TextColor3 = C.papel, TextXAlignment = ESQ })
	local g = novo("UIGradient", face, { Rotation = 8, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.36, 0.05), NumberSequenceKeypoint.new(0.5, 0.94), NumberSequenceKeypoint.new(0.64, 0.05), NumberSequenceKeypoint.new(1, 0) }) })
	local id, logo = Ids.imagens and Ids.imagens.logo, nil
	if id then
		local w = tam * 4.05
		logo = novo("ImageLabel", pai, { Name = "Logo", BackgroundTransparency = 1, Position = OFF(x - w * 0.08, y - w * 0.045), Size = OFF(w, w * 0.3125), Image = "rbxassetid://" .. string.format("%.0f", id), Visible = false })
	end
	return function(t) -- uma mão passa pelo nome a cada 8 s; o logo falha como uma lâmpada velha
		local reduzir = Estado.config.reduzir
		if logo and not logo.Visible and logo.IsLoaded then
			logo.Visible = true
			for _, o in ipairs({ face, less }) do o.Visible = false end
		end
		if logo and logo.Visible then logo.ImageTransparency = not reduzir and math.sin(t * 1.7) * math.sin(t * 7.3) > 0.94 and 0.45 or 0 end
		g.Offset = V2(reduzir and 0.12 or -0.9 + 1.8 * (t % 8) / 8, 0)
	end
end

function Menus.principal()
	Menus.fecharPrincipal()
	local itens = { { "T", "menu_jogar", function()
		Menus.fecharPrincipal()
		if Menus.aoEntrar then Menus.aoEntrar() end
	end }, { "1", "menu_diario", function() Menus.arquivo(true) end }, { "2", "menu_ajuda", function() Menus.ajuda(true) end }, { "3", "menu_config", function() Menus.config(true) end } }
	if temLoja() then table.insert(itens, 2, { "L", "menu_loja", function() Menus.loja(true) end }) end
	local cheia, gui = S.tela("MenuCheio", 24, { cheia = true }), S.tela("Menu", 25)
	principal = { cheia = cheia, gui = gui }
	Estado.abrir("menu")
	-- o hotel aparece atrás; a sombra sobe da esquerda e das bordas
	local lado = novo("Frame", cheia, { Size = ESC(0.72, 1), BackgroundColor3 = C.noite })
	novo("UIGradient", lado, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(0.55, 0.3), NumberSequenceKeypoint.new(1, 1) }) })
	S.bordas(cheia, C.noite).forca(0.9)
	novo("TextButton", cheia, { Name = "Modal", Size = ESC(1, 1), BackgroundTransparency = 1, Modal = true, Selectable = false })
	local a = gui.AbsoluteSize
	local k = math.min(a.X / 760, a.Y / 300, 2.1)
	local q, _ = S.escalado(gui, k, { Name = "Conteudo" })
	local W, H = a.X / k, a.Y / k
	local y0 = math.max(0, (H - 288) / 2) -- o último botão termina 22 px acima do fim: a barra de gestos do Android fica livre
	local passoTitulo = titulo(q, 28, y0, 80)
	S.texto(q, L("subtitulo"), { Position = OFF(30, y0 + 78), Size = OFF(360, 16), Font = F.placa, TextSize = 14, TextColor3 = C.latao, TextXAlignment = ESQ })
	-- botões do elevador
	local relogio = S.mostrador(q, { Position = OFF(W - 262, y0 + 58) }, { marcas = (function()
		local t = {}
		for i, it in ipairs(itens) do t[i] = it[1] end
		return t
	end)(), tam = 214 })
	S.texto(q, L("menu_frase"), { Position = OFF(W - 295, y0 + 184), Size = OFF(280, 40), Font = F.mao, TextSize = 24, TextColor3 = C.papel, TextWrapped = true })
	S.texto(q, L("fones") .. "\n" .. L("conta_aviso"), { Position = OFF(W - 325, y0 + 228), Size = OFF(310, 48), Font = F.maquina, TextSize = 12, TextColor3 = C.papelVelho, TextTransparency = 0.15, TextWrapped = true })
	local passo = math.min(46, 184 / #itens)
	local botoes = {}
	for i, it in ipairs(itens) do
		local y = y0 + 98 + (i - 1) * passo
		local linha = novo("Frame", q, { Position = OFF(26, y), Size = OFF(300, passo - 6), BackgroundTransparency = 1 })
		local d = passo - 6
		local _, alca = S.redondo(linha, { Size = OFF(d, d), Active = false, Interactable = false, Selectable = false }, { texto = it[1], tamTexto = d * 0.5, fonte = F.titulo })
		local _, _, t = S.botao(linha, { Position = OFF(d + 8, 3), Size = OFF(238, d - 6) }, L(it[2]), it[3], { tam = 18, alinhar = ESQ, margem = 14, parafusos = 0 })
		local b = t.Parent:FindFirstChild("Botao")
		botoes[i] = b
		local function apontar()
			for j, x in ipairs(principal and principal.alcas or {}) do x.acender(j == i) end
			relogio.apontar((i - 1) / (#itens - 1), 0.7)
		end
		b.MouseEnter:Connect(apontar)
		b.SelectionGained:Connect(apontar)
		b.MouseButton1Down:Connect(apontar)
		principal.alcas = principal.alcas or {}
		principal.alcas[i] = alca
	end
	principal.alcas[1].acender(true)
	relogio.apontar(0, 0)
	principal.passo = function(t) passoTitulo(t) end
	principal.passo(2.2)
	principal.botoes = botoes
	if Estado.controle then GuiService.SelectedObject = botoes[1] end
end
function Menus.fecharPrincipal()
	if not principal then return end
	principal.cheia:Destroy()
	principal.gui:Destroy()
	principal = nil
	Estado.fechar("menu")
end
function Menus.principalAberto() return principal ~= nil end
function Menus.passo(t) if principal then principal.passo(t) end end
-- painel aberto por cima do menu de entrada: ao fechar, volta para ele
local function porCima(volta)
	if not volta then return function() end end
	return function(alca)
		alca.aoFechar = function() if principal then Estado.abrir("menu") if Estado.controle then GuiService.SelectedObject = principal.botoes[1] end end end
	end
end
local function sombra(volta) return { escuro = volta and 0.72 or 0.6 } end

------------------------------------------------------------------------------------------------------------------- pausa
function Menus.pausa()
	if Paineis.qual() == "pausa" then Paineis.fechar("pausa") return end
	Paineis.abrir("pausa", 330, 284, function(q, alca)
		alca.refazer = Menus.pausa
		S.texto(q, "FACELESS", { Size = OFF(330, 44), Font = F.titulo, TextSize = 46, TextColor3 = C.papel })
		local l = { { "continuar", function() Paineis.fechar("pausa") end }, { "menu_config", function() Menus.config() end }, { "menu_ajuda", function() Menus.ajuda() end }, { "menu_diario", function() Menus.arquivo() end } }
		if Estado.modo == "PARTIDA" then table.insert(l, { "sair_partida", function() Menus.confirmarSaida() end }) end
		for i, it in ipairs(l) do
			local b = S.botao(q, { Position = OFF(35, 50 + (i - 1) * 47), Size = OFF(260, 41) }, L(it[1]), it[2], { parafusos = 2, tam = 18 })
			if i == 1 then alca.foco = b end
		end
	end)
end
function Menus.confirmarSaida()
	Paineis.abrir("sair", 380, 170, function(q, alca)
		local p = S.papel(q, { Size = OFF(380, 170) }, -0.6)
		S.texto(p, L("sair_certeza"), { Position = OFF(24, 16), Size = OFF(332, 80), Font = F.maquina, TextSize = 18, TextColor3 = C.tinta, TextWrapped = true })
		S.botao(q, { Position = OFF(24, 110), Size = OFF(156, 44) }, L("sim"), function()
			Estado.pedir("voltar")
			Paineis.fechar("sair")
		end)
		alca.foco = S.botao(q, { Position = OFF(200, 110), Size = OFF(156, 44) }, L("nao"), function() Paineis.fechar("sair") end)
	end)
end

------------------------------------------------------------------------------------------------------------------- configurações
local LINHAS = { "idioma", "qualidade", "brilho", "balanco", "reduzir", "sons", "legendas", "volume", "musica", "sensibilidade", "voz", "megafone" }
local function rotulo(chave, v)
	if type(v) == "boolean" then return L(v and "sim" or "nao") end
	return L("op_" .. v)
end
function Menus.config(volta)
	Paineis.abrir("config", 664, 292, function(q, alca)
		alca.refazer = function() Menus.config(volta) end
		porCima(volta)(alca)
		local p = S.papel(q, { Size = OFF(664, 292) }, 0)
		S.texto(p, "HOTEL BLACKWOOD", { Position = OFF(20, 9), Size = OFF(240, 24), Font = F.titulo, TextSize = 25, TextColor3 = C.tinta, TextXAlignment = ESQ })
		S.texto(p, L("cf_titulo"), { Position = OFF(270, 14), Size = OFF(220, 16), Font = F.placa, TextSize = 15, TextColor3 = C.vinho, TextXAlignment = ESQ })
		novo("Frame", p, { Position = OFF(20, 38), Size = OFF(624, 1), BackgroundColor3 = C.tintaFraca })
		local _ = S.botao(q, { Position = OFF(520, 5), Size = OFF(126, 30) }, L("fechar"), function() Paineis.fechar("config") end, { tam = 15 })
		for i, chave in ipairs(LINHAS) do
			local col, lin = math.floor((i - 1) / 6), (i - 1) % 6
			local x, y = 20 + col * 322, 41 + lin * 36
			local f = novo("Frame", p, { Name = "Linha_" .. chave, Position = OFF(x, y), Size = OFF(302, 36), BackgroundTransparency = 1 })
			S.texto(f, L("cf_" .. chave), { Size = OFF(138, 36), Font = F.maquina, TextSize = 14, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, LineHeight = 0.95 })
			local num = Progresso.CONFIG_NUM[chave]
			local valor, enche
			if num then
				local trilho = novo("Frame", f, { AnchorPoint = V2(0, 0.5), Position = OFF(182, 18), Size = OFF(78, 8), BackgroundColor3 = C.papelVelho })
				S.canto(trilho, 0, 0.5)
				S.contorno(trilho, C.tinta, 1, 0.3)
				enche = novo("Frame", trilho, { Size = ESC(0, 1), BackgroundColor3 = C.vinho })
				S.canto(enche, 0, 0.5)
			else
				valor = S.texto(f, "", { Position = OFF(176, 0), Size = OFF(90, 36), Font = F.maquina, TextSize = 14, TextColor3 = C.vinho, TextWrapped = true, LineHeight = 0.95 })
			end
			local function mostrar()
				local v = Estado.config[chave]
				if num then enche.Size = ESC((v - num[1]) / (num[2] - num[1]), 1) else valor.Text = rotulo(chave, v) end
			end
			local function mudar(dir)
				local v = Estado.config[chave]
				if num then
					local passo = (num[2] - num[1]) / 10
					v = math.clamp(math.floor((v + dir * passo) * 100 + 0.5) / 100, num[1], num[2])
				else
					local op = Progresso.CONFIG[chave]
					local at = table.find(op, v) or 1
					v = op[(at - 1 + dir) % #op + 1]
				end
				Estado.definir(chave, v)
				if chave ~= "idioma" then mostrar() end -- trocar o idioma redesenha tudo
			end
			for _, d in ipairs({ { "antes", 140, -1 }, { "depois", 267, 1 } }) do
				local b = S.redondo(f, { Name = d[1], Position = OFF(d[2] + 2, 2), Size = OFF(32, 32) }, { simbolo = d[1] })
				S.ligar(b, function() mudar(d[3]) end)
				if i == 1 and d[3] == 1 then alca.foco = b end
			end
			mostrar()
		end
		S.texto(p, L(Estado.vozNegada and "cf_voz_nao" or "cf_voz_d"), { Position = OFF(20, 259), Size = OFF(624, 30), Font = F.maquina, TextSize = 13, TextColor3 = C.tintaFraca, TextWrapped = true })
	end, sombra(volta))
end

------------------------------------------------------------------------------------------------------------------- como sobreviver
function Menus.ajuda(volta)
	Paineis.abrir("ajuda", 580, 292, function(q, alca)
		alca.refazer = function() Menus.ajuda(volta) end
		porCima(volta)(alca)
		local p = S.papel(q, { Size = OFF(580, 292) }, -0.5)
		S.texto(p, L("menu_ajuda"), { Position = OFF(24, 10), Size = OFF(380, 32), Font = F.titulo, TextSize = 30, TextColor3 = C.vinho, TextXAlignment = ESQ })
		for i = 1, 5 do
			local y = 48 + (i - 1) * 39
			S.texto(p, tostring(i), { Position = OFF(22, y), Size = OFF(26, 36), Font = F.titulo, TextSize = 34, TextColor3 = C.vinho })
			S.texto(p, L("aj_" .. i), { Position = OFF(58, y), Size = OFF(500, 37), Font = F.maquina, TextSize = 15, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, LineHeight = 1 })
		end
		if not Estado.toque then S.texto(p, L(Estado.controle and "aj_controle" or "aj_teclas"), { Position = OFF(24, 250), Size = OFF(400, 34), Font = F.placa, TextSize = 13, TextColor3 = C.tintaFraca, TextWrapped = true, TextXAlignment = ESQ }) end
		alca.foco = S.botao(q, { Position = OFF(440, 246), Size = OFF(124, 38) }, L("fechar"), function() Paineis.fechar("ajuda") end)
	end, sombra(volta))
end

------------------------------------------------------------------------------------------------------------------- arquivo do hotel
function Menus.arquivo(volta, escolhido)
	local tenho, n = {}, 0
	for k in string.gmatch(Estado.meu("Docs", ""), "[^,]+") do tenho[k] = true end
	for _, id in ipairs(Textos.DOCS) do if tenho[id] then n = n + 1 end end
	Paineis.abrir("arquivo", 700, 292, function(q, alca)
		alca.refazer = function() Menus.arquivo(volta, escolhido) end
		porCima(volta)(alca)
		local g = S.placa(q, { Size = OFF(236, 292) }, { canto = 6 })
		S.texto(g, L("arq_conta", { a = n, b = #Textos.DOCS }), { Position = OFF(12, 5), Size = OFF(212, 18), Font = F.placa, TextSize = 14, TextColor3 = C.tinta })
		local folha = nil
		local function mostrar(id)
			escolhido = id
			if folha then folha:Destroy() end
			if id then folha = Paineis.folha(q, id, 250, 0, 450, 246) else
				folha = S.papel(q, { Position = OFF(250, 0), Size = OFF(450, 246) }, -0.8)
				S.texto(folha, L(n > 0 and "arq_escolha" or "arq_falta"), { Font = F.mao, TextSize = 24, TextColor3 = C.tintaFraca })
			end
		end
		local LIN, PASSO, ALT = 33, 36, 258 -- altura de um papel na lista, de um ao outro e o que se vê sem rolar
		local tudo = #Textos.DOCS * PASSO - 3
		local lista = novo("ScrollingFrame", g, { Name = "Lista", Position = OFF(8, 26), Size = OFF(224, ALT), CanvasSize = OFF(0, tudo), Selectable = false })
		for i, id in ipairs(Textos.DOCS) do
			if id == escolhido then lista.CanvasPosition = Vector2.new(0, math.clamp((i - 1) * PASSO + (LIN - ALT) / 2, 0, tudo - ALT)) end
			local f = novo("Frame", lista, { Position = OFF(0, (i - 1) * PASSO), Size = OFF(214, LIN), BackgroundColor3 = tenho[id] and C.papel or C.escuro, BackgroundTransparency = tenho[id] and 0.1 or 0.55 })
			S.canto(f, 2)
			S.texto(f, tenho[id] and L(id) or L("arq_falta"), { Position = OFF(10, 0), Size = OFF(200, LIN), Font = F.maquina, TextSize = 14, TextColor3 = C.tinta, TextTransparency = tenho[id] and 0 or 0.35, TextXAlignment = ESQ, TextTruncate = Enum.TextTruncate.AtEnd })
			if tenho[id] then
				local b = novo("TextButton", f, { Name = "Botao", Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
				S.ligar(b, function() mostrar(id) end, f)
				alca.foco = alca.foco or b
			end
		end
		mostrar(escolhido)
		local b = S.botao(q, { Position = OFF(410, 254), Size = OFF(130, 38) }, L("fechar"), function() Paineis.fechar("arquivo") end)
		alca.foco = alca.foco or b
	end, sombra(volta))
end

------------------------------------------------------------------------------------------------------------------- loja
--- nome e preço vêm do Roblox; quem cobra é a janela do Roblox e quem concede é o servidor (Modules/Passes)
function Menus.loja(volta)
	if not temLoja() then return end
	local Mercado = game:GetService("MarketplaceService")
	Paineis.abrir("loja", 560, 292, function(q, alca)
		alca.refazer = function() Menus.loja(volta) end
		porCima(volta)(alca)
		local p = S.papel(q, { Size = OFF(560, 292) }, 0.4)
		S.texto(p, L("menu_loja"), { Position = OFF(24, 10), Size = OFF(380, 32), Font = F.titulo, TextSize = 30, TextColor3 = C.vinho, TextXAlignment = ESQ })
		for i, x in ipairs(Passes.ativos(Ids.passes)) do
			local y = 50 + (i - 1) * 34
			local nome = S.texto(p, "…", { Position = OFF(26, y), Size = OFF(350, 30), Font = F.maquina, TextSize = 16, TextColor3 = C.tinta, TextXAlignment = ESQ, TextTruncate = Enum.TextTruncate.AtEnd })
			local tenho = Estado.eu:GetAttribute("Passe_" .. x.chave) == true
			local _, _, t = S.botao(q, { Position = OFF(400, y - 1), Size = OFF(136, 30) }, tenho and L("loja_seu") or "…", function()
				if not Estado.eu:GetAttribute("Passe_" .. x.chave) then Mercado:PromptGamePassPurchase(Estado.eu, x.id) end
			end, { tam = 14 })
			task.spawn(function()
				local ok, info = pcall(function() return Mercado:GetProductInfoAsync(x.id, Enum.InfoType.GamePass) end)
				if not ok or not p.Parent then return end
				nome.Text = info.Name
				if not tenho then t.Text = info.PriceInRobux and L("loja_preco", { n = info.PriceInRobux }) or L("loja_fora") end
			end)
		end
		alca.foco = S.botao(q, { Position = OFF(420, 246), Size = OFF(124, 38) }, L("fechar"), function() Paineis.fechar("loja") end)
	end, sombra(volta))
end

--- idioma ou tamanho da tela mudou
function Menus.refazer() if principal then Menus.principal() end Paineis.refazer() end

return Menus
