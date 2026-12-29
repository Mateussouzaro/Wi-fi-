-- TornadinhoRegra: o tornado menor que atravessa a estrada na frente do ônibus (PURO: servidor e aparelhos fazem a mesma conta). Story: LASTBUS-ROCA
local C = require(script.Parent.Config).TORNADINHO
local R = {}

R.DURA = 2 * C.ALCANCE / C.VEL

--- w = { te = hora em que nasce, s = ponto da estrada que ele cruza, l = lado de onde vem }. -> o (lateral), ds (ao longo da estrada), força 0..1
function R.onde(w, t)
	local k = (t - w.te) / R.DURA
	if k < 0 or k > 1 then return w.l * C.ALCANCE * (k < 0 and 1 or -1), 0, 0 end
	return w.l * C.ALCANCE * (1 - 2 * k), C.ZIGUE * math.sin(k * 9.4 + w.l), math.min(1, k * 7, (1 - k) * 7)
end

--- Quanto ele pega de algo a `d` studs do centro dele. 0 = nada, 1 = no meio
function R.pega(d, forca)
	local x = 1 - math.max(0, d - 6) / C.RAIO
	return x > 0 and x * (forca or 1) or 0
end

return R
