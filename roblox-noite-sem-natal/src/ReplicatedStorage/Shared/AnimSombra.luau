-- NOITE SEM NATAL: animação procedural do Sombra (Story: NOITE-FATIA), PURA. Mesmos eixos e amplitudes do preview do
-- andar no Blender (tools/modelagem/sombra_render.py): cada rotação é em torno de um eixo do ESPAÇO DO MODELO (Blender X
-- = Roblox X, Blender Y = Roblox -Z, Blender Z = Roblox Y), aplicada em ordem. O cliente converte para Bone.Transform
-- com a orientação de repouso de cada osso (Sombra.client).
-- pose(modo, fase, t) -> { {osso, eixo (Vector3), ang}, ... }, raiz = { bob, giro }
local A = {}
local X, Yb, Zb = Vector3.new(1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0) -- eixos X, Y, Z do Blender em Roblox

local function lados(f)
	f(1, "Right", 0)
	f(-1, "Left", math.pi)
end

--- postura base: curvado, ombros para a frente, cabeça projetada, braços longos com as garras perto dos joelhos
local function base(t, k)
	k = k or 1
	table.insert(t, { "LowerTorso", X, -0.06 * k })
	table.insert(t, { "UpperTorso", X, -0.30 * k })
	table.insert(t, { "Head", X, 0.16 * k })
	lados(function(s, nm)
		table.insert(t, { nm .. "UpperArm", X, 0.30 * k })
		table.insert(t, { nm .. "UpperArm", Yb, s * 0.30 * k })
		table.insert(t, { nm .. "LowerArm", X, 0.22 * k })
		table.insert(t, { nm .. "UpperLeg", X, 0.10 * k })
		table.insert(t, { nm .. "LowerLeg", X, -0.2 * k })
		table.insert(t, { nm .. "Foot", X, 0.1 * k })
	end)
	table.insert(t, { "HatTip1", X, 0.05 })
	table.insert(t, { "HatTip2", X, 0.1 })
end

local function dedos(t, s, nm, ang)
	for i = 1, 4 do
		for j = 1, 3 do table.insert(t, { nm .. "Finger" .. i .. "_" .. j, Vector3.new(-s, 0, 0), ang + 0.03 * j }) end
	end
end

--- ciclo do andar/correr: amp 1 = andar curvado do preview; corrida = amplitudes maiores e mais curvado
local function ciclo(t, ph, amp, curva)
	table.insert(t, { "LowerTorso", Yb, 0.05 * math.sin(ph) * amp })
	table.insert(t, { "UpperTorso", X, -0.32 - curva + 0.05 * math.sin(2 * ph) * amp })
	table.insert(t, { "UpperTorso", Zb, -0.10 * math.sin(ph) * amp })
	table.insert(t, { "Head", X, 0.12 + curva * 0.6 - 0.06 * math.sin(2 * ph - 0.6) })
	table.insert(t, { "Head", Zb, 0.08 * math.sin(ph + 0.5) })
	lados(function(s, nm, off)
		local p = ph + off
		local th = 0.48 * amp * math.sin(p)
		local knee = -(0.12 + 0.85 * amp * math.max(0, math.cos(p)) ^ 1.6)
		table.insert(t, { nm .. "UpperLeg", X, th })
		table.insert(t, { nm .. "LowerLeg", X, knee })
		table.insert(t, { nm .. "Foot", X, -(th + knee) * 0.75 + 0.1 * math.sin(p) })
		table.insert(t, { nm .. "UpperArm", X, -0.38 * amp * math.sin(p) + 0.15 + curva * 0.5 })
		table.insert(t, { nm .. "UpperArm", Yb, s * 0.10 })
		table.insert(t, { nm .. "LowerArm", X, 0.35 + 0.2 * amp * math.sin(p - 0.5) })
		table.insert(t, { nm .. "Hand", X, 0.15 * math.sin(p - 1.0) })
		dedos(t, s, nm, 0.08 + 0.06 * math.sin(p - 0.4))
		local lado = s > 0 and "R" or "L"
		table.insert(t, { "CoatFront" .. lado .. "1", X, 0.55 * 0.48 * amp * math.sin(p - 0.5) })
		table.insert(t, { "CoatFront" .. lado .. "2", X, 0.25 * amp * math.sin(p - 1.1) })
		table.insert(t, { "CoatBack" .. lado .. "1", X, 0.30 * 0.48 * amp * math.sin(p - 0.7) + 0.05 })
		table.insert(t, { "CoatBack" .. lado .. "2", X, 0.18 * amp * math.sin(p - 1.3) })
	end)
	table.insert(t, { "HatTip1", X, 0.14 * math.sin(2 * ph - 1.0) })
	table.insert(t, { "HatTip2", X, 0.24 * math.sin(2 * ph - 1.8) })
