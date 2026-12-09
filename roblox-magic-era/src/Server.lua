-- MAGIC ERA — Cavaleiros do Grimório: server (ServerScriptService).
--   1. the open world: light, the ground as Terrain, the arrival point
--   2. the RPG (Jogo): remotes, players and their saved profiles, NPCs, obelisks, enemies, the boss
--   3. the 4.4k pieces of the town, the forest and the river banks (loaded while players can already join)
--   The second map, the Vale do Crânio, is joined to the east edge: its ground is written right after
--   Aurélia's, its gate and Giant Skull before the pieces, its trees and village with them.

local Players = game:GetService("Players")
local Mundo = require(script:WaitForChild("Mundo"))
local MapaDados = require(script:WaitForChild("MapaDados"))
local TerrenoDados = require(script:WaitForChild("TerrenoDados"))
local ValeDados = require(script:WaitForChild("ValeDados"))
local Jogo = require(script:WaitForChild("Jogo"))
local Combate = require(script:WaitForChild("Combate"))
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local A = require(game:GetService("ReplicatedStorage"):WaitForChild("AssetIds"))

local PALETA = "rbxassetid://115522594208213" -- the colour atlas of the pack (Image asset)

-- every step runs protected: a failure is reported on the loading screen (MundoErro) and the
-- server goes on, so players always get in
local erros = {}
local function passo(nome, f, ...)
	local res = table.pack(xpcall(f, debug.traceback, ...))
	if not res[1] then
		warn("MagicEra: " .. nome .. " falhou: " .. tostring(res[2]))
		table.insert(erros, nome .. ": " .. string.sub(tostring(res[2]), 1, 220))
		workspace:SetAttribute("MundoErro", table.concat(erros, "\n"))
		return nil
	end
	return table.unpack(res, 2, res.n)
end

-- errors in event handlers too
pcall(function()
	game:GetService("ScriptContext").Error:Connect(function(msg, trace)
		if #erros < 6 then
			table.insert(erros, string.sub(tostring(msg), 1, 200))
			workspace:SetAttribute("MundoErro", table.concat(erros, "\n"))
		end
	end)
end)

workspace:SetAttribute("MundoProgresso", 0)
workspace:SetAttribute("MundoPronto", false)
workspace:SetAttribute("Clima", "limpo")
Players.CharacterAutoLoads = false

passo("luz", Mundo.luz)

-- 1. the ground first
local alt = passo("terreno", Mundo.terreno, TerrenoDados, { praca = C.PRACA, caminhos = { C.VALE.trilha } })
-- the Vale do Crânio: its west column overwrites Aurélia's last one, so the two grounds meet
local altV = passo("vale_terreno", Mundo.terreno, ValeDados, { bordas = { oeste = false } })
if not alt then
	-- no terrain: a plain of grass so nobody falls into the void
	alt = {}
	pcall(function() workspace.Terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(760, 16, 760), Enum.Material.Grass) end)
end
local function lerAgua(D)
	local t, i = {}, 0
	for v in string.gmatch(D.AGUA, "[^,]+") do
		i = i + 1
		local n = tonumber(v)
		t[i] = n ~= -9999 and n / 2 or false
	end
	return t
end
local agua, aguaV = lerAgua(TerrenoDados), lerAgua(ValeDados)
local function noVale(x) return altV ~= nil and x >= ValeDados.X0 end
local function chao(x, z)
	if noVale(x) then return Mundo.alturaEm(ValeDados, altV, x, z) end
	return Mundo.alturaEm(TerrenoDados, alt, x, z)
end
local function temAgua(x, z)
	local D = noVale(x) and ValeDados or TerrenoDados
	local NX, NZ = D.NX or D.N, D.NZ or D.N
	local i = math.clamp(math.floor((x - D.X0) / 4), 0, NX - 1)
	local k = math.clamp(math.floor((z - D.Z0) / 4), 0, NZ - 1)
	local w = (D == ValeDados and aguaV or agua)[k * NX + i + 1]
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

-- free ground: the first thing under the point is the terrain, not a house, a tree or a rock
local paramsLivre = RaycastParams.new()
paramsLivre.FilterType = Enum.RaycastFilterType.Include
local function livre(x, z)
	local mundo = workspace:FindFirstChild("Mundo")
	paramsLivre.FilterDescendantsInstances = mundo and { workspace.Terrain, mundo } or { workspace.Terrain }
	local y = chao(x, z)
	for _, d in ipairs({ { 0, 0 }, { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 } }) do
		local hit = workspace:Raycast(Vector3.new(x + d[1], y + 80, z + d[2]), Vector3.new(0, -100, 0), paramsLivre)
		if hit and hit.Instance and hit.Instance ~= workspace.Terrain then return false end
	end
	return true
end

-- 2. the game (players can join from here on)
passo("jogo", Jogo.iniciar, { chao = chao, agua = temAgua, livre = livre })
Players.CharacterAutoLoads = true
for _, p in ipairs(Players:GetPlayers()) do
	if not p.Character then task.spawn(function() p:LoadCharacter() end) end
end

-- the Vale's landmarks: the gate on the border and the Giant Skull on its hill
passo("portao", Mundo.portao, C.VALE, chao)
passo("cranio", Mundo.cranio, C.VALE, ValeDados.CRANIO, { corpo = A.cranio_corpo, chifreE = A.cranio_chifre_e, chifreD = A.cranio_chifre_d })

-- 3. the town, the forest and the river banks; then the Vale's trees and village (same pack)
local placed, templates = passo("modelos", Mundo.modelos, MapaDados, {
	paleta = PALETA,
	progresso = function(f) workspace:SetAttribute("MundoProgresso", f) end,
})
placed = placed or 0
local placedV = templates and passo("vale_pecas", Mundo.colocar, templates, ValeDados.PECAS, "Vale") or 0
workspace:SetAttribute("ValePecas", placedV)
pcall(Combate.reiniciarParams) -- spells now collide with the buildings too
passo("inimigos", Jogo.iniciarInimigos)
workspace:SetAttribute("MundoProgresso", 1)
workspace:SetAttribute("MundoPronto", true)
workspace:SetAttribute("MundoPecas", placed)

_G.MagicEraTeste = { Mundo = Mundo, Jogo = Jogo, Combate = Combate, alt = alt, altV = altV, SPAWN = SPAWN, placed = placed, placedV = placedV, chao = chao, agua = temAgua }
