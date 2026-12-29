-- FACELESS-SISTEMAS: lint de API Roblox (tools/lint_api.py); luz e streaming só no arquivo do lugar.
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
check(trecho('local p = Instance.new("Part") p.Anchored = true p.Material = Enum.Material.Neon'), "código válido passa")
check(not trecho('local d = Instance.new("Decal") d.NormalMapContent = Content.none'), "pega mapa de decalque gravado por script (servidor de verdade recusa)")
check(lint("--lugar place.rbxlx"), "place.rbxlx com luz realista e streaming")
FIM()
