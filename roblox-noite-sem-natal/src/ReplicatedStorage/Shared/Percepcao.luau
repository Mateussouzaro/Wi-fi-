-- NOITE SEM NATAL: percepção do Sombra, funções PURAS (Story: NOITE-FATIA). Cone de visão + linha de visão (injetada),
-- lanterna deixa o jogador mais visível; audição por raio, abafada por paredes.
local P = {}

--- taxa de suspeita/s com que o Sombra nota o alvo (0 = não vê) e a distância.
--- alvo = { pos, lanterna, correndo, escondido, ignorar }; linha(a, b) -> true se nada bloqueia.
function P.taxaVisao(sPos, sLook, alvo, cfg, linha)
	local V = cfg.VISAO
	if alvo.escondido or alvo.ignorar then return 0, math.huge end
	local d = alvo.pos - sPos
	local dist = d.Magnitude
	local alcance = alvo.lanterna and V.ALCANCE_LANTERNA or V.ALCANCE
	if dist > alcance then return 0, dist end
	local plano = Vector3.new(d.X, 0, d.Z)
	local olhar = Vector3.new(sLook.X, 0, sLook.Z)
	local noCone = false
	if plano.Magnitude < 1e-3 then
		noCone = true
	elseif olhar.Magnitude > 1e-3 then
		local cosA = plano.Unit:Dot(olhar.Unit)
		noCone = cosA >= math.cos(math.rad(V.ANGULO / 2))
	end
	local perto = dist <= V.PERTO or (alvo.lanterna and dist <= V.LANTERNA_360)
	if not noCone and not perto then return 0, dist end
	if linha and not linha(sPos, alvo.pos) then return 0, dist end
	local taxa = V.TAXA * (1 - dist / alcance) ^ 0.7 + 0.25
	if alvo.lanterna then taxa = taxa * V.TAXA_LANTERNA end
	if alvo.correndo then taxa = taxa * V.TAXA_CORRENDO end
	if dist <= V.PERTO then taxa = math.max(taxa, 12) end
	return taxa, dist
end

--- barulho mais forte ouvido: ruidos = { {pos, raio, tipo} } -> { pos, forca (0..1), tipo } | nil
function P.ouvir(sPos, ruidos, cfg, linha)
	local best = nil
	for _, r in ipairs(ruidos or {}) do
		local d = (r.pos - sPos).Magnitude
		local raio = r.raio
		if linha and not linha(sPos, r.pos) then raio = raio * cfg.AUDICAO.PAREDE end
		if d <= raio then
			local f = 1 - d / raio
			if not best or f > best.forca then best = { pos = r.pos, forca = f, tipo = r.tipo } end
		end
	end
	return best
end

return P
