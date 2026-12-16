-- Smoke real do NOITE SEM NATAL (Story: NOITE-FATIA), rodado por tools/testar_no_roblox.py numa sessão de Luau Execution
-- (Open Cloud) sobre uma versão SAVED. Tudo em xpcall (falha do harness ≠ falha do jogo); imprime "SMOKE_JSON {...}".
-- 1. o servidor sobe sozinho (ServidorPronto) e a floresta termina; Diagnostico sem erros, orçamento de partes;
-- 2. malhas carregadas (Modelos.estado), Sombra com 50 ossos/7 MeshParts/máscaras/saco, de frente para -Z (giro desfeito),
--    porta da casa1 onde o info diz, terreno real (asfalto/pedra/neve);
-- 3. IA: tiques a 10 Hz, PathfindingService calcula caminho entre nós da ronda, jogador falso à vista -> CHASE e ele anda
--    (cinemático, sem solver), escondido -> não visto;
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
while os.clock() - t0 < 90 and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.5) end
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
R.boot_s = math.floor((os.clock() - t0) * 10) / 10
local H
seguro("Boot", function() H = require(SS.Modules.Boot).iniciar({ teste = true }) end)
local D
local t1 = os.clock()
while os.clock() - t1 < 60 do
	local ok, d = pcall(function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
	if ok and d and d.floresta ~= nil then D = d break end
	task.wait(1)
end
local Config = require(RS.Shared.Config)
local Mapa = require(RS.Shared.Mapa)
local VD = require(RS.Shared.VilaDados)
local Rig = require(RS.Shared.SombraRig)
check("servidor subiu sozinho", R.autoRun, R.boot_s .. " s")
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
	R.diagnostico = { partes = D.partes, passos = D.passos, vila = D.vila and { casas = D.vila.casas, luzes = D.vila.luzes }, floresta = D.floresta, malhas = D.malhas }
else
	check("Diagnostico respondeu", false)
end
local ctx = H and H.ctx
seguro("sombra", function()
	local S = ctx.sombra
	local m = S.modelo
	local ossos, mesh = 0, 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Bone") then ossos += 1 end
		if d:IsA("MeshPart") and d.Name:sub(1, 7) == "Sombra_" then mesh += 1 end
	end
	check("Sombra: ossos do rig", ossos == #Rig.ossos, ossos .. "/" .. #Rig.ossos)
	check("Sombra: 7 MeshParts do corpo", mesh == 7, mesh)
	check("Sombra: máscaras e saco", S.info.mascaras.rasgando and S.info.mascaras.mandibula and S.info.saco)
	local mk = m:FindFirstChild("Sombra_Mascara", true)
	local lz = mk and m:GetPivot():PointToObjectSpace(mk.Position).Z
	check("Sombra de frente para -Z (giro do upload desfeito)", lz ~= nil and lz < -0.2, lz)
	local _, ext = m:GetBoundingBox()
	check("Sombra na escala", ext.Y > 6.5 and ext.Y < 9.5, math.floor(ext.Y * 100) / 100)
	R.sombra = { ossos = ossos, mesh = mesh, extents = { ext.X, ext.Y, ext.Z }, mascaraZ = lz }
end)
seguro("encaixe", function()
	local b1 = Mapa.construcoes()[1]
	local porta = workspace.Mapa.Vila.casa1.Malha:FindFirstChild("Door")
	local esperado = b1.cf * Mapa.v3(VD.casa_vila.partes.Door.centro_caixa_roblox)
	local e = porta and (porta.Position - esperado).Magnitude
	check("porta da casa1 onde o info diz", e ~= nil and e < 0.2, e)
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
	local S = ctx.sombra
	local a = S.diag.ticks
	task.wait(2)
	local n = S.diag.ticks - a
	check("IA a ~10 Hz", n >= 12 and n <= 26, n .. " tiques em 2 s")
	local pts = ctx.caminho(Vector3.new(0, 0, 140), Vector3.new(-138, 0, 110))
	check("PathfindingService calcula caminho na vila", pts ~= nil and #pts > 3, pts and #pts)
	local pts2 = ctx.caminho(Vector3.new(0, 0, 58), Mapa.portas(Mapa.construcoes()[1])[1].dentro)
	check("caminho até dentro de uma casa (porta)", pts2 ~= nil and #pts2 > 3, pts2 and #pts2)
	R.ia = { estado = S.ia.estado, caminhos = S.diag.caminhos, falhas = S.diag.falhas, log = S.ia.log }
end)
-- jogadores falsos + rodada
local P = ctx and ctx.partida
local function falso(id, pos)
	local ch = Instance.new("Model")
	ch.Name = "Falso" .. id
	local hrp = Instance.new("Part")
	hrp.Name, hrp.Anchored, hrp.CanCollide, hrp.Size, hrp.CFrame = "HumanoidRootPart", true, false, Vector3.new(2, 2, 1), CFrame.new(pos)
	hrp.Parent = ch
	local head = Instance.new("Part")
	head.Name, head.Anchored, head.CanCollide, head.Size, head.CFrame = "Head", true, false, Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, 1.5, 0))
	head.Parent = ch
	ch.PrimaryPart = hrp
	ch.Parent = workspace
	local f = { UserId = id, Name = "Falso" .. id, DisplayName = "Falso" .. id, Character = ch }
	table.insert(ctx.falsos, f)
	P.entrar(f)
	P.personagem(f)
	return f
end
local function mover(f, pos) f.Character:PivotTo(CFrame.new(pos)) end
local A, B
seguro("rodada", function()
	A = falso(-101, Vector3.new(0, 3, 226))
	B = falso(-102, Vector3.new(4, 3, 226))
	P.acao(A, "votar", true)
	P.acao(B, "votar", true)
	local t = os.clock()
	while os.clock() - t < 12 and P.r.fase ~= "JOGANDO" do task.wait(0.2) end
	check("votação -> rodada começou", P.r.fase == "JOGANDO" and P.o ~= nil, P.r.fase)
	check("itens sorteados no mundo", workspace:FindFirstChild("Itens") ~= nil and #workspace.Itens:GetChildren() == Config.OBJETIVOS.CHAVES + Config.OBJETIVOS.PAGINAS + Config.OBJETIVOS.PILHAS)
end)
seguro("perseguicao", function()
	local S = ctx.sombra
	mover(B, Vector3.new(160, 3, 200))
	S.reiniciar(Vector3.new(0, 0, 70))
	mover(A, Vector3.new(0, 3, 44)) -- 26 studs à frente na rua principal (frente = -Z)
	local t = os.clock()
	while os.clock() - t < 4 and S.ia.estado ~= "CHASE" do task.wait(0.1) end
	check("jogador à vista -> CHASE", S.ia.estado == "CHASE", S.ia.estado)
	check("máscara da mandíbula na perseguição", S.modelo:GetAttribute("Mascara") == "mandibula")
	local z0 = S.pos.Z
	task.wait(1)
	check("ele corre atrás (movimento cinemático)", z0 - S.pos.Z > 5, math.floor((z0 - S.pos.Z) * 10) / 10)
	R.perseguicao = { log = S.ia.log, pos = { S.pos.X, S.pos.Y, S.pos.Z } }
	mover(A, Vector3.new(-170, 3, 200))
end)
seguro("escondido", function()
	local S = ctx.sombra
	local E = ctx.Esconderijos
	local spot = E.lista[1]
	mover(B, spot.entrada + Vector3.new(0, 3, 0))
	local ok = P.esconder(B, spot.id)
	check("falso se esconde", ok == true and P.estado(B) == "escondido")
	S.reiniciar(spot.entrada + spot.frente * 6 - Vector3.new(0, spot.entrada.Y, 0) + Vector3.new(0, spot.entrada.Y, 0))
	S.yaw = math.atan2(spot.frente.X, spot.frente.Z)
	local chase = false
	local t = os.clock()
	while os.clock() - t < 2.5 do
		if S.ia.estado == "CHASE" and S.ia.alvo == B.UserId then chase = true end
		task.wait(0.1)
	end
	check("escondido não é visto", not chase, S.ia.estado)
	-- ele checa o esconderijo: o falso aguenta a respiração
	B.respirar = "ok"
	local res
	P.checar(spot.id, false, function(r) res = r end)
	task.wait(0.6)
	check("checar esconderijo -> respirar -> escapou", res == "escapou", res)
	P.sairEsconderijo(B)
end)
seguro("objetivos", function()
	ctx.sombra.reiniciar(Vector3.new(170, 0, -30))
	for i, c in ipairs(P.o.chaves) do
		mover(A, c.pos)
		check("chave " .. i, P.item("chave", i, A) == true)
	end
	mover(A, Vector3.new(0, 3, Mapa.PORTAO.z + 4))
	check("portão destrancado", P.portao(A) == true and ctx.cons.portao.aberto)
	for i, pg in ipairs(P.o.paginas) do
		mover(A, pg.pos)
		check("página " .. i, P.item("pagina", i, A) == true)
	end
	check("etapa torre", P.o.etapa == "torre", P.o.etapa)
	mover(A, Vector3.new(Mapa.FIM[1], 3, Mapa.FIM[2]))
	local t = os.clock()
	while os.clock() - t < 3 and P.r.fase ~= "FIM" do task.wait(0.1) end
	check("igreja -> fim do Capítulo 1", P.r.fase == "FIM" and P.r.resultado == "vitoria", P.r.fase)
	check("Sombra no telhado da igreja", ctx.sombra.congelado == true)
	task.wait(3)
	check("as luzes morreram", ctx.Vila.luzes[1] ~= nil and (ctx.Vila.luzes[#ctx.Vila.luzes].luz == nil or ctx.Vila.luzes[#ctx.Vila.luzes].luz.Enabled == false))
	t = os.clock()
	while os.clock() - t < Config.RODADA.ESPERA_FIM + 4 and P.r.fase ~= "LOBBY" do task.wait(0.25) end
	check("volta ao saguão e reinicia", P.r.fase == "LOBBY" and not ctx.cons.portao.aberto and workspace:FindFirstChild("Itens") == nil, P.r.fase)
end)
seguro("limpar", function()
	for _, f in ipairs({ A, B }) do
		P.sair(f)
		f.Character:Destroy()
	end
	table.clear(ctx.falsos)
end)
seguro("final", function()
	local d = SS.Diagnostico:Invoke()
	for _, e in ipairs(d.erros or {}) do table.insert(R.erros, e) end
	check("Diagnostico.erros vazio no fim", #(d.erros or {}) == 0, #(d.erros or {}))
	R.sombraDiag = d.sombra
end)
check("harness sem erros", #R.harness == 0, #R.harness)
local ok = true
for _, c in ipairs(R.checks) do if not c.ok then ok = false end end
R.ok = ok
print("SMOKE_JSON " .. HttpService:JSONEncode(R))
return 0
