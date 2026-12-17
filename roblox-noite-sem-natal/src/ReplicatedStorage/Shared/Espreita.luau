-- NOITE SEM NATAL: geometria do medo, funções PURAS (Story: NOITE-MEDO). Quem está olhando para o Sombra (produto
-- escalar da direção da câmera), onde ele espreita (fora da luz, atrás do jogador, cantos e portas), de onde vem o sino
-- falso (o lado ERRADO) e o ponto atrás do jogador para o susto.
local E = {}

local function plano(v) return Vector3.new(v.X, 0, v.Z) end

--- o olhar (origem, direção) aponta para `ponto` dentro do cone cos(ângulo) >= cosMin?
function E.olhando(origem, direcao, ponto, cosMin)
	if not (origem and direcao and ponto) then return false end
	local d = ponto - origem
	if d.Magnitude < 1e-3 or direcao.Magnitude < 1e-3 then return false end
	return d.Unit:Dot(direcao.Unit) >= cosMin
end

--- algum jogador olha para `ponto` (com linha de visão)? js = { {olho, olhar} }; linha(a, b) -> bool
function E.alguemOlhando(js, ponto, cosMin, linha)
	for _, j in ipairs(js) do
		if E.olhando(j.olho, j.olhar, ponto, cosMin) and (not linha or linha(j.olho, ponto)) then return true, j end
	end
	return false
end

--- melhor ponto de espreita para o jogador j = {pos, olhar}: candidatos = {Vector3} (portas, cantos), luzes = {Vector3}
--- acesas. Entre MIN e MAX, fora da luz, de preferência atrás do jogador e no meio da faixa. -> Vector3 | nil
function E.ponto(j, candidatos, cfg, luzes)
	local best, bs = nil, -math.huge
	local olhar = j.olhar and plano(j.olhar) or Vector3.new(0, 0, -1)
	if olhar.Magnitude < 1e-3 then olhar = Vector3.new(0, 0, -1) end
	olhar = olhar.Unit
	local meio = (cfg.MIN + cfg.MAX) / 2
	for _, c in ipairs(candidatos) do
		local d = plano(c - j.pos)
		local dist = d.Magnitude
		if dist >= cfg.MIN and dist <= cfg.MAX then
			local escuro = true
			for _, l in ipairs(luzes or {}) do
				if (plano(l - c)).Magnitude < cfg.LUZ then escuro = false break end
			end
			if escuro then
				local atras = -d.Unit:Dot(olhar) -- 1 = bem atrás
				local s = atras * 2 - math.abs(dist - meio) / meio
				if s > bs then best, bs = c, s end
			end
		end
	end
	return best
end

--- posição do sino falso: do lado oposto ao Sombra (girado até ABERTURA rad), a MIN..MAX studs do jogador
function E.decoy(jog, sombra, cfg, rng)
	local d = plano(sombra - jog)
	local dir = d.Magnitude > 1e-3 and -d.Unit or Vector3.new(1, 0, 0)
	local a = (rng() * 2 - 1) * cfg.ABERTURA
	local c, s = math.cos(a), math.sin(a)
	dir = Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
	local r = cfg.MIN + (cfg.MAX - cfg.MIN) * rng()
	return jog + dir * r
end

--- ponto `dist` studs atrás do jogador (no plano), para o susto "ele está atrás de você"
function E.atras(pos, olhar, dist)
	local f = plano(olhar or Vector3.new(0, 0, -1))
	if f.Magnitude < 1e-3 then f = Vector3.new(0, 0, -1) end
	return pos - f.Unit * dist
end

return E
