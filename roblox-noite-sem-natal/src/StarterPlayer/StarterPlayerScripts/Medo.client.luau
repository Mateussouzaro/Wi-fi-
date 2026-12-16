-- NOITE SEM NATAL: o lado do cliente do medo (Story: NOITE-FATIA): vinheta e batimento quando ele está perto, música em
-- camadas pela tensão (estado da IA + distância), eventos do servidor (risada, sino, rangido, silhueta na janela),
-- pisca-pisca da árvore e do pisca-alerta do ônibus. Sons: Ids.sons.* (originais, tools/gerar_sons.py; id 0 = silencioso):
-- portas (rangido/batida), chave, página, coração mais forte ao prender a respiração, passos do jogador na neve.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Ids = require(RS:WaitForChild("Shared"):WaitForChild("Ids"))
local Config = require(RS.Shared:WaitForChild("Config"))
local Abocanhar = require(RS.Shared:WaitForChild("Abocanhar"))
local Evento = RS:WaitForChild("Remotos"):WaitForChild("Evento")
local eu = Players.LocalPlayer
local cam = workspace.CurrentCamera

local function som(nome, grupo, volume, looped)
	local s = Instance.new("Sound")
	s.Name = nome
	local id = Ids.sons[nome] or 0
	s.SoundId = id ~= 0 and ("rbxassetid://" .. id) or ""
	s.Volume, s.Looped = volume, looped == true
	s.SoundGroup = SoundService:FindFirstChild(grupo)
	s.Parent = SoundService
	if looped and s.SoundId ~= "" then s:Play() end
	return s
end
local camadas = { ambiente = som("ambiente", "Musica", 0.5, true), tensao = som("tensao", "Musica", 0, true), perseguicao = som("perseguicao", "Musica", 0, true) }
local coracao = som("coracao", "Efeitos", 0, true)
local efeitos = { chave = som("chave", "Efeitos", 0.8), pagina = som("pagina", "Efeitos", 0.9) }
local prendendo = false -- prendendo a respiração no esconderijo: o coração dispara
local coracaoParadoAte = 0 -- NOITE-PEGOU: o coração da vítima para depois da mordida
local grito = som("grito", "Efeitos", 1)
local SINOS = { "sino", "sino_b", "sino_c" }

local function som3D(nome, pos, volume)
	local id = Ids.sons[nome] or 0
	if id == 0 then return end
	local a = Instance.new("Part")
	a.Anchored, a.CanCollide, a.CanQuery, a.Transparency, a.Size = true, false, false, 1, Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(pos)
	a.Parent = workspace
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = "rbxassetid://" .. id, volume or 1
	s.RollOffMinDistance, s.RollOffMaxDistance = 15, 220
	s.SoundGroup = SoundService:FindFirstChild("Efeitos")
	s.Parent = a
	s:Play()
	task.delay(12, function() a:Destroy() end)
end

--- tremor curto da câmera de quem está perto (depois da câmera padrão, a cada quadro, sumindo em DURACAO)
local function tremer(amp, dur)
	if amp <= 0 then return end
	local nome, t0 = "TremorPegou", os.clock()
	pcall(function() RunService:UnbindFromRenderStep(nome) end)
	RunService:BindToRenderStep(nome, Enum.RenderPriority.Camera.Value + 1, function()
		local x = 1 - (os.clock() - t0) / dur
		if x <= 0 then RunService:UnbindFromRenderStep(nome) return end
		local a = amp * x
		cam.CFrame = cam.CFrame * CFrame.Angles((math.random() * 2 - 1) * a, (math.random() * 2 - 1) * a, 0)
	end)
end

local function silhueta(pos, olhar)
	local m = Instance.new("Model")
	m.Name = "SilhuetaJanela"
	local f = Vector3.new(olhar.X, 0, olhar.Z).Unit
	local base = CFrame.lookAt(pos, pos + f)
	local function p(tam, off, cor, mat)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CastShadow = true, false, false, false
		x.Size, x.CFrame, x.Color, x.Material = tam, base * CFrame.new(off), cor, mat or Enum.Material.SmoothPlastic
		x.Parent = m
		return x
	end
	p(Vector3.new(2.2, 4.4, 0.6), Vector3.new(0, -1.6, 0.4), Color3.fromRGB(6, 6, 8))
	p(Vector3.new(1.3, 1.5, 0.4), Vector3.new(0, 1.2, 0.2), Color3.fromRGB(205, 198, 186))
	for _, x in ipairs({ -0.28, 0.28 }) do p(Vector3.new(0.22, 0.12, 0.1), Vector3.new(x, 1.4, -0.02), Color3.fromRGB(255, 20, 20), Enum.Material.Neon) end
	m.Parent = workspace
	local inicio = os.clock()
	local visto = nil
	local c
	c = RunService.Heartbeat:Connect(function()
		local _, naTela = cam:WorldToViewportPoint(pos)
		if naTela and not visto then visto = os.clock() end
		if os.clock() - inicio > 6 or (visto and os.clock() - visto > 1.4) then
			c:Disconnect()
			m:Destroy()
		end
	end)
end

