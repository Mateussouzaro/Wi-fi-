-- Combate (ModuleScript under the server Script): every hit is decided here, on the server.
--   * spells of the 8 kinds (projetil, area, aura, linha, investida, escudo, cura, teleporte)
--   * the 3-hit combo, dodge (invulnerable frames), block and the perfect block (counter stun)
--   * status effects on enemies (burn, slow, stun, freeze, pull, push, drain, anti-magic)
-- The client only asks ("cast slot 2 at this point"); cooldowns, mana, range and targets are checked here.

local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local P, K = C.PERSONAGEM, C.COMBATE
local V = Vector3.new

local M = {}
local ctx = nil -- { inimigos(), jogadores(), efeito(nome, dados), aviso(plr, txt, cor), ferido(E, S), lancou(S) }

function M.iniciar(c) ctx = c end
function M.agora() return workspace:GetServerTimeNow() end
local agora = M.agora

local rng = Random.new()

-- ------------------------------------------------------------------ helpers
local function personagem(S)
	local ch = S.plr.Character
	if not ch then return nil end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return nil end
	return ch, hrp, hum
end
M.personagem = personagem

local paramsMundo = nil
local function mundoParams()
	if not paramsMundo then
		paramsMundo = RaycastParams.new()
		paramsMundo.FilterType = Enum.RaycastFilterType.Include
		local lista = { workspace.Terrain }
		local mundo = workspace:FindFirstChild("Mundo")
		if mundo then table.insert(lista, mundo) end
		paramsMundo.FilterDescendantsInstances = lista
	end
	return paramsMundo
end
function M.reiniciarParams() paramsMundo = nil end

-- ground under a point (or the point itself)
function M.chao(p)
	-- from a little above the point (a tree canopy overhead must not become the ground)
	local hit = workspace:Raycast(p + V(0, 8, 0), V(0, -200, 0), mundoParams())
	if hit then return V(p.X, hit.Position.Y, p.Z) end
	return p
end

function M.atributoAtivo(S)
	if S.postura == "antimagia" and S.d.antimagia then return C.ANTIMAGIA end
	return C.atributo(S.d.atributo)
end

local function bonusEsquadrao(S, tipo)
	local e = S.d.esquadrao and C.esquadrao(S.d.esquadrao)
	if e and e.bonus == tipo then return 1 + e.valor end
	return 1
end
M.bonusEsquadrao = bonusEsquadrao

function M.escala(S) return 1 + P.danoNivel * (S.d.nivel - 1) end

-- damage of a spell before crits; anti-magic scales with strength instead of magic power
function M.danoMagia(S, base, E, anula)
	local atr = M.atributoAtivo(S)
	local folha = C.FOLHAS[S.d.folhas or 1] or C.FOLHAS[1]
	local v = base * M.escala(S)
	if atr and atr.id == "antimagia" then
		v = v * (1 + P.danoForca * S.stats.forca) * bonusEsquadrao(S, "forca")
	else
		v = v * (1 + P.danoPoder * S.stats.poder) * folha.dano * bonusEsquadrao(S, "magia")
	end
	v = v * (S.buff or 1)
	if anula and E and E.def.magico then v = v * 1.5 end
	return v
end

function M.danoCombo(S, n, aereo)
	local v = K.combo[n] * M.escala(S) * (1 + P.danoForca * S.stats.forca) * bonusEsquadrao(S, "forca")
	if aereo then v = v * K.aereoDano end
	if S.postura == "antimagia" and S.d.antimagia then v = v * 1.35 end
	return v * (S.buff or 1)
end

local function vivos()
	local t = {}
	for _, E in ipairs(ctx.inimigos()) do
		if E.vivo and E.root and E.root.Parent then table.insert(t, E) end
	end
	return t
end

-- ------------------------------------------------------------------ enemies taking hits
local function estado(E, nome, ate)
	E[nome] = math.max(E[nome] or 0, ate)
end

