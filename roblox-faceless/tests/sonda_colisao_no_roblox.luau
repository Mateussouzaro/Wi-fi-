-- Sonda: o corpo dele entra em alguma coisa sólida? (Story: FACELESS-COLISAO). Rode com tools/testar_no_roblox.py ... --script tests/sonda_colisao_no_roblox.luau
-- No hotel montado pelo Roblox, com relógio de mentira: ele faz a ronda por todos os nós e caça uma pessoa em lugares sorteados (parada e fugindo). A
-- cada passo o motor diz se o tronco e os braços (posições das animações do jogo) estão dentro de uma parte com CanCollide; e, com o corpo desenhado como
-- no aparelho (mola, pose, Shared/Encosto), quanto de cada osso passa para dentro. Troque MODO para rodar em sessões paralelas: "ronda", "parada", "fugindo".
local MODO, SEGUNDOS = "tudo", 40
local Config = require(Shared.Config)
local Planta, Rig, Anim, IA = require(Shared.Planta), require(Shared.RigMonstro), require(Shared.AnimMonstro), require(Shared.MonstroIA)
local C, CM = Config.MONSTRO, Config.CORPO_MONSTRO
local TV, ctxM = 1000, nil
local Mon = require(Mods.Monstro)
local criar0 = Mon.criar
Mon.criar = function(ctx)
	ctx.agora, ctx.sincrono, ctxM = function() return TV end, true, ctx
	return criar0(ctx)
end
local H = require(Mods.Boot).iniciar({ teste = true, modo = "DEV" })
H.quadro, H.decimo = nil, nil
local M, Portas, PL = H.ctx.monstro, H.ctx.Portas, Planta.montar()
for _, t in ipairs({ "chave", "energia", "fusiveis" }) do Portas.destrancar(t) end
Portas.corpos = function() return { { pos = M.pos, quem = "monstro", quieto = false } } end
Portas.ocupado = function(pos, raio) return (M.pos - pos).Magnitude < raio + 1 end
Portas.aoMudar, Portas.aoEmpurrar = nil, nil
local alvo = nil
ctxM.alvos = function() return alvo and { alvo } or {} end
ctxM.ruidos = function() return {} end
ctxM.alvoValido = function() return alvo ~= nil end
ctxM.evento, ctxM.aoChecar = function() end, function() end
local pegou = false
ctxM.aoPegar = function() pegou = true end
H.ctx.filtrar()
task.wait(1.5)

local op, rp = OverlapParams.new(), RaycastParams.new()
op.RespectCanCollide, rp.RespectCanCollide = true, true
op.FilterType, rp.FilterType = Enum.RaycastFilterType.Exclude, Enum.RaycastFilterType.Exclude
op.FilterDescendantsInstances, rp.FilterDescendantsInstances = { M.modelo }, { M.modelo }

-- pontos dos braços em 12 fases do passo, no espaço do corpo: ombro, cotovelo, ponta dos dedos de cada lado
local BR = {}
for nome, e in pairs({ ronda = { estado = "PATROL", acao = "", vel = 7 }, caca = { estado = "CHASE", acao = "", vel = 15.6 }, vao = { estado = "CHASE", acao = "", vel = 15.6, agachar = 1 }, arranque = { estado = "CHASE", acao = "arranque", vel = 20 }, grito = { estado = "CHASE", acao = "grito", vel = 0 } }) do
	BR[nome] = {}
	for i = 0, 11 do
		e.fase, e.t = i / 12 * 2 * math.pi, i * 0.4
		local p = Anim.alvo(Anim.nova(Rig), Rig.poses, e, CM)
		local d = Vector3.new(0, -math.min(Anim.assentar(Rig, p), CM.VOO + 3 * (1 - Anim.corrida(e, CM))), 0)
		local w, t = Anim.posar(Rig, p), {}
		for _, l in ipairs({ "Left", "Right" }) do table.insert(t, { w[l .. "UpperArm"].Position + d, w[l .. "LowerArm"].Position + d, (w[l .. "Middle4"] * CFrame.new(0, 0.2, 0)).Position + d }) end
		BR[nome][i] = t
	end
end

