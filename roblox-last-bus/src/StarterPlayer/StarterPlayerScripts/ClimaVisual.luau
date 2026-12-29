-- ClimaVisual: o céu da viagem (Story: LASTBUS-TORNADO). Do fim de tarde à noite conforme a estrada avança, cada vez mais escuro e
-- esverdeado perto do Devorador; chuva que não atravessa teto nem lataria, gotas no para-brisa, granizo, folhas ao vento e relâmpagos.
local C = { chuva = 0, teto = false, noite = 0, granizo = 0, folhas = 0 }
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Viagem = require(Shared:WaitForChild("Viagem"))
local Dados = require(Shared:WaitForChild("OnibusDados"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local T = require(script.Parent:WaitForChild("TornadoVisual"))
local D = require(script.Parent:WaitForChild("Direcao"))
local V3, cor = Vector3.new, Color3.fromRGB

-- a luz ao longo da viagem: f = quanto da estrada já passou
C.CEU = {
	{ f = 0.00, hora = 17.45, brilho = 2.1, amb = cor(78, 72, 78), fora = cor(118, 104, 104), dens = 0.33, nevoa = 2.0, ar = cor(206, 172, 138), some = cor(112, 84, 80), tom = cor(255, 243, 226), sat = 0.05, nuvem = cor(134, 116, 114), expo = 0.14, funil = cor(206, 196, 190) },
	{ f = 0.30, hora = 17.85, brilho = 1.5, amb = cor(66, 64, 78), fora = cor(96, 92, 104), dens = 0.37, nevoa = 2.3, ar = cor(176, 142, 128), some = cor(82, 68, 80), tom = cor(255, 236, 222), sat = 0.03, nuvem = cor(104, 94, 104), expo = 0.2, funil = cor(178, 172, 176) },
	{ f = 0.62, hora = 18.35, brilho = 0.8, amb = cor(52, 56, 74), fora = cor(70, 76, 96), dens = 0.40, nevoa = 2.2, ar = cor(96, 98, 118), some = cor(44, 48, 66), tom = cor(232, 238, 255), sat = -0.02, nuvem = cor(66, 68, 84), expo = 0.34, funil = cor(140, 144, 156) },
	{ f = 1.00, hora = 19.2, brilho = 0.7, amb = cor(46, 52, 70), fora = cor(60, 68, 90), dens = 0.42, nevoa = 2.1, ar = cor(66, 74, 94), some = cor(30, 36, 52), tom = cor(222, 232, 255), sat = -0.04, nuvem = cor(48, 54, 70), expo = 0.46, funil = cor(122, 128, 142) },
}

local function entre(f)
	local L = C.CEU
	for i = 2, #L do
		if f <= L[i].f then return L[i - 1], L[i], (f - L[i - 1].f) / (L[i].f - L[i - 1].f) end
	end
	return L[#L], L[#L], 0
end
--- Valores do céu em f (0..1), com `perto` 0..1 do Devorador puxando para o verde escuro.
function C.ceu(f, perto)
	local a, b, k = entre(math.clamp(f, 0, 1))
	local r = {}
	for n, v in pairs(a) do
		if type(v) == "number" then r[n] = v + (b[n] - v) * k else r[n] = v:Lerp(b[n], k) end
	end
	perto = perto or 0
	r.brilho = r.brilho * (1 - 0.35 * perto)
	r.dens = r.dens + 0.06 * perto
	r.nevoa = r.nevoa + 0.7 * perto
	r.ar = r.ar:Lerp(cor(92, 104, 86), 0.6 * perto)
	r.some = r.some:Lerp(cor(40, 50, 44), 0.6 * perto)
	r.tom = r.tom:Lerp(cor(222, 240, 214), 0.5 * perto)
	r.nuvem = r.nuvem:Lerp(cor(54, 62, 56), 0.6 * perto)
	return r
end

local prog, pertoS = 0, 0
local flash = 0
local ar, cc, nuvens
local function pintar(dt)
	local alvo = math.clamp(N.bus("S", 0) / Viagem.fim(), 0, 1)
	prog = prog + (alvo - prog) * math.min(1, dt * (math.abs(alvo - prog) > 0.3 and 3 or 0.35))
	local p = N.T.ativa and math.clamp(1 - (N.T.dist - 260) / 900, 0, 1) or 0
	pertoS = pertoS + (p - pertoS) * math.min(1, dt * 0.8)
	C.noite = math.clamp((prog - 0.35) / 0.4, 0, 1)
	local q = C.ceu(prog, pertoS)
	C.q = q
	Lighting.ClockTime = q.hora
	Lighting.Brightness = q.brilho
	Lighting.Ambient, Lighting.OutdoorAmbient = q.amb, q.fora
	ar = ar or Lighting:FindFirstChild("Ar")
	cc = cc or Lighting:FindFirstChild("Cor")
	if ar then ar.Density, ar.Haze, ar.Color, ar.Decay = q.dens, q.nevoa, q.ar, q.some end
	if cc then cc.TintColor, cc.Saturation = q.tom, q.sat end
	if not nuvens then
		local t = workspace:FindFirstChildOfClass("Terrain")
		nuvens = t and t:FindFirstChildOfClass("Clouds")
	end
	if nuvens then nuvens.Color = q.nuvem end
	T.tom = q.funil
end

-- emissores -------------------------------------------------------------------------------------------------------------------
local pasta, chuvaP, folhasP, respingoP, granizoP, cortinas, gotas
local function placa(nome, tam)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow, p.Size = true, false, false, false, 1, false, tam
	p.Parent = pasta
	return p
end
local function emissor(p, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in pairs(props) do e[k] = v end
	e.Parent = p
	return e
end
local CHUVA = { Texture = "", Lifetime = NumberRange.new(0.5, 0.62), Speed = NumberRange.new(74, 92), SpreadAngle = Vector2.new(3, 3), Size = NumberSequence.new(1.5), Squash = NumberSequence.new(1.2), LightInfluence = 0.75, Transparency = NumberSequence.new(0.42),
	Color = ColorSequence.new(cor(206, 220, 236)), EmissionDirection = Enum.NormalId.Bottom, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp }
local function quadros2x2(e, modo)
	pcall(function()
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = modo
		e.FlipbookStartRandom = modo == Enum.ParticleFlipbookMode.Random
	end)
end

local function preparar()
	pasta = Instance.new("Folder")
	pasta.Name = "Clima"
	CHUVA.Texture = S.imagem("p_chuva")
	chuvaP = placa("Chuva", V3(74, 1, 74))
	emissor(chuvaP, CHUVA).Name = "E"
	granizoP = placa("Granizo", V3(70, 1, 70))
	emissor(granizoP, { Name = "E", Texture = S.imagem("p_brilho"), Lifetime = NumberRange.new(0.5, 0.65), Speed = NumberRange.new(80, 100), SpreadAngle = Vector2.new(4, 4), Size = NumberSequence.new(0.34), LightInfluence = 0.8,
		Transparency = NumberSequence.new(0.05), Color = ColorSequence.new(cor(236, 244, 252)), EmissionDirection = Enum.NormalId.Bottom })
	respingoP = placa("Respingo", V3(56, 0.4, 56))
	local r = emissor(respingoP, { Name = "E", Texture = S.imagem("p_respingo"), Lifetime = NumberRange.new(0.32, 0.42), Speed = NumberRange.new(0.02, 0.04), Size = NumberSequence.new(0.5, 1.5), LightInfluence = 0.8,
		Transparency = NumberSequence.new(0.35, 1), Color = ColorSequence.new(cor(214, 226, 240)), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular })
	quadros2x2(r, Enum.ParticleFlipbookMode.OneShot)
	folhasP = placa("Folhas", V3(70, 26, 1))
	local f = emissor(folhasP, { Name = "E", Texture = S.imagem("p_folhas"), Lifetime = NumberRange.new(1.3, 2.4), Speed = NumberRange.new(26, 48), SpreadAngle = Vector2.new(16, 12), Size = NumberSequence.new(0.75), LightInfluence = 1,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-280, 280), Acceleration = V3(0, 1, 0), EmissionDirection = Enum.NormalId.Front })
	quadros2x2(f, Enum.ParticleFlipbookMode.Random)
	-- a bordo a chuva cai do lado de fora: cortinas à esquerda, à direita, na frente e atrás
	cortinas = {}
	for i, q in ipairs({ { -17, 0, 18, 54 }, { 17, 0, 18, 54 }, { 0, -36, 50, 20 }, { 0, 36, 50, 20 } }) do
		local p = placa("Cortina" .. i, V3(q[3], 1, q[4]))
		emissor(p, CHUVA).Name = "E"
		cortinas[i] = { p = p, x = q[1], z = q[2], area = q[3] * q[4] / 2000 }
	end
	pasta.Parent = workspace
end

--- Vidro da frente molhado: a textura fica numa placa invisível colada por dentro do para-brisa.
local function vidro(b)
	if gotas and gotas.dono == b.modelo and gotas.p.Parent then return gotas end
	local p = Instance.new("Part")
	p.Name = "GotasDoVidro"
	p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Massless, p.CastShadow, p.Size = false, false, false, 1, true, false, V3(11.2, 4.6, 0.05)
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = b.carroceria, p
	w.C0 = CFrame.new(0, 8.75 - Dados.CENTRO_Y, -22.42) * CFrame.Angles(math.rad(-5), 0, 0)
	w.Parent = p
	local t = Instance.new("Texture")
	t.Texture, t.Face, t.StudsPerTileU, t.StudsPerTileV, t.Transparency = S.imagem("gotas"), Enum.NormalId.Back, 4.2, 4.2, 1
	t.Parent = p
	p.Parent = b.modelo
	gotas = { p = p, t = t, dono = b.modelo, molhado = 0 }
	return gotas
end

local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
local proxTeto = 0
local function verTeto(cam, b)
	local fora = { pasta }
	if b then table.insert(fora, b.modelo) end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(fora, p.Character) end
	end
	filtro.FilterDescendantsInstances = fora
	C.teto = workspace:Raycast(cam, V3(0, 64, 0), filtro) ~= nil
	local r = workspace:Raycast(cam + V3(0, 2, 0), V3(0, -60, 0), filtro)
	C.chaoY = r and r.Position.Y or 0
end

--- Quanto chove agora (0..1): começa fraco, aperta com a estrada e perto dele; sempre em ondas.
local function quantaChuva(agora)
	local s = N.bus("S", 0) / Viagem.fim()
	local onda = math.noise(agora * 0.045, 5.5, 0) * 0.28
	return math.clamp(0.16 + s * 0.62 + pertoS * 0.35 + onda, 0.05, 1)
end

local RATE = { 90, 210, 380 }
local dentroAntes
local function molhar(dt, agora)
	local cam = workspace.CurrentCamera.CFrame
	local b = N.onibus()
	if agora >= proxTeto then
		proxTeto = agora + 0.25
		verTeto(cam.Position, b)
	end
	local alvo = quantaChuva(agora)
	C.chuva = C.chuva + (alvo - C.chuva) * math.min(1, dt * 0.6)
	local q = N.qualidade()
	local l = b and b.chassi.CFrame:PointToObjectSpace(cam.Position)
	local dentro = l ~= nil and math.abs(l.X) < 6.3 and math.abs(l.Z) < 23.5 and math.abs(l.Y) < 5.6
	C.dentro = dentro
	local noTunel = C.teto
	-- fora: chapa em cima da câmera, adiantada para onde ela olha
	local frente = V3(cam.LookVector.X, 0, cam.LookVector.Z)
	local centro = cam.Position + frente * 20
	chuvaP.CFrame = CFrame.new(centro.X, cam.Position.Y + 30, centro.Z)
	local e = chuvaP.E
	e.Enabled = not dentro and not C.teto
	e.Rate = RATE[q] * C.chuva
	if dentro ~= dentroAntes then dentroAntes = dentro end
	for _, k in ipairs(cortinas) do
		k.p.E.Enabled = dentro and not noTunel
		if dentro then
			k.p.CFrame = b.chassi.CFrame * CFrame.new(k.x, 14, k.z)
			k.p.E.Rate = RATE[q] * C.chuva * k.area
		end
	end
	respingoP.CFrame = CFrame.new(centro.X, (C.chaoY or 0) + 0.12, centro.Z)
	respingoP.E.Enabled = q > 1 and not dentro and not C.teto and cam.Position.Y - (C.chaoY or 0) < 40
	respingoP.E.Rate = (q == 3 and 130 or 60) * C.chuva
	-- granizo
	local g = N.agora()
	local cai = g >= N.est("GranizoDe", 0) and g < N.est("GranizoAte", 0)
	C.granizo = C.granizo + ((cai and 1 or 0) - C.granizo) * math.min(1, dt * 3)
	granizoP.CFrame = chuvaP.CFrame + (dentro and frente * 26 or V3())
	granizoP.E.Enabled = C.granizo > 0.05 and not C.teto and not dentro
	granizoP.E.Rate = (q == 1 and 70 or q == 2 and 150 or 260) * C.granizo
	if dentro and C.granizo > 0.05 then
		for _, k in ipairs(cortinas) do k.p.E.Rate = k.p.E.Rate * 1.5 end
	end
	-- para-brisa
	if b then
		local v = vidro(b)
		local limpa = b.modelo:GetAttribute("Limpador") == true and (b.modelo:GetAttribute("Bateria") or 100) > 2
		local m = noTunel and 0 or C.chuva * (limpa and 0.3 or 1) * (1 + math.min(0.4, math.abs(D.velocidade()) / 120))
		v.molhado = v.molhado + (m - v.molhado) * math.min(1, dt * (limpa and 5 or 0.8))
		local tr = 1 - math.clamp(v.molhado, 0, 1) * 0.62
		if math.abs(tr - v.t.Transparency) > 0.01 then v.t.Transparency = tr end
		if not limpa and N.qualidade() > 1 then v.t.OffsetStudsV = (v.t.OffsetStudsV - dt * 0.12 * C.chuva) % 4.2 end
	end
end

--- Folhas e papéis: o primeiro aviso de que ele vem. Sempre voam para dentro do funil; na rajada, para o lado dela.
local function ventar(dt)
	local cam = workspace.CurrentCamera.CFrame.Position
	local o = N.T
	local alvo = 0.06 + o.vento * 1.3
	if o.ativa and o.eta < 110 then alvo = alvo + (1 - o.eta / 110) * 0.4 end
	local dir = V3(o.x - cam.X, 0, o.z - cam.Z)
	local vel = 30
	local b = N.onibus()
	if b then
		local ini, fim = b.modelo:GetAttribute("RajadaIni") or 0, b.modelo:GetAttribute("RajadaFim") or 0
		local g = N.agora()
		if g >= ini - 0.6 and g < fim then
			dir = b.chassi.CFrame.RightVector * ((b.modelo:GetAttribute("Rajada") or 0) >= 0 and 1 or -1)
			alvo, vel = 1.2, 62
			C.rajada = true
		else
			C.rajada = false
		end
	end
	C.folhas = C.folhas + (alvo - C.folhas) * math.min(1, dt * 1.5)
	if dir.Magnitude < 1 then dir = V3(1, 0, 0) end
	dir = dir.Unit
	local frente = workspace.CurrentCamera.CFrame.LookVector
	local centro = cam + V3(frente.X, 0, frente.Z) * (C.dentro and 46 or 24)
	folhasP.CFrame = CFrame.lookAt(centro - dir * 34 + V3(0, 4, 0), centro + V3(0, 4, 0))
	local e = folhasP.E
	local rate = (N.qualidade() == 1 and 12 or N.qualidade() == 2 and 26 or 44) * math.min(1.4, C.folhas)
	e.Enabled = rate > 0.6 and not (C.teto and not C.dentro)
	e.Rate = rate
	e.Speed = NumberRange.new(vel * (0.8 + o.vento), vel * (1.3 + o.vento))
end

-- relâmpago ---------------------------------------------------------------------------------------------------------------------
local prox = 8
local raios = {}
--- Desenha um raio do céu até `ate` por uma fração de segundo.
function C.raio(ate, topo, grosso)
	local m = Instance.new("Folder")
	m.Name = "Raio"
	local p = V3(ate.X + (math.random() - 0.5) * 120, topo, ate.Z + (math.random() - 0.5) * 120)
	local n = N.qualidade() == 1 and 5 or 9
	local function trecho(a, b, g)
		local s = Instance.new("Part")
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
		s.Material, s.Color = Enum.Material.Neon, cor(214, 226, 255)
		s.Size = V3(g, g, (b - a).Magnitude + g * 0.5)
		s.CFrame = CFrame.lookAt((a + b) / 2, b)
		s.Parent = m
	end
	for i = 1, n do
		local f = i / n
		local alvo = V3(p.X + (ate.X - p.X) / (n - i + 1), topo + (ate.Y - topo) * f, p.Z + (ate.Z - p.Z) / (n - i + 1))
		if i < n then alvo = alvo + V3((math.random() - 0.5) * topo * 0.14, 0, (math.random() - 0.5) * topo * 0.14) end
		trecho(p, alvo, grosso)
		if i > 2 and i < n and math.random() < 0.35 then
			local g = alvo + V3((math.random() - 0.5) * topo * 0.3, -topo * 0.14, (math.random() - 0.5) * topo * 0.3)
			trecho(alvo, g, grosso * 0.55)
		end
		p = alvo
	end
	m.Parent = workspace
	table.insert(raios, { m = m, ate = os.clock() + 0.17 })
end

--- Clarão no céu (forca 0..1). Com a opção de clarões desligada só o funil acende de leve.
function C.clarear(forca)
	flash = math.max(flash, N.config.clarao and forca or 0)
	T.relampago(N.config.clarao and forca or 0.25)
end

local function relampejar(dt)
	prox = prox - dt
	if prox <= 0 then
		local p = pertoS
		prox = 5 + math.random() * 11 - 4 * p
		local cam = workspace.CurrentCamera.CFrame.Position
		local a = math.random() * 6.28
		if math.random() < 0.6 and N.T.ativa then a = math.atan2(N.T.z - cam.Z, N.T.x - cam.X) + (math.random() - 0.5) * 1.1 end
		local d = 420 + math.random() * 420
		if math.random() < 0.62 then C.raio(V3(cam.X + math.cos(a) * d, 0, cam.Z + math.sin(a) * d), 330, 2.2) end
		C.clarear(0.45 + math.random() * 0.4)
		N.avisar("trovao", d)
	end
	local agora = os.clock()
	for i = #raios, 1, -1 do
		if agora >= raios[i].ate then
			raios[i].m:Destroy()
			table.remove(raios, i)
		end
	end
	flash = math.max(0, flash - dt * (flash > 0.35 and 6 or 2.2))
	local tremula = flash > 0.02 and (0.75 + 0.25 * math.noise(agora * 40, 0, 0)) or 0
	local base = C.q and C.q.expo or 0.15
	local expo = base + flash * 1.15 * tremula
	if math.abs(Lighting.ExposureCompensation - expo) > 0.004 then Lighting.ExposureCompensation = expo end
end

--- Raio de verdade num ponto (evento do servidor).
function C.raioPerto(x, y, z)
	C.raio(V3(x, y or 20, z), 260, 1.6)
	C.clarear(1)
end

local lento = 1
--- Uma vez por quadro, depois da câmera e do tornado.
function C.passo(dt)
	if not pasta then preparar() end
	lento = lento + dt
	if lento > 0.12 then
		pintar(lento)
		lento = 0
	end
	molhar(dt, os.clock())
	ventar(dt)
	relampejar(dt)
end

--- Partida nova: volta ao fim de tarde na hora.
function C.zerar() prog, pertoS, lento = 0, 0, 1 end
C._RAIO = Config.TORNADO.RAIO_VENTO

return C
