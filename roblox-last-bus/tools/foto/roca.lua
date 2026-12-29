-- roca.lua PASTA 1|2: o trecho rural (km 10 a 25) visto por câmeras soltas, com o jogo rodando no aparelho (miudezas certas para cada distância).
-- 1 = estrada e fazenda; 2 = cooperativa e túneis. Quem chama é foto.sh. Story: LASTBUS-ROCA
dofile("tools/foto/despejo.lua")
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 10
local PARTE_FOTO = tonumber(ARGS[2] or "1")
PALCO.subir({ semente = 7, destino = "longa" })
local bia = JOGADOR(501, "Bia")
LIGAR_APARELHO(bia, "toque", 800, 360, 58)
RODAR_CLIENTE()
for i = #Perigos.lista(), 1, -1 do table.remove(Perigos.lista(), i) end
Tempestade.passo = function() end
ANDAR(1)
CLICAR(GUI("Jogar"))
PEDE(bia, "prof", "motorista")
IR(bia, Onibus.paraMundo(8.4, 0, -18.4)) ANDAR(0.4)
PEDE(bia, "porta", "F") EMBARCAR(bia, "F") ANDAR(3)
USAR(bia, "DIRIGIR") ANDAR(1)
PEDE(bia, "porta", "F")
PARTE(bia)
ANDAR(0.5)
local function POE(s, lado, desvio, giro)
	for i = math.floor(s / 100) - 8, math.floor(s / 100) + 12 do Mapa.monta(i) end
	for r in pairs(Onibus.e.pneus) do Onibus.e.pneus[r] = 90 end
	Onibus.e.lado = lado
	local x, z, rumo = Rota.ponto(s, lado)
	PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0) * CFrame.Angles(0, math.rad(giro or 0), 0), 0)
	PEDE(bia, "freio", true)
	ANDAR(1)
end
local cena, Cam = CENA, CLI("Camera")
local function tira(nome, cf, fov)
	Cam.cena = function() return cf, fov or 62 end
	ANDAR(0.6)
	cena("toque-" .. nome, cf)
end
--- base de um lugar, para usar as medidas da peça: x para a direita, y para a frente (rua), z para cima
local function lugar(nome)
	local q = Rota.pontos(nome .. ".Onibus1")[1]
	local base = CFrame.new(q[1], 0, q[3]) * CFrame.Angles(0, math.rad(q[4]), 0) * (CFrame.new(-8, 0, 13.4) * CFrame.Angles(0, math.rad(-90), 0)):Inverse()
	local s, d = Rota.projeta(q[1], q[3], nome == "cooperativa" and "B" or "A")
	POE(s, nome == "cooperativa" and "B" or "A", d)
	return function(foto, a, b, fov)
		tira(foto, CFrame.lookAt(base * Vector3.new(a[1], a[3], -a[2]), base * Vector3.new(b[1], b[3], -b[2])), fov)
	end
end
local function estrada(foto, s, lado, d, alt, s2, d2, alt2, fov)
	local function p(ss, dd, h)
		local x, z, r = Rota.ponto(ss, lado)
		r = math.rad(r)
		return Vector3.new(x - math.sin(r) * dd, h, z + math.cos(r) * dd)
	end
	tira(foto, CFrame.lookAt(p(s, d, alt), p(s2, d2, alt2)), fov)
end
if PARTE_FOTO == 1 then
	POE(4420, "A")
	estrada("e1-saida", 4360, "A", 4, 13, 4560, -4, 8)
	POE(5400, "A")
	estrada("e2-ponte", 5345, "A", -16, 12, 5470, 10, 3)
	POE(5700, "A")
	estrada("e3-bifurcacao", 5650, "A", 0, 17, 5850, 0, 8)
	POE(6450, "A")
	estrada("e4-roca", 6380, "A", 8, 12, 6600, -14, 6)
	-- a boiada no meio da pista, da janela do motorista
	local h
	for _, b in ipairs(Perigos.bois()) do if b.braco == "T" then h = b end end
	POE(h.s - 78, "A")
	h.te = MOCK_TIME - 4
	Perigos.publicaBoiada(h)
	ANDAR(1)
	estrada("e5-boiada", h.s - 62, "A", 16, 9, h.s + 6, -2, 4)
	estrada("e6-boiada-perto", h.s - 20, "A", -14, 6, h.s + 4, 4, 4)
	local f = lugar("fazenda")
	f("f1-frente", { 40, 52, 15 }, { -20, -40, 7 }, 66)
	f("f2-casa", { -26, -22, 8 }, { -58, -56, 6 })
	f("f3-sala", { -58, -48, 6.4 }, { -74, -80, 3.6 }, 74)
	f("f4-cozinha", { -78, -66, 6.6 }, { -60, -84, 3.4 }, 74)
	f("f5-quarto", { -50, -63, 6.6 }, { -36, -48, 3 }, 74)
	f("f6-celeiro", { 51, -26, 8 }, { 51, -72, 6 })
	f("f7-celeiro-dentro", { 30, -45, 7.5 }, { 66, -84, 4 }, 74)
	f("f8-poco", { 16, -34, 7 }, { -8, -62, 3 })
	f("f9-pasto", { 60, 4, 8 }, { 88, -36, 3 })
	f("f10-boi", { 80, -13, 5.4 }, { 73, -23, 4 }, 60)
	f("f11-varanda", { -30, -36, 6.5 }, { -60, -46, 4 }, 70)
	f("f12-galinheiro", { -86, -42, 7 }, { -92, -62, 3 }, 62)
	f("f13-diesel", { 78, -37, 7 }, { 88, -53, 3.6 }, 60)
else
	local c = lugar("cooperativa")
	c("c1-frente", { 40, 56, 16 }, { -10, -50, 9 }, 66)
	c("c2-balanca", { -30, 14, 9 }, { 24, -30, 7 })
	c("c3-silos", { 30, -30, 9 }, { 72, -74, 18 }, 70)
	c("c4-loja", { -68, -54, 6.6 }, { -88, -84, 3.6 }, 74)
	c("c5-escritorio", { -61, -52, 6.6 }, { -46, -66, 3 }, 74)
	c("c6-armazem", { 30, -55, 8 }, { -20, -88, 4 }, 74)
	c("c7-torre", { -34, -46, 7 }, { -50, -26, 9 }, 70)
	c("c8-ilha", { 34, -14, 7 }, { 4, -30, 4 }, 66)
	c("c9-traseira", { -40, 0, 7.5 }, { -31, -13, 5 }, 60)
	POE(3640, "A")
	estrada("t1-tunel10", 3560, "A", 0, 11, 3760, 0, 10)
	estrada("t2-tunel10-dentro", 4020, "A", -14, 8, 4120, 20, 5, 72)
	POE(9900, "A")
	estrada("t3-refugio", 9800, "A", 10, 12, 9950, 0, 10)
	estrada("t4-refugio-dentro", 10060, "A", 16, 8, 9950, -6, 5, 70)
end
