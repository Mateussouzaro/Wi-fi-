-- CeuRegra: relâmpago e trovão da noite de chuva, PURO (Story: FACELESS-SISTEMAS). Sai da hora do servidor: todos os aparelhos veem o mesmo
-- clarão no mesmo instante, sem remoto. No máximo dois picos por raio (limite seguro: três clarões por segundo); com "reduzir clarões" a luz
-- só sobe e desce devagar.
local R = {}

local function sorte(n, k)
	local v = math.sin(n * 12.9898 + k * 78.233) * 43758.5453
	return v - math.floor(v)
end

--- o raio da janela de tempo de `agora` (Config.AR.RAIO) -> início (hora do servidor), força 0.5..1, atraso do trovão em s; ou nil: nessa não cai
function R.raio(agora, C)
	local n = math.floor(agora / C.JANELA)
	if sorte(n, 1) > C.CHANCE then return nil end
	local perto = sorte(n, 2) -- 1 = em cima do hotel: mais forte, e o trovão chega antes
	return (n + 0.05 + 0.8 * sorte(n, 3)) * C.JANELA, 0.5 + 0.5 * perto, C.ATRASO[2] + (C.ATRASO[1] - C.ATRASO[2]) * perto
end

--- claridade 0..1, dt segundos depois do início do raio
function R.clarao(dt, reduzir)
	if dt < 0 then return 0 end
	if reduzir then return dt < 0.7 and 0.3 * dt / 0.7 or 0.3 * math.max(0, 1 - (dt - 0.7) / 1.4) end
	if dt < 0.08 then return 1 end
	if dt < 0.18 then return 0.22 end
	if dt < 0.27 then return 0.85 end
	return dt < 1.5 and 0.85 * math.exp(-(dt - 0.27) / 0.22) or 0
end

return R
