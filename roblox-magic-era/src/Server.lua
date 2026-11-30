-- MAGIC ERA — Cavaleiros do Grimório: server (ServerScriptService).
-- Phase 1: the open world (the medieval town by the river, built from the map that was sent).
-- The next phases (movement, grimoires, magic, combat, NPCs, squads, inventory, saving) are added
-- as separate modules next to this script.

local Players = game:GetService("Players")
local Mundo = require(script:WaitForChild("Mundo"))
local MapaDados = require(script:WaitForChild("MapaDados"))
local TerrenoDados = require(script:WaitForChild("TerrenoDados"))

local PALETA = "rbxassetid://115522594208213" -- the colour atlas of the pack (Image asset)

workspace:SetAttribute("MundoProgresso", 0)
workspace:SetAttribute("MundoPronto", false)
Players.CharacterAutoLoads = false

Mundo.luz()

-- 1. the ground first (players can walk as soon as it exists)
local alt = Mundo.terreno(TerrenoDados)
local SPAWN = Vector3.new(-150, 0, 30)
SPAWN = Vector3.new(SPAWN.X, Mundo.alturaEm(TerrenoDados, alt, SPAWN.X, SPAWN.Z) + 1, SPAWN.Z)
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
Players.CharacterAutoLoads = true
for _, p in ipairs(Players:GetPlayers()) do
	if not p.Character then task.spawn(function() p:LoadCharacter() end) end
end

-- 2. then the 4.4k pieces of the town, the forest and the river banks
local placed = Mundo.modelos(MapaDados, {
	paleta = PALETA,
	progresso = function(f) workspace:SetAttribute("MundoProgresso", f) end,
})
workspace:SetAttribute("MundoProgresso", 1)
workspace:SetAttribute("MundoPronto", true)
workspace:SetAttribute("MundoPecas", placed)

_G.MagicEraTeste = { Mundo = Mundo, alt = alt, SPAWN = SPAWN, placed = placed }
