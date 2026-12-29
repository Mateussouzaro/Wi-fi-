-- Palco: o servidor inteiro do LAST BUS rodando com tempo de mentira (Story: LASTBUS-BASE). dofile depois de tests/comum.lua.
--   PALCO.subir({ semente, tudo }) -> H           liga o servidor (Boot) no simulador
--   JOGADOR(id, nome) -> Player                   entra no servidor, já com corpo
--   ANDAR(s)                                      passa s segundos (física do ônibus a 60 Hz, laços do servidor, task.*)
--   PEDE(plr, nome, a, b)                         pedido do cliente
--   IR(plr, Vector3)                              põe quem está a pé no lugar    PE(plr) posição dos pés
--   CAMINHA(plr, Vector3)                         vai andando de verdade (gasta tempo)
--   ACHA(tipo[, plr]) -> último evento desse tipo USAR(plr, trechoDoTexto) usa o ponto mais perto com esse texto
--   DIRIGE(plr, sAlvo, opts)                      piloto automático no aparelho do motorista
PALCO = {}
AGORA = 100
MOCK_TIME = 5000
os.clock = function() return AGORA end

--- troca um método só neste objeto (o simulador não deixa scripts inventarem membros)
function METODO(o, nome, fn) rawget(o, "_p")[nome] = fn end

