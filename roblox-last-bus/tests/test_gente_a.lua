-- LASTBUS-GENTE: os sobreviventes da cidade no servidor: aparecem na parada do braço escolhido, conversam, andam até o ônibus, esperam a porta, sentam num
-- banco que ninguém mais usa, comem, ajudam, furtam, são revistados, descem, e contam no final da viagem.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 21, destino = "curta", semPerigos = true })
local Sob, Dados, Regra = require(MODS.Sobreviventes), require(SHARED.GenteDados), require(SHARED.GenteRegra)
local G, XP = Config.GENTE, Config.XP
local A, B = JOGADOR(1, "Ana"), JOGADOR(2, "Bia")
ANDAR(1)
Tempestade.passo = function() end -- o Devorador fica no lugar
local function PASTA(id) return RS.Gente:FindFirstChild(id) end
local function ESTADO_DE(id) return PASTA(id) and PASTA(id):GetAttribute("Estado") end
check(RS:FindFirstChild("Gente") ~= nil and #RS.Gente:GetChildren() == 0, "na rodoviária ainda não tem ninguém")

IR(A, Onibus.paraMundo(8.4, 0, -18.4))
USAR(A, "ABRIR A PORTA")
EMBARCAR(A, "F")
EMBARCAR(B, "F")
USAR(A, "DIRIGIR")
FECHA_PORTAS(A)
PARTE(A)
ANDAR(0.5)
local function POE(s, lado, desvio)
	for n = math.floor(s / 100) - 3, math.floor(s / 100) + 8 do Mapa.monta(n) end
	local x, z, rumo = Rota.ponto(s, lado)
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(desvio or 9, 0, 0), 0)
	PEDE(A, "freio", false)
	ANDAR(0.3)
end
PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end

