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
	check(mat == "Mud" or mat == "Ground" or mat == "Pebble" or mat == "Sand", "fundo de rio com material de leito (" .. mat .. ")")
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
			if mat == "Rock" or mat == "Slate" then rocha = rocha + 1 elseif mat == "Mud" then lama = lama + 1 elseif mat == "Grass" or mat == "LeafyGrass" then grama = grama + 1 end
		end
	end
end
for x = -400, 400, 40 do
	if T.coluna(x, 320) > 60 then montanha = montanha + 1 end
end
check(rocha > 50 and lama > 50 and grama > 500, string.format("margens: rocha %d, lama %d, grama %d", rocha, lama, grama))
check(montanha >= 12, "montanhas ao fundo (" .. montanha .. " de 21 pontos > 60 studs)")
-- doca na margem de dentro (lama, suave), clareira plana
local zm = T.margemNorte(D.X)
local _, _, _, info = T.coluna(D.X, zm + 2)
check(not info.ladoFora, "margem da doca é a de dentro da curva (lamacenta)")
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
local okC, errC = pcall(Mundo.construir, workspace, { area = { 96, 160, -64, 64 } })
check(okC, "Mundo.construir não grava Terrain.Decoration nem quebra (" .. tostring(errC) .. ")")
local nVox = 0
for _ in pairs(VOXELS) do nVox = nVox + 1 end
check(nVox > 500, "Mundo.construir escreveu o terreno da doca (" .. nVox .. " voxels)")
FIM()
