-- the 3D moments of the kick (avatar wind-up and strike, ring, column of light) as JSON for render.html
DUMP3D = true
dofile("test_client.lua")
for _, k in ipairs({ "PUXA", "CHUTA", "ONDA", "FEIXE" }) do print("@@" .. k .. "@@" .. _G["DUMP3D_" .. k] .. "@@FIM@@") end
