-- Palco de verdade (Story: LASTBUS-REAL): os testes de tests/ rodando dentro de um servidor Roblox (Luau Execution), contra os módulos gravados
-- numa versão SAVED do lugar. tools/testar_no_roblox.py junta, numa sessão por teste: este arquivo + tests/palco_comum.lua +
-- [tests/real/aparelho.luau + tests/aparelho_comum.lua] + tests/test_*.lua + CONCLUIR, que a ferramenta acrescenta no fim.
-- De mentira aqui: o relógio (uma viagem de 4 minutos cabe em segundos), os Players (não se cria um por script; o corpo é um R15 do Roblox) e o
-- transporte dos remotos (o conteúdo é conferido). A sessão não roda a física: quem anda com o ônibus é FISICA(), com a massa e os raios do motor.
local HttpService, LogService = game:GetService("HttpService"), game:GetService("LogService")
local TASK, OS = task, os -- os de verdade
OS_DE_VERDADE = { dormir = task.wait, relogio = os.clock, solta = task.spawn } -- para o que precisa mesmo esperar o Roblox (DataStore, rede)
R = { ok = false, falhas = {}, erros = {}, log = {}, recados = 0 }
RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
SHARED, MODS = RS:WaitForChild("Shared"), SS:WaitForChild("Modules")
local inicio = OS.clock()
PALCO, ERRORS, JOGADORES, PASTAS = {}, {}, {}, {} -- PASTAS[pessoa] = o objeto de verdade por trás dela
AGORA, MOCK_TIME = 100, 5000
CHECKS, FAILS = 0, 0

-- recados que os testes provocam: a viagem que falha de propósito, e a tela de viagem do cliente, que aqui roda num servidor
local ESPERADOS = { "não viajou: sem servidor", "SetTeleportGui should not be used on the server" }
LogService.MessageOut:Connect(function(m, t)
	if t ~= Enum.MessageType.MessageError and t ~= Enum.MessageType.MessageWarning then return end
	for _, q in ipairs(ESPERADOS) do if m:find(q, 1, true) then return end end
	R.recados += 1
	if #R.log < 25 then table.insert(R.log, (t == Enum.MessageType.MessageError and "erro: " or "aviso: ") .. m:sub(1, 400)) end
end)
function check(cond, msg)
	CHECKS += 1
	if not cond then
		FAILS += 1
		if #R.falhas < 40 then table.insert(R.falhas, tostring(msg):sub(1, 300)) end
		print("FAIL", msg)
	end
	return cond
end
function near(a, b, eps) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6) end
function FIM() R.fim = true end
function RNG(semente)
	local r = Random.new(semente or 7)
	return function() return r:NextNumber() end
end

-- sinais e dublês ---------------------------------------------------------------------------------------------------------
function SINAL()
	local s = { fs = {} }
	function s:Connect(f)
		table.insert(self.fs, f)
		return { Connected = true, Disconnect = function(c)
			c.Connected = false
			local i = table.find(self.fs, f)
			if i then table.remove(self.fs, i) end
		end }
	end
	function s:Once(f)
		local c
		c = self:Connect(function(...) c:Disconnect() f(...) end)
		return c
	end
	function s:Wait() return TASK.wait() end
	function s:Fire(...) for _, f in ipairs(table.clone(self.fs)) do f(...) end end
	return s
end
function FIRE(sg, ...) sg:Fire(...) end
--- o objeto real com alguns campos trocados; locais = nomes que nunca chegam ao real
function TROCAR(real, meu, locais)
	local L = {}
	for k in pairs(meu) do L[k] = true end
	for _, k in ipairs(locais or {}) do L[k] = true end
	return setmetatable({}, {
		__index = function(_, k)
			if L[k] then return meu[k] end
			local v = real[k]
			if type(v) == "function" then return function(_, ...) return v(real, ...) end end
			return v
		end,
		__newindex = function(_, k, v) if L[k] then meu[k] = v else real[k] = v end end,
	})
