-- LASTBUS-GENTE: os sobreviventes do lado do aparelho: corpo no lugar certo com a sola no chão, marca na tela e pino no mapa, a ficha da conversa e as
-- respostas, a caminhada até a porta, o banco no ônibus em movimento, balão para quem vê e legenda para quem dirige, a turma e o final.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
PALCO.subir({ semente = 21, destino = "curta", semPerigos = true })
local Sob, Dados, Regra = require(MODS.Sobreviventes), require(SHARED.GenteDados), require(SHARED.GenteRegra)
local O = OnibusDados
local A = JOGADOR(1, "Ana")
LIGAR_APARELHO(A, "teclado", 1366, 768, 58)
local diag = RODAR_CLIENTE()
local N, Gente, Som, Paineis = CLI("Nucleo"), CLI("Gente"), CLI("Som"), CLI("Paineis")
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
CLICAR(GUI("Jogar"))
ANDAR(1)
Tempestade.passo = function() end
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end

-- três pessoas escolhidas no posto
local parada = Rota.paradas[1]
for n = math.floor(parada.ini / 100) - 6, math.floor(parada.ini / 100) + 8 do Mapa.monta(n) end
local x0, z0, rumo0 = Rota.ponto(parada.ini - 300, "A")
Onibus.e.maiorS = parada.ini - 300
Onibus.move(CFrame.new(x0, 0, z0) * CFrame.Angles(0, math.rad(-90 - rumo0), 0) * CFrame.new(9, 0, 0), 0)
ANDAR(0.3)
for id in pairs(Sob.todos()) do Sob.tira(id) end
for i, id in ipairs({ "zefa", "valdo", "caramelo" }) do
	local p = Rota.pontos("posto.Gente" .. i)[1]
	Sob.poe(id, p[1], p[2], p[3], p[4], { parada = 1, lado = "A", lugar = "posto" })
end
local v = Rota.pontos("posto.Onibus1")[1]
Onibus.move(CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(0, math.rad(v[4]), 0), 0)
ESTACIONA(A, { "T" })
ANDAR(1)

local function CORPO(id) return workspace:FindFirstChild("Gente_" .. id) end
local function PECA(id, nome)
	for _, p in ipairs(CORPO(id) and CORPO(id):GetChildren() or {}) do if string.match(p.Name, "^" .. nome .. "__") then return p end end
	return nil
