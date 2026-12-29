-- gente.lua PASTA 1|2: os sobreviventes vistos por câmeras soltas, com o jogo rodando no aparelho. 1 = posto e dentro do ônibus; 2 = mercado, oficina,
-- cooperativa e abrigo. Quem chama é foto.sh. Story: LASTBUS-GENTE
dofile("tools/foto/despejo.lua")
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 12
local PARTE_FOTO = tonumber(ARGS[2] or "1")
PALCO.subir({ semente = 21, destino = PARTE_FOTO == 1 and "curta" or "longa", semPerigos = true })
local Sob = require(MODS.Sobreviventes)
local bia = JOGADOR(501, "Bia")
LIGAR_APARELHO(bia, "toque", 800, 360, 58)
RODAR_CLIENTE()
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
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
local cena, Cam = CENA, CLI("Camera")
local function tira(nome, cf, fov)
	Cam.cena = function() return cf, fov or 55 end
	ANDAR(0.7)
	cena("toque-" .. nome, cf)
end
--- Põe o ônibus na vaga de um lugar e as pessoas nos pontos de espera dele.
local function monta(lugar, lado, quem)
	local v = Rota.pontos(lugar .. ".Onibus1")[1] or Rota.pontos("mercado.Onibus1")[1] -- a oficina usa a vaga do mercado
	local s = Rota.projeta(v[1], v[3], lado)
	for i = math.floor(s / 100) - 8, math.floor(s / 100) + 10 do Mapa.monta(i) end
	Onibus.e.lado = lado
	Onibus.move(CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(0, math.rad(v[4]), 0), 0)
	PEDE(bia, "freio", true)
	ANDAR(0.4)
	for id in pairs(Sob.todos()) do Sob.tira(id) end
	for i, id in ipairs(quem) do
		local p = Rota.pontos(lugar .. ".Gente" .. i)[1]
		Sob.poe(id, p[1], p[2], p[3], p[4], { lado = lado, lugar = lugar })
	end
	ANDAR(1.2)
end
--- Câmera a `d` studs de uma pessoa, `giro` graus para o lado da frente dela.
local function rosto(nome, id, d, giro, alto, mira, fov)
	local q = Sob.de(id)
	local base = CFrame.new(q.x, q.y, q.z) * CFrame.Angles(0, math.rad(q.giro + (giro or 0)), 0)
	tira(nome, CFrame.lookAt(base * Vector3.new(0, alto or 4.6, -d), base * Vector3.new(0, mira or 3.4, 0)), fov)
end
local function bordo(nome, x, y, z, x2, y2, z2, fov)
	local c = Onibus.modelo.Carroceria.CFrame * CFrame.new(0, -OnibusDados.CENTRO_Y, 0)
	tira(nome, CFrame.lookAt(c * Vector3.new(x, y, z), c * Vector3.new(x2, y2, z2)), fov)
end
if PARTE_FOTO == 1 then
	monta("posto", "A", { "zefa", "valdo", "caramelo" })
	PEDE(bia, "porta", "T") PEDE(bia, "porta", "F")
	ANDAR(1)
	local z = Sob.de("zefa")
	tira("g1-posto", CFrame.lookAt(Vector3.new(1788, 9.5, -161), Vector3.new(1824, 3, -138)), 60)
	rosto("g2-zefa", "zefa", 9, 22, 4.4, 3.2, 42)
	rosto("g3-valdo", "valdo", 9.5, -24, 4.6, 3.3, 42)
	rosto("g4-caramelo", "caramelo", 7.5, 30, 3.4, 1.5, 42)
	-- conversa: a Bia perto da Zefa
	DESCER(bia, "T")
	IR(bia, Vector3.new(z.x + 3.4, 0, z.z + 3.2))
	ANDAR(1)
	Sob.fala(z, "Esse ônibus tem fogão?")
	tira("g5-conversa", CFrame.lookAt(Vector3.new(z.x + 11, 6.4, z.z - 2), Vector3.new(z.x + 1.2, 3.2, z.z + 1.4)), 48)
	-- andando até a porta
	PEDE(bia, "gente", "zefa", "vem")
	ANDAR(0.7)
	local G = CLI("Gente")
	local p = G.lugar("zefa")
	tira("g6-andando", CFrame.lookAt(p + Vector3.new(9, 5, -7), p + Vector3.new(-2, 3, 0)), 50)
	ATE(12, function() return RS.Gente.zefa:GetAttribute("Estado") == "bordo" end)
	-- todos a bordo: cinco pessoas e o cachorro
	for id in pairs(Sob.todos()) do if id ~= "zefa" then Sob.tira(id) end end
	for i, id in ipairs({ "bento", "abdias", "socorro", "nunes", "genival", "caramelo" }) do
		local q = Onibus.paraMundo(15, 0, 3.5 + i)
		IR(bia, Onibus.paraMundo(17, 0, 3 + i))
		Sob.poe(id, q.X, 0, q.Z, 0, { lado = "A", lugar = "posto" })
		PEDE(bia, "gente", id, "vem")
		ATE(8, function() return RS.Gente[id]:GetAttribute("Estado") == "bordo" end)
	end
	EMBARCAR(bia, "T")
	ANDAR(5)
	local l = {}
	for _, v in ipairs(G.aBordo()) do table.insert(l, v.id .. "=" .. tostring(v.assento)) end
	print("assentos", table.concat(l, " "))
	bordo("g7-corredor", 0.6, 9.2, -14, 0.4, 6.0, 6, 70)
	bordo("g8-fundo", 0.8, 8.6, 8, 0, 6.4, 20, 72)
	bordo("g9-bancos", 1.4, 8.2, -13, -3.6, 6.0, -5, 62)
	bordo("g10-caramelo", 1.6, 8.0, 7.5, 1.75, 4.6, 14.2, 58)
else
	monta("mercado", "B", { "bento", "abdias", "socorro" })
	rosto("h1-bento", "bento", 8.5, 20, 4.0, 2.5, 42)
	rosto("h2-abdias", "abdias", 9.5, -20, 4.8, 3.4, 42)
	rosto("h3-socorro", "socorro", 9.5, 24, 4.8, 3.4, 42)
	monta("oficina", "B", { "tiao" })
	rosto("h4-tiao", "tiao", 10.5, 18, 5, 3.4, 46)
	monta("fazenda", "A", { "genival", "iris", "caramelo" })
	rosto("h5-genival", "genival", 10, -20, 4.8, 3.4, 44)
	rosto("h6-iris", "iris", 9.5, 22, 4.8, 3.3, 44)
	monta("cooperativa", "B", { "nunes", "valdo", "zefa" })
	rosto("h7-nunes", "nunes", 9.5, 20, 4.8, 3.4, 44)
	tira("h8-cooperativa", CFrame.lookAt(Vector3.new(6536, 10, 268), Vector3.new(6572, 4, 312)), 60)
end
