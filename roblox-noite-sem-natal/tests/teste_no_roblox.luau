-- Smoke real do NOITE SEM NATAL (Story: NOITE-FATIA; boot único + gancho TesteNoite), rodado por tools/testar_no_roblox.py numa sessão de Luau Execution
-- (Open Cloud) sobre uma versão SAVED. Tudo em xpcall (falha do harness ≠ falha do jogo); imprime "SMOKE_JSON {...}".
-- 1. o servidor sobe sozinho (ServidorPronto) e a floresta termina; Diagnostico sem erros, orçamento de partes;
-- 2. malhas carregadas (Modelos.estado), Sombra com 50 ossos/7 MeshParts/máscaras/saco, de frente para -Z (giro desfeito),
--    porta da casa1 onde o info diz, terreno real (asfalto/pedra/neve);
-- 3. IA: tiques a 10 Hz, PathfindingService calcula caminho entre nós da ronda, jogador falso à vista -> CHASE e ele anda
--    (cinemático, sem solver), escondido -> não visto;
-- 0. (NOITE-LOBBY) o lobby: 4 ônibus, falsos entram/saem, contagem -> teleporte por stub, falha -> volta à sala;
-- 4. objetivos de ponta a ponta com jogador falso: votação -> rodada -> 3 chaves -> portão -> 3 páginas -> igreja -> fim.
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {} }
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe ~= nil and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe ~= nil and (" (" .. tostring(detalhe) .. ")") or ""))
end
local function seguro(nome, f, ...)
	local ok, a, b = xpcall(f, debug.traceback, ...)
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(a))
		print("HARNESS " .. nome .. ": " .. tostring(a))
	end
	return ok, a, b
end
seguro("log", function()
	LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError then table.insert(R.log, m) end end)
