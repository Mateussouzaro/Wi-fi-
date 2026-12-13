-- Wild Waters: o que todo cliente vê nos barcos (Story: WILD-FATIA): motor de popa gira com o leme, hélice gira com o
-- acelerador, espuma e ondulações na popa e borrifo na proa pela velocidade, som do motor com pitch pela velocidade.
-- Só apresentação (Motor6D.Transform e Rate locais); nada disso replica nem decide jogo.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local B = Config.BARCO
local pasta = workspace:WaitForChild("Barcos")
local angHelice = {}

RunService.RenderStepped:Connect(function(dt)
	for _, b in ipairs(pasta:GetChildren()) do
		local casco = b.PrimaryPart
		local seat = b:FindFirstChild("Assento")
		local eixoM = b:FindFirstChild("EixoMotor")
		local eixoH = b:FindFirstChild("EixoHelice")
		if casco and seat then
			local acel = seat.Occupant and seat.ThrottleFloat or 0
			local leme = seat.Occupant and seat.SteerFloat or 0
			local v = casco.AssemblyLinearVelocity
			local frac = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / B.VMAX, 0, 1)
			local leM = eixoM and eixoM:FindFirstChild("MotorLeme")
			if leM then leM.Transform = CFrame.Angles(0, -leme * B.MOTOR_ANGULO, 0) end
			local mh = eixoH and eixoH:FindFirstChild("MotorHelice")
			if mh then
				local rps = seat.Occupant and (0.15 + math.abs(acel)) * B.HELICE_RPS or 0
				angHelice[b] = ((angHelice[b] or 0) + rps * 2 * math.pi * dt * (acel < 0 and -1 or 1)) % (2 * math.pi)
				mh.Transform = CFrame.Angles(0, 0, angHelice[b])
			end
			local popa, proa = casco:FindFirstChild("Popa"), casco:FindFirstChild("Proa")
			local R = B.RASTRO
			if popa then
				popa.Espuma.Rate = R.ESPUMA * frac
				popa.Ondulacao.Rate = R.ONDULACAO * math.max(frac, seat.Occupant and 0.15 or 0)
			end
			if proa then proa.Borrifo.Rate = frac > R.BORRIFO_INICIO and R.BORRIFO * (frac - R.BORRIFO_INICIO) / (1 - R.BORRIFO_INICIO) or 0 end
			local som = casco:FindFirstChild("Motor")
			if som then
				if seat.Occupant and som.SoundId ~= "" and not som.IsPlaying then som:Play() end
				if not seat.Occupant and som.IsPlaying then som:Stop() end
				som.PlaybackSpeed = B.SOM.PITCH_MIN + (B.SOM.PITCH_MAX - B.SOM.PITCH_MIN) * math.max(frac, math.abs(acel) * 0.3)
			end
		end
	end
	for b in pairs(angHelice) do if not b.Parent then angHelice[b] = nil end end
end)
