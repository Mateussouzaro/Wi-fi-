-- Jogo (ModuleScript under the server Script): the RPG on top of the world.
--   players (profile, stats, mana, level, ranks), the grimoire ceremony roll, the story missions,
--   squads, items / shop / inventory, teleport obelisks, NPCs, the black-grimoire altar, weather,
--   the character's look (floating grimoire, cape, sword, shoulder plates, name plate) and the remotes.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local C = require(RS:WaitForChild("Config"))
local Dados = require(script.Parent:WaitForChild("Dados"))
local Combate = require(script.Parent:WaitForChild("Combate"))
local Inimigos = require(script.Parent:WaitForChild("Inimigos"))
local Loja = require(script.Parent:WaitForChild("Loja"))
local V = Vector3.new
local CF = CFrame.new

local M = {}
M.S = {} -- [player] = state
local R = {} -- remotes
local W = {} -- world helpers { chao(x, z), agua(x, z) }
local rng = Random.new()
local agora = Combate.agora

-- ------------------------------------------------------------------ remotes and effects
local function remotos()
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	for _, n in ipairs({ "Acao", "Estado", "Efeito", "Aviso", "Abrir" }) do
		local e = Instance.new("RemoteEvent")
		e.Name = n
		e.Parent = f
		R[n] = e
	end
	local g = Instance.new("RemoteFunction")
	g.Name = "Grimorio"
	g.Parent = f
	R.Grimorio = g
	f.Parent = RS
end
function M.efeito(nome, dados) R.Efeito:FireAllClients(nome, dados) end
function M.aviso(plr, txt, cor) R.Aviso:FireClient(plr, txt, cor) end

-- ------------------------------------------------------------------ stats
local function itemDe(S, u)
	for _, it in ipairs(S.d.inv) do if it.u == u then return it, C.ITENS[it.id] end end
end
function M.recalcular(S)
	local d = S.d
	local st = { forca = d.pontos.forca, poder = d.pontos.poder, vit = d.pontos.vit, espirito = d.pontos.espirito, vel = 0 }
	for _, slot in ipairs(C.SLOTS) do
		local u = d.equip[slot]
		if u then
			local _, def = itemDe(S, u)
			if def then for k, v in pairs(def.bonus) do st[k] = (st[k] or 0) + v end end
		end
	end
	S.stats = st
	S.vidaMax = math.floor(C.vidaMax(d.nivel, st.vit) * Combate.bonusEsquadrao(S, "vida"))
	S.manaMax = C.manaMax(d.nivel, st.espirito, d.folhas)
	S.regen = (C.PERSONAGEM.regenBase + C.PERSONAGEM.regenEsp * st.espirito) * Combate.bonusEsquadrao(S, "regen")
	S.mana = math.min(S.mana or S.manaMax, S.manaMax)
	local ch = S.plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		local f = hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
		hum.MaxHealth = S.vidaMax
		hum.Health = math.max(1, math.floor(S.vidaMax * f + 0.5))
		hum.WalkSpeed = C.MOVIMENTO.andar + st.vel
	end
	S.plr:SetAttribute("ManaMax", S.manaMax)
	S.plr:SetAttribute("Mana", math.floor(S.mana))
	S.plr:SetAttribute("Vel", st.vel)
end

local function missaoDef(S)
	if S.d.missao.cacada then return C.CACADA end
	return C.MISSOES[S.d.missao.i] or C.CACADA
end
M.missaoDef = missaoDef
local function nivelAnti(S) return S.d.folhas == 5 and C.ANTIMAGIA_NIVEL_5F or C.ANTIMAGIA_NIVEL end

-- everything the HUD and the menus show
function M.enviar(S)
	local d = S.d
	local m = missaoDef(S)
	local inv = {}
	for _, it in ipairs(d.inv) do table.insert(inv, { u = it.u, id = it.id }) end
	local _, rankNome = C.rank(d.meritos)
	local req = m.nivel and (m.antimagia and nivelAnti(S) or m.nivel) or nil
	R.Estado:FireClient(S.plr, {
		nivel = d.nivel, xp = d.xp, xpProx = C.xpPara(d.nivel), moedas = d.moedas,
		folhas = d.folhas, atributo = d.atributo, antimagia = d.antimagia, postura = S.postura,
		livres = d.livres, pontos = d.pontos, stats = S.stats, vidaMax = S.vidaMax, manaMax = S.manaMax,
		meritos = d.meritos, rank = rankNome, esquadrao = d.esquadrao,
		missao = { nome = m.nome, capitulo = m.capitulo or "Caçada", tipo = m.tipo, alvo = m.alvo, prog = d.missao.prog, qtd = m.qtd, fala = m.fala, nivel = req,
			xp = m.xp, moedas = m.moedas, cacada = d.missao.cacada or false },
		obeliscos = d.obeliscos, inv = inv, equip = d.equip, contagem = d.stats, semSalvar = S.semSalvar or false,
		passes = S.passes or {}, nivelVoo = M.nivelVoo(S), invMax = M.invMax(S), boostXp = math.max(0, (d.boostXp or 0) - os.time()),
		trocas = d.trocas or 0,
	})
	S.plr:SetAttribute("Nivel", d.nivel)
	S.plr:SetAttribute("Atributo", d.atributo)
end

-- ------------------------------------------------------------------ the character's look
local function soldar(a, b, rel)
	b.CFrame = a.CFrame * rel
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end
local function peca(pai, nome, tam, cor, mat)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = pai
	return p
end

-- the floating grimoire beside the player (the client bobs it and opens it when casting)
local function grimorio(S, ch, hrp)
	local atr = Combate.atributoAtivo(S)
	local folha = C.FOLHAS[S.d.folhas or 1]
	local m = Instance.new("Model")
	m.Name = "Grimorio"
	local anti = atr and atr.id == "antimagia"
	local corCapa = anti and Color3.fromRGB(20, 20, 24) or atr.cor:Lerp(Color3.fromRGB(40, 25, 20), 0.55)
	local capa = peca(m, "Capa", V(1.5, 1.95, 0.42), corCapa, Enum.Material.Fabric)
	capa.CFrame = hrp.CFrame
	local pag = peca(m, "Paginas", V(1.32, 1.8, 0.34), Color3.fromRGB(245, 235, 210), Enum.Material.SmoothPlastic)
	soldar(capa, pag, CF(0.06, 0, 0))
	local moldura = peca(m, "Moldura", V(1.56, 0.12, 0.46), Color3.fromRGB(210, 170, 80), Enum.Material.Metal)
	soldar(capa, moldura, CF(0, 0.93, 0))
	local moldura2 = moldura:Clone()
	moldura2.Parent = m
	soldar(capa, moldura2, CF(0, -0.93, 0))
	-- the leaves of the emblem
	local n = S.d.folhas or 1
	local corFolha = anti and Color3.fromRGB(200, 30, 40) or folha.cor
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2
		local f = peca(m, "Folha", V(0.2, 0.42, 0.06), corFolha, Enum.Material.Neon)
		soldar(capa, f, CF(-0.22, 0, 0) * CFrame.Angles(0, math.rad(-90), 0) * CF(math.sin(a) * 0.24, math.cos(a) * 0.24, 0) * CFrame.Angles(0, 0, -a))
	end
	local centro = peca(m, "Centro", V(0.14, 0.14, 0.14), corFolha, Enum.Material.Neon)
	centro.Shape = Enum.PartType.Ball
	soldar(capa, centro, CF(-0.23, 0, 0))
	local luz = Instance.new("PointLight")
	luz.Color = anti and Color3.fromRGB(255, 40, 50) or atr.cor
	luz.Range = 7
	luz.Brightness = 1.4
	luz.Parent = capa
	local junta = Instance.new("Motor6D")
	junta.Name = "GrimorioJunta"
	junta.Part0 = hrp
	junta.Part1 = capa
	junta.C0 = CF(2.4, 0.9, 0.6) * CFrame.Angles(0, math.rad(-15), 0)
	junta.Parent = hrp
	m.PrimaryPart = capa
	m:SetAttribute("Atributo", atr.id)
	m.Parent = ch
