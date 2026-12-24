-- FACELESS-SISTEMAS: as poses das pessoas e das figuras sobre a geometria do corpo R15 de verdade (tests/r15.lua, medida no Roblox): o pé fica
-- no piso, ninguém flutua nem afunda, a lanterna aponta para a frente e quem deita cabe embaixo de cada cama.
dofile("tests/comum.lua")
local P, R, Planta = require(SHARED.Pose), dofile("tests/r15.lua"), require(SHARED.Planta)
local Y, Z = Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)
local E, D, PERNAS = { LeftFoot = true }, { RightFoot = true }, { LeftUpperLeg = true, RightUpperLeg = true, LeftLowerLeg = true, RightLowerLeg = true }
local BRACOS = { LeftHand = true, RightHand = true, LeftLowerArm = true, RightLowerArm = true, LeftUpperArm = true, RightUpperArm = true }
local function repouso() return CFrame.new() end
local function corpo(rig, lista, t, vel, raiz)
	local w = {}
	for _, n in ipairs(lista) do w[n] = 1 end
	return DOBRAR(rig, P.somar(w, repouso, t, vel or 0, rig.quadril), raiz or CFrame.new(0, rig.quadril + rig.partes.HumanoidRootPart[2] / 2, 0))
end

-- a conta deste arquivo: em repouso a sola fica no piso, como no Roblox
for _, rig in ipairs(R) do check(near(EXTREMOS(rig, corpo(rig, {}, 0), Y), 0, 0.01), rig.nome .. ": em repouso a sola está no piso") end
-- toda junta citada existe no corpo
for _, n in ipairs(P.ORDEM) do
	for j in pairs(P.pose(n, 1, 3).juntas) do
		local tem = false
		for _, k in ipairs(R[1].juntas) do tem = tem or k[1] == j end
		check(tem, n .. " usa a junta " .. j .. ", que existe no R15")
	end
end

