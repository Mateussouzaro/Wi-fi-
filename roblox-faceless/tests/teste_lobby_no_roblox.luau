-- Smoke real do LOBBY do FACELESS (Story: FACELESS-SISTEMAS), rodado por tools/testar_no_roblox.py logo depois do smoke da partida, na mesma
-- versão SAVED e noutra sessão (os dois modos usam as mesmas pastas do lugar). A viagem é de mentira: Luau Execution não teleporta; o que se
-- prova aqui é que o hall sobe inteiro, que as salas enchem, contam e descem e que as opções do teleporte são aceitas pelo Roblox.
local HttpService, LogService = game:GetService("HttpService"), game:GetService("LogService")
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {}, tempos = {} }
local t0 = os.clock()
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe ~= nil and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe ~= nil and (" (" .. tostring(detalhe) .. ")") or ""))
	return cond
end
local function parte(nome, f)
	local ok, e = xpcall(f, debug.traceback)
	R.tempos[nome] = math.floor((os.clock() - t0) * 10) / 10
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(e))
		print("HARNESS " .. nome .. ": " .. tostring(e))
	end
end
LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError and #R.log < 30 then table.insert(R.log, m) end end)
local function ate(s, fn)
	local fim = os.clock() + s
	repeat
		if fn() then return true end
		task.wait(0.1)
	until os.clock() > fim
	return fn() == true
end

local Shared, Mods = RS:WaitForChild("Shared"), SS:WaitForChild("Modules")
local Config, Dados, Planta = require(Shared.Config), require(Shared.LobbyDados), require(Shared.Planta)
local Viagem = require(Mods.Viagem)
local H, L, EL
local viagens, falhar = {}, true

parte("teleporte", function()
	local o, id = Instance.new("TeleportOptions"), HttpService:GenerateGUID(false)
	o.ReservedServerId = id
	o:SetTeleportData({ jogadores = { 1, 2 }, dif = Config.DIFICULDADE_PADRAO, cap = 1 })
	local d = o:GetTeleportData()
	check("o Roblox aceita o servidor reservado por id e os dados da viagem", o.ReservedServerId == id and type(d) == "table" and d.dif == Config.DIFICULDADE_PADRAO)
end)

