dofile("test_server.lua")
for _, p in ipairs(game:GetService("Players"):GetPlayers()) do if p.Character then p.Character.Parent = nil end end
-- only the city (keeps the render light)
local keep = workspace.Mapa.CidadeEstelar
local save = {}
for _, c in ipairs(workspace.Mapa:GetChildren()) do if c ~= keep then c.Parent = nil end end
for _, c in ipairs(workspace:GetChildren()) do if c.Name == "Demonios" or c.Name == "EfeitosLocais" then c.Parent = nil end end
print("@@JSON@@" .. DUMP())
print("dumped")