function M.aplicarStatus(E, ef, S, causado, origem)
	if not ef or not E.vivo then return end
	local t = agora()
	local resist = E.def.chefe and C.CHEFE_CONTROLE or 1 -- bosses shrug off most control
	local imune = E.def.chefe and t < (E.imuneAte or 0)
	if ef.queima then
		E.queimaDps = ef.queima.dps * M.escala(S)
		E.queimaDe = S
		estado(E, "queimaAte", t + ef.queima.dur)
	end
	if ef.lento then
		E.lentoPct = ef.lento.pct * resist
		estado(E, "lentoAte", t + ef.lento.dur)
	end
	if (ef.atordoa or ef.congela) and not imune then
		local dur = (ef.atordoa or ef.congela).dur * resist
		estado(E, "paradoAte", t + dur)
		E.paradoTipo = ef.atordoa and "atordoa" or "congela"
		if E.def.chefe then E.imuneAte = E.paradoAte + C.CHEFE_IMUNE end
	end
	if (ef.puxa or ef.empurra) and not E.def.chefe and origem then
		local d = E.root.Position - origem
		d = V(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then
			d = d.Unit
			local f = ef.puxa and -ef.puxa.forca or ef.empurra.forca
			pcall(function() E.root.AssemblyLinearVelocity = d * f + V(0, 18, 0) end)
		end
	end
	if ef.drena and causado and causado > 0 then M.curarJogador(S, causado * ef.drena.pct / 100, true) end
	if ef.anula then E.escudo = 0 end
	if ctx.status then ctx.status(E) end
end

-- deals damage to an enemy and reports it; returns the damage done
function M.ferirInimigo(E, valor, S, ef, origem)
	if not E.vivo then return 0 end
	local crit = rng:NextNumber() < K.critChance
	if crit then valor = valor * K.critMult end
	local defendeu = false
	if (E.guardaAte or 0) > agora() and not (ef and ef.quebra) then
		valor = valor * (1 - K.guardaReducao)
		defendeu = true
	end
	valor = math.max(1, math.floor(valor + 0.5))
	-- stunned at 1 HP waiting for a finishing blow: hits do nothing (the FINALIZAR button does)
	if E.finalAte and not E.finalizado then
		ctx.efeito("dano", { p = E.root.Position + V(0, E.raio + 1, 0), texto = "FINALIZE!", tipo = "finalize" })
		return 0
	end
	if E.escudo and E.escudo > 0 then
		local a = math.min(E.escudo, valor)
		E.escudo = E.escudo - a
		valor = valor - a
	end
	if E.hum.Health - valor <= 0 and ctx.finalizavel and ctx.finalizavel(E, S) then
		-- the killing blow leaves it at 1 HP, stunned: "FINALIZE!"
		E.contrib[S.plr] = (E.contrib[S.plr] or 0) + valor
		E.ultimoAtacante = S
		ctx.efeito("dano", { p = E.root.Position + V(0, E.raio + 1, 0), v = valor, crit = crit, m = E.model })
		return valor
	end
	E.hum.Health = math.max(0, E.hum.Health - valor)
	E.contrib[S.plr] = (E.contrib[S.plr] or 0) + valor
	E.ultimoAtacante = S
	ctx.efeito("dano", { p = E.root.Position + V(0, E.raio + 1, 0), v = valor, crit = crit, m = E.model, guarda = defendeu })
	-- a small recoil on every hit (bosses and frozen enemies do not move)
	if origem and not E.def.chefe and (E.paradoAte or 0) <= agora() and not (ef and (ef.puxa or ef.empurra)) then
		local d = E.root.Position - origem
		d = V(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then pcall(function() E.root.AssemblyLinearVelocity = d.Unit * K.recuo + V(0, 4, 0) end) end
	end
	M.aplicarStatus(E, ef, S, valor, origem)
	if ctx.ferido then ctx.ferido(E, S) end
	return valor
end

-- ------------------------------------------------------------------ players taking hits
function M.ferirJogador(S, valor, E)
	local ch, hrp, hum = personagem(S)
	if not ch then return 0 end
	local t = agora()
	S.ultimoDano = t
	if (S.invulAte or 0) > t then
		ctx.efeito("dano", { p = hrp.Position + V(0, 3, 0), texto = "Esquiva!", tipo = "esquiva" })
		return 0
	end
	if S.bloqueioDesde then
		if t - S.bloqueioDesde <= K.bloqueioPerfeito and E then
			-- perfect block: no damage and the attacker is stunned (counter-attack window)
			estado(E, "paradoAte", t + K.contraAtordoa * (E.def.chefe and 0.5 or 1))
			E.paradoTipo = "atordoa"
			if ctx.status then ctx.status(E) end
			ctx.efeito("bloqueioPerfeito", { c = ch, p = hrp.Position })
			ctx.efeito("dano", { p = hrp.Position + V(0, 3, 0), texto = "PERFEITO!", tipo = "bloqueio" })
			return 0
		end
		valor = valor * (1 - K.bloqueioReducao)
		ctx.efeito("bloqueio", { c = ch })
	end
	if S.escudo and S.escudo > 0 and (S.escudoAte or 0) > t then
		local a = math.min(S.escudo, valor)
		S.escudo = S.escudo - a
		valor = valor - a
		if S.escudo <= 0 then ctx.efeito("escudoFim", { c = ch }) end
	end
	valor = math.floor(valor + 0.5)
	if valor > 0 then
		hum:TakeDamage(valor)
		ctx.efeito("dano", { p = hrp.Position + V(0, 3, 0), v = valor, tipo = "jogador" })
	end
	return valor
end

function M.curarJogador(S, valor, silencioso)
	local ch, hrp, hum = personagem(S)
	if not ch then return end
	valor = math.floor(valor + 0.5)
	if valor <= 0 then return end
	hum.Health = math.min(hum.MaxHealth, hum.Health + valor)
	if not silencioso or valor >= 5 then ctx.efeito("dano", { p = hrp.Position + V(0, 3.5, 0), v = valor, tipo = "cura" }) end
end

-- ------------------------------------------------------------------ geometry
-- enemies along a segment: returns the first one (and the distance to it)
local function primeiroNaLinha(o, dir, L, raio)
	local best, bt = nil, L
	for _, E in ipairs(vivos()) do
		local rel = E.root.Position - o
		local t = rel:Dot(dir)
		if t > -E.raio and t < bt + E.raio then
			local perp = (rel - dir * t).Magnitude
			if perp <= raio + E.raio then
				local tt = math.max(0, t - E.raio * 0.5)
				if tt < bt or not best then best, bt = E, tt end
			end
		end
	end
	return best, bt
end
local function naLinha(o, dir, L, largura)
	local t = {}
	for _, E in ipairs(vivos()) do
		local rel = E.root.Position - o
		local a = rel:Dot(dir)
		if a > -E.raio and a < L + E.raio and (rel - dir * a).Magnitude <= largura / 2 + E.raio then table.insert(t, E) end
	end
	return t
end
local function noRaio(p, r)
	local t = {}
	for _, E in ipairs(vivos()) do
		local d = E.root.Position - p
		if V(d.X, d.Y * 0.5, d.Z).Magnitude <= r + E.raio then table.insert(t, E) end
	end
	return t
end
M.noRaio = noRaio

local function girarY(dir, graus)
	local a = math.rad(graus)
	local c, s = math.cos(a), math.sin(a)
	return V(dir.X * c - dir.Z * s, dir.Y, dir.X * s + dir.Z * c).Unit
end

-- the world blocks projectiles (walls, the hill)
local function limiteMundo(o, dir, L)
	local hit = workspace:Raycast(o, dir * L, mundoParams())
	if hit then
		local d = (hit.Position - o).Magnitude
		if d > 1 and d < L then return d end
	end
	return L
end

-- ------------------------------------------------------------------ spells
local TIPOS = {}

function TIPOS.projetil(S, m, o, dir, base)
	local qtd = m.qtd or 1
	local alvos = {}
	for i = 1, qtd do
		local d = dir
		if qtd > 1 then d = girarY(dir, -m.abertura / 2 + m.abertura * (i - 1) / (qtd - 1)) end
		local L = limiteMundo(o, d, m.alcance)
		local E, dist = primeiroNaLinha(o, d, L, m.raio)
		local fim = o + d * (E and dist or L)
		local dur = (E and dist or L) / m.vel
		table.insert(alvos, { p = fim, t = dur })
		if E then
			task.delay(dur, function()
				if E.vivo then M.ferirInimigo(E, M.danoMagia(S, m.dano, E, m.efeito and m.efeito.anula), S, m.efeito, o) end
			end)
		end
	end
	return { o = o, alvos = alvos }
end

local function pulsos(S, m, centro, raio, ticks, intervalo, atraso, segue)
	ticks = ticks or 1
	for k = 1, ticks do
		task.delay(atraso + (k - 1) * (intervalo or 0.5), function()
			local c = centro
			if segue then
				local ch, hrp = personagem(S)
				if not ch then return end
				c = hrp.Position
			end
			for _, E in ipairs(noRaio(c, raio)) do
				M.ferirInimigo(E, M.danoMagia(S, m.dano, E, m.efeito and m.efeito.anula), S, m.efeito, c)
			end
		end)
	end
end

function TIPOS.area(S, m, o, dir, base, alvo)
	local d = alvo - base
	local flat = V(d.X, 0, d.Z)
	if flat.Magnitude > m.alcance then alvo = base + flat.Unit * m.alcance end
	local p = M.chao(alvo)
	pulsos(S, m, p, m.raio, m.ticks, m.intervalo, m.atraso or 0.5, false)
	return { p = p, raio = m.raio, atraso = m.atraso or 0.5, ticks = m.ticks or 1, intervalo = m.intervalo or 0.5 }
end

function TIPOS.aura(S, m, o, dir, base)
	pulsos(S, m, base, m.raio, m.ticks, m.intervalo, 0.25, true)
	return { raio = m.raio, ticks = m.ticks or 1, intervalo = m.intervalo or 0.5 }
end

function TIPOS.linha(S, m, o, dir)
	local d = V(dir.X, 0, dir.Z)
	d = d.Magnitude > 0.01 and d.Unit or V(0, 0, -1)
	local L = limiteMundo(o, d, m.comprimento)
	for _, E in ipairs(naLinha(o, d, L, m.largura)) do
		M.ferirInimigo(E, M.danoMagia(S, m.dano, E, m.efeito and m.efeito.anula), S, m.efeito, o)
	end
	return { o = o, d = d, comp = L, larg = m.largura }
end

function TIPOS.investida(S, m, o, dir, base)
	local d = V(dir.X, 0, dir.Z)
	d = d.Magnitude > 0.01 and d.Unit or V(0, 0, -1)
	local L = limiteMundo(base, d, m.distancia)
	-- the caster's client moves the character (it owns it); the hits follow the path
	for _, E in ipairs(naLinha(base, d, L, m.largura)) do
		local tempo = math.clamp((E.root.Position - base):Dot(d) / L, 0, 1) * 0.3
		task.delay(tempo, function()
			if E.vivo then M.ferirInimigo(E, M.danoMagia(S, m.dano, E, m.efeito and m.efeito.anula), S, m.efeito, base) end
		end)
	end
	S.invulAte = math.max(S.invulAte or 0, agora() + 0.3)
	return { o = base, d = d, dist = L }
end

function TIPOS.escudo(S, m)
	S.escudo = math.floor(m.valor * M.escala(S) * (1 + P.danoPoder * S.stats.poder * 0.5))
	S.escudoAte = agora() + m.duracao
	return { dur = m.duracao, valor = S.escudo }
end

function TIPOS.cura(S, m, o, dir, base)
	local v = m.valor * M.escala(S) * (1 + P.danoPoder * S.stats.poder * 0.5)
	M.curarJogador(S, v)
	if m.raio > 0 then
		for _, S2 in ipairs(ctx.jogadores()) do
			if S2 ~= S then
				local ch2, hrp2 = personagem(S2)
				if ch2 and (hrp2.Position - base).Magnitude <= m.raio then M.curarJogador(S2, v * 0.8) end
			end
		end
	end
	return { raio = m.raio }
end

function TIPOS.teleporte(S, m, o, dir, base, alvo)
	local ch, hrp = personagem(S)
	local d = alvo - base
	local flat = V(d.X, 0, d.Z)
	if flat.Magnitude < 1 then flat = V(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z) * m.alcance end
	if flat.Magnitude > m.alcance then flat = flat.Unit * m.alcance end
	local L = limiteMundo(base, flat.Unit, flat.Magnitude)
	local destino = M.chao(base + flat.Unit * math.max(0, L - 3)) + V(0, 3.2, 0)
	hrp.CFrame = CFrame.new(destino, destino + flat.Unit)
	pulsos(S, m, destino, m.raio, 1, 0.5, 0.15, false)
	return { o = base, p = destino, raio = m.raio }
end

-- the client asks to cast slot `slot` aimed at `alvo` (a point in the world)
function M.lancar(S, slot, alvo)
	if type(slot) ~= "number" or slot ~= slot or slot < 1 or slot > 4 then return false, "slot" end
	slot = math.floor(slot)
	local ch, hrp = personagem(S)
	if not ch then return false, "morto" end
	local atr = M.atributoAtivo(S)
	if not atr then return false, "sem grimório" end
	if S.d.nivel < C.SLOT_NIVEL[slot] then return false, "Desbloqueia no nível " .. C.SLOT_NIVEL[slot] end
	local m = atr.magias[slot]
	local t = agora()
	local chave = atr.id .. slot
	if (S.cds[chave] or 0) > t + 0.05 then return false, "recarga" end
	if S.mana < m.mana then return false, "Mana insuficiente" end
	local base = hrp.Position
	if typeof(alvo) ~= "Vector3" or alvo.X ~= alvo.X or alvo.Y ~= alvo.Y or alvo.Z ~= alvo.Z then
		alvo = base + hrp.CFrame.LookVector * 30
	end
	-- an aim beyond the spell's reach is pulled back (not refused): mobile aim is loose
	local maxd = (m.alcance or m.comprimento or m.distancia or 40) + 25
	if (alvo - base).Magnitude > maxd then alvo = base + (alvo - base).Unit * maxd end
	local o = base + V(0, 1.5, 0)
	local dir = alvo - o
	if dir.Magnitude < 0.5 then dir = hrp.CFrame.LookVector end
	dir = dir.Unit
	-- projectiles fly level unless aimed clearly up or down
	if m.tipo == "projetil" and math.abs(dir.Y) < 0.25 then dir = V(dir.X, 0, dir.Z).Unit end
	S.mana = S.mana - m.mana
	S.cds[chave] = t + m.cd
	local dados = TIPOS[m.tipo](S, m, o, dir, base, alvo)
	dados.a = atr.id
	dados.s = slot
	dados.c = ch
	dados.tipo = m.tipo
	ctx.efeito("magia", dados)
	if ctx.lancou then ctx.lancou(S, slot) end
	return true
end

-- ------------------------------------------------------------------ melee, dodge, block
function M.atacar(S, olhar)
	local ch, hrp, hum = personagem(S)
	if not ch then return false end
	local t = agora()
	if t - (S.comboT or 0) < K.comboIntervalo then return false end
	if t - (S.comboT or 0) > K.comboReset then S.comboN = 0 end
	S.comboN = (S.comboN or 0) % 3 + 1
	S.comboT = t
	local frente = hrp.CFrame.LookVector
	if typeof(olhar) == "Vector3" and olhar.Magnitude > 0.1 and olhar.X == olhar.X then frente = olhar end
	frente = V(frente.X, 0, frente.Z)
	frente = frente.Magnitude > 0.01 and frente.Unit or V(0, 0, -1)
	local aereo = hum.FloorMaterial == Enum.Material.Air and hrp.AssemblyLinearVelocity.Y < -5
	local anti = S.postura == "antimagia" and S.d.antimagia
	local alcance = K.comboAlcance + (anti and 3 or 0)
	local acertos = 0
	for _, E in ipairs(vivos()) do
		local d = E.root.Position - hrp.Position
		local flat = V(d.X, 0, d.Z)
		local dist = flat.Magnitude - E.raio
		if dist <= alcance and math.abs(d.Y) < 8 + E.raio and (flat.Magnitude < 0.1 or flat.Unit:Dot(frente) > 0.2) then
			local ef = nil
			if S.comboN == 3 then ef = { empurra = { forca = K.comboEmpurra } } end
			if anti then ef = ef or {} ef.anula = {} end
			M.ferirInimigo(E, M.danoCombo(S, S.comboN, aereo) * ((anti and E.def.magico) and 1.5 or 1), S, ef, hrp.Position)
			acertos = acertos + 1
		end
	end
	ctx.efeito("combo", { c = ch, n = S.comboN, acertou = acertos > 0, anti = anti and true or false, aereo = aereo })
	return true, acertos
end

-- the heavy attack: a short wind-up, then a wide blow in front
function M.pesado(S, olhar)
	local ch, hrp = personagem(S)
	if not ch then return false end
	local t = agora()
	if t < (S.pesadoPronto or 0) then return false end
	S.pesadoPronto = t + K.pesadoCd
	local frente = hrp.CFrame.LookVector
	if typeof(olhar) == "Vector3" and olhar.Magnitude > 0.1 and olhar.X == olhar.X then frente = olhar end
	frente = V(frente.X, 0, frente.Z)
	frente = frente.Magnitude > 0.01 and frente.Unit or V(0, 0, -1)
	ctx.efeito("pesado", { c = ch, fase = "carga", p = hrp.Position, d = frente })
	task.delay(K.pesadoPreparo, function()
		local ch2, hrp2 = personagem(S)
		if not ch2 then return end
		local acertos = 0
		for _, E in ipairs(vivos()) do
			local d = E.root.Position - hrp2.Position
			local flat = V(d.X, 0, d.Z)
			if flat.Magnitude - E.raio <= K.pesadoAlcance and math.abs(d.Y) < 10 + E.raio and (flat.Magnitude < 0.1 or flat.Unit:Dot(frente) > -0.1) then
				local ef = { empurra = { forca = K.pesadoEmpurra }, atordoa = { dur = K.pesadoAtordoa }, quebra = true }
				if (E.guardaAte or 0) > agora() then
					E.guardaAte = 0
					ef.atordoa = { dur = 1.4 }
					ctx.efeito("dano", { p = E.root.Position + V(0, E.raio + 3, 0), texto = "Guarda quebrada!", tipo = "bloqueio" })
				end
				M.ferirInimigo(E, M.danoCombo(S, 3, false) * K.pesadoMult, S, ef, hrp2.Position)
				acertos = acertos + 1
			end
		end
		ctx.efeito("pesado", { c = ch2, fase = "golpe", p = hrp2.Position + frente * 5, d = frente, acertou = acertos > 0 })
	end)
	return true
end

function M.esquivar(S)
	local ch = personagem(S)
	if not ch then return false end
	local t = agora()
	if t < (S.esquivaPronta or 0) then return false end
	S.esquivaPronta = t + K.esquivaCd
	S.invulAte = t + K.esquivaInvul
	ctx.efeito("esquiva", { c = ch })
	return true
end

function M.bloquear(S, ligado)
	if ligado and personagem(S) then
		if not S.bloqueioDesde then S.bloqueioDesde = agora() end
	else
		S.bloqueioDesde = nil
	end
end

return M
