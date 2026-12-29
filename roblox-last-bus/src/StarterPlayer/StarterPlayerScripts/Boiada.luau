-- Boiada: os bois que esperam no acostamento e atravessam a estrada (Story: LASTBUS-ROCA). O servidor manda só o estado de cada boiada num
-- atributo (Boi_<lugar>); onde cada boi está sai da mesma conta de Shared/BoiadaRegra. Aqui eles ganham corpo, passo, poeira e mugido.
local B = { VER = 640 }
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Regra = require(Shared:WaitForChild("BoiadaRegra"))
local Rota = require(Shared:WaitForChild("Rota"))
local N = require(script.Parent:WaitForChild("Nucleo"))
local S = require(script.Parent:WaitForChild("Estilo"))
local Som = require(script.Parent:WaitForChild("Som"))
local V3, sin, cos, abs, rgb = Vector3.new, math.sin, math.cos, math.abs, Color3.fromRGB

local TONS = { rgb(238, 232, 220), rgb(214, 204, 190), rgb(158, 98, 62), rgb(112, 74, 52), rgb(88, 78, 74), rgb(196, 160, 120) }
local manadas = {} -- [lugar] = { texto, h, x, z, r, bois, pasta, po }
local partes, quadros = {}, {}

local function montar(nome, texto)
	local q = Rota.pontosCom("boiada" .. nome .. ".")[1]
	local h = Regra.le(texto)
	if not q or not h then return nil end
	local braco = string.match(nome, "%a$") or "A"
	local s = Rota.projeta(q[2], q[4], braco)
	return { texto = texto, h = h, x = q[2], z = q[4], r = math.rad((select(3, Rota.ponto(s, braco)))) }
end

--- Lê os atributos: boiada nova, que começou a andar, que levou susto ou que já não existe.
local function ler()
	local vistas = {}
	for k, texto in pairs(N.estado:GetAttributes()) do
		local nome = string.match(k, "^Boi_(.+)$")
		if nome then
			vistas[nome] = true
			local m = manadas[nome]
			if not m then manadas[nome] = montar(nome, texto) elseif m.texto ~= texto then m.texto, m.h = texto, Regra.le(texto) or m.h end
		end
	end
	for nome, m in pairs(manadas) do
		if not vistas[nome] then
			if m.pasta then m.pasta:Destroy() end
			manadas[nome] = nil
		end
	end
end

--- Onde o boi i está. -> Vector3 no chão, quanto anda (negativo = voltando), jeito
function B.onde(m, i, t)
	local o, d, anda, j = Regra.boi(m.h, i, t)
	local c, s = cos(m.r), sin(m.r)
	return V3(m.x + c * d - s * o, 0, m.z + s * d + c * o), anda, j
end

--- Distância do boi mais próximo no caminho do ônibus, entre `de` e `ate` studs. sinal: -1 na frente, 1 atrás. -> número ou nil
function B.frente(cf, sinal, de, ate)
	local perto
	local t = N.agora()
	for _, m in pairs(manadas) do
		if abs(m.x - cf.Position.X) < ate + 60 and abs(m.z - cf.Position.Z) < ate + 60 then
			for i = 1, Regra.quantos(m.h.n) do
				local p = B.onde(m, i, t)
				local l = cf:PointToObjectSpace(V3(p.X, cf.Position.Y, p.Z))
				local z = l.Z * sinal
				if abs(l.X) < 9.5 and z > de and z < ate and z < (perto or 1e9) then perto = z end
			end
		end
	end
	return perto
end

local function nascer(m, molde)
	m.pasta = Instance.new("Folder")
	m.pasta.Name = "Boiada"
	m.bois = {}
	for i = 1, Regra.quantos(m.h.n) do
		local c = molde:Clone()
		c.Name = "Boi" .. i
		local j = Regra.jeito(m.h.n, i)
		local piv, l = c:GetPivot(), {}
		local tom = TONS[1 + math.floor(j.cor * #TONS) % #TONS]
		local quadris = {} -- a perna gira pelo quadril: é a malha do pelo que diz onde ele fica, e o casco acompanha
		for _, p in ipairs(c:GetChildren()) do
			local perna = p:IsA("BasePart") and string.match(p.Name, "^Perna(%d)__parede")
			if perna then
				local cf = piv:ToObjectSpace(p.CFrame)
				quadris[tonumber(perna)] = CFrame.new(cf.Position.X, cf.Position.Y + p.Size.Y / 2 - 0.7, cf.Position.Z)
			end
		end
		for _, p in ipairs(c:GetChildren()) do
			if p:IsA("BasePart") then
				if string.find(p.Name, "__parede") then p.Color = tom end -- casco, focinho e chifre guardam a cor deles
				local cf = piv:ToObjectSpace(p.CFrame)
				local perna = tonumber(string.match(p.Name, "^Perna(%d)"))
				local q = { p = p, cf = cf }
				local quadril = perna and quadris[perna]
				if quadril then
					q.quadril, q.resto, q.fase = quadril, quadril:ToObjectSpace(cf), (perna == 1 or perna == 4) and 0 or math.pi
				end
				table.insert(l, q)
			end
		end
		c.Parent = m.pasta
		m.bois[i] = { partes = l, fase = i * 1.7, giro = nil, jeito = j }
	end
	local po = Instance.new("Part")
	po.Name = "Poeira"
	po.Anchored, po.CanCollide, po.CanQuery, po.CanTouch, po.Transparency, po.Size = true, false, false, false, 1, V3(30, 1, 16)
	local e = Instance.new("ParticleEmitter")
	e.Name = "E"
	e.Texture = S.imagem("p_fumaca")
	pcall(function()
		e.FlipbookLayout, e.FlipbookMode, e.FlipbookStartRandom = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random, true
	end)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1.2, 2.4), NumberRange.new(1, 4), Vector2.new(50, 50)
	e.Rotation, e.RotSpeed, e.Size = NumberRange.new(0, 360), NumberRange.new(-20, 20), NumberSequence.new(3, 9)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.72), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.LightInfluence, e.Enabled = ColorSequence.new(rgb(164, 118, 82)), 1, false
	e.Parent = po
	po.Parent = m.pasta
	m.po = po
	m.pasta.Parent = workspace
