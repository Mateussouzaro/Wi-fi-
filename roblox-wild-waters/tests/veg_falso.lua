-- WILD-AMBIENTE: pacotes de malha falsos para Vegetacao no mock (mesma hierarquia do upload real: Model > Model
-- "<nome>_Node" > MeshPart "<nome>", Size = caixa do catálogo). VEG_FALSO(Veg, falhar = { pacote = true }, sem = { nome = true })
MODULE(MODS, "VegetacaoCatalogo", "tests/_lua/ServerStorage/Modules/VegetacaoCatalogo.lua")
CATALOGO = require(MODS.VegetacaoCatalogo)
local ID = { veg_arvores = 11, veg_rochas = 12, veg_margem = 13 }
local NOME = { [11] = "veg_arvores", [12] = "veg_rochas", [13] = "veg_margem" }
function VEG_FALSO(Veg, falhar, sem)
	falhar, sem = falhar or {}, sem or {}
	Veg.idDe = function(p) return ID[p] or 0 end
	Veg.carregar = function(id)
		local pacote = NOME[id]
		if falhar[pacote] then error("HTTP 403 (teste)") end
		local m = Instance.new("Model")
		m.Name = "Wild Waters - " .. pacote
		for nome, info in pairs(CATALOGO) do
			if info.pacote == pacote and not sem[nome] then
				local n = Instance.new("Model")
				n.Name = nome .. "_Node"
				n.Parent = m
				local mp = Instance.new("MeshPart")
				mp.Name = nome
				mp.Size = info.tamanho
				mp.TextureID = "rbxassetid://" .. id
				mp.Parent = n
			end
		end
		return m
	end
	Veg.criarMalha = function(mp, hull)
		local c = mp:Clone()
		c:SetAttribute("Hull", hull)
		return c
	end
end
