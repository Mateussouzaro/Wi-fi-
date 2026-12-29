-- LASTBUS-GENTE: contas puras dos sobreviventes: quem aparece, falas, caminho a pé, banco, comida, conversa, final e os movimentos do corpo.
dofile("tests/comum.lua")
local C = require(SHARED.Config)
local D, R, G = require(SHARED.GenteDados), require(SHARED.GenteRegra), require(SHARED.GenteCorpo)
local O, Rota, Kit = require(SHARED.OnibusDados), require(SHARED.Rota), require(SHARED.KitDados)

-- dados completos: ninguém fica sem fala, sem modelo ou sem parada em que apareça
local falta, longa = {}, {}
for _, id in ipairs(D.ORDEM) do
	local d = D.GENTE[id]
	for campo, max in pairs({ ola = 130, pista = 90, diz = 34, conta = 130, vem = 90, nao = 90, revista = 110, fome = 90, desce = 90, ficou = 60, nome = 14, quem = 40 }) do
		if type(d[campo]) ~= "string" or d[campo] == "" then table.insert(falta, id .. "." .. campo) elseif utf8.len(d[campo]) > max then table.insert(longa, id .. "." .. campo) end
	end
	if #d.ajuda < 2 or #d.papo < 2 then table.insert(falta, id .. ".ajuda") end
	if not Kit[d.peca] then table.insert(falta, id .. ".peca") end
	local tem = 0
	for lugar in pairs(d.onde) do tem = tem + #Rota.pontosCom(lugar .. ".Gente") end
	if tem == 0 then table.insert(falta, id .. ".onde") end
	if not d.bicho and not C.GENTE.TRAZ[id] and id ~= "nunes" then table.insert(falta, id .. ".traz") end
