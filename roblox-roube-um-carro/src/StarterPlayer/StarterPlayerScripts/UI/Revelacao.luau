-- Revelação do carro (G4a, plan-v2 §2; design/brief-v2.md §1.3; Story: ROUBE-V2-G2). Quando a lona de um ponto passa
-- a Revelando (Lona.revelar no servidor), TODOS os clientes veem a lona ser puxada para cima e para trás em
-- Config.LONA.REVELACAO s, com um clarão na cor da raridade (e coluna de luz do Lendário para cima). Para quem pegou,
-- um banner central: "PEGOU!" + raridade piscando; no fim, o nome e o desenho do carro e "CORRA PARA A BASE!".
-- Tudo local (o servidor some com a lona em RevelaEm).
-- ROUBE-BONITO-FX: a lona tremula como pano enquanto voa (Revelacao.puxar com onda), clarão maior e, do Lendário para
-- cima (Config.FX.FEIXES_MIN_R), feixes de luz girando (UI/Efeitos). Brilhos no carro, nome em 3D e a câmera que segura
-- no carro ficam no UI/Juice.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local ONDA = require(RS:WaitForChild("Shared"):WaitForChild("Config")).FX.LONA_ONDA

local Revelacao = {}

--- Pose da lona puxada em u (0..1): sobe, recua e gira para trás. -> CFrame relativo à pose inicial
--- A onda de pano (Config.FX.LONA_ONDA) é zero no começo e no fim: as poses de u = 0 e u = 1 não mudam.
function Revelacao.puxar(u: number): CFrame
	local e = u * u * (3 - 2 * u)
	local onda = ONDA * 4 * e * (1 - e) * math.sin(u * math.pi * 7)
	return CFrame.new(0, 9 * e, 7 * e) * CFrame.Angles(-1.6 * e + onda, onda * 0.6, 0.35 * e + onda * 0.8)
end

