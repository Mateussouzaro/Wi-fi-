-- FACELESS-SISTEMAS: restaurante, cozinha e lavanderia no servidor: portas de vaivém, trinco por dentro, móveis que se abrem, a tampa do 13º
-- prato, o passa-pratos, os sustos de cada cômodo (só ali, sem repetir o que é uma vez só) e tudo de volta no lugar na partida seguinte.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 5 })
local Config, D, Planta, Art = require(SHARED.Config), require(SHARED.HotelDados), require(SHARED.Planta), require(SHARED.Articulacoes)
local P, M, S, R, Po, J = ctx.partida, ctx.monstro, ctx.assombro, ctx.roteiro, ctx.Portas, ctx.Jogadores
local CO, HI = Config.DIRETOR.COMODOS, H.hotel.itens
local V3 = Vector3.new
check(#H.diagnostico.erros == 0, "servidor sobe sem erro: " .. table.concat(H.diagnostico.erros, " | "))
local A, B = JOGADOR(1), JOGADOR(2)
ANDAR(4 + Config.RODADA.INTRO)
M.ocultar()
local acordar = M.acordar
M.acordar = function() end
S.passo_ = S.passo
S.passo = function() end -- o diretor fica quieto: cada susto é pedido à mão
for _, t in ipairs({ "chave", "energia" }) do Po.destrancar(t) end
for _, c in ipairs({ "andar", "terreo", "subsolo" }) do ctx.Luzes.ligar(c, true) end
local FORA = V3(-45, 3, 28) -- escritório
local function limpar() EVENTOS = {} J.sons = {} end
local function conta(tipo, som)
	local n = 0
	for _, e in ipairs(EVENTOS) do if e[2].tipo == tipo and (not som or e[2].som == som) then n = n + 1 end end
	return n
end
local function peca(id) return HI[id].modelo end
local function at(id, k) return peca(id):GetAttribute(k) end
--- põe o jogador ali e olha para o ponto
local function em(plr, x, y, z, alvo)
	IR(plr, V3(x, y + 3, z))
	J.olhar(plr, (alvo - V3(x, y + 4.6, z)).Unit)
end
local function alvoDe(id) -- o que o diretor sabe desta pessoa
	for _, a in ipairs(P.alvos()) do if a.id == id then a.sala = Planta.sala(a.pos.X, a.pos.Y, a.pos.Z) return a end end
end
IR(B, FORA)

-- 1. portas de vaivém: cedem para o lado de quem passa, dos dois lados, e voltam
for _, id in ipairs({ "cozinha_o", "cozinha_l" }) do
	local e = Po.porId[id]
	check(e.vaivem and e.prompt == nil and not e.trancada and e.colisao.CanCollide == false and e.colisao.CanQuery == true, id .. ": sem maçaneta, não segura ninguém e tapa a visão")
	for _, lado in ipairs({ 1, -1 }) do
		limpar()
		IR(A, e.centro + V3(0, 3, 6 * lado))
		ANDAR(0.2)
		check(e.modelo:GetAttribute("Folha") == 0 and not e.aberta, id .. ": de longe fica parada")
		IR(A, e.centro + V3(0, 3, 2 * lado))
		ANDAR(0.1)
		local f = e.modelo:GetAttribute("Folha")
		local a = Art.cf(Art.DEFS.porta_cozinha.Folha, f)
		local ponta = e.cf * (a * V3(-2.2, 4, 0)) -- a beirada solta da folha
		check(f ~= 0 and (ponta.Z - e.centro.Z) * lado < -1, id .. ": a folha abre para longe de quem empurra (lado " .. lado .. ")")
		check(e.aberta and e.colisao.CanQuery == false and conta("vaivem") == 1 and #J.sons > 0, id .. ": aberta deixa ver, range e faz barulho")
		IR(A, e.centro + V3(0, 3, -2 * lado))
		ANDAR(0.1)
		check(e.modelo:GetAttribute("Folha") == f and conta("vaivem") == 1, id .. ": já passando, não troca de lado nem range de novo")
		IR(A, e.centro + V3(0, 3, -6 * lado))
		ANDAR(0.1)
		check(e.modelo:GetAttribute("Folha") == 0 and e.colisao.CanQuery, id .. ": volta sozinha")
	end
end
IR(A, FORA)

-- 2. o trinco de rest_servico só cede por dentro, e daí em diante fica livre
do
	local e = Po.porId.rest_servico
	IR(A, e.centro + V3(3, 3, 0))
	ANDAR(0.1)
	check(e.trancada and ctx.usarPorta(A, e) == false and ACHAR("aviso", A).chave == "tranca_dentro", "por fora: trancada por dentro")
	IR(A, e.centro + V3(-3, 3, 0))
	ANDAR(0.1)
	check(ctx.usarPorta(A, e) ~= false and not e.trancada and ACHAR("aviso", A).chave == "destrancou", "por dentro o trinco cede")
	ANDAR(0.3)
	if not e.aberta then ctx.usarPorta(A, e) end
	check(e.aberta, "e a porta abre")
	IR(A, e.centro + V3(3, 3, 0))
	ANDAR(1)
	if e.aberta then ctx.usarPorta(A, e) end
	ANDAR(1)
	check(ctx.usarPorta(A, e) ~= false and e.aberta, "daí em diante abre dos dois lados")
	Po.reiniciar()
	check(e.trancada, "na partida seguinte volta trancada")
	for _, t in ipairs({ "chave", "energia" }) do Po.destrancar(t) end
end

-- 3. passa-pratos: do restaurante se vê a cozinha por ele; pela parede ao lado, não
check(ctx.linha(V3(-50, 4.4, -14), V3(-50, 4.4, -28)) and not ctx.linha(V3(-44.5, 4.4, -14), V3(-44.5, 4.4, -28)), "a visão passa pelo vão do passa-pratos e só por ele")

-- 4. móveis que se abrem: o que está dentro só aparece depois; cada um abre uma vez
local fixos = R.itens.fixos
check(#D.ABRIR >= 4, "há móveis para procurar dentro")
for _, a in ipairs(D.ABRIR) do
	local f = fixos[a.id]
	check(f and f.prompt.Enabled and f.prompt:GetAttribute("Acao") == (a.grupos and "abrir" or "procurar") and f.prompt:GetAttribute("Objeto") == a.objeto, a.id .. ": o botão diz o que fazer")
	for _, g in ipairs(a.grupos or {}) do check(Art.DEFS[HI[a.em].dado.chave][g] ~= nil, a.id .. ": " .. g .. " é uma parte móvel da peça") end
	f.guarda = {}
	local n, apareceu = #f.guarda, 0
	IR(A, FORA)
	check(R.usar(A, "movel", a.id) == false and not f.aberto, a.id .. ": de longe não abre")
	limpar()
	table.insert(f.guarda, function() apareceu = apareceu + 1 end)
	CHEGAR(A, f.prompt)
	USAR(f.prompt, A)
	if a.atraso then
		check(f.aberto and apareceu == 0, a.id .. ": primeiro a gaveta corre")
		ANDAR(a.atraso + 0.1)
	end
	check(f.aberto and apareceu == 1 and f.prompt.Enabled == false, a.id .. ": abre e mostra o que tem")
	for _, g in ipairs(a.grupos or {}) do check(at(a.em, g) == 1, a.id .. ": " .. g .. " se abre") end
	check(conta("som3d", a.som) == 1 and #J.sons > 0 and ACHAR("aviso", A) == nil, a.id .. ": som do móvel, e ele pode ouvir")
	check(R.usar(A, "movel", a.id) == false and apareceu == 1 and n == 0, a.id .. ": uma vez só")
end
-- vazio avisa; limpar fecha tudo
do
	R.itens.limpar()
	local f = fixos.geladeira_2
	check(f.prompt.Enabled and not f.aberto and at("geladeira_2", "Porta") == 0, "limpar fecha os móveis e devolve o botão")
	limpar()
	CHEGAR(A, f.prompt)
	USAR(f.prompt, A)
	check(ACHAR("aviso", A) ~= nil and ACHAR("aviso", A).chave == "vazio", "móvel vazio avisa que não há nada")
	R.itens.limpar()
end
-- fusível dentro do móvel: não existe no mundo até abrirem
for _, q in ipairs({ "cozinha", "lavanderia" }) do for i, p in ipairs(D.FUSIVEIS[q]) do
	local f = { quarto = q, ponto = i, onde = "mundo" }
	R.itens.fusivel(9, f)
	local nome = q .. "/" .. i
	if p.dentro then
		check(R.itens.onde("Fusivel9") == nil and R.itens.fechado(p) == p.dentro, nome .. ": escondido no móvel fechado")
		R.itens.abrir(p.dentro)
		check(R.itens.onde("Fusivel9") ~= nil, nome .. ": aparece quando abrem")
	end
	check((R.itens.onde("Fusivel9") - V3(Planta.ponto(p))).Magnitude < 0.5, nome .. ": no lugar certo")
	R.itens.limpar()
end end

-- 5. a tampa do 13º prato
do
	local f, m = fixos.tampa, nil
	for _, x in ipairs(R.itens.pasta and R.itens.pasta:GetChildren() or workspace:GetDescendants()) do if x.Name == "RostoServido" then m = x end end
	check(m ~= nil and HI.banquete.dado.chave == "mesa_banquete", "há um rosto de gesso no 13º prato")
	local l = peca("banquete"):GetPivot():PointToObjectSpace(m:GetPivot().Position)
	check(near(l.X, 6.75, 0.05) and l.Y > 3.1 and l.Y < 3.6 and math.abs(l.Z) < 0.55, "deitado debaixo da tampa")
	limpar()
	IR(A, FORA)
	check(R.usar(A, "tampa", 1) == false and at("banquete", "Tampa") == 0, "de longe ninguém levanta")
	IR(A, f.pos + V3(0, -1.4, 4.6))
	USAR(f.prompt, A)
	check(at("banquete", "Tampa") == 1 and conta("som3d", "tampa_prata") == 1 and f.prompt.Enabled == false, "levanta com um som seco")
	ANDAR(1.5)
	local fala = ACHAR("fala", A)
	check(fala and fala.chave == "tampa" and ACHAR("fala", B) == nil and ACHAR("tremer") == nil, "só quem levantou lê o que viu, sem pulo de câmera")
	check(R.usar(A, "tampa", 1) == false and conta("som3d", "tampa_prata") == 1, "uma vez por partida")
end

-- 6. sustos: cada um só no cômodo dele
local LUGAR = { cozinha = { -40, 0, -28.5, V3(-50, 5, -35) }, restaurante = { -50, 0, 4, V3(-43, 5, 11) }, lavanderia = { -6, -14, -31, V3(-20, -10, -35) }, corredor = { 20, 14, -5, V3(60, 18, -5) } }
local function vai(plr, onde) local l = LUGAR[onde] em(plr, l[1], l[2], l[3], l[4]) ANDAR(0.1) return alvoDe(plr.UserId) end
local ONDE = { panelas = "cozinha", monta_carga = "cozinha", lavadora = "lavanderia", piano = "restaurante" }
for nome, onde in pairs(ONDE) do
	check(S.POSSIVEL[nome](vai(A, onde)) == true and S.POSSIVEL[nome](vai(A, "corredor")) ~= true, nome .. ": só com alguém por perto")
	check(Config.DIRETOR.PESOS_EVENTO[nome] > 0 and Config.DIRETOR.RECARGA[nome] >= 60, nome .. ": está no sorteio do diretor, e é raro")
end
-- panelas
vai(A, "cozinha")
limpar()
local t0 = at("panelas", "Toque") or 0
check(S.fazer("panelas", alvoDe(1)) and at("panelas", "Toque") == t0 + 1 and conta("som3d", "panelas") == 1, "panelas: balançam e batem")
local caiu = 0
for _ = 1, 60 do
	limpar()
	S.fazer("panelas", alvoDe(1))
	ANDAR(1.6)
	caiu = caiu + conta("som3d", "panela_cai")
	check(conta("som3d", "panela_cai") == #J.sons, "panela no chão: ele ouve; sem queda, não")
end
check(caiu > 5 and caiu < 30, "às vezes uma cai (" .. caiu .. " de 60)")
-- monta-cargas
limpar()
check(S.fazer("monta_carga", alvoDe(1)) and at("monta_carga", "Estado") == 1 and at("monta_carga", "Folha") ~= 1, "monta-cargas: a luz acende e ele sobe")
check(S.POSSIVEL.monta_carga(alvoDe(1)) ~= true, "não pede outro enquanto este não acaba")
ANDAR(CO.MONTA.SOBE + 0.2)
check(conta("som3d", "monta_sino") == 1, "o sino toca ao chegar")
ANDAR(1)
check(at("monta_carga", "Folha") == 1, "a folha sobe, e não há nada dentro")
ANDAR(CO.MONTA.ABERTA)
check(at("monta_carga", "Folha") == 0 and at("monta_carga", "Estado") == 0 and S.POSSIVEL.monta_carga(alvoDe(1)) == true, "fecha, apaga e pode voltar outro dia")
-- lavadora
vai(A, "lavanderia")
limpar()
check(S.fazer("lavadora", alvoDe(1)), "lavadora liga sozinha")
local function ligada() for _, id in ipairs(CO.LAVADORAS) do if at(id, "Ligada") then return id end end end
ANDAR(1.8)
local qual = ligada()
check(qual ~= nil and conta("som3d", "lavadora_liga") == 1 and conta("som3d", "lavadora") == 1, "o painel acende e ela bate")
ANDAR(CO.LAVA_S + 0.2)
check(ligada() == nil, "e para sozinha")
for _, id in ipairs(CO.LAVADORAS) do R.itens.abrir(id) end
check(S.POSSIVEL.lavadora(alvoDe(1)) ~= true and S.fazer("lavadora", alvoDe(1)) == false, "com as portas abertas nenhuma liga")
R.itens.limpar()
-- lençóis: a silhueta é de uma pessoa só, atrás de um pano que ela está vendo
do
	local vistos, falhas, curtos = 0, 0, 0
	for _, it in ipairs({ "varal_1", "varal_2", "varal_3" }) do
		local cf = peca(it):GetPivot()
		for i, c in ipairs(Planta.panos("varal_lencois", HI[it].dado.e)) do for _, lado in ipairs({ 1, -1 }) do
			local meio = cf * V3(c[1], c[2], 0)
			local de = cf * V3(c[1], 0, 8 * lado)
			local s = Planta.sala(de.X, -13, de.Z)
			if s and s.id == "lavanderia" and Planta.livre(de.X, -14, de.Z, 1, 5) then
				em(A, de.X, -14, de.Z, meio)
				ANDAR(0.1)
				local v = S.pano(alvoDe(1))
				if v then
					curtos = curtos + (Planta.panos("varal_lencois", HI[v.id].dado.e)[v.pano][4] < 8 and 1 or 0)
					vistos = vistos + 1
					local e = HI[v.id].modelo:GetPivot()
					local p = e:PointToObjectSpace(v.pos)
					local atras = e * V3(p.X, 0, -v.lado * CO.VULTO.ATRAS)
					if not (Planta.livre(atras.X, -14, atras.Z, 0.9, 5) and math.abs(p.Z) < 0.6 and e:PointToObjectSpace(alvoDe(1).olho).Z * v.lado > 0) then falhas = falhas + 1 end
				end
			end
		end end
	end
	check(curtos == 0 and Planta.panos("varal_lencois", "b")[2][4] < 8, "nunca atrás do pano curto do varal gasto")
	check(vistos >= 6 and falhas == 0, "a silhueta cabe de pé atrás do pano, do outro lado de quem olha (" .. vistos .. " vistas)")
	limpar()
	local cf = peca("varal_3"):GetPivot()
	local ok = false
	for _, l in ipairs({ { "varal_1", 1 }, { "varal_1", -1 }, { "varal_2", 1 }, { "varal_2", -1 }, { "varal_3", 1 }, { "varal_3", -1 } }) do
		local e = peca(l[1]):GetPivot()
		local de = e * V3(0, 0, 9 * l[2])
		if not ok and Planta.livre(de.X, -14, de.Z, 1, 5) then
			em(A, de.X, -14, de.Z, e * V3(0, -5, 0))
			ANDAR(0.1)
			ok = S.POSSIVEL.lencois(alvoDe(1)) == true and S.fazer("lencois", alvoDe(1))
		end
	end
	local ev = ACHAR("vulto", A)
	check(ok and ev ~= nil and ACHAR("vulto", B) == nil and conta("vulto") == 1, "o vulto vai só para quem está olhando")
	check(ev and ev.s == CO.VULTO.S and (ev.lado == 1 or ev.lado == -1) and Planta.panos("varal_lencois")[ev.pano] ~= nil, "com o pano, o lado e o tempo")
	S.perseguindo = true
	check(S.POSSIVEL.lencois(alvoDe(1)) ~= true, "nunca no meio de uma perseguição")
	S.perseguindo = false
end
-- ele na cozinha, visto do restaurante pelo passa-pratos
do
	vai(B, "corredor")
	M.acordar = acordar
	M.pos = V3(64, -14, -20)
	M.acordar()
	ANDAR(0.2)
	P.r.jogadores[1].protegidoAte, P.r.jogadores[2].protegidoAte = math.huge, math.huge
	S.inicio = -math.huge
	em(A, -50, 0, 6, V3(-50, 4.4, -16)) -- longe e de lado: ainda ninguém olhando para ele
	J.olhar(A, V3(0, 0, 1))
	ANDAR(0.1)
	check(S.POSSIVEL.cozinha(alvoDe(1)) == true and S.fazer("cozinha", alvoDe(1)), "ele na cozinha: o diretor pede")
	local ok = ANDAR(12, function() return M.ia.estado == "FUNDO" end)
	check(ok and Planta.sala(M.pos.X, 1, M.pos.Z).id == "cozinha" and (M.pos - V3(-50, 0, -41.8)).Magnitude < 1.5, "aparece parado na cozinha, atrás da ilha (" .. M.ia.estado .. " " .. tostring(M.pos) .. ")")
	check(ctx.linha(V3(-50, 4.6, 6), M.pos + V3(0, 4.6, 0)), "e quem está no salão o vê pelo passa-pratos")
	M.ocultar()
	M.acordar = function() end
end
-- a cadeira que vira
do
	local it, e = HI.cadeira_vira, Po.porId.restaurante
	local m = it.modelo
	local antes, caixas = m:GetPivot(), {}
	for i, c in ipairs(H.hotel.caixas[it.dado]) do caixas[i] = c.CFrame end
	check(#caixas > 0, "a cadeira tem colisão")
	em(A, -50, 0, 4, antes.Position + V3(0, 3, 0))
	ANDAR(0.1)
	check(S.POSSIVEL.cadeira(alvoDe(1)) ~= true and S.fazer("cadeira", alvoDe(1)) == false and m:GetPivot() == antes, "com alguém olhando ela não se mexe")
	J.olhar(A, V3(-1, 0, 0))
	limpar()
	ANDAR(0.1)
	check(S.POSSIVEL.cadeira(alvoDe(1)) == true and S.fazer("cadeira", alvoDe(1)) and conta("som3d", "cadeira_arrasta") == 1, "ninguém olhando: ela se arrasta")
	local cf = m:GetPivot()
	local para = V3(e.centro.X - cf.X, 0, e.centro.Z - cf.Z).Unit
	check(cf.LookVector:Dot(para) > 0.99 and antes.LookVector:Dot(para) < 0.6, "e fica virada para a porta")
	local junto = true
	for i, c in ipairs(H.hotel.caixas[it.dado]) do if (cf:ToObjectSpace(c.CFrame).Position - antes:ToObjectSpace(caixas[i]).Position).Magnitude > 0.02 then junto = false end end
	check(junto, "a colisão vai junto")
	check(S.POSSIVEL.cadeira(alvoDe(1)) ~= true and S.fazer("cadeira", alvoDe(1)) == false, "uma vez por partida")
	S.iniciar()
	check((m:GetPivot().Position - antes.Position).Magnitude < 1e-3 and m:GetPivot().LookVector:Dot(antes.LookVector) > 0.9999 and (H.hotel.caixas[it.dado][1].Position - caixas[1].Position).Magnitude < 1e-3, "na partida seguinte ela volta ao lugar")
end
-- 7. o jantar de ninguém: começa com o salão vazio, cala quando alguém chega perto de uma mesa, uma vez só
do
	local e = Po.porId.restaurante
	local function rodada(entra)
		S.passo = function() end
		IR(A, V3(-24, 3, 10))
		if e.aberta then ctx.usarPorta(A, e) end
		ANDAR(1)
		S.passo = S.passo_
		S.iniciar()
		S.st.ultimoEvento, S.st.dur = -math.huge, math.huge -- o diretor não escolhe mais nada enquanto isto
		limpar()
		entra()
	end
	rodada(function()
		IR(A, V3(-24, 3, 10))
		ANDAR(1)
		check(conta("som3d", "jantar_fantasma") == 0, "com a porta fechada, silêncio")
		ctx.usarPorta(A, e)
		ANDAR(0.6)
		check(conta("som3d", "jantar_fantasma") == 1, "a porta se abre: vozes e talheres")
		local ev = ACHAR("som3d")
		check(ev.id == "jantar" and ev.dur >= CO.JANTAR.S[1] and ev.dur <= CO.JANTAR.S[2] and conta("cala") == 0, "por 4 a 6 segundos")
		IR(A, V3(-36, 3, 8))
		ANDAR(0.2)
		check(conta("cala") == 1 and ACHAR("cala").id == "jantar", "a oito studs de uma mesa, corta de uma vez")
		IR(A, FORA)
		ANDAR(8)
		IR(A, V3(-32, 3, 10))
		ANDAR(8)
		check(conta("som3d", "jantar_fantasma") == 1, "uma vez por partida")
	end)
	rodada(function()
		ctx.usarPorta(A, e)
		ANDAR(CO.JANTAR.S[2] + 0.5)
		check(conta("som3d", "jantar_fantasma") == 1 and conta("cala") == 0, "ninguém entra: acaba sozinho")
	end)
	rodada(function()
		S.st.ultimoEvento = ctx.agora()
		ctx.usarPorta(A, e)
		IR(A, V3(-32, 3, 10))
		ANDAR(1)
		check(conta("som3d", "jantar_fantasma") == 0, "nunca colado em outro susto")
	end)
end
-- 8. quem se esconde na geladeira ou debaixo da mesa
for _, e in ipairs(ctx.Esconderijos.lista) do
	local k = e.modelo:GetAttribute("Peca") or ""
	if e.sala == "cozinha" and k == "geladeira_industrial" then
		check(e.som == "geladeira_fecha" and e.somAbre == "geladeira_abre" and e.prompt:GetAttribute("Objeto") == "geladeira", "a geladeira tem o som e o nome dela")
	elseif k == "mesa_banquete" then
		check(e.tipo == "cama" and e.prompt:GetAttribute("Objeto") == "mesa", "debaixo da mesa do banquete")
	end
end
check(#H.diagnostico.erros == 0 and S.diag.falhas <= 4, "nenhum erro nos laços: " .. table.concat(H.diagnostico.erros, " | "))
FIM()
