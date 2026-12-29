-- TerminalPaineis: os painéis do lobby (Story: LASTBUS-SALAS): abertura do terminal, criar sala, lista de salas, teclado do código e, dentro do
-- ônibus, a sala da turma com o botão de começar a partida.
-- Entram na mesma pilha dos painéis da viagem (Paineis.PAINEIS); os números vêm de ReplicatedStorage.Salas por TerminalCena.sala.
local L = { codigo = nil, tamanho = nil, amigos = false, plataforma = nil, digitos = "" }
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Regra = require(Shared:WaitForChild("Config")).SALAS
local Textos = require(Shared:WaitForChild("Textos"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local P = require(script.Parent:WaitForChild("Paineis"))
local A = require(script.Parent:WaitForChild("TerminalCena"))
local C, F, novo = S.C, S.F, S.novo
local eu = N.eu
local U2, V2 = UDim2.fromOffset, Vector2.new
local ESQ, DIR = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local led = function(t) return Textos.semAcento(Textos.maiusculo(t)) end

-- os destinos que o anfitrião escolhe (Config.SALAS.TRAJETOS)
local ROTA = { curta = "VIAGEM CURTA", longa = "VIAGEM LONGA" }

local function salaMinha() return eu:GetAttribute("Sala") end
local function souDono() return salaMinha() and A.sala(salaMinha(), "Dono") == eu.UserId end

--- Placar geral: salas abertas e gente no terminal.
local function movimento()
	local n = 0
	for k = 1, Regra.QUANTAS do
		local e = A.sala(k, "Estado")
		if e == "ABERTA" or e == "SAINDO" then n = n + 1 end
	end
	local g = #Players:GetPlayers()
	return (n == 0 and "Nenhuma sala aberta: crie a primeira" or n == 1 and "1 sala aberta" or n .. " salas abertas") .. "  ·  " .. (g == 1 and "só você no terminal" or g .. " pessoas no terminal")
end

-- abertura --------------------------------------------------------------------------------------------------------------------------------
local function terminal()
	local g, W, H = P.area()
	local p = novo("Frame", g, { Name = "TerminalAbertura", BackgroundTransparency = 1, Size = U2(W, H) })
	local s = novo("Frame", p, { Name = "Sombra", BackgroundColor3 = C.preto, Size = UDim2.new(0, W * 0.72, 1, 0) })
	novo("UIGradient", s, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) }) })
	local topo = math.max(56, H / 2 - 158) -- abaixo dos botões do Roblox
	novo("ImageLabel", p, { Name = "Logo", Image = S.imagem("logo"), Position = U2(28, topo), Size = U2(252, 126), ScaleType = Enum.ScaleType.Fit })
	S.texto(p, "Abasteça. Sobreviva. Não deixe ninguém para trás.", { Name = "Subtitulo", Font = F.texto, TextSize = 17, TextXAlignment = ESQ, Position = U2(34, topo + 128), Size = U2(420, 22) })
	local y = topo + 158
	local prim
	for i, q in ipairs({
		{ "CriarSala", "CRIAR SALA", "de 1 a " .. Regra.MAX .. " pessoas", "volante", C.laranja, C.tinta, function() L.abrirCriar() end },
		{ "EntrarSala", "ENTRAR EM SALA", "lista ou código", "pessoa", C.petroleo, C.papel, function() P.abrir("salas") end },
		{ "Sozinho", "JOGAR SOZINHO", "sai na hora", "banco", C.verde, C.papel, function() N.pedir("sozinho") end },
	}) do
		local b = novo("TextButton", p, { Name = q[1], BackgroundColor3 = q[5], Position = U2(32 + (i - 1) * 156, y), Size = U2(148, 92) })
		S.canto(b, 9)
		S.degrade(b, Color3.fromRGB(255, 255, 255), Color3.fromRGB(206, 202, 196))
		S.contorno(b, C.preto, 1.5, 0.45)
		S.icone(b, q[4], q[6], { Position = U2(74, 27), Size = U2(38, 38) })
		S.texto(b, q[2], { Font = F.placa, TextSize = S.caber(q[2], 17, F.placa, 136, 10), TextColor3 = q[6], Position = U2(6, 48), Size = U2(136, 20) })
		S.texto(b, q[3], { Font = F.texto, TextSize = 13, TextColor3 = q[6], TextTransparency = 0.15, Position = U2(6, 68), Size = U2(136, 17) })
		S.ligar(b, q[7])
		prim = prim or b
	end
	local info = S.texto(p, "", { Name = "Movimento", Font = F.texto, TextSize = 14, TextColor3 = C.papelSombra, TextXAlignment = ESQ, Position = U2(34, y + 100), Size = U2(300, 30) })
	S.botao(p, { Name = "Andar", Position = U2(344, y + 100), Size = U2(156, 30) }, "ANDAR PELO TERMINAL", function() N.avisar("andarTerminal") end, { cor = C.papelSombra, tam = 13 })
	S.botao(p, { Name = "Ajuda", Position = U2(508, y + 100), Size = U2(34, 30) }, "", function() P.abrir("ajuda") end, { icone = "alerta", cor = C.papelSombra })
	S.botao(p, { Name = "Opcoes", Position = U2(548, y + 100), Size = U2(34, 30) }, "", function() P.abrir("opcoes") end, { icone = "menu", cor = C.papelSombra })
	return p, function() info.Text = movimento() end, prim
