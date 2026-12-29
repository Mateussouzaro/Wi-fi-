-- Paineis: abertura, profissões, mapa com voto, estoque do ônibus, equipe, opções, ajuda e o resultado (Story: LASTBUS-INTERFACE).
-- Um por vez; N.painel guarda o nome do que está aberto. Todos são "passagens" de papel desenhadas em 800 x 360.
local P = {}
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GenteDados = require(Shared:WaitForChild("GenteDados"))
local Itens = require(Shared:WaitForChild("ItensDados"))
local Profissoes = require(Shared:WaitForChild("Profissoes"))
local Regioes = require(Shared:WaitForChild("Regioes"))
local Rota = require(Shared:WaitForChild("Rota"))
local Regra = require(Shared:WaitForChild("TempestadeRegra"))
local Textos = require(Shared:WaitForChild("Textos"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Radar = require(script.Parent:WaitForChild("Radar"))
local Gente = require(script.Parent:WaitForChild("Gente"))
local C, F, novo = S.C, S.F, S.novo
local eu = N.eu
local U2, V2 = UDim2.fromOffset, Vector2.new
local ESQ = Enum.TextXAlignment.Left

local tela, fundo, g, W, H, K
local folha, vivo -- painel aberto e a função que o mantém em dia
P.resultado = nil

local function sigla(texto, tam, fonte, larg, min) return S.caber(texto, tam, fonte, larg, min) end

--- "Dona Zefa" -> "Zefa": o nome que cabe embaixo de um retrato.
local function apelido(id) return (Gente.ficha(id).nome:gsub("^Dona ", ""):gsub("^Seu ", ""):gsub("^Cabo ", "")) end
local function base(nome, larg, alt, titulo, icone, semFechar)
	local livre, barra = S.barraRoblox(K)
	local esq = (W - larg) / 2
	local recuo = (H - alt) / 2 < barra and esq < livre and livre - esq or 0 -- o título não fica atrás dos botões do Roblox
	local p, faixa = S.passagem(g, { Name = nome, AnchorPoint = V2(0.5, 0.5), Position = U2(W / 2, H / 2), Size = U2(larg, alt) }, { faixa = 34, titulo = titulo, icone = icone, recuo = recuo })
	if not semFechar then
		local b = S.redondo(faixa, { Name = "Fechar", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = U2(28, 28), ZIndex = 3 }, { icone = "fechar", quadrado = 6, cor = C.terracota, transp = 0 })
		S.ligar(b, P.fechar)
	end
	return p
end
P.base = base
--- Onde os painéis são desenhados: grupo escalado, largura e altura em unidades de desenho.
function P.area() return g, W, H end

-- profissões ----------------------------------------------------------------------------------------------------------------------------
local function donos(id)
	local r = {}
	for _, plr in ipairs(Players:GetPlayers()) do if plr:GetAttribute("Prof") == id then table.insert(r, plr == eu and "VOCÊ" or plr.DisplayName) end end
	return r
end
local function profissoes()
	local larg, alt = 640, 318
	local p = base("Profissoes", larg, alt, "QUEM FAZ O QUÊ NESTA VIAGEM", "pessoa")
	local cw, ch = 149, 102
	local cartas = {}
	for i, q in ipairs(Profissoes.LISTA) do
		local x, y = 14 + ((i - 1) % 4) * (cw + 5), 45 + math.floor((i - 1) / 4) * (ch + 5)
		local b = novo("TextButton", p, { Name = q.id, BackgroundColor3 = C.creme, Position = U2(x, y), Size = U2(cw, ch) })
		S.canto(b, 8)
		local aro = S.contorno(b, C.papelSombra, 2)
		local cor = S.hex(q.cor)
		local disco = novo("Frame", b, { BackgroundColor3 = cor, Position = U2(8, 8), Size = U2(38, 38) })
		S.canto(disco, 0, 0.5)
		S.icone(disco, q.id, C.tinta, { Size = UDim2.fromScale(0.72, 0.72) })
		S.texto(b, q.nome, { Name = "Nome", Font = F.placa, TextSize = sigla(q.nome, 14, F.placa, cw - 58, 8), TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(52, 9), Size = U2(cw - 56, 17) })
		local quem = S.texto(b, "", { Name = "Quem", Font = F.texto, TextSize = 13, TextColor3 = C.terracota, TextXAlignment = ESQ, Position = U2(52, 27), Size = U2(cw - 56, 17) })
		S.texto(b, q.frase, { Name = "Frase", Font = F.texto, TextSize = sigla(q.frase, 14, F.texto, cw - 18, 10), TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(9, 50), Size = U2(cw - 16, 17) })
		S.texto(b, q.faz, { Name = "FazMelhor", Font = F.texto, TextSize = 12.5, TextColor3 = C.petroleo, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = Enum.TextYAlignment.Top, Position = U2(9, 69), Size = U2(cw - 14, 30) })
		S.ligar(b, function()
			N.pedir("prof", q.id)
			P.escolhida = q.id
		end)
		cartas[q.id] = { aro = aro, quem = quem, b = b, nome = q }
	end
	local pe = novo("Frame", p, { Name = "Rodape", BackgroundColor3 = C.papelSombra, Position = U2(14, alt - 56), Size = U2(larg - 28, 46) })
	S.canto(pe, 7)
	local faz = S.texto(pe, "", { Name = "Faz", Font = F.placa, TextSize = 14, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(12, 4), Size = U2(larg - 180, 20) })
	S.texto(pe, "Todo mundo faz tudo. O especialista faz melhor e mais rápido.", { Font = F.texto, TextSize = 12, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(12, 24), Size = U2(larg - 180, 17) })
	S.botao(pe, { Name = "Pronto", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = U2(120, 32) }, "PRONTO", P.fechar, { icone = "certo", tam = 15 })
	return p, function()
		local meu = N.meu("Prof")
		for id, c in pairs(cartas) do
			local l = donos(id)
			local quem = #l == 0 and "livre" or l[1]
			if #l > 1 then quem = Textos.curto(quem, 11) .. " +" .. #l - 1 end
			c.quem.TextSize = sigla(quem, 13, F.texto, 91, 10)
			c.quem.Text = S.corta(quem, c.quem.TextSize, F.texto, 91)
			c.aro.Color = id == meu and C.laranja or C.papelSombra
			c.aro.Thickness = id == meu and 3 or 2
			c.b.BackgroundColor3 = id == meu and C.papel or C.creme
		end
		local q = Profissoes.POR_ID[meu or ""]
		faz.Text = q and q.nome .. ": " .. q.faz or "Escolha uma função"
		faz.TextSize = sigla(faz.Text, 14, F.placa, larg - 186, 9)
	end, cartas[N.meu("Prof") or ""] and cartas[N.meu("Prof")].b or cartas.motorista.b
end

-- mapa e voto -----------------------------------------------------------------------------------------------------------------------------
local montar
local function mapa()
	local q, n = Viagem.forquilha(N.bus("S", 0), true) -- a próxima bifurcação, ou a última que passou
	if P.votoDe ~= n then P.voto, P.votoDe = nil, n end
	local OPCOES = {}
	for _, o in ipairs({ { "A", "ESQUERDA: ", C.petroleo }, { "B", "DIREITA: ", C.terracota } }) do
		local l = Regioes.lugar(q, o[1])
		table.insert(OPCOES, { o[1], o[2] .. l.nome, l.icone, o[3], l.tem, l.nome })
	end
	local larg, alt = math.min(700, W - 24), 326
	local p = base("Mapa", larg, alt, "PARA ONDE VAMOS?", "mapa")
	local mw, mh = 268, alt - 52
	local caixa = novo("Frame", p, { Name = "Papel", BackgroundColor3 = C.preto, Position = U2(12, 44), Size = U2(mw, mh) })
	S.canto(caixa, 6)
	local x = Rota.ponto((q.separa + q.s) / 2 + 60, "A")
	local z = select(2, Rota.ponto(0, "T"))
	local r = Radar.novo(caixa, { Position = U2(2, 2), Size = U2(mw - 4, mh - 4) }, { larg = mw - 4, alt = mh - 4, studs = 1280, segue = false, x = x, z = z, ancora = 0.5, eu = true })
	local rotulos = {}
	for _, o in ipairs(OPCOES) do
		local ox, oz = Rota.ponto(q.s, o[1])
		local t = novo("Frame", r.base, { Name = "Rotulo" .. o[1], BackgroundColor3 = o[4], AnchorPoint = V2(0.5, 1), Size = U2(math.max(74, S.largura(o[6], 12, F.placa) + 14), 18), ZIndex = 8 })
		S.canto(t, 4)
		S.contorno(t, C.papel, 1.2)
		S.texto(t, o[6], { Font = F.placa, TextSize = 12, ZIndex = 9 })
		table.insert(rotulos, { t, ox, oz })
	end
	local cx = mw + 24
	local cw = larg - cx - 12
	local cartas = {}
	for i, o in ipairs(OPCOES) do
		local y = 44 + (i - 1) * 116
		local b = novo("TextButton", p, { Name = "Opcao" .. o[1], BackgroundColor3 = C.creme, Position = U2(cx, y), Size = U2(cw, 110) })
		S.canto(b, 8)
		local aro = S.contorno(b, C.papelSombra, 2)
		local f = novo("Frame", b, { BackgroundColor3 = o[4], Size = U2(46, 110) })
		S.canto(f, 8)
		S.icone(f, o[3], C.papel, { Position = U2(23, 34), Size = U2(34, 34) })
		local v = S.texto(f, "0", { Name = "Votos", Font = F.led, TextSize = 18, TextColor3 = C.led, Position = U2(0, 62), Size = U2(46, 24) })
		S.texto(f, "votos", { Font = F.texto, TextSize = 10, Position = U2(0, 86), Size = U2(46, 14) })
		S.texto(b, o[2], { Font = F.placa, TextSize = sigla(o[2], 17, F.placa, cw - 150, 10), TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(56, 6), Size = U2(cw - 150, 22) })
		for k, l in ipairs(o[5]) do
			S.icone(b, l[1], o[4], { Position = U2(65, 40 + (k - 1) * 22), Size = U2(17, 17) })
			S.texto(b, l[2], { Font = F.texto, TextSize = sigla(l[2], 13, F.texto, cw - 88, 9), TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(80, 31 + (k - 1) * 22), Size = U2(cw - 88, 18) })
		end
		local selo = novo("Frame", b, { Name = "Selo", BackgroundColor3 = C.laranja, AnchorPoint = V2(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = U2(82, 20) })
		S.canto(selo, 5)
		local st = S.texto(selo, "VOTAR", { Font = F.placa, TextSize = 12, TextColor3 = C.tinta })
		S.ligar(b, function()
			N.pedir("vota", o[1])
			P.voto = o[1]
			N.avisar("som", "voto")
		end)
		cartas[o[1]] = { b = b, v = v, aro = aro, selo = selo, st = st }
	end
	local pe = S.texto(p, "", { Name = "Situacao", Font = F.texto, TextSize = 13, TextColor3 = C.tintaFraca, TextWrapped = true, TextXAlignment = ESQ, Position = U2(cx, 278), Size = U2(cw, 36) })
	-- na rodoviária, antes de sair, o rodapé vira a escolha do destino
	local pr = novo("Frame", p, { Name = "Destino", BackgroundTransparency = 1, Position = U2(cx, 276), Size = U2(cw, 38), Visible = false })
	local rotas, lb = {}, (cw - 8) / 2
	for i, id in ipairs(Config.SALAS.TRAJETOS) do
		local t = Textos.TRAJETO[id] .. ": KM " .. Viagem.km(id)
		local b = novo("TextButton", pr, { Name = id, BackgroundColor3 = C.creme, Position = U2((i - 1) * (lb + 8), 0), Size = U2(lb, 38) })
		S.canto(b, 7)
		S.icone(b, "abrigo", C.tinta, { Position = U2(20, 19), Size = U2(20, 20) })
		S.texto(b, t, { Font = F.placa, TextSize = sigla(t, 14, F.placa, lb - 44, 9), TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(36, 0), Size = U2(lb - 42, 38) })
		S.ligar(b, function()
			if N.est("Destino") ~= id then N.pedir("destino", id) N.avisar("som", "voto") end
		end)
		rotas[id] = { b = b, aro = S.contorno(b, C.papelSombra, 2) }
	end
	return p, function()
		local s = N.bus("S", 0)
		if select(2, Viagem.forquilha(s, true)) ~= n then return montar("mapa") end -- passou da junção: agora é a bifurcação seguinte
		r.passo()
		for _, k in ipairs(rotulos) do
			local a, b = r.ondeTela(k[2], k[3])
			k[1].Position = U2(math.clamp(a, 40, mw - 44), math.clamp(b - 10, 22, mh - 8))
		end
		local passou = s > q.separa + 40
		local antes = N.fase() == "rodoviaria" and N.est("Ativa") ~= true
		pr.Visible, pe.Visible = antes, not antes
		for id, o in pairs(rotas) do
			local e = N.est("Destino") == id
			o.b.BackgroundColor3 = e and C.laranja or C.creme
			o.aro.Color, o.aro.Thickness = e and C.tinta or C.papelSombra, e and 2.5 or 2
		end
		for lado, c in pairs(cartas) do
			c.v.Text = tostring(N.est("Voto" .. lado, 0))
			local meu = P.voto == lado
			c.aro.Color, c.aro.Thickness = meu and C.laranja or C.papelSombra, meu and 3 or 2
			c.selo.BackgroundColor3 = meu and C.bom or C.laranja
			c.selo.Visible = not passou
			c.st.Text = meu and "SEU VOTO" or "VOTAR"
		end
		local km, kmDe = Rota.kmTexto(s), function(x) return math.floor(x / Rota.KM) end
		local seguinte = Viagem.seguinte(n)
		if not passou then
			pe.Text = "O ônibus está no km " .. km .. ". " .. Regioes.LISTA[q.regiao].caminho .. " se divide no km " .. kmDe(q.separa) .. " e volta a se juntar no km " .. kmDe(q.junta) .. ". Vale a maioria, o voto do navegador conta dois e quem dirige dá a palavra final."
		elseif seguinte then
			pe.Text = "Vocês já passaram da bifurcação (km " .. km .. "). As duas estradas se juntam no km " .. kmDe(q.junta) .. ". A próxima parada fica no km " .. kmDe(seguinte) .. "."
		else
			pe.Text = "Vocês já passaram da bifurcação (km " .. km .. "). O túnel do abrigo fica no km " .. Viagem.km() .. ", sempre em frente."
		end
	end, cartas.A.b
end

-- estoque ---------------------------------------------------------------------------------------------------------------------------------
local function estoque()
	local larg, alt = 620, 314
	local p = base("Estoque", larg, alt, "ESTOQUE DO ÔNIBUS", "mochila")
	local mw = 366
	local function vaga(pai, x, y, w, h)
		local b = novo("TextButton", pai, { BackgroundColor3 = C.creme, Position = U2(x, y), Size = U2(w, h) })
		S.canto(b, 7)
		S.contorno(b, C.papelSombra, 1.5)
		local ic = S.icone(b, "mochila", C.tinta, { Position = UDim2.new(0.5, 0, 0, h * 0.42), Size = U2(h * 0.56, h * 0.56) })
		local nome = S.texto(b, "", { Name = "Nome", Font = F.placa, TextSize = 10, TextColor3 = C.tinta, Position = UDim2.new(0, 0, 1, -17), Size = UDim2.new(1, 0, 0, 14) })
		return b, ic, nome
	end
	S.texto(p, "TOQUE PARA PEGAR", { Font = F.placa, TextSize = 13, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(16, 42), Size = U2(200, 18) })
	local casas = {}
	for i, k in ipairs(Itens.ESTOQUE) do
		local d = Itens.ITENS[k]
		local b, ic, nome = vaga(p, 14 + ((i - 1) % 4) * 90, 64 + math.floor((i - 1) / 4) * 84, 84, 78)
		b.Name = k
		S.trocarIcone(ic, k)
		ic.ImageColor3 = S.hex(d.cor):Lerp(C.tinta, 0.25)
		nome.Text = d.curto
		local q = novo("Frame", b, { Name = "Quantos", BackgroundColor3 = C.tinta, AnchorPoint = V2(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = U2(26, 18) })
		S.canto(q, 5)
		local t = S.texto(q, "0", { Font = F.led, TextSize = 11, TextColor3 = C.led })
		S.ligar(b, function() N.pedir("estoquePega", k) end)
		casas[k] = { b = b, ic = ic, t = t }
	end
	S.texto(p, "BAGAGEIRO (peças grandes)", { Font = F.placa, TextSize = 13, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(16, 234), Size = U2(300, 18) })
	local cargas = S.texto(p, "", { Name = "Cargas", Font = F.texto, TextSize = 14, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = Enum.TextYAlignment.Top, Position = U2(16, 253), Size = U2(mw - 20, 50) })
	local lado = novo("Frame", p, { Name = "Minha", BackgroundColor3 = C.papelSombra, Position = U2(mw + 20, 44), Size = U2(larg - mw - 32, alt - 56) })
	S.canto(lado, 8)
	S.texto(lado, "SUA MOCHILA", { Font = F.placa, TextSize = 14, TextColor3 = C.tinta, Position = U2(0, 5), Size = UDim2.new(1, 0, 0, 18) })
	S.texto(lado, "toque para guardar no ônibus", { Font = F.texto, TextSize = 12, TextColor3 = C.tintaFraca, Position = U2(0, 22), Size = UDim2.new(1, 0, 0, 16) })
	local minhas = {}
	for i = 1, Config.MOCHILA_EXPLORADOR do
		local b, ic, nome = vaga(lado, 11 + ((i - 1) % 2) * 104, 42 + math.floor((i - 1) / 2) * 71, 100, 66)
		b.Name = "Minha" .. i
		minhas[i] = { b = b, ic = ic, nome = nome }
		S.ligar(b, function() if minhas[i].item then N.pedir("estoqueGuarda", minhas[i].item) end end)
	end
	return p, function()
		for k, q in pairs(casas) do
			local n = N.bus("E_" .. k, 0)
			q.t.Text = tostring(n)
			q.b.BackgroundTransparency = n > 0 and 0 or 0.6
			q.ic.ImageTransparency = n > 0 and 0 or 0.65
		end
		local conta, ordem = {}, {}
		for it in string.gmatch(N.bus("Cargas", ""), "[^,]+") do
			if Itens.ITENS[it] then
				if not conta[it] then table.insert(ordem, it) end
				conta[it] = (conta[it] or 0) + 1
			end
		end
		local l = {}
		for _, it in ipairs(ordem) do table.insert(l, conta[it] .. "x " .. Itens.ITENS[it].nome) end
		cargas.Text = #l > 0 and table.concat(l, "   ·   ") or "Vazio. Galões, pneus e baterias entram pelo bagageiro, do lado de fora."
		local i, vagas = 0, N.meu("Vagas", Config.MOCHILA)
		local meus = {}
		for it in string.gmatch(N.meu("Moch", ""), "[^,]+") do table.insert(meus, it) end
		for k, q in ipairs(minhas) do
			i = k
			local it = meus[i]
			q.b.Visible = k <= vagas
			if q.item ~= it or not q.feito then
				q.item, q.feito = it, true
				local d = it and Itens.ITENS[it]
				S.trocarIcone(q.ic, it or "mochila")
				q.ic.ImageColor3 = d and S.hex(d.cor):Lerp(C.tinta, 0.25) or C.tintaFraca
				q.ic.ImageTransparency = d and 0 or 0.7
				q.nome.Text = d and d.curto or "vazio"
			end
		end
	end, casas.agua.b
end

-- equipe -----------------------------------------------------------------------------------------------------------------------------------
local function situacao(plr)
	if plr:GetAttribute("Perdido") then return "levado pelo vento", C.perigo end
	if plr:GetAttribute("Caido") then return "caiu", C.perigo end
	if plr:GetAttribute("Resgate") then return "esperando resgate", C.terracota end
	if N.bus("Motorista", 0) == plr.UserId then return "no volante", C.verde end
	if plr:GetAttribute("BP") then return "a bordo", C.verde end
	return "lá fora", C.terracota
end
local function equipe()
	local larg, alt = 620, 312
	local p = base("Equipe", larg, alt, "A TURMA", "pessoa")
	local linhas = {}
	for i = 1, Config.MAX_JOGADORES do
		local x, y = 14 + ((i - 1) % 2) * 299, 46 + math.floor((i - 1) / 2) * 43
		local f = novo("Frame", p, { Name = "Linha" .. i, BackgroundColor3 = C.creme, Position = U2(x, y), Size = U2(293, 38), Visible = false })
		S.canto(f, 7)
		local disco = novo("Frame", f, { BackgroundColor3 = C.papelSombra, Position = U2(5, 5), Size = U2(28, 28) })
		S.canto(disco, 0, 0.5)
		local ic = S.icone(disco, "pessoa", C.tinta, { Size = UDim2.fromScale(0.74, 0.74) })
		local nome = S.texto(f, "", { Name = "Nome", Font = F.placa, TextSize = 14, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(40, 3), Size = U2(150, 18) })
		local prof = S.texto(f, "", { Name = "Prof", Font = F.texto, TextSize = 11.5, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(40, 20), Size = U2(120, 15) })
		local sit = S.texto(f, "", { Name = "Situacao", Font = F.placa, TextSize = 11.5, TextXAlignment = Enum.TextXAlignment.Right, Position = U2(166, 4), Size = U2(119, 16) })
		local _, enche = S.barra(f, { Position = U2(195, 24), Size = U2(90, 7) }, C.bom)
		linhas[i] = { f = f, disco = disco, ic = ic, nome = nome, prof = prof, sit = sit, enche = enche }
	end
	-- quem subiu nas paradas: retrato, nome e se está com fome
	local carona = novo("Frame", p, { Name = "Carona", BackgroundColor3 = C.papelSombra, Size = U2(592, 48), Visible = false })
	S.canto(carona, 7)
	local conta = S.texto(carona, "", { Name = "Conta", Font = F.placa, TextSize = 11, TextColor3 = C.tintaFraca, TextWrapped = true, Position = U2(6, 0), Size = UDim2.new(0, 62, 1, 0) })
	local lugares, antes = {}, nil
	local function pintarCarona(gente, baixa)
		local chave = tostring(baixa)
		for _, v in ipairs(gente) do chave = chave .. v.id .. tostring(v.fome) .. tostring(v.flagra) end
		if chave == antes then return end
		antes = chave
		for _, o in ipairs(lugares) do o:Destroy() end
		lugares = {}
		local cab = 0
		for _, v in ipairs(gente) do if not v.d.bicho then cab = cab + 1 end end
		conta.Text = "A BORDO\n" .. cab .. " DE " .. Config.GENTE.MAX
		local w = math.min(104, 518 / #gente)
		for i, v in ipairs(gente) do
			local f = novo("Frame", carona, { Name = "Carona_" .. v.id, BackgroundTransparency = 1, Position = UDim2.new(0, 70 + (i - 1) * w, 0, 0), Size = UDim2.new(0, w - 3, 1, 0) })
			local tam = baixa and 32 or 44
			S.retrato(f, v.id, { AnchorPoint = V2(0, 1), Position = UDim2.new(0, 0, 1, -1), Size = U2(tam, tam) })
			local nome = apelido(v.id)
			S.texto(f, nome, { Name = "Nome", Font = F.placa, TextSize = sigla(nome, 12.5, F.placa, w - tam - 5, 8), TextColor3 = C.tinta, TextXAlignment = ESQ, Position = UDim2.new(0, tam + 1, 0.5, -15), Size = U2(w - tam - 4, 15) })
			S.texto(f, v.fome and "COM FOME" or v.d.bicho and "no corredor" or "bem", { Name = "Situacao", Font = F.texto, TextSize = 11, TextColor3 = v.fome and C.perigo or C.petroleo, TextXAlignment = ESQ, Position = UDim2.new(0, tam + 1, 0.5, 0), Size = U2(w - tam - 4, 14) })
			table.insert(lugares, f)
		end
	end
	return p, function()
		local l = Players:GetPlayers()
		local gente = Gente.aBordo()
		local fileiras = math.max(#gente > 0 and 1 or 2, math.ceil(#l / 2))
		local alto = 52 + fileiras * 43 -- a folha cresce com a turma
		carona.Visible = #gente > 0
		if #gente > 0 then
			local baixa = fileiras > 5
			carona.Position, carona.Size = U2(14, 47 + fileiras * 43), U2(592, baixa and 34 or 48)
			alto = alto + (baixa and 38 or 54)
			pintarCarona(gente, baixa)
		end
		if p.Size.Y.Offset ~= alto then p.Size = U2(larg, alto) end
		for i, q in ipairs(linhas) do
			local plr = l[i]
			q.f.Visible = plr ~= nil
			if plr then
				local d = Profissoes.POR_ID[plr:GetAttribute("Prof") or ""]
				q.nome.Text = plr.DisplayName .. (plr == eu and " (você)" or "")
				q.nome.TextSize = sigla(q.nome.Text, 14, F.placa, 122, 8)
				q.prof.Text = d and d.nome or "SEM FUNÇÃO"
				q.disco.BackgroundColor3 = d and S.hex(d.cor) or C.papelSombra
				S.trocarIcone(q.ic, d and d.id or "pessoa")
				local t, cor = situacao(plr)
				q.sit.Text, q.sit.TextColor3 = t, cor
				local v = plr:GetAttribute("Vida") or 100
				q.enche(v / 100, v <= 25 and C.perigo or v <= 50 and C.laranja or C.bom)
			end
		end
	end
end

-- opções e ajuda ----------------------------------------------------------------------------------------------------------------------------
local QUALIDADES = { { "auto", "AUTO" }, { 1, "LEVE" }, { 2, "MÉDIA" }, { 3, "ALTA" } }
local function opcoes()
	local larg, alt = 560, 326
	local p = base("Opcoes", larg, alt, "OPÇÕES", "menu")
	local prim
	local pinta = {}
	local function passo(y, nome, texto, icone, min, max, inc)
		S.icone(p, icone, C.petroleo, { Position = U2(30, y + 15), Size = U2(22, 22) })
		S.texto(p, texto, { Font = F.placa, TextSize = 14, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(48, y), Size = U2(96, 30) })
		local bar, enche = S.barra(p, { Position = U2(180, y + 11), Size = U2(68, 8) }, C.laranja)
		local function muda(d) N.opcao(nome, math.floor(math.clamp(N.config[nome] + d, min, max) * 100 + 0.5) / 100) end
		local a = S.botao(p, { Position = U2(148, y + 1), Size = U2(28, 28) }, "−", function() muda(-inc) end, { cor = C.papelSombra, tam = 20 })
		S.botao(p, { Position = U2(252, y + 1), Size = U2(28, 28) }, "+", function() muda(inc) end, { cor = C.papelSombra, tam = 20 })
		prim = prim or a
		table.insert(pinta, function() enche((N.config[nome] - min) / (max - min)) end)
		return bar
	end
	passo(46, "volume", "VOLUME", "som", 0, 1, 0.1)
	passo(82, "musica", "MÚSICA", "radio", 0, 1, 0.1)
	passo(118, "sensibilidade", "CÂMERA", "camera", 0.4, 2, 0.2)
	local function chave(x, y, w, nome, texto, dica)
		local b = novo("TextButton", p, { Name = nome, BackgroundColor3 = C.creme, Position = U2(x, y), Size = U2(w, 32) })
		S.canto(b, 7)
		S.contorno(b, C.papelSombra, 1.5)
		S.texto(b, texto, { Font = F.placa, TextSize = 13, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(10, 1), Size = U2(w - 70, 17) })
		S.texto(b, dica, { Font = F.texto, TextSize = 10.5, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(10, 16), Size = U2(w - 70, 14) })
		local trilho = novo("Frame", b, { BackgroundColor3 = C.bom, AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = U2(40, 20) })
		S.canto(trilho, 0, 0.5)
		local pino = novo("Frame", trilho, { BackgroundColor3 = C.papel, Position = U2(22, 2), Size = U2(16, 16) })
		S.canto(pino, 0, 0.5)
		S.ligar(b, function() N.opcao(nome, not N.config[nome]) end)
		table.insert(pinta, function()
			local sim = N.config[nome] == true
			trilho.BackgroundColor3 = sim and C.bom or C.tintaFraca
			pino.Position = U2(sim and 22 or 2, 2)
		end)
	end
	chave(296, 46, 250, "legendas", "LEGENDAS", "falas do rádio e sons importantes")
	chave(296, 82, 250, "tremor", "TREMOR DA TELA", "desligue se der enjoo")
	chave(296, 118, 250, "clarao", "CLARÕES", "relâmpagos fortes na tela")
	chave(20, 156, 526, "automatica", "DIREÇÃO AUTOMÁTICA", "quem dirige só acelera e freia: o ônibus faz as curvas e desvia sozinho")
	S.texto(p, "QUALIDADE", { Font = F.placa, TextSize = 14, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(20, 196), Size = U2(110, 30) })
	local bq = {}
	for i, q in ipairs(QUALIDADES) do
		local b = S.botao(p, { Name = "Q" .. q[2], Position = U2(148 + (i - 1) * 100, 196), Size = U2(94, 30) }, q[2], function() N.opcao("qualidade", q[1]) end, { cor = C.papelSombra, tam = 14 })
		bq[i] = b
	end
	local info = S.texto(p, "", { Name = "Quadros", Font = F.texto, TextSize = 12, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(148, 228), Size = U2(390, 16) })
	S.botao(p, { Name = "Ajuda", Position = U2(20, 252), Size = U2(168, 34) }, "COMO JOGAR", function() P.abrir("ajuda") end, { icone = "alerta", tam = 15 })
	if workspace:GetAttribute("Modo") ~= "TERMINAL" then
		S.botao(p, { Name = "Turma", Position = U2(196, 252), Size = U2(168, 34) }, "A TURMA", function() P.abrir("equipe") end, { icone = "pessoa", tam = 15, cor = C.papelSombra })
		S.botao(p, { Name = "Mapa", Position = U2(372, 252), Size = U2(168, 34) }, "MAPA", function() P.abrir("mapa") end, { icone = "mapa", tam = 15, cor = C.papelSombra })
	end
	local volta = N.est("Terminal") == true
	S.texto(p, "LAST BUS  ·  demonstração: rodoviária ao abrigo do km " .. Viagem.km(), { Font = F.texto, TextSize = 12, TextColor3 = C.tintaFraca, Position = U2(volta and 20 or 0, 293), Size = U2(volta and 340 or larg, 20),
		TextXAlignment = volta and ESQ or Enum.TextXAlignment.Center })
	if volta then -- sai da viagem no meio: pergunta antes
		local certeza, tv = false, nil
		_, tv = S.botao(p, { Name = "VoltarTerminal", Position = U2(372, 290), Size = U2(168, 30) }, "VOLTAR AO TERMINAL", function()
			if certeza then
				N.pedir("terminal")
				P.fechar()
			else
				certeza = true
				tv.Text = "SAIR DESTA VIAGEM?"
			end
		end, { icone = "seta", tam = 12, cor = C.terracota, tinta = C.papel })
	end
	return p, function()
		for _, fn in ipairs(pinta) do fn() end
		for i, q in ipairs(QUALIDADES) do bq[i].BackgroundColor3 = N.config.qualidade == q[1] and C.laranja or C.papelSombra end
		info.Text = "Agora: " .. ({ "leve", "média", "alta" })[N.qualidade()] .. ", " .. math.floor(N.fps + 0.5) .. " quadros por segundo neste aparelho"
	end, prim
end

local function ajuda()
	local larg, alt = 640, 340
	local p = base("Ajuda", larg, alt, "COMO SOBREVIVER À VIAGEM", "alerta")
	for i, q in ipairs(Textos.AJUDA) do
		local x, y = 14 + ((i - 1) % 2) * 309, 46 + math.floor((i - 1) / 2) * 72
		local f = novo("Frame", p, { BackgroundColor3 = C.creme, Position = U2(x, y), Size = U2(303, 66) })
		S.canto(f, 7)
		local d = novo("Frame", f, { BackgroundColor3 = C.petroleo, Position = U2(8, 11), Size = U2(44, 44) })
		S.canto(d, 0, 0.5)
		S.icone(d, q[1], C.papel, { Size = UDim2.fromScale(0.7, 0.7) })
		S.texto(f, q[2], { Font = F.placa, TextSize = 14, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(60, 5), Size = U2(238, 17) })
		S.texto(f, q[3], { Font = F.texto, TextSize = 13.5, TextColor3 = C.tintaFraca, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = Enum.TextYAlignment.Top, Position = U2(60, 22), Size = U2(240, 43) })
	end
	-- a última casa é a dica do volante e o botão
	S.texto(p, Textos.dica("dirigir", N.aparelho), { Name = "Dica", Font = F.texto, TextSize = 12.5, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, Position = U2(329, 262), Size = U2(168, 66) })
	local b = S.botao(p, { Name = "Entendi", AnchorPoint = V2(1, 1), Position = UDim2.new(1, -14, 1, -22), Size = U2(120, 38) }, "ENTENDI", P.fechar, { icone = "certo", tam = 15 })
	return p, nil, b
end

-- resultado -----------------------------------------------------------------------------------------------------------------------------------
local function fim()
	local r = P.resultado or { venceu = false, motivo = "todos", km = 0, tempo = 0, juntos = 0, total = 1, jogadores = {} }
	local t = Textos.FIM[r.motivo] or Textos.FIM.todos
	local larg, alt = math.min(740, W - 20), 340
	local p = base("Fim", larg, alt, t[1], r.venceu and "trofeu" or "tornado", true)
	p.Faixa.BackgroundColor3 = r.venceu and C.verde or C.terracota
	p.Faixa.Base.BackgroundColor3 = p.Faixa.BackgroundColor3
	local salvos = r.salvos or {}
	S.texto(p, r.desfecho or t[2], { Name = "Frase", Font = F.texto, TextSize = 14, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(16, 41), Size = U2(larg - 32, 18) })
	local nums = { { "KM", (string.format("%.1f", r.km):gsub("%.", ",")) }, { "TEMPO", Regra.relogio(r.tempo) }, { "JUNTOS", r.juntos .. "/" .. r.total } }
	for i, q in ipairs(nums) do
		local c = S.led(p, { Name = q[1], Position = U2(14 + (i - 1) * 88, 64), Size = U2(82, 40) }, q[2], 14)
		c.Texto.Size, c.Texto.Position = UDim2.new(1, 0, 0, 24), U2(0, 3)
		S.texto(c, q[1], { Font = F.placa, TextSize = 9.5, TextColor3 = C.papelSombra, Position = U2(0, 26), Size = UDim2.new(1, 0, 0, 12), ZIndex = 4 })
	end
	-- a minha passagem carimbada
	local minha, outros = nil, {}
	for _, j in ipairs(r.jogadores or {}) do if j.uid == eu.UserId then minha = j else table.insert(outros, j) end end
	local mw = 258
	if minha then
		local f = novo("Frame", p, { Name = "Minha", BackgroundColor3 = C.creme, Position = U2(14, 112), Size = U2(mw, 150) })
		S.canto(f, 8)
		S.contorno(f, C.laranja, 2.5)
		S.icone(f, minha.prof or "pessoa", C.petroleo, { Position = U2(30, 28), Size = U2(38, 38) })
		S.texto(f, minha.nome, { Font = F.texto, TextSize = 13, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(56, 8), Size = U2(mw - 64, 16) })
		S.texto(f, minha.titulo, { Name = "Titulo", Font = F.placa, TextSize = sigla(minha.titulo, 19, F.placa, mw - 66, 10), TextColor3 = C.terracota, TextXAlignment = ESQ, Position = U2(56, 23), Size = U2(mw - 62, 24) })
		S.texto(f, "“" .. minha.frase .. "”", { Name = "Frase", Font = F.texto, TextSize = 14, TextColor3 = C.tinta, TextWrapped = true, Position = U2(12, 52), Size = U2(mw - 24, 40) })
		local xp = novo("Frame", f, { BackgroundColor3 = C.petroleo, Position = U2(12, 100), Size = U2(mw - 24, 38) })
		S.canto(xp, 7)
		S.icone(xp, "estrela", C.led, { Position = U2(20, 19), Size = U2(24, 24) })
		S.texto(xp, "+" .. minha.xp .. " XP", { Font = F.placa, TextSize = 19, TextColor3 = C.led, TextXAlignment = ESQ, Position = U2(38, 0), Size = U2(100, 38) })
		S.texto(xp, "total " .. minha.total, { Font = F.texto, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Position = U2(120, 0), Size = U2(mw - 24 - 130, 38) })
	end
	-- os outros
	local ox = mw + 24
	local ow = larg - ox - 14
	local volta = N.est("Terminal") == true
	local sobra = larg - (volta and 492 or 300)
	local grande = #salvos > 0 and #outros <= 2 -- com pouca gente na lista, os resgatados ganham o lugar de honra
	if #outros > 0 then
		local cols = #outros > 5 and 2 or 1
		local linhas = math.ceil(#outros / cols)
		local lh = math.min(40, 198 / linhas)
		for i, j in ipairs(outros) do
			local w = (ow - (cols - 1) * 6) / cols
			local f = novo("Frame", p, { Name = "Outro" .. i, BackgroundColor3 = C.creme, Position = U2(ox + ((i - 1) % cols) * (w + 6), 64 + math.floor((i - 1) / cols) * lh), Size = U2(w, lh - 4) })
			S.canto(f, 6)
			S.icone(f, j.prof or "pessoa", j.chegou and C.verde or C.tintaFraca, { Position = U2(17, (lh - 4) / 2), Size = U2(22, 22) })
			S.texto(f, j.nome, { Font = F.texto, TextSize = 12.5, TextColor3 = C.tintaFraca, TextXAlignment = ESQ, Position = U2(34, 1), Size = U2(w - 38, 14) })
			S.texto(f, j.titulo, { Font = F.placa, TextSize = sigla(j.titulo, 13, F.placa, w - 42, 7), TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(34, 14), Size = U2(w - 38, 16) })
		end
	elseif not grande then
		local f = novo("Frame", p, { Name = "Demo", BackgroundColor3 = C.papelSombra, Position = U2(ox, 64), Size = U2(ow, 198) })
		S.canto(f, 8)
		S.icone(f, "abrigo", C.petroleo, { Position = U2(ow / 2, 52), Size = U2(66, 66) })
		S.texto(f, r.venceu and "Viajou só e chegou inteiro." or "Chame os amigos: com mais gente, dá para dividir a parada.", { Font = F.placa, TextSize = 16, TextColor3 = C.tinta, TextWrapped = true, Position = U2(16, 96), Size = U2(ow - 32, 44) })
		S.texto(f, "Em grupo, um vai na bomba, outro na comida e o motorista fica de olho no retrovisor.", { Font = F.texto, TextSize = 13, TextColor3 = C.tintaFraca, TextWrapped = true, Position = U2(16, 142), Size = U2(ow - 32, 44) })
	end
	if #salvos > 0 then -- quem chegou ao abrigo de carona
		local x, y, w, h, tam = 14, 270, sobra - 2, 60, 42
		if grande then
			x, y, w = ox, 64 + #outros * 40, ow
			h, tam = 262 - y, math.min(104, 262 - y - 40)
		end
		local f = novo("Frame", p, { Name = "Resgatados", BackgroundColor3 = C.papelSombra, Position = U2(x, y), Size = U2(w, h) })
		S.canto(f, 8)
		S.texto(f, "RESGATADOS: " .. #salvos, { Name = "Quantos", Font = F.placa, TextSize = grande and 14 or 11.5, TextColor3 = C.tinta, TextXAlignment = ESQ, Position = U2(10, grande and 6 or 3), Size = U2(w - 20, 15) })
		local passo = math.min(grande and 118 or 48, (w - 12) / #salvos)
		tam = math.min(tam, passo)
		local x0 = grande and (w - passo * #salvos) / 2 or 6
		for i, id in ipairs(salvos) do
			S.retrato(f, id, { Name = "Salvo_" .. id, AnchorPoint = V2(0.5, 1), Position = UDim2.new(0, x0 + (i - 0.5) * passo, 1, grande and -19 or -1), Size = U2(tam, tam) })
			if grande then S.texto(f, apelido(id), { Name = "Nome", Font = F.placa, TextSize = sigla(apelido(id), 12.5, F.placa, passo - 4, 7), TextColor3 = C.tinta, Position = UDim2.new(0, x0 + (i - 1) * passo, 1, -18), Size = U2(passo, 16) }) end
		end
	end
	if #salvos == 0 or grande then
		S.texto(p, Textos.demo(Viagem.km()), { Name = "AvisoDemo", Font = F.texto, TextSize = 12.5, TextColor3 = C.tintaFraca, TextWrapped = true, TextXAlignment = ESQ, Position = U2(16, 270), Size = U2(sobra, 62) })
	end
	if volta then
		local _, tv
		_, tv = S.botao(p, { Name = "VoltarTerminal", Position = U2(larg - 464, 270), Size = U2(192, 42) }, "VOLTAR AO TERMINAL", function()
			tv.Text = "VOLTANDO…"
			N.pedir("terminal")
		end, { icone = "porta", tam = 14, cor = C.petroleo, tinta = C.papel })
	end
	local cont = S.texto(p, "", { Name = "Contagem", Font = F.texto, TextSize = 12.5, TextColor3 = C.tintaFraca, Position = U2(larg - 264, 314), Size = U2(250, 16) })
	local b, bt = S.botao(p, { Name = "DeNovo", Position = U2(larg - 264, 270), Size = U2(250, 42) }, "VIAJAR DE NOVO", function()
		P.quero = true
		N.pedir("denovo")
	end, { icone = "volante", tam = 19 })
	return p, function()
		local n, total = N.est("DeNovo", 0), #Players:GetPlayers()
		bt.Text = P.quero and "ESPERANDO " .. n .. "/" .. total or "VIAJAR DE NOVO"
		b.BackgroundColor3 = P.quero and C.bom or C.laranja
		cont.Text = "Volta para a rodoviária em " .. math.max(0, math.ceil((N.est("FimAte", 0) or 0) - N.agora())) .. " s"
	end, b
end

-- abertura -----------------------------------------------------------------------------------------------------------------------------------
local function abertura()
	local p = novo("Frame", g, { Name = "Abertura", BackgroundTransparency = 1, Size = U2(W, H) })
	local s = novo("Frame", p, { Name = "Sombra", BackgroundColor3 = C.preto, Size = UDim2.new(0, W * 0.62, 1, 0) })
	novo("UIGradient", s, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.55, 0.55), NumberSequenceKeypoint.new(1, 1) }) })
	local lw = math.min(320, W * 0.42)
	local meio = math.max(H / 2, lw * 0.25 + 124) -- em tela baixa o logo desce para não encostar nos botões do Roblox
	novo("ImageLabel", p, { Name = "Logo", Image = S.imagem("logo"), Position = U2(26, meio - lw * 0.25 - 62), Size = U2(lw, lw / 2), ScaleType = Enum.ScaleType.Fit })
	local y = meio + lw * 0.25 - 54
	S.texto(p, "Abasteça. Sobreviva. Não deixe ninguém para trás.", { Name = "Subtitulo", Font = F.texto, TextSize = 17, TextXAlignment = ESQ, Position = U2(32, y), Size = U2(420, 22) })
	local b, bt = S.botao(p, { Name = "Jogar", Position = U2(32, y + 32), Size = U2(212, 50) }, "EMBARCAR", function() N.avisar("jogar") end, { icone = "volante", tam = 24 })
	S.botao(p, { Name = "Ajuda", Position = U2(252, y + 32), Size = U2(50, 50) }, "", function() P.abrir("ajuda") end, { icone = "alerta", cor = C.papelSombra })
	local q = S.texto(p, "", { Name = "Quem", Font = F.texto, TextSize = 13, TextColor3 = C.papelSombra, TextXAlignment = ESQ, Position = U2(34, y + 88), Size = U2(420, 18) })
	return p, function()
		local n = #Players:GetPlayers()
		q.Text = (n == 1 and "Só você na rodoviária" or n .. " pessoas neste ônibus") .. "  ·  demonstração até o km " .. Viagem.km()
		bt.Text = N.fase() == "rodoviaria" and "EMBARCAR" or "ENTRAR NA VIAGEM"
		bt.TextSize = N.fase() == "rodoviaria" and 24 or 15
	end, b
end

-- conversa com um sobrevivente ------------------------------------------------------------------------------------------------------------------
-- Uma ficha na parte de baixo da tela, sem escurecer o jogo: retrato, nome, o que ele diz e, na primeira vez, o que dá para reparar nele e no
-- que ele promete. O servidor manda as respostas possíveis em cada momento.
local FICA = { revista = true, troca = true } -- a resposta chega na mesma ficha
local CORES = { vem = "verde", revista = "laranja", carinho = "laranja", troca = "laranja", desce = "terracota" }
local ICONES = { vem = "certo", revista = "busca", carinho = "coracao", troca = "sucata", desce = "porta", nao = "fechar", fecha = "fechar" }
--- Responde: n = número da opção (teclado) ou o nome dela.
function P.responder(o)
	local ev = P.fala
	if not ev or N.painel ~= "conversa" then return end
	if type(o) == "number" then o = ev.opcoes[o] end
	if not o then return end
	if o ~= "fecha" then N.pedir("gente", ev.id, o) end
	if not FICA[o] then P.fechar() end
end
local function conversa()
	local ev = P.fala
	local ficha = GenteDados.GENTE[ev.id]
	local quem = Gente.ficha(ev.id)
	local larg, alt = math.min(620, W - 20), ev.primeira and 176 or 142
	local rosto = 132
	local p, faixa = S.passagem(g, { Name = "Conversa", AnchorPoint = V2(0.5, 1), Position = U2(W / 2, H - 6), Size = U2(larg, alt) }, { faixa = 30, titulo = Textos.maiusculo(quem.nome), recuo = rosto - 4 })
	faixa.Titulo.TextSize = sigla(faixa.Titulo.Text, 17, F.placa, 190, 9)
	local lt = S.largura(faixa.Titulo.Text, faixa.Titulo.TextSize, F.placa) + 12
	S.texto(faixa, quem.quem, { Name = "Quem", Font = F.texto, TextSize = sigla(quem.quem, 13.5, F.texto, larg - rosto - lt - 118, 9), TextColor3 = C.papelSombra, TextXAlignment = ESQ, Position = U2(rosto + 10 + lt, 0), Size = UDim2.new(0, larg - rosto - lt - 112, 1, 0), ZIndex = 2 })
	S.texto(faixa, "", { Name = "Lugares", Font = F.placa, TextSize = 10.5, TextColor3 = C.led, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -112, 0, 0), Size = UDim2.new(0, 74, 1, 0), ZIndex = 2 })
	local x = S.redondo(faixa, { Name = "Fechar", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = U2(26, 26), ZIndex = 3 }, { icone = "fechar", quadrado = 6, cor = C.terracota, transp = 0 })
	S.ligar(x, P.fechar)
	local _, falar = S.retrato(p, ev.id, { AnchorPoint = V2(0, 1), Position = UDim2.new(0, 2, 1, -2), Size = U2(rosto, rosto), ZIndex = 4 })
	local tx, tw = rosto + 8, larg - rosto - 20
	local frase = S.texto(p, ev.texto, { Name = "Frase", Font = F.texto, TextSize = sigla(ev.texto, 17, F.texto, tw * 1.86, 12), TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = ESQ, TextYAlignment = Enum.TextYAlignment.Top, Position = U2(tx, 39), Size = U2(tw, 44) })
	if ev.primeira then
		for i, q in ipairs({ { "busca", ficha.pista, C.petroleo, "Pista" }, { "coracao", quem.diz, C.terracota, "Diz" } }) do
			local y = 84 + (i - 1) * 20
			S.icone(p, q[1], q[3], { Name = "Icone" .. q[4], Position = U2(tx + 8, y + 9), Size = U2(16, 16) })
			S.texto(p, q[2], { Name = q[4], Font = F.texto, TextSize = sigla(q[2], 14, F.texto, tw - 22, 10), TextColor3 = q[3], TextXAlignment = ESQ, Position = U2(tx + 21, y), Size = U2(tw - 20, 18) })
		end
	end
	-- respostas
	local n = #ev.opcoes
	local w = math.min(168, (tw - (n - 1) * 6) / n)
	local primeiro
	for i, o in ipairs(ev.opcoes) do
		local texto = (N.aparelho == "teclado" and i .. "  " or "") .. Textos.GENTE.opcoes[o]
		local cor = C[CORES[o] or "papelSombra"]
		local b = S.botao(p, { Name = "Opcao_" .. o, Position = U2(tx + (i - 1) * (w + 6), alt - 46), Size = U2(w, 38), Modal = true }, texto, function() P.responder(o) end, { icone = ICONES[o], tam = sigla(texto, 14.5, F.placa, w - 42, 8), cor = cor, tinta = (o == "vem" or o == "desce") and C.papel or C.tinta })
		primeiro = primeiro or b
	end
	-- a frase aparece aos poucos
	local letras, desde = utf8.len(ev.texto) or #ev.texto, os.clock()
	local s = letras * 0.02
	if P.dita ~= ev then
		frase.MaxVisibleGraphemes = 0
		S.animar(frase, { MaxVisibleGraphemes = letras }, s, Enum.EasingStyle.Linear)
		P.dita = ev
	end
	local estado, boca = nil, false
	return p, function()
		local v, agora = Gente.de(ev.id), os.clock()
		estado = estado or v and v.estado
		local onde = Gente.lugar(ev.id)
		if not v or v.estado ~= estado or not N.livre() or not onde or (onde - N.lugar()).Magnitude > 17 then return P.fechar() end
		boca = agora < desde + math.max(s, 1.2) and not boca
		falar(boca)
		local cab = 0
		for _, q in ipairs(Gente.aBordo()) do if not q.d.bicho then cab = cab + 1 end end
		faixa.Lugares.Text = estado == "espera" and not v.d.bicho and "A BORDO " .. cab .. "/" .. Config.GENTE.MAX or ""
		if n == 1 and agora > desde + s + math.clamp(letras * 0.05, 2.5, 6) then P.fechar() end -- só restava se despedir
	end, primeiro
end
--- O servidor mandou uma fala da conversa: abre a ficha ou troca o que está escrito nela.
function P.conversa(ev)
	if not GenteDados.GENTE[ev.id] or N.painel and N.painel ~= "conversa" then return end
	P.fala = ev
	Gente.converso(ev.id)
	if N.painel == "conversa" then montar("conversa") else P.abrir("conversa") end
end

P.PAINEIS = { conversa = conversa, profissoes = profissoes, mapa = mapa, estoque = estoque, equipe = equipe, opcoes = opcoes, ajuda = ajuda, fim = fim, abertura = abertura }
local FIXOS = { fim = true, abertura = true, terminal = true, sala = true } -- não fecham no X
local CLAROS = { abertura = true, terminal = true, sala = true } -- não escurecem o jogo; o que se abre em cima deles volta para eles

-- ciclo ---------------------------------------------------------------------------------------------------------------------------------------
local pilha = nil -- painel a que se volta (ajuda aberta em cima da abertura)
local function limpar()
	if folha then folha:Destroy() end
	folha, vivo = nil, nil
end
montar = function(nome)
	limpar()
	local primeiro
	folha, vivo, primeiro = P.PAINEIS[nome]()
	fundo.Visible = not CLAROS[nome] and nome ~= "conversa"
	fundo.BackgroundTransparency = nome == "fim" and 0.35 or 0.5
	if vivo then vivo() end
	if N.aparelho == "controle" and primeiro then pcall(function() GuiService.SelectedObject = primeiro end) end
end

--- Abre um painel (o mesmo nome de novo fecha).
function P.abrir(nome)
	if not P.PAINEIS[nome] or not g then return end
	if N.painel == nome then
		if not FIXOS[nome] then P.fechar() end
		return
	end
	if N.painel == "fim" then return end
	if CLAROS[nome] then pilha = nil elseif CLAROS[N.painel or ""] then pilha = N.painel end
	N.painel = nome
	tela.Enabled = true
	montar(nome)
	if nome ~= "abertura" then
		local pos = folha.Position
		folha.Position = pos + U2(0, 26)
		S.animar(folha, { Position = pos }, 0.22, Enum.EasingStyle.Back)
		N.avisar("som", "papel")
	end
	N.avisar("painel", nome)
end
function P.fechar(forca)
	if not N.painel or FIXOS[N.painel] and forca ~= true then return end
	limpar()
	pcall(function() GuiService.SelectedObject = nil end)
	if N.painel == "conversa" then Gente.converso(nil) end
	N.painel = nil
	if pilha and forca ~= true then
		local volta = pilha
		pilha = nil
		N.painel = volta
		montar(volta)
	else
		pilha = nil
		tela.Enabled = false
	end
	N.avisar("painel", N.painel)
end
--- Mostra o resultado que o servidor mandou.
function P.mostrarFim(r)
	P.resultado, P.quero = r, nil
	if N.painel then P.fechar(true) end
	P.abrir("fim")
end

--- Quatro vezes por segundo: mantém o painel aberto em dia.
function P.passo()
	if N.painel and vivo then vivo() end
	if N.painel == "estoque" and not (N.dentro() or N.livre()) then P.fechar() end
end

function P.redesenhar()
	if not tela then
		tela = S.tela("LB_Paineis", 20, { cheia = false, ligada = false })
		local tf = S.tela("LB_Fundo", 19, { cheia = true })
		fundo = novo("TextButton", tf, { Name = "Fundo", BackgroundColor3 = C.preto, BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), Visible = false, Modal = true })
		fundo.Activated:Connect(function() P.fechar() end)
		tela:GetPropertyChangedSignal("Enabled"):Connect(function() if not tela.Enabled then fundo.Visible = false end end)
	end
	for _, o in ipairs(tela:GetChildren()) do o:Destroy() end
	folha, vivo = nil, nil
	local v = tela.AbsoluteSize
	if v.X < 10 then v = workspace.CurrentCamera.ViewportSize end
	g, W, H, K = S.escalado(tela, v.X, v.Y, N.aparelho == "toque")
	if N.painel then montar(N.painel) end
end

function P.iniciar()
	N.ouvir("abrir", P.abrir)
	N.ouvir("acao", function(nome, comecou, n)
		if not comecou then return end
		if nome == "frase" and N.painel == "conversa" then return P.responder(n) end -- teclas 1 a 4
		local terminal = workspace:GetAttribute("Modo") == "TERMINAL" -- lá não há mapa nem turma da viagem: Terminal cuida dessas teclas
		if not terminal and (nome == "mapa" or nome == "equipe") then P.abrir(nome) elseif (nome == "larga" or nome == "sair") and N.painel then P.fechar() end
	end)
	N.ouvir("config", P.passo)
	N.estado:GetAttributeChangedSignal("Fase"):Connect(function()
		if N.painel == "fim" and N.fase() ~= "fim" then P.fechar(true) end
		if N.fase() == "rodoviaria" then P.voto = nil end
	end)
end

return P
