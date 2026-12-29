-- Pose: como o corpo se dobra ao sentar, dirigir, carregar, cair ou se segurar na curva, PURO (Story: LASTBUS-DIRECAO).
-- São giros somados à animação do Roblox nas juntas R15 (Transform), só no aparelho de quem vê. X positivo leva braço e coxa para a
-- frente; joelho dobra com X negativo. desce = quanto o corpo baixa, em alturas de quadril (menos `sobra` studs).
local P = {}
local function g(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end

--- nome -> { juntas = { [junta] = CFrame }, desce, sobra, absoluta (true = troca a animação em vez de somar) }. a = { t, vel, lado, frente, volante }
function P.pose(nome, a)
	local t = a.t or 0
	if nome == "sentado" then
		local r = math.sin(t * 1.5)
		return { absoluta = true, juntas = { Root = CFrame.new(), Waist = g(-5 + r), Neck = g(4 - r), LeftHip = g(88, 0, -4), RightHip = g(88, 0, 4), LeftKnee = g(-82), RightKnee = g(-82), LeftAnkle = g(0), RightAnkle = g(0),
			LeftShoulder = g(32, 0, -7), RightShoulder = g(32, 0, 7), LeftElbow = g(44), RightElbow = g(44), LeftWrist = g(0), RightWrist = g(0) } }
	end
	if nome == "motorista" then -- mãos no volante, acompanhando a curva
		local v = (a.volante or 0) * 34
		return { absoluta = true, juntas = { Root = CFrame.new(), Waist = g(-7), Neck = g(3, -(a.volante or 0) * 16), LeftHip = g(82, 0, -7), RightHip = g(82, 0, 7), LeftKnee = g(-62), RightKnee = g(-58), LeftAnkle = g(-8), RightAnkle = g(-14),
			LeftShoulder = g(56 + v * 0.55, 0, 14), RightShoulder = g(56 - v * 0.55, 0, -14), LeftElbow = g(38 - v * 0.3), RightElbow = g(38 + v * 0.3), LeftWrist = g(-8), RightWrist = g(-8) } }
	end
	if nome == "carrega" then -- galão, pneu ou bateria nos dois braços
		return { juntas = { Waist = g(7), Neck = g(-4), LeftShoulder = g(48, 0, 12), RightShoulder = g(48, 0, -12), LeftElbow = g(46), RightElbow = g(46) } }
	end
	if nome == "ombro" then -- leva um amigo nas costas
		return { juntas = { Waist = g(-17), Neck = g(12), LeftShoulder = g(34, 0, -10), RightShoulder = g(34, 0, 10), LeftElbow = g(78), RightElbow = g(78) } }
	end
	if nome == "levado" then -- nas costas de alguém
		return { absoluta = true, juntas = { Root = g(-14), Waist = g(-10), Neck = g(-20, 0, 12), LeftHip = g(62, 0, -22), RightHip = g(62, 0, 22), LeftKnee = g(-74), RightKnee = g(-74), LeftShoulder = g(70, 0, 16), RightShoulder = g(70, 0, -16),
			LeftElbow = g(22), RightElbow = g(22) } }
	end
	if nome == "caido" then -- de bruços, apoiado nos antebraços
		local s = math.sin(t * 6) * math.clamp((a.vel or 0) / 3, 0, 1)
		return { desce = 0.93, sobra = 0.36, absoluta = true, juntas = { Root = g(-80, 0, 5 * s), Waist = g(22), Neck = g(32), LeftHip = g(-10, 0, -8 + 5 * s), RightHip = g(-10, 0, 8 + 5 * s), LeftKnee = g(-2), RightKnee = g(-24),
			LeftAnkle = g(-55), RightAnkle = g(-55), LeftShoulder = g(84 - 22 * s, 0, -12), RightShoulder = g(84 + 22 * s, 0, 12), LeftElbow = g(64 + 22 * s), RightElbow = g(64 - 22 * s) } }
	end
	if nome == "segura" then -- de pé no ônibus: uma mão na barra de cima
		return { juntas = { RightShoulder = g(152, 0, -8), RightElbow = g(16), RightWrist = g(-20), Waist = g(0, 0, 3) } }
	end
	if nome == "vento" then -- andando contra a ventania: curvado, braço na frente do rosto
		return { juntas = { Waist = g(-15), Neck = g(10), LeftShoulder = g(82, -20, 10), LeftElbow = g(74) } }
	end
	if nome == "trabalha" then -- mexendo em alguma coisa com as mãos
		local s, c = math.sin(t * 9), math.cos(t * 7)
		return { juntas = { Waist = g(-10), Neck = g(-6), LeftShoulder = g(58 + 9 * s, 0, 8), RightShoulder = g(64 - 12 * s, 0, -8), LeftElbow = g(38 + 8 * c), RightElbow = g(34 - 9 * c) } }
	end
	if nome == "balanco" then -- o corpo compensa a curva e a freada (lado, frente: acelerações -1..1)
		local l, f = math.clamp(a.lado or 0, -1, 1), math.clamp(a.frente or 0, -1, 1)
		return { juntas = { Waist = g(-9 * f, 0, 10 * l), Neck = g(5 * f, 0, -6 * l), Root = g(-3 * f, 0, 4 * l) } }
	end
	if nome == "comemora" then
		local s = math.sin(t * 8)
		return { juntas = { LeftShoulder = g(158 + 12 * s, 0, -14), RightShoulder = g(158 - 12 * s, 0, 14), LeftElbow = g(20), RightElbow = g(20), Neck = g(10) } }
	end
	return nil
end

P.ORDEM = { "segura", "carrega", "ombro", "trabalha", "vento", "comemora", "sentado", "motorista", "levado", "caido", "balanco" }

--- Juntas R15 de um personagem -> { nome = Motor6D ou, nos avatares novos, AnimationConstraint } (vazio em R6)
function P.juntas(ch)
	local r = {}
	for _, m in ipairs(ch:GetDescendants()) do
		if m:IsA("Motor6D") or m:IsA("AnimationConstraint") then r[m.Name] = m end
	end
	return r
end
--- As duas metades da junta, cada uma no espaço da sua peça.
function P.pontas(j)
	if j:IsA("Motor6D") then return j.C0, j.C1 end
	return j.Attachment0 and j.Attachment0.CFrame or CFrame.new(), j.Attachment1 and j.Attachment1.CFrame or CFrame.new()
end

--- Transformação final de uma junta: base = o que a animação pôs; extra = da pose; w = 0..1
function P.compor(base, extra, w, absoluta)
	if absoluta then return base:Lerp(extra, w) end
	return base * CFrame.new():Lerp(extra, w)
end

--- Soma as poses de uma pessoa: pesos = { nome = 0..1 }, atual(junta) = o que a animação pôs (nil = não tem essa junta),
--- quadril = HipHeight -> { junta = CFrame }
function P.somar(pesos, atual, a, quadril)
	local r, desce = {}, 0
	quadril = math.max(1.2, quadril)
	for _, n in ipairs(P.ORDEM) do
		local w = pesos[n] or 0
		if w > 0 then
			local p = P.pose(n, a)
			if p.desce then desce = desce + (p.desce * quadril - (p.sobra or 0) - desce) * w end
			for nome, extra in pairs(p.juntas) do
				local b = r[nome] or atual(nome)
				if b then r[nome] = P.compor(b, extra, w, p.absoluta) end
			end
		end
	end
	if r.Root and desce > 0 then r.Root = CFrame.new(0, -desce, 0) * r.Root end
	return r
end

--- Altura do centro do corpo acima do assento, medida no próprio personagem (quadril + meia coxa). juntas = P.juntas(ch)
function P.alturaSentado(ch, juntas)
	local raiz, quadril = juntas.Root, juntas.LeftHip
	local coxa = ch:FindFirstChild("LeftUpperLeg")
	if not (raiz and quadril and coxa) then return 1.5 end
	local a, b = P.pontas(raiz)
	local c = P.pontas(quadril)
	return coxa.Size.Z / 2 - (a.Position.Y - b.Position.Y + c.Position.Y)
end

return P
