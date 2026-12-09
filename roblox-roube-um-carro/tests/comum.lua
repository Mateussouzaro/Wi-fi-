-- Base dos testes do Roube um Carro (dono: etapa A). dofile("tests/comum.lua") registra todos os Shared/* e os
-- módulos de ServerStorage/Modules convertidos (tests/luau2lua.py) e dá check/near/FIM.
-- Os testes rodam da pasta do projeto: bash tests/run_all.sh [filtro]
dofile("tests/rbxmock.lua")
local L = "tests/_lua/"
RS = game:GetService("ReplicatedStorage")
SHARED = Instance.new("Folder")
SHARED.Name = "Shared"
SHARED.Parent = RS
for _, n in ipairs({ "Ids", "Config", "CarCatalog", "Economia", "Roubo", "Formato", "Textos", "Remotes", "Esquema", "Graficos", "Arremesso", "Faixas", "Voo" }) do
	MODULE(SHARED, n, L .. "ReplicatedStorage/Shared/" .. n .. ".lua")
end
MODS = Instance.new("Folder")
MODS.Name = "Modules"
MODS.Parent = game:GetService("ServerStorage")
for _, f in ipairs({ "GarageBuilder", "CarBuilder", "MapBuilder", "CarFormas", "PlayerData", "Robux", "AntiAbuso", "GarageService",
	"Esteira", "Concessionaria", "Renda", "RouboService", "Upgrades", "Eventos", "Progresso",
	"Boot", "Cenario", "Corredor", "Arremesso", "Lona", "Carregar", "DonoNPC", "Sniper", "Barracas", "Fusao", "VooChave" }) do
	local p = L .. "ServerStorage/Modules/" .. f .. ".lua"
	if loadfile(p) then MODULE(MODS, f, p) end -- só os que já existem
end
-- Liga os recursos da v1 (Config.RECURSOS, desligados no jogo v2) para os testes que exercitam esses módulos
-- preservados (esteira, compra, roubo, escudo, trava). Chamar ANTES de RUNSCRIPT do Main.server.
function LIGAR_V1()
	local R = require(SHARED.Config).RECURSOS
	for k in pairs(R) do R[k] = true end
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
