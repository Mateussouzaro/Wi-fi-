-- A roça com a direção automática (Story: LASTBUS-ROCA), pelo celular: do túnel do km 10 até o refúgio, só com o dedo no acelerador.
-- LADO_PILOTO = "A" (fazenda) ou "B" (cooperativa). Usado por test_piloto_roca_a e _b.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/aparelho.lua")
QUADROS_POR_S = 10
local LADO = LADO_PILOTO
PALCO.subir({ semente = SEMENTE_PILOTO or LADO == "B" and 23 or 7, destino = "longa" })
local A = JOGADOR(501, "Bia")
LIGAR_APARELHO(A, "toque", 873, 393, 58)
local diag = RODAR_CLIENTE()
local Pil, E, D = CLI("Piloto"), CLI("Entrada"), CLI("Direcao")
local Caminho, Viagem = require(SHARED.Caminho), require(SHARED.Viagem)
Tempestade.passo = function() end
ANDAR(1) CLICAR(GUI("Jogar")) ANDAR(1)
USA("ABRIR A PORTA")
ENTRA(BUS("PortaF") and "F" or "T")
USA("DIRIGIR")
ANDAR(0.4)
FECHA_PORTAS(A)
CLICAR(GUI("Bus_motor"))
ANDAR(0.6)
Onibus.e.maiorS = 3640
Onibus.e.diesel = 40
do
	local x, z, rumo = Rota.ponto(3640, "A")
	Onibus.move(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-90 - rumo), 0) * CFrame.new(9, 0, 0), 0)
end
Pil.zerar()
ANDAR(1)
CLICAR(GUI("Bus_freio"))
ANDAR(0.3)
check(Onibus.estacionado() == false, "na boca do túnel do km 10, sem o freio")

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
local bateu, torto, ondeTorto, proxB, buzinas = {}, 0, 0, 0, 0
local function acelera(limite, cond)
	return ATE(limite, function()
		E.toque.acel = true
		local q = Pil.situacao()
		if q.plano and AGORA > (BUS("RajadaFim") or 0) + 1.5 and math.abs(q.fora) > torto then torto, ondeTorto = math.abs(q.fora), Onibus.e.s end
		if AGORA >= proxB then
			proxB = AGORA + 0.12
			local n = encostando()
			if n then bateu[#bateu + 1] = string.format("%s em s %.0f", n, Onibus.e.s) end
			Onibus.e.saudeMotor = 100
			for _, r in ipairs({ "FE", "FD", "TE", "TD" }) do Onibus.e.pneus[r] = 100 end
			for _, h in ipairs(Perigos.bois()) do -- gente de verdade buzina quando o aviso manda
				if h.te > 0 and h.tb == 0 and MOCK_TIME > h.te + 1 then PEDE(A, "buzina") buzinas = buzinas + 1 end
			end
		end
		return cond()
	end, 1 / 60)
end
local function trecho(limite, s) return acelera(limite, function() return Onibus.e.s > s end) end

check(trecho(60, Rota.regioes[2].ini + 200), string.format("atravessa o túnel do km 10 sem parar: s %.0f", Onibus.e.s))
check(Pil.chegou == nil, "não estaciona no túnel de passagem")
-- a bifurcação da roça
check(acelera(90, function() return Pil.escolha ~= nil and Pil.escolha.tipo == "rumo" end), string.format("aparece a escolha da segunda bifurcação (s %.0f)", Onibus.e.s))
ANDAR(0.2)
check(GUI("Rotulo", GUI("Escolha_a")).Text == "FAZENDA" and GUI("Rotulo", GUI("Escolha_b")).Text == "COOPERATIVA", "FAZENDA à esquerda e COOPERATIVA à direita")
CLICAR(GUI(LADO == "B" and "Escolha_b" or "Escolha_a"))
ANDAR(0.2)
check(EST("Rumo") == LADO, "o toque vale para a viagem: " .. tostring(EST("Rumo")))
local parada = Rota.paradas[2]
check(trecho(40, parada.separa + 260) and Onibus.e.lado == LADO, "entra no lado escolhido sozinho: " .. tostring(Onibus.e.lado))
-- a parada
check(acelera(40, function() return Pil.escolha ~= nil end) and Pil.escolha.tipo == "parada" and Pil.escolha.sel == "a", "PARAR já vem marcado: falta serviço")
check(acelera(60, function() return Pil.chegou ~= nil end), "chega à parada com o pé embaixo")
ANDAR(0.6)
local m = Rota.pontos(LADO == "B" and "cooperativa.Onibus1" or "fazenda.Onibus1")[1]
local p = Onibus.posicao()
local longe = math.sqrt((p.X - m[1]) ^ 2 + (p.Z - m[3]) ^ 2)
check(longe < 2 and math.abs(D.v) < 0.5, string.format("para no lugar marcado: a %.1f studs", longe))
CLICAR(GUI("Bus_freio"))
ANDAR(1)
check(Onibus.estacionado() and EST("Pendente") == true, "estacionado, com serviço a fazer: " .. tostring(EST("Objetivo")))
if LADO == "B" then
	Lugares.registroAberto = function() return true end
	local c, t = OnibusDados.FORA.Radiador, Rota.pontos("torre_agua.Registro1")[1]
	local d = (Onibus.paraMundo(c[1], c[2], c[3]) - Vector3.new(t[1], t[2], t[3])).Magnitude
	check(d < Config.RADIADOR.MANGUEIRA_ALCANCE, string.format("onde o piloto automático para, a mangueira alcança a traseira: %.0f studs", d))
end
Onibus.e.diesel = 80
Lugares.aoAbastecer(nil, 60)
require(MODS.Tarefas).agua(DE(A), 200)
E.toque.acel = false
ANDAR(2)
check(EST("Pendente") == false, "serviço feito")
CLICAR(GUI("Bus_freio"))
ANDAR(0.3)
check(acelera(20, function() return D.v > 14 end), "o ônibus sai do pátio sozinho")
check(acelera(200, function() return Pil.chegou ~= nil and Pil.chegou.tipo == "tunel" end), string.format("vai até o refúgio sozinho: s %.0f", Onibus.e.s))
ANDAR(1)
check(Partida.noTunel() and math.abs(D.v) < 0.5, "para dentro do refúgio, com a traseira depois do portão")
check(#bateu == 0, "não encosta em nada no trecho inteiro: " .. table.concat(bateu, ", "):sub(1, 260))
check(QUANTOS("boi") == 0, "com a buzina, nenhum boi atropelado (" .. buzinas .. " buzinadas, " .. QUANTOS("boi") .. " batidas)")
check(Onibus.e.casco > 20, string.format("nem quem não tira o pé uma vez perde o ônibus neste trecho: casco %.0f", Onibus.e.casco))
check(torto < 2.2, string.format("fora das rajadas fica a menos de 2,2 studs da linha: %.1f em s %.0f", torto, ondeTorto))
print(string.format("casco %.0f, diesel %.0f, tempo %.0f s", Onibus.e.casco, Onibus.e.diesel, AGORA))
local l = {}
for k, e in pairs(diag.falhas) do table.insert(l, k .. ": " .. tostring(e):sub(1, 300)) end
check(#l == 0 and #ERRORS == 0, "nenhuma falha no aparelho nem no servidor " .. table.concat(l, " | ") .. table.concat(ERRORS, " | "):sub(1, 300))
FIM()
