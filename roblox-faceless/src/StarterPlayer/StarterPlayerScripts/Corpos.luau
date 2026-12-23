-- Corpos: o corpo de cada pessoa neste aparelho (Story: FACELESS-SISTEMAS): agachar, cair, deitar debaixo da cama e segurar a lanterna são
-- giros somados à animação do Roblox (Shared/Pose), a lanterna aparece na mão dos colegas, o feixe deles segue o olhar e os passos soam no
-- piso certo. O servidor só publica atributos.
local C = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pose = require(Shared:WaitForChild("Pose"))
local Planta = require(Shared:WaitForChild("Planta"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Som = require(script.Parent:WaitForChild("Som"))
local PP = require(script.Parent:WaitForChild("PrimeiraPessoa"))
local P, LT, eu = Config.PASSOS, Config.LANTERNA, Estado.eu
local ORDEM = { "agachado", "lanterna", "deitado", "caido" }

local corpos, t = {}, 0
C._corpos = corpos

local function novo(plr, ch)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then return nil end
	local juntas = Pose.juntas(ch)
	return { ch = ch, hum = hum, hrp = hrp, juntas = juntas, r15 = juntas.Waist ~= nil, pesos = {}, escrito = {}, base = {}, anda = 0, fase = 0, olhar = nil }
end
local function largar(plr)
	local c = corpos[plr]
	if c and c.lanterna then c.lanterna:Destroy() end
	corpos[plr] = nil
end
local function pegar(plr)
	local ch = plr.Character
	local c = corpos[plr]
	if c and (c.ch ~= ch or not c.hrp.Parent) then
		largar(plr)
		c = nil
	end
	if not c and ch and ch.Parent then
		c = novo(plr, ch)
		corpos[plr] = c
	end
	return c
end

--- que poses valem para esta pessoa agora
function C.poses(plr)
	local e, r = plr:GetAttribute("Estado"), {}
	if e == "caido" then r.caido = true elseif plr:GetAttribute("EscTipo") == "cama" then r.deitado = true else
		if plr:GetAttribute("Agachado") then r.agachado = true end
		if plr:GetAttribute("Lanterna") then r.lanterna = true end
	end
	return r
end

--- depois da animação do Roblox (RunService.Stepped): soma as poses nas juntas
function C.dobrar(dt)
	t = t + dt
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = pegar(plr)
		if c and c.r15 then
			local quer, ativo = C.poses(plr), false
			for _, n in ipairs(ORDEM) do
				local w = c.pesos[n] or 0
				w = w + ((quer[n] and 1 or 0) - w) * math.min(1, dt * P.POSE)
				if w < 0.005 and not quer[n] then w = 0 end
				c.pesos[n] = w
				ativo = ativo or w > 0
			end
			if ativo then
				local v = c.hrp.AssemblyLinearVelocity
				local vel = Vector3.new(v.X, 0, v.Z).Magnitude
				local finais, desce = {}, 0
				for _, n in ipairs(ORDEM) do
					local w = c.pesos[n]
					if w > 0 then
						local p = Pose.pose(n, t, vel)
						desce = desce + (p.desce - desce) * w
						for nome, extra in pairs(p.juntas) do
							local j = c.juntas[nome]
							if j then
								if not finais[nome] then
									local atual = j.Transform
									if c.escrito[nome] and atual == c.escrito[nome] then atual = c.base[nome] end -- o Animator pulou este quadro: não somar duas vezes
									c.base[nome] = atual
									finais[nome] = atual
								end
								finais[nome] = Pose.compor(finais[nome], extra, w, p.absoluta)
							end
						end
					end
				end
				if finais.Root and desce > 0 then finais.Root = CFrame.new(0, -desce * math.max(1.2, c.hum.HipHeight), 0) * finais.Root end
				for nome, cf in pairs(finais) do
					c.juntas[nome].Transform = cf
					c.escrito[nome] = c.juntas[nome].Transform
				end
			end
		end
	end
end

local function somDoPiso(pos)
	local a = Planta.sala(pos.X, pos.Y, pos.Z)
	return "passo_" .. (a and a.som or "concreto")
end
--- passos: os meus no ritmo do balanço da câmera, os dos outros pela distância andada
local function andar(plr, c, dt)
	local v = c.hrp.AssemblyLinearVelocity
	local vel = Vector3.new(v.X, 0, v.Z).Magnitude
	local e = plr:GetAttribute("Estado")
	if vel < Config.JOGADOR.VEL_MOVENDO or math.abs(v.Y) > 9 or e == "caido" or e == "morto" or e == "fugiu" or c.hrp.Anchored then return end
	local agachado, correndo = plr:GetAttribute("Agachado") == true, plr:GetAttribute("Correndo") == true
	local bateu
	if plr == eu then
		if c.hum.FloorMaterial == Enum.Material.Air then return end
		local f = math.floor(Camera.fase / math.pi)
		bateu = f ~= c.fase
		c.fase = f
	else
		c.anda = c.anda + vel * dt
		local passada = agachado and P.AGACHADO or correndo and P.CORRENDO or Config.CAMERA.PASSO
		bateu = c.anda >= passada
		if bateu then c.anda = c.anda % passada end
	end
	if not bateu then return end
	local pos = c.hrp.Position - Vector3.new(0, 2.5, 0)
	if plr ~= eu and (pos - workspace.CurrentCamera.CFrame.Position).Magnitude > P.ALCANCE then return end
	local vol = P.VOLUME[agachado and "agachado" or correndo and "correr" or "andar"] * (plr == eu and P.MEU or 1)
	Som.tocar(somDoPiso(c.hrp.Position), { pos = pos, vol = vol, leve = true })
end

--- lanterna na mão e feixe na direção do olhar
local function iluminar(plr, c, dt)
	local ligada = plr:GetAttribute("Lanterna") == true
	local e = plr:GetAttribute("Estado")
	local eFora = e == "morto" or e == "fugiu"
	local meuEmPrimeira = plr == eu and (Camera.qual == "primeira" or Camera.qual == "esconderijo")
	local cab = c.ch:FindFirstChild("Head")
	local f = cab and cab:FindFirstChild("Feixe")
	local l = f and f:FindFirstChildWhichIsA("SpotLight")
	local mao = c.ch:FindFirstChild("RightHand") or c.ch:FindFirstChild("Right Arm")
	local forca = PP.falha(plr:GetAttribute("Bateria"), t + plr.UserId % 7, Estado.config.reduzir)
	if ligada and mao and not eFora and not meuEmPrimeira then
		if not c.lanterna then
			local moldes = RS:FindFirstChild("Moldes")
			local m = moldes and moldes:FindFirstChild("Lanterna")
			if m then
				c.lanterna = m:Clone()
				c.lanterna.Name = "LanternaLocal"
				c.lanterna:ScaleTo(0.75)
				c.lanterna.Parent = workspace.CurrentCamera
			end
		end
		if c.lanterna then
			c.lanterna:PivotTo(mao.CFrame * CFrame.new(0, -mao.Size.Y / 2, 0) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, -0.2, -0.35))
			for _, p in ipairs(c.lanterna:GetChildren()) do
				if p.Name:sub(1, 8) == "LuzLente" then p.Material, p.Color = forca > 0.3 and Enum.Material.Neon or Enum.Material.Glass, Color3.fromRGB(LT.COR[1], LT.COR[2], LT.COR[3]) end
			end
		end
	elseif c.lanterna then
		c.lanterna:Destroy()
		c.lanterna = nil
	end
	if l then
		local liga = ligada and not meuEmPrimeira and not eFora
		if l.Enabled ~= liga then l.Enabled = liga end
		if liga then
			l.Brightness = LT.BRILHO * forca
			l.Shadows = Estado.qualidade().sombras >= 6
			local quer = plr:GetAttribute("Olhar")
			if typeof(quer) ~= "Vector3" or quer.Magnitude < 0.5 then quer = c.hrp.CFrame.LookVector end
			c.olhar = c.olhar and c.olhar:Lerp(quer, math.min(1, dt * 9)) or quer
			if c.olhar.Magnitude > 0.05 then f.WorldCFrame = CFrame.lookAt(f.WorldPosition, f.WorldPosition + c.olhar) end
		end
	end
end

--- cada quadro, depois da câmera
function C.passo(dt)
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = pegar(plr)
		if c then
			andar(plr, c, dt)
			iluminar(plr, c, dt)
		end
	end
	-- dentro do esconderijo e em cena a câmera está na cabeça: o meu corpo some
	local c = corpos[eu]
	if c then
		local some = Camera.qual == "esconderijo"
		if some or c.sumido then
			for _, p in ipairs(c.ch:GetDescendants()) do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier = some and 1 or 0 end end
			c.sumido = some
		end
	end
end

function C.iniciar()
	RunService.Stepped:Connect(function(_, dt) C.dobrar(dt) end)
	Players.PlayerRemoving:Connect(largar)
end

return C