end

local function torso(ch) return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") end

function M.visual(S)
	local ch = S.plr.Character
	if not ch then return end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local tr = torso(ch)
	if not hrp or not hum or not tr then return end
	for _, n in ipairs({ "Grimorio", "Capa", "Arma", "Ombreiras", "AuraAnti" }) do
		local old = ch:FindFirstChild(n)
		if old then old:Destroy() end
	end
	local j = hrp:FindFirstChild("GrimorioJunta")
	if j then j:Destroy() end
	local aura = hrp:FindFirstChild("AuraAnti")
	if aura then aura:Destroy() end
	if S.d.atributo then grimorio(S, ch, hrp) end
	-- cape: the squad's colour, or the cape item's rarity
	local esq = S.d.esquadrao and C.esquadrao(S.d.esquadrao)
	local capaU = S.d.equip.capa
	local capaDef = capaU and select(2, itemDe(S, capaU))
	local vipCapa = S.passes and S.passes.vip
	if esq or capaDef or vipCapa then
		local cor = esq and esq.cor or (capaDef and C.RARIDADES[capaDef.raridade].cor) or Color3.fromRGB(255, 200, 70)
		local capa = peca(ch, "Capa", V(2.1, 3.3, 0.12), cor, Enum.Material.Fabric)
		soldar(tr, capa, CF(0, -0.85, 0.62) * CFrame.Angles(math.rad(8), 0, 0))
		if esq then
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Back
			g.LightInfluence = 0
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 40
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, 0, 0.5, 0)
			t.BackgroundTransparency = 1
			t.Text = esq.simbolo
			t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(255, 240, 200)
			t.Font = Enum.Font.Fantasy
			t.Parent = g
			g.Parent = capa
		end
	end
	-- sword on the back
	local armaU = S.d.equip.arma
	local armaDef = armaU and select(2, itemDe(S, armaU))
	if armaDef or (S.postura == "antimagia" and S.d.antimagia) then
		local anti = S.postura == "antimagia" and S.d.antimagia
		local m = Instance.new("Model")
		m.Name = "Arma"
		local corL = anti and Color3.fromRGB(25, 25, 28) or Color3.fromRGB(200, 205, 215)
		local corR = anti and Color3.fromRGB(200, 30, 40) or C.RARIDADES[armaDef.raridade].cor
		local tam = anti and 6.2 or 4.2
		local lamina = peca(m, "Lamina", V(0.22, tam, anti and 1.1 or 0.6), corL, Enum.Material.Metal)
		soldar(tr, lamina, CF(0, 0.2, 0.75) * CFrame.Angles(0, 0, math.rad(35)))
		local fio = peca(m, "Fio", V(0.25, tam - 0.4, 0.12), corR, Enum.Material.Neon)
		soldar(lamina, fio, CF(0, 0, anti and -0.5 or -0.28))
		local guarda = peca(m, "Guarda", V(0.4, 0.3, 1.6), Color3.fromRGB(120, 90, 40), Enum.Material.Metal)
		soldar(lamina, guarda, CF(0, -tam / 2 - 0.1, 0))
		local cabo = peca(m, "Cabo", V(0.3, 1.1, 0.3), Color3.fromRGB(60, 40, 30), Enum.Material.Wood)
		soldar(lamina, cabo, CF(0, -tam / 2 - 0.75, 0))
		m.Parent = ch
	end
	-- shoulder plates with the armour's rarity colour
	local armU = S.d.equip.armadura
	local armDef = armU and select(2, itemDe(S, armU))
	if armDef then
		local m = Instance.new("Model")
		m.Name = "Ombreiras"
		local cor = C.RARIDADES[armDef.raridade].cor:Lerp(Color3.fromRGB(70, 70, 80), 0.45)
		for _, lado in ipairs({ { "LeftUpperArm", "Left Arm" }, { "RightUpperArm", "Right Arm" } }) do
			local braco = ch:FindFirstChild(lado[1]) or ch:FindFirstChild(lado[2])
			if braco then
				local o = peca(m, "Ombro", V(1.35, 0.55, 1.35), cor, Enum.Material.Metal)
				soldar(braco, o, CF(0, braco.Size.Y / 2 - 0.05, 0))
			end
		end
		m.Parent = ch
	end
	-- the dark aura of anti-magic
	if S.postura == "antimagia" and S.d.antimagia then
		local e = Instance.new("ParticleEmitter")
		e.Name = "AuraAnti"
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(10, 10, 12), Color3.fromRGB(120, 10, 20))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 0.5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.6, 1.1)
		e.Rate = 40
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = V(0, 6, 0)
		e.Parent = hrp
	end
	M.placa(S)
end

function M.placa(S)
	local ch = S.plr.Character
	local head = ch and ch:FindFirstChild("Head")
	if not head then return end
	local old = head:FindFirstChild("PlacaJogador")
	if old then old:Destroy() end
	local g = Instance.new("BillboardGui")
	g.Name = "PlacaJogador"
	g.Size = UDim2.new(0, 190, 0, 48)
	g.StudsOffsetWorldSpace = V(0, 2.4, 0)
	g.MaxDistance = 70
	g.Adornee = head
	local function linha(txt, y, h, cor)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.new(0, 0, y, 0)
		t.Size = UDim2.new(1, 0, h, 0)
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.Text = txt
		t.TextColor3 = cor
		t.TextStrokeTransparency = 0.35
		t.Parent = g
	end
	local _, rank = C.rank(S.d.meritos)
	local esq = S.d.esquadrao and C.esquadrao(S.d.esquadrao)
	local vip = S.passes and S.passes.vip
	linha((vip and "👑 " or "") .. S.plr.DisplayName, 0, 0.42, vip and Color3.fromRGB(255, 215, 90) or Color3.fromRGB(255, 255, 255))
	linha("Nv " .. S.d.nivel .. " • " .. rank, 0.42, 0.3, Color3.fromRGB(255, 220, 140))
	if esq then linha(esq.simbolo .. " " .. esq.nome, 0.72, 0.28, esq.cor) end
	g.Parent = head
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
end

