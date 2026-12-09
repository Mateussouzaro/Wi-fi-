dofile("rbxmock.lua")
local Craques = require(game:GetService("ReplicatedStorage").Craques)
for i, d in ipairs(Craques.LISTA) do
	local col, lin = (i - 1) % 8, math.floor((i - 1) / 8)
	local m = Craques.construir(d.id, d.id == "tubarao" and "Dourada" or "", { semEfeitos = true })
	m.Parent = workspace
	m:PivotTo(CFrame.new((col - 3.5) * 6 + lin * 100, 0, 0))
end
print("@@JSON@@" .. DUMP())
