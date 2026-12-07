-- "Seu Personagem": catálogo (Shared/Aparencia), vestir um boneco R15 e R6 (Shared/Vestir: pele, rosto, roupas,
-- sapatos soldados no pé, cabelo da foto), o save (PlayerData), a regra "Look" (ShopService) e o servidor
-- vestindo o personagem na ordem certa (Modules/Personagem).
-- node tests/run_t.js tests/test_personagem.lua   (depois de: python3 tests/luau2lua.py src tests/_lua)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local InsertService = game:GetService("InsertService")
local shared_ = Instance.new("Folder")
shared_.Name = "Shared"
shared_.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "Aparencia", "Vestir", "LojaRobux", "IdsRobux" }) do
	MODULE(shared_, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "PlayerData", "ShopService", "Personagem" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end

local fails, checks = 0, 0
local function check(cond, msg)
	checks = checks + 1
	if not cond then
		fails = fails + 1
		print("FAIL", msg)
	end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 0.02) end

local Aparencia = require(shared_.Aparencia)
local Vestir = require(shared_.Vestir)
local Imagens = require(shared_.ImagensLivro)
local PlayerData = require(mods.PlayerData)
local ShopService = require(mods.ShopService)
local Personagem = require(mods.Personagem)

-- ---------------------------------------------------------------- bonecos de teste
local FACE_PADRAO = "rbxasset://textures/face.png"
local function parte(modelo, nome, tam, pos)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = CFrame.new(pos)
	p.Parent = modelo
	return p
end
-- Um R15 clássico de pé (pés em y = 0), virado para -Z, com o rosto padrão e o attachment do cabelo.
local function bonecoR15(base)
	base = base or CFrame.new()
	local m = Instance.new("Model")
	m.Name = "R15"
	local function p(nome, sx, sy, sz, x, y, z) return parte(m, nome, Vector3.new(sx, sy, sz), Vector3.new(x, y, z)) end
	local raiz = p("HumanoidRootPart", 2, 2, 1, 0, 3.2, 0)
	raiz.Transparency = 1
	m.PrimaryPart = raiz
	p("LeftFoot", 1, 0.3, 1, -0.5, 0.15, 0)
	p("RightFoot", 1, 0.3, 1, 0.5, 0.15, 0)
	p("LeftLowerLeg", 1, 1.1, 1, -0.5, 0.85, 0)
	p("RightLowerLeg", 1, 1.1, 1, 0.5, 0.85, 0)
	p("LeftUpperLeg", 1, 1.0, 1, -0.5, 1.9, 0)
	p("RightUpperLeg", 1, 1.0, 1, 0.5, 1.9, 0)
	p("LowerTorso", 2, 0.4, 1, 0, 2.6, 0)
	p("UpperTorso", 2, 1.6, 1, 0, 3.6, 0)
	for _, lado in ipairs({ { "Left", -1.5 }, { "Right", 1.5 } }) do
		p(lado[1] .. "UpperArm", 1, 1.0, 1, lado[2], 3.9, 0)
		p(lado[1] .. "LowerArm", 1, 0.9, 1, lado[2], 2.95, 0)
		p(lado[1] .. "Hand", 1, 0.3, 1, lado[2], 2.35, 0)
	end
	local cabeca = p("Head", 1.2, 1.2, 1.2, 0, 5.0, 0)
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Face = Enum.NormalId.Front
	face.Texture = FACE_PADRAO
	face.Parent = cabeca
	local cab = Instance.new("Attachment")
	cab.Name = "HairAttachment"
	cab.CFrame = CFrame.new(0, 0.6, 0)
	cab.WorldCFrame = cabeca.CFrame * cab.CFrame
	cab.Parent = cabeca
	local hum = Instance.new("Humanoid")
	hum.Parent = m
	-- a roupa do avatar do Roblox (Vestir tira)
	local s = Instance.new("Shirt")
	s.ShirtTemplate = "rbxassetid://1"
	s.Parent = m
	local g = Instance.new("ShirtGraphic")
	g.Parent = m
	if base ~= CFrame.new() then
		m:PivotTo(base * m:GetPivot())
		cab.WorldCFrame = cabeca.CFrame * cab.CFrame
	end
	return m