end

A.MODOS = { "parado", "olhar", "andar", "correr", "porta", "pegar", "procurar", "agarrar", "morder", "soltar", "espiar", "rasgar", "vigiar", "susto", "bater",
	"rastejar", "observar" }
-- NOITE-MEDO: espiar (olhado na espreita: inclina de lado, de quina), rasgar (aviso da arrancada: cabeça treme, garras abrem),
-- vigiar (na janela, mãos no vidro), susto (atrás do jogador, braços abertos), bater (contra a janela)
A.MEDO = { espiar = true, rasgar = true, vigiar = true, susto = true, bater = true, observar = true }
-- NOITE-SOMBRA-V3: modos parados em que entram a estátua, o tamborilar e a cabeça que inclina ao observar
A.QUIETO = { parado = true, olhar = true, vigiar = true, observar = true, espiar = true }
A.TORTO = 0.2 -- rad: o pescoço quebrado de sempre (Config.PRESENCA.TORTO; o cliente pode trocar)
A.PEGOU = { agarrar = true, morder = true, soltar = true } -- sequência "pegou" (Story: NOITE-PEGOU), k = 0..1 da fase

--- (NOITE-SOMBRA-V3: conferido no rig real com tools/modelagem/sombra_pose.py: X POSITIVO no braço = para a FRENTE; os
--- ângulos negativos antigos jogavam o braço para trás)
--- braço direito agarra e segura na altura do peito, cabeça inclinada para a vítima (e = 0..1), mordida (0..1)
local function segurando(r, e, mordida, fecha)
	table.insert(r, { "RightUpperArm", X, 1.75 * e })
	table.insert(r, { "RightUpperArm", Yb, 0.45 * e })
	table.insert(r, { "RightLowerArm", X, 0.5 * e })
	table.insert(r, { "RightHand", X, -0.2 * e })
	dedos(r, 1, "Right", 0.2 + 0.8 * fecha)
	table.insert(r, { "LeftUpperArm", X, 0.5 * e })
	table.insert(r, { "LeftLowerArm", X, 0.4 * e })
	dedos(r, -1, "Left", 0.15 + 0.5 * e)
	table.insert(r, { "UpperTorso", X, -0.2 * e - 0.18 * mordida })
	table.insert(r, { "Head", X, 0.25 * e + 0.4 * mordida })
	table.insert(r, { "Head", Yb, 0.3 * e })
end

--- modo a partir dos atributos do modelo
function A.modo(estado, vel, acao, rastejar)
	if A.PEGOU[acao] then return acao end
	if rastejar and acao ~= "porta" and acao ~= "pegar" then return "rastejar" end
	if acao == "porta" or acao == "pegar" or acao == "procurar" or A.MEDO[acao] then return acao end
	if vel and vel > 12 then return "correr" end
	if vel and vel > 0.5 then return "andar" end
	if acao == "olhar" or estado == "SEARCH" or estado == "INVESTIGATE" then return "olhar" end
	return "parado"
end

--- fase avança com a distância percorrida (passo do preview: 1 ciclo a cada ~6,5 studs andando)
function A.avancar(fase, vel, dt)
	return (fase + vel * dt * (2 * math.pi / 6.5)) % (2 * math.pi * 100)
end

--- 0..1: quanto se curvar a `dist` studs (horizontal) do centro de uma porta; 1 no vão, 0 a partir de `raio`
function A.agachamento(dist, raio)
	if not dist or dist >= raio then return 0 end
	return math.clamp(1 - dist / raio, 0, 1) ^ 0.6
end

--- curva o tronco, abaixa a cabeça e dobra os joelhos ao passar por uma porta (k 0..1, max = inclinação do tronco em rad)
function A.agachar(pose, raiz, k, max)
	if not k or k <= 0 then return end
	table.insert(pose, { "LowerTorso", X, -0.35 * max * k })
	table.insert(pose, { "UpperTorso", X, -max * k })
	table.insert(pose, { "Head", X, 0.45 * max * k })
	lados(function(_, nm)
		table.insert(pose, { nm .. "UpperLeg", X, 0.5 * max * k })
		table.insert(pose, { nm .. "LowerLeg", X, -0.8 * max * k })
	end)
	raiz.bob -= 0.9 * k
end

