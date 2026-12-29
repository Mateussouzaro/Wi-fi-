-- NOITE SEM NATAL: sonda do PathfindingService nas portas das casas (Story: NOITE-FATIA), num servidor real sobre uma
-- versão Saved: python3 tools/testar_no_roblox.py 10780913958 134205211375844 <v> --script tests/sonda_portas.luau --saida noite-portas-sonda.json
-- Sobe o boot uma vez e mede, para cada porta, se há caminho fora -> dentro com variações de agente (raio/altura),
-- sem a colisão da porta, com rampa na soleira, e as alturas do chão de fora e do piso de dentro.
local HttpService = game:GetService("HttpService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local PFS = game:GetService("PathfindingService")
local R = { variantes = {}, portas = {}, erros = {} }
local ok, e = pcall(function() require(SS.Modules.Boot).iniciar({ teste = true }) end)
if not ok then table.insert(R.erros, tostring(e)) end
local t0 = os.clock()
while os.clock() - t0 < 90 do
	local okd, d = pcall(function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
	if okd and d and d.floresta ~= nil then break end
	task.wait(1)
end
local Mapa = require(RS.Shared.Mapa)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { workspace:FindFirstChild("Sombra") }
local function chao(p)
	local h = workspace:Raycast(p + Vector3.new(0, 12, 0), Vector3.new(0, -30, 0), params)
	return h and { y = math.floor(h.Position.Y * 100) / 100, parte = h.Instance:GetFullName():sub(-40) } or nil
end
local function n(a, b, raio, alt)
	local path = PFS:CreatePath({ AgentRadius = raio, AgentHeight = alt, AgentCanJump = true, WaypointSpacing = 5, Costs = { Porta = 1.5 } })
	local okc = pcall(function() path:ComputeAsync(a + Vector3.new(0, 2.5, 0), b + Vector3.new(0, 2.5, 0)) end)
	if not okc or path.Status ~= Enum.PathStatus.Success then return 0 end
	return #path:GetWaypoints()
end
local AG = { { 2.2, 7.2 }, { 2, 6 }, { 1.5, 6 }, { 1.5, 5 }, { 1.25, 5 } }
local casas = Mapa.construcoes()
local portas = {}
for _, b in ipairs(casas) do for _, p in ipairs(Mapa.portas(b)) do table.insert(portas, { b = b, p = p }) end end
local function rodada(nome, lista)
	local r = {}
	for _, ag in ipairs(AG) do
		local bons, ruins = 0, {}
		for _, x in ipairs(lista) do
			local f = x.p.fora + (x.p.fora - Vector3.new(x.p.centro.X, 0, x.p.centro.Z)).Unit * 4
			if n(f, x.p.dentro, ag[1], ag[2]) > 1 and n(x.p.dentro, f, ag[1], ag[2]) > 1 then bons += 1 else table.insert(ruins, x.b.id .. "/" .. x.p.nome) end
		end
		r[ag[1] .. "/" .. ag[2]] = bons .. "/" .. #lista .. " " .. table.concat(ruins, ",")
	end
	R.variantes[nome] = r
	print(nome, HttpService:JSONEncode(r))
end
for _, x in ipairs(portas) do
	local p = x.p
	local up = workspace:Raycast(p.dentro + Vector3.new(0, 0.5, 0), Vector3.new(0, 20, 0), params)
	table.insert(R.portas, { casa = x.b.id, porta = p.nome, chaoDentro = chao(p.dentro - Vector3.new(0, 8, 0)), dentroY = p.dentro.Y,
		teto = up and math.floor(up.Position.Y * 100) / 100, tetoParte = up and up.Instance.Name })
end
task.wait(8)
rodada("estavel1", portas)
task.wait(3)
rodada("estavel2", portas)
local rua = {}
for _, ag in ipairs({ { 1.5, 5 }, { 1.25, 5 } }) do
	rua[ag[1] .. "/" .. ag[2]] = { n(Vector3.new(0, 0, 58), portas[1].p.dentro, ag[1], ag[2]), n(portas[1].p.dentro, Vector3.new(0, 0, 58), ag[1], ag[2]) }
end
R.rua = rua
print("PROBE_JSON " .. HttpService:JSONEncode(R))
return 0