local enfeites = {}
for _, o in ipairs(PL.itens) do
	if o.livre and o.pivo == "chao" and (o.A or 0) > 0.7 and not o.chave:find("duto") and not o.chave:find("escada") and not o.chave:find("corrimao") then
		local s = Planta.sala(o.x, o.y + 0.5, o.z)
		if s and math.abs(o.y - s.y) < 0.3 then table.insert(enfeites, o) end
	end
end

local res = {}
local function novo(m) res[m] = { passos = 0, studs = 0, tronco = 0, espinha = 0, miolo = 0, bracos = 0, dentro = 0, subiu = 0, enfeite = 0, quem = {}, ex = {}, quemBraco = {}, corridas = 0, pegou = 0, travou = 0 } return res[m] end
local ultimo, rng2 = os.clock(), Random.new(5)
local function respira()
	if os.clock() - ultimo > 0.04 then
		task.wait()
		ultimo = os.clock()
	end
end
-- o corpo como cada aparelho o desenha: mola na posição, pose que segue a animação, braços e cabeça que param no que é sólido
local Encosto, Colisao = Shared:FindFirstChild("Encosto") and require(Shared.Encosto), Shared:FindFirstChild("Colisao") and require(Shared.Colisao)
local LIGAS = { coluna = { "Spine1", "Neck1" }, cabeca = { "Neck1", "Head" }, bracoE = { "LeftUpperArm", "LeftLowerArm" }, bracoD = { "RightUpperArm", "RightLowerArm" }, antebracoE = { "LeftLowerArm", "LeftHand" },
	antebracoD = { "RightLowerArm", "RightHand" }, maoE = { "LeftHand", "LeftMiddle4" }, maoD = { "RightHand", "RightMiddle4" }, coxaE = { "LeftUpperLeg", "LeftLowerLeg" }, coxaD = { "RightUpperLeg", "RightLowerLeg" },
	canelaE = { "LeftLowerLeg", "LeftFoot" }, canelaD = { "RightLowerLeg", "RightFoot" }, peE = { "LeftFoot", "LeftToes" }, peD = { "RightFoot", "RightToes" } }
local LADO_DE = {}
for i, p in ipairs(Encosto and Encosto.PARTES or {}) do for n, l in pairs(LIGAS) do if l[1] == p.osso then LADO_DE[n] = i end end end
local comp = {}
for _, o in ipairs(Rig.ossos) do comp[o.nome] = o.l end
local mundo = Encosto and Encosto.mundo(PL)
local tela = { osso = {}, quadros = 0, algum = 0, algumAntes = 0, t = 0, n = 0, ex = {}, giro = 0 }
local cPos, cYaw, cFase, cVel, atual, meta, est = nil, 0, 0, 0, Anim.nova(Rig), Anim.nova(Rig), Encosto and Encosto.novo()
local function furou(a, b) -- quanto do trecho a-b fica atrás da primeira superfície
	local h = workspace:Raycast(a, b - a, rp)
	return h and h.Instance.Name ~= "RampaColisao" and (b - a).Magnitude - h.Distance or 0, h and h.Instance.Name