-- ------------------------------------------------------------------ progress
function M.darXP(S, n)
	local d = S.d
	n = math.floor(n * Combate.bonusEsquadrao(S, "xp") * M.multXP(S) + 0.5)
	d.xp = d.xp + n
	local subiu = false
	while d.nivel < C.PERSONAGEM.nivelMax and d.xp >= C.xpPara(d.nivel) do
		d.xp = d.xp - C.xpPara(d.nivel)
		d.nivel = d.nivel + 1
		d.livres = d.livres + C.PERSONAGEM.pontosNivel
		subiu = true
	end
	if d.nivel >= C.PERSONAGEM.nivelMax then d.xp = 0 end
	if subiu then
		M.recalcular(S)
		local ch, _, hum = Combate.personagem(S)
		if hum then hum.Health = hum.MaxHealth end
		S.mana = S.manaMax
		if ch then M.efeito("nivel", { c = ch, nivel = d.nivel }) end
		M.aviso(S.plr, "Nível " .. d.nivel .. "! +" .. C.PERSONAGEM.pontosNivel .. " pontos de atributo", Color3.fromRGB(255, 220, 120))
		for slot, nv in ipairs(C.SLOT_NIVEL) do
			if nv == d.nivel then M.aviso(S.plr, "Nova magia: " .. C.SLOT_NOME[slot] .. "!", Color3.fromRGB(200, 160, 255)) end
		end
		if d.nivel == C.MOVIMENTO.puloDuploNivel then M.aviso(S.plr, "Salto duplo desbloqueado!", Color3.fromRGB(140, 255, 200)) end
		if d.nivel == C.MOVIMENTO.planarNivel then M.aviso(S.plr, "Planar desbloqueado: segure o pulo no ar!", Color3.fromRGB(140, 255, 200)) end
		if d.nivel == M.nivelVoo(S) then M.aviso(S.plr, "🌠 Vassoura voadora desbloqueada!", Color3.fromRGB(140, 255, 200)) end
		M.placa(S)
	end
end
function M.nivelVoo(S)
	if S.passes and S.passes.asas then return 1 end
	return S.d.atributo == "vento" and C.MOVIMENTO.vooNivelVento or C.MOVIMENTO.vooNivel
end
-- Robux passes and the XP potion
function M.multXP(S)
	local m = 1
	if S.passes and S.passes.vip then m = m + C.ROBUX.passes.vip.xp end
	if (S.d.boostXp or 0) > os.time() then m = m * 2 end
	return m
end
function M.ganharMoedas(S, n)
	local m = 1
	if S.passes and S.passes.vip then m = m + C.ROBUX.passes.vip.moedas end
	if S.passes and S.passes.moedas2x then m = m + C.ROBUX.passes.moedas2x.moedas end
	S.d.moedas = S.d.moedas + math.floor(n * m + 0.5)
end
function M.invMax(S) return (S.passes and S.passes.mochila) and C.INVENTARIO_MAX_PASSE or C.INVENTARIO_MAX end

function M.darMeritos(S, n)
	local antes = C.rank(S.d.meritos)
	S.d.meritos = S.d.meritos + n
	local depois, nome = C.rank(S.d.meritos)
	if depois > antes then
		M.aviso(S.plr, "Promovido a " .. nome .. "!", Color3.fromRGB(255, 200, 80))
		local ch = Combate.personagem(S)
		if ch then M.efeito("promocao", { c = ch, nome = nome }) end
		M.placa(S)
	end
end

local function completar(S, m)
	M.aviso(S.plr, "Missão completa: " .. m.nome .. "  +" .. m.xp .. " XP  +" .. m.moedas .. " moedas", Color3.fromRGB(120, 255, 160))
	M.ganharMoedas(S, m.moedas)
	if m.antimagia then
		S.d.antimagia = true
		M.aviso(S.plr, "Você despertou a ANTI-MAGIA! Toque no botão de postura para trocar.", Color3.fromRGB(255, 60, 70))
		local ch = Combate.personagem(S)
		if ch then M.efeito("despertarAnti", { c = ch }) end
	end
	if S.d.missao.cacada then
		S.d.missao = { cacada = true, prog = 0 }
	else
		local i = S.d.missao.i + 1
		S.d.missao = i > #C.MISSOES and { cacada = true, prog = 0 } or { i = i, prog = 0 }
	end
	M.darMeritos(S, m.meritos)
	M.darXP(S, m.xp)
	-- the obelisk mission counts the obelisks already awake
	local prox = missaoDef(S)
	if prox.tipo == "obeliscos" then
		local n = 0
		for _ in pairs(S.d.obeliscos) do n = n + 1 end
		S.d.missao.prog = math.min(n, prox.qtd)
		if n >= prox.qtd then return completar(S, prox) end
	end
end

function M.progresso(S, tipo, alvo, n)
	local m = missaoDef(S)
	if m.tipo ~= tipo then return end
	if m.alvo and m.alvo ~= "qualquer" and m.alvo ~= alvo then return end
	if m.nivel and S.d.nivel < (m.antimagia and nivelAnti(S) or m.nivel) then return end
	if tipo == "obeliscos" then S.d.missao.prog = n else S.d.missao.prog = S.d.missao.prog + (n or 1) end
	if S.d.missao.prog >= m.qtd then completar(S, m) end
	M.enviar(S)
end

-- an enemy died: XP, coins and drops for everyone who helped
function M.morreu(E)
	local total = 0
	for _, v in pairs(E.contrib) do total = total + v end
	if total <= 0 then return end
	local k0 = 1 + 0.2 * (E.nivel - E.def.nivel[1])
	for plr, v in pairs(E.contrib) do
		local S = M.S[plr]
		if S and plr.Parent and (v >= total * 0.15 or v >= E.hum.MaxHealth * 0.15) then
			local k = k0
			S.d.stats.abates = S.d.stats.abates + 1
			if E.def.chefe then S.d.stats.chefes = S.d.stats.chefes + 1 end
			if E.finalizadoPor == plr then
				S.d.stats.finalizacoes = (S.d.stats.finalizacoes or 0) + 1
				k = k * (1 + C.FINALIZACAO.bonus)
			end
			M.ganharMoedas(S, E.def.moedas * k)
			M.darXP(S, E.invocado and 0 or E.def.xp * k)
			if not E.invocado then
				M.sorteio(S, E.tipo)
				M.progresso(S, "matar", E.tipo, 1)
			end
			M.enviar(S)
		end
	end
end

function M.darItem(S, id)
	if #S.d.inv >= M.invMax(S) then
		M.aviso(S.plr, "Inventário cheio!", Color3.fromRGB(255, 120, 120))
		return false
	end
	table.insert(S.d.inv, { u = S.d.prox, id = id })
	S.d.prox = S.d.prox + 1
	return true
end

function M.sorteio(S, tipo)
	local dr = C.DROPS[tipo]
	if not dr or rng:NextNumber() > dr.chance then return end
	local soma, pesos = 0, {}
	for i, id in ipairs(dr.itens) do
		local w = 1 / C.RARIDADES[C.ITENS[id].raridade].ordem ^ 2
		pesos[i] = w
		soma = soma + w
	end
	local r = rng:NextNumber() * soma
	for i, id in ipairs(dr.itens) do
		r = r - pesos[i]
		if r <= 0 then
			if M.darItem(S, id) then
				local def = C.ITENS[id]
				M.aviso(S.plr, "Item: " .. def.nome .. " (" .. def.raridade .. ")", C.RARIDADES[def.raridade].cor)
			end
			return
		end
	end
