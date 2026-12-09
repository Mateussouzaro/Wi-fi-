-- Musica (ModuleScript under the client Script): the background music of MAGIC ERA (Eleven Music tracks made by
-- tools/gerar_audio.py, in AudioIds). One track at a time, chosen every second:
--   the main menu -> mus_menu; a boss alive close by -> mus_chefe; in the Vale do Crânio -> mus_vale;
--   in Aurélia -> mus_aurelia by day, mus_noite by night (the game's own hour).
-- Changes crossfade; the music goes quiet under the story's narration; Configurações can turn it off.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Config"))
local okAU, AU = pcall(function() return require(RS:WaitForChild("AudioIds", 5)) end)
if not okAU or type(AU) ~= "table" then AU = { ids = {}, dur = {} } end

local plr = Players.LocalPlayer
local M = {}
M.ligada = true
M.volume = 0.3 -- full volume of a track
M.atual = nil -- the key playing now
M.menu = false -- the main menu is on screen
M.abafar = nil -- function() -> true while the narration speaks
local sons = {}

local function som(chave)
	if sons[chave] then return sons[chave] end
	local id = AU.ids[chave]
	if not id then return nil end
	local s = Instance.new("Sound")
	s.Name = "Musica_" .. chave
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.Parent = SoundService
	sons[chave] = s
	return s
end

local function alvoVolume()
	if not M.ligada then return 0 end
	if M.abafar and M.abafar() then return M.volume * 0.3 end
	return M.volume
end

-- what should be playing now
function M.escolher()
	if M.menu then return "mus_menu" end
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return M.atual or "mus_aurelia" end
	local p = hrp.Position
	local pasta = workspace:FindFirstChild("Inimigos")
	if pasta then
		for _, m in ipairs(pasta:GetChildren()) do
			local r = m:GetAttribute("Chefe") and m:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - p).Magnitude < 150 then return "mus_chefe" end
		end
	end
	if C.regiao(p.X, p.Z) == "vale" then return "mus_vale" end
	local inicio = workspace:GetAttribute("DiaInicio")
	if inicio then
		local h = C.hora(workspace:GetServerTimeNow() - inicio)
		if h >= 19 or h < 6 then return "mus_noite" end
	end
	return "mus_aurelia"
end

-- crossfade to a track (or just fix the volume of the one playing)
function M.tocar(chave)
	local alvo = alvoVolume()
	if chave == M.atual then
		local s = sons[chave]
		if s and math.abs(s.Volume - alvo) > 0.01 then TweenService:Create(s, TweenInfo.new(0.8), { Volume = alvo }):Play() end
		return
	end
	local velho = M.atual and sons[M.atual]
	if velho then
		TweenService:Create(velho, TweenInfo.new(2), { Volume = 0 }):Play()
		task.delay(2.1, function() if velho.Volume < 0.02 and M.atual ~= velho.Name:sub(8) then velho:Stop() end end)
	end
	M.atual = chave
	local s = som(chave)
	if not s then return end
	if not s.IsPlaying then pcall(function() s:Play() end) end
	TweenService:Create(s, TweenInfo.new(2), { Volume = alvo }):Play()
end

function M.definirLigada(v)
	M.ligada = v
	M.tocar(M.atual or M.escolher())
end

function M.iniciar(opts)
	opts = opts or {}
	M.abafar = opts.abafar
	task.spawn(function()
		while true do
			local ok, err = pcall(function() M.tocar(M.escolher()) end)
			if not ok then warn("musica: " .. tostring(err)) end
			task.wait(1)
		end
	end)
end

return M
