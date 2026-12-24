-- FACELESS-SISTEMAS: percepção, cérebro do monstro e diretor de tensão (lógica pura).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local P = require(SHARED.Percepcao)
local IA = require(SHARED.MonstroIA)
local D = require(SHARED.Diretor)
local C = Config.MONSTRO
local V3 = Vector3.new
local FRENTE = V3(0, 0, -1)
local function vis(alvo, linha, k) return (P.taxaVisao(V3(0, 7, 0), FRENTE, alvo, C, linha, k)) end

-- visão
check(vis({ pos = V3(0, 3, -30) }) > 0, "vê quem está na frente a 30")
check(vis({ pos = V3(0, 3, 30) }) == 0, "não vê quem está atrás a 30")
check(vis({ pos = V3(0, 3, 5) }) >= 12, "sente quem encosta nele, mesmo atrás")
check(vis({ pos = V3(0, 3, -30) }, function() return false end) == 0, "parede tapa a visão")
check(vis({ pos = V3(0, 3, -70) }) == 0 and vis({ pos = V3(0, 3, -70), lanterna = true }) > 0, "a lanterna denuncia de mais longe")
check(vis({ pos = V3(0, 3, -40), agachado = true }) == 0 and vis({ pos = V3(0, 3, -40) }) > 0, "agachado some a 40")
check(vis({ pos = V3(0, 3, -10), escondido = "x" }) == 0, "nunca vê quem está escondido")
check(vis({ pos = V3(0, -20, -10) }) == 0, "não vê outro andar")
check(vis({ pos = V3(0, 3, -48) }, nil, 0.85) == 0 and vis({ pos = V3(0, 3, -48) }, nil, 1) > 0, "a dificuldade muda o alcance")
-- audição
local function ouve(pos, raio, linha) return P.ouvir(V3(0, 0, 0), { { pos = pos, raio = raio, tipo = "t" } }, C, linha) end
check(ouve(V3(30, 0, 0), C.AUDICAO.CORRER) ~= nil and ouve(V3(30, 0, 0), C.AUDICAO.ANDAR) == nil, "a 30 ouve correr, não andar")
check(ouve(V3(30, 0, 0), C.AUDICAO.CORRER, function() return false end) == nil, "parede abafa")
check(ouve(V3(15, 14, 0), 40) ~= nil and ouve(V3(20, 14, 0), 40) == nil, "outro andar abafa mais")
check(ouve(V3(3, 0, 0), C.AUDICAO.AGACHADO) == nil, "agachado não faz barulho")
local mais = P.ouvir(V3(0, 0, 0), { { pos = V3(20, 0, 0), raio = 40, tipo = "longe" }, { pos = V3(5, 0, 0), raio = 40, tipo = "perto" } }, C)
check(mais.tipo == "perto", "fica com o barulho mais forte")
check(P.olhando({ { olho = V3(0, 5, 0), olhar = FRENTE } }, V3(1, 5, -30), 0.9) and not P.olhando({ { olho = V3(0, 5, 0), olhar = FRENTE } }, V3(30, 5, -5), 0.9), "quem está olhando para ele")

