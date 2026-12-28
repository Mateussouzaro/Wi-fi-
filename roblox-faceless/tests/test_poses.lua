-- FACELESS-SISTEMAS: as poses das pessoas e das figuras sobre a geometria do corpo R15 de verdade (tests/r15.lua, medida no Roblox): o pé fica
-- no piso, ninguém flutua nem afunda, a lanterna aponta para a frente e quem deita cabe embaixo de cada cama.
dofile("tests/comum.lua")
local Config = require(SHARED.Config)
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
	-- de uniforme a mão é fechada: o cabo atravessa o punho, com o pulso numa dobra que gente faz, e ainda aponta para a frente
	for _, l in ipairs({ { "parado", "lanterna", "luva" }, { "agachado", "lanterna", "luva" }, { "parado", "lanterna_e", "luva_e" }, { "parado", "agachado", "lanterna_e", "luva_e" } }) do
		local q, lado = corpo(rig, l, 0.4), l[#l] == "luva" and "Right" or "Left"
		local m, ante, nome = q[lado .. "Hand"], q[lado .. "LowerArm"], rig.nome .. " " .. table.concat(l, "+")
		local luz = (m * CFrame.Angles(math.rad(Config.MAO.LUVA.COLEGA), 0, 0)).LookVector
		check(luz.Z < -0.8 and math.abs(luz.Y) < 0.6, string.format("%s: a lanterna aponta para a frente (%.2f, %.2f)", nome, luz.Y, luz.Z))
		check(m.Position.Z < -0.8 and math.deg(math.acos(math.clamp(m.UpVector:Dot(ante.UpVector), -1, 1))) < 40, nome .. ": mão adiante do corpo e pulso possível")
	end
	-- megafone: de pé, com a lanterna ou agachado, olhando reto, para cima, para baixo ou de lado, a palma esquerda chega ao cabo com o bocal na boca
	local junta = {}
	for _, j in ipairs(rig.juntas) do junta[j[1]] = { Vector3.new(j[4][1], j[4][2], j[4][3]), Vector3.new(j[5][1], j[5][2], j[5][3]) } end
	local MM, h, m = Config.MEGAFONE.MAO, rig.partes.Head, rig.partes.LeftHand
	for _, l in ipairs({ { "parado", "megafone" }, { "parado", "lanterna", "megafone" }, { "agachado", "megafone" }, { "agachado", "lanterna", "megafone" } }) do
		for _, o in ipairs({ Vector3.new(0, 0, -1), Vector3.new(0, 0.45, -1).Unit, Vector3.new(0, -0.45, -1).Unit, Vector3.new(0.35, 0, -1).Unit, Vector3.new(-0.35, 0, -1).Unit }) do
			local w = {}
			for _, n in ipairs(l) do w[n] = 1 end
			local tr = P.somar(w, repouso, 0.4, 0, rig.quadril)
			local raiz = CFrame.new(0, rig.quadril + rig.partes.HumanoidRootPart[2] / 2, 0)
			local q = DOBRAR(rig, tr, raiz)
			local labio = q.Head * Vector3.new(0, -0.2 * h[2], -0.5 * h[3]) + o * MM.LABIO
			local cabo = CFrame.lookAt(labio, labio + o) * (Vector3.new(0, 0.45 - 1.15, 0.5 - 1.17) * MM.COLEGA)
			local palma = junta.LeftWrist[1] - junta.LeftWrist[2] - Vector3.new(0, 0.35 * m[2], 0)
			tr.LeftShoulder, tr.LeftElbow = P.alcancar(q.UpperTorso * CFrame.new(junta.LeftShoulder[1]), junta.LeftElbow[1] - junta.LeftShoulder[2], palma - junta.LeftElbow[2], cabo, q.UpperTorso:VectorToWorldSpace(Vector3.new(-0.7, -0.7, 0.1)))
			q = DOBRAR(rig, tr, raiz)
			local nome = string.format("%s %s, olhando para %.2f, %.2f", rig.nome, table.concat(l, "+"), o.X, o.Y)
			local d = (q.LeftHand * Vector3.new(0, -0.35 * m[2], 0) - cabo).Magnitude
			check(d < 0.12, string.format("%s: a palma no cabo (a %.2f)", nome, d))
			local peito, cot = rig.partes.UpperTorso, q.UpperTorso:PointToObjectSpace(q.LeftLowerArm * junta.LeftElbow[2])
			check(cot.X < -peito[1] / 2 + 0.05 or cot.Z < -peito[3] / 2 + 0.05, string.format("%s: o cotovelo não entra no peito (%.2f, %.2f, %.2f)", nome, cot.X, cot.Y, cot.Z))
			check((q.LeftLowerArm * junta.LeftElbow[2]).Y < q.Head.Position.Y - 0.35, nome .. ": nem sobe à altura dos olhos")
		end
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

-- o braço que alcança: chega em qualquer ponto ao alcance; longe demais estica para lá; nunca dá um giro inválido
do
	local base, braco, mao = CFrame.new(1, 2, 3) * CFrame.Angles(0.3, 1.1, -0.2), Vector3.new(-0.5, -0.8, 0), Vector3.new(0, -1, 0.02)
	for i = 0, 40 do
		local dir = Vector3.new(math.sin(i * 2.1), math.cos(i * 1.3), math.sin(i * 0.7 + 1)).Unit
		local longe = 0.2 + i * 0.07
		local alvo = base.Position + dir * longe
		local o, c = P.alcancar(base, braco, mao, alvo, Vector3.new(-1, -0.4, 0.2))
		local r1 = base * o
		local cot = r1 * braco
		local palma = (CFrame.new(cot) * r1.Rotation * c) * mao
		local alcance = braco.Magnitude + mao.Magnitude
		local falta = math.max(0, longe - alcance + 0.02)
		check((palma - alvo).Magnitude < falta + 1e-3 and (palma - base.Position).Unit:Dot(dir) > 0.9999, string.format("alcança a %.2f (faltaram %.3f)", longe, (palma - alvo).Magnitude))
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
