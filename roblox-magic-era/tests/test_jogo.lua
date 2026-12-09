-- Server test: the world, then every RPG system with a real player on the mock.
dofile("rbxmock.lua")
dofile("rbxmock_jogo.lua")
local fails = 0
local function check(c, msg) if c then print("ok   " .. msg) else fails = fails + 1 print("FAIL " .. msg) end end
local V = Vector3.new
Random = { new = function() return {
	NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + math.random() * (b - a) end,
	NextInteger = function(_, a, b) return math.random(a, b) end,
} end }
math.randomseed(7)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local plist = {}
function Players.GetPlayers() return plist end
HEARTBEAT = function(dt) FIRE(RunService.Heartbeat, dt) end

-- every model of the map exists (the importer is mocked as in test_mundo)
local MD = require(script.MapaDados)
local byId = {}
for i, o in ipairs(MD.OBJETOS) do
	if o.id == "" then o.id = tostring(900000 + i) end
	byId[tonumber(o.id)] = o
end
function INST.LoadAsset(_, id)
	if not byId[id] then return CRANIO_MOCK() end
	local o = byId[id]
	local asset = Instance.new("Model")
	local mp = Instance.new("MeshPart")
	mp.Size = V(o.max[1] - o.min[1], o.max[2] - o.min[2], o.max[3] - o.min[3])
	mp.CFrame = CFrame.new(V((o.min[1] + o.max[1]) / 2, (o.min[2] + o.max[2]) / 2, (o.min[3] + o.max[3]) / 2))
	rawget(mp, "_p").TextureID = ""
	mp.Parent = asset
	return asset
end
-- rays: only vertical ground probes hit something in the mock (no walls)
local rayOrig = INST.Raycast
function INST.Raycast(w, o, d, params)
	if math.abs(d.X) + math.abs(d.Z) > 0.01 then return nil end
	return rayOrig(w, o, d, params)
end

