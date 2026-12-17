-- Controles na tela e DRIFT: as contas de Shared/Controles (botões apertados -> acelerador e direção, rampa da
-- direção, aderência da traseira no DRIFT, contra-esterço, toques independentes, escorregar para fora do botão,
-- quando os botões aparecem), a opção "botoes" no save (PlayerData + ShopService.setPref) e o DriveController de
-- verdade num celular simulado, com o DriveHUD, o MENU da loja, o DIÁRIO e o EfeitosCarro: botões só para quem
-- dirige o próprio carro num aparelho de toque, joystick do Roblox escondido e devolvido, vários dedos ao mesmo
-- tempo, motores e esterço, atrito das rodas de trás, fumaça e marcas no DRIFT, Espaço/B no teclado e controle,
-- nada encostando em nada na tela do celular (800 x 360). Também imprime os quadros que tests/render_livro.js
-- desenha como evidência (PREFIXO=porto-controles-).
-- node tests/run_t.js tests/test_controles.lua   (depois de: python3 tests/luau2lua.py src tests/_lua
--                                                 && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
dofile("tests/dump_livro.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared_ = Instance.new("Folder")
shared_.Name = "Shared"
shared_.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "LivroCena", "LivroCacos", "ImagensLivro", "SonsLivro", "Pecas", "PecasCarro", "Aparencia", "Vestir", "LojaRobux", "IdsRobux", "EfeitosCarro", "Controles" }) do
	MODULE(shared_, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "CarBuilder", "PlayerData", "ShopService" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6)
end
-- each part runs on its own: on code without the feature every part reports its failure instead of stopping here
local function parte(nome, f)
	local ok, e = xpcall(f, debug.traceback)
	if not ok then
		check(false, nome .. ": " .. tostring(e))
	end
end

local okC, C = pcall(require, shared_.Controles)
check(okC and type(C) == "table", "Shared/Controles existe: " .. tostring(okC and "" or C))
if not okC then
	C = {}
end
local E = require(shared_.EfeitosCarro)
local CarCatalog = require(shared_.CarCatalog)
local CarGeometry = require(shared_.CarGeometry)
local CarBuilder = require(mods.CarBuilder)
local PlayerData = require(mods.PlayerData)
local ShopService = require(mods.ShopService)
local DT = 1 / 30

