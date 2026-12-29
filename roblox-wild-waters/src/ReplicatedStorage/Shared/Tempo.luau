-- Wild Waters: ciclo dia/noite em REGRAS PURAS (Story: WILD-TEMPO-ECONOMIA). Fonte: Config.TEMPO.
-- O servidor calcula a hora com Tempo.cicloS(tempo do servidor) e replica em atributos; o cliente segue com
-- Tempo.seguir e aplica Tempo.luz. A pesca lê a noite pela hora do servidor (Pesca.noite(Tempo.hora(t))).
local Config = require(script.Parent.Config)
local T = Config.TEMPO
local Tempo = {}

local function lerp(a, b, u) return a + (b - a) * u end
local function num(x) return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge end

--- s dentro do ciclo [0, CICLO) para o tempo do servidor t.
function Tempo.cicloS(t)
	if not num(t) then return 0 end
	return (t + T.DESLOCAMENTO) % T.CICLO
end

--- ClockTime [0, 24) para s do ciclo (linear por fase; fase mais curta = relógio mais rápido).
function Tempo.horaDe(s)
	s = num(s) and s % T.CICLO or 0
	for i, f in ipairs(T.FASES) do
		if s < f.s or i == #T.FASES then
			local prox = T.FASES[i % #T.FASES + 1].de
			if prox <= f.de then prox = prox + 24 end
			return lerp(f.de, prox, math.clamp(s / f.s, 0, 1)) % 24
		end
		s -= f.s
	end
	return T.FASES[1].de
end

--- ClockTime no tempo do servidor t.
function Tempo.hora(t) return Tempo.horaDe(Tempo.cicloS(t)) end

local function dentro(h, a, b) -- janela [a, b) com volta em 24 h
	if a <= b then return h >= a and h < b end
	return h >= a or h < b
end

--- Fase pela hora: "nascer" | "dia" | "por" | "noite".
function Tempo.fase(h)
	h = num(h) and h % 24 or 12
	for i, f in ipairs(T.FASES) do
		if dentro(h, f.de, T.FASES[i % #T.FASES + 1].de) then return f.id end
	end
	return "dia"
end

--- Diferença b - a no ciclo, em (-CICLO/2, CICLO/2].
function Tempo.diferenca(a, b)
	local d = (b - a) % T.CICLO
	if d > T.CICLO / 2 then d = d - T.CICLO end
	return d
end

--- Passo do cliente: anda dt e corrige para o alvo do servidor (já adiantado pelo tempo desde que chegou).
--- Erro > SALTO s (entrou agora, servidor pulou) = pula direto. -> novo s
function Tempo.seguir(s, alvo, dt)
	if not num(alvo) then return num(s) and (s + (num(dt) and dt or 0)) % T.CICLO or 0 end
	if not num(s) then return alvo % T.CICLO end
	dt = num(dt) and math.max(dt, 0) or 0
	s += dt
	local e = Tempo.diferenca(s, alvo)
	if math.abs(e) > T.CLIENTE.SALTO then return alvo % T.CICLO end
	return (s + e * math.min(1, T.CLIENTE.CORRECAO * dt)) % T.CICLO
end

local function cor(c) return Color3.fromRGB(c[1], c[2], c[3]) end

--- Luz da hora h com chuva 0..1 -> { Brightness, ExposureCompensation, Ambient, OutdoorAmbient } (só o que o ciclo controla).
function Tempo.luz(h, chuva)
	h = num(h) and h % 24 or 12
	chuva = num(chuva) and math.clamp(chuva, 0, 1) or 0
	local K = T.LUZ
	local a, b = K[#K], K[1]
	local ha, hb = a.h - 24, b.h
	for i = 1, #K do
		if h < K[i].h then
			b, hb = K[i], K[i].h
			if i > 1 then a, ha = K[i - 1], K[i - 1].h else a, ha = K[#K], K[#K].h - 24 end
			break
		end
		if i == #K then a, ha, b, hb = K[#K], K[#K].h, K[1], K[1].h + 24 end
	end
	local u = hb > ha and (h - ha) / (hb - ha) or 0
	local C = T.CHUVA
	local g = C.CINZA * chuva
	local function rgb(ka, kb) -- chuva: cada canal vai para a média (cinza do mesmo valor)
		local c = {}
		for j = 1, 3 do c[j] = lerp(ka[j], kb[j], u) end
		local m = (c[1] + c[2] + c[3]) / 3
		for j = 1, 3 do c[j] = math.clamp(lerp(c[j], m, g), 0, 255) end
		return cor(c)
	end
	return {
		Brightness = lerp(a.brilho, b.brilho, u) * (1 - C.BRILHO * chuva),
		ExposureCompensation = lerp(a.exposicao, b.exposicao, u) + C.EXPOSICAO * chuva,
		Ambient = rgb(a.amb, b.amb),
		OutdoorAmbient = rgb(a.ext, b.ext),
	}
end

--- Lampiões e luzes das lojas acesos?
function Tempo.luzesAcesas(h, chuva)
	return (num(h) and dentro(h % 24, T.LUZES[1], T.LUZES[2])) or ((num(chuva) and chuva or 0) >= T.LUZES_CHUVA)
end

--- Vaga-lumes 0..1 (rampa na entrada e na saída da janela; somem na chuva).
function Tempo.vagalumes(h, chuva)
	if not num(h) then return 0 end
	h = h % 24
	local a, b, r = T.VAGALUMES[1], T.VAGALUMES[2], T.VAGALUMES_RAMPA
	if not dentro(h, a, b) then return 0 end
	local desde = (h - a) % 24
	local ate = (b - h) % 24
	local f = math.min(desde / r, ate / r, 1)
	return f * (1 - math.clamp(num(chuva) and chuva or 0, 0, 1))
end

--- "HH:MM" da hora.
function Tempo.relogio(h)
	h = num(h) and h % 24 or 0
	local m = math.floor(h * 60 + 1e-6)
	return string.format("%02d:%02d", math.floor(m / 60) % 24, m % 60)
end

return Tempo
