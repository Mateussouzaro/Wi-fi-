dofile("rbxmock.lua")
math.randomseed(7) -- the same draws every run (craques found, walker phases)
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
w.id = "banana" w.mut = ""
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
check(T.bases[1].idols[1] and T.bases[1].idols[1].id == "banana", "bought idol is on slot 1 of base 1")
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
T.walking[key2].id = "banana"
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
check(b:GetAttribute("Carregando") == "banana", "Carregando attribute")
check(T.bases[1].idols[1] == nil and T.freeSlot(T.bases[1]) == 2, "slot 1 reserved while carried")
-- lightstick hit by Ana returns it
ahrp.CFrame = CFrame.lookAt(bhrp.Position + Vector3.new(0, 0, 4), bhrp.Position)
T.hit(a)
check(T.carrying[b] == nil, "hit makes the thief drop the idol")
check(T.bases[1].idols[1] and T.bases[1].idols[1].id == "banana", "idol back on Ana's slot 1")
-- steal again and deliver
CLOCK = CLOCK + 2
steal = T.bases[1].idols[1].model.PrimaryPart:FindFirstChild("Roubar")
bhrp.CFrame = T.bases[1].idols[1].model.PrimaryPart.CFrame * CFrame.new(0, 0, -3)
FIRE(steal.Triggered, b)
check(T.carrying[b] ~= nil, "Bia steals again")
bhrp.CFrame = T.bases[2].cf * CFrame.new(10, 3, 0)
FIRE(RS.Heartbeat)
check(T.carrying[b] == nil and T.bases[2].idols[1] and T.bases[2].idols[1].id == "banana", "delivered to Bia's base")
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
-- ---------------------------------------------------------------- the kick (Campo do Chute)
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local Ch = T.Chute
	local d = T.data[a]
	ahrp.CFrame = CFrame.new(T.PENALTI + Vector3.new(0, 3, -6))
	-- the bar goes up and down: 0 at the start, 1 at half the period
	check(Cq.barra(0) == 0 and math.abs(Cq.barra(Cq.BARRA_PERIODO / 2) - 1) < 1e-6 and select(1, Cq.qualidade(0.95)) == "PERFEITO!", "power bar and grades")
	-- far from the penalty spot: no kick
	local volta = ahrp.CFrame
	ahrp.CFrame = CFrame.new(0, 3, 0)
	check(Ch.OnServerInvoke(a, "iniciar") == nil, "no kick far from the penalty spot")
	ahrp.CFrame = volta
	-- a perfect kick (stopped at the top of the bar)
	for k = 1, Cq.MAX_SLOTS or 12 do if T.bases[1].idols[k] then T.bases[1].idols[k].model:Destroy() T.bases[1].idols[k] = nil end end
	T.ultimoChute[a] = nil
	local animado = nil
	T.ChuteAnim.FireAllClients = function(_, quem) animado = quem end
	local t0 = Ch.OnServerInvoke(a, "iniciar")
	check(type(t0) == "number", "the bar starts (server time)")
	MOCK_TIME = MOCK_TIME + Cq.BARRA_PERIODO / 2
	local r = Ch.OnServerInvoke(a, "soltar", t0 + Cq.BARRA_PERIODO / 2)
	check(r and r.nota == "PERFEITO!" and math.abs(r.dist - Cq.distanciaBase(d.forca, d.reb) * 1.25) < 0.01, "PERFEITO: 125% of the kick strength (" .. tostring(r and math.floor(r.dist)) .. " m)")
	check(r and Cq.POR_ID[r.id] and r.destino == "base" and T.bases[1].idols[1] and T.bases[1].idols[1].id == r.id, "the craque found goes to the base: " .. tostring(r and r.id))
	check(d.chutes == 1 and a:GetAttribute("Chutes") == 1, "kicks are counted")
	check(animado == a, "every player is told to play the kicker's kick animation")
	-- the cooldown
	check(Ch.OnServerInvoke(a, "iniciar") == nil, "a new kick waits " .. Cq.CHUTE_CD .. " s")
	MOCK_TIME = MOCK_TIME + Cq.CHUTE_CD + 0.1
	local t1 = Ch.OnServerInvoke(a, "iniciar")
	MOCK_TIME = MOCK_TIME + 0.1
	local r2 = Ch.OnServerInvoke(a, "soltar", t1 + 0.1)
	check(r2 and r2.nota == "FRACO" and r2.zona == "varzea", "stopped low: FRACO, the ball stays in the Várzea")
	-- a time from the future or before the start is not believed
	MOCK_TIME = MOCK_TIME + Cq.CHUTE_CD + 0.1
	local t2 = Ch.OnServerInvoke(a, "iniciar")
	MOCK_TIME = MOCK_TIME + 0.2
	local r3 = Ch.OnServerInvoke(a, "soltar", t2 + 999)
	check(r3 and math.abs(r3.v - Cq.barra(0.2)) < 1e-6, "a forged stop time is replaced by the server's")
	-- upgrades: kick strength and luck
	d.money = 1e12
	local f0 = d.forca
	local Mel = game:GetService("ReplicatedStorage").Remotes.Melhorar
	check(Mel.OnServerInvoke(a, "forca") == true and d.forca == f0 + 1 and a:GetAttribute("Forca") == f0 + 1, "kick strength upgrade")
	check(Mel.OnServerInvoke(a, "sorte") == true and d.sorte == 1, "luck upgrade")
	-- far zones need strength; the farthest needs ~36 levels
	check(Cq.zonaEm(Cq.distanciaBase(0, 0)).id == "varzea" and Cq.zonaEm(Cq.distanciaBase(36, 0)).id == "vulcao", "Várzea at level 0, Vulcão around level 36")
	-- luck makes rare craques more likely (statistics over many draws)
	local function raros(sorte)
		local n, seed = 0, 1
		local function rng() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
		for _ = 1, 4000 do
			local id = Cq.sortearChute(rng, sorte)
			if Cq.RARIDADE[Cq.POR_ID[id].rar].ordem >= 4 then n = n + 1 end
		end
		return n
	end
	local r1, r10 = raros(1), raros(10)
	check(r10 > r1 * 2.5, "zone luck 10x gives many more Lendário+ (" .. r1 .. " -> " .. r10 .. " in 4000)")
	-- a full base: the craque found is sold
	for k = 1, 12 do if not T.bases[1].idols[k] then T.placeInSlot(T.bases[1], k, "banana", "") end end
	MOCK_TIME = MOCK_TIME + Cq.CHUTE_CD + 0.1
	local m0 = d.money
	local t3 = Ch.OnServerInvoke(a, "iniciar")
	local r4 = Ch.OnServerInvoke(a, "soltar", t3)
	check(r4 and r4.destino == "vendido" and d.money > m0, "a full base: the craque found is sold")
	d.money = 0
