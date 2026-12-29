-- Paineis: telas que ocupam as mãos (Story: FACELESS-SISTEMAS): teclado do elevador, fita de segurança, papel encontrado e a conta no fim.
-- Cada uma é desenhada em unidades fixas e escalada para caber em qualquer tela. Enquanto uma está aberta, o mouse fica solto (botão Modal),
-- os comandos do jogo param (Estado.painel) e o controle navega pelos botões.
local Pn = {}
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Textos = require(Shared:WaitForChild("Textos"))
local Ids = require(Shared:WaitForChild("Ids"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local S = require(script.Parent:WaitForChild("Estilo"))
local novo, C, F, L = S.novo, S.C, S.F, Estado.L
local OFF, ESC, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new
local ESQ, DIR, TOPO = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top

local gui, fundo
local aberto = nil -- { nome, quadros (fn(dt)), ... }

local function telas()
	if not gui then
		fundo = S.tela("PaineisFundo", 28, { cheia = true })
		gui = S.tela("Paineis", 30)
	end
	return gui, fundo
end
Pn.telas = telas

--- abre um painel de w x h unidades no centro; montar(q) desenha dentro. o = { escuro (0..1), x (âncora 0..1) } -> alça
function Pn.abrir(nome, w, h, montar, o)
	o = o or {}
	telas()
	Pn.fechar()
	local s = gui.AbsoluteSize
	local k = math.min(s.X / (w + 20), s.Y / (h + 10), 2)
	local modal = novo("TextButton", fundo, { Name = "Modal", Size = ESC(1, 1), BackgroundColor3 = C.noite, BackgroundTransparency = 1 - (o.escuro or 0.6), Modal = true, Selectable = false })
	local q = novo("Frame", gui, { Name = nome, AnchorPoint = V2(o.x or 0.5, 0.5), Position = ESC(o.x or 0.5, 0.5), Size = OFF(w, h), BackgroundTransparency = 1 })
	novo("UIScale", q, { Scale = k })
	aberto = { nome = nome, q = q, modal = modal, k = k }
	local alca = aberto
	Estado.abrir(nome)
	montar(q, alca)
	if Estado.controle then
		local b = alca.foco or q:FindFirstChildWhichIsA("TextButton", true)
		if b then GuiService.SelectedObject = b end
	end
	return alca
end
function Pn.fechar(nome)
	if not aberto or (nome and aberto.nome ~= nome) then return end
	local a = aberto
	aberto = nil
	a.q:Destroy()
	a.modal:Destroy()
	if GuiService.SelectedObject then GuiService.SelectedObject = nil end
	Estado.fechar(a.nome)
	if a.aoFechar then a.aoFechar() end
end
function Pn.qual() return aberto and aberto.nome or nil end
--- redesenha o painel aberto (idioma trocou, tela girou)
function Pn.refazer() if aberto and aberto.refazer then aberto.refazer() end end
function Pn.passo(dt) if aberto and aberto.quadro then aberto.quadro(dt) end end

------------------------------------------------------------------------------------------------------------------- teclado do elevador
local NUM = { One = 1, Two = 2, Three = 3, Four = 4, Five = 5, Six = 6, Seven = 7, Eight = 8, Nine = 9, Zero = 0 }
function Pn.teclado()
	local dig, travado = {}, false
	Pn.abrir("teclado", 520, 292, function(q, alca)
		alca.refazer = Pn.teclado
		-- o que já se sabe, anotado a lápis
		local nota = S.papel(q, { Position = OFF(4, 34), Size = OFF(222, 212) }, -2.2)
		S.texto(nota, L("tec_dica"), { Position = OFF(14, 10), Size = OFF(194, 40), Font = F.mao, TextSize = 21, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = TOPO })
		local cap = Estado.resumo and Estado.resumo.capitulo
		for i = 1, 3 do
			local d = cap and cap.codigo and cap.codigo[i] or -1
			S.conta(nota, L("fita_n", { i = i }), d >= 0 and tostring(d) or "?", 194, { Position = OFF(14, 66 + (i - 1) * 40), Size = OFF(194, 30) })
		end
		local fechar = S.botao(q, { Position = OFF(4, 256), Size = OFF(110, 34) }, L("fechar"), function() Pn.fechar("teclado") end, { tam = 16 })
		-- a placa do elevador
		local p = S.placa(q, { Position = OFF(250, 0), Size = OFF(268, 292) }, { parafusos = 4, canto = 8 })
		local visor = novo("Frame", p, { Position = OFF(24, 18), Size = OFF(220, 54), BackgroundColor3 = Color3.fromRGB(12, 24, 16) })
		S.canto(visor, 4)
		S.contorno(visor, C.tinta, 2)
		local t = S.texto(visor, "", { Font = F.visor, TextSize = 40, TextColor3 = C.visor })
		local titulo = S.texto(visor, L("tec_titulo"), { Position = OFF(0, 3), Size = UDim2.new(1, 0, 0, 10), Font = F.placa, TextSize = 9, TextColor3 = C.visor, TextTransparency = 0.35 })
		local function mostrar(texto, cor, tam) t.Text, t.TextColor3, t.TextSize = texto, cor or C.visor, tam or 40 end
		local function desenhar()
			local s = {}
			for i = 1, 3 do s[i] = dig[i] and tostring(dig[i]) or "_" end
			mostrar(table.concat(s, " "))
		end
		function alca.digitar(v)
			if travado then return end
			if v == "limpar" then dig = {} elseif v == "ok" then
				if #dig == 3 then
					travado = true
					Estado.pedir("codigo", table.clone(dig))
					task.delay(2.5, function() travado = false end) -- resposta perdida não prende o teclado
				end
				return
			elseif #dig < 3 then table.insert(dig, v) end
			S.aoClicar()
			desenhar()
		end
		--- resposta do servidor: motivo = nil (certo) | "errado" | "faltam"
		function alca.resposta(motivo)
			if not motivo then
				mostrar("OK")
				task.delay(0.7, function() Pn.fechar("teclado") end)
				return
			end
			mostrar(L(motivo == "faltam" and "tec_faltam" or "tec_errado"), motivo == "faltam" and C.lampada or Color3.fromRGB(255, 96, 78), 15)
			t.TextWrapped = true
			task.delay(1.5, function()
				if aberto == alca then
					dig, travado = {}, false
					t.TextWrapped = false
					desenhar()
				end
			end)
		end
		titulo.ZIndex = 2
		local teclas = { 1, 2, 3, 4, 5, 6, 7, 8, 9, "limpar", 0, "ok" }
		for i, v in ipairs(teclas) do
			local col, lin = (i - 1) % 3, math.floor((i - 1) / 3)
			local texto = type(v) == "number" and tostring(v) or (v == "ok" and L("tec_ok") or "C")
			local b = S.redondo(p, { Name = "Tecla_" .. v, Position = OFF(44 + col * 64, 82 + lin * 52), Size = OFF(48, 48) }, { texto = texto, tamTexto = type(v) == "number" and 24 or 16, fonte = type(v) == "number" and F.titulo or F.placa })
			S.ligar(b, function() alca.digitar(v) end)
			if v == 1 then alca.foco = b end
		end
		alca.fechar = fechar
		desenhar()
	end)
end
--- tecla do teclado físico enquanto o painel está aberto -> usou?
function Pn.tecla(nome)
	if not aberto or aberto.nome ~= "teclado" then return false end
	local n = NUM[(nome:gsub("^Keypad", ""))]
	if n then aberto.digitar(n) elseif nome == "Return" or nome == "KeypadEnter" then aberto.digitar("ok") elseif nome == "Backspace" or nome == "Delete" then aberto.digitar("limpar") else return false end
	return true
end
function Pn.respostaTeclado(motivo) if aberto and aberto.resposta then aberto.resposta(motivo) end end

------------------------------------------------------------------------------------------------------------------- televisão antiga
--- tela de tubo: moldura, imagem (ou nada), linhas e brilho que anda -> { tela, passo(t) }
function Pn.tubo(pai, props, imagem)
	local m = novo("Frame", pai, { BackgroundColor3 = Color3.fromRGB(70, 62, 52) })
	for k, v in pairs(props) do m[k] = v end
	S.canto(m, 16)
	S.degrade(m, Color3.fromRGB(255, 250, 240), Color3.fromRGB(120, 110, 100), 90)
	S.contorno(m, C.noite, 2)
	local t = novo("Frame", m, { Name = "Tela", Position = OFF(14, 12), Size = UDim2.new(1, -28, 1, -24), BackgroundColor3 = Color3.fromRGB(16, 22, 24), ClipsDescendants = true })
	S.canto(t, 12)
	if imagem then novo("ImageLabel", t, { Size = ESC(1, 1), Image = "rbxassetid://" .. string.format("%.0f", imagem), ScaleType = Enum.ScaleType.Crop }) end
	local cena = novo("Frame", t, { Name = "Cena", Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
	local linhas = novo("Frame", t, { Name = "Linhas", Size = ESC(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
	for i = 0, 45 do novo("Frame", linhas, { Position = UDim2.new(0, 0, i / 46, 0), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.noite, BackgroundTransparency = 0.72 }) end
	local faixa = novo("Frame", t, { Name = "Faixa", Size = UDim2.new(1, 0, 0.16, 0), BackgroundColor3 = Color3.fromRGB(190, 220, 220), BackgroundTransparency = 0.9, ZIndex = 6 })
	local chuva = novo("Frame", t, { Name = "Chuva", Size = ESC(1, 1), BackgroundColor3 = Color3.fromRGB(200, 214, 214), BackgroundTransparency = 0.95, ZIndex = 6 })
	local r = { base = m, tela = t, cena = cena }
	function r.passo(tempo)
		faixa.Position = ESC(0, (tempo * 0.23) % 1.3 - 0.16)
		local calmo = Estado.config.reduzir
		chuva.BackgroundTransparency = calmo and 0.95 or 0.9 + 0.08 * math.abs(math.sin(tempo * 37) * math.sin(tempo * 23.7))
		if not calmo then cena.Position = OFF(0, math.sin(tempo * 3.1) > 0.985 and 5 or 0) end
	end
	return r
end

local function boneco(pai, x, y, h, cor)
	local c = novo("Frame", pai, { AnchorPoint = V2(0.5, 1), Position = OFF(x, y), Size = OFF(h * 0.34, h), BackgroundTransparency = 1 })
	local corpo = novo("Frame", c, { AnchorPoint = V2(0.5, 1), Position = ESC(0.5, 1), Size = ESC(0.9, 0.74), BackgroundColor3 = cor })
	S.canto(corpo, 0, 0.3)
	local cab = novo("Frame", c, { AnchorPoint = V2(0.5, 0), Position = ESC(0.5, 0), Size = OFF(h * 0.2, h * 0.24), BackgroundColor3 = cor })
	S.canto(cab, 0, 0.5)
	return c
end
-- desenho de cada fita (o número do código aparece na imagem): relógio, porta, gente no saguão
local CENAS = {
	function(q, v)
		local d = novo("Frame", q, { AnchorPoint = V2(0.5, 0.5), Position = ESC(0.5, 0.44), Size = OFF(140, 140), BackgroundColor3 = Color3.fromRGB(176, 190, 184) })
		S.canto(d, 0, 0.5)
		S.contorno(d, Color3.fromRGB(58, 68, 70), 9)
		for i = 1, 12 do
			local a = math.rad(i * 30)
			S.texto(d, tostring(i), { AnchorPoint = V2(0.5, 0.5), Position = OFF(70 + math.sin(a) * 55, 70 - math.cos(a) * 55), Size = OFF(24, 20), Font = F.titulo, TextSize = 19, TextColor3 = Color3.fromRGB(30, 36, 38) })
		end
		for _, p in ipairs({ { v * 30, 38, 6 }, { 0, 52, 4 } }) do
			local e = novo("Frame", d, { AnchorPoint = V2(0.5, 0.5), Position = ESC(0.5, 0.5), Size = OFF(p[3], p[2] * 2), BackgroundTransparency = 1, Rotation = p[1] })
			novo("Frame", e, { Size = ESC(1, 0.5), BackgroundColor3 = Color3.fromRGB(22, 26, 28) })
		end
	end,
	function(q, v)
		for i = 0, 3 do -- corredor que some no escuro
			local f = novo("Frame", q, { AnchorPoint = V2(0.5, 0.5), Position = ESC(0.5, 0.46), Size = ESC(1 - i * 0.2, 1 - i * 0.2), BackgroundColor3 = Color3.fromRGB(74 - i * 16, 88 - i * 19, 88 - i * 19) })
			S.contorno(f, Color3.fromRGB(26, 32, 34), 1)
		end
		local p = novo("Frame", q, { AnchorPoint = V2(0.5, 1), Position = ESC(0.5, 0.86), Size = OFF(92, 158), BackgroundColor3 = Color3.fromRGB(96, 108, 104) })
		S.contorno(p, Color3.fromRGB(20, 26, 28), 5)
		novo("Frame", p, { Position = ESC(0.66, 0), Size = ESC(0.34, 1), BackgroundColor3 = Color3.fromRGB(6, 9, 10) }) -- aberta por dentro
		local n = novo("Frame", p, { AnchorPoint = V2(0.5, 0), Position = ESC(0.33, 0.14), Size = OFF(50, 28), BackgroundColor3 = Color3.fromRGB(196, 206, 196) })
		S.canto(n, 3)
		S.texto(n, "10" .. v, { Font = F.titulo, TextSize = 24, TextColor3 = Color3.fromRGB(24, 28, 30) })
	end,
	function(q, v)
		novo("Frame", q, { Position = ESC(0, 0.62), Size = ESC(1, 0.38), BackgroundColor3 = Color3.fromRGB(66, 78, 78) })
		novo("Frame", q, { Position = ESC(0.3, 0.12), Size = ESC(0.4, 0.5), BackgroundColor3 = Color3.fromRGB(10, 14, 16) })
		local passo = math.min(62, 300 / v)
		for i = 1, v do boneco(q, 184 + (i - (v + 1) / 2) * passo, 188 + (i % 2) * 8, i == v and 132 or 104, i == v and Color3.fromRGB(8, 11, 12) or Color3.fromRGB(140, 154, 150)) end
	end,
}
-- por cima da filmagem (Ids.fitas: pontos em fração da imagem): os ponteiros na hora sorteada e o número do quarto
local SOBRE = {
	function(q, v, f, w, h)
		local r = (f.raio or 0.14) * w
		for _, p in ipairs({ { v * 30, 0.56, 0.085 }, { 0, 0.82, 0.055 } }) do
			local e = novo("Frame", q, { Name = "Ponteiro", AnchorPoint = V2(0.5, 0.5), Position = ESC(f.centro[1], f.centro[2]), Size = OFF(math.max(2, r * p[3]), r * p[2] * 2), BackgroundTransparency = 1, Rotation = p[1] })
			S.canto(novo("Frame", e, { Size = ESC(1, 0.56), BackgroundColor3 = Color3.fromRGB(14, 17, 18) }), 2)
		end
		S.canto(novo("Frame", q, { AnchorPoint = V2(0.5, 0.5), Position = ESC(f.centro[1], f.centro[2]), Size = OFF(r * 0.17, r * 0.17), BackgroundColor3 = Color3.fromRGB(14, 17, 18) }), 0, 0.5)
	end,
	function(q, v, f, w, h)
		S.texto(q, "10" .. v, { Name = "Numero", AnchorPoint = V2(0.5, 0.5), Position = ESC(f.placa[1], f.placa[2]), Size = OFF(w * 0.16, h * 0.1), Font = F.titulo, TextSize = math.floor(w * (f.tam or 0.05)), TextColor3 = Color3.fromRGB(20, 24, 26) })
	end,
}
--- fita de segurança: ev = { i, dur, valor, n }. Imagem filmada no hotel (fita_1, fita_2, fita_3_<vultos>); sem ela, o desenho de CENAS
function Pn.fita(ev)
	local ini = os.clock()
	Pn.abrir("fita", 540, 292, function(q, alca)
		local img = Ids.imagens and (Ids.imagens["fita_" .. ev.i .. "_" .. ev.valor] or Ids.imagens["fita_" .. ev.i])
		local pontos = Ids.fitas and Ids.fitas["fita_" .. ev.i]
		if img and SOBRE[ev.i] and not pontos then img = nil end -- filmagem sem os pontos não mostraria o número
		local w, h = 372, 372 * 338 / 512 -- a tela guarda a proporção da filmagem
		local tv = Pn.tubo(q, { Position = OFF(0, 10), Size = OFF(w + 28, h + 24) }, img)
		if not img then CENAS[ev.i](tv.cena, ev.valor) elseif SOBRE[ev.i] then SOBRE[ev.i](tv.cena, ev.valor, pontos, w, h) end
		S.texto(tv.cena, L("fita_" .. ev.i .. "_a"), { Position = OFF(12, 8), Size = OFF(250, 18), Font = F.visor, TextSize = 14, TextColor3 = C.branco, TextXAlignment = ESQ, ZIndex = 3 })
		local hora = S.texto(tv.cena, "", { Position = UDim2.new(1, -96, 0, 8), Size = OFF(84, 18), Font = F.visor, TextSize = 14, TextColor3 = C.branco, TextXAlignment = DIR, ZIndex = 3 })
		local leg = novo("Frame", tv.cena, { AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = OFF(350, 48), BackgroundColor3 = C.noite, BackgroundTransparency = 0.25, ZIndex = 3 })
		S.texto(leg, L("fita_" .. ev.i .. "_b", { v = ev.valor }), { Position = OFF(8, 2), Size = UDim2.new(1, -16, 1, -4), Font = F.maquina, TextSize = 15, TextColor3 = C.papel, TextWrapped = true })
		-- a fita cassete ao lado, com quanto falta
		local e = S.papel(q, { Position = OFF(416, 8), Size = OFF(120, 104) }, 2)
		S.texto(e, L("fita_n", { i = ev.i }), { Position = OFF(0, 10), Size = OFF(120, 26), Font = F.maquina, TextSize = 21, TextColor3 = C.vinho })
		for i = 0, 1 do
			local c = novo("Frame", e, { AnchorPoint = V2(0.5, 0.5), Position = OFF(38 + i * 44, 66), Size = OFF(34, 34), BackgroundColor3 = C.tinta })
			S.canto(c, 0, 0.5)
			local m = novo("Frame", c, { AnchorPoint = V2(0.5, 0.5), Position = ESC(0.5, 0.5), Size = OFF(5, 22), BackgroundColor3 = C.papelVelho, Name = "Roda" })
			alca["roda" .. i] = m
		end
		local trilho = novo("Frame", q, { Position = OFF(416, 126), Size = OFF(120, 8), BackgroundColor3 = C.escuro, BackgroundTransparency = 0.3 })
		S.canto(trilho, 0, 0.5)
		local cheio = novo("Frame", trilho, { Size = ESC(0, 1), BackgroundColor3 = C.lampada })
		S.canto(cheio, 0, 0.5)
		S.botao(q, { Position = OFF(416, 240), Size = OFF(120, 40) }, L("fechar"), function() Pn.fechar("fita") end, { tam = 16 })
		function alca.quadro()
			local t = os.clock() - ini
			tv.passo(t)
			hora.Text = string.format("03:0%d:%02d", ev.i, math.floor(t) % 60)
			cheio.Size = ESC(math.clamp(t / ev.dur, 0, 1), 1)
			alca.roda0.Rotation, alca.roda1.Rotation = t * 160 % 360, t * 160 % 360
			if t > ev.dur + 2 then Pn.fechar("fita") end
		end
		alca.quadro(0)
	end, { escuro = 0.75 })
end

------------------------------------------------------------------------------------------------------------------- papel encontrado
local MANUSCRITO = { doc_livro = true, doc_hospedes = true, doc_noivos = true, doc_desenho = true, doc_ultima_noite = true, doc_malas = true, doc_mesa = true, doc_cozinha = true }
--- desenha um documento numa área
function Pn.folha(q, id, x, y, w, h)
	local mao = MANUSCRITO[id]
	local p = S.papel(q, { Name = "Folha", Position = OFF(x, y), Size = OFF(w, h) }, -0.8)
	S.texto(p, L(id), { Position = OFF(22, 14), Size = OFF(w - 44, 28), Font = F.titulo, TextSize = 27, TextColor3 = C.vinho, TextXAlignment = ESQ })
	novo("Frame", p, { Position = OFF(22, 45), Size = OFF(w - 44, 1), BackgroundColor3 = C.tintaFraca, BackgroundTransparency = 0.4 })
	S.texto(p, L(id .. "_t"), { Position = OFF(22, 54), Size = OFF(w - 44, h - 66), Font = mao and F.mao or F.maquina, TextSize = mao and 27 or 20, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = TOPO, LineHeight = mao and 1 or 1.1 })
	return p
end
function Pn.documento(id)
	Pn.abrir("documento", 470, 292, function(q, alca)
		alca.refazer = function() Pn.documento(id) end
		Pn.folha(q, id, 0, 0, 470, 246)
		alca.foco = S.botao(q, { Position = OFF(165, 254), Size = OFF(140, 38) }, L("fechar"), function() Pn.fechar("documento") end)
	end)
end

------------------------------------------------------------------------------------------------------------------- a conta
--- fim da partida. ev = { resultado, fugiu, total, linhas = { { chave, valor } }, tempo, n, fugiram, volta (hora do servidor) }
function Pn.resultado(ev)
	Pn.abrir("resultado", 580, 292, function(q, alca)
		alca.refazer = function() Pn.resultado(ev) end
		local venceu = ev.fugiu == true
		local p = S.papel(q, { Position = OFF(0, 0), Size = OFF(322, 292) }, -1)
		S.texto(p, "HOTEL BLACKWOOD", { Position = OFF(0, 10), Size = OFF(322, 28), Font = F.titulo, TextSize = 28, TextColor3 = C.tinta })
		S.texto(p, L("conta_titulo"), { Position = OFF(0, 38), Size = OFF(322, 14), Font = F.placa, TextSize = 13, TextColor3 = C.vinho })
		novo("Frame", p, { Position = OFF(20, 57), Size = OFF(282, 1), BackgroundColor3 = C.tintaFraca, BackgroundTransparency = 0.3 })
		local y = 64
		S.conta(p, L("conta_dif"), L("dif_" .. (Estado.resumo and Estado.resumo.dif or Config.DIFICULDADE_PADRAO)), 282, { Position = OFF(20, y) })
		S.conta(p, L("conta_tempo"), Textos.tempo(ev.tempo), 282, { Position = OFF(20, y + 22) })
		y = y + 50
		local passo = math.min(22, 120 / math.max(1, #ev.linhas)) -- até o risco do total
		for _, l in ipairs(ev.linhas) do
			S.conta(p, L(l.chave), "+" .. l.valor, 282, { Position = OFF(20, y) })
			y = y + passo
		end
		novo("Frame", p, { Position = OFF(20, 236), Size = OFF(282, 2), BackgroundColor3 = C.tinta })
		S.texto(p, L("premio_total"), { Position = OFF(20, 246), Size = OFF(150, 34), Font = F.placa, TextSize = 20, TextColor3 = C.tinta, TextXAlignment = ESQ })
		S.texto(p, tostring(ev.total), { Position = OFF(152, 242), Size = OFF(150, 42), Font = F.titulo, TextSize = 46, TextColor3 = C.vinho, TextXAlignment = DIR })
		-- carimbo
		local carimbo = L(venceu and "vitoria" or "derrota")
		local w = S.largura(carimbo, 30, F.titulo) + 34
		local c = novo("Frame", q, { Name = "Carimbo", AnchorPoint = V2(0.5, 0.5), Position = OFF(math.max(366, 292 + w / 2), 34), Size = OFF(w, 46), BackgroundColor3 = C.papel, BackgroundTransparency = 0.88, Rotation = -7, ZIndex = 4 })
		S.canto(c, 5)
		S.contorno(c, venceu and Color3.fromRGB(58, 132, 78) or C.perigo, 3)
		S.texto(c, carimbo, { Font = F.titulo, TextSize = 30, TextColor3 = venceu and Color3.fromRGB(70, 150, 90) or C.perigo, ZIndex = 4 })
		-- o que o hotel tem a dizer
		if ev.fugiram and ev.fugiram > 0 then S.texto(q, L("fim_conta", { a = ev.n, b = ev.fugiram + 1 }), { Position = OFF(340, 98), Size = OFF(240, 24), Font = F.titulo, TextSize = 25, TextColor3 = C.claro }) end
		S.texto(q, L(venceu and "vitoria_frase" or "derrota_frase"), { Position = OFF(340, 128), Size = OFF(240, 78), Font = F.maquina, TextSize = 15, TextColor3 = C.papel, TextWrapped = true, TextYAlignment = TOPO })
		local resta = S.texto(q, "", { Position = OFF(340, 214), Size = OFF(240, 20), Font = F.maquina, TextSize = 14, TextColor3 = C.papelVelho })
		if Estado.modo == "PARTIDA" then
			alca.foco = S.botao(q, { Position = OFF(370, 244), Size = OFF(180, 44) }, L("sair_partida"), function() Estado.pedir("voltar") end, { parafusos = 2 })
		end
		function alca.quadro()
			local r = Estado.resumo and Estado.resumo.rodada
			local s = r and r.fimAte and math.max(0, math.ceil(r.fimAte - Estado.agora())) or nil
			resta.Text = s and L("volta_em", { a = s }) or ""
		end
		alca.quadro()
	end, { escuro = 0.78 })
end

return Pn
