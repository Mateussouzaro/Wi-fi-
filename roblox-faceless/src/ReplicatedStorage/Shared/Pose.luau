-- Pose: como o corpo de cada pessoa se dobra ao agachar, cair, se esconder ou segurar a lanterna, PURO (Story: FACELESS-SISTEMAS).
-- São giros somados por cima da animação do Roblox nas juntas R15 (Motor6D.Transform), só no cliente. X positivo leva o braço ou a coxa
-- para a frente; joelho dobra com X negativo. d = altura que o corpo desce (em alturas de quadril).
local P = {}
local function g(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end

--- nome -> { juntas = { [junta] = CFrame }, desce, absoluta (true = substitui a animação) }; t = tempo, vel = studs/s
function P.pose(nome, t, vel)
	local passo = math.sin((t or 0) * 6) * math.clamp((vel or 0) / 3, 0, 1)
	if nome == "agachado" then
		return { desce = 0.46, juntas = { Root = g(-14), Waist = g(-16), Neck = g(24), LeftHip = g(82), RightHip = g(58), LeftKnee = g(-112), RightKnee = g(-104), LeftAnkle = g(30), RightAnkle = g(42), LeftShoulder = g(22), LeftElbow = g(30) } }
	end
	if nome == "caido" then -- de bruços, arrastando-se
		return { desce = 0.86, absoluta = true, juntas = { Root = g(-82, 0, 4 * passo), Waist = g(16), Neck = g(48), LeftHip = g(6 + 14 * passo, 0, -10), RightHip = g(6 - 14 * passo, 0, 10), LeftKnee = g(-14 - 20 * math.max(0, passo)), RightKnee = g(-14 - 20 * math.max(0, -passo)),
			LeftShoulder = g(136 - 26 * passo, 0, -14), RightShoulder = g(136 + 26 * passo, 0, 14), LeftElbow = g(48 + 20 * passo), RightElbow = g(48 - 20 * passo) } }
	end
	if nome == "deitado" then -- debaixo da cama: o servidor já virou o corpo de bruços
		return { desce = 0, absoluta = true, juntas = { Neck = g(36), LeftShoulder = g(150, 0, -12), RightShoulder = g(150, 0, 12), LeftElbow = g(80), RightElbow = g(80), LeftHip = g(2, 0, -6), RightHip = g(2, 0, 6) } }
	end
	if nome == "lanterna" then return { desce = 0, juntas = { RightShoulder = g(70), RightElbow = g(16) } } end
	if nome == "lanterna_e" then return { desce = 0, juntas = { LeftShoulder = g(70), LeftElbow = g(16) } } end -- o reflexo segura na outra mão
	-- figuras de pé (reflexos e a imitação) não têm a animação do Roblox: respiram por aqui
	if nome == "parado" then
		local r = math.sin((t or 0) * 1.7)
		return { desce = 0, juntas = { Waist = g(-1.5 + 1.2 * r), Neck = g(1.5 - 0.8 * r), LeftShoulder = g(2 + r, 0, -5), RightShoulder = g(2 - r, 0, 5), LeftElbow = g(9), RightElbow = g(9) } }
	end
	if nome == "torto" then return { desce = 0, juntas = { Neck = g(4, 0, 38), Waist = g(0, 0, -5) } } end -- a cabeça vai caindo para o lado
	if nome == "revelado" then -- achado: a cabeça quebra para o lado e o corpo treme inteiro
		local s = math.sin((t or 0) * 41)
		return { desce = 0.04, juntas = { Neck = g(14 + 5 * s, 24 * math.sin((t or 0) * 23), 64 + 6 * s), Waist = g(-16 + 3 * s, 0, 4 * s), LeftShoulder = g(-14 + 4 * s, 0, -16), RightShoulder = g(-14 - 4 * s, 0, 16), LeftElbow = g(34), RightElbow = g(34) } }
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

return P
