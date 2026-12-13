-- Smoke real do Wild Waters (Story: WILD-FATIA), rodado por tools/testar_no_roblox.py numa sessão de Luau Execution
-- (Open Cloud) sobre uma versão SAVED do lugar. Padrão do Roube um Carro: tudo em xpcall (falha do harness ≠ falha do
-- jogo), imprime "SMOKE_JSON {...}". Nunca lê Lighting.Technology.
-- 1. espera o servidor subir sozinho (ServidorPronto) ou chama Boot.iniciar({ teste = true });
-- 2. Diagnostico: doca, SpawnLocation, terreno com água, erros vazio;
-- 3. Terrain:ReadVoxels: água no centro do rio em cada ponto de Config.MUNDO.PONTOS_AGUA; terra firme na margem;
-- 4. malha do barco (InsertService) carrega com as 8 MeshParts;
-- 5. spawner com jogador falso (tabela): cria o barco na vaga, recusa o 2º pedido (espera); após 3 s (sem solver na
--    sessão: integrador vertical do harness com a força real do jogo) o fundo do casco está no calado (sem afundar nem voar, sem NaN, em pé); sair remove o barco; Diagnostico.erros vazio de novo.
local AJ = { ESPERA_AUTO = 90, ESPERA_FISICA = 3, TOL_Y = 0.6, MESHPARTS = 8 }
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local R = { ok = false, checks = {}, erros = {}, harness = {}, log = {} }
local function check(nome, cond, detalhe)
	table.insert(R.checks, { nome = nome, ok = cond == true, detalhe = detalhe ~= nil and tostring(detalhe) or nil })
	print((cond and "ok     " or "FALHOU ") .. nome .. (detalhe ~= nil and (" (" .. tostring(detalhe) .. ")") or ""))
end
local function seguro(nome, f, ...)
	local ok, a, b = xpcall(f, debug.traceback, ...)
	if not ok then
		table.insert(R.harness, nome .. ": " .. tostring(a))
		print("HARNESS " .. nome .. ": " .. tostring(a))
	end
	return ok, a, b
end
seguro("log", function()
	LogService.MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError then table.insert(R.log, m) end end)
end)
local t0 = os.clock()
while os.clock() - t0 < AJ.ESPERA_AUTO and workspace:GetAttribute("ServidorPronto") ~= true do task.wait(0.5) end
R.autoRun = workspace:GetAttribute("ServidorPronto") == true
R.boot_s = math.floor((os.clock() - t0) * 10) / 10
print("autoRun = " .. tostring(R.autoRun) .. " em " .. R.boot_s .. " s")
local H
seguro("Boot", function() H = require(SS.Modules.Boot).iniciar({ teste = true }) end)