end

-- criar -----------------------------------------------------------------------------------------------------------------------------------
--- plataforma = a que a pessoa escolheu chegando perto (nil: a primeira livre)
function L.abrirCriar(plataforma)
	L.plataforma = plataforma
	P.abrir("criar")
end
local function criar()
	L.tamanho = L.tamanho or Regra.PADRAO
	local larg, alt = 500, 296
	local p = P.base("CriarSala", larg, alt, L.plataforma and "SALA NO ÔNIBUS " .. L.plataforma or "NOVA SALA", "volante")
	S.texto(p, "QUANTAS PESSOAS?", { Font = F.placa, TextSize = 15, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(20, 46), Size = U2(200, 24) })
	local numero = S.texto(p, "", { Name = "Quantas", Font = F.placa, TextSize = 30, TextColor3 = C.terracota, Position = U2(larg - 146, 42), Size = U2(60, 34) })
	local lugares = {}
	local vivo
	local function muda(n)
		L.tamanho = math.clamp(n, 1, Regra.MAX)
		vivo()
	end
	S.botao(p, { Name = "Menos", Position = U2(larg - 184, 42), Size = U2(38, 34) }, "−", function() muda(L.tamanho - 1) end, { cor = C.papelSombra, tam = 24 })
	S.botao(p, { Name = "Mais", Position = U2(larg - 86, 42), Size = U2(38, 34) }, "+", function() muda(L.tamanho + 1) end, { cor = C.papelSombra, tam = 24 })
	local passo = (larg - 40) / Regra.MAX
	for i = 1, Regra.MAX do
		local b = novo("TextButton", p, { Name = "Lugar" .. i, BackgroundColor3 = C.creme, Position = U2(20 + (i - 1) * passo, 82), Size = U2(passo - 4, 44) })
		S.canto(b, 6)
		local ic = S.icone(b, "pessoa", C.tinta, { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromScale(0.5, 0.42) })
		local t = S.texto(b, tostring(i), { Font = F.placa, TextSize = 10, TextColor3 = C.tintaFraca, Position = U2(0, 29), Size = UDim2.new(1, 0, 0, 13) })
		S.ligar(b, function() muda(i) end)
		lugares[i] = { b, ic, t }
	end
	S.texto(p, "QUEM PODE ENTRAR?", { Font = F.placa, TextSize = 15, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(20, 134), Size = U2(300, 24) })
	local modos = {}
	for i, q in ipairs({ { false, "TODO MUNDO", "qualquer pessoa do terminal", "balao" }, { true, "SÓ AMIGOS", "amigos do Roblox ou quem tiver o código", "coracao" } }) do
		local b = novo("TextButton", p, { Name = i == 1 and "Aberta" or "SoAmigos", BackgroundColor3 = C.creme, Position = U2(20 + (i - 1) * 234, 160), Size = U2(226, 52) })
		S.canto(b, 8)
		local aro = S.contorno(b, C.papelSombra, 2)
		S.icone(b, q[4], C.petroleo, { Position = U2(24, 26), Size = U2(28, 28) })
		S.texto(b, q[2], { Font = F.placa, TextSize = 14, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(46, 7), Size = U2(174, 19) })
		S.texto(b, q[3], { Font = F.texto, TextSize = S.caber(q[3], 12.5, F.texto, 172, 9), TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(46, 26), Size = U2(174, 17) })
		S.ligar(b, function()
			L.amigos = q[1]
			vivo()
		end)
		modos[i] = { b, aro, q[1] }
	end
	local ir, tir = S.botao(p, { Name = "Abrir", Position = U2(larg / 2 - 130, 226), Size = U2(260, 52) }, "", function()
		N.pedir("cria", { tam = L.tamanho, amigos = L.tamanho > 1 and L.amigos, sala = L.plataforma })
	end, { icone = "volante", tam = 21 })
	vivo = function()
		local n = L.tamanho
		numero.Text = tostring(n)
		for i, l in ipairs(lugares) do
			local sim = i <= n
			l[1].BackgroundColor3 = sim and C.laranja or C.creme
			l[2].ImageColor3 = sim and C.tinta or C.papelSombra
			l[3].TextColor3 = sim and C.tinta or C.tintaFraca
		end
		for _, m in ipairs(modos) do
			local sim = m[3] == L.amigos
			m[2].Color, m[2].Thickness = sim and C.laranja or C.papelSombra, sim and 3 or 2
			m[1].BackgroundColor3 = sim and C.papel or C.creme
			m[1].BackgroundTransparency = n == 1 and 0.5 or 0
		end
		tir.Text = n == 1 and "VIAJAR SOZINHO" or "ABRIR A SALA"
	end
	return p, vivo, ir
