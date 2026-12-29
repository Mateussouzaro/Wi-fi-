-- Telas do trecho rural para tests/gui_render.js (Story: LASTBUS-ROCA): destino na rodoviária, bifurcação, radiador, avisos e serviço da parada.
-- SHOTS=tests/fotos_roca.lua APARELHO=toque|pequeno|teclado|controle node tests/gui_render.js
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/ui_layout.lua")
QUADROS_POR_S = 15
local QUAL = os.getenv("APARELHO") or "toque"
local T = ({ toque = { 800, 360, topo = 58 }, pequeno = { 667, 375, topo = 58 }, teclado = { 1366, 768, topo = 58 }, controle = { 1920, 1080, topo = 58 } })[QUAL]
PALCO.subir({ semente = 7, destino = "longa" })
local bia, leo = JOGADOR(501, "Bia"), JOGADOR(502, "Leonardo_BR")
LIGAR_APARELHO(bia, QUAL == "pequeno" and "toque" or QUAL, T[1], T[2], T.topo)
local d = RODAR_CLIENTE()
for i = #Perigos.lista(), 1, -1 do table.remove(Perigos.lista(), i) end
Tempestade.passo = function() end
local n = 0
local function foto(nome)
	n = n + 1
	ANDAR(0.15)
	FOTO(string.format("roca-%s-%02d-%s", QUAL, n, nome), T)
end
local Paineis, Pil = CLI("Paineis"), CLI("Piloto")
CLICAR(GUI("Jogar"))
PEDE(leo, "prof", "mecanico")
PEDE(bia, "prof", "motorista")
ANDAR(1)
Paineis.abrir("mapa") ANDAR(0.4)
foto("destino")
Paineis.fechar(true)
IR(bia, Onibus.paraMundo(8.4, 0, -18.4))
USAR(bia, "ABRIR A PORTA")
EMBARCAR(bia, "F")
EMBARCAR(leo, "F")
USAR(bia, "DIRIGIR")
PEDE(leo, "senta")
FECHA_PORTAS(bia)
PARTE(bia)
ANDAR(0.5)
local function POE(s, lado, desvio)
	for i = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(i) end
	for r in pairs(Onibus.e.pneus) do Onibus.e.pneus[r] = 90 end
	Onibus.e.lado = lado
	local x, z, rumo = Rota.ponto(s, lado)
	PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	Pil.zerar()
	PEDE(bia, "freio", false)
	ANDAR(0.6)
end
Onibus.e.maiorS = 3700
POE(3700, "A")
foto("tunel10")
-- descanso no túnel: portão fechado, relógio com o tempo do portão e o aviso de que vai ceder
POE(4070, "A")
ESTACIONA(bia)
DESCER(bia, "F")
USAR(bia, "FECHAR O PORTÃO")
ANDAR(Config.PARTIDA.PORTAO_SEGUNDOS + 0.6)
Tempestade.s = Rota.projeta(Rota.pontos("tunel10.Portao1")[1][1], 0, "A") - Config.TORNADO.RAIO_NUCLEO
Tempestade.trava.s = Tempestade.s
Tempestade.trava.o.chegou()
Tempestade.trava.ate = AGORA + Config.PARTIDA.PORTAO_SEGURA
Tempestade.livre, Tempestade.v = 20, 0
Tempestade.publica(0)
ANDAR(0.6)
foto("segurou")
Tempestade.trava.ate = AGORA + Config.PARTIDA.PORTAO_CEDE
Tempestade.trava.o.cede()
Tempestade.publica(0)
ANDAR(1)
foto("cede")
Tempestade.trava = nil
Tempestade.s = 2600
Tempestade.publica(0)
IR(bia, Onibus.paraMundo(9.2, 0, -18.4))
EMBARCAR(bia, "F")
USAR(bia, "DIRIGIR")
FECHA_PORTAS(bia)
ANDAR(4)
POE(Rota.regioes[2].ini + Config.RADIADOR.DEPOIS - 60, "A")
DIRIGE(bia, Rota.regioes[2].ini + Config.RADIADOR.DEPOIS + 60, { lado = "A", v = 40 })
POE(5250, "A")
foto("radiador")
local parada = Rota.paradas[2]
POE(parada.separa - 420, "A")
ANDAR(1)
foto("bifurcacao")
Paineis.abrir("mapa") ANDAR(0.4) PEDE(leo, "vota", "B") ANDAR(0.3)
foto("mapa")
Paineis.fechar(true)
FIRE(H.remotos.Evento.OnClientEvent, { t = "perigo", tipo = "boiada", titulo = "BOIADA NA PISTA", dica = "Buzine para abrir caminho", em = 3 })
ANDAR(0.4)
foto("boiada")
-- a parada
Onibus.e.diesel = 9
local q = Rota.pontos("fazenda.Onibus1")[1]
local sp, alvo = Rota.projeta(q[1], q[3], "A")
POE(sp, "A", alvo)
ESTACIONA(bia)
ANDAR(0.8)
foto("servico")
DESCER(bia, "F")
ANDAR(0.6)
local p = Rota.pontos("poco.Uso1")[1]
IR(bia, Vector3.new(p[1], 0, p[3]))
ANDAR(0.8)
foto("poco")
for k, v in pairs(d.falhas) do print("FALHA", k, (tostring(v):sub(1, 600))) end
FOTOS_IMPRIMIR()
