-- CameraControle: o ÚNICO dono da câmera (Story: FACELESS-SISTEMAS): CFrame, FieldOfView, CameraType, CameraMode, zoom, alvo e a altura de
-- agachar. "FacelessLimpar" (antes da câmera do Roblox) tira os efeitos do quadro anterior; "FacelessCompor" (depois dela) decide qual câmera
-- vale (Shared/Camera.decidir) e aplica os efeitos UMA vez, calculados do zero. Os outros módulos só pedem: tremer, tranco, cena, assistir, girar.
local M = { fase = 0, vel = 0, peso = 0, qual = nil, dist = math.huge, estadoDele = nil, efeitos = nil, ultima = nil }
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cam = require(Shared:WaitForChild("Camera"))
local Estado = require(script.Parent:WaitForChild("Estado"))

local C, eu = Config.CAMERA, Estado.eu
local ctl = Cam.novoControle()
local tremores, tranco = {}, nil
local t, fov, agachou = 0, C.FOV, 0
local trocaDe, trocaEm = nil, -math.huge
local cena, cenaDesde = nil, 0
local porCima, debaixo = false, nil -- a cena no ar entrou por cima; debaixo = { cena, desde } que volta quando ela acabar
local yaw, pitch = 0, 0 -- olhar dentro do esconderijo
local alvo = nil -- quem estou assistindo
local parede = RaycastParams.new()
parede.FilterType = Enum.RaycastFilterType.Exclude

local function camera() return workspace.CurrentCamera end

--- tremor por evento (amp em rad, dur em s); some sozinho
function M.tremer(amp, dur) if (amp or 0) > 0 then table.insert(tremores, { amp, os.clock(), math.max(0.05, dur or 0.5) }) end end
--- tranco do susto (inclina e aperta, some depressa)
function M.tranco() tranco = os.clock() end
--- câmera roteirizada: fn(segundos) -> CFrame, fov; devolver nil termina. M.cena(nil) cancela
function M.cena(fn) cena, cenaDesde, porCima, debaixo = fn, os.clock(), false, nil end
--- o mesmo, por cima da cena que estiver no ar, que continua quando esta termina. Entra e sai no corte, sem viagem: é para usar com a tela preta
function M.cenaPorCima(fn)
	debaixo = cena and { cena, cenaDesde } or nil
	cena, cenaDesde, porCima = fn, os.clock(), true
end
function M.emCena() return cena ~= nil end
--- quem assistir (Player) quando se está fora da partida
function M.assistir(plr) alvo = plr end
--- giro do olhar dentro do esconderijo (rad)
function M.girar(dx, dy) yaw, pitch = yaw - dx, pitch - dy end

local function partes(plr)
	local ch = plr and plr.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
end

local function aplicarModo(cam, qual)
	local roteiro = Cam.ROTEIRO[qual]
	local tipo = roteiro and Enum.CameraType.Scriptable or Enum.CameraType.Custom
	if cam.CameraType ~= tipo then cam.CameraType = tipo end
	if roteiro then return end
	local m = Cam.modo(qual, C)
	if eu.CameraMode ~= Enum.CameraMode[m.modo] then eu.CameraMode = Enum.CameraMode[m.modo] end
	if m.min > eu.CameraMaxZoomDistance then
		eu.CameraMaxZoomDistance = m.max
		eu.CameraMinZoomDistance = m.min
	else
		if eu.CameraMinZoomDistance ~= m.min then eu.CameraMinZoomDistance = m.min end
		if eu.CameraMaxZoomDistance ~= m.max then eu.CameraMaxZoomDistance = m.max end
	end
	local _, _, hum = partes(qual == "espectador" and alvo or eu)
	if hum and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
end

--- em terceira pessoa as paredes de verdade são caixas invisíveis: a câmera do Roblox não as vê, então a aproximação é daqui
local function trazer(cam, base)
	local foco = cam.Focus.Position
	local d = base.Position - foco
	if d.Magnitude < 1 then return nil end
	local ignora = {}
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do if p.Character then table.insert(ignora, p.Character) end end
	parede.FilterDescendantsInstances = Estado.semVazadas(ignora)
	local r = workspace:Raycast(foco, d, parede)
	if not r then return nil end
	local n = math.max(0.5, (r.Position - foco).Magnitude - C.PAREDE)
	return CFrame.new(foco + d.Unit * n) * base.Rotation
end

function M.limpar()
	local cam = camera()
	local cf = cam.CFrame
	local limpo = Cam.limpar(ctl, cf, cam.CameraType == Enum.CameraType.Custom)
	if limpo ~= cf then cam.CFrame = limpo end
