-- terminal.lua PASTA: joga tests/fotos_terminal.lua (o lobby com gente e salas) e grava o mundo a cada foto da interface, pela câmera do jogador;
-- depois, câmeras soltas pelo terminal. Quem chama é foto.sh. Story: LASTBUS-SALAS
dofile("tools/foto/despejo.lua")
local cena = CENA
function CENA(nome, cam) return cena((nome:gsub("^lobby%-%a+%-%d+%-", "toque-t-")), cam) end
dofile("tests/fotos_terminal.lua")
for nome, q in pairs({ -- nas medidas do pátio: { x, altura, y } da câmera e do alvo, lente
	["patio"] = { { 60, 9, 96 }, { -40, 8, 20 }, 55 }, ["saguao"] = { { -50, 7, -70 }, { 30, 8, -20 }, 62 }, ["saguao2"] = { { 66, 8, -62 }, { -20, 7, -30 }, 62 },
	["plataforma"] = { { -20, 6.5, -14 }, { -62, 6, 14 }, 60 }, ["painel"] = { { 0, 6, -22 }, { 0, 17, -58 }, 58 }, ["fila"] = { { -118, 7, -8 }, { 40, 8, 0 }, 50 },
	["portao"] = { { 30, 7, 84 }, { 100, 6, 120 }, 60 }, ["informacoes"] = { { 14, 6.5, -20 }, { 0, 3, -42 }, 55 },
}) do
	local cf = CFrame.lookAt(Vector3.new(q[1][1], q[1][2], -q[1][3]), Vector3.new(q[2][1], q[2][2], -q[2][3]))
	CLI("Camera").cena = function() return cf, q[3] end -- pela câmera do jogo, para as miudezas de longe e de perto ficarem certas
	ANDAR(1)
	cena("toque-t-" .. nome, cf)
end
