-- devorador.lua PASTA: ônibus parado na avenida e o Devorador chegando (600, 330 e 170 studs), mais três câmeras em volta dele.
dofile("tools/foto/despejo.lua")
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 10
PALCO.subir({ semente = 7, semPerigos = true })
local bia = JOGADOR(501, "Bia")
LIGAR_APARELHO(bia, "toque", 800, 360, 58)
RODAR_CLIENTE()
ANDAR(1)
CLICAR(GUI("Jogar"))
PEDE(bia, "prof", "motorista")
IR(bia, Onibus.paraMundo(8.4, 0, -18.4)) ANDAR(0.4)
PEDE(bia, "porta", "F") EMBARCAR(bia, "F") ANDAR(3)
USAR(bia, "DIRIGIR") ANDAR(1)
PEDE(bia, "porta", "F")
PARTE(bia)
DIRIGE(bia, 620, { v = 40, para = true })
PEDE(bia, "freio", true)
local TP = require(MODS.Tempestade)
local function dist()
	local x, z = CLI("Nucleo").T.x, CLI("Nucleo").T.z
	local p = Onibus.chassi.Position
	return x and math.sqrt((x - p.X) ^ 2 + (z - p.Z) ^ 2) or 1e9, x, z
end
for _, k in ipairs({ 600, 330, 170 }) do
	local ok = ATE(200, function() return dist() < k end, 1 / 10)
	local d, x, z = dist()
	local p = Onibus.chassi.Position
	print("dist", k, ok, d, x, z, p)
	local olho = Vector3.new(p.X + 46, 11, p.Z + 16)
	if k == 600 then
		CENA("toque-w1", CFrame.lookAt(Vector3.new(x + 250, 130, z + 190), Vector3.new(x, 40, z)))
		CENA("toque-w2", CFrame.lookAt(Vector3.new(x + 700, 20, z + 420), Vector3.new(x, 420, z)))
		CENA("toque-w3", CFrame.lookAt(Vector3.new(x + 1100, 60, z - 60), Vector3.new(x, 330, z)))
	end
	CENA("toque-v" .. k, CFrame.lookAt(olho, Vector3.new(x or 0, k < 300 and 70 or 95, z or 0)))
end