end

-- ------------------------------------------------------------------ the grimoire ceremony
local function sortearGrimorio(evitar)
	local soma = 0
	for _, f in ipairs(C.FOLHAS) do soma = soma + f.chance end
	local r = rng:NextNumber() * soma
	local folhas = 1
	for _, f in ipairs(C.FOLHAS) do
		r = r - f.chance
		if r <= 0 then folhas = f.n break end
	end
	soma = 0
	for _, a in ipairs(C.ATRIBUTOS) do soma = soma + C.ATRIBUTO_PESO[a.raridade] end
	r = rng:NextNumber() * soma
	local atributo = C.ATRIBUTOS[1].id
	for _, a in ipairs(C.ATRIBUTOS) do
		r = r - C.ATRIBUTO_PESO[a.raridade]
		if r <= 0 then atributo = a.id break end
	end
	return folhas, atributo
end

local function aplicarGrimorio(S, folhas, atributo)
	S.d.folhas, S.d.atributo = folhas, atributo
	M.recalcular(S)
	S.mana = S.manaMax
	local okv, errv = pcall(M.visual, S)
	if not okv then warn("visual: " .. tostring(errv)) end
	M.enviar(S)
	task.spawn(function() if not S.semSalvar then Dados.salvar(S.plr, S.d, false) end end)
end

function M.rolarGrimorio(S)
	if S.d.atributo then return { folhas = S.d.folhas, atributo = S.d.atributo, novo = false } end
	local folhas, atributo = sortearGrimorio()
	aplicarGrimorio(S, folhas, atributo)
	return { folhas = folhas, atributo = atributo, novo = true }
end

-- start over at the temple with another grimoire: paid with coins or with a Robux "troca";
-- the new attribute is always a different one (level, points, items and missions are kept)
function M.trocarGrimorio(S, modo)
	if not S.d.atributo then return { erro = "Você ainda não tem grimório." } end
	local T = C.TROCA_GRIMORIO
	if agora() - (S.ultimoDano or -99) < 6 then return { erro = "Não dá para trocar de grimório em combate." } end
	if modo == "moedas" then
		if S.d.moedas < T.moedas then return { erro = "Faltam " .. (T.moedas - S.d.moedas) .. " moedas para a troca." } end
		S.d.moedas = S.d.moedas - T.moedas
	elseif modo == "troca" then
		if (S.d.trocas or 0) < 1 then return { erro = "Você não tem trocas compradas." } end
		S.d.trocas = S.d.trocas - 1
	else
		return { erro = "?" }
	end
	local antigo = S.d.atributo
	local folhas, atributo = sortearGrimorio()
	for _ = 1, 40 do
		if atributo ~= antigo then break end
		folhas, atributo = sortearGrimorio()
	end
	if atributo == antigo then
		for _, a in ipairs(C.ATRIBUTOS) do if a.id ~= antigo then atributo = a.id break end end
	end
	if S.postura ~= "antimagia" then S.postura = "atributo" end
	S.cds = {}
	aplicarGrimorio(S, folhas, atributo)
	M.aviso(S.plr, "📖 Novo grimório: " .. C.atributo(atributo).nome .. "!", C.atributo(atributo).cor)
	return { folhas = folhas, atributo = atributo, novo = true, troca = true }
end

-- ------------------------------------------------------------------ actions from the client
local ACOES = {}
function ACOES.estado(S) M.enviar(S) end
function ACOES.magia(S, slot, alvo)
	local ok, msg = Combate.lancar(S, slot, alvo)
	if not ok and msg and msg ~= "recarga" and msg ~= "slot" then M.aviso(S.plr, msg, Color3.fromRGB(255, 150, 150)) end
end
function ACOES.ataque(S, olhar) Combate.atacar(S, olhar) end
function ACOES.esquiva(S) Combate.esquivar(S) end
function ACOES.pesado(S, olhar) Combate.pesado(S, olhar) end
-- FINALIZAR: the nearest stunned enemy within reach gets this knight's finishing blow
function ACOES.finalizar(S)
	local ch, hrp = Combate.personagem(S)
	if not ch then return end
	local E = Inimigos.finalizavelPerto(hrp.Position, C.FINALIZACAO.alcance + 2)
	if not E then return end
	local atr = C.atributo(S.postura == "antimagia" and "antimagia" or (S.d.atributo or ""))
	local t = agora()
	S.invulAte = math.max(S.invulAte or 0, t + C.FINALIZACAO.duracao) -- nobody hits the one finishing
	Inimigos.finalizar(E, S, atr and atr.cor2 or nil)
end
function ACOES.bloqueio(S, on) Combate.bloquear(S, on == true) end
function ACOES.voo(S, on)
	if on == true and S.d.nivel >= M.nivelVoo(S) and S.mana > 5 then S.voando = true else S.voando = false end
	S.plr:SetAttribute("Voando", S.voando)
	M.vassoura(S, S.voando)
end
-- the broom also carries a gliding knight (from the gliding level, or the flight level if lower)
function ACOES.vassoura(S, on)
	if on == true and S.d.nivel < math.min(C.MOVIMENTO.planarNivel, M.nivelVoo(S)) then return end
	if on ~= true and S.voando then return end -- (still flying: the broom stays)
	M.vassoura(S, on == true)
end