-- =====================================================================================
-- os números ficam todos no módulo, com tamanhos de dedo
-- =====================================================================================
parte("ajustes", function()
	for _, g in ipairs({ "BOTOES", "HUD", "DIRECAO", "DRIFT" }) do
		check(type(C[g]) == "table", "tabela de ajustes " .. g)
	end
	check(C.PREF == "botoes" and C.PADRAO == true, "a opção do save chama 'botoes' e vale Botões para quem nunca mexeu")
	check(type(C.GUI) == "string" and type(C.ATRIBUTO) == "string" and type(C.ATRIBUTO_DRIFT) == "string", "nomes da tela e dos atributos")
	local D, R = C.DIRECAO, C.DRIFT
	check(D.ANGULO_DEVAGAR == 32 and D.ANGULO_RAPIDO == 8, "esterço de sempre (32° devagar, 8° na máxima)")
	check(D.ANGULO_DRIFT > D.ANGULO_RAPIDO and D.ANGULO_DRIFT <= D.ANGULO_DEVAGAR, "com DRIFT o esterço na velocidade cresce, sem passar do de manobra")
	check(D.RAMPA > 0 and D.VOLTA >= D.RAMPA and 1 / D.RAMPA >= 0.15 and 1 / D.RAMPA <= 0.6, "rampa da direção: 0,15 a 0,6 s até virar tudo; volta ao centro pelo menos tão rápido")
	check(R.ADERENCIA_TRASEIRA > 0 and R.ADERENCIA_TRASEIRA < 1, "DRIFT tira parte (não toda) da aderência da traseira")
	check(R.VEL_MIN > 0 and R.ENTRA > 0 and R.RECUPERA > R.ENTRA and R.RECUPERA <= 1.5, "velocidade mínima, entrada rápida e recuperação curta e suave")
	check(R.CONTRA_GANHO > 0 and R.CONTRA_LIMITE > 0 and R.CONTRA_LIMITE <= 0.6 and R.CONTRA_ZONA >= 0, "contra-esterço pequeno (no máximo 0,6 da direção)")
	check(near(R.ATRITO_PADRAO, 2.2), "atrito de fábrica das rodas = o do CarBuilder (2,2)")
	local lista = C.botoes()
	local nomes = {}
	for _, b in ipairs(lista) do
		nomes[b.nome] = b
		check(b.h >= 72 and b.w >= 72, b.nome .. ": alvo grande (>= 72 pontos), " .. b.w .. "x" .. b.h)
		check(b.canto == "direita" or b.canto == "esquerda", b.nome .. ": preso num canto de baixo")
	end
	check(#lista == 5 and nomes.Acelerar and nomes.Freio and nomes.Drift and nomes.Esquerda and nomes.Direita, "5 botões: ACELERAR, FREIO/RÉ, DRIFT, ◀ e ▶")
	check(nomes.Acelerar.canto == "direita" and nomes.Freio.canto == "direita" and nomes.Drift.canto == "direita", "pedais e DRIFT à direita")
	check(nomes.Esquerda.canto == "esquerda" and nomes.Direita.canto == "esquerda", "setas à esquerda")
	check(nomes.Acelerar.h > nomes.Freio.h, "ACELERAR é o maior")
	check(nomes.Acelerar.texto == "ACELERAR" and nomes.Drift.texto == "DRIFT" and nomes.Freio.texto:find("FREIO") and nomes.Freio.texto:find("RÉ"), "textos em português")
	check(nomes.Esquerda.seta == -1 and nomes.Direita.seta == 1, "◀ = -1, ▶ = +1")
	-- no celular deitado (800 x 360) e num menor (667 x 375): ninguém encosta, tudo dentro, longe do velocímetro
	for _, tam in ipairs({ { 800, 360 }, { 667, 375 }, { 712, 360 } }) do
		local w, h = tam[1], tam[2]
		local rets = {}
		for _, b in ipairs(lista) do
			local x, y, bw, bh = C.retangulo(b, w, h)
			rets[#rets + 1] = { b.nome, x, y, bw, bh }
			check(x >= 0 and y >= 0 and x + bw <= w and y + bh <= h, b.nome .. " dentro da tela " .. w .. "x" .. h)
			-- velocímetro do DriveHUD: 150 x 70 no meio, embaixo (16 da borda)
			local vx = w / 2 - 75
			check(x + bw <= vx - 8 or x >= vx + 150 + 8, b.nome .. " longe do velocímetro " .. w .. "x" .. h)
		end
		for i = 1, #rets do
			for j = i + 1, #rets do
				local a, b = rets[i], rets[j]
				local cruza = a[2] < b[2] + b[4] and b[2] < a[2] + a[4] and a[3] < b[3] + b[5] and b[3] < a[3] + a[5]
				check(not cruza, a[1] .. " e " .. b[1] .. " não se encostam " .. w .. "x" .. h)
			end
		end
	end
end)

-- =====================================================================================
-- botões -> acelerador e direção
-- =====================================================================================
parte("eixos", function()
	local function e(t)
		return C.eixos(t)
	end
	local t, s, d = e({})
	check(t == 0 and s == 0 and d == false, "nada apertado: parado, reto, sem DRIFT")
	t = e({ Acelerar = true })
	check(t == 1, "ACELERAR = acelerador 1")
	t = e({ Freio = true })
	check(t == -1, "FREIO/RÉ = acelerador -1 (freia e, parado, dá ré, como o S do teclado)")
	t = e({ Acelerar = true, Freio = true })
	check(t == 0, "os dois pedais juntos se anulam (como W + S)")
	_, s = e({ Esquerda = true })
	check(s == -1, "◀ = direção -1")
	_, s = e({ Direita = true })
	check(s == 1, "▶ = direção +1")
	_, s = e({ Esquerda = true, Direita = true })
	check(s == 0, "◀ e ▶ juntos se anulam")
	t, s, d = e({ Acelerar = true, Direita = true, Drift = true })
	check(t == 1 and s == 1 and d == true, "acelerar + virar + DRIFT ao mesmo tempo")
	t, s, d = e({ Drift = true })
	check(t == 0 and s == 0 and d == true, "só o DRIFT: freio de mão sem acelerar")
end)

parte("rampa da direção", function()
	local D = C.DIRECAO
	local s = C.rampaDirecao(0, 1, DT)
	check(near(s, D.RAMPA * DT) and s < 1, "um quadro depois de apertar ▶ a direção ainda não está toda virada")
	local n = 0
	while s < 1 and n < 1000 do
		s = C.rampaDirecao(s, 1, DT)
		n = n + 1
	end
	check(s == 1 and math.abs((n + 1) * DT - 1 / D.RAMPA) <= DT + 1e-9, "chega a 1 em 1/RAMPA s (" .. (n + 1) .. " quadros)")
	check(C.rampaDirecao(1, 1, DT) == 1 and C.rampaDirecao(-1, -1, 1) == -1, "nunca passa do fim")
	local v = C.rampaDirecao(1, 0, DT)
	check(near(v, 1 - D.VOLTA * DT), "soltou: volta ao centro na taxa VOLTA")
	check(C.rampaDirecao(0.05, 0, DT) == 0 and C.rampaDirecao(-0.05, 0, DT) == 0, "chega exatamente ao centro")
	-- trocar de lado: primeiro volta ao centro rápido (VOLTA), depois vira na RAMPA
	local x = C.rampaDirecao(1, -1, DT)
	check(near(x, 1 - D.VOLTA * DT), "trocar de lado: volta ao centro na taxa VOLTA")
	local y = C.rampaDirecao(-0.1, -1, DT)
	check(near(y, -0.1 - D.RAMPA * DT), "do outro lado: segue na RAMPA")
	check(C.rampaDirecao(0.3, 0.3, DT) == 0.3, "parado no alvo")
	check(C.rampaDirecao(0, 1, 10) == 1 and C.rampaDirecao(0, -1, 10) == -1, "quadro enorme: no máximo até o fim")
end)

parte("ângulo do esterço", function()
	local D = C.DIRECAO
	for _, f in ipairs({ 0, 0.25, 0.5, 0.8, 1 }) do
		check(near(C.anguloMaximo(f, 0), 32 + (8 - 32) * f, 1e-9), "sem DRIFT: o mesmo esterço de antes (" .. f .. ")")
		local a0, a5, a1 = C.anguloMaximo(f, 0), C.anguloMaximo(f, 0.5), C.anguloMaximo(f, 1)
		check(a0 <= a5 + 1e-9 and a5 <= a1 + 1e-9, "mais DRIFT, mais esterço (" .. f .. ")")
	end
	check(near(C.anguloMaximo(1, 1), D.ANGULO_DRIFT), "DRIFT pleno na máxima: ANGULO_DRIFT")
	check(near(C.anguloMaximo(0, 1), D.ANGULO_DEVAGAR), "parado o DRIFT não muda o esterço")
	check(C.anguloMaximo(2, 0) == C.anguloMaximo(1, 0) and C.anguloMaximo(-1, 0) == C.anguloMaximo(0, 0), "fração presa em 0..1")
end)

-- =====================================================================================
-- DRIFT: a aderência da traseira
-- =====================================================================================
parte("aderência da traseira", function()
	local R = C.DRIFT
	local A = R.ADERENCIA_TRASEIRA
	local rapido, devagar = R.VEL_MIN + 30, R.VEL_MIN - 5
	-- devagar: nada muda, por mais que segure
	local m = 1
	for _ = 1, 90 do
		m = C.aderenciaTraseira(m, true, devagar, DT)
	end
	check(m == 1, "abaixo da velocidade mínima o DRIFT não faz nada")
	check(C.aderenciaTraseira(1, true, R.VEL_MIN, DT) < 1, "a partir da velocidade mínima começa a soltar")
	-- rápido: solta em ENTRA segundos e para no multiplicador
	m = C.aderenciaTraseira(1, true, rapido, DT)
	check(m < 1 and m > A, "solta aos poucos (um quadro: " .. m .. ")")
	local t = DT
	while m > A and t < 5 do
		m = C.aderenciaTraseira(m, true, rapido, DT)
		t = t + DT
	end
	check(m == A and t <= R.ENTRA + DT + 1e-9, "em ENTRA s a traseira fica com ADERENCIA_TRASEIRA (" .. string.format("%.2f", t) .. " s)")
	for _ = 1, 60 do
		m = C.aderenciaTraseira(m, true, rapido, DT)
	end
	check(m == A, "segurando: fica presa em ADERENCIA_TRASEIRA (nunca abaixo)")
	check(near(C.perda(A), 1) and near(C.perda(1), 0) and near(C.perda((1 + A) / 2), 0.5), "perda: 0 normal, 1 com o DRIFT todo")
	-- soltou: volta suave em RECUPERA segundos
	local m1 = C.aderenciaTraseira(m, false, rapido, DT)
	check(m1 > A and m1 < 1, "soltou: não volta de uma vez")
	t = DT
	m = m1
	local subindo = true
	while m < 1 and t < 5 do
		local antes = m
		m = C.aderenciaTraseira(m, false, rapido, DT)
		if m < antes then
			subindo = false
		end
		t = t + DT
	end
	check(m == 1 and subindo and math.abs(t - R.RECUPERA) <= DT + 1e-9, "volta ao normal em RECUPERA s, sempre subindo (" .. string.format("%.2f", t) .. " s)")
	check(C.aderenciaTraseira(1, false, rapido, DT) == 1, "sem DRIFT fica em 1")
	-- segurando, mas a velocidade caiu: recupera
	m = A
	for _ = 1, math.ceil(R.RECUPERA / DT) + 1 do
		m = C.aderenciaTraseira(m, true, devagar, DT)
	end
	check(m == 1, "segurando o DRIFT mas devagar: a traseira volta")
	check(C.aderenciaTraseira(0.1, false, rapido, DT) >= A and C.aderenciaTraseira(5, false, rapido, DT) == 1, "presa entre ADERENCIA_TRASEIRA e 1")
	check(C.aderenciaTraseira(1, true, rapido, 10) == A, "quadro enorme: no máximo até o multiplicador")
end)

parte("contra-esterço", function()
	local R = C.DRIFT
	local v = R.VEL_MIN + 40
	check(C.contraEsterco(-20, v, 0) == 0, "sem DRIFT: nenhuma ajuda")
	check(C.contraEsterco(0, v, 1) == 0, "andando reto: nenhuma ajuda")
	local lat = math.tan(math.rad(R.CONTRA_ZONA / 2)) * v
	check(C.contraEsterco(-lat, v, 1) == 0, "escorregando menos que CONTRA_ZONA: nenhuma ajuda")
	local a = C.contraEsterco(-25, v, 1) -- o carro escorrega para a esquerda dele: vira para a esquerda (para onde vai)
	check(a < 0 and a >= -R.CONTRA_LIMITE - 1e-9, "traseira saindo: vira para onde o carro vai (" .. a .. ")")
	check(C.contraEsterco(25, v, 1) > 0, "do outro lado também")
	check(near(C.contraEsterco(-25, v, 0.5), a * 0.5), "ajuda proporcional à perda de aderência")
	check(near(C.contraEsterco(-500, v, 1), -R.CONTRA_LIMITE), "no máximo CONTRA_LIMITE")
	check(C.contraEsterco(-5, R.VEL_MIN - 10, 1) == 0, "devagar (no chão): nenhuma ajuda")
	check(C.contraEsterco(-25, R.VEL_MIN - 10, 1) < 0, "conta a rapidez no chão: de lado a 29 studs/s ainda ajuda")
	check(C.contraEsterco(-25, -v, 1) == 0, "de ré: nenhuma ajuda")
	check(C.espacoFreia(R.VEL_MIN) == true and C.espacoFreia(R.VEL_MIN - 1) == false, "Espaço é freio de mão a partir de VEL_MIN; abaixo, sai do carro como antes")
end)

-- =====================================================================================
-- quando os botões aparecem
-- =====================================================================================
parte("visibilidade", function()
	local UIT = Enum.UserInputType
	check(C.modoEntrada("computador", UIT.Touch) == "toque", "tocou na tela: modo toque")
	for _, t in ipairs({ UIT.Keyboard, UIT.MouseMovement, UIT.MouseButton1, UIT.MouseWheel, UIT.Gamepad1, UIT.Gamepad2 }) do
		check(C.modoEntrada("toque", t) == "computador", "teclado/mouse/controle: modo computador (" .. tostring(t) .. ")")
	end
	for _, t in ipairs({ UIT.Focus, UIT.None, UIT.Accelerometer, UIT.Gyro, UIT.TextInput }) do
		check(C.modoEntrada("toque", t) == "toque" and C.modoEntrada("computador", t) == "computador", "outras entradas não trocam o modo (" .. tostring(t) .. ")")
	end
	check(C.visivel(true, "toque", true) == true, "motorista + toque + Botões: aparecem")
	check(C.visivel(false, "toque", true) == false, "fora do carro: não aparecem")
	check(C.visivel(true, "computador", true) == false, "teclado/controle: não aparecem")
	check(C.visivel(true, "toque", false) == false, "opção Joystick: não aparecem")
	check(C.visivel(true, "toque", nil) == true, "opção ainda não carregada: Botões")
	check(C.preferencia(nil) == true and C.preferencia({}) == true and C.preferencia({ botoes = "sim" }) == true, "sem opção salva: Botões")
	check(C.preferencia({ botoes = false }) == false and C.preferencia({ botoes = true }) == true, "opção salva vale")
end)

-- =====================================================================================
-- vários dedos ao mesmo tempo; escorregar para fora solta
-- =====================================================================================
parte("toques", function()
	check(C.dentro(50, 50, 0, 0, 100, 100, 0) and not C.dentro(150, 50, 0, 0, 100, 100, 0), "dentro / fora do botão")
	check(C.dentro(110, 50, 0, 0, 100, 100, 24) and not C.dentro(130, 50, 0, 0, 100, 100, 24), "folga de MARGEM: só solta bem fora")
	local dx, dy = C.ajuste(50, 50, 0, 0, 100, 100)
	check(dx == 0 and dy == 0, "toque dentro: nada a corrigir")
	dx, dy = C.ajuste(50, 180, 0, 0, 100, 100)
	check(dx == 0 and dy == 80, "toque que o Roblox deu no botão mas as contas põem fora: a diferença é corrigida")
	local rets = {
		Esquerda = { 0, 200, 96, 96, "esquerda" },
		Direita = { 106, 200, 96, 96, "esquerda" },
		Acelerar = { 690, 160, 104, 136, "direita" },
		Drift = { 584, 128, 96, 72, "direita" },
	}
	check(C.aoMover("Esquerda", 50, 250, rets, 24) == "Esquerda", "mexeu dentro: continua")
	check(C.aoMover("Esquerda", 100, 250, rets, 24) == "Esquerda", "no vão entre as setas (folga): continua")
	check(C.aoMover("Esquerda", 150, 250, rets, 24) == "Direita", "escorregou de ◀ para ▶: troca (polegar rolando)")
	check(C.aoMover("Esquerda", 400, 100, rets, 24) == nil, "escorregou para longe: solta")
	rets.Freio = { 584, 216, 96, 80, "direita" }
	local fp = C.BOTOES.FOLGA_PEDAL or 24
	check(C.aoMover("Acelerar", 620, 150, rets, 24) == nil, "do ACELERAR para dentro do DRIFT: solta, não troca de pedal (BUG-DIRECAO-2)")
	check(C.aoMover("Acelerar", 620, 260, rets, 24) == nil, "do ACELERAR para dentro do FREIO: solta, não troca de pedal")
	check(C.aoMover("Acelerar", 690 - fp + 2, 260, rets, 24) == "Acelerar", "pedal: dentro da FOLGA_PEDAL continua no ACELERAR")
	check(C.aoMover("Freio", 690 + 20, 250, rets, 24) == nil, "do FREIO para o ACELERAR: solta, não acelera")
	check(C.aoMover("Drift", 590, 250, rets, 24) == nil, "do DRIFT para o FREIO: solta")
	check(C.aoMover("Esquerda", 640, 160, rets, 24) == nil, "não pula para o outro lado da tela")
	local T = C.novosToques()
	local a, b, c, d = {}, {}, {}, {}
	T.aperta(a, "Acelerar")
	T.aperta(b, "Esquerda")
	T.aperta(c, "Drift")
	local e = T.estado()
	check(e.Acelerar and e.Esquerda and e.Drift and not e.Direita, "três dedos: ACELERAR, ◀ e DRIFT juntos")
	T.solta(b)
	e = T.estado()
	check(e.Acelerar and e.Drift and not e.Esquerda, "soltar ◀ não solta os outros")
	T.aperta(d, "Acelerar")
	T.solta(a)
	check(T.estado().Acelerar == true and T.apertado("Acelerar"), "dois dedos no mesmo botão: soltar um não solta o botão")
	T.solta(d)
	check(not T.apertado("Acelerar") and T.apertado("Drift"), "soltou o último: solta")
	T.solta({})
	check(T.botaoDe(c) == "Drift" and T.quantos() == 1, "soltar um toque desconhecido não faz nada")
	T.aperta(c, "Freio")
	check(T.botaoDe(c) == "Freio" and not T.apertado("Drift"), "um toque segura um botão só")
	T.soltaTudo()
	check(T.quantos() == 0 and next(T.estado()) == nil, "soltar tudo")
end)

-- =====================================================================================
-- servidor: a opção no save (só as opções da lista, só sim/não)
-- =====================================================================================
parte("save", function()
	check(PlayerData.PREFS[C.PREF] == true, "PlayerData.PREFS tem 'botoes' (padrão: Botões)")
	local d = PlayerData.reconcile(nil)
	check(d.prefs.botoes == true, "jogador novo: Botões")
	d = PlayerData.reconcile({ prefs = { botoes = false, livro = false } })
	check(d.prefs.botoes == false and d.prefs.livro == false, "save com Joystick volta Joystick")
	d = PlayerData.reconcile({ prefs = { botoes = "joystick", hack = true } })
	check(d.prefs.botoes == true and d.prefs.hack == nil, "valor estranho no save: Botões; chave estranha some")
	local data = PlayerData.reconcile(nil)
	local getAntes, notifyAntes = PlayerData.get, PlayerData.notify
	local avisos = 0
	PlayerData.get = function()
		return data
	end
	PlayerData.notify = function()
		avisos = avisos + 1
	end
	local ok = ShopService.setPref({}, "botoes", false)
	check(ok == true and data.prefs.botoes == false and avisos == 1, "Prefs botoes = false (Joystick) aceito e avisado")
	ok = ShopService.setPref({}, "botoes", true)
	check(ok == true and data.prefs.botoes == true, "e de volta para Botões")
	ok = ShopService.setPref({}, "botoes", "joystick")
	check(ok == false and data.prefs.botoes == true, "só sim/não")
	ok = ShopService.setPref({}, "turbo", true)
	check(ok == false and data.prefs.turbo == nil, "só opções da lista")
	PlayerData.get, PlayerData.notify = getAntes, notifyAntes
end)

-- =====================================================================================
-- o cliente de verdade num celular deitado
-- =====================================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local player = Instance.new("Player")
player.Name = "Teste"
player.DisplayName = "Dono"
player.UserId = 1
player.Parent = Players
Players.LocalPlayer = player
local pg = Instance.new("PlayerGui")
pg.Name = "PlayerGui"
pg.Parent = player
local pscripts = Instance.new("Folder")
pscripts.Name = "PlayerScripts"
pscripts.Parent = player
local W, H = 800, 360
local cam = Instance.new("Camera")
rawget(cam, "_p").ViewportSize = Vector2.new(W, H)
cam.FieldOfView = 70
cam.CFrame = CFrame.new(0, 30, 60)
cam.CameraType = "CameraType.Custom"
workspace.CurrentCamera = cam
GuiService.TouchControlsEnabled = true
UIS.TouchEnabled = true
local ultimaEntrada = Enum.UserInputType.Touch
UIS.GetLastInputType = function()
	return ultimaEntrada
end
UserSettings = function()
	return { GetService = function(_, nome)
		return nome == "UserGameSettings" and { SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel10 } or nil
	end }
end
local chao = Instance.new("Part")
chao.Name = "Chao"
chao.Size = Vector3.new(4000, 1, 4000)
chao.CFrame = CFrame.new(0, -0.5, 0)
chao.Anchored = true
chao.Parent = workspace
workspace.Raycast = function(_, origem, dir)
	if origem.Y > 0 and origem.Y + dir.Y <= 0 then
		return { Position = Vector3.new(origem.X, 0, origem.Z), Normal = Vector3.new(0, 1, 0), Instance = chao }
	end
	return nil
end
local function remoto(cls, nome)
	local r = Instance.new(cls)
	r.Name = nome
	r.Parent = rs
	return r
end
local carAction = remoto("RemoteEvent", "CarAction")
local dataSync = remoto("RemoteEvent", "DataSync")
local shopAction = remoto("RemoteFunction", "ShopAction")
local getData = remoto("RemoteFunction", "GetData")
remoto("RemoteEvent", "Aviso")
local snap = { money = 30000, owned = { solaris_gt = true }, selected = "solaris_gt", custom = {}, prefs = { livro = false, vidro = true }, pecas = {} }
getData.InvokeServer = function()
	return snap
end
shopAction.InvokeServer = function()
	return true, "ok"
end
local disparos = {}
carAction.FireServer = function(_, a)
	table.insert(disparos, a)
end
shared = {}
local carros = Instance.new("Folder")
carros.Name = "Cars"
carros.Parent = workspace

-- as telas de verdade: DIÁRIO (Livro, com "abrir ao entrar" desligado), MENU e dinheiro (Shop), DriveHUD
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Livro.lua", Instance.new("LocalScript"))
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Shop.lua", Instance.new("LocalScript"))
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/DriveHUD.lua", Instance.new("LocalScript"))
local scr = Instance.new("LocalScript")
scr:SetAttribute("Teste", true)
local okDC, errDC = pcall(RUNSCRIPT, L .. "StarterPlayer/StarterPlayerScripts/DriveController.lua", scr)
check(okDC, "DriveController roda: " .. tostring(errDC))
local K = shared.DirecaoTeste
check(K ~= nil, "ganchos de teste do DriveController")
local scrE = Instance.new("LocalScript")
scrE:SetAttribute("Teste", true)
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/EfeitosCarro.lua", scrE)
local KE = shared.EfeitosTeste
check(pg:FindFirstChild("DiarioBotao") and pg.DiarioBotao.Enabled and pg:FindFirstChild("ShopUI") and pg:FindFirstChild("DriveHUD"), "DIÁRIO, loja e HUD na tela")

-- o carro do jogador (Sora GT) e o personagem
local def = CarCatalog.byId.solaris_gt
local geo = CarGeometry[def.model]
local carro, seat = CarBuilder.build(def, CFrame.new(0, geo.radius + 0.3, 0), nil, nil)
carro:SetAttribute("OwnerUserId", 1)
seat:SetAttribute("OwnerUserId", 1)
seat.ThrottleFloat = 0
seat.SteerFloat = 0
carro.Parent = carros
local char = Instance.new("Model")
char.Name = "Teste"
local hum = Instance.new("Humanoid")
hum.Health = 100
hum.Parent = char
char.Parent = workspace
player.Character = char
FIRE(player.CharacterAdded, char)

local function rodar(seg)
	for _ = 1, math.max(1, math.floor(seg / DT + 0.5)) do
		FIRE(RunService.Heartbeat, DT)
	end
end
local function S()
	return K and K.estado() or {}
end
local function guiControles()
	return pg:FindFirstChild(C.GUI or "ControlesToque")
end
local function botao(nome)
	local g = guiControles()
	return g and g:FindFirstChild(nome, true)
end
local function aparecendo()
	local g = guiControles()
	local raiz = g and g:FindFirstChild("Botoes")
	return g ~= nil and g.Enabled == true and raiz ~= nil and raiz.Visible == true
end
local hud = pg.DriveHUD
local function hudBotao(nome)
	return hud:FindFirstChild(nome, true)
end
-- the drawn arrows point the right way: in Roblox a positive Rotation turns clockwise on screen, so for ◀ the
-- upper stroke rises to the right (-45°) and the lower one falls (+45°); ▶ is the mirror image
for nome, cima in pairs({ Esquerda = -45, Direita = 45 }) do
	local b = botao(nome)
	local tracos = {}
	for _, c in ipairs(b and b:GetChildren() or {}) do
		if c.Name == "Seta" then
			table.insert(tracos, c)
		end
	end
	table.sort(tracos, function(p, q)
		return p.Position.Y.Offset < q.Position.Y.Offset
	end)
	check(#tracos == 2 and tracos[1].Rotation == cima and tracos[2].Rotation == -cima,
		nome .. ": seta desenhada aponta para o lado certo (" .. (nome == "Esquerda" and "◀" or "▶") .. ")")
end
local motores, servos, rodasTras, rodasFrente = {}, {}, {}, {}
for _, c in ipairs(carro.Drive:GetChildren()) do
	if c.ClassName == "HingeConstraint" then
		if c.ActuatorType == Enum.ActuatorType.Motor then
			table.insert(motores, c)
		else
			table.insert(servos, c)
		end
	end
end
for _, t in ipairs({ "RL", "RR" }) do
	table.insert(rodasTras, carro["Wheel" .. t])
end
for _, t in ipairs({ "FL", "FR" }) do
	table.insert(rodasFrente, carro["Wheel" .. t])
end
local TOP, TORQUE, RAIO = seat:GetAttribute("TopSpeed"), seat:GetAttribute("Torque"), seat:GetAttribute("WheelRadius")
local function motoresEm(w, torque)
	for _, m in ipairs(motores) do
		if not near(m.AngularVelocity, w, 1e-6) or (torque and m.MotorMaxTorque ~= torque) then
			return false
		end
	end
	return #motores == 4
end
local function angulo()
	return servos[1].TargetAngle
end
local function atrito(roda)
	local pp = roda.CustomPhysicalProperties
	return pp and pp.Friction
end
local function por(v, lado)
	seat.CFrame = CFrame.new(seat.Position)
	seat.AssemblyLinearVelocity = Vector3.new(lado or 0, 0, -v) -- frente do carro = -Z
end

-- caixas na tela: as dos botões viram AbsolutePosition/AbsoluteSize (o Roblox calcula; aqui vêm do dump)
local function caixas(topo, w, h)
	return CAIXAS_TELA(pg, w or W, h or H, topo)
end
local function caixaDe(lista, nome)
	for _, b in ipairs(lista) do
		if b.n == nome then
			return b
		end
	end
	return nil
end
local function medir(desvioY)
	local lista = caixas(36)
	for _, n in ipairs({ "Acelerar", "Freio", "Drift", "Esquerda", "Direita" }) do
		local b, cx = botao(n), caixaDe(lista, n)
		if b and cx then
			rawget(b, "_p").AbsolutePosition = Vector2.new(cx.x, cx.y + (desvioY or 0))
			rawget(b, "_p").AbsoluteSize = Vector2.new(cx.w, cx.h)
		end
	end
	return lista
end
local function centro(nome)
	local cx = caixaDe(caixas(36), nome)
	return cx.x + cx.w / 2, cx.y + cx.h / 2
end
local function novoToque(x, y)
	return { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin, Position = Vector3.new(x, y, 0), KeyCode = Enum.KeyCode.Unknown }
end
local function aperta(nome, dx, dy)
	local x, y = centro(nome)
	local i = novoToque(x + (dx or 0), y + (dy or 0))
	FIRE(botao(nome).InputBegan, i)
	return i
end
local function solta(i)
	i.UserInputState = Enum.UserInputState.End
	FIRE(UIS.TouchEnded, i, false)
end
local function move(i, x, y)
	i.Position = Vector3.new(x, y, 0)
	i.UserInputState = Enum.UserInputState.Change
	FIRE(UIS.TouchMoved, i, false)
end
local function apertados()
	return S().toques or {}
end

-- quadros para a evidência (render_livro.js, PREFIXO=porto-controles-, FUNDO=<imagem do jogo>)
local function quadro(nome, legenda)
	print("@@QUADRO " .. nome .. "@@" .. legenda .. '@@3D@@{"jogo":true,"fundo":true,"w":' .. W .. ',"h":' .. H .. "}@@GUI@@" .. DUMP_TELA(pg, W, H) .. "@@FIM@@")
end

-- nada encosta em nada: cada botão/caixa visível da tela contra cada outro (o que está todo dentro de um botão é
-- dele: texto, setas)
local function solido(b)
	return b.w > 0 and b.h > 0 and ((b.bt or 1) < 0.999 or b.stroke or (b.t and b.t ~= "" and (b.tt or 0) < 1))
end
local function confereTela(rotulo, topo, w, h)
	local lista = caixas(topo, w, h)
	local nossos = { Acelerar = 1, Freio = 1, Drift = 1, Esquerda = 1, Direita = 1, Chamar = 1, Virar = 1, Guardar = 1, Sair = 1, EntrarSair = 1 }
	local achados, ruins, fora = 0, {}, {}
	for _, a in ipairs(lista) do
		if nossos[a.n] then
			achados = achados + 1
			if a.x < 0 or a.y < (topo or 36) - 0.5 or a.x + a.w > (w or W) + 0.5 or a.y + a.h > (h or H) + 0.5 then
				table.insert(fora, a.n)
			end
			for _, o in ipairs(lista) do
				if o ~= a and solido(o) then
					local cruza = a.x < o.x + o.w - 0.5 and o.x < a.x + a.w - 0.5 and a.y < o.y + o.h - 0.5 and o.y < a.y + a.h - 0.5
					local dentroDeA = o.x >= a.x - 0.5 and o.y >= a.y - 0.5 and o.x + o.w <= a.x + a.w + 0.5 and o.y + o.h <= a.y + a.h + 0.5
					if cruza and not dentroDeA then
						table.insert(ruins, a.n .. " x " .. o.n .. (o.t and o.t ~= "" and ("(" .. o.t .. ")") or ""))
					end
				end
			end
			if a.c == "TextButton" and (a.n == "Acelerar" or a.n == "Freio" or a.n == "Drift" or a.n == "Esquerda" or a.n == "Direita") then
				check(a.h >= 72 and a.w >= 72, rotulo .. ": " .. a.n .. " grande para o dedo (" .. a.w .. "x" .. a.h .. ")")
			end
		end
	end
	check(achados >= 9, rotulo .. ": 5 botões de dirigir + CHAMAR, VIRAR, GUARDAR e o SAIR grande na tela (" .. achados .. ")")
	check(#ruins == 0, rotulo .. ": nada encostando " .. table.concat(ruins, "; "))
	check(#fora == 0, rotulo .. ": tudo dentro da tela " .. table.concat(fora, ", "))
end

parte("antes de sentar", function()
	rodar(0.2)
	check(not aparecendo(), "a pé: sem botões de dirigir")
	check(GuiService.TouchControlsEnabled == true, "a pé: o joystick do Roblox fica")
	check(player:GetAttribute(C.ATRIBUTO) ~= true, "a pé: atributo dos controles desligado")
	check(hudBotao("Sair") == nil or hudBotao("Sair").Visible == false, "a pé: sem SAIR")
end)

parte("sentou no próprio carro (celular)", function()
	hum.SeatPart = seat
	rodar(0.1)
	check(aparecendo(), "motorista no celular: botões de dirigir aparecem")
	check(GuiService.TouchControlsEnabled == false, "joystick e pulo do Roblox escondidos (não brigam com os botões)")
	check(player:GetAttribute(C.ATRIBUTO) == true, "atributo avisa o DriveHUD")
	local grande = hudBotao("EntrarSair")
	check(grande and grande.Visible == true and grande.Text == "SAIR", "SAIR grande aparece (o pulo está escondido)")
	check(hudBotao("Sair") and hudBotao("Sair").Visible == false, "o SAIR pequeno da fileira fica escondido (o grande faz o mesmo)")
	check(guiControles().ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets and guiControles().ResetOnSpawn == false, "fora do entalhe da tela (DeviceSafeInsets) e não some ao renascer")
	check(botao("Acelerar").ClassName == "TextButton" and botao("Acelerar").AutoButtonColor == false and botao("Acelerar").BackgroundTransparency > 0.2, "semitransparentes, com o apertado desenhado por nós")
	check(#botao("Esquerda"):GetChildren() > 0 and #botao("Direita"):GetChildren() > 0, "as setas são desenhadas (não dependem de fonte)")
	check(pg.DriveHUD.Velocimetro and pg.DriveHUD.Velocimetro.Visible == true, "velocímetro aparece")
	for _, topo in ipairs({ 36, 0, 58 }) do
		confereTela("800x360 topo " .. topo, topo)
	end
	confereTela("667x375", 36, 667, 375)
	-- com um recado do servidor no topo
	local aviso = hud:FindFirstChild("Aviso")
	aviso.Text = "Obrigado pela compra!"
	aviso.Visible = true
	confereTela("800x360 com recado", 36)
	aviso.Visible = false
	player:SetAttribute("CarSpeed", 0)
	medir()
	quadro("1_dirigindo", "No carro, celular deitado: ◀ ▶ à esquerda; ACELERAR, FREIO/RÉ e DRIFT à direita; HUD em cima")
end)

parte("acelerar, frear, dar ré", function()
	medir()
	por(0)
	local a = aperta("Acelerar")
	rodar(DT)
	check(apertados().Acelerar == true, "ACELERAR apertado")
	check(motoresEm(-TOP / RAIO, TORQUE), "ACELERAR: as 4 rodas para a frente na força do carro")
	check(seat.ThrottleFloat == 1, "o acelerador vai para o assento (fumaça e chamas do EfeitosCarro)")
	check(botao("Acelerar").BackgroundTransparency < botao("Freio").BackgroundTransparency, "apertado fica mais forte")
	local f = aperta("Freio")
	rodar(DT)
	check(motoresEm(0, 1500), "os dois pedais: nem acelera nem dá ré (freio-motor)")
	solta(a)
	rodar(DT)
	check(apertados().Acelerar == nil and apertados().Freio == true, "soltar ACELERAR não solta o FREIO")
	check(motoresEm(TOP / RAIO, TORQUE), "FREIO/RÉ: rodas ao contrário (freia e, parado, dá ré)")
	check(seat.ThrottleFloat == -1, "acelerador -1 no assento")
	solta(f)
	rodar(DT)
	check(motoresEm(0, 1500) and seat.ThrottleFloat == 0, "soltou tudo: freio-motor")
end)

parte("direção com rampa e vários dedos", function()
	medir()
	por(30)
	local a = aperta("Acelerar")
	local d = aperta("Direita")
	rodar(DT)
	local frac = math.min(30 / TOP, 1)
	local cheio = C.anguloMaximo(frac, 0)
	check(angulo() < 0 and angulo() > -cheio, "▶: começa a virar, sem ir direto ao fim (" .. angulo() .. ")")
	rodar(0.6)
	check(near(angulo(), -cheio, 1e-6), "▶ segurado: vira tudo (" .. angulo() .. ")")
	check(motoresEm(-TOP / RAIO, TORQUE), "acelerando e virando ao mesmo tempo")
	check(near(seat.SteerFloat, 1), "a direção vai para o assento")
	local x = aperta("Drift")
	rodar(DT)
	check(apertados().Acelerar and apertados().Direita and apertados().Drift, "três dedos: ACELERAR + ▶ + DRIFT")
	solta(d)
	rodar(DT)
	check(apertados().Acelerar and apertados().Drift and not apertados().Direita, "soltar ▶ não solta os outros")
	check(angulo() < 0 and angulo() > -C.anguloMaximo(frac, 1), "soltou ▶: volta ao centro aos poucos")
	rodar(0.5)
	solta(x)
	rodar(0.8)
	check(near(angulo(), 0, 1e-6), "de volta ao centro")
	local e = aperta("Esquerda")
	rodar(0.6)
	check(angulo() > 0, "◀: vira para o outro lado")
	local d2 = aperta("Direita")
	rodar(0.6)
	check(near(angulo(), 0, 1e-6), "◀ e ▶ juntos: reto")
	solta(e)
	solta(d2)
	-- soltar pelo próprio botão (InputEnded do botão) também solta
	local d3 = aperta("Direita")
	rodar(DT)
	d3.UserInputState = Enum.UserInputState.End
	FIRE(botao("Direita").InputEnded, d3)
	rodar(DT)
	check(not apertados().Direita, "InputEnded do botão solta")
	-- um toque que terminou sem evento (o celular perdeu o aviso) é solto no quadro seguinte
	local d4 = aperta("Direita")
	rodar(DT)
	d4.UserInputState = Enum.UserInputState.End
	rodar(DT)
	check(not apertados().Direita, "toque que acabou sem aviso: solto")
	solta(a)
	rodar(0.5)
end)

parte("escorregar para fora", function()
	medir()
	por(20)
	local a = aperta("Acelerar")
	rodar(DT)
	local cx = caixaDe(caixas(36), "Acelerar")
	move(a, cx.x + cx.w + 10, cx.y + cx.h / 2) -- um pouco para fora: folga
	rodar(DT)
	check(apertados().Acelerar == true, "um pouco para fora (dentro da folga): continua")
	move(a, cx.x - 300, cx.y - 120) -- longe
	rodar(DT)
	check(apertados().Acelerar == nil and motoresEm(0, 1500), "escorregou para longe: solta e para de acelerar")
	move(a, cx.x + cx.w / 2, cx.y + cx.h / 2) -- voltou para cima do botão sem levantar o dedo
	rodar(DT)
	check(apertados().Acelerar == nil, "voltou sem levantar o dedo: não aperta de novo")
	solta(a)
	-- polegar rolando de ◀ para ▶
	local e = aperta("Esquerda")
	rodar(DT)
	local dx, dy = centro("Direita")
	move(e, dx, dy)
	rodar(DT)
	check(apertados().Direita == true and not apertados().Esquerda, "rolou de ◀ para ▶: troca")
	solta(e)
	rodar(DT)
	check(next(apertados()) == nil, "nada apertado")
	-- coordenadas do toque deslocadas das do botão (inset do topo diferente): o aperto corrige
	medir(-80)
	local b = aperta("Acelerar")
	rodar(DT)
	move(b, cx.x + cx.w / 2 + 6, cx.y + cx.h / 2 + 4)
	rodar(DT)
	check(apertados().Acelerar == true, "inset diferente: mexer o dedo no botão não solta")
	move(b, cx.x - 300, cx.y)
	rodar(DT)
	check(apertados().Acelerar == nil, "inset diferente: escorregar para longe solta")
	solta(b)
	medir()
	-- perdeu o foco (notificação, troca de app): solta tudo
	local c = aperta("Acelerar")
	rodar(DT)
	FIRE(UIS.WindowFocusReleased)
	rodar(DT)
	check(next(apertados()) == nil, "perdeu o foco: solta tudo")
	c.UserInputState = Enum.UserInputState.End
end)

parte("DRIFT: traseira solta", function()
	medir()
	local R = C.DRIFT
	por(R.VEL_MIN + 40)
	rodar(0.2)
	check(near(atrito(rodasTras[1]), 2.2, 1e-6) and near(atrito(rodasFrente[1]), 2.2, 1e-6), "sem DRIFT: atrito de fábrica")
	local a = aperta("Acelerar")
	local d = aperta("Direita")
	local x = aperta("Drift")
	rodar(math.max(R.ENTRA, 1 / C.DIRECAO.RAMPA) + 0.1)
	local alvo = 2.2 * R.ADERENCIA_TRASEIRA
	check(near(atrito(rodasTras[1]), alvo, 1e-3) and near(atrito(rodasTras[2]), alvo, 1e-3), "DRIFT: rodas de trás com ADERENCIA_TRASEIRA do atrito (" .. tostring(atrito(rodasTras[1])) .. ")")
	check(near(atrito(rodasFrente[1]), 2.2, 1e-6) and near(atrito(rodasFrente[2]), 2.2, 1e-6), "DRIFT: as da frente não mudam")
	local pp = rodasTras[1].CustomPhysicalProperties
	check(pp.FrictionWeight == 100 and pp.Density == 0.5 and pp.Elasticity == 0, "só o atrito muda (peso do atrito, densidade e elasticidade de fábrica)")
	check(near(seat:GetAttribute(C.ATRIBUTO_DRIFT), 1, 1e-6), "atributo Drift = 1 no assento (para a fumaça)")
	local frac = math.min((R.VEL_MIN + 40) / TOP, 1)
	check(near(angulo(), -C.anguloMaximo(frac, 1), 1e-6) and C.anguloMaximo(frac, 1) > C.anguloMaximo(frac, 0), "DRIFT: esterço maior na velocidade (" .. angulo() .. "°)")
	solta(x)
	rodar(DT)
	local meio = atrito(rodasTras[1])
	check(meio > alvo + 1e-6 and meio < 2.2, "soltou: o atrito volta aos poucos (" .. tostring(meio) .. ")")
	rodar(R.RECUPERA)
	check(near(atrito(rodasTras[1]), 2.2, 1e-6) and near(seat:GetAttribute(C.ATRIBUTO_DRIFT) or 0, 0, 1e-6), "em RECUPERA s volta ao atrito de fábrica")
	solta(d)
	-- devagar: o DRIFT não faz nada
	por(R.VEL_MIN - 10)
	local y = aperta("Drift")
	rodar(0.5)
	check(near(atrito(rodasTras[1]), 2.2, 1e-6), "devagar: DRIFT não mexe na traseira")
	solta(y)
	solta(a)
	rodar(0.2)
end)

parte("DRIFT: contra-esterço", function()
	medir()
	local R = C.DRIFT
	por(R.VEL_MIN + 40, -30) -- indo para a esquerda do carro: a traseira saiu para a direita... do ponto de vista do carro
	local x = aperta("Drift")
	rodar(0.3)
	check(angulo() > 0, "sem tocar nas setas, a ajuda vira para onde o carro está indo (" .. angulo() .. "°)")
	local lim = R.CONTRA_LIMITE * C.anguloMaximo(math.min((R.VEL_MIN + 40) / TOP, 1), 1)
	check(angulo() <= lim + 1e-6, "ajuda pequena (até CONTRA_LIMITE da direção)")
	solta(x)
	rodar(R.RECUPERA + 0.2)
	check(near(angulo(), 0, 1e-6), "sem DRIFT a ajuda some")
	por(0)
	rodar(0.2)
end)

parte("fumaça do freio de mão (EfeitosCarro)", function()
	local F = E.FREIO_DE_MAO
	check(type(F) == "table" and F.VEL_MIN == C.DRIFT.VEL_MIN, "FREIO_DE_MAO.VEL_MIN = Controles.DRIFT.VEL_MIN")
	check(E.freioDeMao(nil, 80) == 0 and E.freioDeMao(0, 80) == 0, "sem DRIFT: nada")
	check(E.freioDeMao(1, F.VEL_MIN - 1) == 0, "devagar: nada")
	check(near(E.freioDeMao(1, F.VEL_PLENA + 20), F.FORCA), "DRIFT todo em velocidade: FORCA")
	check(E.marca(E.freioDeMao(1, F.VEL_PLENA), 0, 0), "DRIFT todo em velocidade: risca o chão")
	check(near(E.freioDeMao(0.5, F.VEL_PLENA), F.FORCA * 0.5) and E.freioDeMao(3, F.VEL_PLENA) <= F.FORCA, "proporcional e preso")
end)

parte("DRIFT: fumaça e marcas", function()
	check(KE ~= nil, "EfeitosCarro com ganchos")
	medir()
	local R = C.DRIFT
	local function rodaFumaca()
		local c = KE.estado().carros[carro]
		local r = c and c.rodas and c.rodas[1]
		return r and r.emissor and r.emissor.Rate or 0
	end
	local function marcas()
		return KE.estado().marcas:tamanho()
	end
	local v = R.VEL_MIN + 50
	por(v)
	local function andar(seg)
		for _ = 1, math.floor(seg / DT + 0.5) do
			carro:PivotTo(carro:GetPivot() + seat.AssemblyLinearVelocity * DT)
			FIRE(RunService.Heartbeat, DT)
		end
	end
	andar(0.5)
	check(rodaFumaca() == 0, "reto sem DRIFT: sem fumaça")
	local m0 = marcas()
	local x = aperta("Drift")
	andar(0.6)
	check(rodaFumaca() > 0, "DRIFT segurado em velocidade: fumaça nas rodas de trás (" .. tostring(rodaFumaca()) .. "/s)")
	check(marcas() > m0, "DRIFT segurado em velocidade: marcas de pneu no chão (" .. (marcas() - m0) .. ")")
	quadro("3_drift", "DRIFT: ACELERAR + ◀ + DRIFT apertados ao mesmo tempo (fundo: a deriva do EfeitosCarro)")
	solta(x)
	andar(R.RECUPERA + 0.6)
	check(rodaFumaca() == 0, "soltou o DRIFT: a fumaça para")
	por(0)
	rodar(0.2)
end)

parte("quadros apertados", function()
	medir()
	por(60)
	player:SetAttribute("CarSpeed", 87)
	local a = aperta("Acelerar")
	local d = aperta("Direita")
	rodar(0.3)
	quadro("2_acelerando", "ACELERAR + ▶ apertados (dois dedos): os apertados ficam acesos")
	local e = aperta("Esquerda")
	solta(d)
	local x = aperta("Drift")
	rodar(0.3)
	quadro("3b_drift_botoes", "DRIFT: ACELERAR + ◀ + DRIFT ao mesmo tempo (três dedos)")
	solta(a)
	solta(e)
	solta(x)
	por(0)
	player:SetAttribute("CarSpeed", 0)
	rodar(0.3)
end)

parte("teclado e controle", function()
	local acao = ACAO(CAS, "FreioDeMao")
	check(acao ~= nil, "Espaço/B ligados enquanto dirige")
	if not acao then
		return
	end
	local temEspaco, temB = false, false
	for _, t in ipairs(acao.teclas) do
		temEspaco = temEspaco or t == Enum.KeyCode.Space
		temB = temB or t == Enum.KeyCode.ButtonB
	end
	check(temEspaco and temB, "Espaço (teclado) e B (controle)")
	check(acao.prio ~= nil or Enum.ContextActionPriority.High.Value == nil, "prioridade acima do pulo")
	-- teclado: os botões somem, o carro anda pelo assento como sempre
	ultimaEntrada = Enum.UserInputType.Keyboard
	FIRE(UIS.LastInputTypeChanged, Enum.UserInputType.Keyboard)
	rodar(2 * DT) -- o DriveHUD (que roda antes, aqui) acompanha no quadro seguinte
	check(not aparecendo() and GuiService.TouchControlsEnabled == true, "teclado: botões somem e os controles do Roblox voltam")
	check(player:GetAttribute(C.ATRIBUTO) == false and hudBotao("Sair").Visible == false, "teclado: HUD como antes (sem SAIR)")
	local R = C.DRIFT
	por(60)
	rodar(R.RECUPERA) -- o DRIFT dos quadros anteriores já voltou
	seat.ThrottleFloat = 1
	seat.SteerFloat = 1
	rodar(DT)
	check(motoresEm(-TOP / RAIO, TORQUE), "teclado: acelerador do assento, como antes")
	check(near(angulo(), -(32 + (8 - 32) * math.min(60 / TOP, 1)), 1e-9), "teclado: direção do assento na hora, com o esterço de antes")
	local esp = { KeyCode = Enum.KeyCode.Space, UserInputType = Enum.UserInputType.Keyboard }
	local r = acao.fn("FreioDeMao", Enum.UserInputState.Begin, esp)
	check(r == Enum.ContextActionResult.Sink, "Espaço em velocidade: freio de mão (não pula do carro)")
	rodar(R.ENTRA + 0.1)
	check(near(atrito(rodasTras[1]), 2.2 * R.ADERENCIA_TRASEIRA, 1e-3), "Espaço segurado: traseira solta")
	r = acao.fn("FreioDeMao", Enum.UserInputState.End, esp)
	check(r == Enum.ContextActionResult.Sink, "soltar o Espaço do freio de mão também fica com a gente")
	rodar(R.RECUPERA + 0.1)
	check(near(atrito(rodasTras[1]), 2.2, 1e-6), "soltou o Espaço: traseira volta")
	por(5)
	r = acao.fn("FreioDeMao", Enum.UserInputState.Begin, esp)
	check(r == Enum.ContextActionResult.Pass, "Espaço devagar: passa para o pulo (sai do carro, como antes)")
	acao.fn("FreioDeMao", Enum.UserInputState.End, esp)
	local b = { KeyCode = Enum.KeyCode.ButtonB, UserInputType = Enum.UserInputType.Gamepad1 }
	por(60)
	r = acao.fn("FreioDeMao", Enum.UserInputState.Begin, b)
	rodar(R.ENTRA + 0.1)
	check(r == Enum.ContextActionResult.Sink and near(atrito(rodasTras[1]), 2.2 * R.ADERENCIA_TRASEIRA, 1e-3), "B do controle: freio de mão")
	acao.fn("FreioDeMao", Enum.UserInputState.End, b)
	rodar(R.RECUPERA + 0.1)
	seat.ThrottleFloat = 0
	seat.SteerFloat = 0
	por(0)
	-- tocou na tela de novo: os botões voltam
	ultimaEntrada = Enum.UserInputType.Touch
	FIRE(UIS.LastInputTypeChanged, Enum.UserInputType.Touch)
	rodar(DT)
	check(aparecendo() and GuiService.TouchControlsEnabled == false, "tocou na tela: botões de volta")
end)

parte("opção Joystick", function()
	snap.prefs.botoes = false
	FIRE(dataSync.OnClientEvent, snap)
	rodar(2 * DT)
	check(not aparecendo(), "Joystick: botões somem")
	check(GuiService.TouchControlsEnabled == true, "Joystick: o joystick e o pulo do Roblox voltam")
	check(player:GetAttribute(C.ATRIBUTO) == false and hudBotao("Sair").Visible == false, "Joystick: HUD como antes")
	seat.ThrottleFloat = 1
	rodar(DT)
	check(motoresEm(-TOP / RAIO, TORQUE), "Joystick: o carro anda pelo assento (joystick do Roblox)")
	seat.ThrottleFloat = 0
	rodar(DT)
	quadro("4_joystick", "Opção Joystick: os botões somem e volta o joystick do Roblox (desenhado pelo Roblox, não aqui)")
	snap.prefs.botoes = true
	FIRE(dataSync.OnClientEvent, snap)
	rodar(DT)
	check(aparecendo() and GuiService.TouchControlsEnabled == false, "Botões de novo")
end)

parte("livro aberto por cima", function()
	medir()
	local a = aperta("Acelerar")
	rodar(DT)
	-- o livro (Livro.client) desliga as outras telas e os controles de toque
	guiControles().Enabled = false
	GuiService.TouchControlsEnabled = false
	rodar(DT)
	check(next(apertados()) == nil and motoresEm(0, 1500), "livro aberto: solta os pedais")
	check(GuiService.TouchControlsEnabled == false, "livro aberto: não devolve o joystick por cima do livro")
	a.UserInputState = Enum.UserInputState.End
	-- o livro fecha e devolve tudo
	guiControles().Enabled = true
	GuiService.TouchControlsEnabled = true
	rodar(DT)
	check(aparecendo() and GuiService.TouchControlsEnabled == false, "livro fechou: botões de novo, joystick escondido")
end)

parte("SAIR e sair do carro", function()
	local sair = hudBotao("Sair")
	hum.Jump = false
	FIRE(sair.Activated)
	check(hum.Jump == true, "SAIR: pula do carro (o que o botão de pulo fazia)")
	medir()
	local a = aperta("Acelerar")
	local x = aperta("Drift")
	por(60)
	rodar(0.3)
	hum.SeatPart = nil
	rodar(2 * DT)
	check(not aparecendo(), "fora do carro: botões somem")
	check(GuiService.TouchControlsEnabled == true, "fora do carro: joystick e pulo do Roblox de volta")
	check(player:GetAttribute(C.ATRIBUTO) == false, "fora do carro: atributo desligado")
	check(hudBotao("Sair").Visible == false and hudBotao("Chamar").Size.Y.Offset == 56, "fora do carro: HUD como antes")
	check(near(atrito(rodasTras[1]), 2.2, 1e-6) and near(atrito(rodasTras[2]), 2.2, 1e-6), "fora do carro: atrito de fábrica de volta")
	check(motoresEm(0, 10000), "fora do carro: rodas travadas (freio de estacionamento)")
	check(ACAO(CAS, "FreioDeMao") == nil, "fora do carro: Espaço volta a ser só pulo")
	check(next(apertados()) == nil, "fora do carro: nada apertado")
	a.UserInputState = Enum.UserInputState.End
	x.UserInputState = Enum.UserInputState.End
end)

parte("quem vê os botões", function()
	-- carro de outro jogador: nada
	local outro, seatOutro = CarBuilder.build(def, CFrame.new(40, geo.radius + 0.3, 0), nil, nil)
	outro:SetAttribute("OwnerUserId", 2)
	seatOutro:SetAttribute("OwnerUserId", 2)
	outro.Parent = carros
	hum.SeatPart = seatOutro
	rodar(DT)
	check(not aparecendo() and GuiService.TouchControlsEnabled == true, "no carro dos outros: sem botões")
	hum.SeatPart = nil
	rodar(DT)
	-- PC sem tela de toque: nada
	UIS.TouchEnabled = false
	ultimaEntrada = Enum.UserInputType.Keyboard
	FIRE(UIS.LastInputTypeChanged, Enum.UserInputType.Keyboard)
	hum.SeatPart = seat
	rodar(DT)
	check(not aparecendo() and GuiService.TouchControlsEnabled == true, "PC: sem botões")
	check(ACAO(CAS, "FreioDeMao") ~= nil, "PC: Espaço é o freio de mão")
	hum.SeatPart = nil
	rodar(DT)
end)

-- =====================================================================================
-- OTIM-C: rede (dinheiro sem snapshot, prefs.graficos), HUD a 10 Hz, controle (X/Y/↓ e dicas), TV, loja no controle
-- =====================================================================================
local function comTaskSincrono(f)
	local antes = task.spawn
	task.spawn = function(fn, ...)
		fn(...)
	end
	local ok, e = pcall(f)
	task.spawn = antes
	if not ok then
		error(e, 0)
	end
end
local function textosEm(raiz)
	local t = {}
	for _, d in ipairs(raiz:GetDescendants()) do
		if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and d.Text and d.Text ~= "" then
			t[d.Text] = true
		end
	end
	return t
end
local function quadroTam(nome, legenda, w, h)
	print("@@QUADRO " .. nome .. "@@" .. legenda .. '@@3D@@{"jogo":true,"fundo":true,"w":' .. w .. ',"h":' .. h .. "}@@GUI@@" .. DUMP_TELA(pg, w, h) .. "@@FIM@@")
end
local function entrada(tipo)
	ultimaEntrada = tipo
	FIRE(UIS.LastInputTypeChanged, tipo)
end
local function teclasDe(acao)
	local t = {}
	for _, k in ipairs(acao and acao.teclas or {}) do
		t[k] = true
	end
	return t
end

parte("graficos no save", function()
	check(PlayerData.PREFS.graficos == "auto", "PREFS.graficos existe, padrão 'auto'")
	check(PlayerData.reconcile(nil).prefs.graficos == "auto", "jogador novo: graficos auto")
	for _, v in ipairs({ "auto", "alto", "medio", "baixo" }) do
		check(PlayerData.reconcile({ prefs = { graficos = v } }).prefs.graficos == v, "save com graficos=" .. v .. " volta igual")
	end
	for _, v in ipairs({ "ultra", true, 3, "", "AUTO" }) do
		check(PlayerData.reconcile({ prefs = { graficos = v } }).prefs.graficos == "auto", "graficos estranho no save vira auto: " .. tostring(v))
	end
	local d = PlayerData.reconcile({ prefs = { botoes = false, graficos = "baixo" } })
	check(d.prefs.botoes == false and d.prefs.graficos == "baixo" and d.prefs.livro == true, "graficos convive com as outras opções")
	local data = PlayerData.reconcile(nil)
	local getAntes, notifyAntes = PlayerData.get, PlayerData.notify
	local avisos = 0
	PlayerData.get = function()
		return data
	end
	PlayerData.notify = function()
		avisos = avisos + 1
	end
	for _, v in ipairs({ "baixo", "medio", "alto", "auto" }) do
		local ok = ShopService.setPref({}, "graficos", v)
		check(ok == true and data.prefs.graficos == v, "Prefs graficos=" .. v .. " aceito")
	end
	check(avisos == 4, "cada troca de graficos avisa (vai no snapshot)")
	for _, v in ipairs({ "ultra", true, false, 2, "AUTO", "" }) do
		local ok = ShopService.setPref({}, "graficos", v)
		check(ok == false and data.prefs.graficos == "auto", "Prefs graficos recusa " .. tostring(v))
	end
	check(ShopService.setPref({}, "botoes", "baixo") == false and data.prefs.botoes == true, "botoes continua só sim/não")
	check(ShopService.setPref({}, "livro", "auto") == false and data.prefs.livro == true, "livro continua só sim/não")
	check(avisos == 4, "recusado não avisa")
	PlayerData.get, PlayerData.notify = getAntes, notifyAntes
	local pd = Instance.new("Player")
	pd.UserId = 77
	data.prefs.graficos = "medio"
	PlayerData.setSession(pd, data)
	local s = PlayerData.snapshot(pd)
	check(s and s.prefs and s.prefs.graficos == "medio", "o snapshot leva prefs.graficos")
	PlayerData.setSession(pd, nil)
end)

parte("dinheiro sem snapshot", function()
	check(PlayerData.ATRIBUTO_DINHEIRO == "Dinheiro", "PlayerData.ATRIBUTO_DINHEIRO = 'Dinheiro'")
	local pd = Instance.new("Player")
	pd.Name = "Dono2"
	pd.UserId = 78
	local data = PlayerData.reconcile(nil)
	PlayerData.setSession(pd, data)
	local snaps = 0
	PlayerData.Changed:Connect(function(p)
		if p == pd then
			snaps = snaps + 1
		end
	end)
	comTaskSincrono(function()
		check(PlayerData.addMoney(pd, 25) == true, "addMoney aceita")
		check(data.money == 2525 and pd:GetAttribute("Dinheiro") == 2525, "dinheiro ao dirigir vai para o atributo Dinheiro (" .. tostring(pd:GetAttribute("Dinheiro")) .. ")")
		check(snaps == 0, "dinheiro ao dirigir não manda o snapshot inteiro (" .. snaps .. ")")
		for _ = 1, 10 do
			PlayerData.addMoney(pd, 3)
		end
		check(snaps == 0 and pd:GetAttribute("Dinheiro") == 2555, "10 s dirigindo: nenhum snapshot, atributo em dia")
		check(PlayerData.addMoney(pd, -999999) == false and pd:GetAttribute("Dinheiro") == 2555, "tirar mais do que tem: recusado, nada muda")
		PlayerData.notify(pd)
		check(snaps == 1 and pd:GetAttribute("Dinheiro") == 2555, "mudança de outra coisa: snapshot (atributo continua em dia)")
		check(PlayerData.snapshot(pd).money == 2555, "o snapshot continua com money (o Diário lê dali)")
		data.money = 100000
		local ok = ShopService.buy(pd, "aurion_b9")
		check(ok == true and snaps == 2 and pd:GetAttribute("Dinheiro") == data.money, "compra: snapshot e atributo com o dinheiro novo")
	end)
	PlayerData.setSession(pd, nil)
end)

-- o cliente: de volta ao celular, dirigindo
UIS.TouchEnabled = true
entrada(Enum.UserInputType.Touch)
hum.SeatPart = nil
rodar(0.2)
hum.SeatPart = seat
rodar(0.2)

parte("loja: dinheiro pelo atributo", function()
	local shop = pg.ShopUI
	local lbl = shop:FindFirstChild("Dinheiro", true)
	check(lbl ~= nil, "rótulo do dinheiro com nome")
	local menu = shop:FindFirstChild("Menu", true)
	FIRE(menu.Activated)
	local loja = shop:FindFirstChild("Loja")
	check(loja and loja.Visible, "loja aberta")
	local lista = loja:FindFirstChild("Lista", true)
	local antes = nil
	for _, c in ipairs(lista:GetChildren()) do
		if c.ClassName == "Frame" then
			antes = c
			break
		end
	end
	player:SetAttribute("Dinheiro", 31234)
	check(lbl.Text == "$ 31.234", "dinheiro novo no rótulo pelo atributo (" .. tostring(lbl.Text) .. ")")
	check(antes and antes.Parent == lista, "mudar só o dinheiro não refaz a loja")
	player:SetAttribute("Dinheiro", 31300)
	check(lbl.Text == "$ 31.300" and antes.Parent == lista, "de novo: só o rótulo")
	FIRE(dataSync.OnClientEvent, snap)
	check(antes.Parent == nil, "snapshot (outra mudança) refaz a loja aberta")
	FIRE(menu.Activated)
	check(loja.Visible == false, "loja fechada")
end)

parte("HUD a 10 Hz", function()
	check(type(C.passo) == "function" and type(C.HUD.INTERVALO) == "number" and near(C.HUD.INTERVALO, 0.1, 0.03), "Controles.passo e HUD.INTERVALO (~0,1 s)")
	local acc, n = 0, 0
	for _ = 1, 60 do
		local ok
		ok, acc = C.passo(acc, 1 / 60, C.HUD.INTERVALO)
		if ok then
			n = n + 1
		end
	end
	check(n >= 9 and n <= 10, "60 quadros de 1/60 s: 9 a 10 atualizações (" .. n .. ")")
	local ok2, a2 = C.passo(0, 1.0, C.HUD.INTERVALO)
	check(ok2 == true and a2 < C.HUD.INTERVALO, "engasgo de 1 s: uma atualização, sem rajada depois")
	local ok3 = C.passo(0, 0.01, C.HUD.INTERVALO)
	check(ok3 == false, "quadro curto: espera")
end)

parte("HUD a 10 Hz: cliente", function()
	-- o HUD de verdade: velocidade mudando todo quadro, o número muda no máximo ~10 vezes por segundo
	local vel = hud:FindFirstChild("Velocimetro")
	local numero = vel and (vel:FindFirstChild("Numero") or vel:FindFirstChildOfClass("TextLabel"))
	local mud = 0
	numero:GetPropertyChangedSignal("Text"):Connect(function()
		mud = mud + 1
	end)
	for i = 1, 30 do
		por(10 + i)
		FIRE(RunService.Heartbeat, DT)
	end
	check(mud >= 8 and mud <= 11, "1 s com a velocidade mudando todo quadro: o número muda ~10 vezes (" .. mud .. ")")
	rodar(0.2)
	check(numero.Text == "40", "o número chega na velocidade certa (" .. tostring(numero.Text) .. ")")
	-- CarSpeed: escrito só quando o valor arredondado muda
	local orig = player.SetAttribute
	local escritas = 0
	player.SetAttribute = function(self, k, v)
		if k == "CarSpeed" then
			escritas = escritas + 1
		end
		return orig(self, k, v)
	end
	por(40.2)
	rodar(1)
	check(escritas == 0, "velocidade parada em 40: CarSpeed não é reescrito (" .. escritas .. " escritas em 30 quadros)")
	por(55)
	rodar(DT)
	check(escritas == 1 and player:GetAttribute("CarSpeed") == 55, "mudou: uma escrita")
	player.SetAttribute = nil
	por(0)
	rodar(0.2)
	-- nenhuma closure de pcall nova a cada quadro (o assento recebe acelerador e direção pela mesma função)
	check(aparecendo(), "botões de toque na tela (o caminho que escreve no assento)")
	local pcallAntes = pcall
	local funcoes, n = {}, 0
	pcall = function(f, ...)
		local i = type(f) == "function" and debug.getinfo(f, "S")
		if i and i.source:find("DriveController") and not funcoes[f] then
			funcoes[f] = true
			n = n + 1
		end
		return pcallAntes(f, ...)
	end
	local ok, e = pcallAntes(rodar, 0.5) -- as funções fixas (de outros scripts) entram aqui
	local n0 = n
	local ok2, e2 = pcallAntes(rodar, 1)
	pcall = pcallAntes
	check(ok and ok2, "rodou: " .. tostring(e) .. tostring(e2))
	check(n - n0 == 0, "30 quadros dirigindo no toque: " .. (n - n0) .. " funções novas do DriveController no pcall (antes: uma closure por quadro)")
end)

parte("controle: X, Y e ↓ dirigindo", function()
	local nome = C.ACAO_CONTROLE or "CarroControle"
	check(C.ACAO_CONTROLE ~= nil, "Controles.ACAO_CONTROLE")
	entrada(Enum.UserInputType.Gamepad1)
	rodar(0.2)
	local acao = ACAO(CAS, nome)
	check(acao ~= nil, "dirigindo: X, Y e ↓ ligados")
	local t = teclasDe(acao)
	check(t[Enum.KeyCode.ButtonX] and t[Enum.KeyCode.ButtonY] and t[Enum.KeyCode.DPadDown], "X, Y e ↓ do controle")
	check(not t[Enum.KeyCode.ButtonA] and not t[Enum.KeyCode.ButtonB], "A (pulo do Roblox: sai) e B (DRIFT) ficam como estão")
	check(teclasDe(ACAO(CAS, "FreioDeMao"))[Enum.KeyCode.ButtonB], "B continua o DRIFT")
	for i = #disparos, 1, -1 do
		table.remove(disparos, i)
	end
	if acao then
		check(acao.fn(nome, Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.ButtonX }) == Enum.ContextActionResult.Sink and disparos[#disparos] == "Spawn", "X: CHAMAR (Spawn)")
		check(acao.fn(nome, Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.ButtonY }) == Enum.ContextActionResult.Sink and disparos[#disparos] == "Flip", "Y: VIRAR (Flip)")
		check(acao.fn(nome, Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.DPadDown }) == Enum.ContextActionResult.Sink and disparos[#disparos] == "Remove", "↓: GUARDAR (Remove)")
		acao.fn(nome, Enum.UserInputState.End, { KeyCode = Enum.KeyCode.ButtonX })
		check(#disparos == 3, "soltar o botão não chama de novo")
	end
	-- os botões do HUD chamam as mesmas funções
	FIRE(hudBotao("Chamar").Activated)
	FIRE(hudBotao("Virar").Activated)
	FIRE(hudBotao("Guardar").Activated)
	check(disparos[4] == "Spawn" and disparos[5] == "Flip" and disparos[6] == "Remove", "HUD: CHAMAR, VIRAR e GUARDAR iguais")
	hum.SeatPart = nil
	rodar(0.2)
	check(ACAO(CAS, nome) == nil, "saiu do carro: X, Y e ↓ desligados")
	check(ACAO(CAS, "FreioDeMao") == nil, "saiu do carro: B desligado")
	hum.SeatPart = seat
	rodar(0.2)
	check(ACAO(CAS, nome) ~= nil, "sentou de novo: ligados de novo")
end)

parte("dicas do controle", function()
	entrada(Enum.UserInputType.Gamepad1)
	rodar(0.2)
	local d = hud:FindFirstChild("DicasControle", true)
	check(d ~= nil and d.Visible == true, "controle dirigindo: dicas aparecem")
	local t = textosEm(d)
	for _, k in ipairs({ "A", "B", "X", "Y", "Sair", "Drift", "Chamar", "Virar", "Guardar" }) do
		check(t[k], "dica: " .. k)
	end
	check(not aparecendo(), "controle: sem os botões de toque")
	-- dentro da tela, sem encostar em nada
	local lista = caixas(36)
	local cx = caixaDe(lista, "DicasControle")
	check(cx and cx.x >= 0 and cx.x + cx.w <= W and cx.y >= 36 and cx.y + cx.h <= H, "dicas dentro da tela")
	local ruins = {}
	for _, o in ipairs(lista) do
		if cx and o.n ~= "DicasControle" and solido(o) then
			local dentro = o.x >= cx.x - 0.5 and o.y >= cx.y - 0.5 and o.x + o.w <= cx.x + cx.w + 0.5 and o.y + o.h <= cx.y + cx.h + 0.5
			local cruza = cx.x < o.x + o.w - 0.5 and o.x < cx.x + cx.w - 0.5 and cx.y < o.y + o.h - 0.5 and o.y < cx.y + cx.h - 0.5
			if cruza and not dentro then
				table.insert(ruins, o.n)
			end
		end
	end
	check(#ruins == 0, "dicas não encostam em nada: " .. table.concat(ruins, ", "))
	player:SetAttribute("CarSpeed", 87)
	rodar(0.15)
	quadro("otim_hud_controle", "Dirigindo com controle: dicas A Sair, B Drift, X Chamar, Y Virar, ↓ Guardar")
	entrada(Enum.UserInputType.Touch)
	rodar(0.2)
	check(d and d.Visible == false, "toque: dicas somem")
	entrada(Enum.UserInputType.Keyboard)
	rodar(0.2)
	check(d and d.Visible == false, "teclado: dicas somem")
	entrada(Enum.UserInputType.Gamepad1)
	rodar(0.2)
	check(d and d.Visible == true, "controle de novo: dicas de volta")
	hum.SeatPart = nil
	rodar(0.2)
	check(d and d.Visible == false, "a pé: sem dicas")
	hum.SeatPart = seat
	rodar(0.2)
end)

parte("loja no controle", function()
	entrada(Enum.UserInputType.Gamepad1)
	local shop = pg.ShopUI
	local loja = shop:FindFirstChild("Loja")
	FIRE(shop:FindFirstChild("Menu", true).Activated)
	local sel = GuiService.SelectedObject
	check(sel ~= nil and sel:IsDescendantOf(loja) and sel.Selectable == true, "abriu com o controle: primeiro botão selecionado (" .. tostring(sel) .. ")")
	local fechar = ACAO(CAS, "FecharLoja")
	check(fechar ~= nil and teclasDe(fechar)[Enum.KeyCode.ButtonB], "B fecha a loja (ligado com a loja aberta)")
	check(fechar and type(fechar.prio) == "number" and fechar.prio > Enum.ContextActionPriority.High.Value, "B da loja acima do B do DRIFT")
	FIRE(loja:FindFirstChild("Aba_paint", true).Activated)
	local cores, pequenas = 0, 0
	for _, b in ipairs(loja:GetDescendants()) do
		if b.ClassName == "TextButton" then
			check(b.Selectable == true or b.AutoButtonColor == false, "botão selecionável: " .. b.Name)
			if b.Name:find("^Cor_") then
				cores = cores + 1
			end
		end
		if b.ClassName == "UIGridLayout" then
			local cs = b.CellSize
			if cs.X.Offset < 44 or cs.Y.Offset < 44 then
				pequenas = pequenas + 1
			end
		end
	end
	check(cores >= 10 and cores % 10 == 0, "10 cores por peça da pintura (" .. cores .. ")")
	check(pequenas == 0, "amostras de cor com pelo menos 44x44 de toque")
	local sw = loja:FindFirstChild("Cor_body_3", true)
	GuiService.SelectedObject = sw
	FIRE(dataSync.OnClientEvent, snap)
	local novo = GuiService.SelectedObject
	check(sw and not sw:IsDescendantOf(loja) and novo and novo ~= sw and novo.Name == "Cor_body_3" and novo:IsDescendantOf(loja), "refez a loja: a seleção volta para o mesmo botão")
	if fechar then
		fechar.fn("FecharLoja", Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.ButtonB })
	end
	check(loja.Visible == false and ACAO(CAS, "FecharLoja") == nil, "B: loja fechada e B solto")
	check(GuiService.SelectedObject == nil, "fechou: nada selecionado")
	check(teclasDe(ACAO(CAS, "FreioDeMao"))[Enum.KeyCode.ButtonB], "B volta a ser o DRIFT")
	entrada(Enum.UserInputType.Touch)
	FIRE(shop:FindFirstChild("Menu", true).Activated)
	check(GuiService.SelectedObject == nil, "abriu no toque: sem seleção de controle")
	FIRE(shop:FindFirstChild("Menu", true).Activated)
	check(loja.Visible == false and ACAO(CAS, "FecharLoja") == nil, "fechou pelo MENU: B solto")
end)

parte("TV (ten-foot)", function()
	check(type(C.escalaTela) == "function" and C.escalaTela(false) == 1 and near(C.escalaTela(true), 1.35, 0.05), "Controles.escalaTela: 1 no celular, ~1,35 na TV")
	local function escalas(g)
		local n, ruins = 0, 0
		for _, c in ipairs(g:GetChildren()) do
			if c.ClassName == "Frame" or c.ClassName == "TextButton" or c.ClassName == "TextLabel" then
				local s = c:FindFirstChildOfClass("UIScale")
				if s and near(s.Scale, 1.35, 0.05) then
					n = n + 1
				else
					ruins = ruins + 1
				end
			end
		end
		return n, ruins
	end
	local n0 = escalas(pg.ShopUI)
	check(n0 == 0, "celular: sem escala de TV")
	local hud1, shop1 = pg.DriveHUD, pg.ShopUI
	hud1.Parent = nil
	shop1.Parent = nil
	rawget(GuiService, "_p").TenFoot = true
	RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/Shop.lua", Instance.new("LocalScript"))
	RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/DriveHUD.lua", Instance.new("LocalScript"))
	local hud2, shop2 = pg.DriveHUD, pg.ShopUI
	local nh, rh = escalas(hud2)
	local ns, rs_ = escalas(shop2)
	check(nh >= 3 and rh == 0, "TV: HUD com UIScale 1,35 (" .. nh .. " ok, " .. rh .. " sem)")
	check(ns >= 3 and rs_ == 0, "TV: loja com UIScale 1,35 (" .. ns .. " ok, " .. rs_ .. " sem)")
	check(hud2.ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets and shop2.ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets, "TV: continua dentro da área segura")
	entrada(Enum.UserInputType.Gamepad1)
	hum.SeatPart = nil
	rodar(0.2)
	hum.SeatPart = seat
	player:SetAttribute("CarSpeed", 87)
	rodar(0.3)
	check(hud2:FindFirstChild("DicasControle", true) and hud2:FindFirstChild("DicasControle", true).Visible, "TV: dicas do controle")
	local TW, TH = 1920, 1080
	local lista = CAIXAS_TELA(pg, TW, TH, 36)
	local fora = {}
	for _, b in ipairs(lista) do
		if solido(b) and (b.x < -0.5 or b.y < -0.5 or b.x + b.w > TW + 0.5 or b.y + b.h > TH + 0.5) then
			table.insert(fora, b.n)
		end
	end
	check(#fora == 0, "TV: tudo dentro da tela " .. table.concat(fora, ", "))
	local dc, vc = caixaDe(lista, "DicasControle"), caixaDe(lista, "Velocimetro")
	check(dc and vc and dc.y + dc.h <= vc.y + 0.5, "TV: dicas acima do velocímetro, sem encostar")
	quadroTam("otim_hud_tv", "TV (ten-foot, 1920x1080): HUD com UIScale 1,35 e dicas do controle", TW, TH)
	FIRE(shop2:FindFirstChild("Menu", true).Activated)
	check(GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(shop2), "TV: loja abre com seleção do controle")
	-- o dump não aplica UISizeConstraint: o tamanho que o Roblox calcula (0,94 x 0,86 da tela, no máximo 720 x 520)
	-- é posto em pontos só para o desenho, e volta depois
	local lojaTV = shop2:FindFirstChild("Loja")
	local tamanho = lojaTV.Size
	lojaTV.Size = UDim2.fromOffset(math.min(0.94 * TW, 720), math.min(0.86 * (TH - 36), 520))
	quadroTam("otim_loja_tv", "TV (ten-foot, 1920x1080): loja com UIScale 1,35, primeiro botão selecionado", TW, TH)
	lojaTV.Size = tamanho
	local f = ACAO(CAS, "FecharLoja")
	if f then
		f.fn("FecharLoja", Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.ButtonB })
	end
	rawget(GuiService, "_p").TenFoot = false
	hud2.Parent = nil
	shop2.Parent = nil
	hud1.Parent = pg
	shop1.Parent = pg
	entrada(Enum.UserInputType.Touch)
end)

-- =====================================================================================
-- botão ENTRAR / SAIR (Story: BOTAO-ENTRAR)
-- =====================================================================================
parte("botão ENTRAR/SAIR", function()
	local En = C.ENTRAR or {}
	check(type(En.DISTANCIA) == "number" and type(En.LARGURA) == "number" and type(En.ALTURA) == "number", "Controles.ENTRAR com distância e tamanho")
	check((En.LARGURA or 0) >= 44 and (En.ALTURA or 0) >= 44, "ENTRAR/SAIR com pelo menos 44 pontos")
	entrada(Enum.UserInputType.Touch)
	UIS.TouchEnabled = true
	hum.SeatPart = nil
	hum.Health = 100
	rodar(0.2)
	local root = char:FindFirstChild("HumanoidRootPart") or Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Parent = char
	local function em(p)
		root.CFrame = CFrame.new(p)
		rodar(0.15)
	end
	local btn = hudBotao("EntrarSair")
	check(btn ~= nil, "DriveHUD tem o botão EntrarSair")
	btn = btn or Instance.new("TextButton")
	-- perto do próprio carro (8 studs): ENTRAR
	em(seat.Position + Vector3.new(8, 0, 0))
	check(btn.Visible == true and btn.Text == "ENTRAR", "a pé, a 8 studs do próprio carro: ENTRAR")
	local acao = ACAO(CAS, En.ACAO or "EntrarCarro")
	local t = teclasDe(acao)
	check(t[Enum.KeyCode.E] and t[Enum.KeyCode.ButtonX], "perto do carro: E e X entram")
	-- tocar: pede ao servidor
	disparos = {}
	FIRE(btn.Activated)
	check(disparos[#disparos] == "Enter", "tocar ENTRAR manda 'Enter' pelo CarAction")
	if acao then
		disparos = {}
		local r = acao.fn(En.ACAO, Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.ButtonX })
		check(disparos[1] == "Enter" and r == Enum.ContextActionResult.Sink, "X do controle: 'Enter'")
		disparos = {}
		FIRE(game:GetService("ProximityPromptService").PromptShown, Instance.new("ProximityPrompt"))
		r = acao.fn(En.ACAO, Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.E })
		check(#disparos == 0 and r == Enum.ContextActionResult.Pass, "com um botão da Vitrine na tela, E/X ficam com ele")
		FIRE(game:GetService("ProximityPromptService").PromptHidden, Instance.new("ProximityPrompt"))
	end
	-- dica do controle no botão (como as dicas do HUD)
	entrada(Enum.UserInputType.Gamepad1)
	rodar(0.15)
	local dica = btn:FindFirstChild("Dica", true)
	check(dica and dica.Visible == true and textosEm(btn)["X"], "controle: dica X no ENTRAR")
	entrada(Enum.UserInputType.Touch)
	rodar(0.15)
	check(dica == nil or dica.Visible == false, "toque: sem a dica")
	-- grande, dentro da tela e sem encostar em nada a pé (800x360)
	local lista = caixas(36)
	local cx = caixaDe(lista, "EntrarSair")
	check(cx and cx.w >= 44 and cx.h >= 44 and cx.x >= 0 and cx.x + cx.w <= W and cx.y + cx.h <= H, "a pé: ENTRAR grande e dentro da tela")
	local ruins = {}
	for _, o in ipairs(lista) do
		if cx and o.n ~= "EntrarSair" and solido(o) then
			local dentro = o.x >= cx.x - 0.5 and o.y >= cx.y - 0.5 and o.x + o.w <= cx.x + cx.w + 0.5 and o.y + o.h <= cx.y + cx.h + 0.5
			local cruza = cx.x < o.x + o.w - 0.5 and o.x < cx.x + cx.w - 0.5 and cx.y < o.y + o.h - 0.5 and o.y < cx.y + cx.h - 0.5
			if cruza and not dentro then
				table.insert(ruins, o.n)
			end
		end
	end
	check(#ruins == 0, "a pé: ENTRAR não encosta em nada " .. table.concat(ruins, ", "))
	-- nem nos pedais, na fileira de cima e no velocímetro (contas, 800x360 e 667x375, topo 0..58)
	if C.botaoEntrar then
		for _, tela in ipairs({ { 800, 360 }, { 667, 375 } }) do
			for _, topo in ipairs({ 0, 36, 58 }) do
				local w, h = tela[1], tela[2] - topo
				local ex, ey, ew, eh = C.retangulo(C.botaoEntrar(), w, h)
				local outros = {}
				for _, b in ipairs(C.botoes()) do
					local x, y, bw, bh = C.retangulo(b, w, h)
					table.insert(outros, { b.nome, x, y, bw, bh })
				end
				local Hd = C.HUD
				local n = 3
				local rw = n * Hd.LARGURA + (n - 1) * Hd.ESPACO
				table.insert(outros, { "fileira", w - Hd.MARGEM - rw, Hd.TOPO, rw, Hd.ALTURA })
				table.insert(outros, { "velocimetro", w / 2 - 75, h - 16 - 70, 150, 70 })
				for _, o in ipairs(outros) do
					local cruza = ex < o[2] + o[4] and o[2] < ex + ew and ey < o[3] + o[5] and o[3] < ey + eh
					check(not cruza, tela[1] .. "x" .. tela[2] .. " topo " .. topo .. ": ENTRAR/SAIR longe de " .. o[1])
				end
			end
		end
	end
	quadro("entrar_a_pe", "A pé, perto do próprio carro: ENTRAR grande à esquerda do lugar do DRIFT")
	-- longe (60 studs): nada
	em(seat.Position + Vector3.new(60, 0, 30))
	check(btn.Visible == false, "a pé, longe do carro: sem botão")
	check(ACAO(CAS, En.ACAO or "EntrarCarro") == nil, "longe: E e X livres")
	-- perto do carro de outro jogador (e longe do meu): nada
	local sOutro
	for _, m in ipairs(carros:GetChildren()) do
		if m:GetAttribute("OwnerUserId") == 2 then
			sOutro = m:FindFirstChild("DriveSeat")
		end
	end
	if not sOutro then
		local m2
		m2, sOutro = CarBuilder.build(def, CFrame.new(40, geo.radius + 0.3, 0), nil, nil)
		m2:SetAttribute("OwnerUserId", 2)
		sOutro:SetAttribute("OwnerUserId", 2)
		m2.Parent = carros
	end
	em(sOutro.Position + Vector3.new(0, 0, 4))
	check((root.Position - seat.Position).Magnitude > En.DISTANCIA and btn.Visible == false, "perto do carro dos outros: sem botão")
	-- banco ocupado: nada
	em(seat.Position + Vector3.new(6, 0, 0))
	local outroHum = Instance.new("Humanoid")
	rawget(seat, "_p").Occupant = outroHum
	rodar(0.15)
	check(btn.Visible == false, "banco do meu carro ocupado: sem ENTRAR")
	rawget(seat, "_p").Occupant = nil

	-- o servidor (ServerStorage/Modules/EntrarCarro)
	local okM, EC = pcall(function()
		return require(mods:FindFirstChild("EntrarCarro") or MODULE(mods, "EntrarCarro", L .. "ServerStorage/Modules/EntrarCarro.lua"))
	end)
	check(okM and type(EC) == "table" and type(EC.entrar) == "function", "módulo EntrarCarro no servidor: " .. tostring(okM and "" or EC))
	if okM and type(EC) == "table" then
		local pS = Instance.new("Player")
		pS.UserId = 1
		local cS = Instance.new("Model")
		local hS = Instance.new("Humanoid")
		hS.Health = 100
		hS.Parent = cS
		local rS = Instance.new("Part")
		rS.Name = "HumanoidRootPart"
		rS.Parent = cS
		pS.Character = cS
		local function pede(carroP, pos)
			rS.CFrame = CFrame.new(pos)
			hS.SeatPart = nil
			return EC.entrar(pS, carroP)
		end
		local ok, porque = pede(sOutro.Parent, sOutro.Position + Vector3.new(4, 0, 0))
		check(ok == false and hS.SeatPart == nil, "servidor: recusa o carro dos outros (" .. tostring(porque) .. ")")
		ok, porque = pede(carro, seat.Position + Vector3.new(En.DISTANCIA + En.FOLGA_SERVIDOR + 1, 0, 0))
		check(ok == false and hS.SeatPart == nil, "servidor: recusa longe demais (" .. tostring(porque) .. ")")
		rawget(seat, "_p").Occupant = outroHum
		ok, porque = pede(carro, seat.Position + Vector3.new(5, 0, 0))
		check(ok == false and hS.SeatPart == nil, "servidor: recusa banco ocupado (" .. tostring(porque) .. ")")
		rawget(seat, "_p").Occupant = nil
		hS.Health = 0
		ok = pede(carro, seat.Position + Vector3.new(5, 0, 0))
		check(ok == false, "servidor: recusa personagem morto")
		hS.Health = 100
		ok = EC.entrar(pS, nil)
		check(ok == false, "servidor: sem carro na rua, nada")
		ok, porque = pede(carro, seat.Position + Vector3.new(En.DISTANCIA, 0, 0))
		check(ok == true and hS.SeatPart == seat and seat.Occupant == hS, "servidor: perto do próprio carro livre, senta no VehicleSeat (" .. tostring(porque) .. ")")
		ok = EC.entrar(pS, carro)
		check(ok == false, "servidor: já sentado, nada")
		rawget(seat, "_p").Occupant = nil
		hS.SeatPart = nil
	end
	-- o limite de pedidos do CarAction (throttled) antes do "Enter": conferido no lugar (tests/test_lugar.py)

	-- sentado no meu carro: SAIR (a mesma do SAIR de antes: pula)
	hum.SeatPart = seat
	rodar(0.2)
	check(btn.Visible == true and btn.Text == "SAIR", "sentado no próprio carro: SAIR")
	check(ACAO(CAS, En.ACAO or "EntrarCarro") == nil, "dirigindo: E e X não entram (X chama o carro)")
	hum.Jump = false
	FIRE(btn.Activated)
	check(hum.Jump == true, "SAIR grande: pula do carro como o SAIR de antes")
	confereTela("ENTRAR/SAIR 800x360", 36)
	player:SetAttribute("CarSpeed", 64)
	rodar(0.15)
	medir()
	quadro("entrar_dirigindo", "Dirigindo: SAIR grande à esquerda do DRIFT, longe dos pedais, da fileira e do velocímetro")
	-- controle dirigindo: a faixa de dicas diz "A Sair"; o botão sai da frente dela
	entrada(Enum.UserInputType.Gamepad1)
	rodar(0.2)
	check(btn.Visible == false, "dirigindo com controle: a faixa de dicas (A Sair) no lugar do botão")
	entrada(Enum.UserInputType.Touch)
	hum.SeatPart = nil
	rodar(0.2)
	-- carro de blocos (CarBuilder sem o modelo): o VehicleSeat é o PrimaryPart e se chama "Chassis" (BUGS-AUDITORIA)
	local nomeBanco = seat.Name
	check(carro.PrimaryPart == seat, "o banco é o PrimaryPart do carro")
	seat.Name = "Chassis"
	em(seat.Position + Vector3.new(8, 0, 0))
	check(btn.Visible == true and btn.Text == "ENTRAR", "carro de blocos (banco Chassis): ENTRAR aparece")
	seat.Name = nomeBanco
	em(seat.Position + Vector3.new(60, 0, 30))
end)

-- =====================================================================================
-- MENU antes dos dados chegarem (BUGS-AUDITORIA): a loja não quebra, diz "Carregando..." e o B fecha
-- =====================================================================================
parte("loja sem dados", function()
	local shop1 = pg.ShopUI
	shop1.Parent = nil
	local pedir, chamadas = getData.InvokeServer, 0
	getData.InvokeServer = function()
		chamadas = chamadas + 1
		if chamadas == 1 then error("rede caiu") end
		return nil
	end
	local okS, eS = pcall(RUNSCRIPT, L .. "StarterPlayer/StarterPlayerScripts/Shop.lua", Instance.new("LocalScript"))
	check(okS, "GetData com erro não derruba a loja: " .. tostring(eS))
	check(chamadas >= 2, "pede os dados de novo depois do erro (" .. chamadas .. " pedidos)")
	local shop2 = pg:FindFirstChild("ShopUI")
	local okA, eA = pcall(FIRE, shop2:FindFirstChild("Menu", true).Activated)
	check(okA, "MENU antes dos dados não quebra: " .. tostring(eA))
	local carregando = false
	for _, d in ipairs(shop2:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == "Carregando..." then carregando = true end
	end
	check(carregando, "MENU antes dos dados: Carregando...")
	check(ACAO(CAS, "FecharLoja") ~= nil, "MENU antes dos dados: o B do controle fecha")
	-- os dados chegam com a loja aberta: mostra
	local okD, eD = pcall(FIRE, dataSync.OnClientEvent, snap)
	check(okD, "dados chegam com a loja aberta: " .. tostring(eD))
	local f = ACAO(CAS, "FecharLoja")
	if f then f.fn("FecharLoja", Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.ButtonB }) end
	getData.InvokeServer = pedir
	shop2.Parent = nil
	shop1.Parent = pg
end)

parte("BUG-DIRECAO-2: sem direção sozinha, pedal não troca, toque preso solta", function()
	UIS.TouchEnabled = true
	entrada(Enum.UserInputType.Touch)
	hum.SeatPart = nil
	rodar(DT)
	hum.SeatPart = seat
	rodar(0.1)
	medir()
	check(aparecendo(), "no carro, celular: botões na tela")
	local function retos()
		return servos[1].TargetAngle == 0 and servos[2].TargetAngle == 0
	end
	-- nenhuma seta apertada: rodas retas em qualquer velocidade, mesmo escorregando de lado
	for _, v in ipairs({ 0, 10, C.DRIFT.VEL_MIN - 1, C.DRIFT.VEL_MIN + 5, 60, TOP }) do
		for _, lado in ipairs({ 0, 8, -8 }) do
			por(v, lado)
			seat.SteerFloat = 0.7 -- o joystick do Roblox escondido não manda nada
			rodar(0.2)
			check(retos(), "sem seta: rodas retas a " .. v .. " studs/s, lateral " .. lado .. " (" .. servos[1].TargetAngle .. ")")
		end
	end
	seat.SteerFloat = 0
	-- DRIFT solta depois de largar: aderência de volta, sem contra-esterço
	por(60, 6)
	local x = aperta("Drift")
	rodar(0.3)
	solta(x)
	rodar(C.DRIFT.RECUPERA + 0.1)
	check(near(atrito(rodasTras[1]), 2.2, 1e-6) and seat:GetAttribute(C.ATRIBUTO_DRIFT) == 0 and retos(), "soltou o DRIFT: traseira volta e as rodas ficam retas")
	-- pedal não troca: polegar no ACELERAR escorregando para o FREIO
	por(0)
	local a = aperta("Acelerar")
	rodar(DT)
	local fx, fy = centro("Freio")
	move(a, fx, fy)
	rodar(DT)
	check(apertados().Freio == nil, "ACELERAR escorregou para o FREIO: o FREIO não aperta")
	check(apertados().Acelerar == nil, "ACELERAR escorregou para longe da folga: solta")
	solta(a)
	local d = aperta("Drift")
	rodar(DT)
	local ax, ay = centro("Acelerar")
	move(d, ax, ay)
	rodar(DT)
	check(apertados().Acelerar == nil, "DRIFT escorregou para o ACELERAR: não acelera sozinho")
	solta(d)
	local e = aperta("Esquerda")
	rodar(DT)
	local dx, dy = centro("Direita")
	move(e, dx, dy)
	rodar(DT)
	check(apertados().Direita == true, "as setas ainda rolam de ◀ para ▶")
	solta(e)
	rodar(DT)
	-- toque preso: o fim do toque se perdeu (o objeto não diz mais Begin/Change e não chega evento)
	local T = C.TOQUE and C.TOQUE.PRESO or 1.5
	local s = aperta("Direita")
	rodar(DT)
	s.UserInputState = Enum.UserInputState.None
	rodar(T * 0.5)
	check(apertados().Direita == true, "toque sem notícias há pouco tempo: ainda segura")
	rodar(T * 0.5 + 0.2)
	check(apertados().Direita == nil, "toque perdido: solta sozinho depois de " .. T .. " s")
	rodar(0.5)
	check(retos(), "toque perdido: a direção volta ao centro")
	-- dedo parado em cima do botão (sem eventos): continua apertado
	local r1 = aperta("Acelerar")
	local r2 = aperta("Esquerda")
	r2.UserInputState = Enum.UserInputState.Change
	rodar(T * 3)
	check(apertados().Acelerar == true and apertados().Esquerda == true, "dedo parado no botão: não solta")
	-- perdeu o foco: solta toques e o freio de mão do teclado
	por(60)
	local acao = ACAO(CAS, "FreioDeMao")
	local esp = { KeyCode = Enum.KeyCode.Space, UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }
	if acao then
		acao.fn("FreioDeMao", Enum.UserInputState.Begin, esp)
	end
	check(next(S().drift or {}) ~= nil, "Espaço em velocidade segura o freio de mão")
	FIRE(UIS.WindowFocusReleased)
	rodar(DT)
	check(next(apertados()) == nil and next(S().drift or {}) == nil, "perdeu o foco: solta botões e o freio de mão")
	r1.UserInputState = Enum.UserInputState.End
	r2.UserInputState = Enum.UserInputState.End
	-- abriu o menu do Roblox: solta tudo
	local m = aperta("Acelerar")
	rodar(DT)
	FIRE(GuiService.MenuOpened)
	rodar(DT)
	check(next(apertados()) == nil, "menu do Roblox aberto: solta tudo")
	m.UserInputState = Enum.UserInputState.End
	-- saiu do banco: solta tudo
	local q = aperta("Acelerar")
	rodar(DT)
	hum.SeatPart = nil
	rodar(DT)
	check(next(apertados()) == nil, "saiu do carro: nada apertado")
	q.UserInputState = Enum.UserInputState.End
end)

parte("BUG-DIRECAO-3: atrito de fábrica sem DRIFT, servos e motores iguais, diagnóstico só do dono", function()
	UIS.TouchEnabled = true
	entrada(Enum.UserInputType.Touch)
	hum.SeatPart = nil
	rodar(DT)
	local fab = seat:GetAttribute("AtritoRoda")
	check(fab == 2.2, "CarBuilder grava o atrito de fábrica no assento (" .. tostring(fab) .. ")")
	-- sobrou atrito baixo na traseira deste cliente: sem DRIFT tem de voltar ao de fábrica e ficar nele
	for _, r in ipairs(rodasTras) do
		r.CustomPhysicalProperties = PhysicalProperties.new(0.5, fab * C.DRIFT.ADERENCIA_TRASEIRA, 0, 100, 0)
	end
	hum.SeatPart = seat
	por(40)
	local sempre = true
	for _ = 1, 12 do
		rodar(DT)
		if not (near(atrito(rodasTras[1]), fab, 1e-6) and near(atrito(rodasTras[2]), fab, 1e-6)) then
			sempre = false
		end
	end
	check(sempre, "sem DRIFT: traseira no atrito de fábrica em todo quadro (" .. tostring(atrito(rodasTras[1])) .. ")")
	check(#servos == 2 and servos[1].ServoMaxTorque == servos[2].ServoMaxTorque and servos[1].AngularSpeed == servos[2].AngularSpeed
		and servos[1].ServoMaxTorque >= 1e4 and servos[1].ServoMaxTorque < 1e7 and servos[1].ActuatorType == servos[2].ActuatorType, "servos iguais nas duas rodas da frente, firmes e na escala do carro (BUG-DIRECAO-4)")
	check(servos[1].TargetAngle == 0 and servos[2].TargetAngle == 0 and motoresEm(motores[1].AngularVelocity), "steer 0: rodas retas e motores iguais")
	-- diagnóstico
	local dg = K.diag
	check(dg ~= nil and dg.Parent == K.gui, "diagnóstico na tela dos controles (área segura)")
	game.CreatorId = 2
	rodar(0.3)
	check(dg.Visible == false, "não-dono dirigindo: sem diagnóstico")
	game.CreatorId = 1
	rodar(0.3)
	check(dg.Visible == true and dg.Text:find("steer", 1, true) and dg.Text:find("atrito RL 2.20 RR 2.20", 1, true)
		and dg.Text:find("servo atual", 1, true) and dg.Text:find("guinada", 1, true), "dono dirigindo: diagnóstico (" .. tostring(dg.Text) .. ")")
	local a = aperta("Direita")
	rodar(0.3)
	check(dg.Text:find("toques Direita", 1, true) ~= nil, "diagnóstico mostra o botão segurado")
	solta(a)
	C.DIAG.ATIVO = false
	rodar(0.3)
	check(dg.Visible == false, "DIAG.ATIVO = false: some")
	C.DIAG.ATIVO = true
	hum.SeatPart = nil
	rodar(DT)
	check(dg.Visible == false, "a pé: sem diagnóstico")
	game.CreatorId = nil
	check(C.ehDono(5, 9, true, 5) and not C.ehDono(5, 5, true, 7) and not C.ehDono(0, 0, false, nil), "dono do grupo / do jogo")
end)

print(string.format("controles: %d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FAILED")