end
local contados = 0
for _ in pairs(D.GENTE) do contados = contados + 1 end
check(#falta == 0 and contados == #D.ORDEM, "todo sobrevivente tem falas, modelo e lugar (" .. table.concat(falta, ", ") .. ")")
check(#longa == 0, "as falas cabem no painel (" .. table.concat(longa, ", ") .. ")")
check(D.GENTE.valdo.flagra ~= nil and D.GENTE.nunes.flagra ~= nil and D.GENTE.nunes.depois ~= nil, "quem esconde alguma coisa tem o que confessar")

-- quem aparece: sorteio com semente, sem repetir, cada um no lugar dele
local function pontos(l) return #Rota.pontosCom(l .. ".Gente") end
local function corre(semente, n, quer)
	return R.escolhe(RNG(semente), { "mercado", "oficina" }, {}, n, quer, pontos)
end
local igual, repete, errado, vistos = true, 0, 0, {}
for s = 1, 200 do
	local a, b = corre(s, 3), corre(s, 3)
	local ja, lugarPonto = {}, {}
	if #a ~= 3 then errado = errado + 1 end
	for i, k in ipairs(a) do
		if k.id ~= b[i].id or k.ponto ~= b[i].ponto then igual = false end
		local chave = k.lugar .. k.ponto
		if ja[k.id] or lugarPonto[chave] then repete = repete + 1 end
		ja[k.id], lugarPonto[chave], vistos[k.id] = true, true, (vistos[k.id] or 0) + 1
		if not D.GENTE[k.id].onde[k.lugar] or k.id == "tiao" and k.lugar ~= "oficina" or #Rota.pontos(k.lugar .. ".Gente" .. k.ponto) ~= 1 then errado = errado + 1 end
	end
end
check(igual and repete == 0 and errado == 0, string.format("sorteio repete com a mesma semente, sem gente nem ponto em dobro (%d, %d)", repete, errado))
check(vistos.zefa and vistos.valdo and vistos.tiao and vistos.caramelo and not vistos.bento, "na cidade aparecem os da cidade")
local bento = 0
for s = 1, 40 do
	for _, k in ipairs(R.escolhe(RNG(s), { "fazenda" }, {}, 2, { bento = true }, pontos)) do if k.id == "bento" then bento = bento + 1 end end
end
check(bento == 40, "com a avó a bordo, o Bento está sempre na parada seguinte (" .. bento .. " de 40)")
check(#R.escolhe(function() return 0.5 end, { "fazenda" }, { bento = true, socorro = true, abdias = true, nunes = true, iris = true, genival = true }, 2, nil, pontos) == 0, "ninguém aparece duas vezes na mesma viagem")

-- lugares no ônibus
check(R.vagas(1, 0, 6) == 6 and R.vagas(12, 0, 6) == 6 and R.vagas(12, 6, 6) == 0 and R.vagas(16, 1, 6) == 2, "com 12 jogadores ainda cabem 6 e ninguém perde o banco")
local unicos, n = {}, 0
for _, b in ipairs(R.BANCOS) do if O.ASSENTOS[b] and not O.ASSENTOS[b].posto and not unicos[b] then unicos[b], n = true, n + 1 end end
check(n == #O.ORDEM_ASSENTOS and n == #R.BANCOS, "a lista de bancos cobre todos os de passageiro e nenhum posto de trabalho")
check(R.banco(function(b) return b == "Fundo2" end) == R.BANCOS[2] and R.banco(function() return true end) == nil, "pula banco ocupado")
local fora, sobe = 0, 0
for _, porta in ipairs({ "F", "T" }) do
	for _, b in ipairs({ "Fundo1", "Fundo5", "Assento1", "Assento8", "Assento11", "chao" }) do
		local c = R.porDentro(porta, b ~= "chao" and b or nil)
		for d = 0, c.comp, 0.25 do
			local x, y, z = R.em(c, d)
			local fim = c.comp - c.ate[#c - (z > 17.4 and 2 or 1)]
			if x < 2.9 and d < c.comp - fim - 0.1 and z < 17.5 and not O.dentro(x, z) then fora = fora + 1 end
			if x < 3 and math.abs(y - O.PISO) > 1.2 then sobe = sobe + 1 end
		end
	end
end
check(fora == 0 and sobe == 0, string.format("da porta ao banco a pessoa anda só pelo corredor, com o pé no piso (%d, %d)", fora, sobe))

-- comida
local tem = { comida = true, agua = true }
local function ve(k) return tem[k] == true end
check(R.refeicao(1, ve) == "comida" and R.refeicao(2, ve) == "agua", "uma vez come, na outra bebe")
tem.pratos, tem.filtro = true, true
check(R.refeicao(1, ve) == "pratos" and R.refeicao(2, ve) == "filtro" and R.refeicao(1, function() return false end) == nil, "prato pronto e filtro vêm antes do estoque")

-- café: correr cansa menos
local S = require(SHARED.SobrevivenciaRegra)
local normal, cafe = S.novo(C.VIDA), S.novo(C.VIDA)
S.passo(normal, 4, { correndo = true }, C.VIDA)
S.passo(cafe, 4, { correndo = true, folego = C.GENTE.CAFE.GASTA }, C.VIDA)
check(near((100 - cafe.energia) / (100 - normal.energia), C.GENTE.CAFE.GASTA, 1e-6), "com café, correr cansa " .. math.floor(C.GENTE.CAFE.GASTA * 100) .. "% do normal")

-- pegadas: laços somem e o caminho de volta é por onde se andou
local t = {}
for _, p in ipairs({ { 0, 0 }, { 3, 0 }, { 6, 0 }, { 9, 0 }, { 12, 0 }, { 12, 6 }, { 7.5, 6 }, { 7.5, -6 }, { 7.5, -12 } }) do R.marca(t, p[1], 0, p[2]) end
local cruzou = false
for _, p in ipairs(t) do if p[1] > 9.1 then cruzou = true end end
check(not cruzou and near(t[#t][3], -12) and near(t[1][1], 0), "a volta que cruzou o próprio caminho é apagada")
local muro = function(a, b) return not (math.min(a[3], b[3]) < 5 and math.max(a[3], b[3]) > 5 and (a[1] + (b[1] - a[1]) * (5 - a[3]) / (b[3] - a[3])) < 20) end -- parede em z = 5 até x = 20
local pg = {}
for _, p in ipairs({ { 2, 0 }, { 12, 0 }, { 23, 0 }, { 23, 9 }, { 12, 10 }, { 3, 10 } }) do
	local u = pg[#pg]
	if u then for k = 1, 5 do R.marca(pg, u[1] + (p[1] - u[1]) * k / 5, 0, u[3] + (p[2] - u[3]) * k / 5) end else R.marca(pg, p[1], 0, p[2]) end
end
local cam = R.caminho({ 1, 0, 10 }, { 1, 0, 0 }, pg, muro)
local passou = 0
for i = 2, #cam do if not muro(cam[i - 1], cam[i]) then passou = passou + 1 end end
check(passou == 0 and #cam <= 6 and cam.comp > 40 and cam.comp < 56, string.format("contorna a parede pelas pegadas, sem zigue-zague (%d pontos, %.0f studs)", #cam, cam.comp))
check(#R.caminho({ 0, 0, 0 }, { 9, 0, 0 }, pg, function() return true end) == 2, "com a frente livre vai reto")
local le = R.le(R.escreve(cam))
check(#le == #cam and math.abs(le.comp - cam.comp) < 0.6 and R.le("") == nil, "o caminho chega inteiro aos aparelhos")
local x, _, z, giro, chegou = R.em(R.mede({ { 0, 0, 0 }, { 10, 0, 0 } }), 4)
check(near(x, 4) and near(z, 0) and near(math.deg(giro), -90, 1e-3) and not chegou, "anda olhando para onde vai")

-- conversa
local function ops(q, eu) return table.concat(R.opcoes(q, eu), ",") end
check(ops({ id = "zefa", estado = "espera" }, {}) == "vem,revista,nao", "na parada: convidar, revistar ou deixar")
check(ops({ id = "zefa", estado = "bordo" }, {}) == "revista,fecha" and ops({ id = "zefa", estado = "bordo" }, { manda = true, parado = true }) == "revista,desce,fecha", "só quem dirige ou convidou pede para descer, e parado")
check(ops({ id = "valdo", estado = "bordo", flagra = true }, { sucata = true }) == "troca,fecha" and ops({ id = "caramelo", estado = "bordo" }, { carinho = true }) == "carinho,fecha", "Valdo troca depois de pego; Caramelo quer carinho")
check(R.ficha("nunes", true).nome == "Nunes" and R.ficha("nunes").nome == "Cabo Nunes", "o cabo perde a patente quando confessa")
check(R.desfecho({}) == nil and string.find(R.desfecho({ "bento", "zefa", "iris" }), "bolo") and string.find(R.desfecho({ "iris" }), "Íris") and string.find(R.desfecho({ "iris", "tiao" }), "2 sobreviventes"), "a frase do final muda com quem chegou")

-- corpo: a sola fica no chão, não escorrega e o quadril encosta no banco
local afunda, desliza, banco = 0, 0, 0
for _, id in ipairs(D.ORDEM) do
	local d = D.GENTE[id]
	if not d.bicho then
		local c = G.novo(Kit[d.peca].p, d.esc)
		local v = C.GENTE.ANDA
		local pe = function(q, lado) return q[lado] * Vector3.new(c.onde[lado].X, 0, 0.24 * d.esc) end
		local passo, antes = G.passada(c, v), nil
		for k = 0, 120 do
			local giros, pulo = G.anda(c, k / 120 * 2 * math.pi, v)
			local q = G.quadros(c, giros, pulo)
			local menor = 1e9
			for _, lado in ipairs({ "PeE", "PeD" }) do
				for _, zz in ipairs({ 0.24, -0.58 }) do menor = math.min(menor, (q[lado] * Vector3.new(c.onde[lado].X, 0, zz * d.esc)).Y) end
			end
			if menor < -1e-3 or menor > 0.25 then afunda = afunda + 1 end
		end
		check(passo > 0.5 and passo < 2.2, string.format("%s: %.1f passos por segundo correndo", id, v * passo / math.pi))
		local s = G.quadros(c, G.sentado(0))
		local y = G.noBanco(c, 5.4)
		local coxa = (s.CoxaE * c.onde.CoxaE).Y + y - 0.33 * d.esc
		local joelho = s.PernaE * c.onde.PernaE
		if math.abs(coxa - 5.4) > 0.02 or joelho.Z > -0.7 * d.esc or math.abs(joelho.Y - c.onde.CoxaE.Y) > 0.25 then banco = banco + 1 end
	end
end
check(afunda == 0, "correndo, o pé não afunda nem flutua (" .. afunda .. ")")
check(banco == 0, "sentados, o quadril encosta no banco e o joelho vai para a frente (" .. banco .. ")")
local zefa = G.novo(Kit.gente_zefa.p, D.GENTE.zefa.esc)
local parada = G.quadros(zefa, {})
local torto = 0
for _, m in pairs(parada) do if (m.Position).Magnitude > 1e-5 then torto = torto + 1 end end
check(torto == 0, "sem giro nenhum, cada peça fica onde foi modelada")
local mao = G.quadros(zefa, G.acena(0)).MaoD * zefa.onde.MaoD
check(mao.Y > zefa.onde.Cabeca.Y + 0.4, "acenando, a mão passa da cabeça")
check(G.olha(zefa, Vector3.new(0, 4.5, 9)) == nil and G.olha(zefa, Vector3.new(-6, 4.5, -6)) ~= nil, "olha para quem está na frente, não gira a cabeça para trás")
local dog = G.cachorro(Kit.gente_caramelo.p, "deita", { t = 0 })
check(dog.Tronco.Y < -0.6 and dog.Cabeca and dog.Rabo and dog.Perna4, "o Caramelo deita")
FIM()
