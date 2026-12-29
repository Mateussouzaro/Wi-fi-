-- NOITE SEM NATAL: minijogo "prenda a respiração" (Story: NOITE-FATIA), lógica PURA usada pelo cliente (desenho) e pelos
-- testes. O medidor sobe sozinho (pânico); segurar o botão o empurra para baixo; sair da faixa segura por tempo demais
-- = o Sombra escuta. Aguentar até o fim = ele vai embora.
local R = {}

function R.novo(cfg, viu)
	return { v = 0.5, t = 0, fora = 0, dur = viu and cfg.DURACAO_VIU or cfg.DURACAO, deriva = viu and cfg.DERIVA_VIU or cfg.DERIVA, fim = nil }
end

--- avança dt segundos; segurando = botão pressionado. -> "ok" | "falhou" | nil (continua)
function R.passo(st, cfg, dt, segurando)
	if st.fim then return st.fim end
	st.t += dt
	local onda = 1 + 0.6 * math.sin(st.t * 2.7) + 0.3 * math.sin(st.t * 6.1)
	st.v += (st.deriva * onda - (segurando and cfg.SEGURAR or 0)) * dt
	st.v = math.clamp(st.v, 0, 1)
	if st.v < cfg.ZONA[1] or st.v > cfg.ZONA[2] then
		st.fora += dt
	else
		st.fora = math.max(0, st.fora - dt * 0.5)
	end
	if st.fora >= cfg.FORA_MAX then
		st.fim = "falhou"
	elseif st.t >= st.dur then
		st.fim = "ok"
	end
	return st.fim
end

return R
