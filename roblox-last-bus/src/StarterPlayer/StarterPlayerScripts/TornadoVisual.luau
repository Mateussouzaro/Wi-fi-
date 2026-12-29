-- TornadoVisual: O Devorador na tela (Story: LASTBUS-TORNADO). Onde ele está vem do servidor (Nucleo.T); aqui ele gira, ondula, levanta
-- poeira, carrega destroços e puxa quem está a pé. De longe é desenhado mais perto e menor, na mesma linha de visão: o tamanho aparente é
-- o real e ele nunca some do horizonte em aparelho fraco.
local T = { clarao = 0 }
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local V3, sin, cos, noise = Vector3.new, math.sin, math.cos, math.noise

T.DESENHO = { 520, 780, 1080 } -- até onde é desenhado no lugar de verdade, por qualidade
T.DESTROCOS = { 5, 12, 22 }
local ALTURA = 700

local pasta, aneis, nuvens, destrocos, chaoP, poeira, luzRaio
local escala, qual, t = nil, nil, 0

local function guardar(m, lista, extra)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local nome, i = string.match(p.Name, "^(%a+)(%d+)")
			local q = { p = p, pos = p.Position, tam = p.Size, nome = nome or p.Name, i = tonumber(i) or 1, fase = #lista * 1.37, sa = p:FindFirstChildOfClass("SurfaceAppearance") }
			p.CastShadow = false
			for k, v in pairs(extra or {}) do q[k] = v end
			table.insert(lista, q)
		end
	end
	m.Parent = pasta
end

local function preparar()
	local ef = RS:FindFirstChild("Efeitos")
	local a, b = ef and ef:FindFirstChild("tornado"), ef and ef:FindFirstChild("nuvem_teto")
	if not a or not b or #a:GetChildren() < 22 or #b:GetChildren() < 8 then return false end
	pasta = Instance.new("Folder")
	pasta.Name = "Tempestade"
	aneis, nuvens, destrocos = {}, {}, {}
	guardar(a:Clone(), aneis)
	guardar(b:Clone(), nuvens)
	for _, q in ipairs(aneis) do
		-- os anéis de baixo giram mais depressa; os véus, por fora, mais devagar
		local f = q.pos.Y / ALTURA
		q.w = q.nome == "Anel" and 2.7 - 2.1 * f or q.nome == "Veu" and 1.7 - 1.35 * f or 1.5 - 0.5 * q.i
	end
	for _, q in ipairs(nuvens) do q.w = string.find(q.p.Name, "Teto1") and 0.045 or 0.11 end
	local nomes = { "destroco_chapa", "destroco_tabua", "destroco_telha" }
	for i = 1, T.DESTROCOS[3] + 1 do
		local chave = i == 4 and "vaca" or nomes[1 + i % 3]
		local m = ef:FindFirstChild(chave)
		if m then
			m = m:Clone()
			m.Parent = nil
			local h = noise(i * 7.3, 1, 1) * 0.5 + 0.5
			table.insert(destrocos, { m = m, ordem = i, raio = 58 + 150 * h, alto = 10 + 190 * (noise(2, i * 5.1, 3) * 0.5 + 0.5), w = 1.1 + 1.9 * (1 - h), fase = i * 2.4, tomba = V3(1 + i % 3, 1 + i % 2, 0.6) })
		end
	end
	chaoP = Instance.new("Part")
	chaoP.Name = "PeDoTornado"
	chaoP.Anchored, chaoP.CanCollide, chaoP.CanQuery, chaoP.CanTouch, chaoP.Transparency = true, false, false, false, 1
	chaoP.Size = V3(110, 2, 110)
	chaoP.Parent = pasta
	poeira = Instance.new("ParticleEmitter")
	poeira.Texture = S.imagem("p_fumaca")
	pcall(function()
		poeira.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		poeira.FlipbookMode = Enum.ParticleFlipbookMode.Random
		poeira.FlipbookStartRandom = true
	end)
	poeira.Lifetime = NumberRange.new(1.8, 3.4)
	poeira.Speed = NumberRange.new(16, 34)
	poeira.SpreadAngle = Vector2.new(65, 65)
	poeira.Rotation = NumberRange.new(0, 360)
	poeira.RotSpeed = NumberRange.new(-70, -20)
	poeira.Size = NumberSequence.new(26, 74)
	poeira.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) })
	poeira.Color = ColorSequence.new(Color3.fromRGB(96, 84, 72))
	poeira.LightInfluence = 1
	poeira.Drag = 0.6
	poeira.Enabled = false
	poeira.Parent = chaoP
	luzRaio = Instance.new("PointLight")
	luzRaio.Range, luzRaio.Brightness, luzRaio.Color = 60, 0, Color3.fromRGB(190, 210, 255)
	luzRaio.Parent = chaoP
	pasta.Parent = workspace
	return true
