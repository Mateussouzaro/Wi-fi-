-- AnimMonstro: que pose o corpo dele tem a cada instante, PURO (Story: FACELESS-SISTEMAS). Mistura as poses-chave da arte (RigMonstro) pelo
-- que o servidor publica (Estado, Acao, Vel, Agachar), dobra o joelho no meio do passo e vira a cabeça para a presa.
-- O rosto é à parte: liso, e na caçada rasga em cinco pétalas de carne (A.flor), cada uma com a sua mola.
-- pose = { [osso] = { rx, ry, rz (graus), tx, ty, tz } } no referencial local do osso; o CFrame é T(t) . Rz . Ry . Rx.
local A = {}
local Duto = require(script.Parent.PoseDuto) -- de rastro na ventilação: poses de tools/pose_duto.py, não da arte
local rad = math.rad

local function suave(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
A.suave = suave

--- pose vazia com todos os ossos do rig
function A.nova(rig)
	local p = {}
	for _, o in ipairs(rig.ossos) do p[o.nome] = { 0, 0, 0, 0, 0, 0 } end
	return p
end
local function zerar(p) for _, v in pairs(p) do for k = 1, 6 do v[k] = 0 end end end
local function somar(p, q, w)
	if w <= 0 or not q then return end
	for osso, v in pairs(q) do
		local a = p[osso]
		if a then for k = 1, 6 do a[k] = a[k] + (v[k] or 0) * w end end
	end
end
--- cobre só os ossos aceitos por filtro(nome) com outra pose, na medida w
local function cobrir(p, q, w, filtro)
	if w <= 0 or not q then return end
	for osso, a in pairs(p) do
		if not filtro or filtro(osso) then
			local v = q[osso]
			for k = 1, 6 do a[k] = a[k] * (1 - w) + (v and v[k] or 0) * w end
		end
	end
end
local function mais(p, osso, k, x) if p[osso] then p[osso][k] = p[osso][k] + x end end

local function rosto(n) return n:sub(1, 4) == "Face" end
A.ehRosto = rosto
local BRACO = { "Shoulder", "UpperArm", "LowerArm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky" }
local function braco(lado)
	return function(n)
		if n:sub(1, #lado) ~= lado then return false end
		for _, b in ipairs(BRACO) do if n:find(b, 1, true) then return true end end
		return false
	end
end
local direito, esquerdo = braco("Right"), braco("Left")
local function deCima(n) return not (n:find("Leg") or n:find("Foot") or n:find("Toes") or n == "HumanoidRootPart" or n == "LowerTorso") and not rosto(n) end

local espelhos = setmetatable({}, { __mode = "k" })
--- a mesma pose virada para o outro lado (esquerda e direita trocadas)
function A.espelhar(pose)
	local r = espelhos[pose]
	if r then return r end
	r = {}
	for osso, v in pairs(pose) do
		local n = osso:gsub("^Left", "#"):gsub("^Right", "Left"):gsub("^#", "Right")
		r[n] = { v[1] or 0, -(v[2] or 0), -(v[3] or 0), -(v[4] or 0), v[5] or 0, v[6] or 0 }
	end
	espelhos[pose] = r
	return r
end

--- quanto do corpo está correndo (0..1)
function A.corrida(e, C) return suave((e.vel - C.CORRE[1]) / (C.CORRE[2] - C.CORRE[1])) end
--- avanço da fase do passo (rad) para uma distância andada; uma volta = dois passos (quatro = rastejando)
function A.avanco(dist, corre, C, quatro) return math.pi * dist / (quatro and C.RASTEJO.PASSO or C.PASSO + (C.PASSO_CORRENDO - C.PASSO) * corre) end

--- peso da pose A ao longo do passo: quase um triângulo, para o pé apoiado recuar em velocidade constante (não patina); as pontas são suaves
function A.peso(fase)
	local x = (fase / math.pi) % 2
	local tri = x <= 1 and 1 - x or x - 1
	return 0.8 * tri + 0.2 * (0.5 + 0.5 * math.cos(fase))
end

-- de quatro: a pose da arte e o espelho dela se alternam a cada passo; a mão e o pé que avançam saem do chão e a cabeça continua torta para o mesmo lado
local function rastejar(p, pose, e, C)
	local w, R, s = A.peso(e.fase), C.RASTEJO, math.sin(e.fase) * suave(e.vel / 1.5)
	zerar(p)
	somar(p, pose, w)
	somar(p, A.espelhar(pose), 1 - w)
	for _, o in ipairs({ "Neck1", "Neck2", "Head" }) do if pose[o] and p[o] then for k = 1, 6 do p[o][k] = pose[o][k] or 0 end end end
	for lado, k in pairs({ Left = math.max(0, s), Right = math.max(0, -s) }) do
		mais(p, lado .. "LowerArm", 1, R.BRACO * k)
		mais(p, lado .. "LowerLeg", 1, R.PERNA * k)
	end
end

local DEDOS = { "Index", "Middle", "Ring", "Pinky" }
-- na ventilação ninguém fica de pé: rasteja achatado; ajoelhado na boca, um braço tateia lá dentro; quando pega, os dois braços e o rosto vão juntos
local function duto(p, e, C)
	if e.acao ~= "boca" and e.acao ~= "pegar" then return rastejar(p, Duto.duto, e, C) end
	zerar(p)
	somar(p, Duto.braco, 1)
	if e.acao == "pegar" then
		cobrir(p, A.espelhar(Duto.braco), 1, esquerdo)
		return
	end
	local T, a, b = C.RASTEJO.TATEIA, math.sin(e.t * 1.7), math.sin(e.t * 2.9 + 1)
	mais(p, "RightShoulder", 3, T.OMBRO * a)
	mais(p, "RightUpperArm", 3, T.BRACO * a)
	mais(p, "RightLowerArm", 1, T.COTOVELO * (0.5 + 0.5 * b))
	mais(p, "RightHand", 2, T.MAO * b)
	for i, d in ipairs(DEDOS) do for k = 1, 3 do mais(p, "Right" .. d .. k, 1, T.DEDO * (0.5 + 0.5 * math.sin(e.t * 5 - i * 0.7))) end end
end

--- monta em `saida` a pose-alvo. e = { estado, acao, vel, agachar, fase, t, cabeca (graus, + = esquerda), tique (graus), espelho (espia para a esquerda),
--- rastro (está na ventilação ou ajoelhado numa boca dela) }
function A.alvo(saida, poses, e, C)
	zerar(saida)
	local anda = suave(e.vel / 3.5)
	local corre = A.corrida(e, C)
	local w = A.peso(e.fase)
	somar(saida, poses.parado, 1 - anda)
	somar(saida, poses.andar_a, anda * (1 - corre) * w)
	somar(saida, poses.andar_b, anda * (1 - corre) * (1 - w))
	somar(saida, poses.correr_a, anda * corre * w)
	somar(saida, poses.correr_b, anda * corre * (1 - w))
	-- a perna que vem para a frente dobra: sem isto o pé arrastaria no meio do passo
	local s, j = math.sin(e.fase), (C.JOELHO + (C.JOELHO_CORRENDO - C.JOELHO) * corre) * anda
	for lado, k in pairs({ Left = math.max(0, s), Right = math.max(0, -s) }) do
		mais(saida, lado .. "LowerLeg", 1, j * k)
		mais(saida, lado .. "UpperLeg", 1, j * 0.55 * k)
	end
	mais(saida, "HumanoidRootPart", 5, C.SOBE * anda * math.abs(s) * (1 + corre))
	-- ações por cima
	local a = e.acao
	if a == "pegar" then cobrir(saida, poses.atacar_b, 1) elseif a == "grito" then cobrir(saida, poses.atacar_a, 0.9) elseif a == "arranque" then cobrir(saida, poses.atacar_a, 0.45, deCima)
	elseif a == "procurar" then cobrir(saida, poses.espiar, 0.85) elseif a == "porta" then cobrir(saida, poses.atacar_a, 0.5, direito)
	elseif a == "olhar" then cobrir(saida, poses.espiar, 0.35, deCima) elseif a == "encarar" then cobrir(saida, poses.parado, 0.8, deCima)
	elseif a == "espiar" and poses.espiar then cobrir(saida, e.espelho and A.espelhar(poses.espiar) or poses.espiar, 1)
	elseif a == "rastejar" and poses.rastejar then rastejar(saida, poses.rastejar, e, C) end
	if e.rastro then duto(saida, e, C) end
	-- dobra-se para caber no vão da porta
	local g, G = e.agachar or 0, C.AGACHAR
	if g > 0 then
		for _, o in ipairs({ "Spine1", "Spine2", "UpperTorso" }) do mais(saida, o, 1, G.TRONCO * g) end
		for _, o in ipairs({ "Neck1", "Neck2", "Head" }) do mais(saida, o, 1, G.PESCOCO * g) end
		for _, l in ipairs({ "Left", "Right" }) do
			mais(saida, l .. "UpperLeg", 1, G.JOELHO * g)
			mais(saida, l .. "LowerLeg", 1, G.JOELHO * 1.7 * g)
			mais(saida, l .. "Foot", 1, G.JOELHO * 0.7 * g)
		end
	end
	-- respiração curta e errada; cabeça na presa; tique do pescoço
	local r = math.sin(e.t * 1.9) * (1 - 0.6 * anda)
	mais(saida, "UpperTorso", 1, r * 2)
	mais(saida, "RightShoulder", 3, r * 1.6)
	mais(saida, "LeftShoulder", 3, r * 1.6)
	local c = math.clamp(e.cabeca or 0, -C.OLHAR_MAX, C.OLHAR_MAX)
	for _, o in ipairs({ "Neck1", "Neck2", "Head" }) do mais(saida, o, 2, c / 3) end
	mais(saida, "Head", 3, e.tique or 0)
	mais(saida, "Neck2", 3, (e.tique or 0) * 0.5)
	return saida
end

local PETALAS = { "LD", "RD", "G", "L", "R", "U" } -- na ordem em que rasgam; G = garganta e topo do crânio
--- o rosto fechado: { [pétala] = { abertura 0..1, velocidade } }
function A.flor()
	local f = { alvo = 0, antes = 0, desde = 1e9, maior = 0 }
	for _, p in ipairs(PETALAS) do f[p] = { 0, 0 } end
	return f
end
--- quanto o rosto quer estar aberto (0 liso, 1 flor inteira): só na caçada, no grito e no bote; quando procura alguém, uma fenda que pulsa e some
function A.abertura(e, C)
	if e.acao == "pegar" or e.acao == "grito" then return 1 end
	if e.estado == "CHASE" then return C.FLOR.CACA end
	if e.acao == "procurar" then return C.FLOR.FENDA * math.max(0, math.sin(e.t * 1.3)) ^ 6 end
	return 0
end
--- anda dt segundos com as pétalas: rasgam uma depois da outra, passam um pouco do ponto e assentam; fecham mais devagar, sem balançar
function A.florir(f, alvo, dt, C)
	local F = C.FLOR
	if math.abs(alvo - f.alvo) > 0.3 then f.antes, f.desde = f.alvo, 0 end
	f.alvo, f.desde, f.maior = alvo, f.desde + dt, 0
	local n = math.clamp(math.ceil(dt * 60), 1, 30)
	local h, mola, freio = dt / n, alvo > 0.3 and F.MOLA or F.MOLA_FECHA, alvo > 0.3 and F.FREIO or F.FREIO_FECHA
	for _, p in ipairs(PETALAS) do
		local s, quer = f[p], f.desde >= F.ATRASO[p] and alvo or f.antes
		for _ = 1, n do
			s[2] = s[2] + ((quer - s[1]) * mola - s[2] * freio) * h
			s[1] = s[1] + s[2] * h
		end
		if s[1] < 0 or (quer == 0 and s[1] < 0.004) then s[1], s[2] = 0, 0 end -- nunca entra para dentro do crânio; fechado é fechado
		f.maior = math.max(f.maior, s[1])
	end
	return f
end
--- põe a abertura nos ossos do rosto; aberta = pose rosto_aberto. Abertas, as pétalas tremem e ondulam como se respirassem
function A.rosto(pose, aberta, f, t, C)
	local F = C.FLOR
	for i, p in ipairs(PETALAS) do
		local x = f[p][1]
		f[p].x = x + F.TREMOR * x * x * math.sin(t * (17 + 2.6 * i) + i * 2.1)
		f[p].onda = F.ONDA * x * math.sin(t * 2.4 + i * 1.7)
	end
	for osso, v in pairs(aberta) do
		if rosto(osso) and pose[osso] then
			local a, q = pose[osso], f[osso:sub(5, -2)] or f.G
			for k = 1, 6 do a[k] = (v[k] or 0) * q.x end
			local fim = osso:sub(-1)
			if fim == "3" or fim == "4" then a[1] = a[1] + q.onda end
		end
	end
end

--- leva a pose atual até a alvo; vel = 1/s
function A.seguir(atual, alvo, vel, dt)
	local k = 1 - math.exp(-vel * dt)
	for osso, a in pairs(atual) do
		local b = not rosto(osso) and alvo[osso] -- o rosto tem molas próprias (A.florir)
		if b then for i = 1, 6 do a[i] = a[i] + (b[i] - a[i]) * k end end
	end
end

--- valores de um osso -> CFrame
function A.cf(v) return CFrame.new(v[4], v[5], v[6]) * CFrame.Angles(0, 0, rad(v[3])) * CFrame.Angles(0, rad(v[2]), 0) * CFrame.Angles(rad(v[1]), 0, 0) end

--- CFrame de repouso de cada osso no espaço do modelo esperado (pés na origem, frente -Z)
function A.repouso(rig)
	local w = {}
	for _, o in ipairs(rig.ossos) do w[o.nome] = o.pai and w[o.pai] * o.cf or o.cf end
	return w
end
--- como os eixos dos ossos enviados diferem dos esperados. reais = { [nome] = CFrame em relação ao modelo }
--- -> { giro (CFrame que leva o esperado ao real: 0 ou 180 graus), desvio (Vector3), K = { [nome] = CFrame }, erro (studs) }
function A.casar(rig, reais)
	local w = A.repouso(rig)
	local melhor
	for _, graus in ipairs({ 0, 180 }) do
		local G = CFrame.Angles(0, rad(graus), 0)
		local soma, n = Vector3.new(), 0
		for nome, a in pairs(reais) do
			if w[nome] then
				soma = soma + (a.Position - G * w[nome].Position)
				n = n + 1
			end
		end
		if n > 0 then
			local desvio, erro = soma / n, 0
			for nome, a in pairs(reais) do if w[nome] then erro = math.max(erro, (a.Position - G * w[nome].Position - desvio).Magnitude) end end
			if not melhor or erro < melhor.erro then melhor = { giro = G, desvio = desvio, erro = erro, K = {} } end
		end
	end
	if not melhor then return nil end
	for nome, a in pairs(reais) do if w[nome] then melhor.K[nome] = (melhor.giro * w[nome].Rotation):Inverse() * a.Rotation end end
	return melhor
end
--- Bone.Transform do osso real para a pose esperada T
function A.transform(K, T) return K:Inverse() * T * K end

local APOIO = { LeftFoot = true, RightFoot = true, LeftToes = true, RightToes = true }
local CADEIA = { HumanoidRootPart = true, LowerTorso = true, LeftUpperLeg = true, LeftLowerLeg = true, RightUpperLeg = true, RightLowerLeg = true }
for k in pairs(APOIO) do CADEIA[k] = true end
local solas = setmetatable({}, { __mode = "k" }) -- rig -> altura de repouso de cada ponto da sola
local function pontos(rig, pose, fn)
	local w = {}
	for _, o in ipairs(rig.ossos) do
		if CADEIA[o.nome] then
			local loc = pose and o.cf * A.cf(pose[o.nome]) or o.cf
			w[o.nome] = o.pai and w[o.pai] * loc or loc
			if APOIO[o.nome] then
				fn(o.nome, w[o.nome].Position.Y)
				if o.nome:sub(-4) == "Toes" then fn(o.nome .. "Ponta", (w[o.nome] * Vector3.new(0, o.l or 0, 0)).Y) end
			end
		end
	end
end
--- quanto o ponto mais baixo dos pés está acima (+) ou abaixo (-) do chão nesta pose, em studs: quem desenha o corpo desconta
function A.assentar(rig, pose)
	local r = solas[rig]
	if not r then
		r = {}
		pontos(rig, nil, function(n, y) r[n] = y end)
		solas[rig] = r
	end
	local menor = math.huge
	pontos(rig, pose, function(n, y) menor = math.min(menor, y - r[n]) end)
	return menor
end

--- onde fica um osso posado, no espaço do modelo esperado (sem a malha: testes, câmera do susto); troca = { [osso] = CFrame } de Shared/Encosto
function A.posar(rig, pose, troca)
	local w = {}
	for _, o in ipairs(rig.ossos) do
		local loc = o.cf * (troca and troca[o.nome] or A.cf(pose[o.nome]))
		w[o.nome] = o.pai and w[o.pai] * loc or loc
	end
	return w
end

return A
