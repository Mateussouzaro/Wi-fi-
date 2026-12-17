-- NOITE SEM NATAL: o medo no cliente (Story: NOITE-MEDO). Desenha o que o diretor de tensão do servidor decidiu:
-- atmosfera pela tensão (workspace Tensao/TensaoFase: dessatura, tinta fria, névoa mais densa, lua vermelha no pico),
-- drone de presença perto dele, som abafado escondido (EqualizerSoundEffect), camada do pavor (vinheta, grão, geada nas
-- bordas quando ele está muito perto), e os eventos: bonecos de neve que viram para você quando não olha, boneca que
-- muda de lugar entre olhadas, caixinha de música que desafina e desacelera com ele perto, rádio, passos no telhado,
-- sussurro, correntes, trenó, brinquedo, sino falso e os sustos (tranco da câmera + stinger). "Reduzir sustos" (atributo
-- CfgReduzir) corta sustos e clarões aqui também.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Ids = require(Shared:WaitForChild("Ids"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local Evento = RS:WaitForChild("Remotos"):WaitForChild("Evento")
local eu = Players.LocalPlayer
local PG = eu:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
local AT = Config.ATMOSFERA

local function id(nome) local i = Ids.sons[nome] or 0 return i ~= 0 and ("rbxassetid://" .. i) or "" end
local function grupo(n) return SoundService:FindFirstChild(n) end

--- som 3D num ponto (some sozinho); devolve o Sound
local function som3D(nome, pos, volume, dur)
	if id(nome) == "" then return nil end
	local a = Instance.new("Part")
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency, a.Size = true, false, false, false, 1, Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(pos)
	a.Parent = workspace
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = id(nome), volume or 1
	s.RollOffMinDistance, s.RollOffMaxDistance = 10, 200
	s.SoundGroup = grupo("Efeitos")
	s.Parent = a
	s:Play()
	task.delay(dur or 12, function() a:Destroy() end)
	return s
end

-- atmosfera local (não toca nos efeitos do servidor: soma por cima)
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "PavorCor"
cc.Parent = Lighting
local atm = Lighting:WaitForChild("NoiteAtmosfera", 10)
local baseDens = atm and atm.Density or 0.48
local ceu = Lighting:FindFirstChild("NoiteCeu")
local luaBase = ceu and ceu.MoonTextureId or ""
local luaVermelha = (Ids.imagens.lua_vermelha or 0) ~= 0 and ("rbxassetid://" .. Ids.imagens.lua_vermelha) or ""
local presenca = Instance.new("Sound")
presenca.Name, presenca.SoundId, presenca.Looped, presenca.Volume = "Presenca", id("presenca"), true, 0
presenca.SoundGroup = grupo("Musica")
presenca.Parent = SoundService
if presenca.SoundId ~= "" then presenca:Play() end
-- abafado escondido
local eqs = {}
for _, n in ipairs({ "Efeitos", "Musica" }) do
	local g = grupo(n)
	if g then
		local e = Instance.new("EqualizerSoundEffect")
		e.Name, e.Enabled = "Abafar", false
		e.HighGain, e.MidGain, e.LowGain = AT.ABAFAR.ALTO, AT.ABAFAR.MEIO, AT.ABAFAR.BAIXO
		e.Parent = g
		table.insert(eqs, e)
	end
end

-- eventos com duração (bonecos, boneca, caixinha)
local bonecosAte, bonecaAte, bonecaProx = 0, 0, 0
local caixinhas = {} -- { som, pitch, pos, ate }
local susto = nil -- { t0, modo }
local picoAte = 0

local function naTela(pos)
	local _, ok = cam:WorldToViewportPoint(pos)
	return ok
end
local function modelos(nome, attr)
	local t = {}
	local m = workspace:FindFirstChild("Mapa")
	for _, d in ipairs(m and m:GetDescendants() or {}) do
		if d:IsA("Model") and ((attr and d:GetAttribute(attr)) or d.Name == nome) then table.insert(t, d) end
	end
	return t
end

Evento.OnClientEvent:Connect(function(ev)
	if type(ev) ~= "table" then return end
	local reduzir = eu:GetAttribute("CfgReduzir") == true
	if ev.tipo == "susto" then
		if reduzir then return end -- acessibilidade: nunca
		susto = { t0 = os.clock(), modo = ev.modo }
		local s = SoundService:FindFirstChild("Stinger") or Instance.new("Sound")
		s.Name, s.SoundId, s.Volume = "Stinger", id(ev.modo == "janela" and "susto_b" or (math.random() < 0.5 and "susto_a" or "susto_c")), 1.2
		s.SoundGroup = grupo("Efeitos")
		s.Parent = SoundService
		if s.SoundId ~= "" then s:Play() end
		return
	end
	if ev.tipo ~= "medo" then return end
	local e, pos = ev.evento, ev.pos
	if e == "bonecos" then bonecosAte = os.clock() + (ev.dur or 25)
	elseif e == "boneca" then bonecaAte = os.clock() + (ev.dur or 30)
	elseif e == "caixinha" and pos then
		local s = som3D("caixinha_desafinada", pos, 0.9, (ev.dur or 14) + 1)
		if s then
			local ps = Instance.new("PitchShiftSoundEffect")
			ps.Octave = 1
			ps.Parent = s
			table.insert(caixinhas, { som = s, pitch = ps, pos = pos, ate = os.clock() + (ev.dur or 14) })
		end
	elseif e == "radio" and pos then
		som3D("radio_estatica", pos, 0.7, ev.dur or 9)
		task.delay(1.2, function() som3D("radio_voz", pos, 0.75, 7) end)
	elseif e == "telhado" and pos then som3D("passos_telhado", pos, 1.1)
	elseif e == "sussurro" and pos then som3D("sussurro", pos, 0.8)
	elseif e == "correntes" and pos then som3D("correntes", pos, 1.0)
	elseif e == "treno" and pos then som3D("treno", pos, 0.8)
	elseif e == "brinquedo" and pos then som3D("brinquedo", pos, 0.9)
	elseif e == "vigiar" and pos then som3D("sussurro", pos, 0.35)
	elseif e == "pico" then picoAte = os.clock() + (ev.dur or 9)
	elseif e == "alivio" then picoAte = 0
	end
end)

local tens, t, graoEm = 0, 0, 0
RunService:BindToRenderStep("Assombro", Enum.RenderPriority.Camera.Value + 3, function(dt)
	t += dt
	local reduzir = eu:GetAttribute("CfgReduzir") == true
	local alvo = (workspace:GetAttribute("Tensao") or 0) / 100
	local fase = workspace:GetAttribute("TensaoFase")
	tens += (alvo - tens) * math.min(1, dt * 0.8)
	local pico = fase == "PICO" or os.clock() < picoAte
	local s = workspace:FindFirstChild("Sombra")
	local sPos = s and s.Parent and s:GetPivot().Position
	local d = sPos and (sPos - cam.CFrame.Position).Magnitude or math.huge
	local perto = math.clamp(1 - (d - 8) / 62, 0, 1)
	-- cor, névoa e lua
	cc.Saturation = AT.DESSATURAR * tens
	local frio = Color3.fromRGB(AT.FRIO[1], AT.FRIO[2], AT.FRIO[3])
	cc.TintColor = Color3.new(1, 1, 1):Lerp(frio, tens):Lerp(Color3.fromRGB(255, 170, 165), pico and 0.35 or 0)
	cc.Contrast = 0.08 * tens
	if atm then atm.Density = baseDens + AT.NEVOA[1] + (AT.NEVOA[2] - AT.NEVOA[1]) * tens end
	if ceu then ceu.MoonTextureId = (pico and luaVermelha ~= "") and luaVermelha or luaBase end
	presenca.Volume = 0.55 * perto + 0.12 * tens
	local esc = eu:GetAttribute("Escondido") ~= nil
	for _, e in ipairs(eqs) do e.Enabled = esc end
	-- camada do pavor
	local clarao, cor = 0, nil
	if susto then
		local k = os.clock() - susto.t0
		if k > 0.7 then susto = nil else
			clarao, cor = (reduzir and 0 or 0.45) * (1 - k / 0.7), Color3.fromRGB(110, 0, 0)
			if cam.CameraType == Enum.CameraType.Custom then
				local a = (1 - k / 0.7) ^ 2
				cam.CFrame = cam.CFrame * CFrame.Angles(0.16 * a, (math.random() - 0.5) * 0.06 * a, 0) -- o tranco
				cam.FieldOfView = cam.FieldOfView - 12 * a
			end
		end
	end
	local geada = math.clamp(1 - (d - 6) / (AT.GEADA_DIST - 6), 0, 1)
	local ui = PG:FindFirstChild("PavorUI")
	Interface.pavor(ui, { escuro = 0.3 + 0.45 * tens + 0.2 * perto, grao = 0.55 + 0.45 * tens, geada = geada, clarao = clarao, cor = cor })
	local g = ui and ui:FindFirstChild("Grao")
	if g and os.clock() - graoEm > (reduzir and 0.4 or 0.06) then -- o grão "anda" (devagar com Reduzir sustos)
		graoEm = os.clock()
		g.Size = UDim2.new(1, 32, 1, 32)
		g.Position = UDim2.fromOffset(-math.random(0, 32), -math.random(0, 32))
	end
	-- bonecos de neve: viram para você quando não estão na tela
	local agora = os.clock()
	if agora < bonecosAte then
		for _, m in ipairs(modelos(nil, "Boneco")) do
			local p = m:GetPivot()
			if not naTela(p.Position) and (p.Position - cam.CFrame.Position).Magnitude < 90 then
				local alvoCf = CFrame.lookAt(p.Position, Vector3.new(cam.CFrame.Position.X, p.Position.Y, cam.CFrame.Position.Z))
				m:PivotTo(p:Lerp(alvoCf, math.min(1, dt * 0.6)))
			end
		end
	end
	-- boneca: muda de lugar entre olhadas
	if agora < bonecaAte and agora > bonecaProx then
		for _, m in ipairs(modelos("Boneca")) do
			local p = m:GetPivot()
			local dd = (p.Position - cam.CFrame.Position).Magnitude
			if dd < 45 and not naTela(p.Position) then
				local para = p.Position + (cam.CFrame.Position - p.Position) * Vector3.new(1, 0, 1) * 0.25
				m:PivotTo(CFrame.lookAt(para, Vector3.new(cam.CFrame.Position.X, para.Y, cam.CFrame.Position.Z)))
				bonecaProx = agora + 6
				break
			end
		end
	end
	-- caixinhas: desafinam e desaceleram com ele perto
	for i = #caixinhas, 1, -1 do
		local c = caixinhas[i]
		if agora > c.ate or not c.som.Parent then
			table.remove(caixinhas, i)
		else
			local k = sPos and math.clamp(1 - (sPos - c.pos).Magnitude / AT.CAIXINHA_DIST, 0, 1) or 0
			c.som.PlaybackSpeed = 1 - 0.35 * k
			c.pitch.Octave = 1 - 0.18 * k
		end
	end
end)
