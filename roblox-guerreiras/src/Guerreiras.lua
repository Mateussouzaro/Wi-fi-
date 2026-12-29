-- Guerreiras (ModuleScript in ReplicatedStorage): shared data of "Guerreiras Estelares:
-- K-Pop vs Demônios": the three forms, the abilities, the waves, the upgrades, formatting.

local M = {}
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

M.FORMAS = {
	luz = { id = "luz", nome = "Forma de Luz", cor = rgb(255, 90, 200), cor2 = rgb(255, 210, 90), icone = "✨", desc = "Golpes de luz mais fortes (+30%)" },
	estrela = { id = "estrela", nome = "Forma da Estrela", cor = rgb(80, 200, 255), cor2 = rgb(180, 240, 255), icone = "⭐", desc = "Explosões de estrela mais fortes (+30%)" },
	sombra = { id = "sombra", nome = "Forma da Sombra", cor = rgb(170, 90, 255), cor2 = rgb(90, 40, 200), icone = "🌙", desc = "Ataques de sombra mais fortes (+30%)" },
}
M.ORDEM_FORMAS = { "luz", "estrela", "sombra" }

-- abilities: cooldown (s), damage, reach
M.HAB = {
	luz = { nome = "Ataque Luz", icone = "✨", cd = 0.55, dano = 22, alcance = 15, tecla = "One", finalizador = 2.6 }, -- 3-hit combo, the 3rd hit is the finisher
	estrela = { nome = "Ataque Estrela", icone = "⭐", cd = 4, dano = 55, alcance = 12, raio = 11, tecla = "Two" },
	sombra = { nome = "Ataque Sombra", icone = "🌙", cd = 5, dano = 35, alcance = 24, tecla = "Three" },
	dash = { nome = "Dash", icone = "💨", cd = 2.5, alcance = 20, tecla = "Q" },
	bloqueio = { nome = "Bloqueio", icone = "🛡️", cd = 6, duracao = 1.6, tecla = "F" },
	ultimate = { nome = "Ultimate", icone = "👑", cd = 1, dano = 220, raio = 32, tecla = "R" },
}
M.ENERGIA_MAX = 100
M.ENERGIA_POR_ACERTO = 4
M.TRANSFORMACAO_DURA = 25
M.BONUS_FORMA = 1.3
M.BONUS_TRANSFORMADA = 1.6
M.CRITICO_CHANCE = 0.12
M.CRITICO_MULT = 1.8

-- waves: minions per wave (before the player bonus), then the boss
M.ONDAS = {
	{ diabretes = 5, brutos = 0 },
	{ diabretes = 7, brutos = 1 },
	{ diabretes = 8, brutos = 2 },
	{ diabretes = 9, brutos = 3 },
	{ chefe = true },
}
M.INIMIGOS = {
	diabrete = { nome = "Diabrete", vida = 70, dano = 7, vel = 17, alcance = 5, recompensa = 5 },
	bruto = { nome = "Brutamontes", vida = 260, dano = 16, vel = 11, alcance = 7, recompensa = 15 },
}
M.CHEFE = { nome = "Demônio Supremo", vida = 5000, recompensa = 200 }

-- ---------------------------------------------------------------- the warriors and their evolution
-- each form is a warrior with her own level (XP from the demons she defeats) and evolution stage
M.GUERREIRAS = {
	luz = { nome = "Guerreira da Luz", titulo = "A líder brilhante" },
	estrela = { nome = "Guerreira da Estrela", titulo = "A atiradora das estrelas" },
	sombra = { nome = "Guerreira da Sombra", titulo = "A lâmina da noite" },
}
M.NIVEL_MAX = 50
function M.xpParaNivel(n) return 60 + 40 * n end
M.XP = { diabrete = 12, bruto = 35, chefe = 400 }
M.ESTAGIOS = {
	{ nome = "Novata", nivel = 1, moedas = 0, gemas = 0, icone = "🌱" },
	{ nome = "Guerreira", nivel = 10, moedas = 800, gemas = 0, icone = "⚔️" },
	{ nome = "Estrela", nivel = 25, moedas = 5000, gemas = 10, icone = "🌟" },
	{ nome = "Lendária", nivel = 40, moedas = 20000, gemas = 40, icone = "👑" },
}
function M.multEvolucao(estagio) return 1 + 0.15 * (estagio or 0) end -- estagio 0..3

