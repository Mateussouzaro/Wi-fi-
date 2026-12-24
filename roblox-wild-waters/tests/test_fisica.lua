-- WILD-FATIA: matemática do barco (Shared/FisicaBarco): empuxo por pontos, motor/arrasto, giro, inclinação, e o
-- ControleBarco num barco montado (reserva de Parts) no mock.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
local F = require(SHARED.FisicaBarco)
local B = Config.BARCO
local G = 196.2
local N = #B.PONTOS
local MASSA = 60

local function alturas(y) local t = {} for i = 1, N do t[i] = y end return t end
local function sups(y) local t = {} for i = 1, N do t[i] = y end return t end

-- empuxo: equilíbrio = peso; mais fundo = mais força; fora da água = 0; nil = 0
local f, frac = F.empuxo(alturas(-B.CALADO), sups(0), 0, MASSA, G, B)
check(near(f, MASSA * G, 1e-6) and frac == 1, "no calado o empuxo iguala o peso (" .. f .. ")")
check(F.empuxo(alturas(-B.CALADO * 2), sups(0), 0, MASSA, G, B) > MASSA * G * 1.9, "mais fundo empurra mais")
check(F.empuxo(alturas(0.3), sups(0), 0, MASSA, G, B) == 0, "acima da água: sem força (não quica)")
check(F.empuxo(alturas(-1), {}, 0, MASSA, G, B) == 0, "pontos sem água (nil): sem força")
local fmax = F.empuxo(alturas(-50), sups(0), 0, MASSA, G, B)
check(near(fmax, MASSA * G * B.SUBMERSO_MAX / B.CALADO, 1e-6), "empuxo limitado em SUBMERSO_MAX")
check(F.empuxo(alturas(-B.CALADO), sups(0), -5, MASSA, G, B) > MASSA * G, "amortecimento freia a descida")
check(F.empuxo(alturas(-B.CALADO), sups(0), 5, MASSA, G, B) < MASSA * G, "amortecimento freia a subida")
local metade = { -B.CALADO, -B.CALADO, -B.CALADO, 1, 1, 1 }
local fm, frm = F.empuxo(metade, sups(0), 0, MASSA, G, B)
check(near(frm, 0.5) and near(fm, MASSA * G / 2, 1e-6), "metade dos pontos fora: metade da força")

-- simulação vertical (física a 240 Hz, força atualizada a 60 Hz como no Heartbeat): solto 1,5 stud acima, assenta no calado
local y, vy, forca, nan = 1.5, 0, 0, false
for passo = 1, 240 * 3 do
	if passo % 4 == 1 then forca = F.empuxo(alturas(y), sups(0), vy, MASSA, G, B) end
	vy = vy + (forca / MASSA - G) / 240
	y = y + vy / 240
	if y ~= y then nan = true end
end
check(not nan and math.abs(y + B.CALADO) < 0.05 and math.abs(vy) < 0.2, string.format("flutua no calado após 3 s (y=%.3f, vy=%.3f)", y, vy))

-- motor/arrasto: chega à VMAX sem passar; solto desacelera; ré vai à VMAX_RE
local function simular(acel, v0, s)
	local v, maxv = v0, v0
	for _ = 1, s * 60 do
		v = v + F.acelFrente(acel, v, B) / 60
		maxv = math.max(maxv, v)
	end
	return v, maxv
end
local v, maxv = simular(1, 0, 60)
check(math.abs(v - B.VMAX) < B.VMAX * 0.01 and maxv <= B.VMAX + 1e-6, string.format("velocidade máxima = VMAX (%.2f)", v))
check(F.arrastoQuad(B) > 0, "arrasto quadrático positivo (Config coerente)")
check(F.acelFrente(1, 0, B) == B.ACEL and F.acelFrente(1, 10, B) > F.acelFrente(1, 20, B), "aceleração cai com a velocidade")
local vs = simular(0, B.VMAX, 8)
check(vs < B.VMAX * 0.5 and vs > 0, string.format("sem acelerar desacelera (%.2f após 8 s)", vs))
local vr = simular(-1, 0, 60)
check(math.abs(vr + B.VMAX_RE) < 0.2, string.format("ré limitada em VMAX_RE (%.2f)", vr))
check(F.acelFrente(5, 0, B) == B.ACEL, "acelerador limitado a 1")
check(F.acelLateral(4, B) < 0 and F.acelLateral(-4, B) > 0, "quilha freia a derrapagem")

