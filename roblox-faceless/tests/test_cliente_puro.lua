-- FACELESS-SISTEMAS: regras puras do cliente (HUD, câmera, luzes, poses).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local Toque = require(SHARED.Toque)
local Cam = require(SHARED.Camera)
local LuzRegra = require(SHARED.LuzRegra)
local C = Config.CAMERA

-- HUD: nada se encosta e tudo cabe, em celulares pequenos, médios, com recorte, tablets e PC --------------------------------
local TELAS = { { 568, 320 }, { 640, 360 }, { 667, 375 }, { 712, 360 }, { 800, 360 }, { 844, 390 }, { 915, 412 }, { 1024, 768 }, { 1180, 820 }, { 1366, 1024 } }
local PECAS = { "etiqueta", "menu", "equipe", "usar", "correr", "agachar", "lanterna", "bateria", "pulo", "sinais", "megafone", "microfone" }
local N = #PECAS
--- frases do megafone: cabem, não se encostam, e só a lista de colegas (que sai da tela) fica embaixo delas
local function frases(r, W, H, nome, usarPorCima)
	check(#r.frases == #Config.MEGAFONE.FRASES, nome .. ": um botão para cada frase")
	for i, f in ipairs(r.frases) do
		check(f.x >= 0 and f.y >= 0 and f.x + f.w <= W and f.w >= 46 and f.h >= 28, nome .. ": frase " .. i .. " dentro da tela e do tamanho de um dedo (" .. math.floor(f.w) .. "x" .. math.floor(f.h) .. ")")
		for _, a in ipairs({ "etiqueta", "mostrador", "menu", "microfone", "megafone", "susto", "correr", "agachar", "lanterna", "bateria", "sinais", "legenda" }) do check(not r[a] or not Toque.encosta(f, r[a], 2), nome .. ": frase " .. i .. " não encosta em " .. a) end
		check(f.sob == Toque.encosta(f, r.usar, 2) and (not f.sob or (usarPorCima and i > 3)), nome .. ": frase " .. i .. " longe do botão de usar, ou avisada de que ele passa por cima")
		for j = i + 1, #r.frases do check(not Toque.encosta(f, r.frases[j], 2), nome .. ": frase " .. i .. " e " .. j) end
	end
end
for _, t in ipairs(TELAS) do for _, admin in ipairs({ false, true }) do
	local W, H = t[1], t[2] - 58
	local r = Toque.montar(W, H, true, admin)
	local nome = t[1] .. "x" .. t[2] .. (admin and " (admin)" or "")
	PECAS[N + 1] = admin and "susto" or nil
	check((r.susto ~= nil) == admin, nome .. ": o botão de susto só existe para admins")
	for i, a in ipairs(PECAS) do
		local p = r[a]
		check(p.x >= 0 and p.y >= 0 and p.x + p.w <= W + 0.01 and p.y + p.h <= H + 0.01 and p.w > 0 and p.h > 0, nome .. ": " .. a .. " dentro da tela")
		for j = i + 1, #PECAS do check(not Toque.encosta(p, r[PECAS[j]], 3), nome .. ": " .. a .. " não encosta em " .. PECAS[j]) end
	end
	frases(r, W, H, nome, t[2] <= 320)
	for _, b in ipairs({ "correr", "agachar", "lanterna", "bateria", "usar", "megafone" }) do
		check(r[b].h >= 44 and r[b].w >= 48 and not Toque.encosta(r[b], r.analogico), nome .. ": " .. b .. " é grande e longe do analógico")
	end
	check(r.sinais.w >= 90 and r.legenda.w >= 220 and not Toque.encosta(r.legenda, r.sinais) and not Toque.encosta(r.legenda, r.usar, 3) and not Toque.encosta(r.legenda, r.lanterna, 3), nome .. ": legenda legível e livre")
	check(not Toque.encosta(r.avisos, r.usar, 3) and not Toque.encosta(r.avisos, r.etiqueta), nome .. ": avisos livres")
	-- objetivo de quatro linhas (os três fusíveis): a etiqueta cresce, os avisos descem e nada se encosta; de volta a uma linha, tudo como antes
	local h, y = r.etiqueta.h, r.avisos.y
	Toque.linhas(r, 4)
	local pilha = { x = r.avisos.x, y = r.avisos.y, w = r.avisos.w, h = 3 * r.avisos.h + 10 * r.k }
	check(r.etiqueta.h - 19 * r.k >= 4 * 15 * r.k and not Toque.encosta(r.avisos, r.etiqueta) and not Toque.encosta(pilha, r.legenda) and not Toque.encosta(r.etiqueta, r.usar, 3) and not Toque.encosta(pilha, r.usar, 3), nome .. ": etiqueta de quatro linhas cabe")
	Toque.linhas(r, 1)
	check(near(r.etiqueta.h, h) and near(r.avisos.y, y), nome .. ": a etiqueta volta à altura normal")
end end
-- a coluna da etiqueta com o radar (partida, de quem comprou) ou a placa da loja (saguão): nada encosta neles, com uma, duas ou quatro linhas de objetivo
local TODAS = {}
for _, t in ipairs(TELAS) do table.insert(TODAS, { t[1], t[2], true }) end
for _, t in ipairs({ { 1280, 720 }, { 1920, 1080 }, { 1366, 768 } }) do table.insert(TODAS, { t[1], t[2], false }) end
for _, t in ipairs(TODAS) do for _, extra in ipairs({ "radar", "loja" }) do for _, linhas in ipairs({ 1, 2, 4 }) do
	local W, H = t[1], t[2] - 58
	local r = Toque.montar(W, H, t[3], true, extra)
	local nome = t[1] .. "x" .. t[2] .. " com " .. extra .. ", " .. linhas .. " linha(s)"
	Toque.linhas(r, linhas)
	local p = r[extra]
	check(p and r.radar == (extra == "radar" and p or nil) and r.loja == (extra == "loja" and p or nil), nome .. ": só o que foi pedido")
	check(p.x >= 0 and p.y >= 0 and p.x + p.w <= W and p.y + p.h <= H and p.h >= (extra == "loja" and 34 or 56), nome .. ": dentro da tela e legível")
	for _, a in ipairs({ "etiqueta", "avisos", "mostrador", "menu", "equipe", "microfone", "megafone", "susto", "usar", "correr", "agachar", "lanterna", "bateria", "pulo", "sinais", "legenda" }) do
		check(not r[a] or not Toque.encosta(p, r[a], 2), nome .. ": longe de " .. a)
	end
	for i, f in ipairs(r.frases) do check(not Toque.encosta(p, f, 2), nome .. ": longe da frase " .. i) end
	local pilha = { x = r.avisos.x, y = r.avisos.y, w = r.avisos.w, h = 2 * r.avisos.h + 5 * r.k }
	check(r.avisos.w >= 118 and not Toque.encosta(pilha, r.etiqueta) and not Toque.encosta(pilha, r.legenda) and not Toque.encosta(pilha, r.usar, 3), nome .. ": dois avisos cabem (" .. math.floor(r.avisos.w) .. " px de largura)")
	-- embaixo da placa da loja (o radar não recebe toque) o polegar anda: ela fica fora do analógico
	if extra == "loja" and r.analogico and linhas <= 2 then check(not Toque.encosta(p, r.analogico), nome .. ": fora do analógico") end
end end end
for _, t in ipairs({ { 1280, 720 }, { 1920, 1080 }, { 1366, 768 } }) do for _, admin in ipairs({ false, true }) do
	local r = Toque.montar(t[1], t[2] - 58, false, admin)
	frases(r, t[1], t[2] - 58, t[1] .. (admin and " PC (admin)" or " PC"))
	check(not Toque.encosta(r.megafone, r.microfone, 3) and not Toque.encosta(r.megafone, r.equipe, 3) and not Toque.encosta(r.microfone, r.menu, 3) and (not admin or not Toque.encosta(r.microfone, r.susto, 3)), t[1] .. ": fila do alto sem se encostar")
	check(r.correr == nil and not Toque.encosta(r.usar, r.legenda, 4) and not Toque.encosta(r.legenda, r.sinais) and r.usar.y > (t[2] - 58) / 2 + 20, t[1] .. ": PC sem botões de toque e com o centro livre")
end end

-- câmera: quem manda e efeitos que nunca acumulam -------------------------------------------------------------------------
check(Cam.decidir({ cena = true, estado = "vivo" }) == "cena" and Cam.decidir({ estado = "vivo", escondido = true }) == "esconderijo" and Cam.decidir({ estado = "caido" }) == "caido"
	and Cam.decidir({ estado = "morto", escondido = true }) == "espectador" and Cam.decidir({ modo = "LOBBY", estado = "vivo" }) == "livre" and Cam.decidir({ estado = "vivo" }) == "primeira", "câmera certa para cada estado")
local ctl, base = Cam.novoControle(), CFrame.new(3, 5, 7) * CFrame.Angles(0.2, 1.1, 0)
local cf = base
local desvio = 0
for i = 1, 600 do -- 10 s andando, correndo e com tremor: a câmera do Roblox fica parada; a base não pode sair do lugar
	cf = Cam.limpar(ctl, cf, true)
	desvio = math.max(desvio, (cf.Position - base.Position).Magnitude)
	local e = Cam.efeitos({ qual = "primeira", t = i / 60, agora = i / 60, fase = i * 0.2, peso = 1, correndo = i > 300, tens = 1, dist = 12, nivel = "normal", tremores = { { 0.5, 2, 5 } }, tranco = 4 }, C)
	cf = Cam.compor(ctl, cf, e)
	check(math.abs(e.pitch) < 0.12 and math.abs(e.yaw) < 0.06 and math.abs(e.roll) < 0.03 and e.pos.Magnitude < 0.15 and e.fov > 55 and e.fov < 80, "efeito limitado no quadro " .. i)
end
check(desvio < 1e-3, "600 quadros sem deriva: " .. desvio)
local quieta = Cam.efeitos({ qual = "primeira", t = 3, fase = 5, peso = 1, correndo = true, nivel = "desligado", dist = 5, tremores = { { 1, 2.9, 1 } } }, C)
check(quieta.pos.Magnitude == 0 and quieta.pitch == 0 and quieta.roll == 0, "balanço desligado: câmera parada")
check(Cam.efeitos({ qual = "espectador", t = 1, tremores = { { 1, 0.9, 1 } } }, C).pitch == 0, "quem assiste não sente tremor")
local e1, y, p = Cam.esconderijo("armario", Vector3.new(0, 5, 0), Vector3.new(0, 0, -1), 3, -3, C)
check(near(y, math.rad(C.ESCONDERIJO.armario.YAW), 1e-6) and near(p, -math.rad(C.ESCONDERIJO.armario.PITCH), 1e-6) and e1.LookVector.Z < -0.7, "dentro do armário o olhar tem limite e aponta para fora")
check(Cam.vinheta(5, "CHASE", C) <= C.VINHETA.MAX and Cam.vinheta(200, nil, C) == 0, "vinheta entre 0 e o máximo")

-- luzes: energia, sala visível, quantas acesas e quantas com sombra ------------------------------------------------------
local en = { terreo = true, andar = false }
local sala = function(s) return ({ saguao = "terreo", corredor_a = "andar" })[s] end
check(LuzRegra.acesa({ circuito = "terreo" }, en, 0, sala) and not LuzRegra.acesa({ circuito = "andar" }, en, 0, sala) and LuzRegra.acesa({ circuito = "sempre" }, en, 0, sala), "circuito manda")
check(LuzRegra.acesa({ circuito = "emergencia", sala = "corredor_a" }, en, 0, sala) and not LuzRegra.acesa({ circuito = "emergencia", sala = "saguao" }, en, 0, sala), "emergência só onde falta energia")
check(not LuzRegra.acesa({ circuito = "terreo", ate = 10 }, en, 9, sala) and LuzRegra.acesa({ circuito = "terreo", ate = 10 }, en, 10.1, sala), "apagada até a hora marcada")
check(LuzRegra.acesa({ circuito = "carro", alarme = true }, en, 0, sala) and not LuzRegra.acesa({ circuito = "carro" }, en, 0, sala), "farol só com alarme")
local l = {}
for i = 1, 40 do l[i] = { pos = Vector3.new(i * 5, 0, 0), alcance = 20, sombra = i % 2 == 0, visivel = i ~= 3 } end
for _, q in pairs(Config.QUALIDADE) do
	local r = LuzRegra.escolher(l, Vector3.new(), q)
	local n, s, longe = 0, 0, 0
	for i, t in pairs(r) do
		n = n + 1
		if t == "sombra" then s = s + 1 end
		longe = math.max(longe, i)
	end
	check(n <= q.luzes and s <= q.sombras and r[3] == nil and r[1] ~= nil and longe <= n + 1, "as mais próximas, dentro do limite da qualidade")
end
local perto = LuzRegra.escolher({ { pos = Vector3.new(10, 0, 0), alcance = 10, visivel = true }, { pos = Vector3.new(30, 0, 0), alcance = 10, visivel = true, pri = 30 },
	{ pos = Vector3.new(8, 0, 0), alcance = 10, visivel = true, pri = -12 } }, Vector3.new(), { luzes = 2, sombras = 0, dist = 60 })
check(perto[1] and perto[2] and not perto[3], "luz com vantagem passa na frente; com desvantagem, espera")
local LuzDados = require(SHARED.LuzDados)
for chave, d in pairs(LuzDados) do -- anéis: do maior para o menor, cada um dentro do anterior
	local fora = d.alcance
	for _, a in ipairs(type(d) == "table" and d.aneis or {}) do
		check(a.alcance < fora * 0.8 and a.brilho > 0, "anel de luz menor que o de fora: " .. chave)
		fora = a.alcance
	end
end
for _, modo in ipairs({ "falha", "vela", "tv", "alarme" }) do
	local mudou, antes, forte = 0, nil, 0
	for i = 0, 600 do
		local b, calmo = LuzRegra.brilho(modo, i / 60, 3), LuzRegra.brilho(modo, i / 60, 3, true)
		check(b >= 0 and b <= 1.01 and calmo >= 0.5, "brilho no limite: " .. modo)
		if antes then forte = math.max(forte, math.abs(calmo - antes)) end
		antes = calmo
	end
	check(forte < 0.2, "com reduzir ligado a luz não estoura: " .. modo .. " " .. forte)
end
-- relâmpago e trovão (CeuRegra): iguais em todos os aparelhos, raros, e nunca mais de três clarões por segundo
do
	local Ceu, C = require(SHARED.CeuRegra), Config.AR.RAIO
	local caiu, N, menor = 0, 4000, math.huge
	for n = 50000000, 50000000 + N - 1 do
		local a, f, d = Ceu.raio((n + 0.02) * C.JANELA, C)
		local b = Ceu.raio((n + 0.97) * C.JANELA, C)
		check(a == b, "o mesmo raio para quem pergunta antes ou depois")
		if a then
			caiu = caiu + 1
			check(a > n * C.JANELA and a + d + 3 < (n + 1) * C.JANELA + 3 and f >= 0.5 and f <= 1 and d >= C.ATRASO[1] and d <= C.ATRASO[2], "raio dentro da janela dele")
			menor = math.min(menor, (n + 1) * C.JANELA - a - d)
		end
	end
	check(math.abs(caiu / N - C.CHANCE) < 0.04 and menor > 0, "cai em " .. string.format("%.2f", caiu / N) .. " das janelas; o trovão sempre antes da próxima")
	for _, reduzir in ipairs({ false, true }) do
		local picos, antes, sobe, pulo, topo = 0, 0, false, 0, 0
		for i = -10, 240 do
			local c = Ceu.clarao(i / 60, reduzir)
			check(c >= 0 and c <= 1, "claridade no limite")
			if c > antes + 0.2 and not sobe then picos, sobe = picos + 1, true elseif c < antes then sobe = false end
			pulo, topo, antes = math.max(pulo, math.abs(c - antes)), math.max(topo, c), c
		end
		check(antes == 0, "o clarão termina")
		if reduzir then check(picos == 0 and pulo < 0.02 and topo <= 0.3 + 1e-9, "reduzir clarões: sobe e desce devagar (" .. pulo .. ")") else check(picos == 2, "dois picos por raio: " .. picos) end
	end
end
FIM()