end

-- tarefas no relógio de mentira ---------------------------------------------------------------------------------------------
local fila, minhas = {}, setmetatable({}, { __mode = "k" })
local function roda(co, ...)
	minhas[co] = true
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(ERRORS, "tarefa: " .. tostring(err))
		print("ERRO em tarefa", debug.traceback(co, tostring(err)))
	elseif coroutine.status(co) ~= "dead" then
		table.insert(fila, { AGORA + (type(err) == "number" and err or 0), co })
	end
end
TAREFA = {
	spawn = function(f, ...)
		local co = type(f) == "thread" and f or coroutine.create(f)
		roda(co, ...)
		return co
	end,
	delay = function(t, f, ...)
		local a = table.pack(...)
		local co = coroutine.create(function() return f(table.unpack(a, 1, a.n)) end)
		table.insert(fila, { AGORA + (t or 0), co })
		return co
	end,
	wait = function(t)
		t = t or 1 / 60
		if minhas[coroutine.running()] then coroutine.yield(math.max(t, 1 / 60)) end -- fora de uma tarefa (corpo do teste): não espera
		return t
	end,
	cancel = function(co) for i, q in ipairs(fila) do if q[2] == co then table.remove(fila, i) return end end end,
}
TAREFA.defer = TAREFA.spawn
OS_DE_MENTIRA = setmetatable({ clock = function() return AGORA end }, { __index = OS })
local Relogio = require(MODS.Relogio)
Relogio.fonte = function() return AGORA end
Relogio.fonteServidor = function() return MOCK_TIME end
Relogio.espera, Relogio.depois, Relogio.solta = TAREFA.wait, TAREFA.delay, TAREFA.spawn

local folego, ultimo = 0, OS.clock()
MOTOR = {
	tarefas = function(dt)
		local prontas = {}
		for i = #fila, 1, -1 do
			if fila[i][1] <= AGORA + 1e-9 then table.insert(prontas, 1, table.remove(fila, i)) end
		end
		for _, q in ipairs(prontas) do roda(q[2]) end
		folego += dt
		if (folego >= 0.5 or OS.clock() - ultimo > 0.4) and not minhas[coroutine.running()] then -- os sinais do motor chegam quando ele respira
			folego = 0
			TASK.wait()
			ultimo = OS.clock()
		end
	end,
	massa = function(c) return c.AssemblyMass end,
	raio = function(o, d) return workspace:Raycast(o, d, Onibus.raios) end,
	anda = function(hum, v) hum:Move(v) end,
}

-- remotos: chegam na hora, e o que passa por eles tem de servir para um RemoteEvent ---------------------------------------------------
local TIPOS = { ["nil"] = true, boolean = true, string = true, Vector3 = true, Vector2 = true, CFrame = true, Color3 = true, EnumItem = true, Instance = true }
local function serve(v, onde)
	local t = typeof(v)
	if TIPOS[t] then return nil end
	if t == "number" then return v ~= v and onde .. " é NaN" or nil end
	if t ~= "table" then return onde .. " é " .. t end
	if getmetatable(v) then return onde .. " tem metatabela" end
	local n, texto = 0, false
	for k in pairs(v) do
		n += 1
		if type(k) == "string" then texto = true elseif type(k) ~= "number" then return onde .. " tem chave " .. typeof(k) end
	end
	if n > 0 and #v > 0 and (texto or #v ~= n) then return onde .. " mistura lista e nomes" end
	if #v == 0 and not texto and n > 0 then return onde .. " tem lista com buraco" end
	for k, x in pairs(v) do
		local e = serve(x, onde .. "." .. tostring(k))
		if e then return e end
	end
	return nil
end
local function passa(canal, ...)
	for i = 1, select("#", ...) do
		local e = serve((select(i, ...)), canal .. "[" .. i .. "]")
		if e and #R.erros < 20 then table.insert(R.erros, "não viaja: " .. e) end
	end
