-- Corpos: o corpo de cada pessoa neste aparelho (Story: FACELESS-SISTEMAS): agachar, cair, deitar debaixo da cama e segurar a lanterna são
-- giros somados à animação do Roblox (Shared/Pose), a lanterna aparece na mão dos colegas, o feixe deles segue o olhar e os passos soam no
-- piso certo. O servidor só publica atributos. As figuras (modelos com a etiqueta Reflexo: os reflexos do saguão e ele com a cara de um colega)
-- são tratadas igual a uma pessoa, com os atributos no próprio modelo: poses, lanterna na mão, feixe; e daqui viram o corpo, surgem e se desfazem.
local C = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pose = require(Shared:WaitForChild("Pose"))
local Planta = require(Shared:WaitForChild("Planta"))
local LojaRegra = require(Shared:WaitForChild("LojaRegra"))
local Estado = require(script.Parent:WaitForChild("Estado"))
local Camera = require(script.Parent:WaitForChild("CameraControle"))
local Som = require(script.Parent:WaitForChild("Som"))
local PP = require(script.Parent:WaitForChild("PrimeiraPessoa"))
local P, MM, FG, eu = Config.PASSOS, Config.MEGAFONE.MAO, Config.IMITACAO.RODA, Estado.eu

local corpos, figuras, daFigura, t = {}, {}, {}, 0 -- figuras: modelo -> o que as funções abaixo leem de uma pessoa; daFigura: o caminho de volta
C._corpos, C._figuras = corpos, figuras
local function eFigura(plr) return daFigura[plr] ~= nil end
local function todos()
	local l = Players:GetPlayers()
	for _, f in pairs(figuras) do table.insert(l, f) end
	return l
end

local function novo(plr, ch)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then return nil end
	local juntas = Pose.juntas(ch)
	return { ch = ch, hum = hum, hrp = hrp, juntas = juntas, r15 = juntas.Waist ~= nil, pesos = {}, escrito = {}, base = {}, molde = {}, anda = 0, fase = 0, olhar = nil, rever = 0, desde = t }
end
local function largar(plr)
	local c = corpos[plr]
	for _, m in ipairs(c and { c.lanterna or false, c.megafone or false } or {}) do if m then m:Destroy() end end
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
	elseif c and not c.r15 and c.rever < 20 and t > c.rever * 0.5 + c.desde then -- as juntas podem chegar depois do corpo
		c.rever, c.juntas = c.rever + 1, Pose.juntas(ch)
		c.r15 = c.juntas.Waist ~= nil
	end
	return c
end

--- por onde a luva do uniforme segura (Modules/Uniformes) -> Attachment | nil se a mão for a da pessoa
local function punho(ch, mao)
	local roupa = ch and ch:FindFirstChild(LojaRegra.PASTA)
	local luva = roupa and roupa:FindFirstChild(mao)
	return luva and luva:FindFirstChild("Punho")
end
--- que poses valem para esta pessoa agora
function C.poses(plr)
	local e, r = plr:GetAttribute("Estado"), {}
	if eFigura(plr) and e ~= "caido" then
		r.parado = true
		if plr:GetAttribute("Revelado") then
			r.revelado = true
			return r
		end
		r.torto = plr:GetAttribute("Inclina") or 0
	end
	if e == "caido" then r.caido = true elseif plr:GetAttribute("EscTipo") == "cama" then r.deitado = true elseif plr:GetAttribute("Duto") then r.engatinha = true else
		if plr:GetAttribute("Agachado") then r.agachado = true end
		if plr:GetAttribute("Lanterna") then
			local e = plr:GetAttribute("Canhoto")
			r[e and "lanterna_e" or "lanterna"] = true
			if punho(plr.Character, e and "LeftHand" or "RightHand") then r[e and "luva_e" or "luva"] = true end
		end
		if plr:GetAttribute("Megafone") then r.megafone = true end
	end
	return r
end

--- para onde o megafone desta pessoa aponta: o olhar, sem ir ao chão nem ao teto
local function rumo(plr, c)
	local o = plr:GetAttribute("Olhar")
	if typeof(o) ~= "Vector3" or o.Magnitude < 0.5 or Estado.modo == "LOBBY" then return c.hrp.CFrame.LookVector end
	return Vector3.new(o.X, math.clamp(o.Y, -0.45, 0.45), o.Z).Unit
