-- LASTBUS-SALAS: as telas do lobby em seis tamanhos, com 12 pessoas de nome comprido: todo texto cabe na própria caixa, todo botão fica dentro da
-- tela e nenhum cobre outro (nem os botões do Roblox); e quantas malhas o terminal desenha, dos lugares mais cheios, em cada qualidade.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
dofile("tests/ui_layout.lua")
QUADROS_POR_S = 12
local TP = { esquece = function() end, aoFalhar = function() end, paraPartida = function(_, _, d) return true, nil, d or { id = "x" } end, paraServidor = function() return true end }
PALCO.subir({ modo = "TERMINAL", teleporte = TP })
local Lobby, Textos = require(MODS.Terminal), require(SHARED.Textos)
Lobby.sorte = RNG(5)
Lobby.amigo = function() return true end
local COMPRIDO = "WWWWWWWWWWWWWWWWWWWW" -- 20 letras das mais largas: o maior nome que o Roblox deixa
local NOMES = { "Bia", COMPRIDO, "Duda", "MariaClara2014", "xX_Gabriel_Xx", "Ze", "PedroHenrique10", "SrtaValentina", "joaozinho_gamer", "Ana", "RafaelDoGrau157", "WWWWWWWWWWWWWWWWWWW2", "Leonardo_BR", "WWWWWWWWWWWWWWWWWWW3" }
local g = {}
for i, n in ipairs(NOMES) do g[i] = JOGADOR(500 + i, n) end
local bia = g[1]
LIGAR_APARELHO(bia, "toque", 800, 360, 58)
METODO(game:GetService("SocialService"), "CanSendGameInviteAsync", function() return true end)
local diag = RODAR_CLIENTE()
local N, T, P = CLI("Nucleo"), CLI("Terminal"), CLI("Paineis")
dofile("tests/telas_comum.lua")
local function emTodas(nome, prepara) EM_TODAS(nome, prepara, function() T.redesenhar() P.redesenhar() end, true) end
local function painel(nome) return function() P.fechar(true) P.abrir(nome) end end

ANDAR(1)
emTodas("abertura")
CLICAR(GUI("CriarSala"))
emTodas("criar", painel("criar"))
PEDE(g[14], "cria", { tam = 4, amigos = true, sala = 3 })
PEDE(g[2], "cria", { tam = 12, amigos = false, sala = 2 })
ANDAR(0.4)
emTodas("lista de ônibus", painel("salas"))
emTodas("código", function() painel("codigo")() CLICAR(GUI("Tecla4")) CLICAR(GUI("Tecla7")) end)
emTodas("opções", painel("opcoes"))
emTodas("ajuda", painel("ajuda"))
P.fechar(true)
N.avisar("andarTerminal")
IR(bia, RS.Salas.Sala4:GetAttribute("Base") * Vector3.new(0, 1, 10))
ANDAR(0.6)
check(N.painel == nil and CLI("Interacao").atual[1] ~= nil, "andando, com um ônibus ao alcance")
emTodas("andando, com aviso", function() T.aviso(Textos.SALAS.trava or "O Roblox não levou a turma agora. Tentem de novo.", 4) end)

-- quem criou, com a sala quase cheia: ajustes, tirar gente, chamar amigos, o botão grande e a contagem
PEDE(bia, "cria", { tam = 12, amigos = false, sala = 4 })
ANDAR(0.5)
emTodas("sozinha no ônibus")
for i = 3, 12 do PEDE(g[i], "entra", 4) end
ANDAR(0.5)
check(RS.Salas.Sala4:GetAttribute("N") == 11 and GUI("Partir") ~= nil, "onze pessoas com a dona da sala")
emTodas("dona da sala com 11")
PEDE(bia, "parte")
ANDAR(0.3)
emTodas("contagem da dona", function() PEDE(bia, "cancela") ANDAR(1.2) PEDE(bia, "parte") end)
PEDE(bia, "cancela")
ANDAR(1.2)
for i = 3, 12 do PEDE(g[i], "saiSala") end
PEDE(bia, "saiSala")
ANDAR(1)

-- convidada numa sala cheia de nomes compridos
PEDE(bia, "entra", 2)
ANDAR(0.5)
check(GUI("Espera") ~= nil and GUI("Partir") == nil, "convidada não tem o botão, tem o aviso de quem começa")
emTodas("convidada esperando a dona de nome comprido")
for i = 3, 12 do PEDE(g[i], "entra", 2) end
ANDAR(0.5)
check(RS.Salas.Sala2:GetAttribute("N") == 12 and bia:GetAttribute("Sala") == 2, "doze pessoas na sala")
emTodas("convidada na sala de 12")
ANDAR(12)
check(RS.Salas.Sala2:GetAttribute("Estado") == "VIAJANDO", "cheia, sai sozinha: " .. tostring(RS.Salas.Sala2:GetAttribute("Estado")))
emTodas("viajando")

-- o orçamento de peças do terminal (os mesmos limites das ruas em test_detalhe), com os ônibus no lugar
local Detalhe, LIMITE = CLI("Detalhe"), { 2200, 2650, 3500 }
for nome, o in pairs({ abertura = Vector3.new(118, 15, -92), saguao = Vector3.new(0, 8, 40), plataforma = Vector3.new(-20, 8, 14), patio = Vector3.new(90, 8, -30) }) do
	for q = 1, 3 do
		N.opcao("qualidade", q)
		CLI("Camera").cena = nil
		CAM.CFrame = CFrame.new(o)
		for _ = 1, 4 do Detalhe.passo() end
		local n = 0
		for _, d in ipairs(workspace.Mapa:GetDescendants()) do
			if d:IsA("MeshPart") and d.LocalTransparencyModifier < 1 and (d.Position - o).Magnitude < 720 then n = n + 1 end
		end
		check(n > 800 and n <= LIMITE[q], string.format("%s, qualidade %d: %d malhas desenhadas (limite %d)", nome, q, n, LIMITE[q]))
	end
end
local l = {}
for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) end
check(#l == 0, "nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
FIM()
