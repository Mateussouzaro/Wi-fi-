-- Comodos: o que a lavanderia faz só neste aparelho (Story: FACELESS-SISTEMAS): os lençóis do varal balançam com quem passa (gente e ele), e a
-- silhueta dele parada atrás de um pano, que o servidor manda para uma pessoa só e que some quando a lanterna chega. Aqui nada tem colisão.
local Co = { atual = nil }
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Planta = require(Shared:WaitForChild("Planta"))
local Rig = require(Shared:WaitForChild("RigMonstro"))
local Anim = require(Shared:WaitForChild("AnimMonstro"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local E = require(script.Parent:WaitForChild("Estilo"))
local Mundo = require(script.Parent:WaitForChild("Mundo"))
local Som = require(script.Parent:WaitForChild("Som"))
local MonstroVisual = require(script.Parent:WaitForChild("MonstroVisual"))
local C, V = Config.VARAL, Config.VARAL.VULTO
local V3, novo = Vector3.new, E.novo
local PANOS = Planta.PANOS.varal_lencois

local varais, antes, resto = {}, {}, 0 -- modelo -> { cf, prox = { [pano] = s } }; quem -> última posição

------------------------------------------------------------------------------------------------------------------- lençóis
local function balancar(dt, agora)
	local gente = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local h = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if h then gente[p] = h.Position end
	end
	if MonstroVisual.pos and MonstroVisual.dist < math.huge then gente.ele = MonstroVisual.pos + V3(0, 3, 0) end
	for quem, pos in pairs(gente) do
		local v = antes[quem] and (pos - antes[quem]) / dt or V3(0, 0, 0)
		if v.Magnitude > 1 and v.Magnitude < 60 then
			for m, x in pairs(varais) do
				local l = x.cf:PointToObjectSpace(pos)
				if l.Y < 0 and l.Y > -13 and math.abs(l.X) < 6 and math.abs(l.Z) < C.PERTO then
					local lv = x.cf:VectorToObjectSpace(v)
					for i, c in ipairs(PANOS) do
						if math.abs(l.X - c[1]) < c[3] / 2 + 0.6 then
							-- a folha pendurada vai para o lado de quem a empurra (t positivo leva a barra para -Z)
							local lado = math.abs(lv.Z) > 0.8 and -math.sign(lv.Z) or (l.Z > 0 and 1 or -1)
							Mundo.empurrar(m, "Pano" .. i, lado * C.FORCA * math.min(1, v.Magnitude / 10) * dt * 12)
							if agora >= (x.prox[i] or 0) then
								x.prox[i] = agora + C.CADA
								Som.tocar("lencol", { pos = pos + V3(0, 1.5, 0), leve = true })
							end
						end
					end
				end
			end
		end
	end
	antes = gente
end

------------------------------------------------------------------------------------------------------------------- a silhueta
--- o corpo dele parado, para os pés que se veem por baixo do pano (nil se a malha ainda não chegou)
local function estatua(cf)
	local moldes = RS:FindFirstChild("Moldes")
	local molde = moldes and moldes:FindFirstChild("Monstro")
	if not Rig.existe or not molde or #molde:GetDescendants() < (molde:GetAttribute("Pecas") or 1) then return nil end
	local m = molde:Clone()
	m.Name = "Vulto"
	local base, reais, ossos = m:GetPivot(), {}, {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = true, false, false, false, false
		elseif d:IsA("Bone") then
			table.insert(ossos, d)
			reais[d.Name] = reais[d.Name] or base:ToObjectSpace(d.WorldCFrame)
		end
	end
	local casa = Anim.casar(Rig, reais)
	if not casa then
		m:Destroy()
		return nil
	end
	local carne = m:FindFirstChild("Faceless_Flor", true)
	if carne then carne.Transparency = 1 end
	local pose = Anim.nova(Rig)
	Anim.alvo(pose, Rig.poses, { estado = "FUNDO", acao = "", vel = 0, agachar = 0, t = 0, fase = 0 }, Config.CORPO_MONSTRO)
	m:PivotTo(cf * CFrame.new(0, -Anim.assentar(Rig, pose), 0) * casa.giro:Inverse() * CFrame.new(-casa.desvio))
	for _, b in ipairs(ossos) do if casa.K[b.Name] then b.Transform = Anim.transform(casa.K[b.Name], Anim.cf(pose[b.Name])) end end
	return m
end

-- a sombra no pano: { x do meio, y do topo, largura, altura (frações do pano), giro, canto }; ele tem 10 studs, o pano cobre do alto até 2,2 do chão
local FIGURA = {
	{ 0.5, 0.115, 0.2, 0.115, 0, 0.5 }, { 0.5, 0.21, 0.1, 0.06, 0, 0.2 }, { 0.5, 0.245, 0.66, 0.075, 0, 0.5 }, { 0.5, 0.27, 0.5, 0.27, 0, 0.28 }, { 0.5, 0.48, 0.38, 0.17, 0, 0.3 },
	{ 0.2, 0.265, 0.115, 0.31, 3, 0.5 }, { 0.8, 0.265, 0.115, 0.31, -3, 0.5 }, { 0.17, 0.54, 0.09, 0.33, -2, 0.5 }, { 0.83, 0.54, 0.09, 0.33, 2, 0.5 }, { 0.385, 0.6, 0.17, 0.44, 1, 0.2 }, { 0.615, 0.6, 0.17, 0.44, -1, 0.2 },
}
local function sombra(pasta, c)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "SombraNoPano", V3(c[3] - 0.1, c[4] - 0.2, 0.05), 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	local g = novo("SurfaceGui", p, { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40 })
	local tudo = novo("CanvasGroup", g, { Size = UDim2.fromScale(1, 1), GroupTransparency = 1 })
	for i = 1, 3 do -- claridade fraca vinda de trás, mais forte no meio
		local f = novo("Frame", tudo, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(1.15 - i * 0.18, 1.1 - i * 0.2), BackgroundColor3 = Color3.fromRGB(226, 206, 168), BackgroundTransparency = V.FUNDO })
		E.canto(f, 0, 0.5)
	end
	for camada = 3, 1, -1 do -- três contornos, do mais largo e fraco ao mais escuro: a beirada fica macia
		for _, x in ipairs(FIGURA) do
			local folga = (camada - 1) * 0.035
			local f = novo("Frame", tudo, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x[1], x[2] - folga * 0.35), Size = UDim2.fromScale(x[3] + folga, x[4] + folga * 0.7), Rotation = x[5],
				BackgroundColor3 = Color3.fromRGB(9, 8, 10), BackgroundTransparency = camada == 1 and V.SOMBRA or 0.72 + camada * 0.05 })
			E.canto(f, 0, x[6])
		end
	end
	p.Parent = pasta
	return p, tudo
