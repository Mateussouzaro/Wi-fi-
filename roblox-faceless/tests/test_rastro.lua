-- FACELESS-SISTEMAS: ele na ventilação. Contas da fuga conferidas por simulação, decisões puras (estado DUTO) e o servidor inteiro: ouve a chapa,
-- enfia o braço na boca mais perto, entra pela outra ponta, nunca alcança quem foge, sai do outro lado; e quem solta tudo no meio não o deixa na parede.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local Config, Dutos, IA, Planta = require(SHARED.Config), require(SHARED.Dutos), require(SHARED.MonstroIA), require(SHARED.Planta)
local C, D, V3 = Config.MONSTRO, Config.MONSTRO.DUTO, Vector3.new
local T = Planta.montar().dutos
local FOGE = Config.JOGADOR.AGACHADO
local maior = 0
for _, d in pairs(Config.DIFICULDADES) do maior = math.max(maior, d.vel) end
check(C.VEL.DUTO * maior < FOGE * 0.9, string.format("em qualquer dificuldade ele rasteja mais devagar do que uma pessoa (%.2f contra %.2f)", C.VEL.DUTO * maior, FOGE))

-- 1. a conta da fuga ---------------------------------------------------------------------------------------------------------------
local V = { foge = FOGE, segue = C.VEL.DUTO * maior, pega = D.PEGA, abre = Config.DUTO.GRADE_DENTRO + Config.DUTO.GRADE_S }
--- foge de (a, sa) até a boca r com ele atrás, vindo de (b, sb): distância mínima entre os dois até a grade abrir
local function perseguido(a, sa, b, sb, r)
	local menor, abre, dt = math.huge, V.abre, 0.02
	while abre > 0 do
		if a == r and sa <= 0 then abre = abre - dt else a, sa = Dutos.andar(a, sa, r, 0, V.foge * dt) end
		b, sb = Dutos.andar(b, sb, a, sa, V.segue * dt)
		menor = math.min(menor, Dutos.distancia(a, sa, b, sb))
		if menor < 0.5 then return 0 end
	end
	return menor
end
local rng = RNG(77)
local sai, preso, errado = 0, 0, 0
local livre = function() return true end
for _ = 1, 900 do
	local a, b = T.ramos[math.floor(rng() * 3) + 1], T.ramos[math.floor(rng() * 3) + 1]
	local sa, sb = rng() * a.L, rng() < 0.5 and 0 or rng() * b.L
	local id = Dutos.saida(T, a, sa, b, sb, V, livre)
	if id then
		sai = sai + 1
		if perseguido(a, sa, b, sb, T.porId[id]) < V.pega - 0.2 then errado = errado + 1 end
	else
		preso = preso + 1
		for _, r in ipairs(T.ramos) do if Dutos.distancia(a, sa, b, sb) > V.pega + 12 and not Dutos.passaPor(a, sa, r, 0, b, sb) and perseguido(a, sa, b, sb, r) > V.pega + 1 then errado = errado + 1 end end
	end
end
check(sai > 300 and preso > 20 and errado == 0, string.format("quando a conta diz que dá para sair, dá: %d saídas, %d sem saída, %d erradas", sai, preso, errado))
local K, L, G = T.porId.duto_cozinha, T.porId.duto_lavanderia, T.porId.duto_seguranca
local semMeio = function(id) return id ~= "duto_no" end
check(Dutos.saida(T, G, 30, K, 0, V, semMeio) == "duto_seguranca" and Dutos.livre(T, K, 0, L, 0, semMeio) and not Dutos.livre(T, K, 0, G, 0, semMeio) and not Dutos.livre(T, G, 10, L, 5, semMeio)
	and Dutos.livre(T, G, 10, G, 50, semMeio), "a grade do meio, trancada, corta só o ramo dela")
check(Dutos.saida(T, G, 30, G, 0, V, semMeio) == nil and Dutos.saida(T, G, 30, G, 0, V, livre) ~= nil, "beco: com ele na única boca não há saída")
check(Dutos.saida(T, K, 3, K, 0, V, livre) == nil, "perto demais dele não há tempo")