-- ------------------------------------------------------------------ the flying broom (seen by everyone)
-- a wooden handle between the legs, straw bristles behind, a glowing tip and a trail of the grimoire's colour
function M.vassoura(S, on)
	local ch = S.plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local velha = ch:FindFirstChild("Vassoura")
	if not on then
		if velha then velha:Destroy() end
		return
	end
	if velha then return end
	local atr = C.atributo(S.postura == "antimagia" and "antimagia" or (S.d.atributo or "")) or C.ATRIBUTOS[1]
	local vip = S.passes and S.passes.vip
	local m = Instance.new("Model")
	m.Name = "Vassoura"
	local base = hrp.CFrame * CFrame.new(0, -1.25, -0.4)
	local function peca(nome, tam, rel, cor, mat, forma)
		local p = Instance.new("Part")
		p.Name = nome
		p.Shape = forma or Enum.PartType.Block
		p.Size = tam
		p.Color = cor
		p.Material = mat
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = base * rel
		local w = Instance.new("WeldConstraint")
		w.Part0 = hrp
		w.Part1 = p
		w.Parent = p
		p.Parent = m
		return p
	end
	local AO_LONGO = CFrame.Angles(0, math.rad(90), 0) -- cylinders lie along X: turn them along the broom
	peca("Cabo", V(10, 0.32, 0.32), AO_LONGO, vip and Color3.fromRGB(190, 150, 60) or Color3.fromRGB(110, 72, 40), vip and Enum.Material.Metal or Enum.Material.Wood, Enum.PartType.Cylinder)
	peca("Amarra", V(0.4, 0.6, 0.6), CFrame.new(0, 0, 3.7) * AO_LONGO, Color3.fromRGB(70, 40, 25), Enum.Material.Fabric, Enum.PartType.Cylinder)
	local cerdas = peca("Cerdas", V(2.6, 1.3, 1.3), CFrame.new(0, 0, 5.1) * AO_LONGO, vip and Color3.fromRGB(255, 215, 110) or Color3.fromRGB(205, 170, 90), Enum.Material.Fabric, Enum.PartType.Cylinder)
	peca("Pontas", V(0.9, 1.65, 1.65), CFrame.new(0, 0, 6.6) * AO_LONGO, vip and Color3.fromRGB(255, 225, 140) or Color3.fromRGB(190, 155, 80), Enum.Material.Fabric, Enum.PartType.Cylinder)
	local ponta = peca("Ponta", V(0.55, 0.55, 0.55), CFrame.new(0, 0, -5.1), atr.cor2 or atr.cor, Enum.Material.Neon, Enum.PartType.Ball)
	local luz = Instance.new("PointLight")
	luz.Color = atr.cor2 or atr.cor
	luz.Range = 8
	luz.Brightness = 1.5
	luz.Parent = ponta
	-- the magic trail and sparkles behind the bristles
	local a0 = Instance.new("Attachment")
	a0.Position = V(0.6, 0, 0)
	a0.Parent = cerdas
	local a1 = Instance.new("Attachment")
	a1.Position = V(-0.6, 0, 0)
	a1.Parent = cerdas
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(atr.cor2 or atr.cor, atr.cor)
	tr.LightEmission = 0.8
	tr.Lifetime = 0.35
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	tr.Parent = cerdas
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Brilho"
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(atr.cor2 or atr.cor)
	pe.LightEmission = 1
	pe.Rate = 14
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Speed = NumberRange.new(1, 3)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Parent = cerdas
	m.Parent = ch
	return m
end
function ACOES.postura(S)
	if not S.d.antimagia then return end
	S.postura = S.postura == "antimagia" and "atributo" or "antimagia"
	M.visual(S)
	M.enviar(S)
	local ch = Combate.personagem(S)
	if ch then M.efeito("postura", { c = ch, anti = S.postura == "antimagia" }) end
end
function ACOES.ponto(S, stat)
	if type(stat) ~= "string" or S.d.pontos[stat] == nil or S.d.livres <= 0 then return end
	S.d.pontos[stat] = S.d.pontos[stat] + 1
	S.d.livres = S.d.livres - 1
	M.recalcular(S)
	M.enviar(S)
end
function ACOES.equipar(S, u)
	local it, def = itemDe(S, u)
	if not it then return end
	S.d.equip[def.slot] = u
	M.recalcular(S)
	M.visual(S)
	M.enviar(S)
end
function ACOES.desequipar(S, slot)
	if type(slot) ~= "string" or S.d.equip[slot] == nil then return end
	S.d.equip[slot] = nil
	M.recalcular(S)
	M.visual(S)
	M.enviar(S)
end
function ACOES.vender(S, u)
	local it, def = itemDe(S, u)
	if not it then return end
	for slot, eu in pairs(S.d.equip) do if eu == u then S.d.equip[slot] = nil end end
	for i, x in ipairs(S.d.inv) do if x == it then table.remove(S.d.inv, i) break end end
	S.d.moedas = S.d.moedas + C.VENDA[def.raridade]
	M.recalcular(S)
	M.visual(S)
	M.enviar(S)
end
function ACOES.comprar(S, id)
	if type(id) ~= "string" or not table.find(C.LOJA, id) then return end
	local def = C.ITENS[id]
	if S.d.moedas < def.preco then M.aviso(S.plr, "Moedas insuficientes", Color3.fromRGB(255, 150, 150)) return end
	if M.darItem(S, id) then
		S.d.moedas = S.d.moedas - def.preco
		M.aviso(S.plr, "Comprou " .. def.nome, C.RARIDADES[def.raridade].cor)
		M.enviar(S)
	end
end
function ACOES.esquadrao(S, id)
	local e = type(id) == "string" and C.esquadrao(id)
	if not e then return end
	if S.d.nivel < C.ESQUADRAO_NIVEL then M.aviso(S.plr, "Os esquadrões aceitam cavaleiros a partir do nível " .. C.ESQUADRAO_NIVEL, Color3.fromRGB(255, 150, 150)) return end
	if S.d.esquadrao == id then return end
	if S.d.esquadrao then
		if S.d.moedas < 500 then M.aviso(S.plr, "Trocar de esquadrão custa 500 moedas", Color3.fromRGB(255, 150, 150)) return end
		S.d.moedas = S.d.moedas - 500
	end
	S.d.esquadrao = id
	M.recalcular(S)
	M.visual(S)
	M.enviar(S)
	M.aviso(S.plr, "Bem-vindo aos " .. e.nome .. "! " .. e.lider .. " aguarda seus feitos.", e.cor)
end
function ACOES.teleportar(S, id)
	local ob
	for _, o in ipairs(C.OBELISCOS) do if o.id == id then ob = o end end
	if not ob or not S.d.obeliscos[id] then return end
	local t = agora()
	if t - (S.ultimoDano or -99) < 6 then M.aviso(S.plr, "Não dá para viajar em combate", Color3.fromRGB(255, 150, 150)) return end
	if t < (S.teleProx or 0) then return end
	S.teleProx = t + 3
	local ch, hrp = Combate.personagem(S)
	if not ch then return end
	M.efeito("teleObelisco", { p = hrp.Position })
	local y = W.chao(ob.pos[1] + 6, ob.pos[2] + 6)
	-- the other map may not be streamed to this phone yet: ask for it before arriving
	pcall(function() S.plr:RequestStreamAroundAsync(V(ob.pos[1] + 6, y + 4, ob.pos[2] + 6), 4) end)
	if not ch.Parent then return end
	ch:PivotTo(CF(ob.pos[1] + 6, y + 4, ob.pos[2] + 6))
	M.efeito("teleObelisco", { p = V(ob.pos[1] + 6, y + 2, ob.pos[2] + 6) })
end

local function aoAcao(plr, nome, ...)
	local S = M.S[plr]
	if not S then return end
	if not S.d.atributo and nome ~= "estado" then return end
	-- a token bucket: at most ~25 actions a second
	local t = agora()
	S.fichas = math.min(30, (S.fichas or 30) + (t - (S.fichaT or t)) * 25)
	S.fichaT = t
	if S.fichas < 1 then return end
	S.fichas = S.fichas - 1
	local f = type(nome) == "string" and ACOES[nome]
	if f then
		local ok, err = pcall(f, S, ...)
		if not ok then warn("acao " .. nome .. ": " .. tostring(err)) end
	end
end
M.aoAcao = aoAcao

