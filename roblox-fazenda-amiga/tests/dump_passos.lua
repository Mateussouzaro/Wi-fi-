-- craques mid-stride (legs and arms swung by Craques.animarMembros), as JSON for render.html
dofile("rbxmock.lua")
local Craques = require(game:GetService("ReplicatedStorage").Craques)
-- the engine's joint solver: Part1 = Part0 * C0 * C1^-1, the parts welded to Part1 follow
local function resolver(m)
	for _, mo in ipairs(m:GetDescendants()) do
		if mo.ClassName == "Motor6D" then
			local delta = (mo.Part0.CFrame * mo.C0 * mo.C1:Inverse()) * mo.Part1.CFrame:Inverse()
			for _, p in ipairs(m:GetDescendants()) do
				local w = p:FindFirstChildOfClass("WeldConstraint")
				if p == mo.Part1 or (w and w.Part0 == mo.Part1) then p.CFrame = delta * p.CFrame end
			end
		end
	end
end
local ids = { "banana", "capivara", "pinguim", "tubarao", "pizza", "dragao" }
for i, id in ipairs(ids) do
	local m = Craques.construir(id, i == 4 and "Dourada" or "", { semEfeitos = true })
	m.Parent = workspace
	Craques.animarMembros(m, (i % 2 == 0) and math.pi / 2 or -math.pi / 2, 1, {})
	resolver(m)
	-- walking towards the camera's right, side view
	m:PivotTo(CFrame.new((i - 3.5) * 7, 0, 0) * CFrame.Angles(0, math.rad(-90), 0))
end
print("@@JSON@@" .. DUMP())
print("dumped")
