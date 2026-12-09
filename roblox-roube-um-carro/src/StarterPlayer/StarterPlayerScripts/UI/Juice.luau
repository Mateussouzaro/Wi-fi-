-- Juice (Story: ROUBE-BONITO-FX): liga os efeitos de UI/Efeitos aos sinais que já existem (atributos replicados e
-- eventos do servidor). Tudo local e visual; nenhum remoto novo. Ajustes em Config.FX.
--   - Carregar (todo jogador perto da câmera): o carro balança sobre a cabeça (a solda é desligada SÓ neste cliente e
--     o carro segue o HumanoidRootPart com o balanço), brilhos da raridade que ficam no carro, gotas de suor e poeira
--     nos passos.
--   - Revelação: nome do carro em 3D sobre a cabeça de quem pegou; a câmera do jogador local segura um instante no carro.
--   - Barracas: brilho no personagem ao comprar/equipar um rastro (atributo Rastro).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Juice = {}

function Juice.criar(ctx)
	local FX = ctx.modulos.Efeitos
	if not FX then return end
	local Config = ctx.Config
	local F = Config.FX
	local eu = ctx.jogador
	local inicio = ctx.agora()
	local cargas = setmetatable({}, { __mode = "k" }) -- [CarroCarregado] = { off, solto, brilho, suor, passo }
	Juice.cargas = cargas

	local function defDe(id)
		if type(id) ~= "string" or id == "" then return nil end
		return ctx.CarCatalog.porId and ctx.CarCatalog.porId[id] or ctx.CarCatalog.get(id)
	end
	local function corRar(r)
		local rar = Config.RARIDADES[r] or Config.RARIDADES[1]
		return rar.cor2 or rar.cor
	end

	local function emissor(pai, nome, cor, taxa, o)
		local e = Instance.new("ParticleEmitter")
		e.Name = nome
		e.Color = ColorSequence.new(cor, o.cor2 or Color3.new(1, 1, 1))
		e.LightEmission = o.luz or 1
		e.Size = NumberSequence.new(o.tam or 0.45, 0)
		e.Speed = NumberRange.new(o.vel[1], o.vel[2])
		e.Lifetime = NumberRange.new(o.vida[1], o.vida[2])
		e.SpreadAngle = Vector2.new(o.espalha or 180, o.espalha or 180)
		e.Acceleration = Vector3.new(0, o.gravidade or 0, 0)
		e.Rate = taxa
		e.Parent = pai
		return e
	end

	--- Prepara o carro carregado de `p` (uma vez por carro): solda local desligada, brilhos e suor.
	function Juice.montarCarga(p, ch, hrp, m)
		local c = { off = hrp.CFrame:ToObjectSpace(m:GetPivot()), passo = 0 }
		local w = m.PrimaryPart:FindFirstChild("SoldaCarga")
		if w then
			w.Enabled = false -- só neste cliente: o servidor continua soldado
			m.PrimaryPart.Anchored = true
			c.solto = true
		end
		local def = defDe(p:GetAttribute("Carregando"))
		local r = def and def.raridade or 1
		local mult = FX.mult(eu:GetAttribute("Graficos"))
		c.brilho = emissor(m.PrimaryPart, "BrilhoRaridade", corRar(r), (F.BRILHOS_BASE + F.BRILHOS_POR_R * r) * mult,
			{ vel = { 1, 3 }, vida = { 0.6, 1.1 }, tam = 0.5, gravidade = 2 })
		local cabeca = ch:FindFirstChild("Head")
		if cabeca then
			c.suor = emissor(cabeca, "Suor", Color3.fromRGB(150, 215, 255), F.SUOR_TAXA * mult,
				{ cor2 = Color3.fromRGB(220, 245, 255), luz = 0.2, vel = { 4, 7 }, vida = { 0.4, 0.7 }, tam = 0.22, gravidade = -40, espalha = 55 })
		end
		cargas[m] = c
		return c
	end

	--- Um quadro do carro carregado de `p` no tempo t: balanço e poeira dos passos.
	function Juice.carga(p, t: number)
		local ch = p.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local m = ch and ch:FindFirstChild("CarroCarregado")
		if not (hrp and m and m.PrimaryPart) or not FX.perto(hrp.Position) then return end
		local c = cargas[m] or Juice.montarCarga(p, ch, hrp, m)
		local v = hrp.AssemblyLinearVelocity
		local vel = Vector3.new(v.X, 0, v.Z).Magnitude
		local sobe, inclina = FX.balanco(t, vel)
		if c.solto then m:PivotTo(hrp.CFrame * CFrame.new(0, sobe, 0) * CFrame.Angles(0, 0, inclina) * c.off) end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local noChao = not hum or hum.FloorMaterial ~= Enum.Material.Air
		if vel >= F.POEIRA_VEL and noChao and t - c.passo >= F.POEIRA_PASSO then
			c.passo = t
			FX.nuvem(hrp.Position - Vector3.new(0, 2.6, 0), 1.6, 0.45, Color3.fromRGB(235, 222, 196))
		end
	end

	-- ------------------------------------------------------------- revelação: nome em 3D e câmera segura
	local segura = nil -- { ate, alvo }
	function Juice.revelou(p)
		local def = defDe(p:GetAttribute("Carregando"))
		local cabeca = p.Character and p.Character:FindFirstChild("Head")
		if not def or not cabeca then return end
		FX.texto3D(cabeca, def.nome, corRar(def.raridade), F.NOME_T, 260)
		if p == eu then
			local m = p.Character:FindFirstChild("CarroCarregado")
			if m then segura = { ate = ctx.agora() + F.CAMERA_SEGURA, alvo = m } end
		end
	end
	local function camera()
		if not segura then return end
		local cam = workspace.CurrentCamera
		if not cam then segura = nil return end
		if ctx.agora() >= segura.ate or not segura.alvo.Parent then
			segura = nil
			pcall(function()
				cam.CameraType = Enum.CameraType.Custom
				local hum = eu.Character and eu.Character:FindFirstChildOfClass("Humanoid")
				if hum then cam.CameraSubject = hum end
			end)
			return
		end
		cam.CameraType = Enum.CameraType.Scriptable
		local alvo = segura.alvo:GetPivot().Position
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, alvo), 0.18)
	end
	Juice.camera = camera
	function Juice.segurando() return segura ~= nil end

	-- ------------------------------------------------------------- rastro comprado/equipado
	function Juice.rastro(p)
		local id = p:GetAttribute("Rastro")
		local ch = p.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if type(id) ~= "string" or id == "" or not hrp or ctx.agora() - inicio < 3 then return end
		local cores = Config.LOJA and Config.LOJA.RASTRO_CORES and Config.LOJA.RASTRO_CORES[id]
		local cor = cores and cores[1] or ctx.Tema.COR.ciano
		FX.brilho(ch, cor, F.RASTRO_BRILHO_T)
		FX.anel(hrp.Position - Vector3.new(0, 2.6, 0), cor, 9, 0.5)
		FX.estouro(hrp.Position, { nome = "RastroNovo", cor = ColorSequence.new(cor, cores and cores[2] or Color3.new(1, 1, 1)), n = 24, vel = { 8, 16 }, espalha = 180 })
	end

	local function ligar(p)
		p:GetAttributeChangedSignal("Carregando"):Connect(function()
			if (p:GetAttribute("Carregando") or "") ~= "" then task.defer(Juice.revelou, p) end
		end)
		p:GetAttributeChangedSignal("Rastro"):Connect(function() Juice.rastro(p) end)
	end
	--- Todos os jogadores (com o local, mesmo antes de aparecer na lista).
	local function todos()
		local l = Players:GetPlayers()
		for _, p in ipairs(l) do if p == eu then return l end end
		table.insert(l, eu)
		return l
	end
	for _, p in ipairs(todos()) do ligar(p) end
	Players.PlayerAdded:Connect(function(p) if p ~= eu then ligar(p) end end)

	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(function()
			local t = os.clock()
			for _, p in ipairs(todos()) do
				if (p:GetAttribute("Carregando") or "") ~= "" then Juice.carga(p, t) end
			end
			camera()
		end)
		if not ok and not Juice.erro then Juice.erro = err warn("[Juice] " .. tostring(err)) end
	end)
end

return Juice