end

-- lista de salas ---------------------------------------------------------------------------------------------------------------------------
local function salas()
	local larg, alt = 640, 326
	local p = P.base("Salas", larg, alt, "SALAS DO TERMINAL", "pessoa")
	local cartoes = {}
	for k = 1, Regra.QUANTAS do
		local x, y = 14 + ((k - 1) % 2) * 309, 44 + math.floor((k - 1) / 2) * 56
		local f = novo("Frame", p, { Name = "Sala" .. k, BackgroundColor3 = C.creme, Position = U2(x, y), Size = U2(303, 51) })
		S.canto(f, 7)
		local n = novo("Frame", f, { BackgroundColor3 = C.petroleo, Size = U2(44, 51) })
		S.canto(n, 7)
		S.texto(n, tostring(k), { Font = F.placa, TextSize = 26 })
		local nome = S.texto(f, "", { Name = "Nome", Font = F.placa, TextSize = 15, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(54, 6), Size = U2(146, 20) })
		local sub = S.texto(f, "", { Name = "Situacao", Font = F.texto, TextSize = 13, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(54, 27), Size = U2(146, 17) })
		local b, bt = S.botao(f, { Name = "Ir", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = U2(92, 36) }, "", function()
			if A.sala(k, "Estado") == "VAZIA" then L.abrirCriar(k) else N.pedir("entra", k) end
		end, { tam = 15 })
		cartoes[k] = { n = n, nome = nome, sub = sub, b = b, bt = bt }
	end
	local y = 272
	S.botao(p, { Name = "TenhoCodigo", Position = U2(14, y), Size = U2(200, 42) }, "TENHO UM CÓDIGO", function() P.abrir("codigo") end, { icone = "tomada", tam = 15, cor = C.petroleo, tinta = C.papel })
	S.botao(p, { Name = "Qualquer", Position = U2(220, y), Size = U2(200, 42) }, "QUALQUER SALA", function() N.pedir("qualquer") end, { icone = "busca", tam = 15, cor = C.papelSombra })
	S.botao(p, { Name = "Nova", Position = U2(426, y), Size = U2(200, 42) }, "CRIAR SALA", function() L.abrirCriar() end, { icone = "volante", tam = 15 })
	return p, function()
		for k, c in ipairs(cartoes) do
			local e, n, tam = A.sala(k, "Estado") or "VAZIA", A.sala(k, "N") or 0, A.sala(k, "Tam") or 0
			local livre = e == "VAZIA"
			local cheia = n >= tam
			local nome = livre and "Ônibus livre" or "Sala de " .. (A.sala(k, "Nome") or "?")
			c.nome.TextSize = S.caber(nome, 15, F.placa, 144, 11)
			c.nome.Text = S.corta(nome, c.nome.TextSize, F.placa, 146)
			c.nome.TextColor3 = livre and C.tintaFraca or C.tinta
			c.sub.Text = livre and "cabem " .. Regra.MAX or e == "VIAJANDO" and "já saiu" or n .. "/" .. tam .. "  ·  km " .. Viagem.km(A.sala(k, "Trajeto")) .. "  ·  " .. (e == "SAINDO" and "sai em " .. A.falta(k) .. " s" or A.sala(k, "Amigos") and "só amigos" or "aberta")
			c.n.BackgroundColor3 = livre and C.papelSombra or e == "SAINDO" and C.terracota or C.petroleo
			c.bt.Text = livre and "CRIAR" or e == "VIAJANDO" and "SAIU" or cheia and "CHEIA" or "ENTRAR"
			c.b.BackgroundColor3 = livre and C.papelSombra or (cheia or e == "VIAJANDO") and C.creme or C.laranja
		end
	end, cartoes[1].b