end)
local t0 = os.clock()
while os.clock() - t0 < 5 and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.5) end
-- a sessão de Luau Execution NÃO roda os Scripts do lugar (Wild Waters: autoRun sempre false): o harness sobe o boot
-- uma vez (idempotente) e depois só conversa pelo gancho TesteNoite, como um servidor de verdade.
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
-- NOITE-LOBBY: o LOBBY primeiro (montado aqui, na mesma VM; viagem por stub injetado: sessões de Luau Execution e o
-- Studio não teleportam, a viagem real só se prova jogando o jogo publicado), depois destruído; a PARTIDA vem no modo DEV.
seguro("lobby", function()
	local Config0 = require(RS.Shared.Config)
	local CS = Config0.SALAS
	local antes = { CONTAGEM = CS.CONTAGEM, CHEIA = CS.CHEIA, REPETIR = CS.REPETIR, TRAVA = CS.TRAVA, REENTRAR = CS.REENTRAR }
	CS.CONTAGEM, CS.CHEIA, CS.REPETIR, CS.TRAVA, CS.REENTRAR = 4, 2, 3, 8, 1 -- tempos curtos só no smoke (os de verdade: tests/test_lobby*.lua)
	local Modo = require(RS.Shared.Modo)
	-- a sessão de Luau Execution roda num servidor com PrivateServerId e sem dono (como um reservado): o detector tem de
	-- seguir a regra (reservado = PARTIDA, público "" = LOBBY); por isso o smoke força os modos (Lobby direto, Boot DEV)
	local priv, dono = game.PrivateServerId, game.PrivateServerOwnerId
	local esperado = (priv ~= "" and dono == 0) and "PARTIDA" or (priv == "" and "LOBBY" or "LOBBY")
	check("lobby: Modo.detectar segue a regra neste servidor", Modo.detectar({ privado = priv, dono = dono }) == esperado and Modo.detectar({ privado = "", dono = 0 }) == "LOBBY",
		(priv ~= "" and "privado" or "público") .. "/" .. tostring(dono) .. " -> " .. Modo.detectar({ privado = priv, dono = dono }))
	R.sessao = { privado = priv ~= "", dono = dono }
	local chamadas, falhar = {}, false
	local V = require(SS.Modules.Viagem).criar({ tentativas = 3, espera = 0.1, reservar = function() return "COD-SMOKE" end,
		teleportar = function(pid, js, o)
			table.insert(chamadas, { pid = pid, n = #js, o = o })
			if falhar then error("smoke: teleporte recusado") end
			return true
		end })
	local L = require(SS.Modules.Lobby).iniciar({ teste = true, viagem = V })
	local ok, err = pcall(function()
		local d = L.diagnosticar()
		check("lobby: monta sem erros", #d.erros == 0, d.erros[1])
		check("lobby: 4 ônibus", d.salas == 4 and #L.salas == 4, d.salas)
		check("lobby: partes", d.partes > 120 and d.partes < 900, d.partes)
		local lp = workspace:FindFirstChild("Lobby")
		check("lobby: spawn, árvore, quadro, outdoor com a capa", lp and lp:FindFirstChild("SpawnLobby") and lp:FindFirstChild("Arvore") and lp:FindFirstChild("Quadro")
			and lp.Outdoor.Painel.Letreiro:FindFirstChild("Capa") ~= nil)
		-- NOITE-CAMERA: lobby à noite (não o céu azul de dia) e câmera livre de terceira pessoa, sem efeitos
		local Lt, CamM = game:GetService("Lighting"), require(game:GetService("ReplicatedStorage").Shared.Camera)
		local CC = require(game:GetService("ReplicatedStorage").Shared.Config).CAMERA
		local el = CamM.efeitos({ qual = "livre", modo = "LOBBY", t = 1, agora = 1, peso = 1, fase = 1, tremores = { { 1, 1, 1 } } }, CC)
		check("lobby: noite (lua, névoa) e câmera livre em terceira pessoa sem efeitos", d.noite == true and Lt.ClockTime < 6 and Lt:FindFirstChild("NoiteCeu") ~= nil
			and CamM.modo("LOBBY").modo == "Classic" and CamM.modo("LOBBY").min >= 4 and el.pos.Magnitude == 0 and el.pitch == 0 and el.fov == CC.FOV,
			string.format("relógio %.1f, zoom mín %s", Lt.ClockTime, tostring(CamM.modo("LOBBY").min)))
		local T = L.teste
		local fora = Vector3.new(0, 3, 40)
		local A, B, C, D = T.falso(-201, fora), T.falso(-202, fora), T.falso(-203, fora), T.falso(-204, fora)
		local s1 = L.salas[1]
		T.mover(A, T.dentroDo(1)) T.mover(B, T.dentroDo(1))
		task.wait(0.6)
		check("lobby: 2 entram andando no ônibus 1", L.salaDe[-201] == s1 and L.salaDe[-202] == s1 and s1.placa.contagem.Text == "2/3", s1.placa.contagem.Text)
		check("lobby: contagem na placa", s1.s.estado == "CONTANDO" and s1.placa.status.Text:find("Partindo em") ~= nil, s1.placa.status.Text)
		local saiu = L.acao(B, "sala_sair")
		task.wait(0.3) -- a placa é redesenhada no laço de 10 Hz
		check("lobby: Sair pelo botão", saiu == true and L.salaDe[-202] == nil and #s1.s.ids == 1 and s1.placa.contagem.Text == "1/3", s1.placa.contagem.Text)
		task.wait(1.2)
		T.mover(B, T.dentroDo(1)) T.mover(C, T.dentroDo(1))
		task.wait(0.5)
		check("lobby: 3/3 cheia", #s1.s.ids == 3, #s1.s.ids)
		T.mover(D, T.dentroDo(1))
		task.wait(0.5)
		check("lobby: 4º empurrado para fora (cheia)", L.salaDe[-204] == nil and (D.Character:GetPivot().Position - s1.saida.Position).Magnitude < 1)
		local t = os.clock()
		while os.clock() - t < 6 and #chamadas == 0 do task.wait(0.1) end
		local c = chamadas[1]
		check("lobby: contagem -> teleporte da sala inteira (stub)", c and c.n == 3 and c.o.codigo == "COD-SMOKE" and c.o.dados.sala == 1 and #c.o.dados.jogadores == 3, c and c.n)
		check("lobby: sala travada na viagem", s1.s.estado == "TELEPORTANDO" and L.acao(C, "sala_sair") == false and s1.placa.status.Text == "Partindo...", s1.s.estado)
		for _, f in ipairs({ A, B, C }) do T.removerFalso(f) end
		task.wait(0.5)
		check("lobby: foram -> ônibus livre", s1.s.estado == "ABERTA" and s1.placa.contagem.Text == "0/3", s1.s.estado)
		falhar = true
		T.mover(D, T.dentroDo(2))
		t = os.clock()
		while os.clock() - t < 9 and L.diagnosticar().falhas == 0 do task.wait(0.1) end
		local s2 = L.salas[2]
		check("lobby: viagem falha (3 tentativas) -> volta à sala com aviso", L.diagnosticar().falhas == 1 and #chamadas == 4 and L.salaDe[-204] == s2 and s2.s.estado == "CONTANDO",
			L.diagnosticar().falhas .. " " .. #chamadas .. " " .. s2.s.estado)
		falhar = false
		t = os.clock()
		while os.clock() - t < 6 and #chamadas < 5 do task.wait(0.1) end
		check("lobby: tenta de novo e parte", #chamadas == 5 and s2.s.estado == "TELEPORTANDO", #chamadas)
		T.removerFalso(D)
		check("lobby: sem erros no laço", #L.diagnosticar().erros == 0, L.diagnosticar().erros[1])
		R.lobby = { partes = d.partes, viagens = L.diagnosticar().viagens, falhas = L.diagnosticar().falhas }
	end)
	if not ok then table.insert(R.harness, "lobby: " .. tostring(err)) print("HARNESS lobby: " .. tostring(err)) end
	L.destruir()
	for k, v in pairs(antes) do CS[k] = v end
	check("lobby: destruído antes da partida", workspace:FindFirstChild("Lobby") == nil)
end)
if not R.autoRun then seguro("Boot", function() require(SS.Modules.Boot).iniciar({ teste = true, modo = "DEV" }) end) end
R.boot_s = math.floor((os.clock() - t0) * 10) / 10
local T = SS:WaitForChild("TesteNoite", 30)
local function cmd(...) return T:Invoke(...) end
local D
local t1 = os.clock()
while os.clock() - t1 < 90 do
	local ok, d = pcall(function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
	if ok and d and d.floresta ~= nil then D = d break end
	task.wait(1)
end
local Config = require(RS.Shared.Config)
local Mapa = require(RS.Shared.Mapa)
local Rig = require(RS.Shared.SombraRig)
check("servidor pronto", workspace:GetAttribute("ServidorPronto") == true, R.boot_s .. " s")
check("partida no modo DEV (votação no saguão)", workspace:GetAttribute("Modo") == "DEV", workspace:GetAttribute("Modo"))
if D then
	for _, e in ipairs(D.erros or {}) do table.insert(R.erros, e) print("ERRO NO BOOT: " .. e) end
	check("Diagnostico.erros vazio", #(D.erros or {}) == 0, #(D.erros or {}))
	check("terreno escrito", D.terreno ~= nil and D.terreno.voxels > 1000, D.terreno and D.terreno.voxels)
	check("vila: 10 construções com malha", D.vila and D.vila.casas == 10 and D.vila.malhas == 10, D.vila and (D.vila.casas .. "/" .. D.vila.malhas))
	check("20 portas e 20 esconderijos", D.vila and D.vila.portas == 20 and D.vila.esconderijos == 20)
	check("construções em Parts", D.construcoes == true)
	check("cerca no limite", (D.cerca or 0) > 150, D.cerca)
	check("floresta de abetos (malha)", D.floresta and D.floresta.arvores >= 80 and D.floresta.malha == true, D.floresta and D.floresta.arvores)
	check("SpawnLocation", D.spawn == true)
	check("orçamento de partes", D.partes > 500 and D.partes <= Config.MUNDO.ORCAMENTO_PARTES, D.partes .. " / " .. Config.MUNDO.ORCAMENTO_PARTES)
	local ruins = {}
	for k, v in pairs(D.malhas or {}) do if v ~= "ok" then table.insert(ruins, k .. "=" .. v) end end
	check("todas as malhas carregaram", #ruins == 0, table.concat(ruins, "; "))
	local s = D.sombra
	check("Sombra: ossos do rig", s and s.ossos == #Rig.ossos, s and s.ossos)
	check("Sombra: malha, máscaras e saco", s and s.malha and s.mascaras.rasgando and s.mascaras.mandibula and s.saco)
	R.diagnostico = { partes = D.partes, passos = D.passos, vila = D.vila and { casas = D.vila.casas, luzes = D.vila.luzes }, floresta = D.floresta, malhas = D.malhas }
else
	check("Diagnostico respondeu", false)
end
seguro("sombra", function()
	local m = workspace:FindFirstChild("Sombra")
	local mesh = 0
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("MeshPart") and d.Name:sub(1, 7) == "Sombra_" then mesh += 1 end end
	check("Sombra: 7 MeshParts do corpo", mesh == 7, mesh)
	local mk = m:FindFirstChild("Sombra_Mascara", true)
	local lz = mk and m:GetPivot():PointToObjectSpace(mk.Position).Z
	check("Sombra de frente para -Z (giro do upload desfeito)", lz ~= nil and lz < -0.2, lz)
	local _, ext = m:GetBoundingBox()
	check("Sombra na escala", ext.Y > 6.5 and ext.Y < 9.5, math.floor(ext.Y * 100) / 100)
	check("só um Sombra no mundo", #(function() local t = {} for _, x in ipairs(workspace:GetChildren()) do if x.Name == "Sombra" then table.insert(t, x) end end return t end)() == 1)
end)
seguro("encaixe", function()
	local e = cmd("portaCasa1")
	check("porta da casa1 onde o info diz", e >= 0 and e < 0.2, e)
end)
seguro("voxels", function()
	local function voxel(x, z, y)
		local b = Vector3.new(math.floor(x / 4) * 4, y, math.floor(z / 4) * 4)
		return workspace.Terrain:ReadVoxels(Region3.new(b, b + Vector3.new(4, 4, 4)), 4)[1][1][1]
	end
	check("rua de asfalto", voxel(1, 150, -4) == Enum.Material.Asphalt, tostring(voxel(1, 150, -4)))
	check("praça de pedra", voxel(2, 30, -4) == Enum.Material.Cobblestone, tostring(voxel(2, 30, -4)))
	check("quintal de neve", voxel(150, 60, -4) == Enum.Material.Snow, tostring(voxel(150, 60, -4)))
end)
seguro("ia", function()
	local a = cmd("sombra").ticks
	task.wait(2)
	local n = cmd("sombra").ticks - a
	check("IA a ~10 Hz", n >= 12 and n <= 26, n .. " tiques em 2 s")
	local n1 = cmd("caminho", Vector3.new(0, 0, 140), Vector3.new(-138, 0, 110))
	check("PathfindingService calcula caminho na vila", n1 > 3, n1)
	local n2 = cmd("caminho", Vector3.new(0, 0, 58), Mapa.portas(Mapa.construcoes()[1])[1].dentro)
	check("caminho até dentro de uma casa (porta)", n2 > 3, n2)
	-- toda porta de toda casa: caminho de 4 studs fora da soleira até dentro, e de volta (sonda: noite-portas-sonda.json)
	local ruins, total = {}, 0
	for _, b in ipairs(Mapa.construcoes()) do
		for _, p in ipairs(Mapa.portas(b)) do
			total += 1
			local f = p.fora + (p.fora - Vector3.new(p.centro.X, 0, p.centro.Z)).Unit * 4
			local ida, volta = cmd("caminho", f, p.dentro), cmd("caminho", p.dentro, f)
			if ida < 2 or volta < 2 then
				task.wait(1.5) -- o navmesh pode estar se refazendo (portas mexendo): uma segunda tentativa
				ida, volta = cmd("caminho", f, p.dentro), cmd("caminho", p.dentro, f)
			end
			if ida < 2 or volta < 2 then table.insert(ruins, b.id .. "/" .. p.nome .. "=" .. ida .. "/" .. volta) end
		end
	end
	check("caminho para dentro e para fora de TODAS as portas", total == 20 and #ruins == 0, (total - #ruins) .. "/" .. total .. " " .. table.concat(ruins, ","))
	task.wait(4)
	local s = cmd("sombra")
	check("ronda calcula caminhos", s.caminhos > 0, s.caminhos .. " caminhos, " .. s.falhas .. " falhas")
	R.ia = s
end)
local A, B = -101, -102
seguro("rodada", function()
	cmd("falso", A, Vector3.new(0, 3, 226))
	cmd("falso", B, Vector3.new(4, 3, 226))
	cmd("votar", A)
	cmd("votar", B)
	local t = os.clock()
	while os.clock() - t < 12 and cmd("fase").fase ~= "JOGANDO" do task.wait(0.2) end
	local f = cmd("fase")
	check("votação -> rodada começou", f.fase == "JOGANDO" and f.etapa == "chaves", f.fase)
	check("itens sorteados no mundo", f.itens == Config.OBJETIVOS.CHAVES + Config.OBJETIVOS.PAGINAS + Config.OBJETIVOS.PILHAS, f.itens)
	-- NOITE-MEDO: diretor de tensão ligado na rodada; primeira pessoa travada; depois o diretor pausa (checagens determinísticas)
	local m0 = cmd("medo")
	task.wait(1.5)
	local m1 = cmd("medo")
	check("medo: diretor tiquetaqueia (~10 Hz) e publica a tensão", m1.ativo and m1.ticks - m0.ticks >= 8 and type(m1.tensaoAttr) == "number" and m1.faseAttr ~= nil,
		(m1.ticks - m0.ticks) .. " tiques, fase " .. tostring(m1.faseAttr) .. ", tensão " .. tostring(m1.tensaoAttr))
	local c = cmd("camera", A)
	check("primeira pessoa: CameraMode LockFirstPerson na partida", c.modo == "LockFirstPerson" and c.max <= 0.5 and c.inicial == "Enum.CameraMode.LockFirstPerson", c.modo .. " " .. c.inicial)
	cmd("pausarDiretor", true)
end)
seguro("perseguicao", function()
	cmd("mover", B, Vector3.new(160, 3, 200))
	cmd("mover", A, Vector3.new(0, 3, 44))
	cmd("sombraReiniciar", Vector3.new(0, 0, 70), 0)
	local t = os.clock()
	local s = cmd("sombra")
	while os.clock() - t < 4 and s.estado ~= "CHASE" do task.wait(0.1) s = cmd("sombra") end
	check("jogador à vista -> CHASE", s.estado == "CHASE", s.estado)
	check("máscara da mandíbula na perseguição", s.mascara == "mandibula", s.mascara)
	local z0 = s.pos.Z
	task.wait(1)
	local s2 = cmd("sombra")
	check("ele corre atrás (movimento cinemático)", z0 - s2.pos.Z > 5, math.floor((z0 - s2.pos.Z) * 10) / 10)
	R.perseguicao = s2
	cmd("mover", A, Vector3.new(-170, 3, 200))
end)
seguro("escondido", function()
	local e = cmd("esconderijo", 1)
	cmd("mover", B, e.entrada + Vector3.new(0, 3, 0))
	check("falso se esconde", cmd("esconder", B, 1) == true and cmd("estado", B) == "escondido")
	local f = Vector3.new(e.frente.X, 0, e.frente.Z).Unit
	cmd("sombraReiniciar", Vector3.new(e.entrada.X, e.entrada.Y, e.entrada.Z) + f * 5, math.atan2(f.X, f.Z))
	local chase = false
	local t = os.clock()
	while os.clock() - t < 2.5 do
		local s = cmd("sombra")
		if s.estado == "CHASE" and s.alvo == B then chase = true end
		task.wait(0.1)
	end
	check("escondido não é visto", not chase)
	cmd("checar", B, 1, "ok")
	task.wait(0.8)
	check("checar esconderijo -> respirar -> escapou", cmd("checado") == "escapou", cmd("checado"))
	cmd("sairEsc", B)
end)
seguro("pegou", function()
	-- NOITE-PEGOU: falso agarrado -> agarrar/morder/soltar -> cai dentro do timeout; a IA volta; sem pegada dupla, sem gore
	local CP = Config.PEGOU
	cmd("sombraReiniciar", Vector3.new(0, 0, 60), 0)
	cmd("mover", A, Vector3.new(60, 3, 120))
	cmd("mover", B, Vector3.new(0, 3, 57))
	local t0 = os.clock()
	local ok = cmd("pegar", B)
	check("pegou: sequência começa", ok == true, ok)
	local g = cmd("pegada")
	check("pegou: Sombra agarra (IA pausada, braço)", g.ativa and g.pegando and g.acao == "agarrar", g.acao)
	local ok2, motivo = cmd("pegar", A)
	check("pegou: sem pegada dupla", ok2 == false and motivo == "ocupado", motivo)
	local fases = {}
	while os.clock() - t0 < CP.TIMEOUT + 1.5 do
		g = cmd("pegada")
		if g.fase then fases[g.fase] = true end
		if not g.ativa then break end
		task.wait(0.05)
	end
	local dur = g.ultima and g.ultima.dur or -1
	check("pegou: termina dentro do timeout pelo caminho normal", not g.ativa and g.ultima and g.ultima.motivo == "ok" and dur <= CP.TIMEOUT,
		g.ultima and (g.ultima.motivo .. " " .. math.floor(dur * 100) / 100 .. " s"))
	check("pegou: fases morder e soltar vistas", fases.MORDER == true and (fases.SOLTAR == true or (g.ultima and table.find(g.ultima.log, "SOLTAR->FIM") ~= nil)))
	check("pegou: corpo desfeito sem juntas nem partículas", g.restos >= 1 and g.ruins == 0, g.restos .. "/" .. g.ruins)
	check("pegou: vítima caída (reanimável)", cmd("estado", B) == "caido", cmd("estado", B))
	local a = cmd("sombra").ticks
	task.wait(1.2)
	local s = cmd("sombra")
	check("pegou: IA volta (tiques, RETURN/PATROL/SEARCH)", not cmd("pegada").pegando and s.ticks - a >= 6 and (s.estado == "RETURN" or s.estado == "PATROL" or s.estado == "SEARCH" or s.estado == "IDLE"), s.estado .. " " .. (s.ticks - a))
	check("pegou: amigo reanima", cmd("reanimar", B, A) == true and cmd("estado", B) == "vivo")
	R.pegou = g
end)
seguro("medo", function()
	-- NOITE-MEDO: um episódio de espreita (anda escondido, PARA quando olhado), assombrações e o sino falso do lado errado
	cmd("mover", B, Vector3.new(160, 3, 200))
	cmd("mover", A, Vector3.new(0, 3, 70))
	cmd("sombraReiniciar", Vector3.new(0, 0, 20), 0)
	cmd("olhar", A, Vector3.new(0, 0, 1))
	cmd("espreitar", A, 25)
	local t = os.clock()
	local m = cmd("medo")
	while os.clock() - t < 4 and m.estado ~= "STALK" do task.wait(0.1) m = cmd("medo") end
	check("espreita: o Sombra entra em STALK", m.estado == "STALK", m.estado)
	task.wait(1.2)
	m = cmd("medo")
	check("espreita: anda até o ponto escuro sem ser olhado", m.estado == "STALK" and m.vel > 0, m.vel)
	local parou = false
	t = os.clock()
	while os.clock() - t < 4 and not parou do
		m = cmd("medo")
		local h = m.pos + Vector3.new(0, Config.SOMBRA.VISAO.ALTURA_OLHO * Config.SOMBRA.ESCALA, 0)
		cmd("olhar", A, (h - Vector3.new(0, 4.5, 70)).Unit)
		task.wait(0.3)
		m = cmd("medo")
		parou = m.estado == "STALK" and m.vel == 0 and m.acao == "espiar"
	end
	check("espreita: PARA e espia quando é olhado", parou, m.estado .. " " .. tostring(m.vel) .. " " .. tostring(m.acao) .. " olhado=" .. tostring(m.olhado))
	cmd("pararEspreita")
	local e0 = cmd("medo").eventos
	local nomes = {}
	for _, n in ipairs({ "sino_falso", "luzes", "sussurro", "correntes", "porta" }) do table.insert(nomes, tostring(cmd("assombrar", n, A))) end
	m = cmd("medo")
	check("medo: assombrações disparam", m.eventos - e0 >= 4, table.concat(nomes, ","))
	local dcy = m.decoy
	check("medo: sino falso do lado oposto ao Sombra", dcy and (dcy.pos - dcy.jogador).Unit:Dot((dcy.sombra - dcy.jogador).Unit) < 0)
	local e = cmd("esconderijo", 2)
	cmd("mover", B, e.entrada + Vector3.new(0, 3, 0))
	cmd("esconder", B, 2)
	check("medo: nunca susto em quem está escondido", cmd("susto", "atras", B) == false and not cmd("medo").aparicao)
	cmd("sairEsc", B)
	cmd("pausarDiretor", false)
	local a0 = cmd("medo").ticks
	task.wait(1)
	check("medo: diretor volta a tiquetaquear", cmd("medo").ticks - a0 >= 6)
	cmd("pausarDiretor", true)
	cmd("olhar", A, Vector3.new(0, 0, -1))
end)
seguro("objetivos", function()
	cmd("sombraReiniciar", Vector3.new(170, 0, -30), 0)
	local o = cmd("objetivo")
	for i, p in ipairs(o.chaves) do
		cmd("mover", A, p)
		check("chave " .. i, cmd("item", A, "chave", i) == true)
	end
	cmd("mover", A, Vector3.new(0, 3, Mapa.PORTAO.z + 4))
	check("portão destrancado", cmd("portao", A) == true and cmd("fase").portao == true)
	o = cmd("objetivo")
	for i, p in ipairs(o.paginas) do
		cmd("mover", B, p)
		check("página " .. i, cmd("item", B, "pagina", i) == true)
	end
	check("etapa torre", cmd("fase").etapa == "torre", cmd("fase").etapa)
	cmd("mover", A, Vector3.new(Mapa.FIM[1], 3, Mapa.FIM[2]))
	local t = os.clock()
	while os.clock() - t < 3 and cmd("fase").fase ~= "FIM" do task.wait(0.1) end
	local f = cmd("fase")
	check("igreja -> fim do Capítulo 1", f.fase == "FIM" and f.resultado == "vitoria", f.fase)
	check("Sombra no telhado da igreja", cmd("sombra").congelado == true)
	task.wait(3.5)
	check("as luzes morreram", cmd("luzesAcesas") == 0, cmd("luzesAcesas"))
	t = os.clock()
	while os.clock() - t < Config.RODADA.ESPERA_FIM + 4 and cmd("fase").fase ~= "LOBBY" do task.wait(0.25) end
	f = cmd("fase")
	check("volta ao saguão e reinicia", f.fase == "LOBBY" and not f.portao and f.itens == 0 and cmd("luzesAcesas") > 10, f.fase)
end)
seguro("audio", function()
	-- todos os sons e texturas carregam pelo ContentProvider (ids de config/ids.json)
	local Ids = require(RS.Shared.Ids)
	local CP = game:GetService("ContentProvider")
	local inst, ruins, n = {}, {}, 0
	for k, id in pairs(Ids.sons) do
		local s = Instance.new("Sound")
		s.Name, s.SoundId = k, "rbxassetid://" .. id
		table.insert(inst, s)
	end
	for k, id in pairs(Ids.imagens) do
		local d = Instance.new("Decal")
		d.Name, d.Texture = k, "rbxassetid://" .. id
		table.insert(inst, d)
	end
	CP:PreloadAsync(inst, function(id, st)
		n += 1
		if st ~= Enum.AssetFetchStatus.Success then table.insert(ruins, id .. "=" .. tostring(st)) end
	end)
	local curtos = {}
	local t0 = os.clock()
	for _, s in ipairs(inst) do
		if s:IsA("Sound") then s.Parent = workspace end
	end
	while os.clock() - t0 < 10 do
		local todos = true
		for _, s in ipairs(inst) do if s:IsA("Sound") and not s.IsLoaded then todos = false end end
		if todos then break end
		task.wait(0.5)
	end
	for _, s in ipairs(inst) do
		if s:IsA("Sound") and not (s.IsLoaded and s.TimeLength > 0.2) then table.insert(curtos, s.Name) end
	end
	R.audio = { n = n, ruins = ruins, naoCarregados = curtos }
	check("sons e texturas carregam (ContentProvider), com os do medo", #inst >= 37 and Ids.sons.presenca ~= nil and Ids.imagens.geada ~= nil and #ruins == 0, n .. " assets; " .. table.concat(ruins, ", "))
	R.audio.duracoes = {}
	for _, s in ipairs(inst) do if s:IsA("Sound") then R.audio.duracoes[s.Name] = math.floor(s.TimeLength * 10) / 10 s:Destroy() end end
	check("sons com duração (IsLoaded)", #curtos == 0, table.concat(curtos, ","))
end)
seguro("limpar", function() cmd("limpar") end)
seguro("final", function()
	local d = SS.Diagnostico:Invoke()
	for _, e in ipairs(d.erros or {}) do table.insert(R.erros, e) end
	check("Diagnostico.erros vazio no fim", #(d.erros or {}) == 0, #(d.erros or {}))
	check("sem erros no log do servidor", #R.log == 0, R.log[1])
	R.sombraDiag = d.sombra
end)
check("harness sem erros", #R.harness == 0, #R.harness)
local ok = true
for _, c in ipairs(R.checks) do if not c.ok then ok = false end end
R.ok = ok
print("SMOKE_JSON " .. HttpService:JSONEncode(R))
return 0