-- aparecem antes da parada, no braço por onde o ônibus foi
local parada = Rota.paradas[1]
Onibus.e.maiorS = 1200
POE(1200, "A")
check(#RS.Gente:GetChildren() == 0, "longe da parada, ninguém")
POE(parada.ini - 300, "A")
local ids = {}
for _, f in ipairs(RS.Gente:GetChildren()) do table.insert(ids, f.Name) end
check(#ids == G.POR_PARADA and ACHA("gente") and ACHA("gente").n == #ids, "chegando, dois esperam: " .. table.concat(ids, " e "))
local certos = 0
for _, id in ipairs(ids) do
	local q = Sob.de(id)
	if q.onde.lugar == "posto" and Dados.GENTE[id].onde.posto and PASTA(id):GetAttribute("Pos") == Vector3.new(q.x, q.y, q.z) and ESTADO_DE(id) == "espera" then certos = certos + 1 end
end
check(certos == #ids, "todos no posto, com posição e estado para os aparelhos desenharem")

-- estaciona
local v = Rota.pontos("posto.Onibus1")[1]
Onibus.move(CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(0, math.rad(v[4]), 0), 0)
ESTACIONA(A, { "T" })
ANDAR(0.3)

-- conversa: só de perto, com fala, pista e opções
local id = ids[1] == "caramelo" and ids[2] or ids[1]
local q, d = Sob.de(id), Dados.GENTE[id]
PEDE(B, "gente", id, "vem")
check(q.estado == "espera", "de dentro do ônibus ninguém convida")
check(DESCER(B, "T"), "Bia desce")
CAMINHA(B, Vector3.new(q.x + 2.5, 0, q.z - 2.5))
local pt = PONTO(B, "CONVERSAR")
check(pt and pt:GetAttribute("Sub") == d.nome and pt:GetAttribute("Lugar") == "fora", "botão de conversar com o nome: " .. tostring(pt and pt:GetAttribute("Sub")))
PEDE(B, "usar", pt:GetAttribute("Id"))
local ev = ACHA("conversa", B)
check(ev and ev.id == id and ev.texto == d.ola and ev.primeira and table.concat(ev.opcoes, ",") == "vem,revista,nao", "primeira conversa: a fala e três escolhas")
check(ACHA("fala") and ACHA("fala").menos == B.UserId, "os outros leem o balão; quem conversa lê no painel")
PEDE(B, "gente", id, "qualquercoisa")
PEDE(B, "gente", 7, "vem")
PEDE(B, "gente", "ninguem", "vem")
PEDE(B, "gente", id, "nao")
check(q.estado == "espera" and ACHA("fala").texto == d.nao, "AGORA NÃO: fica esperando, sem mágoa")

-- convida: volta andando pelas pegadas; porta fechada = espera e pede
PEDE(A, "porta", "T")
FECHA_PORTAS(A)
PEDE(B, "gente", id, "vem")
check(q.estado == "segue" and ESTADO_DE(id) == "segue" and Regra.le(PASTA(id):GetAttribute("Caminho")) ~= nil and ACHA("fala").texto == d.vem, "aceitou e veio andando")
local x0, z0 = q.x, q.z
ANDAR(1)
check(math.abs(math.sqrt((q.x - x0) ^ 2 + (q.z - z0) ^ 2) - G.ANDA) < 4, string.format("anda a %.0f studs/s", math.sqrt((q.x - x0) ^ 2 + (q.z - z0) ^ 2)))
ATE(12, function() return ACHA("fala").texto ~= d.vem end)
local w = Onibus.paraMundo(9.2, 0, OnibusDados.PORTAS[q.porta].z0 / 2 + OnibusDados.PORTAS[q.porta].z1 / 2)
check(q.estado == "segue" and math.abs(q.x - w.X) < 1 and math.abs(q.z - w.Z) < 1 and table.find(require(SHARED.Textos).GENTE.porta, ACHA("fala").texto), "porta fechada: espera ao lado e pede para abrir")
local xp0 = DE(B).xpViagem
PEDE(A, "porta", "T")
ATE(5, function() return q.estado == "bordo" end)
check(q.estado == "bordo" and q.assento == Regra.BANCOS[1] and PASTA(id):GetAttribute("Assento") == q.assento and ACHA("subiu").id == id and ACHA("subiu").n == 1, "abriu a porta, subiu: " .. tostring(q.assento))
check(DE(B).xpViagem == xp0 + XP.ACOLHE and DE(B).stats.acolheu == 1, "quem convidou ganha experiência")

-- o banco é dele
EMBARCAR(B, "T")
ANDAR(0.3)
PEDE(B, "senta", q.assento)
check(DE(B).assento == nil and Bordo.def(q.assento).ativo == false, "jogador não senta no colo, nem aparece o botão")
PEDE(B, "senta", "Fundo4")
check(DE(B).assento == "Fundo4", "banco vazio continua livre")
PEDE(B, "levanta")

--- Bia vai para o lado de quem está sentado (o botão de conversa pede para chegar perto)
local function AO_LADO(quem)
	local a = Sob.de(quem).assento and OnibusDados.ASSENTOS[Sob.de(quem).assento]
	ANDA_DENTRO(B, OnibusDados.maisPerto(a and a[1] or Regra.CHAO[1], a and a[3] or Regra.CHAO[2]))
end
--- põe alguém ao lado da porta e chama para dentro, como um jogador faria
local function SOBE(quem)
	if DE(B).bp then DESCER(B, "T") end
	local p = Onibus.paraMundo(14, 0, 3.5)
	IR(B, p)
	ANDAR(0.3)
	local g = Sob.poe(quem, p.X + 2, 0, p.Z, 0, { lado = Onibus.e.lado })
	PEDE(B, "gente", quem, "vem")
	ATE(6, function() return g.estado == "bordo" end)
	g.come = 1e9 -- a fome é testada à parte
	EMBARCAR(B, "T")
	return g
end
for k in pairs(Sob.todos()) do Sob.tira(k) end
check(#RS.Gente:GetChildren() == 0 and Sob.quantos() == 0 and J.vago("Fundo2"), "saíram todos: bancos livres")

-- Dona Zefa: comida que traz, café para o mais cansado, pratos a mais
Onibus.e.estoque.comida = 0
local zefa = SOBE("zefa")
check(zefa.estado == "bordo" and Onibus.e.estoque.comida == 1, "Dona Zefa sobe e traz uma comida")
check(near(zefa.ajuda, zefa.sentou + G.COMECO), "senta, descansa um pouco e começa a ajudar")
ATE(30, function() return ACHA("cafe") ~= nil end)
check(ACHA("cafe", A) and ACHA("cafe", B) and DE(A).cafe > require(MODS.Relogio).agora() + G.CAFE.DURA - 2 and (string.find(ACHA("fala").texto, "Bia") or string.find(ACHA("fala").texto, "Ana")), "na parada tem café para os dois: " .. ACHA("fala").texto)
local n1 = QUANTOS("cafe")
zefa.ajuda = 0
ANDAR(4)
check(QUANTOS("cafe") == n1 and BUS("Pratos") == 3 + G.PRATOS and Onibus.e.estoque.comida == 0, "um café por parada; depois ela cozinha sozinha: " .. BUS("Pratos") .. " pratos")
Onibus.att("Pratos", 0)
Onibus.guarda("comida")
zefa.ajuda = 1e9
ANDAR(0.3)
USAR(B, "COZINHAR")
check(BUS("Pratos") == 3 + G.PRATOS, "com ela na cozinha a comida rende: " .. BUS("Pratos") .. " pratos")

-- consumo: come do prato, bebe do filtro; sem nada fica com fome e para de ajudar
local pratos, agua = BUS("Pratos"), Onibus.e.agua
zefa.come = 0
ANDAR(0.4)
check(BUS("Pratos") == pratos - 1 and zefa.come > 0, "comeu um prato")
zefa.come = 0
ANDAR(0.4)
check(Onibus.e.agua == agua - 12, "bebeu do filtro")
Onibus.att("Pratos", 0)
for k in pairs(Onibus.e.estoque) do Onibus.e.estoque[k] = 0 end
zefa.come = 0
ANDAR(0.4)
check(zefa.faltas == 1 and PASTA("zefa"):GetAttribute("Fome") == true and Sob.tem("zefa") == nil and Sob.pratos() == 0, "sem comida: reclama e não ajuda")
Onibus.guarda("coxinha")
zefa.come = 0
ANDAR(0.4)
check(zefa.faltas == 0 and PASTA("zefa"):GetAttribute("Fome") == nil and not Onibus.tem("coxinha") and Sob.tem("zefa"), "uma coxinha resolve")
zefa.come = 0
Onibus.e.agua = 0
zefa.faltas, zefa.come = G.FALTAS, 0
ANDAR(0.6)
check(zefa.estado == "espera" and zefa.assento == nil and J.vago("Fundo2"), "com fome demais, desce na parada e desocupa o banco")

-- Seu Tião conserta o motor até onde dá sem peça
Onibus.e.saudeMotor, Onibus.e.casco = 50, 60
local tiao = SOBE("tiao")
check(Onibus.tem("sucata"), "Seu Tião traz sucata")
ANDAR(tiao.dentro.comp / G.SOBE + G.COMECO + 40)
check(Onibus.e.saudeMotor >= 74 and Onibus.e.saudeMotor <= G.OFICINA.MOTOR_ATE and Onibus.e.casco > 64, string.format("motor %.0f, lataria %.0f", Onibus.e.saudeMotor, Onibus.e.casco))

-- Valdo furta aos poucos, deixa pista, devolve quando é revistado e vira comerciante
for k in pairs(Onibus.e.estoque) do Onibus.e.estoque[k] = 0 end
for _ = 1, 3 do Onibus.guarda("agua") Onibus.guarda("comida") end
local valdo = SOBE("valdo") -- traz uma água
local antes = QUANTOS("legenda")
ANDAR(valdo.dentro.comp / G.SOBE + G.FURTO.COMECO + G.FURTO.CADA + 2)
local soma = Onibus.e.estoque.agua + Onibus.e.estoque.comida
check(valdo.furtos == 2 and soma == 5 and QUANTOS("legenda") > antes, "sumiram duas coisas do estoque, e deu para desconfiar: " .. ACHA("legenda", B).texto)
DE(B).bp.x, DE(B).bp.z = 1, -11
PEDE(B, "gente", "valdo", "revista")
check(not valdo.flagra, "da frente do ônibus não dá para revistar quem está no fundo")
AO_LADO("valdo")
PEDE(B, "gente", "valdo", "troca")
check(Onibus.e.estoque.agua + Onibus.e.estoque.comida == 5, "antes de ser pego ele não faz negócio")
PEDE(B, "gente", "valdo", "revista")
check(valdo.flagra and Onibus.e.estoque.agua + Onibus.e.estoque.comida == 7 and ACHA("flagra").id == "valdo" and ACHA("conversa", B).texto == Dados.GENTE.valdo.flagra and PASTA("valdo"):GetAttribute("Flagra"), "revistado: devolve tudo e confessa")
Onibus.guarda("sucata")
local s0 = Onibus.e.estoque.sucata
PEDE(B, "gente", "valdo", "troca")
check(Onibus.e.estoque.sucata == s0 - 1 and Onibus.e.estoque.agua + Onibus.e.estoque.comida == 9, "uma sucata vira água e comida")
ANDAR(G.FURTO.CADA + 5)
check(valdo.furtos == 0, "não furta mais")

-- revistar gente honesta magoa
local socorro = SOBE("socorro")
AO_LADO("socorro")
local quando = socorro.ajuda
PEDE(B, "gente", "socorro", "revista")
check(not socorro.flagra and socorro.magoa and socorro.ajuda >= quando + G.MAGOA and ACHA("conversa", B).texto == Dados.GENTE.socorro.revista and DE(B).stats.revistas == 2, "revistou a enfermeira à toa: a ajuda demora mais")
socorro.ajuda = 0
DE(A).e.vida, DE(A).e.sangra = 40, true
ANDAR(0.5)
check(DE(A).e.vida >= 40 + G.CURA.VIDA - 1 and not DE(A).e.sangra, "a enfermeira trata o mais ferido")
J.machuca(DE(B), 500)
check(DE(B).caido, "Bia caiu a bordo")
socorro.ajuda = 0
ANDAR(G.CURA.LEVANTA + 1)
check(not DE(B).caido, "e a enfermeira levantou")

-- Caramelo: sem banco, avisa do perigo, aceita carinho
local n0 = Sob.quantos()
local dog = SOBE("caramelo")
check(dog.estado == "bordo" and dog.assento == nil and Sob.quantos() == n0, "o cachorro não ocupa banco")
Perigos.dispara({ tipo = "rajada", s = Onibus.e.s, forca = 1, lado = 1 })
check(near(ACHA("perigo").em, Config.PERIGO.AVISO + G.AVISO.caramelo) and ACHA("fala").id == "caramelo", "late antes do perigo: " .. ACHA("perigo").em .. " s de aviso")
AO_LADO("caramelo")
DE(B).e.vida = 40
USAR(B, "FAZER CARINHO", true)
check(near(DE(B).e.vida, 40 + G.CARINHO.VIDA, 1) and ACHA("carinho"), "carinho faz bem: " .. DE(B).e.vida)
USAR(B, "FAZER CARINHO", true)
check(DE(B).e.vida < 41 + G.CARINHO.VIDA, "de novo, só daqui a pouco")

-- lotação
for _, k in ipairs({ "zefa", "bento", "iris" }) do SOBE(k) end
check(Sob.quantos() == G.MAX and Sob.vagas() == 0, "seis pessoas a bordo é o máximo")
local extra = SOBE("genival")
check(extra.estado == "espera" and string.find(ACHA("aviso", B).texto, "6 A BORDO"), "o sétimo não sobe: " .. ACHA("aviso", B).texto)
local bancos, dobro = {}, 0
for _, g in ipairs(Sob.aBordo()) do if g.assento then if bancos[g.assento] then dobro = dobro + 1 end bancos[g.assento] = true end end
check(dobro == 0, "cada um no seu banco")
check(QUANTOS("reencontro") == 1 or ATE(12, function() return QUANTOS("reencontro") == 1 end), "avó e neto se encontraram")

-- pedir para descer: só com o ônibus estacionado, e só quem dirige ou convidou
AO_LADO("iris")
Sob.de("iris").chamou = nil
PEDE(B, "gente", "iris", "desce")
check(Sob.de("iris").estado == "bordo", "quem não convidou não manda descer")
Sob.de("iris").chamou = B
PEDE(B, "gente", "iris", "desce")
check(Sob.de("iris").estado == "espera" and Sob.vagas() == 1, "Íris desce e abre lugar")

-- foi embora sem quem ficou: ninguém se machuca
FECHA_PORTAS(A)
POE(parada.fim + 260, "A")
ANDAR(0.5)
check(ESTADO_DE("iris") == "fora" and ESTADO_DE("genival") == "fora" and string.find(ACHA("legenda").texto, "porão"), "quem ficou se abrigou: " .. ACHA("legenda").texto)
PEDE(B, "gente", "zefa", "desce")
check(Sob.de("zefa").estado == "bordo", "na estrada ninguém desce")

-- fim: contam na experiência, no resultado e descem no abrigo
Onibus.e.casco, Onibus.e.saudeMotor = 90, 90
POE(3700, "A")
Onibus.e.diesel = 30
DIRIGE(A, require(SHARED.Viagem).fim() + 66, { lado = "A", v = 40, para = true })
ESTACIONA(A)
ANDAR(1)
local xpB = DE(B).xpViagem
PEDE(A, "levanta")
Partida.fechaPortao()
ATE(12, function() return ACHA("fim") ~= nil end)
local fim = ACHA("fim")
check(fim and fim.venceu and #fim.salvos >= 5, "chegaram com " .. (fim and #fim.salvos or 0) .. " sobreviventes")
check(fim and string.find(fim.desfecho or "", "bolo") ~= nil, "a frase do final fala da avó e do neto: " .. tostring(fim and fim.desfecho))
check(DE(B).xpViagem - xpB >= #fim.salvos * XP.SOBREVIVENTE, "cada um que chegou vale experiência")
local saindo = 0
for k in pairs(Sob.todos()) do if ESTADO_DE(k) == "sai" and Regra.le(PASTA(k):GetAttribute("Caminho")) then saindo = saindo + 1 end end
check(saindo == 4, "quatro descem e vão para os lugares marcados do abrigo (" .. saindo .. ")")
FIM()
