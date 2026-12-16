-- NOITE-FATIA: Boot no mock com malhas falsas (montadas do VilaDados como o upload as entrega: girada 180°), terreno
-- recortado, vila, construções, Sombra, partida de ponta a ponta com jogadores falsos, IA do Sombra no mundo,
-- esconderijo + respirar, reanimar e o orçamento de partes.
dofile("tests/comum.lua")
local VD = require(SHARED.VilaDados)
local Rig = require(SHARED.SombraRig)
local Config = require(SHARED.Config)
local Mapa = require(SHARED.Mapa)
local Modelos = require(MODS.Modelos)
local Ids = require(SHARED.Ids)
local porId = {}
for k, id in pairs(Ids.modelos) do porId[id] = k end
porId[137098994480554] = "veg_arvores"
Ids.modelos.veg_arvores = 137098994480554
local function mp(pai, nome, centro, tam)
	local p = Instance.new("MeshPart")
	p.Name, p.Size = nome, Vector3.new(tam[1], tam[2], tam[3])
	p.CFrame = CFrame.new(-centro[1], centro[2], -centro[3]) -- como o upload entrega (girado 180° em Y)
	p.Parent = pai
	return p
end
CARREGOU = {}
Modelos.carregar = function(id)
	local k = porId[id]
	CARREGOU[k] = true
	local m = Instance.new("Model")
	local info = VD[(k or ""):gsub("^vila_", "")]
	if info then
		for nome, p in pairs(info.partes) do mp(m, nome, p.centro_caixa_roblox, p.tamanho_roblox) end
	elseif k == "sombra_corpo" then
		local raiz = Instance.new("Part")
		raiz.Name, raiz.CFrame = "RootPart", CFrame.new(0, 3.9, 0)
		raiz.Parent = m
		for _, o in ipairs(Rig.ossos) do local b = Instance.new("Bone") b.Name = o.nome b.Parent = raiz end
		for _, n in ipairs({ "Sombra_Mascara", "Sombra_Olhos", "Sombra_Pelo", "Sombra_Casaco", "Sombra_Gorro", "Sombra_Botas", "Sombra_Metal" }) do mp(m, n, { 0, 5, 0 }, { 1, 1, 1 }) end
	elseif k == "veg_arvores" then
		for _, n in ipairs({ "Abeto1", "Abeto2", "Abeto3" }) do mp(m, n, { 0, 20, 0 }, { 20, 44, 20 }) end
	else
		mp(m, k or "x", { 0, 1, 0 }, { 1, 1, 1 })
	end
	return m
