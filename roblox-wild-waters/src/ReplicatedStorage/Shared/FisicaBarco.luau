-- Wild Waters: matemática PURA do barco (sem Instances): empuxo por pontos do casco, motor/arrasto, giro e orientação
-- alvo. Usada por Shared/ControleBarco no servidor (barco sem piloto) e no cliente do piloto. Story: WILD-FATIA.
-- Valores em Config.BARCO. Convenções Roblox: frente = -Z, yaw > 0 gira para a esquerda, pitch > 0 levanta a proa,
-- roll > 0 levanta o boreste (+X).
local FisicaBarco = {}

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

--- Empuxo vertical (força, N do Roblox) a partir das alturas do fundo nos pontos e da superfície da água em cada um
--- (nil = ponto fora da água). Mola por ponto k = m·g/(N·CALADO): no equilíbrio (todos com CALADO submerso) o empuxo
--- iguala o peso. Amortecimento vertical proporcional à fração submersa (c = 2ζ·m·√(g/CALADO)). Força só enquanto
--- submerso (sem quicar acima da água). -> força, fração de pontos submersos
function FisicaBarco.empuxo(fundos, superficies, vy, massa, g, B)
	local n = #fundos
	if n == 0 or massa <= 0 then return 0, 0 end
	local kp = massa * g / (n * B.CALADO)
	local f, sub = 0, 0
	for i = 1, n do
		local sup = superficies[i]
		if sup then
			local s = clamp(sup - fundos[i], 0, B.SUBMERSO_MAX)
			if s > 0 then
				f = f + kp * s
				sub = sub + 1
			end
		end
	end
	local frac = sub / n
	local c = 2 * B.AMORTECIMENTO * massa * math.sqrt(g / B.CALADO)
	f = f - c * vy * frac
	return f, frac
end

--- Arrasto quadrático derivado: na VMAX com acelerador 1 o motor empata com o arrasto (velocidade máxima exata).
function FisicaBarco.arrastoQuad(B) return (B.ACEL - B.ARRASTO_LIN * B.VMAX) / (B.VMAX * B.VMAX) end

--- Aceleração ao longo da proa (studs/s²) com acelerador em [-1, 1] e velocidade à frente v.
--- Ré: empuxo menor, calibrado para VMAX_RE.
function FisicaBarco.acelFrente(acel, v, B)
	acel = clamp(acel or 0, -1, 1)
	local q = FisicaBarco.arrastoQuad(B)
	local empurra
	if acel >= 0 then
		empurra = B.ACEL * acel
	else
		empurra = (B.ARRASTO_LIN * B.VMAX_RE + q * B.VMAX_RE * B.VMAX_RE) * acel
	end
	return empurra - (B.ARRASTO_LIN * v + q * v * math.abs(v))
end

--- Aceleração lateral (quilha): mata a derrapagem.
function FisicaBarco.acelLateral(vl, B) return -B.ARRASTO_LATERAL * vl end

--- Velocidade de giro (rad/s) do leme em [-1, 1] (+1 = direita = yaw negativo). Pouco giro parado; em ré inverte.
function FisicaBarco.giro(leme, v, acel, B)
	leme = clamp(leme or 0, -1, 1)
	local f = clamp(math.max(math.abs(v) / B.GIRO_V, math.abs(acel or 0) * 0.5), B.GIRO_MIN, 1)
	local sentido = v < -0.5 and -1 or 1
	return -leme * B.GIRO_MAX * f * sentido
end

--- yaw (rad) de um CFrame (olhando para -Z = 0)
function FisicaBarco.yawDe(cf)
	local l = cf.LookVector
	return math.atan2(-l.X, -l.Z)
end

--- diferença angular em [-pi, pi]
function FisicaBarco.difAngulo(a, b)
	local d = (a - b) % (2 * math.pi)
	if d > math.pi then d = d - 2 * math.pi end
	return d
end

--- Pitch e roll alvo: inclinação da água (proa/popa, bombordo/boreste) + proa sobe com a velocidade + inclina para
--- dentro da curva. Limitados a INCLINACAO_MAX (o barco nunca vira). fracV = v / VMAX.
function FisicaBarco.inclinacao(hProa, hPopa, hBomb, hBor, compr, larg, fracV, leme, B)
	local pitch = math.atan2(hProa - hPopa, compr) * B.ONDA_GANHO + B.PROA_SOBE * clamp(fracV, 0, 1)
	local roll = math.atan2(hBor - hBomb, larg) * B.ONDA_GANHO - (leme or 0) * B.INCLINAR_CURVA * clamp(math.abs(fracV), 0, 1)
	local L = B.INCLINACAO_MAX
	return clamp(pitch, -L, L), clamp(roll, -L, L)
end

--- CFrame (só rotação) da orientação alvo
function FisicaBarco.orientacao(yaw, pitch, roll)
	return CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
end

return FisicaBarco
