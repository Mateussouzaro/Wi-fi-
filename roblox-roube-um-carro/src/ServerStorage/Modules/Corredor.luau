-- Corredor (v2, plan-v2 §2): geometria do corredor: 10 faixas/biomas, linha de arremesso, 50 âncoras de ponto, prédios com telhado, poleiros de sniper.
-- CONTRATO do G1.0: Corredor.layout() (puro) e o formato do CorredorHandle; o G1a faz as peças em Corredor.build.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Faixas = require(RS.Shared.Faixas)

local Corredor = {}

--- Layout puro (sem Instances), a partir de Config.CORREDOR/SNIPER, em coordenadas locais do corredor (X = largura,
--- Z = 0 na linha de arremesso). O G1a pode mudar as posições, não o formato.
--- -> { faixas = { [f] = { indice, bioma, z0, z1, pontos = { pontoId } } }, pontos = { [id] = { id, faixa, pos: Vector3 } },
---    telhados = { [k] = { faixa, de, ate, pos: Vector3 } }, linha = { z, largura } }
function Corredor.layout()
	local C = Config.CORREDOR
	local faixas, pontos, telhados = {}, {}, {}
	local id = 0
	for f = 1, C.FAIXAS do
		local z0, z1 = Faixas.intervaloZ(f)
		local n = Faixas.pontos(f)
		local lista = {}
		for k = 1, n do
			id = id + 1
			local x = -C.LARGURA / 2 + C.LARGURA * (k - 0.5) / n
			local z = z0 + C.FAIXA_COMPRIMENTO * (k % 2 == 0 and 0.65 or 0.35)
			pontos[id] = { id = id, faixa = f, pos = Vector3.new(x, 0, z) }
			table.insert(lista, id)
		end
		faixas[f] = { indice = f, bioma = Faixas.bioma(f).id, z0 = z0, z1 = z1, pontos = lista }
	end
	for k, p in ipairs(Config.SNIPER.POLEIROS) do
		local z0, z1 = Faixas.intervaloZ(p.faixa)
		local lado = k % 2 == 0 and 1 or -1
		telhados[k] = { faixa = p.faixa, de = p.de, ate = p.ate, pos = Vector3.new(lado * (C.LARGURA / 2 + 15), 30, (z0 + z1) / 2) }
	end
	return { faixas = faixas, pontos = pontos, telhados = telhados, linha = { z = C.Z0, largura = C.LARGURA } }
end

--- Monta o corredor em `pai` a partir de `origem` (CFrame da linha de arremesso, olhando para +Z).
--- -> CorredorHandle = Corredor.layout() + { model: Model, cf: CFrame, erros = { string } }; pontos[id].cf = CFrame no mundo.
--- STUB (G1.0): só o Model vazio e os CFrames; o G1a faz as peças.
function Corredor.build(pai: Instance, origem: CFrame?)
	local h = Corredor.layout()
	local cf = origem or CFrame.new()
	h.cf = cf
	h.erros = {}
	for _, p in pairs(h.pontos) do p.cf = cf * CFrame.new(p.pos) end
	local m = Instance.new("Model")
	m.Name = "Corredor"
	m.Parent = pai
	h.model = m
	return h
end

return Corredor
