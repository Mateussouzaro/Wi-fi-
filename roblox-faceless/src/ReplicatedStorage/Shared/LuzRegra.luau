-- LuzRegra: quais luzes ficam acesas e como piscam, PURO (Story: FACELESS-SISTEMAS). O servidor só diz que circuito tem energia e até
-- quando uma luz está apagada; a escolha das N mais próximas, das que fazem sombra e o brilho de cada quadro são do cliente.
local R = {}

--- ruído suave e determinístico entre -1 e 1
function R.ruido(t, s) return (math.sin(t * 1.7 + s * 12.9) + math.sin(t * 2.93 + s * 7.1) + math.sin(t * 5.31 + s * 3.3)) / 3 end

--- a luz tem energia agora? l = { circuito, sala, de, ate, alarme }; apagada de `de` (nil = já) até `ate`; energia = { [circuito] = bool }; circuitoDaSala(sala) -> nome
function R.acesa(l, energia, agora, circuitoDaSala)
	local c, sim = l.circuito, nil
	if c == "sempre" or c == "estado" then sim = true elseif c == "carro" then sim = l.alarme == true elseif c == "emergencia" then sim = energia[circuitoDaSala(l.sala) or ""] ~= true else sim = energia[c] == true end
	if sim and l.ate and agora < l.ate and agora >= (l.de or -math.huge) and c ~= "estado" and c ~= "carro" then return false end
	return sim
end

--- brilho 0..1 neste instante: modo = nil (firme) | "falha" | "vela" | "tv" | "alarme"; reduzir = sem clarão brusco
function R.brilho(modo, t, s, reduzir)
	if modo == "vela" then return 0.84 + 0.16 * R.ruido(t * 3.1, s) end
	if modo == "tv" then return reduzir and 0.7 + 0.1 * R.ruido(t * 0.9, s) or 0.62 + 0.38 * R.ruido(t * 4.7, s) end
	if modo == "alarme" then return reduzir and 0.8 or (t * 1.8) % 1 < 0.5 and 1 or 0.05 end
	if modo == "falha" then
		local crise = R.ruido(t * 0.31, s)
		if reduzir then return crise > 0.3 and 0.72 or 0.9 end
		if crise > 0.3 then return R.ruido(t * 11, s + 1) > -0.05 and 0.95 or 0.06 end
		return 0.9 + 0.06 * R.ruido(t * 2, s)
	end
	return 1
end

--- escolhe as luzes que ficam ligadas. lista = { { pos, alcance, sombra, visivel (bool), pri (studs de vantagem, nil = 0) } }; q = Config.QUALIDADE[...]
--- -> { [índice] = "luz" | "sombra" } (as mais próximas; luz grande vale como se estivesse mais perto)
function R.escolher(lista, cam, q)
	local t = {}
	for i, l in ipairs(lista) do
		if l.visivel then
			local d = (l.pos - cam).Magnitude - (l.alcance or 0) * 0.6 - (l.pri or 0)
			if d <= q.dist then table.insert(t, { i = i, d = d }) end
		end
	end
	table.sort(t, function(a, b)
		if a.d ~= b.d then return a.d < b.d end
		return a.i < b.i
	end)
	local r, sombras = {}, 0
	for k = 1, math.min(#t, q.luzes) do
		local l = lista[t[k].i]
		if l.sombra and sombras < q.sombras then
			sombras = sombras + 1
			r[t[k].i] = "sombra"
		else
			r[t[k].i] = "luz"
		end
	end
	return r
end

return R