end
--- onde ele fica com o bocal nos lábios desta cabeça, apontado para o
local function naBoca(cab, tam, o)
	local labio = cab * Vector3.new(0, -0.2 * tam.Y, -0.5 * tam.Z) + o * MM.LABIO
	return CFrame.lookAt(labio, labio + o) * CFrame.new(0, -1.15 * MM.COLEGA, -1.17 * MM.COLEGA)
end
local CABO, BRACO = Vector3.new(0, 0.45, 0.5) * MM.COLEGA, { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist" }
local function pontas(j) -- as duas metades da junta, cada uma no espaço da sua peça
	if j:IsA("Motor6D") then return j.C0, j.C1 end
	return j.Attachment0 and j.Attachment0.CFrame, j.Attachment1 and j.Attachment1.CFrame
end
--- a palma esquerda no cabo do megafone, seja qual for o corpo e a pose; finais = as dobras deste quadro
local function segurar(plr, c, finais, w)
	local cab, mao, p = c.ch:FindFirstChild("Head"), c.ch:FindFirstChild("LeftHand"), {}
	for _, n in ipairs(BRACO) do
		local a, b
		if c.juntas[n] then a, b = pontas(c.juntas[n]) end
		if not a or not b then return end
		p[n] = { a, b }
	end
	if not cab or not mao then return end
	local function segue(cf, n) return cf * p[n][1] * (finais[n] or c.juntas[n].Transform) * p[n][2]:Inverse() end
	local tronco = segue(segue(c.hrp.CFrame, "Root"), "Waist")
	local cabo = naBoca(segue(tronco, "Neck"), cab.Size, rumo(plr, c)) * CABO
	local palma = p.LeftWrist[1].Position - p.LeftWrist[2].Position - Vector3.new(0, mao.Size.Y * 0.35, 0)
	local ombro, cotovelo = Pose.alcancar(tronco * p.LeftShoulder[1], p.LeftElbow[1].Position - p.LeftShoulder[2].Position, palma - p.LeftElbow[2].Position, cabo, tronco:VectorToWorldSpace(Vector3.new(-0.7, -0.7, 0.1)))
	for n, cf in pairs({ LeftShoulder = ombro, LeftElbow = cotovelo, LeftWrist = CFrame.new() }) do finais[n] = (finais[n] or c.juntas[n].Transform):Lerp(cf, w) end
end

--- depois da animação do Roblox (RunService.Stepped): soma as poses nas juntas
function C.dobrar(dt)
	t = t + dt
	for _, plr in ipairs(todos()) do
		local c = pegar(plr)
		if c and c.r15 then
			local quer, ativo = C.poses(plr), false
			for _, n in ipairs(Pose.ORDEM) do
				local w, q = c.pesos[n] or 0, quer[n] or 0 -- peso pedido: true ou de 0 a 1
				if q == true then q = 1 end
				w = w + (q - w) * math.min(1, dt * P.POSE)
				if w < 0.005 and q == 0 then w = 0 end
				c.pesos[n] = w
				ativo = ativo or w > 0
			end
			if ativo then
				local v = eFigura(plr) and Vector3.new() or c.hrp.AssemblyLinearVelocity
				local vel = Vector3.new(v.X, 0, v.Z).Magnitude
				local finais = Pose.somar(c.pesos, function(nome)
					local j = c.juntas[nome]
					if not j then return nil end
					local atual = j.Transform
					if c.escrito[nome] and atual == c.escrito[nome] then atual = c.base[nome] end -- o Animator pulou este quadro: não somar duas vezes
					c.base[nome] = atual
					return atual
				end, t, vel, c.hum.HipHeight)
				if c.pesos.megafone > 0 then segurar(plr, c, finais, c.pesos.megafone) end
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
--- de rastro na ventilação: um som comprido de chapa acompanha o corpo e para com ele
local function chapa(plr, c, sim)
	if c.chapa and (not sim or c.chapa.fim) then
		if not c.chapa.fim then Som.parar(c.chapa, 0.25) end
		c.chapa = nil
	end
	if sim and not c.chapa then c.chapa = Som.tocar("duto_rasteja", { pai = c.hrp, entra = 0.15, vol = plr == eu and P.MEU or 1 }) end
end
--- passos: os meus no ritmo do balanço da câmera, os dos outros pela distância andada
local function andar(plr, c, dt)
	local v = c.hrp.AssemblyLinearVelocity
	local vel = Vector3.new(v.X, 0, v.Z).Magnitude
	local e = plr:GetAttribute("Estado")
	if vel < Config.JOGADOR.VEL_MOVENDO or math.abs(v.Y) > 9 or e == "caido" or e == "morto" or e == "fugiu" or c.hrp.Anchored then
		if c.chapa then chapa(plr, c, false) end
		return
	end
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
	local piso = somDoPiso(c.hrp.Position)
	chapa(plr, c, piso == "passo_duto")
	if piso == "passo_duto" then piso, vol = "passo_metal", vol * 0.5 end -- joelhos e mãos na chapa
	Som.tocar(piso, { pos = pos, vol = vol, leve = true })
end

--- o modelo que a pessoa segura (campo = "lanterna" | "megafone"); troca na hora se ela comprar o da loja
local function naMao(plr, c, campo, qual, tam)
	local molde = PP.molde(plr, qual)
	if c[campo] and c.molde[campo] ~= molde then
		c[campo]:Destroy()
		c[campo] = nil
	end
	if not c[campo] and molde then
		local m = molde:Clone()
		m.Name = qual .. "Local"
		m:ScaleTo(tam)
		m.Parent = workspace.CurrentCamera
		c[campo], c.molde[campo] = m, molde
	end
	return c[campo]
end

local LV = Config.MAO.LUVA
local NA_LUVA = CFrame.Angles(math.rad(LV.COLEGA), 0, 0) * CFrame.new(-LV.CABO[1] * 0.75, -LV.CABO[2] * 0.75, -LV.CABO[3] * 0.75)
--- lanterna na mão e feixe na direção do olhar
local function iluminar(plr, c, dt)
	local ligada = plr:GetAttribute("Lanterna") == true
	local e = plr:GetAttribute("Estado")
	local eFora = e == "morto" or e == "fugiu"
	local meuEmPrimeira = plr == eu and (Camera.qual == "primeira" or Camera.qual == "esconderijo")
	local cab = c.ch:FindFirstChild("Head")
	local f = cab and cab:FindFirstChild("Feixe")
	local l = f and f:FindFirstChildWhichIsA("SpotLight")
	local mao = c.ch:FindFirstChild(plr:GetAttribute("Canhoto") and "LeftHand" or "RightHand") or c.ch:FindFirstChild("Right Arm")
	local forca = PP.falha(plr:GetAttribute("Bateria"), t + plr.UserId % 7, Estado.config.reduzir)
	if ligada and mao and not eFora and not meuEmPrimeira then
		if naMao(plr, c, "lanterna", "Lanterna", 0.75) then
			local LT = PP.numeros(plr)
			local cf, de = mao.CFrame * CFrame.new(0, -mao.Size.Y / 2, 0) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, -0.2, -0.35), punho(c.ch, mao.Name)
			if de then cf = cf:Lerp(de.WorldCFrame * NA_LUVA, math.max(c.pesos.luva or 0, c.pesos.luva_e or 0)) end -- de luva passa por dentro do punho (de rastro na ventilação, não)
			c.lanterna:PivotTo(cf)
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
			l.Brightness = PP.numeros(plr).BRILHO * forca * (eFigura(plr) and FG.BRILHO or 1)
			l.Shadows = not eFigura(plr) and Estado.qualidade().sombras >= 6
			local quer = plr:GetAttribute("Olhar")
			if typeof(quer) ~= "Vector3" or quer.Magnitude < 0.5 then quer = c.hrp.CFrame.LookVector end
			c.olhar = c.olhar and c.olhar:Lerp(quer, math.min(1, dt * 9)) or quer
			if c.olhar.Magnitude > 0.05 then f.WorldCFrame = CFrame.lookAt(f.WorldPosition, f.WorldPosition + c.olhar) end
		end
	end
