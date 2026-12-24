-- FACELESS-COLISAO: a caça com o corpo sólido: alcança quem está parado em qualquer canto e corre atrás de quem foge, sem nenhum passo dentro de parede,
-- porta ou móvel.
dofile("tests/comum.lua")
dofile("tests/palco.lua")
dofile("tests/solido.lua")
local Config, Planta, IA = require(SHARED.Config), require(SHARED.Planta), require(SHARED.MonstroIA)
local M, R, r = SOLIDO.M, SOLIDO.R, SOLIDO.medida
local V = Vector3.new
local alvo = nil
ctx.partida.alvos, ctx.partida.alvoValido = function() return alvo and { alvo } or {} end, function() return alvo ~= nil end
ctx.Jogadores.ruidos = function() return {} end
local function gente(p) return { id = 1, pos = p + V(0, 3, 0), olho = p + V(0, 4.6, 0), olhar = V(0, 0, 1), lanterna = true } end
local function cacar(de, p, s, mover)
	alvo = gente(p)
	SOLIDO.por(de, p)
	IA.perseguir(M.ia, 1, alvo.pos, MOCK_TIME, M.cfg, "teste")
	M.ia.reacaoAte = MOCK_TIME
	local antes = M.diag.pegou
	return SOLIDO.correr(s, function() return M.diag.pegou > antes or alvo == nil end, mover and function(falta) alvo = mover(s - falta) and gente(mover(s - falta)) or nil end) and alvo ~= nil
end

-- parado: no mesmo cômodo ou no vizinho, em lugares apertados (cada um com o corpo da pessoa livre)
local PARADOS = {
	{ "saguão, atrás do balcão", V(-8, 0, 30), V(-30.5, 0, 34) }, { "corredor A, na quina da cômoda", V(20, 14, -5), V(-7.6, 14, -2) }, { "quarto 104, junto à cama", V(60, 14, -5), V(47, 14, -20) },
	{ "restaurante, entre as mesas", V(-50, 0, 4), V(-63, 0, -10) }, { "lavanderia, no fundo", V(-6, -14, -31), V(-30, -14, -38) }, { "porão, atrás das caixas", V(42, -14, -16), V(53, -14, -27) },
}
local pegou, longe = 0, {}
for _, q in ipairs(PARADOS) do
	local s = Planta.sala(q[3].X, q[3].Y + 1, q[3].Z)
	if check(s ~= nil, q[1] .. ": o lugar existe") then
		if cacar(q[2], q[3], 14) then pegou = pegou + 1 else table.insert(longe, q[1] .. string.format(" (parou a %.1f)", (M.pos - q[3]).Magnitude)) end
	end
end
check(#longe == 0, "alcança quem está parado: " .. table.concat(longe, ", "))
local n = r.passos
print(string.format("parados: %d de %d, %d passos, %d dentro, encostou %d, preso %d", pegou, #PARADOS, n, r.dentro, M.diag.encostou, M.diag.preso))

-- fugindo: a pessoa corre 15,2 studs/s pela rota, com ele 9 studs atrás
local FUGAS = { { V(-20, 14, -5), V(75, 14, -40) }, { V(22, 0, 30), V(-50, 0, -13.5) }, { V(6, -14, -5), V(63, -14, -45) }, { V(-57.6, 0, -36), V(-8, 0, 30) } }
for i, f in ipairs(FUGAS) do
	local pts = R.caminho(f[1], f[2], function() return true end)
	if check(pts ~= nil and #pts > 1, "fuga " .. i .. ": há caminho") then
		table.insert(pts, 1, f[1])
		local som = { 0 }
		for k = 2, #pts do som[k] = som[k - 1] + (pts[k] - pts[k - 1]).Magnitude end
		local function em(s)
			for k = 2, #pts do if som[k] >= s then return pts[k - 1]:Lerp(pts[k], (s - som[k - 1]) / math.max(som[k] - som[k - 1], 1e-3)) end end
			return nil
		end
		for _, e in ipairs(ctx.Portas.lista) do
			if not e.aberta and not e.trancada and not e.vaivem and not e.tipo then
				for k = 2, #pts do if (pts[k] - e.centro).Magnitude < 4 then ctx.Portas.abrir(e, "teste") break end end
			end
		end
		cacar(f[1], em(9), som[#som] / 15 + 2, function(t) return em(9 + 15.2 * t) end)
	end
end
print(string.format("fugas: %d passos, %d dentro, encostou %d, preso %d, rotas %d, falhas %d", r.passos - n, r.dentro, M.diag.encostou, M.diag.preso, R.diag.rotas, R.diag.falhas))
check(r.dentro == 0, "na caça, nenhum passo dentro de parede, porta ou móvel: " .. table.concat(r.onde, " | "))
check(r.saltos == 0, "sem saltos")
FIM()
