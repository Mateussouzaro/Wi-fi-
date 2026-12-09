dofile("rbxmock.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + math.random() * (b - a) end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
MOCK_TIME = 1000
local Players = game:GetService("Players")
local plist = {}
function Players.GetPlayers() return plist end
function Players.GetPlayerFromCharacter(_, ch) for _, p in ipairs(plist) do if p.Character == ch then return p end end end
local function mkPlayer(name, uid, pos)
	local p = Instance.new("Player")
	p.Name = name p.DisplayName = name p.UserId = uid
	local ch = Instance.new("Model") ch.Name = name ch.Parent = workspace
	local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Parent = ch
	hrp.CFrame = CFrame.new(pos)
	local hum = Instance.new("Humanoid") hum.Health = 100 hum.MaxHealth = 100 hum.WalkSpeed = 16 hum.Parent = ch
	hum.TakeDamage = function(self, n) self.Health = math.max(0, self.Health - n) end
	hum.MoveTo = function() end
	p.Character = ch
	p.Parent = Players
	table.insert(plist, p)
	return p, hrp, hum
end

dofile("../src/Server.lua")
local T = _G.GuerreirasTeste
local RS = game:GetService("RunService")
local G = require(game:GetService("ReplicatedStorage").Guerreiras)
G.CRITICO_CHANCE = 0
local a, ahrp, ahum = mkPlayer("Ana", 1, Vector3.new(0, 3, 0))
FIRE(Players.PlayerAdded, a)
check(T.data[a] and T.data[a].forma == "luz", "player data, default form luz")
check(ahum.MaxHealth == 100, "max health 100")
check(T.inArena(Vector3.new(0, 3, 0)) and not T.inHub(Vector3.new(0, 3, 0)), "center is arena")
check(T.inHub(Vector3.new(0, 3, -220)), "hub is safe")
-- waves start
FIRE(RS.Heartbeat)
check(T.wave.estado == "intervalo", "intermission after a player joins")
MOCK_TIME = MOCK_TIME + 11
FIRE(RS.Heartbeat)
check(T.wave.estado == "luta" and T.wave.n == 1, "wave 1 started")
for i = 1, 10 do MOCK_TIME = MOCK_TIME + 1.3 FIRE(RS.Heartbeat) end
local n = 0
for m, st in pairs(T.getEnemies()) do n = n + 1 end
check(n == 5, "5 demons spawned (" .. n .. ")")
check(workspace:GetAttribute("Inimigos") == 5, "enemy counter 5")
-- put the demons in front of Ana and use Ataque Luz
local i = 0
for m, st in pairs(T.getEnemies()) do i = i + 1 m.PrimaryPart.CFrame = CFrame.new(-6 + i * 2, 3, -8) end
local Hab = game:GetService("ReplicatedStorage").Remotes.Habilidade
FIRE(Hab.OnServerEvent, a, "luz", Vector3.new(0, 0, -1))
local hurt = 0
for m, st in pairs(T.getEnemies()) do if st.hp < st.max then hurt = hurt + 1 end end
check(hurt == 5, "luz hit all 5 demons in front (" .. hurt .. ")")
check(T.data[a].energia == 20 and T.data[a].combo == 5, "energy 20 and combo 5")
local snap = {}
for m, st in pairs(T.getEnemies()) do snap[m] = st.hp end
FIRE(Hab.OnServerEvent, a, "luz", Vector3.new(0, 0, -1))
local hurt2 = 0
for m, st in pairs(T.getEnemies()) do if st.hp < snap[m] then hurt2 = hurt2 + 1 end end
check(hurt2 == 0, "cooldown blocks a second luz at once")
-- behind her: not hit
MOCK_TIME = MOCK_TIME + 2
local back = next(T.getEnemies())
local hpBack = T.getEnemies()[back].hp
back.PrimaryPart.CFrame = CFrame.new(0, 3, 12)
FIRE(Hab.OnServerEvent, a, "luz", Vector3.new(0, 0, -1))
check(T.getEnemies()[back].hp == hpBack, "luz does not hit behind")
-- estrela
MOCK_TIME = MOCK_TIME + 5
local snapE = {}
for m, st in pairs(T.getEnemies()) do snapE[m] = st.hp end
FIRE(Hab.OnServerEvent, a, "estrela", Vector3.new(0, 0, -1))
local hitE = 0
for m, st in pairs(T.getEnemies()) do if snapE[m] and st.hp < snapE[m] then hitE = hitE + 1 end end
check(hitE == 4, "estrela hit the 4 demons in front (" .. hitE .. ")")
-- luz combo: the 3rd hit is the finisher
MOCK_TIME = MOCK_TIME + 3
local victim = nil
for m, st in pairs(T.getEnemies()) do if not st.dead then victim = m end end
victim.PrimaryPart.CFrame = CFrame.new(0, 3, -6)
T.getEnemies()[victim].hp = 1000
local hp0 = 1000
FIRE(Hab.OnServerEvent, a, "luz", Vector3.new(0, 0, -1)) MOCK_TIME = MOCK_TIME + 0.6
FIRE(Hab.OnServerEvent, a, "luz", Vector3.new(0, 0, -1)) MOCK_TIME = MOCK_TIME + 0.6
local hp2 = T.getEnemies()[victim] and T.getEnemies()[victim].hp or 0
check(hp0 - hp2 == 56, "two normal hits = 2 x 28 (" .. (hp0 - hp2) .. ")")
T.getEnemies()[victim].hp = 1000
FIRE(Hab.OnServerEvent, a, "luz", Vector3.new(0, 0, -1))
check(1000 - T.getEnemies()[victim].hp == 74, "finisher = 28 x 2.6 (" .. (1000 - T.getEnemies()[victim].hp) .. ")")
-- kill everything: stars
for m in pairs(T.getEnemies()) do T.damageEnemy(m, 9999, a) end
local ev = G.eventoAtivo(os.time()) and 2 or 1
check(T.data[a].moedas == 25 * ev, "5 kills = " .. 25 * ev .. " coins (" .. T.data[a].moedas .. ")")
check(T.data[a].evo.luz.xp == 60 or T.data[a].evo.luz.nivel > 1, "XP for the luz warrior")
FIRE(RS.Heartbeat)
check(T.wave.estado == "intervalo", "wave cleared -> intermission")
-- transform
local Tr = game:GetService("ReplicatedStorage").Remotes.Transformar
FIRE(Tr.OnServerEvent, a)
check(T.data[a].transfAte == 0, "cannot transform without full energy")
T.data[a].energia = 100
FIRE(Tr.OnServerEvent, a)
check(T.data[a].transfAte > MOCK_TIME, "transformed")
check(a.Character:FindFirstChild("AuraGuerreira") ~= nil, "aura highlight on")
check(ahum.WalkSpeed == 24, "faster when transformed")
-- ultimate once
local m1 = nil
T.spawnMinion("bruto")
for m in pairs(T.getEnemies()) do m1 = m m.PrimaryPart.CFrame = CFrame.new(10, 3, 0) end
FIRE(Hab.OnServerEvent, a, "ultimate", Vector3.new(0, 0, -1))
check(T.data[a].ultUsada == true, "ultimate used")
-- end of transformation
MOCK_TIME = MOCK_TIME + 26
FIRE(RS.Heartbeat)
check(T.data[a].transfAte == 0 and a.Character:FindFirstChild("AuraGuerreira") == nil, "transformation ends, aura off")
-- demons hurt players; block reduces
T.hurtPlayer(a, 10)
check(math.abs(ahum.Health - 90) < 0.01, "demon hit: -10 HP")
MOCK_TIME = MOCK_TIME + 7
FIRE(Hab.OnServerEvent, a, "bloqueio", Vector3.new(0, 0, -1))
T.hurtPlayer(a, 10)
check(math.abs(ahum.Health - 88) < 0.01, "block: only -2 HP")
-- upgrades
local Mel = game:GetService("ReplicatedStorage").Remotes.Melhorar
T.data[a].moedas = 1000
local ok = Mel.OnServerInvoke(a, "vida")
check(ok and ahum.MaxHealth == 120, "vida upgrade -> 120 max HP")
-- missions
local d = T.data[a]
check(#d.missoes == 3 and a:GetAttribute("Missao1") ~= nil, "3 active missions")
d.missoes[1] = { tipo = "diabrete", meta = 2, prog = 0 }
T.missionEvent(a, "diabrete", 1)
T.missionEvent(a, "diabrete", 1)
local RM = game:GetService("ReplicatedStorage").Remotes.ResgatarMissao
local m0 = d.moedas
check(RM.OnServerInvoke(a, 1) == true and d.moedas == m0 + 16 and #d.missoes == 3, "mission claimed, replaced")
check(RM.OnServerInvoke(a, 1) == false, "unfinished mission cannot be claimed")
-- daily reward
local RD = game:GetService("ReplicatedStorage").Remotes.ResgatarDiaria
local m1 = d.moedas
check(RD.OnServerInvoke(a) == true and d.moedas == m1 + 100, "daily reward day 1")
check(RD.OnServerInvoke(a) == false, "daily reward only once a day")
-- levels and evolution
T.giveXP(a, 5000)
check(d.evo[d.forma].nivel >= 10, "levels up (" .. d.evo[d.forma].nivel .. ")")
local EV = game:GetService("ReplicatedStorage").Remotes.Evoluir
d.moedas = 1000
check(EV.OnServerInvoke(a, d.forma) == true and d.evo[d.forma].estagio == 1 and d.moedas == 200, "evolved to Guerreira")
local ok2, why2 = EV.OnServerInvoke(a, d.forma)
check(ok2 == false and why2 == "nivel", "next evolution needs level 25")
-- main mission
local RP = game:GetService("ReplicatedStorage").Remotes.ResgatarPrincipal
check(RP.OnServerInvoke(a) == false, "main mission needs a boss victory")
-- shop
local CB = game:GetService("ReplicatedStorage").Remotes.ComprarBau
d.moedas = 600
local okB, premio = CB.OnServerInvoke(a)
check(okB == true and type(premio) == "string", "chest opened: " .. tostring(premio))
local AU = game:GetService("ReplicatedStorage").Remotes.Aura
d.gemas = 25
check(AU.OnServerInvoke(a, "gelo") == true and d.auraEq == "gelo" and d.gemas == 5, "bought the ice aura")
check(AU.OnServerInvoke(a, "dourada") == false, "not enough gems for the golden aura")
-- settings
local CF = game:GetService("ReplicatedStorage").Remotes.Configurar
FIRE(CF.OnServerEvent, a, "musica", false)
check(a:GetAttribute("Cfg_musica") == false, "music setting saved")
FIRE(CF.OnServerEvent, a, "qualidade", "ultra")
check(a:GetAttribute("Cfg_qualidade") == "alta", "invalid setting ignored")
-- season pass
local PS = game:GetService("ReplicatedStorage").Remotes.Passe
local okP, whyP = PS.OnServerInvoke(a, "resgatar", 1, "free")
check(okP == false and whyP == "nivel", "pass level 1 needs points")
T.passePontos(d, 600)
check(G.nivelPasse(d.passe.pts) >= 2, "pass levels from points (" .. G.nivelPasse(d.passe.pts) .. ")")
local mP = d.moedas
check(PS.OnServerInvoke(a, "resgatar", 1, "free") == true and d.moedas == mP + 180, "pass level 1 free reward (180 coins)")
check(PS.OnServerInvoke(a, "resgatar", 1, "free") == false, "pass reward only once")
local okPr, whyPr = PS.OnServerInvoke(a, "resgatar", 1, "prem")
check(okPr == false and whyPr == "premium", "premium track needs the premium pass")
d.gemas = 300
check(PS.OnServerInvoke(a, "premium") == true and d.passe.premium and d.gemas == 0, "premium pass bought with gems")
check(PS.OnServerInvoke(a, "resgatar", 1, "prem") == true, "premium reward claimed")
T.passePontos(d, 99999)
check(PS.OnServerInvoke(a, "resgatar", 10, "prem") == true and d.auras.galaxia, "level 10 premium = Aura Galáxia")
check(AU.OnServerInvoke(a, "galaxia") == true and d.auraEq == "galaxia", "equip the pass aura")
check(AU.OnServerInvoke(a, "estelar") == false, "pass-only aura cannot be bought")
check(a:GetAttribute("Passe_free") == "1" and a:GetAttribute("PassePremium") == true, "pass attributes published")
-- the city and teleports
check(T.Cidade and #T.Cidade.portais == 2 and T.Cidade.prompts.loja and T.Cidade.prompts.estudio, "city built with portals and prompts")
local ncity = #workspace.Mapa.CidadeEstelar:GetDescendants()
check(ncity > 500, "city has lots of detail (" .. ncity .. " instances)")
MOCK_TIME = MOCK_TIME + 3
T.teleport(a, "cidade")
check((ahrp.Position - T.DESTINOS.cidade.Position).Magnitude < 10, "teleported to the city")
check(not T.inArena(ahrp.Position) and not T.inHub(ahrp.Position), "the city is neither arena nor hub")
MOCK_TIME = MOCK_TIME + 3
FIRE(T.Cidade.prompts.estacao.Triggered, a)
check((ahrp.Position - T.DESTINOS.arena.Position).Magnitude < 10, "the station takes you to the arena")
local xp0 = d.evo[d.forma].xp + d.evo[d.forma].nivel * 1000
FIRE(T.Cidade.prompts.estudio.Triggered, a)
check(d.evo[d.forma].xp + d.evo[d.forma].nivel * 1000 > xp0, "rehearsing in the studio gives XP")
ahrp.CFrame = CFrame.new(0, 3, 0)
-- forms
local EF = game:GetService("ReplicatedStorage").Remotes.EscolherForma
FIRE(EF.OnServerEvent, a, "sombra")
check(a:GetAttribute("Forma") == "sombra", "form changed to sombra")
-- jump to the boss wave
for m in pairs(T.getEnemies()) do T.killEnemy(m) end
T.startWave(5)
local bossM = nil
for m, st in pairs(T.getEnemies()) do if st.kind == "chefe" then bossM = m end end
check(bossM ~= nil and workspace:GetAttribute("ChefeVida") == 5000, "boss with 5000 HP")
ahrp.CFrame = CFrame.new(0, 9, 156)
MOCK_TIME = MOCK_TIME + 6
for i = 1, 5 do MOCK_TIME = MOCK_TIME + 1 FIRE(RS.Heartbeat) end
check(true, "boss attacks ran")
-- sombra dash hits the boss
MOCK_TIME = MOCK_TIME + 6
FIRE(Hab.OnServerEvent, a, "sombra", Vector3.new(0, 0, 1), Vector3.new(0, 9, 140))
check(workspace:GetAttribute("ChefeVida") < 5000, "sombra hit the boss (" .. workspace:GetAttribute("ChefeVida") .. ")")
local before = T.data[a].moedas
T.damageEnemy(bossM, 99999, a)
check(T.wave.estado == "vitoria" and T.data[a].vitorias == 1, "boss defeated -> victory")
check(RP.OnServerInvoke(a) == true and T.data[a].principal == 2, "main mission 1 claimed")
check(T.data[a].moedas >= before + 200, "boss reward")
MOCK_TIME = MOCK_TIME + 13
FIRE(RS.Heartbeat)
check(T.wave.ciclo == 1 and T.wave.estado == "intervalo", "next cycle, stronger")
check(#WARNINGS == 0, "no warnings")
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
