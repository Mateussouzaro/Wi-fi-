-- Capítulo 1 inteiro com servidor e cliente juntos, para N jogadores (Story: FACELESS-SISTEMAS). dofile("tests/capitulo.lua")(n). EU joga do começo
-- ao fim pelos mesmos botões e teclas; os colegas ajudam onde o jogo pede gente. A cada fase confere o que aparece na tela e o que soa.
return function(N)
	dofile("tests/dupla.lua")
	local loja = DATASTORE_MEMORIA()
	DUPLA.subir({ outros = N - 1, loja = loja, semente = 7 + N })
	local Config, Textos, Planta = require(SHARED.Config), require(SHARED.Textos), require(SHARED.Planta)
	local Estado, Hud, Camera, Paineis = CLI("Estado"), CLI("Hud"), CLI("CameraControle"), CLI("Paineis")
	local MV, Som, Mundo = CLI("MonstroVisual"), CLI("Som"), CLI("Mundo")
	local R, M, P = ctx.roteiro, ctx.monstro, ctx.partida
	local CC = Config.CAPITULO
	local function L(k, v) return Textos.t("pt", k, v) end
	local function limpo(quando)
		local l = {}
		for k, v in pairs(DIAG.falhas) do table.insert(l, k .. ": " .. tostring(v):sub(1, 400)) end
		check(#l == 0, "cliente sem erro " .. quando .. ": " .. table.concat(l, " | "))
		check(#H.diagnostico.erros == 0, "servidor sem erro " .. quando .. ": " .. table.concat(H.diagnostico.erros, " | "):sub(1, 400))
		DIAG.falhas = {}
		H.diagnostico.erros = {}
	end
	local function botao(id)
		if typeof(id) == "Instance" then return id end -- o próprio botão
		local s = R.itens.soltos[id]
		return s and s.modelo:FindFirstChild("Ponto").Prompt or R.itens.fixos[id].prompt
	end
	local function usar(id, plr) CHEGAR(plr, botao(id)) USAR(botao(id), plr) end
	local PPS = game:GetService("ProximityPromptService")
	--- EU chega perto, a placa aparece com o verbo certo e a pessoa aperta
	local function usarEu(id, verbo)
		local b = botao(id)
		CHEGAR(EU, b)
		b.Style = Enum.ProximityPromptStyle.Custom
		FIRE(PPS.PromptShown, b)
		QUADRO()
		if verbo then check(VEJO(require(game:GetService("ReplicatedStorage").Shared.Textos).alto(L("ac_" .. verbo))) ~= nil, "placa de usar diz '" .. L("ac_" .. verbo) .. "' em " .. tostring(id)) end
		USAR(b, EU)
		FIRE(PPS.PromptHidden, b)
	end
	local todos = { EU }
	for _, c in ipairs(COLEGAS) do table.insert(todos, c) end
	local function outro(i) return COLEGAS[i] or EU end
	limpo("ao subir")
	check(EU:GetAttribute("ClientePronto") == true, "tela de carregamento liberada")

	-- espera e abertura
	JOGAR(1)
	check(VEJO(L("obj_espera")) ~= nil, "enquanto espera o objetivo diz isso")
	JOGAR(5.2, function() return ACHAR("intro") ~= nil end)
	check(ACHAR("intro") and ACHAR("intro").n == N, "abertura com " .. N .. " pessoa(s)")
	JOGAR(1.2)
	check(Camera.qual == "cena" and Camera.emCena(), "a abertura é da câmera")
	check(CAM.CameraType == Enum.CameraType.Scriptable, "câmera roteirizada na abertura")
	local c0 = CAM.CFrame.Position
	check(Planta.sala(c0.X, c0.Y, c0.Z).id == "saguao", "a tomada começa dentro do saguão")
	check(VEJO(L("intro_1")) ~= nil, "primeira fala na legenda")
	JOGAR(3)
	local fala2 = N > 1 and L("intro_2", { n = Textos.numero("pt", N) }) or L("intro_2_so")
	check(VEJO(fala2) ~= nil, "segunda fala diz quantos entraram: " .. fala2)
	JOGAR(2.8)
	check(VEJO(L("intro_3", { m = Textos.numero("pt", N + 1) })) ~= nil, "terceira fala: mais um vai sair")
	JOGAR(3, function() return P.r.fase == "JOGANDO" end)
	JOGAR(0.6)
	check(P.r.fase == "JOGANDO" and Camera.qual == "primeira", "a câmera volta aos olhos do jogador")
	check(VEJO(L("obj_chave")) ~= nil and VEJO(L("cap_1")) ~= nil, "título do capítulo e primeiro objetivo na tela")
	check(EU.CameraMode == Enum.CameraMode.LockFirstPerson, "primeira pessoa travada")
	limpo("na abertura")

	-- lanterna, correr, agachar pelos comandos
	ENTRADA(true, "F") ENTRADA(false, "F")
	JOGAR(0.3)
	check(EU:GetAttribute("Lanterna") == true and TOCOU("lanterna") > 0, "tecla F acende a lanterna e faz clique")
	ENTRADA(true, "LeftShift")
	JOGAR(0.2)
	check(Hud.querCorrer == true, "Shift pede para correr")
	ENTRADA(false, "LeftShift")
	ENTRADA(true, "C") ENTRADA(false, "C")
	JOGAR(0.5)
	check(EU:GetAttribute("Agachado") == true and EU.Character.Humanoid.CameraOffset.Y < -0.8, "C agacha e a câmera desce")
	ENTRADA(true, "C") ENTRADA(false, "C")
	JOGAR(0.5)
	check(math.abs(EU.Character.Humanoid.CameraOffset.Y) < 0.05, "C de novo levanta")
	limpo("nos comandos")

	-- 1. chave e apagão
	local porta = ctx.Portas.porId.servico
	IR(EU, porta.centro + Vector3.new(0, 3, 4))
	QUADRO()
	ctx.usarPorta(EU, porta)
	QUADRO()
	check(VEJO(L("av_tranca_chave")) ~= nil and TOCOU("trancada") > 0, "porta trancada avisa e faz barulho")
	if R.itens.onde("Chave") then usarEu("Chave", "pegar") end
	QUADRO()
	check(R.cap.etapa == "energia" and VEJO(L("achou_chave", { quem = EU.Name })) ~= nil, "a chave aparece como notícia para todos")
	JOGAR(CC.APAGA_DEPOIS + 0.4)
	check(TOCOU("apagao") > 0 and VEJO(L("apagao")) ~= nil, "apagão com som e frase")
	M.ocultar()
	M.acordar = function() end
	limpo("no apagão")

	-- 2. geradores
	usarEu("gerador1", "ligar")
	JOGAR(0.3)
	check(TOCOU("gerador_liga") > 0, "gerador pega")
	usar("gerador2", outro(1))
	JOGAR(1.8)
	check(R.cap.etapa == "fusiveis" and VEJO(L("energia")) ~= nil, "energia voltou na tela")
	limpo("nos geradores")

	-- 3. fusíveis
	JOGAR(6, function() return VEJO(L("leg_fusiveis")) ~= nil end)
	check(VEJO(L("leg_fusiveis")) ~= nil, "a legenda diz as três zonas dos fusíveis")
	local zonas = { L("zona_andar"), L("zona_cozinha"), L("zona_subsolo") }
	check(VEJO(L("obj_fusiveis", { a = 0, b = 3, f = table.concat(zonas, "\n") })) ~= nil, "o objetivo diz onde falta procurar")
	for i = 1, 3 do
		local movel = MOVEL_DO(i)
		if movel then usarEu(movel, R.itens.fixos[movel].abre.grupos and "abrir" or "procurar") end
		usarEu("Fusivel" .. i, "pegar")
		table.remove(zonas, 1)
		JOGAR(0.2)
		check(i == 3 or VEJO(L("obj_fusiveis", { a = i, b = 3, f = table.concat(zonas, "\n") })) ~= nil, "achou o fusível " .. i .. ": a zona dele sai da lista")
	end
	JOGAR(0.3)
	check(VEJO(L("obj_caixa", { a = 0, b = 3 })) ~= nil, "objetivo vira a caixa de fusíveis")
	usarEu("caixa", "colocar")
	JOGAR(0.3)
	check(R.cap.etapa == "gravacoes" and TOCOU("disjuntor") > 0, "fusíveis no lugar")
	limpo("nos fusíveis")

	-- um esconderijo no caminho: entrar, ver de dentro, prender o ar, sair
	local arm
	for _, e in ipairs(ctx.Esconderijos.lista) do if e.tipo == "armario" then arm = e break end end
	IR(EU, arm.corpo + Vector3.new(0, 0, 0))
	P.esconder(EU, arm.id)
	JOGAR(0.6)
	check(Estado.vida() == "escondido" and Camera.qual == "esconderijo", "dentro do armário a câmera é a do esconderijo")
	check(VEJO(L("esc_sair"):upper()) ~= nil, "a placa oferece sair")
	P.checar(arm.id, true, function() end)
	QUADRO()
	check(VEJO(L("esc_viu")) ~= nil, "ele viu entrar: aviso na tela")
	ENTRADA(true, "Space")
	JOGAR(0.4)
	check(EU:GetAttribute("Ar") < 100, "Espaço prende a respiração")
	JOGAR(9, function() return Estado.vida() ~= "escondido" or ACHAR("respirar_fim", EU) ~= nil end)
	ENTRADA(false, "Space")
	if Estado.vida() == "escondido" then
		ENTRADA(true, "E") ENTRADA(false, "E")
		JOGAR(0.4)
	end
	JOGAR(1.5, function() return not Camera.emCena() end) -- se ele achou, a cena do susto passa primeiro
	JOGAR(0.1)
	check(Estado.vida() == "vivo" and Camera.qual == "primeira", "sair devolve o jogo (" .. Estado.vida() .. ", " .. tostring(Camera.qual) .. ")")
	limpo("no esconderijo")

	-- 4. fitas
	for i = 1, 3 do
		for _, p in ipairs(todos) do IR(p, Vector3.new(44, 3, 10)) end
		usarEu("gravador", "assistir")
		JOGAR(1.5)
		check(Paineis.qual() == "fita", "fita " .. i .. " abre na TV")
		JOGAR(CC.GRAVACAO_S - 1.2)
		check(Paineis.qual() ~= "fita" and VEJO(L("fita_anotou", { i = i, v = R.cap.codigo[i] })) ~= nil, "fita " .. i .. ": número anotado")
	end
	check(R.cap.etapa == "codigo" and R.cap.codigo[3] == N + 1, "a última fita conta uma pessoa a mais")
	check(ACHAR("fita", EU).valor == N + 1 and ACHAR("fita", EU).n == N, "a fita desenha N + 1 vultos")
	limpo("nas fitas")

	-- 5. código, digitado de verdade
	usarEu("teclado")
	QUADRO()
	check(Paineis.qual() == "teclado", "teclado abre")
	local NOMES = { [0] = "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
	local function digitar(a, b, c) for _, n in ipairs({ a, b, c }) do ENTRADA(true, NOMES[n]) ENTRADA(false, NOMES[n]) end ENTRADA(true, "Return") ENTRADA(false, "Return") end
	local c = R.cap.codigo
	digitar((c[1] + 1) % 10, c[2], c[3])
	JOGAR(0.3)
	check(Paineis.qual() == "teclado" and TOCOU("erro") > 0 and R.cap.etapa == "codigo", "código errado: erro e tenta de novo")
	JOGAR(2)
	digitar(c[1], c[2], c[3])
	JOGAR(0.4)
	check(R.cap.etapa == "imitacao" and TOCOU("elevador_ding") > 0, "código certo chama o elevador, que não abre ainda")
	JOGAR(1.2)
	check(Paineis.qual() == nil, "o teclado fecha sozinho")
	limpo("no teclado")

	-- 5b. a imitação: quatro reflexos no escuro, um não obedece. EU erra uma vez (só na partida de um) e depois acha
	local X, RC, Corpos = R.reflexos, Config.IMITACAO.RODA, CLI("Corpos")
	local function figura(falso) for _, f in ipairs(X.st.figuras) do if f.falso == falso then return f end end end
	local function noAparelho(f) return Corpos._corpos[Corpos._figuras[f.modelo]] end
	local function acender(sim) -- EU pela tecla, os colegas pelo pedido deles
		if (EU:GetAttribute("Lanterna") == true) ~= sim then ENTRADA(true, "F") ENTRADA(false, "F") end
		for _, p in ipairs(COLEGAS) do ctx.Jogadores.ligar(p, sim) end
		JOGAR(1)
	end
	local function acesa(f) return f.modelo.Head.Feixe:FindFirstChildWhichIsA("SpotLight").Enabled end
	for i, p in ipairs(todos) do IR(p, Vector3.new(29 - i, 3, 45)) end
	JOGAR(RC.APAGA + 1)
	check(X.fase() == "roda" and VEJO(L("reflexo_tit")) ~= nil and VEJO(L("obj_imitacao")) ~= nil, "título e objetivo da etapa")
	acender(true)
	for i, f in ipairs(X.st.figuras) do
		local a = noAparelho(f)
		check(a ~= nil and a.some == 0 and a.halo ~= nil, "figura " .. i .. " surgiu do escuro neste aparelho")
		check(f.falso or (acesa(f) and a.lanterna ~= nil), "reflexo " .. i .. " acende com o dono, com a lanterna na mão")
		check(a.pesos.parado > 0.9, "figura " .. i .. " respira")
		local o, lv = f.modelo:GetAttribute("Olhar"), f.modelo.HumanoidRootPart.CFrame.LookVector
		check(Vector3.new(o.X, 0, o.Z).Unit:Dot(Vector3.new(lv.X, 0, lv.Z).Unit) > 0.98, "figura " .. i .. " vira o corpo para quem ela olha")
	end
	local antes = acesa(figura(true))
	acender(false)
	for _, f in ipairs(X.st.figuras) do check(acesa(f) == (f.falso and antes), "apagou: " .. (f.falso and "o falso fica como estava" or "o reflexo apaga junto")) end
	acender(true)
	for _, f in ipairs(X.st.figuras) do check((noAparelho(f).pesos.lanterna_e or 0) > 0.9 == not f.falso, "o reflexo segura a lanterna na mão esquerda, o falso não") end
	JOGAR(RC.DICA, function() return VEJO(L("reflexo_dica")) ~= nil end)
	check(VEJO(L("reflexo_dica")) ~= nil, "a dica chega se ninguém apontar")
	JOGAR(RC.FALA, function() return VEJO(L("imita_rotulo")) ~= nil end)
	check(VEJO(L("imita_rotulo")) ~= nil and VEJO(ctx.porId(figura(true).dono).DisplayName) ~= nil and TOCOU("sussurro") > 0, "ele fala com o nome do colega, e o texto diz que é mensagem do jogo")
	limpo("na roda")
	if N == 1 then
		local ruim = figura(false)
		usarEu(ruim.prompt, "apontar")
		check(ruim.modelo == nil and X.fase() == "castigo", "apontar um reflexo quebra a roda")
		JOGAR(0.5)
		check(VEJO(L("reflexo_errado")) ~= nil and VEJO(L("obj_castigo")) ~= nil and TOCOU("lampada_quebra") > 0, "a tela diz que errou e o que fazer")
		P.r.jogadores[EU.UserId].protegidoAte = MOCK_TIME + 60
		JOGAR(RC.CASTIGO[1] + RC.VOLTA + RC.APAGA + RC.ESPERA + 2, function() return X.fase() == "roda" and MOCK_TIME > X.st.livre end)
	end
	local f = figura(true)
	usarEu(f.prompt, "apontar")
	JOGAR(0.4)
	check(X.fase() == "certo" and VEJO(L("reflexo_certo")) ~= nil and f.modelo:FindFirstChild("RostoLiso") ~= nil, "achou: o rosto some e a tela diz")
	check((noAparelho(f).pesos.revelado or 0) > 0.5, "o corpo dele se contorce")
	JOGAR(RC.REVELA + 0.3)
	check(R.cap.etapa == "elevador" and next(Corpos._figuras) == nil and VEJO(L("obj_elevador")) ~= nil, "o elevador abre e as figuras somem do aparelho")
	limpo("na imitação")

	-- 6. elevador
	for i, p in ipairs(todos) do IR(p, Vector3.new(33 + i, 3, 39.5)) end
	JOGAR(1.8 + CC.ELEVADOR_FECHA + CC.ELEVADOR_DESCE * 0.5)
	check(TOCOU("elevador") > 0, "o elevador soa por dentro")
	JOGAR(CC.ELEVADOR_DESCE * 0.5 + 0.8)
	for i, p in ipairs(todos) do check(p.Character.PrimaryPart.Position.Y < -9, "pessoa " .. i .. " chega à garagem") end
	check(R.cap.etapa == "fuga" and VEJO(L("obj_fuga")) ~= nil, "objetivo: fugir")
	limpo("no elevador")

	-- 7. alavanca, perseguição final, alguém é ferido e cai, fuga
	usarEu("alavanca", "segurar")
	JOGAR(1.4)
	check(R.alav == EU and Hud.alavanca == true and TOCOU("portao") > 0, "EU segura a alavanca e a placa vira medidor")
	ENTRADA(true, "E") ENTRADA(false, "E")
	JOGAR(0.4)
	check(R.alav == nil and Hud.alavanca == false, "apertar de novo solta")
	usar("alavanca", outro(1))
	JOGAR(CC.PORTAO_S + 2, function() return R.cap.portao >= 1 end)
	check(ACHAR("final") ~= nil and VEJO(L("portao_aberto")) ~= nil, "ele vem e o portão termina aberto")
	limpo("no portão")
	if N > 1 then
		local vitima = COLEGAS[1]
		for _ = 1, 4 do
			if P.estado(vitima) ~= "vivo" then break end
			P.ferir(vitima)
			JOGAR(Config.CAIDO.PROTEGIDO + 0.2)
		end
		JOGAR(0.3)
		check(P.estado(vitima) == "caido" and VEJO(L("caiu", { quem = vitima.Name })) ~= nil, "colega caído aparece para quem está de pé")
		IR(EU, vitima.Character.PrimaryPart.Position + Vector3.new(1.5, 0, 0))
		P.reviver(vitima, EU)
		JOGAR(0.3)
		check(P.estado(vitima) == "vivo", "EU levanta o colega")
	end
	IR(EU, Vector3.new(143, -4, 20))
	JOGAR(0.4)
	check(P.estado(EU) == "fugiu", "EU cruza o portão")
	if N > 1 then
		check(VEJO(L("fugiu")) ~= nil and Camera.qual == "espectador", "quem fugiu vê o título e assiste os outros")
		check(VEJO(L("assistindo", { quem = COLEGAS[1].DisplayName })) ~= nil or VEJO("Colega") ~= nil, "nome de quem estou assistindo")
		for _, p in ipairs(COLEGAS) do IR(p, Vector3.new(143, -4, 18)) end
	end
	JOGAR(2)
	check(Camera.qual == "cena" and CAM.CFrame.Position.X > 130 and CAM.CFrame.LookVector.X > 0.9, "vitória: a última tomada olha a rua e o letreiro")
	JOGAR(Config.ABERTURA.CONTA_S - 1.4)
	check(P.r.fase == "FIM" and P.r.resultado == "vitoria", "vitória com todos fora")
	check(Paineis.qual() == "resultado" and TOCOU("vitoria") > 0, "a conta do hotel aparece com a música")
	check(VEJO(tostring(ACHAR("fim", EU).total)) ~= nil, "total de fichas na conta")
	check(VEJO(L("premio_imitacao")) ~= nil, "a conta paga quem achou a imitação")
	check(loja.dados.j_501 and loja.dados.j_501.fichas > 0, "progresso gravado")
	limpo("no fim")
	return { R = R, P = P, M = M }
end