end
local function desenhar(dt)
	local novo = not cPos or (cPos - M.pos).Magnitude > 24
	if novo then cPos, cYaw = M.pos, M.yaw end
	local k = 1 - math.exp(-C.MOLA * dt)
	local antes = cPos
	cPos = cPos:Lerp(M.pos, k)
	local vivas = nil
	if Encosto then
		vivas = H.ctx.solidos.perto(cPos)
		local x, z, coube = Colisao.fora(mundo.ix, cPos.X, cPos.Y, cPos.Z, C.CORPO, vivas)
		if coube then cPos = Vector3.new(x, cPos.Y, z) end
	end
	cYaw += ((M.yaw - cYaw + math.pi) % (2 * math.pi) - math.pi) * k
	local andou = Vector3.new(cPos.X - antes.X, 0, cPos.Z - antes.Z).Magnitude
	cVel += (math.min(andou / dt, 26) - cVel) * math.min(1, dt * 8)
	local m = M.modelo
	local e = { estado = m:GetAttribute("Estado"), acao = m:GetAttribute("Acao") or "", vel = cVel, agachar = m:GetAttribute("Agachar") or 0, t = TV }
	local corre = Anim.corrida(e, CM)
	cFase = (cFase + Anim.avanco(andou, corre, CM, false)) % (2 * math.pi)
	e.fase = cFase
	Anim.seguir(atual, Anim.alvo(meta, Rig.poses, e, CM), (e.acao == "pegar" or e.acao == "grito" or e.estado == "CHASE") and CM.SEGUE_RAPIDO or CM.SEGUE, dt)
	local cf = CFrame.new(cPos) * CFrame.Angles(0, cYaw, 0) * CFrame.new(0, -math.min(Anim.assentar(Rig, atual), CM.VOO + 3 * (1 - corre)), 0)
	local aberto = Anim.abertura(e, CM)
	local troca = nil
	if Encosto then
		Encosto.funil(mundo, cf, CM.ENCOSTO, vivas)
		local t0 = os.clock()
		troca = Encosto.ajustar(est, Rig, atual, cf, mundo.ix, vivas, CM.ENCOSTO, aberto, dt)
		tela.t += os.clock() - t0
		tela.n += 1
		for i = 1, #Encosto.PARTES do tela.giro = math.max(tela.giro, est[i].Magnitude) end
	end
	if novo then return end
	tela.quadros += 1
	local w = Anim.posar(Rig, atual)
	local ruim, ruimAntes = nil, false
	for n, l in pairs(LIGAS) do
		local a, b = cf * w[l[1]].Position, cf * w[l[2]].Position
		if n:sub(1, 3) == "mao" or n:sub(1, 2) == "pe" or n == "cabeca" then b = cf * (w[l[2]] * Vector3.new(0, comp[l[2]], 0)) end
		local q = tela.osso[n]
		if not q then
			q = { antes = 0, depois = 0, soma = 0, pior = 0, quem = {} }
			tela.osso[n] = q
		end
		local f = furou(a, b)
		if f > 0.15 then q.antes += 1 ruimAntes = true end
		local quem
		if troca and LADO_DE[n] then
			a, b = Encosto.trecho(est, LADO_DE[n])
			f, quem = furou(a, b)
		else f, quem = furou(a, b) end
		if f > 0.15 then
			q.depois += 1
			q.soma += f
			q.pior = math.max(q.pior, f)
			q.quem[quem] = (q.quem[quem] or 0) + 1
			if n:sub(1, 4) ~= "coxa" and n:sub(1, 6) ~= "canela" and n:sub(1, 2) ~= "pe" then ruim = n end
		end
	end
	if ruimAntes then tela.algumAntes += 1 end
	if ruim then
		tela.algum += 1
		if #tela.ex < 10 and rng2:NextNumber() < 0.2 then table.insert(tela.ex, { o = ruim, p = tostring(cPos), yaw = math.floor(math.deg(cYaw)), e = e.estado .. "/" .. e.acao, ag = e.agachar }) end
	end
end

