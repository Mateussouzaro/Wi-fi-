-- MAGIC ERA — Cavaleiros do Grimório: server (ServerScriptService).
--   1. the open world: light, the ground as Terrain, the arrival point
--   2. the RPG (Jogo): remotes, players and their saved profiles, NPCs, obelisks, enemies, the boss
--   3. the 4.4k pieces of the town, the forest and the river banks (loaded while players can already join)

local Players = game:GetService("Players")
local Mundo = require(script:WaitForChild("Mundo"))
local MapaDados = require(script:WaitForChild("MapaDados"))
local TerrenoDados = require(script:WaitForChild("TerrenoDados"))
local Jogo = require(script:WaitForChild("Jogo"))
local Combate = require(script:WaitForChild("Combate"))
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local PALETA = "rbxassetid://115522594208213" -- the colour atlas of the pack (Image asset)

workspace:SetAttribute("MundoProgresso", 0)
workspace:SetAttribute("MundoPronto", false)
workspace:SetAttribute("Clima", "limpo")
Players.CharacterAutoLoads = false

Mundo.luz()

-- 1. the ground first
local alt = Mundo.terreno(TerrenoDados)
local agua = {}
do
	local i = 0
	for v in string.gmatch(TerrenoDados.AGUA, "[^,]+") do
		i = i + 1
		local n = tonumber(v)
		agua[i] = n ~= -9999 and n / 2 or false
	end
end
local function chao(x, z) return Mundo.alturaEm(TerrenoDados, alt, x, z) end
local function temAgua(x, z)
	local D = TerrenoDados
	local i = math.clamp(math.floor((x - D.X0) / 4), 0, D.N - 1)
	local k = math.clamp(math.floor((z - D.Z0) / 4), 0, D.N - 1)
	local w = agua[k * D.N + i + 1]
	return w and w > chao(x, z) or false
end

local SPAWN = Vector3.new(C.SPAWN[1], chao(C.SPAWN[1], C.SPAWN[2]) + 1, C.SPAWN[2])
do
	local sp = Instance.new("SpawnLocation")
	sp.Name = "Chegada"
	sp.Anchored = true
	sp.Size = Vector3.new(12, 1, 12)
	sp.Position = SPAWN
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Duration = 0
	sp.Parent = workspace
end

-- 2. the game (players can join from here on)
Jogo.iniciar({ chao = chao, agua = temAgua })
Players.CharacterAutoLoads = true
for _, p in ipairs(Players:GetPlayers()) do
	if not p.Character then task.spawn(function() p:LoadCharacter() end) end
end

-- 3. the town, the forest and the river banks
local placed = Mundo.modelos(MapaDados, {
	paleta = PALETA,
	progresso = function(f) workspace:SetAttribute("MundoProgresso", f) end,
})
Combate.reiniciarParams() -- spells now collide with the buildings too
workspace:SetAttribute("MundoProgresso", 1)
workspace:SetAttribute("MundoPronto", true)
workspace:SetAttribute("MundoPecas", placed)

_G.MagicEraTeste = { Mundo = Mundo, Jogo = Jogo, Combate = Combate, alt = alt, SPAWN = SPAWN, placed = placed, chao = chao, agua = temAgua }
