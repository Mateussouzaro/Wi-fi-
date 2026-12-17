-- Pintura dos carros do pacote (ReplicatedStorage.CarModels), usada pelo servidor (carro na rua, exposição)
-- e pelo cliente (prévia no livro e na loja).
-- As peças de pintura são achadas pela mesma regra do outro Porto Solaris: peças com "paint" no nome (ou numa
-- pasta "paint", ou com SurfaceAppearance "paint"), ou "Color"; sem nenhuma, a cor que cobre mais área da
-- carroceria. Os aros são as peças claras das rodas que não são de borracha. Nos modelos em que essa regra erra,
-- CarPaint.PINTURA_MODELO diz pelo nome quais peças são a pintura.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(script.Parent.Palette)

local CarPaint = {}

-- Acabamentos de pintura (as Edições VIP vêm de fábrica com um): material e reflexo das peças pintadas, além da
-- cor. Dado para afinar olhando o jogo. Nas peças com SurfaceAppearance o reflexo não aparece: só a cor muda.
CarPaint.ACABAMENTOS = {
	cromo = { material = Enum.Material.SmoothPlastic, reflectance = 0.6 },
	ouro = { material = Enum.Material.SmoothPlastic, reflectance = 0.35 },
}

-- Modelo -> padrões (Lua) dos nomes das peças de pintura, no lugar da regra geral:
--   Sora GT: a carroceria verde é de Metal e não tem "paint" no nome; a regra geral pintava o interior e os frisos.
--   Brava Charger Wide: só as peças "COLOR"; as malhas cinzentas com textura têm a mesma cor e não são pintura.
CarPaint.PINTURA_MODELO = {
	["Sora GT"] = { "^SUPRA_BODY0[1-6]_", "^toyota_supra_front_spoiler" },
	["Brava Charger Wide"] = { "^COLOR$" },
}

local SKIP = { [Enum.Material.Glass] = true, [Enum.Material.Neon] = true, [Enum.Material.ForceField] = true }
local TIRE = { [Enum.Material.Rubber] = true, [Enum.Material.Fabric] = true }
local WHEELS = { "FL", "FR", "RL", "RR" }

local function colorKey(c: Color3): number
	return math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)
end

local function luminance(c: Color3): number
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end

local function namedPaint(part: BasePart, model: Instance): boolean
	local n = string.lower(part.Name)
	if string.find(n, "paint", 1, true) or n == "color" or n == "cor" then
		return true
	end
	local p = part.Parent
	while p and p ~= model do
		if string.find(string.lower(p.Name), "paint", 1, true) then
			return true
		end
		p = p.Parent
	end
	local sa = part:FindFirstChildOfClass("SurfaceAppearance")
	return sa ~= nil and string.find(string.lower(sa.Name), "paint", 1, true) ~= nil
end

-- A regra geral: peças com "paint" no nome (ou na pasta, ou no SurfaceAppearance) ou "Color", e as da mesma cor;
-- sem nenhuma, a cor que cobre mais área da carroceria.
local function marcarPelaCor(model: Model, body: Instance)
	local all, named = {}, {}
	local areaByColor, namedArea = {}, {}
	for _, d in body:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 and not SKIP[d.Material] then
			local s = d.Size
			local area = s.X * s.Y + s.Y * s.Z + s.X * s.Z
			local k = colorKey(d.Color)
			table.insert(all, { p = d, k = k })
			areaByColor[k] = (areaByColor[k] or 0) + area
			if namedPaint(d, model) then
				named[d] = true
				namedArea[k] = (namedArea[k] or 0) + area
			end
		end
	end
	local nk, na = nil, 0
	for k, a in namedArea do
		if a > na then
			nk, na = k, a
		end
	end
	local dk, da = nil, 0
	for k, a in areaByColor do
		if a > da then
			dk, da = k, a
		end
	end
	for _, e in all do
		if named[e.p] or (nk ~= nil and e.k == nk) or (dk ~= nil and e.k == dk and (nk == nil or na < da * 0.1)) then
			e.p:SetAttribute("Pintura", true)
		end
	end
end

