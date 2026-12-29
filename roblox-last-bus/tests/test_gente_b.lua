-- LASTBUS-GENTE: os sobreviventes da roça no servidor: o neto que procura a avó, o rádio que avisa, o cabo que não é cabo, a previsão, o diesel que rende, o
-- galão escondido na beira da estrada, e o túnel do km 25 com todo mundo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 33, destino = "longa", semPerigos = true })
local Sob, Dados, Regra, Viagem = require(MODS.Sobreviventes), require(SHARED.GenteDados), require(SHARED.GenteRegra), require(SHARED.Viagem)
local G = Config.GENTE
local plrs = {}
for i, nome in ipairs({ "Ana", "Bia", "Caio", "Davi", "Edu", "Fia" }) do plrs[i] = JOGADOR(i, nome) end
local A, B = plrs[1], plrs[2]
ANDAR(1)
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
for _, p in ipairs(plrs) do EMBARCAR(p, "F") end
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
local function POE(s, lado, desvio)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	PEDE(A, "freio", false)
	ANDAR(0.3)
end
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
local function SOBE(quem)
	if DE(B).bp then DESCER(B, "T") end
	local p = Onibus.paraMundo(14, 0, 3.5)
	IR(B, p)
	ANDAR(0.3)
	local g = Sob.de(quem) or Sob.poe(quem, p.X + 2, 0, p.Z, 0, { lado = Onibus.e.lado })
	if g.x ~= p.X + 2 then
		Sob.tira(quem)
		g = Sob.poe(quem, p.X + 2, 0, p.Z, 0, { lado = Onibus.e.lado })
	end
	PEDE(B, "gente", quem, "vem")
	ATE(6, function() return g.estado == "bordo" end)
	g.come = 1e9
	EMBARCAR(B, "T")
	return g
end
local function AO_LADO(quem)
	local a = Sob.de(quem).assento and OnibusDados.ASSENTOS[Sob.de(quem).assento]
	ANDA_DENTRO(B, OnibusDados.maisPerto(a and a[1] or Regra.CHAO[1], a and a[3] or Regra.CHAO[2]))
end

-- Dona Zefa sobe na cidade; na roça, o Bento está esperando
local p1, p2 = Rota.paradas[1], Rota.paradas[2]
Onibus.e.maiorS = p1.s
POE(p1.s, "A")
ESTACIONA(A, { "T" })
for id in pairs(Sob.todos()) do Sob.tira(id) end
local zefa = SOBE("zefa")
check(zefa.estado == "bordo", "Dona Zefa sobe no posto")
ANDAR(zefa.dentro.comp / G.SOBE + G.COMECO + 2)
check(QUANTOS("cafe") >= 6, "café para a turma toda: " .. QUANTOS("cafe"))
FECHA_PORTAS(A)
Onibus.e.maiorS = p2.ini - 600
POE(p2.ini - 600, "B")
for id in pairs(Sob.todos()) do if id ~= "zefa" then Sob.tira(id) end end
POE(p2.ini - 300, "B")
local n, comBento = 0, false
for id, q in pairs(Sob.todos()) do
	if q.estado == "espera" then
		n = n + 1
		if id == "bento" then comBento = true end
		if q.onde.lugar ~= "cooperativa" then n = n + 100 end
	end
end
check(n == G.POR_PARADA + 1, "com seis jogadores, três esperam na cooperativa (" .. n .. ")")
check(comBento, "e um deles é o neto da Dona Zefa")

-- todos os pontos marcados da parada servem de verdade: Bento vai a pé do lugar dele até a porta
local v = Rota.pontos("cooperativa.Onibus1")[1]
Onibus.move(CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(0, math.rad(v[4]), 0), 0)
ESTACIONA(A, { "T" })
ANDAR(0.3)
DESCER(B, "T")
local bento = Sob.de("bento")
CAMINHA(B, Vector3.new(bento.x, 0, bento.z), 30)
for k in pairs(Onibus.e.estoque) do Onibus.e.estoque[k] = 4 end
Onibus.e.estoque.sucata, Onibus.e.estoque.remedio = 0, 1
PEDE(B, "gente", "bento", "vem")
check(ATE(20, function() return bento.estado == "bordo" end), "Bento vai andando até a porta e sobe")
bento.come = 1e9
check(ATE(12, function() return QUANTOS("reencontro") == 1 end), "avó e neto se acham no corredor")
check(ACHA("fala").texto ~= "" and DE(A).xpViagem >= G.REENCONTRO.XP, "todos ganham experiência com o reencontro")
ATE(20, function() return ACHA("achados") ~= nil end)
check(ACHA("achados") and Onibus.e.estoque.sucata >= 1 and Onibus.e.estoque.remedio >= 2, "Bento acha justamente o que mais falta: " .. (ACHA("achados") and table.concat(ACHA("achados").itens, " e ") or "nada"))
local achou = QUANTOS("achados")
ANDAR(8)
check(QUANTOS("achados") == achou, "uma vez por parada")

-- Abdias avisa antes; Íris prevê; Genival economiza
for id in pairs(Sob.todos()) do Sob.tira(id) end
Perigos.dispara({ tipo = "rajada", s = Onibus.e.s, forca = 1, lado = 1 })
check(near(ACHA("perigo").em, Config.PERIGO.AVISO), "sem ninguém para avisar: " .. ACHA("perigo").em .. " s")
local abdias = SOBE("abdias")
Perigos.dispara({ tipo = "rajada", s = Onibus.e.s, forca = 1, lado = 1 })
check(near(ACHA("perigo").em, Config.PERIGO.AVISO + G.AVISO.abdias) and ACHA("fala").id == "abdias", "com o Abdias: " .. ACHA("perigo").em .. " s e o chiado")
SOBE("caramelo")
Perigos.dispara({ tipo = "rajada", s = Onibus.e.s, forca = 1, lado = 1 })
check(near(ACHA("perigo").em, Config.PERIGO.AVISO + G.AVISO.abdias), "os avisos não somam, vale o maior")
abdias.faltas = 1
Perigos.dispara({ tipo = "rajada", s = Onibus.e.s, forca = 1, lado = 1 })
check(near(ACHA("perigo").em, Config.PERIGO.AVISO + G.AVISO.caramelo), "com fome o Abdias não ajuda")
abdias.faltas = 0

