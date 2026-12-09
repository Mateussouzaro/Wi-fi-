dofile("rbxmock.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
Random = { new = function() return { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
local CLOCK = 1000
os.clock = function() return CLOCK end
MOCK_TIME = 5000
local Players = game:GetService("Players")
local plist = {}
function Players.GetPlayers() return plist end
function Players.GetPlayerFromCharacter(_, ch) for _, p in ipairs(plist) do if p.Character == ch then return p end end end
local function mkPlayer(name, uid)
	local p = Instance.new("Player")
	p.Name = name p.DisplayName = name p.UserId = uid
	local bp = Instance.new("Backpack") bp.Parent = p
	local ch = Instance.new("Model") ch.Name = name ch.Parent = workspace
	local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Parent = ch
	local hum = Instance.new("Humanoid") hum.Health = 100 hum.WalkSpeed = 16 hum.Parent = ch
	p.Character = ch
	p.Parent = Players
	table.insert(plist, p)
	return p, hrp, hum
end
dofile("../src/Server.lua")
local T = _G.RoubeTeste
check(#T.bases == 8, "8 bases built")
local a, ahrp, ahum = mkPlayer("Ana", 1)
local b, bhrp, bhum = mkPlayer("Bia", 2)
FIRE(Players.PlayerAdded, a)
FIRE(Players.PlayerAdded, b)
check(a:GetAttribute("Base") == 1 and b:GetAttribute("Base") == 2, "each player got a base")
check(T.data[a].money == 100, "start money 100")
-- runway spawn + walking
local RS = game:GetService("RunService")
FIRE(RS.Heartbeat)
local key = next(T.walking)
check(key ~= nil, "an idol is walking on the runway")
local w = T.walking[key]
-- make it affordable: force the cheapest idol
w.id = "mina" w.mut = ""
MOCK_TIME = MOCK_TIME + 10
local pos = T.runwayPos(w, MOCK_TIME)
ahrp.CFrame = CFrame.new(pos.X + 9, 3, pos.Z)
local Comprar = game:GetService("ReplicatedStorage").Remotes.Comprar
FIRE(Comprar.OnServerEvent, a, key)
check(T.walking[key] == nil, "bought idol left the runway")
check(next(T.indo) ~= nil and T.bases[1].reserved[1], "bought idol walks home, slot 1 reserved")
check(T.freeSlot(T.bases[1]) == 2, "next free slot is 2 while walking")
MOCK_TIME = MOCK_TIME + 3 FIRE(RS.Heartbeat)
check(T.bases[1].idols[1] == nil, "not arrived after 3 s")
MOCK_TIME = MOCK_TIME + 30 FIRE(RS.Heartbeat)
check(next(T.indo) == nil, "arrived")
check(T.bases[1].idols[1] and T.bases[1].idols[1].id == "mina", "bought idol is on slot 1 of base 1")
check(T.data[a].money == 75, "money paid (100 - 25)")
check(a:GetAttribute("Renda") == 1, "income attribute 1/s")
local m = T.bases[1].idols[1].model
check(m.Parent == T.bases[1].model, "idol model parented to the base")
local piv = m:GetAttribute("Pivo")
check(piv ~= nil, "Pivo attribute set")
-- facing the entrance (frame -X): base 1 is west, so toward +X world
local look = piv.LookVector
check(look.X > 0.9, "idol on base 1 faces the runway (look " .. tostring(look) .. ")")
-- far away buy refused
local key2 = T.spawnIdol()
T.walking[key2].id = "mina"
ahrp.CFrame = CFrame.new(80, 3, 0)
FIRE(Comprar.OnServerEvent, a, key2)
check(T.walking[key2] ~= nil, "buy refused when far from the idol")
-- income
for i = 1, 5 do CLOCK = CLOCK + 1 MOCK_TIME = MOCK_TIME + 1 FIRE(RS.Heartbeat) end
check(T.bases[1].cash >= 5, "base accumulated cash: " .. T.bases[1].cash)
FIRE(T.bases[1].collect.Touched, ahrp)
check(T.bases[1].cash == 0 and T.data[a].money >= 80, "collected cash -> money " .. T.data[a].money)
-- steal: Bia steals from Ana
local root = m.PrimaryPart
local steal = root:FindFirstChild("Roubar")
check(steal ~= nil, "Roubar prompt exists")
bhrp.CFrame = root.CFrame * CFrame.new(0, 0, -3)
FIRE(steal.Triggered, a) -- owner cannot steal
check(T.carrying[a] == nil, "owner cannot steal own idol")
FIRE(steal.Triggered, b)
check(T.carrying[b] ~= nil, "Bia is carrying the idol")
check(b:GetAttribute("Carregando") == "mina", "Carregando attribute")
check(T.bases[1].idols[1] == nil and T.freeSlot(T.bases[1]) == 2, "slot 1 reserved while carried")
-- lightstick hit by Ana returns it
ahrp.CFrame = CFrame.lookAt(bhrp.Position + Vector3.new(0, 0, 4), bhrp.Position)
T.hit(a)
check(T.carrying[b] == nil, "hit makes the thief drop the idol")
check(T.bases[1].idols[1] and T.bases[1].idols[1].id == "mina", "idol back on Ana's slot 1")
-- steal again and deliver
CLOCK = CLOCK + 2
steal = T.bases[1].idols[1].model.PrimaryPart:FindFirstChild("Roubar")
bhrp.CFrame = T.bases[1].idols[1].model.PrimaryPart.CFrame * CFrame.new(0, 0, -3)
FIRE(steal.Triggered, b)
check(T.carrying[b] ~= nil, "Bia steals again")
bhrp.CFrame = T.bases[2].cf * CFrame.new(10, 3, 0)
FIRE(RS.Heartbeat)
check(T.carrying[b] == nil and T.bases[2].idols[1] and T.bases[2].idols[1].id == "mina", "delivered to Bia's base")
check(T.data[b].steals == 1, "steal counted")
check(T.bases[1].idols[1] == nil and T.freeSlot(T.bases[1]) == 1, "Ana's slot freed")
-- sell
local sell = T.bases[2].idols[1].model.PrimaryPart:FindFirstChild("Vender")
local before = T.data[b].money
FIRE(sell.Triggered, a)
check(T.bases[2].idols[1] ~= nil, "others cannot sell")
FIRE(sell.Triggered, b)
check(T.bases[2].idols[1] == nil and T.data[b].money == before + 12, "sold for half price")
-- lock
FIRE(T.bases[1].lockPad.Touched, ahrp)
check(T.bases[1].laser.CanCollide == true, "base locked")
MOCK_TIME = MOCK_TIME + 61 CLOCK = CLOCK + 1
FIRE(RS.Heartbeat)
check(T.bases[1].laser.CanCollide == false, "lock expires")
-- rebirth
local Ren = game:GetService("ReplicatedStorage").Remotes.Renascer
local ok, why = Ren.OnServerInvoke(a)
check(ok == false and why == "dinheiro", "rebirth refused without money")
T.data[a].money = 2e6
ok = Ren.OnServerInvoke(a)
check(ok == true and T.data[a].reb == 1 and T.data[a].money == 0, "rebirth works")
-- speed shop
local Mel = game:GetService("ReplicatedStorage").Remotes.Melhorar
T.data[a].money = 299
ok, why = Mel.OnServerInvoke(a)
check(ok == false and why == "dinheiro", "speed refused without money")
T.data[a].money = 1e9
ok = Mel.OnServerInvoke(a)
check(ok == true and T.data[a].vel == 1 and ahum.WalkSpeed == 18, "speed level 1 -> WalkSpeed 18")
for i = 1, 10 do Mel.OnServerInvoke(a) end
check(T.data[a].vel == 7 and ahum.WalkSpeed == 30, "speed capped at level 7 (30)")
-- show
MOCK_TIME = MOCK_TIME + 500
FIRE(RS.Heartbeat)
check((workspace:GetAttribute("ShowAte") or 0) > MOCK_TIME, "light show started")
-- runway cleanup
local n = 0 for _ in pairs(T.walking) do n = n + 1 end
MOCK_TIME = MOCK_TIME + 100
FIRE(RS.Heartbeat)
local n2 = 0 for k2, w2 in pairs(T.walking) do n2 = n2 + 1 end
check(n2 <= 1, "old runway idols removed (" .. n .. " -> " .. n2 .. ")")
-- leave
FIRE(Players.PlayerRemoving, b)
check(T.bases[2].owner == nil, "base freed on leave")
check(#WARNINGS == 0, "no warnings")
-- all idols build
local Idols = require(game:GetService("ReplicatedStorage").Idols)
for _, d in ipairs(Idols.LISTA) do for _, mu in ipairs(Idols.MUTACOES) do assert(Idols.construir(d.id, mu.id), d.id) end end
check(true, "all 25 idols x 4 mutations build")
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
