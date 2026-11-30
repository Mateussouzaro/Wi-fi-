-- Movimento (ModuleScript under the client LocalScript): how the knight moves.
--   sprint (FOV kick), double jump (level 2), gliding with mana wings (hold jump in the air, level 4),
--   magic flight (level 15, Wind level 6; drains mana), the dodge dash and the dashes of spells.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local MV, K = C.MOVIMENTO, C.COMBATE
local V = Vector3.new
local plr = Players.LocalPlayer
-- gameplay timers follow the server clock (cooldowns match the server, tests can drive it)
local function relogio() return workspace:GetServerTimeNow() end

local M = {}
M.correndo = false
M.voando = false
M.planando = false
local ctx = nil -- { nivel(), atributo(), efeitos, enviar(nome, ...), aviso(txt) }
local puloDuplo = false
local noArDesde = 0
local ultimoPulo = 0
local fovBase = 70
local asas = nil
local voo = nil -- { lv, ao, att }
local empurrao = nil -- { lv, ate }
local esquivaPronta = 0

local function partes()
	local ch = plr.Character
	if not ch then return end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then return end
	return ch, hrp, hum
end

local function fov(alvo)
	local cam = workspace.CurrentCamera
	if cam then TweenService:Create(cam, TweenInfo.new(0.35), { FieldOfView = alvo }):Play() end
end

function M.velocidade()
	local vel = plr:GetAttribute("Vel") or 0
	return (M.correndo and MV.correr or MV.andar) + vel
end

function M.correr(on)
	M.correndo = on
	local _, _, hum = partes()
	if hum then hum.WalkSpeed = M.velocidade() end
	fov(on and fovBase + 9 or fovBase)
end

-- a short push of the root (dodges, spell dashes)
function M.empurrar(dir, velocidade, dur)
	local ch, hrp = partes()
	if not ch then return end
	if empurrao then empurrao.lv:Destroy() empurrao.att:Destroy() end
	local att = Instance.new("Attachment")
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = dir * velocidade
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = hrp
	empurrao = { lv = lv, att = att, ate = relogio() + dur }
end

function M.esquivar()
	local ch, hrp, hum = partes()
	if not ch or relogio() < esquivaPronta then return false end
	esquivaPronta = relogio() + K.esquivaCd
	local dir = hum.MoveDirection
	if dir.Magnitude < 0.1 then dir = -hrp.CFrame.LookVector end
	dir = V(dir.X, 0, dir.Z).Unit
	M.empurrar(dir, K.esquivaDist / 0.22, 0.22)
	ctx.enviar("esquiva")
	return true
end
function M.esquivaPronta() return math.max(0, esquivaPronta - relogio()) end

function M.investida(dir, dist)
	M.empurrar(V(dir.X, 0, dir.Z).Unit, dist / 0.3, 0.3)
end

-- ------------------------------------------------------------------ gliding wings
local function mostrarAsas(on)
	local ch, hrp = partes()
	if on and ch and not asas then
		local atr = C.atributo(ctx.atributo() or "") or C.ATRIBUTOS[1]
		asas = Instance.new("Model")
		asas.Name = "Asas"
		for _, s in ipairs({ -1, 1 }) do
			local a = Instance.new("Part")
			a.Size = V(4.2, 0.15, 1.8)
			a.Color = atr.cor
			a.Material = Enum.Material.Neon
			a.Transparency = 0.35
			a.CanCollide = false
			a.CanQuery = false
			a.CanTouch = false
			a.Massless = true
			a.CastShadow = false
			a.CFrame = hrp.CFrame * CFrame.new(2.4 * s, 0.9, 0.7) * CFrame.Angles(0, 0, 0.25 * s)
			local w = Instance.new("WeldConstraint")
			w.Part0 = hrp
			w.Part1 = a
			w.Parent = a
			a.Parent = asas
		end
		asas.Parent = ch
	elseif not on and asas then
		asas:Destroy()
		asas = nil
	end
end

-- ------------------------------------------------------------------ flight
local function pararVoo()
	if voo then
		voo.lv:Destroy()
		voo.ao:Destroy()
		voo.att:Destroy()
		voo = nil
	end
	local _, _, hum = partes()
	if hum then hum.PlatformStand = false end
	mostrarAsas(false)
end

