-- NOITE-SOMBRA-V3: despeja poses da AnimSombra (rastejar, observar) em JSON para conferir no rig real do Blender
-- (tools/modelagem/sombra_pose.py). Rode: node tests/run_t.js tests/dump_pose.lua
dofile("tests/comum.lua")
local A = require(SHARED.AnimSombra)
local function n(x) return string.format("%.4f", x) end
local out = {}
for _, caso in ipairs({ { "rastejar", 0 }, { "rastejar", math.pi / 2 }, { "observar", 0 }, { "parado", 0 }, { "morder", 0 } }) do
	local pose, raiz = A.pose(caso[1], caso[2], 0, caso[1] == "morder" and 0.15 or 1)
	A.presenca(pose, nil, 0, caso[1] == "observar" and 0.4 or 0, nil)
	local t = {}
	for _, r in ipairs(pose) do table.insert(t, string.format('["%s",[%s,%s,%s],%s]', r[1], n(r[2].X), n(r[2].Y), n(r[2].Z), n(r[3]))) end
	table.insert(out, string.format('{"modo":"%s","fase":%s,"bob":%s,"giro":%s,"rot":[%s]}', caso[1], n(caso[2]), n(raiz.bob), n(raiz.giro), table.concat(t, ",")))
end
print("POSE_JSON[" .. table.concat(out, ",") .. "]")
