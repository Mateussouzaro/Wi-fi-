-- Encosto: o corpo desenhado também respeita o que é sólido (Story: FACELESS-COLISAO). O servidor mantém o tronco fora de paredes, portas e móveis; aqui a
-- coluna, a cabeça e os braços param na superfície em vez de atravessar: cada trecho gira o mínimo para a ponta ficar do lado de cá, o seguinte parte de
-- onde ele ficou e guarda a direção da animação. PURO: usado em cada aparelho (MonstroVisual) e pela sonda que mede no Roblox.
local E = {}
local Colisao = require(script.Parent.Colisao)
local Anim = require(script.Parent.AnimMonstro)

local PARTES = { { osso = "Spine1", ate = "Neck1", tipo = "TRONCO" }, { osso = "Neck1", ate = "Head", tipo = "CABECA" } }
for _, l in ipairs({ "Left", "Right" }) do
	table.insert(PARTES, { osso = l .. "UpperArm", ate = l .. "LowerArm", tipo = "BRACO" })
	table.insert(PARTES, { osso = l .. "LowerArm", ate = l .. "Hand", tipo = "BRACO" })
	table.insert(PARTES, { osso = l .. "Hand", ate = l .. "Middle4", tipo = "MAO" })
	table.insert(PARTES, { osso = l .. "UpperLeg", ate = l .. "LowerLeg", tipo = "PERNA" })
	table.insert(PARTES, { osso = l .. "LowerLeg", ate = l .. "Foot", tipo = "PERNA" })
	table.insert(PARTES, { osso = l .. "Foot", ate = l .. "Toes", tipo = "PERNA" })
end
E.PARTES = PARTES

-- só os ossos que levam da raiz até a ponta de cada parte, na ordem do rig: { nome, pai, cf, l, parte (se ela começa nele) }
local cadeias = setmetatable({}, { __mode = "k" })
local function cadeia(rig)
	local c = cadeias[rig]
	if c then return c end
	local porNome, usa, comeca = {}, {}, {}
	for _, o in ipairs(rig.ossos) do porNome[o.nome] = o end
	for i, p in ipairs(PARTES) do
		comeca[p.osso] = i
		local n = p.ate
		while n and not usa[n] do
			usa[n] = true
			n = porNome[n].pai
		end
	end
	c = {}
	for _, o in ipairs(rig.ossos) do if usa[o.nome] then table.insert(c, { nome = o.nome, pai = o.pai, cf = o.cf, parte = comeca[o.nome] }) end end
	for i, p in ipairs(PARTES) do c["ponta" .. i] = Vector3.new(0, (p.ate == "Head" or p.tipo == "MAO" or p.ate:find("Toes", 1, true)) and porNome[p.ate].l or 0, 0) end -- até a ponta do último osso
	cadeias[rig] = c
	return c
end

--- o que passa de um quadro para o outro: o giro de cada parte (vetor de rotação, no espaço do corpo)
function E.novo()
	local e = { mexe = false }
	for i in ipairs(PARTES) do e[i] = Vector3.new() end
	return e
end

-- o menor giro que deixa a ponta do segmento v fora da face (normal n, a origem a h dela); vies = para onde escorrega quem está de frente para a parede
local function desviar(v, n, h, vies)
	local l = v.Magnitude
	local d, k = v / l, math.clamp(-h / l, -1, 0.7)
	local t = d + vies * 0.12
	t = t - n * t:Dot(n)
	if t.Magnitude < 0.05 then t = Vector3.new(n.Z, -1, -n.X) - n * Vector3.new(n.Z, -1, -n.X):Dot(n) end
	return (n * k + t.Unit * math.sqrt(1 - k * k)) * l
end
--- o segmento que parte de a na direção v, desviado do que há no caminho -> v novo. cai = para onde vai quem não tem saída num canto apertado; piso = a
--- ponta não desce abaixo desta altura (pernas)
function E.livrar(ix, vivas, a, v, folga, vies, cai, piso)
	local mudou = false
	for _ = 1, 4 do
		local n, h = Colisao.freio(ix, a, a + v, folga, vivas)
		if not n and mudou and piso and a.Y + v.Y < piso - 0.01 then n, h = Vector3.new(0, 1, 0), a.Y - piso end
		if not n then return v end
		v, mudou = desviar(v, n, h, vies), true
	end
	if cai and Colisao.freio(ix, a, a + v, folga, vivas) then return cai * v.Magnitude end
	return v
end
local function girar(r) -- vetor de rotação -> CFrame
	local a = r.Magnitude
	return a > 1e-4 and CFrame.fromAxisAngle(r / a, a) or CFrame.new()
end
local function giro(v, w) -- o menor giro que leva v a w -> vetor de rotação
	local e = v:Cross(w)
	local s = e.Magnitude
	return s > 1e-6 and e / s * math.atan2(s, v:Dot(w)) or Vector3.new()
end

