-- Base dos testes do NOITE SEM NATAL (copiada do Wild Waters). dofile("tests/comum.lua") registra Shared/* e
-- ServerStorage/Modules convertidos (tests/luau2lua.py) e dá check/near/FIM. Rode: bash tests/run_all.sh [filtro]
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
RS = game:GetService("ReplicatedStorage")
SHARED = Instance.new("Folder")
SHARED.Name = "Shared"
SHARED.Parent = RS
-- módulos que existem (loadfile falha nos que ainda não foram escritos)
local function registrar(pasta, dir, nomes)
	for _, n in ipairs(nomes) do
		local arq = L .. dir .. "/" .. n .. ".lua"
		if loadfile(arq) then MODULE(pasta, n, arq) end
	end
end
registrar(SHARED, "ReplicatedStorage/Shared", { "Ids", "SombraRig", "VilaDados", "Config", "Mapa", "Terreno", "SombraIA", "Percepcao", "Respirar",
	"Rodada", "Objetivos", "Textos", "Remotes", "AnimSombra", "Ambiente", "Abocanhar", "Salas", "Modo", "Diretor", "Espreita", "Camera", "Presenca" })
MODS = Instance.new("Folder")
MODS.Name = "Modules"
MODS.Parent = game:GetService("ServerStorage")
registrar(MODS, "ServerStorage/Modules", { "Boot", "Modelos", "Mundo", "Vila", "Construcoes", "Floresta", "Portas", "Esconderijos", "Sombra",
	"Jogadores", "Partida", "Medo", "Ambiente", "Itens", "Teste", "Pegada", "Viagem", "Lobby" })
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
--- gerador determinístico [0, 1)
function RNG(semente) local r = Random.new(semente or 7) return function() return r:NextNumber() end end