function M.voar(on)
	if on then
		if ctx.nivel() < (ctx.atributo() == "vento" and MV.vooNivelVento or MV.vooNivel) then
			ctx.aviso("O voo mágico desbloqueia no nível " .. (ctx.atributo() == "vento" and MV.vooNivelVento or MV.vooNivel))
			return
		end
		if (plr:GetAttribute("Mana") or 0) < 10 then ctx.aviso("Mana insuficiente para voar") return end
		local ch, hrp, hum = partes()
		if not ch then return end
		local att = Instance.new("Attachment")
		att.Parent = hrp
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0 = att
		lv.MaxForce = 1e6
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VectorVelocity = V(0, 12, 0)
		lv.Parent = hrp
		local ao = Instance.new("AlignOrientation")
		ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.Attachment0 = att
		ao.MaxTorque = 1e6
		ao.Responsiveness = 30
		ao.CFrame = hrp.CFrame
		ao.Parent = hrp
		voo = { lv = lv, ao = ao, att = att }
		hum.PlatformStand = true
		M.voando = true
		mostrarAsas(true)
		ctx.enviar("voo", true)
	else
		M.voando = false
		pararVoo()
		ctx.enviar("voo", false)
	end
end

local function puloSegurado()
	local _, _, hum = partes()
	return UIS:IsKeyDown(Enum.KeyCode.Space) or (hum and hum.Jump) or false
end

-- ------------------------------------------------------------------ start
function M.iniciar(c)
	ctx = c
	UIS.JumpRequest:Connect(function()
		local ch, hrp, hum = partes()
		if not ch or M.voando then return end
		local estado = hum:GetState()
		local noAr = estado == Enum.HumanoidStateType.Freefall or estado == Enum.HumanoidStateType.Jumping
		local agora0 = relogio()
		if noAr and not puloDuplo and agora0 - ultimoPulo > 0.22 and ctx.nivel() >= MV.puloDuploNivel then
			puloDuplo = true
			ultimoPulo = agora0
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = V(v.X, MV.pulo * 1.05, v.Z)
			ctx.efeitos.TOCAR.esquiva({ c = ch })
		elseif not noAr then
			ultimoPulo = agora0
		end
	end)
	local function ligar(ch)
		local hum = ch:WaitForChild("Humanoid", 10)
		if not hum then return end
		hum.JumpPower = MV.pulo
		hum.UseJumpPower = true
		hum.WalkSpeed = M.velocidade()
		M.voando = false
		voo = nil
		asas = nil
		hum.StateChanged:Connect(function(_, novo)
			if novo == Enum.HumanoidStateType.Landed or novo == Enum.HumanoidStateType.Running then
				puloDuplo = false
				if M.planando then M.planando = false mostrarAsas(false) end
			end
			if novo == Enum.HumanoidStateType.Freefall then noArDesde = relogio() end
		end)
	end
	if plr.Character then task.spawn(ligar, plr.Character) end
	plr.CharacterAdded:Connect(ligar)
	plr:GetAttributeChangedSignal("Voando"):Connect(function()
		if plr:GetAttribute("Voando") == false and M.voando then
			M.voando = false
			pararVoo()
			ctx.aviso("Sua mana acabou: o voo terminou")
		end
	end)
	plr:GetAttributeChangedSignal("Vel"):Connect(function()
		local _, _, hum = partes()
		if hum and not M.voando then hum.WalkSpeed = M.velocidade() end
	end)
	RunService.Heartbeat:Connect(function()
		local ch, hrp, hum = partes()
		if not ch then return end
		local agora0 = relogio()
		if empurrao and agora0 > empurrao.ate then
			empurrao.lv:Destroy()
			empurrao.att:Destroy()
			empurrao = nil
		end
		if M.voando and voo then
			local cam = workspace.CurrentCamera
			local move = hum.MoveDirection
			local subir = puloSegurado() and 1 or 0
			local vel = move * MV.vooVel
			if move.Magnitude > 0.1 and cam then vel = vel + V(0, cam.CFrame.LookVector.Y * MV.vooVel, 0) end
			vel = vel + V(0, subir * MV.vooVel * 0.7, 0)
			voo.lv.VectorVelocity = vel
			local olhar = move.Magnitude > 0.1 and move or hrp.CFrame.LookVector
			voo.ao.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + V(olhar.X, 0, olhar.Z)) * CFrame.Angles(move.Magnitude > 0.1 and -0.5 or 0, 0, 0)
			return
		end
		-- gliding: falling, jump held, unlocked
		local estado = hum:GetState()
		local v = hrp.AssemblyLinearVelocity
		local pode = ctx.nivel() >= MV.planarNivel and estado == Enum.HumanoidStateType.Freefall and v.Y < -2 and agora0 - noArDesde > 0.15
		if pode and puloSegurado() then
			if not M.planando then M.planando = true mostrarAsas(true) end
			local frente = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or hrp.CFrame.LookVector
			local h = V(frente.X, 0, frente.Z).Unit * MV.planarVel
			hrp.AssemblyLinearVelocity = V(h.X, math.max(v.Y, -MV.planarQueda), h.Z)
		elseif M.planando then
			M.planando = false
			mostrarAsas(false)
		end
	end)
end

return M
