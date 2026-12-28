-- Percepcao: o que ele vê e ouve, funções PURAS (Story: FACELESS-SISTEMAS). Cone de visão com linha de visão injetada; a lanterna
-- deixa o jogador visível de mais longe e agachar encurta a distância; audição por raio, abafada por parede e por andar.
local P = {}

local function plano(v) return Vector3.new(v.X, 0, v.Z) end

--- suspeita por segundo (0 = não vê) e a distância. alvo = { pos (corpo), lanterna, correndo, agachado, escondido, ignorar };
--- linha(a, b) -> true se nada bloqueia; k = multiplicador da dificuldade
function P.taxaVisao(olho, olhar, alvo, cfg, linha, k)
	local V = cfg.VISAO
	if alvo.escondido or alvo.ignorar then return 0, math.huge end
	local d = alvo.pos - olho
	local dist = plano(d).Magnitude
	local alcance = (alvo.lanterna and V.ALCANCE_LANTERNA or V.ALCANCE * (alvo.agachado and V.AGACHADO or 1)) * (k or 1)
	if dist > alcance or math.abs(d.Y) > 16 then return 0, dist end
	local a, b = plano(d), plano(olhar)
	local noCone = a.Magnitude < 1e-3 or (b.Magnitude > 1e-3 and a.Unit:Dot(b.Unit) >= math.cos(math.rad(V.ANGULO / 2)))
	local perto = (dist <= V.PERTO and math.abs(d.Y) < 10) or (alvo.lanterna and dist <= V.LANTERNA_360)
	if not noCone and not perto then return 0, dist end
	if linha and not linha(olho, alvo.pos) then return 0, dist end
	local taxa = V.TAXA * (1 - dist / alcance) ^ 0.7 + 0.25
	if alvo.lanterna then taxa = taxa * V.TAXA_LANTERNA end
	if alvo.correndo then taxa = taxa * V.TAXA_CORRENDO end
	if alvo.agachado then taxa = taxa * V.AGACHADO end
	if dist <= V.PERTO then taxa = math.max(taxa, 12) end
	return taxa, dist
end

--- barulho mais forte ouvido (parede e andar abafam; a chapa da ventilação leva o som pela parede): ruidos = { { pos, raio, tipo } } -> { pos, forca (0 a 1), tipo } | nil
function P.ouvir(pos, ruidos, cfg, linha, k)
	local A, melhor = cfg.AUDICAO, nil
	for _, r in ipairs(ruidos or {}) do
		local d = r.pos - pos
		local raio = r.raio * (k or 1)
		if math.abs(d.Y) > A.SALA_ALTURA then raio = raio * A.ANDAR_DIFERENTE elseif r.tipo ~= "duto" and linha and not linha(pos + Vector3.new(0, 4, 0), r.pos + Vector3.new(0, 1, 0)) then raio = raio * A.PAREDE end
		local dist = d.Magnitude
		if dist <= raio and raio > 0 then
			local f = 1 - dist / raio
			if not melhor or f > melhor.forca then melhor = { pos = r.pos, forca = f, tipo = r.tipo, quem = r.quem } end
		end
	end
	return melhor
end

--- alguém está olhando para o ponto? js = { { olho, olhar } }, cosMin = cosseno da metade do cone
function P.olhando(js, ponto, cosMin, linha)
	for _, j in ipairs(js) do
		local d = ponto - j.olho
		if d.Magnitude > 1e-3 and j.olhar and j.olhar.Magnitude > 1e-3 and d.Unit:Dot(j.olhar.Unit) >= cosMin and (not linha or linha(j.olho, ponto)) then return true, j end
	end
	return false
end

return P
