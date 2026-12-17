-- NOITE SEM NATAL: o ÚNICO dono da câmera final a cada quadro (Story: NOITE-CAMERA, bug "a câmera fica desestabilizando").
-- Dois passos no RenderStep: "NoiteCamLimpar" (antes da câmera do Roblox) tira os efeitos do quadro anterior, para ela ler
-- a câmera limpa; "NoiteCamEfeitos" (depois dela) calcula os efeitos do zero (Shared/Camera.efeitos, função pura) e os
-- aplica UMA vez. Também é o único que escreve FieldOfView. Os outros scripts pedem tremor/tranco por aqui.
-- Lobby (câmera "livre"): nenhum efeito. Trocas de câmera (esconderijo, pegou, caído, menu) misturam em TRANSICAO s.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Camera = require(Shared:WaitForChild("Camera"))

local C = Config.CAMERA
local eu = Players.LocalPlayer
local cam = workspace.CurrentCamera
local M = { fase = 0, vel = 0, peso = 0, efeitos = nil }
local ctl = Camera.novoControle()
local tremores, tranco = {}, nil
local t, fov = 0, C.FOV
local qualAntes, trocaDe, trocaEm = nil, nil, -math.huge

--- tremor por evento (amp em rad, dur em s); some sozinho
function M.tremer(amp, dur)
	if (amp or 0) <= 0 then return end
	table.insert(tremores, { amp, os.clock(), math.max(0.05, dur or 0.5) })
end

--- o tranco do susto (inclina e aperta, some depressa)
function M.tranco() tranco = os.clock() end

local function custom() return cam.CameraType == Enum.CameraType.Custom end

RunService:BindToRenderStep("NoiteCamLimpar", Enum.RenderPriority.Camera.Value - 1, function()
	local cf = cam.CFrame
	local limpo = Camera.limpar(ctl, cf, custom())
	if limpo ~= cf then cam.CFrame = limpo end
end)

RunService:BindToRenderStep("NoiteCamEfeitos", Enum.RenderPriority.Camera.Value + 1, function(dt)
	t += dt
	local agora = os.clock()
	local qual = eu:GetAttribute("CameraAtual") or (workspace:GetAttribute("Modo") == "LOBBY" and "livre" or "primeira")
	local modo = workspace:GetAttribute("Modo")
	-- ritmo dos passos e peso do balanço (suave: sem tranco ao parar/andar)
	local ch = eu.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local vel = 0
	if hrp and hum and hum.FloorMaterial ~= Enum.Material.Air then
		local v = hrp.AssemblyLinearVelocity
		vel = Vector3.new(v.X, 0, v.Z).Magnitude
	end
	if vel < 1 then vel = 0 end
	M.vel = vel
	M.fase = (M.fase + vel * dt * math.pi / C.PASSO) % (math.pi * 200)
	M.peso += (math.clamp(vel / C.BOB_VEL, 0, 1) - M.peso) * math.min(1, dt * C.BOB_SUAVE)
	for i = #tremores, 1, -1 do if agora - tremores[i][2] > tremores[i][3] then table.remove(tremores, i) end end
	if tranco and agora - tranco > C.TRANCO_DUR then tranco = nil end
	local s = workspace:FindFirstChild("Sombra")
	local dist = (s and s.Parent and s:IsA("Model")) and (s:GetPivot().Position - cam.CFrame.Position).Magnitude or math.huge
	local e = Camera.efeitos({ qual = qual, modo = modo, t = t, agora = agora, fase = M.fase, peso = M.peso,
		correndo = eu:GetAttribute("Correndo") == true, tens = (workspace:GetAttribute("Tensao") or 0) / 100, dist = dist,
		nivel = eu:GetAttribute("CfgBalanco") or C.PADRAO, reduzir = eu:GetAttribute("CfgReduzir") == true,
		tremores = tremores, tranco = tranco }, C)
	M.efeitos = e
	-- FOV: um escritor só, sempre suave
	fov += (e.fov - fov) * math.min(1, dt * C.FOV_SUAVE)
	if math.abs(cam.FieldOfView - fov) > 1e-3 then cam.FieldOfView = fov end
	-- troca de câmera: mistura a partir da última câmera mostrada
	if qual ~= qualAntes then
		if qualAntes ~= nil and not Camera.ROTEIRO[qual] then trocaDe, trocaEm = M.ultima, agora end
		qualAntes = qual
	end
	if not custom() then M.ultima = cam.CFrame return end -- roteirizada (Cliente.client escreve): não mexe
	local k = (agora - trocaEm) / C.TRANSICAO
	local final = Camera.compor(ctl, cam.CFrame, e, k < 1 and trocaDe or nil, k)
	cam.CFrame = final
	M.ultima = final
end)

return M
