-- Voz: o microfone da pessoa (Story: FACELESS-SISTEMAS, FACELESS-MEGAFONE): se o Roblox o entregou, se está ligado, quanto capta (a luz do botão no alto
-- da tela) e o que ELE ouve. Usa só as APIs oficiais (AudioDeviceInput, Wire, AudioAnalyzer). Do aparelho sai um número de 0 a 3, e só com o megafone
-- erguido ou com a opção "ele ouve você" ligada; nenhum áudio é gravado nem enviado por este código. Sem microfone o jogo é idêntico.
local Voz = { nivel = 0, rms = 0, como = "espera" } -- como: Shared/MegafoneRegra.microfone
local Players = game:GetService("Players")
local VoiceChatService = game:GetService("VoiceChatService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config")).VOZ
local Regra = require(Shared:WaitForChild("MegafoneRegra"))
local Estado = require(script.Parent:WaitForChild("Estado"))

local entrada, analise, fio = nil, nil, nil
local conta = nil -- a conta tem voz? nil = o Roblox ainda não respondeu
local prox, dito, ditoEm = 0, 0, 0

--- volume (RMS 0..1) -> nível 0..3
function Voz.quantizar(rms)
	if not rms or rms ~= rms or rms < C.PISO then return 0 end
	local n = 0
	for i, x in ipairs(C.NIVEIS) do if rms >= x then n = i end end
	return n
end

--- o microfone apareceu, sumiu ou é outro: liga o medidor nele
local function trocar(e)
	for _, o in ipairs({ fio, analise }) do o:Destroy() end
	entrada, analise, fio = e, nil, nil
	if not e then return end
	analise = Instance.new("AudioAnalyzer")
	analise.Name, analise.SpectrumEnabled = "OuvidoDele", false
	analise.Parent = e
	fio = Instance.new("Wire")
	fio.SourceInstance, fio.TargetInstance = e, analise
	fio.Parent = analise
end

--- liga e desliga no botão do jogo -> true | false (não depende daqui: quem chama explica o motivo)
function Voz.alternar()
	if not entrada or (Voz.como ~= "ligado" and Voz.como ~= "mudo") then return false end
	entrada.Muted = Voz.como == "ligado"
	Voz.como = entrada.Muted and "mudo" or "ligado"
	return true
end

--- cada quadro (lê a C.HZ vezes por segundo)
function Voz.passo()
	local agora = os.clock()
	if agora < prox then return end
	prox = agora + 1 / C.HZ
	local e = Estado.eu:FindFirstChildOfClass("AudioDeviceInput") -- o Roblox só cria para quem tem voz habilitada
	if e ~= entrada or (e and not (analise and analise.Parent)) then trocar(e) end
	Voz.como = Regra.microfone({ maximo = Players.MaxPlayers, entrada = e ~= nil, ativo = e ~= nil and e.Active, mudo = e ~= nil and e.Muted, conta = conta })
	Estado.vozNegada = e == nil
	local rms = Voz.como == "ligado" and analise.RmsLevel or 0
	Voz.rms = rms > Voz.rms and rms or Voz.rms + (rms - Voz.rms) * 0.5
	Voz.nivel = Voz.quantizar(Voz.rms)
	-- o que ELE ouve: com o megafone erguido sempre; sem ele, só com a opção ligada
	local v = Estado.vida()
	local vale = Estado.modo ~= "LOBBY" and (v == "vivo" or v == "escondido") and (Estado.config.voz == true or Estado.meu("Megafone", false) == true)
	local n = vale and Voz.nivel or 0
	if n ~= dito or (n > 0 and agora - ditoEm >= C.REPETE) then
		dito, ditoEm = n, agora
		Estado.pedir("voz", n)
	end
end

function Voz.iniciar()
	task.spawn(function() -- só para explicar o motivo quando o microfone não aparece
		for i = 1, 3 do
			local ok, r = pcall(function() return VoiceChatService:IsVoiceEnabledForUserIdAsync(Estado.eu.UserId) end)
			if ok then
				conta = r == true
				return
			end
			task.wait(4 * i)
		end
	end)
end

return Voz