--- de quatro (NOITE-SOMBRA-V3): o corpo deita para a frente a partir da bacia, os braços longos viram patas da frente
--- (mãos espalmadas no chão), as pernas dobram por baixo, a cabeça levanta para olhar à frente; passo em diagonal
local function rastejo(r, ph, mexe)
	local m = mexe and 1 or 0
	table.insert(r, { "LowerTorso", X, -1.2 })
	table.insert(r, { "UpperTorso", X, -0.32 + 0.06 * math.sin(2 * ph) * m })
	table.insert(r, { "UpperTorso", Zb, -0.12 * math.sin(ph) * m })
	table.insert(r, { "Head", X, 1.2 })
	table.insert(r, { "Head", Yb, A.TORTO + 0.1 * math.sin(ph * 0.5) * m })
	lados(function(s, nm, off)
		local p = ph + off
		local passo = math.sin(p) * m
		local ergue = math.max(0, math.cos(p)) * m
		table.insert(r, { nm .. "UpperArm", X, 1.75 + 0.42 * passo })
		table.insert(r, { nm .. "UpperArm", Yb, s * 0.22 })
		table.insert(r, { nm .. "LowerArm", X, -0.35 - 0.5 * ergue })
		table.insert(r, { nm .. "Hand", X, -0.55 + 0.4 * ergue })
		dedos(r, s, nm, -0.05 + 0.25 * ergue)
		-- perna da diagonal oposta: fase + pi
		local q = p + math.pi
		table.insert(r, { nm .. "UpperLeg", X, 1.75 + 0.38 * math.sin(q) * m })
		table.insert(r, { nm .. "UpperLeg", Yb, -s * 0.12 })
		table.insert(r, { nm .. "LowerLeg", X, -1.75 - 0.45 * math.max(0, math.cos(q)) * m })
		table.insert(r, { nm .. "Foot", X, 0.45 })
		local lado = s > 0 and "R" or "L"
		table.insert(r, { "CoatFront" .. lado .. "1", X, 1.0 })
		table.insert(r, { "CoatBack" .. lado .. "1", X, 0.9 + 0.1 * math.sin(p) * m })
		table.insert(r, { "CoatBack" .. lado .. "2", X, 0.3 })
	end)
	table.insert(r, { "HatTip1", X, 0.5 })
	table.insert(r, { "HatTip2", X, 0.3 })
end
A.RASTEJO_BOB = -3.6 -- Config.PRESENCA.RASTEJAR.BOB (o cliente usa o do Config)

--- camada de presença por cima de qualquer pose (cliente): pescoço torto, espasmo (k 0/1), cabeça inclinada (rad) e
--- garras tamborilando (dedo -> rad extra). tq = Presenca.novoTique(...)
function A.presenca(pose, tq, k, inclina, tambor)
	table.insert(pose, { "Head", Yb, A.TORTO + (inclina or 0) })
	if tq and k and k > 0 then
		local eixo = ({ X, Yb, Zb })[tq.eixo] or X
		if tq.alvo == "cabeca" then
			table.insert(pose, { "Head", eixo, tq.ang })
		elseif tq.alvo == "dedos" then
			local s = tq.lado == "Right" and 1 or -1
			for i = 1, 4 do
				table.insert(pose, { tq.lado .. "Finger" .. i .. "_1", Vector3.new(-s, 0, 0), tq.ang * (0.6 + 0.15 * i) })
				table.insert(pose, { tq.lado .. "Finger" .. i .. "_2", Vector3.new(-s, 0, 0), tq.ang * 0.5 })
			end
		else
			table.insert(pose, { tq.lado .. "UpperArm", Yb, tq.ang })
			table.insert(pose, { "UpperTorso", Zb, tq.ang * 0.4 })
		end
	end
	if tambor then
		for _, nm in ipairs({ "Right", "Left" }) do
			local s = nm == "Right" and 1 or -1
			for i = 1, 4 do
				local a = tambor[i] or 0
				if a ~= 0 then table.insert(pose, { nm .. "Finger" .. i .. "_1", Vector3.new(-s, 0, 0), a }) end
			end
		end
	end
end