end

-- código -----------------------------------------------------------------------------------------------------------------------------------
local CASAS = 4
local function digita(d)
	if d == "apaga" then L.digitos = string.sub(L.digitos, 1, -2)
	elseif #L.digitos < CASAS then L.digitos = L.digitos .. d end
	if #L.digitos == CASAS then
		N.pedir("codigo", tonumber(L.digitos))
		task.delay(0.6, function() L.digitos = "" end)
	end
	if L.vivoCodigo then L.vivoCodigo() end
end
local function codigo()
	L.digitos = ""
	local larg, alt = 268, 322
	local p = P.base("Codigo", larg, alt, "CÓDIGO DA SALA", "tomada")
	local _, visor = S.led(p, { Name = "Visor", Position = U2(20, 46), Size = U2(larg - 40, 46) }, "", 26)
	local prim
	for i, d in ipairs({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "apaga" }) do
		if d ~= "" then
			local x, y = 20 + ((i - 1) % 3) * 77, 100 + math.floor((i - 1) / 3) * 53
			local b = S.botao(p, { Name = "Tecla" .. d, Position = U2(x, y), Size = U2(74, 49) }, d == "apaga" and "←" or d, function() digita(d) end, { cor = d == "apaga" and C.papelSombra or C.creme, tam = 24 })
			prim = prim or b
		end
	end
	L.vivoCodigo = function()
		if not visor.Parent then return end
		local t = {}
		for i = 1, CASAS do t[i] = i <= #L.digitos and string.sub(L.digitos, i, i) or "_" end
		visor.Text = table.concat(t, " ")
	end
	return p, L.vivoCodigo, prim
end

-- a sala da turma: todos sentados no ônibus -------------------------------------------------------------------------------------------------
local LARG = 300
local function membros()
	local r = {}
	for id in string.gmatch(A.sala(salaMinha(), "Ids") or "", "%d+") do table.insert(r, tonumber(id)) end
	return r
end

