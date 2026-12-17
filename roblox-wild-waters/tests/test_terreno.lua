-- WILD-FATIA: relevo do Rio Esmeralda (Shared/Terreno) e voxels escritos pelo Mundo (mock do Terrain).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local T = require(SHARED.Terreno)
local M, A, D = Config.MUNDO, Config.AGUA, Config.DOCA

-- centro do rio: água no nível, com profundidade
for _, p in ipairs(T.pontosAgua()) do
	local h, mat, agua = T.coluna(p.X, p.Z)
	check(agua == A.NIVEL, "água no centro do rio em x=" .. p.X)
	check(h < A.NIVEL - 2, "rio com fundo > 2 studs em x=" .. p.X .. " (h=" .. h .. ")")
	check(mat == "Mud" or mat == "Ground" or mat == "Pebble" or mat == "Sand" or mat == "Rock", "fundo de rio com material de leito (" .. mat .. ")")
end
-- raso e fundo (tons de profundidade): há trechos de leito raso e poços
local raso, fundo = 0, 0
for x = -230, 290, 4 do
	local zc = T.centro(x)
	for dz = -30, 30, 3 do
		local h, _, agua = T.coluna(x, zc + dz)
		if agua then
			if agua - h < 2.5 then raso = raso + 1 elseif agua - h > 8 then fundo = fundo + 1 end
		end
	end
end
check(raso > 100 and fundo > 100, "rio com partes rasas (" .. raso .. ") e fundas (" .. fundo .. ")")
-- margens: rochosas e lamacentas; morros e montanhas
local rocha, lama, grama, montanha = 0, 0, 0, 0
for x = -280, 280, 6 do
	for z = -200, 200, 6 do
		local h, mat, agua = T.coluna(x, z)
		if not agua then
			if mat == "Rock" or mat == "Slate" then rocha = rocha + 1 elseif mat == "Pebble" or mat == "Sand" then lama = lama + 1 elseif mat == "Grass" or mat == "LeafyGrass" then grama = grama + 1 end
		end
	end
end
for x = -400, 400, 40 do
	if T.coluna(x, 320) > 60 then montanha = montanha + 1 end
end
check(rocha > 50 and lama > 5 and grama > 500, string.format("margens: rocha %d, cascalho %d, grama %d", rocha, lama, grama))
check(montanha >= 12, "montanhas ao fundo (" .. montanha .. " de 21 pontos > 60 studs)")
-- doca na margem de dentro (lama, suave), clareira plana
local zm = T.margemNorte(D.X)
local _, _, _, info = T.coluna(D.X, zm + 2)
check(not info.ladoFora, "margem da doca é a de dentro da curva (suave)")
local hd = T.coluna(D.X, zm + D.TERRA)
check(hd < D.ALTURA and hd > D.ALTURA - 1.5, "chão da clareira logo abaixo do deck (h=" .. hd .. ")")
-- vagas de barco: água com fundo suficiente sob o casco inteiro
local Doca = require(MODS.Doca)
for i, cf in ipairs(Doca.vagas()) do
	local raso = math.huge
	for _, dz in ipairs({ -7, 0, 7 }) do
		for _, dx in ipairs({ -2.6, 2.6 }) do
			local h, _, ag = T.coluna(cf.Position.X + dx, cf.Position.Z + dz)
			raso = math.min(raso, ag and (ag - h) or -1)
		end
	end
	check(raso > Config.BARCO.CALADO + 0.8, "vaga " .. i .. " com água funda o bastante (" .. string.format("%.2f", raso) .. ")")
end
-- cachoeira: poço alto, degrau sem água parada, cunha registrada
check(T.nivel(M.CACHOEIRA.X - 20) == A.NIVEL_ALTO and T.nivel(M.CACHOEIRA.X) == nil and T.nivel(M.CACHOEIRA.X + 20) == A.NIVEL, "níveis da cachoeira")
check(A.NIVEL % 4 == 0 and A.NIVEL_ALTO % 4 == 0, "níveis de água na grade de voxels")
-- ondas: limitadas pela onda visual
local maxo = 0
for i = 0, 200 do maxo = math.max(maxo, math.abs(T.onda(i * 3.1, i * 1.7, i * 0.37))) end
check(maxo <= A.ONDA_TAMANHO / 2 + 1e-9 and maxo > A.ONDA_TAMANHO * 0.2, "onda dentro de ±WaterWaveSize/2 (" .. maxo .. ")")
check(T.superficie(D.X + 200, 900, 0) == nil, "fora do rio não há superfície de água")