-- cérebro: roteiro
local rng = RNG(3)
local function novo() local m = IA.nova(0) IA.acordar(m, 0) return m end
local m = IA.nova(0)
check(IA.passo(m, {}, C, 1, rng).oculto, "oculto não faz nada")
IA.acordar(m, 1)
local c = IA.passo(m, {}, C, 1.1, rng)
check(c.estado == "PATROL" and c.patrulhar and near(c.vel, C.VEL.PATROL), "acorda patrulhando")
c = IA.passo(m, { ruido = { pos = V3(50, 0, 0), forca = 0.6, tipo = "porta" } }, C, 1.2, rng)
check(c.estado == "INVESTIGATE" and c.destino.X == 50, "vai ver o barulho")
c = IA.passo(m, { chegou = true }, C, 5, rng)
check(c.olhar and c.vel == 0, "chega e olha em volta")
local spots = function() return { { id = "a", entrada = V3(1, 0, 0) }, { id = "b", entrada = V3(2, 0, 0) } } end
for _ = 1, 40 do c = IA.passo(m, { chegou = true, esconderijos = spots, pontos = function() return { V3(9, 0, 9), V3(8, 0, 9) } end }, C, m.ultimo + 0.1, rng) if c.estado == "SEARCH" then break end end
check(c.estado == "SEARCH", "barulho forte vira busca")
-- visão -> perseguição -> pega
m = novo()
local alvo = { id = 7, pos = V3(0, 0, -12), dist = 12, taxa = 2 }
local t = 0
for _ = 1, 20 do t = t + 0.1 c = IA.passo(m, { vistos = { alvo }, alvoValido = true }, C, t, rng) if c.estado == "CHASE" then break end end
check(c.estado == "CHASE" and t >= 0.45, "leva meio segundo para ter certeza (" .. t .. ")")
alvo = { id = 7, pos = V3(0, 0, -3), dist = 3, taxa = 12 }
c = IA.passo(m, { vistos = { alvo }, alvoValido = true }, C, t + 0.1, rng)
check(not c.pegar, "tempo de reação: não pega no mesmo instante")
c = IA.passo(m, { vistos = { alvo }, alvoValido = true }, C, t + 0.6, rng)
check(c.pegar == 7 and c.estado == "RETURN" and c.vel == 0, "pega e para um pouco")
-- não cabe onde a pessoa está: encostado no móvel, o braço alcança mais; longe do móvel, não
for _, x in ipairs({ { 6.5, true, true }, { 6.5, false, false }, { 8, true, false }, { 4, false, true } }) do
	m = novo()
	t = 0
	alvo = { id = 7, pos = V3(0, 0, -12), dist = 12, taxa = 12 }
	for _ = 1, 8 do t = t + 0.1 c = IA.passo(m, { vistos = { alvo }, alvoValido = true }, C, t, rng) end
	alvo.dist = x[1]
	c = IA.passo(m, { vistos = { alvo }, alvoValido = true, encostado = x[2] }, C, t + 0.1, rng)
	check((c.pegar == 7) == x[3], "à vista a " .. x[1] .. (x[2] and ", encostado" or "") .. ": " .. (x[3] and "pega" or "não alcança"))
end
-- sumiu atrás de um móvel: na mesma sala e perto ele sabe onde está; em outra sala ou longe, perde de vista e procura
for _, x in ipairs({ { 8, true, true, 7 }, { 8, true, false, nil }, { 5, true, false, 7 }, { 8, false, true, nil }, { 12, true, true, nil } }) do
	m = novo()
	t = 0
	alvo = { id = 7, pos = V3(0, 0, -12), dist = 12, taxa = 12 }
	for _ = 1, 8 do t = t + 0.1 c = IA.passo(m, { vistos = { alvo }, alvoValido = true }, C, t, rng) end
	local perto = { id = 7, pos = V3(5, 0, -12), dist = x[1], junto = x[2] }
	c = IA.passo(m, { alvoValido = true, perto = perto, encostado = x[3], chegou = true }, C, t + 1.2, rng)
	local nome = "sumiu a " .. x[1] .. (x[2] and " na mesma sala" or " em outra sala") .. (x[3] and ", encostado" or "")
	check(c.pegar == x[4], nome .. ": " .. (x[4] and "pega" or "não pega"))
	if not x[4] then check((c.estado == "SEARCH") == not (x[2] and x[1] <= C.RENTE.DIST), nome .. ": " .. c.estado) end
end
-- viu entrar no armário: vai direto nele
m = novo()
t = 0
alvo = { id = 7, pos = V3(0, 0, -12), dist = 12, taxa = 12 }
for _ = 1, 3 do t = t + 0.1 c = IA.passo(m, { vistos = { alvo }, alvoValido = true }, C, t, rng) end
c = IA.passo(m, { alvoEscondido = "b", viuEsconder = true, alvoValido = true, esconderijos = spots }, C, t + 0.1, rng)
check(c.estado == "SEARCH" and m.fila[1].spot == "b" and m.fila[1].viu, "viu entrar: revista aquele primeiro")
c = IA.passo(m, { chegou = true }, C, t + 0.3, rng)
check(c.checar == "b" and c.viu, "abre o esconderijo")
c = IA.passo(m, {}, C, t + 0.4, rng)
check(not c.checar and c.vel == 0, "espera o resultado")
c = IA.passo(m, { checou = { resultado = "pegou" } }, C, t + 0.5, rng)
check(c.estado == "RETURN", "tirou alguém do esconderijo")
-- memória de esconderijos
m = novo()
local antes = IA.chance(m, "a", C)
for _ = 1, 9 do IA.usou(m, "a") end
check(near(antes, C.BUSCA.CHANCE) and near(IA.chance(m, "a", C), C.BUSCA.CHANCE_MAX) and near(IA.chance(m, "b", C), antes), "lembra o esconderijo usado e revista mais")
check(IA.chance(m, "b", C, true) == 1, "se viu entrar, revista sempre")
-- finge que foi embora
local fingiu, saiu = 0, 0
for s = 1, 60 do
	local r = RNG(s)
	m = novo()
	IA.mudar(m, "CHASE", 0) IA.mudar(m, "SEARCH", 0)
	m.fila, m.centro, m.buscaFim = {}, V3(), 0
	c = IA.passo(m, { pontoFingir = function() return V3(15, 0, 0) end }, C, 1, r)
	if c.estado == "FINGIR" then
		fingiu = fingiu + 1
		c = IA.passo(m, {}, C, 1.1, r)
		if fingiu == 1 then check(c.destino.X == 15 and c.vel > 0 and not c.silencio, "sai andando, com passos que se ouvem") end
		c = IA.passo(m, { chegou = true }, C, 4, r)
		if fingiu == 1 then check(c.silencio and c.vel == 0, "e espera calado") end
		c = IA.passo(m, { ruido = { pos = V3(1, 0, 0), forca = 0.2, tipo = "esconderijo" } }, C, 4.1, r)
		if fingiu == 1 then check(c.estado == "INVESTIGATE", "volta se alguém sai cedo demais") end
	else
		saiu = saiu + 1
	end