-- ---------------------------------------------------------------- missions
-- tipo, text (%d = goal), goals by tier, coins per unit, gems
M.MISSOES = {
	{ tipo = "diabrete", texto = "Derrote %d diabretes", metas = { 10, 25, 50 }, moedasPor = 8, gemas = 1 },
	{ tipo = "bruto", texto = "Derrote %d brutamontes", metas = { 3, 6, 12 }, moedasPor = 40, gemas = 1 },
	{ tipo = "chefe", texto = "Derrote o Demônio Supremo %d vez(es)", metas = { 1, 2, 3 }, moedasPor = 500, gemas = 5 },
	{ tipo = "transformar", texto = "Transforme-se %d vezes", metas = { 2, 4, 8 }, moedasPor = 60, gemas = 1 },
	{ tipo = "ultimate", texto = "Use o Ultimate %d vezes", metas = { 2, 4, 6 }, moedasPor = 100, gemas = 2 },
	{ tipo = "combo", texto = "Faça um combo de %d hits", metas = { 20, 40, 80 }, moedasPor = 8, gemas = 2, maximo = true },
	{ tipo = "dano", texto = "Cause %d de dano", metas = { 2000, 6000, 15000 }, moedasPor = 0.08, gemas = 1 },
	{ tipo = "onda", texto = "Complete %d ondas", metas = { 2, 5, 10 }, moedasPor = 70, gemas = 1 },
}
M.MISSAO = {}
for _, m in ipairs(M.MISSOES) do M.MISSAO[m.tipo] = m end
M.MISSOES_ATIVAS = 3
function M.recompensaMissao(tipo, meta)
	local def = M.MISSAO[tipo]
	return math.floor(def.moedasPor * meta), def.gemas
end

-- daily login rewards (7-day cycle)
M.DIARIAS = {
	{ moedas = 100, gemas = 0 }, { moedas = 200, gemas = 0 }, { moedas = 300, gemas = 2 }, { moedas = 400, gemas = 0 },
	{ moedas = 600, gemas = 3 }, { moedas = 800, gemas = 0 }, { moedas = 1500, gemas = 10 },
}

-- the main mission chain: defeat the Demônio Supremo N times
M.PRINCIPAL = {
	{ meta = 1, moedas = 1000, gemas = 10, xp = 300 },
	{ meta = 3, moedas = 2500, gemas = 20, xp = 600 },
	{ meta = 5, moedas = 5000, gemas = 30, xp = 1000 },
	{ meta = 10, moedas = 10000, gemas = 50, xp = 2000 },
	{ meta = 25, moedas = 25000, gemas = 100, xp = 4000 },
	{ meta = 50, moedas = 50000, gemas = 200, xp = 8000 },
	{ meta = 100, moedas = 100000, gemas = 500, xp = 15000 },
}

