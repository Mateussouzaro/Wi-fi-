-- Prints the parts of the Encontro, of the displayed cars and of the Vitrine VIP as the server builds them on the Clearview
-- City (MapBuilder.buildEncontro, Exposicao.build and Vitrine.build at MapBuilder.CLEARVIEW_MEET), one JSON object per
-- line, for tests/cena_mapa.py and tests/render_mapa.js. A part with a SurfaceGui carries its face and text lines.
-- node tests/run_t.js tests/dump_encontro.lua > encontro.txt   (after luau2lua.py and fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared = Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia", "LojaRobux", "IdsRobux" }) do
	MODULE(shared, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "MapBuilder", "Exposicao", "Vitrine" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end
local MapBuilder = require(mods.MapBuilder)
local Exposicao = require(mods.Exposicao)
local Vitrine = require(mods.Vitrine)
local c = MapBuilder.CLEARVIEW_MEET
MapBuilder.buildEncontro(c)
Exposicao.build(c)
Vitrine.build(c)

local function num(x) return string.format("%.4f", x) end
local function cor(c) return string.format("[%d,%d,%d]", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
-- the text of a SurfaceGui on the part: ,"face":"Left","linhas":[["text",[r,g,b],height fraction],...]
local function letreiro(p)
	local g = p:FindFirstChildOfClass("SurfaceGui")
	if not g then return "" end
	local linhas, labels = {}, {}
	for _, t in ipairs(g:GetChildren()) do
		if t.ClassName == "TextLabel" then table.insert(labels, t) end
	end
	-- top to bottom
	table.sort(labels, function(a, b) return (a.Position and a.Position.Y.Scale or 0) < (b.Position and b.Position.Y.Scale or 0) end)
	for _, t in ipairs(labels) do
		do
			local h = t.Size and t.Size.Y and t.Size.Y.Scale or 1
			table.insert(linhas, string.format('["%s",%s,%s]', tostring(t.Text):gsub('["\\]', ""), cor(t.TextColor3), num(h)))
		end
	end
	return string.format(',"face":"%s","linhas":[%s]', tostring(g.Face):gsub("^.*%.", ""), table.concat(linhas, ","))
end
local function emit(p, grupo)
	local cf = { p.CFrame:GetComponents() }
	local t = {}
	for i = 1, 12 do t[i] = num(cf[i]) end
	local col = p.Color
	print(string.format('{"g":"%s","n":"%s","cf":[%s],"s":[%s,%s,%s],"c":[%d,%d,%d],"t":%s,"neon":%s,"forma":"%s","rf":%s%s}',
		grupo, p.Name, table.concat(t, ","), num(p.Size.X), num(p.Size.Y), num(p.Size.Z),
		math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5),
		num(p.Transparency), tostring(p.Material == Enum.Material.Neon),
		p.ClassName == "Part" and tostring(p.Shape):gsub("Enum.PartType.", "") or p.ClassName, num(p.Reflectance or 0), letreiro(p)))
end
for _, d in ipairs(workspace.PortoSolaris:GetDescendants()) do
	if d:IsA("BasePart") then emit(d, "encontro") end
end
for _, m in ipairs(workspace.Exposicao:GetChildren()) do
	if m:IsA("BasePart") then
		emit(m, "barreira")
	elseif m:IsA("Model") then
		-- the displayed car, part by part (what a player sees: the invisible blocker boxes are left out)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.Transparency < 0.95 then emit(p, "carro") end
		end
	end
end
for _, m in ipairs(workspace.VitrineVIP:GetDescendants()) do
	-- the glass shop and its spinning VIP cars (the invisible barriers around the turntables are left out)
	if m:IsA("BasePart") and m.Transparency < 0.95 then
		local carro = m:FindFirstAncestorOfClass("Model")
		emit(m, carro and "carro" or "vitrine")
	end
end
print(string.format('{"g":"centro","p":[%s,%s,%s]}', num(c.X), num(c.Y), num(c.Z)))