end
REMOTOS = {
	Acao = { OnServerEvent = SINAL() },
	Passo = { OnServerEvent = SINAL() },
	Evento = { OnClientEvent = SINAL() },
}
function REMOTOS.Evento:FireClient(plr, e)
	passa("Evento", e)
	table.insert(EVENTOS, { t = AGORA, plr = plr, e = e })
	if plr == EU and EU then self.OnClientEvent:Fire(e) end
end
function REMOTOS.Evento:FireAllClients(e)
	passa("Evento", e)
	table.insert(EVENTOS, { t = AGORA, e = e })
	if EU then self.OnClientEvent:Fire(e) end
end

-- pessoas -----------------------------------------------------------------------------------------------------------------
local molde
local function corpo(nome)
	molde = molde or game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15, Enum.AssetTypeVerification.Default)
	local ch = molde:Clone()
	ch.Name = nome
	ch.PrimaryPart = ch:FindFirstChild("HumanoidRootPart")
	ch:PivotTo(CFrame.new(0, 3, 0))
	return ch
end
function JOGADOR(id, nome)
	nome = nome or ("Jogador" .. id)
	local pasta = Instance.new("Folder")
	pasta.Name = nome
	pasta.Parent = workspace
	local eu = { UserId = id, Name = nome, DisplayName = nome, LocaleId = "pt-br", CharacterAdded = SINAL(), CharacterRemoving = SINAL(), CharacterAppearanceLoaded = SINAL(),
		CameraMode = Enum.CameraMode.Classic, CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 26 }
	function eu.LoadCharacter(p)
		if p.Character then
			p.CharacterRemoving:Fire(p.Character)
			p.Character.Parent = nil
		end
		p.Character = corpo(nome)
		p.Character.Parent = workspace
		p.CharacterAdded:Fire(p.Character)
	end
	function eu.GetJoinData() return BAGAGEM[id] or {} end
	local novo = TROCAR(pasta, eu, { "Character" })
	PASTAS[novo] = pasta
	table.insert(JOGADORES, novo)
	H.entra(novo)
	if PLAYERS_ADDED then PLAYERS_ADDED:Fire(novo) end
	ANDAR(0.3)
	return novo
end
function DESCONECTA(plr)
	local i = table.find(JOGADORES, plr)
	if i then table.remove(JOGADORES, i) end
	if PLAYERS_REMOVING then PLAYERS_REMOVING:Fire(plr) end
	H.sai(plr)
	if plr.Character then plr.Character.Parent = nil end
	plr.Parent = nil
end

function PALCO.subir(opts)
	opts = opts or {}
	corpo("aquece"):Destroy()
	require(SHARED.Remotes).criar(RS)
	H = require(MODS.Boot).iniciar({ teste = true, semente = opts.semente or 7, montaTudo = opts.tudo, remotos = REMOTOS, modo = opts.modo, destino = opts.destino, teleporte = opts.teleporte })
	PALCO.globais()
	if opts.semPerigos then Perigos.passo = function() end end
	return H
end

--- a linha que tools/testar_no_roblox.py lê. minimo = quantas verificações tem de haver (um teste cortado no meio não passa)
function CONCLUIR(ok, erro, minimo)
	TASK.wait(0.2)
	if not ok then R.harness = tostring(erro):sub(1, 1500) print("HARNESS " .. tostring(erro)) end
	for _, e in ipairs(H and H.erros or {}) do table.insert(R.erros, "servidor: " .. e:sub(1, 500)) end
	for _, e in ipairs(ERRORS) do table.insert(R.erros, e:sub(1, 500)) end
	R.total, R.nFalhas, R.segundos = CHECKS, FAILS, math.floor((OS.clock() - inicio) * 10) / 10
	R.ok = ok and FAILS == 0 and #R.erros == 0 and R.recados == 0 and CHECKS >= (minimo or 1)
	print("SMOKE_JSON " .. HttpService:JSONEncode(R))
	return R.ok and 0 or 1
end