end
--- O ponto mais baixo das peças de uma pessoa.
local function SOLA(id)
	local y = 1e9
	for _, p in ipairs(CORPO(id):GetChildren()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local c, s = p.CFrame, p.Size / 2
			y = math.min(y, c.Position.Y - math.abs(c.RightVector.Y) * s.X - math.abs(c.UpVector.Y) * s.Y - math.abs(c.LookVector.Y) * s.Z)
		end
	end
	return y
end
local tem, noLugar, noChao = 0, 0, 0
for _, id in ipairs({ "zefa", "valdo", "caramelo" }) do
	local q = Sob.de(id)
	if CORPO(id) and #CORPO(id):GetChildren() >= 8 then
		tem = tem + 1
		local t = PECA(id, "Tronco").Position
		if (Vector3.new(t.X, 0, t.Z) - Vector3.new(q.x, 0, q.z)).Magnitude < 0.9 then noLugar = noLugar + 1 end
		if math.abs(SOLA(id) - q.y) < 0.12 then noChao = noChao + 1 end
	end
end
check(tem == 3 and noLugar == 3, "as três pessoas têm corpo no ponto delas: " .. tem .. ", " .. noLugar)
check(noChao == 3, "com a sola no chão: " .. noChao .. string.format(" (%.2f, %.2f, %.2f)", SOLA("zefa"), SOLA("valdo"), SOLA("caramelo")))
local olhos, bocas = 0, 0
for _, p in ipairs(CORPO("zefa"):GetChildren()) do
	local n = string.match(p.Name, "^(%w-)__")
	if p.Transparency == 0 and (n == "Olho" or n == "Susto" or n == "Fecha") then olhos = olhos + 1 end
	if p.Transparency == 0 and string.sub(n or "", 1, 4) == "Boca" then bocas = bocas + 1 end
end
check(olhos == 1 and bocas == 1, "um par de olhos e uma boca por vez")
check(math.abs(PECA("zefa", "Cabeca").Position.Y - PECA("zefa", "PeE").Position.Y) > 3, "cabeça em cima, pés embaixo")

-- marca na tela, pino no mapa
local marca = GUI("Gente_valdo")
check(marca and marca.Visible and string.find(marca:FindFirstChild("Distancia").Text, "ALGUÉM ACENANDO"), "a tela mostra que tem alguém ali")
local pinos = 0
for _, f in ipairs(GUI("Radar"):GetChildren()) do if f.Name == "Carona" and f.Visible then pinos = pinos + 1 end end
check(pinos >= 2, "e o mapa do canto também: " .. pinos)
semFalhas("espera")

-- conversa
check(DESCER(A, "T"), "Ana desce")
local q = Sob.de("zefa")
CAMINHA(A, Vector3.new(q.x + 2, 0, q.z + 2.5))
ANDAR(0.8)
local alvo = CLI("Interacao").atual[1]
check(alvo and alvo.texto == "CONVERSAR" and alvo.sub == "Dona Zefa", "perto dela o botão é CONVERSAR")
BATE("E")
ANDAR(0.4)
local ficha = GUI("Conversa")
check(N.painel == "conversa" and ficha and ficha.Faixa.Titulo.Text == "DONA ZEFA" and ficha.Frase.Text == Dados.GENTE.zefa.ola, "abre a ficha com o nome e o que ela diz")
check(ficha.Pista.Text == Dados.GENTE.zefa.pista and ficha.Diz.Text == Dados.GENTE.zefa.diz, "a pista e a promessa, para decidir")
check(ficha.Retrato.Image ~= "" and not PG.LB_Fundo.Fundo.Visible, "com o retrato e sem escurecer o jogo")
check(ficha:FindFirstChild("Opcao_vem") and ficha:FindFirstChild("Opcao_revista") and ficha:FindFirstChild("Opcao_nao"), "três respostas")
check(string.find(ficha.Opcao_vem.Texto.Text, "^1 ") ~= nil, "no teclado, com o número da tecla")
ANDAR(3)
check(ficha.Frase.MaxVisibleGraphemes >= utf8.len(ficha.Frase.Text), "a frase terminou de aparecer")
check(not PG:FindFirstChild("FalaGente"), "quem lê a ficha não lê o balão de novo")
ANDAR(1)
local eu, dela = HRP(A).Position, Gente.de("zefa").base
local olha = (Vector3.new(eu.X, 0, eu.Z) - Vector3.new(dela.Position.X, 0, dela.Position.Z)).Unit:Dot(dela.LookVector)
check(olha > 0.5, string.format("ela se vira para quem conversa: %.2f", olha))
BATE("Two")
ANDAR(0.5)
ficha = GUI("Conversa")
check(ficha and ficha.Frase.Text == Dados.GENTE.zefa.revista, "tecla 2: revista, e a resposta chega na mesma ficha")
check(DE(A).stats.revistas == 1 and ACHA("frase") == nil, "o número não vira frase solta")
semFalhas("conversa")

-- sobe: anda até a porta, entra, senta, a sacola some do colo
CLICAR(ficha.Opcao_vem)
ANDAR(0.3)
check(N.painel == nil and not GUI("Conversa"), "VEM COM A GENTE fecha a ficha")
local antes = PECA("zefa", "Tronco").Position
ANDAR(0.5)
local depois = PECA("zefa", "Tronco").Position
check((depois - antes).Magnitude > 3, string.format("ela anda: %.1f studs em meio segundo", (depois - antes).Magnitude))
check(math.abs(SOLA("zefa")) < 0.7, string.format("com os pés no chão: %.2f", SOLA("zefa")))
ATE(12, function() return RS.Gente.zefa:GetAttribute("Estado") == "bordo" end)
check(ACHA("subiu") and ACHA("subiu").id == "zefa", "subiu no ônibus")
ANDAR(6)
local a = O.ASSENTOS[RS.Gente.zefa:GetAttribute("Assento")]
local carro = Onibus.modelo.Carroceria
local function NO_ONIBUS(id, nome) return carro.CFrame:PointToObjectSpace(PECA(id, nome).Position) + Vector3.new(0, O.CENTRO_Y, 0) end
local l = NO_ONIBUS("zefa", "Quadril")
check(math.abs(l.X - a[1]) < 0.5 and math.abs(l.Z - a[3]) < 0.6 and l.Y > a[2] and l.Y < a[2] + 1.4, string.format("sentada no banco dela: (%.2f, %.2f, %.2f) no banco (%.2f, %.2f, %.2f)", l.X, l.Y, l.Z, a[1], a[2], a[3]))
check(NO_ONIBUS("zefa", "PeE").Y > O.PISO - 0.1, string.format("os pés não furam o piso: %.2f", NO_ONIBUS("zefa", "PeE").Y))

-- o cachorro vai para o corredor
q = Sob.de("caramelo")
CAMINHA(A, Vector3.new(q.x + 2, 0, q.z + 2.5))
ANDAR(0.6)
BATE("E")
ANDAR(0.4)
check(GUI("Conversa") and GUI("Conversa"):FindFirstChild("Opcao_vem"), "dá para chamar o Caramelo")
BATE("One")
ATE(16, function() return RS.Gente.caramelo:GetAttribute("Estado") == "bordo" end)
ANDAR(6)
l = NO_ONIBUS("caramelo", "Tronco")
check(math.abs(l.X - Regra.CHAO[1]) < 1.2 and math.abs(l.Z - Regra.CHAO[2]) < 1.2 and l.Y > O.PISO and l.Y < O.PISO + 1.6, string.format("deitado no corredor: (%.2f, %.2f, %.2f)", l.X, l.Y, l.Z))
semFalhas("a bordo")

-- longe da pessoa a ficha se fecha sozinha
q = Sob.de("valdo")
CAMINHA(A, Vector3.new(q.x + 2, 0, q.z + 2.5))
ANDAR(0.6)
BATE("E")
ANDAR(0.4)
check(N.painel == "conversa" and GUI("Conversa").Faixa.Titulo.Text == "VALDO MASCATE" or N.painel == "conversa" and string.find(GUI("Conversa").Faixa.Titulo.Text, "VALDO"), "conversa com Valdo")
CAMINHA(A, Vector3.new(q.x + 24, 0, q.z + 12))
ANDAR(0.6)
check(N.painel == nil, "andou para longe: a ficha se fecha")

-- balão para quem vê
local camAntes = CLI("Camera").cena
CLI("Camera").cena = function() return CFrame.lookAt(Vector3.new(q.x + 6, 6, q.z + 14), Vector3.new(q.x, 4, q.z)), 60 end
ANDAR(0.3)
ACHA("fala")
Sob.fala(q, "Negócio da China, freguês.")
ANDAR(0.2)
local balao
for _, o in ipairs(PG:GetChildren()) do if o.Name == "FalaGente" then balao = o end end
check(balao and balao.Adornee == PECA("valdo", "Cabeca") and GUI("Frase", balao).Text == "Negócio da China, freguês.", "o balão fica na cabeça de quem fala")
check(TOCANDO("conversa_a") >= 1, "com a voz dele")
ANDAR(5)
check(not balao.Parent, "e some depois de lido")
CLI("Camera").cena = camAntes
-- e legenda para quem não vê
EMBARCAR(A, "T")
CLI("Camera").cena = function() return Onibus.modelo.Chassi.CFrame * CFrame.new(0, 2, -14), 60 end -- olhando a pista
ANDAR(0.3)
Sob.fala(Sob.de("zefa"), "Olha a estrada, meu filho!")
ANDAR(0.3)
local leg = GUI("Legenda")
check(leg and leg.Visible and string.find(CLI("Hud").u.legendaTexto.Text, "Olha a estrada", 1, true), "de costas para ela, o motorista lê na legenda")
CLI("Camera").cena = camAntes

-- com o ônibus andando, ela fica no banco
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
ANDAR(0.5)
local pior = 0
local perto0 = NO_ONIBUS("zefa", "Quadril")
for i = 1, 20 do
	Onibus.move(Onibus.cf() * CFrame.new(0, 0, -2.2) * CFrame.Angles(0, 0.01, 0), 0)
	ANDAR(0.05)
	pior = math.max(pior, (NO_ONIBUS("zefa", "Quadril") - perto0).Magnitude)
end
check(pior < 0.35, string.format("com o ônibus andando ela não sai do banco: %.2f studs", pior))

-- turma e resultado
Paineis.abrir("equipe")
ANDAR(0.4)
local carona = GUI("Carona", PG.LB_Paineis)
check(carona and carona.Visible and carona:FindFirstChild("Carona_zefa") and carona:FindFirstChild("Carona_caramelo") and carona.Conta.Text == "A BORDO\n1 DE 6", "a turma mostra quem viaja junto: " .. (carona and carona.Conta.Text or "?"))
Sob.de("zefa").ficha:SetAttribute("Fome", true)
ANDAR(0.5)
check(GUI("Carona_zefa").Situacao.Text == "COM FOME", "e quem está com fome")
Paineis.fechar()
Paineis.mostrarFim({ t = "fim", venceu = true, motivo = "vitoria", km = 10, tempo = 300, juntos = 1, total = 1, salvos = { "zefa", "caramelo" }, desfecho = Regra.desfecho({ "zefa", "caramelo" }),
	jogadores = { { uid = 1, nome = "Ana", prof = "motorista", titulo = "CORAÇÃO DE ÔNIBUS", frase = "convidou 2 para subir", xp = 210, total = 300 } } })
ANDAR(0.4)
local fim = GUI("Fim")
check(fim and fim.Frase.Text == Regra.desfecho({ "zefa", "caramelo" }) and GUI("Resgatados") and GUI("Salvo_zefa") and GUI("Salvo_caramelo"), "o final conta quem foi resgatado: " .. tostring(fim and fim.Frase.Text))
semFalhas("turma e final")
FIM()
