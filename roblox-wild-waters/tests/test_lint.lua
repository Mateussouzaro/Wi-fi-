-- WILD-FATIA: lint de API Roblox (tools/lint_api.py) e Technology só no arquivo do lugar.
dofile("tests/comum.lua")
local function lint(args)
	local ok, _, code = os.execute("python3 -I tools/lint_api.py " .. args .. " > /dev/null 2>&1")
	return ok == true or code == 0
end
local function trecho(codigo) return lint("--trecho '" .. codigo .. "'") end
check(lint(""), "lint de src/ sem erro")
check(not trecho('local p = Instance.new("Part") p.Material = Enum.Materail.Plastic'), "pega Enum.Materail")
check(not trecho('local p = Instance.new("Part") p.Anchord = true'), "pega part.Anchord")
check(not trecho('local x = Instance.new("Parte")'), "pega classe desconhecida")
check(not trecho('local L = game:GetService("Lighting") print(L.Technology)'), "pega leitura de Lighting.Technology")
check(not trecho('workspace.StreamingEnabled = true'), "pega Workspace.StreamingEnabled")
check(not trecho('local t = workspace.Terrain t.WaterColr = 1'), "pega propriedade de água errada")
check(trecho('local p = Instance.new("Part") p.Anchored = true p.Material = Enum.Material.Neon -- Enum.Materail'), "código válido passa")
check(lint("--lugar place.rbxlx"), "place.rbxlx tem Lighting Technology=4")
FIM()