local fase = 0
local function medir(r, modo, andou)
	r.passos += 1
	r.studs += andou
	fase += math.pi * andou / (modo == "ronda" and CM.PASSO or CM.PASSO_CORRENDO)
	local cf = CFrame.new(M.pos) * CFrame.Angles(0, M.yaw, 0)
	local l = workspace:GetPartBoundsInBox(cf * CFrame.new(0, 3.9, 0), Vector3.new(2, 5.4, 1.2), op)
	for i = #l, 1, -1 do if l[i].Name == "RampaColisao" then table.remove(l, i) end end
	if #l > 0 then
		r.tronco += 1
		local n = l[1].Name
		local fundo = #workspace:GetPartBoundsInBox(cf * CFrame.new(0, 3.9, 0), Vector3.new(0.3, 5.4, 0.3), op) > 0
		if fundo then r.espinha += 1 end
		-- a caixa do tronco tem a quina 0,07 para fora do cilindro dele: roçar conta em "tronco", mas não aqui
		local miolo = workspace:GetPartBoundsInBox(cf * CFrame.new(0, 3.9, 0), Vector3.new(1.5, 5.4, 1.5), op)
		for _, p in ipairs(miolo) do
			if p.Name ~= "RampaColisao" and p.Name ~= "entulho" and p.Name ~= "cone" and p.Name ~= "cancela" and p.Name ~= "brinquedos" then r.miolo += 1 break end
		end
		r.quem[n] = (r.quem[n] or 0) + 1
		if #r.ex < 14 and (#r.ex == 0 or (Vector3.new(unpack(r.ex[#r.ex].p)) - M.pos).Magnitude > 6) then
			local s = Planta.sala(M.pos.X, M.pos.Y + 1, M.pos.Z)
			table.insert(r.ex, { p = { math.floor(M.pos.X * 10) / 10, math.floor(M.pos.Y * 10) / 10, math.floor(M.pos.Z * 10) / 10 }, sala = s and s.id, em = n, tam = tostring(l[1].Size), fundo = fundo })
		end
	end
	local ac = M.modelo:GetAttribute("Agachar") or 0
	local acao = M.modelo:GetAttribute("Acao")
	local t = BR[modo == "ronda" and "ronda" or acao == "grito" and "grito" or acao == "arranque" and "arranque" or ac > 0.5 and "vao" or "caca"][math.floor(fase / (2 * math.pi) * 12) % 12]
	local bateu = 0
	for _, b in ipairs(t) do
		local o, c, m = cf * b[1], cf * b[2], cf * b[3]
		local meio = Vector3.new(cf.X, o.Y, cf.Z)
		local h1 = workspace:Raycast(meio, c - meio, rp)
		local h2 = not h1 and workspace:Raycast(c, m - c, rp)
		if h1 or h2 then
			bateu += h1 and (c - meio).Magnitude - h1.Distance + (m - c).Magnitude or (m - c).Magnitude - h2.Distance
			local n = (h1 or h2).Instance.Name
			r.quemBraco[n] = (r.quemBraco[n] or 0) + 1
		end
	end
	if bateu > 0.15 then r.bracos += 1 r.dentro += bateu end
	local s = Planta.sala(M.pos.X, M.pos.Y + 1, M.pos.Z)
	if s and not s.id:find("escada") and not s.id:find("emerg") and not s.id:find("rampa") and M.pos.Y - s.y > 0.8 and M.pos.Y - s.y < 5 then r.subiu += 1 end
	for _, o in ipairs(enfeites) do
		if math.abs(o.y - M.pos.Y) < 1 and math.abs(o.x - M.pos.X) < 9 and math.abs(o.z - M.pos.Z) < 9 then
			local dx, dz = Planta.girar(M.pos.X - o.x, M.pos.Z - o.z, -(o.rot or 0))
			if math.abs(dx) < o.L / 2 + 0.5 and math.abs(dz) < o.F / 2 + 0.5 then
				r.enfeite += 1
				r.quem[o.chave] = (r.quem[o.chave] or 0) + 1
				break
			end
		end
	end
	respira()
end
local function passo(r, modo, dt, pensa)
	TV += dt
	Portas.passo(dt)
	if pensa then M.tique() end
	local a = M.pos
	M.passo(dt)
	medir(r, modo, Vector3.new(M.pos.X - a.X, 0, M.pos.Z - a.Z).Magnitude)
	desenhar(dt)
end

local rng = Random.new(11)
local function por(pos, olhar)
	M.reiniciar()
	M.dificuldade(Config.DIFICULDADES.insone)
	M.pos = pos
	local d = olhar - pos
	M.yaw = math.atan2(-d.X, -d.Z)
	M.acordar()
	cPos = nil
end

