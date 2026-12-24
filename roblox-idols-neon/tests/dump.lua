dofile("test_client.lua")
local T = _G.RoubeTeste
local ids = { "mina", "jiwoo", "hana", "demonio", "dahye", "luna", "sora", "chifrudo", "aera", "haneul", "kaia", "seraphina" }
for k, id in ipairs(ids) do if not T.bases[1].idols[k] then T.placeInSlot(T.bases[1], k, id, k % 4 == 0 and "Dourada" or "") end end
for k = 1, 6 do T.placeInSlot(T.bases[6], k, ids[k + 6], "") end
for i = 1, 12 do T.spawnIdol() end
local i = 0
for key, w in pairs(T.walking) do i = i + 1 w.model:PivotTo(CFrame.new(0, 1.2, -190 + i * 30) * CFrame.Angles(0, math.pi, 0)) end
print("@@JSON@@" .. DUMP())
print("dumped")
