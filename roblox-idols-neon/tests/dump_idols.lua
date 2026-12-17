dofile("rbxmock.lua")
local Idols = require(game:GetService("ReplicatedStorage").Idols)
local ids = { "mina", "hana", "soojin", "seoyeon", "demonio", "nayeon", "luna", "sora", "aera", "kaia", "rainha", "celestial" }
for i, id in ipairs(ids) do
	local m = Idols.construir(id, i == 12 and "Dourada" or "", { semEfeitos = true })
	m.Parent = workspace
	m:PivotTo(CFrame.new((i - 6.5) * 4, 0, 0))
end
print("@@JSON@@" .. DUMP())
print("dumped")
