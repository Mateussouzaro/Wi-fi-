-- LASTBUS-SALAS: o lobby visto pelo celular da Ana: abertura, criar a sala, a turma dentro do ônibus, chamar gente, tirar, partir, cancelar, a viagem
-- que falha e a que vai, andar pelo terminal, entrar direto em um ônibus, lista, código, e o Studio, onde o mesmo servidor vira a partida.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 20
local VIAGENS, FALHA = {}, nil
local TP = { esquece = function() end, aoFalhar = function() end,
	paraPartida = function(quem, _, destino)
		table.insert(VIAGENS, quem)
		return FALHA == nil, FALHA, destino or { id = "servidor" .. #VIAGENS }
	end,
	paraServidor = function() return true end }
PALCO.subir({ modo = "TERMINAL", teleporte = TP })
local Lobby, Regra, Textos = require(MODS.Terminal), require(SHARED.Config).SALAS, require(SHARED.Textos)
Lobby.sorte = RNG(5)
Lobby.amigo = function() return false end
local ana, beto, caio = JOGADOR(1, "Ana"), JOGADOR(2, "Beto"), JOGADOR(3, "Caio")
LIGAR_APARELHO(ana, "toque", 800, 360, 58)
local diag = RODAR_CLIENTE()
local N, Cam, P, L, A = CLI("Nucleo"), CLI("Camera"), CLI("Paineis"), CLI("TerminalPaineis"), CLI("TerminalCena")
local function semFalhas(onde)
	local l = {}
	for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) diag.falhas[k] = nil end
	check(#l == 0, onde .. ": nenhum módulo do aparelho falhou " .. table.concat(l, " | "))
end
local function SALA(k, nome) return RS.Salas["Sala" .. k]:GetAttribute(nome) end
local function escrito(nome, raiz) local o = GUI(nome, raiz) local t = o and (o:FindFirstChild("Texto") or o) return t and t.Text or "" end
local function clica(nome) local b = GUI(nome) check(b ~= nil, "botão " .. nome .. " na tela") if b then CLICAR(b) end ANDAR(0.35) end
local function chao(v) return Vector3.new(v.X, 0, v.Z) end
local function recado() local o = GUI("Aviso") return o and o.Texto.Text or "" end

-- abertura
ANDAR(0.6)
semFalhas("abertura")
check(N.painel == "terminal" and N.escondido and Cam.cena ~= nil, "abre no menu do terminal, com a câmera passeando")
check(GUI("HudCriar") == nil and GUI("Movimento") and GUI("Movimento").Text:find("Nenhuma sala aberta") ~= nil, "menu conta as salas: " .. escrito("Movimento"))
check(CAM.CFrame.Position.Y > 3 and CAM.CFrame.Position.Y < 30 and CAM.FieldOfView < 60, "câmera de cena no pátio")
PEDE(beto, "cria", { tam = 2, amigos = false, sala = 6 }) ANDAR(0.4)
check(GUI("Movimento").Text:find("1 sala aberta") ~= nil, "a sala do Beto aparece na conta")
clica("Opcoes")
check(N.painel == "opcoes" and GUI("Mapa") == nil and GUI("VoltarTerminal") == nil, "opções do terminal, sem mapa nem volta")
clica("Fechar")
check(N.painel == "terminal", "fechar volta ao menu")

-- criar
clica("CriarSala")
check(N.painel == "criar" and escrito("Abrir") == "ABRIR A SALA", "painel de criar")
clica("Lugar1")
check(escrito("Abrir") == "VIAJAR SOZINHO" and escrito("Quantas") == "1", "um lugar: viaja sozinho")
clica("Menos")
check(escrito("Quantas") == "1", "menos que um não existe")
clica("Lugar12") clica("Mais")
check(escrito("Quantas") == "12", "doze é o máximo")
clica("Lugar2") clica("Mais")
check(escrito("Quantas") == "3", "dois mais um")
clica("SoAmigos")
clica("Abrir")
local k = ana:GetAttribute("Sala")
check(k ~= nil and SALA(k, "Tam") == 3 and SALA(k, "Amigos") == true and SALA(k, "Dono") == 1, "sala criada como pedida")
check(N.painel == "sala" and N.escondido, "a tela vira a sala da turma")
ANDAR(0.6)
--- Onde a câmera está dentro do ônibus, e se cada pessoa da turma aparece na parte da tela que o painel deixa livre.
local function camera() return A.carro(k).casa:PointToObjectSpace(CAM.CFrame.Position) end
local function vejo(...)
	local largura, meia = 800 / 360, math.tan(math.rad(CAM.FieldOfView / 2))
	for _, plr in ipairs({ ... }) do
		local v = CAM.CFrame:PointToObjectSpace(HRP(plr).Position + Vector3.new(0, 1.4, 0)) -- a cabeça
		local x, y = v.X / -v.Z / meia / largura, v.Y / -v.Z / meia -- -1 a 1
		if v.Z > -2 or x < -0.97 or x > 1 - 2 * A.ocupa or math.abs(y) > 0.9 then return false, plr.Name .. string.format(" em %.2f, %.2f", x, y) end
	end
	return true, "sim"
end
ANDAR(2)
local onde = camera()
check(math.abs(onde.X) < 3 and onde.Y > 6 and onde.Y < 11 and onde.Z > 0 and onde.Z < 15, "a câmera está dentro do ônibus, no corredor: " .. tostring(onde))
check(select(1, vejo(ana)), "e eu apareço sentada no fundão, ao lado do painel: " .. tostring(select(2, vejo(ana))))
check(ana:GetAttribute("Assento") ~= nil and CLI("Corpos").poses(ana).sentado == 1, "de joelhos dobrados, no banco")
check(escrito("CodigoSala"):find("CODIGO %d%d%d%d") ~= nil, "código no letreiro: " .. escrito("CodigoSala"))
check(GUI("Vaga3") ~= nil and GUI("Vaga4") == nil and escrito("Nome", GUI("Vaga1")) == "você" and escrito("Nome", GUI("Vaga2")) == "livre", "três lugares, o primeiro é meu")
check(GUI("Ajustes") ~= nil and GUI("Espera") == nil and escrito("Partir") == "COMEÇAR A PARTIDA", "quem criou começa a partida")

-- gente entrando pelo código, mudar e tirar
local codigo = tonumber(escrito("CodigoSala"):match("%d+"))
PEDE(beto, "saiSala") ANDAR(0.3)
PEDE(beto, "codigo", codigo) ANDAR(0.4)
check(beto:GetAttribute("Sala") == k and escrito("Nome", GUI("Vaga2")) == "Beto", "Beto entrou pelo código e aparece no lugar 2")
check(recado() ~= "", "aviso de quem entrou: " .. recado())
clica("MaisLugar")
check(SALA(k, "Tam") == 4 and GUI("Vaga4") ~= nil, "mais um lugar")
clica("Privada")
check(SALA(k, "Amigos") == false and escrito("Privada") == "TODO MUNDO", "aberta para todos")
check(SALA(k, "Trajeto") == "longa" and escrito("Onde", GUI("curta")):find("km 10") ~= nil, "os dois destinos aparecem para a anfitriã: " .. escrito("Onde", GUI("curta")))
clica("curta")
check(SALA(k, "Trajeto") == "curta", "um toque troca o destino")
clica("longa")
check(SALA(k, "Trajeto") == "longa", "e outro volta")
clica("Vaga2")
check(GUI("Tirar") ~= nil and beto:GetAttribute("Sala") == k, "um toque pergunta")
clica("Vaga2")
check(beto:GetAttribute("Sala") == nil and escrito("Nome", GUI("Vaga2")) == "livre", "o segundo tira")
PEDE(caio, "entra", k) ANDAR(0.3)

-- partir, cancelar
local function onibusDe(q)
	local r = {}
	for _, m in ipairs(workspace.Mapa.Trecho0:GetChildren()) do
		if m:GetAttribute("Sala") == q then for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then r[p] = p.CFrame end end end
	end
	return r
end
local parado = onibusDe(k)
local function noLugar()
	local longe = 0
	for p, cf in pairs(parado) do longe = math.max(longe, (p.Position - cf.Position).Magnitude, (p.CFrame.LookVector - cf.LookVector).Magnitude) end
	return longe
end
local function acesos(grupo)
	local n = 0
	for p in pairs(parado) do if p.Name:find("^" .. (grupo or "Farol") .. "__luz__") and p.Material == Enum.Material.Neon then n = n + 1 end end
	return n
end
--- Lugar de alguém em relação ao ônibus da sala, agora.
local function noBanco(plr) return A.carro(k).onde and A.carro(k).onde:ToObjectSpace(HRP(plr).CFrame).Position or Vector3.new() end
check(acesos() == 0 and acesos("LuzTeto") > 0 and workspace.TerminalLuz:FindFirstChild("LuzDentro") ~= nil, "luz de dentro acesa, faróis apagados")
check(select(1, vejo(ana, caio)), "Caio também aparece: " .. tostring(select(2, vejo(ana, caio))))
clica("Partir")
check(SALA(k, "Estado") == "SAINDO" and escrito("Partir") == "CANCELAR" and escrito("Contagem"):find("PARTIDA EM %d") ~= nil, "contagem em cima do botão, que agora cancela: " .. escrito("Contagem"))
check(acesos() > 0 and noLugar() < 0.01, "faróis acesos, ônibus parado")
clica("Partir")
check(SALA(k, "Estado") == "ABERTA" and escrito("Partir") == "COMEÇAR A PARTIDA" and GUI("Contagem") == nil and acesos() == 0, "cancelou: faróis apagados")
semFalhas("na sala")

-- a viagem que o Roblox não aceita: o ônibus sai com a turma dentro, e tudo volta
FALHA = "sem servidor"
clica("Partir")
local banco = { [ana] = A.carro(k).casa:ToObjectSpace(HRP(ana).CFrame).Position, [caio] = A.carro(k).casa:ToObjectSpace(HRP(caio).CFrame).Position }
ATE(12, function() return SALA(k, "Estado") == "ABERTA" and #VIAGENS > 0 end)
check(#VIAGENS >= 1 and #VIAGENS[1] == 2, "tentou levar os dois")
ANDAR(0.5)
check(SALA(k, "Estado") == "ABERTA" and N.painel == "sala" and GUI("Letreiro") == nil, "não deu: de volta à sala")
check(noLugar() < 0.01 and acesos() == 0, "ônibus de volta ao lugar")
for plr, p in pairs(banco) do check((A.carro(k).casa:ToObjectSpace(HRP(plr).CFrame).Position - p).Magnitude < 0.01, plr.Name .. " continua no banco") end
semFalhas("viagem que falhou")

-- a viagem que vai
FALHA = nil
local n0 = #VIAGENS
clica("Partir")
ATE(9, function() return SALA(k, "Estado") == "VIAJANDO" end)
local andou, solto, camSolta = 0, 0, 0
ATE(3.2, function()
	andou = math.max(andou, noLugar())
	for plr, p in pairs(banco) do solto = math.max(solto, (noBanco(plr) - p).Magnitude) end
	local c = A.carro(k).onde:PointToObjectSpace(CAM.CFrame.Position)
	camSolta = math.max(camSolta, math.abs(c.X), math.abs(c.Y - 8.8), math.abs(c.Z) - 15)
	return false
end)
check(#VIAGENS == n0 + 1 and andou > 12, string.format("o ônibus sai da plataforma (%.0f studs)", andou))
check(solto < 0.01, "a turma vai sentada dentro dele: " .. solto)
check(camSolta < 3 and select(1, vejo(ana, caio)), "e a câmera vai junto: " .. camSolta)
ANDAR(1)
check(GUI("Letreiro") ~= nil and escrito("Letreiro"):find("CAMINHO") ~= nil, "tela da viagem: " .. escrito("Letreiro"))
check(GUI("Onibus") ~= nil, "com o ônibus na estrada")
-- Ana continua aqui (o Roblox de mentira não leva): os outros foram, a trava do servidor desfaz a sala
DESCONECTA(caio)
ATE(Regra.TRAVA + 5, function() return ana:GetAttribute("Sala") == nil or SALA(k, "Estado") ~= "VIAJANDO" end)
ANDAR(0.5)
check(GUI("Letreiro") == nil, "quem não foi levado volta a ver o terminal")
semFalhas("viagem")
if ana:GetAttribute("Sala") then clica("SairSala") end

-- andando: botões de baixo, plataforma, lista e código
check(N.painel == nil and not N.escondido and Cam.cena == nil and GUI("HudCriar") ~= nil, "andando: botões na tela, câmera do jogador")
check(GUIS.TouchControlsEnabled == true, "com o direcional do Roblox")
local function perto(q)
	local p = workspace.Mapa.Trecho0["Plataforma" .. q].Position
	IR(ana, Vector3.new(p.X, 0, p.Z)) ANDAR(0.4)
end
perto(7)
check(GUI("HudUsar") ~= nil and escrito("HudUsar") == "ENTRAR NO ÔNIBUS 7" and escrito("Sub", GUI("HudUsar")) == "vazio · cabem 12", "perto do ônibus o botão convida: " .. escrito("HudUsar"))
clica("HudUsar")
check(ana:GetAttribute("Sala") == 7 and SALA(7, "Dono") == 1 and SALA(7, "Tam") == 12, "um toque e já estou dentro, sem preencher nada")
ANDAR(2.5)
check(N.painel == "sala" and escrito("Partir") == "COMEÇAR A PARTIDA" and GUI("Vaga12") ~= nil, "com os doze lugares e o botão de começar")
check(GUIS.TouchControlsEnabled == false and GUI("HudCriar") == nil, "sentada, o direcional sai")
local c7 = A.carro(7).casa:PointToObjectSpace(CAM.CFrame.Position)
check(math.abs(c7.X) < 3 and c7.Z > 0 and c7.Z < 15, "a câmera foi para o ônibus 7")
clica("SairSala")
check(ana:GetAttribute("Sala") == nil and N.painel == nil and workspace.TerminalLuz:FindFirstChild("LuzDentro") == nil and SALA(7, "Estado") == "VAZIA", "desci: o ônibus 7 volta a ficar livre")
check(GUIS.TouchControlsEnabled == true and Cam.cena == nil, "e volto a andar")
PEDE(beto, "cria", { tam = 1, sala = 5 }) ANDAR(0.2)
PEDE(beto, "saiSala") ANDAR(0.2)
PEDE(beto, "cria", { tam = 3, amigos = true, sala = 5 }) ANDAR(0.3)
clica("HudEntrar")
check(N.painel == "salas" and escrito("Ir", GUI("Sala5")) == "ENTRAR" and escrito("Ir", GUI("Sala7")) == "CRIAR" and escrito("Nome", GUI("Sala5")) == "Sala de Beto", "lista de salas em dia")
CLICAR(GUI("Ir", GUI("Sala5"))) ANDAR(0.4)
check(ana:GetAttribute("Sala") == nil and recado() == Textos.SALAS.amigos, "sala só de amigos recusa e avisa por cima do painel: " .. recado())
clica("TenhoCodigo")
check(N.painel == "codigo", "teclado do código")
local cod = tostring(ACHA("codigo", beto).codigo)
clica("Tecla" .. cod:sub(1, 1)) clica("Teclaapaga") clica("Tecla" .. cod:sub(1, 1))
for i = 2, 4 do CLICAR(GUI("Tecla" .. cod:sub(i, i))) end
ANDAR(0.6)
check(ana:GetAttribute("Sala") == 5 and N.painel == "sala", "quatro números e entrou, mesmo sendo só de amigos")
check(GUI("longa") ~= nil and GUI("curta") == nil, "convidada vê só o destino escolhido")
check(GUI("Ajustes") == nil and GUI("Partir") == nil and escrito("Cuida"):find("Beto") ~= nil and escrito("Espera") == "Beto começa a partida", "convidada espera: " .. escrito("Espera"))
clica("Vaga1") clica("Vaga1")
check(beto:GetAttribute("Sala") == 5, "convidada não tira ninguém")

-- por onde os ônibus passam ao sair e ao chegar: sem salto, dentro do pátio e do portão, sem encostar em outro ônibus nem em poste
do
	local LARG, COMP = 6.3, 23.9 -- metade
	local function cantos(cf)
		local r = {}
		for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do table.insert(r, cf:PointToWorldSpace(Vector3.new(q[1] * LARG, 0, q[2] * COMP))) end
		return r
	end
	local function separados(a, b) -- existe um eixo que separa os dois retângulos
		for _, cf in ipairs({ a, b }) do
			for _, e in ipairs({ cf.RightVector, cf.LookVector }) do
				local a0, a1, b0, b1 = math.huge, -math.huge, math.huge, -math.huge
				for _, p in ipairs(cantos(a)) do a0, a1 = math.min(a0, p:Dot(e)), math.max(a1, p:Dot(e)) end
				for _, p in ipairs(cantos(b)) do b0, b1 = math.min(b0, p:Dot(e)), math.max(b1, p:Dot(e)) end
				if a1 < b0 or b1 < a0 then return true end
			end
		end
		return false
	end
	local ruim = {}
	for q = 1, 8 do
		local casa = SALA(q, "Onibus")
		for nome, caminho in pairs({ sai = A.saida(casa.X, -casa.Z), chega = A.chegada(casa.X, -casa.Z) }) do
			local s, antes, fim, cf = 0, nil, false, nil
			while not fim and s < 900 do
				cf, fim = A.ponto(caminho, s)
				if antes and ((cf.Position - antes.Position).Magnitude > 1.05 or cf.LookVector:Dot(antes.LookVector) < 0.998) then ruim[nome .. q .. " salta em " .. s] = true end
				for _, p in ipairs(cantos(cf)) do
					local y = -p.Z
					if y < 118 and (math.abs(p.X) > 134 or y < 2.5) then ruim[nome .. q .. " sai do pátio"] = true end
					if y > 117 and y < 121 and (math.abs(p.X) < 72 or math.abs(p.X) > 112) then ruim[nome .. q .. " bate no portão"] = true end
				end
				for _, x in ipairs({ -60, 0, 60 }) do
					local p = cf:PointToObjectSpace(Vector3.new(x, 0, -112))
					if math.abs(p.X) < LARG + 1 and math.abs(p.Z) < COMP + 1 then ruim[nome .. q .. " bate no poste"] = true end
				end
				for o = 1, 8 do if o ~= q and not separados(cf, SALA(o, "Onibus")) then ruim[nome .. q .. " encosta no " .. o] = true end end
				antes, s = cf, s + 1
			end
			local ponta = nome == "sai" and A.ponto(caminho, 0) or cf
			if (ponta.Position - casa.Position).Magnitude > 0.05 or ponta.LookVector:Dot(casa.LookVector) < 0.999 then ruim[nome .. q .. " fora do lugar"] = true end
		end
	end
	local l = {}
	for r in pairs(ruim) do table.insert(l, r) end
	check(#l == 0, "os ônibus andam pelo pátio sem bater: " .. table.concat(l, "; "))
end

-- a câmera de dentro do ônibus mostra a turma inteira, com qualquer número de pessoas, em qualquer tela
do
	local pior, onde2, fundo = 0, "", 99
	for _, v in ipairs({ { 800, 360, 0.4 }, { 667, 375, 0.4 }, { 915, 412, 0.36 }, { 1024, 768, 0.36 }, { 1366, 768, 0.31 }, { 1920, 1080, 0.31 } }) do
		local razao = v[1] / v[2]
		for n = 1, 12 do
			local q = A.enquadra(n, razao, v[3])
			local cam = CFrame.new(q.x, q.y, q.z) * CFrame.Angles(0, math.pi - q.vira, 0) * CFrame.Angles(math.rad(-6.5), 0, 0)
			local meia = math.tan(math.rad(q.fov / 2))
			fundo = math.min(fundo, q.z)
			local e, d = 1, -1
			for i = 1, n do
				local a = require(SHARED.OnibusDados).TURMA[i]
				local p = cam:PointToObjectSpace(Vector3.new(a[1], a[2] + 3.05, a[3])) -- a cabeça
				local x, y = p.X / -p.Z / meia / razao, p.Y / -p.Z / meia
				local erro = math.max(-0.95 - x, x - (1 - 2 * v[3]) + 0.02, math.abs(y) - 0.82, p.Z + 6)
				if erro > pior then pior, onde2 = erro, string.format("tela %d, turma %d, lugar %d: %.2f, %.2f", v[1], n, i, x, y) end
				e, d = math.min(e, x), math.max(d, x)
			end
			if n == 5 and math.abs((e + d) / 2 + v[3]) > 0.06 then pior, onde2 = 1, string.format("tela %d fora do meio: %.2f", v[1], (e + d) / 2) end
		end
	end
	check(pior <= 0, "todos cabem na tela, fora do painel: " .. onde2)
	check(fundo > -15, "sem sair pela frente do ônibus: " .. fundo)
end

-- letreiros do cenário
local function placa(q, linha)
	local t = {}
	for _, o in ipairs(workspace.TerminalLuz["Letreiro" .. q]:GetDescendants()) do if o.ClassName == "TextLabel" then table.insert(t, o) end end
	table.sort(t, function(a, b) return a.Position.Y.Offset < b.Position.Y.Offset end)
	return t[linha].Text
end
check(placa(5, 1) == "TURMA DE BETO" and placa(5, 2):find("2/3") ~= nil, "letreiro da plataforma: " .. placa(5, 1) .. " | " .. placa(5, 2))
check(placa(7, 1) == "ONIBUS 7 LIVRE", "ônibus livre: " .. placa(7, 1))
local quadro = {}
for _, o in ipairs(workspace.TerminalLuz.Partidas:GetDescendants()) do if o.ClassName == "TextLabel" then quadro[o.Text] = true end end
check(quadro["BETO"] and quadro["2/3"] and quadro["SO AMIGOS"] and quadro["EMBARQUE"], "painel de partidas")
semFalhas("andando e lista")

-- fico de fora e vejo o ônibus da turma ir embora; quando todos já foram, chega outro no lugar dele
do
	clica("SairSala")
	check(ana:GetAttribute("Sala") == nil, "desci do ônibus do Beto")
	k = 5
	parado = onibusDe(5)
	check(acesos("LuzTeto") > 0, "o ônibus com gente tem a luz de dentro acesa")
	PEDE(beto, "parte")
	ATE(9, function() return SALA(5, "Estado") == "VIAJANDO" end)
	ANDAR(1.5)
	check(noLugar() > 2 and acesos() > 0, "o ônibus do Beto está saindo, faróis acesos")
	DESCONECTA(beto)
	ANDAR(0.3)
	check(SALA(5, "Estado") == "VAZIA" and noLugar() > 2, "a sala já está livre, e o ônibus ainda vai pela rua")
	local sumido, chegando = false, false
	ATE(60, function()
		sumido = sumido or A.carro(5).fora == true
		chegando = chegando or sumido and A.carro(5).jeito == "chega"
		return chegando and A.carro(5).caminho == nil
	end)
	check(sumido and chegando, "ele some na rua e outro entra pelo portão")
	check(noLugar() < 0.01 and acesos() == 0 and acesos("LuzTeto") == 0, "e para no lugar, apagado: " .. noLugar())
	-- quem entra enquanto o novo ainda está chegando encontra o ônibus no lugar
	perto(5)
	clica("HudUsar")
	check(ana:GetAttribute("Sala") == 5 and noLugar() < 0.01 and acesos("LuzTeto") > 0, "entro no ônibus novo")
	clica("SairSala")
	semFalhas("ônibus novo")
end

-- Studio: o mesmo servidor vira a partida
ANDAR(0.3)
clica("HudOpcoes") clica("Fechar")
H.vira() ANDAR(1.5)
check(workspace:GetAttribute("Modo") == "VIAGEM" and Onibus.modelo ~= nil, "o servidor virou a partida")
check(GUI("HudCriar") == nil and workspace:FindFirstChild("TerminalLuz") == nil and GUI("Objetivo") ~= nil, "o lobby saiu de cena e a viagem tem a interface dela")
check(N.painel == nil and not N.escondido, "sem menu no caminho")
semFalhas("virou a partida")
FIM()
