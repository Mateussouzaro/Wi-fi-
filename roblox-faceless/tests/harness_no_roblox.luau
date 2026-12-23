-- Começo comum dos smokes reais (Story: FACELESS-SISTEMAS): tools/testar_no_roblox.py junta este arquivo na frente de cada teste_*_no_roblox.luau.
-- check anota, parte isola a falha do próprio teste, ate espera, concluir imprime a linha SMOKE_JSON.
local HttpService, LogService = game:GetService("HttpService"), game:GetService("LogService")
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {}, tempos = {} }
local t0 = os.clock()
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe ~= nil and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe ~= nil and (" (" .. tostring(detalhe) .. ")") or ""))
	return cond
end
local function parte(nome, f) -- falha do harness não esconde o resto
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
--- minimo = quantas verificações tem de haver (um teste cortado no meio não passa)
local function concluir(minimo)
	local falhas = 0
	for _, c in ipairs(R.checks) do if not c.ok then falhas += 1 end end
	R.ok = falhas == 0 and #R.harness == 0 and #R.checks >= minimo
	R.falhas, R.total, R.segundos = falhas, #R.checks, math.floor(os.clock() - t0)
	print("SMOKE_JSON " .. HttpService:JSONEncode(R))
	return R.ok and 0 or 1
end
local Shared, Mods = RS:WaitForChild("Shared"), SS:WaitForChild("Modules")
