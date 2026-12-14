-- Base dos testes do Wild Waters (copiada do Roube um Carro). dofile("tests/comum.lua") registra Shared/* e
-- ServerStorage/Modules convertidos (tests/luau2lua.py) e dá check/near/FIM. Rode: bash tests/run_all.sh [filtro]
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
RS = game:GetService("ReplicatedStorage")
SHARED = Instance.new("Folder")
SHARED.Name = "Shared"
SHARED.Parent = RS
for _, n in ipairs({ "Ambiente" }) do -- módulos que podem ainda não existir (trabalho de outra frente)
	local arq = L .. "ReplicatedStorage/Shared/" .. n .. ".lua"
	if loadfile(arq) then MODULE(SHARED, n, arq) end
end
for _, n in ipairs({ "Ids", "PeixesDados", "Config", "BarcosDados", "Experiencia", "TerrenoLago", "Terreno", "FisicaBarco", "ControleBarco", "Remotes", "Pesca", "Esquema", "TextosPesca", "NadoPeixe", "Ambiente", "Loja", "TextosLoja", "Tempo" }) do
	MODULE(SHARED, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
MODS = Instance.new("Folder")
MODS.Name = "Modules"
MODS.Parent = game:GetService("ServerStorage")
for _, f in ipairs({ "Boot", "Mundo", "Doca", "Vegetacao", "BarcoModelo", "Barcos", "PlayerData", "Modelos", "Vara", "Mercado", "ServidorPesca", "AguaEfeitos", "LojaServico", "LojasMundo", "Anuncios", "Lago", "Tempo" }) do
	MODULE(MODS, f, L .. "ServerStorage/Modules/" .. f .. ".lua")
end
CHECKS, FAILS = 0, 0
function check(cond, msg)
	CHECKS = CHECKS + 1
	if not cond then
		FAILS = FAILS + 1
		print("FAIL", msg)
	end
end
function near(a, b, eps) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6) end
function FIM()
	print(string.format("%d checks, %d falhas", CHECKS, FAILS))
	print(FAILS == 0 and "ALL OK" or "FALHOU")
end
--- material do voxel que contém o ponto (mock VOXELS)
function VOXEL_EM(p)
	local v = VOXELS[math.floor(p.X / 4) .. "," .. math.floor(p.Y / 4) .. "," .. math.floor(p.Z / 4)]
	return v and v[1] or "Material.Air", v and v[2] or 0
end
--- jogador falso (tabela, como o smoke real injeta)
function JOGADOR_FALSO(id, nome) return { UserId = id, Name = nome or ("J" .. id), Character = nil } end
--- gerador determinístico [0, 1) para as regras da pesca (WILD-PESCA)
function RNG(semente) local r = Random.new(semente or 7) return function() return r:NextNumber() end end
