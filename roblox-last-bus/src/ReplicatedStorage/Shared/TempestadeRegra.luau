-- TempestadeRegra: avanço do Devorador (PURO). O servidor chama passo() e guarda s, v; todos calculam o resto a partir disso.
-- Story: LASTBUS-TORNADO
local R = {}

--- Velocidade pela posição dele na estrada, em studs/s. Longe demais do ônibus, ele aperta o passo.
function R.velocidade(s, sOnibus, T, KM, fator)
	local v = T.VEL[1].v
	for _, f in ipairs(T.VEL) do
		if s >= f.km * KM then v = f.v end
	end
	if sOnibus and sOnibus - s > T.LONGE then v = v * T.LONGE_FATOR end
	return v * (fator or 1)
end

--- Um passo. Em cima do ônibus ele para e fica rondando: não passa por cima e vai embora (sOnibus = nil: ninguém para esperar).
function R.passo(s, dt, sOnibus, T, KM, fator)
	local v = R.velocidade(s, sOnibus, T, KM, fator)
	local n = s + v * dt
	if sOnibus and n > sOnibus + T.RONDA then
		n = math.max(s, sOnibus + T.RONDA)
		v = 0
	end
	return n, v
end

--- Segundos até ele chegar num ponto da estrada (0 = já chegou).
function R.eta(s, v, alvo, T)
	if alvo - (T and T.RAIO_NUCLEO or 0) <= s then return 0 end
	return (alvo - (T and T.RAIO_NUCLEO or 0) - s) / math.max(0.1, v)
end

--- "1:05"
function R.relogio(t)
	t = math.max(0, math.floor(t + 0.5))
	return string.format("%d:%02d", math.floor(t / 60), t % 60)
end

--- Força do vento 0..1 num ponto a `d` studs dele (0 = no núcleo).
function R.vento(d, T)
	d = math.max(0, d)
	if d >= T.RAIO_VENTO then return 0 end
	local x = 1 - d / T.RAIO_VENTO
	return x * x
end

--- Estágio de destruição 0..4 de algo no progresso `sLugar`. `azar` 0..1 espalha para a rua não cair toda junta.
function R.estrago(sTornado, sLugar, azar, T)
	local d = sLugar - sTornado + ((azar or 0.5) - 0.5) * 90
	local e = 0
	for i, lim in ipairs(T.RAIO_ESTRAGO) do
		if d < lim then e = i end
	end
	return e
end

--- Dano por segundo a `d` studs, com alcance `raio`.
function R.dano(d, raio, maximo, T)
	if d >= raio then return 0 end
	if d <= T.RAIO_NUCLEO then return maximo end
	local x = 1 - (d - T.RAIO_NUCLEO) / (raio - T.RAIO_NUCLEO)
	return maximo * x * x
end

--- Onda de medo do painel: "longe", "chegando", "perto", "aqui".
function R.faixa(eta, T)
	if eta <= 0 then return "aqui" elseif eta <= T.CHAMADA_CRITICA then return "perto" elseif eta <= T.AVISO_ETA then return "chegando" end
	return "longe"
end

return R
