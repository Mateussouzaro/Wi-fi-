-- NOITE-FATIA: rodada (saguão, votação, contagem, caído/reanimar, derrota, fim), objetivos do capítulo 1,
-- minijogo de respirar, mapa (casas, pontos das chaves fora dos móveis) e terreno.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local R = require(SHARED.Rodada)
local O = require(SHARED.Objetivos)
local Resp = require(SHARED.Respirar)
local Mapa = require(SHARED.Mapa)
local Terreno = require(SHARED.Terreno)
local T = require(SHARED.Textos)
local CR, CC = Config.RODADA, Config.CAIDO

-- votação
local r = R.nova(0)
R.entrar(r, 1) R.entrar(r, 2) R.entrar(r, 3)
check(R.necessarios(3, CR) == 2 and R.necessarios(1, CR) == 1 and R.necessarios(4, CR) == 2, "votos necessários")
R.votar(r, 1, true)
check(#R.passo(r, 1, CR, CC) == 0 and r.fase == "LOBBY", "1 de 3 votos não começa")
R.votar(r, 2, true)
local ev = R.passo(r, 2, CR, CC)
check(r.fase == "CONTAGEM" and ev[1].tipo == "contagem" and near(r.contagemFim, 2 + CR.CONTAGEM), "2 de 3 -> contagem")
R.votar(r, 2, false)
ev = R.passo(r, 3, CR, CC)
check(r.fase == "LOBBY" and ev[1].tipo == "cancelou", "voto retirado cancela")
R.votar(r, 2, true) R.votar(r, 3, true)
R.passo(r, 4, CR, CC)
check(r.fase == "CONTAGEM" and near(r.contagemFim, 4 + CR.CONTAGEM_TODOS), "todos votaram -> contagem curta")
ev = R.passo(r, 4 + CR.CONTAGEM_TODOS, CR, CC)
check(r.fase == "JOGANDO" and ev[1].tipo == "comecar" and #ev[1].ids == 3, "contagem acaba -> rodada com 3")
check(R.ativo(r, 1) and not R.votar(r, 1, true), "ativo e sem votar durante a rodada")
R.entrarDuranteRodada(r, 4)
check(r.jogadores[4].estado == "espera" and not R.ativo(r, 4) and #R.participantes(r) == 3, "quem chega no meio espera")
-- esconder / cair / reanimar
check(R.esconder(r, 1, "casa1/HidingSpot_Bed") and r.jogadores[1].estado == "escondido", "esconder")
check(not R.esconder(r, 1, "x"), "não esconde duas vezes")
check(R.sairEsconderijo(r, 1) and r.jogadores[1].estado == "vivo", "sair do esconderijo")
check(R.cair(r, 2, 10, CC) and r.jogadores[2].estado == "caido", "cair")
check(not R.reviver(r, 2, 2, 11, CC), "não se reanima sozinho")
check(not R.reviver(r, 2, 1, 11, CC, CC.DIST + 5), "longe demais para reanimar")
check(R.reviver(r, 2, 1, 11, CC, 3) and r.jogadores[2].estado == "vivo", "amigo reanima")
check(R.cair(r, 2, 20, CC), "cai de novo")
ev = R.passo(r, 20 + CC.JANELA + 0.1, CR, CC)
check(r.jogadores[2].estado == "apagado" and ev[1].tipo == "apagou", "sem ajuda -> apaga")
check(not R.reviver(r, 2, 1, 21 + CC.JANELA, CC, 1), "apagado não volta")
R.cair(r, 1, 60, CC) R.cair(r, 3, 60, CC)
ev = R.passo(r, 61, CR, CC)
check(r.fase == "FIM" and r.resultado == "derrota", "todos caídos -> derrota")
R.passo(r, 62, CR, CC)
ev = R.passo(r, 62 + CR.ESPERA_FIM, CR, CC)
check(r.fase == "LOBBY" and ev[1].tipo == "saguao" and r.jogadores[4].estado == "saguao" and r.jogadores[2].estado == "saguao", "fim -> todos de volta ao saguão")
local res = R.resumo(r, 70, CR)
check(#res.jogadores == 4 and res.fase == "LOBBY", "resumo")
R.sair(r, 4) R.sair(r, 3)
check(#r.ordem == 2, "sair")
-- solo
local s = R.nova(0)
R.entrar(s, 1) R.votar(s, 1, true) R.passo(s, 0, CR, CC)
R.passo(s, CR.CONTAGEM_TODOS, CR, CC)
check(s.fase == "JOGANDO", "solo começa sozinho")
check(R.vitoria(s, 5) and s.fase == "FIM" and s.resultado == "vitoria", "vitória")

-- objetivos
local sorteio = Mapa.sortear(RNG(5), 3, 3, 4)
check(#sorteio.chaves == 3 and #sorteio.paginas == 3 and #sorteio.pilhas == 4, "sorteio com 3 chaves, 3 páginas, 4 pilhas")
local casas = {}
for _, c in ipairs(sorteio.chaves) do casas[c.casa] = true end
local n = 0 for _ in pairs(casas) do n = n + 1 end
check(n == 3, "chaves em 3 casas diferentes")
local outro = Mapa.sortear(RNG(99), 3, 3, 4)
local difere = false
for i = 1, 3 do if (outro.chaves[i].pos - sorteio.chaves[i].pos).Magnitude > 1 then difere = true end end
check(difere, "sorteio muda por rodada")
local o = O.novo(sorteio, Config.OBJETIVOS)
check(O.texto(o):find("0/3") ~= nil, "texto inicial das chaves")
check(not O.abrirPortao(o), "portão trancado sem chaves")
check(not O.pegarPagina(o, 1), "página antes do portão é recusada")
check(not O.pegarChave(o, 1, sorteio.chaves[1].pos + Vector3.new(40, 0, 0)), "chave longe é recusada (servidor)")
for i = 1, 3 do check(O.pegarChave(o, i, sorteio.chaves[i].pos), "pega chave " .. i) end
check(not O.pegarChave(o, 1, sorteio.chaves[1].pos), "chave já pega")
check(o.etapa == "portao" and O.abrirPortao(o) and o.etapa == "paginas", "3 chaves -> portão -> páginas")
local ok, num = O.pegarPagina(o, 2, sorteio.paginas[2].pos)
check(ok and num == 1, "1ª página encontrada vira a página 1 do diário")
O.pegarPagina(o, 1, sorteio.paginas[1].pos) O.pegarPagina(o, 3, sorteio.paginas[3].pos)
check(o.etapa == "torre" and O.chegarTorre(o) and o.etapa == "fim", "páginas -> torre -> fim")
check(O.progresso(o) == 1 and O.resumo(o).paginas == 3, "progresso e resumo")
check(O.pegarPilha(o, 1, sorteio.pilhas[1].pos) and not O.pegarPilha(o, 1, sorteio.pilhas[1].pos), "pilha uma vez só")
check(#T.DIARIO == Config.OBJETIVOS.PAGINAS, "uma página de texto por página do objetivo")
for _, p in ipairs(T.DIARIO) do check(not p.texto:lower():find("grinch"), "texto original (sem Grinch)") end

-- respirar
local CRp = Config.RESPIRAR
local st = Resp.novo(CRp, false)
local fim
for _ = 1, 200 do fim = Resp.passo(st, CRp, 0.05, false) if fim then break end end
check(fim == "falhou", "sem segurar o fôlego -> falha")
st = Resp.novo(CRp, false)
for _ = 1, 400 do fim = Resp.passo(st, CRp, 0.05, st.v > 0.5) if fim then break end end
check(fim == "ok", "segurando na hora certa -> escapa")
st = Resp.novo(CRp, false)
for _ = 1, 400 do fim = Resp.passo(st, CRp, 0.05, true) if fim then break end end
check(fim == "falhou", "segurar o tempo todo também falha")
local sv = Resp.novo(CRp, true)
check(sv.dur > st.dur and sv.deriva > st.deriva, "mais difícil quando ele viu")

-- mapa
local cons = Mapa.construcoes()
check(#Mapa.CASAS >= 6 and #Mapa.CASAS <= 10, "6 a 10 casas")
local tipos = {}
for _, b in ipairs(cons) do tipos[b.tipo] = true end
check(tipos.casa_vila and tipos.chale and tipos.loja, "mistura casa/chalé/loja")
local nEsc = 0
for _, b in ipairs(cons) do
	nEsc = nEsc + #Mapa.esconderijos(b)
	check(#Mapa.portas(b) == 2, b.id .. " com 2 portas")
	check(#Mapa.pontosCasa(b) >= 4, b.id .. " com pontos livres para itens")
	for _, p in ipairs(Mapa.pontosLocais(b.tipo)) do
		for _, cx in ipairs(Mapa.caixas(b.tipo)) do
			if cx.parte ~= "Collision_Floors" and Mapa.dentroDe(cx, p.pos, 0.5) then check(false, b.tipo .. ": item dentro de " .. cx.nome) end
		end
	end
	-- frente da casa olha para a rua: o ponto da calçada fica mais perto da rua que o centro
	local porta = Mapa.portas(b)[1]
	local dC = Mapa.distRua(b.cf.Position.X, b.cf.Position.Z)
	local dP = Mapa.distRua(porta.fora.X, porta.fora.Z)
	check(dP < dC, b.id .. " de frente para a rua")
end
check(nEsc >= 18, "esconderijos suficientes (" .. nEsc .. ")")
-- casas não se sobrepõem nem invadem a rua
for i, a in ipairs(cons) do
	for j, b in ipairs(cons) do
		if i < j then check((a.cf.Position - b.cf.Position).Magnitude > 32, a.id .. " longe de " .. b.id) end
	end
	local d = Mapa.distRua(a.cf.Position.X, a.cf.Position.Z)
	check(d > 18, a.id .. " fora da rua (" .. math.floor(d) .. ")")
end
check(#Mapa.postes() >= 18, "postes nas ruas")
for _, n2 in ipairs(Mapa.nosRua()) do
	check(Mapa.dentroDoMapa(n2.pos.X, n2.pos.Z, 10) and n2.pos.Z < Config.SOMBRA.LIMITE_Z_SUL, "nó da ronda dentro do mapa")
end
-- terreno
local h, mat = Terreno.coluna(0, 150)
check(mat == "Asphalt" and h == 0, "rua principal de asfalto")
h, mat = Terreno.coluna(0, 30)
check(mat == "Cobblestone", "praça de pedra")
h, mat = Terreno.coluna(-44, 74)
check(mat == "Ground" and h == Config.MUNDO.CHAO_SOB_PISO, "chão rebaixado sob o piso da casa")
-- a superfície do terreno (h + 2, sonda real noite-terreno-sonda.json) fica abaixo do piso térreo de toda construção
do
	local ruins = {}
	for _, b in ipairs(Mapa.construcoes()) do
		local piso
		for _, c in ipairs(Mapa.caixas(b.tipo)) do
			if c.parte == "Collision_Floors" and c.cf.Y < 4 and (not piso or c.tamanho.X * c.tamanho.Z > piso.tamanho.X * piso.tamanho.Z) then piso = c end
		end
		local topo = (b.cf * piso.cf).Y + piso.tamanho.Y / 2
		local centro = b.cf * piso.cf.Position
		local hh, mm = Terreno.coluna(centro.X, centro.Z)
		if not (mm == "Ground" and hh + 2 < topo - 0.2) then table.insert(ruins, b.id) end
	end
	check(#ruins == 0, "terreno abaixo do piso térreo em todas as casas " .. table.concat(ruins, ","))
end
-- agente do Pathfinding cabe nos vãos de todas as portas (raio*2 < largura - folga) e é mais baixo que o vão
do
	local P = Config.SOMBRA.PATH
	local menor = math.huge
	for _, b in ipairs(Mapa.construcoes()) do for _, p in ipairs(Mapa.portas(b)) do menor = math.min(menor, p.largura) end end
	check(P.RAIO * 2 <= menor - 0.8 and P.ALTURA <= 6, "agente do Pathfinding passa nas portas (raio " .. P.RAIO .. ", menor porta " .. menor .. ")")
end
h, mat = Terreno.coluna(150, 60)
check(mat == "Snow" and h >= 0.8, "neve fofa nos quintais")
h = Terreno.coluna(0, 360)
check(h > 3, "morro de neve além do limite")
FIM()
