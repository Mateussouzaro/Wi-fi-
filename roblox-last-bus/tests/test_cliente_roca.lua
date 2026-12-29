-- LASTBUS-ROCA: o trecho rural do lado do aparelho: a tela mostra a água que falta, os bois têm corpo e andam onde o servidor diz, a buzina abre
-- caminho, a direção automática freia para eles, o poeirão fecha a vista e passa, o tornado menor atravessa e some, o radiador seco solta vapor.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 8, destino = "longa" })
local A = JOGADOR(1, "Ana")
LIGAR_APARELHO(A, "teclado", 1366, 768, 58)
local diag = RODAR_CLIENTE()
local N, Clima, Boiada, Mini, Som = CLI("Nucleo"), CLI("ClimaVisual"), CLI("Boiada"), CLI("Tornadinho"), CLI("Som")
local Regra, Viagem = require(SHARED.BoiadaRegra), require(SHARED.Viagem)
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
CLICAR(GUI("Jogar"))
ANDAR(1)
-- na rodoviária o mapa também marca o destino
local Paineis = CLI("Paineis")
Paineis.abrir("mapa")
ANDAR(0.4)
local folha = GUI("Mapa")
local caixa = folha and folha:FindFirstChild("Destino")
check(caixa and caixa.Visible and not folha:FindFirstChild("Situacao").Visible, "antes de sair, o rodapé do mapa é a escolha do destino")
CLICAR(caixa:FindFirstChild("curta"))
ANDAR(0.6)
check(EST("Destino") == "curta" and Viagem.km() == 10, "marcou a viagem curta: km " .. Viagem.km())
check(ACHA("destino") and ACHA("destino").id == "curta", "e todos ficam sabendo")
CLICAR(caixa:FindFirstChild("longa"))
ANDAR(0.6)
check(EST("Destino") == "longa" and Viagem.km() == 25, "voltou para a longa: km " .. Viagem.km())
Paineis.fechar()
semFalhas("destino no mapa")
for i = #Perigos.lista(), 1, -1 do table.remove(Perigos.lista(), i) end -- os sorteados ficam de fora
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PEDE(A, "motor", true)
ANDAR(0.6)
local falas = {}
local original = Som.radio
Som.radio = function(chave, ...) falas[chave] = true return original(chave, ...) end
local function POE(s, lado, solto)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 12 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	PEDE(A, "freio", true)
	Onibus.e.lado = lado
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
	for r in pairs(Onibus.e.pneus) do Onibus.e.pneus[r] = 90 end
	ANDAR(0.4)
	if solto then PEDE(A, "freio", false) ANDAR(0.2) end
end

-- a mangueira do radiador solta: aviso, rádio, vapor branco e a barra de água na parada
POE(Rota.regioes[2].ini + 90, "A")
ANDAR(9)
check(falas.regiao2 == true, "o rádio conta que a cidade ficou para trás")
POE(Rota.regioes[2].ini + Config.RADIADOR.DEPOIS + 20, "A")
Onibus.e.maiorS = Onibus.e.s
ANDAR(1)
check(ACHA("tarefa") ~= nil, "a mangueira soltou")
Onibus.e.maiorS = Rota.regioes[2].ini + Config.RADIADOR.DEPOIS + 800
ANDAR(12)
check(falas.radiador == true, "o rádio explica o radiador")
check(BUS("Radiador") < 40, "vazou: " .. BUS("Radiador") .. "%")
semFalhas("mangueira")
local parada = Rota.paradas[2]
Onibus.e.diesel = 9
POE(parada.ini + 20, "A")
ANDAR(0.5)
local barra = GUI("PedeAgua")
check(barra ~= nil and barra.Visible and GUI("PedeDiesel") ~= nil and GUI("PedeDiesel").Visible, "perto da parada a tela mostra diesel e água")
local agua = Tarefas or require(MODS.Tarefas)
agua.agua(DE(A), 10)
ANDAR(0.6)
check(EST("TarefaFeito") == 10, "dez litros na conta")
semFalhas("parada")

