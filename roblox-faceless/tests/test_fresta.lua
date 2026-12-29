-- FACELESS-SISTEMAS: ele espiando por uma porta entreaberta. A conta de Shared/Fresta é conferida por outra conta (segmentos cruzando a folha
-- e a parede, em planta) e com o rig da arte: onde a pose põe a cabeça, a pessoa tem de ver a cabeça e não o corpo inteiro.
dofile("tests/comum.lua")
local F = require(SHARED.Fresta)
local A = require(SHARED.AnimMonstro)
local Rig = require(SHARED.RigMonstro)
local Art = require(SHARED.Articulacoes)
local C = require(SHARED.Config).MONSTRO.ESPIAR
local GIRO = Art.DEFS.porta_quarto.Folha.max
for _, k in ipairs({ "porta_quarto", "porta_servico", "porta_seguranca", "porta_corta_fogo" }) do check(near(Art.DEFS[k].Folha.max, GIRO), k .. " abre igual às outras") end

-- a cabeça da pose está onde a conta supõe, dos dois lados
local function cabeca(pose)
	local p = A.nova(Rig)
	for o, v in pairs(pose) do for k = 1, 6 do p[o][k] = v[k] or 0 end end
	return A.posar(Rig, p).Head * Vector3.new(0, 0.7, 0)
end
local function perto(a, b, d) return (a - b).Magnitude < d end
check(perto(cabeca(Rig.poses.espiar), F.CABECA, 0.15), "centro da cabeça na pose de espiar")
check(perto(cabeca(A.espelhar(Rig.poses.espiar)), Vector3.new(-F.CABECA.X, F.CABECA.Y, F.CABECA.Z), 0.15), "e na pose espelhada")
check(A.espelhar(A.espelhar(Rig.poses.espiar)).Head[1] == Rig.poses.espiar.Head[1] and A.espelhar(A.espelhar(Rig.poses.espiar)).RightHand[3] == Rig.poses.espiar.RightHand[3], "espelhar duas vezes devolve a pose")

-- segmentos em planta (referencial da porta)
local function lado(a, b, p) return (b[1] - a[1]) * (p[2] - a[2]) - (b[2] - a[2]) * (p[1] - a[1]) end
local function cruza(a, b, c, d) return lado(a, b, c) * lado(a, b, d) < 0 and lado(c, d, a) * lado(c, d, b) < 0 end
local function tapado(p, q, t)
	local x, z = F.ponta(t, GIRO)
	p, q = { p.X, p.Z }, { q.X, q.Z }
	return cruza(p, q, { F.DOBRADICA, 0 }, { x, z }) or cruza(p, q, { -40, 0 }, { -F.BATENTE, 0 }) or cruza(p, q, { F.BATENTE, 0 }, { 40, 0 })
end
local porta = CFrame.new(12, 14, -10) * CFrame.Angles(0, 0.7, 0)
local vistas, nada, corpo, lados = 0, 0, 0, { 0, 0 }
for _, s in ipairs({ -1, 1 }) do
	for d = 8, 34, 2 do
		for g = -70, 70, 10 do
			local a = math.rad(g)
			local olho = Vector3.new(math.sin(a) * d, 5, s * math.cos(a) * d)
			local r = F.lugar(porta, porta * olho, C, GIRO)
			if r then
				local cab, pe = porta:PointToObjectSpace(r.cabeca), porta:PointToObjectSpace(r.cf.Position)
				vistas, lados[s < 0 and 1 or 2] = vistas + 1, lados[s < 0 and 1 or 2] + 1
				check(not tapado(olho, cab, r.abre), string.format("vê a cabeça de %d studs a %d graus", d, g))
				check(F.ve(porta, porta * olho, r.cabeca, r.abre, GIRO), "e a conta do jogo concorda")
				check(not F.ve(porta, porta * olho, r.cabeca, 0, GIRO), "porta fechada: não vê")
				check(cab.Z * olho.Z < 0 and pe.Z * olho.Z < 0 and math.abs(pe.Y) < 1e-6, "ele está do outro lado, com os pés no chão")
				if tapado(olho, pe, r.abre) then corpo = corpo + 1 end
				-- a cabeça que a pose desenha cai no ponto combinado
				local h = r.cf * Vector3.new(r.espelho and -F.CABECA.X or F.CABECA.X, F.CABECA.Y, F.CABECA.Z)
				check(perto(h, r.cabeca, 1e-3), "a pose põe a cabeça no vão")
				local f = porta:PointToObjectSpace(r.fresta)
				check(f.Z * olho.Z > 0 and math.abs(f.Z) > 0.35 and math.abs(f.X) < 6, "o ponto do vão fica do lado da pessoa, fora da caixa da porta")
				-- não entra na folha: distância do centro da cabeça ao plano dela
				local x, z = F.ponta(r.abre, GIRO)
				local n = math.sqrt((x - F.DOBRADICA) ^ 2 + z ^ 2)
				local dist = math.abs((x - F.DOBRADICA) * (0 - cab.Z) - (F.DOBRADICA - cab.X) * z) / n
				local ao = ((cab.X - F.DOBRADICA) * (x - F.DOBRADICA) + cab.Z * z) / n
				check(ao > n or dist > 0.45, string.format("a cabeça não atravessa a folha (%.2f)", dist))
			else
				nada = nada + 1
			end
		end
	end
end
check(lados[1] > 60 and lados[2] > 60, "dá para espiar dos dois lados (" .. lados[1] .. " e " .. lados[2] .. ")")
check(nada > 40, "de esguelha ou do lado da dobradiça não há o que ver: ele não espia (" .. nada .. ")")
check(corpo > vistas * 0.65, "o corpo fica escondido na maioria das vezes (" .. corpo .. " de " .. vistas .. ")")
check(F.lugar(porta, porta * Vector3.new(0, 5, 0.2), C, GIRO) == nil, "no próprio vão: nada")
check(F.ve(porta, porta * Vector3.new(3, 5, 6), porta * Vector3.new(1, 7, 4), 0.5, GIRO), "quem está do mesmo lado que ele o vê sem precisar do vão")
FIM()
