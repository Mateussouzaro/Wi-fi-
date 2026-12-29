-- LASTBUS-DIRECAO: o ônibus percorre a viagem inteira pelo braço LADO, para no lugar marcado, desvia do que está caído na pista e entra
-- no túnel sem encostar em nada sólido. Usado por test_caminho_a e test_caminho_b.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
PALCO.subir({ semente = 3, semPerigos = true, tudo = true })
Tempestade.passo = function() end
for n = -4, 42 do Mapa.monta(n) end
local solidos = SOLIDOS(false)
local A = JOGADOR(1, "Ana")
IR(A, Onibus.paraMundo(8.4, 0, -18.4))
PEDE(A, "porta", "F")
check(EMBARCAR(A, "F") and USAR(A, "DIRIGIR"), "assume o volante")
FECHA_PORTAS(A)
local _, sp, alvo = DESVIO_PARADA(LADO)
local caminho, travou = PLANEJA(solidos, LADO, -19, 53.6, 3930, { { sp, alvo } })
check(caminho ~= nil, "existe passagem para o ônibus no lado " .. LADO .. " (travou em s=" .. tostring(travou) .. ")")
local function desvio(s) return caminho(s) end
Onibus.e.lado, Onibus.e.diesel, Onibus.e.saudeMotor = LADO, 100, 100
PARTE(A)
local bateu, prox, pior = {}, 0, 0
local function vigia(s)
	if AGORA >= prox then
		prox = AGORA + 0.12
		local _, d = Rota.projeta(Onibus.posicao().X, Onibus.posicao().Z, LADO)
		pior = math.max(pior, math.abs(d - desvio(s)))
		for _, q in ipairs(BATENDO(solidos)) do
			local nome = q.p.Parent.Name .. "/" .. q.p.Name
			if not bateu[nome] then bateu[nome] = string.format("%s em s=%.0f (%.0f, %.0f) piloto em %.1f, plano %.1f, v %.0f", nome, s, q.x, q.z, d, desvio(s), Onibus.velocidade()) end
		end
	end
	return false
end
local t0 = AGORA
local ok = DIRIGE(A, sp, { lado = LADO, v = 50, para = true, desvio = desvio, vigia = vigia })
local tempo = AGORA - t0
local pos = Onibus.posicao()
local q = Rota.pontos(LADO == "B" and "mercado.Onibus1" or "posto.Onibus1")[1]
local d = (pos - Vector3.new(q[1], pos.Y, q[3])).Magnitude
check(ok and d < 20, string.format("encosta no lugar marcado (%.0f studs)", d))
check(tempo < 75, string.format("da rodoviária à parada em %.0f s", tempo))
PEDE(A, "freio", true)
ANDAR(0.5)
check(Onibus.estacionado(), "estacionado")
PEDE(A, "freio", false)
t0 = AGORA
check(DIRIGE(A, 3930, { lado = LADO, v = 50, desvio = function(s) return s > 3790 and desvio(s) * math.max(0, (3870 - s) / 80) or desvio(s) end, vigia = vigia }), "chega ao túnel")
print(string.format("lado %s: rodoviária -> parada %.0f s; parada -> túnel %.0f s; erro máximo do piloto %.1f studs", LADO, tempo, AGORA - t0, pior))
DIRIGE(A, 4066, { lado = LADO, v = 25, para = true, desvio = 0, vigia = vigia, limite = 20 })
check(Partida.noTunel(), "o ônibus inteiro cabe depois do portão (x " .. math.floor(Onibus.posicao().X) .. ")")
local lista = {}
for _, v in pairs(bateu) do table.insert(lista, v) end
check(#lista == 0, "sem raspar em nada: " .. table.concat(lista, "; "))
check(Onibus.e.casco == 100, "casco inteiro")
FIM()
