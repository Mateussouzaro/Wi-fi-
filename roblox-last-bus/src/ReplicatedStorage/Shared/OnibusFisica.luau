-- OnibusFisica: matemática PURA do ônibus (sem Instances). Quem aplica é Shared/OnibusControle, no aparelho do motorista.
-- Convenções do Roblox: frente = -Z, yaw > 0 vira para a esquerda. volante em [-1, 1], +1 = direita. Story: LASTBUS-DIRECAO
local F = {}

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
F.clamp = clamp

--- Limites atuais conforme peças e melhorias. e = { diesel, motor (ligado), saudeMotor, pneu (menor dos quatro), motorNivel, pneuNivel }
function F.limites(e, B)
	local vmax, forca, curva = B.VMAX * (1 + 0.08 * (e.motorNivel or 0)), 1 + 0.12 * (e.motorNivel or 0), 1 + 0.08 * (e.pneuNivel or 0)
	if (e.saudeMotor or 100) <= 25 then
		vmax = vmax * B.MOTOR_RUIM_VMAX
		forca = forca * 0.6
	end
	if (e.pneu or 100) <= 10 then
		vmax = vmax * B.PNEU_FURADO_VMAX
		curva = curva * 0.72
	end
	vmax = vmax * (1 - (e.ferve or 0)) -- radiador sem água
	if (e.especialista or 0) > 0 then curva = curva * 1.1 end
	return vmax, forca, curva
end

--- Marcha automática para a velocidade (com folga para não ficar trocando). -> 1..5
function F.marchaAuto(v, atual, B)
	local M = B.MARCHAS
	local n = clamp(atual or 1, 1, #M)
	while n < #M and v > M[n].ate * 0.96 do n = n + 1 end
	while n > 1 and v < M[n - 1].ate * 0.72 do n = n - 1 end
	return n
end

--- Giro do motor 0..1 (som e conta-giros).
function F.rpm(v, marcha, acel, ligado, B)
	if not ligado then return 0 end
	if type(marcha) ~= "number" then return 0.18 + 0.5 * math.abs(acel or 0) end
	local M = B.MARCHAS
	local de = marcha > 1 and M[marcha - 1].ate * 0.55 or 0
	return clamp(0.22 + 0.74 * (math.abs(v) - de) / (M[marcha].ate - de), 0.18, 1)
end

--- Aceleração para a frente (studs/s²).
--- p = { acel 0..1, freio 0..1, marcha = "R" | "N" | 1..5, ligado, travado (freio de mão) }, v = velocidade para a frente.
function F.acelera(p, v, vmax, forca, B)
	local a = -B.ARRASTO_LIN * v
	if p.travado then return clamp(-v * 6, -B.FREIO, B.FREIO) end
	local sinal = v > 0 and 1 or v < 0 and -1 or 0
	if p.ligado and (p.acel or 0) > 0 and p.marcha ~= "N" then
		if p.marcha == "R" then
			if v > -B.VMAX_RE then a = a - B.ACEL * 0.7 * p.acel end
		else
			local m = B.MARCHAS[p.marcha]
			local teto = p.marcha == #B.MARCHAS and vmax or math.min(vmax, m.ate) -- com motor ruim cada marcha ainda chega ao ponto da troca
			local f = B.ACEL * m.forca * forca * p.acel
			if p.marcha > 1 and v < B.MARCHAS[p.marcha - 1].ate * 0.35 then f = f * 0.35 end -- marcha alta demais: o motor "morre"
			if v < teto then a = a + f * clamp((teto - v) / 4, 0, 1) + B.ARRASTO_LIN * v else a = a - 5 * clamp((v - teto) / 6, 0, 1) end
		end
	else
		a = a - sinal * math.min(B.FREIO_MOTOR, math.abs(v) * 2)
	end
	if (p.freio or 0) > 0 then a = a - clamp(v * 5, -B.FREIO * p.freio, B.FREIO * p.freio) end
	return a
end

--- Velocidade de giro (rad/s). Em baixa manda o raio mínimo, em alta manda a aderência.
function F.giro(volante, v, curva, B)
	local lim = math.min(math.abs(v) / B.GIRO_RAIO, B.GIRO_LATERAL * curva / math.max(8, math.abs(v)))
	return -clamp(volante or 0, -1, 1) * lim * (v < 0 and -1 or 1)
end

--- Volante suavizado: aproxima do pedido; volta ao meio mais depressa.
function F.suaviza(atual, alvo, dt, B)
	local k = B.GIRO_SUAVE * (math.abs(alvo) < math.abs(atual) and 1.6 or 1)
	local d = alvo - atual
	return atual + clamp(d, -k * dt, k * dt)
end

--- Força da suspensão por massa: mola + amortecedor em torno da altura alvo.
function F.mola(y, alvo, vy, g, B)
	return clamp(g + B.MOLA * B.MOLA * (alvo - y) - 2 * B.AMORTECE * B.MOLA * vy, 0, 4 * g)
end

function F.yawDe(cf)
	local l = cf.LookVector
	return math.atan2(-l.X, -l.Z)
end

function F.difAngulo(a, b)
	local d = (a - b) % (2 * math.pi)
	if d > math.pi then d = d - 2 * math.pi end
	return d
end

--- Dano de uma batida: queda brusca de velocidade.
function F.batida(vAntes, vDepois, B)
	local q = math.abs(vAntes) - math.abs(vDepois)
	if q <= B.BATIDA_LIMIAR then return 0 end
	return (q - B.BATIDA_LIMIAR) * B.DANO_BATIDA + 3
end

--- "Diesel para 8 km"
function F.autonomiaKm(diesel, litrosKm, fator) return math.max(0, diesel or 0) / (litrosKm * (fator or 1)) end

return F
