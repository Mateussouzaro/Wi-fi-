-- Extra mock for the RPG (after rbxmock.lua): a coroutine scheduler for task.spawn / task.wait /
-- task.delay driven by MOCK_TIME, R15 avatars, humanoid states, animation tracks, a DataStore in
-- memory, the client services (UserInputService, camera) and the client LocalScript with its modules.
MOCK_TIME = MOCK_TIME or 1000
local fila = {} -- { t, co | f, args }
local function agendar(t, item) item.t = t table.insert(fila, item) end
task.spawn = function(f, ...)
	local co = type(f) == "thread" and f or coroutine.create(f)
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(debug.traceback(co, tostring(err)), 2) end
	if coroutine.status(co) == "suspended" then agendar(MOCK_TIME + (LAST_WAIT or 0), { co = co }) end
	return co
end
task.defer = task.spawn
task.wait = function(t)
	t = t or 0
	if coroutine.isyieldable() then
		LAST_WAIT = t
		coroutine.yield()
		return t
	end
	return 0
end
wait = task.wait
task.delay = function(t, f, ...) agendar(MOCK_TIME + (t or 0), { f = f, args = { ... } }) end
-- moves the clock and runs what is due (in time order)
function AVANCAR(dt, passo)
	passo = passo or 0.05
	local fim = MOCK_TIME + dt
	while true do
		table.sort(fila, function(a, b) return a.t < b.t end)
		local prox = fila[1]
		local alvo = math.min(fim, MOCK_TIME + passo)
		if prox and prox.t <= alvo then
			table.remove(fila, 1)
			MOCK_TIME = math.max(MOCK_TIME, prox.t)
			if prox.co then
				LAST_WAIT = 0
				local ok, err = coroutine.resume(prox.co)
				if not ok then error(debug.traceback(prox.co, tostring(err))) end
				if coroutine.status(prox.co) == "suspended" then agendar(MOCK_TIME + (LAST_WAIT or 0), { co = prox.co }) end
			else
				prox.f(table.unpack(prox.args))
			end
		else
			MOCK_TIME = alvo
			if HEARTBEAT then HEARTBEAT(passo) end
			if MOCK_TIME >= fim then break end
		end
	end
end
table.clone = function(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
table.unpack = table.unpack or unpack

local INST = INST
-- R15 avatars from a description
function INST.CreateHumanoidModelFromDescription(_, desc, rig)
	local m = Instance.new("Model")
	local function p(nome, tam, y)
		local x = Instance.new("Part")
		x.Name = nome
		x.Size = tam
		x.CFrame = CFrame.new(0, y, 0)
		x.Parent = m
		return x
	end
	local root = p("HumanoidRootPart", Vector3.new(2, 2, 1), 0)
	root.Transparency = 1
	p("Head", Vector3.new(1.2, 1.2, 1.2), 1.6)
	p("UpperTorso", Vector3.new(2, 1.6, 1), 0.2)
	p("LowerTorso", Vector3.new(2, 0.4, 1), -0.8)
	for _, n in ipairs({ "LeftUpperArm", "RightUpperArm" }) do p(n, Vector3.new(1, 1.2, 1), 0.3) end
	for _, n in ipairs({ "LeftHand", "RightHand" }) do p(n, Vector3.new(0.6, 0.4, 0.6), -1) end
	local h = Instance.new("Humanoid")
	h.HipHeight = 2
	h.Health = 100
	h.MaxHealth = 100
	h.RigType = rig
	h.Parent = m
	local a = Instance.new("Animator")
	a.Parent = h
	m.PrimaryPart = root
	return m
end
function INST.GetState(h) return rawget(h, "_p").Estado or "HumanoidStateType.Running" end
function INST.SetStateEnabled() end
function INST.ChangeState(h, s) rawget(h, "_p").Estado = s end
function INST.LoadAnimation()
	return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, IsPlaying = false }
end
function INST.Kick(p, msg) KICKED = msg end
function INST.ViewportPointToRay(cam, x, y) return { Origin = cam.CFrame.Position, Direction = cam.CFrame.LookVector } end
function INST.GetMouseLocation() return Vector2.new(400, 180) end
function INST.IsKeyDown() return false end
function INST.GetPlayerFromCharacter(_, ch) for _, p in ipairs(game:GetService("Players"):GetPlayers()) do if p.Character == ch then return p end end end

