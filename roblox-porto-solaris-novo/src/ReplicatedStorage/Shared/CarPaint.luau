-- Pintura dos carros do pacote (ReplicatedStorage.CarModels), usada pelo servidor (carro na rua, exposição)
-- e pelo cliente (prévia no livro e na loja).
-- As peças de pintura são achadas pela mesma regra do outro Porto Solaris: peças com "paint" no nome (ou numa
-- pasta "paint", ou com SurfaceAppearance "paint"), ou "Color"; sem nenhuma, a cor que cobre mais área da
-- carroceria. Os aros são as peças claras das rodas que não são de borracha.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(script.Parent.Palette)

local CarPaint = {}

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

-- Aplica a pintura do jogador (índices da Palette) num carro do pacote. Peça sem cor escolhida fica original.
function CarPaint.apply(model: Model, custom)
	local function pick(slot: string): Color3?
		local i = custom and custom[slot]
		local entry = i and Palette.colors[i]
		return entry and entry.color or nil
	end
	local body, rim = pick("body"), pick("rim")
	if not body and not rim then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local c = (d:GetAttribute("Pintura") and body) or (d:GetAttribute("Aro") and rim) or nil
			if c then
				d.Color = c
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
