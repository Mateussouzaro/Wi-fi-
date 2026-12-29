-- GenteCorpo: como os sobreviventes se mexem (PURO). As peças do modelo são rígidas; cada uma gira na junta dela (pontos Ombro_E, Joelho_D... do
-- modelo) e leva as de baixo junto. Os giros têm os mesmos nomes e sinais de Pose (X positivo = braço e coxa para a frente, joelho dobra com X
-- negativo), então as poses dos jogadores servem aqui também. Story: LASTBUS-GENTE
local Pose = require(script.Parent.Pose)
local C = {}
local rad, sin, cos, abs, max, min, pi = math.rad, math.sin, math.cos, math.abs, math.max, math.min, math.pi
local function g(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

-- { peça, quem a carrega, ponto do modelo, junta }: quem carrega vem sempre antes
C.OSSOS = {
	{ "Quadril", nil, "Bacia", "Root" }, { "Tronco", "Quadril", "Cintura", "Waist" }, { "Cabeca", "Tronco", "Pescoco", "Neck" },
	{ "BracoE", "Tronco", "Ombro_E", "LeftShoulder" }, { "AnteE", "BracoE", "Cotovelo_E", "LeftElbow" }, { "MaoE", "AnteE", "Pulso_E", "LeftWrist" },
	{ "BracoD", "Tronco", "Ombro_D", "RightShoulder" }, { "AnteD", "BracoD", "Cotovelo_D", "RightElbow" }, { "MaoD", "AnteD", "Pulso_D", "RightWrist" },
	{ "CoxaE", "Quadril", "Quadril_E", "LeftHip" }, { "PernaE", "CoxaE", "Joelho_E", "LeftKnee" }, { "PeE", "PernaE", "Tornozelo_E", "LeftAnkle" },
	{ "CoxaD", "Quadril", "Quadril_D", "RightHip" }, { "PernaD", "CoxaD", "Joelho_D", "RightKnee" }, { "PeD", "PernaD", "Tornozelo_D", "RightAnkle" },
}

--- Junta os pontos do modelo (KitDados[chave].p) num corpo que se dobra.
function C.novo(pontos, esc)
	local c = { esc = esc, ossos = {}, onde = {} }
	for _, o in ipairs(C.OSSOS) do
		local p = pontos[o[3]][1]
		local v = Vector3.new(p[1], p[2], p[3])
		c.onde[o[1]] = v
		table.insert(c.ossos, { peca = o[1], pai = o[2], junta = o[4], ida = CFrame.new(v), volta = CFrame.new(-v) })
	end
	c.perna = c.onde.CoxaE.Y
	return c
end

--- Altura da sola mais baixa num quadro (C.quadros).
function C.sola(c, r)
	local y = 1e9
	for _, pe in ipairs({ "PeE", "PeD" }) do
		local x = c.onde[pe].X
		y = min(y, (r[pe] * Vector3.new(x, 0, 0.24 * c.esc)).Y, (r[pe] * Vector3.new(x, 0, -0.58 * c.esc)).Y)
	end
	return y
end
--- Onde cada peça vai parar: { [peça] = CFrame } para multiplicar pela posição de repouso. chao = encosta a sola mais baixa em y = 0
function C.quadros(c, giros, chao)
	local r = {}
	for _, o in ipairs(c.ossos) do
		local t = giros[o.junta]
		local pai = r[o.pai]
		local m = t and o.ida * t * o.volta or CFrame.new()
		r[o.peca] = pai and pai * m or m
	end
	if chao then
		local sobe = CFrame.new(0, (type(chao) == "number" and chao or 0) - C.sola(c, r), 0)
		for k, m in pairs(r) do r[k] = sobe * m end
	end
	return r
end

--- Mistura dois conjuntos de giros (k = 0..1).
function C.mistura(a, b, k)
	if k >= 1 then return b end
	local r = {}
	for n, x in pairs(a) do r[n] = x:Lerp(b[n] or CFrame.new(), k) end
	for n, x in pairs(b) do if not a[n] then r[n] = CFrame.new():Lerp(x, k) end end
	return r
end
--- Soma giros por cima (respirar, acenar, balançar com o ônibus).
function C.soma(a, b)
	local r = {}
	for n, x in pairs(a) do r[n] = b[n] and x * b[n] or x end
	for n, x in pairs(b) do if not a[n] then r[n] = x end end
	return r
end

-- andar -------------------------------------------------------------------------------------------------------------------
local function corrida(v) return max(0, min(1, (v - 7) / 6)) end
local function abre(v) return 25 + 14 * corrida(v) end
--- Quanto a fase (radianos) avança por stud andado: a sola não escorrega.
function C.passada(c, v) return 2 * pi / (4 * c.perna * sin(rad(abre(v))) * (1 + 0.3 * corrida(v))) end

--- Um quadro do passo. -> giros, quanto o corpo sai do chão
function C.anda(c, fase, v)
	local k, a = corrida(v), abre(v)
	local r = {}
	for i, lado in ipairs({ "Left", "Right" }) do
		local f = fase + (i - 1) * pi
		local s, vai = sin(f), max(0, cos(f)) -- vai = a perna está indo para a frente, no ar
		local coxa = a * s + 5 * k
		local joelho = -(5 + 9 * k + (44 + 38 * k) * vai ^ 1.3 * (0.72 - 0.28 * s))
		r[lado .. "Hip"] = g(coxa, 0, i == 1 and -1.5 or 1.5)
		r[lado .. "Knee"] = g(joelho)
		r[lado .. "Ankle"] = g(max(-14, min(20, -(coxa + joelho))) * (1 - 0.6 * vai))
		local x = i == 1 and 1 or -1
		r[lado .. "Shoulder"] = g(-0.85 * a * s + 6 * k, 0, -x * (5 + 3 * k))
		r[lado .. "Elbow"] = g(16 + 62 * k + 10 * max(0, -s))
	end
	r.Root = g(0, 4 * sin(fase), 0)
	r.Waist = g(-(3 + 8 * k), -9 * sin(fase), 0)
	r.Neck = g(2 + 6 * k, 5 * sin(fase), 0)
	return r, 0.2 * k * c.esc * abs(sin(fase)) ^ 2
end

-- parado: cada um tem um jeito de esperar ----------------------------------------------------------------------------------
local JEITO = {
	-- mãos juntas na frente do avental
	zefa = function() return { LeftShoulder = g(20, -44, 0), RightShoulder = g(20, 44, 0), LeftElbow = g(70), RightElbow = g(70), Neck = g(3) } end,
	-- segura as alças da mochila e balança nos pés
	bento = function(t) return { LeftShoulder = g(14, 0, 6), RightShoulder = g(14, 0, -6), LeftElbow = g(118), RightElbow = g(118), Waist = g(0, 11 * sin(t * 1.7), 0), Neck = g(6, -6 * sin(t * 1.7), 0) } end,
	-- mão na alça da bolsa
	socorro = function() return { RightShoulder = g(20, 0, -14), RightElbow = g(112), LeftShoulder = g(4, 0, -4), LeftElbow = g(12), Waist = g(0, -5, 0) } end,
	-- mãos na cintura
	tiao = function() return { LeftShoulder = g(-22, 0, -40), RightShoulder = g(-22, 0, 40), LeftElbow = g(0, 0, 62) * g(18), RightElbow = g(0, 0, -62) * g(18), Waist = g(3) } end,
	-- o rádio junto do ouvido
	abdias = function(t) return { RightShoulder = g(52, 0, 10), RightElbow = g(122 + 3 * sin(t * 2.3)), LeftShoulder = g(10, -34, 0), LeftElbow = g(66), Neck = g(-3, -14, -8) } end,
	-- a mala numa mão, a outra oferecendo
	valdo = function(t) return { RightShoulder = g(38 + 7 * sin(t * 1.9), 0, 12), RightElbow = g(64 + 9 * sin(t * 1.9)), RightWrist = g(0, 0, 14), LeftShoulder = g(0, 0, -5), LeftElbow = g(6), Neck = g(2, 5 * sin(t * 0.9), 0) } end,
	-- continência
	nunes = function() return { RightShoulder = g(12, 0, 82) * g(0, -52, 0), RightElbow = g(128), RightWrist = g(12), LeftShoulder = g(0, 0, -3), LeftElbow = g(4), Waist = g(5), Neck = g(-2) } end,
	-- olhando as nuvens, com a mão fazendo sombra
	iris = function(t) return { RightShoulder = g(42, 0, 62) * g(0, -46, 0), RightElbow = g(120), RightWrist = g(10), LeftShoulder = g(16, -30, 0), LeftElbow = g(78), Neck = g(24 + 3 * sin(t * 0.7), 9 * sin(t * 0.4), 0), Waist = g(5) } end,
	-- polegares nos suspensórios
	genival = function() return { LeftShoulder = g(-4, -42, -12), RightShoulder = g(-4, 42, 12), LeftElbow = g(108), RightElbow = g(108), Waist = g(5) } end,
}
--- t = relógio; respira sempre. id = de quem é o corpo
function C.parado(id, t)
	local r = sin(t * 1.6)
	local base = { Waist = g(-1 + r), Neck = g(1 - r), LeftShoulder = g(1.5 * r, 0, -5), RightShoulder = g(1.5 * r, 0, 5), LeftElbow = g(9), RightElbow = g(9), LeftHip = g(0, 0, -2.5), RightHip = g(0, 0, 2.5), LeftAnkle = g(0, 0, 2.5), RightAnkle = g(0, 0, -2.5) }
	local f = JEITO[id]
	if not f then return base end
	for n, x in pairs(f(t)) do base[n] = x * g(n == "Waist" and r or n == "Neck" and -r or 0) end
	return base
end

--- Acena com o braço todo (t = relógio).
function C.acena(t) return { RightShoulder = g(158, 0, 16 + 16 * sin(t * 7.5)), RightElbow = g(16, 0, -14 * sin(t * 7.5 - 0.6)), RightWrist = g(0, 0, 8 * sin(t * 7.5 - 1)) } end
--- Fala com as mãos.
function C.fala(t, id)
	local a, b = sin(t * 5.1), sin(t * 3.3 + 1)
	local r = { Neck = g(4 * a, 5 * b, 0), RightShoulder = g(30 + 9 * b, 0, -4), RightElbow = g(66 + 20 * a), RightWrist = g(0, 0, 12 * a) }
	if id ~= "valdo" and id ~= "socorro" then r.LeftShoulder, r.LeftElbow = g(26 - 8 * b, 0, 4), g(60 - 16 * a) end
	return r
end
--- Encolhido, com medo do vento.
function C.medo(t) return { Waist = g(-20 + 1.5 * sin(t * 17)), Neck = g(-12), LeftShoulder = g(74, 0, 26), RightShoulder = g(74, 0, -26), LeftElbow = g(108), RightElbow = g(108), LeftHip = g(26), RightHip = g(26), LeftKnee = g(-44), RightKnee = g(-44), LeftAnkle = g(18), RightAnkle = g(18) } end
function C.comemora(t) return Pose.pose("comemora", { t = t }).juntas end

--- Sentado: os giros e onde fica a origem do modelo para o quadril encostar num banco de altura h.
function C.sentado(t) return Pose.pose("sentado", { t = t }).juntas end
function C.noBanco(c, h) return h + 0.33 * c.esc - c.perna end

--- Gira a cabeça para olhar um ponto (em coordenadas do modelo), até onde o pescoço deixa. -> giro para somar em Neck
function C.olha(c, p)
	local n = c.onde.Cabeca
	local x, y, z = p.X - n.X, p.Y - n.Y - 0.6 * c.esc, p.Z - n.Z
	local yaw = math.atan2(-x, -z)
	if abs(yaw) > 2 then return nil end -- está atrás: não vira
	return g(max(-22, min(28, math.deg(math.atan2(y, math.sqrt(x * x + z * z))))), max(-62, min(62, math.deg(yaw))), 0)
end

-- cachorro ----------------------------------------------------------------------------------------------------------------
--- pontos = KitDados.gente_caramelo.p. jeito = "pe" | "anda" | "deita". -> { [peça] = CFrame }, na mesma conta de C.quadros
function C.cachorro(pontos, jeito, a)
	local t = a.t
	local function em(nome, giro)
		local p = pontos[nome][1]
		local v = CFrame.new(p[1], p[2], p[3])
		return v * giro * v:Inverse()
	end
	local corpo, pernas = CFrame.new(), nil
	if jeito == "anda" then
		local v = a.v or 0
		local amp = 24 + 12 * corrida(v)
		corpo = CFrame.new(0, 0.12 * abs(sin(a.fase)), 0) * g(2.5 * sin(a.fase * 2))
		pernas = { amp * sin(a.fase), -amp * sin(a.fase), -amp * sin(a.fase), amp * sin(a.fase) }
	elseif jeito == "deita" then
		local h = pontos.Perna1[1][2]
		corpo = CFrame.new(0, -h + 0.42 + 0.02 * sin(t * 1.8), 0)
		pernas = { 84, 84, 78, 78 }
	else
		corpo = CFrame.new(0, 0.015 * sin(t * 2.2), 0)
		pernas = { 0, 0, 0, 0 }
	end
	local cabeca = corpo * em("Pescoco", (a.olha or CFrame.new()) * g((a.late and -14 * abs(sin(t * 13)) or 0) + 2 * sin(t * 1.8)))
	local r = { Tronco = corpo, Rabo = corpo * em("Rabo", g(0, (a.feliz and 34 or 12) * sin(t * (a.feliz and 15 or 4)), 0)), Cabeca = cabeca, Boca = cabeca }
	for i = 1, 4 do r["Perna" .. i] = corpo * em("Perna" .. i, g(pernas[i], 0, jeito == "deita" and (i % 2 == 1 and -8 or 8) or 0)) end
	return r
end

return C
