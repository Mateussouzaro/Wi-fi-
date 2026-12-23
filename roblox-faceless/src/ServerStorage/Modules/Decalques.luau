-- Decalques: aplica o plano de Shared/Marcas no mundo (Story: FACELESS-SISTEMAS). Cada um é uma folha fina invisível com um Decal na frente;
-- normal e rugosidade já vêm no molde ServerStorage/Marcas (build.py), porque script de jogo não pode gravá-los. O atributo Nivel deixa o cliente esconder os menos importantes no celular.
local Decalques = {}
local Materiais = require(game:GetService("ReplicatedStorage").Shared.Materiais)
local CollectionService = game:GetService("CollectionService")

local function uri(id) return "rbxassetid://" .. string.format("%.0f", id) end

--- lista = Marcas.planejar(...) -> quantidade criada
function Decalques.aplicar(lista, pasta)
	local n, moldes = 0, game:GetService("ServerStorage"):FindFirstChild("Marcas")
	for i, m in ipairs(lista) do
		local d = Materiais.decalques[m.chave]
		if d then
			local p = Instance.new("Part")
			p.Name = "Marca_" .. m.chave
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, false, 1
			p.Size = Vector3.new(m.larg, m.alt, 0.05)
			local pos, nor, up = Vector3.new(m.x, m.y, m.z), Vector3.new(m.n[1], m.n[2], m.n[3]), Vector3.new(m.u[1], m.u[2], m.u[3])
			p.CFrame = CFrame.lookAt(pos, pos + nor, up)
			local dc = moldes and moldes:FindFirstChild(m.chave)
			if dc then
				dc = dc:Clone()
			else -- sem o arquivo do lugar (testes): só a cor
				dc = Instance.new("Decal")
				dc.Texture = uri(d.cor)
			end
			dc.Name = "Decal"
			dc.Face = Enum.NormalId.Front
			dc.ZIndex = m.sombra and 0 or 1 + i % 3
			dc.Transparency = 1 - (m.forca or 1)
			dc.Parent = p
			p:SetAttribute("Nivel", m.nivel)
			p.Parent = pasta
			CollectionService:AddTag(p, "Marca")
			n = n + 1
		end
	end
	return n
end

return Decalques
