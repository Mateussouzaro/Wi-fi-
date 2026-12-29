-- OnibusVisual: dá vida ao ônibus em cada aparelho (Story: LASTBUS-ONIBUS). Rodas que giram e esterçam, carroceria que balança na suspensão,
-- volante, portas que dobram, limpadores, catraca, faróis, freio, ré, pisca, luz de dentro, fumaça e a carga do fundo. Só lê atributos e a
-- física: não manda nada ao servidor.
local V = {}
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dados = require(Shared:WaitForChild("OnibusDados"))
local Itens = require(Shared:WaitForChild("ItensDados"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local D = require(script.Parent:WaitForChild("Direcao"))
local K = require(script.Parent:WaitForChild("Corpos"))
local S = require(script.Parent:WaitForChild("Estilo"))
local B = Config.ONIBUS
local rad, sin, cos = math.rad, math.sin, math.cos
local CY = Dados.CENTRO_Y

local b, pecas -- ônibus atual e o que foi achado nele
local e = { giro = 0, vol = 0, porta = { F = 0, T = 0 }, limpa = 0, tLimpa = 0, roleta = 0, roletaVai = 0, rolagem = 0, vRolagem = 0, mergulho = 0, vMergulho = 0, v = 0, a = 0, pisca = 0, freando = false }
V.e = e

-- achar as peças ------------------------------------------------------------------------------------------------------------
local function eixo(pasta, nome)
	local p = pasta and pasta:FindFirstChild(nome)
	return p and p:FindFirstChild("Junta")
end
local LUZES = { Farol = "farol", Lanterna = "farol", Freio = "freio", Re = "re", SetaF = "seta", SetaT = "seta", LuzTeto = "dentro", LuzRadio = "radio", LuzQuadro = "radio" }

local function emissor(ponto, props)
	local p = Instance.new("ParticleEmitter")
	p.Texture = S.imagem("p_fumaca")
	pcall(function()
		p.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		p.FlipbookMode = Enum.ParticleFlipbookMode.Random
		p.FlipbookStartRandom = true
	end)
	p.LightInfluence = 1
	p.Enabled = false
	for k, v in pairs(props) do p[k] = v end
	p.Parent = ponto
	return p
end
V.emissor = emissor

local function contar(m)
	local n = 0
	for _, k in ipairs({ "Lataria", "Rodas", "Portas", "Mexe" }) do
		local f = m:FindFirstChild(k)
		n = n + (f and #f:GetChildren() or 0)
	end
	return n
end

local function procurar()
	local m = b.modelo
	local rodas, portas, mexe, lat = m:FindFirstChild("Rodas"), m:FindFirstChild("Portas"), m:FindFirstChild("Mexe"), m:FindFirstChild("Lataria")
	local antes = pecas
	pecas = { n = contar(m), rodas = {}, luzes = { farol = {}, freio = {}, re = {}, seta = {}, dentro = {}, radio = {} }, pontos = antes and antes.pontos or nil, acesas = {} }
	for r in pairs(Dados.RODAS) do pecas.rodas[r] = eixo(rodas, "Roda" .. r) end
	for _, k in ipairs({ "F1", "F2", "T1", "T2" }) do pecas[k] = eixo(portas, "Folha" .. k) end
	for _, k in ipairs({ "Volante", "Catraca", "LimpadorE", "LimpadorD" }) do pecas[k] = eixo(mexe, k) end
	pecas.balanco = b.carroceria:FindFirstChild("Balanco")
	for _, p in ipairs(lat and lat:GetChildren() or {}) do
		local parte = string.match(p.Name, "^(.-)__luz__")
		local grupo = parte and LUZES[parte]
		if grupo and p:IsA("BasePart") then table.insert(pecas.luzes[grupo], { p = p, cor = p.Color }) end
	end
	if antes then -- a cor guardada é a de fábrica, não a que eu já mudei
		for g, l in pairs(pecas.luzes) do
			for _, q in ipairs(l) do
				for _, o in ipairs(antes.luzes[g] or {}) do if o.p == q.p then q.cor = o.cor end end
			end
		end
	end
	if not pecas.pontos then
		local c = b.chassi
		local pt = { dentro = {}, farol = {} }
		for _, a in ipairs(c:GetChildren()) do
			local l = a:IsA("Attachment") and a:FindFirstChild("Luz")
			if l then table.insert(string.sub(a.Name, 1, 5) == "Farol" and pt.farol or pt.dentro, l) end
		end
		local esc, mot = c:FindFirstChild("Escape"), c:FindFirstChild("FumacaMotor")
		if esc then
			pt.escape = emissor(esc, { Rate = 9, Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(14, 14), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
				Size = NumberSequence.new(0.7, 3.4), Transparency = NumberSequence.new(0.55, 1), Color = ColorSequence.new(Color3.fromRGB(70, 68, 66)), Drag = 1.2, Acceleration = Vector3.new(0, 3, 0), EmissionDirection = Enum.NormalId.Front })
		end
		if mot then
			pt.motor = emissor(mot, { Rate = 16, Lifetime = NumberRange.new(1.2, 2.6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(30, 30), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
				Size = NumberSequence.new(1.6, 7), Transparency = NumberSequence.new(0.45, 1), Color = ColorSequence.new(Color3.fromRGB(150, 150, 150)), Drag = 0.8, Acceleration = Vector3.new(0, 6, 0), EmissionDirection = Enum.NormalId.Top })
		end
		for lado, r in pairs({ E = "TE", D = "TD" }) do -- poeira e água levantadas pelas rodas de trás
			local q = Dados.RODAS[r]
			local a = Instance.new("Attachment")
			a.Name = "Poeira" .. lado
			a.CFrame = CFrame.new(q[1], 0.5 - CY, q[2] + 2) * CFrame.Angles(0, math.pi, 0)
			a.Parent = c
			pt["poeira" .. lado] = emissor(a, { Rate = 14, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(24, 18), Rotation = NumberRange.new(0, 360),
				Size = NumberSequence.new(1, 5), Transparency = NumberSequence.new(0.7, 1), Color = ColorSequence.new(Color3.fromRGB(150, 140, 126)), Drag = 1.5, EmissionDirection = Enum.NormalId.Front })
		end
		pecas.pontos = pt
	end
end

-- luzes ---------------------------------------------------------------------------------------------------------------------
local function acender(grupo, sim, forca)
	local chave = sim and (forca or 1) or 0
	if pecas.acesas[grupo] == chave then return end
	pecas.acesas[grupo] = chave
	for _, q in ipairs(pecas.luzes[grupo]) do
		q.p.Material = sim and Enum.Material.Neon or Enum.Material.Glass
		q.p.Color = sim and q.cor:Lerp(Color3.new(1, 1, 1), (forca or 1) > 1 and 0.25 or 0) or Color3.new(q.cor.R * 0.36, q.cor.G * 0.36, q.cor.B * 0.36)
	end
end

local function luzes(dt, m)
	local bateria = (m:GetAttribute("Bateria") or 100) > 2
	local farol = m:GetAttribute("Farol") == true and bateria
	acender("farol", farol)
	for _, l in ipairs(pecas.pontos.farol) do l.Enabled = farol end
	local interna = m:GetAttribute("LuzInterna") == true and bateria
	local falha = interna and (m:GetAttribute("Bateria") or 100) < 15 and math.noise(os.clock() * 9, 0, 0) > 0.12 -- bateria acabando: a luz pisca
	acender("dentro", interna and not falha)
	for _, l in ipairs(pecas.pontos.dentro) do l.Enabled = interna and not falha end
	acender("radio", bateria)
	local freando = e.freando or m:GetAttribute("Freio") == true and m:GetAttribute("Motor") == true
	acender("freio", freando and bateria)
	acender("re", e.v < -0.6 and bateria)
	local alerta = m:GetAttribute("PortaF") or m:GetAttribute("PortaT") or m:GetAttribute("Preso") or (m:GetAttribute("Tombado") or 0) ~= 0
	e.pisca = alerta and (e.pisca + dt) % 0.84 or 0
	acender("seta", bateria and alerta and e.pisca < 0.42 or false)
end

-- movimento -------------------------------------------------------------------------------------------------------------------
local function portas(dt, m)
	for k, p in pairs(Dados.PORTAS) do
		local alvo = m:GetAttribute("Porta" .. k) and 1 or 0
		local x = e.porta[k]
		if x ~= alvo then
			x = alvo > x and math.min(1, x + dt / 0.85) or math.max(0, x - dt / 0.85)
			e.porta[k] = x
		end
		local s = x * x * (3 - 2 * x)
		if pecas["aberta" .. k] ~= s then
			pecas["aberta" .. k] = s
			local t, zh = rad(82) * s, p.z0 + 0.05
			local j1, j2 = pecas[k .. "1"], pecas[k .. "2"]
			if j1 then j1.C0 = CFrame.new(6.1, -CY, zh) * CFrame.Angles(0, t, 0) end
			if j2 then j2.C0 = CFrame.new(6.1 + p.folha * sin(t), -CY, zh + p.folha * cos(t)) * CFrame.Angles(0, -t, 0) end
		end
	end
end

local function furados(m)
	local lado, frente, n = 0, 0, 0
	for r, q in pairs(Dados.RODAS) do
		if (m:GetAttribute("P" .. r) or 100) <= 10 then
			lado, frente, n = lado + (q[1] > 0 and 1 or -1), frente + (q[2] < 0 and 1 or -1), n + 1
		end
	end
	return lado, frente, n
end

--- Uma vez por quadro.
function V.passo(dt)
	local novo = N.onibus()
	if not novo then
		b, pecas = nil, nil
		return
	end
	if novo ~= b then
		b, pecas = novo, nil
		e.desde, e.rever = os.clock(), 0
	end
	local m, c = b.modelo, b.chassi
	local agora = os.clock()
	if not pecas or agora - e.desde < 25 and agora > e.rever and contar(m) ~= pecas.n then procurar() end
	if agora > e.rever then e.rever = agora + 0.5 end

	-- velocidade, aceleração e curva
	local v = D.velocidade()
	local w = c.Anchored and 0 or c.AssemblyAngularVelocity.Y
	if dt > 0 then
		local a = (v - e.v) / dt
		e.a = e.a + (math.clamp(a, -45, 30) - e.a) * math.min(1, dt * 6)
	end
	e.v = v
	local lateral = -v * w -- para a direita, positivo
	local meu = N.dirigindo()
	e.freando = meu and D.ent.freio > 0.05 and not D.re or not meu and e.a < -5 and v > 1
	-- volante e rodas da frente
	local alvo = meu and D.volante or (math.abs(v) > 1.5 and math.clamp(-math.atan(w * 24 / v) / 0.5, -1, 1) or 0)
	e.vol = e.vol + (alvo - e.vol) * math.min(1, dt * (meu and 14 or 6))
	e.giro = (e.giro + v * dt / Dados.RAIO_RODA) % (2 * math.pi)
	for r, j in pairs(pecas.rodas) do
		local q = Dados.RODAS[r]
		local esq = q[1] < 0
		local furado = (m:GetAttribute("P" .. r) or 100) <= 10
		local cambalear = furado and math.abs(v) > 1 and sin(e.giro * 2) * 0.07 or 0
		j.C0 = CFrame.new(q[1], Dados.RAIO_RODA - CY - (furado and 0.42 or 0) + math.abs(cambalear), q[2]) * CFrame.Angles(0, q[2] < 0 and -e.vol * 0.5 or 0, 0) * CFrame.Angles(0, esq and math.pi or 0, cambalear) * CFrame.Angles(esq and e.giro or -e.giro, 0, 0)
	end
	if pecas.Volante then
		local o = Dados.VOLANTE
		pecas.Volante.C0 = CFrame.new(o[1], o[2] - CY, o[3]) * CFrame.Angles(rad(28), 0, 0) * CFrame.Angles(0, -e.vol * 3.6, 0)
	end
	-- suspensão: duas molas (rolar para o lado, mergulhar na freada)
	local fl, ff, nf = furados(m)
	local ligado = m:GetAttribute("Motor") == true
	local vento = N.T.vento
	local alvoRola = math.clamp(lateral * 0.0021, -0.075, 0.075) - fl * 0.016 + (vento > 0.05 and math.noise(agora * 1.7, 4, 0) * vento * 0.09 or 0)
	local alvoMerg = math.clamp(e.a * 0.0016, -0.05, 0.036) - ff * 0.009 + (vento > 0.05 and math.noise(0, agora * 1.3, 8) * vento * 0.03 or 0)
	local h = math.min(dt, 0.04)
	e.vRolagem = e.vRolagem + ((alvoRola - e.rolagem) * 62 - e.vRolagem * 7.5) * h
	e.rolagem = e.rolagem + e.vRolagem * h
	e.vMergulho = e.vMergulho + ((alvoMerg - e.mergulho) * 74 - e.vMergulho * 9) * h
	e.mergulho = e.mergulho + e.vMergulho * h
	local solo = math.min(1, math.abs(v) / 40)
	local pula = math.noise(agora * 5.5, 1, 1) * 0.11 * solo + (ligado and sin(agora * 46) * 0.008 or 0) - (nf > 0 and 0.12 or 0)
	if pecas.balanco then pecas.balanco.C0 = CFrame.new(0, pula, 0) * CFrame.Angles(e.mergulho + math.noise(agora * 4, 7, 1) * 0.006 * solo, 0, e.rolagem) end
	-- as pessoas acompanham
	K.lado, K.frente, K.volante = math.clamp(lateral / 22, -1, 1), math.clamp(e.a / 26, -1, 1), e.vol
	portas(dt, m)
	-- limpadores
	local limpando = m:GetAttribute("Limpador") == true and (m:GetAttribute("Bateria") or 100) > 2
	if limpando or e.tLimpa > 0 then
		e.tLimpa = e.tLimpa + dt * 4.2
		if e.tLimpa >= 2 * math.pi then e.tLimpa = limpando and e.tLimpa - 2 * math.pi or 0 end
		e.limpa = (1 - cos(e.tLimpa)) / 2
	end
	local ang = rad(-55 + 88 * e.limpa)
	if pecas.angLimpa ~= ang then
		pecas.angLimpa = ang
		if pecas.LimpadorE then pecas.LimpadorE.C0 = CFrame.new(-3.2, 5.7 - CY, -23.35) * CFrame.Angles(0, 0, ang) end
		if pecas.LimpadorD then pecas.LimpadorD.C0 = CFrame.new(2.6, 5.7 - CY, -23.35) * CFrame.Angles(0, 0, ang) end
	end
	-- catraca: gira um terço de volta por pessoa que passa
	if e.roleta < e.roletaVai then
		e.roleta = math.min(e.roletaVai, e.roleta + dt * 4)
		if pecas.Catraca then pecas.Catraca.C0 = CFrame.new(-1.42, 7.15 - CY, Dados.CATRACA_Z) * CFrame.Angles(0, e.roleta, 0) end
	end
	luzes(dt, m)
	-- fumaça e poeira
	local p = pecas.pontos
	local perto = (workspace.CurrentCamera.CFrame.Position - c.Position).Magnitude < 260
	if p.escape then
		p.escape.Enabled = ligado and perto
		p.escape.Rate = 8 + (meu and D.ent.acel or math.clamp(e.a / 8, 0, 1)) * 16
	end
	if p.motor then
		local saude, temp = m:GetAttribute("SaudeMotor") or 100, m:GetAttribute("Temp") or 80
		local seco = (m:GetAttribute("Radiador") or 100) < 70 -- a água do radiador está indo embora em vapor
		local ruim = saude <= 25 or temp > 104 or seco
		p.motor.Enabled = ruim and perto
		if ruim then p.motor.Color = ColorSequence.new((temp > 104 or seco) and Color3.fromRGB(226, 228, 230) or Color3.fromRGB(58, 56, 54)) end
	end
	local poeira = math.abs(v) > 12 and perto and N.qualidade() > 1
	if p.poeiraE then p.poeiraE.Enabled = poeira end
	if p.poeiraD then p.poeiraD.Enabled = poeira end
end

--- Alguém passou pela catraca (chamado quando um passageiro cruza a linha dela).
function V.catraca() e.roletaVai = e.roletaVai + rad(120) end

-- carga no fundo: galões, pneus e baterias guardados aparecem de verdade
local cargaDe, cargaTexto
local ROTACAO = { pneu = CFrame.Angles(0, 0, 0) }
function V.cargas()
	local bus = N.onibus()
	if not bus then return end
	local texto = bus.modelo:GetAttribute("Cargas") or ""
	if cargaDe == bus.modelo and cargaTexto == texto then return end
	local pasta = bus.modelo:FindFirstChild("Cargas")
	local pecasRS = RS:FindFirstChild("Efeitos")
	if not pasta or not pecasRS then return end
	cargaDe, cargaTexto = bus.modelo, texto
	pasta:ClearAllChildren()
	local i = 0
	for item in string.gmatch(texto, "[^,]+") do
		i = i + 1
		local l, d = Dados.CARGAS[i], Itens.ITENS[item]
		local molde = l and d and pecasRS:FindFirstChild(d.peca)
		if molde then
			local m = molde:Clone()
			m:PivotTo(b and bus.carroceria.CFrame * CFrame.new(l[1], l[2] - CY, l[3]) * (ROTACAO[item] or CFrame.new()) or CFrame.new())
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
					local w = Instance.new("Weld")
					w.Part0, w.Part1 = bus.carroceria, p
					w.C0 = bus.carroceria.CFrame:ToObjectSpace(p.CFrame)
					w.Parent = p
				end
			end
			m.Parent = pasta
		end
	end
end

--- Dez vezes por segundo: quem cruzou a catraca e a carga.
local zAntes = {}
function V.lento()
	V.cargas()
	for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do
		local bp = plr:GetAttribute("BP")
		local z = bp and bp.Z
		local a = zAntes[plr]
		if a and z and (a - Dados.CATRACA_Z) * (z - Dados.CATRACA_Z) < 0 and math.abs(a - z) < 5 then
			V.catraca()
			N.avisar("catraca", plr)
		end
		zAntes[plr] = z
	end
end

return V