local function sala()
	local g, W, H = P.area()
	local k = salaMinha() or 1
	local tudo = novo("Frame", g, { Name = "SalaDaTurma", BackgroundTransparency = 1, Size = U2(W, H) })
	local alt = math.min(338, H - 14)
	local p, faixa = S.passagem(tudo, { Name = "PainelSala", AnchorPoint = V2(1, 0.5), Position = U2(W - 10, H / 2), Size = U2(LARG, alt) }, { faixa = 34, titulo = "ÔNIBUS " .. k, icone = "pessoa" })
	A.ocupa = (LARG + 20) / W
	local sair = S.botao(faixa, { Name = "SairSala", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = U2(76, 26), ZIndex = 3 }, "DESCER", function() N.pedir("saiSala") end, { cor = C.terracota, tinta = C.papel, tam = 14 })
	local _, visor = S.led(p, { Name = "CodigoSala", Position = U2(12, 44), Size = U2(LARG - 24, 34) }, "", 17)
	-- lugares
	local area = novo("Frame", p, { Name = "Lugares", BackgroundTransparency = 1, Position = U2(12, 84), Size = U2(LARG - 24, 154) })
	local vagas, desenhado, marcado = {}, nil, nil
	local vivo
	local function desenhar(tam)
		for _, o in ipairs(area:GetChildren()) do o:Destroy() end
		vagas, desenhado = {}, tam
		local cols = tam <= 4 and 2 or tam <= 6 and 3 or 4
		local lin = math.ceil(tam / cols)
		local cw, ch = (LARG - 24 - (cols - 1) * 5) / cols, math.min(74, (154 - (lin - 1) * 5) / lin)
		for i = 1, tam do
			local b = novo("TextButton", area, { Name = "Vaga" .. i, BackgroundColor3 = C.creme, Position = U2(((i - 1) % cols) * (cw + 5), math.floor((i - 1) / cols) * (ch + 5)), Size = U2(cw, ch) })
			S.canto(b, 7)
			local d = ch - 20
			local disco = novo("Frame", b, { Name = "Disco", BackgroundColor3 = C.papelSombra, AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = U2(d, d) })
			S.canto(disco, 0, 0.5)
			local ic = S.icone(disco, "pessoa", C.creme, { Size = UDim2.fromScale(0.7, 0.7) })
			local foto = novo("ImageLabel", disco, { Name = "Foto", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false })
			S.canto(foto, 0, 0.5)
			local nome = S.texto(b, "", { Name = "Nome", Font = F.texto, TextSize = 13, TextColor3 = C.tinta, Position = UDim2.new(0, 3, 1, -17), Size = UDim2.new(1, -6, 0, 16) })
			local leme = S.icone(b, "volante", C.terracota, { Name = "Anfitriao", Position = UDim2.new(1, -12, 0, 12), Size = U2(16, 16), ZIndex = 3, Visible = false })
			local tirar = novo("TextLabel", b, { Name = "Tirar", BackgroundTransparency = 0.05, BackgroundColor3 = C.perigo, Font = F.placa, TextSize = 14, Text = "TIRAR?", Size = UDim2.fromScale(1, 1), ZIndex = 5, Visible = false })
			S.canto(tirar, 7)
			S.ligar(b, function()
				local uid = vagas[i].uid
				if not souDono() or not uid or uid == eu.UserId then return end
				if marcado == uid then
					marcado = nil
					N.pedir("tira", uid)
				else
					marcado = uid
				end
				vivo()
			end)
			vagas[i] = { b = b, ic = ic, foto = foto, nome = nome, leme = leme, tirar = tirar, w = cw - 6 }
		end
	end
	-- o anfitrião ajusta; os outros leem quem cuida da sala
	local ajusta = novo("Frame", p, { Name = "Ajustes", BackgroundTransparency = 1, Position = U2(12, 244), Size = U2(LARG - 24, 34) })
	S.botao(ajusta, { Name = "MenosLugar", Position = U2(0, 1), Size = U2(32, 32) }, "−", function() N.pedir("tamanho", (A.sala(k, "Tam") or 2) - 1) end, { cor = C.papelSombra, tam = 22 })
	local lug = S.texto(ajusta, "", { Name = "Quantos", Font = F.placa, TextSize = 13, TextColor3 = C.tinta, Position = U2(34, 0), Size = U2(70, 34) })
	S.botao(ajusta, { Name = "MaisLugar", Position = U2(106, 1), Size = U2(32, 32) }, "+", function() N.pedir("tamanho", (A.sala(k, "Tam") or 2) + 1) end, { cor = C.papelSombra, tam = 22 })
	local pb, pt = S.botao(ajusta, { Name = "Privada", Position = U2(146, 1), Size = U2(LARG - 24 - 146, 32) }, "", function() N.pedir("privada", not A.sala(k, "Amigos")) end, { cor = C.papelSombra, tam = 13 })
	local cuida = S.texto(p, "", { Name = "Cuida", Font = F.texto, TextSize = 14, TextColor3 = C.tintaFraca, Position = U2(12, 244), Size = U2(LARG - 24, 34) })
	local chama = S.botao(p, { Name = "Chamar", Position = U2(12, 285), Size = U2(LARG - 24, 42) }, "CHAMAR AMIGOS", function() N.avisar("chamarAmigos") end, { icone = "balao", cor = C.petroleo, tinta = C.papel, tam = 16 })
	local passe = S.texto(p, "Passe o código para os amigos entrarem", { Name = "Passe", Font = F.texto, TextSize = 14, TextColor3 = C.tintaFraca, Position = U2(12, 285), Size = U2(LARG - 24, 42) })
	-- começar a partida: embaixo, no meio da vista do ônibus
	local livre = W - LARG - 20
	local lb = math.min(320, livre - 24)
	local parte, tparte = S.botao(tudo, { Name = "Partir", AnchorPoint = V2(0.5, 1), Position = U2(livre / 2, H - 14), Size = U2(lb, 56) }, "COMEÇAR A PARTIDA", function()
		N.pedir(A.sala(k, "Estado") == "SAINDO" and "cancela" or "parte")
	end, { icone = "volante", tam = S.caber("COMEÇAR A PARTIDA", 23, F.placa, lb - 62, 12) })
	local aro = parte:FindFirstChildOfClass("UIStroke")
	aro.Color, aro.Thickness, aro.Transparency = C.papel, 2.5, 0.1
	local espera = novo("Frame", tudo, { Name = "Espera", BackgroundColor3 = C.papel, AnchorPoint = V2(0.5, 1), Position = U2(livre / 2, H - 14), Size = U2(lb, 38) })
	S.canto(espera, 8)
	S.contorno(espera, C.petroleoEscuro, 2)
	local tespera = S.texto(espera, "", { Name = "Texto", Font = F.placa, TextSize = 16, TextColor3 = C.tinta, Position = U2(10, 0), Size = UDim2.new(1, -20, 1, 0) })
	local conta, tconta = S.led(tudo, { Name = "Contagem", AnchorPoint = V2(0.5, 1), Position = U2(livre / 2, H - 80), Size = U2(lb, 48) }, "", 24)
	-- até onde: o anfitrião escolhe, os outros veem a escolhida; na contagem o visor ocupa este lugar
	local rota = novo("Frame", tudo, { Name = "Destino", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 1), Position = U2(livre / 2, H - 78), Size = U2(lb, 50) })
	local rotas = {}
	local rw = (lb - 6) / 2
	for i, id in ipairs(Regra.TRAJETOS) do
		local b = novo("TextButton", rota, { Name = id, BackgroundColor3 = C.papel, Position = U2((i - 1) * (rw + 6), 0), Size = U2(rw, 50) })
		S.canto(b, 8)
		local borda = S.contorno(b, C.petroleoEscuro, 2)
		S.texto(b, ROTA[id], { Font = F.placa, TextSize = S.caber(ROTA[id], 15, F.placa, rw - 14, 10), TextColor3 = C.tinta, Position = U2(0, 7), Size = U2(rw, 19) })
		local onde = "abrigo no km " .. Viagem.km(id)
		S.texto(b, onde, { Name = "Onde", Font = F.texto, TextSize = S.caber(onde, 13.5, F.texto, rw - 14, 9), TextColor3 = C.tinta, Position = U2(0, 26), Size = U2(rw, 17) })
		S.ligar(b, function() if souDono() then N.pedir("trajeto", id) end end)
		rotas[i] = { b, borda, id }
	end
	vivo = function()
		if salaMinha() ~= k then return end
		local tam, e, dono = A.sala(k, "Tam") or 1, A.sala(k, "Estado"), souDono() == true
		if tam ~= desenhado then desenhar(math.max(1, tam)) end
		local ids = membros()
		local anfitriao = A.sala(k, "Dono")
		for i, v in ipairs(vagas) do
			local uid = ids[i]
			if v.uid ~= uid then
				v.uid = uid
				v.foto.Visible = uid ~= nil
				v.foto.Image = uid and "rbxthumb://type=AvatarHeadShot&id=" .. string.format("%.0f", uid) .. "&w=150&h=150" or ""
				v.ic.ImageColor3 = uid and C.petroleo or C.creme
			end
			local plr = uid and Players:GetPlayerByUserId(uid)
			local nome = uid == eu.UserId and "você" or plr and plr.DisplayName or uid and "…" or "livre"
			v.nome.TextSize = S.caber(nome, 13, F.texto, v.w, 9)
			v.nome.Text = S.corta(nome, v.nome.TextSize, F.texto, v.w)
			v.nome.TextColor3 = uid and C.tinta or C.tintaFraca
			v.leme.Visible = uid ~= nil and uid == anfitriao
			v.tirar.Visible = uid ~= nil and uid == marcado and dono
			v.b.BackgroundTransparency = uid and 0 or 0.5
		end
		local saindo, foi = e == "SAINDO", e == "VIAJANDO"
		local nome = A.sala(k, "Nome") or ""
		visor.Text = L.codigo and "CODIGO " .. L.codigo or "..."
		ajusta.Visible, cuida.Visible = dono and not saindo and not foi, not dono or saindo or foi
		cuida.Text = S.corta("Turma de " .. nome, 14, F.texto, 180) .. (A.sala(k, "Amigos") and "  ·  só amigos" or "  ·  aberta")
		lug.Text = tam .. (tam == 1 and " lugar" or " lugares")
		pt.Text = A.sala(k, "Amigos") and "SÓ AMIGOS" or "TODO MUNDO"
		pb.BackgroundColor3 = A.sala(k, "Amigos") and C.laranja or C.papelSombra
		chama.Visible, passe.Visible = L.podeChamar == true and tam > 1, L.podeChamar ~= true and tam > 1
		conta.Visible = saindo or foi
		rota.Visible = not saindo and not foi
		for i, r in ipairs(rotas) do
			local sim = r[3] == A.sala(k, "Trajeto")
			r[1].Visible = dono or sim
			r[1].Position = U2(dono and (i - 1) * (rw + 6) or (lb - rw) / 2, 0)
			r[1].BackgroundColor3 = sim and (dono and C.laranja or C.papel) or C.papelSombra
			r[2].Color, r[2].Thickness = sim and C.papel or C.petroleoEscuro, sim and 2.5 or 1.5
		end
		tconta.Text = foi and "BOA VIAGEM!" or "PARTIDA EM " .. A.falta(k)
		parte.Visible = dono and not foi
		tparte.Text = saindo and "CANCELAR" or "COMEÇAR A PARTIDA"
		parte.BackgroundColor3 = saindo and C.terracota or C.laranja
		espera.Visible = not dono and not foi
		tespera.Text = saindo and "Segurem firme!" or S.corta(nome, 16, F.placa, lb - 200) .. " começa a partida"
	end
	return tudo, vivo, souDono() and parte or sair
end

for nome, fn in pairs({ terminal = terminal, criar = criar, salas = salas, codigo = codigo, sala = sala }) do P.PAINEIS[nome] = fn end

function L.iniciar()
	-- números do teclado no painel do código
	UIS.InputBegan:Connect(function(i)
		if N.painel ~= "codigo" then return end
		if i.KeyCode == Enum.KeyCode.Backspace then return digita("apaga") end
		for d, n in ipairs({ "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }) do
			if i.KeyCode == Enum.KeyCode[n] or i.KeyCode == Enum.KeyCode["Keypad" .. n] then return digita(tostring(d)) end
		end
		if i.KeyCode == Enum.KeyCode.Zero or i.KeyCode == Enum.KeyCode.KeypadZero then digita("0") end
	end)
end

return L