-- ------------------------------------------------------------------ world props: NPCs, obelisks, altar
local function npc(def)
	local y = W.chao(def.pos[1], def.pos[2])
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = Color3.fromRGB(234, 190, 150)
	desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor = def.cor, def.cor, def.cor
	desc.LeftLegColor, desc.RightLegColor = def.cor:Lerp(Color3.new(0, 0, 0), 0.4), def.cor:Lerp(Color3.new(0, 0, 0), 0.4)
	local ok, model = false, nil
	if def.id ~= "quadro" then
		ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	end
	local root
	if def.id == "quadro" then
		model = nil
	elseif ok and model then
		model.Name = def.nome
		root = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true end end
		model:PivotTo(CF(def.pos[1], y + 3 + (hum.HipHeight or 2), def.pos[2]) * CFrame.Angles(0, math.rad(200), 0))
		local capa = peca(model, "Capa", V(2.1, 3.2, 0.12), def.cor:Lerp(Color3.fromRGB(255, 255, 255), 0.15), Enum.Material.Fabric)
		local tr = model:FindFirstChild("UpperTorso")
		if tr then capa.Anchored = true capa.CFrame = tr.CFrame * CF(0, -0.85, 0.62) * CFrame.Angles(math.rad(8), 0, 0) end
	else
		model = Instance.new("Model")
		model.Name = def.nome
		root = peca(model, "HumanoidRootPart", V(2, 6, 2), def.cor, Enum.Material.Fabric)
		root.Anchored = true
		root.CFrame = CF(def.pos[1], y + 3, def.pos[2])
	end
	if def.id == "quadro" then
		-- the squads' board: a wooden board and five banners
		model = Instance.new("Model")
		model.Name = def.nome
		root = peca(model, "Quadro", V(9, 6, 0.6), Color3.fromRGB(110, 75, 45), Enum.Material.WoodPlanks)
		root.Anchored = true
		root.CFrame = CF(def.pos[1], y + 5, def.pos[2])
		for i, e in ipairs(C.ESQUADROES) do
			local b = peca(model, "Estandarte", V(1.4, 4.2, 0.1), e.cor, Enum.Material.Fabric)
			b.Anchored = true
			b.CFrame = root.CFrame * CF(-3.6 + (i - 1) * 1.8, 0.2, -0.4)
		end
		for _, s in ipairs({ -1, 1 }) do
			local poste = peca(model, "Poste", V(0.6, 8, 0.6), Color3.fromRGB(80, 55, 35), Enum.Material.Wood)
			poste.Anchored = true
			poste.CFrame = CF(def.pos[1] + 4.8 * s, y + 4, def.pos[2])
		end
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(0, 200, 0, 46)
	g.StudsOffsetWorldSpace = V(0, def.id == "quadro" and 5 or 4, 0)
	g.MaxDistance = 80
	g.Adornee = root
	for i, txt in ipairs({ def.nome, def.papel }) do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0.5, 0)
		t.Position = UDim2.new(0, 0, (i - 1) * 0.5, 0)
		t.Font = i == 1 and Enum.Font.GothamBold or Enum.Font.Gotham
		t.TextScaled = true
		t.Text = txt
		t.TextColor3 = i == 1 and Color3.fromRGB(255, 225, 150) or Color3.fromRGB(230, 230, 240)
		t.TextStrokeTransparency = 0.3
		t.Parent = g
	end
	g.Parent = root
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = def.id == "mercador" and "Comprar" or (def.id == "quadro" and "Ver esquadrões" or "Conversar")
	pr.ObjectText = def.nome
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr.Parent = root
	pr.Triggered:Connect(function(plr)
		local S = M.S[plr]
		if not S then return end
		if def.id == "liora" then
			local m = missaoDef(S)
			R.Abrir:FireClient(plr, "dialogo", { nome = def.nome, texto = m.fala, missao = m.nome })
		elseif def.id == "mercador" then
			R.Abrir:FireClient(plr, "loja", {})
		elseif def.id == "quadro" then
			R.Abrir:FireClient(plr, "esquadroes", {})
		else
			R.Abrir:FireClient(plr, "status", {})
		end
	end)
	model:SetAttribute("NPC", def.id)
	model.Parent = workspace.Cenario
	return model
end

local function obelisco(def)
	local y = W.chao(def.pos[1], def.pos[2])
	local m = Instance.new("Model")
	m.Name = "Obelisco_" .. def.id
	local base = peca(m, "Base", V(7, 1.4, 7), Color3.fromRGB(95, 95, 100), Enum.Material.Slate)
	base.Anchored = true
	base.CanCollide = true
	base.CFrame = CF(def.pos[1], y + 0.4, def.pos[2])
	local pilar = peca(m, "Pilar", V(2.6, 13, 2.6), Color3.fromRGB(120, 118, 125), Enum.Material.Slate)
	pilar.Anchored = true
	pilar.CanCollide = true
	pilar.CFrame = base.CFrame * CF(0, 7, 0)
	local topo = peca(m, "Topo", V(2.6, 2.2, 2.6), Color3.fromRGB(120, 118, 125), Enum.Material.Slate)
	topo.Anchored = true
	topo.CFrame = pilar.CFrame * CF(0, 7.6, 0) * CFrame.Angles(0, math.rad(45), math.rad(45))
	for i = 1, 3 do
		local r = peca(m, "Runa", V(0.2, 1.2, 2.7), Color3.fromRGB(90, 90, 110), Enum.Material.Neon)
		r.Anchored = true
		r.CFrame = pilar.CFrame * CF(0, -3 + i * 2.4, 0) * CFrame.Angles(0, math.rad(i * 60), 0)
	end
	local anel = peca(m, "Anel", V(0.4, 9, 9), Color3.fromRGB(90, 90, 110), Enum.Material.Neon)
	anel.Shape = Enum.PartType.Cylinder
	anel.Transparency = 0.6
	anel.Anchored = true
	anel.CFrame = base.CFrame * CF(0, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90))
	local luz = Instance.new("PointLight")
	luz.Range = 16
	luz.Brightness = 1.2
	luz.Color = Color3.fromRGB(120, 220, 255)
	luz.Parent = pilar
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Tocar"
	pr.ObjectText = "Obelisco — " .. def.nome
	pr.MaxActivationDistance = 14
	pr.RequiresLineOfSight = false
	pr.Parent = pilar
	pr.Triggered:Connect(function(plr)
		local S = M.S[plr]
		if not S or not S.d.atributo then return end
		if not S.d.obeliscos[def.id] then
			S.d.obeliscos[def.id] = true
			M.efeito("obelisco", { p = pilar.Position, id = def.id, plr = plr })
			M.aviso(plr, "Obelisco desperto: " .. def.nome .. ". Viaje pelo Mapa!", Color3.fromRGB(120, 220, 255))
			local n = 0
			for _ in pairs(S.d.obeliscos) do n = n + 1 end
			M.progresso(S, "obeliscos", nil, n)
			M.darXP(S, 30)
			M.enviar(S)
		else
			R.Abrir:FireClient(plr, "mapa", {})
		end
	end)
	m:SetAttribute("Obelisco", def.id)
	m.Parent = workspace.Cenario
end