--- pose = a do quadro (Shared/AnimMonstro); cf = pés na origem, frente -Z; C = Config.CORPO_MONSTRO.ENCOSTO; aberto = 0..1 do rosto
--- -> { [osso] = CFrame } no lugar de Anim.cf(pose[osso]) | nil quando nada muda
function E.ajustar(est, rig, pose, cf, ix, vivas, C, aberto, dt)
	local c = cadeia(rig)
	if not est.mexe and Colisao.passa(ix, cf.X, cf.Z, cf.X, cf.Z, cf.Y, C.CORPO, vivas, C.ALCANCE) then return nil end -- nada por perto
	local W0, W1, L, troca, algum = {}, {}, {}, {}, false -- a pose da animação, a corrigida e os giros locais
	for _, o in ipairs(c) do
		L[o.nome] = Anim.cf(pose[o.nome])
		W0[o.nome] = (o.pai and W0[o.pai] or cf) * o.cf * L[o.nome]
	end
	local lado, baixo = cf.RightVector, Vector3.new(0, -1, 0)
	local entra, sai, vira = 1 - math.exp(-C.ENTRA * dt), 1 - math.exp(-C.SAI * dt), {}
	for _, o in ipairs(c) do
		local n, i = o.nome, o.parte
		local base = (o.pai and W1[o.pai] or cf) * o.cf
		if not i then
			W1[n], vira[n] = base * L[n], vira[o.pai]
		else
			local p = PARTES[i]
			local a, v = (base * L[n]).Position, W0[p.ate] * c["ponta" .. i] - W0[n].Position
			local folga, vies, cai, piso = C.FOLGA.BRACO, baixo, baixo, nil
			if p.tipo == "TRONCO" then folga, vies, cai = { dir = lado, lado = C.FOLGA.OMBROS, frente = C.FOLGA.PEITO, alto = 0.1 }, -baixo, -baixo
			elseif p.tipo == "CABECA" then folga, vies, cai = C.FOLGA.CABECA + (C.FOLGA.FLOR - C.FOLGA.CABECA) * aberto, -baixo, nil
			elseif p.tipo == "PERNA" then vies, cai, piso = Vector3.new(), nil, math.min(a.Y + v.Y, cf.Y + C.TORNOZELO)
			else vies = baixo + lado * (n:sub(1, 1) == "L" and -0.5 or 0.5) end
			local w = E.livrar(ix, vivas, a, v, folga, vies, cai, piso)
			local quer, de = w ~= v and cf:VectorToObjectSpace(giro(v, w)) or Vector3.new(), est[i]
			if quer.Magnitude > 1e-4 or de.Magnitude > 0.004 then -- vai e volta aos poucos, mas o que já entrou sai na hora
				de = de + (quer - de) * (quer.Magnitude >= de.Magnitude and entra or sai)
				local u = girar(cf:VectorToWorldSpace(de)) * v
				w = E.livrar(ix, vivas, a, u, folga, vies, cai, piso)
				if w ~= u then de = cf:VectorToObjectSpace(giro(v, w)) end
			else de = quer end
			est[i] = de
			local girou = de.Magnitude > 1e-4
			W1[n] = CFrame.new(a) * girar(cf:VectorToWorldSpace(de)) * W0[n].Rotation
			vira[n] = girou
			if girou or vira[o.pai] then
				troca[n] = base:Inverse() * W1[n]
				vira[n], algum = true, algum or girou
			end
		end
	end
	est.mexe, est.W = algum, W1
	return next(troca) and troca or nil
end

--- o que o corpo desenhado respeita, a partir da planta montada: { ix = caixas sólidas, vaos = passagens estreitas }
function E.mundo(P)
	local m = { ix = Colisao.indice(P.caixas, Colisao.solido), vaos = {} }
	for _, v in ipairs(P.vaos) do
		if v.tipo ~= "janela" and v.tipo ~= "duto" and not v.secreta then
			local meio = v.tipo == "porta" and 2.35 or (v.larg or 8) / 2
			if meio < 3.6 then table.insert(m.vaos, { x = v.eixo == "z" and v.c or v.pos, z = v.eixo == "z" and v.pos or v.c, y = v.y, deitado = v.eixo == "z", meio = meio }) end
		end
	end
	return m
end
--- atravessando uma porta, os dois lados do vão viram paredes compridas para os braços: eles se fecham antes de chegar ao batente. t = lista a completar
function E.funil(m, cf, C, t)
	local p, d = cf.Position, cf.LookVector
	for _, v in ipairs(m.vaos) do
		local dx, dz = p.X - v.x, p.Z - v.z
		local lado, longe, rumo = dx, dz, d.Z
		if not v.deitado then lado, longe, rumo = dz, dx, d.X end
		if math.abs(longe) < C.VAO.DIST and math.abs(lado) < v.meio - C.VAO.LADO + 0.4 and math.abs(p.Y - v.y) < 4 and math.abs(rumo) > 0.55 then
			for s = -1, 1, 2 do
				local fora = s * (v.meio + 0.3)
				table.insert(t, Colisao.caixa({ x = v.x + (v.deitado and fora or 0), y = v.y + 6, z = v.z + (v.deitado and 0 or fora), sx = v.deitado and 0.6 or 2 * C.VAO.DIST, sy = 12, sz = v.deitado and 2 * C.VAO.DIST or 0.6, tipo = "vao" }))
			end
		end
	end
	return t
end

--- onde a parte i ficou no último ajuste, no mundo -> começo, ponta (para medir)
function E.trecho(est, i, rig)
	local p, c = PARTES[i], cadeia(rig or require(script.Parent.RigMonstro))
	return est.W[p.osso].Position, est.W[p.ate] * c["ponta" .. i]
end

return E