end
check(fingiu > 10 and saiu > 10, "às vezes finge, às vezes vai mesmo (" .. fingiu .. "/" .. saiu .. ")")
-- e volta: calado, devagar, até onde procurava; revista mais do que na primeira busca e não finge duas vezes
local function fingindo(r)
	m = novo()
	IA.mudar(m, "CHASE", 0) IA.mudar(m, "SEARCH", 0) IA.mudar(m, "FINGIR", 0)
	m.centro, m.ponto, m.esperaAte, m.volta = V3(3, 0, 3), V3(15, 0, 0), nil, nil
	IA.passo(m, { chegou = true }, C, 1, r)
	return m.esperaAte
end
local ate = fingindo(rng)
check(ate >= 1 + C.FINGIR.DURACAO[1] and ate <= 1 + C.FINGIR.DURACAO[2], "espera o bastante para a pessoa achar que acabou")
c = IA.passo(m, {}, C, ate + 0.1, rng)
check(c.estado == "FINGIR" and c.destino.X == 3 and c.silencio and near(c.vel, C.FINGIR.VOLTA), "volta calado e devagar para onde procurava")
c = IA.passo(m, { chegou = true, esconderijos = spots }, C, ate + 5, rng)
check(c.estado == "SEARCH" and m.log[#m.log]:find("surpresa"), "e procura outra vez")
c = IA.passo(m, {}, C, ate + 5.1, rng)
check(c.silencio, "a segunda busca também é calada")
local revistou, primeira = 0, 0
for s = 1, 300 do
	local r = RNG(s * 7)
	local fim = fingindo(r)
	IA.passo(m, {}, C, fim + 0.1, r)
	IA.passo(m, { chegou = true, esconderijos = spots }, C, fim + 5, r)
	for _, x in ipairs(m.fila) do if x.spot then revistou = revistou + 1 end end
	m.fila, m.buscaFim = {}, 0
	check(IA.passo(m, { pontoFingir = function() return V3(15, 0, 0) end }, C, fim + 6, r).estado == "RETURN", "não finge duas vezes seguidas")
	m = novo()
	IA.passo(m, { ruido = { pos = V3(), forca = 0.6, tipo = "x" } }, C, 0.1, r)
	IA.passo(m, { chegou = true }, C, 0.2, r)
	IA.passo(m, { esconderijos = spots }, C, 0.3 + C.INVESTIGAR_OLHAR, r)
	for _, x in ipairs(m.fila) do if x.spot then primeira = primeira + 1 end end
end
check(revistou > primeira * 1.4 and primeira > 0, "quem saiu cedo do esconderijo corre mais risco na volta (" .. primeira .. " -> " .. revistou .. ")")
-- a ronda o leva a um esconderijo de que ele se lembra: revista só aquele e segue
m = novo()
c = IA.passo(m, { chegou = true, lembrado = { id = "a", entrada = V3(1, 0, 0) } }, C, 0.1, rng)
check(c.estado == "SEARCH" and #m.fila == 1 and m.fila[1].spot == "a", "lembra do esconderijo na ronda")
c = IA.passo(m, { chegou = true }, C, 0.2, rng)
check(c.checar == "a" and not c.viu, "abre para conferir")
c = IA.passo(m, { checou = { resultado = "vazio" } }, C, 0.3, rng)
c = IA.passo(m, {}, C, 0.4, rng)
check(c.estado == "RETURN", "vazio: volta à ronda")
-- espia por uma porta entreaberta: calado e parado; barulho e vulto não o tiram dali, só quem encara ou chega perto
m = novo()
c = IA.passo(m, { espiar = true }, C, 0.1, rng)
check(c.estado == "ESPIAR" and c.espiar and c.vel == 0 and c.silencio and c.tensao == 1, "espia parado e calado")
c = IA.passo(m, { ruido = { pos = V3(9, 0, 0), forca = 1, tipo = "x" }, vistos = { { id = 2, pos = V3(0, 0, -15), dist = 15, taxa = 30 } } }, C, 0.2, rng)
check(c.estado == "ESPIAR", "só olha: ver alguém não vira ataque")
some = nil
for i = 1, 40 do c = IA.passo(m, { encarado = true }, C, 0.2 + i * 0.1, rng) if c.estado ~= "ESPIAR" then some = i * 0.1 break end end
check(c.estado == "RETURN" and some and math.abs(some - C.ESPIAR.VISTO) < 0.25, "encarado, encosta a porta (" .. tostring(some) .. " s)")
m = novo()
IA.passo(m, { espiar = true }, C, 0.1, rng)
c = IA.passo(m, { perto = { id = 4, pos = V3(0, 0, 8), dist = C.ESPIAR.PERTO - 0.1 } }, C, 0.2, rng)
check(c.estado == "CHASE" and m.alvo == 4, "chegou perto da porta: ataca")
m = novo()
IA.passo(m, { espiar = true }, C, 0.1, rng)
c = IA.passo(m, {}, C, 0.2 + C.ESPIAR.SEGUNDOS[2], rng)
check(c.estado == "RETURN", "ninguém reparou: vai embora sozinho")
-- passagem de manutenção: entra de quatro, some lá dentro (sem ver nem ouvir) e sai pela outra boca
local function visto(taxa) return { { id = 2, pos = V3(0, 0, -15), dist = 15, taxa = taxa } } end
m = novo()
c = IA.passo(m, { chegou = true, passagem = "entra" }, C, 0.1, rng)
check(c.estado == "RASTEJAR" and c.rastejar == "entra" and near(c.vel, C.VEL.RASTEJAR) and not c.silencio, "chegou à boca: entra de quatro")
c = IA.passo(m, { vistos = visto(99), ruido = { pos = V3(9, 0, 0), forca = 1, tipo = "x" } }, C, 0.2, rng)
check(c.estado == "RASTEJAR", "com o corpo na passagem não vê nem ouve")
c = IA.passo(m, { chegou = true }, C, 2, rng)
check(c.rastejar == "dentro" and c.vel == 0 and c.silencio, "lá dentro")
c = IA.passo(m, {}, C, 2 + C.RASTEJAR.DENTRO[2], rng)
check(c.rastejar == "sai" and near(c.vel, C.VEL.RASTEJAR), "sai pela outra boca")
c = IA.passo(m, { vistos = visto(99) }, C, 2.1 + C.RASTEJAR.DENTRO[2], rng)
check(c.estado == "RASTEJAR", "ainda no buraco: não vê")
c = IA.passo(m, { chegou = true }, C, 3 + C.RASTEJAR.DENTRO[2], rng)
check(c.estado == "RETURN", "saiu: volta à ronda")
m = novo()
c = IA.passo(m, { passagem = "dentro" }, C, 0.1, rng)
check(c.rastejar == "dentro", "o diretor já o põe lá dentro")
c = IA.passo(m, { bocaOcupada = true }, C, 0.2 + C.RASTEJAR.PREPARO, rng)
check(c.rastejar == "dentro", "alguém encostado na saída: espera")
c = IA.passo(m, {}, C, 0.3 + C.RASTEJAR.PREPARO, rng)
check(c.rastejar == "sai", "livre: sai")
c = IA.passo(m, { fora = true, vistos = visto(99) }, C, 0.6 + C.RASTEJAR.PREPARO, rng)
check(c.estado == "CHASE" and m.alvo == 2, "do lado de fora volta a ver e ataca")
-- aparição no fundo do corredor
m = novo()
c = IA.passo(m, { aparecer = true }, C, 0.1, rng)
check(c.estado == "FUNDO" and c.vel == 0 and c.encarar, "aparece parado")
local some = false
for i = 1, 30 do c = IA.passo(m, { encarado = true }, C, 0.1 + i * 0.1, rng) if c.sumir then some = i * 0.1 break end end
check(some and math.abs(some - C.FUNDO.VISTO) < 0.25, "some depois de encarado (" .. tostring(some) .. " s)")
m = novo()
IA.passo(m, { aparecer = true }, C, 0.1, rng)
c = IA.passo(m, { perto = { id = 4, pos = V3(0, 0, 9), dist = 9 } }, C, 0.2, rng)
check(c.estado == "CHASE" and m.alvo == 4, "chegou perto da aparição: ataca")
check(not pcall(IA.mudar, novo(), "FINGIR", 0), "transição fora da tabela é erro")
-- mil situações aleatórias: nenhum estado impossível, ninguém fica preso num estado
local vistosEstados = {}
for s = 1, 40 do
	local r = RNG(100 + s)
	m = novo()
	t = 0
	local parado, ultimo = 0, nil
	for _ = 1, 900 do
		t = t + 0.1
		local e = { chegou = r() < 0.15, alvoValido = r() < 0.95, esconderijos = spots, pontos = function() return { V3(5, 0, 5) } end, pontoFingir = function() return r() < 0.7 and V3(20, 0, 0) or nil end,
			aparecer = r() < 0.01, espiar = r() < 0.01, passagem = r() < 0.01 and (r() < 0.5 and "entra" or "dentro") or nil, encarado = r() < 0.5, fora = r() < 0.5, bocaOcupada = r() < 0.5,
			lembrado = r() < 0.2 and { id = "a", entrada = V3(1, 0, 0) } or nil }
		if r() < 0.25 then local d = r() * 40 e.vistos = { { id = 1 + math.floor(r() * 3), pos = V3(d, 0, 0), dist = d, taxa = r() * 3 } } end
		if r() < 0.05 then e.ruido = { pos = V3(r() * 60, 0, 0), forca = r(), tipo = "x" } end
		local function boca() return { boca = r() < 0.5 and "a" or "b", pos = V3(r() * 60, 0, 0), entra = r() < 0.5, pressa = r() < 0.2, calmo = r() < 0.3, motivo = "x" } end
		if r() < 0.02 then e.aviso = boca() end
		if m.estado == "DUTO" then
			e.duto = { longe = r() < 0.02, fechado = r() < 0.2, pronto = r() < 0.5, alcanca = r() < 0.05 and 1 or nil, sabe = r() < 0.1, fim = r() < 0.05, fora = r() < 0.1, frente = V3(9, 0, 0),
				entrar = function() return r() < 0.7 and boca() or nil end }
		end
		if m.checando and r() < 0.2 then e.checou = { resultado = r() < 0.5 and "vazio" or "escapou" } end
		if m.estado == "CHASE" and not e.vistos and r() < 0.1 then e.alvoEscondido, e.viuEsconder = "a", r() < 0.5 end
		local ok, cmd = pcall(IA.passo, m, e, C, t, r)
		if not check(ok, "sem erro: " .. tostring(cmd)) then break end
		vistosEstados[cmd.estado] = true
		if cmd.estado == ultimo then parado = parado + 0.1 else parado, ultimo = 0, cmd.estado end
		if cmd.estado ~= "PATROL" and cmd.estado ~= "CHASE" then check(parado < 45, "não empaca em " .. cmd.estado) end
	end
end
for _, e in ipairs(IA.ESTADOS) do if e ~= "OCULTO" then check(vistosEstados[e], "estado alcançado: " .. e) end end

-- diretor
local CD = Config.DIRETOR
local st = D.novo(CD, 0, rng)
local eventos, fases, ultimoEv, minimo, picos = 0, {}, -100, math.huge, 0
t = 0
for i = 1, 9000 do
	t = t + 0.1
	local perseg = (t % 200) > 150 and (t % 200) < 165
	local cmds = D.passo(st, { jogadores = { { id = 1, dist = 40 + 30 * math.sin(t / 20), sozinho = true }, { id = 2, dist = 80 } }, perseguicao = perseg, progresso = t / 900 }, CD, t, rng)
	fases[st.fase] = true
	for _, x in ipairs(cmds) do
		if x.tipo == "evento" then
			eventos = eventos + 1
			minimo = math.min(minimo, t - ultimoEv)
			ultimoEv = t
			check(x.alvo == 1 or x.alvo == 2, "evento com alvo")
		elseif x.tipo == "pico" then picos = picos + 1 end
	end
	if perseg and (t % 200) > 151 then check(st.fase == "PICO", "perseguição é sempre pico") end
end
for _, f in ipairs(D.FASES) do check(fases[f], "fase " .. f) end
check(eventos >= 20 and eventos <= 110 and picos >= 4, "ritmo: " .. eventos .. " eventos e " .. picos .. " picos em 15 min")
check(minimo >= CD.RECARGA_GLOBAL - 0.01, "nunca dois eventos colados (" .. string.format("%.1f", minimo) .. " s)")
check(D.passo(D.novo(CD, 0, rng), {}, CD, 50, rng)[1] == nil, "sem jogador, nada acontece")
FIM()
