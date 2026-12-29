-- LASTBUS-SALAS: as regras das salas do terminal, sem mundo: criar, entrar, código, amigos, tirar, passar a vez, contagem, viagem e volta.
dofile("tests/comum.lua")
local C, R, Modo = require(SHARED.Config).SALAS, require(SHARED.SalasRegra), require(SHARED.Modo)
local Textos = require(SHARED.Textos)
local ANA, BIA, CAIO, DUDA = 11, 22, 33, 44
local function sala(tam, amigos, dono)
	local s = R.nova(1)
	assert(R.criar(s, dono or ANA, tam or 4, amigos, 4821, 0, C))
	return s
end
--- o motivo de toda recusa precisa existir em português
local function recusa(msg, quero, ok, motivo)
	check(ok == false and motivo == quero and Textos.SALAS[motivo] ~= nil, msg .. " (veio " .. tostring(motivo) .. ")")
end

-- modo do servidor
check(Modo.detectar({ privado = "", dono = 0 }) == "TERMINAL", "servidor público é o terminal")
check(Modo.detectar({ privado = "abc", dono = 0 }) == "VIAGEM", "servidor reservado é a viagem")
check(Modo.detectar({ privado = "abc", dono = 77 }) == "TERMINAL", "servidor privado comprado por alguém é um terminal só dos amigos dele")
check(Modo.detectar({ privado = "", dono = 0, forcado = "VIAGEM" }) == "VIAGEM" and Modo.detectar({ privado = "", forcado = "outro" }) == "TERMINAL", "só modo conhecido força")