end
local Boot = require(MODS.Boot)
MOCK_TIME = 100
local H = Boot.iniciar({ teste = true, semPrecarga = true, sincrono = true, areaTerreno = { -64, 64, -64, 64 }, florestaJa = true, esperar = function() end })
local D = H.diagnosticar()
for _, e in ipairs(D.erros) do print("ERRO", e) end
check(#D.erros == 0, "boot sem erros (" .. #D.erros .. ")")
check(D.terreno and D.terreno.voxels > 0 and D.terreno.materiais.Asphalt and D.terreno.materiais.Cobblestone, "terreno com asfalto e praça")
check(D.vila.casas == 10 and D.vila.malhas == 10, "9 casas + prefeitura com malha (" .. D.vila.casas .. ")")
check(D.vila.portas == 20 and D.vila.esconderijos == 20, "20 portas e 20 esconderijos")
check(D.construcoes and workspace.Mapa.Construcoes:FindFirstChild("Igreja") and workspace.Mapa.Construcoes:FindFirstChild("Onibus"), "igreja e ônibus")
check(D.cerca > 150, "cerca no limite (" .. D.cerca .. ")")
check(D.floresta and D.floresta.arvores >= 80 and D.floresta.malha, "floresta de abetos")
check(D.spawn, "SpawnLocation no saguão")
check(D.sombra and D.sombra.ossos == #Rig.ossos and D.sombra.malha and D.sombra.mascaras.rasgando and D.sombra.mascaras.mandibula and D.sombra.saco, "Sombra com ossos, máscaras e saco")
check(D.partes < Config.MUNDO.ORCAMENTO_PARTES, "orçamento de partes (" .. D.partes .. ")")
check(D.remotos == 3 and RS:FindFirstChild("Remotos"), "remotos")
check(workspace:GetAttribute("ServidorPronto") == true, "ServidorPronto")
local L = game:GetService("Lighting")
check(L:FindFirstChild("NoiteAtmosfera") and L:FindFirstChild("NoiteCor") and L:FindFirstChild("NoiteCeu"), "noite: atmosfera, cor e céu")
-- giro do upload desfeito: a porta da casa1 fica onde o info diz
local b1 = Mapa.construcoes()[1]
local porta = workspace.Mapa.Vila.casa1.Malha:FindFirstChild("Door")
local esperado = b1.cf * Mapa.v3(VD.casa_vila.partes.Door.centro_caixa_roblox)
check(porta and (porta.Position - esperado).Magnitude < 0.05, "malha encaixada pelo info (giro de 180° desfeito)")
check(workspace.Mapa.Vila.casa1:FindFirstChild("Collision_Walls") and not workspace.Mapa.Vila.casa1.Malha:FindFirstChild("Collision_Walls"), "colisão em Parts, proxies da malha removidos")
-- portas
local Portas = require(MODS.Portas)
local e = Portas.lista[1]
local antes = e.partes[1].p.CFrame
Portas.alternar(e, "teste")
for _ = 1, 40 do Portas.passo(1 / 30) end
check(e.ang == Portas.ABERTA and (e.partes[1].p.Position - antes.Position).Magnitude > 1, "porta gira na dobradiça")
local dobr = e.dobradica
check(math.abs((e.partes[1].p.Position - dobr).Magnitude - (antes.Position - dobr).Magnitude) < 0.01, "a folha mantém a distância da dobradiça")
local mov = e.partes[1].p.Position - antes.Position
local abreW = b1.cf:VectorToWorldSpace(Mapa.v3(VD.casa_vila.portas[1].abre_para_roblox))
check(Vector3.new(mov.X, 0, mov.Z):Dot(abreW) > 0, "abre para o lado certo")
Portas.alternar(e, "teste")
for _ = 1, 40 do Portas.passo(1 / 30) end
check(e.ang == 0 and (e.partes[1].p.Position - antes.Position).Magnitude < 0.01, "fecha de volta")

-- partida com jogadores falsos
local P = H.ctx.partida
local function falso(id, pos)
	local ch = Instance.new("Model")
	local hrp = Instance.new("Part")
	hrp.Name, hrp.CFrame = "HumanoidRootPart", CFrame.new(pos)
	hrp.Parent = ch
	local head = Instance.new("Part")
	head.Name, head.CFrame = "Head", CFrame.new(pos + Vector3.new(0, 1.5, 0))
	head.Parent = ch
	ch.Parent = workspace
	local f = { UserId = id, Name = "Falso" .. id, Character = ch }
	table.insert(H.ctx.falsos, f)
	P.entrar(f)
	P.personagem(f)
	return f
end
local function mover(f, pos) f.Character:PivotTo(CFrame.new(pos)) end
local A = falso(-1, Vector3.new(0, 3, 226))
local B = falso(-2, Vector3.new(3, 3, 226))
check(P.r.fase == "LOBBY" and P.estado(A) == "saguao", "falsos no saguão")
check(A.Character.Head:FindFirstChild("Lanterna") ~= nil, "lanterna no personagem")
P.acao(A, "votar", true)
P.acao(B, "votar", true)
MOCK_TIME = 101 P.passo()
check(P.r.fase == "CONTAGEM", "votação -> contagem")
MOCK_TIME = 101 + Config.RODADA.CONTAGEM_TODOS + 0.1 P.passo()
check(P.r.fase == "JOGANDO" and P.o and P.o.etapa == "chaves" and workspace:FindFirstChild("Itens"), "rodada começou com itens")
check(#workspace.Itens:GetChildren() == Config.OBJETIVOS.CHAVES + Config.OBJETIVOS.PAGINAS + Config.OBJETIVOS.PILHAS, "itens no mundo")
-- lanterna e fôlego
P.acao(A, "lanterna")
check(A.Character.Head.Lanterna.Enabled == true, "lanterna liga (servidor)")
P.acao(A, "lanterna")
check(A.Character.Head.Lanterna.Enabled == false, "lanterna desliga")
-- chaves: longe não pega, perto pega
check(not P.item("chave", 1, A), "chave longe recusada")
for i, c in ipairs(P.o.chaves) do
	mover(A, c.pos)
	check(P.item("chave", i, A), "pega chave " .. i)
end
check(not workspace.Itens:FindFirstChild("Chave1"), "chave some do mundo")
mover(A, Vector3.new(0, 3, Mapa.PORTAO.z + 4))
check(P.portao(A) and H.ctx.cons.portao.aberto and not H.ctx.cons.portao.bloqueio.CanCollide, "portão destrancado")
check(P.o.etapa == "paginas", "etapa páginas")
for i, pg in ipairs(P.o.paginas) do
	mover(B, pg.pos)
	check(P.item("pagina", i, B), "página " .. i)
end
check(P.o.etapa == "torre", "etapa torre")
-- esconder + Sombra checa + respirar
local spot = require(MODS.Esconderijos).lista[1]
mover(B, spot.entrada)
check(P.esconder(B, spot.id) and P.estado(B) == "escondido" and B.Character.HumanoidRootPart.Anchored, "B se esconde (preso dentro)")
check(not P.esconder(A, spot.id), "esconderijo ocupado")
local resultado = nil
B.respirar = "ok"
P.checar(spot.id, false, function(r) resultado = r end)
check(P.respirando[B] ~= nil, "minijogo começou para B")
P.respirou(B, "ok")
check(resultado == "escapou" and P.estado(B) == "escondido", "aguentou a respiração -> escapou")
P.checar(spot.id, true, function(r) resultado = r end)
P.respirou(B, "falhou")
check(resultado == "pegou" and P.estado(B) == "caido" and not B.Character.HumanoidRootPart.Anchored, "falhou -> caído, fora do esconderijo")
check(B.Character.HumanoidRootPart:FindFirstChild("PromptReanimar") ~= nil, "prompt de reanimar no caído")
mover(A, B.Character.HumanoidRootPart.Position + Vector3.new(2, 0, 0))
check(P.reanimar(B, A) and P.estado(B) == "vivo", "A reanima B")
-- IA do Sombra no mundo: jogador à frente e visível -> CHASE; escondido -> não visto
local S = H.ctx.sombra
S.reiniciar(Vector3.new(0, 0, -60))
local frente = S.pos + Vector3.new(0, 3, -30)
mover(A, frente)
mover(B, Vector3.new(150, 3, 150))
for k = 1, 16 do MOCK_TIME = 200 + k * 0.1 S.tique() end
check(S.ia.estado == "CHASE" and S.modelo:GetAttribute("Mascara") == "mandibula", "jogador à vista -> CHASE (" .. S.ia.estado .. ")")
check(D.sombra and S.diag.caminhos > 0, "caminho calculado (" .. S.diag.caminhos .. ")")
for _ = 1, 30 do S.passo(1 / 30) end
check((S.pos - Vector3.new(0, 0, -60)).Magnitude > 1, "o Sombra se move na perseguição")
-- B escondido bem na frente: invisível
S.reiniciar(Vector3.new(0, 0, -60))
P.estado(B)
local spot2 = require(MODS.Esconderijos).lista[3]
mover(B, spot2.entrada)
P.esconder(B, spot2.id)
mover(A, Vector3.new(180, 3, 180))
local vistos = 0
for k = 1, 20 do
	MOCK_TIME = 300 + k * 0.1
	S.pos = B.Character.HumanoidRootPart.Position + Vector3.new(0, -3, 8)
	local c = S.tique()
	if c.estado == "CHASE" then vistos = vistos + 1 end
end
check(vistos == 0, "jogador escondido não é visto")
P.sairEsconderijo(B)
-- fim do capítulo
mover(A, Vector3.new(Mapa.FIM[1], 3, Mapa.FIM[2]))
MOCK_TIME = 400 P.passo()
check(P.r.fase == "FIM" and P.r.resultado == "vitoria" and S.congelado, "chegar à igreja -> fim do capítulo, Sombra no telhado")
MOCK_TIME = 401 P.passo()
MOCK_TIME = 401 + Config.RODADA.ESPERA_FIM + 0.1 P.passo()
check(P.r.fase == "LOBBY" and not workspace:FindFirstChild("Itens") and not H.ctx.cons.portao.aberto, "volta ao saguão e reinicia o mapa")
check((A.Character.HumanoidRootPart.Position - Vector3.new(0, 4, 226)).Magnitude < 8, "jogador volta ao ônibus")
-- remoto com lixo não quebra
check(P.acao(A, 42) == false and P.acao(A, "voar") == false and P.acao(A, "respirar", "talvez") == false, "pedidos inválidos recusados")
local ok = true
for _ = 1, 40 do ok = P.acao(A, "correr", true) end
check(ok == false, "limite de frequência")
-- laço do Heartbeat roda
check(pcall(H.passo, 0.2), "Heartbeat roda")
local D2 = H.diagnosticar()
check(#D2.erros == 0, "Diagnostico sem erros no fim")
check(Boot.iniciar({}) == H, "iniciar é idempotente")
-- gancho do smoke
local T = game:GetService("ServerStorage"):FindFirstChild("TesteNoite")
check(T ~= nil and T.OnInvoke("fase").fase == "LOBBY", "gancho TesteNoite responde")
check(T.OnInvoke("portaCasa1") < 0.05, "gancho mede o encaixe da porta")
check(not pcall(T.OnInvoke, "apagarTudo"), "gancho recusa comando desconhecido")
FIM()