-- tarefas ---------------------------------------------------------------------------------------------------------------
local fila = {}
local function roda(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(ERRORS, "tarefa: " .. tostring(err))
		print("ERRO em tarefa", debug.traceback(co, tostring(err)))
	elseif coroutine.status(co) ~= "dead" then
		table.insert(fila, { AGORA + (err or 0), co })
	end
end
task.spawn = function(f, ...)
	local co = type(f) == "thread" and f or coroutine.create(f)
	roda(co, ...)
	return co
end
task.defer = task.spawn
task.delay = function(t, f, ...)
	local a = { ... }
	local co = coroutine.create(function() return f(table.unpack(a)) end)
	table.insert(fila, { AGORA + (t or 0), co })
	return co
end
task.wait = function(t)
	if coroutine.isyieldable() then coroutine.yield(math.max(t or 0, 1 / 60)) return t or 1 / 60 end
	return t or 0 -- fora de uma tarefa (corpo do teste): não espera
end
task.cancel = function(co) for i, q in ipairs(fila) do if q[2] == co then table.remove(fila, i) return end end end
wait = task.wait
local function tarefas()
	local prontas = {}
	for i = #fila, 1, -1 do
		if fila[i][1] <= AGORA + 1e-9 then table.insert(prontas, 1, table.remove(fila, i)) end
	end
	for _, q in ipairs(prontas) do roda(q[2]) end
end

-- mundo -----------------------------------------------------------------------------------------------------------------
TETOS = {} -- { x0, x1, z0, z1 } onde há teto (raio para cima acha)
OBSTACULOS = {} -- { x, z, raio } o ônibus bate
METODO(workspace, "Raycast", function(_, o, d)
	if d.Y < 0 and o.Y > 0 and o.Y + d.Y <= 0 then return { Position = Vector3.new(o.X, 0, o.Z), Distance = o.Y, Normal = Vector3.new(0, 1, 0) } end
	if d.Y > 0 then
		for _, t in ipairs(TETOS) do if o.X > t[1] and o.X < t[2] and o.Z > t[3] and o.Z < t[4] then return { Position = Vector3.new(o.X, 16, o.Z), Distance = 16 - o.Y } end end
	end
	return nil
end)
workspace.Gravity = 196.2

local function kit()
	local pasta = Instance.new("Folder")
	pasta.Name = "Kit"
	for chave, partes in pairs(dofile("tests/_lua/kit_malhas.lua")) do
		local m = Instance.new("Model")
		m.Name = chave
		for _, q in ipairs(partes) do
			local p = Instance.new("MeshPart")
			p.Name = q.nome
			p.Size = Vector3.new(table.unpack(q.tam))
			p.CFrame = CFrame.new(table.unpack(q.pos))
			p.Anchored, p.CanCollide = true, false
			p.Parent = m
		end
		m.Parent = pasta
	end
	pasta.Parent = game:GetService("ServerStorage")
end

-- pessoas ---------------------------------------------------------------------------------------------------------------
local Inst = getmetatable(workspace).__index
EVENTOS = {}
local function corpo(plr)
	local ch = Instance.new("Model")
	ch.Name = plr.Name
	for nome, y in pairs({ HumanoidRootPart = 3, UpperTorso = 3.4, LowerTorso = 2.4, Head = 4.6 }) do
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = nome == "HumanoidRootPart" and Vector3.new(2, 2, 1) or Vector3.new(1.6, 1, 1)
		p.CFrame = CFrame.new(0, y, 0)
		p.Parent = ch
	end
	local h = Instance.new("Humanoid")
	h.Name = "Humanoid"
	h.HipHeight, h.MoveDirection, h.WalkSpeed, h.Health = 2, Vector3.new(), 16, 100
	h.FloorMaterial = Enum.Material.Asphalt
	METODO(h, "SetStateEnabled", function() end)
	h.Parent = ch
	ch.PrimaryPart = ch:FindFirstChild("HumanoidRootPart")
	return ch
end
function JOGADOR(id, nome)
	local P = game:GetService("Players")
	local novo = Instance.new("Player")
	novo.Name, novo.UserId, novo.DisplayName = nome or ("Jogador" .. id), id, nome or ("Jogador" .. id)
	METODO(novo, "LoadCharacter", function(p)
		if p.Character then
			FIRE(p.CharacterRemoving, p.Character)
			p.Character.Parent = nil
		end
		p.Character = corpo(p)
		p.Character.Parent = workspace
	end)
	table.insert(JOGADORES, novo)
	novo.Parent = P
	FIRE(P.PlayerAdded, novo)
	ANDAR(0.3)
	return novo
end
JOGADORES = {}
function DESCONECTA(plr)
	for i, q in ipairs(JOGADORES) do if q == plr then table.remove(JOGADORES, i) end end
	FIRE(game:GetService("Players").PlayerRemoving, plr)
	if plr.Character then plr.Character.Parent = nil end
	plr.Parent = nil
end

function PALCO.subir(opts)
	opts = opts or {}
	kit()
	local P = game:GetService("Players")
	METODO(P, "GetPlayers", function() return { table.unpack(JOGADORES) } end)
	METODO(P, "GetPlayerByUserId", function(_, id) for _, q in ipairs(JOGADORES) do if q.UserId == id then return q end end end)
	local Boot = require(MODS.Boot)
	H = Boot.iniciar({ teste = true, semente = opts.semente or 7, montaTudo = opts.tudo })
	Partida, Onibus, J = require(MODS.Partida), require(MODS.Onibus), require(MODS.Jogadores)
	Lugares, Interacoes, Tempestade, Resgate, Perigos, Bordo, Mapa, Salvamento = require(MODS.Lugares), require(MODS.Interacoes), require(MODS.Tempestade), require(MODS.Resgate), require(MODS.Perigos), require(MODS.Bordo), require(MODS.Mapa), require(MODS.Salvamento)
	Config, Rota, Controle, OnibusDados = require(SHARED.Config), require(SHARED.Rota), require(SHARED.OnibusControle), require(SHARED.OnibusDados)
	ESTADO = RS:FindFirstChild("Estado")
	local ev = H.remotos.Evento
	METODO(ev, "FireClient", function(_, plr, e) table.insert(EVENTOS, { t = AGORA, plr = plr, e = e }) end)
	METODO(ev, "FireAllClients", function(_, e) table.insert(EVENTOS, { t = AGORA, e = e }) end)
	if opts.semPerigos then Perigos.lista = Perigos.lista; Perigos.passo = function() end end
	return H
end
function EST(nome) return ESTADO:GetAttribute(nome) end
function BUS(nome) return Onibus.modelo:GetAttribute(nome) end
function DE(plr) return J.de(plr) end

function ACHA(tipo, plr)
	for i = #EVENTOS, 1, -1 do
		local q = EVENTOS[i]
		if q.e.t == tipo and (plr == nil or q.plr == nil or q.plr == plr) then return q.e, q.t end
	end
	return nil
end
function QUANTOS(tipo)
	local n = 0
	for _, q in ipairs(EVENTOS) do if q.e.t == tipo then n = n + 1 end end
	return n
end

--- workspace:GetPartBoundsInBox só com o que tem colisão dentro do mapa: guarda as peças por trecho e refaz a lista quando ele muda.
local porTrecho = setmetatable({}, { __mode = "k" })
METODO(workspace, "GetPartBoundsInBox", function(_, cf, t)
	local r = {}
	local mapa = workspace:FindFirstChild("Mapa")
	if not mapa then return r end
	local ex, ez = cf.RightVector, cf.LookVector
	local R = math.sqrt(t.X * t.X + t.Z * t.Z) / 2
	local cx, cy, cz = cf.Position.X, cf.Position.Y, cf.Position.Z
	for _, f in ipairs(mapa:GetChildren()) do
		local n = tonumber(string.match(f.Name, "^Trecho(-?%d+)$"))
		if not n or n * 100 + 160 > cx - R and n * 100 - 60 < cx + R then
			local q = porTrecho[f]
			if not q or AGORA - q.t > 2 or not n then
				q = { t = AGORA, l = {} }
				for _, d in ipairs(f:GetDescendants()) do if d:IsA("BasePart") then table.insert(q.l, d) end end
				porTrecho[f] = q
			end
			for _, d in ipairs(q.l) do
				if d.CanCollide and d.Parent then
					local p, s = d.CFrame.Position, d.Size
					local m = math.sqrt(s.X * s.X + s.Y * s.Y + s.Z * s.Z) / 2
					local dx, dz = p.X - cx, p.Z - cz
					if math.abs(dx * ex.X + dz * ex.Z) < t.X / 2 + m and math.abs(dx * ez.X + dz * ez.Z) < t.Z / 2 + m and math.abs(p.Y - cy) < t.Y / 2 + m then table.insert(r, d) end
				end
			end
		end
	end
	return r
end)

-- física do ônibus ------------------------------------------------------------------------------------------------------
MASSA = nil
PILOTO = nil -- function(dt) -> entradas do motorista
ULTIMO = nil -- retorno do último passo do controle
local function massa(c)
	MASSA = MASSA or c.Size.X * c.Size.Y * c.Size.Z * Config.ONIBUS.DENSIDADE
	return MASSA
end
function FISICA(dt)
	local c = Onibus.chassi
	if not c then return end
	rawget(c, "_p").AssemblyMass = massa(c)
	if c.Anchored then return end
	if Onibus.motorista and PILOTO and not (QUADRO_CLIENTE and Onibus.motorista == EU) then
		ULTIMO = Controle.passo(Onibus.modelo, dt, PILOTO(dt), function(o, d) return workspace:Raycast(o, d) end, workspace:GetServerTimeNow())
	end
	local F, m = c.Forca.Force, massa(c)
	local v = c.AssemblyLinearVelocity + Vector3.new(F.X / m, F.Y / m - 196.2, F.Z / m) * dt
	local pos = c.CFrame.Position + v * dt
	if pos.Y < 5.1 then
		pos = Vector3.new(pos.X, 5.1, pos.Z)
		v = Vector3.new(v.X, 0, v.Z)
	end
	for _, o in ipairs(OBSTACULOS) do
		local d = math.sqrt((pos.X - o[1]) ^ 2 + (pos.Z - o[2]) ^ 2)
		if d < o[3] then
			v = Vector3.new(0, v.Y, 0)
			pos = c.CFrame.Position
		end
	end
	local rot = c.CFrame - c.CFrame.Position
	rot = rot:Lerp(c.Alinhar.CFrame, math.min(1, dt * Config.ONIBUS.RESPOSTA))
	c.CFrame = CFrame.new(pos) * rot
	c.AssemblyLinearVelocity = v
end

--- passa o tempo
function ANDAR(s, dt)
	dt = dt or 1 / 60
	for _ = 1, math.max(1, math.floor(s / dt + 0.5)) do
		AGORA = AGORA + dt
		MOCK_TIME = MOCK_TIME + dt
		tarefas()
		if Onibus then FISICA(dt) end
		if H and H.quadro then H.quadro(dt) end
		if QUADRO_CLIENTE and EU then QUADRO_CLIENTE(dt) end
	end
end
--- espera até a condição (ou o limite). -> aconteceu?
function ATE(limite, cond, dt)
	local fim = AGORA + limite
	while AGORA < fim do
		if cond() then return true end
		ANDAR(dt or 0.1)
	end
	return cond() and true or false
end

function PEDE(plr, nome, a, b) FIRE(H.remotos.Acao.OnServerEvent, plr, nome, a, b) end
function HRP(plr) return plr.Character:FindFirstChild("HumanoidRootPart") end
function IR(plr, p) HRP(plr).CFrame = CFrame.new(p.X, (p.Y or 0) + 3, p.Z) end
function PE(plr) return HRP(plr).Position - Vector3.new(0, 3, 0) end
function CAMINHA(plr, p, limite)
	local hum = plr.Character:FindFirstChildOfClass("Humanoid")
	return ATE(limite or 60, function()
		local a = HRP(plr).Position
		local d = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
		if d.Magnitude < 0.6 then hum.MoveDirection = Vector3.new() return true end
		local passo = math.min(d.Magnitude, hum.WalkSpeed / 20)
		hum.MoveDirection = d.Unit
		HRP(plr).CFrame = CFrame.new(a + d.Unit * passo)
		return false
	end, 1 / 20)
end

--- ponto ativo mais perto da pessoa cujo texto contém `texto`
function PONTO(plr, texto)
	local CS = game:GetService("CollectionService")
	local eu = J.posicao(plr)
	local melhor, d = nil, 1e9
	for _, o in ipairs(CS:GetTagged("Interagir")) do
		if o:GetAttribute("Ativo") and string.find(o:GetAttribute("Texto") or "", texto, 1, true) then
			local p = MUNDO(o)
			local k = (p - eu).Magnitude
			if k < d then melhor, d = o, k end
		end
	end
	return melhor, d
end
function MUNDO(o) if o:IsA("Attachment") then return o.WorldPosition end return o.Position end
--- vai até o ponto (se estiver a pé) e usa até o fim. -> usou?
function USAR(plr, texto, semIr)
	local o = PONTO(plr, texto)
	if not o then return false, "sem ponto " .. texto end
	local id = o:GetAttribute("Id")
	local j = J.de(plr)
	if not semIr and not j.bp then
		local p = MUNDO(o)
		IR(plr, Vector3.new(p.X, 0, p.Z))
		ANDAR(0.25)
	elseif not semIr and j.bp and not j.assento then
		local l = Onibus.paraLocal(MUNDO(o))
		local x, z = OnibusDados.maisPerto(l.X, l.Z)
		ANDA_DENTRO(plr, x, z)
	end
	local def = Interacoes.def(id)
	local antes = plr:GetAttribute("Fazendo")
	PEDE(plr, "usar", id)
	if not Interacoes.usandoAgora(plr) then return def ~= nil, "na hora" end
	return ATE(def.passo and def.tempo + 1 or 30, function() return Interacoes.usandoAgora(plr) == nil end, 0.1)
end
--- anda por dentro do ônibus até (x, z) local, pelo mesmo caminho do cliente
function ANDA_DENTRO(plr, x, z)
	local j = J.de(plr)
	local function vai(tx, tz)
		return ATE(12, function()
			if not j.bp then return true end
			local dx, dz = tx - j.bp.x, tz - j.bp.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 0.25 then return true end
			local p = math.min(d, 9 / 12)
			local nx, nz = OnibusDados.anda(j.bp.x, j.bp.z, dx / d * p, dz / d * p)
			FIRE(H.remotos.Passo.OnServerEvent, plr, nx, nz, 0)
			return false
		end, 1 / 12)
	end
	local C = OnibusDados.CATRACA_Z
	if (j.bp.z < C) ~= (z < C) then -- passa pela catraca
		vai(0.3, j.bp.z < C and -15.5 or -11.4)
		vai(0.3, j.bp.z < C and -11.4 or -15.5)
	end
	if z > -11 and z < 18 and math.abs(j.bp.z - z) > 2 then
		vai(1, math.max(-11.4, j.bp.z))
		vai(1, math.min(17.6, z))
	end
	return vai(x, z)
end
--- embarca pela porta aberta
function EMBARCAR(plr, porta)
	porta = porta or "T"
	local d = OnibusDados.PORTAS[porta]
	local p = Onibus.paraMundo(8.2, 3, (d.z0 + d.z1) / 2)
	HRP(plr).CFrame = CFrame.new(p.X, 3, p.Z)
	PEDE(plr, "embarca", porta)
	return J.de(plr).bp ~= nil
end
function DESCER(plr, porta)
	porta = porta or "T"
	local d = OnibusDados.PORTAS[porta]
	if J.de(plr).assento then PEDE(plr, "levanta") end
	ANDA_DENTRO(plr, 5.0, (d.z0 + d.z1) / 2)
	PEDE(plr, "desce")
	return J.de(plr).bp == nil
end

--- piloto automático: segue a estrada (com desvio lateral planejado) até sAlvo e para ali quando opts.para. opts = { v, lado, desvio, para,
--- limite, vigia }. Dirige como gente cuidadosa: olha a curva que vem e tira o pé antes dela.
function DIRIGE(plr, sAlvo, opts)
	opts = opts or {}
	local vmax = opts.v or 60
	local e = Onibus.e
	local pior = 0
	local function D(s)
		if type(opts.desvio) == "function" then return opts.desvio(s) end
		return opts.desvio or 9
	end
	local function rumoDe(s, lado) -- direção do caminho planejado, em graus
		local _, _, r = Rota.ponto(s, lado)
		return r + math.deg(math.atan((D(s + 6) - D(s - 6)) / 12))
	end
	PILOTO = function()
		local c = Onibus.chassi
		local lado = opts.lado or (e.lado == "B" and "B" or "A")
		local s, d = Rota.projeta(c.Position.X, c.Position.Z, lado)
		local f = c.CFrame.LookVector
		local v = c.AssemblyLinearVelocity:Dot(f)
		local va = math.max(4, math.abs(v))
		if s > 120 and not opts.desvio then pior = math.max(pior, math.abs(d)) end
		local L = va * 0.42
		local quero = math.rad(rumoDe(s + L, lado)) + math.atan(1.3 * (D(s) - d) / (va + 6))
		local erro = math.atan2(math.sin(quero - math.atan2(f.Z, f.X)), math.cos(quero - math.atan2(f.Z, f.X)))
		local lim = math.min(va / Config.ONIBUS.GIRO_RAIO, Config.ONIBUS.GIRO_LATERAL / math.max(8, va))
		-- curva mais fechada dos próximos metros manda na velocidade
		local quer = vmax
		for q = 0, 80, 10 do
			local k = math.abs(math.rad(rumoDe(s + q + 10, lado) - rumoDe(s + q, lado))) / 10
			if k > 0.004 then quer = math.min(quer, math.max(14, math.sqrt(15 / k + 2 * 9 * q))) end
		end
		local falta = sAlvo - s
		if opts.para then quer = math.min(quer, math.sqrt(math.max(0, 2 * 14 * (falta - 1)))) end
		return { acel = v < quer - 1 and 1 or 0, freio = v > quer + 1.5 and math.min(1, (v - quer) / 8) or 0, volante = math.max(-1, math.min(1, 2.6 * erro / lim)) }
	end
	local ok = ATE(opts.limite or 240, function()
		local s = Onibus.e.s
		if opts.vigia and opts.vigia(s) then return true end
		if opts.para then return s >= sAlvo - 8 and math.abs(Onibus.velocidade()) < 1.4 or s >= sAlvo end
		return s >= sAlvo
	end, 1 / 60)
	if opts.para then
		PILOTO = function() return { acel = 0, freio = 1, volante = 0 } end
		ANDAR(1.2)
	end
	return ok, pior
end
--- liga o motor e solta o freio
function PARTE(plr)
	PEDE(plr, "motor", true)
	PEDE(plr, "freio", false)
end
function ESTACIONA(plr, portas)
	PEDE(plr, "freio", true)
	ANDAR(0.3)
	for _, q in ipairs(portas or { "F", "T" }) do if not Onibus.portaAberta(q) then PEDE(plr, "porta", q) end end
end
function FECHA_PORTAS(plr) for _, q in ipairs({ "F", "T" }) do if Onibus.portaAberta(q) then PEDE(plr, "porta", q) end end end

-- colisões do mapa (planta) ---------------------------------------------------------------------------------------------
--- Tudo que é sólido no mapa agora: { p = peça, x, z, y0, y1, hx, hz, rx, rz, r }  (rx, rz = direção do eixo X da peça no chão)
function SOLIDOS(semPortas)
	local r = {}
	for _, f in ipairs(workspace.Mapa:GetChildren()) do
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("BasePart") and d.CanCollide and d.Name ~= "Terra" and not (semPortas and d.Parent:GetAttribute("Aberta") ~= nil) then
				local c, s = d.CFrame, d.Size
				local e, u = c.RightVector, c.UpVector
				if math.abs(u.Y) > 0.98 then
					local n = math.sqrt(e.X * e.X + e.Z * e.Z)
					table.insert(r, { p = d, x = c.Position.X, z = c.Position.Z, y0 = c.Position.Y - s.Y / 2, y1 = c.Position.Y + s.Y / 2, hx = s.X / 2, hz = s.Z / 2, rx = e.X / n, rz = e.Z / n, r = math.sqrt(s.X * s.X + s.Z * s.Z) / 2 })
				end
			end
		end
	end
	return r
end
--- Retângulo (x, z, meia largura no eixo r, meia no outro) cruza a peça? (eixos separadores)
local function cruza(a, x, z, hx, hz, rx, rz)
	local dx, dz = x - a.x, z - a.z
	local eixos = { { a.rx, a.rz }, { -a.rz, a.rx }, { rx, rz }, { -rz, rx } }
	for _, e in ipairs(eixos) do
		local d = math.abs(dx * e[1] + dz * e[2])
		local ra = a.hx * math.abs(a.rx * e[1] + a.rz * e[2]) + a.hz * math.abs(-a.rz * e[1] + a.rx * e[2])
		local rb = hx * math.abs(rx * e[1] + rz * e[2]) + hz * math.abs(-rz * e[1] + rx * e[2])
		if d > ra + rb then return false end
	end
	return true
end
CRUZA = cruza
--- Peças do mapa em que a carroceria está encostando agora.
function BATENDO(solidos)
	local c = Onibus.chassi.CFrame
	local f = c.LookVector
	local r = {}
	local C = OnibusDados.CASCO
	for _, a in ipairs(solidos) do
		if a.y1 > 1.7 and a.y0 < 11.9 and math.abs(a.x - c.Position.X) < a.r + 25 and math.abs(a.z - c.Position.Z) < a.r + 25 then
			if cruza(a, c.Position.X, c.Position.Z, C[3] / 2, C[1] / 2, f.X, f.Z) then table.insert(r, a) end
		end
	end
	return r
end
--- Onde um corpo a pé chega saindo de (sx, sz): enche a planta na janela. -> function(x, z, raio) chega?, function() células livres
function ALCANCE(solidos, x0, x1, z0, z1, sx, sz, passo)
	passo = passo or 0.5
	local W, H = math.floor((x1 - x0) / passo), math.floor((z1 - z0) / passo)
	local cheio = {}
	for _, a in ipairs(solidos) do
		if a.y1 > 2 and a.y0 < 5 and a.x + a.r > x0 and a.x - a.r < x1 and a.z + a.r > z0 and a.z - a.r < z1 then
			local R = a.r + 1.5
			for i = math.max(0, math.floor((a.x - R - x0) / passo)), math.min(W - 1, math.ceil((a.x + R - x0) / passo)) do
				for k = math.max(0, math.floor((a.z - R - z0) / passo)), math.min(H - 1, math.ceil((a.z + R - z0) / passo)) do
					local dx, dz = x0 + (i + 0.5) * passo - a.x, z0 + (k + 0.5) * passo - a.z
					if math.abs(dx * a.rx + dz * a.rz) < a.hx + 0.95 and math.abs(-dx * a.rz + dz * a.rx) < a.hz + 0.95 then cheio[i * H + k] = true end
				end
			end
		end
	end
	local visto, fila, n = {}, {}, 0
	local i0, k0 = math.floor((sx - x0) / passo), math.floor((sz - z0) / passo)
	if cheio[i0 * H + k0] then return function() return false end, function() return 0 end end
	visto[i0 * H + k0] = true
	fila[1] = i0 * H + k0
	local ini, fim = 1, 1
	while ini <= fim do
		local c = fila[ini]
		ini = ini + 1
		n = n + 1
		local i, k = c // H, c % H
		for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			local a, b = i + d[1], k + d[2]
			local q = a * H + b
			if a >= 0 and a < W and b >= 0 and b < H and not visto[q] and not cheio[q] then
				visto[q] = true
				fim = fim + 1
				fila[fim] = q
			end
		end
	end
	return function(x, z, raio)
		local R = math.ceil(raio / passo)
		local i, k = math.floor((x - x0) / passo), math.floor((z - z0) / passo)
		for a = -R, R do for b = -R, R do
			if a * a + b * b <= R * R and i + a >= 0 and i + a < W and k + b >= 0 and k + b < H and visto[(i + a) * H + k + b] then return true end
		end end
		return false
	end, function() return n * passo * passo end
end

--- Desvio lateral para entrar na parada (posto ou mercado) e encostar o ônibus no lugar marcado; volta à pista depois dela.
function DESVIO_PARADA(lado)
	local q = Rota.pontos(lado == "B" and "mercado.Onibus1" or "posto.Onibus1")[1]
	local s0, alvo = Rota.projeta(q[1], q[3], lado)
	local function suave(t) t = math.max(0, math.min(1, t)) return t * t * (3 - 2 * t) end
	return function(s)
		if s < s0 then return 9 + (alvo - 9) * suave((s - (s0 - 118)) / 100) end
		return 9 + (alvo - 9) * (1 - suave((s - s0 - 8) / 100))
	end, s0, alvo
end

--- Planeja o caminho do ônibus de s0 (desvio o0) até s1, passando pelas paradas { { s, desvio } }, sem encostar em nada sólido.
--- Curva limitada como a do ônibus. -> function(s) desvio, ou nil + onde travou. É a prova de que sempre existe passagem.
function PLANEJA(solidos, lado, s0, o0, s1, paradas)
	local DS, OMIN, OMAX, K = 8, -21, 62, 4
	local n = math.floor((s1 - s0) / DS + 0.5)
	local C = OnibusDados.CASCO
	local livre, perto = {}, {}
	local function vizinhos(i) -- só o que o ônibus pode tocar neste passo
		if perto[i] then return perto[i] end
		local x, z = Rota.ponto(s0 + i * DS, lado)
		local t = {}
		for _, a in ipairs(solidos) do
			if a.y1 > 1.7 and a.y0 < 11.9 and a.p.Name ~= "Limite" and math.abs(a.x - x) < a.r + 90 and math.abs(a.z - z) < a.r + 90 then table.insert(t, a) end
		end
		perto[i] = t
		return t
	end
	local function cabe(i, o, k)
		local ch = i * 4096 + (o - OMIN) * 16 + k + K
		if livre[ch] ~= nil then return livre[ch] end
		local s = s0 + i * DS
		local x, z, rumo = Rota.ponto(s, lado)
		local r = math.rad(rumo)
		x, z = x - math.sin(r) * o, z + math.cos(r) * o
		local h = r + math.atan(k / DS)
		local fx, fz = math.cos(h), math.sin(h)
		local ok = true
		for _, a in ipairs(vizinhos(i)) do
			if math.abs(a.x - x) < a.r + 25 and math.abs(a.z - z) < a.r + 25 and CRUZA(a, x, z, C[3] / 2 + 3, C[1] / 2 + 1.8, fx, fz) then ok = false break end
		end
		livre[ch] = ok
		return ok
	end
	local function alvo(i)
		for _, p in ipairs(paradas or {}) do if math.abs(s0 + i * DS - p[1]) <= DS / 2 then return p[2] end end
	end
	local function largo(i) -- até onde se pode sair da pista: só perto das paradas e da saída
		local s = s0 + i * DS
		if s < 130 then return OMAX end
		for _, p in ipairs(paradas or {}) do if math.abs(s - p[1]) < 170 then return OMAX end end
		return 21
	end
	local atual = { [math.floor(o0 + 0.5) * 16 + K] = { 0 } }
	local volta = {}
	for i = 1, n do
		local novo, tem, teto, quer = {}, false, largo(i), alvo(i)
		for ch, q in pairs(atual) do
			local o, k = math.floor(ch / 16), ch % 16 - K
			for k2 = math.max(-K, k - 1), math.min(K, k + 1) do
				local o2 = o + k2
				if o2 >= OMIN and o2 <= teto and (quer == nil or math.abs(o2 - quer) <= 2 and k2 == 0) then
					local custo = q[1] + math.abs(o2 - 9) * 0.04 + math.abs(k2) * 0.3 + math.abs(k2 - k) * 0.6
					local c2 = o2 * 16 + k2 + K
					if (not novo[c2] or custo < novo[c2][1]) and cabe(i, o2, k2) then
						novo[c2] = { custo, ch }
						tem = true
					end
				end
			end
		end
		if not tem then return nil, s0 + i * DS end
		volta[i] = novo
		atual = novo
	end
	local melhor, bc = 1e18, nil
	for ch, q in pairs(atual) do if q[1] < melhor then melhor, bc = q[1], ch end end
	local caminho = {}
	for i = n, 1, -1 do
		caminho[i] = math.floor(bc / 16)
		bc = volta[i][bc][2]
	end
	caminho[0] = o0
	return function(s)
		local t = (s - s0) / DS
		local i = math.max(0, math.min(n, math.floor(t)))
		local a, b = caminho[i], caminho[math.min(n, i + 1)]
		return a + (b - a) * math.max(0, math.min(1, t - i))
	end
end
