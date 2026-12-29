-- Base dos testes do LAST BUS (copiada do FACELESS). dofile("tests/comum.lua") registra todos os módulos de
-- Shared e ServerStorage/Modules convertidos (tests/luau2lua.py; lista em tests/_lua/_lista.lua) e dá check/near/FIM/RNG.
-- Rode: bash tests/run_all.sh [filtro]
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
LISTA = dofile(L .. "_lista.lua")
RS = game:GetService("ReplicatedStorage")
SHARED = Instance.new("Folder")
SHARED.Name = "Shared"
SHARED.Parent = RS
local function registrar(pasta, dir)
	for _, n in ipairs(LISTA[dir] or {}) do MODULE(pasta, n, L .. dir .. "/" .. n .. ".lua") end
end
registrar(SHARED, "ReplicatedStorage/Shared")
MODS = Instance.new("Folder")
MODS.Name = "Modules"
MODS.Parent = game:GetService("ServerStorage")
registrar(MODS, "ServerStorage/Modules")
MAPAS = Instance.new("Folder")
MAPAS.Name = "Mapas"
MAPAS.Parent = game:GetService("ServerStorage")
registrar(MAPAS, "ServerStorage/Mapas")
CHECKS, FAILS = 0, 0
function check(cond, msg)
	CHECKS = CHECKS + 1
	if not cond then
		FAILS = FAILS + 1
		print("FAIL", msg)
	end
	return cond
end
function near(a, b, eps) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6) end
function FIM()
	print(string.format("%d checks, %d falhas", CHECKS, FAILS))
	print(FAILS == 0 and "ALL OK" or "FALHOU")
end
--- gerador determinístico [0, 1)
function RNG(semente)
	local r = Random.new((semente or 7) * 7919 % 1000003)
	for _ = 1, 5 do r:NextNumber() end -- sementes vizinhas começam parecidas no gerador de mentira
	return function() return r:NextNumber() end
end
