-- FACELESS-MEGAFONE: o megafone grátis na partida, com servidor e cliente ligados: erguer e baixar, frases, sirene, a voz do microfone com eco, o que
-- ELE ouve, a resposta dele, o botão do microfone e a folha que explica. O saguão está em test_megafone_lobby.
dofile("tests/dupla.lua")
dofile("tests/admin_ajuda.lua")
local Config, Textos, Regra, Sons = require(SHARED.Config), require(SHARED.Textos), require(SHARED.MegafoneRegra), require(SHARED.Sons)
local C = Config.MEGAFONE
local function L(k, v) return Textos.t("pt", k, v) end
local function P(o) return rawget(o, "_p") end

-- 1. a regra --------------------------------------------------------------------------------------------------------------
do
	local m = Regra.nova()
	check(Regra.pode({ modo = "LOBBY" }) and Regra.pode({ fase = "JOGANDO", estado = "vivo" }), "no saguão e de pé na partida, pode")
	for _, s in ipairs({ { fase = "ABERTURA", estado = "vivo" }, { fase = "JOGANDO", estado = "escondido" }, { fase = "JOGANDO", estado = "caido" }, { fase = "JOGANDO", estado = "morto" }, { fase = "JOGANDO", estado = "vivo", duto = true }, {} }) do check(not Regra.pode(s), "aqui não: " .. tostring(s.fase) .. " " .. tostring(s.estado)) end
	check(Regra.pedir(m, 1, "alo", 0, C) == true, "a primeira frase sai na hora")
	local ok, por, falta = Regra.pedir(m, 1, "corre", 1, C)
	check(not ok and por == "espera" and near(falta, C.ESPERA.FRASE - 1, 1e-6), "a segunda espera a primeira acabar")
	check(Regra.pedir(m, 2, "corre", 1, C) == true, "cada pessoa tem a sua espera")
	for _, x in ipairs({ "nada", 5, true, {}, 0 / 0, "" }) do
		ok, por = Regra.pedir(m, 3, x, 1, C)
		check(not ok and por == "desconhecida", "frase inventada não existe")
	end
	check(Regra.pedir(m, 1, "sirene", 10, C) == true and near(Regra.falta(m, 1, "sirene", 10, C), C.ESPERA.SIRENE, 1e-6) and near(Regra.falta(m, 1, "alo", 10, C), C.ESPERA.FRASE + C.ESPERA.DEPOIS, 1e-6), "a sirene demora mais para voltar e segura as frases")
	local I = C.IMITA
	check(not Regra.imita(m, "sirene", 100, 100, 0, C) and not Regra.imita(m, "alo", I.DIST[1] - 1, 100, 0, C) and not Regra.imita(m, "alo", I.DIST[2] + 1, 100, 0, C) and not Regra.imita(m, "alo", 100, 100, I.CHANCE, C), "ELE não imita sirene, nem de perto, nem de longe demais, nem sempre")
	check(Regra.imita(m, "alo", 100, 100, 0, C) and not Regra.imita(m, "alo", 100, 100 + I.ESPERA - 1, 0, C) and Regra.imita(m, "alo", 100, 100 + I.ESPERA, 0, C), "e não repete a brincadeira tão cedo")
	Regra.sair(m, 1)
	check(m.fala[1] == nil and m.sirene[1] == nil, "quem sai é esquecido")
	local function mic(e) return Regra.microfone(e) end
	check(mic({ maximo = 200 }) == "servidor" and mic({ maximo = 101 }) == "servidor" and mic({ maximo = 100 }) == "espera", "lugar grande demais: o Roblox não liga a voz")
	check(mic({ maximo = 10, conta = false }) == "conta" and mic({ maximo = 10, conta = true }) == "espera" and mic({ maximo = 10 }) == "espera", "conta sem voz, e microfone que ainda não chegou")
	check(mic({ maximo = 10, entrada = true }) == "fechado" and mic({ maximo = 10, entrada = true, ativo = true, mudo = true }) == "mudo" and mic({ maximo = 10, entrada = true, ativo = true }) == "ligado", "desligado no Roblox, desligado no jogo e ligado")
	check(mic({ maximo = 200, entrada = true, ativo = true }) == "ligado", "se o Roblox entregou o microfone, vale o microfone")
end