local function altar()
	local x, z = C.ALTAR_NEGRO[1], C.ALTAR_NEGRO[2]
	local y = W.chao(x, z)
	local m = Instance.new("Model")
	m.Name = "AltarNegro"
	local base = peca(m, "Base", V(10, 2, 10), Color3.fromRGB(50, 48, 55), Enum.Material.Slate)
	base.Anchored = true
	base.CanCollide = true
	base.CFrame = CF(x, y + 0.8, z)
	local mesa = peca(m, "Mesa", V(4, 3.5, 3), Color3.fromRGB(35, 33, 40), Enum.Material.Slate)
	mesa.Anchored = true
	mesa.CanCollide = true
	mesa.CFrame = base.CFrame * CF(0, 2.7, 0)
	local livro = peca(m, "GrimorioNegro", V(1.9, 0.5, 2.5), Color3.fromRGB(12, 12, 14), Enum.Material.Fabric)
	livro.Anchored = true
	livro.CFrame = mesa.CFrame * CF(0, 3, 0) * CFrame.Angles(math.rad(-20), 0, 0)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(10, 10, 12), Color3.fromRGB(140, 10, 20))
	e.Rate = 14
	e.Lifetime = NumberRange.new(1, 1.6)
	e.Speed = NumberRange.new(1, 2)
	e.Size = NumberSequence.new(1.6)
	e.Parent = livro
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 40, 50)
	luz.Range = 14
	luz.Brightness = 1.5
	luz.Parent = livro
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2
		local p = peca(m, "Coluna", V(1.6, 9, 1.6), Color3.fromRGB(60, 58, 66), Enum.Material.Slate)
		p.Anchored = true
		p.CanCollide = true
		p.CFrame = base.CFrame * CF(math.cos(a) * 6.5, 4.5, math.sin(a) * 6.5)
	end
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Tocar o grimório"
	pr.ObjectText = "Grimório Negro"
	pr.HoldDuration = 1.5
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	pr.Parent = livro
	pr.Triggered:Connect(function(plr)
		local S = M.S[plr]
		if not S then return end
		local m2 = missaoDef(S)
		if S.d.antimagia then
			M.aviso(plr, "O grimório negro já escolheu você.", Color3.fromRGB(255, 80, 90))
		elseif m2.tipo ~= "coletar" then
			M.aviso(plr, "O grimório negro não reage... (continue a história com a Capitã Liora)", Color3.fromRGB(200, 200, 210))
		elseif S.d.nivel < nivelAnti(S) then
			M.aviso(plr, "O vazio rejeita você. Volte no nível " .. nivelAnti(S) .. ".", Color3.fromRGB(255, 120, 120))
		else
			M.progresso(S, "coletar", nil, 1)
		end
	end)
	m.Parent = workspace.Cenario
end

