-- Movimento do cenário só no cliente (Story: ROUBE-BONITO-MAPA): puramente visual, nada replica.
--   tag "Girar"    (Model: planetas)        gira devagar em volta do próprio eixo (PivotTo, 30 Hz, só perto da câmera)
--   tag "Pulsar"   (BasePart Neon: arcos, placas) brilho que pulsa (TweenService na Transparency, vai e volta)
--   tag "Bandeira" (BasePart: bandeiras)    tremula em volta da borda do mastro (TweenService no CFrame, vai e volta)
-- Com streaming as peças entram e saem: GetInstanceAddedSignal/RemovedSignal. Tetos baixos para o celular.
local CS = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GIRO_RAD_S, GIRO_HZ, GIRO_LONGE = 0.12, 30, 900
local MAX_PULSAR, MAX_BANDEIRAS = 60, 40

local girando = {}
local tweens = {}
local nPulsar, nBandeiras = 0, 0

local function parar(o)
	local t = tweens[o]
	if t then t[1]:Cancel() if t[2] then o.CFrame = t[2] end tweens[o] = nil end
end

local function pulsar(p)
	if not p:IsA("BasePart") or tweens[p] or nPulsar >= MAX_PULSAR then return end
	nPulsar += 1
	local info = TweenInfo.new(1.1 + (nPulsar % 5) * 0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local tw = TweenService:Create(p, info, { Transparency = math.min(1, p.Transparency + 0.35) })
	tweens[p] = { tw }
	tw:Play()
end

local function bandeira(p)
	if not p:IsA("BasePart") or tweens[p] or nBandeiras >= MAX_BANDEIRAS then return end
	nBandeiras += 1
	local cf = p.CFrame
	local dobradica = cf * CFrame.new(-p.Size.X / 2, 0, 0)
	local rel = dobradica:ToObjectSpace(cf)
	local p0 = dobradica * CFrame.Angles(0, math.rad(-9), 0) * rel
	p.CFrame = p0
	local info = TweenInfo.new(0.9 + (nBandeiras % 4) * 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local tw = TweenService:Create(p, info, { CFrame = dobradica * CFrame.Angles(0, math.rad(9), 0) * rel })
	tweens[p] = { tw, cf }
	tw:Play()
end

local function ligar(tag, fn, sair)
	for _, o in ipairs(CS:GetTagged(tag)) do task.spawn(fn, o) end
	CS:GetInstanceAddedSignal(tag):Connect(fn)
	CS:GetInstanceRemovedSignal(tag):Connect(sair)
end
ligar("Pulsar", pulsar, function(o) if tweens[o] then nPulsar -= 1 end parar(o) end)
ligar("Bandeira", bandeira, function(o) if tweens[o] then nBandeiras -= 1 end parar(o) end)
ligar("Girar", function(m) if m:IsA("Model") then girando[m] = true end end, function(m) girando[m] = nil end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / GIRO_HZ then return end
	local passo = acc
	acc = 0
	local cam = workspace.CurrentCamera
	local pc = cam and cam.CFrame.Position
	for m in pairs(girando) do
		if m.Parent then
			local pv = m:GetPivot()
			if not pc or (pv.Position - pc).Magnitude < GIRO_LONGE then
				m:PivotTo(pv * CFrame.Angles(0, GIRO_RAD_S * passo, 0))
			end
		else
			girando[m] = nil
		end
	end
end)