local Config = require(RS.Shared.Config)
local Terreno = require(RS.Shared.Terreno)
local okD, D = seguro("Diagnostico", function() return SS:WaitForChild("Diagnostico", 10):Invoke() end)
if okD and D then
	check("doca montada", D.doca == true)
	check("SpawnLocation presente", D.spawn == true)
	check("terreno com água", D.terreno ~= nil and D.terreno.agua > 0, D.terreno and (D.terreno.blocos .. " blocos, " .. D.terreno.voxels .. " voxels"))
	R.diagnostico = { partes = D.partes, terreno = D.terreno, passos = D.passos, vegetacao = D.vegetacao }
	for _, e in ipairs(D.erros or {}) do table.insert(R.erros, e) print("ERRO NO BOOT: " .. e) end
	check("Diagnostico.erros vazio", #(D.erros or {}) == 0, #(D.erros or {}))
else
	check("ServerStorage.Diagnostico respondeu", false)
end

-- 3. voxels reais
local function voxel(p)
	local b = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local m = workspace.Terrain:ReadVoxels(Region3.new(b, b + Vector3.new(4, 4, 4)), 4)
	return m[1][1][1]
end
seguro("voxels", function()
	local n = 0
	for _, p in ipairs(Terreno.pontosAgua()) do
		local m = voxel(p)
		if m == Enum.Material.Water then n += 1 else print("sem água em " .. tostring(p) .. ": " .. tostring(m)) end
	end
	check("água no centro do rio nos " .. #Config.MUNDO.PONTOS_AGUA .. " pontos", n == #Config.MUNDO.PONTOS_AGUA, n)
	local x = 60
	local z = Terreno.margemNorte(x) + 60
	local h = Terreno.coluna(x, z)
	local m = voxel(Vector3.new(x, h - 3, z))
	check("terra firme na margem", m ~= Enum.Material.Water and m ~= Enum.Material.Air, tostring(m))
	check("água do Terrain configurada", math.abs(workspace.Terrain.WaterWaveSize - Config.AGUA.ONDA_TAMANHO) < 1e-4 and workspace.Terrain.Decoration == true)
end)
seguro("doca", function()
	local doca = workspace:FindFirstChild("Doca")
	check("doca com deck e spawn", doca ~= nil and doca:FindFirstChild("SpawnDoca") ~= nil and #doca.Deck:GetChildren() > 20,
		doca and #doca.Deck:GetChildren())
	check("prompt Pegar barco", doca and doca:FindFirstChild("PegarBarco", true) ~= nil)
end)

-- 4. malha do barco
seguro("malha", function()
	local BM = require(SS.Modules.BarcoModelo)
	local m, motivo = BM.malha()
	local n = 0
	if m then for _, d in ipairs(m:GetDescendants()) do if d:IsA("MeshPart") then n += 1 end end end
	R.malha = { motivo = motivo, meshparts = n }
	check("malha do barco carrega (InsertService)", m ~= nil and n >= AJ.MESHPARTS, tostring(motivo) .. ", " .. n .. " MeshParts")
end)

-- 5. spawner + flutuação
seguro("barco", function()
	local Barcos = H.ctx.barcos
	local fake = { Name = "Smoke", UserId = -1 }
	local ok, b = Barcos.pedir(fake)
	check("spawner cria o barco do jogador falso", ok == true and typeof(b) == "Instance" and b.Parent == workspace.Barcos, tostring(b))
	if not ok then return end
	check("barco com a malha (não a reserva)", b:GetAttribute("Origem") == "malha", b:GetAttribute("Origem"))
	local ok2, mot = Barcos.pedir(fake)
	check("segundo pedido recusado (espera)", ok2 == false and mot == "espera", mot)
	local casco = b.PrimaryPart
	local amostras = {}
	-- A sessão de Luau Execution NÃO roda o solver de física (RunService:IsRunning() = false: uma Part solta não cai),
	-- mas o Heartbeat roda. Então o harness integra a dinâmica vertical (4 subpassos por quadro) com a força REAL que o
	-- jogo escreve em Casco.Forca a cada Heartbeat (Barcos.passo -> ControleBarco) e a massa real do conjunto.
	local motor = game:GetService("RunService"):IsRunning()
	R.solverFisica = motor
	local vy, conn = 0, nil
	if not motor then
		local g = workspace.Gravity
		conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
			local m = casco.AssemblyMass
			for _ = 1, 4 do
				vy += (casco.Forca.Force.Y / m - g) * dt / 4
				b:PivotTo(b:GetPivot() + Vector3.new(0, vy * dt / 4, 0))
			end
			casco.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
		end)
	end
	local t1 = os.clock()
	while os.clock() - t1 < AJ.ESPERA_FISICA do
		task.wait(0.25)
		table.insert(amostras, string.format("%.2f", (casco.CFrame * CFrame.new(0, -Config.BARCO.CASCO.Y / 2, 0)).Y))
	end
	if conn then conn:Disconnect() end
	local fundo = (casco.CFrame * CFrame.new(0, -Config.BARCO.CASCO.Y / 2, 0)).Position
	local alvo = Config.AGUA.NIVEL - Config.BARCO.CALADO
	local v = casco.AssemblyLinearVelocity
	local nan = fundo.Y ~= fundo.Y or v.Magnitude ~= v.Magnitude
	R.flutuacao = { fundoY = fundo.Y, alvo = alvo, v = v.Magnitude, up = casco.CFrame.UpVector.Y, massa = casco.AssemblyMass, serie = table.concat(amostras, " ") }
	print("fundo do casco (" .. (motor and "solver" or "integrador do smoke") .. "): " .. table.concat(amostras, " "))
	check("flutua no calado após " .. AJ.ESPERA_FISICA .. " s", not nan and math.abs(fundo.Y - alvo) < AJ.TOL_Y, string.format("fundo %.2f, alvo %.2f", fundo.Y, alvo))
	check("parado e em pé", not nan and v.Magnitude < 4 and casco.CFrame.UpVector.Y > 0.9, string.format("v %.2f, up %.3f", v.Magnitude, casco.CFrame.UpVector.Y))
	Barcos.sair(fake)
	check("sair remove o barco", Barcos.de(fake) == nil and b.Parent == nil)
end)

local okD2, D2 = seguro("Diagnostico2", function() return SS.Diagnostico:Invoke() end)
if okD2 and D2 then
	for _, e in ipairs(D2.erros or {}) do if not table.find(R.erros, e) then table.insert(R.erros, e) print("ERRO DEPOIS: " .. e) end end
	check("Diagnostico.erros vazio no fim", #(D2.erros or {}) == 0, #(D2.erros or {}))
end
check("nenhum MessageError no log", #R.log == 0, #R.log > 0 and R.log[1] or nil)
local tudo = #R.harness == 0
for _, c in ipairs(R.checks) do if not c.ok then tudo = false end end
R.ok = tudo
print("SMOKE_JSON " .. HttpService:JSONEncode(R))
return R.ok and 0 or 1
