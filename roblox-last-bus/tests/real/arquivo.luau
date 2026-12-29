-- LASTBUS-REAL: o arquivo gravado no lugar e a cidade montada pelo motor: texturas, malhas, chão sem buraco, ônibus apoiado, sons e imagens que
-- este jogo pode usar, gravação de verdade no DataStore e a conta de peças por perto (para o celular).
local MS, MKT = game:GetService("MaterialService"), game:GetService("MarketplaceService")
local dormir = OS_DE_VERDADE.dormir
local function primeiros(l, n) return #l .. ": " .. table.concat(l, ", ", 1, math.min(n or 6, #l)) end
check(SS:FindFirstChild("Mapas") and SS.Mapas:FindFirstChild("Regiao1") ~= nil and SS.Mapas:FindFirstChild("Terminal") ~= nil, "mapas no arquivo")

-- arquivo
local Materiais, KitDados = require(SHARED.Materiais), require(SHARED.KitDados)
local ruins, n = {}, 0
for k, m in pairs(Materiais) do
	n += 1
	local v = MS:FindFirstChild(m[2])
	if not v or not v:IsA("MaterialVariant") or v.BaseMaterial ~= Enum.Material[m[1]] then table.insert(ruins, k) end
end
-- os recortados e os de uma malha só (placas, folhas, poças, nuvem) vão no SurfaceAppearance da peça, não aqui
check(n - #ruins >= 40 and not table.find(ruins, "terra") and not table.find(ruins, "asfalto"), n - #ruins .. " materiais do mundo no arquivo; sem variante " .. primeiros(ruins, 12))
local function temMapa(o) return o ~= nil and o.ColorMapContent.SourceType == Enum.ContentSourceType.Uri and #o.ColorMapContent.Uri > 13 end
local semMalha, semTextura, malhas, pecas, dois = {}, {}, 0, 0, 0
local LISOS = { vidro = true, luz = true, liso = true, tela = true }
for chave in pairs(KitDados) do
	local m = SS.Kit:FindFirstChild(chave)
	if not m then table.insert(semMalha, chave) else
		pecas += 1
		for _, p in ipairs(m:GetChildren()) do
			malhas += 1
			if not p:IsA("MeshPart") or p.MeshId == "" then table.insert(semMalha, chave .. "/" .. p.Name) end
			local mat = p.Name:match("^.-__(.+)$") or ""
			mat = mat:match("^(.-)__%x+$") or mat
			if not LISOS[mat] and not temMapa(p:FindFirstChildOfClass("SurfaceAppearance")) then table.insert(semTextura, chave .. "/" .. p.Name) end
			if p.DoubleSided then dois += 1 end
		end
	end
end
check(pecas >= 168 and #semMalha == 0, pecas .. " peças e " .. malhas .. " malhas; sem malha " .. primeiros(semMalha))
check(#semTextura == 0, "toda malha com textura; faltam " .. primeiros(semTextura))
check(dois > 200, "peças vistas dos dois lados: " .. dois)
check(workspace.StreamingEnabled and workspace.StreamingMinRadius == 220 and workspace.StreamingTargetRadius == 720, "só carrega o que está perto")
local SPS, faltam = game:GetService("StarterPlayer").StarterPlayerScripts, {}
for _, x in ipairs({ "Cliente", "Nucleo", "Piloto", "Direcao", "Camera", "Hud", "HudMotorista", "Paineis", "Som", "TornadoVisual", "RbxCharacterSounds" }) do if not SPS:FindFirstChild(x) then table.insert(faltam, x) end end
local ligados = {}
for _, x in ipairs(game:GetService("ServerScriptService"):GetDescendants()) do if x:IsA("Script") and x.Enabled then table.insert(ligados, x.Name) end end
check(#faltam == 0 and #ligados == 1, "scripts do jogo no lugar; faltam " .. primeiros(faltam) .. "; ligam sozinhos " .. primeiros(ligados))

-- cidade inteira montada pelo motor
PALCO.subir({ semente = 7, tudo = true, semPerigos = true })
check(#H.erros == 0, "servidor sobe sem erro " .. (H.erros[1] or ""))
for q = -4, 42 do Mapa.monta(q) end
ANDAR(0.5)
local pior, onde, conferidas, fora = 0, "", 0, {}
for _, m in ipairs(workspace.Mapa:GetDescendants()) do
	local molde = m:IsA("Model") and SS.Kit:FindFirstChild(m.Name)
	if molde then
		local pivo = m:GetPivot()
		for _, p in ipairs(m:GetChildren()) do
			local q = p:IsA("MeshPart") and molde:FindFirstChild(p.Name)
			if q then
				conferidas += 1
				local d = (pivo:PointToObjectSpace(p.Position) - q.Position).Magnitude + (p.Size - q.Size).Magnitude
				if d > pior then pior, onde = d, m.Name .. "/" .. p.Name end
			end
		end
	end
end
check(conferidas > 3000 and pior < 0.02, string.format("cada malha no lugar certo da peça: %d malhas, pior erro %.3f %s", conferidas, pior, onde))

-- chão: olhando de cima, em toda a largura das duas ruas, sempre há onde pisar
local raios, buracos = 0, {}
for _, lado in ipairs({ "A", "B" }) do
	for s = -18, 4060, 6 do
		local x, z, rumo = Rota.ponto(s, lado)
		local r = math.rad(rumo)
		for d = -26, 26, 4 do
			local px, pz = x - math.sin(r) * d, z + math.cos(r) * d
			raios += 1
			local toca = workspace:Raycast(Vector3.new(px, 9, pz), Vector3.new(0, -14, 0), Onibus.raios)
			if not toca or toca.Position.Y < -0.6 then table.insert(buracos, string.format("%s s%d d%d", lado, s, d)) end
		end
	end
	ANDAR(0.02)
end
check(raios > 18000 and #buracos == 0, raios .. " raios para o chão; buracos " .. primeiros(buracos))

-- paredes invisíveis dos lados: o motor corta em 2048 calado, e aí sobrava um vão
local cortadas, paredes = {}, 0
for _, p in ipairs(workspace:GetDescendants()) do
	if p:IsA("BasePart") and p.CanCollide and p.Transparency == 1 and p.Size.Y > 30 then
		paredes += 1
		if math.max(p.Size.X, p.Size.Z) >= 2047.9 then table.insert(cortadas, p.Name) end
	end
end
check(paredes > 0 and #cortadas == 0, paredes .. " paredes invisíveis; no tamanho máximo do motor " .. primeiros(cortadas))

-- ônibus: tamanho, massa e rodas no chão
local cf, tam = Onibus.modelo:GetBoundingBox()
R.onibus = { tam = { tam.X, tam.Y, tam.Z }, partes = #Onibus.modelo:GetDescendants() }
check(math.max(tam.X, tam.Z) > 44 and math.max(tam.X, tam.Z) < 50 and tam.Y > 9.5 and tam.Y < 16, string.format("tamanho do ônibus montado %.1f x %.1f x %.1f", tam.X, tam.Y, tam.Z))
local c = Onibus.chassi
c.Anchored = false -- parado ele fica preso, e a massa de um conjunto preso é infinita
local esperada = c.Size.X * c.Size.Y * c.Size.Z * Config.ONIBUS.DENSIDADE
check(math.abs(c.AssemblyMass / esperada - 1) < 0.1, string.format("massa do conjunto %.0f, a do simulador é %.0f", c.AssemblyMass, esperada))
check(c.AssemblyRootPart == c, "quem manda no conjunto é o chassi")
c.Anchored = true
local baixo, qual = math.huge, ""
for _, p in ipairs(Onibus.modelo.Rodas:GetDescendants()) do
	if p:IsA("BasePart") then
		local y = p.Position.Y - (math.abs(p.CFrame.RightVector.Y) * p.Size.X + math.abs(p.CFrame.UpVector.Y) * p.Size.Y + math.abs(p.CFrame.LookVector.Y) * p.Size.Z) / 2
		if y < baixo then baixo, qual = y, p.Name end
	end
end
check(math.abs(baixo) < 0.25, string.format("pneus apoiados no asfalto: %.2f (%s)", baixo, qual))
check(#BATENDO(SOLIDOS(false)) == 0, "o ônibus nasce sem encostar em nada")

-- peças por perto, para o celular: o que carrega sempre (220) e o alvo (720)
R.pecas = {}
local todas = {}
for _, p in ipairs(workspace:GetDescendants()) do if p:IsA("BasePart") and p.Transparency < 1 then table.insert(todas, p) end end
for nome, p in pairs({ rodoviaria = { 0, 0, 60 }, posto = { 1815, 0, -160 }, mercado = { 1814, 0, 300 }, rua = { 1000, 0, -100 }, tunel = { 3900, 0, 0 } }) do
	local o, a, b = Vector3.new(p[1], p[2], p[3]), 0, 0
	for _, q in ipairs(todas) do
		local d = (q.Position - o).Magnitude
		if d < 220 then a += 1 end
		if d < 720 then b += 1 end
	end
	R.pecas[nome] = { a, b }
end
R.pecas.total = #todas

-- sons e imagens: existem, são do tipo certo e estão liberados
local lista, feitos, negados = {}, 0, {}
for nome, d in pairs(require(SHARED.Sons)) do for _, id in ipairs(d.ids) do lista[id] = { nome, 3 } end end
for nome, id in pairs(require(SHARED.Ids).imagens) do lista[id] = { nome, 1 } end
local total = 0
for id, q in pairs(lista) do
	total += 1
	OS_DE_VERDADE.solta(function()
		for vez = 1, 3 do
			local ok, i = pcall(function() return MKT:GetProductInfoAsync(id) end)
			if ok then
				if i.AssetTypeId ~= q[2] and not (q[2] == 1 and i.AssetTypeId == 13) then table.insert(negados, q[1] .. " tipo " .. tostring(i.AssetTypeId)) end
				break
			elseif vez == 3 then table.insert(negados, q[1] .. " " .. tostring(i):sub(1, 60)) end
			dormir(1)
		end
		feitos += 1
	end)
end
local limite = OS_DE_VERDADE.relogio() + 60
while feitos < total and OS_DE_VERDADE.relogio() < limite do dormir(0.2) end
check(feitos == total and total > 60 and #negados == 0, total .. " sons e imagens conferidos (" .. feitos .. " responderam); com problema " .. primeiros(negados))

-- gravação de verdade, numa loja só de teste
local S = require(MODS.Salvamento)
local loja = game:GetService("DataStoreService"):GetDataStore("LastBusTeste_v1")
S.loja, S.espera = loja, dormir
local eu = { UserId = 990000001 }
pcall(function() loja:RemoveAsync("j_990000001") end)
local function espera(f)
	local fim = OS_DE_VERDADE.relogio() + 20
	while not f() and OS_DE_VERDADE.relogio() < fim do dormir(0.2) end
	return f()
end
local veio
S.carrega(eu, function(d) veio = d end)
check(espera(function() return veio ~= nil end) and veio.xp == 0, "quem nunca jogou começa do zero")
S.soma(eu, { xp = 120, viagens = 1, km = 10, prof = "medico" })
check(espera(function() local d = loja:GetAsync("j_990000001") return d ~= nil and d.xp == 120 end), "grava a viagem no DataStore")
S.soma(eu, { xp = 30, chegadas = 1 })
S.sai(eu)
veio = nil
S.carrega(eu, function(d) veio = d end)
check(espera(function() return veio ~= nil end) and veio.xp == 150 and veio.viagens == 1 and veio.chegadas == 1 and veio.prof == "medico", "ao voltar, tudo somado uma vez só: " .. tostring(veio and veio.xp))
S.sai(eu)
pcall(function() loja:RemoveAsync("j_990000001") end)
S.loja = nil
FIM()
