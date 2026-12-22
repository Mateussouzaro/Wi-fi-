-- Telas: veste as partes "Tela" do kit que são vidro ou pintura (Story: FACELESS-SISTEMAS). Espelho = vidro escuro que reflete; quadro = a
-- pintura já vem na textura da peça (build.py, assets/modelos/imagens.json) e só recebe uma variação de luz. TV e monitores são do cliente.
local Telas = {}
local Art = require(game:GetService("ReplicatedStorage").Shared.Articulacoes)

--- chamado por Modelos.criar com o modelo já no lugar
function Telas.vestir(m, chave, cf)
	if chave ~= "espelho" and chave ~= "quadro_a" and chave ~= "quadro_b" then return end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and Art.grupo(p.Name) == "Tela" then
			p:SetAttribute("Vestida", true)
			if chave == "espelho" then
				p.Material, p.Color, p.Reflectance = Enum.Material.Glass, Color3.fromRGB(66, 74, 80), 0.32
			else
				local s = p:FindFirstChildOfClass("SurfaceAppearance")
				local n = math.floor(math.abs(cf.X * 3 + cf.Z * 7 + cf.Y)) % 3 -- telas velhas: cada uma escureceu de um jeito
				local cor = ({ Color3.fromRGB(255, 255, 255), Color3.fromRGB(214, 200, 176), Color3.fromRGB(186, 190, 178) })[n + 1]
				if s then s.Color = cor else p.Material, p.Color = Enum.Material.Fabric, Color3.fromRGB(60, 46, 34) end
			end
		end
	end
end

return Telas
