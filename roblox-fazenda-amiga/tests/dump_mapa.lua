-- the stadium, the kick lane and the bases with some craques, as JSON for render.html
dofile("test_client.lua")
local T = _G.RoubeTeste
local ids = { "banana", "tomate", "capivara", "pinguim", "tubarao", "dragao", "saci", "cosmica", "pizza", "lhama" }
for k, id in ipairs(ids) do if not T.bases[1].idols[k] then T.placeInSlot(T.bases[1], k, id, k % 4 == 0 and "Dourada" or "") end end
for k = 1, 6 do T.placeInSlot(T.bases[6], k, ids[k + 2], "") end
for i = 1, 10 do T.spawnIdol() end
print("@@JSON@@" .. DUMP())
print("dumped")