if MODO == "tudo" or MODO == "ronda" then parte("ronda", function()
	local r, nos = novo("ronda"), M.nos
	local t0 = os.clock()
	for i, n in ipairs(nos) do
		-- de cada nó aos dois mais perto e a um sorteado
		local l = table.clone(nos)
		table.sort(l, function(a, b) return (a.pos - n.pos).Magnitude < (b.pos - n.pos).Magnitude end)
		for _, d in ipairs({ l[2], l[4], l[rng:NextInteger(5, math.min(16, #l))] }) do
			if os.clock() - t0 > SEGUNDOS then break end
			alvo = nil
			por(n.pos, d.pos)
			M.marchar(d.pos, 7, 40)
			r.corridas += 1
			local ate, parado, ant = TV + 40, 0, M.pos
			while M.marcha and TV < ate do
				passo(r, "ronda", 1 / 15, true)
				if (M.pos - ant).Magnitude < 0.02 then parado += 1 else parado = 0 end
				if parado > 60 then r.travou += 1 break end
				ant = M.pos
			end
		end
	end
	r.segundos = os.clock() - t0
end) end

local function lugar(a, raio) -- um ponto livre do ambiente
	for _ = 1, 30 do
		local x, z = rng:NextNumber(a.x0 + 1.2, a.x1 - 1.2), rng:NextNumber(a.z0 + 1.2, a.z1 - 1.2)
		if Planta.sala(x, a.y + 1, z) == a and Planta.livre(x, a.y, z, raio, 5) and math.abs((H.ctx.chao(Vector3.new(x, a.y + 3, z)) or -99) - a.y) < 0.4 then return Vector3.new(x, a.y, z) end
	end
	return nil
end
local function gente(p) return { id = 1, pos = p + Vector3.new(0, 3, 0), olho = p + Vector3.new(0, 4.6, 0), olhar = Vector3.new(0, 0, 1), lanterna = true } end
local function cacar(r, de, p, s, mover)
	alvo, pegou = gente(p), false
	por(de, p)
	IA.perseguir(M.ia, 1, alvo.pos, TV, M.cfg, "sonda")
	M.ia.reacaoAte = TV
	M.proxArranque = TV + 1
	r.corridas += 1
	local ate, k = TV + s, 0
	while TV < ate and not pegou do
		if mover then
			local q = mover(TV - ate + s)
			if not q then break end
			alvo = gente(q)
		end
		passo(r, "caca", 1 / 30, k % 3 == 0)
		k += 1
	end
	if pegou then r.pegou += 1 end
	if alvo then
		r.fim = (r.fim or 0) + (Vector3.new(alvo.pos.X, M.pos.Y, alvo.pos.Z) - M.pos).Magnitude
		r.fins = (r.fins or 0) + 1
	end
end
local salas = {}
for _, a in ipairs(PL.ambientes) do if a.id ~= "exterior" and not a.id:find("elevador") and a.id ~= "rampa" and not a.id:find("duto") then table.insert(salas, a) end end

if MODO == "tudo" or MODO == "parada" then parte("caca parada", function() -- alguém parado num canto qualquer do mesmo cômodo
	local r, t0 = novo("caca_parada"), os.clock()
	for volta = 1, 12 do
		for _, a in ipairs(salas) do
			if os.clock() - t0 > SEGUNDOS then break end
			local de, p = lugar(a, 1.5), lugar(a, 0.9)
			if de and p and (de - p).Magnitude > 7 then cacar(r, de, p, 6) end
		end
	end
	r.segundos = os.clock() - t0
end) end

if MODO == "tudo" or MODO == "fugindo" then parte("caca fugindo", function() -- alguém correndo de um cômodo a outro com ele 9 studs atrás
	local r, t0 = novo("caca_fugindo"), os.clock()
	local PFS = game:GetService("PathfindingService")
	while os.clock() - t0 < SEGUNDOS do
		local a, b = salas[rng:NextInteger(1, #salas)], salas[rng:NextInteger(1, #salas)]
		local p, q = lugar(a, 1.2), lugar(b, 1.2)
		if p and q and a ~= b and (p - q).Magnitude < 90 and math.abs(p.Y - q.Y) < 1 then
			local cam = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4, Costs = { Porta = 1 } })
			cam:ComputeAsync(p + Vector3.new(0, 2.5, 0), q + Vector3.new(0, 2.5, 0))
			if cam.Status == Enum.PathStatus.Success then
				local w, som = {}, { 0 }
				for _, x in ipairs(cam:GetWaypoints()) do table.insert(w, x.Position) end
				for i = 2, #w do som[i] = som[i - 1] + (w[i] - w[i - 1]).Magnitude end
				local function em(s)
					for i = 2, #w do if som[i] >= s then return w[i - 1]:Lerp(w[i], (s - som[i - 1]) / math.max(1e-3, som[i] - som[i - 1])) end end
					return nil
				end
				for _, e in ipairs(Portas.lista) do if not e.aberta and not e.trancada and not e.vaivem and not e.tipo then -- quem foge abre as portas do caminho
					for i = 2, #w do if (w[i] - e.centro).Magnitude < 4 then Portas.abrir(e, "sonda") break end end
				end end
				if som[#w] > 24 then cacar(r, w[1], em(10), som[#w] / 15 + 4, function(t) return em(10 + 15.2 * t) end) end
			end
		end
	end
	r.segundos = os.clock() - t0
end) end

for m, r in pairs(res) do
	local function pc(n) return string.format("%.1f%%", 100 * n / math.max(1, r.passos)) end
	print(string.format("%-13s %d corridas, %d studs, %d passos | tronco dentro %s (miolo %s, espinha %s) | braços dentro %s, %.1f studs em média | subiu em móvel %s | enfeite %s | pegou %d travou %d | %.0f s", m, r.corridas, r.studs, r.passos, pc(r.tronco), pc(r.miolo), pc(r.espinha), pc(r.bracos),
		r.dentro / math.max(1, r.bracos), pc(r.subiu), pc(r.enfeite), r.pegou, r.travou, r.segundos or 0))
	if r.fins then print(string.format("   distância no fim: %.1f studs em média", r.fim / r.fins)) end
	print("   tronco: " .. HttpService:JSONEncode(r.quem) .. " braços: " .. HttpService:JSONEncode(r.quemBraco))
	for i = 1, math.min(8, #r.ex) do print("   " .. HttpService:JSONEncode(r.ex[i])) end
end
do
	local function pc(n) return string.format("%.1f%%", 100 * n / math.max(1, tela.quadros)) end
	print(string.format("desenhado: %d quadros | algo dentro na pose pura %s, com o encosto (tronco, cabeça, braços) %s | conta %.3f ms, maior giro %.0f graus", tela.quadros, pc(tela.algumAntes), pc(tela.algum), 1000 * tela.t / math.max(1, tela.n), math.deg(tela.giro)))
	for n, q in pairs(tela.osso) do print(string.format("   %-10s antes %s depois %s média %.2f pior %.2f %s", n, pc(q.antes), pc(q.depois), q.soma / math.max(1, q.depois), q.pior, HttpService:JSONEncode(q.quem))) end
	for _, x in ipairs(tela.ex) do print("   " .. HttpService:JSONEncode(x)) end
	res.desenhado = tela
	res.diag = M.diag
	res.diag.estados = nil
	print("diag " .. HttpService:JSONEncode(M.diag) .. (H.ctx.rotas and " rotas " .. HttpService:JSONEncode(H.ctx.rotas.diag) .. " pontos " .. H.ctx.rotas.n .. " pronta " .. tostring(H.ctx.rotas.pronta) or ""))
end
if H.ctx.rotas and MODO ~= "fugindo" then -- quanto custa medir o hotel inteiro, e uma rota
	local cpu, t0 = 0, os.clock()
	local r2 = require(Mods.Rotas).nova(PL, C)
	r2.montar(function()
		if os.clock() - t0 > 0.02 then
			cpu += os.clock() - t0
			task.wait()
			t0 = os.clock()
		end
	end)
	cpu += os.clock() - t0
	local n, soma, maior, sem = 0, 0, 0, 0
	for i, a in ipairs(M.nos) do
		local b = M.nos[(i * 7) % #M.nos + 1]
		if a ~= b then
			local x = os.clock()
			local p = r2.caminho(a.pos, b.pos, function() return true end)
			x = os.clock() - x
			n += 1 soma += x maior = math.max(maior, x)
			if not p then sem += 1 end
		end
	end
	res.rotas = { pontos = r2.n, montar_s = cpu, rotas = n, media_ms = 1000 * soma / n, maior_ms = 1000 * maior, sem = sem }
	print("rotas " .. HttpService:JSONEncode(res.rotas))
end
for _, h in ipairs(R.harness) do print("HARNESS " .. h) end
print("PROBE_JSON " .. HttpService:JSONEncode(res))
return 0
