-- Efeitos de drift e turbo: as contas de Shared/EfeitosCarro (deriva, largada, freada, chamas, estouro, turbo do
-- carro, qualidade, anel das marcas, saídas do escape) e o EfeitosCarro.client rodando num cliente simulado com os
-- carros de verdade (CarBuilder + PecasCarro): fumaça e marcas numa deriva, chamas com turbo/biturbo, estouro ao
-- tirar o pé, alcance, qualidade gráfica, limite das marcas e limpeza quando o carro some.
-- node tests/run_t.js tests/test_efeitos.lua   (depois de: python3 tests/luau2lua.py src tests/_lua
--                                               && python3 tests/fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared_ = Instance.new("Folder")
shared_.Name = "Shared"
shared_.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia", "Graficos", "EfeitosCarro" }) do
	MODULE(shared_, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
MODULE(mods, "CarBuilder", L .. "ServerStorage/Modules/CarBuilder.lua")

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 1e-6)
end

local E = require(shared_.EfeitosCarro)
local CarCatalog = require(shared_.CarCatalog)
local CarGeometry = require(shared_.CarGeometry)
local Pecas = require(shared_.Pecas)
local PecasCarro = require(shared_.PecasCarro)
local CarBuilder = require(mods.CarBuilder)

local FRENTE = Vector3.new(0, 0, -1)
-- velocidade de quem anda a v studs/s fazendo um ângulo de a graus com a frente (para a direita)
local function vel(v, a)
	local r = math.rad(a)
	return Vector3.new(math.sin(r) * v, 0, -math.cos(r) * v)
end

-- =====================================================================================
-- os números ficam todos no módulo
-- =====================================================================================
for _, grupo in ipairs({ "DERIVA", "LARGADA", "FREADA", "FUMACA", "MARCA", "CHAMAS", "ESTOURO", "CLARAO", "FAISCA", "CALOR", "LUZ", "ACELERACAO", "QUALIDADE" }) do
	check(type(E[grupo]) == "table", "tabela de ajustes " .. grupo)
end
-- as curvas ao longo da vida da partícula: o Roblox só aceita tempos de 0 a 1, em ordem crescente
local function curvaOk(seq, max)
	if type(seq) ~= "table" or #seq < 2 or seq[1][1] ~= 0 or seq[#seq][1] ~= 1 then return false end
	for i, k in ipairs(seq) do
		if k[2] < 0 or (max and k[2] > max) or (i > 1 and k[1] <= seq[i - 1][1]) then return false end
	end
	return true
end
check(curvaOk(E.FUMACA.TRANSPARENCIA, 1), "fumaça: curva de transparência válida")
check(curvaOk(E.CHAMAS.TAMANHO) and curvaOk(E.CHAMAS.TRANSPARENCIA, 1), "chama: curvas de tamanho e transparência")
check(curvaOk(E.CLARAO.TAMANHO) and curvaOk(E.CLARAO.TRANSPARENCIA, 1), "clarão: curvas de tamanho e transparência")
check(curvaOk(E.FAISCA.TAMANHO) and curvaOk(E.FAISCA.TRANSPARENCIA, 1), "faísca: curvas de tamanho e transparência")
check(curvaOk(E.CALOR.TAMANHO), "calor: curva de tamanho")
-- a língua de fogo precisa aparecer na tela do celular: a do biturbo passa de 1,2 stud, a normal de 0,7
local maiorLingua = 0
for _, k in ipairs(E.CHAMAS.TAMANHO) do maiorLingua = math.max(maiorLingua, k[2]) end
check(maiorLingua * E.CHAMAS.estilos.biturbo.tamanho >= 1.2 and maiorLingua * E.CHAMAS.estilos.biturbo.tamanho <= 3, "língua do biturbo: 1,2 a 3 studs")
check(maiorLingua * E.CHAMAS.estilos.normal.tamanho >= 0.7, "língua normal: pelo menos 0,7 stud")
check(E.CHAMAS.NUCLEO.TAMANHO < 1 and E.CHAMAS.NUCLEO.VIDA <= 1, "o núcleo azul fica dentro da chama")
check(E.MARCA.VIDA >= 5 and E.MARCA.VIDA <= 8, "marcas somem em cerca de 6 s")
check(E.orcamento("alto").alcance >= 200 and E.orcamento("alto").alcance <= 300, "alcance de uns 250 studs")
check(E.orcamento("alto").hz <= 30 and E.orcamento("baixo").hz >= 10, "atualização entre 10 e 30 Hz")
check(E.MARCA.MAX <= 300, "teto duro de peças de marca")

-- =====================================================================================
-- deriva: ângulo entre a frente do carro e para onde ele vai
-- =====================================================================================
do
	local i, ang = E.deriva(vel(80, 0), FRENTE)
	check(i == 0 and near(ang, 0, 1e-6), "reto: sem deriva")
	check(E.deriva(vel(80, E.DERIVA.ANGULO_MIN - 1), FRENTE) == 0, "abaixo do ângulo mínimo: nada")
	check(E.deriva(vel(E.DERIVA.VEL_MIN - 1, 60), FRENTE) == 0, "devagar de lado (manobra): nada")
	check(E.deriva(vel(80, 35), FRENTE) > 0, "de lado a 80: fumaça")
	local _, a35 = E.deriva(vel(80, 35), FRENTE)
	check(near(a35, 35, 0.01), "ângulo medido em graus (" .. tostring(a35) .. ")")
	check(E.deriva(vel(80, -35), FRENTE) == E.deriva(vel(80, 35), FRENTE), "esquerda e direita iguais")
	check(E.deriva(vel(80, 180), FRENTE) == 0, "de ré, reto: sem deriva")
	check(E.deriva(Vector3.new(0, -120, 0), FRENTE) == 0, "caindo reto: sem deriva (só conta o chão)")
	check(E.deriva(Vector3.new(0, 0, 0), FRENTE) == 0, "parado: sem deriva")
	check(E.deriva(vel(80, 35), Vector3.new(0, 1, 0)) == 0, "carro de pé (frente para cima): sem conta")
	-- cresce com o ângulo e com a velocidade, sempre entre 0 e 1
	local antes = -1
	local okA, okL = true, true
	for a = 0, 90, 2 do
		local x = E.deriva(vel(90, a), FRENTE)
		if x < antes - 1e-9 then okA = false end
		if x < 0 or x > 1 then okL = false end
		antes = x
	end
	check(okA, "deriva cresce com o ângulo")
	antes = -1
	for v = 0, 300, 5 do
		local x = E.deriva(vel(v, 30), FRENTE)
		if x < antes - 1e-9 then okA = false end
		if x < 0 or x > 1 then okL = false end
		antes = x
	end
	check(okA, "deriva cresce com a velocidade")
	check(okL, "deriva entre 0 e 1")
	check(E.deriva(vel(300, 89), FRENTE) == 1, "de lado bem rápido: deriva plena")
	check(E.deriva(vel(E.DERIVA.VEL_PLENA, E.DERIVA.ANGULO_PLENO), FRENTE) == 1, "ângulo e velocidade plenos: 1")
end

-- =====================================================================================
-- largada (pneu patinando ao sair) e freada (rodas girando ao contrário do carro)
-- =====================================================================================
do
	check(E.largada(1, 0) > 0, "pé no fundo parado: fumaça leve")
	check(E.largada(1, 0) <= E.LARGADA.FORCA, "largada é fumaça leve (até FORCA)")
	check(E.largada(E.LARGADA.ACELERADOR_MIN - 0.05, 0) == 0, "acelerador pela metade: nada")
	check(E.largada(1, E.LARGADA.VEL_MAX + 1) == 0, "já andando: nada")
	check(E.largada(-1, 0) == 0, "ré: nada")
	local antes, ok = 2, true
	for v = 0, E.LARGADA.VEL_MAX, 1 do
		local x = E.largada(1, v)
		if x > antes + 1e-9 then ok = false end
		antes = x
	end
	check(ok, "largada diminui com a velocidade")

	check(E.freada(-1, 100) > 0, "freando forte a 100: fumaça")
	check(E.freada(1, -100) > 0, "de ré rápido e acelerando para a frente: também")
	check(E.freada(0, 100) == 0, "só soltar o pé: nada")
	check(E.freada(-1, E.FREADA.VEL_MIN - 1) == 0, "freada devagar: nada")
	check(E.freada(-1, -100) == 0, "de ré acelerando de ré: nada")
	local a2, ok2 = -1, true
	for v = 0, 300, 10 do
		local x = E.freada(-1, v)
		if x < a2 - 1e-9 or x > 1 then ok2 = false end
		a2 = x
	end
	check(ok2, "freada cresce com a velocidade, até 1")

	check(E.fumaca(0, 0, 0) == 0, "sem nada: sem fumaça")
	check(E.fumaca(0.5, 0, 0) >= 0.5, "a deriva manda na fumaça")
	check(E.fumaca(0, 1, 0) <= E.LARGADA.FORCA + 1e-9, "a largada é leve")
	check(E.fumaca(1, 1, 1) <= 1, "fumaça no máximo 1")
	check(not E.marca(0, 0, 0), "sem marca parado")
	check(E.marca(1, 0, 0), "deriva forte: marca")
	check(not E.marca(E.MARCA.INTENSIDADE_MIN * 0.5, 0, 0), "deriva fraca: só fumaça, sem marca")
	check(E.marca(0, 0, 1), "freada forte: marca")
	check(E.taxaFumaca(0, 1) == 0, "taxa zero sem fumaça")
	check(E.taxaFumaca(1, 1) <= E.FUMACA.TETO, "taxa da fumaça no teto")
	check(E.taxaFumaca(1, 0.4) < E.taxaFumaca(1, 1), "qualidade baixa: menos fumaça")
	local t1 = E.tamanhoFumaca(0.2)
	local t2 = E.tamanhoFumaca(1)
	check(#t1 == 3 and t2[3] > t1[3] and t2[1] >= t1[1], "fumaça maior com mais deriva")
	check(t2[3] > t2[1], "a nuvem cresce enquanto sobe")
end

-- =====================================================================================
-- chamas no escape: giro alto e pé no fundo; turbo e biturbo maiores e com núcleo azul
-- =====================================================================================
do
	local i0 = E.chamas(1, 0.2, nil)
	check(i0 == 0, "devagar: sem chamas")
	check(E.chamas(0.5, 0.95, nil) == 0, "meio acelerador: sem chamas")
	local iN, eN = E.chamas(1, 0.95, nil)
	local iT, eT = E.chamas(1, 0.95, "turbo")
	local iB, eB = E.chamas(1, 0.95, "biturbo")
	check(iN > 0 and iT > 0 and iB > 0, "pé no fundo em giro alto: chamas nos três")
	check(eN == E.CHAMAS.estilos.normal and eT == E.CHAMAS.estilos.turbo and eB == E.CHAMAS.estilos.biturbo, "estilo certo para cada turbo")
	check(select(2, E.chamas(1, 0.95, "qualquer")) == E.CHAMAS.estilos.normal, "turbo desconhecido: chama normal")
	check(iB > iT and iT > iN, "biturbo > turbo > normal (" .. iN .. ", " .. iT .. ", " .. iB .. ")")
	check(eB.tamanho > eT.tamanho and eT.tamanho > eN.tamanho, "chamas maiores com turbo, maiores ainda com biturbo")
	check(eN.nucleo == nil and eT.nucleo ~= nil and eB.nucleo ~= nil, "núcleo azul só com turbo")
	check(eT.nucleo.B > eT.nucleo.R and eB.nucleo.B > eB.nucleo.R, "o núcleo é azul")
	local c1 = eN.cores[1]
	check(c1.R > c1.G and c1.G > c1.B, "chama normal é laranja")
	check(E.taxaChama(iB, eB, 1) > E.taxaChama(iN, eN, 1), "biturbo solta mais chama")
	check(E.taxaChama(1, eB, 1) <= E.CHAMAS.TETO, "taxa das chamas no teto")
	check(E.taxaChama(0, eB, 1) == 0, "sem intensidade, sem chama")
	-- a chama não pisca até sumir: no topo com o pé no fundo, cada ponteira tem em média 2 línguas vivas ou mais
	-- (partículas/s com o tremor médio x vida média), e mais com turbo e mais ainda com biturbo
	local function vivas(turbo)
		local i, est = E.chamas(1, 0.95, turbo)
		return E.taxaChama(i, est, 1) * (1 + E.CHAMAS.TREMOR_MIN) / 2 * (E.CHAMAS.VIDA[1] + E.CHAMAS.VIDA[2]) / 2
	end
	check(vivas(nil) >= 2, string.format("chama normal sempre à vista (%.1f línguas por ponteira)", vivas(nil)))
	check(vivas("turbo") > vivas(nil) and vivas("biturbo") > vivas("turbo"), "turbo e biturbo: mais línguas")
	local ok, okL = true, true
	for _, tb in ipairs({ "nada", "turbo", "biturbo" }) do
		local t = tb ~= "nada" and tb or nil
		local antes = -1
		for r = 0, 1.2, 0.05 do
			local x = E.chamas(1, r, t)
			if x < antes - 1e-9 then ok = false end
			if x < 0 or x > 1 then okL = false end
			antes = x
		end
		antes = -1
		for a = 0, 1, 0.05 do
			local x = E.chamas(a, 0.95, t)
			if x < antes - 1e-9 then ok = false end
			if x < 0 or x > 1 then okL = false end
			antes = x
		end
	end
	check(ok, "chamas crescem com o giro e com o acelerador")
	check(okL, "chamas entre 0 e 1")
end

-- =====================================================================================
-- estouro ao tirar o pé (junto com o estalo do DriveController: mesmos números)
-- =====================================================================================
do
	check(E.ESTOURO.VEL_MIN == 60 and E.ESTOURO.ACELERADOR_ANTES == 0.5 and E.ESTOURO.INTERVALO == 0.6, "mesmos números do estalo do DriveController")
	check(E.estouro(1, 0, 100), "tirou o pé a 100: estouro")
	check(not E.estouro(1, 0, 40), "tirou o pé devagar: nada")
	check(not E.estouro(1, 1, 100), "continua acelerando: nada")
	check(not E.estouro(0.3, 0, 100), "estava de leve: nada")
	check(not E.estouro(0, 0, 100), "já estava solto: nada (só na hora de soltar)")
	check(E.estouro(1, -1, 100), "tirou o pé e já freou: estouro")
	check(not E.estouro(1, 0, -100), "de ré: nada")
	local cN, fN = E.estouroForca(nil, false, 1)
	local cT, fT = E.estouroForca("turbo", false, 1)
	local cB, fB = E.estouroForca("biturbo", false, 1)
	local cE, fE = E.estouroForca(nil, true, 1)
	check(cN >= 1 and fN >= 1, "estouro sempre tem clarão e faíscas")
	check(fB > fT and fT > fN, "mais faíscas com turbo e biturbo")
	check(fE > fN and cE >= cN, "escapamento da Oficina estoura mais")
	local _, fBaixo = E.estouroForca("biturbo", true, 0.3)
	check(fBaixo < select(2, E.estouroForca("biturbo", true, 1)), "qualidade baixa: menos faíscas")
	-- acelerador de quem está longe: o do assento; se ele não vier, a aceleração do carro
	check(E.acelerador(0.7, 0, false) == 0.7, "acelerador do assento")
	check(E.acelerador(0, 200, false) == 0, "carro do jogador: só o assento")
	check(E.acelerador(0, 200, true) == 1, "carro de outro, assento zerado e acelerando forte: pé no fundo")
	check(E.acelerador(0, E.ACELERACAO.ZONA * 0.5, true) == 0, "aceleração pequena: não conta")
	check(E.acelerador(0, -200, true) == 0, "freando: a conta não inventa ré")
	check(E.acelerador(nil, 0, true) == 0, "sem valor: zero")
end

-- =====================================================================================
-- turbo do carro: atributo "Turbo" ou a conta inversa de Pecas.desempenho (TopSpeed/Torque do assento)
-- =====================================================================================
do
	local def = CarCatalog.byId.mistral_w16
	check(E.turboDoCarro(def, 1, 1, "biturbo") == "biturbo", "atributo manda")
	check(E.turboDoCarro(def, 1, 1, "turbo") == "turbo", "atributo turbo")
	check(E.turboDoCarro(nil, 100, 100, nil) == nil, "sem carro: sem turbo")
	check(E.turboDoCarro(def, def.topSpeed, def.torque, nil) == nil, "de fábrica: sem turbo")
	check(E.turboDoCarro(def, 12345, 1, nil) == nil, "números estranhos: sem turbo")
	local motores = { Pecas.ORIGINAL }
	for id in pairs(Pecas.opcoes.motor) do table.insert(motores, id) end
	local turbos = { Pecas.ORIGINAL }
	for id in pairs(Pecas.opcoes.turbo) do table.insert(turbos, id) end
	local ok, n = true, 0
	-- os 16: os 13 de Solaris$ e as 3 Edições VIP (o dono põe motor e turbo da Oficina nelas também)
	for _, d in ipairs(CarCatalog.todos) do
		for _, m in ipairs(motores) do
			for _, t in ipairs(turbos) do
				local v, f = Pecas.desempenho(d, { motor = m, turbo = t })
				local achou = E.turboDoCarro(d, v, f, nil)
				local quer = t ~= Pecas.ORIGINAL and t or nil
				n = n + 1
				if achou ~= quer then
					ok = false
					print("  turbo errado", d.id, m, t, tostring(achou))
				end
			end
		end
	end
	check(ok and #CarCatalog.todos == 16 and n == 16 * #motores * #turbos, "turbo certo nos 16 carros (13 + 3 VIP) com todo motor e turbo (" .. n .. " casos)")
end

-- =====================================================================================
-- orçamento por nível de gráficos (Shared/Graficos, atributo "Graficos" do LocalPlayer)
-- =====================================================================================
do
	local A, M, B = E.orcamento("alto"), E.orcamento("medio"), E.orcamento("baixo")
	check(A.nivel == "alto" and M.nivel == "medio" and B.nivel == "baixo", "os três níveis")
	check(E.orcamento(nil).nivel == "medio" and E.orcamento("ultra").nivel == "medio" and E.orcamento(5).nivel == "medio", "sem nível (ou lixo): o médio")
	-- alto = o antigo máximo (nível 10)
	check(A.escala == 1 and A.marcas == E.MARCA.MAX and A.alcance == 250 and A.carros == 10 and A.hz == 30, "alto: o máximo de antes")
	check(A.luz and A.calor and A.nucleo, "alto: luz, calor e núcleo")
	check(A.fumacaFim >= E.FUMACA.TAMANHO_FIM[2] and A.vida[1] == E.FUMACA.VIDA_MIN and A.vida[2] == E.FUMACA.VIDA_MAX, "alto: fumaça do tamanho e da vida de sempre")
	-- médio = o antigo nível 5 (o automático): escala 0,5625, 128 marcas, 181 studs, 6 carros, 20 Hz, sem luz/calor
	check(near(M.escala, 0.5625, 0.01) and near(M.marcas, 128, 2) and near(M.alcance, 181, 2) and M.carros == 6 and M.hz == 20, "médio: o antigo nível 5")
	check(not M.luz and not M.calor and M.nucleo, "médio: núcleo sim, luz e calor não")
	-- baixo: 2-3 carros, ~120 studs, fumaça final ~4, vida ~1,4 s, ~40 marcas, ~15 Hz, sem núcleo nem calor
	check(B.carros >= 2 and B.carros <= 3, "baixo: 2 a 3 carros")
	check(B.alcance >= 100 and B.alcance <= 140, "baixo: alcance de uns 120 studs")
	check(B.fumacaFim >= 3.5 and B.fumacaFim <= 4.5, "baixo: fumaça termina com uns 4 studs")
	check(B.vida[2] >= 1.2 and B.vida[2] <= 1.6 and B.vida[1] < B.vida[2], "baixo: nuvem vive uns 1,4 s")
	check(B.marcas >= 30 and B.marcas <= 50, "baixo: umas 40 marcas")
	check(B.hz >= 12 and B.hz <= 18, "baixo: uns 15 Hz")
	check(not B.nucleo and not B.calor and not B.luz, "baixo: sem núcleo azul, sem calor, sem luz")
	local ok = true
	for _, par in ipairs({ { A, M }, { M, B } }) do
		local x, y = par[1], par[2]
		if y.escala > x.escala or y.marcas > x.marcas or y.alcance > x.alcance or y.carros > x.carros or y.hz > x.hz or y.fumacaFim > x.fumacaFim or y.vida[2] > x.vida[2] then ok = false end
	end
	check(ok, "cada nível gasta no máximo o do nível de cima")
	check(E.orcamento("alto") ~= E.orcamento("alto"), "orçamento é uma tabela nova")
	-- tamanho da fumaça com o teto do baixo
	local t1 = E.tamanhoFumaca(1, B.fumacaFim)
	local t0 = E.tamanhoFumaca(1)
	check(near(t1[3], B.fumacaFim) and t1[2] < t0[2] and t1[1] == t0[1] and t1[2] <= t1[3], "baixo: nuvem final limitada, meio proporcional, começo igual")
	check(near(E.tamanhoFumaca(1, A.fumacaFim)[3], t0[3]), "alto: tamanho de sempre")
	check(E.noAlcance(100, A) and not E.noAlcance(A.alcance + 1, A), "alcance")
	check(not E.noAlcance(B.alcance + 1, B), "alcance menor no baixo")
	-- o anel percorrido no lugar
	local an = E.anel(3)
	an:por("a") an:por("b") an:por("c") an:por("d")
	check(an:em(1) == "b" and an:em(3) == "d" and an:em(4) == nil and an:em(0) == nil, "anel: em(k) do mais velho ao mais novo, sem cópia")
end

-- =====================================================================================
-- anel das marcas (a mais velha sai quando enche) e os pedaços de marca
-- =====================================================================================
do
	local a = E.anel(3)
	check(a:tamanho() == 0 and not a:cheio() and a:maisVelho() == nil, "anel vazio")
	check(a:por("a") == nil and a:por("b") == nil and a:por("c") == nil, "cabe até a capacidade")
	check(a:cheio() and a:tamanho() == 3, "cheio")
	check(a:por("d") == "a", "o quarto empurra o mais velho")
	check(a:por("e") == "b", "e o próximo")
	local ordem = {}
	for _, x in ipairs(a:cada()) do table.insert(ordem, x) end
	check(table.concat(ordem) == "cde", "ordem do mais velho ao mais novo (" .. table.concat(ordem) .. ")")
	check(a:maisVelho() == "c" and a:tirar() == "c" and a:tamanho() == 2, "tirar o mais velho")
	local fora = a:capacidade(1)
	check(#fora == 1 and fora[1] == "d" and a:tamanho() == 1 and a:maisVelho() == "e", "diminuir a capacidade devolve os mais velhos")
	check(a:por("f") == "e", "capacidade nova vale")
	a:capacidade(4)
	a:por("g")
	ordem = {}
	for _, x in ipairs(a:cada()) do table.insert(ordem, x) end
	check(table.concat(ordem) == "fg", "aumentar mantém a ordem")
	local z = E.anel(0)
	check(z:por("x") == "x" and z:tamanho() == 0, "capacidade 0: nada fica")
	local grande = E.anel(50)
	for i = 1, 500 do grande:por(i) end
	check(grande:tamanho() == 50 and grande:maisVelho() == 451, "500 marcas num anel de 50: ficam as 50 últimas")

	local p0 = Vector3.new(0, 0, 0)
	check(E.segmento(nil, p0) == "inicio", "primeiro ponto: começa")
	check(E.segmento(p0, Vector3.new(E.MARCA.PASSO_MIN * 0.5, 0, 0)) == "espera", "andou pouco: espera")
	local s, d = E.segmento(p0, Vector3.new(0, 0, 3))
	check(s == "marca" and near(d, 3), "andou 3: marca de 3")
	check(E.segmento(p0, Vector3.new(0, 0, E.MARCA.PASSO_MAX + 1)) == "quebra", "pulou longe (teleporte): quebra")

	check(near(E.opacidadeMarca(0), E.MARCA.TRANSP_INICIAL), "marca nasce escura")
	check(E.opacidadeMarca(E.MARCA.VIDA) == 1 and E.opacidadeMarca(E.MARCA.VIDA + 5) == 1, "some no fim da vida")
	local antes, ok = -1, true
	for t = 0, E.MARCA.VIDA, 0.25 do
		local x = E.opacidadeMarca(t)
		if x < antes - 1e-9 then ok = false end
		antes = x
	end
	check(ok, "marca vai sumindo, nunca volta")
end

-- =====================================================================================
-- saídas do escape quando o carro não tem o escapamento da Oficina
-- =====================================================================================
do
	for _, def in ipairs(CarCatalog.todos) do -- inclui as Edições VIP (mesma malha do carro de base)
		local geo = CarGeometry[def.model]
		local s = E.saidas(def.model, geo, 0)
		local tag = " [" .. def.name .. "]"
		check(#s >= 1 and #s <= 4, "tem saída" .. tag)
		local enc = PecasCarro.ENCAIXE[def.model] or {}
		local fim = enc.traseira or geo.hi.Z
		local ok = true
		for _, p in ipairs(s) do
			if math.abs(p.X) > geo.hi.X or p.Y < geo.lo.Y - 0.3 or p.Y > geo.lo.Y + 2.2 or p.Z < fim - 1.6 or p.Z > fim + 0.6 then ok = false end
		end
		check(ok, "saídas na traseira, embaixo" .. tag)
		local baixo = E.saidas(def.model, geo, 0.4)
		check(near(baixo[1].Y, s[1].Y - 0.4, 1e-6), "suspensão rebaixada desce a saída" .. tag)
	end
	check(#E.saidas("Mustero Mach", CarGeometry["Mustero Mach"], 0) == 2, "Mustero: as duas ponteiras de fábrica")
	check(#E.saidas("Sora GT", CarGeometry["Sora GT"], 0) == 1, "Sora: a ponteira de fábrica")
	local dup = E.saidas("Vulpes GT-S", CarGeometry["Vulpes GT-S"], 0)
	check(#dup == 2 and near(dup[1].X, -dup[2].X, 1e-6), "sem medida: duas saídas simétricas")
	local bloco = E.saidas(nil, nil, 0)
	check(#bloco == 2, "carro de blocos também")
end

-- =====================================================================================
-- texturas: as enviadas (ImagensLivro.efeito_*) ou as do próprio Roblox se faltarem ou falharem
-- =====================================================================================
do
	local t = E.texturas({ efeito_fumaca = "rbxassetid://1", efeito_chama = "rbxassetid://2", efeito_marca = "rbxassetid://5" }, {})
	check(t.fumaca == "rbxassetid://1" and t.chama == "rbxassetid://2", "usa as enviadas")
	check(t.faisca == E.TEXTURAS_RESERVA.faisca and string.find(t.faisca, "^rbxasset://") ~= nil, "faltou: a do Roblox")
	check(t.marca == "rbxassetid://5", "marca com textura")
	local f = E.texturas({ efeito_fumaca = "rbxassetid://1", efeito_marca = "rbxassetid://5" }, { ["rbxassetid://1"] = true, ["rbxassetid://5"] = true })
	check(f.fumaca == E.TEXTURAS_RESERVA.fumaca, "em moderação/recusada: a do Roblox")
	check(f.marca == nil, "marca sem textura: a peça escura sozinha")
end

-- =====================================================================================
-- o cliente: EfeitosCarro.client num cliente simulado
-- =====================================================================================
local players = game:GetService("Players")
local eu = Instance.new("Player")
eu.Name = "Eu"
eu.UserId = 1
eu.Parent = players
players.LocalPlayer = eu
eu:SetAttribute("Graficos", "alto")
local function graficos(n)
	eu:SetAttribute("Graficos", n)
	FIRE(eu:GetAttributeChangedSignal("Graficos"))
end
local cam = Instance.new("Camera")
cam.CFrame = CFrame.new(0, 30, 60)
workspace.CurrentCamera = cam
local qualidade = { SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel10 }
UserSettings = function()
	return { GetService = function(_, nome) return nome == "UserGameSettings" and qualidade or nil end }
end
-- chão plano em y = 0
local chao = Instance.new("Part")
chao.Name = "Chao"
chao.Size = Vector3.new(4000, 1, 4000)
chao.CFrame = CFrame.new(0, -0.5, 0)
chao.Anchored = true
chao.Parent = workspace
local raios = 0
workspace.Raycast = function(_, origem, dir)
	raios = raios + 1
	if origem.Y > 0 and origem.Y + dir.Y <= 0 then
		return { Position = Vector3.new(origem.X, 0, origem.Z), Normal = Vector3.new(0, 1, 0), Instance = chao }
	end
	return nil
end
local carros = Instance.new("Folder")
carros.Name = "Cars"
carros.Parent = workspace

local function carro(id, pecas, dono, x, z)
	local def = CarCatalog.byId[id]
	local geo = CarGeometry[def.model]
	local m, seat = CarBuilder.build(def, CFrame.new(x, geo.radius + 0.3, z), nil, pecas)
	m:SetAttribute("OwnerUserId", dono)
	seat:SetAttribute("OwnerUserId", dono)
	seat.ThrottleFloat = 0
	m.Parent = carros
	return m, seat, def
end
-- A: Mistral W16 de outro jogador, escapamento quádruplo e biturbo; B: o Superbo do jogador, de fábrica
local A, sA, defA = carro("mistral_w16", { escape = "quadruplo", turbo = "biturbo", motor = "estagio2" }, 2, 0, 0)
local B, sB, defB = carro("solaris_gt", nil, 1, 30, 0)

shared = {}
local scr = Instance.new("LocalScript")
scr:SetAttribute("Teste", true)
RUNSCRIPT(L .. "StarterPlayer/StarterPlayerScripts/EfeitosCarro.lua", scr)
local K = shared.EfeitosTeste
check(K ~= nil, "ganchos de teste")
local function S() return K.estado() end
local function rodar(seg, dt, cada)
	dt = dt or 1 / 30
	local n = math.floor(seg / dt + 0.5)
	for _ = 1, n do
		if cada then cada(dt) end
		K.passo(dt)
	end
end
-- põe o carro em pos virado para yaw (graus, 0 = -Z), com velocidade v e acelerador t
local function por(m, seat, pos, yaw, v, t)
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0))
	seat.AssemblyLinearVelocity = v
	seat.ThrottleFloat = t
end
local function cA() return S().carros[A] end
local function cB() return S().carros[B] end
local function qtdMarcas() return S().marcas:tamanho() end

rodar(0.5)
check(cA() ~= nil and cB() ~= nil, "os dois carros entram")
check(cA().turbo == "biturbo" and cB().turbo == nil, "biturbo do A achado pelo TopSpeed/Torque; B de fábrica")
check(#cA().rodas == 2 and #cB().rodas == 2, "fumaça nas duas rodas de trás")
check(#cA().saidas == 4, "A: uma chama em cada uma das 4 ponteiras do quádruplo")
local naPonteira = true
for _, s in ipairs(cA().saidas) do
	if not string.find(s.att.Name, "^Saida%d$") then naPonteira = false end
end
check(naPonteira, "A: as chamas saem dos furos das ponteiras da Oficina")
check(#cB().saidas == 1, "B (Superbo de fábrica): a ponteira medida")
check(cA().remoto == true and cB().remoto == false, "de quem é cada carro")
-- a cara de cada emissor vem das tabelas do módulo (o mock guarda NumberSequence & co. como os argumentos)
local function pontos(seq)
	local out = {}
	for i, k in ipairs(seq.args[1]) do out[i] = { k.args[1], k.args[2] } end
	return out
end
local function crescente(seq)
	local ks = pontos(seq)
	for i = 2, #ks do
		if ks[i][1] <= ks[i - 1][1] then return false end
	end
	return #ks >= 2 and ks[1][1] == 0 and ks[#ks][1] == 1
end
local function igual(seq, ref, escala)
	local ks = pontos(seq)
	if #ks ~= #ref then return false end
	for i, r in ipairs(ref) do
		if not near(ks[i][1], r[1]) or not near(ks[i][2], r[2] * (escala or 1), 1e-4) then return false end
	end
	return true
end
local function faixa(nr, ref) return near(nr.args[1], ref[1]) and near(nr.args[2], ref[2]) end
do
	local sA, tB = cA().saidas[1], E.CHAMAS.estilos.biturbo.tamanho
	check(igual(sA.chama.Size, E.CHAMAS.TAMANHO, tB), "chama do biturbo: tamanho = CHAMAS.TAMANHO x tamanho do estilo")
	check(igual(sA.chama.Transparency, E.CHAMAS.TRANSPARENCIA), "chama: transparência de CHAMAS")
	check(faixa(sA.chama.Lifetime, E.CHAMAS.VIDA), "chama: vida de CHAMAS")
	check(igual(sA.nucleo.Size, E.CHAMAS.TAMANHO, tB * E.CHAMAS.NUCLEO.TAMANHO), "núcleo: menor que a chama")
	check(near(sA.nucleo.Lifetime.args[2], E.CHAMAS.VIDA[2] * E.CHAMAS.NUCLEO.VIDA), "núcleo: vida mais curta")
	check(igual(sA.clarao.Size, E.CLARAO.TAMANHO, tB) and igual(sA.clarao.Transparency, E.CLARAO.TRANSPARENCIA), "clarão: curvas de CLARAO")
	check(faixa(sA.clarao.Lifetime, E.CLARAO.VIDA) and faixa(sA.clarao.Speed, E.CLARAO.VEL), "clarão: vida e velocidade de CLARAO")
	check(igual(sA.faisca.Size, E.FAISCA.TAMANHO) and faixa(sA.faisca.Lifetime, E.FAISCA.VIDA) and faixa(sA.faisca.Speed, E.FAISCA.VEL), "faísca: de FAISCA")
	check(sA.faisca.Acceleration.Y == -E.FAISCA.GRAVIDADE and sA.faisca.Drag == E.FAISCA.ARRASTO and sA.faisca.VelocityInheritance == E.FAISCA.HERANCA, "faísca: cai, freia e herda como FAISCA manda")
	check(cA().calor ~= nil and igual(cA().calor.Size, E.CALOR.TAMANHO) and faixa(cA().calor.Lifetime, E.CALOR.VIDA), "calor: de CALOR")
	check(igual(cA().rodas[1].emissor.Transparency, E.FUMACA.TRANSPARENCIA), "fumaça: transparência de FUMACA")
	local ordem = true
	for _, e in ipairs({ sA.chama, sA.nucleo, sA.clarao, sA.faisca, cA().calor, cA().rodas[1].emissor }) do
		for _, prop in ipairs({ "Size", "Transparency", "Color" }) do
			if e[prop].args[2] == nil and not crescente(e[prop]) then ordem = false end
		end
	end
	check(ordem, "toda curva que o cliente monta vai em ordem de tempo, de 0 a 1 (senão o Roblox recusa)")
end
check(#ERRORS == 0, "nada travou em WaitForChild")
local function ligado(e) return e.Enabled == true and (e.Rate or 0) > 0 end
local algumLigado = false
for _, c in ipairs({ cA(), cB() }) do
	for _, r in ipairs(c.rodas) do if ligado(r.emissor) then algumLigado = true end end
	for _, s in ipairs(c.saidas) do if ligado(s.chama) then algumLigado = true end end
end
check(not algumLigado, "parados: nada ligado")
check(qtdMarcas() == 0, "parados: nenhuma marca")

-- atualização a no máximo 30 Hz, mesmo com o jogo a 60 quadros
do
	local antes = S().contagem.atualizacoes
	rodar(1, 1 / 60)
	local n = S().contagem.atualizacoes - antes
	check(n >= 15 and n <= 31, "atualizações por segundo: " .. n)
end

-- ===== deriva do A: em círculo, de lado 35°, a 75 studs/s =====
local rodasA = {}
local function derivaA(dt)
	local c = cA()
	c._ang = (c._ang or 0) + dt * 75 / 60
	local a = c._ang
	local pos = Vector3.new(math.cos(a) * 60 - 60, A.PrimaryPart.Position.Y, -math.sin(a) * 60)
	local direcao = Vector3.new(-math.sin(a), 0, -math.cos(a)) -- tangente (para onde vai)
	local yawVel = math.deg(math.atan2(-direcao.X, -direcao.Z))
	por(A, sA, pos, yawVel + 35, direcao * 75, 0.6)
	for _, t in ipairs({ "RL", "RR" }) do
		table.insert(rodasA, A:FindFirstChild("Wheel" .. t).Position)
	end
end
rodar(2, 1 / 30, derivaA)
do
	local c = cA()
	check(ligado(c.rodas[1].emissor) and ligado(c.rodas[2].emissor), "deriva: fumaça nas duas rodas de trás")
	check(not ligado(cB().rodas[1].emissor), "B parado continua sem fumaça")
	local n = qtdMarcas()
	print(string.format("  deriva 2 s: %d marcas, fumaça %.1f/s por roda, ângulo 35°", n, c.rodas[1].emissor.Rate))
	check(n > 10, "deriva: marcas no chão (" .. n .. ")")
	local noChao, noRastro, deitada = true, true, true
	for _, rec in ipairs(S().marcas:cada()) do
		local p = rec.parte
		if math.abs(p.Position.Y - E.MARCA.ALTURA) > 0.05 then noChao = false end
		local melhor = 1e9
		for _, w in ipairs(rodasA) do
			local dx, dz = w.X - p.Position.X, w.Z - p.Position.Z
			melhor = math.min(melhor, math.sqrt(dx * dx + dz * dz))
		end
		if melhor > E.MARCA.PASSO_MAX then noRastro = false end
		if p.Size.Z < E.MARCA.PASSO_MIN - 1e-6 or p.Size.Z > E.MARCA.PASSO_MAX + 0.5 or not near(p.Size.X, E.MARCA.LARGURA) then deitada = false end
		if p.Anchored ~= true or p.CanCollide ~= false or p.CanQuery ~= false or p.CanTouch ~= false then deitada = false end
	end
	check(noChao, "marcas encostadas no chão")
	check(noRastro, "marcas no caminho das rodas de trás")
	check(deitada, "marcas: pedaços finos, ancorados, sem colisão")
	check(raios > 0, "acha o chão com raio")
	local pasta = S().pasta
	check(pasta and pasta.Parent == workspace, "marcas numa pasta do cliente no Workspace")
end

-- ===== o anel não passa do limite numa deriva longa, e as marcas somem sozinhas =====
do
	local cap = S().orc.marcas
	rodar(30, 1 / 20, derivaA)
	check(qtdMarcas() <= cap and qtdMarcas() > cap * 0.5, "deriva longa: marcas no limite (" .. qtdMarcas() .. "/" .. cap .. ")")
	local pecas = 0
	for _, d in ipairs(S().pasta:GetChildren()) do
		if d.Name == "MarcaPneu" then pecas = pecas + 1 end
	end
	check(pecas <= cap, "peças de marca no Workspace dentro do limite (" .. pecas .. ")")
	por(A, sA, A.PrimaryPart.Position, 0, Vector3.new(0, 0, 0), 0)
	rodar(E.MARCA.VIDA + 0.5)
	check(qtdMarcas() == 0, "parou: as marcas somem em " .. E.MARCA.VIDA .. " s")
	check(not ligado(cA().rodas[1].emissor), "parou: fumaça desliga")
	local visiveis = 0
	for _, d in ipairs(S().pasta:GetChildren()) do
		if d.Name == "MarcaPneu" then visiveis = visiveis + 1 end
	end
	check(visiveis == 0, "nenhuma marca velha sobrando no Workspace")
	check(#S().livres <= cap, "peças guardadas para reaproveitar, dentro do limite")
end

-- ===== largada do B: pé no fundo saindo do lugar =====
do
	por(B, sB, Vector3.new(30, B.PrimaryPart.Position.Y, 0), 0, Vector3.new(0, 0, -3), 1)
	rodar(0.3)
	local e = cB().rodas[1].emissor
	check(ligado(e), "largada: fumaça leve")
	check(e.Rate <= E.taxaFumaca(E.LARGADA.FORCA, 1) + 1e-6, "largada: fumaça só leve")
	por(B, sB, Vector3.new(30, B.PrimaryPart.Position.Y, 0), 0, Vector3.new(0, 0, -60), 1)
	rodar(0.3)
	check(not ligado(e), "já andando: sem fumaça de largada")
	por(B, sB, Vector3.new(30, B.PrimaryPart.Position.Y, 0), 0, Vector3.new(0, 0, 0), 0)
end

-- ===== chamas: A (biturbo) e B (de fábrica) em giro alto com o pé no fundo =====
do
	local topA, topB = sA:GetAttribute("TopSpeed"), sB:GetAttribute("TopSpeed")
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -topA * 0.95), 1)
	por(B, sB, Vector3.new(30, B.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -topB * 0.95), 1)
	cam.CFrame = CFrame.new(15, 20, 260)
	rodar(0.5)
	local a, b = cA(), cB()
	local todasA = true
	for _, s in ipairs(a.saidas) do
		if not ligado(s.chama) then todasA = false end
	end
	check(todasA, "A: chama nas 4 ponteiras")
	check(ligado(b.saidas[1].chama), "B: chama na ponteira de fábrica")
	check(a.saidas[1].nucleo ~= nil and ligado(a.saidas[1].nucleo), "A (biturbo): núcleo azul ligado")
	check(b.saidas[1].nucleo == nil or not ligado(b.saidas[1].nucleo), "B (sem turbo): sem núcleo")
	print(string.format("  chamas a 95%%: biturbo %.1f/s por ponteira, de fábrica %.1f/s", a.saidas[1].chama.Rate, b.saidas[1].chama.Rate))
	check(a.saidas[1].chama.Rate > b.saidas[1].chama.Rate, "biturbo solta mais chama que o de fábrica")
	check(a.luz ~= nil and a.luz.Enabled and a.luz.Brightness > 0, "luz das chamas acesa no A")
	check(a.saidas[1].chama.LightEmission == 1, "chama brilha (LightEmission)")
	-- a chama sai da boca da ponteira, para trás
	local att = a.saidas[1].att
	local mundo = att.Parent.CFrame * att.CFrame
	check(mundo.Position.Z > A.PrimaryPart.Position.Z + 5, "a saída fica na traseira do A")
	check(a.saidas[1].chama.EmissionDirection == Enum.NormalId.Left, "a chama sai para trás (-X da ponteira)")
	-- devagar: sem chamas
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -20), 1)
	rodar(0.3)
	check(not ligado(a.saidas[1].chama), "devagar: chama apaga")
end

-- ===== estouro ao tirar o pé =====
do
	local a = cA()
	local c0 = S().contagem.estouros
	local e0 = S().contagem.estalos
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -150), 1)
	rodar(0.7)
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -150), 0)
	K.passo(1 / 60)
	check(S().contagem.estouros == c0 + 1, "tirou o pé a 150: estouro no mesmo quadro")
	check(S().contagem.estalos > e0, "carro de outro: o estalo do escapamento da Oficina também (o DriveController só faz o do próprio)")
	-- pisa e solta de novo logo: espera o intervalo
	sA.ThrottleFloat = 1
	K.passo(1 / 60)
	sA.ThrottleFloat = 0
	K.passo(1 / 60)
	check(S().contagem.estouros == c0 + 1, "intervalo entre estouros")
	rodar(0.7)
	sA.ThrottleFloat = 1
	K.passo(1 / 60)
	sA.ThrottleFloat = 0
	K.passo(1 / 60)
	check(S().contagem.estouros == c0 + 2, "depois do intervalo: estoura de novo")
	-- devagar não estoura
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -30), 1)
	rodar(0.7)
	sA.ThrottleFloat = 0
	K.passo(1 / 60)
	check(S().contagem.estouros == c0 + 2, "devagar: sem estouro")
	-- o próprio carro (B): estouro sim, estalo não (é o DriveController que solta)
	local e1 = S().contagem.estalos
	por(B, sB, Vector3.new(30, B.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -120), 1)
	rodar(0.7)
	sB.ThrottleFloat = 0
	K.passo(1 / 60)
	check(S().contagem.estouros == c0 + 3, "o próprio carro também estoura")
	-- o próprio carro com o escapamento da Oficina: o estalo fica com o DriveController
	local C, sC = carro("pontis_g8", { escape = "duplo" }, 1, -30, 200)
	rodar(0.3)
	check(S().carros[C] ~= nil and #S().carros[C].estalos == 2, "C: os estalos do escapamento achados")
	por(C, sC, Vector3.new(-30, C.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, -120), 1)
	rodar(0.7)
	sC.ThrottleFloat = 0
	K.passo(1 / 60)
	check(S().contagem.estouros == c0 + 4, "C estoura")
	check(S().contagem.estalos == e1, "o estalo do próprio carro fica com o DriveController (não dobra)")
	C:Destroy()
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, 0), 0)
	por(B, sB, Vector3.new(30, B.PrimaryPart.Position.Y, 200), 0, Vector3.new(0, 0, 0), 0)
	rodar(0.3)
end

-- ===== alcance: longe da câmera, nada =====
do
	cam.CFrame = CFrame.new(0, 20, 200 + E.orcamento("alto").alcance + 60)
	local m0 = S().contagem.marcas
	local raios0 = raios
	local function longe(dt)
		local c = cA()
		c._z = (c._z or 200) - dt * 80
		por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, c._z), 40, Vector3.new(0, 0, -80), 1) -- 40° de lado
	end
	rodar(1, 1 / 30, longe)
	local a = cA()
	check(not a.ativo, "A longe: fora dos ativos")
	check(not ligado(a.rodas[1].emissor) and not ligado(a.saidas[1].chama), "A longe: fumaça e chamas desligadas")
	check(S().contagem.marcas == m0, "A longe: nenhuma marca nova")
	check(raios == raios0, "A longe: nenhum raio gasto")
	cam.CFrame = CFrame.new(0, 20, 120)
	rodar(0.5, 1 / 30, longe)
	check(cA().ativo and ligado(cA().rodas[1].emissor), "voltou para perto: fumaça de novo")
	por(A, sA, A.PrimaryPart.Position, 0, Vector3.new(0, 0, 0), 0)
	rodar(0.2)
