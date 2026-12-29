-- Eco: a voz do microfone saindo pelo megafone (Story: FACELESS-MEGAFONE). Cada aparelho monta, para cada pessoa com o megafone erguido e voz no Roblox:
-- microfone -> corneta (só os médios, um pouco de ronco) -> eco -> alto-falante na boca do megafone, ouvido de longe; parede no meio abafa. Quem fala ouve
-- só o eco da própria voz, baixo, e mais baixo ainda enquanto fala: assim o celular não apita. Nada é gravado; sem voz no Roblox nada disto existe.
local Eco = {}
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local E, REDUZ = Config.MEGAFONE.ECO, Config.SOM.REDUZIDO
local GRUPO = "Megafone" -- só o meu ouvido deste grupo escuta os alto-falantes deste grupo
local HZ = 6

local pasta, mesa = nil, nil -- mesa = { escuta, volume, saida }: o meu ouvido e a minha saída
local vozes = {} -- plr -> a corrente dele
local prox = 0
local raio = RaycastParams.new()
raio.FilterType = Enum.RaycastFilterType.Exclude
Eco._vozes = vozes

local function fazer(classe, pai, props)
	local o = Instance.new(classe)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = pai
	return o
end
local function fio(pai, de, para, pino)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = de, para
	if pino then w.TargetName = pino end
	w.Parent = pai
	return w
end

--- a boca do megafone desta pessoa: um ponto à frente do rosto (também é de onde saem as frases gravadas); nil sem corpo
function Eco.boca(plr)
	local cab = plr.Character and plr.Character:FindFirstChild("Head")
	if not cab or not cab:IsDescendantOf(workspace) then return nil end
	local a = cab:FindFirstChild("BocaDoMegafone")
	if not a then a = fazer("Attachment", cab, { Name = "BocaDoMegafone", Position = Vector3.new(0, -0.2, -1.6) }) end
	return a
end

local function volume() return Estado.config.volume * (Estado.config.sons and REDUZ.MESTRE or 1) end
local function montarMesa()
	pasta = fazer("Folder", SoundService, { Name = "MegafoneLocal" })
	mesa = { escuta = fazer("AudioListener", workspace.CurrentCamera, { Name = "OuvidoDoMegafone", AudioInteractionGroup = GRUPO }) }
	local limite = fazer("AudioCompressor", pasta, { Name = "Limite", Threshold = -14, Ratio = 12, Attack = 0.005, Release = 0.2, MakeupGain = 4 })
	mesa.volume = fazer("AudioFader", pasta, { Name = "Volume", Volume = volume() })
	mesa.saida = fazer("AudioDeviceOutput", pasta, { Name = "Saida" })
	fio(pasta, mesa.escuta, limite)
	fio(pasta, limite, mesa.volume)
	fio(pasta, mesa.volume, mesa.saida)
end

local function desligar(plr)
	local v = vozes[plr]
	if not v then return end
	vozes[plr] = nil
	for _, o in ipairs({ v.pasta, v.emissor, v.ponto }) do o:Destroy() end