-- 2. as gravações: todas existem, nos dois idiomas e nas duas vozes, sem invadir umas às outras -------------------------------------
do
	local t, l = Sons.megafone.trechos, {}
	for _, idioma in ipairs({ "pt", "en" }) do for _, voz in ipairs({ "grave", "aguda" }) do for _, f in ipairs(C.FRASES) do
		if f ~= "sirene" then check(t[idioma .. "_" .. voz .. "_" .. f] ~= nil, "gravação " .. idioma .. " " .. voz .. " " .. f) end
	end end end
	check(t.sirene and t.liga and t.desliga, "sirene e cliques")
	for nome, x in pairs(t) do table.insert(l, { nome, x[1], x[2] }) end
	table.sort(l, function(a, b) return a[2] < b[2] end)
	for i, x in ipairs(l) do check(x[3] > x[2] + 0.3 and (i == 1 or x[2] >= l[i - 1][3] + 0.1), x[1] .. " tem o seu lugar no arquivo") end
	for _, f in ipairs(C.FRASES) do
		check(C.RAIO[f] and L("mg_" .. f):sub(1, 1) ~= "?" and L("mg_" .. f .. "_t"):sub(1, 1) ~= "?", "raio e textos de " .. f)
		check(Textos.t("en", "mg_" .. f .. "_t") ~= L("mg_" .. f .. "_t"), "em inglês também: " .. f)
	end
	for _, como in ipairs({ "ligado", "mudo", "fechado", "servidor", "conta", "espera" }) do check(L("mic_" .. como):sub(1, 1) ~= "?" and L("mic_" .. como .. "_d"):sub(1, 1) ~= "?", "o motivo tem explicação: " .. como) end
end

-- 3. a partida ----------------------------------------------------------------------------------------------------------
Config.ADMIN.IDS = {}
DUPLA.subir({ outros = 2 })
local Ana, Leo = COLEGAS[1], COLEGAS[2]
local Estado, Hud, Paineis, Entrada, Voz, Eco, Mg, PP, Corpos, Camera = CLI("Estado"), CLI("Hud"), CLI("Paineis"), CLI("Entrada"), CLI("Voz"), CLI("Eco"), CLI("Megafone"), CLI("PrimeiraPessoa"), CLI("Corpos"), CLI("CameraControle")
local S, H = ctx.megafone, PG.Hud
local bm, bmic = H:FindFirstChild("Botao_megafone"), H:FindFirstChild("Botao_microfone")
check(bm and bmic and H:FindFirstChild("Frases"), "os botões existem")
FIRE(bm.Activated)
JOGAR(0.3)
check(not S.de(EU) and EU:GetAttribute("Megafone") == nil, "na abertura não se ergue")
JOGAR(14)
check(ctx.partida.r.fase == "JOGANDO", "a partida começou (" .. ctx.partida.r.fase .. ")")
LIMPO("na partida")
-- longe do monstro e com ele parado: aqui só interessam os botões
local M = ctx.monstro
local passoDele = M.passo
local function pousar(sim) M.passo = sim and function() end or passoDele end
pousar(true)
check(bm.Visible and bmic.Visible and not H.Frases.Visible and H.Equipe:FindFirstChildWhichIsA("Frame").Visible, "os dois botões à vista; as frases não; a lista de colegas sim")
FIRE(bm.Activated)
JOGAR(0.3)
check(S.de(EU) and EU:GetAttribute("Megafone") == true and H.Frases.Visible, "um toque: erguido, com as frases na tela")
local colegas = 0
for _, f in ipairs(H.Equipe:GetChildren()) do if f:IsA("Frame") and f.Visible then colegas = colegas + 1 end end
check(colegas == 0, "e a lista de colegas dá lugar às frases")
check(TOCOU("megafone") == 1, "clique de ligar")
JOGAR(1)
local eu = PP._partes()
check(eu.mega and eu.mega.Parent == eu.vm and eu.vm.Parent ~= nil and PP.sobeMega > 0.9, "o megafone está na minha mão")
if eu.mega then
	local p = CAM.CFrame:PointToObjectSpace(eu.mega:GetPivot().Position)
	check(p.X < -0.3 and p.X > -1.1 and p.Y < -0.3 and p.Y > -1.3 and p.Z < -0.4 and p.Z > -1.5, string.format("embaixo e à esquerda da tela (%.2f, %.2f, %.2f)", p.X, p.Y, p.Z))
	check(CAM.CFrame.LookVector:Dot(eu.mega:GetPivot().LookVector) > 0.96, "apontado para onde eu olho")