-- giro: direita = yaw negativo; parado gira pouco; em ré inverte
check(F.giro(1, 20, 1, B) < 0 and F.giro(-1, 20, 1, B) > 0, "leme direita = yaw negativo")
check(math.abs(F.giro(1, 0, 0, B)) <= B.GIRO_MAX * B.GIRO_MIN + 1e-9, "parado gira só o mínimo")
check(F.giro(1, -5, -1, B) > 0, "em ré o leme inverte")
check(near(math.abs(F.giro(1, 40, 1, B)), B.GIRO_MAX), "giro máximo em velocidade")
-- inclinação: proa sobe com a onda e com a velocidade, limitada
local p0 = F.inclinacao(0, 0, 0, 0, 12, 5, 0, 0, B)
local p1 = F.inclinacao(0.3, -0.3, 0, 0, 12, 5, 0, 0, B)
local p2 = F.inclinacao(0, 0, 0, 0, 12, 5, 1, 0, B)
check(p0 == 0 and p1 > 0 and near(p2, B.PROA_SOBE), "pitch: onda e velocidade levantam a proa")
local _, r1 = F.inclinacao(0, 0, -0.3, 0.3, 12, 5, 0, 0, B)
local _, r2 = F.inclinacao(0, 0, 0, 0, 12, 5, 1, 1, B)
check(r1 > 0 and r2 < 0, "roll: água mais alta a boreste levanta boreste; curva à direita inclina para dentro")
local pp, rr = F.inclinacao(50, -50, -50, 50, 12, 5, 1, 0, B)
check(pp <= B.INCLINACAO_MAX and rr <= B.INCLINACAO_MAX, "inclinação limitada (nunca vira)")
local cf = F.orientacao(0.7, 0, 0)
check(near(F.yawDe(cf), 0.7, 1e-6), "yawDe inverte orientacao")
check(near(F.difAngulo(0.1, 2 * math.pi - 0.1), 0.2, 1e-9), "difAngulo dá a volta")

-- ControleBarco num barco de verdade (reserva, sem malha) parado no calado
local BarcoModelo = require(MODS.BarcoModelo)
BarcoModelo.carregar = function() error("sem rede no teste") end
local Ctrl = require(SHARED.ControleBarco)
local T = require(SHARED.Terreno)
local x = 60
local barco, origem = BarcoModelo.criar(CFrame.new(x, Config.AGUA.NIVEL - B.CALADO, T.centro(x)))
check(origem == "reserva" and barco.PrimaryPart.Name == "Casco", "barco de reserva montado")
rawget(barco.PrimaryPart, "_p").AssemblyMass = MASSA
local res = Ctrl.passo(barco, 1 / 60, 0, 0, 0, G)
check(res and math.abs(res.empuxo - MASSA * G) < MASSA * G * 0.35 and res.frac == 1, "ControleBarco: empuxo perto do peso no calado (" .. tostring(res and res.empuxo) .. ")")
local fz = barco.PrimaryPart.Forca.Force
Ctrl.passo(barco, 1 / 60, 1, 0, 0, G)
local fz2 = barco.PrimaryPart.Forca.Force
check(fz2.Z < fz.Z - MASSA * B.ACEL * 0.5, "acelerar empurra para a proa (-Z)")
local y0 = Ctrl.passo(barco, 1, 0, 1, 0, G)
check(y0 ~= nil and barco.PrimaryPart.Alinhar.CFrame ~= nil, "leme atualiza a orientação alvo")
FIM()
