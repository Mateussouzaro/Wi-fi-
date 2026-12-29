-- Hud: o que fica na tela durante a viagem (Story: LASTBUS-INTERFACE). Placa verde com o objetivo, letreiro de LED com quem embarcou, radar com
-- o tempo da tempestade, necessidades, mochila, botões de contexto, frases, legendas, avisos e marcas no mundo.
-- Unidades de desenho: 800 x 360 (Estilo.escalado). O painel de quem dirige fica em HudMotorista.
local H = {}
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Itens = require(Shared:WaitForChild("ItensDados"))
local Textos = require(Shared:WaitForChild("Textos"))
local maiusculo = Textos.maiusculo
local Regra = require(Shared:WaitForChild("TempestadeRegra"))
local Rota = require(Shared:WaitForChild("Rota"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local E = require(script.Parent:WaitForChild("Entrada"))
local I = require(script.Parent:WaitForChild("Interacao"))
local Radar = require(script.Parent:WaitForChild("Radar"))
local Piloto = require(script.Parent:WaitForChild("Piloto"))
local C, F, novo = S.C, S.F, S.novo
local eu = N.eu
local U2, V2 = UDim2.fromOffset, Vector2.new

local tela, telaMarcas, g, W, HH, K -- ScreenGui, grupo escalado, largura, altura e escala
local u = {} -- peças da tela atual
H.u = u
local memo = {}
--- Só escreve o que mudou.
local function por(o, prop, v)
	local m = memo[o]
	if not m then
		m = {}
		memo[o] = m
	end
	if m[prop] ~= v then
		m[prop] = v
		o[prop] = v
	end
end
H.por = por

H.longe = Textos.longe

-- mensagens -------------------------------------------------------------------------------------------------------------------
local fila, legenda, perigo, chamou = {}, nil, nil, 0
--- Aviso curto no meio de cima. tipo = "aviso" | "bom" | "ruim"
function H.aviso(texto, tipo, s)
	for _, a in ipairs(fila) do
		if a.texto == texto then
			a.ate = os.clock() + (s or 2.6)
			return
		end
	end
	table.insert(fila, 1, { texto = texto, tipo = tipo or "aviso", ate = os.clock() + (s or 2.6) })
	if #fila > 3 then table.remove(fila) end
	H.pintarAvisos()
end
--- Fala com legenda. Fica o tempo de ler.
function H.legenda(quem, texto, s)
	legenda = { quem = quem, texto = texto, ate = os.clock() + (s or math.clamp(#texto * 0.062, 2.4, 7)) }
	H.pintarLegenda()
end
--- Placa amarela de perigo: ev = { titulo, dica, em, tipo }
function H.perigo(ev)
	perigo = { titulo = ev.titulo, dica = ev.dica, ini = os.clock(), dur = math.max(1.5, (ev.em or 3) + 1.2), em = ev.em or 3, icone = ({ rajada = "alerta", raio = "raio", granizo = "nuvem", carro = "alerta", apagao = "lanterna", vaca = "estrela", boiada = "boi", poeirao = "poeira", tornadinho = "tornado" })[ev.tipo] or "alerta" }
	H.pintarPerigo()
end
--- O que veio para a mochila: "+ DIESEL"
function H.pegou(item, de)
	local d = Itens.ITENS[item]
	if not d or not u.toast then return end
	u.toast.Text = (de and maiusculo(de) .. " PASSOU: " or "+ ") .. maiusculo(d.nome)
	u.toast.TextColor3 = S.hex(d.cor):Lerp(C.branco, 0.35)
	u.toastAte = os.clock() + 2.2
	u.toast.Visible = true
end
--- O ônibus buzinou duas vezes: a marca dele aparece para todos por uns segundos.
function H.chamou() chamou = os.clock() + 7 end

-- montagem --------------------------------------------------------------------------------------------------------------------

local NECESSIDADES = { { "Vida", "coracao", C.perigo }, { "Fome", "comida", C.laranja }, { "Sede", "agua", C.agua }, { "Energia", "raio", C.amarelo } }

local function montarTopo()
	local x0, barra = S.barraRoblox(K)
	-- objetivo
	local larg = math.min(320, W - 2 * math.max(130, x0 + 8, 176))
	u.placa = S.placa(g, { Name = "Objetivo", AnchorPoint = V2(0.5, 0), Position = U2(W / 2, 6), Size = U2(larg, 46) })
	u.titulo = S.texto(u.placa, "", { Name = "Titulo", Font = F.placa, TextSize = 17, Position = U2(10, 5), Size = UDim2.new(1, -20, 0, 20), ZIndex = 2 })
	u.sub = S.texto(u.placa, "", { Name = "Sub", Font = F.texto, TextSize = 13.5, TextColor3 = Color3.fromRGB(214, 232, 220), Position = U2(10, 25), Size = UDim2.new(1, -20, 0, 16), ZIndex = 2 })
	u.largPlaca = larg
	-- o que a parada ainda pede: uma barrinha de diesel e uma de água na borda de baixo da placa
	u.pede = {}
	for k, q in ipairs({ { "Diesel", C.laranja }, { "Agua", C.agua } }) do
		local b, enche = S.barra(u.placa, { Name = "Pede" .. q[1], Position = U2(10, 41), Size = U2(larg - 20, 3), Visible = false, ZIndex = 3 }, q[2])
		u.pede[k] = { b = b, enche = enche, cor = q[2] }
	end
	-- letreiro: quem embarcou
	local yLed = math.max(46, barra - 3)
	u.fimEsq = yLed + 97
	u.led, u.ledTexto = S.led(g, { Name = "ABordo", Position = U2(10, yLed), Size = U2(128, 21) }, "", 9)
	-- necessidades
	u.nec = {}
	u.necBase = novo("Frame", g, { Name = "Necessidades", BackgroundColor3 = C.preto, BackgroundTransparency = 0.5, Position = U2(10, yLed + 26), Size = U2(128, 68) })
	S.canto(u.necBase, 6)
	for k, q in ipairs(NECESSIDADES) do
		local y = 4 + (k - 1) * 15.5
		local ic = S.icone(u.necBase, q[2], q[3], { Position = U2(13, y + 7.5), Size = U2(14, 14) })
		local _, enche = S.barra(u.necBase, { Position = U2(25, y + 4), Size = U2(95, 7.5) }, q[3])
		u.nec[q[1]] = { icone = ic, enche = enche, cor = q[3] }
	end
	u.sangra = novo("Frame", g, { Name = "Sangra", BackgroundColor3 = C.perigo, Position = U2(10, yLed + 97), Size = U2(128, 17), Visible = false })
	S.canto(u.sangra, 5)
	S.texto(u.sangra, "FERIDA ABERTA", { Font = F.placa, TextSize = 11, TextColor3 = C.branco })
	-- radar
	local r = 106
	u.radar = Radar.novo(g, { Name = "Radar", AnchorPoint = V2(1, 0), Position = U2(W - 10, 8), Size = U2(r, r) }, { larg = r, alt = r, studs = 460, eu = true })
	S.canto(u.radar.base, 6)
	S.contorno(u.radar.base, C.papel, 2)
	u.km = S.texto(u.radar.base, "KM 0", { Name = "Km", Font = F.placa, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(5, 2), Size = U2(60, 13), ZIndex = 9 })
	S.legivel(u.km, 1.5, 0.1)
	local bm = novo("TextButton", u.radar.base, { Name = "AbrirMapa", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 })
	S.ligar(bm, function() N.avisar("abrir", "mapa") end, novo("Frame", bm, { BackgroundTransparency = 1 }))
	-- tempestade: tempo até ela
	u.tor = novo("Frame", g, { Name = "Tornado", BackgroundColor3 = C.visor, AnchorPoint = V2(1, 0), Position = U2(W - 10, r + 13), Size = U2(r, 24) })
	S.canto(u.tor, 5)
	u.torAro = S.contorno(u.tor, C.bom, 2)
	u.torIcone = S.icone(u.tor, "tornado", C.bom, { Position = U2(14, 12), Size = U2(18, 18) })
	u.torTexto = S.texto(u.tor, "", { Name = "Eta", Font = F.led, TextSize = 13, TextColor3 = C.bom, Position = U2(26, 1), Size = UDim2.new(1, -30, 1, 0) })
	u.previsao = novo("Frame", g, { Name = "Previsao", BackgroundColor3 = C.petroleoEscuro, BackgroundTransparency = 0.15, AnchorPoint = V2(1, 0), Position = U2(W - 14 - r, 82), Size = U2(122, 46), Visible = false })
	S.canto(u.previsao, 5)
	u.previsaoTexto = S.texto(u.previsao, "", { Font = F.texto, TextSize = 11, TextWrapped = true, Position = U2(4, 0), Size = UDim2.new(1, -8, 1, 0) })
	-- menu e equipe
	local xb = W - 10 - r - 38
	local b1, a1 = S.redondo(g, { Name = "Menu", Position = U2(xb, 8), Size = U2(32, 32) }, { icone = "menu", quadrado = 7 })
	S.ligar(b1, function() N.avisar("abrir", "opcoes") end)
	local b2 = S.redondo(g, { Name = "Equipe", Position = U2(xb, 45), Size = U2(32, 32) }, { icone = "pessoa", quadrado = 7 })
	S.ligar(b2, function() N.avisar("abrir", "equipe") end)
	u.menu, u.menuA = b1, a1
end

local function montarMensagens()
	u.avisos = {}
	for k = 1, 3 do
		local f = novo("Frame", g, { Name = "Aviso" .. k, BackgroundColor3 = C.amarelo, AnchorPoint = V2(0.5, 0), Position = U2(W / 2, 58 + (k - 1) * 25), Size = U2(220, 22), Visible = false })
		S.canto(f, 4)
		S.contorno(f, C.preto, 1.5)
		u.avisos[k] = { f = f, t = S.texto(f, "", { Font = F.placa, TextSize = 13, TextColor3 = C.preto }) }
	end
	-- perigo: losango amarelo de estrada
	local p = novo("Frame", g, { Name = "Perigo", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0), Position = U2(W / 2, 62), Size = U2(320, 62), Visible = false, ZIndex = 6 })
	local los = novo("Frame", p, { Name = "Losango", BackgroundColor3 = C.amarelo, AnchorPoint = V2(0.5, 0.5), Position = U2(34, 31), Size = U2(40, 40), Rotation = 45, ZIndex = 7 })
	S.canto(los, 5)
	S.contorno(los, C.preto, 2.5)
	u.perigoIcone = S.icone(p, "alerta", C.preto, { Position = U2(34, 31), Size = U2(30, 30), ZIndex = 8 })
	local cx = novo("Frame", p, { Name = "Caixa", BackgroundColor3 = C.preto, BackgroundTransparency = 0.18, Position = U2(62, 8), Size = U2(256, 46), ZIndex = 6 })
	S.canto(cx, 6)
	u.perigoTitulo = S.texto(cx, "", { Name = "Titulo", Font = F.placa, TextSize = 17, TextColor3 = C.amarelo, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(12, 3), Size = UDim2.new(1, -20, 0, 20), ZIndex = 7 })
	u.perigoDica = S.texto(cx, "", { Name = "Dica", Font = F.texto, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(12, 22), Size = UDim2.new(1, -20, 0, 17), ZIndex = 7 })
	local barra, enche = S.barra(cx, { Position = U2(12, 40), Size = UDim2.new(1, -24, 0, 3), ZIndex = 7 }, C.amarelo)
	u.perigo, u.perigoBarra, u.perigoEnche = p, barra, enche
	-- Última chamada
	local c, ct = S.led(g, { Name = "Chamada", AnchorPoint = V2(0.5, 0), Position = U2(W / 2, 57), Size = U2(330, 41), Visible = false, ZIndex = 5 }, "", 14)
	ct.Size, ct.Position, ct.TextXAlignment = U2(90, 22), U2(224, 2), Enum.TextXAlignment.Left
	u.chamadaTitulo = S.texto(c, "ÚLTIMA CHAMADA", { Name = "Titulo", Font = F.placa, TextSize = 20, TextColor3 = C.led, TextXAlignment = Enum.TextXAlignment.Right, Position = U2(4, 1), Size = U2(212, 23), ZIndex = 4 })
	u.chamada, u.chamadaRelogio = c, ct
	u.chamadaFalta = S.texto(c, "", { Name = "Falta", Font = F.texto, TextSize = 12.5, TextColor3 = C.papel, Position = U2(6, 21), Size = UDim2.new(1, -12, 0, 16), ZIndex = 4 })
	-- legendas
	local l = novo("Frame", g, { Name = "Legenda", BackgroundColor3 = C.preto, BackgroundTransparency = 0.35, AnchorPoint = V2(0.5, 1), Position = U2(W / 2, HH - 58), Size = U2(360, 22), Visible = false, ZIndex = 5 })
	S.canto(l, 5)
	u.legenda, u.legendaTexto = l, S.texto(l, "", { Font = F.texto, TextSize = 14, RichText = true, TextWrapped = true, Position = U2(8, 0), Size = UDim2.new(1, -16, 1, 0), ZIndex = 6 })
	u.toast = S.texto(g, "", { Name = "Pegou", Font = F.placa, TextSize = 14, AnchorPoint = V2(0.5, 1), Position = U2(W / 2, HH - 84), Size = U2(300, 18), Visible = false })
	S.legivel(u.toast, 2, 0.1)
end

-- mochila ---------------------------------------------------------------------------------------------------------------------
local aberto, abertoAte = nil, 0 -- casa com o menu usar/passar/largar aberto; fecha sozinho para a tecla voltar a valer para o mundo
local ITEM_S = 8
local function fecharItem()
	aberto = nil
	if u.itemMenu then u.itemMenu.Visible = false end
end
local function rotulo(t, acao, texto, larg) -- no teclado e no controle o botão diz a tecla
	local d = E.dica(acao)
	local s = d ~= "" and d .. "  " .. texto or texto
	t.TextSize = S.caber(s, 12, F.placa, larg, 9)
	t.Text = S.corta(s, t.TextSize, F.placa, larg)
end
local function abrirItem(k)
	local item = u.vagas[k].item
	if not item or aberto == k then return fecharItem() end
	aberto, abertoAte = k, os.clock() + ITEM_S
	local d = Itens.ITENS[item]
	u.itemNome.Text = maiusculo(d.nome)
	u.itemUso.Text = d.uso or ""
	local amigo = I.amigo(9)
	por(u.itemPassar, "Visible", amigo ~= nil)
	if amigo then rotulo(u.itemPassarT, "usar2", "DAR A " .. maiusculo(Textos.curto(amigo.DisplayName, 10)), 104) end
	u.itemAmigo = amigo
	u.itemMenu.Position = U2(math.clamp(u.vagas[k].x, 140, W - 140), HH - 56)
	u.itemMenu.Visible = true
end
local function usarItem() if aberto then N.pedir("usa", u.vagas[aberto].item) end end
local function darItem() if aberto and u.itemAmigo then N.pedir("passa", u.itemAmigo.UserId, u.vagas[aberto].item) end end
local function largarItem() if aberto then N.pedir("larga", u.vagas[aberto].item) end end
--- Próximo item da mochila (tecla ou controle); depois do último, fecha.
function H.mochila()
	if not u.moch or not u.moch.Visible then return end
	for k = (aberto or 0) + 1, Config.MOCHILA_EXPLORADOR do
		if u.vagas[k].item then return abrirItem(k) end
	end
	if aberto then return fecharItem() end
	H.aviso("MOCHILA VAZIA", "aviso", 1.5)
end
local function montarMochila()
	local n = Config.MOCHILA_EXPLORADOR
	local lado, mao, folga = 34, 42, 5
	u.vagas = {}
	u.moch = novo("Frame", g, { Name = "Mochila", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 1), Position = U2(W / 2, HH - 6), Size = U2(mao + n * (lado + folga), mao) })
	local function vaga(k, x, t, nome)
		local b = novo("TextButton", u.moch, { Name = nome, BackgroundColor3 = C.preto, BackgroundTransparency = 0.45, AnchorPoint = V2(0, 1), Position = U2(x, mao), Size = U2(t, t) })
		S.canto(b, 6)
		local aro = S.contorno(b, k == 0 and C.laranja or C.papel, k == 0 and 2 or 1.2, 0.35)
		local ic = S.icone(b, k == 0 and "mao" or "mochila", C.papel, { Size = UDim2.fromScale(0.68, 0.68), Position = UDim2.fromScale(0.5, 0.45), ImageTransparency = 0.72 })
		local r = S.texto(b, "", { Name = "Nome", Font = F.texto, TextSize = 10, Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 11), ZIndex = 2 })
		S.legivel(r, 1.2, 0.2)
		u.vagas[k] = { b = b, aro = aro, icone = ic, nome = r }
		return b
	end
	S.ligar(vaga(0, 0, mao, "Mao"), function() if N.meu("Mao") then N.pedir("larga") end end)
	for k = 1, n do S.ligar(vaga(k, mao + folga + (k - 1) * (lado + folga), lado, "Vaga" .. k), function() abrirItem(k) end) end
	if N.aparelho ~= "toque" then -- a tecla que abre a mochila, na primeira casa
		local d = novo("Frame", u.vagas[1].b, { Name = "TeclaMochila", BackgroundColor3 = C.papelSombra, AnchorPoint = V2(0.5, 0.5), Position = U2(2, 2), Size = U2(15, 15), ZIndex = 4 })
		S.canto(d, 3)
		S.contorno(d, C.preto, 1)
		S.texto(d, E.dica("mochila"), { Font = F.placa, TextSize = 11, TextColor3 = C.tinta, ZIndex = 5 })
	end
	local m = novo("Frame", g, { Name = "ItemMenu", BackgroundColor3 = C.papel, AnchorPoint = V2(0.5, 1), Size = U2(264, 78), Visible = false, ZIndex = 20, Active = true })
	S.canto(m, 8)
	S.contorno(m, C.petroleoEscuro, 2)
	u.itemNome = S.texto(m, "", { Font = F.placa, TextSize = 14, TextColor3 = C.tinta, Position = U2(8, 4), Size = UDim2.new(1, -16, 0, 17), ZIndex = 21 })
	u.itemUso = S.texto(m, "", { Font = F.texto, TextSize = 11, TextColor3 = C.tintaFraca, Position = U2(8, 20), Size = UDim2.new(1, -16, 0, 15), ZIndex = 21 })
	local function acao(nome, x, larg, texto, cor, fn)
		local b, t = S.botao(m, { Name = nome, Position = U2(x, 40), Size = U2(larg, 31), ZIndex = 21 }, texto, function()
			fn()
			fecharItem()
		end, { cor = cor, tam = 12 })
		t.ZIndex = 22
		return b, t
	end
	local _, t1 = acao("ItemUsar", 8, 64, "USAR", C.laranja, usarItem)
	u.itemPassar, u.itemPassarT = acao("ItemDar", 76, 112, "DAR", C.bom, darItem)
	local _, t3 = acao("ItemLargar", 192, 64, "LARGAR", C.papelSombra, largarItem)
	rotulo(t1, "usar1", "USAR", 58)
	rotulo(t3, "larga", "LARGAR", 58)
	u.itemMenu = m
end

-- botões de ação ----------------------------------------------------------------------------------------------------------------
local function segurar(b, k, alca) -- apertar e segurar com o dedo, o mouse ou o controle
	local dedo
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dedo = i
			alca.acender(true)
			I.apertar(k, true)
		end
	end)
	b.InputEnded:Connect(function(i)
		if i == dedo or i.UserInputType == Enum.UserInputType.MouseButton1 and dedo then
			dedo = nil
			alca.acender(false)
			I.apertar(k, false)
		end
	end)
end

local function montarAcoes()
	local toque = N.aparelho == "toque"
	u.acoes = {}
	if toque then
		local function redondo(k, x, y, t, cor)
			local b, a = S.redondo(g, { Name = "Usar" .. k, Position = U2(x, y), Size = U2(t, t), Visible = false }, { icone = "mao", cor = cor, transp = 0.08, tinta = C.tinta, aro = C.papel })
			local pl = novo("Frame", g, { Name = "Rotulo" .. k, BackgroundColor3 = C.preto, BackgroundTransparency = 0.3, AnchorPoint = V2(1, 1), Position = U2(x + t, y - 5), Size = U2(170, k == 1 and 34 or 20), Visible = false })
			S.canto(pl, 6)
			local t1 = S.texto(pl, "", { Name = "Texto", Font = F.placa, TextSize = k == 1 and 14 or 12, Position = U2(6, k == 1 and 2 or 1), Size = UDim2.new(1, -12, 0, 18) })
			local t2 = k == 1 and S.texto(pl, "", { Name = "Sub", Font = F.texto, TextSize = 12, TextColor3 = C.papelSombra, Position = U2(6, 18), Size = UDim2.new(1, -12, 0, 14) }) or nil
			local bar, enche = S.barra(b, { Position = UDim2.new(0.12, 0, 0.84, 0), Size = UDim2.new(0.76, 0, 0, 6), ZIndex = 4, Visible = false }, C.led)
			segurar(b, k, a)
			u.acoes[k] = { b = b, a = a, pl = pl, t = t1, sub = t2, barra = bar, enche = enche, larg = 158 }
		end
		redondo(1, W - 206, HH - 102, 88, C.laranja)
		redondo(2, W - 92, HH - 170, 62, C.papelSombra)
		local bc, ac = S.redondo(g, { Name = "Corre", Position = U2(W - 262, HH - 60), Size = U2(48, 48) }, { icone = "correr" })
		S.ligar(bc, function() N.pedir("corre", not N.meu("Corre")) end)
		u.corre, u.correA = bc, ac
	else
		for k = 1, 2 do
			local f = novo("Frame", g, { Name = "Usar" .. k, BackgroundColor3 = C.preto, BackgroundTransparency = 0.28, AnchorPoint = V2(0.5, 1), Position = U2(W / 2, HH - 58 - (k - 1) * 40), Size = U2(250, 36), Visible = false })
			S.canto(f, 7)
			local tq = novo("TextButton", f, { Name = "Tecla", BackgroundColor3 = k == 1 and C.laranja or C.papelSombra, Position = U2(5, 5), Size = U2(26, 26) })
			S.canto(tq, 5)
			S.contorno(tq, C.preto, 1.5)
			local tt = S.texto(tq, "", { Font = F.placa, TextSize = 15, TextColor3 = C.tinta })
			local t1 = S.texto(f, "", { Name = "Texto", Font = F.placa, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(40, 1), Size = UDim2.new(1, -46, 0, 20) })
			local t2 = S.texto(f, "", { Name = "Sub", Font = F.texto, TextSize = 11.5, TextColor3 = C.papelSombra, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(40, 18), Size = UDim2.new(1, -46, 0, 15) })
			local bar, enche = S.barra(f, { Position = UDim2.new(0, 5, 1, -4), Size = UDim2.new(1, -10, 0, 3), ZIndex = 4, Visible = false }, C.led)
			segurar(tq, k, { acender = function(sim) tq.BackgroundColor3 = sim and C.led or k == 1 and C.laranja or C.papelSombra end })
			u.acoes[k] = { b = f, t = t1, sub = t2, tecla = tt, barra = bar, enche = enche, larg = 200 }
		end
	end
	-- frases rápidas
	local b, a = S.redondo(g, { Name = "Frases", Position = U2(W - 48, HH - 50), Size = U2(40, 40) }, { icone = "balao" })
	S.ligar(b, function() H.frases() end)
	u.frasesB, u.frasesA = b, a
	local m = novo("Frame", g, { Name = "ListaFrases", BackgroundColor3 = C.preto, BackgroundTransparency = 0.25, AnchorPoint = V2(1, 0.5), Size = U2(190, #Config.FRASES * 30 + 10), Visible = false, ZIndex = 15, Active = true })
	S.canto(m, 9)
	u.fraseB = {}
	for i, t in ipairs(Config.FRASES) do
		local q, qt = S.botao(m, { Name = "Frase" .. i, Position = U2(6, 6 + (i - 1) * 30), Size = U2(178, 28), ZIndex = 15 }, (N.aparelho == "teclado" and i .. "  " or "") .. t, function()
			H.frases(false)
			N.pedir("frase", i)
		end, { cor = C.papel, tam = 13 })
		qt.ZIndex = 16
		q.ZIndex = 15
		u.fraseB[i] = { b = q, t = qt }
	end
	u.frases, u.fraseSel = m, 0
end
-- o botão de frases foge do relógio do tornado (a pé) e da buzina (no volante)
local function lugarFrases(dirige)
	local x, y = W - 48, HH - 50
	if N.aparelho == "toque" then x, y = dirige and W - 134 or W - 48, dirige and HH - 197 or 148 end
	por(u.frasesB, "Position", U2(x, y))
	local meia = #Config.FRASES * 15 + 5
	por(u.frases, "Position", U2(x - 6, math.clamp(y + 20, meia + 6, HH - meia - 6)))
end

-- no controle: RB (ou as setas) anda pela lista, X manda e B fecha
local function escolheFrase(i)
	u.fraseSel = i
	for k, q in ipairs(u.fraseB) do
		q.b.BackgroundColor3 = k == i and C.laranja or C.papel
		if N.aparelho == "controle" then q.t.Text = (k == i and E.dica("usar1") .. "  " or "") .. Config.FRASES[k] end
	end
end

function H.frases(sim)
	if not u.frases then return end
	if sim == nil then sim = not u.frases.Visible end
	u.frases.Visible = sim
	u.frasesA.acender(sim)
	escolheFrase(sim and N.aparelho == "controle" and 1 or 0)
end

-- estado da pessoa: caiu, foi levada, esperando resgate -------------------------------------------------------------------------
local function montarEstado()
	local f = novo("Frame", g, { Name = "Estado", BackgroundColor3 = C.preto, BackgroundTransparency = 0.25, AnchorPoint = V2(0.5, 0.5), Position = U2(W / 2, HH * 0.52), Size = U2(330, 88), Visible = false, ZIndex = 8 })
	S.canto(f, 8)
	u.estadoAro = S.contorno(f, C.perigo, 2)
	u.estadoIcone = S.icone(f, "coracao", C.perigo, { Position = U2(34, 32), Size = U2(40, 40), ZIndex = 9 })
	u.estadoTitulo = S.texto(f, "", { Name = "Titulo", Font = F.placa, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(64, 8), Size = UDim2.new(1, -74, 0, 24), ZIndex = 9 })
	u.estadoSub = S.texto(f, "", { Name = "Sub", Font = F.texto, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = U2(64, 32), Size = UDim2.new(1, -74, 0, 34), ZIndex = 9 })
	local b, t = S.botao(f, { Name = "Pedir", Position = U2(64, 60), Size = U2(180, 24), ZIndex = 9 }, "PRECISO DE AJUDA!", function() N.pedir("frase", 3) end, { cor = C.laranja, tam = 13 })
	t.ZIndex = 10
	u.estado, u.estadoB = f, b
end

local function estadoPessoa()
	local tit, sub, ic, cor, botao
	if N.meu("Perdido") then
		tit, sub, ic, cor = "O VENTO LEVOU VOCÊ!", "Segure firme: você vai aparecer num ponto de resgate mais à frente.", "tornado", C.perigo
	elseif N.meu("Caido") then
		tit, ic, cor, botao = N.meu("LevadoPor") and "ESTÃO TE LEVANDO" or "VOCÊ CAIU", "coracao", C.perigo, not N.meu("LevadoPor")
		sub = N.meu("LevadoPor") and "Um amigo está te carregando até o ônibus." or "Um amigo pode te levantar ou te carregar até o ônibus."
	elseif N.meu("Resgate") then
		tit, sub, ic, cor = "ESPERANDO O ÔNIBUS", "Fique perto do sinal. Eles param aqui e você embarca.", "sinal", C.laranja
	end
	por(u.estado, "Visible", tit ~= nil)
	if not tit then return end
	por(u.estadoTitulo, "Text", tit)
	por(u.estadoSub, "Text", sub)
	por(u.estadoB, "Visible", botao == true)
	por(u.estadoAro, "Color", cor)
	if u.estadoIc ~= ic then
		u.estadoIc = ic
		S.trocarIcone(u.estadoIcone, ic)
		u.estadoIcone.ImageColor3 = cor
	end
end

-- pintar -------------------------------------------------------------------------------------------------------------------------
function H.pintarAvisos()
	if not u.avisos then return end
	local agora = os.clock()
	for i = #fila, 1, -1 do
		if agora >= fila[i].ate then table.remove(fila, i) end
	end
	local desce = (perigo and 66 or 0) + (u.chamada.Visible and 44 or 0)
	for k, a in ipairs(u.avisos) do
		local q = fila[k]
		por(a.f, "Visible", q ~= nil)
		if q then
			if a.q ~= q.texto then
				a.q = q.texto
				a.t.Text = q.texto
				local tam = S.caber(q.texto, 13, F.placa, 330, 9)
				a.t.TextSize = tam
				a.f.Size = U2(math.min(350, S.largura(q.texto, tam, F.placa) + 24), 22)
			end
			por(a.f, "BackgroundColor3", q.tipo == "bom" and C.bom or q.tipo == "ruim" and C.perigo or C.amarelo)
			por(a.t, "TextColor3", q.tipo == "ruim" and C.branco or C.preto)
			por(a.f, "Position", U2(W / 2, 58 + desce + (k - 1) * 25))
		end
	end
end
--- Altura livre embaixo: acima do painel do motorista, da mochila ou das teclas de ação.
local function chao()
	if N.dirigindo() then return HH - (N.aparelho == "toque" and 122 or 134) - (N.bus("Preso") == true and 34 or 0) end
	if aberto then return HH - 140 end -- acima do menu do item
	if N.aparelho ~= "toque" and u.acoes then
		for k = 2, 1, -1 do if u.acoes[k].b.Visible then return HH - 58 - k * 40 end end
	end
	return HH - 62
end
function H.pintarLegenda()
	if not u.legenda then return end
	if legenda and os.clock() >= legenda.ate then legenda = nil end
	local sim = legenda ~= nil and N.config.legendas
	por(u.legenda, "Visible", sim)
	local y = chao()
	por(u.legenda, "Position", U2(W / 2, y))
	por(u.toast, "Position", U2(W / 2, y - 4 - (sim and u.legenda.Size.Y.Offset or 0)))
	if not sim or u.legendaDe == legenda then return end
	u.legendaDe = legenda
	local limpo = (legenda.quem and legenda.quem .. ": " or "") .. legenda.texto
	local larg = S.largura(limpo, 14, F.texto)
	local linhas = math.ceil(larg / 330 - 0.02)
	u.legenda.Size = U2(linhas > 1 and 360 or larg + 26, 6 + 18 * linhas)
	local function esc(t) return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	u.legendaTexto.Text = (legenda.quem and "<font color=\"#FFBE46\">" .. esc(legenda.quem) .. ":</font> " or "") .. esc(legenda.texto)
end
function H.pintarPerigo()
	if not u.perigo then return end
	if perigo and os.clock() >= perigo.ini + perigo.dur then perigo = nil end
	por(u.perigo, "Visible", perigo ~= nil)
	if not perigo then return end
	if u.perigoDe ~= perigo then
		u.perigoDe = perigo
		u.perigoTitulo.Text = perigo.titulo
		u.perigoDica.Text = perigo.dica or ""
		u.perigoDica.TextSize = S.caber(perigo.dica or "", 13, F.texto, 234, 10)
		S.trocarIcone(u.perigoIcone, perigo.icone)
	end
	por(u.perigo, "Position", U2(W / 2, 60 + (u.chamada.Visible and 44 or 0)))
	u.perigoEnche(1 - (os.clock() - perigo.ini) / math.max(0.1, perigo.em))
end

local FALTAM_N = 4 -- quantos nomes cabem na placa da Última chamada
local function nomesDe(csv)
	local r, resto = {}, 0
	for uid in string.gmatch(csv or "", "%d+") do
		local p = Players:GetPlayerByUserId(tonumber(uid))
		if p and #r >= FALTAM_N then resto = resto + 1 elseif p then table.insert(r, Textos.curto(p.DisplayName, 10)) end
	end
	return r, resto
end

local CORES_FAIXA = { longe = C.bom, chegando = C.amarelo, perto = C.laranja, aqui = C.perigo }
local antesTitulo
local ocupado = {}

--- As barrinhas da placa: quanto já entrou de diesel e de água na parada de agora. Uma só ocupa a largura toda.
local function pedidos()
	local mostra = N.est("Pendente") == true and N.fase() == "viagem"
	local v = { { N.est("Litros", 0), mostra and N.est("Precisa", 0) or 0 }, { N.est("TarefaFeito", 0), mostra and N.est("TarefaPrecisa", 0) or 0 } }
	local n = (v[1][2] > 0 and 1 or 0) + (v[2][2] > 0 and 1 or 0)
	local x, larg = 10, (u.largPlaca - 20 - (n - 1) * 8) / math.max(1, n)
	for k, q in ipairs(u.pede) do
		local tem = v[k][2] > 0
		por(q.b, "Visible", tem)
		if tem then
			por(q.b, "Position", U2(x, 41))
			por(q.b, "Size", U2(larg, 3))
			q.enche(math.min(1, v[k][1] / v[k][2]), q.cor)
			x = x + larg + 8
		end
	end
end

--- Dez vezes por segundo.
function H.passo()
	if not g then return end
	local fase = N.fase()
	local some = N.escondido or fase == "fim"
	por(g, "Visible", not some)
	por(telaMarcas, "Enabled", not some)
	if some then return end
	local dirige = N.dirigindo()
	local toque = N.aparelho == "toque"
	-- objetivo com a distância até o alvo
	local tit, sub = N.est("Objetivo", ""), N.est("ObjetivoSub", "")
	if tit ~= antesTitulo then
		antesTitulo = tit
		por(u.titulo, "TextSize", S.caber(tit, 17, F.placa, u.largPlaca - 24, 10))
		if tit ~= "" then
			u.placa.Position = U2(W / 2, -4)
			S.animar(u.placa, { Position = U2(W / 2, 6) }, 0.35, Enum.EasingStyle.Back)
			N.avisar("som", "placa")
		end
	end
	por(u.placa, "Visible", tit ~= "")
	por(u.titulo, "Text", tit)
	por(u.sub, "Text", sub)
	por(u.sub, "TextSize", S.caber(sub, 13.5, F.texto, u.largPlaca - 22, 9))
	pedidos()
	-- quem está a bordo
	local a, t = N.est("ABordo", 0), N.est("Total", 0)
	por(u.ledTexto, "Text", string.format("%02d/%02d A BORDO", a, t))
	por(u.ledTexto, "TextColor3", a >= t and Color3.fromRGB(140, 230, 120) or C.led)
	-- necessidades
	local agora = os.clock()
	for _, q in ipairs(NECESSIDADES) do
		local v = N.meu(q[1], 100)
		local n = u.nec[q[1]]
		local ruim = v <= Config.VIDA.CRITICO
		local pisca = ruim and agora % 0.6 < 0.3
		n.enche(v / 100, pisca and C.branco or v <= Config.VIDA.AVISO and C.perigo or q[3])
		por(n.icone, "ImageColor3", pisca and C.branco or q[3])
	end
	por(u.sangra, "Visible", N.meu("Sangra") == true and agora % 1 < 0.7)
	-- radar e tempestade
	u.radar.passo()
	por(u.km, "Text", "KM " .. Rota.kmTexto(N.bus("S", 0)))
	local o = N.T
	local cor = o.ativa and CORES_FAIXA[o.faixa or "longe"] or C.ledFraco
	por(u.torTexto, "Text", not o.ativa and "--:--" or o.eta <= 0 and "AQUI!" or Regra.relogio(math.min(o.eta, 599)))
	por(u.torTexto, "TextColor3", cor)
	por(u.torIcone, "ImageColor3", cor)
	por(u.torAro, "Color", (o.faixa == "perto" or o.faixa == "aqui") and agora % 0.5 < 0.25 and C.branco or cor)
	if u.prevAte and agora >= u.prevAte then
		u.prevAte = nil
		por(u.previsao, "Visible", false)
	end
	-- Última chamada
	local ch = N.est("Chamada", false)
	por(u.chamada, "Visible", ch == true and not perigo)
	if ch then
		local resta = math.max(0, (N.est("ChamadaAte", 0) or 0) - N.agora())
		local faltam, resto = nomesDe(N.est("Faltam", ""))
		por(u.chamadaRelogio, "Text", Regra.relogio(resta))
		por(u.chamadaTitulo, "TextColor3", agora % 0.8 < 0.55 and C.led or C.ledFraco)
		local txt = #faltam == 0 and "TODO MUNDO A BORDO: PODE IR!" or (N.dentro() and "FALTA: " or "VOLTE PRO ÔNIBUS!  FALTA: ") .. maiusculo(table.concat(faltam, ", ")) .. (resto > 0 and " +" .. resto or "")
		por(u.chamadaFalta, "Text", txt)
		por(u.chamadaFalta, "TextSize", S.caber(txt, 12.5, F.texto, 312, 8))
	end
	-- mochila
	local mostra = not dirige and N.livre()
	por(u.moch, "Visible", mostra)
	if aberto and (not mostra or agora >= abertoAte) then fecharItem() end
	local mao, vagas, i = N.meu("Mao"), N.meu("Vagas", Config.MOCHILA), 0
	local lista = { [0] = mao }
	for it in string.gmatch(N.meu("Moch", ""), "[^,]+") do
		i = i + 1
		lista[i] = it
	end
	local x0 = W / 2 - (42 + vagas * 39) / 2
	por(u.moch, "Position", U2(W / 2 + (Config.MOCHILA_EXPLORADOR - vagas) * 39 / 2, HH - 6))
	for k = 0, Config.MOCHILA_EXPLORADOR do
		local q, it = u.vagas[k], lista[k]
		q.x = x0 + 42 + (k - 0.5) * 39
		por(q.b, "Visible", k <= vagas)
		if q.item ~= it or q.feito == nil then
			q.item, q.feito = it, true
			local d = it and Itens.ITENS[it]
			S.trocarIcone(q.icone, d and it or k == 0 and "mao" or "mochila")
			q.icone.ImageColor3 = d and S.hex(d.cor):Lerp(C.branco, 0.3) or C.papel
			q.icone.ImageTransparency = d and 0 or 0.72
			q.nome.Text = d and d.curto or ""
			q.nome.TextSize = d and S.caber(d.curto, 10, F.texto, k == 0 and 40 or 32, 7) or 10
			if aberto == k then fecharItem() end
		end
	end
	if u.toastAte and agora >= u.toastAte then
		u.toastAte = nil
		u.toast.Visible = false
	end
	-- ações
	for k = 1, 2 do
		local q, f = u.acoes[k], I.atual[k]
		local vis = f ~= nil and not dirige and not N.painel and (toque or not aberto) -- com o item aberto a tecla é dele
		por(q.b, "Visible", vis)
		if q.pl then por(q.pl, "Visible", vis and not u.frases.Visible) end
		if vis then
			if q.texto ~= f.texto then
				q.texto = f.texto
				q.t.Text = f.texto
				q.t.TextSize = S.caber(f.texto, k == 1 and (toque and 14 or 15) or (toque and 12 or 15), F.placa, q.larg, 8)
			end
			if q.sub then
				por(q.sub, "Text", f.sub or "")
				por(q.sub, "TextSize", S.caber(f.sub or "", 12, F.texto, q.larg, 8))
			end
			if q.a and q.ic ~= f.icone then
				q.ic = f.icone
				S.trocarIcone(q.a.icone, f.icone)
			end
			if q.tecla then por(q.tecla, "Text", E.dica("usar" .. k)) end
		end
		local p = I.segurando and I.segurando.k == k and I.progresso() or 0
		por(q.barra, "Visible", p > 0)
		if p > 0 then q.enche(p) end
	end
	if u.corre then
		por(u.corre, "Visible", not dirige and N.livre())
		u.correA.acender(N.meu("Corre") == true)
	end
	por(u.frasesB, "Visible", not dirige or toque)
	lugarFrases(dirige)
	por(u.necBase, "Visible", true)
	estadoPessoa()
	H.pintarPerigo()
	H.pintarAvisos()
	H.pintarLegenda()
	-- o que a interface cobre agora, para as marcas do mundo desviarem: { x0, y0, x1, y1, para onde sair }
	local baixo = 54 + (u.chamada.Visible and 44 or 0) + (perigo and 66 or 0) + math.min(#fila, 3) * 25
	ocupado = { { 0, 0, 142, u.fimEsq, "dir" }, { W - 158, 0, W, 188, "esq" }, { W / 2 - 165, 0, W / 2 + 165, baixo, "baixo" } }
	if u.previsao.Visible then table.insert(ocupado, 1, { W - 244, 78, W, 130, "baixo" }) end
	if dirige and toque then
		if not N.config.automatica then table.insert(ocupado, { 0, HH - 104, 194, HH, "cima" }) elseif Piloto.escolha then table.insert(ocupado, { 0, HH - 134, 194, HH, "cima" }) end
		table.insert(ocupado, { W - 200, HH - 200, W, HH, "esq" })
	elseif toque and u.acoes[1].b.Visible then table.insert(ocupado, { W - 272, HH - 142, W, HH, "cima" }) end
	table.insert(ocupado, { W / 2 - 180, chao(), W / 2 + 180, HH, "cima" })
	if not toque and u.frasesB.Visible then table.insert(ocupado, { W - 52, HH - 54, W, HH, "cima" }) end
end

--- Tira um ponto (em unidades de desenho) de baixo da interface.
function H.desviar(x, y)
	for _ = 1, 3 do -- sair de um quadro pode cair em outro: repete até assentar
		local mexeu = false
		for _, r in ipairs(ocupado) do
			if x > r[1] - 22 and x < r[3] + 22 and y > r[2] - 20 and y < r[4] + 20 then
				mexeu = true
				if r[5] == "dir" then x = r[3] + 22 elseif r[5] == "esq" then x = r[1] - 22 elseif r[5] == "baixo" then y = r[4] + 20 else y = r[2] - 34 end
			end
		end
		if not mexeu then break end
	end
	return x, y
end

--- Lista do meteorologista: { { tipo, s, titulo } } e segundos até a tempestade
function H.previsao(lista)
	if not u.previsao or #lista == 0 then return end
	local s = N.bus("S", 0)
	local q = lista[1]
	u.previsaoTexto.Text = q.titulo .. " em " .. H.longe(math.max(30, q.s - s)) .. (lista[2] and "\nDepois: " .. lista[2].titulo or "")
	u.previsao.Visible = true
	u.prevAte = os.clock() + 14
end

-- marcas no mundo ------------------------------------------------------------------------------------------------------------------
local ICONE_ALVO = { porta = "porta", volante = "volante", bocal = "posto", diesel = "galao", galao = "galao", parada = "relogio", estrada = "seta", abrigo = "abrigo", alavanca = "alavanca", onibus = "forca" }
local marcas = {}
local function marca(nome, cor)
	local m = marcas[nome]
	if m then return m end
	local f = novo("Frame", telaMarcas, { Name = nome, BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Size = U2(64 * K, 52 * K), Visible = false })
	local disco = novo("Frame", f, { Name = "Disco", BackgroundColor3 = cor, AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = U2(30 * K, 30 * K) })
	S.canto(disco, 0, 0.5)
	S.contorno(disco, C.preto, 2 * K, 0.1)
	local ic = S.icone(disco, "estrela", C.tinta, { Size = UDim2.fromScale(0.72, 0.72) })
	local t = S.texto(f, "", { Name = "Distancia", Font = F.placa, TextSize = 12 * K, Position = UDim2.new(0, -46 * K, 0, 31 * K), Size = UDim2.new(1, 92 * K, 0, 14 * K) })
	S.legivel(t, 1.6 * K, 0.1)
	local s = novo("Frame", f, { Name = "Seta", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = U2(32 * K, 15 * K), Size = U2(58 * K, 58 * K), Visible = false })
	S.icone(s, "seta", cor, { Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.32, 0.32) })
	m = { f = f, disco = disco, icone = ic, t = t, seta = s, nome = nome, visto = 0 }
	marcas[nome] = m
	return m
end

--- Põe uma marca num ponto do mundo; fora da tela ela encosta na borda e aponta.
local function apontar(nome, pos, cor, icone, texto)
	local m = marca(nome, cor)
	m.visto = os.clock()
	local cam = workspace.CurrentCamera
	local v = cam.ViewportSize
	local p, dentro = cam:WorldToViewportPoint(pos)
	local mx, my = 40 * K, 34 * K
	local x, y = p.X, p.Y
	local cx, cy = v.X / 2, v.Y / 2
	local fora = not dentro or p.Z < 0 or x < mx or x > v.X - mx or y < my or y > v.Y - my
	if fora then
		local dx, dy = x - cx, y - cy
		if p.Z < 0 then dx, dy = -dx, -dy end
		if math.abs(dx) + math.abs(dy) < 1 then dy = 1 end
		local k = math.min((v.X / 2 - mx) / math.max(1, math.abs(dx)), (v.Y / 2 - my) / math.max(1, math.abs(dy)))
		x, y = cx + dx * k, cy + dy * k
		m.seta.Rotation = math.deg(math.atan2(dy, dx)) + 90
	end
	local o = tela.AbsolutePosition - telaMarcas.AbsolutePosition -- recorte da câmera do aparelho
	x, y = H.desviar((x - o.X) / K, (y - o.Y) / K)
	x, y = x * K + o.X, y * K + o.Y
	por(m.seta, "Visible", fora)
	m.f.Position = U2(math.floor(x), math.floor(y - (fora and 0 or 14 * K)))
	por(m.f, "Visible", true)
	por(m.disco, "BackgroundColor3", cor)
	if m.ic ~= icone then
		m.ic = icone
		S.trocarIcone(m.icone, icone)
	end
	por(m.t, "Text", texto)
end

H.gente = nil -- function() -> quem espera carona (Gente.marcas, ligada pelo Cliente)
local caronas, proxCarona = {}, 0

-- crachá em cima das pessoas
local crachas = {}
local function cracha(plr)
	local ch, h = N.corpo(plr)
	local cab = ch and (ch:FindFirstChild("Head") or h)
	local c = crachas[plr]
	if c and (c.cab ~= cab or not c.b.Parent) then
		c.b:Destroy()
		crachas[plr] = nil
		c = nil
	end
	if not cab then return nil end
	if not c then
		local b = novo("BillboardGui", telaMarcas.Parent, { Name = "Cracha", Adornee = cab, Size = U2(130, 34), StudsOffsetWorldSpace = Vector3.new(0, 2.1, 0), AlwaysOnTop = true, MaxDistance = 170, LightInfluence = 0, ResetOnSpawn = false })
		local t = S.texto(b, plr.DisplayName, { Font = F.placa, TextSize = 13, Position = U2(0, 16), Size = UDim2.new(1, 0, 0, 16) })
		S.legivel(t, 1.5, 0.15)
		local ic = S.icone(b, "pessoa", C.papel, { Position = UDim2.new(0.5, 0, 0, 8), Size = U2(16, 16) })
		c = { b = b, t = t, icone = ic, cab = cab }
		crachas[plr] = c
	end
	return c
end

--- Uma vez por quadro, depois da câmera.
function H.quadro()
	if not g or not telaMarcas.Enabled then return end
	local agora, srv = os.clock(), N.agora()
	local aqui = N.lugar()
	local function dist(p) return (p - aqui).Magnitude end
	local alvo, tipo = N.est("Alvo"), N.est("AlvoTipo")
	if alvo and not N.painel and not (N.meu("Perdido")) then
		local d = dist(alvo)
		if d > 12 then apontar("Alvo", alvo + Vector3.new(0, 5, 0), C.laranja, ICONE_ALVO[tipo] or "estrela", H.longe(d)) end
	end
	local b = N.onibus()
	if b and not N.dentro() and (chamou > agora or N.est("Chamada")) and tipo ~= "porta" then
		local p = b.chassi.Position
		apontar("Onibus", p + Vector3.new(0, 8, 0), C.led, "volante", "ÔNIBUS  " .. H.longe(dist(p)))
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local _, h = N.corpo(plr)
		if plr ~= eu and h then
			local caido, resgate = plr:GetAttribute("Caido"), plr:GetAttribute("Resgate")
			local sinal = (plr:GetAttribute("Sinal") or 0) > srv
			if caido and not plr:GetAttribute("LevadoPor") and not plr:GetAttribute("BP") or resgate or sinal then
				apontar("P" .. plr.UserId, h.Position + Vector3.new(0, 4, 0), caido and C.perigo or resgate and C.laranja or C.amarelo, caido and "coracao" or "sinal", maiusculo(plr.DisplayName) .. "  " .. H.longe(dist(h.Position)))
			end
			local c = cracha(plr)
			if c then
				local prof = plr:GetAttribute("Prof")
				local qual = caido and "coracao" or plr:GetAttribute("Mao") or prof or "pessoa"
				if c.qual ~= qual then
					c.qual = qual
					S.trocarIcone(c.icone, qual)
				end
				por(c.t, "TextColor3", caido and C.perigo or resgate and C.laranja or C.papel)
				por(c.b, "Enabled", not N.escondido and not plr:GetAttribute("Perdido"))
			end
		end
	end
	if H.gente and not N.painel and not N.meu("Perdido") then -- quem espera carona, e o esconderijo de que falaram
		if agora > proxCarona then proxCarona, caronas = agora + 0.25, H.gente() end
		for _, q in ipairs(caronas) do
			local d = dist(q.pos)
			if d > 12 and d < (q.id and 160 or 620) then apontar(q.nome, q.pos + Vector3.new(0, q.id and 7.4 or 4, 0), q.id and C.agua or C.amarelo, q.icone, q.texto .. "  " .. H.longe(d)) end
		end
	end
	for _, m in pairs(marcas) do
		if m.visto < agora then por(m.f, "Visible", false) end
	end
	for plr, c in pairs(crachas) do
		if not plr.Parent then
			c.b:Destroy()
			crachas[plr] = nil
		end
	end
end

--- Balão com a frase em cima de quem falou.
function H.balao(plr, texto)
	local c = plr and plr ~= eu and cracha(plr)
	if not c then return end
	if c.fala then c.fala:Destroy() end
	local w = S.largura(texto, 14, F.placa) + 20
	local b = novo("BillboardGui", telaMarcas.Parent, { Name = "Fala", Adornee = c.cab, Size = U2(w, 28), StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0), AlwaysOnTop = true, MaxDistance = 400, LightInfluence = 0, ResetOnSpawn = false })
	local f = novo("Frame", b, { BackgroundColor3 = C.papel, Size = UDim2.new(1, 0, 0, 24) })
	S.canto(f, 7)
	S.contorno(f, C.preto, 2)
	S.texto(f, texto, { Font = F.placa, TextSize = 14, TextColor3 = C.tinta })
	c.fala = b
	task.delay(3.4, function() if b.Parent then b:Destroy() end end)
end

local falas = {} -- [id] = balão de um sobrevivente
--- Balão preso na cabeça de um sobrevivente: nome em cima, a frase embaixo em quantas linhas precisar.
function H.falaDe(id, cab, nome, texto, s)
	if falas[id] then falas[id]:Destroy() end
	local larg, w = 252, S.largura(texto, 14.5, F.texto)
	local linhas = math.max(1, math.ceil(w * 1.13 / (larg - 22)))
	if linhas == 1 then larg = math.max(96, w + 28, S.largura(nome, 11, F.placa) + 28) end
	local alt = 26 + linhas * 17
	local b = novo("BillboardGui", telaMarcas.Parent, { Name = "FalaGente", Adornee = cab, Size = U2(larg * K, (alt + 10) * K), SizeOffset = V2(0, 0.5), StudsOffsetWorldSpace = Vector3.new(0, 1.1, 0), AlwaysOnTop = true, MaxDistance = 110, LightInfluence = 0, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local z = novo("Frame", b, { Name = "Escala", BackgroundTransparency = 1, Size = U2(larg, alt + 10) })
	novo("UIScale", z, { Scale = K })
	local ponta = novo("Frame", z, { Name = "Ponta", BackgroundColor3 = C.papel, AnchorPoint = V2(0.5, 0.5), Position = U2(larg / 2, alt - 1), Size = U2(13, 13), Rotation = 45 })
	S.contorno(ponta, C.preto, 2)
	local f = novo("Frame", z, { Name = "Papel", BackgroundColor3 = C.papel, Position = U2(2, 2), Size = U2(larg - 4, alt - 2), ZIndex = 2 })
	S.canto(f, 8)
	S.contorno(f, C.preto, 2)
	S.texto(f, nome, { Name = "Nome", Font = F.placa, TextSize = 11, TextColor3 = C.terracota, TextXAlignment = Enum.TextXAlignment.Left, Position = U2(11, 4), Size = UDim2.new(1, -20, 0, 13) })
	S.texto(f, texto, { Name = "Frase", Font = F.texto, TextSize = 14.5, TextColor3 = C.tinta, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = U2(10, 18), Size = UDim2.new(1, -18, 1, -20) })
	novo("Frame", f, { Name = "Tampa", BackgroundColor3 = C.papel, AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = U2(15, 5), ZIndex = 3 }) -- esconde o risco entre o papel e a ponta
	falas[id] = b
	task.delay(s, function()
		if b.Parent then b:Destroy() end
		if falas[id] == b then falas[id] = nil end
	end)
end

-- bordas da tela ---------------------------------------------------------------------------------------------------------------------
local vinhetas
--- Uma vez por quadro: sangue frio nas bordas quando a vida cai, poeira quando ele chega, preto quando o vento leva.
function H.bordas(dt)
	if not vinhetas then
		local t = S.tela("LB_Bordas", 1, { cheia = true })
		vinhetas = { t = t, dano = S.bordas(t, C.perigo), poeira = S.bordas(t, Color3.fromRGB(92, 78, 60)), preto = novo("Frame", t, { Name = "Preto", BackgroundColor3 = C.preto, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }), d = 0, p = 0, e = 0 }
		H.vinhetas = vinhetas
	end
	local vida = N.meu("Vida", 100)
	local alvo = N.meu("Caido") and 0.75 or vida < 40 and (40 - vida) / 40 * 0.7 or 0
	if H.golpe then
		vinhetas.d = math.max(vinhetas.d, H.golpe)
		H.golpe = nil
	end
	local k = math.min(1, dt * 3)
	vinhetas.d = vinhetas.d + (alvo - vinhetas.d) * k
	vinhetas.p = vinhetas.p + (math.clamp(N.T.vento * 1.5, 0, 0.85) - vinhetas.p) * k
	vinhetas.dano.forca(vinhetas.d)
	vinhetas.poeira.forca(vinhetas.p)
	local e = H.escuro or 0
	if math.abs(e - vinhetas.e) > 0.002 then
		vinhetas.e = vinhetas.e + (e - vinhetas.e) * math.min(1, dt * 2.6)
		vinhetas.preto.BackgroundTransparency = 1 - vinhetas.e
	end
end

-- ciclo ---------------------------------------------------------------------------------------------------------------------------------
function H.medidas() return W, HH, K end
--- (Re)monta tudo para o tamanho e o aparelho atuais.
function H.redesenhar()
	if not tela then
		tela = S.tela("LB_Hud", 5)
		telaMarcas = S.tela("LB_Marcas", 3, { cheia = true })
	end
	for _, o in ipairs(tela:GetChildren()) do o:Destroy() end
	for _, m in pairs(marcas) do m.f:Destroy() end
	marcas, memo, aberto, antesTitulo = {}, {}, nil, nil
	for k in pairs(u) do u[k] = nil end
	local v = tela.AbsoluteSize
	if v.X < 10 then v = workspace.CurrentCamera.ViewportSize end
	g, W, HH, K = S.escalado(tela, v.X, v.Y, N.aparelho == "toque")
	montarTopo()
	montarMensagens()
	montarMochila()
	montarAcoes()
	montarEstado()
	H.passo()
end

--- Menu aberto fica com as teclas: item da mochila (usar, dar, largar) e, no controle, a lista de frases.
local function desvio(a, comecou)
	if u.frases and u.frases.Visible and N.aparelho == "controle" then
		local passo = (a == "frases" or a == "camera") and 1 or (a == "mapa" or a == "motor") and -1 or nil
		if not passo and a ~= "usar1" and a ~= "portaF" and a ~= "larga" and a ~= "sair" then return false end
		if comecou then
			if passo then escolheFrase((u.fraseSel - 1 + passo) % #Config.FRASES + 1) else
				local i = u.fraseSel
				H.frases(false)
				if a == "usar1" or a == "portaF" then N.pedir("frase", i) end
			end
		end
		return true
	end
	if a == "mochila" then
		if comecou then H.mochila() end
		return true
	end
	local fn = aberto and N.aparelho ~= "toque" and ({ usar1 = usarItem, usar2 = darItem, larga = largarItem })[a]
	if not fn then return false end
	if comecou then
		fn()
		fecharItem()
	end
	return true
end

function H.iniciar()
	E.desvio = desvio
	N.ouvir("acao", function(nome, comecou, n)
		if nome == "frase" and comecou then
			if N.painel ~= "conversa" then N.pedir("frase", n) end -- na conversa os números escolhem a resposta (Paineis)
		elseif nome == "frases" and comecou then H.frases() elseif nome == "corre" and N.aparelho ~= "toque" then N.pedir("corre", comecou == true) end
	end)
end

return H
