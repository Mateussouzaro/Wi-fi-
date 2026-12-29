-- v3 (Story: ROUBE-V3-VOO): Config.RECURSOS.donoNPC = false desliga o dono NPC (módulo preservado).
-- Arrange: Boot com um mapa falso que tem o corredor (50 pontos). Act: sobe com a flag desligada e depois ligada.
-- Assert: desligada = nenhum dono criado (sem pasta Donos, ctx.donos nil) e o voo ligado; ligada = 50 donos.
dofile("tests/comum.lua")
STORE = DATASTORE_MEMORIA()
MOCK_DATASTORE = function() return STORE end
MOCK_TIME = 1000
task.defer = function(f, ...) f(...) end
local Config = require(SHARED.Config)
local Boot = require(MODS.Boot)
local Corr = require(MODS.Corredor)
local Mapa = { essencial = function(ws) return { corredor = Corr.essencial(ws, CFrame.new()), garagens = {} } end }

local function subir()
	Boot._reiniciar()
	local ok, H = pcall(Boot.iniciar, { teste = true, MapBuilder = Mapa })
	check(ok and type(H) == "table", "boot sobe: " .. tostring(H))
	local passos = {}
	for _, p in ipairs(H.diagnostico.passos) do passos[p] = true end
	return H, passos
end

-- flag desligada (padrão da v3)
check(Config.RECURSOS.donoNPC == false and Config.RECURSOS.vooChave == true, "v3: donoNPC desligado, vooChave ligado")
local H, passos = subir()
check(H.ctx.donos == nil and not passos["iniciar/DonoNPC: ok"] and not passos["require/DonoNPC: ok"], "flag desligada: DonoNPC nem carrega")
check(workspace:FindFirstChild("Donos") == nil, "nenhum dono NPC criado")
check(H.ctx.voo ~= nil and passos["iniciar/VooChave: ok"] and H.ctx.arremesso and #H.ctx.arremesso.pontos() == 50, "voo e arremesso ligados, 50 pontos")
check(type(require(MODS.DonoNPC).iniciar) == "function", "módulo DonoNPC preservado")

-- flag ligada (prova que é a flag que manda)
Config.RECURSOS.donoNPC = true
local H2, passos2 = subir()
check(H2.ctx.donos ~= nil and passos2["iniciar/DonoNPC: ok"] and workspace:FindFirstChild("Donos") and #workspace.Donos:GetChildren() == 50, "flag ligada: 50 donos")
Config.RECURSOS.donoNPC = false
FIM()