-- the remotes: record what the server sends
local EFEITOS, AVISOS, ABERTOS, ESTADOS = {}, {}, {}, {}
local p = NOVO_JOGADOR("Ana", 101, V(-150, 4, 30))
table.insert(plist, p)
INST.FireAllClients = function(r, nome, d) if r.Name == "Efeito" then table.insert(EFEITOS, { nome, d }) end end
INST.FireClient = function(r, plr, a, b)
	if r.Name == "Aviso" then table.insert(AVISOS, a) end
	if r.Name == "Abrir" then table.insert(ABERTOS, a) end
	if r.Name == "Estado" then ESTADOS[#ESTADOS + 1] = a end
end
local function efeitos(nome) local n = 0 for _, e in ipairs(EFEITOS) do if e[1] == nome then n = n + 1 end end return n end
local function avisou(txt) for _, a in ipairs(AVISOS) do if tostring(a):find(txt, 1, true) then return true end end return false end

dofile("../src/Server.lua")
local T = _G.MagicEraTeste
local C = require(game:GetService("ReplicatedStorage").Config)
local Jogo, Combate = T.Jogo, T.Combate
local Inimigos = require(script.Inimigos)
-- the finishing blows are tested on their own (below); the other fights kill at once
local FIN0 = { C.FINALIZACAO.chance, C.FINALIZACAO.chanceChefe }
C.FINALIZACAO.chance, C.FINALIZACAO.chanceChefe = 0, 0
local Dados = require(script.Dados)
local R = game:GetService("ReplicatedStorage").Remotes
-- from here on, ground probes read the terrain grid (the mock's part ray ignores the ray's height)
function INST.Raycast(w, o, d)
	if math.abs(d.X) + math.abs(d.Z) > 0.01 then return nil end
	return { Position = V(o.X, T.chao(o.X, o.Z), o.Z) }
end

-- ---------------------------------------------------------------- world
check(VOXEL_WRITES == 72, "terrain in 72 chunks (Aurélia and the Vale)")
local nlines = 0
for _ in string.gmatch(MD.PECAS, "[^\n]+") do nlines = nlines + 1 end
check(T.placed == nlines, "every map piece placed (" .. T.placed .. ")")
check(workspace:GetAttribute("MundoPronto") == true, "world ready")
do
	-- the Knights' Plaza: flat ground, and everything of the plaza inside its cleared circle
	local P = C.PRACA
	local h0 = T.chao(P.x, P.z)
	local plano = true
	for _, d in ipairs({ { 20, 0 }, { -20, 10 }, { 0, -30 }, { 25, 25 } }) do
		if math.abs(T.chao(P.x + d[1], P.z + d[2]) - h0) > 0.01 then plano = false end
	end
	check(plano, "the plaza's ground is flat")
	local fora = {}
	local function dentro(nome, x, z) if math.sqrt((x - P.x) ^ 2 + (z - P.z) ^ 2) > P.r - 4 then table.insert(fora, nome) end end
	dentro("spawn", C.SPAWN[1], C.SPAWN[2])
	dentro("templo", C.TEMPLO[1], C.TEMPLO[2])
	for _, n in ipairs(C.NPCS) do dentro(n.id, n.pos[1], n.pos[2]) end
	dentro("obelisco vila", C.OBELISCOS[1].pos[1], C.OBELISCOS[1].pos[2])
	check(#fora == 0, "spawn, temple, NPCs and the plaza obelisk stand inside the cleared plaza " .. table.concat(fora, ","))
end
check(workspace:GetAttribute("MundoErro") == nil, "the world builds without errors (" .. tostring(workspace:GetAttribute("MundoErro")) .. ")")
for _, n in ipairs({ "Acao", "Estado", "Efeito", "Aviso", "Abrir", "Grimorio" }) do check(R:FindFirstChild(n) ~= nil, "remote " .. n) end
local cen = workspace.Cenario
local npcs, obs = 0, 0
for _, m in ipairs(cen:GetChildren()) do
	if m:GetAttribute("NPC") then npcs = npcs + 1 end
	if m:GetAttribute("Obelisco") then obs = obs + 1 end
end
check(npcs == #C.NPCS and obs == #C.OBELISCOS and cen:FindFirstChild("AltarNegro") ~= nil, "NPCs (" .. npcs .. "), obelisks (" .. obs .. ") and the black altar")
local total = 0
for _, z in ipairs(C.ZONAS) do total = total + z.qtd end
check(#Inimigos.lista == total and #workspace.Inimigos:GetChildren() == total, "enemies spawned (" .. #Inimigos.lista .. "/" .. total .. ")")
local naAgua = 0
for _, E in ipairs(Inimigos.lista) do if T.agua(E.casa.X, E.casa.Z) then naAgua = naAgua + 1 end end
check(naAgua == 0, "no enemy spawned in the river")
local golem
for _, E in ipairs(Inimigos.lista) do if E.def.chefe then golem = E end end
check(golem and golem.model:GetAttribute("Chefe") == true and golem.hum.MaxHealth == C.INIMIGOS.golem.vida, "the Golem boss is there")
check(workspace:GetAttribute("Clima") ~= nil, "weather set (" .. tostring(workspace:GetAttribute("Clima")) .. ")")

-- ---------------------------------------------------------------- the player and the ceremony
local S = Jogo.S[p]
check(S ~= nil and p:GetAttribute("Pronto") == true, "player loaded")
check(S.semSalvar == false, "profile can be saved (DataStore up)")
check(S.d.atributo == nil, "a new player has no grimoire yet")
local templo = cen:FindFirstChild("TemploDoGrimorio")
check(templo ~= nil and templo.Pedestal:FindFirstChild("ProximityPrompt") ~= nil, "the Temple of the Grimoire with its pedestal prompt")
FIRE(templo.Pedestal.ProximityPrompt.Triggered, p)
check(ABERTOS[#ABERTOS] == "cerimonia", "the pedestal starts the ceremony for a knight without a grimoire")
local res = R.Grimorio.OnServerInvoke(p)
FIRE(templo.Pedestal.ProximityPrompt.Triggered, p)
check(ABERTOS[#ABERTOS] == "templo", "with a grimoire, the pedestal opens the temple (change it)")
check(res and C.FOLHAS[res.folhas] and C.atributo(res.atributo) and res.novo == true, "ceremony rolls a grimoire: " .. tostring(res.folhas) .. " folhas, " .. tostring(res.atributo))
local res2 = R.Grimorio.OnServerInvoke(p)
check(res2.atributo == res.atributo and res2.novo == false, "the grimoire cannot be re-rolled")
check(p.Character:FindFirstChild("Grimorio") ~= nil and p.Character.HumanoidRootPart:FindFirstChild("GrimorioJunta") ~= nil, "the grimoire floats beside the character")
local folhasVistas = 0
for _, d in ipairs(p.Character.Grimorio:GetChildren()) do if d.Name == "Folha" then folhasVistas = folhasVistas + 1 end end
check(folhasVistas == res.folhas, "the cover shows " .. res.folhas .. " leaves")
check(LOJA_DADOS["u101"] and LOJA_DADOS["u101"].atributo == res.atributo, "the grimoire is saved right away")
-- changing the grimoire: coins or a bought change; always a different attribute; level and items kept
do
	local S0 = Jogo.S[p]
	local nivel0, inv0 = S0.d.nivel, #S0.d.inv
	S0.ultimoDano = -99
	S0.d.moedas = C.TROCA_GRIMORIO.moedas - 1
	check(R.Grimorio.OnServerInvoke(p, "moedas").erro ~= nil and S0.d.moedas == C.TROCA_GRIMORIO.moedas - 1, "not enough coins: refused, nothing paid")
	local mudou = 0
	for _ = 1, 12 do
		S0.d.moedas = C.TROCA_GRIMORIO.moedas
		local antes = S0.d.atributo
		local r = R.Grimorio.OnServerInvoke(p, "moedas")
		if r and r.troca and r.atributo ~= antes and S0.d.atributo == r.atributo and S0.d.moedas == 0 then mudou = mudou + 1 end
	end
	check(mudou == 12, "12 changes paid with coins: always a different attribute (" .. mudou .. "/12)")
	check(S0.d.nivel == nivel0 and #S0.d.inv == inv0, "level and items are kept")
	S0.d.trocas = 0
	check(R.Grimorio.OnServerInvoke(p, "troca").erro ~= nil, "no bought change: refused")
	S0.d.trocas = 1
	local antes = S0.d.atributo
	local r = R.Grimorio.OnServerInvoke(p, "troca")
	check(r and r.atributo ~= antes and S0.d.trocas == 0, "a bought change is spent")
end
-- roll odds
do
	local conta, contaA = {}, {}
	for i = 1, 4000 do
		local S2 = { d = Dados.padrao(), plr = p, stats = {}, cds = {} }
		S2.plr = setmetatable({}, { __index = function(_, k) if k == "Character" then return nil end return p[k] end })
		local f, a
		local soma = 0
		for _, x in ipairs(C.FOLHAS) do soma = soma + x.chance end
		local r = math.random() * soma
		for _, x in ipairs(C.FOLHAS) do r = r - x.chance if r <= 0 then f = x.n break end end
		conta[f] = (conta[f] or 0) + 1
	end
	check((conta[1] or 0) > (conta[3] or 0) and (conta[3] or 0) > (conta[5] or 0), "leaf odds: 1 folha common, 5 folhas rare")
end

-- ---------------------------------------------------------------- every spell of every attribute
local hrp = p.Character.HumanoidRootPart
local hum = p.Character.Humanoid
local alvo = Inimigos.criar("lobo", -150, 10, { centro = { -150, 10 }, raio = 1 })
local listaReal = Inimigos.lista
local function so(alvoE) Inimigos.lista = { alvoE } end
local function prepararAlvo(E, pos)
	E.hum.MaxHealth = 1e6
	E.hum.Health = 1e6
	E.vivo = true
	E.model:PivotTo(CFrame.new(pos))
	E.paradoAte, E.queimaAte, E.lentoAte = 0, 0, 0
end
S.d.nivel = 10
Jogo.recalcular(S)
local falhas = {}
local atributos = {}
for _, a in ipairs(C.ATRIBUTOS) do table.insert(atributos, a) end
table.insert(atributos, C.ANTIMAGIA)
for _, a in ipairs(atributos) do
	S.d.atributo = a.id ~= "antimagia" and a.id or S.d.atributo
	S.d.antimagia = a.id == "antimagia"
	S.postura = a.id == "antimagia" and "antimagia" or "atributo"
	for slot = 1, 4 do
		local m = a.magias[slot]
		hrp.CFrame = CFrame.new(-150, 4, 30)
		hum.Health = 50
		hum.MaxHealth = 500
		S.mana, S.cds, S.escudo = 1000, {}, 0
		local dist = m.tipo == "linha" and math.min(12, m.comprimento - 4) or (m.tipo == "investida" and 15 or 20)
		if m.tipo == "aura" then dist = math.min(8, m.raio - 2) end
		if m.tipo == "teleporte" then dist = 30 end
		so(alvo)
		prepararAlvo(alvo, V(-150, 4, 30 - dist))
		local antes = alvo.hum.Health
		local n0 = #EFEITOS
		local ok, msg = Combate.lancar(S, slot, V(-150, 4, 30 - dist))
		local escudoLogo = S.escudo or 0
		AVANCAR(3.5)
		local feito = antes - alvo.hum.Health
		local efeito = false
		for i = n0 + 1, #EFEITOS do if EFEITOS[i][1] == "magia" and EFEITOS[i][2].s == slot then efeito = true end end
		local bom = ok and efeito
		if m.tipo == "escudo" then bom = bom and escudoLogo > 0
		elseif m.tipo == "cura" then bom = bom and hum.Health > 50
		else bom = bom and feito > 0 end
		if not bom then table.insert(falhas, a.nome .. "/" .. m.nome .. " (" .. tostring(msg) .. ", dano " .. feito .. ")") end
	end
end
check(#falhas == 0, "all " .. (#atributos * 4) .. " spells hit / shield / heal" .. (#falhas > 0 and (": " .. table.concat(falhas, "; ")) or ""))
-- rules of casting
S.d.atributo, S.d.antimagia, S.postura = "fogo", false, "atributo"
S.d.nivel = 1
S.mana, S.cds = 1000, {}
local ok3, msg3 = Combate.lancar(S, 3, hrp.Position + V(0, 0, -20))
check(not ok3 and tostring(msg3):find("nível 5"), "slot 3 is locked before level 5")
S.mana = 2
local ok4, msg4 = Combate.lancar(S, 1, hrp.Position + V(0, 0, -20))
check(not ok4 and msg4 == "Mana insuficiente", "no mana, no spell")
S.mana = 1000
check(Combate.lancar(S, 1, hrp.Position + V(0, 0, -20)) == true and select(2, Combate.lancar(S, 1, hrp.Position + V(0, 0, -20))) == "recarga", "cooldown is enforced on the server")
local okBad = Combate.lancar(S, 1, "lixo")
check(okBad ~= nil, "a bad aim value does not break the server")
AVANCAR(2)
-- a far aim is pulled back to the spell's reach
S.cds = {}
prepararAlvo(alvo, V(-150, 4, -500))
local n0 = #EFEITOS
Combate.lancar(S, 2, V(-150, 4, -5000))
local d0 = EFEITOS[#EFEITOS][2]
local maisLonge = 0
for _, a2 in ipairs(d0.alvos or {}) do maisLonge = math.max(maisLonge, (a2.p - (hrp.Position + V(0, 1.5, 0))).Magnitude) end
check(#EFEITOS > n0 and maisLonge <= C.atributo("fogo").magias[2].alcance + 0.5, "projectiles stop at their range (" .. math.floor(maisLonge) .. ")")
AVANCAR(2)

-- ---------------------------------------------------------------- melee, dodge, block
S.d.nivel = 5
Jogo.recalcular(S)
prepararAlvo(alvo, hrp.Position + V(0, 0, -5))
hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + V(0, 0, -1))
local a0 = alvo.hum.Health
for i = 1, 3 do
	Combate.atacar(S)
	AVANCAR(0.4)
end
check(a0 - alvo.hum.Health >= (C.COMBATE.combo[1] + C.COMBATE.combo[2] + C.COMBATE.combo[3]) * 0.9, "the 3-hit combo lands (" .. math.floor(a0 - alvo.hum.Health) .. ")")
check(efeitos("combo") >= 3, "combo effects sent")
-- dodge: invulnerable
hum.MaxHealth, hum.Health = 500, 500
Combate.esquivar(S)
Combate.ferirJogador(S, 50, alvo)
check(hum.Health == 500, "no damage while dodging")
AVANCAR(1.5)
-- perfect block stuns the attacker, late block only reduces
Combate.bloquear(S, true)
Combate.ferirJogador(S, 50, alvo)
check(hum.Health == 500 and (alvo.paradoAte or 0) > MOCK_TIME, "perfect block: no damage and the enemy is stunned")
AVANCAR(0.6)
Combate.ferirJogador(S, 40, alvo)
check(math.abs(hum.Health - (500 - 40 * (1 - C.COMBATE.bloqueioReducao))) < 1, "late block reduces damage by 75%")
Combate.bloquear(S, false)
Combate.ferirJogador(S, 40, alvo)
check(math.abs(hum.Health - (500 - 10 - 40)) < 1, "no block: full damage")

-- ---------------------------------------------------------------- Etapa 2: heavy attack, guard, recoil
do
	Combate.bloquear(S, false)
	prepararAlvo(alvo, hrp.Position + V(0, 0, -6))
	hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + V(0, 0, -1))
	Inimigos.lista = { alvo }
	local h0 = alvo.hum.Health
	check(Combate.pesado(S) == true and Combate.pesado(S) == false, "heavy attack, then its cooldown")
	AVANCAR(0.5)
	local feito = h0 - alvo.hum.Health
	check(feito >= C.COMBATE.combo[3] * C.COMBATE.pesadoMult * 0.9 and (alvo.paradoAte or 0) > MOCK_TIME, "the heavy blow hits hard and stuns (" .. math.floor(feito) .. ")")
	check(efeitos("pesado") >= 2, "heavy attack effects: wind-up and blow")
	-- a corrupted knight's guard
	local kn = Inimigos.criar("cavaleiro", hrp.Position.X, hrp.Position.Z - 6, { centro = { hrp.Position.X, hrp.Position.Z - 6 }, raio = 1 })
	kn.model:PivotTo(CFrame.new(hrp.Position + V(0, 0, -6)))
	kn.hum.MaxHealth, kn.hum.Health = 1e6, 1e6
	Inimigos.lista = { kn }
	kn.atacandoAte, kn.proxGuarda = 0, 0
	Inimigos.pensar(kn, 0.2)
	check((kn.guardaAte or 0) > MOCK_TIME and efeitos("guarda") >= 1, "a corrupted knight raises his guard when a player is close")
	local k0 = kn.hum.Health
	Combate.ferirInimigo(kn, 100, S)
	local g = k0 - kn.hum.Health
	check(g <= 100 * (1 - C.COMBATE.guardaReducao) * C.COMBATE.critMult + 1, "the guard cuts the damage (" .. g .. ")")
	S.pesadoPronto = 0
	Combate.pesado(S)
	AVANCAR(0.5)
	check((kn.guardaAte or 0) == 0 and (kn.paradoAte or 0) > MOCK_TIME, "the heavy attack breaks the guard and stuns")
	Jogo.aoAcao(p, "pesado", V(0, 0, -1))
	AVANCAR(3)
	Inimigos.lista = listaReal
end

-- ---------------------------------------------------------------- status effects
S.d.atributo = "gelo"
S.d.nivel = 10
S.cds, S.mana = {}, 1000
prepararAlvo(alvo, hrp.Position + V(0, 0, -20))
Combate.lancar(S, 3, alvo.root.Position)
AVANCAR(1)
check((alvo.paradoAte or 0) > MOCK_TIME and alvo.model:FindFirstChild("Gelo") ~= nil, "Ice prison freezes the enemy (and shows the ice)")
AVANCAR(3)
Inimigos.visual(alvo)
check(alvo.model:FindFirstChild("Gelo") == nil, "the ice melts when it ends")
S.d.atributo = "fogo"
S.cds = {}
prepararAlvo(alvo, hrp.Position + V(0, 0, -20))
Combate.lancar(S, 1, alvo.root.Position)
AVANCAR(0.5)
local h1 = alvo.hum.Health
check(alvo.root:FindFirstChild("Queimando") ~= nil, "Fireball sets the enemy on fire")
Inimigos.lista = { alvo }
AVANCAR(2)
check(alvo.hum.Health < h1, "burning keeps hurting (" .. math.floor(h1 - alvo.hum.Health) .. ")")

-- ---------------------------------------------------------------- enemy AI attacks the player
Inimigos.lista = listaReal
local lobo = Inimigos.criar("lobo", hrp.Position.X, hrp.Position.Z - 4, { centro = { hrp.Position.X, hrp.Position.Z }, raio = 10 })
lobo.model:PivotTo(CFrame.new(hrp.Position + V(0, 0, -4)))
Inimigos.lista = { lobo }
hum.MaxHealth, hum.Health = 500, 500
local avisos0 = efeitos("aviso")
for i = 1, 20 do
	pcall(Inimigos.pensar, lobo, 0.2)
	AVANCAR(0.2)
end
check(efeitos("aviso") > avisos0, "the wolf shows a red warning before biting")
check(hum.Health < 500, "the wolf's bite hurts the player (" .. (500 - hum.Health) .. ")")

-- ---------------------------------------------------------------- kills, rewards, missions
S.d.missao = { i = 1, prog = 0 }
S.d.nivel, S.d.xp = 1, 0
S.d.atributo = "fogo"
Jogo.recalcular(S)
for i = 1, 8 do
	S.cds, S.mana = {}, 1000
	Combate.lancar(S, 1, hrp.Position + V(0, 0, -30))
end
AVANCAR(1)
check(S.d.missao.i == 2, "mission 1 (cast 8 spells) completes → " .. tostring(C.MISSOES[S.d.missao.i] and C.MISSOES[S.d.missao.i].nome))
local xp0, moedas0 = S.d.xp + C.xpPara(1) * (S.d.nivel - 1), S.d.moedas
for i = 1, 5 do
	local w = Inimigos.criar("lobo", hrp.Position.X, hrp.Position.Z - 10, { centro = { hrp.Position.X, hrp.Position.Z - 10 }, raio = 1 })
	Inimigos.lista = { w }
	w.model:PivotTo(CFrame.new(hrp.Position + V(0, 0, -10)))
	Combate.ferirInimigo(w, 1e5, S)
	AVANCAR(0.2)
	check(not w.vivo, "wolf " .. i .. " dies")
end
check(S.d.missao.i == 3, "mission 2 (5 wolves) completes")
check(S.d.moedas > moedas0 and S.d.stats.abates >= 5, "kills give coins and count")
check(S.d.nivel >= 2, "XP levels the player up (nível " .. S.d.nivel .. ")")
check(S.d.livres == (S.d.nivel - 1) * C.PERSONAGEM.pontosNivel, "level-ups give attribute points")
AVANCAR(C.INIMIGO_RENASCER + 1)
check(#Inimigos.lista >= 5, "killed wolves respawn")
-- obelisks: wake 3 (prompt), the mission completes, then travel
local prompts = {}
for _, m in ipairs(cen:GetChildren()) do
	if m:GetAttribute("Obelisco") then prompts[m:GetAttribute("Obelisco")] = m.Pilar.ProximityPrompt end
end
for _, id in ipairs({ "vila", "ponte", "colina" }) do FIRE(prompts[id].Triggered, p) end
check(S.d.obeliscos.vila and S.d.obeliscos.ponte and S.d.obeliscos.colina, "obelisks awaken")
check(S.d.missao.i == 4, "mission 3 (3 obelisks) completes")
FIRE(prompts.vila.Triggered, p)
check(ABERTOS[#ABERTOS] == "mapa", "touching an awake obelisk opens the map")
S.ultimoDano = -100
Jogo.aoAcao(p, "teleportar", "colina")
local ob = C.OBELISCOS[3]
check((hrp.Position - V(ob.pos[1], hrp.Position.Y, ob.pos[2])).Magnitude < 15, "teleport to the hill village obelisk")
Jogo.aoAcao(p, "teleportar", "leste")
check((hrp.Position - V(ob.pos[1], hrp.Position.Y, ob.pos[2])).Magnitude < 15, "cannot travel to a sleeping obelisk")
-- NPC prompts
for _, m in ipairs(cen:GetChildren()) do
	local id = m:GetAttribute("NPC")
	if id then
		local pr
		for _, d in ipairs(m:GetDescendants()) do if d.ClassName == "ProximityPrompt" then pr = d end end
		FIRE(pr.Triggered, p)
	end
end
local abriu = table.concat(ABERTOS, ",")
check(abriu:find("dialogo") and abriu:find("loja") and abriu:find("esquadroes") and abriu:find("status"), "NPCs open: " .. abriu)

-- ---------------------------------------------------------------- items, shop, equipment
S.d.moedas = 1000
S.d.inv, S.d.equip = {}, {}
Jogo.recalcular(S)
Jogo.aoAcao(p, "comprar", "espada_treino")
Jogo.aoAcao(p, "comprar", "cota_malha")
check(#S.d.inv == 2 and S.d.moedas == 1000 - 50 - 350, "buy from the shop")
Jogo.aoAcao(p, "comprar", "lamina_real")
check(#S.d.inv == 2, "items not sold in the shop cannot be bought")
local vida0 = S.vidaMax
Jogo.aoAcao(p, "equipar", S.d.inv[1].u)
Jogo.aoAcao(p, "equipar", S.d.inv[2].u)
check(S.d.equip.arma == S.d.inv[1].u and S.stats.forca == S.d.pontos.forca + 2, "equip the sword (+2 força)")
check(S.vidaMax > vida0, "armour adds life")
check(p.Character:FindFirstChild("Arma") ~= nil and p.Character:FindFirstChild("Ombreiras") ~= nil, "sword and shoulder plates are visible")
Jogo.aoAcao(p, "desequipar", "arma")
check(S.d.equip.arma == nil and p.Character:FindFirstChild("Arma") == nil, "unequip")
local m1 = S.d.moedas
Jogo.aoAcao(p, "vender", S.d.inv[1].u)
check(#S.d.inv == 1 and S.d.moedas == m1 + C.VENDA.Comum, "sell an item")
-- points
local livres = S.d.livres
Jogo.aoAcao(p, "ponto", "vit")
check(S.d.livres == livres - 1 and S.d.pontos.vit == 1, "spend an attribute point")
Jogo.aoAcao(p, "ponto", "inexistente")
check(S.d.livres == livres - 1, "unknown stat ignored")

-- ---------------------------------------------------------------- squads and ranks
S.d.nivel = 2
Jogo.aoAcao(p, "esquadrao", "fenix")
check(S.d.esquadrao == nil, "squads need level " .. C.ESQUADRAO_NIVEL)
S.d.nivel = 3
Jogo.aoAcao(p, "esquadrao", "fenix")
check(S.d.esquadrao == "fenix" and p.Character:FindFirstChild("Capa") ~= nil, "join the Fênix Carmesim (cape on the back)")
check(p.Character.Head:FindFirstChild("PlacaJogador") ~= nil, "name plate with level, rank and squad")
Jogo.darMeritos(S, 200)
check(C.rank(S.d.meritos) >= 2, "merits promote the knight")

-- ---------------------------------------------------------------- the anti-magic chapter
S.d.missao = { i = C.missaoIndice("grimorio_negro"), prog = 0 }
S.d.nivel = 5
local altar = cen.AltarNegro.GrimorioNegro.ProximityPrompt
FIRE(altar.Triggered, p)
check(not S.d.antimagia, "the black grimoire refuses a low level knight")
S.d.nivel = C.ANTIMAGIA_NIVEL
FIRE(altar.Triggered, p)
check(S.d.antimagia == true and C.MISSOES[S.d.missao.i].id == "vale_lobos", "the black grimoire gives ANTI-MAGIA; then Chapter 4 in the Vale")
-- Chapter 4: the Vale's enemies count; after its last mission, the endless hunts
S.d.nivel = 15
Jogo.progresso(S, "matar", "lobo", 1)
check(S.d.missao.prog == 0, "Chapter 4 only counts the Vale's dark wolves")
for _ = 1, 6 do Jogo.progresso(S, "matar", "lobo_sombrio", 1) end
check(C.MISSOES[S.d.missao.i].id == "vale_culto", "6 dark wolves: on to the skull cult")
S.d.missao = { i = #C.MISSOES, prog = 0 }
for _ = 1, 5 do Jogo.progresso(S, "matar", "cavaleiro_osso", 1) end
check(S.d.missao.cacada == true, "the bone knights done: the endless hunts")
Jogo.aoAcao(p, "postura")
check(S.postura == "antimagia" and p.Character.HumanoidRootPart:FindFirstChild("AuraAnti") ~= nil, "stance switch: dark aura")
S.cds = {}
check(Combate.lancar(S, 1, hrp.Position + V(0, 0, -10)) == true and S.mana == S.mana, "anti-magic casts without mana")
Jogo.aoAcao(p, "postura")
check(S.postura == "atributo", "back to the grimoire")

-- ---------------------------------------------------------------- the Golem's phases
Inimigos.lista = { golem }
golem.vivo = true
golem.hum.Health = golem.hum.MaxHealth * 0.5
Inimigos.pensar(golem, 0.2)
check(golem.fase == 2 and golem.model:GetAttribute("Fase") == 2, "Golem enters phase 2")
golem.hum.Health = golem.hum.MaxHealth * 0.2
Inimigos.pensar(golem, 0.2)
local invocados = 0
for _, E in ipairs(Inimigos.lista) do if E.invocado then invocados = invocados + 1 end end
check(golem.fase == 3 and invocados == 2, "phase 3: enrage and two wolves summoned")
golem.model:PivotTo(CFrame.new(hrp.Position + V(0, 0, -12)))
golem.casa = golem.root.Position
hum.MaxHealth, hum.Health = 5000, 5000
for i = 1, 30 do
	local okg, eg = pcall(Inimigos.pensar, golem, 0.2)
	if not okg then print("golem error", eg) end
	AVANCAR(0.2)
end
check(hum.Health < 5000, "the Golem's attacks hit (" .. (5000 - hum.Health) .. ")")
S.d.missao = { i = 7, prog = 0 }
local moedasAntes = S.d.moedas
Combate.ferirInimigo(golem, 1e7, S)
AVANCAR(0.5)
check(not golem.vivo and S.d.stats.chefes >= 1 and S.d.missao.i == 8, "the Golem falls; boss counted; mission 7 done")
check(S.d.moedas >= moedasAntes + C.INIMIGOS.golem.moedas, "the boss pays its coins")

-- ---------------------------------------------------------------- mana, flight, rate limit
S.mana = 0
AVANCAR(2)
check(S.mana > 0, "mana regenerates (" .. math.floor(S.mana) .. ")")
S.d.nivel = 1
Jogo.aoAcao(p, "voo", true)
check(not S.voando, "no flight before its level")
S.d.nivel = C.MOVIMENTO.vooNivel
S.mana = 20
Jogo.aoAcao(p, "voo", true)
check(S.voando and p.Character:FindFirstChild("Vassoura") ~= nil, "flight on: the knight rides a broom (everyone sees it)")
Jogo.aoAcao(p, "vassoura", false)
check(p.Character:FindFirstChild("Vassoura") ~= nil, "the broom stays while flying")
AVANCAR(6)
check(not S.voando and p:GetAttribute("Voando") == false and p.Character:FindFirstChild("Vassoura") == nil, "flight ends when the mana runs out (the broom lands)")
local nv0 = S.d.nivel
S.d.nivel = 1
AVANCAR(0.2)
Jogo.aoAcao(p, "vassoura", true)
check(p.Character:FindFirstChild("Vassoura") == nil, "no broom before the gliding level")
S.d.nivel = nv0
local n1 = S.d.stats.magias
S.cds = {}
for i = 1, 200 do Jogo.aoAcao(p, "magia", 1, hrp.Position + V(0, 0, -20)) end
check(S.d.stats.magias - n1 <= 2, "spam is limited by the cooldown")

-- ---------------------------------------------------------------- Robux shop
do
	local IDS = require(game:GetService("ReplicatedStorage").RobuxIds)
	local Loja = require(script.Loja)
	IDS.vip, IDS.moedas2x, IDS.mochila, IDS.asas, IDS.saco, IDS.bau, IDS.pocaoxp = 11, 12, 13, 14, 21, 22, 23
	S.passes = {}
	-- passes owned when joining
	PASSES_DE[101] = { [11] = true }
	Loja.carregarPasses(S)
	check(S.passes.vip == true and not S.passes.asas, "owned passes are found when joining")
	local xp0, n0 = S.d.xp, S.d.nivel
	S.d.boostXp = 0
	check(Jogo.multXP(S) == 1 + C.ROBUX.passes.vip.xp, "VIP: +25% XP")
	local m0 = S.d.moedas
	Jogo.ganharMoedas(S, 100)
	check(S.d.moedas - m0 == 125, "VIP: +25% coins")
	-- a pass bought during the game
	Loja.passeComprado(p, 13, true)
	Loja.passeComprado(p, 14, true)
	Loja.passeComprado(p, 12, false)
	check(S.passes.mochila and Jogo.invMax(S) == 80 and Jogo.nivelVoo(S) == 1 and not S.passes.moedas2x, "passes bought in game: bigger bag, wings; a cancelled purchase gives nothing")
	-- developer products: granted once, saved before Roblox is told
	local m1 = S.d.moedas
	local r1 = Loja.processar({ PlayerId = 101, ProductId = 22, PurchaseId = "compra-1" })
	check(r1 == "ProductPurchaseDecision.PurchaseGranted" and S.d.moedas == m1 + 3000 and LOJA_DADOS["u101"].moedas == S.d.moedas, "coin chest: granted and saved")
	local r2 = Loja.processar({ PlayerId = 101, ProductId = 22, PurchaseId = "compra-1" })
	check(r2 == "ProductPurchaseDecision.PurchaseGranted" and S.d.moedas == m1 + 3000, "the same receipt again gives nothing twice")
	FALHAR_DATASTORE = true
	local r3 = Loja.processar({ PlayerId = 101, ProductId = 21, PurchaseId = "compra-2" })
	FALHAR_DATASTORE = false
	check(r3 == "ProductPurchaseDecision.NotProcessedYet" and S.d.moedas == m1 + 3000, "if saving fails nothing is given and Roblox retries later")
	local r4 = Loja.processar({ PlayerId = 101, ProductId = 21, PurchaseId = "compra-2" })
	check(r4 == "ProductPurchaseDecision.PurchaseGranted" and S.d.moedas == m1 + 3500, "the retry is granted")
	Loja.processar({ PlayerId = 101, ProductId = 23, PurchaseId = "compra-3" })
	check(S.d.boostXp > os.time() + 1700 and Jogo.multXP(S) == (1 + C.ROBUX.passes.vip.xp) * 2, "XP potion: double XP for 30 minutes")
	check(Loja.processar({ PlayerId = 999, ProductId = 21, PurchaseId = "x" }) == "ProductPurchaseDecision.NotProcessedYet", "a player who is not here: wait")
	check(p.Character.Head.PlacaJogador:FindFirstChildOfClass("TextLabel").Text:find("👑", 1, true) ~= nil, "VIP: golden name with a crown")
	-- exclusive items and the grimoire change
	IDS.item_lamina, IDS.trocagrimorio = 31, 32
	local nInv, trocas0 = #S.d.inv, S.d.trocas or 0
	check(Loja.processar({ PlayerId = 101, ProductId = 31, PurchaseId = "compra-item" }) == "ProductPurchaseDecision.PurchaseGranted" and S.d.inv[#S.d.inv].id == "lamina_cranio" and #S.d.inv == nInv + 1, "Robux item: the Lâmina do Crânio goes to the bag")
	check(Loja.processar({ PlayerId = 101, ProductId = 32, PurchaseId = "compra-troca" }) == "ProductPurchaseDecision.PurchaseGranted" and S.d.trocas == trocas0 + 1, "Robux grimoire change: kept until used at the temple")
	check(C.ITENS.lamina_cranio.robux and not table.concat(C.DROPS.golem.itens, ","):find("lamina_cranio"), "exclusive items never drop")
	IDS.item_lamina, IDS.trocagrimorio = 0, 0
	S.passes = {}
	S.d.boostXp = 0
	IDS.vip, IDS.moedas2x, IDS.mochila, IDS.asas, IDS.saco, IDS.bau, IDS.pocaoxp = 0, 0, 0, 0, 0, 0, 0
end

-- ---------------------------------------------------------------- finishing blows ("Finalização")
do
	C.FINALIZACAO.chance, C.FINALIZACAO.chanceChefe = FIN0[1], FIN0[2]
	S.finalVistos = {}
	Inimigos.lista = {}
	local pos = hrp.Position
	local javali = Inimigos.criar("javali", pos.X + 6, pos.Z, { centro = { pos.X + 6, pos.Z }, raio = 1 })
	local stats0 = S.d.stats.finalizacoes or 0
	local n0 = #EFEITOS
	Combate.ferirInimigo(javali, 1e5, S)
	check(javali.vivo and javali.hum.Health == 1 and javali.model:GetAttribute("Finalizavel") == true, "the first killing blow on a kind leaves it stunned at 1 HP: FINALIZE!")
	local marcou = false
	for i = n0 + 1, #EFEITOS do if EFEITOS[i][1] == "finalizavel" and EFEITOS[i][2].m == javali.model then marcou = true end end
	check(marcou and (javali.paradoAte or 0) > Combate.agora(), "every phone is told (mark) and the enemy is stunned")
	check(Combate.ferirInimigo(javali, 500, S) == 0 and javali.vivo, "hits do nothing while it waits for the finisher")
	-- a knight too far cannot finish it
	local longe = javali.root.Position + V(C.FINALIZACAO.alcance + 30, 0, 0)
	local volta = hrp.CFrame
	hrp.CFrame = CFrame.new(longe)
	AVANCAR(0.2)
	Jogo.aoAcao(p, "finalizar")
	check(javali.vivo, "too far: FINALIZAR does nothing")
	hrp.CFrame = volta
	AVANCAR(0.2) -- (the action limiter refills)
	local xp0, m0, nivel0 = S.d.xp, S.d.moedas, S.d.nivel
	n0 = #EFEITOS
	Jogo.aoAcao(p, "finalizar")
	local show = nil
	for i = n0 + 1, #EFEITOS do if EFEITOS[i][1] == "finalizacao" then show = EFEITOS[i][2] end end
	check(not javali.vivo and show and show.estilo == "pedra" and show.por == p and show.nome == C.FINALIZACOES.javali.nome, "FINALIZAR: the boar gets its own show (" .. tostring(show and show.estilo) .. ")")
	check((S.d.stats.finalizacoes or 0) == stats0 + 1, "finishing blows are counted")
	local esperado = math.floor(C.INIMIGOS.javali.moedas * (1 + 0.2 * (javali.nivel - C.INIMIGOS.javali.nivel[1])) * (1 + C.FINALIZACAO.bonus) + 0.5)
	check(S.d.moedas - m0 >= esperado - 1, "the finisher pays +" .. math.floor(C.FINALIZACAO.bonus * 100) .. "% coins (" .. (S.d.moedas - m0) .. " >= " .. esperado .. ")")
	check((S.invulAte or 0) > Combate.agora(), "nobody hits the knight during the show")
	check(javali.model.Parent ~= nil, "the body stays for the show")
	AVANCAR(C.FINALIZACAO.duracao + 0.3)
	check(javali.model.Parent == nil, "and is gone after it")
	-- nobody finishes it: it falls by itself after the window
	local lobo2 = Inimigos.criar("lobo_sombrio", pos.X + 6, pos.Z, { centro = { pos.X + 6, pos.Z }, raio = 1 })
	Combate.ferirInimigo(lobo2, 1e5, S)
	check(lobo2.vivo and lobo2.finalAte ~= nil, "a dark wolf waits for its finisher")
	n0 = #EFEITOS
	AVANCAR(C.FINALIZACAO.janela + 0.5)
	local caiu = false
	for i = n0 + 1, #EFEITOS do if EFEITOS[i][1] == "morte" and EFEITOS[i][2].m == lobo2.model then caiu = true end end
	check(not lobo2.vivo and caiu, "nobody finished it: it falls by itself (normal death)")
	-- after the first of a kind, only sometimes; never when the chance is 0
	C.FINALIZACAO.chance = 0
	local lobo3 = Inimigos.criar("lobo_sombrio", pos.X + 6, pos.Z, { centro = { pos.X + 6, pos.Z }, raio = 1 })
	Combate.ferirInimigo(lobo3, 1e5, S)
	check(not lobo3.vivo, "with chance 0 the killing blow kills at once")
	C.FINALIZACAO.chance = FIN0[1]
	-- every kind has its finisher, and bosses always offer one
	local faltam = {}
	for tipo in pairs(C.INIMIGOS) do if not C.FINALIZACOES[tipo] then table.insert(faltam, tipo) end end
	check(#faltam == 0, "every enemy kind has its own finisher" .. (#faltam > 0 and (": falta " .. table.concat(faltam, ", ")) or ""))
	local g2 = Inimigos.criar("golem", pos.X + 10, pos.Z, { centro = { pos.X + 10, pos.Z }, raio = 1 })
	Combate.ferirInimigo(g2, 1e8, S)
	check(g2.vivo and g2.finalAte and g2.finalAte - Combate.agora() > C.FINALIZACAO.janela, "the Golem always offers a (longer) finisher")
	AVANCAR(0.2)
	Jogo.aoAcao(p, "finalizar")
	check(not g2.vivo, "Colapso Ancestral")
	AVANCAR(C.FINALIZACAO.duracao + 0.5)
	C.FINALIZACAO.chance, C.FINALIZACAO.chanceChefe = 0, 0
	Inimigos.lista = {}
	S.invulAte = 0
end

-- ---------------------------------------------------------------- saving
Jogo.sair(p)
local salvo = LOJA_DADOS["u101"]
check(salvo and salvo.nivel == S.d.nivel and salvo.antimagia == true and salvo.trava == nil, "saved on leave (lock released)")
local lixo = { nivel = 9999, moedas = -5, folhas = 9, atributo = "dragao", inv = { { u = 1, id = "nada" }, { u = 2, id = "gibao" }, { u = 2, id = "gibao" } }, pontos = { forca = 1e6 }, equip = { arma = 2 }, missao = { i = 99 }, historia = C.HISTORIA }
local v = Dados.validar(lixo)
check(v.nivel == C.PERSONAGEM.nivelMax and v.moedas == 0 and v.folhas == nil and v.atributo == nil, "bad numbers and unknown grimoires are fixed")
check(#v.inv == 1 and v.equip.arma == nil and v.pontos.forca == 0 and v.missao.cacada == true, "unknown items, duplicates, wrong slots and cheated points are removed")
-- a save from before the Vale, already in the endless hunts, goes on with Chapter 4 (once)
local velho = Dados.validar({ nivel = 14, folhas = 3, atributo = "fogo", missao = { cacada = true, prog = 3 } })
check(velho.missao.i == C.missaoIndice("vale_lobos") and velho.historia == C.HISTORIA, "an old finished save gets Chapter 4")
check(Dados.validar({ nivel = 14, missao = { cacada = true }, historia = C.HISTORIA }).missao.cacada == true, "a save that finished Chapter 4 stays in the hunts")
-- a profile held by another server
LOJA_DADOS["u202"] = { nivel = 7, folhas = 2, atributo = "agua", trava = { job = "outro", t = os.time() } }
local q = NOVO_JOGADOR("Bia", 202, V(-140, 4, 30))
local dq, okq = Dados.carregar(q)
check(dq.nivel == 7 and okq == true and LOJA_DADOS["u202"].trava.job == "servidor-teste", "a stale lock is taken over after waiting")
FALHAR_DATASTORE = true
local de, oke = Dados.carregar(q)
check(oke == false and de.nivel == 1, "DataStore down: plays without saving (never overwrites)")
FALHAR_DATASTORE = false

check(#WARNINGS == 0, "no warnings")
for _, w in ipairs(WARNINGS) do print("  warn: " .. w) end
print(fails == 0 and "ALL OK" or (fails .. " FAILURES"))