function Revelacao.criar(ctx)
	local Tema, Config = ctx.Tema, ctx.Config
	local C = Tema.COR
	local eu = ctx.jogador
	local tela = ctx.tela("RoubeRevelacao", 9) -- acima dos avisos: é o momento principal
	local raiz = ctx.raiz(tela)
	Revelacao.tela = tela

	-- clarão de tela inteira (cor da raridade)
	local flash = Tema.novo("Frame", { Name = "Flash", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Visible = false }, tela)
	-- banner central
	local ban = Tema.novo("Frame", { Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.44, 0),
		Size = UDim2.fromOffset(300, 132), Visible = false }, raiz)
	Tema.fundo(ban, C.ouro, 16)
	local titulo = Tema.rotulo(ban, { nome = "Titulo", texto = ctx.t("rev_pegou"), tam = 30, peso = "pesado", italico = true, cor = C.ouro, contorno = 2.5,
		size = UDim2.new(1, -16, 0, 36), pos = UDim2.fromOffset(8, 4) })
	local fita = Tema.novo("Frame", { Name = "Raridade", BackgroundColor3 = C.roxo, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 42), Size = UDim2.fromOffset(200, 26) }, ban)
	Tema.canto(fita, 8)
	Tema.borda(fita, C.escuro, 2)
	local lRar = Tema.rotulo(fita, { nome = "Texto", texto = "", tam = 16, peso = "pesado", italico = true, contorno = 2 })
	local lNome = Tema.rotulo(ban, { nome = "Nome", texto = "", tam = 19, peso = "pesado", italico = true, contorno = 2,
		size = UDim2.new(1, -110, 0, 26), pos = UDim2.fromOffset(100, 74), alinhar = Enum.TextXAlignment.Left })
	local lCorra = Tema.rotulo(ban, { nome = "Corra", texto = ctx.t("rev_corra"), tam = 13, peso = "pesado", italico = true, cor = C.dinheiro,
		size = UDim2.new(1, -110, 0, 20), pos = UDim2.fromOffset(100, 100), alinhar = Enum.TextXAlignment.Left })
	local mini = Tema.novo("Frame", { Name = "Mini", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 74), Size = UDim2.fromOffset(84, 48) }, ban)
	Revelacao.banner, Revelacao.flash = ban, flash
	local seq = 0

	local function corDe(r)
		local rar = Config.RARIDADES[r]
		return rar.cor2 or rar.cor, rar
	end

	--- Mostra o banner da revelação do carro carroId (fase 1: raridade; fase 2, depois de REVELACAO s: nome).
	function Revelacao.mostrar(carroId: string)
		local def = ctx.CarCatalog.porId and ctx.CarCatalog.porId[carroId] or ctx.CarCatalog.get(carroId)
		if not def then return end
		seq = seq + 1
		local minha = seq
		local cor, rar = corDe(def.raridade)
		ban.Visible = true
		fita.BackgroundColor3 = rar.cor
		Tema.borda(fita, cor, 2)
		lRar.Text = "? " .. ctx.Formato.maiusculas(rar.nome) .. " ?"
		titulo.Text = ctx.t("rev_pegou")
		lNome.Text, lCorra.Visible = "", false
		mini:ClearAllChildren()
		local esc = ban:FindFirstChild("Escala") or Tema.novo("UIScale", { Name = "Escala" }, ban)
		esc.Scale = 0.5
		Tema.animar(esc, 0.2, { Scale = 1 })
		flash.Visible, flash.BackgroundColor3, flash.BackgroundTransparency = true, cor, 0.35
		Tema.animar(flash, 0.5, { BackgroundTransparency = 1 })
		ctx.som("clique")
		task.delay(Config.LONA.REVELACAO, function()
			if seq ~= minha then return end
			lRar.Text = ctx.Formato.maiusculas(rar.nome)
			lNome.Text = def.nome
			lCorra.Visible = true
			pcall(Tema.miniCarro, mini, def, 84, UDim2.fromOffset(0, 0), Vector2.new(0, 0))
			flash.BackgroundColor3, flash.BackgroundTransparency = cor, 0.15
			Tema.animar(flash, 0.7, { BackgroundTransparency = 1 })
			esc.Scale = 1.2
			Tema.animar(esc, 0.25, { Scale = 1 })
			ctx.som(def.raridade >= 5 and "uau" or "compra")
			task.delay(2.2, function() if seq == minha then ban.Visible = false flash.Visible = false end end)
		end)
	end

	--- Anima a lona (Model) sendo puxada, com clarão e luz na cor da raridade. Só visual, local.
	function Revelacao.animarLona(m)
		local base = m.PrimaryPart
		if not base then return end
		local r = m:GetAttribute("Raridade") or 1
		local cor = corDe(r)
		local dur = Config.LONA.REVELACAO * 0.9
		local partes, rel = {}, {}
		local pivo = base.CFrame
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(partes, p)
				rel[p] = pivo:ToObjectSpace(p.CFrame)
				p.Anchored = true
			end
		end
		local bola = Instance.new("Part")
		bola.Name = "Clarao"
		bola.Shape = Enum.PartType.Ball
		bola.Size = Vector3.new(2, 2, 2)
		bola.Material = Enum.Material.Neon
		bola.Color = cor
		bola.Anchored, bola.CanCollide, bola.CanQuery, bola.CanTouch, bola.CastShadow = true, false, false, false, false
		bola.CFrame = pivo
		bola.Parent = workspace
		local luz = Instance.new("PointLight")
		luz.Color, luz.Range, luz.Brightness = cor, 24, 4
		luz.Parent = bola
		Tema.animar(bola, dur, { Size = Vector3.new(16, 16, 16), Transparency = 1 })
		local FX = ctx.modulos.Efeitos
		if FX then
			FX.anel(pivo.Position - Vector3.new(0, 1, 0), cor, 18, 0.6)
			FX.estouro(pivo.Position + Vector3.new(0, 2, 0), { nome = "BrilhoRevela", cor = ColorSequence.new(cor, Color3.new(1, 1, 1)), n = 14 + 4 * r,
				vel = { 10, 24 }, vida = { 0.6, 1.1 }, gravidade = -12 })
			if r >= Config.FX.FEIXES_MIN_R then FX.feixesLuz(pivo, cor, dur * 1.8) end
		end
		local coluna = nil
		if r >= 5 then
			coluna = Instance.new("Part")
			coluna.Name = "Coluna"
			coluna.Shape = Enum.PartType.Cylinder
			coluna.Size = Vector3.new(80, 5, 5)
			coluna.Material = Enum.Material.Neon
			coluna.Color = cor
			coluna.Transparency = 0.35
			coluna.Anchored, coluna.CanCollide, coluna.CanQuery, coluna.CanTouch, coluna.CastShadow = true, false, false, false, false
			coluna.CFrame = pivo * CFrame.new(0, 40, 0) * CFrame.Angles(0, 0, math.pi / 2)
			coluna.Parent = workspace
			Tema.animar(coluna, dur * 1.6, { Transparency = 1, Size = Vector3.new(80, 0.5, 0.5) })
		end
		local inicio = ctx.agora()
		local con
		con = RunService.RenderStepped:Connect(function()
			local u = math.clamp((ctx.agora() - inicio) / dur, 0, 1)
			local pose = pivo * Revelacao.puxar(u)
			for _, p in ipairs(partes) do
				if p.Parent then
					p.CFrame = pose * rel[p]
					p.Transparency = math.max(p.Transparency, u * u)
				end
			end
			if u >= 1 then
				con:Disconnect()
				for _, p in ipairs(partes) do if p.Parent then p.Transparency = 1 end end
				task.delay(0.6, function()
					bola:Destroy()
					if coluna then coluna:Destroy() end
				end)
			end
		end)
	end

	-- lonas do mundo (as que já existem e as que vierem)
	local ligadas = setmetatable({}, { __mode = "k" })
	local function ligar(m)
		if ligadas[m] or not m:IsA("Model") then return end
		ligadas[m] = true
		m:GetAttributeChangedSignal("Revelando"):Connect(function()
			if m:GetAttribute("Revelando") then Revelacao.animarLona(m) end
		end)
	end
	local function ligarPasta(f)
		for _, m in ipairs(f:GetChildren()) do ligar(m) end
		f.ChildAdded:Connect(ligar)
	end
	local pasta = workspace:FindFirstChild("Lonas")
	if pasta then ligarPasta(pasta) end
	workspace.ChildAdded:Connect(function(c) if c.Name == "Lonas" then ligarPasta(c) end end)

	-- banner de quem pegou
	eu:GetAttributeChangedSignal("Carregando"):Connect(function()
		local id = eu:GetAttribute("Carregando")
		if type(id) == "string" and id ~= "" then Revelacao.mostrar(id) end
	end)
end

return Revelacao
