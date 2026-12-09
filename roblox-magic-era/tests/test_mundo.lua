dofile("rbxmock.lua")
dofile("rbxmock_jogo.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
local V = Vector3.new
Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + math.random() * (b - a) end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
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
-- the Giant Skull: 3 meshes in units of 10 per skull unit, as tools/gen_cranio.py exports them
local CV = require(game:GetService("ReplicatedStorage").Config).VALE
local CRANIO_PECAS = {
	{ "Corpo", { -2.03, -1.57, -1.26 }, { 2.05, 1.25, 1.09 } },
	{ "ChifreE", { -2.0, 0.2, -0.4 }, { -0.5, 2.28, 0.4 } },
	{ "ChifreD", { 0.5, 0.2, -0.4 }, { 1.95, 2.1, 0.4 } },
}
function INST.LoadAsset(_, id)
	if id == CV.cranioModelo then
		local asset = Instance.new("Model")
		local inner = Instance.new("Model")
		inner.Name = "ME cranio"
		inner.Parent = asset
		for _, c in ipairs(CRANIO_PECAS) do
			local mp = Instance.new("MeshPart")
			mp.Name = c[1]
			local a, b = V(c[2][1], c[2][2], c[2][3]) * 10, V(c[3][1], c[3][2], c[3][3]) * 10
			mp.Size = b - a
			mp.CFrame = CFrame.new((a + b) / 2)
			rawget(mp, "_p").TextureID = ""
			mp.Parent = inner
		end
		return asset
	end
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
dofile("../src/Server.lua")
local T = _G.MagicEraTeste
check(VOXEL_WRITES == 72, "terrain written in 72 chunks: Aurélia 36 + Vale 36 (" .. VOXEL_WRITES .. ")")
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
-- the Vale do Crânio
local VD = require(script.ValeDados)
local nv = 0
for _ in string.gmatch(VD.PECAS, "[^\n]+") do nv = nv + 1 end
check(T.placedV == nv and nv > 300, "every piece of the Vale placed (" .. tostring(T.placedV) .. "/" .. nv .. ")")
check(workspace.Mundo:FindFirstChild("Vale") ~= nil, "the Vale's pieces in workspace.Mundo.Vale")
-- the two grounds meet at the border (no wall, no ditch) along the whole edge
local pior = 0
for z = -360, 360, 8 do pior = math.max(pior, math.abs(T.chao(366, z) - T.chao(378, z))) end
check(pior < 7, "Aurélia and the Vale meet without a step at the border (worst " .. pior .. " studs)")
check(math.abs(T.chao(374, 205) - T.chao(366, 205)) < 3, "the gate stands on level ground")
check(T.chao(640, 150) > 2 and T.chao(640, 150) < 6, "the village is on the valley floor (" .. T.chao(640, 150) .. ")")
check(T.chao(888, -40) > 35, "the skull's hill is high (" .. T.chao(888, -40) .. ")")
check(T.agua(520, -90) == true and T.agua(640, 150) == false, "the pond has water, the village not")
local cr = workspace.Mundo:FindFirstChild("CranioAncestral")
check(cr ~= nil, "the Giant Skull is in the world")
if cr then
	local texs, n = {}, 0
	for _, d in ipairs(cr:GetDescendants()) do
		if d.ClassName == "MeshPart" then n = n + 1 texs[d.Name] = d.TextureID end
	end
	local A = require(game:GetService("ReplicatedStorage").AssetIds)
	check(n == 3 and texs.Corpo == A.cranio_corpo and texs.ChifreE == A.cranio_chifre_e and texs.ChifreD == A.cranio_chifre_d, "each mesh of the skull has its own baked texture")
	local cf, size = cr:GetBoundingBox()
	local want = VD.CRANIO.escala * (CV.cranioMax[2] - CV.cranioMin[2])
	check(math.abs(size.Y - want) < 2, string.format("skull scaled to %.0f studs tall (%.0f)", want, size.Y))
	-- turned to face the valley: the face (+z of the model) looks west, so the box is deep along x
	local base = cf.Position.Y - size.Y / 2
	check(base < T.chao(888, -40) and base > T.chao(888, -40) - 20, "the jaw rests on the hill top, a little sunk")
	check(cr:FindFirstChild("Olho1") and cr.Olho1:FindFirstChildOfClass("PointLight") ~= nil, "the eye sockets glow")
	local olho = cr.Olho1.Position
	check(olho.X < 888 - 30, "the eyes look west, towards the village (eye x=" .. math.floor(olho.X) .. ")")
end
local pt = workspace.Mundo:FindFirstChild("PortaoDoVale")
check(pt ~= nil and pt:FindFirstChild("Placa") ~= nil, "the Gate of the Vale with its signs")
-- the safety band: none between the two maps, and the Vale's east band exists
check(T.chao(1030, 0) >= 0, "beyond the Vale's east edge the ground does not fall into the void")

-- spawn on the ground
check(T.SPAWN.Y > -20 and T.SPAWN.Y < 20, "spawn on the ground (y=" .. T.SPAWN.Y .. ")")
check(#WARNINGS == 0, "no warnings")
for _, w in ipairs(WARNINGS) do print("  warn: " .. w) end
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
