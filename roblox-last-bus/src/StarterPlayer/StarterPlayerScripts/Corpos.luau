-- Corpos: a postura de todo mundo neste aparelho (Story: LASTBUS-DIRECAO): sentado, no volante, carregando, caído, segurando na barra, contra o
-- vento, balançando na curva. São giros somados à animação do Roblox (Shared/Pose); o servidor só publica atributos.
local K = { lado = 0, frente = 0, volante = 0 } -- acelerações do ônibus -1..1 e volante: quem escreve é OnibusVisual
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Pose = require(Shared:WaitForChild("Pose"))
local Itens = require(Shared:WaitForChild("ItensDados"))
local N = require(script.Parent:WaitForChild("Nucleo"))

local corpos, t = {}, 0
K._corpos = corpos

local function pegar(plr)
	local ch = plr.Character
	local c = corpos[plr]
	if c and (c.ch ~= ch or not c.hrp.Parent) then
		corpos[plr] = nil
		c = nil
	end
	if not ch or not ch.Parent then return nil end
	if not c then
		local hum, hrp = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
		if not hum or not hrp then return nil end
		local j = Pose.juntas(ch)
		c = { ch = ch, hum = hum, hrp = hrp, juntas = j, r15 = j.Waist ~= nil, pesos = {}, escrito = {}, base = {}, rever = 0, desde = t, bp = nil, parado = 0 }
		corpos[plr] = c
	elseif not c.r15 and c.rever < 20 and t > c.desde + c.rever * 0.5 then -- as juntas podem chegar depois do corpo
		c.rever = c.rever + 1
		c.juntas = Pose.juntas(ch)
		c.r15 = c.juntas.Waist ~= nil
	end
	return c
end

--- Que posturas valem para esta pessoa agora -> { nome = peso }
function K.poses(plr, c)
	local r = {}
	local bp = plr:GetAttribute("BP")
	if plr:GetAttribute("Caido") then
		r.caido = 1
		return r
	end
	if plr:GetAttribute("LevadoPor") then
		r.levado = 1
		return r
	end
	local assento = plr:GetAttribute("Assento")
	if assento == "Motorista" then r.motorista = 1 elseif assento then r.sentado = 1 else
		local mao = plr:GetAttribute("Mao")
		local pesado = mao and Itens.ITENS[mao] and Itens.ITENS[mao].maos
		if plr:GetAttribute("Levando") then r.ombro = 1 elseif pesado then r.carrega = 1 elseif plr:GetAttribute("Fazendo") then r.trabalha = 1
		elseif K.festa then r.comemora = 1
		elseif bp and c and c.parado > 0.5 and N.bus("Vel", 0) > 6 then r.segura = 1
		elseif not bp and N.T.ativa then
			local d = math.sqrt((c.hrp.Position.X - N.T.x) ^ 2 + (c.hrp.Position.Z - N.T.z) ^ 2)
			if d < 300 then r.vento = math.clamp((300 - d) / 130, 0, 1) end
		end
	end
	if bp then r.balanco = 1 end
	return r
end

--- Depois da animação do Roblox: soma as poses nas juntas.
function K.dobrar(dt)
	t = t + dt
	local olho = workspace.CurrentCamera.CFrame.Position
	local a = { t = t, vel = 0, lado = K.lado, frente = K.frente, volante = K.volante }
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = pegar(plr)
		if c and c.r15 and (c.hrp.Position - olho).Magnitude < 260 then
			local bp = plr:GetAttribute("BP")
			if bp ~= c.bp then c.bp, c.parado = bp, 0 else c.parado = c.parado + dt end
			local quer, ativo = K.poses(plr, c), false
			for _, n in ipairs(Pose.ORDEM) do
				local w, q = c.pesos[n] or 0, quer[n] or 0
				w = w + (q - w) * math.min(1, dt * 9)
				if w < 0.005 and q == 0 then w = 0 end
				c.pesos[n] = w
				ativo = ativo or w > 0
			end
			if ativo then
				local v = bp and Vector3.new() or c.hrp.AssemblyLinearVelocity
				a.vel = math.sqrt(v.X * v.X + v.Z * v.Z)
				local finais = Pose.somar(c.pesos, function(nome)
					local j = c.juntas[nome]
					if not j then return nil end
					local atual = j.Transform
					if c.escrito[nome] and atual == c.escrito[nome] then atual = c.base[nome] end -- o Animator pulou este quadro: não somar duas vezes
					c.base[nome] = atual
					return atual
				end, a, c.hum.HipHeight)
				for nome, cf in pairs(finais) do
					c.juntas[nome].Transform = cf
					c.escrito[nome] = c.juntas[nome].Transform
				end
			end
		end
	end
	for plr in pairs(corpos) do
		if not plr.Parent then corpos[plr] = nil end
	end
end

function K.iniciar() RunService.Stepped:Connect(function(_, dt) K.dobrar(dt) end) end

return K