-- criar: de 1 a 12
do
	for n = 1, 12 do
		local s = R.nova(1)
		check(R.criar(s, ANA, n, false, 1000, 0, C) and s.tam == n and R.dono(s) == ANA, "cria sala de " .. n)
	end
	for _, n in ipairs({ 0, 13, 2.5, -1, 0 / 0, "4", false }) do
		local s = R.nova(1)
		recusa("tamanho " .. tostring(n) .. " não existe", "invalido", R.criar(s, ANA, n, false, 1000, 0, C))
		check(s.estado == "VAZIA" and #s.ids == 0, "recusa não deixa nada para trás")
	end
	recusa("plataforma ocupada", "ocupada", R.criar(sala(), BIA, 4, false, 1, 0, C))
end

-- entrar
do
	local s = sala(3)
	recusa("quem já está não entra duas vezes", "ja", R.entrar(s, ANA, nil, 0, C))
	check(R.entrar(s, BIA, nil, 0, C) and #s.ids == 2 and s.estado == "ABERTA", "sala aberta recebe qualquer um")
	check(R.entrar(s, CAIO, nil, 1, C) and s.estado == "SAINDO" and s.fim == 1 + C.CHEIA, "lotou: a contagem começa sozinha")
	recusa("cheia", "cheia", R.entrar(s, DUDA, nil, 1, C))
	recusa("vazia", "vazia", R.entrar(R.nova(2), DUDA, nil, 1, C))
end

-- só amigos
do
	local s = sala(4, true)
	recusa("estranho em sala de amigos", "amigos", R.entrar(s, BIA, { amigo = false }, 0, C))
	recusa("código errado", "amigos", R.entrar(s, BIA, { codigo = 4822 }, 0, C))
	check(R.entrar(s, BIA, { amigo = true }, 0, C), "amigo do anfitrião entra")
	check(R.entrar(s, CAIO, { codigo = 4821 }, 0, C), "quem tem o código entra")
	s.codigo = nil
	recusa("sala sem código não abre para quem não digitou nada", "amigos", R.entrar(s, DUDA, {}, 0, C))
end

-- sair e herdar a sala
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	R.entrar(s, CAIO, nil, 0, C)
	local ok, _, novo = R.sair(s, ANA, false, 9)
	check(ok and novo == BIA and R.dono(s) == BIA and s.visto == 9, "o anfitrião saiu: o próximo assume")
	check(select(3, R.sair(s, CAIO, false, 9)) == nil and #s.ids == 1, "convidado saiu: o anfitrião continua")
	check(R.sair(s, BIA, false, 9) and s.estado == "VAZIA" and s.codigo == nil and s.tam == 0, "último saiu: a plataforma fica livre")
	recusa("quem não está não sai", "nenhuma", R.sair(s, BIA, false, 9))
	check(R.criar(s, DUDA, 2, true, 5000, 9, C) and s.amigos and #s.ids == 1, "e serve para outra turma")
end

-- até onde a turma vai
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	check(s.trajeto == C.TRAJETO and R.resumo(s).Trajeto == C.TRAJETO, "a sala já nasce com destino")
	check(R.trajeto(s, ANA, "curta", 1, C) and R.resumo(s).Trajeto == "curta", "o anfitrião troca")
	check(R.lerDados(R.dados(s, s.ids), C.MAX).trajeto == "curta", "e a bagagem leva o destino")
	recusa("convidado não troca o destino", "dono", R.trajeto(s, BIA, "longa", 1, C))
	recusa("destino que não existe", "invalido", R.trajeto(s, ANA, "lua", 1, C))
	R.partir(s, ANA, 1, C)
	recusa("nem na contagem", "saindo", R.trajeto(s, ANA, "longa", 1, C))
	for _, id in ipairs(C.TRAJETOS) do check(require(SHARED.Config).VIAGENS[id] ~= nil, "destino com números: " .. id) end
	check(R.lerDados({ jogadores = { 1 }, trajeto = 5 }, C.MAX).trajeto == nil, "destino torto na bagagem não passa")
	R.sair(s, ANA, false, 9)
	R.sair(s, BIA, false, 9)
	check(s.trajeto == nil and R.resumo(s).Trajeto == "", "sala vazia não tem destino")
end

-- só o anfitrião manda
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	for nome, fn in pairs({ tamanho = function() return R.tamanho(s, BIA, 6, 0, C) end, privada = function() return R.privada(s, BIA, true, 0) end, tirar = function() return R.tirar(s, BIA, ANA, 0) end,
		partir = function() return R.partir(s, BIA, 0, C) end, cancelar = function() return R.cancelar(s, BIA, 0) end }) do
		recusa("convidado não usa " .. nome, "dono", fn())
	end
	check(R.tamanho(s, ANA, 12, 0, C) and s.tam == 12, "aumenta até 12")
	recusa("menor que a turma", "gente", R.tamanho(s, ANA, 1, 0, C))
	check(R.tamanho(s, ANA, 2, 0, C) and s.estado == "ABERTA" and #R.passo(s, 20, C) == 0 and s.estado == "ABERTA", "diminuir até lotar não põe o ônibus na estrada")
	check(R.privada(s, ANA, true, 0) and s.amigos, "fecha para amigos")
end

-- tirar alguém
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	check(R.tirar(s, ANA, BIA, 0) and not R.tem(s, BIA), "tirou")
	recusa("quem foi tirado não volta", "fora", R.entrar(s, BIA, { codigo = 4821 }, 0, C))
	recusa("o anfitrião não tira a si mesmo", "nenhuma", R.tirar(s, ANA, ANA, 0))
	R.sair(s, ANA, false, 0)
	R.criar(s, CAIO, 4, false, 1234, 0, C)
	check(R.entrar(s, BIA, nil, 0, C), "em outra turma ela pode")
end

-- partida
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	check(R.partir(s, ANA, 10, C) and s.estado == "SAINDO" and s.fim == 10 + C.CONTAGEM, "o anfitrião manda partir")
	recusa("não muda a sala com o ônibus saindo", "saindo", R.tamanho(s, ANA, 6, 10, C))
	check(#R.passo(s, 10 + C.CONTAGEM - 0.1, C) == 0, "ainda na contagem")
	check(R.cancelar(s, ANA, 12) and s.estado == "ABERTA" and #R.passo(s, 40, C) == 0, "cancelou: fica")
	R.partir(s, ANA, 50, C)
	check(R.entrar(s, CAIO, nil, 51, C) and s.estado == "SAINDO", "quem corre ainda pega o ônibus")
	R.sair(s, CAIO, false, 52)
	check(s.estado == "ABERTA" and s.fim == nil, "alguém desistiu na contagem: ela para")
	R.partir(s, ANA, 60, C)
	local ev = R.passo(s, 60 + C.CONTAGEM, C)
	check(#ev == 1 and ev[1].tipo == "viajar" and #ev[1].ids == 2 and s.estado == "VIAJANDO", "viajou com os dois")
	recusa("ônibus que saiu não abre a porta", "saiu", R.entrar(s, CAIO, nil, 66, C))
	recusa("nem deixa descer", "saiu", R.sair(s, ANA, false, 66))
	check(R.sair(s, ANA, true, 67) and s.estado == "VIAJANDO", "um já foi")
	check(R.sair(s, BIA, true, 68) and s.estado == "VAZIA", "foram todos: plataforma livre")
end

-- lotou, cancelou, alguém trocou: conta de novo
do
	local s = sala(2)
	R.entrar(s, BIA, nil, 0, C)
	check(s.estado == "SAINDO", "lotou")
	R.cancelar(s, ANA, 1)
	check(s.estado == "ABERTA" and #R.passo(s, 30, C) == 0, "cancelada com a sala cheia não recomeça sozinha")
	R.sair(s, BIA, false, 31)
	R.entrar(s, CAIO, nil, 32, C)
	check(s.estado == "SAINDO" and s.fim == 32 + C.CHEIA, "entrou outra pessoa: conta de novo")
end

-- sozinho
do
	local s = sala(1)
	check(s.estado == "SAINDO" and s.fim == C.JA, "sala de uma pessoa sai quase na hora")
end

-- o Roblox não levou
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	R.partir(s, ANA, 0, C)
	R.passo(s, 5, C)
	check(#R.passo(s, 5 + C.TRAVA - 1, C) == 0, "espera o Roblox")
	local ev = R.passo(s, 5 + C.TRAVA, C)
	check(ev[1].tipo == "falhou" and #ev[1].ids == 2 and s.estado == "ABERTA" and #s.ids == 2, "demorou demais: a turma continua na sala")
	check(s.segura and #R.passo(s, 90, C) == 0, "e não tenta sozinha para sempre")
	R.partir(s, ANA, 91, C)
	R.passo(s, 96, C)
	R.sair(s, ANA, true, 97)
	check(R.falhou(s, 98) and R.dono(s) == BIA, "falhou depois de levar um: quem ficou assume")
	check(R.falhou(s, 98) == false, "só falha quem estava viajando")
end

-- anfitrião parado
do
	local s = sala(4)
	check(#R.passo(s, C.PARADO + 1, C) == 0, "sozinho pode esperar o quanto quiser")
	R.entrar(s, BIA, nil, C.PARADO + 1, C)
	local ev = R.passo(s, C.PARADO + 2, C)
	check(ev[1] and ev[1].tipo == "dono" and ev[1].uid == BIA and ev[1].antes == ANA and #s.ids == 2, "com gente esperando a vez passa, e ele continua na sala")
	check(#R.passo(s, C.PARADO + 3, C) == 0, "e a nova anfitriã tem o tempo dela")
end

-- o que todo mundo vê
do
	local s = sala(6, true)
	R.entrar(s, BIA, { codigo = 4821 }, 0, C)
	local q = R.resumo(s)
	check(q.Estado == "ABERTA" and q.N == 2 and q.Tam == 6 and q.Dono == ANA and q.Amigos and q.Ids == "11,22", "resumo da sala")
	for k, v in pairs(q) do check(tostring(v) ~= "4821", "o código não aparece em " .. k) end
end

-- códigos
do
	local salas = {}
	for i = 1, 40 do salas[i] = { codigo = R.codigo(salas, function() return 0.99999 end) } end
	local visto, bom = {}, true
	for _, s in ipairs(salas) do
		bom = bom and not visto[s.codigo] and R.lerCodigo(s.codigo) == s.codigo
		visto[s.codigo] = true
	end
	check(bom, "quarenta salas, quarenta códigos de quatro algarismos")
	check(R.codigo({}, function() return 0 end) == 1000 and R.lerCodigo("48 21") == 4821 and R.lerCodigo("4821") == 4821, "lê o que foi digitado")
	for _, v in ipairs({ "", "482", "48211", "abc", 999, 10000, 4821.5, false, {} }) do check(R.lerCodigo(v) == nil, "não é código: " .. tostring(v)) end
end

-- bagagem
do
	local s = sala(4)
	R.entrar(s, BIA, nil, 0, C)
	local d = R.lerDados(R.dados(s, s.ids), C.MAX)
	check(d and #d.jogadores == 2 and d.jogadores[2] == BIA, "a turma chega do outro lado")
	local muitos = {}
	for i = 1, 13 do muitos[i] = i end
	for nome, v in pairs({ nada = false, texto = "x", vazia = { jogadores = {} }, treze = { jogadores = muitos }, quebrado = { jogadores = { 1.5 } }, repetido = { jogadores = { 5, 5 } }, letra = { jogadores = { "5" } } }) do
		check(R.lerDados(v, C.MAX) == nil, "bagagem falsa: " .. nome)
	end
end
FIM()
