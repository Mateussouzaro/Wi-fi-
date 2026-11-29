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

-- upgrades bought with stars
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
