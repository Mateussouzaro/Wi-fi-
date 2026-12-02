-- Runs inside a real Roblox server (Open Cloud Luau Execution, tools/testar_no_roblox.py) against a saved place
-- version: the map builds, every car is built and actually drives forward, the shop rules hold, every script
-- compiles. Prints "ok ..." / "FALHOU ..." lines and returns the number of failures.
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer")
local falhas = 0
local function check(cond, msg)
	print((cond and "ok   " or "FALHOU ") .. msg)
	if not cond then falhas += 1 end
end

-- 1. every script compiles (a copy of each one as a module wrapped in a function that is never called)
local function compila(s)
	local ok, err = pcall(function()
		local m = Instance.new("ModuleScript")
		m.Source = "return function(...)\n" .. s.Source .. "\nend"
		m.Parent = SS
		local f = require(m)
		m:Destroy()
		return f
	end)
	return ok, err
end
for _, raiz in { SS, RS, SSS, SP } do
	for _, s in raiz:GetDescendants() do
		if s:IsA("LuaSourceContainer") then
			local ok, err = compila(s)
			check(ok, "compila " .. s:GetFullName() .. (ok and "" or (": " .. tostring(err))))
		end
	end
end

-- 2. the map (the Bootstrap may have built it already)
local bootstrapRodou = RS:FindFirstChild("CarAction") ~= nil
print("Bootstrap rodou sozinho:", bootstrapRodou)
local MapBuilder = require(SS.Modules.MapBuilder)
local mapa = workspace:FindFirstChild("PortoSolaris") or MapBuilder.build()
local n = 0
for _, d in mapa:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
check(n > 1000, "o mapa tem " .. n .. " peças")
for _, nome in { "Ground", "Roads", "City", "Port", "Beach", "CarMeet", "Signals" } do
	check(mapa:FindFirstChild(nome) ~= nil, "o mapa tem " .. nome)
end
local spawn = mapa:FindFirstChild("Spawn", true)
check(spawn and spawn:IsA("SpawnLocation"), "tem o ponto de nascimento")

-- 3. every car is built and drives forward on the meet lot
local CarBuilder = require(SS.Modules.CarBuilder)
local Catalog = require(RS.Shared.CarCatalog)
local function chao(pos)
	local hit = workspace:Raycast(pos + Vector3.new(0, 60, 0), Vector3.new(0, -200, 0))
	return hit and hit.Position.Y or 0
end
for _, def in Catalog.list do
	local base = Vector3.new(-265, 0, 170)
	local at = Vector3.new(base.X, chao(base) + 2.4, base.Z)
	local cf = CFrame.lookAt(at, at + Vector3.new(1, 0, 0))
	local ok, model, seat = pcall(CarBuilder.build, def, cf, { body = 2 })
	check(ok and model and seat, def.id .. " é montado")
	if ok and model then
		model.Parent = workspace
		task.wait(1.5) -- settle on the wheels
		local p0 = seat.Position
		local motores = {}
		for _, c in model.Drive:GetChildren() do
			if c:IsA("HingeConstraint") and c.ActuatorType == Enum.ActuatorType.Motor then table.insert(motores, c) end
		end
		for _, m in motores do
			m.AngularVelocity = -1 * 60 / 1.4 -- the DriveController's FORWARD_SIGN, 60 studs/s
			m.MotorMaxTorque = def.torque
		end
		task.wait(2)
		local anda = (seat.Position - p0):Dot(cf.LookVector)
		check(#motores == 4, def.id .. ": 4 rodas com motor")
		check(anda > 20, def.id .. " anda para a FRENTE com o acelerador (" .. math.floor(anda) .. " studs em 2 s)")
		check(seat.CFrame.UpVector.Y > 0.8, def.id .. " continua em pé (não capotou)")
		check(model.Hood.Color == Color3.fromRGB(0, 160, 255), def.id .. " pintado com a cor escolhida (Azul Marlin)")
		model:Destroy()
	end
end

-- 4. shop rules with a test session (nothing is saved)
local PD = require(SS.Modules.PlayerData)
local Shop = require(SS.Modules.ShopService)
local teste = { UserId = -1, Name = "Teste" }
PD.setSession(teste, { money = 2500, owned = { solaris_gt = true }, selected = "solaris_gt", custom = {} })
local ok, msg = Shop.buy(teste, "marlin_rs")
check(not ok and msg == "Dinheiro insuficiente.", "sem dinheiro não compra")
PD.get(teste).money = 20000
ok = Shop.buy(teste, "marlin_rs")
check(ok and PD.get(teste).money == 2000 and PD.get(teste).owned.marlin_rs, "compra o Marlin RS por 18.000")
check(not Shop.buy(teste, "marlin_rs"), "não compra o mesmo carro duas vezes")
check(Shop.select(teste, "marlin_rs") and PD.get(teste).selected == "marlin_rs", "seleciona o carro comprado")
check(not Shop.select(teste, "corvo_gtr"), "não seleciona carro que não tem")
ok = Shop.paint(teste, "marlin_rs", "body", 3)
check(ok and PD.get(teste).money == 1500, "pinta a carroceria por 500")
check(not Shop.paint(teste, "marlin_rs", "body", 3), "não cobra de novo a mesma cor")
check(not Shop.paint(teste, "marlin_rs", "teto", 1) and not Shop.paint(teste, "marlin_rs", "body", 99), "recusa peça ou cor inválida")
check(not Shop.buy(teste, "carro_inexistente") and not Shop.buy(teste, 123), "recusa carro inválido")
PD.setSession(teste, nil)

print(falhas == 0 and "TUDO OK" or (falhas .. " FALHAS"))
return falhas
