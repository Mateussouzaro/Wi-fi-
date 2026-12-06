-- Prints the parts of the Encontro and of the displayed cars as the server builds it on the Clearview City (MapBuilder.buildEncontro and
-- Exposicao.build at MapBuilder.CLEARVIEW_MEET), one JSON object per line, for tests/render_mapa.py.
-- node tests/run_t.js tests/dump_encontro.lua > encontro.txt   (after luau2lua.py and fixture_carros.py)
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
local rs = game:GetService("ReplicatedStorage")
local ss = game:GetService("ServerStorage")
local shared = Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
for _, n in ipairs({ "Palette", "CarCatalog", "CarPaint", "CarGeometry", "ImagensLivro", "Pecas", "PecasCarro", "Aparencia" }) do
	MODULE(shared, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
local models = Instance.new("Folder")
models.Name = "CarModels"
models.Parent = rs
dofile(L .. "carmodels.lua")(models)
local mods = Instance.new("Folder")
mods.Name = "Modules"
mods.Parent = ss
for _, n in ipairs({ "MapBuilder", "Exposicao" }) do
	MODULE(mods, n, L .. "ServerStorage/Modules/" .. n .. ".lua")
end
local MapBuilder = require(mods.MapBuilder)
local Exposicao = require(mods.Exposicao)
local c = MapBuilder.CLEARVIEW_MEET
MapBuilder.buildEncontro(c)
Exposicao.build(c)

local function num(x) return string.format("%.4f", x) end
local function emit(p, grupo)
	local cf = { p.CFrame:GetComponents() }
	local t = {}
	for i = 1, 12 do t[i] = num(cf[i]) end
	local col = p.Color
	print(string.format('{"g":"%s","n":"%s","cf":[%s],"s":[%s,%s,%s],"c":[%d,%d,%d],"t":%s,"neon":%s,"forma":"%s"}',
		grupo, p.Name, table.concat(t, ","), num(p.Size.X), num(p.Size.Y), num(p.Size.Z),
		math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5),
		num(p.Transparency), tostring(p.Material == Enum.Material.Neon),
		p.ClassName == "Part" and tostring(p.Shape):gsub("Enum.PartType.", "") or p.ClassName))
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
print(string.format('{"g":"centro","p":[%s,%s,%s]}', num(c.X), num(c.Y), num(c.Z)))