function A.pose(modo, ph, t, k)
	local r = {}
	local raiz = { bob = 0, giro = 0 }
	if modo == "rastejar" then
		rastejo(r, ph, (k or 1) > 0)
		raiz.bob, raiz.giro = A.RASTEJO_BOB - 0.12 * math.abs(math.cos(ph)), 0.05 * math.sin(ph)
		return r, raiz
	end
	if A.PEGOU[modo] then
		k = math.clamp(k or 1, 0, 1)
		base(r, 1)
		local e = 1 - (1 - k) ^ 3
		if modo == "agarrar" then
			segurando(r, e, 0, k > 0.55 and (k - 0.55) / 0.45 or 0)
			raiz.bob = -0.25 * math.sin(math.pi * k) -- o bote: abaixa e levanta
		elseif modo == "morder" then
			local mordida = math.max(0, math.sin(k * math.pi * 3)) ^ 2 -- três botes da mandíbula
			segurando(r, 1, mordida, 1)
			table.insert(r, { "RightUpperArm", X, 0.2 * math.min(1, k * 4) }) -- traz a vítima para a máscara
		else
			segurando(r, 1 - e, 0, 1 - k)
		end
		return r, raiz
	elseif modo == "andar" then
		ciclo(r, ph, 1, 0)
		raiz.bob, raiz.giro = -0.10 * math.abs(math.cos(ph)) + 0.04, 0.06 * math.sin(ph)
	elseif modo == "correr" then
		ciclo(r, ph, 1.35, 0.22)
		raiz.bob, raiz.giro = -0.18 * math.abs(math.cos(ph)) + 0.06, 0.09 * math.sin(ph)
	else
		base(r, 1)
		-- respiração lenta + inclinações de cabeça (idle) / varredura (olhar)
		table.insert(r, { "UpperTorso", X, 0.03 * math.sin(t * 1.3) })
		if modo == "olhar" or modo == "procurar" then
			table.insert(r, { "Head", Zb, 0.75 * math.sin(t * 0.9) })
			table.insert(r, { "UpperTorso", Zb, 0.25 * math.sin(t * 0.9 - 0.4) })
			table.insert(r, { "Head", Yb, 0.12 * math.sin(t * 1.7) })
		else
			table.insert(r, { "Head", Yb, 0.28 * math.sin(t * 0.55) ^ 3 }) -- inclina a cabeça de lado, devagar
			table.insert(r, { "Head", Zb, 0.15 * math.sin(t * 0.37) })
		end
		if modo == "procurar" then
			table.insert(r, { "UpperTorso", X, -0.35 })
			table.insert(r, { "RightUpperArm", X, 0.9 })
			table.insert(r, { "RightLowerArm", X, 0.4 + 0.2 * math.sin(t * 3) })
		elseif modo == "porta" then
			table.insert(r, { "RightUpperArm", X, 1.25 })
			table.insert(r, { "RightUpperArm", Yb, 0.2 })
			table.insert(r, { "RightLowerArm", X, 0.15 })
			dedos(r, 1, "Right", 0.35)
			table.insert(r, { "UpperTorso", X, -0.15 })
		elseif modo == "espiar" then
			table.insert(r, { "LowerTorso", Yb, 0.28 })
			table.insert(r, { "UpperTorso", Yb, 0.42 })
			table.insert(r, { "Head", Yb, -0.5 + 0.04 * math.sin(t * 0.7) })
			table.insert(r, { "RightUpperArm", X, 0.6 })
			dedos(r, 1, "Right", 0.5)
		elseif modo == "rasgar" then
			table.insert(r, { "Head", Zb, 0.18 * math.sin(t * 38) })
			table.insert(r, { "Head", X, -0.25 })
			lados(function(s, nm)
				table.insert(r, { nm .. "UpperArm", X, 0.7 })
				table.insert(r, { nm .. "UpperArm", Yb, -s * 0.55 })
				dedos(r, s, nm, -0.2)
			end)
			table.insert(r, { "UpperTorso", X, -0.4 })
		elseif modo == "vigiar" or modo == "bater" then
			local k2 = modo == "bater" and math.min(1, math.abs(math.sin(t * 6))) or 1
			lados(function(s, nm)
				table.insert(r, { nm .. "UpperArm", X, 1.9 * k2 })
				table.insert(r, { nm .. "UpperArm", Yb, -s * 0.15 })
				table.insert(r, { nm .. "LowerArm", X, 0.35 })
				dedos(r, s, nm, 0.15)
			end)
			table.insert(r, { "UpperTorso", X, -0.1 })
			table.insert(r, { "Head", Yb, 0.35 })
		elseif modo == "susto" then
			lados(function(s, nm)
				table.insert(r, { nm .. "UpperArm", X, 1.2 })
				table.insert(r, { nm .. "UpperArm", Yb, -s * 0.9 })
				table.insert(r, { nm .. "LowerArm", X, 0.5 })
				dedos(r, s, nm, 0.6)
			end)
			table.insert(r, { "UpperTorso", X, -0.45 })
			table.insert(r, { "Head", X, -0.3 })
		elseif modo == "observar" then
			-- parado no fim da rua sob o poste apagado: braços soltos até os joelhos, cabeça deitada de lado
			table.insert(r, { "Head", Yb, 1.05 })
			table.insert(r, { "Head", X, -0.1 })
			table.insert(r, { "UpperTorso", X, 0.12 })
		elseif modo == "pegar" then
			lados(function(s, nm)
				table.insert(r, { nm .. "UpperArm", X, 1.45 })
				table.insert(r, { nm .. "UpperArm", Yb, -s * 0.25 })
				table.insert(r, { nm .. "LowerArm", X, 0.25 })
				dedos(r, s, nm, 0.55)
			end)
			table.insert(r, { "UpperTorso", X, -0.25 })
			table.insert(r, { "Head", X, -0.2 })
		end
		lados(function(s, nm) dedos(r, s, nm, 0.12) end)
	end
	return r, raiz
end

return A