-- voxels de verdade num recorte (rio + doca): água no centro, terra na margem, cunha da cachoeira
local Mundo = require(MODS.Mundo)
local x0 = 0
local r = Mundo.terreno(workspace.Terrain, { x0, x0 + 64, -96, 96 })
check(r.blocos >= 3 and r.agua > 0, "Mundo.terreno escreveu blocos (" .. r.blocos .. ") com água (" .. r.agua .. ")")
local zc = T.centro(x0 + 30)
check(VOXEL_EM(Vector3.new(x0 + 30, A.NIVEL - 2, zc)) == "Material.Water", "voxel de água no centro do rio")
check(VOXEL_EM(Vector3.new(x0 + 30, A.NIVEL + 2, zc)) == "Material.Air", "ar acima da água")
local zt = T.margemNorte(x0 + 30) + 40
check(VOXEL_EM(Vector3.new(x0 + 30, T.coluna(x0 + 30, zt) - 3, zt)) ~= "Material.Water", "terra firme na margem")
Mundo.agua(workspace.Terrain)
check(workspace.Terrain.WaterColor == A.COR and workspace.Terrain.WaterWaveSize == A.ONDA_TAMANHO, "propriedades da água no Terrain")
Mundo.cachoeira(workspace.Terrain, workspace)
check(#TERRENO_LOG.cunhas == 1 and TERRENO_LOG.cunhas[1][3] == "Material.Water", "cunha de água da cachoeira")
check(workspace.Cachoeira.Nevoa:FindFirstChild("Nevoa") ~= nil, "névoa de partículas na base")
-- WILD-REGIAO1-FIX (regressão): Mundo.construir num servidor ao vivo não pode gravar Terrain.Decoration (a engine recusa
-- e o resto do passo "mundo" morria antes do WriteVoxels: rio sem terreno no celular). Tem de escrever o terreno.
for k in pairs(VOXELS) do VOXELS[k] = nil end
require(MODS.Doca).construir(workspace)
local okC, errC = pcall(Mundo.construir, workspace, { area = { 96, 160, -64, 64 } })
check(okC, "Mundo.construir não grava Terrain.Decoration nem quebra (" .. tostring(errC) .. ")")
local nVox = 0
for _ in pairs(VOXELS) do nVox = nVox + 1 end
check(nVox > 500, "Mundo.construir escreveu o terreno da doca (" .. nVox .. " voxels)")
-- WILD-REGIAO1-FIX: histograma de materiais da superfície (relevo puro, o mesmo que vira voxel)
local Amb = require(SHARED.Ambiente)
local hist, aguaFora, neveBaixa, terraNoCanal = {}, 0, 0, 0
local beira = { cascalho = 0, total = 0 }
-- WILD-REGIAO2: só o domínio do rio (x < TerrenoLago.DADOS.X0); o lago tem o seu teste (tests/test_lago.lua)
for x = -M.MOLDURA.X, require(SHARED.TerrenoLago).DADOS.X0 - 8, 8 do
	local meia = T.largura(x) / 2
	for z = -M.MOLDURA.Z, M.MOLDURA.Z, 8 do
		local h, mat, agua, inf = T.coluna(x, z)
		local nome = agua and "Water" or mat
		hist[nome] = (hist[nome] or 0) + 1
		local e = math.abs(z - T.centro(x)) - meia
		if agua and e > 12 then aguaFora = aguaFora + 1 end
		if not agua and e < -2 and not inf.degrau then terraNoCanal = terraNoCanal + 1 end
		if mat == "Snow" and h < Amb.NEVE.ALTURA - Amb.NEVE.RUIDO - 1 then neveBaixa = neveBaixa + 1 end
		if not agua and not inf.ladoFora and e >= 0 and e < Amb.MARGEM.CASCALHO and math.abs(x - D.X) > 40 then
			beira.total = beira.total + 1
			if mat == "Pebble" or mat == "Sand" then beira.cascalho = beira.cascalho + 1 end
		end
	end
end
local partes = {}
for k, v in pairs(hist) do partes[#partes + 1] = k .. "=" .. v end
table.sort(partes)
print("histograma: " .. table.concat(partes, " "))
check(aguaFora == 0, "água só no canal do rio (" .. aguaFora .. " colunas de água a > 12 studs da margem)")
check(terraNoCanal == 0, "canal do rio sem terra seca (" .. terraNoCanal .. ")")
check(hist.Glacier == nil and hist.Ice == nil, "nenhum Glacier/Ice")
check((hist.Snow or 0) > 20 and neveBaixa == 0, "neve só nos picos (" .. tostring(hist.Snow) .. " colunas, " .. neveBaixa .. " abaixo da cota)")
check(beira.total >= 8 and beira.cascalho / beira.total > 0.9, string.format("margem de dentro com cascalho/areia na beira (%d/%d)", beira.cascalho, beira.total))
check((hist.Grass or 0) + (hist.LeafyGrass or 0) > (hist.Rock or 0) + (hist.Slate or 0), "mais grama que rocha no mapa")
check(hist.Mud == nil, "sem lama em terra (a lama ficou só no fundo do rio)")
-- leito: claro no raso, escuro no fundo; corredeiras rochosas; prateleira sob o píer até as estacas
local rasoClaro, fundoEscuro, nR, nF = 0, 0, 0, 0
for x = -150, 220, 5 do
	for dz = -30, 30, 2 do
		local h, mat, agua = T.coluna(x, T.centro(x) + dz)
		if agua and T.corredeira(x) == 0 then
			if agua - h < Amb.LEITO.RASO then nR = nR + 1 if mat == "Sand" or mat == "Pebble" or mat == "Rock" or mat == "Slate" then rasoClaro = rasoClaro + 1 end
			elseif agua - h > Amb.LEITO.FUNDO then nF = nF + 1 if mat == "Mud" or mat == "Rock" then fundoEscuro = fundoEscuro + 1 end end
		end
	end
end
check(nR > 20 and rasoClaro == nR and nF > 20 and fundoEscuro >= nF * 0.98, string.format("leito claro no raso (%d/%d) e escuro no fundo (%d/%d)", rasoClaro, nR, fundoEscuro, nF))
local c1 = Amb.CORREDEIRAS[1]
local xm = (c1.x0 + c1.x1) / 2
local _, matC = T.coluna(xm, T.centro(xm))
check(T.profundidade(xm) < 4 and (matC == "Rock" or matC == "Pebble"), "corredeira rasa e rochosa (" .. matC .. ")")
local g = Doca.geometria()
local pior = -math.huge
for _, dx in ipairs({ -D.LARGURA / 2 - 0.3, D.LARGURA / 2 + 0.3 }) do
	for zp = g.borda - 1, g.zCabeca, -2 do pior = math.max(pior, D.POSTE_FUNDO - T.coluna(D.X + dx, zp)) end
end
check(pior < 0, "estacas do píer entram no leito (folga " .. string.format("%.2f", -pior) .. ")")
-- chuva: ciclo determinístico com fase seca e fase de chuva cheia
local C = Amb.CLIMA
check(Amb.chuva(0) == 0 and Amb.chuva(C.CICLO * (C.INICIO + C.FIM) / 2) == 1 and Amb.chuva(C.CICLO * (C.INICIO + C.RAMPA / 2)) > 0
	and Amb.chuva(C.CICLO * (C.INICIO + C.RAMPA / 2)) < 1, "ciclo de chuva com rampa")
-- efeitos da água: espuma nas corredeiras, ondulação nas estacas, borrifo da cachoeira; cores dos materiais
local ef = workspace.Mundo and workspace.Mundo:FindFirstChild("Efeitos")
local nE = 0
for _, d in ipairs(ef and ef:GetDescendants() or {}) do if d.ClassName == "ParticleEmitter" then nE = nE + 1 end end
check(ef ~= nil and nE >= 14 and nE <= 45, "efeitos da água montados (" .. nE .. " emissores)")
check(ef and ef:FindFirstChild("Ondulacao") ~= nil, "ondulação nas estacas do píer")
FIM()