end
check(not CAM:FindFirstChild("MegafoneLocal"), "e não há um segundo, no corpo, na minha frente")

-- frases: cada botão pede a sua, com espera
local function frase(f) return H.Frases["Frase_" .. f] end
local antes = TOCOU("megafone")
FIRE(frase("alo").Botao.Activated)
JOGAR(0.2)
check(CONTOU("megafone") == 1 and ULTIMO("megafone", "todos") == nil and ULTIMO("megafone", Ana).frase == "alo" and ULTIMO("megafone", Ana).quem == 501 and ULTIMO("megafone", Ana).voz == "grave" or CONTOU("megafone") == 3, "a frase chega a todos (" .. CONTOU("megafone") .. ")")
check(TOCOU("megafone") == antes + 1 and VEJO(L("mg_alo_t")), "eu ouço a gravação e leio a legenda")
FIRE(frase("corre").Botao.Activated)
JOGAR(0.2)
check(TOCOU("megafone") == antes + 1 and CONTOU("megafone_nao") == 0, "em cima da outra, não: nem chega a pedir")
PEDIR(EU, "megafone_frase", "corre")
check(ULTIMO("megafone_nao", EU) and ULTIMO("megafone_nao", EU).falta > 1, "um aparelho apressado recebe quanto falta")
JOGAR(3)
ENTRADA(true, "Two")
JOGAR(0.2)
check(ULTIMO("megafone", Ana).frase == "aqui" and TOCOU("megafone") == antes + 2, "teclas de 1 a 6 também")
JOGAR(3)
Entrada.aoProxima()
JOGAR(0.2)
check(ULTIMO("megafone", Ana).frase == "corre", "no controle, a próxima da fila")
JOGAR(3)
FIRE(frase("sirene").Botao.Activated)
JOGAR(0.4)
check(ULTIMO("megafone", Ana).frase == "sirene" and frase("sirene").Botao and VEJO(L("mg_sirene_t")), "a sirene")
check(VEJO(L("mg_sirene") .. " 14") or VEJO(L("mg_sirene") .. " 13"), "o botão dela conta os segundos sem perder o nome")
-- som das gravações: sai da minha boca, só o pedaço certo, com o alcance do megafone
do
	local boca = EU.Character.Head:FindFirstChild("BocaDoMegafone")
	local s = boca and boca:FindFirstChild("megafone")
	check(s ~= nil and P(s).PlaybackRegionsEnabled == true and P(s).RollOffMaxDistance == C.ALCANCE and P(s).RollOffMinDistance == C.MINIMO and P(s).PlaybackSpeed == 1, "sai do megafone, sem variar o tom, e chega longe")
end
do
	local a, b = frase("sirene").Espera.Size.X.Scale, frase("alo").Espera.Size.X.Scale
	JOGAR(2)
	check(a > 0.9 and b == 1 and frase("sirene").Espera.Size.X.Scale < a - 0.1 and frase("alo").Espera.Size.X.Scale > 0.5, string.format("a sombra da espera recua em cada placa (%.2f para %.2f)", a, frase("sirene").Espera.Size.X.Scale))
	JOGAR(4)
	check(frase("alo").Espera.Size.X.Scale == 0 and frase("sirene").Espera.Size.X.Scale > 0.3, "as frases voltam logo; a sirene demora")
end

-- quem pode, e pedidos tortos
local n = CONTOU("megafone")
PEDIR(Ana, "megafone_frase", "alo")
check(CONTOU("megafone") == n, "sem erguer não se fala")
PEDIR(Ana, "megafone", "sim") PEDIR(Ana, "megafone", 1) PEDIR(Ana, "megafone")
check(not S.de(Ana), "só true ergue")
Ana:SetAttribute("Megafone", true) -- mentira de um aparelho mexido
PEDIR(Ana, "megafone_frase", "alo")
check(CONTOU("megafone") == n, "a marca falsa não vale nada")
Ana:SetAttribute("Megafone", nil)
PEDIR(Ana, "megafone", true)
for _, x in ipairs({ "nada", 5, true, 0 / 0 }) do PEDIR(Ana, "megafone_frase", x) end
PEDIR(Ana, "megafone_frase", { "alo" }) PEDIR(Ana, "megafone_frase")
check(CONTOU("megafone") == n and S.de(Ana), "frase inventada não sai")
JOGAR(1.2)
local rec = S.diag.recusados
for _ = 1, 60 do PEDIR(Ana, "megafone", false) PEDIR(Ana, "megafone", true) end
check(S.diag.recusados - rec >= 100, "enxurrada: passam dez por segundo")
JOGAR(1.2)
PEDIR(Ana, "megafone", true)
JOGAR(0.3)
check(S.de(Ana), "e depois volta ao normal")

