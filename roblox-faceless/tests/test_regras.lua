-- FACELESS-SISTEMAS: regras do capítulo, da rodada, do que fica salvo e do modo do servidor (lógica pura).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local D = require(SHARED.HotelDados)
local Cap = require(SHARED.Capitulo)
local R = require(SHARED.Rodada)
local Prog = require(SHARED.Progresso)
local Modo = require(SHARED.Modo)
local Inv = require(SHARED.Inventario)
local CC = Config.CAPITULO

-- capítulo: do começo ao fim, com 1 a 4 jogadores e muitos sorteios
local quartos, chaves, codigos, DE = {}, {}, {}, {}
for _, z in ipairs(D.ZONAS) do for _, s in ipairs(z.salas) do DE[s] = z.id end end
for s = 1, 200 do
	local n = s % 4 + 1
	local c = Cap.novo(D, CC, n, RNG(s))
	check(c.codigo[3] == n + 1, "saem um a mais do que entraram")
	check(c.codigo[1] >= 1 and c.codigo[1] <= 9 and DE["q10" .. c.codigo[2]] == "andar", "código possível, com o número de um quarto")
	check(#c.fusiveis == #D.ZONAS, "um fusível por zona")
	for i, f in ipairs(c.fusiveis) do
		check(f.zona == D.ZONAS[i].id and DE[f.quarto] == f.zona and D.FUSIVEIS[f.quarto][f.ponto] ~= nil, "cada fusível na zona dele e num ponto que existe")
		quartos[f.quarto] = true
	end
	check(table.concat(Cap.faltam(c), ",") == "andar,cozinha,subsolo" and Cap.resumo(c, CC).faltam == nil, "faltam as três zonas; antes da energia ninguém é avisado")
	chaves[c.chave.ponto] = true
	codigos[table.concat(c.codigo)] = true
	-- nada fora de ordem
	check(Cap.gerador(c, 1) == nil and Cap.digitar(c, c.codigo) == nil and Cap.colocarFusiveis(c, 1) == 0 and Cap.desceu(c) == nil and Cap.fim(c) == nil, "etapas não se pulam")
	check(Cap.pegarChave(c) == "energia" and Cap.pegarChave(c) == nil, "chave uma vez só")
	check(Cap.gerador(c, 1) == "ligou" and select(2, Cap.gerador(c, 1)) == "ja" and Cap.gerador(c, 9) == nil, "gerador uma vez só")
	check(Cap.pegarFusivel(c, 1, 11) == "fusivel", "fusível pode ser achado antes da luz")
	check(Cap.gerador(c, 2) == "fusiveis", "dois geradores: a luz volta")
	check(table.concat(Cap.resumo(c, CC).faltam, ",") == "cozinha,subsolo", "o resumo diz as zonas que faltam, sem a do fusível já achado")
	check(Cap.pegarFusivel(c, 1, 12) == nil and Cap.pegarFusivel(c, 2, 12) and Cap.pegarFusivel(c, 3, 12), "cada fusível é de quem pegou")
	check(Cap.comigo(c, 12) == 2, "dois no bolso")
	check(#Cap.largar(c, 12, "chao") == 2 and table.concat(Cap.faltam(c), ",") == "chao,chao" and Cap.comigo(c, 12) == 0 and Cap.pegarFusivel(c, 2, 11) and Cap.pegarFusivel(c, 3, 11), "quem cai de vez larga e outro pega")
	local q, etapa = Cap.colocarFusiveis(c, 11)
	check(q == 3 and etapa == "gravacoes", "três na caixa abrem a segurança")
	for i = 1, 3 do
		check(Cap.resumo(c, CC).codigo[i] == -1, "dígito escondido até ver a fita")
		check(Cap.proximaFita(c, CC) == i and Cap.viuFita(c, i % 3 + 1, CC) == nil, "fitas na ordem")
		local dg, et = Cap.viuFita(c, i, CC)
		check(dg == c.codigo[i] and et == (i == 3 and "codigo" or nil), "fita " .. i)
	end
	local errado = { c.codigo[1] % 9 + 1, c.codigo[2], c.codigo[3] }
	check(select(2, Cap.digitar(c, errado)) == "errado" and c.erros == 1 and select(2, Cap.digitar(c, "379")) == "invalido", "código errado conta")
	check(Cap.identificar(c, true) == nil and Cap.digitar(c, { c.codigo[1], c.codigo[2], c.codigo[3] }) == "imitacao", "código certo")
	check(Cap.desceu(c) == nil and Cap.resumo(c, CC).texto == "obj_imitacao", "o elevador não desce antes de acharem a imitação")
	check(Cap.identificar(c, n % 2 == 0) == "elevador" and c.descobriu == (n % 2 == 0) and Cap.identificar(c, true) == nil, "achando ou não, o elevador abre uma vez")
	check(Cap.desceu(c) == "fuga", "desceu")
	local p, ab = Cap.alavanca(c, true, (n == 1 and CC.PORTAO_SOLO or CC.PORTAO_S) / 2, CC)
	check(near(p, 0.5, 1e-6) and not ab, "portão pela metade")
	p = Cap.alavanca(c, false, 1, CC)
	check(p < 0.5 and p > 0.4, "soltou: desce devagar")
	p, ab = Cap.alavanca(c, true, CC.PORTAO_S, CC)
	check(p == 1 and ab and select(2, Cap.alavanca(c, true, 1, CC)) == false and Cap.alavanca(c, false, 99, CC) == 1, "aberto fica aberto")
	check(Cap.resumo(c, CC).texto == "obj_corra", "objetivo final")
	check(Cap.fim(c) == "fim" and near(Cap.progresso(c), 1), "fim")
end
local nq, nk, nc = 0, 0, 0
for _ in pairs(quartos) do nq = nq + 1 end
for _ in pairs(chaves) do nk = nk + 1 end
for _ in pairs(codigos) do nc = nc + 1 end
for _ in pairs(DE) do nq = nq - 1 end
check(nq == 0 and nk == #D.CHAVE and nc > 60, "sorteio usa todos os cômodos das zonas, todos os lugares da chave e muitos códigos (" .. nc .. ")")

-- rodada
local function rodada(ids, chegam)
	local r = R.nova(0, Config.RODADA)
	R.esperar(r, ids)
	for i = 1, chegam or #ids do R.entrar(r, ids[i], Config.JOGADOR) end
	return r
end
local r = rodada({ 1, 2, 3 }, 2)
check(#R.passo(r, 5, 0.1, Config) == 0 and r.fase == "ESPERA" and R.resumo(r).faltam == 1, "espera o terceiro")
R.entrar(r, 3, Config.JOGADOR)
check(R.passo(r, 6, 0.1, Config)[1].n == 3 and r.fase == "INTRO", "sala completa: fala de abertura")
check(R.passo(r, 6 + Config.RODADA.INTRO, 0.1, Config)[1].tipo == "comecar" and R.ativo(r, 1), "começa")
r = rodada({ 1, 2 }, 1)
check(R.passo(r, Config.RODADA.ESPERA_CHEGADA + 0.1, 0.1, Config)[1].n == 1, "quem não chegou a tempo não trava a partida")
R.passo(r, 60, 0.1, Config)
check(R.entrar(r, 2, Config.JOGADOR) == "vivo" and R.entrar(r, 99, Config.JOGADOR) == "morto", "atrasado da sala entra; estranho assiste")
-- vida
local function jogando(ids) local q = rodada(ids) R.passo(q, 1, 0.1, Config) R.passo(q, 20, 0.1, Config) return q end
r = jogando({ 1, 2 })
check(R.ferir(r, 1, 50, 20, Config.CAIDO) == "ferido" and r.jogadores[1].vida == 50, "primeiro golpe fere")
check(R.ferir(r, 1, 50, 20.5, Config.CAIDO) == nil, "um instante de proteção depois do golpe")
check(R.ferir(r, 1, 50, 22, Config.CAIDO) == "caido" and not R.ativo(r, 1), "segundo golpe derruba")
check(not R.reviver(r, 1, 1, 23, Config.CAIDO, 0) and not R.reviver(r, 1, 2, 23, Config.CAIDO, 30) and R.reviver(r, 1, 2, 23, Config.CAIDO, 4), "só um colega em pé e perto levanta")
check(R.ferir(r, 1, 100, 24, Config.CAIDO) == nil, "protegido ao levantar")
R.passo(r, 23 + Config.JOGADOR.VIDA_ESPERA + 1, 1, Config)
check(r.jogadores[1].vida > Config.CAIDO.VIDA_VOLTA, "a vida volta devagar")
check(R.esconder(r, 1, "a") and not R.esconder(r, 1, "b") and R.ativo(r, 1) and R.sairEsconderijo(r, 1), "esconde e sai")
R.ferir(r, 1, 100, 60, Config.CAIDO)
local ev = R.passo(r, 60 + Config.CAIDO.JANELA + 0.1, 0.1, Config)
check(ev[1] and ev[1].tipo == "morreu" and R.estado(r, 1) == "morto" and r.fase == "JOGANDO", "ninguém levantou: vira espectador")
R.ferir(r, 2, 100, 110, Config.CAIDO)
ev = R.passo(r, 110.1, 0.1, Config)
check(ev[#ev].tipo == "fim" and r.resultado == "derrota", "ninguém em pé: derrota na hora")
check(R.passo(r, 110.2 + Config.RODADA.VOLTA_AUTO, 0.1, Config)[1].tipo == "voltar_lobby", "volta ao lobby sozinho")
-- sozinho: um segundo fôlego
r = jogando({ 5 })
R.ferir(r, 5, 100, 30, Config.CAIDO)
check(#R.passo(r, 31, 0.1, Config) == 0 and r.fase == "JOGANDO", "sozinho: ainda há uma chance")
check(R.passo(r, 30 + Config.CAIDO.SEGUNDO_S, 0.1, Config)[1].tipo == "levantou_sozinho" and R.ativo(r, 5), "levanta uma vez")
R.ferir(r, 5, 100, 60, Config.CAIDO)
check(R.passo(r, 60.1, 0.1, Config)[1].resultado == "derrota", "na segunda queda acabou")
-- fuga
r = jogando({ 1, 2, 3 })
local ok, primeiro = R.fugir(r, 1, 100, CC.FUGA_S)
check(ok and primeiro and not R.ativo(r, 1) and select(2, R.fugir(r, 1, 100, CC.FUGA_S)) == nil, "fugiu uma vez")
check(#R.passo(r, 110, 0.1, Config) == 0, "os outros ainda têm tempo")
ev = R.passo(r, 100 + CC.FUGA_S, 0.1, Config)
check(ev[1].tipo == "fim" and r.resultado == "vitoria" and R.estado(r, 2) == "morto" and R.estado(r, 1) == "fugiu", "acabou o tempo: quem fugiu venceu")
r = jogando({ 1, 2 })
R.fugir(r, 1, 50, 60) R.fugir(r, 2, 55, 60)
check(R.passo(r, 55.1, 0.1, Config)[1].resultado == "vitoria", "todos fugiram: acaba na hora")
r = jogando({ 1, 2 })
R.sair(r, 1) R.sair(r, 2)
R.passo(r, 30, 0.1, Config)
check(r.fase == "FIM", "servidor vazio encerra")

-- inventário
local i = Inv.novo()
for _ = 1, Config.INVENTARIO.BATERIAS do check(Inv.porBateria(i, Config.INVENTARIO), "cabe") end
check(not Inv.porBateria(i, Config.INVENTARIO) and Inv.usarBateria(i) and i.baterias == Config.INVENTARIO.BATERIAS - 1, "limite do bolso")

-- salvamento
local d = Prog.sanear({ fichas = -5, fugas = "x", docs = { a = true, b = 3 }, tempos = { hospede = -1, insone = 300 }, config = { idioma = "zz", volume = 9, reduzir = true } })
check(d.fichas == 0 and d.fugas == 0 and d.docs.a and not d.docs.b and d.tempos.hospede == nil and d.tempos.insone == 300, "lixo no armazenamento vira padrão")
check(d.config.idioma == "auto" and d.config.volume == 1 and d.config.reduzir == true and d.config.legendas == true, "configuração sempre válida")
check(Prog.sanear(nil).fichas == 0 and Prog.sanear("oi").v == Prog.VERSAO, "sem dados: padrão")
local x = Prog.delta()
check(Prog.vazio(x), "diferença vazia")
x.fichas, x.fugas, x.docs.b, x.tempos.insone = 30, 1, true, 250.7
local a = Prog.aplicar(Prog.aplicar({ fichas = 10, tempos = { insone = 300 } }, x), x)
check(a.fichas == 70 and a.fugas == 2 and a.docs.b and a.tempos.insone == 250, "dois servidores somam, ninguém apaga ninguém")
local total, linhas = Prog.recompensa({ fugiu = true, objetivos = 6, docs = 3, tempo = 500, quedas = 0, mult = 1.5 }, Config.RECOMPENSA)
check(total == math.floor((25 + 10 + 8 + 18 + 6) * 1.5 + 0.5) and #linhas == 5, "prêmio da fuga: " .. total)
check(Prog.recompensa({ fugiu = false, objetivos = 0 }, Config.RECOMPENSA) == Config.RECOMPENSA.DERROTA, "tentar também rende")
-- modo
check(Modo.detectar({ privado = "", dono = 0 }) == "LOBBY" and Modo.detectar({ privado = "abc", dono = 0 }) == "PARTIDA" and Modo.detectar({ privado = "abc", dono = 9 }) == "LOBBY" and Modo.detectar({ forcado = "DEV" }) == "DEV", "modo do servidor")
FIM()