-- the Temple of the Grimoire: a ring of pillars, a giant floating book in a beam of light,
-- small grimoires circling it (the clients make them orbit). New knights get their grimoire here.
local function templo()
	local x, z = C.TEMPLO[1], C.TEMPLO[2]
	local y = W.chao(x, z)
	local base = CF(x, y, z)
	local m = Instance.new("Model")
	m.Name = "TemploDoGrimorio"
	local function bloco(nome, tam, cor, mat, cf, forma)
		local p = peca(m, nome, tam, cor, mat)
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.CastShadow = true
		if forma then p.Shape = forma end
		p.CFrame = cf
		return p
	end
	local pedra, ouro = Color3.fromRGB(225, 220, 205), Color3.fromRGB(230, 185, 80)
	bloco("Degrau", V(1.2, 30, 30), Color3.fromRGB(150, 145, 135), Enum.Material.Slate, base * CF(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	bloco("Piso", V(1.2, 26, 26), pedra, Enum.Material.Marble, base * CF(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	local runa = bloco("Runa", V(0.2, 14, 14), ouro, Enum.Material.Neon, base * CF(0, 1.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	runa.Transparency = 0.55
	runa.CanCollide = false
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local pos = base * CF(math.cos(a) * 11, 0, math.sin(a) * 11)
		bloco("Coluna", V(2, 15, 2), pedra, Enum.Material.Marble, pos * CF(0, 9.3, 0))
		bloco("Capitel", V(2.8, 1, 2.8), ouro, Enum.Material.Metal, pos * CF(0, 17.2, 0))
		local meio = base * CF(math.cos(a + math.pi / 8) * 10.2, 18.2, math.sin(a + math.pi / 8) * 10.2)
		bloco("Arco", V(1.6, 1.2, 9), pedra, Enum.Material.Marble, CF(meio.Position, base.Position + V(0, 18.2, 0)) * CFrame.Angles(0, math.rad(90), 0))
	end
	local pedestal = bloco("Pedestal", V(4, 4.5, 4), Color3.fromRGB(120, 110, 140), Enum.Material.Slate, base * CF(0, 4.1, 0))
	-- the giant open book floating above the pedestal
	local livro = bloco("LivroGigante", V(3.6, 0.5, 5), Color3.fromRGB(120, 40, 50), Enum.Material.Fabric, base * CF(-1.9, 8.2, 0) * CFrame.Angles(0, 0, math.rad(-12)))
	livro.CanCollide = false
	local livro2 = bloco("LivroGigante", V(3.6, 0.5, 5), Color3.fromRGB(120, 40, 50), Enum.Material.Fabric, base * CF(1.9, 8.2, 0) * CFrame.Angles(0, 0, math.rad(12)))
	livro2.CanCollide = false
	for _, s in ipairs({ -1, 1 }) do
		local pg = bloco("Paginas", V(3.3, 0.4, 4.6), Color3.fromRGB(250, 240, 215), Enum.Material.SmoothPlastic, base * CF(1.8 * s, 8.55, 0) * CFrame.Angles(0, 0, math.rad(12 * s)))
		pg.CanCollide = false
	end
	local folha = bloco("Emblema", V(0.2, 1.6, 1.6), ouro, Enum.Material.Neon, base * CF(0, 9.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	folha.CanCollide = false
	local feixe = bloco("Feixe", V(70, 3, 3), Color3.fromRGB(255, 225, 150), Enum.Material.Neon, base * CF(0, 40, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
	feixe.Transparency = 0.86
	feixe.CanCollide = false
	feixe.CanQuery = false
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 215, 140)
	luz.Range = 30
	luz.Brightness = 2
	luz.Parent = folha
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 140))
	e.LightEmission = 1
	e.Rate = 25
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Speed = NumberRange.new(2, 5)
	e.Size = NumberSequence.new(0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = folha
	-- the circling grimoires (one per attribute colour)
	for i = 1, 10 do
		local atr = C.ATRIBUTOS[(i * 3) % #C.ATRIBUTOS + 1]
		local b = bloco("LivroOrbita", V(1.2, 1.6, 0.4), atr.cor:Lerp(Color3.fromRGB(40, 25, 20), 0.4), Enum.Material.Fabric, base * CF(math.cos(i) * 6, 9 + (i % 3), math.sin(i) * 6))
		b.CanCollide = false
		b.CanQuery = false
		b:SetAttribute("Indice", i)
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(0, 240, 0, 52)
	g.StudsOffsetWorldSpace = V(0, 16, 0)
	g.MaxDistance = 160
	g.Adornee = pedestal
	for i, txt in ipairs({ "Templo do Grimório", "Receba seu grimório aqui" }) do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0.5, 0)
		t.Position = UDim2.new(0, 0, (i - 1) * 0.5, 0)
		t.Font = i == 1 and Enum.Font.Fantasy or Enum.Font.GothamBold
		t.TextScaled = true
		t.Text = txt
		t.TextColor3 = i == 1 and Color3.fromRGB(255, 215, 120) or Color3.fromRGB(240, 235, 250)
		t.TextStrokeTransparency = 0.3
		t.Parent = g
	end
	g.Parent = pedestal
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Grimório"
	pr.ObjectText = "Templo do Grimório"
	pr.HoldDuration = 0.4
	pr.MaxActivationDistance = 16
	pr.RequiresLineOfSight = false
	pr.Parent = pedestal
	pr.Triggered:Connect(function(plr)
		local S = M.S[plr]
		if not S then return end
		if S.d.atributo then
			R.Abrir:FireClient(plr, "templo", {})
		else
			R.Abrir:FireClient(plr, "cerimonia", {})
		end
	end)
	m:SetAttribute("Centro", base.Position + V(0, 9, 0))
	m.Parent = workspace.Cenario
	workspace:SetAttribute("TemploPos", base.Position + V(0, 3, 0))
	return m
end
M.templo = templo

-- ------------------------------------------------------------------ players
local function aoPersonagem(S, ch)
	local hum = ch:WaitForChild("Humanoid", 10)
	if not hum then return end
	S.voando = false
	S.escudo = 0
	S.bloqueioDesde = nil
	M.recalcular(S)
	hum.Health = hum.MaxHealth
	S.mana = S.manaMax
	task.defer(function()
		local okv, errv = pcall(M.visual, S)
		if not okv then warn("visual: " .. tostring(errv)) end
	end)
	hum.Died:Connect(function() S.d.stats.mortes = S.d.stats.mortes + 1 end)
end

function M.entrar(plr)
	local d, ok = Dados.carregar(plr)
	if not plr.Parent then return end
	local S = { plr = plr, d = d, cds = {}, postura = "atributo", semSalvar = not ok, mana = 0, passes = {} }
	pcall(Loja.carregarPasses, S)
	M.S[plr] = S
	M.recalcular(S)
	S.mana = S.manaMax
	plr.CharacterAdded:Connect(function(ch) aoPersonagem(S, ch) end)
	if plr.Character then aoPersonagem(S, plr.Character) end
	M.enviar(S)
	plr:SetAttribute("Pronto", true)
	if S.semSalvar then M.aviso(plr, "Não foi possível carregar seu progresso agora: nada será salvo nesta sessão.", Color3.fromRGB(255, 140, 120)) end
	return S
end

function M.sair(plr)
	local S = M.S[plr]
	if not S then return end
	M.S[plr] = nil
	if not S.semSalvar then Dados.salvar(plr, S.d, true) end
end

function M.lista()
	local t = {}
	for _, S in pairs(M.S) do table.insert(t, S) end
	return t
end

-- ------------------------------------------------------------------ start
function M.iniciar(w)
	W = w
	remotos()
	local cen = Instance.new("Folder")
	cen.Name = "Cenario"
	cen.Parent = workspace
	Combate.iniciar({
		inimigos = function() return Inimigos.lista end,
		jogadores = M.lista,
		efeito = M.efeito,
		status = function(E) Inimigos.visual(E) end,
		ferido = function(E) Inimigos.verificar(E) end,
		finalizavel = function(E, S) return Inimigos.entrarFinal(E, S) end,
		lancou = function(S)
			S.d.stats.magias = S.d.stats.magias + 1
			M.progresso(S, "magias", nil, 1)
		end,
	})
	-- the Robux shop never stops the game if something goes wrong with it
	local okL, errL = pcall(Loja.iniciar, M)
	if not okL then warn("MagicEra: loja: " .. tostring(errL)) end
	-- players first: whatever fails below, nobody is left on the loading screen
	R.Acao.OnServerEvent:Connect(aoAcao)
	R.Grimorio.OnServerInvoke = function(plr, modo)
		local S = M.S[plr]
		if not S then return nil end
		if modo == "moedas" or modo == "troca" then return M.trocarGrimorio(S, modo) end
		return M.rolarGrimorio(S)
	end
	Players.PlayerAdded:Connect(M.entrar)
	Players.PlayerRemoving:Connect(M.sair)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(M.entrar, p) end
	game:BindToClose(function()
		for _, p in ipairs(Players:GetPlayers()) do task.spawn(M.sair, p) end
		task.wait(3)
	end)
	-- then the world props, each on its own
	local function seguro(nome, f, ...)
		local ok, err = pcall(f, ...)
		if not ok then
			warn("MagicEra: " .. nome .. ": " .. tostring(err))
			local antes = workspace:GetAttribute("MundoErro")
			workspace:SetAttribute("MundoErro", (antes and (antes .. "\n") or "") .. nome .. ": " .. string.sub(tostring(err), 1, 200))
		end
	end
	for _, def in ipairs(C.NPCS) do seguro("npc " .. def.id, npc, def) end
	for _, def in ipairs(C.OBELISCOS) do seguro("obelisco " .. def.id, obelisco, def) end
	seguro("templo", templo)
	seguro("altar", altar)
	-- mana, flight, shields (every half second)
	local acum, salvar = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acum = acum + dt
		salvar = salvar + dt
		if acum < 0.5 then return end
		local passo = acum
		acum = 0
		local t = agora()
		for _, S in pairs(M.S) do
			if S.voando then
				S.mana = S.mana - C.MOVIMENTO.vooMana * passo
				if S.mana <= 0 then
					S.mana = 0
					S.voando = false
					S.plr:SetAttribute("Voando", false)
					M.vassoura(S, false)
				end
			else
				S.mana = math.min(S.manaMax, S.mana + S.regen * passo)
			end
			S.plr:SetAttribute("Mana", math.floor(S.mana))
			if S.escudo and S.escudo > 0 and (S.escudoAte or 0) < t then
				S.escudo = 0
				local ch = Combate.personagem(S)
				if ch then M.efeito("escudoFim", { c = ch }) end
			end
			S.plr:SetAttribute("Escudo", (S.escudo and S.escudo > 0) and math.floor(S.escudo) or 0)
		end
		if salvar >= C.SALVAR_INTERVALO then
			salvar = 0
			for plr, S in pairs(M.S) do
				if not S.semSalvar then task.spawn(Dados.salvar, plr, S.d, false) end
			end
		end
	end)
	-- the weather changes every few minutes
	task.spawn(function()
		while true do
			local soma = 0
			for _, c in ipairs(C.CLIMA) do soma = soma + c.peso end
			local r = rng:NextNumber() * soma
			for _, c in ipairs(C.CLIMA) do
				r = r - c.peso
				if r <= 0 then workspace:SetAttribute("Clima", c.id) break end
			end
			task.wait(rng:NextNumber(C.CLIMA_DURACAO[1], C.CLIMA_DURACAO[2]))
		end
	end)
end

-- the enemies come once the map is built (so they never spawn inside a house or a tree)
function M.iniciarInimigos()
	Inimigos.iniciar({ chao = W.chao, agua = W.agua, livre = W.livre, jogadores = M.lista, efeito = M.efeito, morreu = M.morreu })
end

return M