-- Marca as peças uma vez por modelo (atributos "Pintura" e "Aro"); os clones herdam as marcas.
function CarPaint.mark(model: Model)
	if model:GetAttribute("PinturaMarcada") then
		return
	end
	model:SetAttribute("PinturaMarcada", true)
	local body = model:FindFirstChild("Carroceria")
	if not body then
		return
	end
	local regra = CarPaint.PINTURA_MODELO[model.Name]
	if regra then
		for _, d in body:GetDescendants() do
			if d:IsA("BasePart") then
				for _, padrao in regra do
					if string.find(d.Name, padrao) then
						d:SetAttribute("Pintura", true)
						break
					end
				end
			end
		end
	else
		marcarPelaCor(model, body)
	end
	local rims = 0
	for _, t in WHEELS do
		local roda = model:FindFirstChild("Roda_" .. t)
		if roda then
			for _, d in roda:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.5 and not TIRE[d.Material] and not SKIP[d.Material] and luminance(d.Color) > 0.35 then
					d:SetAttribute("Aro", true)
					rims += 1
				end
			end
		end
	end
	model:SetAttribute("TemAro", rims > 0)
end

-- O modelo do pacote deste carro (já marcado), ou nil se o carro usa o modelo de blocos.
function CarPaint.template(def): Model?
	local folder = def and def.model and ReplicatedStorage:FindFirstChild("CarModels")
	local m = folder and folder:FindFirstChild(def.model)
	if m and m:IsA("Model") then
		CarPaint.mark(m)
		return m
	end
	return nil
end

-- Peças que o jogador pode pintar neste carro.
function CarPaint.slots(def): { string }
	local tpl = CarPaint.template(def)
	if not tpl then
		return Palette.SLOTS
	end
	if tpl:GetAttribute("TemAro") then
		return { "body", "rim" }
	end
	return { "body" }
end

-- Põe ou tira o acabamento de uma peça. O material e o reflexo de fábrica ficam guardados na própria peça
-- (atributos MatOriginal e RefOriginal) e voltam quando ela é pintada com uma cor comum.
local function acabar(p: BasePart, acabamento: string?)
	local a = acabamento and CarPaint.ACABAMENTOS[acabamento]
	if a then
		if p:GetAttribute("MatOriginal") == nil then
			p:SetAttribute("MatOriginal", tostring(p.Material))
			p:SetAttribute("RefOriginal", p.Reflectance or 0)
		end
		p.Material = a.material
		p.Reflectance = a.reflectance
	elseif p:GetAttribute("MatOriginal") ~= nil then
		local nome = string.match(p:GetAttribute("MatOriginal"), "([^%.]+)$")
		p.Material = (Enum.Material :: any)[nome]
		p.Reflectance = p:GetAttribute("RefOriginal") or 0
		p:SetAttribute("MatOriginal", nil)
		p:SetAttribute("RefOriginal", nil)
	end
end

-- Aplica a pintura do jogador (índices da Palette) num carro do pacote. Peça sem cor escolhida fica original, ou
-- com a pintura de fábrica do carro (def.acabamento[slot], na cor def.color: as Edições VIP).
function CarPaint.apply(model: Model, custom, def: any?)
	local function pick(slot: string): (Color3?, string?)
		local i = custom and custom[slot]
		local entry = i and Palette.colors[i]
		if entry then
			return entry.color, entry.acabamento
		end
		local fabrica = def and def.acabamento and def.acabamento[slot]
		if fabrica then
			return def.color, fabrica
		end
		return nil, nil
	end
	local body, acBody = pick("body")
	local rim, acRim = pick("rim")
	if not body and not rim then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local c, ac = nil, nil
			if d:GetAttribute("Pintura") and body then
				c, ac = body, acBody
			elseif d:GetAttribute("Aro") and rim then
				c, ac = rim, acRim
			end
			if c then
				d.Color = c
				acabar(d, ac)
				local sa = d:FindFirstChildOfClass("SurfaceAppearance")
				if sa then
					pcall(function()
						(sa :: any).Color = c
					end)
				end
			end
		end
	end
end

return CarPaint
