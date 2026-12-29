-- LASTBUS-SALAS: o terminal no servidor, com gente de mentira e um teleporte de mentira: entrar no ônibus, criar, código, amigos, tirar, viajar,
-- falhar, voltar.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
local VIAGENS, FALHA = {}, nil
local function teleporte(quem, dados, destino, tipo)
	table.insert(VIAGENS, { quem = quem, dados = dados, destino = destino, tipo = tipo })
	if FALHA then return false, FALHA, destino end
	return true, nil, destino or { id = "servidor" .. #VIAGENS }
end
local TP = { esquece = function() end, aoFalhar = function(fn) DESISTIU = fn end,
	paraPartida = function(quem, dados, destino) return teleporte(quem, dados, destino, "partida") end,
	paraServidor = function(quem, servidor, dados) return teleporte(quem, dados, servidor, "servidor") end }
PALCO.subir({ modo = "TERMINAL", teleporte = TP })
local T, C = require(MODS.Terminal), require(SHARED.Config).SALAS
local Textos = require(SHARED.Textos)
local AMIGOS = {}
T.amigo = function(plr, uid) return AMIGOS[plr.UserId .. "-" .. uid] == true or AMIGOS[uid .. "-" .. plr.UserId] == true end
T.sorte = RNG(5)
local function SALA(k, nome) return RS.Salas["Sala" .. k]:GetAttribute(nome) end
local function avisou(plr, chave)
	local e = ACHA("aviso", plr)
	return e and e.texto == Textos.SALAS[chave]
end
local function codigoDe(plr) local e = ACHA("codigo", plr) return e and e.codigo end
local OnibusDados = require(SHARED.OnibusDados)
--- Sentada no banco dela, dentro do ônibus da sala: presa, na altura do assento e olhando para onde o banco olha.
local function noLugar(plr)
	local k, i = plr:GetAttribute("Sala"), plr:GetAttribute("Lugar")
	local a = OnibusDados.TURMA[i]
	local m = SALA(k, "Onibus") * CFrame.new(a[1], a[2] + 1.5, a[3]) * CFrame.Angles(0, math.rad(a[4]), 0)
	local p = HRP(plr)
	return p.Anchored and (p.Position - m.Position).Magnitude < 0.05 and p.CFrame.LookVector:Dot(m.LookVector) > 0.99 and plr:GetAttribute("Assento") ~= nil
end

-- o cenário
do
	check(#H.erros == 0 and workspace:GetAttribute("Modo") == "TERMINAL" and workspace:GetAttribute("ServidorPronto"), "terminal de pé: " .. tostring(H.erros[1]))
	check(workspace:FindFirstChild("Onibus") == nil and Onibus.modelo == nil, "nenhuma partida começou")
	local t0, onibus, soltas = workspace.Mapa.Trecho0, {}, 0
	for _, m in ipairs(t0:GetChildren()) do
		local k = m:GetAttribute("Sala")
		if k then onibus[k] = (onibus[k] or 0) + 1 end
	end
	for k = 1, C.QUANTAS do
		check(onibus[k] == onibus[1] and onibus[k] >= 13 and SALA(k, "Estado") == "VAZIA" and SALA(k, "Base") and SALA(k, "Painel"), "plataforma " .. k .. " com o seu ônibus")
		for q = 1, k - 1 do
			if (SALA(k, "Base").Position - SALA(q, "Base").Position).Magnitude < 23 then soltas = soltas + 1 end
		end
	end
	check(soltas == 0, "plataformas separadas")
end

-- chegada no saguão
local ana = JOGADOR(1, "Ana")
do
	local p = PE(ana)
	check(p.Y > 0.5 and p.Y < 2.5 and not HRP(ana).Anchored and ana:GetAttribute("Sala") == nil, "nasce em pé no saguão, solta")
	check(ana:GetAttribute("XP") == 0, "e com os números dela")
end

-- os doze pontos de chegada: cabe uma pessoa em pé em cada um, com folga entre elas (dois nasciam dentro do balcão de informações)
do
	local Kit, presos, junto = require(MODS.Kit), {}, 99
	local pts = {}
	for i = 1, 12 do
		pts[i] = Kit.pontos("term_saguao", "Chegada" .. i)[1]
		-- só os móveis: piso, paredes e teto são conferidos no motor (tests/real/lugar_terminal.luau)
		for _, p in ipairs(workspace:GetPartBoundsInBox(pts[i] * CFrame.new(0, 3, 0), Vector3.new(3, 5, 3))) do
			local d, m = p.CFrame:PointToObjectSpace(pts[i].Position + Vector3.new(0, 3, 0)), p.Size / 2 -- o simulador devolve tudo o que está por perto
			local toca = math.abs(d.X) < m.X + 1.1 and math.abs(d.Y) < m.Y + 2.4 and math.abs(d.Z) < m.Z + 1.1
			local movel = p:IsDescendantOf(workspace.Mapa) and p.Parent.Name ~= "Chao" and not string.find(p.Parent.Name, "^term_") -- quem já nasceu ali não é móvel
			if toca and p.CanCollide and movel then table.insert(presos, i .. " em " .. p.Parent.Name) end
		end
		for q = 1, i - 1 do junto = math.min(junto, (pts[i].Position - pts[q].Position).Magnitude) end
	end
	check(#presos == 0, "ninguém nasce dentro de um móvel: " .. table.concat(presos, ", "))
	check(junto > 3.5, "nem em cima de outra pessoa: " .. junto)
end

-- entrar em um ônibus vazio: chegar perto e apertar; a sala nasce na hora
local function perto(plr, k)
	local p = workspace.Mapa.Trecho0["Plataforma" .. k].Position
	IR(plr, Vector3.new(p.X, 0, p.Z))
	return workspace.Mapa.Trecho0["Plataforma" .. k]:GetAttribute("Id")
end
do
	PEDE(ana, "usar", workspace.Mapa.Trecho0.Plataforma8:GetAttribute("Id"))
	check(SALA(8, "Estado") == "VAZIA" and ana:GetAttribute("Sala") == nil, "de longe o ônibus não atende")
	local id = perto(ana, 3)
	check(workspace.Mapa.Trecho0.Plataforma3:GetAttribute("Texto") == "ENTRAR NO ÔNIBUS 3" and workspace.Mapa.Trecho0.Plataforma3:GetAttribute("Sub") == "vazio · cabem 12", "o botão convida: " .. tostring(workspace.Mapa.Trecho0.Plataforma3:GetAttribute("Sub")))
	PEDE(ana, "usar", id)
	check(SALA(3, "Estado") == "ABERTA" and SALA(3, "Dono") == 1 and SALA(3, "Tam") == 12 and SALA(3, "Amigos") == false and SALA(3, "Nome") == "Ana" and ana:GetAttribute("Sala") == 3, "entrou no ônibus vazio: a sala 3 é da Ana, sem preencher nada")
	check(noLugar(ana), "Ana sentada no fundão")
	check(codigoDe(ana) and codigoDe(ana) >= 1000, "e com o código da sala")
	for k in pairs(RS.Salas.Sala3:GetAttributes()) do check(tostring(SALA(3, k)) ~= tostring(codigoDe(ana)), "o código não é público: " .. k) end
	PEDE(ana, "cria", { tam = 4 })
	check(avisou(ana, "dentro") and SALA(1, "Estado") == "VAZIA", "não cria outra estando em uma")
	PEDE(ana, "tamanho", 4)
	check(SALA(3, "Tam") == 4, "lá dentro ela muda o tamanho")
	check(SALA(3, "Trajeto") == C.TRAJETO, "a sala já vem com destino: " .. tostring(SALA(3, "Trajeto")))
	PEDE(ana, "trajeto", "curta")
	check(SALA(3, "Trajeto") == "curta", "e ela escolhe até onde vão")
end

-- entrar
local bia, caio, duda = JOGADOR(2, "Bia"), JOGADOR(3, "Caio"), JOGADOR(4, "Duda")
do
	PEDE(bia, "usar", perto(bia, 3))
	check(bia:GetAttribute("Sala") == 3 and noLugar(bia) and SALA(3, "N") == 2 and SALA(3, "Ids") == "1,2", "Bia entra no mesmo ônibus")
	check(HRP(bia).Position ~= HRP(ana).Position and codigoDe(bia) == codigoDe(ana), "em outro banco, com o mesmo código")
	check(workspace.Mapa.Trecho0.Plataforma3:GetAttribute("Sub") == "Ana · 2/4", "o botão conta quem está lá: " .. workspace.Mapa.Trecho0.Plataforma3:GetAttribute("Sub"))
	PEDE(bia, "trajeto", "longa")
	check(SALA(3, "Trajeto") == "curta" and avisou(bia, "dono"), "convidada não troca o destino")
	PEDE(caio, "entra", 7)
	check(avisou(caio, "vazia"), "sala que não existe ainda")
	PEDE(caio, "entra", 99)
	PEDE(caio, "entra", "3")
	check(caio:GetAttribute("Sala") == nil and #H.erros == 0, "pedido torto não derruba nada")
end

-- código e só amigos
do
	PEDE(ana, "privada", true)
	check(SALA(3, "Amigos") == true, "sala só de amigos")
	PEDE(caio, "entra", 3)
	check(avisou(caio, "amigos"), "estranho fica de fora")
	ANDAR(1)
	PEDE(caio, "codigo", "0000")
	check(avisou(caio, "codigo"), "código que não é código")
	PEDE(caio, "codigo", codigoDe(ana))
	check(caio:GetAttribute("Sala") == 3, "com o código entra")
	AMIGOS["4-1"] = true
	PEDE(duda, "entra", 3)
	check(duda:GetAttribute("Sala") == 3 and SALA(3, "N") == 4, "amiga da anfitriã entra direto")
	check(SALA(3, "Estado") == "SAINDO" and SALA(3, "Fim") > MOCK_TIME, "lotou: contagem")
end

-- tentar códigos em sequência não funciona
do
	local eva = JOGADOR(5, "Eva")
	PEDE(eva, "codigo", 1001)
	local antes = QUANTOS("aviso")
	PEDE(eva, "codigo", codigoDe(ana))
	check(avisou(eva, "espere") and eva:GetAttribute("Sala") == nil and QUANTOS("aviso") == antes + 1, "um código por vez")
	DESCONECTA(eva)
end

-- cancelar, tirar, sair, herdar
do
	PEDE(bia, "cancela")
	check(avisou(bia, "dono") and SALA(3, "Estado") == "SAINDO", "convidada não cancela")
	PEDE(ana, "cancela")
	check(SALA(3, "Estado") == "ABERTA", "a anfitriã cancela")
	ANDAR(1.2)
	PEDE(ana, "tira", 3)
	check(caio:GetAttribute("Sala") == nil and not HRP(caio).Anchored and avisou(caio, "fora") and PE(caio).Y > 0.5 and caio:GetAttribute("Assento") == nil, "Caio foi tirado e volta a andar")
	PEDE(caio, "codigo", codigoDe(ana))
	ANDAR(2)
	PEDE(caio, "codigo", codigoDe(ana))
	check(caio:GetAttribute("Sala") == nil and avisou(caio, "fora"), "e não volta nem com o código")
	local marca = bia:GetAttribute("Lugar")
	PEDE(ana, "saiSala")
	check(ana:GetAttribute("Sala") == nil and not HRP(ana).Anchored and SALA(3, "Dono") == 2 and SALA(3, "Nome") == "Bia", "Ana saiu: a sala é da Bia")
	check(bia:GetAttribute("Lugar") == marca and noLugar(bia), "quem ficou não muda de lugar")
end

-- corpo novo no meio da sala volta para o banco
do
	local velho = bia.Character
	velho:FindFirstChildOfClass("Humanoid").Health = 0
	ANDAR(3)
	check(bia.Character ~= velho and noLugar(bia), "redefiniu o personagem: volta para o mesmo banco")
	velho = caio.Character
	velho:FindFirstChildOfClass("Humanoid").Health = 0
	ANDAR(3)
	check(caio.Character ~= velho and not HRP(caio).Anchored and PE(caio).Y > 0.5, "e quem está andando volta ao saguão")
	HRP(caio).CFrame = CFrame.new(0, -60, 0)
	ANDAR(0.5)
	check(PE(caio).Y > 0.5, "ninguém cai no vazio")
end

-- viagem
do
	PEDE(bia, "parte")
	check(SALA(3, "Estado") == "SAINDO", "Bia manda partir")
	ANDAR(C.CONTAGEM + 0.5)
	local v = VIAGENS[#VIAGENS]
	check(#VIAGENS == 1 and v.tipo == "partida" and #v.quem == 2 and v.dados.jogadores[1] == 2 and v.dados.jogadores[2] == 4, "Bia e Duda viajam juntas")
	check(SALA(3, "Estado") == "VIAJANDO" and ACHA("viajando", duda) and not workspace.Mapa.Trecho0.Plataforma3:GetAttribute("Ativo"), "sala travada, tela de viagem")
	PEDE(caio, "entra", 3)
	check(avisou(caio, "saiu"), "não dá para entrar no ônibus que saiu")
	DESCONECTA(bia)
	check(SALA(3, "Estado") == "VIAJANDO", "uma já foi")
	-- a outra ficou para trás: o Roblox desistiu dela
	DESISTIU(duda, "Failure")
	check(SALA(3, "Estado") == "ABERTA" and SALA(3, "Dono") == 4 and ACHA("naoFoi", duda) and avisou(duda, "falhou"), "Duda ficou: a sala reabre com ela")
	PEDE(duda, "parte")
	ANDAR(C.JA + 0.5)
	check(#VIAGENS == 2 and VIAGENS[2].destino and VIAGENS[2].destino.id == "servidor1", "e a nova tentativa leva ao servidor onde a Bia está")
	DESCONECTA(duda)
	check(SALA(3, "Estado") == "VAZIA" and SALA(3, "Nome") == "", "todos foram: plataforma livre")
end

-- teleporte recusado de cara
do
	FALHA = "sem servidor"
	ANDAR(1)
	PEDE(ana, "sozinho")
	check(ana:GetAttribute("Sala") == 1 and SALA(1, "Tam") == 1 and SALA(1, "Estado") == "SAINDO", "sozinha: plataforma 1, já saindo")
	ANDAR(C.JA + 0.5)
	check(SALA(1, "Estado") == "ABERTA" and ana:GetAttribute("Sala") == 1 and avisou(ana, "falhou"), "não deu: continua na sala")
	FALHA = nil
	PEDE(ana, "saiSala")
	check(SALA(1, "Estado") == "VAZIA", "e pode sair")
end

-- entrada rápida
do
	ANDAR(1)
	PEDE(ana, "qualquer")
	check(ana:GetAttribute("Sala") == 1 and SALA(1, "Tam") == C.MAX and SALA(1, "Amigos") == false, "sem sala pública: abre uma de 12")
	PEDE(caio, "cria", { tam = 5, amigos = true })
	check(caio:GetAttribute("Sala") == 2, "Caio na 2, só amigos")
	local fabi, gil = JOGADOR(6, "Fabi"), JOGADOR(7, "Gil")
	PEDE(fabi, "qualquer")
	PEDE(gil, "qualquer")
	check(fabi:GetAttribute("Sala") == 1 and gil:GetAttribute("Sala") == 1 and SALA(1, "N") == 3, "quem tem pressa cai na sala pública")
	local vistas, repetida = {}, false
	for _, p in ipairs({ ana, fabi, gil }) do
		repetida = repetida or vistas[p:GetAttribute("Lugar")]
		vistas[p:GetAttribute("Lugar")] = true
	end
	check(not repetida, "cada um no seu banco")
end

-- os doze lugares
do
	PEDE(caio, "privada", false)
	PEDE(caio, "tamanho", 12)
	local gente = {}
	for i = 1, 11 do
		gente[i] = JOGADOR(20 + i, "P" .. i)
		PEDE(gente[i], "entra", 2)
	end
	local lugares, dentro = {}, true
	for i, p in ipairs(gente) do
		dentro = dentro and p:GetAttribute("Sala") == 2 and noLugar(p)
		for q = 1, i - 1 do dentro = dentro and (HRP(p).Position - HRP(gente[q]).Position).Magnitude > 2.4 end
		lugares[p:GetAttribute("Lugar")] = true
	end
	check(dentro and SALA(2, "N") == 12, "doze pessoas em doze lugares, sem ninguém em cima de ninguém")
	check(SALA(2, "Estado") == "SAINDO", "e o ônibus de 12 sai sozinho")
	PEDE(caio, "cancela")
	for _, p in ipairs(gente) do DESCONECTA(p) end
	check(SALA(2, "N") == 1 and SALA(2, "Dono") == 3, "foram embora do servidor: saem da sala")
end

-- código de outro terminal
do
	local Codigos = require(MODS.Codigos)
	Codigos.acha = function(c) return c == 7777 and "outro-servidor" or nil end
	local hugo = JOGADOR(8, "Hugo")
	ANDAR(2)
	PEDE(hugo, "codigo", 7777)
	local v = VIAGENS[#VIAGENS]
	check(v.tipo == "servidor" and v.destino == "outro-servidor" and v.dados.codigo == 7777, "a sala está em outro terminal: vai até lá")
	DESCONECTA(hugo)
end

-- as plataformas acabam
do
	for k = 1, 6 do PEDE(JOGADOR(40 + k, "Q" .. k), "cria", { tam = 2 }) end
	local ivo = JOGADOR(50, "Ivo")
	PEDE(ivo, "cria", { tam = 2 })
	check(avisou(ivo, "lotado"), "oito ônibus, oito salas")
	local antes = #VIAGENS
	PEDE(ivo, "sozinho")
	check(#VIAGENS == antes + 1 and VIAGENS[#VIAGENS].dados.jogadores[1] == 50, "sozinho viaja mesmo sem plataforma")
end

-- excesso de pedidos
do
	ANDAR(1.1)
	local n = QUANTOS("aviso")
	for _ = 1, 40 do PEDE(caio, "tamanho", 0) end
	check(QUANTOS("aviso") - n <= 8, "no máximo oito pedidos por segundo")
	PEDE(caio, "apagaTudo", "x")
	PEDE(caio, nil)
	check(#H.erros == 0, "nenhum erro no servidor: " .. tostring(H.erros[1]))
end
FIM()
