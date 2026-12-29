-- Telas dos sobreviventes para tests/gui_render.js (Story: LASTBUS-GENTE): marcas de quem espera, primeira conversa, revista, balão, turma, ajuda e final.
-- SHOTS=tests/fotos_gente.lua APARELHO=toque|pequeno|teclado|controle node tests/gui_render.js
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/ui_layout.lua")
QUADROS_POR_S = 15
local QUAL = os.getenv("APARELHO") or "toque"
local T = ({ toque = { 800, 360, topo = 58 }, pequeno = { 667, 375, topo = 58 }, teclado = { 1366, 768, topo = 58 }, controle = { 1920, 1080, topo = 58 } })[QUAL]
PALCO.subir({ semente = 21, destino = "curta", semPerigos = true })
local Sob, Regra, Dados = require(MODS.Sobreviventes), require(SHARED.GenteRegra), require(SHARED.GenteDados)
local bia, leo = JOGADOR(501, "Bia"), JOGADOR(502, "Leonardo_BR")
LIGAR_APARELHO(bia, QUAL == "pequeno" and "toque" or QUAL, T[1], T[2], T.topo)
local diag = RODAR_CLIENTE()
Tempestade.passo = function() end
local n = 0
local function foto(nome)
	n = n + 1
	ANDAR(0.15)
	FOTO(string.format("gente-%s-%02d-%s", QUAL, n, nome), T)
end
local Paineis = CLI("Paineis")
CLICAR(GUI("Jogar"))
PEDE(leo, "prof", "mecanico")
PEDE(bia, "prof", "medico")
ANDAR(1)
IR(bia, Onibus.paraMundo(8.4, 0, -18.4))
USAR(bia, "ABRIR A PORTA")
EMBARCAR(bia, "F")
EMBARCAR(leo, "F")
USAR(bia, "DIRIGIR")
PEDE(leo, "senta")
FECHA_PORTAS(bia)
PARTE(bia)
ANDAR(0.5)
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
local parada = Rota.paradas[1]
for i = math.floor(parada.ini / 100) - 6, math.floor(parada.ini / 100) + 8 do Mapa.monta(i) end
local x0, z0, rumo0 = Rota.ponto(parada.ini - 300, "A")
Onibus.e.maiorS = parada.ini - 300
Onibus.move(CFrame.new(x0, 0, z0) * CFrame.Angles(0, math.rad(-90 - rumo0), 0) * CFrame.new(9, 0, 0), 0)
ANDAR(0.3)
for id in pairs(Sob.todos()) do Sob.tira(id) end
local TRIO = { "zefa", "abdias", "caramelo" }
for i, id in ipairs(TRIO) do
	local p = Rota.pontos("posto.Gente" .. i)[1]
	Sob.poe(id, p[1], p[2], p[3], p[4], { parada = 1, lado = "A", lugar = "posto" })
end
local v = Rota.pontos("posto.Onibus1")[1]
Onibus.move(CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(0, math.rad(v[4]), 0), 0)
ESTACIONA(bia, { "F", "T" })
ANDAR(4)
DESCER(bia, "T")
local cena
CLI("Camera").cena = function() return cena, 62 end
local function OLHA(id, dx, dz, alto) local q = Sob.de(id) cena = CFrame.lookAt(Vector3.new(q.x + dx, alto or 6.5, q.z + dz), Vector3.new(q.x, 3.6, q.z)) end
local meio = Sob.de("abdias")
cena = CFrame.lookAt(Vector3.new(1808, 8, -178), Vector3.new(meio.x, 3, meio.z))
IR(bia, Vector3.new(1808, 0, -176))
ANDAR(1)
foto("esperando")
local function CHEGA(id)
	local q = Sob.de(id)
	IR(bia, Vector3.new(q.x + 2.4, 0, q.z + 2.6))
	OLHA(id, 6, 8)
	ANDAR(0.8)
	PEDE(bia, "usar", ACHA_ID and ACHA_ID(id) or CLI("Interacao").atual[1].id)
	ANDAR(4)
