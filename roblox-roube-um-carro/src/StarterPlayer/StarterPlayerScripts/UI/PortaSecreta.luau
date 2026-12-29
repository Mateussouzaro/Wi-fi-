-- Porta de cofre da Área Secreta (acabamento ROUBE-F1, item 1). Story: ROUBE-F1.
-- Só no cliente: quando o jogador tem o atributo SecretaLiberada (servidor, Concessionaria) ou a porta está com
-- Trancada = false (evento Carros Secretos), o disco gira 180° (destrava) e desliza para o lado; fecha ao contrário.
-- Mexe só em CFrame/CanCollide LOCAIS (não replica): para os outros a porta continua trancada.
local RunService = game:GetService("RunService")

local PortaSecreta = {}

--- Ajustes visuais: tempo de giro e de deslize (s), deslocamento (studs) e giro (graus).
PortaSecreta.AJUSTES = { GIRO = 1.0, DESLIZE = 1.1, DESLOCA = 15, GRAUS = 180 }

local estado -- { porta, base, detalhes = { { part, rel } }, t (0 fechada .. 1 aberta), alvo }

local function suave(t) return t * t * (3 - 2 * t) end

--- CFrame da porta na fração t (0 = fechada; até GIRO/(GIRO+DESLIZE) só gira; depois desliza em +Z do mundo).
function PortaSecreta.pose(base: CFrame, t: number): CFrame
	local A = PortaSecreta.AJUSTES
	local corte = A.GIRO / (A.GIRO + A.DESLIZE)
	t = math.clamp(t, 0, 1)
	local g = suave(math.min(1, t / corte))
	local d = t > corte and suave((t - corte) / (1 - corte)) or 0
	return (base + Vector3.new(0, 0, A.DESLOCA * d)) * CFrame.Angles(math.rad(A.GRAUS) * g, 0, 0)
end

local function aplicar()
	local cf = PortaSecreta.pose(estado.base, estado.t)
	estado.porta.CFrame = cf
	for _, d in ipairs(estado.detalhes) do d[1].CFrame = cf * d[2] end
	estado.porta.CanCollide = estado.t < 0.5
end

--- Liga a porta (Model AreaSecreta). Guarda a pose fechada e a posição relativa dos detalhes.
function PortaSecreta.ligar(area)
	local porta = area and area:FindFirstChild("PortaSecreta")
	if not porta then return false end
	local det = {}
	for _, d in ipairs(area:GetChildren()) do
		if d:GetAttribute("PortaDetalhe") then table.insert(det, { d, porta.CFrame:ToObjectSpace(d.CFrame) }) end
	end
	estado = { porta = porta, base = porta.CFrame, detalhes = det, t = 0, alvo = 0 }
	return true
end

--- Abre (true) ou fecha (false) com animação.
function PortaSecreta.abrir(sim: boolean) if estado then estado.alvo = sim and 1 or 0 end end
function PortaSecreta.fracao(): number return estado and estado.t or 0 end

function PortaSecreta.passo(dt: number)
	if not estado or estado.t == estado.alvo then return end
	local A = PortaSecreta.AJUSTES
	local v = dt / (A.GIRO + A.DESLIZE)
	estado.t = estado.alvo > estado.t and math.min(estado.alvo, estado.t + v) or math.max(estado.alvo, estado.t - v)
	aplicar()
end

function PortaSecreta.criar(ctx)
	estado = nil
	local jog = ctx.jogador
	local function conferir()
		if not estado then return end
		local livre = jog:GetAttribute("SecretaLiberada") == true or estado.porta:GetAttribute("Trancada") == false
		PortaSecreta.abrir(livre)
	end
	task.spawn(function()
		local area = workspace:FindFirstChild("AreaSecreta", true)
		if not area then
			local mapa = workspace:WaitForChild("Mapa", 30)
			area = mapa and mapa:WaitForChild("AreaSecreta", 30)
		end
		if PortaSecreta.ligar(area) then
			estado.porta:GetAttributeChangedSignal("Trancada"):Connect(conferir)
			conferir()
		end
	end)
	jog:GetAttributeChangedSignal("SecretaLiberada"):Connect(conferir)
	PortaSecreta.conferir = conferir
	RunService.RenderStepped:Connect(PortaSecreta.passo)
end

return PortaSecreta