-- no corpo da colega: na mão esquerda, braço erguido, apontado para onde ela olha
do
	JOGAR(0.5)
	local m
	for _, x in ipairs(CAM:GetChildren()) do if x.Name == "MegafoneLocal" then m = x end end
	check(m ~= nil, "a colega aparece com o megafone")
	if m then check((m:GetPivot().Position - Ana.Character.LeftHand.Position).Magnitude < 2.2, "na mão dela") end
	-- com um corpo de verdade (tests/r15.lua): de pé ou agachada, a palma vai ao cabo e o bocal à boca
	local rig = dofile("tests/r15.lua")[1]
	local ch, J = Ana.Character, {}
	for _, j in ipairs(ch.UpperTorso:GetChildren()) do if j:IsA("Motor6D") then J[j.Name] = j end end
	J.LeftWrist = Instance.new("Motor6D")
	J.LeftWrist.Name, J.LeftWrist.Transform = "LeftWrist", CFrame.new()
	J.LeftWrist.Parent = ch.UpperTorso
	for _, j in ipairs(rig.juntas) do if J[j[1]] then J[j[1]].C0, J[j[1]].C1 = CFrame.new(j[4][1], j[4][2], j[4][3]), CFrame.new(j[5][1], j[5][2], j[5][3]) end end
	for n, t in pairs(rig.partes) do if ch:FindFirstChild(n) then ch[n].Size = Vector3.new(t[1], t[2], t[3]) end end
	Corpos._corpos[Ana].megafone:Destroy()
	Corpos._corpos[Ana] = nil -- as juntas chegaram depois
	for _, agachada in ipairs({ false, true }) do
		Ana:SetAttribute("Agachado", agachada)
		JOGAR(1.5)
		local tr = {}
		for n, j in pairs(J) do tr[n] = j.Transform end
		local q = DOBRAR(rig, tr, ch.HumanoidRootPart.CFrame)
		local MM, o = Config.MEGAFONE.MAO, Ana:GetAttribute("Olhar")
		if typeof(o) ~= "Vector3" then o = ch.HumanoidRootPart.CFrame.LookVector end
		local labio = q.Head * Vector3.new(0, -0.2 * rig.partes.Head[2], -0.5 * rig.partes.Head[3]) + o * MM.LABIO
		local cabo = CFrame.lookAt(labio, labio + o) * Vector3.new(0, (0.45 - 1.15) * MM.COLEGA, (1.17 - 0.5) * -1 * MM.COLEGA)
		local palma = q.LeftHand * Vector3.new(0, -0.35 * rig.partes.LeftHand[2], 0)
		check((palma - cabo).Magnitude < 0.05, string.format("%s: a palma no cabo (a %.2f)", agachada and "agachada" or "de pé", (palma - cabo).Magnitude))
	end
	Ana:SetAttribute("Agachado", false)
	check(Corpos.poses(Ana, 0, false).megafone == true and Corpos.poses(Leo, 0, false).megafone == nil, "com o braço erguido")
	PEDIR(Ana, "megafone", false)
	JOGAR(0.5)
	check(not CAM:FindFirstChild("MegafoneLocal"), "baixou: some da mão")
end
LIMPO("com as frases")

-- 4. ELE ouve -------------------------------------------------------------------------------------------------------------
pousar(false)
JOGAR(15)
local ia = M.ia
--- põe ELE a esta distância, à toa, e olha quem ele vai investigar
local function ouveDe(d, fala)
	pousar(true)
	JOGAR(3)
	local onde = EU.Character.HumanoidRootPart.Position
	M.pos = Vector3.new(onde.X, onde.Y - 3, onde.Z - d)
	ia.estado, ia.alvo = "PATROL", nil
	pousar(false)
	fala()
	for _ = 1, 12 do
		JOGAR(0.1)
		if ia.estado == "INVESTIGATE" or ia.estado == "CHASE" then return true end
	end
	return false