end
CHEGA("zefa")
foto("conversa")
CLICAR(GUI("Opcao_revista"))
ANDAR(4)
foto("revista")
CLICAR(GUI("Opcao_vem"))
ATE(14, function() return RS.Gente.zefa:GetAttribute("Estado") == "bordo" end)
CHEGA("abdias")
foto("conversa-longa")
CLICAR(GUI("Opcao_vem"))
ATE(14, function() return RS.Gente.abdias:GetAttribute("Estado") == "bordo" end)
CHEGA("caramelo")
CLICAR(GUI("Opcao_vem"))
ANDAR(0.4)
Paineis.fechar()
-- balão de quem espera
for id in pairs(Sob.todos()) do if id == "caramelo" then ATE(14, function() return RS.Gente.caramelo:GetAttribute("Estado") == "bordo" end) end end
local p2 = Rota.pontos("posto.Gente2")[1]
Sob.poe("valdo", p2[1], p2[2], p2[3], p2[4], { parada = 1, lado = "A", lugar = "posto" })
IR(bia, Vector3.new(p2[1] - 12, 0, p2[3] - 16))
ANDAR(0.6)
OLHA("valdo", -7, 10)
ANDAR(0.6)
Sob.fala(Sob.de("valdo"), Dados.GENTE.valdo.conta)
ANDAR(0.4)
for _, o in ipairs(PG:GetChildren()) do
	if o.Name == "FalaGente" then -- a foto só desenha telas: põe o balão numa, no lugar em que ele aparece
		local sg = Instance.new("ScreenGui")
		sg.Name, sg.DisplayOrder, sg.Parent = "FotoBalao", 3, PG
		local f = o.Escala
		f.Position = UDim2.fromOffset(T[1] * 0.5 - o.Size.X.Offset / 2, T[2] * 0.62 - o.Size.Y.Offset)
		f.Parent = sg
	end
end
foto("balao")
if PG:FindFirstChild("FotoBalao") then PG.FotoBalao:Destroy() end
-- turma com quatro de carona, um com fome
Sob.tira("valdo")
for i, id in ipairs({ "socorro", "nunes", "iris" }) do
	Sob.poe(id, p2[1] - 14 - i, p2[2], p2[3] - 20, p2[4], { parada = 1, lado = "A", lugar = "posto" })
	IR(bia, Vector3.new(p2[1] - 12 - i, 0, p2[3] - 18))
	PEDE(bia, "gente", id, "vem")
	ATE(14, function() return RS.Gente[id]:GetAttribute("Estado") == "bordo" end)
end
Sob.de("nunes").ficha:SetAttribute("Fome", true)
ANDAR(1)
CLI("Camera").cena = nil
EMBARCAR(bia, "T")
ANDAR(3)
foto("a-bordo")
Paineis.abrir("equipe") ANDAR(0.5)
foto("equipe")
Paineis.fechar(true)
Paineis.abrir("ajuda") ANDAR(0.4)
foto("ajuda")
Paineis.fechar(true)
-- conversa a bordo, com Nunes desmascarado
Paineis.conversa({ t = "conversa", id = "nunes", texto = Dados.GENTE.nunes.flagra, flagra = true, opcoes = { "troca", "desce", "fecha" } })
ANDAR(5)
foto("a-bordo-conversa")
Paineis.fechar(true)
local salvos = { "zefa", "abdias", "caramelo", "socorro", "iris", "bento" }
local function final(l) return { t = "fim", venceu = true, motivo = "vitoria", km = 10, tempo = 341, juntos = 2, total = 2, salvos = l, desfecho = Regra.desfecho(l), jogadores = {
	{ uid = 501, nome = "Bia", prof = "medico", titulo = "CORAÇÃO DE ÔNIBUS", frase = "convidou 6 pessoas para subir no ônibus", xp = 512, total = 1840 },
	{ uid = 502, nome = "Leonardo_BR", prof = "mecanico", titulo = "O PROSEADOR", frase = "puxou conversa 11 vezes", xp = 366, total = 366 } } } end
Paineis.mostrarFim(final(salvos)) ANDAR(0.5)
foto("final")
for k, e in pairs(diag.falhas) do print("FALHA NO APARELHO", k, e) end
FOTOS_IMPRIMIR()
