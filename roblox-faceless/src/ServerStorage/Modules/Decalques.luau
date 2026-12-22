-- Decalques: aplica o plano de Shared/Marcas no mundo (Story: FACELESS-SISTEMAS). Cada um é uma folha fina invisível com um Decal na frente;
-- normal e rugosidade são graváveis por script (Content.fromUri). O atributo Nivel deixa o cliente esconder os menos importantes no celular.
local Decalques = {}
local Materiais = require(game:GetService("ReplicatedStorage").Shared.Materiais)
local CollectionService = game:GetService("CollectionService")

local function uri(id) return "rbxassetid://" .. string.format("%.0f", id) end

--- lista = Marcas.planejar(...) -> quantidade criada
function Decalques.aplicar(lista, pasta)
	local n = 0
	for i, m in ipairs(lista) do
		local d = Materiais.decalques[m.chave]
		if d then
			local p = Instance.new("Part")
			p.Name = "Marca_" .. m.chave
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, false, 1
			p.Size = Vector3.new(m.larg, m.alt, 0.05)
			local pos, nor, up = Vector3.new(m.x, m.y, m.z), Vector3.new(m.n[1], m.n[2], m.n[3]), Vector3.new(m.u[1], m.u[2], m.u[3])
			p.CFrame = CFrame.lookAt(pos, pos + nor, up)
			local dc = Instance.new("Decal")
			dc.Face = Enum.NormalId.Front
			dc.Texture = uri(d.cor)
			dc.ZIndex = m.sombra and 0 or 1 + i % 3
			if d.normal then dc.NormalMapContent = Content.fromUri(uri(d.normal)) end
			if d.rugosidade then dc.RoughnessMapContent = Content.fromUri(uri(d.rugosidade)) end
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
