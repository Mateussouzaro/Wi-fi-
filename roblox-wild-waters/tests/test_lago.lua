-- WILD-REGIAO2: Região 2 "Lago da Névoa" no relevo puro (Shared/TerrenoLago via Shared/Terreno): histograma do lago,
-- rota rio -> lago funda para CADA barco (canal da corredeira 2), região por x E z, costura com o rio, pontos de água.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local T = require(SHARED.Terreno)
local Lago = require(SHARED.TerrenoLago)
local Pesca = require(SHARED.Pesca)
local Loja = require(SHARED.Loja)
local Amb = require(SHARED.Ambiente)
local A, M = Config.AGUA, Config.MUNDO
local LD = Lago.DADOS

-- 1. histograma do lago (bacia 300..1050): água, ilhas, praia, falésia, neve, sem Pebble/Glacier fora do lógico
local hist, agua, fundo, raso, ilha = {}, 0, 0, 0, 0
for x = 300, M.MOLDURA.X1, 8 do
	for z = -M.MOLDURA.Z, M.MOLDURA.Z, 8 do
		local h, mat, ag, inf = T.coluna(x, z)
		check(h == h and h > M.FUNDO_Y and h < 400, "altura válida em " .. x .. "," .. z)
		local nome = ag and "Water" or mat
		hist[nome] = (hist[nome] or 0) + 1
		if ag then
			agua = agua + 1
			if ag - h > 10 then fundo = fundo + 1 elseif ag - h < 3 then raso = raso + 1 end
			check(h < ag, "fundo abaixo da água em " .. x .. "," .. z)
		elseif inf and inf.ilha then ilha = ilha + 1 end
	end