Evento.OnClientEvent:Connect(function(ev)
	if type(ev) ~= "table" then return end
	if ev.tipo == "medo" then
		if ev.evento == "risada" and ev.pos then som3D("risada", ev.pos, 1.2)
		elseif ev.evento == "sino" and ev.pos then som3D(SINOS[math.random(#SINOS)], ev.pos, 0.9)
		elseif ev.evento == "porta" and ev.pos then som3D("rangido", ev.pos, 1)
		elseif ev.evento == "silhueta" and ev.pos and ev.olhar then silhueta(ev.pos, ev.olhar)
		end
	elseif ev.tipo == "porta" and ev.pos then
		if ev.abriu == false then som3D("porta_bate", ev.pos, 0.8) else som3D("rangido", ev.pos, 0.6) end
	elseif ev.tipo == "objetivo" and efeitos[ev.item] then
		if efeitos[ev.item].SoundId ~= "" then efeitos[ev.item]:Play() end
	elseif ev.tipo == "respirar" then prendendo = true
	elseif ev.tipo == "respirar_fim" then prendendo = false
	elseif ev.tipo == "abocanhar" and ev.pos then
		-- NOITE-PEGOU: sino no ponto; na mordida, grito (2D para a vítima, 3D para os outros) e tremor pela distância
		local CP = Config.PEGOU
		local vitima = ev.id == eu.UserId
		som3D(SINOS[math.random(#SINOS)], ev.pos, 1)
		task.delay(ev.agarrar or CP.AGARRAR, function()
			if vitima then
				coracaoParadoAte = os.clock() + CP.CORACAO_PARADO
				if grito.SoundId ~= "" then grito:Play() end
			else
				som3D("grito", ev.pos, 1.4)
				tremer(Abocanhar.tremor((cam.CFrame.Position - ev.pos).Magnitude, CP), CP.TREMOR.DURACAO)
			end
		end)
	elseif ev.tipo == "pegou" and ev.id == eu.UserId and os.clock() > coracaoParadoAte then
		local s = SoundService:FindFirstChild("susto")
		if not s then s = som("susto", "Efeitos", 1) end
		if s.SoundId ~= "" then s:Play() end
	end
end)

local piscas = {}
local function coletar()
	piscas = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("Pisca") then table.insert(piscas, { d, d.Color, d:GetAttribute("Pisca") }) end
	end
end
task.delay(8, coletar)
workspace.DescendantAdded:Connect(function(d) if d:IsA("BasePart") and d:GetAttribute("Pisca") then table.insert(piscas, { d, d.Color, d:GetAttribute("Pisca") }) end end)

local t, tensao = 0, 0
local passoAcum, PASSO = 0, 4.2 -- studs entre passos
RunService.Heartbeat:Connect(function(dt)
	t += dt
	-- distância ao Sombra
	local s = workspace:FindFirstChild("Sombra")
	local d = math.huge
	if s and s.Parent then d = (s:GetPivot().Position - cam.CFrame.Position).Magnitude end
	local est = workspace:GetAttribute("SombraEstado") or "IDLE"
	local perto = math.clamp(1 - (d - 12) / 60, 0, 1)
	local alvo = math.max((workspace:GetAttribute("SombraTensao") or 0) / 3 * (d < 160 and 1 or 0.4), perto)
	if est == "CENA" then alvo = 0.3 end
	tensao += (alvo - tensao) * math.min(1, dt * 1.5)
	local ui = eu.PlayerGui:FindFirstChild("NoiteUI")
	local vin = ui and ui:FindFirstChild("Vinheta", true)
	if vin then
		local x = math.max(perto * 0.9, est == "CHASE" and d < 90 and 0.55 + 0.15 * math.sin(t * 7) or 0)
		for _, f in ipairs(vin:GetChildren()) do f.BackgroundTransparency = 1 - 0.85 * x end
	end
	camadas.ambiente.Volume = 0.5 * (1 - tensao * 0.6)
	camadas.tensao.Volume = 0.6 * math.clamp(tensao * 2 - 0.2, 0, 1) * (est == "CHASE" and 0.4 or 1)
	camadas.perseguicao.Volume = est == "CHASE" and math.clamp(1.4 - d / 120, 0.2, 0.9) or math.max(0, camadas.perseguicao.Volume - dt * 0.4)
	coracao.Volume = prendendo and 1 or perto * 0.9
	coracao.PlaybackSpeed = prendendo and 1.5 or 1 + perto * 0.6
	if os.clock() < coracaoParadoAte then coracao.Volume = 0 end -- devorado: o coração parou
	-- passos do jogador na neve (o som padrão de corrida fica mudo)
	local ch = eu.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hrp and hum then
		local rs = hrp:FindFirstChild("Running")
		if rs and rs:IsA("Sound") then rs.Volume = 0 end
		local v = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
		if hum.FloorMaterial ~= Enum.Material.Air and v > 1 then
			passoAcum += v * dt
			if passoAcum >= PASSO then
				passoAcum = 0
				local ps = hrp:FindFirstChild("PassoNeve")
				if not ps then
					ps = Instance.new("Sound")
					ps.Name = "PassoNeve"
					ps.SoundId = (Ids.sons.passos_jogador or 0) ~= 0 and ("rbxassetid://" .. Ids.sons.passos_jogador) or ""
					ps.Volume, ps.RollOffMaxDistance = 0.45, 60
					ps.SoundGroup = SoundService:FindFirstChild("Efeitos")
					ps.Parent = hrp
				end
				ps.PlaybackSpeed = 0.9 + math.random() * 0.25
				if ps.SoundId ~= "" then ps:Play() end
			end
		end
	end
	if coracao.SoundId ~= "" and not coracao.IsPlaying then coracao:Play() end
	-- pisca-pisca
	for i, p in ipairs(piscas) do
		local parte, cor, tipo = p[1], p[2], p[3]
		if parte.Parent and parte.Material == Enum.Material.Neon then
			local liga
			if tipo == "alerta" then liga = (t % 1.2) < 0.6 else liga = math.sin(t * 2.2 + i * 1.7) > -0.3 end
			parte.Color = liga and cor or cor:Lerp(Color3.new(0, 0, 0), 0.75)
		end
	end
end)