-- 2. as decisões, puras --------------------------------------------------------------------------------------------------------------
local cfg = table.clone(C)
cfg.vel = 1
local agora, m, e
local FRENTE, OUTRA = V3(10, 0, 0), V3(90, 0, 0)
local function novo()
	agora = 100
	m = IA.nova(agora)
	IA.acordar(m, agora)
	e = {}
end
local dado = 0.99
local function tique(n)
	local c
	for _ = 1, n or 1 do
		agora = agora + 0.1
		c = IA.passo(m, e, cfg, agora, function() return dado end)
	end
	return c
end
local function aviso(x)
	local a = { boca = "a", pos = FRENTE, motivo = "teste" }
	for k, v in pairs(x or {}) do a[k] = v end
	return a
end
novo()
e.aviso = aviso()
e.chegou = true -- o que ele tinha alcançado era outro lugar
local c = tique()
check(m.estado == "DUTO" and c.duto == "vai" and c.destino == FRENTE and c.vel == cfg.VEL.INVESTIGATE and c.tensao == 2, "ouviu a chapa: vai à boca")
e = {}
e.vistos = { { id = 7, pos = V3(5, 0, 0), dist = 6, taxa = 20 } }
tique()
check(m.estado == "CHASE", "a caminho ainda vê quem está na sala")
novo()
e.aviso = aviso()
tique()
e = { duto = { longe = true } }
tique()
check(m.estado == "RETURN", "sem caminho até a boca desiste")
novo()
e.aviso = aviso({ pressa = true })
c = tique()
check(c.vel == cfg.VEL.CHASE, "atrás de quem entrou correndo ele vai correndo")
local function naBoca()
	novo()
	e.aviso = aviso()
	tique()
	e = { chegou = true, duto = {} }
	c = tique()
	e = { duto = { pronto = true, frente = FRENTE } }
end
naBoca()
check(c.duto == "boca" and c.vel == cfg.VEL.DUTO, "chegou: ajoelha-se")
e.duto.alcanca = 7
c = tique()
check(c.pegar == nil, "não pega no instante em que enfia o braço")
c = tique(math.ceil(D.REACAO / 0.1) + 1)
local pegou = false
naBoca()
e.duto.alcanca = 7
for _ = 1, 12 do pegou = pegou or tique().pegar == 7 end
check(pegou and m.duto.fase == "sai", "quem ficou ao alcance é pego, e ele recua")
check(tique().vel == 0, "com a pausa de quem acabou de pegar")
e.duto = { fora = true, frente = FRENTE }
tique(30)
check(m.estado == "RETURN", "e volta à ronda")
naBoca()
tique(math.ceil(D.BOCA[2] / 0.1) + 2)
check(m.duto.fase == "sai" and m.duto.outra == nil, "ninguém ao alcance: tira o braço")
e.duto = { fora = true, frente = FRENTE }
tique()
check(m.estado == "SEARCH" and m.centro == FRENTE, "e procura em volta")
naBoca()
dado = 0
e.duto.entrar = function() return aviso({ boca = "b", pos = OUTRA, entra = true }) end
tique(math.ceil(D.BOCA[2] / 0.1) + 2)
check(m.duto.fase == "sai" and m.duto.outra ~= nil, "ou decide dar a volta")
e.duto = { fora = true, frente = FRENTE }
c = tique()
c = tique()
check(m.estado == "DUTO" and c.duto == "vai" and c.destino == OUTRA and m.duto.boca == "b", "vai à outra ponta")
e = { chegou = true, duto = { fechado = true } }
c = tique()
check(c.duto == "boca", "se já não pode entrar, fica no braço")
dado = 0.99
novo()
e.aviso = aviso({ entra = true })
tique()
e = { chegou = true, duto = {} }
c = tique()
check(c.duto == "dentro" and c.vel == cfg.VEL.DUTO, "entra de rastro")
e = { duto = {}, vistos = { { id = 7, pos = V3(5, 0, 0), dist = 3, taxa = 20 } }, ruido = { pos = V3(1, 0, 0), forca = 1, tipo = "correr" } }
tique(20)
check(m.estado == "DUTO" and next(m.suspeita) == nil, "lá dentro não vê nem ouve a sala")
e = { duto = { fim = true } }
c = tique()
check(c.duto == "sai", "no fim sai")
novo()
e.aviso = aviso()
tique()
e = { chegou = true, duto = {} }
tique()
e = { duto = { pronto = true, frente = FRENTE }, ruido = { pos = V3(60, 0, 0), forca = 0.6, tipo = "correr" } }
tique(2)
check(m.duto.fase == "sai", "barulho forte na sala o faz largar a boca")
e = { duto = { fora = true, frente = FRENTE } }
c = tique(2)
check(m.estado == "INVESTIGATE" and c.destino == V3(60, 0, 0), "e ele vai ver")