local iris = SOBE("iris")
table.insert(Perigos.lista(), { tipo = "granizo", s = Onibus.e.s + 900, forca = 1, lado = 1 })
iris.ajuda = 0
ANDAR(0.4)
local prev = ACHA("previsao")
check(prev and prev.quem == "Íris" and #prev.lista >= 1 and string.find(ACHA("fala").texto, string.lower(prev.lista[1].titulo), 1, true), "Íris prevê: " .. ACHA("fala").texto)

local aut = Onibus.autonomia()
local genival = SOBE("genival")
ANDAR(0.4)
check(near(Onibus.autonomia() / aut, 1 / G.DIESEL, 0.12) and #Onibus.e.cargas >= 1, string.format("com o Genival o diesel rende: %.1f km viram %.1f", aut, Onibus.autonomia()))

-- Cabo Nunes: come por dois até ser descoberto; depois remenda a lataria
local nunes = SOBE("nunes")
Onibus.e.estoque.comida = 6
local agora = nunes.sentou
nunes.come = 0
ANDAR(0.4)
local intervalo = nunes.come - require(MODS.Relogio).agora()
check(intervalo < G.COME * 0.5 + 1, string.format("o cabo come de novo em %.0f s", intervalo))
Onibus.e.casco = 50
nunes.ajuda = 0
ANDAR(1)
check(Onibus.e.casco <= 50.01, "enquanto mente, não conserta nada")
AO_LADO("nunes")
local remedio = DE(B).mochila and Onibus.e.estoque.remedio
PEDE(B, "gente", "nunes", "revista")
check(nunes.flagra and Onibus.e.estoque.remedio == remedio + 1 and Bordo.def("Gente_nunes").sub == "Nunes" and ACHA("flagra").id == "nunes", "revistado, confessa e entrega os remédios")
nunes.ajuda = 0
ANDAR(G.LATARIA.CADA + 1)
check(Onibus.e.casco >= 50 + G.LATARIA.PARADO, "e passa a remendar a lataria: " .. Onibus.e.casco)
check(Sob.quantos() == 4, "quatro no banco e o cachorro no chão")

-- o esconderijo do Genival: beira de estrada livre, aviso antes, some depois
FECHA_PORTAS(A)
local k = G.ESCONDIDO
Onibus.e.maiorS = k.S - 600
POE(k.S - 600, "A")
check(RS.Gente:GetAttribute("Escondido") == nil, "longe, ele não conta")
POE(k.S - 480, "A")
ANDAR(0.4)
local onde = RS.Gente:GetAttribute("Escondido")
check(onde ~= nil and ACHA("fala").id == "genival", "perto, ele conta: " .. ACHA("fala").texto)
local perto, encosta = 1e9, 0
for _, a in ipairs(SOLIDOS(false)) do
	if a.y1 > 0.7 and a.y0 < 5 then
		local dx, dz = onde.X - a.x, onde.Z - a.z
		local u, w = math.max(0, math.abs(dx * a.rx + dz * a.rz) - a.hx), math.max(0, math.abs(-dx * a.rz + dz * a.rx) - a.hz)
		perto = math.min(perto, math.sqrt(u * u + w * w))
	end
end
check(perto > 6, string.format("o esconderijo está em chão livre (%.1f studs até a coisa sólida mais perto)", perto))
local itens = 0
for m in pairs(require(MODS.Lugares).solto()) do
	local p = m.PrimaryPart.Position
	if (Vector3.new(p.X, 0, p.Z) - Vector3.new(onde.X, 0, onde.Z)).Magnitude < 8 then itens = itens + 1 end
end
check(itens == #k.ITENS, "com " .. itens .. " coisas para pegar")
local s, desvio = Rota.projeta(onde.X, onde.Z, "A")
check(desvio > 15 and desvio < 40 and math.abs(s - k.S) < 5, string.format("fora da pista, à direita (%.0f do eixo)", desvio))

-- refúgio do km 25
Onibus.e.diesel, Onibus.e.saudeMotor, Onibus.e.casco = 40, 90, 90
POE(Viagem.fim() - 220, "A")
check(ATE(0.4, function() return RS.Gente:GetAttribute("Escondido") == nil end) ~= nil and RS.Gente:GetAttribute("Escondido") == nil, "passou, o marcador some")
DIRIGE(A, Viagem.fim() + 66, { lado = "A", v = 40, para = true })
ESTACIONA(A)
ANDAR(1)
Partida.fechaPortao()
ATE(12, function() return ACHA("fim") ~= nil end)
local fim = ACHA("fim")
check(fim and fim.venceu and #fim.salvos == 5 and fim.desfecho ~= nil, "no refúgio com " .. (fim and #fim.salvos or 0) .. " sobreviventes: " .. tostring(fim and fim.desfecho))
local longe = 0
for _, id in ipairs(fim and fim.salvos or {}) do
	local f = RS.Gente:FindFirstChild(id)
	if f:GetAttribute("Estado") == "sai" then
		local c = Regra.le(f:GetAttribute("Caminho"))
		if c.comp > 120 or c.comp < 1 then longe = longe + 1 end
	end
end
check(longe == 0, "os lugares marcados do refúgio ficam perto da porta")
FIM()
