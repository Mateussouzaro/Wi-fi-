-- NOITE SEM NATAL: chão da Vila do Natal (Story: NOITE-FATIA). Escreve o Terrain PRIMEIRO (lição do Wild Waters: um erro
-- depois não pode deixar o mapa sem chão), em blocos de 32x32 colunas a partir de Shared/Terreno, depois as cores dos
-- materiais, as paredes invisíveis do limite e a cerca. Nunca grava Terrain.Decoration (só o arquivo do lugar pode).
local Mundo = {}
local RS = game:GetService("ReplicatedStorage")
local Terreno = require(RS.Shared.Terreno)
local Config = require(RS.Shared.Config)
local Mapa = require(RS.Shared.Mapa)

Mundo.BLOCO = 32
Mundo.CAMADAS = 6 -- y de -8 a +16

--- area = { x0, x1, z0, z1 } (padrão: mapa + floresta). -> { colunas, voxels, escritas }
function Mundo.terreno(terrain, area, esperar)
	local C = Config.MUNDO
	local res = Terreno.RES
	area = area or { C.X[1] - C.BORDA_FLORESTA, C.X[2] + C.BORDA_FLORESTA, C.Z[1] - C.BORDA_FLORESTA, C.Z[2] + C.BORDA_FLORESTA }
	local i0, i1 = math.floor(area[1] / res), math.floor(area[2] / res) - 1
	local k0, k1 = math.floor(area[3] / res), math.floor(area[4] / res) - 1
	local ny = Mundo.CAMADAS
	local y0 = Terreno.BASE
	local info = { colunas = 0, voxels = 0, escritas = 0, materiais = {} }
	local M = Enum.Material
	for bi = i0, i1, Mundo.BLOCO do
		for bk = k0, k1, Mundo.BLOCO do
			local ni = math.min(Mundo.BLOCO, i1 - bi + 1)
			local nk = math.min(Mundo.BLOCO, k1 - bk + 1)
			local mats, occ = {}, {}
			for a = 1, ni do
				mats[a], occ[a] = {}, {}
				for j = 1, ny do mats[a][j], occ[a][j] = {}, {} end
				for b = 1, nk do
					local x = (bi + a - 1) * res + res / 2
					local z = (bk + b - 1) * res + res / 2
					local h, nome = Terreno.coluna(x, z)
					info.colunas += 1
					info.materiais[nome] = (info.materiais[nome] or 0) + 1
					local topo = M[nome]
					for j = 1, ny do
						local base = y0 + (j - 1) * res
						local o = math.clamp((h - base) / res, 0, 1)
						if o > 0 then
							mats[a][j][b] = (h - base) <= res * 1.5 and topo or (nome == "Snow" and M.Snow or M.Ground)
							occ[a][j][b] = o
							info.voxels += 1
						else
							mats[a][j][b] = M.Air
							occ[a][j][b] = 0
						end
					end
				end
			end
			local min = Vector3.new(bi * res, y0, bk * res)
			terrain:WriteVoxels(Region3.new(min, min + Vector3.new(ni * res, ny * res, nk * res)), res, mats, occ)
			info.escritas += 1
			if esperar then esperar() end
		end
	end
	for nome, cor in pairs(Terreno.CORES) do
		local ok, err = pcall(function() terrain:SetMaterialColor(M[nome], Color3.fromRGB(cor[1], cor[2], cor[3])) end)
		if not ok then warn("[Mundo] cor " .. nome .. ": " .. tostring(err)) end
	end
	return info
end

local function parte(pai, nome, tam, cf, props)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = pai
	return p
end
Mundo.parte = parte

--- paredes invisíveis no limite + barreira do saguão (só para quem não está na rodada)
function Mundo.limites(raiz)
	local C = Config.MUNDO
	local pasta = Instance.new("Folder")
	pasta.Name = "Limites"
	pasta.Parent = raiz
	local h = C.ALTURA_PAREDE
	local cx, cz = (C.X[1] + C.X[2]) / 2, (C.Z[1] + C.Z[2]) / 2
	local lx, lz = C.X[2] - C.X[1], C.Z[2] - C.Z[1]
	local inv = { Transparency = 1, CanQuery = false, CastShadow = false }
	parte(pasta, "Oeste", Vector3.new(4, h, lz + 8), CFrame.new(C.X[1] - 2, h / 2 - 4, cz), inv)
	parte(pasta, "Leste", Vector3.new(4, h, lz + 8), CFrame.new(C.X[2] + 2, h / 2 - 4, cz), inv)
	parte(pasta, "Norte", Vector3.new(lx + 8, h, 4), CFrame.new(cx, h / 2 - 4, C.Z[1] - 2), inv)
	parte(pasta, "Sul", Vector3.new(lx + 8, h, 4), CFrame.new(cx, h / 2 - 4, C.Z[2] + 2), inv)
	local S = Mapa.SAGUAO
	local barreira = parte(pasta, "BarreiraSaguao", Vector3.new(S.area[2] - S.area[1] + 40, 30, 2), CFrame.new(0, 13, S.barreira_z), inv)
	barreira.CollisionGroup = "Barreira"
	return { pasta = pasta, barreira = barreira }
end

--- cerca ao longo do limite (malha vila_cerca; reserva de Parts) -> número de segmentos
function Mundo.cerca(raiz, Modelos)
	local C = Config.MUNDO
	local pasta = Instance.new("Folder")
	pasta.Name = "Cerca"
	pasta.Parent = raiz
	local passo = 8.4
	local n = 0
	local function segmento(x, z, yaw)
		n += 1
		local cf = CFrame.new(x, 0.6, z) * CFrame.Angles(0, yaw + (n % 3 == 0 and 0.04 or -0.02), math.sin(n * 1.7) * 0.03)
		local m = Modelos and Modelos.colocar("vila_cerca", cf, pasta, "Cerca")
		if m then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then d.CanCollide, d.CanQuery, d.CanTouch = false, false, false end
			end
		else
			local madeira = { Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(92, 70, 56), CanCollide = false, CanQuery = false }
			parte(pasta, "Ripa", Vector3.new(passo, 0.5, 0.3), cf * CFrame.new(0, 3.4, 0), madeira)
			parte(pasta, "Ripa", Vector3.new(passo, 0.5, 0.3), cf * CFrame.new(0, 1.6, 0), madeira)
			parte(pasta, "Poste", Vector3.new(0.6, 5, 0.6), cf * CFrame.new(-passo / 2, 2.2, 0), madeira)
		end
	end
	local x0, x1, z0, z1 = C.X[1] + 3, C.X[2] - 3, C.Z[1] + 3, C.Z[2] - 3
	for x = x0 + passo / 2, x1, passo do
		segmento(x, z0, 0)
		segmento(x, z1, math.pi)
	end
	for z = z0 + passo / 2, z1, passo do
		segmento(x0, z, math.pi / 2)
		segmento(x1, z, -math.pi / 2)
	end
	return n
end

return Mundo
