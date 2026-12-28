-- FACELESS-SISTEMAS: a etapa "identificar a imitação". Regras puras (reflexo obedece, o falso não, sinais com o tempo, nunca tranca) e a etapa
-- inteira no servidor com 1 e com 4 pessoas: acerto, erro com caçada, três erros, tempo, dono que sai e corpo que o Roblox não entrega.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local Config, R, Planta = require(SHARED.Config), require(SHARED.ReflexoRegra), require(SHARED.Planta)
local C = Config.IMITACAO.RODA
local V = Vector3.new
local function plano(a, b) return (V(a.X, 0, a.Z) - V(b.X, 0, b.Z)).Magnitude end

-- 1. sorteio -----------------------------------------------------------------------------------------------------------------
local pontos = {}
for _, p in ipairs(Planta.montar().dados.REFLEXOS) do table.insert(pontos, V(Planta.ponto(p))) end
check(#pontos >= C.QUANTOS + 3, "pontos de sobra para as figuras")
for i, p in ipairs(pontos) do
	check(Planta.livre(p.X, p.Y + 0.2, p.Z, 1.5, 9) == true, "ponto " .. i .. " em piso livre")
	for j = i + 1, #pontos do check(plano(p, pontos[j]) >= 6, "pontos " .. i .. " e " .. j .. " separados") end
	check(plano(p, V(30, 0, 40)) >= 9 and plano(p, V(30, 0, 40)) <= 32, "ponto " .. i .. " nem na porta do elevador nem longe dele")
end
local function donos(n)
	local t = {}
	for i = 1, n do t[i] = { id = 100 + i, pos = V(24 + i, 3, 45), lanterna = i % 2 == 0, agachado = false, caido = false } end
	return t
end
local falsos, primeiros = {}, {}
for n = 1, 4 do
	for s = 1, 60 do
		local st, d = R.nova(), donos(n)
		local fs = R.sortear(st, d, pontos, C, RNG(s * 977 + n), 50, false)
		local nf, por = 0, {}
		for i, f in ipairs(fs) do
			nf = nf + (f.falso and 1 or 0)
			por[f.dono] = (por[f.dono] or 0) + 1
			for _, g in ipairs(d) do check(plano(f.pos, g.pos) >= C.LONGE, "ninguém ganha figura em cima") end
			for j = i + 1, #fs do check(f.pos ~= fs[j].pos, "cada figura no seu ponto") end
			check(f.lanterna == (f.dono % 2 == 0) and not f.agachado, "começa igual ao dono: olhar só não entrega")
			if f.falso then falsos[i] = true end
		end
		for _, g in ipairs(d) do check(por[g.id] >= math.floor(C.QUANTOS / n) and por[g.id] <= math.ceil(C.QUANTOS / n), "figuras divididas entre os donos") end
		check(#fs == C.QUANTOS and nf == 1, "quatro figuras, uma falsa")
		check(st.fase == "roda" and st.rodas == 1 and st.livre == 50 + C.ESPERA, "a roda começa")
	end
end
for i = 1, C.QUANTOS do check(falsos[i], "o falso pode ser a figura " .. i) end

-- 2. obedecer: cada piscada do dono chega inteira, com atraso; o falso não pisca; no pesadelo pisca tarde
do
	local st = R.nova()
	local d = donos(1)
	d[1].lanterna = true
	R.sortear(st, d, pontos, C, RNG(5), 0, true)
	local sonda, mudancas = { lanterna = true, agachado = false, caido = false }, {}
	local t = 0
	for passo = 1, 218 do
		t = t + 0.1
		if passo % 20 == 0 then sonda.lanterna = not sonda.lanterna end -- pisca a cada 2 s
		if passo == 71 then sonda.agachado = true end
		if passo == 95 then sonda.agachado = false end
		for i, f in ipairs(st.figuras) do
			local antes = f.lanterna
			R.obedecer(f, sonda, t)
			if f.lanterna ~= antes then
				local atraso = t % 2
				if f.falso then check(atraso >= C.TARDE[1] - 0.01 and atraso <= C.TARDE[2] + 0.11, "o falso do pesadelo pisca tarde (" .. atraso .. ")") else check(atraso <= C.ATRASO[2] + 0.11, "o reflexo pisca logo (" .. atraso .. ")") end
				mudancas[i] = (mudancas[i] or 0) + 1
			end
			if passo == 85 then check(f.agachado == not f.falso, "reflexo agacha com o dono, o falso não") end
		end
	end
	for i in ipairs(st.figuras) do check(mudancas[i] == 10, "nenhuma piscada perdida (" .. tostring(mudancas[i]) .. ")") end
	-- sem a manha do pesadelo ele nunca muda; piscada curta também aparece no reflexo
	R.sortear(st, donos(1), pontos, C, RNG(6), 0, false)
	local viu = {}
	for passo = 1, 20 do
		sonda.lanterna, sonda.caido = passo == 5, passo > 10
		for i, f in ipairs(st.figuras) do
			R.obedecer(f, sonda, passo / 10)
			if f.lanterna then viu[i] = true end
		end
	end
	for i, f in ipairs(st.figuras) do
		check((viu[i] == true) == not f.falso, "piscada de um décimo aparece em todo reflexo e nunca no falso")
		check(f.caido == not f.falso, "o reflexo cai com o dono; o falso fica de pé")
	end
end

-- 3. olhar, sinais, aproximação, de onde ele surge
do
	local st = R.nova()
	local d = donos(2)
	R.sortear(st, d, pontos, C, RNG(9), 0, false)
	local longe, perto = { id = 101, pos = V(-20, 3, 10) }, { id = 102, pos = V(24, 3, 40) }
	for _, f in ipairs(st.figuras) do
		local alvo = R.mirar(f, { longe, perto })
		if f.falso then check(plano(alvo, f.pos) <= math.min(plano(longe.pos, f.pos), plano(perto.pos, f.pos)) + 0.01, "ele encara quem está mais perto")
		else check(alvo == (f.dono == 101 and longe.pos or perto.pos), "o reflexo se vira para o dono") end
	end
	local antes = 0
	for t = 0, C.LIMITE do
		st.tempo = t
		local s = R.sinais(st, C)
		local n = (s.dica and 1 or 0) + (s.fala and 1 or 0) + (s.anda and 1 or 0) + s.inclina
		check(n >= antes, "os sinais só aumentam")
		antes = n
	end
	check(antes == 4, "no fim todos os sinais estão à mostra")
	st.tempo, st.erros = 5, 1
	check(R.sinais(st, C).fala == true, "depois de um erro ele se entrega mais cedo")
	local f = { pos = V(12, 0, 30), falso = true }
	for _ = 1, 20 do
		local p = R.chegar(f, V(25, 3, 44), C, function() return true end)
		if not p then break end
		check(plano(p, V(25, 0, 44)) < plano(f.pos, V(25, 0, 44)), "chega mais perto")
		f.pos = p
	end
	check(plano(f.pos, V(25, 0, 44)) >= C.ANDA_PERTO - 0.01, "nunca encosta sem aviso")
	check(R.chegar({ pos = V(12, 0, 30) }, V(25, 3, 44), C, function() return false end) == nil, "vigiado, fica parado")
	for s = 1, 40 do
		local rng = RNG(s * 31)
		local g = {}
		for i = 1, 4 do g[i] = { pos = V(6 + rng() * 22, 3, 21 + rng() * 25) } end
		local p = R.surge({ pos = pontos[s % #pontos + 1] }, pontos, g, C)
		local melhor, d = 0, math.huge
		for _, q in ipairs(pontos) do
			local dq = math.huge
			for _, x in ipairs(g) do dq = math.min(dq, (x.pos - q).Magnitude) end
			melhor = math.max(melhor, dq)
		end
		for _, x in ipairs(g) do d = math.min(d, (x.pos - p).Magnitude) end
		check(d >= math.min(C.SURGE[1], melhor) - 0.01, "ele não surge em cima de ninguém se houver outro lugar")
	end
end

-- 4. apontar: certo, errado, último, tempo
do
	local st = R.nova()
	check(R.apontar(st, 1, 0, C) == nil, "antes da roda não vale")
	R.sortear(st, donos(1), pontos, C, RNG(3), 10, false)
	local falso
	for i, f in ipairs(st.figuras) do if f.falso then falso = i end end
	check(R.apontar(st, falso, 10.5, C) == nil, "ninguém acerta por acidente logo que elas chegam")
	check(R.apontar(st, 9, 20, C) == nil and st.erros == 0, "figura que não existe não conta erro")
	for n = 1, C.CHANCES do
		check(R.apontar(st, falso % 4 + 1, 20, C) == (n == C.CHANCES and "ultimo" or "errado"), "erro " .. n)
		check(st.fase == (n == C.CHANCES and "fim" or "castigo"), "fase depois do erro " .. n)
		if n < C.CHANCES then
			check(R.apontar(st, falso, 21, C) == nil, "durante a caçada não se aponta")
			check(not R.volta(st, 20 + C.CASTIGO[1] - 1, false, true, C), "a caçada dura um pouco")
			check(not R.volta(st, 20 + C.CASTIGO[1] + 1, true, true, C), "enquanto ele persegue não volta")
			check(R.volta(st, 20 + C.CASTIGO[1] + 1, false, true, C), "perdeu de vista: a roda volta")
			check(not R.volta(st, 20 + C.CASTIGO[1] + 1, false, false, C) and R.volta(st, 20 + C.CASTIGO[1] + C.VOLTA + 1, false, false, C), "saguão vazio: espera mais um pouco e volta")
			check(R.volta(st, 20 + C.CASTIGO[2], true, false, C), "nunca fica presa na caçada")
			R.sortear(st, donos(1), pontos, C, RNG(3 + n), 10, false)
			for i, f in ipairs(st.figuras) do if f.falso then falso = i end end
		end
	end
	st = R.nova()
	R.sortear(st, donos(1), pontos, C, RNG(4), 10, false)
	check(R.apontar(st, nil, 11, C) == "errado", "tempo esgotado conta como erro")
end

-- 5. no servidor ---------------------------------------------------------------------------------------------------------------
local function figuras() return ctx.roteiro.reflexos.st and ctx.roteiro.reflexos.st.figuras or {} end
local function achar(falso) for _, f in ipairs(figuras()) do if f.falso == falso then return f end end end
local function eventos(fase)
	local n, ult = 0, nil
	for _, e in ipairs(EVENTOS) do if e[2].tipo == "reflexo" and e[2].fase == fase then n, ult = n + 1, e[2] end end
	return n, ult
end
local function noMundo() local n = 0 for _, m in ipairs(workspace:GetDescendants()) do if m.Name == "Reflexo" then n = n + 1 end end return n end
--- sobe com n pessoas e vai direto ao código certo
local function noCodigo(n, opts)
	EVENTOS = {}
	PALCO.agenda = {}
	opts = opts or {}
	opts.semente = 20 + n
	PALCO.subir(opts)
	local ps = {}
	for i = 1, n do
		ps[i] = JOGADOR(700 + i, V(20 + i * 2, 3, 45))
		ps[i].Character.Humanoid.HipHeight = 2
		local tronco = Instance.new("Part")
		tronco.Name, tronco.CFrame = "UpperTorso", ps[i].Character.HumanoidRootPart.CFrame
		tronco.Parent = ps[i].Character
	end
	ANDAR(30, function() return ctx.partida.r.fase == "JOGANDO" end)
	check(ctx.partida.r.fase == "JOGANDO", "partida de " .. n .. " começa")
	ctx.monstro.acordar()
	local cap = ctx.roteiro.cap
	cap.etapa = "codigo"
	for i, p in ipairs(ps) do IR(p, V(23 + i, 3, 45)) end
	ANDAR(0.2)
	ctx.assombro.parar()
	check(ctx.partida.acao(ps[1], "codigo", { cap.codigo[1], cap.codigo[2], cap.codigo[3] }) == true and cap.etapa == "imitacao", "o código certo chama a etapa")
	return ps, cap
end
local function errosDoServidor() return table.concat(H.diagnostico.erros, " | ") end

for _, n in ipairs({ 1, 4 }) do
	local ps, cap = noCodigo(n)
	local X, M, J = ctx.roteiro.reflexos, ctx.monstro, ctx.Jogadores
	check(ctx.Luzes.ligados.terreo == false and M.ia.estado == "OCULTO", "o saguão apaga e ele some: agora é um dos reflexos")
	check(ctx.roteiro.elev.fase == "parado", "o elevador não abre ainda")
	J.ligar(ps[1], true)
	ctx.loja.dados(ps[1], { itens = { lanterna = true }, saldo = {}, config = {} }) -- comprou a lanterna especial
	ps[1]:SetAttribute("Itens", nil) -- a lista do servidor é que vale (quem testa no Roblox de verdade nem tem atributos)
	ANDAR(C.APAGA + 0.2)
	check(#figuras() == 4 and noMundo() == 4 and eventos("chegam") == 1, "quatro figuras de pé (" .. noMundo() .. ")")
	for _, f in ipairs(figuras()) do check(f.modelo:GetAttribute("Itens") == (f.dono == ps[1].UserId and "lanterna" or ""), "o reflexo leva o que o dono comprou: " .. tostring(f.modelo:GetAttribute("Itens"))) end
	check(ctx.partida.resumo().capitulo.texto == "obj_imitacao", "objetivo na tela")
	for _, f in ipairs(figuras()) do
		local raiz = f.modelo.HumanoidRootPart
		check(math.abs(raiz.Position.Y - 3) < 0.01 and plano(raiz.Position, f.pos) < 0.01, "pés no piso")
		check(raiz.Anchored and not f.modelo.Head.Anchored, "só a raiz fica presa")
		local solto, partes = true, 0
		for _, p in ipairs(f.modelo:GetDescendants()) do
			if p:IsA("BasePart") then
				partes = partes + 1
				solto = solto and not p.CanCollide and not p.CanQuery and not p.CanTouch and p.CollisionGroup == "Figura"
			end
		end
		check(solto and partes >= 3 and f.modelo:FindFirstChild("UpperTorso") ~= nil, "ninguém esbarra nela nem ela tapa a visão dele, mesmo com o Humanoid religando a colisão do tronco")
		check(f.modelo:GetAttribute("Canhoto") == not f.falso, "reflexo segura a lanterna na mão trocada")
		check(f.modelo.Head:FindFirstChild("Feixe") ~= nil and f.modelo:HasTag("Reflexo"), "o cliente sabe iluminar")
		check(f.modelo.Humanoid.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None, "sem nome em cima")
		check(f.prompt:GetAttribute("Nome") == ctx.porId(f.dono).DisplayName, "o botão diz de quem é o reflexo")
	end
	-- todos piscam: só os reflexos obedecem
	local antes = achar(true).lanterna
	for _, p in ipairs(ps) do J.ligar(p, true) end
	ANDAR(1)
	local acesos = 0
	for _, f in ipairs(figuras()) do if f.modelo:GetAttribute("Lanterna") then acesos = acesos + 1 end check(f.falso or f.modelo:GetAttribute("Lanterna") == true, "reflexo acende com o dono") end
	for _, p in ipairs(ps) do J.ligar(p, false) J.agachar(p, true) end
	ANDAR(1)
	for _, f in ipairs(figuras()) do
		check(f.modelo:GetAttribute("Lanterna") == (f.falso and antes or false) and f.modelo:GetAttribute("Agachado") == not f.falso, "apagou e agachou: " .. (f.falso and "o falso não" or "o reflexo sim"))
		local o = f.modelo:GetAttribute("Olhar")
		local dono = ctx.porId(f.dono).Character.HumanoidRootPart.Position
		if not f.falso then check(o:Dot((V(dono.X, 0, dono.Z) - V(f.pos.X, 0, f.pos.Z)).Unit) > 0.9, "vira para o dono") end
	end
	for _, p in ipairs(ps) do J.agachar(p, false) end
	-- apontar de longe não vale; apontar um reflexo solta a criatura
	local bom, ruim = achar(true), achar(false)
	IR(ps[1], V(-20, 3, 20))
	check(ctx.roteiro.usar(ps[1], "reflexo", bom.i) == false and X.fase() == "roda", "de longe não vale")
	IR(ps[1], ruim.pos + V(4, 3, 0))
	ANDAR(C.ESPERA)
	USAR(ruim.prompt, ps[1])
	check(X.fase() == "castigo" and X.diag.errados == 1 and select(2, eventos("errado")).chances == C.CHANCES - 1, "errou: conta e avisa quantas chances restam")
	check(M.ia.estado == "CHASE" and M.modelo:GetAttribute("Oculto") == false, "ele surge e persegue")
	local perto = math.huge
	for _, p in ipairs(ps) do perto = math.min(perto, (p.Character.HumanoidRootPart.Position - M.pos).Magnitude) end
	check(perto >= C.SURGE[1] - 0.5 and math.abs(M.pos.Y) < 0.1, "a distância justa (" .. math.floor(perto) .. ")")
	local onde = M.pos
	ANDAR(C.GRITO - 0.3)
	check((M.pos - onde).Magnitude < 0.1 and M.modelo:GetAttribute("Acao") == "grito", "grita parado antes de correr")
	check(noMundo() == 0, "as figuras quebraram")
	check(ctx.partida.resumo().capitulo.texto == "obj_castigo", "o objetivo manda fugir")
	check(cap.etapa == "imitacao" and ctx.roteiro.elev.fase == "parado", "o elevador continua fechado")
	for _, p in ipairs(ps) do ctx.partida.r.jogadores[p.UserId].protegidoAte = MOCK_TIME + 60 end
	M.ia.estado = "PATROL"
	ANDAR(C.CASTIGO[1] + C.VOLTA + C.APAGA + 3, function() return X.fase() == "roda" end)
	check(X.fase() == "roda" and #figuras() == 4 and M.ia.estado == "OCULTO" and X.diag.rodas == 2, "a roda recomeça com ele entre elas")
	-- sem ninguém apontar: a frase repetida, sempre igual e rotulada
	IR(ps[1], V(26, 3, 44))
	ANDAR(C.REPETE * 3)
	local falas, fala = eventos("fala")
	check(falas >= 3 and fala.id == achar(true).dono and fala.i >= 1 and fala.i <= 3, "o falso repete a mesma frase (" .. falas .. ")")
	for _, e in ipairs(EVENTOS) do if e[2].fase == "fala" then check(e[2].i == fala.i, "frase sempre igual") end end
	-- de costas para ele: chega mais perto; olhando, não
	local f0 = achar(true)
	for i, p in ipairs(ps) do
		IR(p, V(-25 + i * 2, 3, 13))
		J.olhar(p, V(0, 0, -1))
	end
	local d0 = f0.pos
	ANDAR(C.ANDA + 12, function() return X.diag.passos > 0 end)
	check(X.diag.passos > 0 and (f0.pos - d0).Magnitude > 1 and plano(f0.modelo.HumanoidRootPart.Position, f0.pos) < 0.01, "sem ninguém olhando ele chega mais perto, sem som de passo")
	-- apontar certo
	local certo = achar(true)
	IR(ps[1], certo.pos + V(0, 3, 5))
	ANDAR(0.2)
	USAR(certo.prompt, ps[1])
	check(X.fase() == "certo" and certo.modelo:GetAttribute("Revelado") == true and certo.modelo:FindFirstChild("RostoLiso") ~= nil, "o rosto dele some")
	check(select(2, eventos("certo")).quem == ps[1].Name, "todos sabem quem achou")
	ANDAR(C.REVELA + 1)
	check(cap.etapa == "elevador" and cap.descobriu == true and ctx.roteiro.elev.fase ~= "parado" and noMundo() == 0, "o elevador abre")
	check(ctx.Luzes.ligados.terreo == true and M.ia.estado == "OCULTO", "a luz volta e há tempo para respirar")
	ANDAR(C.RESPIRO)
	check(M.ia.estado ~= "OCULTO", "depois ele volta a rondar")
	check(errosDoServidor() == "", "servidor sem erro com " .. n .. ": " .. errosDoServidor())
	for _, p in ipairs(ps) do SAIR(p) end
	Boot._reiniciar()
end

-- 6. três erros, tempo, dono que sai, corpo que não vem
do
	local ps, cap = noCodigo(2)
	local X, M = ctx.roteiro.reflexos, ctx.monstro
	for _, p in ipairs(ps) do ctx.partida.r.jogadores[p.UserId].protegidoAte = MOCK_TIME + 9999 end
	ANDAR(C.APAGA + C.ESPERA + 0.5)
	-- um dono sai do jogo: recomeça sem castigo
	SAIR(ps[2])
	ANDAR(0.3)
	check(X.st.erros == 0 and X.fase() == "apaga", "dono que sai não conta erro")
	ANDAR(C.APAGA + 0.3)
	check(#figuras() == 4 and figuras()[1].dono == ps[1].UserId and figuras()[4].dono == ps[1].UserId, "os reflexos agora são de quem ficou")
	-- o tempo só corre com gente no saguão
	IR(ps[1], V(42, 3, 10))
	ANDAR(5)
	check(X.st.tempo < 1, "saguão vazio: o tempo espera")
	IR(ps[1], V(26, 3, 44))
	ANDAR(C.LIMITE + 1, function() return X.fase() == "castigo" end)
	local _, ev = eventos("errado")
	check(X.fase() == "castigo" and ev ~= nil and ev.quem == nil and X.st.erros == 1, "o tempo acabou: ele cansa de esperar")
	for i = 2, C.CHANCES do
		M.ia.estado = "PATROL"
		ANDAR(C.CASTIGO[2] + C.APAGA + C.ESPERA + 6, function() return X.fase() == "roda" and MOCK_TIME >= X.st.livre end)
		local ruim = achar(false)
		IR(ps[1], ruim.pos + V(4, 3, 0))
		ANDAR(0.1)
		USAR(ruim.prompt, ps[1])
	end
	check(X.diag.errados == C.CHANCES and select(1, eventos("ultimo")) == 1, "último erro")
	ANDAR(C.GRITO + 0.5)
	check(cap.etapa == "elevador" and cap.descobriu == false and M.ia.estado ~= "OCULTO", "o elevador abre assim mesmo, com ele solto")
	check(errosDoServidor() == "", "servidor sem erro nos erros: " .. errosDoServidor())
	for _, p in ipairs({ ps[1] }) do SAIR(p) end
	Boot._reiniciar()
end
do -- o Roblox não entrega corpo nenhum: a partida segue
	local ps, cap = noCodigo(1, { corpo = function() return nil end })
	local Im = require(MODS.Imitacao)
	local copia = Im.copia
	Im.copia = function() return nil end
	ANDAR(C.APAGA + 0.5)
	Im.copia = copia
	check(cap.etapa == "elevador" and not cap.descobriu and ctx.roteiro.reflexos.diag.falhas == 1 and ctx.Luzes.ligados.terreo == true, "sem corpo a etapa se resolve sozinha")
	SAIR(ps[1])
	Boot._reiniciar()
end
do -- erro no meio da etapa: registra e segue
	local ps, cap = noCodigo(1)
	ANDAR(C.APAGA + 0.5)
	ctx.roteiro.reflexos.st.figuras[1].fila = nil
	ANDAR(0.3)
	check(cap.etapa == "elevador" and errosDoServidor():find("reflexos") ~= nil, "erro no laço não tranca o capítulo: " .. errosDoServidor())
	SAIR(ps[1])
	Boot._reiniciar()
end
do -- desligada: do código direto para o elevador
	Config.IMITACAO.LIGADA = false
	local ps, cap
	EVENTOS, PALCO.agenda = {}, {}
	PALCO.subir({ semente = 3 })
	ps = { JOGADOR(701, V(24, 3, 45)) }
	ANDAR(30, function() return ctx.partida.r.fase == "JOGANDO" end)
	cap = ctx.roteiro.cap
	cap.etapa = "codigo"
	ctx.partida.acao(ps[1], "codigo", { cap.codigo[1], cap.codigo[2], cap.codigo[3] })
	check(cap.etapa == "elevador" and ctx.imitacao == nil, "LIGADA = false pula a etapa")
	Config.IMITACAO.LIGADA = true
end
FIM()
