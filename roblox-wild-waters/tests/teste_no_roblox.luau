-- Smoke real do Wild Waters (Story: WILD-FATIA), rodado por tools/testar_no_roblox.py numa sessão de Luau Execution
-- (Open Cloud) sobre uma versão SAVED do lugar. Padrão do Roube um Carro: tudo em xpcall (falha do harness ≠ falha do
-- jogo), imprime "SMOKE_JSON {...}". Nunca lê Lighting.Technology.
-- 1. espera o servidor subir sozinho (ServidorPronto) ou chama Boot.iniciar({ teste = true });
-- 2. Diagnostico: doca, SpawnLocation, terreno com água, erros vazio;
-- 3. Terrain:ReadVoxels: água no centro do rio em cada ponto de Config.MUNDO.PONTOS_AGUA; terra firme na margem;
-- 3b. WILD-REGIAO1-FIX: histograma do material visível, água, luz, efeitos, chão por raycast da vegetação;
-- 4. malha do barco (InsertService) carrega com as 8 MeshParts;
-- 5. spawner com jogador falso (tabela): cria o barco na vaga, recusa o 2º pedido (espera); após 3 s (sem solver na
--    sessão: integrador vertical do harness com a força real do jogo) o fundo do casco está no calado (sem afundar nem voar, sem NaN, em pé); sair remove o barco; Diagnostico.erros vazio de novo.
local AJ = { ESPERA_AUTO = 60, ESPERA_FISICA = 3, TOL_Y = 0.6, MESHPARTS = 8 }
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
while os.clock() - t0 < AJ.ESPERA_AUTO and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.5) end
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
R.boot_s = math.floor((os.clock() - t0) * 10) / 10
print("autoRun = " .. tostring(R.autoRun) .. " em " .. R.boot_s .. " s")
local H
seguro("Boot", function() H = require(SS.Modules.Boot).iniciar({ teste = true }) end)