for _, rig in ipairs(R) do
	local cabeca = corpo(rig, {}, 0).Head.Position.Y
	-- de pé: a figura respira, entorta e se revela sem tirar o pé do lugar
	for _, l in ipairs({ { "parado" }, { "parado", "lanterna" }, { "parado", "lanterna_e", "torto" }, { "revelado" } }) do
		for i = 0, 12 do
			local q, nome = corpo(rig, l, i * 0.31), rig.nome .. " " .. table.concat(l, "+")
			check(near(EXTREMOS(rig, q, Y, E), 0, 0.02) and near(EXTREMOS(rig, q, Y, D), 0, 0.02), nome .. ": os dois pés no piso")
		end
	end
	-- agachado, com e sem lanterna, de qualquer mão: os dois pés no piso e a cabeça bem mais baixa
	for _, l in ipairs({ { "agachado" }, { "agachado", "lanterna" }, { "parado", "agachado", "lanterna_e" }, { "parado", "agachado", "lanterna_e", "torto" } }) do
		local q, nome = corpo(rig, l, 0.4), rig.nome .. " " .. table.concat(l, "+")
		local e, d = EXTREMOS(rig, q, Y, E), EXTREMOS(rig, q, Y, D)
		check(e > -0.06 and e < 0.12 and d > -0.06 and d < 0.12, string.format("%s: pés no piso (%.2f e %.2f)", nome, e, d))
		check((EXTREMOS(rig, q, Y)) > -0.25, nome .. ": a perna não some no piso")
		check(cabeca - q.Head.Position.Y > 1, nome .. ": a cabeça abaixa de verdade")
	end
	-- na ventilação (4,5 livres): joelhos, pés e mãos na chapa, parado ou andando, e o corpo inteiro cabe
	for i = 0, 12 do
		local q, nome = corpo(rig, { "engatinha" }, i * 0.17, i == 0 and 0 or 5.5), rig.nome .. " engatinhando " .. i
		local a, b = EXTREMOS(rig, q, Y)
		check(a > -0.22 and a < 0.12 and b < 3.9, string.format("%s: na chapa e com folga até o teto (%.2f a %.2f)", nome, a, b))
		check(EXTREMOS(rig, q, Y, { LeftHand = true, RightHand = true }) < 0.4 and EXTREMOS(rig, q, Y, { LeftLowerLeg = true, RightLowerLeg = true }) < 0.3, nome .. ": mãos e joelhos embaixo")
		check(q.RightHand.UpVector.Z > 0.75, nome .. ": a mão da lanterna aponta para a frente (" .. tostring(q.RightHand.UpVector) .. ")")
	end
	-- a lanterna fica à frente do corpo e quase na horizontal, de pé e agachado
	for _, l in ipairs({ { "parado", "lanterna" }, { "agachado", "lanterna" }, { "parado", "lanterna_e" }, { "parado", "agachado", "lanterna_e" } }) do
		local m = corpo(rig, l, 0.4)[l[#l] == "lanterna" and "RightHand" or "LeftHand"]
		check(m.Position.Z < -1 and -m.UpVector.Z < -0.85 and math.abs(m.UpVector.Y) < 0.5, rig.nome .. " " .. table.concat(l, "+") .. ": a lanterna aponta para a frente")
	end
	-- caído: pernas e antebraços encostados no piso o tempo todo em que se arrasta
	for _, vel in ipairs({ 0, 4 }) do
		for i = 0, 20 do
			local q, nome = corpo(rig, { "caido" }, i * 0.053, vel), rig.nome .. " caído"
			local p, b, alto = EXTREMOS(rig, q, Y, PERNAS), EXTREMOS(rig, q, Y, BRACOS), select(2, EXTREMOS(rig, q, Y))
			check(p > -0.1 and p < 0.15, string.format("%s: as pernas no piso (%.2f)", nome, p))
			check(b > -0.1 and b < 0.25, string.format("%s: apoiado nos antebraços (%.2f)", nome, b))
			check((EXTREMOS(rig, q, Y)) > -0.1 and alto < 3.3, nome .. ": deitado, não de pé nem enterrado")
		end
	end
end

-- a mão da lanterna não mexe na altura do corpo (defeito visto no motor: agachado com a lanterna acesa flutuava 0,6 a 0,9 stud)
for _, l in ipairs({ "lanterna", "lanterna_e", "torto", "parado" }) do
	local a, b = P.somar({ agachado = 1 }, repouso, 0.4, 0, 2.2), P.somar({ agachado = 1, [l] = 1 }, repouso, 0.4, 0, 2.2)
	check(near(a.Root.Position.Y, b.Root.Position.Y, 1e-6) and a.Root.Position.Y < -0.9, l .. " não cancela o agachar")
end
check(near(P.somar({ agachado = 0.5 }, repouso, 0, 0, 2.2).Root.Position.Y * 2, P.somar({ agachado = 1 }, repouso, 0, 0, 2.2).Root.Position.Y, 1e-6), "no meio do caminho desce metade")
check(P.somar({ agachado = 1 }, function(n) if n == "Waist" then return CFrame.new() end return nil end, 0, 0, 2.2).Root == nil, "junta que o corpo não tem é ignorada")

-- embaixo da cama: cabe entre o piso e o estrado e não sai pelos lados
local camas = 0
for _, o in ipairs(Planta.montar().itens) do
	local g = o.esconde and o.colisao == "cama" and Planta.esconderijo(o)
	if g then
		camas = camas + 1
		local d = Vector3.new(g.dx, 0, g.dz)
		check(near(d.Magnitude, 1, 1e-6), o.id .. ": direção de quem deita")
		local raiz = CFrame.fromMatrix(Vector3.new(g.x, g.y, g.z), d:Cross(Y), d, Y)
		for _, rig in ipairs(R) do
			local q = corpo(rig, { "deitado" }, 0.4, 0, raiz)
			local a, b = EXTREMOS(rig, q, Y)
			check(a - o.y > -0.08 and a - o.y < 0.12, string.format("%s %s: encostado no piso (%.2f)", o.id, rig.nome, a - o.y))
			check(b - o.y < o.A * 0.47 and b - o.y < 2, string.format("%s %s: passa embaixo do estrado (%.2f)", o.id, rig.nome, b - o.y))
			local c = Vector3.new(o.x, 0, o.z)
			local de, ate = EXTREMOS(rig, q, d)
			local lado = d:Cross(Y)
			local l1, l2 = EXTREMOS(rig, q, lado)
			check(de - c:Dot(d) > -o.F / 2 - 0.3 and ate - c:Dot(d) < o.F / 2 - 0.4, string.format("%s %s: cabe no comprimento (%.2f a %.2f de %.2f)", o.id, rig.nome, de - c:Dot(d), ate - c:Dot(d), o.F / 2))
			check(l1 - c:Dot(lado) > -o.L / 2 - 0.2 and l2 - c:Dot(lado) < o.L / 2 + 0.2, string.format("%s %s: cabe na largura (%.2f a %.2f de %.2f)", o.id, rig.nome, l1 - c:Dot(lado), l2 - c:Dot(lado), o.L / 2))
		end
	end
end
check(camas >= 4, "camas conferidas: " .. camas)
FIM()
