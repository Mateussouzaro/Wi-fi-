dofile("rbxmock.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
local V = Vector3.new
Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + math.random() * (b - a) end } end }
local Players = game:GetService("Players")
function Players.GetPlayers() return {} end
-- the data: give every object a fake asset id so the whole map is placed
local MD = require(script.MapaDados)
local byId = {}
for i, o in ipairs(MD.OBJETOS) do
	if o.id == "" then o.id = tostring(900000 + i) end
	byId[tonumber(o.id)] = o
end
-- InsertService:LoadAsset imitates the Roblox importer: a model inside the asset with one MeshPart,
-- 1 metre = 1 stud (any unit works, the game rescales), placed with its bounding box at the origin of the glb
local UNIT = 1.0
function INST.LoadAsset(_, id)
	local o = byId[id]
	assert(o, "unknown asset " .. tostring(id))
	local asset = Instance.new("Model")
	local inner = Instance.new("Model")
	inner.Name = "ME " .. o.nome
	inner.Parent = asset
	local mp = Instance.new("MeshPart")
	mp.Size = V(o.max[1] - o.min[1], o.max[2] - o.min[2], o.max[3] - o.min[3]) * UNIT
	mp.CFrame = CFrame.new(V((o.min[1] + o.max[1]) / 2, (o.min[2] + o.max[2]) / 2, (o.min[3] + o.max[3]) / 2) * UNIT + V(50, 20, -30))
	rawget(mp, "_p").TextureID = ""
	mp.Parent = inner
	return asset
end
-- task.spawn runs the function right away (as Roblox does until its first yield)
task.spawn = function(f, ...) f(...) end
dofile("../src/Server.lua")
local T = _G.MagicEraTeste
check(VOXEL_WRITES == 36, "terrain written in 36 chunks (" .. VOXEL_WRITES .. ")")
local nlines = 0
for _ in string.gmatch(MD.PECAS, "[^\n]+") do nlines = nlines + 1 end
check(T.placed == nlines, "every piece placed (" .. T.placed .. "/" .. nlines .. ")")
check(workspace:GetAttribute("MundoPronto") == true and workspace:GetAttribute("MundoProgresso") == 1, "world ready flag")
-- a piece: its pivot is where the map says and its size is the glb size * scale * 3.3
local first = string.match(MD.PECAS, "[^\n]+")
local v = {}
for w in string.gmatch(first, "%S+") do v[#v + 1] = tonumber(w) end
local o = MD.OBJETOS[v[1]]
local found = nil
for _, d in ipairs(workspace.Mundo:GetDescendants()) do
	if d.ClassName == "Model" and d.Name == o.nome then
		local p = d:GetPivot().Position
		if (p - V(v[2], v[3], v[4])).Magnitude < 0.05 then found = d end
	end
end
check(found ~= nil, "first piece at its position (" .. o.nome .. ")")
if found then
	local _, size = found:GetBoundingBox()
	local want = (o.max[2] - o.min[2]) * MD.ESCALA * v[10]
	-- the bounding box of a rotated piece is larger, so compare the part's own size
	local mp = found:FindFirstChildWhichIsA("MeshPart")
	check(math.abs(mp.Size.Y - want) < 0.05 * want + 0.02, "first piece has the right height (" .. string.format("%.2f vs %.2f", mp.Size.Y, want) .. ")")
	-- the glb origin: a vertex at the bottom-centre of the bounding box lies on pivot * (centre, min y, centre)
	local local0 = found:GetPivot():PointToObjectSpace(mp.Position)
	local c = V((o.min[1] + o.max[1]) / 2, (o.min[2] + o.max[2]) / 2, (o.min[3] + o.max[3]) / 2) * MD.ESCALA
	local sx = v[9]
	check((local0 - c * sx).Magnitude < 0.05 * c.Magnitude + 0.05, "mesh centre relative to the origin is kept")
	check(mp.TextureID == "rbxassetid://115522594208213", "palette texture applied when the import has none")
end
-- spawn on the ground
check(T.SPAWN.Y > -20 and T.SPAWN.Y < 20, "spawn on the ground (y=" .. T.SPAWN.Y .. ")")
check(#WARNINGS == 0, "no warnings")
for _, w in ipairs(WARNINGS) do print("  warn: " .. w) end
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
