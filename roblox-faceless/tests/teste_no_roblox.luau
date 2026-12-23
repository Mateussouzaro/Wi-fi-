-- Smoke real do FACELESS (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py numa sessão de Luau Execution sobre uma versão SAVED.
-- A sessão não roda os Scripts do lugar: o harness sobe o Boot uma vez (modo DEV) e conversa pelo gancho TesteFaceless. Imprime SMOKE_JSON {...}.
--   1 biblioteca e kit no arquivo · 2 hotel montado sem erro e dentro do limite · 3 PathfindingService: cada objetivo na etapa certa, nós da ronda e
--   esconderijos · 4 monstro: perseguição, porta, escada · 5 Capítulo 1 do começo ao fim com dois jogadores falsos · 6 gravação no DataStore
local HttpService, LogService = game:GetService("HttpService"), game:GetService("LogService")
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {}, tempos = {} }
local t0 = os.clock()
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe ~= nil and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe ~= nil and (" (" .. tostring(detalhe) .. ")") or ""))
	return cond
end
local function parte(nome, f) -- falha do harness não esconde o resto
	local ok, e = xpcall(f, debug.traceback)
	R.tempos[nome] = math.floor((os.clock() - t0) * 10) / 10
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(e))
		print("HARNESS " .. nome .. ": " .. tostring(e))
	end
end
LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError and #R.log < 30 then table.insert(R.log, m) end end)
local function ate(s, fn)
	local fim = os.clock() + s
	repeat
		if fn() then return true end
		task.wait(0.1)
	until os.clock() > fim
	return fn() == true
end

local Shared, Mods = RS:WaitForChild("Shared"), SS:WaitForChild("Modules")
local Config, Planta, Kit, Materiais = require(Shared.Config), require(Shared.Planta), require(Shared.Kit), require(Shared.Materiais)
local H, T
R.autoRun = workspace:GetAttribute("ServidorPronto") == true