end

local function sumir(a)
	a.pasta:Destroy()
	Co.atual = nil
	Mundo.empurrar(a.m, a.nome, 1.6 * a.lado)
	Som.tocar("lencol", { pos = a.centro, sempre = true })
end

--- ele atrás de um lençol. ev = { pos (no piso, debaixo do pano), lado (+1 = eu do lado +Z do varal), pano, s }
function Co.vulto(ev)
	if Co.atual then return false end
	local m, bd = nil, 6
	for x, d in pairs(varais) do
		local l = d.cf:PointToObjectSpace(ev.pos)
		if x.Parent and math.abs(l.X - PANOS[ev.pano][1]) + math.abs(l.Z) < bd then m, bd = x, math.abs(l.X - PANOS[ev.pano][1]) + math.abs(l.Z) end
	end
	if not m then return false end
	local cf, c, agora = varais[m].cf, PANOS[ev.pano], os.clock()
	local a = { m = m, nome = "Pano" .. ev.pano, lado = ev.lado, cf = cf, c = c, de = agora, ate = agora + V.FORMA + ev.s, luz = 0, centro = cf * V3(c[1], c[2], 0), repouso = cf * CFrame.new(c[1], c[2], 0.42 * ev.lado) * CFrame.Angles(0, ev.lado > 0 and math.pi or 0, 0) }
	a.pasta = Instance.new("Folder")
	a.pasta.Name = "VultoLocal"
	a.parte, a.gui = sombra(a.pasta, c)
	a.parte.CFrame = a.repouso
	local chao = ev.pos.Y
	local atras = cf * V3(c[1], 0, -ev.lado * Config.DIRETOR.COMODOS.VULTO.ATRAS)
	local frente = cf:VectorToWorldSpace(V3(0, 0, ev.lado))
	a.corpo = estatua(CFrame.lookAt(V3(atras.X, chao, atras.Z), V3(atras.X, chao, atras.Z) + frente))
	if a.corpo then a.corpo.Parent = a.pasta end
	a.pasta.Parent = workspace.CurrentCamera
	Co.atual = a
	Mundo.empurrar(m, a.nome, 1.4 * ev.lado)
	Som.tocar("lencol", { pos = a.centro, sempre = true, legenda = "som_lencol" })
	return true
end

--- some por quê? "luz" | "perto" | "lado" | "tempo" | nil (continua)
local function acabou(a, dt, agora)
	local cam = workspace.CurrentCamera.CFrame
	local l = a.cf:PointToObjectSpace(cam.Position)
	local fundo = l.Z * a.lado
	if agora >= a.ate then return "tempo" elseif fundo < V.PERTO then return "perto" elseif math.abs(l.X - a.c[1]) > fundo * V.LADO then return "lado" end
	local d = a.centro - V3(0, 1, 0) - cam.Position
	local mira = Estado.meu("Lanterna", false) and d.Magnitude < V.ALCANCE and d.Unit:Dot(cam.LookVector) > math.cos(math.rad(V.ANGULO))
	a.luz = mira and a.luz + dt or 0
	return a.luz >= V.LUZ_S and agora > a.de + V.FORMA and "luz" or nil
end

--- cada quadro
function Co.passo(dt)
	local agora, a = os.clock(), Co.atual
	if a then
		local fim = not a.m.Parent and "tempo" or acabou(a, dt, agora)
		if fim then
			Co.fim = fim
			sumir(a)
		else
			a.gui.GroupTransparency = 1 - math.clamp((agora - a.de) / V.FORMA, 0, 1)
			a.parte.CFrame = Mundo.saida(a.m, a.nome) * a.repouso
			if not a.visto and agora > a.de + V.FORMA and (a.centro - workspace.CurrentCamera.CFrame.Position).Unit:Dot(workspace.CurrentCamera.CFrame.LookVector) > 0.86 then
				a.visto = true
				Som.susto(false)
			end
		end
	end
	resto = resto + dt
	if resto < 1 / C.HZ then return end
	if next(varais) ~= nil and Mundo.ve("lavanderia") then balancar(resto, agora) else antes = {} end
	resto = 0
end

function Co.iniciar()
	local function entrou(m)
		if m:GetAttribute("Peca") == "varal_lencois" then varais[m] = { cf = m:GetAttribute("Pivo") or m:GetPivot(), prox = {} } end
	end
	CollectionService:GetInstanceAddedSignal("Articulado"):Connect(entrou)
	CollectionService:GetInstanceRemovedSignal("Articulado"):Connect(function(m) varais[m] = nil end)
	for _, m in ipairs(CollectionService:GetTagged("Articulado")) do entrou(m) end
end
Co._varais = varais

return Co