end

local function volta(a) return (a + math.pi) % (2 * math.pi) - math.pi end

local function desenhar(m, dt, t, n)
	local correndo, sx, sz, k = 0, 0, 0, 0
	for i, b in ipairs(m.bois) do
		local p, anda, j = B.onde(m, i, t)
		local lado = anda < 0 and m.h.l or -m.h.l -- para onde ele olha, de través na estrada
		local dx, dz = -sin(m.r) * lado, cos(m.r) * lado
		local quer = math.atan2(-dx, -dz)
		if anda == 0 then quer = quer + (j.cor - 0.5) * 1.8 + 0.25 * sin(t * 0.21 + i * 2.1) end
		b.giro = b.giro or quer
		b.giro = b.giro + math.clamp(volta(quer - b.giro), -5 * dt, 5 * dt)
		local v = abs(anda)
		local corre = v > 10
		b.fase = b.fase + v * dt * (corre and 0.85 or 1.3)
		local amp = v == 0 and 0 or corre and 0.72 or 0.4
		local pulo = v == 0 and 0 or abs(sin(b.fase)) * (corre and 0.5 or 0.1)
		local corpo = CFrame.new(p.X, pulo, p.Z) * CFrame.Angles(0, b.giro, 0) * CFrame.Angles(corre and 0.07 * sin(b.fase) or 0.008 * sin(t * 0.8 + i), 0, 0)
		for _, q in ipairs(b.partes) do
			n = n + 1
			partes[n] = q.p
			quadros[n] = q.quadril and corpo * q.quadril * CFrame.Angles(amp * sin(b.fase + q.fase), 0, 0) * q.resto or corpo * q.cf
		end
		if v > 0 then
			correndo, sx, sz, k = math.max(correndo, v), sx + p.X, sz + p.Z, k + 1
		end
	end
	local e = m.po.E
	e.Enabled = k > 0 and N.qualidade() > 1
	if k > 0 then
		m.po.CFrame = CFrame.new(sx / k, 0.8, sz / k) * CFrame.Angles(0, -m.r, 0)
		e.Rate = correndo > 10 and 26 or 9
	end
	if k > 0 and os.clock() > (m.muge or 0) then
		m.muge = os.clock() + 1.6 + 2.6 * Regra.sorte(m.h.n, math.floor(t), 9)
		Som.tocar("vaca", { pos = V3(sx / k, 4, sz / k), vel = 0.78 + 0.3 * Regra.sorte(m.h.n, math.floor(t), 10), vol = 0.8, leve = true })
	end
	return n
end

local lento = 1
--- Uma vez por quadro.
function B.passo(dt)
	lento = lento + dt
	if lento > 0.2 then
		lento = 0
		ler()
	end
	if next(manadas) == nil then return end
	local ef = RS:FindFirstChild("Efeitos")
	local molde = ef and ef:FindFirstChild("boi_solto")
	local cam, t, n = workspace.CurrentCamera.CFrame.Position, N.agora(), 0
	for _, m in pairs(manadas) do
		local ver = molde ~= nil and (V3(m.x, cam.Y, m.z) - cam).Magnitude < B.VER
		if ver and not m.pasta then nascer(m, molde) end
		if m.pasta then
			if ver ~= (m.pasta.Parent ~= nil) then m.pasta.Parent = ver and workspace or nil end
			if ver then n = desenhar(m, dt, t, n) end
		end
	end
	for i = n + 1, #partes do partes[i], quadros[i] = nil, nil end
	if n > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
end

--- Partida nova: outras boiadas.
function B.zerar()
	for _, m in pairs(manadas) do
		if m.pasta then m.pasta:Destroy() end
	end
	manadas, lento = {}, 1
end
B._manadas = function() return manadas end

return B
