-- Smoke real do Roube um Carro (design/plan-v2.md §0 e G1b), rodado por tools/testar_no_roblox.py numa sessão de Luau
-- Execution (Open Cloud) sobre uma versão SAVED do lugar. Story: ROUBE-V2-G1b.
-- 1. espera até ESPERA_AUTO s o servidor subir sozinho (ServidorPronto) e registra autoRun;
-- 2. se não subiu, chama require(ServerStorage.Modules.Boot).iniciar({ teste = true });
-- 3. confere pelo ServerStorage.Diagnostico: partes > MIN_PARTES, Config.BASES.QUANTIDADE bases, SpawnLocation,
--    remotos criados e ligados, ida e volta do PedirEstado, Diagnostico.erros vazio, nenhum MessageError no log.
-- Tudo em xpcall com traceback (falha do harness ≠ falha do jogo). Nunca lê Lighting.Technology nem outra
-- propriedade restrita. Imprime "SMOKE_JSON {...}" (o .py grava production/qa/smoke-roblox-<versão>.json).
local AJUSTES = { ESPERA_AUTO = 5, MIN_PARTES = 2000 } -- MIN_PARTES: piso do mapa v2 (~2.315 peças offline); os 3.000 eram da v1
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local SS = game:GetService("ServerStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {} }
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe and (" (" .. tostring(detalhe) .. ")") or ""))
end
local function seguro(nome, f, ...)
	local ok, a = xpcall(f, debug.traceback, ...)
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(a))
		print("HARNESS " .. nome .. ": " .. tostring(a))
	end
	return ok, a
end

seguro("log", function()
	LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError then table.insert(R.log, m) end end)
end)
local t0 = os.clock()
while os.clock() - t0 < AJUSTES.ESPERA_AUTO and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.25) end
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
print("autoRun = " .. tostring(R.autoRun) .. " (o Script do lugar " .. (R.autoRun and "rodou sozinho)" or "não rodou; chamando o Boot)"))
if not R.autoRun then
	seguro("Boot.iniciar", function() require(SS.Modules.Boot).iniciar({ teste = true }) end)
end

local okD, D = seguro("Diagnostico", function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
if okD and D then
	local okC, BASES = seguro("Config", function() return require(game:GetService("ReplicatedStorage").Shared.Config).BASES.QUANTIDADE end)
	check("partes > " .. AJUSTES.MIN_PARTES, D.partes > AJUSTES.MIN_PARTES, D.partes)
	check("bases = " .. tostring(BASES), okC and D.bases == BASES, D.bases)
	check("SpawnLocation presente", D.spawn)
	check("remotos criados", D.remotos > 0, D.remotos)
	check("remotos ligados", D.ligados > 0, D.ligados)
	local okRt, rt = seguro("ida e volta", function() return SS.Diagnostico:Invoke("remoto", "PedirEstado") end)
	check("ida e volta do PedirEstado (servidor)", okRt and rt and rt.ok == true and type(rt.a) == "boolean", rt and tostring(rt.a) .. "/" .. tostring(rt.erro))
	R.diagnostico = { partes = D.partes, bases = D.bases, spawn = D.spawn, remotos = D.remotos, ligados = D.ligados, passos = D.passos }
	for _, e in ipairs(D.erros or {}) do table.insert(R.erros, e) print("ERRO NO BOOT: " .. e) end
	check("Diagnostico.erros vazio", #(D.erros or {}) == 0, #(D.erros or {}))
else
	check("ServerStorage.Diagnostico respondeu", false)
end
seguro("historico", function()
	for _, e in ipairs(LogService:GetLogHistory()) do
		if e.messageType == Enum.MessageType.MessageError and not table.find(R.log, e.message) then table.insert(R.log, e.message) end
	end
end)
for _, m in ipairs(R.log) do print("ERRO NO LOG: " .. m) end
check("nenhum MessageError no log", #R.log == 0, #R.log)
check("harness sem falha própria", #R.harness == 0, #R.harness)
local falhas = 0
for _, c in ipairs(R.checks) do if not c.ok then falhas += 1 end end
R.ok = falhas == 0
print(R.ok and "SMOKE OK" or ("SMOKE FALHOU: " .. falhas))
local okJ, j = pcall(HttpService.JSONEncode, HttpService, R)
print("SMOKE_JSON " .. (okJ and j or "{}"))
return falhas
