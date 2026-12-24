-- Pose: como o corpo de cada pessoa se dobra ao agachar, cair, se esconder ou segurar a lanterna, PURO (Story: FACELESS-SISTEMAS).
-- São giros somados por cima da animação do Roblox nas juntas R15 (Motor6D.Transform), só no cliente. X positivo leva o braço ou a coxa
-- para a frente; joelho dobra com X negativo. desce = altura que o corpo desce (em alturas de quadril), menos sobra (em studs).
local P = {}
local function g(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end

--- nome -> { juntas = { [junta] = CFrame }, desce (nil = não mexe na altura), sobra, absoluta (true = substitui a animação) }; t = tempo, vel = studs/s
function P.pose(nome, t, vel)
	local passo = math.sin((t or 0) * 6) * math.clamp((vel or 0) / 3, 0, 1)
	if nome == "agachado" then
		return { desce = 0.475, juntas = { Root = g(-14), Waist = g(-16), Neck = g(24), LeftHip = g(96), RightHip = g(82), LeftKnee = g(-126), RightKnee = g(-125), LeftAnkle = g(44), RightAnkle = g(56), LeftShoulder = g(22), LeftElbow = g(30), RightShoulder = g(26), RightElbow = g(8) } }
	end
	if nome == "engatinha" then -- na ventilação: joelhos e antebraços na chapa, a mão da lanterna aponta para a frente
		local p = 9 * passo
		return { desce = 0.544, sobra = 0.448, juntas = { Root = g(-84, 0, 3 * passo), Neck = g(48), LeftHip = g(88 + p), RightHip = g(88 - p), LeftKnee = g(-92), RightKnee = g(-92), LeftAnkle = g(-60), RightAnkle = g(-60),
			LeftShoulder = g(94 - p), RightShoulder = g(94 + p), LeftElbow = g(60), RightElbow = g(60) } }
	end
	if nome == "caido" then -- de bruços, apoiado nos antebraços; puxa o corpo com os braços e arrasta as pernas
		return { desce = 0.93, sobra = 0.36, absoluta = true, juntas = { Root = g(-80, 0, 5 * passo), Waist = g(22), Neck = g(32), LeftHip = g(-10, 0, -8 + 5 * passo), RightHip = g(-10, 0, 8 + 5 * passo), LeftKnee = g(-2), RightKnee = g(-2),
			LeftAnkle = g(-55), RightAnkle = g(-55), LeftShoulder = g(84 - 22 * passo, 0, -12), RightShoulder = g(84 + 22 * passo, 0, 12), LeftElbow = g(64 + 22 * passo), RightElbow = g(64 - 22 * passo) } }
	end
	if nome == "deitado" then -- debaixo da cama: o servidor já virou o corpo de bruços; encosta no piso, com os braços junto do corpo
		return { absoluta = true, juntas = { Root = CFrame.new(0, 0, -0.56), Waist = g(4), Neck = g(40), LeftShoulder = g(-3, 0, -3), RightShoulder = g(-3, 0, 3), LeftElbow = g(5), RightElbow = g(5), LeftHip = g(-2, 0, -4), RightHip = g(-2, 0, 4), LeftKnee = g(0), RightKnee = g(0), LeftAnkle = g(-60), RightAnkle = g(-60) } }
	end
	if nome == "lanterna" then return { juntas = { RightShoulder = g(70), RightElbow = g(16) } } end
	if nome == "lanterna_e" then return { juntas = { LeftShoulder = g(70), LeftElbow = g(16) } } end -- o reflexo segura na outra mão
	-- figuras de pé (reflexos e a imitação) não têm a animação do Roblox: respiram por aqui
	if nome == "parado" then
		local r = math.sin((t or 0) * 1.7)
		return { juntas = { Waist = g(-1.5 + 1.2 * r), Neck = g(1.5 - 0.8 * r), LeftShoulder = g(2 + r, 0, -5), RightShoulder = g(2 - r, 0, 5), LeftElbow = g(9), RightElbow = g(9) } }
	end
	if nome == "torto" then return { juntas = { Neck = g(4, 0, 38), Waist = g(0, 0, -5) } } end -- a cabeça vai caindo para o lado
	if nome == "revelado" then -- achado: a cabeça quebra para o lado e o corpo treme inteiro
		local s = math.sin((t or 0) * 41)
		return { juntas = { Neck = g(14 + 5 * s, 24 * math.sin((t or 0) * 23), 64 + 6 * s), Waist = g(-16 + 3 * s, 0, 4 * s), LeftShoulder = g(-14 + 4 * s, 0, -16), RightShoulder = g(-14 - 4 * s, 0, 16), LeftElbow = g(34), RightElbow = g(34) } }
	end
	return nil
end

--- juntas R15 de um personagem -> { nome = Motor6D ou, nos avatares novos, AnimationConstraint } (vazio em R6)
function P.juntas(ch)
	local r = {}
	for _, m in ipairs(ch:GetDescendants()) do if m:IsA("Motor6D") or m:IsA("AnimationConstraint") then r[m.Name] = m end end
	return r
end

--- transformação final de uma junta: base = o que a animação pôs; extra = da pose; w = 0..1
function P.compor(base, extra, w, absoluta)
	if absoluta then return base:Lerp(extra, w) end
	return base * CFrame.new():Lerp(extra, w)
end

P.ORDEM = { "parado", "agachado", "engatinha", "lanterna", "lanterna_e", "torto", "revelado", "deitado", "caido" }
--- soma as poses de uma pessoa: pesos = { nome = 0..1 }, atual(junta) = o que a animação pôs (nil = o corpo não tem essa junta),
--- quadril = HipHeight -> { junta = CFrame }
function P.somar(pesos, atual, t, vel, quadril)
	local r, desce = {}, 0 -- desce em studs
	quadril = math.max(1.2, quadril)
	for _, n in ipairs(P.ORDEM) do
		local w = pesos[n] or 0
		if w > 0 then
			local p = P.pose(n, t, vel)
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

return P