end

--- megafone na mão esquerda, apontado para onde a pessoa olha (na primeira pessoa, o meu é o de PrimeiraPessoa)
local function falar(plr, c)
	local mao = plr:GetAttribute("Megafone") == true and not (plr == eu and (Camera.qual == "primeira" or Camera.qual == "esconderijo")) and (c.ch:FindFirstChild("LeftHand") or c.ch:FindFirstChild("Left Arm"))
	if not mao then
		if c.megafone then c.megafone:Destroy() end
		c.megafone = nil
		return
	end
	if not naMao(plr, c, "megafone", "Megafone", MM.COLEGA) then return end
	local o, cab = rumo(plr, c), c.ch:FindFirstChild("Head")
	local cf = CFrame.lookAt(mao.Position, mao.Position + o)
	cf = cf + (mao.CFrame * Vector3.new(0, -mao.Size.Y * 0.35, 0) - cf * CABO) -- a caminho: preso à palma
	if cab then cf = cf:Lerp(naBoca(cab.CFrame, cab.Size, o), math.min(1, c.pesos.megafone or 1)) end -- lá em cima quem manda é a boca (e a mão está no cabo)
	c.megafone:PivotTo(cf)
	local led = c.megafone:FindFirstChild("LuzLed")
	if led then PP.acenderLed(led, PP.luzMega(plr)) end
