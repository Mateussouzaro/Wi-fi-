-- Sonda: o jogo de verdade começa? (Story: FACELESS-SISTEMAS). As cinco sessões do smoke sobem o servidor em modo de teste; aqui ele sobe como no ar, sem
-- ninguém dentro: guarda real, viagem real, nascimento preso até o lugar ficar pronto. Rode com tools/testar_no_roblox.py ... --script tests/sonda_nascer_no_roblox.luau
-- MODO: "LOBBY" (servidor público) ou "PARTIDA" (servidor reservado).
local MODO = "LOBBY"
local Players = game:GetService("Players")
local antes, t0, preso = Players.CharacterAutoLoads, os.clock(), nil
local Hotel = require(Mods.Hotel)
local construir = Hotel.construir
Hotel.construir = function(...)
	preso = Players.CharacterAutoLoads == false
	return construir(...)
end
local H = require(Mods.Boot).iniciar({ modo = MODO })
local s = os.clock() - t0
task.wait(3) -- alguns quadros do laço de verdade
local spawns, firmes = 0, 0
for _, o in ipairs(workspace:GetDescendants()) do
	if o:IsA("SpawnLocation") then
		spawns += 1
		if workspace:Raycast(o.Position + Vector3.new(0, 4, 0), Vector3.new(0, -9, 0)) then firmes += 1 end
	end
end
local res = { modo = H.diagnostico.modo, antes = antes, preso = preso, depois = Players.CharacterAutoLoads, segundos = math.floor(s * 10) / 10, passos = #H.diagnostico.passos,
	ultimo = H.diagnostico.passos[#H.diagnostico.passos], erros = H.diagnostico.erros, integridade = tostring(workspace.StreamingIntegrityMode), nascer = spawns, com_piso = firmes,
	guarda = H.ctx.Dados ~= nil, teste = H.teste ~= nil }
print("PROBE_JSON " .. HttpService:JSONEncode(res))
return 0
