-- Voz: "ele ouve você", opcional e desligado de fábrica (Story: FACELESS-SISTEMAS). Usa só as APIs oficiais (AudioDeviceInput, Wire,
-- AudioAnalyzer) e só quando a pessoa tem voz habilitada e ligou a opção. Do aparelho sai um número de 0 a 3 quando ele muda; nenhum áudio
-- é gravado nem enviado por este código. Sem microfone o jogo é idêntico.
local Voz = { nivel = 0 }
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config")).VOZ
local Estado = require(script.Parent:WaitForChild("Estado"))

local entrada, analise, fio, media, prox = nil, nil, nil, 0, 0

--- volume (RMS 0..1) -> nível 0..3
function Voz.quantizar(rms)
	if not rms or rms ~= rms or rms < C.PISO then return 0 end
	local n = 0
	for i, x in ipairs(C.NIVEIS) do if rms >= x then n = i end end
	return n
end

local function desligar()
	for _, o in ipairs({ fio, analise }) do o:Destroy() end
	fio, analise, entrada, media = nil, nil, nil, 0
	if Voz.nivel ~= 0 then
		Voz.nivel = 0
		Estado.pedir("voz", 0)
	end
end
local function ligar()
	entrada = Estado.eu:FindFirstChildOfClass("AudioDeviceInput") -- o Roblox só cria para quem tem voz habilitada
	Estado.vozNegada = entrada == nil
	if not entrada then return false end
	analise = Instance.new("AudioAnalyzer")
	analise.Name, analise.SpectrumEnabled = "OuvidoDele", false
	analise.Parent = entrada
	fio = Instance.new("Wire")
	fio.SourceInstance, fio.TargetInstance = entrada, analise
	fio.Parent = analise
	return true
end

--- cada quadro (lê a C.HZ vezes por segundo)
function Voz.passo()
	local quer = Estado.config.voz == true and Estado.modo ~= "LOBBY" and (Estado.vida() == "vivo" or Estado.vida() == "escondido")
	if not quer then
		if analise then desligar() end
		return
	end
	local agora = os.clock()
	if agora < prox then return end
	prox = agora + 1 / C.HZ
	if analise and (not entrada.Parent or not analise.Parent) then desligar() end
	if not analise and not ligar() then
		prox = agora + 5 -- tenta de novo depois: a permissão pode chegar mais tarde
		return
	end
	local rms = (entrada.Active and not entrada.Muted) and analise.RmsLevel or 0
	media = rms > media and rms or media + (rms - media) * 0.5
	local n = Voz.quantizar(media)
	if n ~= Voz.nivel then
		Voz.nivel = n
		Estado.pedir("voz", n)
	end
end

return Voz