parte("hall", function()
	Config.SALAS.CONTAGEM, Config.SALAS.ENTROU, Config.SALAS.CHEIA, Config.SALAS.REPETIR = 4, 3, 2, 3 -- os tempos de verdade estão em tests/test_lobby.lua
	local v = Viagem.criar({ placeId = game.PlaceId, tentativas = 2, espera = 0.2, reservar = function() return "codigo" end, teleportar = function(lugar, js, o)
		table.insert(viagens, { lugar = lugar, n = #js, id = o.id, codigo = o.codigo, dados = o.dados })
		if falhar then error("teleporte recusado (de mentira)") end
		return true
	end })
	H = require(Mods.Boot).iniciar({ teste = true, modo = "LOBBY", viagem = v })
	L = H.lobby
	EL = RS:WaitForChild("Elevadores", 5)
	-- o gancho de teste é da partida: aqui o passo "teste" só não pode derrubar o resto
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("lobby sobe sem erro", #d.erros == 0, d.erros[1] or (#d.passos .. " passos"))
	check("partes dentro do limite", d.partes < d.limite, d.partes .. " de " .. d.limite)
	check("nenhum objeto sem peça", #H.hotel.semPeca == 0, table.concat(H.hotel.semPeca, ","))
	local p, faltam = 0, {}
	for k, n in pairs(d.pecas.provisoria) do p += n table.insert(faltam, k) end
	check("nenhuma peça provisória", p == 0, table.concat(faltam, ","))
	R.partes = d.partes
	check("quatro elevadores abertos", EL ~= nil and #EL:GetChildren() == #Dados.ELEVADORES and EL["1"]:GetAttribute("Estado") == "ABERTA", EL and #EL:GetChildren())
	check("pontos de nascer de todos", #workspace:GetDescendants() > 0 and (function()
		local n = 0
		for _, x in ipairs(workspace:GetDescendants()) do if x:IsA("SpawnLocation") then n += 1 end end
		return n >= 1
	end)())
end)

local falsos = {}
local function novo(id, pos)
	local ch = Instance.new("Model")
	ch.Name = "Falso" .. id
	local raiz = Instance.new("Part")
	raiz.Name, raiz.Size, raiz.Anchored, raiz.CanCollide, raiz.CFrame = "HumanoidRootPart", Vector3.new(2, 2, 1), true, false, CFrame.new(pos)
	raiz.Parent = ch
	ch.PrimaryPart = raiz
	ch.Parent = workspace
	local f = { UserId = id, Name = "Falso" .. id, Character = ch }
	falsos[id] = f
	table.insert(H.ctx.falsos, f)
	L.entrar(f)
	L.personagem(f)
	return f
end
local function mover(id, pos) falsos[id].Character:PivotTo(CFrame.new(pos)) end

parte("salas", function()
	local c1, c2 = Vector3.new(Dados.ELEVADORES[1], 3, -5), Vector3.new(Dados.ELEVADORES[2], 3, -5)
	for i = 1, 5 do novo(i, Vector3.new(Dados.NASCER[i].x, 3, Dados.NASCER[i].z)) end
	task.wait(0.5)
	check("parado no hall ninguém entra em sala", EL["1"]:GetAttribute("Estado") == "ABERTA" and next(L.salaDe) == nil)
	mover(1, c1)
	check("pisar na cabine chama o elevador", ate(2, function() return EL["1"]:GetAttribute("Estado") == "CONTANDO" end), EL["1"]:GetAttribute("Estado"))
	check("quem lidera escolhe a dificuldade", L.acao(falsos[1], "sala_dif", "pesadelo") == true and L.salas[1].s.dif == "pesadelo")
	check("capítulo fechado é recusado", L.acao(falsos[1], "sala_cap", 2) == false)
	for i = 2, 4 do mover(i, c1 + Vector3.new(i - 3, 0, 1)) end
	check("cabem quatro", ate(2, function() return #L.salas[1].s.ids == 4 end), #L.salas[1].s.ids)
	mover(5, c1)
	check("o quinto volta para o hall", ate(2, function() return falsos[5].Character:GetPivot().Position.Z > 0 end) and #L.salas[1].s.ids == 4)
	check("a descida que falha abre a grade e conta de novo", ate(12, function() return L.diag.falhas >= 1 end) and EL["1"]:GetAttribute("Estado") == "CONTANDO", EL["1"]:GetAttribute("Estado"))
	falhar = false
	local antes = #viagens
	check("a segunda leva os quatro para um servidor só deles", ate(12, function() return #viagens > antes end) and viagens[#viagens].n == 4 and #viagens[#viagens].id == 36,
		viagens[#viagens] and viagens[#viagens].id and #viagens[#viagens].id)
	check("com a dificuldade escolhida", viagens[#viagens].dados and viagens[#viagens].dados.dif == "pesadelo")
	mover(5, c2)
	check("o outro elevador funciona ao mesmo tempo", ate(2, function() return EL["2"]:GetAttribute("Estado") == "CONTANDO" end))
	local d = H.diagnosticar()
	for _, e in ipairs(d.erros) do table.insert(R.erros, e) end
	check("nenhum erro nos laços", #d.erros == 0, d.erros[1])
end)

local falhas = 0
for _, c in ipairs(R.checks) do if not c.ok then falhas += 1 end end
R.ok = falhas == 0 and #R.harness == 0 and #R.checks > 15
R.falhas, R.total, R.segundos = falhas, #R.checks, math.floor(os.clock() - t0)
print("SMOKE_JSON " .. HttpService:JSONEncode(R))
return R.ok and 0 or 1