parte("arquivo", function()
	local MS, n = game:GetService("MaterialService"), 0
	for _, m in pairs(Materiais.materiais) do
		local v = MS:FindFirstChild(m.nome)
		if v and v:IsA("MaterialVariant") then n += 1 end -- os mapas não são legíveis por script (capacidade Plugin)
	end
	local total = 0
	for _ in pairs(Materiais.materiais) do total += 1 end
	check("materiais PBR no lugar", total > 0 and n == total, n .. " de " .. total)
	local kit, pecas, malhas, sem = SS:FindFirstChild("Kit"), 0, 0, {}
	for _, m in ipairs(kit and kit:GetChildren() or {}) do
		pecas += 1
		for _, p in ipairs(m:GetChildren()) do
			malhas += 1
			local g, mat = p.Name:match("^(.-)__(.+)$")
			if not p:IsA("MeshPart") or p.MeshId == "" then table.insert(sem, m.Name .. "/" .. p.Name) end
			if mat and Materiais.materiais[mat:match("^(.-)__%x%x%x%x%x%x$") or mat] then
				if not p:FindFirstChildOfClass("SurfaceAppearance") then table.insert(sem, m.Name .. "/" .. p.Name .. " sem textura") end
			end
			if g and g == "" then table.insert(sem, m.Name .. " nome") end
		end
	end
	R.kit = { pecas = pecas, malhas = malhas }
	check("kit no arquivo com malha e textura", pecas > 100 and #sem == 0, pecas .. " peças, " .. malhas .. " malhas " .. (sem[1] or ""))
	check("streaming ligado", workspace.StreamingEnabled == true)
end)

--- a imagem está gravada no arquivo? (lê o Content; escrever só o build.py pode)
local function temMapa(o, campo) return o ~= nil and o[campo].SourceType == Enum.ContentSourceType.Uri and #o[campo].Uri > 13 end
parte("texturas", function()
	local n, sem = 0, {}
	for _, s in ipairs(SS.Kit:GetDescendants()) do
		if s:IsA("SurfaceAppearance") then
			n += 1
			if not (temMapa(s, "ColorMapContent") and (temMapa(s, "NormalMapContent") or s.Parent.Name:match("^Tela"))) then table.insert(sem, s:GetFullName()) end
		end
	end
	check("mapas PBR nas malhas do kit", n > 500 and #sem == 0, n .. " " .. (sem[1] or ""))
	local moldes, m, semMarca = SS:FindFirstChild("Marcas"), 0, {}
	for _, d in ipairs(moldes and moldes:GetChildren() or {}) do
		m += 1
		if d.Texture == "" then table.insert(semMarca, d.Name) end
		if temMapa(d, "NormalMapContent") then R.marcasComRelevo = (R.marcasComRelevo or 0) + 1 end
	end
	check("moldes dos decalques", m >= 30 and #semMarca == 0 and (R.marcasComRelevo or 0) > 10, m .. ", com relevo " .. tostring(R.marcasComRelevo))
end)

local loja, dss = nil, nil
parte("hotel", function()
	pcall(function() dss = game:GetService("DataStoreService"):GetDataStore("FacelessSmoke_v1") end)
	loja = dss
	-- tempos curtos só aqui (os de verdade estão em tests/test_partida.lua)
	Config.RODADA.INTRO, Config.CAPITULO.GRAVACAO_S, Config.CAPITULO.ELEVADOR_DESCE, Config.CAPITULO.PORTAO_S = 2, 1.5, 3, 6
	H = require(Mods.Boot).iniciar({ teste = true, modo = "DEV", loja = loja })
	T = SS:WaitForChild("TesteFaceless", 5)
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("servidor sobe sem erro", #d.erros == 0, d.erros[1] or (#d.passos .. " passos"))
	check("partes dentro do limite", d.partes < d.limite, d.partes .. " de " .. d.limite)
	check("nenhum objeto sem peça", #H.hotel.semPeca == 0, table.concat(H.hotel.semPeca, ","))
	local m, p, faltam = 0, 0, {}
	for _, n in pairs(d.pecas.malha) do m += n end
	for k, n in pairs(d.pecas.provisoria) do p += n table.insert(faltam, k) end
	table.sort(faltam)
	R.pecas = { malha = m, provisoria = p, faltam = faltam }
	R.contagem = d.hotel
	check("peças: malhas enviadas em uso", m > 300, m .. " com malha, " .. p .. " provisórias")
	check("nenhuma peça provisória", p == 0, table.concat(faltam, ","))
	local marcas = H.hotel.pasta:FindFirstChild("Marcas")
	local n, relevo = 0, 0
	for _, x in ipairs(marcas and marcas:GetDescendants() or {}) do
		if x:IsA("Decal") then
			n += 1
			if temMapa(x, "NormalMapContent") then relevo += 1 end
		end
	end
	check("decalques no hotel com relevo", n > 100 and relevo > 50, n .. " decalques, " .. relevo .. " com relevo")
end)

parte("corpo", function() -- a malha com ossos que cada cliente veste
	local Rig, Anim = require(Shared.RigMonstro), require(Shared.AnimMonstro)
	local pasta = RS:FindFirstChild("Moldes")
	check("o corpo dele carrega", ate(20, function() return pasta ~= nil and pasta:FindFirstChild("Monstro") ~= nil end))
	local m = pasta.Monstro
	local ossos, n, tri, base = {}, 0, 0, m:GetPivot()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Bone") then
			n += 1
			ossos[d.Name] = base:ToObjectSpace(d.WorldCFrame)
		elseif d:IsA("MeshPart") then
			tri += 1
			local s = d:FindFirstChildOfClass("SurfaceAppearance")
			if not temMapa(s, "ColorMapContent") then R.corpoSemPele = d.Name end
		end
	end
	local casa = Anim.casar(Rig, ossos)
	check("ossos no lugar que as poses esperam", casa ~= nil and casa.erro < 0.1 and n == 72, n .. " ossos, " .. tri .. " malhas, erro " .. tostring(casa and casa.erro))
	check("pele do corpo", R.corpoSemPele == nil and tri == 6, R.corpoSemPele)
	-- a pose posta no osso de verdade sai onde o rig espera (o mesmo que o cliente faz a cada quadro)
	local pose = Anim.nova(Rig)
	Anim.alvo(pose, Rig.poses, { estado = "CHASE", acao = "", vel = 20, agachar = 0, fase = 1.2, t = 3 }, Config.CORPO_MONSTRO)
	local c, quer, pior, medidos = m:Clone(), Anim.posar(Rig, pose), 0, 0
	c.Parent = workspace
	for _, d in ipairs(c:GetDescendants()) do if d:IsA("Bone") and casa.K[d.Name] then d.Transform = Anim.transform(casa.K[d.Name], Anim.cf(pose[d.Name])) end end
	local espaco = c:GetPivot() * CFrame.new(casa.desvio) * casa.giro
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("Bone") and quer[d.Name] then
			medidos += 1
			pior = math.max(pior, (espaco:ToObjectSpace(d.TransformedWorldCFrame).Position - quer[d.Name].Position).Magnitude)
		end
	end
	check("a pose de corrida sai certa nos ossos de verdade", medidos == 72 and pior < 0.1, medidos .. " ossos, erro " .. pior)
	c:Destroy()
end)

local function ponto(p) local x, y, z = Planta.ponto(p) return Vector3.new(x, y, z) end
local function piso(p) -- altura do chão da sala naquele ponto (o mezanino do saguão fica em 14)
	local s = Planta.sala(p.X, p.Y + 0.5, p.Z)
	if not s then return nil end
	return s.id == "saguao" and p.Y > 13 and 14 or (s.alt > 13 and s.id ~= "saguao" and math.floor(p.Y / 7 + 0.5) * 7) or s.y, s
end
local function chega(a, b) -- caminho de verdade até b
	local t = T:Invoke("caminho", a, b)
	if not t or #t == 0 then return false end
	local f = t[#t]
	return Vector3.new(f.X - b.X, 0, f.Z - b.Z).Magnitude < 5 and math.abs(f.Y - b.Y) < 6
end
local function emPe(p, de) -- onde alguém fica em pé para usar o que está em p (com de: o primeiro lugar a que se chega andando de lá)
	local y, s = piso(p)
	if not y then return nil end
	if Planta.livre(p.X, y, p.Z, 1.6, 5) then return Vector3.new(p.X, y, p.Z) end
	local tentou = {}
	local cand = {}
	for ix = -7, 7, 0.5 do for iz = -7, 7, 0.5 do if ix * ix + iz * iz <= 49 then table.insert(cand, { ix * ix + iz * iz, p.X + ix, p.Z + iz }) end end end
	table.sort(cand, function(a, b) return a[1] < b[1] end)
	for _, c in ipairs(cand) do
		local q = Planta.sala(c[2], y + 1, c[3])
		if q and (q == s or (q.quarto and q.quarto == s.quarto)) and Planta.livre(c[2], y, c[3], 1.5, 5) then
			local v, novo = Vector3.new(c[2], y, c[3]), true
			if not de then return v end
			for _, u in ipairs(tentou) do if (u - v).Magnitude < 2.9 then novo = false end end
			if novo and #tentou < 6 then
				table.insert(tentou, v)
				if chega(de, v) then return v end
			end
		end
	end
	return nil, tentou[1]
end

parte("caminhos", function()
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	check("a partida começa", ate(12, function() return T:Invoke("resumo").rodada.fase == "JOGANDO" end))
	local D, ini = Planta.montar().dados, Vector3.new(0, 0, 40)
	local ruins, n = {}, 0
	local function rota(nome, de, para, quer)
		n += 1
		local b, tentou = emPe(para, de)
		if (b ~= nil) ~= quer then table.insert(ruins, nome .. ((b or tentou) and "" or " (sem lugar em pé)")) end
	end
	local L = T:Invoke("lugares").fixos
	for i, c in ipairs(D.CHAVE) do rota("chave" .. i, ini, ponto(c), true) end
	rota("gerador antes da chave", ini, L.gerador1.pos, false)
	T:Invoke("destrancar", "chave")
	task.wait(0.5)
	rota("gerador1", ini, L.gerador1.pos, true)
	rota("gerador2", ini, L.gerador2.pos, true)
	for q, l in pairs(D.FUSIVEIS) do for i, f in ipairs(l) do rota("fusivel " .. q .. "/" .. i, ini, ponto(f), true) end end
	rota("segurança antes dos fusíveis", ini, L.gravador.pos, false)
	T:Invoke("destrancar", "energia")
	T:Invoke("destrancar", "fusiveis")
	task.wait(0.5)
	rota("caixa", ini, L.caixa.pos, true)
	rota("gravador", ini, L.gravador.pos, true)
	rota("teclado", ini, L.teclado.pos, true)
	rota("telefone", ini, L.telefone.pos, true)
	T:Invoke("destrancar", "final")
	task.wait(0.5)
	rota("alavanca pela porta corta-fogo", Vector3.new(D.MONSTRO.final.x, -14, D.MONSTRO.final.z), L.alavanca.pos, true)
	check("PathfindingService: objetivos na ordem do capítulo", #ruins == 0, #ruins == 0 and n .. " rotas" or table.concat(ruins, "; "))
	local de, maus = ponto(D.MONSTRO.inicio), {}
	for _, no in ipairs(D.NOS) do if not chega(de, ponto(no)) then table.insert(maus, no.id) end end
	for _, f in ipairs(D.FUNDOS) do if not chega(de, ponto(f)) then table.insert(maus, "fundo " .. f.id) end end
	check("ele alcança todos os nós da ronda", #maus == 0, #maus == 0 and #D.NOS + #D.FUNDOS or table.concat(maus, "; "))
	local esc = {}
	for _, e in ipairs(T:Invoke("esconderijos")) do if not chega(de, e.entrada) then table.insert(esc, e.id) end end
	check("ele alcança a entrada de todo esconderijo", #esc == 0, #esc == 0 and #T:Invoke("esconderijos") or table.concat(esc, "; "))
end)

parte("monstro", function()
	T:Invoke("mover", 2, Vector3.new(-45, 3, 25))
	T:Invoke("mover", 1, Vector3.new(0, 17, -5))
	T:Invoke("protegido", 1, 60)
	T:Invoke("protegido", 1, -1)
	T:Invoke("monstroEm", Vector3.new(50, 14, -5), math.rad(90))
	check("vê no corredor e persegue", ate(6, function() return T:Invoke("monstro").estado == "CHASE" end), T:Invoke("monstro").estado)
	local a = T:Invoke("monstro").pos
	task.wait(1.6)
	local b = T:Invoke("monstro").pos
	check("anda até o jogador", (a - b).Magnitude > 6, string.format("%.1f studs", (a - b).Magnitude))
	check("alcança e fere", ate(8, function() return T:Invoke("resumo").rodada.jogadores ~= nil and #T:Invoke("eventos", 1) >= 0 and H.ctx.partida.r.jogadores[1].vida < 100 end), H.ctx.partida.r.jogadores[1].vida)
	-- porta fechada no caminho e escada até o subsolo
	T:Invoke("mover", 1, Vector3.new(-45, 3, 30))
	T:Invoke("protegido", 1, 120)
	T:Invoke("protegido", 2, 120)
	H.ctx.Portas.reiniciar()
	for _, t in ipairs({ "chave", "energia", "fusiveis", "final" }) do T:Invoke("destrancar", t) end
	local quarto = Planta.montar().porId.q101
	local alvo = Vector3.new((quarto.x0 + quarto.x1) / 2, quarto.y, quarto.z0 + 5)
	local p = emPe(alvo) or alvo
	T:Invoke("monstroEm", Vector3.new(30, 14, -5), 0)
	T:Invoke("monstroMarchar", p, 14, 14) -- só anda até o ponto (a IA fica de fora desta medida)
	check("abre a porta fechada e entra no quarto", ate(12, function() return (T:Invoke("monstro").pos - p).Magnitude < 5 end), tostring(T:Invoke("monstro").pos) .. " portas " .. H.ctx.monstro.diag.portas)
	local g = emPe(T:Invoke("lugares").fixos.gerador1.pos)
	T:Invoke("monstroMarchar", g, 14, 42)
	check("desce do 1º andar ao subsolo pelas escadas", ate(40, function() return (T:Invoke("monstro").pos - g).Magnitude < 6 end), tostring(T:Invoke("monstro").pos))
	T:Invoke("monstroOcultar")
end)

parte("capitulo", function()
	-- partida nova com os mesmos dois jogadores, monstro solto mas sem poder ferir (o azar não decide o smoke)
	T:Invoke("limpar")
	T:Invoke("recomecar")
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	check("partida nova", ate(10, function() return T:Invoke("resumo").rodada.fase == "JOGANDO" end))
	T:Invoke("protegido", 1, 400)
	T:Invoke("protegido", 2, 400)
	local function etapa() return T:Invoke("lugares").etapa end
	local function usar(id, tipo, i, onde)
		T:Invoke("mover", id, (emPe(onde) or onde) + Vector3.new(0, 3, 0))
		task.wait(0.15)
		return T:Invoke("usar", id, tipo, i)
	end
	local L = T:Invoke("lugares")
	check("1 chave", usar(1, "chave", 1, L.chave) == true and etapa() == "energia")
	check("ele acorda", ate(5, function() return T:Invoke("monstro").oculto == false end))
	check("2 geradores", usar(1, "gerador", 1, L.fixos.gerador1.pos) == true and usar(2, "gerador", 2, L.fixos.gerador2.pos) == true and ate(4, function() return etapa() == "fusiveis" end), etapa())
	local ok = true
	for i, f in ipairs(L.fusiveis) do ok = usar(i % 2 + 1, "fusivel", i, f) == true and ok end
	check("3 fusíveis", ok)
	check("4 caixa", usar(1, "caixa", 1, L.fixos.caixa.pos) ~= nil and usar(2, "caixa", 1, L.fixos.caixa.pos) ~= nil and etapa() == "gravacoes", etapa())
	for i = 1, 3 do
		usar(1, "gravador", 1, L.fixos.gravador.pos)
		check("5 fita " .. i, ate(4, function() return H.ctx.roteiro.cap.fitas[i] == true end))
	end
	local c = T:Invoke("lugares").codigo
	usar(1, "teclado", 1, L.fixos.teclado.pos)
	check("6 código", T:Invoke("acao", 1, "codigo", { c[1], c[2], c[3] }) == true and etapa() == "elevador", table.concat(c, ""))
	T:Invoke("mover", 1, Vector3.new(35, 3, 40))
	T:Invoke("mover", 2, Vector3.new(36, 3, 39))
	check("7 elevador desce", ate(12, function() return etapa() == "fuga" end) and T:Invoke("pos", 1).Y < -9, T:Invoke("pos", 1))
	usar(1, "alavanca", 1, L.fixos.alavanca.pos)
	check("8 portão", ate(14, function() return H.ctx.roteiro.cap.portao >= 1 end), H.ctx.roteiro.cap.portao)
	check("perseguição final", T:Invoke("monstro").estado ~= "OCULTO", T:Invoke("monstro").estado)
	T:Invoke("mover", 2, Vector3.new(143, -4, 20))
	task.wait(0.4)
	T:Invoke("mover", 1, Vector3.new(143, -4, 18))
	check("9 fuga: vitória", ate(4, function() local r = T:Invoke("resumo").rodada return r.fase == "FIM" and r.resultado == "vitoria" end), T:Invoke("resumo").rodada.resultado)
	if dss then
		local gravou = ate(12, function()
			local s, v = pcall(function() return dss:GetAsync("j_1") end)
			return s and type(v) == "table" and v.fugas ~= nil and v.fugas >= 1
		end)
		check("progresso gravado no DataStore", gravou)
		pcall(function() dss:RemoveAsync("j_1") dss:RemoveAsync("j_2") end)
	end
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("nenhum erro nos laços", #d.erros == 0, d.erros[1])
	R.monstro, R.assombro = d.monstro, d.assombro
end)

local falhas = 0
for _, c in ipairs(R.checks) do if not c.ok then falhas += 1 end end
R.ok = falhas == 0 and #R.harness == 0 and #R.checks > 25
R.falhas, R.total, R.segundos = falhas, #R.checks, math.floor(os.clock() - t0)
print("SMOKE_JSON " .. HttpService:JSONEncode(R))
return R.ok and 0 or 1