end

--- figura: vira o corpo para onde olha, surge do escuro aos poucos e se desfaz quando quebra
local function figurar(plr, c, dt)
	local o = plr:GetAttribute("Olhar")
	if typeof(o) == "Vector3" and math.abs(o.X) + math.abs(o.Z) > 0.05 then
		local cf = c.hrp.CFrame
		local d = (math.atan2(-o.X, -o.Z) - math.atan2(-cf.LookVector.X, -cf.LookVector.Z) + math.pi) % (2 * math.pi) - math.pi
		if math.abs(d) > 0.004 then c.hrp.CFrame = cf * CFrame.Angles(0, math.clamp(d, -FG.GIRO * dt, FG.GIRO * dt), 0) end
	end
	local quer = plr:GetAttribute("Quebrou") and 1 or 0
	c.some = c.some or 1
	if c.some ~= quer or not c.vestida then
		c.some = quer > c.some and math.min(1, c.some + dt * 2) or math.max(quer, c.some - dt / FG.SURGE_S)
		c.vestida = c.some == quer
		for _, p in ipairs(c.ch:GetDescendants()) do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier = c.some end end
	end
	if not c.halo then -- contorno frio e fraco, igual em todas: ninguém precisa adivinhar no breu
		local h, H = Instance.new("PointLight"), FG.HALO
		h.Name, h.Range, h.Brightness, h.Color, h.Shadows = "Halo", H.ALCANCE, 0, Color3.fromRGB(H.COR[1], H.COR[2], H.COR[3]), false
		h.Parent = c.hrp
		c.halo = h
	end
	c.halo.Brightness = FG.HALO.BRILHO * (1 - c.some)
end

--- cada quadro, depois da câmera
function C.passo(dt)
	for _, plr in ipairs(todos()) do
		local c = pegar(plr)
		if c then
			if eFigura(plr) then figurar(plr, c, dt) else andar(plr, c, dt) end
			iluminar(plr, c, dt)
			falar(plr, c)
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
	local function chegou(m)
		if figuras[m] then return end
		figuras[m] = { Character = m, UserId = 0, GetAttribute = function(_, k) return m:GetAttribute(k) end }
		daFigura[figuras[m]] = m
	end
	CollectionService:GetInstanceAddedSignal("Reflexo"):Connect(chegou)
	CollectionService:GetInstanceRemovedSignal("Reflexo"):Connect(function(m)
		if not figuras[m] then return end
		largar(figuras[m])
		daFigura[figuras[m]], figuras[m] = nil, nil
	end)
	for _, m in ipairs(CollectionService:GetTagged("Reflexo")) do chegou(m) end
end

return C
