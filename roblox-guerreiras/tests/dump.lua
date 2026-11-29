dofile("test_server.lua")
local T = _G.GuerreirasTeste
for i = 1, 6 do T.spawnMinion(i % 3 == 0 and "bruto" or "diabrete") end
local k = 0
for m, st in pairs(T.getEnemies()) do if st.kind ~= "chefe" then k = k + 1 m:PivotTo(CFrame.new(-30 + k * 9, 3, 90)) end end
for _, p in ipairs(game:GetService("Players"):GetPlayers()) do if p.Character then p.Character.Parent = nil end end
print("@@JSON@@" .. DUMP())
print("dumped")
