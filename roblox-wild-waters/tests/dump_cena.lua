-- Renders (WILD-FATIA): monta doca e vegetação no mock e imprime @@JSON@@ { partes, terreno (mapa de altura 4 studs),
-- doca, vagas } para tests/shoot.js. Rode: node tests/run_t.js tests/dump_cena.lua (depois de tests/luau2lua.py).
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local T = require(SHARED.Terreno)
local Doca = require(MODS.Doca)
local Veg = require(MODS.Vegetacao)
local d = Doca.construir(workspace)
Veg.construir(workspace)
local M = Config.MUNDO
local passo = 4
local hs, ms, ws = {}, {}, {}
local COD = { Grass = 1, LeafyGrass = 2, Mud = 3, Rock = 4, Slate = 5, Sand = 6, Pebble = 7, Ground = 8 }
local nx, nz = 0, 0
for x = -M.MOLDURA.X, M.MOLDURA.X, passo do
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
print(string.format('{"partes":%s,"terreno":{"x0":%d,"z0":%d,"passo":%d,"nx":%d,"nz":%d,"h":[%s],"m":[%s],"w":[%s]},"doca":{"x":%.2f,"borda":%.2f,"zAgua":%.2f,"topo":%.2f},"vagas":[%s],"cachoeira":%.1f,"centro":[%s]}',
	DUMP(), -M.MOLDURA.X, -M.MOLDURA.Z, passo, nx, nz, table.concat(hs, ","), table.concat(ms, ","), table.concat(ws, ","),
	g.x0, g.borda, g.zAgua, g.topo, table.concat(vagas, ","), M.CACHOEIRA.X,
	(function() local t = {} for x = -420, 420, 10 do t[#t + 1] = string.format("[%d,%.2f]", x, T.centro(x)) end return table.concat(t, ",") end)()))