end

--- depois da câmera do Roblox
function M.compor(dt)
	local cam, agora = camera(), os.clock()
	t = t + dt
	local escondido = eu:GetAttribute("EscTipo")
	local cf, cenaFov
	local corte = porCima
	if cena then
		cf, cenaFov = cena(agora - cenaDesde)
		if not cf and porCima then
			local volta = debaixo
			cena, porCima, debaixo = volta and volta[1], false, nil
			if volta then
				cenaDesde = volta[2]
				cf, cenaFov = cena(agora - cenaDesde)
			end
		end
		if not cf then cena = nil end
	end
	local qual = Cam.decidir({ cena = cena ~= nil, escondido = escondido ~= nil, estado = Estado.vida(), modo = Estado.modo })
	if qual == "esconderijo" and not eu:GetAttribute("EscOlho") then qual = "primeira" end
	if qual ~= M.qual then
		if M.qual ~= nil and M.ultima then trocaDe, trocaEm = not corte and M.ultima or nil, agora end
		if qual == "esconderijo" then yaw, pitch = 0, 0 end
		M.qual = qual
	end
	aplicarModo(cam, qual)
	-- passo e peso do balanço, sem tranco ao parar
	local _, hrp, hum = partes(eu)
	local vel = 0
	if hrp and hum and hum.FloorMaterial ~= Enum.Material.Air then
		local v = hrp.AssemblyLinearVelocity
		vel = Vector3.new(v.X, 0, v.Z).Magnitude
	end
	if vel < 1 then vel = 0 end
	M.vel = vel
	M.fase = (M.fase + vel * dt * math.pi / C.PASSO) % (math.pi * 200)
	M.peso = M.peso + (math.clamp(vel / C.BOB_VEL, 0, 1) - M.peso) * math.min(1, dt * C.BOB_SUAVE)
	if hum then
		local abaixo = (Estado.vida() == "vivo" and eu:GetAttribute("Agachado") == true) and (eu:GetAttribute("Duto") and Config.DUTO.ALTURA or Config.JOGADOR.ALTURA_AGACHADO) or 0
		agachou = agachou + (abaixo - agachou) * math.min(1, dt * 9)
		if math.abs(agachou - abaixo) < 0.004 then agachou = abaixo end
		if math.abs(hum.CameraOffset.Y - agachou) > 1e-4 then hum.CameraOffset = Vector3.new(0, agachou, 0) end
	end
	for i = #tremores, 1, -1 do if agora - tremores[i][2] > tremores[i][3] then table.remove(tremores, i) end end
	if tranco and agora - tranco > C.TRANCO_DUR then tranco = nil end
	local cfg = Estado.config
	local e = Cam.efeitos({ qual = qual, t = t, agora = agora, fase = M.fase, peso = M.peso, correndo = eu:GetAttribute("Correndo") == true, tens = M.tensao, dist = M.dist,
		nivel = cfg.balanco, reduzir = cfg.reduzir, tremores = tremores, tranco = tranco }, C)
	M.efeitos = e
	local quer = cenaFov or e.fov
	fov = fov + (quer - fov) * math.min(1, dt * (cenaFov and 6 or C.FOV_SUAVE))
	if math.abs(cam.FieldOfView - fov) > 1e-3 then cam.FieldOfView = fov end
	local k = (agora - trocaEm) / C.TRANSICAO
	local de = k < 1 and trocaDe or nil
	local final
	if Cam.ROTEIRO[qual] then
		if qual == "esconderijo" then cf, yaw, pitch = Cam.esconderijo(escondido, eu:GetAttribute("EscOlho"), eu:GetAttribute("EscFrente"), yaw, pitch, C) end
		final = cf * CFrame.new(e.pos) * Cam.rotacao(e)
		if de then final = de:Lerp(final, Cam.suave(k)) end
		cam.Focus = final -- câmera nossa: o Roblox precisa saber onde a luz e o detalhe importam
	else
		final = Cam.compor(ctl, cam.CFrame, e, de, k, qual ~= "primeira" and trazer(cam, cam.CFrame) or nil)
	end
	cam.CFrame = final
	M.ultima = final
end

--- liga os dois passos (uma vez)
function M.iniciar()
	RunService:BindToRenderStep("FacelessLimpar", Enum.RenderPriority.Camera.Value - 1, M.limpar)
	RunService:BindToRenderStep("FacelessCompor", Enum.RenderPriority.Camera.Value + 1, M.compor)
end

return M