-- 3. no hotel inteiro ----------------------------------------------------------------------------------------------------------------
PALCO.subir({ semente = 21 })
local P, M, Po, J, S = ctx.partida, ctx.monstro, ctx.Portas, ctx.Jogadores, ctx.assombro
local R = M.rastro
check(#H.diagnostico.erros == 0, "servidor sobe sem erro: " .. table.concat(H.diagnostico.erros, " | "))
local A, B = JOGADOR(1), JOGADOR(2)
ANDAR(4 + Config.RODADA.INTRO)
S.passo = function() end
local acordar = M.acordar
M.ocultar()
M.acordar = function() end
for _, t in ipairs({ "chave", "energia", "fusiveis", "seguranca", "cartao" }) do Po.destrancar(t) end
for _, e in ipairs(Po.lista) do if e.tranca ~= "fechada" and e.tipo ~= "secreta" then Po.soltar(e) end end
T = H.hotel.planta.dutos
local ALTO = 3.2 -- do piso ao meio do corpo
local onde = {} -- jogador -> { r, s }
local function pes(r, s)
	local x, y, z, dx, dz = Dutos.ponto(r, math.max(s, 0))
	if s < 0 then x, z = x + dx * s, z + dz * s end
	return V3(x, y, z)
end
local function por(plr, r, s)
	onde[plr] = { r = r, s = s }
	IR(plr, pes(r, s) + V3(0, ALTO, 0))
end
--- anda de verdade (sem licença para teleporte): faz barulho na chapa
local function rasteja(plr, r2, s2, vel, dt)
	local o = onde[plr]
	o.r, o.s = Dutos.andar(o.r, o.s, r2, s2, vel * dt)
	plr.Character.HumanoidRootPart.CFrame = CFrame.new(pes(o.r, o.s) + V3(0, ALTO, 0))
end
local function sala(p) local s = Planta.sala(p.X, p.Y + 1, p.Z) return s and s.id end
local function zerar()
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	for _, e in ipairs(Po.lista) do
		if e.tipo == "duto" then
			e.fica = nil
			Po.fechar(e, "teste")
			e.fica = true
		end
	end
	for id, j in pairs(P.r.jogadores) do j.protegidoAte, j.vida, j.estado = id == 1 and 0 or 1e9, 100, "vivo" end -- só a primeira pessoa está em jogo
	J.sons, EVENTOS = {}, {}
	IR(A, V3(-45, 3, 28))
	IR(B, V3(-45, 3, 28))
end
local function escuta(plr) J.ruido(plr.Character.HumanoidRootPart.Position, 500, "duto", 0.6) end -- uma batida forte na chapa, que ele ouve de qualquer lugar
local function emCena(pos, olhar)
	M.pos = pos
	local d = olhar - pos
	M.yaw = math.atan2(-d.X, -d.Z)
	acordar()
end
--- o corpo dele nunca atravessa parede: diante de uma boca está na sala dela; dali para dentro, no eixo do duto
local fora = 0
local function lugarCerto()
	if not R.em then return end
	local d = 0
	if R.em.s > 0 then _, _, d = Dutos.onde(T, M.pos.X, M.pos.Y, M.pos.Z) elseif sala(M.pos) ~= R.bocas[R.em.r.id].sala and R.em.s < -0.5 then d = 99 end
	if d > 0.6 then
		fora = fora + 1
		print("fora", M.pos, M.ia.duto and M.ia.duto.fase, R.em.s)
	end
end
local RAMO = T.porId
local FR = R.bocas
check(FR.duto_cozinha.sala == "cozinha" and FR.duto_lavanderia.sala == "lavanderia" and FR.duto_seguranca.sala == "seguranca", "cada boca sabe em que sala está")
for id, b in pairs(FR) do check(sala(b.frente) == b.sala and Planta.livre(b.frente.X, b.frente.Y, b.frente.Z, C.PATH.RAIO, 5) and b.longe >= 3, id .. ": diante da boca cabe ele em pé") end

-- 3a. ouve a chapa perto da cozinha e enfia o braço
zerar()
por(A, RAMO.duto_cozinha, 4)
emCena(V3(-45, 0, -30), V3(-60, 0, -30))
local vem = ANDAR(3, function() rasteja(A, RAMO.duto_cozinha, 4 + math.sin(MOCK_TIME * 4), 5.5, 0.1) return M.ia.estado == "DUTO" end)
check(vem and M.ia.duto.boca == "duto_cozinha" and not M.ia.duto.entra, "quem se mexe perto da boca é ouvido, e ele vai a essa boca")
local antesDaHora, engatinhou = false, false
local boca = ANDAR(14, function()
	lugarCerto()
	if R.em and R.em.s < -D.AJOELHA - 0.6 and M.modelo:GetAttribute("Rastro") == true then
		if M.modelo:GetAttribute("Acao") == "boca" then antesDaHora = true else engatinhou = true end
	end
	return M.ia.duto and M.ia.duto.fase == "boca" and M.ia.duto.ate ~= nil
end)
check(engatinhou and not antesDaHora, "engatinha pela sala até a boca e só ali estica o braço")
check(boca and Po.porId.duto_cozinha.aberta and M.modelo:GetAttribute("Rastro") == true and M.modelo:GetAttribute("Acao") == "boca", "arranca a grade e ajoelha-se na boca")
check(math.abs(R.em.s + D.AJOELHA) < 0.1 and math.abs(M.pos.Z + 25) < 0.2 and math.cos(M.yaw - math.atan2(-1, 0)) > 0.98, "de frente para dentro do duto")
local ferido = ANDAR(3, function() return P.r.jogadores[1].vida < 100 end)
check(ferido and ACHAR("ferido", A) ~= nil, "pega quem ficou ao alcance do braço")
ANDAR(8, function() lugarCerto() return M.ia.estado ~= "DUTO" end)
check(M.ia.estado ~= "DUTO" and not R.em and M.modelo:GetAttribute("Rastro") == false and sala(M.pos) == "cozinha", "e recua para a cozinha")

-- 3b. mais fundo o braço não chega: vai à outra ponta, entra, e a pessoa sai pela cozinha
local function perseguicao(nome, ramo, s, ele, foge)
	zerar()
	por(A, ramo, s)
	emCena(ele, ele + V3(1, 0, 0))
	escuta(A)
	local menor, saiu, entrou, bocas = math.huge, nil, nil, {}
	local de, em = nil, nil
	local fim = ANDAR(150, function()
		lugarCerto()
		if VER then VER() end
		local o = onde[A]
		if o and not saiu then
			-- fica quieta, a mexer-se um pouco, até ouvir que ele entrou; então foge por onde a conta diz
			if R.em and M.ia.duto and M.ia.duto.fase == "dentro" and R.em.s > -1 then
				if not entrou then
					entrou = R.em.r.id
					de = Dutos.saida(T, o.r, o.s, R.em.r, R.em.s, { foge = FOGE, segue = C.VEL.DUTO, pega = D.PEGA, abre = V.abre }, R.passa or ctx.dutos.passa)
				end
				if de then
					rasteja(A, T.porId[de], -4, foge or FOGE, 0.1)
					local g = Po.porId[de]
					if o.r.id == de and o.s < 1.2 and not g.aberta then Po.abrir(g, A) end
					if o.s <= -3.9 then
						saiu = de
						P.r.jogadores[1].protegidoAte = 1e9
						IR(A, V3(-45, 3, 28))
						onde[A] = nil
					end
				end
				local x = o and Dutos.distancia(o.r, o.s, R.em.r, R.em.s) or 99
				if not saiu then menor = math.min(menor, x) end
			else
				rasteja(A, ramo, s + 0.6 * math.sin(MOCK_TIME * 5), 4, 0.1)
			end
		end
		return saiu ~= nil and M.ia.estado ~= "DUTO"
	end)
	return { menor = menor, saiu = saiu, entrou = entrou, de = de, fim = fim, vida = P.r.jogadores[1].vida }
end
local r = perseguicao("cozinha", RAMO.duto_cozinha, 30, V3(-45, 0, -40))
check(r.entrou ~= nil and r.saiu ~= nil and r.saiu ~= r.entrou, "entra por uma ponta, a pessoa sai por outra: " .. tostring(r.entrou) .. " / " .. tostring(r.saiu))
check(r.vida == 100 and r.menor > D.PEGA, string.format("quem foge nunca é alcançado (mais perto: %.1f)", r.menor))
check(r.fim and not R.em and sala(M.pos) ~= nil and M.diag.dutos >= 1, "ele sai do duto e continua de pé numa sala: " .. tostring(sala(M.pos)))
local n, alcancados, semEntrar = 0, 0, 0
for i, x in ipairs({ { "duto_cozinha", 18 }, { "duto_cozinha", 40 }, { "duto_lavanderia", 20 }, { "duto_lavanderia", 33 }, { "duto_seguranca", 25 }, { "duto_seguranca", 50 } }) do
	for _, ele in ipairs({ V3(-45, 0, -40), V3(-20, -14, -40), V3(42, 0, 8) }) do
		local q = perseguicao(x[1], RAMO[x[1]], x[2], ele)
		n = n + 1
		if q.entrou then if q.vida < 100 or not q.saiu then alcancados = alcancados + 1 print("alcançado", x[1], x[2], ele, q.entrou, q.de, q.menor) end else semEntrar = semEntrar + 1 end
	end
end
check(alcancados == 0 and semEntrar <= n / 2, string.format("em %d perseguições ninguém que fugiu foi pego (%d sem ele entrar)", n, semEntrar))
check(fora == 0, "em nenhum momento o corpo dele ficou fora de uma sala ou do eixo do duto: " .. fora)

-- 3c. quem não foge é alcançado lá dentro; ele volta por onde veio
zerar()
por(A, RAMO.duto_cozinha, 38)
emCena(V3(-45, 0, -40), V3(-60, 0, -40))
escuta(A)
local deOnde
local pego = ANDAR(120, function()
	if R.em and R.em.s > 1 and not deOnde then deOnde = R.em.entrada.id end
	rasteja(A, RAMO.duto_cozinha, 38 + 0.5 * math.sin(MOCK_TIME * 5), 4, 0.1)
	return P.r.jogadores[1].vida < 100
end)
check(pego and R.em ~= nil and R.em.s > 0 and M.modelo:GetAttribute("Acao") == "pegar" and M.modelo:GetAttribute("Rastro") == true, "parada no duto, ela é alcançada, e o corpo dele continua de rastro")
check(ANDAR(60, function() lugarCerto() return M.ia.estado ~= "DUTO" end) and sala(M.pos) == FR[deOnde].sala, "depois recua e sai por onde entrou: " .. tostring(sala(M.pos)) .. " / " .. tostring(deOnde))
check(fora == 0, "sem atravessar parede: " .. fora)

-- 3d. nunca sem saída: com uma boca só ele não entra
zerar()
for _, id in ipairs({ "duto_no", "duto_lavanderia" }) do
	Po.porId[id].trancada = true
end
por(A, RAMO.duto_seguranca, 40)
emCena(V3(42, 0, 8), V3(50, 0, 5))
escuta(A)
local jaForam, bracos = M.diag.dutos, M.diag.bracos
local entrou = ANDAR(60, function()
	rasteja(A, RAMO.duto_seguranca, 40 + 0.6 * math.sin(MOCK_TIME * 5), 4, 0.1)
	return R.em ~= nil and R.em.s > 1
end)
check(not entrou and M.diag.dutos == jaForam and M.diag.bracos > bracos and P.r.jogadores[1].vida == 100, "beco sem saída: ele só enfia o braço, não entra")
for _, id in ipairs({ "duto_no", "duto_lavanderia" }) do Po.porId[id].trancada = false end

-- 3e. a ronda atravessa a ventilação de vez em quando; e quem o chama no meio disso não o deixa dentro da parede
zerar()
emCena(V3(-45, 0, -40), V3(-60, 0, -40))
M.rondar("duto_cozinha_atravessa")
local dentro = ANDAR(40, function() return R.em ~= nil and R.em.s > 12 end)
check(dentro and M.ia.estado == "DUTO" and M.modelo:GetAttribute("Tensao") == 2, "a ronda entra na ventilação")
check(M.modelo:GetAttribute("Silencio") == false, "e a chapa se ouve")
M.provocar()
check(M.ia.estado == "CHASE" and not R.em and sala(M.pos) == "cozinha" and M.modelo:GetAttribute("Rastro") == false, "chamado no meio, aparece diante da boca mais perto")
zerar()
emCena(V3(-45, 0, -40), V3(-60, 0, -40))
M.rondar("duto_cozinha_atravessa")
ANDAR(40, function() return R.em ~= nil and R.em.s > 12 end)
local inclinou = 0
local passou = ANDAR(60, function() lugarCerto() inclinou = math.max(inclinou, math.abs(M.modelo:GetAttribute("Inclina"))) return M.ia.estado ~= "DUTO" end)
check(passou and M.ia.estado == "RETURN" and sala(M.pos) ~= "cozinha", "sozinho, atravessa e sai em outra sala: " .. tostring(sala(M.pos)))
check(agora ~= nil and #R.lugares(M.alcance(), ctx.agora()) == 0, "e não repete tão cedo")
zerar()
emCena(V3(-45, 0, -40), V3(-60, 0, -40))
M.rondar("duto_cozinha_atravessa")
ANDAR(40, function() return R.em ~= nil and R.em.s > 12 end)
M.reiniciar()
check(M.ia.estado == "OCULTO" and not R.em and R.fase == nil and M.modelo:GetAttribute("Rastro") == false, "recomeçar a partida solta tudo")

-- 3f. caçada: ela entra na boca aberta à vista dele
zerar()
Po.abrir(Po.porId.duto_cozinha, A)
IR(A, V3(-46, 3, -25))
emCena(V3(-60, 0, -25), V3(-36, 0, -25))
M.provocar()
check(M.ia.estado == "CHASE", "persegue na cozinha")
por(A, RAMO.duto_cozinha, 8)
J.dados[A].livreAte = 0
local indo = ANDAR(4, function() rasteja(A, RAMO.duto_cozinha, 26, FOGE, 0.1) return M.ia.estado == "DUTO" end)
check(indo and M.ia.duto.pressa and M.cmd.vel > cfg.VEL.INVESTIGATE, "ela se enfia no duto: ele corre para a boca")
local usos = M.ia.usos.duto_cozinha or 0
check(usos >= 1, "e aprende que aquela boca é usada")
print("diag", M.diag.dutos, M.diag.bracos, "inclinação máxima", inclinou)
FIM()
