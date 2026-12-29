-- Renders (WILD-FATIA): monta doca e vegetação no mock e imprime @@JSON@@ { partes, terreno (mapa de altura 4 studs),
-- doca, vagas } para tests/shoot.js. Rode: node tests/run_t.js tests/dump_cena.lua (depois de tests/luau2lua.py).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local T = require(SHARED.Terreno)
local Doca = require(MODS.Doca)
local Veg = require(MODS.Vegetacao)
dofile("tests/veg_falso.lua")
VEG_FALSO(Veg)
local Ids = require(SHARED.Ids)
Ids.imagens = Ids.imagens or {}
Ids.imagens.veg_abeto_b, Ids.imagens.veg_betula_b, Ids.imagens.veg_amieiro_b = 901, 902, 903
local d = Doca.construir(workspace)
Veg.construir(workspace)
-- WILD-REGIAO2: conteúdo do lago (a pousada e a cabana saem do GLB no tests/shoot.js; a reserva de Parts sai daqui)
local Lago = require(MODS.Lago)
Lago.carregar = function() error("sem rede") end
local rL = Lago.construir(workspace)
rL.pousada.Parent = nil
rL.cabana.Parent = nil
-- WILD-AMBIENTE: malhas da vegetação saem numa lista à parte (tests/shoot.js desenha os GLBs) e não como caixas
local malhas = {}
for _, o in ipairs(workspace:GetDescendants()) do
	if o.ClassName == "MeshPart" then
		local c = o.CFrame
		local m = c.m
		table.insert(malhas, string.format('{"n":"%s","s":[%.3f,%.3f,%.3f],"p":[%.3f,%.3f,%.3f],"r":[%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f],"alt":%s}',
			o.Name, o.Size.X, o.Size.Y, o.Size.Z, c.p.X, c.p.Y, c.p.Z, m[1][1], m[1][2], m[1][3], m[2][1], m[2][2], m[2][3], m[3][1], m[3][2], m[3][3],
			o.TextureID:find("90") and "true" or "false"))
	end
end
for _, o in ipairs(workspace:GetDescendants()) do if o.ClassName == "MeshPart" then o.Parent = nil end end
local M = Config.MUNDO
local passo = 4
local hs, ms, ws = {}, {}, {}
local COD = { Grass = 1, LeafyGrass = 2, Mud = 3, Rock = 4, Slate = 5, Sand = 6, Pebble = 7, Ground = 8, Snow = 9 }
-- WILD-REGIAO1-FIX: cores dos materiais vêm de Shared/Ambiente (Pebble = Limestone tingido)
local Amb = require(SHARED.Ambiente)
local coresJ = {}
for nome, cod in pairs(COD) do
	local c = Amb.CORES[Amb.MATERIAL[nome] or nome]
	if c then coresJ[#coresJ + 1] = string.format('"%d":[%.3f,%.3f,%.3f]', cod, c[1] / 255, c[2] / 255, c[3] / 255) end
end
local nx, nz = 0, 0
for x = -M.MOLDURA.X, M.MOLDURA.X1 or M.MOLDURA.X, passo do
	nx = nx + 1
	nz = 0
	for z = -M.MOLDURA.Z, M.MOLDURA.Z, passo do
		nz = nz + 1
		local h, m, ag = T.coluna(x, z)
		hs[#hs + 1] = string.format("%.2f", h)
		ms[#ms + 1] = COD[m] or 4
		ws[#ws + 1] = ag and string.format("%.0f", ag) or "null"
	end
end
local vagas = {}
for _, cf in ipairs(d.vagas) do vagas[#vagas + 1] = string.format("[%.2f,%.2f,%.2f]", cf.Position.X, cf.Position.Y, cf.Position.Z) end
local g = d.geometria
print("@@JSON@@")
print(string.format('{"cores":{%s},"malhas":[%s],"partes":%s,"terreno":{"x0":%d,"z0":%d,"passo":%d,"nx":%d,"nz":%d,"h":[%s],"m":[%s],"w":[%s]},"doca":{"x":%.2f,"borda":%.2f,"zAgua":%.2f,"topo":%.2f},"vagas":[%s],"cachoeira":%.1f,"centro":[%s]}',
	table.concat(coresJ, ","), table.concat(malhas, ","), DUMP(), -M.MOLDURA.X, -M.MOLDURA.Z, passo, nx, nz, table.concat(hs, ","), table.concat(ms, ","), table.concat(ws, ","),
	g.x0, g.borda, g.zAgua, g.topo, table.concat(vagas, ","), M.CACHOEIRA.X,
	(function() local t = {} for x = -420, 420, 10 do t[#t + 1] = string.format("[%d,%.2f]", x, T.centro(x)) end return table.concat(t, ",") end)()))