end

--- A espinha do funil: para onde o centro se desloca na altura h (0..700).
local function espinha(h)
	local f = h / ALTURA
	local k = f * (1.25 - f) * 1.6
	return V3((sin(t * 0.42 + h * 0.0075) * 34 + noise(t * 0.21, h * 0.004, 2) * 30) * k, 0, (cos(t * 0.35 + h * 0.0085) * 30 + noise(h * 0.004, t * 0.19, 7) * 30) * k)
end
T.espinha = espinha
--- Quanto do balanço (inclinação e pulso) o anel usa na altura f (0 chão, 1 nuvem).
function T.inclina(f) return math.clamp(1 - f, 0, 1) ^ 1.6 end

local function mostrar(q)
	if qual == q then return end
	qual = q
	for _, a in ipairs(aneis) do a.fora = q == 1 and a.nome == "Veu" and a.i % 2 == 1 or q == 1 and a.nome == "Saia" and a.i == 2 end
	for _, a in ipairs(nuvens) do a.fora = q == 1 and string.find(a.p.Name, "Teto2") ~= nil end
	for _, l in ipairs({ aneis, nuvens }) do
		for _, a in ipairs(l) do a.p.Transparency = a.fora and 1 or 0 end
	end
end

local partes, quadros = {}, {}
T.tom = Color3.new(0.84, 0.83, 0.84) -- ClimaVisual escurece quando anoitece
local corAntes, tomAntes
local BRANCO = Color3.new(1, 1, 1)
--- O clarão do relâmpago acende o funil por dentro e apaga em meio segundo.
local function clarear(dt)
	T.clarao = math.max(0, T.clarao - (T.clarao * 5 + 0.1) * dt)
	local c = N.config.clarao and math.floor(T.clarao * 12 + 0.5) / 12 or 0
	if c == corAntes and T.tom == tomAntes then return end
	corAntes, tomAntes = c, T.tom
	local cor = T.tom:Lerp(BRANCO, math.min(1, c))
	for _, l in ipairs({ aneis, nuvens }) do
		for _, a in ipairs(l) do
			if a.sa then a.sa.Color = cor end
		end
	end
	luzRaio.Brightness = c * 6
end

-- vento em quem está a pé ----------------------------------------------------------------------------------------------------
local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
filtro.RespectCanCollide = true
T.abrigado, T.proxTeto = false, 0
local function puxar(dt)
	local v = N.T.vento
	if v < 0.015 or N.dentro() or not N.livre() or N.meu("Guardado", false) then return end
	local ch, h, hum = N.corpo()
	if not h or not hum or h.Anchored or hum.Health <= 0 then return end
	filtro.FilterDescendantsInstances = { ch, pasta }
	local agora = os.clock()
	if agora >= T.proxTeto then
		T.proxTeto = agora + 0.4
		T.abrigado = workspace:Raycast(h.Position, V3(0, 60, 0), filtro) ~= nil
	end
	local d = V3(N.T.x - h.Position.X, 0, N.T.z - h.Position.Z)
	if d.Magnitude < 3 then return end
	d = d.Unit
	local passo = d * math.min(9, 13 * v) * (T.abrigado and 0.25 or 1) * dt
	if not workspace:Raycast(h.Position, d * 2.4, filtro) then h.CFrame = h.CFrame + passo end
end

