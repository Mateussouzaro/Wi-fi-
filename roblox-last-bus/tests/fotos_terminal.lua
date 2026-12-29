-- Telas do lobby para tests/gui_render.js (Story: LASTBUS-SALAS): SHOTS=tests/fotos_terminal.lua. O terminal inteiro no simulador, com gente e salas.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/ui_layout.lua")
QUADROS_POR_S = 15
local QUAL = os.getenv("APARELHO") or "toque"
local T = ({ toque = { 800, 360, topo = 58 }, pequeno = { 667, 375, topo = 58 }, teclado = { 1366, 768, topo = 58 }, controle = { 1920, 1080, topo = 58 } })[QUAL]
local ap = QUAL == "pequeno" and "toque" or QUAL
local TP = { esquece = function() end, aoFalhar = function() end, paraPartida = function(_, _, d) return true, nil, d or { id = "x" } end, paraServidor = function() return true end }
PALCO.subir({ modo = "TERMINAL", teleporte = TP })
local Lobby, Regra = require(MODS.Terminal), require(SHARED.Config).SALAS
Lobby.sorte = RNG(5)
Lobby.amigo = function() return true end
local NOMES = { "Bia", "Leonardo_BR", "Duda", "MariaClara2014", "xX_Gabriel_Xx", "Ze", "PedroHenrique10", "SrtaValentina", "joaozinho_gamer", "Ana", "RafaelDoGrau157", "WWWWWWWWWWWWWWWWWWWW", "Tatá", "Nando" }
local g = {}
for i, n in ipairs(NOMES) do g[i] = JOGADOR(500 + i, n) end
local bia = g[1]
LIGAR_APARELHO(bia, ap, T[1], T[2], T.topo)
METODO(game:GetService("SocialService"), "CanSendGameInviteAsync", function() return true end)
local d = RODAR_CLIENTE()
local n = 0
local function foto(nome)
	n = n + 1
	ANDAR(0.3)
	FOTO(string.format("lobby-%s-%02d-%s", QUAL, n, nome), T)
end
ANDAR(1)
foto("abertura")
CLICAR(GUI("CriarSala"))
foto("criar")
CLI("Paineis").fechar(true)
PEDE(g[13], "cria", { tam = 4, amigos = true, sala = 3 })
PEDE(g[14], "cria", { tam = 1, sala = 8 })
PEDE(g[2], "cria", { tam = 12, amigos = false, sala = 2 })
CLI("Paineis").abrir("salas")
foto("salas")
CLI("Paineis").abrir("codigo")
CLICAR(GUI("Tecla4")) CLICAR(GUI("Tecla7"))
foto("codigo")
CLI("Paineis").fechar(true)
N = CLI("Nucleo")
N.avisar("andarTerminal")
IR(bia, RS.Salas.Sala4:GetAttribute("Base") * Vector3.new(0, 1, 18))
foto("andando")
PEDE(bia, "cria", { tam = 4, amigos = false, sala = 4 })
PEDE(g[3], "entra", 4)
foto("sala-dono")
PEDE(g[4], "entra", 4)
PEDE(bia, "parte")
foto("sala-saindo")
PEDE(bia, "saiSala")
ANDAR(1)
for i = 5, 12 do PEDE(g[i], "entra", 2) end
PEDE(bia, "entra", 2)
foto("sala-convidada")
PEDE(g[2], "parte")
ANDAR(9.2)
foto("viajando")
for k, v in pairs(d.falhas) do print("FALHA", k, (tostring(v):sub(1, 600))) end
FOTOS_IMPRIMIR()
