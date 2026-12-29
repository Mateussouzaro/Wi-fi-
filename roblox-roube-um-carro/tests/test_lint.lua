-- G1b (ROUBE-V2-G1b): lint de API Roblox (tools/lint_api.py, design/plan-v2.md §1.4-§1.5) e Technology no arquivo.
-- Roda o lint de verdade (os.execute) sobre src/ e sobre trechos com erros plantados: cada um tem que quebrar.
dofile("tests/comum.lua")
local function lint(args)
	local ok, _, code = os.execute("python3 -I tools/lint_api.py " .. args .. " > /dev/null 2>&1")
	return ok == true or code == 0
end
local function trecho(codigo) return lint("--trecho '" .. codigo .. "'") end

-- src/ inteiro limpo (pendentes conhecidos do G1a só avisam)
check(lint(""), "lint de src/ sem erro")
-- typos plantados
check(not trecho('local p = Instance.new("Part") p.Material = Enum.Materail.Plastic'), "pega Enum.Materail")
check(not trecho('local p = Instance.new("Part") p.Anchord = true'), "pega part.Anchord")
check(not trecho('local p = Instance.new("Part") p.Material = Enum.Material.CorrugatedSteel'), "pega o material que derrubou a v6 fora dos pendentes")
check(not trecho('local m = Enum.Material\nlocal x = m.CorrugatedSteel'), "pega via alias (local M = Enum.Material)")
check(not trecho('local x = Instance.new("Parte")'), "pega classe desconhecida")
check(not trecho('local L = game:GetService("Lighting") print(L.Technology)'), "pega leitura de Lighting.Technology")
check(not trecho('game:GetService("Lighting").Technology = Enum.Technology.Future'), "pega escrita de Lighting.Technology")
check(not trecho('workspace.StreamingEnabled = true'), "pega Workspace.StreamingEnabled")
-- o que é válido passa (comentário com typo não conta)
check(trecho('local p = Instance.new("Part") p.Anchored = true p.Material = Enum.Material.Neon -- Enum.Materail'), "código válido passa")
-- Technology só no arquivo do lugar (build.py)
check(lint("--lugar place.rbxlx"), "place.rbxlx tem Lighting Technology=4")
FIM()