end
local function bonecoR6()
	local m = Instance.new("Model")
	m.Name = "R6"
	local function p(nome, sx, sy, sz, x, y, z) return parte(m, nome, Vector3.new(sx, sy, sz), Vector3.new(x, y, z)) end
	p("Left Leg", 1, 2, 1, -0.5, 1, 0)
	p("Right Leg", 1, 2, 1, 0.5, 1, 0)
	p("Torso", 2, 2, 1, 0, 3, 0)
	p("Left Arm", 1, 2, 1, -1.5, 3, 0)
	p("Right Arm", 1, 2, 1, 1.5, 3, 0)
	local cabeca = p("Head", 2, 1, 1, 0, 4.5, 0)
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = FACE_PADRAO
	face.Parent = cabeca
	local bc = Instance.new("BodyColors")
	bc.Parent = m
	Instance.new("Humanoid").Parent = m
	return m
end
local function partesDe(x)
	local t = {}
	for _, d in ipairs(x:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(t, d) end
	end
	return t
end
local function filhosDaClasse(m, classe)
	local n = 0
	for _, c in ipairs(m:GetChildren()) do
		if c.ClassName == classe then n = n + 1 end
	end
	return n
end
local function visual(trocas)
	local v = table.clone(Aparencia.PADRAO)
	for k, x in pairs(trocas or {}) do v[k] = x end
	return v
end

-- ===== catálogo =====
do
	local esperadas = { "pele", "rosto", "cabelo", "camisa", "calca", "sapato" }
	check(#Aparencia.categorias == #esperadas, "6 categorias")
	for i, id in ipairs(esperadas) do
		check(Aparencia.categorias[i].id == id, "categoria " .. i .. " é " .. id)
	end
	local icones = {}
	for _, cat in ipairs(Aparencia.categorias) do
		local ids = {}
		check(#cat.opcoes >= 6 and cat.nome ~= "", "categoria completa: " .. cat.id)
		check(Aparencia.opcoes[cat.id][Aparencia.PADRAO[cat.id]] ~= nil, "o padrão existe em " .. cat.id)
		for _, o in ipairs(cat.opcoes) do
			check(not ids[o.id] and type(o.id) == "string" and o.id:match("^[a-z_]+$"), "id simples e único: " .. cat.id .. ":" .. tostring(o.id))
			ids[o.id] = true
			check(type(o.nome) == "string" and #o.nome > 0 and #o.nome <= 26, "nome curto: " .. cat.id .. ":" .. o.id)
			if cat.id == "pele" then check(o.cor ~= nil, "pele com cor: " .. o.id) end
			if cat.id == "rosto" or cat.id == "camisa" or cat.id == "calca" then
				check(type(o.imagem) == "string" and o.imagem:match("^rbxassetid://%d+$"), "imagem enviada: " .. cat.id .. ":" .. o.id .. " = " .. tostring(o.imagem))
			end
			if cat.id == "cabelo" then
				check((o.id == "nenhum") == (o.asset == nil), "só 'Careca' sem acessório: " .. o.id)
			end
			if o.icone then
				check(not icones[o.icone] and o.icone >= 0 and o.icone < 64, "ícone único no atlas: " .. cat.id .. ":" .. o.id)
				icones[o.icone] = true
			end
			if cat.id == "sapato" then
				check(o.cabedal and o.sola and o.detalhe and (o.estilo == "tenis" or o.estilo == "bota" or o.estilo == "chinelo"), "sapato completo: " .. o.id)
			end
		end
	end
	check(Aparencia.ICONES == Imagens.roupa_icones and Aparencia.ICONES:match("^rbxassetid://%d+$"), "atlas dos ícones enviado")
	check(Aparencia.miniaturaCabelo(63690008) == "rbxthumb://type=Asset&id=63690008&w=150&h=150", "miniatura do cabelo pelo Roblox")
end

-- ===== validar, consertar e sortear =====
do
	local v = Aparencia.validar(Aparencia.PADRAO)
	check(v ~= nil and v ~= Aparencia.PADRAO and v.cabelo == "pal", "o padrão é válido (e volta uma cópia)")
	check(Aparencia.validar(nil) == nil and Aparencia.validar("roblox") == nil and Aparencia.validar(5) == nil, "não-tabela é inválido")
	local falta = table.clone(Aparencia.PADRAO)
	falta.sapato = nil
	check(Aparencia.validar(falta) == nil, "faltando sapato é inválido")
	check(Aparencia.validar(visual({ camisa = "smoking" })) == nil, "camisa que não existe é inválida")
	check(Aparencia.validar(visual({ pele = 3 })) == nil, "id que não é texto é inválido")
	local sobra = visual()
	sobra.chapeu = "coroa"
	check(Aparencia.validar(sobra) == nil, "categoria a mais é inválida")
	local c = Aparencia.consertar({ pele = "ebano", rosto = "nao_existe", cabelo = 7, sapato = "bota" })
	check(c.pele == "ebano" and c.rosto == "sorriso" and c.cabelo == "pal" and c.sapato == "bota" and c.camisa == "porto", "consertar: o que não existe volta ao padrão")
	check(Aparencia.validar(Aparencia.consertar("lixo")) ~= nil, "consertar lixo dá o padrão")
	local a, b = Aparencia.sortear(Random.new(7)), Aparencia.sortear(Random.new(7))
	local iguais = true
	for k in pairs(a) do if a[k] ~= b[k] then iguais = false end end
	check(iguais and Aparencia.validar(a) ~= nil, "sortear com a mesma semente dá o mesmo visual válido")
	local rng = Random.new(3)
	local vistos = {}
	local n = 0
	for _ = 1, 20 do
		local s = Aparencia.sortear(rng)
		check(Aparencia.validar(s) ~= nil, "sorteado é válido")
		local chave = s.pele .. s.rosto .. s.cabelo .. s.camisa .. s.calca .. s.sapato
		if not vistos[chave] then vistos[chave] = true n = n + 1 end
	end
	check(n >= 10, "20 sorteios dão visuais variados: " .. n)
end

-- ===== vestir um R15 =====
local function checarSapatos(m, nomePe, tag, ancorado)
	local pasta = m:FindFirstChild(Vestir.SAPATOS)
	check(pasta ~= nil, "tem sapatos" .. tag)
	if not pasta then return end
	local pes = { m:FindFirstChild("Left" .. nomePe) or m:FindFirstChild("Left " .. nomePe), m:FindFirstChild("Right" .. nomePe) or m:FindFirstChild("Right " .. nomePe) }
	local porPe = { 0, 0 }
	for _, p in ipairs(partesDe(pasta)) do
		check(p.Massless == true and p.CanCollide == false and p.CanQuery == false and p.CanTouch == false, "peça do sapato sem massa e sem colisão: " .. p.Name .. tag)
		check(p.Anchored == ancorado, "peça do sapato ancorada só no manequim: " .. p.Name .. tag)
		local solda = p:FindFirstChildOfClass("WeldConstraint")
		-- o pé mais perto (a listra de dentro de um pé fica encostada no outro pé)
		local pe, iPe, melhor = nil, nil, math.huge
		for i, f in ipairs(pes) do
			local rel = f.CFrame:PointToObjectSpace(p.Position)
			if math.abs(rel.X) < f.Size.X * 0.75 and math.abs(rel.Z) < f.Size.Z and rel.Y < 0.9 and math.abs(rel.X) < melhor then
				pe, iPe, melhor = f, i, math.abs(rel.X)
			end
		end
		if iPe then porPe[iPe] = porPe[iPe] + 1 end
		check(pe ~= nil, "peça junto de um pé: " .. p.Name .. tag)
		if ancorado then
			check(solda == nil, "manequim: sem solda " .. p.Name .. tag)
		else
			check(solda ~= nil and solda.Part1 == p and solda.Part0 == pe, "soldada no próprio pé: " .. p.Name .. tag)
		end
	end
	check(porPe[1] >= 2 and porPe[1] == porPe[2], "os dois pés com o mesmo sapato" .. tag .. ": " .. porPe[1] .. "/" .. porPe[2])
end
local function soloDe(m, nomeSola)
	local sola = m[Vestir.SAPATOS]:FindFirstChild(nomeSola)
	return sola.Position.Y - sola.Size.Y / 2
end

do
	local m = bonecoR15()
	local pe0 = m.LeftFoot.CFrame
	local v = visual({ pele = "ebano", rosto = "oculos", camisa = "corrida", calca = "cargo", sapato = "tenis_vermelho" })
	Vestir.aplicar(m, v)
	local cor = Aparencia.opcao("pele", "ebano").cor
	local nPele = 0
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			check(p.Color == cor, "pele em " .. p.Name)
			nPele = nPele + 1
		end
	end
	check(nPele == 15, "as 15 partes do R15 com pele: " .. nPele)
	check(m.Head.face.Texture == Aparencia.opcao("rosto", "oculos").imagem, "rosto trocado")
	check(m.Head.face:GetAttribute("RostoOriginal") == FACE_PADRAO, "guarda o rosto de antes")
	check(filhosDaClasse(m, "Shirt") == 1 and filhosDaClasse(m, "Pants") == 1 and filhosDaClasse(m, "ShirtGraphic") == 0, "uma camisa, uma calça, sem camiseta do avatar")
	check(m[Vestir.CAMISA].ShirtTemplate == Imagens.camisa_corrida and m[Vestir.CALCA].PantsTemplate == Imagens.calca_cargo, "camisa e calça com a nossa arte")
	checarSapatos(m, "Foot", " (R15)", false)
	check(m.LeftFoot.CFrame.p == pe0.p, "vestir não mexe no pé")
	check(near(soloDe(m, "SolaE"), -0.02), "sola no chão (R15): " .. soloDe(m, "SolaE"))
	check(m[Vestir.SAPATOS].CabedalE.Color == Aparencia.opcao("sapato", "tenis_vermelho").cabedal, "cabedal da cor do tênis")
	check(m[Vestir.SAPATOS]:FindFirstChild("ListraE") ~= nil and m[Vestir.SAPATOS]:FindFirstChild("ListraD") ~= nil, "tênis com a listra nos dois pés")
	-- os pés encostados: um sapato não entra no outro, e a listra fica do lado de fora
	local maxE, minD = -math.huge, math.huge
	for _, p in ipairs(partesDe(m[Vestir.SAPATOS])) do
		local cf, sz = p.CFrame, p.Size
		for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz2 in ipairs({ -1, 1 }) do
			local q = cf * Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)
			if p.Name:sub(-1) == "E" then maxE = math.max(maxE, q.X) else minD = math.min(minD, q.X) end
		end end end
	end
	check(maxE <= m.LeftFoot.Position.X + 0.5 + 0.03 and minD >= m.RightFoot.Position.X - 0.5 - 0.03, "sapatos rentes por dentro: " .. maxE .. " / " .. minD)
	check(m[Vestir.SAPATOS].ListraE.Position.X < m.LeftFoot.Position.X - 0.5 and m[Vestir.SAPATOS].ListraD.Position.X > m.RightFoot.Position.X + 0.5, "listras do lado de fora")
	check(m[Vestir.SAPATOS].BicoE.Shape == Enum.PartType.Cylinder, "bico arredondado")
	-- o bico fica na frente do pé (-Z, LookVector)
	local bico = m[Vestir.SAPATOS].BicoE
	check((bico.Position - m.LeftFoot.Position):Dot(m.LeftFoot.CFrame.LookVector) > 0.3, "bico na frente do pé")
	for _, cat in ipairs(Aparencia.categorias) do
		check(m:GetAttribute("Visual_" .. cat.id) == v[cat.id], "atributo do visual: " .. cat.id)
	end
	-- vestir de novo não acumula nada e não perde o rosto original
	local n1 = #partesDe(m[Vestir.SAPATOS])
	Vestir.aplicar(m, visual({ rosto = "bigode", sapato = "tenis_vermelho" }))
	-- o avatar tinha camisa e camiseta (sai 2); entram camisa, calça e sapatos (3)
	check(#m:GetChildren() == #bonecoR15():GetChildren() + 1, "vestir duas vezes não acumula: " .. #m:GetChildren())
	check(filhosDaClasse(m, "Shirt") == 1 and filhosDaClasse(m, "Pants") == 1, "ainda uma camisa e uma calça")
	check(#partesDe(m[Vestir.SAPATOS]) == n1, "os mesmos sapatos, sem sobrar peça")
	check(m.Head.face.Texture == Imagens.rosto_bigode and m.Head.face:GetAttribute("RostoOriginal") == FACE_PADRAO, "rosto original preservado na segunda vez")
	-- tirar devolve o avatar
	Vestir.tirar(m)
	check(m.Head.face.Texture == FACE_PADRAO and m.Head.face:GetAttribute("RostoOriginal") == nil, "tirar devolve o rosto")
	check(m:FindFirstChild(Vestir.SAPATOS) == nil and m:FindFirstChild(Vestir.CAMISA) == nil and m:FindFirstChild(Vestir.CALCA) == nil, "tirar tira sapatos, camisa e calça")
	check(m:GetAttribute("Vestido") == nil and m:GetAttribute("Visual_pele") == nil, "tirar limpa os atributos")
end

-- ===== os três estilos de sapato =====
do
	local alturas = {}
	for _, id in ipairs({ "tenis_branco", "bota", "chinelo" }) do
		local m = bonecoR15()
		Vestir.aplicar(m, visual({ sapato = id }))
		local topo = -math.huge
		for _, p in ipairs(partesDe(m[Vestir.SAPATOS])) do topo = math.max(topo, p.Position.Y + p.Size.Y / 2) end
		alturas[id] = topo
		checarSapatos(m, "Foot", " (" .. id .. ")", false)
	end
	check(alturas.bota > alturas.tenis_branco + 0.2, "a bota tem cano: " .. alturas.bota .. " > " .. alturas.tenis_branco)
	check(alturas.chinelo < 0.2, "o chinelo é baixinho: " .. alturas.chinelo)
	local m = bonecoR15()
	Vestir.aplicar(m, visual({ sapato = "chinelo" }))
	check(m[Vestir.SAPATOS]:FindFirstChild("CabedalE") == nil and m[Vestir.SAPATOS]:FindFirstChild("Tira1E") ~= nil, "chinelo: tiras, sem cabedal (o pé aparece)")
	m = bonecoR15()
	Vestir.aplicar(m, visual({ sapato = "bota" }))
	check(m[Vestir.SAPATOS]:FindFirstChild("GolaE") ~= nil and m[Vestir.SAPATOS]:FindFirstChild("Cadarco2D") ~= nil, "bota: gola e cadarços")
end

-- ===== boneco virado: o sapato acompanha o pé =====
do
	local m = bonecoR15(CFrame.new(10, 0, -4) * CFrame.Angles(0, math.rad(90), 0))
	Vestir.aplicar(m, visual())
	checarSapatos(m, "Foot", " (virado)", false)
	local bico = m[Vestir.SAPATOS].BicoD
	check((bico.Position - m.RightFoot.Position):Dot(m.RightFoot.CFrame.LookVector) > 0.3, "virado: bico na frente do pé")
	check(near(soloDe(m, "SolaD"), -0.02), "virado: sola no chão")
end

-- ===== vestir um R6 =====
do
	local m = bonecoR6()
	Vestir.aplicar(m, visual({ pele = "amarela", sapato = "bota" }))
	local cor = Aparencia.opcao("pele", "amarela").cor
	check(m["Left Leg"].Color == cor and m.Torso.Color == cor and m.Head.Color == cor, "R6: pele nas partes")
	check(m.BodyColors.LeftLegColor3 == cor and m.BodyColors.HeadColor3 == cor, "R6: BodyColors com a pele")
	checarSapatos(m, "Leg", " (R6)", false)
	check(near(soloDe(m, "SolaE"), -0.02), "R6: sola no fim da perna")
	check(filhosDaClasse(m, "Shirt") == 1 and filhosDaClasse(m, "Pants") == 1, "R6: camisa e calça")
end

-- ===== o manequim ancorado da foto =====
do
	local m = bonecoR15()
	for _, p in ipairs(partesDe(m)) do p.Anchored = true end
	Vestir.aplicar(m, visual())
	checarSapatos(m, "Foot", " (manequim)", true)
end

-- ===== o cabelo da foto =====
do
	local function cabelo()
		local acc = Instance.new("Accessory")
		acc.Name = "Cabelo"
		local h = Instance.new("Part")
		h.Name = "Handle"
		h.Size = Vector3.new(2, 1.2, 2)
		h.Parent = acc
		local a = Instance.new("Attachment")
		a.Name = "HairAttachment"
		a.CFrame = CFrame.new(0, -0.3, 0.1)
		a.Parent = h
		local w = Instance.new("Weld")
		w.Name = "AccessoryWeld"
		w.Parent = h
		return acc
	end
	local m = bonecoR15(CFrame.new(3, 0, 2) * CFrame.Angles(0, math.rad(40), 0))
	local orig = cabelo()
	Vestir.cabelo(m, orig)
	local c = m:FindFirstChild(Vestir.CABELO)
	check(c ~= nil and c ~= orig and orig.Parent == nil, "cabelo é uma cópia presa no boneco")
	local alca = c.Handle
	local alvo = m.Head.HairAttachment.WorldCFrame
	local junta = alca.CFrame * alca.HairAttachment.CFrame
	check((junta.p - alvo.p).Magnitude < 1e-6, "o attachment do cabelo encosta no da cabeça")
	check(alca.Anchored and not alca.CanCollide and alca:FindFirstChild("AccessoryWeld") == nil, "cabelo ancorado, sem a solda antiga")
	Vestir.cabelo(m, cabelo())
	local n = 0
	for _, x in ipairs(m:GetChildren()) do if x.Name == Vestir.CABELO then n = n + 1 end end
	check(n == 1, "trocar de cabelo não acumula")
	Vestir.cabelo(m, nil)
	check(m:FindFirstChild(Vestir.CABELO) == nil, "sem cabelo (Careca)")
	-- acessório antigo sem attachment: em cima da cabeça
	local velho = cabelo()
	velho.Handle.HairAttachment:Destroy()
	Vestir.cabelo(m, velho)
	check(m[Vestir.CABELO].Handle.Position.Y > m.Head.Position.Y, "acessório sem attachment vai em cima da cabeça")
end

-- ===== save =====
do
	local d = PlayerData.reconcile(nil)
	check(d.vestido == false and Aparencia.validar(d.visual) ~= nil and d.visual.cabelo == Aparencia.PADRAO.cabelo, "jogador novo: padrão e avatar do Roblox")
	check(d.visual ~= Aparencia.PADRAO, "o padrão é copiado (ninguém mexe no catálogo)")
	d = PlayerData.reconcile({ visual = { pele = "canela", rosto = "x", cabelo = "coque" }, vestido = true })
	check(d.vestido == true and d.visual.pele == "canela" and d.visual.rosto == "sorriso" and d.visual.cabelo == "coque" and d.visual.sapato == "tenis_branco", "save antigo/estragado é consertado")
	d = PlayerData.reconcile({ vestido = "sim" })
	check(d.vestido == false, "vestido só se for true")
	local p = Instance.new("Player")
	PlayerData.setSession(p, PlayerData.reconcile({ visual = { pele = "robo" }, vestido = true }))
	local snap = PlayerData.snapshot(p)
	check(snap.vestido == true and snap.visual.pele == "robo", "o cliente recebe o visual e se está vestido")
	PlayerData.setSession(p, nil)
end

-- ===== a regra "Look" =====
do
	local p = Instance.new("Player")
	local ok, msg = ShopService.look(p, visual())
	check(not ok and msg:find("carregando"), "sem dados: espera carregar")
	PlayerData.setSession(p, PlayerData.reconcile(nil))
	local data = PlayerData.get(p)
	ok, msg = ShopService.look(p, "roblox")
	check(not ok and msg:find("Já está"), "já com o avatar do Roblox: nada muda")
	ok, msg = ShopService.look(p, visual({ camisa = "smoking" }))
	check(not ok and msg == "Visual inválido." and data.vestido == false and data.visual.camisa == "porto", "visual inválido não muda nada")
	local v = visual({ pele = "morena", cabelo = "azul", sapato = "skate" })
	ok, msg = ShopService.look(p, v)
	check(ok and data.vestido == true and data.visual.cabelo == "azul" and data.visual ~= v, "vestir: salva uma cópia e veste")
	v.cabelo = "nenhum"
	check(data.visual.cabelo == "azul", "o cliente mexer na tabela depois não muda o salvo")
	ok, msg = ShopService.look(p, "roblox")
	check(ok and data.vestido == false and data.visual.cabelo == "azul", "avatar do Roblox: guarda o visual montado")
	PlayerData.setSession(p, nil)
end

-- ===== a descrição do avatar =====
do
	local d = Personagem.descricao(visual({ pele = "castanha", cabelo = "coque" }))
	local cor = Aparencia.opcao("pele", "castanha").cor
	check(d.ClassName == "HumanoidDescription", "é um HumanoidDescription")
	check(d.HeadColor == cor and d.TorsoColor == cor and d.LeftArmColor == cor and d.RightLegColor == cor, "cor da pele no corpo todo")
	check(d.HairAccessory == "451220849", "cabelo pelo id do catálogo")
	check(Personagem.descricao(visual({ cabelo = "nenhum" })).HairAccessory == "", "careca: sem cabelo")
	check(d.Shirt == nil and d.HatAccessory == nil and d.Face == nil, "o resto fica vazio (tira chapéus e roupas do avatar)")
end

-- ===== o servidor veste na ordem certa =====
local function jogador(vestido, v)
	local p = Instance.new("Player")
	p.Name = "Teste"
	p.UserId = 99
	p.Parent = Players
	local char = bonecoR15()
	local hum = char.Humanoid
	local log = {}
	hum.ApplyDescription = function(_, desc)
		table.insert(log, desc)
		if p.aoAplicar then p.aoAplicar(desc) end
	end
	local orig = Instance.new("HumanoidDescription")
	orig.HairAccessory = "777"
	hum.GetAppliedDescription = function() return orig:Clone() end
	p.carregado = true
	p.HasAppearanceLoaded = function(self) return self.carregado end
	p.Character = char
	PlayerData.setSession(p, PlayerData.reconcile({ visual = v or visual(), vestido = vestido }))
	return p, char, log
end
do
	-- quem salvou um visual: veste quando o avatar termina de carregar
	local p, char, log = jogador(true, visual({ cabelo = "topete", sapato = "bota" }))
	Personagem.nasceu(p, char)
	check(#log == 1 and log[1].HairAccessory == "376548738", "nasceu vestido: aplica a descrição com o cabelo")
	check(char:FindFirstChild(Vestir.SAPATOS) ~= nil and char:GetAttribute("Vestido") == true, "nasceu vestido: roupa e sapatos")
	-- "Avatar do Roblox": tira a roupa e devolve o avatar guardado ao nascer, sem pedir à internet
	Players.GetHumanoidDescriptionFromUserId = function() error("não devia pedir à internet") end
	PlayerData.get(p).vestido = false
	Personagem.atualizar(p)
	check(#log == 2 and log[2].HairAccessory == "777", "avatar do Roblox: a descrição guardada ao nascer")
	check(char:FindFirstChild(Vestir.SAPATOS) == nil and char:GetAttribute("Vestido") == nil and char.Head.face.Texture == FACE_PADRAO, "avatar do Roblox: sem a nossa roupa e com o rosto de antes")
	Personagem.atualizar(p)
	check(#log == 2, "já com o avatar do Roblox: não aplica de novo")
	-- vestir de novo pelo livro
	PlayerData.get(p).vestido = true
	Personagem.atualizar(p)
	check(#log == 3 and char:FindFirstChild(Vestir.SAPATOS) ~= nil, "vestir de novo")
	Personagem.saiu(p)
	PlayerData.setSession(p, nil)
end
do
	-- quem usa o avatar do Roblox: não mexe em nada
	local p, char, log = jogador(false)
	Personagem.nasceu(p, char)
	check(#log == 0 and char:FindFirstChild(Vestir.SAPATOS) == nil, "avatar do Roblox: nada aplicado ao nascer")
	Personagem.saiu(p)
	PlayerData.setSession(p, nil)
end
do
	-- o avatar ainda carregando: não veste antes (o avatar chegaria depois e cobriria a roupa)
	local p, char, log = jogador(true)
	p.carregado = false
	Personagem.nasceu(p, char) -- desiste de esperar depois do tempo máximo
	check(#log == 1, "carregou ou o tempo acabou: veste uma vez")
	Personagem.saiu(p)
	local p2, char2, log2 = jogador(true)
	-- pedido do livro antes de o personagem estar pronto: espera o nasceu
	Personagem.atualizar(p2)
	check(#log2 == 0, "ainda nascendo: o pedido espera")
	Personagem.nasceu(p2, char2)
	check(#log2 == 1, "nasceu: veste")
	-- os dados chegaram depois do personagem
	local dados = PlayerData.get(p2)
	PlayerData.setSession(p2, nil)
	Personagem.nasceu(p2, char2)
	check(#log2 == 1, "sem dados ainda: não veste")
	PlayerData.setSession(p2, dados)
	Personagem.carregou(p2)
	check(#log2 == 2, "os dados chegaram: veste")
	Personagem.saiu(p2)
	PlayerData.setSession(p2, nil)
end
do
	-- espera o avatar do Roblox terminar de carregar: vestir antes deixaria o avatar chegar depois e cobrir a
	-- roupa; e o avatar guardado para o botão "Avatar do Roblox" tem que ser o completo, não o pela metade
	local p, char, log = jogador(true)
	p.carregado = false
	char.Humanoid.GetAppliedDescription = function()
		local d = Instance.new("HumanoidDescription")
		d.HairAccessory = p.carregado and "777" or "pela metade"
		return d
	end
	local waitOrig = task.wait
	local esperas, vestiuCedo = 0, false
	task.wait = function()
		esperas = esperas + 1
		if #log > 0 then vestiuCedo = true end
		if esperas == 3 then p.carregado = true end
		return 0.25
	end
	Personagem.nasceu(p, char)
	task.wait = waitOrig
	check(esperas == 3 and not vestiuCedo and #log == 1, "veste só depois de o avatar carregar: " .. esperas .. " esperas")
	PlayerData.get(p).vestido = false
	Personagem.atualizar(p)
	check(#log == 2 and log[2].HairAccessory == "777", "guarda o avatar completo, não o pela metade")
	Personagem.saiu(p)
	PlayerData.setSession(p, nil)
end
do
	-- dois pedidos se cruzando: o mais novo ganha (não sobra roupa depois de pedir o avatar do Roblox)
	local p, char, log = jogador(true)
	Personagem.nasceu(p, char)
	local data = PlayerData.get(p)
	data.visual = visual({ camisa = "polo" })
	p.aoAplicar = function()
		p.aoAplicar = nil
		data.vestido = false
		Personagem.atualizar(p) -- chega no meio do ApplyDescription do pedido anterior
	end
	Personagem.atualizar(p)
	check(char:FindFirstChild(Vestir.SAPATOS) == nil and char:GetAttribute("Vestido") == nil, "o pedido mais novo (avatar do Roblox) ganha")
	-- personagem trocou (morreu) no meio: não veste o corpo velho
	data.vestido = true
	local novo = bonecoR15()
	novo.Humanoid.ApplyDescription = function() end
	p.aoAplicar = function()
		p.aoAplicar = nil
		p.Character = novo
	end
	local antes = char:FindFirstChild(Vestir.SAPATOS)
	Personagem.atualizar(p)
	check(char:FindFirstChild(Vestir.SAPATOS) == antes, "personagem trocou no meio: o corpo velho fica como estava")
	Personagem.saiu(p)
	PlayerData.setSession(p, nil)
end

-- ===== o manequim e os cabelos da foto =====
do
	local spawnOrig = task.spawn
	task.spawn = function(f, ...) f(...) end
	local pedidos = {}
	Players.CreateHumanoidModelFromDescription = function(_, desc, rig)
		pedidos.rig = rig
		local m = bonecoR15()
		local animate = Instance.new("LocalScript")
		animate.Name = "Animate"
		animate.Parent = m
		return m
	end
	InsertService.LoadAsset = function(_, id)
		table.insert(pedidos, id)
		local m = Instance.new("Model")
		if id == 13745548 then
			error("HTTP 403") -- um que falha: os outros continuam
		end
		local acc = Instance.new("Accessory")
		acc.Parent = m
		local h = Instance.new("Part")
		h.Name = "Handle"
		h.Parent = acc
		return m
	end
	Personagem.prepararFoto()
	task.spawn = spawnOrig
	local pasta = rs:FindFirstChild("Personagem")
	check(pasta ~= nil and pasta:FindFirstChild("Manequim") ~= nil, "manequim em ReplicatedStorage.Personagem")
	check(pedidos.rig == Enum.HumanoidRigType.R15, "manequim R15")
	check(pasta.Manequim:FindFirstChild("Animate") == nil, "manequim sem scripts")
	check(#pedidos == 15, "carrega os 15 cabelos: " .. #pedidos)
	check(#pasta.Cabelos:GetChildren() == 14 and pasta.Cabelos:FindFirstChild("63690008") ~= nil, "cabelos pelo id; o que falhou fica de fora")
	check(#WARNINGS > 0, "avisa do cabelo que não carregou")
end

print(string.format("personagem: %d checks, %d falhas", checks, fails))
print(fails == 0 and "ALL OK" or "FALHOU")
