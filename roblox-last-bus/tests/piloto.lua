-- A viagem com a direção automática (Story: LASTBUS-PILOTO), pelo celular: quem dirige só segura o acelerador e toca nas escolhas.
-- LADO_PILOTO = "A" (posto) ou "B" (mercado). Usado por test_piloto_a e test_piloto_b, que rodam ao mesmo tempo.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 10
local LADO = LADO_PILOTO
PALCO.subir({ semente = SEMENTE_PILOTO or LADO == "B" and 23 or 7 }) -- SEMENTE_PILOTO: outros sorteios de perigos (rodar à mão)
local A = JOGADOR(501, "Bia")
LIGAR_APARELHO(A, "toque", 873, 393, 58)
local diag = RODAR_CLIENTE()
local N, Pil, E, D = CLI("Nucleo"), CLI("Piloto"), CLI("Entrada"), CLI("Direcao")
local Caminho = require(SHARED.Caminho)
local function placa() local o = GUI("Objetivo") return o and GUI("Titulo", o).Text or "" end
ANDAR(1) CLICAR(GUI("Jogar")) ANDAR(1)
USA("ABRIR A PORTA")
ENTRA(BUS("PortaF") and "F" or "T")
USA("DIRIGIR")
ANDAR(0.4)
check(N.dirigindo() and Pil.automatica(), "dirigindo com a direção automática, que é o padrão")
check(GUI("Pedal_esq") == nil and GUI("Pedal_dir") == nil and GUI("Pedal_acel") ~= nil and GUI("Pedal_freio") ~= nil, "no celular ficam só o acelerador e o freio")
for _, p in ipairs({ "PortaF", "PortaT" }) do if BUS(p) then CLICAR(GUI("Bus_" .. p:sub(1, 1):lower() .. p:sub(2))) ANDAR(0.2) end end
CLICAR(GUI("Bus_motor"))
ANDAR(0.6)
CLICAR(GUI("Bus_freio"))
ANDAR(0.2)

-- tudo que tem colisão na altura da carroceria, para ver se ela encosta em alguma coisa (inclusive poste que caiu e carro que voou)
local function encostando()
	local c = Onibus.chassi.CFrame
	local x, z, f, M = c.Position.X, c.Position.Z, c.LookVector, OnibusDados.CASCO
	for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x, 6.8, z), Vector3.new(60, 10, 60))) do
		if p.Name ~= "Terra" and p.Name ~= "Limite" and p:IsDescendantOf(workspace.Mapa) then
			local q = Caminho.solido(p.CFrame, p.Size)
			if q and CRUZA(q, x, z, M[3] / 2, M[1] / 2, f.X, f.Z) then return p.Parent.Name end
		end
	end
	return nil