end
-- ---------------------------------------------------------------- daily missions
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local d = T.data[a]
	-- the same 3 different missions for everyone on a day, other ones on other days
	local um, dois = Cq.missoesDoDia(20400), Cq.missoesDoDia(20400)
	local iguais, distintas = true, (um[1].id ~= um[2].id and um[2].id ~= um[3].id and um[1].id ~= um[3].id)
	for i = 1, 3 do if um[i].id ~= dois[i].id or um[i].meta ~= dois[i].meta then iguais = false end end
	local conjuntos = {}
	for dia = 20400, 20429 do
		local l = Cq.missoesDoDia(dia)
		local nomes = {}
		for _, m in ipairs(l) do table.insert(nomes, m.id) end
		conjuntos[table.concat(nomes, ",")] = true
		if l[1].id == l[2].id or l[2].id == l[3].id or l[1].id == l[3].id then distintas = false end
	end
	local n = 0
	for _ in pairs(conjuntos) do n = n + 1 end
	check(iguais and distintas and n >= 8, "3 different missions a day, the same for everyone, varying by day (" .. n .. " sets in 30 days)")
	-- the attribute round trip
	local e = Cq.decodificarMissoes(Cq.codificarMissoes({ dia = 20400, prog = { 3, 0, 12 }, pego = { true, false, true } }))
	check(e and e.dia == 20400 and e.prog[3] == 12 and e.pego[1] and not e.pego[2] and e.pego[3], "missions attribute encodes and decodes")
	check(select(2, Cq.textoMissao("zona", 3, 2)) == "melhor: Praia" and Cq.fracaoMissao("zona", 3, 3) == 1 and Cq.fracaoMissao("raridade", 4, 3) == 0, "zone and rarity missions read their best value")
	-- a day whose missions include kicking
	local dia
	for x = 20400, 20500 do for _, m in ipairs(Cq.missoesDoDia(x)) do if m.id == "chutar" and not dia then dia = x end end end
	MOCK_TIME = Cq.fimDoDia(dia - 1) + 3600
	local avisos = {}
	local Av = game:GetService("ReplicatedStorage").Remotes.Aviso
	local fireAntes = Av.FireClient
	Av.FireClient = function(_, plr, msg) if plr == a then table.insert(avisos, msg) end end
	local lista = Cq.missoesDoDia(dia)
	local ic
	for i, m in ipairs(lista) do if m.id == "chutar" then ic = i end end
	local Mi = T.Missao
	local ok, why = Mi.OnServerInvoke(a, "pegar", ic)
	check(ok == false and why == "falta", "a mission not done yet cannot be claimed")
	-- a real kick counts, then the rest of the kicks
	for k = 1, 12 do if T.bases[1].idols[k] then T.bases[1].idols[k].model:Destroy() T.bases[1].idols[k] = nil end end
	T.ultimoChute[a] = nil
	local t0 = T.Chute.OnServerInvoke(a, "iniciar")
	T.Chute.OnServerInvoke(a, "soltar", t0)
	local m = Cq.decodificarMissoes(a:GetAttribute("Missoes"))
	check(m and m.dia == dia and m.prog[ic] == 1, "a kick advances today's kick mission (" .. tostring(m and m.prog[ic]) .. ")")
	for _ = 2, lista[ic].meta do T.avancarMissao(a, "chutar") end
	local completou = false
	for _, msg in ipairs(avisos) do if tostring(msg):find("Missão completa", 1, true) then completou = true end end
	check(completou, "the player is told when a mission is complete")
	d.money = 0
	local renda = a:GetAttribute("Renda") or 0
	local ok2, premio = Mi.OnServerInvoke(a, "pegar", ic)
	check(ok2 == true and premio == Cq.premioMissao("chutar", renda) and d.money == premio, "claiming pays the prize ($" .. tostring(premio) .. ")")
	local ok3, why3 = Mi.OnServerInvoke(a, "pegar", ic)
	check(ok3 == false and why3 == "pego", "a prize is paid only once")
	check(Mi.OnServerInvoke(a, "pegar", 9) == false and Mi.OnServerInvoke(a, "roubar", 1) == false, "bad requests are refused")
	-- "max" missions keep the best value of the day
	for i, ms in ipairs(lista) do
		if Cq.MISSAO[ms.id].tipo == "max" then
			T.avancarMissao(a, ms.id, 1)
			local antes = T.data[a].missoes.prog[i]
			T.avancarMissao(a, ms.id, 0)
			check(T.data[a].missoes.prog[i] == antes, "a " .. ms.id .. " mission does not go back")
		end
	end
	-- the other two: the third claim gives luck x2 for 10 minutes
	local todas
	for i, ms in ipairs(lista) do
		if i ~= ic then
			T.avancarMissao(a, ms.id, ms.meta)
			local okx, _, t = Mi.OnServerInvoke(a, "pegar", i)
			check(okx == true, "mission " .. ms.id .. " claimed")
			todas = t
		end
	end
	check(todas == true and math.abs((d.boostAte or 0) - (MOCK_TIME + Cq.BONUS_DURACAO)) < 1 and a:GetAttribute("SorteBoost") == d.boostAte, "all three: luck x" .. Cq.BONUS_SORTE .. " for " .. Cq.BONUS_DURACAO .. " s")
	MOCK_TIME = MOCK_TIME + Cq.CHUTE_CD + 1
	local t1 = T.Chute.OnServerInvoke(a, "iniciar")
	local r = T.Chute.OnServerInvoke(a, "soltar", t1)
	check(r and math.abs(r.sorte - Cq.ZONAS[1].sorte * Cq.sorteJogador(d.sorte) * Cq.BONUS_SORTE) < 1e-9, "the bonus doubles the luck of the kick")
	MOCK_TIME = MOCK_TIME + Cq.BONUS_DURACAO + 1 + Cq.CHUTE_CD
	local t2 = T.Chute.OnServerInvoke(a, "iniciar")
	local r2 = T.Chute.OnServerInvoke(a, "soltar", t2)
	check(r2 and math.abs(r2.sorte - Cq.ZONAS[1].sorte * Cq.sorteJogador(d.sorte)) < 1e-9, "the bonus ends after 10 minutes")
	-- a new day while playing: new missions, progress back to zero
	MOCK_TIME = Cq.fimDoDia(dia) + 5
	CLOCK = CLOCK + 2
	FIRE(game:GetService("RunService").Heartbeat)
	local m2 = Cq.decodificarMissoes(a:GetAttribute("Missoes"))
	check(m2 and m2.dia == dia + 1 and m2.prog[1] == 0 and not m2.pego[1], "at midnight (Brasília) the missions renew")
	Av.FireClient = fireAntes
	d.money = 0
