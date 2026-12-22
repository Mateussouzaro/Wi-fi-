-- Telas: veste as partes "Tela" do kit que são vidro ou pintura (Story: FACELESS-SISTEMAS). Espelho = vidro escuro que reflete; quadros =
-- pintura original desenhada em SurfaceGui (retrato com o rosto riscado; o hotel sob a lua). TV e monitores são do cliente (Mundo).
local Telas = {}
local Art = require(game:GetService("ReplicatedStorage").Shared.Articulacoes)
local C = Color3.fromRGB
local PPS = 44

local function bloco(pai, x, y, w, h, cor, o)
	o = o or {}
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.BackgroundColor3, f.BorderSizePixel, f.Rotation = cor, 0, o.giro or 0
	f.BackgroundTransparency = o.transp or 0
	if o.redondo then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(o.redondo, 0)
		c.Parent = f
	end
	if o.ate then
		local g = Instance.new("UIGradient")
		g.Color, g.Rotation = ColorSequence.new(Color3.new(1, 1, 1), o.ate), o.graus or 90
		g.Parent = f
	end
	f.Parent = pai
	return f
end

--- retrato de um antigo hóspede ou empregado; o rosto foi riscado até sumir. n escolhe roupa e fundo
local function retrato(g, n)
	local roupa = ({ C(84, 24, 34), C(62, 70, 46), C(98, 78, 52), C(52, 60, 82) })[n % 4 + 1]
	bloco(g, 0.5, 0.5, 1, 1, ({ C(74, 56, 38), C(58, 52, 40), C(70, 46, 40) })[n % 3 + 1], { ate = C(70, 60, 52) })
	bloco(g, 0.5, 0.42, 0.86, 0.66, C(128, 98, 62), { redondo = 0.5, transp = 0.72 })
	bloco(g, 0.5, 1.02, 0.94, 0.62, roupa, { redondo = 0.42, ate = C(110, 104, 104) })
	bloco(g, 0.5, 0.66, 0.2, 0.2, C(150, 116, 88), { redondo = 0.3 })
	if n % 2 == 0 then
		for i = 0, 3 do for _, x in ipairs({ 0.4, 0.6 }) do bloco(g, x, 0.8 + i * 0.065, 0.04, 0.027, C(206, 168, 84), { redondo = 0.5 }) end end
		bloco(g, 0.5, 0.2, 0.42, 0.1, roupa, { redondo = 0.3 }) -- quepe do uniforme
		bloco(g, 0.5, 0.245, 0.44, 0.022, C(206, 168, 84))
	else
		bloco(g, 0.5, 0.25, 0.5, 0.26, C(48, 34, 26), { redondo = 0.5 })
		bloco(g, 0.5, 0.76, 0.46, 0.07, C(206, 196, 172), { redondo = 0.5 })
	end
	bloco(g, 0.5, 0.42, 0.38, 0.38, C(178, 142, 108), { redondo = 0.5, ate = C(170, 150, 140), graus = 20 })
	for i = 0, 13 do -- riscos
		local h = (i * 37 + n * 13) % 17 / 17
		bloco(g, 0.5 + (h - 0.5) * 0.14, 0.42 + ((i * 53 + n) % 11 / 11 - 0.5) * 0.24, 0.5 + h * 0.12, 0.012 + h * 0.01, i % 4 == 0 and C(206, 190, 160) or C(26, 18, 16), { giro = -62 + (i * 41) % 124 })
	end
end

--- o hotel visto da estrada, janelas acesas; uma delas está vermelha
local function paisagem(g, n)
	bloco(g, 0.5, 0.5, 1, 1, C(56, 70, 92), { ate = C(170, 120, 96) })
	bloco(g, n % 2 == 0 and 0.8 or 0.2, 0.22, 0.09, 0.152, C(224, 214, 184), { redondo = 0.5 })
	bloco(g, 0.24, 0.98, 0.9, 0.62, C(34, 40, 42), { redondo = 0.5 })
	bloco(g, 0.8, 1.02, 0.94, 0.56, C(26, 32, 32), { redondo = 0.5 })
	local x = n % 2 == 0 and 0.42 or 0.56
	bloco(g, x, 0.6, 0.36, 0.4, C(30, 24, 26))
	bloco(g, x, 0.39, 0.4, 0.05, C(22, 18, 20))
	for _, d in ipairs({ -0.13, 0.13 }) do bloco(g, x + d, 0.36, 0.07, 0.16, C(26, 21, 23)) end
	for l = 0, 2 do for c = 0, 5 do
		local acesa = (l * 5 + c * 3 + n) % 4 ~= 0
		bloco(g, x - 0.14 + c * 0.056, 0.48 + l * 0.105, 0.026, 0.056, (l == 1 and c == n % 6) and C(200, 40, 34) or acesa and C(232, 176, 92) or C(20, 18, 22))
	end end
	bloco(g, 0.5, 0.94, 1, 0.16, C(20, 24, 22))
	for i = 0, 5 do bloco(g, 0.05 + i * 0.19, 0.76 + (i % 2) * 0.05, 0.012, 0.36, C(16, 16, 16), { giro = (i * 7) % 9 - 4 }) end
end

local function pintar(p, desenho, n)
	p.Material, p.Color = Enum.Material.Fabric, C(60, 46, 34)
	local s = Instance.new("SurfaceGui")
	s.Name, s.Face, s.LightInfluence, s.SizingMode, s.PixelsPerStud = "Pintura", Enum.NormalId.Front, 1, Enum.SurfaceGuiSizingMode.PixelsPerStud, PPS
	local g = Instance.new("Frame")
	g.Size, g.BackgroundTransparency, g.ClipsDescendants = UDim2.fromScale(1, 1), 1, true
	g.Parent = s
	desenho(g, n)
	s.Parent = p
end

--- chamado por Modelos.criar com o modelo já no lugar
function Telas.vestir(m, chave, cf)
	if chave ~= "espelho" and chave ~= "quadro_a" and chave ~= "quadro_b" then return end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and Art.grupo(p.Name) == "Tela" then
			p:SetAttribute("Vestida", true)
			local n = math.floor(math.abs(cf.X * 3 + cf.Z * 7 + cf.Y))
			if chave == "espelho" then
				p.Material, p.Color, p.Reflectance = Enum.Material.Glass, C(66, 74, 80), 0.32
			else
				pintar(p, chave == "quadro_a" and retrato or paisagem, n)
			end
		end
	end
end

return Telas
