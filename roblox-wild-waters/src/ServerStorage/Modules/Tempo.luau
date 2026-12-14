-- Wild Waters: hora do servidor (Story: WILD-TEMPO-ECONOMIA). A hora é Shared/Tempo do tempo do servidor; replica em
-- workspace "TempoDia" (s do ciclo) e "Hora" (ClockTime) a cada Config.TEMPO.ENVIO s. Acende/apaga o que tem o atributo
-- LuzNoturna (Light: Enabled; BasePart: Neon aceso / Glass apagado). Cria um Sky com lua se o lugar não tiver um.
-- NUNCA toca em Lighting.Technology nem no Lighting (o cliente aplica a luz: Tempo.client).
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Tempo = require(RS.Shared.Tempo)
local Amb = require(RS.Shared.Ambiente)
local T = Config.TEMPO
local Servico = {}

local function aplicarLuz(inst, acesa)
	if inst:IsA("Light") then
		inst.Enabled = acesa
	elseif inst:IsA("BasePart") then
		inst.Material = acesa and Enum.Material.Neon or Enum.Material.Glass
	end
end

--- opts = { agora = () -> tempo do servidor, raiz = workspace, lighting = Lighting? } -> { passo(dt), hora(), s(), acesas() }
function Servico.iniciar(opts)
	local agora = opts.agora or function() return workspace:GetServerTimeNow() end
	local raiz = opts.raiz or workspace
	local luzes = {}
	local acesas = nil
	local function registrar(d)
		if d:GetAttribute("LuzNoturna") == true and (d:IsA("Light") or d:IsA("BasePart")) then
			table.insert(luzes, d)
			if acesas ~= nil then aplicarLuz(d, acesas) end
		end
	end
	for _, d in ipairs(raiz:GetDescendants()) do registrar(d) end
	raiz.DescendantAdded:Connect(registrar)
	if opts.lighting and not opts.lighting:FindFirstChildOfClass("Sky") then
		pcall(function()
			local ceu = Instance.new("Sky")
			ceu.Name = "WildCeu"
			ceu.MoonAngularSize = T.LUA.TAMANHO
			ceu.StarCount = T.LUA.ESTRELAS
			ceu.CelestialBodiesShown = true
			ceu.Parent = opts.lighting
		end)
	end
	local S = {}
	local acc = math.huge
	function S.s() return Tempo.cicloS(agora()) end
	function S.hora() return Tempo.hora(agora()) end
	function S.acesas() return acesas end
	function S.passo(dt)
		acc += dt or 0
		if acc < T.ENVIO then return end
		acc = 0
		local t = agora()
		local h = Tempo.hora(t)
		raiz:SetAttribute("TempoDia", Tempo.cicloS(t))
		raiz:SetAttribute("Hora", h)
		raiz:SetAttribute("Noite", Tempo.fase(h) == "noite")
		local on = Tempo.luzesAcesas(h, Amb.chuva(t))
		if on ~= acesas then
			acesas = on
			for _, l in ipairs(luzes) do
				if l.Parent then aplicarLuz(l, on) end
			end
		end
	end
	S.passo(0)
	return S
end

return Servico