end
-- ---------------------------------------------------------------- swinging limbs (Motor6D at the hips and shoulders)
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	-- what the engine's joint solver does each frame: Part1 = Part0 * C0 * C1^-1, the welded parts follow
	local function resolver(m)
		for _, mo in ipairs(m:GetDescendants()) do
			if mo.ClassName == "Motor6D" then
				local alvo = mo.Part0.CFrame * mo.C0 * mo.C1:Inverse()
				local delta = alvo * mo.Part1.CFrame:Inverse()
				for _, p in ipairs(m:GetDescendants()) do
					local w = p:FindFirstChildOfClass("WeldConstraint")
					if p == mo.Part1 or (w and w.Part0 == mo.Part1) then p.CFrame = delta * p.CFrame end
				end
			end
		end
	end
	_G.RESOLVER_JUNTAS = resolver
	local m = Cq.construir("banana", "")
	local nomes = {}
	for _, mo in ipairs(m.PrimaryPart:GetChildren()) do if mo.ClassName == "Motor6D" then nomes[mo.Name] = mo end end
	check(nomes.PernaE and nomes.PernaD and nomes.BracoE and nomes.BracoD, "a craque has hip and shoulder joints")
	local repouso = true
	for _, mo in pairs(nomes) do
		local cf = mo.Part0.CFrame * mo.C0 * mo.C1:Inverse()
		if (cf.p - mo.Part1.CFrame.p).Magnitude > 1e-6 then repouso = false end
	end
	check(repouso, "at rest the joints keep the limbs where they were built")
	-- the shoes: the lowest parts on each side
	local function sapato(lado)
		local melhor
		for _, p in ipairs(m:GetDescendants()) do
			if p.ClassName == "Part" and p.Name ~= "Raiz" and p.CFrame.p.Y < 0.3 and (p.CFrame.p.X * lado) > 0.2 then melhor = p end
		end
		return melhor
	end
	local sE, sD = sapato(-1), sapato(1)
	local zE, zD = sE.CFrame.p.Z, sD.CFrame.p.Z
	local quadril = nomes.PernaE.Part1.CFrame * nomes.PernaE.C1
	local rep = {}
	check(Cq.animarMembros(m, math.pi / 2, 1, rep) == 4, "four limbs animated")
	resolver(m)
	local dzE, dzD = sE.CFrame.p.Z - zE, sD.CFrame.p.Z - zD
	local quadril2 = nomes.PernaE.Part1.CFrame * nomes.PernaE.C1
	check(math.abs(dzE) > 0.8 and math.abs(dzD) > 0.8 and dzE * dzD < 0, "mid-stride one shoe is in front, the other behind (" .. string.format("%.2f / %.2f", dzE, dzD) .. ")")
	check((quadril.p - quadril2.p).Magnitude < 1e-6, "the leg turns around the hip")
	Cq.animarMembros(m, math.pi / 2, 0, rep)
	resolver(m)
	check(math.abs(sE.CFrame.p.Z - zE) < 1e-6 and math.abs(sD.CFrame.p.Z - zD) < 1e-6, "standing still: back to the rest pose")
	-- the craques that have legs/arms built by pernas()/bracos() get joints; a few odd bodies have none
	local com = 0
	for _, d in ipairs(Cq.LISTA) do
		local mm = Cq.construir(d.id, "")
		for _, mo in ipairs(mm.PrimaryPart:GetChildren()) do if mo.ClassName == "Motor6D" then com = com + 1 break end end
	end
	check(com >= 18, com .. " of " .. #Cq.LISTA .. " craques have swinging limbs")
end
-- ---------------------------------------------------------------- craques sculpted in 3D
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local RSv = game:GetService("ReplicatedStorage")
	local dados = Cq.MODELOS3D.banana
	check(dados and dados.modelo and dados.texturas.Corpo and dados.pivos.PernaE, "the banana has a 3D model, its textures and its joints")
	local function centro(c) return Vector3.new((c.min[1] + c.max[1]) / 2, (c.min[2] + c.max[2]) / 2, (c.min[3] + c.max[3]) / 2) end
	local function tam(c) return Vector3.new(c.max[1] - c.min[1], c.max[2] - c.min[2], c.max[3] - c.min[3]) end
	-- what InsertService might hand over: the pieces in a model inside a model, moved, scaled, maybe turned
	local function asset3D(escala, giro, espelho, sem)
		local a = Instance.new("Model")
		local dentro = Instance.new("Model")
		dentro.Parent = a
		local R = CFrame.Angles(0, giro, 0)
		for nome, c in pairs(dados.caixas) do
			if nome ~= sem then
				local p = Instance.new("MeshPart")
				p.Name = nome
				local ct = centro(c)
				if espelho then ct = Vector3.new(-ct.X, ct.Y, ct.Z) end
				p.Size = tam(c) * escala
				p.CFrame = CFrame.new(R:VectorToWorldSpace(ct * escala) + Vector3.new(10, 5, -3))
				p.Parent = dentro
			end
		end
		return a
	end
	local function perto(a, b) return (a - b).Magnitude < 1e-3 end
	local tpl = Cq.preparar3D("banana", asset3D(1, 0))
	local certo = tpl ~= nil and tpl:GetAttribute("Giro") == 0
	if tpl then
		for nome, c in pairs(dados.caixas) do
			local p = tpl:FindFirstChild(nome)
			if not (p and perto(p:GetAttribute("Local").p, centro(c)) and perto(p:GetAttribute("Tamanho"), tam(c)) and p.TextureID == dados.texturas[nome]) then certo = false end
		end
	end
	check(certo, "a model imported as it was: every piece in its place, its size and its texture")
	local tpl2 = Cq.preparar3D("banana", asset3D(0.28, math.pi))
	local certo2 = tpl2 ~= nil and math.abs(tpl2:GetAttribute("Giro") - 180) < 1e-6
	if tpl2 then
		for nome, c in pairs(dados.caixas) do
			local p = tpl2:FindFirstChild(nome)
			if not (p and perto(p:GetAttribute("Local").p, centro(c)) and perto(p:GetAttribute("Tamanho"), tam(c))) then certo2 = false end
		end
		local olha = tpl2.Corpo:GetAttribute("Local").LookVector
		if not (olha.Z > 0.999) then certo2 = false end -- (the mesh came turned: the piece is turned back)
	end
	check(certo2, "a model the importer scaled and turned around is put back facing the front, at the right size")
	-- pieces renamed by the importer ("Mesh", "Mesh1", ...): told apart by shape and side
	local renomeado = asset3D(0.5, math.pi)
	local mapa = {}
	for i, p in ipairs(renomeado:GetDescendants()) do
		if p.ClassName == "MeshPart" then mapa["Mesh" .. i] = p.Name p.Name = "Mesh" .. i end
	end
	local tpl5 = Cq.preparar3D("banana", renomeado)
	local certo5 = tpl5 ~= nil
	if tpl5 then
		for nome, c in pairs(dados.caixas) do
			local p = tpl5:FindFirstChild(nome)
			if not (p and perto(p:GetAttribute("Local").p, centro(c))) then certo5 = false end
		end
	end
	check(certo5, "pieces the importer renamed are still recognised (by shape, and arms and legs by side)")
	local t3, motivo3 = Cq.preparar3D("banana", asset3D(1, 0, true))
	check(t3 == nil and motivo3 == "modelo espelhado", "a mirrored model is refused")
	local t4, motivo4 = Cq.preparar3D("banana", asset3D(1, 0, false, "PernaE"))
	check(t4 == nil and tostring(motivo4):find("PernaE", 1, true), "a model missing a piece is refused")
	-- with the template loaded, the banana is built from the 3D pieces
	tpl2.Parent = RSv.Craques3D
	local m = Cq.construir("banana", "Dourada")
	local nomes = {}
	for _, p in ipairs(m:GetChildren()) do nomes[p.Name] = p end
	check(m:GetAttribute("Em3D") == true and nomes.Corpo and nomes.Bola and nomes.PernaE and nomes.BracoD and nomes.Corpo.Color == Cq.MUTACAO.Dourada.cor,
		"a gold banana is built from the 3D pieces, its jersey in gold")
	local juntas, repouso = 0, true
	for _, mo in ipairs(m.PrimaryPart:GetChildren()) do
		if mo.ClassName == "Motor6D" then
			juntas = juntas + 1
			if (mo.Part0.CFrame * mo.C0 * mo.C1:Inverse()).p:FuzzyEq(mo.Part1.CFrame.p, 1e-4) == false then repouso = false end
		end
	end
	check(juntas == 4 and repouso and m.PrimaryPart.PernaE:GetAttribute("Lado") == -1 and m.PrimaryPart.BracoD:GetAttribute("Braco") == true,
		"its arms and legs hang from 4 joints at the shoulders and hips, at rest where they were sculpted")
	check(Cq.animarMembros(m, math.pi / 2, 1, {}) == 4, "and they swing like the part-built ones")
	check(Cq.construir("banana", "ArcoIris").Corpo:GetAttribute("Roupa") == true, "a rainbow banana's jersey changes colour like before")
	local blocos = Cq.construir("banana", "", { blocos = true })
	check(not blocos:GetAttribute("Em3D") and blocos:FindFirstChild("Corpo") == nil and #blocos:GetChildren() > 20, "the part-built banana is still there (fallback)")
	check(not Cq.construir("tomate", ""):GetAttribute("Em3D"), "a craque without a 3D model is built out of parts")
	-- every sculpted craque: its data is complete and an import (scaled and turned) is put back right
	local todos, n3d = true, 0
	for id, dd in pairs(Cq.MODELOS3D) do
		n3d = n3d + 1
		local ok = Cq.POR_ID[id] and dd.modelo and dd.caixas.Corpo and dd.caixas.Bola and dd.pivos.PernaE and dd.pivos.BracoD
		if ok then
			for nome in pairs(dd.caixas) do if not dd.texturas[nome] then ok = false end end
			local a = Instance.new("Model")
			for nome, c in pairs(dd.caixas) do
				local p = Instance.new("MeshPart")
				p.Name = nome
				p.Size = tam(c) * 0.5
				p.CFrame = CFrame.new(CFrame.Angles(0, math.pi, 0):VectorToWorldSpace(centro(c) * 0.5))
				p.Parent = a
			end
			local t = Cq.preparar3D(id, a)
			ok = ok and t ~= nil and perto(t.Bola:GetAttribute("Local").p, centro(dd.caixas.Bola))
		end
		if not ok then todos = false print("  3D com problema:", id) end
	end
	check(todos and n3d >= 2, n3d .. " sculpted craques pass the import checks")
	tpl2:Destroy()
	check(not Cq.construir("banana", ""):GetAttribute("Em3D"), "without the template (not loaded or refused) the banana is built out of parts")
end
-- ---------------------------------------------------------------- the server loads the 3D craques
do
	local Cq = require(game:GetService("ReplicatedStorage").Craques)
	local IS = game:GetService("InsertService")
	local pedidos = {}
	-- what LoadAsset hands over: each model's pieces, moved and turned around (as an importer might)
	IS.LoadAsset = function(_, aid)
		table.insert(pedidos, aid)
		for id, dd in pairs(Cq.MODELOS3D) do
			if dd.modelo == aid then
				local a = Instance.new("Model")
				for nome, c in pairs(dd.caixas) do
					local p = Instance.new("MeshPart")
					p.Name = nome
					p.Size = Vector3.new(c.max[1] - c.min[1], c.max[2] - c.min[2], c.max[3] - c.min[3])
					local ct = Vector3.new((c.min[1] + c.max[1]) / 2, (c.min[2] + c.max[2]) / 2, (c.min[3] + c.max[3]) / 2)
					p.CFrame = CFrame.new(CFrame.Angles(0, math.pi, 0):VectorToWorldSpace(ct) + Vector3.new(0, 50, 0))
					p.Parent = a
				end
				return a
			end
		end
		error("asset desconhecido")
	end
	_G.CarregarCraques3D()
	local pasta = game:GetService("ReplicatedStorage").Craques3D
	local n = 0
	for _ in pairs(Cq.MODELOS3D) do n = n + 1 end
	check(#pedidos == n and #pasta:GetChildren() == n, "the server loads every 3D craque once (" .. n .. ")")
	local nova = workspace.Mapa:FindFirstChild("BolaDoPenalti3D", true)
	local velha = workspace.Mapa:FindFirstChild("BolaDoPenalti", true)
	check(nova and math.abs(nova.Size.Y - 2.2) < 1e-6 and (nova.CFrame.p - (Cq.PENALTI + Vector3.new(0, 1.1, 0))).Magnitude < 1e-6 and velha and velha.Transparency == 1,
		"the textured 3D ball sits on the penalty spot; the old ball stays there, hidden")
	check(Cq.construir("capivara", ""):GetAttribute("Em3D") == true, "once loaded, a capivara is built in 3D")
	for _, t in ipairs(pasta:GetChildren()) do t:Destroy() end
	nova:Destroy()
	velha.Transparency = 0
end
-- all craques build
local Craques = require(game:GetService("ReplicatedStorage").Craques)
for _, d in ipairs(Craques.LISTA) do for _, mu in ipairs(Craques.MUTACOES) do assert(Craques.construir(d.id, mu.id), d.id) end end
check(true, "all " .. #Craques.LISTA .. " craques x 4 mutations build")
-- signs: the text must be on the face the players look at (Front = -Z, Back = +Z in Roblox)
local function faceZ(face) return (face == Enum.NormalId.Front and -1) or (face == Enum.NormalId.Back and 1) or 0 end
local function sinais(texto)
	local zs = {}
	for _, g in ipairs(workspace:GetDescendants()) do
		if g.ClassName == "SurfaceGui" then
			for _, t in ipairs(g:GetDescendants()) do if t.ClassName == "TextLabel" and tostring(t.Text):find(texto, 1, true) then table.insert(zs, faceZ(g.Face)) end end
		end
	end
	return zs
end
local tunel = sinais("TÚNEL DOS CRAQUES")
check(#tunel > 0 and tunel[1] == 1, "the tunnel sign faces the pitch (+Z), where the players are")
local campo = sinais("CAMPO DO CHUTE")
local temFrente = false
for _, z in ipairs(campo) do if z == -1 then temFrente = true end end
check(temFrente, "the kick field sign faces the players coming from the stadium (-Z)")
local marcas, marcaFrente = sinais("100 m"), false
for _, z in ipairs(marcas) do if z == -1 then marcaFrente = true end end
check(marcaFrente, "the distance marks face the kicker and the ball camera (-Z)")
-- accented letters: Luau's string.upper leaves them small ("VáRZEA"); the signs must read VÁRZEA
local acentoOk, acentoMal = false, false
for _, g in ipairs(workspace:GetDescendants()) do
	if g.ClassName == "TextLabel" then
		if tostring(g.Text):find("VÁRZEA", 1, true) then acentoOk = true end
		if tostring(g.Text):find("VáRZEA", 1, true) then acentoMal = true end
	end
end
check(acentoOk and not acentoMal, "the zone gates spell VÁRZEA with a capital Á")
-- the stadium dressed up (v15): boards and the big screen face the pitch; nothing new blocks the play areas
do
	local est = workspace.Mapa:FindFirstChild("Estadio")
	check(est ~= nil, "the stadium has its new dressing (folder Estadio)")
	local NORMAIS = { [Enum.NormalId.Right] = Vector3.new(1, 0, 0), [Enum.NormalId.Left] = Vector3.new(-1, 0, 0),
		[Enum.NormalId.Front] = Vector3.new(0, 0, -1), [Enum.NormalId.Back] = Vector3.new(0, 0, 1), [Enum.NormalId.Top] = Vector3.new(0, 1, 0) }
	local placas, viradas, marcasVistas = 0, 0, {}
	for _, p in ipairs(est:GetDescendants()) do
		if p.Name == "Placa" and p:IsA("BasePart") then
			placas = placas + 1
			local g = p:FindFirstChildOfClass("SurfaceGui")
			local n = g and NORMAIS[g.Face]
			-- towards the middle of the pitch, at the board's own height along it
			local alvo = Vector3.new(0, p.Position.Y, math.clamp(p.Position.Z, -200, 200))
			if n and n:Dot(alvo - p.Position) > 0 then viradas = viradas + 1 end
			for _, t in ipairs(p:GetDescendants()) do if t.ClassName == "TextLabel" then marcasVistas[t.Text] = true end end
		end
	end
	local nMarcas = 0
	for _ in pairs(marcasVistas) do nMarcas = nMarcas + 1 end
	check(placas >= 30 and viradas == placas, "all " .. placas .. " advertising boards show their brand to the pitch")
	check(nMarcas >= 6, "the boards show " .. nMarcas .. " different invented brands")
	local telao = est:FindFirstChild("Telao", true)
	local tela = telao and telao:FindFirstChild("Tela")
	local titulo = tela and tela:FindFirstChild("Titulo", true)
	check(tela and tela.Face == Enum.NormalId.Back and titulo and titulo.Text == "CHUTE E ROUBA" and telao.Position.Z < -240,
		"the big screen over the south stand faces the pitch (+Z) and shows the game's name")
	-- play areas: the pitch with the runway, the 8 bases, the penalty area and the kick lane
	local areas = { { -112, 112, -215, 215 }, { -45, 45, -215, 250 }, { -92, 92, 250, 1700 } }
	local function bloqueia(p)
		if not p.CanCollide then return false end
		local h = p.Size / 2
		for _, a in ipairs(areas) do
			if p.Position.X + h.X > a[1] and p.Position.X - h.X < a[2] and p.Position.Z + h.Z > a[3] and p.Position.Z - h.Z < a[4] and p.Position.Y - h.Y < 12 then return true end
		end
		return false
	end
	local bloqueios = {}
	for _, p in ipairs(est:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "ChaoFora" and bloqueia(p) then table.insert(bloqueios, p.Name .. " " .. tostring(p.Position)) end
	end
	check(#bloqueios == 0, "nothing new stands in the pitch, the bases, the penalty area or the kick lane " .. table.concat(bloqueios, "; "))
	local chaoOk, nChao = true, 0
	for _, p in ipairs(est:GetChildren()) do
		if p.Name == "ChaoFora" then
			nChao = nChao + 1
			if p.Position.Y + p.Size.Y / 2 > -0.3 or math.max(p.Size.X, p.Size.Y, p.Size.Z) > 2048 then chaoOk = false end
		end
	end
	check(nChao == 4 and chaoOk, "the ground outside lies under the old ground (no flicker) in parts Roblox accepts (<= 2048)")
	local predios, foraDoMuro, comJanelas = 0, 0, 0
	for _, p in ipairs(est.Cidade:GetChildren()) do
		if p.Name == "Predio" then
			predios = predios + 1
			local h = p.Size / 2
			local dentro = p.Position.X + h.X > -341 and p.Position.X - h.X < 341 and p.Position.Z + h.Z > -331 and p.Position.Z - h.Z < 241
			if not dentro then foraDoMuro = foraDoMuro + 1 end
			if #p:GetChildren() == 4 then comJanelas = comJanelas + 1 end
		end
	end
	check(predios >= 30 and foraDoMuro == predios and comJanelas == predios, "the city: " .. predios .. " buildings, all outside the wall, windows on their four sides")
	local naRua = 0
	for _, a in ipairs(est:GetChildren()) do
		if a.Name == "Avenida" or a.Name == "Calcada" then
			for _, p in ipairs(est.Cidade:GetChildren()) do
				if p.Name == "Predio" then
					local ha, hp = a.Size / 2, p.Size / 2
					if math.abs(a.Position.X - p.Position.X) < ha.X + hp.X and math.abs(a.Position.Z - p.Position.Z) < ha.Z + hp.Z then naRua = naRua + 1 end
				end
			end
		end
	end
	check(naRua == 0, "no building stands on the avenue or its pavements")
	-- the roofs stop short of the floodlight towers (3 x 70 x 3 metal posts)
	local torres, cruzam = {}, 0
	for _, p in ipairs(workspace.Mapa:GetDescendants()) do
		if p:IsA("BasePart") and p.Material == Enum.Material.Metal and math.abs(p.Size.Y - 70) < 0.01 and math.abs(p.Size.X - 3) < 0.01 then table.insert(torres, p) end
	end
	for _, r in ipairs(est:GetChildren()) do
		if r.Name == "Telhado" then
			for _, t in ipairs(torres) do
				local a, b = r.Size / 2, t.Size / 2
				if math.abs(r.Position.X - t.Position.X) < a.X + b.X and math.abs(r.Position.Z - t.Position.Z) < a.Z + b.Z then cruzam = cruzam + 1 end
			end
		end
	end
	check(#torres == 4 and cruzam == 0, "no roof runs into a floodlight tower")
	local focos = 0
	for _, d in ipairs(workspace.Mapa:GetDescendants()) do if d.ClassName == "SpotLight" and d.Name == "Foco" and d.Enabled == false then focos = focos + 1 end end
	check(focos == 4, "each floodlight has its spotlight, off by day")
end
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