-- DataStore in memory
LOJA_DADOS = {}
function INST.GetDataStore(_, nome)
	return {
		UpdateAsync = function(_, chave, fn)
			if FALHAR_DATASTORE then error("DataStore offline (mock)") end
			local novo = fn(LOJA_DADOS[chave])
			if novo ~= nil then LOJA_DADOS[chave] = novo end
			return novo
		end,
	}
end
game.JobId = "servidor-teste"

-- a player with an R15 character standing at `pos`
function NOVO_JOGADOR(nome, id, pos)
	local p = Instance.new("Player")
	p.Name = nome
	p.DisplayName = nome
	p.UserId = id
	local pg = Instance.new("PlayerGui")
	pg.Name = "PlayerGui"
	pg.Parent = p
	local ch = INST.CreateHumanoidModelFromDescription(nil, {}, "HumanoidRigType.R15")
	ch.Name = nome
	ch:PivotTo(CFrame.new(pos))
	ch.Humanoid.MoveDirection = Vector3.new(0, 0, 0)
	ch.Parent = workspace
	p.Character = ch
	p.Parent = game:GetService("Players")
	return p
end

-- the client LocalScript and its modules
function SCRIPT_CLIENTE()
	local ls = Instance.new("LocalScript")
	ls.Name = "MagicEraCliente"
	for _, n in ipairs({ "Efeitos", "Movimento", "Interface", "Cerimonia", "Guia", "Historia", "Finalizacoes", "Musica" }) do
		local m = Instance.new("ModuleScript")
		m.Name = n
		m.Parent = ls
		MODULES[m] = "../src/" .. n .. ".lua"
	end
	return ls
end

-- like Roblox: Terrain.Decoration (and Lighting.Technology) cannot be written by a script
do
	local terr = workspace.Terrain
	local mt = getmetatable(terr)
	local orig = mt.__newindex
	mt.__newindex = function(o, k, v)
		if (k == "Decoration" and rawget(o, "_p").ClassName == "Terrain") or (k == "Technology" and rawget(o, "_p").ClassName == "Lighting") then
			error("The current thread cannot write '" .. k .. "' (lacking capability NotAccessible)", 2)
		end
		return orig(o, k, v)
	end
end
function INST.SetMaterialColor(t, m, c) rawget(t, "_p")["Cor_" .. tostring(m)] = c end
function INST.GetPlayerByUserId(_, id) for _, p in ipairs(game:GetService("Players"):GetPlayers()) do if p.UserId == id then return p end end end
PASSES_DE = {} -- [userId] = { [passId] = true }
function INST.UserOwnsGamePassAsync(_, uid, id) return (PASSES_DE[uid] or {})[id] == true end
PROMPTS = {}
function INST.PromptGamePassPurchase(_, p, id) table.insert(PROMPTS, { "passe", id }) end
function INST.PromptProductPurchase(_, p, id) table.insert(PROMPTS, { "produto", id }) end

-- the Giant Skull asset (3 meshes, 10 glb units per skull unit) for the LoadAsset mocks of the tests
function CRANIO_MOCK()
	local V = Vector3.new
	local asset = Instance.new("Model")
	for _, c in ipairs({
		{ "Corpo", { -2.03, -1.57, -1.26 }, { 2.05, 1.25, 1.09 } },
		{ "ChifreE", { -2.0, 0.2, -0.4 }, { -0.5, 2.28, 0.4 } },
		{ "ChifreD", { 0.5, 0.2, -0.4 }, { 1.95, 2.1, 0.4 } },
	}) do
		local mp = Instance.new("MeshPart")
		mp.Name = c[1]
		local a, b = V(c[2][1], c[2][2], c[2][3]) * 10, V(c[3][1], c[3][2], c[3][3]) * 10
		mp.Size = b - a
		mp.CFrame = CFrame.new((a + b) / 2)
		mp.Parent = asset
	end
	return asset
end