end
local bateu, giro, torto, proxB = {}, 0, 0, 0
local function acelera(limite, cond)
	return ATE(limite, function()
		E.toque.acel = true -- o dedo não sai do acelerador, e é só isso
		local q = Pil.situacao()
		if q.plano and AGORA > (BUS("RajadaFim") or 0) + 1.5 then torto = math.max(torto, math.abs(q.fora)) end
		giro = math.max(giro, math.abs(D.volante))
		if AGORA >= proxB then
			proxB = AGORA + 0.12
			local n = encostando()
			if n then bateu[#bateu + 1] = string.format("%s em s %.0f", n, Onibus.e.s) end
		end
		return cond()
	end, 1 / 60)
end

-- a bifurcação: os botões aparecem no lugar das setas e o toque escolhe o lado
check(acelera(20, function() return Pil.escolha ~= nil end) and Pil.escolha.tipo == "rumo", "saindo da rodoviária aparece a escolha da bifurcação")
ANDAR(0.2)
check(GUI("Escolha") ~= nil and GUI("Escolha").Visible and GUI("Rotulo", GUI("Escolha_a")).Text == "POSTO" and GUI("Rotulo", GUI("Escolha_b")).Text == "MERCADO", "POSTO à esquerda e MERCADO à direita")
check(EST("Rumo") == "A", "sem escolher nada, o caminho é o do posto")
if LADO == "B" then
	CLICAR(GUI("Escolha_b"))
	ANDAR(0.2)
	check(EST("Rumo") == "B" and Pil.escolha.sel == "b", "o toque em MERCADO vale para a viagem")
	check(ACHA("rumo") ~= nil and ACHA("rumo").lado == "B", "e todo mundo fica sabendo")
end
check(acelera(40, function() return Onibus.e.s > Rota.SEPARA + 220 end) and Onibus.e.lado == LADO, "a estrada se divide e o ônibus entra no lado escolhido sozinho: " .. tostring(Onibus.e.lado))
check(Pil.escolha == nil or Pil.escolha.tipo ~= "rumo", "depois da divisão a escolha some")

-- a parada: sem diesel para chegar, o ônibus entra e estaciona no lugar certo
check(acelera(20, function() return Pil.escolha ~= nil end) and Pil.escolha.tipo == "parada" and Pil.escolha.sel == "a", "antes da parada: PARAR já vem marcado porque falta diesel")
ANDAR(0.2)
check(GUI("Rotulo", GUI("Escolha_a")).Text == "PARAR" and GUI("Rotulo", GUI("Escolha_b")).Text == "SEGUIR", "PARAR ou SEGUIR: " .. tostring(GUI("Titulo", GUI("Escolha")).Text))
check(acelera(60, function() return Pil.chegou ~= nil end), "chega à parada com o pé embaixo")
ANDAR(0.6)
local m = Rota.pontos(LADO == "B" and "mercado.Onibus1" or "posto.Onibus1")[1]
local p = Onibus.posicao()
local longe = math.sqrt((p.X - m[1]) ^ 2 + (p.Z - m[3]) ^ 2)
check(longe < 2 and math.abs(D.v) < 0.5 and Onibus.chassi.CFrame.LookVector.X > 0.99, string.format("para no lugar marcado: a %.1f studs, v %.1f", longe, D.v))
ANDAR(1.5)
check(math.abs(D.v) < 0.5, "e continua parado enquanto o dedo não solta o acelerador")
CLICAR(GUI("Bus_freio"))
ANDAR(1)
check(Onibus.estacionado() and placa():find("ACHEM DIESEL") ~= nil, "freio de mão puxado: estacionado, e o objetivo é achar diesel: " .. placa())
Onibus.e.diesel = 60 -- abastecer é assunto de test_cliente_viagem
E.toque.acel = false
ANDAR(4)

-- segue viagem até dentro do túnel
CLICAR(GUI("Bus_freio"))
ANDAR(0.3)
check(acelera(20, function() return D.v > 14 end), "solta o freio, acelera e o ônibus sai do pátio sozinho")
Onibus.e.saudeMotor = 100
check(acelera(150, function()
	Onibus.e.saudeMotor = math.max(Onibus.e.saudeMotor or 100, 80)
	for _, r in ipairs({ "FE", "FD", "TE", "TD" }) do if Onibus.e.pneus then Onibus.e.pneus[r] = 100 end end
	return Pil.chegou ~= nil and Pil.chegou.tipo == "tunel"
end), string.format("vai até o túnel sozinho: s %.0f", Onibus.e.s))
ANDAR(1)
check(Partida.noTunel() and math.abs(D.v) < 0.5, "para dentro do túnel, com a traseira depois do portão")
check(#bateu == 0, "não encosta em nada na viagem inteira: " .. table.concat(bateu, ", "):sub(1, 200))
check(torto < 2.2, string.format("fora das rajadas fica a menos de 2,2 studs da linha: %.1f", torto))
local l = {}
for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) end
check(#l == 0 and #ERRORS == 0, "nenhuma falha no aparelho nem no servidor " .. table.concat(l, " | ") .. table.concat(ERRORS, " | "):sub(1, 300))
FIM()
