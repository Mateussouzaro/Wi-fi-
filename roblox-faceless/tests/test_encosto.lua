-- FACELESS-COLISAO: braços, cabeça e coluna param no que é sólido (Shared/Encosto e Colisao.freio): toda pose, de frente, de lado e em canto, sem esticar
-- osso nenhum, e volta sozinha à animação.
dofile("tests/comum.lua")
local Colisao, Config, Planta = require(SHARED.Colisao), require(SHARED.Config), require(SHARED.Planta)
local Rig, Anim, Encosto = require(SHARED.RigMonstro), require(SHARED.AnimMonstro), require(SHARED.Encosto)
local CM = Config.CORPO_MONSTRO
local C, K = CM.ENCOSTO, Config.MONSTRO.CORPO
local V = Vector3.new

-- 1. o freio contra a força bruta: caixas e segmentos sorteados ------------------------------------------------------------------
local rng = RNG(21)
local function fundo(c, a, b) -- quanto o segmento entra na caixa c (0 = não entra)
	local m = 0
	for i = 0, 200 do
		local p = a:Lerp(b, i / 200)
		local lx, lz = Planta.girar(p.X - c.x, p.Z - c.z, -(c.rot or 0))
		m = math.max(m, math.min(c.sx / 2 - math.abs(lx), c.sy / 2 - math.abs(p.Y - c.y), c.sz / 2 - math.abs(lz)))
	end
	return m
end
local erros, livrou = 0, 0
for _ = 1, 500 do
	local c = { x = rng() * 4 - 2, y = 3 + rng() * 3, z = rng() * 4 - 2, sx = 0.5 + rng() * 4, sy = 2 + rng() * 6, sz = 0.5 + rng() * 4, rot = rng() * 360 }
	local ix = Colisao.indice({ c })
	local a, b = V(rng() * 12 - 6, rng() * 8, rng() * 12 - 6), V(rng() * 12 - 6, rng() * 8, rng() * 12 - 6)
	if fundo(c, a, a) == 0 then
		local f = fundo(c, a, b)
		local n, h = Colisao.freio(ix, a, b, 0)
		if (f > 0.03) ~= (n ~= nil) and (f > 0.03 or f == 0) then erros = erros + 1 end
		if n then
			local v = Encosto.livrar(ix, nil, a, b - a, 0, V(0, -1, 0), V(0, -1, 0))
			if fundo(c, a, a + v) < 0.03 and math.abs(v.Magnitude - (b - a).Magnitude) < 1e-6 then livrou = livrou + 1 else erros = erros + 1 end
		end
	end
end
check(erros == 0 and livrou > 80, "500 segmentos sorteados: o freio vê tudo que entra e o giro mínimo tira de dentro (" .. livrou .. " desviados, " .. erros .. " erros)")

-- 2. o corpo em toda pose, encostado em paredes -----------------------------------------------------------------------------------
local POSES = {
	{ "parado", { estado = "PATROL", acao = "", vel = 0 } }, { "andando", { estado = "PATROL", acao = "", vel = 7 } }, { "correndo", { estado = "CHASE", acao = "", vel = 15.6 } },
	{ "arranque", { estado = "CHASE", acao = "arranque", vel = 20 } }, { "grito", { estado = "CHASE", acao = "grito", vel = 0 } }, { "pegar", { estado = "CHASE", acao = "pegar", vel = 0 } },
	{ "porta", { estado = "PATROL", acao = "porta", vel = 0 } }, { "procurar", { estado = "SEARCH", acao = "procurar", vel = 0 } }, { "no vão", { estado = "CHASE", acao = "", vel = 15.6, agachar = 1 } },
}
local function parede(d, rot) -- face a d studs do meio do corpo, na direção rot
	local x, z = Planta.girar(0, -(d + 0.5), rot)
	return { x = x, y = 6, z = z, sx = 30, sy = 12, sz = 1, rot = rot }
end
local LUGARES = { { "de frente", { parede(1.1, 0) } }, { "de lado", { parede(1.1, 90) } }, { "de costas", { parede(1.1, 180) } }, { "na diagonal", { parede(1.1, 40) } },
	{ "canto", { parede(1.1, 0), parede(1.1, 90) } }, { "canto torto", { parede(1.1, 30), parede(1.2, -60) } }, { "corredor justo", { parede(1.3, 90), parede(1.3, -90) } },
	{ "móvel baixo à frente", { { x = 0, y = 1.6, z = -2.4, sx = 5, sy = 3.2, sz = 2.4 } } } }
local pior, soma, feitas = {}, {}, 0
for _, l in ipairs(LUGARES) do
	local ix = Colisao.indice(l[2])
	for _, q in ipairs(POSES) do
		for i = 0, 2 do
			local e = q[2]
			e.fase, e.t = i / 3 * 2 * math.pi, i * 0.7
			local pose = Anim.alvo(Anim.nova(Rig), Rig.poses, e, CM)
			local cf = CFrame.new(0, -math.min(Anim.assentar(Rig, pose), CM.VOO + 3 * (1 - Anim.corrida(e, CM))), 0)
			local est = Encosto.novo()
			local aberto = e.estado == "CHASE" and 1 or 0
			for _ = 1, 2 do Encosto.ajustar(est, Rig, pose, cf, ix, nil, C, aberto, 10) end
			feitas = feitas + 1
			for k, p in ipairs(Encosto.PARTES) do
				local a, b = Encosto.trecho(est, k)
				local f = 0
				for _, c in ipairs(l[2]) do if fundo(c, a, a) < 0.05 then f = math.max(f, fundo(c, a, b)) else f = math.max(f, 9) end end
				local n = p.osso:gsub("Left", ""):gsub("Right", "")
				soma[n] = (soma[n] or 0) + (f > 0.05 and 1 or 0)
				if f > (pior[n] and pior[n][1] or 0.05) then pior[n] = { f, l[1] .. ", " .. q[1] } end
			end
		end
	end
end
for n, p in pairs(pior) do print(string.format("  %-9s entra até %.2f (%s), em %d de %d", n, p[1], p[2], soma[n], feitas)) end
check(next(pior) == nil, "nenhuma parte do corpo entra na parede, em " .. feitas .. " casos")
FIM()
