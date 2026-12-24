-- O corpo dele no aparelho (Story: FACELESS-SISTEMAS): a malha com os ossos lidos de um servidor real (assets/exportado/faceless_sonda.json)
-- recebe as poses da arte e cada osso tem de cair onde a pose manda; pés no chão, rosto que só abre na caçada, susto que devolve a câmera.
dofile("tests/dupla.lua")
local Rig, Anim, Config = require(SHARED.RigMonstro), require(SHARED.AnimMonstro), require(SHARED.Config)
check(Rig.existe and #Rig.ossos == 98 and Rig.poses.parado and Rig.poses.rosto_aberto, "rig e poses exportados pela arte")

FALHAS_DE_REDE = 1 -- a primeira tentativa de carregar falha: tem de insistir
DUPLA.subir({})
local MV = CLI("MonstroVisual")
local molde = game:GetService("ReplicatedStorage").Moldes:FindFirstChild("Monstro")
check(molde and PEDIDOS_DO_CORPO == 2, "o corpo chega aos clientes mesmo se o primeiro pedido falhar")
check(not molde:FindFirstChildWhichIsA("CFrameValue") and molde.RootPart.Anchored and not molde.RootPart.CanCollide, "molde limpo, parado e sem colisão")
JOGAR(12)
-- daqui em diante o servidor não decide: a prova é do corpo
local m, raiz = ctx.monstro.modelo, ctx.monstro.raiz
ctx.monstro.passo, ctx.monstro.tique = function() end, function() end
local eu = EU.Character.HumanoidRootPart
local chao = 0
local ONDE = Vector3.new(0.5, chao, 25) -- o meio do saguão: nada ao alcance dos braços (perto de alguma coisa eles param nela: test_encosto_cliente.lua)
local function por(estado, acao, agachar, oculto)
	m:SetAttribute("Estado", estado)
	m:SetAttribute("Acao", acao or "")
	m:SetAttribute("Agachar", agachar or 0)
	m:SetAttribute("Oculto", oculto == true)
end
raiz.CFrame = CFrame.new(ONDE)
por("IDLE")
JOGAR(1)
check(MV.modelo ~= nil and MV.casa.erro < 0.01, "ossos do rig batem com os enviados (erro " .. tostring(MV.casa and MV.casa.erro) .. ")")
check(math.abs(math.abs(select(2, MV.casa.giro:ToEulerAnglesYXZ())) - math.pi) < 0.01, "o giro de 180 graus do envio é desfeito")
check(MV.modelo.Parent == workspace.CurrentCamera, "perto e à vista: aparece")

local REPOUSO = Anim.repouso(Rig) -- a altura do osso com a sola no chão
--- posição no mundo de cada osso da malha com o Transform aplicado, e a esperada pela pose
local function conferir(quando)
	local real, pior = {}, 0
	local rp = MV.modelo.RootPart
	local function mundo(b)
		if real[b] then return real[b] end
		local pai = b.Parent:IsA("Bone") and mundo(b.Parent) or rp.CFrame
		real[b] = pai * b.CFrame * b.Transform
		return real[b]
	end
	local quer, pes, alto = Anim.posar(Rig, MV.pose, MV.troca), math.huge, -math.huge
	for _, b in ipairs(MV.modelo:GetDescendants()) do
		if b:IsA("Bone") then
			local p, q = mundo(b).Position, (MV.cf * quer[b.Name]).Position
			pior = math.max(pior, (p - q).Magnitude)
			if b.Name:find("Toes") or b.Name:find("Foot") then pes = math.min(pes, p.Y - MV.pos.Y - REPOUSO[b.Name].Position.Y) end
			if b.Name == "Head" then alto = p.Y - MV.pos.Y end
		end
	end
	check(pior < 0.02, quando .. ": cada osso onde a pose manda (pior " .. string.format("%.3f", pior) .. ")")
	return pes, alto
end
POSES_VISTAS = {}
local function guardar(nome)
	local t = {}
	for o, v in pairs(MV.pose) do t[o] = { v[1], v[2], v[3], v[4], v[5], v[6] } end
	table.insert(POSES_VISTAS, { nome = nome, pose = t })
end
local pes, alto = conferir("parado")
print("parado: pés", pes, "cabeça", alto)
guardar("parado")
check(alto > 7 and alto < 9.5, "de pé tem a altura dele")

local function andar(estado, vel, s, nome)
	por(estado)
	local a, b, i = math.huge, -math.huge, 0
	JOGAR(s, function()
		i = i + 1
		raiz.CFrame = raiz.CFrame * CFrame.new(0, 0, -vel * 0.1)
		if raiz.CFrame.Z < 17 then
			raiz.CFrame = CFrame.new(ONDE)
			m:SetAttribute("Salto", 100 + i) -- volta ao começo sem deslizar
		end
		if i > s * 5 then
			local p = conferir(nome)
			a, b = math.min(a, p), math.max(b, p)
			if i % 2 == 0 then guardar(nome .. i) end
		end
	end)
	print(nome, "pé mais baixo entre", a, b)
	return a, b
end
local a1, b1 = andar("PATROL", 5, 3, "andando")
check(a1 > -0.05 and b1 < 0.25, "andando: o pé de apoio fica no chão")
local carne = MV.modelo:FindFirstChild("Faceless_Flor", true)
local function somaRosto() -- quanto os ossos do rosto estão fora do repouso
	local s = 0
	for o, v in pairs(MV.pose) do if o:sub(1, 4) == "Face" then for k = 1, 6 do s = s + math.abs(v[k]) end end end
	return s
end
check(somaRosto() == 0 and MV.flor.maior == 0 and carne and carne.Transparency == 1, "patrulhando o rosto é liso e a carne nem se desenha")
local rasga = TOCOU("ele_abre")
por("CHASE")
JOGAR(0.15)
check(MV.flor.LD[1] > 0.2 and MV.flor.LD[1] > MV.flor.L[1] and MV.flor.U[1] < 0.02, "rasga por baixo primeiro: a pétala de cima ainda não saiu do lugar")
check(TOCOU("ele_abre") == rasga + 1 and carne.Transparency == 0, "com o som da pele e a carne à vista")
local a2, b2 = andar("CHASE", 17, 1.6, "correndo")
check(a2 > -0.05 and b2 < 0.8, "correndo: não afunda nem voa")
local menosAberta = 1
for _, p in ipairs({ "U", "R", "RD", "LD", "L", "G" }) do menosAberta = math.min(menosAberta, MV.flor[p][1]) end
check(menosAberta > 0.85 and MV.flor.maior < 1.15 and TOCOU("ele_abre") == rasga + 1, "na caçada as cinco pétalas abrem e ficam (" .. menosAberta .. ")")
do -- aberta, a ponta de cada pétala fica longe da garganta, e para lados diferentes
	local w, g = Anim.posar(Rig, MV.pose), nil
	g = w.Head
	local perto = math.huge
	local pontas = {}
	for _, p in ipairs({ "U", "R", "RD", "LD", "L" }) do table.insert(pontas, g:PointToObjectSpace(w["Face" .. p .. "4"].Position)) end
	for i = 1, 5 do for j = i + 1, 5 do perto = math.min(perto, (pontas[i] - pontas[j]).Magnitude) end end
	check(perto > 0.8, "pétalas separadas: as duas pontas mais próximas a " .. perto)
end
raiz.CFrame = CFrame.new(ONDE)
for _, c in ipairs({ { "SEARCH", "procurar" }, { "PATROL", "porta" }, { "CHASE", "grito" }, { "CHASE", "pegar" }, { "PATROL", "", 1 } }) do
	por(c[1], c[2], c[3])
	JOGAR(1)
	local p, h = conferir(c[2] ~= "" and c[2] or "agachado")
	print(c[2] ~= "" and c[2] or "agachado", "pés", p, "cabeça", h)
	guardar(c[2] ~= "" and c[2] or "agachado")
end
local _, baixo = conferir("agachado")
check(baixo < 7.6, "agachado passa pela porta")
por("IDLE")
JOGAR(2)
check(somaRosto() == 0 and carne.Transparency == 1, "fora da caçada o rosto volta a ser liso")
-- espiando: cabeça e mão onde Shared/Fresta supõe, tombado para um lado ou para o outro; os pés não saem do chão
local Fresta = require(SHARED.Fresta)
local function osso(nome, dy) return MV.cf:PointToObjectSpace((MV.cf * Anim.posar(Rig, MV.pose)[nome]) * Vector3.new(0, dy or 0, 0)) end
for _, esp in ipairs({ false, true }) do
	m:SetAttribute("Espelho", esp)
	por("ESPIAR", "espiar")
	JOGAR(1.5)
	local p = conferir(esp and "espiando espelhado" or "espiando")
	local quer = Vector3.new(esp and -Fresta.CABECA.X or Fresta.CABECA.X, Fresta.CABECA.Y, Fresta.CABECA.Z)
	check((osso("Head", 0.7) - quer).Magnitude < 0.45 and (MV.olho - MV.cf * quer).Magnitude < 0.3 and math.abs(p) < 0.1, "a cabeça cai no vão" .. (esp and " (espelhado)" or ""))
	guardar(esp and "espiando_e" or "espiando")
end
m:SetAttribute("Espelho", false)
-- de quatro: sempre uma mão e um pé no chão, a outra mão sobe para o passo seguinte, a cabeça baixa e torta
por("RASTEJAR", "rastejar")
JOGAR(1)
local G = { apoio = 0, sobe = 0, cab0 = math.huge, cab1 = -math.huge, patina = 0, n = 0 }
local maoAntes
JOGAR(3, function()
	raiz.CFrame = raiz.CFrame * CFrame.new(0, 0, -Config.MONSTRO.VEL.RASTEJAR * 0.1)
	if raiz.CFrame.Z < 4 then raiz.CFrame = CFrame.new(ONDE) maoAntes = nil end
	conferir("rastejando")
	local e, d = osso("LeftMiddle4"), osso("RightMiddle4")
	G.apoio, G.sobe = math.max(G.apoio, math.min(e.Y, d.Y)), math.max(G.sobe, e.Y, d.Y)
	local c = osso("Head", 0.7)
	G.cab0, G.cab1 = math.min(G.cab0, c.Y), math.max(G.cab1, c.Y)
	-- quanto a mão apoiada escorrega em relação ao mundo, por stud andado
	local qual = e.Y < d.Y and "LeftHand" or "RightHand"
	local mao = MV.cf * osso(qual)
	if maoAntes and maoAntes[1] == qual then G.patina, G.n = G.patina + math.abs(mao.Z - maoAntes[2].Z), G.n + 1 end
	maoAntes = { qual, mao }
	if G.n % 3 == 0 then guardar("rastejando" .. G.n) end
end)
print(string.format("rastejando: mão de apoio até %.2f, mão que avança até %.2f, cabeça %.2f a %.2f, escorrega %.2f por stud", G.apoio, G.sobe, G.cab0, G.cab1, G.patina / G.n / (Config.MONSTRO.VEL.RASTEJAR * 0.1)))
check(G.apoio < 0.75 and G.sobe > G.apoio + 0.15, "uma mão no chão enquanto a outra avança")
check(G.cab0 > 3.6 and G.cab1 < 5.6, "a cabeça vem baixa: cabe no buraco")
check(G.patina / G.n < Config.MONSTRO.VEL.RASTEJAR * 0.1 * 0.6, "a mão apoiada quase não escorrega")
-- na ventilação (vão livre de 4,5 x 4,5): achatado, cabe inteiro na chapa; na boca um braço tateia lá dentro; na rampa o corpo acompanha a chapa
local function folga(quando) -- meia largura e altura que as juntas ocupam, e até onde a mão da frente alcança
	local w, lado, alto, frente = Anim.posar(Rig, MV.pose), 0, 0, 0
	for _, o in ipairs(Rig.ossos) do
		local p = CFrame.new(0, MV.cf.Position.Y - MV.pos.Y, 0) * w[o.nome].Position
		lado, alto = math.max(lado, math.abs(p.X)), math.max(alto, p.Y)
		if o.nome:find("Hand") then frente = math.max(frente, -p.Z) end
	end
	check(lado < 2.25 and alto < 4.5, string.format("%s: cabe na chapa (lado %.2f, alto %.2f)", quando, lado, alto))
	return lado, alto, frente
end
local duto0, metal0, unhas0 = TOCOU("ele_duto"), TOCOU("passo_metal"), TOCOU("ele_unhas")
m:SetAttribute("Silencio", false)
m:SetAttribute("Rastro", true)
m:SetAttribute("Vel", Config.MONSTRO.VEL.DUTO)
por("DUTO", "duto")
JOGAR(1.2)
local D = { apoio = 0, sobe = 0, lado = 0, alto = 0 }
JOGAR(3, function()
	raiz.CFrame = raiz.CFrame * CFrame.new(0, 0, -Config.MONSTRO.VEL.DUTO * 0.1)
	if raiz.CFrame.Z < 4 then raiz.CFrame = CFrame.new(ONDE) end
	conferir("na ventilação")
	local lado, alto = folga("rastejando no duto")
	local e, d = osso("LeftMiddle4"), osso("RightMiddle4")
	D.apoio, D.sobe, D.lado, D.alto = math.max(D.apoio, math.min(e.Y, d.Y)), math.max(D.sobe, e.Y, d.Y), math.max(D.lado, lado), math.max(D.alto, alto)
	guardar("duto" .. #POSES_VISTAS)
end)
print(string.format("no duto: lado %.2f, alto %.2f, mão de apoio até %.2f, a outra até %.2f", D.lado, D.alto, D.apoio, D.sobe))
check(D.apoio < 0.8 and D.sobe > D.apoio + 0.1, "no duto também anda com uma mão de cada vez")
check(TOCOU("ele_duto") > duto0 and TOCOU("passo_metal") > metal0, "a chapa range e bate enquanto ele se arrasta")
local plano = MV.cf.LookVector.Y
m:SetAttribute("Inclina", 29)
JOGAR(1)
check(math.abs(plano) < 0.01 and math.abs(MV.cf.LookVector.Y - math.sin(math.rad(29))) < 0.02, "na subida o corpo empina com a rampa")
m:SetAttribute("Inclina", 0)
m:SetAttribute("Vel", 0)
por("DUTO", "boca")
JOGAR(1.5)
local _, _, alcance = folga("braço na boca do duto")
guardar("duto_boca")
local mexe0, mexe1 = math.huge, -math.huge
JOGAR(3, function()
	local x = osso("RightHand").X
	mexe0, mexe1 = math.min(mexe0, x), math.max(mexe1, x)
	folga("tateando")
end)
check(alcance > 5.5 and mexe1 - mexe0 > 0.5, string.format("ajoelhado na boca, a mão vai longe e procura (%.1f à frente, varre %.2f)", alcance, mexe1 - mexe0))
check(TOCOU("ele_unhas") > unhas0, "as unhas raspam a chapa")
check(somaRosto() == 0, "procurando, o rosto continua liso")
por("DUTO", "pegar")
JOGAR(0.6)
folga("pegando no duto")
guardar("duto_pega")
check(math.min(-osso("RightHand").Z, -osso("LeftHand").Z) > 5 and MV.flor.maior > 0.5, "pega com os dois braços e o rosto aberto, sem se levantar")
check(MV.boca ~= nil and MV.boca.Y - MV.pos.Y < 4.5, "a câmera do susto fica dentro da chapa")
m:SetAttribute("Rastro", false)
por("IDLE")
JOGAR(2.5)
check(select(2, conferir("de pé outra vez")) > 7, "fora do duto volta a ficar de pé")
m:SetAttribute("Dentro", true)
JOGAR(0.3)
check(MV.modelo.Parent == nil and MV.dist < math.huge, "dentro da passagem não se vê, mas o coração ainda sente")
m:SetAttribute("Dentro", false)
-- troca de lugar: com a marca de salto o corpo aparece lá; sem ela, anda até lá
raiz.CFrame = raiz.CFrame * CFrame.new(0, 0, -9)
JOGAR(0.1)
check((MV.pos - raiz.Position).Magnitude > 0.5, "andar é suave")
m:SetAttribute("Salto", (m:GetAttribute("Salto") or 0) + 1)
raiz.CFrame = CFrame.new(ONDE)
JOGAR(0.1)
check((MV.pos - raiz.Position).Magnitude < 0.05, "mudar de lugar escondido não desliza pelo hotel")
por("OCULTO", "", 0, true)
JOGAR(0.3)
check(MV.modelo.Parent == nil and MV.dist == math.huge, "escondido: some deste aparelho")
raiz.CFrame = CFrame.new(-60, -14, -200)
por("PATROL")
JOGAR(0.3)

-- no fundo do corredor: um arrepio só, e só quando entra no olhar
raiz.CFrame = CFrame.new(eu.Position.X, 0, eu.Position.Z - 30)
local function virar(sentido) -- 1 = para ele, -1 = de costas
	CAM.CFrame = CFrame.lookAt(CAM.CFrame.Position, CAM.CFrame.Position + Vector3.new(raiz.Position.X - eu.Position.X, 0, raiz.Position.Z - eu.Position.Z) * sentido)
	JOGAR(0.2)
end
virar(-1)
local s0 = TOCOU("susto_leve")
por("FUNDO")
JOGAR(0.6)
check(CAM.CFrame.LookVector.Z > 0.5, "de costas para ele")
check(TOCOU("susto_leve") == s0, "de costas não há arrepio")
virar(1)
JOGAR(1.5)
check(TOCOU("susto_leve") == s0 + 1, "olhou: um arrepio só (" .. TOCOU("susto_leve") - s0 .. ")")
por("PATROL")
JOGAR(0.3)

-- espiando pela porta da gerência: o arrepio vem quando a cabeça no vão entra no olhar, embora a porta continue fechada para o corpo
local Art = require(SHARED.Articulacoes)
local porta = ctx.Portas.porId.escritorio
local volto = eu.CFrame
eu.CFrame = CFrame.new(-13, 3, 21)
JOGAR(0.5)
local G2 = Fresta.lugar(porta.cf, CAM.CFrame.Position, Config.MONSTRO.ESPIAR, Art.DEFS.porta_quarto.Folha.max)
check(G2 ~= nil, "da portaria dá para ver a cabeça pelo vão")
raiz.CFrame = G2.cf
m:SetAttribute("Espia", "escritorio")
m:SetAttribute("Espelho", G2.espelho)
ctx.Portas.fresta(porta, G2.abre, 1)
CAM.CFrame = CFrame.lookAt(CAM.CFrame.Position, CAM.CFrame.Position + (CAM.CFrame.Position - G2.fresta))
por("ESPIAR", "espiar")
local s1 = TOCOU("susto_leve")
JOGAR(1)
check(TOCOU("susto_leve") == s1, "de costas para a porta não há arrepio")
CAM.CFrame = CFrame.lookAt(CAM.CFrame.Position, G2.cabeca)
JOGAR(1)
check(TOCOU("susto_leve") == s1 + 1, "viu a cabeça no vão: um arrepio só")
check(MV.modelo.Parent ~= nil, "a sala de trás aparece pela porta entreaberta")
ctx.Portas.fresta(porta, 0, 1)
m:SetAttribute("Espia", "")
por("PATROL")
eu.CFrame = volto
JOGAR(0.6)

-- susto: a câmera vai ao rosto dele e volta
raiz.CFrame = CFrame.new(eu.Position.X, 0, eu.Position.Z - 7)
por("CHASE", "pegar")
JOGAR(0.5)
local C = CLI("CameraControle")
local antes = CAM.CFrame.Position
MV.susto()
JOGAR(0.4)
check(C.emCena(), "o susto toma a câmera")
local ate = CAM.CFrame.Position - MV.boca
check(ate.Magnitude < Config.CORPO_MONSTRO.SUSTO.DIST + 0.6 and ate.Magnitude > 1, "cara a cara, a " .. ate.Magnitude)
check(CAM.CFrame.LookVector.Unit:Dot(-ate.Unit) > 0.98, "olhando para a garganta")
check(MV.olhar:Dot(ate.Unit) > 0.95, "e o rosto olha para a câmera: ela não está dentro da cabeça")
check(MV.flor.maior > 0.9, "com a flor aberta")
local lampada = CAM:FindFirstChild("LuzDoSusto")
check(lampada and lampada:FindFirstChildWhichIsA("PointLight").Brightness > 1 and (lampada.CFrame.Position - MV.boca).Magnitude < 5, "com luz própria: no breu a flor aparece")
JOGAR(Config.CORPO_MONSTRO.SUSTO.S + 0.5)
check(not C.emCena() and (CAM.CFrame.Position - antes).Magnitude < 3 and not MV.emSusto() and not CAM:FindFirstChild("LuzDoSusto"), "devolve a câmera e apaga a luz")
check(#DIAG.falhas == 0, "cliente sem falha" .. (DIAG.falhas[1] and ": " .. tostring(DIAG.falhas[1]) or ""))
check(#H.diagnostico.erros == 0, "servidor sem erro" .. (H.diagnostico.erros[1] and ": " .. tostring(H.diagnostico.erros[1]) or ""))
if os.getenv("POSES") then -- para a foto no Blender
	local f = {}
	for _, v in ipairs(POSES_VISTAS) do
		for o, p in pairs(v.pose) do table.insert(f, table.concat({ v.nome, o, p[1], p[2], p[3], p[4], p[5], p[6] }, " ")) end
	end
	print("POSES\n" .. table.concat(f, "\n"))
end
FIM()