local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local okD, D = seguro("Diagnostico", function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
if okD and D then
	check("doca montada", D.doca == true)
	check("SpawnLocation presente", D.spawn == true)
	check("terreno com água", D.terreno ~= nil and D.terreno.agua > 0, D.terreno and (D.terreno.blocos .. " blocos, " .. D.terreno.voxels .. " voxels"))
	R.diagnostico = { partes = D.partes, terreno = D.terreno, passos = D.passos, vegetacao = D.vegetacao }
	for _, e in ipairs(D.erros or {}) do table.insert(R.erros, e) print("ERRO NO BOOT: " .. e) end
	check("Diagnostico.erros vazio", #(D.erros or {}) == 0, #(D.erros or {}))
else
	check("ServerStorage.Diagnostico respondeu", false)
end

-- 3. voxels reais
local function voxel(p)
	local b = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local m = workspace.Terrain:ReadVoxels(Region3.new(b, b + Vector3.new(4, 4, 4)), 4)
	return m[1][1][1]
end
seguro("voxels", function()
	local n = 0
	for _, p in ipairs(Terreno.pontosAgua()) do
		local m = voxel(p)
		if m == Enum.Material.Water then n += 1 else print("sem água em " .. tostring(p) .. ": " .. tostring(m)) end
	end
	check("água no centro do rio nos " .. #Config.MUNDO.PONTOS_AGUA .. " pontos", n == #Config.MUNDO.PONTOS_AGUA, n)
	local x = 60
	local z = Terreno.margemNorte(x) + 60
	local h = Terreno.coluna(x, z)
	local m = voxel(Vector3.new(x, h - 3, z))
	check("terra firme na margem", m ~= Enum.Material.Water and m ~= Enum.Material.Air, tostring(m))
	check("água do Terrain configurada", math.abs(workspace.Terrain.WaterWaveSize - Config.AGUA.ONDA_TAMANHO) < 1e-4 and workspace.Terrain.Decoration == true)
end)
seguro("doca", function()
	local doca = workspace:FindFirstChild("Doca")
	check("doca com deck e spawn", doca ~= nil and doca:FindFirstChild("SpawnDoca") ~= nil and #doca.Deck:GetChildren() > 20,
		doca and #doca.Deck:GetChildren())
	check("prompt Pegar barco", doca and doca:FindFirstChild("PegarBarco", true) ~= nil)
end)

-- 3b. WILD-REGIAO1-FIX: histograma do material VISÍVEL (topo de cada coluna) em volta da doca e no mapa inteiro,
-- água/luz como o build.py e o Config, efeitos da água. (Antes o terreno sumia no jogo publicado: Terrain.Decoration.)
seguro("regiao1", function()
	local tr = workspace.Terrain
	local Amb = require(RS.Shared.Ambiente)
	local nTerr = 0
	for _, c in ipairs(workspace:GetChildren()) do if c:IsA("Terrain") then nTerr += 1 end end
	R.celulas = tr:CountCells()
	check("terreno: um Terrain com células escritas", nTerr == 1 and R.celulas > 400000, nTerr .. " Terrain, " .. R.celulas .. " células")
	local function hist(x0, x1, z0, z1, passo)
		local h, div, n = {}, { aguaEmTerra = 0, terraNoRio = 0, rasoSeco = 0, vazio = 0, neveBaixa = 0 }, 0
		for bx = x0, x1 - 1, 64 do
			for bz = z0, z1 - 1, 64 do
				local reg = Region3.new(Vector3.new(bx, Config.MUNDO.FUNDO_Y, bz), Vector3.new(math.min(bx + 64, x1), 200, math.min(bz + 64, z1))):ExpandToGrid(4)
				local mats, occ = tr:ReadVoxels(reg, 4)
				local cx, cz = reg.CFrame.Position.X - reg.Size.X / 2, reg.CFrame.Position.Z - reg.Size.Z / 2
				for i = 1, mats.Size.X, passo do
					for k = 1, mats.Size.Z, passo do
						local top, ytop = Enum.Material.Air, nil
						for j = mats.Size.Y, 1, -1 do
							if mats[i][j][k] ~= Enum.Material.Air and occ[i][j][k] > 0 then top, ytop = mats[i][j][k], Config.MUNDO.FUNDO_Y + (j - 0.5) * 4 break end
						end
						n += 1
						h[top.Name] = (h[top.Name] or 0) + 1
						local x, z = cx + (i - 0.5) * 4, cz + (k - 0.5) * 4
						local hp, _, ag = Terreno.coluna(x, z)
						if top == Enum.Material.Air then div.vazio += 1
						elseif ag and top ~= Enum.Material.Water and hp < ag - 2 then div.terraNoRio += 1
						elseif ag and top ~= Enum.Material.Water and hp < ag - 0.5 then div.rasoSeco += 1 -- beira rasa: meio voxel de 4 studs
						elseif not ag and top == Enum.Material.Water then div.aguaEmTerra += 1 end
						if (top == Enum.Material.Snow or top == Enum.Material.Glacier) and ytop and ytop < Amb.NEVE.ALTURA - Amb.NEVE.RUIDO - 6 then div.neveBaixa += 1 end
					end
				end
			end
		end
		return { colunas = n, topo = h, divergencias = div }
	end
	local DX = Config.DOCA.X
	local hd = hist(DX - 64, DX + 64, -96, 96, 1)
	local MO = Config.MUNDO.MOLDURA
	local ht = hist(-MO.X, MO.X, -MO.Z, MO.Z, 2)
	R.histDoca, R.histTudo = hd, ht
	local function q(t, n) return t.topo[n] or 0 end
	print("histograma doca: " .. HttpService:JSONEncode(hd.topo))
	print("histograma mapa: " .. HttpService:JSONEncode(ht.topo) .. " divergências " .. HttpService:JSONEncode(ht.divergencias))
	local terraDoca = hd.colunas - q(hd, "Water")
	local verde = q(hd, "Grass") + q(hd, "LeafyGrass") + q(hd, "Pebble") + q(hd, "Sand") + q(hd, "Ground")
	check("terreno doca: água no rio e chão de grama/cascalho nas margens", q(hd, "Water") > 150 and verde > terraDoca * 0.7,
		"água " .. q(hd, "Water") .. ", grama/cascalho " .. verde .. "/" .. terraDoca)
	check("terreno: água só no canal (sem água em terra, sem terra no rio)", ht.divergencias.aguaEmTerra <= 3 and ht.divergencias.terraNoRio <= ht.colunas * 0.002
		and ht.divergencias.vazio == 0, HttpService:JSONEncode(ht.divergencias))
	check("terreno: sem Glacier; neve só nos picos", q(ht, "Glacier") == 0 and q(ht, "Snow") > 0 and ht.divergencias.neveBaixa == 0,
		"Snow " .. q(ht, "Snow") .. ", abaixo da cota " .. ht.divergencias.neveBaixa)
	R.agua = { cor = tostring(tr.WaterColor), transparencia = tr.WaterTransparency, reflexo = tr.WaterReflectance,
		onda = tr.WaterWaveSize, velocidade = tr.WaterWaveSpeed, decoracao = tr.Decoration }
	print("água: " .. HttpService:JSONEncode(R.agua))
	check("água: Config.AGUA aplicada, reflexo <= 0.4, Decoration do arquivo", tr.WaterColor == Config.AGUA.COR
		and math.abs(tr.WaterReflectance - Config.AGUA.REFLEXO) < 1e-3 and tr.WaterReflectance <= 0.4 and tr.Decoration == true)
	local cg = tr:GetMaterialColor(Enum.Material.Grass)
	check("terreno: cores dos materiais (Ambiente.CORES)", cg == Amb.cor("Grass"), tostring(cg))
	local L = game:GetService("Lighting")
	local at = L:FindFirstChildOfClass("Atmosphere")
	local cc = L:FindFirstChildOfClass("ColorCorrectionEffect")
	R.luz = { clock = L.ClockTime, brilho = L.Brightness, exposicao = L.ExposureCompensation, difuso = L.EnvironmentDiffuseScale,
		atmosfera = at and { densidade = at.Density, haze = at.Haze, glare = at.Glare, offset = at.Offset } or nil,
		cor = cc and { brilho = cc.Brightness, contraste = cc.Contrast, saturacao = cc.Saturation } or nil }
	print("luz: " .. HttpService:JSONEncode(R.luz))
	check("luz: Atmosphere sutil e ColorCorrection leve", at ~= nil and at.Density <= 0.32 and at.Haze <= 1.6 and at.Glare <= 0.3
		and cc ~= nil and math.abs(cc.Brightness) <= 0.05 and math.abs(cc.Contrast) <= 0.1)
	local ef = workspace:FindFirstChild("Mundo") and workspace.Mundo:FindFirstChild("Efeitos")
	local nE, nOnd = 0, 0
	for _, d in ipairs(ef and ef:GetDescendants() or {}) do
		if d:IsA("ParticleEmitter") then nE += 1 end
		if d.Name == "Ondulacao" then nOnd += 1 end
	end
	R.efeitos = { emissores = nE, ondulacao = nOnd }
	check("efeitos da água: espuma, borrifo, ondulação nas estacas", nE >= 14 and nE <= 45 and nOnd > 0, nE .. " emissores, " .. nOnd .. " estacas")
	check("clima: ciclo de chuva com fase seca e chuvosa", Amb.chuva(0) == 0 and Amb.chuva(Amb.CLIMA.CICLO * 0.69) == 1)
end)

-- 4. malha do barco
seguro("malha", function()
	local BM = require(SS.Modules.BarcoModelo)
	local m, motivo = BM.malha()
	local n = 0
	if m then for _, d in ipairs(m:GetDescendants()) do if d:IsA("MeshPart") then n += 1 end end end
	R.malha = { motivo = motivo, meshparts = n }
	check("malha do barco carrega (InsertService)", m ~= nil and n >= AJ.MESHPARTS, tostring(motivo) .. ", " .. n .. " MeshParts")
end)

-- 4b. WILD-AMBIENTE: vegetação em malha (3 pacotes por InsertService) montada, sem reserva, no orçamento; colisão por
-- tipo (Box nas plantas, Hull nas pedras), copas e grama sem colisão; nuvens do Terrain.
seguro("vegetacao", function()
	local t0v = os.clock()
	local DV
	repeat
		local okV, d = pcall(function() return SS.Diagnostico:Invoke() end)
		DV = okV and d and d.vegetacao
		if not DV then task.wait(1) end
	until DV or os.clock() - t0v > 150
	local AJV = require(SS.Modules.Vegetacao).AJUSTES
	R.vegetacao = DV and { origem = DV.origem, instancias = DV.instancias, malhas = DV.malhas, partes = DV.partes, tris = DV.tris,
		reserva = DV.reserva, especies = DV.especies, arvores = (DV.arvores or 0) + (DV.pinheiros or 0), pedras = DV.pedras,
		grama = DV.grama, juncos = DV.juncos, ninfeias = DV.ninfeias, samambaias = DV.samambaias, chao = DV.chao,
		s = math.floor((os.clock() - t0v) * 10) / 10 } or { espera = os.clock() - t0v }
	check("vegetação montada", DV ~= nil, DV and (DV.instancias .. " instâncias, " .. DV.malhas .. " malhas, ~" .. DV.tris .. " tris") or "sem diagnóstico")
	if not DV then return end
	local origens = {}
	local tudoMalha = true
	for _, p in ipairs(AJV.PACOTES) do
		table.insert(origens, p .. "=" .. tostring(DV.origem[p]))
		if DV.origem[p] ~= "malha" then tudoMalha = false end
	end
	check("vegetação: 3 pacotes de malha carregaram", tudoMalha, table.concat(origens, " "))
	check("vegetação: sem reserva de Parts", DV.reserva == 0, DV.reserva)
	check("vegetação: orçamento (instâncias, tris)", DV.instancias <= AJV.MAX_INSTANCIAS and DV.tris <= AJV.MAX_TRIS,
		DV.instancias .. "/" .. AJV.MAX_INSTANCIAS .. ", " .. DV.tris .. "/" .. AJV.MAX_TRIS)
	check("vegetação: assentada no chão por raycast (>= 95%)", DV.chao ~= nil and DV.chao.raycast >= (DV.chao.raycast + DV.chao.puro) * 0.95,
		DV.chao and (DV.chao.raycast .. " raycast / " .. DV.chao.puro .. " puro") or "sem contagem")
	check("vegetação: três espécies de árvore", DV.especies.abeto > 0 and DV.especies.betula > 0 and DV.especies.amieiro > 0,
		DV.especies.abeto .. "/" .. DV.especies.betula .. "/" .. DV.especies.amieiro)
	local pasta = workspace:FindFirstChild("Vegetacao")
	local n, okCol, okFid, semTex = 0, true, true, 0
	local Cat = require(SS.Modules.VegetacaoCatalogo)
	for _, d in ipairs(pasta and pasta:GetDescendants() or {}) do
		if d:IsA("MeshPart") then
			n += 1
			local info = Cat[d.Name]
			local tipo = info and info.tipo
			if d.TextureID == "" then semTex += 1 end
			if (tipo == "arvore" or tipo == "grama" or tipo == "junco" or tipo == "samambaia" or tipo == "ninfeia") then
				if d.CanCollide then okCol = false end
				if d.CollisionFidelity ~= Enum.CollisionFidelity.Box then okFid = false end
			elseif d.CollisionFidelity ~= Enum.CollisionFidelity.Hull then
				okFid = false
			end
		end
	end
	R.vegetacao.meshparts = n
	check("vegetação: MeshParts no workspace = contagem", n == DV.malhas and n > 300, n .. " / " .. DV.malhas)
	check("vegetação: plantas e copas sem colisão", okCol)
	check("vegetação: CollisionFidelity Box nas plantas, Hull nas pedras", okFid)
	check("vegetação: todas com textura", semTex == 0, semTex)
	check("céu: nuvens do Terrain", workspace.Terrain:FindFirstChildOfClass("Clouds") ~= nil)
end)

-- 5. spawner + flutuação
seguro("barco", function()
	local Barcos = H.ctx.barcos
	local fake = { Name = "Smoke", UserId = -1 }
	local ok, b = Barcos.pedir(fake)
	check("spawner cria o barco do jogador falso", ok == true and typeof(b) == "Instance" and b.Parent == workspace.Barcos, tostring(b))
	if not ok then return end
	check("barco com a malha (não a reserva)", b:GetAttribute("Origem") == "malha", b:GetAttribute("Origem"))
	local ok2, mot = Barcos.pedir(fake)
	check("segundo pedido recusado (espera)", ok2 == false and mot == "espera", mot)
	local casco = b.PrimaryPart
	local amostras = {}
	-- A sessão de Luau Execution NÃO roda o solver de física (RunService:IsRunning() = false: uma Part solta não cai),
	-- mas o Heartbeat roda. Então o harness integra a dinâmica vertical (4 subpassos por quadro) com a força REAL que o
	-- jogo escreve em Casco.Forca a cada Heartbeat (Barcos.passo -> ControleBarco) e a massa real do conjunto.
	local motor = game:GetService("RunService"):IsRunning()
	R.solverFisica = motor
	local vy, conn = 0, nil
	if not motor then
		local g = workspace.Gravity
		conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
			local m = casco.AssemblyMass
			for _ = 1, 4 do
				vy += (casco.Forca.Force.Y / m - g) * dt / 4
				b:PivotTo(b:GetPivot() + Vector3.new(0, vy * dt / 4, 0))
			end
			casco.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
		end)
	end
	local t1 = os.clock()
	while os.clock() - t1 < AJ.ESPERA_FISICA do
		task.wait(0.25)
		table.insert(amostras, string.format("%.2f", (casco.CFrame * CFrame.new(0, -Config.BARCO.CASCO.Y / 2, 0)).Y))
	end
	if conn then conn:Disconnect() end
	local fundo = (casco.CFrame * CFrame.new(0, -Config.BARCO.CASCO.Y / 2, 0)).Position
	local alvo = Config.AGUA.NIVEL - Config.BARCO.CALADO
	local v = casco.AssemblyLinearVelocity
	local nan = fundo.Y ~= fundo.Y or v.Magnitude ~= v.Magnitude
	R.flutuacao = { fundoY = fundo.Y, alvo = alvo, v = v.Magnitude, up = casco.CFrame.UpVector.Y, massa = casco.AssemblyMass, serie = table.concat(amostras, " ") }
	print("fundo do casco (" .. (motor and "solver" or "integrador do smoke") .. "): " .. table.concat(amostras, " "))
	check("flutua no calado após " .. AJ.ESPERA_FISICA .. " s", not nan and math.abs(fundo.Y - alvo) < AJ.TOL_Y, string.format("fundo %.2f, alvo %.2f", fundo.Y, alvo))
	check("parado e em pé", not nan and v.Magnitude < 4 and casco.CFrame.UpVector.Y > 0.9, string.format("v %.2f, up %.3f", v.Magnitude, casco.CFrame.UpVector.Y))
	Barcos.sair(fake)
	check("sair remove o barco", Barcos.de(fake) == nil and b.Parent == nil)
end)


-- 6. WILD-PESCA: módulos da pesca, malhas (carpa com ossos e SurfaceAppearance, vara), e o loop com jogador falso pela
-- API do servidor: lançar -> fisgada -> PUXAR -> briga (política boa) -> peixe no inventário com peso/raridade válidos
-- -> vender no peixeiro soma o preço do servidor.
seguro("pesca", function()
	local Pesca = require(RS.Shared.Pesca)
	local Esquema = require(RS.Shared.Esquema)
	local okP, DP = pcall(function() return SS.Diagnostico:Invoke() end)
	local mp = okP and DP.pesca and DP.pesca.modelos or {}
	R.pesca = { modelos = mp }
	check("pesca: serviço iniciado", okP and DP.pesca ~= nil and DP.pesca.servico == true and H.ctx.pesca ~= nil and H.ctx.mercado ~= nil)
	check("pesca: carpa é a malha com ossos e SurfaceAppearance", mp.peixe == "malha" and (mp.ossos or 0) >= 6 and mp.surface == true,
		tostring(mp.peixe) .. ", " .. tostring(mp.ossos) .. " ossos, SA " .. tostring(mp.surface))
	check("pesca: vara é a malha", mp.vara == "malha", mp.vara)
	check("pesca: peixeiro com prompt", workspace:FindFirstChild("MercadoDePeixe") ~= nil and workspace.MercadoDePeixe:FindFirstChild("VenderPeixes", true) ~= nil)
	local g = require(SS.Modules.Doca).geometria()
	local ch = Instance.new("Model")
	ch.Name = "SmokePescador"
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Anchored = true
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
	hrp.Parent = ch
	local tool = require(SS.Modules.Vara).criarTool(RS.Modelos.Vara)
	tool.Parent = ch
	ch.Parent = workspace
	local fake = { Name = "SmokePesca", UserId = -2, Character = ch }
	local PD = H.ctx.pd
	PD.setSessao(fake, Esquema.novo())
	local S = H.ctx.pesca
	local ok, ponto = S.lancar(fake, Vector3.new(0, 0, -1), 0.2)
	check("pesca: lance na água aceito", ok == true, tostring(ponto))
	local P = Config.PESCA
	for _ = 1, 60 do
		if S.estado(fake).fase ~= "voo" then break end
		S.passo(0.05)
	end
	check("pesca: boia pousou (espera)", S.estado(fake).fase == "espera", S.estado(fake).fase)
	S.fisgarJa(fake)
	S.passo(0.05)
	check("pesca: fisgada", S.estado(fake).fase == "fisgada", S.estado(fake).fase)
	S.puxar(fake)
	local passos = 0
	while S.estado(fake).fase == "briga" and passos < 4000 do
		local b = S.estado(fake).briga
		S.segurar(fake, b.T < (P.VERDE[1] + P.VERDE[2]) / 2)
		S.passo(0.05)
		passos += 1
	end
	local d = PD.get(fake)
	local uid, x = next(d.peixes)
	local e = x and Pesca.especie(x.e)
	R.pesca.peixe = x and { especie = x.e, peso = x.p, raridade = x.r, comp = x.c, passos = passos } or { fase = S.estado(fake).fase }
	check("pesca: peixe no inventário com peso/raridade válidos", e ~= nil and x.p >= e.peso[1] and x.p <= e.peso[2] and x.r == e.raridade,
		x and (x.e .. " " .. x.p .. " kg, raridade " .. x.r .. ", " .. passos .. " passos") or S.estado(fake).fase)
	if x then
		hrp.CFrame = CFrame.new(H.mapa.mercado.posicao + Vector3.new(3, 0, 0))
		local okV, total = H.ctx.mercado.vender(fake, uid)
		local preco = Pesca.preco({ especie = x.e, raridade = x.r, peso = x.p })
		check("pesca: vender no peixeiro soma o preço", okV == true and total == preco and d.dinheiro == preco and d.peixes[uid] == nil,
			tostring(total) .. " / " .. tostring(preco))
	end
	S.sair(fake)
	ch:Destroy()
end)

-- 7. WILD-EXPERIENCIA: spawn no píer olhando o rio; câmera (StarterPlayer); barco na vaga ao lado do píer; jogador
-- falso senta (Embarcar) e sai -> fica no píer; barco longe -> fica no convés (nunca na água); lance mirando a terra ->
-- mira automática na água (raycast real do píer).
seguro("experiencia", function()
	local Experiencia = require(RS.Shared.Experiencia)
	local Doca = require(SS.Modules.Doca)
	local E = Config.EXPERIENCIA
	local g = Doca.geometria()
	local areas = Doca.areas()
	local sp = workspace.Doca.SpawnDoca
	local p = sp.Position
	check("exp: spawn no píer sobre a água, olhando o rio", p.Z < g.borda and p.Z > g.zAgua and sp.CFrame.LookVector.Z < -0.99,
		string.format("z %.1f (borda %.1f), olhar %.2f", p.Z, g.borda, sp.CFrame.LookVector.Z))
	local StP = game:GetService("StarterPlayer")
	check("exp: câmera zoom mín/máx e oclusão Zoom", StP.CameraMinZoomDistance == E.CAMERA.MIN_ZOOM and StP.CameraMaxZoomDistance == E.CAMERA.MAX_ZOOM
		and StP.DevCameraOcclusionMode == Enum.DevCameraOcclusionMode.Zoom, tostring(StP.CameraMinZoomDistance) .. " " .. tostring(StP.DevCameraOcclusionMode))
	local Barcos = H.ctx.barcos
	local ch = Instance.new("Model")
	ch.Name = "SmokeMarinheiro"
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Anchored = true
	hrp.CFrame = CFrame.new(g.x0, g.topo + 3, p.Z)
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	local hum = Instance.new("Humanoid")
	hum.Parent = ch
	ch.Parent = workspace
	local fake = { Name = "SmokeMarinheiro", UserId = -3, Character = ch }
	local ok, b = Barcos.pedir(fake)
	check("exp: barco criado", ok == true and typeof(b) == "Instance", tostring(b))
	if not ok then ch:Destroy() return end
	local _, d = Experiencia.pontoNaDoca(areas, b.PrimaryPart.Position, 0)
	check("exp: barco na vaga ao lado do píer", d > Config.BARCO.CASCO.X / 2 and d < 9, string.format("%.1f studs do píer", d))
	check("exp: prompts Embarcar e Sentar", b:FindFirstChild("Embarcar", true) ~= nil and b:FindFirstChild("Sentar", true) ~= nil)
	local okE, motE = Barcos.embarcar(fake, b, "piloto")
	task.wait(0.3)
	R.exp = { embarcar = tostring(okE) .. "/" .. tostring(motE), ocupante = b.Assento.Occupant == hum }
	check("exp: Embarcar senta o dono (Seat:Sit)", okE == true and b.Assento.Occupant == hum, R.exp.embarcar .. ", ocupante " .. tostring(R.exp.ocupante))
	local w = b.Assento:FindFirstChild("SeatWeld")
	if w then w:Destroy() end
	hum.Sit = false
	task.wait(0.4)
	local q, dq = Experiencia.pontoNaDoca(areas, hrp.Position, 0)
	R.exp.saidaPier = tostring(hrp.Position)
	check("exp: saiu do assento -> em pé no píer", dq < 0.05 and math.abs(hrp.Position.Y - (g.topo + E.SAIDA.ALTURA)) < 0.2, R.exp.saidaPier)
	b:PivotTo(CFrame.new(g.x0 + 60, b:GetPivot().Position.Y, Terreno.centro(g.x0 + 60)))
	local cf, onde = Barcos.desembarcar(hum, b)
	local l = b.PrimaryPart.CFrame:PointToObjectSpace(hrp.Position)
	R.exp.saidaLonge = tostring(onde) .. " " .. tostring(hrp.Position)
	check("exp: longe do píer -> em pé no convés, acima da água", onde == "convés" and hrp.Position.Y > Config.AGUA.NIVEL + 2.5
		and math.abs(l.X) < Config.BARCO.CASCO.X / 2 and math.abs(l.Z) < Config.BARCO.CASCO.Z / 2, R.exp.saidaLonge)
	Barcos.sair(fake)
	-- lance mirando a terra, da cabeça em T: mira automática (raycast real: nunca no píer)
	hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1.5)
	local tool = require(SS.Modules.Vara).criarTool(RS.Modelos.Vara)
	tool.Parent = ch
	local fp = { Name = "SmokeMira", UserId = -4, Character = ch }
	H.ctx.pd.setSessao(fp, require(RS.Shared.Esquema).novo())
	local S = H.ctx.pesca
	local okL, ponto, aj = S.lancar(fp, Vector3.new(0, 0, 1), 1)
	local naDoca = ponto and typeof(ponto) == "Vector3" and select(2, Experiencia.pontoNaDoca(areas, ponto, 0)) < 0.3
	R.exp.mira = tostring(ponto) .. " ajustado " .. tostring(aj)
	check("exp: lance para a terra -> água mais perto (fora do píer)", okL == true and aj == true and not naDoca, R.exp.mira)
	S.recolher(fp)
	S.sair(fp)
	ch:Destroy()
end)

-- WILD-MARKETING: tela de carregamento no ReplicatedFirst; a capa (Image da Open Cloud) carrega pelo id direto.
-- Controle: a textura da carpa (usada no jogo). Se nem o controle carrega no servidor, a capa fica só registrada.
seguro("carregamento", function()
	local RF = game:GetService("ReplicatedFirst")
	local ls, md, ids = RF:FindFirstChild("Carregamento"), RF:FindFirstChild("TelaCarregamento"), RF:FindFirstChild("IdsCarregamento")
	check("carregamento: LocalScript, tela e ids no ReplicatedFirst", ls ~= nil and ls:IsA("LocalScript") and md ~= nil and ids ~= nil)
	local Tela = require(md)
	local capas = Tela.imagensDe(require(ids))
	check("carregamento: capa 1 = 124584692262924", capas[1] == "rbxassetid://124584692262924", capas[1])
	local controle = "rbxassetid://" .. string.format("%.0f", require(RS.Shared.Ids).imagens.carpa_cor)
	local st = {}
	local okP, errP = pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({ capas[1], capas[2], controle }, function(id, s) st[id] = s end)
	end)
	R.capa = { preload = okP and "ok" or tostring(errP), capa1 = tostring(st[capas[1]]), capa2 = tostring(st[capas[2]]),
		controle = tostring(st[controle]) }
	print("capa: " .. HttpService:JSONEncode(R.capa))
	if st[controle] == Enum.AssetFetchStatus.Success then
		check("carregamento: capa 1 carrega (ContentProvider)", st[capas[1]] == Enum.AssetFetchStatus.Success, R.capa.capa1)
	end
	local f = Instance.new("Folder")
	local t = Tela.criar(f, nil, { capas = capas })
	check("carregamento: tela monta (Crop, sem JOGAR antes de pronto)", t.capa.ScaleType == Enum.ScaleType.Crop
		and t.capa.Image == capas[1] and t.botao.Visible == false and t.estado == "carregando")
	f:Destroy()
end)

-- WILD-LOJAS: lojas no mundo, compra de jogador falso (desconta e SALVA no DataStore, chave apagada no fim), equipar muda
-- os status da pesca, o barco escolhido nasce no spawner, vitrines publicadas, recibo desconhecido não é entregue.
seguro("lojas", function()
	local ctx = H and H.ctx
	local S = ctx and ctx.loja
	local PD = require(SS.Modules.PlayerData)
	local Loja = require(RS.Shared.Loja)
	local lb, lp = workspace:FindFirstChild("LojaDeBarcos"), workspace:FindFirstChild("LojaDePesca")
	check("lojas: Loja de Barcos e Loja de Pesca com prompt", lb ~= nil and lp ~= nil and lb:FindFirstChild("AbrirLojaBarcos", true) ~= nil
		and lp:FindFirstChild("AbrirLojaPesca", true) ~= nil)
	local vit = RS:FindFirstChild("Modelos") and RS.Modelos:FindFirstChild("Barcos")
	check("lojas: vitrines dos barcos", vit ~= nil and #vit:GetChildren() == #Config.LOJA.BARCOS, vit and #vit:GetChildren())
	if not S then check("lojas: serviço da loja", false) return end
	local fake = { Name = "SmokeLoja", UserId = -77 }
	local store = game:GetService("DataStoreService"):GetDataStore(Config.SAVE.LOJA)
	pcall(function() store:RemoveAsync("J_-77") end)
	local d = PD.carregar(fake)
	check("lojas: save do jogador falso carregado (DataStore)", d ~= nil and PD.podeSalvar(fake) and d.versao == 2)
	if not d then return end
	d.dinheiro = 1000
	local ok, mot = S.comprar(fake, "varas", "vara_fibra")
	check("lojas: compra desconta as moedas", ok == true and d.dinheiro == 200 and d.loja.varas.vara_fibra == true, tostring(mot) .. " " .. d.dinheiro)
	check("lojas: sem moedas recusado", select(2, S.comprar(fake, "varas", "vara_mestre")) == "sem_moedas" and d.dinheiro == 200)
	local okE = S.equipar(fake, "varas", "vara_fibra")
	local eq = S.equipamento(fake)
	check("lojas: equipar muda os status da pesca", okE == true and eq.alcance == Loja.item("varas", "vara_fibra").alcance
		and eq.tensao > 1 and ctx.pesca.equip(fake).alcance == eq.alcance, eq.alcance)
	local salvo = PD.salvar(fake, true)
	local okG, lido = pcall(function() return store:GetAsync("J_-77") end)
	check("lojas: compra salva no DataStore", salvo == true and okG and type(lido) == "table" and lido.dinheiro == 200
		and lido.loja.varas.vara_fibra == true and lido.loja.equip.vara == "vara_fibra", okG and lido and lido.dinheiro)
	-- barco escolhido
	local ch = Instance.new("Model")
	ch.Name = "SmokeLoja"
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Anchored = true
	hrp.Parent = ch
	ch.PrimaryPart = hrp
	Instance.new("Humanoid").Parent = ch
	ch.Parent = workspace
	fake.Character = ch
	local escolhido = S.barcoEscolhido(fake)
	local okB, b = ctx.barcos.pedir(fake)
	check("lojas: o barco escolhido nasce no spawner", okB == true and typeof(b) == "Instance" and b:GetAttribute("Barco") == escolhido
		and d.loja.equip.barco == escolhido, tostring(escolhido) .. " " .. tostring(okB and b:GetAttribute("Barco")))
	ctx.barcos.sair(fake)
	ch:Destroy()
	check("lojas: passo lojas do boot ok", table.find(H.diagnostico.passos, "lojas: ok") ~= nil)
	check("lojas: produto inexistente -> NotProcessedYet", S.processarRecibo({ PlayerId = -12345, ProductId = 1, PurchaseId = "smoke" })
		== Enum.ProductPurchaseDecision.NotProcessedYet)
	PD.soltar(fake)
	pcall(function() store:RemoveAsync("J_-77") end)
end)

-- WILD-BARCOS: os 6 barcos novos no servidor real. Para cada um: jogador falso com moedas compra (VIP: passe com id 0
-- -> "em_breve"; a posse é entregue como se o passe existisse), escolhe, o spawner cria com a MALHA na vaga que cabe
-- (fora do píer, sem encalhar), escala medida (extensão das malhas x dims do info), só o Casco colide, Embarcar/Sentar
-- e sair (píer ou convés), e flutua no calado do modelo (integrador do harness com a força real).
seguro("barcosNovos", function()
	local ctx = H and H.ctx
	local S, Barcos = ctx and ctx.loja, ctx and ctx.barcos
	if not (S and Barcos) then check("barcos novos: serviços", false) return end
	local Loja = require(RS.Shared.Loja)
	local Esquema = require(RS.Shared.Esquema)
	local Experiencia = require(RS.Shared.Experiencia)
	local PD = H.ctx.pd
	local areas = require(SS.Modules.Doca).areas()
	R.barcosNovos = {}
	for i, id in ipairs({ "canoa", "cabine", "lancha", "traineira", "vip_esportiva", "vip_exploracao" }) do
		local it = Loja.item("barcos", id)
		local P = Loja.paramsBarco(id)
		local Dd = P.DADOS
		local r = {}
		R.barcosNovos[id] = r
		local ch = Instance.new("Model")
		ch.Name = "SmokeBarco" .. i
		local hrp = Instance.new("Part")
		hrp.Name = "HumanoidRootPart"
		hrp.Anchored = true
		hrp.Size = Vector3.new(2, 2, 1)
		hrp.Parent = ch
		ch.PrimaryPart = hrp
		local hum = Instance.new("Humanoid")
		hum.Parent = ch
		ch.Parent = workspace
		local fake = { Name = "SmokeBarco" .. i, UserId = -100 - i, Character = ch }
		PD.setSessao(fake, Esquema.novo())
		local d = PD.get(fake)
		local okC, motC
		if it.robux then
			okC, motC = S.comprar(fake, "barcos", id)
			r.robux = tostring(select(2, S.robux(fake, "barcos", id)))
			Loja.entregar(d, "barcos", id) -- passe ainda com id 0: posse entregue como o ProcessReceipt/passe faria
			okC = motC == "robux"
		else
			d.dinheiro = it.preco
			okC, motC = S.comprar(fake, "barcos", id)
			okC = okC == true and d.dinheiro == 0
		end
		local okE, motE = S.equipar(fake, "barcos", id)
		local escolhido = S.barcoEscolhido(fake)
		local origEscolha = ctx.barcoEscolhido
		if it.robux then
			-- passe com id 0: o servidor ainda manda o jon14 (correto); o smoke força o VIP para provar o barco
			check("barco " .. id .. ": VIP sem id do passe -> em_breve e spawner usa o jon14", r.robux == "em_breve" and escolhido == "jon14", escolhido)
			ctx.barcoEscolhido = function(p) if p == fake then return id end return origEscolha(p) end
			escolhido = id
			okE = motE == "em_breve" -- equipar o VIP também espera o id do passe
		end
		check("barco " .. id .. ": compra e escolha", Dd ~= nil and okC and okE == true and escolhido == id and d.loja.barcos[id] == true,
			tostring(motC) .. "/" .. tostring(motE) .. (r.robux and (" robux " .. r.robux) or ""))
		local ok, b = Barcos.pedir(fake)
		ctx.barcoEscolhido = origEscolha
		check("barco " .. id .. ": nasce com a malha", ok == true and typeof(b) == "Instance" and b:GetAttribute("Barco") == id and b:GetAttribute("Origem") == "malha",
			tostring(b) .. " " .. tostring(ok and b:GetAttribute("Origem")))
		if not (ok and Dd) then ch:Destroy() continue end
		local casco = b.PrimaryPart
		local base = casco.CFrame * CFrame.new(0, -casco.Size.Y / 2, 0)
		-- escala: extensão das MeshParts no referencial do barco x dims do info
		local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
		local nMesh, colide, semMassa = 0, {}, true
		for _, p in ipairs(b:GetDescendants()) do
			if p:IsA("BasePart") then
				if p.CanCollide then table.insert(colide, p.Name) end
				if p:IsA("MeshPart") then
					nMesh += 1
					if not p.Massless then semMassa = false end
					local h = p.Size / 2
					for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
						local q = base:PointToObjectSpace(p.CFrame * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z))
						lo = lo:Min(q)
						hi = hi:Max(q)
					end end end
				end
			end
		end
		local ext = hi - lo
		local dif = ext - Dd.dims
		r.extensao = string.format("%.2f x %.2f x %.2f", ext.X, ext.Y, ext.Z)
		r.dims = string.format("%.2f x %.2f x %.2f", Dd.dims.X, Dd.dims.Y, Dd.dims.Z)
		r.comprimento, r.boca, r.encaixe, r.meshparts = Dd.comprimento, Dd.boca, b:GetAttribute("EncaixeMalha"), nMesh
		check("barco " .. id .. ": escala certa (extensão = dims do info)", math.max(math.abs(dif.X), math.abs(dif.Y), math.abs(dif.Z)) < 0.15
			and (b:GetAttribute("EncaixeMalha") or 9) < 0.05, r.extensao .. " vs " .. r.dims .. ", encaixe " .. tostring(r.encaixe))
		check("barco " .. id .. ": só o Casco colide, malhas sem massa", semMassa and #colide == 1 and colide[1] == "Casco", table.concat(colide, ","))
		-- vaga: fora do píer e com água sob os pontos do casco
		local livre = true
		local pg = P.PEGADA
		local a1, a2 = base * Vector3.new(-pg.X, 0, pg.Z0), base * Vector3.new(pg.X, 0, pg.Z1)
		for _, ar in ipairs(areas) do
			if math.min(a1.X, a2.X) < ar.x1 and ar.x0 < math.max(a1.X, a2.X) and math.min(a1.Z, a2.Z) < ar.z1 and ar.z0 < math.max(a1.Z, a2.Z) then livre = false end
		end
		local encalhe = 0
		for _, o in ipairs(P.PONTOS) do
			local w = base * o
			local hit = workspace:Raycast(w + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), (function()
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Include
				rp.FilterDescendantsInstances = { workspace.Terrain }
				rp.IgnoreWater = true
				return rp
			end)())
			if hit and hit.Position.Y > w.Y then encalhe += 1 end
		end
		r.vaga = string.format("x %.1f z %.1f", casco.Position.X, casco.Position.Z)
		check("barco " .. id .. ": vaga cabe (fora do píer, sem encalhar)", livre and encalhe == 0, r.vaga .. ", encalhe " .. encalhe)
		-- embarcar e sair. O HRP falso fica SOLTO e ao lado do banco: um HRP ancorado longe puxaria o barco inteiro
		-- para ele pela SeatWeld (o barco sumia da vaga). A vaga é guardada e o barco volta a ela antes da flutuação.
		local pvVaga = b:GetPivot()
		hrp.Anchored = false
		hrp.CFrame = b.Assento.CFrame * CFrame.new(0, 2.5, 0)
		local okE2 = Barcos.embarcar(fake, b, "piloto")
		task.wait(0.3)
		local sentou = b.Assento.Occupant == hum
		local w = b.Assento:FindFirstChild("SeatWeld")
		if w then w:Destroy() end
		hum.Sit = false
		task.wait(0.4)
		local _, onde = Barcos.desembarcar(hum, b)
		local _, dq = Experiencia.pontoNaDoca(areas, hrp.Position, 0)
		local l = casco.CFrame:PointToObjectSpace(hrp.Position)
		local okSaida = (onde == "doca" and dq < 0.05) or (onde == "convés" and math.abs(l.X) < casco.Size.X / 2 and math.abs(l.Z) < casco.Size.Z / 2
			and hrp.Position.Y > Config.AGUA.NIVEL + 2.5)
		r.saida = string.format("%s dq %s l %.2f %.2f %.2f hrpY %.2f caixa %s", tostring(onde), tostring(dq), l.X, l.Y, l.Z, hrp.Position.Y, tostring(casco.Size))
		local pas = b:FindFirstChild("Passageiro")
		local okP = pas and Barcos.embarcar(fake, b, "passageiro", pas)
		task.wait(0.3)
		local sentouP = pas and pas.Occupant == hum
		local wp = pas and pas:FindFirstChild("SeatWeld")
		if wp then wp:Destroy() end
		hum.Sit = false
		local nPass = 0
		for _, x in ipairs(b:GetChildren()) do if x:IsA("Seat") and not x:IsA("VehicleSeat") then nPass += 1 end end
		r.lugares = 1 + nPass
		check("barco " .. id .. ": Embarcar/Sentar e sair (píer ou convés)", okE2 == true and sentou and okSaida and okP == true and sentouP
			and r.lugares == Loja.assentos(it), "piloto " .. tostring(sentou) .. ", passageiro " .. tostring(sentouP) .. ", lugares " .. r.lugares .. ", " .. r.saida)
		-- flutuação: integrador do harness (passo fixo 1/240 s, síncrono) com a força REAL do jogo (ControleBarco.passo,
		-- a mesma função do Barcos.passo) e a massa real; começa 0,6 acima do calado
		task.wait(0.4)
		local Ctrl = require(RS.Shared.ControleBarco)
		local g = workspace.Gravity
		local tOnda = workspace:GetServerTimeNow()
		hrp.Anchored = true
		r.fundoAntes = casco.Position.Y - casco.Size.Y / 2
		b:PivotTo(pvVaga + Vector3.new(0, 0.6, 0))
		local vy, dtI = 0, 1 / 240
		for _ = 1, 240 * 4 do
			casco.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
			Ctrl.passo(b, dtI, 0, 0, tOnda, g)
			vy += (casco.Forca.Force.Y / casco.AssemblyMass - g) * dtI
			b:PivotTo(b:GetPivot() + Vector3.new(0, vy * dtI, 0))
		end
		local baseF = casco.CFrame * CFrame.new(0, -casco.Size.Y / 2, 0)
		local somaA = 0
		for _, o in ipairs(P.PONTOS) do
			local w = baseF * o
			somaA += Terreno.superficie(w.X, w.Z, tOnda) or Config.AGUA.NIVEL
		end
		local fundo = (casco.CFrame * CFrame.new(0, -casco.Size.Y / 2, 0)).Position.Y
		local alvo = somaA / #P.PONTOS - P.CALADO_ALVO -- água média nos pontos (ondas) menos o calado do modelo
		r.flutuacao = { fundoY = fundo, alvo = alvo, vy = vy, massa = casco.AssemblyMass, up = casco.CFrame.UpVector.Y }
		check("barco " .. id .. ": flutua no calado do modelo", fundo == fundo and math.abs(fundo - alvo) < 0.15 and math.abs(vy) < 0.5
			and casco.CFrame.UpVector.Y > 0.9, string.format("fundo %.2f, alvo %.2f, vy %.2f, massa %.1f", fundo, alvo, vy, casco.AssemblyMass))
		Barcos.sair(fake)
		check("barco " .. id .. ": sair remove", Barcos.de(fake) == nil and b.Parent == nil)
		ch:Destroy()
	end
	print("barcos novos: " .. HttpService:JSONEncode(R.barcosNovos))
end)

-- 9. WILD-PEIXES: cada espécie com a SUA malha (ossos, frente -Z, nado move a cauda de lado no eixo do info), brilho dos
-- emissivos, captura forçada de cada espécie pelo servidor (peso na faixa) e anúncio só para Lendário+.
seguro("peixes", function()
	local Pesca = require(RS.Shared.Pesca)
	local NadoPeixe = require(RS.Shared.NadoPeixe)
	local Esquema = require(RS.Shared.Esquema)
	local okP, DP = pcall(function() return SS.Diagnostico:Invoke() end)
	local inf = okP and DP.pesca and DP.pesca.modelos and DP.pesca.modelos.especies or {}
	R.peixes = { moldes = inf, capturas = {} }
	local pastaP = RS.Modelos:FindFirstChild("Peixes")
	for _, e in ipairs(Config.ESPECIES) do
		local molde = pastaP and pastaP:FindFirstChild(e.id)
		local i = inf[e.id] or {}
		check("peixe " .. e.id .. ": malha própria com 7 ossos", molde ~= nil and molde:GetAttribute("Origem") == "malha" and i.ossos == 7,
			tostring(i.origem) .. ", " .. tostring(i.ossos) .. " ossos, " .. tostring(i.motivo))
		if molde then
			local m = molde:Clone()
			m.Parent = workspace
			m:PivotTo(CFrame.new(0, 300, 0))
			local head, tail = m:FindFirstChild("Head", true), m:FindFirstChild("Tail", true)
			local L = molde:GetAttribute("Comprimento") or 1
			local frente = head and tail and head.WorldPosition.Z < tail.WorldPosition.Z
			local ossos = NadoPeixe.ossos(m, NadoPeixe.de(e.id))
			local antes = tail and tail.TransformedWorldCFrame.Position
			local cfg = NadoPeixe.de(e.id)
			NadoPeixe.aplicar(ossos, cfg, 0.25 / cfg.freq, 1.5)
			task.wait()
			local dlt = tail and (tail.TransformedWorldCFrame.Position - antes) or Vector3.zero
			R.peixes.capturas[e.id] = { nado = { math.floor(dlt.X * 1000) / 1000, math.floor(dlt.Y * 1000) / 1000 }, L = L }
			check("peixe " .. e.id .. ": de frente para -Z e o nado move a cauda de lado", frente == true and #ossos == 6
				and math.abs(dlt.X) > 0.003 * L and math.abs(dlt.X) > 5 * math.abs(dlt.Y),
				string.format("frente %s, %d ossos, cauda dx %.3f dy %.3f (L %.2f)", tostring(frente), #ossos, dlt.X, dlt.Y, L))
			if e.visual.brilho then
				check("peixe " .. e.id .. ": brilho emissivo", i.brilho == "textura" or (i.brilho == "neon" and molde.Fish:FindFirstChild("Brilho") ~= nil),
					tostring(i.brilho))
			end
			if e.visual.transparencia then
				check("peixe " .. e.id .. ": corpo translúcido", math.abs(molde.Fish.Transparency - e.visual.transparencia) < 1e-3, molde.Fish.Transparency)
			end
			m:Destroy()
		end
	end
	-- captura forçada de cada espécie (jogador falso no píer, briga com a política boa)
	local g = require(SS.Modules.Doca).geometria()
	local ch = Instance.new("Model")
	ch.Name = "SmokePeixes"
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Anchored = true
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.CFrame = CFrame.new(g.x0, g.topo + 3, g.zCabeca + 1)
	hrp.Parent = ch
	local tool = require(SS.Modules.Vara).criarTool(RS.Modelos.Vara)
	tool.Parent = ch
	ch.Parent = workspace
	local fake = { Name = "SmokePeixes", UserId = -3, Character = ch }
	local PD, S, P, A = H.ctx.pd, H.ctx.pesca, Config.PESCA, H.ctx.anuncios
	PD.setSessao(fake, Esquema.novo())
	local rr = Random.new(4)
	for _, e in ipairs(Config.ESPECIES) do
		local d = PD.get(fake)
		d.peixes = {}
		local an0, vfx0 = A.total, A.vfx
		S.forcarPeixe(fake, Pesca.peixeDe(e, function() return rr:NextNumber() end))
		S.lancar(fake, Vector3.new(0, 0, -1), 0.2)
		for _ = 1, 60 do if S.estado(fake).fase ~= "voo" then break end S.passo(0.05) end
		S.fisgarJa(fake)
		S.passo(0.05)
		S.puxar(fake)
		local n = 0
		while S.estado(fake).fase == "briga" and n < 4000 do
			local b = S.estado(fake).briga
			S.segurar(fake, b.T < (P.VERDE[1] + P.VERDE[2]) / 2)
			S.passo(0.05)
			n += 1
		end
		local _, x = next(d.peixes)
		local cap = R.peixes.capturas[e.id] or {}
		R.peixes.capturas[e.id] = cap
		cap.peso, cap.comp, cap.passos = x and x.p, x and x.c, n
		check("captura " .. e.id .. ": peso na faixa real", x ~= nil and x.e == e.id and x.p >= e.peso[1] and x.p <= e.peso[2] and x.r == e.raridade,
			x and (x.p .. " kg, " .. x.c .. " cm, " .. n .. " passos") or S.estado(fake).fase)
		local lend = e.raridade >= Config.PEIXES.ANUNCIO_MIN
		check("captura " .. e.id .. ": anúncio " .. (lend and "disparou (Lendário+)" or "não disparou"), (A.total - an0 == 1) == lend
			and (A.vfx - vfx0 == 1) == (e.raridade >= Config.PEIXES.VFX_MIN), (A.total - an0) .. " anúncio(s), " .. (A.vfx - vfx0) .. " VFX")
		for _ = 1, math.ceil(P.SEGURA_T / 0.05) + 2 do S.passo(0.05) end
	end
	R.peixes.ultimoAnuncio = A.ultimo
	S.sair(fake)
	ch:Destroy()
	print("peixes: " .. HttpService:JSONEncode(R.peixes.capturas))
end)

-- WILD-TEMPO-ECONOMIA: hora do servidor replicada e avançando, luzes noturnas, lua; preço de venda nas metas
seguro("tempo", function()
	local Tempo = require(RS.Shared.Tempo)
	local Pesca = require(RS.Shared.Pesca)
	local Amb = require(RS.Shared.Ambiente)
	local s0, t0 = workspace:GetAttribute("TempoDia"), workspace:GetServerTimeNow()
	task.wait(2.2)
	local s1, t1 = workspace:GetAttribute("TempoDia"), workspace:GetServerTimeNow()
	local h = workspace:GetAttribute("Hora")
	local anda = type(s0) == "number" and type(s1) == "number" and Tempo.diferenca(s0, s1) or -1
	R.tempo = { s0 = s0, s1 = s1, avancou = anda, hora = h, fase = h and Tempo.fase(h), noite = workspace:GetAttribute("Noite") }
	check("tempo: atributo TempoDia avança com o servidor", anda >= 1.2 and anda <= 3.5, tostring(anda))
	check("tempo: Hora = Tempo.hora(tempo do servidor)", type(h) == "number" and math.abs(((h - Tempo.hora(t1)) + 12) % 24 - 12) < 0.2,
		tostring(h) .. " / " .. Tempo.hora(t1))
	local luzes, certas = 0, 0
	local acesa = Tempo.luzesAcesas(Tempo.hora(t1), Amb.chuva(t1))
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:GetAttribute("LuzNoturna") == true and d:IsA("Light") then
			luzes += 1
			if d.Enabled == acesa then certas += 1 end
		end
	end
	R.tempo.luzes = luzes
	check("tempo: lampiões e luzes das lojas seguem a hora", luzes >= 4 and certas == luzes, certas .. "/" .. luzes .. " acesas=" .. tostring(acesa))
	local ceu = game:GetService("Lighting"):FindFirstChildOfClass("Sky")
	check("tempo: céu com lua", ceu ~= nil and ceu.CelestialBodiesShown == true and ceu.MoonAngularSize > 0)
	local c64 = Pesca.preco({ especie = "carpa", raridade = 1, peso = 6.4 })
	local koi = Pesca.especie("koi_dourada")
	local pk = Pesca.preco({ especie = "koi_dourada", raridade = 5, peso = Pesca.pesoMedio(koi) })
	R.tempo.precos = { carpa64 = c64, koiMedia = pk }
	check("economia: carpa de 6,4 kg vende por 35-60", c64 >= 35 and c64 <= 60, tostring(c64))
	check("economia: koi média (Lendário) 300-800", pk >= 300 and pk <= 800, tostring(pk))
	print("tempo: " .. HttpService:JSONEncode(R.tempo))
end)

-- 10. WILD-REGIAO2: Lago da Névoa. Água real nos pontos e no histograma da bacia (igual ao relevo puro), pousada e cabana
-- em malha, a doca da pousada dá um barco no lago, uma fisgada no lago dá espécie do lago, a rota rio -> lago livre
-- (raycast no Terrain sob a boca da traineira + nada sólido na altura do casco) e Terrain.WaterColor gravável por script.
seguro("lago", function()
	local TL = require(RS.Shared.TerrenoLago)
	local Pesca = require(RS.Shared.Pesca)
	local Esquema = require(RS.Shared.Esquema)
	R.lago = {}
	local pts = TL.pontosAgua(Terreno)
	local n = 0
	for _, p in ipairs(pts) do
		local m = voxel(p)
		if m == Enum.Material.Water then n += 1 else print("lago sem água em " .. tostring(p) .. ": " .. tostring(m)) end
	end
	check("lago: água no estreito e na bacia (" .. #pts .. " pontos)", n == #pts, n)
	local tr = workspace.Terrain
	local agua, pura, div, cols = 0, 0, 0, 0
	for bx = 400, 879, 64 do
		for bz = -192, 191, 64 do
			local reg = Region3.new(Vector3.new(bx, Config.MUNDO.FUNDO_Y, bz), Vector3.new(bx + 64, 40, bz + 64)):ExpandToGrid(4)
			local mats = tr:ReadVoxels(reg, 4)
			for i = 1, mats.Size.X, 2 do
				for k = 1, mats.Size.Z, 2 do
					local temAgua = false
					for j = mats.Size.Y, 1, -1 do if mats[i][j][k] == Enum.Material.Water then temAgua = true break end end
					local hP, _, ag = Terreno.coluna(bx + (i - 0.5) * 4, bz + (k - 0.5) * 4)
					cols += 1
					if temAgua then agua += 1 end
					if ag then pura += 1 end
					-- a beira com menos de meio voxel (2 studs) de água vira chão no WriteVoxels (igual à Região 1: rasoSeco)
					if (ag and ag - hP > 2.5 and not temAgua) or (not ag and temAgua) then div += 1 end
				end
			end
		end
	end
	R.lago.histograma = { colunas = cols, agua = agua, aguaPura = pura, divergentes = div }
	check("lago: histograma real da bacia = relevo puro (água > 2,5 studs e terra)", agua > cols * 0.4 and div <= cols * 0.01, HttpService:JSONEncode(R.lago.histograma))
	local L = workspace:FindFirstChild("Mundo") and workspace.Mundo:FindFirstChild("Lago")
	for _, nome in ipairs({ "Pousada", "Cabana" }) do
		local m = L and L:FindFirstChild(nome)
		local enc = m and m:GetAttribute("Encaixe")
		R.lago[nome] = m and { origem = m:GetAttribute("Origem"), malhas = m:GetAttribute("Malhas"), encaixe = enc } or nil
		check("lago: " .. nome .. " em malha (Open Cloud)", m ~= nil and m:GetAttribute("Origem") == "malha" and (m:GetAttribute("Malhas") or 0) >= 6
			and enc ~= nil and enc < 0.5, m and (tostring(m:GetAttribute("Origem")) .. ", " .. tostring(m:GetAttribute("Malhas")) .. " malhas, encaixe " .. tostring(enc)) or "sem modelo")
	end
	local nev = 0
	for _, d in ipairs(L and L:GetDescendants() or {}) do if d:IsA("ParticleEmitter") and d.Name == "Nevoa" then nev += 1 end end
	check("lago: névoa baixa sobre a água", nev >= 4 and nev <= 12, nev)
	check("lago: placa Lago da Névoa e prompt da doca", L and L:FindFirstChild("PlacaPousada") ~= nil and L:FindFirstChild("PegarBarco", true) ~= nil)
	-- doca da pousada dá barco no lago
	local Lago = require(SS.Modules.Lago)
	local gD = Lago.geometriaDoca()
	local fake = { Name = "SmokeLago", UserId = -7 }
	local ok, b = H.ctx.barcos.pedirNaDoca(fake, gD.vagas, gD.areas)
	local pos = ok and b.PrimaryPart and b.PrimaryPart.Position
	check("lago: a doca da pousada dá um barco no lago", ok == true and pos ~= nil and Pesca.regiaoEm(pos.X, pos.Z) == "misty_lake",
		pos and string.format("%.1f, %.1f, %.1f", pos.X, pos.Y, pos.Z) or tostring(b))
	H.ctx.barcos.sair(fake)
	-- fisgada no lago (sem forçar espécie): a região sai do ponto do lance
	local ch = Instance.new("Model")
	ch.Name = "SmokeLagoPesca"
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Anchored = true
	hrp.Size = Vector3.new(2, 2, 1)
	local c = gD.cabeca
	hrp.CFrame = CFrame.lookAt(Vector3.new(c.x1 - 1, TL.DADOS.DOCA.ALTURA + 3, (c.z0 + c.z1) / 2), Vector3.new(c.x1 + 10, TL.DADOS.DOCA.ALTURA + 3, (c.z0 + c.z1) / 2))
	hrp.Parent = ch
	local tool = require(SS.Modules.Vara).criarTool(RS.Modelos.Vara)
	tool.Parent = ch
	ch.Parent = workspace
	local fk = { Name = "SmokeLagoPesca", UserId = -8, Character = ch }
	local PD, S = H.ctx.pd, H.ctx.pesca
	PD.setSessao(fk, Esquema.novo())
	local okL, ponto = S.lancar(fk, Vector3.new(1, 0, 0), 0.5)
	for _ = 1, 80 do if S.estado(fk).fase ~= "voo" then break end S.passo(0.05) end
	S.fisgarJa(fk)
	S.passo(0.05)
	local px = S.estado(fk).peixe
	local naLago = px and Pesca.pesoRegiao(Pesca.especie(px.especie), "misty_lake") > 0
	R.lago.fisgada = { lancou = okL, ponto = ponto and tostring(ponto), especie = px and px.especie, fase = S.estado(fk).fase }
	check("lago: fisgada no lago dá espécie do lago", naLago == true, HttpService:JSONEncode(R.lago.fisgada))
	S.sair(fk)
	ch:Destroy()
	-- rota rio -> lago livre (traineira: calado 1,4, boca 9,75)
	local P = require(RS.Shared.Loja).paramsBarco("traineira")
	local meia = P.PEGADA.X
	local pT = RaycastParams.new()
	pT.FilterType = Enum.RaycastFilterType.Include
	pT.FilterDescendantsInstances = { tr }
	pT.IgnoreWater = true
	local pO = RaycastParams.new()
	pO.FilterType = Enum.RaycastFilterType.Exclude
	pO.FilterDescendantsInstances = { tr, workspace:FindFirstChild("Barcos") }
	local raso, obst, pior, ondeP, oQue = 0, 0, math.huge, nil, nil
	for _, q in ipairs(TL.rota(Terreno, Config.DOCA.X + 10, 4)) do
		for _, dz in ipairs({ -meia, -meia / 2, 0, meia / 2, meia }) do
			local hit = workspace:Raycast(Vector3.new(q[1], 6, q[2] + dz), Vector3.new(0, -40, 0), pT)
			local fundo = hit and hit.Position.Y or Config.MUNDO.FUNDO_Y
			if -fundo < pior then pior, ondeP = -fundo, q[1] end
			if fundo > -(P.CALADO_ALVO + 0.3) then raso += 1 end
			local o = workspace:Raycast(Vector3.new(q[1], 6, q[2] + dz), Vector3.new(0, -7.5, 0), pO)
			if o and o.Instance.CanCollide then obst += 1 oQue = o.Instance:GetFullName() end
		end
	end
	R.lago.rota = { raso = raso, obstaculos = obst, pior = pior, x = ondeP, oque = oQue }
	check("lago: rota rio -> lago funda para a traineira (raycast real)", raso == 0, string.format("%d pontos rasos, pior fundo %.2f em x=%s", raso, pior, tostring(ondeP)))
	check("lago: rota rio -> lago sem obstáculo na altura do casco", obst == 0, obst .. " " .. tostring(oQue))
	-- cor da água: gravável por script (o Regiao.client tinge no cliente; aqui só a propriedade)
	local antes = tr.WaterColor
	local okW = pcall(function() tr.WaterColor = Color3.fromRGB(34, 70, 74) end)
	local mudou = okW and tr.WaterColor == Color3.fromRGB(34, 70, 74)
	pcall(function() tr.WaterColor = antes end)
	R.lago.corAgua = mudou
	check("lago: Terrain.WaterColor gravável por script (tinge a água no cliente)", mudou == true and tr.WaterColor == antes)
	print("lago: " .. HttpService:JSONEncode(R.lago))
end)

local okD2, D2 = seguro("Diagnostico2", function() return SS.Diagnostico:Invoke() end)
if okD2 and D2 then
	for _, e in ipairs(D2.erros or {}) do if not table.find(R.erros, e) then table.insert(R.erros, e) print("ERRO DEPOIS: " .. e) end end
	check("Diagnostico.erros vazio no fim", #(D2.erros or {}) == 0, #(D2.erros or {}))
end
check("nenhum MessageError no log", #R.log == 0, #R.log > 0 and R.log[1] or nil)
local tudo = #R.harness == 0
for _, c in ipairs(R.checks) do if not c.ok then tudo = false end end
R.ok = tudo
print("SMOKE_JSON " .. HttpService:JSONEncode(R))
return R.ok and 0 or 1