end
local function ligar(plr, entrada)
	if not mesa then montarMesa() end
	local p = fazer("Folder", pasta, { Name = "Voz_" .. plr.UserId })
	local v = { pasta = p, entrada = entrada, meu = plr == Estado.eu }
	-- a corneta: sem grave, sem agudo, um pico no meio e um pouco de ronco
	v.grave = fazer("AudioFilter", p, { Name = "SemGrave", FilterType = Enum.AudioFilterType.Highpass24dB, Frequency = E.GRAVE, Q = 0.8 })
	v.agudo = fazer("AudioFilter", p, { Name = "SemAgudo", FilterType = Enum.AudioFilterType.Lowpass24dB, Frequency = E.AGUDO })
	local medio = fazer("AudioFilter", p, { Name = "Corneta", FilterType = Enum.AudioFilterType.Peak, Frequency = E.MEDIO[1], Gain = E.MEDIO[2], Q = E.MEDIO[3] })
	local ronco = fazer("AudioDistortion", p, { Name = "Ronco", Level = E.RONCO })
	local ganho = fazer("AudioFader", p, { Name = "Ganho", Volume = E.GANHO })
	local eco = fazer("AudioEcho", p, { Name = "Eco", DelayTime = E.ATRASO, Feedback = E.VOLTA, WetLevel = E.MOLHADO, DryLevel = v.meu and -80 or 0 })
	v.fio = fio(p, entrada, v.grave)
	fio(p, v.grave, v.agudo)
	fio(p, v.agudo, medio)
	fio(p, medio, ronco)
	fio(p, ronco, ganho)
	fio(p, ganho, eco)
	if v.meu then
		local M = E.MEU
		local baixa = fazer("AudioCompressor", p, { Name = "BaixaQuandoFalo", Threshold = M.LIMIAR, Ratio = M.RAZAO, Attack = M.ATAQUE, Release = M.SOLTA })
		local meu = fazer("AudioFader", p, { Name = "MeuVolume", Volume = M.VOLUME })
		fio(p, eco, baixa)
		fio(p, entrada, baixa, "Sidechain")
		fio(p, baixa, meu)
		fio(p, meu, mesa.volume)
	else
		local fim = eco
		if Estado.qualidade().efeitos >= 2 then
			fim = fazer("AudioReverb", p, { Name = "Corredor", DecayTime = E.SALA[1], WetLevel = E.SALA[2] })
			fio(p, eco, fim)
		end
		v.emissor = fazer("AudioEmitter", nil, { Name = "AltoFalante", AudioInteractionGroup = GRUPO })
		v.emissor:SetDistanceAttenuation(E.DIST)
		v.emissor:SetAngleAttenuation(E.LADO)
		fio(p, fim, v.emissor)
	end
	vozes[plr] = v
	return v
end

--- o alto-falante acompanha a boca; corpo longe demais (ainda não chegou a este aparelho): fica onde foi visto por último
local function seguir(plr, v)
	local a = Eco.boca(plr)
	if a then
		v.onde = a.WorldPosition
		if v.emissor.Parent ~= a then v.emissor.Parent = a end
	elseif v.onde then
		v.ponto = v.ponto or fazer("Attachment", workspace.Terrain, { Name = "MegafoneLonge" })
		v.ponto.WorldPosition = v.onde
		if v.emissor.Parent ~= v.ponto then v.emissor.Parent = v.ponto end
	end
	if not v.onde then return end
	local cam = workspace.CurrentCamera
	local fora = { cam } -- gente não tapa a voz
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(fora, p.Character) end end
	raio.FilterDescendantsInstances = Estado.semVazadas(fora)
	local d = v.onde - cam.CFrame.Position
	local tapado = d.Magnitude > 2 and workspace:Raycast(cam.CFrame.Position, d * 0.97, raio) ~= nil
	if tapado ~= v.tapado then
		v.tapado = tapado
		v.agudo.Frequency = tapado and E.TAPADO or E.AGUDO
	end
end

--- cada quadro (confere HZ vezes por segundo quem está com o megafone erguido)
function Eco.passo()
	local agora = os.clock()
	if agora < prox then return end
	prox = agora + 1 / HZ
	for _, plr in ipairs(Players:GetPlayers()) do
		local entrada, v = plr:FindFirstChildOfClass("AudioDeviceInput"), vozes[plr]
		local quer = entrada ~= nil and plr:GetAttribute("Megafone") == true
		if v and (v.entrada ~= entrada or (v.emissor and v.emissor.Parent == nil and v.onde)) then -- trocou de microfone, ou o corpo levou o alto-falante embora
			desligar(plr)
			v = nil
		end
		if quer and not v then v = ligar(plr, entrada) end
		if v then
			if quer and not v.fio then v.fio = fio(v.pasta, entrada, v.grave) end
			if quer then v.ate = nil elseif v.fio then -- baixou: nada mais entra, e o eco que já saiu termina sozinho
				v.fio:Destroy()
				v.fio, v.ate = nil, agora + E.CAUDA
			end
			if v.emissor then seguir(plr, v) end
			if v.ate and agora > v.ate then desligar(plr) end
		end
	end
	if mesa then
		if mesa.escuta.Parent ~= workspace.CurrentCamera then mesa.escuta.Parent = workspace.CurrentCamera end
		local x = volume()
		if mesa.volume.Volume ~= x then mesa.volume.Volume = x end
	end
end

function Eco.iniciar() Players.PlayerRemoving:Connect(desligar) end

return Eco