--- Uma vez por quadro, depois da câmera.
function T.passo(dt)
	if not pasta and not preparar() then return end
	t = t + dt
	puxar(dt)
	local o = N.T
	local some = not o.ativa and N.fase() ~= "rodoviaria"
	if some ~= T.some then
		T.some = some
		pasta.Parent = not some and workspace or nil
	end
	if some then return end
	local cam = workspace.CurrentCamera.CFrame.Position
	local q = N.qualidade()
	mostrar(q)
	local dx, dz = o.x - cam.X, o.z - cam.Z
	local real = math.sqrt(dx * dx + dz * dz)
	local k = math.min(1, T.DESENHO[q] / math.max(1, real))
	T.k = k
	local base = V3(cam.X + dx * k, cam.Y - cam.Y * k, cam.Z + dz * k)
	if not escala or math.abs(escala - k) > 0.012 * k or k == 1 and escala ~= 1 then
		escala = k
		for _, l in ipairs({ aneis, nuvens }) do
			for _, a in ipairs(l) do a.p.Size = a.tam * k end
		end
	end
	local n = 0
	for _, a in ipairs(aneis) do
		if not a.fora then
			local h = a.pos.Y
			local c = espinha(h)
			local cima = espinha(h + 60) - espinha(h - 60) + V3(0, 120, 0)
			local pulsa = 1 + 0.03 * T.inclina(h / ALTURA) * sin(t * 1.3 + h * 0.02) -- em cima quase não sobe e desce: abriria vão com o anel vizinho
			n = n + 1
			partes[n] = a.p
			-- sentido horário visto de cima (hemisfério sul)
			local giro = CFrame.Angles(0, -(t * a.w + a.fase), 0)
			local ereto = CFrame.new(base + V3(c.X, h * pulsa, c.Z) * k)
			local eixo = V3(0, 1, 0):Cross(cima.Unit)
			-- embaixo o anel acompanha a espinha; em cima, largo, inclinar um pouco já abriria um vão com o vizinho: chega deitado na nuvem
			if eixo.Magnitude > 1e-3 then ereto = ereto * CFrame.fromAxisAngle(eixo.Unit, math.asin(math.min(1, eixo.Magnitude)) * T.inclina(h / ALTURA)) end
			quadros[n] = ereto * giro
		end
	end
	local topo = espinha(ALTURA)
	for _, a in ipairs(nuvens) do
		if not a.fora then
			n = n + 1
			partes[n] = a.p
			quadros[n] = CFrame.new(base + V3(topo.X, a.pos.Y, topo.Z) * k) * CFrame.Angles(0, -(t * a.w), 0) * CFrame.new(a.pos.X * k, 0, a.pos.Z * k)
		end
	end
	-- destroços só quando ele está no tamanho real
	local mostraDestrocos = k == 1 and real < 900
	for _, d in ipairs(destrocos) do
		local sim = mostraDestrocos and d.ordem <= T.DESTROCOS[q]
		if sim ~= (d.m.Parent ~= nil) then d.m.Parent = sim and pasta or nil end
		if sim then
			local f = t * d.w + d.fase
			local alto = d.alto + sin(t * 0.7 + d.fase) * 14
			local c = espinha(alto)
			local r = d.raio + sin(t * 0.9 + d.fase * 2) * 12
			d.m:PivotTo(CFrame.new(o.x + c.X + cos(f) * r, alto, o.z + c.Z + sin(f) * r) * CFrame.Angles(t * d.tomba.X + d.fase, t * d.tomba.Y, t * d.tomba.Z))
		end
	end
	for i = n + 1, #partes do partes[i], quadros[i] = nil, nil end
	if n > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
	chaoP.CFrame = CFrame.new(o.x, 4, o.z)
	local perto = real < 760
	poeira.Enabled = perto
	if perto then poeira.Rate = q == 1 and 5 or q == 2 and 10 or 16 end
	clarear(dt)
end

--- Relâmpago dentro da nuvem: o funil acende por dentro.
function T.relampago(forca) T.clarao = math.max(T.clarao, forca or 1) end

--- A vaca atravessa a pista voando na frente da câmera. lado = de onde vem (-1 esquerda, 1 direita)
function T.vaca(lado)
	local ef = RS:FindFirstChild("Efeitos")
	local molde = ef and ef:FindFirstChild("vaca")
	local bus = N.onibus()
	if not molde or not bus then return end
	local m = molde:Clone()
	m.Name = "VacaVoadora"
	m.Parent = workspace
	local cf = bus.chassi.CFrame
	local v = bus.chassi.Anchored and 0 or bus.chassi.AssemblyLinearVelocity.Magnitude
	local inicio = os.clock()
	local DUR = 6.5
	task.spawn(function()
		while m.Parent do
			local f = (os.clock() - inicio) / DUR
			if f >= 1 then break end
			local x = (lado or 1) * (170 - 340 * f)
			local z = -(130 + v * DUR * f * 0.9)
			local y = 26 + 16 * sin(f * math.pi) + 3 * sin(f * 22)
			m:PivotTo(cf * CFrame.new(x, y, z) * CFrame.Angles(sin(f * 9) * 0.5, f * 7 * (lado or 1), cos(f * 7) * 0.6))
			task.wait()
		end
		m:Destroy()
	end)
end

--- Peças para testes.
T._estado = function() return { aneis = aneis, nuvens = nuvens, destrocos = destrocos, escala = escala, pasta = pasta } end

return T
