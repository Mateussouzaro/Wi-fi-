-- Smoke run inside a real Roblox server (Open Cloud Luau Execution, tools/testar_no_roblox.py) against a saved
-- version of the place: Main.server boots by itself, the map is built, 8 garages, the remotes exist, the conveyor
-- spawns a car, and the server log has no script error. Prints "ok ..." / "FALHOU ..." and returns the failures.
-- Story: ROUBE-F
local RS = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local falhas = 0
local function check(cond, msg)
	print((cond and "ok   " or "FALHOU ") .. msg)
	if not cond then falhas += 1 end
end
local erros = {}
LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError then table.insert(erros, m) end end)

local function esperar(fn, seg)
	local t0 = os.clock()
	while os.clock() - t0 < seg do
		local v = fn()
		if v then return v end
		task.wait(0.5)
	end
	return nil
end

local mapa = esperar(function() return workspace:FindFirstChild("Mapa") end, 30)
check(mapa ~= nil, "Main.server rodou sozinho e montou o Mapa")
local n = 0
if mapa then
	for i = 1, 8 do if mapa:FindFirstChild("Garagem" .. i, true) then n += 1 end end
end
check(n == 8, "8 garagens (achei " .. n .. ")")
local remotos = RS:FindFirstChild("Remotos") or RS:FindFirstChildWhichIsA("Folder")
local nRem = 0
for _, r in RS:GetDescendants() do if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then nRem += 1 end end
check(nRem > 0, "remotos criados (" .. nRem .. ") em " .. tostring(remotos and remotos.Name))
local unidade = esperar(function()
	local u = mapa and mapa:FindFirstChild("Unidades", true)
	return u and u:FindFirstChildWhichIsA("Model")
end, 40)
check(unidade ~= nil, "a esteira trouxe um carro (" .. tostring(unidade and unidade.Name) .. ")")
check(workspace.StreamingEnabled, "StreamingEnabled ligado")
check(game:GetService("Lighting").Technology == Enum.Technology.Future, "Lighting.Technology = Future")
for _, e in LogService:GetLogHistory() do
	if e.messageType == Enum.MessageType.MessageError then table.insert(erros, e.message) end
end
for _, e in erros do print("erro no log:", e) end
check(#erros == 0, "sem erro de script no log (" .. #erros .. ")")
print(falhas == 0 and "SMOKE OK" or ("SMOKE FALHOU: " .. falhas))
return falhas
