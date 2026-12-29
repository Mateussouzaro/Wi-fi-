-- Palco do simulador: o servidor inteiro do LAST BUS rodando com tempo de mentira (Story: LASTBUS-BASE). dofile depois de tests/comum.lua.
-- As funções que os testes usam estão em tests/palco_comum.lua.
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
	METODO(novo, "GetJoinData", function() return BAGAGEM[id] or {} end)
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
	H = Boot.iniciar({ teste = true, semente = opts.semente or 7, montaTudo = opts.tudo, modo = opts.modo, destino = opts.destino, teleporte = opts.teleporte })
	PALCO.globais()
	local ev = H.remotos.Evento
	METODO(ev, "FireClient", function(_, plr, e) table.insert(EVENTOS, { t = AGORA, plr = plr, e = e }) end)
	METODO(ev, "FireAllClients", function(_, e) table.insert(EVENTOS, { t = AGORA, e = e }) end)
	if opts.semPerigos then Perigos.lista = Perigos.lista; Perigos.passo = function() end end
	return H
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

local MASSA
MOTOR = {
	tarefas = tarefas,
	massa = function(c)
		MASSA = MASSA or c.Size.X * c.Size.Y * c.Size.Z * require(SHARED.Config).ONIBUS.DENSIDADE
		rawget(c, "_p").AssemblyMass = MASSA
		return MASSA
	end,
	raio = function(o, d) return workspace:Raycast(o, d) end,
	anda = function(hum, v) hum.MoveDirection = v end,
}
dofile("tests/palco_comum.lua")
