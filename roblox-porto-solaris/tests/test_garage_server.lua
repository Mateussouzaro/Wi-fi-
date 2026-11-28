-- runs after Server.lua (elevator prompts, free-space counter, gates and the elevator cabin data)
local fails, n = 0, 0
local function check(c, m) n = n + 1 if not c then fails = fails + 1 print("FAIL: " .. m) end end
local V = Vector3.new
local g = workspace:FindFirstChild("Mapa"):FindFirstChild("EstacionamentoKowloon")
check(g ~= nil, "garage model exists")
local prompts = {}
for _, d in ipairs(g:GetDescendants()) do if d.ClassName == "ProximityPrompt" then table.insert(prompts, d) end end
check(#prompts == 8, "2 elevator buttons per floor: " .. #prompts)
local plr = Instance.new("Player") plr.Name = "G" plr.UserId = 9
local char = Instance.new("Model", workspace) char.Name = "G"
local hum = Instance.new("Humanoid", char) hum.Name = "Humanoid" hum.Health = 100
local hrp = Instance.new("Part", char) hrp.Name = "HumanoidRootPart" hrp.Size = V(2, 2, 1) hrp.CFrame = CFrame.new(-638, 3.5, 1100)
char.PrimaryPart = hrp
plr.Character = char
local toRoof
for _, p in ipairs(prompts) do if p.ActionText:find("TERRAÇO") and p.ObjectText:find("TÉRREO") then toRoof = p end end
check(toRoof ~= nil, "ground floor has 'Ir ao TERRAÇO'")
FIRE(toRoof.Triggered, plr)
check(math.abs(hrp.Position.Y - (42 + 3.2)) < 0.01 and math.abs(hrp.Position.X - (-635)) < 0.01 and math.abs(hrp.Position.Z - 1100) < 0.01, "teleported onto the roof next to the elevator: " .. tostring(hrp.Position))
check(hrp.CFrame.LookVector.X > 0.99, "facing into the roof")
-- someone sitting in a car is not teleported
hum.SeatPart = Instance.new("VehicleSeat")
local down
for _, p in ipairs(prompts) do if p.ActionText:find("TÉRREO") and p.ObjectText:find("TERRAÇO") then down = p end end
FIRE(down.Triggered, plr)
check(hrp.Position.Y > 40, "not while seated")
-- gates and the cabin carry what the client needs
local gates, cab = 0, nil
for _, d in ipairs(g:GetDescendants()) do
	if d.Name == "Cancela" then
		gates = gates + 1
		check(d:GetAttribute("Pivo") ~= nil and d:FindFirstChild("Braco") ~= nil and d:GetAttribute("Centro") ~= nil, "gate attributes")
	elseif d.Name == "CabineElevador" then cab = d end
end
check(gates == 2, "entry and exit gates")
check(cab and cab.PrimaryPart and cab:GetAttribute("Niveis") == "0.3,14,28,42" and cab:GetAttribute("Base") ~= nil, "elevator cabin")
-- free spaces counter shows 128 minus the parked cars
local txt
for _, d in ipairs(g:GetDescendants()) do if d.ClassName == "TextLabel" and tostring(d.Text):find("VAGAS LIVRES") then txt = d.Text end end
local free = tonumber(txt and txt:match(">(%d+)<"))
check(free and free < 128 and free >= 100, "free spaces shown: " .. tostring(txt))
-- the bridge and the island exist, and traffic crosses the bridge with heights
local tr = workspace:FindFirstChild("Transito")
local bridgeCars, walkers, birds = 0, 0, 0
for _, m in ipairs(tr:GetChildren()) do
	local r = m:GetAttribute("Rota") or ""
	if r:find(",18%.00") then bridgeCars = bridgeCars + 1 end
	if m:GetAttribute("Anda") then walkers = walkers + 1 end
	if m:GetAttribute("Voa") then birds = birds + 1 end
end
check(bridgeCars == 8, "8 vehicles cross the bridge (3D route on the deck at y=18): " .. bridgeCars)
check(walkers >= 30 and birds >= 10, "pedestrians and seagulls: " .. walkers .. " " .. birds)
-- the whole map was built: no section reported an error
local buildErrors = {}
for _, w in ipairs(WARNINGS) do if w:find("erro ao montar") then table.insert(buildErrors, w) end end
check(#buildErrors == 0, "every map section built without errors: " .. table.concat(buildErrors, " | "))
print(string.format("garage: %d checks, %d failed", n, fails))