end
local partes = {}
for k, v in pairs(hist) do partes[#partes + 1] = k .. "=" .. v end
table.sort(partes)
print("histograma lago: " .. table.concat(partes, " "))
check(agua > 1900 and agua < 3200, "lago ~500 x 380: colunas de água (" .. agua .. ")")
check(fundo > 600 and raso > 120, "lago com fundo (" .. fundo .. ") e rasos/baías (" .. raso .. ")")
check(ilha > 40, "ilhas em terra (" .. ilha .. " colunas)")
check((hist.Snow or 0) > 20 and (hist.Pebble or 0) > 30 and (hist.Rock or 0) + (hist.Slate or 0) > 100 and (hist.Grass or 0) > 300,
	"neve, praia de pedra, rocha/falésia e campo")
-- 2. pontos de água funda (estreito e lago)
for _, p in ipairs(Lago.pontosAgua(T)) do
	local h, _, ag = T.coluna(p.X, p.Z)
	check(ag == A.NIVEL and ag - h > 4, string.format("água funda em (%d, %.0f): %.1f", p.X, p.Z, ag and ag - h or -1))
end
-- 3. costura rio -> lago: sem degrau de altura na costura e a água continua
local salto = 0
for z = -120, 120, 4 do
	for x = LD.X0 - 4, LD.X0 + LD.BLEND + 4, 2 do salto = math.max(salto, math.abs(T.coluna(x + 2, z) - T.coluna(x, z))) end
end
check(salto < 6, "costura sem degrau (máx " .. string.format("%.2f", salto) .. " studs em 2)")
-- 4. rota rio -> lago para CADA barco: fundo >= calado + folga sob a boca inteira (o canal da corredeira 2 é >= 3,2)
local FOLGA = 0.4
for _, it in ipairs(Loja.lista("barcos")) do
	local P = Loja.paramsBarco(it.id)
	local meia = P.PEGADA.X
	local pior, onde = math.huge, nil
	for _, p in ipairs(Lago.rota(T, Config.DOCA.X + 10, 2)) do
		for _, dz in ipairs({ -meia, -meia / 2, 0, meia / 2, meia }) do
			local h, _, ag = T.coluna(p[1], p[2] + dz)
			local prof = ag and ag - h or -1
			if prof < pior then pior, onde = prof, p[1] end
		end
	end
	check(pior >= P.CALADO_ALVO + FOLGA, string.format("rota rio -> lago livre para %s (calado %.2f, boca/2 %.1f): pior %.2f em x=%s",
		it.id, P.CALADO_ALVO, meia, pior, tostring(onde)))
end
local cmin = math.huge
local c2 = Amb.CORREDEIRAS[2]
for x = c2.x0, c2.x1, 1 do
	local h, _, ag = T.coluna(x, T.centro(x))
	cmin = math.min(cmin, ag - h)
end
check(cmin >= 3.2, "canal da corredeira 2 com >= 3,2 de fundo (" .. string.format("%.2f", cmin) .. ")")
local lados = 0
for x = c2.x0 + 4, c2.x1 - 4, 4 do
	local zc, w = T.centro(x), T.largura(x)
	local h, _, ag = T.coluna(x, zc + w * 0.4)
	if ag and ag - h < 3 then lados = lados + 1 end
end
check(lados >= 4, "corredeira 2 continua rasa nos lados (" .. lados .. " pontos)")
-- 5. região por x E z
check(Pesca.regiaoEm(120, 0) == "rio_esmeralda" and Pesca.regiaoEm(640, 0) == "misty_lake" and Pesca.regiaoEm(700, -150) == "misty_lake",
	"regiaoEm(x, z): rio e lago")
check(Pesca.regiaoEm(200) == "rio_esmeralda" and Pesca.regiaoEm(5000, 0) == Config.REGIAO_PADRAO, "regiaoEm: z opcional e fora do mapa")
check(Config.REGIOES.misty_lake.nome == "Lago da Névoa", "nome mostrado: Lago da Névoa")
local esp = {}
for _, e in ipairs(Config.ESPECIES) do if Pesca.pesoRegiao(e, "misty_lake") > 0 and Pesca.condicaoOk(e, nil) then esp[e.id] = true end end
check(esp.truta and esp.salmao and esp.truta_espectral, "truta, salmão e truta espectral mordem no lago")
local rng = Random.new(5)
local achou = {}
for _ = 1, 400 do
	local r = Pesca.rolarPeixe("misty_lake", function() return rng:NextNumber() end)
	achou[r.especie] = true
	check(esp[r.especie] or r.especie == "peixe_aurora", "mordida no lago dá espécie do lago (" .. tostring(r.especie) .. ")")
end
check(achou.truta and achou.salmao, "rolagem no lago traz truta e salmão")
-- 6. cardumes do lago em água funda e na região do lago
for _, q in ipairs(Config.CARDUMES.ZONAS_LAGO) do
	local h, _, ag = T.coluna(q.x, q.z)
	check(ag and ag - h > 5 and Pesca.regiaoEm(q.x, q.z) == "misty_lake", "zona de cardume do lago em água funda (" .. q.x .. "," .. q.z .. ")")
end
-- 7. pousada e ilha do chalé: chão plano e seco para assentar os modelos (o "raycast" do relevo puro)
local P = LD.POUSADA
local hmin, hmax = math.huge, -math.huge
for dx = -12, 12, 3 do
	for dz = -10, 10, 3 do
		local h, _, ag = T.coluna(P.X + dx, P.Z + dz)
		check(not ag, "pousada em terra")
		hmin, hmax = math.min(hmin, h), math.max(hmax, h)
	end
end
check(hmax - hmin < 1 and math.abs(hmin - P.Y) < 1, string.format("clareira da pousada plana (%.2f..%.2f)", hmin, hmax))
local il = LD.ILHAS[1]
local hi, _, agI, infI = T.coluna(il.x, il.z)
check(not agI and infI.ilha == "chale" and hi > A.NIVEL + 2, "ilha do chalé em terra (h=" .. string.format("%.1f", hi) .. ")")
-- 8. beiral de caminhada na margem norte do estreito
local secos = 0
for x = 330, 380, 10 do
	local zc, w = Lago.estreito(x, T)
	local h, mat, ag = T.coluna(x, zc + w / 2 + 5)
	if not ag and h > A.NIVEL and h < 4 and mat == "Pebble" then secos = secos + 1 end
	local hs = T.coluna(x, zc - w / 2 - 14)
	check(hs > 15, "paredão sul do estreito em x=" .. x .. " (h=" .. string.format("%.1f", hs) .. ")")
end
check(secos == 6, "beiral de caminhada na margem norte do estreito (" .. secos .. "/6)")
-- 9. Mundo escreve o lago (mock do Terrain) com água
local Mundo = require(MODS.Mundo)
for k in pairs(VOXELS) do VOXELS[k] = nil end
local r = Mundo.terreno(workspace.Terrain, { 576, 704, -64, 64 })
check(r.agua > 1000, "Mundo.terreno escreve água no lago (" .. r.agua .. " voxels)")
-- 10. conteúdo (mock sem rede: reserva de Parts), doca com vagas fundas para CADA barco pelo spawner real
local Lago = require(MODS.Lago)
Lago.carregar = function() error("sem rede") end
local BarcoModelo = require(MODS.BarcoModelo)
BarcoModelo.carregar = function() error("sem rede") end
local rL = Lago.construir(workspace)
check(rL.pousada and rL.cabana and rL.origem.pousada == "reserva" and rL.doca.prompt, "pousada, cabana e doca montadas (reserva no mock)")
check(rL.nevoa == Lago.AJUSTES.NEVOA.N, "névoa: " .. tostring(rL.nevoa) .. " emissores sobre a água")
local placaOk = false
for _, d in ipairs(workspace:GetDescendants()) do if d.ClassName == "TextLabel" and d.Text == "Lago da Névoa" then placaOk = true end end
check(placaOk, "placa Lago da Névoa")
local Barcos = require(MODS.Barcos)
local agoraB = 5000
local escolha
Barcos.iniciar({ agora = function() return agoraB end, vagas = {}, areasDoca = {}, barcoEscolhido = function() return escolha end })
for i, it in ipairs(Loja.lista("barcos")) do
	escolha = it.id
	local fk = JOGADOR_FALSO(900 + i)
	local ok, b = Barcos.pedirNaDoca(fk, rL.doca.vagas, rL.doca.areas)
	local pos = ok and b.PrimaryPart.Position
	check(ok and pos.X > LD.DOCA.X0 and Pesca.regiaoEm(pos.X, pos.Z) == "misty_lake",
		"doca da pousada dá o barco " .. it.id .. " no lago (" .. tostring(ok and string.format("%.0f, %.0f", pos.X, pos.Z) or b) .. ")")
	Barcos.sair(fk)
end
FIM()