Paineis.abrir("mapa")
ANDAR(0.4)
check(GUI("Mapa"):FindFirstChild("Destino").Visible == false and GUI("Situacao").Visible, "na estrada o destino já não muda")
Paineis.fechar()
-- boiada: corpos onde o servidor diz
local h
for _, b in ipairs(Perigos.bois()) do if b.braco == "T" then h = b end end
POE(h.s - 330, "A")
ANDAR(1)
local pasta = workspace:FindFirstChild("Boiada")
check(pasta ~= nil and #pasta:GetChildren() == Regra.quantos(h.n) + 1, "a boiada aparece no acostamento: " .. (pasta and #pasta:GetChildren() - 1 or 0) .. " bois")
local m = Boiada._manadas()[h.nome]
local function maiorErro()
	local pior = 0
	for i = 1, Regra.quantos(h.n) do
		local a = Boiada.onde(m, i, MOCK_TIME)
		local b = Perigos.boiEm(h, i, MOCK_TIME)
		pior = math.max(pior, (a - b).Magnitude)
	end
	return pior
end
check(maiorErro() < 0.05, "cada boi está onde o servidor diz")
local function corpos() -- quantos corpos estão mesmo no lugar da conta
	local r = 0
	for i = 1, Regra.quantos(h.n) do
		local b, p = pasta:FindFirstChild("Boi" .. i), Boiada.onde(m, i, MOCK_TIME)
		local meio, n = Vector3.new(), 0
		for _, q in ipairs(b:GetChildren()) do if q:IsA("BasePart") then meio, n = meio + q.Position, n + 1 end end
		meio = meio / n
		if (Vector3.new(meio.X, 0, meio.Z) - p).Magnitude < 4.5 and meio.Y > 1 and meio.Y < 8 then r = r + 1 end
	end
	return r
end
check(corpos() == Regra.quantos(h.n), "e o corpo dele também: " .. corpos())
h.te = MOCK_TIME
Perigos.publicaBoiada(h)
ANDAR(4)
check(maiorErro() < 0.05 and corpos() == Regra.quantos(h.n), "andando, continuam juntos")
-- casco preso na perna, e só o pelo muda de cor de um boi para outro
local molde = game.ReplicatedStorage:FindFirstChild("Efeitos"):FindFirstChild("boi_solto")
local solto, pintado, cascos = 0, 0, 0
for i = 1, Regra.quantos(h.n) do
	local b = pasta:FindFirstChild("Boi" .. i)
	for _, c in ipairs(b:GetChildren()) do
		local k, mat = c.Name:match("^Perna(%d)__(%a+)")
		local modelo = molde:FindFirstChild(c.Name)
		if mat and mat ~= "parede" then
			cascos = cascos + 1
			for _, o in ipairs(b:GetChildren()) do
				if o.Name:match("^Perna" .. k .. "__parede") then
					local agora, era = o.CFrame:PointToObjectSpace(c.Position), molde:FindFirstChild(o.Name).CFrame:PointToObjectSpace(modelo.Position)
					if (agora - era).Magnitude > 0.05 then solto = solto + 1 end
				end
			end
		end
		if not c.Name:find("__parede") and c:IsA("MeshPart") and c.Color ~= modelo.Color then pintado = pintado + 1 end
	end
end
check(cascos == 4 * Regra.quantos(h.n) and solto == 0, cascos .. " cascos, " .. solto .. " fora da perna")
check(pintado == 0, "casco, focinho e chifre guardam a cor deles: " .. pintado)
-- a direção automática enxerga os bois na frente
POE(h.s - 60, "A")
h.te = MOCK_TIME - 5
Perigos.publicaBoiada(h)
ANDAR(0.5)
local perto = Boiada.frente(Onibus.chassi.CFrame, -1, 20, 200)
check(perto ~= nil and perto > 20 and perto < 120, "boi na frente a " .. tostring(perto and math.floor(perto)) .. " studs")
h.tb = MOCK_TIME
Perigos.publicaBoiada(h)
ANDAR(5)
check(Boiada.frente(Onibus.chassi.CFrame, -1, 20, 200) == nil, "depois da buzina o caminho fica livre")
semFalhas("boiada")

-- poeirão: a vista fecha e volta
POE(5250, "A")
ANDAR(1)
local limpo = Clima.poeira
Perigos.dispara({ tipo = "poeirao", lado = 1, s = Onibus.e.s }, 0.5)
ANDAR(4)
check(limpo < 0.05 and Clima.poeira > 0.6, string.format("a poeira fecha: %.2f", Clima.poeira))
check(ATE(10, function() return falas.poeirao == true end), "o rádio comenta o poeirão assim que termina a fala que estava no ar")
ANDAR(Config.POEIRAO.DUR + 6)
check(Clima.poeira < 0.08, string.format("e passa: %.2f", Clima.poeira))
semFalhas("poeirão")

-- tornado menor
POE(5900, "A")
local ok = Perigos.dispara({ tipo = "tornadinho", lado = 1, s = Onibus.e.s }, 1)
check(ok, "o servidor manda o tornado menor")
ANDAR(4)
local onde = workspace:FindFirstChild("Tornadinho")
check(onde ~= nil and #onde:GetChildren() > 4, "ele aparece inteiro: " .. (onde and #onde:GetChildren() or 0) .. " partes")
local a, b = Mini.onde(), Perigos.tornadinho()
check(a and b and (a - b).Magnitude < 0.1, "no mesmo lugar do servidor")
check(TOCANDO("tornado") > 0, "com o zunido dele")
ANDAR(9)
check(workspace:FindFirstChild("Tornadinho") == nil and Mini.onde() == nil, "atravessa e some")
semFalhas("tornado menor")

-- radiador seco soltando vapor branco com o motor ligado
Onibus.e.maiorS = parada.fim + 400
POE(parada.fim + 300, "A")
ANDAR(9)
check(BUS("Ferve") > 20, "fervendo: " .. BUS("Ferve"))
check(falas.fervendo == true, "o rádio avisa que está fervendo")
semFalhas("fervendo")
check(#H.erros == 0 and #ERRORS == 0, "sem erros: " .. table.concat(H.erros, " | ") .. table.concat(ERRORS, " | "))
FIM()