end

-- ===== nível de gráficos (atributo "Graficos") =====
do
	check(S().orc.nivel == "alto", "começa no nível do atributo (alto)")
	local function derivaPerto(dt)
		local c = cA()
		c._z2 = (c._z2 or 100) - dt * 80
		por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, c._z2), 40, Vector3.new(0, 0, -80), 1)
		cam.CFrame = CFrame.new(0, 20, c._z2 + 40)
	end
	-- a SavedQualityLevel do Roblox não manda mais aqui (quem lê é o Graficos.client)
	qualidade.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
	rodar(2.2, 1 / 30, derivaPerto)
	check(S().orc.nivel == "alto" and ligado(cA().rodas[1].emissor), "qualidade do Roblox sozinha não muda o orçamento")
	-- baixo
	graficos("baixo")
	local o = S().orc
	local B = E.orcamento("baixo")
	check(o.nivel == "baixo" and o.marcas == B.marcas and S().marcas.cap == B.marcas, "baixo: anel das marcas encolhe na hora")
	check(#S().livres <= B.marcas, "baixo: peças guardadas dentro do limite")
	local n0 = S().contagem.atualizacoes
	rodar(1, 1 / 60, derivaPerto)
	local hz = S().contagem.atualizacoes - n0
	check(hz >= B.hz - 1 and hz <= B.hz + 1, "baixo: " .. hz .. " atualizações em 1 s (~" .. B.hz .. ")")
	local r = cA().rodas[1].emissor
	check(ligado(r) and r.Rate <= E.taxaFumaca(1, B.escala) + 1e-6, "baixo: fumaça mais rala")
	check(near(r.Lifetime.args[2], B.vida[2]) and near(r.Lifetime.args[1], B.vida[1]), "baixo: nuvem vive menos")
	local tam = pontos(r.Size)
	check(tam[#tam][2] <= B.fumacaFim + 1e-6, "baixo: nuvem termina com até " .. B.fumacaFim .. " studs (" .. tam[#tam][2] .. ")")
	-- chamas a fundo com biturbo no baixo: sem núcleo azul, sem calor, sem luz
	local function fundoPerto(dt)
		local c = cA()
		c._z2 = (c._z2 or 100) - dt * defA.topSpeed * 0.93
		por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, c._z2), 0, Vector3.new(0, 0, -defA.topSpeed * 0.93), 1)
		cam.CFrame = CFrame.new(0, 20, c._z2 + 40)
	end
	rodar(0.5, 1 / 30, fundoPerto)
	local s1 = cA().saidas[1]
	check(ligado(s1.chama), "baixo: chamas continuam")
	check(not ligado(s1.nucleo) and not ligado(cA().calor) and (cA().luz == nil or not cA().luz.Enabled), "baixo: sem núcleo azul, calor nem luz")
	-- só os carros mais perto (carros) e o alcance do baixo
	check(#S().ativos <= B.carros, "baixo: no máximo " .. B.carros .. " carros com efeito")
	-- médio
	graficos("medio")
	rodar(0.5, 1 / 30, fundoPerto)
	check(S().orc.nivel == "medio" and S().marcas.cap == E.orcamento("medio").marcas, "médio: orçamento do meio")
	check(ligado(cA().saidas[1].nucleo) and not ligado(cA().calor), "médio: núcleo azul de volta, sem calor")
	-- alto de novo
	graficos("alto")
	rodar(0.5, 1 / 30, fundoPerto)
	check(S().orc.nivel == "alto" and ligado(cA().calor) and cA().luz.Enabled, "alto: calor e luz de volta")
	check(near(cA().rodas[1].emissor.Lifetime.args[2], E.FUMACA.VIDA_MAX), "alto: nuvem com a vida de sempre")
	-- as tabelas da atualização são as mesmas a cada vez (nada novo por atualização)
	local t1 = K.tabelas()
	rodar(0.3, 1 / 30, fundoPerto)
	local t2 = K.tabelas()
	check(t1.vistos == t2.vistos and t1.perto == t2.perto and t1.pool == t2.pool and t1.escolhidos == t2.escolhidos, "tabelas reaproveitadas")
	local ref = t2.pool[1]
	rodar(0.3, 1 / 30, fundoPerto)
	check(K.tabelas().pool[1] == ref, "itens do pool reaproveitados")
	qualidade.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel10
	por(A, sA, Vector3.new(0, A.PrimaryPart.Position.Y, 100), 0, Vector3.new(0, 0, 0), 0)
	rodar(0.3)
end

-- ===== textura recusada/em moderação: troca pela do Roblox sem quebrar =====
do
	local t = S().texturas
	local ids = {}
	for _, v in pairs(t) do ids[v] = true end
	K.falharTexturas(ids)
	local t2 = S().texturas
	check(t2.fumaca == E.TEXTURAS_RESERVA.fumaca and t2.chama == E.TEXTURAS_RESERVA.chama, "texturas trocadas pelas do Roblox")
	check(cA().rodas[1].emissor.Texture == E.TEXTURAS_RESERVA.fumaca and cA().saidas[1].chama.Texture == E.TEXTURAS_RESERVA.chama, "emissores já com a textura nova")
end

-- ===== Edição VIP: o dono sai da Vitrine VIP dirigindo (o carro vai para Workspace.Cars como os outros) =====
do
	cam.CFrame = CFrame.new(-60, 20, 160)
	-- o da vitrine (Workspace.VitrineVIP) é exposição: parado, girando no giratório, sem efeito nenhum
	local vitrine = Instance.new("Folder")
	vitrine.Name = "VitrineVIP"
	vitrine.Parent = workspace
	local defV = CarCatalog.byId.corvo_gtr_vip
	local geoV = CarGeometry[defV.model]
	local exposto = CarBuilder.build(defV, CFrame.new(-90, geoV.radius + 0.3, 120), nil, nil)
	exposto.Parent = vitrine
	local V, sV = carro("corvo_gtr_vip", nil, 1, -60, 120)
	rodar(0.3)
	local v = S().carros[V]
	check(defV.vip == true and sV:GetAttribute("CarId") == "corvo_gtr_vip", "V: a Edição VIP de verdade (Vulpes GT-S VIP)")
	check(v ~= nil and v.pronto, "V: o carro VIP do jogador entra nos efeitos")
	check(S().carros[exposto] == nil, "o carro da Vitrine VIP (exposição) fica de fora")
	check(v.remoto == false and v.turbo == nil and v.top == sV:GetAttribute("TopSpeed"), "V: do próprio jogador, de fábrica, velocidade máxima do VIP")
	check(#v.rodas == 2 and #v.saidas == 2, "V: fumaça nas rodas de trás e as duas saídas do Vulpes")
	local function derivaV(dt)
		v._z = (v._z or 120) - dt * 75
		por(V, sV, Vector3.new(-60, V.PrimaryPart.Position.Y, v._z), 35, Vector3.new(0, 0, -75), 0.6)
		cam.CFrame = CFrame.new(-60, 20, v._z + 40)
	end
	local m0 = S().contagem.marcas
	rodar(0.6, 1 / 30, derivaV)
	check(ligado(v.rodas[1].emissor) and ligado(v.rodas[2].emissor) and S().contagem.marcas > m0, "V: deriva com fumaça e marca")
	local topV = sV:GetAttribute("TopSpeed")
	check(topV > CarCatalog.byId.corvo_gtr.topSpeed, "V: mais rápido que o carro de base")
	por(V, sV, Vector3.new(-60, V.PrimaryPart.Position.Y, v._z), 0, Vector3.new(0, 0, -topV * 0.95), 1)
	rodar(0.5)
	check(ligado(v.saidas[1].chama) and ligado(v.saidas[2].chama), "V: chamas no pé no fundo perto da máxima do VIP")
	por(V, sV, V.PrimaryPart.Position, 0, Vector3.new(0, 0, 0), 0)
	V:Destroy()
	vitrine:Destroy()
	rodar(0.2)
	check(S().carros[V] == nil and S().carros[exposto] == nil, "V guardado: estado apagado")
	cam.CFrame = CFrame.new(0, 20, 150)
end

-- ===== limpeza: o carro some (guardar, sair do jogo, streaming) =====
do
	local criados = cA().criados
	check(#criados > 0, "o cliente sabe o que criou no carro")
	A:Destroy()
	rodar(0.2)
	check(S().carros[A] == nil, "carro removido: estado apagado")
	local soltos = true
	for _, inst in ipairs(criados) do
		if inst.Parent ~= nil then soltos = false end
	end
	check(soltos, "carro removido: emissores, luz e pontos criados destruídos")
	local ativos = S().ativos
	local aindaAtivo = false
	for _, c in ipairs(ativos) do if c.modelo == A then aindaAtivo = true end end
	check(not aindaAtivo, "carro removido: fora dos ativos")
	-- carro novo do mesmo jogador (trocou peça na Oficina): entra de novo
	cam.CFrame = CFrame.new(0, 20, 150)
	local A2 = carro("mistral_w16", { turbo = "turbo" }, 2, 0, 100)
	rodar(0.2)
	check(S().carros[A2] ~= nil and S().carros[A2].turbo == "turbo", "carro remontado entra com o turbo novo")
	check(#S().carros[A2].saidas == 2, "sem escapamento da Oficina: as saídas medidas")
	-- todos somem: nenhum erro, nada sobrando
	A2:Destroy()
	B:Destroy()
	rodar(0.2)
	local n = 0
	for _ in pairs(S().carros) do n = n + 1 end
	check(n == 0, "sem carros: nada guardado")
	check(#ERRORS == 0, "sem erros")
end

print(string.format("%d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")