-- achievements (computed from the player's stats)
M.CONQUISTAS = {
	{ nome = "Primeiro demônio", stat = "StatAbates", meta = 1 },
	{ nome = "Caçadora", stat = "StatAbates", meta = 100 },
	{ nome = "Exterminadora", stat = "StatAbates", meta = 1000 },
	{ nome = "Lenda das ruas", stat = "StatAbates", meta = 10000 },
	{ nome = "Vitória!", stat = "StatVitorias", meta = 1 },
	{ nome = "Heroína da cidade", stat = "StatVitorias", meta = 10 },
	{ nome = "Rainha dos palcos", stat = "StatVitorias", meta = 100 },
	{ nome = "Combo 30", stat = "StatCombo", meta = 30 },
	{ nome = "Combo 100", stat = "StatCombo", meta = 100 },
	{ nome = "Dano 10 mil", stat = "StatDano", meta = 10000 },
	{ nome = "Dano 1 milhão", stat = "StatDano", meta = 1000000 },
	{ nome = "Primeira transformação", stat = "StatTransf", meta = 1 },
	{ nome = "Mestra da transformação", stat = "StatTransf", meta = 100 },
	{ nome = "Luz nível 10", stat = "Nivel_luz", meta = 10 },
	{ nome = "Estrela nível 10", stat = "Nivel_estrela", meta = 10 },
	{ nome = "Sombra nível 10", stat = "Nivel_sombra", meta = 10 },
	{ nome = "Luz nível 50", stat = "Nivel_luz", meta = 50 },
	{ nome = "Estrela nível 50", stat = "Nivel_estrela", meta = 50 },
	{ nome = "Sombra nível 50", stat = "Nivel_sombra", meta = 50 },
	{ nome = "Lendária", stat = "Estagio_luz", meta = 3 },
}

-- the shop: a star chest (coins) and aura colours (gems)
M.BAU = { preco = 500 }
M.AURAS = {
	{ id = "", nome = "Cor da forma", preco = 0 },
	{ id = "gelo", nome = "Aura de Gelo", preco = 20, cor = rgb(150, 230, 255), cor2 = rgb(255, 255, 255) },
	{ id = "dourada", nome = "Aura Dourada", preco = 30, cor = rgb(255, 200, 60), cor2 = rgb(255, 250, 200) },
	{ id = "arcoiris", nome = "Aura Arco-íris", preco = 50, cor = rgb(255, 80, 80), cor2 = rgb(80, 160, 255) },
	-- season pass exclusives (not sold in the shop)
	{ id = "galaxia", nome = "Aura Galáxia", preco = 0, passe = true, cor = rgb(120, 60, 255), cor2 = rgb(80, 220, 255) },
	{ id = "luavermelha", nome = "Aura Lua Vermelha", preco = 0, passe = true, cor = rgb(255, 40, 70), cor2 = rgb(255, 170, 120) },
	{ id = "estelar", nome = "Aura Estelar Lendária", preco = 0, passe = true, cor = rgb(255, 230, 120), cor2 = rgb(255, 120, 230) },
}
M.AURA = {}
for _, a in ipairs(M.AURAS) do M.AURA[a.id] = a end

-- ---------------------------------------------------------------- season pass
M.PASSE = {
	temporada = 1,
	nome = "Temporada 1: Lua Vermelha",
	fim = 1801440000, -- 2027-02-01 00:00 UTC
	niveis = 30,
	pontosPorNivel = 250,
	precoGemas = 300, -- unlock Premium with gems
	gamepassId = 0, -- put a Game Pass id here to also sell Premium for Robux
}
M.PASSE_PONTOS = { diabrete = 8, bruto = 20, chefe = 150, missao = 60, diaria = 40, onda = 15, principal = 120 }
-- rewards per level: free and premium tracks
M.PASSE_NIVEIS = {}
for n = 1, M.PASSE.niveis do
	local free, prem
	if n % 10 == 0 then
		free = { gemas = 10 }
		prem = { aura = ({ [10] = "galaxia", [20] = "luavermelha", [30] = "estelar" })[n] }
	elseif n % 5 == 0 then
		free = { bau = 1 }
		prem = { gemas = 15 + n }
	elseif n % 3 == 0 then
		free = { xp = 150 + n * 20 }
		prem = { bau = 2 }
	else
		free = { moedas = 150 + n * 30 }
		prem = { moedas = 400 + n * 80 }
	end
	M.PASSE_NIVEIS[n] = { free = free, prem = prem }
end
function M.nivelPasse(pontos) return math.min(M.PASSE.niveis, math.floor((pontos or 0) / M.PASSE.pontosPorNivel)) end
function M.textoRecompensa(r)
	if not r then return "" end
	if r.moedas then return "🪙 " .. M.formatar(r.moedas) end
	if r.gemas then return "💎 " .. r.gemas end
	if r.xp then return "⭐ " .. r.xp .. " XP" end
	if r.bau then return "🎁 Baú" .. (r.bau > 1 and (" x" .. r.bau) or "") end
	if r.aura then return "✨ " .. (M.AURA[r.aura] and M.AURA[r.aura].nome or r.aura) end
	return "?"
end

-- weekend event: double coins on Saturday and Sunday (UTC)
M.EVENTO = { nome = "Caçadores de Demônios", desc = "Moedas em DOBRO no fim de semana!" }
function M.eventoAtivo(t)
	local wd = os.date("!*t", math.floor(t)).wday -- 1 = Sunday, 7 = Saturday
	return wd == 1 or wd == 7
end
function M.eventoTroca(t)
	-- seconds until the event starts (or ends, when active)
	t = math.floor(t)
	local d = os.date("!*t", t)
	local secsToday = d.hour * 3600 + d.min * 60 + d.sec
	local untilMidnight = 86400 - secsToday
	local days
	if d.wday == 7 then days = 1 -- Saturday: ends after Sunday
	elseif d.wday == 1 then days = 0
	else days = 6 - d.wday end -- weekday: starts on Saturday
	return untilMidnight + days * 86400
end

-- upgrades bought with coins
M.MELHORIAS = {
	forca = { nome = "Força", icone = "💪", desc = "+10% de dano", max = 20 },
	vida = { nome = "Vida", icone = "❤️", desc = "+20 de vida", max = 20 },
}
function M.custoMelhoria(nivel) return math.floor(40 * (nivel + 1) ^ 1.8) end
function M.multForca(nivel) return 1 + 0.1 * (nivel or 0) end
function M.vidaMax(nivel) return 100 + 20 * (nivel or 0) end

function M.formatar(n)
	n = math.floor(tonumber(n) or 0)
	if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
	if n >= 1e4 then return string.format("%.1fK", n / 1e3) end
	return tostring(n)
end

-- Roblox's own default animations (usable in any game), for R15 and R6 avatars
M.ANIM = {
	slash = "rbxassetid://522635514",
	lunge = "rbxassetid://522638767",
	point = "rbxassetid://507770453",
	cheer = "rbxassetid://507770677",
	wave = "rbxassetid://507770239",
	danca = "rbxassetid://507776043",
}
M.ANIM_R6 = {
	slash = "rbxassetid://129967390",
	lunge = "rbxassetid://129967478",
	point = "rbxassetid://128853357",
	cheer = "rbxassetid://129423030",
	wave = "rbxassetid://128777973",
	danca = "rbxassetid://182435998",
}
-- particle textures that ship with the Roblox client
M.TEX = {
	brilho = "rbxasset://textures/particles/sparkles_main.dds",
	fogo = "rbxasset://textures/particles/fire_main.dds",
	fumaca = "rbxasset://textures/particles/smoke_main.dds",
}

return M