end
check(not ouveDe(70, function() end), "em silêncio, a 70 studs, ele não vem")
local avisos = CONTOU("megafone_ouviu")
check(ouveDe(60, function() PEDIR(EU, "megafone_frase", "vem") end), "\"vem me pegar\": ele larga o que fazia")
check(CONTOU("megafone_ouviu", EU) == avisos + 1 and VEJO(L("mg_ouviu")) and TOCOU("ele_rosna") >= 1, "e quem falou fica sabendo, com o rosnado de longe")
ouveDe(60, function() PEDIR(EU, "megafone_frase", "alo") end)
check(CONTOU("megafone_ouviu", EU) == avisos + 1, "o aviso não se repete a cada frase")

-- 5. a voz do microfone -----------------------------------------------------------------------------------------------------
pousar(true)
JOGAR(3)
M.pos = Vector3.new(0, 0, -400)
check(S.de(EU) and Voz.como == "espera" and next(Eco._vozes) == nil and not game:GetService("SoundService"):FindFirstChild("MegafoneLocal"), "sem microfone nada da voz é montado")
local function microfone(plr)
	local mic = Instance.new("AudioDeviceInput")
	P(mic).Active, P(mic).Muted = true, false
	mic.Parent = plr
	return mic
end
local mic = microfone(EU)
JOGAR(0.6)
check(Voz.como == "ligado" and Eco._vozes[EU] ~= nil, "microfone ligado e megafone erguido: o meu eco existe")
local pasta = game:GetService("SoundService"):FindFirstChild("MegafoneLocal")
check(pasta and #pasta:GetChildren() >= 7, "a mesa de som é uma pasta só")
--- segue os fios a partir de um objeto até a saída -> lista de classes
local function caminho(de, fim)
	local fios = {}
	for _, w in ipairs(pasta:GetDescendants()) do if w.ClassName == "Wire" then fios[P(w).SourceInstance] = fios[P(w).SourceInstance] or {} table.insert(fios[P(w).SourceInstance], { P(w).TargetInstance, P(w).TargetName }) end end
	local lista, o = {}, de
	while o do
		table.insert(lista, o.Name)
		local prox
		for _, x in ipairs(fios[o] or {}) do if x[2] == nil then prox = x[1] end end
		o = prox
	end
	return table.concat(lista, ">"), fios
end
local meu, fios = caminho(mic)
check(meu == "AudioDeviceInput>SemGrave>SemAgudo>Corneta>Ronco>Ganho>Eco>BaixaQuandoFalo>MeuVolume>Volume>Saida", "a minha voz: corneta, eco, e a minha saída (" .. meu .. ")")
local lado
for _, x in ipairs(fios[mic] or {}) do if x[2] == "Sidechain" then lado = x[1].Name end end
check(lado == "BaixaQuandoFalo", "enquanto falo o meu eco abaixa: o celular não apita")
local meuEco = pasta:FindFirstChild("Voz_501"):FindFirstChild("Eco")
check(P(meuEco).DryLevel == -80, "eu ouço só o eco, nunca a minha própria voz por cima")
check(P(meuEco).DelayTime == C.ECO.ATRASO and P(meuEco).Feedback < 0.9, "eco de verdade, que acaba")
-- a colega fala: o som sai da boca do megafone dela, e o meu ouvido próprio é o único que o escuta
local micAna = microfone(Ana)
JOGAR(1.2)
PEDIR(Ana, "megafone", true)
JOGAR(0.6)
local va = Eco._vozes[Ana]
check(va ~= nil and va.emissor ~= nil and va.emissor.Parent == Ana.Character.Head.BocaDoMegafone, "a voz da colega sai da boca do megafone dela")
local dela = caminho(micAna)
check(dela:find("^AudioDeviceInput>SemGrave>SemAgudo>Corneta>Ronco>Ganho>Eco") and dela:find("AltoFalante$"), "corneta, eco e alto-falante (" .. dela .. ")")
check(P(va.emissor).AudioInteractionGroup == P(CAM.OuvidoDoMegafone).AudioInteractionGroup and P(va.emissor)._Distance == C.ECO.DIST and P(va.emissor)._Angle == C.ECO.LADO, "só o meu ouvido do megafone o escuta, e some com a distância")
check(P(pasta:FindFirstChild("Voz_11"):FindFirstChild("Eco")).DryLevel == 0, "dela eu ouço a voz e o eco")
check(caminho(CAM.OuvidoDoMegafone) == "OuvidoDoMegafone>Limite>Volume>Saida", "o ouvido passa pelo limite e pelo meu volume")
-- parede no meio: a voz fica abafada; à vista, clara
do
	local raio = workspace.Raycast
	rawset(workspace, "Raycast", function() return { Instance = workspace, Position = Vector3.new() } end)
	JOGAR(0.5)
	local tapada = P(va.agudo).Frequency
	rawset(workspace, "Raycast", function() return nil end)
	JOGAR(0.5)
	check(tapada == C.ECO.TAPADO and P(va.agudo).Frequency == C.ECO.AGUDO, "parede no meio abafa a voz (" .. tostring(tapada) .. " e " .. tostring(P(va.agudo).Frequency) .. " Hz)")
	rawset(workspace, "Raycast", nil)
end
-- volume do jogo e modo reduzido valem para a voz também
do
	Estado.definir("volume", 0.5)
	JOGAR(0.4)
	check(near(P(pasta.Volume).Volume, 0.5, 1e-6), "o volume do jogo vale para o megafone")
	Estado.definir("volume", 1)
	JOGAR(0.4)
	check(near(P(pasta.Volume).Volume, 1, 1e-6), "e volta")
end
-- baixou: nada mais entra; o eco termina sozinho e a corrente é desmontada
PEDIR(Ana, "megafone", false)
JOGAR(0.5)
check(va.fio == nil and Eco._vozes[Ana] == va and dela ~= caminho(micAna), "baixou: a voz não entra mais, o eco que saiu continua")
JOGAR(C.ECO.CAUDA + 0.5)
check(Eco._vozes[Ana] == nil and va.emissor.Parent == nil and pasta:FindFirstChild("Voz_11") == nil, "e tudo é desmontado depois")
-- saiu do jogo com ele erguido
PEDIR(Leo, "megafone", true)
microfone(Leo)
JOGAR(0.6)
check(Eco._vozes[Leo] ~= nil, "o outro colega também fala")
SAIR(Leo)
JOGAR(0.3)
check(Eco._vozes[Leo] == nil and pasta:FindFirstChild("Voz_12") == nil and not S.de(Leo), "saiu do jogo: não sobra nada")

-- 6. ELE ouve a voz do microfone, e com o megafone de bem mais longe ----------------------------------------------------------------
local ouvido = mic:FindFirstChild("OuvidoDele")
P(ouvido).RmsLevel = 0.15
check(Estado.config.voz == false, "a opção de ouvir sem o megafone vem desligada")
check(ouveDe(55, function() end), "falando no megafone, ele ouve a 55 studs")
PEDIR(EU, "megafone", false)
JOGAR(1)
check(EU:GetAttribute("Megafone") == nil and ctx.agora() > ctx.Jogadores.dados[EU].vozAte or ctx.Jogadores.dados[EU].voz == 0, "baixou: o servidor não sabe mais nada do microfone")
check(not ouveDe(55, function() end), "sem o megafone e sem a opção, ele não ouve o microfone")
P(ouvido).RmsLevel = 0
pousar(true)
JOGAR(1)

-- 7. botão do microfone ------------------------------------------------------------------------------------------------------
local corte = bmic:FindFirstChild("Corte", true)
P(ouvido).RmsLevel = 0.15
JOGAR(0.6)
check(corte and not corte.Visible and Voz.nivel == 2, "ligado: sem o risco, e aceso com a voz")
FIRE(bmic.Activated)
JOGAR(0.4)
check(P(mic).Muted == true and Voz.como == "mudo" and corte.Visible and VEJO(L("mic_mudo")) and Paineis.qual() == nil, "um toque desliga")
ENTRADA(true, "V")
JOGAR(0.4)
check(P(mic).Muted == false and Voz.como == "ligado" and not corte.Visible, "a tecla V liga de novo")
P(mic).Active = false
JOGAR(0.4)
FIRE(bmic.Activated)
JOGAR(0.3)
check(Paineis.qual() == "microfone" and VEJO(L("mic_fechado")) and VEJO(L("mic_fechado_d")) and P(mic).Muted == false, "desligado no Roblox: a folha diz onde tocar")
P(mic).Active = true
JOGAR(0.5)
check(VEJO(L("mic_ligado")), "ligou: a folha aberta já diz que está funcionando")
FIRE(bmic.Activated)
JOGAR(0.3)
check(Paineis.qual() == nil, "o mesmo botão fecha a folha")
mic.Parent = nil
JOGAR(0.5)
P(game:GetService("Players")).MaxPlayers = 200
JOGAR(0.4)
FIRE(bmic.Activated)
JOGAR(0.3)
check(VEJO(L("mic_servidor")) and VEJO(L("mic_servidor_d")), "lugar para 200 pessoas: explica a quem joga")
EU:SetAttribute("Admin", true)
Paineis.fechar("microfone")
JOGAR(0.3)
CLI("PainelMicrofone").abrir()
JOGAR(0.3)
check(VEJO(L("mic_servidor_adm", { n = 200 })), "e mostra o caminho no painel a quem cuida do jogo")
EU:SetAttribute("Admin", nil)
P(game:GetService("Players")).MaxPlayers = 10
JOGAR(0.4)
check(VEJO(L("mic_espera")), "com 10 e sem microfone: espera")
Paineis.fechar("microfone")
JOGAR(0.3)
LIMPO("com o microfone")

-- 8. baixa sozinho -----------------------------------------------------------------------------------------------------------
bm = H:FindFirstChild("Botao_megafone") -- a tela foi refeita quando a marca de admin mudou
local j = ctx.partida.r.jogadores[501]
PEDIR(EU, "megafone", true)
JOGAR(0.4)
check(S.de(EU) and H.Frases.Visible, "erguido outra vez")
j.estado = "escondido"
JOGAR(0.4)
check(not S.de(EU) and EU:GetAttribute("Megafone") == nil and not H.Frases.Visible, "escondeu-se: baixa sozinho")
PEDIR(EU, "megafone", true)
check(not S.de(EU), "e dentro do armário não ergue")
j.estado = "vivo"
JOGAR(0.4)
PEDIR(EU, "megafone", true)
JOGAR(0.4)
check(S.de(EU), "saiu: pode de novo")
j.protegidoAte = nil
check(ctx.partida.ferir(EU, 999) == "caido", "derrubado")
JOGAR(0.4)
check(not S.de(EU) and not bm.Visible, "caiu: baixa, e o botão sai da tela")
Ana.Character.HumanoidRootPart.CFrame = EU.Character.HumanoidRootPart.CFrame
check(ctx.partida.reviver(EU, Ana), "a colega levanta")
JOGAR(0.6)
check(bm.Visible and not H.Frases.Visible, "de pé: o botão volta, o megafone não sobe sozinho")

-- 9. ELE repete a frase de longe ------------------------------------------------------------------------------------------------
do
	pousar(false)
	local rng = ctx.rng
	ctx.rng = function() return 0 end
	PEDIR(EU, "megafone", true)
	JOGAR(20)
	S.memoria.imita = -math.huge
	pousar(true)
	JOGAR(3)
	local onde = EU.Character.HumanoidRootPart.Position
	M.pos = Vector3.new(onde.X, onde.Y - 3, onde.Z - 150)
	M.ia.estado = "PATROL"
	local quantas = S.diag.imitou
	PEDIR(EU, "megafone_frase", "socorro")
	JOGAR(C.IMITA.ATRASO[1] + 0.8)
	ctx.rng = rng
	check(S.diag.imitou == quantas + 1 and ULTIMO("megafone", EU).imita == true and ULTIMO("megafone", EU).frase == "socorro" and ULTIMO("megafone", EU).quem == nil, "às vezes ELE repete a frase, de onde está")
	check(VEJO(L("mg_imita", { fala = L("mg_socorro_t") })), "e a legenda não diz quem foi")
end

-- 10. a voz pronta das configurações -------------------------------------------------------------------------------------------
JOGAR(3)
Estado.definir("megafone", "aguda")
JOGAR(1.2)
check(ctx.Dados.de(EU).config.megafone == "aguda", "a escolha é guardada")
if not S.de(EU) then PEDIR(EU, "megafone", true) end
JOGAR(0.2)
PEDIR(EU, "megafone_frase", "aqui")
check(ULTIMO("megafone", Ana).voz == "aguda" and ULTIMO("megafone", Ana).frase == "aqui", "e todos ouvem a voz escolhida")
Estado.definir("megafone", "robô")
JOGAR(1.2)
check(ctx.Dados.de(EU).config.megafone ~= "robô", "voz inventada não entra")
LIMPO("no fim")
FIM()
