-- MonstroVisual: o corpo dele neste aparelho (Story: FACELESS-SISTEMAS). O servidor move só uma raiz invisível com atributos; aqui a malha
-- com ossos segue essa raiz com uma mola e recebe as poses de Shared/AnimMonstro. Enquanto a arte não chega (Moldes.Monstro) nada é
-- desenhado, mas os passos, a distância e o susto funcionam igual.
local MV = { pos = nil, olho = nil, dist = math.huge, modelo = nil }
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rig = require(Shared:WaitForChild("RigMonstro"))
local Anim = require(Shared:WaitForChild("AnimMonstro"))
local Art = require(Shared:WaitForChild("Articulacoes"))
local Fresta = require(Shared:WaitForChild("Fresta"))
local Planta = require(Shared:WaitForChild("Planta"))
local Colisao = require(Shared:WaitForChild("Colisao"))
local Encosto = require(Shared:WaitForChild("Encosto"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Mundo = require(script.Parent:WaitForChild("Mundo"))
local Som = require(script.Parent:WaitForChild("Som"))
local CorpoDele = require(script.Parent:WaitForChild("CorpoDele"))
local C = Config.CORPO_MONSTRO

local corpo, modelo, atual, alvo = nil, nil, nil, nil -- corpo = a malha vestida (CorpoDele)
local flor, rasgou = Anim.flor(), false -- as pétalas do rosto e se o som de rasgar já tocou
local pos, yaw, fase, passo, t = nil, 0, 0, 0, 0
local salto, portaEspia = nil, nil
local tique, proxTique, sobra, proxVestir, avistado = 0, 6, 0, 0, false
local inclina, desdeRastro = 0, 0 -- na ventilação: o corpo acompanha a rampa; quando se abaixou ou se levantou pela última vez
local encosto, mundo, fechos, proxFechos = Encosto.novo(), nil, {}, 0 -- o que é sólido em volta dele: a planta e as portas e grades por perto
local rng = Random.new()

--- veste a malha enviada, uma vez, quando ela tiver chegado inteira
local function vestir()
	if modelo or not Rig.existe or t < proxVestir then return end
	proxVestir = t + 0.5
	corpo = CorpoDele.vestir("CorpoLocal")
	if not corpo then return end
	modelo = corpo.modelo
	MV.modelo, MV.casa, MV.flor = modelo, corpo.casa, flor
end

local function raizDoServidor()
	local h = workspace:FindFirstChild("Hotel")
	local m = h and h:FindFirstChild("Monstro")
	return m, m and m.PrimaryPart
end
local function presa(m)
	local id = m:GetAttribute("Alvo")
	local p = id and id ~= 0 and Players:GetPlayerByUserId(id) or nil
	local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position
end

--- a caixa invisível da porta por onde ele espia (o vão continua fechado para o corpo; a cabeça se vê pela fresta)
local function colisaoDa(id)
	if portaEspia and portaEspia.Parent and portaEspia:GetAttribute("Porta") == id then return portaEspia end
	portaEspia = nil
	local h = workspace:FindFirstChild("Hotel")
	local pasta = h and h:FindFirstChild("Portas")
	for _, p in ipairs(pasta and pasta:GetChildren() or {}) do if p.Name == "PortaColisao" and p:GetAttribute("Porta") == id then portaEspia = p end end
	return portaEspia
end
--- ele está no meio do olhar, sem parede no caminho? espia = id da porta entreaberta
local function naMira(espia)
	local c = workspace.CurrentCamera.CFrame
	local d = MV.olho - c.Position
	if d.Magnitude < 1 or c.LookVector:Dot(d.Unit) < C.MIRA then return false end
	local fora = { Players.LocalPlayer.Character }
	local porta = espia and colisaoDa(espia)
	if porta then
		if not Fresta.ve(porta.CFrame * CFrame.new(0, -porta.Size.Y / 2, 0), c.Position, MV.olho, Config.MONSTRO.ESPIAR.FRENTE.ABRE, Art.DEFS.porta_quarto.Folha.max) then return false end
		table.insert(fora, porta)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Estado.semVazadas(fora)
	return workspace:Raycast(c.Position, d, params) == nil
end

local OUTRAS = { Movel = true, Parede = true, LimiteRua = true } -- já estão na planta
--- portas, grades e portão fechados perto dele neste momento -> caixas (Shared/Colisao)
local function fechadas(p)
	if t >= proxFechos then
		proxFechos, fechos = t + 0.25, {}
		local h = workspace:FindFirstChild("Hotel")
		local perto = OverlapParams.new()
		perto.FilterType = Enum.RaycastFilterType.Include
		perto.FilterDescendantsInstances = { h and h:FindFirstChild("Portas"), h and h:FindFirstChild("Colisoes") }
		for _, o in ipairs(workspace:GetPartBoundsInRadius(p + Vector3.new(0, 4, 0), 13, perto)) do
			if not OUTRAS[o.Name] and (o.Name:find("Colisao", 1, true) or o.Name:find("Grade_", 1, true)) then table.insert(fechos, { o = o, cf = o.CFrame, b = Colisao.daParte(o) }) end
		end
	end
	local l = {}
	for _, f in ipairs(fechos) do if f.o.Parent and f.o.CanCollide and (f.o.Position - f.cf.Position).Magnitude < 4 then table.insert(l, f.b) end end
	return l
end

--- cada quadro
function MV.passo(dt)
	local m, raiz = raizDoServidor()
	if not raiz then
		MV.dist, Camera.dist, Camera.estadoDele = math.huge, math.huge, nil
		if modelo and modelo.Parent then modelo.Parent = nil end -- a raiz saiu da memória do aparelho (longe): o corpo não fica parado onde estava
		return
	end
	t = t + dt
	vestir()
	local estado, acao = m:GetAttribute("Estado") or "OCULTO", m:GetAttribute("Acao") or ""
	local oculto = m:GetAttribute("Oculto") == true
	local cf = raiz.CFrame
	local _, y = cf:ToEulerAnglesYXZ()
	local novo = m:GetAttribute("Salto")
	if not pos or oculto or novo ~= salto or (cf.Position - pos).Magnitude > 24 then pos, yaw = cf.Position, y end -- mudou de lugar escondido: não desliza pelo hotel
	salto = novo
	local rastro, espiando = m:GetAttribute("Rastro") == true, acao == "espiar"
	local quatro = rastro or acao == "rastejar"
	if rastro ~= (MV.rastro == true) then MV.rastro, desdeRastro = rastro, t end
	local k = 1 - math.exp(-Config.MONSTRO.MOLA * dt)
	local antes = pos
	pos = pos:Lerp(cf.Position, k)
	-- o corpo dele é sólido: a mola corta quinas que o servidor contornou. De quatro na passagem, na ventilação e espiando ele está dentro da parede de propósito
	local vivas = nil
	if not oculto and not quatro and not espiando and m:GetAttribute("Dentro") ~= true then
		mundo = mundo or Encosto.mundo(Planta.montar())
		vivas = fechadas(pos)
		local x, z, coube = Colisao.fora(mundo.ix, pos.X, pos.Y, pos.Z, Config.MONSTRO.CORPO, vivas)
		if coube then pos = Vector3.new(x, pos.Y, z) end
	end
	local d = (y - yaw + math.pi) % (2 * math.pi) - math.pi
	yaw = yaw + d * k
	local andou = Vector3.new(pos.X - antes.X, 0, pos.Z - antes.Z).Magnitude
	local vel = dt > 0 and andou / dt or 0
	MV.vel = (MV.vel or 0) + (math.min(vel, 26) - (MV.vel or 0)) * math.min(1, dt * 8)
	local e = { estado = estado, acao = acao, vel = MV.vel, agachar = m:GetAttribute("Agachar") or 0, t = t, espelho = m:GetAttribute("Espelho") == true, rastro = rastro }
	local corre = Anim.corrida(e, C)
	fase = (fase + (rastro and math.pi * andou / C.RASTEJO.DUTO or Anim.avanco(andou, corre, C, quatro))) % (2 * math.pi)
	e.fase = fase
	MV.pos = pos
	local cam = workspace.CurrentCamera.CFrame.Position
	MV.dist = oculto and math.huge or (pos + Vector3.new(0, 6, 0) - cam).Magnitude
	Camera.dist, Camera.estadoDele = MV.dist, estado
	-- pé no chão: som do passo no lugar dele
	local n = math.floor(fase / math.pi)
	if n ~= passo then
		passo = n
		if not oculto and m:GetAttribute("Silencio") ~= true and MV.vel > 1.5 then
			Som.tocar(rastro and "passo_metal" or "passo_ele", { pos = pos + Vector3.new(0, 0.5, 0), vol = rastro and 0.7 or quatro and 0.34 or 0.65 + 0.35 * corre, vel = rastro and 0.62 or quatro and 1.5 or nil, sempre = true })
			if corre > 0.5 and MV.dist < 26 then Camera.tremer(0.012 * (1 - MV.dist / 26), 0.25) end
		end
	end
	inclina = inclina + (math.rad(m:GetAttribute("Inclina") or 0) - inclina) * k
	local corpoCF = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(inclina, 0, 0)
	local cab = Fresta.CABECA
	MV.olho = corpoCF * (espiando and Vector3.new(e.espelho and -cab.X or cab.X, cab.Y, cab.Z) or rastro and Vector3.new(0, C.RASTEJO.OLHO_DUTO, -3.6) or quatro and Vector3.new(0, C.RASTEJO.OLHO, -2.8) or Vector3.new(0, Config.MONSTRO.VISAO.ALTURA_OLHO + 1.1 - e.agachar * 1.6, -0.6))
	local a = Mundo.salaEm(pos + Vector3.new(0, 2, 0))
	local mostra = not oculto and m:GetAttribute("Dentro") ~= true and (a == nil or Mundo.ve(a))
	-- parado no fundo do corredor ou espiando por uma porta: um arrepio na primeira vez que entra no olhar
	if estado ~= "FUNDO" and estado ~= "ESPIAR" then
		avistado = false
	elseif mostra and not avistado and naMira(espiando and m:GetAttribute("Espia") or nil) then
		avistado = true
		Som.susto(false)
	end
	if not modelo then return end
	if (modelo.Parent ~= nil) ~= mostra then modelo.Parent = mostra and workspace.CurrentCamera or nil end
	if not mostra then return end
	-- longe, anima a meia velocidade
	sobra = sobra + dt
	if MV.dist > C.LONGE and sobra < 1 / 20 then return end
	local passoDt = sobra
	sobra = 0
	-- cabeça na presa
	local p = presa(m)
	if p then
		local l = corpoCF:PointToObjectSpace(p)
		e.cabeca = math.deg(math.atan2(-l.X, -l.Z))
	end
	-- pescoço que estala fora de hora
	tique = tique * math.exp(-passoDt * 3)
	if t > proxTique then
		proxTique = t + rng:NextNumber(C.TIQUE[1], C.TIQUE[2])
		if estado ~= "CHASE" then
			tique = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(18, 34)
			if MV.dist < 40 and m:GetAttribute("Silencio") ~= true then Som.tocar("ele_estalo", { pos = MV.olho, vol = 0.7 }) end
		end
	end
	e.tique = tique
	if not atual then atual, alvo = Anim.nova(Rig), Anim.nova(Rig) end
	Anim.alvo(alvo, Rig.poses, e, C)
	Anim.seguir(atual, alvo, (acao == "pegar" or acao == "grito" or (quatro and t - desdeRastro > 0.6) or estado == "CHASE") and C.SEGUE_RAPIDO or C.SEGUE, passoDt)
	-- o rosto: liso; na caçada rasga em pétalas
	local quer, quieto = Anim.abertura(e, C), flor.maior == 0
	if quer > 0.5 and not rasgou then
		Som.tocar("ele_abre", { pos = MV.olho, sempre = true })
		Som.tocar("ele_estalo", { pos = MV.olho, vol = 0.8 })
	end
	rasgou = quer > 0.5
	Anim.florir(flor, quer, passoDt, C)
	quieto = quieto and flor.maior == 0
	if not quieto then
		Anim.rosto(atual, Rig.poses.rosto_aberto, flor, t, C)
		if corpo.carne then corpo.carne.Transparency = flor.maior > 0 and 0 or 1 end
	end
	local solto = Anim.assentar(Rig, atual) -- pé de apoio sempre no chão; correndo sobra o salto da passada
	corpoCF = corpoCF * CFrame.new(0, -math.min(solto, C.VOO + 3 * (1 - corre)), 0)
	MV.cf, MV.pose = corpoCF, atual
	local troca = nil
	if vivas and MV.dist < C.ENCOSTO.LONGE then troca = Encosto.ajustar(encosto, Rig, atual, corpoCF, mundo.ix, Encosto.funil(mundo, corpoCF, C.ENCOSTO, vivas), C.ENCOSTO, math.min(1, flor.maior), passoDt) end
	MV.troca = troca
	-- onde a garganta está de verdade e para onde o rosto olha: a câmera do susto vai para lá
	if MV.emSusto() or acao == "pegar" then
		local boca, olhar = CorpoDele.boca(atual, troca)
		MV.boca, MV.olhar = corpoCF * boca, corpoCF:VectorToWorldSpace(olhar)
	else
		MV.boca, MV.olhar = nil, nil
	end
	CorpoDele.posar(corpo, corpoCF, atual, quieto, troca)
end

local sustoAte = 0
--- a câmera está presa ao rosto dele?
function MV.emSusto() return os.clock() < sustoAte end

--- luz do susto, junto da câmera: sobe sem clarão e se apaga sozinha, mesmo que outra cena tome a câmera antes do fim
local function acender(S)
	local p, l = Instance.new("Part"), Instance.new("PointLight")
	p.Name, p.Size, p.Transparency = "LuzDoSusto", Vector3.new(0.1, 0.1, 0.1), 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	l.Range, l.Brightness, l.Color, l.Shadows = S.LUZ.ALCANCE, 0, Color3.fromRGB(S.LUZ.COR[1], S.LUZ.COR[2], S.LUZ.COR[3]), false
	l.Parent = p
	p.Parent = workspace.CurrentCamera
	task.delay(S.S + 0.1, function() p:Destroy() end)
	return p, l
end

--- fui pego: a câmera é puxada para o rosto dele; com "reduzir sustos" fica só a tela escurecendo
function MV.susto()
	Som.tocar("ele_pega", { sempre = true })
	if Estado.config.reduzir or not MV.olho then return false end
	Som.susto(true)
	Camera.tranco()
	local S = C.SUSTO
	local de = workspace.CurrentCamera.CFrame
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local fora = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(fora, p.Character) end end
	params.FilterDescendantsInstances = fora
	sustoAte = os.clock() + S.S
	local lampada, luz = acender(S)
	Camera.cena(function(s)
		if s > S.S or not MV.olho then return nil end
		local d = de.Position - MV.olho
		d = Vector3.new(d.X, 0, d.Z)
		d = d.Magnitude > 0.2 and d.Unit or Vector3.new(0, 0, 1)
		local k = Anim.suave(s / 0.14)
		local perto = S.DIST - S.ENGOLE * Anim.suave(s / S.S)
		local treme = 0.05 * (1 - s / S.S)
		local alvo3, onde = MV.boca or MV.olho, MV.olho + d * perto - Vector3.new(0, 0.55, 0)
		if MV.boca then -- de frente para a flor, sem atravessar a parede atrás de quem foi pego
			local vai = MV.olhar * perto
			local bate = workspace:Raycast(MV.boca, vai, params)
			if bate then vai = MV.olhar * math.max(S.PERTO, bate.Distance - 0.35) end
			onde = MV.boca + vai
		end
		local alvoCF = CFrame.lookAt(onde, alvo3) * CFrame.Angles(math.sin(s * 91) * treme, math.sin(s * 77 + 1) * treme, math.sin(s * 63) * treme)
		lampada.CFrame = alvoCF * CFrame.new(0.7, -0.8, 0.2)
		luz.Brightness = S.LUZ.BRILHO * Anim.suave(s / 0.25) * (1 - Anim.suave((s - S.S + 0.2) / 0.2))
		return de:Lerp(alvoCF, k), S.FOV
	end)
	return true
end

return MV
