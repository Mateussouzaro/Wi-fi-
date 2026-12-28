-- Smoke real do FACELESS (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py numa sessão de Luau Execution sobre uma versão SAVED.
-- A sessão não roda os Scripts do lugar: o harness sobe o Boot uma vez (modo DEV) e conversa pelo gancho TesteFaceless. Imprime SMOKE_JSON {...}.
--   1 biblioteca e kit no arquivo · 2 hotel montado sem erro e dentro do limite · 3 PathfindingService: cada objetivo na etapa certa, nós da ronda e
--   esconderijos · 4 monstro: perseguição, porta, escada · 4b restaurante, cozinha e lavanderia: portas de vaivém, passa-pratos, sustos, ele lá
--   dentro · 4c laboratório, parede do mural e ventilação · 5 Capítulo 1 do começo ao fim com dois jogadores falsos · 6 gravação no DataStore
local Config, Planta, Kit, Materiais = require(Shared.Config), require(Shared.Planta), require(Shared.Kit), require(Shared.Materiais)
local H, T
R.autoRun = workspace:GetAttribute("ServidorPronto") == true

parte("arquivo", function()
	local MS, n, total, sobra = game:GetService("MaterialService"), 0, 0, {}
	for k, m in pairs(Materiais.materiais) do
		local v = MS:FindFirstChild(m.nome) -- os mapas não são legíveis por script (capacidade Plugin)
		if k:sub(1, 4) == "uni_" then -- a pintura de um uniforme só serve à malha dele: não vira material do mundo
			if v then table.insert(sobra, k) end
		else
			total += 1
			if v and v:IsA("MaterialVariant") then n += 1 end
		end
	end
	check("materiais PBR no lugar", total >= 46 and n == total and #sobra == 0, n .. " de " .. total .. " " .. table.concat(sobra, ", "))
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
	check("o jogo espera, em vez de deixar cair, onde o chão não carregou", workspace.StreamingIntegrityMode == Enum.StreamingIntegrityMode.PauseOutsideLoadedArea, tostring(workspace.StreamingIntegrityMode))
	local PS = game:GetService("Players")
	local antes = PS.CharacterAutoLoads
	PS.CharacterAutoLoads = false
	local segura = PS.CharacterAutoLoads == false
	PS.CharacterAutoLoads = antes
	check("dá para segurar o nascimento até o hotel ficar pronto", segura and PS.CharacterAutoLoads == antes, tostring(antes))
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

local loja, dss, custos = nil, nil, {}
parte("hotel", function()
	pcall(function() dss = game:GetService("DataStoreService"):GetDataStore("FacelessSmoke_v1") end)
	loja = dss
	-- tempos curtos só aqui (os de verdade estão em tests/test_partida.lua)
	Config.RODADA.INTRO, Config.CAPITULO.GRAVACAO_S, Config.CAPITULO.ELEVADOR_DESCE, Config.CAPITULO.PORTAO_S = 2, 1.5, 3, 6
	H = require(Mods.Boot).iniciar({ teste = true, modo = "DEV", loja = loja })
	T = SS:WaitForChild("TesteFaceless", 5)
	for _, k in ipairs({ "quadro", "decimo" }) do -- quanto o servidor gasta por quadro (as duas metades de H.passo)
		local f = H[k]
		H[k] = function(dt)
			local a = os.clock()
			f(dt)
			a = os.clock() - a
			if k == "quadro" then table.insert(custos, a) else custos[#custos] += a end
		end
	end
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
	-- fora da conta: a rampa dá para a rua e as escadas têm vão morto embaixo dos lances (quem anda ali é medido por tools/modelagem/furos.py)
	hotelNoLugar(H.hotel, H.hotel.planta, { rampa = true, escada_servico = true, emerg_alta = true, emerg_baixa = true })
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
	check("ossos no lugar que as poses esperam", casa ~= nil and casa.erro < 0.1 and n == 98, n .. " ossos, " .. tri .. " malhas, erro " .. tostring(casa and casa.erro))
	check("pele do corpo", R.corpoSemPele == nil and tri == 7, R.corpoSemPele)
	-- a pose posta no osso de verdade sai onde o rig espera (o mesmo que o cliente faz a cada quadro)
	local pose = Anim.nova(Rig)
	Anim.alvo(pose, Rig.poses, { estado = "CHASE", acao = "", vel = 20, agachar = 0, fase = 1.2, t = 3 }, Config.CORPO_MONSTRO)
	local flor = Anim.flor()
	Anim.florir(flor, 1, 0.5, Config.CORPO_MONSTRO)
	Anim.florir(flor, 1, 0.5, Config.CORPO_MONSTRO)
	Anim.rosto(pose, Rig.poses.rosto_aberto, flor, 3, Config.CORPO_MONSTRO)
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
	check("a pose de corrida, com o rosto em flor, sai certa nos ossos de verdade", medidos == 98 and pior < 0.1 and flor.maior > 0.9, medidos .. " ossos, erro " .. pior)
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
	local firme, solto = T:Invoke("pos", 2), H.ctx.falsos[2].Character.HumanoidRootPart
	solto.Anchored = false -- os bonecos ficam presos no ar; o resgate só olha corpo solto
	task.wait(0.4)
	T:Invoke("mover", 2, Vector3.new(20, -70, 40))
	local voltou = ate(3, function() return H.ctx.Jogadores.resgates >= 1 and (T:Invoke("pos", 2) - firme).Magnitude < 8 end)
	solto.Anchored = true
	check("quem cai do mapa volta para o último chão firme", voltou, tostring(firme) .. " -> " .. tostring(T:Invoke("pos", 2)))
	T:Invoke("mover", 2, firme)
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
	local COM_LUZ = { restaurante = true, cozinha = true } -- só abrem quando a energia volta
	for q, l in pairs(D.FUSIVEIS) do for i, f in ipairs(l) do rota("fusivel " .. q .. "/" .. i .. " sem energia", ini, ponto(f), not COM_LUZ[q]) end end
	rota("segurança antes dos fusíveis", ini, L.gravador.pos, false)
	T:Invoke("destrancar", "energia")
	task.wait(0.5)
	for q in pairs(COM_LUZ) do for i, f in ipairs(D.FUSIVEIS[q]) do rota("fusivel " .. q .. "/" .. i, ini, ponto(f), true) end end
	local function noLab(p) local s = Planta.sala(p.X, p.Y + 0.5, p.Z) return s ~= nil and s.id == "laboratorio" end
	for _, a in ipairs(D.ABRIR) do if not noLab(L[a.id].pos) then rota("móvel " .. a.id, ini, L[a.id].pos, true) end end
	rota("13º prato", ini, L.tampa.pos, true)
	T:Invoke("destrancar", "fusiveis")
	task.wait(0.5)
	rota("caixa", ini, L.caixa.pos, true)
	rota("gravador", ini, L.gravador.pos, true)
	rota("teclado", ini, L.teclado.pos, true)
	rota("telefone", ini, L.telefone.pos, true)
	T:Invoke("destrancar", "final")
	task.wait(0.5)
	-- o laboratório: ninguém chega antes de o fundo do guarda-roupa ceder; depois se passa por dentro do móvel, e só então pela porta
	rota("laboratório antes da hora", ini, L.doc_lab.pos, false)
	local arm = H.ctx.Esconderijos.porId["porao/guarda_roupa_porao"]
	T:Invoke("mover", 1, arm.entrada + Vector3.new(0, 3, 0))
	task.wait(0.15)
	check("o fundo do guarda-roupa do porão cede para quem está dentro", T:Invoke("esconder", 1, arm.id) == true and T:Invoke("acao", 1, "fundo") == true and noLab(T:Invoke("pos", 1)), T:Invoke("pos", 1))
	task.wait(Config.SEGREDO.FUNDO_S + 0.5)
	rota("laboratório por dentro do guarda-roupa", ini, L.doc_lab.pos, true)
	rota("gaveta do laboratório", ini, L.bancada_lab.pos, true)
	T:Invoke("destrancar", "dentro")
	task.wait(0.5)
	T:Invoke("mover", 1, Vector3.new(0, 3, 44))
	for k, f in pairs(L) do if k:sub(1, 4) == "doc_" then rota(k, ini, f.pos, true) end end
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
	T:Invoke("monstroEm", Vector3.new(40, 14, -5), math.rad(90))
	check("vê no corredor e persegue", ate(6, function()
		if T:Invoke("monstro").estado == "CHASE" then return true end
		H.ctx.monstro.yaw, H.ctx.monstro.pausaAte = math.rad(90), H.ctx.agora() + 0.4 -- parado, de frente: a ronda é sorteada e 1 em 14 ele saía do corredor antes de ver
		return false
	end), T:Invoke("monstro").estado)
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

parte("comodos", function() -- restaurante, cozinha e lavanderia com o motor de verdade
	local D, M, S, Po, P = Planta.montar().dados, H.ctx.monstro, H.ctx.assombro, H.ctx.Portas, H.ctx.partida
	local passo, f1 = S.passo, H.ctx.falsos[1]
	S.passo = function() end -- o diretor não escolhe nada enquanto cada susto é pedido à mão
	T:Invoke("monstroOcultar")
	T:Invoke("mover", 2, Vector3.new(-45, 3, 25))
	for i = 1, 2 do T:Invoke("protegido", i, 400) end
	for _, c in ipairs({ "andar", "terreo", "subsolo" }) do H.ctx.Luzes.ligar(c, true) end
	local function peca(id) return H.hotel.itens[id].modelo end
	local function em(id, p, alvo) -- em pé ali, olhando para o ponto
		T:Invoke("mover", id, p + Vector3.new(0, 3, 0))
		H.ctx.Jogadores.olhar(H.ctx.falsos[id], (alvo - p - Vector3.new(0, 4.6, 0)).Unit)
		task.wait(0.15)
	end
	local function ouviu(som) -- chegou ao jogador 1 desde a última pergunta?
		local t = {}
		for _, ev in ipairs(T:Invoke("eventos", 1)) do t[ev.som or ev.tipo] = ev end
		return som and t[som] or t
	end
	R.malhasPorComodo = {}
	for _, s in ipairs({ "restaurante", "cozinha", "lavanderia" }) do
		local n = 0
		for _, p in ipairs(H.hotel.pasta.Salas[s]:GetDescendants()) do if p:IsA("MeshPart") then n += 1 end end
		R.malhasPorComodo[s] = n
	end
	check("os três cômodos estão mobiliados", R.malhasPorComodo.restaurante > 100 and R.malhasPorComodo.cozinha > 60 and R.malhasPorComodo.lavanderia > 40, HttpService:JSONEncode(R.malhasPorComodo))
	-- vaivém: tapa a visão encostada, cede para os dois lados, volta
	local e, folhas = Po.porId.cozinha_o, {}
	local function tapa() return not H.ctx.linha(Vector3.new(-60, 5, -15), Vector3.new(-60, 5, -25)) end
	em(1, Vector3.new(-60, 0, -12), Vector3.new(-60, 5, -30))
	local antes = tapa()
	for i, z in ipairs({ -18, -22 }) do
		em(1, Vector3.new(-60, 0, z), Vector3.new(-60, 5, -30))
		folhas[i] = e.modelo:GetAttribute("Folha")
		if i == 1 then folhas.livre = not tapa() end
		em(1, Vector3.new(-60, 0, i == 1 and -28 or -12), Vector3.new(-60, 5, -30))
	end
	-- as duas passagens vão no mesmo sentido do primeiro toque: do salão (lado 1) e da cozinha (lado -1)
	check("porta de vaivém: encosta, cede para os dois lados e volta", antes and folhas.livre and folhas[1] == 1 and folhas[2] == -1 and e.modelo:GetAttribute("Folha") == 0 and tapa(), tostring(folhas[1]) .. " " .. tostring(folhas[2]))
	check("vê-se a cozinha pelo passa-pratos, e só por ele", H.ctx.linha(Vector3.new(-50, 4.4, -14), Vector3.new(-50, 4.4, -28)) and not H.ctx.linha(Vector3.new(-44.5, 4.4, -14), Vector3.new(-44.5, 4.4, -28)))
	-- o que segura o corpo sem tapar a vista: guarda-corpo do mezanino, grade do elevador (o motor ignora CanQuery = false em parte sólida)
	local olho, grade = Vector3.new(-25, 18.6, 16), H.hotel.grades[next(H.hotel.grades)]
	local g1, g2 = grade.CFrame * Vector3.new(0, 0, -3), grade.CFrame * Vector3.new(0, 0, 3)
	check("vê-se por cima do guarda-corpo e pela grade do elevador, mas não se passa", H.ctx.linha(olho, Vector3.new(-25, 5, 30)) and not H.ctx.reto(olho, Vector3.new(-25, 5, 30)) and H.ctx.linha(g1, g2) and not H.ctx.reto(g1, g2))
	-- os lençóis: a caixa que tapa a visão tem o tamanho do pano de verdade
	local erroPano, quantos = 0, 0
	for _, id in ipairs({ "varal_1", "varal_2", "varal_3" }) do
		local v = H.hotel.itens[id]
		for i, c in ipairs(Planta.panos(v.dado.chave, v.dado.e)) do
			for _, p in ipairs(v.modelo:GetChildren()) do
				if p.Name:match("^Pano" .. i .. "__") then
					local l = v.modelo:GetPivot():PointToObjectSpace(p.Position)
					quantos += 1
					erroPano = math.max(erroPano, math.abs(l.X - c[1]), math.abs(l.Y - c[2]), math.abs(p.Size.X - c[3]), math.abs(p.Size.Y - c[4]))
				end
			end
		end
	end
	check("a caixa de cada lençol tem o tamanho dele", quantos == 9 and erroPano < 0.12, quantos .. " panos, erro " .. string.format("%.2f", erroPano))
	-- ele: atravessa a porta de vaivém e vai revistar a geladeira
	T:Invoke("monstroEm", Vector3.new(-60, 0, -8), 0)
	T:Invoke("monstroMarchar", Vector3.new(-57.6, 0, -36), 10, 12)
	local cedeu = false
	check("ele entra na cozinha pela porta de vaivém", ate(9, function()
		cedeu = cedeu or e.modelo:GetAttribute("Folha") ~= 0
		return (T:Invoke("monstro").pos - Vector3.new(-57.6, 0, -36)).Magnitude < 3
	end) and cedeu, tostring(T:Invoke("monstro").pos))
	local gela
	for _, x in ipairs(H.ctx.Esconderijos.lista) do if x.modelo == peca("geladeira_1") then gela = x end end
	T:Invoke("monstroEm", Vector3.new(-50, 0, 4), 0)
	M.ia.usos[gela.id] = 1 -- alguém já se escondeu nela: por isso ele abre
	T:Invoke("monstroRondar", gela.id)
	check("e revista a geladeira", ate(14, function() return T:Invoke("monstro").estado == "SEARCH" and (T:Invoke("monstro").pos - gela.entrada).Magnitude < 5 end), T:Invoke("monstro").estado .. " " .. tostring(T:Invoke("monstro").pos))
	-- aparição na cozinha, vista do salão
	T:Invoke("monstroEm", Vector3.new(64, -14, -20), 0)
	em(1, Vector3.new(-50, 0, 6), Vector3.new(-50, 5, 40))
	H.ctx.Jogadores.olhar(H.ctx.falsos[2], Vector3.new(0, 0, 1)) -- ninguém pode estar olhando para lá
	local pediu = T:Invoke("assombro", "cozinha", 1)
	check("ele aparece parado na cozinha", pediu == true and ate(12, function() return T:Invoke("monstro").estado == "FUNDO" end) and (T:Invoke("monstro").pos - Vector3.new(-50, 0, -41.8)).Magnitude < 2
		and H.ctx.linha(Vector3.new(-50, 4.6, 6), T:Invoke("monstro").pos + Vector3.new(0, 4.6, 0)), T:Invoke("monstro").estado .. " " .. tostring(T:Invoke("monstro").pos))
	T:Invoke("monstroOcultar")
	-- sustos do salão e da cozinha
	local cad = peca("cadeira_vira")
	local c0, caixa = cad:GetPivot(), H.hotel.caixas[H.hotel.itens.cadeira_vira.dado][1]
	local r0 = c0:ToObjectSpace(caixa.CFrame).Position
	em(1, Vector3.new(-50, 0, 4), c0.Position + Vector3.new(0, 4, 0))
	local vendo = T:Invoke("assombro", "cadeira", 1)
	em(1, Vector3.new(-50, 0, 4), Vector3.new(-70, 5, 4))
	local costas = T:Invoke("assombro", "cadeira", 1)
	local c1 = cad:GetPivot()
	check("a cadeira vira para a porta quando ninguém olha", vendo == false and costas == true and c1.LookVector:Dot((Po.porId.restaurante.centro - c1.Position).Unit) > 0.98 and (c1:ToObjectSpace(caixa.CFrame).Position - r0).Magnitude < 0.05,
		string.format("andou %.1f studs", (c1.Position - c0.Position).Magnitude))
	ouviu()
	em(1, Vector3.new(-40, 0, -28.5), Vector3.new(-50, 6, -35))
	local toque = peca("panelas"):GetAttribute("Toque") or 0
	check("panelas, monta-cargas e piano", T:Invoke("assombro", "panelas", 1) and T:Invoke("assombro", "monta_carga", 1) and T:Invoke("assombro", "piano", 1) and peca("panelas"):GetAttribute("Toque") == toque + 1
		and peca("monta_carga"):GetAttribute("Estado") == 1)
	local t = ouviu()
	check("os três sons chegam a quem está perto", t.panelas ~= nil and t.monta_carga ~= nil and t.piano_nota ~= nil)
	-- lavanderia: lavadora e a silhueta no lençol
	em(1, Vector3.new(-6, -14, -31), Vector3.new(-20, -10, -40))
	check("a lavadora liga sozinha", T:Invoke("assombro", "lavadora", 1) == true and ate(3, function() return peca("lavadora_1"):GetAttribute("Ligada") or peca("lavadora_3"):GetAttribute("Ligada") end) and ouviu("lavadora") ~= nil)
	local vulto, onde
	for _, l in ipairs({ { "varal_1", 1 }, { "varal_2", 1 }, { "varal_2", -1 }, { "varal_3", 1 }, { "varal_3", -1 } }) do
		local cf = peca(l[1]):GetPivot()
		local p = cf * Vector3.new(0, 0, 9 * l[2])
		if not vulto and Planta.livre(p.X, -14, p.Z, 1, 5) then
			em(1, Vector3.new(p.X, -14, p.Z), cf * Vector3.new(0, -5, 0))
			ouviu()
			if T:Invoke("assombro", "lencois", 1) == true then vulto, onde = ouviu("vulto"), l[1] end
		end
	end
	check("a silhueta vai para quem olha um lençol", vulto ~= nil and vulto.s == Config.DIRETOR.COMODOS.VULTO.S, tostring(onde) .. " pano " .. tostring(vulto and vulto.pano))
	check("o monta-cargas chega, abre e fecha", ate(9, function() return peca("monta_carga"):GetAttribute("Folha") == 1 end) and ate(12, function() return peca("monta_carga"):GetAttribute("Folha") == 0 end) and peca("monta_carga"):GetAttribute("Estado") == 0)
	-- o jantar de ninguém
	S.jantou, S.jantar, S.st.ultimoEvento, S.st.dur = false, nil, -math.huge, math.huge
	ouviu()
	em(1, Vector3.new(-24, 0, 10), Vector3.new(-40, 5, 10))
	S.passo = passo
	if not Po.porId.restaurante.aberta then T:Invoke("portaUsar", 1, "restaurante") end
	local tocou = ate(2, function() return ouviu("jantar_fantasma") ~= nil end)
	em(1, Vector3.new(-36, 0, 8), Vector3.new(-60, 5, 8))
	check("vozes no salão vazio, que calam a oito studs de uma mesa", tocou and ate(1, function() return ouviu("cala") ~= nil end))
	quieto("nenhum erro nos três cômodos")
end)

parte("segredos", function() -- laboratório, parede do mural e ventilação com o motor de verdade (ele lá dentro: teste_ia_no_roblox)
	local Dutos, Du = require(Shared.Dutos), Planta.montar().dutos
	local S, Po, J, Seg = H.ctx.assombro, H.ctx.Portas, H.ctx.Jogadores, H.ctx.roteiro.segredos
	local passo, V3 = S.passo, Vector3.new
	S.passo = function() end
	T:Invoke("monstroOcultar")
	for i = 1, 2 do T:Invoke("protegido", i, 400) end
	local function em(id, p, olhar)
		T:Invoke("mover", id, p + V3(0, 3, 0))
		J.olhar(H.ctx.falsos[id], olhar.Unit)
		task.wait(0.15)
	end
	local ouvidos = {}
	local function ouviu(som)
		for _, ev in ipairs(T:Invoke("eventos", 1)) do ouvidos[ev.som or ev.tipo] = ev end
		return ouvidos[som]
	end
	R.malhasPorComodo = R.malhasPorComodo or {}
	for _, s in ipairs({ "laboratorio", "duto_cozinha", "duto_lavanderia", "duto_seguranca" }) do
		local n = 0
		for _, p in ipairs(H.hotel.pasta.Salas[s]:GetDescendants()) do if p:IsA("MeshPart") then n += 1 end end
		R.malhasPorComodo[s] = n
	end
	check("laboratório mobiliado e dutos com chapa", R.malhasPorComodo.laboratorio > 60 and R.malhasPorComodo.duto_cozinha > 10, HttpService:JSONEncode(R.malhasPorComodo))

	-- lido o caderno, o tanque estoura às costas de quem leu (corre enquanto o resto é medido)
	local tanque = H.hotel.itens.tanque_lab.modelo
	local L = T:Invoke("lugares").fixos
	em(1, emPe(L.doc_lab.pos), V3(1, 0, 0))
	ouviu("")
	local leu = T:Invoke("usar", 1, "documento", "doc_lab")
	em(1, V3(52, -14, -58), V3(1, 0, 0))
	local leuEm = os.clock()

	-- parede do mural: de um quarto ao outro pelo corredor, ou direto
	local parede, q6, q7 = Po.porId.q106_107, V3(50, 14, 15), V3(62, 14, 15)
	local function anda(a, b)
		local t, n = T:Invoke("caminho", a, b) or {}, 0
		for i = 2, #t do n += (t[i] - t[i - 1]).Magnitude end
		return #t > 1 and n or math.huge
	end
	local antes, tapava = anda(q6, q7), not H.ctx.linha(q6 + V3(0, 4, 0), q7 + V3(0, 4, 0))
	em(2, q6, V3(1, 0, 0))
	Seg.mural(H.ctx.falsos[2], "q106") -- examina
	Seg.mural(H.ctx.falsos[2], "q106") -- empurra
	task.wait(Config.SEGREDO.PAINEL_S + 0.4)
	local agora = anda(q6, q7)
	check("a parede do mural corre e vira caminho entre o 106 e o 107", parede.aberta and tapava and H.ctx.linha(q6 + V3(0, 4, 0), q7 + V3(0, 4, 0)) and agora < 24 and antes > agora + 20, string.format("%.0f studs antes, %.0f depois", antes, agora))

	-- ventilação: um corpo da altura de um avatar vai da sala até o nó por cada ramo, com o grupo de quem se agachou; em pé, não entra
	for _, id in ipairs({ "duto_cozinha", "duto_lavanderia", "duto_seguranca", "duto_no" }) do Po.abrir(Po.porId[id], H.ctx.falsos[2]) end
	task.wait(1)
	local corpo, gente = Instance.new("Part"), {}
	corpo.Size, corpo.Anchored, corpo.CanCollide, corpo.CanQuery, corpo.Transparency = V3(2, 3.6, 2), true, false, false, 1
	corpo.Parent = workspace
	for _, f in ipairs(H.ctx.falsos) do table.insert(gente, f.Character) end
	table.insert(gente, H.ctx.monstro.modelo)
	table.insert(gente, corpo)
	local function segura(p, grupo) -- o que colide com esse corpo ali (geometria exata, com os grupos do motor)
		local o = OverlapParams.new()
		o.FilterType, o.FilterDescendantsInstances, o.CollisionGroup, o.RespectCanCollide = Enum.RaycastFilterType.Exclude, gente, grupo, true
		corpo.CFrame = CFrame.new(p)
		local t = workspace:GetPartsInPart(corpo, o)
		return t[1]
	end
	local presos, passaEmPe, medidos = {}, {}, 0
	for _, r in ipairs(Du.ramos) do
		for s = -1.5, r.L, 0.5 do
			local x, y, z, dx, dz = Dutos.ponto(r, s)
			local p = V3(x + dx * math.min(s, 0), y + 3.6, z + dz * math.min(s, 0))
			medidos += 1
			local a = segura(p, "Agachado")
			if a then table.insert(presos, string.format("%s %.1f %s", r.id, s, a.Name)) end
			if s >= 0.5 and not segura(p, "Default") then table.insert(passaEmPe, r.id .. " " .. s) end
		end
	end
	check("agachado, o corpo inteiro passa por todos os dutos", medidos > 280 and #presos == 0, medidos .. " lugares; " .. table.concat(presos, ", ", 1, math.min(6, #presos)))
	check("em pé, a boca e o teto seguram", #passaEmPe == 0, table.concat(passaEmPe, ", ", 1, math.min(6, #passaEmPe)))
	corpo:Destroy()
	-- a chapa desenhada acompanha o eixo inteiro. (Frestas: o raio do motor bate na caixa da malha, não nos triângulos; quem as procura é o Blender)
	local chapas, o, semChapa, medidas = {}, OverlapParams.new(), {}, 0
	for _, m in ipairs(H.hotel.pasta:GetDescendants()) do if m:IsA("MeshPart") and m.Name == "Fixo__metal_pintado__A9ACA2" then table.insert(chapas, m) m.CanQuery = true end end
	o.FilterType, o.FilterDescendantsInstances = Enum.RaycastFilterType.Include, chapas
	for _, r in ipairs(Du.ramos) do
		for s = 0, r.L, 0.5 do
			local x, y, z = Dutos.ponto(r, s)
			medidas += 1
			if #workspace:GetPartBoundsInBox(CFrame.new(x, y + 2.25, z), V3(0.2, 0.2, 0.2), o) == 0 then table.insert(semChapa, r.id .. " " .. s) end
		end
	end
	for _, m in ipairs(chapas) do m.CanQuery = false end
	check("a chapa dos dutos acompanha o eixo inteiro", medidas > 280 and #chapas >= 28 and #semChapa == 0, #chapas .. " chapas, " .. medidas .. " lugares; " .. table.concat(semChapa, ", ", 1, math.min(8, #semChapa)))
	-- um corpo R15 do Roblox: agachado na boca troca de grupo e, lá dentro, não levanta
	local f2, coz = H.ctx.falsos[2], Du.porId.duto_cozinha
	corpoR15(f2)
	H.ctx.partida.personagem(f2)
	local function lugar(s) local x, y, z, dx, dz = Dutos.ponto(coz, s) return V3(x + dx * math.min(s, 0), y, z + dz * math.min(s, 0)) end
	local function grupos()
		local t = {}
		for _, p in ipairs(f2.Character:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then t[p.CollisionGroup] = (t[p.CollisionGroup] or 0) + 1 end end
		return t
	end
	em(2, lugar(-2.2), V3(1, 0, 0))
	task.wait(0.3)
	local emPeNaBoca = grupos()
	T:Invoke("acao", 2, "agachar", true)
	task.wait(0.3)
	local agachado = grupos()
	em(2, lugar(20), V3(1, 0, 0))
	task.wait(0.3)
	T:Invoke("acao", 2, "agachar", false)
	task.wait(0.3)
	local dentro = J.dados[f2]
	check("o corpo R15 agachado passa a boca e lá dentro não se levanta", emPeNaBoca.Agachado == nil and agachado.Default == nil and (agachado.Agachado or 0) >= 3 and dentro.duto ~= nil and dentro.agachado == true and f2.Character:FindFirstChildOfClass("Humanoid").JumpHeight == 0,
		HttpService:JSONEncode({ emPeNaBoca, agachado }))
	em(2, lugar(-6), V3(1, 0, 0))
	task.wait(0.3)
	check("e fora dele se levanta sozinho", dentro.agachado == false and grupos().Agachado == nil, HttpService:JSONEncode(grupos()))

	-- o tanque
	local CT = Config.SEGREDO.TANQUE
	check("lido o caderno, o tanque estoura às costas de quem leu", leu == true and ate(CT.ESPERA + 4 - math.min(CT.ESPERA + 3, os.clock() - leuEm), function() return Seg.quebrou == true end) and tanque.Parent == nil and ouviu("vidro_estoura") ~= nil, tostring(leu) .. " " .. tostring(Seg.quebrou))
	local marcas = H.hotel.pasta:FindFirstChild("Pegadas", true)
	check("pegadas até a porta, que se abre sozinha", marcas ~= nil and #marcas:GetChildren() >= 4 and ate(CT.SILENCIO + CT.PASSOS_S + 2, function() return Po.porId.laboratorio.aberta end) and ouviu("passos_molhados") ~= nil, marcas and #marcas:GetChildren() or 0)
	S.passo = passo
	quieto("nenhum erro nos lugares secretos")
end)

parte("loja", function() -- os produtos de verdade; recibos de mentira gravados no DataStore de verdade; e o que cada item muda em quem está jogando
	local Ids, MS, L, S, C = require(Shared.Ids), game:GetService("MarketplaceService"), H.ctx.loja, H.ctx.partida, Config.LOJA
	local n, ruins = 0, {}
	for k, id in pairs(Ids.produtos) do
		n += 1
		local ok, i = pcall(function() return MS:GetProductInfoAsync(id, Enum.InfoType.Product) end)
		if not ok then table.insert(ruins, k .. ": " .. tostring(i)) elseif i.PriceInRobux ~= C.ITENS[k].preco or i.IsForSale ~= true then table.insert(ruins, k .. ": " .. tostring(i.PriceInRobux) .. " " .. tostring(i.IsForSale)) end
	end
	check("os produtos existem no Roblox, à venda e com o preço da tela", n >= 8 and #ruins == 0, #ruins == 0 and n or table.concat(ruins, ", "))
	T:Invoke("limpar")
	T:Invoke("recomecar")
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	local A, B = H.ctx.falsos[1], H.ctx.falsos[2]
	for _, f in ipairs({ A, B }) do
		corpoR15(f)
		S.personagem(f)
	end
	T:Invoke("monstroOcultar")
	check("partida da loja", ate(10, function() return T:Invoke("resumo").rodada.fase == "JOGANDO" end))
	local SIM, serie = Enum.ProductPurchaseDecision.PurchaseGranted, "smoke-" .. math.floor(os.clock() * 1000) .. "-"
	local function recibo(uid, chave, id) return L.recibo({ PlayerId = uid, ProductId = Ids.produtos[chave], PurchaseId = serie .. id, CurrencySpent = C.ITENS[chave].preco, PlaceIdWherePurchased = game.PlaceId }) end
	local function luz(f) return f.Character.Head.Feixe:FindFirstChildWhichIsA("SpotLight") end
	local antes = luz(A) and luz(A).Range
	check("lanterna especial: recibo gravado e luz mais longa na hora", recibo(1, "lanterna", "a") == SIM and L.tem(A, "lanterna") and antes == Config.LANTERNA.ALCANCE and luz(A).Range == C.LANTERNA.ALCANCE, tostring(antes) .. " -> " .. tostring(luz(A).Range))
	local d = dss and dss:GetAsync("j_1")
	check("está no DataStore de verdade", d ~= nil and d.itens ~= nil and d.itens.lanterna == true and #d.pagos == 1, d and #(d.pagos or {}))
	check("o mesmo recibo de novo não soma nem apaga", recibo(1, "lanterna", "a") == SIM and #dss:GetAsync("j_1").pagos == 1)
	check("o servidor é quem responde ao Roblox", L.aberta == true and pcall(function() MS.ProcessReceipt = L.recibo end))
	-- radar: só quem comprou, só com ele andando
	recibo(1, "radar", "b")
	local lidos = { 0, 0 }
	for i, f in ipairs({ A, B }) do
		local r = f.recebe
		f.recebe = function(ev)
			if type(ev) == "table" and ev.tipo == "radar" and ev.pos then lidos[i] += 1 end
			if r then return r(ev) end
		end
	end
	T:Invoke("monstroEm", Vector3.new(0, 0, 20), 0)
	T:Invoke("protegido", 1, 60)
	T:Invoke("protegido", 2, 60)
	task.wait(2)
	check("o radar fala só com quem o tem", lidos[1] >= 3 and lidos[2] == 0, lidos[1] .. " e " .. lidos[2])
	T:Invoke("monstroOcultar")
	-- cair, comprar e levantar; e o infinito
	T:Invoke("protegido", 2, -1)
	S.ferir(B, 999)
	check("caído compra um renascimento e levanta", S.estado(B) == "caido" and recibo(2, "renascer1", "c") == SIM and S.estado(B) == "vivo", S.estado(B))
	recibo(2, "renascer", "d")
	T:Invoke("protegido", 2, -1)
	S.ferir(B, 999)
	check("com o infinito levanta sozinho", S.estado(B) == "caido" and ate(Config.CAIDO.INFINITO_S + 2, function() return S.estado(B) == "vivo" end), S.estado(B))
	quieto("loja sem erro nem aviso do motor")
	-- uniformes: comprados, medidos e vestidos por cima de um corpo do Roblox de boné, cabelo e mochila; depois tirados
	local Regra, molde, ch = require(Shared.LojaRegra), require(Mods.Modelos).molde, A.Character
	local TRAJES = { "mensageiro", "governanta", "zelador", "gerente", "honra" }
	for nome, q in pairs({ Bone = { "Hat", "HatAttachment" }, Cabelo = { "Hair", "HairAttachment" }, Mochila = { "Back", "BodyBackAttachment" } }) do
		local a, h, at = Instance.new("Accessory"), Instance.new("Part"), Instance.new("Attachment")
		a.Name, a.AccessoryType, h.Name, h.Size, at.Name = nome, Enum.AccessoryType[q[1]], "Handle", Vector3.new(1, 0.6, 1), q[2]
		at.Parent, h.Parent = h, a
		ch:FindFirstChildOfClass("Humanoid"):AddAccessory(a)
	end
	local function usa()
		local t = {}
		for _, a in ipairs(ch:GetChildren()) do if a:IsA("Accessory") then table.insert(t, a.Name) end end
		table.sort(t)
		return table.concat(t, ",")
	end
	local function pede(pele) H.ctx.Dados.configurar(A, { pele = pele }) end
	local de = usa()
	pede("zelador")
	check("sem comprar, pedir não veste", not ch:FindFirstChild(Regra.PASTA) and L.pele(A) == "propria" and de == "Bone,Cabelo,Mochila", de)
	recibo(1, "skins", "e")
	recibo(1, "vip", "f")
	check("comprou: o uniforme pedido aparece na hora", ch:FindFirstChild(Regra.PASTA) ~= nil and ch[Regra.PASTA]:GetAttribute("Pele") == "zelador", L.pele(A))
	--- confere as cascas de um corpo vestido -> o que está errado, quantas
	local function costuras(c, pele)
		local maus, k, m, pasta = {}, 0, molde("uni_" .. pele), c:FindFirstChild(Regra.PASTA)
		if not pasta or pasta:GetAttribute("Pele") ~= pele then return { pele .. ": sem a roupa" }, 0 end
		for _, x in ipairs(pasta:GetChildren()) do
			local w, corpo = x:FindFirstChild("Costura"), c:FindFirstChild(x.Name)
			k += 1
			if not x:IsA("MeshPart") or #x.MeshId < 6 or not temMapa(x:FindFirstChildOfClass("SurfaceAppearance"), "ColorMapContent") then table.insert(maus, pele .. "/" .. x.Name .. " sem malha ou textura") end
			if not (w and corpo and w.Part0 == corpo and w.Part1 == x) then
				table.insert(maus, pele .. "/" .. x.Name .. " solta")
			else
				local erro, dentro = (x.Position - (corpo.CFrame * w.C0).Position).Magnitude, x.CFrame:PointToObjectSpace(corpo.Position)
				if erro > 0.02 then table.insert(maus, string.format("%s/%s a %.2f do lugar", pele, x.Name, erro)) end
				if math.abs(dentro.Y) > x.Size.Y / 2 and x.Name ~= "Head" then table.insert(maus, string.format("%s/%s fora do membro %.2f", pele, x.Name, dentro.Y)) end
				if corpo.Transparency ~= (x.Name == "Head" and 0 or 1) then table.insert(maus, pele .. "/" .. x.Name .. " com o corpo à mostra") end
			end
			if x.CanCollide or x.CanQuery or x.CanTouch or not x.Massless or x.Anchored then table.insert(maus, pele .. "/" .. x.Name .. " pesa ou esbarra") end
		end
		local quer = 0
		for _, x in ipairs(m:GetChildren()) do if x:IsA("MeshPart") then quer += 1 end end
		if k ~= quer then table.insert(maus, pele .. ": " .. k .. " de " .. quer .. " partes") end
		return maus, k
	end
	local maus, k = {}, 0
	for _, pele in ipairs(TRAJES) do
		pede(pele)
		local r, q = costuras(ch, pele)
		k += q
		table.move(r, 1, #r, #maus + 1, maus)
		local chapeu = false
		for _, x in ipairs(molde("uni_" .. pele):GetChildren()) do if x.Name:match("^(%a+)") == "Head" then chapeu = true end end
		if usa() ~= (chapeu and "Cabelo" or "Bone,Cabelo") then table.insert(maus, pele .. " de " .. usa()) end
	end
	check("os cinco trajes no corpo do Roblox, parte por parte", k >= 70 and #maus == 0, #maus == 0 and k .. " partes" or table.concat(maus, "; "):sub(1, 500))
	local f = ch:Clone()
	f.Parent = workspace
	pede("gerente")
	H.ctx.vestir(A, f)
	local r = costuras(f, "gerente")
	check("quem copia a pessoa copia a roupa", #r == 0, table.concat(r, "; "):sub(1, 300))
	f:Destroy()
	pede("propria")
	local volta = {}
	for _, x in ipairs(ch:GetChildren()) do if x:IsA("BasePart") and x.Name ~= "HumanoidRootPart" and x.Transparency > 0 then table.insert(volta, x.Name) end end
	check("a roupa da pessoa volta inteira", not ch:FindFirstChild(Regra.PASTA) and usa() == de and #volta == 0, usa() .. " " .. table.concat(volta, ","))
	quieto("uniformes sem erro nem aviso do motor")
	pcall(function() dss:RemoveAsync("j_1") dss:RemoveAsync("j_2") end)
end)

parte("capitulo", function()
	-- partida nova com os mesmos dois jogadores, monstro solto mas sem poder ferir (o azar não decide o smoke)
	T:Invoke("limpar")
	T:Invoke("recomecar")
	T:Invoke("falso", 1, Vector3.new(0, 3, 44))
	T:Invoke("falso", 2, Vector3.new(3, 3, 44))
	local alto = Instance.new("HumanoidDescription") -- corpos R15 do Roblox, de alturas diferentes: a etapa dos reflexos copia estes
	alto.HeightScale, alto.HeadColor = 1.05, Color3.fromRGB(120, 80, 60)
	for i, f in ipairs(H.ctx.falsos) do
		corpoR15(f, i == 1 and alto or nil)
		H.ctx.partida.personagem(f)
	end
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
	for i, f in ipairs(L.fusiveis) do
		local m = L.moveis[tostring(i)] -- fechado: abre a porta do móvel antes
		if m then ok = usar(i % 2 + 1, "movel", m, L.fixos[m].pos) == true and ok end
		ok = usar(i % 2 + 1, "fusivel", i, f) == true and ok
	end
	check("3 fusíveis, um em cada zona", ok and #L.fusiveis == 3, HttpService:JSONEncode(L.moveis))
	check("4 caixa", usar(1, "caixa", 1, L.fixos.caixa.pos) ~= nil and usar(2, "caixa", 1, L.fixos.caixa.pos) ~= nil and etapa() == "gravacoes", etapa())
	for i = 1, 3 do
		usar(1, "gravador", 1, L.fixos.gravador.pos)
		check("5 fita " .. i, ate(4, function() return H.ctx.roteiro.cap.fitas[i] == true end))
	end
	local c = T:Invoke("lugares").codigo
	usar(1, "teclado", 1, L.fixos.teclado.pos)
	check("6 código", T:Invoke("acao", 1, "codigo", { c[1], c[2], c[3] }) == true and etapa() == "imitacao", table.concat(c, ""))
	-- 6b. um a mais: quatro reflexos no saguão escuro; um não obedece
	local RC, f1, f2 = Config.IMITACAO.RODA, H.ctx.falsos[1], H.ctx.falsos[2]
	RC.CASTIGO, RC.VOLTA = { 6, 45 }, 3
	T:Invoke("mover", 1, Vector3.new(26, 3, 44))
	T:Invoke("mover", 2, Vector3.new(27, 3, 41))
	local x
	check("quatro reflexos de pé no escuro", ate(10, function()
		x = T:Invoke("reflexos")
		return x.fase == "roda" and #x.figuras == 4
	end) and H.ctx.Luzes.ligados.terreo == false and T:Invoke("monstro").oculto == true, x.fase .. " " .. #x.figuras)
	R.corpos = x.diag.corpos
	check("feitos com a aparência do Roblox", x.diag.corpos.descricao == 2, HttpService:JSONEncode(x.diag.corpos))
	local antes, tortos, falso, certo = {}, {}, nil, nil
	for i, f in ipairs(x.figuras) do
		antes[i] = f.modelo:GetPivot().Position
		if f.falso then falso = i else certo = i end
	end
	T:Invoke("acao", 1, "lanterna")
	T:Invoke("acao", 2, "lanterna")
	local quer = { H.ctx.Jogadores.info(f1).lanterna, H.ctx.Jogadores.info(f2).lanterna }
	task.wait(1.2)
	x = T:Invoke("reflexos")
	local obedece, partes, soFiguras, modelos = true, 0, RaycastParams.new(), {}
	for _, f in ipairs(x.figuras) do table.insert(modelos, f.modelo) end
	soFiguras.FilterType, soFiguras.FilterDescendantsInstances = Enum.RaycastFilterType.Include, modelos
	check("ninguém esbarra nas figuras", not game:GetService("PhysicsService"):CollisionGroupsAreCollidable("Figura", "Default") and not game:GetService("PhysicsService"):CollisionGroupsAreCollidable("Figura", "Figura"))
	for i, f in ipairs(x.figuras) do
		local m, raiz = f.modelo, f.modelo:FindFirstChild("HumanoidRootPart")
		local pe = sola(m)
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then partes += 1 if d.CanCollide or d.CanQuery or d.CollisionGroup ~= "Figura" then table.insert(tortos, i .. " " .. d.Name .. " colide") end end end
		if workspace:Raycast(raiz.Position + Vector3.new(0, 0.5, 3), Vector3.new(0, 0, -6), soFiguras) then table.insert(tortos, i .. " tapa a visão") end
		if math.abs(pe - f.pos.Y) > 0.25 then table.insert(tortos, string.format("%d pés a %.2f do piso", i, pe - f.pos.Y)) end
		if (Vector3.new(raiz.Position.X, 0, raiz.Position.Z) - Vector3.new(f.pos.X, 0, f.pos.Z)).Magnitude > 0.05 or (m:GetPivot().Position - antes[i]).Magnitude > 0.05 and not f.falso then table.insert(tortos, i .. " saiu do lugar") end
		if not f.falso and m:GetAttribute("Lanterna") ~= quer[f.dono] then obedece = false end
		if raiz:FindFirstChild("Prompt") == nil then table.insert(tortos, i .. " sem botão") end
	end
	check("de pé no piso, sem cair nem andar", #tortos == 0, #tortos == 0 and partes .. " partes" or table.concat(tortos, "; "))
	check("o reflexo acende e apaga com o dono", obedece)
	T:Invoke("mover", 1, x.figuras[certo].pos + Vector3.new(4, 3, 0))
	T:Invoke("protegido", 1, -1)
	ate(4, function() return T:Invoke("reflexoApontar", 1, certo) == true end)
	local m0 = T:Invoke("monstro")
	local longe = (m0.pos - T:Invoke("pos", 1)).Magnitude
	check("apontar um reflexo: ele surge e grita", T:Invoke("reflexos").fase == "castigo" and m0.estado == "CHASE" and m0.oculto == false and longe > RC.SURGE[1] - 1, string.format("%s a %.0f studs", m0.estado, longe))
	task.wait(RC.GRITO + 1)
	local m1 = T:Invoke("monstro")
	check("e corre atrás de quem errou", (m1.pos - m0.pos).Magnitude > 5, string.format("%.1f studs", (m1.pos - m0.pos).Magnitude))
	T:Invoke("protegido", 1, 400)
	check("a roda recomeça", ate(30, function()
		x = T:Invoke("reflexos")
		return x.fase == "roda" and x.diag.rodas == 2 and T:Invoke("monstro").oculto == true
	end), x.fase)
	for i, f in ipairs(x.figuras) do if f.falso then falso = i end end
	local alvo = x.figuras[falso]
	T:Invoke("mover", 2, alvo.pos + Vector3.new(0, 3, 4))
	check("apontar o falso", ate(5, function() return T:Invoke("reflexoApontar", 2, falso) == true end) and T:Invoke("reflexos").fase == "certo", T:Invoke("reflexos").fase)
	task.wait(0.3)
	local liso, cab = alvo.modelo:FindFirstChild("RostoLiso"), alvo.modelo:FindFirstChild("Head")
	check("o rosto liso cobre a cabeça", liso ~= nil and (liso.Position - cab.Position).Magnitude < 0.1, liso and (liso.Position - cab.Position).Magnitude)
	check("o elevador abre", ate(6, function() return etapa() == "elevador" end) and H.ctx.roteiro.cap.descobriu == true and H.ctx.Luzes.ligados.terreo == true, etapa())
	R.reflexos = T:Invoke("reflexos").diag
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
	quieto("nenhum erro nem aviso do motor")
	R.monstro, R.assombro = d.monstro, d.assombro
	table.sort(custos)
	local soma = 0
	for _, c in ipairs(custos) do soma += c end
	local function ms(s) return math.floor(s * 100000) / 100 end
	R.servidor = { quadros = #custos, ms = ms(soma / #custos), ms99 = ms(custos[math.ceil(#custos * 0.99)]), pior = ms(custos[#custos]) }
	check("o servidor gasta pouco por quadro", #custos > 1000 and R.servidor.ms99 < 12, HttpService:JSONEncode(R.servidor))
	local M = H.ctx.monstro
	local u = M.ultimaFalha
	check("toda rota que ele pediu existe", M.diag.falhas == 0 and M.diag.caminhos >= 6, M.diag.caminhos .. " rotas" .. (u and " falhou de " .. tostring(u.de) .. " para " .. tostring(u.para) or ""))
end)

return concluir(103)
