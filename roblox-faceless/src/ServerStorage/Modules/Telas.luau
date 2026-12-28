-- Telas: veste as partes "Tela" do kit que são vidro ou pintura (Story: FACELESS-SISTEMAS). Espelho = vidro escuro que reflete; quadro = a
-- pintura já vem na textura da peça (build.py, assets/modelos/imagens.json) e só recebe uma variação de luz; janela = a noite lá fora.
-- TV e monitores são do cliente.
local Telas = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Art = require(Shared.Articulacoes)
local Ids = require(Shared.Ids)

-- a vista (tools/modelagem/noite.py) é um panorama de 1024 x 768: cada janela olha para um pedaço dele, e metade delas espelhada
local RECORTES = { 0, 128, 256, 384, 512 }
local function noite(p, cf)
	local id = Ids.imagens and Ids.imagens.noite
	if not id or p:FindFirstChild("Noite") then return end
	local n = math.floor(math.abs(cf.X * 5 + cf.Z * 3 + cf.Y * 2) + 0.5)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.LightInfluence, g.Brightness, g.MaxDistance = "Noite", Enum.NormalId.Front, 0, 1, 140
	g.SizingMode, g.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(256, 384)
	local i = Instance.new("ImageLabel")
	i.Name, i.Size, i.BackgroundColor3, i.BorderSizePixel = "Vista", UDim2.fromScale(1, 1), Color3.fromRGB(16, 20, 28), 0
	i.Image, i.ScaleType = "rbxassetid://" .. string.format("%.0f", id), Enum.ScaleType.Stretch
	local x = RECORTES[n % #RECORTES + 1]
	local espelho = n % 2 == 1
	i.ImageRectOffset, i.ImageRectSize = Vector2.new(espelho and x + 512 or x, 0), Vector2.new(espelho and -512 or 512, 768)
	i.Parent = g
	g.Parent = p
end

Telas.noite = noite

--- chamado por Modelos.criar com o modelo já no lugar
function Telas.vestir(m, chave, cf)
	if chave == "janela" then
		for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and Art.grupo(p.Name) == "LuzVidro" then noite(p, cf) end end
		return
	end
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
